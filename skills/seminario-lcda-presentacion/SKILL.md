---
name: seminario-lcda-presentacion
description: Use when preparing, revising, or generating an academic seminar presentation for LCDA/convertidores/PLL work in the Avance SIMU style, especially Beamer or slide-deck work that must be built section by section with user confirmation, UdeC/DIE/LCDA identity, equations, MATLAB evidence, IEEE-style figures, interpretation boxes, and thesis-facing technical narrative.
---

# Seminario LCDA Presentacion

## Core Contract

Prepare seminar decks as a guided section-by-section workflow. Do not generate a full final deck in one pass unless the user explicitly asks for that.

For every section:

1. Ask what the presenter wants to defend in that section.
2. Ask which evidence is available: equation, figure, table, MATLAB output, citation, or diagram.
3. Propose 2-4 slide titles with the role of each slide.
4. Wait for confirmation or correction.
5. Draft only that section.
6. Compile or render if working in LaTeX/Beamer, then inspect slides for overflow and visual coherence.

Keep the style close to the local Avance SIMU seminar decks: Beamer 16:9, UdeC/DIE academic tone, blue title bars, compact tables, one central idea per slide, equations in large readable blocks, and a bottom interpretation box labeled as `Lectura`, `Resultado`, `Cuidado`, `Conclusion`, `Regla`, or `Decision`.

## Required References

Read only what is needed:

- `references/style-guide.md`: visual rules, colors, boxes, typography, equation style, and common slide layouts.
- `references/section-workflow.md`: question flow for building a seminar section by section.
- `references/slide-patterns.md`: reusable slide archetypes for objectives, methodology, equations, figures, tables, decision slides, and conclusions.
- `references/evidence-mapping.md`: how to map MATLAB/LaTeX/research evidence into defensible seminar slides.

Use `assets/beamer_lcda_template.tex` when the user wants a new Beamer deck. Use `assets/logo_die.png` and `assets/logo_lcda.png` as the bundled DIE/LCDA identity assets for title pages, closing slides, or seminar headers.

## Scope

Stay in research, thesis, MATLAB validation, PLL, PMU, CIGRE, LCDA converter, and academic-presentation work.

Do not switch into product, frontend, deployment, Handball Manager, business, or generic slide-marketing workflows unless the user explicitly changes context.

## Seminar Narrative Rules

- Start from the question the presenter must answer, not from file order.
- Separate methodology, evidence, result, limitation, and decision.
- Keep CIGRE as controlled causal dissection when applicable; keep PMU/real traces as severity or external reference unless proven equivalent.
- Keep PLL-only evidence separate from downstream converter evidence unless the user asks to merge them.
- Avoid overclaiming. Use local, evidence-backed wording such as `en este banco`, `para esta configuracion`, or `con la evidencia disponible`.
- Never present unverified MATLAB output as final evidence. Mark it as pending or ask for the output.

## Beamer Defaults

Default to:

- `\documentclass[aspectratio=169,11pt]{beamer}`
- `Madrid` theme with `seahorse` color theme.
- No navigation symbols.
- Frame number footer.
- Colors:
  - `myblue`: RGB 0,82,155
  - `myred`: RGB 170,55,55
  - `mygreen`: RGB 36,126,74
  - `mygray`: RGB 90,90,90
  - `mygold`: RGB 191,145,35
- `tcolorbox` blocks named `bluebox`, `redbox`, `greenbox`, and `graybox`.
- `booktabs`, `tabularx`, `siunitx`, `tikz`, and `graphicx`.

## Completion Criteria

For a planning pass:

- Return the section-by-section seminar map.
- Include the question to ask the presenter before each section.
- Identify expected figures/tables/equations and the evidence backing each one.

For a deck-building pass:

- Produce or update the deck files.
- Compile/render the deck when feasible.
- Inspect representative slides or contact sheet.
- Fix overflow, tiny unreadable equations, unsupported claims, and mismatched figure captions before finalizing.

For a public/reusable skill task:

- Keep bundled assets generic and safe to share.
- Do not include private datasets, secrets, local paths, generated heavy outputs, or unpublished raw measurements.
