`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"
`include "./include/exception_code.svh"
`include "./include/csr_index.svh"
module IF_IM(
    input wire clk_i,
    input wire rst_i,

    // from IF_PC
    input wire [`ADDR_WIDTH-1:0] fetch_addr_i,

    // interact with arbiter to get instruction
    // ver3: mmu is slaved to IF_IM
    output logic [`ADDR_WIDTH-1:0] wbm_addr_im_o,
    output logic [`DATA_WIDTH-1:0] wbm_wdata_im_o, // not used
    output logic wbm_we_im_o, // not used
    output logic [`SEL_WIDTH-1:0] wbm_sel_im_o,
    output logic wbm_cyc_im_o,
    output logic wbm_stb_im_o,
    input wire [`DATA_WIDTH-1:0] wbm_rdata_im_i,
    input wire wbm_ack_im_i,

    // result
    output logic [`DATA_WIDTH-1:0] fetch_data_o,
    output logic fetch_ack_o,

    // conflict control signal
    input wire stall_im_i,

    // exception detection
    input wire[1:0]cur_priv_i,
    input wire interrupt_enable_i,
    output logic[1:0] IF_priv_o,
    output logic IF_exception_occur_o,
    output logic[`XLEN-1:0] IF_exception_code_o,
    output logic[`ADDR_WIDTH-1:0] IF_exception_addr_o,  // for mtval
    // from MMU
    input logic IF_mmu_page_fault_i
);

    typedef enum logic [2:0] {
        ST_IDLE,
        ST_READ_ACTION,
        ST_DONE
    } state_t;

    state_t state, next_state;

    // state transition
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            state <= ST_IDLE;
        end
        else begin
            state <= next_state;
        end
    end


    // exception type detection
    logic inst_acc_fault_u,inst_addr_misalign;
    logic before_fetch_exception;
    
    //assign inst_acc_fault_u = (cur_priv_i==`PRIV_U)&&((fetch_addr_i<`USER_SPACE_START)||(fetch_addr_i>`USER_SPACE_END));
    assign inst_acc_fault_u = 0; // debug ver3
    assign inst_addr_misalign = (fetch_addr_i[1:0]!=2'b00);    
    assign before_fetch_exception = (interrupt_enable_i && (inst_acc_fault_u || inst_addr_misalign));

    // next state logic
    always_comb begin
        next_state = state; // default stay
        case (state)
            ST_IDLE: begin
                if( before_fetch_exception ) begin
                    next_state = ST_DONE;
                end
                else begin
                    next_state = ST_READ_ACTION;
                end
            end
            ST_READ_ACTION: begin
                if (wbm_ack_im_i) begin
                    next_state = ST_DONE;
                end
            end
            ST_DONE: begin
                if(stall_im_i == 1) begin 
                    next_state = ST_DONE;
                end else begin
                    next_state = ST_IDLE;
                end
            end
            default: begin
            end
        endcase
    end

    // output logic
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            // reset
            wbm_addr_im_o <= `PC_ENTER_ADDR;
            wbm_wdata_im_o <= 0;
            wbm_we_im_o <= 0;
            wbm_sel_im_o <= 0;
            wbm_cyc_im_o <= 0;
            wbm_stb_im_o <= 0;
            fetch_data_o <= 0;
            fetch_ack_o <= 0;
            IF_priv_o <= `PRIV_M;
            
            IF_exception_code_o <= 0;
            IF_exception_addr_o <= 0;
            IF_exception_occur_o <= 0;
        end
        else begin
            case (state)
                ST_IDLE: begin
                    IF_priv_o <= cur_priv_i;
                    // if(fetch_addr_i[1:0] == 2'b00) begin // address aligned
                    if(before_fetch_exception)begin
                        if(inst_acc_fault_u)begin
                            IF_exception_code_o <= `E_INST_ACC_FAULT;
                        end
                        else if(inst_addr_misalign)begin
                            IF_exception_code_o <= `E_INST_ADDR_MISALIGN;
                        end
                        IF_exception_addr_o <= fetch_addr_i;
                        IF_exception_occur_o <= 1;
                        fetch_data_o <= `INSTR_NOP;
                        wbm_cyc_im_o <= 0;
                        wbm_stb_im_o <= 0;
                        fetch_ack_o <= 1;
                    end else begin
                        // normal read
                        wbm_addr_im_o <= fetch_addr_i;
                        wbm_wdata_im_o <= 0;
                        wbm_we_im_o <= 0;
                        wbm_sel_im_o <= 4'b1111;
                        wbm_cyc_im_o <= 1;
                        wbm_stb_im_o <= 1;

                        IF_exception_occur_o <= 0;
                        fetch_ack_o <= 0;
                    end
                end
                ST_READ_ACTION: begin
                    if (wbm_ack_im_i) begin
                        if (IF_mmu_page_fault_i) begin
                            IF_exception_code_o <= `E_INST_PAGE_FAULT;
                            IF_exception_addr_o <= fetch_addr_i;
                            IF_exception_occur_o <= 1;
                            fetch_data_o <= `INSTR_NOP;
                        end else begin
                            IF_exception_occur_o <= 0;
                            fetch_data_o <= wbm_rdata_im_i;
                        end
                        fetch_ack_o <= 1;
                        wbm_cyc_im_o <= 0;
                        wbm_stb_im_o <= 0;
                    end else begin
                    end
                end
                ST_DONE: begin
                    if(stall_im_i == 1) begin 
                        fetch_ack_o <= 1;
                    end else begin
                        fetch_ack_o <= 0;
                    end
                end
                default: begin
                end
            endcase
        end
    end
    
endmodule