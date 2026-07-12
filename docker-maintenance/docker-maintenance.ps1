<#
.SYNOPSIS
    Docker 编译环境维护脚本
.DESCRIPTION
    提供 Docker 编译环境的日常维护、清理和诊断功能
    包括：清理 Docker 缓存、压缩 VHDX、检查状态等
.PARAMETER Clean
    清理 Docker 未使用的资源（镜像、容器、构建缓存）
.PARAMETER Compact
    清理后压缩 WSL2 VHDX 虚拟磁盘文件（需管理员权限）
.PARAMETER Status
    查看 Docker 磁盘占用状态
.PARAMETER FullMaintenance
    执行完整维护：清理 + 压缩 + 状态检查（推荐每月执行一次）
.PARAMETER Help
    显示帮助信息
.EXAMPLE
    .\docker-maintenance.ps1 -Status
    查看当前 Docker 磁盘占用情况

    .\docker-maintenance.ps1 -Clean
    清理未使用的 Docker 资源

    .\docker-maintenance.ps1 -Compact
    清理后压缩 VHDX 文件（需管理员运行）

    .\docker-maintenance.ps1 -FullMaintenance
    完整维护（推荐）
#>

param(
    [switch]$Help,
    [switch]$Clean,
    [switch]$Compact,
    [switch]$Status,
    [switch]$FullMaintenance
)

$VhdxPath = "D:\DockerBackup\DockerDesktopWSL\disk\docker_data.vhdx"

# ============================================================
# 显示帮助
# ============================================================
if ($Help) {
    Get-Help $MyInvocation.MyCommand.Path -Detailed
    exit 0
}

# ============================================================
# 检查 Docker 状态
# ============================================================
function Show-Status {
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "  Docker 磁盘占用状态" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan

    Write-Host "`n>>> Docker 磁盘使用情况:" -ForegroundColor Yellow
    docker system df

    Write-Host "`n>>> Docker 镜像列表:" -ForegroundColor Yellow
    docker images

    Write-Host "`n>>> VHDX 文件大小:" -ForegroundColor Yellow
    if (Test-Path $VhdxPath) {
        $size = (Get-Item $VhdxPath).Length / 1GB
        Write-Host "    $VhdxPath" -ForegroundColor White
        Write-Host "    大小: $([math]::Round($size, 2)) GB" -ForegroundColor White
    } else {
        Write-Host "    VHDX 文件未找到（路径可能不同）" -ForegroundColor White
    }

    Write-Host "`n>>> 构建缓存大小:" -ForegroundColor Yellow
    docker buildx du 2>$null
}

# ============================================================
# 清理 Docker 资源
# ============================================================
function Invoke-Clean {
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "  Step 1/2: 清理 Docker 未使用资源" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan

    Write-Host "`n>>> 清理未使用的镜像、容器、构建缓存 ..." -ForegroundColor Yellow
    docker system prune -a --volumes -f

    if ($LASTEXITCODE -eq 0) {
        Write-Host ">>> Docker 清理完成!" -ForegroundColor Green
    } else {
        Write-Host ">>> 清理失败，请检查 Docker 是否在运行" -ForegroundColor Red
        exit 1
    }
}

# ============================================================
# 压缩 VHDX
# ============================================================
function Invoke-Compact {
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "  Step 2/2: 压缩 WSL2 VHDX 虚拟磁盘" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan

    if (-not (Test-Path $VhdxPath)) {
        Write-Host ">>> 未找到 VHDX 文件: $VhdxPath" -ForegroundColor Red
        Write-Host "    请修改脚本中的 `$VhdxPath 为你实际的路径" -ForegroundColor Yellow
        return
    }

    # 检查是否管理员权限
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Host ">>> 压缩 VHDX 需要管理员权限！" -ForegroundColor Red
        Write-Host "    请以管理员身份重新运行: .\docker-maintenance.ps1 -Compact" -ForegroundColor Yellow
        exit 1
    }

    Write-Host ">>> 退出 Docker Desktop ..." -ForegroundColor Yellow
    & "C:\Program Files\Docker\Docker\Docker Desktop.exe" --shutdown 2>$null
    Start-Sleep -Seconds 5

    Write-Host ">>> 压缩 VHDX 文件 ..." -ForegroundColor Yellow
    $diskpartCmds = @"
select vdisk file="$VhdxPath"
compact vdisk
exit
"@
    $diskpartCmds | diskpart

    if ($LASTEXITCODE -eq 0) {
        Write-Host ">>> VHDX 压缩完成!" -ForegroundColor Green
        $newSize = (Get-Item $VhdxPath).Length / 1GB
        Write-Host "    压缩后大小: $([math]::Round($newSize, 2)) GB" -ForegroundColor Green
        Write-Host "`n请重新启动 Docker Desktop" -ForegroundColor Yellow
    } else {
        Write-Host ">>> 压缩失败，请手动操作" -ForegroundColor Red
    }
}

# ============================================================
# 主调度
# ============================================================
if ($Status) {
    Show-Status
    exit 0
}

if ($Clean) {
    Invoke-Clean
    Show-Status
    exit 0
}

if ($Compact) {
    Invoke-Compact
    exit 0
}

if ($FullMaintenance) {
    Write-Host "============================================" -ForegroundColor Green
    Write-Host "  Docker 完整维护" -ForegroundColor Green
    Write-Host "  推荐每月执行一次" -ForegroundColor Green
    Write-Host "============================================" -ForegroundColor Green

    Invoke-Clean
    Invoke-Compact

    Write-Host "`n============================================" -ForegroundColor Green
    Write-Host "  ✓ 维护完成!" -ForegroundColor Green
    Write-Host "============================================" -ForegroundColor Green
    exit 0
}

# 没有参数时显示帮助
Get-Help $MyInvocation.MyCommand.Path -Detailed
