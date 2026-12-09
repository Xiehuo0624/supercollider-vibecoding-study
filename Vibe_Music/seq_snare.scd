// Snare 音序 — 2&4拍 + 微弱鬼音
(
Pdef(\snare_seq,
	Pbind(
		\instrument, \snare,
		\out, Pfunc { ~snare_out },
		\amp, Pfunc { ~snare_amp } * Pseq([0.25, 1, 0.2, 1.05], inf),
		\pan, Pfunc { ~snare_pan } + Pwhite(-0.08, 0.08),
		\dur, 1,
		\isRest, Pseq([true, false, true, false], inf),
	)
);
)
