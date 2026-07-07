param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectRoot,
    [string]$SourceTextPath
)

$ErrorActionPreference = "Stop"

function Normalize-SourceText {
    param(
        [string]$Value
    )

    if ([string]::IsNullOrEmpty($Value)) {
        return ""
    }

    $normalized = $Value.Replace([string][char]12, "`r`n`r`n")
    $normalized = [regex]::Replace($normalized, "[\x00-\x08\x0B\x0E-\x1F\x7F]", "")
    $normalized = $normalized -replace "\u00A0", " "
    $normalized = $normalized -replace "\r?\n", "`r`n"
    $normalized = $normalized.Trim()
    $normalized = $normalized -replace "\\begin\{verbatim\}", "[begin-verbatim omitted]"
    $normalized = $normalized -replace "\\end\{verbatim\}", "[end-verbatim omitted]"
    return $normalized
}

function Escape-LatexText {
    param(
        [string]$Value
    )

    if ([string]::IsNullOrEmpty($Value)) {
        return ""
    }

    $builder = [System.Text.StringBuilder]::new()
    foreach ($char in $Value.ToCharArray()) {
        switch ($char) {
            '\' { [void]$builder.Append('\textbackslash{}') }
            '{' { [void]$builder.Append('\{') }
            '}' { [void]$builder.Append('\}') }
            '#' { [void]$builder.Append('\#') }
            '$' { [void]$builder.Append('\$') }
            '%' { [void]$builder.Append('\%') }
            '&' { [void]$builder.Append('\&') }
            '_' { [void]$builder.Append('\_') }
            '^' { [void]$builder.Append('\textasciicircum{}') }
            '~' { [void]$builder.Append('\textasciitilde{}') }
            default { [void]$builder.Append($char) }
        }
    }

    return $builder.ToString()
}

function Get-FirstMatchValue {
    param(
        [string]$Text,
        [string[]]$Patterns
    )

    foreach ($pattern in $Patterns) {
        $match = [regex]::Match($Text, $pattern, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
        if ($match.Success -and $match.Groups.Count -gt 1) {
            $value = ($match.Groups[1].Value -replace '\s+', ' ').Trim()
            $value = $value -replace '^[\uFF1A:\| ]+|[\uFF1A:\| ]+$', ''
            $value = $value -replace '\s{2,}[A-Za-z0-9_/\-]{1,16}$', ''
            $value = $value -replace '\s+[A-Za-z]{0,2}\d{1,3}$', ''
            if (-not [string]::IsNullOrWhiteSpace($value)) {
                return $value
            }
        }
    }

    return $null
}

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$skillRoot = Split-Path -Parent $scriptRoot
$templateRoot = Join-Path $skillRoot "templates\basic"

New-Item -ItemType Directory -Path $ProjectRoot -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $ProjectRoot "assets") -Force | Out-Null

$mainTexPath = Join-Path $ProjectRoot "main.tex"
$readmePath = Join-Path $ProjectRoot "README.md"

Copy-Item -LiteralPath (Join-Path $templateRoot "README.md") -Destination $readmePath -Force

$sourceText = ""
if ($SourceTextPath -and (Test-Path -LiteralPath $SourceTextPath)) {
    $sourceText = Get-Content -LiteralPath $SourceTextPath -Raw -Encoding UTF8
}

$normalizedSource = Normalize-SourceText -Value $sourceText
if ([string]::IsNullOrWhiteSpace($normalizedSource)) {
    $normalizedSource = "TODO: add structured resume content here."
}

$name = Get-FirstMatchValue -Text $normalizedSource -Patterns @(
    '\u59D3\s*\u540D\s*[:\uFF1A]\s*([^\r\n]+?)(?=\s{2,}(?:\u6027\s*\u522B|\u7C4D\s*\u8D2F|\u5DE5\s*\u4F5C\s*\u5E74\s*\u9650|\u6C42\s*\u804C\s*\u5C97\s*\u4F4D|\u7535\s*\u8BDD|\u90AE\s*\u7BB1)|$)',
    '\u59D3\s*\u540D\s*[:\uFF1A]\s*([^\r\n]+)'
)

