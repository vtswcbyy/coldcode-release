# ColdCode One-Line Installer for Windows (PowerShell)
#
# Usage:
#   irm https://raw.githubusercontent.com/vtswcbyy/coldcode-release/main/install.ps1 | iex
#
# Environment variables / Parameters:
#   COLDCODE_VERSION - Specific release version (e.g. "v1.0.0" or "latest", default: "latest")
#   COLDCODE_REPO    - GitHub repo (default: "vtswcbyy/coldcode-release")
#   COLDCODE_BIN_DIR - Install directory (default: "$env:USERPROFILE\.coldcode\bin")
#   COLDCODE_LOCALE  - Optional UI locale override ("en-US" or "zh-CN"; default: auto-detect, fallback en-US)

[CmdletBinding()]
param (
    [string]$Version = $env:COLDCODE_VERSION,
    [string]$Repo = $env:COLDCODE_REPO,
    [string]$InstallDir = $env:COLDCODE_BIN_DIR
)

$ErrorActionPreference = 'Stop'

# Detect UI locale: default to English unless an explicit Chinese locale or culture is detected.
function Test-ColdCodeZhLocale {
    $candidates = @(
        $env:COLDCODE_LOCALE,
        $env:LC_ALL,
        $env:LC_MESSAGES,
        $env:LANG,
        $env:LANGUAGE
    )
    foreach ($val in $candidates) {
        if (-not [string]::IsNullOrWhiteSpace($val)) {
            $lower = $val.Trim().ToLowerInvariant()
            if ($lower -eq 'c' -or $lower.StartsWith('c.') -or $lower.StartsWith('c_') -or $lower -eq 'posix' -or $lower.StartsWith('posix.')) {
                continue
            }
            if ($lower.StartsWith('zh') -or $lower.Contains('zh-cn') -or $lower.Contains('zh_cn') -or $lower.Contains('chinese')) {
                return $true
            }
            return $false
        }
    }
    try {
        $cultureName = [System.Globalization.CultureInfo]::CurrentUICulture.Name.ToLowerInvariant()
        if ($cultureName.StartsWith('zh')) {
            return $true
        }
    } catch {
        # Fallback to English
    }
    return $false
}

$script:IsZh = Test-ColdCodeZhLocale

function Get-ColdCodeMsg {
    param (
        [string]$En,
        [string]$Zh
    )
    if ($script:IsZh) { return $Zh }
    return $En
}

# 1. Verify operating system and CPU architecture
if ($PSVersionTable.PSEdition -ne 'Core' -and ![System.Environment]::OSVersion.Platform.ToString().StartsWith("Win")) {
    Write-Error (Get-ColdCodeMsg "[ColdCode] Error: install.ps1 is for Windows only." "[ColdCode] 错误: install.ps1 仅适用于 Windows 操作系统。")
    exit 1
}

$arch = $env:PROCESSOR_ARCHITECTURE
switch ($arch) {
    { $_ -in 'AMD64', 'x86_64' } {
        $target = "x86_64-pc-windows-msvc"
    }
    default {
        Write-Error (Get-ColdCodeMsg "[ColdCode] Error: Unsupported Windows architecture: $arch (only x86_64/AMD64 is currently supported)." "[ColdCode] 错误: 暂不支持当前 Windows 架构: $arch (目前仅支持 x86_64/AMD64)。")
        exit 1
    }
}

if ([string]::IsNullOrWhiteSpace($Repo)) {
    $Repo = "vtswcbyy/coldcode-release"
}
if ([string]::IsNullOrWhiteSpace($Version)) {
    $Version = "latest"
}
if ([string]::IsNullOrWhiteSpace($InstallDir)) {
    $InstallDir = Join-Path $env:USERPROFILE ".coldcode\bin"
}

# 2. Construct download URL
$archiveName = "coldcode-$target.zip"
if ($Version -eq "latest") {
    $baseUrl = "https://github.com/$Repo/releases/latest/download"
} else {
    $tag = if ($Version.StartsWith("v")) { $Version } else { "v$Version" }
    $baseUrl = "https://github.com/$Repo/releases/download/$tag"
}
$downloadUrl = "$baseUrl/$archiveName"
$checksumsUrl = "$baseUrl/SHA256SUMS.txt"

