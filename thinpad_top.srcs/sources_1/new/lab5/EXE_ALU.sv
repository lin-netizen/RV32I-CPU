`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"

module EXE_ALU(
    // from ID_EXE_REG
    input logic [`DATA_WIDTH-1:0] alu_op_a_i,
    input logic [`DATA_WIDTH-1:0] alu_op_b_i,
    input logic [`ALU_OP_WIDTH-1:0] alu_op_i,

    // to EXE_MEM_REG
    output logic [`DATA_WIDTH-1:0] alu_result_o
);

    logic [`DATA_WIDTH-1:0] alu_result;

    always_comb begin
        case(alu_op_i)
            `ALU_OP_ADD: begin
                alu_result = alu_op_a_i + alu_op_b_i;
            end
            `ALU_OP_AND: begin
                alu_result = alu_op_a_i & alu_op_b_i;
            end
            `ALU_OP_OR: begin
                alu_result = alu_op_a_i | alu_op_b_i;
            end
            `ALU_OP_XOR: begin
                alu_result = alu_op_a_i ^ alu_op_b_i;
            end
            `ALU_OP_SLL: begin
                alu_result = alu_op_a_i << alu_op_b_i[4:0];
            end
            `ALU_OP_SRL: begin
                alu_result = alu_op_a_i >> alu_op_b_i[4:0];
            end
            `ALU_OP_PC_PLUS_4: begin
                alu_result = alu_op_a_i + 4;
            end
            `ALU_OP_XNOR: begin
                alu_result = ~(alu_op_a_i ^ alu_op_b_i);
            end
            `ALU_OP_CTZ: begin
                alu_result = 0;
                for (int i = 0; i < 32; i = i + 1) begin
                    if (alu_op_a_i[i] == 1'b0) begin
                        alu_result = alu_result + 1;
                    end else begin
                        break;
                    end
                end
            end
            `ALU_OP_SBCLR: begin
                alu_result = alu_op_a_i & ~(1'b1 << alu_op_b_i[4:0]);
            end
            `ALU_OP_SLTU: begin
                alu_result = ($unsigned(alu_op_a_i) < $unsigned(alu_op_b_i)) ? 1 : 0;
            end
            default: begin
                alu_result = 0;
            end
        endcase
    end

    assign alu_result_o = alu_result;

endmodule