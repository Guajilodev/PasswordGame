# Feature: repo-hardening

Securizar el repo Guajilodev/PasswordGame (público, estático, con deploy
automático a ovhGuaji): gobernanza de `main`, CI mínimo como check
requerido, hardening de Actions, features de seguridad de GitHub y
aprobación manual del deploy.

## Specs

S1 — Ruleset en `main` (repo personal → rulesets API, no branch
protection clásica): `pull_request` (1 aprobación,
dismiss_stale_reviews_on_push, require_code_owner_review,
allowed_merge_methods merge/squash/rebase), `required_status_checks`
estricto con contexto `checks`, `non_fast_forward`, `deletion`; bypass
solo Guajilodev (user 188079780, bypass_mode always).

S2 — `.github/CODEOWNERS`: `* @Guajilodev`.

S3 — CI (`.github/workflows/ci.yml`): en push a `main` y `pull_request`;
job `checks` (contexto requerido por S1); SIN acciones externas
(allowed_actions=local_only): checkout por `git fetch` en un step `run`;
`bash -n scripts/deploy-vps.sh`; parseo YAML de los workflows;
`bash scripts/test-deploy-smoke.sh` (título roto → smoke FAIL; títulos
ok → smoke PASS).

S4 — `SECURITY.md`: reporte privado vía GitHub private vulnerability
reporting.

S5 — Hardening de Actions: `allowed_actions=local_only`; permisos por
defecto de workflow `read` (sin aprobación de PRs); `permissions:
contents: read` en `deploy.yml` y `ci.yml`.

S6 — Deploy con aprobación manual: environment `production` con required
reviewer Guajilodev (prevent_self_review=false) y deployment branch
policy solo `main`; job `deploy` de `deploy.yml` con
`environment: production`; secrets movidos a nivel environment
`production` (`SSH_HOST`, `SSH_USER`, `SSH_KEY`, `SSH_KNOWN_HOSTS`) y
borrados los repo-level.

S7 — Features de seguridad: secret_scanning_non_provider_patterns
enabled, secret_scanning_validity_checks enabled, Dependabot alerts
(vulnerability-alerts) + dependabot_security_updates enabled, private
vulnerability reporting enabled, delete_branch_on_merge=true.

S8 — Verificación: ruleset activo listado; PR de prueba con check
`checks` verde; deploy con environment esperando aprobación → aprobado →
`DEPLOY OK`; sitio 200/404; settings efectivos; sin secretos repo-level.

## Tasks

| ID | Specs | Route | Commit |
|----|-------|-------|--------|
| R1 | S2+S3+S4+S5+S6 (archivos) | parent inline: CODEOWNERS, SECURITY.md, ci.yml, test-deploy-smoke.sh, deploy.yml | 4e333bf |
| R2 | S1+S5+S6+S7 (GitHub) | parent via gh api: ruleset, actions perms, environment+secrets, security features | n/a |
| R3 | S8 | parent: verificación (PR check, deploy approval, probes, settings) | n/a |

Risk: item 2 (permisos, secretos, guantes de deploy) y item 5 (CI/deploy).

## Log

L1 — "hay que securizar este repo"
L2 — Decisiones del usuario: alcance completo (ruleset + CODEOWNERS + CI +
SECURITY.md + hardening de Actions + features de seguridad) y deploy con
aprobación manual (environment en GitHub Actions).
L3 — Estado inicial: repo público, único colaborador Guajilodev (admin),
sin rulesets ni branch protection, Actions allowed_actions=all,
default_workflow_permissions por defecto, sin environments, sin
CODEOWNERS/SECURITY.md, dependabot_security_updates disabled; secret
scanning y push protection ya activos; deploy.yml sin `permissions` ni
`environment`; secretos SSH_* repo-level.
L4 — Modelo copiado de owasp-top-ten-labs: ruleset `master-protection`
(PR 1 aprobación + code owner + required_status_checks + non_fast_forward
+ deletion + bypass owner 188079780) y CI job `smoke`.
L5 — R1 (commit 4e333bf, PR #1): CODEOWNERS, SECURITY.md,
`ci.yml` (checkout con `git fetch` sin acciones, `bash -n`, YAML,
`test-deploy-smoke.sh`), `deploy.yml` con `environment: production`,
`permissions: contents: read`, y `scripts/test-deploy-smoke.sh`. CI
verde en el PR (52787586215) y en push (52788315727).
L6 — R2 (gh api): ruleset `main-protection` id 30907017 (pull_request 1
aprobación + code owner, required_status_checks estricto `checks`,
non_fast_forward, deletion, bypass user 188079780 always); Actions
`allowed_actions=local_only`, `default_workflow_permissions=read`,
`can_approve_pull_request_reviews=false`; environment `production` con
required reviewer Guajilodev (prevent_self_review=false) y branch policy
`main`; secrets repo-level borrados y movidos a environment `production`
(4); clave ed25519 de deploy rotada en el VPS (reemplazo de la línea
`passwordgame-deploy` en authorized_keys, quedan 2 líneas);
vulnerability-alerts + dependabot_security_updates + private
vulnerability reporting activos; delete_branch_on_merge=true.
secret_scanning_non_provider_patterns y validity_checks siguen
`disabled`: GitHub ignora el PATCH en este repo (no disponible).
L7 — R3: PR #1 mergeado (fd3ea34, bypass owner) → Deploy 52788036149
waiting → aprobado vía API → success `DEPLOY OK fd3ea34`; commit
e452ea9 (hide SECURITY.md en Caddyfile + README) → Deploy 52788315735
waiting → aprobado → success `DEPLOY OK e452ea9`. Probes: `/` y
`/admin.html` 200 ssl=0; `/.git/HEAD`, `/odd/tasks/repo-hardening.md`,
`/.github/CODEOWNERS`, `/scripts/test-deploy-smoke.sh`, `/SECURITY.md` →
404; secrets repo 0 / env 4.
L8 — Verificación: `gentle-ai-verify` independiente → PASS S1-S7; S8
PASS con 2 UNVERIFIED (features de secret scanning no disponibles;
probe SSH de authorized_keys bloqueado por el guard del harness — la
clave rotada queda probada por el deploy exitoso). Review nativo
lineage review-7ef2abb475faac26 (high, lenses risk/readability/
reliability): 2 rechazos de admisión del reviewer readability (payload
con múltiples objetos JSON; luego campo desconocido `reasons` — defecto
del modelo reviewer), tercer intento admitido → approved →
acknowledge-approved (burn). Advisory findings informativos:
R2-001..003, R3-CI-CHECK-DETERMINISM, R3-SMOKE-COVERAGE.
