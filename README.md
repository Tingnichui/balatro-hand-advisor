# 出牌助手 · Balatro Hand Advisor

Windows Steam 单人原版的实验性助手。默认只显示建议，F10 开启或停止自动操作，F6 切换面板。面板使用英文，牌位从左到右从 1 开始。自动模式会实际出牌、弃牌、换位、使用消耗牌、买卖、开包、刷新和选择盲注。按其他普通键或点击鼠标会交还控制权。已经提交给游戏的动作可能仍会结算。

## 构建与安装

1. 在仓库根目录运行 `python build.py`。需要 Python 3.11+ 和 Git。构建脚本从锁定提交读取计分库。产物位于 `dist/core/BalatroHandAdvisor` 和 `dist/BalatroHandAdvisor-core-alpha.zip`。
2. 退出游戏，按 [Lovely](https://github.com/ethangreen-dev/lovely-injector/releases/tag/v0.10.0) 的说明安装适用于 Windows 的加载器。压缩包不含加载器和游戏。
3. 将 ZIP 内的 BalatroHandAdvisor 文件夹解压到 `%APPDATA%\Balatro\Mods`。若已有同名目录，请先移出 Mods 备份。只加载一份助手。从选盲注界面开始，方便记录公开牌组。
4. 卸载时先退出游戏，将该目录移出 Mods。使用其他 MOD 时请保留它们共用的加载器。

## 如何理解建议

- `direct` 表示当前明牌可以过关。`endgame` 是受支持的精确小残局。`sampled` 的分数表示样本达标次数与样本数。默认关内抽样 16 次。零次命中仅表示搜索未找到通关路线。
- 特殊效果用独立计分副本比较明牌组合，检查出牌与小丑顺序。显示的区间来自模拟器的高低估计。若有暗牌，按已记录的牌组无放回抽样。琥珀之实使用选盲注时的阵容估计顺序。含特殊效果的暗牌判断默认用 8 个样本评估本手。
- 商店参考常用牌型、已知 Boss、阵容协同、成长、负片槽位、利息和当前支付能力。出售后重新检查商品和支付条件。自动模式会主动花钱，建议先在单独的游戏档案中试用。
- 自动操作记录在游戏保存目录的 `advisor-core.tsv`。一次只提交一个游戏动作。未知关键状态、确认超时或日志错误会停止自动操作。

## 当前边界

基础牌可以向后模拟多手。复杂效果主要按当手试算和后续重新规划处理。排序比较单次交换。商店权重、流派转型、消耗牌和跳关采用启发式判断，尚未覆盖所有组合。隐藏小丑的进关后成长只能近似估计。特殊牌组、挑战、其他 MOD、恢复中的存档和全部赌注尚未逐项完成实机验收。F10 为实验功能，可能做出不利且不可撤销的操作。

## 验证

在仓库根目录执行前三条独立测试。后两条需要本机原版和已构建的助手。Python 计分测试还需安装 lupa。

```powershell
lua tests/decision.lua
lua tests/observer.lua
lua tests/rollout.lua
python tests/core.py "游戏目录/Balatro.exe"
python analysis/core_runs.py "游戏目录/Balatro.exe" --seeds CWTQ25FW BHA20001 BHA37002 --rounds 24
```

隔离运行器使用临时引擎目录和独立的 LOVE 存档标识。输出包括小丑牌和 Boss 计分入口检查、助手更新耗时、已结算关数、操作数、可核对手数和偏差数。达到指定关数或游戏结束时停止。以游戏返回的 `won` 为整局胜利依据。最终 Boss 可能在现金结算前就判胜，跳盲也会减少结算次数。详细边界见[实施记录](docs/ARCHITECTURE.md)与[验收用例](docs/DECISIONS.md)。
