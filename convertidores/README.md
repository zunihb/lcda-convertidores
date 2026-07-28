# Convertidores LCDA

Los modelos de planta viven en esta carpeta. Cada topología debe mantener
separados el modelo, los controladores y la fuente angular.

## Disponibles

- `npp-pv/`: convertidor trifásico NPP con fuente fotovoltaica, variantes
  promedio y conmutada, extensión LCL y validaciones operacionales.

Los PLL reutilizables viven en `modulos/pll/`. Los controladores reutilizables
viven en `controladores/`. Los capítulos del NPP conservan estudios y
evidencia, pero no son la ubicación canónica de una interfaz común.
