// 32-bit Single-Cycle MIPS Datapath

module mips_pc (input clk, input reset, input [31:0] pc_next, output reg [31:0] pc);
    always @(posedge clk or posedge reset) begin
        if (reset)
            pc <= 32'd0;
        else
            pc <= pc_next;
    end
endmodule

module mips_adder (input [31:0] a, input [31:0] b, output [31:0] y);
    assign y = a + b;
endmodule

module mips_sl2 (input [31:0] a, output [31:0] y);
    assign y = {a[29:0], 2'b00};
endmodule

module mips_sign_extend (input [15:0] imm16, output [31:0] imm32);
    assign imm32 = {{16{imm16[15]}}, imm16};
endmodule

module mips_mux2 #(parameter WIDTH = 32) (
    input [WIDTH-1:0] d0, d1,
    input sel,
    output [WIDTH-1:0] y
);
    assign y = sel ? d1 : d0;
endmodule

module mips_imem (input [31:0] addr, output [31:0] instr);
    reg [31:0] rom [0:63];
    assign instr = rom[addr[7:2]];
endmodule

module mips_regfile (
    input clk,
    input reg_write,
    input [4:0] ra1, ra2, wa,
    input [31:0] wd,
    output [31:0] rd1, rd2
);
    reg [31:0] rf [0:31];
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1)
            rf[i] = 32'd0;
    end

    always @(posedge clk) begin
        if (reg_write && wa != 5'd0)
            rf[wa] <= wd;
    end

    assign rd1 = (ra1 == 5'd0) ? 32'd0 : rf[ra1];
    assign rd2 = (ra2 == 5'd0) ? 32'd0 : rf[ra2];
endmodule

module mips_dmem (
    input clk,
    input mem_write, mem_read,
    input [31:0] addr, wd,
    output [31:0] rd
);
    reg [31:0] ram [0:63];
    integer i;

    initial begin
        for (i = 0; i < 64; i = i + 1)
            ram[i] = 32'd0;
    end

    always @(posedge clk) begin
        if (mem_write)
            ram[addr[7:2]] <= wd;
    end

    assign rd = mem_read ? ram[addr[7:2]] : 32'd0;
endmodule

module mips_main_control (
    input [5:0] opcode,
    output reg reg_dst, alu_src, mem_to_reg, reg_write,
    output reg mem_read, mem_write, branch, jump,
    output reg [1:0] alu_op
);
    always @(*) begin
        reg_dst = 0; alu_src = 0; mem_to_reg = 0; reg_write = 0;
        mem_read = 0; mem_write = 0; branch = 0; jump = 0;
        alu_op = 2'b00;

        case (opcode)
            6'b000000: begin // R-type
                reg_dst = 1; reg_write = 1; alu_op = 2'b10;
            end
            6'b100011: begin // lw
                alu_src = 1; mem_to_reg = 1; reg_write = 1; mem_read = 1;
            end
            6'b101011: begin // sw
                alu_src = 1; mem_write = 1;
            end
            6'b000100: begin // beq
                branch = 1; alu_op = 2'b01;
            end
            6'b001000: begin // addi
                alu_src = 1; reg_write = 1;
            end
            6'b000010: begin // j
                jump = 1;
            end
        endcase
    end
endmodule

module mips_alu_control (input [1:0] alu_op, input [5:0] funct, output reg [3:0] alu_ctrl);
    always @(*) begin
        case (alu_op)
            2'b00: alu_ctrl = 4'b0010; // add
            2'b01: alu_ctrl = 4'b0110; // sub
            2'b10: begin
                case (funct)
                    6'b100000: alu_ctrl = 4'b0010; // add
                    6'b100010: alu_ctrl = 4'b0110; // sub
                    6'b100100: alu_ctrl = 4'b0000; // and
                    6'b100101: alu_ctrl = 4'b0001; // or
                    6'b101010: alu_ctrl = 4'b0111; // slt
                    default:   alu_ctrl = 4'b0010;
                endcase
            end
            default: alu_ctrl = 4'b0010;
        endcase
    end
endmodule

module mips_alu (
    input [31:0] a, b,
    input [3:0] alu_ctrl,
    output reg [31:0] result,
    output zero
);
    always @(*) begin
        case (alu_ctrl)
            4'b0000: result = a & b;
            4'b0001: result = a | b;
            4'b0010: result = a + b;
            4'b0110: result = a - b;
            4'b0111: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            default: result = 32'd0;
        endcase
    end

    assign zero = (result == 32'd0);
endmodule

module single_cycle_mips (
    input clk,
    input reset,
    output [31:0] pc,
    output [31:0] instr,
    output [31:0] alu_result,
    output [31:0] write_data,
    output [31:0] mem_read_data,
    output mem_write,
    output reg_write
);
    wire reg_dst, alu_src, mem_to_reg, mem_read, branch, jump, zero, pc_src;
    wire [1:0] alu_op;
    wire [3:0] alu_ctrl;
    wire [4:0] write_reg;
    wire [31:0] pc_next, pc_plus4, pc_branch, pc_branch_mux, pc_jump;
    wire [31:0] sign_imm, sign_imm_shifted;
    wire [31:0] src_a, src_b, reg_wd;

    mips_pc    u_pc      (clk, reset, pc_next, pc);
    mips_adder u_pc_add4 (pc, 32'd4, pc_plus4);
    mips_imem  u_imem    (pc, instr);

    mips_main_control u_ctrl (
        instr[31:26], reg_dst, alu_src, mem_to_reg, reg_write,
        mem_read, mem_write, branch, jump, alu_op
    );

    mips_alu_control u_aluctrl (alu_op, instr[5:0], alu_ctrl);

    mips_mux2 #(5) u_wrmux (instr[20:16], instr[15:11], reg_dst, write_reg);
    mips_regfile   u_rf    (clk, reg_write, instr[25:21], instr[20:16], write_reg, reg_wd, src_a, write_data);
    mips_sign_extend u_sext (instr[15:0], sign_imm);

    mips_mux2 #(32) u_srcbmux (write_data, sign_imm, alu_src, src_b);
    mips_alu        u_alu     (src_a, src_b, alu_ctrl, alu_result, zero);

    mips_sl2   u_immsh     (sign_imm, sign_imm_shifted);
    mips_adder u_pc_branch (pc_plus4, sign_imm_shifted, pc_branch);

    assign pc_src  = branch & zero;
    assign pc_jump = {pc_plus4[31:28], instr[25:0], 2'b00};

    mips_mux2 #(32) u_pcbrmux  (pc_plus4, pc_branch, pc_src, pc_branch_mux);
    mips_mux2 #(32) u_pcjmpmux (pc_branch_mux, pc_jump, jump, pc_next);

    mips_dmem       u_dmem   (clk, mem_write, mem_read, alu_result, write_data, mem_read_data);
    mips_mux2 #(32) u_resmux (alu_result, mem_read_data, mem_to_reg, reg_wd);
endmodule
