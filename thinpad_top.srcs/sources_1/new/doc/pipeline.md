# lab5 pipeline设计
最后结构大致如图![pipeline结构图](./img/cpu.png)

模块的命名为`阶段_模块名`（字母大写），顶层模块中的信号命名为`阶段_信号名`（阶段大写，信号名小写）。
## 宏定义
放在lab5 include文件夹下，包括位宽定义、指令类型定义、ALU操作定义等
## IF_MUX_PC模块
### 输入输出信号
1. 来自ID_BRANCH_PC模块的信号
   - logic [`ADDR_WIDTH-1:0] pc_from_branch_i
   - logic need_branch_i
2. 正常PC信号
   - logic [`ADDR_WIDTH-1:0] pc_i 从IF_PC模块传入
3. 输出到IF_PC模块的信号
   - logic [`ADDR_WIDTH-1:0] pc_from_mux_o
### 组合逻辑
1. if need_branch_i == 1 then
    - pc_from_mux_o <= pc_from_branch_i
2. else
    - pc_from_mux_o <= pc_i + 4

## IF_PC模块
### 输入输出信号
1. 时钟信号
   - wire clk_i
   - wire rst_i
2. 来自IF_MUX_PC模块的信号
   - logic [`ADDR_WIDTH-1:0] pc_from_mux_i
3. 输出到IF_IM模块的信号
   - logic [`ADDR_WIDTH-1:0] pc_o
4. 冲突控制信号
   - logic stall_pc_i 为1时stall
### 时序逻辑
1. if rst_i then
    - pc_o <= PC_ENTER_ADDR
2. else if stall_pc_i == 1 then do nothing
3. else
    - pc_o <= pc_from_mux_i
## IF_IM模块
### 输入输出信号：
1. 时钟信号
   - wire clk_i
   - wire rst_i
2. 与arbiter的接口(用于wishbone总线访问指令存储器)，此时IM为master
   - logic [ADDR_WIDTH-1:0] wbm_addr_im_o： 访存地址
   - logic [`DATA_WIDTH-1:0] wbm_data_im_i： 从内存读出的数据，为inst
   - logic [`DATA_WIDTH-1:0] wbm_data_im_o： 写入内存的数据，此模块不需要
   - logic [`SEL_WIDTH-1:0] wbm_sel_im_o
   - logic wbm_we_im_o
   - logic wbm_cyc_im_o
   - logic wbm_stb_im_o
   - wire wbm_ack_im_i： 内存返回的ack信号
3. 与IF_PC接口
   - logic [ADDR_WIDTH-1:0] fetch_addr_i： PC传入的地址
4. 结果
   - logic [`DATA_WIDTH-1:0] fetch_data_o： 传出的指令
   - logic fetch_ack_o： 传出的ack信号，用于冲突控制
5. 冲突控制信号
   - wire stall_im_i： 为1时stall

### 时序逻辑
1. 一共3个状态：ST_IDLE ST_READ_ACTION ST_DONE
2.  if rst_i then ST_IDLE
        - wb_cyc_o <= 0
        - wb_stb_o <= 0
        - wb_we_o <= 0
        - fetch_ack_o <= 0

    ST_IDLE:
        - if 指令地址字节对齐 then ST_READ_ACTION
            - wbm_adr_im_o <= fetch_addr_i
            - wbm_cyc_im_o <= 1
            - wbm_stb_im_o <= 1
            - wbm_we_im_o <= 0
            - wbm_sel_im_o <= 4'b1111
        - else remain ST_IDLE
  
    ST_READ_ACTION:
        - if wbm_ack_im_i == 1 then ST_DONE
            - fetch_data_o <= wbm_data_im_i
            - fetch_ack_o <= 1
            - wbm_cyc_im_o <= 0
            - wbm_stb_im_o <= 0
        - else remain ST_READ_ACTION
  
    ST_DONE:
        - if stall_im_i == 1 then remain ST_DONE
            - fetch_ack_o <= 1
        - else ST_IDLE
            - fetch_ack_o <= 0

## IF_ID_REG模块
### 输入输出信号
1. 时钟信号
   - wire clk_i
   - wire rst_i
2. 来自IF_IM模块的信号
   - logic [`DATA_WIDTH-1:0] IF_instr_i
