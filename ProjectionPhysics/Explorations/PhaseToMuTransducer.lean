-- ProjectionPhysics — PhaseToMuTransducer：θ→μ 换能的判死测试
--
-- 当前所有相位盲通道 q/J/gJJ/massFactor(shiftPhase) 都不能看见纯相位平移。
-- 本模块把 H1 测试写成可编译接口：
--   1. R_ci = 1/(1−μ)−1；
--   2. μ<1 时 R_ci 与 μ 一一对应；
--   3. 若驱动只做 shiftPhase，则 μ 与 R_ci 都不变，测试失败；
--   4. 若测得 R_ci 改变，则 μ 必改变；这就是 θ→μ 的必要读出。
--
-- 边界：本模块不证明真实系统存在 θ→μ，也不给实验数值。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.FlowStateSpace
import ProjectionPhysics.Explorations.HiddenPhaseTransducerNoGo

namespace ProjectionPhysics.PhaseToMuTransducer

open ProjectionPhysics
open ProjectionPhysics.FlowStateSpace
open ProjectionPhysics.HiddenPhaseTransducerNoGo

/-- 回旋频率相对频移，作为 μ 的读出。 -/
noncomputable def rci (μ : ℝ) : ℝ :=
  1 / (1 - μ) - 1

/-- μ<1 时，R_ci 等式反推 μ 等式。 -/
theorem rci_eq_iff_mu_eq_of_lt_one {μ ν : ℝ} (hμ : μ < 1) (hν : ν < 1) :
    rci μ = rci ν ↔ μ = ν := by
  constructor
  · intro h
    unfold rci at h
    have h1 : 1 - μ ≠ 0 := by linarith
    have h2 : 1 - ν ≠ 0 := by linarith
    field_simp [h1, h2] at h
    linarith
  · intro h
    subst h
    rfl

/-- μ 不同 ⇒ R_ci 不同。 -/
theorem rci_ne_of_mu_ne {μ ν : ℝ} (hμ : μ < 1) (hν : ν < 1)
    (hne : μ ≠ ν) : rci μ ≠ rci ν := by
  intro hr
  exact hne ((rci_eq_iff_mu_eq_of_lt_one hμ hν).1 hr)

/-- 纯相位平移不改变 μ。 -/
@[simp] theorem shiftPhase_mu (s : FlowState) (φ : ℝ) :
    (shiftPhase s φ).mu = s.mu := rfl

/-- 纯相位平移不改变 R_ci。 -/
theorem shiftPhase_rci_eq (s : FlowState) (φ : ℝ) :
    rci (shiftPhase s φ).mu = rci s.mu := by
  simp [rci]

/-- Bench 测试：开/关两态，各自 μ<1。 -/
structure RciBenchPair where
  off : FlowState
  on : FlowState
  off_lt_one : off.mu < 1
  on_lt_one : on.mu < 1

/-- Bench 通过：R_ci(on) 与 R_ci(off) 不同。 -/
def RciBenchPair.pass (P : RciBenchPair) : Prop :=
  rci P.on.mu ≠ rci P.off.mu

/-- μ 改变 ⇔ bench 通过。 -/
theorem bench_pass_iff_mu_change (P : RciBenchPair) :
    P.pass ↔ P.on.mu ≠ P.off.mu := by
  constructor
  · intro hp hmu
    exact hp (by rw [hmu])
  · intro hmu
    exact rci_ne_of_mu_ne P.on_lt_one P.off_lt_one hmu

/-- 纯相位平移作为“驱动”时，bench 必失败。 -/
theorem pure_phase_shift_bench_fails (s : FlowState) (φ : ℝ)
    (hμ : s.mu < 1) :
    ¬ ({ off := s, on := shiftPhase s φ,
          off_lt_one := hμ, on_lt_one := by simpa using hμ } : RciBenchPair).pass := by
  intro hp
  exact hp (by simp [rci])

/-- 若 bench 通过，则驱动不是纯 shiftPhase。 -/
theorem bench_pass_not_pure_shift (P : RciBenchPair)
    (hp : P.pass) (hφ : ∃ φ : ℝ, P.on = shiftPhase P.off φ) : False := by
  rcases hφ with ⟨φ, hφ⟩
  have hr : rci P.on.mu = rci P.off.mu := by
    rw [hφ]
    simp [rci]
  exact hp hr

/-- θ→μ 换能接口：驱动改变 μ 才算有候选通道。 -/
structure ThetaToMuTransducer where
  drive : FlowState → FlowState
  off : FlowState
  on : FlowState
  driven : on = drive off
  off_lt_one : off.mu < 1
  on_lt_one : on.mu < 1
  mu_changes : on.mu ≠ off.mu

/-- 任何 θ→μ transducer 都必须通过 R_ci bench。 -/
theorem thetaToMu_passes_rci_bench (T : ThetaToMuTransducer) :
    ({ off := T.off, on := T.on,
        off_lt_one := T.off_lt_one, on_lt_one := T.on_lt_one } : RciBenchPair).pass := by
  exact (bench_pass_iff_mu_change _).2 T.mu_changes

/-- 边界：本模块不证明真实 transducer 存在。 -/
def ThetaToMuTransducerExists : Prop := False

theorem no_thetaToMu_transducer_existence_in_this_module :
    ¬ ThetaToMuTransducerExists := by
  intro h
  exact h

end ProjectionPhysics.PhaseToMuTransducer
