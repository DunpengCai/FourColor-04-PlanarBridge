[CmdletBinding()]
param(
    [string] $OutputDirectory,
    [string] $DotExecutable,
    [string] $PdfToPpmExecutable
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
if (!$OutputDirectory) {
    $OutputDirectory = Join-Path (Split-Path -Parent $PSScriptRoot) 'paper/build'
}
$out = (New-Item -ItemType Directory -Path $OutputDirectory -Force).FullName
$source = Join-Path (Split-Path -Parent $PSScriptRoot) 'paper'
$dot = if ($DotExecutable) { (Resolve-Path -LiteralPath $DotExecutable).Path } else {
    (Get-Command dot.exe -CommandType Application | Select-Object -First 1).Source
}
$latexmk = (Get-Command latexmk.exe -CommandType Application | Select-Object -First 1).Source
$render = if ($PdfToPpmExecutable) { (Resolve-Path -LiteralPath $PdfToPpmExecutable).Path } else {
    (Get-Command pdftoppm.exe -CommandType Application | Select-Object -First 1).Source
}
$ledger = Join-Path $out 'paper-commands.jsonl'
if (Test-Path -LiteralPath $ledger) { throw "A previous paper build owns $ledger. Use a new output directory." }

function Invoke-Logged {
    param([string] $Name, [string] $Executable, [string[]] $Arguments)
    $started = Get-Date
    & $Executable @Arguments 2>&1 |
        ForEach-Object { "$_" } | Set-Content -LiteralPath (Join-Path $out "$Name.log") -Encoding utf8
    $code = $LASTEXITCODE
    [ordered]@{
        name = $Name
        command = $Executable
        arguments = $Arguments
        cwd = $source
        started = $started.ToString('o')
        finished = (Get-Date).ToString('o')
        exitCode = $code
        output = "$Name.log"
    } | ConvertTo-Json -Compress | Add-Content -LiteralPath $ledger -Encoding utf8
    if ($code -ne 0) { throw "$Name exited $code. See $out/$Name.log" }
}

$oldInputs = $env:TEXINPUTS
$env:TEXINPUTS = $out + ';' + $oldInputs
$images = (New-Item -ItemType Directory -Path (Join-Path $out 'rendered') -Force).FullName
Push-Location -LiteralPath $source
try {
    Invoke-Logged 'dot-version' $dot @('-V')
    Invoke-Logged 'latexmk-version' $latexmk @('-version')
    Invoke-Logged 'dependencies-figure' $dot @('-Tpdf', 'dependencies.dot', '-o', (Join-Path $out 'dependencies.pdf'))
    Invoke-Logged 'paper-build' $latexmk @('-xelatex', '-no-shell-escape', '-interaction=nonstopmode',
        '-halt-on-error', '-file-line-error', "-outdir=$out", 'main.tex')
    $compile = Get-Content -LiteralPath (Join-Path $out 'main.log') -Raw
    if ($compile -match '(?m)^(?:(?:LaTeX|Package [^ ]+) Warning: .*(?:undefined|File .+ not found)|Missing character|Overfull \\[hv]box)') {
        throw 'The final LaTeX log contains unresolved input, glyph, or overflow diagnostics.'
    }
    $pdf = Join-Path $out 'main.pdf'
    if (!(Test-Path -LiteralPath $pdf -PathType Leaf)) { throw 'The compiled paper PDF is missing.' }
    Invoke-Logged 'render-pdf' $render @('-r', '130', '-png', $pdf, (Join-Path $images 'page'))
    if (@(Get-ChildItem -LiteralPath $images -Filter 'page-*.png').Count -eq 0) {
        throw 'The PDF renderer produced no pages.'
    }
    Write-Output "PAPER_COMPILED_AND_RENDERED $pdf"
}
finally {
    $env:TEXINPUTS = $oldInputs
    Pop-Location
}
