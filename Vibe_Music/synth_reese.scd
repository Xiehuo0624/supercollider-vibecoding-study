// Reese Bass — 失谐锯齿波 + 滤波包络 + 驱动
// 经典 D&B/Techno 低音，有深沉的相位漂移感
(
SynthDef(\reese, {
	var sig, env, filtEnv, sidechain, scAmp;
	env = Env.perc(0.01, \sus.kr(0.3), 1, -2).ar(doneAction: 2);
	filtEnv = Env.perc(0.01, \decay.kr(0.15)).ar;

	// 三重失谐锯齿波 → Reese 相位效果
	sig = Saw.ar(\freq.kr(55) * [1, 1.004, 0.996]);
	sig = Mix.ar(sig) / 3;

	// 共振低通滤波 + 包络
	sig = RLPF.ar(sig, \cutoff.kr(800) * filtEnv + 80, \res.kr(0.6));

	// 驱动：软削波后降低增益
	sig = (sig * 2.5).tanh * 0.65;

	sig = sig * env * \accent.kr(1);

	// ── 侧链避让: 读取kick侧链总线，幅度跟随ducking
	sidechain = In.ar(\sidechain_in.kr(0), 2);
	scAmp = Amplitude.ar(sidechain, 0.001, \sc_release.kr(0.3));
	sig = sig * (1 - (scAmp * \sc_depth.kr(0.8)).clip(0, 0.95));

	sig = Pan2.ar(sig, \pan.kr(0)) * \amp.kr(1);
	Out.ar(\out.kr(0), sig);
}).add;
)
