param(
    [Parameter(Mandatory)][string]$InstallerPath,
    [Parameter(Mandatory)][string]$LogPath,
    [Parameter(Mandatory)][int]$TimeoutMs
)

$ErrorActionPreference = 'Stop'
$startInfo = [Diagnostics.ProcessStartInfo]::new($InstallerPath)
$startInfo.Arguments = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /RESTARTEXITCODE=3010 /COMPONENTS="Apps,Apps\vJoyConf" /LOG="' + $LogPath + '"'
$startInfo.WorkingDirectory = [IO.Path]::GetDirectoryName($InstallerPath)
$startInfo.UseShellExecute = $false
$startInfo.CreateNoWindow = $true

$process = [Diagnostics.Process]::Start($startInfo)
try {
    if (-not $process.WaitForExit($TimeoutMs)) {
        # Windows may still be applying driver changes. Release our handle and let the installer finish.
        Write-Output "vJoy installer PID $($process.Id) exceeded the timeout and is still running."
        exit 258
    }
    exit $process.ExitCode
} finally {
    $process.Dispose()
}
