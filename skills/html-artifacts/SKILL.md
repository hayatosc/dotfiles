---
name: html-artifacts
description: Builds self-contained offline HTML explainers with the bundled DADS adapter. Use only when HTML output is requested.
---

# HTML Artifacts

Deliver one offline-safe `.html` explainer using the bundled Japanese Digital Agency Design System (DADS) document adapter (no CDN, remote assets, frameworks, or arbitrary JS). Explain from concrete context before jargon; include provenance/dates and add a TOC or inline SVG diagram only when it aids comprehension.

## Workflow

1. **Scaffold mechanically** (resolve paths from this skill's directory; never retype CSS, refuses overwrite):
   ```bash
   python /abs/path/to/html-artifacts/scripts/build.py /abs/path/to/output.html --title "Title"
   ```
2. **Edit content, preserve foundation**: Keep `style#dads-css`, `script#dads-print`, offline CSP, `color-scheme: only light` (do not invent a dark theme), and disclosures initially `open` so no-script/print preserves text.
   - Inline SVG and `data:` raster images only; cite local source paths as text rather than broken relative links.
   - Use bundled DADS classes/tokens ([dads.md](references/dads.md)); do not mix upstream `data-type`/`data-size` attributes. Any custom rules go in a separate inline `<style>` using `artifact-*` classes and existing CSS tokens.
   - Wrap wide SVGs/tables/code in labeled, focusable `.dads-diagram-scroll` regions with titles/descriptions ([diagrams.md](references/diagrams.md)).
3. **Validate contract & visual rendering**:
   ```bash
   python /abs/path/to/html-artifacts/scripts/check.py /abs/path/to/output.html
   ```
   When a browser tool is available, verify offline load (zero console/CSP errors), 390px & 1280px layout (no page-wide horizontal overflow), keyboard focus/disclosures, dark-preference legibility (remains light), and print with collapsed disclosures; if no browser is available, state unverified visual checks explicitly.
4. **Deliver**: Save beside the source (`PLAN.html` for plans). For remote/SSH handoff, follow [remote-preview.md](references/remote-preview.md); editing troubleshooting is in [build.md](references/build.md).
