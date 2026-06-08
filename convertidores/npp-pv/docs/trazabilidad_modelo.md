# Trazabilidad del modelo NPP FV

Esta nota registra las convenciones tecnicas que usa el paquete LCDA para el
convertidor NPP FV. No depende de documentos externos: sirve como puente entre
el codigo, las figuras seleccionadas y el manual.

## Correspondencia tecnica

El circuito corresponde a un compensador de potencia reactiva basado en NPP,
apoyado por panel FV, rama boost, enlace DC partido y lado AC trifasico. El
repositorio conserva las siguientes senales:

- `iPV`, `vPV`: corriente y tension del panel.
- `iD`: corriente de diodo de la rama boost.
- `vdc1`, `vdc2`: enlace DC partido.
- `idcp`, `idcn`: corrientes hacia las ramas positiva y negativa del enlace.
- `s_rp`, `s_rn`: estados superiores e inferiores del NPP.
- `v_r^{abc}`: tension aplicada por el convertidor al lado AC.

Las relaciones discretas usadas en el conmutado son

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

El benchmark nominal usa:

- \(v_{dc}=650\) V.
- \(p_s=0\) W.
- \(v_s^a(t)=220\sqrt{2}\sin(\omega t)\).
- Compensacion capacitiva e inductiva en \(q_s=\pm5\) kVAr y \(q_s=\pm2\)
  kVAr.
- Rama de minima corriente de panel.

## Conmutacion y moduladoras

La portadora nominal del inversor usa `fn_r = 72`; para \(f_n=50\) Hz esto da
\(f_{sw,r}=72f_n=3.6\) kHz. La rama boost usa `fn_b = 80`, es decir
\(f_{sw,b}=4.0\) kHz.

El repositorio deja dos opciones de inyeccion de secuencia cero para la
moduladora del inversor:

- `third_harmonic`: modo por defecto LCDA, con tercer armonico explicito.
- `minmax`: desplazamiento por maximo y minimo de las tres moduladoras.

En el modo `minmax`:

\[
  m_0(t)=\frac{\max(\mathbf{m}_r(t))+\min(\mathbf{m}_r(t))}{2},
  \qquad
  \mathbf{m}_{r,0}(t)=\mathbf{m}_r(t)-m_0(t)\mathbf{1}.
\]

Ambos modos quedan disponibles para el modelo conmutado base, las figuras
promedio y el LCL mediante `zero_sequence_mode`.

## Figuras estandar

El contrato visual queda definido en `docs/figuras_estandar.md`. Cada caso
conmutado debe incluir, al menos:

1. `i_dcp`, `i_dcn`.
2. `i_D`.
3. `p_s`.
4. `|q_s|`.

Para el LCL se agrega ademas la separacion:

- corriente de red;
- corriente del convertidor;
- tension PCC;
- moduladoras y estado NPP.
