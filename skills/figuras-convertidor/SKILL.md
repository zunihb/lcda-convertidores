---
name: figuras-convertidor
description: Convención de figuras para convertidores de potencia (NPP/FV conmutado, grid-following) en formato IEEE/MDT UdeC. Define QUÉ señales mostrar (lado AC de red, lado DC/FV, detalle PWM), CÓMO agruparlas en paneles, y el CÓDIGO DE COLOR por magnitud física (rojo=corrientes, verde=voltajes, azul=moduladoras, naranjo=potencias). Úsala al generar, revisar o auditar cualquier figura de convertidor de la memoria (campañas 25F, NPP conmutado, validación operacional), al escribir scripts MATLAB de ploteo de convertidor, o al decidir qué variables del convertidor reportar en cuerpo vs anexo. Complementa memoria-tecnica-udec y scientific-visualization.
---

# Figuras de convertidor (IEEE / MDT UdeC)

Para figuras del convertidor de potencia: cuáles señales se muestran, cómo se agrupan en paneles,
y con qué color. La fuente viva de esta convención es `scripts/plot_25f_converter_ac_dc.m` en el
repo de la memoria. Si ese script cambia, manda el script; esta skill es el contrato estable.

## Regla 0 — código de color por magnitud física (CLAVE)

El color **codifica la magnitud física**, no la variable individual. Es consistente con la notación
en color del cuerpo de la memoria.

| Color | Magnitud | Variables típicas |
|---|---|---|
| **Rojo** | Corrientes | `i_s^{dq}`, `i_s^d`, `i_s^q`, `i_{s,ref}`, `i_PV`, `i_a`, `i_D`, `i_{dcp}` |
| **Verde** | Voltajes / tensiones | `v_dc`, `v_s^d`, `v_s^q`, `v_s^{dq}`, `v_{r,a}`, `v_{dc1}-v_{dc2}` |
| **Azul** | Moduladoras | `m_r^{dqb}`, `m_r^d`, `m_r^q`, `m_b`, `d_{boost}` |
| **Naranjo** | Potencias | `p_s`, `q_s`, `p_l`, `p_PV`, `fp` |

Las referencias (`q_s^\star`, `p_s^\star`) van en marrón punteado, no en su color de familia.

**Excepción — señales trifásicas instantáneas.** Cuando un panel muestra las tres fases
(`i_a,i_b,i_c` o `v_a,v_b,v_c`) NO se usa la familia de la magnitud, sino el **código de color
estándar de fases**: fase **a = rojo**, fase **b = verde**, fase **c = azul**. El objetivo es
identificar inequívocamente cada fase. Variar solo el tono dentro del rojo NO se permite aquí.

| Fase | Color | RGB |
|---|---|---|
| a | Rojo | `[1 0 0]` |
| b | Verde | `[0 0.6 0]` |
| c | Azul | `[0 0 1]` |

### Paleta RGB exacta (MATLAB, 0–1)

```matlab
col.blue       = [0.000 0.447 0.741];   % moduladoras
col.red        = [0.820 0.160 0.110];   % corrientes
col.orange     = [0.930 0.460 0.120];   % potencias
col.green      = [0.200 0.620 0.170];   % voltajes (tono fuerte)
col.lightgreen = [0.430 0.760 0.320];   % voltajes (v_dc, v_r,a)
col.gray       = [0.28 0.28 0.28];      % límites / saturación
col.purp       = [0.494 0.184 0.556];   % norma de modulación ||m||
col.brown      = [0.45 0.25 0.16];      % referencias punteadas (q*, p*)
```

## Regla 1 — qué señales mostrar (dos figuras de panel + un detalle)

### Figura AC — lado de red (`tiledlayout(5,1)`)
1. (a) `v_{r,a}` e `i_{s,a}` superpuestas, en **p.u.** (normalizadas por su máx.) → ver desfase.
2. (b) corrientes trifásicas `i_a, i_b, i_c` [A] — **color estándar de fases** (a rojo, b verde, c azul).
3. (c) reactiva `q_s` y su referencia `q_s^\star` [kVAr].
4. (d) activa `p_s` y `p_s^\star=0` [kW].
5. (e) norma física de modulación `\|m\|_{fis}` + límite `2/\sqrt{3}` + marca de saturación.

