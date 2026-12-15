---
title: PES 焦点图：零点扩散、焦点与相位闭合的最小骨架
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [PES, zero-point, focus, phase, formalization]
status: current
---

# PES 焦点图：零点扩散、焦点与相位闭合的最小骨架

## 1. 目标

把零点扩散假设矩阵中的 H1/H4 做成最小形式化：

\[
\text{零点种子}
\rightarrow
\text{扩张}
\rightarrow
\text{焦点}
\rightarrow
\text{回路相位}
\]

新增 Lean：

`ProjectionPhysics/Explorations/PESFocusGraph.lean`

---

## 2. 已定义

### FocusGraph

```lean
FocusGraph α
```

包含：

- `seeds`：有限种子集合；
- `step`：共享的一步扩张规则。

单个种子通过 `expansionOf` 接回 `PPSCore.SeedExpansion`。

---

### reach

\[
reach(G,s,n)
=
\text{种子 }s\text{ 第 }n\text{ 步可达集}
\]

### IsFocusAt

\[
IsFocusAt(G,x,n)
\]

表示存在两个不同种子 \(s\ne t\)，都能在第 \(n\) 步到达 \(x\)。

即：

\[
\boxed{
\text{焦点}=\text{两个不同扩张波前的交点}
}
\]

---

## 3. 已证

### 焦点持续

若 \(x\) 在第 \(n\) 步是焦点，则第 \(n+1\) 步仍是焦点：

\[
IsFocusAt(G,x,n)
\Rightarrow
IsFocusAt(G,x,n+1)
\]

因为扩张集单调增。

---

### 焦点可判定

在有限 `Finset` 图上：

\[
Decidable(IsFocusAt(G,x,n))
\]

成立。  
这给出“可判死”的最小意义：焦点不是诗意名词，而是可计算交点。

---

### 继承势相位闭合为零

定义四边回路相位：

\[
\kappa
=
(pot_b-pot_a)
+
(pot_c-pot_b)
+
(pot_d-pot_c)
+
(pot_a-pot_d)
\]

证明：

\[
\boxed{
\kappa=0
}
\]

因此，只要相位完全来自单值势函数，回路相位必为零。

这与前面的结论一致：

- 单值隐相位是纯规范；
- 可分解相位无 CP 曲率。

---

### defect 给非零相位

定义：

\[
loopPhaseWithDefect=\kappa+\delta
\]

证明：

\[
loopPhaseWithDefect=\delta
\]

\[
loopPhaseWithDefect\ne0\leftrightarrow\delta\ne0
\]

所以：

\[
\boxed{
\text{非零回路相位必须来自 defect。}
}
\]

---

## 4. 主线意义

这条骨架把你的源头直觉拆成可证结构：

| 直觉 | 形式化位置 |
|---|---|
| 零点扩散 | `FocusGraph.reach` |
| 焦点 | `IsFocusAt` |
| 焦点持续 | `focus_persists` |
| 相位来自几何回路 | `loopPhaseFromPotential` |
| 非零相位需要缺陷 | `loopPhaseWithDefect` |

下一步可以把 `FocusPhaseCandidate` 接到 `HalfAngleFocus`，测试“半角焦点”是否只能由 defect 产生。

---

## 5. 边界

本模块没有证明：

- 真实零点存在；
- 真实 seed expansion 是物理过程；
- focus defect 在自然中存在；
- 中微子隐相位已由此推出；
- CP 数值。

只证明离散骨架内部的定理。

---

## 6. 编译

```bash
lake build ProjectionPhysics.Explorations.PESFocusGraph
```

结果：

- Build completed successfully
- 无 sorry / admit
