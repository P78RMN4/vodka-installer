# VODKA 一键安装器

用一条命令在 Windows x64 上装好 [VODKA](https://vodka.build/) 及其全部运行库，**默认每次执行都装上游最新正式版**，不需要自己找镜像、不需要手动比对哈希。

本仓库**只包含安装脚本**：不含 `vodka.exe`、不含任何运行库二进制、不含任何游戏文件。所有文件都从上游官方地址下载，并按上游固定的 SHA-256 摘要逐一校验后才落盘。

---

## 快速开始

一行命令（**自动装最新正式版** + **默认不装 C 盘**：自动挑 C 盘以外剩余空间最大的固定磁盘，装到 `<盘符>:\VODKA`）：

```powershell
iwr -useb https://raw.githubusercontent.com/P78RMN4/vodka-installer/master/install.ps1 | iex
```

**“最新版”是怎么判定的**

- 每次运行都会从 VODKA 官网 `https://vodka.build/` 指向的官方入口解析最新正式版：先请求 `https://git.vodka.build/skuza/vodka/releases/latest`，跟随跳转到 `/releases/tag/<版本>` 拿到目标 tag；若失败再用 `https://download.vodka.build/latest/vodka-win64.zip` 的 302 目标（`/<版本>/vodka-win64.zip`）兜底解析；
- VODKA 本体直接走官网下载站 `https://download.vodka.build/<版本>/`（`vodka-win64.zip` 与 `SHA256SUMS.txt`，即 `vodka.build` 首页同款下载地址）；如果该版本不在下载站，自动回退到 `https://git.vodka.build/skuza/vodka/releases/download/<版本>/`；
- 运行库仍在 GitHub 下载，镜像候选仅用于加速这些 GitHub 链接（ghproxy.net → gh-proxy → ghfast → 直连 GitHub），不依赖有匿名限流（60 次/小时）的 `api.github.com`；
- 万一所有入口都解析失败，会**明确警告**并回退到脚本里内置的最后已知正式版（当前是 `v0.9.0`），不会静默停在某个旧版本；
- 想固定在某个版本不被自动升级：加 `-Version vX.Y.Z`（例如 `-Version v0.9.0`）。

默认目录规则：

- 在 `DriveType=3`（本地固定磁盘）里排除 `C:`，再筛掉剩余空间不足 20 GB 的盘；
- 剩下的按剩余空间从大到小排序，取第一个，装到 `<盘符>:\VODKA`（例如 `E:\VODKA`）；
- 一个符合条件的盘都没有 → 直接报错并提示用 `-InstallDir` 指定，**不会偷偷装回 C 盘**。

需要指定目录、镜像或本机有 TLS 拦截时，克隆后用参数跑：

```powershell
git clone https://github.com/P78RMN4/vodka-installer.git
cd vodka-installer
.\install.ps1 -InstallDir 'D:\VODKA' -Insecure
```

装完双击目标目录里的 `vodka-launcher.exe`，**然后在开始界面里自己添加游戏目录**（安装器不会替你填任何游戏路径，见下一节）。

### 参数

| 参数 | 说明 |
| --- | --- |
| `-InstallDir <path>` | 指定安装目录，**给了就按它装**（支持相对路径）。不给则按上面的规则自动选非 C 盘。**不要放在游戏目录里** |
| `-Version <tag>` | 要安装的版本。默认 `latest`：每次运行从 vodka.build 官方入口解析最新正式版；给具体 tag（如 `-Version v0.9.0`）则锁定该版本 |
| `-Mirror <url>` | 指定运行库的 GitHub 镜像前缀，如 `https://ghproxy.net/`；不给则自动测速挑一个（VODKA 本体始终直连 vodka.build 官方下载站） |
| `-Components <list>` | 只装部分运行库，如 `-Components D3D12,DLSS,SDL3` |
| `-Insecure` | 本机 TLS 被本地代理（Watt Toolkit / Steam++ 等）重签时加这个，跳过证书吊销校验，哈希校验照旧 |
| `-SkipRuntimes` | 只装主体，不下载运行库 |
| `-Full` | 额外安装 DLSS INT8（`dlssg_sm86`，第三方 SM86 帧生成方案）。默认不装，见下方说明 |
| `-LauncherLanguage <code>` | 写入启动器的界面语言，默认 `zh-CN`（中文）；想用英文给 `en-US`，其他见 `licenses` 里启动器支持的语言 |
| `-KeepDefaultDataDirs` | **不**把 Data / Cache 放进安装目录，仍用启动器默认位置（默认是把它们放进 `<安装目录>\data` 与 `<安装目录>\cache`，见下节） |
| `-ResetGameDir` | 清空启动器已记住的游戏目录，让下次启动重新选（**只在你想重置时用**，不给则保留原有目录） |
| `-SkipLauncherConfig` | 完全不碰 `launcher-config.json`，语言跟随系统/启动器默认 |
| `-KeepArchive` | 保留下载的 `vodka-win64.zip` |

安装过程会做这些事：

1. 检查系统位数与 NVIDIA 显卡；
2. 解析目标版本：默认通过 `git.vodka.build/skuza/vodka/releases/latest` 跳转（失败则用 `download.vodka.build/latest` 的 302）拿到上游最新正式版 tag，并确认 `download.vodka.build/<版本>/`（或 `git.vodka.build` 发布页）可用；同时为运行库挑出能用的 GitHub 镜像通道（ghproxy.net / gh-proxy / ghfast / 直连 GitHub）；
3. 确定安装目录（指定优先，否则自动选非 C 盘）并检查剩余空间；
4. 重新拉取目标版本的 `SHA256SUMS.txt`，下载 `vodka-win64.zip`（目录里已有同版本且哈希一致的包会跳过重复下载，旧版本残留会自动删掉重下），**比对 SHA-256 后**才解压；
5. 调 `tools/get-runtimes-local.ps1` 装齐运行库：优先使用你刚解压出来的新版本自带的 `scripts\get-runtimes.ps1`（与安装的 VODKA 版本严格配套），仓库里随附的副本只在找不到它时兜底。当前装的是 D3D12 Agility 1.620.2、DLSS 310.9.16、DLSS RR 310.9.16、NVIDIA Reflex 2 Frame Warp 310.7（`nvngx_latewarp.dll`）、Streamline 2.14.16、MFG-Unlocker 1.7.3、FSR SDK 2.4.0、XeSS 3.0.2、SDL3 3.4.20，每个文件都按上游摘要 + Authenticode 签名校验（`-Full` 再补 DLSS INT8）；
6. 修正启动器要求的 `LICENSE.txt`（SDL3）；
7. 写启动器初始配置：**只写界面语言（默认中文）和 `larpExe` 本体路径，`gameDir` 一律留空**，并把 Data / Cache 目录指向 `<安装目录>\data` 与 `<安装目录>\cache`。

---

## Data / Cache 目录放进安装目录

安装器默认把启动器的两个目录都挂到安装目录下，整个安装自包含、可整包搬走：

| 启动器字段 | 默认值 | 里面是什么 | 体积 |
| --- | --- | --- | --- |
| Data directory | `<安装目录>\data` | 存档、游戏设置、菜单样式、存储数据 | 几十 MB（存档最重要） |
| Cache directory | `<安装目录>\cache` | 着色器与管线缓存（第一次进游戏会重建） | 实测可达 5–6 GB |

这样做的理由：缓存几个 G 全塞在 C 盘 `%LOCALAPPDATA%` 里，装完就吃掉系统盘；放进安装目录则可以跟着 VODKA 一起放在数据盘、一起备份、一起删。

- 两个目录安装器会**自动创建**；启动器重启后会读配置里的值，界面里「设置」的路径框也会显示成这两个路径；
- **想改回启动器默认位置**：`install.ps1 -KeepDefaultDataDirs`（会把 `dataDir` / `cacheDir` 清空，交还给启动器自己决定）；
- **旧数据要搬过去**（存档在旧位置时务必搬，否则等于新开档）：

```powershell
robocopy "$env:APPDATA\app.skuza.vodka\data"  "E:\VODKA\data"  /E /MOVE
robocopy "$env:APPDATA\app.skuza.vodka\cache" "E:\VODKA\cache" /E /MOVE
```

- 安装器只提示、**不会自动迁移**——搬 5 GB 数据和搬存档是两种后果，交给你决定；
- 写配置前请先关掉启动器，否则启动器退出时会用内存里的旧配置覆盖回去。

---

## 首次启动：游戏目录由你自己添加

安装器不预设、不猜、不写入任何游戏路径。装完打开启动器是这样的：

1. 双击 `<安装目录>\vodka-launcher.exe`。**必须双击或从该目录启动**——从别的目录用命令行拉起（例如不带工作目录的 `Start-Process`）它会在几百毫秒内静默退出，退出码还是 0，看着像崩溃其实不是；
2. 开始界面上点「选择目录 / 浏览」，指到你**自己合法持有**的游戏根目录（目录里应有 `game_scarlett_master.exe`）；
3. 跑一遍「电脑检查」，点「应用全部建议」（运行库已装好，这里通常 9/9 verified）；
4. 回「开始游戏」。

配置文件在 `%APPDATA%\app.skuza.vodka\launcher-config.json`。安装器写进去的只有：

```json
{
  "language": "zh-CN",
  "paths": {
    "gameDir": "",
    "larpExe": "<安装目录>\\vodka.exe",
    "dataDir": "<安装目录>\\data",
    "cacheDir": "<安装目录>\\cache"
  }
}
```

`gameDir` 为空即“还没选目录”，启动器会自己补齐其余默认值（档位、主题等），你选的目录由启动器自己写回这个文件。

- **想换界面语言**：启动器里「设置 → 语言」，或重跑 `install.ps1 -LauncherLanguage en-US`；
- **想重新选目录**：启动器里改，或重跑 `install.ps1 -ResetGameDir`，或直接删掉上面的 `launcher-config.json`；
- **不想被写任何配置**：`-SkipLauncherConfig`。

---

## 为什么仓库里不放二进制

这不是偷懒，是发不了：

- **VODKA 本身是 GPL-3.0-or-later**：再分发二进制时必须同时提供该次构建的完整对应源码与构建脚本。直接把别人的 release 打包成自己的仓库，属于违反 GPL 第 6 条。
- **NVIDIA DLSS / Streamline、Intel XeSS 是专有许可**：只允许“作为你应用程序的一部分”随附分发，不允许独立镜像或聚合分发，还需要接受其开发者协议。
- **`dlssg_for_sm86`（DLSS INT8）仓库无任何许可声明**，默认保留所有权利，不可转载；它内部还重打包了 NVIDIA 的 DLSS DLL。
- **游戏文件**：上游明确不提供，本仓库也不提供。

所以本仓库做的是“**校验型安装器**”：你把下载和校验的麻烦交给脚本，文件的来源仍然是官方。

---

## 常见问题

**启动器里点「安装全部缺失」报 `invalid peer certificate: UnknownIssuer`**
本机流量被 Watt Toolkit 之类的本地反代（`127.0.0.1:443`）用自签证书重签了，启动器（Rust + 系统证书链）不认。两种解法：在 Watt Toolkit 里装一次根证书；或者别用启动器的下载，运行 `install.ps1 -Insecure`。

**启动器报 `SDL3 … Missing: LICENSE.txt`**
启动器校验的是根目录 `LICENSE.txt`，而上游脚本把同一份文本存成 `sdl3-license.txt`。安装器已自动补上；如果手工装过，复制一份改名即可。

**启动器一闪就退出，什么都不提示**
多半是**启动时的工作目录不对**。从别的目录用命令行拉起（`Start-Process` 不带 `-WorkingDirectory`）会让它几毫秒内以退出码 0 结束，日志里什么也没有。解决：双击 exe，或 `Start-Process -FilePath 'E:\VODKA\vodka-launcher.exe' -WorkingDirectory 'E:\VODKA'`。

**界面是英文 / 想改成中文**
安装器默认就把 `language` 写成 `zh-CN`。如果改过：启动器里「设置 → 语言」，或重跑 `install.ps1 -LauncherLanguage zh-CN`。若之前用过 `-SkipLauncherConfig`，则语言跟随系统区域设置。

**装完启动器里没有游戏目录**
这是设计如此。安装器只写 `language` 与 `larpExe`，`paths.gameDir` 永远是空字符串，等你第一次启动时自己点「选择目录」。想重新清空就用 `-ResetGameDir`。

**`cache` 目录占了五六个 G，能删吗**
能。它只是着色器/管线缓存，删了下次进游戏会重新编译（首次进游戏多等几分钟）。别删 `data` —— 存档、设置都在里面。

**重装 / 升级会不会冲掉存档**
不会。`Expand-Archive` 只覆盖 zip 里存在的文件，而 `data\`、`cache\` 不在发布包里，所以重跑 `install.ps1` 不会碰它们。但**不要让 `-InstallDir` 指到一个会被整个删掉的临时目录**，也不要手动删安装目录。

**没装 curl**
脚本会退回 `Invoke-WebRequest`，此时 `-Insecure` 不生效（.NET 走系统证书链），请先修证书或装 curl。

**只有一块 C 盘 / 想装回 C 盘**
自动规则不会选 C 盘，此时脚本会报错停下。确实只有 C 盘就显式给路径：`-InstallDir 'C:\VODKA'`；也可以先插一块移动硬盘（非 `DriveType=3` 的盘不参与自动选择，需要显式指定）。

**启动器「运行库」页有没装上的项目，缺 DLSS INT8 / DLSS 5 Neural Rendering**
- **DLSS INT8**（`dlssg_for_sm86`）：默认不装——第三方 SM86 帧生成方案、仓库无许可声明，且与内置 MFG-Unlocker 功能重叠。想全绿就用 `-Full`（或 `-Components DLSSINT8`）补装。
- **DLSS 5 Neural Rendering**（`nvngx_dlssnr.dll`）：上游 0.7.7 标为 Experimental、默认关闭的实验功能，官方 `get-runtimes.ps1` 也不包含它（启动器自己单独下载）。需要尝鲜就在启动器「运行库」页点安装，安装器不代装。

**升级到新版本 / 怎么锁定旧版本**
- **升级**：直接重跑 `install.ps1`（或那一行 `iwr | iex`）即可——默认每次都会去上游解析最新正式版，检测到新版本后重新下载、校验并覆盖程序文件；`data\`、`cache\` 和启动器配置都不受影响，上游有新增的必装运行库也会自动补上。目录里上次留下的旧版 `SHA256SUMS.txt` / 压缩包不会造成误判。
- **锁定不升级**：加 `-Version v0.7.7`（或其他 tag），脚本就不会再去问最新版。
- 跨大版本升级（例如 0.7.x → 0.8.x）上游会更新着色器翻译键，首次启动需要重新翻译一遍着色器缓存、多等一会儿属正常；有存档需求的话升级前顺手备份一下 `data\`。

**显卡要求**
上游只支持 NVIDIA RTX（需要 D3D12 + Shader Model 6.6 + Resource Binding Tier 3）。AMD 用 [LarpCity 的 AMD 构建](https://github.com/larpcity/larp/releases)。

**8 GB 显存（如 RTX 3070）**
控制台档位选 `series-s`，`upscaler = dlss` / `upscaler_mode = quality`，`frame_generator = dlss` / `frame_generation = 2x`，并把「纹理保留缓存预算」调低。

---

## 文件说明

```text
install.ps1                     一键安装器
tools/get-runtimes.ps1          上游官方运行库脚本（原样分发，兜底副本；正常安装用的是发行包自带的 scripts\get-runtimes.ps1）
tools/get-runtimes-local.ps1    镜像/证书适配包装：优先采用发行包自带脚本，临时打两处补丁后调用，校验逻辑不变
NOTICE.md                       第三方组件与许可说明
```

## 免责声明

本仓库与 VODKA 作者、NVIDIA、Intel、AMD 均无隶属关系，不提供任何游戏文件或破解资源。使用时请自备合法持有的游戏副本，并遵守各组件许可条款。

## English

One-command installer for [VODKA](https://vodka.build/) on Windows x64. **By default every run installs the latest stable upstream release from the official vodka.build entry**: it resolves the current tag from the redirect of `https://git.vodka.build/skuza/vodka/releases/latest` (falling back to the `/latest/vodka-win64.zip` redirect on `download.vodka.build`), then downloads `vodka-win64.zip` and `SHA256SUMS.txt` from `https://download.vodka.build/<tag>/` (or `https://git.vodka.build/skuza/vodka/releases/download/<tag>/`) and verifies the exact SHA-256. Pass `-Version vX.Y.Z` to pin an older version. No binaries are hosted here — everything is fetched from official upstream URLs. Runtime installation uses the `scripts\get-runtimes.ps1` shipped inside the freshly extracted release itself, so it always matches the installed VODKA version (the bundled copy is only a fallback); `-Mirror` only affects those GitHub-hosted runtime downloads. Use `-Insecure` only if a local TLS-intercepting proxy (Watt Toolkit, etc.) breaks certificate validation.

The installer never sets a game path: it only seeds the launcher config with `language` (default `zh-CN`), `paths.larpExe`, and both `paths.dataDir` / `paths.cacheDir` pointing inside the install directory (`<install>\data`, `<install>\cache`) so saves and the multi-GB shader cache stay off the system drive. `-KeepDefaultDataDirs` keeps the launcher defaults instead. `-LauncherLanguage en-US` switches the UI to English, `-ResetGameDir` clears a remembered folder, `-SkipLauncherConfig` leaves the config untouched. You must own a legitimate copy of the game; no game files are provided.
