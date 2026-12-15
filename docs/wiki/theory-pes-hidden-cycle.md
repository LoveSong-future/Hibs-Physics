---
title: PES 隐环流桥：焦点环路与 defect 到 HiddenNeutrino
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [PES, focus-loop, hidden-cycle, neutrino, formalization]
status: current
---

# PES 隐环流桥：焦点环路与 defect 到 HiddenNeutrino

## 1. 目标

继续半角桥后的最干净缺口：

\[
\text{focus graph}
\rightarrow
HiddenNeutrino
\]

新增 Lean：

`ProjectionPhysics/Explorations/PESHiddenCycle.lean`

结论分两半：

- focus graph 单独不够；
- 焦点环路 + 非零 defect 可以生成已有 `HiddenNeutrino` 结构。

---

## 2. 已定义

### FocusLoop

```lean
FocusLoop α G n
```

包含：

- `nodes : Fin n → α`：环上的焦点节点；
- `step`：第几步出现；
- `focus`：每个节点都是焦点。

### FocusLoopWithDefect

在 `FocusLoop` 上增加：

```lean
defect : ℝ
defect_ne_zero : defect ≠ 0
```

---

## 3. 已证

### defect 作为常值隐环流

定义：

\[
hiddenCycleOfFocusDefect(L)
=
constantCycle(L.defect)
\]

已证：

\[
IsDivFree(hiddenCycleOfFocusDefect(L))
\]

即无散度，电中性。

---

### 非零环流

在 \([NeZero\,n]\) 下：

\[
circulation(hiddenCycleOfFocusDefect(L))
=
n\cdot defect
\]

因此若：

\[
defect\ne0
\]

则：

\[
circulation\ne0
\]

---

### 生成 HiddenNeutrino

因此：

\[
\boxed{
FocusLoopWithDefect
\Rightarrow
HiddenNeutrino
}
\]

对应构造：

```lean
hiddenNeutrinoOfFocusLoop L
```

---

### 反态

由已有 `antiHiddenNeutrino` 得：

```lean
antiHiddenNeutrinoOfFocusLoop L
```

即：

\[
\nu\leftrightarrow\bar\nu
\]

在结构上仍是环流反向。

---

## 4. 死掉的猜想

明确登记：

\[
\boxed{
\text{FocusGraph 单独不能给出 HiddenNeutrino。}
}
\]

原因：

- graph 只给节点和交点；
- 不给实数幅值；
- 不给非零环流。

因此必须补：

\[
\text{focus loop}+defect\ne0
\]

这已经写成最小接口。

---

## 5. 存活的猜想

仍存活：

\[
\boxed{
\text{局部 focus defect 是隐环流幅值的结构来源。}
}
\]

但它仍是候选，不是自然事实。

---

## 6. 下一步

把：

```lean
hiddenNeutrinoOfFocusLoop
```

接到：

```lean
HalfAngleFocus.withFocusDefect
```

生成完整的半角焦点：

\[
focus\ loop + defect
\rightarrow
HalfAngleFocus
\]

---

## 7. 编译

```bash
lake build ProjectionPhysics.Explorations.PESHiddenCycle
```

结果：

- Build completed successfully
- 无 sorry / admit
