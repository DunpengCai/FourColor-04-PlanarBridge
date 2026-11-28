import FourColorBridge.ColorTransfer

namespace FourColorBridge

universe u v x

/-- Relabeling vertices by a graph isomorphism preserves geometric embeddability. -/
theorem isPlaneEmbeddable_iff_of_iso {V : Type u} {W : Type v}
    {G : SimpleGraph V} {H : SimpleGraph W} (e : G ≃g H) :
    IsPlaneEmbeddable G ↔ IsPlaneEmbeddable H := by
  constructor
  · rintro ⟨D⟩
    exact ⟨D.comap e.symm.toHom e.symm.injective⟩
  · rintro ⟨D⟩
    exact ⟨D.comap e.toHom e.injective⟩

/-- Relabel a region model without moving its regions or selected contact points. -/
def RegionModel.relabel {V : Type u} {W : Type v} {X : Type x} [TopologicalSpace X]
    {G : SimpleGraph V} {H : SimpleGraph W} (R : RegionModel H X) (e : G ≃g H) :
    RegionModel G X where
  vertex := R.vertex ∘ e
  region := R.region ∘ e
  isOpen_region v := R.isOpen_region (e v)
  isPreconnected_region v := R.isPreconnected_region (e v)
  mem_region v := R.mem_region (e v)
  disjoint_region := by
    intro u v huv
    exact R.disjoint_region (e.injective.ne huv)
  contact := by
    intro u v huv
    obtain ⟨p, h₁, h₂, h₃⟩ := R.contact (e.toHom.map_adj huv)
    exact ⟨p, h₁, h₂, fun z hzu hzv => h₃ (e z) (e.injective.ne hzu) (e.injective.ne hzv)⟩

/-- Changing only the vertex labels produces exactly the same map relation. -/
theorem PlaneRegionModel.toMap_relabel {V : Type u} {W : Type v}
    {G : SimpleGraph V} {H : SimpleGraph W} (R : PlaneRegionModel H) (e : G ≃g H) :
    PlaneRegionModel.toMap (R.relabel e) = R.toMap := by
  funext p q
  apply propext
  constructor
  · rintro ⟨v, hp, hq⟩
    exact ⟨e v, hp, hq⟩
  · rintro ⟨w, hp, hq⟩
    obtain ⟨v, rfl⟩ := e.surjective w
    exact ⟨v, hp, hq⟩

end FourColorBridge
