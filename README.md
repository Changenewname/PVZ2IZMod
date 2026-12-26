# IZ 模式源码导读

在 IZ-Fix7.py 所在目录执行。若移动了源码，请把 APK 和 Zig 路径改为实际路径。

~~~text
IZ 核心源码使用说明 · 国际版 ROW 1042 · ARM64 · Fix7

一、只想查看和导出源码
    在 Windows 安装 Python 3.12 后，双击同目录的“导出源码.cmd”。
    它在脚本旁生成 IZ-Fix7-源码 文件夹及同名 ZIP。已有同名输出时自动追加序号。
    也可在脚本所在文件夹打开 PowerShell，按需要执行下面任意一行。

    python .\IZ-Fix7.py --export
    python .\IZ-Fix7.py --zip
    python .\IZ-Fix7.py --export ".\我的源码" --zip ".\我的源码.zip"

    --out 与 --export 等效。省略路径时输出到脚本旁；手写的相对路径以当前工作目录为准。
    指定的目录或 ZIP 必须是新路径，以保护已编辑的文件。含空格的路径请加双引号。
    普通导出只使用 Python 标准库，无需 APK、OBB、编译器和模拟器。

二、导出了什么
    导出结果保留本脚本和双击入口，解压到新目录后也可以继续导出或编译核对。
    README.md 含本说明、代码段、跳转和外部符号索引。地址索引.csv 可用表格软件筛选。
    prepare.c 配合 pool.h 管理卡池。try_place.c 负责生成检查与扣费。
    iz7_zombie.c 处理腾空接触。大写 .S 是 ARM64 汇编，各段 .ld 是链接脚本。
    IZPOOL.json 和 reward500.json 是从本文件导出的可读数据，不能直接替换游戏 RTON。
    要保留修改，请改本文件中对应的 C、汇编或数据块后重新导出。
    直接编辑已导出的 .c 或 .S 不会同步回来，本脚本编译的是内嵌源码。

三、核对当前源码
    python .\IZ-Fix7.py
    python .\IZ-Fix7.py --apk "..\Worlds1042-IZ90-Fix7\PVZ2.apk"
    python .\IZ-Fix7.py --apk "..\Worlds1042-IZ90-Fix7\PVZ2.apk" --zig "..\renai-row-port\reverse-lanes\izm\.build\zig-wheel\ziglang\zig.exe"

    不带参数只检查内置数据和地址说明。--apk 只读检查 ARM64 库指纹、269 条卡片数据和 35 个入口。
    --zig 指向 Zig 0.15.2，临时编译 10 段。两项合用才逐字节核对编译结果。
    需要保留分段二进制时加 --export 新目录。ZIP 仅含源码和说明。改过逻辑后与原版 Fix7 有差异是可能的。
    执行时请在可写目录中运行。指纹不符请核对版本，不要将本文件地址套用到其它 SO。
    本工具不写入游戏、不签名、不启动游戏。它不含整个引擎，不能单独生成可安装 APK。

四、从哪里读
    选卡与放置    prepare → choose / lookup → use → place_at → try_place
    死亡与胜负    iz_plant_death → row_death → iz7_settle → credit → should_win → goals_complete
    飞行接触      iz7_zombie 标记本行 → iz7_plant 确认目标 → 引擎死亡流程
    数据与链接    POOL、SOLAR、MODULES、SYMBOLS、HOOKS。搜索十六进制地址或符号即可定位。
    以上是各阶段的阅读顺序。胜负由世界更新单独检查，credit 不直接调用 should_win。
~~~

## 怎样读 SO 的修改位置

这些名字来自本项目。表中的地址是 Fix7 ELF 的链接虚拟地址。运行时地址等于加载偏移加表中地址。
本库第一个可执行段的文件偏移和虚拟地址均从零开始，所以这些指令可直接按表中地址在库内比较。
包含 mode、session 等符号的可写段从虚拟地址 0x2ce7060、文件偏移 0x2ce6060 开始。
该段文件覆盖范围内的地址要减 0x1000 才能换算为文件偏移。不能把运行时指针当成 APK 内的字节位置。
对象字段如 Plant+0xa4 以单个实例为基址。SP 是当前栈指针。它们都与库内绝对符号分开计算。

