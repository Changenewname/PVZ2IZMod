
// prepare.c · 选卡和放置分发。段首是 producer，prepare 实际入口为 0x6a070c。
// 每个 API 名通过 prepare.ld 绑定，链接地址针对 ROW 1042 Fix7。所有对象偏移均以字节计。
#include "pool.h"
typedef unsigned char byte;
typedef unsigned u32;
// 单条记录为名称区 60 字节和价格 4 字节。空名称表示这张卡本局不可用。
// Session 保存棋盘指针、局次、有效卡数以及按注册 ID 索引的记录。局次用于识别重开。
typedef struct { char zombie[60]; unsigned price; } Entry;
typedef struct { void *board; unsigned gen, n; Entry items[CAP]; } Session;
_Static_assert(sizeof(Entry) == 64 && sizeof(Session) <= 0x8000, "card ABI");

// 这些是已有库提供的变量和函数。hidden 让链接器直接解析本地符号。
// mode 指向状态本身，iz_board 是一个保存棋盘地址的变量，两者的寻址层数不同。
#define API extern __attribute__((visibility("hidden")))
API Session session;
API void *iz_board, *files;
API unsigned generation, legacy, first_column, old_count;
API byte mode[];
API void *resolve(void *);
API const char *string_data(void *);
API void old_setup(void *), stock_setup(void *);
API int old_cost(void *, int), old_place(int, int, void *);
API int old_owned(unsigned), old_visible(void *), old_view(void *);
API int active(void);
API void init_mode(void);
API void *find_type(const char *);
API int place_at(void *, int, float, float);
API void buf_new(void *), buf_free(void *);
API int load_file(void *, void *, void *, int);
API const byte *buf_data(void *);
API unsigned buf_size(void *);

// 比较两个以零结束的内部标识，区分大小写。任一地址为空即不匹配。
// 此函数可能内联，不能假定每个 C 辅助函数都有独立的 SO 入口。
static int same(const char *a, const char *b) {
    if (!a || !b) return 0;
    while (*a && *a == *b) { ++a; ++b; }
    return *a == *b;
}

// 0x6a0000。初始植物登记时返回奖励类别。iz_goal 和 solar 表中的名字返回 1。
// 返回值存在每格记录的 +8 处。死亡时 credit 据此选择 500 或 150，这里不发阳光。
int producer(const char *key) {
    if (same(key, "iz_goal")) return 1;
    for (unsigned i = 0; i < sizeof solar / sizeof *solar; ++i)
        if (same(key, solar[i])) return 1;
    return 0;
}

// 只读 IZPOOL 使用的 RTON 子集。字典指向带长度前缀的字符串。
typedef struct {
    const byte *p, *end, *dict[CAP + 8];
    unsigned n;
} Reader;

// 取一个字节并前移游标。到达 end 时返回 256，避免与有效的 0xff 结束标签混淆。
static unsigned get(Reader *r) {
    return r->p >= r->end ? 256 : *r->p++;
}

// 每字节低 7 位存数据，最高位表示后面还有字节。最多读 4 个字节。
// 截断或超出本解析器支持的长度时返回无符号全 1，由调用处的上限检查拒绝。
static unsigned number(Reader *r) {
    unsigned n = 0;
    for (unsigned shift = 0; shift < 28; shift += 7) {
        unsigned b = get(r);
        if (b == 256) break;
        n |= (b & 127) << shift;
        if (b < 128) return n;
    }
    return ~0u;
}

// 0x6a0688。只接受卡池里用到的非负整数写法。0x21 表示 0，0x24 和 0x28 后接变长数。
static unsigned integer(Reader *r) {
    unsigned tag = get(r);
    if (tag == 0x21) return 0;
    return tag == 0x24 || tag == 0x28 ? number(r) : ~0u;
}

// 0x6a0564。读一个键并精确比对。0x90 新建字典项，0x91 引用字典，0x81 不入字典。
// p[0] 为长度，字符从 p[1] 开始。尝试失败会消耗输入，换另一个字段前需恢复游标和字典大小。
static int match(Reader *r, const char *key) {
    unsigned tag = get(r);
    const byte *p;
    if (tag == 0x91) {
        unsigned id = number(r);
        if (id >= r->n) return 0;
        p = r->dict[id];
    } else {
        if (tag != 0x90 && tag != 0x81) return 0;
        p = r->p;
        if (tag == 0x90) {
            if (r->n >= CAP + 8) return 0;
            r->dict[r->n++] = p;
        }
        unsigned n = get(r);
        if (n > 59 || n > (unsigned)(r->end - r->p)) return 0;
        r->p += n;
    }
    for (unsigned i = 0; i < p[0]; ++i)
        if (!key[i] || key[i] != p[i + 1]) return 0;
    return !key[p[0]];
}

