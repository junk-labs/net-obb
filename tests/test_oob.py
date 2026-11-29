import time
import urllib3
import requests
import os
from playwright.sync_api import sync_playwright

urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)

BASE_URL = "https://localhost:8443"
AUTH = ("admin", "TestPassword123!")
IS_CI = os.getenv("CI", "").lower() in {"1", "true", "yes"}

def test_auth_and_portal_rendering():
    # 1. Basic認証なしは 401
    r_unauth = requests.get(f"{BASE_URL}/", verify=False)
    assert r_unauth.status_code == 401

    # 2. ポータル画面の生成内容とHTMLエスケープの検証
    r = requests.get(f"{BASE_URL}/", auth=AUTH, verify=False)
    assert r.status_code == 200
    html = r.text

    # 特殊文字が正しくエスケープされているか
    assert 'Gateway &lt;Local&gt; &amp; &quot;Shell&quot;' in html
    assert '<Local>' not in html

    # 全エンドポイントと SERIAL_PORTS 環境変数分のバッジ・リンク生成確認
    for expected in [
        "Core Switch 01 (Serial)",
        "Rack UPS Monitor (Read-Only)",
        "Proxmox Node 01 (SSH)",
        "Backup NAS (SSH)",
        "Rack PDU (Telnet)",
        "Core Router Web UI",
        "Server 01 BMC / iLO",
        "UPS Network Card (GET/HEAD only)",
    ]:
        assert expected in html, f"Missing in portal HTML: {expected}"


def test_web_reverse_proxy():
    # 1. 末尾スラッシュなし (/router-ui) は 308 リダイレクト
    r_redir = requests.get(f"{BASE_URL}/router-ui", auth=AUTH, verify=False, allow_redirects=False)
    assert r_redir.status_code == 308
    assert r_redir.headers["Location"] == "/router-ui/"

    # 2. handle_path によるサブパスストリップ確認
    r_strip = requests.get(f"{BASE_URL}/router-ui/status/info", auth=AUTH, verify=False)
    assert r_strip.status_code == 200
    assert "PATH:/status/info" in r_strip.text

    # 3. 自己署名HTTPSアップストリームの疎通確認 (tls_insecure_skip_verify)
    r_tls = requests.get(f"{BASE_URL}/bmc-srv01/", auth=AUTH, verify=False)
    assert r_tls.status_code == 200

    # 4. ro モードのメソッド制限 (GET/HEADは200、POSTは403)
    assert requests.get(f"{BASE_URL}/ups-web/", auth=AUTH, verify=False).status_code == 200
    assert requests.head(f"{BASE_URL}/ups-web/", auth=AUTH, verify=False).status_code == 200
    r_post = requests.post(f"{BASE_URL}/ups-web/", auth=AUTH, verify=False)
    assert r_post.status_code == 403


def test_ttyd_sessions_and_serial():
    with sync_playwright() as p:
        browser = p.chromium.launch()
        context = browser.new_context(
            ignore_https_errors=True,
            http_credentials={"username": AUTH[0], "password": AUTH[1]},
        )
        page = context.new_page()

        def open_and_collect_ws(path: str, command: str | None = None, wait_ms: int = 1500) -> str:
            frames = []
            def on_ws(ws):
                ws.on("framereceived", lambda data: frames.append(
                    data.decode("utf-8", errors="ignore") if isinstance(data, bytes) else str(data)
                ))

            page.on("websocket", on_ws)
            page.goto(f"{BASE_URL}{path}")
            page.wait_for_timeout(wait_ms)
            if command:
                page.keyboard.type(command + "\n")
                page.wait_for_timeout(1000)
            page.remove_listener("websocket", on_ws)
            return "".join(frames)


        # 1. Cmd (パイプ付き・ro): 実行結果が出力されるか
        out_pipe = open_and_collect_ws("/pipe-cmd/")
        assert "POCKET_OOB_OK" in out_pipe

        # 2. Local Shell (rw): コマンド実行と出力確認
        out_shell = open_and_collect_ws("/local-shell/", "echo SHELL_EXEC_OK")
        assert "SHELL_EXEC_OK" in out_shell

        # 実機UARTのボーレート設定(tcsetattr等)がsocat仮想PTYでは再現できないためCIではスキップ
        if not IS_CI:
            # 3. Serial (rw): socatループバック経由で入力がエコーバックされるか
            out_serial_rw = open_and_collect_ws("/core-sw01/", "SERIAL_RW_PING")
            assert "SERIAL_RW_PING" in out_serial_rw

            # 4. Serial (ro): -W なしのためキーボード入力が無視されエコーバックされないか
            out_serial_ro = open_and_collect_ws("/ups-mon/", "SHOULD_NOT_ECHO")
            assert "SHOULD_NOT_ECHO" not in out_serial_ro

        # 5. SSH (カスタムポート2222 + 鍵認証 + accept-new)
        out_ssh = open_and_collect_ws("/nas-box/", "whoami", wait_ms=2000)
        assert "admin" in out_ssh

        # 6. Telnet (mock-target:23)
        out_telnet = open_and_collect_ws("/legacy-pdu/", "echo TELNET_SESSION_OK", wait_ms=2000)
        assert "TELNET_SESSION_OK" in out_telnet

        browser.close()
