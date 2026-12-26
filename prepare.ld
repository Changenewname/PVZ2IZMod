/* 从 producer 开始，包含选卡、解析、卡片展示、世界名与两张常量表。 */
/* ENTRY 仅声明入口名。下面设置的地址是代码段起点，两者有时不同。 */
ENTRY(prepare)
/* PT_LOAD 的 FLAGS(5) 允许读和执行，常量与代码在同一段。 */
PHDRS { code PT_LOAD FLAGS(5); }
SECTIONS {
    . = 0x6a0000;
    .text : { *(.text*) *(.rodata*) } :code
    /DISCARD/ : { *(.comment .note* .eh_frame* .llvm*) }
}
iz_board = 0x2df6000; /* 保存活动 IZ 棋盘指针的全局槽，空值表示没有可用棋盘。 */
mode = 0x2df6008; /* 本局状态区起点，包含余额、目标位、实体表、接口表和请求槽。 */
generation = 0x2df73cc; /* 新会话建立时递增的局次，防止棋盘地址复用造成跨局误判。 */
initialized_generation = 0x2df73c8; /* 初始化 mode 时记录的局次。须与 generation 相等。 */
director_ptr = 0x2d67d50; /* 游戏主对象指针槽，解引用后在 +0x808 取得当前棋盘。 */
resolve = 0xf2969c; /* 通过引擎弱引用系统解析关卡对象或类型对象，失效时返回空。 */
session = 0x2e09000; /* 当前选卡会话的可写区，保存棋盘、局次、数量和按 ID 排列的卡池。 */
files = 0x2d7aee8; /* 游戏文件服务指针槽，读取 packages/izpool.rton 时使用。 */
legacy = 0x2df73d8; /* 旧开局阳光开关。新关卡写零，保留关卡配置的初始阳光。 */
first_column = 0x2df73dc; /* 从关卡标记取出的最低可放置列，当前支持 5 和 6。 */
old_count = 0x2df7800; /* 既有固定卡组的计数，新卡池接管时清零，避免加载旧映射。 */
string_data = 0xf29684; /* 解读本版 C++ 字符串的短串和长串布局，取字符首地址。 */
old_setup = 0x28e6e60; /* 不是本版自选标记时沿用既有棋盘识别与初始化路径。 */
stock_setup = 0x14e50b8; /* 新卡池准备完成后继续执行游戏棋盘初始化。 */
old_cost = 0xf2979c; /* 卡片未被当前 IZ 识别时使用既有价格和等级逻辑。 */
old_place = 0xf298f0; /* 不是本局时将坐标和卡片引用交还给既有放置处理器。 */
old_owned = 0x21347ec; /* 普通植物按整数编号查询拥有状态的原入口。 */
active = 0xf29808; /* 选卡模块调用的棋盘检查函数，核对 iz_board 与游戏当前棋盘。 */
init_mode = 0xf299ec; /* 按局次初始化放置器、实体表和棋盘回调，同一局重复调用保留进度。 */
find_type = 0x28e67ec; /* 按内部僵尸名取得生成所需的类型引用，查不到时拒绝放置。 */
place_at = 0x818c20; /* 验证活动棋盘及坐标，读余额，调用 try_place，成功后把余额写回棋盘。 */
buf_new = 0x226bdec; /* 初始化文件服务所需的缓冲对象。 */
buf_free = 0x226be0c; /* 释放缓冲对象，之后不得使用 buf_data 返回的地址。 */
buf_size = 0x226c1e8; /* 返回缓冲中的有效字节数，用于限制解析游标。 */
buf_data = 0x226db48; /* 返回文件内容的只读起点，生命周期受缓冲对象约束。 */
load_file = 0x220bb54; /* 通过文件服务打开游戏内路径并填充缓冲，返回值最低位表示成功。 */
resume_visible = 0x16c4b98; /* 重放普通可见性函数首条指令后的续接点。 */
resume_view = 0x16c4ee4; /* 重放第二个展示函数首条指令后的续接点。 */
stock_level_flag = 0x2147cf8; /* 普通类型的属性等级查询，保留原有返回约定。 */
