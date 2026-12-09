// Hi-hat 音序 — 16分音符切分 + 开放帽点缀
(
Pdef(\hihat_seq,
	Pbind(
		\instrument, \hihat,
		\out, Pfunc { ~hihat_out },
		\amp, Pfunc { ~hihat_amp } * Pseq([
			1, 0.35, 0.7, 0.3,
			0.85, 0.3, 0.65, 0.4,
			1, 0.35, 0.7, 0.5,
			0.9, 0.3, 0.8, 0.6,
		], inf),
		\pan, Pfunc { ~hihat_pan } + Pwhite(-0.12, 0.12),
		\dur, 0.25,
		\decay, Pseq([0.03, 0.02, 0.03, 0.08, 0.03, 0.02, 0.03, 0.12], inf),
	)
);
)
