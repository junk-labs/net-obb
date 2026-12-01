# NetOOB — ネットワーク機器OOB管理用 総合軽量Webコンソール

[English Documentation (AI-translated reference)](./README.en.md)

> **ドキュメントの正本（Source of Truth）について**:
> このプロジェクトは日本語で開発されており、**本ドキュメント（`README.md`）を正とします**。英語版ドキュメント（`README.md`）は AI 翻訳による無保証の参考資料として用意されたものであるため、万が一内容に矛盾がある場合は日本語版が優先されます。また、他言語へのローカライズ（翻訳PR等）にも対応しません。

ルーター・L2/L3スイッチ・ファイアウォール・PDU・UPS・管理用サーバーなど、**ネットワーク機器のアウトオブバンド管理** を HTTPS ＋ Basic認証付きの単一ポータル画面にまとめます。障害発生時でも専用クライアントソフトやインターネット接続なしで、ブラウザさえあれば即座に全機器へアクセスできます。

## なぜ NetOOB なのか？（設計思想）
コアルーターのハングアップや設定ミスによる通信断など、「最後の砦」となる管理用端末には以下の要件が求められます。

* **外部環境に一切依存しない**: デフォルトで Caddy 内蔵の自己署名CAを使用するため、閉域の管理VLANやインターネット断絶環境でも確実に動作します。
* **新旧あらゆるネットワーク機器に対応**: 現行機器への **SSH**、古いスイッチやPDUへの **Telnet**、そしてネットワークが死んだ機器への **物理シリアルコンソール（`ser2net`）** を1つの画面からシームレスに叩けます。
* **非力なハードウェアで軽快に動作**: ラックの片隅に置いた Raspberry Pi や中古の省スペースPC・シンクライアントでも余裕で稼働する超軽量設計です。

<img width="2977" height="1770" alt="{57E30FD8-C093-45A0-BEA3-A0651302120B}" src="https://github.com/user-attachments/assets/ef21c9f1-b33b-4d06-8562-986af83404d8" />

---

## 設計哲学（あえてやらないこと）

* **煌びやかなダッシュボードは一切ありません**: リアルタイムのグラフ表示、リッチなSPA画面、データベース、ユーザー管理GUIといった機能は提供しません。NetOOB が提供するのは、**質素な静的HTMLのリンク一覧と、生（なま）のWebターミナルだけ**です。ネットワーク全体が炎上している緊急時に、OOB管理画面自体がフロントエンドの依存関係エラーやDBロックで落ちる事態は絶対に避けなければなりません。**「真なる最後の砦」として最も壊れにくい構造を突き詰めた結果、徹底的なシンプルさに辿り着きました。** *(※本音：UIを作り込むのが面倒なだけですが、結果として一番頑丈になりました。)*
* **オフライン環境での新規インストール手順は提供しません**: オフライン持ち込み用の巨大tarball配布や、閉域網向けインストーラースクリプトの面倒は見ません。**「OOB管理基盤は障害が起きる前の平時に構築しておくもの」**です。回線が生きているうちに GHCR から `docker compose pull` して備えておいてください。
* **マルチユーザー管理・権限分離はしません**: 認証はシングルアカウントの Basic認証 のみで、`ser2net` も後勝ち（`kickolduser: true`）設定です。NetOOB は1人ホームラボ、もしくは障害の最終局面——**「最後に頼れるのはお前ひとりだけ」という状況**を想定しているため、複数人向けの機能は今後も足しません。
* **Alpine版イメージは作りません**: 「Alpineベース版はないの？」——**てめえで作れ！！** 緊急時の土壇場で musl libc 固有の謎挙動にハマるリスクを避け、枯れた安定性を取るためにあえて `debian:forky-slim` を採用しています。これでも十分軽量なので、あと数十MB削りたい人は好きに Fork して作ってください。
* **Docker以外のランタイムには対応しません（rootful な Podman Quadlet はサンプル扱い）**: 「K8s マニフェストや Helm チャートはないんですか？」——**ただの標準 OCI コンテナイメージなんだから、好きに動かしたらいいがな。** 基本を Docker Compose（`compose.yaml`）にしているのも、結局のところ「最後の砦」として一番手に馴染んでいて、緊急時に脳死状態でもサッと扱えるからです。とはいえ、デーモンレスな **rootful Podman + systemd (Quadlet)** も相性が良いので、**サポート対象外（無保証）のサンプル**として [`netoob.container.example`](./netoob.container.example) だけは置いておきます。動かなかったら自分で直してください。
* ~~**セマンティックバージョニングによる正式リリースは一生やりません（LineageOS方式の日付ビルド＋永遠の `:latest`）**: `v1.0.0` のような手動のタグ切りやリリースノート作成は行いません。~~
  * **「バージョンアップしないと言ったな？あれは嘘だ。」**
  * ……とはいえ、気取ったセマンティックバージョニング（`x.y.z`）やリリースノート作成を一生やらない方針は変わりません。ただ、同梱している `.deb` パッケージの設定ラッパー機能などを少しだけ足したくなったため、設定ファイルの互換性やバグ修正の世代を識別する**Emacs方式の雑なリビジョン番号**を導入しました。
  * GitHub Actions の定期ビルドによって、**`v<世代>-<ビルド日付>-<ビルド番号>`（例: `:v0-20261201-1`）** と **`:latest`** が自動で発行・更新され続けます。先頭の `v0` は設定仕様が変わったか明らかなバグを直した時だけ `+1` します。変更履歴が欲しければ `git log` を見ろ。特定時点のイメージに固定したい場合は、このタグかイメージダイジェスト（`@sha256:...`）を指定してください。
