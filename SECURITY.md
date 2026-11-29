# Security Policy

## Deployment Boundary (Do NOT Expose to the Public Internet)

**NetOOB is strictly designed for isolated management VLANs, air-gapped networks, or private VPNs (e.g., WireGuard / Tailscale).**

**NEVER expose NetOOB directly to the public internet.**
By design, this software wraps raw system shells, SSH, Telnet, and hardware serial consoles behind a single Basic Auth credential (`ttyd` + `Caddy`). Exposing a "last resort" Out-of-Band management gateway to the open internet violates its fundamental threat model.

---

## Container Design Philosophy (Yes, It Breaks "Best Practices" on Purpose)

If you are here to complain that this container violates standard Docker "best practices"—save your breath:

* **"One process per container!"** — **No.** This is a self-contained emergency appliance, not a microservice. Running `Caddy`, `ttyd`, and `ser2net` in a single container over `127.0.0.1` guarantees zero inter-container networking failures when your host stack is half-dead.
* **"Why is it running as `root` instead of rootless?!"** — **Because we don't want `Permission denied` on `/dev/ttyUSB0` during a 3 AM outage.** Host serial device permissions (`dialout` GID mismatches across distros) are a classic failure point in rootless containers.
* **"Minimal attack surface?!"** — **It's literally a web-to-shell/serial bridge.** Trying to harden a "last resort" emergency shell box like a public-facing fintech API misses the entire point. Protect it at the network layer (management VLAN / VPN), not by crippling its ability to recover your gear.

---

## Vulnerability Disclosure & Support Policy

* **No Guaranteed Security Patches / No SLA**: This is a hobbyist/personal-use OSS project provided *"AS IS"* without warranty of any kind (see `LICENSE`).
* **Out of Scope**:
  * Vulnerabilities resulting from exposing NetOOB to untrusted networks or the public internet.
  * Remote Code Execution (RCE) or privilege escalation vectors inherent to configuring `cmd` endpoints or granting shell access via `ttyd`.
  * Upstream vulnerabilities in `Caddy`, `ttyd`, `ser2net`, or `Debian` (though rebuilding the image periodically picks up upstream base package updates).
* **Do Not File Security Advisories Expecting Urgent Fixes**: If a critical vulnerability is discovered in an upstream component, you are responsible for isolating your management network, rebuilding the container, or mitigating it at your network perimeter.

---

## セキュリティポリシー（日本語要約）

### 公開範囲に関する警告（インターネットに直接公開するな）
* **NetOOB は管理用VLAN・閉域網・プライベートVPN（WireGuard / Tailscale 等）の内部でのみ使用することを前提としています。**
* **いかなる理由があっても、本コンテナをインターネットに直接公開しないでください。** 設計上、生シェルやシリアルコンソールをシングルアカウントの Basic認証 だけでWeb公開するツールであり、不特定多数がアクセスできるネットワークに置くことは想定していません。

### コンテナ設計思想（「ベストプラクティス警察」お断り）

「コンテナのベストプラクティスを逸脱している」「1コンテナ1プロセス（最小の原則）を守れ」「ルートレス（non-root）で動かすべきだ」といった指摘は**すべて承知の上であえてやっています**。

* **「1コンテナ1プロセスにしろ！」→ 断る。** これはマイクロサービスではなく「緊急用アプライアンス」です。ホストのDockerネットワークが不調な土壇場でも `127.0.0.1` 完結で確実に動くことを最優先しています。
* **「なぜ `root` 実行なんだ！ルートレスにしろ！」→ 午前3時の障害対応中に `/dev/ttyUSB0` で `Permission denied` を食らいたくないからだ。** ホストとコンテナ間の `dialout` グループGID不一致によるシリアル接続失敗は、OOB機器において最も愚かな死因です。
* **「最小権限の原則！セキュリティ！」→ 最後の砦にセキュリティもへったくれもあるかコラ。** そもそも生シェルとシリアルコンソールをブラウザに繋ぐ緊急脱出ハッチです。アプリの権限を絞って肝心な時に機器を復旧できなくなるくらいなら、管理VLANやVPNのネットワーク境界で守ってください。

### 脆弱性報告・対応方針
* **パッチ提供・修正対応の保証はありません**: 本プロジェクトは個人開発のOSSであり、無保証（AS IS）で提供されます。
* **RCE（任意コード実行）等の報告について**: そもそも任意のシェルやコマンドをブラウザから叩くための「最後の砦」であり、ネットワーク境界で守られている前提です。外部公開を前提とした脆弱性報告や修正要求には対応しません。
* アップストリーム（`Caddy` / `ttyd` / `ser2net` / `Debian`）の更新を取り込みたい場合は、ご自身でイメージを再ビルドしてください。

