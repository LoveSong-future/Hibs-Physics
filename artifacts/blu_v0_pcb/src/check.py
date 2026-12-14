"""BLU v0 板 —— 放置与焊盘级 DRC。

不依赖 KiCad。规则值与来源：
  最小焊盘间距 0.15 mm      本板取 6 mil 工艺下限（常见 2 层板厂能力）
  铜到板边     0.30 mm      板厂典型 origin/mouse-bite 安全值
  钻孔到钻孔   0.50 mm      避免破孔
  钻孔到铜边   0.25 mm      环宽验证
这些是"本模型选定的制造约束"，仓库文档没有规定，故写在这里而不是 wiki。
"""

from __future__ import annotations
import math
import sys
from collections import defaultdict

sys.path.insert(0, __file__.rsplit("/", 1)[0])
import pcbspec as S

CLEAR_PAD = 0.15
EDGE_COPPER = 0.30
DRILL_DRILL = 0.50
DRILL_COPPER = 0.25
WARN_PAD = 0.20


def pad_gap(a, b):
    """返回两焊盘（世界坐标 (wx,wy,w,h) 元组）之间的间隙，负值代表重叠。"""
    (ba, ax, ay, aw, ah), (bb, bx, by, bw, bh) = a, b
    ra, rb = ba.shape, bb.shape
    if ra == "round" and rb == "round":
        return math.hypot(ax - bx, ay - by) - (aw + bw) / 2
    dx = max(0.0, abs(ax - bx) - (aw + bw) / 2)
    dy = max(0.0, abs(ay - by) - (ah + bh) / 2)
    return math.hypot(dx, dy)


def run():
    S.build()
    board = (0.0, 0.0, S.BOARD_W, S.BOARD_H)
    errs, warns, notes = [], [], []

    pads = []
    for c in S.C:
        for p, wx, wy, w, h in c.world_pads():
            pads.append((c, p, wx, wy, w, h))

    # 1. 板外
    for c, p, wx, wy, w, h in pads:
        if (wx - w / 2 < EDGE_COPPER or wy - h / 2 < EDGE_COPPER
                or wx + w / 2 > board[2] - EDGE_COPPER or wy + h / 2 > board[3] - EDGE_COPPER):
            errs.append(f"越界/贴边 {c.ref}.{p.num} net={p.net} @({wx:.2f},{wy:.2f})")

    # 2. 焊盘间距
    for i in range(len(pads)):
        ca, pa, ax, ay, aw, ah = pads[i]
        for j in range(i + 1, len(pads)):
            cb, pb, bx, by, bw, bh = pads[j]
            if pa.mech or pb.mech:
                continue
            if pa.net == pb.net and pa.net not in (None, "NC"):
                continue
                continue          # 同网络允许相连
            g = pad_gap(pads[i][1:], pads[j][1:])
            if ca.ref == cb.ref:
                if g < 0.15 - 1e-6:
                    errs.append(f"同元件间距 {g:.3f} {ca.ref}.{pa.num}({pa.net}) ↔ {cb.ref}.{pb.num}({pb.net})")
                continue
            if g < CLEAR_PAD - 1e-6:
                errs.append(f"间距 {g:.3f} {ca.ref}.{pa.num}({pa.net}) ↔ {cb.ref}.{pb.num}({pb.net})")
            elif g < WARN_PAD - 1e-6:
                warns.append(f"紧凑 {g:.3f} {ca.ref}.{pa.num} ↔ {cb.ref}.{pb.num}")

    # 3. 钻孔互检
    drills = [(c, p, wx, wy, p.drill) for c, p, wx, wy, w, h in pads if p.drill > 0]
    for i in range(len(drills)):
        ca, pa, ax, ay, da = drills[i]
        for j in range(i + 1, len(drills)):
            cb, pb, bx, by, db = drills[j]
            d = math.hypot(ax - bx, ay - by) - (da + db) / 2
            if d < DRILL_DRILL - 1e-6:
                errs.append(f"钻孔间距 {d:.3f} {ca.ref}.{pa.num} ↔ {cb.ref}.{pb.num}")
    # 4. 环宽：通孔焊盘比钻孔大多少
    for c, p, wx, wy, w, h in pads:
        if p.drill > 0 and not p.mech:
            ann = min(w, h) - p.drill
            if ann < 2 * 0.15:
                errs.append(f"环宽不足 {ann/2:.3f} {c.ref}.{p.num} (pad {min(w,h):.2f} drill {p.drill:.2f})")

    # 5. 元件包围盒重叠
    boxes = [(c, c.bbox()) for c in S.C if c.kind == "elec"]
    for i in range(len(boxes)):
        ca, (x0, y0, x1, y1) = boxes[i]
        for j in range(i + 1, len(boxes)):
            cb, (u0, v0, u1, v1) = boxes[j]
            ox = min(x1, u1) - max(x0, u0)
            oy = min(y1, v1) - max(y0, v0)
            if ox > 0.05 and oy > 0.05:
                # 同网络焊盘重叠会自然发生（如 R39 双地），只在盒子真的叠死时报
                if ox > 0.4 and oy > 0.4:
                    errs.append(f"元件重叠 {ca.ref} × {cb.ref}  ({ox:.2f}×{oy:.2f})")
                else:
                    warns.append(f"元件贴合 {ca.ref} × {cb.ref}  ({ox:.2f}×{oy:.2f})")

    # 6. 网络统计
    nets = S.net_table()
    by_net = defaultdict(list)
    for c, p, wx, wy, w, h in pads:
        if p.net and not p.mech:
            by_net[p.net].append((c.ref, p.num, wx, wy))

    print(f"元件 {len(S.C)}  焊盘 {len(pads)}  网络 {len(nets)}")
    print(f"错误 {len(errs)}  警告 {len(warns)}")
    for e in errs:
        print("  ERR ", e)
    for w in warns[:40]:
        print("  WARN", w)
    if len(warns) > 40:
        print(f"  ... 另有 {len(warns)-40} 条警告")
    print("\n网络焊盘数（按数量）：")
    for n in sorted(by_net, key=lambda k: -len(by_net[k])):
        print(f"  {n:14s} {len(by_net[n]):2d}")
    return errs, warns


if __name__ == "__main__":
    e, w = run()
    sys.exit(1 if e else 0)
