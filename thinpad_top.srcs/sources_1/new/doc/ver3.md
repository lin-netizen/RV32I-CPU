# ver3
## 暂时关闭的功能
1. 关闭相关地址隔离的错误检测
2. 在thinpad_top.sv中设置.interrupt_occur_o(0) // disable timer interrupt, ver3关闭时钟中断以便检测运行时间
## IF_IM 修改
修改状态机如下：
1. ST_IDLE：
   如果IF_exception_occur_o（不包括page fault）为1，设置fetch_data_o<=`INSTR_NOP, fetch_addr_o<=0，wbm_cyc_im_o <= 0, wbm_stb_im_o <= 0 ，保存错误地址，进入ST_DONE
2. ST_READ：
   如果IF_mmu_page_fault_i为1，设置page_fault_flag=1，fetch_data_o<=`INSTR_NOP, fetch_addr_o<=0，wbm_cyc_im_o <= 0, wbm_stb_im_o <= 0 ，保存错误地址，进入ST_DONE

## MEM 段异常发生推演
1. 假如MEM段之前发生异常，MEM发生出了page fault以外的异常，MEM_EXPT_DETECT会把MEM_exception_occur置1,这个时候MEM阶段的指令可能是访存指令也可能不是，如果不是，不影响MEM_DM，如果是，那么DM会进入ST_EXCEPTION_OCCUR，然后等待IF_im_ack(旧的错误指令取完了，下一个周期IM取新的指令and转移到DONE,下一个周期再转移到IDLE---或者直接从**ST_EXCEPTION_OCCUR转移到IDLE**)再转移到DONE,**这里需要考虑mem_ack是否需要设置为1防止阻塞流水线，但是我们把异常处理的跳转优先级放在了dm_hazard之前，不需要处理**，MEM_CSR通过组合逻辑就可以得到exception_handler_pc，IF_MUX_PC通过组合逻辑得到pc_from_mux,下一次pc就变成这个，通过PIPELINE_CTRL控制流水线冲刷。从发生异常花一个周期进行异常相关寄存器写入。
2. 假如MEM段之前没有发生异常，MEM段的指令是访存指令，这时候如果发生了page fault，我们还是将DM状态转移到ST_EXCEPTION_OCCUR，等待IF_im_ack，并且增加错误信息输出到MEM_EXPT_DETECT，这个时候MEM_EXPT_DETECT会把MEM_exception_occur置1，然后同上推理，DM等待IF_im_ack，然后清除page fault转移到IDLE
## 几个测例的地址
1:80001000 <UTEST_SIMPLE>:
2:80001008 <UTEST_1PTB>:
3:80001024 <UTEST_2DCT>:
4:80001064 <UTEST_3CCT>:
5:80001080 <UTEST_4MDCT>:
6:800010a8 <UTEST_PUTC>:
7:800010c0 <UTEST_SPIN>:
8:800010c4 <UTEST_CRYPTONIGHT>:
## 页表相关的硬件支持
需要实现SFENCE.VMA，没有TLB暂时设为NOP，只能在非user态下运行
opcode: 1110011 funct3: 000 funct7: 0001001 
* satp 地址： 0x180
31-30 29----22 21----------------0
| MODE | ASID | PPN           |
sv32 MODE = 1

* Sv32页表项格式：
31         10 9    8 7 6 5 4 3 2 1 0
|   PPN    |  SW Reserved | D | A | G | U | X | W | R | V |
不需要实现 RSW，D，A，G 位的相关内容。

* mtval 地址： 0x343
  当发生缺页异常（Page Fault）时，硬件必须将发生错误的虚拟地址（Bad Virtual Address）写入此寄存器

* 新增异常类型：硬件需要能检测并报告以下异常（写入 mcause）：
- 12 (0xc): Instruction Page Fault (取指缺页) // from IF
- 13 (0xd): Load Page Fault (读取缺页) // from MEM
- 15 (0xf): Store/AMO Page Fault (写入缺页) // from MEM

