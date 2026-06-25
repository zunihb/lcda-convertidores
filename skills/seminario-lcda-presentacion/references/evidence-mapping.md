# Evidence Mapping

## Evidence Classes

Classify each technical claim before writing it into a slide:

| Claim type | Required support |
|---|---|
| Method definition | equation, block diagram, or algorithm |
| MATLAB result | figure, table, summary output, or reproducible command |
| Literature claim | citation or BibTeX entry |
| Instrument/data claim | manual, standard, metadata, or report |
| Limitation | explicit missing evidence or observed failure |
| Recommendation | metrics, scope, and comparison baseline |

If support is missing, write the slide as a question, pending item, or next step.

## LCDA/PLL Seminar Defaults

Keep these distinctions unless the user overrides them:

- CIGRE: controlled bank for causal stress components such as sag, THD, unbalance, steps, ramps, and SCR-like conditions.
- PMU/real traces: severity and realism reference; do not claim total network equivalence.
- PLL-only: synchronization layer, tracking, lock, frequency/phase metrics.
- Converter layer: physical survival, operational quality, `p_s`, `q_s`, voltage imbalance, modulation margin, and current quality.
- Methodology: belongs before results and explains why the comparison is fair.
- Results: only claims what the evidence actually shows.

## Figure Selection

Ask the user which figure type they want:

- `mecanismo`: block diagram, timing diagram, signal path.
- `senal`: time series, phase/frequency trace, zoomed event.
- `comparacion`: bar chart, heatmap, grouped metrics.
- `matriz`: case-by-case decision table or stress map.
- `cierre`: decision route, achieved/pending, next validation.

When choosing automatically:

- Use a diagram for the first technical section.
- Use a time trace for evidence credibility.
- Use a matrix or table for final decisions.
- Use backup for dense raw data.

## Wording Guardrails

Use:

- `se observa`,
- `se conserva`,
- `queda dominado por`,
- `la evidencia no permite declarar`,
- `sirve como banco controlado`,
- `sirve como referencia de severidad`.

Avoid:

- `demuestra definitivamente`,
- `mejor universal`,
- `validacion experimental` if the evidence is simulation,
- `dato crudo` if the measurement chain produces processed reports,
- local file/process wording in main slides.

## Verification

For Beamer:

1. Compile with `latexmk -pdf` or an equivalent local command.
2. Render a contact sheet or inspect representative pages.
3. Check title bar, boxes, equations, figure readability, and table overflow.
4. Fix overfull warnings that visibly affect the slide.
5. Keep backup slides after the main closure.
