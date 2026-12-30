# Política de seguridad

## Reporte de vulnerabilidades

Usá el reporte privado de vulnerabilidades de GitHub:
https://github.com/Guajilodev/PasswordGame/security/advisories/new
(Private vulnerability reporting, activado en el repo). No abras issues
públicos para vulnerabilidades.

## Alcance

- El sitio es estático (`index.html`, `admin.html`): sin backend ni datos
  de usuarios. Reportá XSS/inyección en el HTML, exposición de rutas
  internas del repo por el servidor, o problemas del pipeline de deploy
  (`.github/workflows/`, `scripts/deploy-vps.sh`) y de los permisos del
  repo.
- Nunca commitees secretos: el repo tiene secret scanning con push
  protection activo.
