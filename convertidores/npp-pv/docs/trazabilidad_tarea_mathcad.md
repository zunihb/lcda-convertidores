# Trazabilidad con tarea y pauta Mathcad

Esta nota registra de donde salen las ecuaciones, parametros y figuras base del
convertidor NPP FV usado en el repositorio LCDA. No reemplaza los PDF de curso;
solo deja una guia corta para que el laboratorio sepa que revisar.

## Documentos locales revisados

- `/Users/zuni/Downloads/main-14 (1).pdf`: respuesta en LaTeX de la tarea del
  compensador NPP FV con control normal y desacoplador.
- `/Users/zuni/Downloads/543811_CEM_2025_2_Tarea_3_Pauta_Desarrollo_MathCad-2.pdf`:
  pauta Mathcad con modelo promedio y modelo conmutado.
- `/Users/zuni/Downloads/543826_CNC_2026_1_Tarea_2_Enunciado.pdf`: enunciado
  del compensador NPP FV.

## Correspondencia tecnica

El circuito y las variables principales corresponden al compensador de potencia
reactiva basado en NPP apoyado por panel FV. El repositorio conserva las mismas
senales:

- `iPV`, `vPV`: corriente y tension del panel.
- `iD`: corriente de diodo de la rama boost.
- `vdc1`, `vdc2`: enlace DC partido.
- `idcp`, `idcn`: corrientes hacia las ramas positiva y negativa del enlace.
- `s_rp`, `s_rn`: estados superiores e inferiores del NPP.
- `v_r^{abc}`: tension aplicada por el convertidor al lado AC.

Las relaciones usadas en el codigo son las mismas de la tarea:

\[
  i_{dcp} = \mathbf{s}_{rp}^{T}\mathbf{i}_{s}^{abc}, \qquad
  i_{dcn} = \mathbf{s}_{rn}^{T}\mathbf{i}_{s}^{abc},
\]

\[
  i_D = (1-s_b)i_{PV},
\]

\[
  \mathbf{v}_{r}^{abc} =
  \mathbf{T}_{ln}
  \left(\mathbf{s}_{rp}v_{dc1}-\mathbf{s}_{rn}v_{dc2}\right).
\]

## Puntos de operacion base

El caso base de la tarea usa:

- \(v_{dc}=650\) V.
- \(p_s=0\) W.
- \(v_s^a(t)=220\sqrt{2}\sin(\omega t)\).
- Compensacion capacitiva de \(5\) kVAr y \(2\) kVAr.
- Rama de minima corriente de panel.

El repositorio mantiene esos puntos y agrega los espejos inductivos nominales
para revisar operacion como compensador en ambos sentidos:

- `q_s = +5 kVAr` capacitivo.
- `q_s = +2 kVAr` capacitivo.
- `q_s = -2 kVAr` inductivo.
- `q_s = -5 kVAr` inductivo.

## Conmutacion y moduladoras

La pauta Mathcad fija:

- `fn_r = 72` para el inversor NPP.
- `fn_b = 80` para la rama boost.
- Para \(f_n=50\) Hz, \(f_{sw,r}=72f_n=3.6\) kHz.

El repositorio deja dos opciones de inyeccion de secuencia cero para la
moduladora del inversor:

- `third_harmonic`: modo por defecto del laboratorio, con tercer armonico
  explicito.
- `minmax`: modo tipo pauta Mathcad/profesor, usando el desplazamiento por
  maximo y minimo de las tres moduladoras.

En el modo `minmax`:

\[
  m_0(t)=\frac{\max(\mathbf{m}_r(t))+\min(\mathbf{m}_r(t))}{2},
  \qquad
  \mathbf{m}_{r,0}(t)=\mathbf{m}_r(t)-m_0(t)\mathbf{1}.
\]

Esta es la forma que aparece en Mathcad como `sup`, `inf` y `seq0`. En el
codigo ambos modos quedan disponibles para el modelo conmutado base, las
figuras promedio y el LCL mediante `zero_sequence_mode`.

## Figuras obligatorias

El aspecto tipo tarea queda estandarizado en `docs/figuras_estandar.md`. Cada
caso conmutado debe incluir, al menos:

1. `i_dcp`, `i_dcn`.
2. `i_D`.
3. `p_s`.
4. `|q_s|`.

Para el LCL se agrega ademas la separacion:

- corriente de red;
- corriente del convertidor;
- tension PCC;
- moduladoras y estado NPP.
