import FourColorBridge.Core
import FourColorBridge.Geometry.Segments
import Mathlib.Tactic.FinCases
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum

namespace FourColorBridge
namespace Examples

open Set
open scoped unitInterval

/-- On an empty vertex type there are no arcs or intersection conditions to supply. -/
def emptyDrawing {V : Type*} [IsEmpty V] (G : SimpleGraph V) : PlaneDrawing G where
  vertex := ⟨isEmptyElim, fun {v} => isEmptyElim v⟩
  arc := fun {v} => isEmptyElim v
  arc_injective := fun {v} => isEmptyElim v
  reverse_arc := fun {v} => isEmptyElim v
  vertex_on_arc := fun {v} => isEmptyElim v
  intersection := fun {v} => isEmptyElim v

/-- Affine coordinates of the straight path. The project uses Mathlib's path construction. -/
private theorem segment_coords (a b : ℝ × ℝ) (t : I) :
    Path.segment a b t =
      ((1 - (t : ℝ)) * a.1 + (t : ℝ) * b.1,
       (1 - (t : ℝ)) * a.2 + (t : ℝ) * b.2) := by
  ext <;> simp [Path.segment_apply, AffineMap.lineMap_apply_module, smul_eq_mul]

/- Three outer triangle vertices and one interior vertex. -/
private def k4point (i : Fin 4) : ℝ × ℝ :=
  if i = 0 then (0, 0) else if i = 1 then (3, 0) else if i = 2 then (0, 3) else (1, 1)

private def k4vertices : Fin 4 ↪ (ℝ × ℝ) where
  toFun := k4point
  inj' := by
    intro i j h
    fin_cases i <;> fin_cases j <;> norm_num [k4point, Prod.mk.injEq] at h <;> rfl

private theorem k4vertices_apply (i : Fin 4) : k4vertices i = k4point i := rfl

private theorem k4vertexOn {i j k : Fin 4} (hij : (⊤ : SimpleGraph (Fin 4)).Adj i j) :
    k4vertices k ∈ range (Path.segment (k4vertices i) (k4vertices j)) → k = i ∨ k = j := by
  rintro ⟨t, ht⟩
  rw [segment_coords] at ht
  have hx := congrArg Prod.fst ht
  have hy := congrArg Prod.snd ht
  have ht0 := t.property.1
  have ht1 := t.property.2
  have hdiff := hij.ne
  clear ht hij
  generalize (t : ℝ) = tx at hx hy ht0 ht1
  fin_cases i <;> fin_cases j <;> fin_cases k <;>
    norm_num [k4vertices_apply, k4point] at hdiff <;>
    norm_num [k4vertices_apply, k4point] at hx <;>
    norm_num [k4vertices_apply, k4point] at hy <;>
    norm_num
  all_goals linarith only [hx, hy, ht0, ht1]

set_option maxHeartbeats 2500000 in
private theorem k4intersections {i j k l : Fin 4}
    (hij : (⊤ : SimpleGraph (Fin 4)).Adj i j) (hkl : (⊤ : SimpleGraph (Fin 4)).Adj k l)
    (hDistinct : ¬ ((i = k ∧ j = l) ∨ (i = l ∧ j = k))) :
    range (Path.segment (k4vertices i) (k4vertices j)) ∩
        range (Path.segment (k4vertices k) (k4vertices l)) ⊆
      {k4vertices i, k4vertices j} ∩ {k4vertices k, k4vertices l} := by
  rintro p ⟨⟨t, ht⟩, ⟨s, hs⟩⟩
  rw [segment_coords] at ht hs
  have hx := congrArg Prod.fst (ht.trans hs.symm)
  have hy := congrArg Prod.snd (ht.trans hs.symm)
  have ht0 := t.property.1
  have ht1 := t.property.2
  have hs0 := s.property.1
  have hs1 := s.property.2
  have hdiff₁ := hij.ne
  have hdiff₂ := hkl.ne
  subst p
  clear hij hkl hs
  generalize (t : ℝ) = tx at hx hy ht0 ht1 ⊢
  generalize (s : ℝ) = sx at hx hy hs0 hs1
  fin_cases i <;> fin_cases j <;> fin_cases k <;> fin_cases l <;>
    norm_num at hdiff₁ <;> norm_num at hdiff₂ <;> norm_num at hDistinct <;>
    norm_num [k4vertices_apply, k4point] at hx <;> norm_num [k4vertices_apply, k4point] at hy <;>
    norm_num [k4vertices_apply, k4point, mem_inter_iff, mem_insert_iff, mem_singleton_iff, Prod.mk.injEq]
  all_goals
    first
    | exfalso
      linarith only [hx, hy, ht0, ht1, hs0, hs1]
    | constructor <;>
        first
        | solve | left; (constructor <;> linarith only [hx, hy, ht0, ht1, hs0, hs1])
        | solve | right; (constructor <;> linarith only [hx, hy, ht0, ht1, hs0, hs1])
        | solve | left; linarith only [hx, hy, ht0, ht1, hs0, hs1]
        | solve | right; linarith only [hx, hy, ht0, ht1, hs0, hs1]
        | linarith only [hx, hy, ht0, ht1, hs0, hs1]

/-- A straight-line embedding of the complete graph on four vertices. -/
def k4Drawing : PlaneDrawing (⊤ : SimpleGraph (Fin 4)) :=
  PlaneDrawing.ofSegments k4vertices k4vertexOn k4intersections

/-- The geometric definition admits K4, which has three edges at each vertex. -/
theorem k4_embeddable : IsPlaneEmbeddable (⊤ : SimpleGraph (Fin 4)) := ⟨k4Drawing⟩

end Examples
end FourColorBridge
