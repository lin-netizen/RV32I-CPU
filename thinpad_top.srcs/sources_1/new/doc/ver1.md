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