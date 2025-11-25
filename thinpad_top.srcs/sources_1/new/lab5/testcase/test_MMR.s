li t0,0x1234
li t1,0x5678
li a0,0x2004000 #读写mtimecmp
sw t1,0(a0)
sw t0,4(a0)
lw a1,0(a0)
lw a2,4(a0)
li a0,0x200BFF8 #读写mtime
sw t0,0(a0)
sw t1,4(a0)
lw t2,0(a0)
lw t3,4(a0)