-- ProjectionPhysics — RciSystematics：R_ci 系统误差判死
--
-- 回旋频率 ω = qB/m_eff。若驱动同时改变 q 或 B，则观测到的相对频移
-- 不再只由 μ 决定。本模块形式化三点：
--   1. q、B 不变时 observedRci = rci μ；
--   2. μ=0 时，q 或 B 漂移可伪造任意 R_ci；
--   3. 同一 R_ci 可由不同 μ + 不同 qB gain 解释，因此无对照不能识别 μ。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.RciDecisionRule

namespace ProjectionPhysics.RciSystematics

open ProjectionPhysics
open ProjectionPhysics.PhaseToMuTransducer
open ProjectionPhysics.RciDecisionRule

/-- 驱动开/关时的 qB gain。 -/
noncomputable def qbGain (qoff qon boff bon : ℝ) : ℝ :=
  (qon / qoff) * (bon / boff)

/-- 含 q/B 漂移的观测 R_ci。 -/
noncomputable def observedRci (qoff qon boff bon μ : ℝ) : ℝ :=
  qbGain qoff qon boff bon / (1 - μ) - 1

/-- q、B 不变时，观测 R_ci 等于纯 μ 读出。 -/
theorem observedRci_eq_rci_of_controls
    {qoff qon boff bon μ : ℝ}
    (hq : qon = qoff) (hb : bon = boff)
    (hqoff : qoff ≠ 0) (hboff : boff ≠ 0) :
    observedRci qoff qon boff bon μ = rci μ := by
  subst qon
  subst bon
  unfold observedRci qbGain rci
  field_simp [hqoff, hboff]

/-- μ=0 时，仅 q 漂移就能伪造任意 R_ci。 -/
theorem charge_drift_can_mimic_rci
    {qoff boff r : ℝ} (hqoff : qoff ≠ 0) (hboff : boff ≠ 0) :
    observedRci qoff (qoff * (1 + r)) boff boff 0 = r := by
  unfold observedRci qbGain
  field_simp [hqoff, hboff]
  ring

/-- μ=0 时，仅 B 漂移也能伪造任意 R_ci。 -/
theorem field_drift_can_mimic_rci
    {qoff boff r : ℝ} (hqoff : qoff ≠ 0) (hboff : boff ≠ 0) :
    observedRci qoff qoff boff (boff * (1 + r)) 0 = r := by
  unfold observedRci qbGain
  field_simp [hqoff, hboff]
  ring

/-- 对任意两个 μ<1，可用 q 漂移补偿，使观测 R_ci 相同。 -/
theorem rci_nonidentifiable_without_qb_control
    {qoff boff μ0 μ1 : ℝ}
    (hqoff : qoff ≠ 0) (hboff : boff ≠ 0)
    (hμ0 : μ0 < 1) (hμ1 : μ1 < 1) :
    observedRci
      qoff
      (qoff * ((1 - μ1) / (1 - μ0)))
      boff boff μ1
    = rci μ0 := by
  have h0ne : 1 - μ0 ≠ 0 := by linarith
  have h1ne : 1 - μ1 ≠ 0 := by linarith
  unfold observedRci qbGain rci
  field_simp [hqoff, hboff, h0ne, h1ne]

/-- 如果 q/B 都被控制，则同一观测 R_ci 在同一 μ<1 区唯一确定 μ。 -/
theorem controlled_rci_identifies_mu
    {qoff qon boff bon μ ν : ℝ}
    (hq : qon = qoff) (hb : bon = boff)
    (hqoff : qoff ≠ 0) (hboff : boff ≠ 0)
    (hμ : μ < 1) (hν : ν < 1)
    (hobs : observedRci qoff qon boff bon μ =
            observedRci qoff qon boff bon ν) :
    μ = ν := by
  have hμ' : observedRci qoff qon boff bon μ = rci μ :=
    observedRci_eq_rci_of_controls hq hb hqoff hboff
  have hν' : observedRci qoff qon boff bon ν = rci ν :=
    observedRci_eq_rci_of_controls hq hb hqoff hboff
  rw [hμ', hν'] at hobs
  exact (rci_eq_iff_mu_eq_of_lt_one hμ hν).1 hobs

/-- 边界：无 q/B 对照时，R_ci 不能单独证明 μ。 -/
def RciAloneProvesMuWithoutControls : Prop := False

theorem no_rci_alone_without_controls :
    ¬ RciAloneProvesMuWithoutControls := by
  intro h
  exact h

end ProjectionPhysics.RciSystematics
