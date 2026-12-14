-- ProjectionPhysics — PPSNeutrinoFocus：半角锁定焦点的中微子样态接法与相位盲边界
--
-- 本模块形式化 H-NU/H-BLIND 的最小可证版本：
--   · HalfAngleFocus 只打包仓库已有谓词，不引入新粒子、新场或新质量机制；
--   · FlowState 的 neutrino-like 判据保证全局中性、非带电；
--   · 半角费米闭包直接给出费米型统计；
--   · HiddenNeutrino 的反向给出同质量、反取向的反态结构；
--   · 纯隐相位平移对现有通道读出相位盲，且不改变中性与质量因子。
--
-- 诚实边界：
--   不证明真实中微子来自零点焦点；不推出弱手征、PMNS 角或 CP 数值。
--   这里只是把已有定义接成可推理结构，并把未提供的额外输入登记为账本。

import Mathlib.Basic.Real.Basic
import Mathlib.Basic.Complex.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.FlowStateSpace
import ProjectionPhysics.Explorations.VibrationStatistics
import ProjectionPhysics.Explorations.NeutralHiddenOscillation
import ProjectionPhysics.Explorations.HiddenPhaseTransducerNoGo

namespace ProjectionPhysics.PPSNeutrinoFocus

open ProjectionPhysics
open ProjectionPhysics.FlowStateSpace
open ProjectionPhysics.VibrationStatistics
open ProjectionPhysics.NeutralHiddenOscillation
open ProjectionPhysics.EffectiveWeakCurrent
open ProjectionPhysics.HiddenPhaseTransducerNoGo

variable {n : ℕ} [NeZero n]

/-! ### 1. H-NU/H-BLIND 的最小结构假设 -/

/-- 半角锁定焦点：只打包已有对象与已有谓词。
    `halfAngleFermionic` 是半角螺旋闭包类型（VBS7 的 `halfAngleHelix_fermionic`）；
    `hidden` 是已有电中性隐纤维环流结构，其取向承担 ν/ν̄ 的结构符号。 -/
structure HalfAngleFocus (n : ℕ) [NeZero n] where
  flow : FlowState
  neutrinoLike : NeutrinoLikeState flow
  halfAngleFermionic : IsFermionicF flow.hiddenPhase
  hidden : HiddenNeutrino n

/-- H-NU/H-BLIND 的结构内容：存在这样的半角焦点。
    相位盲性不是额外本体输入，而是由现有通道读出的定义随后证明。 -/
def HNuHBlindHypothesis (n : ℕ) [NeZero n] : Prop :=
  Nonempty (HalfAngleFocus n)

theorem HNuHBlindHypothesis.of (F : HalfAngleFocus n) : HNuHBlindHypothesis n :=
  ⟨F⟩

/-- 半角焦点接回 neutrino-like 态类：这是态类判据，不是新粒子名词。 -/
theorem HalfAngleFocus.toNeutrinoLikeState (F : HalfAngleFocus n) :
    NeutrinoLikeState F.flow :=
  F.neutrinoLike

/-! ### 2. 由结构字段推出的中性、费米闭包与反态 -/

theorem halfAngleFocus_globallyNeutral (F : HalfAngleFocus n) :
    GloballyNeutral F.flow :=
  F.neutrinoLike.1

theorem halfAngleFocus_neutralAt (F : HalfAngleFocus n) (t x : ℤ) :
    NeutralAt F.flow t x :=
  F.neutrinoLike.1 t x

theorem halfAngleFocus_not_charged (F : HalfAngleFocus n) :
    ¬ ∃ t x : ℤ, ChargedAt F.flow t x 1 ∨ ChargedAt F.flow t x (-1) :=
  neutrinoLike_not_charged F.neutrinoLike

theorem halfAngleFocus_fermionic (F : HalfAngleFocus n) :
    IsFermionicF F.flow.hiddenPhase :=
  F.halfAngleFermionic

theorem halfAngleFocus_closure (F : HalfAngleFocus n) :
    ClosureFactor F.flow.hiddenPhase (-1) :=
  F.halfAngleFermionic

theorem halfAngleFocus_four_pi (F : HalfAngleFocus n) :
    ∀ θ : ℝ, F.flow.hiddenPhase (θ + 4 * Real.pi) = F.flow.hiddenPhase θ :=
  fermionic_four_pi F.flow.hiddenPhase F.halfAngleFermionic

