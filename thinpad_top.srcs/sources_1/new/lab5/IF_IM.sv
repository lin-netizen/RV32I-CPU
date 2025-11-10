`include "./include/bitwidth_def.svh"
`include "./include/instr_addr_def.svh"

module IF_IM(
    input wire clk_i,
    input wire rst_i,

    // from IF_PC
    input wire [`ADDR_WIDTH-1:0] fetch_addr_i,

    // interact with arbiter to get instruction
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
    input wire stall_im_i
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

    // next state logic
    always_comb begin
        next_state = state; // default stay
        case (state)
            ST_IDLE: begin
                if (fetch_addr_i[1:0] == 2'b00) begin // address aligned
                    next_state = ST_READ_ACTION;
                end else begin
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
        end
        else begin
            case (state)
                ST_IDLE: begin
                    if(fetch_addr_i[1:0] == 2'b00) begin // address aligned
                        wbm_addr_im_o <= fetch_addr_i;
                        wbm_wdata_im_o <= 0;
                        wbm_we_im_o <= 0;
                        wbm_sel_im_o <= 4'b1111;
                        wbm_cyc_im_o <= 1;
                        wbm_stb_im_o <= 1;
                        fetch_ack_o <= 0;
                    end else begin
                    end
                end
                ST_READ_ACTION: begin
                    if (wbm_ack_im_i) begin
                        fetch_data_o <= wbm_rdata_im_i;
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