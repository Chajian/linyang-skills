param(
    [Parameter(Mandatory = $true)]
    [string]$PdfPath,
    [string]$OutputPath
)

$ErrorActionPreference = "Stop"
if ($null -ne (Get-Variable -Name PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue)) {
    $PSNativeCommandUseErrorActionPreference = $false
}

if (-not (Test-Path -LiteralPath $PdfPath)) {
    throw "PDF_NOT_FOUND: $PdfPath"
}

if (-not $OutputPath) {
    $OutputPath = [System.IO.Path]::ChangeExtension((Resolve-Path -LiteralPath $PdfPath).Path, ".txt")
}

function Resolve-PdfToText {
    $cmd = Get-Command pdftotext -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }

    $fallbacks = @(
        "C:\Users\KSG\AppData\Local\Programs\MiKTeX\miktex\bin\x64\pdftotext.exe",
        "C:\Program Files\MiKTeX\miktex\bin\x64\pdftotext.exe"
    )

    foreach ($path in $fallbacks) {
        if (Test-Path -LiteralPath $path) {
            return $path
        }
    }

    return $null
}

$pdfToText = Resolve-PdfToText
if ($pdfToText) {
    $stderrPath = Join-Path $env:TEMP ("resume-latex-workflow-pdftotext-{0}.err.txt" -f ([guid]::NewGuid().ToString("N")))
    $stdoutPath = Join-Path $env:TEMP ("resume-latex-workflow-pdftotext-{0}.out.txt" -f ([guid]::NewGuid().ToString("N")))
    $process = Start-Process -FilePath $pdfToText `
        -ArgumentList @("-layout", "--", $PdfPath, $OutputPath) `
        -RedirectStandardError $stderrPath `
        -RedirectStandardOutput $stdoutPath `
        -NoNewWindow `
        -PassThru `
        -Wait

    if ($process.ExitCode -ne 0 -and -not (Test-Path -LiteralPath $OutputPath)) {
        throw "PDF_TEXT_EXTRACTION_FAILED: pdftotext exited with code $($process.ExitCode)"
    }
    if (-not (Test-Path -LiteralPath $OutputPath)) {
        throw "PDF_TEXT_EXTRACTION_FAILED: pdftotext did not create output"
    }

    $stderrText = ""
    if (Test-Path -LiteralPath $stderrPath) {
        $stderrText = Get-Content -LiteralPath $stderrPath -Raw -Encoding UTF8
        try {
            Remove-Item -LiteralPath $stderrPath -Force -ErrorAction Stop
        } catch {
            # Temporary stderr cleanup should not invalidate extraction results.
        }
    }
    if (Test-Path -LiteralPath $stdoutPath) {
        try {
            Remove-Item -LiteralPath $stdoutPath -Force -ErrorAction Stop
        } catch {
        }
    }

    $outputText = Get-Content -LiteralPath $OutputPath -Raw -Encoding UTF8
    if ($stderrText -match 'Syntax Error|Missing language pack|No font in show/space' -or [string]::IsNullOrWhiteSpace($outputText)) {
        throw "PDF_TEXT_EXTRACTION_LOW_CONFIDENCE: pdftotext produced extraction warnings or empty output"
    }

    [pscustomobject]@{
        ok = $true
        method = "pdftotext"
        outputPath = (Resolve-Path -LiteralPath $OutputPath).Path
    } | ConvertTo-Json -Depth 3
    exit 0
}

$pythonCmd = Get-Command py -ErrorAction SilentlyContinue
if ($pythonCmd) {
    $script = @'
import importlib.util
import sys
from pathlib import Path

pdf_path = Path(sys.argv[1])
output_path = Path(sys.argv[2])

def try_pypdf():
    if importlib.util.find_spec("pypdf"):
        from pypdf import PdfReader
        reader = PdfReader(str(pdf_path))
        return "\n\n".join((page.extract_text() or "") for page in reader.pages)
    return None

def try_pypdf2():
    if importlib.util.find_spec("PyPDF2"):
        from PyPDF2 import PdfReader
        reader = PdfReader(str(pdf_path))
        return "\n\n".join((page.extract_text() or "") for page in reader.pages)
    return None

def try_pdfplumber():
    if importlib.util.find_spec("pdfplumber"):
        import pdfplumber
        chunks = []
        with pdfplumber.open(str(pdf_path)) as pdf:
            for page in pdf.pages:
                chunks.append(page.extract_text() or "")
        return "\n\n".join(chunks)
    return None

text = try_pypdf() or try_pypdf2() or try_pdfplumber()
if text is None:
    print("NO_SUPPORTED_PYTHON_PDF_LIBRARY", file=sys.stderr)
    sys.exit(2)

output_path.write_text(text, encoding="utf-8")
print(output_path)
'@

    $tempScript = Join-Path $env:TEMP "resume-latex-workflow-extract.py"
    Set-Content -LiteralPath $tempScript -Value $script -Encoding UTF8

    try {
        & $pythonCmd.Source $tempScript $PdfPath $OutputPath | Out-Null
        if (Test-Path -LiteralPath $OutputPath) {
            [pscustomobject]@{
                ok = $true
                method = "python"
                outputPath = (Resolve-Path -LiteralPath $OutputPath).Path
            } | ConvertTo-Json -Depth 3
            exit 0
        }
    } finally {
        if (Test-Path -LiteralPath $tempScript) {
            Remove-Item -LiteralPath $tempScript -Force
        }
    }
}

throw "PDF_TEXT_EXTRACTION_UNAVAILABLE: no supported local extractor found"
