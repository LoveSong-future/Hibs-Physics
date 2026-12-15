-- ProjectionPhysics — MuMainlineBridge：μ 主线读出桥
--
-- 同一 μ 同时控制三条主线：
--   1. massFactor(s)=1−μ；
--   2. updateMu 的 η 一步更新；
--   3. R_ci=1/(1−μ)−1 的质量响应读出。
--
-- 本模块只形式化这三者之间的恒等式，不声称实验存在信号。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.FlowStateSpace
import ProjectionPhysics.Explorations.RciDecisionRule

namespace ProjectionPhysics.MuMainlineBridge

open ProjectionPhysics
open ProjectionPhysics.FlowStateSpace
open ProjectionPhysics.PhaseToMuTransducer
open ProjectionPhysics.RciDecisionRule

/-- updateMu 后质量因子按 (1−η) 缩放。 -/
theorem massFactor_updateMu (s : FlowState) (η : ℝ) :
    massFactor (updateMu s η) = (1 - η) * massFactor s := by
  unfold massFactor updateMu
  simp
  ring

/-- μ<1 时 R_ci = massFactor 的倒数减一。 -/
theorem rci_eq_inv_massFactor_sub_one {s : FlowState} (_hμ : s.mu < 1) :
    rci s.mu = (massFactor s)⁻¹ - 1 := by
  simp [rci, massFactor, one_div]

/-- μ<1 时 1+R_ci = massFactor 的倒数。 -/
theorem one_add_rci_eq_inv_massFactor {s : FlowState} (hμ : s.mu < 1) :
    1 + rci s.mu = (massFactor s)⁻¹ := by
  rw [rci_eq_inv_massFactor_sub_one hμ]
  ring

/-- μ<1 且 η<1 时，updateMu 后仍 μ<1。 -/
theorem updateMu_lt_one {s : FlowState} {η : ℝ}
    (hμ : s.mu < 1) (hη : η < 1) :
    (updateMu s η).mu < 1 := by
  have hpos : 0 < (1 - η) * (1 - s.mu) := by positivity
  have hident : 1 - (s.mu + η * (1 - s.mu)) = (1 - η) * (1 - s.mu) := by ring
  simp [updateMu]
  nlinarith

/-- R_ci 在 η 一步更新下的精确变换。 -/
theorem rci_updateMu_eq (s : FlowState) {η : ℝ}
    (hμ : s.mu < 1) (hη : η < 1) :
    rci (updateMu s η).mu = (rci s.mu + η) / (1 - η) := by
  have hμ' : (updateMu s η).mu < 1 := updateMu_lt_one hμ hη
  have hηne : 1 - η ≠ 0 := by linarith
  have hmfne : massFactor s ≠ 0 := by
    unfold massFactor
    linarith
  rw [rci_eq_inv_massFactor_sub_one hμ']
  rw [rci_eq_inv_massFactor_sub_one hμ]
  rw [massFactor_updateMu]
  field_simp [hηne, hmfne]
  ring

/-- η>0 时，updateMu 提高 R_ci。 -/
theorem rci_updateMu_gt {s : FlowState} {η : ℝ}
    (hμ : s.mu < 1) (hηpos : 0 < η) (hηlt : η < 1) :
    rci s.mu < rci (updateMu s η).mu := by
  rw [rci_updateMu_eq s hμ hηlt]
  have hμne : 1 - s.mu ≠ 0 := by linarith
  have hηne : 1 - η ≠ 0 := by linarith
  have hdiff :
      (rci s.mu + η) / (1 - η) - rci s.mu
        = η / ((1 - s.mu) * (1 - η)) := by
    rw [rci_eq_div _ hμ]
    field_simp [hμne, hηne]
    ring
  have hpos : 0 < η / ((1 - s.mu) * (1 - η)) := by positivity
  nlinarith

/-- updateMu 不改电荷和隐相位，只改质量响应。 -/
theorem updateMu_changes_only_massResponse (s : FlowState) (η t x θ) :
    chargeSeed (updateMu s η) t x = chargeSeed s t x ∧
    (updateMu s η).hiddenPhase θ = s.hiddenPhase θ ∧
    massFactor (updateMu s η) = (1 - η) * massFactor s := by
  exact ⟨(updateMu_preserves_charge_and_phase s η t x θ).1,
    (updateMu_preserves_charge_and_phase s η t x θ).2,
    massFactor_updateMu s η⟩

/-- 3σ 通过时，质量因子被压到 1/(1+3σ) 以下。 -/
theorem pass3σ_massFactor_lt {s : FlowState} {σ : ℝ}
    (hμ : s.mu < 1) (hσ : 0 < σ) (hp : Pass3σ s.mu σ) :
    massFactor s < (1 + 3 * σ)⁻¹ := by
  have hthr := (pass3σ_iff_mu_gt_threshold hμ hσ).1 hp
  unfold massFactor
  unfold muThreshold3σ at hthr
  have hden : 0 < 1 + 3 * σ := by positivity
  have hdenne : 1 + 3 * σ ≠ 0 := ne_of_gt hden
  field_simp [hdenne]
  field_simp [hdenne] at hthr
  nlinarith

/-- 边界：本模块只证明读出恒等式，不证明真实 μ 更新发生。 -/
def EmpiricalMuUpdateExists : Prop := False

theorem no_empirical_mu_update_in_this_module :
    ¬ EmpiricalMuUpdateExists := by
  intro h
  exact h

end ProjectionPhysics.MuMainlineBridge
