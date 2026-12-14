"""BLU v0 PCB —— sculta 三维装配模型（与 antigravity_device 同款 3D 表达）。

输入  artifacts/blu_v0_pcb/build/route.json   （router.py 产物）
      artifacts/blu_v0_pcb/src/pcbspec.py      （板几何 / 元件 / 焊盘）
输出  artifacts/blu_v0_pcb/3d/blu_v0_pcb.sculta
      artifacts/blu_v0_pcb/3d/blu_v0_pcb_core.sculta   （去掉接插件与测试点的核心视图）

本脚本只做一件事：把 pcbspec / route.json 里的**已有几何**搬运成 sculta 零件。
不新造任何尺寸。未被文档规定的项（器件本体高度、颜色、材质）是**纯视觉示意**，
写死在 HEIGHT / MAT 表里并在 README §3D 里声明，不影响电气与制板数据。

坐标：pcbspec 的 (x, y) 直接作为 sculta 的 (x, y)，z 轴为板厚方向：
  板         z ∈ [0, 1.6]
  底层铜     z ∈ [0, 0.035]
  顶层铜     z ∈ [1.6, 1.635]
  焊盘/器件  z ≥ 1.6
"""

from __future__ import annotations
import json
import math
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve()
ROOT = HERE.parents[1]              # artifacts/blu_v0_pcb
sys.path.insert(0, str(HERE.parent))
import pcbspec as S                  # noqa: E402

T_BOARD = 1.6
T_COPPER = 0.035
Z_TOP = T_BOARD + T_COPPER / 2       # 顶层铜中心
Z_BOT = T_COPPER / 2                 # 底层铜中心

MAT = {
    "fr4":    ("fr4",    (0.03, 0.19, 0.11), 0.0, 0.55),
    "copper": ("copper", (0.82, 0.52, 0.18), 0.85, 0.32),
    "pad":    ("pad",    (0.92, 0.78, 0.36), 0.98, 0.20),
    "via":    ("via",    (0.80, 0.82, 0.85), 0.95, 0.22),
    "ic":     ("ic",     (0.07, 0.07, 0.08), 0.10, 0.45),
    "res":    ("res",    (0.14, 0.14, 0.15), 0.05, 0.45),
    "cap":    ("cap",    (0.62, 0.45, 0.26), 0.05, 0.50),
    "ind":    ("ind",    (0.30, 0.30, 0.33), 0.45, 0.40),
    "conn":   ("conn",   (0.10, 0.12, 0.16), 0.05, 0.55),
    "term":   ("term",   (0.16, 0.36, 0.24), 0.05, 0.50),
    "metal":  ("metal",  (0.78, 0.80, 0.83), 0.90, 0.25),
    "tp":     ("tp",     (0.90, 0.72, 0.25), 0.95, 0.25),
}

# 本体高度（mm）—— 纯视觉示意，非器件规格书值
HEIGHT = {
    "0402": 0.35, "0603": 0.45, "0805": 0.60, "1206": 0.70,
    "1210": 0.80, "2512": 0.80, "sot23": 1.00, "sot23-5": 1.00,
    "sot23-6": 1.00, "soic8": 1.50, "sot223": 1.65, "d2pak": 4.40,
    "sma": 2.10, "smb": 2.20, "qfp48": 1.00, "xtal": 0.80,
    "radial": 7.50, "hdr2": 2.50, "hdr3": 2.50, "hdr4": 2.50,
    "hdr6": 2.50, "screw2": 10.0, "tp": 0.10,
}

# 分区（与 router.py / bom.py 的 fab_notes 分区一致）
ZONES = [
    ("A", "输入与保护", 6, 46, 56, 84),
    ("B", "H 桥", 48, 86, 52, 84),
    ("C", "栅极驱动与自举", 46, 68, 30, 52),
    ("D", "电流采样与比较器", 88, 116, 52, 86),
    ("E", "逻辑电源", 96, 116, 34, 50),
    ("F", "MCU", 66, 100, 4, 32),
    ("G", "接口与边缘", 96, 118, 4, 34),
]


def zone_of(x, y):
    for z in ZONES:
        _k, _n, x0, x1, y0, y1 = z
        if x0 <= x <= x1 and y0 <= y <= y1:
            return z[0]
    # 兜底：按最近分区中心
    best, bd = "G", 1e9
    for k, _n, x0, x1, y0, y1 in ZONES:
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        d = (x - cx) ** 2 + (y - cy) ** 2
        if d < bd:
            best, bd = k, d
    return best


