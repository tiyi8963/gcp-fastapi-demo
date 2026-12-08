#!/bin/bash
set -e

APP_DIR="/opt/fastapi-app"
MD="http://metadata.google.internal/computeMetadata/v1/instance/attributes"

# 1. 從 VM Metadata 讀取設定值（未設定則套用預設值）
REPO_URL=$(curl -sf -H "Metadata-Flavor: Google" "$MD/REPO_URL")
APP_BRANCH=$(curl -sf -H "Metadata-Flavor: Google" "$MD/APP_BRANCH" || echo "main")
APP_PORT=$(curl -sf -H "Metadata-Flavor: Google" "$MD/APP_PORT" || echo "8000")
SUPABASE_URL=$(curl -sf -H "Metadata-Flavor: Google" "$MD/SUPABASE_URL" || true)
SUPABASE_KEY=$(curl -sf -H "Metadata-Flavor: Google" "$MD/SUPABASE_KEY" || true)

# 2. 安裝 git 與 uv（已安裝過就直接跳過，重開機更快）
command -v git >/dev/null || (apt-get update -y && apt-get install -y git curl)
[ -x /usr/local/bin/uv ] || curl -LsSf https://astral.sh/uv/install.sh | env UV_INSTALL_DIR="/usr/local/bin" sh

# 3. 首次開機 git clone；之後每次重開機自動 git pull 最新程式碼
if [ ! -d "$APP_DIR/.git" ]; then
  git clone --branch "$APP_BRANCH" "$REPO_URL" "$APP_DIR"
else
  git -C "$APP_DIR" fetch origin
  git -C "$APP_DIR" reset --hard "origin/$APP_BRANCH"
fi

# 4. 用 uv 同步套件、寫入環境變數，並註冊為 systemd 背景服務
cd "$APP_DIR" && /usr/local/bin/uv sync
printf "SUPABASE_URL=%s\nSUPABASE_KEY=%s\n" "$SUPABASE_URL" "$SUPABASE_KEY" > /etc/fastapi-app.env

cat > /etc/systemd/system/fastapi-app.service <<EOF
[Unit]
Description=FastAPI App
After=network-online.target
[Service]
WorkingDirectory=$APP_DIR
EnvironmentFile=/etc/fastapi-app.env
ExecStart=$APP_DIR/.venv/bin/uvicorn main:app --host 0.0.0.0 --port $APP_PORT
Restart=always
[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload && systemctl enable --now fastapi-app.service && systemctl restart fastapi-app.service
