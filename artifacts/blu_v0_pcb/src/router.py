"""BLU v0 —— 2 层栅格 A* 布线器（v2）。

为什么自己写：本机没有 KiCad / pcbnew / freerouting。gerbonara 只负责写 Gerber。

v2 相对 v1 的三处改动（v1 在整板上逐网 A*，跑 10 分钟不出结果）：

1. **窗口化 A***：每次连一个终端，搜索窗口 = 已布树 ∪ 目标焊盘的外接框 + 余量。
   连不上再逐级放窗（2 mm → 5 mm → 15 mm → 整板）。绝大多数网络是局部的，
   窗口内只有几千格，而不是整板 40 万格。

2. **两套栅格**：
   - `met`  = 真实铜（焊盘金属 + 走线 + 过孔焊盘），只用于连通性复核；
   - `blk`  = 禁入图（真实铜 + 各自的安全外扩），只用于 A* 判可走。
   禁入半径按"本线半宽 + 间距 + 本线半宽"取：后续网络只会更细，
   所以该半径对所有后布网络都够。这样一次判据查询就能同时覆盖
   焊盘避让与走线避让，不必分两级比较。

3. **过孔缩到 0.35/0.20**：0.5 mm 间距的 QFP48 焊盘之间，0.6 mm 过孔
   与相邻扇出短线只有 0.075 mm 间隙，物理上不成立。0.35 mm 盘 + 0.2 mm 孔
   在错位 0.9 mm 的扇出下给出 0.20 mm 净间距。

几何约定：栅格 step = 0.25 mm，两层（0=top，1=bottom），过孔换层代价 26。
铜区绘制用 `scipy.ndimage.grey_dilation` 对路径做一次膨胀，而不是逐格画圆。
"""

from __future__ import annotations
import heapq
import math
import os
import sys
import time

import numpy as np
from scipy import ndimage

sys.path.insert(0, __file__.rsplit("/", 1)[0])
import pcbspec as S

STEP = float(os.environ.get("BLU_STEP", "0.25"))   # 0.25 快 / 0.125 更准
PROGRESS = os.environ.get("BLU_PROGRESS") == "1"
ASTAR_LIMIT = int(os.environ.get("BLU_LIMIT", "400000"))
NX = int(round(S.BOARD_W / STEP)) + 1
NY = int(round(S.BOARD_H / STEP)) + 1

CLEAR = float(os.environ.get("BLU_CLEAR", "0.20"))   # 铜-铜最小间距（DRC 最小值 0.15）
VIA_DRILL = 0.20
VIA_PAD = 0.35
STUB_W = 0.25           # QFP 扇出短线宽度

# 铺铜（v0.1）：底层整板 GND + H 桥功率区底层 PGND 散热岛。
# 铺铜是**补充**（散热/回流/屏蔽）：GND/PGND 的电气连通性仍由走线与过孔承担，
# 因此铺铜被异网走线切成小块也不会造成开路；孤立铜块（不接任何本网铜）会被丢弃。
POURS = [] if os.environ.get("BLU_POUR", "1") == "0" else [
    ("GND", 1, (1.5, 1.5, 118.5, 88.5)),          # net, layer(1=bottom), 外接框
]
THERMAL = [] if os.environ.get("BLU_POUR", "1") == "0" else [
    ("PGND", 1, (52.0, 55.0, 84.0, 81.0)),        # H 桥区 PGND 散热岛
]
POUR_NETS = set()        # v0.1：不跳过任何网络的走线（铺铜不承担连通性）
POUR_STEP = 0.125
# 先布这些"必须横穿整板"的网络，再布细间距信号：反过来会把它们切成十几块。
EARLY_NETS = {"3V3", "AGND", "GND"}

EMPTY = -1
NONET = -2              # 无网络焊盘：任何网络都不得进入

VIA_COST = 26
W_POWER = 0.60
W_GROUND = 0.50
W_SIGNAL = 0.25
W_MID = 0.40      # 中电流/参考：3V3、VCC_DRV、AGND（<1 A，0.4 mm 足够）

# 按线宽从粗到细布线：粗网先占通道。宽度相同的按焊盘数从多到少。
WIDTH_OF = {
    "VBUS": W_POWER, "VIN": W_POWER, "VIN_F": W_POWER,
    "VIN_F": W_POWER, "PH_A": W_POWER, "PH_B": W_POWER,
    "OUT_A": W_POWER, "OUT_B": W_POWER,
    "GND": W_GROUND, "PGND": W_GROUND,
    "AGND": W_MID, "3V3": W_MID, "VCC_DRV": W_MID, "VCC_DRV2": W_MID,
}
DEFAULT_W = W_SIGNAL


def cell_of(x, y):
    return int(round(y / STEP)), int(round(x / STEP))


def mm_of(iy, ix):
    return round(ix * STEP, 3), round(iy * STEP, 3)


def _disk(k):
    r = np.arange(-k, k + 1)
    dy, dx = np.meshgrid(r, r, indexing="ij")
    return ((dy ** 2 + dx ** 2) <= k * k).astype(np.uint8)


