// 「足迹」云同步服务端：快照仓库。
// 接口：GET /health 健康检查；GET /sync 拉取快照；POST /sync 上传快照。
// 数据落在 data/snapshot.json，单用户场景足够（客户端做 LWW 合并）。
const express = require('express');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 9095;
const SYNC_TOKEN = (process.env.SYNC_TOKEN || '').trim();
const DATA_DIR = path.join(__dirname, 'data');
const SNAPSHOT_FILE = path.join(DATA_DIR, 'snapshot.json');

app.use(express.json({ limit: '16mb' }));

// 简单共享口令鉴权：服务端设置了 SYNC_TOKEN 时，
// /sync 接口要求请求头 x-sync-token 与之一致；/health 保持开放用于探活。
function requireToken(req, res, next) {
  if (!SYNC_TOKEN) return next();
  const provided = (req.get('x-sync-token') || '').trim();
  if (provided !== SYNC_TOKEN) {
    return res.status(401).json({ error: 'unauthorized' });
  }
  next();
}

// 健康检查
app.get('/health', (req, res) => {
  res.json({ ok: true, ts: Date.now() });
});

// 拉取快照：还没有数据时返回 null
app.get('/sync', requireToken, (req, res) => {
  try {
    if (!fs.existsSync(SNAPSHOT_FILE)) return res.json(null);
    res.json(JSON.parse(fs.readFileSync(SNAPSHOT_FILE, 'utf8')));
  } catch (e) {
    res.status(500).json({ error: 'read failed', detail: String(e) });
  }
});

// 上传快照：原子写入（先写 tmp 再 rename，避免写一半）
app.post('/sync', requireToken, (req, res) => {
  try {
    const body = req.body;
    if (!body || typeof body !== 'object' || Array.isArray(body)) {
      return res.status(400).json({ error: 'invalid snapshot' });
    }
    fs.mkdirSync(DATA_DIR, { recursive: true });
    const tmp = SNAPSHOT_FILE + '.tmp';
    fs.writeFileSync(tmp, JSON.stringify(body));
    fs.renameSync(tmp, SNAPSHOT_FILE);
    res.json({ ok: true });
  } catch (e) {
    res.status(500).json({ error: 'write failed', detail: String(e) });
  }
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`zuji sync server listening on 0.0.0.0:${PORT}`);
  if (!SYNC_TOKEN) {
    console.warn('警告：未设置 SYNC_TOKEN，/sync 接口当前无鉴权，建议设置后重启。');
  }
});
