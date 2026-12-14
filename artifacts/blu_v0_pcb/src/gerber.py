"""BLU v0 PCB —— Gerber（RS-274X）与 Excellon 钻孔输出。

输入  artifacts/blu_v0_pcb/build/route.json    （router.py 产物：铜线段 / 过孔 / 复核）
输出  artifacts/blu_v0_pcb/gerber/*.gbr, *.drl

坐标约定
--------
PCB 设计坐标原点在板左下角、y 轴朝下（与几何模型一致）；Gerber 是 y 轴朝上，
所以输出统一做 y' = BOARD_H - y。所有层与 CPL 用同一套变换，不会出现镜像。

本文件**只做数据搬运**：几何、网表、线宽、铺铜矩形全部来自 pcbspec.py / router.py，
这里不引入任何新的物理参数。

v0.1：底层有整板 GND 铺铜 + H 桥区 PGND 散热岛（矩形 Flash 输出到 B_Cu）。

明确不做（见 README §未定项 / §边界）：
  * 不做顶层铺铜；GT 不铺铜（铺铜为补充，连通性仍由走线复核）。
  * 丝印不含位号字符（无 stroke 字体依赖），位号见 assembly/cpl.csv。
  * 不做阻抗控制 / 不指定表面处理（在 fab_notes.md 里给选项）。
"""

from __future__ import annotations
import json
import math
import pathlib
import sys

from gerbonara.apertures import CircleAperture, ObroundAperture, RectangleAperture
from gerbonara.cam import FileSettings
from gerbonara.excellon import ExcellonFile, ExcellonTool
from gerbonara.excellon import Flash as DrillFlash
from gerbonara.graphic_objects import Flash, Line
from gerbonara.rs274x import GerberFile
from gerbonara.utils import MM

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[1]              # artifacts/blu_v0_pcb
sys.path.insert(0, str(HERE.parent))
import pcbspec as S                  # noqa: E402

MASK_EXPANSION = 0.05    # 阻焊开窗单边外扩
SILK_W = 0.15
EDGE_W = 0.10
FAB = "blu_v0"


def G(x, y):
    """设计坐标 -> Gerber 坐标（y 轴翻正）。"""
    return (round(x, 4), round(S.BOARD_H - y, 4))


def _settings():
    return FileSettings(unit=MM, number_format=(4, 4))


def _ap_pad(shape, w, h, grow=0.0):
    w, h = w + 2 * grow, h + 2 * grow
    if shape == "round" or abs(w - h) < 1e-9:
        return CircleAperture(w / 2, unit=MM)
    if shape == "oval":
        return ObroundAperture(w, h, unit=MM)
    return RectangleAperture(w, h, unit=MM)


def _circle(cx, cy, r, n=48):
    """把圆近似成折线点列（Gerber 里用线段画，避免 Arc 方向/镜像错误）。"""
    return [(cx + r * math.cos(2 * math.pi * i / n),
             cy + r * math.sin(2 * math.pi * i / n)) for i in range(n + 1)]


def _polyline(gf, pts, width, closed=False):
    ap = CircleAperture(width / 2, unit=MM)
    seq = list(pts) + ([pts[0]] if closed else [])
    for (x1, y1), (x2, y2) in zip(seq, seq[1:]):
        a, b = G(x1, y1), G(x2, y2)
        if abs(a[0] - b[0]) < 1e-9 and abs(a[1] - b[1]) < 1e-9:
            continue
        gf.objects.append(Line(a[0], a[1], b[0], b[1], ap))


