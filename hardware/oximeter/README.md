<div align="center">
  <img src="https://davhklee.github.io/archive/hardware/oximeter/logo.jpg" alt="Pulse Oximeter Project Logo" width="128" height="128" />
  <h1>USB-Enabled Clinical-Grade Pulse Oximeter</h1>
  <p><strong>A non-invasive, high-precision optical biometric device engineered to continuously monitor arterial oxygen saturation ($SpO_2$) and heart rate with real-time USB telemetry.</strong></p>

  <!-- Status & Metadata Badges -->
  <p>
    <a href="https://github.com"><img src="https://img.shields.io/badge/Hardware-PIC18F14K50-blue" alt="Microcontroller" /></a>
    <a href="https://github.com"><img src="https://img.shields.io/badge/Interface-USB%202.0%20Full--Speed-green" alt="USB Interface" /></a>
    <a href="https://github.com"><img src="https://img.shields.io/badge/Simulation-TI%20TINA%20SPICE-orange" alt="SPICE Verified" /></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-lightgrey" alt="License" /></a>
  </p>

  <p>
    <a href="#overview">Overview</a> •
    <a href="#theory-of-operation">Theory of Operation</a> •
    <a href="#hardware-architecture--pcb-fabrication">Hardware & PCB</a> •
    <a href="#firmware--usb-telemetry">Firmware & USB</a> •
    <a href="#verification--testing">Verification</a> •
    <a href="#quick-start">Quick Start</a>
  </p>
</div>

---

## Overview

Accurate, continuous monitoring of arterial blood oxygenation ($SpO_2$) and cardiac pulse rate is critical in hospital wards, anesthesia, neonatal care, and outpatient pulmonary diagnostics. This project delivers a compact, intrinsically safe, non-invasive **Pulse Oximeter** designed to rival established clinical leaders such as **Philips Healthcare** and **Johnson & Johnson** in signal fidelity, noise rejection, and clinical usability—while offering an open, accessible hardware/firmware architecture.

By combining precision dual-wavelength optical sensing, active analog signal conditioning, Automatic Gain Control (AGC), and a **Microchip PIC18F14K50** USB microcontroller subsystem, this device extracts weak cardiac-synchronous photoplethysmogram (PPG) signals (~1% of total transmitted light) from static tissue attenuation. It operates seamlessly as a standalone USB-powered unit or tethered to a host PC for live waveform streaming, historical data retrieval, and in-field firmware upgrades.

### Key Features
* **Clinical-Grade Dual-Wavelength Photometry:** Utilizes high-intensity Red ($660\text{ nm}$) and Near-Infrared ($940\text{ nm}$) LEDs paired with a shared silicon photodiode detector to differentiate oxygenated ($HbO_2$) and reduced ($Hb$) hemoglobin.
* **Precision Analog Front-End (AFE) & AGC:** Incorporates a low-noise transimpedance (current-to-voltage) converter, hardware sample-and-hold demodulation, $0.5\text{ Hz} - 5\text{ Hz}$ active band-pass filtering, and closed-loop Automatic Gain Control (AGC) to normalize DC baselines across varying finger thicknesses and skin pigmentations.
* **Single-Cable USB 2.0 Full-Speed Architecture:** A single USB Mini-B port handles device power/charging, high-speed real-time PPG/telemetry streaming ($12\text{ Mbps}$ Full-Speed USB), historical data download, and bootloader-driven firmware updates.
* **SPICE-Simulated & Signal-Integrity Optimized PCB:** Analog stages were rigorously validated in **Texas Instruments TINA SPICE** prior to manual PCB layout and custom in-house chemical fabrication.

---

## Theory of Operation

Pulse oximetry relies on the differential optical absorption spectra of oxyhemoglobin ($HbO_2$) and deoxyhemoglobin ($Hb$) within the $600\text{ nm} - 1000\text{ nm}$ biological optical window (where water and tissue pigmentation attenuation are minimized):
* **Red Wavelength ($660\text{ nm}$):** Reduced hemoglobin ($Hb$) exhibits significantly higher optical absorption than $HbO_2$.
* **Near-Infrared Wavelength ($940\text{ nm}$):** Oxyhemoglobin ($HbO_2$) absorbs more light than $Hb$.

### Pulsatile Isolation & Ratio Calculation
Transmitted light through a peripheral vascular bed (such as a fingertip or earlobe) consists of a large static **DC component** (venous blood, skin, bone, and tissue) and a small pulsatile **AC component** ($\approx 0.1\% - 2\%$ of the DC level) synchronous with arterial systole and diastole. 

By pulsing the Red and NIR LEDs sequentially at $1\text{ kHz}$ ($50\text{ }\mu\text{s}$ pulse width, offset by $500\text{ }\mu\text{s}$), a single photodetector captures both wavelengths without optical crosstalk. The microcontroller computes the modulation ratio $R$:

$$R = \frac{\log_{10}\left(\frac{I_{DC+AC}}{I_{DC}}\right)_{660\text{ nm}}}{\log_{10}\left(\frac{I_{DC+AC}}{I_{DC}}\right)_{940\text{ nm}}}$$

