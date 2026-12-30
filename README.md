# VODKA（Vodka Continued）一键安装器

用一条命令在 Windows x64 上装好 VODKA（Vodka Continued）及其全部运行库，**默认每次执行都装上游最新正式版**，不需要自己找镜像、不需要手动比对哈希。

下载来源固定为 GTA HUB 上的官方仓库发布页：**`https://git.gtahub.st/ClemEsBot1/vodka-continued/releases`**。原版 VODKA 作者 skuza 已于 2026-12-24 停止项目，Vodka Continued 是从 0.9.2 接手的社区续作；**旧的 `vodka.build`、`download.vodka.build`、`git.vodka.build`、`AlphaJack/vodka_backup` 等地址已全部移除**，脚本不再访问任何其它来源。

本仓库**自带最新完整安装包**：`packages\vodka-continued-win64-1.1.3.zip`（34,899,590 字节，SHA-256 `1354C980…C964`，与上游 `SHA256SUMS.txt` 完全一致），配 `packages\SHA256SUMS.txt`。安装脚本优先用仓库里的这份包，校验不过或找不到才回落到上游发布页下载 —— 也就是说克隆本仓库后**不需要再下载 35 MB 的包**。

仓库里只有脚本和这一个发布包；不含游戏的任何文件。GPL 对应源码见下文「许可与再分发说明」。

---

## 快速开始

一行命令（**自动装最新正式版** + **默认不装 C 盘**：自动挑 C 盘以外剩余空间最大的固定磁盘，装到 `<盘符>:\VODKA`）：

```powershell
iwr -useb https://raw.githubusercontent.com/P78RMN4/vodka-installer/master/install.ps1 | iex
```

**“最新版”是怎么判定的**

- 每次运行都先从 `https://git.gtahub.st/api/v1/repos/ClemEsBot1/vodka-continued/releases/latest` 取最新 tag（接口失败时解析 `https://git.gtahub.st/ClemEsBot1/vodka-continued/releases` 页面里第一个 `/releases/tag/<tag>` 兜底）；
- 上游的正式版 tag 形如 `vodka-continued-1.1.3`；`releases/latest` 只返回最新**正式版**，不会把 `-beta` 预发布当成最新版（想尝鲜 beta 需显式写 `-Version vodka-continued-1.1.4-beta.3`，不推荐日常使用）；
- 然后只从该 tag 的发布目录下载同一版本的清单与安装包：`https://git.gtahub.st/ClemEsBot1/vodka-continued/releases/download/<tag>/SHA256SUMS.txt` 与 `.../vodka-continued-win64.zip`；
- 落盘顺序（每一份都按 SHA-256 校验，不符就丢弃换下一个）：① 仓库内置 `packages\vodka-continued-win64-<短版本>.zip` → ② 上游发布页下载 → ③ 仓库 master 上的同名内置包（上游站被墙/换证时的最后兜底，可走运行库镜像通道）；
- 站点的文件下载会 302 到 `lucia.st` 分发节点，脚本自动跟随；该站有 Cloudflare 防护，**curl 默认 UA 会被直接掐断**，脚本对所有请求都带浏览器 UA；
- 不再请求任何其它发布源（`vodka.build`、`download.vodka.build`、`git.vodka.build`、`AlphaJack/vodka_backup`、GitHub releases）来解析或下载 VODKA 本体；
- 运行库仍在 GitHub / NuGet 下载，镜像候选仅用于加速这些 GitHub 链接（ghproxy.net → gh-proxy → ghfast → 直连 GitHub），不依赖有匿名限流（60 次/小时）的 `api.github.com`；
- 想固定在某个版本不被自动升级：加 `-Version vodka-continued-1.1.3`（也接受简写 `-Version 1.1.3`），同样只从 `releases/download/<tag>/` 下载。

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

装完双击目标目录里的 `vodka-continued-launcher.exe`，**然后在开始界面里自己添加游戏目录**（安装器不会替你填任何游戏路径，见下一节）。

### 参数

