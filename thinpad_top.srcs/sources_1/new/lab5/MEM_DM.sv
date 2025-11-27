`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"

module MEM_DM(
    input wire clk_i,
    input wire rst_i,

    // interact with arbiter
    output logic [`ADDR_WIDTH-1:0] wbm_addr_dm_o,
    output logic [`DATA_WIDTH-1:0] wbm_data_dm_o,
    input logic [`DATA_WIDTH-1:0] wbm_data_dm_i,
    output logic wbm_we_dm_o,
    output logic [`SEL_WIDTH-1:0] wbm_sel_dm_o,
    output logic wbm_cyc_dm_o,
    output logic wbm_stb_dm_o,
    input logic wbm_ack_dm_i,

    // from EXE_MEM_REG
    input logic [`DATA_WIDTH-1:0] alu_result_i,
    input logic mem_wen_i,
    input logic mem_ren_i,
    input logic mem_signext_i,
    input logic [2:0] mem_width_i, // for L-type and S-type
    input logic [`DATA_WIDTH-1:0] mem_wdata_i,

    output logic [`DATA_WIDTH-1:0] mem_rdata_o,
    output logic mem_ack_o,

    input logic exception_occur_i,
    input logic IF_im_ack_i,

    // from DM_MMU
    input logic DM_mmu_page_fault_i,
    // to DM_MMU
    output logic DM_load_page_fault_o,
    output logic DM_store_page_fault_o
);

    typedef enum logic [4:0] {
        ST_IDLE,
        ST_READ_ACTION,
        ST_WRITE_ACTION,
        ST_DONE,
        ST_EXCEPTION_OCCUR
    } state_t;

    state_t state, next_state;

    // state transition
    always_ff @(posedge clk_i) begin
        if(rst_i) begin
            state <= ST_IDLE;
        end else begin
            state <= next_state;
        end
    end

    // next state logic
    always_comb begin
        next_state = state; // default stay
        case(state)
            ST_IDLE: begin
                if (mem_ren_i) begin
                    if(exception_occur_i) begin
                        next_state = ST_EXCEPTION_OCCUR;
                    end else begin
                        next_state = ST_READ_ACTION;
                    end
                end else if (mem_wen_i) begin
                    if(exception_occur_i) begin
                        next_state = ST_EXCEPTION_OCCUR;
                    end else begin
                        next_state = ST_WRITE_ACTION;
                    end
                end else begin
                end
            end
            ST_READ_ACTION: begin
                if (wbm_ack_dm_i) begin
                    if (DM_mmu_page_fault_i) begin
                        next_state = ST_EXCEPTION_OCCUR;
                    end else begin
                        next_state = ST_DONE;
                    end
                end
            end
            ST_WRITE_ACTION: begin
                if (wbm_ack_dm_i) begin
                    if (DM_mmu_page_fault_i) begin
                        next_state = ST_EXCEPTION_OCCUR;
                    end else begin
                        next_state = ST_DONE;
                    end
                end
            end
            ST_DONE: begin
                next_state = ST_IDLE;
            end
            ST_EXCEPTION_OCCUR: begin
                if(IF_im_ack_i)begin
                   next_state = ST_IDLE;            
                end
            end
            default: begin
            end
        endcase
    end

    // output logic
    always_ff @(posedge clk_i) begin
        if(rst_i) begin
            wbm_addr_dm_o <= '0;
            wbm_data_dm_o <= '0;
            wbm_we_dm_o <= 1'b0;
            wbm_sel_dm_o <= '0;
            wbm_cyc_dm_o <= 1'b0;
            wbm_stb_dm_o <= 1'b0;
            mem_rdata_o <= '0;
            mem_ack_o <= 1'b0;
            DM_load_page_fault_o <= 1'b0;
            DM_store_page_fault_o <= 1'b0;
        end else begin
            case(state) 
                ST_IDLE: begin
                    if(mem_ren_i && !exception_occur_i) begin
                        // read action
                        wbm_addr_dm_o <= alu_result_i;
                        wbm_we_dm_o <= 1'b0;
                        case(mem_width_i)
                            3'b001: begin
                                if(alu_result_i[1:0] == 2'b00) begin
                                    wbm_sel_dm_o <= 4'b0001; // byte 0
                                end else if (alu_result_i[1:0] == 2'b01) begin
                                    wbm_sel_dm_o <= 4'b0010; // byte 1
                                end else if (alu_result_i[1:0] == 2'b10) begin
                                    wbm_sel_dm_o <= 4'b0100; // byte 2
                                end else begin
                                    wbm_sel_dm_o <= 4'b1000; // byte 3
                                end
                            end
                            3'b010: wbm_sel_dm_o <= 4'b0011; // halfword
                            3'b011: wbm_sel_dm_o <= 4'b0111; // three bytes
                            3'b100: wbm_sel_dm_o <= 4'b1111; // word
                            default: wbm_sel_dm_o <= 4'b1111;
                        endcase
                        wbm_cyc_dm_o <= 1'b1;
                        wbm_stb_dm_o <= 1'b1;
                    end else if (mem_wen_i && !exception_occur_i) begin
                        // write action
                        wbm_addr_dm_o <= alu_result_i;
                        wbm_data_dm_o <= mem_wdata_i;
                        wbm_we_dm_o <= 1'b1;
                        case(mem_width_i)
                            3'b001: begin
                                if(alu_result_i[1:0] == 2'b00) begin
                                    wbm_sel_dm_o <= 4'b0001; // byte 0
                                end else if (alu_result_i[1:0] == 2'b01) begin
                                    wbm_sel_dm_o <= 4'b0010; // byte 1
                                end else if (alu_result_i[1:0] == 2'b10) begin
                                    wbm_sel_dm_o <= 4'b0100; // byte 2
                                end else begin
                                    wbm_sel_dm_o <= 4'b1000; // byte 3
                                end
                            end
                            3'b010: wbm_sel_dm_o <= 4'b0011; // halfword
                            3'b011: wbm_sel_dm_o <= 4'b0111; // three bytes
                            3'b100: wbm_sel_dm_o <= 4'b1111; // word
                            default: wbm_sel_dm_o <= 4'b1111;
                        endcase
                        wbm_cyc_dm_o <= 1'b1;
                        wbm_stb_dm_o <= 1'b1;
                    end
                end

                ST_READ_ACTION: begin
                    if(wbm_ack_dm_i) begin
                        if (DM_mmu_page_fault_i) begin
                            // page fault
                            mem_ack_o <= 1'b1;
                            DM_load_page_fault_o <= 1'b1;
                            DM_store_page_fault_o <= 1'b0;
                            wbm_cyc_dm_o <= 1'b0;
                            wbm_stb_dm_o <= 1'b0;
                            mem_rdata_o <= '0;
                        end else begin
                            mem_ack_o <= 1'b1;
                            // read data
                            case(mem_width_i)
                                3'b001: begin
                                    // byte
                                    case(wbm_sel_dm_o)
                                        4'b0001: mem_rdata_o <= {{24{mem_signext_i ? wbm_data_dm_i[7] : 1'b0}}, wbm_data_dm_i[7:0]};
                                        4'b0010: mem_rdata_o <= {{24{mem_signext_i ? wbm_data_dm_i[15] : 1'b0}}, wbm_data_dm_i[15:8]};
                                        4'b0100: mem_rdata_o <= {{24{mem_signext_i ? wbm_data_dm_i[23] : 1'b0}}, wbm_data_dm_i[23:16]};
                                        4'b1000: mem_rdata_o <= {{24{mem_signext_i ? wbm_data_dm_i[31] : 1'b0}}, wbm_data_dm_i[31:24]};
                                        default: mem_rdata_o <= '0;
                                    endcase
                                end
                                3'b010: begin
                                    // halfword
                                    if(wbm_sel_dm_o == 4'b0011) begin
                                        mem_rdata_o <= {{16{mem_signext_i ? wbm_data_dm_i[15] : 1'b0}}, wbm_data_dm_i[15:0]};
                                    end else begin
                                    end
                                end
                                3'b011: begin
                                    // three bytes
                                    if(wbm_sel_dm_o == 4'b0111) begin
                                        mem_rdata_o <= {{8{mem_signext_i ? wbm_data_dm_i[23] : 1'b0}}, wbm_data_dm_i[23:0]};
                                    end else begin
                                    end
                                end
                                3'b100: begin
                                    // word
                                    mem_rdata_o <= wbm_data_dm_i;
                                end
                                default: mem_rdata_o <= wbm_data_dm_i;
                            endcase
                            wbm_cyc_dm_o <= 1'b0;
                            wbm_stb_dm_o <= 1'b0;
                        end
                    end else begin
                    end
                end

                ST_WRITE_ACTION: begin
                    if(wbm_ack_dm_i) begin
                        if( DM_mmu_page_fault_i) begin
                            // page fault
                            mem_ack_o <= 1'b1;
                            DM_load_page_fault_o <= 1'b0;
                            DM_store_page_fault_o <= 1'b1;
                            wbm_cyc_dm_o <= 1'b0;
                            wbm_stb_dm_o <= 1'b0;
                        end else begin
                            mem_ack_o <= 1'b1;
                            wbm_cyc_dm_o <= 1'b0;
                            wbm_stb_dm_o <= 1'b0;
                        end
                    end else begin
                    end
                end
                ST_EXCEPTION_OCCUR: begin
                    if(IF_im_ack_i)begin
                        mem_ack_o <= 1'b0;
                        DM_load_page_fault_o <= 1'b0;
                        DM_store_page_fault_o <= 1'b0;
                    end else begin
                    end
                end
                ST_DONE: begin
                    mem_ack_o <= 1'b0;
                end
                default: begin
                end
            endcase
        end
    end

endmodule