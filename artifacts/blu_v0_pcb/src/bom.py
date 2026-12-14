"""BLU v0 PCB —— BOM / 贴片坐标（CPL）/ 制版说明。

输出
----
artifacts/blu_v0_pcb/assembly/bom.csv       分组 BOM（同值同封装合并位号）
artifacts/blu_v0_pcb/assembly/cpl.csv       Pick&Place：位号 / 中心坐标 / 层 / 旋转
artifacts/blu_v0_pcb/fab_notes.md           叠层、工艺、最小线宽/间距、钻孔统计
artifacts/blu_v0_pcb/assembly/bom.xlsx      同上 BOM（若本机有 openpyxl）

坐标与 Gerber 同一套：x 从左端起，y' = BOARD_H - y（y 向上），单位 mm。
元件层只有顶层（v0 单面贴装），底层仅走线与过孔。
"""

from __future__ import annotations
import csv
import json
import pathlib
import sys
from collections import OrderedDict

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE.parent))
import pcbspec as S          # noqa: E402

THICK = 1.6
COPPER_OZ = 1
MIN_TRACE = 0.25
MIN_CLEAR = 0.15
VIA = (0.35, 0.20)


def load_route():
    p = ROOT / "build" / "route.json"
    if not p.exists():
        raise SystemExit("缺 build/route.json —— 先跑 python3 src/router.py")
    return json.loads(p.read_text())


def bom_rows():
    groups = OrderedDict()
    for c in S.C:
        if c.kind == "mech":
            continue
        key = (c.footprint, c.value, c.mpn)
        groups.setdefault(key, []).append(c)
    rows = []
    for i, ((fp, val, mpn), comps) in enumerate(
            sorted(groups.items(), key=lambda kv: (kv[0][0], kv[0][1])), start=1):
        refs = sorted((c.ref for c in comps),
                      key=lambda r: (r[0], int("".join(ch for ch in r if ch.isdigit()) or 0)))
        rows.append({
            "Item": i,
            "Quantity": len(comps),
            "Designator": " ".join(refs),
            "Value": val,
            "Footprint": fp,
            "MPN": mpn,
            "Description": comps[0].desc or comps[0].value,
            "Side": "Top",
        })
    return rows


