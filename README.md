# actions-build — 自用固件云编译仓库

轻量配置仓库：**只放配置与 overlay，不放源码**。编译时自动克隆上游源码，产出固件发布到本仓库 Releases。

| 机型 | 上游源码 | 配置 | overlay 目录 | 触发工作流 |
|---|---|---|---|---|
| STAR SG350H (ZX279133) | `fxfall/ZWRT@next` | `configs/sg350h.config` | `overlay/sg350h/` | Build SG350H |
| YouHua PT1500-H10 2.5G (RTL9617C) | `crysister/rtl9617c-immortalwrt@master` | `configs/pt1500h10.config` | `overlay/pt1500h10/` | Build PT1500-H10 |
| JCG Q30 Pro (MT7981B, 旁路由) | `fxfall/ZWRT@next`（钉 e8e63f4；jcg_q30-pro 为 OpenWrt 官方机型 626344c9，本树 mediatek 内核 6.12 无 hnat 补丁；同树的 sg350h 走 zte/ZX279133 目标，二者 target 不同不可互证） | `configs/q30pro.config` | `overlay/q30pro/` | Build Q30 Pro |

## 目录结构（2026-12-20 结构统一版）

```
actions-build/
├── .github/workflows/              # 云编译工作流（三台设备各一个）
│   ├── build-sg350h.yml
│   ├── build-pt1500h10.yml
│   └── build-q30pro.yml
├── configs/                        # 各设备选包配置（唯一配置来源）
│   ├── sg350h.config
│   ├── pt1500h10.config
│   └── q30pro.config
├── overlay/                        # ★ 文件级定制的唯一入口，按 设备/模块 组织
│   │                               #   base 模块含 DNS 劫持防护（99-dns-firewall）
│   ├── sg350h/
│   │   ├── base/                   #   LAN 192.168.10.1、dnsmasq 退守 54、清道夫、时区
│   │   ├── adguardhome/            #   ADH 服务自启 / 内存上限 / 预置 adguardhome.yaml
│   │   └── wireguard/              #   WG 防火墙规则（zone/双向转发/WAN 放行 1194）
│   ├── pt1500h10/
│   │   ├── base/                   #   LAN 192.168.11.1、option 6、清道夫、时区
│   │   ├── adguardhome/
│   │   └── wireguard/
│   └── q30pro/
│       ├── base/                   #   旁路由模式
│       ├── adguardhome/
│       └── wireguard/
├── i18n/                           # po 翻译素材（编译期注入 feeds，非 rootfs 覆盖）
│   └── luci-app-adguardhome/zh_Hans.po
└── _workflows-可见备份/             # workflows 的可见镜像（防止 .github 上传遗漏）
```

**定制机制约定**（后续增删修补都按这个来）：

- **选包/去包** → 只改 `configs/<机型>.config`
- **改固件内文件/开机脚本** → 只改 `overlay/<机型>/<模块>/files/...`，改完无需动工作流
  （模块已在 `overlay_modules` 默认清单里；新增模块才需要把模块名加进 workflow 的默认清单）
- **lucky / vantage / 内嵌包** → 由 workflow 编译期从上游拉取（版本钉子在 workflow 注释里），
  仓库里不留副本
- **ADG 中文翻译** → `i18n/luci-app-adguardhome/zh_Hans.po`（工作流注入，不属于 overlay）
- **WG 防火墙端口** → `overlay/<机型>/wireguard/files/etc/uci-defaults/99-wireguard-firewall`
  第 6 行 `WG_PORT=1194`
- **DNS 劫持/DoT 封锁/HttpDNS 封锁** → `overlay/<机型>/base/files/etc/uci-defaults/99-dns-firewall`
  （sg350h 按 192.168.10.x 网段、pt1500h10 按 192.168.11.x 网段生成）

## 上传到 GitHub

整个仓库目录上传即可（`.github` 是隐藏目录，压缩包/文件管理器里注意别漏）：

```
actions-build/  ← 仓库根目录
├── .github/workflows/  （三个工作流 yml）
├── configs/
├── overlay/
├── i18n/
├── _workflows-可见备份/
└── README.md
```

`.github` 传不上去时用 `_workflows-可见备份/` 里的两个 yml：
网页上 Add file → Create new file，文件名输入 `.github/workflows/build-sg350h.yml`，
粘贴内容提交；pt1500 同理。传完后 Actions 页应出现两个工作流。

