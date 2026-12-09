# 海顿弦乐四重奏 — 从校准到演奏

## 你需要什么

- DC-coupled 声卡（至少 8 输出 + 1 输入）
- 4 个 Eurorack 振荡器
- 8 条 CV 线 + 校准用音频线

## 接线

### 演奏接线（常接）

```
声卡 Out 0  ──→  振荡器1 V/Oct in    (Violin I  音高)
声卡 Out 1  ──→  振荡器1 Gate in     (Violin I  门控)
声卡 Out 2  ──→  振荡器2 V/Oct in    (Violin II 音高)
声卡 Out 3  ──→  振荡器2 Gate in     (Violin II 门控)
声卡 Out 4  ──→  振荡器3 V/Oct in    (Viola     音高)
声卡 Out 5  ──→  振荡器3 Gate in     (Viola     门控)
声卡 Out 6  ──→  振荡器4 V/Oct in    (Cello     音高)
声卡 Out 7  ──→  振荡器4 Gate in     (Cello     门控)
```

### 校准接线（校准时临时接，校准完可拆）

```
振荡器1 Audio out  ──→  声卡 In 0
振荡器2 Audio out  ──→  声卡 In 1
振荡器3 Audio out  ──→  声卡 In 2
振荡器4 Audio out  ──→  声卡 In 3
```

如果输入通道不够，4 个振荡器可以共用 1 个输入通道，轮流校准。

---

## 第一部分：校准日

### Step 1 — 执行基础文件

按顺序选中执行：

```
1. startup.scd
2. cv_config.scd
3. cv_synthdefs.scd
4. cv_calibration.scd
5. cv_io.scd
```

### Step 2 — 注册通道

告诉系统哪些输出通道控制哪些振荡器，对应哪个输入通道检测：

```supercollider
~cvReg.(0, 0);   // Out0 → 振荡器1, In0 检测
~cvReg.(2, 1);   // Out2 → 振荡器2, In1 检测
~cvReg.(4, 2);   // Out4 → 振荡器3, In2 检测
~cvReg.(6, 3);   // Out6 → 振荡器4, In3 检测
```

确认：`~cvList.()` 应显示 4 个通道。

### Step 3 — 跟踪校准

逐个校准，每个约 16 秒。校准期间不要碰振荡器：

```supercollider
~calibrateCV.(0);   // 振荡器1
```

等待 post 窗口打印完所有点，显示"校准完成，In 已释放"后，继续下一个：

```supercollider
~calibrateCV.(2);   // 振荡器2
~calibrateCV.(4);   // 振荡器3
~calibrateCV.(6);   // 振荡器4
```

中途出问题可随时 `~calAbort.()` 中断。

### Step 4 — 绝对音高校准

消除 4 个振荡器之间的整体音高差，以 C4 (MIDI 60) 为参考：

```supercollider
~calTune.(0, 60);   // 振荡器1
~calTune.(2, 60);   // 振荡器2
~calTune.(4, 60);   // 振荡器3
~calTune.(6, 60);   // 振荡器4
```

每个约 2 秒完成，输入通道自动释放。

### Step 5 — 检查 & 保存

```supercollider
// 打印校准表格
~calShow.(0);

// 绘制偏差曲线
~calPlot.(0);

// 验证补偿效果（残差应在 ±3 cents 内）
~calVerify.(0);

// 保存所有通道
~calSaveAll.();
```

保存后生成 4 个文件：`cv_cal_ch0.scd` `cv_cal_ch2.scd` `cv_cal_ch4.scd` `cv_cal_ch6.scd`。

**校准到此结束，输入通道的音频线可以拆掉了。**

---

## 第二部分：演奏日

每次开机演奏只需以下步骤。

### Step 1 — 执行所有文件

严格按顺序，每个文件选中整个内容执行：

| 顺序 | 文件 | 做什么 |
|------|------|--------|
| 1 | `startup.scd` | 启动 Server，创建 TempoClock，设置 BPM=108 |
| 2 | `cv_config.scd` | 初始化 ~cv 配置、转换函数、通道管理 |
| 3 | `cv_synthdefs.scd` | 注册 4 个 SynthDef 到 Server |
| 4 | `cv_calibration.scd` | 注册校准流程函数 |
| 5 | `cv_io.scd` | 注册输出函数、查看/保存工具 |
| 6 | `cv_gate_scheduler.scd` | 注册 Gate 自动调度器 |
| 7 | `q_config.scd` | 四重奏声部映射 + legato 初始化 |
| 8 | `q_conductor.scd` | 海顿和声 conductor |
| 9 | `q_quartet.scd` | 四个声部的音序 |
| 10 | `q_mixer.scd` | 启停控制函数 |

### Step 2 — 加载校准数据

```supercollider
~calLoadAll.();
```

自动扫描目录下所有 `cv_cal_ch*.scd` 文件，注册通道 + 构建补偿表。post 窗口应显示 4 个通道已加载。

