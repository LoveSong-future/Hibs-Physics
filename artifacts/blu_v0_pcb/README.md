# BLU v0 bench 驱动板 —— PCB 工程包

**单 BLU bench 单元**（不悬浮、不载人、单 H 桥串联反绕双线圈）的驱动板，
从 `docs/hardware/basic-lift-cell/` 的电路拓扑 / 元件清单 / 失效安全 / v0 验收
直接落成**可下单**的 Gerber + 钻孔 + BOM + 贴片坐标 + 3D 模型。

> 本包不含任何新物理参数。匝数 / 电流 / 频率 / 线径 / R_coil 按文档要求保持
> **「待标定」**，一个都没填；板参数（尺寸/层数/板厚/铜厚）由本模型选定并标在下面。

## 1 产物清单

| 路径 | 内容 |
| --- | --- |
| `gerber/blu_v0-F_Cu.gbr` | 顶层铜（走线 + 焊盘 + 过孔盘） |
| `gerber/blu_v0-B_Cu.gbr` | 底层铜 |
| `gerber/blu_v0-F_Mask.gbr` | 顶层阻焊开窗（含 0.05 mm 单边外扩） |
| `gerber/blu_v0-B_Mask.gbr` | 底层阻焊开窗（仅通孔焊盘） |
| `gerber/blu_v0-F_Paste.gbr` | 顶层钢网 |
| `gerber/blu_v0-F_Silkscreen.gbr` | 顶层丝印（本体框 + 1 脚圆点，无位号字符） |
| `gerber/blu_v0-Edge_Cuts.gbr` | 板框（120×90 圆角 R2.5）+ 4 个 φ3.2 安装孔轮廓 |
| `gerber/blu_v0-PTH.drl` | 金属化钻孔（过孔 + 插件焊盘） |
| `gerber/blu_v0-NPTH.drl` | 非金属化钻孔（M3 安装孔） |
| `assembly/bom.csv` `bom.xlsx` | 分组 BOM（同值同封装合并位号，含功能说明） |
| `assembly/cpl.csv` | 贴片坐标（顶层贴装件；插件件不进 CPL，见 §6 装配） |
| `fab_notes.md` | 叠层/工艺能力/分区/未做项/布线自检结果（自动生成，勿手改） |
| `3d/blu_v0_pcb.sculta` `3d/blu_v0_pcb.glb` | 整机三维装配（sculta 源码 + glTF 网格） |
| `3d/blu_v0_pcb_iso.png` `3d/blu_v0_pcb_quad.png` `3d/blu_v0_pcb_blueprint.svg` | 等轴测渲染 / 四视图 / 三视图工程蓝图 |
| `3d/blu_v0_pcb_core.sculta` `3d/blu_v0_pcb_core.glb` `3d/blu_v0_pcb_core_iso.png` | 核心分册（去掉排针/端子/测试点） |
| `inspection/checklist.md` `inspection/tracespace_*.png` | tracespace 在线查看器（纯客户端）目检截图 + 目检清单 |
| `dist/blu_v0_pcb_fab.zip` | 上述 Gerber + BOM/CPL + 检查清单 + fab_notes + README 的下单压缩包 |
| `src/` | 唯一权威源与全部生成脚本（见 §2） |
| `build/route.json` | 布线器输出（走线/过孔/复核结果，供 gerber/bom/3d 读取） |

## 2 一键复现

全部纯 Python（仅 `numpy` / `scipy` / `gerbonara` / `openpyxl`；3D 用 `npx -y sculta-3d`）：

```bash
cd artifacts/blu_v0_pcb
# 1) 焊盘级 DRC（0 ERROR 才继续）
python3 src/check.py
# 2) 布线 + 连通性复核 + v0.1 铺铜（约 12 分钟，见 §5 说明）
BLU_STEP=0.125 BLU_CLEAR=0.15 BLU_POUR=1 BLU_LIMIT=2000000 BLU_RIP=20 \
  python3 src/router.py
# 3) Gerber / 钻孔
python3 src/gerber.py
# 3b) Gerber / 钻孔回读自检（结构 / 范围 / 数量核对）
python3 src/verify_gerber.py
# 4) BOM / CPL / fab_notes
python3 src/bom.py
# 5) 三维模型（sculta）
python3 src/model3d.py
cd 3d && npx -y sculta-3d eval --scene --no-strict \
  --out blu_v0_pcb.glb --render blu_v0_pcb_iso.png --view iso --size 1600 \
  --draw blu_v0_pcb_blueprint.svg blu_v0_pcb.sculta
npx -y sculta-3d render --scene --view quad --size 1600 --out blu_v0_pcb_quad.png blu_v0_pcb.sculta
npx -y sculta-3d eval --scene --no-strict --out blu_v0_pcb_core.glb \
  --render blu_v0_pcb_core_iso.png --view iso --size 1600 blu_v0_pcb_core.sculta
cd ..
# 6) 打订单包
python3 src/package.py
```

