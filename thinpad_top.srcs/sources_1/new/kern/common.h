#ifndef _COMMON_H
#define _COMMON_H

#ifdef RV32
#define STORE sw  // 宏定义
#define LOAD lw
#define XLEN 4
#else
#define STORE sd  //类似于伪指令
#define LOAD ld   
#define XLEN 8
#endif

#define SIG_TIMERSET    0x06        // ascii (ACK) 启动计时
#define SIG_TIMETOKEN   0x07        // ascii (BEL) 停止计时
#define SIG_FATAL       0x80        // 严重错误
#define SIG_TIMEOUT     0x81        // 超时

#define SYS_exit 1        //系统调用号，表示系统退出
#define SYS_putc 30       //系统调用号，表示输出一个字符

#define MSTATUS_MPP_MASK 0x1800   // CSR相关常数。此处为MPP位掩码

#define MIE_MTIE (1 << 7)   // CSR相关常数。此处为MTIE位掩码。当置位时允许机器接收定时器终端

#define SATP_SV32 0x80000000  //SATP: 寄存器高位控制页表模式。此处为32位模式
#define SATP_SV39 0x8000000000000000

#define CLINT 0x2000000     //本地中断控制器，在mtime>mtimecmp时触发中断
#define CLINT_MTIME (CLINT + 0xBFF8)
#define CLINT_MTIMECMP (CLINT + 0x4000)

#ifdef ENABLE_PAGING
#define USER_STACK_INIT 0x80000000
#else
#define USER_STACK_INIT 0x807F0000
#endif
#endif
