# Shared settings and helpers. Do not edit: put your changes in config.local.ps1 (same folder, ignored by git), e.g.
#   $Build = 'GSQ-RCO-IQ2_S'
#   $MinFreeRamGB = 23
$ErrorActionPreference = 'Stop'

$Build = 'GSQ-RCO-IQ3_XXS'    # GSQ-RCO-IQ3_S | IQ3_XXS | IQ2_S | IQ2_XS | IQ2_XXS (always with the GSQ-RCO- prefix)
$Context = '256k'             # 64k | 128k | 256k
$Port = 18080
$DataDir = ''                 # where the model goes; empty = Strata's default folder
$MinFreeRamGB = 26            # what Strata's planner needs free for IQ3_XXS at 256k (23 for IQ2_S)
$ExtraArgs = @()              # e.g. @('--set', 'conversation-cache-mib=0')

$override = Join-Path $PSScriptRoot 'config.local.ps1'
if (Test-Path $override) { . $override }

function Get-Strata {
    $cmd = Get-Command strata -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $path = Join-Path $env:LOCALAPPDATA 'Strata\terminal\current\bin\strata.cmd'
    if (Test-Path $path) { return $path }
    throw 'Strata nao esta instalado. Veja o passo 2 do README.'
}

function Get-LaunchArgs {
    $a = @('launch', '--family', 'nemochonk', '--model', $Build, '--context', $Context,
           '--vision', 'off', '--access', 'local', '--port', "$Port")
    if ($DataDir) { $a += @('--data-dir', $DataDir) }
    return $a + $ExtraArgs
}

function Get-FreeRamGB {
    # FreePhysicalMemory is in KiB
    return [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 1)
}

function Test-WslRunning {
    return [bool](Get-Process -Name 'vmmem', 'vmmemWSL' -ErrorAction SilentlyContinue)
}
