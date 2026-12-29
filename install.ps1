#Requires -Version 5.1
<#
.SYNOPSIS
    VODKA（Vodka Continued）一键安装脚本（Windows x64）：下载上游发布包 → 校验 → 解压 → 装齐运行库。

.DESCRIPTION
    本仓库不打包任何游戏文件，只提供自动化脚本与上游原样发布包。
    下载的文件按上游发布的 SHA-256 摘要逐一校验后才写入磁盘。
    默认安装上游当前最新正式版（-Version latest）：每次运行都只从 gtahub 的
    ClemEsBot1/vodka-continued 发布页取最新 tag，再下载该 tag 下的发布包并校验摘要；
    也可用 -Version 锁定某个版本（写完整 tag 如 vodka-continued-1.1.3，或只写 1.1.3）。
    装完会写启动器初始配置：界面语言（默认中文）、本体路径，以及把 Data / Cache 目录
    指向安装目录下的 data\ 与 cache\（默认行为，可用 -KeepDefaultDataDirs 关掉）；
    游戏目录一律留空，由用户首次启动时自己添加。

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\install.ps1
    # 自动装上游最新正式版；不给 -InstallDir 时自动选 C 盘以外剩余空间最大的磁盘，装到 <盘符>:\VODKA

.EXAMPLE
    # 锁定某个版本（不想被自动升级时）
    .\install.ps1 -Version vodka-continued-1.1.3

.EXAMPLE
    # 指定目录 + 指定运行库 GitHub 镜像 + 本机有 TLS 拦截（如 Watt Toolkit）时加 -Insecure
    .\install.ps1 -InstallDir 'D:\Games\VODKA' -Mirror 'https://ghproxy.net/' -Insecure

.EXAMPLE
    # 想让用户重新挑游戏目录 / 换界面语言（-ResetGameDir 会清空已记住的 gameDir）
    .\install.ps1 -ResetGameDir -LauncherLanguage zh-CN

.EXAMPLE
    # 数据与缓存仍留在系统默认位置（不放进安装目录）
    .\install.ps1 -KeepDefaultDataDirs

.NOTES
    Vodka Continued 是 skuza 原 VODKA 停止后的社区续作（GPL-3.0-or-later）；
    本脚本的下载来源是 gtahub 上的官方仓库
    https://git.gtahub.st/ClemEsBot1/vodka-continued/releases
    本脚本仅为安装器，与上述项目均无隶属关系。
#>
[CmdletBinding()]
param(
    [string]$InstallDir,
    [string]$Version = 'latest',
    [string]$Mirror,
    [ValidateSet('D3D12', 'DLSS', 'DLSSRR', 'DLSSLATEWARP', 'DLSSINT8', 'Streamline', 'MFG', 'FSR', 'XeSS', 'SDL3')]
    [string[]]$Components = @('D3D12', 'DLSS', 'DLSSRR', 'DLSSLATEWARP', 'Streamline', 'MFG', 'FSR', 'XeSS', 'SDL3'),
    [switch]$SkipRuntimes,
    [switch]$Full,
    [switch]$Insecure,
    [switch]$KeepArchive,
    [string]$LauncherLanguage = 'zh-CN',
    [switch]$SkipLauncherConfig,
    [switch]$ResetGameDir,
    [switch]$KeepDefaultDataDirs
)

