
.global credit
// 0xf29ee8。先读取奖励类别和目标位，再将目标位并入 mode+4，最后返回实际增加的阳光。
// 调用者已把负余额钳到零，因此余额与 0x7fffffff 异或等于有符号整数剩余容量。
credit:
    ldrb w8, [x9, #8]         // 产阳光植物和脑子为 1
    ldr w10, [x0]
    mov w11, #500
    // 写 w9 会同时清 x9 高 32 位。此后不能再把 x9 当作原槽指针解引用。
    ldrb w9, [x9, #9]         // 普通植物为 0，脑子为 1 << row
    ldrb w12, [x0, #4]
    cmp w8, #0
    mov w8, #150
    csel w8, w11, w8, ne
    eor w11, w10, #0x7fffffff // 余额以 INT32_MAX 封顶
    orr w9, w12, w9
    cmp w11, w8
    strb w9, [x0, #4]
    csel w8, w11, w8, lo
    add w9, w8, w10
    str w9, [x0]
    mov w0, w8
    ret
