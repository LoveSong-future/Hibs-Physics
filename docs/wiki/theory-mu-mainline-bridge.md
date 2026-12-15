---
title: μ 主线读出桥：质量因子、更新律与 R_ci 的统一
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [mu, massFactor, Rci, mainline, formalization]
status: current
---

# μ 主线读出桥：质量因子、更新律与 R_ci 的统一

## 1. 与主线的关系

当前探索协议中的 \(R_{ci}\) 候选信号不是孤立读数，而是回到主线的同一个 \(\mu\)：

\[
m_{\rm eff}=s(1-\mu)
\]

\[
m^2=\omega^2\|A\|^2
\]

\[
Q_A\to0,\quad \eta\to1
\]

新增 Lean：

`ProjectionPhysics/Explorations/MuMainlineBridge.lean`

它证明：

\[
\boxed{
\text{massFactor、updateMu、R_ci 都是同一个 }\mu\text{ 的读出。}
}
\]

---

## 2. 已证内容

### 质量因子

\[
massFactor(s)=1-s.\mu
\]

一步更新：

\[
\mu\mapsto\mu+\eta(1-\mu)
\]

证明：

\[
massFactor(updateMu(s,\eta))
=
(1-\eta)\,massFactor(s)
\]

即 \(\eta\) 直接压缩质量响应因子。

---

### R_ci 读出

\[
R_{ci}(\mu)
=
(massFactor)^{-1}-1
\]

\[
1+R_{ci}(\mu)
=
(massFactor)^{-1}
\]

因此在 \(\mu<1\) 下，\(R_{ci}\) 与 \(massFactor\) 一一对应。

---

### updateMu 下的 R_ci 变换

若：

\[
\mu<1,\qquad \eta<1
\]

则：

\[
R_{ci}(\mu')
=
\frac{R_{ci}(\mu)+\eta}{1-\eta}
\]

其中：

\[
\mu'=\mu+\eta(1-\mu)
\]

若 \(0<\eta<1\)，则：

\[
R_{ci}(\mu)<R_{ci}(\mu')
\]

即质量取消推进必然提高质量响应频移。

---

### 只改质量响应

证明：

\[
chargeSeed(updateMu(s,\eta))=chargeSeed(s)
\]

\[
hiddenPhase(updateMu(s,\eta))=hiddenPhase(s)
\]

但：

\[
massFactor(updateMu(s,\eta))=(1-\eta)massFactor(s)
\]

所以 μ 更新不是电荷更新，也不是相位平移，而是质量响应更新。

---

### 3σ 判决回到质量因子

若：

\[
R_{ci}>3\sigma
\]

则：

\[
\boxed{
massFactor(s)<\frac{1}{1+3\sigma}
}
\]

所以候选信号意味着有效质量响应因子被压低。

---

## 3. 主线意义

这条桥把探索协议接回主线：

\[
\text{扫参候选}
\rightarrow
R_{ci}
\rightarrow
\mu
\rightarrow
m_{\rm eff}
\rightarrow
m^2=\omega^2\|A\|^2
\]

所以 bench 上测到的 \(R_{ci}\) 不是外围工程读数，而是主线上质量取消的核心读出。

---

## 4. 边界

本模块没有证明：

- 真实 μ 更新发生；
- 真实实验信号存在；
- η 的物理数值；
- \(R,a,g,c\) 的尺度；
- 反引力平台已可工作。

只证明主线读出之间的恒等式。

---

## 5. 编译

```bash
lake build ProjectionPhysics.Explorations.MuMainlineBridge
```

结果：

- Build completed successfully
- 无 sorry / admit
