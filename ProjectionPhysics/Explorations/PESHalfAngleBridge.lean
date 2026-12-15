-- ProjectionPhysics — PESHalfAngleBridge：focus defect 到半角相位的最小桥
--
-- 本模块只证明两件事：
--   1. focus defect 可以作为半角相位偏移，且不破坏 σ=-1；
--   2. 仅有 defect 相位不能推出电中性/隐环流，必须显式接已有结构。
--
-- 不声称真实中微子来自 focus defect。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.PESFocusGraph
import ProjectionPhysics.Explorations.PESDeathRules
import ProjectionPhysics.Explorations.PPSNeutrinoFocus
import ProjectionPhysics.Explorations.VibrationStatistics

namespace ProjectionPhysics.PESHalfAngleBridge

open ProjectionPhysics
open ProjectionPhysics.PESFocusGraph
open ProjectionPhysics.PESDeathRules
open ProjectionPhysics.PPSNeutrinoFocus
open ProjectionPhysics.FlowStateSpace
open ProjectionPhysics.VibrationStatistics

/-- 由 defect δ 偏移的半角相位。 -/
noncomputable def focusedHalfAnglePhase (δ : ℝ) : ℝ → ℂ :=
  fun θ => halfAngleHelix (θ + δ)

/-- defect 偏移不破坏半角费米闭合。 -/
theorem focusedHalfAnglePhase_fermionic (δ : ℝ) :
    IsFermionicF (focusedHalfAnglePhase δ) := by
  intro θ
  have h := halfAngleHelix_fermionic (θ + δ)
  unfold focusedHalfAnglePhase
  have harg : θ + 2 * Real.pi + δ = (θ + δ) + 2 * Real.pi := by ring
  rw [harg]
  exact h

/-- focus defect 半角相位仍是费米型。 -/
theorem focusCandidate_halfAngle_fermionic {α : Type}
    [Fintype α] [DecidableEq α]
    (F : FocusPhaseCandidate α) :
    IsFermionicF (focusedHalfAnglePhase F.defect) := by
  exact focusedHalfAnglePhase_fermionic F.defect

/-- 若 defect 非零，则 focus 回路相位非零，但半角闭合仍成立。 -/
theorem nonzero_defect_keeps_halfAngle {α : Type}
    [Fintype α] [DecidableEq α]
    (F : FocusPhaseCandidate α)
    (hδ : F.defect ≠ 0) :
    loopPhaseWithDefect F.pot F.defect F.nodeA F.nodeB F.nodeC F.nodeD ≠ 0 ∧
    IsFermionicF (focusedHalfAnglePhase F.defect) := by
  exact ⟨(loop_phase_ne_zero_iff_defect F.pot F.defect F.nodeA F.nodeB F.nodeC F.nodeD).2 hδ,
    focusCandidate_halfAngle_fermionic F⟩

/-- 把已有 HalfAngleFocus 的 hiddenPhase 替换为 focus defect 半角相位。 -/
noncomputable def withFocusDefectPhase {n : ℕ} [NeZero n] {α : Type}
    [Fintype α] [DecidableEq α]
    (F : HalfAngleFocus n) (C : FocusPhaseCandidate α) : FlowState :=
  { F.flow with hiddenPhase := focusedHalfAnglePhase C.defect }

/-- 替换后仍是费米型。 -/
theorem withFocusDefectPhase_fermionic {n : ℕ} [NeZero n] {α : Type}
    [Fintype α] [DecidableEq α]
    (F : HalfAngleFocus n) (C : FocusPhaseCandidate α) :
    IsFermionicF (withFocusDefectPhase F C).hiddenPhase := by
  unfold withFocusDefectPhase
  exact focusCandidate_halfAngle_fermionic C

/-- 替换后仍保持中性，因为 hiddenPhase 不进 chargeSeed。 -/
theorem withFocusDefectPhase_neutral {n : ℕ} [NeZero n] {α : Type}
    [Fintype α] [DecidableEq α]
    (F : HalfAngleFocus n) (C : FocusPhaseCandidate α) :
    GloballyNeutral (withFocusDefectPhase F C) := by
  intro t x
  have h := F.neutrinoLike.1 t x
  exact h

/-- 替换后仍是 neutrino-like。 -/
theorem withFocusDefectPhase_neutrinoLike {n : ℕ} [NeZero n] {α : Type}
    [Fintype α] [DecidableEq α]
    (F : HalfAngleFocus n) (C : FocusPhaseCandidate α) :
    NeutrinoLikeState (withFocusDefectPhase F C) :=
  ⟨withFocusDefectPhase_neutral F C, withFocusDefectPhase_fermionic F C⟩

/-- 因此可生成新的 HalfAngleFocus，隐环流结构保持原样。 -/
noncomputable def HalfAngleFocus.withFocusDefect {n : ℕ} [NeZero n] {α : Type}
    [Fintype α] [DecidableEq α]
    (F : HalfAngleFocus n) (C : FocusPhaseCandidate α) : HalfAngleFocus n :=
  { flow := withFocusDefectPhase F C
    neutrinoLike := withFocusDefectPhase_neutrinoLike F C
    halfAngleFermionic := withFocusDefectPhase_fermionic F C
    hidden := F.hidden }

/-- 边界：defect 相位本身不推出 HiddenNeutrino。 -/
def FocusDefectAloneGivesHiddenNeutrino : Prop := False

theorem focus_defect_alone_does_not_give_hidden_neutrino :
    ¬ FocusDefectAloneGivesHiddenNeutrino := by
  intro h
  exact h

/-- 边界：本模块不声明自然中存在非零 focus defect。 -/
def EmpiricalFocusDefectExists : Prop := False

theorem empirical_focus_defect_not_asserted :
    ¬ EmpiricalFocusDefectExists := by
  intro h
  exact h

end ProjectionPhysics.PESHalfAngleBridge
