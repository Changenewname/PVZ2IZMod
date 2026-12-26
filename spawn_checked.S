
.global spawn_checked
// 0x818d84 → 0x28e6f8c。x0 为棋盘，x1 为僵尸类型弱引用，x19 为 mode，w22 为行。
// 先检查棋盘 +0x3d0 所依赖的指针，再让 resolve 验证类型引用。保留原引用传给工厂。
spawn_checked:
    cbz x0, reject
    cbz x1, reject
    ldr x8, [x0, #0x3d0]
    cbz x8, reject
    stp x30, x1, [sp, #-16]!
    mov x0, x1
    bl resolve
    ldp x30, x1, [sp], #16
    cbz x0, reject
    // 从 mode 取棋盘和 +0x1358 生成回调。参数依次为棋盘、引用、行、标志 0、等级 -1。
    // BR 不覆盖 x30，工厂返回到原调用者。
    ldr x0, [x19, #0x1378]
    mov w2, w22
    mov w3, wzr
    mov w4, #-1
    ldr x9, [x19, #0x1358]
    br x9
// 失败统一返回空指针，try_place 因此拒绝扣费。
reject:
    mov x0, xzr
    ret
.global iz_position
// 0x818dcc → 0x28e6fd0。x20 为新僵尸，x1 指向三维位置。用游戏实际拼写 Ballon 查护甲。
// 保存位置与 x30。命中时把位置 +8 的高度设为 float 100.0，其位模式为 0x42c80000。
iz_position:
    stp x30, x1, [sp, #-16]!
    adrp x1, balloon_key
    add x1, x1, :lo12:balloon_key
    bl has_armor
    ldp x30, x1, [sp], #16
    tbz w0, #0, ground
    mov w8, #0x42c80000
    str w8, [x1, #8]
// 地面和飞行对象在此汇合。x0 恢复僵尸指针，再交回引擎设置完整坐标。
ground:
    mov x0, x20
    b set_position
