import FourColorBridge.Regions.Model

namespace FourColorBridge

open Set
universe u v

/-- Closed sites with connected private cores and witnessed edge contacts. -/
structure ClosedSiteModel {V : Type u} (G : SimpleGraph V) (X : Type v) [TopologicalSpace X] where
  vertex : V → X
  site : V → Set (X)
  core : V → Set (X)
  site_closed : ∀ v, IsClosed (site v)
  core_preconnected : ∀ v, IsPreconnected (core v)
  vertex_mem_core : ∀ v, vertex v ∈ core v
  core_subset_site : ∀ v, core v ⊆ site v
  core_avoids_site : ∀ {v w}, v ≠ w → Disjoint (core v) (site w)
  edge_contact : ∀ {v w}, G.Adj v w →
    ∃ p, p ∈ closure (core v) ∧ p ∈ closure (core w) ∧
      ∀ z, z ≠ v → z ≠ w → p ∉ site z

end FourColorBridge
