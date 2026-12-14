-- ProjectionPhysics — PPSFlowBridge：H-FLOW / H-QA 的最小结构接口
--
-- 目标：把「相位梯度产生归一化流」与「相位同步 ⟺ Q_A = 0」写成可编译的结构桥。
--
-- 复用（不重证、不修改）：
--   · GravityControl.fluctuationEnergy / flatten / flatten_kills_energy /
--     fluctuationEnergy_eq_zero_iff
--   · FlowStateSpace.FlowState / chargeSeed / NeutralAt / GloballyNeutral
--   · MaxwellSpace.SpaceField / Dx
--
-- 内容：
--   PFB1  PhaseVelocityField / PhaseSynchronized / phaseSynchronized_iff_energy_zero
--   PFB2  flowNorm / flowNormSq / NormalizedFlow：C = c·v/‖v‖，‖C‖ = c
--   PFB3  PPSFlowBridge：flow_alignment ⟹ Q_A = 0 ⇒ GloballyNeutral
--   PFB4  边界：结构桥，不证明前几何基底真实存在
--
-- 诚实边界（写最前面）：
--   · 相位速度场只是 ι→ℝ 的接口，不是真实相位函数的梯度定理；
--   · NormalizedFlow 直接假设 C = c·v/‖v‖，不声称从相位函数推导出 SpaceField；
--   · flow_alignment 是桥的假设，不是推导出的物理定律；
--   · c 的普适性、规范固定、电荷量子化均未证。

import Mathlib.Algebra.BigOperators.Group.Finset.Basic
import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Basic.Real.Basic
import Mathlib.Analysis.Real.Sqrt
import Mathlib.Tactic

import ProjectionPhysics.GravityControl
import ProjectionPhysics.Explorations.FlowStateSpace
import ProjectionPhysics.Explorations.MaxwellSpace

set_option linter.unusedSectionVars false
set_option linter.dupNamespace false

open scoped BigOperators

namespace ProjectionPhysics.PPSFlowBridge

open ProjectionPhysics
open ProjectionPhysics.GravityControl
open ProjectionPhysics.FlowStateSpace

variable {ι : Type} [DecidableEq ι]

/-! ### PFB1. 相位速度场与相位同步（H-QA 判据） -/

/-- 相位速度场：只把每个相位槽的流速读成一个实数。
    这是 H-FLOW 的最小输入接口，不假设相位函数或前几何基底真实存在。 -/
abbrev PhaseVelocityField (ι : Type) := ι → ℝ

/-- 相位同步：非空区域 A 上存在共同相位速度 ω，区域内速度处处为 ω。
    非空条件排除空集上的真空同步，使下面的 ⟺ 判据非平凡。 -/
def PhaseSynchronized (A : Finset ι) (v : PhaseVelocityField ι) : Prop :=
  A.Nonempty ∧ ∃ ω : ℝ, ∀ i ∈ A, v i = ω

/-- ★ PFB1（H-QA 核心判据）：相位同步 ⟺ 非空区域且起伏能量 Q_A(v) = 0。
    正向用 GravityControl 的区域均值常值引理，反向直接用 GCA2b。 -/
theorem phaseSynchronized_iff_energy_zero (A : Finset ι) (v : PhaseVelocityField ι) :
    PhaseSynchronized A v ↔ A.Nonempty ∧ fluctuationEnergy A v = 0 := by
  constructor
  · rintro ⟨hA, ω, hω⟩
    refine ⟨hA, ?_⟩
    rw [fluctuationEnergy_eq_zero_iff A v]
    intro i hi
    rw [hω i hi, regionMean_eq_of_const hA hω]
  · rintro ⟨hA, hE⟩
    have hconst : ∀ i ∈ A, v i = regionMean A v :=
      (fluctuationEnergy_eq_zero_iff A v).mp hE
    exact ⟨hA, regionMean A v, hconst⟩

/-- 单向读出：相位同步 ⟹ Q_A = 0。 -/
theorem energy_zero_of_phaseSynchronized (A : Finset ι) (v : PhaseVelocityField ι)
    (h : PhaseSynchronized A v) : fluctuationEnergy A v = 0 :=
  ((phaseSynchronized_iff_energy_zero A v).mp h).2

/-- 反向读出：A 非空且 Q_A = 0 ⟹ 相位同步。 -/
theorem phaseSynchronized_of_energy_zero (A : Finset ι) (v : PhaseVelocityField ι)
    (hA : A.Nonempty) (hE : fluctuationEnergy A v = 0) : PhaseSynchronized A v :=
  (phaseSynchronized_iff_energy_zero A v).mpr ⟨hA, hE⟩

