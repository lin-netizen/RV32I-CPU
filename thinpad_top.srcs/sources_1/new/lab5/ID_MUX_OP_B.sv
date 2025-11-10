`include "./include/bitwidth_def.svh"

module ID_MUX_OP_B(
    // from ID_DECODER
    input logic use_rs2_i,
    input logic [`DATA_WIDTH-1:0] imm_i,

    // from ID_RF
    input logic [`DATA_WIDTH-1:0] rf_data_b_i,

    // to ID_EXE_REG, used by EXE_ALU
    output logic [`DATA_WIDTH-1:0] alu_op_b_o
);

    always_comb begin
        if (use_rs2_i) begin
            alu_op_b_o = rf_data_b_i;
        end
        else begin
            alu_op_b_o = imm_i;
        end
    end

endmodule