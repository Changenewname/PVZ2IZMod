/* 初始植物、允许负列、控制等级和常规阳光。 */
/* ENTRY 仅声明入口名。下面设置的地址是代码段起点，两者有时不同。 */
ENTRY(iz_initial_plant_hook)
/* PT_LOAD 的 FLAGS(5) 允许读和执行，常量与代码在同一段。 */
PHDRS { code PT_LOAD FLAGS(5); }
SECTIONS {
    . = 0xf294e8;
    .text : { *(.text*) *(.rodata*) } :code
    /DISCARD/ : { *(.comment .note* .eh_frame* .llvm*) }
}
iz_board = 0x2df6000; /* 保存活动 IZ 棋盘指针的全局槽，空值表示没有可用棋盘。 */
mode = 0x2df6008; /* 本局状态区起点，包含余额、目标位、实体表、接口表和请求槽。 */
generation = 0x2df73cc; /* 新会话建立时递增的局次，防止棋盘地址复用造成跨局误判。 */
initialized_generation = 0x2df73c8; /* 初始化 mode 时记录的局次。须与 generation 相等。 */
director_ptr = 0x2d67d50; /* 游戏主对象指针槽，解引用后在 +0x808 取得当前棋盘。 */
resolve = 0xf2969c; /* 通过引擎弱引用系统解析关卡对象或类型对象，失效时返回空。 */
iz_initial_plant = 0xf29acc; /* 创建并登记本局防守者，处理场外脑子的特殊落点。 */
stock_plant_b = 0x13c7648; /* 无 IZ 棋盘时使用的原初始植物创建函数。 */
original_initial_column_ok = 0xfcafd0; /* 正常列或获准的场外目标列继续创建的位置。 */
original_initial_column_rejected = 0xfcb0a4; /* 无效列回到原跳过逻辑的位置。 */
stock_initialize_plant = 0x1f167c8; /* 实际执行植物初始化。IZ 入口已清零两个等级输入。 */
original_sun_drop_next = 0x1479298; /* 普通模式恢复栈帧后继续常规阳光掉落。 */
