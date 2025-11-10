`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"

module IF_PC(
    input logic clk_i,
    input logic rst_i,

    input logic [`ADDR_WIDTH-1:0] pc_from_mux_i,
    
    input logic stall_pc_i,

    output logic [`ADDR_WIDTH-1:0] pc_o
);

    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            pc_o <= `PC_ENTER_ADDR;
        end
        else if (stall_pc_i) begin
        end
        else begin
            pc_o <= pc_from_mux_i;
        end
    end

endmodule