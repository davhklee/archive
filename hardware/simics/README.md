# Simics Post-Quantum Cryptography (PQC) Behavioral Model

An open-source, transaction-level **Simics DML 1.4** behavioral simulation platform modeling an interrupt-driven hardware accelerator for **NIST FIPS 203 (ML-KEM)** and **NIST FIPS 204 (ML-DSA)**, paired with a cycle-accurate **PLL clock generator** and a **32-bit hardware performance counter**.

> **Note:** This repository provides a **behavioral skeleton model** intended for firmware/driver development, hardware-software co-design, and performance-estimation prototyping. Cryptographic math is intentionally abstracted out to the `run_operation()` callback inside `pq_crypto.dml`, which currently validates descriptors, simulates configurable cycle latency, raises interrupts, updates `OUT_LEN`, and writes recognizable stub patterns to SRAM.

---

## Table of Contents

- [Architecture Overview](#architecture-overview)
- [Standards Overview: ML-KEM & ML-DSA](#standards-overview-ml-kem--ml-dsa)
- [Hardware Register & SRAM Maps](#hardware-register--sram-maps)
- [Installation & Build Guide](#installation--build-guide)
- [Usage & Benchmarking](#usage--benchmarking)
- [Programming Sequences (All Operations)](#programming-sequences-all-operations)
- [Extending with Real Crypto Math](#extending-with-real-crypto-math)
- [License](#license)

---

## Architecture Overview

The combined `pq_platform` target instantiates three custom DML 1.4 modules driven by a shared 1 GHz Simics simulation clock:

```text
+---------------+      +-----------------+   clk (signal)   +---------------+
|  Simics Clock |----->|  pll_clock_gen  |----------------->| counter_32bit |
|   (1000 MHz)  |      | (Default: 1MHz) |                  |  (1 us/tick)  |
+-------+-------+      +-----------------+                  +---------------+
        |
        | queue (op_done event)
        v
+-----------------------------------+
|             pq_crypto             |
|  - bank regs  (0x000 - 0x037 CSR) |----> irq (active-high signal)
|  - bank sram  (16 KB scratchpad)  |
+-----------------------------------+
```

### Repository Layout

```text
.
├── modules/
│   ├── counter_32bit/       # 32-bit rising-edge free-running up-counter
│   │   ├── counter_32bit.dml
│   │   ├── Makefile
│   │   └── test/s-counter_32bit.py
│   ├── pll_clock_gen/       # Configurable PLL clock generator
│   │   ├── pll_clock_gen.dml
│   │   ├── Makefile
│   │   └── test/s-pll_clock_gen.py
│   └── pq_crypto/           # Interrupt-driven ML-KEM / ML-DSA accelerator
│       ├── pq_crypto.dml
│       ├── Makefile
│       └── test/s-pq_crypto.py
└── targets/
    └── pq_platform/
        ├── measure_crypto.py         # Counter-based latency measurement helpers
        ├── pq_platform-setup.simics  # Object creation & default PLL configuration
        └── pq_platform.simics        # Entry point (launches continuous simulation)
```

---

## Standards Overview: ML-KEM & ML-DSA

The `pq_crypto` engine models the control plane and SRAM datapath for the two primary post-quantum standards:

| Algorithm | Standard | Purpose | Supported `PARAM` Values | Opcodes |
| :--- | :--- | :--- | :--- | :--- |
| **ML-KEM** (formerly CRYSTALS-Kyber) | FIPS 203 | Key Encapsulation Mechanism | `512`, `768`, `1024` | `0x10` KeyGen, `0x11` Encaps, `0x12` Decaps |
| **ML-DSA** (formerly CRYSTALS-Dilithium) | FIPS 204 | Digital Signature Algorithm | `44`, `65`, `87` | `0x20` KeyGen, `0x21` Sign, `0x22` Verify |

The shared 16 KB (`0x4000` bytes) SRAM scratchpad is sized to comfortably hold even the largest **ML-DSA-87** keys and signatures alongside input messages.

---

## Hardware Register & SRAM Maps

All registers are **32-bit, little-endian**.

### 1. `pq_crypto` — CSR Bank (`regs`, `0x000`–`0x037`)

| Offset | Name | Access | Description |
| :--- | :--- | :--- | :--- |
| `0x00` | `CTRL` | W1P | `[0]` `START`: launch `OPCODE`. `[1]` `ABORT`: cancel in-flight op (`ERROR_CODE=5`). `[2]` `SOFT_RST`: reset engine (retains SRAM). |
| `0x04` | `STATUS` | RO | `[0]` `BUSY`, `[1]` `DONE`, `[2]` `ERROR`, `[3]` `IDLE` (`!BUSY`). |
| `0x08` | `IRQ_STATUS` | W1C | `[0]` `DONE_IRQ`, `[1]` `ERROR_IRQ`. Write `1` to clear sticky bits and lower `irq`. |
| `0x0C` | `IRQ_ENABLE` | RW | `[0]` `DONE_EN`, `[1]` `ERROR_EN`. |
| `0x10` | `OPCODE` | RW | `0x00` NOP, `0x10` KEM_KEYGEN, `0x11` KEM_ENCAPS, `0x12` KEM_DECAPS, `0x20` DSA_KEYGEN, `0x21` DSA_SIGN, `0x22` DSA_VERIFY. |
| `0x14` | `PARAM` | RW | ML-KEM: `512`, `768`, `1024`. ML-DSA: `44`, `65`, `87`. |
| `0x18` | `IN_OFF` | RW | Input buffer byte offset within `sram` (`0` .. `0x3FFF`). |
| `0x1C` | `IN_LEN` | RW | Number of valid input bytes at `IN_OFF`. |
| `0x20` | `OUT_OFF` | RW | Output buffer byte offset within `sram`. |
| `0x24` | `OUT_LEN` | RW | Optional max length on start; hardware writes actual produced byte length on `DONE`. |
| `0x28` | `ERROR_CODE` | RO | `0`=OK, `1`=Busy, `2`=Bad Opcode, `3`=Bad Param, `4`=SRAM Range Error, `5`=Aborted. |
| `0x2C` | `CAPS` | RO | Feature bitmap (default `0x303`: `[0]` ML_KEM, `[1]` ML_DSA, `[8]` IRQ, `[9]` SRAM). |
| `0x30` | `VERSION` | RO | 16.16 major.minor version (`0x00010000`). |
| `0x34` | `SCRATCH` | RW | General-purpose register for driver testing. |

### 2. `pq_crypto` — Shared SRAM Bank (`sram`, `0x0000`–`0x3FFF`)
- **Size:** 16 KB (`4096` x 32-bit little-endian words, `word[0]` .. `word[4095]`).
- **Usage:** Software writes inputs (seeds, keys, messages, ciphertexts, signatures) starting at `IN_OFF`. On completion, software reads outputs starting at `OUT_OFF` for `OUT_LEN` bytes.

### 3. `pll_clock_gen` — CSR Bank (`regs`, `0x00`–`0x14`)
Output frequency:
$$F_{\text{out}} = F_{\text{ref}} \times \frac{\text{FB\_DIV}}{\text{REF\_DIV} \times \text{OUT\_DIV}}$$

| Offset | Name | Access | Description |
| :--- | :--- | :--- | :--- |
| `0x00` | `CTRL` | RW | `[0]` `EN`, `[1]` `BYPASS` ($F_{\text{out}} = F_{\text{ref}}$). |
| `0x04` | `REF_DIV` | RW | Reference divider $R$ (default `1`). |
| `0x08` | `FB_DIV` | RW | Feedback multiplier $N$ (default `1`). |
| `0x0C` | `OUT_DIV` | RW | Output post-divider $M$ (platform sets `1000` $\rightarrow$ 1 MHz output from 1 GHz ref). |
| `0x10` | `STATUS` | RO | `[0]` `LOCK` (1 when running). |
| `0x14` | `PERIOD` | RO | Simulation cycles between rising edges on `clk_out`. |

### 4. `counter_32bit` — CSR Bank (`regs`, `0x00`–`0x04`)
| Offset | Name | Access | Description |
| :--- | :--- | :--- | :--- |
| `0x00` | `COUNT` | RW | Current 32-bit count value (write to preload). |
| `0x04` | `CTRL` | RW/W1P | `[0]` `EN` (gate counting), `[1]` `SOFT_RST` (W1P, clears `COUNT`). |

---

## Installation & Build Guide

### Prerequisites
- **Intel Simics Simulator** (Base package + Model Builder)
- **DML 1.4** toolchain (included with Simics Model Builder)
- Reference docs:
  - [DML 1.4 Reference Manual](https://intel.github.io/tsffs/simics/dml-1.4-reference-manual/index.html)
  - [Simics Model Builder User's Guide](https://intel.github.io/tsffs/simics/model-builder-user-guide/index.html)

### 1. Set Up the Simics Project
From your project directory:
```bash
cd [project]
[simics]/bin/project-setup
./bin/project-setup --device=behavior_model
```

### 2. Build the Modules
```bash
make clean
make counter_32bit pll_clock_gen pq_crypto
```
This compiles `counter_32bit.so`, `pll_clock_gen.so`, and `pq_crypto.so`.

---

## Usage & Benchmarking

### Launch the Combined Platform
```bash
./simics targets/pq_platform/pq_platform.simics
```
By default, `pq_platform.simics` runs `pq_platform-setup.simics`, sets the PLL to **1 MHz** (1 `COUNT` tick = $1\text{ }\mu\text{s}$ at a 1 GHz Simics clock), sets `pq_crypto.latency_cycles = 100000` ($100\text{ }\mu\text{s}$), and starts continuous simulation. Press `Ctrl-C` to drop to the `simics>` prompt.

### Run Built-in Performance Measurements
At the `simics>` prompt, use the Python helpers loaded by `measure_crypto.py`:
```text
simics> @measure_all()
simics> @measure_kem_keygen(768)
simics> @measure_kem_encaps(768)
simics> @measure_kem_decaps(768)
simics> @measure_dsa_keygen(65)
simics> @measure_dsa_sign(65)
simics> @measure_dsa_verify(65)
```

---

## Programming Sequences (All Operations)

If mapped to a CPU address space (e.g., `regs` at `0x10000000` and `sram` at `0x10010000`, as shown commented out in `pq_platform-setup.simics`), firmware follows this standard 6-step flow:

1. Write inputs into `bank sram` at `IN_OFF`.
2. Clear any stale interrupt stickies (`IRQ_STATUS = 0x3`).
3. Program `OPCODE`, `PARAM`, `IN_OFF`, `IN_LEN`, and `OUT_OFF`.
4. Enable interrupts (`IRQ_ENABLE = 0x1` for DONE, or `0x3` for DONE+ERROR) and write `CTRL = 0x1` (`START`).
5. Wait for `irq` (or poll `STATUS.DONE` / `STATUS.ERROR`).
6. Read `OUT_LEN`, copy output bytes from `sram` at `OUT_OFF`, and W1C `IRQ_STATUS = 0x3`.

### Recommended SRAM Buffer Convention
The hardware model does not enforce fixed offsets inside SRAM (only bounds checking `IN_OFF + IN_LEN <= 0x4000` and `OUT_OFF < 0x4000`). A clean convention for software drivers is:
- `IN_OFF = 0x0000`: Input payload (keys, seeds, message, ciphertext, signature)
- `OUT_OFF = 0x1800`: Output payload (default used by `measure_crypto.py`)

### Stub Output Lengths Produced by the Current Model
| Operation | `PARAM` | Model `OUT_LEN` (bytes) |
| :--- | :--- | :--- |
| `OP_KEM_KEYGEN` (`0x10`) | `512` / `768` / `1024` | `64` / `96` / `128` |
| `OP_KEM_ENCAPS` (`0x11`) | `512` / `768` / `1024` | `32` / `48` / `64` |
| `OP_KEM_DECAPS` (`0x12`) | `512` / `768` / `1024` | `32` |
| `OP_DSA_KEYGEN` (`0x20`) | `44` / `65` / `87` | `64` / `96` / `128` |
| `OP_DSA_SIGN` (`0x21`) | `44` / `65` / `87` | `128` / `192` / `256` |
| `OP_DSA_VERIFY` (`0x22`) | `44` / `65` / `87` | `4` (32-bit result word) |

*(Note: The model writes a recognizable stub marker `0xC0DEC0DE ^ op ^ (p << 16)` to the first 32-bit word at `OUT_OFF`.)*

---

### 1. ML-KEM Key Generation (`OP_KEM_KEYGEN = 0x10`)
**SRAM Input:** Optional seed (`IN_LEN = 0` for internal/stub, or seed bytes at `0x0000`).  
**SRAM Output:** `(ek, dk)` encapsulation and decapsulation keys at `OUT_OFF`.

```python
# Simics Python CLI example (ML-KEM-768)
regs = conf.crypto.bank.regs
sram = conf.crypto.bank.sram

regs.IRQ_STATUS = 0x3        # Clear stale IRQs
regs.OPCODE     = 0x10       # OP_KEM_KEYGEN
regs.PARAM      = 768        # 512, 768, or 1024
regs.IN_OFF     = 0x0000
regs.IN_LEN     = 0          # Optional seed length
regs.OUT_OFF    = 0x1800
regs.IRQ_ENABLE = 0x3        # Enable DONE & ERROR IRQs
regs.CTRL       = 0x1        # START

@wait_crypto_done()
out_len = int(regs.OUT_LEN)
result_word0 = int(sram.word[0x1800 // 4])
regs.IRQ_STATUS = 0x3        # W1C to lower IRQ line
```

### 2. ML-KEM Encapsulation (`OP_KEM_ENCAPS = 0x11`)
**SRAM Input:** Encapsulation key `ek` (and optional randomness) at `IN_OFF = 0x0000`.  
**SRAM Output:** Ciphertext `c` and shared secret `K` at `OUT_OFF = 0x1800`.

```python
regs.IRQ_STATUS = 0x3
sram.word[0]    = 0xDEADBEEF # Place encapsulation key (ek) starting at 0x0000
regs.OPCODE     = 0x11       # OP_KEM_ENCAPS
regs.PARAM      = 768
regs.IN_OFF     = 0x0000
regs.IN_LEN     = 64         # Length of ek (plus optional randomness)
regs.OUT_OFF    = 0x1800
regs.IRQ_ENABLE = 0x3
regs.CTRL       = 0x1        # START
# Wait for IRQ / STATUS.DONE, read OUT_LEN bytes from 0x1800, W1C IRQ_STATUS
```

### 3. ML-KEM Decapsulation (`OP_KEM_DECAPS = 0x12`)
**SRAM Input:** Decapsulation key `dk` followed by ciphertext `c` at `IN_OFF = 0x0000`.  
**SRAM Output:** 32-byte shared secret `K` at `OUT_OFF = 0x1800`.

```python
regs.IRQ_STATUS = 0x3
# Write dk || c into sram starting at 0x0000
regs.OPCODE     = 0x12       # OP_KEM_DECAPS
regs.PARAM      = 768
regs.IN_OFF     = 0x0000
regs.IN_LEN     = 64         # Length of dk + c
regs.OUT_OFF    = 0x1800
regs.IRQ_ENABLE = 0x3
regs.CTRL       = 0x1        # START
# Wait for IRQ / STATUS.DONE, read 32 bytes from 0x1800, W1C IRQ_STATUS
```

### 4. ML-DSA Key Generation (`OP_DSA_KEYGEN = 0x20`)
**SRAM Input:** Optional seed (`IN_LEN = 0` or seed at `0x0000`).  
**SRAM Output:** `(pk, sk)` public and secret signing keys at `OUT_OFF = 0x1800`.

```python
regs.IRQ_STATUS = 0x3
regs.OPCODE     = 0x20       # OP_DSA_KEYGEN
regs.PARAM      = 65         # 44, 65, or 87
regs.IN_OFF     = 0x0000
regs.IN_LEN     = 0
regs.OUT_OFF    = 0x1800
regs.IRQ_ENABLE = 0x3
regs.CTRL       = 0x1        # START
# Wait for IRQ / STATUS.DONE, read OUT_LEN bytes from 0x1800, W1C IRQ_STATUS
```

### 5. ML-DSA Sign (`OP_DSA_SIGN = 0x21`)
**SRAM Input:** Secret key `sk` followed by message `m` at `IN_OFF = 0x0000`.  
**SRAM Output:** Signature `sig` at `OUT_OFF = 0x1800`.

```python
regs.IRQ_STATUS = 0x3
# Write sk || m into sram starting at 0x0000
regs.OPCODE     = 0x21       # OP_DSA_SIGN
regs.PARAM      = 65
regs.IN_OFF     = 0x0000
regs.IN_LEN     = 64         # Length of sk + m
regs.OUT_OFF    = 0x1800
regs.IRQ_ENABLE = 0x3
regs.CTRL       = 0x1        # START
# Wait for IRQ / STATUS.DONE, read OUT_LEN bytes from 0x1800, W1C IRQ_STATUS
```

### 6. ML-DSA Verify (`OP_DSA_VERIFY = 0x22`)
**SRAM Input:** Public key `pk`, message `m`, and signature `sig` at `IN_OFF = 0x0000`.  
**SRAM Output:** 32-bit verification result word (`OUT_LEN = 4`) at `OUT_OFF = 0x1800`.

```python
regs.IRQ_STATUS = 0x3
# Write pk || m || sig into sram starting at 0x0000
regs.OPCODE     = 0x22       # OP_DSA_VERIFY
regs.PARAM      = 65
regs.IN_OFF     = 0x0000
regs.IN_LEN     = 64         # Length of pk + m + sig
regs.OUT_OFF    = 0x1800
regs.IRQ_ENABLE = 0x3
regs.CTRL       = 0x1        # START
# Wait for IRQ / STATUS.DONE, read 4-byte result at 0x1800, W1C IRQ_STATUS
```

---

## Extending with Real Crypto Math

To replace the stub output with real ML-KEM / ML-DSA cryptography:
1. Open `modules/pq_crypto/pq_crypto.dml` and locate `method run_operation()`.
2. Read the input payload from `sram.word[]` starting at `regs.IN_OFF.val` for `regs.IN_LEN.val` bytes.
3. Call your C library (e.g., `liboqs` or a standalone FIPS 203/204 implementation) linked via the module `Makefile`.
4. Write the generated keys/ciphertext/signature/result to `sram.word[]` starting at `regs.OUT_OFF.val` and update `regs.OUT_LEN.val`.
5. Optionally adjust `latency_cycles` in `targets/pq_platform/pq_platform-setup.simics` per operation to match target RTL cycle counts.

---

## License

This project is open source. Add your preferred license (e.g., MIT or Apache 2.0) in a `LICENSE` file.