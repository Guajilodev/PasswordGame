# Feature: ovh-deploy

Publicar PasswordQuest (index.html + admin.html, estático puro) en ovhGuaji:
https://passwordgame.guajilodev.com con deploy automático por GitHub Actions.

## Specs

S1 — Caddy (ovhGuaji): bloque `passwordgame.guajilodev.com` con TLS DNS-01
cloudflare (`{env.CF_API_TOKEN}`, `resolvers 1.1.1.1`), `root *
/var/www/guajilodev/PasswordGame` y `file_server` con `hide` de `.git`,
`.github`, `odd`, `.atl`, `.engram`, `scripts`, `README.md`. `/` sirve
index.html y `/admin.html` el admin.

S2 — DNS: A record `passwordgame.guajilodev.com` → 57.131.138.18 en
Cloudflare, DNS only (sin proxy), creado con el CF_API_TOKEN de Caddy
desde ovhGuaji sin imprimir el token.

S3 — CD (`.github/workflows/deploy.yml`): push a `main` → SSH a ovhGuaji
(secrets `SSH_HOST`/`SSH_USER`/`SSH_KEY`), forced command, timeout 10 min.

S4 — `scripts/deploy-vps.sh` (root, desde el checkout
`/var/www/guajilodev/PasswordGame`): `git fetch origin main` +
`checkout -B main origin/main`; `caddy validate` + reload; smoke HTTP
contra `https://passwordgame.guajilodev.com` (index 200 con marcador
"PasswordQuest", admin 200); en fallo: `git reset --hard` al commit previo
y exit 1.

S5 — Lado VPS: clave ed25519 dedicada en
`/home/deployer/.ssh/authorized_keys`
(`command="sudo bash /var/www/guajilodev/PasswordGame/scripts/deploy-vps.sh"`,no-pty,no-port-forwarding,no-agent-forwarding,no-X11-forwarding)
+ `/etc/sudoers.d/passwordgame-deploy` NOPASSWD acotado a ese script;
secrets en GitHub via `gh`; la privada nunca se imprime.

S6 — Docs: `README.md` con sección de despliegue (arquitectura, setup
único, rollback).

## Tasks

| ID | Specs | Route | Commit |
|----|-------|-------|--------|
| T1 | S3+S4+S6 | parent inline: deploy.yml + deploy-vps.sh + README | 2b71247 + 4758ca7 |
| T2 | S1+S2 | parent via SSH/CF API | n/a |
| T3 | S5 | parent via SSH/gh | n/a |
| T4 | S1-S6 | parent: verificación (DNS, TLS, forced command, workflow run) | n/a — run 52785516478 success |

## Log

L1 — "ahora pasemos a ovh este proyecto"
L2 — Decisiones del usuario: dominio `passwordgame.guajilodev.com`; deploy
automático por GitHub Actions; clave SSH instalada por el parent vía script
staged (autorización explícita); A record creado por el parent con el
CF_API_TOKEN de Caddy en el VPS.
L3 — Estado inicial: repo público Guajilodev/PasswordGame, rama `main`, sin
workflows, sin secrets, sin rulesets. VPS ovhGuaji (57.131.138.18): Caddy
v2.11.9, TLS DNS-01 cloudflare; sitios guajilodev.com y
labot10.guajilodev.com; usuario `deployer` con forced command solo para
owasp-top-ten-labs; `/var/www/guajilodev/` con nexoayuda y
owasp-top-ten-labs.
L4 — Patrón tomado de owasp-top-ten-labs `odd/tasks/cicd-pipeline.md`:
workflow ssh con forced command; `deploy-vps.sh` root; sudoers acotado.
Lección L8 de owasp: tras el merge a main, el checkout del VPS debe
sincronizarse una vez a mano antes de que el forced command pueda
encontrar `scripts/deploy-vps.sh`.
L5 — T1: commit 2b71247 (deploy.yml, deploy-vps.sh, README, este doc).
T2: clone en `/var/www/guajilodev/PasswordGame`, bloque Caddy agregado con
backup del Caddyfile, `caddy validate` OK + reload + `systemctl is-active
caddy` = active; A record `passwordgame.guajilodev.com` → 57.131.138.18
(DNS only) creado con CF_API_TOKEN (API `/client/v4`). Probes: dig →
57.131.138.18; HTTPS index 200 ssl=0, admin 200, `/.git/HEAD` 404.
L6 — T3: par ed25519 en `/tmp` (privada nunca impresa; borrada al final),
pública instalada vía script staged autorizado en
`/home/deployer/.ssh/authorized_keys` con forced command + no-pty y
sudoers `/etc/sudoers.d/passwordgame-deploy` (visudo parsed OK); secrets
GH `SSH_HOST`/`SSH_USER`/`SSH_KEY`/`SSH_KNOWN_HOSTS` (known_hosts pineado
del host key ed25519). Forced command probado: error de bash "No such
file" porque `scripts/deploy-vps.sh` aún no está en main (llega con el
merge).
L7 — Review nativo lineage `review-ea3c6701b90ee416` (lenses risk,
resilience, reliability, readability; tier high; budget corrección 103):
3 BLOCKER (`R3-SMOKE-ERREXIT`, `R4-smoke-last-status-masks-failures`,
`R4-stale-origin-main`) → corrección 18 líneas en commit 4758ca7 (cada
assert del smoke retorna explícito; `git fetch` + `checkout -B main
FETCH_HEAD`) → validator dirigido aprobó → `acknowledge-approved`
(burn, `gentle-ai.review-acknowledged/v1`). Advisory no-bloqueantes:
`R2-001..003`, `R3-ROLLBACK-FAILURE-PATH`, `R3-SETUP-SECRET-MISMATCH`,
`R4-no-concurrency-serialization`, `R4-no-rollback-pre-smoke` (refuted).
Fix de smoke probado inline: título roto → FAIL; título bueno → PASS.
L8 — Pendiente: merge/push a main es decisión humana. Después: sync único
del checkout del VPS a origin/main (bootstrap del script), rerun del
workflow si el primer run falló, y verificar `DEPLOY OK`.
L9 — Incidentes del proceso: assess/inspect exigen `baseRef` completo (40
chars) + committedOnly; el binding del capture debe pasarse exacto
(`validationRequest.schema` sin URL; hash 146bf76c…); el launch de
`gentle-ai-verify` fue rechazado por admisión (sin declaración `Risk:
item N` reconocible en la tarea) y la regla es no reintentar → verificación
inline hecha por el parent.
L10 — Cierre E2E: push de `feat/ovh-deploy` (pre-sync del checkout del
VPS a 0b4999b para evitar el bootstrap circular), merge fast-forward a
`main` y push `b3419ce..0b4999b` → run 52785516478 del workflow Deploy:
conclusion success, log `DEPLOY OK 0b4999b`. Probes post-deploy: dig →
57.131.138.18; `/` y `/admin.html` 200 ssl=0 con sus títulos;
`/.git/HEAD`, `/odd/tasks/ovh-deploy.md`, `/scripts/deploy-vps.sh`,
`/README.md`, `/.github/workflows/deploy.yml` → 404; checkout del VPS en
0b4999b limpio; caddy active.
