`include "./include/bitwidth_def.svh"

module ID_MUX_OP_A(
    // from ID_DECODER
    input logic use_rs1_i,

    // from ID_RF
    input logic [`DATA_WIDTH-1:0] rf_data_a_i,

    // from IF_ID_REG
    input logic [`ADDR_WIDTH-1:0] pc_i,

    // to ID_EXE_REG, used by EXE_ALU
    output logic [`DATA_WIDTH-1:0] alu_op_a_o
);

    always_comb begin
        if (use_rs1_i) begin
            alu_op_a_o = rf_data_a_i;
        end
        else begin
            alu_op_a_o = pc_i;
        end
    end

endmodule