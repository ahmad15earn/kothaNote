# Fetch the exact speech engine and on-device ASR model used by KothaNote.
#
# The AAR and model are large binary files, so they are not committed to git.
# Run this once before the first Windows build:
#
#   powershell -ExecutionPolicy Bypass -File scripts\fetch-speech.ps1
#
# Every download is SHA-256 verified. Existing files with the right hash are
# left untouched, so repeated runs are cheap.

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$Root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

$AarUrl = "https://github.com/k2-fsa/sherpa-onnx/releases/download/v2.0.2/sherpa-onnx-2.0.2.aar"
$AarSha256 = "6420cfb86c2ef8462dadd77b2202b7430487bdfb2bc715e9ce2864871209a80e"

# Omnilingual ASR 300M CTC int8 (Meta) — one model for 1600+ languages,
# including Bengali in Bengali script. About 348 MB.
$ModelRepo = "https://huggingface.co/csukuangfj/sherpa-onnx-omnilingual-asr-1600-languages-300M-ctc-int8-2025-11-12/resolve/main"
$ModelUrl = "$ModelRepo/model.int8.onnx"
$ModelSha256 = "e7c4e54ee4c4c47829cc6667d5d00ed8ea7bef1dcfeef0fce766f77752a2726c"
$TokensUrl = "$ModelRepo/tokens.txt"
$TokensSha256 = "a7a044c52cb29cbe8b0dc1953e92cefd4ca16b0ed968177b6beab21f9a7d0b31"

$Aar = Join-Path $Root "app\libs\sherpa-onnx-2.0.2.aar"
$ModelDir = Join-Path $Root "app\src\main\assets\asr"

function Get-Sha256([string]$Path) {
    return (Get-FileHash -Algorithm SHA256 -Path $Path).Hash.ToLowerInvariant()
}

function Test-FileHash([string]$Path, [string]$Expected, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        Write-Host "$Label is missing: $Path" -ForegroundColor Yellow
        return $false
    }
    $actual = Get-Sha256 $Path
    if ($actual -ne $Expected) {
        Write-Host "$Label has the wrong SHA-256." -ForegroundColor Yellow
        Write-Host "  file:     $Path"
        Write-Host "  expected: $Expected"
        Write-Host "  actual:   $actual"
        return $false
    }
    return $true
}

function Assert-FileHash([string]$Path, [string]$Expected, [string]$Label) {
    if (-not (Test-FileHash $Path $Expected $Label)) {
        throw "$Label failed SHA-256 verification."
    }
}

function Get-RemoteFile([string]$Url, [string]$Destination) {
    Write-Host "Downloading $Url"
    Invoke-WebRequest -Uri $Url -OutFile $Destination -UseBasicParsing
}

function Test-Aar {
    return Test-FileHash $Aar $AarSha256 "sherpa-onnx AAR"
}

function Test-Model {
    return (Test-FileHash (Join-Path $ModelDir "model.int8.onnx") $ModelSha256 "Omnilingual model") -and
        (Test-FileHash (Join-Path $ModelDir "tokens.txt") $TokensSha256 "Omnilingual tokens")
}

if ((Test-Aar) -and (Test-Model)) {
    Write-Host "Speech engine and Omnilingual ASR model are already present and verified." -ForegroundColor Green
    exit 0
}

$Temp = Join-Path ([System.IO.Path]::GetTempPath()) ("kotha-speech-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $Temp | Out-Null

try {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Aar) | Out-Null
    New-Item -ItemType Directory -Force -Path $ModelDir | Out-Null

    if (-not (Test-Aar)) {
        $tempAar = Join-Path $Temp "sherpa-onnx-2.0.2.aar"
        Get-RemoteFile $AarUrl $tempAar
        Assert-FileHash $tempAar $AarSha256 "sherpa-onnx AAR"
        Copy-Item -LiteralPath $tempAar -Destination $Aar -Force
        Assert-FileHash $Aar $AarSha256 "sherpa-onnx AAR"
        Write-Host "Installed $Aar"
    }

    $modelTarget = Join-Path $ModelDir "model.int8.onnx"
    if (-not (Test-FileHash $modelTarget $ModelSha256 "Omnilingual model")) {
        $tempModel = Join-Path $Temp "model.int8.onnx"
        Get-RemoteFile $ModelUrl $tempModel
        Assert-FileHash $tempModel $ModelSha256 "Omnilingual model"
        Copy-Item -LiteralPath $tempModel -Destination $modelTarget -Force
        Write-Host "Installed the Omnilingual ASR model in $ModelDir"
    }

    $tokensTarget = Join-Path $ModelDir "tokens.txt"
    if (-not (Test-FileHash $tokensTarget $TokensSha256 "Omnilingual tokens")) {
        $tempTokens = Join-Path $Temp "tokens.txt"
        Get-RemoteFile $TokensUrl $tempTokens
        Assert-FileHash $tempTokens $TokensSha256 "Omnilingual tokens"
        Copy-Item -LiteralPath $tempTokens -Destination $tokensTarget -Force
        Write-Host "Installed the Omnilingual ASR tokens in $ModelDir"
    }

    Write-Host "Speech assets are ready." -ForegroundColor Green
}
finally {
    Remove-Item -LiteralPath $Temp -Recurse -Force -ErrorAction SilentlyContinue
}
