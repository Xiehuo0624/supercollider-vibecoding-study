# SuperCollider VibeCoding 实验集

两个互相独立的 SuperCollider 项目，均为可直接在 SC IDE 中逐个求值（`Cmd+Enter`）的 `.scd` 片段集合，用于 vibe-coding 方式快速试听与迭代。

## 目录

- `Vibe_Music/` — 纯软件编曲实验：`startup.scd` 负责音频引擎、BPM 与时钟；`synth_*.scd` 是各声部合成器；`seq_*.scd` 是对应音序；`seq_conductor.scd` 统一管理和弦进行；`mixer.scd` 统一混音；`cleanup.scd` 收尾。详见 [Vibe_Music/README.md](Vibe_Music/README.md)。
- `Vibe_Eurorack/` — 面向 Eurorack 硬件的 CV 控制实验：`cv_config.scd` / `cv_calibration.scd` 做硬件 I/O 配置与校准，`cv_gate_scheduler.scd` 处理 gate 时序，`cv_synthdefs.scd` 定义 SynthDef。详见 `Vibe_Eurorack/README.md`、`GUIDE.md` 与 `QUARTET_GUIDE.md`。

## 使用

在 SuperCollider IDE 中按目录内 README 的顺序求值：先 `startup.scd`（或 CV 配置），再加载合成器与音序，最后用 `mixer.scd` 起总控；结束用 `cleanup.scd`。

## 许可证

本仓库中作者拥有版权的代码及文档采用 [MIT](LICENSE) 许可。SuperCollider 及其他外部依赖仍适用各自的许可条款。