class Router:
    def __init__(self, comps):
        self.comps = comps
        self.net_names = sorted({p.net for c in comps for p in c.pads
                                 if p.net and p.net != "NC" and not p.mech})
        self.net_id = {n: i for i, n in enumerate(self.net_names)}
        self.met = np.full((2, NY, NX), EMPTY, dtype=np.int16)
        self.blk = np.full((2, NY, NX), EMPTY, dtype=np.int16)
        self.segments = []   # (net, layer, width, x1, y1, x2, y2)
        self.vias = []       # (net, x, y, drill, pad)
        self.fanout = []     # (net, width, x1, y1, x2, y2)
        self.failures = []   # (net, 说明)
        self.terminals = {}  # net -> [(layer, iy, ix)]  真实铜上的焊盘/过孔
        self.pins = {}       # net -> [(comp, pad, wx, wy, w, h)]
        self.neck_conflicts = []
        self._struct = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], dtype=np.uint8)
        self.zone_conn = {}
        self.moves = {}      # net -> [(path, width)]：可回放的走线记录
        self.route_seq = []   # 实际布线顺序（回放必须同序，否则铜形不同）
        self._rec = []        # route_net 本轮提交记录
        self._fail_reason = ""
        self.rips = []        # 拆线重布日志
        self.dropped_segments = []
        self._collect()
        self._pads()
        self._fanout_qfp()

    # ------------------------------------------------------------ 收集
    def _collect(self):
        for c in self.comps:
            for p, wx, wy, w, h in c.world_pads():
                if p.mech:
                    continue
                net = p.net or "NC"
                if net == "NC":
                    continue
                self.pins.setdefault(net, []).append((c, p, wx, wy, w, h))

    # ------------------------------------------------------------ 铜区
    def _window(self, cells):
        iys = [c[0] for c in cells]
        ixs = [c[1] for c in cells]
        return min(iys), max(iys), min(ixs), max(ixs)

    def _paint(self, layer, cells, nid, k, force=False):
        """把 cells 记为真实铜，并向四周膨胀 k 格写入禁入图。

        force=True 用于 **颈缩通道**（neck）：QFP48 的 0.5 mm 节距下，
        0.25 mm 扇出短线与相邻焊盘的真实净距是 0.25 mm（≥ CLEAR=0.20），
        但焊盘安全外扩按格点取整后会把这条通道整条盖住，使该脚无法出线。
        此时只对本通道格点解除外扩，并记录与既有金属的冲突数以便复核。
        """
        met = self.met[layer]
        blk = self.blk[layer]
        iy0, iy1, ix0, ix1 = self._window(cells)
        iy0 = max(0, iy0 - k)
        iy1 = min(NY - 1, iy1 + k)
        ix0 = max(0, ix0 - k)
        ix1 = min(NX - 1, ix1 + k)
        ay = np.fromiter((c[0] for c in cells), dtype=np.int32, count=len(cells))
        ax = np.fromiter((c[1] for c in cells), dtype=np.int32, count=len(cells))
        clash = int(np.count_nonzero((met[ay, ax] != EMPTY) & (met[ay, ax] != nid)))
        if clash:
            self.neck_conflicts.append((nid, clash))
            return
        met[ay, ax] = nid
        if force:
            blk[ay, ax] = nid
            return
        sub = blk[iy0:iy1 + 1, ix0:ix1 + 1]
        mark = np.zeros(sub.shape, dtype=np.uint8)
        mark[ay - iy0, ax - ix0] = 1
        dil = ndimage.grey_dilation(mark, footprint=_disk(k)) > 0
        sub[dil & (sub == EMPTY)] = nid

    def _pad_cells(self, wx, wy, w, h, shape):
        """焊盘金属格：按格心落在焊盘形状内取。"""
        iy0 = max(0, int(math.floor((wy - h / 2) / STEP)))
        iy1 = min(NY - 1, int(math.ceil((wy + h / 2) / STEP)))
        ix0 = max(0, int(math.floor((wx - w / 2) / STEP)))
        ix1 = min(NX - 1, int(math.ceil((wx + w / 2) / STEP)))
        ys = np.arange(iy0, iy1 + 1) * STEP
        xs = np.arange(ix0, ix1 + 1) * STEP
        dy = ys - wy
        dx = xs - wx
        if shape == "round":
            hit = (dy[:, None] ** 2 + dx[None, :] ** 2) <= (max(w, h) / 2) ** 2
        else:
            hit = (np.abs(dy)[:, None] <= h / 2) & (np.abs(dx)[None, :] <= w / 2)
        iy, ix = np.nonzero(hit)
        return [(int(y) + iy0, int(x) + ix0) for y, x in zip(iy, ix)]

    def _pads(self):
        # 两趟：先全部真实铜，再统一外扩，避免先画的焊盘外扩盖住后画的焊盘金属。
        k_pad = int(math.ceil((CLEAR + STUB_W / 2) / STEP))
        staged = []
        for net, items in self.pins.items():
            nid = self.net_id[net]
            for c, p, wx, wy, w, h in items:
                layers = [0, 1] if p.is_tht else ([0] if p.layer == "top" else [1])
                cells = self._pad_cells(wx, wy, w, h, p.shape)
                if not cells:
                    cells = [cell_of(wx, wy)]
                for L in layers:
                    ay = np.fromiter((q[0] for q in cells), dtype=np.int32, count=len(cells))
                    ax = np.fromiter((q[1] for q in cells), dtype=np.int32, count=len(cells))
                    self.met[L][ay, ax] = nid
                    self.blk[L][ay, ax] = nid
                    staged.append((L, cells, nid))
                    self.terminals.setdefault(net, []).extend((L, q[0], q[1]) for q in cells)
        for L, cells, nid in staged:
            self._paint_halo(L, cells, nid, k_pad)

    def _paint_halo(self, layer, cells, nid, k):
        blk = self.blk[layer]
        iy0, iy1, ix0, ix1 = self._window(cells)
        iy0 = max(0, iy0 - k)
        iy1 = min(NY - 1, iy1 + k)
        ix0 = max(0, ix0 - k)
        ix1 = min(NX - 1, ix1 + k)
        sub = blk[iy0:iy1 + 1, ix0:ix1 + 1]
        mark = np.zeros(sub.shape, dtype=np.uint8)
        ay = np.fromiter((q[0] for q in cells), dtype=np.int32, count=len(cells))
        ax = np.fromiter((q[1] for q in cells), dtype=np.int32, count=len(cells))
        mark[ay - iy0, ax - ix0] = 1
        dil = ndimage.grey_dilation(mark, footprint=_disk(k)) > 0
        sub[dil & (sub == EMPTY)] = nid

    # ------------------------------------------------------------ 铺铜缝合
    @staticmethod
    def _inside(rect, x, y, inset=0.0):
        x0, y0, x1, y1 = rect
        return (x0 + inset) <= x <= (x1 - inset) and (y0 + inset) <= y <= (y1 - inset)

    def _pour_rects(self, net):
        return [(L, r) for n, L, r in POURS if n == net]

    def _on_pour(self, net, x, y, inset=0.0):
        """点是否落在该网络的铺铜外接框内（真正的铺铜边界由 blk 决定）。"""
        return any(self._inside(r, x, y, inset) for _L, r in self._pour_rects(net))

    def _via_site_ok(self, net, x, y):
        nid = self.net_id[net]
        iy, ix = cell_of(x, y)
        if not (0 <= iy < NY and 0 <= ix < NX):
            return False
        for L in (0, 1):
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    v = self.blk[L][iy + dy, ix + dx]
                    if v != EMPTY and v != nid:
                        return False
        return True

    def stitch_pour(self):
        """给铺铜网络的 **反面 SMD 焊盘** 打缝合过孔。

        必须在布线前调用：缝合过孔的禁入环一旦后打，会把别的网络刚占好的
        逃逸通道堵死（早期 17 个 PGND 焊盘里 10 个缺缝合就是这么来的）。
        """
        for net in sorted(POUR_NETS):
            layers = {L for L, _r in self._pour_rects(net)}
            n_pad = n_ok = 0
            missing = []
            for c, p, wx, wy, w, h in self.pins.get(net, []):
                n_pad += 1
                pad_layer = None if p.is_tht else (0 if p.layer == "top" else 1)
                if p.is_tht or pad_layer in layers:
                    n_ok += 1        # 插件焊盘 / 同层焊盘本身就落在铺铜上
                    continue
                site = None
                for rad in (0.75, 1.0, 1.3, 1.6, 2.0, 2.5, 3.0, 3.6):
                    for k in range(12):
                        ang = k * math.pi / 6
                        x = wx + rad * math.cos(ang)
                        y = wy + rad * math.sin(ang)
                        if not self._on_pour(net, x, y,
                                             inset=VIA_PAD / 2 + CLEAR + 0.2):
                            continue
                        if not self._via_site_ok(net, x, y):
                            continue
                        iy, ix = cell_of(x, y)
                        if not (1 <= iy < NY - 1 and 1 <= ix < NX - 1):
                            continue
                        site = (x, y)
                        break
                    if site:
                        break
                if site is None:
                    missing.append((c.ref, p.num))
                    continue
                x, y = site
                nid = self.net_id[net]
                iy0, ix0 = cell_of(wx, wy)
                iy1, ix1 = cell_of(x, y)
                stub = self._line_cells(iy0, ix0, iy1, ix1)
                self._paint(pad_layer, stub, nid,
                            int(math.ceil((CLEAR + 0.15) / STEP)))
                x0, y0 = mm_of(iy0, ix0)
                x1, y1 = mm_of(iy1, ix1)
                self.segments.append((net, pad_layer, 0.30, x0, y0, x1, y1))
                self.fanout.append((net, 0.30, x0, y0, x1, y1))
                self._add_via(net, iy1, ix1,
                              int(math.ceil((CLEAR + VIA_PAD / 2) / STEP)))
                n_ok += 1
            self.zone_conn[net] = {"pads": n_pad, "connected": n_ok,
                                  "missing": missing}

    # ------------------------------------------------------------ 铺铜 / 散热岛 (v0.1)
    def _fill_region(self, net, L, rect, with_isolation=False):
        """把 rect 内的可走空格填成本网铜（铺铜 / 散热岛）。

        * allow = 空格且 blk 为 EMPTY 或本网：异网铜与异网禁入环都已在 blk 里，
          填出来的铜天生带隔离，Gerber 里不需要 LPC 挖孔。
        * 只保留**碰到已有本网铜**（焊盘/走线/过孔）的连通块：孤立浮铜会被丢掉，
          避免天线效应，也保证 verify 的连通性不被破坏。
        * with_isolation=True 时给填出的铜外扩隔离环（只写 EMPTY 格），后填的
          GND 铺铜会自动避开散热岛 0.375 mm。
        """
        nid = self.net_id[net]
        iy0 = int(math.ceil(rect[1] / STEP))
        ix0 = int(math.ceil(rect[0] / STEP))
        iy1 = int(math.floor(rect[3] / STEP))
        ix1 = int(math.floor(rect[2] / STEP))
        sub_blk = self.blk[L][iy0:iy1 + 1, ix0:ix1 + 1]
        sub_met = self.met[L][iy0:iy1 + 1, ix0:ix1 + 1]
        allow = (((sub_blk == EMPTY) | (sub_blk == nid))
                 & ((sub_met == EMPTY) | (sub_met == nid)))
        if not allow.any():
            return None
        lab, _n = ndimage.label(allow, structure=self._struct)
        attached = set(np.unique(lab[sub_met == nid]).tolist()) - {0}
        kept = np.isin(lab, list(attached)) if attached else np.zeros_like(allow)
        dropped_mm2 = round(int(allow.sum() - kept.sum()) * STEP * STEP, 1)
        if not kept.any():
            return {"net": net, "layer": L, "rects": [], "area_mm2": 0.0,
                    "dropped_mm2": dropped_mm2, "kept_fragments": 0}
        sub_met[kept] = nid
        sub_blk[kept] = nid
        if with_isolation:
            k_iso = int(math.ceil((CLEAR + STEP) / STEP))
            ey0, ey1 = max(0, iy0 - k_iso), min(NY - 1, iy1 + k_iso)
            ex0, ex1 = max(0, ix0 - k_iso), min(NX - 1, ix1 + k_iso)
            wide = np.zeros((ey1 - ey0 + 1, ex1 - ex0 + 1), dtype=bool)
            wide[iy0 - ey0:iy0 - ey0 + kept.shape[0],
                 ix0 - ex0:ix0 - ex0 + kept.shape[1]] = kept
            dil = ndimage.binary_dilation(wide, structure=_disk(k_iso))
            blkw = self.blk[L][ey0:ey1 + 1, ex0:ex1 + 1]
            blkw[dil & (blkw == EMPTY)] = nid
        rects = self._mask_rects(kept, iy0, ix0, 1)
        area = sum((r[2] - r[0]) * (r[3] - r[1]) for r in rects)
        return {"net": net, "layer": L, "rects": rects,
                "area_mm2": round(area, 1), "dropped_mm2": dropped_mm2,
                "kept_fragments": len(attached), "mask": (iy0, ix0, kept)}

    def thermal_islands(self):
        """H 桥功率区底层 PGND 散热岛 + 散热过孔（在 pour() 之前调用）。"""
        self.pours = []
        k_via = int(math.ceil((CLEAR + VIA_PAD / 2) / STEP))
        for net, L, rect in THERMAL:
            info = self._fill_region(net, L, rect, with_isolation=True)
            if info is None:
                continue
            info["kind"] = "thermal"
            nvia = 0
            mask = info.pop("mask", None)
            if info["rects"] and mask is not None:
                iy0, ix0, kept = mask
                nid = self.net_id[net]
                pitch = 5.0
                gy = rect[1] + 2.5
                while gy < rect[3] - 1.5:
                    gx = rect[0] + 2.5
                    while gx < rect[2] - 1.5:
                        best = None
                        for dr in (0.0, 0.6, 1.2, 1.8):
                            for k in range(8):
                                ang = k * math.pi / 4
                                x = gx + dr * math.cos(ang)
                                y = gy + dr * math.sin(ang)
                                if not (rect[0] <= x <= rect[2]
                                        and rect[1] <= y <= rect[3]):
                                    continue
                                iy, ix = cell_of(x, y)
                                if not (0 <= iy - iy0 < kept.shape[0]
                                        and 0 <= ix - ix0 < kept.shape[1]):
                                    continue
                                if not kept[iy - iy0, ix - ix0]:
                                    continue
                                if not self._via_site_ok(net, x, y):
                                    continue
                                cells = self._disk_cells(iy, ix, VIA_PAD / 2)
                                ok = True
                                for LL in (0, 1):
                                    for (yy, xx) in cells:
                                        m = self.met[LL][yy, xx]
                                        if m != EMPTY and m != nid:
                                            ok = False
                                            break
                                    if not ok:
                                        break
                                if ok:
                                    best = (x, y)
                                    break
                            if best:
                                break
                        if best:
                            iy, ix = cell_of(*best)
                            self._add_via(net, iy, ix, k_via)
                            nvia += 1
                        gx += pitch
                    gy += pitch
            info["vias"] = nvia
            self.pours.append(info)
        return self.pours

    def pour(self):
        """底层整板 GND 铺铜（在 thermal_islands() 之后调用）。"""
        for net, L, rect in POURS:
            info = self._fill_region(net, L, rect, with_isolation=True)
            if info is None:
                continue
            info.pop("mask", None)
            info["kind"] = "pour"
            self.pours.append(info)
        return self.pours

    @staticmethod
    def _mask_rects(mask, iy0, ix0, f):
        """把布尔格点集合贪心合并成矩形（先横段，再向下生长）。"""
        H, W = mask.shape
        done = np.zeros_like(mask, dtype=bool)
        half = f * STEP / 2
        out = []
        for y in range(H):
            x = 0
            row = mask[y]
            while x < W:
                if not row[x] or done[y, x]:
                    x += 1
                    continue
                x2 = x
                while x2 + 1 < W and row[x2 + 1] and not done[y, x2 + 1]:
                    x2 += 1
                y2 = y
                while y2 + 1 < H and mask[y2 + 1, x:x2 + 1].all() \
                        and not done[y2 + 1, x:x2 + 1].any():
                    y2 += 1
                done[y:y2 + 1, x:x2 + 1] = True
                xa = (ix0 + x * f) * STEP - half
                xb = (ix0 + x2 * f + f) * STEP - half
                ya = (iy0 + y * f) * STEP - half
                yb = (iy0 + y2 * f + f) * STEP - half
                out.append((round(xa, 3), round(ya, 3),
                            round(xb, 3), round(yb, 3)))
                x = x2 + 1
        return out

    # ------------------------------------------------------------ 扇出
    def _fanout_qfp(self):
        """QFP48 0.5 mm 间距：从焊盘沿外法线拉短线 + 错位过孔，绕开焊盘行内穿线。"""
        k_stub = int(math.ceil((CLEAR + STUB_W / 2) / STEP))
        k_via = int(math.ceil((CLEAR + VIA_PAD / 2) / STEP))
        jobs = []
        for c in self.comps:
            if c.footprint != "qfp48":
                continue
            groups = {0: [], 1: [], 2: [], 3: []}
            for p in c.pads:
                if p.x < -2:
                    groups[0].append(p)
                elif p.y < -2:
                    groups[1].append(p)
                elif p.x > 2:
                    groups[2].append(p)
                else:
                    groups[3].append(p)
            dirs = {0: (-1, 0), 1: (0, -1), 2: (1, 0), 3: (0, 1)}
            for g, pads in groups.items():
                pads.sort(key=lambda p: (p.y if dirs[g][1] == 0 else p.x))
                for i, p in enumerate(pads):
                    net = p.net
                    if not net or net == "NC":
                        continue
                    dx, dy = dirs[g]
                    # 必须排成**单圈**（等半径）：交替半径会形成内外两圈过孔，
                    # 每圈的 halo 连成封闭的墙，内圈信号永远出不去（实测 IMU/PWM 全卡死）。
                    # 单圈时只有切向相邻的过孔互相阻挡，径向朝外一路无阻挡。
                    dist = 2.4
                    px, py = c.x + p.x, c.y + p.y
                    vx, vy = px + dx * dist, py + dy * dist
                    jobs.append((net, px, py, vx, vy))
        # 两趟：所有短线先占通道，再打过孔。
        # 反过来做的话，先打的过孔外扩会盖住后一个焊盘的扇出通道（0.5 mm 节距下直接堵死）。
        for net, px, py, vx, vy in jobs:
            nid = self.net_id[net]
            iy0, ix0 = cell_of(px, py)
            iy1, ix1 = cell_of(vx, vy)
            stub = self._line_cells(iy0, ix0, iy1, ix1)
            self._paint(0, stub, nid, k_stub, force=True)
            self.fanout.append((net, STUB_W, round(px, 3), round(py, 3), round(vx, 3), round(vy, 3)))
            self.segments.append((net, 0, STUB_W, round(px, 3), round(py, 3), round(vx, 3), round(vy, 3)))

        for net, px, py, vx, vy in jobs:
            nid = self.net_id[net]
            vyc, vxc = cell_of(vx, vy)
            via_cells = self._disk_cells(vyc, vxc, VIA_PAD / 2)
            for L in (0, 1):
                ay = np.fromiter((q[0] for q in via_cells), dtype=np.int32, count=len(via_cells))
                ax = np.fromiter((q[1] for q in via_cells), dtype=np.int32, count=len(via_cells))
                self.met[L][ay, ax] = nid
                self.blk[L][ay, ax] = nid
                self._paint_halo(L, via_cells, nid, k_via)
                self.terminals.setdefault(net, []).extend((L, q[0], q[1]) for q in via_cells)
            self.vias.append((net, vx, vy, VIA_DRILL, VIA_PAD))

    def _disk_cells(self, iy, ix, r):
        k = int(math.floor(r / STEP))
        out = []
        for dy in range(-k, k + 1):
            for dx in range(-k, k + 1):
                if dy * dy + dx * dx <= k * k:
                    y, x = iy + dy, ix + dx
                    if 0 <= y < NY and 0 <= x < NX:
                        out.append((y, x))
        return out

    @staticmethod
    def _line_cells(iy0, ix0, iy1, ix1):
        dy, dx = abs(iy1 - iy0), abs(ix1 - ix0)
        sy = 1 if iy0 < iy1 else -1
        sx = 1 if ix0 < ix1 else -1
        err = dx - dy
        y, x = iy0, ix0
        out = []
        while True:
            out.append((y, x))
            if y == iy1 and x == ix1:
                return out
            e2 = 2 * err
            if e2 > -dy:
                err -= dy
                x += sx
            if e2 < dx:
                err += dx
                y += sy

    # ------------------------------------------------------------ A*
    def _free(self, L, iy, ix, nid):
        return self.blk[L][iy, ix] in (EMPTY, nid)

    def _astar(self, nid, sources, goals, win, limit=None):
        """窗口内 A*。dist/prev 用 numpy 数组而不是 dict（dict 版实测慢 3 倍）。"""
        if limit is None:
            limit = ASTAR_LIMIT
        P = NY * NX
        iy0, iy1, ix0, ix1 = win
        gys = [g[1] for g in goals]
        gxs = [g[2] for g in goals]
        gy0, gy1 = min(gys), max(gys)
        gx0, gx1 = min(gxs), max(gxs)
        goalbit = {}
        for L, y, x in goals:
            i = y * NX + x
            goalbit[i] = goalbit.get(i, 0) | (1 << L)

        okf = ((self.blk == EMPTY) | (self.blk == nid)).reshape(2, P)
        ok0, ok1 = okf[0], okf[1]
        INF = 1 << 29
        dist = np.full((2, P), INF, dtype=np.int32)
        prev = np.full((2, P), -1, dtype=np.int32)
        d0, d1 = dist[0], dist[1]
        p0, p1 = prev[0], prev[1]

        def hh(y, x):
            dy = gy0 - y if y < gy0 else (y - gy1 if y > gy1 else 0)
            dx = gx0 - x if x < gx0 else (x - gx1 if x > gx1 else 0)
            return dy + dx

        heap = []
        push = heapq.heappush
        pop = heapq.heappop
        for L, y, x in sources:
            if not (iy0 <= y <= iy1 and ix0 <= x <= ix1):
                continue
            i = y * NX + x
            if not (ok0[i] if L == 0 else ok1[i]):
                continue
            d = d0 if L == 0 else d1
            if d[i] == 0:
                continue
            d[i] = 0
            push(heap, (hh(y, x), 0, L, i))

        pops = 0
        while heap:
            f, g, L, i = pop(heap)
            pops += 1
            if pops > limit:
                return None
            d = d0 if L == 0 else d1
            if g > d[i]:
                continue
            bit = goalbit.get(i)
            if bit is not None and (bit >> L) & 1:
                out = []
                cl, ci = L, i
                while True:
                    out.append((cl, ci // NX, ci % NX))
                    pv = (p0 if cl == 0 else p1)[ci]
                    if pv < 0:
                        break
                    cl, ci = pv >> 24, pv & 0xFFFFFF
                return out[::-1]

            y, x = divmod(i, NX)
            pL = p0 if L == 0 else p1
            okL = ok0 if L == 0 else ok1
            ngs = g + 1
            if x > ix0:
                ni = i - 1
                if okL[ni] and ngs < d[ni]:
                    d[ni] = ngs
                    pL[ni] = i | (L << 24)
                    push(heap, (ngs + hh(y, x - 1), ngs, L, ni))
            if x < ix1:
                ni = i + 1
                if okL[ni] and ngs < d[ni]:
                    d[ni] = ngs
                    pL[ni] = i | (L << 24)
                    push(heap, (ngs + hh(y, x + 1), ngs, L, ni))
            if y > iy0:
                ni = i - NX
                if okL[ni] and ngs < d[ni]:
                    d[ni] = ngs
                    pL[ni] = i | (L << 24)
                    push(heap, (ngs + hh(y - 1, x), ngs, L, ni))
            if y < iy1:
                ni = i + NX
                if okL[ni] and ngs < d[ni]:
                    d[ni] = ngs
                    pL[ni] = i | (L << 24)
                    push(heap, (ngs + hh(y + 1, x), ngs, L, ni))

            # 换层（过孔）：要求 3x3 邻域没有异网铜
            if 1 <= y <= NY - 2 and 1 <= x <= NX - 2:
                oL = 1 - L
                okO = ok1 if L == 0 else ok0
                dO = d1 if L == 0 else d0
                pO = p1 if L == 0 else p0
                good = True
                for yy in (i - NX - 1, i - NX, i - NX + 1, i - 1, i, i + 1):
                    if not okO[yy] or not okL[yy]:
                        good = False
                        break
                if good:
                    for yy in (i + NX - 1, i + NX, i + NX + 1):
                        if not okO[yy] or not okL[yy]:
                            good = False
                            break
                if good:
                    ng = g + VIA_COST
                    if ng < dO[i]:
                        dO[i] = ng
                        pO[i] = i | (L << 24)
                        push(heap, (ng + hh(y, x), ng, oL, i))
        return None

    # ------------------------------------------------------------ 提交
    def _commit(self, net, path, width):
        nid = self.net_id[net]
        k = int(math.ceil((width / 2 + CLEAR + width / 2) / STEP))
        k_via = int(math.ceil((CLEAR + VIA_PAD / 2) / STEP))
        run = []
        last = None
        for L, y, x in path:
            if last is not None and L != last:
                if len(run) > 1:
                    self._paint(last, run, nid, k)
                self._emit_segments(net, last, width, run)
                self._add_via(net, y, x, k_via)
                run = []
            run.append((y, x))
            last = L
        if len(run) > 1:
            self._paint(last, run, nid, k)
            self._emit_segments(net, last, width, run)
        elif run:
            self._paint(last, run, nid, k)
        return True

    def _add_via(self, net, iy, ix, k):
        nid = self.net_id[net]
        cells = self._disk_cells(iy, ix, VIA_PAD / 2)
        ay = np.fromiter((c[0] for c in cells), dtype=np.int32, count=len(cells))
        ax = np.fromiter((c[1] for c in cells), dtype=np.int32, count=len(cells))
        # 过孔盘的格点绝不能压到异网铜（历史 bug：这里直接写 met 把相邻网络
        # 的焊盘/走线覆盖掉，复核时表现为"神秘 OPEN"）
        for L in (0, 1):
            m = self.met[L][ay, ax]
            if np.any((m != EMPTY) & (m != nid)):
                self.neck_conflicts.append((nid, int(np.count_nonzero((m != EMPTY) & (m != nid)))))
                return
        for L in (0, 1):
            self.met[L][ay, ax] = nid
            self._paint_halo(L, cells, nid, k)
            self.terminals.setdefault(net, []).extend((L, c[0], c[1]) for c in cells)
        x, y = mm_of(iy, ix)
        self.vias.append((net, x, y, VIA_DRILL, VIA_PAD))

    def _emit_segments(self, net, layer, width, run):
        self.segments.extend(_emit_segments_impl(net, layer, width, run))

    # ------------------------------------------------------------ 单网络
    def _islands(self, net):
        """按**真实铜**切连通岛（上下层经过孔/THT 焊盘合并）。

        为什么不用"焊盘邻近聚类"：同网的两个焊盘可能只隔 0.5 mm 但被异网铜隔开，
        聚类会把它们当成已连通，于是该网看似"布完"、复核却是 2 块铜（早期 10 个
        OPEN 网就是这么来的）。这里直接读 met，绝不自欺。
        """
        nid = self.net_id[net]
        lab = []
        for L in (0, 1):
            l, _n = ndimage.label(self.met[L] == nid, structure=self._struct)
            lab.append(l)
        parent = {}

        def find(a):
            while parent.setdefault(a, a) != a:
                parent[a] = parent[parent[a]]
                a = parent[a]
            return a

        def union(a, b):
            ra, rb = find(a), find(b)
            if ra != rb:
                parent[ra] = rb

        for netv, vx, vy, _d, _p in self.vias:
            if netv != net:
                continue
            iy, ix = cell_of(vx, vy)
            a, b = int(lab[0][iy, ix]), int(lab[1][iy, ix])
            if a and b:
                union((0, a), (1, b))
        for c, p, wx, wy, w, h in self.pins.get(net, []):
            if not p.is_tht:
                continue
            iy, ix = cell_of(wx, wy)
            a, b = int(lab[0][iy, ix]), int(lab[1][iy, ix])
            if a and b:
                union((0, a), (1, b))

        out = {}
        for L in (0, 1):
            ys, xs = np.nonzero(lab[L])
            if not len(ys):
                continue
            vs = lab[L][ys, xs]
            for y, x, v in zip(ys.tolist(), xs.tolist(), vs.tolist()):
                out.setdefault(find((L, v)), set()).add((L, y, x))
        return sorted(out.values(), key=len, reverse=True)

    def _neck(self, net):
        """该网络在 0.5 mm 节距器件上有焊盘时必须收窄。

        0.40 mm 线按 CLEAR=0.15 外扩后占 0.70 mm，比 QFP48 的 0.5 mm 节距还宽，
        物理上根本出不来。真实扇出也是"焊盘处收窄、离开后加宽"，这里用整段收窄
        近似（V0 bench 电流下 0.25 mm/1 oz 足够，约 1 A）。
        """
        if any(getattr(c, "footprint", "") == "qfp48" for c, *_ in self.pins.get(net, [])):
            return min(WIDTH_OF.get(net, DEFAULT_W), W_SIGNAL)
        return WIDTH_OF.get(net, DEFAULT_W)

    def route_net(self, net, max_rounds=400):
        width = self._neck(net)
        nid = self.net_id[net]
        t0 = time.time()
        rounds = 0
        self._rec = []
        for _round in range(max_rounds):
            rounds = _round + 1
            islands = self._islands(net)
            if len(islands) <= 1:
                if PROGRESS and time.time() - t0 > 1.0:
                    print(f"    [route] {net:12s} 轮 {rounds:3d} 岛 1 "
                          f"{time.time() - t0:5.1f}s", file=sys.stderr, flush=True)
                return True
            tree = islands[0]
            goal = min(islands[1:], key=lambda g: self._dist(g, tree))
            path = None
            for margin in (10, 24, 70, 10 ** 6):
                win = self._union_win(tree, goal, margin)
                path = self._astar(nid, sorted(tree), sorted(goal), win)
                if path:
                    break
            if not path:
                if PROGRESS and time.time() - t0 > 1.0:
                    print(f"    [route] {net:12s} 轮 {rounds:3d} FAIL 余岛 "
                          f"{len(islands) - 1} {time.time() - t0:5.1f}s",
                          file=sys.stderr, flush=True)
                self._fail_reason = f"无法连到最近铜岛（余 {len(islands) - 1} 岛）"
                return False
            self._commit(net, path, width)
            self._rec.append((path, width))
            if PROGRESS and time.time() - t0 > 2.0:
                print(f"    [route] {net:12s} 轮 {rounds:3d} 余岛 {len(islands) - 1} "
                      f"{time.time() - t0:5.1f}s", file=sys.stderr, flush=True)
        self._fail_reason = "连通岛数量未收敛"
        return False

    def _dist(self, group, tree):
        ys = [c[1] for c in tree]
        xs = [c[2] for c in tree]
        gy = sum(c[1] for c in group) / len(group)
        gx = sum(c[2] for c in group) / len(group)
        dy = max(0, min(ys) - gy, gy - max(ys))
        dx = max(0, min(xs) - gx, gx - max(xs))
        return dy * dy + dx * dx

    @staticmethod
    def _union_win(tree, goal, margin):
        ys = [c[1] for c in tree] + [c[1] for c in goal]
        xs = [c[2] for c in tree] + [c[2] for c in goal]
        y0 = max(0, min(ys) - margin)
        y1 = min(NY - 1, max(ys) + margin)
        x0 = max(0, min(xs) - margin)
        x1 = min(NX - 1, max(xs) + margin)
        return y0, y1, x0, x1

    # ------------------------------------------------------------ 主流程
    def _order(self):
        """布序：细间距逃逸信号 → 功率/地 → 其余信号。

        为什么不是"线宽优先"：QFP48 的 0.5 mm 节距信号一旦被后来的宽线切断，
        整板窗口 A* 也救不回来（实测 12 个网永连通不上）。细间距信号先走完，
        宽线总能绕开它们；反过来不行。
        """
        mode = os.environ.get("BLU_ORDER", "tier")

        def tier(n):
            pins = self.pins.get(n, [])
            w = WIDTH_OF.get(n, DEFAULT_W)
            fine = any(getattr(c, "footprint", "") == "qfp48" for c, *_ in pins)
            if mode == "default":
                return (0,)
            if mode == "mcu":
                return (0 if fine else 1, -w)
            if n in EARLY_NETS:
                return (-1, -w, -len(pins))
            if fine and w <= W_SIGNAL:
                return (0, -len(pins))
            if n in POUR_NETS:
                return (1, -w, -len(pins))
            if w >= 0.5:
                return (2, -w, -len(pins))
            return (3, -self._span(n), -len(pins))

        return sorted(self.net_names, key=lambda n: (tier(n), n))

    def _span(self, net):
        """网络跨度（焊盘外接框半周长），短路优先，减少长线被后布网络切断。"""
        ps = self.pins.get(net, [])
        if len(ps) < 2:
            return 0.0
        xs = [q[2] for q in ps]
        ys = [q[3] for q in ps]
        return (max(xs) - min(xs)) + (max(ys) - min(ys))

        return sorted(self.net_names, key=lambda n: (tier(n), n))

    def run(self):
        self.reset()
        self.moves, self.route_seq = {}, []
        order = [n for n in self._order() if n not in POUR_NETS]
        queue = list(order)
        total, done = len(order), 0
        budget = int(os.environ.get("BLU_RIP", "18"))
        krip0 = int(os.environ.get("BLU_RIPK", "2"))
        tries = {}          # net -> 尝试次数（防拆线乒乓）
        protect = []        # 最近被拆过的网：优先不再拆它，避免 A↔B 互拆死循环
        while queue:
            net = queue.pop(0)
            done += 1
            if PROGRESS:
                print(f"  [{done:3d}/{total}] {net}", file=sys.stderr, flush=True)
            if self.route_net(net):
                # 队列里可能有同一网络的旧副本：二次处理时它已连通、本轮没有提交，
                # 此时不能用空记录覆盖掉已有走线（否则回放后铜箔凭空消失）。
                if self._rec:
                    self.moves[net] = list(self._rec)
                elif net not in self.moves:
                    self.moves[net] = []
                if net in self.route_seq:
                    self.route_seq.remove(net)
                self.route_seq.append(net)
                tries[net] = tries.get(net, 0) + 1
                continue
            tries[net] = tries.get(net, 0) + 1
            blockers = self._blockers(net)
            if budget > 0 and blockers and tries[net] <= 2:
                budget -= 1
                krip = min(krip0 + (tries[net] - 1), len(blockers))
                fresh = [b for b in blockers if b not in protect] or blockers
                # 只拆"被拆过"的网时把规模放大，避免同一批来回拆
                rip = fresh[:krip] if tries[net] == 1 else fresh[:min(len(fresh), krip + 1)]
                self.rips.append({"net": net, "try": tries[net],
                                  "reason": self._fail_reason, "rip": rip})
                print(f"    [rip] {net} (第{tries[net]}次) 拆 {rip}",
                      file=sys.stderr, flush=True)
                for b in rip:
                    self.moves.pop(b, None)
                    if b in self.route_seq:
                        self.route_seq.remove(b)
                protect = (protect + rip)[-6:]
                self.replay()
                front = [net] + rip
                # 队列去重：同一网络只保留最靠前的一份
                keep = set(front)
                queue = front + [n for n in queue if n not in keep]
                done -= len(rip)
                continue
            self.failures.append((net, self._fail_reason))
            self.replay()        # 丢掉该网的半成品铜，避免挡住后面的网
        self.audit_segments()
        # v0.1 铺铜：先散热岛（带隔离环），再整板 GND 铺铜（自动避开散热岛）
        self.thermal_islands()
        self.pour()
        # 收尾自检：状态与失败列表必须一致（历史上出现过"复核 OPEN 却不在失败列表"）
        fail_nets = {n for n, _w in self.failures}
        for net in self.net_names:
            if net in POUR_NETS:
                continue
            k = len(self._islands(net))
            if k > 1 and net not in fail_nets:
                self.failures.append((net, f"复核不一致（余 {k - 1} 岛）"))
                fail_nets.add(net)
        return self.summary()

    def audit_segments(self):
        """剔除没有真正写进 met 的走线几何。

        `_paint` 遇到异网金属会放弃落铜（记入 neck_conflicts），但 `_commit` 之前
        仍会把几何段 emit 出去 —— Gerber 里就会出现一段"幽灵铜"（实测 GND 与 3V3
        在 QFP48 顶排焊盘行上各有一段重合 = 短路）。这里用与绘制完全相同的
        `_line_cells` 逐格核对 met，只保留真实存在的铜。
        """
        kept, dropped = [], []
        for seg in self.segments:
            net, L, w, x1, y1, x2, y2 = seg
            nid = self.net_id[net]
            iy0, ix0 = cell_of(x1, y1)
            iy1, ix1 = cell_of(x2, y2)
            cells = self._line_cells(iy0, ix0, iy1, ix1)
            if all(self.met[L][y, x] == nid for y, x in cells):
                kept.append(seg)
            else:
                dropped.append(seg)
        self.segments = kept
        self.dropped_segments = dropped
        return dropped

    # ------------------------------------------------------------ 拆线重布
    def reset(self):
        """清空一切布线痕迹，回到"只有焊盘与扇出"的初始态。"""
        self.met[:] = EMPTY
        self.blk[:] = EMPTY
        self.segments, self.vias, self.fanout = [], [], []
        self.terminals, self.neck_conflicts = {}, []
        self.pours, self.zone_conn = [], {}
        self._pads()
        self._fanout_qfp()
        self.stitch_pour()

    def replay(self):
        """按原顺序回放未被拆掉的走线（_commit 是确定性的，铜形逐格相同）。"""
        self.reset()
        missing = [n for n in self.route_seq if n not in self.moves]
        self.route_seq = [n for n in self.route_seq if n in self.moves]
        for net in self.route_seq:
            for path, width in self.moves[net]:
                self._commit(net, path, width)
        return missing

    def _blockers(self, net):
        """找出把该网络切成岛的具体是哪些网络（按占格数排序）。"""
        nid = self.net_id[net]
        islands = self._islands(net)
        cnt = {}
        for isl in islands:
            for L, y, x in isl:
                y0, y1 = max(0, y - 6), min(NY - 1, y + 6)
                x0, x1 = max(0, x - 6), min(NX - 1, x + 6)
                sub = self.blk[L][y0:y1 + 1, x0:x1 + 1]
                vals, nums = np.unique(sub, return_counts=True)
                for v, k in zip(vals.tolist(), nums.tolist()):
                    if v in (EMPTY, nid):
                        continue
                    v = int(v)
                    cnt[v] = cnt.get(v, 0) + k
        ranked = sorted(cnt.items(), key=lambda kv: -kv[1])
        out = []
        for v, _k in ranked:
            name = self.net_names[v]
            if name in POUR_NETS or name in EARLY_NETS:
                continue      # 电源主干网一旦拆掉就布不回去，禁止拆
            out.append(name)
        return out

    # ------------------------------------------------------------ 复核
    def verify(self):
        """按真实铜做连通域复核：每个网络的全部终端必须在同一连通块。"""
        report = []
        struct = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], dtype=np.uint8)
        for net in self.net_names:
            terms = self.terminals.get(net, [])
            if len(terms) < 2:
                continue
            nid = self.net_id[net]
            lab = []
            for L in (0, 1):
                m = self.met[L] == nid
                l, n = ndimage.label(m, structure=struct)
                lab.append((l, n))
            # 用并查集把两层标签通过过孔合并
            parent = {}

            def find(a):
                while parent.setdefault(a, a) != a:
                    parent[a] = parent[parent[a]]
                    a = parent[a]
                return a

            def union(a, b):
                ra, rb = find(a), find(b)
                if ra != rb:
                    parent[ra] = rb

            for L, y, x in terms:
                union(("term", L, y, x), ("lab", L, int(lab[L][0][y, x])))
            # 过孔与 THT 焊盘都会把上下两层铜物理连通
            for netv, vx, vy, drill, pad in self.vias:
                if netv != net:
                    continue
                iy, ix = cell_of(vx, vy)
                union(("lab", 0, int(lab[0][0][iy, ix])), ("lab", 1, int(lab[1][0][iy, ix])))
            for c, p, wx, wy, w, h in self.pins.get(net, []):
                if not p.is_tht:
                    continue
                iy, ix = cell_of(wx, wy)
                union(("lab", 0, int(lab[0][0][iy, ix])), ("lab", 1, int(lab[1][0][iy, ix])))
            roots = {find(("term", L, y, x)) for L, y, x in terms}
            roots.discard(find(("lab", 0, 0)))
            bad = len(roots) != 1
            report.append({"net": net, "terminals": len(terms),
                           "components": len(roots), "ok": not bad})
        return report

    def summary(self):
        return {
            "nets": len(self.net_names),
            "segments": len(self.segments),
            "vias": len(self.vias),
            "fanout": len(self.fanout),
            "failures": self.failures,
            "zones": {k: v for k, v in self.zone_conn.items()},
            "pours": getattr(self, "pours", []),
            "neck_conflicts": len(self.neck_conflicts),
            "dropped_segments": len(getattr(self, "dropped_segments", [])),
            "rips": self.rips,
        }


