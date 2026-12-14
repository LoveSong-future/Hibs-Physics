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
| `dist/blu_v0_pcb_fab.zip` | 上述 Gerber + BOM/CPL + fab_notes + README 的下单压缩包 |
| `src/` | 唯一权威源与全部生成脚本（见 §2） |
| `build/route.json` | 布线器输出（走线/过孔/复核结果，供 gerber/bom/3d 读取） |

## 2 一键复现

全部纯 Python（仅 `numpy` / `scipy` / `gerbonara` / `openpyxl`；3D 用 `npx -y sculta-3d`）：

```bash
cd artifacts/blu_v0_pcb
# 1) 焊盘级 DRC（0 ERROR 才继续）
python3 src/check.py
# 2) 布线 + 连通性复核（约 10–20 分钟，见 §5 说明）
BLU_STEP=0.125 BLU_CLEAR=0.15 BLU_POUR=0 BLU_LIMIT=2000000 BLU_RIP=20 \
  python3 src/router.py
# 3) Gerber / 钻孔
python3 src/gerber.py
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

### 4.1 自定义引脚约定（**不是任何一颗官方芯片的引脚定义**）

本板为了能在没有锁定料号的情况下先出版图，对三类器件用了统一的自定义符号/封装引脚号，
**打样焊接前必须按最终选型核对并改写 `pcbspec.py` 的 `netmap`**：

| 器件 | 封装/引脚约定 |
| --- | --- |
| 半桥栅极驱动器 U1/U2 | QFP/自定义 8 pin：`1=IN 2=SD 3=VCC 4=HO 5=VS 6=LO 7=COM 8=VB` |
| 电流采样放大器 U3 | 6 pin：`1=IN+ 2=GND 3=IN− 4=OUT 5=VS 6=REF` |
| 比较器 U4 | 5 pin 开漏：`1=IN+ 2=V+ 3=GND 4=OUT 5=IN−` |
| MCU U5 | QFP48 0.5 mm 节距，引脚号按参考 STM32F103C8 级占位（需按最终 MCU 复核） |

`03-component-list.md` 只给元件族不给料号，这一节就是那个缺口的显式声明。

### 4.2 接地与单点

- `AGND` 独立成网（采样/比较器/晶振/模拟去耦），**仅**经 `R39`（0 Ω）连 `GND`；
- `R40`（0 Ω）把 `PGND` 在采样电阻星点处连 `GND`；
- `J11`（3 pin：`1=GND 2=EARTH 3=NC`）把"bench 共地 / 外部离子阱浮地"做成跳线可切换；
- 无铺铜（见 §5），所有地网由走线连通并逐网复核。

## 5 布线器与复核

- 2 层栅格 A*（`STEP=0.125 mm`，`CLEAR=0.15 mm`），过孔 0.35/0.20（0.5 mm 节距 QFP48 下
  0.6 mm 过孔放不下）；QFP48 四边先出 0.25 mm 短 stub + 单圈扇出过孔，再布线。
- 布序（`Router._order`）：`3V3`/`AGND`/`GND` 主干 → 细间距（QFP48）信号 → 宽线 → 其余。
  失败时做**拆线重布**：找出卡住该网的相邻网络，拆掉并回放其余走线后重试；主干网禁止被拆。
- 最终连通性由 `verify()` 按真实铜做连通域复核（每个网络全部终端必须在同一连通块）。
- **不铺铜**：GND/PGND/AGND 连通性全部由走线承担；铺铜（散热/EMI）列为 v0.1。
- 已知取舍：过孔 φ0.35/φ0.20 接近常见板厂下限，下单前确认厂能力；无法做阻抗控制。

### 5.1 本次布线自检结果

见 `fab_notes.md` §5（由 `route.json` 自动生成）：

- 走线 2092 段、过孔 204 个（PTH 钻孔共 239 孔 = 204 过孔 + 35 插件焊盘）、QFP48 扇出 30 条
- 失败 0；4 次拆线重布后收敛；幽灵铜审计剔除 2 段冲突几何
- 网络连通性：61/61 全部单连通

DRC（`src/check.py`）：**0 ERROR / 1 WARN**（`Q2.2 ↔ R7.1` 焊盘间隙 0.175 mm < 0.20 提示，仍 > 0.15 mm 规则下限）。

## 6 装配说明

- 贴片件全部在顶层，坐标见 `assembly/cpl.csv`（y′ = BOARD_H − y，与 Gerber 同坐标系，原点左下）；
- 插件件（`J1–J11`、安装孔除外）手工焊接，不进 CPL；
- 丝印只有本体框与 1 脚圆点，位号请对照 `cpl.csv`；
- `R39`/`R40` 默认装上；需要分割地实测时按调试计划拆；
- 定制引脚约定见 §4.1——**选型未定不能直接按丝印焊芯片**。

## 7 三维模型（sculta，与 AG-1 同款表现风格）

`src/model3d.py` 把 `pcbspec.py` 的焊盘/元件与 `route.json` 的走线/过孔搬运成
sculta 零件：基板（圆角 + 4 个 φ3.2 通孔，`group("board")`）、顶/底层铜走线
（`copper_top`/`copper_bot`）、焊盘（`pads`）、过孔（`vias`）、元件按分区
`zone_A`…`zone_G` 分组。整机 2682 个零件；`*_core.sculta` 去掉排针/端子/测试点。

**纯视觉示意**（不进任何制造数据）：器件本体高度表 `HEIGHT`、材质颜色表 `MAT` 是
本模型自选的渲染参数（不是器件规格书值）；走线按 Gerber 同源线段拉成 35 µm 厚扁盒；
丝印不建模。3D 渲染不替代 `gerbview`/板厂 CAM 审核。

## 8 未定项（按文档要求保持待标定，未填任何默认值）

| 缺口 | 文档 | 本板状态 |
| --- | --- | --- |
| 匝数 N、线圈电流 I、工作频率 f、线径、`R_coil` | `03-component-list.md` / `07-prototype-v0.md` | 未填；功率级 Q3/Q4/R9/L1 选型随其定 |
| 器件料号/MPN | `03-component-list.md`（只给元件族） | BOM `MPN` 列一律「参考选型（待标定）」 |
| U1/U2/U3/U4 真实引脚定义 | 同上 | 用 §4.1 自定义占位，选型后必须复核 |
| 电流采样放大器增益、比较器阈值 | `02-circuit-topology.md` | R17/R18/R26/R25 等为占位阻值，待标定 |
| PWM 频率 / 死区 | `07-prototype-v0.md` §PI 电流环 | 由 MCU 固件决定，硬件只留接口 |
| 表面处理 / 板厂能力 | 本模型选定 | `fab_notes.md` 给建议值，下单前确认 |

## 9 诚实边界

1. **本板是 bench 单元**：不含阵列同步、不含高压隔离、不含载人冗余；不验证悬浮/升力。
2. 未用 KiCad/商业 EDA：`pcbspec.py` + 自研 A* 布线器产出 Gerber；
   已做焊盘级 DRC + 逐网连通性复核，但**未跑板厂 CAM / 真机电气检查 / 信号完整性检查**；
   下单前请把 Gerber 拖进任意 Gerber 查看器目检。
3. 3D 模型是表达件（同 AG-1 风格），不用于结构装配公差校核。
4. 所有"自定义引脚约定"（§4.1）与"本体高度/颜色"（§7）都不是文档给定值，已逐项标明。
5. 布线器结果由确定性脚本产生；重跑需同样参数（`BLU_STEP=0.125 BLU_CLEAR=0.15 BLU_POUR=0
   BLU_LIMIT=2000000 BLU_RIP=20`），不同参数可能得到不同的走线拓扑但连通性复核同等成立。
