# 足迹 · 云游集章册

把每一次出发，盖进一本「电子旅行护照」里。

> 以「护照 + 集章 + 明信片」为核心体验的旅行打卡 App：去了哪、点亮了哪一省、集了多少章，翻开这本册子就一目了然。

## ✨ 功能特性

- 🛂 **旅行护照** — 封面可自定义颜色 / 更换图片，翻开内页查看持有人信息
- 🔖 **电子集章** — 打卡自动盖下一枚印章，支持 9 种样式（山 / 水 / 城 / 海 / 寺庙 / 美食 / 雪山 / 古镇 / 自定义 LOGO），颜色可自定义、角度随机倾斜，还原「手盖」质感
- 🗺️ **集章进度** — 「已集 X / 18 城」进度条 + 31 省点亮统计 + 「沿海线」主题徽章点亮动画
- 💌 **回忆 · 明信片墙** — 打卡自动生成明信片，支持照片 / 视频，按「这一趟旅行」分组翻阅
- 🎯 **想去页** — 主题图鉴 + 心愿单（可增删），心愿单一键「去打卡」自动预填地点
- 📍 **打卡** — GPS 定位 + 逆地理编码自动填地名 + 地点搜索 + 打卡草稿箱
- 👤 **我的** — 个人资料（名字 / 头像 / 个签）、整本备份（含照片视频导出 / 导入）、导出护照图片
- ☁️ **云同步** — 客户端快照 LWW 合并，同步到自建 HTTP 后端

## 🛠️ 技术栈

| 端 | 技术 |
| --- | --- |
| 客户端 | Flutter · Dart（ChangeNotifier + shared_preferences） |
| 地图 | 腾讯位置服务 WebService API（逆地址解析 / 地点搜索） |
| 服务端 | Node.js · Express（GET/POST `/sync` 快照仓库，JSON 文件存储） |
| 部署 | PM2（宝塔面板 / 任意 Linux 均可） |

## 📁 目录结构

```
.
├── app/                    # Flutter 客户端
│   ├── lib/
│   │   ├── models/         # 数据模型（印章 / 明信片 / 草稿 / 心愿单 …）
│   │   ├── state/          # AppState（ChangeNotifier + 本地持久化）
│   │   ├── screens/        # 五个 Tab 页面 + 打卡 / 个人页
│   │   ├── widgets/        # 印章 / 封面 / 玻璃卡片 / 弹层 …
│   │   ├── utils/          # 定位 / 腾讯地图 / 图片存储 / 备份
│   │   ├── sync/           # 同步模型 + HTTP 后端 + 同步服务
│   │   └── theme/          # 色彩 token + 主题
│   └── test/               # 单元 / 组件测试
└── server/                 # Node.js 云同步后端
    ├── server.js           # Express 服务（/sync + /health）
    └── package.json
```

## 🚀 快速开始

### 客户端

```bash
cd app
flutter pub get
flutter run
```

> ⚠️ 运行前需配置腾讯位置服务 Key：复制 `app/lib/utils/secrets.example.dart` 为 `secrets.dart`，填入你自己的 Key。真实 `secrets.dart` 已被 `.gitignore` 忽略，**不会提交到仓库**。

### 服务端

```bash
cd server
npm install --omit=dev
pm2 start server.js --name zuji-sync
pm2 save
```

> 默认监听 `9095` 端口，记得在服务器安全组放行。
> 建议设置同步口令：`SYNC_TOKEN=你的口令 pm2 restart zuji-sync --update-env`，
> 之后 App 内「我的 → 同步口令」填同一个口令。

### 开启云同步

App 内「我的 → 云同步 → 服务器地址」填入 `http://你的服务器IP:9095`，如服务端设置了 `SYNC_TOKEN`，再到「同步口令」填入同一串口令，点「立即同步」即可。

## 📷 界面预览

| 护照首页 | 集章墙 | 回忆 |
|:---:|:---:|:---:|
| ![护照首页](docs/screenshots/01-passport.jpg) | ![集章墙](docs/screenshots/02-stamps.jpg) | ![回忆](docs/screenshots/03-memories.jpg) |

| 想去 | 我的 |
|:---:|:---:|
| ![想去](docs/screenshots/04-wishlist.jpg) | ![我的](docs/screenshots/05-profile.jpg) |

## 📄 License

MIT
