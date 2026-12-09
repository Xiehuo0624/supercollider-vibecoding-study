# CV 校准工具使用指南

## 这套工具做什么

你的 DC-coupled 声卡可以通过 SuperCollider 输出精确的控制电压（CV）来驱动 Eurorack 振荡器。但模拟振荡器不是完美的——同样输入 2V，振荡器 A 可能出 262Hz，振荡器 B 可能出 258Hz，高音区偏移更大。这套工具自动测量每个振荡器的偏差，生成补偿表，让所有振荡器在收到同一个 MIDI note 时输出相同频率。

**两步校准原理：**

| 步骤 | 解决什么问题 | 类比 |
|------|-------------|------|
| 跟踪校准 `~calibrateCV` | 振荡器 V/Oct 跟踪非线性：高音偏高/低音偏低 | 调吉他琴颈弧度 |
| 绝对音高 `~calTune` | 振荡器间整体音高偏移：同电压不同频率 | 调吉他空弦定音 |

**信号链：**

```
SC 输出 CV ──→ 声卡 Out ──→ 振荡器 V/Oct in
                                   ↓
振荡器 Audio out ──→ 声卡 In ──→ Pitch.kr 检测频率 ──→ 计算偏差
```

---

## 文件说明

### cv_config.scd — 全局配置与通道管理

最先执行，定义所有其他文件依赖的基础数据结构。

**内容：**

| 内容 | 说明 |
|------|------|
| `~cv` 字典 | 全局配置：电压范围、采样参数、通道注册表 |
| 转换函数 | `~v2note` `~note2v` `~v2freq` `~freq2v` `~v2sc` — 电压/MIDI/频率/SC值之间的转换 |
| `~cvReg` | 注册一个 pitch CV 输出通道 |
| `~cvUnreg` | 注销通道，释放资源 |
| `~cvList` | 查看所有已注册通道的状态 |
| `~calAbort` | 强制中断校准，释放输入通道 |

**可调参数：**

```supercollider
~cv = (
    vPerUnit: 10,     // 声卡满量程电压，±10V 声卡填 10
    minV: 0.5,        // 校准起始电压，太低 Pitch 检测不准
    maxV: 5.0,        // 校准终止电压，覆盖常用音域
    steps: 19,        // 采样点数，越多越精确但越慢
    settle: 0.3,      // 切换电压后等振荡器稳定的时间(秒)
    sampleTime: 0.5,  // 每个点采样的时间窗口(秒)
    v0Note: 12,       // 0V 对应的 MIDI note，12=C0
);
```

### cv_synthdefs.scd — 所有 SynthDef

注册 Server 端运行的合成器定义。必须在 Server 启动后执行。

| SynthDef | 用途 | 使用场景 |
|----------|------|---------|
| `\cal_cv_out` | 输出稳定 DC 电压 | 仅校准时使用，校准完释放 |
| `\cal_pitch_detect` | 音频输入 → Pitch 检测 | 仅校准时使用，校准完释放 |
| `\cv_pitch_cal` | 校准后音高输出，查补偿表 | 演出时使用 |
| `\cv_gate` | Gate 开关输出 | 演出时使用，不限通道 |

### cv_calibration.scd — 校准流程

核心校准逻辑，定义三个函数。校准过程中临时占用输入通道，完成后自动释放。

| 函数 | 参数 | 做什么 | 占用输入通道多久 |
|------|------|--------|-----------------|
| `~calibrateCV(outCh)` | 输出通道号 | 扫描电压范围，逐步输出 0.5V→5V，每点测量实际频率，记录偏差 | 约 (steps × (settle + sampleTime) + 2) 秒，默认约 16 秒 |
| `~calTune(outCh, refNote)` | 输出通道号, 参考 MIDI note | 输出一个参考音高，测量实际频率与理论的偏差，修正绝对音高 | 约 2 秒 |
| `~buildCompBuf(outCh)` | 输出通道号 | 将校准结果插值成 1024 点补偿查找表，写入 Buffer | 瞬间 |

**`~calibrateCV` 详细流程：**

1. 在声卡输出通道输出 DC 电压，在输入通道用 `Pitch.kr` 检测振荡器实际频率
2. 从 `minV` 到 `maxV` 分 `steps` 步逐步扫描
3. 每步：输出电压 → 等 `settle` 秒稳定 → 采样 `sampleTime` 秒 → 取中值
4. 计算每点偏差：理论电压 - 实际电压
5. 完成后自动调用 `~buildCompBuf` 生成补偿表
6. 释放输入/输出通道

**`~calTune` 详细流程：**

