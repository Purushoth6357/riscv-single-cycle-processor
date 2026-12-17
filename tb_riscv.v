
`timescale 1ns/1ps

module tb_riscv;

    reg clk;
    reg rst_n;

    integer cycle;

    // Processor outputs
    wire [31:0] PC_out;
    wire [31:0] instruction_out;
    wire [31:0] ALU_result;
    wire [31:0] Mux3_out;

    riscv_single_cycle uut (
        .clk(clk),
        .rst_n(rst_n),
        .PC_out(PC_out),
        .instruction_out(instruction_out),
        .ALU_result(ALU_result),
        .Mux3_out(Mux3_out)
    );

    // Clock: 10 ns
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // VCD waveform
    initial begin
        $dumpfile("riscv_wave.vcd");
        $dumpvars(0, tb_riscv);
    end

    // Reset and execution
    initial begin
        rst_n = 0;
        cycle = 0;

        repeat (2) @(negedge clk);
        rst_n = 1;

        $display("\n------ PROCESSOR EXECUTION ------");

        // Observe six instructions
        repeat (6) begin
            @(negedge clk);
            cycle = cycle + 1;

            $display(
                "Cycle=%0d | PC=%0d | Instruction=%h | Rs1=%0d | Rs2=%0d | Rd=%0d | ALU=%0d",
                cycle,
                PC_out,
                instruction_out,
                uut.rs1,
                uut.rs2,
                uut.rd,
                ALU_result
            );
        end

        // Final register inspection
        $display("\n------ REGISTER FILE ------");

        for (integer i = 0; i < 6; i = i + 1)
            $display("x%0d = %0d", i, uut.RF.registers[i]);

        $display("\n------ DATA MEMORY ------");
        $display("D_mem[0] = %0d", uut.DM.D_mem[0]);

        if (uut.RF.registers[1] == 10 &&
            uut.RF.registers[2] == 20 &&
            uut.RF.registers[3] == 30 &&
            uut.RF.registers[4] == 20 &&
            uut.RF.registers[5] == 20 &&
            uut.DM.D_mem[0] == 20)
            $display("\nPASS: All expected values match!");
        else
            $display("\nFAIL: Check processor execution!");

        #10;
        $finish;
    end

endmodule

