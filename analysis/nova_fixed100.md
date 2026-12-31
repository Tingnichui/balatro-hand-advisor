# 白注红牌组复盘 · b5b08c585a8a

共 100 局，通关 51 局，落败 49 局，其余 0 局。核分 4169 手，越界 0 手。验收通过。

2 个工作线程，已返回 100/100 局，批次墙钟 1666.18 秒，单局中位数 33.29 秒，P95 49.96 秒（含启动、退出和异常局）。

分段计时覆盖 100 局。按进程累计，主循环外 671.41 秒，助手更新 219.96 秒，快速模式追加推演 294.16 秒，循环其余部分 2128.20 秒。并行时不能与批次墙钟直接比较。

帧开始时的游戏状态，覆盖 100 局。等待确认是总耗时的子集，包含引擎和助手处理。

| 状态 | 帧数 | 累计秒 | 等待确认帧数 | 等待确认秒 |
|---|---:|---:|---:|---:|
| HAND_PLAYED | 355126 | 746.08 | 4457 | 42.33 |
| SELECTING_HAND | 31763 | 459.31 | 10631 | 50.94 |
| ROUND_EVAL | 174478 | 347.18 | 5832 | 27.90 |
| SHOP | 103425 | 326.46 | 15190 | 72.94 |
| DRAW_TO_HAND | 95626 | 208.70 | 12570 | 39.79 |
| BLIND_SELECT | 57366 | 182.65 | 29084 | 79.97 |
| PLANET_PACK | 42201 | 117.16 | 1180 | 8.69 |
| TAROT_PACK | 46396 | 113.56 | 901 | 6.56 |
| NEW_ROUND | 37576 | 60.31 | 0 | 0.00 |
| PLAY_TAROT | 16946 | 40.65 | 622 | 4.56 |
| STANDARD_PACK | 7209 | 21.56 | 262 | 2.15 |
| SPECTRAL_PACK | 3936 | 9.48 | 323 | 1.05 |
| BUFFOON_PACK | 3117 | 7.29 | 128 | 1.03 |

帧内垃圾回收函数累计 336.92 秒，事件管理器更新累计 194.94 秒。两者均已计入上表，可能与等待确认重叠。

与 066b10bf1de2 对比，负转胜 2 局，胜转负 0 局，胜负未变 98 局，无有效配对 0 局。

### 全部配对局的操作与结算对照

有终局记录的配对 100 局，未配对 0 局，操作记录不同 14 局，任一字段不同 14 局。操作包含资金、分数和描述，仅列首处差异，不能据此判定败因。

