`include "./include/bitwidth_def.svh"

module ID_RF (
    input wire clk_i,
    input wire rst_i,

    // from WB stage
    input logic [`DATA_WIDTH-1:0] rf_wdata_i,
    input logic [`REG_WIDTH-1:0] rf_waddr_i,
    input logic rf_wen_i,

    input logic [`REG_WIDTH-1:0] rf_raddr_a_i,
    input logic [`REG_WIDTH-1:0] rf_raddr_b_i,
    output logic [`DATA_WIDTH-1:0] rf_rdata_a_o,
    output logic [`DATA_WIDTH-1:0] rf_rdata_b_o,

    // data bypassing inputs (from EXE, MEM stages)
    input logic [`REG_WIDTH-1:0] EXE_rf_waddr_i,
    input logic [`DATA_WIDTH-1:0] EXE_alu_result_i,
    input logic EXE_rf_wen_i,
    input logic [`REG_WIDTH-1:0] MEM_rf_waddr_i,
    input logic [`DATA_WIDTH-1:0] MEM_rf_wdata_i,
    input logic MEM_rf_wen_i
); 

    // register file
    logic [`DATA_WIDTH-1:0] regfile [0:`REG_NUM-1];

    // read port with data bypassing
    always_comb begin
        // read port A
        if (rf_raddr_a_i == EXE_rf_waddr_i && EXE_rf_wen_i && (EXE_rf_waddr_i != 0)) begin
            rf_rdata_a_o = EXE_alu_result_i;
        end
        else if (rf_raddr_a_i == MEM_rf_waddr_i && MEM_rf_wen_i && (MEM_rf_waddr_i != 0)) begin
            rf_rdata_a_o = MEM_rf_wdata_i;
        end
        else if (rf_raddr_a_i == rf_waddr_i && rf_wen_i && (rf_waddr_i != 0)) begin
            rf_rdata_a_o = rf_wdata_i;
        end
        else begin
            rf_rdata_a_o = regfile[rf_raddr_a_i];
        end

        // read port B
        if (rf_raddr_b_i == EXE_rf_waddr_i && EXE_rf_wen_i && (EXE_rf_waddr_i != 0)) begin
            rf_rdata_b_o = EXE_alu_result_i;
        end
        else if (rf_raddr_b_i == MEM_rf_waddr_i && MEM_rf_wen_i && (MEM_rf_waddr_i != 0)) begin
            rf_rdata_b_o = MEM_rf_wdata_i;
        end
        else if (rf_raddr_b_i == rf_waddr_i && rf_wen_i && (rf_waddr_i != 0)) begin
            rf_rdata_b_o = rf_wdata_i;
        end
        else begin
            rf_rdata_b_o = regfile[rf_raddr_b_i];
        end
    end

    // write port
    always_ff @(posedge clk_i) begin
        if(rst_i) begin
            // reset all registers to 0
            for (int i = 0; i < `REG_NUM; i++) begin
                regfile[i] <= `DATA_WIDTH'b0;
            end
        end
        else begin
            if (rf_wen_i && (rf_waddr_i != 0)) begin
                regfile[rf_waddr_i] <= rf_wdata_i;
            end
        end
    end

endmodule