# Feature: ci-smoke-hardening

Endurecer el check requerido de CI y el smoke de deploy a partir de los
advisory findings del review de repo-hardening: runner y toolchain de CI
deterministas, testeo del merge real en PRs, cobertura del smoke sobre
todas las rutas ocultas, y documentación de los límites aceptados de
gobernanza.

## Specs

S1 — `.github/workflows/ci.yml` corre en `runs-on: ubuntu-24.04` (imagen
fija, no `ubuntu-latest`).

S2 — El step de checks verifica explícitamente `python3` y el módulo
`yaml` con un mensaje que nombre lo que falta, antes de parsear los
workflows.

S3 — En `pull_request` el checkout fetchea `refs/pull/<número>/merge` (el
resultado del merge con `main`), no `refs/pull/<número>/head`; en `push` a
`main`, `$GITHUB_REF`.

S4 — `smoke()` asserta 404 para cada ruta oculta que existe en el
checkout: `.git/HEAD`, `.github/CODEOWNERS`, `scripts/deploy-vps.sh`,
`README.md`, `SECURITY.md` y cada `odd/tasks/*.md` enumerado del checkout
(un doc de tarea nuevo queda cubierto sin editar el smoke); el test cubre
un checkout con un doc propio (`odd/tasks/zz-custom.md`) respondiendo 200 →
FAIL.

S5 — `scripts/test-deploy-smoke.sh` cubre en negativo: título de `/` roto
→ FAIL; título de `/admin.html` roto → FAIL; ruta oculta respondiendo 200
→ FAIL; y los dos casos buenos → PASS.

S6 — La extracción de `smoke()` en el test usa marcadores explícitos en
`scripts/deploy-vps.sh` (`# smoke:begin` / `# smoke:end`); si faltan los
marcadores o el bloque extraído está vacío, el test falla en vez de correr
sobre una función truncada.

S7 — `README.md` (sección Gobernanza y seguridad) documenta los límites
aceptados: (a) `secret_scanning_non_provider_patterns` y
`secret_scanning_validity_checks` siguen deshabilitados porque GitHub
ignora el PATCH en este repo; (b) el ruleset tiene bypass `always` para el
dueño y el environment `production` mantiene `prevent_self_review=false`,
así que la aprobación del deploy la da el dueño (decisión explícita).

S8 — Verificación: `bash -n scripts/deploy-vps.sh`, parseo YAML de
`.github/workflows/ci.yml` y `.github/workflows/deploy.yml`,
`bash scripts/test-deploy-smoke.sh` verde con los casos nuevos, y el
documento del feature con la evidencia de cada tarea.

## Tasks

| ID | Specs | Route | Commit |
|----|-------|-------|--------|
| T1 | S1+S2+S3 | parent inline: `.github/workflows/ci.yml` | c713856 |
| T2 | S4+S5+S6 | parent inline test-first: `scripts/deploy-vps.sh`, `scripts/test-deploy-smoke.sh` | c8e8d46, reabierta: (pendiente) |
| T3 | S7 | parent inline: `README.md` | 5739428 |

Risk: item 5 (CI, check requerido de `main` y script de deploy).

## Log

