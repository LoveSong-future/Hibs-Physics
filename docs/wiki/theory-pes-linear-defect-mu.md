---
title: 线性 defect→μ 最小模型：耦合 c 与符号判据
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [PES, defect, mu, linear-model, Rci, hypothesis]
status: current
---

# 线性 defect→μ 最小模型：耦合 c 与符号判据

## 1. 目标

把上一轮的 `DefectMuHypothesis` 推进为最小可标定模型：

\[
\boxed{
\mu(p)=\mu_{\rm base}+c\,D(p),\qquad c\ne0
}
\]

其中：

- \(D(p)\)：驱动参数 \(p\) 处的 focus defect；
- \(c\)：defect→μ 耦合；
- \(c\ne0\)：非零 defect 必须造成 μ 响应。

新增 Lean：

`ProjectionPhysics/Explorations/PESLinearDefectMu.lean`

---

## 2. 这不是已证物理

线性律是**最小候选模型**，不是从底层推出的必然公式：

\[
\boxed{
\text{本模块不证明自然中存在该线性律或 }c\text{ 的具体值。}
}
\]

它只是把最关键假设参数化：

\[
\theta_{\rm defect}
\longrightarrow
\mu
\]

---

## 3. 结构

定义 `LinearDefectMuLaw D`，包含：

- `baseMu`：baseline μ；
- `coupling`：\(c\)；
- `coupling_ne_zero : c\ne0`；
- `mu : DriveParams → ℝ`；
- `mu_def`：
  \[
  \mu(p)=\mu_{\rm base}+cD(p)
  \]
- `mu_lt_one`：全参数域 \(\mu(p)<1\)；
- `base_mu_lt_one`：\(\mu_{\rm base}<1\)。

---

## 4. 已证

### 4.1 响应差公式

\[
\mu(p)-\mu_{\rm base}=cD(p)
\]

对应：

```lean
linear_response_diff
```

---

### 4.2 非零响应

若：

\[
c\ne0,\qquad D(p)\ne0
\]

则：

\[
\boxed{
\mu(p)\ne\mu_{\rm base}
}
\]

所以非零 defect 确实能进入上一轮 `DefectMuHypothesis`。

---

### 4.3 攻击点等价形式

在线性律下：

\[
AttackPoint
\leftrightarrow
D(p)\ne0\land cD(p)\ne0\land Pass3\sigma(\mu(p),\sigma)
\]

也就是说，线性模型里 \(c\) 是显式待标定参数。

若：

\[
c=0
\]

则：

\[
\mu(p)=\mu_{\rm base}
\]

该参数点全部死亡。

---

## 5. 符号判据

\[
\mu(p)-\mu_{\rm base}=cD(p)
\]

所以：

- 若 \(cD(p)>0\)，则：
  \[
  \mu(p)>\mu_{\rm base}
  \]
- 若 \(cD(p)<0\)，则：
  \[
  \mu(p)<\mu_{\rm base}
  \]

若 \(\mu_{\rm base}=0\) 且响应为负：

\[
\mu(p)<0
\]

则不能通过从零起算的 3σ 正响应判决：

\[
\boxed{
cD(p)<0,\ \mu_{\rm base}=0
\Rightarrow
\neg AttackPoint
}
\]

这给出了耦合符号 \(c\) 的可证伪方向。

---

## 6. 对下一步的意义

下一步扫参不再只是找“defect 非零”，而要测：

\[
c=\frac{\mu(p)-\mu_{\rm base}}{D(p)}
\]

或者至少测 \(c\) 的符号。

如果所有参数点都显示：

\[
c=0
\]

则线性 defect→μ 假设死亡。

---

## 7. 边界

本模块没有证明：

- \(c\) 的真实值；
- \(D(p)\) 的真实值；
- 线性律是自然规律；
- 真实实验攻击点存在；
- PMNS、CP、质量尺度数值。

只证明候选模型内部的恒等式和判死条件。

---

## 8. 下一步

把 \(c\) 的测量接入已有 bench：

\[
\boxed{
\text{测 }\frac{\Delta\mu}{D(p)}\text{ 的符号与幅值}
}
\]

如果得到稳定非零 \(c\)，再推进到：

- 材料共振筛选；
- 功率标度；
- PES 中微子构造实验对应。

---

## 9. 编译

```bash
lake build ProjectionPhysics.Explorations.PESLinearDefectMu
```

结果：

- Build completed successfully
- 无 sorry / admit
