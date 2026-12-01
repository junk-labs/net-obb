# NetOOB — All-in-One Lightweight Web Console for Network Out-of-Band Management

> **Language Notice / 正本について**:
> [日本語ドキュメント (Japanese)](./README.md) is the **official source of truth** for this project.
> This English `README.md` is an **AI-translated reference provided without warranty**. If any discrepancies exist between the English and Japanese documentation, **the Japanese version prevails**. We also do not accept localization/translation PRs for other languages.

**A zero-external-dependency, single-container Out-of-Band (OOB) Management Web Console** built specifically for **network infrastructure** (routers, L2/L3 switches, firewalls, PDUs, UPSs, and bastion hosts).

Powered by `Caddy`, `ttyd`, and `ser2net`, it consolidates **RS-232C/USB Serial Consoles**, **SSH Bastion hops**, **Legacy Telnet** into a single browser-accessible portal protected by HTTPS and Basic Authentication—no dedicated terminal client or internet connection required during an outage.

## Why NetOOB?
When a core switch hangs or a BGP session drops, you need a rock-solid "last resort" console box that:
* **Never depends on the outside world**: Runs 100% self-contained in air-gapped management VLANs using Caddy's internal self-signed CA.
* **Speaks every network gear protocol**: Connects to modern boxes via SSH, legacy switches/PDUs via Telnet, and bricked routers via hardware Serial (`ser2net`)—all from one browser tab.
* **Runs on tiny hardware**: Lightweight enough for an old Raspberry Pi, NanoPi, or repurposed thin client sitting in your rack.

<img width="2977" height="1770" alt="{57E30FD8-C093-45A0-BEA3-A0651302120B}" src="https://github.com/user-attachments/assets/ef21c9f1-b33b-4d06-8562-986af83404d8" />

---

## Philosophy & Non-Goals

* **No Fancy Dashboards, No Bloat**: You won't find flashy status charts, React SPAs, databases, or user management GUIs here. NetOOB serves a dead-simple static HTML list of links straight into raw `ttyd` terminals. When your network is on fire, the last thing you want is your OOB console crashing due to a frontend asset failure or database lock. *(Honestly, keeping it brutally simple also means zero UI maintenance—and that makes it indestructible.)*
* **No Offline Installation Support**: We do not provide offline tarball bundles, air-gapped installer scripts, or offline package mirrors. An Out-of-Band console is something you prepare *before* an outage happens—pull the image from GHCR while your network is healthy.
* **No Multi-User Support / RBAC**: There is only a single Basic Auth credential (`BASIC_AUTH_USER` / `BASIC_AUTH_PASS`), and `ser2net` is configured with `kickolduser: true` by default. NetOOB is built for solo homelabs or the final emergency when **you are the only one left to fix it**.
* **No Alpine-based Image**: *"Where's the Alpine variant?"* — **Build it yourself.** We intentionally use `debian:forky-slim` for rock-solid glibc compatibility and zero musl edge-case surprises when your network is dying. The image is already tiny enough; if you want to shave off 30MB, fork it.
* **No Exotic Runtimes Support**: *We don't care (though here's a Podman Quadlet).* *"Where are the Helm charts / K8s manifests?"* — **It's a standard OCI container image. Run it however the hell you want.** We default to Docker Compose (`compose.yaml`) simply because when everything is broken at 3 AM, you want a battle-tested tool that fits your muscle memory and just works. That said, since daemonless **rootful Podman + systemd (Quadlet)** is also great for a "last resort" box, we tossed an **unsupported** sample in [`netoob.container.example`](./netoob.container.example). You're on your own if it breaks.
* ~~**No semantic versioned releases ever (LineageOS-style date tags + Eternal `:latest`):** We do not manually cut `v1.0.0` tags or write release notes.~~
  * **"Remember when I said I wouldn't release versioned updates? I lied."**
  * ...Well, we're still never doing pretentious Semantic Versioning (`x.y.z`) or writing release notes. However, since we decided to add minor wrapper tweaks for bundled `.deb` packages, we introduced our own dead-simple revision scheme.
  * Scheduled GitHub Actions builds automatically publish **`v<CONFIG_REV>.<BUGFIX>-<YYYYMMDD>-<BUILD>` (e.g., `:v0.0-20261201-1`)** alongside `:latest`:
    * **First number (`CONFIG_REV`)**: Incremented when config specs change (e.g., adding new env vars or options).
    * **Second number (`BUGFIX`)**: Incremented when an obvious bug is fixed.
    * **`YYYYMMDD-BUILD`**: The build date and CI auto-incremented build number.
  * **Retention & Branching Policy**: We do not maintain release branches or long-term image hosting for past versions (at most, we'll slap a Git tag on the repo). Furthermore, **our CI pipeline automatically prunes old images, keeping only the ~30 most recent builds on GHCR**. If you need to pin an older build permanently, mirror it to your own registry or back it up with `docker save`.
  * **Backward Compatibility**: Changes are **strictly additive in principle**—unless an upstream package drops a feature, we won't remove existing flags or options, so your old `endpoints.conf` will keep working. *(Though if maintaining that ever becomes a pain in the ass, I might pull another "I lied" on this too, lol. And on the off chance I ever really want to make breaking changes, I'll just spin up a brand-new repo instead of breaking this one—stay tuned ♥)*
  * If you want a changelog, read `git log`.
