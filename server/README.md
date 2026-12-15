# 足迹 · 云同步服务端

「足迹」App 的真实云端快照仓库。数据落单个 JSON 文件，单用户场景足够（客户端负责 last-write-wins 合并）。

## 接口

- `GET /health` — 健康检查
- `GET /sync` — 拉取快照（无数据返回 `null`）
- `POST /sync` — 上传快照（body 为快照 JSON）

## 鉴权

设置环境变量 `SYNC_TOKEN` 后，`/sync` 要求请求头 `x-sync-token: <口令>`，不一致返回 `401`；`/health` 保持开放。

```bash
SYNC_TOKEN=你自己的一串口令 pm2 start server.js --name zuji-sync
# 已启动的进程：
SYNC_TOKEN=你自己的一串口令 pm2 restart zuji-sync --update-env
```

App 端在「我的 → 同步口令」里填同一个口令即可。未设置 `SYNC_TOKEN` 时服务端会打印告警，`/sync` 处于无鉴权状态（仅建议内网/临时调试）。

## 本地跑

```bash
npm install
npm start          # 默认 9095 端口，可用 PORT=xxxx 覆盖
```

## 部署到腾讯云 CVM（Ubuntu 22.04）

1. 安装 Node 20：

   ```bash
   curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
   sudo apt-get install -y nodejs
   node -v   # 确认 >= 20
   ```

2. 把本目录上传到服务器 `/opt/zuji-server`（scp / git 克隆 / 宝塔均可）。

3. 安装依赖并试跑：

   ```bash
   cd /opt/zuji-server
   npm install --production
   node server.js          # 确认能起来，Ctrl+C 退出
   ```

4. 用 pm2 常驻：

   ```bash
   sudo npm i -g pm2
   pm2 start server.js --name zuji-sync
   pm2 save
   pm2 startup             # 按提示执行它打印的那条命令
   ```

5. 腾讯云控制台 → 该 CVM → 安全组 → 放行入站 TCP 9095（或你改的端口）。

6. 验证：浏览器/curl 访问 `http://<你的公网IP>:9095/health`，应返回 `{"ok":true,...}`。

## 注意事项

- 当前为 HTTP 明文 + 共享口令鉴权，仅适合个人自用、低频同步。
- 若要在公网长期使用，建议再加 HTTPS（域名 + SSL），避免口令与快照被明文截获。
- 客户端支持删除墓碑（`deletedAt`）：删除后同步会把墓碑带到云端，避免旧设备把已删条目「复活」。
- 快照合并逻辑在客户端（`lib/sync/sync_models.dart` 的 `SyncSnapshot.merge`），服务端只存最新的合并结果。
