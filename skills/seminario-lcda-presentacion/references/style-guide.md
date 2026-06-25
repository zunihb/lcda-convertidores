# LCDA Seminar Style Guide

## Visual Identity

Use a restrained academic style, not a marketing deck. The deck should feel like a defensible engineering seminar:

- 16:9 Beamer.
- DIE/LCDA identity may use the bundled `assets/logo_die.png` and `assets/logo_lcda.png`.
- Pale blue title strip at the top of each frame.
- White background.
- Compact black tables with `booktabs`.
- Figures centered and large enough to read.
- One interpretation box at the bottom whenever a figure or table appears.
- Minimal decoration; diagrams must explain a signal path, model, algorithm, or validation layer.

Recommended colors:

| Token | RGB | Use |
|---|---:|---|
| `myblue` | `0,82,155` | main structure, message boxes, equations |
| `myred` | `170,55,55` | caveats, risks, incorrect readings |
| `mygreen` | `36,126,74` | confirmed results, accepted evidence |
| `mygray` | `90,90,90` | neutral readings, decisions, next step |
| `mygold` | `191,145,35` | optional highlight, use sparingly |

## Box Semantics

Use box labels consistently:

- `Mensaje central`: thesis of the section or slide.
- `Lectura`: how to read a plot/table.
- `Resultado`: confirmed technical result.
- `Cuidado`: limitation, risk, or possible misreading.
- `Conclusion`: local conclusion supported by the displayed evidence.
- `Regla`: decision rule used in the seminar.
- `Decision`: choice requested from advisor/committee.
- `Siguiente paso`: concrete next validation step.

Avoid having three or more large boxes on one slide unless it is a comparison slide.

## Equations

Use equations as arguments, not decoration.

Good equation slides:

- One key equation block.
- Plain-language sentence before or after it.
- Variable meaning only when needed.
- A bottom `Lectura` or `Idea clave` box.

Preferred forms:

```tex
\[
  \omega_g(t)=2\pi f_g(t),
  \qquad
  \dot{\theta}_g(t)=\omega_g(t),
  \qquad
  \theta_g(t)=\theta_g(0)+\int_0^t \omega_g(\tau)\,d\tau
\]
```

```tex
\[
  T_s(k)=\frac{\hat P(k)}{N}=\frac{1}{N\hat f(k)}
\]
```

Use `\SI{...}{...}` for units when `siunitx` is loaded.

## Figures

Default figure slide:

```tex
\begin{frame}{Slide title}
  \centering
  \includegraphics[width=0.90\linewidth,height=0.58\textheight,keepaspectratio]{path/to/figure.png}

  \vspace{0.04cm}
  \begin{graybox}[Lectura]
    \scriptsize
    One sentence explaining what the viewer should see.
  \end{graybox}
\end{frame}
```

Use:

- `graybox` for neutral reading.
- `greenbox` for accepted result.
- `redbox` for caveat.
- `bluebox` for method or message.

Never place a dense figure without a reading box.

## Tables

Use compact tables for evidence inventories, files, metrics, and decisions. Prefer `tabularx` with `L{}` and `Y` columns. Keep tables to 4-7 rows when possible.

For large numeric tables, ask whether to:

- show only top cases,
- split into two slides,
- turn into a bar chart,
- move the full table to backup.

## Tone

Use thesis-facing Spanish. Avoid internal process wording such as `script`, `CSV`, or local folder names in visible slide text unless the slide is explicitly about reproducibility.

Use claims like:

- `La evidencia disponible indica...`
- `En este banco se observa...`
- `La comparacion es local a esta configuracion...`
- `Esto no autoriza una recomendacion universal...`
