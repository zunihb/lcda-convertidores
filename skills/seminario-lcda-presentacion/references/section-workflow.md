# Section Workflow

## First Questions

Before drafting the deck, ask concise questions:

1. What is the seminar length and expected number of slides?
2. Who is the audience: advisor, committee, lab group, course, or public defense?
3. What sections should be built now?
4. For the first section, what must the presenter convince the audience of?
5. Which evidence is available for that section?

Do not ask for every detail at once. Ask section by section.

## Section Loop

For each section, use this loop:

1. Confirm the section objective in one sentence.
2. Ask for the evidence available.
3. Propose a mini-outline:
   - entry slide,
   - technical mechanism,
   - evidence slide,
   - interpretation or decision slide.
4. Ask the user to choose the slide density:
   - `defensa corta`: fewer slides, stronger synthesis,
   - `seminario tecnico`: more equations and method,
   - `revision de avance`: more caveats and next steps.
5. Draft the section.
6. Compile/render and inspect.
7. Ask whether to continue to the next section.

## Default Section Order

Use this default map when the user has not provided one:

| Section | Purpose | Typical slides |
|---|---|---|
| Apertura | problem, question, scope | title, objective, contribution |
| Contexto | why synchronization/converter validation matters | PMU/CIGRE/PLL/LCDA framing |
| Modelo | equations and architecture | source, PLL, converter, metrics |
| Banco controlado | causal dissection | CIGRE cases, perturbations, stress map |
| Evidencia real | severity reference | PMU or real-trace operating point |
| Resultados | what survived | figures, metric tables, decision matrix |
| Limites | what is not proven | caveats, missing evidence, assumptions |
| Decision | what advisor/committee must approve | route proposed, next validation |
| Cierre | one technical conclusion | conclusion + next step |

## Interaction Style

The agent should say:

- `Para esta seccion necesito elegir entre una lectura metodologica o una lectura de resultado. Cual quieres defender?`
- `Tengo evidencia para figura, tabla y ecuacion. Propongo usar la figura como centro y dejar la tabla como backup.`
- `Esta slide esta sobrecargada; conviene dividir mecanismo y resultado.`

Avoid saying:

- `Voy a hacer una presentacion completa` before the section structure is confirmed.
- `Esto demuestra` when the evidence only supports a local observation.
- `El mejor PLL es...` without scope and metrics.
