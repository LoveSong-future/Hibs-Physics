---
title: PES defect 谱：把 R_ci 扫参候选接回中微子焦点构造
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [PES, defect-spectrum, Rci, neutrino, formalization]
status: current
---

# PES defect 谱：把 R_ci 扫参候选接回中微子焦点构造

## 1. 目标

把两条线正式合并：

1. `MuSearchProtocol` 的 bench 扫参候选：
   \[
   q/B\text{ 稳定}+\text{几何窗口}+R_{ci}>3\sigma
   \]

2. PES 的焦点构造：
   \[
   FocusLoopWithDefect\to HalfAngleFocus
   \]

新增 Lean：

`ProjectionPhysics/Explorations/PESDefectSpectrum.lean`

---

## 2. 已定义

### DefectSpectrum

\[
D:\ DriveParams\to\mathbb R
\]

即每个扫参点 \((B,f,I,\Delta R,d,\phi)\) 对应一个 focus defect 值。

---

### ZeroDefectSpectrum

\[
ZeroDefectSpectrum(D)
\leftrightarrow
\forall p,\ D(p)=0
\]

这是死谱。

---

### FocusDefectCandidate

结构字段：

- `observation : RciObservation`；
- `observation_candidate : Candidate observation`；
- `spectrum : DefectSpectrum`；
- `spectrum_nonzero : spectrum observation.params ≠ 0`；
- `loop : FocusLoop α G n`。

它表示一个自洽候选：

\[
\boxed{
\text{bench 有候选信号}+\text{该参数处 defect 非零}+\text{存在焦点环路}
}
\]

---

## 3. 已证

### 候选给出 SearchGoal

\[
FocusDefectCandidate
\Rightarrow SearchGoal
\]

即候选内部已经包含 `MuSearchProtocol` 的候选观测。

---

### 候选给出 HalfAngleFocus

\[
\boxed{
FocusDefectCandidate
\Rightarrow HalfAngleFocus
}
\]

通过：

```lean
FocusDefectCandidate.toHalfAngleFocus
```

即把候选参数处的 defect 注入焦点环路，再调用：

```lean
halfAngleFocusOfFocusLoop
```

---

### 全局零 defect 谱必死

若：

\[
D(p)=0\quad\forall p
\]

则任何 `FocusDefectCandidate` 都矛盾：

\[
\boxed{
ZeroDefectSpectrum(D)
\Rightarrow
\neg FocusDefectCandidate(D)
}
\]

所以扫参若始终只给零 defect，PES 中微子路线在该谱下被判死。

---

## 4. 主线意义

这条桥把“探索”和“基础假设”接上：

\[
\text{bench 扫参}
\rightarrow
R_{ci}\text{ 候选}
\rightarrow
defect\ne0
\rightarrow
HalfAngleFocus
\]

因此扫参不再只是工程测试，而是 PES 中微子构造的实验入口。

---

## 5. 边界

本模块没有证明：

- 真实 defect 谱存在；
- 真实 bench 候选存在；
- \(D(p)\) 与 \(R_{ci}\) 的物理函数关系；
- defect 数值；
- PMNS 角、CP 数值或 eV 尺度。

只证明候选结构与判死条件的逻辑闭合。

---

## 6. 下一步

最干净下一步：

\[
\boxed{
\text{FocusDefect Dynamics}
}
\]

即把 \(D(p)\) 从“记录函数”推进为由频率、几何、材料响应决定的最小动力学读出。

---

## 7. 编译

```bash
lake build ProjectionPhysics.Explorations.PESDefectSpectrum
```

结果：

- Build completed successfully
- 无 sorry / admit
