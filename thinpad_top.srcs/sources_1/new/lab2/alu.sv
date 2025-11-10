`timescale 1ns / 1ps
module ALU (
    input logic [15:0] op_a,
    input logic [15:0] op_b,
    input logic [3:0] op,
    output logic [15:0] result
);
    reg [15:0] res;
    always_comb begin
        case (op)
            4'b0001: res = op_a + op_b; // ADD
            4'b0010: res = op_a - op_b; // SUB
            4'b0011: res = op_a & op_b; // AND
            4'b0100: res = op_a | op_b; // OR
            4'b0101: res = op_a ^ op_b; // XOR
            4'b0110: res = ~ op_a;    // NOT
            4'b0111: res = op_a << op_b[3:0];               // SLL
            4'b1000: res = op_a >> op_b[3:0];               // SRL
            4'b1001: res = $signed(op_a) >>> op_b[3:0];     // SRA
            4'b1010: res = (op_a << op_b[3:0]) | (op_a >> (16 - op_b[3:0])); // ROL
            default: res = 16'b0;
        endcase
    end

    assign result = res;

endmodule