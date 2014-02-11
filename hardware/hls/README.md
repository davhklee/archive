# Real-Time Stereo Block Disparity Matching (Python & Intel HLS FPGA)

## Overview

This project implements **Stereo Block Disparity Matching** for real-time 3D depth estimation, progressing from software prototypes in Python to a hardware-accelerated **High-Level Synthesis (HLS)** IP core targeting **Intel Stratix 10 FPGAs**.

By processing two horizontally displaced, epipolar-rectified images, the system computes dense disparity maps to recover object distances. Offloading this computationally intensive sliding-window algorithm to an FPGA enables the deterministic, ultra-low-latency computer vision pipeline required for **autonomous vehicles** to detect pedestrians and obstacles and react in real time.

---

## Visual Results

| Left Rectified Input (`left.png`) | Computed Disparity Map (`disparity.png`) |
| :---: | :---: |
| ![Left Input Image](left.png) | ![Disparity Map Output](disparity.png) |

*Brighter regions in the disparity map represent objects closer to the camera pair (larger horizontal shift), while darker regions correspond to distant background objects.*

---

## Fundamentals of Stereo Disparity & Depth Estimation

### Epipolar Geometry & Camera Displacement
Stereo vision mimics human binocular depth perception using two identical, horizontally aligned cameras separated by a known distance called the **baseline** ($B$). 

When the images are **rectified**, corresponding 3D scene points lie along the same horizontal scanline (**epipolar colinear images**). This reduces the 2D correspondence search problem into a fast 1D horizontal search along the same row $y$.

### Triangulation & Depth Recovery
The horizontal pixel shift between a point in the left image ($x_L$) and its corresponding point in the right image ($x_R$) is the **disparity** ($d$):

$$d = x_L - x_R$$

Using similar triangles (trigonometry) from the camera baseline ($B$) and focal length ($f$), the real-world depth ($Z$) of an object is inversely proportional to its disparity:

$$Z = \frac{f \cdot B}{d}$$

* **Large disparity ($d$):** Object is close to the cameras.
* **Small disparity ($d$):** Object is far away.

---

## Algorithm: Sliding-Window Block Matching

Matching individual pixels is unreliable due to sensor noise and repeated intensities. **Block Matching** compares a small rectangular window (block) around each pixel in the left image against candidate windows shifted horizontally along the same scanline in the right image, selecting the shift that minimizes a matching cost (**Winner-Take-All**).

This repository implements two standard cost functions:

### 1. Sum of Absolute Differences (SAD) — `algotest2.py`
Measures the $L_1$ distance between pixel intensities inside a window of half-size $(w_x, w_y)$:

$$\text{SAD}(x, y, d) = \sum_{u=-w_y}^{w_y} \sum_{v=-w_x}^{w_x} \left| I_L(y + u, x + v) - I_R(y + u, x + v - d) \right|$$

### 2. Sum of Squared Differences (SSD) — `algotest.py` & `avmmtest.cpp`
Measures the $L_2$ distance, penalizing larger intensity mismatches more heavily:

$$\text{SSD}(x, y, d) = \sum_{u=-w_y}^{w_y} \sum_{v=-w_x}^{w_x} \left( I_L(y + u, x + v) - I_R(y + u, x + v - d) \right)^2$$

### Key Trade-Offs & Challenges
* **Window Size:** Smaller blocks preserve sharp object edges but are sensitive to noise. Larger blocks smooth out noise and improve low-texture surfaces, but blur depth boundaries.
* **Textureless Regions:** Flat walls or uniform skies yield nearly identical costs across all disparities, causing speckle noise.
* **Occlusions & Lighting:** Areas visible to only one camera lack a valid match, and exposure differences can skew raw SAD/SSD scores without pre-filtering or normalization.

---

## FPGA Acceleration via High-Level Synthesis (HLS)

CPU-based stereo matching struggles to meet high frame-rate requirements at high resolutions due to the nested loops over image height ($H$), width ($W$), disparity range ($D$), and block area ($B_z^2$).

This project accelerates the algorithm using **Intel HLS (`i++`)** in `avmmtest.cpp`, transforming C++ into optimized RTL for **Intel Stratix 10 FPGAs**:

* **Row-Level Parallelism:** The `parallel_process` component uses `ihc::launch` and `ihc::collect` to instantiate asynchronous task pipelines (`match_block`), allowing image rows to be processed concurrently.
* **On-Chip Line Buffers (`hls_memory`):** Local memories (`cacheA` and `cacheB`) cache the active row strips to minimize external memory bottlenecks during sliding-window lookups.
* **Unrolled Cost Computation:** The inner SSD block differences are explicitly unrolled so the FPGA evaluates pixel differences in parallel hardware adders/multipliers.
* **Avalon-MM Interface:** Memory-mapped master ports (`ihc::mm_master`) stream left, right, and disparity images directly between FPGA logic and host/external memory, paired with a Verilog register map (`avmm_regmap.v`) for control and status monitoring.

### Real-Time Suitability for Autonomous Driving
By mapping the sliding-window algorithm onto dedicated FPGA pipelines:
1. **Deterministic Ultra-Low Latency:** Frame processing time is strictly bounded by hardware clock cycles rather than OS scheduling jitter.
2. **High Throughput:** Massive spatial parallelism enables real-time 3D depth map generation at high frame rates.
3. **Power Efficiency:** FPGAs deliver significantly higher performance-per-watt than general-purpose GPUs, ideal for embedded **Advanced Driver-Assistance Systems (ADAS)** and self-driving vehicles requiring rapid pedestrian detection, obstacle avoidance, and emergency braking.

---

## Repository Structure

| File | Description |
| :--- | :--- |
| `algotest.py` | Baseline Python implementation using **SSD** block matching (`BLOCK_SIZE = 3`, `SCAN_SIZE = 60`). |
| `algotest2.py` | Vectorized Python implementation using **SAD** and `scipy.ndimage.uniform_filter` (`block_size = 9`, `max_disparity = 64`). |
| `cvsample.py` | Reference OpenCV `StereoBM_create` benchmark script. |
| `avmmtest.cpp` | Intel HLS C++ hardware kernel (`match_block` & `parallel_process`) with Avalon-MM interfaces and testbench. |
| `avmm_regmap.v` | Verilog Avalon-MM slave register map for host read/write control. |
| `jtag_avmm.tcl` / `load_random.tcl` | System Console TCL scripts for JTAG-to-Avalon Master debugging and register testing. |
| `left.png` / `disparity.png` | Sample rectified left input image and generated disparity output. |

---

## Getting Started

### 1. Software Prototyping (Python)
Install dependencies and run the disparity matching scripts:

```bash
pip install -r requirements.txt
python algotest2.py
```

### 2. HLS Compilation (Intel Stratix 10)
Compile the C++ kernel into an FPGA IP core using the Intel HLS compiler:

```bash
i++ avmmtest.cpp -march="Stratix10" --simulator "none" --fpga-only -v
```

### 3. FPGA System Integration
Add the following components to your Intel Quartus Prime Platform Designer system:
* **Reset Release** Intel FPGA IP
* **JTAG to Avalon Master Bridge** Intel FPGA IP
* `avmm_regmap.v`
* `a.prj/components/avmmtest/avmmtest.ip`
* `top.v`

Instantiate the generated wrappers inside your top-level module:
* `reset_release/reset_release_inst.v`
* `jtag_avmm_bridge/jtag_avmm_bridge_inst.v`
* `a.prj/components/avmm_regmap/avmm_regmap_inst.v`
* `a.prj/components/avmmtest/avmmtest_inst.v`