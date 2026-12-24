`timescale 1ns / 1ps
`include "alu_4bit.v"

module alu_4bit_tb;

    reg [3:0] a, b;
    reg cin, sub;
    reg [1:0] sel;
    wire [3:0] f;
    wire cout, zero, overflow;

    alu_4bit DUT (a, b, cin, sub, sel, f, cout, zero, overflow);

    initial begin
        $dumpfile("alu_4bit.vcd");
        $dumpvars(0, alu_4bit_tb);

        $display("Time | sel sub cin |  a    b   |  f   cout zero ovfl");
        $monitor("%4t | %b   %b   %b  | %b %b | %b  %b    %b    %b",
                 $time, sel, sub, cin, a, b, f, cout, zero, overflow);

        // Test with A = 1010 (10), B = 0110 (6)
        a = 4'b1010; b = 4'b0110; cin = 0; sub = 0;
        sel = 2'b00; #10; // AND
        sel = 2'b01; #10; // OR
        sel = 2'b10; #10; // XOR
        sel = 2'b11; #10; // ADD (10 + 6 = 16)
        sub = 1;     #10; // SUB (10 - 6 = 4)

        // Test with A = 0101 (5), B = 0011 (3)
        a = 4'b0101; b = 4'b0011; cin = 0; sub = 0;
        sel = 2'b00; #10; // AND
        sel = 2'b01; #10; // OR
        sel = 2'b10; #10; // XOR
        sel = 2'b11; #10; // ADD (5 + 3 = 8)
        cin = 1;     #10; // ADD with carry (5 + 3 + 1 = 9)

        // Test zero flag (5 - 5 = 0)
        a = 4'b0101; b = 4'b0101; cin = 0; sub = 1; sel = 2'b11; #10;

        $display("Done!");
        $finish;
    end

endmodule
