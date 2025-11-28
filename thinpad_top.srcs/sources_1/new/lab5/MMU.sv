`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"
`include "./include/csr_index.svh"
`include "./include/exception_code.svh"
`include "./include/vm_def.svh"

module MMU
(
    // clock
    input wire clk_i,
    input wire rst_i,
    
    // from IM or MEM_DM
    input logic [`ADDR_WIDTH-1:0] mem_addr_i, // virtual address
    input logic [`DATA_WIDTH-1:0] mem_wdata_i, // not used
    input logic mem_we_i,
    input logic mem_cyc_i,
    input logic mem_stb_i,
    input logic [`SEL_WIDTH-1:0] mem_sel_i,
    input logic is_request_from_mem_i, // if 1, request from IM/DM; else from cache, reserved for future use
    // indicate this request is an instruction fetch (IF) when 1; used to enforce X bit checks only for IF
    input logic is_if_i,

    // to arbiter
    output logic [`ADDR_WIDTH-1:0] mmu_addr_o,
    output logic [`DATA_WIDTH-1:0] mmu_wdata_o, // not used
    output logic mmu_we_o,
    output logic mmu_cyc_o,
    output logic mmu_stb_o,
    output logic [`SEL_WIDTH-1:0] mmu_sel_o,

    // from arbiter
    input logic [`DATA_WIDTH-1:0] wbm_mmu_rdata_i,
    input logic wbm_mmu_ack_i,

    // to IM or MEM_DM
    output logic [`DATA_WIDTH-1:0] mmu_rdata_o,
    output logic mmu_ack_o,
    output logic mmu_page_fault_o,
    output logic [`ADDR_WIDTH-1:0] physical_addr_o,

    
    input logic [1:0] curr_privilege_mode_i, 
    input logic [`ADDR_WIDTH-1:0] satp_i, // from MEM_CSR

    // interact with TLB
    output logic [`VPN_WIDTH-1:0] vpn_check_o,
    output logic [`PPN_WIDTH-1:0] ppn_new_o,
    output logic need_tlb_update_o,
    input logic [`PPN_WIDTH-1:0] ppn_i,
    input logic tlb_hit_i
);

    typedef enum logic [2:0] {
        ST_IDLE,
        ST_WALK1,
        ST_WALK2,
        ST_READ, // read or write mem
        ST_DONE
    } state_t;
    state_t state, next_state;

    pte_t pte;
    satp_t satp;
    logic [9:0] vpn1, vpn0;
    logic [`VPN_WIDTH-1:0] vpn;
    logic [`PPN_WIDTH-1:0] ppn;
    logic translate_en;
    logic page_fault_walk1, page_fault_walk2;

    assign vpn1 = mem_addr_i[`VA_VPN1_HIGH:`VA_VPN1_LOW];
    assign vpn0 = mem_addr_i[`VA_VPN0_HIGH:`VA_VPN0_LOW];
    assign vpn = {vpn1, vpn0};
    assign satp = satp_t'(satp_i);

    assign translate_en = (satp.mode == 1) && (curr_privilege_mode_i != `PRIV_M);
    assign pte = pte_t'(wbm_mmu_rdata_i);
    assign page_fault_walk1 = pte.v == 0 || ((pte.r == 0) && (pte.w == 1));
    // For second-level walk: for instruction fetch we must ensure X bit is set;
    // for data accesses (loads/stores) X bit is irrelevant. Use is_if_i to distinguish.
    assign page_fault_walk2 = pte.v == 0 || ((pte.r == 0) && (pte.w == 1)) || (is_if_i && (pte.x == 0)) || (pte.u == 0 && curr_privilege_mode_i == `PRIV_U);

    assign vpn_check_o = {vpn1, vpn0};

    // state transition
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            state <= ST_IDLE;
        end else begin
            state <= next_state;
        end
    end

    // next state logic
    always_comb begin
        next_state = state;
        case (state)
            ST_IDLE: begin
                if(mem_cyc_i && mem_stb_i) begin
                    if(translate_en) begin
                        if(tlb_hit_i) begin
                            next_state = ST_READ;
                        end else begin
                            next_state = ST_WALK1;
                    end
                    end else begin
                        next_state = ST_READ;
                    end
                end else begin
                    // do nothing, stay in IDLE
                end
            end
            ST_WALK1: begin
                if (wbm_mmu_ack_i) begin
                    if (page_fault_walk1) begin
                        next_state = ST_DONE;
                    end else begin
                        next_state = ST_WALK2;
                    end
                end
            end
            ST_WALK2: begin
                if (wbm_mmu_ack_i) begin
                    if (page_fault_walk2) begin
                        next_state = ST_DONE;
                    end else begin
                        next_state = ST_READ;
                    end
                end
            end
            ST_READ: begin
                if (wbm_mmu_ack_i) begin
                    next_state = ST_DONE;
                end else begin 
                    // do nothing, wait for ack
                end
            end
            ST_DONE: begin
                next_state = ST_IDLE;
            end
        endcase
    end

    // output logic
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            // reset all outputs
            mmu_addr_o <= 0;
            mmu_wdata_o <= 0;
            mmu_we_o <= 0;
            mmu_cyc_o <= 0;
            mmu_stb_o <= 0;
            mmu_sel_o <= 0;

            mmu_rdata_o <= 0;
            mmu_ack_o <= 0;
            mmu_page_fault_o <= 0;
            physical_addr_o <= 0;
            // ensure TLB update signals are cleared on reset
            need_tlb_update_o <= 0;
            ppn_new_o <= '0;
        end else begin
            // default: TLB update is a pulse; clear each cycle unless set below
            need_tlb_update_o <= 0;
            ppn_new_o <= '0;
            case(state) 
                ST_IDLE: begin
                    if (mem_cyc_i && mem_stb_i) begin
                        if(translate_en) begin
                            if (tlb_hit_i) begin
                                // TLB hit, use ppn_i to form physical address
                                mmu_addr_o <= {ppn_i[`PPN_WIDTH-3:0], mem_addr_i[`VA_VPO_HIGH:0]};
                                physical_addr_o <= {ppn_i[`PPN_WIDTH-3:0], mem_addr_i[`VA_VPO_HIGH:0]};
                                mmu_wdata_o <= mem_wdata_i;
                                mmu_we_o <= mem_we_i;
                                mmu_cyc_o <= 1;
                                mmu_stb_o <= 1;
                                mmu_sel_o <= mem_sel_i;
                            end else begin
                                // first level page table entry address
                                mmu_addr_o <= {satp.ppn[`PPN_WIDTH-3:0], vpn1, 2'b0}; 
                                mmu_wdata_o <= 0;
                                mmu_we_o <= 0; // read
                                mmu_cyc_o <= 1;
                                mmu_stb_o <= 1;
                                mmu_sel_o <= 4'b1111;
                            end
                        end else begin
                            // no translation
                            mmu_addr_o <= mem_addr_i;
                            mmu_wdata_o <= mem_wdata_i;
                            mmu_we_o <= mem_we_i;
                            mmu_cyc_o <= mem_cyc_i;
                            mmu_stb_o <= mem_stb_i;
                            mmu_sel_o <= mem_sel_i;
                        end
                    end else begin
                        // do nothing, stay in IDLE
                        mmu_cyc_o <= 0;
                        mmu_stb_o <= 0;
                    end
                end

                ST_WALK1: begin
                    if (wbm_mmu_ack_i) begin
                        if (page_fault_walk1) begin
                            // page fault
                            mmu_page_fault_o <= 1;
                            mmu_ack_o <= 1;
                            mmu_rdata_o <= 0;
                            physical_addr_o <= 0;
                            mmu_cyc_o <= 0;
                            mmu_stb_o <= 0;
                        end else begin
                            // read second level page table entry
                            mmu_addr_o <= {pte.ppn[`PPN_WIDTH-3:0], vpn0, 2'b0};
                            mmu_wdata_o <= 0;
                            mmu_we_o <= 0; // read
                            mmu_cyc_o <= 1;
                            mmu_stb_o <= 1;
                            mmu_sel_o <= 4'b1111;
                        end
                    end
                end

                ST_WALK2: begin
                    if (wbm_mmu_ack_i) begin
                        if (page_fault_walk2) begin
                            // page fault
                            mmu_page_fault_o <= 1;
                            mmu_ack_o <= 1;
                            mmu_rdata_o <= 0;
                            physical_addr_o <= 0;
                            mmu_cyc_o <= 0;
                            mmu_stb_o <= 0;
                        end else begin
                            // prepare for read or write
                            mmu_addr_o <= {pte.ppn[`PPN_WIDTH-3:0], mem_addr_i[`VA_VPO_HIGH:0]};
                            physical_addr_o <= {pte.ppn[`PPN_WIDTH-3:0], mem_addr_i[`VA_VPO_HIGH:0]};
                            mmu_wdata_o <= mem_wdata_i;
                            mmu_we_o <= mem_we_i;
                            mmu_cyc_o <= 1;
                            mmu_stb_o <= 1;
                            mmu_sel_o <= mem_sel_i;
                            // indicate TLB needs to be updated
                            need_tlb_update_o <= 1;
                            ppn_new_o <= pte.ppn;
                        end
                    end
                end

                ST_READ: begin
                    if (wbm_mmu_ack_i) begin
                        // read done
                        mmu_rdata_o <= wbm_mmu_rdata_i;
                        mmu_ack_o <= 1;
                        mmu_page_fault_o <= 0;
                        mmu_cyc_o <= 0;
                        mmu_stb_o <= 0;
                    end else begin
                        // do nothing, wait for ack
                    end
                end

                ST_DONE: begin
                    // do nothing, wait for next request
                    mmu_cyc_o <= 0;
                    mmu_stb_o <= 0;
                    mmu_ack_o <= 0;
                    mmu_page_fault_o <= 0;
                end

            endcase
        end
    end


endmodule