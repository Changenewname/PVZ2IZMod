
.global iz_owned_bridge
// 0x1edbec8 → 0x6a8000。原按名字查询已经得到 x20 指向的类型对象，+32 为 ID。
// 无符号 b.hi 使 234 至 503 进入检查。503 由 lookup 拒绝。w19 保存本次查询结果。
// 在 IZ 直接查询独立池，仍回到 owned_finish 执行临时引用清理。
iz_owned_bridge:
    ldr w8, [x20, #32]
    sub w8, w8, #234
    cmp w8, #269
    b.hi 1f
    bl iz_here
    cbz w0, 1f
    mov x0, x20
    bl iz_lookup
    cmp x0, #0
    cset w19, ne
    b owned_finish
1:
    // 非本局或编号范围外时重放原本读取玩家列表的指令，返回 owned_resume。
    ldp x8, x9, [x19, #0x1c0]
    b owned_resume
.global iz_goal_grid
// 0xf29b44 → 0x6a8034。引擎先在合法格创建，再调用网格设置器同步位置。
// x22 是植物，w19 是目标列 -1，w20 是行。跳回 goal_done，避免只移动贴图而碰撞仍在第 0 列。
iz_goal_grid:
    mov x0, x22
    mov w1, w19
    mov w2, w20
    bl stock_grid
    b goal_done
