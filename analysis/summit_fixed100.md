# 白注红牌组复盘 · 8c12ddfa5df3

共 100 局，通关 50 局，落败 50 局，其余 0 局。核分 4094 手，越界 0 手。验收通过。

1 个工作线程，已返回 100/100 局，批次墙钟 4318.31 秒，单局中位数 42.16 秒，P95 63.91 秒（含启动、退出和异常局）。

与 e0d18cb4e076 对比，负转胜 1 局，胜转负 1 局，胜负未变 98 局，无有效配对 0 局。

### 全部配对局的操作与结算对照

有终局记录的配对 100 局，未配对 0 局，操作记录不同 14 局，任一字段不同 14 局。操作包含资金、分数和描述，仅列首处差异，不能据此判定败因。

- 3ZCMCS2E · ended → ended · POINTS、第 98 步 `98 discard 13 0 0 - - discard 5,6,7,8 improve hand` → `98 discard 13 0 0 - - discard 7 Mystic Summit`
- 4G8P7VW9 · won → ended · status、state、ante、score、money、actions、checked、ROUND、ACK、POINTS、第 76 步 `76 sell 37 0 0 j_scary_face - sell  j_scary_face -> j_mystic_summit  $7` → `76 sell 37 0 0 j_banner - sell  j_banner -> j_mystic_summit  $7`
- 6QZK46M4 · won → won · score、actions、ROUND、ACK、POINTS、第 169 步 `169 play 11 0 0 - Three of a Kind play 1,2,3,4,5 best visible score  7866-7866 The Psychic` → `169 discard 11 0 0 - - discard 7 Mystic Summit`
- 7GW4J5DW · won → won · score、money、ROUND、POINTS、第 134 步 `134 sell 30 0 0 j_half - sell  j_half -> j_mystic_summit  $5` → `134 pack 30 6 0 p_arcana_jumbo_2 - pack  p_arcana_jumbo_2  $6`
- 87J2NBQ9 · ended → ended · ante、blind、score、target、money、cashouts、actions、checked、ROUND、ACK、POINTS、第 94 步 `94 discard 25 0 0 - - discard 4,5,6,7,8 draw for hand` → `94 discard 25 0 0 - - discard 8 Mystic Summit`
- BJFYP6QC · won → won · score、money、actions、checked、ROUND、ACK、POINTS、第 81 步 `81 sell 16 0 0 j_odd_todd - sell  j_odd_todd -> j_mystic_summit  $5` → `81 leave 16 0 0 - - leave  save interest`
- DC9T2JFQ · ended → ended · ante、blind、score、target、money、cashouts、actions、checked、ROUND、ACK、POINTS、第 108 步 `108 discard 12 0 7512 - - discard 6,7,8 last hand redraw` → `108 discard 12 0 7512 - - discard 8 Mystic Summit`
- G6EDWSBW · won → won · score、actions、checked、ROUND、ACK、POINTS、第 137 步 `137 sell 20 0 0 j_misprint - sell  j_misprint -> j_mystic_summit  $5` → `137 roll 20 6 0 - - roll  keep purchase budget`
- MCBZA73K · ended → won · status、state、ante、blind、score、target、money、cashouts、actions、checked、ROUND、ACK、POINTS、第 164 步 `164 sell 19 0 0 j_blue_joker - sell  j_blue_joker -> j_banner  $5` → `164 roll 19 5 0 - - roll  keep purchase budget`
- R53X6ZNF · won → won · score、money、actions、ROUND、ACK、POINTS、第 82 步 `82 discard 20 0 5041 - - discard 4,5,6,7,8 improve hand` → `82 discard 20 0 5041 - - discard 8 Mystic Summit`
- SF86QE7A · won → won · score、actions、ROUND、ACK、POINTS、第 41 步 `41 play 16 0 0 - Pair play 2,4,6,7,8 two hands  189-189 Small Blind` → `41 discard 16 0 0 - - discard 5 Mystic Summit`
- UYEFWYMB · won → won · score、actions、checked、ROUND、ACK、POINTS、第 167 步 `167 sell 22 0 0 j_odd_todd - sell  j_odd_todd -> j_banner  $5` → `167 leave 22 0 0 - - leave  save interest`
- WBZHR4EN · won → won · actions、ROUND、ACK、POINTS、第 167 步 `167 discard 5 0 0 - - discard 2,3,4,5,6 last hand redraw` → `167 discard 5 0 0 - - discard 7 Mystic Summit`
- XE9T7EL8 · won → won · score、money、actions、checked、ROUND、ACK、POINTS、第 89 步 `89 sell 27 0 0 j_supernova - sell  j_supernova -> j_banner  $5` → `89 sell 27 0 0 j_mystic_summit - sell  j_mystic_summit -> j_banner  $5`

