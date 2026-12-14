-- ProjectionPhysics — PPSCore：前几何相位基底 PPS 的最小核心骨架
--
-- 目标：只给结构接口和离散判据，不声称已证物理。
--
-- 本模块复用：
--   · FlowStateSpace.FlowState：不新造物理本体，只把它包成 PPSState；
--   · VibrationStatistics.ClosureFactor：把“ locked polarity ”读成闭包相因子 ±1；
--   · GravityControl.fluctuationEnergy：给扩张/交点骨架挂一个代价读数（非复杂度）。
--
-- 内容：
--   PPS1  PPSState                     相位频率/有限支撑的态接口
--   PPS2  PhaseResonant                非空有限相位函数总和为零
--   PPS3  PhaseRigidityFrom            某阶锁定后事件继承同一极性 + 不可翻转定理
--   PPS4  SeedExpansion                点种子 → 有限扩张 → 交点判定（可判死骨架）
--   PPS5  边界                          不证明意识能量、零点能提取、P=NP、三维必然性
--
-- 诚实边界：
--   · `rank` 只是有限支撑的基数，不是空间维数；没有三维必然性定理。
--   · `SeedExpansion` 是可判定离散骨架，不是任何 P=NP 证明，也不编码 SAT/CNF。
--   · `cost` 是 GravityControl 的起伏能量读数，不是算法复杂度或能量提取协议。
--   · 本模块不证明任何物理本体、能量来源、意识机制或连续极限。

import Mathlib.Algebra.BigOperators.Group.Finset.Basic
import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Data.Finset.Union
import Mathlib.Basic.Real.Basic
import Mathlib.Basic.Complex.Basic
import Mathlib.Tactic
import ProjectionPhysics.Explorations.FlowStateSpace
import ProjectionPhysics.Explorations.VibrationStatistics
import ProjectionPhysics.GravityControl

open scoped BigOperators

namespace ProjectionPhysics.PPSCore

open ProjectionPhysics
open ProjectionPhysics.FlowStateSpace
open ProjectionPhysics.VibrationStatistics
open ProjectionPhysics.GravityControl

/-! ### PPS1. 态接口：包装已有 FlowState，不新造物理本体 -/

/-- 前几何相位基底的最小接口：已有流动态 + 有限相位支撑 + 频率标签。
    `support` 是相位槽的有限集合，`frequency` 只是标签；这里没有空间流形。 -/
structure PPSState (ι : Type) where
  flow : FlowState
  support : Finset ι
  frequency : ι → ℤ

/-- 有限支撑的基数；仅为账本字段，不代表空间维数。 -/
def PPSState.rank (s : PPSState ι) : ℕ :=
  s.support.card

/-- 把已有隐纤维闭包相因子 σ 读成 PPS 的锁定相因子。 -/
def ppsClosure (s : PPSState ι) (σ : ℂ) : Prop :=
  ClosureFactor s.flow.hiddenPhase σ

/-- 玻色型锁定：σ = +1。 -/
def ppsBosonicLocked (s : PPSState ι) : Prop :=
  ppsClosure s 1

/-- 费米型锁定：σ = −1。 -/
def ppsFermionicLocked (s : PPSState ι) : Prop :=
  ppsClosure s (-1)

/-- 复用 VBS1：两圈闭包只由 σ² 控制；PPS 不重证 VibrationStatistics。 -/
theorem pps_closure_two_turns (s : PPSState ι) {σ : ℂ} (h : ppsClosure s σ) :
    ∀ θ : ℝ, s.flow.hiddenPhase (θ + 4 * Real.pi) =
      (σ * σ) * s.flow.hiddenPhase θ :=
  closure_two_turns s.flow.hiddenPhase σ h

/-- 复用 VBS3：同一个非零隐相位不能同时锁定 + 与 −；这是最简“极性不可翻转”边界。 -/
theorem pps_locked_cannot_flip (s : PPSState ι)
    (hb : ppsBosonicLocked s) (hf : ppsFermionicLocked s) :
    ∀ θ : ℝ, s.flow.hiddenPhase θ = 0 :=
  not_bosonic_and_fermionic s.flow.hiddenPhase hb hf

/-! ### PPS2. 相位共振：非空有限相位函数总和为零 -/

/-- 有限相位共振闭合：支撑非空且有限相位和为 0。
    这不是“超球面”定理，只取“相位向量和为零”的最小代数核。 -/
def PhaseResonant {ι : Type} (support : Finset ι) (phase : ι → ℂ) : Prop :=
  support.Nonempty ∧ (∑ i ∈ support, phase i) = 0

