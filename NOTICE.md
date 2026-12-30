# NOTICE — 第三方组件与许可

本仓库只包含安装脚本，以及从上游官方发布页原样取回的一份发布包与对应源码包；安装脚本按上游固定摘要校验。
安装器脚本 `install.ps1`、`tools/get-runtimes-local.ps1` 采用 MIT 许可（见 `LICENSE`）；脚本会访问的全部域名与写入范围见 README 的「安全与透明说明」。
以下信息用于说明各组件来源与许可，便于二次分发时判断合规性。

## Vodka Continued（VODKA 社区续作）

- 来源：https://git.gtahub.st/ClemEsBot1/vodka-continued/releases （原版 VODKA 作者 skuza 已于 2026-12-24 停止项目并下线原站；Vodka Continued 由 ClemEsBot1 从 0.9.2 的代码接手，发布在 GTA HUB 的官方仓库）
- 官方渠道仅：GTA HUB（https://git.gtahub.st/ClemEsBot1/vodka-continued）、CodeFloe（https://codefloe.com/ClemEsBot1/vodka-continued）、Fluxer 社区与 Radicle（`rad:z3jnQhPdrqGfy1WTBNJPwV5q1KvCt`）。上游 README 明确警告假网站 `vodkacontinued[.]com` 的下载是窃取密码的恶意程序，本仓库绝不引用。
- 许可：**GPL-3.0-or-later**（发布包内 `LICENSE` 为 GNU GPL v3）
- 本仓库 `packages\vodka-continued-win64-1.1.3.zip` 是官方发布页 `vodka-continued-1.1.3` 的 `vodka-continued-win64.zip` **原样副本**（未修改，34,899,590 字节，SHA-256 `1354C980B8685088CABE33CEEED6EE4E179333A92AEF202F55E2F0B01C5BC964`），与同页 `SHA256SUMS.txt` 一致。
- GPLv3 §6 的对应源码义务：对应源码为上游同一 tag 的源码树（tag `vodka-continued-1.1.3` → commit `b2676aa62d760f406d9b7a07502d420ffcee4076`），官方归档地址：https://git.gtahub.st/ClemEsBot1/vodka-continued/archive/vodka-continued-1.1.3.tar.gz （29,200,495 字节，上游发布页同一处提供）。本仓库未内置该源码归档；再分发本仓库内的二进制包时，请在分发处一并提供该源码归档或可见的源码获取方式。
- 安全提示：本仓库只从上述官方仓库取包并按上游发布的 SHA-256 摘要校验；摘要清单与发布页同源，只能证明「下载完整」，不能代替对代码的信任判断。安装前请自行扫描评估。

## 运行库（由发布包自带的 `scripts\get-runtimes.ps1` 从厂商官方地址下载并校验）

| 组件 | 版本 | 上游 | 许可与再分发限制 |
| --- | --- | --- | --- |
| Microsoft Direct3D 12 Agility SDK | 1.620.2 | NuGet `Microsoft.Direct3D.D3D12` | 微软允许随应用一起分发 `D3D12Core.dll` |
| NVIDIA DLSS / DLSS RR | 310.9.16 | github.com/NVIDIA/DLSS | NVIDIA 专有许可，仅可随应用程序整体分发，不得单独镜像 |
| NVIDIA Reflex 2 Frame Warp（`nvngx_latewarp.dll`） | 310.7 | github.com/skuza-oss/vodka-runtimes（`latewarp-310.7`） | NVIDIA 专有许可，仅可随应用程序整体分发，不得单独镜像 |
| NVIDIA Streamline | 2.14.16 | github.com/NVIDIA-RTX/Streamline | 同上，且需接受 NVIDIA RTX SDK 条款 |
| NVIDIA Reflex / DLSS-G（Streamline 内） | 2.14.16 | 同上 | 同上 |
| Universal MFG-Unlocker | 1.8.1 | github.com/dashdogy/MFG-Unlocker | MIT |
| AMD FidelityFX SDK（FSR 升频 / 帧生成） | 2.4.0 | github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK | AMD FidelityFX 许可，允许随应用分发 |
| Intel XeSS SDK | 3.0.2 | github.com/intel/xess | Intel 专有许可，仅可随应用程序分发 |
| DLSS INT8 Accelerator（dlssg_sm86） | 0.4.3-bugfix2 | github.com/sdli1995/dlssg_for_sm86 | **仓库无许可声明**，默认保留所有权利，不应转载；内含重打包的 NVIDIA DLSS DLL |
| SDL3 | 3.4.20 | github.com/libsdl-org/SDL | zlib 许可 |

> 注：启动器里还能看到一项实验性的 **DLSS 5 Neural Rendering**（RTX 50 签名版 / RTX 20–40 未签名版，来源 `ShyVortex/dlss-unlocked`）。上游官方 `get-runtimes.ps1` 不包含它，本安装器也不下载、不校验它；需要时请在启动器「运行库」页自行安装。

## 脚本

- `tools/get-runtimes.ps1`：Vodka Continued 1.1.3 发布包内 `scripts/get-runtimes.ps1` 原样分发（兜底副本），版权归 Vodka Continued 作者及贡献者，GPL-3.0-or-later。
- `install.ps1`、`tools/get-runtimes-local.ps1`：本仓库作者编写，MIT。
- 本仓库不提供任何游戏文件、游戏资源、存档或破解内容；使用者须自备合法持有的游戏副本。
