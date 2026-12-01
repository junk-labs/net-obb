# AGENTS.md — Instructions for AI Coding Agents

## Project Identity
**NetOOB** is an intentionally minimal, single-container Out-of-Band (OOB) management web console (`Caddy` + `ttyd` + `ser2net`) orchestrated solely by a lightweight `bash` entrypoint (`entrypoint.sh`).

## Strict Architectural Constraints (DO NOT VIOLATE)
When modifying, refactoring, or generating code in this repository, you MUST obey the following rules:

1. **NO New Runtime Dependencies**:
   - Do NOT introduce Python, Node.js, Go, Perl, `jq`, `yq`, or any database into `Dockerfile`.
   - Everything in `entrypoint.sh` MUST remain pure `bash` using standard coreutils (`sed`, `awk`, `tr`, `grep`).
2. **NO Frontend Frameworks or Complex UI**:
   - Do NOT add frontend frameworks, build steps, bundlers, or external UI libraries (e.g., React, Vue, Tailwind).
   - Keep the portal page as lightweight, dependency-free static HTML/CSS/JS.
3. **NO Feature Creep**:
   - Do NOT add multi-user authentication, RBAC, audit logging databases, metrics exporters (Prometheus), or REST APIs.
   - Do NOT add offline tarball bundling scripts.
4. **Preserve Backwards Compatibility**:
   - Keep `SERIAL_PORTS` environment variable syntax and `/etc/oob/endpoints.conf` TSV (tab-separated) format intact.
   - Respect user-mounted `/etc/caddy/Caddyfile` overrides without overwriting them.
5. **Minimal Diffs Only**:
   - Fix bugs or improve reliability with the smallest possible change. Do not rewrite working shell scripts just for stylistic preference.
6. **NO Over-Engineering or Extreme Edge-Case Hardening**:
   - Assume **NetOOB** runs within an isolated, trusted Out-of-Band management network (not exposed directly to the public internet).
   - Do NOT add paranoid input sanitization, convoluted shell-escaping wrappers, or complex defensive checks for implausible, extreme edge cases (e.g., adversarial environment variables or maliciously crafted config files by the host administrator).
   - Keep shell logic straightforward, readable, and focused on realistic operational scenarios.
