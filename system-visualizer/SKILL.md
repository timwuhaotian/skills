---
name: system-visualizer
description: Survey a codebase and draw a polished, app-level system/architecture diagram as one self-contained HTML file with inline SVG (dark theme, colour-coded animated flows, legend, Download SVG button), render-check it headlessly (moli by default, headless Chrome as fallback), and save it to ~/Downloads. Use whenever the user asks to "draw/visualize/diagram the architecture", "make an architecture diagram", "show how the apps/services fit together", "system map", "component diagram", "画架构图", or wants a picture of how a repo's apps, services, data stores, external providers, and users connect — even if they don't say "SVG" or "HTML". Prefer it over Mermaid/draw.io when they want something that "looks nice" or a file they can open or share.
---

# System Visualizer

Turn a codebase into a good-looking, accurate, app-level architecture diagram: one HTML file with inline SVG, which the user can open, screenshot, or export as SVG.

The workflow is: **survey → model → lay out → build → render-check → fix**. The render check matters most. Coordinates you plan in your head always produce a few overlapping labels or cramped boxes, and you can only see them in a rendered PNG.

## Bundled files

- `assets/template.html` — the starting point. Contains the CSS theme, colour tokens, arrow markers, and helpers `group()`, `box()`, `edge()`, and `legend()`, plus a placeholder layout to replace. Copy it and edit only the `LAYOUT` section and the header/footer placeholders.
- `assets/example-architecture.html` — a finished example (a credential control plane + a model gateway + a config-as-code registry, with an end-users column). Skim it when you want to see how a dense diagram uses lanes, buses, chips, and labels. Don't copy its content.
- `scripts/render.sh <html> [out.png] [w] [h]` — takes a headless screenshot and prints the PNG path. It uses moli (the `moli` skill's render.mjs) when installed, and falls back to headless Chrome/Chromium otherwise (override the binary with `CHROME=/path`). Then use the Read tool on that path to look at it.

## 1. Survey (quickly, and only enough to name real things)

Every box in the diagram should map to something that exists. Readers trust architecture diagrams, so an invented component misleads them. Read in this order and stop once you can name the components and their connections:

1. `README.md`, `AGENTS.md` / `CLAUDE.md` (root and scoped ones): the stated layout and the "what is real today" notes.
2. Top-level dirs (`apps/`, `services/`, `packages/`, `infra/`, `registries/`, …): `ls` them.
3. For each app, look at the module folders: `routers/`, `services/`, `models/`, `adapters/`, `web/`, sidecars. Folder and file names give you chip labels (e.g. `auth/`, `billing/`, `notify.py`).
4. Runtime config templates (gateway or proxy config, `docker-compose`, Helm values): providers, callbacks, caches, data stores.
5. Config-as-code and CI: `registries/`, `.github/workflows/` names, reconcilers.
6. Agent skills in the repo (`.claude/skills/`), which often show how humans actually use the system.

Use `ls` and `grep` over whole-file reads. Large plan docs are expensive; grep them for the section you need.

## 2. Model the system

Before drawing, write down (in your head or in a short scratch note):

- **End users / personas**, i.e. who actually uses the system: developers, approvers/managers, admins/platform team, app owners, and the downstream people (staff, customers, readers) who use products built on it. Always include this column: a diagram without people hides why the system exists.
- **Access surfaces**: browser UI, CLIs/IDE agents, SDKs, applications, helper skills.
- **Planes / containers**: e.g. control plane (portal/admin app), data plane (gateway/runtime), config-as-code band.
- **Components inside each** with 4–8 capability chips for the important ones.
- **External services**: IdP, chat/notifications, cloud/model providers.
- **Data stores and telemetry**.
- **Edges**, each typed as one of: end-user interaction, runtime request traffic, control/admin calls, identity, config-as-code, persistence/telemetry.

**App level means no infra plumbing**: leave out VPCs, subnets, ALBs, NAT, ECS clusters, Terraform state, and DNS unless asked. Say in the subheading what you omitted.

## 3. Layout plan (do this before writing code)

The template's viewBox is `0 0 1600 1000`. A layout that works well, left to right:

| Column | x range | Contents |
|---|---|---|
| End users | (add via negative viewBox, see below) | persona cards, w≈180 |
| Surfaces | 30–280 | browser, skills, clients, apps |
| Main containers | 330–1010 | control plane (top), data plane (bottom) |
| External / providers | 1070–1570 | IdP, chat, legend (top); providers (bottom) |
| Bottom band | full width, y≈870–1000 | config-as-code / CI pipeline chain |

Rules that keep the diagram readable:

- **Leave 50–60 px gaps between containers** and run long edges through them as lanes (e.g. control plane → data plane via a vertical lane at x≈1030). Edges that cut through boxes make the diagram unreadable.
- **Fan-out uses a bus**: one trunk line (e.g. x≈1050) with short horizontal branches into each provider box, instead of N diagonal lines.
- **Orthogonal waypoints only** (`[[x1,y],[xL,y],[xL,y2],[x2,y2]]`), with arrows ending at a box edge.
- **Put labels in gaps**, never on boxes. Set `anchor: 'end'` to right-align a label against a lane.
- **Align edges with the box they enter**: put each persona card at the same y as the surface it uses, so its arrow is a short horizontal line.
- **Text width estimates**: 11 px Inter ≈ 6 px/char; 10.5 px chip text ≈ 5.8 px/char; mono ≈ 6.3 px/char. A 180 px card holds about 28 chars per subtitle line, so use 1–3 short lines (`sub: [..]`).
- **Size boxes from their contents**: title at +28, subtitles at +46 and every 15 px after, chips start after the subtitles; `chipH` 22–28, `chipGap` 4–8.
- **Need more room on the left** (e.g. adding the end-users column late)? Change the viewBox to a negative origin (`-230 0 1830 1020`) and draw at negative x instead of shifting every coordinate. Then update the background rect in the download handler to the same box.

## 4. Build

1. Copy the template to `~/Downloads/<project>-architecture.html`, unless the user named another path.
2. Fill `{{TITLE}}` (2–4 words), `{{HEADING}}`, `{{SUBHEADING}}` (layers shown + what's omitted), and the footer (repo @ short sha + paths surveyed).
3. Replace the `LAYOUT` section with `group()`, `box()`, `edge()`, and `legend()` calls. Colour keys: `user`, `identity`, `control`, `flow`, `provider`, `gitops`, `data`, `neutral`. Use `style: 'flow'` (animated) for runtime traffic and `style: 'ctl'` (dashed) for control/admin calls. Mark two-way edges with `both: true`.
4. Make later edits as exact string replacements. For a batch of edits, use a small Python script that asserts each `old` appears exactly once before replacing, so a stale anchor fails loudly instead of being silently skipped.

## 5. Render-check and fix (don't skip)

```bash
scripts/render.sh ~/Downloads/<project>-architecture.html <scratchpad>/arch.png
```

(If the skill is installed user-scoped, the script lives at `~/.agents/skills/system-visualizer/scripts/render.sh`.)

Read the PNG and look specifically for:

- labels overlapping a box border or another label
- subtitle text overflowing its card
- edges crossing through boxes, or arrowheads hidden under a box
- empty columns or lopsided whitespace (fill with a useful box such as skills or legend, or move things)
- anything named that you didn't actually find in the code

Fix, re-render, and look again. One or two passes is typical.

## 6. Hand-off

Tell the user the file path, what each column/band shows, the colour legend in one line, and anything you left out or weren't sure about. Don't publish it anywhere unless asked: architecture diagrams of internal systems are often sensitive.
