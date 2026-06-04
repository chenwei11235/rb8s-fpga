# Publish FPGA tree (G:\RB8S_MAX, excluding host/) to GitHub.
#
#   cd G:\RB8S_MAX\tools
#   ..\host\build\setup_github_auth.ps1   # if needed
#   .\publish_github_fpga.ps1
#
param(
    [string]$RepoName = "rb8s-fpga",
    [switch]$Private
)

$ErrorActionPreference = "Stop"
$Root = Split-Path $PSScriptRoot -Parent
$SshConfigMarker = "# rb8s-fpga github.com over 443"

Set-Location $Root

function Ensure-GithubSshOver443 {
    $SshConfig = Join-Path $env:USERPROFILE ".ssh\config"
    $block = @"

$SshConfigMarker
Host github.com
    HostName ssh.github.com
    Port 443
    User git
    ConnectTimeout 20
"@
    if (Test-Path $SshConfig) {
        $text = Get-Content $SshConfig -Raw -ErrorAction SilentlyContinue
        if ($text -and $text.Contains($SshConfigMarker)) { return }
        Add-Content -Path $SshConfig -Value $block -Encoding utf8
    } else {
        $sshDir = Split-Path $SshConfig -Parent
        if (-not (Test-Path $sshDir)) { New-Item -ItemType Directory -Path $sshDir | Out-Null }
        Set-Content -Path $SshConfig -Value $block.TrimStart() -Encoding utf8
    }
}

function Get-GitSshOver443Command {
    $emptyCfg = Join-Path $env:TEMP "rb8s_fpga_ssh_empty_config"
    if (-not (Test-Path $emptyCfg)) {
        Set-Content -Path $emptyCfg -Value "" -NoNewline
    }
    return "ssh -F `"$emptyCfg`" -o HostName=ssh.github.com -o Port=443 -o User=git -o StrictHostKeyChecking=accept-new"
}

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw "Install GitHub CLI: https://cli.github.com/"
}

$authed = $false
$ErrorActionPreference = "SilentlyContinue"
gh auth status 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) { $authed = $true }
$ErrorActionPreference = "Stop"

if (-not $authed -and -not $env:GH_TOKEN) {
    Write-Host "Run ..\host\build\setup_github_auth.ps1 first (sets GH_TOKEN)." -ForegroundColor Yellow
    exit 1
}

Ensure-GithubSshOver443

$login = gh api user -q .login
if (-not $login) { throw "Cannot read GitHub user (check GH_TOKEN)" }

$visibility = if ($Private) { "private" } else { "public" }

if (-not (Test-Path (Join-Path $Root ".git"))) {
    git init
    git branch -M main
}

$repoExists = $false
$ErrorActionPreference = "SilentlyContinue"
gh repo view "$login/$RepoName" 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) { $repoExists = $true }
$ErrorActionPreference = "Stop"

if (-not $repoExists) {
    Write-Host "Creating repo $login/$RepoName ($visibility)..." -ForegroundColor Cyan
    gh repo create $RepoName --$visibility --description "RB8S MAX FPGA — Vivado 2022.2 KU060 UHD-SDI/HDMI"
    if ($LASTEXITCODE -ne 0) { throw "gh repo create failed" }
}

$sshUrl = "git@github.com:${login}/${RepoName}.git"
$prevEa = $ErrorActionPreference
$ErrorActionPreference = "SilentlyContinue"
$hasOrigin = git remote get-url origin 2>$null
$ErrorActionPreference = $prevEa
if ($hasOrigin) {
    git remote set-url origin $sshUrl
} else {
    git remote add origin $sshUrl
}

Write-Host "Staging FPGA sources (host/ excluded via .gitignore)..." -ForegroundColor Cyan
git add -A
$stat = git diff --cached --stat
Write-Host $stat

$pending = git diff --cached --quiet 2>$null; $hasChanges = ($LASTEXITCODE -ne 0)
if (-not $hasChanges) {
    Write-Host "No staged changes — checking if push needed..." -ForegroundColor Yellow
} else {
    git commit -m "$( @"
Initial FPGA publish: Vivado rb8s_hdmi20 + rb8s_src + src_common.

Excludes Vivado generated dirs, bitstreams, host SDK (rb8s-host), and test media.
"@ )"
}

Write-Host "Pushing to $sshUrl ..." -ForegroundColor Cyan
git branch -M main 2>$null | Out-Null
$env:GIT_SSH_COMMAND = Get-GitSshOver443Command
git push -u origin main 2>&1 | ForEach-Object { Write-Host $_ }
if ($LASTEXITCODE -ne 0) {
    $bundlePath = Join-Path $Root "rb8s-fpga.bundle"
    Write-Host "Push failed — creating offline bundle: $bundlePath" -ForegroundColor Yellow
    git bundle create $bundlePath --all
    exit 1
}

Write-Host ""
Write-Host "OK: https://github.com/$login/$RepoName" -ForegroundColor Green
