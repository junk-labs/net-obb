# Stage 1: 非Alpine版 (Debianベース) の Caddy 公式イメージから単一バイナリを抽出
FROM caddy:2 AS caddy-builder

# Stage 2: 実行用最小イメージ (Debian 13 Trixie)
FROM debian:forky-slim

ENV DEBIAN_FRONTEND=noninteractive

# 各種プロトコル用の最小限クライアントを導入
# 1日1回ローリングリリース前提でビルドされるサーバー用コンテナなので確実に上流のパッチを取り込む
RUN apt-get update && apt-get upgrade -y --no-install-recommends && apt-get install -y --no-install-recommends \
    ser2net \
    ttyd \
    telnet \
    openssh-client \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && rm -rf /var/cache/apt/archives/*

# Caddy バイナリのコピー
COPY --from=caddy-builder /usr/bin/caddy /usr/local/bin/caddy

# 設定・永続化データ用ディレクトリ
RUN mkdir -p /etc/caddy /etc/oob /data /config /root/.ssh \
    && chmod 700 /root/.ssh

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 80 443

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD bash -c 'exec 3<>/dev/tcp/127.0.0.1/2019 && echo -e "GET /config/ HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n" >&3 && grep -q "200 OK" <&3' || exit 1

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
