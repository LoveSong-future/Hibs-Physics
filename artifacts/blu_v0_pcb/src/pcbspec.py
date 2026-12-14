"""BLU v0 bench 驱动板 —— 几何模型与网表（唯一权威源）。

电路约束全部出自 docs/hardware/basic-lift-cell/：
  02-circuit-topology.md   串联反绕双线圈 / H 桥 / 采样链 / 电源分层
  03-component-list.md     元件族（不写具体料号）
  04-safety-state-machine.md  失效触发与硬关断路径
  07-prototype-v0.md       v0 定位、电流环、R_ci 接口、布局八原则、验收

本文件只负责两件事：
  1. 每个元件的封装（焊盘几何）与位号、坐标；
  2. 网表（哪个焊盘接哪个网络）。
数值（匝数 / 电流 / 频率 / 线径 / R_coil）按文档要求保持"待标定"，
这里一条都不填。详见 artifacts/blu_v0_pcb/README.md §未定项。

板参数本身不是文档给定值（文档只给布局原则），由本模型选定：
  120 × 90 mm、2 层、1.6 mm FR-4、1 oz 铜。
"""

from __future__ import annotations
import math
from dataclasses import dataclass, field

MM = 1.0

# ---------------------------------------------------------------- 数据模型
@dataclass
class Pad:
    num: str
    net: str | None
    x: float            # 局部坐标，相对元件原点
    y: float
    w: float
    h: float
    shape: str = "rect"   # rect | round | oval
    drill: float = 0.0     # >0 => 通孔
    layer: str = "top"     # top | bottom | tht
    mech: bool = False     # 机械孔：无网络，不参与连接性
    mask: bool = True      # 是否开阻焊

    @property
    def is_tht(self) -> bool:
        return self.drill > 0.0


@dataclass
class Comp:
    ref: str
    footprint: str
    value: str
    x: float
    y: float
    rot: float = 0.0
    side: str = "top"
    pads: list[Pad] = field(default_factory=list)
    mpn: str = "参考选型（待标定）"
    desc: str = ""
    kind: str = "elec"       # elec | mech
    silk_h: float = 0.0      # 丝印框高度；0 = 不画框
    body: tuple = (0.0, 0.0)  # 本体 (宽, 长)，用于丝印与装配图

    def world_pads(self):
        """(pad, wx, wy, w, h) —— 已应用元件旋转。"""
        a = math.radians(self.rot)
        ca, sa = math.cos(a), math.sin(a)
        swap = abs((abs(self.rot) % 180.0) - 90.0) < 1e-9
        out = []
        for p in self.pads:
            rx = p.x * ca - p.y * sa
            ry = p.x * sa + p.y * ca
            w, h = (p.h, p.w) if swap else (p.w, p.h)
            out.append((p, self.x + rx, self.y + ry, w, h))
        return out

    def bbox(self):
        xs, ys = [], []
        for p, wx, wy, w, h in self.world_pads():
            xs += [wx - w / 2, wx + w / 2]
            ys += [wy - h / 2, wy + h / 2]
        if not xs:
            return (self.x, self.y, self.x, self.y)
        return (min(xs), min(ys), max(xs), max(ys))


# ---------------------------------------------------------------- 封装工厂
def _p(num, net, x, y, w, h, shape="rect", drill=0.0, layer="top", mech=False):
    return Pad(str(num), net, x, y, w, h, shape, drill, layer, mech)


def fp_chip(size: str):
    """贴片阻容（英制 0402…2512）。返回 (pads, body_w, body_h)。

    表为 (本体短边, 本体长边)；焊盘沿长边方向分布。
    """
    spec = {
        "0402": (0.50, 1.00),
        "0603": (0.80, 1.60),
        "0805": (1.25, 2.00),
        "1206": (1.60, 3.20),
        "1210": (2.50, 3.20),
        "2512": (3.20, 6.30),
    }[size]
    bw, bl = spec
    pw = bw
    # 焊盘外沿总长 = 本体长 + 0.5 mm（两侧各外伸 0.25）；中间必须留出间距，
    # 否则两焊盘会在内沿相接（solder bridge）。间距取 max(0.30, 0.20*本体长)。
    span = bl + 0.50
    gap = max(0.30, 0.20 * bl)
    pl = round(max(0.35, (span - gap) / 2), 2)
    cx = round((span - pl) / 2, 2)
    pads = [_p(1, None, -cx, 0, pl, pw), _p(2, None, +cx, 0, pl, pw)]
    return pads, bw, bl