| 参数 | 说明 |
| --- | --- |
| `-InstallDir <path>` | 指定安装目录，**给了就按它装**（支持相对路径）。不给则按上面的规则自动选非 C 盘。**不要放在游戏目录里** |
| `-Version <tag>` | 要安装的版本。默认 `latest`：每次从 `ClemEsBot1/vodka-continued` 发布页取最新正式 tag 再下载；给具体 tag（如 `-Version vodka-continued-1.1.3` 或 `-Version 1.1.3`）则锁定该版本 |
| `-Mirror <url>` | 指定运行库的 GitHub 镜像前缀，如 `https://ghproxy.net/`；不给则自动测速挑一个（VODKA 本体始终直连 gtahub 发布页） |
| `-Components <list>` | 只装部分运行库，如 `-Components D3D12,DLSS,SDL3` |
| `-Insecure` | 本机 TLS 被本地代理（Watt Toolkit / Steam++ 等）重签时加这个，跳过证书吊销校验，哈希校验照旧 |
| `-SkipRuntimes` | 只装主体，不下载运行库 |
| `-Full` | 额外安装 DLSS INT8（`dlssg_sm86`，第三方 SM86 帧生成方案）。默认不装，见下方说明 |
| `-LauncherLanguage <code>` | 写入启动器的界面语言，默认 `zh-CN`（中文）；想用英文给 `en-US`，其他见 `licenses` 里启动器支持的语言 |
| `-KeepDefaultDataDirs` | **不**把 Data / Cache 放进安装目录，仍用启动器默认位置（默认是把它们放进 `<安装目录>\data` 与 `<安装目录>\cache`，见下节） |
| `-ResetGameDir` | 清空启动器已记住的游戏目录，让下次启动重新选（**只在你想重置时用**，不给则保留原有目录） |
| `-SkipLauncherConfig` | 完全不碰 `launcher-config.json`，语言跟随系统/启动器默认 |
| `-KeepArchive` | 保留下载的 `vodka-continued-win64.zip` |

安装过程会做这些事：

1. 检查系统位数与 NVIDIA 显卡；
2. 解析目标版本：从 `git.gtahub.st` 的 `ClemEsBot1/vodka-continued` 发布页取最新正式 tag（API 优先，页面解析兜底），并确认该 tag 下有 `SHA256SUMS.txt`；同时为运行库挑出能用的 GitHub 镜像通道（ghproxy.net / gh-proxy / ghfast / 直连 GitHub）；
3. 确定安装目录（指定优先，否则自动选非 C 盘）并检查剩余空间；
4. 取摘要并准备发布包：先拉目标版本的 `SHA256SUMS.txt`（拉不到时用仓库内置 `packages\SHA256SUMS.txt`），然后按「仓库内置包 → 上游发布页 → 仓库 raw 内置包」顺序取包，目录里已有同版本且哈希一致的包会跳过，**比对 SHA-256 通过后**才解压；解压后确认 `vodka-continued.exe` 就位，并把旧版的 `vodka.exe` / `vodka-launcher.exe` 清掉（官方升级说明要求）；
5. 调 `tools/get-runtimes-local.ps1` 装齐运行库：优先使用你刚解压出来的新版本自带的 `scripts\get-runtimes.ps1`（与安装的 VODKA 版本严格配套），仓库里随附的副本只在找不到它时兜底。当前装的是 D3D12 Agility 1.620.2、DLSS 310.9.16、DLSS RR 310.9.16、NVIDIA Reflex 2 Frame Warp 310.7（`nvngx_latewarp.dll`）、Streamline 2.14.16、MFG-Unlocker 1.8.1、FSR SDK 2.4.0、XeSS 3.0.2、SDL3 3.4.20，每个文件都按上游摘要 + Authenticode 签名校验（`-Full` 再补 DLSS INT8）；
6. 修正启动器要求的 `LICENSE.txt`（SDL3）；
7. 写启动器初始配置：**只写界面语言（默认中文）和 `larpExe` 本体路径，`gameDir` 一律留空**，并把 Data / Cache 目录指向 `<安装目录>\data` 与 `<安装目录>\cache`。

---

## 安全与透明说明

本仓库只有三个纯文本脚本（`install.ps1`、`tools/get-runtimes.ps1`、`tools/get-runtimes-local.ps1`）、一个上游原样发布包和文档，没有编译产物、混淆或加密内容。不想用一行管道命令的话，可以先把仓库克隆下来通读脚本再跑：