if ($Full -and $Components -notcontains 'DLSSINT8') { $Components = $Components + 'DLSSINT8' }

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$UpstreamHost = 'https://git.gtahub.st'
$UpstreamRepo = 'ClemEsBot1/vodka-continued'
$UpstreamReleases = "$UpstreamHost/$UpstreamRepo/releases"          # 发布页：/releases，资产：/releases/download/<tag>/<文件名>
$UpstreamApi = "$UpstreamHost/api/v1/repos/$UpstreamRepo"
$AssetName = 'vodka-continued-win64.zip'                            # 上游发布包文件名
$ExeName = 'vodka-continued.exe'                                    # 解压后应存在的本体
$LauncherExeName = 'vodka-continued-launcher.exe'
$TagPrefix = 'vodka-continued-'                                     # 上游 tag 形如 vodka-continued-1.1.3
# 该站点由 Cloudflare 防护，UA 像 curl 的请求会被直接掐断（Empty reply / 52），必须带浏览器 UA
$UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
$SelfRawBase = 'https://raw.githubusercontent.com/P78RMN4/vodka-installer/master/tools'
$MirrorCandidates = @('https://ghproxy.net/', 'https://gh-proxy.com/', 'https://ghfast.top/', '')
$MirrorProbeUrl = 'https://github.com/NVIDIA/DLSS/raw/9981c6350dc58c0ce21f024fd65e31e851c31689/README.md'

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
$CurlTlsArgs = @()
if (-not $curl) { Write-Warn '未找到 curl.exe，改用 Invoke-WebRequest（慢一些）。' }
elseif (-not $Insecure) {
    $curlVer = (& $curl.Source --version 2>$null | Select-Object -First 1)
    if ($curlVer -match 'Schannel') {
        # Windows 内置 curl 使用 Schannel，部分网络环境查不到证书吊销列表（exit 35）会直接失败；
        # 这里只跳过吊销检查，证书链校验与文件 SHA-256 校验照常进行。
        $CurlTlsArgs = @('--ssl-no-revoke')
    }
}

function Invoke-Download {
    param([string]$Url, [string]$OutFile, [int]$TimeoutSec = 3600)
    if ($curl) {
        $curlArgs = @('-L', '--fail', '--silent', '--show-error', '--retry', '5', '--retry-delay', '2', '--retry-all-errors',
            '-A', $UserAgent, '--max-time', $TimeoutSec, '-C', '-', '-o', $OutFile, $Url)
        if ($CurlTlsArgs.Count -gt 0) { $curlArgs = $CurlTlsArgs + $curlArgs }
        if ($Insecure) { $curlArgs = @('-k') + $curlArgs }
        & $curl.Source @curlArgs
        if ($LASTEXITCODE -eq 35 -and -not $Insecure) {
            # Windows Schannel 在无法联网查吊销列表（CRYPT_E_REVOCATION_OFFLINE）时会直接失败；
            # 只关掉吊销检查重试一次，证书链与后面的 SHA-256 校验照常进行。
            Write-Warn '证书吊销列表无法联网校验（curl exit 35），改用 --ssl-no-revoke 重试一次（仍校验证书链与 SHA-256）。'
            $curlArgs = @('--ssl-no-revoke', '-L', '--fail', '--silent', '--show-error', '--retry', '5', '--retry-delay', '2', '--retry-all-errors',
                '-A', $UserAgent, '--max-time', $TimeoutSec, '-C', '-', '-o', $OutFile, $Url)
            & $curl.Source @curlArgs
        }
        if ($LASTEXITCODE -ne 0) { throw "下载失败：$Url (curl exit $LASTEXITCODE)" }
    }
    else {
        $old = [Net.ServicePointManager]::SecurityProtocol
        try {
            [Net.ServicePointManager]::SecurityProtocol = $old -bor [Net.SecurityProtocolType]::Tls12
            if ($Insecure) { Write-Warn '未装 curl 时无法跳过证书校验，请先安装 curl 或信任本地代理根证书。' }
            Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing -UserAgent $UserAgent -TimeoutSec $TimeoutSec
        }
        finally { [Net.ServicePointManager]::SecurityProtocol = $old }
    }
}

