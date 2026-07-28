# Rutas agénticas LCDA

| Tarea | Ruta canónica | Evidencia |
|---|---|---|
| Usar un PLL simple | `modulos/pll/matlab/catalog` | tests de contrato |
| Usar PLL8 | `modulos/pll/pll8/matlab/src` | tests PLL8 |
| Auditar Texas | `modulos/pll/pll8/texas-f28335` | hashes y paridad |
| Usar fuente angular | `modulos/pll/matlab/angle_source` | interfaz v1 |
| Simular NPP FV | `convertidores/npp-pv` | capítulos y CSV livianos |
| Diseñar desacoplador | `controladores/desacoplador-estatico` | unit tests |
| Diseñar cascada DC | `controladores/cascada-dc` | unit tests |
| Ejecutar pruebas | `tests` | salida `matlab.unittest` |

## Relación con memoria-pll-gridfollowing

`zunihb/memoria-pll-gridfollowing` es el repositorio especializado del PLL8
y de la trazabilidad MATLAB–Texas. Este repositorio LCDA es el catálogo
integrador. Cuando se actualice un snapshot compartido deben coincidir sus
hashes antes de promoverlo.

## Salidas grandes

Las campañas se almacenan fuera de Git. En el repositorio solo se aceptan
manifiestos, tablas pequeñas y figuras necesarias para interpretar un
resultado.
