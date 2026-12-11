#Requires -Version 7.0
param(
    [string]$Run42 = 'run42',
    [string]$Spec42 = 'spec42',
    [string]$Rustc = 'rustc',
    [string]$Python = 'python',
    [Parameter(Mandatory)][string]$StdlibPath,
    [Parameter(Mandatory)][string]$DomainLibraryPath,
    [Parameter(Mandatory)][string]$LabWiredSystem,
    [switch]$CheckFailures
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$stdlib = (Resolve-Path -LiteralPath $StdlibPath).Path
$domain = (Resolve-Path -LiteralPath $DomainLibraryPath).Path
$labwired = (Resolve-Path -LiteralPath $LabWiredSystem).Path
$project = Split-Path $PSScriptRoot -Parent
$fixture = Join-Path $project 'co-simulation/stm32'
$stamp = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff')
$run = Join-Path $project "generated/labwired-elf-$stamp"
$model = Join-Path $run 'model'
New-Item -ItemType Directory -Path $model -Force | Out-Null
$sources = Get-ChildItem -LiteralPath (Join-Path $project 'model') | Where-Object Name -ne '80_documents'
foreach ($source in $sources) {
    Copy-Item -LiteralPath $source.FullName -Destination $model -Recurse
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
$config.elf.system = $labwired
$driver = Join-Path $run 'labwired.json'
$config | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $driver -Encoding utf8NoBOM
& $Run42 verify $model $domain --stdlib $stdlib --case $case --driver $driver --out (Join-Path $run 'labwired-verdicts.json') --trace-dir (Join-Path $run 'labwired')
if ($LASTEXITCODE -ne 0) { throw "Run42 GPIO verification failed. See $run." }
& $Python (Join-Path $fixture 'check_traces.py') $run
if ($LASTEXITCODE -ne 0) { throw "The GPIO traces failed validation. See $run." }

if ($CheckFailures) {
    function Assert-VerificationError($name, $file, $message) {
        $out = Join-Path $run "$name-verdicts.json"
        & $Run42 verify $model $domain --stdlib $stdlib --case $case --driver $file --out $out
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
Write-Output $run