/-- 复用 GCA2c（flatten_kills_energy）：抹平后的相位速度场能量归零。 -/
theorem flattened_phase_energy_zero (A : Finset ι) (hA : A.Nonempty)
    (v : PhaseVelocityField ι) : fluctuationEnergy A (flatten A v) = 0 :=
  flatten_kills_energy A hA v

/-- 抹平把相位速度场变成 A 上同步的场（GCA1 的相位读法）。 -/
theorem flatten_phaseSynchronized (A : Finset ι) (hA : A.Nonempty)
    (v : PhaseVelocityField ι) : PhaseSynchronized A (flatten A v) := by
  refine ⟨hA, regionMean A v, ?_⟩
  intro i hi
  exact flatten_apply_mem hi

/-! ### PFB2. 归一化流：C = c·v/‖v‖（SLS1「模长 c」的结构接口） -/

/-- 区域 A 上的平方范数 ‖v‖²_A = Σ_{i∈A} v_i²。 -/
def flowNormSq (A : Finset ι) (v : ι → ℝ) : ℝ :=
  A.sum (fun i => (v i) ^ 2)

/-- 区域 A 上的范数 ‖v‖_A = sqrt(Σ_{i∈A} v_i²)。 -/
noncomputable def flowNorm (A : Finset ι) (v : ι → ℝ) : ℝ :=
  Real.sqrt (flowNormSq A v)

lemma flowNormSq_nonneg (A : Finset ι) (v : ι → ℝ) : 0 ≤ flowNormSq A v := by
  unfold flowNormSq
  exact Finset.sum_nonneg (fun i _ => sq_nonneg (v i))

lemma flowNorm_sq (A : Finset ι) (v : ι → ℝ) :
    (flowNorm A v) ^ 2 = flowNormSq A v := by
  unfold flowNorm
  exact Real.sq_sqrt (flowNormSq_nonneg A v)

lemma flowNormSq_eq_zero_iff (A : Finset ι) (v : ι → ℝ) :
    flowNormSq A v = 0 ↔ ∀ i ∈ A, v i = 0 := by
  unfold flowNormSq
  constructor
  · intro h i hi
    have hnonneg : ∀ j ∈ A, 0 ≤ (v j) ^ 2 := fun j _ => sq_nonneg (v j)
    have hz : (v i) ^ 2 = 0 := (Finset.sum_eq_zero_iff_of_nonneg hnonneg).mp h i hi
    exact sq_eq_zero_iff.mp hz
  · intro h
    apply Finset.sum_eq_zero
    intro i hi
    rw [h i hi]
    ring

lemma flowNorm_eq_zero_iff (A : Finset ι) (v : ι → ℝ) :
    flowNorm A v = 0 ↔ ∀ i ∈ A, v i = 0 := by
  constructor
  · intro hn i hi
    have hs : flowNormSq A v = 0 := by
      rw [← flowNorm_sq A v, hn]
      norm_num
    exact (flowNormSq_eq_zero_iff A v).mp hs i hi
  · intro h
    have hs : flowNormSq A v = 0 := (flowNormSq_eq_zero_iff A v).mpr h
    unfold flowNorm
    rw [hs, Real.sqrt_zero]

