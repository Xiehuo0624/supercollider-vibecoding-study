// Unison Saw Lead — 多重失谐锯齿 + 滤波包络 + 颤音
(
SynthDef(\lead, {
	var sig, env, freq, vib, filtEnv;
	freq = \freq.kr(220);
	vib = SinOsc.kr(Rand(5, 7)) * \vibdepth.kr(4);
	freq = freq + vib;

	// 滤波包络：开滤波器后缓慢关闭
	filtEnv = Env.perc(0.01, \sus.kr(1.5) * 0.3, 1, -2).ar;

	// 五重失谐锯齿 → 厚实 SuperSaw 质感
	sig = Saw.ar(freq * [1, 1.004, 0.996, 1.008, 0.992]) * 0.1;
	sig = Mix.ar(sig);

	// 滤波
	sig = RLPF.ar(sig, \cutoff.kr(3000) * filtEnv + 200, \res.kr(0.45));

	// 振幅包络
	env = Env.perc(0.02, \sus.kr(1.5), 1, -1.5).ar(doneAction: 2);
	sig = sig * env * \amp.kr(1);

	sig = Pan2.ar(sig, \pan.kr(0));
	Out.ar(\out.kr(0), sig);
}).add;
)