脚本分工（单一事实源，下游全部读上游产物，不各自复制几何）：

| 文件 | 职责 |
| --- | --- |
| `src/pcbspec.py` | 板几何 + 封装工厂 + 网表 + 位号坐标（唯一权威源，`validate()` 自检） |
| `src/check.py` | 焊盘级 DRC（间距/板边/钻孔互检/环宽/元件重叠/同元件异网焊盘） |
| `src/router.py` | 2 层栅格 A* 布线器（含 QFP48 扇出、拆线重布、连通性复核） |
| `src/gerber.py` | RS-274X Gerber + Excellon 钻孔（gerbonara） |
| `src/bom.py` | BOM / CPL / `fab_notes.md` |
| `src/model3d.py` | sculta 三维装配模型（读 `pcbspec.py` + `route.json`） |
| `src/verify_gerber.py` | Gerber/Excellon 回读自检（等同查看器第一步解析） |
| `src/package.py` | 打 `dist/blu_v0_pcb_fab.zip` |

## 3 板参数（文档未规定，本模型选定）

| 项 | 取值 |
| --- | --- |
| 尺寸 | 120 × 90 mm，圆角 R2.5，四角 M3 安装孔 φ3.2（NPTH） |
| 层数 / 板厚 / 铜厚 | 2 层 / 1.6 mm / 1 oz（35 µm） |
| 基材 / 表面处理 | FR-4 Tg150；建议 ENIG（QFP48 细间距友好） |
| 最小线宽 / 间距 / 过孔 | 0.25 mm / 0.15 mm / φ0.35 盘 φ0.20 孔 |
| 走线宽度档 | 0.25（信号，亦用于 0.5 mm 节距 QFP 出来的网络）/ 0.40 / 0.50 / 0.60 mm |
| 布局分区 | A 输入保护 / B H 桥 / C 栅极驱动 / D 采样比较 / E 逻辑电源 / F MCU / G 接口 |
| 规模 | 108 元件（104 电 + 4 机械）/ 285 焊盘 / 61 网络 |

## 4 电路依据（每个连接都能回查）

| 主题 | 出处 |
| --- | --- |
| 串联反绕双线圈、单 H 桥、`V_AB≈(2D-1)V_BUS` | `02-circuit-topology.md`、`07-prototype-v0.md` |
| 电流采样链 R9（2 mΩ 2512）Kelvin → R17/R18 10 Ω → U3 CSA | `02-circuit-topology.md` §采样 |
| 电源分层 VBUS→VIN（Q5 反接保护）→ 3V3（U6 LDO）/ VCC_DRV→自举 C19–C22 | `02-circuit-topology.md` |
| 硬关断链 U5.EN_GATE → R27 → J6(ESTOP) → R28 → SD（不经软件） | `04-safety-state-machine.md`、`07-prototype-v0.md` |
| 比较器过流 → ISENSE → U5 + R26 → COMPIN；FAULTN → R30 → D9 | `02-circuit-topology.md`、`04-safety-state-machine.md` |
| 元件族（不写料号，MPN 一律「参考选型（待标定）」） | `03-component-list.md` |
| 布局八原则（功率/驱动/采样/地分区、单点接地） | `07-prototype-v0.md` §6 |
| 验收 V0.0–V0.7（本板是 V0.0/V0.1 硬件载体） | `07-prototype-v0.md` §7 |

### 4.1 参考选型与真实引脚（已按数据手册核对）

`03-component-list.md` 只给元件族不给料号；为了把「自定义引脚占位」换成可下单的真实封装引脚，
本版为 6 颗 IC 选定**参考料号**（BOM 的 MPN 列已填），并把 `pcbspec.py` 的 `netmap` 改成
各数据手册的真实引脚定义。**换料时必须同步改 `netmap`**；其余无源件 MPN 仍为「参考选型（待标定）」。

