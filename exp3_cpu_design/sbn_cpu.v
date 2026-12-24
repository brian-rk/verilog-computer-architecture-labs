// SBN Single-Instruction CPU (Subtract and Branch if Negative)
// Format: SBN a, b, c -> Mem[a] = Mem[a] - Mem[b]; if (Mem[a] < 0) PC = c

module sbn_memory (
    input clk,
    input we,
    input [3:0] addr,
    input [11:0] wdata,
    output [11:0] rdata
);
    reg [11:0] mem [0:15];

    assign rdata = mem[addr];

    always @(posedge clk) begin
        if (we)
            mem[addr] <= wdata;
    end
endmodule

module sbn_subtractor_alu (
    input signed [11:0] op_a,
    input signed [11:0] op_b,
    output signed [11:0] diff,
    output is_neg
);
    assign diff = op_a - op_b;
    assign is_neg = diff[11];
endmodule

module sbn_cpu (
    input clk,
    input reset,
    output reg [3:0] pc,
    output reg [11:0] ir,
    output reg [3:0] mar,
    output reg [11:0] mbr,
    output reg [11:0] acc,
    output reg [2:0] state,
    output reg halted
);
    parameter FETCH1  = 3'd0,
              FETCH2  = 3'd1,
              READ_B  = 3'd2,
              READ_A  = 3'd3,
              EXEC_WB = 3'd4,
              HALT    = 3'd5;

    reg mem_we;
    reg [11:0] mem_wdata;
    wire [11:0] mem_rdata;

    wire signed [11:0] alu_diff;
    wire alu_neg;

    wire [3:0] addr_a = ir[11:8];
    wire [3:0] addr_b = ir[7:4];
    wire [3:0] addr_c = ir[3:0];

    sbn_memory u_mem (clk, mem_we, mar, mem_wdata, mem_rdata);
    sbn_subtractor_alu u_alu (acc, mbr, alu_diff, alu_neg);

    always @(*) begin
        if (state == EXEC_WB) begin
            mem_we = 1'b1;
            mem_wdata = alu_diff;
        end else begin
            mem_we = 1'b0;
            mem_wdata = 12'd0;
        end
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            pc <= 4'd0;
            ir <= 12'd0;
            mar <= 4'd0;
            mbr <= 12'd0;
            acc <= 12'd0;
            state <= FETCH1;
            halted <= 1'b0;
        end else begin
            case (state)
                FETCH1: begin
                    mar <= pc;
                    state <= FETCH2;
                end

                FETCH2: begin
                    ir <= mem_rdata;
                    mar <= mem_rdata[7:4];
                    state <= READ_B;
                end

                READ_B: begin
                    mbr <= mem_rdata;
                    mar <= addr_a;
                    state <= READ_A;
                end

                READ_A: begin
                    acc <= mem_rdata;
                    state <= EXEC_WB;
                end

                EXEC_WB: begin
                    mbr <= alu_diff;
                    if (alu_neg) begin
                        if (addr_c == pc) begin
                            halted <= 1'b1;
                            state <= HALT;
                        end else begin
                            pc <= addr_c;
                            state <= FETCH1;
                        end
                    end else begin
                        pc <= pc + 4'd1;
                        state <= FETCH1;
                    end
                end

                HALT: begin
                    halted <= 1'b1;
                    state <= HALT;
                end

                default: state <= FETCH1;
            endcase
        end
    end
endmodule