3. 来自IF_PC模块的信号
   - logic [ADDR_WIDTH-1:0] IF_pc_i
4. 输出到ID阶段的信号
   - logic [`DATA_WIDTH-1:0] ID_instr_o
   - logic [ADDR_WIDTH-1:0] ID_pc_o
5. 冲突控制信号
   - logic stall_if_id_i： 为1时stall，暂停保持信号不变
   - logic bubble_if_id_i： 为1时bubble，将输出信号置nop（包括指令和pc）
### 时序逻辑
1. if rst_i then
    - instr_o <= INSTR_NOP
    - pc_o <= PC_NOP_ADDR
2. else if bubble_if_id_i == 1 then
    - instr_o <= INSTR_NOP
    - pc_o <= PC_NOP_ADDR
3. else if stall_if_id_i == 0 then do nothing
4. else
    - instr_o <= instr_i
    - pc_o <= pc_i

## ID_DECODER模块
### 输入输出信号
1. 来自IF_ID_REG模块的信号
   - logic [`DATA_WIDTH-1:0] instr_i
2. 输出给ID_RF模块的信号
   - logic [`REG_WIDTH-1:0] rf_raddr_a_o
   - logic [`REG_WIDTH-1:0] rf_raddr_b_o
3. 输出给ID_MUX_OP_A模块的信号
   - logic use_rs1_o
4. 输出给ID_MUX_OP_B模块的信号
   - logic use_rs2_o
5. 输出给ID_BRANCH_PC模块的信号
   - logic [`INSTR_TYPE_WIDTH-1:0] instr_type_o
6. 立即数信号，用于ID_MUX_OP_B模块或者ID_BRANCH_PC模块
   - logic [`DATA_WIDTH-1:0] imm_o
7. 输出给EXE_ALU模块的信号
   - logic [`ALU_OP_WIDTH-1:0] alu_op_o
8. MEM阶段控制信号
   - logic ID_mem_ren_o
   - logic ID_mem_wen_o
   - logic ID_mem_signext_o // 用于L型指令，读出的时候是否符号位扩展
   - logic [2:0] mem_width_o 访存宽度
   - logic [2:0] ID_mem_mux_o // 用于选择写回的数据：alu_result还是mem_rdata
9. WB阶段控制信号
   - logic ID_rf_wen_o 是否写寄存器堆
   - logic [`REG_WIDTH-1:0] ID_rf_waddr_o 写寄存器堆地址
### 组合逻辑
根据不同指令，生成不同的输出控制信号
## ID_RF
### 输入输出信号
1. 时钟信号
   - wire clk_i
   - wire rst_i
2. 读写寄存器堆的信号
   - logic [`REG_WIDTH-1:0] rf_raddr_a_i
   - logic [`DATA_WIDTH-1:0] rf_data_a_o
   - logic [`REG_WIDTH-1:0] rf_raddr_b_i
   - logic [`DATA_WIDTH-1:0] rf_data_b_o
   - logic rf_wen_i
   - logic [`REG_WIDTH-1:0] rf_waddr_i
   - logic [`DATA_WIDTH-1:0] rf_wdata_i
处理类似lab2的寄存器堆读写逻辑

## ID_BRANCH_PC 
### 输入输出信号
1. 来自IF_ID_REG模块的信号
   - logic [ADDR_WIDTH-1:0] pc_i
2. 来自ID_DECODER模块的信号
   - logic [`INSTR_TYPE_WIDTH-1:0] instr_type_i
   - logic [`DATA_WIDTH-1:0] imm_i  在这里指偏移
3. 来自ID_RF模块的信号
   - logic [`DATA_WIDTH-1:0] rf_data_a_i
   - logic [`DATA_WIDTH-1:0] rf_data_b_i
