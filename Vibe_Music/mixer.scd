// Mixer — 混音器、路由、播放控制

(
// ========== 音量 ==========
~kick_amp = 0.8;
~snare_amp = 0.5;
~hihat_amp = 0.32;
~reese_amp = 0.35;
~pad_amp = 0.4;
~bell_amp = 0.75;
~lead_amp = 0.45;

// ========== Panning ==========
~kick_pan = 0;
~snare_pan = 0;
~hihat_pan = 0.3;
~reese_pan = 0;
~pad_pan = 0;
~bell_pan = -0.3;
~lead_pan = 0.4;

// ========== 侧链 (Kick → Reese) ==========
~sidechain_bus = Bus.audio(s, 2);  // kick侧链发送总线
~sc_depth = 0.85;   // 避让深度 (0=无, 1=最大)
~sc_release = 0.3;  // 避让恢复时间 (秒)

// ========== 路由 ==========
~kick_out = 0;
~snare_out = 0;
~hihat_out = 0;
~reese_out = 0;
~pad_out = 0;
~bell_out = 0;
~lead_out = 0;

// ========== 附加参数 ==========
~pad_cutoff = 600;
~lead_cutoff = 3000;
)

// ========== BPM ==========
~setBpm = { |bpm| ~bpm = bpm; ~clock.tempo = bpm / 60; };
~setBpm.(130);

// ========== 启动 ==========
Pdef(\conductor).play(~clock, quant: 4);  // conductor 保持4拍对齐，确保和弦从小节头开始
Pdef(\kick_seq).play(~clock, quant: 1);
Pdef(\snare_seq).play(~clock, quant: 1);
Pdef(\hihat_seq).play(~clock, quant: 1);
Pdef(\reese_seq).play(~clock, quant: 1);
Pdef(\pad_seq).play(~clock, quant: 1);
Pdef(\bell_seq).play(~clock, quant: 1);
Pdef(\lead_seq).play(~clock, quant: 1);

// ========== 停止 ==========
Pdef(\conductor).stop;
Pdef(\kick_seq).stop;
Pdef(\snare_seq).stop;
Pdef(\hihat_seq).stop;
Pdef(\reese_seq).stop;
Pdef(\pad_seq).stop;
Pdef(\bell_seq).stop;
Pdef(\lead_seq).stop;
