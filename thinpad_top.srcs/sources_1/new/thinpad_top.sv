`default_nettype none
`include "./lab5/include/bitwidth_def.svh"
`include "./lab5/include/csr_index.svh"
`include "./lab5/include/vm_def.svh"
module thinpad_top (
    input wire clk_50M,     // 50MHz 时钟输入
    input wire clk_11M0592, // 11.0592MHz 时钟输入（备用，可不用）

    input wire push_btn,  // BTN5 按钮开关，带消抖电路，按下时为 1
    input wire reset_btn, // BTN6 复位按钮，带消抖电路，按下时为 1

    input  wire [ 3:0] touch_btn,  // BTN1~BTN4，按钮开关，按下时为 1
    input  wire [31:0] dip_sw,     // 32 位拨码开关，拨到“ON”时为 1
    output wire [15:0] leds,       // 16 位 LED，输出时 1 点亮
    output wire [ 7:0] dpy0,       // 数码管低位信号，包括小数点，输出 1 点亮
    output wire [ 7:0] dpy1,       // 数码管高位信号，包括小数点，输出 1 点亮

    // CPLD 串口控制器信号
    output wire uart_rdn,        // 读串口信号，低有效
    output wire uart_wrn,        // 写串口信号，低有效
    input  wire uart_dataready,  // 串口数据准备好
    input  wire uart_tbre,       // 发送数据标志
    input  wire uart_tsre,       // 数据发送完毕标志

    // BaseRAM 信号
    inout wire [31:0] base_ram_data,  // BaseRAM 数据，低 8 位与 CPLD 串口控制器共享
    output wire [19:0] base_ram_addr,  // BaseRAM 地址
    output wire [3:0] base_ram_be_n,  // BaseRAM 字节使能，低有效。如果不使用字节使能，请保持为 0
    output wire base_ram_ce_n,  // BaseRAM 片选，低有效
    output wire base_ram_oe_n,  // BaseRAM 读使能，低有效
    output wire base_ram_we_n,  // BaseRAM 写使能，低有效

    // ExtRAM 信号
    inout wire [31:0] ext_ram_data,  // ExtRAM 数据
    output wire [19:0] ext_ram_addr,  // ExtRAM 地址
    output wire [3:0] ext_ram_be_n,  // ExtRAM 字节使能，低有效。如果不使用字节使能，请保持为 0
    output wire ext_ram_ce_n,  // ExtRAM 片选，低有效
    output wire ext_ram_oe_n,  // ExtRAM 读使能，低有效
    output wire ext_ram_we_n,  // ExtRAM 写使能，低有效

    // 直连串口信号
    output wire txd,  // 直连串口发送端
    input  wire rxd,  // 直连串口接收端

    // Flash 存储器信号，参考 JS28F640 芯片手册
    output wire [22:0] flash_a,  // Flash 地址，a0 仅在 8bit 模式有效，16bit 模式无意义
    inout wire [15:0] flash_d,  // Flash 数据
    output wire flash_rp_n,  // Flash 复位信号，低有效
    output wire flash_vpen,  // Flash 写保护信号，低电平时不能擦除、烧写
    output wire flash_ce_n,  // Flash 片选信号，低有效
    output wire flash_oe_n,  // Flash 读使能信号，低有效
    output wire flash_we_n,  // Flash 写使能信号，低有效
    output wire flash_byte_n, // Flash 8bit 模式选择，低有效。在使用 flash 的 16 位模式时请设为 1

    // USB 控制器信号，参考 SL811 芯片手册
    output wire sl811_a0,
    // inout  wire [7:0] sl811_d,     // USB 数据线与网络控制器的 dm9k_sd[7:0] 共享
    output wire sl811_wr_n,
    output wire sl811_rd_n,
    output wire sl811_cs_n,
    output wire sl811_rst_n,
    output wire sl811_dack_n,
    input  wire sl811_intrq,
    input  wire sl811_drq_n,

    // 网络控制器信号，参考 DM9000A 芯片手册
    output wire dm9k_cmd,
    inout wire [15:0] dm9k_sd,
    output wire dm9k_iow_n,
    output wire dm9k_ior_n,
    output wire dm9k_cs_n,
    output wire dm9k_pwrst_n,
    input wire dm9k_int,

    // 图像输出信号
    output wire [2:0] video_red,    // 红色像素，3 位
    output wire [2:0] video_green,  // 绿色像素，3 位
    output wire [1:0] video_blue,   // 蓝色像素，2 位
    output wire       video_hsync,  // 行同步（水平同步）信号
    output wire       video_vsync,  // 场同步（垂直同步）信号
    output wire       video_clk,    // 像素时钟输出
    output wire       video_de      // 行数据有效信号，用于区分消隐区
);

  /* =========== Demo code begin =========== */

  // PLL 分频示例
  logic locked, clk_10M, clk_20M;
  pll_example clock_gen (
      // Clock in ports
      .clk_in1(clk_50M),  // 外部时钟输入
      // Clock out ports
      .clk_out1(clk_10M),  // 时钟输出 1，频率在 IP 配置界面中设置
      .clk_out2(clk_20M),  // 时钟输出 2，频率在 IP 配置界面中设置
      // Status and control signals
      .reset(reset_btn),  // PLL 复位输入
      .locked(locked)  // PLL 锁定指示输出，"1"表示时钟稳定，
                       // 后级电路复位信号应当由它生成（见下）
  );

  logic reset_of_clk10M;
  // 异步复位，同步释放，将 locked 信号转为后级电路的复位 reset_of_clk10M
  always_ff @(posedge clk_10M or negedge locked) begin
    if (~locked) reset_of_clk10M <= 1'b1;
    else reset_of_clk10M <= 1'b0;
  end

  // 不使用 CPLD 串口，禁用防止总线冲突
  assign uart_rdn = 1'b1;
  assign uart_wrn = 1'b1;
  /* =========== Demo code end =========== */

  logic sys_clk;
  logic sys_rst;
  assign sys_clk = clk_10M;
  assign sys_rst = reset_of_clk10M;

  // stall and bubble signals
  logic stall_pc;
  logic stall_im;
  logic stall_if_id;
  logic stall_id_exe;
  logic stall_exe_mem;
  logic bubble_if_id;
  logic bubble_id_exe;
  logic bubble_exe_mem;
  logic bubble_mem_wb;

  logic [1:0] current_priv;
  // exception
  logic [11:0] MEM_csr_addr;
  logic [1:0] MEM_priv;
  logic MEM_exception_occur;
  logic MEM_EXE_exception_occur;
  logic [`XLEN-1:0] MEM_EXE_exception_addr;
  logic [`XLEN-1:0] MEM_EXE_exception_code;
  logic[`XLEN-1:0] MEM_exception_code;
  logic[`XLEN-1:0] MEM_exception_addr;
  logic[`XLEN-1:0] mtvec;
  logic[`XLEN-1:0] mie;
  logic[`XLEN-1:0] mstatus;
  logic[`XLEN-1:0] mip;
  logic[`XLEN-1:0] mscratch;
  logic[`XLEN-1:0] mcause;
  logic[`XLEN-1:0] mepc;
  logic[`XLEN-1:0] mtval;
  logic[`XLEN-1:0] MEM_satp;
  logic[`XLEN-1:0] IF_satp;
  
  logic interrupt_enabled;
  logic ID_interrupt_enable;
  logic EXE_interrupt_enable;
  logic MEM_interrupt_enable;

  logic MMR_interrupt_occur;

  logic[`ADDR_WIDTH-1:0] exception_handler_pc;
  logic mret_signal;
  assign interrupt_enabled = mstatus[`MSTATUS_MIE];
  // assign current_priv = `PRIV_M; //DEBUG: always run in M mode
  // IF stage signals

  logic [`ADDR_WIDTH-1:0] IF_pc;
  logic [`DATA_WIDTH-1:0] IF_inst;
  logic IF_im_ack;
  logic [`ADDR_WIDTH-1:0] IF_pc_from_mux;
  logic [`ADDR_WIDTH-1:0] pc_from_ID_branch;
  logic need_branch;
  // IF_IM
  logic [`ADDR_WIDTH-1:0] IF_wbm_im_addr;
  logic [`DATA_WIDTH-1:0] IF_wbm_im_wdata;
  logic [`DATA_WIDTH-1:0] IF_wbm_im_rdata;
  logic IF_wbm_im_we;
  logic IF_wbm_im_cyc;
  logic IF_wbm_im_stb;
  logic IF_wbm_im_ack;
  logic [`SEL_WIDTH-1:0] IF_wbm_im_sel;
  // EXCEPTION
  logic IF_exception_occur;
  logic[1:0] IF_priv;
  logic[`XLEN-1:0] IF_exception_code;
  logic[`ADDR_WIDTH-1:0] IF_exception_addr; // used for mtval
  // IF_MMU signals
  logic [`ADDR_WIDTH-1:0] IF_mmu_addr;
  logic [`DATA_WIDTH-1:0] IF_mmu_wdata;
  logic [`DATA_WIDTH-1:0] IF_mmu_rdata;
  logic IF_mmu_we;
  logic IF_mmu_cyc;
  logic IF_mmu_stb;
  logic IF_mmu_ack;
  logic [`SEL_WIDTH-1:0] IF_mmu_sel;
  logic IF_mmu_page_fault;
  logic [`ADDR_WIDTH-1:0] IF_mmu_physical_addr;
  logic [`DATA_WIDTH-1:0] IF_mmu_wbm_rdata;
  logic IF_mmu_wbm_ack;

  IF_MUX_PC mod_IF_MUX_PC (
      .pc_i(IF_pc),
      .pc_from_branch_i(pc_from_ID_branch),
      .need_branch_i(need_branch),
      .pc_from_mux_o(IF_pc_from_mux),
      .mem_mret_signal_i(mret_signal),
      .mepc_i(mepc),
      .mem_exception_occur_i(MEM_exception_occur),
      .mem_exception_handler_pc_i(exception_handler_pc)
  );

  IF_PC mod_IF_PC (
      .clk_i(sys_clk),
      .rst_i(sys_rst),
      .stall_pc_i(stall_pc),

      .pc_from_mux_i(IF_pc_from_mux),
      .pc_o(IF_pc)
  );

  IF_IM mod_IF_IM (
      .clk_i(sys_clk),
      .rst_i(sys_rst),

      // from IF_PC
      .fetch_addr_i(IF_pc),

      // interact with arbiter to get instruction
      .wbm_addr_im_o(IF_wbm_im_addr),
      .wbm_wdata_im_o(IF_wbm_im_wdata), // not used
      .wbm_we_im_o(IF_wbm_im_we),
      .wbm_sel_im_o(IF_wbm_im_sel),
      .wbm_cyc_im_o(IF_wbm_im_cyc),
      .wbm_stb_im_o(IF_wbm_im_stb),
      .wbm_rdata_im_i(IF_mmu_rdata),
      .wbm_ack_im_i(IF_mmu_ack),

      // result
      .fetch_data_o(IF_inst),
      .fetch_ack_o(IF_im_ack),

      // conflict control signal
      .stall_im_i(stall_im),

      //excetion detection
      .cur_priv_i(current_priv),
      .IF_priv_o(IF_priv),
      .IF_exception_occur_o(IF_exception_occur),
      .IF_exception_code_o(IF_exception_code),
      .interrupt_enable_i(interrupt_enabled),
      .IF_exception_addr_o(IF_exception_addr), // for mtval

      .IF_mmu_page_fault_i(IF_mmu_page_fault)
  );

  // IM_TLB signals
  logic IF_tlb_hit;
  logic [`PPN_WIDTH-1:0] IF_tlb_ppn_check;
  logic [`PPN_WIDTH-1:0] IF_tlb_ppn_update;
  logic IF_tlb_need_update;
  logic [`VPN_WIDTH-1:0] IF_tlb_vpn_check;
  logic sfence; // from ID_DECODER, for IM_TLB and DM_TLB


  MMU mod_IF_MMU (
      .clk_i(sys_clk),
      .rst_i(sys_rst),
      // from IF_IM
      .mem_addr_i(IF_wbm_im_addr),
      .mem_wdata_i(IF_wbm_im_wdata),
      .mem_we_i(IF_wbm_im_we),
      .mem_cyc_i(IF_wbm_im_cyc),
      .mem_stb_i(IF_wbm_im_stb),
      .mem_sel_i(IF_wbm_im_sel),
      .is_request_from_mem_i(1), // currently not used
      .is_if_i(1), // this instance is for instruction fetches
      // to arbiter
      .mmu_addr_o(IF_mmu_addr),
      .mmu_wdata_o(IF_mmu_wdata),
      .mmu_we_o(IF_mmu_we),
      .mmu_cyc_o(IF_mmu_cyc),
      .mmu_stb_o(IF_mmu_stb),
      .mmu_sel_o(IF_mmu_sel),
      // from arbiter
      .wbm_mmu_rdata_i(IF_mmu_wbm_rdata),
      .wbm_mmu_ack_i(IF_mmu_wbm_ack),
      // to IF_IM
      .mmu_rdata_o(IF_mmu_rdata),
      .mmu_ack_o(IF_mmu_ack),
      .mmu_page_fault_o(IF_mmu_page_fault),
      .physical_addr_o(IF_mmu_physical_addr),

      .curr_privilege_mode_i(IF_priv),
      .satp_i(IF_satp),

      // TLB interface
      .vpn_check_o(IF_tlb_vpn_check),
      .ppn_new_o(IF_tlb_ppn_update),
      .need_tlb_update_o(IF_tlb_need_update),
      .ppn_i(IF_tlb_ppn_check),
      .tlb_hit_i(IF_tlb_hit)
  );

  TLB mod_IM_TLB (
      .clk_i(sys_clk),
      .rst_i(sys_rst),

      // from MMU
      .vpn_check_i(IF_tlb_vpn_check),
      .need_update_i(IF_tlb_need_update),
      .ppn_new_i(IF_tlb_ppn_update),

      // to MMU
      .tlb_hit_o(IF_tlb_hit),
      .ppn_o(IF_tlb_ppn_check),

      // from ID_DECODER for SFENCE.VMA
      .sfence_i(sfence)
  );

    // IF_ID signals
    logic [`DATA_WIDTH-1:0] ID_instr;
    logic [`ADDR_WIDTH-1:0] ID_pc;
      // Exception
    logic ID_exception_occur;
    logic ID_IF_exception_occur;
    logic[`XLEN-1:0] ID_IF_exception_code;
    logic [`XLEN-1:0] ID_IF_exception_addr;
    logic[1:0] ID_priv;
    logic[`XLEN-1:0] ID_exception_code;
    logic [`XLEN-1:0] ID_exception_addr;

    logic ID_decode_exception_occur;
    logic[`XLEN-1:0] ID_decode_exception_code;
    logic[`XLEN-1:0] ID_decode_exception_addr;
  
  IF_ID_REG mod_IF_ID_REG (
        .clk_i(sys_clk),
        .rst_i(sys_rst),

        .IF_instr_i(IF_inst),
        .IF_pc_i(IF_pc),

        .ID_instr_o(ID_instr),
        .ID_pc_o(ID_pc),

        .stall_if_id_i(stall_if_id),
        .bubble_if_id_i(bubble_if_id),
        .IF_exception_occur_i(IF_exception_occur),
        .IF_priv_i(IF_priv),
        .IF_exception_code_i(IF_exception_code),
        .IF_exception_addr_i(IF_exception_addr),
        .ID_IF_exception_occur_o(ID_IF_exception_occur),
        .ID_priv_o(ID_priv),
        .ID_IF_exception_code_o(ID_IF_exception_code),
        .ID_IF_exception_addr_o(ID_IF_exception_addr),
        .IF_interrupt_enable_i(interrupt_enabled),
        .ID_interrupt_enable_o(ID_interrupt_enable),

        .mie_i(mie),
        .mip_i(mip),
        .IF_timer_interrupt_occur_i(MMR_interrupt_occur)
  );

  // ID stage signals
  // for ID_DECODER
  logic [`REG_WIDTH-1:0] ID_rf_raddr_a;
  logic [`REG_WIDTH-1:0] ID_rf_raddr_b;
  logic ID_use_rs1;
  logic ID_use_rs2;
  logic [`INSTR_TYPE_WIDTH-1:0] ID_instr_type;
  logic [`DATA_WIDTH-1:0] ID_imm;
  logic [`ALU_OP_WIDTH-1:0] ID_alu_op;
  logic ID_mem_ren;
  logic ID_mem_wen;
  logic ID_mem_signext;
  logic [2:0] ID_mem_width;
  logic [2:0] ID_mem_mux;
  logic ID_rf_wen;
  logic [`REG_WIDTH-1:0] ID_rf_waddr;
  logic [`DATA_WIDTH-1:0] ID_rf_wdata;

  // for ID_RF
  logic [`DATA_WIDTH-1:0] ID_rf_rdata_a;
  logic [`DATA_WIDTH-1:0] ID_rf_rdata_b;

  // for ID_MUX_OP_A/B
  logic [`DATA_WIDTH-1:0] ID_alu_op_a;
  logic [`DATA_WIDTH-1:0] ID_alu_op_b;

  // from WB stage
  logic [`REG_WIDTH-1:0] WB_rf_waddr;
  logic [`DATA_WIDTH-1:0] WB_rf_wdata;
  logic WB_rf_wen;

  logic [11:0] ID_csr_addr;


  ID_DECODER mod_ID_DECODER (
      .instr_i(ID_instr),
      .ID_pc_i(ID_pc),

      .rf_addr_a_o(ID_rf_raddr_a),
      .rf_addr_b_o(ID_rf_raddr_b),

      .use_rs1_o(ID_use_rs1),
      .use_rs2_o(ID_use_rs2),

      .instr_type_o(ID_instr_type),

      .imm_o(ID_imm),

      .alu_op_o(ID_alu_op),

      .ID_mem_ren_o(ID_mem_ren),
      .ID_mem_wen_o(ID_mem_wen),
      .ID_mem_signext_o(ID_mem_signext),
      .ID_mem_width_o(ID_mem_width),
      .ID_mem_mux_o(ID_mem_mux),

      .ID_rf_wen_o(ID_rf_wen),
      .ID_rf_waddr_o(ID_rf_waddr),

      .ID_csr_addr_o(ID_csr_addr),
      // exception handle
      .ID_priv(ID_priv),
      .ID_IF_exception_occur_i(ID_IF_exception_occur),
      .ID_IF_exception_code_i(ID_IF_exception_code),
      .ID_IF_exception_addr_i(ID_IF_exception_addr),
      .ID_exception_occur_o(ID_decode_exception_occur),
      .ID_exception_code_o(ID_decode_exception_code),
      .ID_exception_addr_o(ID_decode_exception_addr),
      .interrupt_enable_i(ID_interrupt_enable),

      .sfence_o(sfence)
  );

  ID_RF mod_ID_RF (
      .clk_i(sys_clk),
      .rst_i(sys_rst),

      .rf_wdata_i(WB_rf_wdata),
      .rf_waddr_i(WB_rf_waddr),
      .rf_wen_i(WB_rf_wen),

      .rf_raddr_a_i(ID_rf_raddr_a),
      .rf_raddr_b_i(ID_rf_raddr_b),
      .rf_rdata_a_o(ID_rf_rdata_a),
      .rf_rdata_b_o(ID_rf_rdata_b),

      // data bypassing inputs (from EXE, MEM stages)
      .EXE_rf_waddr_i(EXE_rf_waddr),
      .EXE_alu_result_i(EXE_alu_result),
      .EXE_rf_wen_i(EXE_rf_wen),
      .MEM_rf_waddr_i(MEM_rf_waddr),
      .MEM_rf_wdata_i(MEM_rf_wdata),
      .MEM_rf_wen_i(MEM_rf_wen)
  );

  ID_BRANCH_PC mod_ID_BRANCH_PC (
      .pc_i(ID_pc),
      .instr_type_i(ID_instr_type),
      .imm_i(ID_imm),
      .rf_data_a_i(ID_rf_rdata_a),
      .rf_data_b_i(ID_rf_rdata_b),

      .pc_from_branch_o(pc_from_ID_branch),
      .need_branch_o(need_branch),

      .ID_decoder_exception_occur_i(ID_decode_exception_occur),
      .ID_decoder_exception_code_i(ID_decode_exception_code),
      .ID_decoder_exception_addr_i(ID_decode_exception_addr),
      .ID_priv(ID_priv),
      .interrupt_enable_i(ID_interrupt_enable),
      .ID_branch_exception_occur_o(ID_exception_occur),
      .ID_branch_exception_code_o(ID_exception_code),
      .ID_branch_exception_addr_o(ID_exception_addr)
  );

  ID_MUX_OP_A mod_ID_MUX_OP_A (
      .pc_i(ID_pc),
      .use_rs1_i(ID_use_rs1),
      .rf_data_a_i(ID_rf_rdata_a),

      .alu_op_a_o(ID_alu_op_a)
  );

  ID_MUX_OP_B mod_ID_MUX_OP_B (
      .use_rs2_i(ID_use_rs2),
      .imm_i(ID_imm),
      .rf_data_b_i(ID_rf_rdata_b),

      .alu_op_b_o(ID_alu_op_b)
  );

  // ID_EXE_REG signals
  // to EXE stage
  logic [`DATA_WIDTH-1:0] EXE_alu_op_a;
  logic [`DATA_WIDTH-1:0] EXE_alu_op_b;
  logic [`ALU_OP_WIDTH-1:0] EXE_alu_op;
  logic [`INSTR_TYPE_WIDTH-1:0]  EXE_instr_type; //debug
  logic [`DATA_WIDTH-1:0] EXE_instr; //debug
  logic [`ADDR_WIDTH-1:0] EXE_pc;
  // to MEM stage
  logic EXE_mem_wen;
  logic EXE_mem_ren;
  logic EXE_mem_signext;
  logic [`DATA_WIDTH-1:0] EXE_mem_wdata;
  logic [2:0] EXE_mem_width;
  logic [2:0] EXE_mem_mux;
  // to WB stage
  logic EXE_rf_wen;
  logic [`REG_WIDTH-1:0] EXE_rf_waddr;

    // priv
  logic [11:0] EXE_csr_addr;
  logic [1:0] EXE_priv;
  logic EXE_exception_occur;
  logic [`XLEN-1:0] EXE_exception_code;
  logic [`XLEN-1:0] EXE_exception_addr;

  ID_EXE_REG mod_ID_EXE_REG (
      .clk_i(sys_clk),
      .rst_i(sys_rst),

      .alu_op_a_i(ID_alu_op_a),
      .alu_op_b_i(ID_alu_op_b),
      .alu_op_i(ID_alu_op),
      .ID_instr_type_i(ID_instr_type), //debug
      .ID_instr_i(ID_instr), //debug

      .ID_mem_wen_i(ID_mem_wen),
      .ID_mem_ren_i(ID_mem_ren),
      .ID_mem_signext_i(ID_mem_signext),
      .ID_mem_wdata_i(ID_rf_rdata_b), // rs2
      .ID_mem_width_i(ID_mem_width),
      .ID_mem_mux_i(ID_mem_mux),

      .ID_rf_wen_i(ID_rf_wen),
      .ID_rf_waddr_i(ID_rf_waddr),

      .ID_pc_i(ID_pc),

      .ID_csr_addr_i(ID_csr_addr),

      .alu_op_a_o(EXE_alu_op_a),
      .alu_op_b_o(EXE_alu_op_b),
      .alu_op_o(EXE_alu_op),
      .EXE_instr_type_o(EXE_instr_type), //debug
        .EXE_instr_o(EXE_instr), //debug

      .EXE_mem_wen_o(EXE_mem_wen),
      .EXE_mem_ren_o(EXE_mem_ren),
      .EXE_mem_signext_o(EXE_mem_signext),
      .EXE_mem_wdata_o(EXE_mem_wdata),
      .EXE_mem_width_o(EXE_mem_width),
      .EXE_mem_mux_o(EXE_mem_mux),

      .EXE_rf_wen_o(EXE_rf_wen),
      .EXE_rf_waddr_o(EXE_rf_waddr),

      .EXE_pc_o(EXE_pc),

      .stall_id_exe_i(stall_id_exe),
      .bubble_id_exe_i(bubble_id_exe),
      .EXE_csr_addr_o(EXE_csr_addr),

      .ID_priv_i(ID_priv),
      .ID_exception_occur_i(ID_exception_occur),
      .ID_exception_code_i(ID_exception_code),
      .ID_exception_addr_i(ID_exception_addr),

      .EXE_priv_o(EXE_priv),
      .EXE_exception_occur_o(EXE_exception_occur),
      .EXE_exception_code_o(EXE_exception_code),
      .EXE_exception_addr_o(EXE_exception_addr),

      .ID_interrupt_enable_i(ID_interrupt_enable),
      .EXE_interrupt_enable_o(EXE_interrupt_enable)
  );

  // EXE stage signals
  logic [`DATA_WIDTH-1:0] EXE_alu_result;

  EXE_ALU mod_EXE_ALU (
      .alu_op_a_i(EXE_alu_op_a),
      .alu_op_b_i(EXE_alu_op_b),
      .alu_op_i(EXE_alu_op),

      .alu_result_o(EXE_alu_result)
  );

  // EXE_MEM_REG signals
  // to MEM stage
    // priv
  logic [`ADDR_WIDTH-1:0] MEM_pc;
  logic [`DATA_WIDTH-1:0] MEM_alu_result; // used for MEM_DM query address
  logic MEM_mem_wen;
  logic MEM_mem_ren;
  logic MEM_mem_signext;
  logic [`DATA_WIDTH-1:0] MEM_mem_wdata;
  logic [2:0] MEM_mem_width;
  logic [2:0] MEM_mem_mux;
  logic [`INSTR_TYPE_WIDTH-1:0]  MEM_instr_type; //debug
  logic [`DATA_WIDTH-1:0] MEM_instr; //debug
  // to WB stage
  logic MEM_rf_wen;
  logic [`REG_WIDTH-1:0] MEM_rf_waddr;
  
  // DEBUG
  // assign MEM_exception_code = 32'b0;

  
  EXE_MEM_REG mod_EXE_MEM_REG (
      .clk_i(sys_clk),
      .rst_i(sys_rst),

      .alu_result_i(EXE_alu_result),
        .EXE_instr_type_i(EXE_instr_type), //debug
        .EXE_instr_i(EXE_instr), //debug

      .EXE_mem_wen_i(EXE_mem_wen),
      .EXE_mem_ren_i(EXE_mem_ren),
      .EXE_mem_signext_i(EXE_mem_signext),
      .EXE_mem_width_i(EXE_mem_width),
      .EXE_mem_mux_i(EXE_mem_mux),
      .EXE_mem_wdata_i(EXE_mem_wdata),

      .EXE_rf_wen_i(EXE_rf_wen),
      .EXE_rf_waddr_i(EXE_rf_waddr),
      .EXE_pc_i(EXE_pc),

      .alu_result_o(MEM_alu_result),
        .MEM_instr_type_o(MEM_instr_type), //debug
        .MEM_instr_o(MEM_instr), //debug

      .MEM_mem_wen_o(MEM_mem_wen),
      .MEM_mem_ren_o(MEM_mem_ren),
      .MEM_mem_signext_o(MEM_mem_signext),
      .MEM_mem_width_o(MEM_mem_width),
      .MEM_mem_mux_o(MEM_mem_mux),
      .MEM_mem_wdata_o(MEM_mem_wdata),

      .MEM_rf_wen_o(MEM_rf_wen),
      .MEM_rf_waddr_o(MEM_rf_waddr),
      .MEM_pc_o(MEM_pc),

      .bubble_exe_mem_i(bubble_exe_mem),
      .stall_exe_mem_i(stall_exe_mem),

      .EXE_csr_addr_i(EXE_csr_addr),
      .MEM_csr_addr_o(MEM_csr_addr),

      .EXE_priv_i(EXE_priv),
      .EXE_exception_occur_i(EXE_exception_occur),
      .EXE_exception_code_i(EXE_exception_code),
      .EXE_exception_addr_i(EXE_exception_addr),

      .MEM_priv_o(MEM_priv),
      .MEM_EXE_exception_occur_o(MEM_EXE_exception_occur),
      .MEM_EXE_exception_code_o(MEM_EXE_exception_code),
      .MEM_EXE_exception_addr_o(MEM_EXE_exception_addr),

      .EXE_interrupt_enable_i(EXE_interrupt_enable),
      .MEM_interrupt_enable_o(MEM_interrupt_enable)
  );


  IF_SATP mod_IF_SATP (
      // from EXE_MEM_REG
      .MEM_instr_type_i(MEM_instr_type),
      .MEM_csr_addr_i(MEM_csr_addr),
      .MEM_rs1_i(MEM_alu_result),
      // from ID_EXE_REG
      .EXE_instr_type_i(EXE_instr_type),
      .EXE_csr_addr_i(EXE_csr_addr),
      .EXE_rs1_i(EXE_alu_op_a),
      // from ID stage
      .ID_instr_type_i(ID_instr_type),
      .ID_csr_addr_i(ID_csr_addr),
      .ID_rs1_i(ID_alu_op_a),

      .MEM_satp_i(MEM_satp),
      .IF_satp_o(IF_satp)
  );


  // MEM_DM page fault signals
  logic MEM_DM_load_page_fault;
  logic MEM_DM_store_page_fault;

  MEM_EXPT_DETECT mod_MEM_EXCEPTION_DETECTOR(
    .alu_result_i(MEM_alu_result),
    .mem_wen_i(MEM_mem_wen),
    .mem_ren_i(MEM_mem_ren),
    .mem_width_i(MEM_mem_width),
    .MEM_instr_type_i(MEM_instr_type),

    .MEM_priv_i(MEM_priv),
    .MEM_EXE_exception_occur_i(MEM_EXE_exception_occur),
    .MEM_EXE_exception_code_i(MEM_EXE_exception_code),
    .MEM_EXE_exception_addr_i(MEM_EXE_exception_addr),
    // DM page fault inputs
    .DM_load_page_fault_i(MEM_DM_load_page_fault),
    .DM_store_page_fault_i(MEM_DM_store_page_fault),

    .MEM_exception_occur_o(MEM_exception_occur),
    .MEM_exception_code_o(MEM_exception_code),
    .MEM_exception_addr_o(MEM_exception_addr),

    .interrupt_enable_i(MEM_interrupt_enable)
  );
  // MEM stage signals
  logic MEM_DM_ack;
  logic [`DATA_WIDTH-1:0] MEM_DM_rdata;
  // MEM_DM signals
  logic [`DATA_WIDTH-1:0] MEM_wbm_dm_rdata;
  logic [`ADDR_WIDTH-1:0] MEM_wbm_dm_addr;
  logic [`DATA_WIDTH-1:0] MEM_wbm_dm_wdata;
  logic MEM_wbm_dm_we;
  logic [`SEL_WIDTH-1:0] MEM_wbm_dm_sel;
  logic MEM_wbm_dm_cyc;
  logic MEM_wbm_dm_stb;
  logic MEM_wbm_dm_ack;
  // for WB
  logic [`DATA_WIDTH-1:0] MEM_rf_wdata;
  logic [`DATA_WIDTH-1:0] MEM_CSR_rf_wdata;
  // for DM_MMU
  logic [`ADDR_WIDTH-1:0] MEM_mmu_addr;
  logic [`DATA_WIDTH-1:0] MEM_mmu_wdata;
  logic MEM_mmu_we;
  logic MEM_mmu_cyc;
  logic MEM_mmu_stb;
  logic [`SEL_WIDTH-1:0] MEM_mmu_sel;
  logic [`DATA_WIDTH-1:0] MEM_mmu_rdata;
  logic MEM_mmu_ack;
  logic MEM_mmu_page_fault;
  logic [`ADDR_WIDTH-1:0] MEM_mmu_physical_addr;
  logic [`DATA_WIDTH-1:0] MEM_mmu_wbm_rdata;
  logic MEM_mmu_wbm_ack;

  MEM_DM mod_MEM_DM (
      .clk_i(sys_clk),
      .rst_i(sys_rst),

      .alu_result_i(MEM_alu_result),

      .mem_wen_i(MEM_mem_wen),
      .mem_ren_i(MEM_mem_ren),
      .mem_signext_i(MEM_mem_signext),
      .mem_width_i(MEM_mem_width),
      .mem_wdata_i(MEM_mem_wdata),

      .wbm_data_dm_i(MEM_mmu_rdata),
      .wbm_addr_dm_o(MEM_wbm_dm_addr),
      .wbm_data_dm_o(MEM_wbm_dm_wdata),
      .wbm_we_dm_o(MEM_wbm_dm_we),
      .wbm_sel_dm_o(MEM_wbm_dm_sel),
      .wbm_cyc_dm_o(MEM_wbm_dm_cyc),
      .wbm_stb_dm_o(MEM_wbm_dm_stb),
      .wbm_ack_dm_i(MEM_mmu_ack),

      .mem_rdata_o(MEM_DM_rdata),
      .mem_ack_o(MEM_DM_ack),

      .exception_occur_i(MEM_exception_occur),
      .IF_im_ack_i(IF_im_ack),

      .DM_mmu_page_fault_i(MEM_mmu_page_fault),
      .DM_load_page_fault_o(MEM_DM_load_page_fault),
      .DM_store_page_fault_o(MEM_DM_store_page_fault)
  );

  // DM_TLB signals
  logic MEM_tlb_hit;
  logic [`PPN_WIDTH-1:0] MEM_tlb_ppn_check;
  logic [`PPN_WIDTH-1:0] MEM_tlb_ppn_update;
  logic MEM_tlb_need_update;
  logic [`VPN_WIDTH-1:0] MEM_tlb_vpn_check;


  MMU mod_DM_MMU (
    .clk_i(sys_clk),
    .rst_i(sys_rst),
    .mem_addr_i(MEM_wbm_dm_addr),
    .mem_wdata_i(MEM_wbm_dm_wdata),
    .mem_we_i(MEM_wbm_dm_we),
    .mem_cyc_i(MEM_wbm_dm_cyc),
    .mem_stb_i(MEM_wbm_dm_stb),
    .mem_sel_i(MEM_wbm_dm_sel),
    .is_request_from_mem_i(1), // currently not used
    .is_if_i(0), // data-memory requests (loads/stores)
    .mmu_addr_o(MEM_mmu_addr),
    .mmu_wdata_o(MEM_mmu_wdata),
    .mmu_we_o(MEM_mmu_we),
    .mmu_cyc_o(MEM_mmu_cyc),
    .mmu_stb_o(MEM_mmu_stb),
    .mmu_sel_o(MEM_mmu_sel),
    .wbm_mmu_rdata_i(MEM_mmu_wbm_rdata),
    .wbm_mmu_ack_i(MEM_mmu_wbm_ack),
    .mmu_rdata_o(MEM_mmu_rdata),
    .mmu_ack_o(MEM_mmu_ack),
    .mmu_page_fault_o(MEM_mmu_page_fault),
    .physical_addr_o(MEM_mmu_physical_addr),
    .curr_privilege_mode_i(MEM_priv),
    .satp_i(MEM_satp),

    // TLB interface
    .vpn_check_o(MEM_tlb_vpn_check),
    .ppn_new_o(MEM_tlb_ppn_update),
    .need_tlb_update_o(MEM_tlb_need_update),
    .ppn_i(MEM_tlb_ppn_check),
    .tlb_hit_i(MEM_tlb_hit)
  );

  TLB mod_DM_TLB (
    .clk_i(sys_clk),
    .rst_i(sys_rst),

    // from MMU
    .vpn_check_i(MEM_tlb_vpn_check),
    .need_update_i(MEM_tlb_need_update),
    .ppn_new_i(MEM_tlb_ppn_update),
    // to MMU
    .tlb_hit_o(MEM_tlb_hit),
    .ppn_o(MEM_tlb_ppn_check),
    // from ID_DECODER for SFENCE.VMA
    .sfence_i(sfence)
  );

    //VER2:CSR_INSTR
  MEM_CSR CSR_HANDLER(
    .clk(sys_clk),
    .rst(sys_rst),
    .MEM_instr_type_i(MEM_instr_type),
    .MEM_instr_i(MEM_instr),
    .MEM_alu_result_i(MEM_alu_result),
    .MEM_csr_addr_i(MEM_csr_addr),

    .MEM_priv_o(current_priv),
    .MEM_rf_wdata_o(MEM_CSR_rf_wdata),

    .exception_handle_i(MEM_exception_occur),
    .exception_code_i(MEM_exception_code),
    .exception_addr_i(MEM_exception_addr),
    .exception_pc_i(MEM_pc),

    .CSR_mtvec_o(mtvec),
    .CSR_mscratch_o(mscratch),
    .CSR_mepc_o(mepc),
    .CSR_mcause_o(mcause),
    .CSR_mstatus_o(mstatus),
    .CSR_mip_o(mip),
    .CSR_mie_o(mie),
    .CSR_satp_o(MEM_satp), // virtual memory support

    .exception_handler_pc_o(exception_handler_pc),

    .mret_signal_o(mret_signal),

    .MMR_timer_interrupt_occur_i(MMR_interrupt_occur)
  );
  MEM_MUX_WB mod_MEM_MUX_WB (
      .pc_i(MEM_pc),
      .mem_rdata_i(MEM_DM_rdata),
      .alu_result_i(MEM_CSR_rf_wdata),
      .mem_mux_i(MEM_mem_mux),

      .rf_wdata_o(MEM_rf_wdata)
  );
  // MEM_WB_REG signals
  logic [`DATA_WIDTH-1:0] WB_pc;
  logic [`INSTR_TYPE_WIDTH-1:0]  WB_instr_type; //debug
  logic [`DATA_WIDTH-1:0] WB_instr; //debug
  MEM_WB_REG mod_MEM_WB_REG (
      .clk_i(sys_clk),
      .rst_i(sys_rst),

      .MEM_rf_waddr_i(MEM_rf_waddr),
      .MEM_rf_wdata_i(MEM_rf_wdata),
      .MEM_rf_wen_i(MEM_rf_wen),
      .MEM_pc_i(MEM_pc),
        .MEM_instr_type_i(MEM_instr_type), //debug
        .MEM_instr_i(MEM_instr), //debug

      .WB_rf_waddr_o(WB_rf_waddr),
      .WB_rf_wdata_o(WB_rf_wdata),
      .WB_rf_wen_o(WB_rf_wen),
      .WB_pc_o(WB_pc),
        .WB_instr_type_o(WB_instr_type), //debug
        .WB_instr_o(WB_instr), //debug

      .bubble_mem_wb_i(bubble_mem_wb)
  );

  PIPELINE_CTRL mod_PIPELINE_CTRL (
      // to generate stall and bubble signals
      .stall_pc_o(stall_pc),
      .stall_im_o(stall_im),
      .stall_if_id_o(stall_if_id),
      .stall_id_exe_o(stall_id_exe),
      .stall_exe_mem_o(stall_exe_mem),

      .bubble_if_id_o(bubble_if_id),
      .bubble_id_exe_o(bubble_id_exe),
      .bubble_exe_mem_o(bubble_exe_mem),
      .bubble_mem_wb_o(bubble_mem_wb),

      .MEM_mem_ren_i(MEM_mem_ren),
      .MEM_mem_wen_i(MEM_mem_wen),
      .MEM_mem_ack_i(MEM_DM_ack),

      .ID_rf_addr_a_i(ID_rf_raddr_a),
      .ID_rf_addr_b_i(ID_rf_raddr_b),
      .ID_use_rs1_i(ID_use_rs1),
      .ID_use_rs2_i(ID_use_rs2),
      .EXE_rf_waddr_i(EXE_rf_waddr),
      .EXE_rf_wen_i(EXE_rf_wen),
      .EXE_mem_ren_i(EXE_mem_ren), // added for load-use hazard
      .MEM_rf_waddr_i(MEM_rf_waddr),
      .MEM_rf_wen_i(MEM_rf_wen),
      .WB_rf_waddr_i(WB_rf_waddr),
      .WB_rf_wen_i(WB_rf_wen),

      .ID_need_branch_i(need_branch),

      .IF_im_ack_i(IF_im_ack),
      .MEM_mret_i(mret_signal),
      .MEM_exception_occur_i(MEM_exception_occur),
      .MEM_EXE_exception_occur_i(MEM_EXE_exception_occur),
      .MEM_dm_ack_i(MEM_DM_ack),
      
      .EXE_instr_type_i(EXE_instr_type)// csr load-use harzard
  );

  // arbiter output signals
  // DM/IM ---> arbiter ---> wb_mux_3 ---> base_ram / ext_ram / uart
  // master ---> slave
  logic [`DATA_WIDTH-1:0] wbs_addr;
  logic [`DATA_WIDTH-1:0] wbs_rdata;
  logic [`DATA_WIDTH-1:0] wbs_wdata;
  logic wbs_we;
  logic [`SEL_WIDTH-1:0] wbs_sel;
  logic wbs_cyc;
  logic wbs_stb;
  logic wbs_ack;
  logic wbs_err;
  logic wbs_rty;

  wb_arbiter_2 mod_wb_arbiter_2 (
      .clk(sys_clk),
      .rst(sys_rst),

      // master 1: MEM_DM
      .wbm0_adr_i(MEM_mmu_addr),
      .wbm0_dat_i(MEM_mmu_wdata),
      .wbm0_dat_o(MEM_mmu_wbm_rdata),
      .wbm0_we_i(MEM_mmu_we),
      .wbm0_sel_i(MEM_mmu_sel),
      .wbm0_cyc_i(MEM_mmu_cyc),
      .wbm0_stb_i(MEM_mmu_stb),
      .wbm0_ack_o(MEM_mmu_wbm_ack),
      .wbm0_err_o(), // not used
      .wbm0_rty_o(), // not used

      // master 2: IF_IM
      .wbm1_adr_i(IF_mmu_addr),
      .wbm1_dat_i(IF_mmu_wdata),
      .wbm1_dat_o(IF_mmu_wbm_rdata),
      .wbm1_we_i(IF_mmu_we),
      .wbm1_sel_i(IF_mmu_sel),
      .wbm1_cyc_i(IF_mmu_cyc),
      .wbm1_stb_i(IF_mmu_stb),
      .wbm1_ack_o(IF_mmu_wbm_ack),
      .wbm1_err_o(), // not used
      .wbm1_rty_o(), // not used

      // slave: wb_mux_3
      .wbs_adr_o(wbs_addr),
      .wbs_dat_o(wbs_wdata),
      .wbs_dat_i(wbs_rdata),
      .wbs_we_o(wbs_we),
      .wbs_sel_o(wbs_sel),
      .wbs_cyc_o(wbs_cyc),
      .wbs_stb_o(wbs_stb),
      .wbs_ack_i(wbs_ack),
      .wbs_err_i(1'b0), // not used
      .wbs_rty_i(1'b0)  // not used
  );

  // wb_mux_3 signals
  logic wbs0_cyc_o;
  logic wbs0_stb_o;
  logic wbs0_ack_i;
  logic [31:0] wbs0_adr_o;
  logic [31:0] wbs0_dat_o;
  logic [31:0] wbs0_dat_i;
  logic [3:0] wbs0_sel_o;
  logic wbs0_we_o;

  logic wbs1_cyc_o;
  logic wbs1_stb_o;
  logic wbs1_ack_i;
  logic [31:0] wbs1_adr_o;
  logic [31:0] wbs1_dat_o;
  logic [31:0] wbs1_dat_i;
  logic [3:0] wbs1_sel_o;
  logic wbs1_we_o;

  logic wbs2_cyc_o;
  logic wbs2_stb_o;
  logic wbs2_ack_i;
  logic [31:0] wbs2_adr_o;
  logic [31:0] wbs2_dat_o;
  logic [31:0] wbs2_dat_i;
  logic [3:0] wbs2_sel_o;
  logic wbs2_we_o;

  logic wbs3_cyc_o;
  logic wbs3_stb_o;
  logic wbs3_ack_i;
  logic [31:0] wbs3_adr_o;
  logic [31:0] wbs3_dat_o;
  logic [31:0] wbs3_dat_i;
  logic [3:0] wbs3_sel_o;
  logic wbs3_we_o;

  wb_mux_3 mod_wb_mux_3 (
      .clk(sys_clk),
      .rst(sys_rst),

      // master: arbiter
      .wbm_adr_i(wbs_addr),
      .wbm_dat_i(wbs_wdata),
      .wbm_dat_o(wbs_rdata),
      .wbm_we_i(wbs_we),
      .wbm_sel_i(wbs_sel),
      .wbm_cyc_i(wbs_cyc),
      .wbm_stb_i(wbs_stb),
      .wbm_ack_o(wbs_ack),
      .wbm_err_o(), // not used
      .wbm_rty_o(), // not used

      // Slave interface 0 (to BaseRAM controller)
      // Address range: 0x8000_0000 ~ 0x803F_FFFF
      .wbs0_addr    (32'h8000_0000),
      .wbs0_addr_msk(32'hFFC0_0000),

      .wbs0_adr_o(wbs0_adr_o),
      .wbs0_dat_i(wbs0_dat_i),
      .wbs0_dat_o(wbs0_dat_o),
      .wbs0_we_o (wbs0_we_o),
      .wbs0_sel_o(wbs0_sel_o),
      .wbs0_stb_o(wbs0_stb_o),
      .wbs0_ack_i(wbs0_ack_i),
      .wbs0_err_i('0),
      .wbs0_rty_i('0),
      .wbs0_cyc_o(wbs0_cyc_o),

      // Slave interface 1 (to ExtRAM controller)
      // Address range: 0x8040_0000 ~ 0x807F_FFFF
      .wbs1_addr    (32'h8040_0000),
      .wbs1_addr_msk(32'hFFC0_0000),

      .wbs1_adr_o(wbs1_adr_o),
      .wbs1_dat_i(wbs1_dat_i),
      .wbs1_dat_o(wbs1_dat_o),
      .wbs1_we_o (wbs1_we_o),
      .wbs1_sel_o(wbs1_sel_o),
      .wbs1_stb_o(wbs1_stb_o),
      .wbs1_ack_i(wbs1_ack_i),
      .wbs1_err_i('0),
      .wbs1_rty_i('0),
      .wbs1_cyc_o(wbs1_cyc_o),

      // Slave interface 2 (to UART controller)
      // Address range: 0x1000_0000 ~ 0x1000_FFFF
      .wbs2_addr    (32'h1000_0000),
      .wbs2_addr_msk(32'hFFFF_0000),

      .wbs2_adr_o(wbs2_adr_o),
      .wbs2_dat_i(wbs2_dat_i),
      .wbs2_dat_o(wbs2_dat_o),
      .wbs2_we_o (wbs2_we_o),
      .wbs2_sel_o(wbs2_sel_o),
      .wbs2_stb_o(wbs2_stb_o),
      .wbs2_ack_i(wbs2_ack_i),
      .wbs2_err_i('0),
      .wbs2_rty_i('0),
      .wbs2_cyc_o(wbs2_cyc_o),

      // Slave interface 3
      // Address range: 0x0200_BFF8 ~ 0x0200_BFFB (for simulation RAM)
      .wbs3_addr_1    (32'h0200_BFF8),
      .wbs3_addr_msk_1(32'hFFFF_FFFB),
      .wbs3_addr_2    (32'h0200_4000),
      .wbs3_addr_msk_2(32'hFFFF_FFFB),

      .wbs3_adr_o(wbs3_adr_o),
      .wbs3_dat_i(wbs3_dat_i),
      .wbs3_dat_o(wbs3_dat_o),
      .wbs3_we_o (wbs3_we_o),
      .wbs3_sel_o(wbs3_sel_o),
      .wbs3_stb_o(wbs3_stb_o),
      .wbs3_ack_i(wbs3_ack_i),
      .wbs3_err_i('0),
      .wbs3_rty_i('0),
      .wbs3_cyc_o(wbs3_cyc_o)
  );

  sram_controller #(
      .SRAM_ADDR_WIDTH(20),
      .SRAM_DATA_WIDTH(32)
  ) sram_controller_base (
      .clk_i(sys_clk),
      .rst_i(sys_rst),

      // Wishbone slave (to MUX)
      .wb_cyc_i(wbs0_cyc_o),
      .wb_stb_i(wbs0_stb_o),
      .wb_ack_o(wbs0_ack_i),
      .wb_adr_i(wbs0_adr_o),
      .wb_dat_i(wbs0_dat_o),
      .wb_dat_o(wbs0_dat_i),
      .wb_sel_i(wbs0_sel_o),
      .wb_we_i (wbs0_we_o),

      // To SRAM chip
      .sram_addr(base_ram_addr),
      .sram_data(base_ram_data),
      .sram_ce_n(base_ram_ce_n),
      .sram_oe_n(base_ram_oe_n),
      .sram_we_n(base_ram_we_n),
      .sram_be_n(base_ram_be_n)
  );

  sram_controller #(
      .SRAM_ADDR_WIDTH(20),
      .SRAM_DATA_WIDTH(32)
  ) sram_controller_ext (
      .clk_i(sys_clk),
      .rst_i(sys_rst),

      // Wishbone slave (to MUX)
      .wb_cyc_i(wbs1_cyc_o),
      .wb_stb_i(wbs1_stb_o),
      .wb_ack_o(wbs1_ack_i),
      .wb_adr_i(wbs1_adr_o),
      .wb_dat_i(wbs1_dat_o),
      .wb_dat_o(wbs1_dat_i),
      .wb_sel_i(wbs1_sel_o),
      .wb_we_i (wbs1_we_o),

      // To SRAM chip
      .sram_addr(ext_ram_addr),
      .sram_data(ext_ram_data),
      .sram_ce_n(ext_ram_ce_n),
      .sram_oe_n(ext_ram_oe_n),
      .sram_we_n(ext_ram_we_n),
      .sram_be_n(ext_ram_be_n)
  );

  // 串口控制器模块
  // NOTE: 如果修改系统时钟频率，也需要修改此处的时钟频率参数
  uart_controller #(
      .CLK_FREQ(10_000_000),
      .BAUD    (115200)
  ) uart_controller (
      .clk_i(sys_clk),
      .rst_i(sys_rst),

      .wb_cyc_i(wbs2_cyc_o),
      .wb_stb_i(wbs2_stb_o),
      .wb_ack_o(wbs2_ack_i),
      .wb_adr_i(wbs2_adr_o),
      .wb_dat_i(wbs2_dat_o),
      .wb_dat_o(wbs2_dat_i),
      .wb_sel_i(wbs2_sel_o),
      .wb_we_i (wbs2_we_o),

      // to UART pins
      .uart_txd_o(txd),
      .uart_rxd_i(rxd)
  );

  MEM_MMR mod_MEM_MMR(
    .clk(sys_clk),
    .rst(sys_rst),

    .wbs_cyc_i(wbs3_cyc_o),
    .wbs_stb_i(wbs3_stb_o),
    .wbs_we_i (wbs3_we_o),
    .wbs_sel_i(wbs3_sel_o),
    .wbs_addr_i(wbs3_adr_o),
    .wbs_wdata_i(wbs3_dat_o),

    .wbs_ack_o(wbs3_ack_i),
    .wbs_rdata_o(wbs3_dat_i),

    //.interrupt_occur_o(MMR_interrupt_occur)
    .interrupt_occur_o(0) // disable timer interrupt, ver3
  );
endmodule