4. 输出给IF_PC_MUX
   - logic [`DATA_WIDTH-1:0] pc_from_branch_o
   - logic need_branch_o // 同时也输出给PIPELINE_CTRL用于冲突控制
### 组合逻辑
如果是跳转指令并且跳转，则设置need_branch_o = 1，并计算跳转地址pc_from_branch_o，否则need_branch_o = 0，pc_from_branch_o = pc_i + 4

## ID_MUX_OP_A模块
### 输入输出信号
1. 来自ID_DECODER模块的信号
    - logic use_rs1_i
2. 来自IF_ID_REG模块的信号
   - logic [ADDR_WIDTH-1:0] pc_i
3. 输出给ID_EXE_REG模块的信号
   - logic [`DATA_WIDTH-1:0] alu_op_a_o
4. 来自ID_RF模块的信号
   - logic [`DATA_WIDTH-1:0] rf_data_a_i
### 组合逻辑
if use_rs1_i == 1 then
    - alu_op_a_o <= rf_data_a_i
else
    - alu_op_a_o <= pc_i

## ID_MUX_OP_B模块
### 输入输出信号
1. 来自ID_DECODER模块的信号
   - logic use_rs2_i
   - logic [`DATA_WIDTH-1:0] imm_i
2. 输出给ID_EXE_REG模块的信号
   - logic [`DATA_WIDTH-1:0] alu_op_b_o
3. 来自ID_RF模块的信号
   - logic [`DATA_WIDTH-1:0] rf_data_b_i
### 组合逻辑
if use_rs2_i == 1 then
    - alu_op_b_o <= rf_data_b_i
else
    - alu_op_b_o <= imm_i

## ID_EXE_REG模块
### 输入输出信号
1. 时钟信号
   - wire clk_i
   - wire rst_i
2. 来自ID阶段的信号
   给EXE_ALU模块的信号
   - logic [`DATA_WIDTH-1:0] alu_op_a_i
   - logic [`DATA_WIDTH-1:0] alu_op_b_i
   - logic [`ALU_OP_WIDTH-1:0] alu_op_i 
   给MEM模块的信号
   - logic ID_mem_wen_i
   - logic ID_mem_ren_i
   - logic ID_mem_signext_i
   - logic [`DATA_WIDTH-1:0] ID_mem_wdata_i (rs2的值)
   - logic [2:0] ID_mem_width_i
   - logic [2:0] ID_mem_mux_i
   给WB阶段的信号
   - logic [`REG_WIDTH-1:0] ID_rf_waddr_i
   - logic ID_rf_wen_i
  logic [`ADDR_WIDTH-1:0] ID_pc_i
1. 输出到EXE阶段的信号
   给EXE_ALU模块的信号
   - logic [`DATA_WIDTH-1:0] alu_op_a_o
   - logic [`DATA_WIDTH-1:0] alu_op_b_o
   - logic [`ALU_OP_WIDTH-1:0] alu_op_o
   给MEM模块的信号
   - logic EXE_mem_wen_o
   - logic EXE_mem_ren_o
   - logic EXE_mem_signext_o
   - logic [`DATA_WIDTH-1:0] EXE_mem_wdata_o
   - logic [2:0] EXE_mem_width_o
   - logic [2:0] EXE_mem_mux_o
   给WB阶段的信号
   - logic [`REG_WIDTH-1:0] EXE_rf_waddr_o
   - logic EXE_rf_wen_o
   - logic [`ADDR_WIDTH-1:0] EXE_pc_o
2. 冲突控制信号
   - logic stall_id_exe_i 为1时stall
   - logic bubble_id_exe_i 为1时bubble
### 时序逻辑
1. if rst_i then EXE_pc_o <= `PC_ENTER_ADDR, 其他信号置0
2. else if bubble_id_exe_i == 1 then EXE_pc_o <= `PC_NOP_ADDR, 其他信号置0
3. else if stall_id_exe_i == 1 then do nothing
4. else 对应的值传递过去

## EXE_ALU模块
### 输入输出信号
1. 来自ID_EXE_REG模块的信号
   - logic [`DATA_WIDTH-1:0] alu_op_a_i
   - logic [`DATA_WIDTH-1:0] alu_op_b_i
   - logic [`ALU_OP_WIDTH-1:0] alu_op_i
2. 输出到EXE_MEM_REG模块的信号
   - logic [`DATA_WIDTH-1:0] alu_result_o
