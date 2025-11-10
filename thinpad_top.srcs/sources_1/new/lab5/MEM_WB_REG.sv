`include "./include/instr_addr_def.svh"
`include "./include/bitwidth_def.svh"

module MEM_WB_REG(
    input wire clk_i,
    input wire rst_i,

    // from MEM stage
    input wire [`REG_WIDTH-1:0] MEM_rf_waddr_i,
    input wire [`DATA_WIDTH-1:0] MEM_rf_wdata_i,
    input wire MEM_rf_wen_i,
    input wire [`ADDR_WIDTH-1:0] MEM_pc_i,
    input wire [`INSTR_TYPE_WIDTH-1:0]  MEM_instr_type_i, //debug
    input wire [`DATA_WIDTH-1:0] MEM_instr_i, //debug

    // to WB stage
    output logic [`REG_WIDTH-1:0] WB_rf_waddr_o,
    output logic [`DATA_WIDTH-1:0] WB_rf_wdata_o,
    output logic WB_rf_wen_o,
    output logic [`ADDR_WIDTH-1:0] WB_pc_o,
    output logic [`INSTR_TYPE_WIDTH-1:0]  WB_instr_type_o, //debug
    output logic [`DATA_WIDTH-1:0] WB_instr_o, //debug

    //conflict control signal
    input wire bubble_mem_wb_i
);

    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            WB_rf_waddr_o <= 0;
            WB_rf_wdata_o <= 0;
            WB_rf_wen_o <= 0;
            WB_pc_o <= `PC_NOP_ADDR;
        end
        else if (bubble_mem_wb_i) begin
            WB_rf_waddr_o <= 0;
            WB_rf_wdata_o <= 0;
            WB_rf_wen_o <= 0;
            WB_pc_o <= `PC_NOP_ADDR;
        end
        else begin
            WB_rf_waddr_o <= MEM_rf_waddr_i;
            WB_rf_wdata_o <= MEM_rf_wdata_i;
            WB_rf_wen_o <= MEM_rf_wen_i;
            WB_pc_o <= MEM_pc_i;
            WB_instr_type_o <= MEM_instr_type_i; //debug
            WB_instr_o <= MEM_instr_i; //debug
        end
    end

endmodule