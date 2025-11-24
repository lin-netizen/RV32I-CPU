`include "./include/bitwidth_def.svh"

module IF_MUX_PC
(
    // from IF_PC
    input logic [`ADDR_WIDTH-1:0] pc_i,             

    // from ID_BRANCH_PC
    input logic [`ADDR_WIDTH-1:0] pc_from_branch_i, 
    input logic need_branch_i,               
    // FROM MEM_CSR
    input logic mem_mret_signal_i,
    input logic mem_exception_occur_i,
    input logic [`ADDR_WIDTH-1:0] mem_exception_handler_pc_i,       
    input logic [`ADDR_WIDTH-1:0] mepc_i,
    // to IF_PC
    output logic [`ADDR_WIDTH-1:0] pc_from_mux_o     
);
    always_comb begin
        if (need_branch_i) begin
            pc_from_mux_o = pc_from_branch_i;
        end
        else if (mem_exception_occur_i) begin
            pc_from_mux_o = mem_exception_handler_pc_i;
        end
        else if (mem_mret_signal_i) begin
            pc_from_mux_o = mepc_i;
        end
        else begin
            pc_from_mux_o = pc_i + 4;
        end
    end

endmodule