// 0x6a00b0。解析单个 IZPOOL，成功返回 1，失败返回 0。调用前 prepare 已清空每个卡槽。
// 只接受版本 1、1 至 269 项、总长 30 至 16384 字节的指定结构。失败后由调用方整表覆盖，
// 不会把只读了一半的记录交给选卡器。此函数只适用于这类卡池文件。
int parse(const byte *data, unsigned size) {
    if (!data || size < 30 || size > 16384) return 0;
    Reader r;
    r.p = data;
    r.end = data + size;
    r.n = 0;
    if (get(&r) != 'R' || get(&r) != 'T' || get(&r) != 'O' || get(&r) != 'N' ||
        get(&r) != 1 || get(&r) || get(&r) || get(&r)) return 0;
    // 头部的 4 字节版本与对象的 version 字段分别检查。0x86 / 0xfd 表示带元素数量的数组。
    if (!match(&r, "version") || integer(&r) != 1 || !match(&r, "Zombies") ||
        get(&r) != 0x86 || get(&r) != 0xfd) return 0;
    unsigned count = number(&r);
    if (!count || count > CAP) return 0;

    for (unsigned i = 0; i < count; ++i) {
        if (get(&r) != 0x85) return 0;
        // 每项必须恰有两个字段。位 0 标记价格，位 1 标记类型。两个字段顺序可互换。
        int fields = 0;
        char key[60];
        unsigned cost = 0;
        for (unsigned j = 0; j < 2; ++j) {
            const byte *start = r.p;
            unsigned saved = r.n;
            if (match(&r, "SunCost")) {
                fields |= 1;
                cost = integer(&r);
                if (cost > 9990) return 0;
            } else {
                // 刚才按 SunCost 试读失败。恢复这次试读的副作用，再按 ZombieType 读取。
                r.p = start;
                r.n = saved;
                if (!match(&r, "ZombieType")) return 0;
                unsigned tag = get(&r);
                if (tag != 0x90 && tag != 0x81) return 0;
                if (tag == 0x90) {
                    if (r.n == CAP + 8) return 0;
                    r.dict[r.n++] = r.p;
                }
                unsigned len = get(&r);
                if (!len || len >= sizeof key) return 0;
                for (unsigned k = 0; k < len; ++k) {
                    unsigned ch = get(&r);
                    if (!ch || ch >= 128) return 0;
                    key[k] = (char)ch;
                }
                key[len] = 0;
                fields |= 2;
            }
        }
        if (fields != 3 || get(&r) != 0xff) return 0;

        // 文件可换序，整数 ID 必须按已注册的名字确定。
        unsigned idx = i;
        if (!same(key, defaults[idx].key)) {
            idx = 0;
            while (idx < CAP && !same(key, defaults[idx].key)) ++idx;
        }
        // 找不到已注册的名称或同名卡重复出现时拒绝整张输入表。缺席的卡则保持空槽。
        if (idx == CAP || session.items[idx].zombie[0]) return 0;
        Entry *entry = session.items + idx;
        for (unsigned j = 0; j < sizeof key; ++j) {
            entry->zombie[j] = key[j];
            if (!key[j]) break;
        }
        entry->price = cost;
    }
    // 依次检查数组尾、根对象尾、DONE 以及文件边界，拒绝带尾随数据的卡池。
    if (get(&r) != 0xfe || get(&r) != 0xff || get(&r) != 'D' || get(&r) != 'O' ||
        get(&r) != 'N' || get(&r) != 'E' || r.p != r.end) return 0;
    session.n = count;
    return 1;
}

// 通过游戏的文件服务读取 packages/izpool.rton。八进制转义 050 等于十进制 40，
// 对应 20 字节路径长度左移一位的短字符串头。buf 是游戏缓冲对象，实际内容由 buf_data 返回。
// 解析必须在 buf_free 前完成。文件服务未就绪、打开失败或数据无效时返回 0。
static int load(void) {
    if (!files) return 0;
    union { unsigned long words[8]; byte bytes[64]; } buf;
    byte path[24] = "\050packages/izpool.rton";
    buf_new(&buf);
    int ok = 0;
    if (load_file(files, path, &buf, 1) & 1) {
        const byte *ptr = buf_data(&buf);
        ok = parse(ptr, buf_size(&buf));
    }
    buf_free(&buf);
    return ok;
}

