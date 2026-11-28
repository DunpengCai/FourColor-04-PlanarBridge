import FourColorBridge.Geometry.PlaneRegions
import FourColorBridge.Regions.RealMap

namespace FourColorBridge

open FourColor.RealPlane (Map SimpleMap ColorableWith)
universe u

/-- Every simple map is colorable with at most `n` colors. -/
def MapNColorStatement (n : ℕ) : Prop :=
  ∀ m : Map, SimpleMap m → ColorableWith n m

/-- Every finite geometrically embeddable simple graph is colorable using `Fin n`. -/
def GraphNColorStatement (n : ℕ) : Prop :=
  ∀ {V : Type u} [Finite V] (G : SimpleGraph V), IsPlaneEmbeddable G → G.Colorable n

/-- A coloring of this particular induced map gives a graph coloring. No
finiteness assumption on the graph is needed once the region model is given. -/
theorem PlaneRegionModel.colorableOfMapColorable {V : Type u} {G : SimpleGraph V} {n : ℕ}
    (R : PlaneRegionModel G) (h : ColorableWith n R.toMap) : G.Colorable n := by
  classical
  obtain ⟨k, hk, reps, hcover⟩ := h
  have hmem (v : V) : FourColor.RealPlane.cover k (R.vertexPoint v) :=
    hk.coloring_consistent (R.vertexPoint v) (R.vertexPoint v) (R.map_covers_vertex v)
  choose color hcolor hrep using fun v => hcover (R.vertexPoint v) (hmem v)
  refine ⟨SimpleGraph.Coloring.mk (fun v => ⟨color v, hcolor v⟩) ?_⟩
  intro v w hEdge hEq
  have hIndex : color v = color w := congrArg Fin.val hEq
  have hkw : k (reps (color v)) (R.vertexPoint w) := hIndex.symm ▸ hrep w
  exact hk.coloring_adjacent (R.adjacent_of_adj hEdge)
    (hk.map_trans (hk.map_sym (hrep v)) (R.vertexPoint w) hkw)

/-- The global transfer follows by constructing and then coloring a specific map. -/
theorem graphNColorStatement_of_mapNColorStatement {n : ℕ} (h : MapNColorStatement n) :
    GraphNColorStatement.{u} n := by
  intro V _ G hG
  obtain ⟨R⟩ := hG.nonempty_region_model
  exact R.colorableOfMapColorable (h R.toMap R.simpleMap)

/-- A graph is zero-colorable exactly when its vertex type is empty. -/
theorem colorable_zero_iff_isEmpty {V : Type u} (G : SimpleGraph V) :
    G.Colorable 0 ↔ IsEmpty V := by
  constructor
  · rintro ⟨c⟩
    exact ⟨fun v => Fin.elim0 (c v)⟩
  · intro h
    letI : IsEmpty V := h
    exact ⟨SimpleGraph.Coloring.ofIsEmpty⟩

/-- The local map hypothesis at zero colors holds precisely on an empty vertex type. -/
theorem PlaneRegionModel.mapColorable_zero_iff_isEmpty {V : Type u} {G : SimpleGraph V}
    (R : PlaneRegionModel G) : ColorableWith 0 R.toMap ↔ IsEmpty V := by
  constructor
  · intro h
    exact (colorable_zero_iff_isEmpty G).mp (R.colorableOfMapColorable h)
  · intro h
    letI : IsEmpty V := h
    refine ⟨R.toMap, ⟨R.simpleMap.toPlainMap, ?_, ?_, ?_⟩, ?_⟩
    · exact fun _ hp => hp
    · exact fun _ _ hp => hp
    · exact fun hAdj => hAdj.1
    · refine ⟨fun _ => ⟨0, 0⟩, ?_⟩
      rintro _ ⟨v, _, _⟩
      exact isEmptyElim v

end FourColorBridge
