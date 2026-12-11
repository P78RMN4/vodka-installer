# VODKA 一键安装器

用一条命令在 Windows x64 上装好 [VODKA](https://github.com/skuza-oss/vodka) 及其全部运行库，**不需要自己找镜像、不需要手动比对哈希**。

本仓库**只包含安装脚本**：不含 `vodka.exe`、不含任何运行库二进制、不含任何游戏文件。所有文件都从上游官方地址下载，并按上游固定的 SHA-256 摘要逐一校验后才落盘。

---

## 快速开始

一行命令（**默认不装 C 盘**：自动挑 C 盘以外剩余空间最大的固定磁盘，装到 `<盘符>:\VODKA`）：

```powershell
iwr -useb https://raw.githubusercontent.com/P78RMN4/vodka-installer/master/install.ps1 | iex
```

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

装完双击目标目录里的 `vodka-launcher.exe` 即可。

### 参数

| 参数 | 说明 |
| --- | --- |
| `-InstallDir <path>` | 指定安装目录，**给了就按它装**（支持相对路径）。不给则按上面的规则自动选非 C 盘。**不要放在游戏目录里** |
| `-Version <tag>` | 安装的版本，默认 `v0.5.5`，可改成上游任意 tag |
| `-Mirror <url>` | 指定镜像前缀，如 `https://ghfast.top/`；不给则自动测速挑一个 |
| `-Components <list>` | 只装部分运行库，如 `-Components D3D12,DLSS,SDL3` |
| `-Insecure` | 本机 TLS 被本地代理（Watt Toolkit / Steam++ 等）重签时加这个，跳过证书吊销校验，哈希校验照旧 |
| `-SkipRuntimes` | 只装主体，不下载运行库 |
| `-Full` | 额外安装 DLSS INT8（`dlssg_sm86`，第三方 SM86 帧生成方案）。默认不装，见下方说明 |
| `-KeepArchive` | 保留下载的 `vodka-win64.zip` |

安装过程会做这些事：

1. 检查系统位数与 NVIDIA 显卡；
2. 自动挑一个可用下载通道（直连 GitHub / ghfast / ghproxy / gh-proxy）；
3. 确定安装目录（指定优先，否则自动选非 C 盘）并检查剩余空间；
4. 下载 `vodka-win64.zip` + `SHA256SUMS.txt`，**比对 SHA-256 后**才解压；
5. 调 `tools/get-runtimes-local.ps1` 装齐运行库：D3D12 Agility 1.620.2、DLSS 310.9.16、DLSS RR、Streamline 2.14.16、MFG-Unlocker 1.7.3、FSR SDK 2.4.0、XeSS 3.0.2、SDL3 3.4.20，每个文件都按上游摘要 + Authenticode 签名校验；
6. 修正启动器要求的 `LICENSE.txt`（SDL3）。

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

**没装 curl**
脚本会退回 `Invoke-WebRequest`，此时 `-Insecure` 不生效（.NET 走系统证书链），请先修证书或装 curl。

**只有一块 C 盘 / 想装回 C 盘**
自动规则不会选 C 盘，此时脚本会报错停下。确实只有 C 盘就显式给路径：`-InstallDir 'C:\VODKA'`；也可以先插一块移动硬盘（非 `DriveType=3` 的盘不参与自动选择，需要显式指定）。

**启动器显示 8/9，缺 DLSS INT8**
默认不装它：`dlssg_for_sm86` 是第三方 SM86 帧生成方案、仓库无许可声明，且与内置 MFG-Unlocker 功能重叠。想让启动器 9/9 全绿就用 `-Full`（或 `-Components DLSSINT8`）补装。

**显卡要求**
上游只支持 NVIDIA RTX（需要 D3D12 + Shader Model 6.6 + Resource Binding Tier 3）。AMD 用 [LarpCity 的 AMD 构建](https://github.com/larpcity/larp/releases)。

**8 GB 显存（如 RTX 3070）**
控制台档位选 `series-s`，`upscaler = dlss` / `upscaler_mode = quality`，`frame_generator = dlss` / `frame_generation = 2x`，并把「纹理保留缓存预算」调低。

---

## 文件说明

```text
install.ps1                     一键安装器
tools/get-runtimes.ps1          上游官方运行库脚本（原样分发，GPL-3.0-or-later，版权归 skuza 及贡献者）
tools/get-runtimes-local.ps1    镜像/证书适配包装：临时打两处补丁后调用上游脚本，校验逻辑不变
NOTICE.md                       第三方组件与许可说明
```

## 免责声明

本仓库与 VODKA 作者、NVIDIA、Intel、AMD 均无隶属关系，不提供任何游戏文件或破解资源。使用时请自备合法持有的游戏副本，并遵守各组件许可条款。

## English

One-command installer for [VODKA](https://github.com/skuza-oss/vodka) on Windows x64. No binaries are hosted here — everything is fetched from official upstream URLs and verified against pinned SHA-256 digests. Use `-Insecure` only if a local TLS-intercepting proxy (Watt Toolkit, etc.) breaks certificate validation. You must own a legitimate copy of the game; no game files are provided.
