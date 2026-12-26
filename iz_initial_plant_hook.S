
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

.global iz_initial_plant_hook
// 0xfcb008 → 0xf294e8。无 IZ 棋盘时调用原创建函数，否则进入带初始植物登记的入口。
iz_initial_plant_hook:
    adrp x16, iz_board
    ldr x16, [x16, :lo12:iz_board]
    cbnz x16, iz_initial_plant
    b stock_plant_b
.global iz_initial_column_hook
// 0xfcafcc → 0xf294f8。第一条指令沿用原比较留下的条件标志。正常列直接放行。
// 其余情况用 cmn 检查 w8 是否等于 -1，仅对活动 IZ 棋盘开放这一列。
iz_initial_column_hook:
    b.hi 1f
    b original_initial_column_ok
1:
    cmn w8, #1
    b.ne 2f
    require_iz 2f
    b original_initial_column_ok
2:
    b original_initial_column_rejected
.global iz_plant_level_hook
// 0x13c7584 → 0xf29534。在 IZ 清零原初始化函数的两个等级相关输入，配合关卡基础等级 1。
// 未修改玩家存档，非本局原样传递参数。
iz_plant_level_hook:
    require_iz 1f
    mov w5, wzr
    mov w6, wzr
1:
    b stock_initialize_plant
.global iz_sun_drop_hook
// 0x1479294 → 0xf29564。活动棋盘直接返回，关闭这条常规产阳光路径。
// credit 独立更新余额，不经过这里。非 IZ 重放分配 0x120 字节栈帧的指令。
iz_sun_drop_hook:
    require_iz 1f
    ret
1:
    sub sp, sp, #0x120
    b original_sun_drop_next