1. 输出参考音高的电压（如有补偿表则用补偿后输出）
2. 测量实际频率，计算整体偏移量 `absOffset`
3. 重新构建补偿表（`absOffset` 已加入）
4. 释放输入/输出通道

**`~buildCompBuf` 详细流程：**

1. 取出校准结果中的有效点
2. 对 1024 个均匀分布的目标电压，线性插值计算对应的偏差
3. 修正后电压 = 目标电压 + 插值偏差 + absOffset
4. 转为 SC 值写入 Buffer

### cv_io.scd — 输出与数据管理

日常使用最频繁的文件。定义输出函数、查看/绘图/验证工具、保存/加载。

**输出函数：**

| 函数 | 参数 | 说明 |
|------|------|------|
| `~cvPitch(note, outCh)` | MIDI note, 输出通道号 | 在指定通道输出校准后音高，返回 Synth 可 `.set(\note, ...)` 实时换音 |
| `~cvGateOn(outCh, hiV)` | 输出通道号, 高电平电压 | Gate 开，任何通道都能用 |
| `~cvGateOff(outCh)` | 输出通道号 | Gate 关 |

**查看工具：**

| 函数 | 参数 | 说明 |
|------|------|------|
| `~calShow(outCh)` | 输出通道号 | 在 post 窗口打印校准结果表格 |
| `~calPlot(outCh)` | 输出通道号 | 弹出窗口绘制偏差曲线（电压/Hz/cents 三条线） |
| `~calVerify(outCh)` | 输出通道号 | 用补偿后输出重新测量，打印残差 |

**保存/加载：**

| 函数 | 参数 | 说明 |
|------|------|------|
| `~calSave(outCh, path)` | 通道号, 路径(可选) | 保存单个通道校准数据，默认文件名 `cv_cal_ch0.scd` |
| `~calLoad(outCh, path)` | 通道号, 路径(可选) | 加载单个通道，自动注册+构建补偿表 |
| `~calSaveAll(dir)` | 目录(可选) | 保存所有已校准通道 |
| `~calLoadAll(dir)` | 目录(可选) | 扫描目录下 `cv_cal_ch*.scd` 全部加载 |

### seq_conductor.scd — 和声 Conductor

与 Vibe_Music 相同逻辑的和弦管理系统。

| 变量/函数 | 说明 |
|-----------|------|
| `~chord_idx` | 当前和弦索引，conductor 自动更新 |
| `~chord_roots` | 每个和弦的根音频率数组 |
| `Pdef(\conductor)` | 每 16 拍切换一次和弦 |

CV 音序中用 `Pfunc { ~chord_roots[~chord_idx] }` 读取当前和弦根音，保证所有振荡器不出和弦外音。

---

## 执行顺序

文件间有依赖关系，必须按顺序执行：

```
cv_config.scd          ← 无依赖，最先
    ↓
cv_synthdefs.scd       ← 依赖 ~v2sc (来自 config)
    ↓
cv_calibration.scd     ← 依赖 config + synthdefs
    ↓
cv_io.scd              ← 依赖 config + synthdefs + calibration
    ↓
seq_conductor.scd      ← 可选，需要和声系统时执行
```

**注意：** cv_synthdefs.scd 需要在 Server 启动后执行，否则 SynthDef 注册失败。

---

## 首次校准日：完整步骤

### 前提

- DC-coupled 声卡已连接
- 振荡器已上电
- 物理接线：声卡 Out → 振荡器 V/Oct in，振荡器 Audio out → 声卡 In

### Step 1: 执行所有 scd 文件

按上面顺序逐个执行 cv_config → cv_synthdefs → cv_calibration → cv_io。

### Step 2: 注册通道

告诉系统哪个输出通道连着哪个振荡器、用哪个输入通道检测：

```supercollider
~cvReg.(0, 0);   // Out0 → 振荡器1 的 V/Oct in, 振荡器1 Audio out → In0
~cvReg.(1, 1);   // Out1 → 振荡器2 的 V/Oct in, 振荡器2 Audio out → In1
```

检查：`~cvList.()` 应显示刚注册的通道。

### Step 3: 跟踪校准

对每个振荡器单独校准。校准期间不要触碰振荡器：

```supercollider
~calibrateCV.(0);   // 校准 Out0 连接的振荡器
```

等待约 16 秒，post 窗口会逐步打印每个电压点的偏差。完成后输入通道自动释放。

如果某个振荡器检测失败，检查：
- 接线是否正确
- 振荡器音量是否够大
- 输入通道是否选对

对下一个振荡器重复：
```supercollider
~calibrateCV.(1);   // 校准 Out1 连接的振荡器
```

