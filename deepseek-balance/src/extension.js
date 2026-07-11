const vscode = require('vscode');
const https = require('https');

const DEEPSEEK_API_URL = 'https://api.deepseek.com/user/balance';
const CONFIG_SECTION = 'deepseekBalance';

/**
 * @param {vscode.ExtensionContext} context
 */
function activate(context) {
    console.log('DeepSeek Balance 扩展已激活');

    // 创建状态栏项
    const statusBarItem = vscode.window.createStatusBarItem(
        vscode.StatusBarAlignment.Right,
        100
    );
    statusBarItem.command = 'deepseekBalance.refresh';
    statusBarItem.tooltip = '点击刷新 DeepSeek 余额';
    statusBarItem.text = '$(loading~spin) DeepSeek...';
    statusBarItem.show();

    // 刷新余额函数
    async function fetchBalance() {
        const config = vscode.workspace.getConfiguration(CONFIG_SECTION);
        const apiKey = config.get('apiKey');

        if (!apiKey) {
            statusBarItem.text = '$(error) 未设置 API Key';
            statusBarItem.tooltip = '点击设置 DeepSeek API Key';
            statusBarItem.command = 'deepseekBalance.setApiKey';
            return;
        }

        statusBarItem.text = '$(loading~spin) DeepSeek...';
        statusBarItem.command = 'deepseekBalance.refresh';

        try {
            const balance = await new Promise((resolve, reject) => {
                const req = https.request(DEEPSEEK_API_URL, {
                    method: 'GET',
                    headers: {
                        'Accept': 'application/json',
                        'Authorization': `Bearer ${apiKey}`
                    }
                }, (res) => {
                    let data = '';
                    res.on('data', chunk => data += chunk);
                    res.on('end', () => {
                        try {
                            resolve(JSON.parse(data));
                        } catch (e) {
                            reject(new Error(`解析响应失败: ${data}`));
                        }
                    });
                });
                req.on('error', reject);
                req.end();
            });

            // 调试：打印原始返回数据到控制台（按 Ctrl+Shift+U 查看输出面板）
            console.log('DeepSeek Balance API raw response:', JSON.stringify(balance, null, 2));

            if (balance.error) {
                statusBarItem.text = '$(error) API 错误';
                statusBarItem.tooltip = balance.error.message || JSON.stringify(balance.error);
            } else {
                // DeepSeek API 返回结构: { is_available: bool, balance_infos: [{ currency, total_balance, granted_balance, topped_up_balance }] }
                let totalBalance = 0;
                if (balance.balance_infos && balance.balance_infos.length > 0) {
                    const info = balance.balance_infos[0];
                    totalBalance = parseFloat(info.total_balance) || 0;
                } else if (typeof balance.balance === 'number') {
                    totalBalance = balance.balance;
                }
                statusBarItem.text = `$(database) DeepSeek: ¥${totalBalance.toFixed(2)}`;
                statusBarItem.tooltip = `可用余额: ¥${totalBalance.toFixed(2)}\n点击刷新`;
            }
        } catch (err) {
            statusBarItem.text = '$(error) 请求失败';
            statusBarItem.tooltip = `错误: ${err.message}\n点击重试`;
            vscode.window.showErrorMessage(`查询 DeepSeek 余额失败: ${err.message}`);
        }
    }

    // 设置 API Key 命令
    const setApiKeyCommand = vscode.commands.registerCommand('deepseekBalance.setApiKey', async () => {
        const key = await vscode.window.showInputBox({
            prompt: '请输入你的 DeepSeek API Key',
            password: true,
            placeHolder: 'sk-xxxxxxxxxxxxxxxxxxxxxxxx',
            ignoreFocusOut: true
        });
        if (key) {
            const config = vscode.workspace.getConfiguration(CONFIG_SECTION);
            await config.update('apiKey', key, vscode.ConfigurationTarget.Global);
            vscode.window.showInformationMessage('DeepSeek API Key 已保存！');
            fetchBalance();
        }
    });

    // 刷新命令
    const refreshCommand = vscode.commands.registerCommand('deepseekBalance.refresh', fetchBalance);

    // 定时刷新：每 30 分钟自动刷新一次
    const interval = setInterval(fetchBalance, 30 * 60 * 1000);

    context.subscriptions.push(statusBarItem, setApiKeyCommand, refreshCommand, interval);

    // 启动时立即刷新
    fetchBalance();
}

function deactivate() {}

module.exports = { activate, deactivate };
