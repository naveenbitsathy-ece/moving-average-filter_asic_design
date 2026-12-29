# 4-Tap Moving Average Filter — Digital ASIC Design Flow (90 nm CMOS)

## 1. Project Overview

This project implements a **4-tap, 15-bit Moving Average Filter** as a digital Application-Specific Integrated Circuit (ASIC) using a **90 nm CMOS** technology library. The design is taken through the **Cadence Semi-Custom ASIC Design Flow**, progressing from Register Transfer Level (RTL) modeling in Verilog HDL through functional verification, RTL synthesis, physical design (Floorplanning, Power Planning, Placement, Clock Tree Synthesis, Routing), timing analysis, and final GDSII generation.

The primary goal of this repository is to document a complete, reproducible, and beginner-friendly semi-custom ASIC implementation flow using industry-standard Cadence tools, based directly on the project's documented lab/implementation flow.

| Parameter | Specification |
| :--- | :--- |
| **Design** | 4-Tap Moving Average Filter |
| **Data Width** | 15-bit *(confirm exact signed/unsigned bit-width details in RTL)* |
| **Design Type** | Digital ASIC (Semi-Custom Flow) |
| **Technology Node** | 90 nm CMOS |
| **HDL Language** | Verilog HDL |
| **Environment** | Linux (C-shell / `csh` environment) |
| **Reference Flow Note** | The attached lab notes (`cadence day 2 notes(Semi custom).pdf`) use a `Counter` design as the walkthrough example for the exact Cadence commands and directory setup. This README adapts the conceptual flow to the 4-Tap Moving Average Filter while preserving the exact documented tool sequence and commands. |

---

## 2. Project Architecture

A **moving average filter** is a simple Finite Impulse Response (FIR) digital filter commonly used to smooth noisy signals by averaging a fixed number of consecutive input samples.

### Mathematical Equation

For a 4-tap moving average filter, the output $Y[n]$ at discrete time index $n$ is computed as the arithmetic mean of the current input sample and the three previous input samples:

$$Y[n] = \frac{X[n] + X[n-1] + X[n-2] + X[n-3]}{4}$$

### Role of the Four Samples

- **$X[n]$**: The current input sample arriving at the present clock cycle.
- **$X[n-1]$**: The input sample delayed by 1 clock cycle.
- **$X[n-2]$**: The input sample delayed by 2 clock cycles.
- **$X[n-3]$**: The input sample delayed by 3 clock cycles.

### Working Principle

1. On each active clock edge, incoming 15-bit data shifts through a chain of delay registers (flip-flops) to store $X[n-1]$, $X[n-2]$, and $X[n-3]$.
2. An adder tree sums the four samples: $X[n] + X[n-1] + X[n-2] + X[n-3]$.
3. Dividing by $4$ in binary hardware is typically performed as a **right-shift by 2 bits** (`>> 2`), which requires no dedicated divider hardware.
4. The resulting value is driven to the output $Y[n]$.

```mermaid
flowchart LR
    X["Input X[n]"] --> D1["Delay Reg (z^-1)"]
    D1 --> D2["Delay Reg (z^-1)"]
    D2 --> D3["Delay Reg (z^-1)"]

    X --> ADD["Adder (+)"]
    D1 --> ADD
    D2 --> ADD
    D3 --> ADD

    ADD --> DIV["Divide by 4 (>> 2)"]
    DIV --> Y["Output Y[n]"]
```

---

## 3. Tools and Technologies

| Tool / Technology | Purpose in the Flow |
| :--- | :--- |
| **Verilog HDL** | Used to describe the RTL architecture and the testbench for functional simulation. |
| **Cadence Incisive / Xcelium (`nclaunch` / `xrun`)** | Used for functional verification—compiling, elaborating, and simulating the Verilog RTL with a testbench to verify logical correctness via waveforms. *(Documented in the attached flow notes for simulation.)* |
| **Cadence Genus** | Used for RTL synthesis—translating Verilog HDL code into a technology-specific gate-level netlist optimized against user-defined timing/area/power constraints (`.sdc`) and standard-cell libraries (`.lib`). |
| **Cadence Innovus (v21.15)** | Used for physical design—taking the synthesized gate-level netlist and constraints to perform floorplanning, power planning, placement, Clock Tree Synthesis (CTS), routing, timing/power analysis, and GDSII generation. |
| **90 nm CMOS Technology Library** | Provides standard-cell timing/power characterization (`.lib`: `slow.lib`, `fast.lib`), physical abstract views (`.lef`), and capacitance tables (`captable`) located under `/home/install/FOUNDRY/digital/90nm/dig/`. |
| **Linux Environment (`csh`)** | Hosts the Cadence tool suite. Tool paths are loaded via `source /home/install/cshrc`. |

