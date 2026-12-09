// FM Bell — 久远沙哑的铃音，FM + 噪声 + 失真 + 低通
(
SynthDef(\bell, {
	var sig, env, freq, mod, noise, echo;
	freq = \freq.kr(2000);

	// FM 调制对：carrier + modulator，降低调制指数减少明亮感
	mod = SinOsc.ar(freq * 2.7) * freq * 0.4;
	sig = SinOsc.ar(freq + mod) * 0.25;

	// 泛音层：衰减高频泛音比例，更闷
	sig = sig + (SinOsc.ar(freq * 3.1) * 0.08);
	sig = sig + (SinOsc.ar(freq * 4.2) * 0.03);

	// ── 沙哑感：噪声混入，模拟金属锈蚀/风化质感
	noise = WhiteNoise.ar * 0.04 * Env.perc(0.001, 0.3, 1, -8).ar;
	sig = sig + noise;

	// ── 轻微失真：给声音增加粗砺感
	sig = (sig * 2.0).tanh * 0.5;

	// ── 久远感：低通滤波削掉明亮高频
	sig = LPF.ar(sig, \cutoff.kr(1800));
	sig = LPF.ar(sig, 1200, 0.6);  // 双重LPF更陡衰减

	// ── 久远感：延迟回声，模拟远处空间反射
	env = Env.perc(0.001, \decay.kr(1.5), 1, -6).ar(doneAction: 2);
	sig = sig * env;
	echo = DelayL.ar(sig, 0.15, 0.12) * 0.3;
	echo = echo + (DelayL.ar(sig, 0.35, 0.28) * 0.15);
	sig = sig + echo;

	sig = Pan2.ar(sig, \pan.kr(0)) * \amp.kr(1);
	Out.ar(\out.kr(0), sig);
}).add;
)