Because biological red blood cell scattering causes deviations from the ideal Beer-Lambert law (particularly at $SpO_2 < 85\%$), the firmware maps the normalized ratio $R$ to clinical $SpO_2$ percentages using an empirically calibrated look-up table stored in non-volatile memory.

---

## Competitive Benchmark

Designed to match the core clinical metrics of Tier-1 hospital devices (such as Philips IntelliVue and J&J medical monitors):

| Feature / Metric | Commercial Leaders (Philips / J&J) | This Pulse Oximeter System |
| :--- | :--- | :--- |
| **Measurement Principle** | Dual-wavelength ($660\text{ nm} / 940\text{ nm}$) transmissive PPG | Dual-wavelength ($660\text{ nm} / 940\text{ nm}$) time-multiplexed PPG |
| **Calibration Method** | Empirical volunteer-derived calibration curves | Empirical look-up table compensating for RBC optical scattering |
| **Baseline Compensation** | Closed-loop LED drive intensity control | Hardware $0.5\text{ Hz}$ LPF + Automatic Gain Control (AGC) clamped to $2\text{ V}$ DC |
| **Host Connectivity** | Proprietary serial / USB clinical interfaces | Standard USB 2.0 Full-Speed ($12\text{ Mbps}$) CDC Virtual COM & HID |
| **Field Serviceability** | Proprietary service tools | Unified USB port for data streaming, logging, and DFU firmware updates |

---

## Hardware Architecture & PCB Fabrication

### 1. Analog Simulation (TI TINA SPICE)
Before hardware assembly, the entire analog signal chain was modeled and simulated using **Texas Instruments TINA SPICE** to verify phase margin, slew rate, noise floor, and filter roll-off:\
   <img src="https://davhklee.github.io/archive/hardware/oximeter/simulation.gif" alt="Pulse Oximeter Project" width="256" height="256" />
* **LED Driver & Timing Subsystem:** A $555$-based precision timing generator ($1\text{ kHz}$ repetition rate, $50\text{ }\mu\text{s}$ duty cycle) drives n-channel enhancement-mode MOSFET switches and constant-current op-amp sources to deliver stable peak optical power without thermal drift.
* **Transimpedance & Demodulation Stage:** High-input-impedance FET op-amps convert reverse-biased photodiode nano-currents into proportional voltages ($V_o = -I \cdot R_L$), routed into synchronized FET Sample-and-Hold circuits for Red and NIR channel separation.
* **Filtering & Amplification:** Active $0.5\text{ Hz} - 5\text{ Hz}$ band-pass filters strip the $2\text{ V}$ DC offset and high-frequency ambient/switching noise, isolating the cardiac waveform ($30 - 300\text{ BPM}$) for final-stage amplification prior to ADC sampling.

### 2. Digital & USB Subsystem (Microchip PIC18F14K50)
Based on the **Microchip Low Pin Count USB Development Kit** architecture (see `devkit.pdf`), the digital core is built around the 20-pin **PIC18F14K50** flash microcontroller:\
   <img src="https://davhklee.github.io/archive/hardware/oximeter/bom.gif" alt="Pulse Oximeter Project" width="256" height="256" />
   <img src="https://davhklee.github.io/archive/hardware/oximeter/devkit_jumper.gif" alt="Pulse Oximeter Project" width="256" height="256" />
* **Clocking:** External $12.000\text{ MHz}$ crystal oscillator with internal $4\times$ PLL generating a $48\text{ MHz}$ system clock required for USB 2.0 Full-Speed ($12\text{ Mbps}$) operation.
* **Data Acquisition:** 10-bit Analog-to-Digital Converter (ADC) channels sample the conditioned Red and NIR AC waveforms alongside AGC feedback states.
* **USB Interface (`tyco_usbconn.pdf`):** Utilizes a right-angle surface-mount **Tyco USB Mini-B 5-position receptacle** (`J1`) routing differential `D+` (RA0) and `D-` (RA1) lines with impedance-controlled traces and $V_{BUS}$ power management (`J14` / `VUSB` $0.47\text{ }\mu\text{F}$ regulator decoupling).

### 3. Custom Homebrew PCB Fabrication
The Printed Circuit Board was engineered and manufactured from scratch using a manual, high-precision chemical etching workflow:
1. **Manual Schematic-to-PCB Layout:** Hand-routed single/double-sided layout separating sensitive high-impedance analog photodiode traces from high-speed $48\text{ MHz}$ digital clock and $12\text{ Mbps}$ USB differential pairs to preserve signal integrity and minimize ground bounce.\
   <img src="https://davhklee.github.io/archive/hardware/oximeter/design.gif" alt="Pulse Oximeter Project" width="256" height="256" />
   <img src="https://davhklee.github.io/archive/hardware/oximeter/schematic.gif" alt="Pulse Oximeter Project" width="256" height="256" />
   <img src="https://davhklee.github.io/archive/hardware/oximeter/pcb.jpg" alt="Pulse Oximeter Project" width="256" height="256" />