- 8R5ATXZE · ended → won · status、state、ante、blind、score、target、money、cashouts、actions、checked、ROUND、ACK、POINTS、第 110 步 `110 play 23 0 6328 - High Card play 8 build growth  1266-1266 Big Blind` → `110 play 23 0 6328 - Pair play 5,6 clear now  19800-19800 Big Blind`
- 97JRQ2HE · ended → ended · score、money、actions、checked、ROUND、ACK、POINTS、第 80 步 `80 play 27 0 0 - High Card play 8 build growth  997-997 Small Blind` → `80 play 27 0 0 - Two Pair play 1,2,3,4 clear now  6597-6597 Small Blind`
- 9H5JGZMX · won → won · score、actions、checked、ROUND、ACK、POINTS、第 124 步 `124 play 25 0 16614 - High Card play 8 build growth  8397-8397 Big Blind` → `124 play 25 0 16614 - Pair play 5,6 clear now  16720-16720 Big Blind`
- A45P7J3U · ended → ended · ante、blind、score、target、money、cashouts、actions、checked、ROUND、ACK、POINTS、第 28 步 `28 play 6 0 336 - High Card play 8 build growth  28-189 Small Blind` → `28 play 6 0 336 - Flush play 2,3,5,6,7 clear now  1104-2691 Small Blind`
- D97PE5XB · won → won · score、money、actions、checked、ROUND、ACK、POINTS、第 147 步 `147 play 29 0 18480 - High Card play 7 build growth  6888-6888 Big Blind` → `147 play 29 0 18480 - Pair play 2,3 clear now  18427-18427 Big Blind`
- ET9D37GF · ended → ended · money、actions、checked、ROUND、ACK、POINTS、第 13 步 `13 play 5 0 0 - High Card play 8 build growth  16-16 Big Blind` → `13 play 5 0 0 - Flush play 1,2,3,4,7 clear now  480-480 Big Blind`
- FZHY37UJ · won → won · score、money、actions、checked、ROUND、ACK、POINTS、第 29 步 `29 play 16 0 0 - High Card play 7 build growth  363-363 Big Blind` → `29 play 16 0 0 - Pair play 2,3 clear now  1960-1960 Big Blind`
- LD4H8N7T · won → won · score、money、actions、checked、ROUND、ACK、POINTS、第 20 步 `20 play 10 0 0 - High Card play 7 build growth  192-192 Small Blind` → `20 play 10 0 0 - Straight play 1,2,3,4,5 clear now  3006-3006 Small Blind`
- PT451MV5 · won → won · score、actions、checked、ROUND、ACK、POINTS、第 43 步 `43 play 24 0 0 - High Card play 7 build growth  234-234 Small Blind` → `43 play 24 0 0 - Pair play 1,2 clear now  2162-2162 Small Blind`
- Q97AKBCN · ended → ended · score、money、actions、checked、ROUND、ACK、POINTS、第 108 步 `108 play 26 0 0 - High Card play 8 build growth  3519-3519 Small Blind` → `108 order 26 0 0 - - order 3,5 improve order  5184`
- SFVD552U · ended → won · status、state、ante、blind、score、target、money、cashouts、actions、checked、ROUND、ACK、POINTS、第 56 步 `56 play 8 0 1341 - High Card play 8 build growth  60-60 Small Blind` → `56 play 8 0 1341 - Pair play 5,6 clear now  1259-1259 Small Blind`
- SRY5H88P · ended → ended · score、money、actions、checked、ROUND、ACK、POINTS、第 36 步 `36 play 27 0 0 - High Card play 7 build growth  1886-1886 Small Blind` → `36 play 27 0 0 - Pair play 5,6 clear now  3861-3861 Small Blind`
- URT1LCYC · won → won · score、money、actions、checked、ROUND、ACK、POINTS、第 138 步 `138 play 25 0 12720 - High Card play 8 build growth  420-903 Big Blind` → `138 play 25 0 12720 - Three of a Kind play 3,4,5 clear now  5538-10437 Big Blind`
- ZP7QALZC · ended → ended · score、money、actions、checked、ROUND、ACK、POINTS、第 50 步 `50 play 26 0 945 - High Card play 8 build growth  42-42 Small Blind` → `50 play 26 0 945 - Two Pair play 2,3,4,5 clear now  1500-1500 Small Blind`

商店大盲记录与实际出牌相符 683/683 关，其中用掉至少 75% 出牌次数 173 关。

## 离店预测与下一关

终局记录中 2044 关，匹配 1926 关。首关、缺记录、跳关、重掷 Boss 或目标变化等不匹配。预警取商店实际风险判断，战力比值不代表概率。

| 离店判断 | 通过 | 落败 |
|---|---:|---:|
| 未预警 | 1637 | 28 |
| 已预警 | 240 | 21 |

底注 6～8 同底注大盲直接进入 Boss 且匹配离店预测。按大盲出牌次数占比列出落败数 / 遭遇数。

| 离店判断 | 大盲使用 ≥75% | 大盲使用 <75% |
|---|---:|---:|
| 未预警 | 7/37 | 2/86 |
| 已预警 | 12/22 | 6/61 |

预测战力达到目标 110% 仍落败 32 关。

