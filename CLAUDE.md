# Arch2Image — project instructions

Source-of-truth repo for the `/arch2image` Claude Code custom slash command: turns a
plain-English architecture or process-flow description into a polished dark-themed
**HTML+SVG diagram**, using an autonomous render → vision-critique → iterate loop.

## What lives where

| Path | Purpose | Tracked |
|---|---|---|
| `.claude/commands/arch2image.md` | The command spec — the executable artifact | yes |
| `.claude/commands/arch2image.README.md` | User-facing usage/requirements | yes |
| `__solutions/fork_architecture-diagram-generator/` | Vendored engine (fork of Cocoon AI's `architecture-diagram`, MIT) | yes |
| `__files.ccg/__permanent/` | Production CC scripts (`render-html.ps1`, `_pw-render.mjs`) | yes |
| `__files.ccg/__temp/` | CC scratch — `.vN.work.html`, `.vN.png` | **no** (gitignored) |
| `__files.pi/{__permanent,__temp}/` | Same split for PI / external-model work | permanent only |
| `__docs/Diagrams/` | Final diagram output (also where `/logdump` writes) | yes |
| `__references/historical-outputs/` | 13 recovered pre-crash diagrams — regression fixtures | yes |
| `__research/`, `__references/` | Notes, reference material | yes |

Put new temp scripts in `__files.ccg/__temp`, production in `__files.ccg/__permanent`,
deliverables in `__solutions`. Force-track test files under `__temp` with `git add -f`.

## The one mechanic that matters: PROJECT_ROOT anchoring

The command resolves `PROJECT_ROOT` as **the parent of the `.claude/commands/` directory
holding the running `arch2image.md`** — *never* the current working directory. Everything
else (engine, render helper, output dir) is `PROJECT_ROOT`-relative with no hardcoded drive.

Consequence: the command is installed in **two** places.

1. **This repo** — source of truth. Registers as `/arch2image` only when this project is cwd.
2. **Global** — `~/.claude/commands/arch2image.md`, with a mirrored engine + helper under
   `~/.claude/__solutions/` and `~/.claude/__files.ccg/__permanent/`. Works from any project;
   diagrams land in `~/.claude/__docs/Diagrams/`, **not** the current project's.

Both registering is why `arch2image` can appear twice in the skills list when working here.
That is expected, not a bug.

**Rule:** trust the command file's own relative resolution over any remembered absolute path.
A `/arch2image` run once STOPped at preflight because a stale memory pointed at a dead `E:`
drive — the skill was fine; only the pointer was wrong.

## Editing the command

`.claude/commands/arch2image.md` here is canonical. After changing it, mirror to global:

```powershell
Copy-Item .\.claude\commands\arch2image*.md "$env:USERPROFILE\.claude\commands\" -Force
```

Same for `__files.ccg/__permanent/*` → `~/.claude/__files.ccg/__permanent/` and the engine
dir. The two installs must not drift.

## Hard dependency people forget

`_pw-render.mjs` requires the **`playwright` npm package installed globally**
(`npm i -g playwright`), located via `npm root -g`. Playwright's *browser binaries* in
`%LOCALAPPDATA%\ms-playwright\` are **not** sufficient on their own.

Without the package the helper silently falls back to native Chrome/Edge `--screenshot`,
which captures a fixed 4000px window instead of the true `#report-container` bounds — tall
diagrams get clipped, and the critique loop then chases a rendering artifact instead of a
real layout bug. This is the single most common failure mode.

Confirm the version match: `playwright@1.61.x` expects `chromium-1228`.

## Verification

Never assert the pipeline works — render and look at the pixels.

```powershell
pwsh -NoProfile -File .\__files.ccg\__permanent\render-html.ps1 `
  -Html .\__solutions\fork_architecture-diagram-generator\architecture-diagram\resources\template.html `
  -Out  .\__files.ccg\__temp\_verify.png
```

Must exit 0 and print a path. A healthy **Playwright** render of the stock template is
**181,239 bytes** — a useful canary. If stderr contains `used native fallback`, the global
`playwright` package is missing. Then `Read` the PNG and confirm the header, diagram, all
three summary cards, and the footer are present and unclipped.

Regression fixtures live in `__references/historical-outputs/` — render one (they exercise
far more of the engine than the stock template) before trusting a change to the helper.

## Engine invariants — do not break

- Keep `id="report-container"` on the outermost `.container` div. The helper screenshots
  that element; without it, capture falls back to `fullPage` and framing degrades.
- Keep both pinned CDN `<script>` tags with their **SRI hashes unchanged**
  (html2canvas@1.4.1, jspdf@2.5.2). Bumping a version requires computing a fresh hash.
- Keep the `.toolbar` markup + `copyAsImage`/`downloadPNG`/`downloadPDF` handlers.
  "No JavaScript required" in `SKILL.md` means *no JS beyond this export toolbar* — the
  diagram itself stays pure CSS/SVG.
- Palette is semantic: frontend `#22d3ee`, backend `#34d399`, database `#a78bfa`,
  cloud `#fbbf24`, security `#fb7185`, message-bus `#fb923c`, external `#94a3b8`.
- Spacing: ≥40px vertical gaps; mask arrows behind an opaque rect under semi-transparent
  boxes; legends **outside** all boundary boxes; expand `viewBox` height to fit.

## Layout lesson (earned the hard way)

Avoid long diagonal dashed connectors that cross boundary boxes or legends — they are the
usual "Layout & spacing" critique failure. Prefer short labeled stubs plus L-routed return
loops. See `__references/historical-outputs/arch_psmux-ecosystem-*.html` for the pattern
done right.

## Platform quirk

`pwsh -File ...` resets the Bash tool's cwd back to the project root afterward. Pass
absolute paths; do not rely on a persisted `cd`.