| 位号 | 参考料号（封装） | 真实引脚映射（按数据手册） |
| --- | --- | --- |
| U1/U2 | **IR2104S**（SOIC-8，自举半桥驱动，含 SD 关断） | `1=VCC→VCC_DRV/VCC_DRV2` `2=IN→PWM_A/PWM_B` `3=SD→DRV_SD` `4=COM→PGND` `5=LO→DRV_A_LO/DRV_B_LO` `6=VS→PH_A/PH_B` `7=HO→DRV_A_HO/DRV_B_HO` `8=VB→VB_A/VB_B` |
| U3 | **INA181A3**（SOT-23-6 DBV，双向电流检测，增益 50） | `1=OUT→ISENSE` `2=GND→AGND` `3=IN+→ISENSE_P` `4=IN−→ISENSE_N` `5=REF→ISENSE_REF` `6=VS→3V3` |
| U4 | **TLV1701**（SOT-23-5 DBV，开漏比较器，2.2–36 V） | `1=IN+→COMP_IN` `2=V−→AGND` `3=IN−→VREF` `4=OUT→COMP_OUT` `5=V+→3V3` |
| U5 | **STM32F103C8T6**（LQFP48，0.5 mm 节距） | 1 VBAT→3V3；5/6 PD0/PD1→XTAL_IN/OUT；7 NRST；8 VSSA→AGND；9 VDDA→VDDA；10–13 PA0–PA3(ADC0–3)→ISENSE/VBUS_SENSE/ADC_TCOIL/ADC_TFET；16 PA6(TIM3_CH1)→FREQ_IN；18 PB0→ESTOP_SENSE；20 PB2/BOOT1→GND；21/22 PB10/PB11(USART3)→UART_TX/RX；23/24/35/36/47/48 VSS/VDD→GND/3V3；29/30 PA8/PA9(TIM1_CH1/2)→PWM_A/B；32 PA11→EN_GATE；34 PA13→SWDIO；37 PA14→SWCLK；41 PB5→IMU_INT；42/43 PB6/PB7(I2C1)→IMU_SCL/SDA；44 BOOT0→BOOT0；2 PC13→LED_RUN_A；其余空闲脚 NC |
| U6 | **AMS1117-3.3**（SOT-223） | `1=GND→GND` `2=VOUT→3V3` `3=VIN→VBUS` `4=TAB→3V3` |

> 引脚核对依据：IR2104 数据手册 8 脚定义（VCC/IN/SD/COM/LO/VS/HO/VB）；
> TI INA181 SBOS793H Figure 5-1/Table 5-1（DBV）；TI TLV1701 SBOS589D §6 Pin Functions（DBV）；
> STM32F103C8 datasheet LQFP48 pinout；AMS1117-3.3 SOT-223 通用引脚定义。

### 4.2 接地与单点

- `AGND` 独立成网（采样/比较器/晶振/模拟去耦），**仅**经 `R39`（0 Ω）连 `GND`；
- `R40`（0 Ω）把 `PGND` 在采样电阻星点处连 `GND`；
- `J11`（3 pin：`1=GND 2=EARTH 3=NC`）把"bench 共地 / 外部离子阱浮地"做成跳线可切换；
- v0.1 底层 GND 铺铜 + H 桥区 PGND 散热岛（见 §5）；地网连通性仍由走线承担并逐网复核。

## 5 布线器与复核

- 2 层栅格 A*（`STEP=0.125 mm`，`CLEAR=0.15 mm`），过孔 0.35/0.20（0.5 mm 节距 QFP48 下
  0.6 mm 过孔放不下）；QFP48 四边先出 0.25 mm 短 stub + 单圈扇出过孔，再布线。
- 布序（`Router._order`）：`3V3`/`AGND`/`GND` 主干 → 细间距（QFP48）信号 → 宽线 → 其余。
  失败时做**拆线重布**：找出卡住该网的相邻网络，拆掉并回放其余走线后重试；主干网禁止被拆。
- 最终连通性由 `verify()` 按真实铜做连通域复核（每个网络全部终端必须在同一连通块）；
  `audit_segments()` 剔除未真正落铜的"幽灵铜"几何段。
- **v0.1 铺铜**：底层整板 **GND 铺铜**（7303.6 mm²，983 个矩形）+ H 桥功率区底层 **PGND 散热岛**
  （783.0 mm²，67 个矩形，24 个散热过孔）。铺铜由 `blk` 可走格反推（自动隔离、不覆盖异网铜），
  只保留碰到已有本网铜的连通块（浮铜 508.8 mm² 已丢弃）；铺铜是补充（散热/回流/屏蔽），
  GND/PGND 连通性仍由走线承担并复核。顶层不铺铜。
- 已知取舍：过孔 φ0.35/φ0.20 接近常见板厂下限，下单前确认厂能力；无法做阻抗控制。

### 5.1 本次布线自检结果

见 `fab_notes.md` §5（由 `route.json` 自动生成）：

