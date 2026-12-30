# PasswordQuest (PasswordGame)

Juego de contraseñas estático: `index.html` (jugador) y `admin.html`
(administración). Sin backend: todo corre en el navegador.

## Sitio

- Producción: https://passwordgame.guajilodev.com (ovhGuaji, Caddy estático)

## Despliegue

Caddy sirve el checkout de producción `/var/www/guajilodev/PasswordGame`
con `file_server`, ocultando `.git`, `.github`, `odd`, `.atl`, `.engram`,
`scripts` y `README.md`.

Bloque del Caddyfile:

```
passwordgame.guajilodev.com {
	tls {
		dns cloudflare {env.CF_API_TOKEN}
		resolvers 1.1.1.1
	}
	root * /var/www/guajilodev/PasswordGame
	file_server {
		hide .git .github odd .atl .engram scripts README.md
	}
}
```

DNS: A record `passwordgame.guajilodev.com` → `57.131.138.18` en
Cloudflare, DNS only (sin proxy).

### Automático (GitHub Actions)

Al pushear a `main`, `.github/workflows/deploy.yml` abre una conexión SSH a
ovhGuaji como `deployer`; el forced command corre
`sudo bash /var/www/guajilodev/PasswordGame/scripts/deploy-vps.sh` como
root: actualiza `main`, valida el Caddyfile, recarga Caddy y corre el smoke
(`/` y `/admin.html` con sus títulos, `.git/HEAD` 404). Si el smoke falla,
`git reset --hard` al commit previo y exit 1.

### Setup único en el VPS

```bash
# 1. Checkout de producción
sudo git clone https://github.com/Guajilodev/PasswordGame.git /var/www/guajilodev/PasswordGame

# 2. Clave de deploy: línea restringida en /home/deployer/.ssh/authorized_keys
#    command="sudo bash /var/www/guajilodev/PasswordGame/scripts/deploy-vps.sh",no-pty,no-port-forwarding,no-agent-forwarding,no-X11-forwarding ssh-ed25519 <clave> passwordgame-deploy

# 3. sudoers acotado
echo 'deployer ALL=(root) NOPASSWD: /bin/bash /var/www/guajilodev/PasswordGame/scripts/deploy-vps.sh' \
  | sudo tee /etc/sudoers.d/passwordgame-deploy
sudo chmod 0440 /etc/sudoers.d/passwordgame-deploy
```

Secrets del repo (GitHub → Settings → Secrets): `SSH_HOST`, `SSH_USER`,
`SSH_KEY`, `SSH_KNOWN_HOSTS`.

Nota: tras cambiar `scripts/deploy-vps.sh` en el repo, el checkout del VPS
debe quedar en `main` una vez (el forced command ejecuta el script del
checkout, no el de GitHub).