def mat_expr(name, alpha=1.0):
    _n, col, met, rough = MAT[name]
    extra = f", alpha={alpha}" if alpha < 1.0 else ""
    return f'mat("{name}", color=({col[0]},{col[1]},{col[2]}), metallic={met}, roughness={rough}{extra})'


def f3(v):
    return f"{v:.3f}".rstrip("0").rstrip(".") if "." in f"{v:.3f}" else f"{v:.3f}"


def rrect(w, h, r, n=10):
    pts = []
    cs = [(w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90),
          (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)]
    for cx, cy, a0 in cs:
        for i in range(n + 1):
            a = math.radians(a0 + 90.0 * i / n)
            pts.append((round(cx + r * math.cos(a), 3),
                        round(cy + r * math.sin(a), 3)))
    return pts


def circle(cx, cy, r, n=24, ccw=False):
    seq = range(n) if ccw else range(n - 1, -1, -1)
    return [(round(cx + r * math.cos(2 * math.pi * i / n), 3),
             round(cy + r * math.sin(2 * math.pi * i / n), 3)) for i in seq]


def box_part(sx, sy, sz, x, y, z, m, rot_deg=0.0):
    s = f"box({f3(sx)}, {f3(sy)}, {f3(sz)})"
    if rot_deg:
        s += f" | rot(0,0,{f3(rot_deg)})"
    s += f" | move({f3(x)}, {f3(y)}, {f3(z)})"
    return s + " | " + mat_expr(m)


def cyl_part(r, h, x, y, z, m, segs=20):
    return (f"cyl({f3(r)}, {f3(h)}, segs={segs}) | move({f3(x)}, {f3(y)}, {f3(z)}) | "
            + mat_expr(m))