theorem halfAngleFocus_hidden_neutral (F : HalfAngleFocus n) (i : Fin n) :
    divCycle F.hidden.hidden i = 0 :=
  hidden_neutral F.hidden i

/-- 反半角焦点：空间流反向 + 隐环流反向；只复用已有反向操作。 -/
def antiHalfAngleFocus (F : HalfAngleFocus n) : HalfAngleFocus n where
  flow := reverseFlow F.flow
  neutrinoLike := (neutrinoLikeState_reverse_iff F.flow).2 F.neutrinoLike
  halfAngleFermionic := by
    simpa [reverseFlow] using F.halfAngleFermionic
  hidden := antiHiddenNeutrino F.hidden

@[simp] theorem antiHalfAngleFocus_flow (F : HalfAngleFocus n) :
    (antiHalfAngleFocus F).flow = reverseFlow F.flow := rfl

@[simp] theorem antiHalfAngleFocus_hidden (F : HalfAngleFocus n) :
    (antiHalfAngleFocus F).hidden = antiHiddenNeutrino F.hidden := rfl

theorem antiHalfAngleFocus_flow_involutive (F : HalfAngleFocus n) :
    (antiHalfAngleFocus (antiHalfAngleFocus F)).flow = F.flow := by
  simp [antiHalfAngleFocus, reverseFlow_involutive]

theorem antiHalfAngleFocus_hidden_cycle_involutive (F : HalfAngleFocus n) :
    (antiHalfAngleFocus (antiHalfAngleFocus F)).hidden.hidden = F.hidden.hidden := by
  funext i
  simp [antiHalfAngleFocus, antiHiddenNeutrino, reverseCycle]

/-- 反态质量平方相同：直接复用 `anti_hidden_mass_sq`。 -/
theorem antiHalfAngleFocus_mass_sq (F : HalfAngleFocus n) :
    hiddenMassSq (antiHalfAngleFocus F).hidden.hidden = hiddenMassSq F.hidden.hidden := by
  simpa [antiHalfAngleFocus] using anti_hidden_mass_sq F.hidden

/-- 反态轻子号取向相反：直接复用 `anti_hidden_lepton_sign`。 -/
theorem antiHalfAngleFocus_lepton_sign (F : HalfAngleFocus n) :
    orientationSign (circulation (antiHalfAngleFocus F).hidden.hidden) =
      -orientationSign (circulation F.hidden.hidden) := by
  simpa [antiHalfAngleFocus] using anti_hidden_lepton_sign F.hidden

theorem antiHalfAngleFocus_massFactor (F : HalfAngleFocus n) :
    massFactor (antiHalfAngleFocus F).flow = massFactor F.flow := by
  simp [antiHalfAngleFocus]

/-! ### 3. 纯相位平移下的相位盲读出 -/

theorem halfAngleFocus_neutralAt_shift_iff (F : HalfAngleFocus n)
    (φ : ℝ) (t x : ℤ) :
    NeutralAt (shiftPhase F.flow φ) t x ↔ NeutralAt F.flow t x := by
  constructor <;> intro h <;> simpa [NeutralAt, chargeSeed, shiftPhase] using h

theorem halfAngleFocus_shift_neutral (F : HalfAngleFocus n) (φ : ℝ) :
    GloballyNeutral (shiftPhase F.flow φ) := by
  intro t x
  exact (halfAngleFocus_neutralAt_shift_iff F φ t x).2 (F.neutrinoLike.1 t x)

theorem halfAngleFocus_shift_fermionic (F : HalfAngleFocus n) (φ : ℝ) :
    IsFermionicF (shiftPhase F.flow φ).hiddenPhase :=
  shiftPhase_preserves_fermionic F.halfAngleFermionic φ

/-- 相位平移后仍是 neutrino-like：中性不变，闭包统计不变。 -/
theorem halfAngleFocus_shift_neutrinoLike (F : HalfAngleFocus n) (φ : ℝ) :
    NeutrinoLikeState (shiftPhase F.flow φ) :=
  ⟨halfAngleFocus_shift_neutral F φ, halfAngleFocus_shift_fermionic F φ⟩

/-- 电荷读出相位盲：复用 `chargeReadout`。 -/
theorem halfAngleFocus_charge_shift_blind (F : HalfAngleFocus n)
    (φ : ℝ) (t x : ℤ) :
    chargeSeed (shiftPhase F.flow φ) t x = chargeSeed F.flow t x := by
  simpa [chargeReadout] using (chargeReadout t x).blind F.flow φ

