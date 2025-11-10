module sram_controller #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32,

    parameter SRAM_ADDR_WIDTH = 20,
    parameter SRAM_DATA_WIDTH = 32,

    localparam SRAM_BYTES = SRAM_DATA_WIDTH / 8,
    localparam SRAM_BYTE_WIDTH = $clog2(SRAM_BYTES)
) (
    // clk and reset
    input wire clk_i,
    input wire rst_i,

    // wishbone slave interface
    input wire wb_cyc_i,
    input wire wb_stb_i,
    output reg wb_ack_o,
    input wire [ADDR_WIDTH-1:0] wb_adr_i,
    input wire [DATA_WIDTH-1:0] wb_dat_i,
    output reg [DATA_WIDTH-1:0] wb_dat_o,
    input wire [DATA_WIDTH/8-1:0] wb_sel_i,
    input wire wb_we_i,

    // sram interface
    output reg [SRAM_ADDR_WIDTH-1:0] sram_addr,
    inout wire [SRAM_DATA_WIDTH-1:0] sram_data,
    output reg sram_ce_n,
    output reg sram_oe_n,
    output reg sram_we_n,
    output reg [SRAM_BYTES-1:0] sram_be_n
);

  logic [SRAM_DATA_WIDTH-1:0] sram_data_out; // sram 写数据
  logic [SRAM_DATA_WIDTH-1:0] sram_data_in; // sram 读数据
  logic sram_data_t;

  logic sram_ce_n_reg, sram_oe_n_reg, sram_we_n_reg;

  // 状态定义
  typedef enum logic [2:0] {
    IDLE,
    READ,
    READ2,
    WRITE,
    WRITE2,
    WRITE3,
    DONE
  } state_t;

  state_t state, next_state;

  // sram data 三态控制
  assign sram_data = sram_data_t ? {SRAM_DATA_WIDTH{1'bz}} : sram_data_out;
  assign sram_data_in = sram_data;

  // 控制sram信号
  always_comb begin
    sram_ce_n = sram_ce_n_reg;
    sram_oe_n = sram_oe_n_reg;
    sram_we_n = sram_we_n_reg;
  end

  // 现态逻辑
  always_ff @(posedge clk_i) begin
    if(rst_i) begin
      state <= IDLE;
    end else begin
      state <= next_state;
    end
  end

  // 状态转移逻辑
  always_comb begin
    next_state = state;
    case(state)
      IDLE: begin
        if(wb_cyc_i && wb_stb_i) begin
          if(wb_we_i) next_state = WRITE;
          else next_state = READ;
        end else begin
          next_state = IDLE;
        end
      end
      READ: begin
        next_state = READ2;
      end
      READ2: begin
        next_state = DONE;
      end
      WRITE: begin
        next_state = WRITE2;
      end
      WRITE2: begin
        next_state = WRITE3;
      end
      WRITE3: begin
        next_state = DONE;
      end
      DONE: begin
        next_state = IDLE;
      end
      default: begin
        next_state = IDLE;
      end
    endcase
  end

  // 输出逻辑
  always_ff @(posedge clk_i) begin
    if(rst_i) begin
      sram_ce_n_reg <= 1'b1;
      sram_oe_n_reg <= 1'b1;
      sram_we_n_reg <= 1'b1;
      sram_data_t <= 1'b1; // 高阻态
      wb_ack_o <= 1'b0;
    end else begin
      case(state)
        IDLE: begin
          if(next_state == READ) begin
            // 计算地址的时候应该先右移两位再取低20位
            sram_addr <= wb_adr_i[SRAM_ADDR_WIDTH+SRAM_BYTE_WIDTH-1:SRAM_BYTE_WIDTH]; // 除以4
            sram_data_t <= 1'b1; // 高阻态
            sram_ce_n_reg <= 1'b0;
            sram_oe_n_reg <= 1'b0;
            sram_we_n_reg <= 1'b1;
            sram_be_n <= ~wb_sel_i; // 使能对应的字节
          end else if(next_state == WRITE) begin
            sram_addr <= wb_adr_i[SRAM_ADDR_WIDTH+SRAM_BYTE_WIDTH-1:SRAM_BYTE_WIDTH]; // 除以4
            sram_data_out <= wb_dat_i; // 准备写入数据
            sram_data_t <= 1'b0; // 输出数据
            sram_ce_n_reg <= 1'b0;
            sram_oe_n_reg <= 1'b1;
            sram_we_n_reg <= 1'b1;
            sram_be_n <= ~wb_sel_i; // 使能对应的字节
          end else begin
          end
        end
        READ: begin
        end
        READ2: begin
          if (next_state == DONE) begin
            wb_dat_o <= sram_data_in; // 读取数据
            sram_ce_n_reg <= 1'b1;
            sram_oe_n_reg <= 1'b1;
            sram_we_n_reg <= 1'b1;
            wb_ack_o <= 1'b1; // 读操作完成，响应
          end else begin
          end
        end
        WRITE: begin
          sram_we_n_reg <= 1'b0; // 准备写操作
        end
        WRITE2: begin
          sram_we_n_reg <= 1'b1; 
        end
        WRITE3: begin
          if (next_state == DONE) begin
            sram_ce_n_reg <= 1'b1;
            sram_data_t <= 1'b1; // 高阻态
            sram_oe_n_reg <= 1'b1;
            sram_we_n_reg <= 1'b1;
            wb_ack_o <= 1'b1; // 写操作完成，响应
          end else begin
          end
        end
        DONE: begin
          wb_ack_o <= 1'b0; // 清除响应信号
        end
        default: begin
          sram_ce_n_reg <= 1'b1;
          sram_oe_n_reg <= 1'b1;
          sram_we_n_reg <= 1'b1;
        end
      endcase
    end
  end

endmodule
