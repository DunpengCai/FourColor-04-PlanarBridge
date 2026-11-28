import FourColorBridge.ColorTransfer

namespace FourColorBridge

open FourColor.RealPlane (ColorableWith)
universe u v

/-- Explicit palette equivalences transport proper colorings bijectively. -/
def coloringPaletteEquiv {V : Type u} (G : SimpleGraph V) {α β : Type v} (e : α ≃ β) :
    G.Coloring α ≃ G.Coloring β :=
  G.recolorOfEquiv e

/-- A map coloring transfers to any finite palette of the same size. -/
theorem PlaneRegionModel.mapColorable_to_palette {V : Type u} {G : SimpleGraph V}
    (R : PlaneRegionModel G) (α : Type v) [Fintype α]
    (h : ColorableWith (Fintype.card α) R.toMap) : Nonempty (G.Coloring α) := by
  obtain ⟨c⟩ := R.colorableOfMapColorable h
  exact ⟨G.recolorOfEquiv (Fintype.equivFin α).symm c⟩

end FourColorBridge
