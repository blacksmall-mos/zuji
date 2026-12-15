# 足迹 · 云游集章册

把每一次出发，盖进一本「电子旅行护照」里。

> 以「护照 + 集章 + 明信片」为核心体验的旅行打卡 App：去了哪、点亮了哪一省、集了多少章，翻开这本册子就一目了然。

## ✨ 功能特性

- 🛂 **旅行护照** — 封面可自定义颜色 / 更换图片，翻开内页查看持有人信息
- 🎨 **集章册图标** — 默认使用品牌邮戳 Logo，也可在护照内页的「封面与图标」中从相册换一张图，或一键恢复默认
- 🎬 **品牌开屏** — 开屏动画展示邮戳纸飞机 Logo：淡入、回弹放大、旋转回正，配暖光与金色扩散环；支持跳过，开启「减弱动态效果」时自动降级
- 🔖 **电子集章** — 打卡自动盖下一枚印章，支持 9 种样式（山 / 水 / 城 / 海 / 寺庙 / 美食 / 雪山 / 古镇 / 自定义 LOGO），颜色可自定义、角度随机倾斜，还原「手盖」质感
- 🗺️ **集章进度** — 「已集 X / 18 城」进度条 + 31 省点亮统计 + 「沿海线」主题徽章点亮动画
- 💌 **回忆 · 明信片墙** — 打卡自动生成明信片，支持照片 / 视频，按「这一趟旅行」分组翻阅
- 🎯 **想去页** — 主题图鉴 + 心愿单（可增删），心愿单一键「去打卡」自动预填地点
- 📍 **打卡** — GPS 定位 + 逆地理编码自动填地名 + 地点搜索 + 打卡草稿箱
- 👤 **我的** — 个人资料（名字 / 头像 / 个签）、整本备份（含照片视频导出 / 导入）、导出护照图片
- ☁️ **云同步** — 客户端快照 LWW 合并，同步到自建 HTTP 后端；封面图片、集章册图标等媒体也会随快照同步和备份（面向客户的本地版默认不显示同步入口，数据只保存在本机）

## 🎨 品牌与视觉

![足迹 · 云游集章册 App 图标](docs/branding/app-icon-preview.png)

- 图形母题：**双层缺墨邮戳 + 折纸纸飞机 + 弯曲航迹**，讲清「出发、抵达、集章、回味」。
- 主标志：藏青 `#1B3144` + 暖纸白 `#F6F4EF`；另备一套落日橙黄渐变图标。
- 已适配 Android 自适应图标、iOS AppIcon、Web favicon / PWA 图标、Windows 图标；App 内开屏动画与护照烫金徽记复用同一透明底 Logo。
- 品牌素材与各平台导出脚本见 [`docs/branding/`](docs/branding/)；完整设计提示词与选型过程见 [`docs/logo-prompts.md`](docs/logo-prompts.md)。

### 重新生成品牌图标

替换 `docs/branding/logo-source.png` 后，在仓库根目录运行：

```bash
python docs/branding/make_app_icons.py
```

脚本会同步更新 `docs/branding/` 下的 1024px 图标、预览图、透明底 Logo，以及 Android / iOS / Web 图标。App 内使用的透明 Logo 位于 `app/assets/branding/logo_transparent.png`。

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
│   ├── assets/branding/    # App 内品牌素材（透明底 Logo）
│   └── test/               # 单元 / 组件测试
├── docs/
│   ├── branding/           # Logo 源图、各平台图标导出、生成脚本
│   ├── screenshots/        # 界面截图
│   └── logo-prompts.md     # Logo 设计提示词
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

### 打包客户本地版（Android）

```bash
cd app
flutter build apk --release
```

产物在 `app/build/app/outputs/flutter-apk/app-release.apk`。默认构建为**本地版**：「我的」页只展示“本地版 · 数据仅保存在本机”的说明，不显示服务器地址/同步口令等云同步入口，客户安装后无需任何服务器即可使用。

正式发布前需要在本地配置 `app/android/key.properties` 与自己的 release keystore（两者都已被 `.gitignore` 忽略）；**keystore、口令和 `key.properties` 绝不要提交到仓库**。`key.properties` 包含 `storePassword`、`keyPassword`、`keyAlias`、`storeFile` 四项。

如需重新显示云同步入口（开发/自用），构建时加参数：

```bash
flutter build apk --release --dart-define=ZUJI_CLOUD_SYNC=true
```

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

### 开启云同步（开发 / 自用）

需使用 `--dart-define=ZUJI_CLOUD_SYNC=true` 构建以显示云同步入口。之后在 App 内「我的 → 云同步 → 服务器地址」填入 `http://你的服务器IP:9095`，如服务端设置了 `SYNC_TOKEN`，再到「同步口令」填入同一串口令，点「立即同步」即可。

> 当前服务端为单用户快照仓库（所有设备共用一份 `data/snapshot.json` 与一个口令），**不适合多个客户共用同一服务器地址**；客户本地版默认隐藏云同步入口。

## 📷 界面预览

| 护照首页 | 集章墙 | 回忆 |
|:---:|:---:|:---:|
| ![护照首页](docs/screenshots/01-passport.jpg) | ![集章墙](docs/screenshots/02-stamps.jpg) | ![回忆](docs/screenshots/03-memories.jpg) |

| 想去 | 我的 |
|:---:|:---:|
| ![想去](docs/screenshots/04-wishlist.jpg) | ![我的](docs/screenshots/05-profile.jpg) |

## 📄 License

MIT
