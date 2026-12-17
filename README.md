# RISC-V Single-Cycle Processor

A **32-bit single-cycle RISC-V processor** implemented in Verilog HDL. This project is a reduced RV32I-style educational CPU demonstrating instruction fetch, decode, execution, memory access, and register write-back in a single clock cycle.

## Project Overview

The processor integrates a program counter, instruction memory, register file, immediate generator, control unit, ALU, data memory, and multiplexers.

**Design goal:** Build and simulate a simple 32-bit RISC-V datapath, understand how CPU components interact, and inspect the synthesized logic using Yosys.

## Architecture

![RISC-V processor architecture](RiscVArchitecture.jpeg)

The main execution flow is:

1. **Instruction Fetch:** The program counter addresses instruction memory.
2. **Decode:** The control unit decodes the opcode and generates control signals.
3. **Execute:** The ALU performs arithmetic, logical, address-generation, or comparison operations.
4. **Memory Access:** Load and store instructions access data memory.
5. **Write-Back:** A multiplexer selects the ALU result, memory data, or return address (`PC + 4`) for the destination register.
6. **Next PC:** Sequential execution, branches, and jumps select the next program-counter value.

## Design Specifications

| Parameter | Specification |
|---|---|
| Architecture | 32-bit RISC-V-style processor |
| Design type | Single-cycle |
| HDL | Verilog |
| Top module | `riscv_single_cycle` |
| Program counter | 32-bit, active-low asynchronous reset |
| Register file | 32 × 32-bit registers; x0 reads as zero |
| Instruction memory | 64 × 32-bit words |
| Data memory | 64 × 32-bit words |
| Program image | `program.hex` |
| Testbench | `tb_riscv.v` |
| Synthesis tool | Yosys |

## Supported Instruction Operations

The current RTL implements a **subset** of RV32I operations:

| Instruction type | Operations represented in the RTL |
|---|---|
| R-type | ADD, SUB, AND, OR, XOR |
| I-type ALU | ADDI, ANDI, ORI, XORI |
| Load / Store | LW, SW |
| Branch | BEQ, BNE, BLT, BGE |
| Jump | JAL, JALR |

> **Scope note:** This is a reduced educational implementation, not a claim of complete RV32I compliance. Unsigned branch variants, byte/halfword memory operations, and several other RV32I instructions are not implemented.

## RTL Modules

The main design is contained in `riscv_single_cycle.v`.

| Module | Function |
|---|---|
| `ProgramCounter` | Stores the current instruction address and handles reset |
| `PCplus4` | Calculates the next sequential address |
| `Instruction_memory` | Reads instructions from `program.hex` |
| `Reg_file` | Provides two read ports and one write port |
| `ImmGen` | Generates sign-extended instruction immediates |
| `Control_unit` | Generates datapath control signals from the opcode |
| `ALU_Control` | Selects the ALU operation |
| `ALU_unit` | Performs arithmetic, logical, and comparison operations |
| `data_memory` | Handles word load and store operations |
| `mux1`, `mux2`, `mux3` | Select ALU operands, write-back data, and next PC |
| `Adder` | Calculates branch target addresses |

## Simulation

The testbench executes instructions loaded from `program.hex`, prints processor activity, and checks selected register and memory values.

### Requirements

- Icarus Verilog (`iverilog` and `vvp`)
- GTKWave (optional, for waveform viewing)

### Run the simulation

Run these commands from the repository root:

```bash
iverilog -g2012 -o riscv_sim riscv_single_cycle.v tb_riscv.v
vvp riscv_sim
```

The testbench generates `riscv_wave.vcd`. Open it with GTKWave:

```bash
gtkwave riscv_wave.vcd
```

The testbench checks the expected values for registers x1–x5 and data-memory word 0. A successful run prints:

```text
PASS: All expected values match!
```

## Synthesis

The repository includes a Yosys synthesis report for the `riscv_single_cycle` top module.

To reproduce the synthesis flow:

```bash
yosys -p 'read_verilog riscv_single_cycle.v; hierarchy -top riscv_single_cycle; proc; opt; memory; opt; synth -top riscv_single_cycle; check; stat'
```

See [synthesis_report.txt](synthesis_report.txt) for the recorded synthesis log and statistics.

**Note:** Synthesis results are not the same as FPGA implementation or timing closure. No measured FPGA clock frequency or physical performance is claimed.

## Repository Files

```text
riscv-single-cycle-processor/
├── RiscVArchitecture.jpeg   # Processor architecture diagram
├── program.hex              # Program loaded into instruction memory
├── riscv_generic.v          # Additional Verilog source
├── riscv_single_cycle.v     # Main processor RTL and modules
├── synthesized_riscv.v      # Synthesis-generated Verilog artifact
├── synthesis_report.txt     # Yosys synthesis report
├── tb_riscv.v               # Simulation testbench
└── README.md
```

## Future Improvements

- Extend support to the complete RV32I base instruction set.
- Add byte and halfword load/store operations.
- Expand verification with more instruction programs and corner-case tests.
- Add automated simulation and synthesis scripts.
- Explore FPGA implementation and timing analysis.

## Learning Outcomes

- Understanding the single-cycle processor datapath.
- Implementing instruction decoding and control logic in Verilog.
- Understanding ALU operations, register files, and memory interfaces.
- Running RTL simulation and inspecting waveforms.
- Performing logic synthesis and reviewing Yosys reports.

---

**Project:** RISC-V Single-Cycle Processor  
**Language:** Verilog HDL  
**Focus:** Digital Design · Computer Architecture · RTL Design · Logic Synthesis