### 三类地址如何配合

1. HOOKS 的左列是现有指令位置，右列是执行目标。B 保留原有返回地址，BL 将下一条指令地址放入 x30。
   例如 0x14e5080 的 BL 指向 0x6a070c，即 prepare。0x6a0000 是整段的起点，实际放的是 producer。
2. MODULES 描述一整段从何处开始、要核对多少字节、哪些 C 和汇编组成它。ENTRY 指定入口符号，
   不会把该函数移到段首。iz_plant_death 模块也是如此，段首为 iz_shovel_draw。
3. SYMBOLS 解释链接器从当前段外引用的函数、变量和续接点。续接点通常在函数中间，
   要保留原栈和寄存器约定，不能当作普通 C 函数独立调用。标为外部的逻辑由现有库提供。

### 跟一次放置和一次结算

- 点击卡片后，0x1d21754 转入事件桥，0xf294c8 调用 use。第 5 列第 2 行从零计数，格心为 (552,374)。
  place_at 读取余额并调用 try_place。spawn_checked 验证引用，iz_position 设置位置。成功才写回扣费后的余额。
- 死亡事件由 row_death 读入余额并按实体查找记录。啃食与通用死亡可能先后到达，先到者清空槽内的实体标识。
  credit 只增加一次奖励并合并目标位。普通植物的目标位为 0，五个脑子的目标位依次为 1、2、4、8、16。
  0x14f1e70 经过世界更新后由 0x69c558 转入 should_win。五位均为 1 才胜利。
- 旧的脑子免伤逻辑不在这里。攻击能否命中场外格仍取决于引擎选目标和碰撞。腾空判定按高度执行，
  不区分飞行和短暂跳跃。静态一致性校验不能替代实机测试。

### 汇编速查

x0 至 x7 常传递参数，w0 表示 x0 的低 32 位。写入 w 寄存器还会清除对应 x 寄存器的高半部。
LDR 和 STR 读写内存，带 B 后缀时只读写一字节。STP 和 LDP 成对保存和恢复寄存器。
ADRP 先定位 4 KiB 页，:lo12: 取目标的页内偏移。CBZ 和 CBNZ 按零与非零分支。
CMP 更新条件标志，EQ 表示相等，HI 和 HS 分别表示无符号大于和大于等于。
同一个地址可能既是本段的目标，又是另一段的外部符号。查找时同时看模块名和用途。

## 十个代码段

| 段首地址 | 文件主名 | 字节数 | 用途 |
|---|---|---:|---|
| 0x6a0000 | prepare | 22004 | 从 producer 开始，包含选卡、解析、卡片展示、世界名与两张常量表。 |
| 0x6a8000 | iz_owned_bridge | 72 | 按名称判断拥有状态和修正脑子网格位置。 |
| 0x6a8100 | iz_plant_death | 236 | 从 iz_shovel_draw 开始，包含禁铲和通用死亡入口。 |
| 0x6a8500 | iz7_zombie | 576 | 僵尸及植物更新、接触位登记与死亡结算分支。 |
| 0x28e6f8c | spawn_checked | 108 | 有效性检查与生成定位。 |
| 0xf294e8 | iz_initial_plant_hook | 172 | 初始植物、允许负列、控制等级和常规阳光。 |
| 0xf29d38 | try_place | 264 | 放置条件判断、实际生成和扣费。 |
| 0xf29ee8 | credit | 68 | 合并目标行位、计算实际增加的阳光。 |
| 0xf29bcc | should_win | 84 | 区分 IZ 与普通关卡，拦截过期会话。 |
| 0x818f24 | goals_complete | 16 | 判断五路位图是否为 31。 |

## 跳转入口

