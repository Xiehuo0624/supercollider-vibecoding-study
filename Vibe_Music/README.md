# SuperCollider Live Coding 项目规范

## 基本原则

- 只写被要求写的代码，不多写
- 注释尽可能简洁

## 文件结构

- 每个合成器 → 独立文件（声音设计）
- 每个音序 → 独立文件（序列设计）
- seq_conductor.scd → 统一管理和弦进行，所有有音高的声部跟随
- mixer.scd → 统一控制所有声部
- startup.scd → 音频引擎、BPM、节拍、时钟设置
- cleanup.scd → 清理服务器

## Mixer 分区

所有声部必须经过 mixer，按功能分区：

| 分区 | 内容 | 格式 |
|------|------|------|
| 音量 + Panning | 所有声部放在一起 | 打包为 `()` 代码块，一次执行。Panning 为偏移量，音序中用 `Pfunc { ~part_pan } + Pwhite(spread)` 实现，修改 spread 可加摆动 |
| 路由 | 所有声部放在一起 | 打包为 `()` 代码块，一次执行 |
| BPM | ~setBpm 快捷函数 | 选中执行，如 `~setBpm.(160);` |
| 启动 | 所有声部放在一起 | 单独执行，conductor 必须最先启动 |
| 停止 | 所有声部放在一起 | 单独执行 |

## 和声系统

- `seq_conductor.scd` 统一管理和弦进行，每16拍更新 `~chord_idx`
- `~chord_roots` 存储每个和弦的根音频率
- 所有有音高的声部（pad, acidbass, lead）通过 `Pfunc` 实时读取 `~chord_roots[~chord_idx]`
- 音程用半音偏移表示，乘以根音的倍频实现移调
- 无论各声部启动时机如何，和声不会错位

## 踩过的坑

1. **Pbind 中的变量不会动态更新** — 必须用 `Pfunc { ~var }` 包裹，否则 mixer 中改值无效
2. **/s_new too many nodes** — 两个原因：
   - 变量为 nil 时 dur 为 nil，节点无限堆积。必须确保 ~bpm 等变量已定义再执行音序
   - 合成器包络缺少 `doneAction: 2`，节点播放完后不释放，持续堆积。所有 Env 必须加 `.ar(doneAction: 2)`
3. **声部无声音** — 必须按正确顺序执行，合成器和音序必须先注册再启动
4. **声部不同步 / quant 延迟** — 必须使用 TempoClock：
   - 默认 SystemClock 按秒计时，`quant: 4` 等的是4秒倍数而非4拍
   - startup 中创建 `TempoClock(~bpm / 60)`，启动时用 `.play(~clock, quant: 4)`
5. **TempoClock 下 dur 单位是拍不是秒** — 不需要 `60 / ~bpm` 换算，直接用拍数（如 kick dur = 1，十六分 = 0.25）
6. **Pdef play 失败** — 确保 ~clock 已定义（startup.scd 已执行），否则 `.play(~clock, quant: 4)` 会报错
7. **长音合成器无法停止和释放** — 使用 `Env.asr` 等持续包络时必须加 `gate` 参数：
   - 错误：`.ar(doneAction: 2)` — 包络永远停在 sustain，synth 永远不释放
   - 正确：`.ar(gate: \gate.kr(1), doneAction: 2)` — Pbind 会在 dur*legato 后发 gate off，触发 release
8. **Pdef stop 后音符仍在响** — `.stop` 只停止调度新音符，已播放的 synth 会继续到包络结束，需等待衰减完成。若彻底清除用 `.stop; .clear;`
9. **和声错位** — 各声部独立 Pseq 导致和弦不同步。用 conductor 模式统一管理 `~chord_idx`，所有声部实时读取
10. **Panning 架构** — Mixer 中的 panning 值为偏移量，音序格式为 `Pfunc { ~part_pan } + Pwhite(-spread, spread)`。默认 spread = 0 无摆动，修改 Pwhite 范围可添加随机摆动
11. **改 BPM 不生效** — 直接改 `~bpm` 不会更新 TempoClock，必须用 `~setBpm.(bpm)` 函数，它会同时更新 `~bpm` 和 `~clock.tempo`
12. **TempoClock 实例不一致** — 重新执行 startup.scd 会创建新的 `~clock`，但已运行的 Pdef 还在旧时钟上。必须先停止所有声部，再用新 `~clock` 重新启动
13. **Bug 修复流程** — 先检查代码确认问题，再提出修改方案，等用户同意后再修改代码
14. **Pbind 默认参数覆盖 SynthDef 默认值** — Pbind/Event 系统有自己的默认参数（`freq=261.63`, `amp=0.1`, `sustain=0.8` 等），不管 SynthDef 里 `req.kr(35)` 设什么默认值都会被覆盖。必须在 Pbind 中显式写上参数（如 `\freq, 35`）才能生效
15. **var 声明必须在函数开头** — SuperCollider 语法要求所有 `var` 声明集中在函数/代码块的最前面，不能穿插在执行语句之后，否则报 `syntax error, unexpected VAR`
16. **侧链架构 (Kick → Reese)** — 信号流：kick 的 `Out.ar(\sidechain_out, sig * \sidechain_send)` 发送到私有总线，reese 的 `In.ar(\sidechain_in)` 读取并用 `Amplitude.ar` 跟随做 ducking。关键点：
    - 侧链总线在 `mixer.scd` 中用 `Bus.audio(s, 2)` 分配
    - kick 的 `sidechain_send` 默认为 0（不影响单独使用），seq 中设为 1 启用
    - reese 通过 `(1 - (scAmp * \sc_depth).clip(0, 0.95))` 实现避让，`\sc_depth` 控制深度，`\sc_release` 控制恢复时间
    - 所有侧链参数（总线号、深度、恢复时间）通过 mixer 变量统一管理，可在运行时实时调节

## 执行顺序

1. startup.scd（等 s.boot 完成后执行整个代码块）
2. synth_*.scd（注册所有合成器）
3. seq_conductor.scd（定义 conductor 和 ~chord_roots）
4. seq_*.scd（定义所有音序）
5. mixer.scd（先执行音量/Panning/路由代码块，再执行启动，conductor 最先启动）
