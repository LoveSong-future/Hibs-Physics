---
title: PES 判死表：哪些猜想死了，哪些仍是正确的候选
source: session
created: 2026-12-15
last_confirmed: 2026-12-15
audience: self
stage: draft
schema_version: 2
confidence: low
entity_type: claim
tags: [PES, death-rules, focus, phase, formalization]
status: current
---

# PES 判死表：哪些猜想死了，哪些仍是正确的候选

## 1. 目标

把“哪些猜想会死，哪些仍是正确的猜想”写成可编译判死表。

新增 Lean：

`ProjectionPhysics/Explorations/PESDeathRules.lean`

这里“正确”只表示：

\[
\boxed{
\text{在当前定义下结构自洽，且没有被内部矛盾杀掉。}
}
\]

不代表实验证实。

---

# 2. 已死路线

## D1. 单值势相位作为非零回路相位来源

已证：

\[
\kappa
=
(pot_b-pot_a)+(pot_c-pot_b)+(pot_d-pot_c)+(pot_a-pot_d)
=0
\]

所以：

\[
\boxed{
\text{单值势相位不能产生非零回路相位。}
}
\]

死亡对象：

- “相位只来自普通势函数”；
- “全局连续相位函数本身就能给 CP/隐相位曲率”。

---

## D2. defect=0 作为相位来源

已证：

\[
loopPhaseWithDefect(pot,0)=0
\]

所以：

\[
\boxed{
\text{defect 为零时，回路相位必为零。}
}
\]

---

## D3. 全局 defect 平移作为质量换能器

已证：

\[
massFactor(shiftPhase(F,\delta))=massFactor(F)
\]

所以：

\[
\boxed{
\text{全局相位平移不能改变质量响应。}
}
\]

死亡对象：

- “给粒子整体加一个相位就能改变质量”；
- “全局意识相位直接推质量”。

---

## D4. 现有相位盲通道读取全局 defect

已复用 no-go：

\[
PhaseBlindReadout
\Rightarrow
\neg\exists s\delta,\ read(shiftPhase(s,\delta))\ne read(s)
\]

所以：

\[
\boxed{
q,J,gJ,massFactor\text{ 都不能读全局 defect。}
}
\]

---

## D5. 纯规范相位制造 CP

已有：

\[
\theta_{ai}=r_as_i
\Rightarrow
Jarlskog\text{ 不变}
\]

纯规范/可分解相位不能给 CP。

---

# 3. 仍存活路线

## S1. 局部不可积 focus defect

已证：

\[
loopPhaseWithDefect(pot,\delta)\ne0
\leftrightarrow
\delta\ne0
\]

所以：

\[
\boxed{
\text{非零回路相位仍可来自局部 defect。}
}
\]

这是 PES 中仍可继续的相位来源。

---

## S2. 半角焦点保持费米型

已证：

\[
global\_shift\_keeps\_fermionic
\]

即全局相位平移保持：

\[
\sigma=-1
\]

这说明半角闭包对全局相位偏移稳定。

---

## S3. 焦点交点持续

已证：

\[
IsFocusAt(G,x,n)
\Rightarrow
IsFocusAt(G,x,n+1)
\]

所以点种子扩张产生的焦点结构一旦形成就持续。

---

## S4. q/B 受控下的 R_ci 探索

已有：

- R_ci 与 μ 一一对应；
- 3σ 判决线；
- q/B 系统误差判死；
- MuSearchProtocol。

所以：

\[
\boxed{
\theta\to\mu\text{ 仍是干净的探索入口。}
}
\]

---

# 4. 判死表

| 猜想 | 状态 | 理由 |
|---|---|---|
| 单值相位产生回路曲率 | 死 | \(\kappa=0\) |
| defect=0 产生相位 | 死 | \(loopPhaseWithDefect=0\) |
| 全局 defect 改质量 | 死 | massFactor 相位盲 |
| q/J/massFactor 读全局 defect | 死 | PhaseBlindReadout |
| 可分解相位给 CP | 死 | Jarlskog 不变 |
| 局部不可积 defect 给相位 | 存活 | \(\delta\ne0\Rightarrow\kappa\ne0\) |
| 半角焦点给费米型 | 存活 | shift 保持 fermionic |
| 焦点持续 | 存活 | 扩张单调 |
| θ→μ 可被 R_ci 搜索 | 存活 | 判据和系统误差已形式化 |
| 零点能直接供能 | 死/不可设计 | 无换能账本 |

---

# 5. 当前最干净结论

\[
\boxed{
\text{死掉的是“全局/单值/纯规范”路线；活着的是“局部不可积缺陷 + R_ci 搜索”路线。}
}
\]

下一步应继续：

\[
\text{FocusPhaseCandidate}
\rightarrow
\text{HalfAngleFocus}
\]

即判断焦点 defect 是否能接成半角费米焦点，而不是继续讨论全局意识相位。

---

## 6. 编译

```bash
lake build ProjectionPhysics.Explorations.PESDeathRules
```

结果：

- Build completed successfully
- 无 sorry / admit
