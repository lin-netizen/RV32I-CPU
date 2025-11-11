# 支持运行监控程序ver1
之前已经实现LUI，BEQ，LB，SB，SW，ADDI，ANDI，ADD
## 新增指令
* 添加指令：
    - R类：AND, OR, XOR
    - I类：JALR, SLLI, SRLI, ORI, LW
    - S类：
    - B类：BNE
    - U类：AUIPC
    - J类：JAL
在`instr_addr_def.svh`中添加了新的ALU操作：ALU_OP_OR，ALU_OP_XOR，ALU_OP_SLL，ALU_OP_SRL；添加了MEM_MUX_WB选择信号PC_PLUS_4。
在`ID_DECODER.sv`中添加了对新指令的译码逻辑，并设置相应的控制信号。
在`EXE_ALU.sv`中实现了新的ALU操作逻辑。
在`ID_BRANCH_PC.sv`中添加了对BNE指令的分支判断逻辑，以及JALR, JAL指令的PC计算逻辑。
在`MEM_MUX_WB.sv`中新增来自`EXE_MEM_REG`的输入信号pc_i，并实现了PC_PLUS_4的选择逻辑。

## 额外三条指令XNOR,CTZ,SBCLR
| 0100000 | rs2 | rs1 | 100 | rd | 0110011 | XNOR
| 0110000 | 00001 | rs1 | 001 | rd | 0010011 | CTZ
| 0100100 | rs2 | rs1 | 001 | rd | 0110011 | SBCLR

# 数据旁路
## 对之前datapath修改
原来jal,jarl的pc+4是放在MEM阶段进行运算的，为了能提早拿到pc+4的值，改为在EXE阶段进行运算，这样就可以通过EXE_alu_result旁路到ID阶段。

需要的修改：
1. 在ID_DECODER中设置选择pc作为ID_MUX_OP_A的输入，在EXE_ALU中将alu_op_b设置为4，新增一种ALU_OP为ALU_PC_PLUS_4。
2. 设置MEM_MUX_WB的mem_mux为ALU_RESULT.
3. 删去MEM_MUX_WB中的宏定义PC_PLUS_4和相关逻辑。

## 旁路信号
主要是将EXE_ALU的输出EXE_alu_result和MEM_MUX_WB的输出MEM_rf_wdata和MEM_WB_REG的输出WB_rf_wdata旁路到ID_RF，具体为根据需要的情况设置ID_RF的输出rf_rdata_a_o和rf_rdata_b_o的值。

* ID_RF中需要新添加的旁路信号：
  - logic [`DATA_WIDTH-1:0`] EXE_alu_result_i
  - logic EXE_rf_wen_i
  - logic [`REG_ADDR_WIDTH-1:0`] EXE_rf_waddr_i
  - logic [`DATA_WIDTH-1:0`] MEM_rf_wdata_i
  - logic MEM_rf_wen_i
  - logic [`REG_ADDR_WIDTH-1:0`] MEM_rf_waddr_i
  下面是原有的WB阶段的旁路信号：
  - logic rf_wen_i
  - logic [`REG_ADDR_WIDTH-1:0`] rf_waddr_i
  - logic [`DATA_WIDTH-1:0`] rf_wdata_i

* ID_RF中读取数据的组合逻辑：
  1. rf_rdata_a_o的值的选择：
     - 如果EXE_rf_wen_i为1且EXE_rf_waddr_i等于rf_raddr_a_i且不为0，则选择EXE_alu_result_i
     - 否则如果MEM_rf_wen_i为1且MEM_rf_waddr_i等于rf_raddr_a_i且不为0，则选择MEM_rf_wdata_i
     - 否则如果rf_wen_i为1且rf_waddr_i等于rf_raddr_a_i且不为0，则选择rf_wdata_i
     - 否则选择rf_reg[rf_raddr_a_i]
  2. rf_rdata_b_o的值的选择：
     - 如果EXE_rf_wen_i为1且EXE_rf_waddr_i等于rf_raddr_b_i且不为0，则选择EXE_alu_result_i
     - 否则如果MEM_rf_wen_i为1且MEM_rf_waddr_i等于rf_raddr_b_i且不为0，则选择MEM_rf_wdata_i
     - 否则如果rf_wen_i为1且rf_waddr_i等于rf_raddr_b_i且不为0，则选择rf_wdata_i
     - 否则选择rf_reg[rf_raddr_b_i]

### 冲突控制修改
增加了数据旁路后，需要修改PIPELINE_CTRL中的data_hazard逻辑。
* 由于发生dm_hazard的时候会暂停前面的流水线寄存器，当dm中数据取出来后再恢复，所以从MEM_MUX_WB的输出MEM_rf_wdata旁路到ID_RF的数据就是最新的值。
* 增加数据旁路后解决不了的一种冲突为数据的装入使用冲突，比如下面的例子
```asm
    LW R1, 0(R2)  # 从内存加载数据到R1
    ADDI R3, R1, 5 # 使用R1的值进行计算
```
当EXE执行LW,ID阶段执行ADDI时，R1的值要MEM执行LW才能得到，所以需要暂停流水线一个周期。
所以现在的data_hazard逻辑为：
```verilog
    assign data_hazard = EXE_mem_ren_i && EXE_rf_wen_i &&
                          ((use_rs1_i && EXE_rf_waddr_i == ID_rf_raddr_a_i) || 
                           (use_rs2_i && EXE_rf_waddr_i == ID_rf_raddr_b_i)) && 
                          (EXE_rf_waddr_i != 0);
```
需要新增输入信号：
- input logic EXE_mem_ren_i

### 数据旁路性能测试
对于非load-used的冲突，在实际的测试中因为IF取指令的周期并不是1实际上是6，当取到下条指令的时候前面的指令差不多已经执行完了，不存在冲突。测试文件为test_bypass.bin
对于load-used的冲突突，发现数据旁路的优势也被IF阶段取指的时间覆盖了。测试文件为test_load-use.s