# 3. Temp directory and download retry logic
$tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("coldcode-install-" + [System.Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
$zipPath = Join-Path $tempDir $archiveName
$checksumsPath = Join-Path $tempDir "SHA256SUMS.txt"
$extractDir = Join-Path $tempDir "extracted"

$maxRetries = 3
$downloadSuccess = $false

Write-Host (Get-ColdCodeMsg "[ColdCode] Downloading from GitHub Release: $downloadUrl" "[ColdCode] 正在从 GitHub Release 下载: $downloadUrl")

for ($i = 1; $i -le $maxRetries; $i++) {
    try {
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $downloadUrl -OutFile $zipPath -UseBasicParsing -TimeoutSec 30
        if ((Test-Path $zipPath) -and (Get-Item $zipPath).Length -gt 0) {
            $downloadSuccess = $true
            break
        }
    } catch {
        Write-Warning (Get-ColdCodeMsg "[ColdCode] Warning: Download failed or timed out. Retrying ($i/$maxRetries)... Error: $($_.Exception.Message)" "[ColdCode] 警告: 下载失败或网络超时，正在进行第 $i 次重试 ($i/$maxRetries)... 错误信息: $($_.Exception.Message)")
        Start-Sleep -Seconds 2
    }
}

if (-not $downloadSuccess) {
    $errEn = @"
[ColdCode] Error: Download failed after $maxRetries attempts!
[ColdCode] Hint: Check your network connection, GitHub reachability, or proxy settings.
[ColdCode] You can also manually download and extract to ${InstallDir}:
           $downloadUrl
"@
    $errZh = @"
[ColdCode] 错误: 经过 $maxRetries 次尝试后下载失败！
[ColdCode] 提示: 请检查网络连接、GitHub 访问可用性或代理配置。
[ColdCode] 您也可以手动访问以下地址下载并解压至 ${InstallDir}:
           $downloadUrl
"@
    Write-Error (Get-ColdCodeMsg $errEn $errZh)
    if (Test-Path $tempDir) { Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue }
    exit 1
}

# 4. Download SHA256SUMS.txt, verify hash, extract and install to target directory
try {
    $checksumSuccess = $false
    Write-Host (Get-ColdCodeMsg "[ColdCode] Downloading checksums: $checksumsUrl" "[ColdCode] 正在下载校验文件: $checksumsUrl")
    for ($i = 1; $i -le $maxRetries; $i++) {
        try {
            [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -Uri $checksumsUrl -OutFile $checksumsPath -UseBasicParsing -TimeoutSec 30
            if ((Test-Path $checksumsPath) -and (Get-Item $checksumsPath).Length -gt 0) {
                $checksumSuccess = $true
                break
            }
        } catch {
            Write-Warning (Get-ColdCodeMsg "[ColdCode] Warning: Failed to download SHA256SUMS.txt. Retrying ($i/$maxRetries)... Error: $($_.Exception.Message)" "[ColdCode] 警告: 下载 SHA256SUMS.txt 失败或超时，正在进行第 $i 次重试 ($i/$maxRetries)... 错误信息: $($_.Exception.Message)")
            Start-Sleep -Seconds 2
        }
    }
    if (-not $checksumSuccess) {
        Write-Error (Get-ColdCodeMsg "[ColdCode] Error: Failed to download SHA256SUMS.txt after $maxRetries attempts!" "[ColdCode] 错误: 经过 $maxRetries 次尝试后仍无法下载 SHA256SUMS.txt！")
        exit 1
    }

    $expectedHash = $null
    foreach ($line in Get-Content -Path $checksumsPath) {
        if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
            $hashVal = $Matches[1].ToLowerInvariant()
            $fileName = [System.IO.Path]::GetFileName($Matches[2].Trim().Replace('\', '/'))
            if ($fileName -eq $archiveName) {
                $expectedHash = $hashVal
                break
            }
        }
    }
    if ([string]::IsNullOrWhiteSpace($expectedHash)) {
        Write-Error (Get-ColdCodeMsg "[ColdCode] Error: Checksum entry for $archiveName not found in SHA256SUMS.txt!" "[ColdCode] 错误: 在 SHA256SUMS.txt 中未找到 $archiveName 的校验条目！")
        exit 1
    }

    $actualHash = (Get-FileHash -Path $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualHash -ne $expectedHash) {
        Write-Error (Get-ColdCodeMsg "[ColdCode] Error: SHA-256 checksum mismatch for $archiveName! Expected: $expectedHash, Got: $actualHash" "[ColdCode] 错误: $archiveName 的 SHA-256 校验不匹配！期望: $expectedHash，实际: $actualHash")
        exit 1
    }
    Write-Host (Get-ColdCodeMsg "[ColdCode] SHA-256 checksum verified for $archiveName." "[ColdCode] $archiveName 的 SHA-256 校验通过。")

    Write-Host (Get-ColdCodeMsg "[ColdCode] Extracting binary archive..." "[ColdCode] 正在解压二进制产物...")
    Expand-Archive -Path $zipPath -DestinationPath $extractDir -Force
    $extractedExe = Join-Path $extractDir "coldcode.exe"
    if (-not (Test-Path $extractedExe)) {
        $found = Get-ChildItem -Path $extractDir -Filter "coldcode.exe" -Recurse | Select-Object -First 1
        if ($found) {
            $extractedExe = $found.FullName
        } else {
            Write-Error (Get-ColdCodeMsg "[ColdCode] Error: coldcode.exe not found inside archive!" "[ColdCode] 错误: 归档包中未找到 coldcode.exe 可执行文件！")
            exit 1
        }
    }

    if (-not (Test-Path $InstallDir)) {
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    }

    $targetExe = Join-Path $InstallDir "coldcode.exe"
    Copy-Item -Path $extractedExe -Destination $targetExe -Force
    Write-Host (Get-ColdCodeMsg "[ColdCode] Successfully installed to: $targetExe" "[ColdCode] 已成功安装至: $targetExe")
} finally {
    if (Test-Path $tempDir) {
        Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# 5. Check and idempotently configure Windows user PATH
$userPath = [System.Environment]::GetEnvironmentVariable("Path", [System.EnvironmentVariableTarget]::User)
if ([string]::IsNullOrWhiteSpace($userPath)) {
    $userPath = ""
}

$pathParts = $userPath.Split(';', [System.StringSplitOptions]::RemoveEmptyEntries)
$isAlreadyInUserPath = $false
foreach ($part in $pathParts) {
    if ($part.TrimEnd('\') -ieq $InstallDir.TrimEnd('\')) {
        $isAlreadyInUserPath = $true
        break
    }
}

if (-not $isAlreadyInUserPath) {
    $newUserPath = if ([string]::IsNullOrWhiteSpace($userPath)) { $InstallDir } else { "$userPath;$InstallDir" }
    [System.Environment]::SetEnvironmentVariable("Path", $newUserPath, [System.EnvironmentVariableTarget]::User)
    Write-Host (Get-ColdCodeMsg "[ColdCode] Successfully appended $InstallDir to user PATH." "[ColdCode] 已将 $InstallDir 成功追加至当前用户环境变量 PATH。")
} else {
    Write-Host (Get-ColdCodeMsg "[ColdCode] User PATH already contains $InstallDir; no changes needed." "[ColdCode] 用户环境变量 PATH 已包含 $InstallDir，无需重复配置。")
}

# Sync current session PATH
if ($env:Path -notlike "*$InstallDir*") {
    $env:Path = "$InstallDir;$env:Path"
}

# 6. Run coldcode setup to initialize environment
Write-Host (Get-ColdCodeMsg "[ColdCode] Running environment setup (coldcode setup)..." "[ColdCode] 正在执行初始化环境配置 (coldcode setup)...")
try {
    & $targetExe setup
    Write-Host (Get-ColdCodeMsg "[ColdCode] Installation and environment setup completed successfully!" "[ColdCode] 安装与环境初始化成功完成！")
    Write-Host (Get-ColdCodeMsg "[ColdCode] Restart your terminal for PATH changes to take effect." "[ColdCode] 请重启终端以使 PATH 环境变量全面生效。")
} catch {
    Write-Warning (Get-ColdCodeMsg "[ColdCode] Warning: 'coldcode setup' encountered an error: $($_.Exception.Message)" "[ColdCode] 警告: 'coldcode setup' 引导遇到异常: $($_.Exception.Message)")
}
