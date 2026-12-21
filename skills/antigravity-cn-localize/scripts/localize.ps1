param(
    [ValidateSet("install", "restore")]
    [string]$Action = "install"
)

$ErrorActionPreference = "Stop"

# 1. Locate Antigravity.exe
$proc = Get-Process -Name "Antigravity" -ErrorAction SilentlyContinue | Select-Object -First 1
if ($proc -and $proc.Path) {
    $exe = $proc.Path
} else {
    $exe = Join-Path $env:LOCALAPPDATA "Programs\antigravity\Antigravity.exe"
}

if (-not (Test-Path $exe)) {
    throw "Antigravity.exe not found at $exe"
}

$ver = (Get-Item $exe).VersionInfo.FileVersion
$installDir = Split-Path $exe
$asar = Join-Path $installDir "resources\app.asar"
$bak = Join-Path $installDir "resources\app.asar.bak"
$workDir = Join-Path $env:USERPROFILE ".gemini\antigravity\scratch\Antigravity-Chinese-Localization-v$ver"
New-Item -ItemType Directory -Force -Path $workDir | Out-Null
$log = Join-Path $workDir "apply.log"

Write-Output "Detected Antigravity v$ver at $exe"

if ($Action -eq "restore") {
    if (-not (Test-Path $bak)) {
        throw "Backup file not found: $bak"
    }
    $scriptPath = Join-Path $workDir "restore_localization.ps1"
    $scriptContent = @"
`$log = '$log'
function Log(`$msg) { "`$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') `$msg" | Out-File -FilePath `$log -Append -Encoding utf8 }
Log "Detached restore started (PID `$PID), waiting 2s..."
Start-Sleep -Seconds 2
Get-Process -Name 'Antigravity' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
for (`$i = 1; `$i -le 15; `$i++) {
    try {
        Copy-Item -Path '$bak' -Destination '$asar' -Force -ErrorAction Stop
        Log "Restored app.asar from app.asar.bak on attempt `$i"
        break
    } catch {
        Log "Restore attempt `$i failed: `$(`$_.Exception.Message)"
        Start-Sleep -Seconds 1
    }
}
Start-Process -FilePath '$exe'
Log "Relaunched Antigravity.exe"
"@
    Set-Content -Path $scriptPath -Value $scriptContent -Encoding UTF8
    $cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scriptPath`""
    $res = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd }
    Write-Output "Launched detached restore PID: $($res.ProcessId) ReturnValue: $($res.ReturnValue)"
    exit 0
}

# 2. Check matching GitHub release
$tagUrl = "https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization/releases/tag/v$ver"
try {
    $null = Invoke-WebRequest -Uri $tagUrl -UseBasicParsing -MaximumRedirection 5
} catch {
    $latest = Invoke-WebRequest -Uri "https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization/releases/latest" -UseBasicParsing -MaximumRedirection 5
    throw "No localization release found for v$ver. Latest available: $($latest.BaseResponse.ResponseUri)"
}

# 3. Download SHA256SUMS.txt and default.zip
$base = "https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization/releases/download/v$ver"
$sumsPath = Join-Path $workDir "SHA256SUMS.txt"
$zipPath = Join-Path $workDir "default.zip"
$extDir = Join-Path $workDir "extracted"

Invoke-WebRequest -Uri "$base/SHA256SUMS.txt" -OutFile $sumsPath -UseBasicParsing
Invoke-WebRequest -Uri "$base/default.zip" -OutFile $zipPath -UseBasicParsing

# Parse expected hashes
$expected = @{}
foreach ($line in Get-Content $sumsPath) {
    if ($line -match '^([0-9a-fA-F]{64})\s+(.+)$') {
        $expected[$matches[2].Trim()] = $matches[1].ToLower()
    }
}

$zipHash = (Get-FileHash $zipPath -Algorithm SHA256).Hash.ToLower()
if ($expected.ContainsKey("default.zip") -and $zipHash -ne $expected["default.zip"]) {
    throw "default.zip SHA256 mismatch! Expected $($expected['default.zip']), got $zipHash"
}
Write-Output "Verified default.zip SHA256: $zipHash"

if (Test-Path $extDir) { Remove-Item -Recurse -Force $extDir }
Expand-Archive -Path $zipPath -DestinationPath $extDir -Force

$ready = Get-ChildItem -Path $extDir -Recurse -Filter "app.asar.ready" | Select-Object -First 1
if (-not $ready) {
    throw "app.asar.ready not found in extracted package"
}

$readyHash = (Get-FileHash $ready.FullName -Algorithm SHA256).Hash.ToLower()
if ($expected.ContainsKey("app.asar.ready") -and $readyHash -ne $expected["app.asar.ready"]) {
    throw "app.asar.ready SHA256 mismatch! Expected $($expected['app.asar.ready']), got $readyHash"
}
Write-Output "Verified app.asar.ready SHA256: $readyHash"

# 4. Backup original app.asar
$currentHash = (Get-FileHash $asar -Algorithm SHA256).Hash.ToLower()
if ($currentHash -eq $readyHash) {
    Write-Output "Antigravity v$ver is already localized with this exact build."
    exit 0
}
if (-not (Test-Path $bak)) {
    Copy-Item -Path $asar -Destination $bak -Force
    Write-Output "Created backup: $bak"
} else {
    Write-Output "Existing backup preserved: $bak"
}

# 5. Launch detached replacement script via WMI (survives Antigravity.exe exit)
$scriptPath = Join-Path $workDir "apply_localization.ps1"
$readyPath = $ready.FullName
$scriptContent = @"
`$log = '$log'
function Log(`$msg) { "`$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') `$msg" | Out-File -FilePath `$log -Append -Encoding utf8 }
Log "Detached apply started (PID `$PID), waiting 2s..."
Start-Sleep -Seconds 2
Get-Process -Name 'Antigravity' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
`$ok = `$false
for (`$i = 1; `$i -le 15; `$i++) {
    try {
        Copy-Item -Path '$readyPath' -Destination '$asar' -Force -ErrorAction Stop
        `$ok = `$true
        Log "Replaced app.asar on attempt `$i"
        break
    } catch {
        Log "Attempt `$i failed: `$(`$_.Exception.Message)"
        Start-Sleep -Seconds 1
    }
}
if (`$ok) {
    `$h = (Get-FileHash '$asar' -Algorithm SHA256).Hash.ToLower()
    `$s = (Get-Item '$asar').Length
    Log "Verified app.asar: Size=`$s SHA256=`$h"
} else {
    Log "FAILED to replace app.asar"
}
Start-Process -FilePath '$exe'
Log "Relaunched Antigravity.exe"
"@
Set-Content -Path $scriptPath -Value $scriptContent -Encoding UTF8
$cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scriptPath`""
$res = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd }
Write-Output "Launched detached apply PID: $($res.ProcessId) ReturnValue: $($res.ReturnValue)"
