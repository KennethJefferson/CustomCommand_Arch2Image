---
description: Generate a polished dark-themed architecture or process-flow diagram as a self-editable HTML+SVG file using the local architecture-diagram engine, with an autonomous render→vision-critique→iterate quality loop. Saves the final HTML to __docs\Diagrams (PNG is a scratch view-aid, deleted on finish).
argument-hint: [description of the architecture or flow]
allowed-tools: Read, Write, Bash, Glob
---

# /arch2image

Turn a plain-English architecture or process-flow description into a polished, dark-themed **HTML+SVG diagram** using the local `architecture-diagram` engine — the free, local sibling of `/runway-infographic`. Build the HTML, render it to a throwaway PNG so you can *see* it, critique the rendered pixels, iterate until it's right (PASS or plateau), then deliver **only the HTML**.

## Variables

- `VISUAL_REQUEST` = `$ARGUMENTS` — the user's architecture/flow description.
- `PROJECT_ROOT` — the `Arch2Image` project root, anchored to **this command file's location**: the parent of `.claude\commands\` that contains `arch2image.md` (resolve up two levels from the command file). Do **not** assume it equals the current working directory (cwd); in practice CC runs with cwd = project root, but never rely on that.
- `ENGINE_DIR` = `PROJECT_ROOT\__solutions\fork_architecture-diagram-generator\architecture-diagram`.
- `SKILL_FILE` = `ENGINE_DIR\SKILL.md`; `TEMPLATE_FILE` = `ENGINE_DIR\resources\template.html`.
- `RENDER_HELPER` = `PROJECT_ROOT\__files.ccg\__permanent\render-html.ps1`.
- `TEMP_DIR` = `PROJECT_ROOT\__files.ccg\__temp`; `OUTPUT_DIR` = `PROJECT_ROOT\__docs\Diagrams` (alongside where `/logdump` writes — note the lowercase `__docs`).
- `MODE` = `architecture` | `flow` — detected from `VISUAL_REQUEST` (default `architecture` when ambiguous).
- `SLUG` — short kebab-case slug of `VISUAL_REQUEST`: lowercase, replace non-alphanumerics with `-`, collapse repeats, trim, cap ~40 chars; fallback `diagram` if empty.
- `TS` — timestamp `yyyyMMdd-HHmmss` (local), captured once at run start (via `Get-Date -Format 'yyyyMMdd-HHmmss'`).
- Filenames: working `TEMP_DIR\<SLUG>_<TS>.v<N>.work.html` (one per pass, never overwritten); scratch PNG `TEMP_DIR\<SLUG>_<TS>.v<N>.png`; final `OUTPUT_DIR\arch_<SLUG>_<TS>.html`.

## Step 0 — Preflight

Run all checks before building. STOP on any hard failure with a clear, specific message.

1. **Argument:** if `VISUAL_REQUEST` is empty, ask exactly **"What architecture do you want diagrammed?"**, wait for the reply, treat it as `VISUAL_REQUEST`, continue.
2. **Project root + engine files:** resolve `PROJECT_ROOT` from this command file's location (parent of `.claude\commands\`), **not** from cwd. Confirm `SKILL_FILE` and `TEMPLATE_FILE` exist and are readable. If `PROJECT_ROOT` can't be resolved or either file is missing → STOP, naming the expected paths.
3. **Render helper:** confirm `RENDER_HELPER` exists. Missing → STOP (cannot critique without rendering).
4. **Browser engine:** confirm at least one render engine is reachable — Playwright Chromium (the `ms-playwright` cache or `npx playwright`), native Chrome, or Edge. None → STOP with guidance to install one.
5. **Directories:** create `TEMP_DIR` and `OUTPUT_DIR` if absent; verify `OUTPUT_DIR` is writable by writing then deleting a small probe file. Not writable → STOP.

Read `SKILL_FILE` and `TEMPLATE_FILE` now (with the `Read` tool) — their design system and base template drive the build in Step 2.

## Step 1 — Parse & Detect Mode

Read `VISUAL_REQUEST` and set `MODE`:
- **`architecture`** (default) — systems, infrastructure, cloud, network, security, components + connections. Keywords: "architecture", "system", "infrastructure", "microservices", "AWS/Azure/GCP", "topology", "data flow between services".
- **`flow`** — ordered steps, decisions, runbooks, pipelines, sequences. Keywords: "flow", "process", "steps", "workflow", "runbook", "pipeline", "sequence", "decision", "if/then", "approval".

When genuinely ambiguous, choose `architecture`. State the detected mode in your first status line.

Compute `SLUG` and `TS` now. Initialize pass counter `N = 1`.

## Step 2 — Build the Diagram HTML