| 位置 | 指令 | 目标 | 函数 | 用途 |
|---|---|---|---|---|
| 0x14e5080 | BL | 0x6a070c | prepare | 初始化棋盘时按 Description 选择卡池并保存当前局次。 |
| 0x2aa7ce0 | B | 0x6a0e14 | match_map | 比较世界名，保留六个移植世界并识别 iz。 |
| 0x13036e4 | BL | 0x6a0ce0 | choose | 构造候选卡时，仅放行本局可用的僵尸卡。 |
| 0x16c4b94 | B | 0x6a0c30 | visible | 第一个可见性查询，隐藏目标及非本局僵尸卡。 |
| 0x16c4ee0 | B | 0x6a0c88 | viewer | 第二个展示入口独立保留自己的普通植物回退地址。 |
| 0x1edbec8 | B | 0x6a8000 | iz_owned_bridge | 由名称解析类型后改查僵尸池，避开植物存档的拥有列表。 |
| 0xf6c534 | BL | 0x6a0be0 | owned | 从 x19+0x20 取类型编号，结果存入 w21。 |
| 0x1220dc0 | BL | 0x6a0be0 | owned | 从 x20+0x20 取编号，w20 低位决定是否转到 0x1221024。 |
| 0x122123c | BL | 0x6a0be0 | owned | 从 x19+0x20 取编号，w19 低位决定是否转到 0x1221390。 |
| 0x130a84c | BL | 0x6a0be0 | owned | 从 x23+0x20 取编号，w0 低位决定是否转到 0x130a868。 |
| 0x16c4f50 | B | 0x6a0a94 | price | 读取本局卡价，普通对象继续走等级费用。 |
| 0x1ff3320 | BL | 0x6a0e98 | packet_level_flag | 对 iz_ 类型取基础属性，避免查不存在的植物等级数据。 |
| 0x1d21510 | B | 0xf29458 | seed_event | 外部事件桥。IZ 保留卡片动作，跳过仅适用于植物的检查。 |
| 0x1d21754 | B | 0xf29498 | seed_bridge | 外部放置桥。整理坐标、引用并将返回码 2 转换为放置成功。 |
| 0xf294c8 | BL | 0x6a0d14 | use | 从放置桥传入列、行和卡片弱引用，转发一笔生成请求。 |
| 0x818d30 | BL | 0xf29d38 | try_place | 格心已换算为行列，检查余额、重入和空闲实体槽。 |
| 0x818d84 | BL | 0x28e6f8c | spawn_checked | 在创建前核实棋盘和僵尸类型弱引用。 |
| 0x818dcc | BL | 0x28e6fd0 | iz_position | 新实体定位前检查气球护甲并设置高度。 |
| 0xfcafcc | B | 0xf294f8 | iz_initial_column_hook | 额外允许本局初始植物使用第 -1 列。 |
| 0xfcb008 | BL | 0xf294e8 | iz_initial_plant_hook | 根据 IZ 棋盘标志选择初始植物的创建路径。 |
| 0x13c7584 | BL | 0xf29534 | iz_plant_level_hook | 只在本局将等级相关参数归零。 |
| 0xf29b04 | BL | 0x6a0000 | producer | 按类型名分类，供植物登记时记录奖励类别。 |
| 0xf29b44 | B | 0x6a8034 | iz_goal_grid | 把已创建的脑子移回逻辑列 -1。 |
| 0xf29b80 | B | 0x6a8164 | iz_no_dig | 登记时写防铲标志，保留奖励分类参数。 |
| 0xf29d30 | B | 0x6a86fc | iz7_register | 写目标行位，清除本槽残余的接触标记。 |
| 0x1479294 | B | 0xf29564 | iz_sun_drop_hook | 中止本局的常规产阳光回调。 |
| 0x206050c | B | 0x6a8100 | iz_shovel_draw | 禁止绘制本局铲子。 |
| 0x2060668 | B | 0x6a8130 | iz_shovel_input | 禁止响应本局铲子输入。 |
| 0x16913f0 | BL | 0x6a8500 | iz7_zombie | 僵尸更新后记录腾空单位接触的目标行。 |
| 0x1f1b108 | BL | 0x6a8648 | iz7_plant | 初始目标更新时按身份消费对应行的接触标记。 |
| 0x16a3acc | B | 0xf295a4 | bite_hook | 外部啃食桥。比较攻击前后生命，致死时以原因 1 通知。 |
| 0x1f1a480 | B | 0x6a8174 | iz_plant_death | 植物进入死亡流程时以原因 2 通知，涵盖非啃食攻击。 |
| 0xf29eb4 | B | 0x6a8708 | iz7_settle | 共用实体槽先清再奖，防止同一次死亡重复计入。 |
| 0x14f1e70 | BL | 0x69c160 | world_step | 保留已有世界更新逻辑。其尾部再转入胜负判断。 |
| 0x69c558 | B | 0xf29bcc | should_win | IZ 检查五路目标，其余棋盘交还游戏。 |

