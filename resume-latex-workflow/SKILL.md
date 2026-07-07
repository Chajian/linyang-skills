---
name: resume-latex-workflow
description: Use when working with a LaTeX resume project, converting a PDF resume into a maintainable LaTeX project, or generating a resume PDF while needing compile-capability detection and safe fallback when TeX is unavailable
---

# Resume LaTeX Workflow

## Overview

Use this skill to handle resume work as a LaTeX project, not as ad-hoc text editing.

Core rule: never claim a resume PDF was generated or verified unless a local compiler actually ran successfully in the current session.

## When to Use

- The user wants to edit an existing LaTeX resume project
- The user wants a PDF built from `.tex` sources
- The user only has a resume PDF and wants a maintainable source project
- The user has resume text/materials and wants a new LaTeX resume project initialized

Do not use this skill when the user explicitly wants a non-LaTeX output such as pure Markdown, HTML, or PPT.

## Workflow

### 1. Detect the current state first

Classify the task into one of these states:

- Existing LaTeX resume project
- PDF-only resume input
- No project, no PDF, new project bootstrap

Signals for an existing LaTeX project:

- `*.tex`
- `resume.cls`
- `Makefile`
- `latexmkrc`
- fonts/assets directories

### 2. Detect compile capability before promising PDF output

Run:

```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\KSG\.codex\skills\resume-latex-workflow\scripts\detect-tex-env.ps1"
```

Interpretation:

- If `available` is `true`, use `preferredCompiler`
- If `available` is `false`, do not claim PDF verification
- If the user asked for a PDF and TeX is unavailable, explicitly say so and continue with source-only delivery unless they want environment setup

### 3. Existing project path

- Inspect the entry `.tex` and supporting files
- Make the requested resume edits
- Compile only after edits are done and only with a detected compiler
- Report exact output path

### 4. PDF-only path

Extract text first:

```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\KSG\.codex\skills\resume-latex-workflow\scripts\extract-pdf-text.ps1" -PdfPath "<resume.pdf>"
```

Then initialize a LaTeX project:

```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\KSG\.codex\skills\resume-latex-workflow\scripts\init-latex-resume.ps1" -ProjectRoot "<target-dir>" -SourceTextPath "<extracted.txt>"
```

Rules:

- Treat PDF recovery as approximate reconstruction, not exact layout reversal
- Preserve extracted information hierarchy when possible
- If extraction quality is weak, keep TODO markers and say which parts need manual correction

### 5. New project path

If the user has no project and no PDF, initialize a minimal LaTeX resume project:

```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\KSG\.codex\skills\resume-latex-workflow\scripts\init-latex-resume.ps1" -ProjectRoot "<target-dir>"
```

Then fill the template with the user’s content.

## Honesty Rules

- No compiler run means no “PDF generated” claim
- No successful text extraction means no “PDF converted successfully” claim
- Low-confidence PDF extraction must be labeled as draft reconstruction
- Source project creation is not the same as output verification

## Helper Scripts

- `scripts/detect-tex-env.ps1`
  Checks for `xelatex`, `latexmk`, `pdflatex`, `tectonic`, including common MiKTeX locations

- `scripts/extract-pdf-text.ps1`
  Extracts text from PDF using local tools. Prefers `pdftotext`, then Python + `pypdf` / `PyPDF2` / `pdfplumber`

- `scripts/init-latex-resume.ps1`
  Creates a minimal LaTeX resume project and optionally injects extracted text into the template

## Output Expectations

When successful, deliver:

- Edited or initialized LaTeX project path
- Entry file path
- PDF path if compiled
- Any manual follow-up needed for low-confidence extracted sections

## Common Mistakes

- Editing resume text without checking whether a LaTeX project already exists
- Claiming PDF success after only generating `.tex`
- Treating PDF extraction as exact recovery
- Initializing an empty project when the user’s PDF could have been turned into an editable draft