- 1KF5BHYX · 底注 2 The Fish · Flush · 预测 470.9% · 实得 92.0% · 未预警
- 2YRYAYDY · 底注 2 The Head · Flush · 预测 333.2% · 实得 92.7% · 未预警
- 3SBMXKT4 · 底注 6 The Arm · Pair · 预测 113.0% · 实得 80.5% · 未预警
- 4HBUT6P8 · 底注 3 The Goad · Flush · 预测 355.2% · 实得 82.8% · 未预警
- 4N6JN8Q7 · 底注 5 The Fish · Straight · 预测 498.9% · 实得 99.7% · 未预警
- 96AU27CD · 底注 6 The Mouth · Flush · 预测 240.4% · 实得 93.5% · 未预警
- 97JRQ2HE · 底注 5 The Plant · Pair · 预测 115.8% · 实得 88.4% · 未预警
- 9E66M51N · 底注 3 The Mark · Flush · 预测 218.0% · 实得 70.5% · 已预警
- 9FWUD1DN · 底注 6 The Wheel · Pair · 预测 125.4% · 实得 75.7% · 未预警
- BYJ8QKQR · 底注 5 The Plant · Flush · 预测 140.3% · 实得 71.3% · 未预警
- C218YKBF · 底注 5 The Tooth · Straight · 预测 266.7% · 实得 84.8% · 未预警
- D5DNJTTG · 底注 7 The Fish · Pair · 预测 126.4% · 实得 89.0% · 未预警
- DR1758PE · 底注 5 The Mouth · Two Pair · 预测 206.6% · 实得 57.3% · 未预警
- DU2G2X5L · 底注 5 The Hook · Two Pair · 预测 176.6% · 实得 65.6% · 未预警
- EEAVCBNP · 底注 8 Amber Acorn · Pair · 预测 185.1% · 实得 48.4% · 已预警
- ET9D37GF · 底注 2 Big Blind · Straight · 预测 401.4% · 实得 97.0% · 未预警
- F34HRQRE · 底注 5 The Eye · Pair · 预测 222.7% · 实得 65.0% · 未预警
- FHSQW8KH · 底注 6 The Fish · Pair · 预测 113.1% · 实得 52.8% · 未预警
- LDF98JGT · 底注 7 The Psychic · Pair · 预测 116.7% · 实得 88.2% · 未预警
- M4Z6GTMN · 底注 2 The Mark · Straight · 预测 202.3% · 实得 94.2% · 未预警
- M8D8FHWV · 底注 2 The Water · Straight · 预测 349.3% · 实得 91.9% · 未预警
- Q17LB5V4 · 底注 4 The Plant · Three of a Kind · 预测 178.4% · 实得 70.1% · 未预警
- Q97AKBCN · 底注 7 The Head · Two Pair · 预测 115.8% · 实得 51.9% · 未预警
- QRTQEFL7 · 底注 7 The Wall · Flush · 预测 133.7% · 实得 76.7% · 已预警
- S1EP83UH · 底注 1 The Manacle · Straight · 预测 276.0% · 实得 99.3% · 未预警
- SQR7ZA99 · 底注 6 The Flint · Flush · 预测 114.4% · 实得 65.8% · 未预警
- TKX4AEZ1 · 底注 4 The Fish · Flush · 预测 242.1% · 实得 96.5% · 未预警
- V7SAFS21 · 底注 8 Amber Acorn · Pair · 预测 475.1% · 实得 86.8% · 已预警
- WGYRXYGF · 底注 6 The Serpent · Pair · 预测 115.5% · 实得 95.7% · 未预警
- WKPSWNPP · 底注 4 The Water · Flush · 预测 248.2% · 实得 57.8% · 未预警
- XF9N1UXG · 底注 4 The Goad · Flush · 预测 122.6% · 实得 71.7% · 未预警
- ZP7QALZC · 底注 5 The Goad · Pair · 预测 119.2% · 实得 87.5% · 未预警

以下统计只含正常结束的对局。主力牌型取全局计分次数最多的一种，仅用于分组。消费按已确认交易的标价累计，不抵扣卖牌收入。

buy $6199 · roll $7828 · pack $5530 · voucher $1832

