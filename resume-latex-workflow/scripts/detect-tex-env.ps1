param()

$ErrorActionPreference = "Stop"

function Resolve-Compiler {
    param(
        [string]$Name
    )

    $fromPath = Get-Command $Name -ErrorAction SilentlyContinue
    if ($fromPath) {
        return $fromPath.Source
    }

    $fallbacks = @(
        "C:\Users\KSG\AppData\Local\Programs\MiKTeX\miktex\bin\x64\$Name.exe",
        "C:\Program Files\MiKTeX\miktex\bin\x64\$Name.exe",
        "C:\texlive\2025\bin\windows\$Name.exe",
        "C:\texlive\2024\bin\windows\$Name.exe"
    )

    foreach ($path in $fallbacks) {
        if (Test-Path -LiteralPath $path) {
            return $path
        }
    }

    return $null
}

$candidates = @("xelatex", "latexmk", "pdflatex", "tectonic")
$detected = @()

foreach ($name in $candidates) {
    $resolved = Resolve-Compiler -Name $name
    if ($resolved) {
        $detected += [pscustomobject]@{
            name = $name
            path = $resolved
        }
    }
}

$preferred = $null
foreach ($priority in @("xelatex", "latexmk", "tectonic", "pdflatex")) {
    $match = $detected | Where-Object { $_.name -eq $priority } | Select-Object -First 1
    if ($match) {
        $preferred = $match.name
        break
    }
}

[pscustomobject]@{
    available = $null -ne $preferred
    preferredCompiler = $preferred
    detectedCompilers = $detected
} | ConvertTo-Json -Depth 5
