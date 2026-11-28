# Clean acceptance and packaging

The source, the immutable clean export and generated release evidence have distinct paths. Create a Git commit S of the authored source. Run the following in PowerShell 7, with S an exact 40-character commit and Release a fresh directory outside the project.

~~~powershell
.\scripts\package.ps1 -Mode Export -SourceCommit $S -ReleaseDirectory $Release
& "$Release/source/scripts/verify.ps1" -Scope All -SourceCommit $S -LogDirectory "$Release/logs/lean"
& "$Release/source/scripts/build-paper.ps1" -OutputDirectory "$Release/logs/paper"
~~~

The verification explicitly builds Core and Examples and interrogates their imported Lean environment before building the separate Application. The latter pulls in the 633 certificates through the vendored Solution. The accepted axiom output consists of both a #print axioms diagnostic and a fail-closed Lean metaprogram whitelist, cross-checked by the PowerShell decoder. The dependency reports record transitive module membership and direct source import edges, and include exact elaborated signatures.

Builds use the official pinned Mathlib cache path by default. Selecting -SkipMathlibCache presumes the exact compatible base package artifacts are already present. For a clean run, keep the project and vendored proof artifact directories empty before starting. Record the origin of reused base dependencies. Endpoint replay uses the installed LeanChecker source for CLI compatibility and trusts previously built imported environments. The replay complements the genuine source build.

Open each image in logs/paper/rendered and check page coverage, formula and citation rendering, figure legibility, table fit and overflow. Save a JSON review outside logs with status "pass", pdfSha256 for the exact main.pdf, pageCount, and substantive notes about the inspection. Assemble using the original workspace copy of the script.

~~~powershell
.\scripts\package.ps1 -Mode Assemble -SourceCommit $S -ReleaseDirectory $Release -PdfReview $Review
~~~

If any command fails, preserve its logs. Correct the actual problem in the source, choose a new commit for changed sources, and run acceptance in a fresh directory. Source ZIP content comes from git archive. The generated PDF, evidence report, logs ZIP and SHA-256 attachment list are bound to the verified commit by the package script.
