$ErrorActionPreference='Stop'
$files=Import-Csv results/03-manifest.csv
if($files.Count -ne 18){throw 'Incomplete manifest'}
foreach($item in $files){if((Get-FileHash -LiteralPath $item.path).Hash -ne $item.sha256){throw $item.path}}
Write-Output "18/18 hashes verified."
Rscript code/04_score.R --dry
if($LASTEXITCODE){throw 'development mismatch'}
if(!(Test-Path results/04-snapshot.rds)){
 Rscript code/04_score.R
 if($LASTEXITCODE){throw 'scoring failed'}
}
Rscript code/04_metrics.R
if($LASTEXITCODE){throw 'metrics failed'}
Rscript code/04_check.R
if($LASTEXITCODE){throw 'checks failed'}
Rscript code/04_charts.R
if($LASTEXITCODE){throw 'charts failed'}