* **ベアメタル環境への直接インストール手順は提供しません**: ホストOSに直接 `Caddy` や `ttyd`、`ser2net` を入れるセットアップスクリプトやパッケージ配布は行いません。ホスト側がどんなに古いディストリビューションでも、あるいは再インストール直後の更地でも、`docker compose up -d` 一発で同じ環境が立ち上がる再現性こそが OOB 管理の生命線だからです。生環境に直接入れたいなら `Dockerfile` を読んで勝手にビルドしろ。
* **`x86_64`（amd64）と `aarch64`（arm64）以外のアーキテクチャには対応しません**: ラックマウントサーバーや中古シンクライアント（x64）、そして現代の Raspberry Pi（64bit）があれば OOB 端末のハードウェアは事足ります。32bit ARM（`armv7`）や RISC-V などのビルド時間の無駄や依存バイナリの互換性問題には一切付き合いません。骨董品ハードウェアで動かしたいなら自分でビルドしてください。

---

### もしかしたらやるかもしれないこと（Future Ideas）

※以下は「いつか気が向いたらやるかも」レベルのメモであり、**実装を保証するものではありません**。本コンテナの「シンプルで壊れない最後の砦」という設計思想を守るため、**「すでにコンテナに詰めている `.deb` パッケージの設定変更・オプション渡しだけで実現できる範囲」**に絞って検討しています。（PRやアイデアの提案は歓迎しますが、設計思想から外れる重厚長大な機能は容赦なく却下します。）

* [ ] **`ser2net` のシリアルロギング有効化フラグ**: `endpoints.conf` のオプションで、シリアル機器のモニタリングログをファイルに吐き出せるようにする。
* [ ] **その他同梱パッケージの便利フラグ追加**: `ttyd` や `Caddy` のよく使われる起動オプションを環境変数から軽くいじれるようにする。

---

## アーキテクチャ

```text
[ブラウザ]
   │  HTTPS (Caddy TLS + Basic認証)
   ▼
[Caddy :443] ── / ──────────────► 自動生成ポータル画面
   ├─ /core-sw01/ ─────────► [ttyd] ─► [ser2net] ─► /dev/ttyS0 (シリアル)
   ├─ /ups-mon/ ───────────► [ttyd] ─► [ser2net] ─► /dev/ttyUSB0 (閲覧専用シリアル)
   ├─ /pve-node01/ ────────► [ttyd] ─► ssh root@192.168.1.10 (SSH踏み台)
   ├─ /legacy-pdu/ ────────► [ttyd] ─► telnet 192.168.1.254 23 (Telnet)
   └─ /local-shell/ ───────► [ttyd] ─► /bin/bash (ゲートウェイ自身のシェル)
```

