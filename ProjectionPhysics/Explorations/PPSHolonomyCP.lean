-- ProjectionPhysics — PPSHolonomyCP：PPS 继承相位与 plaquette 曲率
--
-- 本模块只做离散几何清理：
--   1. PPS 继承相位 = 源端相位 + 模式端相位；
--   2. 继承相位 ⇔ 所有四边 plaquette phase 为零；
--   3. 因此 CP 若由 plaquette defect 承载，就不能来自纯继承相位。
--
-- 不声称非平凡 holonomy 已构造；不推出 δ_CP 数值。

import Mathlib.Basic.Real.Basic
import Mathlib.Tactic

import ProjectionPhysics.Explorations.PPSCore
import ProjectionPhysics.Explorations.HolonomyPlaquette

namespace ProjectionPhysics.PPSHolonomyCP

open ProjectionPhysics
open ProjectionPhysics.PPSCore
open ProjectionPhysics.HolonomyPlaquette

/-- PPS 继承相位：源端 + 模式端。 -/
def ppsInheritedPhase (r s : Fin 3 → ℝ) : AnglePhase :=
  fun a i => r a + s i

/-- PPS 继承相位按定义可分解。 -/
theorem ppsInheritedPhase_additiveFactorizable (r s : Fin 3 → ℝ) :
    AdditiveFactorizablePhase (ppsInheritedPhase r s) := by
  exact ⟨r, s, by intro a i; rfl⟩

/-- PPS 继承相位的任意 plaquette 为零。 -/
theorem ppsInheritedPhase_plaquette_zero (r s : Fin 3 → ℝ)
    (a b i j : Fin 3) :
    plaquettePhase (ppsInheritedPhase r s) a b i j = 0 := by
  exact plaquettePhase_eq_zero_of_additiveFactorizable
    (ppsInheritedPhase r s) (ppsInheritedPhase_additiveFactorizable r s) a b i j

/-- 离散无曲率 ⇔ 相位可分解。 -/
theorem additiveFactorizable_iff_plaquette_zero_all (θ : AnglePhase) :
    AdditiveFactorizablePhase θ ↔
      ∀ a b i j : Fin 3, plaquettePhase θ a b i j = 0 := by
  constructor
  · intro h a b i j
    exact plaquettePhase_eq_zero_of_additiveFactorizable θ h a b i j
  · intro h
    refine ⟨fun a => θ a 0, fun i => θ 0 i - θ 0 0, ?_⟩
    intro a i
    have hline := h a 0 i 0
    unfold plaquettePhase at hline
    linarith

/-- 任何 plaquette 非零 ⇒ 相位不是 PPS 继承型。 -/
theorem plaquette_ne_zero_not_ppsInherited (θ : AnglePhase)
    (a b i j : Fin 3) (hκ : plaquettePhase θ a b i j ≠ 0) :
    ¬ AdditiveFactorizablePhase θ := by
  exact not_additiveFactorizable_of_plaquettePhase_ne_zero θ a b i j hκ

/-- 纯 PPS 继承相位不可能承载 plaquette CP。 -/
theorem ppsInheritedPhase_no_plaquette_cp (r s : Fin 3 → ℝ) :
    ∀ a b i j : Fin 3, plaquettePhase (ppsInheritedPhase r s) a b i j = 0 := by
  intro a b i j
  exact ppsInheritedPhase_plaquette_zero r s a b i j

/-- 边界：本模块不构造真实 defect，不推出 CP 数值。 -/
def PPSInheritedPhaseDerivesCPValue : Prop := False

theorem pps_inherited_phase_not_derive_cp_value :
    ¬ PPSInheritedPhaseDerivesCPValue := by
  intro h
  exact h

end ProjectionPhysics.PPSHolonomyCP
