#Requires -Version 5.1
<#
.SYNOPSIS
    Menjalankan seluruh test Pester dengan code coverage untuk Menu.ps1.

.DESCRIPTION
    Dipakai CI untuk mengukur berapa banyak baris Menu.ps1 yang benar-benar
    dilalui test. Laporan ditulis dalam format JaCoCo (XML) sehingga bisa
    diunggah sebagai artifact.

    Membutuhkan Pester 5.1 atau lebih baru (dikonfigurasi lewat
    New-PesterConfiguration). Pester 3.x tetap bisa menjalankan test biasa
    lewat Run-Tests.ps1.

    Kode keluar:
      0 - test lulus dan coverage >= ambang
      1 - ada test gagal atau coverage di bawah ambang
      2 - Pester tidak terpasang / tidak mendukung coverage

.EXAMPLE
    .\tests\Run-Coverage.ps1

.EXAMPLE
    .\tests\Run-Coverage.ps1 -MinimumCoverage 40 -OutputPath .\coverage.xml
#>
[CmdletBinding()]
param(
    [double]$MinimumCoverage = 30,
    [string]$OutputPath = ''
)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
if ($OutputPath -eq '') { $OutputPath = Join-Path $root 'coverage.xml' }
$menuPath = Join-Path $root 'Menu.ps1'
$testsPath = Join-Path $root 'tests'

if (-not (Get-Module -ListAvailable -Name Pester)) {
    Write-Host 'Pester tidak terpasang.' -ForegroundColor Red
    Write-Host 'Install-Module Pester -Scope CurrentUser -Force' -ForegroundColor Yellow
    exit 2
}

Import-Module Pester -Force
$pesterVersion = (Get-Module Pester).Version
Write-Host ('Pester ' + $pesterVersion) -ForegroundColor Cyan
Write-Host ('Target coverage : Menu.ps1 >= {0}%' -f $MinimumCoverage) -ForegroundColor Gray
Write-Host ''

if (-not (Get-Command New-PesterConfiguration -ErrorAction SilentlyContinue)) {
    Write-Host 'Coverage membutuhkan Pester 5.1+ (New-PesterConfiguration).' -ForegroundColor Red
    Write-Host 'Jalankan .\tests\Run-Tests.ps1 untuk test tanpa coverage.' -ForegroundColor Yellow
    exit 2
}

$config = New-PesterConfiguration
$config.Run.Path = @($testsPath)
$config.Run.PassThru = $true
$config.Run.Exit = $false
$config.Output.Verbosity = 'Normal'
$config.CodeCoverage.Enabled = $true
$config.CodeCoverage.Path = @($menuPath)
$config.CodeCoverage.OutputFormat = 'JaCoCo'
$config.CodeCoverage.OutputPath = $OutputPath
$config.CodeCoverage.CoveragePercentTarget = $MinimumCoverage

$result = Invoke-Pester -Configuration $config

Write-Host ''
if ($result.TotalCount -eq 0) {
    Write-Host 'HASIL: GAGAL (tidak ada test yang berjalan)' -ForegroundColor Red
    exit 1
}

if ($result.FailedCount -gt 0) {
    Write-Host ('HASIL: GAGAL ({0} dari {1} test gagal)' -f $result.FailedCount, $result.TotalCount) -ForegroundColor Red
    exit 1
}

$coverage = $null
if ($result.PSObject.Properties.Name -contains 'CodeCoverage' -and $null -ne $result.CodeCoverage) {
    if ($result.CodeCoverage.PSObject.Properties.Name -contains 'CoveragePercent') {
        $coverage = [double]$result.CodeCoverage.CoveragePercent
    }
}

if ($null -eq $coverage) {
    Write-Host 'HASIL: GAGAL (persentase coverage tidak tersedia dari Pester)' -ForegroundColor Red
    exit 2
}

Write-Host ('Coverage Menu.ps1 : {0:N2}% (minimal {1:N2}%)' -f $coverage, $MinimumCoverage) -ForegroundColor Cyan
Write-Host ('Laporan JaCoCo    : ' + $OutputPath) -ForegroundColor Gray

if ($coverage -lt $MinimumCoverage) {
    Write-Host 'HASIL: GAGAL (coverage di bawah ambang)' -ForegroundColor Red
    exit 1
}

Write-Host ('HASIL: LULUS ({0} test, coverage {1:N2}%)' -f $result.PassedCount, $coverage) -ForegroundColor Green
exit 0