def fp_sot23(n: int):
    if n == 3:
        pads = [_p(1, None, -0.95, -1.1, 0.6, 1.1),
                _p(2, None, +0.95, -1.1, 0.6, 1.1),
                _p(3, None, 0.0, +1.1, 0.6, 1.1)]
        return pads, 1.6, 3.0
    xs = [-0.95, 0.0, 0.95]
    pads = [_p(i + 1, None, xs[i], -1.1, 0.6, 1.1) for i in range(3)]
    pads += [_p(i + 4, None, xs[2 - i], +1.1, 0.6, 1.1) for i in range(n - 3)]
    return pads, 1.6, 3.0


def fp_soic(n: int, pitch=1.27, body_w=3.9, pad_l=1.6, pad_w=0.62):
    half = n // 2
    ys = [-(half - 1) * pitch / 2 + i * pitch for i in range(half)]
    pads = []
    for i, y in enumerate(ys):
        pads.append(_p(i + 1, None, -(body_w / 2 + pad_l / 2 - 0.35), y, pad_l, pad_w))
    for i, y in enumerate(reversed(ys)):
        pads.append(_p(half + i + 1, None, +(body_w / 2 + pad_l / 2 - 0.35), y, pad_l, pad_w))
    return pads, body_w + pad_l, half * pitch + pitch


def fp_sot223():
    pads = [_p(1, None, -2.3, -3.25, 1.2, 2.0),
            _p(2, None, 0.0, -3.25, 1.2, 2.0),
            _p(3, None, +2.3, -3.25, 1.2, 2.0),
            _p(4, None, 0.0, +3.1, 3.6, 4.2)]
    return pads, 6.2, 7.2


def fp_d2pak():
    """TO-263：1=G、3=S 在下方，2=D 为大焊盘。"""
    # 大焊盘（2=D）下沿 y=-2.6，与 1/3 脚上沿 y=-2.8 留 0.2 mm 间距
    pads = [_p(1, None, -2.54, -4.6, 1.5, 3.6),
            _p(3, None, +2.54, -4.6, 1.5, 3.6),
            _p(2, None, 0.0, +1.8, 9.4, 8.8)]
    return pads, 10.0, 10.2


def fp_qfp48(pitch=0.5, body=7.0, pad_l=1.5, pad_w=0.3, span=9.0, off=2.80):
    pads = []
    c = span / 2 - pad_l / 2
    for i in range(12):
        pads.append(_p(i + 1, None, -c, off - i * pitch, pad_l, pad_w))
    for i in range(12):
        pads.append(_p(i + 13, None, -off + i * pitch, -c, pad_w, pad_l))
    for i in range(12):
        pads.append(_p(i + 25, None, +c, -off + i * pitch, pad_l, pad_w))
    for i in range(12):
        pads.append(_p(i + 37, None, +off - i * pitch, +c, pad_w, pad_l))
    return pads, body, body


def fp_sma():
    return [_p(1, None, -2.1, 0, 1.6, 1.9), _p(2, None, +2.1, 0, 1.6, 1.9)], 2.6, 4.4


def fp_smb():
    return [_p(1, None, -2.4, 0, 1.8, 2.0), _p(2, None, +2.4, 0, 1.8, 2.0)], 3.4, 5.4


def fp_radial(pitch=5.0, drill=1.3, pad=2.4):
    pads = [_p(1, None, -pitch / 2, 0, pad, pad, "round", drill, "tht"),
            _p(2, None, +pitch / 2, 0, pad, pad, "round", drill, "tht")]
    return pads, pitch + pad, 10.0


def fp_header(n, pitch=2.54):
    pads = [_p(i + 1, None, (i - (n - 1) / 2) * pitch, 0, 1.7, 1.7, "round", 1.0, "tht")
            for i in range(n)]
    return pads, n * pitch, 2.5


def fp_screw2(pitch=5.08):
    pads = [_p(1, None, -pitch / 2, 0, 3.4, 3.4, "round", 1.4, "tht"),
            _p(2, None, +pitch / 2, 0, 3.4, 3.4, "round", 1.4, "tht")]
    return pads, pitch + 3.4, 8.0


