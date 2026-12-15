-- ProjectionPhysics — PESLinearDefectMu：最小 defect→μ 耦合假设
--
-- 本模块把上一轮的 DefectMuHypothesis 推进为可标定的最小模型：
--   μ(p) = μ_base + c * D(p),  c ≠ 0.
-- 它显式给出三件事：
--   1. c ≠ 0 且 D(p) ≠ 0 ⇒ μ 响应；
--   2. 响应方向由 c*D(p) 的符号决定；
--   3. c=0 或 D(p)=0 时无响应，攻击点死亡。
--
-- 本模块不证明自然中存在该线性律或 c 的具体值。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.PESDefectMuAttack
import ProjectionPhysics.Explorations.MuSearchProtocol

namespace ProjectionPhysics.PESLinearDefectMu

open ProjectionPhysics
open ProjectionPhysics.MuSearchProtocol
open ProjectionPhysics.RciDecisionRule
open ProjectionPhysics.PESDefectSpectrum
open ProjectionPhysics.PESDefectMuAttack

/-- 原始线性响应。 -/
noncomputable def rawLinearMu (D : DefectSpectrum) (base c : ℝ)
    (p : DriveParams) : ℝ :=
  base + c * D p

/-- 线性 defect→μ 律：显式 c≠0、全参数域 μ<1。 -/
structure LinearDefectMuLaw (D : DefectSpectrum) where
  baseMu : ℝ
  coupling : ℝ
  coupling_ne_zero : coupling ≠ 0
  mu : DriveParams → ℝ
  mu_def : ∀ p : DriveParams, mu p = baseMu + coupling * D p
  mu_lt_one : ∀ p : DriveParams, mu p < 1
  base_mu_lt_one : baseMu < 1

/-- 线性律中 μ 与 baseline 的差等于 c*D(p)。 -/
theorem linear_response_diff {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) (p : DriveParams) :
    L.mu p - L.baseMu = L.coupling * D p := by
  rw [L.mu_def p]
  ring

/-- 原始线性响应在 c=0 时恒等于 baseline。 -/
theorem rawLinearMu_eq_base_of_c_zero (D : DefectSpectrum)
    (base : ℝ) {p : DriveParams} :
    rawLinearMu D base 0 p = base := by
  unfold rawLinearMu
  ring

/-- c≠0 且 D(p)≠0 时，μ 必须发生响应。 -/
theorem linear_response_ne_of_defect_ne_zero {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) {p : DriveParams} (hD : D p ≠ 0) :
    L.mu p ≠ L.baseMu := by
  intro hmu
  have hprod : L.coupling * D p = 0 := by
    linarith [linear_response_diff L p, hmu]
  exact mul_ne_zero L.coupling_ne_zero hD hprod

/-- 线性律生成上一轮的 DefectMuHypothesis。 -/
noncomputable def LinearDefectMuLaw.toDefectMuHypothesis {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) : DefectMuHypothesis D :=
  { mu := L.mu
    baseMu := L.baseMu
    mu_lt_one := L.mu_lt_one
    base_mu_lt_one := L.base_mu_lt_one
    defect_nonzero_implies_response := by
      intro p hD
      exact linear_response_ne_of_defect_ne_zero L hD }

/-- 线性律下，攻击点等价于 D≠0 且 c*D≠0 且 3σ。 -/
theorem linear_attackPoint_iff {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) (p : DriveParams) (σ : ℝ) :
    AttackPoint L.toDefectMuHypothesis p σ ↔
      D p ≠ 0 ∧ L.coupling * D p ≠ 0 ∧ Pass3σ (L.mu p) σ := by
  constructor
  · intro h
    exact ⟨h.1, mul_ne_zero L.coupling_ne_zero h.1, h.2.2⟩
  · intro h
    exact ⟨h.1, linear_response_ne_of_defect_ne_zero L h.1, h.2.2⟩

/-- 线性律下，攻击目标等价于存在一个满足三项的扫参点。 -/
theorem linear_attackGoal_iff {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) :
    AttackGoal L.toDefectMuHypothesis ↔
      ∃ p : DriveParams, ∃ σ : ℝ, 0 < σ ∧
        D p ≠ 0 ∧ L.coupling * D p ≠ 0 ∧ Pass3σ (L.mu p) σ := by
  constructor
  · rintro ⟨p, σ, hσ, hp⟩
    exact ⟨p, σ, hσ, (linear_attackPoint_iff L p σ).1 hp⟩
  · rintro ⟨p, σ, hσ, hp⟩
    exact ⟨p, σ, hσ, (linear_attackPoint_iff L p σ).2 hp⟩

/-- 若 c*D(p)>0，则 μ 高于 baseline。 -/
theorem linear_response_gt_base {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) {p : DriveParams}
    (hpos : 0 < L.coupling * D p) : L.baseMu < L.mu p := by
  have hdiff := linear_response_diff L p
  linarith

/-- 若 c*D(p)<0，则 μ 低于 baseline。 -/
theorem linear_response_lt_base {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) {p : DriveParams}
    (hneg : L.coupling * D p < 0) : L.mu p < L.baseMu := by
  have hdiff := linear_response_diff L p
  linarith

/-- 负向响应同样不能通过从 μ=0 起算的 3σ 攻击。 -/
theorem negative_response_not_attack_from_zero {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) {p : DriveParams} {σ : ℝ}
    (hbase : L.baseMu = 0) (hneg : L.coupling * D p < 0)
    (hσ : 0 < σ) :
    ¬ AttackPoint L.toDefectMuHypothesis p σ := by
  intro hp
  have hp_lt : L.mu p < 0 := by
    simpa [hbase] using linear_response_lt_base L hneg
  have hthr := (pass3σ_iff_mu_gt_threshold (L.mu_lt_one p) hσ).1
    ((linear_attackPoint_iff L p σ).1 hp).2.2
  have hpos : 0 < muThreshold3σ σ := by
    unfold muThreshold3σ
    have hden : 0 < 1 + 3 * σ := by positivity
    exact div_pos (by positivity) hden
  linarith

/-- 边界：不声明自然中存在线性 defect→μ 律或具体 coupling。 -/
def LinearDefectMuConjecture : Prop :=
  ∃ D : DefectSpectrum, ∃ L : LinearDefectMuLaw D,
    AttackGoal L.toDefectMuHypothesis

def EmpiricalLinearDefectMuConjectureAsserted : Prop := False

theorem empirical_linear_defect_mu_not_asserted :
    ¬ EmpiricalLinearDefectMuConjectureAsserted := by
  intro h
  exact h

end ProjectionPhysics.PESLinearDefectMu
