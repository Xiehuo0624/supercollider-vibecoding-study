# SuperCollider × Eurorack CV 控制项目规范

## 基本原则

- 只写被要求写的代码，不多写
- 注释尽可能简洁

## 硬件前提

- DC-coupled 声卡，校准范围 ±10V
- SC 信号范围 [-1.0, +1.0] 线性映射到声卡输出 [-10V, +10V]
- **1.0 in SC = 10V out，0.1 in SC = 1V out**
- 1V/oct 标准：0V = C0 (MIDI 12)，1V = C1 (MIDI 24)，每半音 = 1/12V

## 文件结构

| 文件 | 用途 |
|------|------|
| cv_config.scd | 全局配置、通道注册/注销、转换工具、资源清理 |
| cv_synthdefs.scd | 所有 CV 相关 SynthDef（校准用 + 输出用） |
| cv_calibration.scd | 校准流程：跟踪校准、绝对音高、构建补偿表 |
| cv_io.scd | CV 输出便利函数、校准查看/绘图/验证、保存/加载 |
| seq_conductor.scd | 和声 conductor，统一管理和弦进行 |
| startup.scd | 音频引擎、BPM、TempoClock 设置 |

## CV 通道映射

根据声卡通道数灵活配置，示例：

| 通道 | 方向 | 用途 |
|------|------|------|
| Out 0 | SC → Eurorack | Pitch CV (1V/oct) |
| Out 1 | SC → Eurorack | Gate |
| Out 2 | SC → Eurorack | Mod CV (LFO/Env) |
| In 0 | Eurorack → SC | CV 输入 |
| In 1 | Eurorack → SC | Gate 输入 |

修改 `~cvOutChannel` 和 `~cvInChannel` 以匹配你的接线。

## 和声系统

- `seq_conductor.scd` 统一管理和弦进行，每16拍更新 `~chord_idx`
- `~chord_roots` 存储每个和弦的根音频率
- 所有有音高的声部通过 `Pfunc` 实时读取 `~chord_roots[~chord_idx]`
- **CV 音高输出同样遵循此系统**：MIDI note → 1V/oct 电压输出
- 无论各声部启动时机如何，和声不会错位

## 关键映射公式

```
// 电压 → SC 值
v / 10 = scVal

// SC 值 → 电压
scVal * 10 = voltage

// MIDI note → 电压 (1V/oct)
(note - 12) / 12 = voltage

// 半音偏移 → 电压偏移
semitones / 12 = voltage

// 音分 → 电压偏移
cents / 1200 = voltage
```

## 踩过的坑

### 继承自 Live Coding 项目

1. **Pbind 中的变量不会动态更新** — 必须用 `Pfunc { ~var }` 包裹，CV 音序中同理，否则改值无效
2. **/s_new too many nodes** — 两个原因：
   - 变量为 nil 时 dur 为 nil，节点无限堆积。必须确保 ~bpm 等变量已定义再执行
   - 合成器包络缺少 `doneAction: 2`，节点播放完后不释放，持续堆积。所有 Env 必须加 `.ar(doneAction: 2)`
3. **声部不同步 / quant 延迟** — 必须使用 TempoClock，默认 SystemClock 按秒计时。CV 音序同样需要 `~clock`
4. **TempoClock 下 dur 单位是拍不是秒** — 直接用拍数，不需要 `60 / ~bpm` 换算
5. **Pdef play 失败** — 确保 ~clock 已定义（startup.scd 已执行）
6. **长音合成器无法停止和释放** — 使用 `Env.asr` 等持续包络时必须加 `gate` 参数：`.ar(gate: \gate.kr(1), doneAction: 2)`
7. **Pdef stop 后音符仍在响** — `.stop` 只停止调度新音符，已播放的 synth 继续到包络结束。彻底清除用 `.stop; .clear;`
8. **和声错位** — 用 conductor 模式统一管理 `~chord_idx`，所有声部（含 CV 输出）实时读取
9. **改 BPM 不生效** — 必须用 `~setBpm.(bpm)` 函数同时更新 `~bpm` 和 `~clock.tempo`
10. **TempoClock 实例不一致** — 重新执行 startup.scd 会创建新 `~clock`，必须先停止所有声部再用新时钟重启
11. **Bug 修复流程** — 先检查代码确认问题，再提出修改方案，等用户同意后再修改

### CV 特有问题

12. **DC 输出必须用 `DC.ar` 或极低频信号** — 普通振荡器不会产生稳定的直流电压，pitch/gate 输出必须用 `DC.ar`
13. **步进音高切换会有卡嗒声** — 用 `Lag.ar(sig, 0.001)` 做极短平滑可消除，但不可过长否则音高滑动
14. **Gate 信号需要间隙** — 持续高电平后 Eurorack 无法检测重新触发，gate off 至少保持 5% 时长
15. **CV 输入需要平滑** — 声卡 ADC 有噪声，用 `Lag.ar(raw, smoothing)` 滤波，但平滑时间过长会丢失调制细节
16. **声卡输出不可超出 ±1.0** — 超出会硬削波，对应 ±10V 以上的电压无法输出。注意 LFO 振幅 + 偏移不可超限
17. **AC-coupled 声卡不可用** — AC 耦合会滤除低频和直流，pitch/gate 信号会衰减失真。必须确认声卡为 DC-coupled

## 执行顺序

### 首次校准日
1. cv_config.scd（初始化 ~cv 配置）
2. cv_synthdefs.scd（注册所有 SynthDef）
3. cv_calibration.scd（注册校准流程函数）
4. cv_io.scd（注册输出/查看/保存函数）
5. `~cvReg.(outCh, inCh)` 注册通道
6. `~calibrateCV.(outCh)` 跟踪校准
7. `~calTune.(outCh)` 绝对音高校准
8. `~calVerify.(outCh)` 验证
9. `~calSave.(outCh)` 或 `~calSaveAll.()` 保存

### 演出日
1. cv_config.scd
2. cv_synthdefs.scd
3. cv_calibration.scd
4. cv_io.scd
5. `~calLoadAll.()` 加载已有校准数据
6. seq_conductor.scd（如需要和声系统）
7. 开始使用 `~cvPitch.()` / `~cvGateOn.()` 等