# ---------- 解析版本与下载通道 ----------
# 下载来源只有一个：https://git.gtahub.st/ClemEsBot1/vodka-continued/releases
#   最新 tag：GET /api/v1/repos/ClemEsBot1/vodka-continued/releases/latest → tag_name
#             （兜底：解析 /releases 页面里第一个 /releases/tag/<tag>）
#   文件：    /releases/download/<tag>/vodka-continued-win64.zip 与同目录 SHA256SUMS.txt
function Get-RemoteFinalUrl {
    param([string]$Url, [int]$TimeoutSec = 30)
    if ($curl) {
        $probe = Join-Path $env:TEMP ('vodka-probe-' + [guid]::NewGuid().ToString('N'))
        $curlArgs = @('-s', '--location', '--fail', '-A', $UserAgent, '--max-time', $TimeoutSec, '--output', $probe, '--write-out', '%{url_effective}', $Url)
        if ($CurlTlsArgs.Count -gt 0) { $curlArgs = $CurlTlsArgs + $curlArgs }
        if ($Insecure) { $curlArgs = @('-k') + $curlArgs }
        try {
            $eff = & $curl.Source @curlArgs
            if ($LASTEXITCODE -eq 35 -and -not $Insecure) {
                $curlArgs = @('--ssl-no-revoke', '-s', '--location', '--fail', '-A', $UserAgent, '--max-time', $TimeoutSec, '--output', $probe, '--write-out', '%{url_effective}', $Url)
                $eff = & $curl.Source @curlArgs
            }
            if ($LASTEXITCODE -ne 0) { return $null }
            return ($eff | Select-Object -Last 1)
        }
        catch { return $null }
        finally { Remove-Item $probe -Force -ErrorAction SilentlyContinue }
    }
    else {
        $old = [Net.ServicePointManager]::SecurityProtocol
        try {
            [Net.ServicePointManager]::SecurityProtocol = $old -bor [Net.SecurityProtocolType]::Tls12
            $resp = Invoke-WebRequest -Uri $Url -UseBasicParsing -UserAgent $UserAgent -MaximumRedirection 10 -TimeoutSec $TimeoutSec
            return $resp.BaseResponse.ResponseUri.AbsoluteUri
        }
        catch { return $null }
        finally { [Net.ServicePointManager]::SecurityProtocol = $old }
    }
}

function Get-LatestUpstreamTag {
    # 1) 先走 Gitea API（最准，直接给 tag_name）
    try {
        $j = Invoke-RestMethod -Uri "$UpstreamApi/releases/latest" -UserAgent $UserAgent -TimeoutSec 40 -ErrorAction Stop
        if ($j -and $j.tag_name) { return [string]$j.tag_name }
    }
    catch { Write-Warn ('API 解析失败：' + $_.Exception.Message) }

    # 2) 兜底：解析发布页 HTML 里第一个 /releases/tag/<tag>（页面按时间倒序，第一条就是最新）
    try {
        $resp = Invoke-WebRequest -Uri $UpstreamReleases -UseBasicParsing -UserAgent $UserAgent -TimeoutSec 40 -ErrorAction Stop
        $m = [regex]::Matches($resp.Content, '/releases/tag/([^"''<>\s&?]+)')
        foreach ($x in $m) {
            $t = [System.Net.WebUtility]::HtmlDecode($x.Groups[1].Value)
            if ($t -match '^v?\d') { return $t }
        }
    }
    catch { Write-Warn ('发布页解析失败：' + $_.Exception.Message) }
    return $null
}

$BindMirror = $PSBoundParameters.ContainsKey('Mirror') -and $Mirror
$autoVersion = (-not $Version) -or ($Version -eq 'latest')

if ($autoVersion) {
    Write-Step "解析上游最新版本（$UpstreamReleases）"
    $tag = Get-LatestUpstreamTag
    if (-not $tag) { throw "无法从 $UpstreamReleases 取到最新版本号。请检查网络，或用 -Version <tag> 手动指定版本。" }
    $Version = $tag
    Write-Ok "上游最新正式版：$Version（来源：$UpstreamRepo 发布页）"
}