def fp_crystal5032():
    pads = [_p(1, None, -1.1, -0.85, 1.4, 1.1), _p(2, None, +1.1, -0.85, 1.4, 1.1),
            _p(3, None, +1.1, +0.85, 1.4, 1.1), _p(4, None, -1.1, +0.85, 1.4, 1.1)]
    return pads, 3.2, 2.5


def fp_testpoint(d=1.7):
    return [_p(1, None, 0, 0, d, d, "round")], d, d


def fp_hole(d=3.2):
    return [_p("MH", None, 0, 0, d, d, "round", d, "tht", mech=True)], d, d


_FP_BUILD = {
    "0402": lambda: fp_chip("0402"), "0603": lambda: fp_chip("0603"),
    "0805": lambda: fp_chip("0805"), "1206": lambda: fp_chip("1206"),
    "1210": lambda: fp_chip("1210"), "2512": lambda: fp_chip("2512"),
    "sot23": lambda: fp_sot23(3), "sot23-5": lambda: fp_sot23(5),
    "sot23-6": lambda: fp_sot23(6), "soic8": lambda: fp_soic(8),
    "sot223": fp_sot223, "d2pak": fp_d2pak, "qfp48": fp_qfp48,
    "sma": fp_sma, "smb": fp_smb, "radial": fp_radial,
    "hdr2": lambda: fp_header(2), "hdr3": lambda: fp_header(3),
    "hdr4": lambda: fp_header(4), "hdr6": lambda: fp_header(6),
    "screw2": fp_screw2, "xtal": fp_crystal5032, "tp": fp_testpoint,
    "hole": fp_hole,
}

BOARD_W, BOARD_H, BOARD_R = 120.0, 90.0, 2.5

# ---------------------------------------------------------------- 网络名
VIN, VINF, VBUS = "VIN", "VIN_F", "VBUS"
GND, PGND, AGND = "GND", "PGND", "AGND"
OUTA, OUTB = "OUT_A", "OUT_B"
PHA, PHB = "PH_A", "PH_B"
GAH, GAL, GBH, GBL = "GATE_AH", "GATE_AL", "GATE_BH", "GATE_BL"
PWM_A, PWM_B = "PWM_A", "PWM_B"
VBA, VBB = "VB_A", "VB_B"
VDRV, VDRV2 = "VCC_DRV", "VCC_DRV2"
ISENSE = "ISENSE"
ISREF = "ISENSE_REF"
COMPO, FAULTN, VREF = "COMP_OUT", "FAULT_N", "VREF"
COMPIN = "COMP_IN"
V3 = "3V3"
VBUS_S = "VBUS_SENSE"
ESTOP = "ESTOP_SENSE"
SD = "DRV_SD"
LED_RUN, LED_FAULT = "LED_RUN_A", "LED_FAULT_A"

C: list[Comp] = []
NOTES: list[str] = []