2. **Photolithographic / Toner Transfer:** High-resolution circuit traces printed onto transfer media and thermally bonded onto bare copper-clad laminate board.
3. **Ferric Chloride ($\text{FeCl}_3$) Chemical Etching:** Submerged in a temperature-controlled Ferric Chloride ($\text{FeCl}_3$) bath to etch away exposed copper, followed by tinning, precision micro-drilling, and hand-soldering of SMD and DIP components.

---

## Firmware & USB Telemetry

Developed in **MPLAB IDE** using the **MPLAB C18 Compiler** and **Microchip Full-Speed USB Firmware Framework**, the non-blocking state-machine firmware supports:
* **USB CDC (Communications Device Class) Virtual COM Port:** Streams real-time raw PPG waveforms, calculated $SpO_2$ percentages, and Beats-Per-Minute (BPM) telemetry to a host laptop at high baud rates without requiring custom kernel drivers.
* **On-Board Data Logging & Download:** Buffers historical patient sessions in memory for batch download over USB.
* **Unified USB Firmware Upgrade:** Supports ICSP (`J6` PICkit header) during initial bring-up and USB bootloader updates through the primary Mini-B connector (`J1`).

---

## Verification & Testing

Following prototype assembly and firmware flashing, full-system signal integrity and optical performance were validated using a **portable $1\text{ GHz}$ ($1\text{ Gbps}$ sampling) LogicPort digital oscilloscope**:\
   <img src="https://davhklee.github.io/archive/hardware/oximeter/prototype.jpg" alt="Pulse Oximeter Project" width="256" height="256" />
   <img src="https://davhklee.github.io/archive/hardware/oximeter/scope.jpg" alt="Pulse Oximeter Project" width="256" height="256" />
* **Timing & Crosstalk Verification:** Verified $50\text{ }\mu\text{s}$ LED excitation pulses at $1\text{ kHz}$ with clean $500\text{ }\mu\text{s}$ inter-channel separation and zero sample-and-hold aperture droop.
* **PPG Waveform & Dicrotic Notch Capture:** Confirmed clean analog extraction of the cardiac-synchronous arterial pulse wave, clearly resolving the systolic peak and secondary **dicrotic notch** prior to ADC digitization.
* **USB Eye & Differential Integrity:** Inspected `D+` / `D-` Full-Speed ($12\text{ Mbps}$) differential transitions and $V_{BUS}$ rail stability under peak LED pulsed current draw.

---

## Quick Start

### Hardware & Software Prerequisites
* **Hardware:** Assembled Pulse Oximeter PCB, Finger Clip Optical Sensor ($660\text{ nm} / 940\text{ nm}$ LEDs + Silicon Photodiode), USB Mini-B Cable, and PICkit 2/3 Programmer (for initial bootloader/firmware flashing).
* **Software:** [Microchip MPLAB IDE](https://www.microchip.com), MPLAB C18 Compiler, and Microchip USB Device Firmware Framework.

### Building & Flashing Firmware

1. **Clone the repository**
   ```bash
   git clone https://github.com/davhklee/pulse-oximeter.git
   cd pulse-oximeter
   ```

2. **Compile the Firmware**
   * Open `PulseOximeter.mcp` in **MPLAB IDE**.
   * Verify target device is set to `PIC18F14K50` and build the project (`Project > Build All`) to generate `PulseOximeter.hex`.

3. **Program the Microcontroller**
   * Connect the PICkit programmer to the 6-pin ICSP header (`J6`) or initiate USB bootloader mode via the Mini-B port (`J1`), and flash `PulseOximeter.hex`.

4. **Connect & Stream Data to Laptop**
   * Connect the device to your laptop via the USB Mini-B cable.
   * Open your serial telemetry client or host GUI, connect to the enumerated Virtual COM port (`115200 bps`, `8-N-1`), and observe live $SpO_2$, Heart Rate, and PPG waveform frames:
   ```text
   $SPO2,98,HR,72,PPG_R,2048,PPG_IR,2095*4A
   $SPO2,98,HR,72,PPG_R,2061,PPG_IR,2112*4F
   ```

---

## Repository Structure

```text
├── docs/
│   ├── devkit.pdf          # Microchip Low Pin Count USB Dev Kit User's Guide & Schematics
│   ├── oximetry.pdf        # Pulse Oximetry Optical Theory & Analog Circuit Design Reference
│   └── tyco_usbconn.pdf    # Tyco USB Mini-B Full-Speed Connector Mechanical & Electrical Specs
├── hardware/
│   ├── simulation/         # TI TINA SPICE analog front-end & filter simulation files (.TSC)
│   └── pcb/                # Manually routed schematics, Gerber files, and FeCl3 etch masks
├── firmware/
│   ├── src/                # PIC18F14K50 C18 source files (ADC, DSP, USB CDC/HID stack)
│   └── inc/                # HardwareProfile.h, usb_config.h, and empirical SpO2 lookup tables
└── software/               # Host PC data acquisition & real-time PPG plotting utility
```

---

## License

Distributed under the MIT License. See [`LICENSE`](LICENSE) for more information.

> **Medical Disclaimer:** This hardware and software project is intended for educational, research, and engineering evaluation purposes. It has not undergone FDA/CE medical device regulatory certification and must not be used for primary clinical diagnosis or life-support monitoring.