$role = Get-FirstMatchValue -Text $normalizedSource -Patterns @(
    '\u6C42\s*\u804C\s*\u5C97\s*\u4F4D\s*[:\uFF1A]\s*([^\r\n]+?)(?=\s{2,}(?:\u610F\s*\u5411\s*\u57CE\s*\u5E02|\u671F\s*\u671B\s*\u85AA\s*\u8D44|\u5165\s*\u804C\s*\u65F6\s*\u95F4|\u7535\s*\u8BDD)|$)',
    '\u6C42\s*\u804C\s*\u65B9\s*\u5411\s*[:\uFF1A]\s*([^\r\n]+?)(?=\s{2,}(?:\u610F\s*\u5411\s*\u57CE\s*\u5E02|\u671F\s*\u671B\s*\u85AA\s*\u8D44|\u5165\s*\u804C\s*\u65F6\s*\u95F4|\u7535\s*\u8BDD)|$)',
    '\u5E94\s*\u8058\s*\u5C97\s*\u4F4D\s*[:\uFF1A]\s*([^\r\n]+?)(?=\s{2,}(?:\u610F\s*\u5411\s*\u57CE\s*\u5E02|\u671F\s*\u671B\s*\u85AA\s*\u8D44|\u5165\s*\u804C\s*\u65F6\s*\u95F4|\u7535\s*\u8BDD)|$)',
    '\u6C42\s*\u804C\s*\u5C97\s*\u4F4D\s*[:\uFF1A]\s*([^\r\n]+)',
    '\u6C42\s*\u804C\s*\u65B9\s*\u5411\s*[:\uFF1A]\s*([^\r\n]+)',
    '\u5E94\s*\u8058\s*\u5C97\s*\u4F4D\s*[:\uFF1A]\s*([^\r\n]+)'
)

$city = Get-FirstMatchValue -Text $normalizedSource -Patterns @(
    '\u610F\s*\u5411\s*\u57CE\s*\u5E02\s*[:\uFF1A]\s*([^\r\n]+?)(?=\s{2,}(?:\u671F\s*\u671B\s*\u85AA\s*\u8D44|\u5165\s*\u804C\s*\u65F6\s*\u95F4|\u7535\s*\u8BDD)|$)',
    '\u610F\s*\u5411\s*\u5730\s*\u70B9\s*[:\uFF1A]\s*([^\r\n]+?)(?=\s{2,}(?:\u671F\s*\u671B\s*\u85AA\s*\u8D44|\u5165\s*\u804C\s*\u65F6\s*\u95F4|\u7535\s*\u8BDD)|$)'
)

$phone = Get-FirstMatchValue -Text $normalizedSource -Patterns @(
    '\u7535\s*\u8BDD\s*[:\uFF1A]\s*(1\d{10})',
    '(1\d{10})'
)

$email = Get-FirstMatchValue -Text $normalizedSource -Patterns @(
    '([A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,})'
)

$displayName = Escape-LatexText -Value $(if ($name) { $name } else { "Imported Resume Draft" })
$contactParts = @()
if ($role) {
    $contactParts += Escape-LatexText -Value $role
}
if ($city) {
    $contactParts += Escape-LatexText -Value $city
}
if ($phone) {
    $contactParts += Escape-LatexText -Value $phone
}
if ($email) {
    $displayEmail = Escape-LatexText -Value $email
    $contactParts += "\href{mailto:$email}{$displayEmail}"
}

$contactLine = if ($contactParts.Count -gt 0) {
    $contactParts -join ' \quad | \quad '
} else {
    'TODO: replace with role, city, phone, and email.'
}

$profileText = if ($role -or $city) {
    $parts = @("Draft reconstruction imported from PDF")
    if ($role) {
        $parts += "for $role"
    }
    if ($city) {
        $parts += "targeting $city"
    }
    Escape-LatexText -Value (($parts -join " ") + ". Move verified content from Imported Draft into the sections below.")
} else {
    'TODO: add a 2-3 sentence summary for the target role.'
}

$template = Get-Content -LiteralPath (Join-Path $templateRoot "main.tex") -Raw -Encoding UTF8
$template = $template.Replace("__NAME__", $displayName)
$template = $template.Replace("__CONTACT_LINE__", $contactLine)
$template = $template.Replace("__PROFILE_TEXT__", $profileText)
$template = $template.Replace("__EXTRACTED_TEXT_BLOCK__", $normalizedSource)

Set-Content -LiteralPath $mainTexPath -Value $template -Encoding UTF8

[pscustomobject]@{
    ok = $true
    projectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
    entryFile = (Resolve-Path -LiteralPath $mainTexPath).Path
} | ConvertTo-Json -Depth 3