/-- PPS 态上的相位共振，仅把支撑换成 `s.support`。 -/
def PPSState.phaseResonant (s : PPSState ι) (phase : ι → ℂ) : Prop :=
  PhaseResonant s.support phase

/-- 空支撑不是共振：避免空和 0 造成平凡共振。 -/
theorem phaseResonant_not_empty {ι : Type} (phase : ι → ℂ) :
    ¬ PhaseResonant (∅ : Finset ι) phase := by
  intro h
  simpa using h.1

/-- 两点相消是最小的非平凡共振见证。 -/
theorem phaseResonant_pair {ι : Type} [DecidableEq ι] {i j : ι}
    (hij : i ≠ j) (phase : ι → ℂ) (hijphase : phase i + phase j = 0) :
    PhaseResonant ({i, j} : Finset ι) phase := by
  constructor
  · exact ⟨i, by simp⟩
  · calc
      (∑ x ∈ ({i, j} : Finset ι), phase x) = phase i + phase j := by
        rw [Finset.sum_insert]
        · simp
        · simp [hij]
      _ = 0 := hijphase

/-- PPS 态共振展开为支撑上的有限和条件。 -/
theorem pps_phaseResonant_iff (s : PPSState ι) (phase : ι → ℂ) :
    s.phaseResonant phase ↔ PhaseResonant s.support phase :=
  Iff.rfl

/-! ### PPS3. 相位刚性：锁定后继承同一极性，且不可翻转 -/

/-- 极性只是二元账本，不是新粒子/新场本体。 -/
inductive Polarity where
  | plus
  | minus
  deriving DecidableEq

/-- 极性翻转算子；只用于证明“翻转与锁定不相容”。 -/
def flipPolarity : Polarity → Polarity
  | .plus => .minus
  | .minus => .plus

@[simp] theorem flipPolarity_plus : flipPolarity .plus = .minus := rfl
@[simp] theorem flipPolarity_minus : flipPolarity .minus = .plus := rfl

/-- 极性翻转不等于自身。 -/
theorem flipPolarity_ne (p : Polarity) : flipPolarity p ≠ p := by
  cases p <;> decide

/-- 从第 `n0` 阶起锁定：所有后续事件都继承第 `n0` 阶极性。 -/
def PhaseRigidityFrom (trace : ℕ → Polarity) (n0 : ℕ) : Prop :=
  ∀ n, n0 ≤ n → trace n = trace n0

/-- 全程刚性是从 0 阶起锁定。 -/
def PhaseRigidity (trace : ℕ → Polarity) : Prop :=
  PhaseRigidityFrom trace 0

/-- 锁定后任意后续阶继承同一极性。 -/
theorem phaseRigidityFrom_inherit {trace : ℕ → Polarity} {n0 : ℕ}
    (h : PhaseRigidityFrom trace n0) {m : ℕ} (hm : n0 ≤ m) :
    trace m = trace n0 :=
  h m hm

/-- ★ 不可翻转定理：锁定后，下一阶不能取相反极性。 -/
theorem phaseRigidityFrom_no_flip {trace : ℕ → Polarity} {n0 : ℕ}
    (h : PhaseRigidityFrom trace n0) {m : ℕ} (hm : n0 ≤ m) :
    trace (m + 1) ≠ flipPolarity (trace m) := by
  have hm0 : trace m = trace n0 := phaseRigidityFrom_inherit h hm
  have hm1 : trace (m + 1) = trace n0 :=
    phaseRigidityFrom_inherit h (Nat.le_trans hm (Nat.le_succ m))
  intro hflip
  rw [hm1, hm0] at hflip
  exact (flipPolarity_ne (trace n0)) hflip.symm

/-- 全程刚性下任意一阶都不能翻转。 -/
theorem phaseRigidity_no_flip {trace : ℕ → Polarity} (h : PhaseRigidity trace)
    (m : ℕ) :
    trace (m + 1) ≠ flipPolarity (trace m) :=
  phaseRigidityFrom_no_flip h (Nat.zero_le m)

/-! ### PPS4. P=NP 类比的最小离散骨架：点种子 → 扩张 → 交点 -/

/-- 可判死的离散骨架：一个种子、有限一步扩张、有限目标集。
    不编码 SAT/CNF，不引入复杂度类，不证明 P=NP。 -/
structure SeedExpansion (α : Type) [DecidableEq α] where
  seed : α
  step : α → Finset α
  targets : Finset α

