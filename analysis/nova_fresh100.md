# 白注红牌组复盘 · b5b08c585a8a

共 100 局，通关 47 局，落败 53 局，其余 0 局。核分 4138 手，越界 0 手。验收未通过。

2 个工作线程，已返回 100/100 局，批次墙钟 1750.27 秒，单局中位数 37.18 秒，P95 50.38 秒（含启动、退出和异常局）。

分段计时覆盖 100 局。按进程累计，主循环外 670.84 秒，助手更新 224.70 秒，快速模式追加推演 294.97 秒，循环其余部分 2290.72 秒。并行时不能与批次墙钟直接比较。

帧开始时的游戏状态，覆盖 100 局。等待确认是总耗时的子集，包含引擎和助手处理。

| 状态 | 帧数 | 累计秒 | 等待确认帧数 | 等待确认秒 |
|---|---:|---:|---:|---:|
| HAND_PLAYED | 350535 | 804.45 | 4398 | 44.59 |
| SELECTING_HAND | 32227 | 470.66 | 10499 | 53.83 |
| ROUND_EVAL | 170061 | 373.43 | 5649 | 28.04 |
| SHOP | 101559 | 346.14 | 14802 | 76.15 |
| DRAW_TO_HAND | 95283 | 230.52 | 12978 | 46.48 |
| BLIND_SELECT | 55628 | 190.66 | 28258 | 84.25 |
| PLANET_PACK | 41500 | 127.79 | 1149 | 8.71 |
| TAROT_PACK | 44038 | 113.98 | 832 | 6.13 |
| NEW_ROUND | 35767 | 63.83 | 0 | 0.00 |
| PLAY_TAROT | 16480 | 43.34 | 602 | 4.46 |
| STANDARD_PACK | 5482 | 18.19 | 198 | 1.63 |
| SPECTRAL_PACK | 5773 | 15.38 | 509 | 1.76 |
| BUFFOON_PACK | 3330 | 9.93 | 136 | 1.33 |

帧内垃圾回收函数累计 336.07 秒，事件管理器更新累计 205.48 秒。两者均已计入上表，可能与等待确认重叠。

商店大盲记录与实际出牌相符 660/660 关，其中用掉至少 75% 出牌次数 166 关。

## 离店预测与下一关

终局记录中 1983 关，匹配 1867 关。首关、缺记录、跳关、重掷 Boss 或目标变化等不匹配。预警取商店实际风险判断，战力比值不代表概率。

| 离店判断 | 通过 | 落败 |
|---|---:|---:|
| 未预警 | 1563 | 21 |
| 已预警 | 254 | 29 |

底注 6～8 同底注大盲直接进入 Boss 且匹配离店预测。按大盲出牌次数占比列出落败数 / 遭遇数。

| 离店判断 | 大盲使用 ≥75% | 大盲使用 <75% |
|---|---:|---:|
| 未预警 | 2/25 | 1/88 |
| 已预警 | 14/26 | 5/55 |

预测战力达到目标 110% 仍落败 28 关。

