# Skills LCDA

Skills de agente (Claude Code) reutilizables del Laboratorio de Control Digital
Aplicado. Cada carpeta es una skill autocontenida con un `SKILL.md` que define
cuándo se activa y qué reglas aplica. La idea es la misma del resto del repo:
bloques pequeños, documentados y defendibles por separado, que el laboratorio
pueda reutilizar en docencia, validación interna e investigación.

## Skills disponibles

```text
skills/
  figuras-convertidor/      Convención de figuras de convertidor (IEEE/MDT): qué
                            señales mostrar, paneles y código de color por
                            magnitud física. Incluye esqueleto MATLAB.
  memoria-tecnica-udec/     Estándar UdeC (Prof. J. R. Espinoza) para memorias de
                            título y reportes técnicos de Ing. Eléctrica.
  escritura-por-secciones/  Flujo para escribir/reescribir documentos largos
                            sección por sección con el autor.
  seminario-lcda-presentacion/
                            Presentaciones Beamer de seminario LCDA,
                            construidas sección por sección con el autor:
                            ecuaciones, figuras, evidencia MATLAB y logos
                            DIE/LCDA.
  ieee-fetch/               Lee y descarga papers de IEEE Xplore con la sesión
                            autenticada del usuario (login institucional/VPN).
```

## Código de color de convertidores (resumen)

La convención central de `figuras-convertidor`, por si se necesita en otros
módulos del repo:

| Color | Magnitud | Ejemplos |
|---|---|---|
| Rojo | Corrientes | `i_s^{dq}`, `i_PV`, `i_D` |
| Verde | Voltajes | `v_dc`, `v_s^{dq}` |
| Azul | Moduladoras | `m_r^{dqb}`, `d_boost` |
| Naranjo | Potencias | `p_s`, `q_s`, `p_PV` |

Excepción: las señales **trifásicas instantáneas** usan color estándar de fase
(a rojo, b verde, c azul) para identificar cada fase.

## Instalación

Para que Claude Code las vea, enlazar o copiar a la carpeta de skills del
usuario:

```bash
# enlazar (recomendado, se mantiene sincronizado con el repo)
ln -s "$PWD"/skills/* ~/.claude/skills/

# o copiar
cp -R skills/* ~/.claude/skills/
```

## Notas

- `ieee-fetch` **nunca** maneja credenciales. El usuario aporta su propio acceso
  (SSO institucional o VPN); las cookies de sesión quedan en un perfil local
  ignorado por Git, fuera de este repositorio.
- `memoria-tecnica-udec` es de uso interno del laboratorio.
- Las skills del marketplace de Anthropic (matplotlib, scientific-*,
  citation-management, etc.) no se incluyen aquí por licencia de terceros.
