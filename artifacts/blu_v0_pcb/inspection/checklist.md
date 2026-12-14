# BLU v0 PCB —— Gerber 在线查看器目检 + 检查清单（v0.1）

## 1 在线查看器

用 **tracespace view**（<https://tracespace.io/view/>，纯客户端解析，文件不上传服务器）
通过 Playwright + 系统 Chrome 无头加载 `gerber/` 全部 9 个文件（7 Gerber + 2 Excellon）：

- 解析结果：`top copper / soldermask / silkscreen / solderpaste`、`bottom copper / soldermask`、
  `mechanical drill / drill / outline` 全部识别；无解析报错（控制台只有站点统计资源被网络拦截）。
- 截图（本目录）：

| 文件 | 内容 |
| --- | --- |
| `tracespace_overview_top.png` | 顶层叠层：铜 + 阻焊 + 丝印 + 钢网（整板） |
| `tracespace_overview_bottom.png` | 底层叠层：底层铜 + 底层阻焊（整板） |
| `tracespace_top_copper.png` | 仅顶层铜 + 板框（看布线/焊盘/过孔） |
| `tracespace_bottom_copper.png` | 仅底层铜 + 板框（看 GND 铺铜 / PGND 散热岛 / 隔离） |

复现（可选，需本机 Chrome）：

```bash
NODE_PATH=~/.npm-global/lib/node_modules node <(cat <<'EOF'
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({ channel: 'chrome', headless: true });
  const p = await b.newPage({ viewport: { width: 1600, height: 1000 } });
  await p.goto('https://tracespace.io/view/');
  await p.waitForTimeout(2000);
  const cb = await p.$('input[type=checkbox]'); if (cb && await cb.isChecked()) await cb.uncheck();
  const d = await p.$('button:has-text("done")'); if (d) await d.click();
  await (await p.$('input[type=file]')).setInputFiles('gerber/blu_v0-F_Cu.gbr'); // 按需换文件
  await p.waitForTimeout(6000);
  await p.screenshot({ path: 'inspection/tracespace_top_copper.png' });
  await b.close();
})();
EOF
)
```

## 2 自动检查（`python3 src/verify_gerber.py`）

| 项 | 结果 |
| --- | --- |
| 文件可解析 | **PASS**：9 个（Gerber 7 + Excellon 2）全被 gerbonara 重新读入 |
| 板框 bbox | `(-0.025,-0.025)..(120.025,90.025)`（120×90 + 板框线宽 0.1/2 容差） |
| 各层不越界 | PASS（所有层 bbox 在 0..120 × 0..90 内，最大到 118.6,88.6 为铺铜内缩 1.5 mm） |
| 顶层铜图元 | 1661（焊盘 + 走线 + 过孔盘） |
| 底层铜图元 | 2413（焊盘 + 走线 + 过孔盘 + **1050 个铺铜矩形 Flash**） |
| 阻焊开窗 | top 281 / bottom 35 = 对应层需开窗焊盘数 |
| PTH 钻孔 | 265 = 230 过孔（含 24 散热过孔）+ 35 插件焊盘孔 |
| NPTH 钻孔 | 4 = 4 个 φ3.2 M3 安装孔 |
| 走线线宽档 | 0.25 / 0.40 / 0.50 / 0.60 mm（无 < 0.25 mm 线） |
| 连通性复核（`route.json`） | 61/61 网络单连通，失败 0 |

## 3 人工目检清单（看 `inspection/*.png`）

### 3.1 板框与机械
- [x] 圆角矩形 120×90、R2.5 轮廓完整闭合，无断线（`tracespace_top_copper.png` 灰边）
- [x] 4 个 M3 φ3.2 NPTH 安装孔在四角（位于圆角内且远离走线）
- [x] 板边 0.3 mm 内无铜（顶层铜 bbox 起点 7.6/5.2，底层铺铜内缩 1.5 mm）

### 3.2 顶层铜（`tracespace_top_copper.png`）
- [x] U5 QFP48（0.5 mm 节距，84,18）四边 48 脚焊盘清晰、扇出短 stub 与过孔在焊盘外侧单圈排列，无相邻桥连
- [x] 5 个 D2PAK 大焊盘（Q1–Q5）与 1/3 脚（G/S）之间留间隙，未压接
- [x] 右缘接口排针（J2/J7 hdr4、J4/J6 hdr2、J3/J5 hdr2、J8 hdr6 竖排、J10）焊盘阵列无重叠
- [x] 0603/0805 等贴片焊盘成对分布，两焊盘间可见间隙（v0 修过的内沿相接问题已消失）
- [x] 过孔盘 0.35 mm 可辨，未覆盖焊盘中心；丝印 1 脚圆点在 IC 本体外角

### 3.3 底层铜与铺铜（`tracespace_bottom_copper.png`）
- [x] 整板底层 GND 铺铜连续，可见沿所有异网走线/焊盘/过孔的隔离缝（无短路桥连）
- [x] H 桥区（底层中偏左矩形区）**PGND 散热岛**轮廓清晰，四周有隔离缝与 GND 铺铜分开；岛内有 24 个散热过孔
- [x] 铺铜距板边内缩 1.5 mm（不露铜到板边）
- [x] 孤立浮铜已剔除（`dropped_mm2 = 508.8`），不存在无归属铜块
- [x] 底层走线与顶层走线交叉处均有两层互不接触的可见间隙（无同层压线）

### 3.4 阻焊 / 钢网 / 丝印（`tracespace_overview_top.png` / `_bottom.png`）
- [x] 顶层阻焊开窗只落在焊盘上；过孔盖油（未开窗）
- [x] 顶层钢网与 SMD 焊盘一一对应（246 个，插件焊盘无钢网）
- [x] 丝印只含本体框（≥1.15 mm 小本体外的器件）与 IC 1 脚圆点，不含位号字符（对照 `assembly/cpl.csv`）
- [x] 底层阻焊只有 35 个插件孔开窗（底层无 SMD 焊盘）

### 3.5 钻孔
- [x] PTH 刀径 0.2 / 1.0 / 1.3 / 1.4 mm；NPTH 3.2 mm —— 与 `fab_notes.md §2` 一致
- [x] 所有过孔落在走线连接处（无悬空孔）；散热过孔在 PGND 岛内

## 4 下单前人工确认项（自动化查不到）

- [ ] 器件**参考选型**（IR2104S ×2、INA181A3、TLV1701、STM32F103C8T6、AMS1117-3.3）与最终料号/供货确认；
      引脚映射已按各数据手册核对（见 `README.md §4.1`），换料必须同步改 `src/pcbspec.py` 的 `netmap`
- [ ] 按 `fab_notes.md §2` 填工艺说明：最小线宽 0.25 mm、最小间距 0.15 mm、过孔 φ0.35/φ0.20、
      PTH 孔径、NPTH φ3.2；表面处理建议 ENIG
- [ ] 确认板厂 0.15 mm 间距 / φ0.20 过孔能力（部分低价厂按 0.15/0.2 起，需选 ≥0.2 过孔档或升级工艺）
- [ ] 是否需要 v0.1 的底层铺铜做阻抗/散热评估（当前铺铜为补充，不承担连通性）
- [ ] `R39`/`R40` 0 Ω 是否装上（分割地实测时按计划拆）
- [ ] 本板只是 bench 单元，不含阵列同步/高压隔离/载人冗余