- 435G6UAJ · 底注 5 The Needle · Pair · 预测 124.1% · 实得 90.2% · 已预警
- 79T8G1MZ · 底注 1 The Pillar · Flush · 预测 135.2% · 实得 61.3% · 未预警
- 9DEG5VCX · 底注 4 The Fish · Three of a Kind · 预测 353.6% · 实得 86.2% · 未预警
- A6GFS4A3 · 底注 6 The House · Straight · 预测 325.2% · 实得 94.0% · 未预警
- A9VLA1HQ · 底注 5 The Fish · Flush · 预测 135.5% · 实得 96.7% · 未预警
- C64G5Y8M · 底注 5 The Window · Two Pair · 预测 226.6% · 实得 82.5% · 未预警
- C7RJ3JR6 · 底注 2 The House · Flush · 预测 112.7% · 实得 64.9% · 未预警
- CGQ718WS · 底注 4 The Flint · Flush · 预测 304.1% · 实得 48.4% · 未预警
- DPJCBY8D · 底注 5 The Tooth · Two Pair · 预测 352.1% · 实得 89.1% · 未预警
- DWKYN48S · 底注 2 The Flint · Flush · 预测 137.2% · 实得 45.4% · 未预警
- EV1PRGR5 · 底注 4 The Wheel · Two Pair · 预测 164.5% · 实得 7.3% · 未预警
- FZ1XY7TS · 底注 2 The Water · Straight · 预测 298.5% · 实得 96.8% · 已预警
- GPMN874M · 底注 1 The Manacle · Flush · 预测 174.4% · 实得 74.0% · 未预警
- HKLDS3QK · 底注 4 The Mouth · Flush · 预测 126.1% · 实得 84.1% · 已预警
- LL3EP6Q9 · 底注 6 The Flint · Pair · 预测 143.3% · 实得 40.0% · 未预警
- LYLJ4S6Q · 底注 8 Amber Acorn · Pair · 预测 192.0% · 实得 99.4% · 已预警
- M23PGP63 · 底注 8 Small Blind · Straight · 预测 280.8% · 实得 38.2% · 已预警
- MC24K8F8 · 底注 5 The Fish · Pair · 预测 142.4% · 实得 48.0% · 未预警
- NQNFNC1X · 底注 5 The Wall · Flush · 预测 186.4% · 实得 87.1% · 已预警
- Q5R8HRG4 · 底注 8 Amber Acorn · High Card · 预测 186.0% · 实得 71.5% · 已预警
- Q8W1TSQD · 底注 1 The Manacle · Three of a Kind · 预测 408.1% · 实得 96.3% · 未预警
- R2YTH3SY · 底注 7 Big Blind · Pair · 预测 295.7% · 实得 52.1% · 未预警
- RLXWUTUQ · 底注 7 The Wheel · Two Pair · 预测 173.2% · 实得 49.8% · 未预警
- WP4PYMYD · 底注 3 The Flint · Flush · 预测 112.5% · 实得 69.8% · 未预警
- XN6PUAG6 · 底注 3 Big Blind · Flush · 预测 324.4% · 实得 25.0% · 未预警
- XQ8UGZZK · 底注 2 The Arm · Flush · 预测 116.1% · 实得 30.6% · 未预警
- Z8AH29YB · 底注 1 The Goad · Flush · 预测 138.9% · 实得 86.3% · 未预警
- ZQ51ZTYD · 底注 5 The Water · Flush · 预测 285.2% · 实得 76.1% · 未预警

以下统计只含正常结束的对局。主力牌型取全局计分次数最多的一种，仅用于分组。消费按已确认交易的标价累计，不抵扣卖牌收入。

buy $5967 · roll $8110 · pack $5342 · voucher $1576

| 底注 | 通过 | 落败 | 通过率 |
|---|---:|---:|---:|
| 1 | 96 | 4 | 96.0% |
| 2 | 92 | 4 | 95.8% |
| 3 | 89 | 3 | 96.7% |
| 4 | 84 | 5 | 94.4% |
| 5 | 75 | 9 | 89.3% |
| 6 | 71 | 4 | 94.7% |
| 7 | 59 | 12 | 83.1% |
| 8 | 47 | 12 | 79.7% |

