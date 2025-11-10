`include "./include/bitwidth_def.svh"

module IF_MUX_PC
(
    // from IF_PC
    input logic [`ADDR_WIDTH-1:0] pc_i,             

    // from ID_BRANCH_PC
    input logic [`ADDR_WIDTH-1:0] pc_from_branch_i, 
    input logic need_branch_i,                      

    // to IF_PC
    output logic [`ADDR_WIDTH-1:0] pc_from_mux_o     
);
    always_comb begin
        if (need_branch_i) begin
            pc_from_mux_o = pc_from_branch_i;
        end
        else begin
            pc_from_mux_o = pc_i + 4;
        end
    end

endmodule