Build a complete, self-contained HTML diagram and write it to `TEMP_DIR\<SLUG>_<TS>.v<N>.work.html` (a **new file each pass**, never overwriting a prior pass).

### Shared rules (both modes)
- Start from `TEMPLATE_FILE`'s structure: keep `<div class="container" id="report-container">`, the dark `#020617` grid background, JetBrains Mono, and the **export toolbar** intact — the two pinned CDN `<script>` tags (html2canvas + jsPDF, with their SRI hashes **unchanged**) and the `copyAsImage`/`downloadPNG`/`downloadPDF` handlers. ("No JavaScript required" in `SKILL.md` means *no JS beyond this toolbar* — the diagram itself is pure CSS/SVG.)
- Apply the engine palette: frontend=cyan `#22d3ee`, backend=emerald `#34d399`, database=violet `#a78bfa`, cloud=amber `#fbbf24`, security=rose `#fb7185`, message-bus=orange `#fb923c`, external=slate `#94a3b8`.
- Follow the engine's spacing rules: ≥40px vertical gaps; mask arrows behind opaque rects under semi-transparent boxes; legends OUTSIDE boundary boxes; expand `viewBox` height to fit.

### Mode A — Architecture (engine-native)
Apply `SKILL_FILE` + `TEMPLATE_FILE` **directly**, as the skill documents: component boxes, arrows with the `arrowhead` marker, optional security groups / region boundaries, three summary cards, footer. Default `viewBox` `0 0 1000 680`, expand as needed.

### Mode B — Flow (COMMAND-OWNED — the engine does NOT define this)
Use the engine's **visual system only** (background, palette, font, `#report-container`, toolbar) but build flow shapes defined here:
- **Step node:** rounded rect `rx=6`, 1.5px stroke, opaque-mask-then-semi-transparent-fill, label + optional sublabel.
- **Decision node:** diamond (`<polygon>`), with branch labels ("yes"/"no") on the outgoing connectors.
- **Start/End terminals:** pill/stadium shape (high `rx`) to mark entry/exit.
- **Flow direction:** single dominant axis — **top-to-bottom by default** (left-to-right only for short linear flows); consistent throughout; arrowheads via the `arrowhead` marker.
- **Branch/merge:** split at decisions, re-merge; lanes/columns for parallel branches.
- **Canvas:** not bound to `1000x680` — set `viewBox`/height to fit the step count.
- **Color semantics (flow):** emerald = normal step, rose = error/abort branch, amber = external/wait, violet = data/store step (same hex, flow meaning).
- Replace the architecture summary cards with flow-appropriate cards (e.g. "Trigger", "Happy path", "Failure modes") or omit if not useful.

## Step 3 — Render to scratch PNG

Render the current pass's HTML to a scratch PNG so you can *see* it:

Run (via the `Bash` tool):
```
pwsh -NoProfile -File "<RENDER_HELPER>" -Html "<TEMP_DIR>\<SLUG>_<TS>.v<N>.work.html" -Out "<TEMP_DIR>\<SLUG>_<TS>.v<N>.png"
```
The helper captures the **full `#report-container`** (diagram + cards + footer) at viewport width 1280, scale 2, with fonts loaded. It prints the PNG path on success.

- If the helper exits non-zero: **retry once**. If it still fails → this is a **hard render error** (see Error Handling): STOP, keep all `.vN.work.html` and any PNGs, report the latest working-HTML path.
- If the helper warns it used the native fallback (fixed-window capture), still proceed, but be alert in the critique for any bottom-clipping.

## Step 4 — View & Critique

**Use the `Read` tool on the just-rendered PNG** and judge the **rendered pixels** — not the HTML source, not metadata. Critique against `VISUAL_REQUEST` + the engine design system on four dimensions, each Pass/Fail with a one-line note:

1. **Legibility** — every label readable, correctly spelled, not clipped by its box, not overlapping, not outside the canvas; adequate contrast.
2. **Completeness** — every component/step/connection the description implies is present; no orphaned boxes (architecture) or dangling steps with no in/out arrow (flow).
3. **Layout & spacing** — no overlaps; ≥40px vertical gaps; legend outside boundaries; arrows masked behind boxes (architecture); clear consistent flow direction, branches don't cross unreadably (flow).
4. **Style fit** — on-palette colors, JetBrains Mono, intact grid/background; reads as a clean technical diagram (and as an ordered flow in Mode B).

**PASS** = all four pass. Record this pass's per-dimension result (you need the history for plateau detection and best-so-far selection).

## Step 5 — Decision & Iterate

