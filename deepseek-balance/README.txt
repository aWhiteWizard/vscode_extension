@echo off
echo =============================================
echo   DeepSeek Balance 扩展 - 本地安装指南
echo =============================================
echo.
echo 方法一：直接在 VS Code 中加载（推荐）
echo -----------------------------------------
echo 1. 打开 VS Code
echo 2. 按 Ctrl+Shift+P 打开命令面板
echo 3. 输入并选择 "Developer: Install Extension from Location..."
echo 4. 选择本文件夹: .vscode\deepseek-balance
echo 5. 重启 VS Code
echo.
echo.
echo 方法二：打包成 .vsix 文件
echo -----------------------------------------
echo 需要先安装 Node.js 和 vsce:
echo   1. 下载安装 Node.js: https://nodejs.org/
echo   2. 运行: npm install -g @vscode/vsce
echo   3. 运行: vsce package
echo   4. 在 VS Code 中安装生成的 .vsix 文件
echo.
echo.
echo =============================================
echo  使用说明
echo =============================================
echo.
echo 1. 安装扩展后，VS Code 右下角状态栏会显示
echo    "DeepSeek: ¥xx.xx"
echo.
echo 2. 首次使用，点击状态栏项，或按 Ctrl+Shift+P
echo    输入 "DeepSeek: 设置 API Key"
echo.
echo 3. 输入你的 DeepSeek API Key
echo    （可从 https://platform.deepseek.com/ 获取）
echo.
echo 4. 余额会自动显示在状态栏！
echo.
echo 5. 每 30 分钟自动刷新，也可以点击手动刷新
echo.
pause