### 组合逻辑
根据alu_op_i的不同，对alu_op_a_i和alu_op_b_i进行不同的运算，输出alu_result_o

## EXE_MEM_REG模块
### 输入输出信号
1. 时钟信号
   - wire clk_i
   - wire rst_i
2. 来自EXE阶段的信号
   给MEM模块的信号
   - logic [`DATA_WIDTH-1:0] EXE_alu_result_i
   - logic EXE_mem_wen_i
   - logic EXE_mem_ren_i
   - logic EXE_mem_signext_i
   - logic [`DATA_WIDTH-1:0] EXE_mem_wdata_i
   - logic [2:0] EXE_mem_width_i
   - logic [2:0] EXE_mem_mux_i
   - logic [`ADDR_WIDTH-1:0] EXE_pc_i
   给WB阶段的信号
   - logic [`REG_WIDTH-1:0] EXE_rf_waddr_i
   - logic EXE_rf_wen_i 
3. 输出到MEM阶段的信号
   给MEM模块的信号
   - logic [`DATA_WIDTH-1:0] MEM_alu_result_o
   - logic MEM_mem_wen_o
   - logic MEM_mem_ren_o
   - logic MEM_mem_signext_o
   - logic [`DATA_WIDTH-1:0] MEM_mem_wdata_o
   - logic [2:0] MEM_mem_width_o
   - logic [2:0] MEM_mem_mux_o
   - logic [`ADDR_WIDTH-1:0] MEM_pc_o
   给WB阶段的信号
   - logic [`REG_WIDTH-1:0] MEM_rf_waddr_o
   - logic MEM_rf_wen_o
4. 冲突控制信号
   - logic stall_exe_mem_i 为1时stall
   - logic bubble_exe_mem_i 为1时bubble
### 时序逻辑
1. if rst_i then MEM_pc_o <= `PC_ENTER_ADDR, 其他信号置0
2. else if bubble_exe_mem_i == 1 then MEM_pc_o <= `PC_NOP_ADDR, 其他信号置0
3. else if stall_exe_mem_i == 1 then do nothing
4. else 对应的值传递过去

## MEM_DM模块
### 输入输出信号
1. 时钟信号
   - wire clk_i
   - wire rst_i
2. 与arbiter的接口(用于wishbone总线访问数据存储器)，此时DM为master
   - logic [ADDR_WIDTH-1:0] wbm_addr_dm_o： 访存地址
   - logic [`DATA_WIDTH-1:0] wbm_data_dm_i： 从内存读出的数据
   - logic [`DATA_WIDTH-1:0] wbm_data_dm_o： 写入内存的数据
   - logic [`SEL_WIDTH-1:0] wbm_sel_dm_o
   - logic wbm_we_dm_o 写使能
   - logic wbm_cyc_dm_o
   - logic wbm_stb_dm_o
   - wire wbm_ack_dm_i： 内存返回的ack信号
3. 来自EXE_MEM_REG模块的信号
   - logic [`DATA_WIDTH-1:0] alu_result_i 访存地址
   - logic mem_wen_i 写使能
   - logic mem_ren_i 读使能
   - logic mem_signext_i 符号位扩展
   - logic [`DATA_WIDTH-1:0] mem_wdata_i 写入数据
   - logic [2:0] mem_width_i 访存宽度
4. 完成状态
   - logic mem_ack_o 为1时表示访存完成
   - logic [`DATA_WIDTH-1:0] mem_rdata_o 读出的数据