| 底注 | 通过 | 落败 | 通过率 |
|---|---:|---:|---:|
| 1 | 99 | 1 | 99.0% |
| 2 | 94 | 5 | 94.9% |
| 3 | 92 | 2 | 97.9% |
| 4 | 88 | 4 | 95.7% |
| 5 | 79 | 9 | 89.8% |
| 6 | 72 | 7 | 91.1% |
| 7 | 62 | 10 | 86.1% |
| 8 | 51 | 11 | 82.3% |

| Boss | 通过 | 落败 | 通过率 |
|---|---:|---:|---:|
| Amber Acorn | 11 | 2 | 84.6% |
| Cerulean Bell | 12 | 0 | 100.0% |
| Crimson Heart | 9 | 3 | 75.0% |
| The Arm | 24 | 1 | 96.0% |
| The Club | 29 | 0 | 100.0% |
| The Eye | 15 | 1 | 93.8% |
| The Fish | 26 | 5 | 83.9% |
| The Flint | 22 | 1 | 95.7% |
| The Goad | 35 | 3 | 92.1% |
| The Head | 27 | 2 | 93.1% |
| The Hook | 39 | 1 | 97.5% |
| The House | 27 | 0 | 100.0% |
| The Manacle | 28 | 1 | 96.6% |
| The Mark | 30 | 2 | 93.8% |
| The Mouth | 20 | 2 | 90.9% |
| The Needle | 21 | 1 | 95.5% |
| The Ox | 8 | 0 | 100.0% |
| The Pillar | 33 | 0 | 100.0% |
| The Plant | 27 | 3 | 90.0% |
| The Psychic | 35 | 2 | 94.6% |
| The Serpent | 11 | 1 | 91.7% |
| The Tooth | 20 | 3 | 87.0% |
| The Wall | 21 | 3 | 87.5% |
| The Water | 29 | 2 | 93.5% |
| The Wheel | 27 | 1 | 96.4% |
| The Window | 32 | 0 | 100.0% |
| Verdant Leaf | 11 | 0 | 100.0% |
| Violet Vessel | 8 | 6 | 57.1% |

| 主力牌型 | 通过 | 落败 | 通过率 |
|---|---:|---:|---:|
| Flush | 0 | 6 | 0.0% |
| Full House | 0 | 1 | 0.0% |
| High Card | 7 | 2 | 77.8% |
| Pair | 33 | 28 | 54.1% |
| Straight | 1 | 5 | 16.7% |
| Two Pair | 10 | 7 | 58.8% |

## 落败关卡

达成率按实际得分除以目标计算。标签描述观察到的情况，不能直接判定失败原因。

