# Alist Magisk

基于 [OpenList](https://github.com/OpenListTeam/OpenList) 源码编译的 Magisk 模块，在 Android 设备上开机自启动 Alist 文件管理服务。

## 功能特性

- **开机自启** — 刷入后重启自动运行，无需任何操作
- **进程守护** — 每 30 秒检测进程状态，崩溃自动重启
- **Magisk 开关控制** — 关闭模块 30 秒内自动停服，无需重启；重新开启后重启恢复
- **首次安装自动配置** — 自动设置管理员密码 `admin`，自动挂载本地存储 `/storage/emulated/0` → `/本地存储`
- **双版本可选** — 完整版（功能最全）和 Lite 精简版（体积更小）
- **兼容 Magisk v20.4+**

## 安装

1. 从 [Releases](https://github.com/OpenListTeam/Alist-Magisk/releases) 下载 zip
   - `Alist-Magisk-x.x.x.zip` — 完整版
   - `Alist-Magisk-x.x.x-lite.zip` — 精简版（Lite 前端，体积小 30-40%）
2. Magisk App → 模块 → 从本地安装
3. 重启设备

## 使用

### 访问管理面板

同一局域网浏览器访问 `http://手机IP:5244`，用户名 `admin`，密码 `admin`。

### 首次安装自动配置

刷入时自动完成以下配置（参照 AListLiteAndroid）：

| 配置项 | 值 |
|--------|-----|
| 管理员密码 | `admin` |
| 存储驱动 | Local（本机存储） |
| 挂载路径 | `/本地存储` |
| 实际目录 | `/storage/emulated/0`（手机内部存储根目录） |
| 显示隐藏文件 | 是 |
| 新建目录权限 | 777 |
| 删除策略 | 永久删除（不进回收站） |
| WebDAV 代理 | native_proxy |

### Magisk 开关控制

- **关闭**：Magisk 中关闭模块 → 守护进程 30 秒内检测到 `disable` 文件 → 自动停止服务，**无需重启**
- **开启**：Magisk 中重新开启 → 重启设备 → 服务自动恢复

## 目录

| 路径 | 说明 |
|------|------|
| `/data/adb/alist/data/` | 数据目录（config.json、SQLite 数据库） |
| `/data/adb/alist/alist.log` | 运行日志 |

## 构建

GitHub Actions 自动从 OpenList 源码 + NDK r26b 交叉编译 android-arm64 二进制，同时产出完整版和 Lite 版两个 zip。

- 推送 `v*` 标签自动触发发版
- 或手动触发 "Build & Release" 工作流

## 常见问题

**Q: 如何查看 Alist 是否正常运行？**

```bash
ps -ef | grep alist
```

**Q: 如何查看日志？**

```bash
cat /data/adb/alist/alist.log
```

**Q: 如何手动重启？**

```bash
pkill -f alist_bin
# 守护进程会在 30 秒内自动重启
```

**Q: 忘记管理员密码？**

```bash
# 重置为 admin
/data/adb/modules/alist_magisk/alist_bin admin set admin --data /data/adb/alist/data

# 或删除数据目录重新初始化（丢失所有配置）
rm -rf /data/adb/alist/data
```

**Q: 首页显示 "Welcome to the OpenList project!" 是报错吗？**

不是，这是 OpenList 默认站点公告，后台管理面板可修改或删除。

**Q: 如何添加其他存储（阿里云盘、WebDAV 等）？**

登录管理面板 → 存储 → 添加，选择对应驱动类型填写配置即可。

**Q: 完整版和 Lite 版有什么区别？**

Lite 版使用精简前端，去掉了部分重型 UI 组件，功能完全一致，体积更小，适合手机端使用。

## License

MIT