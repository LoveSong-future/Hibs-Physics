---
title: PES defect→μ 攻击假设：三项必要条件
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [PES, theta-mu, attack, Rci, hypothesis]
status: current
---

# PES defect→μ 攻击假设：三项必要条件

## 1. 目标

开始直接攻击最关键缺口：

\[
\boxed{
\text{非零 focus defect 能不能产生可测的 }\mu\text{ 响应？}
}
\]

新增 Lean：

`ProjectionPhysics/Explorations/PESDefectMuAttack.lean`

---

## 2. 关键假设字段

定义：

```lean
DefectMuHypothesis D
```

包含一个**显式待检验假设**：

\[
D(p)\ne0
\Rightarrow
\mu(p)\ne\mu_{\rm base}
\]

这不是本模块证明的定理，而是被单独暴露出来的物理假设字段。

所以：

- 没有把这个缺口藏进定义；
- 没有把“defect→μ”当作已证；
- 只把可证伪攻击点写清楚。

---

## 3. 攻击点

定义：

\[
AttackPoint(H,p,\sigma)
\leftrightarrow
D(p)\ne0
\land
\mu(p)\ne\mu_{\rm base}
\land
Pass3\sigma(\mu(p),\sigma)
\]

即三项必须同时满足：

1. 非零 defect；
2. 真实 μ 相对 baseline 发生响应；
3. \(R_{ci}\) 通过 3σ 判决。

---

## 4. 攻击目标

\[
AttackGoal(H)
\leftrightarrow
\exists p,\ \exists \sigma>0,\ AttackPoint(H,p,\sigma)
\]

也就是在某个驱动参数点：

\[
\boxed{
D(p)\ne0
+
\mu\text{ 改变}
+
R_{ci}>3\sigma
}
\]

---

## 5. 已证必要条件

可证：

- 攻击点必须非零 defect；
- 攻击点必须发生 μ 响应；
- 攻击点必须通过 \(R_{ci}\) 3σ；
- 攻击点必须满足 μ 下限：
  \[
  \mu(p)>\frac{3\sigma}{1+3\sigma}
  \]
- 攻击目标必存在非零 defect；
- 攻击目标必存在 μ 响应；
- 攻击目标必存在显著 \(R_{ci}\) 点；
- 零 defect 点不能成为攻击点；
- 无 μ 响应点不能成为攻击点；
- 全局零 defect 谱不能达到攻击目标。

---

## 6. 判死条件

以下任一成立：

\[
D(p)=0
\]

或：

\[
\mu(p)=\mu_{\rm base}
\]

或：

\[
R_{ci}(\mu(p))\le 3\sigma
\]

则该参数点不是攻击点。

若所有参数点都满足这些条件，则：

\[
\boxed{
AttackGoal(H)\text{ 不成立。}
}
\]

---

## 7. 边界

本模块没有证明：

- `DefectMuAttackConjecture` 在自然中成立；
- 真实 defect 谱存在；
- 真实 μ 响应存在；
- 任何实验数值；
- PMNS 角或 CP 数值。

只证明攻击点的必要条件和判死接口。

---

## 8. 下一步

真正需要做的是实验判据：

\[
\boxed{
\text{扫参找到满足三项条件的 }p
}
\]

其中最关键的是第二项：

\[
\mu(p)\ne\mu_{\rm base}
\]

因为第一、三项已经可以测量和判决。

---

## 9. 编译

```bash
lake build ProjectionPhysics.Explorations.PESDefectMuAttack
```

结果：

- Build completed successfully
- 无 sorry / admit
