#Requires -Version 7.0
param(
    [string]$Run42 = 'run42',
    [string]$Spec42 = 'spec42',
    [string]$Doc42,
    [string]$Rustc = 'rustc',
    [string]$Python = 'python',
    [Parameter(Mandatory)][string]$StdlibPath,
    [Parameter(Mandatory)][string]$DomainLibraryPath,
    [string]$LabWiredChip,
    [switch]$CheckFailures
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$stdlib = (Resolve-Path -LiteralPath $StdlibPath).Path
$domain = (Resolve-Path -LiteralPath $DomainLibraryPath).Path
if (!$LabWiredChip) {
    $installation = Split-Path -Parent (Get-Command $Run42 -CommandType Application -ErrorAction Stop).Source
    $LabWiredChip = Join-Path $installation 'examples/bldc/board/chips/stm32f407.yaml'
    if (!(Test-Path -LiteralPath $LabWiredChip -PathType Leaf)) {
        throw 'Pass -LabWiredChip with the STM32F407 chip descriptor from the Run42 package.'
    }
}
$chip = (Resolve-Path -LiteralPath $LabWiredChip).Path.Replace('\', '/')
$project = Split-Path $PSScriptRoot -Parent
$fixture = Join-Path $project 'co-simulation/stm32'
$stamp = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff')
$run = Join-Path $project "generated/labwired-elf-$stamp"
$model = Join-Path $run 'model'
New-Item -ItemType Directory -Path $model -Force | Out-Null
$sourceModel = Join-Path $project 'model'
$excluded = @('60_systems/00_ElectronicDice/Verification.sysml', '60_systems/00_ElectronicDice/CircuitVerification.sysml')
$sources = Get-ChildItem -LiteralPath $sourceModel -File -Recurse
foreach ($source in $sources) {
    $relative = [IO.Path]::GetRelativePath($sourceModel, $source.FullName).Replace('\', '/')
    if ($relative -in $excluded -or $relative.StartsWith('80_documents/')) { continue }
    $destination = Join-Path $model $relative
    New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
    Copy-Item -LiteralPath $source.FullName -Destination $destination
}
Copy-Item -LiteralPath (Join-Path $fixture 'ElfPlay.sysml') -Destination (Join-Path $model '60_systems/00_ElectronicDice')

& $Spec42 check $model --workspace-root $model --stdlib-path $stdlib --disable-kpar-library domain --disable-kpar-library method --library-path $domain --warnings-as-errors
if ($LASTEXITCODE -ne 0) { throw 'Spec42 ELF fixture validation failed.' }

$linker = Join-Path $fixture 'firmware.ld'
$firmware = Join-Path $run 'dice.elf'
& $Rustc --edition 2021 --target thumbv7em-none-eabihf -C opt-level=2 -C panic=abort -C "link-arg=-T$linker" -o $firmware (Join-Path $fixture 'main.rs')
if ($LASTEXITCODE -ne 0) { throw 'Building the Cortex-M ELF failed.' }

$case = 'DiceElf::playSixRolls'
$config = Get-Content -LiteralPath (Join-Path $fixture 'driver.json') -Raw | ConvertFrom-Json -AsHashtable
$manifest = Get-Content -LiteralPath (Join-Path $fixture 'board.yaml') -Raw
$manifest.Replace('"@STM32F407_CHIP@"', (ConvertTo-Json -InputObject $chip -Compress)) |
    Set-Content -LiteralPath (Join-Path $run 'board.yaml') -Encoding utf8NoBOM
$driver = Join-Path $run 'labwired.json'
$config | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $driver -Encoding utf8NoBOM
& $Run42 verify $model $domain --stdlib $stdlib --driver $driver --out (Join-Path $run 'labwired-verdicts.json') --trace-dir (Join-Path $run 'labwired')
if ($LASTEXITCODE -ne 0) { throw "Run42 GPIO verification failed. See $run." }
& $Python (Join-Path $fixture 'check_traces.py') $run
if ($LASTEXITCODE -ne 0) { throw "The GPIO traces failed validation. See $run." }

if ($CheckFailures) {
    function Assert-VerificationError($name, $file, $message) {
        $out = Join-Path $run "$name-verdicts.json"
        & $Run42 verify $model $domain --stdlib $stdlib --driver $file --out $out
        if ($LASTEXITCODE -eq 0 -or !(Test-Path -LiteralPath $out)) {
            throw "Expected a recorded verification error for $name. See $run."
        }
        $records = @(Get-Content -LiteralPath $out -Raw | ConvertFrom-Json -AsHashtable)
        if ($records.Count -ne 1 -or $records[0].case_name -ne $case -or
                $records[0].verdict -ne 'error' -or $records[0].detail -notlike "*$message*") {
            throw "Unexpected verdict for $name. See $out."
        }
        Write-Output "Verified case-level error for $name."
    }

    $previousHost = $env:RUN42_ELF_HOST
    try {
        $env:RUN42_ELF_HOST = Join-Path $run 'missing-labwired-host'
        Assert-VerificationError 'missing-host' $driver 'LabWired firmware host missing'
    } finally {
        $env:RUN42_ELF_HOST = $previousHost
    }
    $config.elf.provides[0].pad = 'PZ0'
    $invalidDriver = Join-Path $run 'invalid-pad.json'
    $config | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $invalidDriver -Encoding utf8NoBOM
    Assert-VerificationError 'invalid-pad' $invalidDriver 'PZ0'
}

if ($Doc42) {
    Copy-Item -LiteralPath (Join-Path $fixture 'LabWiredReport.sysml') -Destination $model
    Copy-Item -LiteralPath (Join-Path $run 'labwired-verdicts.json') -Destination $model
    & $Doc42 build $model --doc DiceLabWiredDocuments::verificationReport --out $run --cache-dir (Join-Path $project '.cache/doc42')
    if ($LASTEXITCODE -ne 0) { throw "Doc42 could not build the LabWired report. See $run." }
}
Write-Output $run