# 版本写法归一：允许写 1.1.3 / v1.1.3 / vodka-continued-1.1.3，统一成上游 tag
$Version = ([string]$Version).Trim()
if ($Version -notmatch ('^' + [regex]::Escape($TagPrefix))) {
    $Version = $TagPrefix + $Version.TrimStart('v', 'V')
}
$ShortVersion = $Version.Substring($TagPrefix.Length)   # 例如 1.1.3（用于仓库内置包文件名）

function Resolve-Mirror {
    # 该镜像只用于运行库的 GitHub 下载（dlss / Streamline / FSR / XeSS 等），VODKA 本体走 gtahub 发布页
    foreach ($m in $MirrorCandidates) {
        try {
            $probe = Join-Path $env:TEMP ('vodka-probe-' + [guid]::NewGuid().ToString('N'))
            $null = Invoke-Download -Url ($m + $MirrorProbeUrl) -OutFile $probe -TimeoutSec 25
            $ok = (Test-Path $probe) -and ((Get-Item $probe).Length -gt 10)
            Remove-Item $probe -Force -ErrorAction SilentlyContinue
            if ($ok) { return $m }
        }
        catch { continue }
    }
    throw '所有运行库镜像通道都不可用。请检查网络，或用 -Mirror 指定可用镜像。'
}

Write-Step '选择下载通道'
$BaseUrl = "$UpstreamReleases/download/$Version"
try {
    $probe = Join-Path $env:TEMP ('vodka-probe-' + [guid]::NewGuid().ToString('N'))
    $null = Invoke-Download -Url "$BaseUrl/SHA256SUMS.txt" -OutFile $probe -TimeoutSec 60
    $ok = (Test-Path $probe) -and ((Get-Item $probe).Length -gt 10)
    Remove-Item $probe -Force -ErrorAction SilentlyContinue
    if (-not $ok) { throw '摘要清单为空' }
}
catch {
    throw "下载来源 $UpstreamReleases 没有找到 $Version 的发布文件（$($_.Exception.Message)）。请检查网络或版本号。"
}
$officialLabel = "$UpstreamRepo 发布页（gtahub）"
Write-Ok "来源：$officialLabel，目标版本：$Version"
Write-Ok "发布包地址：$BaseUrl/$AssetName"
if ($BindMirror) { $mirror = $Mirror }
elseif ($SkipRuntimes) { $mirror = '' }
else { $mirror = Resolve-Mirror }
$mirrorLabel = if ($mirror) { $mirror } else { '直连 GitHub' }
Write-Ok "运行库 GitHub 下载通道：$mirrorLabel"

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
$archive = Join-Path $InstallDir $AssetName
$sums = Join-Path $InstallDir 'SHA256SUMS.txt'

Write-Step "下载 VODKA（Vodka Continued）$Version"
# 摘要清单每次都重新拉取：目录里可能留着旧版本的 SHA256SUMS.txt，沿用会导致对不上。
# 先删再下（不能用断点续传：新旧清单可能恰好同长度，curl -C - 会以为已下完而跳过）
Remove-Item $sums -Force -ErrorAction SilentlyContinue

function Get-ExpectedHash {
    param([string]$SumFile)
    if (-not (Test-Path -LiteralPath $SumFile)) { return $null }
    $line = Get-Content -LiteralPath $SumFile | Select-String -Pattern ([regex]::Escape($AssetName)) | Select-Object -First 1
    if (-not $line) {
        # 兼容仓库内置清单里带版本号的文件名（vodka-continued-win64-1.1.3.zip）
        $line = Get-Content -LiteralPath $SumFile | Select-String -Pattern 'vodka-continued-win64[^\s]*\.zip' | Select-Object -First 1
    }
    if (-not $line) { return $null }
    return (($line.Line -split '\s+')[0]).ToUpper()
}