## 离店预测与下一关

终局记录中 2042 关，匹配 1929 关。首关、缺记录、跳关、重掷 Boss 或目标变化等不匹配。预警取商店实际风险判断，战力比值不代表概率。

| 离店判断 | 通过 | 落败 |
|---|---:|---:|
| 未预警 | 1639 | 19 |
| 已预警 | 245 | 26 |

底注 6～8 同底注大盲直接进入 Boss 且匹配离店预测。按大盲出牌次数占比列出落败数 / 遭遇数。

| 离店判断 | 大盲使用 ≥75% | 大盲使用 <75% |
|---|---:|---:|
| 未预警 | 2/22 | 1/88 |
| 已预警 | 12/20 | 7/68 |

预测战力达到目标 110% 仍落败 24 关。

- 3E3DQY63 · 底注 6 The Mark · Two Pair · 预测 223.6% · 实得 65.5% · 未预警
- 3ZCMCS2E · 底注 4 The Mouth · Two Pair · 预测 314.2% · 实得 80.0% · 未预警
- 4T27RSKL · 底注 5 Big Blind · Pair · 预测 113.7% · 实得 95.2% · 未预警
- 94Y3C94K · 底注 7 The Tooth · Pair · 预测 115.2% · 实得 93.9% · 未预警
- 9EYJKLK2 · 底注 8 Amber Acorn · Pair · 预测 323.9% · 实得 71.3% · 已预警
- 9KHL8892 · 底注 8 Crimson Heart · High Card · 预测 135.8% · 实得 79.6% · 已预警
- 9W6VJHL7 · 底注 5 The Window · Two Pair · 预测 121.1% · 实得 67.6% · 未预警
- 9Y43DUAM · 底注 6 The Fish · Two Pair · 预测 164.5% · 实得 34.5% · 未预警
- BVLNHPUG · 底注 3 The Mouth · Three of a Kind · 预测 202.2% · 实得 74.0% · 未预警
- CWM7GR4Z · 底注 5 The Flint · Pair · 预测 111.5% · 实得 82.3% · 未预警
- D58RT6ES · 底注 4 Big Blind · Flush · 预测 212.2% · 实得 78.3% · 未预警
- DC9T2JFQ · 底注 5 The House · Flush · 预测 326.3% · 实得 73.4% · 未预警
- E6M5A2LF · 底注 4 Big Blind · Pair · 预测 121.0% · 实得 96.1% · 未预警
- ETQXTHQX · 底注 8 Verdant Leaf · High Card · 预测 143.9% · 实得 77.1% · 已预警
- EVR9GBEQ · 底注 7 Big Blind · Pair · 预测 192.7% · 实得 81.4% · 未预警
- F7T726VW · 底注 8 Violet Vessel · Straight · 预测 120.2% · 实得 51.1% · 已预警
- G2Q4H6ZD · 底注 6 Small Blind · Two Pair · 预测 216.1% · 实得 95.7% · 未预警
- GBTCNVE3 · 底注 7 Big Blind · Pair · 预测 116.6% · 实得 60.3% · 未预警
- GDXBLZ4B · 底注 4 Small Blind · Pair · 预测 120.2% · 实得 69.5% · 未预警
- KCVA9633 · 底注 2 The Pillar · Flush · 预测 125.2% · 实得 69.2% · 未预警
- LU5FECRB · 底注 5 The Water · Flush · 预测 133.5% · 实得 96.1% · 未预警
- SEQAAP2Q · 底注 8 Crimson Heart · Pair · 预测 202.5% · 实得 68.7% · 已预警
- VYYAEAY7 · 底注 5 The Wheel · Flush · 预测 119.8% · 实得 74.3% · 未预警
- ZZM4SU9F · 底注 4 The Arm · Two Pair · 预测 228.5% · 实得 70.8% · 未预警

