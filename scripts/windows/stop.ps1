# Stop the model and free the GPU.
. (Join-Path $PSScriptRoot 'common.ps1')
& (Get-Strata) launch --stop
exit $LASTEXITCODE
