# ⚡ SWAN Paper – Simulation Framework

## 📌 Overview

This repository provides the **simulation framework and RTL implementation** used in the SWAN paper.

The setup models a **2-node SWAN system**, where each node consists of:

* **NEORV32 RISC-V core + Memories**
* **SWAN node**

  * **7-port Router (RTR)**
  * **6× asynchronous interconnect links**

---

## 🧠 System Description

![SWAN 2-Core Setup](SWAN_2Core_Setup.png)

* Two nodes connected via **EAST ↔ WEST serial interconnect**
* Routers handle packet-based communication between nodes
* Simulation uses **standard-cell memories (not SRAM)** initialized at startup from respective `.mem` files

---

## 🔁 Simulation Scenario

The provided simulation demonstrates a **basic packet exchange and verification flow**:

1. **Node (0,0,0)** acts as **Sender + Verifier**
2. **Node (1,0,0)** acts as **Echo Node**

### Flow:

* The sender transmits **1000 packets (0x3E8)** to the echo node
* The echo node:

  * Receives packets
  * Updates the address portion
  * Sends them back to the sender
* The sender verifies all returned packets

### Output:

* Packets sent/received are **logged to text files** for both nodes
* This allows:

  * Functional verification
  * Easy inspection of packet behavior

👉 This example demonstrates the **correct functioning of the SWAN framework**, and can be extended for custom experiments.

---

## 🧩 Architecture ↔ RTL Mapping

| Paper Component      | Hierarchy | RTL Location                              | Info                                |
| -------------------- | --------- | ----------------------------------------- | ----------------------------------- |
| Simulation Testbench | 0         | `tb/integ_rv_noc/tb_sparkrv3D.v`          | Testbench top                       |
| Multi-Node Setup     | 1         | `rtl/top/sparkrv3D_sim_top.v`             | System-level top                    |
| Processing Core      | 2         | `rtl/top/pe_router_interface.v`           | SWAN interface integration          |
| NEORV32 + Memories   | 3         | `rtl/top/pe_top.v`                        | Core + memory wrapper               |
| NEORV32 RISC-V Core  | 4         | `rtl/pe/neorv/*.vhd`                      | `neorv32_top.vhd`                   |
| Instr/Data Memories  | 4         | `rtl/pe/mem/bram/neorv32_sram_blockram.v` | Memory block                        |
| SWAN                 | 2         | `rtl/noc/router_top.v`                    | SWAN top                            |
| Router (RTR)         | 3         | `rtl/noc/*.v`                             | Router modules                      |
| Interconnect         | 3         | `rtl/noc/*.v`                             | Flow control logic                  |
| Async. Serial Link   | 4         | `rtl/uart/*.v`                            | UART-like asyncrhounous serial link |

---

## 🧩 Software ↔ C Code

| Component          | File Location            | Info                            |
| ------------------ | ------------------------ | ------------------------------- |
| Software           | `sw/sparkRV_proj/main.c` | NEORV32 firmware program        |
| Make Configuration | `misc/cfg_make/*.*`      | RISC-V toolchain configurations |

---

## ⚠️ Important Disclaimer

### 🔴 Compiler Dependency

* A compatible **RISC-V toolchain must be installed manually**
* Toolchain setup is **not automated** in this repository
* You may need to modify the provided Makefiles depending on your system

Supported toolchains:

```
riscv32-unknown-elf-gcc
riscv64-unknown-elf-gcc
```

Prebuilt option:
https://github.com/stnolting/riscv-gcc-prebuilt/releases/tag/rv32i-131023

👉 Ensure the compiler is available in your `PATH`

---

### 🔴 Memory Initialization (.mem files)

* Simulation depends on **precompiled firmware**
* `.mem` files are generated during compilation (via Makefile scripts)

⚠️ You MUST regenerate `.mem` files if you:

* Modify the C code
* Change memory configuration
* Use a different compiler/toolchain

Otherwise:

* Simulation may fail
* Results may be incorrect

---

### 🔴 Tool Compatibility

Simulation scripts are designed for:

* **Cadence Xcelium 23.03.007**
* **Xcelium SimVision**

If unavailable:

* Scripts must be adapted for other simulators
  (e.g., ModelSim, Verilator)

---

## 🚀 Setup Instructions

### STEP 1: Clone the Repository

```bash
git clone <repo-url>
cd <repo>
```

---

### STEP 2: Compile Firmware

```bash
cd sw/sparkRV_proj
source compile_code.sh
```

This will:

* Verify the RISC-V toolchain
* Compile firmware from `main.c`
* Generate `.mem` files
* Copy them to:

```
sim/mem_init_files/
```

---

### STEP 3: Run Behavioral Simulation

```bash
cd sim/integ_rv_noc
source run_sim.sh
```

Output:

```
waves.shm
```

---

### STEP 4: View Waveforms (GUI)

```bash
source view_sim.sh
```

* Requires graphical interface (e.g., X2GO)
* Opens **SimVision**

To load signals:

* Right-click waveform window
* Select **Load Signals**
* Load:

```
wave_sparkRV_2clk_2x1x1.svwf
```

---

## 📊 Simulation Notes

* 2-core configuration (2×1×1 topology)
* Packet-based communication
* Dual clock domains
* Text-based packet logging for verification

---

## 📁 Repository Structure

```
rtl/
├── top/         → Top-level integration + SWAN interface + RV wrapper
├── noc/         → Router, SWAN logic, interconnect
├── uart/        → Asynchronous serial link
├── pe/          → NEORV32 + memory
├── clk_gate/    → Clock gating model
├── fifo/        → FIFO modules
├── rst/         → Reset logic
└── misc/        → 7-segment display (FPGA)

tb/
└── integ_rv_noc/ → Simulation testbench

sim/
├── mem_init_files/ → Memory initialization files
└── integ_rv_noc/   → Simulation scripts

sw/
├── sparkRV_proj/   → Firmware + build scripts
└── *.*             → NEORV32 files

xdc/
└── *.*             → FPGA constraints

fpga/
└── bitstream/      → FPGA demo bitstreams

misc/
└── cfg_make/       → Makefiles for toolchain
```

---

## 🔬 Reproducibility Notes

This repository enables **reproducibility of the SWAN simulation framework and setup**, not the full application-level software used in the paper.

* The provided example demonstrates:

  * End-to-end packet transfer
  * Routing and interconnect behavior
  * Hardware-level verification

👉 Users can modify and extend the firmware (`main.c`, RTL) to implement their own experiments.

---

## 📚 Acknowledgements

NEORV32:
https://github.com/stnolting/neorv32/tree/v1.10.5
Licensed under BSD 3-Clause

Synchronous FIFO:
https://www.beyond-circuits.com/wordpress/2009/10/synchronous-fifo/

---

## 📜 License

MIT License

Copyright (c) 2026 Sohail, Sameed (UT-EEMCS)

---

## 📖 Citation

If you use this work, please cite the corresponding paper.

---

🚀 SWAN • RISC-V • NoC • FPGA/Simulation Framework