def build():
    C.clear()

    pads, bw, bh = fp_soic(8)
    # 半桥驱动自定义引脚：1=IN 2=SD 3=VCC 4=HO 5=VS 6=LO 7=COM 8=VB
    # （非某颗具体芯片的官方定义，见 README §引脚约定）

    def add(ref, fp_name, value, x, y, rot=0.0, netmap=None, mpn="参考选型（待标定）",
            desc="", kind="elec", silk=0.0, pads_=None):
        pads, w, h = pads_ if pads_ else _FP_BUILD[fp_name]()
        netmap = netmap or {}
        out = []
        for p in pads:
            net = netmap.get(p.num, p.net) if p.net is None else p.net
            if p.num in netmap:
                net = netmap[p.num]
            out.append(Pad(p.num, net, p.x, p.y, p.w, p.h, p.shape, p.drill,
                           p.layer, p.mech, p.mask))
        C.append(Comp(ref, fp_name, value, x, y, rot, "top", out, mpn, desc, kind,
                      silk, (w, h)))

    # ================= A 区 输入与保护 =================
    add("J1", "screw2", "VIN 5–12 V", 11, 72, netmap={"1": VIN, "2": GND},
        desc="母线输入端子 5.08 mm", silk=8.0)
    add("Q5", "d2pak", "P-MOSFET 反接保护", 27, 74, netmap={"1": "REV_G", "3": VIN, "2": VINF},
        desc="反接保护 P 沟道 MOSFET（参考 30 V 级）", silk=9.5)
    add("F1", "1210", "PTC 自恢复保险", 38, 76, netmap={"1": VINF, "2": VBUS},
        desc="输入保险 PTC")
    add("D2", "smb", "TVS 单向 18 V", 46, 76, rot=90, netmap={"1": VBUS, "2": GND},
        desc="母线过压钳位")
    add("C1", "radial", "470 µF / 25 V", 12, 58, netmap={"1": VBUS, "2": GND}, silk=6.5)
    add("C2", "radial", "470 µF / 25 V", 22, 58, netmap={"1": VBUS, "2": GND}, silk=6.5)
    # 反接保护栅极网络
    add("R16", "0805", "10 k", 27, 63.5, rot=90, netmap={"1": "REV_G", "2": VINF},
        desc="P-MOSFET 栅极下拉（Vgs 取自 VIN）")
    add("D8", "smb", "12 V 齐纳", 34, 63.5, rot=90, netmap={"1": "REV_G", "2": VINF},
        desc="栅源钳位，限制 Vgs ≤ 12 V")

    # ================= B 区 H 桥功率级 =================
    # D2PAK：1=G 3=S 在下方，2=D 为大焊盘（朝上）
    add("Q1", "d2pak", "N-MOSFET 30 V", 62, 76, netmap={"1": GAH, "3": PHA, "2": VBUS},
        desc="H 桥 高边 A（参考 30 V 低 Rds(on)）", silk=9.5)
    add("Q3", "d2pak", "N-MOSFET 30 V", 78, 76, netmap={"1": GAL, "3": PGND, "2": PHA},
        desc="H 桥 低边 A", silk=9.5)
    add("Q2", "d2pak", "N-MOSFET 30 V", 62, 61, netmap={"1": GBH, "3": PHB, "2": VBUS},
        desc="H 桥 高边 B", silk=9.5)
    add("Q4", "d2pak", "N-MOSFET 30 V", 78, 61, netmap={"1": GBL, "3": PGND, "2": PHB},
        desc="H 桥 低边 B", silk=9.5)
    # 栅极串阻 + 下拉（靠近 MOSFET 栅极）
    add("R1", "0805", "10 Ω", 55, 68, rot=90, netmap={"1": "DRV_A_HO", "2": GAH}, desc="栅极串阻 A 高")
    add("R3", "0805", "10 Ω", 71, 68, rot=90, netmap={"1": "DRV_A_LO", "2": GAL}, desc="栅极串阻 A 低")
    add("R2", "0805", "10 Ω", 55, 53, rot=90, netmap={"1": "DRV_B_HO", "2": GBH}, desc="栅极串阻 B 高")
    add("R4", "0805", "10 Ω", 71, 53, rot=90, netmap={"1": "DRV_B_LO", "2": GBL}, desc="栅极串阻 B 低")
    add("R5", "0805", "10 k", 51.5, 68, rot=90, netmap={"1": GAH, "2": PGND}, desc="栅极下拉，防浮空")
    add("R7", "0805", "10 k", 67.5, 68, rot=90, netmap={"1": GAL, "2": PGND})
    add("R6", "0805", "10 k", 51.5, 53, rot=90, netmap={"1": GBH, "2": PGND})
    add("R8", "0805", "10 k", 67.5, 53, rot=90, netmap={"1": GBL, "2": PGND})

    # ================= C 区 栅极驱动与自举 =================
    # IR2104S（SOIC-8）真实引脚：1=VCC 2=IN 3=SD 4=COM 5=LO 6=VS 7=HO 8=VB
    add("U1", "soic8", "IR2104S 半桥驱动 A", 58, 44, pads_=(fp_soic(8)[0], 5.5, 5.5),
        mpn="IR2104STRPBF", netmap={
        "1": VDRV, "2": PWM_A, "3": SD, "4": PGND, "5": "DRV_A_LO", "6": PHA,
        "7": "DRV_A_HO", "8": VBA}, desc="半桥栅极驱动器 A（IR2104S，自举）", silk=6.2)
    add("U2", "soic8", "IR2104S 半桥驱动 B", 58, 33, pads_=(fp_soic(8)[0], 5.5, 5.5),
        mpn="IR2104STRPBF", netmap={
        "1": VDRV2, "2": PWM_B, "3": SD, "4": PGND, "5": "DRV_B_LO", "6": PHB,
        "7": "DRV_B_HO", "8": VBB}, desc="半桥栅极驱动器 B（IR2104S）", silk=6.2)
    add("D3", "sma", "自举二极管", 66, 47, rot=90, netmap={"1": VDRV, "2": VBA}, desc="自举 A")
    add("D4", "sma", "自举二极管", 66, 36, rot=90, netmap={"1": VDRV2, "2": VBB}, desc="自举 B")
    add("C5", "0805", "1 µF / 25 V", 62, 50, netmap={"1": VBA, "2": PHA}, desc="自举电容 A")
    add("C6", "0805", "1 µF / 25 V", 62, 39, netmap={"1": VBB, "2": PHB}, desc="自举电容 B")
    add("C19", "0805", "1 µF / 25 V", 52, 47, netmap={"1": VDRV, "2": PGND})
    add("C20", "0805", "1 µF / 25 V", 52, 36, netmap={"1": VDRV2, "2": PGND})
    # 驱动电源 RC 去耦（每路一份，避免共阻抗）
    add("R24", "0805", "10 Ω", 46, 42, rot=90, netmap={"1": VBUS, "2": VDRV}, desc="驱动电源 RC 滤波 A")
    add("R25", "0805", "10 Ω", 46, 34, rot=90, netmap={"1": VBUS, "2": VDRV2}, desc="驱动电源 RC 滤波 B")
    add("C21", "0805", "1 µF / 25 V", 50, 42, netmap={"1": VDRV, "2": PGND})
    add("C22", "0805", "1 µF / 25 V", 50, 34, netmap={"1": VDRV2, "2": PGND})

    # ================= D 区 电流采样与硬件比较器 =================
    add("R9", "2512", "2 mΩ 1 %", 92, 74, netmap={"1": PGND, "2": "SHUNT_OUT"},
        desc="低边采样电阻，Kelvin 取样", silk=2.0)
    add("R17", "0603", "10 Ω", 97.5, 78, rot=90, netmap={"1": "SHUNT_OUT", "2": "ISENSE_P"},
        desc="Kelvin 取样 + 到 CSA 的 RC")
    add("R18", "0603", "10 Ω", 97.5, 70, rot=90, netmap={"1": PGND, "2": "ISENSE_N"})
    add("C7", "0603", "100 nF", 101, 74, rot=90, netmap={"1": "ISENSE_P", "2": "ISENSE_N"},
        desc="采样差分滤波")
    # INA181A3（SOT-23-6 DBV）真实引脚：1=OUT 2=GND 3=IN+ 4=IN− 5=REF 6=VS；A3 增益 50
    add("U3", "sot23-6", "INA181A3 电流采样 G=50", 106, 74,
        mpn="INA181A3IDBVR", netmap={
        "1": ISENSE, "2": AGND, "3": "ISENSE_P", "4": "ISENSE_N", "5": ISREF, "6": V3},
        desc="电流采样放大器（INA181A3，SOT-23-6，G=50，双向）", silk=3.2)
    add("R31", "0603", "10 k", 112, 78, rot=90, netmap={"1": V3, "2": ISREF}, desc="CSA REF 偏置 1/2 Vcc")
    add("R32", "0603", "10 k", 112, 70, rot=90, netmap={"1": ISREF, "2": AGND})
    add("C26", "0603", "100 nF", 115.5, 74, rot=90, netmap={"1": ISREF, "2": AGND})
    # TLV1701（SOT-23-5 DBV）真实引脚：1=IN+ 2=V− 3=IN− 4=OUT(开漏) 5=V+
    add("U4", "sot23-5", "TLV1701 比较器（过流）", 106, 62,
        mpn="TLV1701AIDBVR", netmap={
        "1": COMPIN, "2": AGND, "3": VREF, "4": COMPO, "5": V3},
        desc="硬件过流比较器（TLV1701，开漏输出，2.2–36 V）", silk=3.2)
    add("R12", "0603", "10 k", 100, 66, rot=90, netmap={"1": V3, "2": VREF})
    add("R13", "0603", "3.3 k", 100, 58, rot=90, netmap={"1": VREF, "2": AGND})
    add("R19", "0603", "100 k", 112, 62, rot=90, netmap={"1": COMPO, "2": VREF}, desc="迟滞反馈")
    add("R20", "0603", "10 k", 112, 56, rot=90, netmap={"1": FAULTN, "2": V3}, desc="开漏故障线上拉")
    add("R26", "0603", "1 k", 96, 62, netmap={"1": ISENSE, "2": COMPIN})
    add("C23", "0603", "1 nF", 96, 58, netmap={"1": COMPIN, "2": AGND})
    add("C8", "0603", "100 nF", 109, 68, netmap={"1": V3, "2": AGND})

    # ================= E 区 逻辑电源 =================
    # AMS1117-3.3（SOT-223）真实引脚：1=GND 2=VOUT 3=VIN 4=TAB(VOUT)
    add("U6", "sot223", "AMS1117-3.3 LDO", 108, 44,
        mpn="AMS1117-3.3", netmap={"1": GND, "2": V3, "3": VBUS, "4": V3},
        desc="3.3 V LDO（AMS1117-3.3，SOT-223）", silk=7.2)
    add("C16", "0805", "10 µF", 100, 47, netmap={"1": VBUS, "2": GND})
    add("C17", "0805", "10 µF", 108, 36, netmap={"1": V3, "2": GND})
    add("C18", "0603", "100 nF", 114, 40, rot=90, netmap={"1": V3, "2": GND})
    add("C29", "0805", "10 µF", 114, 47, rot=90, netmap={"1": VBUS, "2": GND}, desc="LDO 输入储能")

    # ================= F 区 MCU =================
    # STM32F103C8T6（LQFP48）真实引脚按丝印 1..48：1 VBAT, 5/6 PD0/PD1 OSC, 7 NRST,
    # 8 VSSA, 9 VDDA, 10..16 PA0..PA6(ADC0..3/FREQ_IN), 18 PB0, 21/22 PB10/PB11(USART3),
    # 23/24 VSS/VDD, 29/30 PA8/PA9(TIM1_CH1/2), 32 PA11, 34 PA13(SWDIO), 37 PA14(SWCLK),
    # 41..43 PB5/PB6/PB7(I2C1), 44 BOOT0, 47/48 VSS/VDD；20 PB2/BOOT1 接 GND。
    add("U5", "qfp48", "STM32F103C8T6 MCU", 84, 18,
        mpn="STM32F103C8T6", netmap={
        "1": V3, "2": LED_RUN, "3": "NC", "4": "NC", "5": "XTAL_IN", "6": "XTAL_OUT",
        "7": "NRST", "8": AGND, "9": "VDDA", "10": ISENSE, "11": VBUS_S,
        "12": "ADC_TCOIL", "13": "ADC_TFET", "14": "NC", "15": "NC", "16": "FREQ_IN",
        "17": "NC", "18": ESTOP, "19": "NC", "20": GND, "21": "UART_TX", "22": "UART_RX",
        "23": GND, "24": V3, "25": "NC", "26": "NC", "27": "NC", "28": "NC",
        "29": PWM_A, "30": PWM_B, "31": "NC", "32": "EN_GATE", "33": "NC",
        "34": "SWDIO", "35": GND, "36": V3, "37": "SWCLK", "38": "NC",
        "39": "NC", "40": "NC", "41": "IMU_INT", "42": "IMU_SCL", "43": "IMU_SDA",
        "44": "BOOT0", "45": "NC", "46": "NC", "47": GND, "48": V3},
        desc="主控 MCU（STM32F103C8T6，LQFP48；PWM/ADC/I2C/USART/SWD）", silk=8.4)
    for ref, x, y in [("C9", 90, 28), ("C10", 90, 8), ("C11", 76, 28), ("C12", 72, 8)]:
        add(ref, "0603", "100 nF", x, y, rot=90, netmap={"1": V3, "2": GND}, desc="VDD 去耦")
    add("C13", "0805", "4.7 µF", 97.5, 30.5, rot=90, netmap={"1": V3, "2": GND})
    add("Y1", "xtal", "8 MHz", 72, 20, netmap={"1": "XTAL_IN", "2": GND, "3": "XTAL_OUT", "4": GND},
        desc="HSE 晶振（可改用内部 RC）", silk=3.6)
    add("C14", "0603", "20 pF", 72, 26, rot=90, netmap={"1": "XTAL_IN", "2": GND})
    add("C15", "0603", "20 pF", 72, 14, rot=90, netmap={"1": "XTAL_OUT", "2": GND})
    add("R21", "0603", "10 k", 66, 12, rot=90, netmap={"1": "BOOT0", "2": GND}, desc="BOOT0 下拉")
    add("R33", "0603", "10 k", 66, 26, rot=90, netmap={"1": V3, "2": "NRST"}, desc="NRST 上拉")
    add("C24", "0603", "100 nF", 66, 31, rot=90, netmap={"1": "NRST", "2": GND}, desc="NRST 滤波")
    add("R34", "0603", "10 Ω", 100.0, 30.5, rot=90, netmap={"1": V3, "2": "VDDA"}, desc="VDDA 滤波")
    add("C25", "0603", "100 nF", 102.5, 30.5, rot=90, netmap={"1": "VDDA", "2": AGND})
    add("R35", "0603", "100 k", 99.0, 12.5, rot=90, netmap={"1": VBUS, "2": VBUS_S}, desc="母线分压上臂")
    add("R36", "0603", "10 k", 100, 5, rot=90, netmap={"1": VBUS_S, "2": GND}, desc="母线分压下臂")
    add("C27", "0603", "100 nF", 100.5, 8, rot=90, netmap={"1": VBUS_S, "2": GND})
    add("R37", "0603", "10 k", 74, 6, rot=90, netmap={"1": "ESTOP_IN", "2": ESTOP})
    add("R38", "0603", "3.3 k", 70, 6, rot=90, netmap={"1": ESTOP, "2": GND})
    add("C28", "0603", "100 nF", 70, 10, rot=90, netmap={"1": ESTOP, "2": GND})
    add("R22", "0603", "1 k", 99.0, 20.0, rot=90, netmap={"1": LED_RUN, "2": "LED_RUN_K"},
        desc="运行灯限流")
    add("D6", "0603", "LED 绿", 99, 18, netmap={"1": "LED_RUN_K", "2": GND}, desc="运行指示")
    add("R23", "0603", "1 k", 91, 4, rot=90, netmap={"1": V3, "2": LED_FAULT}, desc="故障灯限流")
    add("D7", "0603", "LED 红", 94.5, 4, netmap={"1": LED_FAULT, "2": FAULTN},
        desc="故障指示（开漏低有效）")
    add("R39", "0603", "0 Ω", 84, 34, netmap={"1": AGND, "2": GND},
        desc="模拟地/数字地单点连接（仅此一点）")
    add("R40", "0603", "0 Ω", 87, 74, netmap={"1": PGND, "2": GND},
        desc="功率地/信号地单点连接（在采样电阻处，星点）")

    # ================= G 区 接口 =================
    add("J9", "screw2", "线圈 OUT_A/OUT_B", 110, 84, netmap={"1": OUTA, "2": OUTB},
        desc="双线圈端子（L1↻ 串 L2↺）", silk=8.0)
    add("J2", "hdr4", "SWD", 112, 14, netmap={"1": V3, "2": "SWDIO", "3": "SWCLK", "4": GND},
        desc="SWD 调试口 1×4", silk=6.5)
    add("J3", "hdr2", "NTC 线圈", 104, 26, netmap={"1": "ADC_TCOIL", "2": AGND}, desc="线圈 NTC")
    add("J4", "hdr2", "NTC FET", 109.5, 26, netmap={"1": "ADC_TFET", "2": AGND}, desc="MOSFET NTC")
    add("J5", "hdr2", "Freq in", 104, 20, netmap={"1": "FREQ_IN", "2": GND},
        desc="外部频率计接口（R_ci 诊断）")
    add("J6", "hdr2", "E-stop", 109.5, 20, netmap={"1": "ESTOP_IN", "2": "ESTOP_OUT"},
        desc="硬件急停，串在栅极使能链上")
    add("J7", "hdr4", "UART", 112, 9, netmap={"1": V3, "2": "UART_TX", "3": "UART_RX", "4": GND},
        desc="调试 UART 1×4")
    add("J8", "hdr6", "IMU", 114, 26, rot=90, netmap={"1": V3, "2": GND, "3": "IMU_SCL",
                                                     "4": "IMU_SDA", "5": "IMU_INT", "6": "NC"},
        desc="IMU I2C + 中断 1×6", silk=6.5)
    add("J10", "hdr2", "3V3 aux", 114, 37, netmap={"1": V3, "2": GND}, desc="辅助 3.3 V 输出")
    add("J11", "hdr3", "GND/浮地选择", 40, 8, netmap={"1": GND, "2": "EARTH", "3": "NC"},
        desc="bench 地与外部离子阱共地方式选择（跳线）", silk=6.5)

    # ---- 硬件使能链（不经软件）----
    add("R27", "0603", "1 k", 46, 26, rot=90, netmap={"1": "EN_GATE", "2": "ESTOP_IN"},
        desc="MCU 使能 → 急停")
    add("R28", "0603", "1 k", 46, 22, rot=90, netmap={"1": "ESTOP_OUT", "2": SD},
        desc="急停 → 驱动器 SD")
    add("R29", "0603", "10 k", 42, 22, rot=90, netmap={"1": SD, "2": PGND},
        desc="SD 下拉：链路一断即关断")
    add("R30", "0603", "1 k", 42, 30, rot=90, netmap={"1": FAULTN, "2": "FAULT_SD"},
        desc="比较器故障 → 驱动器 SD（不经 MCU）")
    add("D9", "sma", "肖特基", 38, 34, rot=90, netmap={"1": "FAULT_SD", "2": SD},
        desc="故障与使能线与")

    # ================= 测试点 =================
    for i, (net, x, y, name) in enumerate([
        (VBUS, 20, 40, "VBUS"), (GND, 25, 40, "GND"), (PGND, 30, 40, "PGND"),
        (OUTA, 100, 84, "OUT_A"), (OUTB, 100, 80, "OUT_B"),
        (ISENSE, 88, 68, "ISENSE"), (COMPO, 88, 62, "FAULT"),
        (V3, 88, 44, "3V3"), (SD, 38, 26, "SD"), (AGND, 34, 40, "AGND"),
    ]):
        add(f"TP{i+1}", "tp", name, x, y, netmap={"1": net}, desc=f"测试点 {name}")

    # ================= 安装孔 =================
    for i, (x, y) in enumerate([(4, 4), (116, 4), (4, 86), (116, 86)]):
        add(f"H{i+1}", "hole", "M3 安装孔", x, y, desc="M3 安装孔 φ3.2", kind="mech")
        C[-1].pads = [_p("MH", None, 0, 0, 3.6, 3.6, "round", 3.2, "tht", True)]
        C[-1].silk_h = 0.0

    return C


