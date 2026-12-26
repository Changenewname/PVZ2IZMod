
// iz7_zombie.S · 与同名 C 文件链接到同一段。以下两处都是函数中途的分支，依赖原有寄存器。
.global iz7_register, iz7_settle
// 0xf29d30 → 0x6a86fc。x9 指向本格记录。重放被替换的行位写入，并清除上次占用留下的接触标记。
// w10 对普通植物为 0，对脑子为 1 左移行号。跳回 0xf29d34 继续完成登记。
iz7_register:
    strb w10, [x9, #9]
    strb wzr, [x9, #10]
    b register_resume
// 0xf29eb4 → 0x6a8708。x0 为 mode，x9 为已按实体找到的槽，w3 为原因。
// 原逻辑在分支前已令 w8 为 0。无关原因跳到 ignored，返回零且不占用奖励。
iz7_settle:
    // 1 为致死啃食，2 为统一死亡通知。先清实体再计分，双回调只奖励一次。
    cmp w3, #1
    b.eq 1f
    cmp w3, #2
    b.eq 1f
    b ignored
1:  str xzr, [x9]
    strb wzr, [x9, #10]
    // 保留 +8 和 +9 供 credit 读取。第二次死亡通知按实体查找时已匹配不到这个槽。
    b credit