## 监控程序中涉及页表的逻辑
主要集中在 supervisor-rv/kernel/kern/init.S
1. 页表的定义
   在 init.S 的 .data 段中，监控程序预留了页表的内存空间。
   - PAGE_TABLE: 一级页表。
   - PAGE_TABLE_USER_CODE: 映射用户代码的页表。 --- vpn[1] = 0x0 0x00000000-0x002FF000 -> 0x80100000-0x803FFFFF
   - PAGE_TABLE_USER_STACK: 映射用户栈/数据的页表。 --- vpn[1] = 0x1ff = 511 0x7FC10000-0x7FFFF000 -> 0x80400000-0x807EFFFF
   - PAGE_TABLE_KERNEL_CODE：用于内核代码和数据的恒等映射 --- vpn[1] = 0x200 = 512 0x80000000-0x800FFFFF

2. 页表的填充

## IF_MMU
### 输入输出
1. 来自IF_IM信号输入
  - logic [`ADDR_WIDTH-1:0] IF_im_addr_i;
  - logic [`DATA_WIDTH-1:0] IF_im_wdata_i;
  - logic IF_im_we_i;
  - logic IF_im_cyc_i;
  - logic IF_im_stb_i;
  - logic [`SEL_WIDTH-1:0] IF_im_sel_i;
  - logic is_request_from_im_i; // 是否是来自IF_IM的请求,否则是来自icache的请求,预留给以后使用
2. 输出给arbiter的信号
  - logic [`ADDR_WIDTH-1:0] IF_mmu_addr_o;
  - logic [`DATA_WIDTH-1:0] IF_mmu_wdata_o;
  - logic IF_mmu_we_o;
  - logic IF_mmu_cyc_o;
  - logic IF_mmu_stb_o;
  - logic [`SEL_WIDTH-1:0] IF_mmu_sel_o;
3. 来自arbiter的信号输入
  - logic wbm_mmu_ack_i;
  - logic [`DATA_WIDTH-1:0] wbm_mmu_rdata_i;
4. 输出给IF_IM的信号
  - logic IF_mmu_ack_o;
  - logic [`DATA_WIDTH-1:0] IF_mmu_rdata_o;
  - logic logic IF_mmu_page_fault_o;
  - logic [`ADDR_WIDTH-1:0] IF_pyhsical_addr_o;
5. 当前机器态，satp寄存器值
  - logic [1:0] curr_privilege_mode_i;
  - logic [`ADDR_WIDTH-1:0] satp_i;
6. 时钟复位
  - logic clk_i;
  - logic rst_i;
   