# 摘要来源：上游发布页优先；上游清单拿不到时，用仓库内置 packages\SHA256SUMS.txt
$expected = $null
try {
    Invoke-Download -Url "$BaseUrl/SHA256SUMS.txt" -OutFile $sums -TimeoutSec 120
    $expected = Get-ExpectedHash $sums
    if ($expected) { Write-Ok '已取得上游 SHA256SUMS.txt' }
}
catch {
    Write-Warn ('上游摘要清单下载失败：' + $_.Exception.Message)
}
if (-not $expected -and $PSScriptRoot) {
    $localSums = Join-Path $PSScriptRoot 'packages\SHA256SUMS.txt'
    if (Test-Path -LiteralPath $localSums) {
        Copy-Item -LiteralPath $localSums -Destination $sums -Force
        $expected = Get-ExpectedHash $sums
        if ($expected) { Write-Ok '已改用仓库内置 packages\SHA256SUMS.txt' }
    }
}
if (-not $expected) { throw "拿不到 $AssetName 的 SHA-256 摘要（上游清单与仓库内置清单都不可用），为安全起见中止。" }

# 发布包候选来源（按顺序试，任何一步校验通过即用）：
#   1) 仓库内置 packages\vodka-continued-win64-<短版本>.zip（克隆仓库时存在，免下载）
#   2) 仓库 master 上的同名内置包（iwr | iex 场景，走运行库镜像通道加速）
#   3) 上游发布页 /releases/download/<tag>/vodka-continued-win64.zip
$repoRawBase = 'https://raw.githubusercontent.com/P78RMN4/vodka-installer/master/packages'
$localPkg = $null
if ($PSScriptRoot) {
    $cand = Join-Path $PSScriptRoot ('packages\vodka-continued-win64-' + $ShortVersion + '.zip')
    if (Test-Path -LiteralPath $cand) { $localPkg = $cand }
}

$archiveOk = $false
if (Test-Path $archive) {
    $current = (Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash
    if ($current -eq $expected) { $archiveOk = $true; Write-Ok '发现已下载的同版本发布包，跳过重复下载' }
    else {
        # 旧版本残留或上次没下完的包：删掉重下（升级到新版本时必然走这里）
        Remove-Item $archive -Force -ErrorAction SilentlyContinue
    }
}

if (-not $archiveOk) {
    if ($localPkg) {
        Write-Ok ('使用仓库内置安装包：' + (Split-Path $localPkg -Leaf))
        Copy-Item -LiteralPath $localPkg -Destination $archive -Force
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash -eq $expected) { $archiveOk = $true }
        else { Write-Warn '仓库内置包与摘要不符，丢弃并改走上游下载'; Remove-Item $archive -Force -ErrorAction SilentlyContinue }
    }
}

if (-not $archiveOk) {
    # 上游发布页（首选下载源，含 302 → lucia.st）
    try {
        Invoke-Download -Url "$BaseUrl/$AssetName" -OutFile $archive -TimeoutSec 900
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash -eq $expected) { $archiveOk = $true }
        else {
            Write-Warn '上游发布页的包与摘要不符，丢弃'
            Remove-Item $archive -Force -ErrorAction SilentlyContinue
        }
    }
    catch {
        Write-Warn ('上游发布页下载失败：' + $_.Exception.Message)
    }
}

