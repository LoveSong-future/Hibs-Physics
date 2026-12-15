-- ProjectionPhysics — PESFocusToNeutrino：focus loop 到完整 HalfAngleFocus
--
-- 本模块把此前两座桥合起来：
--   focus loop + defect -> half-angle phase
--   focus loop + defect -> HiddenNeutrino
-- 因而可直接构造 HalfAngleFocus。
--
-- 另在 n=3 上证明无散度隐环流为常值，说明 defect 作为环流幅值是被
-- 无散度条件唯一确定的，而不是自由塞入。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.PESHiddenCycle
import ProjectionPhysics.Explorations.PESHalfAngleBridge
import ProjectionPhysics.Explorations.PPSNeutrinoFocus
import ProjectionPhysics.Explorations.FlowStateSpace
import ProjectionPhysics.Explorations.VibrationStatistics

namespace ProjectionPhysics.PESFocusToNeutrino

open ProjectionPhysics
open ProjectionPhysics.PESFocusGraph
open ProjectionPhysics.PESHiddenCycle
open ProjectionPhysics.PESHalfAngleBridge
open ProjectionPhysics.PPSNeutrinoFocus
open ProjectionPhysics.FlowStateSpace
open ProjectionPhysics.VibrationStatistics
open ProjectionPhysics.NeutralHiddenOscillation

/-- focus defect 对应的最小 FlowState：零空间流、半角相位、mu=0。 -/
noncomputable def focusFlowState {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ}
    (L : FocusLoopWithDefect α G n) : FlowState :=
  { C := fun _ _ => 0
    hiddenPhase := focusedHalfAnglePhase L.defect
    mu := 0 }

/-- focusFlowState 全局中性。 -/
theorem focusFlowState_globallyNeutral {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ}
    (L : FocusLoopWithDefect α G n) :
    GloballyNeutral (focusFlowState L) := by
  intro t x
  simp [focusFlowState, NeutralAt, chargeSeed, Dx]

/-- focusFlowState 的隐相位是费米型。 -/
theorem focusFlowState_fermionic {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ}
    (L : FocusLoopWithDefect α G n) :
    IsFermionicF (focusFlowState L).hiddenPhase := by
  unfold focusFlowState
  exact focusedHalfAnglePhase_fermionic L.defect

/-- focusFlowState 是 neutrino-like。 -/
theorem focusFlowState_neutrinoLike {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ}
    (L : FocusLoopWithDefect α G n) :
    NeutrinoLikeState (focusFlowState L) :=
  ⟨focusFlowState_globallyNeutral L, focusFlowState_fermionic L⟩

/-- focus loop + defect 直接给完整 HalfAngleFocus。 -/
noncomputable def halfAngleFocusOfFocusLoop {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ} [NeZero n]
    (L : FocusLoopWithDefect α G n) : HalfAngleFocus n :=
  { flow := focusFlowState L
    neutrinoLike := focusFlowState_neutrinoLike L
    halfAngleFermionic := focusFlowState_fermionic L
    hidden := hiddenNeutrinoOfFocusLoop L }

/-! ### n=3：无散度隐环流的唯一性攻击 -/

/-- 三环上无散度隐环流必为常值。 -/
theorem divFree_cycle3_eq_const {h : HiddenCycle 3} (hd : IsDivFree h) :
    ∀ i : Fin 3, h i = h 0 := by
  have h01 : h 1 = h 0 := by
    have hh := hd 0
    norm_num [divCycle, next] at hh
    linarith
  have h12 : h 2 = h 1 := by
    have hh := hd 1
    norm_num [divCycle, next] at hh
    linarith
  intro i
  fin_cases i
  · rfl
  · exact h01
  · exact h12.trans h01

/-- 若三环无散度且 h 0 = c，则 h 等于 constantCycle c。 -/
theorem divFree_cycle3_eq_constantCycle {h : HiddenCycle 3}
    (hd : IsDivFree h) (c : ℝ) (h0 : h 0 = c) :
    h = constantCycle c := by
  funext i
  rw [divFree_cycle3_eq_const hd i, h0]
  rfl

/-- focus defect 三环的唯一性：同零点和同 defect 的无散度环流相同。 -/
theorem focus_defect_cycle3_unique {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {h : HiddenCycle 3}
    (L : FocusLoopWithDefect α G 3)
    (hd : IsDivFree h) (h0 : h 0 = L.defect) :
    h = constantCycle L.defect := by
  exact divFree_cycle3_eq_constantCycle hd L.defect h0

/-- defect=0 时，三环常值环流的环流为零，不能给 HiddenNeutrino。 -/
theorem zero_defect_cycle3_circulation_zero {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α}
    (L : FocusLoopWithDefect α G 3) (hδ : L.defect = 0) :
    circulation (hiddenCycleOfFocusDefect L) = 0 := by
  unfold hiddenCycleOfFocusDefect
  rw [hδ, circulation_constant]
  ring

/-- 边界：本模块不声明自然中存在 focus loop defect。 -/
def EmpiricalFocusLoopDefectExists : Prop := False

theorem empirical_focus_loop_defect_not_asserted :
    ¬ EmpiricalFocusLoopDefectExists := by
  intro h
  exact h

end ProjectionPhysics.PESFocusToNeutrino
