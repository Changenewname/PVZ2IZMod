
.global match_map
// 0x2aa7ce0 → 0x6a0e14。x0 指向短字符串对象，x11 遍历下方世界名表。
// 结果保存在比较标志 Z 中。匹配时 Z=1，未命中时 Z=0，调用方读取标志而非 w0。
match_map:
    adr x11, maps
    ldrb w12, [x0]
    mov x13, #0
// 每项的首字节是字符数乘二。先比较编码长度，右移一位取实际字符数。
next:
    ldrb w14, [x11], #1
    cbz w14, miss
    cmp w12, w14
    lsr w14, w14, #1
    b.ne skip
    mov x13, #0
// x13 是零基字符下标，x0 所指对象的首字节已存长度，所以读取字符前先加一。
bytes:
    ldrb w15, [x11, x13]
    add x13, x13, #1
    ldrb w16, [x0, x13]
    cmp w15, w16
    b.ne skip
    cmp x13, x14
    b.ne bytes
    ret
// 跳过本项的全部字符，从下一项长度字节重新比较。
skip:
    add x11, x11, x14
    b next
// x11 是非零表地址。与零比较明确清除 Z 标志。
miss:
    cmp xzr, x11
    ret
// 0x6a0e68。长度使用八进制字节，末尾零表示结束。保留原有六个世界并加入 iz。
maps:
    .ascii "\012renai\014kongfu\016skycity\012steam\020atlantis\016classic\004iz\000"
.balign 4
.global packet_level_flag
// 0x1ff3320 → 0x6a0e98。此调用点 x23 等于 PlantType+0x88。减 104 得 +0x20 的 ID，减 128 得 +8 的名称。
// 先用无符号范围排除 234 至 503 以外的对象。短字符串内联在 +1，长字符串的地址在 +16。
// 105、122、95 是 i、z、_ 的字节值。匹配后返回 0 使用基础属性，其余对象走原等级判断。
packet_level_flag:
    ldur w8, [x23, #-104]
    sub w8, w8, #234
    cmp w8, #270
    b.hs 3f
    sub x9, x23, #128
    ldrb w8, [x9]
    tbz w8, #0, 1f
    ldr x9, [x9, #16]
    cbz x9, 3f
    b 2f
1:
    add x9, x9, #1
2:
    ldrb w8, [x9]
    cmp w8, #105
    b.ne 3f
    ldrb w8, [x9, #1]
    cmp w8, #122
    b.ne 3f
    ldrb w8, [x9, #2]
    cmp w8, #95
    b.ne 3f
    mov w0, wzr
    ret
3:
    b stock_level_flag
.global old_visible
// 0x6a0ef4。恢复原可见性函数开头保存帧指针和返回地址的指令，再从 0x16c4b98 继续。
old_visible:
    stp x29, x30, [sp, #-32]!
    b resume_visible
.global old_view
// 0x6a0efc。第二个展示入口使用相同的栈保存方式，续接地址为 0x16c4ee4。
old_view:
    stp x29, x30, [sp, #-32]!
    b resume_view
