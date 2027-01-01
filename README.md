# NeoRss HarmonyOS

[NeoRss](https://github.com/a645162/NeoRss) 自托管 RSS 信息中枢的 **HarmonyOS NEXT 原生客户端**，使用 ArkTS + ArkUI（API 26 / HarmonyOS 7.0.0）开发，功能与 Android 客户端对齐，界面遵循 HarmonyOS 设计规范，推送基于华为 Push Kit。

## 功能

- **登录与多服务器**：任意自托管 NeoRss 实例（地址 + 邮箱 + 密码），Bearer token 通过 Preferences 本地持久化
- **文章流**：全部 / 未读 / 星标 / AI 筛选，关键词搜索与向量语义检索，下拉刷新、触底加载更多，未读角标、全部已读
- **阅读器**：原生 ArkUI 渲染标题、来源/作者/时间、AI 摘要卡（摘要/标签/相关度）、HTML 正文文本与图片块；一键 AI 分析、星标、标为未读、浏览器打开、复制链接
- **订阅管理**：多级目录树（展开/收起、未读聚合）、订阅源图标、未读角标与同步异常提示；添加订阅（RSS 地址 / `rsshub://`）、单源刷新、全部标为已读、取消订阅；顶部“全部刷新”逐个同步并提示新增篇数
- **设置**：账号信息、深/浅色（跟随系统/浅色/深色，同步服务端）、通知与推送（开关、权限申请、通道状态、测试通知）、AI 大模型配置（OpenAI 兼容 Base URL/Key/模型/Prompt/阈值/Embedding/自动化开关，保存、测试连接、清除 Key）、退出登录
- **推送**：华为 Push Kit 获取 push token → 上报 `POST /api/push/devices`（provider=`hms`）；无 AGC 凭据时自动回退「调试通道」便于模拟器验证；通知点击通过 Want `entryId` 深链直达阅读页
- **后台合规**：不驻留后台服务、不轮询、不保活，状态持久化，兼容系统冻结与省电策略；通知权限按需申请

## 界面（HarmonyOS 设计规范）

- ArkUI 声明式组件：`Tabs` 底部导航（文章/订阅/设置）、`List`/`ListItem`、`Refresh` 下拉刷新、`Search`、`Toggle`、`Slider`、`CustomDialog`、`bindMenu`、`LoadingProgress`、`SymbolGlyph` 系统符号
- 资源色区分浅/深色（`resources/base` + `resources/dark`），大标题（30fp）+ 圆角卡片（16vp）+ 胶囊筛选标签，鸿蒙品牌蓝 `#0A59F7`
- 所有关键控件带 `.id()`，便于 `Emulator -uiLayout` 定位与自动化

## 动效

- 页面阶段切换（加载 → 登录 → 首页）：淡入 + 上浮 18vp 过渡（`animateTo` + `TransitionEffect`）
- 底部 Tabs：选中图标弹性放大 1.12x 与颜色渐变，页签切换 `animationDuration(300)` 平滑滑动
- 胶囊筛选（Chip）：选中态颜色与 0.96→1 缩放过渡
- 文章列表：列表项错峰入场（透明度 + 上移，延迟按索引递增）、新增/切换筛选时列表布局动画、未读圆点弹性缩放隐藏、星标点击弹簧弹跳（`curves.springMotion`）与左右微旋、未读角标缩放淡入、刷新图标旋转
- 订阅树：折叠箭头旋转 90° 动画、展开/收起子项淡入位移、订阅行入场、添加按钮弹簧缩放入场、刷新进度提示滑入
- 阅读器：正文整体入场淡入上浮、正文块错峰入场、AI 摘要卡淡入 + 上浮 + 0.97→1 缩放展开、顶栏星标弹跳、AI 按钮加载态缩放切换、滚动阅读进度条（`Progress` 顶部 2vp 渐隐）
- 设置页：推送/AI 提示消息展开收起、AI 配置区加载态与表单淡入、保存/测试按钮状态过渡、主题标签颜色渐变
- 登录页：整页入场（460ms FastOutSlowIn，透明度 + 上浮 48vp）、错误提示展开与标题上移、按钮按下轻微缩放

## 截图

| 文章流 | 阅读器 + AI 摘要 | 订阅树 |
| --- | --- | --- |
| ![文章](docs/screenshots/articles.png) | ![阅读](docs/screenshots/reader-ai.png) | ![订阅](docs/screenshots/feeds.png) |

| 设置（推送 + AI） | 推送通知 |
| --- | --- |
| ![设置](docs/screenshots/settings.png) | ![通知](docs/screenshots/push-notification.png) |

## 技术栈与工程结构

- HarmonyOS NEXT Stage 模型，API 26（`compatibleSdkVersion` / `targetSdkVersion` `"26.0.1"`），ArkTS 严格模式
- 网络：`@kit.NetworkKit` http（统一 Bearer 鉴权与错误映射）；存储：`@kit.ArkData` preferences
- 推送/通知：`@kit.PushKit`（`pushService.getToken` / `tokenUpdate`）、`@kit.NotificationKit`、`@kit.AbilityKit` wantAgent
- 测试：`@ohos/hypium` 设备端测试（`ohosTest`）

```
entry/src/main/ets/
├── entryability/EntryAbility.ets   # 启动、通知深链 Want（entryId）、Push Kit tokenUpdate 监听
├── pages/Index.ets                 # 根页面：登录/主页切换、Navigation 阅读页路由、深浅色应用
├── model/Models.ets                # 与 NeoRss 原生 API 对应的接口模型
├── data/
│   ├── Session.ets                 # Preferences：服务器地址/token/主题/推送开关/推送令牌
│   ├── ApiClient.ets               # HTTP 封装与错误提示
│   └── Repository.ets              # 登录、文章、搜索、订阅、设置、AI、推送设备登记
├── common/
│   ├── TimeFormat.ets              # 相对/绝对时间
│   ├── HtmlBlocks.ets              # HTML 正文 → 文本块 + 图片块
│   └── ReaderParam.ets             # 阅读页路由参数
├── components/Chip.ets             # 胶囊筛选标签
├── views/
│   ├── LoginView.ets               # 登录页
│   ├── HomeView.ets                # 底部 Tabs 首页
│   ├── ArticlesView.ets            # 文章流
│   ├── ReaderView.ets              # 阅读器 + AI 摘要/分析
│   ├── FeedsView.ets               # 订阅目录树 + 添加/管理
│   └── SettingsView.ets            # 账号/外观/推送/AI 设置
└── push/
    ├── PushManager.ets             # Push Kit token、调试通道回退、设备登记/注销、状态
    └── Notifier.ets                # 通知权限申请、通知发布与点击深链
```

## 构建、签名、安装与测试

环境：HarmonyOS Command Line Tools（含 hvigor / ohpm / hdc / Emulator）。非交互 shell 需先加 PATH：

```bash
export PATH="/home/konghaomin/data/Dev/Huawei/command-line-tools/bin:/home/konghaomin/data/Dev/Huawei/command-line-tools/sdk/default/openharmony/toolchains:$PATH"

ohpm install --all
hvigorw assembleHap --mode module -p module=entry -p productName=default -p buildMode=debug
bash scripts/sign.sh entry/build/default/outputs/default/entry-default-unsigned.hap
hdc install entry/build/default/outputs/default/entry-default-signed.hap
hdc shell "aa start -a EntryAbility -b cn.konghaomin.rss"

# 设备端测试（hypium）
bash scripts/run-tests.sh
# 期望：Tests run: 7, Failure: 0, Error: 0, Pass: 7 / TestFinished-ResultCode: 0 / TESTS PASSED
```

说明：

- 未签名 HAP 无法安装（`code:9568332`），每次构建后都要执行 `scripts/sign.sh`。
- 不要使用 `hvigorw test` / `hvigorw onDeviceTest`（纯 CLI 环境会卡死），统一用 `scripts/run-tests.sh`。
- 模拟器访问宿主机服务需用反向端口转发：`hdc rport tcp:18081 tcp:8081`，应用内服务器地址填 `http://127.0.0.1:18081`。
- `module.json5` 通过 `ohos.network.security.config` + `resources/base/profile/network_config.json` 允许明文 HTTP，以支持用户自托管的 http 内网服务。

## 华为 Push Kit 配置

1. 在 AppGallery Connect 创建 HarmonyOS 应用（包名 `cn.konghaomin.rss`），开通 Push Kit 服务，下载 `agconnect-services.json` 放入 `entry/` 目录（也可按 AGC 官方 CLI 配置 `@hw-agconnect/hmcore` 插件）。
2. 客户端启动时 `pushService.getToken()` 获取 push token，并在 `EntryAbility` 监听 `tokenUpdate` 后自动重新登记；未配置 AGC 时 `getToken` 返回错误（实测 `1000900010`），自动回退调试通道并在设置页显示状态。
3. NeoRss 服务端配置：

   | 环境变量 | 说明 |
   | --- | --- |
   | `HMS_CLIENT_ID` / `HMS_CLIENT_SECRET` | AGC 服务账号的 Push Kit 凭据（client_credentials 换取 OAuth2 token） |
   | `HMS_TOKEN_URL` | 可选，默认 `https://oauth-login.cloud.huawei.com/oauth2/v3/token` |
   | `HMS_API_BASE` | 可选，默认 `https://push-api.cloud.huawei.com` |

   服务端向 `POST {HMS_API_BASE}/v1/{HMS_CLIENT_ID}/messages:send` 发送通知（`urgency: NORMAL`，`data` 携带 `entryId`/`feedId`），`click_action.type = 1` 打开应用首页；点击通知后由 Want 透传参数进入对应文章阅读页。

## API 对接说明

客户端直接调用 NeoRss 原生 `/api/*` 接口（`Authorization: Bearer <token>`）：

- 认证：`POST /api/auth/login`、`GET /api/auth/me`、`POST /api/auth/logout`
- 文章：`GET /api/entries?stream=&q=&limit=&offset=`、`GET /api/entries/{id}`、`PATCH /api/entries/{id}`、`POST /api/entries/{id}/analyze`、`POST /api/entries/mark-all-read`
- 搜索：`GET /api/search/semantic?q=`
- 订阅与目录：`GET /api/feeds`、`POST /api/feeds`、`DELETE /api/feeds/{id}`、`POST /api/feeds/{id}/refresh`、`POST /api/feeds/{id}/mark-all-as-read`、`GET /api/folders`
- 设置与 AI：`GET|PUT /api/settings`、`GET|PUT /api/ai/settings`、`POST /api/ai/test`
- 推送：`POST /api/push/devices`、`DELETE /api/push/devices?token=`（`platform: "harmonyos"`，`provider: "hms" | "debug"`）
- 其他：`GET /api/counts`

## 版本

- `0.2.0` — 全链路优雅动效（ArkUI animateTo / TransitionEffect / springMotion）
- `0.1.0` — 首个版本：登录、文章流、阅读器、订阅树、AI 分析/摘要/语义搜索、AI 配置与测试、通知推送（Push Kit + 调试通道）、深浅色主题、设备端测试