以下统计只含正常结束的对局。主力牌型取全局计分次数最多的一种，仅用于分组。消费按已确认交易的标价累计，不抵扣卖牌收入。

buy $6208 · roll $7746 · pack $5717 · voucher $1622

| 底注 | 通过 | 落败 | 通过率 |
|---|---:|---:|---:|
| 1 | 99 | 1 | 99.0% |
| 2 | 96 | 3 | 97.0% |
| 3 | 94 | 2 | 97.9% |
| 4 | 89 | 5 | 94.7% |
| 5 | 81 | 8 | 91.0% |
| 6 | 72 | 9 | 88.9% |
| 7 | 57 | 15 | 79.2% |
| 8 | 50 | 7 | 87.7% |

| Boss | 通过 | 落败 | 通过率 |
|---|---:|---:|---:|
| Amber Acorn | 14 | 1 | 93.3% |
| Cerulean Bell | 11 | 0 | 100.0% |
| Crimson Heart | 8 | 3 | 72.7% |
| The Arm | 20 | 1 | 95.2% |
| The Club | 27 | 0 | 100.0% |
| The Eye | 15 | 2 | 88.2% |
| The Fish | 28 | 3 | 90.3% |
| The Flint | 29 | 1 | 96.7% |
| The Goad | 46 | 1 | 97.9% |
| The Head | 39 | 0 | 100.0% |
| The Hook | 35 | 0 | 100.0% |
| The House | 27 | 2 | 93.1% |
| The Manacle | 32 | 0 | 100.0% |
| The Mark | 25 | 1 | 96.2% |
| The Mouth | 27 | 2 | 93.1% |
| The Needle | 16 | 4 | 80.0% |
| The Ox | 9 | 0 | 100.0% |
| The Pillar | 25 | 2 | 92.6% |
| The Plant | 15 | 1 | 93.8% |
| The Psychic | 31 | 1 | 96.9% |
| The Serpent | 14 | 0 | 100.0% |
| The Tooth | 23 | 1 | 95.8% |
| The Wall | 21 | 4 | 84.0% |
| The Water | 26 | 1 | 96.3% |
| The Wheel | 19 | 1 | 95.0% |
| The Window | 39 | 2 | 95.1% |
| Verdant Leaf | 11 | 1 | 91.7% |
| Violet Vessel | 6 | 2 | 75.0% |

| 主力牌型 | 通过 | 落败 | 通过率 |
|---|---:|---:|---:|
| Flush | 0 | 3 | 0.0% |
| Full House | 0 | 1 | 0.0% |
| High Card | 7 | 6 | 53.8% |
| Pair | 35 | 29 | 54.7% |
| Straight | 1 | 1 | 50.0% |
| Two Pair | 7 | 10 | 41.2% |

## 落败关卡

达成率按实际得分除以目标计算。标签描述观察到的情况，不能直接判定失败原因。

