/* 按名称判断拥有状态和修正脑子网格位置。 */
/* ENTRY 仅声明入口名。下面设置的地址是代码段起点，两者有时不同。 */
ENTRY(iz_owned_bridge)
/* PT_LOAD 的 FLAGS(5) 允许读和执行，常量与代码在同一段。 */
PHDRS { code PT_LOAD FLAGS(5); }
SECTIONS {
    . = 0x6a8000;
    .text : { *(.text*) *(.rodata*) } :code
    /DISCARD/ : { *(.comment .note* .eh_frame* .llvm*) }
}
iz_board = 0x2df6000; /* 保存活动 IZ 棋盘指针的全局槽，空值表示没有可用棋盘。 */
mode = 0x2df6008; /* 本局状态区起点，包含余额、目标位、实体表、接口表和请求槽。 */
generation = 0x2df73cc; /* 新会话建立时递增的局次，防止棋盘地址复用造成跨局误判。 */
initialized_generation = 0x2df73c8; /* 初始化 mode 时记录的局次。须与 generation 相等。 */
director_ptr = 0x2d67d50; /* 游戏主对象指针槽，解引用后在 +0x808 取得当前棋盘。 */
resolve = 0xf2969c; /* 通过引擎弱引用系统解析关卡对象或类型对象，失效时返回空。 */
iz_here = 0x6a0adc; /* 指向 prepare.c 的 here，为按名查卡桥确认本局。 */
iz_lookup = 0x6a0b30; /* 指向 prepare.c 的 lookup，同时核对描述对象的 ID 和名称。 */
owned_finish = 0x1edbf0c; /* 按名字查卡已有结果，进入原函数的引用清理与返回部分。 */
owned_resume = 0x1edbecc; /* 普通对象读取玩家列表后继续原有拥有状态查询。 */
stock_grid = 0x1f177d8; /* 植物网格设置函数。传入植物、列和行，同步场外目标逻辑位置。 */
goal_done = 0xf29b74; /* 移动脑子后回到初始植物登记流程，跳过旧的显示位置调整。 */
