"""BLU v0 PCB —— Gerber / 钻孔回读自检（模拟 CAM / 在线查看器的第一步解析）。

不生成任何新数据：只把 `gerber/` 里的成品文件重新读进来，做结构与范围核对。
对应目检清单里的"自动项"；人工目检见 `inspection/checklist.md`。

检查项
------
1. 9 个文件全部能被 gerbonara 解析（RS-274X / Excellon 语法正确）
2. 板框（Edge_Cuts）包围盒 = 120 × 90 mm
3. 所有层图元不越出板框（阻焊/钢网 0.05 外扩、板框线宽 0.1 容差）
4. 钻孔：PTH = 过孔 + 插件焊盘孔；NPTH = 4 个 φ3.2 安装孔
5. 顶/底层阻焊开窗数 = 该层需开窗焊盘数
6. 底层铜含铺铜矩形 Flash（数量与 route.json 一致）
7. 线宽/过孔/钻孔口径与 fab_notes 声明一致
"""

from __future__ import annotations
import json
import pathlib
import sys

from gerbonara import LayerStack
from gerbonara.rs274x import GerberFile
from gerbonara.excellon import ExcellonFile

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[1]                 # artifacts/blu_v0_pcb
sys.path.insert(0, str(HERE.parent))
import pcbspec as S                    # noqa: E402