### 时序逻辑
1. 一共3个状态：ST_IDLE ST_READ_ACTION ST_WRITE_ACTION ST_DONE
2.  if rst_i then ST_IDLE
        - wb_cyc_dm_o <= 0
        - wb_stb_dm_o <= 0
        - wb_we_dm_o <= 0
        - mem_ack_o <= 0
    else
        ST_IDLE:
        - if mem_ren_i == 1 then ST_READ_ACTION
            - wbm_adr_dm_o <= alu_result_i
            - wbm_cyc_dm_o <= 1
            - wbm_stb_dm_o <= 1
            - wbm_we_dm_o <= 0
            - wbm_sel_dm_o <= 根据mem_width_i和alu_result_i的低位决定(读一个字节/半字/字)
        - else if mem_wen_i == 1 then ST_WRITE_ACTION
            - wbm_adr_dm_o <= alu_result_i
            - wbm_cyc_dm_o <= 1
            - wbm_stb_dm_o <= 1
            - wbm_we_dm_o <= 1
            - wbm_data_dm_o <= mem_wdata_i
            - wbm_sel_dm_o <= 根据mem_width_i和alu_result_i的低位决定(写一个字节/半字/字)
        - else remain ST_IDLE
  
        ST_READ_ACTION:
        - if wbm_ack_dm_i == 1 then ST_DONE
            - mem_ack_o <= 1
            - wbm_cyc_dm_o <= 0
            - wbm_stb_dm_o <= 0
            - wbm_we_dm_o <= 0
            - 根据mem_signext_i和mem_width_i对wbm_data_dm_i进行符号位扩展后输出到mem_rdata_o
        - else remain ST_READ_ACTION
  
        ST_WRITE_ACTION:    
        - if wbm_ack_dm_i == 1 then ST_DONE
            - mem_ack_o <= 1
            - wbm_cyc_dm_o <= 0
            - wbm_stb_dm_o <= 0
            - wbm_we_dm_o <= 0
        - else remain ST_WRITE_ACTION
  
        ST_DONE:
        - then ST_IDLE
        - mem_ack_o <= 0
        - wbm_cyc_dm_o <= 0
        - wbm_stb_dm_o <= 0

## MEM_MUX_WB模块
### 输入输出信号
1. 来自MEM_DM模块的信号
   - logic [`DATA_WIDTH-1:0] mem_rdata_i
2. 来自EXE_MEM_REG模块的信号
   - logic [`DATA_WIDTH-1:0] alu_result_i
   - logic [2:0] mem_mux_i
3. 输出到MEM_WB_REG模块的信号
   - logic [`DATA_WIDTH-1:0] rf_wdata_o
### 组合逻辑
1. if mem_mux_i == MEM_MUX_ALU_RESULT then
    - rf_wdata_o <= alu_result_i
2. else if mem_mux_i == MEM_MUX_DM_RDATA then
    - rf_wdata_o <= mem_rdata_i
3. else do nothing
## MEM_WB_REG模块
### 输入输出信号
1. 时钟信号
   - wire clk_i
   - wire rst_i
2. 来自MEM阶段的信号
   - logic [`DATA_WIDTH-1:0] MEM_rf_wdata_i
   - logic [`REG_WIDTH-1:0] MEM_rf_waddr_i
   - logic MEM_rf_wen_i
   - logic [`ADDR_WIDTH-1:0] MEM_pc_i
3. 输出到WB阶段的信号
   - logic [`DATA_WIDTH-1:0] WB_rf_wdata_o
   - logic [`REG_WIDTH-1:0] WB_rf_waddr_o
   - logic WB_rf_wen_o
   - logic [`ADDR_WIDTH-1:0] WB_pc_o
4. 冲突控制信号
   - logic bubble_mem_wb_i 为1时bubble
### 时序逻辑
1. if rst_i then WB_pc_o <= `PC_ENTER_ADDR, 其他信号置0
2. else if bubble_mem_wb_i == 1 then WB_pc_o <= `PC_NOP_ADDR, 其他信号置0
3. else 对应的值传递过去

## PIPELINE_CTRL模块
### 输入输出信号
1. 涉及stall bubble
   - logic stall_pc_o
   - logic stall_im_o
   - logic stall_if_id_o
   - logic stall_id_exe_o
   - logic stall_exe_mem_o
   - logic bubble_if_id_o
   - logic bubble_id_exe_o
   - logic bubble_exe_mem_o
   - logic bubble_mem_wb_o

2. 涉及dm_hazard,表示MEM阶段有访存操作
   - logic MEM_mem_ren_i
   - logic MEM_mem_wen_i
   - logic MEM_mem_ack_i

3. 涉及data_hazard, 
   - logic [`REG_WIDTH-1:0] ID_rf_raddr_a_i
   - logic [`REG_WIDTH-1:0] ID_rf_raddr_b_i
   - logic ID_use_rs1_i
   - logic ID_use_rs2_i

   - logic EXE_rf_wen_i
   - logic [`REG_WIDTH-1:0] EXE_rf_waddr_i

   - logic MEM_rf_wen_i
   - logic [`REG_WIDTH-1:0] MEM_rf_waddr_i

   - logic WB_rf_wen_i
   - logic [`REG_WIDTH-1:0] WB_rf_waddr_i
    