def write_bom(rows):
    d = ROOT / "assembly"
    d.mkdir(parents=True, exist_ok=True)
    cols = ["Item", "Quantity", "Designator", "Value", "Footprint", "MPN",
            "Description", "Side"]
    with open(d / "bom.csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.DictWriter(f, fieldnames=cols)
        w.writeheader()
        w.writerows(rows)
    try:
        from openpyxl import Workbook
        from openpyxl.styles import Font
    except Exception:
        print("  （无 openpyxl，跳过 bom.xlsx）")
        return
    wb = Workbook()
    ws = wb.active
    ws.title = "BOM"
    ws.append(cols)
    for c in ws[1]:
        c.font = Font(bold=True)
    for r in rows:
        ws.append([r[k] for k in cols])
    for i, wd in enumerate((6, 9, 44, 22, 10, 26, 40, 7), start=1):
        ws.column_dimensions[chr(64 + i)].width = wd
    ws.freeze_panes = "A2"
    wb.save(d / "bom.xlsx")


def write_cpl():
    d = ROOT / "assembly"
    d.mkdir(parents=True, exist_ok=True)
    with open(d / "cpl.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["Designator", "Mid X", "Mid Y", "Layer", "Rotation", "Value", "Footprint"])
        n = 0
        for c in sorted(S.C, key=lambda c: (c.ref[0], int("".join(ch for ch in c.ref if ch.isdigit()) or 0))):
            if c.kind == "mech":
                continue
            if all(p.is_tht for p in c.pads if not p.mech):
                continue          # 插件件手工焊接，不进贴片坐标
            w.writerow([c.ref, f"{c.x:.3f}", f"{S.BOARD_H - c.y:.3f}",
                        "Top", f"{c.rot:g}", c.value, c.footprint])
            n += 1
    return n


def fab_notes(route):
    segs = route["segments"]
    widths = sorted({round(s[2], 3) for s in segs})
    drills = sorted({round(v[3], 3) for v in route["vias"]})
    tht = sorted({round(p.drill, 3) for c in S.C for p in c.pads if p.is_tht and not p.mech})
    npth = sorted({round(p.drill, 3) for c in S.C for p in c.pads if p.mech})
    bad = [v for v in route["verify"] if not v["ok"]]
    lines = [
        "# BLU v0 bench 驱动板 —— 制版说明（fab notes）",
        "",
        "> 本文件由 `src/bom.py` 从 `build/route.json` 与 `src/pcbspec.py` 生成，",
        "> 数字与几何模型同源，不允许手改。",
        "",
        "## 1 叠层与板参数",
        "",
        f"| 项 | 值 |",
        f"| --- | --- |",
        f"| 尺寸 | {S.BOARD_W:g} × {S.BOARD_H:g} mm（圆角 R{S.BOARD_R:g}） |",
        f"| 层数 | 2（F.Cu / B.Cu） |",
        f"| 板厚 | {THICK:g} mm |",
        f"| 铜厚 | {COPPER_OZ} oz（35 µm） |",
        f"| 基材 | FR-4，Tg 150 ℃ 级 |",
        f"| 表面处理 | 建议 ENIG（细间距 QFP48）；HASL 亦可，按厂能力 |",
        f"| 阻焊 | 绿色，双面；过孔盖油（tented） |",
        f"| 字符 | 白色，仅顶层，不含位号字符（见 §4） |",
        "",
        "## 2 工艺能力要求",
        "",
        f"| 项 | 值 | 出处 |",
        f"| --- | --- | --- |",
        f"| 最小线宽 | {min(widths):.2f} mm（量产档 {MIN_TRACE:.2f} 起） | `router.py` WIDTH_OF |",
        f"| 最小铜-铜间距 | {MIN_CLEAR:.2f} mm | `check.py` CLEAR_PAD |",
        f"| 最小过孔 | φ{VIA[0]:.2f} 盘 / φ{VIA[1]:.2f} 孔 | `router.py` VIA_PAD/VIA_DRILL |",
        f"| 走线宽度档位 | {', '.join(f'{w:.2f}' for w in widths)} mm | 功率/地/信号三档 |",
        f"| PTH 钻孔 | {', '.join(f'φ{d:g}' for d in tht)} mm | 插件焊盘 |",
        f"| 过孔钻孔 | {', '.join(f'φ{d:g}' for d in drills)} mm | 层间换层 |",
        f"| NPTH 钻孔 | {', '.join(f'φ{d:g}' for d in npth)} mm | M3 安装孔 |",
        "",
        f"下单时把上表填进「工艺说明」，不要用厂家默认的最小值（默认常是 0.15/0.15，",
        f"本板按 {MIN_CLEAR:.2f} mm 间距设计；线宽/间距按上表，写大了会判 NG）。",
        "",
        "## 3 板面分区（与 07-prototype-v0.md §6 对应）",
        "",
        "| 区 | 内容 | 大致范围 (mm) |",
        "| --- | --- | --- |",
        "| A | 输入与反接保护 | x 6–46, y 56–84 |",
        "| B | H 桥功率级 | x 48–86, y 52–84 |",
        "| C | 栅极驱动与自举 | x 46–68, y 30–52 |",
        "| D | 电流采样与比较器 | x 88–116, y 52–86 |",
        "| E | 逻辑电源 | x 96–116, y 34–50 |",
        "| F | MCU 与时钟 | x 66–100, y 4–32 |",
        "| G | 接口（边缘） | 板边 2.54 mm 排针 |",
        "",
        "## 4 明确未做 / 待标定",
        "",
        "1. **v0.1 铺铜**：底层整板 GND 铺铜 + H 桥区底层 PGND 散热岛（带散热过孔）。",
        "   铺铜是补充（散热/回流/屏蔽）：GND/PGND 连通性仍由走线与过孔承担并已复核；",
        "   被异网铜切断的孤立浮铜已按连通性剔除（dropped 见 §5）；顶层不铺铜。",
        "2. **丝印无量号字符**：本机无 stroke 字体依赖，位号以 `assembly/cpl.csv` 为准；",
        "   丝印只给本体框与 1 脚点，手工装配请对照 cpl.csv。",
        "3. **模拟地/数字地单点**：`AGND` 独立成网，仅经 `R39`（0 Ω）连 `GND`；",
        "   `R40`（0 Ω）把采样电阻星点 `PGND` 连 `GND`。是否装 0 Ω 由实测噪声决定。",
        "4. **数值未定项按文档保持待标定**：匝数 / 电流 / 频率 / 线径 / R_coil 一个都没填，",
        "   见 `README.md §未定项`。功率级元件（Q3/Q4、R9、L1）选型随这些数值走。",
        "5. 本板是 **bench 单元**：不含阵列同步、不含高压隔离、不含载人相关冗余。",
        "",
        "## 5 复核结果（布线器自检）",
        "",
        f"* 铜线段 {len(segs)} 段；过孔 {len(route['vias'])} 个；扇出 {len(route['fanout'])} 条。",
        f"* 网络连通性：{len(route['verify']) - len(bad)}/{len(route['verify'])} 单连通。",
        f"* 布线器参数：STEP={route.get('step')} mm。",
    ]
    if route["summary"].get("rips"):
        lines.append(f"* 拆线重布 {len(route['summary']['rips'])} 次（阻塞网拆掉后回放其余走线重排）。")
    if route["summary"].get("dropped_segments"):
        lines.append("* 幽灵铜审计：剔除 " + str(route["summary"]["dropped_segments"])
                     + " 段未落进铜图的几何段（`_paint` 冲突段，已不写入 Gerber）。")
    for po in route.get("pours", []):
        kind = "散热岛" if po.get("kind") == "thermal" else "铺铜"
        lay = "底层" if po.get("layer") == 1 else "顶层"
        extra = f"，散热过孔 {po.get('vias', 0)} 个" if po.get("kind") == "thermal" else ""
        lines.append(f"* {kind} `{po['net']}`（{lay}）：{po.get('area_mm2', 0)} mm²，"
                     f"矩形 {len(po.get('rects', []))} 个，"
                     f"孤立丢弃 {po.get('dropped_mm2', 0)} mm²{extra}")
    if route["summary"]["failures"]:
        lines.append("* **未布通网络**（必须人工处理后再下单）：")
        for net, why in route["summary"]["failures"]:
            lines.append(f"  - `{net}`：{why}")
    else:
        lines.append("* 未布通网络：无。")
    if bad:
        lines.append("* **连通性未过（同一网络多个铜岛）**：")
        for v in bad:
            lines.append(f"  - `{v['net']}`：{v['components']} 块")
    tht_refs = sorted(c.ref for c in S.C
                      if c.kind != "mech" and all(p.is_tht for p in c.pads if not p.mech))
    lines += [
        "",
        "## 6 装配说明",
        "",
        "* 贴片件（`assembly/cpl.csv` + `assembly/bom.csv`）单面贴装，全部在顶层。",
        f"* 插件件（{', '.join(tht_refs)}）手工焊接；`cpl.csv` 不含它们。",
        "* 丝印只有本体框与 1 脚圆点，位号请对照 `cpl.csv`。",
        "* 0 Ω 跳线 `R39`（AGND–GND）、`R40`（PGND–GND）默认装上；"
        "需要分割地实测时按调试计划拆。",
    ]
    (ROOT / "fab_notes.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    return lines


def main():
    route = load_route()
    S.build()
    rows = bom_rows()
    write_bom(rows)
    n = write_cpl()
    fab_notes(route)
    print(f"BOM {len(rows)} 行 / 贴装位号 {n} 个 / fab_notes.md 已生成")


if __name__ == "__main__":
    main()
