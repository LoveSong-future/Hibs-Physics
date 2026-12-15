---
title: θ→μ 探索协议：参数扫描、候选信号与复现
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [theta-mu, search-protocol, Rci, exploration, formalization]
status: current
---

# θ→μ 探索协议：参数扫描、候选信号与复现

## 1. 目标

从“解释与判死”转入“探索”：

\[
\boxed{
寻找 R_{ci}>3\sigma\text{ 的非零参数窗口。}
}
\]

新增 Lean：

`ProjectionPhysics/Explorations/MuSearchProtocol.lean`

---

## 2. 参数空间

定义 `DriveParams`：

```text
B               磁场强度
f               驱动频率
current         驱动电流
radiusMismatch  双线圈半径失配
axialGap        轴向间距
phase           相对相位
```

这一步不填数值，只定义探索坐标轴。

---

## 3. 几何窗口

定义 `GeometryWindow`：

\[
|radiusMismatch|\le radiusMismatchMax
\]

\[
|axialGap|\le axialGapMax
\]

没有实验标定时，不给具体容差数值。

---

## 4. 单次观测

`RciObservation` 记录：

- 参数 `params`；
- 几何窗口 `window`；
- 运行编号 `runId`；
- 观测值 `observed`；
- 噪声尺度 `sigma`；
- `sigma_pos`；
- `qStable`；
- `bStable`；
- 几何通过证明 `geometry_pass`。

其中：

\[
ControlsOk
\leftrightarrow
qStable\land bStable
\]

\[
Significant
\leftrightarrow
3\sigma<observed
\]

---

## 5. 候选信号

定义：

\[
\boxed{
Candidate
\leftrightarrow
ControlsOk\land Significant
}
\]

即：

1. q/B 对照成立；
2. 几何窗口通过；
3. \(R_{ci}>3\sigma\)。

已证：

- 候选信号给出 q/B 对照；
- 候选信号给出显著性；
- 候选信号给出几何窗口通过；
- 候选信号不是系统误差。

---

## 6. 复现

定义 `ReplicatedSignal`：

- 同一参数；
- 不同 `runId`；
- 两次观测均为候选信号。

证明：

\[
\text{复现目标}
\Rightarrow
\text{探索目标}
\]

即：

\[
\boxed{
\text{若存在复现证据，则必存在候选信号。}
}
\]

---

## 7. 探索目标与边界

定义：

\[
SearchGoal
=
\exists o,\ Candidate(o)
\]

\[
ReplicationGoal(os)
=
Nonempty(ReplicatedSignal(os))
\]

明确边界：

\[
\boxed{
本模块不声明真实候选或复现存在。
}
\]

---

## 8. 编译

```bash
lake build ProjectionPhysics.Explorations.MuSearchProtocol
```

结果：

- Build completed successfully
- 无 sorry / admit