4. 涉及指令跳转
   - logic ID_need_branch_i
   - logic IF_im_ack_i

5. im_hazard
   - logic IF_im_ack_i
### 组合逻辑
优先级：DM段冲突 > 数据冲突 > pc_wrong需要跳转 > IM段冲突

// 1. 检测数据冲突 (RAW)
// (x0寄存器永远不冲突)
// EXE vs ID
hazard_exe_id = EXE_rf_wen_i && (EXE_rf_waddr_i != 0) && 
               ( (ID_use_rs1_i && (EXE_rf_waddr_i == ID_rf_raddr_a_i)) ||
                  (ID_use_rs2_i && (EXE_rf_waddr_i == ID_rf_raddr_b_i)) );
                  
// MEM vs ID
hazard_mem_id = MEM_rf_wen_i && (MEM_rf_waddr_i != 0) &&
               ( (ID_use_rs1_i && (MEM_rf_waddr_i == ID_rf_raddr_a_i)) ||
                  (ID_use_rs2_i && (MEM_rf_waddr_i == ID_rf_raddr_b_i)) );

// WB vs ID
// 注意：即使在WB阶段，ID阶段也必须停顿。
// 因为寄存器堆(RF)是在时钟上升沿写入的，而ID阶段也是在上升沿去读。
// ID阶段会读到 旧 的值，所以必须停顿一个周期。
hazard_wb_id =  WB_rf_wen_i && (WB_rf_waddr_i != 0) &&
               ( (ID_use_rs1_i && (WB_rf_waddr_i == ID_rf_raddr_a_i)) ||
                  (ID_use_rs2_i && (WB_rf_waddr_i == ID_rf_raddr_b_i)) );

data_hazard = hazard_exe_id || hazard_mem_id || hazard_wb_id;

// 2. 检测结构冲突 - DM 停顿
// MEM 阶段有访存，但 DM 还没 ack
dm_hazard = (MEM_mem_ren_i || MEM_mem_wen_i) && (MEM_mem_ack_i == 0);

// 3. 检测控制冲突
// ID 阶段确定跳转 (信号来自 ID_MUX_PC)
control_hazard = ID_need_branch_i;

// 4. 检测结构冲突 - IM 停顿
// IM 还没 ack (不能在rst时触发)
im_hazard = (IF_im_ack_i == 0) && !rst_i;

1. dm_hazard:
   - stall_pc_o = 1
   - stall_im_o = 1
   - stall_if_id_o = 1
   - stall_id_exe_o = 1
   - stall_exe_mem_o = 1
   - bubble_mem_wb_o = 1
   - 其余为0
2. data_hazard:
   - stall_pc_o = 1
   - stall_im_o = 1
   - stall_if_id_o = 1
   - bubble_id_exe_o = 1
   - 其余为0
3. control_hazard:
   if (control_hazard && IF_im_ack_i == 0) then 
   // ID阶段判断需要跳转但是IM取旧的指令还没完成
   // 这个时候需要等待旧的指令取出来，阻塞ID及之前的阶段
   // 当指令取出来后转移到下一个else if分支判断的情况
       - stall_pc_o = 1
       - stall_if_id_o = 1
       - bubble_id_exe_o = 1
       - 其余为0
   else if (control_hazard && IF_im_ack_i == 1) then
   // ID阶段判断需要跳转且IM取指完成
       - bubble_if_id_o = 1
       - 其余为0

4. im_hazard:
   - stall_pc_o = 1
   - buble_if_id_o = 1
   - 其余为0


