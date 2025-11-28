`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"
`include "./include/csr_index.svh"
`include "./include/exception_code.svh"
`include "./include/vm_def.svh"

module TLB(
    input wire clk_i,
    input wire rst_i,

    // from MMU
    input wire [`VPN_WIDTH-1:0] vpn_check_i,
    input wire need_update_i,
    input wire [`PPN_WIDTH-1:0] ppn_new_i,

    // to MMU
    output logic tlb_hit_o,
    output logic [`PPN_WIDTH-1:0] ppn_o,

    // from ID_DECODER for SFENCE.VMA
    input wire sfence_i
);

    typedef struct packed {
        logic valid;
        logic [`VPN_WIDTH-1:0] vpn;
        logic [`PPN_WIDTH-1:0] ppn;
    } tlb_entry_t;

    tlb_entry_t tlb [0:3];
    logic [1:0] replace_ptr;

    // TLB check logic
    always_comb begin
        tlb_hit_o = 0;
        ppn_o = 0;
        for (int i = 0; i < 4; i++) begin
            if (tlb[i].valid && tlb[i].vpn == vpn_check_i) begin
                tlb_hit_o = 1;
                ppn_o = tlb[i].ppn;
            end
        end
    end

    // TLB update logic
    always_ff @(posedge clk_i) begin
        if (rst_i || sfence_i) begin
            for (int i = 0; i < 4; i++) begin
                tlb[i].valid <= 0;
                tlb[i].vpn <= 0;
                tlb[i].ppn <= 0;
            end
            replace_ptr <= 0;
        end else if (need_update_i) begin
            tlb[replace_ptr].valid <= 1;
            tlb[replace_ptr].vpn <= vpn_check_i;
            tlb[replace_ptr].ppn <= ppn_new_i;
            replace_ptr <= replace_ptr + 1;
        end
    end
    

endmodule