lemma flowNormSq_smul_div (A : Finset ι) (v : ι → ℝ) (a n : ℝ) :
    flowNormSq A (fun i => a * v i / n) = (a / n) ^ 2 * flowNormSq A v := by
  unfold flowNormSq
  rw [Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro i hi
  ring

/-- 归一化流的结构接口：只声明 C = c·v/‖v‖、c > 0、‖v‖ ≠ 0。
    这里 `field` 是相位槽上的流 profile；**不声称**它来自真实相位函数。 -/
structure NormalizedFlow (A : Finset ι) (v : ι → ℝ) (c : ℝ) where
  field : ι → ℝ
  c_pos : 0 < c
  v_norm_ne : flowNorm A v ≠ 0
  eq_normalize : field = fun i => c * v i / flowNorm A v

/-- ★ PFB2a：归一化后平方范数 = c²（SLS1「模长 c」的平方形式）。 -/
theorem normalizedFlow_normSq (A : Finset ι) (v : ι → ℝ) (c : ℝ)
    (F : NormalizedFlow A v c) : flowNormSq A F.field = c ^ 2 := by
  rw [F.eq_normalize, flowNormSq_smul_div]
  rw [← flowNorm_sq A v]
  field_simp [F.v_norm_ne]

/-- ★ PFB2b：归一化后范数 = c（c > 0）；这是「|C| = c」思想的接口版。 -/
theorem normalizedFlow_norm (A : Finset ι) (v : ι → ℝ) (c : ℝ)
    (F : NormalizedFlow A v c) : flowNorm A F.field = c := by
  unfold flowNorm
  rw [normalizedFlow_normSq A v c F, Real.sqrt_sq_eq_abs, abs_of_pos F.c_pos]

/-- H-QA 的方向条件：相位速度场在 A 上零均值（方差方向的标准化条件）。 -/
def MeanZeroOn (A : Finset ι) (v : ι → ℝ) : Prop :=
  regionMean A v = 0

/-- 零均值方向上，起伏能量 Q_A 与原始平方范数一致。 -/
lemma fluctuationEnergy_eq_normSq_of_meanZero (A : Finset ι) (v : ι → ℝ)
    (hv : MeanZeroOn A v) : fluctuationEnergy A v = flowNormSq A v := by
  unfold fluctuationEnergy flowNormSq
  rw [hv]
  simp

/-- 区域均值对常数倍线性。 -/
lemma regionMean_mul_const (A : Finset ι) (v : ι → ℝ) (a : ℝ) :
    regionMean A (fun i => a * v i) = a * regionMean A v := by
  unfold regionMean
  rw [← Finset.mul_sum]
  ring

/-- 归一化保持零均值方向。 -/
lemma normalizedField_meanZero (A : Finset ι) (v : ι → ℝ) (c : ℝ)
    (F : NormalizedFlow A v c) (hv : MeanZeroOn A v) : MeanZeroOn A F.field := by
  unfold MeanZeroOn at hv ⊢
  have hfield : F.field = fun i => (c / flowNorm A v) * v i := by
    rw [F.eq_normalize]
    funext i
    ring
  rw [hfield, regionMean_mul_const, hv]
  ring

/-- ★ PFB2c（H-QA 权重）：零均值方向上归一化流的能量/平方范数 = 1。
    这是 QAWeightDerivation「归一化方向权重为 1」在同一 Q_A 上的接口版。 -/
theorem normalizedFlow_energy_div_normSq (A : Finset ι) (v : ι → ℝ) (c : ℝ)
    (F : NormalizedFlow A v c) (hv : MeanZeroOn A v) :
    fluctuationEnergy A F.field / flowNormSq A F.field = 1 := by
  have hmean : MeanZeroOn A F.field := normalizedField_meanZero A v c F hv
  have henergy : fluctuationEnergy A F.field = flowNormSq A F.field :=
    fluctuationEnergy_eq_normSq_of_meanZero A F.field hmean
  rw [henergy]
  exact div_self (by
    rw [normalizedFlow_normSq A v c F]
    exact pow_ne_zero 2 (ne_of_gt F.c_pos))

/-! ### PFB3. PPSFlowBridge：flow_alignment ⟹ 中性（接 Dx / chargeSeed） -/

/-- 结构桥：相位速度场 + 非空区域 + 归一化流 + 1+1 空间场对齐。
    `slot` 把整数格点送进相位槽，并要求落在受控区域内；
    `flow_alignment` 是假设（不是从相位函数推导出的定律）。 -/
structure PPSFlowBridge (ι : Type) [DecidableEq ι] where
  A : Finset ι
  hA : A.Nonempty
  v : PhaseVelocityField ι
  c : ℝ
  flow : NormalizedFlow A v c
  slot : ℤ → ι
  slot_mem : ∀ x : ℤ, slot x ∈ A
  state : FlowState
  flow_alignment : ∀ t x : ℤ, state.C t x = flow.field (slot x)

/-- ★ PFB3a：对齐后，电荷散度种子 = 归一化流在相邻格点上的差（MaxwellSpace.Dx）。 -/
theorem chargeSeed_eq_flow_diff (B : PPSFlowBridge ι) (t x : ℤ) :
    chargeSeed B.state t x =
      B.flow.field (B.slot (x + 1)) - B.flow.field (B.slot x) := by
  unfold chargeSeed Dx
  rw [B.flow_alignment t (x + 1), B.flow_alignment t x]

/-- ★ PFB3b：相邻格点中性 ⟺ 相邻相位速度相等。
    归一化因子 c/‖v‖ ≠ 0，故这个局部等价无需额外几何假设。 -/
theorem chargeSeed_zero_iff_local_sync (B : PPSFlowBridge ι) (t x : ℤ) :
    chargeSeed B.state t x = 0 ↔ B.v (B.slot x) = B.v (B.slot (x + 1)) := by
  rw [chargeSeed_eq_flow_diff B t x, B.flow.eq_normalize]
  change B.c * B.v (B.slot (x + 1)) / flowNorm B.A B.v -
      B.c * B.v (B.slot x) / flowNorm B.A B.v = 0 ↔
    B.v (B.slot x) = B.v (B.slot (x + 1))
  have hscale_ne : B.c / flowNorm B.A B.v ≠ 0 :=
    div_ne_zero (ne_of_gt B.flow.c_pos) B.flow.v_norm_ne
  constructor
  · intro h
    have h' : (B.c / flowNorm B.A B.v) *
        (B.v (B.slot (x + 1)) - B.v (B.slot x)) = 0 := by
      calc
        (B.c / flowNorm B.A B.v) * (B.v (B.slot (x + 1)) - B.v (B.slot x))
            = B.c * B.v (B.slot (x + 1)) / flowNorm B.A B.v -
              B.c * B.v (B.slot x) / flowNorm B.A B.v := by ring
        _ = 0 := h
    have hd : B.v (B.slot (x + 1)) - B.v (B.slot x) = 0 :=
      (mul_eq_zero.mp h').resolve_left hscale_ne
    linarith
  · intro h
    rw [← h]
    ring

/-- ★ PFB3c（H-QA ⇒ H-FLOW 中性）：Q_A(v) = 0 ⟹ 全格点中性。
    用 GCA2b 把 Q_A=0 读作 A 内常值，再由对齐传到 Dx。 -/
theorem globallyNeutral_of_energy_zero (B : PPSFlowBridge ι)
    (hE : fluctuationEnergy B.A B.v = 0) : GloballyNeutral B.state := by
  intro t x
  unfold NeutralAt
  rw [chargeSeed_zero_iff_local_sync B t x]
  have hconst : ∀ i ∈ B.A, B.v i = regionMean B.A B.v :=
    (fluctuationEnergy_eq_zero_iff B.A B.v).mp hE
  exact (hconst (B.slot x) (B.slot_mem x)).trans
    (hconst (B.slot (x + 1)) (B.slot_mem (x + 1))).symm

/-- ★ PFB3d：相位同步 ⟹ 中性（PFB1 的 ⟺ 判据接到 FlowStateSpace）。 -/
theorem globallyNeutral_of_phaseSynchronized (B : PPSFlowBridge ι)
    (hsync : PhaseSynchronized B.A B.v) : GloballyNeutral B.state := by
  exact globallyNeutral_of_energy_zero B
    ((phaseSynchronized_iff_energy_zero B.A B.v).mp hsync).2

/-- 抹平后的相位速度直接给出中性桥接态：复用 GCA2c。 -/
theorem globallyNeutral_of_flattenedPhase (B : PPSFlowBridge ι)
    (hvflat : B.v = flatten B.A B.v) : GloballyNeutral B.state := by
  apply globallyNeutral_of_energy_zero B
  rw [hvflat]
  exact flatten_kills_energy B.A B.hA B.v

/-! ### PFB4. 明确边界（写死为否定命题，机器可读） -/

/-- 本模块范围的机器可读摘要。 -/
def PPS_FLOW_BRIDGE_SCOPE : String :=
  "H-FLOW/H-QA最小结构桥: 相位速度场ι→ℝ; 相位同步⟺非空区域Q_A=0(GCA2b/GCA1); 归一化流C=c·v/‖v‖给出‖C‖=c与零均值方向能量/平方范数=1; flow_alignment假设下Q_A=0⇒GloballyNeutral(Dx/chargeSeed); 不证前几何基底真实存在, 不从真实相位函数推导SpaceField, c普适性/规范固定/电荷量子化均未证"

/-- 禁止的声称：前几何基底真实存在。 -/
def PregeometricSubstrateExistsClaim : Prop := False

/-- 禁止的声称：从真实相位函数推导出空间场。 -/
def PhaseDerivesSpaceFieldClaim : Prop := False

/-- 禁止的声称：归一化流本身证明 c 的普适性/规范固定。 -/
def NormalizedFlowGivesUniversalCClaim : Prop := False

theorem ppsFlowBridge_does_not_claim_substrate : ¬ PregeometricSubstrateExistsClaim := by
  intro h
  exact h

theorem ppsFlowBridge_does_not_claim_phase_derives_spaceField :
    ¬ PhaseDerivesSpaceFieldClaim := by
  intro h
  exact h

theorem ppsFlowBridge_does_not_claim_universal_c :
    ¬ NormalizedFlowGivesUniversalCClaim := by
  intro h
  exact h

end ProjectionPhysics.PPSFlowBridge
