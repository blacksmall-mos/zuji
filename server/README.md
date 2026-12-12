# 足迹 · 云同步服务端

「足迹」App 的真实云端快照仓库。数据落单个 JSON 文件，单用户场景足够（客户端负责 last-write-wins 合并）。

## 接口

- `GET /health` — 健康检查
- `GET /sync` — 拉取快照（无数据返回 `null`）
- `POST /sync` — 上传快照（body 为快照 JSON）

## 本地跑

```bash
npm install
npm start          # 默认 8080 端口，可用 PORT=xxxx 覆盖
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

5. 腾讯云控制台 → 该 CVM → 安全组 → 放行入站 TCP 8080（或你改的端口）。

6. 验证：浏览器/curl 访问 `http://<你的公网IP>:8080/health`，应返回 `{"ok":true,...}`。

## 注意事项

- 当前为 HTTP 明文 + 无鉴权，仅适合个人自用、内网/低频同步。
- 若要公网长期使用，建议后续加：HTTPS（域名 + SSL）+ 简单 token 鉴权。
- 快照合并逻辑在客户端（`lib/sync/sync_models.dart` 的 `SyncSnapshot.merge`），服务端只存最新的合并结果。