# ---------------------------------------------------------------- 网表
def net_table():
    nets: dict[str, list[tuple[str, str]]] = {}
    for c in C:
        for p in c.pads:
            if p.mech or p.net in (None, "NC", ""):
                continue
            nets.setdefault(p.net, []).append((c.ref, p.num))
    return nets


def validate():
    errs = []
    # 单焊盘网络白名单：这些网络只到板外（接外部端子/跳线），板上本来就只有一焊盘
    OFF_BOARD = {"EARTH"}
    seen = set()
    for c in C:
        if c.ref in seen:
            errs.append(f"重复位号 {c.ref}")
        seen.add(c.ref)
        for p in c.pads:
            if p.net in (None, "") and not p.mech:
                errs.append(f"{c.ref}.{p.num} 无网络")
    nets = net_table()
    for n, pads in nets.items():
        if len(pads) < 2 and n not in OFF_BOARD:
            errs.append(f"网络 {n} 只有 {len(pads)} 个焊盘: {pads}")
    return errs, nets


if __name__ == "__main__":
    build()
    errs, nets = validate()
    print(f"元件 {len(C)}  网络 {len(nets)}  焊盘 {sum(len(c.pads) for c in C)}")
    for e in errs:
        print("ERR", e)
    if not errs:
        print("网表 OK：无单焊盘网络")