* **No bare-metal installation support:** We do not provide host setup scripts, `.deb` packages, or instructions to install `Caddy`, `ttyd`, and `ser2net` directly onto bare metal. The whole point of an OOB gateway is reproducibility—spinning up an identical environment in seconds via `docker compose up -d` regardless of how crusty or freshly wiped the host OS is. If you want it on bare metal, read the `Dockerfile` and build it yourself.
* **No architectures other than `x86_64` (`amd64`) and `aarch64` (`arm64`):** Between rack servers, cheap x64 thin clients, and modern 64-bit Raspberry Pis, these two architectures cover every practical OOB host. We will not waste CI minutes or debug binary quirks for 32-bit ARM (`armv7`), RISC-V, or anything else. If you want to run this on museum hardware, compile it yourself.

---

## Architecture

```text
[Browser]
   │  HTTPS (Caddy TLS + Basic Auth)
   ▼
[Caddy :443] ── / ──────────────► Auto-generated Unified Portal
   ├─ /core-sw01/ ─────────► [ttyd] ─► [ser2net] ─► /dev/ttyS0 (Serial)
   ├─ /ups-mon/ ───────────► [ttyd] ─► [ser2net] ─► /dev/ttyUSB0 (Read-Only Serial)
   ├─ /pve-node01/ ────────► [ttyd] ─► ssh root@192.168.1.10 (SSH Bastion)
   ├─ /legacy-pdu/ ────────► [ttyd] ─► telnet 192.168.1.254 23 (Telnet)
   └─ /local-shell/ ───────► [ttyd] ─► /bin/bash (Gateway Local Shell)
```

---

## Quick Start

### 1. Create `endpoints.conf` (Optional)
Define your endpoints using **Tab-separated (`\t`)** columns (consecutive tabs are allowed for visual alignment). See [`endpoints.conf.example`](./endpoints.conf.example).

```tsv
# type	url_path	target_or_command	mode	label
serial	core-sw01	/dev/ttyS0:115200	rw	Core Switch 01
ssh	pve-node01	root@192.168.1.10	rw	Proxmox Host 01
telnet	legacy-pdu	192.168.1.254:23	ro	Rack PDU (Read-Only)
cmd	local-shell	/bin/bash	rw	Gateway Shell
```

### 2. Create `compose.yaml`

```yaml
services:
  oob-gateway:
    image: ghcr.io/junk-labs/net-obb:latest
    container_name: netoob
    restart: unless-stopped
    ports:
      - "443:443"
    # Optional: remove 'devices' if using SSH/Telnet/CMD only
    devices:
      - "/dev/ttyS0:/dev/ttyS0"
    environment:
      HOST_NAMES: "192.168.1.250,oob.local"
      TLS_MODE: "internal"
      BASIC_AUTH_USER: "admin"
      BASIC_AUTH_PASS: "ChangeThisStrongPassword!"
    volumes:
      - caddy_data:/data
      - caddy_config:/config
      - ./endpoints.conf:/etc/oob/endpoints.conf:ro
      # Optional: mount SSH private key for passwordless SSH targets
      # - ~/.ssh/id_ed25519:/root/.ssh/id_ed25519:ro

volumes:
  caddy_data:
  caddy_config:
```

### 3. Start the Gateway

```bash
docker compose up -d
```

Navigate to `https://192.168.1.250` in your browser.

---

## Configuration Reference

### Environment Variables

