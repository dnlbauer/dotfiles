# Make Windows PowerShell load the profile managed by chezmoi, keeping whatever the
# existing profile does. $PROFILE is looked up here because Documents may be
# redirected, e.g. to OneDrive.
$ErrorActionPreference = 'Stop'

$line = '. "$HOME\.config\powershell\profile.ps1"'
$target = $PROFILE.CurrentUserCurrentHost

if ((Test-Path $target) -and "$(Get-Content $target -Raw)".Contains($line)) { exit 0 }

New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
Add-Content $target "`r`n$line"
Write-Host "Added the chezmoi profile to $target"
