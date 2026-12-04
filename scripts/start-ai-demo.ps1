param([string]$ResultsDirectory)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$assets = Join-Path $root 'web\clothify-ai'
$local = Join-Path $root '.clothify-demo'
$release = 'clothify-ai-fp32-v1'
$archiveSha256 = '46aced24300bf452601ecb44188e32687584b3d9bff738196597e4e8d24f77c2'
$releaseUrl = "https://github.com/itsghali/Clothify-TP2/releases/download/$release/$release.zip"
$defaultCloudinaryCloud = 'i3tsmkmq'
$defaultCloudinaryPreset = 'clothify_upload'
$hashes = [ordered]@{
    'model.onnx' = '82F31D7B059C6FB6B9C415155818AF4067CF955CDA098BB0D6BC45AF4993EF11'
    'ort\ort.min.js' = 'BE6E560B64C03C99252EEDC0E1989E9E51E44D9F191E7655C9BF011BF9F576C8'
    'ort\ort-wasm-simd-threaded.mjs' = '745EB7C0CE6F18A6AA521971B2877BABC7FFB27EECB58AB3BC6E5EF4692672E8'
    'ort\ort-wasm-simd-threaded.wasm' = '207D02BE4591C156B0A98F024F3D58005B5B04C92274D759FB390338C63559EA'
}

function Test-AiAssets([string]$Directory) {
    $hasher = [System.Security.Cryptography.SHA256]::Create()
    try {
        foreach ($relativePath in $hashes.Keys) {
            $file = Join-Path $Directory $relativePath
            if (!(Test-Path -LiteralPath $file -PathType Leaf)) { return $false }
            $stream = [IO.File]::OpenRead($file)
            try {
                $actual = [BitConverter]::ToString($hasher.ComputeHash($stream)).Replace('-', '')
                if ($actual -ne $hashes[$relativePath]) { return $false }
            } finally {
                $stream.Dispose()
            }
        }
        return $true
    } finally {
        $hasher.Dispose()
    }
}

Push-Location -LiteralPath $root
try {
    $flutter = Get-Command flutter.bat -ErrorAction SilentlyContinue
    if (!$flutter) { throw 'Install Flutter and add flutter\bin to PATH.' }

    if (!$ResultsDirectory) { $ResultsDirectory = $env:CLOTHIFY_BENCHMARK_RESULTS }
    if ($ResultsDirectory) {
        $source = (Resolve-Path -LiteralPath $ResultsDirectory).ProviderPath
        if (!(Test-AiAssets $source)) { throw 'The requested FP32 asset directory failed SHA-256 verification.' }
    } elseif (Test-AiAssets $assets) {
        $source = $assets
    } else {
        $source = Join-Path ([IO.Path]::GetTempPath()) 'clothify-p3-s1\runs\32170-22160-20346\results'
        if (!(Test-AiAssets $source)) {
            $source = Join-Path $local $release
            if (!(Test-AiAssets $source)) {
                $archive = Join-Path $local "$release.zip"
                $download = !(Test-Path -LiteralPath $archive -PathType Leaf)
                if (!$download) {
                    $cachedHash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
                    if ($cachedHash -ne $archiveSha256) {
                        Remove-Item -LiteralPath $archive -Force
                        $download = $true
                    }
                }
                if ($download) {
                    New-Item -ItemType Directory -Path $local -Force | Out-Null
                    Write-Host 'Downloading the verified FP32 bundle from the public GitHub release...'
                    Invoke-WebRequest -Uri $releaseUrl -OutFile $archive -UseBasicParsing
                }
                $downloadedHash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
                if ($downloadedHash -ne $archiveSha256) {
                    throw 'The FP32 bundle failed archive SHA-256 verification.'
                }
                Expand-Archive -LiteralPath $archive -DestinationPath $source -Force
                if (!(Test-AiAssets $source)) {
                    throw "The extracted FP32 files failed SHA-256 verification. Replace the cached archive at $archive."
                }
            }
        }
    }

    if ($source -ine $assets) {
        New-Item -ItemType Directory -Path (Join-Path $assets 'ort') -Force | Out-Null
        foreach ($relativePath in $hashes.Keys) {
            Copy-Item -LiteralPath (Join-Path $source $relativePath) -Destination (Join-Path $assets $relativePath) -Force
        }
    }

    $cloud = $env:CLOUDINARY_CLOUD_NAME
    $preset = $env:CLOUDINARY_UPLOAD_PRESET
    if (!$cloud) { $cloud = $defaultCloudinaryCloud }
    if (!$preset) { $preset = $defaultCloudinaryPreset }
    if ($cloud -notmatch '^[A-Za-z0-9_-]+$' -or $preset -notmatch '^[A-Za-z0-9_.-]+$') {
        throw 'The Cloudinary client configuration is invalid.'
    }

    & $flutter.Source run -d chrome "--dart-define=CLOUDINARY_CLOUD_NAME=$cloud" "--dart-define=CLOUDINARY_UPLOAD_PRESET=$preset"
    exit $LASTEXITCODE
} catch {
    Write-Error $_ -ErrorAction Continue
    exit 1
} finally {
    Pop-Location
}
