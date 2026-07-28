# Snapshot MATLAB auditado

Fuente: `PMU25F_J_SYNC_V1_20260722_COMMON_EXTERNAL_PARK_Q_V1_REPRODUCIBLE.zip`.

SHA-256 del ZIP:
`4e8def3f745663a1c12b94928f6f9b9be598d0e59c60359abb1911d1e0aed8dc`.

Estos archivos son una copia de referencia inmutable. No se editan ni se
invocan como runners oficiales. La implementación V1 extrae y parametriza sus
ecuaciones mediante interfaces nuevas, conservando este snapshot para comparar
hashes y aritmética MATLAB--Texas.

`run_texas_mirror_campaign.m` contiene el núcleo de paridad de los seis PLL
fijos como funciones locales. Los archivos `vspf_*` y `vsp_msdft_*` contienen
los dos PLL de periodo variable.
