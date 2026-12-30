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
| T1 | S3+S4+S6 | parent inline: deploy.yml + deploy-vps.sh + README | |
| T2 | S1+S2 | parent via SSH/CF API | n/a |
| T3 | S5 | parent via SSH/gh | n/a |
| T4 | S1-S6 | parent: verificación (DNS, TLS, forced command, workflow run) | n/a |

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
