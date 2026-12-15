---
title: θ→μ 换能测试：R_ci 判据的形式化接口
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [theta-mu, Rci, H1, transducer, formalization]
status: current
---

# θ→μ 换能测试：R_ci 判据的形式化接口

## 1. 目标

当前最干净的缺口是：

\[
\boxed{
\theta\to\mu\text{ 是否存在？}
}
\]

新增 Lean 模块：

`ProjectionPhysics/Explorations/PhaseToMuTransducer.lean`

把 H1 测试写成可编译判死接口。

---

## 2. 已证内容

### R_ci 读出

定义：

\[
R_{ci}(\mu)=\frac{1}{1-\mu}-1
\]

证明：

- \(\mu<1\) 时，\(R_{ci}\) 与 \(\mu\) 一一对应；
- \(\mu\) 不同 ⇒ \(R_{ci}\) 不同；
- 纯相位平移不改变 \(\mu\)，也不改变 \(R_{ci}\)。

### Bench 判决

定义 `RciBenchPair`：

- `off`：驱动关；
- `on`：驱动开；
- 两态均要求 \(\mu<1\)。

证明：

\[
\boxed{
R_{ci}(on)\ne R_{ci}(off)
\leftrightarrow
\mu_{on}\ne\mu_{off}
}
\]

因此：

- 若 \(R_{ci}\) 不变，则没有 \(\mu\) 响应；
- 若 \(R_{ci}\) 改变，则 \(\mu\) 必改变。

### 判死

证明：

- 纯 `shiftPhase` 作为驱动必然失败；
- 若 bench 通过，则驱动不可能是纯相位平移；
- 任何 `ThetaToMuTransducer` 必须通过 R_ci bench。

---

## 3. 解释

这条链把前面的隐相位换能判死转成可测试形式：

\[
q,J,gJ_aJ_b,\text{massFactor(shiftPhase)}
\]

都是相位盲，因此不能看见纯 \(\theta\) 平移。

唯一当前有硬件路径的候选读出是：

\[
\mu
\to R_{ci}
\]

所以最小工程测试就是：

```text
drive off → measure ω_ci
drive on  → measure ω_ci
R_ci = ω_ci(on)/ω_ci(off) - 1
```

若 \(R_{ci}>3\sigma\)，则有 θ→μ 候选签名。  
若 \(R_{ci}\approx0\)，当前 θ→μ 路线判死。

---

## 4. 边界

本模块没有证明：

- 真实系统存在 θ→μ；
- hidden phase 真的能驱动 μ；
- 实验数值；
- 功率标度；
- 中微子能量提取；
- 反引力平台供能。

只证明：

\[
\boxed{
若声称 θ→μ，则必须在 R_ci 上可见。
}
\]

---

## 5. 编译

```bash
lake build ProjectionPhysics.Explorations.PhaseToMuTransducer
```

结果：

- Build completed successfully
- 无 sorry / admit
