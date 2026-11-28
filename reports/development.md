# Development checks on Windows

Lean development used the installed v4.35.0-rc2 compiler, the pinned checked-out Mathlib base artifacts, and newly compiled project modules. The Core check freshly compiled FourColor.RealPlane from vendored source and used it without importing the final proof modules. The Application development check used the existing upstream compiled proof for elaboration and an axiom audit. It serves as feedback before the isolated Lake build.

The Core audit emitted 14 non-base module names and checked 19 declarations. The Application audit emitted 816 non-base module names, including 633 certificate modules, and checked the geometric theorem. Lean's separate printed and enforced sets had only the three permitted axioms in the development run.

The implementation addressed errors from elaborating bundled strict-implicit predicates in region relabeling and from locating the Mathlib recoloring operation in the graph namespace. The K4 case split initially normalized real casts into subtype equalities, preventing linear arithmetic. Generalizing the real coordinates before the case split retained the required arithmetic hypotheses. The case split is kernel checked.

Exact clean replay, hashes, and external command logs belong to the release report, generated after the source commit is chosen.