/-- 第 n 步可达集：保留已达点，并并入一步扩张；有限保证可判定。 -/
def SeedExpansion.reach {α : Type} [DecidableEq α] (E : SeedExpansion α) :
    ℕ → Finset α
  | 0 => {E.seed}
  | n + 1 => E.reach n ∪ (E.reach n).biUnion E.step

/-- 交点判定：第 n 步可达集与目标集有公共点。 -/
def SeedExpansion.Intersects {α : Type} [DecidableEq α] (E : SeedExpansion α) (n : ℕ) :
    Prop :=
  (E.reach n ∩ E.targets).Nonempty

/-- 交点 Prop 可判定：这就是“可判死”的最小含义。 -/
instance SeedExpansion.instDecidableIntersects {α : Type} [DecidableEq α]
    (E : SeedExpansion α) (n : ℕ) : Decidable (E.Intersects n) := by
  unfold SeedExpansion.Intersects
  infer_instance

/-- 可达集在下一步单调扩张。 -/
theorem seedExpansion_reach_subset_succ {α : Type} [DecidableEq α]
    (E : SeedExpansion α) (n : ℕ) : E.reach n ⊆ E.reach (n + 1) := by
  intro x hx
  simp [SeedExpansion.reach, hx]

/-- 第 0 步交点判据：种子是否已在目标集中。 -/
theorem seedExpansion_intersects_zero_iff {α : Type} [DecidableEq α]
    (E : SeedExpansion α) : E.Intersects 0 ↔ E.seed ∈ E.targets := by
  constructor
  · rintro ⟨x, hx⟩
    have hx' := Finset.mem_inter.mp hx
    have hxs : x = E.seed := by
      simpa [SeedExpansion.reach] using hx'.1
    simpa [hxs] using hx'.2
  · intro h
    refine ⟨E.seed, ?_⟩
    simp [SeedExpansion.reach, h]

/-- 交点一旦出现，下一步仍出现（扩张只增不减）。 -/
theorem seedExpansion_intersects_mono_succ {α : Type} [DecidableEq α]
    (E : SeedExpansion α) {n : ℕ} : E.Intersects n → E.Intersects (n + 1) := by
  rintro ⟨x, hx⟩
  have hx' := Finset.mem_inter.mp hx
  exact ⟨x, Finset.mem_inter.mpr
    ⟨seedExpansion_reach_subset_succ E n hx'.1, hx'.2⟩⟩

/-- 把 GravityControl 的起伏能量读数挂到目标集上；仅为代价接口，非复杂度。 -/
noncomputable def SeedExpansion.cost {α : Type} [DecidableEq α]
    (E : SeedExpansion α) (v : α → ℝ) : ℝ :=
  fluctuationEnergy E.targets v

/-- 复用 GCA2a：代价读数非负。 -/
theorem seedExpansion_cost_nonneg {α : Type} [DecidableEq α]
    (E : SeedExpansion α) (v : α → ℝ) : 0 ≤ E.cost v := by
  unfold SeedExpansion.cost
  exact fluctuationEnergy_nonneg E.targets v

/-! ### PPS5. 明确边界（写死） -/

/-- 本模块范围的机器可读摘要。 -/
def PPS_SCOPE : String :=
  "PPS最小骨架: PPSState包装FlowState + PhaseResonant有限相位和为零 + PhaseRigidityFrom锁定继承/不可翻 + SeedExpansion点种子有限扩张交点可判定; rank非维数; 不证意识能量/零点能提取/P=NP/三维必然性"

/-- 显式禁止的声称：本模块不形式化这些命题，只把它们标为 False 边界。 -/
def PPSConsciousnessEnergyClaim : Prop := False
def PPSZeroPointExtractionClaim : Prop := False
def PPSEqualsNPClaim : Prop := False
def PPSThreeDimensionalNecessityClaim : Prop := False

theorem pps_core_does_not_claim_consciousness_energy :
    ¬ PPSConsciousnessEnergyClaim := by
  intro h
  exact h

theorem pps_core_does_not_claim_zero_point_extraction :
    ¬ PPSZeroPointExtractionClaim := by
  intro h
  exact h

theorem pps_core_does_not_claim_p_equals_np :
    ¬ PPSEqualsNPClaim := by
  intro h
  exact h

theorem pps_core_does_not_claim_three_dimensional_necessity :
    ¬ PPSThreeDimensionalNecessityClaim := by
  intro h
  exact h

end ProjectionPhysics.PPSCore
