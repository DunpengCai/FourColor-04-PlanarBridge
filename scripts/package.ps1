[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('Export', 'Assemble')]
    [string] $Mode,
    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9a-fA-F]{40}$')]
    [string] $SourceCommit,
    [Parameter(Mandatory)]
    [string] $ReleaseDirectory,
    [string] $PdfReview
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = Split-Path -Parent $PSScriptRoot
$git = (Get-Command git.exe -CommandType Application | Select-Object -First 1).Source
$release = (New-Item -ItemType Directory -Path $ReleaseDirectory -Force).FullName
$prefix = 'FourColor-04-PlanarBridge'
$source = Join-Path $release 'source'
$logs = Join-Path $release 'logs'
$archive = Join-Path $release "$prefix-source.zip"
$packageLog = Join-Path $release 'package-commands.jsonl'

function Invoke-GitChecked {
    param([string[]] $Arguments, [string] $WorkingDirectory = $root)
    $started = Get-Date
    $output = @(& $git -C $WorkingDirectory @Arguments 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    [ordered]@{
        command = $git
        arguments = @('-C', $WorkingDirectory) + $Arguments
        cwd = (Get-Location).Path
        started = $started.ToString('o')
        finished = (Get-Date).ToString('o')
        exitCode = $code
        output = $output
    } | ConvertTo-Json -Compress | Add-Content -LiteralPath $packageLog -Encoding utf8
    if ($code -ne 0) { throw "Git exited $code. See $packageLog" }
    $output
}

if ($Mode -eq 'Export') {
    if ((Test-Path -LiteralPath $source) -or (Test-Path -LiteralPath $archive)) {
        throw 'Use a fresh release directory for the clean export.'
    }
    $commit = @(Invoke-GitChecked @('rev-parse', '--verify', "$SourceCommit^{commit}"))
    if ($commit.Count -ne 1 -or $commit[0] -ne $SourceCommit) {
        throw "Git did not resolve the exact requested source commit $SourceCommit."
    }
    $null = Invoke-GitChecked @('archive', '--format=zip', "--output=$archive", $SourceCommit)
    Expand-Archive -LiteralPath $archive -DestinationPath $source
    $null = New-Item -ItemType Directory -Path $logs
    $SourceCommit.ToLowerInvariant() | Set-Content -LiteralPath (Join-Path $release 'source-commit.txt') -Encoding utf8
    Write-Output "CLEAN_EXPORTED $SourceCommit $source"
    return
}

$boundCommit = (Get-Content -LiteralPath (Join-Path $release 'source-commit.txt') -Raw).Trim()
if ($boundCommit -ne $SourceCommit) { throw 'The release directory belongs to a different source commit.' }
$lean = Join-Path $logs 'lean'
$paper = Join-Path $logs 'paper'
$verification = Get-Content -LiteralPath (Join-Path $lean 'verification.json') -Raw | ConvertFrom-Json
if ($verification.verification_status -cne 'pass' -or $verification.scope -cne 'All' -or $verification.sourceCommit -cne $boundCommit -or $verification.sourceDirectory -ine $source) {
    throw 'The clean verification must pass both Core and Application.'
}
$core = Get-Content -LiteralPath (Join-Path $lean 'Core-proof-dependencies.json') -Raw | ConvertFrom-Json
$app = Get-Content -LiteralPath (Join-Path $lean 'Application-proof-dependencies.json') -Raw | ConvertFrom-Json
$pdf = Join-Path $paper 'main.pdf'
if (!$PdfReview) { throw 'Supply the actual visual review record from this rendered PDF.' }
$review = Get-Content -LiteralPath $PdfReview -Raw | ConvertFrom-Json
$pdfHash = (Get-FileHash -LiteralPath $pdf -Algorithm SHA256).Hash.ToLowerInvariant()
$pages = @(Get-ChildItem -LiteralPath (Join-Path $paper 'rendered') -Filter 'page-*.png')
if ($review.status -cne 'pass' -or $review.pdfSha256 -cne $pdfHash -or
    $review.pageCount -ne $pages.Count -or [string]::IsNullOrWhiteSpace($review.notes)) {
    throw 'The visual review must document a pass for every rendered page of this exact PDF.'
}
Copy-Item -LiteralPath $PdfReview -Destination (Join-Path $logs 'paper-visual-review.json')
Copy-Item -LiteralPath $pdf -Destination (Join-Path $release "$prefix-paper.pdf")
$commands = @(Get-Content -LiteralPath (Join-Path $lean 'commands.jsonl') | ForEach-Object { $_ | ConvertFrom-Json })
$paperCommands = @(Get-Content -LiteralPath (Join-Path $paper 'paper-commands.jsonl') | ForEach-Object { $_ | ConvertFrom-Json })
$sourceManifest = Get-ChildItem -LiteralPath $source -File -Recurse |
    Where-Object { $_.FullName -notmatch '[\\/]\.lake[\\/]' } |
    ForEach-Object {
        $relative = [IO.Path]::GetRelativePath($source, $_.FullName).Replace('\', '/')
        "$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant())  $relative"
    }
$sourceManifest | Set-Content -LiteralPath (Join-Path $logs 'source-tree-sha256.txt') -Encoding utf8
Copy-Item -LiteralPath $packageLog -Destination (Join-Path $logs 'package-commands.jsonl')
$hashManifest = Join-Path $release 'log-tree-sha256.txt'
Get-ChildItem -LiteralPath $logs -File -Recurse | ForEach-Object {
    $relative = [IO.Path]::GetRelativePath($logs, $_.FullName).Replace('\', '/')
    "$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant())  $relative"
} | Set-Content -LiteralPath $hashManifest -Encoding utf8
Copy-Item -LiteralPath $hashManifest -Destination (Join-Path $logs 'log-tree-sha256.txt')
Compress-Archive -LiteralPath $logs -DestinationPath (Join-Path $release "$prefix-logs.zip")

$sourceHash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
$report = @(
    '# FourColorBridge verification report'
    ''
    "Verified source commit **$SourceCommit**"
    ''
    '- research_goal_status = achieved'
    '- verification_status = pass'
    '- novelty_status = formalization_contribution'
    '- upload_status = not_run at packaging'
    ''
    'The clean Windows export rebuilt Core and Application separately. The palette-polymorphic core and K4 drawing were checked without importing the old final theorem or its reducibility collation. The Application rebuilt the old source chain required by its import of Solution.'
    ''
    "The Lean import environment contains $($core.importedModules.Count) tracked non-base modules for Core and $($app.importedModules.Count) for Application. The Application imports $($app.certificateModuleNames.Count) reducibility certificate modules."
    ''
    "Selected endpoint kernel replay = $($verification.endpointKernelReplay)."
    ''
    "The English PDF was compiled and all $($review.pageCount) rendered pages were inspected. $($review.notes)"
    ''
    "Source ZIP SHA-256 $sourceHash"
    ''
    "PDF SHA-256 $pdfHash"
    ''
    '## Lean build and audit commands'
    ''
)
$report += foreach ($command in $commands) {
    "- $($command.name). Exit $($command.exitCode), from $($command.started) to $($command.finished). $($command.command) $($command.arguments -join ' ')"
}
$report += @('', '## LaTeX, diagram, and PDF commands', '')
$report += foreach ($command in $paperCommands) {
    "- $($command.name). Exit $($command.exitCode), from $($command.started) to $($command.finished). $($command.command) $($command.arguments -join ' ')"
}
$report += @('', '## Declaration audit', '')
$report += foreach ($item in @($core.declarations) + @($app.declarations)) {
    "- $($item.name). Axioms {$($item.axioms -join ', ')}."
}
$report += @(
    ''
    'The logs ZIP contains Lean-emitted types, the dependency JSON, raw command logs, PDF build and visual review evidence, and SHA-256 manifests. The source ZIP is the output of git archive for the verified commit. Its contents exclude generated proof and paper artifacts.'
)
$report | Set-Content -LiteralPath (Join-Path $release "$prefix-verification.md") -Encoding utf8
@("$prefix-source.zip", "$prefix-paper.pdf", "$prefix-verification.md", "$prefix-logs.zip") |
    ForEach-Object {
        "$((Get-FileHash -LiteralPath (Join-Path $release $_) -Algorithm SHA256).Hash.ToLowerInvariant())  $_"
    } | Set-Content -LiteralPath (Join-Path $release 'SHA256SUMS.txt') -Encoding utf8
Write-Output "PACKAGED $boundCommit $release"
