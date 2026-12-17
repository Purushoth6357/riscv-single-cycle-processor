
//
// Single Cycle RISC-V Processor
// Reduced RV32I
//

//Program Counter

module ProgramCounter (
    input clk,
    input rst_n,
    input [31:0] PC_in,
    output reg [31:0] PC_out
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            PC_out <= 32'h00000000;
        else
            PC_out <= PC_in;
    end

endmodule


//PC + 4 Adder

module PCplus4 (
    input [31:0] fromPC,
    output [31:0] NextPC
);

    assign NextPC = fromPC + 32'd4;

endmodule


//Instruction Memory

module Instruction_memory (
    input clk,
    input rst_n,
    input [31:0] read_addr,
    output [31:0] instruction_out
);

    reg [31:0] I_mem [0:63];

    initial begin
        $readmemh("program.hex", I_mem);
    end

    assign instruction_out = I_mem[read_addr[7:2]];

endmodule


// Register File

module Reg_file (
    input clk,
    input rst_n,
    input RegWrite,
    input [4:0] rs1,
    input [4:0] rs2,
    input [4:0] rd,
    input [31:0] write_data,
    output [31:0] read_data1,
    output [31:0] read_data2
);

    reg [31:0] registers [0:31];
    integer k;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (k = 0; k < 32; k = k + 1)
                registers[k] <= 32'h00000000;
        end
        else if (RegWrite && (rd != 5'd0)) begin
            registers[rd] <= write_data;
        end
    end

    assign read_data1 = (rs1 == 5'd0) ? 32'h00000000 : registers[rs1];
    assign read_data2 = (rs2 == 5'd0) ? 32'h00000000 : registers[rs2];

endmodule


// Immediate Generator

module ImmGen (
    input [6:0] opcode,
    input [31:0] instruction,
    output reg [31:0] ImmExt
);

    always @(*) begin
        case (opcode)

            // I-type: LW, ADDI, ANDI, ORI, XORI, JALR
            7'b0000011,
            7'b0010011,
            7'b1100111:
                ImmExt = {{20{instruction[31]}}, instruction[31:20]};

            // S-type: SW
            7'b0100011:
                ImmExt = {{20{instruction[31]}},
                          instruction[31:25],
                          instruction[11:7]};

            // B-type: BEQ, BNE, BLT, BGE
            7'b1100011:
                ImmExt = {{19{instruction[31]}},
                          instruction[31],
                          instruction[7],
                          instruction[30:25],
                          instruction[11:8],
                          1'b0};

            // J-type: JAL
            7'b1101111:
                ImmExt = {{11{instruction[31]}},
                          instruction[31],
                          instruction[19:12],
                          instruction[20],
                          instruction[30:21],
                          1'b0};

            default:
                ImmExt = 32'b0;

        endcase
    end

endmodule


// Control Unit

module Control_unit (
    input [6:0] opcode,
    output reg Branch,
    output reg Memread,
    output reg memtoreg,
    output reg [1:0] ALUop,
    output reg MemWrite,
    output reg ALUsrc,
    output reg RegWrite
);

    always @(*) begin
        Branch   = 1'b0;
        Memread  = 1'b0;
        memtoreg = 1'b0;
        ALUop    = 2'b00;
        MemWrite = 1'b0;
        ALUsrc   = 1'b0;
        RegWrite = 1'b0;

        case (opcode)

            // R-type
            7'b0110011: begin
                RegWrite = 1'b1;
                ALUop = 2'b10;
            end

            // I-type ALU
            7'b0010011: begin
                ALUsrc = 1'b1;
                RegWrite = 1'b1;
                ALUop = 2'b11;
            end

            // LW
            7'b0000011: begin
                ALUsrc = 1'b1;
                Memread = 1'b1;
                memtoreg = 1'b1;
                RegWrite = 1'b1;
                ALUop = 2'b00;
            end

            // SW
            7'b0100011: begin
                ALUsrc = 1'b1;
                MemWrite = 1'b1;
                ALUop = 2'b00;
            end

            // Branch
            7'b1100011: begin
                Branch = 1'b1;
                ALUop = 2'b01;
            end

            // JAL
            7'b1101111: begin
                RegWrite = 1'b1;
            end

            // JALR
            7'b1100111: begin
                RegWrite = 1'b1;
                ALUop = 2'b00;
            end

            default: begin
                Branch = 1'b0;
                Memread = 1'b0;
                memtoreg = 1'b0;
                ALUop = 2'b00;
                MemWrite = 1'b0;
                ALUsrc = 1'b0;
                RegWrite = 1'b0;
            end

        endcase
    end

endmodule


//ALU

module ALU_unit(
    input [31:0] A,
    input [31:0] B,
    input [3:0] Control_in,
    output reg [31:0] ALU_result,
    output zero
);

    always @(*) begin
        case (Control_in)
            4'b0000: ALU_result = A & B;
            4'b0001: ALU_result = A | B;
            4'b0010: ALU_result = A + B;
            4'b0011: ALU_result = A - B;
            4'b0100: ALU_result = A ^ B;
            4'b0101: ALU_result = ($signed(A) < $signed(B)) ? 32'd1 : 32'd0;
            4'b0110: ALU_result = ($signed(A) >= $signed(B)) ? 32'd1 : 32'd0;
            default: ALU_result = 32'b0;
        endcase
    end

    assign zero = (ALU_result == 32'b0);

endmodule


// ALU Control

module ALU_Control(
    input [1:0] ALUop,
    input funct7_bit,
    input [2:0] funct3,
    output reg [3:0] Control_out
);

    always @(*) begin
        casez ({ALUop, funct7_bit, funct3})

            // Memory address calculation and JALR
            6'b00_?_???: Control_out = 4'b0010;

            // Branch instructions
            6'b01_?_000: Control_out = 4'b0011;
            6'b01_?_001: Control_out = 4'b0011;
            6'b01_?_100: Control_out = 4'b0101;
            6'b01_?_101: Control_out = 4'b0110;

            // R-type instructions
            6'b10_0_000: Control_out = 4'b0010;
            6'b10_1_000: Control_out = 4'b0011;
            6'b10_?_111: Control_out = 4'b0000;
            6'b10_?_110: Control_out = 4'b0001;
            6'b10_?_100: Control_out = 4'b0100;

            // I-type ALU instructions
            6'b11_?_000: Control_out = 4'b0010;
            6'b11_?_111: Control_out = 4'b0000;
            6'b11_?_110: Control_out = 4'b0001;
            6'b11_?_100: Control_out = 4'b0100;

            default: Control_out = 4'b0010;

        endcase
    end

endmodule


//Data Memory

module data_memory(
    input clk,
    input MemWrite,
    input MemRead,
    input [31:0] read_addr,
    input [31:0] write_data,
    output [31:0] memdata_out
);

    reg [31:0] D_mem [0:63];

    always @(posedge clk) begin
        if (MemWrite && (read_addr[1:0] == 2'b00))
            D_mem[read_addr[7:2]] <= write_data;
    end

    assign memdata_out = (MemRead && (read_addr[1:0] == 2'b00)) ?
                         D_mem[read_addr[7:2]] :
                         32'h00000000;

endmodule


// Multiplexers

module mux1(
    input sel1,
    input [31:0] A1,
    input [31:0] B1,
    output [31:0] Mux1_out
);

    assign Mux1_out = (sel1 == 1'b0) ? A1 : B1;

endmodule


module mux2(
    input sel2,
    input [31:0] A2,
    input [31:0] B2,
    output [31:0] Mux2_out
);

    assign Mux2_out = (sel2 == 1'b0) ? A2 : B2;

endmodule


module mux3(
    input sel3,
    input [31:0] A3,
    input [31:0] B3,
    output [31:0] Mux3_out
);

    assign Mux3_out = (sel3 == 1'b0) ? A3 : B3;

endmodule


// AND logic

module and_logic(
    input branch,
    input zero,
    output and_out
);

    assign and_out = branch & zero;

endmodule


// Adder

module Adder(
    input [31:0] in_1,
    input [31:0] in_2,
    output [31:0] sum
);

    assign sum = in_1 + in_2;

endmodule


// Top Module


module riscv_single_cycle (
    input clk,
    input rst_n,
    output [31:0] PC_out,
    output [31:0] instruction_out,
    output [31:0] ALU_result,
    output [31:0] Mux3_out
);

    wire [31:0] PC_in;
    wire [31:0] NextPC;

    wire [6:0] opcode;
    wire [4:0] rs1, rs2, rd;
    wire [2:0] funct3;
    wire funct7_bit;

    wire Branch, Memread, memtoreg;
    wire [1:0] ALUop;
    wire MemWrite, ALUsrc, RegWrite;

    wire [31:0] read_data1, read_data2;
    wire [31:0] ImmExt;
    wire [31:0] ALU_input_B;
    wire [3:0] Control_out;
    wire zero;

    wire [31:0] memdata_out;
    wire [31:0] Mux2_out;

    wire [31:0] PC_branch;
    wire [31:0] PC_jalr;
    wire [31:0] PC_target;

    wire is_jal;
    wire is_jalr;
    wire PC_select;
    wire branch_condition;
    wire branch_taken;

    assign opcode = instruction_out[6:0];
    assign rd = instruction_out[11:7];
    assign funct3 = instruction_out[14:12];
    assign rs1 = instruction_out[19:15];
    assign rs2 = instruction_out[24:20];
    assign funct7_bit = instruction_out[30];

    assign is_jal = (opcode == 7'b1101111);
    assign is_jalr = (opcode == 7'b1100111);

    ProgramCounter PC (
        .clk(clk),
        .rst_n(rst_n),
        .PC_in(PC_in),
        .PC_out(PC_out)
    );

    PCplus4 PC_Adder (
        .fromPC(PC_out),
        .NextPC(NextPC)
    );

    Instruction_memory IM (
        .clk(clk),
        .rst_n(rst_n),
        .read_addr(PC_out),
        .instruction_out(instruction_out)
    );

    Control_unit CU (
        .opcode(opcode),
        .Branch(Branch),
        .Memread(Memread),
        .memtoreg(memtoreg),
        .ALUop(ALUop),
        .MemWrite(MemWrite),
        .ALUsrc(ALUsrc),
        .RegWrite(RegWrite)
    );

    Reg_file RF (
        .clk(clk),
        .rst_n(rst_n),
        .RegWrite(RegWrite),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(Mux3_out),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    ImmGen IG (
        .opcode(opcode),
        .instruction(instruction_out),
        .ImmExt(ImmExt)
    );

    mux1 ALU_MUX (
        .sel1(ALUsrc),
        .A1(read_data2),
        .B1(ImmExt),
        .Mux1_out(ALU_input_B)
    );

    ALU_Control ALUC (
        .ALUop(ALUop),
        .funct7_bit(funct7_bit),
        .funct3(funct3),
        .Control_out(Control_out)
    );

    ALU_unit ALU (
        .A(read_data1),
        .B(ALU_input_B),
        .Control_in(Control_out),
        .ALU_result(ALU_result),
        .zero(zero)
    );

    data_memory DM (
        .clk(clk),
        .MemWrite(MemWrite),
        .MemRead(Memread),
        .read_addr(ALU_result),
        .write_data(read_data2),
        .memdata_out(memdata_out)
    );

    mux2 MEM_MUX (
        .sel2(memtoreg),
        .A2(ALU_result),
        .B2(memdata_out),
        .Mux2_out(Mux2_out)
    );

    mux3 WB_MUX (
        .sel3(is_jal | is_jalr),
        .A3(Mux2_out),
        .B3(NextPC),
        .Mux3_out(Mux3_out)
    );

    Adder Branch_Adder (
        .in_1(PC_out),
        .in_2(ImmExt),
        .sum(PC_branch)
    );

    assign PC_jalr = (read_data1 + ImmExt) & 32'hFFFFFFFE;

    assign branch_condition =
        (funct3 == 3'b000) ? zero :
        (funct3 == 3'b001) ? !zero :
        (funct3 == 3'b100) ? (ALU_result == 32'd1) :
        (funct3 == 3'b101) ? (ALU_result == 32'd1) :
        1'b0;

    assign branch_taken = Branch & branch_condition;

    assign PC_target = is_jalr ? PC_jalr : PC_branch;

    assign PC_select = branch_taken | is_jal | is_jalr;

    mux1 PC_MUX (
        .sel1(PC_select),
        .A1(NextPC),
        .B1(PC_target),
        .Mux1_out(PC_in)
    );

endmodule


