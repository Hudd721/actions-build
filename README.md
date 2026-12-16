# actions-build — 自用固件云编译仓库

轻量配置仓库：**只放配置与 overlay，不放源码**。编译时自动克隆上游源码，产出固件发布到本仓库 Releases。

| 机型 | 上游源码 | 配置 | overlay 目录 | 触发工作流 |
|---|---|---|---|---|
| STAR SG350H (ZX279133) | `fxfall/ZWRT@next` | `configs/sg350h.config` | `overlay/sg350h/` | Build SG350H |
| YouHua PT1500-H10 2.5G (RTL9617C) | `crysister/rtl9617c-immortalwrt@master` | `configs/pt1500h10.config` | `overlay/pt1500h10/` | Build PT1500-H10 |

## 目录结构

```
actions-build/
├── configs/
│   ├── sg350h.config              # 选包配置（make defconfig 自动补齐依赖）
│   └── pt1500h10.config
├── overlay/                       # 开箱即用预配置（rootfs 覆盖层）
│   ├── sg350h/
│   │   ├── base/                  # LAN 192.168.10.1、dnsmasq 退守 54、清道夫、时区
│   │   └── adguardhome/           # ADH 服务自启 / 内存上限 / 预置 adguardhome.yaml
│   └── pt1500h10/
│       ├── base/                  # LAN 192.168.11.1、option 6、清道夫、时区
│       └── adguardhome/
└── .github/workflows/
    ├── build-sg350h.yml
    └── build-pt1500h10.yml
```

## 上传到 GitHub

仓库根目录必须有这 4 项（**缺一不可**，`.github` 是隐藏目录，压缩包/文件管理器里注意别漏）：

```
actions-build/  ← 仓库根目录
├── .github/workflows/build-sg350h.yml
├── .github/workflows/build-pt1500h10.yml
├── configs/
├── overlay/
└── README.md
```

`.github` 传不上去时用 `_workflows-可见备份/` 里的两个 yml：
网页上 Add file → Create new file，文件名输入 `.github/workflows/build-sg350h.yml`，
粘贴内容提交；pt1500 同理。传完后 Actions 页应出现两个工作流。

## 使用

1. **手动触发**：Actions → 选工作流 → Run workflow。可调参数：
   - `overlay_modules`：要打入固件的配置模块，默认 `base,adguardhome`；不想预置 ADH 就只填 `base`
   - `enable_ccache` / `enable_toolchain_cache`：缓存开关
   - `source_repo` / `source_branch`：临时换源码源或分支
2. **自动触发**：改动了对应 config / overlay / workflow 文件并 push 时自动编译；每周自动跟踪上游的 schedule 已备好（取消注释即启用）
3. **取固件**：仓库 Releases 页下载（带源码 SHA 的 tag，可随时回退重编译）
4. **OTA**：SG350H 固件内置 `luci-app-fwupdate`，LuCI 里把升级目标仓库改成 `Hudd721/actions-build`，以后网页端一键升级

## 维护

- **加插件**：编辑 `configs/<机型>.config` 加一行 `CONFIG_PACKAGE_xxx=y`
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

> 注：部分内容可能由AI生成
