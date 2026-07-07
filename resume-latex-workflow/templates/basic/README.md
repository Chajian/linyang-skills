# LaTeX Resume Project

## Entry File

- `main.tex`

## Recommended Compiler

- Prefer `xelatex`

## Compile

```powershell
xelatex main.tex
```

If `xelatex` is unavailable on `PATH`, run the detect script first and use the resolved absolute compiler path:

```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\KSG\.codex\skills\resume-latex-workflow\scripts\detect-tex-env.ps1"
```

Only claim PDF success after a real compiler run.

## Editing Notes

- Replace placeholder contact information first
- Move useful text from `Imported Draft` into structured sections
- Remove TODO markers after manual cleanup