- 走线 2248 段、过孔 230 个（含 24 散热过孔；PTH 钻孔共 265 孔 = 230 过孔 + 35 插件焊盘）、QFP48 扇出 31 条
- 失败 0；3 次拆线重布后收敛；幽灵铜审计剔除 2 段冲突几何
- 铺铜：底层 GND 7303.6 mm²（983 矩形，丢弃浮铜 508.8 mm²）+ PGND 散热岛 783.0 mm²（24 散热过孔）
- 网络连通性：61/61 全部单连通
- Gerber 回读自检（`verify_gerber.py`）：PASS；在线查看器 tracespace 目检见 `inspection/checklist.md`

DRC（`src/check.py`）：**0 ERROR / 1 WARN**（`Q2.2 ↔ R7.1` 焊盘间隙 0.175 mm < 0.20 提示，仍 > 0.15 mm 规则下限）。

## 6 装配说明

- 贴片件全部在顶层，坐标见 `assembly/cpl.csv`（y′ = BOARD_H − y，与 Gerber 同坐标系，原点左下）；
- 插件件（`J1–J11`、安装孔除外）手工焊接，不进 CPL；
- 丝印只有本体框与 1 脚圆点，位号请对照 `cpl.csv`；
- `R39`/`R40` 默认装上；需要分割地实测时按调试计划拆；
- 参考选型与真实引脚见 §4.1——换料必须同步改 `src/pcbspec.py` 的 `netmap`。

## 7 三维模型（sculta，与 AG-1 同款表现风格）

`src/model3d.py` 把 `pcbspec.py` 的焊盘/元件与 `route.json` 的走线/过孔搬运成
sculta 零件：基板（圆角 + 4 个 φ3.2 通孔，`group("board")`）、顶/底层铜走线
（`copper_top`/`copper_bot`）、焊盘（`pads`）、过孔（`vias`）、底层铺铜与散热岛
（`pour`）、元件按分区 `zone_A`…`zone_G` 分组。整机 3914 个零件；
`*_core.sculta` 去掉排针/端子/测试点。

**纯视觉示意**（不进任何制造数据）：器件本体高度表 `HEIGHT`、材质颜色表 `MAT` 是
本模型自选的渲染参数（不是器件规格书值）；走线按 Gerber 同源线段拉成 35 µm 厚扁盒；
丝印不建模。3D 渲染不替代 `gerbview`/板厂 CAM 审核。

## 8 未定项（按文档要求保持待标定，未填任何默认值）

| 缺口 | 文档 | 本板状态 |
| --- | --- | --- |
| 匝数 N、线圈电流 I、工作频率 f、线径、`R_coil` | `03-component-list.md` / `07-prototype-v0.md` | 未填；功率级 Q3/Q4/R9/L1 选型随其定 |
| 器件料号/MPN | `03-component-list.md`（只给元件族） | BOM `MPN` 列一律「参考选型（待标定）」 |
| 最终料号/供货（U1–U6 已选参考料号并核对真实引脚） | 同上 | §4.1 的参考料号与引脚可直接下单打样；换料必须同步改 `netmap` |
| 电流采样放大器增益、比较器阈值 | `02-circuit-topology.md` | R17/R18/R26/R25 等为占位阻值，待标定 |
| PWM 频率 / 死区 | `07-prototype-v0.md` §PI 电流环 | 由 MCU 固件决定，硬件只留接口 |
| 表面处理 / 板厂能力 | 本模型选定 | `fab_notes.md` 给建议值，下单前确认 |

## 9 诚实边界

1. **本板是 bench 单元**：不含阵列同步、不含高压隔离、不含载人冗余；不验证悬浮/升力。
2. 未用 KiCad/商业 EDA：`pcbspec.py` + 自研 A* 布线器产出 Gerber；
   已做焊盘级 DRC + 逐网连通性复核，但**未跑板厂 CAM / 真机电气检查 / 信号完整性检查**；
   下单前请把 Gerber 拖进任意 Gerber 查看器目检。
3. 3D 模型是表达件（同 AG-1 风格），不用于结构装配公差校核。
4. 6 颗 IC 的参考料号（§4.1）是本模型为落实真实引脚选的参考选型，不是仓库文档给定值；
   3D 的本体高度/颜色（§7）为纯视觉示意。换料前请按数据手册复核引脚。
5. 布线器结果由确定性脚本产生；重跑需同样参数（`BLU_STEP=0.125 BLU_CLEAR=0.15 BLU_POUR=1
   BLU_LIMIT=2000000 BLU_RIP=20`），不同参数可能得到不同的走线拓扑但连通性复核同等成立。
6. 在线查看器 tracespace view 为客户端渲染，只做**视觉**检查；自动项以 `verify_gerber.py` 回读为准，
   二者都不替代板厂 CAM 审核。
