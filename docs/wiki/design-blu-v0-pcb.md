---
title: BLU v0 bench 驱动板 —— 可下单 PCB 工程包（Gerber/BOM/3D）
source: session
created: 2026-12-14
last_confirmed: 2026-12-14
audience: self
stage: current
status: current
confidence: medium
entity_type: protocol
tags: [hardware, antigravity, lift-cell, blu, pcb, gerber, bom, 3d-model, sculta]
---

# BLU v0 bench 驱动板 —— 可下单 PCB 工程包

## 1. 定位

把 `docs/hardware/basic-lift-cell/` 里已经写定的**单 BLU bench 单元**电路落成
可下单制造文件：Gerber（RS-274X）+ Excellon 钻孔 + BOM + 贴片坐标 + 3D 装配。
只做一块单板（一个 H 桥驱动一组串联反绕双线圈），不做阵列、不做载人版本。

产物在 `artifacts/blu_v0_pcb/`，唯一权威源是 `src/pcbspec.py`（几何 + 网表）
与 `src/router.py`（2 层栅格 A* 布线）。所有下游（Gerber / BOM / fab_notes / 3D）
只读它们的产物，不复制几何。详见 `artifacts/blu_v0_pcb/README.md`。

## 2. 依据（不新造物理参数）

| 主题 | 出处 |
| --- | --- |
| 串联反绕双线圈、单 H 桥、`V_AB≈(2D-1)V_BUS`、电流纹波 | `02-circuit-topology.md`、`07-prototype-v0.md` |
| 采样链 R9(2 mΩ 2512) Kelvin → R17/R18 10 Ω → U3 CSA；U3→U5.ADC 与 R26→比较器 | `02-circuit-topology.md` |
| 电源分层：VBUS→Q5 反接保护→VIN→U6 LDO 3V3；VCC_DRV→自举 C19–C22 | `02-circuit-topology.md` |
| 硬关断不经软件：U5.EN_GATE→R27→J6(ESTOP)→R28→SD；R29 下拉；FAULTN→R30→D9 | `04-safety-state-machine.md`、`07-prototype-v0.md` |
| 元件族（不给料号；匝数/电流/频率/线径/R_coil 待标定，不填默认值） | `03-component-list.md` |
| 布局八原则（功率/驱动/采样/地分区、单点接地） | `07-prototype-v0.md` §6 |
| 验收 V0.0–V0.7（本板是 V0.0/V0.1 硬件载体） | `07-prototype-v0.md` §7 |

板参数文档未规定，由本模型选定：**120 × 90 mm、2 层、1.6 mm FR-4、1 oz、圆角 R2.5、
四角 M3 φ3.2 NPTH**；最小线宽 0.25 / 间距 0.15 / 过孔 φ0.35 盘 φ0.20 孔；
走线档 0.25 / 0.40 / 0.50 / 0.60 mm。

## 3. 规模与分区

108 元件（104 电气 + 4 机械）/ 285 焊盘 / 61 网络。

| 区 | 内容 | 范围 (mm) |
| --- | --- | --- |
| A | 输入与反接保护（J1, F1, Q5, D2, C1/C2, R1/R2…） | x 6–46, y 56–84 |
| B | H 桥功率级（Q1–Q4 D2PAK, R5–R8 采样电阻） | x 48–86, y 52–84 |
| C | 栅极驱动与自举（U1/U2, D3–D8, C19–C22, R3/R4/R13…） | x 46–68, y 30–52 |
| D | 电流采样与比较器（U3, U4, R9, R17/R18, R24–R26…） | x 88–116, y 52–86 |
| E | 逻辑电源（U6 LDO, C16–C18, C29, J10） | x 96–116, y 34–50 |
| F | MCU 与时钟（U5 QFP48, Y1, C9–C15, R21/R23/R33/R34/R35/R36…） | x 66–100, y 4–32 |
| G | 接口（J2/J3/J4/J5/J6/J7 排针, J8 IMU, J9 线圈端子, J11 GND/浮地选择） | 板边 |

接地：**AGND 独立成网**，仅经 `R39`(0 Ω) 连 `GND`；`R40`(0 Ω) 把采样星点 `PGND` 连 `GND`；
`J11`（`1=GND 2=EARTH 3=NC`）切换 bench 共地 / 外部浮地。v0.1 底层有 GND 铺铜 + PGND 散热岛（见 §5），连通性仍由走线复核。

**参考选型与真实引脚（v0.1 已按数据手册核对，BOM MPN 已填）**：
U1/U2 = **IR2104S**（SOIC-8）：`1=VCC 2=IN 3=SD 4=COM 5=LO 6=VS 7=HO 8=VB`；
U3 = **INA181A3**（SOT-23-6，增益 50）：`1=OUT 2=GND 3=IN+ 4=IN− 5=REF 6=VS`；
U4 = **TLV1701**（SOT-23-5，开漏）：`1=IN+ 2=V− 3=IN− 4=OUT 5=V+`；
U5 = **STM32F103C8T6**（LQFP48）按官方引脚重排（PWM=PA8/PA9、ADC=PA0–PA3/PB0、USART3=PB10/PB11、
I2C1=PB6/PB7、SWD=PA13/PA14、BOOT1(PB2)=GND 等）；
U6 = **AMS1117-3.3**（SOT-223）：`1=GND 2=VOUT 3=VIN 4=TAB=VOUT`。
换料必须同步改 `src/pcbspec.py` 的 `netmap`。

