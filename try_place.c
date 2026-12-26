
// try_place.c · 由 place_at 调用。Id 与本版 64 位实体标识等宽，零值表示无实体。
// State 是 mode 的前半部分。+0 为阳光，+4 为五路位图，+5 为最低列，+6 为请求数，+8 为费用表。
typedef unsigned long Id;
typedef struct {
    int sun;
    unsigned char goals, first_column, card_count;
    int costs[8];                 // 引擎请求区，卡池容量另计
    // +0x28 起每行 160 字节。列 -1 至 8 映射到槽 0 至 9，每槽 16 字节。
    // 槽内 +0 为实体标识，+8 为奖励类别，+9 为目标位，+10 为腾空接触标记。
    unsigned char defenders[5][10][16];
    // +0x348 起共 512 个 64 位标识。+0x1348 的 spawning 用于阻止生成回调重入。
    Id attackers[512];
    _Bool spawning;
} State;
_Static_assert(__builtin_offsetof(State, attackers) == 0x348, "lane ABI");
typedef Id (*Spawn)(void *, unsigned, int, int);
enum { PLACED, BAD_CARD, OUTSIDE, NO_SUN, FULL, FAILED };

// 按值搜索，返回槽地址。查 0 找空位，查非零值检测重复实体，遍历完仍未找到则返回空。
static Id *find(State *s, Id id) {
    for (unsigned i = 0; i < 512; ++i)
        if (s->attackers[i] == id) return &s->attackers[i];
    return 0;
}

// 0xf29d38。调用方已读入当前余额。card 是请求槽号，本模式固定传 0。board 是回调上下文。
// 返回值按枚举顺序为成功 0、无效卡 1、越界 2、阳光不足 3、无空槽 4、生成失败 5。
// 先检查条件，再同步生成。只有新实体非空且未登记才扣费，外层 place_at 负责回写棋盘。
int try_place(State *s, unsigned card, int row, int col, Spawn spawn, void *board) {
    if (card >= s->card_count) return BAD_CARD;
    if ((unsigned)row >= 5 || col < s->first_column || col >= 9) return OUTSIDE;
    if (s->sun < s->costs[card]) return NO_SUN;
    if (!spawn || s->spawning) return FAILED;
    Id *slot = find(s, 0);
    if (!slot) return FULL;
    // 回调可能触发引擎事件。生成期间拒绝另一笔请求，回调返回后立即解锁，包括失败路径。
    s->spawning = 1;
    Id id = spawn(board, card, row, col);
    s->spawning = 0;
    if (!id || find(s, id)) return FAILED;
    *slot = id;
    s->sun -= s->costs[card];
    return PLACED;
}