| 种子 | 底注 | 关卡 | 达成率 | 标签 | 弃牌使用 | 出牌与得分 | 初始阵容 |
|---|---:|---|---:|---|---|---|---|
| 19CXGKTX | 8 | Crimson Heart | 64.5% | 分数不足 | 0/0 | Pair 3468、Pair 11821、Pair 9810、Pair 10406、Flush 12526、Pair 10822、Straight 5633 | j_mystic_summit,j_card_sharp,j_ramen,j_burglar,j_smiley |
| 1KF5BHYX | 2 | The Fish | 92.0% | 分数不足 | 1/4 | Full House 960、High Card 16、Pair 451、High Card 45 | j_droll,j_cloud_9,j_walkie_talkie,j_even_steven,j_scary_face |
| 2YRYAYDY | 2 | The Head | 92.7% | 分数不足 | 0/0 | Pair 396、Straight 228、High Card 99、Straight 202、Two Pair 308、Three of a Kind 151、High Card 99 | j_constellation,j_golden,j_smiley,j_hologram,j_burglar |
| 3DF3KL88 | 7 | The Needle | 16.3% | 不足一半 | 5/5 | Pair 5712 | j_half,j_blue_joker,j_zany,j_card_sharp,j_banner |
| 3SBMXKT4 | 6 | The Arm | 80.5% | 分数不足 | 4/4 | Pair 9639、High Card 9490、High Card 9177、Full House 3900 | j_fibonacci,j_gros_michel,j_half,j_abstract,j_banner |
| 4HBUT6P8 | 3 | The Goad | 82.8% | 分数不足 | 4/4 | Full House 1900、High Card 601、Pair 337、High Card 475 | j_crafty,j_misprint,j_walkie_talkie,j_baron,j_hologram |
| 4N6JN8Q7 | 5 | The Fish | 99.7% | 差距≤5% | 0/0 | Pair 3794、Pair 3427、Pair 3672、High Card 892、Pair 2937、Pair 2815、Two Pair 4395 | j_gros_michel,j_mystic_summit,j_burglar,j_constellation,j_devious |
| 96AU27CD | 6 | The Mouth | 93.5% | 分数不足 | 0/0 | High Card 1824、High Card 5328、High Card 5232、High Card 5088、High Card 4998、High Card 5253、High Card 4896、High Card 4800 | j_trousers,j_blue_joker,j_card_sharp,j_burglar,j_ancient |
| 97JRQ2HE | 5 | The Plant | 88.4% | 分数不足 | 4/4 | Straight 4887、Pair 6713、High Card 3260、Flush 4578 | j_supernova,j_green_joker,j_mystic_summit,j_ramen,j_odd_todd |
| 9E66M51N | 3 | The Mark | 70.5% | 分数不足 | 4/4 | Straight 660、Two Pair 880、High Card 300、Straight 980 | j_photograph,j_golden,j_popcorn,j_raised_fist,j_baseball |
| 9FWUD1DN | 6 | The Wheel | 75.7% | 分数不足 | 4/4 | Pair 7306、High Card 5549、High Card 5177、High Card 5208、Pair 7046 | j_fibonacci,j_half,j_runner,j_sly,j_blue_joker |
| A45P7J3U | 7 | The Tooth | 88.5% | 分数不足 | 4/4 | Flush 14238、Pair 12645、Pair 12334、Pair 11825、Pair 10924 | j_abstract,j_supernova,j_mystic_summit,j_ramen,j_blue_joker |
| AP84GMUK | 7 | The Wall | 79.2% | 分数不足 | 5/5 | Two Pair 36864、Pair 29484、Pair 35775、Two Pair 8700 | j_supernova,j_half,j_abstract,j_blackboard,j_banner |
| BYJ8QKQR | 5 | The Plant | 71.3% | 分数不足 | 5/5 | Pair 3268、Three of a Kind 2120、Straight 3876、Two Pair 4446、Pair 1976 | j_square,j_mystic_summit,j_odd_todd,j_ancient,j_droll |
| C218YKBF | 5 | The Tooth | 84.8% | 分数不足 | 5/5 | Two Pair 3456、Two Pair 10854、Pair 690、Straight 3658 | j_flash,j_mystic_summit,j_blackboard,j_shortcut,j_card_sharp |
| D5DNJTTG | 7 | The Fish | 89.0% | 分数不足 | 0/0 | Pair 10920、Pair 12360、High Card 5936、High Card 6215、High Card 5995、Two Pair 14626、High Card 6215 | j_burglar,j_misprint,j_green_joker,j_mystic_summit,j_wily,j_clever |
| DJNQ8D5V | 8 | Violet Vessel | 87.2% | 分数不足 | 4/4 | Pair 64580、Pair 63129、Pair 69235、Pair 64580 | j_abstract,j_half,j_square,j_banner,j_baseball,j_hologram |
| DR1758PE | 5 | The Mouth | 57.3% | 分数不足 | 4/4 | Two Pair 12616、Pair 0、High Card 0、High Card 0 | j_gros_michel,j_ramen,j_blue_joker,j_fibonacci,j_mystic_summit |
| DU2G2X5L | 5 | The Hook | 65.6% | 分数不足 | 4/4 | Pair 4510、Straight 3710、High Card 1560、Pair 2025、Straight 2618 | j_mad,j_blue_joker,j_square,j_ride_the_bus |
| EEAVCBNP | 8 | Amber Acorn | 48.4% | 不足一半 | 4/4 | Four of a Kind 13515、Straight 9750、Straight 13125、Pair 8514、High Card 3465 | ?,?,?,?,? |
| ET9D37GF | 2 | Big Blind | 97.0% | 差距≤5% | 4/4 | Flush 648、Pair 80、Pair 180、Pair 256 | j_supernova,j_riff_raff,j_devious,j_ride_the_bus,j_crazy |
| F34HRQRE | 5 | The Eye | 65.0% | 分数不足 | 0/0 | Two Pair 2406、Pair 1224、Full House 1920、High Card 4804、High Card 0、High Card 0、Flush 3937 | j_blue_joker,j_misprint,j_burglar,j_blackboard,j_constellation |
| FHSQW8KH | 6 | The Fish | 52.8% | 分数不足 | 5/5 | Pair 8456、Pair 8738、High Card 1117、Pair 2818 | j_mime,j_gros_michel,j_half,j_blackboard,j_ramen |
| GH1NAK18 | 8 | Crimson Heart | 62.5% | 分数不足 | 4/4 | Pair 18564、Pair 22684、Pair 12054、Pair 9240 | j_misprint,j_green_joker,j_banner,j_half,j_supernova,j_abstract |
| GUVYWKDB | 8 | Crimson Heart | 42.2% | 不足一半 | 4/4 | Flush 12876、Flush 17127、Three of a Kind 10193、Straight 1965 | j_supernova,j_ramen,j_card_sharp,j_raised_fist,j_half |
| JH1SX55T | 7 | The Wall | 88.4% | 分数不足 | 4/4 | High Card 24225、Pair 26788、Pair 27360、Pair 31464、Pair 13984 | j_scary_face,j_flash,j_blue_joker,j_banner,j_raised_fist |
| LC5VVHJW | 5 | Big Blind | 98.0% | 差距≤5% | 4/4 | Pair 4413、Pair 4204、Three of a Kind 3875、Pair 3670 | j_half,j_baron,j_mime,j_blue_joker,j_jolly |
| LDF98JGT | 7 | The Psychic | 88.2% | 分数不足 | 4/4 | Two Pair 5054、Two Pair 16986、Two Pair 13794、Two Pair 13509、Two Pair 12369 | j_half,j_abstract,j_blue_joker,j_card_sharp,j_square |
| M4Z6GTMN | 2 | The Mark | 94.2% | 分数不足 | 4/4 | High Card 22、Straight 892、Pair 276、Pair 317 | j_ancient,j_baron |
| M8D8FHWV | 2 | The Water | 91.9% | 分数不足 | 0/0 | Pair 360、Two Pair 684、Pair 330、High Card 96 | j_supernova,j_cavendish,j_crazy |
| N2LT7D4X | 6 | The Tooth | 71.8% | 分数不足 | 0/0 | Pair 3614、Pair 5418、Pair 3770、Pair 3562、Two Pair 9240、High Card 1584、High Card 1512 | j_jolly,j_fibonacci,j_mystic_summit,j_sly,j_burglar |
| N6U4LW8D | 8 | Violet Vessel | 57.0% | 分数不足 | 4/4 | Pair 26208、High Card 32190、Pair 50676、High Card 32412、Pair 29520 | j_abstract,j_half,j_constellation,j_banner,j_blackboard |
| Q17LB5V4 | 4 | The Plant | 70.1% | 分数不足 | 4/4 | Flush 893、Straight 928、Flush 3656、Pair 554、Pair 980 | j_zany,j_card_sharp,j_ice_cream,j_odd_todd,j_constellation |
| Q97AKBCN | 7 | The Head | 51.9% | 分数不足 | 5/5 | Two Pair 10842、Pair 6706、Straight 10150、Pair 8601 | j_supernova,j_card_sharp,j_banner,j_obelisk,j_misprint |
| QRTQEFL7 | 7 | The Wall | 76.7% | 分数不足 | 0/0 | Flush 14446、High Card 6712、High Card 16461、High Card 16461、High Card 16461、High Card 20447、High Card 16461 | j_abstract,j_card_sharp,j_ramen,j_constellation,j_burglar |
| S1EP83UH | 1 | The Manacle | 99.3% | 差距≤5% | 4/4 | Flush 296、Two Pair 104、High Card 16、Three of a Kind 180 | j_crazy |
| SQR7ZA99 | 6 | The Flint | 65.8% | 分数不足 | 5/5 | Straight 2200、Flush 7400、High Card 2574、High Card 8424、High Card 5712 | j_flash,j_misprint,j_walkie_talkie,j_card_sharp,j_crafty |
| SRY5H88P | 7 | The Psychic | 66.5% | 分数不足 | 4/4 | Pair 12532、Pair 12474、Pair 11704、Pair 9845 | j_half,j_supernova,j_sly,j_blue_joker,j_green_joker |
| TKX4AEZ1 | 4 | The Fish | 96.5% | 差距≤5% | 4/4 | Full House 3591、Pair 1632、High Card 1344、High Card 1344、Pair 1734 | j_crafty,j_baseball,j_square,j_sixth_sense,j_mystic_summit |
| V7SAFS21 | 8 | Amber Acorn | 86.8% | 分数不足 | 1/4 | Pair 21037、Flush 18105、Pair 21037、Pair 26617 | ?,?,?,?,? |
| VFUPD1TF | 8 | Violet Vessel | 39.0% | 不足一半 | 4/4 | Pair 29920、Pair 29484、Two Pair 30942、Pair 26568 | j_square,j_blue_joker,j_green_joker,j_trousers,j_abstract |
| VJHSBDK9 | 8 | Violet Vessel | 57.9% | 分数不足 | 4/4 | Pair 53277、Pair 54351、Pair 54999、Flush 11160 | j_supernova,j_banner,j_green_joker,j_blackboard,j_blue_joker |
| WCXFX8MG | 8 | Violet Vessel | 51.2% | 分数不足 | 0/0 | Straight 26678、Straight 22847、Pair 8305、Straight 20637、Straight 21705、Flush 10583、Straight 22333、Straight 20516 | j_four_fingers,j_blue_joker,j_abstract,j_ramen,j_burglar,j_lusty_joker |
| WGYRXYGF | 6 | The Serpent | 95.7% | 差距≤5% | 5/5 | Pair 13224、Two Pair 8850、Pair 8160、Pair 8056 | j_green_joker,j_half,j_trousers,j_odd_todd,j_abstract |
| WKBSG111 | 7 | Big Blind | 77.4% | 分数不足 | 4/4 | Pair 12258、Pair 12011、Flush 12812、High Card 3546 | j_abstract,j_sly,j_mystic_summit,j_ramen,j_blue_joker |
| WKPSWNPP | 4 | The Water | 57.8% | 分数不足 | 0/0 | High Card 213、Straight 2406、Two Pair 2704、High Card 458 | j_supernova,j_crafty,j_misprint,j_ramen,j_droll |
| XF9N1UXG | 4 | The Goad | 71.7% | 分数不足 | 0/0 | Pair 1326、Pair 1196、Pair 1044、Pair 848、High Card 362、Pair 891、Straight 1501 | j_ice_cream,j_baron,j_mystic_summit,j_mime,j_burglar |
| XQ5XB9MC | 8 | Violet Vessel | 33.1% | 不足一半 | 5/5 | Pair 25179、Pair 25530、Pair 24521、Pair 24200 | j_green_joker,j_supernova,j_abstract,j_half,j_ice_cream |
| ZP7QALZC | 5 | The Goad | 87.5% | 分数不足 | 4/4 | Pair 5652、Flush 5760、Pair 3990、Pair 3838 | j_supernova,j_mystic_summit,j_odd_todd,j_smiley,j_runner |