## 使用

1. **手动触发**：Actions → 选工作流 → Run workflow。可调参数：
   - `overlay_modules`：要打入固件的配置模块，默认 `base,adguardhome,wireguard`；
     不想预置某层就删掉对应名字（如只填 `base` 则固件不带 ADH 预置和 WG 防火墙规则）
   - `enable_ccache` / `enable_toolchain_cache`：缓存开关
   - `source_repo` / `source_branch`：临时换源码源或分支
2. **自动触发**：改动了对应 config / overlay / workflow 文件并 push 时自动编译；每周自动跟踪上游的 schedule 已备好（取消注释即启用）
3. **取固件**：仓库 Releases 页下载（带源码 SHA 的 tag，可随时回退重编译）
4. **OTA**：SG350H 固件内置 `luci-app-fwupdate`，LuCI 里把升级目标仓库改成 `Hudd721/actions-build`，以后网页端一键升级

## 维护

- **RTL9617C 源码特色功能（多宽带总控/PE/FXS/PON/流控v2/IPTVv2 与硬件加速、VPN 加速、
  攻击防护、流量镜像等）一律按源码默认勾选，不在 config 里增删开关**；
  运行期调整走 LuCI 各功能页（勾选指南见 2026-12-15 会话结论：PON 直连默认+按需点开）
- **加插件**：编辑 `configs/<机型>.config` 加一行 `CONFIG_PACKAGE_xxx=y`
  - 中文语言包规则：官方/luci.mk 构建的应用，中文包由 `CONFIG_LUCI_LANG_zh_Hans=y` 伞开关
    自动选中（构建期 defconfig 校验会确认 luci-i18n-base-zh-cn 生效）；**手写 Makefile 的
    第三方插件必须显式加** `CONFIG_PACKAGE_luci-i18n-<包名>-zh-cn=y`
- **改 ADG 预置规则/密码**：编辑 `overlay/<机型>/adguardhome/files/etc/adguardhome/adguardhome.yaml`
- **加新 overlay 模块**：建 `overlay/<机型>/<模块名>/files/...` 目录，触发时把模块名加进 `overlay_modules`
- **multiwan 插件版本**：pt1500 工作流里固定在 `d237b16`，要更新时改那个 SHA

## 自建 kmod 软件源（issue #269 第 7 节的落地）

用途：固件保持精简，刷机后按需 `apk add kmod-xxx`。kmod 与内核 vermagic 强绑定，
**只能装同一次构建产物里的 kmod**，所以固件和 kmod 源来自同一个 Release。

1. 触发编译时勾选 `all_kmods`（所有内核模块编为 .apk，不打进固件，编译时间会增加）
2. Release 里会多一个 `zwrt-sg350h-kmods-packages.tar.zst`（或 `pt1500h10-kmods-...`），
   解压得到 `packages/`（含索引 `packages.adb` 与全部 `kmod-*.apk`）
3. 新建一个仓库（如 `kmod-feed`）或用现有仓库，把 `packages/` 目录传上去，
   仓库 Settings → Pages 启用（选 main 分支 / root），得到页面地址
4. 路由器上添加自定义源并安装：
   ```sh
   echo "https://hudd721.github.io/kmod-feed/packages/packages.adb" >> /etc/apk/repositories.d/customfeeds.list
   apk update
   apk add kmod-<名字>
   ```
5. **固件升级后必须换 kmod 源**：每次 OTA 到新 Release（vermagic 变了），
   要用新 Release 里的 kmod tar 更新 Pages 内容，否则旧模块装不上

注意：PT1500 固件本身已内置大部分 kmod（BBR/CAKE/tproxy/WireGuard 等），
kmod 源对它增益有限；SG350H 走 ZWRT 精简固件思路时收益最大。

## 注意

- 仓库为 Public 时 GitHub Actions 不限时；Private 有 2000 分钟/月额度
- `adguardhome.yaml` 内含 admin 的密码哈希（bcrypt）：公开仓库会暴露它，
  请确保密码足够强，或把仓库转 Private / 自行更换哈希
- 首次编译无缓存约 45~90 分钟，第二次起 ccache 命中后通常 15~25 分钟
- ccache 缓存上限 4G（GitHub 仓库总缓存配额 10G，LRU 自动回收，满了可到 Actions → Caches 手动清）
