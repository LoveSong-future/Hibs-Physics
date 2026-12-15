-- ProjectionPhysics — RciDecisionRule：R_ci 的 3σ 判决线与 μ 下限
--
-- 本模块只做判决规则的数学：
--   1. R_ci = μ/(1−μ)；
--   2. 3σ 判决线反推 μ 下限 μ_min = 3σ/(1+3σ)；
--   3. 分辨率 δ 下可探测 μ 下限为 δ/(1+δ)。
--
-- 不声称实验通过，不填 σ 或 δ 的数值。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.PhaseToMuTransducer

namespace ProjectionPhysics.RciDecisionRule

open ProjectionPhysics
open ProjectionPhysics.PhaseToMuTransducer

/-- R_ci 的 μ/(1−μ) 形式。 -/
theorem rci_eq_div (μ : ℝ) (hμ : μ < 1) :
    rci μ = μ / (1 - μ) := by
  unfold rci
  have hne : 1 - μ ≠ 0 := by linarith
  field_simp [hne]
  ring

/-- 3σ 判决线对应的 μ 下限。 -/
noncomputable def muThreshold3σ (σ : ℝ) : ℝ :=
  (3 * σ) / (1 + 3 * σ)

/-- 一般分辨率 δ 对应的 μ 下限。 -/
noncomputable def muMinOfResolution (δ : ℝ) : ℝ :=
  δ / (1 + δ)

/-- δ>0 时 μ_min = δ/(1+δ) 为正。 -/
theorem muMinOfResolution_pos {δ : ℝ} (hδ : 0 < δ) :
    0 < muMinOfResolution δ := by
  unfold muMinOfResolution
  have hden : 0 < 1 + δ := by linarith
  positivity

/-- δ>0 时 μ_min < 1。 -/
theorem muMinOfResolution_lt_one {δ : ℝ} (hδ : 0 < δ) :
    muMinOfResolution δ < 1 := by
  unfold muMinOfResolution
  have hden : 0 < 1 + δ := by linarith
  field_simp [ne_of_gt hden]
  linarith

/-- R_ci 达到分辨率 δ 时，μ 正好位于 μ_min。 -/
theorem rci_muMin_eq_resolution {δ : ℝ} (hδ : 0 < δ) :
    rci (muMinOfResolution δ) = δ := by
  unfold muMinOfResolution
  have hden_ne : 1 + δ ≠ 0 := by linarith
  have hμlt : δ / (1 + δ) < 1 := by
    field_simp [hden_ne]
    linarith
  rw [rci_eq_div _ hμlt]
  field_simp [hden_ne]
  ring

/-- 3σ 判决：R_ci > 3σ。 -/
def Pass3σ (μ σ : ℝ) : Prop :=
  3 * σ < rci μ

/-- 通过 3σ 判决当且仅当 μ 超过 3σ 对应下限。 -/
theorem pass3σ_iff_mu_gt_threshold {μ σ : ℝ} (hμ : μ < 1) (hσ : 0 < σ) :
    Pass3σ μ σ ↔ muThreshold3σ σ < μ := by
  unfold Pass3σ muThreshold3σ
  rw [rci_eq_div μ hμ]
  have hden1 : 0 < 1 - μ := by linarith
  have hs3 : 0 < 3 * σ := by positivity
  have hden2 : 0 < 1 + 3 * σ := by positivity
  constructor
  · intro h
    field_simp [ne_of_gt hden1, ne_of_gt hden2] at h ⊢
    nlinarith
  · intro h
    field_simp [ne_of_gt hden1, ne_of_gt hden2] at h ⊢
    nlinarith

/-- μ_min(3σ) 与 muThreshold3σ 相同。 -/
theorem muMinOfResolution_three_sigma (σ : ℝ) :
    muMinOfResolution (3 * σ) = muThreshold3σ σ := by
  rfl

/-- 若未达到 3σ，则 μ 不超过对应下限。 -/
theorem not_pass3σ_iff_mu_le_threshold {μ σ : ℝ} (hμ : μ < 1) (hσ : 0 < σ) :
    ¬ Pass3σ μ σ ↔ μ ≤ muThreshold3σ σ := by
  rw [pass3σ_iff_mu_gt_threshold hμ hσ]
  exact not_lt

/-- 边界：本模块不给 σ、δ、μ 数值，也不证明实验通过。 -/
def RciNumericPrediction : Prop := False

theorem no_numeric_prediction_in_this_module :
    ¬ RciNumericPrediction := by
  intro h
  exact h

end ProjectionPhysics.RciDecisionRule