---

## クイックスタート

### 1. `endpoints.conf` の作成（任意）
各項目を **タブ（`\t`）** で区切って記述します（インデントを揃えるために連続したタブを打っても自動で正規化されます）。[`endpoints.conf.example`](./endpoints.conf.example) も参照してください。

```tsv
# 種別	URLパス	接続先・コマンド	モード	表示ラベル
serial	core-sw01	/dev/ttyS0:115200	rw	Core Switch 01
ssh	pve-node01	root@192.168.1.10	rw	Proxmox Host 01
telnet	legacy-pdu	192.168.1.254:23	ro	Rack PDU (閲覧専用)
cmd	local-shell	/bin/bash		rw	Gateway Shell
```

### 2. `compose.yaml` の作成

```yaml
services:
  oob-gateway:
    image: ghcr.io/junk-labs/net-obb:latest
    container_name: netoob
    restart: unless-stopped
    ports:
      - "443:443"
    # シリアル機器を使わない場合は devices セクションごと削除可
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
      # SSH踏み台で秘密鍵を使う場合はマウント（読み取り専用）
      # - ~/.ssh/id_ed25519:/root/.ssh/id_ed25519:ro

volumes:
  caddy_data:
  caddy_config:
```

### 3. コンテナの起動

```bash
docker compose up -d
```

ブラウザで `https://192.168.1` にアクセスします。

---

## 設定リファレンス

### 環境変数

| 変数名 | 必須 | デフォルト値 | 説明 |
| :--- | :---: | :--- | :--- |
| `HOST_NAMES` | 任意 | `localhost,127.0.0.1` | Caddy が待ち受けるIPアドレスまたはホスト名（カンマ区切り）。 |
| `TLS_MODE` | 任意 | `internal` | `internal`（自己署名CA）、`acme`（Let's Encrypt等で自動取得）、`off`（HTTPのみ）。 |
| `BASIC_AUTH_USER` | 任意 | `admin` | HTTP Basic認証のユーザー名。 |
| `BASIC_AUTH_PASS` | 任意 | `changeme` | HTTP Basic認証の平文パスワード（起動時に自動ハッシュ化）。 |

### `endpoints.conf` の書式（タブ区切り / TSV）

各項目を **タブ（`\t`）** で区切って記述します（インデントを揃えるために連続したタブを打っても自動で正規化されます）。

`<種別>	<URLパス>	<接続先・コマンド>	<モード>	<表示ラベル>`

| 種別 | ターゲット書式 | 指定例 | 説明 |
| :--- | :--- | :--- | :--- |
| `serial` | `<デバイス>[:<設定>]` | `/dev/ttyS0:115200` または `/dev/ttyUSB0:9600e71` | `ser2net` 経由でシリアルデバイスを公開。数字のみの場合は `n81` を自動補完。 |
| `ssh` | `<user@host>[:<port>]` | `root@192.168.1.10` または `admin@10.0.0.5:2222` | OpenSSH で接続（`StrictHostKeyChecking=accept-new` 付与）。 |
| `telnet` | `<host>[:<port>]` | `192.168.1.254:23` | `telnet -E`（エスケープ文字無効化）で接続。 |
| `cmd` | `<コマンド>` | `/bin/bash` | コンテナ内で任意のコマンドを実行（パイプ `\|` も使用可能）。 |
| `web` | `<http(s)://host[:port]>` | `https://192.168.1.50` | 簡易リバースプロキシ（パスプレフィックス除去）。接続先が `https://` の場合、**上位のオレオレ証明書・期限切れエラーをデフォルトで握りつぶします**（`tls_insecure_skip_verify`）。`ro` 指定時は GET/HEAD 以外を `403` で弾きます。 |

* **`<モード>`**: `rw`（読み書き可能・デフォルト）または `ro`（閲覧専用モード）。

