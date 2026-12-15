-- ProjectionPhysics — PESDefectSpectrum：defect 谱与 bench 候选信号的桥
--
-- 本模块把两条线接起来：
--   1. MuSearchProtocol 的 R_ci 扫参候选：q/B 对照 + 几何窗口 + 3σ；
--   2. PES 的 focus loop + nonzero defect -> HalfAngleFocus。
--
-- 结论：
--   bench 候选 + 非零 defect 谱 + 焦点环路 => HalfAngleFocus；
--   全局零 defect 谱必死。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.MuSearchProtocol
import ProjectionPhysics.Explorations.PESFocusToNeutrino
import ProjectionPhysics.Explorations.PESHiddenCycle

namespace ProjectionPhysics.PESDefectSpectrum

open ProjectionPhysics
open ProjectionPhysics.MuSearchProtocol
open ProjectionPhysics.PESFocusGraph
open ProjectionPhysics.PESHiddenCycle
open ProjectionPhysics.PESFocusToNeutrino
open ProjectionPhysics.PPSNeutrinoFocus

/-- defect 谱：每个驱动参数对应一个 focus defect 值。 -/
def DefectSpectrum := DriveParams → ℝ

/-- 全局零 defect 谱：死谱。 -/
def ZeroDefectSpectrum (D : DefectSpectrum) : Prop :=
  ∀ p : DriveParams, D p = 0

/-- 候选扫参 + defect 谱 + 焦点环路是一致的 PES 候选。 -/
structure FocusDefectCandidate (α : Type) [Fintype α] [DecidableEq α]
    (G : FocusGraph α) (n : ℕ) where
  observation : RciObservation
  observation_candidate : Candidate observation
  spectrum : DefectSpectrum
  spectrum_nonzero : spectrum observation.params ≠ 0
  loop : FocusLoop α G n

/-- 用候选参数处的 defect 给焦点环路加缺陷。 -/
noncomputable def candidateFocusLoop {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ}
    (C : FocusDefectCandidate α G n) : FocusLoopWithDefect α G n :=
  { nodes := C.loop.nodes
    step := C.loop.step
    focus := C.loop.focus
    defect := C.spectrum C.observation.params
    defect_ne_zero := C.spectrum_nonzero }

/-- bench 候选 + 非零 defect 谱 + 焦点环路 => HalfAngleFocus。 -/
noncomputable def FocusDefectCandidate.toHalfAngleFocus {α : Type}
    [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ} [NeZero n]
    (C : FocusDefectCandidate α G n) : HalfAngleFocus n :=
  halfAngleFocusOfFocusLoop (candidateFocusLoop C)

/-- 候选给出 MuSearchProtocol 的 SearchGoal。 -/
theorem FocusDefectCandidate_to_searchGoal {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ}
    (C : FocusDefectCandidate α G n) : SearchGoal := by
  exact ⟨C.observation, C.observation_candidate⟩

/-- 候选 defect 非零。 -/
theorem FocusDefectCandidate_defect_ne_zero {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ}
    (C : FocusDefectCandidate α G n) :
    C.spectrum C.observation.params ≠ 0 :=
  C.spectrum_nonzero

/-- 全局零 defect 谱不能产生候选。 -/
theorem zero_spectrum_kills_candidate {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ}
    (C : FocusDefectCandidate α G n)
    (hz : ZeroDefectSpectrum C.spectrum) : False := by
  exact C.spectrum_nonzero (hz C.observation.params)

/-- 若 defect 谱处处为零，则不能由 PES 路线生成 HalfAngleFocus。 -/
theorem zero_spectrum_no_halfAngleFocus {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ} [NeZero n]
    (C : FocusDefectCandidate α G n)
    (hz : ZeroDefectSpectrum C.spectrum) : False :=
  zero_spectrum_kills_candidate C hz

/-- 边界：本模块不声明真实候选或真实谱存在。 -/
def EmpiricalFocusDefectCandidateExists : Prop := False

theorem empirical_focus_defect_candidate_not_asserted :
    ¬ EmpiricalFocusDefectCandidateExists := by
  intro h
  exact h

end ProjectionPhysics.PESDefectSpectrum
