# LuxePlayer - 锁屏播放器美化插件

参考 [Nations](https://github.com/uz-ra) 插件结构开发的 iOS 越狱插件，用于美化锁屏音乐播放器界面。

## 功能

- **播放器卡片背景**：自定义圆角、渐变颜色、透明度
- **专辑封面**：自定义圆角、阴影、边框、旋转动画
- **文字样式**：自定义歌曲标题和艺术家文字颜色
- **播放按钮**：自定义播放控制按钮颜色
- **进度条**：自定义已播放/轨道颜色和高度
- 完整的设置页面（设置 App 中可见）

## 支持系统

- iOS 15.0 ~ 17.x（rootless 越狱，路径 `/var/jb/`）
- 注入 SpringBoard
- 依赖：mobilesubstrate, preferenceloader

## 项目结构

```
LuxePlayer/
├── Makefile                          # Theos 编译配置
├── control                           # deb 包元信息
├── Tweak.x                           # 核心代码（Logos 语法）
├── LuxePlayer.plist                  # 注入过滤规则
├── .github/workflows/build.yml       # GitHub Actions 云端编译
└── layout/                           # 文件系统布局（打包进 deb）
    ├── DEBIAN/
    │   └── postinst                  # 安装后脚本（respring）
    └── var/jb/Library/
        ├── MobileSubstrate/DynamicLibraries/
        │   └── (编译时自动放入 dylib 和 plist)
        ├── PreferenceBundles/LuxePlayer.bundle/
        │   ├── Info.plist
        │   └── Root.plist            # 设置页面结构
        └── PreferenceLoader/Preferences/
            └── LuxePlayer.plist      # 设置入口
```

## 编译方法

### 方法一：GitHub Actions 云端编译（推荐，无需 Mac）

1. 将本项目推送到 GitHub 仓库
2. 进入仓库的 **Actions** 标签页
3. 点击 **Build LuxePlayer** → **Run workflow**
4. 等待编译完成，下载 Artifacts 中的 `.deb` 文件

### 方法二：本地编译（Linux / WSL / macOS）

```bash
# 1. 安装 Theos
export THEOS=~/theos
git clone --recursive https://github.com/theos/theos.git $THEOS

# 2. 下载 iOS SDK 到 $THEOS/sdks/
# 从 https://github.com/theos/sdks 下载 iPhoneOS16.5.sdk

# 3. 编译打包
make clean package FINALPACKAGE=1

# 4. 产物在 packages/ 目录
ls packages/
```

### 方法三：直接安装到手机（需 SSH）

```bash
export THEOS_DEVICE_IP=192.168.x.x   # 手机 IP
make package install
```

## 安装

1. 将编译好的 `.deb` 文件传到手机
2. 使用 **Sileo / Zebra / Cydia** 安装
3. 安装后自动 respring
4. 进入 **设置 → LuxePlayer** 配置各项参数

## Hook 的类

| 类名 | 作用 |
|------|------|
| `CSMediaControlsViewController` | 锁屏媒体控制视图控制器 |
| `CSAdjunctItemView` | 锁屏媒体项目容器（封面+标题+按钮） |
| `CSMediaControlsView` | 媒体控制视图（iOS 16+） |
| `MPUArtworkView` | 专辑封面视图 |
| `MPUTransportControlsView` | 播放控制按钮容器 |

## 自定义修改

- 修改 `control` 中的包名、作者、版本号
- 修改 `Tweak.x` 中的 `kBundleID` 为你自己的包名
- 修改 `Root.plist` 中的 `defaults` 字段为你的包名
- 默认颜色值在 `Tweak.x` 顶部的全局变量中修改

## 常见问题

**Q: 安装后安全模式？**
A: 查看 `/var/mobile/Library/Logs/CrashReporter/` 下的崩溃日志，通常是某个 Hook 的类在你的 iOS 版本不存在，注释掉对应的 `%hook` 块即可。

**Q: 插件没效果？**
A: 确认设置中已开启总开关，检查 plist 注入过滤是否正确，respring 后再试。

**Q: 颜色输入后没变化？**
A: 颜色必须是 `#RRGGBB` 格式（带 `#` 号），修改后需要 respring 生效。

## 许可

仅供学习交流使用。