/-- 有效流读出相位盲：复用 `flowCurrentReadout`。 -/
theorem halfAngleFocus_flowCurrent_shift_blind (F : HalfAngleFocus n)
    (φ : ℝ) (t x : ℤ) :
    flowCurrent (shiftPhase F.flow φ) t x = flowCurrent F.flow t x := by
  simpa [flowCurrentReadout] using (flowCurrentReadout t x).blind F.flow φ

/-- 有效弱流密度（左态可变）相位盲：复用 `effectiveLDensityLeftReadout`。 -/
theorem halfAngleFocus_effectiveLDensity_left_shift_blind
    (F : HalfAngleFocus n) (φ g : ℝ) (b : FlowState) (t x : ℤ) :
    effectiveLDensity g (shiftPhase F.flow φ) b t x =
      effectiveLDensity g F.flow b t x := by
  simpa [effectiveLDensityLeftReadout] using
    (effectiveLDensityLeftReadout g b t x).blind F.flow φ

/-- 有效弱流密度（右态可变）相位盲：复用 `effectiveLDensityRightReadout`。 -/
theorem halfAngleFocus_effectiveLDensity_right_shift_blind
    (F : HalfAngleFocus n) (φ g : ℝ) (a : FlowState) (t x : ℤ) :
    effectiveLDensity g a (shiftPhase F.flow φ) t x =
      effectiveLDensity g a F.flow t x := by
  simpa [effectiveLDensityRightReadout] using
    (effectiveLDensityRightReadout g a t x).blind F.flow φ

/-- 质量响应因子相位盲：复用 `massFactorReadout`。 -/
theorem halfAngleFocus_massFactor_shift_blind (F : HalfAngleFocus n) (φ : ℝ) :
    massFactor (shiftPhase F.flow φ) = massFactor F.flow := by
  simpa [massFactorReadout] using massFactorReadout.blind F.flow φ

/-- 相位盲读出不能把纯隐相位平移做成换能器。 -/
theorem halfAngleFocus_phaseBlind_not_transducer {α : Type}
    (R : PhaseBlindReadout α) :
    ¬ ∃ F : HalfAngleFocus n, ∃ φ : ℝ,
      R.read (shiftPhase F.flow φ) ≠ R.read F.flow := by
  rintro ⟨F, φ, hneq⟩
  exact hneq (R.blind F.flow φ)

/-- 电荷与质量响应读出在半角焦点上都不能做相位换能器。 -/
theorem halfAngleFocus_charge_not_transducer (t x : ℤ) :
    ¬ ∃ F : HalfAngleFocus n, ∃ φ : ℝ,
      chargeSeed (shiftPhase F.flow φ) t x ≠ chargeSeed F.flow t x := by
  intro h
  rcases h with ⟨F, φ, hneq⟩
  exact hneq (halfAngleFocus_charge_shift_blind F φ t x)

theorem halfAngleFocus_massFactor_not_transducer :
    ¬ ∃ F : HalfAngleFocus n, ∃ φ : ℝ,
      massFactor (shiftPhase F.flow φ) ≠ massFactor F.flow := by
  intro h
  rcases h with ⟨F, φ, hneq⟩
  exact hneq (halfAngleFocus_massFactor_shift_blind F φ)

/-! ### 4. 边界账本：本模块明确不推出的内容 -/

/-- 没有新增“零点焦点 → 真实中微子”的映射输入。 -/
def RealNeutrinoFromZeroPointFocusProvided : Prop := False

/-- 没有新增弱手征输入。 -/
def WeakChiralityFromPPSFocusProvided : Prop := False

/-- 没有新增 PMNS 角输入。 -/
def PMNSFromPPSFocusProvided : Prop := False

/-- 没有新增 CP 数值输入。 -/
def CPNumberFromPPSFocusProvided : Prop := False

theorem real_neutrino_from_zero_point_focus_not_provided :
    ¬ RealNeutrinoFromZeroPointFocusProvided := by
  intro h
  exact h

theorem weak_chirality_from_pps_focus_not_provided :
    ¬ WeakChiralityFromPPSFocusProvided := by
  intro h
  exact h

theorem pmns_from_pps_focus_not_provided :
    ¬ PMNSFromPPSFocusProvided := by
  intro h
  exact h

theorem cp_number_from_pps_focus_not_provided :
    ¬ CPNumberFromPPSFocusProvided := by
  intro h
  exact h

end ProjectionPhysics.PPSNeutrinoFocus
