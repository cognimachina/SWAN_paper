# ⚡ SWAN FPGA Implementation

**How to set up a Vivado project for SWAN + NEORV32 on the Boolean Board**

![Vivado](https://img.shields.io/badge/Tool-Vivado-blue)
![FPGA](https://img.shields.io/badge/FPGA-xc7s50csga324--1-green)
![Language](https://img.shields.io/badge/Language-Verilog-orange)
![Status](https://img.shields.io/badge/Status-Research-yellow)

*Reproducible digital design flow for neuromorphic / RISC-V FPGA systems*

---

## 📌 Overview

This repository contains the FPGA implementation of **SWAN + NEORV32**, built using the **NEORV32** RISC-V core and targeting the Boolean Board.

It includes:

* RTL design (Verilog + VHDL)
* Memory initialization files
* Constraint files (XDC)
* Vivado setup instructions

---

## 🚀 Quick Start

<details>
<summary><b>Click to expand setup instructions</b></summary>

### 1. Create a Vivado Project

* Open Vivado
* Create a new **RTL project**
* Select the target part:

```
xc7s50csga324-1
```

---

### 2. Add Design Sources

Add the top file:

```
rtl/top/sparkrv_fpga_top.v
```

Add all dependencies:

* Verilog files
* VHDL files (NEORV32)

---

### 3. Configure Project Settings

Go to:

```
Project Settings → General
```

Set:

* Target Language → `Verilog`
* Default Library → `neorv32`

---

### 4. Set the Top Module

```
sparkrv_fpga_top
```

---

### 5. Add Memory Files

* Add `.mem` file(s) located in:

```
sim/mem_init_files/core/bram/*.mem
```

* Right-click → set file type to:

```
Memory Initialization Files
```

---

### 6. Update Memory Changes

After modifying `.mem`, the following must be repeated:

1. Reset runs
2. Update hierarchy
3. Re-run synthesis
4. Press the **PROG** button on the board

---

### 7. Add Constraints

* Add `.xdc` file from:

```
xdc/
```

* Choose the correct `.xdc` based on configuration:

  * **1Lane** → `sparkrv_1lane_pmod.xdc`
  * **4Lane** → `sparkrv_4lane_pmod.xdc` [Default]

⚠️ Disable unused `.xdc` files to avoid conflicts

</details>

---

## ⚙️ Build Flow

<details>
<summary><b>Click to expand build steps</b></summary>

1. Run **Synthesis**
2. Run **Implementation**
3. Generate **Bitstream**
4. Program the FPGA

</details>

---

## 📁 Repository Structure

<details>
<summary><b>Click to view structure</b></summary>

```
rtl/        → RTL design files  
xdc/        → Constraint files  
mem/        → Memory initialization files  
```

</details>

---

## ⚠️ Important Notes

<details>
<summary><b>Click to expand</b></summary>

* Use **relative paths** (Git-friendly)
* Reset runs after modifying memory files
* Ensure only one XDC file is active
* Verify mixed-language (VHDL/Verilog) compatibility

</details>

---

## 🔬 Reproducibility

This project is structured to support reproducible FPGA builds.

Recommended:

* Use a consistent Vivado version (latest Web Edition is sufficient) [AMD Download Page](https://www.xilinx.com/support/download.html)
* Keep all sources inside the repository
* Avoid absolute paths
