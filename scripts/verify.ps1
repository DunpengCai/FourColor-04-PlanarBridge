[CmdletBinding()]
param(
    [ValidateSet('Core', 'Application', 'All')]
    [string] $Scope = 'All',
    [ValidateRange(1, 12)]
    [int] $Workers = 6,
    [switch] $SkipMathlibCache,
    [switch] $SkipKernelReplay,
    [ValidatePattern('^[0-9a-fA-F]{40}$')]
    [string] $SourceCommit,
    [string] $LogDirectory
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
. (Join-Path $PSScriptRoot 'BuildLock.ps1')

$root = Split-Path -Parent $PSScriptRoot
$lake = (Get-Command lake.exe -CommandType Application | Select-Object -First 1).Source
if (!$LogDirectory) {
    $LogDirectory = Join-Path $root ('reports/logs/verify-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
}
$run = (New-Item -ItemType Directory -Path $LogDirectory -Force).FullName
$ledger = Join-Path $run 'commands.jsonl'
if (Test-Path -LiteralPath $ledger) { throw "A prior run owns $ledger. Use a new log directory." }

function Invoke-Logged {
    param([string] $Name, [string[]] $Arguments)
    $output = Join-Path $run "$Name.log"
    $started = Get-Date
    Write-Host "$Name started $($started.ToString('o'))"
    & $lake @Arguments 2>&1 | ForEach-Object { "$_" } | Set-Content -LiteralPath $output -Encoding utf8
    $code = $LASTEXITCODE
    $ended = Get-Date
    [ordered]@{
        name = $Name
        command = $lake
        arguments = $Arguments
        cwd = $root
        started = $started.ToString('o')
        finished = $ended.ToString('o')
        exitCode = $code
        output = "$Name.log"
    } | ConvertTo-Json -Compress | Add-Content -LiteralPath $ledger -Encoding utf8
    Write-Host "$Name exited $code after $([Math]::Round(($ended - $started).TotalSeconds, 1)) seconds"
    if ($code -ne 0) { throw "$Name exited $code. See $output" }
    $output
}

function Read-Axioms {
    param([string] $Raw)
    if ([string]::IsNullOrWhiteSpace($Raw)) { return }
    $names = @($Raw -split ',' | ForEach-Object { $_.Trim() })
    foreach ($name in $names) {
        if ($name -cnotin @('propext', 'Classical.choice', 'Quot.sound')) {
            throw "Unrecognized or forbidden axiom '$name'."
        }
        if (@($names | Where-Object { $_ -ceq $name }).Count -ne 1) {
            throw "Duplicate axiom '$name'."
        }
    }
    $names | Sort-Object -CaseSensitive
}

function Invoke-Audit {
    param([string] $Stage, [string[]] $Modules)
    $manifestPath = Join-Path $root 'theorem-manifest.json'
    $entries = @((Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json).declarations |
        Where-Object { $_.scope -ceq $Stage })
    if ($entries.Count -eq 0) { throw "No declarations in scope $Stage." }
    $source = Join-Path $run "$Stage-Audit.lean"
    $auditBody = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'audit-body.lean.txt') -Raw
    @('import Lean', ($Modules | ForEach-Object { "import $_" }), '', $auditBody,
        '#bridge_imports', '#print FourColorBridge.MapNColorStatement', '#print FourColorBridge.GraphNColorStatement', '#print FourColorBridge.IsPlaneEmbeddable', ($entries | ForEach-Object {
            'set_option pp.universes true in'
            'set_option pp.explicit true in'
            "#check @$($_.name)"
            "#print axioms $($_.name)"
            "#bridge_audit $($_.name)"
        })) | Set-Content -LiteralPath $source -Encoding utf8
    $output = Invoke-Logged "$Stage-audit" @('env', 'lean', '--json', "--root=$run", $source)
    $info = foreach ($line in Get-Content -LiteralPath $output -Encoding utf8) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $item = ConvertFrom-Json -InputObject $line
        if ($item.data -isnot [string] -or $item.severity -cnotin @('information','warning','error')) {
            throw 'Malformed Lean diagnostic JSON.'
        }
        if ($item.severity -ceq 'error') { throw "Lean reported $($item.data)" }
        if ($item.severity -ceq 'information') { $item.data.Trim() }
    }
    $declarations = foreach ($entry in $entries) {
        $escaped = [regex]::Escape($entry.name)
        $printedPattern = "^'$escaped' (?:does not depend on any axioms|depends on axioms:\s*\[(?<axioms>[^\]]*)\])$"
        $enforcedPattern = "^BRIDGE_AXIOMS $escaped \[(?<axioms>[^\]]*)\]$"
        $printed = @($info | Where-Object { $_ -cmatch $printedPattern })
        $enforced = @($info | Where-Object { $_ -cmatch $enforcedPattern })
        $signatures = @($info | Where-Object { $_ -cmatch "^@?$escaped(?:\.\{[^}]+\})?(?:\s|:)" })
        if ($printed.Count -ne 1 -or $enforced.Count -ne 1 -or $signatures.Count -ne 1) {
            throw "Missing or duplicate type/axiom diagnostics for $($entry.name)."
        }
        $seen = @(Read-Axioms ([regex]::Match($printed[0], $printedPattern).Groups['axioms'].Value))
        $checked = @(Read-Axioms ([regex]::Match($enforced[0], $enforcedPattern).Groups['axioms'].Value))
        if (($seen -join ',') -cne ($checked -join ',')) {
            throw "Displayed and enforced axiom sets differ for $($entry.name)."
        }
        [ordered]@{ name = $entry.name; module = $entry.module; type = $signatures[0]; axioms = $seen }
    }
    $importPrefix = 'BRIDGE_IMPORT '
    $imports = @($info | Where-Object { $_.StartsWith($importPrefix) } |
        ForEach-Object { $_.Substring($importPrefix.Length) } | Sort-Object -Unique -CaseSensitive)
    $certificates = @($imports | Where-Object { $_ -cmatch '^FourColor\.Reducibility\.Cf[0-9]{3}$' })
    if ($imports -cnotcontains 'FourColor.RealPlane') {
        throw "$Stage audit is missing the checked real-plane map interface."
    }
    if ($Stage -ceq 'Core' -and ($imports -ccontains 'Solution' -or
        $imports -ccontains 'FourColor.FourColorThm' -or
        @($imports | Where-Object { $_ -cmatch '^FourColor\.Reducibility(?:\.|$)' }).Count -ne 0)) {
        throw 'Core imported part of the upstream final certificate chain.'
    }
    if ($Stage -ceq 'Application' -and ($imports -cnotcontains 'Solution' -or
        $imports -cnotcontains 'FourColor.FourColorThm' -or
        $imports -cnotcontains 'FourColor.Reducibility')) {
        throw 'Application audit failed to find the upstream final certificate chain.'
    }
    if ($Stage -ceq 'Application') {
        $expected = @(1..633 | ForEach-Object { 'FourColor.Reducibility.Cf{0:d3}' -f $_ })
        if (($certificates -join ',') -cne ($expected -join ',')) {
            throw 'The observed Application certificate modules are incomplete or unexpected.'
        }
    }
    $edges = foreach ($module in $imports) {
        $relative = $module.Replace('.', '/') + '.lean'
        foreach ($base in @($root, (Join-Path $root 'upstream/fourcolor'))) {
            $inputFile = Join-Path $base $relative
            if (!(Test-Path -LiteralPath $inputFile -PathType Leaf)) { continue }
            foreach ($line in Get-Content -LiteralPath $inputFile -Encoding utf8) {
                if ($line -cmatch '^(?:(?:public|private|meta)\s+)*import\s+([A-Za-z0-9_.]+)') {
                    [ordered]@{ source = $module; import = $Matches[1] }
                }
            }
            break
        }
    }
    $dependencies = [ordered]@{
        scope = $Stage
        roots = $Modules
        description = 'Transitive non-Mathlib module names reported by Lean and source import edges among all named packages.'
        manifestSha256 = (Get-FileHash -LiteralPath $manifestPath -Algorithm SHA256).Hash.ToLowerInvariant()
        importedModules = $imports
        certificateModuleNames = $certificates
        directImportEdges = @($edges)
        declarations = @($declarations)
    }
    $dependencies | ConvertTo-Json -Depth 8 |
        Set-Content -LiteralPath (Join-Path $run "$Stage-proof-dependencies.json") -Encoding utf8
    Write-Host "$Stage audited $($declarations.Count) declarations."
}

