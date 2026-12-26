
.global should_win
// 0x69c558 → 0xf29bcc。调用前保留世界更新。x0 为待判定棋盘。
// 非本局跳到 1 处使用原胜负函数。本局尚未初始化或已过期时跳到 2 处，明确返回未胜利。
should_win:
    adrp x8, iz_board
    ldr x8, [x8, :lo12:iz_board]
    cbz x8, 1f
    cmp x0, x8
    b.ne 1f
    // ADRP 取符号所在的页，:lo12: 取页内偏移。核对初始化局次和当前局次，防止重开时误用旧位图。
    adrp x8, initialized_generation
    adrp x9, generation
    ldr w8, [x8, :lo12:initialized_generation]
    ldr w9, [x9, :lo12:generation]
    cmp w8, w9
    b.ne 2f
    adrp x8, mode_board
    ldr x8, [x8, :lo12:mode_board]
    cmp x8, x0
    b.ne 2f
    adrp x0, mode
    add x0, x0, :lo12:mode
    b goals_complete
1:  b stock_win
2:  mov w0, wzr
    ret
