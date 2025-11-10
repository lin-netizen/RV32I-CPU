`include "./include/instr_addr_def.svh"
`include "./include/bitwidth_def.svh"

module ID_BRANCH_PC(
    // from IF_ID_REG
    input wire [`ADDR_WIDTH-1:0] pc_i,

    // from ID_DECODER
    input logic [`INSTR_TYPE_WIDTH-1:0] instr_type_i,
    input logic [`DATA_WIDTH-1:0] rf_data_a_i,
    input logic [`DATA_WIDTH-1:0] rf_data_b_i,
    input logic [`DATA_WIDTH-1:0] imm_i,

    // to IF_MUX_PC
    output logic [`ADDR_WIDTH-1:0] pc_from_branch_o,
    output logic need_branch_o // also to CONTROLLER
);

    always_comb begin
        pc_from_branch_o = pc_i + 4;
        need_branch_o = 0;
        case (instr_type_i)
            `BEQ: begin
                if (rf_data_a_i == rf_data_b_i) begin
                    pc_from_branch_o = pc_i + imm_i;
                    need_branch_o = 1;
                end else begin
                end
            end
            `BNE: begin
                if (rf_data_a_i != rf_data_b_i) begin
                    pc_from_branch_o = pc_i + imm_i;
                    need_branch_o = 1;
                end else begin
                end
            end
            `JALR: begin
                pc_from_branch_o = (rf_data_a_i + imm_i) & ~32'h0000_0001; // to make sure the last bit is 0
                need_branch_o = 1;
            end
            `JAL: begin
                pc_from_branch_o = pc_i + imm_i;
                need_branch_o = 1;
            end
            default: begin

            end
        endcase
    end

endmodule