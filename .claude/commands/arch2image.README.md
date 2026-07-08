# /arch2image

Free, local sibling of `/runway-infographic`. Turns a plain-English architecture or
process-flow description into a polished dark-themed **HTML+SVG diagram** using the local
`architecture-diagram` engine (no paid API, zero generation cost).

## Usage

```
/arch2image <describe your architecture or flow>
```

Examples:
- `/arch2image a 3-tier web app with React, Node API, PostgreSQL, Redis, JWT auth`
- `/arch2image AWS serverless: CloudFront, API Gateway, Lambda, DynamoDB, S3, Cognito`
- `/arch2image a CI/CD pipeline flow with build, test, approval gate, and deploy`

## What it does

1. Detects **architecture** vs **flow** mode from your description.
2. Builds a self-editable HTML diagram (dark theme, JetBrains Mono, built-in
   Copy/PNG/PDF export buttons).
3. Renders it headlessly to a throwaway PNG, **looks at the pixels**, and iterates until
   the diagram passes a 4-point quality check (legibility, completeness, layout, style) or
   plateaus.
4. Saves **only the final HTML** to `<PROJECT_ROOT>\__docs\Diagrams\arch_<slug>_<timestamp>.html`
   (the scratch PNG is deleted). Nothing is ever overwritten.

`PROJECT_ROOT` is the parent of the `.claude\commands\` directory holding the running
`arch2image.md` — **not** the current working directory. Run from the global install
(`~\.claude\commands\`) and diagrams land in `~\.claude\__docs\Diagrams\`.

Refine any result with normal chat: "add a load balancer", "make the auth flow rose", etc.

## Requirements

- **PowerShell 7+**.
- **Node.js** plus the `playwright` npm package installed **globally** (`npm i -g playwright`).
  `_pw-render.mjs` locates it via `npm root -g`; without it the helper silently degrades to
  the native Chrome/Edge fallback, which captures a fixed-height window and can clip tall
  diagrams. This is the single most common way `/arch2image` breaks.
- A browser engine: Playwright Chromium (preferred — the browser binaries live in
  `%LOCALAPPDATA%\ms-playwright\`) or native Chrome/Edge as fallback.
- The engine files under
  `__solutions\fork_architecture-diagram-generator\architecture-diagram\`.

Verify the whole chain in one shot — this must print a PNG path and exit 0:

```powershell
pwsh -NoProfile -File "<PROJECT_ROOT>\__files.ccg\__permanent\render-html.ps1" `
  -Html "<PROJECT_ROOT>\__solutions\fork_architecture-diagram-generator\architecture-diagram\resources\template.html" `
  -Out  "<PROJECT_ROOT>\__files.ccg\__temp\_verify.png"
```

A healthy Playwright render of the stock template is **181,239 bytes**. If stderr says
`used native fallback`, the global `playwright` package is missing.

## Output

A single HTML file (no external image assets, but it does load Google Fonts + the
html2canvas/jsPDF export scripts). Open it in any browser; use the `⋯` toolbar to copy or
export PNG/PDF.
