---
title: AG-1 反引力约束双流环装置 —— 分块三维整机模型（sculta）
source: session
created: 2026-12-14
last_confirmed: 2026-12-14
audience: self
stage: current
status: current
confidence: medium
entity_type: protocol
tags: [hardware, antigravity, two-flow-ring, 3d-model, sculta, blueprint, glb]
---

# AG-1 反引力约束双流环装置：分块三维整机模型

> **这一页是什么**：把 [theory-antigravity-confinement.md](./theory-antigravity-confinement.md)
> 的三层同心架构 + [design-two-flow-ring-axial.md](./design-two-flow-ring-axial.md)
> 的轴向分离判据，**落成一个可渲染、可分块、可量测的三维模型**。
> 它不新增物理，只把已有数值变成几何。代码在 `artifacts/antigravity_device/`。

## 1. 模型是什么 / 不是什么

| | |
| --- | --- |
| **是** | 装置几何的**可执行版本**：49 个命名零件、9 个 group，全部 watertight、非流形边 0 |
| **是** | 每个尺寸都能回查到 wiki 页面（见 §3 表） |
| **不是** | 对「反引力」的验证。μ 的主动产生在本模型里是**空白输入端**，没有画成任何「发生器」 |
| **不是** | 工程选材 / 匝数 / 电流 / 频率 / 结构强度校核（见 §6） |

## 2. 产物清单

| 文件 | 内容 |
| --- | --- |
| `device.sculta` | 整机模型源码（49 零件 / 9 group，唯一权威建模脚本） |
| `core.sculta` | 内部核心（去掉真空腔 / 底座 / 进线，24 零件） |
| `antigravity_device.glb` | 整机网格 25 204 三角面 |
| `core.glb` | 核心网格 12 876 三角面 |
| `antigravity_device_iso.png` | 整机等轴测渲染 1600 px（腔体半透明 X 光壳） |
| `antigravity_device_quad.png` | 整机四视图 F / R / T / ISO 1600 px |
| `antigravity_device_blueprint.svg` | 整机三视图工程蓝图 1200×900（含总体尺寸标注） |
| `core_iso.png` / `core_top.png` | 核心等轴测 1600 px / 俯视 1200 px |
| `core_blueprint.svg` | 核心三视图工程蓝图 |
| `README.md` | 重新生成命令 + 参数出处 + 分块清单 |

