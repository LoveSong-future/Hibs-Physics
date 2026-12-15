---
title: R_ci 系统误差判死：q/B 对照是 μ 识别的必要条件
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [Rci, systematics, theta-mu, formalization]
status: current
---

# R_ci 系统误差判死：q/B 对照是 μ 识别的必要条件

## 1. 目标

把 θ→μ 测试继续推进到系统误差层：

\[
\boxed{
R_{ci}\text{ 单独不能证明 }\mu\text{；必须控制 }q\text{ 与 }B。
}
\]

新增 Lean：

`ProjectionPhysics/Explorations/RciSystematics.lean`

---

## 2. 已证内容

定义：

\[
qbGain=\frac{q_{\rm on}}{q_{\rm off}}\frac{B_{\rm on}}{B_{\rm off}}
\]

\[
R_{ci}^{\rm obs}
=
\frac{qbGain}{1-\mu}-1
\]

已证明：

### q/B 不变

若：

\[
q_{\rm on}=q_{\rm off},\qquad B_{\rm on}=B_{\rm off}
\]

则：

\[
R_{ci}^{\rm obs}=R_{ci}(\mu)
\]

此时可用 `RciDecisionRule` 反推 μ。

---

### q 漂移伪造

在 \(\mu=0\) 下：

\[
q_{\rm on}=q_{\rm off}(1+r)
\]

即可给出：

\[
R_{ci}^{\rm obs}=r
\]

所以任意正频移都可能由电荷态漂移伪造。

---

### B 漂移伪造

在 \(\mu=0\) 下：

\[
B_{\rm on}=B_{\rm off}(1+r)
\]

也可给出：

\[
R_{ci}^{\rm obs}=r
\]

所以磁场漂移同样能伪造质量响应。

---

### 非唯一识别

对任意 \(\mu_0,\mu_1<1\)，选取：

\[
q_{\rm on}
=
q_{\rm off}
\frac{1-\mu_1}{1-\mu_0}
\]

可使：

\[
R_{ci}^{\rm obs}(\mu_1)=R_{ci}(\mu_0)
\]

因此：

\[
\boxed{
\text{无 }q/B\text{ 对照时，同一 }R_{ci}\text{ 可由不同 }\mu\text{ 解释。}
}
\]

---

## 3. 对 bench 的要求

bench 必须做：

- 电荷态监控；
- 磁场监控；
- drive on/off 对照；
- 假负载对照；
- 盲测；
- 磁场漂移校正；
- 频率计系统误差检查。

否则 \(R_{ci}>3\sigma\) 不能唯一解释为 \(\mu>0\)。

---

## 4. 边界

本模块没有：

- 给具体噪声数值；
- 构造真实 trap 系统；
- 证明实验正信号；
- 证明 θ→μ 存在。

只证明识别性边界。

---

## 5. 编译

```bash
lake build ProjectionPhysics.Explorations.RciSystematics
```

结果：

- Build completed successfully
- 无 sorry / admit
