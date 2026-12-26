
.global goals_complete
// 0x818f24。x0 指向 mode，w0 返回 0 或 1。只比较五路完成位，不读取波次和剩余僵尸数。
goals_complete:
    ldrb w8, [x0, #4]
    cmp w8, #31              // 五路全部完成
    cset w0, eq
    ret
