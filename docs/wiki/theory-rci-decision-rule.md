---
title: R_ci 3σ 判决线与 μ 下限
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [Rci, theta-mu, decision-rule, formalization]
status: current
---

# R_ci 3σ 判决线与 μ 下限

## 1. 目标

把 `theta→μ` 测试从“R_ci 改变”推进到“3σ 判决线如何反推 μ 下限”。

新增 Lean：

`ProjectionPhysics/Explorations/RciDecisionRule.lean`

---

## 2. 已证内容

### R_ci 等价形式

\[
R_{ci}(\mu)=\frac{\mu}{1-\mu}
\qquad(\mu<1)
\]

### 分辨率 δ 的 μ 下限

\[
\mu_{\min}(\delta)
=
\frac{\delta}{1+\delta}
\]

证明：

\[
R_{ci}(\mu_{\min}(\delta))=\delta
\]

并且：

\[
0<\mu_{\min}(\delta)<1
\qquad(\delta>0)
\]

### 3σ 判决

定义：

\[
Pass3\sigma(\mu,\sigma)
\leftrightarrow
3\sigma<R_{ci}(\mu)
\]

证明：

\[
\boxed{
Pass3\sigma(\mu,\sigma)
\leftrightarrow
\mu>\frac{3\sigma}{1+3\sigma}
}
\]

因此，3σ 判决线不是直接压在 \(\mu\) 上，而是先压在 \(R_{ci}\) 上，再非线性反推到 \(\mu\)。

---

## 3. 解释

因为：

\[
R_{ci}
=
\frac{\mu}{1-\mu}
\]

所以小 \(\mu\) 区间近似：

\[
R_{ci}\approx\mu
\]

但严格反解是：

\[
\mu=\frac{R_{ci}}{1+R_{ci}}
\]

因此：

\[
R_{ci}>3\sigma
\Rightarrow
\mu>\frac{3\sigma}{1+3\sigma}
\]

这正是最小判决台中“δ 决定 \(\mu_{\min}\)”的精确版本。

---

## 4. 边界

本模块没有：

- 给 \(\sigma\) 或 \(\delta\) 数值；
- 证明实验信号存在；
- 证明 θ→μ 真实成立；
- 给硬件噪声模型；
- 做统计功效分析。

只证明判决规则的数学变换。

---

## 5. 编译

```bash
lake build ProjectionPhysics.Explorations.RciDecisionRule
```

结果：

- Build completed successfully
- 无 sorry / admit
