// 启动音频引擎 + 时钟
(
s.boot;

// BPM - 海顿四重奏适中速度
~bpm = 108;

// 时钟 - TempoClock 确保量化对齐
~clock = TempoClock(~bpm / 60);

// gate 调度器引用同一时钟
~gs.clock = ~clock;
)

// 改 BPM (不能直接改 ~bpm, 必须用此函数)
// ~setBpm = { |bpm| ~bpm = bpm; ~clock.tempo = bpm / 60 };

// 关闭
// s.quit;
