
// iz7_zombie.c · FIELD 按字节偏移读写本版引擎对象。所有指针均为 ARM64 的 8 字节指针。
typedef unsigned char Byte;
typedef unsigned long Ptr;
typedef unsigned U32;
#define API extern __attribute__((visibility("hidden")))
#define FIELD(T, ptr, offset) (*(T *)((Byte *)(ptr) + (offset)))
API Byte *iz_board, mode[];
API U32 initialized_generation, generation;
API void *current(void);
API void original_zombie(Byte *), original_plant(Byte *);
API int dead(Byte *);

// 0x6a85ec。本文件内部检查。局次已初始化、mode+0x1378 及 current() 都指向本局才成立。
static int active(void) {
    return iz_board && initialized_generation == generation &&
           FIELD(Byte *, mode, 0x1378) == iz_board && current() == iz_board;
}

// 调用者保证行号在 0 至 4。取该行第一个槽，仅当实体存在、行位正确且尚未完成时返回槽地址。
static Byte *target(unsigned row) {
    Byte *slot = mode + 0x28 + 160*row;  // 每行首个槽对应第 -1 列
    if (!FIELD(Ptr, slot, 0) || slot[9] != (1u << row) || (mode[4] & slot[9])) return 0;
    return slot;
}

// 0x6a8500。先保留原更新，再检查 Zombie+0x18、+0x1c、+0x20 的 X、Y、高度和 +0x178 的生命值。
// 脑子列覆盖 [136,200)，五行覆盖 [184,564)。按 76 分行。高度为正的跳跃单位也可能触发。
// 只标记目标，不沿记录中的缓存地址直接改植物，也不在这里发奖。
void iz7_zombie(Byte *z) {
    original_zombie(z);
    if (!iz_board) return;
    float x = FIELD(float, z, 0x18), y = FIELD(float, z, 0x1c);
    float height = FIELD(float, z, 0x20);
    if (!(x >= 136 && x < 200 && y >= 184 && y < 564 &&
          height > 0 && FIELD(float, z, 0x178) > 0)) return;
    if (!active() || dead(z)) return;
    Byte *slot = target(((unsigned)y - 184) / 76);
    if (slot) slot[10] = 1;
}

// 0x6a8648。先执行原更新。Plant+0xbc 为列，+0xb8 为行，+0xc3 非零时跳过已进入死亡流程的对象。
// 要求本次更新的实体与登记目标一致。清接触标记后，仅对还有生命的目标清 +0xb0 的关联字段及 +0xa4 生命。
// +0xb0 的官方字段名未确认。后续由引擎死亡路径结算，避免与同帧的烧毁或砸击重复发奖。
void iz7_plant(Byte *p) {
    original_plant(p);
    if (!iz_board || FIELD(int, p, 0xbc) != -1 || p[0xc3]) return;
    unsigned row = FIELD(U32, p, 0xb8);
    if (row >= 5 || !active()) return;
    Byte *slot = target(row);
    if (!slot || !slot[10] || FIELD(Byte *, slot, 0) != p) return;
    slot[10] = 0;
    if (FIELD(float, p, 0xa4) > 0) {
        FIELD(Ptr, p, 0xb0) = 0;
        FIELD(float, p, 0xa4) = 0;      // 后续统一走引擎死亡回调
    }
}
