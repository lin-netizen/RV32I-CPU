`include "./include/instr_addr_def.svh"
`include "./include/bitwidth_def.svh"

module MEM_MUX_WB(
    // from EXE_MEM_REG
    input logic [`DATA_WIDTH-1:0] alu_result_i,
    input logic [2:0] mem_mux_i,
    input logic [`ADDR_WIDTH-1:0] pc_i,

    // from MEM_DM
    input logic [`DATA_WIDTH-1:0] mem_rdata_i,

    // to MEM_WB_REG
    output logic [`DATA_WIDTH-1:0] rf_wdata_o
);

    always_comb begin
        case (mem_mux_i)
            `ALU_RESULT: begin
                rf_wdata_o = alu_result_i;
            end
            `DM_RDATA: begin
                rf_wdata_o = mem_rdata_i;
            end
            `PC_PLUS_4: begin
                rf_wdata_o = pc_i + 4;
            end
            default: begin
                rf_wdata_o = '0;
            end
        endcase
    end
endmodule