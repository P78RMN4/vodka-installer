#Requires -Version 5.1
<#
.SYNOPSIS
    VODKA 一键安装脚本（Windows x64）：下载官方发布包 → 校验 → 解压 → 装齐运行库。

.DESCRIPTION
    本仓库不打包任何二进制、不包含任何游戏文件，只提供自动化脚本。
    所有文件都从上游官方地址下载，并按上游固定的 SHA-256 摘要逐一校验后才写入磁盘。

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\install.ps1
    # 不给 -InstallDir 时自动选 C 盘以外剩余空间最大的磁盘，装到 <盘符>:\VODKA

.EXAMPLE
    # 指定目录 + 指定镜像 + 本机有 TLS 拦截（如 Watt Toolkit）时加 -Insecure
    .\install.ps1 -InstallDir 'D:\Games\VODKA' -Mirror 'https://ghfast.top/' -Insecure

.NOTES
    GPL-3.0-or-later 的 VODKA 由 skuza 发布：https://github.com/skuza-oss/vodka
    本脚本仅为安装器，与该项目无隶属关系。
#>
[CmdletBinding()]
param(
    [string]$InstallDir,
    [string]$Version = 'v0.5.5',
    [string]$Mirror,
    [ValidateSet('D3D12', 'DLSS', 'DLSSRR', 'DLSSINT8', 'Streamline', 'MFG', 'FSR', 'XeSS', 'SDL3')]
    [string[]]$Components = @('D3D12', 'DLSS', 'DLSSRR', 'Streamline', 'MFG', 'FSR', 'XeSS', 'SDL3'),
    [switch]$SkipRuntimes,
    [switch]$Full,
    [switch]$Insecure,
    [switch]$KeepArchive
)

if ($Full -and $Components -notcontains 'DLSSINT8') { $Components = $Components + 'DLSSINT8' }

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Repo = 'skuza-oss/vodka'
$BaseUrl = "https://github.com/$Repo/releases/download/$Version"
$SelfRawBase = 'https://raw.githubusercontent.com/P78RMN4/vodka-installer/master/tools'
$MirrorCandidates = @('https://ghfast.top/', 'https://ghproxy.net/', 'https://gh-proxy.com/', '')

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg) { Write-Host "    [OK] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "    [!] $msg" -ForegroundColor Yellow }

# ---------- 前置检查 ----------
Write-Step '检查环境'
if (-not [Environment]::Is64BitOperatingSystem) { throw '需要 64 位 Windows。' }
$os = Get-CimInstance Win32_OperatingSystem
Write-Ok ("{0} (build {1})" -f $os.Caption, $os.BuildNumber)
$gpu = Get-CimInstance Win32_VideoController | Where-Object { $_.Name -match 'NVIDIA' } | Select-Object -First 1
if ($gpu) { Write-Ok "NVIDIA GPU: $($gpu.Name) / 驱动 $($gpu.DriverVersion)" }
else { Write-Warn '未检测到 NVIDIA 显卡。上游只支持 NVIDIA RTX（AMD 请用 LarpCity 的 AMD 构建）。' }

$curl = Get-Command curl.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $curl) { Write-Warn '未找到 curl.exe，改用 Invoke-WebRequest（慢一些）。' }

function Invoke-Download {
    param([string]$Url, [string]$OutFile, [int]$TimeoutSec = 3600)
    if ($curl) {
        $curlArgs = @('-L', '--fail', '--silent', '--show-error', '--retry', '5', '--retry-delay', '2', '--retry-all-errors',
            '--max-time', $TimeoutSec, '-C', '-', '-o', $OutFile, $Url)
        if ($Insecure) { $curlArgs = @('-k') + $curlArgs }
        & $curl.Source @curlArgs
        if ($LASTEXITCODE -ne 0) { throw "下载失败：$Url (curl exit $LASTEXITCODE)" }
    }
    else {
        $old = [Net.ServicePointManager]::SecurityProtocol
        try {
            [Net.ServicePointManager]::SecurityProtocol = $old -bor [Net.SecurityProtocolType]::Tls12
            if ($Insecure) { Write-Warn '未装 curl 时无法跳过证书校验，请先安装 curl 或信任本地代理根证书。' }
            Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing -TimeoutSec $TimeoutSec
        }
        finally { [Net.ServicePointManager]::SecurityProtocol = $old }
    }
}

# ---------- 选定镜像 ----------
function Resolve-Mirror {
    if ($PSBoundParameters.ContainsKey('Mirror') -and $Mirror) { return $Mirror }
    foreach ($m in $MirrorCandidates) {
        try {
            $probe = Join-Path $env:TEMP ('vodka-probe-' + [guid]::NewGuid().ToString('N'))
            $null = Invoke-Download -Url ($m + "$BaseUrl/SHA256SUMS.txt") -OutFile $probe -TimeoutSec 25
            $ok = (Test-Path $probe) -and ((Get-Item $probe).Length -gt 10)
            Remove-Item $probe -Force -ErrorAction SilentlyContinue
            if ($ok) { return $m }
        }
        catch { continue }
    }
    throw '所有下载通道都不可用。请检查网络，或用 -Mirror 指定可用镜像。'
}

Write-Step '选择下载通道'
$mirror = Resolve-Mirror
$label = if ($mirror) { $mirror } else { '直连 GitHub' }
Write-Ok "使用：$label"

