# autohotkey

个人常用的 [AutoHotkey v2](https://www.autohotkey.com/) 脚本集合。仓库根目录下的每个 `.ahk` 脚本都会由 GitHub Actions 自动编译为独立的 Windows 可执行程序，并在打 tag 时发布到 [Releases](../../releases)。

## 脚本清单

| 脚本 | 用途 |
|------|------|
| [`capslock.ahk`](capslock.ahk) | 关闭 CapsLock 大写锁定，并把 CapsLock 映射为切换输入法（`Ctrl+Space`）。针对通过 [Moonlight](https://moonlight-stream.org/) 串流时 macOS「短按 CapsLock 切输入法」被重放成两次 CapsLock、导致连发两次 `Ctrl+Space`（英→中→英 闪回）的问题，做了 250ms 去抖。 |

## 使用方式

**方式一：下载可执行程序（无需安装 AutoHotkey）**

前往 [Releases](../../releases) 下载最新的 `autohotkey-scripts-<版本>.zip`，解压后运行需要的 `.exe` 即可。

**方式二：直接运行脚本（需安装 AutoHotkey v2）**

安装 [AutoHotkey v2](https://www.autohotkey.com/) 后，双击对应的 `.ahk` 文件运行。

### 全功能合一版

当仓库包含多个脚本时，发布包中会额外提供一个 `autohotkey-all.exe`，它内置了全部脚本的功能，运行它一个程序即可启用所有脚本。

> 说明：合一版假设各脚本互不冲突（无同名全局变量、无冲突的热键定义）。如需精细控制，请使用各脚本对应的独立 `.exe`。

## 发布

向仓库推送一个形如 `v1.0.0` 的 git tag，即触发自动构建并创建对应的 GitHub Release：

```bash
git tag v1.0.0
git push origin v1.0.0
```

每次推送到 `main` 分支也会触发一次编译，产物作为构建 artifact 保留，用于验证编译是否通过（不创建 Release）。

## 许可证

[MIT](LICENSE) © 2026 MoonFruit
