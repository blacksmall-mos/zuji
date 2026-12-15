# 足迹 · 云游集章册（Flutter）

去地图化的旅行记忆 App —— 电子护照 + 集章册 + 明信片墙。
这是对 `../prototype/index.html`（HTML 原型）的 Flutter 实现。

## 运行

```bash
flutter pub get
flutter run          # 安卓手机：开启开发者模式 + USB 调试后连接
flutter analyze      # 静态检查（当前 0 error / 0 warning，仅弃用提示等 info）
flutter test         # 单元测试 + 冒烟测试（45 通过 + 1 跳过；未启动本地服务端时跳过 HTTP 往返用例）
flutter build apk    # 调试打包（需 Android SDK）
flutter build apk --release   # 客户本地版 APK（隐藏云同步入口）
```

> 中国网络环境：本机已配置 Gradle 全局镜像（`~/.gradle/init.d/aliyun-mirrors.gradle`），
> 并在 shell 里设置 `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`、`PUB_HOSTED_URL=https://pub.flutter-io.cn`。

## 功能清单（全部已实现）

| # | 功能 | 说明 |
|---|------|------|
| ① | 本地持久化 | `shared_preferences` 存 JSON：封面颜色/封面图/集章册图标、印章、明信片，重启不丢 |
| ② | 真实定位 | `geolocator` GPS，打卡时一键定位并记录经纬度（精确坐标仅存本地，合规） |
| ③ | 照片与视频 | 打卡无硬上限（超约 30 条 / 200MB 软提醒）；支持相册多选与视频；回忆页翻看照片、播放视频 |
| ④ | 云同步 | 本地可跑同步层：`SyncSnapshot` wire format + LWW 合并 + `LocalSyncBackend` 模拟服务端；客户本地版默认隐藏入口，可用 `--dart-define=ZUJI_CLOUD_SYNC=true` 重新显示 |
| ⑤ | 品牌开屏 | 使用邮戳纸飞机 Logo 的开屏动画，支持跳过与减弱动态效果降级 |
| ⑥ | 集章册图标 | 默认使用品牌 Logo；护照内页「封面与图标」支持自定义相册图片与恢复默认 |

## 目录结构

```
lib/
  main.dart              # 入口，MaterialApp（亮/暗主题）
  assets/branding/       # App 内品牌素材（透明底 Logo）
  config/app_config.dart # 构建期开关（默认关闭云同步入口）
  theme/
    colors.dart          # 设计 token（AppPalette，亮/暗两套）
    app_theme.dart       # ThemeData 构建
  models/models.dart     # Stamp / Memory / ThemeCollection / WishItem / CoverColor
                         #   + id / updatedAtMs（云同步用）+ genSyncId()
  data/seed.dart         # 预置数据 + 封面色 + 明信片渐变
  state/app_state.dart   # ChangeNotifier：持久化 + 快照（toSnapshot/applySnapshot/markSynced）
  screens/
    home_shell.dart        # 底部玻璃导航 + 5 Tab（＋打卡为弹层）+ SyncService 注入
    passport_screen.dart   # 护照页（封面翻开内页 + 集章进度 + 印章）
    memory_screen.dart     # 回忆（明信片墙，支持照片）
    wishlist_screen.dart   # 想去（图鉴 + 心愿单）
    profile_screen.dart    # 我的（设置 + 本地存储说明 / 可选云同步）
    checkin_sheet.dart     # 打卡弹层（定位 + 拍照 + 盖章）
  widgets/
    cover.dart            # 护照封面 + 封面色/图片/集章册图标弹层
    brand_splash.dart     # 品牌 Logo 开屏动画
    stamp.dart            # 印章（CustomPainter 绘制 + 沿海线占位章）
    glass.dart            # 玻璃卡片 + toast
    detail_sheet.dart     # 通用详情弹层
    passport_sheet.dart   # 护照内页弹层
  utils/
    image_store.dart      # 拍照/选图 + 拷贝到应用目录（返回稳定路径）
    location.dart         # GPS 定位（locateCurrent → LocResult?）
  sync/
    sync_models.dart      # SyncSnapshot / SyncReport + LWW 合并
    sync_backend.dart     # SyncBackend 抽象 + LocalSyncBackend（本地 JSON 模拟）
    sync_service.dart     # SyncService：pull → merge → push → apply
test/
  sync_test.dart          # 同步层合并逻辑单测（7 例）
  widget_test.dart        # 启动冒烟测试
```

## 设计系统

- 品牌：邮戳纸飞机 Logo（藏青 `#1B3144` + 暖纸白 `#F6F4EF`），搭配暖纸色 + 琥珀墨 + 冷蓝 + 玻璃质感
- 封面色：藏青 / 墨绿 / 酒红 / 玄黑 / 深棕 / 墨紫（6 选 1，或选图片作封面）
- 玻璃质感：真模糊只用于悬浮层，内容卡片用半透明填充保证文字清晰
- 无障碍：文字/背景对比度 ≥ 4.5:1，触控区 ≥ 44pt

## 手机统一验证清单（待手机连接后逐项过）

1. **① 持久化**：换封面颜色 + 打卡 → 杀掉 App 重开 → 颜色/印章/明信片仍在
2. **② 定位**：打卡 → 点「定位当前位置」→ 授权后显示坐标
3. **③ 拍照/选图**：打卡或回忆 → 拍照/相册选图 → 明信片显示照片；我的 → 选图作封面
4. **④ 云同步**（仅自用版开启后）：我的 → 云同步 → 立即同步 → toast 显示拉取结果

## 受阻项（记录原因，待决策）

1. **POI 搜索 / 逆地理编码**：需在 `lib/utils/secrets.dart` 配置腾讯位置服务 Key 后启用。离线 GPS 定位已可用；坐标→地名、地点搜索等依赖该 Key。
2. **跨设备云同步**：服务端位于 `../server/`，当前为单用户快照仓库；客户本地版默认隐藏云同步入口。自用调试时用 `--dart-define=ZUJI_CLOUD_SYNC=true` 构建，即可在「我的 → 云同步」配置服务器地址与口令。
3. **内嵌 Noto Serif SC**：让「足迹/云游集章册」呈现衬线质感，需内嵌字体文件（会增大包体），未做。