L1 — "si" (respuesta a "¿Querés que los convierta en tareas y los revise
antes de tocar nada?", sobre la propuesta de convertir los advisory
findings `R3-CI-CHECK-DETERMINISM`, `R3-SMOKE-COVERAGE` y `R2-001..003` en
tareas).
L2 — Respuestas al cuestionario: alcance "W1 + W2 + W3"; gate de deploy
"Mantener como está" (`prevent_self_review=false` se mantiene y se
documenta en W3).
L3 — Los textos originales de las claims del reviewer
(`review-7ef2abb475faac26`) no quedaron guardados y el lineage ya no está
en el inventario nativo (cerrado con `acknowledge-approved`): los specs de
W1/W2/W3 se derivan de la reconstrucción sobre el código (`ci.yml`,
`deploy-vps.sh`, `test-deploy-smoke.sh`) y fueron aprobados en L2.
L4 — T1 (c713856): `runs-on: ubuntu-24.04`; chequeo explícito de
`python3` y del módulo `yaml` con mensaje `FAIL: ...` antes del parseo; en
`pull_request` el checkout fetchea `refs/pull/N/merge`. Verificación: YAML
parsea, sin cambio de comportamiento en push a `main`.
L5 — T2 (c8e8d46), test-first: test nuevo escrito primero → RED
(`FAIL: smoke:begin/smoke:end markers not found`); luego marcadores
`# smoke:begin` / `# smoke:end` y `smoke()` con loop de 404 sobre 7 rutas
(`/.git/HEAD`, `/.github/CODEOWNERS`, `/odd/tasks/ovh-deploy.md`,
`/odd/tasks/repo-hardening.md`, `/scripts/deploy-vps.sh`, `/README.md`,
`/SECURITY.md`) → GREEN: good PASS, bad FAIL, admin_bad FAIL, hidden_public
FAIL. Diferencial contra `HEAD~` : smoke viejo con `CODEOWNERS` público →
PASS; smoke nuevo → FAIL. `bash -n scripts/deploy-vps.sh` OK.
L6 — T3 (5739428): README documenta `refs/pull/N/merge`, runner fijo,
alcance del smoke y sección "Límites aceptados" (secret scanning
non-provider/validity deshabilitados por GitHub; bypass `always` del dueño
y `prevent_self_review=false` como decisión explícita). `bash
scripts/test-deploy-smoke.sh` verde, `bash -n` OK, YAML OK.
L7 — Review nativo lineage `review-e66fc147dcd686f5` (tier high, escalado
item 5, lenses review-risk / review-readability / review-reliability):
3 modelos (nan/hy4 ×2, nan/glm5.3-flash), APPROVED → `acknowledge-approved`
(`gentle-ai.review-acknowledged/v1`, authority burned). Sin correcciones.
Advisory informativos (no bloquean, no reabren): R2-001 (README dice
`odd/tasks/*.md` pero el smoke enumera dos docs fijos; el nuevo
`ci-smoke-hardening.md` no está en el loop), R2-002 (el mock `curl()` del
test toma el último argumento como URL: supuesto no documentado), R2-003
(guard del test falla si hay un comentario entre `}` y `# smoke:end`),
R3-001 (`refs/pull/N/merge` ausente → git falla sin mensaje propio),
R3-002 (sólo 1 de 7 rutas se prueba respondiendo 200), R3-003 (mismo hueco
de R2-001 por el lado del harness), R3-004 (sólo YAML parsea los cambios
del workflow: sin aserción barata del pin/ref/preflights).
L8 — Verificación independiente `gentle-ai-verify`: S1-S8 MET, checks
autorizados verdes (`bash -n`, YAML parse, `test-deploy-smoke.sh`),
probes negativos de S6 (sin marcadores → rc 1; bloque vacío → rc 1).
Observación fuera de spec: `deploy.yml:19` sigue en `ubuntu-latest`.
L9 — "hacelo" (respuesta a la propuesta de cerrar el hueco R2-001/R3-003:
enumerar `odd/tasks/*.md` del checkout en vez de lista fija de dos docs).
Requirement change: se reescribe S4 y se reabre T2. Test-first: casos
`odd_public` y `custom_doc` (checkout scratch con `odd/tasks/zz-custom.md`)
→ RED `FAIL: case=custom_doc want=FAIL got=PASS`; luego `smoke()` arma
`hidden=(...)` + loop `for f in odd/tasks/*.md` (`[ -e "$f" ] || continue`)
→ GREEN 6/6 (`good` PASS, `bad`/`admin_bad`/`hidden_public`/`odd_public`/
`custom_doc` FAIL), `bash -n` y YAML OK. README actualizado.
L10 — Review nativo lineage `review-f0671bd9d96c11a0` (high, escalado item 5,
lenses review-risk / review-reliability; forecast 2 model_runs, ejecutado):
APPROVED → `acknowledge-approved` (authority burned). Advisory informativo:
R3-001 (`deploy-vps.sh:34-38`: si el glob `odd/tasks/*.md` no matchea, el
guard `[ -e ]` descarta los probes de task docs en silencio; en el deploy
real el cwd es `/var/www/guajilodev/PasswordGame`, un checkout completo).
