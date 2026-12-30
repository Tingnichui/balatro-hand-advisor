# 出牌助手 · Balatro Hand Advisor

Windows Steam 单人原版的实验性助手。默认只显示建议，F10 开启或停止自动操作，F6 切换面板。面板使用中文，商品名称跟随游戏语言，牌位从左到右从 1 开始。自动模式会实际出牌、弃牌、换位、使用消耗牌、买卖、开包、刷新和选择盲注。按其他普通键或点击鼠标会交还控制权。已经提交给游戏的动作可能仍会结算。

## 继续开发

在源码仓库中先读[当前路线与会话交接](https://github.com/Tingnichui/balatro-hand-advisor/blob/main/docs/PLAN.md)，再查[实战与性能记录](https://github.com/Tingnichui/balatro-hand-advisor/blob/main/docs/PLAYTEST.md)和[模块边界](docs/ARCHITECTURE.md)。当前维护独立核心。仓库中的 `local-setup.ps1` 仍指向历史版本 v0.37.0-alpha，安装新核心请按下文操作。

## 构建与安装

1. 在仓库根目录运行 `python build.py`。需要 Python 3.11+ 和 Git。构建脚本从锁定提交读取计分库。产物位于 `dist/core/BalatroHandAdvisor` 和 `dist/BalatroHandAdvisor-core-alpha.zip`。
2. 退出游戏，按 [Lovely](https://github.com/ethangreen-dev/lovely-injector/releases/tag/v0.10.0) 的说明安装适用于 Windows 的加载器。压缩包不含加载器和游戏。
3. 将 ZIP 内的 BalatroHandAdvisor 文件夹解压到 `%APPDATA%\Balatro\Mods`。若已有同名目录，请先移出 Mods 备份。只加载一份助手。从选盲注界面开始，方便记录公开牌组。
4. 卸载时先退出游戏，将该目录移出 Mods。使用其他 MOD 时请保留它们共用的加载器。

## 如何理解建议

- 面板区分本手达标、精确残局和抽样。分数形式的命中次数表示达到目标的样本数除以总数。默认关内抽样 16 次。零次命中仅表示搜索未找到通关路线。
- 特殊效果用独立计分副本比较明牌组合，检查出牌与小丑顺序。显示的区间来自模拟器的高低估计。若有暗牌，按已记录的牌组无放回抽样。琥珀之实使用选盲注时的阵容估计顺序。含特殊效果的暗牌判断默认用 8 个样本评估本手。
- 商店参考常用牌型、已知 Boss、阵容协同、成长、负片槽位、利息和当前支付能力。出售后重新检查商品和支付条件。自动模式会主动花钱，建议先在单独的游戏档案中试用。
- 自动操作记录在游戏保存目录的 `advisor-core.tsv`。一次只提交一个游戏动作。未知关键状态、确认超时或日志错误会停止自动操作。

## 当前边界

基础牌可以向后模拟多手。弃牌搜索会比较追同花、顺子和葫芦的方案。部分明牌局面使用相同的四组补牌样本，推演下一手的牌型、小丑成长、出牌次数和牌型限制。首步后剩两次出牌且手牌不超过九张时，可以继续模拟到最后一手。暗牌和复杂 Boss 的多步推演仍有限。排序每次执行一次交换，随后重新计算。商店权重、流派转型、消耗牌和跳关采用启发式判断，尚未覆盖所有组合。隐藏小丑的进关后成长只能近似估计。特殊牌组、挑战、其他 MOD、恢复中的存档和全部赌注尚未逐项完成实机验收。F10 为实验功能，可能做出不利且不可撤销的操作。

## 验证

在仓库根目录执行前三条独立测试。计分测试和整局模拟需要本机原版和已构建的助手。Python 计分测试还需安装 lupa。最后一条命令只读取已有报告。

```powershell
lua tests/decision.lua
lua tests/observer.lua
lua tests/rollout.lua
python tests/core.py "游戏目录/Balatro.exe"
python analysis/core_runs.py "游戏目录/Balatro.exe" --seeds CWTQ25FW BHA20001 BHA37002 --rounds 24
python analysis/core_runs.py "游戏目录/Balatro.exe" --holdout --report results.json --fast
python analysis/summarize.py results.json
```

### 离线性能对照

构建前保留一份基准版 `advisor.lua`，构建后运行下列命令。测试只读取本地游戏文件，不启动窗口。它对照 10 万组牌型、4 个搜索场景的完整决策和 3 种盲注下的 654 个计分结果，分别报告搜索和计分交替运行 7 次的耗时中位数。局部耗时不能直接换算成百局用时。

```powershell
python tests/core.py "游戏目录/Balatro.exe" "基准版目录/advisor.lua"
```

### 整局复盘与版本对照

下面的命令在固定的 100 局上回归。每次运行使用新的报告文件名和日志目录。两个进程可以并行运行，内存紧张时改用 `--jobs 1`。将 `holdout100.txt` 换成 `holdout_next100.txt` 可复测第二组 100 局，比较时需要选择使用同一组种子的报告。

```powershell
python -B tests/reports.py
python -B analysis/core_runs.py "游戏目录/Balatro.exe" --fast --jobs 2 --holdout holdout100.txt --trace local/trial --report trial.json
python -B analysis/replay.py trial.json local/trial trial.md --before analysis/boss100.json
```

单独复盘时省略 `--before` 和后面的文件名。基准报告保存在源码仓库中。验收未通过时运行器返回非零退出码，已保存的报告仍可复盘。日志按种子记录入关状态、操作请求、成交确认与出牌结算。记录只在隔离运行器内启用，决策不读取这些日志。快速模式不用于测试正常游戏帧率。

隔离运行器使用临时引擎目录和独立的 LOVE 存档标识。Windows 测试进程不创建控制台窗口，在加载引擎前将窗口线程绑定到独立桌面并校验名称。隔离失败时终止该局，不切换用户的输入桌面。此设置只影响测试进程。

输出包括小丑牌和 Boss 计分入口检查、助手更新耗时、已结算关数、操作数、可核对手数和偏差数。达到指定关数或游戏结束时停止。只有胜利标志与回合结算状态同时成立才记为胜利。最终 Boss 落败也可能置位 `won`，必须优先识别游戏结束状态。最后一次现金结算和跳盲不计入胜负判断。详细边界见[实施记录](docs/ARCHITECTURE.md)与[验收用例](docs/DECISIONS.md)。