| Boss | 通过 | 落败 | 通过率 |
|---|---:|---:|---:|
| Amber Acorn | 9 | 2 | 81.8% |
| Cerulean Bell | 8 | 0 | 100.0% |
| Crimson Heart | 13 | 1 | 92.9% |
| The Arm | 22 | 2 | 91.7% |
| The Club | 32 | 0 | 100.0% |
| The Eye | 19 | 2 | 90.5% |
| The Fish | 32 | 3 | 91.4% |
| The Flint | 21 | 5 | 80.8% |
| The Goad | 26 | 1 | 96.3% |
| The Head | 27 | 2 | 93.1% |
| The Hook | 21 | 0 | 100.0% |
| The House | 28 | 4 | 87.5% |
| The Manacle | 26 | 2 | 92.9% |
| The Mark | 29 | 1 | 96.7% |
| The Mouth | 22 | 1 | 95.7% |
| The Needle | 25 | 2 | 92.6% |
| The Ox | 7 | 1 | 87.5% |
| The Pillar | 40 | 1 | 97.6% |
| The Plant | 15 | 1 | 93.8% |
| The Psychic | 37 | 2 | 94.9% |
| The Serpent | 15 | 0 | 100.0% |
| The Tooth | 20 | 1 | 95.2% |
| The Wall | 20 | 1 | 95.2% |
| The Water | 24 | 2 | 92.3% |
| The Wheel | 24 | 3 | 88.9% |
| The Window | 34 | 1 | 97.1% |
| Verdant Leaf | 13 | 1 | 92.9% |
| Violet Vessel | 4 | 5 | 44.4% |

| 主力牌型 | 通过 | 落败 | 通过率 |
|---|---:|---:|---:|
| Flush | 1 | 3 | 25.0% |
| Full House | 0 | 1 | 0.0% |
| High Card | 7 | 7 | 50.0% |
| Pair | 34 | 24 | 58.6% |
| Straight | 0 | 4 | 0.0% |
| Two Pair | 5 | 14 | 26.3% |

## 落败关卡

达成率按实际得分除以目标计算。标签描述观察到的情况，不能直接判定失败原因。