### Figura DC — lado de continua / FV (`tiledlayout(4,1)`)
1. (a) `v_{dc}` (eje izq.) y desbalance `v_{dc1}-v_{dc2}` (eje der., `yyaxis`) [V].
2. (b) corrientes DC pulsantes `i_{dcp}, i_{dcn}` [A].
3. (c) potencia FV `p_{PV}` [kW].
4. (d) diodo `i_D` (izq.) y duty boost `d_{boost}` (der.).

### Detalle PWM (solo anexo / reproducibilidad)
Moduladora fase `a`, portadoras NPP, estado de conmutación, corrientes DC pulsantes y norma física.
Ventana corta ~4.5 ms. **No** va al cuerpo.

## Regla 2 — cómo mostrarlas (estilo IEEE)

- **Tipografía**: Times New Roman, `FontSize 8`, `LineWidth 0.9`.
- **Ancho**: `7.16 in` (doble columna IEEE). Alto ≈ 4.85 in (AC, 5 paneles) / 4.15 in (DC, 4 paneles).
- **Layout**: `tiledlayout` con `TileSpacing/Padding 'compact'`. **Sin título dentro de la figura.**
- Etiquetas de panel `(a),(b),…` arriba-izquierda, `FontSize 8`, peso normal.
- **Todo** `Interpreter 'latex'` (ejes, leyendas, labels).
- **Ejes**: `grid on` con `GridAlpha 0.24`, `Layer 'top'`, `LineWidth 0.6`, `box on`.
- **Eje x**: tiempo relativo al evento, `t-t_f [ms]`. Línea `xline(0,'--','$t_f$')` gris oscuro.
- **Leyendas**: `Box 'off'`, esquina NE, unidad en el label (`$i_{s,a}$ [p.u.]`).
- **Ejes dobles**: usar `yyaxis` y pintar cada eje Y del color de su traza.
- **Export**: PDF vectorial (`exportgraphics(..., 'ContentType','vector')`) **y** PNG
  (`'Resolution',300`). Nombres `fig_<campaña>_convertidor_ac.pdf` / `_dc.pdf`.

Un esqueleto reutilizable de script (paleta + helpers `panel_label`/`format_axes`) está en
`reference/skeleton_fig_convertidor.m`.

## Regla 3 — qué va al cuerpo vs anexo (contenido)

- Las **figuras detalladas del convertidor van al anexo**. El cuerpo lleva la tabla de protocolo
  + una frase que remite al anexo.
- Toda figura/resultado del convertidor declara **planta, caso, PLL y métrica**.
- Distinguir siempre **límite físico de modulación** vs **error de sincronización**: reportar
  corrida con y sin límite. La corrida sin límite lleva la frase obligatoria de que no representa
  una condición de operación realizable (solo separa degradación del sincronizador vs del actuador).
- En este repo el Cap. 7 es **PLL-only**: el convertidor es compuerta de validación funcional,
  no tesis de diseño de convertidor/FV/MPPT/filtro.

## Checklist antes de cerrar una figura de convertidor

- [ ] Cada traza usa el color de su magnitud (rojo I, verde V, azul m, naranjo P).
- [ ] Las trifásicas instantáneas usan color de fase (a rojo, b verde, c azul), no la familia.
- [ ] Referencias en marrón punteado, límites en gris.
- [ ] p.u. solo donde se compara desfase V–I; el resto en unidad física con la unidad en la leyenda.
- [ ] Ancho 7.16 in, Times 8 pt, sin título interno, grilla tenue, eje `t-t_f [ms]`.
- [ ] PDF vectorial + PNG 300 dpi exportados.
- [ ] Figura detallada en anexo, no en cuerpo; declara planta/caso/PLL/métrica.
