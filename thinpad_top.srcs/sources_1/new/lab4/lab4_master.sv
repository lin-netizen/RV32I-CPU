module lab4_master #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
) (
    input wire clk_i,
    input wire rst_i,

    input wire [ADDR_WIDTH-1:0] addr_i,

    // wishbone master
    output reg wb_cyc_o,
    output reg wb_stb_o,
    input wire wb_ack_i,
    output reg [ADDR_WIDTH-1:0] wb_adr_o,
    output reg [DATA_WIDTH-1:0] wb_dat_o,
    input wire [DATA_WIDTH-1:0] wb_dat_i,
    output reg [DATA_WIDTH/8-1:0] wb_sel_o,
    output reg wb_we_o
);

  logic [ADDR_WIDTH-1:0] addr_reg; // 存储输入地址
  logic [4:0] count_reg = 0;
  logic [DATA_WIDTH-1:0] data_reg, uart_data_reg; // 存储写入数据,串口读取数据

  typedef enum logic [4:0] {
    ST_IDLE,
    READ_AWAIT_ACTION,
    READ_AWAIT_CHECK,
    READ_DATA_ACTION,
    READ_DATA_DONE,
    WRITE_SRAM_ACTION,
    WRITE_SRAM_DONE,
    WRITE_AWAIT_ACTION,
    WRITE_AWAIT_CHECK,
    WRITE_DATA_ACTION,
    WRITE_DATA_DONE,
    DONE
  } state_t;  

  state_t state , next_state;


  // 下一状态
  always_ff @(posedge clk_i) begin
    if(rst_i) begin
      state <= ST_IDLE;
    end else begin
      state <= next_state;
    end
  end

  // 状态转移
  always_comb begin
    next_state = state;
    case(state)
      ST_IDLE: begin
        next_state = READ_AWAIT_ACTION;
      end
      READ_AWAIT_ACTION:begin
        if(wb_ack_i) begin
          next_state = READ_AWAIT_CHECK;
        end
      end
      READ_AWAIT_CHECK:begin
        if(uart_data_reg[8] == 1) begin
          next_state = READ_DATA_ACTION;
        end else begin
          next_state = ST_IDLE;
        end
      end
      READ_DATA_ACTION:begin
        if(wb_ack_i) begin
          next_state = READ_DATA_DONE;
        end
      end
      READ_DATA_DONE:begin
        next_state = WRITE_SRAM_ACTION;
      end
      WRITE_SRAM_ACTION:begin
        if(wb_ack_i) begin
          next_state = WRITE_SRAM_DONE;
        end
      end
      WRITE_SRAM_DONE:begin
        next_state = WRITE_AWAIT_ACTION;
      end
      WRITE_AWAIT_ACTION:begin
        if(wb_ack_i) begin
          next_state = WRITE_AWAIT_CHECK;
        end
      end
      WRITE_AWAIT_CHECK:begin
        if(uart_data_reg[13] == 1) begin
          next_state = WRITE_DATA_ACTION;
        end else begin
          next_state = WRITE_SRAM_DONE;
        end
      end
      WRITE_DATA_ACTION:begin
        if(wb_ack_i) begin
          next_state = WRITE_DATA_DONE;
        end
      end
      WRITE_DATA_DONE:begin
        if(count_reg == 10) begin
          next_state = DONE;
        end else begin
          next_state = ST_IDLE;
        end
      end
      DONE: begin
        next_state = DONE;
      end
      default: begin
        next_state = state;
      end
    endcase
  end


  // 状态转移动作
  always_ff @(posedge clk_i) begin
    if(rst_i) begin
      wb_cyc_o <= 1'b0;
      wb_stb_o <= 1'b0;
      wb_we_o <= 1'b0;
      wb_adr_o <= 32'h0;
      wb_dat_o <= 32'h0;
      wb_sel_o <= 4'b0000;
      addr_reg <= addr_i; // 存储输入地址
      data_reg <= 32'h0;
      uart_data_reg <= 32'h0;
      count_reg <= 0;
    end else begin
      case(state)
        ST_IDLE:begin
          wb_cyc_o <= 1'b1;
          wb_stb_o <= 1'b1;
          wb_we_o <= 1'b0; // 读
          wb_adr_o <= 32'h10000005; // 读状态寄存器
          wb_sel_o <= 4'b0010; // 读一个字节
        end
        READ_AWAIT_ACTION:begin
          if(wb_ack_i) begin
            uart_data_reg <= wb_dat_i;
            wb_cyc_o <= 1'b0;
            wb_stb_o <= 1'b0;
          end else begin
          end
        end
        READ_AWAIT_CHECK:begin
          if(uart_data_reg[8] == 1) begin
            wb_cyc_o <= 1'b1;
            wb_stb_o <= 1'b1;
            wb_we_o <= 1'b0; // 读
            wb_adr_o <= 32'h10000000; // 读数据寄存器
            wb_sel_o <= 4'b0001; // 读一个字节
          end else begin
          end
        end
        READ_DATA_ACTION:begin
          if(wb_ack_i) begin
            data_reg <= wb_dat_i & 32'h0000_00FF; // 只取低8位
            wb_cyc_o <= 1'b0;
            wb_stb_o <= 1'b0;
          end else begin
          end
        end
        READ_DATA_DONE:begin
          wb_cyc_o <= 1'b1;
          wb_stb_o <= 1'b1;
          wb_we_o <= 1'b1; // 写
          wb_adr_o <= addr_reg;
          wb_dat_o <= data_reg ;
          wb_sel_o <= 4'b0001;
        end
        WRITE_SRAM_ACTION:begin
          if(wb_ack_i) begin
            wb_cyc_o <= 1'b0;
            wb_stb_o <= 1'b0;
          end else begin
          end
        end
        WRITE_SRAM_DONE:begin
          wb_cyc_o <= 1'b1;
          wb_stb_o <= 1'b1;
          wb_we_o <= 1'b0; // 读
          wb_adr_o <= 32'h10000005; // 读状态寄存器
          wb_sel_o <= 4'b0010; // 读一个字节
        end
        WRITE_AWAIT_ACTION:begin
          if(wb_ack_i) begin
            uart_data_reg <= wb_dat_i;
            wb_cyc_o <= 1'b0;
            wb_stb_o <= 1'b0;
          end else begin
          end
        end
        WRITE_AWAIT_CHECK:begin
          if(uart_data_reg[13] == 1) begin
            wb_cyc_o <= 1'b1;
            wb_stb_o <= 1'b1;
            wb_we_o <= 1'b1; // 写
            wb_adr_o <= 32'h10000000; // 写数据寄存器
            wb_dat_o <= data_reg;
            wb_sel_o <= 4'b0001; // 写一个字节
          end else begin
          end
        end
        WRITE_DATA_ACTION:begin
          if(wb_ack_i) begin
            wb_cyc_o <= 1'b0;
            wb_stb_o <= 1'b0;
            count_reg <= count_reg + 1;
            addr_reg <= addr_reg + 4;
          end else begin
          end
        end
        WRITE_DATA_DONE:begin
          if(count_reg == 10) begin
            wb_cyc_o <= 1'b0;
            wb_stb_o <= 1'b0;
          end else begin
          end
        end
      endcase
    end
  end
endmodule
