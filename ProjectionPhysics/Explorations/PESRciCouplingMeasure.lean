-- ProjectionPhysics — PESRciCouplingMeasure：从 R_ci 反解 defect→μ 耦合 c
--
-- 线性模型：μ(p)=μ_base+cD(p)
-- 实验读出：R_ci(μ)=μ/(1−μ)
-- 本模块证明：
--   1. μ 可由 R_ci 反解：μ=R_ci/(1+R_ci)；
--   2. c 可由两点 R_ci 与 defect 恢复；
--   3. R_ci 差值公式及符号跟随 cD(p)。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.PESLinearDefectMu
import ProjectionPhysics.Explorations.RciDecisionRule

namespace ProjectionPhysics.PESRciCouplingMeasure

open ProjectionPhysics
open ProjectionPhysics.PhaseToMuTransducer
open ProjectionPhysics.MuSearchProtocol
open ProjectionPhysics.RciDecisionRule
open ProjectionPhysics.PESDefectSpectrum
open ProjectionPhysics.PESDefectMuAttack
open ProjectionPhysics.PESLinearDefectMu

/-- 由 R_ci 反解 μ。 -/
noncomputable def muOfRci (R : ℝ) : ℝ :=
  R / (1 + R)

/-- 由两个 R_ci 读数和 defect 差反解耦合 c。 -/
noncomputable def inferredCoupling (Rbase Rat Dval : ℝ) : ℝ :=
  (muOfRci Rat - muOfRci Rbase) / Dval

/-- μ<1 时，由 R_ci 反解得到原 μ。 -/
theorem muOfRci_rci {μ : ℝ} (hμ : μ < 1) :
    muOfRci (rci μ) = μ := by
  rw [rci_eq_div μ hμ]
  unfold muOfRci
  have hden : 1 - μ ≠ 0 := by linarith
  field_simp [hden]
  ring

/-- R≠−1 时，反解 μ 后再算 R_ci 回到 R。 -/
theorem rci_muOfRci {R : ℝ} (hR : 1 + R ≠ 0) :
    rci (muOfRci R) = R := by
  unfold muOfRci rci
  have hRne : 1 + R ≠ 0 := hR
  have h1 : 1 - R / (1 + R) ≠ 0 := by
    have hident : 1 - R / (1 + R) = 1 / (1 + R) := by
      field_simp [hRne]
      ring
    rw [hident]
    exact one_div_ne_zero hRne
  field_simp [hRne, h1]
  ring

/-- 线性律下，c 的可观测恢复公式。 -/
theorem inferredCoupling_eq_coupling {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) {p : DriveParams} (hD : D p ≠ 0) :
    inferredCoupling (rci L.baseMu) (rci (L.mu p)) (D p) = L.coupling := by
  unfold inferredCoupling
  rw [muOfRci_rci L.base_mu_lt_one, muOfRci_rci (L.mu_lt_one p)]
  rw [L.mu_def p]
  field_simp [hD]
  ring

/-- 线性模型的 R_ci 差值公式。 -/
theorem rci_linear_diff {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) (p : DriveParams) :
    rci (L.mu p) - rci L.baseMu =
      L.coupling * D p / ((1 - L.baseMu) * (1 - L.mu p)) := by
  have hbase := L.base_mu_lt_one
  have hmu := L.mu_lt_one p
  rw [rci_eq_div (L.mu p) hmu, rci_eq_div L.baseMu hbase]
  have hbase_ne : 1 - L.baseMu ≠ 0 := by linarith
  have hmu_ne : 1 - L.mu p ≠ 0 := by linarith
  have hdiff := linear_response_diff L p
  field_simp [hbase_ne, hmu_ne]
  linarith

/-- 若 cD(p)>0，则 R_ci 高于 baseline。 -/
theorem rci_linear_gt_base {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) {p : DriveParams}
    (hpos : 0 < L.coupling * D p) :
    rci L.baseMu < rci (L.mu p) := by
  have hden : 0 < (1 - L.baseMu) * (1 - L.mu p) := by
    exact mul_pos (by linarith [L.base_mu_lt_one]) (by linarith [L.mu_lt_one p])
  have hquot : 0 < L.coupling * D p / ((1 - L.baseMu) * (1 - L.mu p)) :=
    div_pos hpos hden
  have hdiff := rci_linear_diff L p
  linarith

/-- 若 cD(p)<0，则 R_ci 低于 baseline。 -/
theorem rci_linear_lt_base {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) {p : DriveParams}
    (hneg : L.coupling * D p < 0) :
    rci (L.mu p) < rci L.baseMu := by
  have hden : 0 < (1 - L.baseMu) * (1 - L.mu p) := by
    exact mul_pos (by linarith [L.base_mu_lt_one]) (by linarith [L.mu_lt_one p])
  have hquot : L.coupling * D p / ((1 - L.baseMu) * (1 - L.mu p)) < 0 :=
    div_neg_of_neg_of_pos hneg hden
  have hdiff := rci_linear_diff L p
  linarith

/-- 线性律下，Pass3σ 与 R_ci>3σ 的直接形式一致。 -/
theorem rci_linear_pass3σ_iff {D : DefectSpectrum}
    (L : LinearDefectMuLaw D) (p : DriveParams) (σ : ℝ) :
    Pass3σ (L.mu p) σ ↔ 3 * σ < rci (L.mu p) := by
  rfl

/-- 边界：本模块不声明真实实验已测出 coupling。 -/
def EmpiricalCouplingMeasurementExists : Prop := False

theorem empirical_coupling_measurement_not_asserted :
    ¬ EmpiricalCouplingMeasurementExists := by
  intro h
  exact h

end ProjectionPhysics.PESRciCouplingMeasure
