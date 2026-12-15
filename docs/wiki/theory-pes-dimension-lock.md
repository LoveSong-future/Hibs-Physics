---
title: PES 维度锁定：从反交换平面到第三法向与半角旋量
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [PES, dimension, Clifford, half-angle, spinor, formalization]
status: current
---

# PES 维度锁定：从反交换平面到第三法向与半角旋量

## 1. 目标

从“判死/攻击”转向构造性基础推进：

\[
\boxed{
\text{两个反交换平面生成元能否生成第三方向与半角费米结构？}
}
\]

新增 Lean：

`ProjectionPhysics/Explorations/PESDimensionLock.lean`

---

## 2. 与已有 DimensionSelection 的关系

`DimensionSelection.lean` 已经处理“维度=3”的**唯一性**：

- 只有两类统计性；
- 非平凡链环；
- 交集只落在 3。

本模块不重复唯一性论证，只处理构造性问题：

\[
\boxed{
\text{如果两个平面方向已锁定，第三法向如何被生成？}
}
\]

---

## 3. 已定义

### CliffordPlanePair

```lean
CliffordPlanePair R
```

包含：

```lean
first : R
second : R
anticommute : first * second = -(second * first)
```

即两个反交换平面生成元。

Pauli 见证：

```lean
pauliPlanePair
```

使用：

\[
\sigma_1,\quad \sigma_2
\]

---

### planeNormal

定义：

\[
\boxed{
n=-i\,ab
}
\]

其中 \(a,b\) 是两个反交换平面生成元。

在 Pauli 见证中：

\[
n=\sigma_3
\]

---

## 4. 已证

### 平面乘积给出虚数

\[
(\sigma_1\sigma_2)^2=-1
\]

所以第三方向不是平面乘积本身，而必须带虚数因子。

---

### 第三法向由平面生成

\[
\boxed{
planeNormal(pauliPlanePair)=\sigma_3
}
\]

并且：

\[
\boxed{
n^2=1
}
\]

---

### 第三法向与两个平面都反交换

\[
\sigma_1\sigma_3+\sigma_3\sigma_1=0
\]

\[
\sigma_2\sigma_3+\sigma_3\sigma_2=0
\]

所以三个方向组成 Clifford 结构。

---

### 半角旋量

定义由法向生成的旋量相位：

\[
U(\theta)
=
\cos(\theta/2)\,I
+
\sin(\theta/2)\,i\sigma_3
\]

已证：

\[
\boxed{
U(2\pi)=-I
}
\]

\[
\boxed{
U(4\pi)=I
}
\]

同时复用 `CriticalHalfSpin` 的复相位结果：

\[
e^{i(\theta+2\pi)/2}=-e^{i\theta/2}
\]

---

## 5. 解释

这条构造给出：

\[
\boxed{
2\text{ 个反交换平面}
\rightarrow
1\text{ 个涌现法向}
\rightarrow
\text{半角费米旋量}
}
\]

所以三维结构与 \(\sigma=-1\) 不是两个孤立事实，而是同一 Clifford 构造的两个读出。

---

## 6. 边界

本模块没有证明：

- 自然中必须先有这两个平面生成元；
- 维度唯一性的全部物理输入；
- 真实粒子的自旋来自该具体表示；
- PMNS 角、CP 数值或质量尺度。

它只证明构造链：

\[
\boxed{
\text{平面反交换}
\Rightarrow
\text{法向涌现}
\Rightarrow
\text{半角闭合}
}
\]

---

## 7. 编译

```bash
lake build ProjectionPhysics.Explorations.PESDimensionLock
```

结果：

- Build completed successfully
- 无 sorry / admit
