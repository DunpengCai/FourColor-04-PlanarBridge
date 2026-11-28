import FourColorBridge.Geometry.Sites
import FourColorBridge.Regions.Voronoi
import Mathlib.Topology.MetricSpace.Pseudo.Pi
import Mathlib.Topology.Order.IntermediateValue

namespace FourColorBridge

universe u

private theorem plane_locallyConnected : LocallyConnectedSpace (ℝ × ℝ) := by
  let _ : LocallyConnectedSpace ℝ :=
    locallyConnectedSpace_of_connected_bases Metric.ball (fun _ r => 0 < r)
      (fun _ => Metric.nhds_basis_ball) (by
        intro x r _
        rw [Real.ball_eq_Ioo]
        exact isPreconnected_Ioo)
  infer_instance

/-- A finite graph drawing determines a region model in the real plane. -/
def PlaneDrawing.toPlaneRegionModel {V : Type u} [Finite V] {G : SimpleGraph V}
    (D : PlaneDrawing G) : PlaneRegionModel G := by
  letI := plane_locallyConnected
  exact D.toClosedSiteModel.toRegionModel

/-- An embeddable finite graph admits a real-plane region model. -/
theorem IsPlaneEmbeddable.nonempty_region_model {V : Type u} [Finite V] {G : SimpleGraph V}
    (h : IsPlaneEmbeddable G) : Nonempty (PlaneRegionModel G) :=
  h.map PlaneDrawing.toPlaneRegionModel

end FourColorBridge
