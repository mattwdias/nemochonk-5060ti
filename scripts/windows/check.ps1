# Shows what matters for this model on this PC, then Strata's own plan. Changes nothing, downloads nothing.
. (Join-Path $PSScriptRoot 'common.ps1')

$dimms = @(Get-CimInstance Win32_PhysicalMemory)
$total = [math]::Round(($dimms | Measure-Object Capacity -Sum).Sum / 1GB)
$speed = ($dimms | ForEach-Object { $_.ConfiguredClockSpeed } | Sort-Object -Unique) -join ', '
Write-Host "RAM        : $total GB em $($dimms.Count) pente(s), a $speed MT/s"
if ($total -lt 30) { Write-Warning 'Com menos de 32 GB, parte do modelo e lida do SSD e fica lento.' }
if ($dimms.Count -lt 2) { Write-Warning 'Um pente so = canal unico, metade da banda de RAM.' }

Write-Host "RAM livre  : $(Get-FreeRamGB) GB (o alvo e $MinFreeRamGB)"
Write-Host "WSL2 ligado: $(if (Test-WslRunning) { 'sim (ocupa RAM)' } else { 'nao' })"

if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
    Write-Host 'GPU        :'
    & nvidia-smi '--query-gpu=name,driver_version,memory.total,memory.used,pcie.link.gen.current,pcie.link.gen.max,pcie.link.width.current' '--format=csv'
    Write-Host 'O PCIe cai em repouso: confira de novo com o modelo gerando texto.'
} else { Write-Warning 'nvidia-smi nao encontrado: confira o driver da NVIDIA.' }

Write-Host ''
$launch = Get-LaunchArgs
& (Get-Strata) @launch --plan --no-tui
exit $LASTEXITCODE
