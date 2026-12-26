/* 有效性检查与生成定位。 */
/* ENTRY 仅声明入口名。下面设置的地址是代码段起点，两者有时不同。 */
ENTRY(spawn_checked)
/* PT_LOAD 的 FLAGS(5) 允许读和执行，常量与代码在同一段。 */
PHDRS { code PT_LOAD FLAGS(5); }
SECTIONS {
    . = 0x28e6f8c;
    .text : { *(.text*) *(.rodata*) } :code
    /DISCARD/ : { *(.comment .note* .eh_frame* .llvm*) }
}
iz_board = 0x2df6000; /* 保存活动 IZ 棋盘指针的全局槽，空值表示没有可用棋盘。 */
mode = 0x2df6008; /* 本局状态区起点，包含余额、目标位、实体表、接口表和请求槽。 */
generation = 0x2df73cc; /* 新会话建立时递增的局次，防止棋盘地址复用造成跨局误判。 */
initialized_generation = 0x2df73c8; /* 初始化 mode 时记录的局次。须与 generation 相等。 */
director_ptr = 0x2d67d50; /* 游戏主对象指针槽，解引用后在 +0x808 取得当前棋盘。 */
resolve = 0xf2969c; /* 通过引擎弱引用系统解析关卡对象或类型对象，失效时返回空。 */
balloon_key = 0x2aa7f14; /* 保存本版护甲键 Ballon 的短字符串对象，拼写须与游戏完全一致。 */
has_armor = 0x1692dd4; /* 查询新僵尸是否具有指定护甲，返回值最低位代表命中。 */
set_position = 0xfb2398; /* 将最终三维位置交给游戏的实体定位函数。 */
