# NOTICE — 第三方组件与许可

本仓库不包含下列任何二进制文件，安装脚本仅从上游官方地址下载并按上游固定摘要校验。
以下信息用于说明各组件来源与许可，便于二次分发时判断合规性。

## VODKA

- 来源：https://git.gtahub.st/AlphaJack/vodka_backup/releases（由 skuza 发布的 VODKA 原站 https://vodka.build/ 的镜像仓库，本安装器只使用该镜像发布页）
- 许可：**GPL-3.0-or-later**
- 本仓库 `packages\vodka-win64-v0.9.2.zip` 是该发布页 `vodka-v0.9.2` 的 `vodka-win64.zip` **原样副本**（未修改，SHA-256 `8661734D7297ECF32F295C882F81F193D0ED5B208AA2A840608133D46A92FB3C`）。
- GPLv3 §6 的对应源码义务已在本仓库内履行：`packages\source\vodka-v0.9.2-source.tar.gz` 是同一发布页的 `vodka-v0.9.2-source.tar.gz` 原样副本（23,444,373 字节，SHA-256 `FB9EC2747B4FDEF355711D056BC3E4EB3B2E4DF3E07F36AB9C173788A53925C9`），解包即 `git.vodka.build--skuza--vodka/` 源码树（含 `Cargo.toml` / `Cargo.lock` / `src/` / `scripts/` / `LICENSE`）。再分发二进制时请一并保留该源码包。
- 安全提示：该镜像非官方发布渠道，摘要清单与该发布页同源，只能证明「下载完整」，不能证明「来源可信」。安装前请自行扫描，安装器本身不做信誉背书。

## 运行库

| 组件 | 版本 | 上游 | 许可与再分发限制 |
| --- | --- | --- | --- |
| Microsoft Direct3D 12 Agility SDK | 1.620.2 | NuGet `Microsoft.Direct3D.D3D12` | 微软允许随应用一起分发 `D3D12Core.dll` |
| NVIDIA DLSS / DLSS RR | 310.9.16 | github.com/NVIDIA/DLSS | NVIDIA 专有许可，仅可随应用程序整体分发，不得单独镜像 |
| NVIDIA Reflex 2 Frame Warp（`nvngx_latewarp.dll`） | 310.7 | github.com/skuza-oss/vodka-runtimes（`latewarp-310.7`） | NVIDIA 专有许可，仅可随应用程序整体分发，不得单独镜像 |
| NVIDIA Streamline | 2.14.16 | github.com/NVIDIA-RTX/Streamline | 同上，且需接受 NVIDIA RTX SDK 条款 |
| NVIDIA Reflex / DLSS-G（Streamline 内） | 2.14.16 | 同上 | 同上 |
| Universal MFG-Unlocker | 1.7.3 | github.com/dashdogy/MFG-Unlocker | MIT |
| AMD FidelityFX SDK（FSR 升频 / 帧生成） | 2.4.0 | github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK | AMD FidelityFX 许可，允许随应用分发 |
| Intel XeSS SDK | 3.0.2 | github.com/intel/xess | Intel 专有许可，仅可随应用程序分发 |
| DLSS INT8 Accelerator（dlssg_sm86） | 0.4.3-bugfix2 | github.com/sdli1995/dlssg_for_sm86 | **仓库无许可声明**，默认保留所有权利，不应转载；内含重打包的 NVIDIA DLSS DLL |
| SDL3 | 3.4.20 | github.com/libsdl-org/SDL | zlib 许可 |

> 注：启动器里还能看到一项实验性的 **DLSS 5 Neural Rendering**（RTX 50 签名版 / RTX 20–40 未签名版，来源 `ShyVortex/dlss-unlocked`）。上游官方 `get-runtimes.ps1` 不包含它，本安装器也不下载、不校验它；需要时请在启动器「运行库」页自行安装。

## 脚本

- `tools/get-runtimes.ps1`：上游 VODKA 发布包内原样分发，版权归 skuza 及 VODKA 贡献者，GPL-3.0-or-later。
- `install.ps1`、`tools/get-runtimes-local.ps1`：本仓库作者编写，MIT。
- 本仓库不提供任何游戏文件、游戏资源、存档或破解内容；使用者须自备合法持有的游戏副本。