def _emit_segments_impl(net, layer, width, run):
    """把格点折线合并成共线段。"""
    pts = [mm_of(y, x) for y, x in run]
    out = []
    if len(pts) < 2:
        return out
    start = pts[0]
    d = None
    for i in range(1, len(pts)):
        cur = pts[i]
        nd = ("h" if cur[1] != pts[i - 1][1] else "v")
        if d is None:
            d = nd
        elif nd != d:
            out.append((net, layer, width, start[0], start[1],
                        pts[i - 1][0], pts[i - 1][1]))
            start = pts[i - 1]
            d = nd
    out.append((net, layer, width, start[0], start[1], pts[-1][0], pts[-1][1]))
    return out


def build_router():
    S.build()
    return Router(S.C)


if __name__ == "__main__":
    import time
    t0 = time.time()
    r = build_router()
    print(f"网络 {len(r.net_names)}  焊盘组 {sum(len(v) for v in r.pins.values())}"
          f"  扇出 {len(r.fanout)}  ({time.time() - t0:.1f}s)")
    info = r.run()
    print(f"走线 {info['segments']} 段  过孔 {info['vias']}  "
          f"失败 {len(info['failures'])}  ({time.time() - t0:.1f}s)")
    for net, why in info["failures"]:
        print("   FAIL", net, why)
    for znet, zinfo in info["zones"].items():
        print(f"铺铜 {znet}: 焊盘 {zinfo['pads']}  连通 {zinfo['connected']}"
              f"  缺缝合 {len(zinfo['missing'])}")
        for ref, num in zinfo["missing"][:8]:
            print(f"    MISS {ref}.{num}")
    if info["neck_conflicts"]:
        print("颈缩冲突（通道被异网金属占用）", info["neck_conflicts"], "处")
    rep = r.verify()
    bad = [x for x in rep if not x["ok"]]
    print(f"连通性复核：{len(rep) - len(bad)}/{len(rep)} 网络单连通")
    for x in bad:
        print(f"   OPEN {x['net']}  终端 {x['terminals']} 连通块 {x['components']}")
    import json
    import pathlib
    out = pathlib.Path(__file__).resolve().parents[1] / "build"
    out.mkdir(exist_ok=True)
    (out / "route.json").write_text(json.dumps({
        "summary": info,
        "segments": r.segments,
        "vias": r.vias,
        "fanout": r.fanout,
        "verify": rep,
        "pours": info["pours"],
        "step": STEP,
        "board": [S.BOARD_W, S.BOARD_H, S.BOARD_R],
    }, ensure_ascii=False, indent=1,
        default=lambda o: o.item() if hasattr(o, "item") else str(o)))
    print(f"路由结果 -> {out / 'route.json'}")
    import pickle
    with open(out / "router_state.pkl", "wb") as f:
        pickle.dump({"met": r.met, "blk": r.blk, "vias": r.vias,
                     "segments": r.segments, "terminals": r.terminals,
                     "net_id": r.net_id, "pins_xy": {
                         k: [(p.is_tht, wx, wy, w, h) for _c, p, wx, wy, w, h in v]
                         for k, v in r.pins.items()}}, f, protocol=4)
    print(f"状态快照 -> {out / 'router_state.pkl'}")
    print(f"总耗时 {time.time() - t0:.1f}s")
