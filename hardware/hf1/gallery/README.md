# HF1 设计资料索引

![双板与机架](view.png)

| 设计 | 可读预览 | 设计源文件 |
|---|---|---|
| HF1 实验板 | [电路](schematic.png) · [布线](layout.png) · [瞬态](wave.png) | [电路 SVG](../pcb/schematic.svg) · [布线 SVG](../pcb/layout.svg) · [波形 SVG](../verification/transient.svg) |
| HF1P 小型节点 | [电路](HF1P-circuit.png) · [布线](HF1P-copper.png) | [提示词与电路](../pocket/HF1P-circuit.svg) · [布线 SVG](../pocket/HF1P-copper.svg) |
| HF1S 服务器 | [晶圆与芯片](server-preview.png) | [矢量图](../server/asic/HF1S-wafer.svg) · [单元预放置](../server/asic/HF1S-preplace.gds) · [晶圆规划](../server/asic/HF1S-wafer-plan.gds) |
| 双板机械 | [大图](../mechanical/hf1.png) · [爆炸图 GLB](../mechanical/hf1.glb) · [装配 GLB](../mechanical/assembly.glb) | [Sculta 场景与五个 3MF 零件](../mechanical/) |

PNG 保存了设计过程的预览。打样评审以对应版本的 PCB、Gerber、Sculta 源和设计说明为准。服务器 GDS 尚未布线。可从 hardware/hf1 执行 `shasum -a 256 -c gallery/SHA256SUMS` 核对全部图件。外部下载的标准单元库按服务器工程的输入哈希单独校验。