| 种子 | 底注 | 关卡 | 达成率 | 标签 | 弃牌使用 | 出牌与得分 | 初始阵容 |
|---|---:|---|---:|---|---|---|---|
| 29QSYW3L | 5 | The Needle | 32.7% | 不足一半 | 4/4 | Pair 3600 | j_supernova,j_half,j_photograph,j_banner,j_odd_todd |
| 2RYMVR3E | 7 | The Plant | 99.0% | 差距≤5% | 0/0 | High Card 9798、High Card 9940、High Card 9636、High Card 9750、High Card 9856、High Card 10033、High Card 10287 | j_supernova,j_blue_joker,j_half,j_burglar,j_green_joker |
| 3E3DQY63 | 6 | The Mark | 65.5% | 分数不足 | 0/0 | Pair 1023、Pair 10440、High Card 2437、Pair 2280、High Card 2880、High Card 2250、Straight 4900 | j_mystic_summit,j_card_sharp,j_burglar,j_hologram,j_misprint |
| 3ZCMCS2E | 4 | The Mouth | 80.0% | 分数不足 | 4/4 | Flush House 8000、Pair 0、High Card 0、High Card 0 | j_mad,j_mystic_summit,j_clever,j_card_sharp,j_green_joker |
| 4G8P7VW9 | 8 | Violet Vessel | 96.6% | 差距≤5% | 4/4 | Flush 7200、High Card 13260、High Card 37926、High Card 38250 | j_green_joker,j_mystic_summit,j_card_sharp,j_blackboard |
| 4NDX52WX | 6 | The Pillar | 86.2% | 分数不足 | 4/4 | Pair 11200、Pair 11730、High Card 6270、Pair 5292 | j_green_joker,j_banner,j_photograph,j_scary_face,j_jolly |
| 4T27RSKL | 5 | Big Blind | 95.2% | 差距≤5% | 4/4 | Pair 3542、Pair 4557、Pair 3358、Pair 4247 | j_ice_cream,j_square,j_half,j_juggler,j_even_steven |
| 555283CD | 7 | The Wall | 66.4% | 分数不足 | 0/0 | Pair 16068、Pair 15800、Pair 15120、Pair 20250、High Card 5875、High Card 5520、Pair 14268 | j_supernova,j_half,j_burglar,j_abstract,j_ice_cream |
| 6KXUAF8R | 6 | Big Blind | 93.0% | 分数不足 | 4/4 | Pair 5467、Pair 5025、Pair 6300、Straight 11100 | j_supernova,j_misprint,j_green_joker,j_flash,j_devious |
| 7E99PZ3Q | 6 | The Needle | 40.9% | 不足一半 | 5/5 | Pair 8177 | j_joker,j_half,j_constellation,j_sly,j_scary_face,j_photograph |
| 87J2NBQ9 | 7 | The Needle | 84.8% | 分数不足 | 4/4 | Two Pair 29680 | j_clever,j_mystic_summit,j_square,j_green_joker,j_misprint |
| 8ALJDCDY | 7 | The Goad | 66.0% | 分数不足 | 4/4 | Pair 12168、High Card 11032、High Card 6318、High Card 6800、Pair 9856 | j_mystic_summit,j_square,j_gluttenous_joker,j_half,j_misprint |
| 94DEBPTL | 6 | The Eye | 68.0% | 分数不足 | 4/4 | High Card 12402、Pair 9553、Three of a Kind 4536、High Card 0、Two Pair 720 | j_supernova,j_blue_joker,j_half,j_ice_cream,j_card_sharp |
| 94Y3C94K | 7 | The Tooth | 93.9% | 分数不足 | 4/4 | Pair 16896、Pair 17542、Straight 7667、Pair 14014、Pair 9612 | j_blue_joker,j_half,j_green_joker,j_ice_cream,j_supernova |
| 9EYJKLK2 | 8 | Amber Acorn | 71.3% | 分数不足 | 4/4 | Flush 10598、Three of a Kind 9946、Pair 10274、Pair 19389、Pair 21075 | ?,?,?,?,? |
| 9KHL8892 | 8 | Crimson Heart | 79.6% | 分数不足 | 0/0 | High Card 7884、High Card 6561、High Card 20412、High Card 5635、High Card 10570、High Card 6682、High Card 21870 | j_supernova,j_erosion,j_baseball,j_fibonacci,j_burglar |
| 9W6VJHL7 | 5 | The Window | 67.6% | 分数不足 | 4/4 | Two Pair 5390、Pair 1190、High Card 448、Pair 1400、Two Pair 6440 | j_clever,j_supernova,j_ride_the_bus,j_abstract,j_green_joker |
| 9Y43DUAM | 6 | The Fish | 34.5% | 不足一半 | 0/0 | Pair 4400、High Card 2250、High Card 800、High Card 800、Pair 4070、High Card 750、High Card 750 | j_flash,j_clever,j_ancient,j_abstract,j_burglar |
| BVLNHPUG | 3 | The Mouth | 74.0% | 分数不足 | 5/5 | Flush 1780、High Card 0、High Card 0、Flush 1180 | j_banner,j_trading,j_wily,j_zany |
| BYRT8CF3 | 6 | The Eye | 69.9% | 分数不足 | 4/4 | High Card 6746、Pair 12958、Two Pair 3780、Full House 4488 | j_abstract,j_half,j_supernova,j_blue_joker,j_scary_face |
| CWM7GR4Z | 5 | The Flint | 82.3% | 分数不足 | 4/4 | High Card 5800、High Card 4116、High Card 3298、Two Pair 4900 | j_runner,j_misprint,j_abstract,j_banner,j_odd_todd |
| D58RT6ES | 4 | Big Blind | 78.3% | 分数不足、入关持有≥25 | 4/4 | Pair 237、Pair 1436、Full House 1206、Full House 2997 | j_green_joker,j_ramen,j_crafty,j_card_sharp,j_square |
| DC9T2JFQ | 5 | The House | 73.4% | 分数不足 | 4/4 | High Card 515、High Card 541、Pair 10061、Full House 5036 | j_green_joker,j_crafty,j_ramen,j_blackboard,j_mystic_summit |
| E6M5A2LF | 4 | Big Blind | 96.1% | 差距≤5% | 4/4 | Pair 2632、Pair 2506、Pair 656、High Card 1416 | j_smiley,j_blue_joker,j_ice_cream,j_dusk |
| ETQXTHQX | 8 | Verdant Leaf | 77.1% | 分数不足 | 5/5 | Three of a Kind 12393、High Card 6834、High Card 19890、High Card 19278、High Card 18666 | j_half,j_blue_joker,j_constellation,j_ramen,j_card_sharp |
| EULPE3JB | 3 | Big Blind | 70.0% | 分数不足 | 4/4 | Straight 1320、High Card 96、Pair 384、Pair 300 | j_ride_the_bus,j_devious,j_jolly,j_mime |
| EVR9GBEQ | 7 | Big Blind | 81.4% | 分数不足 | 4/4 | Pair 11772、Pair 12312、Pair 12600、Pair 6048 | j_half,j_banner,j_blackboard,j_baseball,j_shortcut |
| F7T726VW | 8 | Violet Vessel | 51.1% | 分数不足 | 4/4 | Two Pair 44352、Pair 39336、High Card 33210、Flush 36513 | j_four_fingers,j_square,j_green_joker,j_blackboard,j_ramen |
| FLWTERRP | 5 | Big Blind | 97.9% | 差距≤5% | 4/4 | Pair 4306、Three of a Kind 4247、Pair 4351、Pair 3256 | j_hallucination,j_half,j_ice_cream,j_misprint,j_constellation |
| FVXH3Y8T | 7 | The Wall | 65.6% | 分数不足 | 4/4 | Two Pair 17313、Two Pair 12905、Flush 20503、Full House 19136、Pair 22021 | j_supernova,j_castle,j_baseball,j_fibonacci,j_hologram |
| G2Q4H6ZD | 6 | Small Blind | 95.7% | 差距≤5% | 4/4 | Flush 6750、Two Pair 6560、High Card 1568、High Card 4257 | j_gluttenous_joker,j_mystic_summit,j_supernova,j_card_sharp,j_ice_cream |
| GBTCNVE3 | 7 | Big Blind | 60.3% | 分数不足 | 4/4 | Pair 4788、Pair 6120、Straight 4495、Pair 16275 | j_green_joker,j_misprint,j_blackboard,j_ice_cream,j_runner |
| GDXBLZ4B | 4 | Small Blind | 69.5% | 分数不足 | 4/4 | Straight 856、High Card 181、High Card 180、Pair 1629、Pair 630 | j_hallucination,j_golden,j_reserved_parking,j_banner,j_runner |
| HWNLBBE3 | 8 | Crimson Heart | 59.4% | 分数不足 | 5/5 | Pair 10752、Pair 11970、Pair 12870、Pair 23760 | j_abstract,j_half,j_hologram,j_blackboard,j_reserved_parking |
| JDWGXX89 | 7 | The House | 61.9% | 分数不足 | 4/4 | Pair 6623、High Card 9204、Pair 13275、Two Pair 14235 | j_supernova,j_fibonacci,j_blue_joker,j_ramen,j_banner |
| JTDKSN5K | 7 | The Fish | 67.8% | 分数不足 | 4/4 | Pair 17520、High Card 11000、High Card 10500、Full House 8425 | j_fortune_teller,j_abstract,j_blue_joker,j_ramen,j_banner |
| K6CGSUPL | 7 | The Needle | 81.0% | 分数不足 | 5/5 | Pair 28349 | j_half,j_green_joker,j_supernova,j_ramen,j_turtle_bean,j_sly |
| K7U5CKTE | 7 | The Window | 87.8% | 分数不足 | 4/4 | Pair 13167、Pair 12931、High Card 12580、High Card 12282、Pair 10494 | j_green_joker,j_blue_joker,j_half,j_todo_list,j_wrathful_joker |
| KCVA9633 | 2 | The Pillar | 69.2% | 分数不足 | 4/4 | Flush 300、Flush 498、Pair 210、Pair 99 | j_runner,j_photograph |
| LU5FECRB | 5 | The Water | 96.1% | 差距≤5% | 0/0 | Straight 7569、Pair 4170、Full House 4650、Two Pair 4743 | j_ride_the_bus,j_ice_cream,j_chaos,j_abstract,j_scary_face |
| P8TF755V | 1 | Small Blind | 90.3% | 分数不足 | 4/4 | Two Pair 108、Two Pair 120、High Card 15、Pair 28 |  |
| QJU27DDN | 2 | Big Blind | 62.5% | 分数不足 | 4/4 | High Card 60、Two Pair 480、Pair 150、Pair 60 | j_mime,j_devious,j_pareidolia,j_lusty_joker |
| RTJFHJH7 | 6 | The Fish | 90.9% | 分数不足 | 4/4 | Two Pair 15264、Two Pair 5328、Two Pair 11600、Pair 4176 | j_raised_fist,j_gluttenous_joker,j_fibonacci,j_shortcut,j_blue_joker |
| SEQAAP2Q | 8 | Crimson Heart | 68.7% | 分数不足 | 4/4 | Full House 15632、Pair 27954、Straight 17620、High Card 7471 | j_mystic_summit,j_mail,j_hologram,j_square,j_baseball,j_ramen |
| U4DK9QJY | 2 | The Wall | 73.6% | 分数不足 | 4/4 | Flush 292、Straight 1330、Full House 372、Pair 360 | j_devious,j_mail,j_baron |
| U6KCBQ7M | 7 | The Wall | 53.7% | 分数不足 | 4/4 | Pair 17278、Pair 16430、Pair 15264、Pair 14734、High Card 11454 | j_marble,j_splash,j_abstract,j_half,j_blue_joker |
| VYYAEAY7 | 5 | The Wheel | 74.3% | 分数不足 | 4/4 | Two Pair 8932、Full House 4247、Two Pair 2144、Pair 1014 | j_crafty,j_supernova,j_misprint,j_fibonacci,j_blue_joker |
| WS25EDU5 | 7 | Big Blind | 86.9% | 分数不足 | 5/5 | High Card 10224、High Card 14893、High Card 12428、Three of a Kind 8083 | j_superposition,j_half,j_banner,j_blue_joker,j_misprint |
| YVDYU3HR | 7 | The Psychic | 72.8% | 分数不足 | 4/4 | Pair 6851、Pair 23767、Pair 10578、Two Pair 9798 | j_banner,j_baron,j_mime,j_fibonacci,j_abstract |
| ZZM4SU9F | 4 | The Arm | 70.8% | 分数不足 | 4/4 | High Card 2007、High Card 1075、High Card 1055、Four of a Kind 2944 | j_mad,j_banner,j_clever,j_even_steven,j_blue_joker |