### Step 3 — 开始演奏

执行 q_mixer.scd 中的启动代码块：

```supercollider
~qStart.();
Pdef(\conductor).play(~clock, quant: 4);
Pdef(\vc).play(~clock, quant: 4);
Pdef(\vla).play(~clock, quant: 4);
Pdef(\vln2).play(~clock, quant: 4);
Pdef(\vln1).play(~clock, quant: 4);
```

`quant: 4` 表示等到下一个小节线才同步启动。

4 个振荡器应该开始出声了。

---

## 演出中控制

### 速度

```supercollider
~setBpm.(108);    // 行板
~setBpm.(120);    // 小快板
~setBpm.(80);     // 慢板
```

不要直接改 `~bpm`，必须用 `~setBpm`，否则时钟不同步。

### 连奏 / 断奏

legato 值 0~1：1 = 完全连奏，0.5 = 明显断奏，0.9 = 默认

```supercollider
~gsLegato.(~q.vln1.gateOut, 0.95);   // Violin I 更连
~gsLegato.(~q.vln2.gateOut, 0.85);   // Violin II 适中
~gsLegato.(~q.vla.gateOut, 0.8);     // Viola 稍断
~gsLegato.(~q.vc.gateOut, 0.7);      // Cello 更断
```

### 停止

```supercollider
Pdef(\vln1).stop;
Pdef(\vln2).stop;
Pdef(\vla).stop;
Pdef(\vc).stop;
Pdef(\conductor).stop;
~gsAllOff.();     // 立即关所有 gate
~qStop.();        // 释放所有 pitch synth
```

### 重新开始

```supercollider
~qStart.();
Pdef(\conductor).play(~clock, quant: 4);
Pdef(\vc).play(~clock, quant: 4);
Pdef(\vla).play(~clock, quant: 4);
Pdef(\vln2).play(~clock, quant: 4);
Pdef(\vln1).play(~clock, quant: 4);
```

---

## 四重奏各声部说明

| 声部 | pitch 通道 | gate 通道 | 八度偏移 | 角色 |
|------|-----------|----------|---------|------|
| Violin I | Out 0 | Out 1 | +12 | 旋律主导，长乐句上升下降 |
| Violin II | Out 2 | Out 3 | 0 | 和声填充，三度音为主 |
| Viola | Out 4 | Out 5 | 0 | 内声部对位，五度/七度 |
| Cello | Out 6 | Out 7 | -12 | 低音线条，根音为主 |

## 和声进行

D 大调，8 个和弦一个循环，每个 8 拍（2 小节），共 64 拍（16 小节）：

| 序号 | 和弦 | 级数 | 性质 |
|------|------|------|------|
| 0 | D | I | 主和弦 |
| 1 | A | V | 属和弦 |
| 2 | Bm | vi | 平行小调 |
| 3 | G | IV | 下属和弦 |
| 4 | A7 | V7 | 属七（回归准备） |
| 5 | D | I | 主和弦回归 |
| 6 | Em | ii | 二级过渡 |
| 7 | A | V | 属和弦半终止 |

---

## 声部通道映射修改

如果你的接线不同，修改 `q_config.scd` 中的通道映射：

```supercollider
~q = (
    vln1: (pitchOut: 0, gateOut: 1),   // 改这里
    vln2: (pitchOut: 2, gateOut: 3),
    vla:  (pitchOut: 4, gateOut: 5),
    vc:   (pitchOut: 6, gateOut: 7),
    // ...
);
```

校准注册的通道号也必须对应（`~cvReg` 中的 outCh 要匹配 pitchOut）。

---

## 紧急操作

| 场景 | 命令 |
|------|------|
| 所有 gate 卡住不关 | `~gsAllOff.()` |
| 某个声部 gate 卡住 | `~gsNoteOff.(~q.vln1.gateOut)` |
| 校准中途需要输入通道 | `~calAbort.()` |
| 彻底重来 | 停止所有 Pdef → `~qStop.()` → 重新执行全部文件 |

---

## 文件清单

| 文件 | 职责 | 必须顺序 |
|------|------|---------|
| `startup.scd` | Server + 时钟 + BPM | 1 |
| `cv_config.scd` | 配置 + 通道管理 + 转换工具 | 2 |
| `cv_synthdefs.scd` | SynthDef 定义 | 3 |
| `cv_calibration.scd` | 校准流程函数 | 4 |
| `cv_io.scd` | CV 输出 + 查看 + 保存/加载 | 5 |
| `cv_gate_scheduler.scd` | Gate 自动 on/off 调度 | 6 |
| `q_config.scd` | 四重奏声部映射 | 7 |
| `q_conductor.scd` | 海顿和声 conductor | 8 |
| `q_quartet.scd` | 四个声部音序 | 9 |
| `q_mixer.scd` | 启停 + BPM + legato 控制 | 10 |
