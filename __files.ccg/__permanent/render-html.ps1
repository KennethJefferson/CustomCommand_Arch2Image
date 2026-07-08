#requires -Version 7
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Html,
    [Parameter(Mandatory = $true)][string]$Out,
    [int]$Width = 1280,
    [int]$Scale = 2
)

$ErrorActionPreference = 'Stop'

function Fail([string]$msg, [int]$code = 1) {
    [Console]::Error.WriteLine("render-html: $msg")
    exit $code
}

if (-not (Test-Path -LiteralPath $Html -PathType Leaf)) {
    Fail "input HTML not found: $Html" 2
}
$Html = (Resolve-Path -LiteralPath $Html).Path

$outDir = Split-Path -Parent $Out
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
}

$scriptDir = Split-Path -Parent $PSCommandPath
$worker    = Join-Path $scriptDir '_pw-render.mjs'

function Invoke-Playwright {
    if (-not (Test-Path -LiteralPath $worker)) { return $false }
    $printed = & node $worker --html $Html --out $Out --width $Width --scale $Scale 2>&1
    if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $Out)) {
        return $true
    }
    [Console]::Error.WriteLine("render-html: playwright path failed: $printed")
    return $false
}

if (Invoke-Playwright) {
    Write-Output ((Resolve-Path -LiteralPath $Out).Path)
    exit 0
}

function Find-Browser {
    $candidates = @(
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
    )
    foreach ($c in $candidates) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
    return $null
}

function Invoke-NativeHeadless {
    $browser = Find-Browser
    if (-not $browser) { return $false }
    # Native --screenshot captures a fixed window; pick a tall window so the whole
    # container fits. The PNG is a view aid, so over-tall is acceptable.
    $winH = 4000
    $fileUrl = ([System.Uri]([System.IO.Path]::GetFullPath($Html))).AbsoluteUri
    $browserArgs = @(
        '--headless=new',
        "--screenshot=$Out",
        "--window-size=$Width,$winH",
        "--force-device-scale-factor=$Scale",
        '--hide-scrollbars',
        '--virtual-time-budget=8000',
        '--disable-gpu',
        $fileUrl
    )
    # Chrome/Edge detach when launched via & operator; Start-Process -Wait blocks until done.
    $proc = Start-Process -FilePath $browser -ArgumentList $browserArgs -NoNewWindow -Wait -PassThru
    if (Test-Path -LiteralPath $Out) {
        [Console]::Error.WriteLine("render-html: used native fallback ($([System.IO.Path]::GetFileName($browser))); capture is fixed-window, verify full container present")
        Write-Output ((Resolve-Path -LiteralPath $Out).Path)
        return $true
    }
    return $false
}

if (Invoke-NativeHeadless) { exit 0 }

Fail "all render engines failed (no Playwright worker, no native browser)" 1
