# Real PDF Bootstrap Demo

This example records a full local run of the `PDF -> extracted text -> LaTeX draft -> compiled PDF` workflow.

## Source PDF

- `D:\workspace\document\resume\法本-王会勇-JAVA开发-深圳.pdf`

## Commands Used

```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\KSG\.codex\skills\resume-latex-workflow\scripts\detect-tex-env.ps1"

powershell -ExecutionPolicy Bypass -File "C:\Users\KSG\.codex\skills\resume-latex-workflow\scripts\extract-pdf-text.ps1" `
  -PdfPath "D:\workspace\document\resume\法本-王会勇-JAVA开发-深圳.pdf" `
  -OutputPath "D:\workspace\document\resume\法本-王会勇-JAVA开发-深圳.extract.txt"

powershell -ExecutionPolicy Bypass -File "C:\Users\KSG\.codex\skills\resume-latex-workflow\scripts\init-latex-resume.ps1" `
  -ProjectRoot "D:\workspace\document\resume\法本-王会勇-JAVA开发-深圳-latex" `
  -SourceTextPath "D:\workspace\document\resume\法本-王会勇-JAVA开发-深圳.extract.txt"

& "C:\Users\KSG\AppData\Local\Programs\MiKTeX\miktex\bin\x64\xelatex.exe" `
  -interaction=nonstopmode -halt-on-error main.tex
```

## Output

- Project root:
  - `D:\workspace\document\resume\法本-王会勇-JAVA开发-深圳-latex`
- Entry file:
  - `D:\workspace\document\resume\法本-王会勇-JAVA开发-深圳-latex\main.tex`
- Compiled PDF:
  - `D:\workspace\document\resume\法本-王会勇-JAVA开发-深圳-latex\main.pdf`

## Notes

- This path is a draft reconstruction, not an exact layout recovery from the original PDF.
- The imported draft block intentionally keeps noisy extracted text so the user can manually clean it into structured sections.
