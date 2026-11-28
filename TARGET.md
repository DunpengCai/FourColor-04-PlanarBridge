# Target

Given a plane-region model R for a simple graph G on any vertex type V, and any natural number n, prove that FourColor.RealPlane.ColorableWith n R.toMap implies G.Colorable n. Here G.Colorable n is the existence of a proper Mathlib vertex coloring by Fin n. The local theorem assumes only the displayed region model and coloring. An explicit equivalence transports the result to a finite palette of cardinality n.

For the global implication, a drawing has an injective vertex placement in the real plane and an injective path for each graph edge. Path reversal represents the opposite orientation. A path can contain only its endpoints from the vertex set. Different unoriented paths can meet only at common endpoints. If V is finite, this data produces a closed-site model and an open region model. The latter gives an upstream SimpleMap. Prove that each graph edge gives a map adjacency and then prove MapNColorStatement n implies GraphNColorStatement n. The graph statement includes empty, disconnected and edgeless graphs.

The site-to-region construction has a separate interface for finite closed-site models in any locally connected metric space. The map conversion uses real-plane topology. At zero colors, both the graph and the induced map are colorable precisely when the vertex type is empty.

Prove compatibility under injective graph homomorphisms and graph isomorphisms and under equivalence of finite palettes, and supply explicit empty and K4 drawings. Keep these interfaces in Core or its separately built Examples. The Core may import the upstream real-plane map definitions. Its dependency boundary excludes FourColor.FourColorThm, Solution and the reducibility certificate collation.

FourColorApplication may import the pinned upstream map theorem and instantiate the implication at n = 4. It has the exact quantification over all finite vertex types, geometric embeddability and proper Fin 4-colorability.

A converse from region data to arc drawings, equality of the graph and region-contact graphs, compatibility with future Mathlib planarity interfaces, and color bounds on other spaces are outside the claimed result.
