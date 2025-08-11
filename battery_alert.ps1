# =================================================================
# PowerShell 笔记本长时间连续充电提醒脚本
# 目标: 当笔记本连续连接电源达到指定天数时，发送桌面通知。
# =================================================================

# --- 您可以在这里自定义 ---
# 1. 提醒阈值（单位：天）
$ThresholdDays = 7

# 2. 检查频率（单位：秒）。由于检查的是天数，建议设置为每小时(3600秒)或几小时检查一次。
$CheckIntervalSeconds = 3600

# 3. 用于记录连接电源时间的日志文件路径。
#    默认存储在您的“文档”文件夹中，文件名为 PluggedInState.log
$StateFilePath = "$env:USERPROFILE\Documents\PluggedInState.log"
# --- 自定义设置结束 ---

# 无限循环，让脚本持续在后台监控
while ($true) {
    try {
        # 获取电池信息
        $battery = Get-CimInstance -ClassName Win32_Battery
        # BatteryStatus: 2 = 连接着AC电源, 1 = 正在使用电池
        $isPluggedIn = ($battery.BatteryStatus -eq 2)

        if ($isPluggedIn) {
            # --- 场景一：当前连接着电源 ---

            if (-not (Test-Path $StateFilePath)) {
                # 日志文件不存在，说明是刚插上电源。
                # 记录下当前时间并创建日志文件，开始计时。
                Set-Content -Path $StateFilePath -Value (Get-Date).ToString('o')
            } else {
                # 日志文件已存在，说明之前就插着电源。
                # 读取文件中记录的开始时间。
                $startTime = [datetime]::Parse((Get-Content -Path $StateFilePath))
                # 计算已经连接了多久。
                $duration = (Get-Date) - $startTime

                # 检查是否超过了设定的天数。
                if ($duration.TotalDays -ge $ThresholdDays) {
                    # 达到阈值，发送通知！
                    $daysConnected = [math]::Round($duration.TotalDays) # 取整数天
                    New-BurntToastNotification -Text "长时间充电提醒", "您的笔记本已连续连接电源 ${daysConnected} 天，建议拔下电源使用一段时间以保养电池。"

                    # 发送通知后删除日志文件，重置计时器，避免重复提醒。
                    Remove-Item -Path $StateFilePath -Force
                }
            }
        } else {
            # --- 场景二：当前未使用电源（正在放电）---

            if (Test-Path $StateFilePath) {
                # 如果日志文件还存在，说明用户刚刚拔掉了电源。
                # 删除日志文件，以便下次插入时重新计时。
                Remove-Item -Path $StateFilePath -Force
            }
        }
    } catch {
        # 如果获取电池信息失败 (例如在台式机上运行)，脚本会自动停止。
        break
    }

    # 等待指定的时间后，进行下一次检查。
    Start-Sleep -Seconds $CheckIntervalSeconds
}