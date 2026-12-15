-- ProjectionPhysics — PESDeathRules：前几何相位基底的判死表
--
-- 本模块把“哪些猜想会死、哪些仍可活”写成 Lean 命题：
--   A. 单值势相位不能产生回路 defect；
--   B. defect=0 时回路相位必为零；
--   C. 非零回路相位必须来自 defect；
--   D. 全局相位平移保持中微子样态，但现有 q/J/massFactor 读出相位盲；
--   E. 因此“全局 defect 值即可解释质量/CP”死；局部不可积 defect 仍可活。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.PESFocusGraph
import ProjectionPhysics.Explorations.PPSNeutrinoFocus
import ProjectionPhysics.Explorations.FlowStateSpace
import ProjectionPhysics.Explorations.HiddenPhaseTransducerNoGo
import ProjectionPhysics.Explorations.VibrationStatistics

namespace ProjectionPhysics.PESDeathRules

open ProjectionPhysics
open ProjectionPhysics.PESFocusGraph
open ProjectionPhysics.PPSNeutrinoFocus
open ProjectionPhysics.FlowStateSpace
open ProjectionPhysics.HiddenPhaseTransducerNoGo
open ProjectionPhysics.VibrationStatistics

/-! ### 1. 焦点相位判死 -/

/-- 单值势相位不能产生回路相位。 -/
theorem potential_phase_cannot_give_loop_phase {α : Type}
    (pot : α → ℝ) (a b c d : α) :
    loopPhaseFromPotential pot a b c d = 0 :=
  loopPhaseFromPotential_eq_zero pot a b c d

/-- defect=0 时，回路相位为零。 -/
theorem zero_defect_kills_loop_phase {α : Type}
    (pot : α → ℝ) (a b c d : α) :
    loopPhaseWithDefect pot 0 a b c d = 0 := by
  rw [loopPhaseWithDefect_eq_defect]

/-- 非零回路相位需要非零 defect。 -/
theorem loop_phase_ne_zero_iff_defect {α : Type}
    (pot : α → ℝ) (δ : ℝ) (a b c d : α) :
    loopPhaseWithDefect pot δ a b c d ≠ 0 ↔ δ ≠ 0 :=
  loopPhaseWithDefect_ne_zero_iff pot δ a b c d

/-- 焦点候选中，defect 非零时回路相位非零。 -/
theorem focus_candidate_loop_phase_survives {α : Type} [Fintype α] [DecidableEq α]
    (F : FocusPhaseCandidate α) :
    loopPhaseWithDefect F.pot F.defect F.nodeA F.nodeB F.nodeC F.nodeD ≠ 0 :=
  focusPhaseCandidate_nonzero F

/-! ### 2. 全局相位平移判死 -/

/-- 全局 defect 平移保持中微子样态。 -/
theorem global_shift_keeps_neutrinoLike {n : ℕ} [NeZero n]
    (F : HalfAngleFocus n) (δ : ℝ) :
    NeutrinoLikeState (shiftPhase F.flow δ) :=
  halfAngleFocus_shift_neutrinoLike F δ

/-- 全局 defect 平移保持费米型闭包。 -/
theorem global_shift_keeps_fermionic {n : ℕ} [NeZero n]
    (F : HalfAngleFocus n) (δ : ℝ) :
    IsFermionicF (shiftPhase F.flow δ).hiddenPhase :=
  halfAngleFocus_shift_fermionic F δ

/-- 电荷读出看不见全局 defect 平移。 -/
theorem global_shift_charge_blind {n : ℕ} [NeZero n]
    (F : HalfAngleFocus n) (δ : ℝ) (t x : ℤ) :
    chargeSeed (shiftPhase F.flow δ) t x = chargeSeed F.flow t x :=
  halfAngleFocus_charge_shift_blind F δ t x

/-- 质量响应读出看不见全局 defect 平移。 -/
theorem global_shift_massFactor_blind {n : ℕ} [NeZero n]
    (F : HalfAngleFocus n) (δ : ℝ) :
    massFactor (shiftPhase F.flow δ) = massFactor F.flow :=
  halfAngleFocus_massFactor_shift_blind F δ

/-- 因而“全局 defect 值本身改变质量响应”被判死。 -/
theorem global_defect_as_mass_transducer_dies {n : ℕ} [NeZero n]
    (F : HalfAngleFocus n) :
    ¬ ∃ δ : ℝ, massFactor (shiftPhase F.flow δ) ≠ massFactor F.flow := by
  rintro ⟨δ, h⟩
  exact h (halfAngleFocus_massFactor_shift_blind F δ)

/-- 同理，全局 defect 值不能被现有相位盲通道读出。 -/
theorem global_defect_as_blind_readout_dies {α : Type}
    (R : PhaseBlindReadout α) :
    ¬ ∃ s δ, R.read (shiftPhase s δ) ≠ R.read s :=
  phase_blind_not_transducer R

/-! ### 3. 存活条件 -/

/-- 仍存活：局部不可积 defect 可以产生非零回路相位。 -/
def LocalDefectSurvives : Prop :=
  ∃ α : Type, ∃ _ : Fintype α, ∃ _ : DecidableEq α,
    ∃ F : FocusPhaseCandidate α, F.defect ≠ 0

/-- 已死：全局相位平移作为质量换能器。 -/
def GlobalShiftAsMassTransducer : Prop := False

theorem global_shift_as_mass_transducer_is_dead :
    ¬ GlobalShiftAsMassTransducer := by
  intro h
  exact h

/-- 边界：本模块不声明 LocalDefectSurvives 在自然中成立；
--  只把它保留为可继续探索的候选，而不是定理。 -/
def LocalDefectEmpiricallyAsserted : Prop := False

theorem local_defect_not_asserted_in_this_module :
    ¬ LocalDefectEmpiricallyAsserted := by
  intro h
  exact h

end ProjectionPhysics.PESDeathRules
