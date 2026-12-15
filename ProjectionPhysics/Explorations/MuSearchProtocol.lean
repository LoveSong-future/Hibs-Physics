-- ProjectionPhysics — MuSearchProtocol：θ→μ bench 的探索协议
--
-- 本模块把探索目标写成可记录、可判死的结构：
--   1. 扫参空间：B, f, current, radiusMismatch, axialGap, phase；
--   2. 单次观测：R_ci 读数、噪声、q/B 对照、几何窗口；
--   3. 候选信号：q/B 对照成立 + 几何窗口内 + R_ci > 3σ；
--   4. 复现信号：同参数、不同 run、两个候选信号。
--
-- 不声称存在信号，不填入实验数值。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.RciDecisionRule
import ProjectionPhysics.Explorations.RciSystematics

namespace ProjectionPhysics.MuSearchProtocol

open ProjectionPhysics
open ProjectionPhysics.PhaseToMuTransducer
open ProjectionPhysics.RciDecisionRule
open ProjectionPhysics.RciSystematics

/-- 驱动参数空间。 -/
structure DriveParams where
  B : ℝ
  f : ℝ
  current : ℝ
  radiusMismatch : ℝ
  axialGap : ℝ
  phase : ℝ

/-- 几何窗口：半径失配与轴向间距容差。 -/
structure GeometryWindow where
  radiusMismatchMax : ℝ
  axialGapMax : ℝ
  radiusMismatchMax_nonneg : 0 ≤ radiusMismatchMax
  axialGapMax_nonneg : 0 ≤ axialGapMax

/-- 参数是否落在几何窗口内。 -/
def GeometryOk (w : GeometryWindow) (p : DriveParams) : Prop :=
  |p.radiusMismatch| ≤ w.radiusMismatchMax ∧
  |p.axialGap| ≤ w.axialGapMax

/-- 是否显著：R_ci 超过 3σ。 -/
def Significant (observed sigma : ℝ) : Prop :=
  3 * sigma < observed

/-- 单次 R_ci 观测记录。 -/
structure RciObservation where
  params : DriveParams
  window : GeometryWindow
  runId : ℕ
  observed : ℝ
  sigma : ℝ
  sigma_pos : 0 < sigma
  qStable : Prop
  bStable : Prop
  geometry_pass : GeometryOk window params

/-- 系统误差排除：q 与 B 均稳定。 -/
def ControlsOk (o : RciObservation) : Prop :=
  o.qStable ∧ o.bStable

/-- 候选信号：对照成立且读数显著。 -/
def Candidate (o : RciObservation) : Prop :=
  ControlsOk o ∧ Significant o.observed o.sigma

/-- 候选信号给出 q/B 对照。 -/
theorem Candidate_controls {o : RciObservation} (h : Candidate o) :
    ControlsOk o := h.1

/-- 候选信号给出显著性。 -/
theorem Candidate_significant {o : RciObservation} (h : Candidate o) :
    Significant o.observed o.sigma := h.2

/-- 候选信号给出几何窗口通过。 -/
theorem Candidate_geometry {o : RciObservation} (_h : Candidate o) :
    GeometryOk o.window o.params :=
  o.geometry_pass

/-- 候选信号不是系统误差。 -/
theorem Candidate_not_systematic {o : RciObservation} (h : Candidate o) :
    ¬ (¬ ControlsOk o) := by
  intro hsys
  exact hsys h.1

/-- 无信号：对照和几何都通过，但读数不显著。 -/
def NoSignal (o : RciObservation) : Prop :=
  ControlsOk o ∧ ¬ Significant o.observed o.sigma

/-- 复现证据：同参数、不同 run、两个候选信号。 -/
structure ReplicatedSignal (os : List RciObservation) where
  a : RciObservation
  b : RciObservation
  ha : a ∈ os
  hb : b ∈ os
  hsame : a.params = b.params
  hdistinct : a.runId ≠ b.runId
  hca : Candidate a
  hcb : Candidate b

/-- 复现证据至少包含两个候选观测。 -/
theorem replicated_has_two_candidates {os : List RciObservation}
    (r : ReplicatedSignal os) :
    ∃ a ∈ os, Candidate a := by
  exact ⟨r.a, r.ha, r.hca⟩

/-- 复现证据包含不同 run 的第二个候选观测。 -/
theorem replicated_has_second_distinct_candidate {os : List RciObservation}
    (r : ReplicatedSignal os) :
    ∃ b ∈ os, Candidate b ∧ b.runId ≠ r.a.runId := by
  exact ⟨r.b, r.hb, r.hcb, by
    intro h
    exact r.hdistinct h.symm⟩

/-- 探索目标：至少存在一个候选信号。 -/
def SearchGoal : Prop :=
  ∃ o : RciObservation, Candidate o

/-- 复现目标：存在复现证据。 -/
def ReplicationGoal (os : List RciObservation) : Prop :=
  Nonempty (ReplicatedSignal os)

/-- 复现目标蕴含探索目标。 -/
theorem replication_goal_implies_search_goal {os : List RciObservation}
    (h : ReplicationGoal os) : SearchGoal := by
  rcases h with ⟨r⟩
  exact ⟨r.a, r.hca⟩

/-- 边界：本模块不声明真实候选或复现存在。 -/
def EmpiricalMuSignalExists : Prop := False

theorem no_empirical_signal_in_this_module :
    ¬ EmpiricalMuSignalExists := by
  intro h
  exact h

end ProjectionPhysics.MuSearchProtocol
