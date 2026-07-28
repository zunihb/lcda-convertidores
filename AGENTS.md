# AGENTS.md

## Propósito

Repositorio público de componentes LCDA para convertidores de potencia,
sincronización y control.

## Arquitectura canónica

- Convertidores: `convertidores/`.
- PLL y fuentes angulares: `modulos/pll/`.
- Controladores reutilizables: `controladores/`.
- Pruebas: `tests/` y pruebas locales de cada módulo.
- Estudios/documentación: capítulos internos de cada convertidor.
- Rutas detalladas: `docs/RUTAS_AGENTICAS.md`.

## Reglas

1. Clasificar el cambio como PLL, convertidor, controlador, integración,
   plataforma embebida, prueba, documentación o limpieza.
2. Una API reutilizable no debe escribir figuras, CSV ni resultados por
   defecto.
3. No usar rutas absolutas de usuario ni depender de carpetas históricas.
4. No versionar `*.mat`, `outputs/`, ZIP, binarios CCS o campañas.
5. Mantener el contrato angular `reference_minus_estimated`.
6. Separar bloqueo, seguimiento práctico y operación del convertidor.
7. Todo componente nuevo requiere prueba de clase y documentación mínima.
8. Texas F28335 no incluye headers o librerías propietarias de C2000Ware.

## Verificación

```bash
./tests/run_static_tests.sh
./tests/run_matlab_tests.sh
```

Cuando `buildtool` esté disponible:

```matlab
buildtool ci
```
