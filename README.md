# FourColorBridge

A Lean 4 library transferring a coloring of a particular simple map of the real plane to a vertex coloring of the graph represented by that map's regions. The local theorem works for every palette size, including zero. A separate module applies the transfer to the existing four-color theorem for real-plane maps.

| Module | Main API |
| --- | --- |
| Geometry/Drawing | PlaneDrawing, IsPlaneEmbeddable, PlaneDrawing.comap, connected-component restriction |
| Geometry/SiteModel and Geometry/Sites | ClosedSiteModel, PlaneDrawing.toClosedSiteModel |
| Regions/Voronoi | ClosedSiteModel.toRegionModel in a locally connected metric space |
| Geometry/PlaneRegions | PlaneDrawing.toPlaneRegionModel, IsPlaneEmbeddable.nonempty_region_model |
| Regions/RealMap | PlaneRegionModel.toMap, simpleMap, adjacent_of_adj |
| ColorTransfer | PlaneRegionModel.colorableOfMapColorable, graphNColorStatement_of_mapNColorStatement, zero-color characterizations |
| PaletteEquiv | coloringPaletteEquiv, PlaneRegionModel.mapColorable_to_palette |
| Naturality | isPlaneEmbeddable_iff_of_iso, RegionModel.relabel, PlaneRegionModel.toMap_relabel |
| Geometry/Segments and Examples | PlaneDrawing.ofSegments, the empty drawing, K4 with straight edges |
| FourColorApplication | fourColorGeometric using the pinned Solution |

The graph-to-map reduction preserves graph edges as map adjacencies. Additional map adjacencies are allowed. The drawing definition includes vertex placement, arcs and nonintersection conditions. The finite graph theorem includes isolated vertices and disconnected graphs.

## Reproduce with PowerShell

Use PowerShell 7, elan and Git. Run one of the following from this directory.

~~~powershell
.\scripts\verify.ps1 -Scope Core
.\scripts\verify.ps1 -Scope All
~~~

The core command builds the independent library and examples. The full command also builds the inherited 633-certificate proof chain needed by the application and audits the final geometric theorem. Pass a fresh -LogDirectory to retain all commands, Lean-emitted types, import graphs and axiom checks. Lake fetches the exact base revisions from lake-manifest.json. The verification script admits official Mathlib caches and serializes heavy Windows builds with the project-wide mutex.

Run .\scripts\build-paper.ps1 with Graphviz, latexmk, XeLaTeX, Biber and pdftoppm available. Optional executable parameters support native user-level installations. The script produces a PDF and rendered pages, ready for visual inspection.

See [target](TARGET.md), [source origins](SOURCE_ORIGIN.md), [contributions](CONTRIBUTIONS.md), [current status](STATUS.md), [release workflow](reports/reproduction.md) and [中文说明](README.zh-CN.md).
