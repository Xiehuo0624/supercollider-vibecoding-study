// 启动音频引擎
(
s.boot;

// BPM
~bpm = 130;

// 时钟
~clock = TempoClock(~bpm / 60);

// 节拍：4/4拍
~beatsPerBar = 4;
)

// 关闭音频引擎
s.quit;
