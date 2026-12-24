`timescale 1ns / 1ps
`include "single_cycle_mips.v"

module single_cycle_mips_tb;

    reg clk, reset;
    wire [31:0] pc, instr, alu_result, write_data, mem_read_data;
    wire mem_write, reg_write;
    integer i;

    single_cycle_mips DUT (
        clk, reset, pc, instr, alu_result,
        write_data, mem_read_data, mem_write, reg_write
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("single_cycle_mips.vcd");
        $dumpvars(0, single_cycle_mips_tb);

        clk = 0;
        reset = 1;

        // Test instructions in ROM
        DUT.u_imem.rom[0]  = 32'h2008000A; // addi $t0, $zero, 10
        DUT.u_imem.rom[1]  = 32'h20090006; // addi $t1, $zero, 6
        DUT.u_imem.rom[2]  = 32'h01095020; // add  $t2, $t0, $t1
        DUT.u_imem.rom[3]  = 32'h01095822; // sub  $t3, $t0, $t1
        DUT.u_imem.rom[4]  = 32'h01096024; // and  $t4, $t0, $t1
        DUT.u_imem.rom[5]  = 32'h01096825; // or   $t5, $t0, $t1
        DUT.u_imem.rom[6]  = 32'h0128702A; // slt  $t6, $t1, $t0
        DUT.u_imem.rom[7]  = 32'hAC0A0000; // sw   $t2, 0($zero)
        DUT.u_imem.rom[8]  = 32'h8C0F0000; // lw   $t7, 0($zero)
        DUT.u_imem.rom[9]  = 32'h11090001; // beq  $t0, $t1, 1 (not taken)
        DUT.u_imem.rom[10] = 32'h114F0001; // beq  $t2, $t7, 1 (taken, skips next)
        DUT.u_imem.rom[11] = 32'h200F0063; // addi $t7, $zero, 99 (skipped)
        DUT.u_imem.rom[12] = 32'hAC0D0004; // sw   $t5, 4($zero)
        DUT.u_imem.rom[13] = 32'h0800000E; // j    14 (0x38)
        DUT.u_imem.rom[14] = 32'h21F00004; // addi $s0, $t7, 4

        #12 reset = 0;

        for (i = 0; i < 14; i = i + 1) begin
            $display("Time=%3t | PC=%h | Instr=%h | ALU=%0d | RegW=%b MemW=%b",
                     $time, pc, instr, alu_result, reg_write, mem_write);
            @(posedge clk);
            #1;
        end

        $display("Registers: t0=%0d, t1=%0d, t2=%0d, t3=%0d, t4=%0d, t5=%0d, t6=%0d, t7=%0d, s0=%0d",
                 DUT.u_rf.rf[8], DUT.u_rf.rf[9], DUT.u_rf.rf[10], DUT.u_rf.rf[11],
                 DUT.u_rf.rf[12], DUT.u_rf.rf[13], DUT.u_rf.rf[14], DUT.u_rf.rf[15], DUT.u_rf.rf[16]);
        $display("Memory: Mem[0]=%0d, Mem[4]=%0d", DUT.u_dmem.ram[0], DUT.u_dmem.ram[1]);
        $display("Done!");
        $finish;
    end

endmodule
