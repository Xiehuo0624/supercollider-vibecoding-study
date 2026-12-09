// Hi-hat — FM metallic + noise, 可变衰减
(
SynthDef(\hihat, {
	var sig, env, fm;

	// FM 金属质感
	fm = SinOsc.ar(7500, SinOsc.ar(\freq.kr(10000), 0, 2));
	sig = fm * 0.4;

	// 噪声层增加嘶嘶感
	sig = sig + (BPF.ar(WhiteNoise.ar, 10500, 1.5) * 0.6);

	// 可变衰减包络
	env = Env.perc(0, \decay.kr(0.04), 1, -6).ar(doneAction: 2);
	sig = HPF.ar(sig, 6000) * env;
	sig = Pan2.ar(sig, \pan.kr(0)) * \amp.kr(1);
	Out.ar(\out.kr(0), sig);
}).add;
)