// 0x14e5080 调到 0x6a070c。先撤销旧会话，再取 Board+0x900 的关卡弱引用和关卡+0x60 的 Description。
// 仅接管 IZM:5:Z、IZM:6:Z。其余关卡回到 old_setup。数字为从 0 起算的最低可放置列。
void prepare(byte *board) {
    session.board = 0;
    byte *level = resolve(board + 0x900);
    const char *tag = level ? string_data(level + 0x60) : 0;
    if (!same(tag, "IZM:5:Z") && !same(tag, "IZM:6:Z")) {
        old_setup(board);
        return;
    }
    first_column = tag[4] - '0';
    legacy = 0;                 // 使用关卡的开局阳光
    old_count = 0;
    // 更新局次使同地址复用的旧状态失效。清空名称首字节即可令 lookup 忽略旧价格。
    session.gen = ++generation;
    for (unsigned i = 0; i < CAP; ++i) session.items[i].zombie[0] = 0;
    // 加载失败使用编译时的完整默认卡池。加载成功即使用本局文件的子集和价格。
    if (!load()) {
        session.n = CAP;
        for (unsigned i = 0; i < CAP; ++i) {
            for (unsigned j = 0; j < 60; ++j)
                session.items[i].zombie[j] = defaults[i].key[j];
            session.items[i].price = defaults[i].cost;
        }
    }
    // 卡池就绪后才公布当前棋盘，随后调用游戏初始化函数。此处不修改关卡起始阳光。
    iz_board = board;
    session.board = board;
    stock_setup(board);
}

// 0x6a0adc。会话存在且棋盘、局次及引擎当前棋盘一致才允许查询。
// 这里调用的外部 active 位于 0xf29808，与飞行模块内部同名函数作用域不同。
static int here(void) {
    return session.board && session.board == iz_board &&
           session.gen == generation && (active() & 1);
}

// 0x6a0b30。PlantType+0x20 为整数 ID，+8 为名称对象。无符号减法会让低于 234 的编号越界。
// 必须同时满足本局有此卡、前缀为 iz_、去掉前缀后精确匹配。返回 Entry 指针或空值。
// 例如编号 241 映射到下标 7，iz_mummy 只接受名为 mummy 的记录。
static Entry *lookup(byte *type) {
    if (!type) return 0;
    unsigned i = *(u32 *)(type + 0x20) - FIRST_ID;
    if (i >= CAP) return 0;
    const char *k = string_data(type + 8);
    Entry *e = session.items + i;
    return e->zombie[0] && k && k[0] == 'i' && k[1] == 'z' && k[2] == '_' &&
           same(k + 3, e->zombie) ? e : 0;
}

// 0x6a0a94。当前会话中的僵尸卡直接显示本局费用。其余对象继续用原有等级和计费入口。
int price(byte *type, int level) {
    if (here()) {
        Entry *e = lookup(type);
        if (e) return e->price;
    }
    return old_cost(type, level);
}

// 0x6a0be0。四处按编号查拥有状态的调用共用这里，僵尸卡不依赖植物解锁存档。
// 234 至 502 为可选卡范围，503 始终隐藏，普通编号交给 old_owned。
int owned(unsigned id) {
    if (id == FIRST_ID + CAP) return 0;   // 503 是脑子
    if (id - FIRST_ID < CAP) return here() && session.items[id - FIRST_ID].zombie[0];
    return old_owned(id);
}

// 选卡和图鉴各自保留游戏的普通植物入口。
// 宏生成两个函数。ID 503 始终隐藏。其余僵尸卡须在本局通过名称校验，普通植物各走原路径。
#define VISIBILITY(name, fallback)                                    \
    int name(byte *type) {                                            \
        if (type && *(u32 *)(type + 32) == FIRST_ID + CAP) return 0;  \
        if (type && *(u32 *)(type + 32) - FIRST_ID < CAP)             \
            return here() && lookup(type);                            \
        return fallback(type);                                        \
    }
// visible 位于 0x6a0c30，处理来自 0x16c4b94 的可见性请求。
VISIBILITY(visible, old_visible)
// viewer 位于 0x6a0c88，处理来自 0x16c4ee0 的第二个展示入口。
VISIBILITY(viewer, old_view)

// 0x6a0ce0。在 IZ 选卡列表只接受 lookup 成功的描述对象，排除普通植物和脑子。
int choose(byte *type) {
    if (here()) return lookup(type) != 0;
    return visible(type);
}

// 0x6a0d14。输入为零基列、行和卡片弱引用。先判放置线与棋盘范围，再解析两种类型。
// 返回 1 表示已处理但放置失败，2 表示生成成功。非本局调用 old_place，由它决定后续流程。
int use(int x, int y, void *ref) {
    if (!here()) return old_place(x, y, ref);
    if (!ref || x < (int)first_column || x >= 9 || (unsigned)y >= 5) return 1;
    Entry *entry = lookup(resolve(ref));
    if (!entry) return 1;
    void *zombie = find_type(entry->zombie);
    if (!zombie) return 1;
    init_mode();
    // 单次同步请求使用槽 0，保留场上的全部实体和五路进度。
    // +6 为本次请求数量，+8 为第一个价格，+0x1380 为第一个僵尸类型引用。
    // 格心以 (232,222) 为起点，列距 64、行距 76。place_at 内部成功码为 0，外层需改为 2。
    mode[6] = 1;
    *(u32 *)(mode + 8) = entry->price;
    *(void **)(mode + 0x1380) = zombie;
    return place_at(mode, 0, 232.f + 64.f*x, 222.f + 76.f*y) == 0 ? 2 : 1;
}
