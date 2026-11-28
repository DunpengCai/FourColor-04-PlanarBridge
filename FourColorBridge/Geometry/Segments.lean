import FourColorBridge.Geometry.Drawing
import Mathlib.Analysis.Convex.PathConnected
import Mathlib.Topology.Algebra.Module.Basic

namespace FourColorBridge

open Set
universe u

/-- Straight edges satisfying the vertex and intersection conditions supply a plane drawing. -/
def PlaneDrawing.ofSegments {V : Type u} {G : SimpleGraph V} (vertex : V ↪ (ℝ × ℝ))
    (vertex_on_segment : ∀ {u v w} (_ : G.Adj u v),
      vertex w ∈ range (Path.segment (vertex u) (vertex v)) → w = u ∨ w = v)
    (segment_intersection : ∀ {u v x y} (_ : G.Adj u v) (_ : G.Adj x y),
      ¬ ((u = x ∧ v = y) ∨ (u = y ∧ v = x)) →
        range (Path.segment (vertex u) (vertex v)) ∩ range (Path.segment (vertex x) (vertex y)) ⊆
          {vertex u, vertex v} ∩ {vertex x, vertex y}) : PlaneDrawing G where
  vertex := vertex
  arc _ := Path.segment _ _
  arc_injective h := Path.segment_injective_of_ne (vertex.injective.ne h.ne)
  reverse_arc _ := (Path.segment_symm _ _).symm
  vertex_on_arc := vertex_on_segment
  intersection := segment_intersection

end FourColorBridge
