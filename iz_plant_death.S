
// 宏在每个调用点展开。先取 iz_board，再经 director_ptr 指向的对象 +0x808 取当前棋盘。
// 检查失败跳到参数 fallback。成功时 x16 仍指向 IZ 棋盘，会改写 x17 和条件标志。
// 1f、2f 指向后方最近的同号数字标签，普通模式必须补做原入口被替换掉的指令。
.macro require_iz fallback
    adrp x16, iz_board
    ldr x16, [x16, :lo12:iz_board]
    cbz x16, \fallback
    adrp x17, director_ptr
    ldr x17, [x17, :lo12:director_ptr]
    cbz x17, \fallback
    ldr x17, [x17, #0x808]
    cmp x16, x17
    b.ne \fallback
.endm

.global iz_shovel_draw
// 0x206050c → 0x6a8100。IZ 不绘制铲子。普通模式先分配原函数的 0x50 字节栈帧再继续。
iz_shovel_draw:
    require_iz 1f
    ret
1:
    sub sp, sp, #0x50
    b stock_draw_next
.global iz_shovel_input
// 0x2060668 → 0x6a8130。IZ 令 w0 为零，拒绝铲子输入。普通模式恢复 0xa0 字节栈帧。
iz_shovel_input:
    require_iz 1f
    mov w0, wzr
    ret
1:
    sub sp, sp, #0xa0
    b stock_input_next
.global iz_no_dig
// 0xf29b80 → 0x6a8164。进入前已确认初始植物创建成功且属于当前 IZ。
// x22 为植物，+0x129 置防铲标志。重放原 AND，将 w21 的奖励分类低位传入 w4。
iz_no_dig:
    mov w8, #1
    strb w8, [x22, #0x129]
    and w4, w21, #1
    b plant_next
.global iz_plant_death
// 0x1f1a480 → 0x6a8174。x19 为死亡植物。先照常把 +0xa4 生命清零，再判断是否需要 IZ 结算。
// 棋盘指针和两个局次都必须一致。任一条件不满足时从 death_next 返回原死亡流程。
iz_plant_death:
    str wzr, [x19, #0xa4]
    require_iz 1f
    adrp x8, mode
    add x8, x8, :lo12:mode
    ldr x9, [x8, #0x1378]
    cmp x9, x16
    b.ne 1f
    // 先以 mode+0x1000 为基址，再偏移 0x3c0、0x3c4，得到两个相邻的 32 位局次。
    add x10, x8, #0x1000
    ldr w9, [x10, #0x3c0]
    ldr w10, [x10, #0x3c4]
    cmp w9, w10
    b.ne 1f
    // 保存原函数后续还要用的参数和返回地址，栈保持 16 字节对齐。
    // 调用 row_death(mode, plant, NULL, 2)。它从棋盘读余额、按实体查槽、结算后写回。
    stp x0, x1, [sp, #-32]!
    stp x2, x30, [sp, #16]
    mov x0, x8
    mov x1, x19
    mov x2, xzr
    mov w3, #2
    bl row_death
    ldp x2, x30, [sp, #16]
    ldp x0, x1, [sp], #32
1:
    b death_next
