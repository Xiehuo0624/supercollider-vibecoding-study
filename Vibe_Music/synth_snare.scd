// Snare — Body + Noise + Metal layers, 高频抑制
(
SynthDef(\snare, {
	var body, noise, metal, sig;

	// Body: 音高下滑的三角波低频体
	body = SinOsc.ar(200 * XLine.kr(2.2, 1, 0.025)) * Env.perc(0, 0.06).ar * 0.7;

	// Noise: 带通滤波白噪声，模拟沙线
	noise = WhiteNoise.ar;
	noise = BPF.ar(noise, 3200, 1.3) * Env.perc(0.001, 0.13, 1, -4).ar;
	noise = noise + (HPF.ar(WhiteNoise.ar, 7000) * Env.perc(0, 0.06).ar * 0.35);

	// Metal: 高频正弦簇模拟弹簧金属质感
	metal = Mix.fill(5, { |i|
		SinOsc.ar(2400 + i * 920 + Rand(0, 60)) * 0.1 * Env.perc(0, 0.04).ar
	});

	sig = body + noise + (metal * 0.5);
	sig = BHiShelf.ar(sig, 5500, 1.0, -6);
	sig = sig * Env.perc(0.001, 0.2, 1, -4).ar(doneAction: 2);
	sig = Pan2.ar(sig, \pan.kr(0)) * \amp.kr(1);
	Out.ar(\out.kr(0), sig);
}).add;
)
