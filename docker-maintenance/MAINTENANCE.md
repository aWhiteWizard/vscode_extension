# Docker 编译环境维护指南

## 目录

1. [日常编译](#1-日常编译)
2. [磁盘空间管理](#2-磁盘空间管理)
3. [Docker 镜像管理](#3-docker-镜像管理)
4. [常见问题](#4-常见问题)

---

## 1. 日常编译

### 编译命令

```powershell
# 全部编译（Linux + U-Boot + 应用）
.\docker-build.ps1

# 只编译 Linux 内核
.\docker-build.ps1 -Target linux

# 只编译 U-Boot
.\docker-build.ps1 -Target uboot

# 只编译应用
.\docker-build.ps1 -Target app

# 编译 Linux + 应用
.\docker-build.ps1 -Target linux+app

# 编译 Buildroot Rootfs
.\docker-build.ps1 -Target rootfs

# 查看帮助
.\docker-build.ps1 -Help
```

### 交互式配置

```powershell
# Linux 内核 menuconfig
.\docker-build.ps1 -Menuconfig linux

# U-Boot menuconfig
.\docker-build.ps1 -Menuconfig uboot
```

> 退出 menuconfig 时会自动保存配置到 `hwt/` 目录下。

### 其他选项

```powershell
.\docker-build.ps1 -BuildType Release   # Release 模式
.\docker-build.ps1 -Jobs 8              # 8 线程并行
.\docker-build.ps1 -SkipLogin           # 跳过 SWR 登录
.\docker-build.ps1 -Clean               # 清理后编译
```

---

## 2. 磁盘空间管理

### 为什么磁盘会越来越大？

Docker Desktop 使用 WSL2 后端时，所有数据存储在
`D:\DockerBackup\DockerDesktopWSL\disk\docker_data.vhdx` 文件中。

每次 `docker build` 和 `docker push` 都会产生大量缓存数据：

- **构建缓存**（Build Cache）：`docker build` 产生的中间层
- **镜像层**：旧版本的镜像不会被自动删除
- **临时文件**：`--build-context` 传输的源码包

这些数据删除后，VHDX 文件**不会自动收缩**，需要手动压缩。

### 一键维护脚本

推荐每月执行一次完整维护：

```powershell
# 完整维护（清理 + 压缩 + 状态检查）
.\docker-maintenance.ps1 -FullMaintenance
```

> **注意**：压缩 VHDX 需要**管理员权限**，请以管理员身份运行 PowerShell。

### 单独操作

```powershell
# 查看 Docker 磁盘占用
.\docker-maintenance.ps1 -Status

# 仅清理未使用的 Docker 资源
.\docker-maintenance.ps1 -Clean

# 仅压缩 VHDX（需管理员权限）
.\docker-maintenance.ps1 -Compact
```

### 手动操作步骤

如果不想用脚本，也可以手动操作：

**Step 1：清理 Docker 资源**
```powershell
docker system prune -a --volumes -f
```

**Step 2：压缩 VHDX**
1. 退出 Docker Desktop（右键系统托盘图标 → Quit）
2. 以**管理员身份**打开 PowerShell
3. 执行：
```powershell
diskpart
```
4. 在 diskpart 中：
```
select vdisk file="D:\DockerBackup\DockerDesktopWSL\disk\docker_data.vhdx"
compact vdisk
exit
```
5. 重新启动 Docker Desktop

---

## 3. Docker 镜像管理

### 构建并推送镜像到华为云 SWR

```powershell
.\docker-push.ps1
```

### 本地测试镜像（不推送）

```powershell
.\docker-push.ps1 -SkipPush
```

### 指定标签

```powershell
.\docker-push.ps1 -ImageTag v1.1
```

### 何时需要重新构建镜像？

| 场景 | 需要重建镜像 |
|------|:-----------:|
| 修改了 `hwt/` 内容 | ❌ 不需要（挂载到容器内） |
| 修改了 `build-linux-uboot.sh` | ❌ 不需要（挂载到容器内） |
| 更换了 Linux 内核版本 | ✅ 需要 |
| 更换了 U-Boot 版本 | ✅ 需要 |
| 更换了 Buildroot 版本 | ✅ 需要 |
| 更新了 Buildroot DL 缓存 | ✅ 需要 |

---

## 4. 常见问题

### Q: VHDX 文件太大，压缩后还是很大？

可能原因是 Docker 运行时无法完全压缩。尝试：
1. 先执行完整清理：`docker system prune -a --volumes -f`
2. 退出 Docker Desktop
3. 使用 diskpart 压缩

### Q: 编译报错 "No space left on device"

WSL2 的虚拟磁盘满了。执行维护：

```powershell
.\docker-maintenance.ps1 -FullMaintenance
```

### Q: Docker Desktop 提示 Version v1.0 不存在

如果推送了新版本但使用旧标签，需要先拉取最新镜像：

```powershell
docker pull swr.cn-southwest-2.myhuaweicloud.com/image-linuxenv/fw-builder-env:v1.0
```

或者构建时用 `-SkipLogin` 跳过登录检查。

### Q: 如何查看当前 Docker 的磁盘占用？

```powershell
docker system df
```

### Q: 如何查看当前使用的镜像？

```powershell
docker images
```