---

## 4. Complete ASIC Design Flow

The following diagram shows the exact semi-custom ASIC design flow followed in the attached documentation:

```mermaid
flowchart TD
    A["1. Specification"] --> B["2. RTL Coding (Verilog)"]
    B --> C["3. Functional Simulation (Incisive / Xcelium)"]
    C --> D["4. RTL Synthesis (Cadence Genus)"]
    D --> E["5. Design Import & MMMC Setup (Innovus)"]
    E --> F["6. Floorplanning & Power Planning"]
    F --> G["7. Physical Cell & Standard Cell Placement"]
    G --> H["8. Pre-CTS Timing & Optimization"]
    H --> I["9. Clock Tree Synthesis (CTS) & Post-CTS Timing"]
    I --> J["10. Routing (NanoRoute) & Post-Route Timing"]
    J --> K["11. Save Design (.enc) & Export GDSII (.gds)"]
```

### Relationship Between Synthesis and Physical Design

- **RTL Synthesis (Cadence Genus)** converts behavioral/structural Verilog code into a **logical gate-level netlist** mapped to 90 nm standard cells. At this stage, wire delays are estimated statistically because the physical positions of cells on the silicon die are not yet known.
- **Physical Design (Cadence Innovus)** takes that gate-level netlist (`.v`) and output constraints (`.sdc`) and places the actual physical cell layouts onto a 2D silicon floorplan, builds the power delivery network, synthesizes the clock tree, and routes the metal interconnects. Once wires are routed, real physical parasitic delays replace estimates.

---

### Stage-by-Stage Breakdown

#### Stage 1: Specification & RTL Coding
- **Purpose:** Define the functional requirements (4-tap, 15-bit moving average filter, inputs, outputs, clock, reset) and write synthesizable Verilog code along with a testbench.
- **Tool Used:** Text editor (`gedit` or `vi`) in Linux.
- **Operations:** Create a working directory structure (`simulation/`, `synthesis/`, `pd/`). Write the design module and testbench inside `simulation/`.
- **Input Files:** Design specification.
- **Output Files:** RTL Verilog file (e.g., `<design>.v`) and testbench file (e.g., `<design>_tb.v`).
- **Why It Is Important:** A clean, bug-free RTL description is the foundation of the entire ASIC flow.

#### Stage 2: Functional Simulation
- **Purpose:** Verify that the RTL logic matches the intended behavior before synthesis.
- **Tool Used:** Cadence Incisive / Xcelium (`nclaunch` or `xrun`).
- **Detailed Explanation:** Functional simulation is performed in three steps:
  1. **Compilation:** Checks Verilog syntax and compiles files into `worklib`.
  2. **Elaboration:** Connects the testbench to the design under test (DUT) and creates a simulation snapshot.
  3. **Simulation:** Applies input stimulus from the testbench and displays output waveforms.
- **Important Commands (from flow notes):**
  ```csh
  csh
  source /home/install/cshrc
  nclaunch -new   # First time only; use `nclaunch` subsequently
  ```
  Alternatively, using `xrun` directly from the terminal:
  ```csh
  xrun <design>.v <design>_tb.v -access +rwc -gui
  ```
- **Input Files:** `<design>.v`, `<design>_tb.v`, `cds.lib`.
- **Output Files:** Simulation waveforms and compiled library snapshots.
- **Why It Is Important:** Catches functional and logical errors early, before investing time in synthesis and physical implementation.

#### Stage 3: RTL Synthesis
- **Purpose:** Translate the verified Verilog RTL into a gate-level netlist mapped to 90 nm standard cells.
- **Tool Used:** Cadence Genus.
- **Input Files:** Copied RTL Verilog file (`<design>.v`), input constraints (`<design>_input_constraints.sdc`), Tcl synthesis script (`script.tcl`), and 90 nm timing library (`slow.lib`).
- **Output Files:** Gate-level netlist (`<design>_netlist.v`), output constraints (`<design>_output_constraints.sdc`), and area, gate, power, and timing reports.
- **Why It Is Important:** Bridges abstract HDL code and physical gate-level hardware while optimizing for timing, area, and power.

