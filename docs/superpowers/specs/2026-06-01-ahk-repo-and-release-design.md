# AutoHotkey 脚本仓库与自动打包发布 — 设计文档

日期：2026-06-01

## 目标

把当前仓库初始化为一个「个人常用 AutoHotkey 脚本集合」，并提供：

1. `README.md`：项目说明与脚本清单。
2. `LICENSE`：MIT 许可证。
3. GitHub Actions workflow：把仓库内的 AutoHotkey v2 脚本自动编译为 Windows 可执行程序，并在打 tag 时发布到 GitHub Release。

## 范围与约定

- 所有脚本面向 **AutoHotkey v2**（现有 `capslock.ahk` 即 v2 语法）。
- **仓库根目录下所有 `.ahk` 文件**都会被自动编译，新增脚本无需修改任何配置。
- 每个 `.ahk` 编译为同名 `.exe`（如 `capslock.ahk` → `capslock.exe`）。
- 当根目录 `.ahk` 文件 **多于 1 个** 时，额外生成一个「全功能合一」的 `autohotkey-all.exe`。

## 仓库结构

```
autohotkey/
├── .github/
│   └── workflows/
│       └── build.yml          # 编译 + 验证 + 发布
├── docs/
│   └── superpowers/
│       └── specs/
│           └── 2026-06-01-ahk-repo-and-release-design.md
├── capslock.ahk               # 现有脚本
├── README.md
└── LICENSE                    # MIT
```

## 编译工具链

经调研确认：AutoHotkey v2 官方主发布包**不包含** Ahk2Exe 编译器，二者需分别获取。

- AutoHotkey v2 解释器：来自 `AutoHotkey/AutoHotkey` 仓库 release 的 `AutoHotkey_<ver>.zip`，解压后含 `AutoHotkey64.exe`（用作编译 base）。
- Ahk2Exe 编译器：来自 `AutoHotkey/Ahk2Exe` 仓库 release 的 `Ahk2Exe.zip`，解压后含 `Ahk2Exe.exe`。

编译命令核心形式：

```
Ahk2Exe.exe /in <脚本>.ahk /out <脚本>.exe /base <AutoHotkey64.exe 路径>
```

约束：编译 v2 脚本时 `/base` **必须**指向 v2 的 `AutoHotkey64.exe`。

### 方案选择：手动下载官方 zip（而非现成 Marketplace action）

采用「手动下载官方 zip + PowerShell 编译」，理由：

- 完全只依赖官方仓库，无第三方信任风险。
- 天然契合「扫描根目录所有 `.ahk`」的循环编译需求（现成 action 一次只编一个文件，处理动态文件列表别扭）。
- 配合缓存可控、可复现。

## 版本策略：始终使用最新版本

workflow 运行时通过 GitHub API 动态解析最新版本，不写死版本号：

- AutoHotkey：取 `AutoHotkey/AutoHotkey` 最新的 **v2** 稳定 release（按 tag 过滤 `v2.*`，避免误取 v1 发布）。
- Ahk2Exe：取 `AutoHotkey/Ahk2Exe` 最新 release。

解析得到的版本号作为后续步骤的输出（step outputs），供缓存 key 与下载 URL 使用。

权衡：永远用最新编译器、无需维护版本号；代价是上游破坏性变更可能影响构建——对个人仓库可接受，且每次 push 都会验证编译。

## 缓存策略

使用 `actions/cache`，**AutoHotkey 与 Ahk2Exe 各自独立缓存**，各自以自己的版本号作为 key，独立失效：

- 缓存 A — AutoHotkey：路径为解压后的 AutoHotkey 解释器目录，key 形如 `ahk-${{ runner.os }}-<AHK_VERSION>`。
- 缓存 B — Ahk2Exe：路径为解压后的编译器目录，key 形如 `ahk2exe-${{ runner.os }}-<AHK2EXE_VERSION>`。

仅在对应缓存未命中（cache miss）时执行该组件的下载与解压；命中则直接复用。版本不变时持续命中、加速构建；上游发新版时 key 自动变化、触发重新下载。

## workflow 触发与作业流程

运行环境：`windows-latest`。

触发事件：

- **push 到 `main`**：编译后把所有 `.exe` 作为 **artifact** 上传，用于验证编译是否通过，**不**创建 Release。
- **push tag `v*`**（如 `v1.0.0`）：编译后将所有 `.exe` 打包为单个 zip（命名如 `autohotkey-scripts-<tag>.zip`），用 `softprops/action-gh-release` 创建 **GitHub Release** 并上传该 zip 作为附件。

单一 job 的步骤顺序：

1. `actions/checkout`。
2. 解析最新版本号（AutoHotkey v2、Ahk2Exe），输出为 step outputs。
3. 恢复缓存 A（AutoHotkey），miss 时下载并解压。
4. 恢复缓存 B（Ahk2Exe），miss 时下载并解压。
5. 编译：遍历根目录所有 `.ahk`，逐个 `Ahk2Exe.exe /in ... /out ... /base AutoHotkey64.exe`。
6. 合一构建（仅当根目录 `.ahk` 多于 1 个）：生成临时聚合脚本（用 `#Include` 引入全部 `.ahk`），编译为 `autohotkey-all.exe`。
7. 校验：每个产出的 `.exe` 用 `Test-Path` 确认确实生成（因 Ahk2Exe 退出码不可靠），缺失则使 job 失败。
8. 分发：
   - tag 触发 → 打包 zip，创建 Release 并上传。
   - 否则 → `actions/upload-artifact` 上传所有 `.exe`。

## 「全功能合一」exe 说明

- 实现方式：构建期生成一个临时 `.ahk`，内容为对每个根目录脚本的 `#Include`，再整体编译为 `autohotkey-all.exe`。
- 行为：各脚本的自动执行段依次运行、热键合并。
- 已知限制：若不同脚本存在同名全局变量或冲突的热键定义，合一版可能行为异常。对个人脚本集可接受；README 中注明「合一版假设各脚本互不冲突」。
- 单脚本时不生成合一版，避免与该脚本独立 exe 重复。

## README.md 内容

- 项目简介：个人常用 AutoHotkey 脚本集合。
- 脚本清单：表格列出每个脚本及用途。首条为 `capslock.ahk`——通过 Moonlight 串流时，对 macOS「短按 CapsLock 切输入法」被重放成两次 CapsLock 导致的连发 Ctrl+Space 做 250ms 去抖。
- 使用方式：直接下载 Release 中的 exe 运行；或自行用 AutoHotkey v2 运行 `.ahk`。
- 发布方式：打 `v*` tag 即自动构建并发布 Release。
- 合一版 exe 说明与其假设。
- 许可证说明。

## LICENSE

标准 MIT，版权人 `MoonFruit`，年份 2026。

## 成功标准

- push 到 `main` 后 workflow 成功，artifact 含 `capslock.exe`。
- 打 `v*` tag 后自动创建 Release，附带含全部 exe 的 zip。
- 新增一个 `.ahk` 到根目录后，无需改 workflow 即被编译；且因脚本数 > 1，zip 中额外出现 `autohotkey-all.exe`。
- 二次构建（版本未变）时命中两个缓存，跳过下载。