def build_model(core=False):
    S.build()
    route_path = ROOT / "build" / "route.json"
    route = json.loads(route_path.read_text()) if route_path.exists() else None
    out = ['units("mm")',
           "# BLU v0 bench 驱动板 —— 三维装配模型（自动生成，勿手改）",
           "# 生成器 artifacts/blu_v0_pcb/src/model3d.py",
           "# 尺寸全部来自 pcbspec.py / route.json；本体高度与颜色为视觉示意。",
           ""]

    # ---- 01 板（圆角 + 4 个 M3 安装孔）
    rect = rrect(S.BOARD_W, S.BOARD_H, S.BOARD_R)
    # pcbspec 的板坐标原点在左下角 (0..120, 0..90)，sculta 里平移到板中心
    poly = "[" + ",".join(f"({f3(x + S.BOARD_W / 2)},{f3(y + S.BOARD_H / 2)})"
                          for x, y in rect) + "]"
    out.append("# ---------------------------------------------------------------- 01 基板 FR-4 1.6 mm")
    brd = f"extrude2d({poly}, 0, {T_BOARD})"
    for c in S.C:
        if c.kind == "mech" and c.footprint == "hole":
            brd += (f" | cut(cyl(1.6, {T_BOARD + 2.0}, segs=28) | "
                    f"move({f3(c.x)}, {f3(c.y)}, {f3(T_BOARD / 2)}))")
    brd += " | " + mat_expr("fr4") + ' | group("board")'
    out.append("board = " + brd)
    out.append("")

    # ---- 02 铜走线
    if route:
        out.append("# ---------------------------------------------------------------- 02 铜箔走线（router.py 输出）")
        for layer, tag, zc in ((0, "top", Z_TOP), (1, "bot", Z_BOT)):
            segs = [s for s in route["segments"] if s[1] == layer]
            out.append(f"# 层 {'顶层' if layer == 0 else '底层'}：{len(segs)} 段")
            for i, (_net, _L, w, x1, y1, x2, y2) in enumerate(segs):
                dx, dy = x2 - x1, y2 - y1
                ln = math.hypot(dx, dy)
                if ln < 1e-6:
                    continue
                ang = math.degrees(math.atan2(dy, dx))
                cx, cy = (x1 + x2) / 2, (y1 + y2) / 2
                out.append(f"cu_{tag}_{i} = {box_part(ln + w, w, T_COPPER, cx, cy, zc, 'copper', ang)}"
                           f' | group("copper_{tag}")')
        out.append("")

        # ---- 03 焊盘
        out.append("# ---------------------------------------------------------------- 03 焊盘（顶层 / 底层）")
        n_pad = 0
        for c in S.C:
            if c.kind == "mech":
                continue
            for p, wx, wy, w, h in c.world_pads():
                if p.mech:
                    continue
                lay = "bottom" if (not p.is_tht and p.layer == "bottom") else "top"
                zc = Z_TOP + 0.01 if lay == "top" else Z_BOT - 0.01
                if p.shape == "round":
                    prim = cyl_part(max(w, h) / 2, T_COPPER + 0.02, wx, wy, zc, "pad", 18)
                else:
                    prim = box_part(w, h, T_COPPER + 0.02, wx, wy, zc, "pad")
                    if p.is_tht:
                        # 通孔焊盘：再加一段孔壁圆柱，视觉上穿透板厚
                        prim = (f'box({f3(w)}, {f3(h)}, {T_BOARD + 0.03}) | move({f3(wx)}, {f3(wy)}, {T_BOARD / 2}) | '
                                + mat_expr("pad") + f" | add({prim})")
                out.append(f"pad_{n_pad} = {prim} | group(\"pads\")")
                n_pad += 1
        out.append("")

        # ---- 04 过孔
        out.append("# ---------------------------------------------------------------- 04 过孔（缝合 / 换层）")
        for i, v in enumerate(route["vias"]):
            _net, vx, vy, _drill, pad = v
            out.append(f"via_{i} = {cyl_part(pad / 2, T_BOARD + 0.05, vx, vy, T_BOARD / 2, 'via', 16)}"
                       f' | group("vias")')
        out.append("")

    # ---- 04b 铺铜（v0.1）：底层 GND 铺铜 + PGND 散热岛
    if route and route.get("pours"):
        out.append("# ---------------------------------------------------------------- 06 铺铜（底层 GND + PGND 散热岛）")
        for pi, po in enumerate(route["pours"]):
            if po.get("layer") != 1:
                continue
            for j, (x0, y0, x1, y1) in enumerate(po.get("rects", [])):
                cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
                out.append(f"pour_{pi}_{j} = "
                           f"{box_part(x1 - x0, y1 - y0, T_COPPER, cx, cy, Z_BOT, 'copper')}"
                           f' | group("pour")')
        out.append("")

    # ---- 05 元件本体（按功能区）
    out.append("# ---------------------------------------------------------------- 05 元件本体（按功能区 A–G）")
    for c in S.C:
        if c.kind == "mech":
            continue
        if core and c.footprint in ("screw2", "hdr2", "hdr3", "hdr4", "hdr6", "tp"):
            continue
        z = zone_of(c.x, c.y)
        bw = c.body[0] if c.body else 0.0
        bh = c.body[1] if c.body else 0.0
        if bw <= 0 or bh <= 0:
            xs = [q[1] for q in c.world_pads()]
            ys = [q[2] for q in c.world_pads()]
            if xs:
                bw = max(xs) - min(xs) + 2.0
                bh = max(ys) - min(ys) + 2.0
            else:
                bw, bh = 2.0, 2.0
        h = HEIGHT.get(c.footprint, 1.0)
        if c.footprint == "radial":
            m, prim = "cap", cyl_part(min(bw, bh) / 2, h, c.x, c.y, T_BOARD + h / 2, "cap", 24)
        elif c.footprint in ("tp",):
            m, prim = "tp", cyl_part(max(bw, bh) / 2, 0.12, c.x, c.y, T_BOARD + 0.06, "tp", 16)
        elif c.footprint.startswith("hdr") or c.footprint == "screw2":
            m = "term" if c.footprint == "screw2" else "conn"
            prim = box_part(bw, bh, h, c.x, c.y, T_BOARD + h / 2, m, c.rot)
        else:
            if c.footprint.startswith(("0402", "0603", "0805", "1206", "1210", "2512")):
                m = "cap" if (c.value and any(u in c.value for u in ("F", "nF", "pF", "uF"))) else "res"
            elif c.footprint in ("sma", "smb"):
                m = "res"
            elif c.footprint in ("qfp48", "soic8", "sot23-5", "sot23-6", "sot23", "sot223", "d2pak"):
                m = "ic" if c.footprint in ("qfp48", "soic8", "sot23-5", "sot23-6") else "ic"
            elif c.footprint == "xtal":
                m = "metal"
            else:
                m = "res"
            prim = box_part(bw, bh, h, c.x, c.y, T_BOARD + h / 2, m, c.rot)
        out.append(f"part_{c.ref} = {prim} | group(\"zone_{z}\")")
    out.append("")
    return "\n".join(out) + "\n"


def main():
    d = ROOT / "3d"
    d.mkdir(parents=True, exist_ok=True)
    for core, name in ((False, "blu_v0_pcb.sculta"), (True, "blu_v0_pcb_core.sculta")):
        txt = build_model(core=core)
        (d / name).write_text(txt)
        n_part = sum(1 for ln in txt.splitlines() if ln and " = " in ln and not ln.startswith("#"))
        print(f"{d / name}  {n_part} 零件  {len(txt) / 1024:.0f} KB")


if __name__ == "__main__":
    main()
