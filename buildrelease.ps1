#Requires -Version 7.2
param (
   [string]$sign
)
if ($args.Count) { throw "Unexpected arguments passed: $args" }

$PSNativeCommandUseErrorActionPreference = $true
$ErrorActionPreference = "Stop"

Set-StrictMode -version 2

$startworkinglocation = Get-Location

$initvsdevshell = & "$PSScriptRoot\tools\vswhere.exe" -latest -find **\Launch-VsDevShell.ps1 | select-object -first 1
if ([string]::IsNullOrEmpty($initvsdevshell) -eq $false)
{ 
    & $initvsdevshell
}
else 
{
    Write-Output 'Visual Studio was not found - VS developer shell launch script was not run.'            
}

$requiredexecutables = @("msbuild.exe", "signtool.exe")
foreach ($required in $requiredexecutables)
{
    Write-Host Searching for $required in PATH.
    if ($null -eq (Get-Command "$required" -ErrorAction SilentlyContinue)) 
    { 
        Write-Host "$required not found in PATH. Exiting."
        exit 1
    }
    Write-Host $required found.
}

Set-Location -Path $PSScriptRoot

msbuild.exe PdfScribe.slnx  -t:Rebuild -p:Configuration=Release -r

# sign the installer if -sign was specified
if ($sign -ne "" -and $sign -ne $null)
{
   Remove-Item -LiteralPath "$PSScriptRoot\publish\signed\*" -Force -ErrorAction SilentlyContinue
   Copy-Item "$PSScriptRoot\publish\unsigned\PdfScribe*" -Destination "$PSScriptRoot\publish\signed\" 
   signtool.exe sign /sha1 $sign /t http://time.certum.pl /fd sha256 /v "$PSScriptRoot\publish\signed\*.msi"
   Set-Location -Path "$PSScriptRoot\publish\signed\"
}
else
{
    Set-Location -Path "$PSScriptRoot\publish\unsigned\"
}

# compute hashes of the output
$outputfiles = Get-ChildItem "."
foreach ($outfile in $outputfiles) {
    certutil -hashfile $outfile.Name sha256  | Out-File -Encoding utf8NoBOM  -FilePath "$outfile.sha256"
}

Set-Location -Path $startworkinglocation
