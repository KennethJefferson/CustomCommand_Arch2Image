# Usage

## Invoke

```
/arch2image <describe your architecture or flow>
```

With no argument the command asks exactly one question — *"What architecture do you want
diagrammed?"* — then proceeds.

### Examples

```
/arch2image a 3-tier web app with React, Node API, PostgreSQL, Redis, JWT auth
/arch2image AWS serverless: CloudFront, API Gateway, Lambda, DynamoDB, S3, Cognito
/arch2image a CI/CD pipeline flow with build, test, approval gate, and deploy
```

## Modes

Detected from your description; stated in the first status line.

**`architecture`** (default when ambiguous) — systems, infrastructure, cloud, network,
security. Components + connections. Triggers: *architecture, system, infrastructure,
microservices, AWS/Azure/GCP, topology, data flow between services.*

Engine-native. Component boxes, `arrowhead`-marker arrows, optional security groups and
region boundaries, three summary cards, footer. Default `viewBox` `0 0 1000 680`, expanded
as needed.

**`flow`** — ordered steps, decisions, runbooks, pipelines. Triggers: *flow, process, steps,
workflow, runbook, pipeline, sequence, decision, if/then, approval.*

Command-owned shape language (the engine does not define it), using the engine's visual
system:

| Element | Shape |
|---|---|
| Step | rounded rect `rx=6`, label + optional sublabel |
| Decision | diamond `<polygon>`, branch labels on outgoing connectors |
| Start / End | pill / stadium (high `rx`) |

Top-to-bottom by default (left-to-right only for short linear flows). Branches split at
decisions and re-merge; parallel branches get lanes. Canvas is not bound to `1000x680`.
Summary cards become flow-appropriate ("Trigger", "Happy path", "Failure modes") or are
omitted.

## The iterate loop

Each pass writes a **new** file — `<slug>_<ts>.v<N>.work.html` — and is never overwritten,
so every pass's source survives for best-so-far selection.

```
build v1 → render to scratch PNG → Read the PNG → critique → revise → render v2 → …
```

The critique judges **rendered pixels**, not HTML source, on four Pass/Fail dimensions:

1. **Legibility** — labels readable, correctly spelled, not clipped, not overlapping, in
   canvas; adequate contrast.
2. **Completeness** — every implied component/step/connection present; no orphaned boxes,
   no dangling steps.
3. **Layout & spacing** — no overlaps; ≥40px vertical gaps; legend outside boundaries;
   arrows masked; consistent flow direction; branches don't cross unreadably.
4. **Style fit** — on-palette, JetBrains Mono, grid intact; reads as a clean technical
   diagram.

**PASS** = all four. The loop stops on the earliest of:

- **PASS**
- **PLATEAU** — two consecutive revisions fail the *same* dimension(s) with no visible
  improvement (a qualitative read of the PNGs — never a pixel-diff metric)
- **8-pass backstop**
- **Hard render error**, or a **user kill-switch**

Revision reasons are printed as they happen — the loop never pauses for approval.

When stopping without a PASS, best-so-far wins by: (1) most dimensions passed → (2) most
recent genuine visible improvement → (3) latest `v<N>`.

### Kill-switch

Say **stop**, **stop arch2image**, **cancel**, or **abort**, or just interrupt. The loop runs
as a synchronous sequence, so it halts at the next pass boundary — not mid-render. The
in-flight render/critique finishes, then it finalizes best-so-far.

## Output

Final HTML → `<PROJECT_ROOT>\__docs\Diagrams\arch_<slug>_<timestamp>.html`

`PROJECT_ROOT` is the parent of the `.claude\commands\` dir holding the running
`arch2image.md` — **not** cwd. From the global install that's `~\.claude\__docs\Diagrams\`.

Never overwritten; a name collision appends `-2`, `-3`, …

All scratch (`.vN.work.html` **and** `.vN.png`) is deleted on any successful terminal outcome
— PASS, plateau, backstop, or kill. **Two deliberate exceptions retain scratch:** a hard
render error, and a final-write failure. In both, nothing is lost and the temp path is
reported as the durable fallback.

## Refining

The output is self-editable HTML. Just talk to it:

> add a load balancer between CloudFront and the API
> make the auth flow rose
> the legend overlaps the region box — move it below

## Exporting

Open the HTML in any browser. Click `⋯` in the header:

- **📋 Copy** — high-DPI PNG to clipboard (needs a user gesture + secure context)
- **🖼️ PNG** — high-DPI download
- **📄 PDF** — PNG embedded in a one-page PDF, dark theme preserved (no print dialog)

All three use the same html2canvas capture with the toolbar excluded and 32px padding. Bump
`scale: 2` to `3`/`4` in the handler for higher resolution.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| stderr: `used native fallback` | global `playwright` npm package missing | `npm i -g playwright` |
| Tall diagram clipped at the bottom | native fallback's fixed 4000px window | same as above |
| Preflight STOP naming a missing engine path | engine not at `PROJECT_ROOT\__solutions\...` | restore engine, or check which install is running |
| Preflight STOP: no browser engine | no Playwright Chromium, Chrome, or Edge | `npx playwright install chromium` |
| `_pw-render: playwright not found in any global node_modules root` | package missing under `npm root -g` | `npm i -g playwright` |
| `arch2image` listed twice | project-scoped **and** global copies both registered | expected when cwd is this repo |
| Diagram renders but ignores your description | wrong mode detected | restate with an explicit mode keyword |

### Health check

```powershell
pwsh -NoProfile -File .\__files.ccg\__permanent\render-html.ps1 `
  -Html .\__solutions\fork_architecture-diagram-generator\architecture-diagram\resources\template.html `
  -Out  .\__files.ccg\__temp\_verify.png
```

Exit 0 + printed path = healthy. Stock template via Playwright = **181,239 bytes**.

Deeper check: render a real fixture, which exercises nested boundaries, L-routed loops, and
tall canvases the stock template never touches.

```powershell
pwsh -NoProfile -File .\__files.ccg\__permanent\render-html.ps1 `
  -Html .\__references\historical-outputs\arch_psmux-ecosystem-architecture-end-to-end_20260703-233316.html `
  -Out  .\__files.ccg\__temp\_regress.png
```

Then **open the PNG and look at it.** Header, diagram, all three summary cards, footer —
present and unclipped. Byte counts confirm the renderer ran; only pixels confirm it's right.