def _rounded_rect(w, h, r, n=24):
    """圆角矩形外轮廓点列（顺序：逆时针无关，只用于画线）。"""
    pts = []
    for cx, cy, a0 in ((r, r, 180), (w - r, r, 270), (w - r, h - r, 0), (r, h - r, 90)):
        for i in range(n + 1):
            a = math.radians(a0 + 90.0 * i / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


# ---------------------------------------------------------------- 层
def emit_copper(route, layer, comps):
    gf = GerberFile()
    for c in comps:
        for p, wx, wy, w, h in c.world_pads():
            if p.mech:
                continue
            layers = (0, 1) if p.is_tht else ((0,) if p.layer == "top" else (1,))
            if layer not in layers:
                continue
            x, y = G(wx, wy)
            gf.objects.append(Flash(x, y, _ap_pad(p.shape, w, h)))
    for net, L, width, x1, y1, x2, y2 in route["segments"]:
        if L != layer:
            continue
        a, b = G(x1, y1), G(x2, y2)
        gf.objects.append(Line(a[0], a[1], b[0], b[1],
                               CircleAperture(width / 2, unit=MM)))
    for net, x, y, drill, pad in route["vias"]:
        gx, gy = G(x, y)
        gf.objects.append(Flash(gx, gy, CircleAperture(pad / 2, unit=MM)))
    # v0.1 铺铜：底层 GND 铺铜 + PGND 散热岛（矩形填充，坐标同源 route.json）
    for p in route.get("pours", []):
        if p.get("layer") != layer:
            continue
        for x0, y0, x1, y1 in p.get("rects", []):
            w, h = x1 - x0, y1 - y0
            if w <= 0 or h <= 0:
                continue
            gx, gy = G((x0 + x1) / 2, (y0 + y1) / 2)
            gf.objects.append(Flash(gx, gy, RectangleAperture(w, h, unit=MM)))
    return gf


def emit_mask(route, layer, comps):
    gf = GerberFile()
    for c in comps:
        for p, wx, wy, w, h in c.world_pads():
            if p.mech or not p.mask:
                continue
            layers = (0, 1) if p.is_tht else ((0,) if p.layer == "top" else (1,))
            if layer not in layers:
                continue
            x, y = G(wx, wy)
            gf.objects.append(Flash(
                x, y, _ap_pad(p.shape, w, h, MASK_EXPANSION)))
    # 过孔盖油（tented），不出开窗；REACH 端需可测的测试点已在元件层。
    return gf


def emit_paste(comps):
    gf = GerberFile()
    for c in comps:
        for p, wx, wy, w, h in c.world_pads():
            if p.mech or p.is_tht or p.layer != "top":
                continue
            x, y = G(wx, wy)
            gf.objects.append(Flash(x, y, _ap_pad(p.shape, w, h)))
    return gf


def _ic_like(fp):
    return fp in ("qfp48", "soic8", "sot23", "sot23-5", "sot23-6",
                  "sot223", "d2pak")


def emit_silk(comps):
    gf = GerberFile()
    for c in comps:
        bw, bl = c.body
        if c.kind == "mech" or bw <= 0 or bl <= 0:
            continue
        # 小本体（0402/0603）不画外框，避免丝印压焊盘
        if min(bw, bl) < 1.15:
            continue
        inset = 0.06
        hw, hl = max(bw / 2 - inset, 0.18), max(bl / 2 - inset, 0.18)
        a = math.radians(c.rot)
        ca, sa = math.cos(a), math.sin(a)

        def w2(lx, ly):
            return (c.x + lx * ca - ly * sa, c.y + lx * sa + ly * ca)

        pts = [w2(-hw, -hl), w2(hw, -hl), w2(hw, hl), w2(-hw, hl)]
        _polyline(gf, pts, SILK_W, closed=True)
        # 1 脚标记：本体外角一个小实心点
        if _ic_like(c.footprint):
            dx, dy = w2(-hw - 0.55, -hl - 0.35)
            gx, gy = G(dx, dy)
            gf.objects.append(Flash(gx, gy, CircleAperture(0.22, unit=MM)))
    return gf


def emit_edge(comps):
    gf = GerberFile()
    _polyline(gf, _rounded_rect(S.BOARD_W, S.BOARD_H, S.BOARD_R), EDGE_W,
              closed=True)
    for c in comps:
        if c.kind != "mech":
            continue
        for p, wx, wy, w, h in c.world_pads():
            if not p.mech:
                continue
            _polyline(gf, [(wx + dx, wy + dy) for dx, dy in _circle(0, 0, p.drill / 2)], EDGE_W,
                      closed=True)
    return gf


def emit_drill(route, comps, plated=True):
    tools = {}
    dr = ExcellonFile()
    if plated:
        for net, x, y, drill, pad in route["vias"]:
            t = tools.setdefault(round(drill, 3),
                                 ExcellonTool(drill, plated=True, unit=MM))
            gx, gy = G(x, y)
            dr.objects.append(DrillFlash(gx, gy, t))
        for c in comps:
            for p, wx, wy, w, h in c.world_pads():
                if not p.is_tht or p.mech:
                    continue
                t = tools.setdefault(round(p.drill, 3),
                                     ExcellonTool(p.drill, plated=True, unit=MM))
                gx, gy = G(wx, wy)
                dr.objects.append(DrillFlash(gx, gy, t))
    else:
        for c in comps:
            for p, wx, wy, w, h in c.world_pads():
                if not (p.is_tht and p.mech):
                    continue
                t = tools.setdefault(round(p.drill, 3),
                                     ExcellonTool(p.drill, plated=False, unit=MM))
                gx, gy = G(wx, wy)
                dr.objects.append(DrillFlash(gx, gy, t))
    return dr, sorted(tools)


def main():
    build = ROOT / "build" / "route.json"
    if not build.exists():
        raise SystemExit("缺 build/route.json —— 先跑 python3 src/router.py")
    route = json.loads(build.read_text())
    S.build()
    comps = S.C

    out = ROOT / "gerber"
    out.mkdir(parents=True, exist_ok=True)
    st = _settings()

    files = {
        f"{FAB}-F_Cu.gbr": emit_copper(route, 0, comps),
        f"{FAB}-B_Cu.gbr": emit_copper(route, 1, comps),
        f"{FAB}-F_Mask.gbr": emit_mask(route, 0, comps),
        f"{FAB}-B_Mask.gbr": emit_mask(route, 1, comps),
        f"{FAB}-F_Paste.gbr": emit_paste(comps),
        f"{FAB}-F_Silkscreen.gbr": emit_silk(comps),
        f"{FAB}-Edge_Cuts.gbr": emit_edge(comps),
    }
    for name, gf in files.items():
        gf.save(str(out / name), settings=st)
        print(f"  {name:32s} {len(gf.objects):6d} 个图元")

    pth, ptools = emit_drill(route, comps, plated=True)
    pth.save(str(out / f"{FAB}-PTH.drl"))
    npth, ntools = emit_drill(route, comps, plated=False)
    npth.save(str(out / f"{FAB}-NPTH.drl"))
    print(f"  {'%s-PTH.drl' % FAB:32s} {len(pth.objects):6d} 孔 ({len(ptools)} 种刀)")
    print(f"  {'%s-NPTH.drl' % FAB:32s} {len(npth.objects):6d} 孔 ({len(ntools)} 种刀)")
    print(f"钻孔刀径 PTH: {ptools}")
    print(f"钻孔刀径 NPTH: {ntools}")


if __name__ == "__main__":
    main()
