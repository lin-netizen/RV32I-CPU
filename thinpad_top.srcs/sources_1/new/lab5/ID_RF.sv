`include "./include/bitwidth_def.svh"

module ID_RF (
    input wire clk_i,
    input wire rst_i,

    input logic [`DATA_WIDTH-1:0] rf_wdata_i,
    input logic [`REG_WIDTH-1:0] rf_waddr_i,
    input logic rf_wen_i,

    input logic [`REG_WIDTH-1:0] rf_raddr_a_i,
    input logic [`REG_WIDTH-1:0] rf_raddr_b_i,
    output logic [`DATA_WIDTH-1:0] rf_rdata_a_o,
    output logic [`DATA_WIDTH-1:0] rf_rdata_b_o
); 

    // register file
    logic [`DATA_WIDTH-1:0] regfile [0:`REG_NUM-1];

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

    // read port
    assign rf_rdata_a_o = (rf_raddr_a_i == 0) ? 32'b0 : regfile[rf_raddr_a_i];
    assign rf_rdata_b_o = (rf_raddr_b_i == 0) ? 32'b0 : regfile[rf_raddr_b_i];

endmodule