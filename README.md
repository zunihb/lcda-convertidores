# LCDA Convertidores

Repositorio de modelos, bancos de prueba y documentacion tecnica para
convertidores de potencia usados en el Laboratorio de Control Digital Aplicado.

El primer modulo disponible es un convertidor trifasico NPP con panel
fotovoltaico. La idea es mantener el nucleo del convertidor normal separado de
las extensiones de control, de modo que el modelo base pueda reutilizarse en
docencia, validacion interna e investigacion del laboratorio sin arrastrar
campanas pesadas ni asumir MPC como punto de partida.

## Modulos

```text
convertidores/
  npp-pv/       Convertidor NPP trifasico con panel FV.
modulos/
  pll/          PLLs, PLL8 y contrato angle_source.
controladores/
  desacoplador-estatico/
  cascada-dc/
skills/
  */            Skills de agente reutilizables para figuras, memoria,
                escritura por secciones, bibliografia y seminarios LCDA.
```

## Filosofia del repositorio

- El nucleo de cada convertidor debe ser pequeno, reproducible y documentado.
- Los controles, filtros y estudios aplicados se agregan como modulos o
  extensiones acopladas al convertidor.
- Los PLLs viven fuera de `convertidores/`, en `modulos/pll`, porque son bloques
  reutilizables por distintas topologias mediante el contrato comun
  `pll_out`/`angle_source`.
- Los controladores reutilizables viven en `controladores/`. Los scripts de
  capítulo conservan la evidencia completa, pero no son la API pública.
- El MPC queda como extension futura; no forma parte del cierre actual.
- GitHub guarda codigo, documentacion, tablas livianas y figuras seleccionadas.
- Archivos `.mat`, `.fig` y campanas completas se respaldan fuera de Git y se
  registran en manifiestos.

## Skills de agente

La carpeta `skills/` contiene contratos reutilizables para agentes de codigo
que trabajan con este repositorio. Cada skill es autocontenida y tiene un
`SKILL.md` con las reglas de activacion, el alcance tecnico y los recursos que
puede reutilizar. El catalogo completo esta en `skills/README.md`.

Skills disponibles:

```text
skills/
  figuras-convertidor/      Convencion de figuras de convertidor: paneles,
                            senales obligatorias, colores por magnitud fisica
                            y esqueleto MATLAB.
  memoria-tecnica-udec/     Estilo UdeC para memorias, reportes tecnicos,
                            ecuaciones, figuras, tablas y conclusiones.
  escritura-por-secciones/  Flujo para escribir o reescribir documentos largos
                            seccion por seccion con el autor.
  seminario-lcda-presentacion/
                            Presentaciones Beamer de seminario LCDA,
                            construidas seccion por seccion con ecuaciones,
                            figuras, evidencia MATLAB y logos DIE/LCDA.
  ieee-fetch/               Lectura y descarga de papers IEEE Xplore con la
                            sesion institucional del usuario.
```

Estas skills no reemplazan la documentacion tecnica del repo: la vuelven
operativa para tareas repetibles. Usarlas cuando se generen figuras,
presentaciones, secciones de memoria, revisiones bibliograficas o material de
defensa que deba mantener el estilo LCDA.

## Primer uso

Para correr el benchmark base del NPP FV:

```matlab
cd('/ruta/a/LCDA_Convertidores/convertidores/npp-pv/chapters/ch03_modelo_promedio_nominal/matlab')
report = run_lcda_npp_pv_base_benchmark();
```

El benchmark calcula un punto de operacion, simula el modelo conmutado y genera
figuras de sanidad para revisar enlace DC, panel FV, pulsos de rama DC, potencia
instantanea y voltajes AC del convertidor.

Para ejecutar cualquiera de las ocho estrategias PLL promovidas:

```matlab
addpath(genpath("modulos/pll/pll8/matlab/src"));
Ts = 20e-6;
t = (0:Ts:0.1).';
theta = 2*pi*50*t;
vabc = [cos(theta),cos(theta-2*pi/3),cos(theta+2*pi/3)];
pllOut = lcda_simulate_pll8(t,vabc,0);
```

## Tests locales

Los tests ligeros de arquitectura no requieren MATLAB:

```bash
./tests/run_static_tests.sh
```

Los tests MATLAB verifican el contrato del modulo comun `modulos/pll` y su
acople con el NPP FV, las ocho estrategias PLL8 y los controladores:

```bash
./tests/run_matlab_tests.sh
```

El runner busca `matlab` en el `PATH` y tambien en aplicaciones macOS tipo
`/Applications/MATLAB_R2025b.app/bin/matlab`. Si se necesita fijar otra ruta:

```bash
MATLAB_BIN=/ruta/a/matlab ./tests/run_matlab_tests.sh
```

También se puede usar el flujo reproducible de MATLAB:

```matlab
buildtool ci
```

## Ruta de crecimiento

1. Convertidor NPP FV base.
2. Modelo promedio y modelo conmutado auditados.
3. Modulo de control normal con desacoplador.
4. Filtro LCL y acople al modulo comun de PLLs discretos y PLL8.
5. Supervisor `abc`, filtros y estudios aplicados.
6. Extension MPC/control predictivo como etapa futura, fuera de esta entrega.

Cada etapa debe poder defenderse por separado.

## Repositorio especializado

La trazabilidad de investigación, los estudios livianos y la fuente
especializada del paquete MATLAB–Texas se mantienen en
[zunihb/memoria-pll-gridfollowing](https://github.com/zunihb/memoria-pll-gridfollowing).

## Licencia

El repositorio es público. Antes de etiquetar una versión estable debe
confirmarse una licencia explícita para el código original; las dependencias
de Texas Instruments C2000Ware no se redistribuyen.