| 种子 | 底注 | 关卡 | 达成率 | 标签 | 弃牌使用 | 出牌与得分 | 初始阵容 |
|---|---:|---|---:|---|---|---|---|
| 435G6UAJ | 5 | The Needle | 90.2% | 分数不足 | 4/4 | Pair 9918 | j_mystic_summit,j_square,j_blackboard,j_blue_joker,j_half |
| 4CY9LM31 | 8 | Violet Vessel | 55.0% | 分数不足 | 0/0 | Pair 9460、High Card 9387、High Card 22464、Pair 28224、High Card 21840、Pair 25308、High Card 20790、Pair 27492 | j_half,j_supernova,j_blue_joker,j_burglar,j_card_sharp |
| 6AY7J6JL | 7 | The House | 23.1% | 不足一半 | 0/0 | Pair 1917、Pair 2475、Three of a Kind 819、High Card 352、Pair 2047、Pair 2437、Pair 4200、Pair 1888 | j_clever,j_supernova,j_mystic_summit,j_burglar,j_photograph |
| 79T8G1MZ | 1 | The Pillar | 61.3% | 分数不足 | 4/4 | Full House 200、Two Pair 88、Pair 20、Pair 60 | j_golden,j_baron |
| 8R4ZV1XC | 8 | Violet Vessel | 74.9% | 分数不足 | 5/5 | High Card 33132、Pair 94335、Pair 70455、Pair 26862 | j_green_joker,j_banner,j_supernova,j_blue_joker,j_blackboard |
| 96TRSZLF | 8 | Crimson Heart | 55.9% | 分数不足 | 4/4 | Pair 4880、Pair 22464、Pair 18360、Pair 10176 | j_flash,j_half,j_supernova,j_blue_joker,j_card_sharp,j_devious |
| 9DEG5VCX | 4 | The Fish | 86.2% | 分数不足 | 1/4 | Straight 4851、High Card 675、High Card 2025、Pair 1066 | j_card_sharp,j_baseball,j_ramen,j_square,j_zany |
| 9KRDCQBG | 7 | The Eye | 61.4% | 分数不足 | 4/4 | Pair 13303、Three of a Kind 8990、Four of a Kind 8320、Flush 7830、Two Pair 4536 | j_blue_joker,j_abstract,j_misprint,j_half,j_supernova |
| A6GFS4A3 | 6 | The House | 94.0% | 分数不足 | 4/4 | Three of a Kind 19766、Flush 6629、Pair 3889、Pair 3809、Pair 3488 | j_zany,j_hologram,j_ramen,j_crazy,j_baseball |
| A9VLA1HQ | 5 | The Fish | 96.7% | 差距≤5% | 4/4 | Two Pair 6732、High Card 3847、High Card 3847、Two Pair 6840 | j_crafty,j_popcorn,j_banner,j_constellation,j_walkie_talkie |
| B7BXTYPA | 7 | The Psychic | 90.5% | 分数不足 | 4/4 | Pair 16128、Pair 15488、Pair 16644、Pair 15092 | j_misprint,j_abstract,j_sly,j_green_joker,j_blue_joker |
| C64G5Y8M | 5 | The Window | 82.5% | 分数不足 | 0/0 | High Card 1963、Straight 2520、High Card 1807、Two Pair 6942、High Card 1677、High Card 1651、Straight 1596 | j_scary_face,j_clever,j_burglar,j_mad,j_blue_joker |
| C7RJ3JR6 | 2 | The House | 64.9% | 分数不足 | 4/4 | Flush 872、Two Pair 76、High Card 45、High Card 45 | j_crafty,j_scary_face,j_reserved_parking |
| CGQ718WS | 4 | The Flint | 48.4% | 不足一半 | 5/5 | Two Pair 1668、Pair 753、Pair 699、Four of a Kind 1725 | j_blue_joker,j_stencil,j_ancient,j_banner |
| DPJCBY8D | 5 | The Tooth | 89.1% | 分数不足 | 4/4 | Two Pair 9996、Pair 2340、Straight 1980、Pair 5289 | j_supernova,j_clever,j_jolly,j_smiley,j_mystic_summit,j_card_sharp |
| DWKYN48S | 2 | The Flint | 45.4% | 不足一半 | 4/4 | Pair 243、High Card 123、Pair 165、High Card 195 | j_ride_the_bus,j_crafty,j_todo_list,j_midas_mask,j_odd_todd |
| EV1PRGR5 | 4 | The Wheel | 7.3% | 不足一半 | 5/5 | Three of a Kind 279、Pair 128、Three of a Kind 282、High Card 40 | j_devious,j_smiley,j_space,j_blue_joker,j_mad |
| EZVXAE5N | 5 | The Needle | 58.7% | 分数不足 | 4/4 | Pair 6457 | j_loyalty_card,j_half,j_constellation,j_odd_todd,j_scary_face |
| FXMPE5RC | 7 | The House | 65.9% | 分数不足 | 4/4 | High Card 7094、Pair 15213、Three of a Kind 11422、Full House 12423 | j_flash,j_ramen,j_banner,j_scary_face,j_sly |
| FZ1XY7TS | 2 | The Water | 96.8% | 差距≤5% | 0/0 | Two Pair 104、Flush 1040、Pair 143、High Card 262 | j_ride_the_bus,j_walkie_talkie,j_ancient,j_vagabond,j_baron |
| GKUKQZ7G | 7 | The Mark | 63.8% | 分数不足 | 4/4 | High Card 4303、Pair 13668、High Card 12909、High Card 13770 | j_mystic_summit,j_abstract,j_hologram,j_pareidolia,j_card_sharp,j_baseball |
| GPMN874M | 1 | The Manacle | 74.0% | 分数不足 | 4/4 | Full House 284、Pair 36、Pair 60、Pair 64 | j_scary_face,j_square |
| HCTT44TC | 8 | Big Blind | 66.5% | 分数不足 | 4/4 | Pair 6368、Pair 18531、Pair 12587、Pair 12393 | j_half,j_blackboard,j_ramen,j_card_sharp,j_hologram |
| HKLDS3QK | 4 | The Mouth | 84.1% | 分数不足 | 4/4 | Two Pair 1122、Pair 1216、Pair 844、Pair 844、Flush 4388 | j_ramen,j_hologram,j_castle,j_marble |
| JELENUK1 | 8 | Violet Vessel | 65.1% | 分数不足 | 5/5 | Two Pair 77814、High Card 20250、Two Pair 84564、Straight Flush 12656 | j_abstract,j_trousers,j_banner,j_baseball,j_blackboard |
| KLTD25WP | 7 | The Ox | 88.8% | 分数不足 | 4/4 | Two Pair 16104、Two Pair 15488、Pair 14256、Two Pair 16280 | j_square,j_castle,j_mystic_summit,j_pareidolia,j_abstract |
| LL3EP6Q9 | 6 | The Flint | 40.0% | 不足一半 | 4/4 | Pair 7965、Flush 4056、High Card 1974、High Card 2001 | j_supernova,j_abstract,j_trousers,j_baseball,j_blue_joker |
| LP48FAD3 | 7 | The Wheel | 94.4% | 分数不足 | 4/4 | High Card 15792、Full House 15752、High Card 11476、High Card 13500、High Card 9568 | j_blue_joker,j_runner,j_mystic_summit,j_misprint,j_joker,j_scholar |
| LYLJ4S6Q | 8 | Amber Acorn | 99.4% | 差距≤5% | 4/4 | Pair 9774、Pair 27911、Pair 30405、Pair 31326 | ?,?,?,?,? |
| M23PGP63 | 8 | Small Blind | 38.2% | 不足一半 | 0/0 | Two Pair 3075、Pair 1568、Flush 6341、High Card 1557、Pair 1801、Pair 3002、Pair 1762 | j_devious,j_shortcut,j_scary_face,j_ramen,j_burglar |
| MC24K8F8 | 5 | The Fish | 48.0% | 不足一半 | 4/4 | Pair 4995、High Card 2430、High Card 2430、High Card 702 | j_mystic_summit,j_half,j_scary_face,j_odd_todd,j_walkie_talkie |
| NQNFNC1X | 5 | The Wall | 87.1% | 分数不足 | 4/4 | Full House 11440、Pair 3822、Straight 11554、Pair 9114、High Card 2400 | j_popcorn,j_gros_michel,j_constellation,j_card_sharp,j_mystic_summit |
| Q2BTWTEZ | 8 | Violet Vessel | 49.0% | 不足一半 | 4/4 | Pair 19204、Pair 60750、Pair 37606、Pair 29295 | j_half,j_supernova,j_baseball,j_banner,j_card_sharp |
| Q5R8HRG4 | 8 | Amber Acorn | 71.5% | 分数不足 | 4/4 | High Card 7915、High Card 20887、High Card 20728、High Card 22015 | ?,?,?,?,? |
| Q8W1TSQD | 1 | The Manacle | 96.3% | 差距≤5% | 0/0 | Pair 56、Two Pair 108、High Card 15、Pair 36、High Card 15、Flush 284、Pair 64 | j_zany,j_burglar |
| QZ5Z9WD6 | 4 | Big Blind | 58.2% | 分数不足 | 4/4 | Pair 481、Flush 654、Straight 2743、Full House 488 | j_devious,j_mail,j_golden,j_ramen,j_square |
| R2YTH3SY | 7 | Big Blind | 52.1% | 分数不足 | 5/5 | Pair 15750、High Card 3420、High Card 2040、High Card 6120 | j_walkie_talkie,j_mystic_summit,j_abstract,j_drunkard,j_hologram,j_blackboard |
| RLXWUTUQ | 7 | The Wheel | 49.8% | 不足一半 | 0/0 | Pair 5880、High Card 780、Pair 6660、Pair 6900、Pair 6232、Pair 6776、High Card 795、High Card 810 | j_supernova,j_mystic_summit,j_mad,j_burglar,j_clever,j_abstract |
| SVXMCAVC | 6 | The Eye | 51.4% | 分数不足 | 4/4 | Pair 12210、High Card 2373、Two Pair 576、High Card 0、Three of a Kind 5412 | j_banner,j_greedy_joker,j_half,j_constellation,j_smiley |
| TGYYZ6AG | 8 | Verdant Leaf | 52.9% | 分数不足 | 4/4 | Pair 16872、Pair 14760、High Card 13855、Pair 7380 | j_half,j_abstract,j_hologram,j_banner |
| TNJNF8WU | 7 | The Arm | 48.2% | 不足一半 | 5/5 | Pair 10013、Pair 9044、Pair 7945、Pair 6718 | j_supernova,j_loyalty_card,j_fibonacci,j_constellation,j_hack |
| U5YYMRX3 | 6 | The Psychic | 44.5% | 不足一半 | 4/4 | High Card 1170、Straight 3200、Pair 2814、Two Pair 10608 | j_photograph,j_abstract,j_fibonacci,j_green_joker,j_popcorn |
| UY71ZH46 | 7 | The Head | 96.7% | 差距≤5% | 0/0 | Pair 8721、Pair 9006、Pair 8607、Pair 8550、High Card 5100、Two Pair 8607、Pair 7809、Two Pair 11316 | j_mystic_summit,j_blackboard,j_photograph,j_burglar,j_ice_cream |
| V6GQW58T | 8 | Big Blind | 62.5% | 分数不足 | 4/4 | Two Pair 10989、Pair 2227、Two Pair 31518、Straight 2145 | j_supernova,j_clever,j_blackboard,j_constellation,j_shortcut |
| WP4PYMYD | 3 | The Flint | 69.8% | 分数不足 | 4/4 | Three of a Kind 420、Two Pair 54、Two Pair 405、Three of a Kind 607、Flush 1305 | j_walkie_talkie,j_crafty,j_baron,j_splash |
| WW9NUHPG | 7 | The Plant | 82.4% | 分数不足 | 4/4 | Pair 13620、Pair 15984、Pair 16128、Pair 11928 | j_blue_joker,j_banner,j_square,j_jolly,j_raised_fist |
| XF84XY22 | 3 | The Flint | 64.2% | 分数不足 | 4/4 | Flush 400、Three of a Kind 1375、Pair 288、High Card 504 | j_reserved_parking,j_runner,j_wily,j_greedy_joker,j_ice_cream |
| XN6PUAG6 | 3 | Big Blind | 25.0% | 不足一半、入关持有≥25 | 4/4 | Pair 276、Pair 150、High Card 24、Two Pair 300 | j_crazy,j_dusk,j_banner,j_baseball,j_droll |
| XQ8UGZZK | 2 | The Arm | 30.6% | 不足一半 | 4/4 | Straight 280、High Card 15、High Card 15、High Card 180 | j_to_the_moon,j_scholar |
| Y99HTUT7 | 5 | The Head | 63.0% | 分数不足 | 4/4 | High Card 2400、High Card 4830、High Card 4830、High Card 1800 | j_popcorn,j_smiley,j_banner,j_runner,j_card_sharp |
| YXZMWW8J | 8 | Violet Vessel | 45.4% | 不足一半 | 4/4 | Pair 14731、Two Pair 35259、Pair 14942、Two Pair 34661、Two Pair 36529 | j_supernova,j_abstract,j_square,j_ramen,j_castle |
| Z8AH29YB | 1 | The Goad | 86.3% | 分数不足 | 4/4 | Three of a Kind 162、Straight 296、High Card 16、Pair 44 | j_baron |
| ZQ51ZTYD | 5 | The Water | 76.1% | 分数不足 | 0/0 | High Card 1575、High Card 2835、High Card 3861、Straight 6450、High Card 2025 | j_trousers,j_misprint,j_fibonacci,j_card_sharp,j_blackboard |