| Variable | Required | Default | Description |
| :--- | :---: | :--- | :--- |
| `HOST_NAMES` | No | `localhost,127.0.0.1` | Comma-separated IPs or hostnames served by Caddy. |
| `TLS_MODE` | No | `internal` | `internal` (self-signed CA), `acme` (Let's Encrypt/ZeroSSL), or `off` (HTTP only). |
| `BASIC_AUTH_USER` | No | `admin` | Username for HTTP Basic Authentication. |
| `BASIC_AUTH_PASS` | No | `changeme` | Plaintext password for HTTP Basic Authentication (hashed at startup). |

### `endpoints.conf` Format (TSV)

Define endpoints using **Tab-separated (`\t`)** columns (consecutive tabs are allowed for visual alignment):

`<type>	<url_path>	<target_or_command>	<mode>	<display_label>`

| Type | Target Format | Example | Description |
| :--- | :--- | :--- | :--- |
| `serial` | `<dev>[:<spec>]` | `/dev/ttyS0:115200` or `/dev/ttyUSB0:9600e71` | Exposes local serial device via `ser2net`. Numeric baud rates default to `n81`. |
| `ssh` | `<user@host>[:<port>]` | `root@192.168.1.10` or `admin@10.0.0.5:2222` | Connects via OpenSSH (`StrictHostKeyChecking=accept-new`). |
| `telnet` | `<host>[:<port>]` | `192.168.1.254:23` | Connects via `telnet -E` (escape char disabled). |
| `cmd` | `<shell_command>` | `/bin/bash` | Executes any command inside the gateway container (pipes `\|` supported). |
| `web` | `<http(s)://host[:port]>` | `https://192.168.1.50` | Simple subpath reverse proxy (`handle_path`). Upstream self-signed/expired TLS errors are **ignored by default** (`tls_insecure_skip_verify`). `ro` blocks non-GET/HEAD methods. |

* **`<mode>`**: `rw` (interactive read/write, default) or `ro` (read-only view mode).

> **Limitation on `web` endpoints**: NetOOB simply strips the URL prefix (`/<url_path>/`) and forwards requests—it **does NOT rewrite HTML/JS body contents**. Upstream web UIs that hardcode root-relative asset/API paths (e.g., `/static/app.js` or `/api/login`) will break under a subpath. For those picky appliances, mount a custom `/etc/caddy/Caddyfile` and route them via subdomains instead.


---

## Customizing Caddy / Certificates

NetOOB separates its generated Caddy configuration into two files:
* `/etc/caddy/endpoints.caddy` — **Always auto-generated** from `endpoints.conf` (contains the portal page and `handle` routes).
* `/etc/caddy/Caddyfile` — Server-level settings (TLS, domain names, Basic Auth). Auto-generated only if not mounted by the user.
* **Switch `TLS_MODE`**: Use `internal` (default offline self-signed CA), `acme` (public domains), or `off` (HTTP behind another proxy).
* **Custom `Caddyfile`**: If you mount your own `/etc/caddy/Caddyfile` (e.g., to bring your own TLS certificates or add IP restrictions), simply add **`import /etc/caddy/endpoints.caddy`** inside your site block and everything will wire up automatically:

```caddyfile
# Example: my-custom.Caddyfile
console.example.internal {
    tls /certs/server.crt /certs/server.key

    # Import all auto-generated portal & endpoint routes
    import /etc/caddy/endpoints.caddy
}
```

To trust Caddy's auto-generated self-signed root certificate on your client PC:
```bash
docker cp netoob:/data/caddy/pki/authorities/local/root.crt ./oob-root.crt
```

---

## Extending the Image (Use Case Examples)

To keep the official image minimal and lightweight, specialized hardware/management CLI tools are not pre-installed. However, because the `cmd` endpoint type can wrap any CLI tool into a web terminal, you can easily build your own custom image on top of this one:

```dockerfile
FROM ghcr.io/<your-username>/<repo-name>:latest

RUN apt-get update && apt-get install -y --no-install-recommends \
    ipmitool \
    picocom \
    snmp \
    && rm -rf /var/lib/apt/lists/*
```

With `ipmitool` added, you can expose **IPMI Serial-over-LAN (SOL)** consoles directly in `endpoints.conf` (TSV):

```tsv
cmd	srv01-sol	ipmitool -I lanplus -H 192.168.1.50 -U admin -P password sol activate	rw	Server 01 (IPMI SOL)
```

---

## Disclaimer & Ultimate Fallback

Couldn't recover your network because NetOOB itself was down or misconfigured?
**Thanks for using NetOOB!** ❤️

Now look beside your rack—**see that light-blue Cisco console cable lying there? Plug it straight into your laptop and get to work.**
*(And maybe test your OOB path during peacetime next time, yeah?)*

---

## Credits & AI Disclosure

❤️ **99% crafted by Gemini living inside Google Search** — conceived, architected, and documented through an iterative conversation, with the remaining 1% being human laziness and battle-hardened OOB philosophy.

*(If you're the type to scoff "Tch, AI slop" and close the tab—go right ahead, this repo will gladly filter you out. For everyone else who just wants a dead-simple, indestructible `bash` + `Caddy` + `ttyd` + `ser2net` glue container that works when everything else is on fire, welcome aboard.)*

---

## License

MIT License
