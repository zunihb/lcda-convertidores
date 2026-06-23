---
name: ieee-fetch
description: Lee, busca y descarga papers de IEEE Xplore (incluyendo PDFs tras paywall) usando Playwright con Google Chrome y la sesión autenticada del usuario. Úsala cuando el usuario pida abrir/leer/verificar/descargar un artículo de IEEE Xplore, validar valores o datos contra papers IEEE, o conseguir el BibTeX/metadata de una referencia IEEE. El usuario aporta su propio acceso (login institucional/SSO o VPN); la skill nunca maneja sus credenciales.
metadata:
  type: reference
---

# Leer y descargar papers de IEEE Xplore

Flujo para acceder a artículos de IEEE Xplore con la cuenta del usuario, descargar
los PDF y leerlos. El usuario inicia sesión a mano en una ventana real de Chrome;
esta skill nunca ve ni guarda contraseñas.

## Hechos clave (aprendidos a la mala)

- **Headless está BLOQUEADO** por IEEE (devuelve título vacío / página de bot). Hay
  que usar `headless: false` (headed) **con Google Chrome del sistema** (`channel: 'chrome'`),
  no el Chromium de Playwright.
- **El acceso al full-text** puede ser por **login personal**, **Institutional Sign In (SSO)**
  o **por IP (VPN universitaria)**. Si la página muestra el banner *"Need Full-Text access…
  CONTACT IEEE TO SUBSCRIBE"* y *"Personal Sign In"*, NO hay acceso: el usuario debe
  loguearse o conectar la VPN.
- **Perfil persistente**: las cookies se guardan en `<skilldir>/scripts/profile` (gitignore).
  Solo puede haber UNA instancia de Chrome sobre ese perfil a la vez → antes de cada corrida
  matar Chrome del perfil y borrar locks:
  `pkill -f "user-data-dir=.*scripts/profile"; rm -f scripts/profile/SingletonLock scripts/profile/SingletonCookie scripts/profile/SingletonSocket`
- **Lanzar siempre en background** (`run_in_background: true`); un `&` en un tool call
  foreground mata el proceso al cerrarse el shell.
- macOS no tiene `timeout`; no envolver node con él. zsh tira error con globs sin match
  (`profile/Singleton*`) → usar nombres explícitos.

## Requisitos

- Google Chrome instalado (`/Applications/Google Chrome.app`).
- Playwright para Node: `cd scripts && npm init -y && npm install playwright`
  (reusa navegadores cacheados; si pide `npx playwright install`, preferir `channel:'chrome'`
  para no descargar nada).

## Flujo recomendado: sesión continua (login + descarga en una sola corrida)

`scripts/session.js <arnumber> [<arnumber> ...]` hace todo:
1. Abre Chrome headed sobre el perfil persistente, navega a IEEE Xplore home.
2. Espera el centinela `/tmp/ieee_go` mientras el usuario inicia sesión a mano.
3. Cuando el usuario confirma, el asistente hace `touch /tmp/ieee_go`.
4. Verifica acceso y, por cada `arnumber`, ubica el iframe del visor (`stamp/stamp.jsp`)
   y descarga el PDF a `../refs/IEEE_<arnumber>.pdf` vía `ctx.request.get` (usa las cookies).

Pasos del asistente:
```bash
cd <skilldir>/scripts
pkill -f "user-data-dir=.*scripts/profile" 2>/dev/null; rm -f profile/SingletonLock profile/SingletonCookie profile/SingletonSocket /tmp/ieee_go 2>/dev/null
node session.js 7467498 6864814 4118328 > /tmp/pw_session.log 2>&1   # run_in_background:true
```
- Decirle al usuario que se loguee en la ventana (Institutional Sign In/SSO o VPN) y avise.
- Al confirmar: `touch /tmp/ieee_go`.
- Al terminar, leer los PDFs con la herramienta Read (soporta PDF; usar `pages` si >10 págs).

## El `arnumber`

Es el número del documento en la URL: `ieeexplore.ieee.org/document/<arnumber>`.
Obtenerlo con WebSearch (`allowed_domains:["ieexplore.ieee.org"]`) o pidiéndolo al usuario.

## Diagnóstico si falla

- Título vacío / sin contenido → estabas en headless; cambiar a headed + `channel:'chrome'`.
- Página deslogueada (muestra "Personal Sign In") → el usuario no completó login / no hay VPN.
  Tomar screenshot (`page.screenshot`) a `../refs/ieee_debug.png` y leerlo para ver el estado real.
- `Target page/context closed` al lanzar → quedó un Chrome previo sobre el perfil; matarlo y limpiar locks.
- PDF descargado pero `content-type` no es pdf o pesa <20 KB → es una página de paywall/HTML, no el PDF: revisar acceso.

## Solo descargar (perfil ya autenticado en una corrida previa)

`scripts/fetch.js <arnumber> ...` reusa el perfil sin pedir login. Útil si la sesión sigue
válida. Igual debe ir headed por el bloqueo de bots (si falla en headless, editar a headed).

## Notas

- Mantener el alcance acotado: leer los papers que el usuario necesita para su trabajo
  (al que tiene acceso legítimo), no descargas masivas.
- Para BibTeX/metadata no hace falta el PDF: con el DOI alcanza vía fuentes abiertas (Crossref)
  o la skill `citation-management`.
