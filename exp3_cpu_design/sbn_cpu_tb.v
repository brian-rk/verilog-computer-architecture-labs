`timescale 1ns / 1ps
`include "sbn_cpu.v"

module sbn_cpu_tb;

    reg clk, reset;
    wire [3:0] pc, mar;
    wire [11:0] ir, mbr, acc;
    wire [2:0] state;
    wire halted;

    sbn_cpu DUT (clk, reset, pc, ir, mar, mbr, acc, state, halted);

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sbn_cpu.vcd");
        $dumpvars(0, sbn_cpu_tb);

        clk = 0;
        reset = 1;

        // Program to add Mem[8] + Mem[9] (15 + 7 = 22) using SBN
        DUT.u_mem.mem[0] = 12'hAA1; // SBN 10, 10, 1  (Mem[10] = 0)
        DUT.u_mem.mem[1] = 12'hA92; // SBN 10,  9, 2  (Mem[10] = 0 - 7 = -7)
        DUT.u_mem.mem[2] = 12'h8A3; // SBN  8, 10, 3  (Mem[8]  = 15 - (-7) = 22)
        DUT.u_mem.mem[3] = 12'hCB3; // SBN 12, 11, 3  (0 - 1 = -1 -> branch to self, halt)

        // Data values
        DUT.u_mem.mem[8]  = 12'sd15;
        DUT.u_mem.mem[9]  = 12'sd7;
        DUT.u_mem.mem[10] = 12'sd0;
        DUT.u_mem.mem[11] = 12'sd1;
        DUT.u_mem.mem[12] = 12'sd0;

        $display("Initial: Mem[8]=%0d, Mem[9]=%0d", $signed(DUT.u_mem.mem[8]), $signed(DUT.u_mem.mem[9]));

        #12 reset = 0;

        wait (halted == 1'b1);
        #10;

        $display("Final: Mem[8]=%0d, Mem[9]=%0d, Mem[10]=%0d",
                 $signed(DUT.u_mem.mem[8]), $signed(DUT.u_mem.mem[9]), $signed(DUT.u_mem.mem[10]));
        $display("Done!");
        $finish;
    end

    always @(posedge clk) begin
        if (!reset && state == 3'd4) begin
            $display("Time=%3t | PC=%0d | IR=%h | ACC=%0d, Result=%0d",
                     $time, pc, ir, $signed(acc), $signed(DUT.alu_diff));
        end
    end

endmodule
