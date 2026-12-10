param(
    [switch]$SkipBuild
)

# Gera o instalador Windows do Organiza (Organiza-Setup-<versão>.exe).
# Requer Inno Setup 6: https://jrsoftware.org/isdl.php

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

$versionLine = Select-String -LiteralPath (Join-Path $projectRoot 'pubspec.yaml') -Pattern '^version:\s*([0-9.]+)'
if (-not $versionLine) { throw 'Não foi possível ler a versão no pubspec.yaml.' }
$version = $versionLine.Matches[0].Groups[1].Value

$isccCandidates = @(
    (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
)
$iscc = $isccCandidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
if (-not $iscc) {
    throw 'Inno Setup 6 não encontrado. Instale em https://jrsoftware.org/isdl.php e execute novamente.'
}

Push-Location $projectRoot
try {
    if (-not $SkipBuild) {
        flutter build windows --release
        if ($LASTEXITCODE -ne 0) { throw "flutter build windows falhou ($LASTEXITCODE)." }
    }

    $sourceDir = Join-Path $projectRoot 'build\windows\x64\runner\Release'
    if (-not (Test-Path -LiteralPath (Join-Path $sourceDir 'organiza.exe'))) {
        throw "Build Windows não encontrada em $sourceDir."
    }

    $outputDir = Join-Path $projectRoot "builds\local\installer-$version"
    New-Item -ItemType Directory -Force -Path $outputDir | Out-Null

    & $iscc "/DAppVersion=$version" "/DSourceDir=$sourceDir" "/DOutputDir=$outputDir" `
        (Join-Path $PSScriptRoot 'installer\Organiza.iss')
    if ($LASTEXITCODE -ne 0) { throw "Inno Setup falhou ($LASTEXITCODE)." }

    Write-Host "Instalador gerado em: $outputDir" -ForegroundColor Green
} finally {
    Pop-Location
}