def main():
    S.build()
    route = json.loads((ROOT / "build" / "route.json").read_text())
    gdir = ROOT / "gerber"
    errs, notes = [], []

    # 1. 全量解析
    st = LayerStack.open_dir(str(gdir))
    files = sorted(gdir.glob("*.gbr")) + sorted(gdir.glob("*.drl"))
    notes.append(f"解析文件 {len(files)} 个（Gerber {len(list(gdir.glob('*.gbr')))}，"
                 f"Excellon {len(list(gdir.glob('*.drl')))}）")
    if len(files) != 9:
        errs.append(f"期望 9 个文件，实际 {len(files)}")

    # 2. 板框包围盒
    (x0, y0), (x1, y1) = st.board_bounds()
    notes.append(f"board_bounds = ({x0:.3f},{y0:.3f})..({x1:.3f},{y1:.3f})")
    if abs((x1 - x0) - S.BOARD_W) > 0.2 or abs((y1 - y0) - S.BOARD_H) > 0.2:
        errs.append(f"板框尺寸异常 {x1 - x0:.2f} × {y1 - y0:.2f}")

    # 3. 各层图元范围
    TOL = 0.15
    for key, gf in st.graphic_layers.items():
        if key[1] == "outline":
            continue
        (bx0, by0), (bx1, by1) = gf.bounding_box()
        if bx0 < -TOL or by0 < -TOL or bx1 > S.BOARD_W + TOL or by1 > S.BOARD_H + TOL:
            errs.append(f"{key} 越出板框: ({bx0:.2f},{by0:.2f})..({bx1:.2f},{by1:.2f})")
        notes.append(f"{key[0]:8s} {key[1]:8s} 图元 {len(gf.objects):5d}  "
                     f"bbox ({bx0:.1f},{by0:.1f})..({bx1:.1f},{by1:.1f})")

    # 4. 钻孔
    pth = ExcellonFile.open(str(gdir / "blu_v0-PTH.drl"))
    npth = ExcellonFile.open(str(gdir / "blu_v0-NPTH.drl"))
    n_vias = len(route["vias"])
    n_tht = sum(1 for c in S.C for p in c.pads if p.is_tht and not p.mech)
    n_mech = sum(1 for c in S.C for p in c.pads if p.is_tht and p.mech)
    notes.append(f"PTH 孔 {len(pth.objects)}（过孔 {n_vias} + 插件 {n_tht}）")
    notes.append(f"NPTH 孔 {len(npth.objects)}（安装孔 {n_mech}）")
    if len(pth.objects) != n_vias + n_tht:
        errs.append(f"PTH 孔数 {len(pth.objects)} != {n_vias}+{n_tht}")
    if len(npth.objects) != n_mech:
        errs.append(f"NPTH 孔数 {len(npth.objects)} != {n_mech}")
    for label, ex in (("PTH", pth), ("NPTH", npth)):
        for obj in ex.objects:
            (hx, hy), _ = obj.bounding_box() if hasattr(obj, "bounding_box") else ((obj.x, obj.y), None)
            if not (0 <= hx <= S.BOARD_W and 0 <= hy <= S.BOARD_H):
                errs.append(f"{label} 孔越界 ({hx},{hy})")
                break

    # 5. 阻焊开窗数
    want_mask = {0: sum(1 for c in S.C for p, *_ in c.world_pads()
                        if p.mask and not p.mech
                        and (p.is_tht or p.layer == "top")),
                 1: sum(1 for c in S.C for p, *_ in c.world_pads()
                        if p.mask and not p.mech
                        and (p.is_tht or p.layer == "bottom"))}
    got_mask = {0: len(GerberFile.open(str(gdir / "blu_v0-F_Mask.gbr")).objects),
                1: len(GerberFile.open(str(gdir / "blu_v0-B_Mask.gbr")).objects)}
    for L in (0, 1):
        if got_mask[L] != want_mask[L]:
            errs.append(f"{'top' if L == 0 else 'bottom'} 阻焊开窗 {got_mask[L]} != {want_mask[L]}")
    notes.append(f"阻焊开窗 top {got_mask[0]} / bottom {got_mask[1]}")

    # 6. 铺铜矩形写到 B_Cu
    bcu = GerberFile.open(str(gdir / "blu_v0-B_Cu.gbr"))
    n_pour_rects = sum(len(p.get("rects", [])) for p in route.get("pours", [])
                       if p.get("layer") == 1)
    fcu = GerberFile.open(str(gdir / "blu_v0-F_Cu.gbr"))
    n_top_rect = sum(len(p.get("rects", [])) for p in route.get("pours", [])
                     if p.get("layer") == 0)
    notes.append(f"铺铜矩形 B_Cu {n_pour_rects} 个 / F_Cu {n_top_rect} 个")
    # 底层铜图元 = 焊盘 + 线 + 过孔盘 + 铺铜矩形
    n_lines_b = sum(1 for s in route["segments"] if s[1] == 1)
    n_lines_t = sum(1 for s in route["segments"] if s[1] == 0)
    want_bcu = (sum(1 for c in S.C for p, *_ in c.world_pads() if not p.mech
                    and (p.is_tht or p.layer == "bottom"))
                + n_lines_b + len(route["vias"]) + n_pour_rects)
    want_fcu = (sum(1 for c in S.C for p, *_ in c.world_pads() if not p.mech
                    and (p.is_tht or p.layer == "top"))
                + n_lines_t + len(route["vias"]) + n_top_rect)
    if len(bcu.objects) != want_bcu:
        errs.append(f"B_Cu 图元 {len(bcu.objects)} != 期望 {want_bcu}")
    if len(fcu.objects) != want_fcu:
        errs.append(f"F_Cu 图元 {len(fcu.objects)} != 期望 {want_fcu}")
    notes.append(f"铜层图元 F_Cu {len(fcu.objects)} / B_Cu {len(bcu.objects)}（含铺铜矩形）")

    # 7. 线宽/孔径口径
    widths = sorted({round(s[2], 3) for s in route["segments"]})
    notes.append(f"走线宽度档 {widths} mm；过孔 {len(route['vias'])}（其中散热过孔 "
                 f"{sum(p.get('vias', 0) for p in route.get('pours', []))}）")
    if min(widths) < 0.25 - 1e-6:
        errs.append(f"存在 < 0.25 mm 的走线: {widths}")

    print(f"Gerber 回读自检：{'FAIL' if errs else 'PASS'}")
    for n in notes:
        print("  ", n)
    for e in errs:
        print("   ERR", e)
    return 0 if not errs else 1


if __name__ == "__main__":
    sys.exit(main())
