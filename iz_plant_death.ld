/* 从 iz_shovel_draw 开始，包含禁铲和通用死亡入口。 */
/* ENTRY 仅声明入口名。下面设置的地址是代码段起点，两者有时不同。 */
ENTRY(iz_plant_death)
/* PT_LOAD 的 FLAGS(5) 允许读和执行，常量与代码在同一段。 */
PHDRS { code PT_LOAD FLAGS(5); }
SECTIONS {
    . = 0x6a8100;
    .text : { *(.text*) *(.rodata*) } :code
    /DISCARD/ : { *(.comment .note* .eh_frame* .llvm*) }
}
iz_board = 0x2df6000; /* 保存活动 IZ 棋盘指针的全局槽，空值表示没有可用棋盘。 */
mode = 0x2df6008; /* 本局状态区起点，包含余额、目标位、实体表、接口表和请求槽。 */
generation = 0x2df73cc; /* 新会话建立时递增的局次，防止棋盘地址复用造成跨局误判。 */
initialized_generation = 0x2df73c8; /* 初始化 mode 时记录的局次。须与 generation 相等。 */
director_ptr = 0x2d67d50; /* 游戏主对象指针槽，解引用后在 +0x808 取得当前棋盘。 */
resolve = 0xf2969c; /* 通过引擎弱引用系统解析关卡对象或类型对象，失效时返回空。 */
stock_draw_next = 0x2060510; /* 普通模式恢复铲子绘制函数栈帧后继续的位置。 */
stock_input_next = 0x206066c; /* 普通模式恢复铲子输入函数栈帧后继续的位置。 */
plant_next = 0xf29b84; /* 写防铲标志并恢复奖励类别后，继续传递登记参数。 */
row_death = 0x818b6c; /* 核对棋盘、同步阳光、查找死亡实体并结算，实际有奖励时回写余额。 */
death_next = 0x1f1a484; /* 保存的参数已还原，继续执行原植物死亡逻辑。 */