## 4. PCB 设计决定（本模型自选，可回查代码）

| 决定 | 原因 |
| --- | --- |
| 2 层栅格 A*（`STEP=0.125`，`CLEAR=0.15`），无 KiCad/商业 EDA | 本机无 EDA；用 numpy/scipy 自建几何+网表+布线，`gerbonara` 写 Gerber |
| **v0.1 铺铜：底层 GND 整板铺铜 + H 桥区底层 PGND 散热岛** | 铺铜由 `blk` 可走格反推（自动隔离、不压异网铜），只保留碰到本网已有铜的连通块（丢浮铜 508.8 mm²）；散热岛带 24 个散热过孔；铺铜为补充，连通性仍由走线承担 |
| 过孔 φ0.35/φ0.20 | 0.5 mm 节距 QFP48 下 0.6 mm 过孔物理放不下 |
| QFP48 单圈扇出（0.25 mm stub 到距焊盘中心 2.4 mm 的过孔环） | 交替双圈会形成两圈封闭 halo 墙，内圈信号永远出不去（实测失败） |
| 布序：`3V3/AGND/GND` 主干 → 细间距信号 → 宽线 → 其余 | GND 0.5 mm 宽若排最后必失败；主干网拆掉布不回去，禁止被拆 |
| 失败时拆线重布（`_blockers` 找相邻阻塞网，回放其余走线后重试） | 单遍 A* 必留死角；4 次拆线后 61/61 收敛 |
| 碰 QFP48 的网络 `_neck` 收窄到 0.25 mm | 0.40 mm 线外扩后占 0.70 mm > 0.5 mm 节距，物理出不来 |
| `audit_segments()` 剔除未真正落进 met 的几何段 | 防止 `_paint` 冲突时出现"幽灵铜"（实测 GND/3V3 曾重合 2 段 = 短路） |
| 元件右移腾出 MCU→接口走廊 | 原 J2/J7 排针与 C13/R22/R35 挡在 x 91–98，30 个 QFP 扇出网挤死 |

## 5. 自检结果

| 检查 | 结果 |
| --- | --- |
| 焊盘级 DRC（`src/check.py`） | **0 ERROR / 1 WARN**（`Q2.2 ↔ R7.1` 0.175 mm < 0.20 提示，> 0.15 规则下限） |
| 布线器（`src/router.py`） | **失败 0**，3 次拆线重布；走线 2248 段、过孔 230（含 24 散热过孔）、扇出 31 |
| 铺铜（v0.1） | 底层 GND 7303.6 mm²（983 矩形，浮铜丢弃 508.8 mm²）+ PGND 散热岛 783.0 mm²（67 矩形，24 过孔） |
| 连通性复核（按真实铜，每网全部终端同一连通块） | **61/61 单连通** |
| 幽灵铜审计 | 2 段已剔除并记入 `dropped_segments` |
| Gerber 回读（`src/verify_gerber.py`） | **PASS**：9 文件可解析，板框 120×90，PTH 265 / NPTH 4，B_Cu 含 1050 个铺铜矩形 |
| 在线查看器目检 | tracespace view（客户端解析）加载 9 文件，截图 4 张 + `inspection/checklist.md` |
| 3D 模型自检（sculta） | 3914 零件，基板 watertight / 非流形边 0 / 亏格 4（4 个安装孔） |

## 6. 三维装配（与 AG-1 同款 sculta 风格）

`src/model3d.py` 从 `pcbspec.py` + `route.json` 生成 `3d/blu_v0_pcb.sculta`：
基板（圆角 + 4 孔，`group("board")`）、顶/底层铜走线（`copper_top`/`copper_bot`）、
焊盘（`pads`）、过孔（`vias`）、底层铺铜/散热岛（`pour`）、元件按分区 `zone_A`…`zone_G`；另有去掉排针/端子/测试点的
`blu_v0_pcb_core.sculta`。产出 `.glb`（整机 + 核心）、1600 px 等轴测/四视图、
三视图工程蓝图 SVG。**本体高度表 `HEIGHT` 与颜色材质 `MAT` 为纯视觉示意**，不进制造数据。

## 7. 诚实边界

1. 未用 KiCad/商业 EDA：未跑板厂 CAM / 真机电气检查 / 信号完整性；下单前请用任意
   Gerber 查看器目检，并按 `fab_notes.md` 填写工艺说明（0.25/0.15、φ0.35/φ0.20）。
2. 6 颗 IC 的参考料号（IR2104S / INA181A3 / TLV1701 / STM32F103C8T6 / AMS1117-3.3）是本模型为落实真实引脚选的参考选型，不是文档给定值；3D 本体高度/颜色为纯视觉示意。
3. 数值缺口按文档保持「待标定」：匝数 / 电流 / 频率 / 线径 / R_coil / 料号 MPN 一个没填。
4. 铺铜为 v0.1 补充（底层 GND + PGND 散热岛，顶层不铺铜）；丝印不含位号字符（位号见 `assembly/cpl.csv`）。
5. 本板只是 bench 单元：不含阵列同步、高压隔离、载人冗余；不验证悬浮/升力。
6. 布线器为自研工具，有已知局限（栅格量化、无阻抗/差分/长度匹配）；结果可复现但
   不同参数可能得到不同拓扑。