## 链接符号和内置数据

| 地址 | 符号 | 用途 |
|---|---|---|
| 0x69ba7c | original_plant | 先执行已有世界移植的植物更新回调，再消费接触标记。 |
| 0x69bdb4 | original_zombie | 先执行已有世界移植的僵尸更新回调，再判断飞行接触。 |
| 0x6a0adc | iz_here | 指向 prepare.c 的 here，为按名查卡桥确认本局。 |
| 0x6a0b30 | iz_lookup | 指向 prepare.c 的 lookup，同时核对描述对象的 ID 和名称。 |
| 0x6a0fcc | solar | 产阳光植物内部名表。 |
| 0x6a129c | defaults | 269 条默认卡片，读取卡池失败时使用。 |
| 0x818b6c | row_death | 核对棋盘、同步阳光、查找死亡实体并结算，实际有奖励时回写余额。 |
| 0x818c20 | place_at | 验证活动棋盘及坐标，读余额，调用 try_place，成功后把余额写回棋盘。 |
| 0x818f24 | goals_complete | 检查 mode + 4 处的五位目标掩码是否等于 31。 |
| 0xf29684 | string_data | 解读本版 C++ 字符串的短串和长串布局，取字符首地址。 |
| 0xf2969c | resolve | 通过引擎弱引用系统解析关卡对象或类型对象，失效时返回空。 |
| 0xf2979c | old_cost | 卡片未被当前 IZ 识别时使用既有价格和等级逻辑。 |
| 0xf29808 | active | 选卡模块调用的棋盘检查函数，核对 iz_board 与游戏当前棋盘。 |
| 0xf298f0 | old_place | 不是本局时将坐标和卡片引用交还给既有放置处理器。 |
| 0xf299ec | init_mode | 按局次初始化放置器、实体表和棋盘回调，同一局重复调用保留进度。 |
| 0xf29acc | iz_initial_plant | 创建并登记本局防守者，处理场外脑子的特殊落点。 |
| 0xf29b74 | goal_done | 移动脑子后回到初始植物登记流程，跳过旧的显示位置调整。 |
| 0xf29b84 | plant_next | 写防铲标志并恢复奖励类别后，继续传递登记参数。 |
| 0xf29d34 | register_resume | 写入目标位并清接触标记后的登记续接点。 |
| 0xf29ee8 | credit | 结算成功路径。按奖励类型增加阳光并合并胜利位图。 |
| 0xf29f24 | ignored | 无效死亡原因的返回点，沿用 w8 中的零奖励。 |
| 0xfb2398 | set_position | 将最终三维位置交给游戏的实体定位函数。 |
| 0xfcafd0 | original_initial_column_ok | 正常列或获准的场外目标列继续创建的位置。 |
| 0xfcb0a4 | original_initial_column_rejected | 无效列回到原跳过逻辑的位置。 |
| 0x13c7648 | stock_plant_b | 无 IZ 棋盘时使用的原初始植物创建函数。 |
| 0x1479298 | original_sun_drop_next | 普通模式恢复栈帧后继续常规阳光掉落。 |
| 0x14e0fd4 | stock_win | 非本局交回原有胜负函数，不改变普通关卡规则。 |
| 0x14e50b8 | stock_setup | 新卡池准备完成后继续执行游戏棋盘初始化。 |
| 0x1691c8c | dead | 判断传入僵尸是否已死亡，排除尚未释放的实体。 |
| 0x1692dd4 | has_armor | 查询新僵尸是否具有指定护甲，返回值最低位代表命中。 |
| 0x16c4b98 | resume_visible | 重放普通可见性函数首条指令后的续接点。 |
| 0x16c4ee4 | resume_view | 重放第二个展示函数首条指令后的续接点。 |
| 0x172f4b8 | current | 从游戏取得当前棋盘，供飞行接触模块检查。 |
| 0x1edbecc | owned_resume | 普通对象读取玩家列表后继续原有拥有状态查询。 |
| 0x1edbf0c | owned_finish | 按名字查卡已有结果，进入原函数的引用清理与返回部分。 |
| 0x1f167c8 | stock_initialize_plant | 实际执行植物初始化。IZ 入口已清零两个等级输入。 |
| 0x1f177d8 | stock_grid | 植物网格设置函数。传入植物、列和行，同步场外目标逻辑位置。 |
| 0x1f1a484 | death_next | 保存的参数已还原，继续执行原植物死亡逻辑。 |
| 0x2060510 | stock_draw_next | 普通模式恢复铲子绘制函数栈帧后继续的位置。 |
| 0x206066c | stock_input_next | 普通模式恢复铲子输入函数栈帧后继续的位置。 |
| 0x21347ec | old_owned | 普通植物按整数编号查询拥有状态的原入口。 |
| 0x2147cf8 | stock_level_flag | 普通类型的属性等级查询，保留原有返回约定。 |
| 0x220bb54 | load_file | 通过文件服务打开游戏内路径并填充缓冲，返回值最低位表示成功。 |
| 0x226bdec | buf_new | 初始化文件服务所需的缓冲对象。 |
| 0x226be0c | buf_free | 释放缓冲对象，之后不得使用 buf_data 返回的地址。 |
| 0x226c1e8 | buf_size | 返回缓冲中的有效字节数，用于限制解析游标。 |
| 0x226db48 | buf_data | 返回文件内容的只读起点，生命周期受缓冲对象约束。 |
| 0x28e67ec | find_type | 按内部僵尸名取得生成所需的类型引用，查不到时拒绝放置。 |
| 0x28e6e60 | old_setup | 不是本版自选标记时沿用既有棋盘识别与初始化路径。 |
| 0x2aa7f14 | balloon_key | 保存本版护甲键 Ballon 的短字符串对象，拼写须与游戏完全一致。 |
| 0x2d67d50 | director_ptr | 游戏主对象指针槽，解引用后在 +0x808 取得当前棋盘。 |
| 0x2d7aee8 | files | 游戏文件服务指针槽，读取 packages/izpool.rton 时使用。 |
| 0x2df6000 | iz_board | 保存活动 IZ 棋盘指针的全局槽，空值表示没有可用棋盘。 |
| 0x2df6008 | mode | 本局状态区起点，包含余额、目标位、实体表、接口表和请求槽。 |
| 0x2df7380 | mode_board | mode + 0x1378，放置器初始化时绑定的棋盘指针。 |
| 0x2df73c8 | initialized_generation | 初始化 mode 时记录的局次。须与 generation 相等。 |
| 0x2df73cc | generation | 新会话建立时递增的局次，防止棋盘地址复用造成跨局误判。 |
| 0x2df73d8 | legacy | 旧开局阳光开关。新关卡写零，保留关卡配置的初始阳光。 |
| 0x2df73dc | first_column | 从关卡标记取出的最低可放置列，当前支持 5 和 6。 |
| 0x2df7800 | old_count | 既有固定卡组的计数，新卡池接管时清零，避免加载旧映射。 |
| 0x2e09000 | session | 当前选卡会话的可写区，保存棋盘、局次、数量和按 ID 排列的卡池。 |
