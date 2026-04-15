# ⚡ SWAN FPGA Implementation

**How to set up and run the SWAN + NEORV32 FPGA demo on Boolean Boards**

![Vivado](https://img.shields.io/badge/Tool-Vivado-blue)
![FPGA](https://img.shields.io/badge/FPGA-xc7s50csga324--1-green)
![Language](https://img.shields.io/badge/Language-Verilog-orange)
![Status](https://img.shields.io/badge/Status-Demo-yellow)

*Reproducible digital design flow for neuromorphic / RISC-V FPGA systems*

---

## 📌 Overview

This demo runs a **pre-built bitstream** on **two Boolean FPGA boards** connected via the SWAN asynchronous interconnect (4-lane).

### Nodes:

* **Node (0,0,0)** → Sender + Packet Verifier
* **Node (1,0,0)** → Echo Node

### 🔁 Functionality

1. Node **(0,0,0)** sends packets
2. Node **(1,0,0)** receives and echoes them back (after updating the address field / delta field)
3. Node **(0,0,0)** verifies the returned packets

* Total packets: **100 million (0x05F5_E100)**

---

## 🖼️ Hardware Setup

![FPGA setup for demo](SWAN_2Core_BooleanBoard.png)

**Figure:** Dual FPGA setup showing:

* EAST ↔ WEST PMOD interconnect (exact pin connections/locations on the board are provided as comments in the `.xdc` file)
* Node (0,0,0) → Sender/Verifier
* Node (1,0,0) → Echo Node

---

## 🧰 Requirements

* 2 × Boolean FPGA boards (`xc7s50csga324-1`) [Boolean Board Details](https://www.realdigital.org/hardware/boolean)
* 2 × USB cables [USB Cable Details](https://www.digikey.nl/nl/products/detail/digilent-inc/310-053/4428835?gclsrc=aw.ds&gad_source=1&gad_campaignid=19716254610&gbraid=0AAAAADrbLlhE5G-AZHY9j7Zu92kFFPq1P&gclid=CjwKCAjw7vzOBhBxEiwAc7WNr-MAjmCfaePkYdhIfHE3q5tBL-5oq0ll50zvK60SVM2MDCOgaGtvYxoC-vgQAvD_BwE)
* 1 × Digilent 2×6 PMOD cable [PMOD Cable Details](https://digilent.com/shop/2x6-pin-to-dual-6-pin-pmod-splitter-cable/?srsltid=AfmBOor8VmGXumsc0wAR8Bn2stO_9pSl4Xxe1Mx1Vw4qMgZxN037E_Ny)
* Pre-built `.bit` files

---

## 🎛️ Step 1: Configure Switches

### Node (0,0,0) / Left / East

```
SW15:SW0 = 16'h0000
```

### Node (1,0,0) / Right / West

```
SW15:SW0 = 16'h0100
```

---

## 🔌 Step 2: Connect the Boards

* Connect the PMOD cable:

  * **EAST (Node (0,0,0))** → **WEST (Node (1,0,0))**

⚠️ Ensure correct cable orientation

---

## 🔧 Step 3: Program the FPGAs

Open **Vivado Hardware Manager** and program:

### Node (1,0,0) / Echo (program first)

```
sparkrv_fpga_top.bit
```

### Node (0,0,0) / Sender (program next)

```
sparkrv_fpga_top.bit
```

The demo starts automatically.

---

## 📊 Expected Output

### Node (0,0,0)

* Sends 100 million packets
* Verifies returned packets

### Node (1,0,0)

* Receives packets
* Updates the address field
* Sends them back

---

## ✅ Success Criteria

* **LD0 LED ON** → All packets verified
* **7-Segment Display:**

```
0x05F5_E100
```

Shown on both boards:

* Sender → packets sent
* Echo → packets processed

---

## 📁 Repository Structure

```
bitstreams/
├── sparkrv_fpga_top.bit
```

---

## 🔬 Notes

* Fully hardware-based demo
* No software interaction required
* Packet verification is done on the FPGA

