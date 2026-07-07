param()

$ErrorActionPreference = "Stop"

$testRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$skillRoot = Split-Path -Parent $testRoot
$detectScript = Join-Path $skillRoot "scripts\detect-tex-env.ps1"
$extractScript = Join-Path $skillRoot "scripts\extract-pdf-text.ps1"
$initScript = Join-Path $skillRoot "scripts\init-latex-resume.ps1"
$fixtureText = Join-Path $testRoot "fixtures\pdf-text-sample.txt"

$envInfo = powershell -ExecutionPolicy Bypass -File $detectScript | ConvertFrom-Json
if ($null -eq $envInfo) {
    throw "detect-tex-env returned no output"
}

$projectRoot = Join-Path $env:TEMP "resume-latex-workflow-smoke"
if (Test-Path -LiteralPath $projectRoot) {
    Remove-Item -LiteralPath $projectRoot -Recurse -Force
}

$initResult = powershell -ExecutionPolicy Bypass -File $initScript -ProjectRoot $projectRoot -SourceTextPath $fixtureText | ConvertFrom-Json
if (-not $initResult.ok) {
    throw "project initialization failed"
}

$mainTex = Join-Path $projectRoot "main.tex"
$readme = Join-Path $projectRoot "README.md"
if (-not (Test-Path -LiteralPath $mainTex)) {
    throw "missing main.tex"
}
if (-not (Test-Path -LiteralPath $readme)) {
    throw "missing README.md"
}

$mainTexContent = Get-Content -LiteralPath $mainTex -Raw -Encoding UTF8
foreach ($expected in @(
    "demo_agent_resume@example.com",
    "13800138000",
    "d927c723062d8cb21XB_3ty6EFtUwI2-V_uaWOCkl_DSMBFq"
)) {
    if ($mainTexContent -notmatch [regex]::Escape($expected)) {
        throw "main.tex missing expected content: $expected"
    }
}
if ($mainTexContent -match [regex]::Escape("TODO: replace with role, city, phone, and email.")) {
    throw "main.tex still contains placeholder contact line"
}

$preferred = $envInfo.preferredCompiler
if ($preferred -eq "xelatex") {
    $xelatex = ($envInfo.detectedCompilers | Where-Object { $_.name -eq "xelatex" } | Select-Object -First 1).path
    Push-Location $projectRoot
    try {
        & $xelatex -interaction=nonstopmode -halt-on-error "main.tex" | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "xelatex returned exit code $LASTEXITCODE"
        }
        $pdfPath = Join-Path $projectRoot "main.pdf"
        if (-not (Test-Path -LiteralPath $pdfPath)) {
            throw "xelatex run did not produce main.pdf"
        }

        $extractedTextPath = Join-Path $projectRoot "main-extracted.txt"
        powershell -ExecutionPolicy Bypass -File $extractScript -PdfPath $pdfPath -OutputPath $extractedTextPath | Out-Null
        if (-not (Test-Path -LiteralPath $extractedTextPath)) {
            throw "extract-pdf-text did not produce output for compiled template PDF"
        }
    } finally {
        Pop-Location
    }
    Write-Output "SMOKE_OK compiled"
} else {
    if ($envInfo.available) {
        Write-Output "SMOKE_OK source-only available=$($envInfo.preferredCompiler)"
    } else {
        Write-Output "SMOKE_OK source-only no-compiler"
    }
}
