#requires -Version 5.1
param([string]$OutputDirectory)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
. (Join-Path $projectRoot 'lib/FileUtils.ps1')
if (-not $OutputDirectory) {
    $OutputDirectory = Join-Path $projectRoot ('Generated/Resubmission_' + (Get-Date -Format 'yyyyMMdd'))
}
$outputPath = Resolve-ProjectPath $OutputDirectory $projectRoot
Assert-SafeChildPath $outputPath (Join-Path $projectRoot 'Generated')
if (Test-Path -LiteralPath $outputPath) { throw "Output already exists; choose a new folder: $outputPath" }

$files = @('PortfolioPipeline.ps1', 'requirements.txt', 'config.psd1', 'lib/BuildUtils.ps1', 'lib/ConfigAssert.ps1', 'lib/FileUtils.ps1', 'lib/PipelineTasks.ps1', 'lib/download_file.py')
foreach ($relative in $files) {
    if (-not (Test-Path -LiteralPath (Join-Path $projectRoot $relative) -PathType Leaf)) { throw "Missing source: $relative" }
}
New-Item -ItemType Directory -Path $outputPath -Force | Out-Null
$review = New-Object System.Text.StringBuilder
[void]$review.AppendLine('PortfolioPipeline - source code for review')
[void]$review.AppendLine('The executable PowerShell entry point is PortfolioPipeline.ps1.')
[void]$review.AppendLine('This TXT contains the exact sources of the eight submitted files.')
[void]$review.AppendLine('It is a review copy only; run the PS1 file, not this TXT.')
[void]$review.AppendLine('No archive, authentication JSON, generated portfolio or test data is included.')
foreach ($relative in $files) {
    $source = Join-Path $projectRoot $relative
    $destination = Join-Path $outputPath (Split-Path $relative -Leaf)
    Copy-Item -LiteralPath $source -Destination $destination
    if ((Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash) { throw "Copy verification failed: $relative" }
    [void]$review.AppendLine()
    [void]$review.AppendLine(('===== FILE: {0} =====' -f (Split-Path $relative -Leaf)))
    [void]$review.AppendLine([IO.File]::ReadAllText($source))
    [void]$review.AppendLine(('===== END FILE: {0} =====' -f (Split-Path $relative -Leaf)))
}
$reviewPath = Join-Path $outputPath 'PortfolioPipeline_source.txt'
[IO.File]::WriteAllText($reviewPath, $review.ToString(), (New-Object System.Text.UTF8Encoding($true)))
$prepared = @(Get-ChildItem -LiteralPath $outputPath -File)
if ($prepared.Count -ne 9) { throw 'Expected eight tool files and one source review TXT.' }
Write-Host "Nine individual submission files prepared: $outputPath"
$prepared | Select-Object Name, Length
