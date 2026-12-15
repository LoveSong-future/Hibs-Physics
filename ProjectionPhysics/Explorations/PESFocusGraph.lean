-- ProjectionPhysics — PESFocusGraph：零点扩散焦点图的离散骨架
--
-- 本模块只形式化最小结构：
--   1. 多个种子按同一扩张规则生长；
--   2. 焦点 = 两个不同种子的可达集交点；
--   3. 焦点一旦出现就持续；
--   4. 继承势相位沿闭合回路相消；
--   5. 非零回路相位必须来自 defect 项。
--
-- 不声称真实零点、真实意识能量或 P=NP。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.PPSCore

namespace ProjectionPhysics.PESFocusGraph

open ProjectionPhysics
open ProjectionPhysics.PPSCore

/-- 前几何种子扩张图：多个种子共享一步扩张规则。 -/
structure FocusGraph (α : Type) [Fintype α] [DecidableEq α] where
  seeds : Finset α
  step : α → Finset α

/-- 单个种子对应的 PPS 扩张结构。 -/
def expansionOf {α : Type} [Fintype α] [DecidableEq α]
    (G : FocusGraph α) (s : α) : SeedExpansion α :=
  { seed := s
    step := G.step
    targets := Finset.univ }

/-- 从种子 s 出发第 n 步可达集。 -/
def reach {α : Type} [Fintype α] [DecidableEq α]
    (G : FocusGraph α) (s : α) (n : ℕ) : Finset α :=
  (expansionOf G s).reach n

/-- x 是第 n 步焦点：至少两个不同种子同时可达 x。 -/
def IsFocusAt {α : Type} [Fintype α] [DecidableEq α]
    (G : FocusGraph α) (x : α) (n : ℕ) : Prop :=
  ∃ s ∈ G.seeds, ∃ t ∈ G.seeds,
    s ≠ t ∧ x ∈ reach G s n ∧ x ∈ reach G t n

/-- 焦点一旦出现，下一步仍出现。 -/
theorem focus_persists {α : Type} [Fintype α] [DecidableEq α]
    {G : FocusGraph α} {x : α} {n : ℕ}
    (h : IsFocusAt G x n) : IsFocusAt G x (n + 1) := by
  rcases h with ⟨s, hs, t, ht, hst, hxs, hxt⟩
  refine ⟨s, hs, t, ht, hst, ?_, ?_⟩
  · unfold reach at hxs ⊢
    exact seedExpansion_reach_subset_succ (expansionOf G s) n hxs
  · unfold reach at hxt ⊢
    exact seedExpansion_reach_subset_succ (expansionOf G t) n hxt

/-- 焦点可判定：Finset 图上的最小可判死性。 -/
instance instDecidableIsFocusAt {α : Type} [Fintype α] [DecidableEq α]
    (G : FocusGraph α) (x : α) (n : ℕ) :
    Decidable (IsFocusAt G x n) := by
  unfold IsFocusAt reach
  infer_instance

/-- 闭合四边回路上，由势函数继承的相位。 -/
def loopPhaseFromPotential {α : Type} (pot : α → ℝ) (a b c d : α) : ℝ :=
  (pot b - pot a) +
  (pot c - pot b) +
  (pot d - pot c) +
  (pot a - pot d)

/-- 继承势相位在任意闭合回路上为零。 -/
theorem loopPhaseFromPotential_eq_zero {α : Type}
    (pot : α → ℝ) (a b c d : α) :
    loopPhaseFromPotential pot a b c d = 0 := by
  unfold loopPhaseFromPotential
  ring

/-- 带缺陷的回路相位。 -/
def loopPhaseWithDefect {α : Type} (pot : α → ℝ) (δ : ℝ) (a b c d : α) : ℝ :=
  loopPhaseFromPotential pot a b c d + δ

/-- 缺陷回路相位等于 defect 本身。 -/
theorem loopPhaseWithDefect_eq_defect {α : Type}
    (pot : α → ℝ) (δ : ℝ) (a b c d : α) :
    loopPhaseWithDefect pot δ a b c d = δ := by
  unfold loopPhaseWithDefect
  rw [loopPhaseFromPotential_eq_zero]
  ring

/-- 非零回路相位当且仅当 defect 非零。 -/
theorem loopPhaseWithDefect_ne_zero_iff {α : Type}
    (pot : α → ℝ) (δ : ℝ) (a b c d : α) :
    loopPhaseWithDefect pot δ a b c d ≠ 0 ↔ δ ≠ 0 := by
  rw [loopPhaseWithDefect_eq_defect]

/-- 焦点回路候选：有焦点结构，同时回路缺陷相位非零。 -/
structure FocusPhaseCandidate (α : Type) [Fintype α] [DecidableEq α] where
  graph : FocusGraph α
  nodeA : α
  nodeB : α
  nodeC : α
  nodeD : α
  n : ℕ
  focus_a : IsFocusAt graph nodeA n
  focus_c : IsFocusAt graph nodeC n
  pot : α → ℝ
  defect : ℝ
  defect_ne_zero : defect ≠ 0

/-- 焦点回路候选给出非零回路相位。 -/
theorem focusPhaseCandidate_nonzero {α : Type} [Fintype α] [DecidableEq α]
    (F : FocusPhaseCandidate α) :
    loopPhaseWithDefect F.pot F.defect F.nodeA F.nodeB F.nodeC F.nodeD ≠ 0 := by
  unfold loopPhaseWithDefect
  rw [loopPhaseFromPotential_eq_zero]
  simpa using F.defect_ne_zero

/-- 边界：本模块不证明真实零点扩张或真实 focus defect 存在。 -/
def EmpiricalFocusDefectExists : Prop := False

theorem no_empirical_focus_defect_in_this_module :
    ¬ EmpiricalFocusDefectExists := by
  intro h
  exact h

end ProjectionPhysics.PESFocusGraph
