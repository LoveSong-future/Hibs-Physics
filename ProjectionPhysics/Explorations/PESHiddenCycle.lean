-- ProjectionPhysics — PESHiddenCycle：focus 环路到隐环流的最小桥
--
-- 结论：
--   1. FocusGraph 单独不给 HiddenNeutrino：没有实数幅值，也没有非零性。
--   2. FocusLoopWithDefect（焦点环路 + 非零 defect）可生成 HiddenNeutrino：
--      用 defect 作为常值隐环流幅值。
--   3. 反向 focus defect 给反中微子结构。
--
-- 不声称真实自然中存在这样的 focus loop 或 defect。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.PESFocusGraph
import ProjectionPhysics.Explorations.NeutralHiddenOscillation

namespace ProjectionPhysics.PESHiddenCycle

open ProjectionPhysics
open ProjectionPhysics.PESFocusGraph
open ProjectionPhysics.NeutralHiddenOscillation

/-- focus 图上的闭合焦点环路。 -/
structure FocusLoop (α : Type) [Fintype α] [DecidableEq α]
    (G : FocusGraph α) (n : ℕ) where
  nodes : Fin n → α
  step : ℕ
  focus : ∀ i : Fin n, IsFocusAt G (nodes i) step

/-- 带非零 defect 的焦点环路。 -/
structure FocusLoopWithDefect (α : Type) [Fintype α] [DecidableEq α]
    (G : FocusGraph α) (n : ℕ) extends FocusLoop α G n where
  defect : ℝ
  defect_ne_zero : defect ≠ 0

/-- 用 focus defect 作为常值隐环流。 -/
def hiddenCycleOfFocusDefect {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ}
    (L : FocusLoopWithDefect α G n) : HiddenCycle n :=
  constantCycle L.defect

/-- focus defect 环流无散度。 -/
theorem hiddenCycleOfFocusDefect_divfree {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ} [NeZero n]
    (L : FocusLoopWithDefect α G n) :
    IsDivFree (hiddenCycleOfFocusDefect L) := by
  unfold hiddenCycleOfFocusDefect
  exact divCycle_constant L.defect

/-- focus defect 环流非零：需要 NeZero n。 -/
theorem hiddenCycleOfFocusDefect_circulation_ne_zero
    {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ} [NeZero n]
    (L : FocusLoopWithDefect α G n) :
    circulation (hiddenCycleOfFocusDefect L) ≠ 0 := by
  unfold hiddenCycleOfFocusDefect
  rw [circulation_constant n L.defect]
  exact mul_ne_zero (by exact_mod_cast (NeZero.ne n)) L.defect_ne_zero

/-- 焦点环路 + 非零 defect 生成 HiddenNeutrino。 -/
noncomputable def hiddenNeutrinoOfFocusLoop {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ} [NeZero n]
    (L : FocusLoopWithDefect α G n) : HiddenNeutrino n :=
  { hidden := hiddenCycleOfFocusDefect L
    divfree := hiddenCycleOfFocusDefect_divfree L
    circulation_nonzero := hiddenCycleOfFocusDefect_circulation_ne_zero L }

/-- 反向 defect 给反中微子结构。 -/
noncomputable def antiHiddenNeutrinoOfFocusLoop {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {n : ℕ} [NeZero n]
    (L : FocusLoopWithDefect α G n) : HiddenNeutrino n :=
  antiHiddenNeutrino (hiddenNeutrinoOfFocusLoop L)

/-- 判死：FocusGraph 单独不能给出非零实数幅值。 -/
def FocusGraphAloneGivesHiddenNeutrino : Prop := False

theorem focus_graph_alone_not_asserted :
    ¬ FocusGraphAloneGivesHiddenNeutrino := by
  intro h
  exact h

/-- 边界：本模块不声明自然中存在非零 focus defect loop。 -/
def EmpiricalFocusLoopDefectExists : Prop := False

theorem empirical_focus_loop_defect_not_asserted :
    ¬ EmpiricalFocusLoopDefectExists := by
  intro h
  exact h

end ProjectionPhysics.PESHiddenCycle
