# AG-1 反引力约束双流环装置 —— 三维整机模型

用 [sculta](https://www.npmjs.com/package/sculta-3d)（纯 Rust 无头 3D 建模，`npx -y sculta-3d`，v0.4.6）
按仓库 wiki 已有设计参数建出的**分块整机模型**。所有尺寸来自 `docs/wiki/`，没有新造参数。

## 1. 产物

| 文件 | 内容 |
| --- | --- |
| `device.sculta` | 整机模型源码（49 个命名零件，9 个 group） |
| `core.sculta` | 内部核心（去掉真空腔/底座/进线，24 个零件） |
| `antigravity_device.glb` | 整机网格（25 204 三角面，12 134 面片） |
| `core.glb` | 核心网格（12 876 三角面） |
| `antigravity_device_iso.png` | 整机等轴测渲染 1600 px（腔体半透明 X 光视图） |
| `antigravity_device_quad.png` | 整机四视图（F / R / T / ISO，1600 px） |
| `antigravity_device_blueprint.svg` | 整机三视图工程蓝图 1200×900（带总体尺寸标注） |
| `core_iso.png` | 核心等轴测渲染 1600 px |
| `core_top.png` | 核心俯视渲染 1200 px |
| `core_blueprint.svg` | 核心三视图工程蓝图 |

## 2. 重新生成

```bash
cd artifacts/antigravity_device

# 整机：网格 + 渲染 + 蓝图（一次出全部）
npx -y sculta-3d eval --scene --no-strict \
  --out antigravity_device.glb \
  --render antigravity_device_iso.png --view iso --size 1600 \
  --draw antigravity_device_blueprint.svg device.sculta

# 四视图
npx -y sculta-3d render --scene --view quad --size 1600 --out antigravity_device_quad.png device.sculta

# 内部核心
npx -y sculta-3d eval --scene --no-strict --out core.glb \
  --render core_iso.png --view iso --size 1600 --draw core_blueprint.svg core.sculta
npx -y sculta-3d render --scene --view top --size 1200 --out core_top.png core.sculta

# 自检（每零件 watertight / 非流形 / 亏格）
npx -y sculta-3d eval --scene --no-strict --json device.sculta | python3 -m json.tool | head -40
```

> `--no-strict`：装配体内部零件互相穿插（螺栓进法兰、线圈贴壁）是设计意图，不是错误。
> `--strict` 会因 `PART_INTERSECTION` 告警拒绝写盘；单零件几何本身仍然全部 watertight、
> 非流形边 0。

## 3. 参数出处（每个数都能回查）

| 参数 | 取值 | 出处 |
| --- | --- | --- |
| \(R_{Cu}\) | 0.600 m（截面 0.570–0.630） | `design-two-flow-ring-axial.md` |
| \(R_H\) | 0.350 m（截面 0.320–0.380） | 同上 |
| \(\lambda=\lvert I_H\rvert/\lvert I_{Cu}\rvert\) | 1.5 | 同上 |
| 轴向分离 \(d^*\) | 1.092326 m（有限截面修正，点丝 1.090526） | 同上 §7 ③ |
| 环厚 \(t\) | 0.100 m | `design-two-flow-ring.md` §1 口径 |
| 截面半宽 | 0.030 m | `artifacts/twoflowring_axial_env/report.json` |
| 轴向包络 | 1.452 m | 同上 §7 ② |
| 径向包络 | 1.460 m | 同上 §7 ② |
| 工作场强 \(B\) | 5.88 T（FC12 上界 6.686 T） | 同上 §7 ② |
| 三层同心架构 | D-T 核心 / 双流环 / RMF | `theory-antigravity-confinement.md` §2 |
| RMF 选频带 | 110.6–276.4 MHz | `hardware-axes.md` §2.2 |
| \(\mu\) 工作窗 | \(0<\mu<0.99978\) | `theory-antigravity-confinement.md` §4 |

## 4. 分块清单（49 个零件）

| group | 零件数 | 成员 | 作用 |
| --- | --- | --- | --- |
| `vessel` | 5 | `vessel_shell` `head_top` `head_bot` `equator_flange` `flange_bolts` | 真空腔筒体（内 0.650 / 外 0.676）+ 上下椭球封头 + 中平面法兰 + 12 颗法兰螺栓 |
| `rings` | 9 | `ring_cu` `ring_h` `ring_cu_collar` `ring_h_collar` `cu_struts` `h_struts` `cu_clamps` `h_clamps` `cu_cool` | 双流环本体 + 夹持箍带 + 6 组径向支腿/夹块 + Cu 环冷却支管 |
| `rmf` | 5 | `rmf_c1`–`rmf_c4` `rmf_feed` | 4 组鞍形旋转磁场线圈（R = 0.735，z ∈ ±0.200，环向 ±55°）+ 4 个陶瓷贯穿件 |
| `theta` | 8 | `theta_1`–`theta_6` `theta_bus` `theta_taps` | 6 匝 θ 线圈（R = 0.700）+ 纵向汇流条 + 6 个引线夹 |
| `fuel` | 2 | `fuel_core` `plasma_sheath` | D-T 等离子体柱（r ≤ 0.112）+ 约束鞘层 |
| `ports` | 8 | `port_rad` `port_rad_fl` `viewport` `glass` `port_axial` `port_axial_fl` `probe_rod` `probe_tip` | 4 个径向诊断口 + 2 个侧向观察窗 + 顶部轴向口 + 探针 |
| `feed` | 4 | `bus_cu` `bus_h` `feed_hv_cu` `feed_hv_h` | 双环电流母线（下穿底封头 / 上穿顶封头）+ 高压陶瓷绝缘座 |
| `base` | 4 | `base_ring` `legs` `ribs` `anchor_bolts` | 底环 + 4 条支腿 + 4 块加强筋 + 8 颗地脚螺栓 |
| `annot` | 4 | `null_disc` `null_rim` `axis_marker` `nameplate` | 中性面示意盘（z = 0，r = 0.300）、轴线、铭牌 |

## 5. 几何事实（脚本自检结果）

```text
整机  49 零件  watertight 49/49  非流形边 0  亏格 28  体积 0.5470 m³
      包围盒 1.514 × 1.514 × 1.825 m（x / y / z）
核心  24 零件  watertight 24/24  非流形边 0  体积 0.1482 m³
      包围盒 1.490 × 1.490 × 1.700 m
```

- 轴向包络 **1.452 m** 与 wiki 一致（双环 + 端部余量），落在模型 z ∈ [−0.726, +0.726]。
- 整体高度 1.825 m 含顶/底封头、轴向诊断口与底座。
- 径向 1.514 m **略超** wiki 的 1.460 m 包络：超出的 0.027 m 全部来自
  **诊断口法兰（r = 0.757）与 RMF 线圈（r = 0.745）**，即"场/环包络"之外的硬件栈。
  这一项是显式的口径差，不是笔误。
- 双环位置 z = ±0.546163（= d\*/2），与 `d* = 1.092326 m` 严格对应。

## 6. 诚实边界（模型不声称什么）

1. **没有新物理预言**。这是装置几何模型，不是对"反引力"的验证。μ 的主动产生
   （`theory-antigravity-confinement.md` 的输入缺口）在本模型里是**空白输入端**，
   没有被画成任何"发生器"。
2. **`null_disc` 是示意**。真实的零场面不是平面：`artifacts/twoflowring_axial_env/report.json`
   给出零点曲线轴向跨度 z ∈ [−1.202, +1.600] m，**跨过原点且不对称**。模型只画 z = 0
   那一刀（r = 0.300 的圆盘）作为"场反位形边界"的读图锚点，不代表零场面整体。
3. **TM2b / FC11 / FC5 红线未被模型解决**：μ 必须到 1 才质量归零、聚变要求 μ < 1、
   μ 改善输运会以同因子恶化稳定性。模型把这三条留在装置设计层，不假装绕过。
4. **材料/线圈匝数/电流/频率全部未定**：`mat()` 只给视觉区分，不是工程选材；
   线圈用单根管线示意绕组，不是实际匝数。
5. **结构强度未校核**：PF7（`R·B² ≤ 2μ₀σ_y t`）只被用来确认半径可行性
   （允许半径 1.817 m ≫ 0.757 m），模型没有做应力分析。