```powershell
git clone https://github.com/P78RMN4/vodka-installer.git
cd vodka-installer
notepad .\install.ps1                       # 先看再跑
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

### 脚本会访问的域名（全部）

| 域名 | 用途 | 何时访问 |
| --- | --- | --- |
| `git.gtahub.st` | Vodka Continued 官方发布页：`/api/v1/repos/ClemEsBot1/vodka-continued/releases/latest` 取最新 tag、`/releases` 页面解析兜底、`SHA256SUMS.txt` 与 `vodka-continued-win64.zip` 下载 | 每次运行 |
| `lucia.st` | 上游发布包的实际分发节点；**脚本不硬编码这个域名**，只是跟随 `git.gtahub.st` 下载链接的 HTTP 302 重定向 | 从上游发布页下载本体时 |
| `raw.githubusercontent.com` | 本仓库自身：一行命令方式运行时取 `install.ps1`；临时拉 `tools\get-runtimes*.ps1` 引导脚本；仓库内置包作为最后兜底 | 一行命令运行 / 本地缺 `tools` 时 / 兜底 |
| `github.com` | 运行库官方发布页：NVIDIA DLSS、Streamline、GPUOpen FidelityFX、Intel XeSS、SDL3、MFG-Unlocker、`skuza-oss/vodka-runtimes`、`sdli1995/dlssg_for_sm86`（仅 `-Full`）；以及镜像测速探针；GitHub 发布资产下载可能再 302 到 GitHub 自己的 CDN（`objects.githubusercontent.com` / `release-assets.githubusercontent.com`） | 安装运行库时 |
| `api.nuget.org` | Microsoft Direct3D 12 Agility SDK 1.620.2 的 NuGet 包 | 安装运行库时 |
| `ghproxy.net` / `gh-proxy.com` / `ghfast.top` | **可选**的 GitHub 下载加速前缀，只作用于 GitHub 域名（`github.com` / `raw.githubusercontent.com` 等）的链接，不代理 `git.gtahub.st`、`lucia.st` 或 `api.nuget.org`；默认自动测速选一个，可 `-Mirror` 指定或 `-Mirror ''` 直连 | 安装运行库时 |

**不会访问**：`vodka.build`、`download.vodka.build`、`git.vodka.build`、`AlphaJack/vodka_backup`、GitHub Releases 页面（旧 VODKA 地址已全部移除），以及上游点名警告的假冒站 `vodkacontinued[.]com`。脚本也不调用 `api.github.com`。

### 校验与行为边界

- **发布包**：先取上游 `SHA256SUMS.txt`（取不到才用仓库内置 `packages\SHA256SUMS.txt`）；内置包、上游下载、raw 兜底，每一份都按 SHA-256 核对，不符就丢弃换下一个来源，全部不符则中止；
- **运行库**：沿用上游 `scripts\get-runtimes.ps1` 的逐文件 SHA-256 + Authenticode 签名校验（默认不装无签名的 `dlssg_for_sm86`，`-Full` 才装）；
- **写入范围**：安装目录（解压发布包与运行库；如存在旧版 `vodka.exe` / `vodka-launcher.exe` 则删除）、`%APPDATA%\app.skuza.vodka\launcher-config.json`（只改 `language`、`paths.larpExe`、`paths.dataDir`、`paths.cacheDir`，其余字段原样保留，`gameDir` 绝不代填）、`%TEMP%` 下的临时下载与引导脚本；
- **不改**系统服务、计划任务、注册表启动项、防火墙、hosts 或系统证书；不安装常驻程序；无遥测、不上传任何数据；
- **自行核对**：下载地址集中在 `install.ps1` 顶部 `$UpstreamHost` / `$UpstreamRepo` / `$SelfRawBase` / `$MirrorCandidates` 几行，运行时会逐条打印来源与 `SHA-256 校验通过 ...`；只想装主体可加 `-SkipRuntimes`；
- **许可**：安装器脚本为 MIT（见 [`LICENSE`](LICENSE)）；`tools/get-runtimes.ps1` 来自 Vodka Continued 发布包，GPL-3.0-or-later；发布包本体 GPL-3.0-or-later。本仓库不提供任何游戏文件，使用者须自备合法持有的游戏副本。

---

## 仓库内置安装包（`packages/`）

| 文件 | 说明 |
| --- | --- |
| `packages\vodka-continued-win64-1.1.3.zip` | 上游 `vodka-continued-1.1.3` 的 `vodka-continued-win64.zip` 原样副本，34,899,590 字节，SHA-256 `1354C980B8685088CABE33CEEED6EE4E179333A92AEF202F55E2F0B01C5BC964` |
| `packages\SHA256SUMS.txt` | 安装包的摘要（同时列出上游原名 `vodka-continued-win64.zip` 与仓库文件名 `vodka-continued-win64-1.1.3.zip`，两种写法都能匹配） |

> GPL 对应源码（上游同 tag 的源码归档，29,200,495 字节）不在本仓库内重复打包，获取方式见「许可与再分发说明」；安装脚本不涉及源码包。

行为约定：

- 包名必须带版本：`vodka-continued-win64-<短版本>.zip`（如 `vodka-continued-win64-1.1.3.zip`）；安装脚本按目标版本精确匹配，**不会**拿旧包冒充新版本（`-Version vodka-continued-1.1.2` 时找不到 `vodka-continued-win64-1.1.2.zip` 就自动回上游下载）；
- 内置包只是「省流量 / 断网也能装」的加速来源，**不取代校验**：摘要优先取上游 `SHA256SUMS.txt`，取不到才用仓库内的；两者都拿不到就中止，不会盲装；
- 第一次进游戏的着色器编译等行为不变，包内容和上游完全一致（未做任何改动或塞任何东西）。

上游发新版本时同步：把新的 `vodka-continued-win64-<新短版本>.zip` 放进 `packages\`，更新 `packages\SHA256SUMS.txt` 的哈希行，提交即可；旧包可以删掉（脚本不依赖旧包）。对应源码请同步换成上游同一 tag 的源码归档（见下方「许可与再分发说明」）。

---

## Data / Cache 目录放进安装目录

安装器默认把启动器的两个目录都挂到安装目录下，整个安装自包含、可整包搬走：

| 启动器字段 | 默认值 | 里面是什么 | 体积 |
| --- | --- | --- | --- |
| Data directory | `<安装目录>\data` | 存档、游戏设置、菜单样式、存储数据 | 几十 MB（存档最重要） |
| Cache directory | `<安装目录>\cache` | 着色器与管线缓存（第一次进游戏会重建） | 实测可达 5–6 GB 以上 |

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

1. 双击 `<安装目录>\vodka-continued-launcher.exe`。**必须双击或从该目录启动**——从别的目录用命令行拉起（例如不带工作目录的 `Start-Process`）它会在几百毫秒内静默退出，退出码还是 0，看着像崩溃其实不是；
2. 开始界面上点「选择目录 / 浏览」，指到你**自己合法持有**的游戏根目录（目录里应有 `game_scarlett_master.exe`）；
3. 跑一遍「电脑检查」，点「应用全部建议」（运行库已装好，这里通常 9/9 verified）；
4. 回「开始游戏」。

配置文件在 `%APPDATA%\app.skuza.vodka\launcher-config.json`（Vodka Continued 沿用这个目录）。安装器写进去的只有：

```json
{
  "language": "zh-CN",
  "paths": {
    "gameDir": "",
    "larpExe": "<安装目录>\\vodka-continued.exe",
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

## 从旧版 VODKA（0.9.x）升级 / 迁移

官方的手工升级步骤是：关掉游戏和启动器 → 备份旧目录、存档和 `launcher-config.json` → 把 `vodka-continued-win64.zip` 解压覆盖旧目录 → 运行 `vodka-continued-launcher.exe` → 删掉旧的 `vodka.exe` 和 `vodka-launcher.exe`。运行库、mods、`data\`、`cache\` 都留在原位。

直接重跑本安装器（或 `iwr | iex`）等价于这个流程：它会下载最新版、校验、覆盖解压并清掉旧的两个 exe，同时把 `launcher-config.json` 的 `paths.larpExe` 改指向 `vodka-continued.exe`。

注意：

- 0.9.x → 1.1.3 是跨代升级（原版 → 社区续作），Vodka Continued 会更新着色器与管线；首次进游戏需要重新准备着色器，比平时慢属正常；
- 覆盖前请自行备份 `data\`（存档）与 `launcher-config.json`；
- 第三方 mod（OptiScaler、VISE、ReShade 等）文件不会被覆盖，但某些二进制里写死了 `vodka.exe` 的识别逻辑，需要按各自 mod 的说明重新指向 `vodka-continued.exe`。

---

## 许可与再分发说明

- **Vodka Continued 本体是 GPL-3.0-or-later**：再分发二进制时必须同时提供该次构建的完整对应源码。本仓库 `packages\vodka-continued-win64-1.1.3.zip` 对应上游 tag `vodka-continued-1.1.3`（commit `b2676aa62d760f406d9b7a07502d420ffcee4076`），对应源码归档在 `https://git.gtahub.st/ClemEsBot1/vodka-continued/archive/vodka-continued-1.1.3.tar.gz`（29,200,495 字节，官方同一发布页提供）；如果你再分发本仓库的安装包，请一并附上该源码归档或给出可见的源码获取地址。安装脚本本身不下载也不处理源码。
- **NVIDIA DLSS / Streamline、Intel XeSS 是专有许可**：只允许“作为你应用程序的一部分”随附分发，不允许独立镜像或聚合分发；本仓库不镜像这些运行库，安装时由上游脚本从厂商官方地址下载并校验。
- **`dlssg_for_sm86`（DLSS INT8）仓库无任何许可声明**，不可转载；它内部还重打包了 NVIDIA 的 DLSS DLL；默认不装。
- **游戏文件**：上游明确不提供，本仓库也不提供。

所以本仓库做的是“**校验型安装器**”：把下载和校验的麻烦交给脚本，文件的来源仍然是官方发布页。

---

## 常见问题

**启动器里点「安装全部缺失」报 `invalid peer certificate: UnknownIssuer`**
本机流量被 Watt Toolkit 之类的本地反代（`127.0.0.1:443`）用自签证书重签了，启动器（Rust + 系统证书链）不认。两种解法：在 Watt Toolkit 里装一次根证书；或者别用启动器的下载，运行 `install.ps1 -Insecure`。

**启动器报 `SDL3 … Missing: LICENSE.txt`**
启动器校验的是根目录 `LICENSE.txt`，而上游脚本把同一份文本存成 `sdl3-license.txt`。安装器已自动补上；如果手工装过，复制一份改名即可。

**启动器一闪就退出，什么都不提示**
多半是**启动时的工作目录不对**。从别的目录用命令行拉起（`Start-Process` 不带 `-WorkingDirectory`）会让它几毫秒内以退出码 0 结束，日志里什么也没有。解决：双击 exe，或 `Start-Process -FilePath 'E:\VODKA\vodka-continued-launcher.exe' -WorkingDirectory 'E:\VODKA'`。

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
- **DLSS 5 Neural Rendering**（`nvngx_dlssnr.dll`）：标为实验性的实验功能，官方 `get-runtimes.ps1` 也不包含它（启动器自己单独下载）。需要尝鲜就在启动器「运行库」页点安装，安装器不代装。

**升级到新版本 / 怎么锁定旧版本**
- **升级**：直接重跑 `install.ps1`（或那一行 `iwr | iex`）即可——默认每次都会去上游解析最新正式版，检测到新版本后重新下载、校验并覆盖程序文件；`data\`、`cache\` 和启动器配置都不受影响，上游有新增的必装运行库也会自动补上。目录里上次留下的旧版 `SHA256SUMS.txt` / 压缩包不会造成误判。
- **锁定不升级**：加 `-Version vodka-continued-1.1.3`（或 `-Version 1.1.3`），脚本就不会再去问最新版。
- 升级前顺手备份一下 `data\`（存档）更稳妥。

**显卡要求**
Vodka Continued 官方只完整测试过一处配置（RTX 4070 SUPER / 12 GB），其余显卡只经过自动测试；Windows 10/11 x64、支持 AVX2 的 CPU、NVIDIA RTX 8 GB 显存以上（AMD 实验性支持；Native 渲染器需要 Win11 24H2+ 且暂不支持 Radeon）。8 GB 显存档位建议 `series-s`，`upscaler = dlss` / `upscaler_mode = quality`，`frame_generator = dlss` / `frame_generation = 2x`，并把「纹理保留缓存预算」调低。

---

## 文件说明

```text
install.ps1                     一键安装器（MIT）
tools/get-runtimes.ps1          Vodka Continued 1.1.3 自带运行库脚本（原样分发，GPL-3.0-or-later；正常安装用的是发行包自带的 scripts\get-runtimes.ps1）
tools/get-runtimes-local.ps1    镜像/证书适配包装：优先采用发行包自带脚本，临时打两处补丁后调用，校验逻辑不变（MIT）
LICENSE                         安装器脚本的 MIT 许可（附 get-runtimes.ps1 的 GPL 说明）
NOTICE.md                       第三方组件与许可说明
packages/                       上游原样发布包 + 对应的 SHA256SUMS.txt
```

## 免责声明

本仓库与 Vodka Continued 作者、NVIDIA、Intel、AMD 均无隶属关系，不提供任何游戏文件或破解资源。使用时请自备合法持有的游戏副本，并遵守各组件许可条款。

## English

One-command installer for VODKA / Vodka Continued on Windows x64. **By default every run installs the latest stable release from the official GTA HUB release page `https://git.gtahub.st/ClemEsBot1/vodka-continued/releases`**: it asks `/api/v1/repos/ClemEsBot1/vodka-continued/releases/latest` for the newest tag (falling back to parsing the `/releases` page) and then downloads `vodka-continued-win64.zip` plus `SHA256SUMS.txt` from `https://git.gtahub.st/ClemEsBot1/vodka-continued/releases/download/<tag>/`, verifying the exact SHA-256. `vodka.build`, `download.vodka.build`, `git.vodka.build`, `AlphaJack/vodka_backup` and GitHub release pages are no longer used for the port itself. Asset downloads 302 to the `lucia.st` distribution node, and the site sits behind Cloudflare that drops plain curl user agents, so every request carries a browser UA. Pass `-Version vodka-continued-1.1.3` (or `-Version 1.1.3`) to pin a version. **The repo ships the latest package itself** as `packages\vodka-continued-win64-<version>.zip` (currently `vodka-continued-win64-1.1.3.zip`, SHA-256 `1354C980…C964`, byte-identical to upstream) plus `packages\SHA256SUMS.txt`; the installer uses that copy first and only falls back to the upstream release page when it is missing or fails verification. The GPL-3.0 corresponding source for that tag is the upstream archive `https://git.gtahub.st/ClemEsBot1/vodka-continued/archive/vodka-continued-1.1.3.tar.gz` (29,200,495 bytes). No game files are hosted here. The complete list of hosts the scripts contact (`git.gtahub.st`, the `lucia.st` 302 target, `raw.githubusercontent.com` / `github.com`, `api.nuget.org`, optional `ghproxy.net` / `gh-proxy.com` / `ghfast.top` mirrors) and every file the installer writes are documented in the 「安全与透明说明」 section above; the scripts are plain text and can be reviewed before running. Runtime installation uses the `scripts\get-runtimes.ps1` shipped inside the freshly extracted release itself, so it always matches the installed version (the bundled copy is only a fallback); `-Mirror` only affects those GitHub-hosted runtime downloads. Use `-Insecure` only if a local TLS-intercepting proxy (Watt Toolkit, etc.) breaks certificate validation.

The installer never sets a game path: it only seeds the launcher config with `language` (default `zh-CN`), `paths.larpExe` (pointing to `vodka-continued.exe`), and both `paths.dataDir` / `paths.cacheDir` pointing inside the install directory (`<install>\data`, `<install>\cache`) so saves and the multi-GB shader cache stay off the system drive. `-KeepDefaultDataDirs` keeps the launcher defaults instead. `-LauncherLanguage en-US` switches the UI to English, `-ResetGameDir` clears a remembered folder, `-SkipLauncherConfig` leaves the config untouched. Old `vodka.exe` / `vodka-launcher.exe` files left from the original port are removed after extraction. You must own a legitimate copy of the game; no game files are provided.