### 状态机
是否进行虚拟地址翻译：translate_en = (satp_i[31:30] == 2'b01) && (curr_privilege_mode_i != `MACHINE_MODE)
* 一共有5个状态：
  - ST_IDLE：初始状态，等待来自IF_IM的stb/cyc信号,然后根据translate_en决定是否进行页表查询
  - ST_MEM：使用最终想要的物理地址，向arbiter发出读请求，等待ack信号
  - ST_WALK1：查询页表的第一级页表项，等待ack信号
  - ST_WALK2：查询页表的第二级页表项，等待ack信号
  - ST_DONE：完成当前请求，返回到ST_IDLE状态

* 状态转换流程：
1. ST_IDLE：
   等待stb/cyc信号，收到后检查translate_en
      1. 若translate_en为1：
            1. (如果is_request_from_im_i为1)，计算出一级页表的物理地址，发送读请求，进入ST_WALK1
            (2. 否则，是来自icache的物理地址请求，直接进入ST_MEM)
      2. 否则，复制来自IF_IM的请求，直接进入ST_MEM
2. ST_WALK1：
   等待ack，等到后取出pte，检查pte的各个标志位是否符合要求 fault = (pte.v == 0) || ((pte.r == 0) && (pte.w == 1))
      1. 检查v、r、w，判断pte是否有效，无效则触发异常，进入ST_DONE，设置IF_mmu_page_fault_o=1
      2. 有效，则pte和vpn0计算得到下一个访存地址，进入ST_WALK2
3. ST_WALK2：
   等待ack，等到后取出pte，检查pte的各个标志位是否符合要求：fault = (pte.v == 0) || ((pte.r == 0) && (pte.w == 1)) || (is_if_i &&(pte.x == 0) || (curr_privilege_mode_i == `USER_MODE && pte.u == 0))
      1. 无效则触发异常，进入ST_DONE，设置IF_mmu_page_fault_o=1
      2. 有效，pte和vpo计算得到最终访存地址，复制部分来自IF_im的请求，进入ST_READ
4. ST_MEM：
   接收到ack才设置IF_mmu_ack_o=1，进入ST_DONE
5. ST_DONE：
   回到ST_IDLE，设置IF_mmu_ack_o=0，IF_mmu_page_fault_o=0


## MMU
在不改变上述逻辑，只改变模块中相关信号名称使得对IF_MMU和DM_MMU通用

## 冲突处理
1. csr: 对于DM_MMU,satp就是MEM阶段的值，对于IF_MMU,需要在IF阶段就获取satp的值，但是ID或者EXE或者MEM阶段可能会修改satp寄存器的值，所以需要从MEM阶段将satp逐步传递到IF阶段,**新增IF_SATP模块**
2. ID阶段发生跳转这个时候可能和异常处理的跳转冲突，因为MEM阶段的指令本来就要比ID阶段的指令早执行完，所以优先考虑MEM阶段的跳转信号，**这个处理需要修改IF_MUX_PC和PIPELINE_CTRL模块，将mret 和 异常跳转信号优先级调到最高**

## 测试
```asm
li s1, 0x7FC10000
li t0, 10
li t1, 0
loop:
add t1, t1, t0
addi t0, t0, -1
bne t0, zero, loop
sw t1, 0(s1)
lw t2, 0(s1)
bne t1, t2, end
li s0, 30
li a0, 79
ecall
li a0, 75
ecall
end:
jr ra
```
写入地址是0x80100000，运行地址是0，结果正确能输出ok

```bash
>> g
addr: 0x00300000 //instruction page fault
supervisor reported an exception during execution
  mepc: 0x00300000
  mcause: 0x0000000c
  mtval: 0x00300000


>> g
addr: 0x800010c4 // 关闭时钟中断测试UTEST_CRYPTONIGHT

elapsed time: 32.454s
```

## TLB
### 实现SFENCE.VMA
直接清空TLB
### 输入输出
1. 来自MMU的信号输入
  - logic [`VPN_WIDTH-1:0] vpn_check_i;
  - logic need_update_i; // 是否需要更新TLB
  - logic [`PPN_WIDTH-1:0] ppn_new_i; // 新的物理页号
2. 输出给MMU的信号
  - logic tlb_hit_o;
  - logic [`PPN_WIDTH-1:0] ppn_o;
3. 时钟复位
  - logic clk_i;
  - logic rst_i;
4. 来自ID_DECODE的sfence.vma信号输入
  - logic sfence_vma_i;
### 结构
1. 全相连TLB，4个表项
2. 每个表项定义为
   typedef struct packed {
       logic valid;
       logic [`VPN_WIDTH-1:0] vpn;
       logic [`PPN_WIDTH-1:0] ppn;
   } tlb_entry_t;
3. 定义一个tlb_entry_t类型的数组作为TLB
   tlb_entry_t tlb [0:3];

### 工作流程
1. 查找
   1. 遍历TLB，检查每个表项的valid位和vpn是否匹配
   2. 如果找到匹配的表项，设置tlb_hit_o=1，ppn_o为对应的ppn
   3. 如果没有找到匹配的表项，设置tlb_hit_o=0
2. 更新
   1. 如果need_update_i为1，选择一个表项进行更新（这里采用简单的轮换策略）
   2. 将选中的表项的valid位设置为1，vpn设置为vpn_check_i，ppn设置为ppn_new_i
3. 清空
   1. 如果sfence_vma_i或者rst_i为1，遍历TLB，将所有表项的valid位设置为0

## 加上TLB后的MMU
### 增加输入输出
1. 来自TLB的信号输入
  - logic tlb_hit_i;
  - logic [`PPN_WIDTH-1:0] ppn_i;
2. 输出给TLB的信号
  - logic [`VPN_WIDTH-1:0] vpn_check_o;
  - logic need_tlb_update_o; // 是否需要更新TLB 或者 作为新的页表项的标志
  - logic [`PPN_WIDTH-1:0] ppn_new_o; // 新的物理页号
### 修改工作流程
ST_IDLE:
    等待stb/cyc信号，收到后检查translate_en
      1. 若translate_en为1
          1. 如果tlb_hit_i为1，直接使用ppn_i计算物理地址，发送读请求，进入ST_MEM
          2. 否则，计算出一级页表的物理地址，发送读请求，进入ST_WALK1
      2. 否则，复制来自IF_IM的请求，直接进入ST_MEM

## 测试
```bash
>> g
addr: 0x800010c4 // 关闭时钟中断测试UTEST_CRYPTONIGHT

elapsed time: 17.768s
```
可以看到时间从30s左右减少到17s

