---
title: 从 R_ci 反解 defect→μ 耦合 c
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [PES, Rci, coupling, defect, measurement, formalization]
status: current
---

# 从 R_ci 反解 defect→μ 耦合 c

## 1. 目标

把线性 defect→μ 模型推进到实验可反解层：

\[
\mu(p)=\mu_{\rm base}+cD(p)
\]

已由 R_ci 读出：

\[
R_{ci}(\mu)=\frac{\mu}{1-\mu}
\]

新增 Lean：

`ProjectionPhysics/Explorations/PESRciCouplingMeasure.lean`

本轮证明两件事：

1. 可由 \(R_{ci}\) 反解 μ；
2. 可由两点的 \(R_{ci}\) 读数与 defect 差反解耦合 \(c\)。

---

## 2. 从 R_ci 反解 μ

定义：

\[
\mu_{\rm of\,R}(R)=\frac{R}{1+R}
\]

证明：

\[
\boxed{
\mu_{\rm of\,R}(R_{ci}(\mu))=\mu
}
\]

前提：

\[
\mu<1
\]

反方向：

\[
\boxed{
R_{ci}(\mu_{\rm of\,R}(R))=R
}
\]

前提：

\[
1+R\ne0
\]

---

## 3. 从读数反解 c

定义：

\[
c_{\rm inferred}
=
\frac{
\mu_{\rm of\,R}(R_{\rm at})
-\mu_{\rm of\,R}(R_{\rm base})
}{
D(p)
}
\]

其中 \(D(p)\ne0\)。

证明线性模型下：

\[
\boxed{
c_{\rm inferred}=c
}
\]

也就是说，如果实验能分别在：
- 驱动关（baseline）；
- 某参数点 \(p\)（非零 defect）；

读到 \(R_{ci}\)，并且知道 \(D(p)\)，就能直接反解耦合 \(c\)。

---

## 4. R_ci 差值公式

证明：

\[
\boxed{
R_{ci}(\mu(p))-R_{ci}(\mu_{\rm base})
=
\frac{c\,D(p)}
{(1-\mu_{\rm base})(1-\mu(p))}
}
\]

分母为正，所以符号完全由 \(cD(p)\) 决定：

\[
cD(p)>0\Rightarrow
R_{ci}(\mu(p))>R_{ci}(\mu_{\rm base})
\]

\[
cD(p)<0\Rightarrow
R_{ci}(\mu(p))<R_{ci}(\mu_{\rm base})
\]

---

## 5. 3σ 判决接回

线性模型中：

\[
Pass3\sigma(\mu(p),\sigma)
\leftrightarrow
3\sigma<R_{ci}(\mu(p))
\]

因此三步实验链闭合：

\[
\boxed{
\text{扫参 }p
\rightarrow
R_{ci}\text{ 读数}
\rightarrow
\text{反解 }\mu
\rightarrow
\text{拟合 }c
}
\]

---

## 6. 判死边界

若全参数扫描给出：

- \(D(p)=0\)；或
- \(\Delta R_{ci}\approx0\)；或
- 拟合 \(c\approx0\)；

则线性 defect→μ 假设被判死。

---

## 7. 仍未证明

本模块没有证明：

- 真实实验有正读数；
- \(D(p)\) 已测；
- \(c\ne0\) 已测；
- 线性律成立；
- PMNS、CP、质量尺度或截面数值。

只给出从读数反解参数的数学公式。

---

## 8. 编译

```bash
lake build ProjectionPhysics.Explorations.PESRciCouplingMeasure
```

结果：

- Build completed successfully
- 无 sorry / admit
