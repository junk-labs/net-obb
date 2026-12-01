# Contributing to NetOOB

> **Note for Humans (and their AI Assistants):**
> Please read [`AGENTS.md`](./AGENTS.md) carefully before submitting a PR. Whether you write code by hand or use an AI coding agent, **you are responsible for understanding, reviewing, and keeping every single line of your diff minimal.** Unreviewed AI-generated massive patches will be closed without reading.

Thank you for your interest in **NetOOB**!
Before opening an issue or submitting a pull request, please read our core philosophy carefully.

## The Golden Rule: Keep It Brutally Simple

**NetOOB is a "last resort" Out-of-Band management gateway—do NOT bloat it.**

We strictly reject pull requests and feature requests that add complexity, external runtime dependencies, or heavy frameworks.

### Explicitly Rejected (Will Be Closed Immediately)
* **Web UI / Dashboards / SPAs**: No React, Vue, Tailwind, status graphs, or fancy frontends. Plain inline HTML links and raw `ttyd` terminals only.
* **Databases or Heavy Runtimes**: No SQLite, Redis, Python, Node.js, or Go wrappers inside the container. Pure `bash` + `ser2net` + `ttyd` + `Caddy` only.
* **Multi-User / RBAC / OAuth / OIDC**: Single Basic Auth credential only. You are the only one left when things break.
* **Offline Bundle Scripts**: No tarball generators or air-gapped installer scripts. Pull the image while your network is alive.
* **Translations / Localization PRs**: This project is developed in Japanese (`README.ja.md` is the canonical documentation). We do not accept translation PRs for other languages that the maintainer cannot review or maintain.
* **Massive Diffs / Paranoid Hardening**: No huge AI-generated rewrites or complex defensive checks for extreme, unrealistic edge cases. Keep PRs small, readable, and strictly scoped.

### What IS Welcome
* Bug fixes in `entrypoint.sh` (POSIX/Bash edge cases, quoting, signal handling).
* **Lightweight wrapper flags/options** for already-bundled `.deb` packages (e.g., enabling native `ser2net` logging or `ttyd` flags via simple config/env tweaks without adding dependencies).
* Image size reductions or minimal, non-intrusive security improvements in `Dockerfile` without breaking existing functionality.
* Documentation fixes and typo corrections in `README.md` / `README.en.md`.

If you want heavy enterprise features, **fork the repository** and build your own!

---

## コントリビュートガイドライン（日本語要約）

> **人間（およびAIアシスタント）へのお願い：**
> PRを出す前に必ず [`AGENTS.md`](./AGENTS.md) を熟読してください。手書きであれAI生成であれ、**すべての変更行を理解し、最小限の差分に留めるのは人間であるあなたの責任です。** AIに丸投げした未レビューの巨大パッチは読まずにクローズします。

**NetOOB は「真なる最後の砦」です。ごちゃごちゃと機能を足さないでください。**

### 即クローズ対象（受け付けないもの）
* リッチなダッシュボードやステータス画面の追加（生HTMLと生ターミナル以外は不要）
* Python / Node.js / DB などの重い依存関係の追加（Bash と既存バイナリだけで完結させる）
* マルチユーザー管理・権限分離・SSO連携（シングルユーザー前提）
* オフライン導入用スクリプトや巨大tarball生成機能（平時に pull して備えよ）
* 提供されていない言語への翻訳やローカライズ可能な仕組みの導入
* 極端なエッジケースへの過剰な防御処理や、AI丸投げによる巨大な差分（読めないPR）

バグ修正や `Dockerfile` のさらなる軽量化、ドキュメントの誤字修正に加え、 **すでにコンテナに同梱している `.deb` パッケージの設定変更・オプション渡しだけで実現できる範囲の軽いラッパー機能追加** のみ歓迎します。多機能なものが欲しい場合は、ぜひ **Fork** してご自身のプロジェクトとして育ててください。
