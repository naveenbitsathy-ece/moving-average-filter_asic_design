# 4-Tap Moving Average Filter — Digital ASIC Design Flow (90 nm CMOS)

![Technology](https://img.shields.io/badge/Technology-90nm%20CMOS-blue)
![Tools](https://img.shields.io/badge/Tools-Cadence%20Genus%20%26%20Innovus%2021.15-orange)
![Clock](https://img.shields.io/badge/Clock-100%20MHz%20(10%20ns)-brightgreen)
![Area](https://img.shields.io/badge/Logic%20Area-2300.219%20%C2%B5m%C2%B2-informational)
![Power](https://img.shields.io/badge/Total%20Power-0.1626%20mW%20(Vectorless)-yellow)
![GDSII](https://img.shields.io/badge/GDSII-moving__average.gds-success)

> **Quick Specs:** Top Module `moving_average` • **4-Tap, 15-Bit** FIR Moving Average Filter (`34` I/O pins) • **90 nm CMOS** (`VDD = 0.9 V`) • **100 MHz** (`10.0 ns` period) • **171** logic cells (`271` total incl. physical cells) / **1,013** NAND2-eq. gates • **Post-Route Setup WNS:** `+4.013 ns` (`0` violations) • **Post-Route Hold WNS:** `-0.070 ns` (`45` reg2reg violations) • **Vectorless Power:** `0.1626 mW`

---

## Table of Contents

- [1. Project Overview](#1-project-overview)
- [2. Project Architecture](#2-project-architecture)
- [3. Tools and Technologies](#3-tools-and-technologies)
- [4. Complete ASIC Design Flow](#4-complete-asic-design-flow)
- [5. Synthesis Flow Using Cadence Genus](#5-synthesis-flow-using-cadence-genus)
- [6. Physical Design Flow Using Cadence Innovus](#6-physical-design-flow-using-cadence-innovus)
- [7. Timing Analysis](#7-timing-analysis)
- [8. Power Analysis](#8-power-analysis)
- [9. Area Analysis](#9-area-analysis)
- [10. Final GDS Generation](#10-final-gds-generation)
- [11. Repository Structure](#11-repository-structure)
- [12. Results and Design Summary](#12-results-and-design-summary)
- [Visual Walkthrough / Layout Gallery](#visual-walkthrough--layout-gallery)
- [13. Conclusion](#13-conclusion)

---

## 1. Project Overview

This project implements a **4-tap, 15-bit Moving Average Filter** (`moving_average`) as a digital Application-Specific Integrated Circuit (ASIC) targeting a **90 nm CMOS** technology library. The design follows the **Cadence Semi-Custom ASIC Design Flow**, progressing from Register Transfer Level (RTL) modeling in Verilog HDL through functional verification, RTL synthesis (**Cadence Genus**), physical design (**Cadence Innovus 21.15** — Floorplanning, Power Planning, Placement, Clock Tree Synthesis, Routing), static timing and vectorless power analysis, and final GDSII export ([moving_average.gds](moving_average.gds)).

| Parameter | Specification | Source |
| :--- | :--- | :--- |
| **Top Module** | `moving_average` ([filter_design.v](filter_design.v)) | [filter_design.v](filter_design.v), [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Design Function** | 4-Tap (`N = 4`), 15-Bit (`DATA_WIDTH = 15`) Unsigned Moving Average Filter | [filter_design.v](filter_design.v) |
| **I/O Interface (`34` pins)** | `clk`, `rst_n`, `sample_valid`, `sample_in[14:0]`, `output_valid`, `sample_out[14:0]` | [filter_design.v](filter_design.v), [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Technology Node** | 90 nm CMOS (`VDD = 0.9 V`) | [post_route_setup_timing_report.txt](report/timing/post_route_setup_timing_report.txt), [moving_average_vectorless_power.rpt](report/power/moving_average_vectorless_power.rpt) |
| **Target Clock** | `10.000 ns` (`100 MHz`), `0.1 ns` uncertainty | [parameters.png](parameters.png), [moving_average_clock_report.txt](report/power/moving_average_clock_report.txt) |
| **HDL / Environment** | Verilog HDL on Linux x86_64 (`csh` environment) | Cadence Semi-Custom Flow |
| **Reference Flow Note** | The Cadence semi-custom lab notes (`cadence day 2 notes(Semi custom).pdf`) use a `Counter` example for generic command syntax; Sections 4–6 preserve those exact tool commands and library paths alongside the verified `moving_average` implementation outputs in [report/](report/) and [collect_reports.tcl](collect_reports.tcl). | Lab flow + repo reports |

---

## 2. Project Architecture

A **moving average filter** is a Finite Impulse Response (FIR) digital filter that smooths noisy signals by computing the arithmetic mean of a sliding window of consecutive input samples.

### Mathematical Equation

For a 4-tap moving average filter, the output $Y[n]$ at discrete time index $n$ is the average of the current input sample and the three preceding samples:

$$Y[n] = \frac{X[n] + X[n-1] + X[n-2] + X[n-3]}{4}$$

### Role of the Four Samples & Hardware Structure

- **$X[n]$**: Current 15-bit unsigned input sample (`sample_in[14:0]`) qualified by the `sample_valid` / `!output_valid` handshake in [filter_design.v](filter_design.v).
- **$X[n-1], X[n-2], X[n-3]$**: Three prior 15-bit samples stored in `delay_line[0:N-2]` (`delay_line_reg[0..2][14:0]`), accounting for 45 `DFFQX1` flip-flops alongside 15 `DFFQX1` output registers (`sample_out_reg[14:0]`) and 1 `DFFTRXL` (`output_valid_reg`) in the post-route netlist.
- **Adder Tree & Scaling**: Combinational `SUM_WIDTH = 17` (`DATA_WIDTH + $clog2(N)`) accumulator (`ADDFX1`, `ADDFXL`, `ADDHX1`) sums the zero-extended samples, and division by $4$ maps to a **right-shift by 2 bits** (`sum >> 2`), requiring no divider hardware. Reset (`!rst_n`) is synchronous on `posedge clk`.

```mermaid
flowchart LR
    IN["sample_in[14:0]<br/>X[n]"] --> D0["delay_line_reg[0]<br/>X[n-1]"]
    D0 --> D1["delay_line_reg[1]<br/>X[n-2]"]
    D1 --> D2["delay_line_reg[2]<br/>X[n-3]"]

    IN --> ADD["15-Bit Adder Chain<br/>(ADDFXL / ADDFX1 / ADDHX1)"]
    D0 --> ADD
    D1 --> ADD
    D2 --> ADD

    ADD --> DIV["Scale by 1/4<br/>(>> 2 bit shift)"]
    DIV --> OUTREG["sample_out_reg[14:0]<br/>(DFFQX1)"]
    OUTREG --> OUT["sample_out[14:0]<br/>Y[n]"]

    CTRL["clk, rst_n,<br/>sample_valid"] --> VALREG["output_valid_reg<br/>(DFFTRXL)"]
    VALREG --> OVAL["output_valid"]
```

---

## 3. Tools and Technologies

| Tool / Technology | Purpose in the Flow |
| :--- | :--- |
| **Verilog HDL** | RTL behavioral modeling (`moving_average`) and functional testbench verification. |
| **Cadence Incisive / Xcelium (`nclaunch` / `xrun`)** | Functional verification—compiling, elaborating, and simulating the Verilog RTL and testbench via waveforms *(documented in the semi-custom flow notes)*. |
| **Cadence Genus** | RTL synthesis—translating Verilog HDL into a 90 nm gate-level netlist (`_netlist.v`) and output constraints (`_output_constraints.sdc`) against `slow.lib`. |
| **Cadence Innovus (`v21.15-s110_1`)** | Physical design—MMMC setup, floorplanning, power planning, physical/standard-cell placement, CTS, NanoRoute routing, `timeDesign` STA, `summaryReport`, and GDSII export. |
| **Cadence Voltus (`v21.15-s076_1`)** | Vectorless power calculation invoked via Innovus `report_power` (`dynamic_vectorless` mode, `VDD = 0.9 V`). |
| **90 nm CMOS Technology Library** | Standard-cell timing/power libraries (`slow.lib`, `fast.lib`), physical LEFs, and `captable` under `/home/install/FOUNDRY/digital/90nm/dig/`. |
| **Linux (`csh`)** | Hosts the Cadence EDA suite (`source /home/install/cshrc`). |

---

## 4. Complete ASIC Design Flow

```mermaid
flowchart TD
    A["1. Specification & RTL Coding (Verilog)"] --> B["2. Functional Simulation (nclaunch / xrun)"]
    B --> C["3. RTL Synthesis (Cadence Genus)<br/>syn_generic → syn_map → syn_opt"]
    C --> D["4. Innovus Import & MMMC Setup<br/>wc (slow.lib) / bc (fast.lib)"]
    D --> E["5. Floorplanning & Power Planning<br/>Ratio 1.0, Util 0.7, M8/M9 Rings & Stripes"]
    E --> F["6. Physical Cells & Placement<br/>FILL1/FILL2 Endcaps, FILL4 Well Taps"]
    F --> G["7. Pre-CTS Timing & ECO Optimization"]
    G --> H["8. Clock Tree Synthesis (CTS) & Post-CTS STA"]
    H --> I["9. Routing (NanoRoute: Timing & SI Driven)"]
    I --> J["10. Post-Route RC Extraction, STA & Voltus Power"]
    J --> K["11. Export Design (.enc) & GDSII (moving_average.gds)"]
```

### Relationship Between Synthesis and Physical Design

- **RTL Synthesis (Cadence Genus)** maps Verilog RTL into a **logical gate-level netlist** of 90 nm standard cells (`ADDFX1`, `ADDFXL`, `AO22XL`, `DFFQX1`, etc.) using statistical wire-load models because cell coordinates are not yet known.
- **Physical Design (Cadence Innovus)** places those cells onto a 2D silicon core (`3300.084 µm²`), builds the `VDD`/`VSS` power grid, inserts physical endcap/well-tap cells, synthesizes the clock tree, and routes `Metal1`–`Metal4` signal interconnects (`3325.6150 µm` total wirelength) so real RC parasitics replace pre-layout estimates.

### Stage-by-Stage Breakdown

#### Stage 1: Specification & RTL Coding
- **Purpose:** Define the 4-tap, 15-bit filter interface (`clk`, `rst_n`, `sample_valid`, `sample_in[14:0]`, `output_valid`, `sample_out[14:0]`) and write synthesizable Verilog RTL plus a verification testbench.
- **Working Directory Setup:** `simulation/`, `synthesis/`, and `pd/` (in the Cadence workspace).
- **Repo Files:** [filter_design.v](filter_design.v) (`moving_average`) and [tb_moving_average.v](tb_moving_average.v) (`tb_moving_average`).

#### Stage 2: Functional Simulation
- **Purpose:** Verify functional behavior via compilation (`worklib`), elaboration, and waveform simulation (`10 ns` clock period, reset, and sample handshake sequence `15, 25, 35, 45, 55, 65` in [tb_moving_average.v](tb_moving_average.v)) before synthesis.
- **Tool Used:** Cadence Incisive / Xcelium (`nclaunch` or `xrun`).
- **Commands (from flow notes):**
  ```csh
  csh
  source /home/install/cshrc
  nclaunch -new   # First time only; use `nclaunch` subsequently
  ```
  Or directly via `xrun`:
  ```csh
  xrun filter_design.v tb_moving_average.v -access +rwc -gui
  ```
- **Note:** Simulation waveform screenshots are not included in this repository.

#### Stage 3: RTL Synthesis
- **Purpose:** Translate verified Verilog RTL into a constrained 90 nm standard-cell netlist.
- **Tool Used:** Cadence Genus.
- **Inputs:** `<design>.v`, `<design>_input_constraints.sdc`, `script.tcl`, `/home/install/FOUNDRY/digital/90nm/dig/lib/slow.lib`.
- **Outputs:** `<design>_netlist.v`, `<design>_output_constraints.sdc`, and synthesis area/power/gates/timing reports.

#### Stage 4: Physical Design (Implementation)
- **Purpose:** Convert the synthesized netlist into a placed, clock-balanced, routed layout and export GDSII.
- **Tool Used:** Cadence Innovus 21.15.
- **Inputs:** `<design>_netlist.v`, `<design>_output_constraints.sdc`, 90 nm LEF files, `slow.lib`, `fast.lib`, `captable`.
- **Outputs:** Saved database (`*.enc`), automated reports via [collect_reports.tcl](collect_reports.tcl), and GDSII ([moving_average.gds](moving_average.gds)).

---

## 5. Synthesis Flow Using Cadence Genus

In the documented flow, only the design RTL file (not the testbench) is copied from `simulation/` into `synthesis/`.

### 5.1 Design Constraints (`parameters.png` & `_input_constraints.sdc`)

The timing constraints applied to `moving_average` are captured in [parameters.png](parameters.png) and corroborated by the Innovus timing/clock reports (`10.000 ns` period, `0.100 ns` uncertainty, `1.000 ns` input delay):

![Important Constraint Parameters](parameters.png)

| Constraint | Value (`moving_average`) | Flow-Note Reference (`Counter` template) |
| :--- | :--- | :--- |
| **Clock Period / Frequency** | `10 ns` / `100 MHz` | `2 ns` (`create_clock -period 2 -waveform {0 1}`) |
| **Clock Uncertainty** | `0.1 ns` | `0.01 ns` |
| **Input Delay** | `1 ns` | `0.8 ns` |
| **Output Delay** | `1 ns` | `0.8 ns` |
| **Input Transition** | `0.12 ns` | `0.12 ns` |

<details>
<summary><strong>Documented SDC Template &amp; Genus Tcl Script (<code>_input_constraints.sdc</code> &amp; <code>script.tcl</code>)</strong></summary>

#### Input Constraints Template (`<design>_input_constraints.sdc`)
```tcl
# Clock definition (lab-note template uses period = 2 ns; moving_average uses 10 ns / 100 MHz)
create_clock -name clk -period 2 -waveform {0 1} [get_ports "clk"]
set_clock_transition -rise 0.1 [get_clocks "clk"]
set_clock_transition -fall 0.1 [get_clocks "clk"]
set_clock_uncertainty 0.01 [get_ports "clk"]

# Input/output transitions and delays
set_input_transition 0.12 [all_inputs]
set_input_delay -max 0.8 [get_ports "<input_ports>"] -clock [get_clocks "clk"]
set_output_delay -max 0.8 [get_ports "<output_ports>"] -clock [get_clocks "clk"]

# Load and fanout constraints
set_load 0.15 [all_outputs]
set_max_fanout 20.00 [current_design]
```

#### Synthesis Tcl Script (`script.tcl`)
```tcl
# Read 90 nm technology library
read_libs /home/install/FOUNDRY/digital/90nm/dig/lib/slow.lib

# Read and elaborate RTL
read_hdl <design>.v
elaborate

# Read timing constraints
read_sdc <design>_input_constraints.sdc

# Set synthesis effort levels
set_db syn_generic_effort medium
set_db syn_map_effort medium
set_db syn_opt_effort medium

# Execute synthesis stages
syn_generic
syn_map
syn_opt

# Generate synthesis reports
report_timing > <design>_timing.rep
report_area   > <design>_area.rep
report_power  > <design>_power.rep
report_gates  > <design>_gates.rep

# Write outputs for physical design
write_hdl > <design>_netlist.v
write_sdc > <design>_output_constraints.sdc

# Launch GUI to inspect schematic
gui_show
```

#### Running Cadence Genus
```csh
cd synthesis/
csh
source /home/install/cshrc
genus
# Inside the Genus shell:
source script.tcl
```

</details>

### 5.2 Synthesis Stages & Synthesized Schematic

| Operation / File | Description |
| :--- | :--- |
| **`syn_generic`** | Translates RTL into generic, technology-independent logic gates. |
| **`syn_map`** | Maps generic logic onto 90 nm CMOS standard cells from `slow.lib`. |
| **`syn_opt`** | Optimizes the mapped netlist to meet timing while minimizing area and power. |
| **`<design>_netlist.v`** | Gate-level structural Verilog netlist fed into Innovus. |
| **`<design>_output_constraints.sdc`** | Updated SDC constraints generated by Genus for Innovus. |
| **`_area.rep` / `_gates.rep` / `_power.rep` / `_timing.rep`** | Synthesis-level cell area, gate count, power, and STA reports. |

Below is the synthesized gate-level schematic of the 4-tap moving average filter generated in Cadence Genus (`gui_show`), showing the multi-bit adder tree and output registers:

![Synthesized Gate-Level Schematic in Cadence Genus](schematic_design.png)

---

## 6. Physical Design Flow Using Cadence Innovus

Copy `<design>_netlist.v` and `<design>_output_constraints.sdc` from `synthesis/` into `pd/` and launch Innovus 21.15:

```csh
cd pd/
csh
source /home/install/cshrc
innovus
```

### 6.1 Design Import & MMMC Configuration
- **Netlist:** `File → Import Design` → Select `<design>_netlist.v`, set **Top Cell** to `Auto Assign`.
- **Technology / Physical Libraries (LEF):** Load LEFs from `/home/install/FOUNDRY/digital/90nm/dig/lef/`.
- **Power / Ground Nets:** Power Net `VDD` (`0.9 V` in `slow.lib`) and Ground Net `VSS`.
- **MMMC (Multi-Mode Multi-Corner) Setup:**
  - **Library Sets:** `max_lib` (`slow.lib`) and `min_lib` (`fast.lib`) from `/home/install/FOUNDRY/digital/90nm/dig/lib/`.
  - **RC Corners:** `rc` corner with 90 nm `captable` (`125` °C max corner in flow notes).
  - **Delay Corners:** `max_delay` (`rc` + `max_lib`) and `min_delay` (`rc` + `min_lib`).
  - **Constraint Mode:** `constraints_sdc` loading `<design>_output_constraints.sdc`.
  - **Analysis Views:** `wc` (Worst Case / Setup) and `bc` (Best Case / Hold).

### 6.2 Floorplanning
- **Menu Path:** `Floorplan → Specify Floorplan`
- **Documented Settings:** Aspect Ratio (`H/W`) = `1.0`, Core Utilization = `0.7` (`70%`), Core-to-Die margins = `5` to `8` (do not set below `5` or above `8`).
- **Achieved Dimensions ([moving_average_summary.rpt](report/area/moving_average_summary.rpt)):** Core Area = `3300.084 µm²` (`20` cell rows), Chip Area = `5183.924 µm²`, Core Density (excl. physical cells) = `69.702%`.

### 6.3 Power Planning
1. **Connect Global Nets:** `Power → Connect Global Nets` → Bind `VDD` and `VSS` pins to global nets `VDD` and `VSS`.
2. **Add Power Rings:** `Power → Power Planning → Add Ring` → `VDD`, `VSS` on `Metal 9` (`M9`, Top/Bottom) and `Metal 8` (`M8`, Left/Right).
3. **Add Power Stripes:** `Power → Power Planning → Add Stripe` → `VDD`, `VSS` (Vertical on `Metal 8`, Horizontal on `Metal 9`).
4. **Special Route:** `Power → Route → Special Route` → Route `VDD` and `VSS` down to the `Metal1` standard-cell rails (power net distribution also utilizes `Metal6`, `Metal8`, and `Metal9` in [moving_average_summary.rpt](report/area/moving_average_summary.rpt)).

### 6.4 Physical Cell Placement & Standard-Cell Placement
1. **Add Endcaps (`Place → Physical Cell → Add Endcap`):** Pre-cap `FILL1` (`20` placed), Post-cap `FILL2` (`20` placed).
2. **Add Well Taps (`Place → Physical Cell → Add Well Tap`):** Cell `FILL4` (`60` placed) at interval `32`.
3. **Standard-Cell Placement (`Place → Place Standard Cell`):** Full placement with **Place I/O pins** enabled (`34` I/O pins placed, `0` unplaced).

The Innovus layout capture below shows the floorplan, `VDD`/`VSS` power rings and stripes, peripheral I/O pin arrows, and placed standard-cell rows with instance labels:

![Innovus Floorplan, Power Grid, and Placed Standard Cells](Physical_design.png)

### 6.5 Pre-CTS Timing Analysis & Optimization
- **Report Timing:** `Timing → Report Timing` → Design Stage: `Pre-CTS`, Analysis Type: `Setup` (and `Hold`).
- **Optimization:** `ECO → Optimize Design` → `Pre-CTS`.
- *Observed Pre-CTS Result:* Setup WNS = `+4.020 ns` (`0` violating paths), Hold WNS = `-0.071 ns` (`45` reg2reg violations), `0` DRVs ([preCTS_setup.summary.txt](report/timing/preCTS_setup.summary.txt), [preCTS_hold_hold.summary.txt](report/timing/preCTS_hold_hold.summary.txt)).

### 6.6 Clock Tree Synthesis (CTS) & Post-CTS Timing
- **Purpose:** Distribute `clk` from the root to all `61` sequential flip-flops (`60` `DFFQX1` + `1` `DFFTRXL`) with balanced skew and controlled latency.
- **Tool Action:** `Clock → Clock Tree Debugger` (CTD Config → `OK` → `Yes`).
- **Post-CTS Checks & Optimization:** `Timing → Report Timing` → `Post-CTS` (`Setup` & `Hold`); run `ECO → Optimize Design` → `Post-CTS` → `Hold` if hold violations occur.

Below is the **Clock Tree Debugger (CTD)** view from Cadence Innovus illustrating the clock root fanning out to all leaf registers:

![Clock Tree Debugger View in Cadence Innovus](Clock_tree_synthesis.png)

### 6.7 Routing (NanoRoute) & Post-Route Timing
- **Tool Action:** `Route → NanoRoute → Route` with **Timing Driven** and **SI Driven** enabled.
- **Analysis Mode:** `Tools → Set Mode → Specify Analysis Mode` → Enable **On-Chip Variation (OCV)** and **Clock Path Pessimism Removal (CPPR)**.
- **Post-Route STA & Automated Report Collection:** Run `timeDesign -postRoute` (Setup & Hold) and [collect_reports.tcl](collect_reports.tcl) to archive area, power, and timing reports under [report/](report/).

The routed Innovus layout views below show the multi-layer metal routing grid (`Metal1`–`Metal4` signal routes + `Metal6`/`Metal8`/`Metal9` power distribution) across the 20 standard-cell rows:

![Innovus Routed Layout with Grid Overlay](Physical_design_1.png)

<details>
<summary><strong>Automated Report Collection Script (<code>collect_reports.tcl</code>)</strong></summary>

[collect_reports.tcl](collect_reports.tcl) automates post-implementation report export in Cadence Innovus 21.15 across three directories:
1. **Area (`report/area/`):** `report_area -detail`, `report_area`, `reportGateCount -stdCellOnly`, `summaryReport -noHtml`, and a Tcl-generated `Cell Type / Count` breakdown.
2. **Power (`report/power/`):** `report_clocks`, `set_power_analysis_mode -method dynamic_vectorless -default_frequency 100`, `set_default_switching_activity -period 10`, `report_power`, and `report_power -leakage`.
3. **Timing (`report/timing/`):** `timeDesign` across `-preCTS`, `-postCTS`, and `-postRoute` for both Setup and Hold (`-numPaths 50`), plus gzip-to-text decompression.

</details>

### 6.8 Parasitic Extraction & Final Verification Note
- During Post-Route `timeDesign`, Innovus automatically ran low-effort RC extraction (`3001` resistors, `3093` ground capacitances, `3584` coupling capacitances; see [post_route_setup_timing_report.txt](report/timing/post_route_setup_timing_report.txt)) and Voltus used `design.spef3` ([moving_average_vectorless_power.rpt](report/power/moving_average_vectorless_power.rpt)).
- **Important Sign-off Note:** Standalone physical **DRC** (Design Rule Check) and **LVS** (Layout Versus Schematic) sign-off reports (e.g., Pegasus/Calibre/Assura) are **not present** in this repository. Accordingly, DRC/LVS sign-off and silicon tape-out are **not** claimed.

### 6.9 Save Design Database & Export GDSII
1. **Save Innovus Database:** `File → Save Design` → `<design>.enc`.
2. **Export GDSII:** `File → Save → GDS/OASIS` with the 90 nm `streamOut.map` file, producing [moving_average.gds](moving_average.gds) (`239,958` bytes).

---

## 7. Timing Analysis

Static Timing Analysis (STA) verifies signal arrival against clock capture requirements under worst-case (`wc`, `slow.lib`) setup and best-case (`bc`, `fast.lib`) hold corners.

### Key Timing Stages & Concepts

| Stage | Description |
| :--- | :--- |
| **Pre-CTS** | Ideal clock (zero skew/latency) with estimated interconnect delays; primarily checks **Setup**. |
| **Post-CTS** | Evaluates timing after clock tree insertion. *(Note: In the archived reports, `moving_average_clock_report.txt` lists `Propagated = n`, and `collect_reports.tcl` re-ran all three `timeDesign` stages on the final session, so `Pre-CTS` and `Post-CTS` summary numbers match.)* |
| **Post-Route** | Uses NanoRoute routed geometry, extracted RC parasitics (`3001` R, `3093` Cg, `3584` Cc), and **SI-aware** (`SIAware = true`) delay calculation in MMMC OCV mode. |

- **Setup vs. Hold:** Setup (`wc`) ensures data arrives before `Period - Setup - Uncertainty` (`10.000 - 0.207 - 0.100 = 9.693 ns`). Hold (`bc`) ensures data does not race through and corrupt the next edge (`Hold + Uncertainty`).
- **WNS vs. Propagation Delay:** **WNS (Worst Negative Slack)** is the margin `Required Time − Arrival Time` on the worst path (positive = timing met; negative = violation). It is **not** the combinational propagation delay—the worst-case `all` arrival time is `5.680 ns` (`4.680 ns` logic delay after `1.000 ns` input delay), yielding `+4.013 ns` setup WNS.
- **TNS & DRV:** **TNS** sums all negative slacks (`0.000 ns` for setup; `-2.857 ns` across `45` reg2reg hold paths post-route). **DRVs** (`max_cap`, `max_tran`, `max_fanout`, `max_length`) are all **0** across all stages.

---

## 8. Power Analysis

Power analysis was executed inside Innovus using **Cadence Voltus (`v21.15-s076_1`)** in **vectorless** mode (`dynamic_vectorless`, `100 MHz` / `10 ns` period, primary input and sequential switching activity = `0.200000`, `VDD = 0.9 V`, `slow.lib`, `design.spef3`; see [moving_average_vectorless_power.rpt](report/power/moving_average_vectorless_power.rpt)):

1. **Internal Power (`0.12934596 mW`, `79.54%`):** Short-circuit and internal cell node switching inside standard cells.
2. **Switching Power (`0.02156771 mW`, `13.26%`):** Charging/discharging external net capacitances (`Total Cap = 2.19756e-12 F`).
3. **Leakage Power (`0.01170799 mW`, `7.20%`):** Static sub-threshold and gate leakage. *(Note: [moving_average_leakage.rpt](report/power/moving_average_leakage.rpt) is `0` bytes, so standalone leakage report output is `Not available`, while leakage power is fully reported inside [moving_average_vectorless_power.rpt](report/power/moving_average_vectorless_power.rpt).)*

> **Vectorless vs. Simulation-Based Power:** No VCD/SAIF toggle file (`Activity File: N.A.`) was supplied; all power numbers in this repository are **vectorless** estimates.

---

## 9. Area Analysis

| Metric | Definition | Value (`moving_average`) | Source |
| :--- | :--- | :--- | :--- |
| **Logic Standard-Cell Area** | Area of mapped logic & sequential cells only (excl. physical cells) | `2300.219 µm²` | [moving_average_area.rpt](report/area/moving_average_area.rpt), [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Total Standard-Cell Area** | Logic cells + physical cells (`FILL1`, `FILL2`, `FILL4`) | `2527.289 µm²` | [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Logic Instance Count** | Mapped logic & sequential standard-cell instances | `171` | [moving_average_area.rpt](report/area/moving_average_area.rpt), [moving_average_gate_count.rpt](report/area/moving_average_gate_count.rpt) |
| **Total Placed Instances** | `171` logic cells + `100` physical cells (`FILL1`/`2`/`4`) | `271` | [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Equivalent Gate Count** | Area-normalized NAND2 equivalents (`2.2707 µm²/gate`, `stdCellOnly`) | `1013` gates | [moving_average_gate_count.rpt](report/area/moving_average_gate_count.rpt) |
| **Core Area** | Floorplan area (`20` cell rows) allocated for placement & routing | `3300.084 µm²` | [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Chip (Die) Area** | Total die area including I/O margin and power rings | `5183.924 µm²` | [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |

---

## 10. Final GDS Generation

At the end of the Innovus flow, the routed physical layout was exported to [moving_average.gds](moving_average.gds) (`239,958` bytes). GDSII is the binary polygon stream format representing all active, poly, contact, metal, and via geometries across the chip.

![Final Post-Route ASIC Layout for GDSII Export](Physical_design_2.png)

*(Note: This project completes GDSII generation and post-route RC/timing/power reporting; it does not claim foundry tape-out, fabrication, or DRC/LVS sign-off.)*

---

## 11. Repository Structure

The documented Cadence lab workspace uses `simulation/`, `synthesis/`, and `pd/` directories on the Linux CAD server (Sections 4–6). In this repository, the Verilog RTL, testbench, exported GDSII, GUI captures, report-collection Tcl script, and full report tree are organized as follows:

```text
ASIC_design1/
├── README.md                                        # Project documentation (this file)
├── filter_design.v                                  # Synthesizable 4-tap, 15-bit moving_average Verilog RTL
├── tb_moving_average.v                              # Verilog testbench (10 ns clock, handshake stimulus)
├── collect_reports.tcl                              # Innovus 21.15 Tcl script for area, power & timing reports
├── moving_average.gds                               # Exported 90 nm GDSII layout (239,958 bytes)
├── parameters.png                                   # Constraint parameters summary screenshot
├── schematic_design.png                             # Cadence Genus synthesized gate-level schematic
├── Physical_design.png                              # Innovus floorplan, power grid & placed cells view
├── Clock_tree_synthesis.png                         # Innovus Clock Tree Debugger (CTD) view
├── Physical_design_1.png                            # Innovus routed layout with routing grid overlay
├── Physical_design_2.png                            # Innovus final post-route layout (clean view)
└── report/
    ├── area/
    │   ├── moving_average_area.rpt                  # Logic instance count (171) & area (2300.219 µm²)
    │   ├── moving_average_area_detail.rpt           # Area breakdown (comb, flop, buffer)
    │   ├── moving_average_cell_breakdown.rpt        # Cell-type instance counts (271 total)
    │   ├── moving_average_gate_count.rpt            # NAND2-equivalent gate count (1013 gates)
    │   └── moving_average_summary.rpt               # Full Innovus summaryReport (core/chip area, wirelength, density)
    ├── power/
    │   ├── moving_average_clock_report.rpt          # Innovus clock report (10.000 ns period)
    │   ├── moving_average_clock_report.txt          # Innovus clock report (from collect_reports.tcl)
    │   ├── moving_average_leakage.rpt               # Empty (0 bytes — leakage reported in vectorless_power.rpt)
    │   └── moving_average_vectorless_power.rpt      # Voltus vectorless power report (0.1626 mW @ 0.9 V)
    └── timing/
        ├── Pre-CTS_setup_timing_report.txt          # Pre-CTS setup log & timeDesign summary
        ├── pre-CTS_hold_timing_report.txt           # Pre-CTS hold log & timeDesign summary
        ├── Post-CTS_setup_timing_report.txt         # Post-CTS setup log & timeDesign summary
        ├── Post-CTS_Hold_timing_report.txt          # Post-CTS hold log & timeDesign summary
        ├── post_route_setup_timing_report.txt       # Post-Route RC-extracted SI setup log & summary
        ├── post_route_hold_timing_report.txt        # Post-Route RC-extracted SI hold log & summary
        ├── preCTS_setup.{summary.txt,slk,*.tarpt.txt}
        ├── preCTS_hold_hold.{summary.txt,slk} / preCTS_hold_*_hold.tarpt.txt
        ├── postCTS_setup.{summary.txt,slk,*.tarpt.txt}
        ├── postCTS_hold_hold.{summary.txt,slk} / postCTS_hold_*_hold.tarpt.txt
        ├── postRoute_setup.{summary.txt,slk,cap.txt,tran.txt,fanout.txt,length.txt,*.tarpt.txt}
        ├── postRoute_hold_hold.{summary.txt,slk} / postRoute_hold_*_hold.tarpt.txt
        └── moving_average_*.{slk,rpt,gz}            # Additional/compressed Innovus timing exports
```

---

## 12. Results and Design Summary

All metrics below are extracted directly from the verified report files in [report/](report/).

### 12.1 Overall Design, Area, Power & Sign-off Summary

| Category | Metric | Verified Value | Source File |
| :--- | :--- | :--- | :--- |
| **Design** | Top Module / Tech / Voltage | `moving_average` / `90 nm CMOS` / `0.9 V` | [moving_average_summary.rpt](report/area/moving_average_summary.rpt), [moving_average_vectorless_power.rpt](report/power/moving_average_vectorless_power.rpt) |
| **Design** | Clock Period / Frequency | `10.000 ns` / `100 MHz` (`Propagated: n`) | [moving_average_clock_report.txt](report/power/moving_average_clock_report.txt) |
| **Design** | I/O Pins / Nets / Cell Rows | `34` I/O pins / `235` nets (`233` signal + `2` PG) / `20` rows | [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Area** | Logic Standard-Cell Area (excl. physical) | `2300.219 µm²` (`Comb: 1321.547`, `Flop: 974.130`, `Buf: 4.541`) | [moving_average_area_detail.rpt](report/area/moving_average_area_detail.rpt) |
| **Area** | Total Standard-Cell Area (incl. physical) | `2527.289 µm²` | [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Area** | Core Area / Chip (Die) Area | `3300.084 µm²` / `5183.924 µm²` | [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Area** | Density (Core incl. phys / Core excl. phys / Effective Util) | `76.583%` / `69.702%` / `74.852%` | [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Counts** | Logic Instances / Total Placed Instances | `171` logic cells / `271` total (`+100` `FILL1`/`2`/`4`) | [moving_average_area.rpt](report/area/moving_average_area.rpt), [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Counts** | Equivalent Gate Count (NAND2 eq.) | `1013` gates (`2.2707 µm²/gate`) | [moving_average_gate_count.rpt](report/area/moving_average_gate_count.rpt) |
| **Routing** | Total Signal Wire Length | `3325.6150 µm` (avg `14.1516 µm/net`, `M1`–`M4`) | [moving_average_summary.rpt](report/area/moving_average_summary.rpt) |
| **Power** | Total Power (Vectorless @ 100 MHz, 0.9 V) | `0.16262167 mW` (`0.1626 mW`) | [moving_average_vectorless_power.rpt](report/power/moving_average_vectorless_power.rpt) |
| **Power** | Internal / Switching / Leakage Power | `0.12934596 mW` (`79.54%`) / `0.02156771 mW` (`13.26%`) / `0.01170799 mW` (`7.20%`) | [moving_average_vectorless_power.rpt](report/power/moving_average_vectorless_power.rpt) |
| **Power** | Standalone Leakage Report | `Not available` (`0` bytes; see `vectorless_power.rpt` above) | [moving_average_leakage.rpt](report/power/moving_average_leakage.rpt) |
| **Power** | Simulation-Based Power (VCD/SAIF) | `Not available` (`Activity File: N.A.`; vectorless only) | [moving_average_vectorless_power.rpt](report/power/moving_average_vectorless_power.rpt) |
| **Output** | GDSII Layout | Generated (`moving_average.gds`, `239,958` bytes) | [moving_average.gds](moving_average.gds) |
| **Sign-off** | Standalone DRC / LVS Sign-off | `Not available` (no DRC/LVS sign-off reports in repo) | — |

### 12.2 Timing Comparison: Pre-CTS vs. Post-CTS vs. Post-Route

| Stage | Setup WNS `all` (ns) | Setup WNS `reg2reg` (ns) | Setup TNS / Viol. Paths | Hold WNS `all` & `reg2reg` (ns) | Hold WNS `default` (ns) | Hold TNS (ns) / Viol. Paths | DRVs (`cap`/`tran`/`fanout`/`len`) | Source |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **Pre-CTS** | `+4.020` | `+4.635` | `0.000` / `0 / 78` | `-0.071` | `+0.055` | `-2.947` / `45 / 78` | `0 / 0 / 0 / 0` | [preCTS_setup.summary.txt](report/timing/preCTS_setup.summary.txt), [preCTS_hold_hold.summary.txt](report/timing/preCTS_hold_hold.summary.txt) |
| **Post-CTS** | `+4.020` | `+4.635` | `0.000` / `0 / 78` | `-0.071` | `+0.055` | `-2.947` / `45 / 78` | `0 / 0 / 0 / 0` | [postCTS_setup.summary.txt](report/timing/postCTS_setup.summary.txt), [postCTS_hold_hold.summary.txt](report/timing/postCTS_hold_hold.summary.txt) |
| **Post-Route (SI + RC)** | `+4.013` | `+4.626` | `0.000` / `0 / 78` | `-0.070` | `+0.056` | `-2.857` / `45 / 78` | `0 / 0 / 0 / 0` | [postRoute_setup.summary.txt](report/timing/postRoute_setup.summary.txt), [postRoute_hold_hold.summary.txt](report/timing/postRoute_hold_hold.summary.txt) |

- **Critical Setup Path (`Post-Route`, `wc`):** `sample_in[2]` → `sample_out_reg[13]/D` (`1.000 ns` input delay + `4.680 ns` logic/net delay = `5.680 ns` arrival vs `9.693 ns` required; slack = `+4.013 ns`). Worst `reg2reg` setup path: `delay_line_reg[0][2]/Q` → `sample_out_reg[13]/D` (`5.067 ns` arrival; slack = `+4.626 ns`).
- **Worst Hold Violation (`Post-Route`, `bc`):** `delay_line_reg[1][0]/Q` → `g7708__1666` (`AO22XL`) → `delay_line_reg[1][0]/D` (`0.133 ns` arrival vs `0.203 ns` required; slack = `-0.070 ns`). `45` reg2reg hold paths require hold-buffer fixing (`optDesign -postCTS -hold` / `-postRoute -hold`) before sign-off.

<details>
<summary><strong>Raw Report Excerpts: Cell Breakdown, Power Breakdown, Wirelength &amp; Post-Route Critical Paths</strong></summary>

#### Standard-Cell Breakdown (`report/area/moving_average_summary.rpt` &amp; `moving_average_cell_breakdown.rpt`)
| Cell Type | Category | Instance Count | Total Area (µm²) |
| :--- | :--- | :---: | :---: |
| `DFFQX1` | Sequential (D Flip-Flop) | 60 | 953.6940 |
| `DFFTRXL` | Sequential (Resettable DFF) | 1 | 20.4363 |
| `AO22XL` | Combinational (AND-OR) | 60 | 454.1400 |
| `ADDFXL` | Combinational (Full Adder) | 29 | 570.7026 |
| `ADDFX1` | Combinational (Full Adder) | 13 | 255.8322 |
| `ADDHX1` | Combinational (Half Adder) | 1 | 12.1104 |
| `NOR2BX1` | Combinational | 2 | 9.0828 |
| `AND2X1` | Combinational | 1 | 4.5414 |
| `OAI21X1` | Combinational | 1 | 4.5414 |
| `OAI2BB1X1` | Combinational | 1 | 5.2983 |
| `CLKAND2X2` | Clock/Combinational Gate | 1 | 5.2983 |
| `BUFX2` | Buffer | 1 | 4.5414 |
| `FILL4` | Physical (Well Tap) | 60 | 181.6560 |
| `FILL2` | Physical (Post-Endcap) | 20 | 30.2760 |
| `FILL1` | Physical (Pre-Endcap) | 20 | 15.1380 |

#### Vectorless Power Breakdown (`report/power/moving_average_vectorless_power.rpt`)
```text
Total Internal Power:        0.12934596 mW   (79.5380%)
Total Switching Power:       0.02156771 mW   (13.2625%)
Total Leakage Power:         0.01170799 mW   ( 7.1995%)
Total Power:                 0.16262167 mW

Group            Internal    Switching    Leakage      Total   Percentage (%)
Sequential         0.1033      0.01047   0.006054     0.1198      73.68
Combinational     0.02605       0.0111   0.005654     0.0428      26.32
```

#### Wire Length & Power Net Distribution (`report/area/moving_average_summary.rpt`)
- **Signal Wire Length (`3325.6150 µm` total, `14.1516 µm/net` avg):** `Metal1` = `187.9200 µm`, `Metal2` = `1830.3750 µm`, `Metal3` = `1298.9100 µm`, `Metal4` = `8.4100 µm`, `Metal5`–`Metal9` = `0.0000 µm`.
- **Power Net Area (of `3300.0840 µm²` routable area):** `Metal1` = `284.1948 µm²` (`8.61%`), `Metal6` = `651.6900 µm²` (`19.75%`), `Metal8` = `351.3600 µm²` (`10.65%`), `Metal9` = `1027.1400 µm²` (`31.12%`).

</details>

---

## Visual Walkthrough / Layout Gallery

All six visual artifacts present in the repository are shown below in flow order (RTL simulation waveforms and timing/power plots have no image files in the repository):

| Flow Stage | Visual Artifact | Highlights |
| :--- | :--- | :--- |
| **Constraints (`SDC`)** | ![Constraint Parameters](parameters.png) | `10 ns` (`100 MHz`) clock, `0.1 ns` uncertainty, `1 ns` I/O delay, `0.12 ns` input transition |
| **RTL Synthesis (Genus)** | ![Synthesized Schematic](schematic_design.png) | Mapped 90 nm gate-level netlist (`171` logic cells, adder chain & registers) |
| **Floorplan, Power & Placement** | ![Placed Layout](Physical_design.png) | `VDD`/`VSS` rings & stripes, peripheral I/O pins, `20` standard-cell rows |
| **Clock Tree Synthesis (CTD)** | ![Clock Tree Debugger](Clock_tree_synthesis.png) | Clock root distribution across sequential sinks (`61` flip-flops) |
| **Routed Grid View (Innovus)** | ![Routed Grid View](Physical_design_1.png) | Full placement/routing grid overlay across active metal layers |
| **Final Post-Route Layout** | ![Final Post-Route Layout](Physical_design_2.png) | Clean routed die layout (`Metal1`–`Metal4` signal + `Metal6`/`8`/`9` PG) ready for GDSII export |

---

## 13. Conclusion

This repository documents and quantifies the semi-custom 90 nm CMOS digital ASIC implementation of the **4-tap, 15-bit Moving Average Filter (`moving_average`)** using **Cadence Genus** and **Cadence Innovus 21.15**.

- **Physical Implementation:** `171` logic standard cells (`1,013` NAND2-equivalent gates, `2300.219 µm²` logic area) and `100` physical cells (`FILL1`/`FILL2`/`FILL4`) fit inside a `3300.084 µm²` core (`69.702%` logic density) and `5183.924 µm²` die, routed across `Metal1`–`Metal4` (`3325.6150 µm` total wirelength) and exported to [moving_average.gds](moving_average.gds).
- **Timing, Power & Next Steps:** At `100 MHz` (`10.000 ns`), Post-Route Setup meets timing with `+4.013 ns` WNS (`0` violations) and `0` DRVs, and Voltus reports `0.1626 mW` vectorless total power at `0.9 V`. Remaining engineering work before tape-out includes running Post-CTS/Post-Route hold optimization (`45` reg2reg paths at `-0.070 ns` WNS), simulation-based (VCD/SAIF) power verification, and standalone DRC/LVS sign-off.
