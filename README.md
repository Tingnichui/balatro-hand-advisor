# 出牌助手 · Balatro Hand Advisor

Windows Steam 单人原版的非官方中文 MOD，当前版本 **0.2.1-alpha**。在选择手牌时预估得分和本手金钱变化，按已有牌序列出三个候选组合。尚未在完整 Steam 对局中实测。

Windows 下加载助手时会自动隐藏独立的 Lovely 控制台，日志照常保留。由于加载器先启动，窗口可能短暂闪现。共享控制台或无法确认来源时保持原样。

## 安装与移除

1. 退出游戏。按 [Lovely](https://github.com/ethangreen-dev/lovely-injector/releases/tag/v0.10.0) 的说明将 Windows 版 winmm.dll 放到 Balatro.exe 同一目录。已有其他版本时先检查兼容性。
2. 将发布 ZIP 中的 BalatroHandAdvisor 文件夹完整解压到 %APPDATA%\Balatro\Mods，确保下一层可见 lovely.toml 和 advisor.lua。无需另装 Steamodded 或 DVSimulate。
3. 启动游戏并进入选牌阶段。移除时退出游戏，把 BalatroHandAdvisor 文件夹移出 Mods。若还有其他 MOD 在使用 Lovely，请保留加载器。

| 快捷键 | 操作 |
| --- | --- |
| F6 | 隐藏或恢复面板，隐藏时停止搜索 |
| F7 | 循环标记当前前三名推荐，再按取消标记。小圆点仅提示牌位 |
| F8 | 切换暗牌保护。默认开启，有背面手牌或小丑牌时暂停估算 |

推荐中的数字是从左至右的牌位。例如 1 2 4 5 7 表示选第 1、2、4、5、7 张。牌型右侧是分数，绿色表示模型下限达到剩余目标。推荐标题后的数字是已检查的组合数，省略号表示还在计算，叹号表示部分候选无法评估。

## 限制

- 在现有顺序下枚举 1 到 5 张牌，先按模拟下限、再按上限排序，相同则优先少出牌。没有重排小丑牌、自动出牌或自动弃牌功能。
- 随机效果显示模型估计范围，不预测实际随机数。金钱仅计本手模拟收益，不含过关利息及结算奖励。钩子 Boss 随机弃牌时暂停。
- 仅面向原版，不保证模组牌、特殊组合及所有 Boss 的结果。界面使用 Windows 微软雅黑，缺字体时显示英文。出现异常先按 F6 隐藏，必要时退出并移除 MOD。

## 构建与测试

使用 Python 3.11+、Git。在仓库根目录运行 python build.py，构建脚本会获取锁定提交的上游源码，也可以运行 python build.py 上游仓库路径。生成的 ZIP 位于 dist。测试需安装 lupa，再运行 python tests/check.py "游戏目录/Balatro.exe"。测试在内存中读取本机游戏的牌型函数，不会启动游戏或写入存档。

[开发计划](docs/PLAN.md) · [发布清单](docs/RELEASE.md) · [第三方说明](NOTICE.md)

GPL-3.0。非官方项目，与游戏开发商和发行商无隶属关系。
