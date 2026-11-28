import Mathlib.Combinatorics.SimpleGraph.Coloring.Vertex
import Mathlib.Topology.Connected.Basic
import Mathlib.Topology.Instances.Real.Lemmas

namespace FourColorBridge

open Set
universe u v

/-- A family of open regions in a topological space representing the vertices of a graph.
An edge needs a contact in the closures of its two regions outside every other closure. -/
structure RegionModel {V : Type u} (G : SimpleGraph V) (X : Type v) [TopologicalSpace X] where
  vertex : V → X
  region : V → Set (X)
  isOpen_region : ∀ v, IsOpen (region v)
  isPreconnected_region : ∀ v, IsPreconnected (region v)
  mem_region : ∀ v, vertex v ∈ region v
  disjoint_region : ∀ ⦃u v⦄, u ≠ v → Disjoint (region u) (region v)
  contact : ∀ ⦃u v⦄, G.Adj u v →
    ∃ p, p ∈ closure (region u) ∧ p ∈ closure (region v) ∧
      ∀ w, w ≠ u → w ≠ v → p ∉ closure (region w)

/-- Region models in the real plane can be converted to the map proof's regions. -/
abbrev PlaneRegionModel {V : Type u} (G : SimpleGraph V) : Type u :=
  RegionModel G (ℝ × ℝ)

end FourColorBridge
