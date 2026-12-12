#!/usr/bin/env bash
# 在腾讯云 Ubuntu 服务器上执行：一键部署「足迹」云同步服务端。
# 用法：把 server.js / package.json / deploy.sh 一起放到服务器某目录，然后 bash deploy.sh
set -e

APP_DIR=/opt/zuji-server
PORT=${PORT:-8080}
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"

echo "==> 1/4 检查 Node"
if ! command -v node >/dev/null 2>&1; then
  echo "    未检测到 Node，安装 Node 20 ..."
  curl -fsSL https://deb.nodesource.com/setup_20.x | $SUDO -E bash -
  $SUDO apt-get install -y nodejs
else
  echo "    Node $(node -v) 已就绪"
fi

echo "==> 2/4 放置代码到 $APP_DIR"
$SUDO mkdir -p "$APP_DIR"
$SUDO cp "$SCRIPT_DIR/server.js" "$SCRIPT_DIR/package.json" "$APP_DIR/"

echo "==> 3/4 安装依赖"
cd "$APP_DIR"
$SUDO npm install --production --no-audit --no-fund

echo "==> 4/4 pm2 常驻"
if ! command -v pm2 >/dev/null 2>&1; then
  $SUDO npm i -g pm2
fi
$SUDO env PATH="$PATH" pm2 delete zuji-sync >/dev/null 2>&1 || true
$SUDO env PATH="$PATH" pm2 start server.js --name zuji-sync
$SUDO env PATH="$PATH" pm2 save

echo ""
echo "部署完成。请确认腾讯云安全组已放行 TCP $PORT。"
echo "本机验证：curl http://127.0.0.1:$PORT/health"
echo "外网验证：curl http://<你的公网IP>:$PORT/health"