- **PASS** (all 4 dimensions pass): go to Step 6.
- **FALL SHORT:**
  1. Compose a revised diagram targeting the **specific** failed dimensions.
  2. **Print (visibly, NOT gated — do not wait for the user):** a one-line reason (what was wrong) + what you changed.
  3. Increment `N`. Write the revision to `TEMP_DIR\<SLUG>_<TS>.v<N>.work.html` (new file). Re-render (Step 3), re-critique (Step 4).

**Stop the loop on the earliest of:**
- **PASS.**
- **PLATEAU** — two consecutive revisions fail the **same** dimension(s) with **no visible improvement** in the rendered result (your qualitative read of the PNGs against the rubric — NOT a pixel-diff metric; do not compute one).
- **8-pass backstop** — `N` reaches 8 (safety ceiling; plateau normally trips first).
- **Hard render error** (Step 3) or **user kill-switch** (Error Handling).

**Best-so-far selection** (when stopping without a PASS): pick the winning pass by — (1) most rubric dimensions passed; tie → (2) the pass with the most recent genuine visible improvement; still tied → (3) the latest render (`v<N>`). Because each pass has its own `.v<N>.work.html`, the winner's source is always available.

## Step 6 — Finalize & Deliver

1. **Persist:** copy the chosen pass's `.v<N>.work.html` to `OUTPUT_DIR\arch_<SLUG>_<TS>.html`. Create `OUTPUT_DIR` if needed. **Never overwrite** — if that exact name exists, append `-2`, `-3`, … If the write fails, retry hard; if it still fails, surface loudly and report the `.v<N>.work.html` temp path as the durable fallback (do not delete scratch in that case).
2. **Clean up (successful outcome — PASS / plateau / backstop / kill):** delete **all** of this run's scratch files — every `TEMP_DIR\<SLUG>_<TS>.v*.png` **and** every `TEMP_DIR\<SLUG>_<TS>.v*.work.html`. Only the final HTML in `OUTPUT_DIR` remains. (Exceptions where scratch is retained: hard render error, final-write failure — see Error Handling.)
3. **Deliver:** report to the user —
   - the **final HTML path** (the only artifact),
   - that it has **built-in export buttons** (`⋯` → 📋 Copy / 🖼️ PNG / 📄 PDF) to open in any browser,
   - the detected `MODE`,
   - if stopped on plateau/backstop/kill rather than PASS: say so plainly and name the dimension that stayed imperfect, and invite refinement via chat.

## Error Handling & Stop Conditions

| Situation | Behavior |
|---|---|
| No `$ARGUMENTS` | Ask **"What architecture do you want diagrammed?"**, wait, then proceed (Step 0) |
| Engine files missing (`SKILL.md`/`template.html` not at `ENGINE_DIR`) | **STOP** before building; clear error naming the expected paths |
| Render helper missing | **STOP** at preflight; name `RENDER_HELPER` |
| No browser engine (no Playwright Chromium / Chrome / Edge) | **STOP** at preflight with install guidance |
| `OUTPUT_DIR` not writable | **STOP** at preflight |
| Render fails mid-loop (transient) | Retry that render **once**; persistent → hard render error |
| **Hard render error** (helper keeps failing / can't capture) | **STOP** the loop; **keep** all `.vN.work.html` and any PNGs already written (aid debugging); report the latest working-HTML path. *(The one terminal outcome where PNGs are NOT auto-deleted.)* |
| Loop reaches **PASS** | Copy winner → final HTML; delete scratch PNGs **and** `.work.html`; deliver |
| **PLATEAU** or **8-pass backstop** | Choose best-so-far; persist its HTML; delete scratch PNGs **and** `.work.html`; deliver; name the remaining imperfection |
| Final HTML write to `OUTPUT_DIR` fails | Retry hard; if still failing, surface loudly, report the chosen `.vN.work.html` as the durable fallback; do **not** delete scratch in this case |
| User **kill-switch** mid-run | Halt at the next loop boundary; choose best-so-far; persist; delete scratch PNGs + `.work.html`; report |

**Kill-switch granularity:** the command runs as a synchronous loop, so a "stop" request is observed **between tool calls / at the next pass boundary**, not mid-render. Accepted intent: the user interrupting or saying **"stop"**, **"stop arch2image"**, **"cancel"**, or **"abort"**. The in-flight render/critique completes, then the loop halts and finalizes best-so-far.

**Cleanup summary.** On a *successful* terminal outcome (PASS / plateau / backstop / kill), **all** of the run's scratch files — PNGs **and** `.vN.work.html` — are deleted, leaving only the final HTML in `OUTPUT_DIR`. The two **exceptions** that deliberately retain scratch (so nothing is lost / to aid debugging): **hard render error** and **final-write failure**.
