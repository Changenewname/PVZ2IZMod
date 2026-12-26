/* 僵尸及植物更新、接触位登记与死亡结算分支。 */
/* ENTRY 仅声明入口名。下面设置的地址是代码段起点，两者有时不同。 */
ENTRY(iz7_zombie)
/* PT_LOAD 的 FLAGS(5) 允许读和执行，常量与代码在同一段。 */
PHDRS { code PT_LOAD FLAGS(5); }
SECTIONS {
    . = 0x6a8500;
    .text : { *(.text*) *(.rodata*) } :code
    /DISCARD/ : { *(.comment .note* .eh_frame* .llvm*) }
}
iz_board = 0x2df6000; /* 保存活动 IZ 棋盘指针的全局槽，空值表示没有可用棋盘。 */
mode = 0x2df6008; /* 本局状态区起点，包含余额、目标位、实体表、接口表和请求槽。 */
generation = 0x2df73cc; /* 新会话建立时递增的局次，防止棋盘地址复用造成跨局误判。 */
initialized_generation = 0x2df73c8; /* 初始化 mode 时记录的局次。须与 generation 相等。 */
director_ptr = 0x2d67d50; /* 游戏主对象指针槽，解引用后在 +0x808 取得当前棋盘。 */
resolve = 0xf2969c; /* 通过引擎弱引用系统解析关卡对象或类型对象，失效时返回空。 */
current = 0x172f4b8; /* 从游戏取得当前棋盘，供飞行接触模块检查。 */
dead = 0x1691c8c; /* 判断传入僵尸是否已死亡，排除尚未释放的实体。 */
original_zombie = 0x69bdb4; /* 先执行已有世界移植的僵尸更新回调，再判断飞行接触。 */
original_plant = 0x69ba7c; /* 先执行已有世界移植的植物更新回调，再消费接触标记。 */
register_resume = 0xf29d34; /* 写入目标位并清接触标记后的登记续接点。 */
credit = 0xf29ee8; /* 结算成功路径。按奖励类型增加阳光并合并胜利位图。 */
ignored = 0xf29f24; /* 无效死亡原因的返回点，沿用 w8 中的零奖励。 */