$previousThreads = $env:LEAN_NUM_THREADS
$env:LEAN_NUM_THREADS = [string][Math]::Min($Workers, [Environment]::ProcessorCount)
Push-Location -LiteralPath $root
try {
    Invoke-FourColorBuildLock {
        $null = Invoke-Logged 'lean-version' @('env', 'lean', '--version')
        if (!$SkipMathlibCache) {
            $null = Invoke-Logged 'mathlib-cache' @('--no-ansi', 'exe', 'cache', 'get')
        }
        if ($Scope -in @('Core', 'All')) {
            $null = Invoke-Logged 'core-build' @('--no-ansi', '--fail-fast', 'build',
                '+FourColorBridge', '+FourColorBridge.Core', '+FourColorBridge.Examples')
            Invoke-Audit 'Core' @('FourColorBridge.Core', 'FourColorBridge.Examples')
        }
        if ($Scope -in @('Application', 'All')) {
            $null = Invoke-Logged 'application-build' @('--no-ansi', '--fail-fast', 'build',
                '+FourColorBridge.FourColorApplication')
            Invoke-Audit 'Application' @('FourColorBridge.FourColorApplication')
        }
        $replayStatus = 'not_run'
        if (!$SkipKernelReplay) {
            $prefixLog = Invoke-Logged 'lean-prefix' @('env', 'lean', '--print-prefix')
            $prefix = (Get-Content -LiteralPath $prefixLog -Raw).Trim()
            $checkerSource = Join-Path $prefix 'src/lean/LeanChecker.lean'
            if ((Get-Content -LiteralPath $checkerSource -Raw) -notmatch '"--verbose"') {
                throw 'The installed leanchecker source did not expose the expected --verbose option.'
            }
            $modules = @()
            if ($Scope -in @('Core', 'All')) {
                $modules += @('FourColorBridge.ColorTransfer', 'FourColorBridge.Examples')
            }
            if ($Scope -in @('Application', 'All')) {
                $modules += 'FourColorBridge.FourColorApplication'
            }
            $null = Invoke-Logged 'leanchecker-endpoints' (@('env', 'leanchecker', '--verbose') + $modules)
            $replayStatus = 'pass (selected endpoints; imports trusted during replay)'
        }
        [ordered]@{
            scope = $Scope
            sourceCommit = $SourceCommit
            sourceDirectory = $root
            pin = (Get-Content -LiteralPath (Join-Path $root 'lean-toolchain') -Raw).Trim()
            pinnedBasePackages = (Get-Content -LiteralPath (Join-Path $root 'lake-manifest.json') -Raw | ConvertFrom-Json).packages
            operatingSystem = [Environment]::OSVersion.VersionString
            processors = [Environment]::ProcessorCount
            powershell = $PSVersionTable.PSVersion.ToString()
            verification_status = 'pass'
            lakeWorkers = [int]$env:LEAN_NUM_THREADS
            requestedOfficialMathlibCache = !$SkipMathlibCache
            endpointKernelReplay = $replayStatus
        } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'verification.json') -Encoding utf8
        Write-Output "VERIFICATION_PASSED $Scope $run"
    }
}
finally {
    $env:LEAN_NUM_THREADS = $previousThreads
    Pop-Location
}
