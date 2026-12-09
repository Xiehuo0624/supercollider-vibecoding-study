// Evolving Pad — 锯齿 + 正弦 + 脉冲 + LFO 滤波扫频 + 立体声展宽
(
SynthDef(\pad, {
	var sig, env, lfo, freq;
	freq = \freq.kr(110);
	env = Env.asr(\atk.kr(3), 1, \rel.kr(6), -2).ar(gate: \gate.kr(1), doneAction: 2);

	// LFO: 缓慢音高偏移模拟模拟合成器漂移
	lfo = SinOsc.kr(0.25 + Rand(0, 0.08)) * 0.015;

	// 失谐锯齿波层
	sig = Saw.ar(freq * (1 + lfo) * [1, 1.003, 0.997, 1.005]) * 0.12;

	// 正弦波层增加纯净底色
	sig = sig + (SinOsc.ar(freq * [1, 1.002, 0.998]) * 0.18);

	// 低一个八度的脉冲波增加厚度
	sig = sig + (Pulse.ar(freq * 0.5 * [1, 1.003], 0.35) * 0.06);

	// LFO 调制滤波器截止频率
	sig = LPF.ar(sig, \cutoff.kr(600) + (SinOsc.kr(0.12) * 180));

	sig = sig * env * \amp.kr(0.5);
	sig = Splay.ar(sig, \spread.kr(0.85));
	Out.ar(\out.kr(0), sig);
}).add;
)