if (-not $archiveOk) {
    # 最后兜底：仓库 master 上的同名内置包（适合上游站被墙/换证时；走运行库镜像通道加速）
    $rawUrl = "$repoRawBase/vodka-continued-win64-$ShortVersion.zip"
    $rawCandidates = @()
    if ($mirror) { $rawCandidates += ($mirror + $rawUrl) }
    $rawCandidates += $rawUrl
    foreach ($c in $rawCandidates) {
        try {
            Invoke-Download -Url $c -OutFile $archive -TimeoutSec 900
            if ((Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash -eq $expected) {
                $archiveOk = $true; Write-Ok ('已从仓库内置包获取：' + $c); break
            }
            Write-Warn '仓库内置包校验不符'
        }
        catch { Write-Warn ('仓库内置包不可用：' + $_.Exception.Message) }
        Remove-Item $archive -Force -ErrorAction SilentlyContinue
    }
}
if (-not $archiveOk) {
    throw "拿不到可校验的发布包：上游发布页与仓库内置包都失败或摘要不符（期望 $expected）。请检查网络后重试。"
}
$actual = (Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash
if ($actual -ne $expected) {
    Remove-Item $archive -Force -ErrorAction SilentlyContinue
    throw "发布包校验失败：`n  期望 $expected`n  实际 $actual"
}
Write-Ok "SHA-256 校验通过 $actual"

Write-Step "解压到 $InstallDir"
Expand-Archive -LiteralPath $archive -DestinationPath $InstallDir -Force
if (-not (Test-Path (Join-Path $InstallDir $ExeName))) { throw "解压后找不到 $ExeName。" }
Write-Ok "$ExeName / $LauncherExeName 就位"

# 旧版 VODKA 的可执行文件名是 vodka.exe / vodka-launcher.exe；官方升级说明要求删掉它们，
# 避免误点到旧程序或第三方工具盯错进程（数据、mods、运行库都不受影响）。
foreach ($oldName in @('vodka.exe', 'vodka-launcher.exe')) {
    $oldPath = Join-Path $InstallDir $oldName
    if (Test-Path -LiteralPath $oldPath) {
        try {
            Remove-Item -LiteralPath $oldPath -Force -ErrorAction Stop
            Write-Ok "已清理旧版程序：$oldName"
        }
        catch { Write-Warn "旧版程序 $oldName 删除失败（可能正在运行），请手动删除：$oldPath" }
    }
}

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
            $prefix = if ($mirror) { $mirror } else { '' }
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

# ---------- 启动器初始配置：中文界面 + data/cache 放进安装目录，但绝不代填游戏目录 ----------
function Set-JsonProp {
    param($Object, [string]$Name, $Value)
    if ($Object.PSObject.Properties.Name -contains $Name) { $Object.$Name = $Value }
    else { $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value -Force }
}

if ($KeepDefaultDataDirs) {
    $seedDataDir = ''
    $seedCacheDir = ''
}
else {
    $seedDataDir = Join-Path $InstallDir 'data'
    $seedCacheDir = Join-Path $InstallDir 'cache'
}

if ($SkipLauncherConfig) {
    Write-Warn '已按 -SkipLauncherConfig 跳过启动器配置写入（语言、数据/缓存目录都跟随启动器默认）。'
}
else {
    Write-Step '写入启动器初始配置（中文界面，游戏目录留空）'
    $cfgDir = Join-Path $env:APPDATA 'app.skuza.vodka'
    $cfgPath = Join-Path $cfgDir 'launcher-config.json'
    New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    if (Test-Path $cfgPath) {
        # 已有配置：只改 language / larpExe / dataDir / cacheDir（和按需清空 gameDir），其余字段一律不动
        try { $cfg = Get-Content -LiteralPath $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json }
        catch { throw "现有启动器配置无法解析，请先备份或删除：$cfgPath" }
        Set-JsonProp -Object $cfg -Name 'language' -Value $LauncherLanguage
        if ($cfg.PSObject.Properties.Name -notcontains 'paths' -or -not $cfg.paths) {
            Set-JsonProp -Object $cfg -Name 'paths' -Value ([pscustomobject]@{})
        }
        Set-JsonProp -Object $cfg.paths -Name 'larpExe' -Value (Join-Path $InstallDir $ExeName)
        Set-JsonProp -Object $cfg.paths -Name 'dataDir' -Value $seedDataDir
        Set-JsonProp -Object $cfg.paths -Name 'cacheDir' -Value $seedCacheDir
        if ($ResetGameDir) { Set-JsonProp -Object $cfg.paths -Name 'gameDir' -Value '' }
        [IO.File]::WriteAllText($cfgPath, ($cfg | ConvertTo-Json -Depth 20), $utf8)
        $tail = if ($ResetGameDir) { 'gameDir 已清空' } else { '保留原有游戏目录' }
        Write-Ok "已更新现有配置：language=$LauncherLanguage，larpExe=$ExeName，$tail"
    }
    else {
        $seed = [pscustomobject]@{
            language = $LauncherLanguage
            paths    = [pscustomobject]@{
                gameDir  = ''                                                        # 留空 = 由用户首次启动时手动选择
                larpExe  = (Join-Path $InstallDir $ExeName)                         # 只告诉启动器本体在哪，不涉及游戏
                dataDir  = $seedDataDir                                              # 存档/设置落在安装目录里
                cacheDir = $seedCacheDir                                             # 着色器与管线缓存落在安装目录里
            }
        }
        [IO.File]::WriteAllText($cfgPath, ($seed | ConvertTo-Json -Depth 5), $utf8)
        Write-Ok "已创建配置：language=$LauncherLanguage，gameDir 留空"
    }

    if ($KeepDefaultDataDirs) {
        Write-Ok 'Data / Cache 保持启动器默认位置（%LOCALAPPDATA%\larp\ 及启动器数据目录）'
    }
    else {
        foreach ($d in @($seedDataDir, $seedCacheDir)) {
            New-Item -ItemType Directory -Force -Path $d | Out-Null
        }
        Write-Ok "Data directory：$seedDataDir"
        Write-Ok "Cache directory：$seedCacheDir"
        # 旧位置有数据时只提示，不擅自搬动
        $oldData = Join-Path $cfgDir 'data'
        $oldCache = Join-Path $cfgDir 'cache'
        if ((Test-Path $oldData) -or (Test-Path $oldCache)) {
            Write-Warn '检测到旧位置仍有数据（存档 / 着色器缓存），未自动迁移。需要的话手动搬：'
            if (Test-Path $oldData) { Write-Warn ("    robocopy `"{0}`" `"{1}`" /E /MOVE" -f $oldData, $seedDataDir) }
            if (Test-Path $oldCache) { Write-Warn ("    robocopy `"{0}`" `"{1}`" /E /MOVE" -f $oldCache, $seedCacheDir) }
        }
    }
    Write-Warn '游戏目录不会被写入，请在启动器开始界面里手动选择。'
}

Write-Step '完成'
Write-Host @"
VODKA（Vodka Continued）版本：$Version$(if($autoVersion){'（gtahub 发布页最新正式版）'}else{'（手动指定）'})
下载来源：$UpstreamReleases（$officialLabel）
安装位置：$InstallDir
界面语言：$LauncherLanguage（配置：$env:APPDATA\app.skuza.vodka\launcher-config.json）
数据目录：$(if($KeepDefaultDataDirs){'启动器默认位置'}else{$seedDataDir})
缓存目录：$(if($KeepDefaultDataDirs){'启动器默认位置'}else{$seedCacheDir})
游戏目录：未设置 —— 这次故意不替你填，由你自己在启动器里加。

必须手动做的第一步（别跳过）：
  1. 双击 $InstallDir\$LauncherExeName
     （一定要双击或从该目录启动；从别的目录用命令行拉起会立刻静默退出）
  2. 在开始界面点「选择目录 / 浏览」，指向你自己合法持有的游戏目录
     （该目录里要有 game_scarlett_master.exe）
  3. 选完后跑一遍「电脑检查」，点「应用全部建议」
  4. 回「开始游戏」，RTX 3070 8GB 建议：series-s + upscaler=dlss/quality + frame_generator=dlss/2x

想换界面语言：设置 → 语言；或重跑 install.ps1 加 -LauncherLanguage en-US
想重新选游戏目录：重跑 install.ps1 加 -ResetGameDir（会清空已记住的目录）
想把数据/缓存放回系统默认：重跑 install.ps1 加 -KeepDefaultDataDirs

注意：本仓库与脚本不提供任何游戏文件，也不提供盗版资源。
"@ -ForegroundColor Gray