#### Stage 4: Physical Design (Implementation)
- **Purpose:** Convert the synthesized netlist into a placed, clock-balanced, routed physical chip layout ready for GDSII export.
- **Tool Used:** Cadence Innovus 21.15.
- **Input Files:** Synthesized gate-level netlist (`<design>_netlist.v`), output SDC constraints (`<design>_output_constraints.sdc`), physical LEF files (`*.lef`), timing libraries (`slow.lib`, `fast.lib`), and capacitance table (`captable`).
- **Output Files:** Saved Innovus database (`*.enc`) and final layout file (`*.gds`).
- **Why It Is Important:** Determines the actual die area, power distribution, clock skew, interconnect routing, and real silicon timing.

---

## 5. Synthesis Flow Using Cadence Genus

In the documented flow, only the design RTL file (not the testbench) is copied from `simulation/` into `synthesis/`.

### 5.1 Input Constraints File (`_input_constraints.sdc`)

The Synopsys Design Constraints (`.sdc`) file defines the clock, I/O timing, load, and fanout assumptions. Below is the documented structure from the flow notes (note: specific port names and exact clock period values for the 4-tap filter must be confirmed from your actual `.sdc` file):

```tcl
# Clock definition (example values from lab notes: period = 2 ns)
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

### 5.2 Synthesis Tcl Script (`script.tcl`)

The Genus synthesis script performs library loading, RTL elaboration, constraint reading, three-stage synthesis (`syn_generic`, `syn_map`, `syn_opt`), report generation, and output file writing:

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

### 5.3 Running Cadence Genus

```csh
cd synthesis/
csh
source /home/install/cshrc
genus
# Inside the Genus shell:
source script.tcl
```

### 5.4 Understanding the Synthesis Stages & Outputs

| Operation / File | Description |
| :--- | :--- |
| **`syn_generic`** | Translates RTL into generic, technology-independent logic gates. |
| **`syn_map`** | Maps generic logic onto actual 90 nm CMOS standard cells from `slow.lib`. |
| **`syn_opt`** | Optimizes the mapped netlist to meet timing constraints while minimizing area and power. |
| **`<design>_netlist.v`** | Gate-level structural Verilog netlist; serves as input to Innovus. |
| **`<design>_output_constraints.sdc`** | Updated SDC constraints generated by Genus; serves as input to Innovus. |
| **`_area.rep` / `_gates.rep`** | Reports cell counts and total synthesized standard-cell area. |
| **`_power.rep`** | Reports estimated leakage, internal, and switching (dynamic) power. |
| **`_timing.rep`** | Static Timing Analysis (STA) report showing path delays and slack. Positive slack indicates timing is met; negative slack indicates a violation. |

---

## 6. Physical Design Flow Using Cadence Innovus

Copy `<design>_netlist.v` and `<design>_output_constraints.sdc` from `synthesis/` into `pd/`. Launch Innovus from the terminal inside `pd/`:

```csh
cd pd/
csh
source /home/install/cshrc
innovus
```

### 6.1 Design Import & MMMC Configuration
- **Netlist:** `File → Import Design` → Select `<design>_netlist.v` and set **Top Cell** to `Auto Assign`.
- **Technology / Physical Libraries (LEF):** Add LEF files from `/home/install/FOUNDRY/digital/90nm/dig/lef/` (e.g., technology LEF and standard-cell LEF).
- **Power / Ground Nets:** Specify Power Net as `VDD` and Ground Net as `VSS`.
- **MMMC (Multi-Mode Multi-Corner) Setup:**
  - **Library Sets:** Create `max_lib` (using `slow.lib`, worst-case / high-temp) and `min_lib` (using `fast.lib`, best-case / low-temp) from `/home/install/FOUNDRY/digital/90nm/dig/lib/`.
  - **RC Corners:** Create `rc` corner with the 90 nm capacitance table (`captable`) and temperature (`125` °C documented for max corner).
  - **Delay Corners:** Create `max_delay` (`rc` + `max_lib`) and `min_delay` (`rc` + `min_lib`).
  - **Constraint Mode:** Create `constraints_sdc` and load `<design>_output_constraints.sdc`.
  - **Analysis Views:** Create `wc` (Worst Case, using `max_delay`) for **Setup Analysis**, and `bc` (Best Case, using `min_delay`) for **Hold Analysis**.
  - Save the MMMC configuration file and complete design import.

### 6.2 Floorplanning
- **Path:** `Floorplan → Specify Floorplan`
- **Purpose:** Define the die/core dimensions, aspect ratio, utilization, and space around the core for power rings and I/O routing.
- **Documented Settings:**
  - **Aspect Ratio (H/W):** `1.0`
  - **Core Utilization:** `0.7` (`70%`)
  - **Core-to-Die Boundary Margins:** Left, Right, Top, Bottom in the range of `5` to `8` (documented guideline: do not set below 5 or above 8).

### 6.3 Power Planning
Power planning ensures uniform delivery of `VDD` and `VSS` across the entire chip to prevent voltage drop (IR drop) and electromigration.

1. **Connect Global Nets:** `Power → Connect Global Nets`
   - Connect pin `VDD` to global net `VDD` (Add to List).
   - Connect pin `VSS` to global net `VSS` (Add to List).
   - Click Apply and Close.
2. **Add Power Rings:** `Power → Power Planning → Add Ring`
   - Nets: `VDD`, `VSS`.
   - Metal Layers: Top/Bottom on `Metal 9` (`M9`), Left/Right on `Metal 8` (`M8`) *(chosen for lower sheet resistance)*.
3. **Add Power Stripes:** `Power → Power Planning → Add Stripe`
   - Nets: `VDD`, `VSS`.
   - Set Pattern / Direction: Vertical on `Metal 8`, Horizontal on `Metal 9`.
4. **Special Route (Power Rails):** `Power → Route → Special Route`
   - Nets: `VDD`, `VSS` to route power down to the standard-cell rails.

### 6.4 Physical Cell Placement & Standard-Cell Placement
1. **Add Endcaps:** `Place → Physical Cell → Add Endcap`
   - Pre-cap cell: `FILL1`
   - Post-cap cell: `FILL2`
   - *Purpose:* Protects the edges of standard-cell rows and maintains well continuity.
2. **Add Well Taps:** `Place → Physical Cell → Add Well Tap`
   - Cell: `FILL4`
   - Distance interval between cells: `32`
   - *Purpose:* Prevents latch-up by periodically tying wells to `VDD`/`VSS`.
3. **Standard-Cell Placement:** `Place → Place Standard Cell`
   - Run **Full Placement** with **Place I/O pins** enabled.
   - *Note from flow notes:* Uncheck the first layer visibility box on the right panel if needed to inspect cells clearly.

### 6.5 Pre-CTS Timing Analysis & Optimization
- **Report Timing:** `Timing → Report Timing` → Design Stage: `Pre-CTS`, Analysis Type: `Setup`.
- Inspect the terminal output for **Path Count**, **Violating Paths**, and **Slack**.
- **Optimization:** `ECO → Optimize Design` → Design Stage: `Pre-CTS` to fix any setup violations prior to clock tree building.

### 6.6 Clock Tree Synthesis (CTS) & Post-CTS Timing
- **Purpose:** Insert clock buffers along the clock distribution network so that the clock signal reaches all flip-flops with minimal **clock skew** (arrival time difference) and controlled **latency**.
- **Tool Action:** `Clock → Clock Tree Debugger` (CTD Config → OK → Yes).
  *(Note: If CTS cannot converge due to aggressive constraints, revisit `synthesis/`, adjust `<design>_input_constraints.sdc`, and re-synthesize.)*
- **Post-CTS Timing Analysis:**
  - `Timing → Report Timing` → `Post-CTS` → `Setup`.
  - `Timing → Report Timing` → `Post-CTS` → `Hold`.
- **Post-CTS Hold Optimization:** If hold violations appear, run `ECO → Optimize Design` → `Post-CTS` → select `Hold`.

### 6.7 Routing (NanoRoute) & Post-Route Timing
- **Purpose:** Physically connect all signal pins of the placed standard cells using metal layers without shorts or opens.
- **Tool Action:** `Route → NanoRoute → Route`
  - Enable **Timing Driven** and **SI Driven** (Signal Integrity driven).
- **Post-Route Timing & Analysis Mode:**
  - `Timing → Report Timing` → `Post-Route` → `Setup` and `Hold`.
  - Enable On-Chip Variation (OCV) and Clock Path Pessimism Removal (CPPR) via `Tools → Set Mode → Specify Analysis Mode` → select **On-Chip Variation** and **CPPR**.

### 6.8 Parasitic Extraction & Final Verification Note
- *Note:* Explicit standalone parasitic extraction (e.g., SPEF generation via Quantus/RC extraction), physical DRC (Design Rule Check), and LVS (Layout Versus Schematic) sign-off steps are **not documented** in the attached flow notes. Do not assume DRC/LVS clean status until verified with dedicated sign-off tool reports.

### 6.9 Save Design Database & Export GDSII
1. **Save Innovus Database:** `File → Save Design` → Save as `<design>.enc`.
2. **Export GDSII:** `File → Save → GDS/OASIS`
   - Output File: `<design>.gds`
   - Provide the appropriate `streamOut.map` file for the 90 nm technology.
   - Output is saved inside the `pd/` folder.

---

## 7. Timing Analysis

Static Timing Analysis (STA) checks whether signals propagate through the circuit fast enough (and not too fast) to be captured reliably by flip-flops across all modes and corners.

### Key Timing Stages

| Stage | Description |
| :--- | :--- |
| **Pre-CTS** | Performed after placement with an **ideal clock** (zero skew, zero insertion delay) and estimated wire delays. Primarily checks **Setup**. |
| **Post-CTS** | Performed after Clock Tree Synthesis with a **propagated (real) clock** containing actual buffer delays and skew. Checks both **Setup** and **Hold**. |
| **Post-Route** | Performed after NanoRoute with real routed interconnect parasitics (R and C), OCV, and CPPR enabled. Reflects the closest timing to final silicon. |

### Core Timing Concepts

- **Setup Time Analysis:** Checks that data arrives at the capturing flip-flop *before* the next active clock edge minus the flip-flop's setup requirement. Checked under the **worst-case (slow / max)** corner (`wc`).
- **Hold Time Analysis:** Checks that data does not change *too soon* after the active clock edge, ensuring the previously captured value is held reliably. Checked under the **best-case (fast / min)** corner (`bc`).
- **Slack:** The difference between the Required Arrival Time (RAT) and the Actual Arrival Time (AAT):
  - **Positive or Zero Slack ($\ge 0$):** Timing is **met** (no violation).
  - **Negative Slack ($< 0$):** Timing is **violated** (must be optimized).
- **WNS (Worst Negative Slack):** The single most negative slack value among all timing paths in the design. It indicates the severity of the worst violation—it is *not* the propagation delay itself.
- **TNS (Total Negative Slack):** The sum of all negative slack values across all violating paths. It indicates how widespread timing violations are.
- **DRV (Design Rule Violations):** Electrical violations such as maximum transition (slew), maximum capacitance, and maximum fanout that must be resolved to ensure reliable gate operation.

---

## 8. Power Analysis

In the documented flow, **Cadence Genus** generates a synthesis-level power report (`report_power > <design>_power.rep`) containing three components:

1. **Leakage (Static) Power:** Power consumed by sub-threshold and gate leakage currents even when the circuit is idle.
2. **Internal Power:** Power dissipated inside standard cells due to short-circuit currents and charging/discharging of internal node capacitances during switching.
3. **Switching (Dynamic) Power:** Power consumed while charging and discharging external net/wire load capacitances during logic transitions.

### Vectorless vs. Simulation-Based Power Analysis
- **Vectorless Power Estimation:** Uses default or statistical switching activity assumptions (toggle rates) when no simulation switching file is provided.
- **Simulation-Based Power Analysis:** Uses actual signal toggle activity captured from RTL or gate-level simulation (e.g., VCD/SAIF files).
- *Project Status:* The attached flow notes do **not** show a VCD/SAIF file being loaded into Genus or Innovus. Therefore, power estimation in this documented flow is **vectorless**.

---

## 9. Area Analysis

Synthesis reports (`_area.rep` and `_gates.rep`) and Innovus floorplan summaries provide physical size metrics. It is important to distinguish these terms correctly:

| Metric | Definition |
| :--- | :--- |
| **Standard-Cell Area** | The sum of the physical areas occupied only by the mapped logic gates and flip-flops. |
| **Instance Count** | The total number of individual standard cells instantiated in the netlist (e.g., inverters, NAND gates, flip-flops). |
| **Gate Count** | An area-normalized equivalent number of 2-input NAND gates (not the same as raw instance count, since complex cells occupy more area than a single NAND2). |
| **Core Area** | The total rectangular area inside the floorplan allocated for placing standard cells, physical cells (endcaps/well taps), power rails, and routing space. Because core utilization is set to `0.7` (`70%`), core area is larger than standard-cell area. |

---

## 10. Final GDS Generation

At the end of the physical design flow, Innovus saves two key outputs inside `pd/`:

- **Design Database (`<design>.enc`):** An Innovus-native binary/database snapshot allowing engineers to reopen the exact placed, routed, and timed session later for inspection or further ECOs.
- **GDSII Stream File (`<design>.gds`):** The industry-standard binary layout format representing all geometric polygons across every metal, via, poly, and diffusion layer of the integrated circuit.

GDSII is the primary handoff format required before foundry mask generation and fabrication. *(Note: This academic/portfolio project stops at GDSII generation and does not claim fabrication or tape-out.)*

---

## 11. Repository Structure

Below is the recommended repository layout matching the folders used in the documented ASIC flow (`simulation/`, `synthesis/`, `pd/`) along with organized report folders:

```text
Moving_Average_Filter/
├── simulation/          # Verilog RTL, testbench, and Incisive/Xcelium simulation files
├── synthesis/           # Genus synthesis script (script.tcl), SDC constraints, netlist, and reports
├── pd/                  # Innovus physical design files, saved database (.enc), and final GDS (.gds)
├── report/
│   ├── area/            # Standard-cell area and gate breakdown reports
│   ├── power/           # Power analysis reports (leakage, internal, switching)
│   ├── timing/          # Pre-CTS, Post-CTS, and Post-Route timing reports
│   ├── gds/             # Exported GDSII layout documentation/files
│   └── summary/         # Overall design summary
└── README.md
```

---

## 12. Results and Design Summary

Implementation reports are archived in `report.zip` (68 entries) across **area**, **power**, and **timing** (`preCTS`, `postCTS`, and `postRoute`)[cite: 19]. Raw report contents are not readable in this environment, and `report/power/moving_average_leakage.rpt` is 0 bytes, so numeric fields are left as placeholders until extracted[cite: 19].

| Metric | Value | Source / Notes |
| :--- | :--- | :--- |
| **Target Technology** | 90 nm CMOS | Confirmed from flow notes[cite: 1] |
| **Core Utilization** | 70% (`0.7`) | Confirmed from Innovus floorplan notes[cite: 1] |
| **Aspect Ratio (H/W)** | `1.0` | Confirmed from Innovus floorplan notes[cite: 1] |
| **Total Standard-Cell Area** | `<fill from report/area/moving_average_area.rpt>` | Also check `moving_average_area_detail.rpt`[cite: 19] |
| **Core Area** | `<fill from report/area/moving_average_summary.rpt>` | Or Innovus floorplan log[cite: 19] |
| **Total Cell / Instance Count** | `<fill from report/area/moving_average_cell_breakdown.rpt>` | Standard-cell instances (distinct from gate count)[cite: 19] |
| **Gate Count (NAND2 Eq.)** | `<fill from report/area/moving_average_gate_count.rpt>` | Equivalent gate count[cite: 19] |
| **Setup WNS / TNS (Post-Route)** | `<fill from report/timing/postRoute_setup.summary.txt>` | Or `post_route_setup_timing_report.txt`[cite: 19] |
| **Hold WNS / TNS (Post-Route)** | `<fill from report/timing/postRoute_hold_hold.summary.txt>` | Or `post_route_hold_timing_report.txt`[cite: 19] |
| **Total Power (Vectorless)** | `<fill from report/power/moving_average_vectorless_power.rpt>` | Vectorless estimate[cite: 19] |
| **Leakage / Internal / Switching** | `<fill from vectorless_power.rpt>` | `moving_average_leakage.rpt` is 0 bytes[cite: 19] |
| **GDSII Status** | Flow documented | Not included in `report.zip`; add path/size once generated[cite: 1, 19] |
| **DRC / LVS Sign-off** | Not performed / not in archive | No DRC/LVS reports in `report.zip` or flow notes[cite: 1, 19] |

---

## 13. Conclusion

This project documents the complete semi-custom digital ASIC implementation flow for a **4-tap, 15-bit Moving Average Filter** targeting **90 nm CMOS** technology using the **Cadence tool suite** on Linux.

By following the documented flow step by step:
1. Functional behavior is modeled in Verilog HDL and verified via simulation (`nclaunch` / `xrun`).
2. **Cadence Genus** synthesizes the RTL into a constrained 90 nm gate-level netlist with initial area, power, and timing reports.
3. **Cadence Innovus** transforms the netlist into a placed, power-planned, clock-balanced (`CTS`), and routed (`NanoRoute`) physical layout with multi-corner timing checks (`Pre-CTS`, `Post-CTS`, `Post-Route`) and exports the final `.enc` database and `.gds` layout file.

This documentation provides a clear, accurate, and beginner-friendly reference for students, engineers, and reviewers exploring the end-to-end RTL-to-GDSII ASIC design process.
