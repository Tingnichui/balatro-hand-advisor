# 出牌助手 · Balatro Hand Advisor

Windows Steam 单人原版的实验性助手。默认只显示建议，F10 开启或停止自动操作，F6 显示或隐藏全部提示。自动模式会实际出牌、弃牌、换位、使用消耗牌、买卖、开包、刷新和选择盲注。按其他普通键或点击鼠标会交还控制权。已经提交给游戏的动作可能仍会结算。

## 继续开发

在源码仓库中先读[当前路线与会话交接](https://github.com/Tingnichui/balatro-hand-advisor/blob/main/docs/PLAN.md)，再查[实战与性能记录](https://github.com/Tingnichui/balatro-hand-advisor/blob/main/docs/PLAYTEST.md)和[模块边界](docs/ARCHITECTURE.md)。当前维护独立核心。仓库中的 `local-setup.ps1` 仍指向历史版本 v0.37.0-alpha，安装新核心请按下文操作。

源码仓库的本地交接文件为 `docs/PLAN.md` 和 `docs/PLAYTEST.md`，未随 ZIP 打包。当前开发核心 `066b10bf1de2` 在白注红牌组独立百局 49 胜，未达 50 胜验收线。超新星候选 `b5b08c585a8a` 固定组 51 胜，独立组 47 胜。后续配对发现 3 局胜转负，已撤回候选。两组今后只用于回归。

## 构建与安装

1. 在仓库根目录运行 `python build.py`。需要 Python 3.11+ 和 Git。构建脚本从锁定提交读取计分库。产物位于 `dist/core/BalatroHandAdvisor` 和 `dist/BalatroHandAdvisor-core-alpha.zip`。
2. 退出游戏，按 [Lovely](https://github.com/ethangreen-dev/lovely-injector/releases/tag/v0.10.0) 的说明安装适用于 Windows 的加载器。压缩包不含加载器和游戏。
3. 将 ZIP 内的 BalatroHandAdvisor 文件夹解压到 `%APPDATA%\Balatro\Mods`。若已有同名目录，请先移出 Mods 备份。只加载一份助手。从选盲注界面开始，方便记录公开牌组。
4. 卸载时先退出游戏，将该目录移出 Mods。使用其他 MOD 时请保留它们共用的加载器。

## 如何理解建议

- 手动时顶部状态条显示推荐操作，出牌时附上已知牌型和预计分数，弃牌时显示张数。牌面和按钮同步标记。绿色箭头提示出牌，红色箭头提示弃牌，点对后变为对勾。橙色叉号表示需要取消选择。蓝色“互换”标记需要交换位置的两张牌。
- 商店和卡包中直接标记要买、开、选或卖的对象。紫色箭头指向消耗牌的目标。刷新、离店、选择盲注、跳过和结算时看按钮描边。
- 自动运行时隐藏操作标记，顶部保留 F10 停止提示。遇到需要接管的情况会显示“请手动操作”。
- 特殊效果用独立计分副本比较明牌组合，检查出牌与小丑顺序。若有暗牌，按已记录的牌组无放回抽样。琥珀之实使用选盲注时的阵容估计顺序。含特殊效果的暗牌判断默认用 8 个样本评估本手。
- 商店参考常用牌型、已知 Boss、阵容协同、成长、负片槽位、利息和当前支付能力。出售后重新检查商品和支付条件。自动模式会主动花钱，建议先在单独的游戏档案中试用。
- 自动操作记录在游戏保存目录的 `advisor-core.tsv`。一次只提交一个游戏动作。未知关键状态、确认超时或日志错误会停止自动操作。

## 当前边界

基础牌可以向后模拟多手。弃牌搜索会比较追同花、顺子和葫芦的方案。部分明牌局面使用相同的四组补牌样本，推演下一手的牌型、小丑成长、出牌次数和牌型限制。首步后剩两次出牌且手牌不超过九张时，可以继续模拟到最后一手。暗牌和复杂 Boss 的多步推演仍有限。排序每次执行一次交换，随后重新计算。商店权重、流派转型、消耗牌和跳关采用启发式判断，尚未覆盖所有组合。隐藏小丑的进关后成长只能近似估计。特殊牌组、挑战、其他 MOD、恢复中的存档和全部赌注尚未逐项完成实机验收。F10 为实验功能，可能做出不利且不可撤销的操作。

## 验证

### 离线测试

在仓库根目录执行。前三项使用 Lua，报告测试使用 Python。最后一项需要构建产物、Python 的 `lupa` 和本机原版文件，只读文件，不启动游戏。

```powershell
lua tests/decision.lua
lua tests/observer.lua
lua tests/rollout.lua
python -B tests/reports.py
python -B tests/core.py "游戏目录/Balatro.exe"
```

源码仓库中可直接核对以下五批报告，无需本机游戏或原始日志。输出的 `FAIL` 表示该批未满足验收条件，具体看胜场、有效局数和核分越界数。

```powershell
python -B analysis/summarize.py analysis/optimized100.json analysis/summit_fixed100.json analysis/summit_control100.json analysis/summit_fresh100.json analysis/heart_fresh100.json
```

构建前保留一份基准版 `advisor.lua`，构建后运行下列命令。测试只读取本地游戏文件，不启动窗口。它对照 10 万组牌型、4 个搜索场景的完整决策和 3 种盲注下的 654 个计分结果，分别报告搜索和计分交替运行 7 次的耗时中位数。局部耗时不能直接换算成百局用时。

```powershell
python tests/core.py "游戏目录/Balatro.exe" "基准版目录/advisor.lua"
```

另有不计时的对照，覆盖 8 个带拉面的续手决策、固定补牌样本下的牌堆换序、固定 8 组假设下的暗牌身份变化和 12 个商店决策。只比较这些场景返回的完整决策。单独测试日志时用模拟对象检查背面牌属性未被访问。

不传对照版本也会执行 `tests/continuation.lua`。它在独立内存副本中比较当前续手筛选、按强化牌位补查的实验方案与固定顺序穷举。下列可选实验只读取游戏文件，生成合成手牌，不启动引擎。实验方案未接入正式核心。

```powershell
python -B tests/core.py "游戏目录/Balatro.exe" --audit samples
python -B tests/core.py "游戏目录/Balatro.exe" --audit refresh
python -B tests/core.py "游戏目录/Balatro.exe" --audit validation
python -B tests/core.py "游戏目录/Balatro.exe" --audit resources
```

`samples` 对比 4 与 16 组补牌，`refresh` 在 4 组补牌下额外比较同分换牌首手，`validation` 用另外两批合成局面复核。输出包括续手漏选次数、比较首手时的平均规划耗时、独立补牌下的胜负互换及通过率差。这里一次通过只指两手内达标。实验范围见[离线研究](docs/PLAYTEST.md)。

用于隔离回归的单项候选可由 `python -B analysis/refresh.py local/perf/optimized.lua local/perf/refresh.lua` 生成。输入需自行保留 030f175 的构建文件（SHA-256 前缀 e0d18cb4e076），输出需使用已存在目录中的新文件。它保留原候选并额外比较同分换牌，不包含扩展续手。不会改变正式构建或安装目录。

`resources` 以同分换牌版为对照，额外比较保留强化牌和留手收益的方案。记录双方都通过时的黄金牌收入差和蓝封留手数差，未模拟生成星球牌。要生成该实验版，运行 `python -B analysis/refresh.py local/perf/optimized.lua local/perf/refresh-protected.lua --protect`。

### 隔离实战与复盘

**以下命令会运行游戏引擎。** 仅在 Windows 上使用独立桌面和独立存档。默认一个工作进程。先用短局验证流程和日志，再按需执行整批。`--rounds 2` 只检查两次结算，不能用来验收胜率。

```powershell
$game = '游戏目录/Balatro.exe'
$run = 'local/trial-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
python -B analysis/core_runs.py $game --fast --jobs 1 --seeds XE9T7EL8 --rounds 2 --trace $run --report "$run.json" --evidence
```

固定百局回归示例在源码仓库根目录执行。先构建要测试的版本。每次使用新路径，保持与对照组相同的种子、速度和记录选项。

```powershell
$game = '游戏目录/Balatro.exe'
$run = 'local/regression-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
python -B analysis/core_runs.py $game --fast --jobs 1 --holdout holdout_draw100.txt --trace $run --report "$run.json" --evidence
python -B analysis/replay.py "$run.json" $run "$run.md" --before analysis/summit_fixed100.json
```

单独复盘时省略 `--before` 和后面的文件名。基准报告保存在源码仓库中。验收未通过时运行器返回非零退出码，已保存的报告仍可复盘。日志按种子记录入关状态、操作请求、成交确认与出牌结算。记录只在隔离运行器内启用，决策不读取这些日志。快速模式不用于测试正常游戏帧率。

隔离运行器使用临时引擎目录和独立的 LOVE 存档标识。Windows 测试进程不创建控制台窗口，在加载引擎前将窗口线程绑定到独立桌面并校验名称。隔离失败时终止该局，不切换用户的输入桌面。此设置只影响测试进程。

新报告保存批次与单局墙钟时间、并发数和日志选项。含分段计时的报告另列主循环外、助手更新、快速模式额外推演和循环其余用时。旧报告无法补算这些分段。传入 `--trace` 时可额外指定 `--evidence`，按操作编号记录选牌时可见的牌面、剩余次数与已有备选描述，以及商店公开报价。背面牌写作问号。默认关闭，性能对照应保持两边选项一致。

开启 `--evidence` 后，离店时还会记录商店已算出的主力牌型、战力、目标和风险判断。`replay.py` 自动汇总已确认离店、选关并与底注及目标匹配的下一关，列出预测达到目标 110% 仍失败的记录。跳关、重掷 Boss 和预测目标与入关目标不一致会使配对失效。历史日志缺失的预测不会回填。

底注 8 遇到绯红之心时，`--evidence` 还会记录公开小丑状态、交易筛选和每步失效位置。可运行 `python -B analysis/heart.py local/heart-review1/LXQLDQUC.tsv` 筛查该局可负担的替换，传入 `--all` 展开全部可负担项。请将路径换成实际的日志。正差值表示模型预测增加，须与真实成交和过关结果分开看。`replay.py` 对含 `phases` 的报告按游戏状态汇总帧数、耗时和其中等待确认的部分。

需要对照底注 6 以后的商店时，给隔离命令加上 `--late-shops --evidence` 和 `--trace`。用同一构建的普通公开日志核对，运行 `python -B analysis/late_shops.py local/violet-clock14 local/heart-new100 local/shops.csv` 可导出逐步对照表。前两个路径分别是补采和基线目录，按实际路径替换。绯红之心仍使用专用记录。

用 `--shop-from 4` 替换 `--late-shops` 可从底注 4 起采集。用 `python -B analysis/growth.py local/growth-base.json local/growth-base local/growth.csv` 从同批公开日志导出额外出牌、直接过关备选、留手和后续复用记录。路径按实际批次替换。

快速模式在垃圾回收期间使用真实计时。`--frame-gc` 可复现此前的帧内固定时钟，供测试器性能对照。14 局双进程对照从 466.81 秒降至 279.96 秒，操作、结算和帧数一致。详见源码仓库的 `analysis/vessel_fish.md`。该计时调整只影响隔离测试，不改变正常游戏速度。

给 `replay.py` 同时传入 `--before` 和 `--before-traces` 可检查两批全部有终局记录的配对，包括胜负相同的局。对照要求各自的日志目录有匹配的 `build.txt`。另可离线汇总同一构建、相同速度模式的不同种子组，需保留本机逐局日志。

```powershell
python -B analysis/losses.py --pair analysis/draw_fixed100.json local/draw_fixed100 --pair analysis/draw_fresh100.json local/draw_fresh100 local/losses.md
```

整局运行器的检查包括小丑牌和 Boss 计分入口检查、助手更新耗时、已结算关数、操作数、可核对手数和偏差数。达到指定关数或游戏结束时停止。只有胜利标志与回合结算状态同时成立才记为胜利。最终 Boss 落败也可能置位 `won`，必须优先识别游戏结束状态。最后一次现金结算和跳盲不计入胜负判断。详细边界见[实施记录](docs/ARCHITECTURE.md)与[验收用例](docs/DECISIONS.md)。