> **`web` 種別の制限事項（割り切り仕様）**: NetOOB は URL のプレフィックス（`/<URLパス>/`）を剥がしてそのまま転送するだけで、**レスポンスの HTML や JS 内部のパス書き換え（ボディリライト）は一切行いません**。そのため、機器側の Web UI がルート相対パス（`/static/app.js` や `/api/login` など）をハードコードしている場合は画面が崩れたり動かなくなったりします。そうした行儀の悪い管理画面を繋ぎたい場合は、独自の `/etc/caddy/Caddyfile` をマウントしてサブドメインでルーティングしてください。

---

## 証明書および Caddy 設定のカスタマイズ

NetOOB は Caddy の自動生成設定を以下の2ファイルに分離しています。
* `/etc/caddy/endpoints.caddy` — `endpoints.conf` から**起動時に毎回自動生成**される接続先ルーティング＆ポータル画面定義
* `/etc/caddy/Caddyfile` — サーバー全体設定（TLS・ホスト名・Basic認証）。ユーザーがマウントしていない場合のみ自動生成
* **`TLS_MODE` による切り替え**: `internal`（デフォルト・自己署名CA）、`acme`（パブリックドメイン自動取得）、`off`（前段プロキシ向けの平文HTTP動作）を選択可能です。
* **独自 `Caddyfile` のマウント**: 独自証明書やIP制限、サブドメインルーティング等を使いたい場合は、独自の `/etc/caddy/Caddyfile` をマウントした上で、サイトブロック内に **`import /etc/caddy/endpoints.caddy`** を1行書いておけば接続先設定がそのまま引き継がれて綺麗に動きます。

```caddyfile
# 例: my-custom.Caddyfile
console.example.internal {
    tls /certs/server.crt /certs/server.key

    # 自動生成されたポータル画面＆全エンドポイントのルーティングを読み込む
    import /etc/caddy/endpoints.caddy
}
```

自己署名ルート証明書をクライアントPCに信頼登録する場合は以下で取り出せます：
```bash
docker cp netoob:/data/caddy/pki/authorities/local/root.crt ./oob-root.crt
```

---

## イメージの拡張・応用ユースケース

公式イメージの軽量さを保つため、特定のハードウェア管理用CLIツールなどは同梱していません。しかし、`cmd` 種別を使えば任意のコマンドをWebターミナル化できるため、本イメージをベース（`FROM`）にして必要なツールを追加したカスタムイメージを作るとさらに便利です。

```dockerfile
FROM ghcr.io/<your-username>/<repo-name>:latest

RUN apt-get update && apt-get install -y --no-install-recommends \
    ipmitool \
    picocom \
    snmp \
    && rm -rf /var/lib/apt/lists/*
```

例えば `ipmitool` を追加すれば、`endpoints.conf`（タブ区切り）に以下のように書くだけで **IPMI Serial-over-LAN (SOL)** をブラウザから直接操作できるようになります。

```tsv
cmd	srv01-sol	ipmitool -I lanplus -H 192.168.1.50 -U admin -P password sol activate	rw	Server 01 (IPMI SOL)
```
---

## 免責事項と「真の最終手段」

**「NetOOB 自体が落ちていて復旧作業ができなかった」だって？**
**使ってくれてありがとね！** ❤️

**ほら、ラックの横に水色のCiscoコンソールケーブル（きしめん）が転がってるだろ？ 黙ってノートPCに直結しろや。**
*(※あと、OOB経路の疎通テストは障害が起きる前の普段からちゃんとしとけ。)*

---

## クレジット（Credits & AI Disclosure）

❤️ **このリポジトリの内容の99%は、Google検索画面に住む Gemini によって作成されました。**（残りの1%は人間の横着さと「最後の砦」への開き直りで構成されています。）

※「なんだAIスロップかよ、ちっ」と思った方は、ここでブラウザバックしていただければお互い平和に過ごせます。中身は枯れた定番ツール（`Caddy` + `ttyd` + `ser2net`）を薄い `bash` で繋いだだけの実用品なので、本当に「最後の砦」が欲しい方だけどうぞ。

---

## ライセンス

MIT License
