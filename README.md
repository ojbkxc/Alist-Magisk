# Alist Magisk

一个 Magisk 模块，基于 [OpenList](https://github.com/OpenListTeam/OpenList) 源码编译，在 Android 设备上开机自启动 Alist 文件管理服务。

## 功能特性

- **开机自启** - 刷入后重启即自动运行，无需任何额外操作
- **进程守护** - 每 30 秒检测进程状态，崩溃自动重启
- **Web 管理面板** - 端口 5244，浏览器直接访问
- **Magisk 开关控制** - 关闭模块 30 秒内自动停服，无需重启；重新开启后重启设备恢复
- **兼容性强** - 支持 Magisk v20.4+
- **源码编译** - 基于 OpenList 源码 + NDK r26b 交叉编译 (android-arm64)

## 安装方法

1. 从 [Releases](https://github.com/OpenListTeam/Alist-Magisk/releases) 下载最新版本的 zip 文件
2. 打开 Magisk App → 模块 → 从本地安装
3. 选择下载的 zip 文件
4. 重启设备

重启后 Alist 自动运行，浏览器访问管理面板：

```
http://设备IP:5244
```

## 使用方法

### 访问管理面板

设备重启后，在同一局域网下用浏览器访问：

```
http://手机IP:5244
```

### 获取初始密码

首次启动后，查看日志获取初始管理员密码：

```bash
# ADB 连接设备后执行
cat /data/adb/alist/alist.log | grep password
```

### Magisk 开关控制

- **关闭服务**：在 Magisk 中关闭本模块，守护进程检测到 `disable` 文件后，30 秒内自动停止 Alist，**无需重启**
- **重新开启**：在 Magisk 中重新开启本模块后，重启设备即可恢复运行

## 目录结构

```
Alist-Magisk/
├── META-INF/                    # Magisk 安装配置
│   └── com/google/android/
│       ├── update-binary        # 安装脚本
│       └── updater-script       # 更新脚本
├── system/
│   └── bin/
│       └── alist                # Alist 二进制文件（Actions 编译时替换）
├── customize.sh                 # Magisk 安装脚本
├── module.prop                  # 模块属性
├── service.sh                   # 服务启动 + 守护脚本
└── .github/workflows/           # CI/CD 构建流水线
```

## 配置目录

| 路径 | 说明 |
|------|------|
| `/data/adb/alist/data/` | 数据目录（含 config.json、数据库等） |
| `/data/adb/alist/alist.log` | 运行日志 |

## 编译说明

本项目通过 GitHub Actions 自动从 OpenList 源码编译 android-arm64 二进制并打包。

手动触发发版：
1. 进入 Actions 页面
2. 选择 "Build & Release" 工作流
3. 点击 "Run workflow"
4. 输入版本号（如 v1.0.1）

或推送 `v*` 标签自动触发发版。

## 常见问题

**Q: 如何查看 Alist 是否正常运行？**

```bash
# ADB 连接设备后执行
ps -ef | grep alist
```

**Q: 如何查看日志？**

```bash
cat /data/adb/alist/alist.log
```

**Q: 如何手动重启 Alist？**

```bash
# 停止
pkill -f alist_bin

# 启动（守护进程会自动重启，无需手动操作）
# 如果守护进程未运行，可手动启动：
/data/adb/modules/alist_magisk/alist_bin server --data /data/adb/alist/data &
```

**Q: 忘记管理员密码怎么办？**

```bash
# 查看日志中的初始密码
cat /data/adb/alist/alist.log | grep password

# 或删除数据目录重新生成（会丢失所有配置）
rm -rf /data/adb/alist/data
# 重启设备后自动重新初始化
```

## License

MIT License