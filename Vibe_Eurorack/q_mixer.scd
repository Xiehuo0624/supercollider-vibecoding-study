// 海顿四重奏 - 启动 / 停止 / 控制
// 依赖: 以上所有文件

// ========== 启动 ==========
(
// 确保 pitch synth 存在
~qStart.();

// 按顺序启动: conductor 最先, 然后从低到高
Pdef(\conductor).play(~clock, quant: 4);
Pdef(\vc).play(~clock, quant: 4);
Pdef(\vla).play(~clock, quant: 4);
Pdef(\vln2).play(~clock, quant: 4);
Pdef(\vln1).play(~clock, quant: 4);
)

// ========== 停止 ==========
(
Pdef(\vln1).stop;
Pdef(\vln2).stop;
Pdef(\vla).stop;
Pdef(\vc).stop;
Pdef(\conductor).stop;
~gsAllOff.();      // 立即关掉所有 gate
~qStop.();         // 释放所有 pitch synth
)

// ========== BPM ==========
~setBpm = { |bpm| ~bpm = bpm; ~clock.tempo = bpm / 60; };
// ~setBpm.(100);  // 海顿适中速度

// ========== Legato 控制 ==========
// 值 0~1, 1=完全连奏, 0.5=断奏感
// ~gsLegato.(~q.vln1.gateOut, 0.95);  // Vln1 更连
// ~gsLegato.(~q.vc.gateOut, 0.7);     // Cello 更断
