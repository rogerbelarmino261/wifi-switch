<#
.SYNOPSIS
    Remove/desinstala o WifiLanSwitch: para e exclui a Scheduled Task,
    encerra o watcher em execucao, religa o Wi-Fi e apaga os arquivos.

.DESCRIPTION
    Reverte tudo que o Deploy-WifiLanSwitch.ps1 instalou.
    Deve rodar como SYSTEM ou Administrador.

.NOTES
    Deploy no Intune (mesma forma do script de instalacao):
      Devices > Scripts and remediations > Platform scripts
      - Run this script using the logged on credentials: NO  (roda como SYSTEM)
      - Run script in 64 bit PowerShell Host: YES
#>

$ErrorActionPreference = 'SilentlyContinue'

$baseDir  = 'C:\ProgramData\WifiLanSwitch'
$taskName = 'WifiLanSwitch'

Write-Output "Iniciando remocao do WifiLanSwitch..."

# ---------------------------------------------------------------------------
# 1) Para e remove a Scheduled Task
# ---------------------------------------------------------------------------
$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($task) {
    Stop-ScheduledTask    -TaskName $taskName -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
    Write-Output "Scheduled Task '$taskName' removida."
} else {
    Write-Output "Scheduled Task '$taskName' nao encontrada (ja removida?)."
}

# ---------------------------------------------------------------------------
# 2) Encerra qualquer processo watcher que ainda esteja rodando
# ---------------------------------------------------------------------------
$watcherProcs = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
    Where-Object { $_.CommandLine -like '*WifiLanSwitch\watcher.ps1*' }

foreach ($p in $watcherProcs) {
    Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
    Write-Output "Processo watcher encerrado (PID $($p.ProcessId))."
}

# ---------------------------------------------------------------------------
# 3) Religa o Wi-Fi (caso o watcher tenha desativado)
# ---------------------------------------------------------------------------
$wifi = Get-NetAdapter -Physical -ErrorAction SilentlyContinue |
    Where-Object { $_.MediaType -eq 'Native 802.11' }

foreach ($w in $wifi) {
    if ($w.Status -eq 'Disabled') {
        Enable-NetAdapter -Name $w.Name -Confirm:$false -ErrorAction SilentlyContinue
        Write-Output "Wi-Fi religado: $($w.Name)"
    }
}

# ---------------------------------------------------------------------------
# 4) Apaga os arquivos (watcher.ps1, log e a pasta)
# ---------------------------------------------------------------------------
if (Test-Path $baseDir) {
    Remove-Item -Path $baseDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Output "Pasta removida: $baseDir"
}

Write-Output "WifiLanSwitch removido com sucesso."
exit 0