# ---------- 确定安装目录 ----------
function Get-DefaultInstallDir {
    # 默认不装 C 盘：在所有固定磁盘里挑 C 盘以外、剩余空间最大的那个，装到 <盘符>:\VODKA
    $candidates = Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue |
        Where-Object { $_.DeviceID -ne 'C:' -and $_.FreeSpace -gt 20GB } |
        Sort-Object FreeSpace -Descending
    if ($candidates) { return (Join-Path ($candidates[0].DeviceID + '\') 'VODKA') }
    return $null
}

Write-Step '确定安装目录'
$auto = -not $InstallDir
if ($auto) {
    $InstallDir = Get-DefaultInstallDir
    if (-not $InstallDir) {
        Write-Warn '未找到 C 盘以外且剩余空间 >20 GB 的固定磁盘。'
        Write-Warn '请用 -InstallDir 指定路径（如 -InstallDir D:\VODKA），或自行加盘。'
        throw '没有可用的非 C 盘安装位置。'
    }
    Write-Ok "自动选择：$InstallDir"
}
else {
    $InstallDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($InstallDir)
    Write-Ok "指定目录：$InstallDir"
}
$parent = Split-Path -Parent $InstallDir
if ($parent -and -not (Test-Path $parent)) { throw "上级目录不存在：$parent" }
$vol = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$($InstallDir.Substring(0,2))'" -ErrorAction SilentlyContinue
if ($vol) {
    $freeGb = [Math]::Round($vol.FreeSpace / 1GB, 1)
    Write-Ok ("所在磁盘 {0} 剩余 {1} GB" -f $vol.DeviceID, $freeGb)
    if ($freeGb -lt 3) { Write-Warn '剩余空间不足 3 GB，安装运行库可能失败。' }
}

# ---------- 下载发布包 ----------
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
$archive = Join-Path $InstallDir 'vodka-win64.zip'
$sums = Join-Path $InstallDir 'SHA256SUMS.txt'

Write-Step "下载 VODKA $Version"
if (-not (Test-Path $sums)) { Invoke-Download -Url ($mirror + "$BaseUrl/SHA256SUMS.txt") -OutFile $sums }
if (-not (Test-Path $archive) -or (Get-Item $archive).Length -lt 1MB) {
    Invoke-Download -Url ($mirror + "$BaseUrl/vodka-win64.zip") -OutFile $archive
}
$expected = ((Get-Content $sums | Select-String -Pattern 'vodka-win64\.zip' | Select-Object -First 1) -split '\s+')[0]
$actual = (Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash
if (-not $expected) { throw 'SHA256SUMS.txt 里没有 vodka-win64.zip 的摘要。' }
if ($actual -ne $expected.ToUpper()) {
    Remove-Item $archive -Force -ErrorAction SilentlyContinue
    throw "发布包校验失败：`n  期望 $expected`n  实际 $actual"
}
Write-Ok "SHA-256 校验通过 $actual"

Write-Step "解压到 $InstallDir"
Expand-Archive -LiteralPath $archive -DestinationPath $InstallDir -Force
if (-not (Test-Path (Join-Path $InstallDir 'vodka.exe'))) { throw '解压后找不到 vodka.exe。' }
Write-Ok 'vodka.exe / vodka-launcher.exe 就位'

# ---------- 运行库 ----------
if ($SkipRuntimes) {
    Write-Warn '已按 -SkipRuntimes 跳过运行库安装。'
}
else {
    Write-Step '安装并校验运行库'
    $installer = Join-Path $PSScriptRoot 'tools\get-runtimes-local.ps1'
    if (-not (Test-Path $installer)) {
        # 通过 `iwr ... | iex` 运行时没有脚本目录，先把两个 tools 脚本取到临时目录
        Write-Ok '未检测到本地 tools 目录，自动拉取引导脚本'
        $bootRoot = Join-Path $env:TEMP ('vodka-tools-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Force -Path (Join-Path $bootRoot 'tools') | Out-Null
        foreach ($name in @('get-runtimes.ps1', 'get-runtimes-local.ps1')) {
            $prefix = if ($mirror -and $MirrorCandidates.Count -gt 0) { $mirror } else { '' }
            Invoke-Download -Url ($prefix + "$SelfRawBase/$name") -OutFile (Join-Path $bootRoot "tools\$name")
        }
        $installer = Join-Path $bootRoot 'tools\get-runtimes-local.ps1'
    }
    $runtimeArgs = @{ Destination = $InstallDir; Mirror = $mirror; Components = $Components }
    if ($Insecure) { $runtimeArgs['Insecure'] = $true }
    & $installer @runtimeArgs
}

# ---------- 启动器要求的 SDL3 许可文件名修正 ----------
$lic = Join-Path $InstallDir 'LICENSE.txt'
$sdlLic = Join-Path $InstallDir 'sdl3-license.txt'
if (-not (Test-Path $lic) -and (Test-Path $sdlLic)) {
    Copy-Item $sdlLic $lic -Force
    Write-Ok '已生成根目录 LICENSE.txt（SDL3，供启动器校验）'
}

if (-not $KeepArchive) { Remove-Item $archive -Force -ErrorAction SilentlyContinue }

Write-Step '完成'
Write-Host @"
安装位置：$InstallDir

下一步：
  1. 双击 $InstallDir\vodka-launcher.exe
  2. 「游戏与路径」指向你自己合法持有的游戏目录（含 game_scarlett_master.exe）
  3. 首次启动跑一遍「电脑检查」，点「应用全部建议」
  4. 回到「开始游戏」，建议 RTX 3070 8GB：series-s + upscaler=dlss/quality + frame_generator=dlss/2x

注意：本仓库与脚本不提供任何游戏文件，也不提供盗版资源。
"@ -ForegroundColor Gray
