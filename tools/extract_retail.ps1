# Pulls the manifest's "retail:" textures out of a local retail World of Warcraft install with CASCExplorer's
# CascLib.dll, then converts each to TGA with tools/blp2tga.py. Windows PowerShell 5.1 (CascLib is .NET Framework).
# Usage: powershell.exe -File tools\extract_retail.ps1 -Wow "D:\WoW\World of Warcraft" -CascLib "C:\path\CascLib.dll"
param([Parameter(Mandatory)][string]$Wow, [Parameter(Mandatory)][string]$CascLib)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
[void][Reflection.Assembly]::LoadFrom($CascLib)
$storage = [CASCLib.CASCHandler]::OpenStorage([CASCLib.CASCConfig]::LoadLocalStorageConfig($Wow, "wow"), $null)
$storage.Root.SetFlags([CASCLib.LocaleFlags]::enUS, $false)
$tmp = Join-Path ([IO.Path]::GetTempPath()) "bmf-retail"
New-Item -ItemType Directory -Force $tmp | Out-Null
foreach ($line in Get-Content (Join-Path $root "tools\media_manifest.txt")) {
  if ($line -notmatch '^retail:(\d+)/(\S+)\s*->\s*(\S+)') { continue }
  $id, $dst = [int]$Matches[1], (Join-Path $root ("Media\" + $Matches[3]))
  $blp = Join-Path $tmp "$id.blp"
  $in = $storage.OpenFile($id)
  $out = [IO.File]::Create($blp)
  $in.CopyTo($out); $out.Close(); $in.Close()
  New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
  & python (Join-Path $root "tools\blp2tga.py") $blp $dst
  "extracted $id -> $dst"
}
