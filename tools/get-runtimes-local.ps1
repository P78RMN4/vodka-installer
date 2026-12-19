#Requires -Version 5.1
<#
.SYNOPSIS
    在“直连 GitHub 不通 / 被本地代理重签证书”的机器上安装 VODKA 运行库。

.DESCRIPTION
    做法：优先取目标目录里刚解压出来的官方脚本（<Destination>\scripts\get-runtimes.ps1，
    与当前安装的 VODKA 版本严格配套），没有时才退回本仓库随附的副本；
    把官方脚本复制到临时文件，插入两处无副作用改动后执行
      · 下载地址前加镜像前缀（-Mirror，可留空表示直连）
      · 需要时给 curl 加 -k（-Insecure，仅在本地代理重签证书导致吊销校验失败时使用）
    关键的 SHA-256 摘要与 Authenticode 签名校验流程完全沿用上游脚本，不做任何放宽。

.EXAMPLE
    .\get-runtimes-local.ps1 -Destination E:\VODKA -Mirror https://ghproxy.net/ -Insecure
#>
[CmdletBinding()]
param(
    [ValidateSet('D3D12', 'DLSS', 'DLSSRR', 'DLSSLATEWARP', 'DLSSINT8', 'Streamline', 'MFG', 'FSR', 'XeSS', 'SDL3')]
    [string[]]$Components = @('D3D12', 'DLSS', 'DLSSRR', 'DLSSLATEWARP', 'Streamline', 'MFG', 'FSR', 'XeSS', 'SDL3'),
    [string]$Mirror = 'https://ghproxy.net/',
    [string]$Destination = (Join-Path $PSScriptRoot '..'),
    [switch]$Insecure
)

$ErrorActionPreference = 'Stop'
$releaseScript = if ($Destination) { Join-Path $Destination 'scripts\get-runtimes.ps1' } else { $null }
if ($releaseScript -and (Test-Path -LiteralPath $releaseScript)) {
    $original = $releaseScript
    Write-Host "使用发行包自带的运行库脚本：$original"
}
else {
    $original = Join-Path $PSScriptRoot 'get-runtimes.ps1'
}
if (-not (Test-Path -LiteralPath $original)) { throw "缺少上游运行库脚本（$original）" }

$text = Get-Content -LiteralPath $original -Raw
$curlLine = '& $curl.Source --location --fail --silent --show-error --retry 2 --proto ''=https'' --proto-redir ''=https'' --output $Path $Uri'
if (-not $text.Contains($curlLine)) { throw '上游脚本的下载行已变化，请更新本包装脚本的替换规则。' }

$insecureFlag = if ($Insecure) { '-k ' } else { '' }
$newCurlLine = "& `$curl.Source $($insecureFlag)--location --fail --silent --show-error --retry 5 --retry-delay 2 --retry-all-errors --proto '=https' --proto-redir '=https' --output `$Path (Get-RuntimeUrl `$Uri)"
$patched = $text.Replace($curlLine, $newCurlLine)

$anchor = '$Destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)'
if (-not $patched.Contains($anchor)) { throw '上游脚本的路径处理行已变化，请更新本包装脚本。' }
$escapedMirror = $Mirror -replace "'", "''"
$helper = @"
`$MirrorPrefix = '$escapedMirror'
function Get-RuntimeUrl([string]`$Url) {
    # 镜像只加速 GitHub 域，其他上游（如 api.nuget.org）直连
    if (`$MirrorPrefix -and `$Url -match '^https://(github\.com|raw\.githubusercontent\.com|objects\.githubusercontent\.com|codeload\.github\.com)/') {
        return `$MirrorPrefix + `$Url
    }
    return `$Url
}
"@
$patched = $patched.Replace($anchor, $anchor + "`n" + $helper)

$temp = Join-Path $env:TEMP ('get-runtimes-patched-' + [guid]::NewGuid().ToString('N') + '.ps1')
Set-Content -LiteralPath $temp -Value $patched -Encoding UTF8
try {
    & $temp -Destination $Destination -Components $Components
}
finally {
    Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
}