### Step 4: 绝对音高校准

消除振荡器之间的整体音高差异。以 C4 (MIDI 60) 为参考：

```supercollider
~calTune.(0, 60);   // 调音 Out0 的振荡器
~calTune.(1, 60);   // 调音 Out1 的振荡器
```

post 窗口会显示偏移量（mV 和 cents）。完成后输入通道自动释放。

### Step 5: 检查结果

```supercollider
~calShow.(0);       // 打印 Out0 的校准表格
~calPlot.(0);       // 绘制偏差曲线
```

### Step 6: 验证

用补偿后输出重新测量，确认残差在可接受范围（通常 ±3 cents 以内）：

```supercollider
~calVerify.(0);     // 验证 Out0
~calVerify.(1);     // 验证 Out1
```

### Step 7: 保存

```supercollider
~calSave.(0);       // → cv_cal_ch0.scd
~calSave.(1);       // → cv_cal_ch1.scd
// 或一次全存：
~calSaveAll.();
```

---

## 演出日：快速启动

不需要重新校准，只需加载已有数据：

```supercollider
// 1. 执行 cv_config.scd
// 2. 执行 cv_synthdefs.scd
// 3. 执行 cv_calibration.scd
// 4. 执行 cv_io.scd

// 5. 一键加载所有校准数据
~calLoadAll.();

// 6. 如需和声系统，执行 seq_conductor.scd

// 7. 开始使用
p0 = ~cvPitch.(60, 0);   // Out0 出 C4
p1 = ~cvPitch.(60, 1);   // Out1 出 C4 — 与 Out0 同频
p0.set(\note, 67);        // 切换到 G4
p0.free;
```

---

## 日常使用示例

### 输出音高

```supercollider
// 单音
p = ~cvPitch.(60, 0);     // Out0 输出 C4
p.set(\note, 64);          // 切换到 E4
p.set(\note, 67);          // 切换到 G4
p.free;                    // 停止输出 (0V)

// 多个振荡器同时出同一个音
p0 = ~cvPitch.(60, 0);
p1 = ~cvPitch.(60, 1);
p2 = ~cvPitch.(60, 2);    // 三个振荡器同频

// 和弦
p0 = ~cvPitch.(60, 0);    // C
p1 = ~cvPitch.(64, 1);    // E
p2 = ~cvPitch.(67, 2);    // G
```

### 配合 Conductor

```supercollider
// 执行 seq_conductor.scd 后
// 用 Pdef + callback 驱动 CV 输出
Pdef(\cvBass,
    Pbind(
        \type, \rest,
        \semi, Pseq([0, 0, 3, 0, 7, 3, 0], inf),
        \dur, Pseq([0.5, 0.25, 0.25, 0.5, 0.5, 0.25, 0.25], inf),
        \callback, { |ev|
            var root = ~chord_roots[~chord_idx];
            var note = (root * 2.pow(ev[\semi] / 12)).cpsmidi.round;
            if(p0.notNil) { p0.set(\note, note) };
        }
    )
);
```

### Gate 控制

```supercollider
g = ~cvGateOn.(3, 5);     // Out3 输出 +5V Gate（不限通道，非 pitch 也行）
~cvGateOff.(3);            // Gate 关 (0V)
```

---

## 紧急操作

| 场景 | 命令 | 说明 |
|------|------|------|
| 校准中途需要输入通道做别的事 | `~calAbort.()` | 立即释放输入通道，校准数据作废 |
| 某个通道不再需要校准 | `~cvUnreg.(outCh)` | 注销通道，释放 Buffer |
| 重新校准单个通道 | `~calibrateCV.(outCh)` 再 `~calTune.(outCh)` | 自动覆盖旧数据 |
| 所有通道重新来过 | 重新执行全部 scd 文件 | 从头开始 |

---

## 常见问题

**Q: 多个振荡器可以共用一个输入通道吗？**
A: 可以。逐个校准时轮流接线，或者用同一个 In 通道。校准完一个后输入通道自动释放，再接线校准下一个。

**Q: 校准后换环境/温度变化，需要重新校准吗？**
A: 绝对音高可能漂移，建议重新执行 `~calTune`。跟踪曲线通常稳定，不需要重新 `~calibrateCV`。

**Q: 非 pitch 通道（Gate、LFO）受校准影响吗？**
A: 不受。只有通过 `~cvReg` 注册的通道才参与校准。其他通道自由使用 `~cvGateOn` 等。

**Q: 补偿表的精度如何？**
A: 1024 点线性插值，对于典型的模拟振荡器非线性，残差通常在 ±2-3 cents 以内。
