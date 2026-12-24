// 4-bit Arithmetic Logic Unit (ALU)
// sel = 00: AND, 01: OR, 10: XOR, 11: ADD / SUB (when sub = 1)

module alu_full_adder (input a, input b, input cin, output sum, output cout);
    assign sum = a ^ b ^ cin;
    assign cout = (a & b) | ((a ^ b) & cin);
endmodule

module mux4to1_1bit (input d0, d1, d2, d3, input [1:0] sel, output y);
    assign y = (sel == 2'b00) ? d0 :
               (sel == 2'b01) ? d1 :
               (sel == 2'b10) ? d2 : d3;
endmodule

module alu_1bit_slice (
    input a, b, cin, sub,
    input [1:0] sel,
    output f, cout
);
    wire b_in;
    wire and_out, or_out, xor_out, sum_out;

    assign and_out = a & b;
    assign or_out  = a | b;
    assign xor_out = a ^ b;
    assign b_in    = b ^ sub;

    alu_full_adder fa (a, b_in, cin, sum_out, cout);
    mux4to1_1bit mux (and_out, or_out, xor_out, sum_out, sel, f);
endmodule

module alu_4bit (
    input [3:0] a, b,
    input cin, sub,
    input [1:0] sel,
    output [3:0] f,
    output cout, zero, overflow
);
    wire c0, c1, c2, c3, c4;

    assign c0 = cin ^ sub;

    alu_1bit_slice s0 (a[0], b[0], c0, sub, sel, f[0], c1);
    alu_1bit_slice s1 (a[1], b[1], c1, sub, sel, f[1], c2);
    alu_1bit_slice s2 (a[2], b[2], c2, sub, sel, f[2], c3);
    alu_1bit_slice s3 (a[3], b[3], c3, sub, sel, f[3], c4);

    assign cout     = (sel == 2'b11) ? c4 : 1'b0;
    assign overflow = (sel == 2'b11) ? (c3 ^ c4) : 1'b0;
    assign zero     = (f == 4'b0000);
endmodule
