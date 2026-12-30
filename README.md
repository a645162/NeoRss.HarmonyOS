# HarmonyOS 工程模板（API 26 / HarmonyOS 7.0.0 / hvigor 6.26）

命令行全流程：新建项目 → 编译 → 本地签名 → 模拟器安装启动 → 设备端自动化测试。
不需要 DevEco Studio，也不需要华为开发者账号。

## 快速开始

```bash
T=~/data/Dev/Huawei/templates/harmony-app

# 1. 新建项目（默认 bundle=cn.konghaomin.rss, app=NeoRss）
$T/scripts/new-project.sh ~/Prj/MyApp com.example.myapp MyApp
cd ~/Prj/MyApp

# 2. 装依赖（首次；hypium / hamock）
ohpm install --all

# 3. 编译（产出未签名 HAP）
hvigorw assembleHap --mode module -p module=entry -p productName=default -p buildMode=debug
#    → entry/build/default/outputs/default/entry-default-unsigned.hap

# 4. 本地签名（OpenHarmony 调试证书链）
bash scripts/sign.sh entry/build/default/outputs/default/entry-default-unsigned.hap
#    → entry-default-signed.hap（verify-app 已校验）

# 5. 安装 + 启动（需要模拟器或真机在线）
hdc install entry/build/default/outputs/default/entry-default-signed.hap
hdc shell aa start -a EntryAbility -b com.example.myapp
#    卸载：hdc uninstall com.example.myapp
```

## 模拟器

镜像和实例都在 `/home/konghaomin/data/Dev/Huawei/`（hdd1 盘，不占系统盘）：

| 项 | 路径 |
|---|---|
| 镜像 (imageRoot) | `~/data/Dev/Huawei/emulator-images` |
| 实例 (instancePath) | `~/data/Dev/Huawei/emulator-instances/hos_phone` |
| 签名密钥/证书 | `~/data/Dev/Huawei/signing`（`app.p12`，keystore/key 密码 `123456`，alias `hosapp-key`） |

```bash
Emulator -license accept                                  # 已接受过，换机器/重置时要再跑
Emulator -install -deviceType phone -osVersion "HarmonyOS 7.0.0(26.0.1)"   # 已下好，约 2 GB
Emulator -create hos_phone -deviceType phone -osVersion "HarmonyOS 7.0.0(26.0.1)"
Emulator -start hos_phone                                 # 无窗口加 -noWindow
hdc tconn 127.0.0.1:5555                                  # 模拟器联网后注册 hdc；list targets 为空时手动连
hdc list targets
Emulator -list                                            # 查看实例
Emulator -stop hos_phone
```

- AVD 名字只能含字母、数字、空格、`_`、`+`（`hos-phone` 会被拒）。
- 首次冷启动很慢（本机 NVIDIA 驱动未加载、走软件渲染时约 6 分钟）；等 `sceneboard` 进程出现 /
  `hdc install` 不再报 `code:301 user not exist` 再操作。
- `Emulator -config -imageRoot <dir> -instancePath <dir>` 改路径（目录必须已存在）。

## 自动化测试（设备/模拟器上）

```bash
bash scripts/run-tests.sh                    # 编主包+测试包 → 签名 → 安装 → aa test
bash scripts/run-tests.sh ActsAbilityTest    # 只跑某个 describe 类
HOS_DEVICE=127.0.0.1:5555 bash scripts/run-tests.sh   # 多设备时指定目标
```

通过判据：输出里 `TestFinished-ResultCode: 0`（`OHOS_REPORT_RESULT: ... Failure: 0, Error: 0`）。

- 用例位置：`entry/src/ohosTest/ets/test/*.test.ets`（hypium，`entry/src/ohosTest/ets/test/List.test.ets` 汇总）
- 测试运行器：`entry/src/ohosTest/ets/testrunner/OpenHarmonyTestRunner.ets` → 启动 `entry_test` 模块的 `TestAbility` → `Hypium.hypiumTest(...)`
- 等价的手工命令：
  `hdc shell "aa test -b <bundle> -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 60000 -w 90"`
- 为什么不用 `hvigorw onDeviceTest`：它要求 `build-profile.json5` 里 `signingConfigs` 的密码是 DevEco 加密串（明文会报 `00303116 ... length ... less than 32`），没有签名配置时它不签名且会一直挂着。
- `hvigorw test`（本地单测，`entry/src/test`）在这套纯 CLI 环境里会卡在 `UnitTestArkTS` 之后，未验证可用；请走 `run-tests.sh`。

## 模拟器 UI 自动化（命令行，免写代码）

```bash
Emulator -instance hos_phone -uiLayout              # 控件树 → <实例目录>/uiLayout/analysis.md（-i 仅可交互，-a 带样式）
Emulator -instance hos_phone -click <widgetId>      # 例：-click 4
Emulator -instance hos_phone -click "640 1416"      # 坐标点击
Emulator -instance hos_phone -slide "<widgetId> up"
Emulator -instance hos_phone -slide "100 200 300 400"
Emulator -instance hos_phone -fill "<widgetId> hello"
Emulator -instance hos_phone -screenshot -screenshotPath /tmp/opencode/shots   # 目录需存在
Emulator -instance hos_phone -rotation left         # 还有 -power / -volume / -gps / -battery 等
```

## 配置要点（踩坑记录）

- `hvigor-config.json5` 必须在 **`hvigor/` 子目录**里；放工程根目录会报 `00304004 Not Found`。
- `modelVersion` 为 `"26.0.1"`，`hvigor/hvigor-config.json5` 和根 `oh-package.json5` 两处要一致。
- `compatibleSdkVersion` / `targetSdkVersion` 用新点分格式 `"26.0.1"`（`runtimeOS: "HarmonyOS"` 下不接受纯数字 API 号）。
- 未签名 HAP 装不上：`code:9568332 install sign info inconsistent`，必须先 `scripts/sign.sh`。
- `scripts/sign.sh` 首次运行会生成密钥对 + 由 SDK 自带 OpenHarmony CA 签发应用证书，profile 按 bundleName 生成在 `~/data/Dev/Huawei/signing/profiles/<bundle>.p7b`（每次签名自动刷新有效期）。
- 构建会触发 pnpm 自安装、首次 ohpm 依赖要联网；`ohpm install` 不会自动跑，带依赖的工程记得先执行。

## 目录

```
AppScope/                应用级配置（bundleName、图标、版本）
entry/                   主模块
  src/main/              EntryAbility + pages/Index.ets
  src/ohosTest/          设备端测试（TestAbility、TestRunner、test/*.test.ets）
  src/test/              本地单测（CLI 环境未验证）
hvigor/hvigor-config.json5
build-profile.json5      products / signingConfigs / modules
oh-package.json5         依赖（devDependencies: hypium, hamock）
scripts/new-project.sh   从模板新建工程（替换 cn.konghaomin.rss 和 NeoRss）
scripts/sign.sh          本地签名
scripts/run-tests.sh     一键测试
```
