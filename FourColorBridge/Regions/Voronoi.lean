import FourColorBridge.Geometry.SiteModel
import Mathlib.Topology.Connected.LocallyConnected
import Mathlib.Topology.MetricSpace.HausdorffDistance

/-!
# Strict distance cells on a locally connected metric space

Each site has a connected private core. A core is contained in the strict
distance cell of its own site, so its marked point determines a component.
The edge-contact hypothesis excludes all third components at the witness.
-/

namespace FourColorBridge

open Set
universe u v

namespace ClosedSiteModel

variable {V : Type u} {G : SimpleGraph V} {X : Type v} [MetricSpace X]
  (S : ClosedSiteModel G X)

private theorem site_nonempty (v : V) : (S.site v).Nonempty :=
  ⟨S.vertex v, S.core_subset_site v (S.vertex_mem_core v)⟩

private def cell (v : V) : Set X :=
  { p | ∀ w, w ≠ v → Metric.infDist p (S.site v) < Metric.infDist p (S.site w) }

private theorem cell_open [Finite V] (v : V) : IsOpen (S.cell v) := by
  classical
  have h : S.cell v = ⋂ w : {w // w ≠ v},
      {p | Metric.infDist p (S.site v) < Metric.infDist p (S.site w)} := by
    ext p
    simp [cell]
  rw [h]
  exact isOpen_iInter_of_finite fun w =>
    isOpen_lt (Metric.continuous_infDist_pt (S.site v))
      (Metric.continuous_infDist_pt (S.site w))

private theorem core_subset_cell (v : V) : S.core v ⊆ S.cell v := by
  intro p hp w hw
  rw [Metric.infDist_zero_of_mem (S.core_subset_site v hp)]
  have hnot : p ∉ S.site w := fun hmem => (Set.disjoint_left.mp
    (S.core_avoids_site (Ne.symm hw))) hp hmem
  exact ((S.site_closed w).notMem_iff_infDist_pos (S.site_nonempty w)).mp hnot

private def region (v : V) : Set X :=
  connectedComponentIn (S.cell v) (S.vertex v)

private theorem core_subset_region (v : V) : S.core v ⊆ S.region v :=
  (S.core_preconnected v).subset_connectedComponentIn (S.vertex_mem_core v)
    (S.core_subset_cell v)

private theorem closure_region_subset_le {v w : V} (h : w ≠ v) :
    closure (S.region v) ⊆
      {p | Metric.infDist p (S.site v) ≤ Metric.infDist p (S.site w)} := by
  apply closure_minimal _ (isClosed_le (Metric.continuous_infDist_pt (S.site v))
    (Metric.continuous_infDist_pt (S.site w)))
  intro p hp
  exact ((connectedComponentIn_subset _ _ hp) w h).le

/-- The connected components of the strict cells containing their vertices
form open regions with the required edge contacts. -/
def toRegionModel [Finite V] [LocallyConnectedSpace X] : RegionModel G X where
  vertex := S.vertex
  region := S.region
  isOpen_region v := (S.cell_open v).connectedComponentIn
  isPreconnected_region _ := isPreconnected_connectedComponentIn
  mem_region v := S.core_subset_region v (S.vertex_mem_core v)
  disjoint_region := by
    intro v w hvw
    apply Set.disjoint_left.mpr
    intro p hp hq
    have hv := connectedComponentIn_subset _ _ hp w hvw.symm
    have hw := connectedComponentIn_subset _ _ hq v hvw
    exact lt_asymm hv hw
  contact := by
    intro v w h
    obtain ⟨p, hv, hw, hp⟩ := S.edge_contact h
    refine ⟨p, closure_mono (S.core_subset_region v) hv,
      closure_mono (S.core_subset_region w) hw, ?_⟩
    intro z hzv hzw hmem
    have hle := S.closure_region_subset_le hzv.symm hmem
    have hv' := closure_minimal (S.core_subset_site v) (S.site_closed v) hv
    change Metric.infDist p (S.site z) ≤ Metric.infDist p (S.site v) at hle
    rw [Metric.infDist_zero_of_mem hv'] at hle
    exact not_lt_of_ge hle
      (((S.site_closed z).notMem_iff_infDist_pos (S.site_nonempty z)).mp (hp z hzv hzw))

end ClosedSiteModel

end FourColorBridge
