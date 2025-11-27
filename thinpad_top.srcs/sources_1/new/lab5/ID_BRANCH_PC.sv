`include "./include/instr_addr_def.svh"
`include "./include/bitwidth_def.svh"
`include "./include/exception_code.svh"
`include "./include/csr_index.svh"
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
    output logic need_branch_o, // also to PIPELINE_CTRL
    // EXCEPTION
    input wire[1:0]ID_priv,
    input wire ID_decoder_exception_occur_i,
    input wire [`XLEN-1:0]ID_decoder_exception_code_i,
    input wire [`XLEN-1:0] ID_decoder_exception_addr_i,
    output logic ID_branch_exception_occur_o,
    output logic[`XLEN-1:0] ID_branch_exception_code_o,
    output logic[`XLEN-1:0] ID_branch_exception_addr_o,
    input wire interrupt_enable_i
);
    logic inst_acc_fault_u,inst_addr_misalign;
    
    //assign inst_acc_fault_u = (ID_priv==`PRIV_U)&&((pc_from_branch_o<`USER_SPACE_START)||(pc_from_branch_o>`USER_SPACE_END));
    assign inst_acc_fault_u = 0; // debug ver3
    assign inst_addr_misalign = (pc_from_branch_o[1:0]!=2'b00);    
    assign ID_branch_exception_occur_o = (interrupt_enable_i && (ID_decoder_exception_occur_i || inst_acc_fault_u || inst_addr_misalign));
    assign ID_branch_exception_code_o = ID_decoder_exception_occur_i ? ID_decoder_exception_code_i :
                                        inst_acc_fault_u ? `E_INST_ACC_FAULT :
                                        inst_addr_misalign ? `E_INST_ADDR_MISALIGN: 0;
    assign ID_branch_exception_addr_o = ID_decoder_exception_occur_i ? ID_decoder_exception_addr_i :
                                         inst_acc_fault_u ? pc_from_branch_o :
                                         inst_addr_misalign ? pc_from_branch_o : 0;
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