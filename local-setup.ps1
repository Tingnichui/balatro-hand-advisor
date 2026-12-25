param(
  [Parameter(Mandatory=$true)][string]$Game,
  [Parameter(Mandatory=$true)][string]$Loader,
  [string]$Mods = (Join-Path $env:APPDATA 'Balatro\Mods'),
  [switch]$Undo
)
$ErrorActionPreference='Stop'
$Game=(Resolve-Path -LiteralPath $Game).Path
if (!(Test-Path -LiteralPath (Join-Path $Game 'Balatro.exe'))) {throw 'Balatro.exe not found'}
if (Get-Process Balatro -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq (Join-Path $Game 'Balatro.exe') }) {throw 'Exit Balatro first.'}
$dst=Join-Path $Mods 'BalatroHandAdvisor'
$dll=Join-Path $Game 'winmm.dll'
$sha='6F707D32FF022F155584340BFB19CD93205CB47234E8BEC80CCFC747222DFEA2'
$marker=Join-Path $dst '.advisor-installed'
$stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
if ($Undo) {
  if (!(Test-Path -LiteralPath $marker)) {throw 'No local installation marker.'}
  $owns=(Get-Content -LiteralPath $marker -Raw).Trim() -eq 'owns-loader'
  $backup=Join-Path (Split-Path $Mods -Parent) "Advisor-backup-$stamp"
  if (Test-Path -LiteralPath $backup) {throw 'Backup exists.'}
  Move-Item -LiteralPath $dst -Destination $backup
  if ($owns -and (Test-Path -LiteralPath $dll) -and (Get-FileHash -LiteralPath $dll).Hash -eq $sha -and
       !(Get-ChildItem -LiteralPath $Mods -Force | Where-Object { $_.Name -ne 'lovely' })) {
    Rename-Item -LiteralPath $dll -NewName "winmm.dll.advisor-disabled-$stamp"
  }
  Write-Output "Disabled. Backup: $backup"
  return
}
if (Test-Path -LiteralPath $dst) {throw 'Mod already exists. No files overwritten.'}
if (Test-Path -LiteralPath (Join-Path $Game 'version.dll')) {throw 'Check existing version.dll first.'}
if ((Get-FileHash -LiteralPath $Loader).Hash -ne $sha) {throw 'Unexpected Lovely binary.'}
$owns=!(Test-Path -LiteralPath $dll)
if (!$owns -and (Get-FileHash -LiteralPath $dll).Hash -ne $sha) {throw 'Another loader is already installed.'}
$bundle=Join-Path $PSScriptRoot 'BalatroHandAdvisor-0.20.0-alpha.zip'
if (!(Test-Path -LiteralPath $bundle)) {$bundle=Join-Path $PSScriptRoot 'dist\BalatroHandAdvisor-0.20.0-alpha.zip'}
$stage=Join-Path (Split-Path $Mods -Parent) "Advisor-stage-$stamp"
if (Test-Path -LiteralPath $stage) {throw 'Stage already exists.'}
Expand-Archive -LiteralPath $bundle -DestinationPath $stage
$source=Join-Path $stage 'BalatroHandAdvisor'
foreach ($file in 'lovely.toml','advisor.lua') {
  if (!(Test-Path -LiteralPath (Join-Path $source $file))) {throw 'Incomplete release.'}
}
New-Item -ItemType Directory -Path $Mods -Force | Out-Null
if ($owns) {
  [IO.File]::Copy((Resolve-Path -LiteralPath $Loader).Path,$dll,$false)
  'owns-loader' | Set-Content (Join-Path $source '.advisor-installed')
} else {'shared' | Set-Content (Join-Path $source '.advisor-installed')}
[IO.Directory]::Move($source,$dst)
Write-Output "Installed: $dst"
