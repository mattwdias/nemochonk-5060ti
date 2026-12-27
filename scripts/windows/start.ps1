# Start NemoChonk on http://127.0.0.1:18080/v1. The first run downloads the engine and the model (~37 GB for IQ3_XXS).
#   -StopWsl   runs "wsl --shutdown" first, which frees its RAM and closes everything inside WSL2 (the Qwen4 / Muse repos too)
#   -Restart   restarts a model Strata is already serving, to apply other settings
#   -Force     starts even with little free RAM
param([switch]$StopWsl, [switch]$Restart, [switch]$Force)
. (Join-Path $PSScriptRoot 'common.ps1')
$strata = Get-Strata

if ($StopWsl) { wsl.exe --shutdown; Start-Sleep -Seconds 5 }

$busy = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if (-not $busy) {
    if ((Test-WslRunning) -and -not $Force) {
        throw 'O WSL2 esta ligado e ocupa a RAM de que o modelo precisa. Use -StopWsl (fecha tudo no WSL2) ou -Force.'
    }
    $free = Get-FreeRamGB
    if ($free -lt $MinFreeRamGB -and -not $Force) {
        throw "So ha $free GB de RAM livres e o alvo e $MinFreeRamGB. Feche programas, use um build menor ou -Force."
    }
}

$launch = Get-LaunchArgs
if ($Restart) { $launch += '--restart' }
& $strata @launch --yes --no-tui
if ($LASTEXITCODE -ne 0) { throw "O strata launch falhou (codigo $LASTEXITCODE). Veja a mensagem acima." }
Write-Host "API: http://127.0.0.1:$Port/v1"