引擎：[sculta](https://www.npmjs.com/package/sculta-3d) 0.4.6，纯 Rust 无头建模，
zero-install 通道 `npx -y sculta-3d`（本机无本地可执行）。

## 3. 几何参数与出处

| 参数 | 取值 | 出处 |
| --- | --- | --- |
| \(R_{Cu}\) | 0.600 m（截面 0.570–0.630） | `design-two-flow-ring-axial.md` |
| \(R_H\) | 0.350 m（截面 0.320–0.380） | 同上 |
| \(\lambda=\lvert I_H\rvert/\lvert I_{Cu}\rvert\) | 1.5 | 同上 |
| 轴向分离 \(d^*\) | **1.092326 m**（有限截面；点丝 1.090526） | 同上 §7 ③ |
| 环厚 \(t\) | 0.100 m | `design-two-flow-ring.md` §1 |
| 截面半宽 | 0.030 m | `artifacts/twoflowring_axial_env/report.json` |
| 轴向包络 | 1.452 m | 同上 §7 ② |
| 径向包络 | 1.460 m | 同上 §7 ② |
| 工作场强 \(B\) | 5.88 T（FC12 上界 6.686 T） | 同上 §7 ② |
| RMF 选频带 | 110.6–276.4 MHz | `hardware-axes.md` §2.2 |
| \(\mu\) 工作窗 | \(0<\mu<0.99978\)（FC11 天花板） | `theory-antigravity-confinement.md` §4 |

结构性推论：两环中心落在 \(z=\pm d^*/2=\pm 0.546163\) m，模型里逐位对应；
`d*` 用有限截面修正值而不是点丝值，因为模型画的是**有厚度的环**。

## 4. 分块结构（49 零件 / 9 group）

| group | 数 | 成员 | 作用 |
| --- | --- | --- | --- |
| `vessel` | 5 | `vessel_shell` `head_top` `head_bot` `equator_flange` `flange_bolts` | 真空腔（内 0.650 / 外 0.676）+ 上下椭球封头 + 中平面法兰 + 12 螺栓 |
| `rings` | 9 | `ring_cu` `ring_h` `*_collar` `*_struts` `*_clamps` `cu_cool` | 双流环本体 + 箍带 + 6 组径向支腿/夹块 + Cu 环冷却支管 |
| `rmf` | 5 | `rmf_c1`–`rmf_c4` `rmf_feed` | 4 组鞍形旋转磁场线圈（R = 0.735，z ∈ ±0.200）+ 陶瓷贯穿件 |
| `theta` | 8 | `theta_1`–`theta_6` `theta_bus` `theta_taps` | 6 匝 θ 线圈（R = 0.700）+ 纵向汇流条 + 引线夹 |
| `fuel` | 2 | `fuel_core` `plasma_sheath` | D-T 等离子体柱（r ≤ 0.112）+ 约束鞘层 |
| `ports` | 8 | `port_rad` `port_rad_fl` `viewport` `glass` `port_axial` `port_axial_fl` `probe_rod` `probe_tip` | 4 径向诊断口 + 2 观察窗 + 顶部轴向口 + 探针 |
| `feed` | 4 | `bus_cu` `bus_h` `feed_hv_cu` `feed_hv_h` | 双环电流母线（穿上下封头）+ 高压陶瓷绝缘座 |
| `base` | 4 | `base_ring` `legs` `ribs` `anchor_bolts` | 底环 + 4 支腿 + 4 加强筋 + 8 地脚螺栓 |
| `annot` | 4 | `null_disc` `null_rim` `axis_marker` `nameplate` | 中性面示意盘（z = 0，r = 0.300）、轴线、铭牌 |

渲染策略：腔体做成半透明「X 光壳」（`alpha=0.13, transmission=0.85`），
法兰 / 线圈 / 环保持不透明 —— 这样一屏能同时读到**外部硬件栈**和**内部双流环位置**。

## 5. 几何事实（脚本自检，可复现）

```text
整机  49 零件  watertight 49/49  非流形边 0  亏格 28  体积 0.5470 m³
      包围盒 1.514 × 1.514 × 1.825 m（x / y / z）
核心  24 零件  watertight 24/24  非流形边 0  体积 0.1482 m³
      包围盒 1.490 × 1.490 × 1.700 m
```

### 5.1 ★ 两个包络口径不同（必须写清，不是笔误）

- **轴向**：模型的环 + 端部余量落在 \(z\in[-0.726,+0.726]\)，即 **1.452 m**，与 wiki 一致。
  整体高 **1.825 m** 是因为还有顶/底椭球封头、轴向诊断口和底座。
- **径向**：模型 **1.514 m**，比 wiki 的 1.460 m 多 **0.054 m**（每侧 0.027 m）。
  多出来的全部是 **场/环包络之外**的硬件栈：诊断口法兰 \(r=0.757\)、RMF 线圈 \(r=0.745\)。
  wiki 的 1.460 m 是**场与环的包络**，模型量的是**整机外形包络**。

⟹ **不改 wiki 数值**，只在本页登记口径差。引用 1.46 m 时问的是「场有多大」，
引用 1.514 m 时问的是「这件东西占多大地方」。

### 5.2 装配体判据

40+ 条 `PART_INTERSECTION` 全部是装配级穿壁（端口穿筒壁、鞍形线圈贴壁、法兰螺栓、
环箍），是设计意图，不是建模错误。因此导出统一用 `--no-strict`；
`--strict` 会因该告警拒绝写盘。**单零件**几何仍然全部 watertight。

## 6. 诚实边界（模型不声称什么）

1. **没有新物理预言**。这是装置几何，不是对反引力的验证。μ 的主动产生
   （`theory-antigravity-confinement.md` 的输入缺口）在本模型里是**空白输入端**。
2. **`null_disc` 只是示意**。真实零场面**不是平面**：`artifacts/twoflowring_axial_env/report.json`
   给出零点曲线轴向跨 \(z\in[-1.202,+1.600]\) m，**跨过原点且不对称**，且超出装置本体。
   模型只画 \(z=0\) 那一刀（\(r=0.300\) 圆盘）作为「场反位形边界」的读图锚点。
3. **TM2b / FC11 / FC5 三条红线没有被模型解决**：
   μ 必须到 1 才质量归零（TM2b）；聚变要求 μ < 1；FC11 给 μ < 0.99978；
   FC5 说 μ 改善输运会以同因子恶化稳定性（本设计靠几何捕获绕开，但**未证**）。
   模型把这三条留在装置设计层，不假装绕过。
4. **材料 / 匝数 / 电流 / 频率全部未定**：`mat()` 只给视觉区分，不是工程选材；
   线圈用单根管线示意绕组，不是实际匝数；RMF 只画 4 组鞍形，不是绕组细节。
5. **结构强度未校核**：PF7（\(RB^2\le2\mu_0\sigma_yt\)）只被用来确认半径可行性
   （允许半径 1.817 m ≫ 0.757 m），模型没有做应力分析。
6. **诊断口 / 观察窗的位置是布置示意**，不代表最终视线与中子屏蔽设计。

## 7. 重新生成

```bash
cd artifacts/antigravity_device

npx -y sculta-3d eval --scene --no-strict \
  --out antigravity_device.glb \
  --render antigravity_device_iso.png --view iso --size 1600 \
  --draw antigravity_device_blueprint.svg device.sculta

npx -y sculta-3d render --scene --view quad --size 1600 --out antigravity_device_quad.png device.sculta

npx -y sculta-3d eval --scene --no-strict --out core.glb \
  --render core_iso.png --view iso --size 1600 --draw core_blueprint.svg core.sculta
npx -y sculta-3d render --scene --view top --size 1200 --out core_top.png core.sculta
```

## 8. 这个模型对设计线的实际贡献

- **把「轴向分离」从一行公式变成看得见的间距**：\(d^*\) 的两个环心在图上就是
  \(z=\pm0.546\) 两块铜盘 / 银盘，中性面盘悬在中间。任何人看图都能判断
  「零点离导体有多远」这件事是否被满足。
- **暴露了包络口径的分歧**：写文档时一直在混用「场包络」和「整机外形」，
  建模逼出了这个 0.054 m 的差。这是建模的副产品价值。
- **给下一步一个可改的载体**：改一个参数重跑一条命令就能看新几何，
  比改 Markdown 里的数字快。
- **没有**提高任何设计层的置信度：装置能不能工作，取决于 μ 能不能被主动产生，
  本模型在这一项上是空的。
