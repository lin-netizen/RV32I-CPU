`ifndef EXCEPTION_CODE
`define EXCEPTION_CODE

`define SSI 1   //Supervisor software interrupt
`define MSI 3   //Machine software interrupt
`define UTI 4   //User timer interrupt
`define STI 5   //Supervisor timer interrupt
`define MTI 7   //Machine timer interrupt
`define UEI 8   //User external interrupt
`define SEI 9   //Supervisor external interrupt
`define MEI 11  //Machine external interrupt

`define E_INST_ADDR_MISALIGN 0       //Instruction address misaligned
`define E_INST_ACC_FAULT 1      //Instruction access fault
`define E_INST_ILLEGAL 2        //Illegal instruction

`define E_BREAK 3               //Breakpoint

`define E_LOAD_ADDR_MISALIGN 4       //Load address misaligned
`define E_LOAD_ACC_FAULT 5      //Load access fault

`define E_STORE_ADDR_MISALIGN 6      //Store address misaligned
`define E_STORE_ACC_FAULT 7     //Store access fault

`define E_ENV_CALL_U 8          //Environment call from U-mode
`define E_ENV_CALL_S 9          //Environment call from S-mode
`define E_ENV_CALL_M 11         //Environment call from M-mode

`define E_INST_PAGE_FAULT 12    //Instruction page fault
`define E_LOAD_PAGE_FAULT 13    //Load page fault
`define E_STORE_PAGE_FAULT 15   //Store page fault

`endif