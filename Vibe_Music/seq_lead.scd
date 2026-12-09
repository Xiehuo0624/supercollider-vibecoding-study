// Lead 音序 — 自由流动旋律，跟随 conductor 和弦与调式
(
Pdef(\lead_seq,
	Pbind(
		\instrument, \lead,
		\out, Pfunc { ~lead_out },
		\amp, Pfunc { ~lead_amp },
		\pan, Pfunc { ~lead_pan } + Pwhite(-0.4, 0.4),
		\dur, Pseq([
			Pwrand([2, 3, 4], [0.3, 0.4, 0.3], 1),
			Prand([0.5, 0.75, 1], 2),
			Pwrand([2, 3, 4], [0.3, 0.4, 0.3], 1),
			Pwrand([3, 4, 5], [0.3, 0.4, 0.3], 1),
		], inf),
		\semi, Pn(Plazy { ~lead_semi_pattern.() }, inf),
		\freq, Pfunc { |ev| ~chord_roots[~chord_idx] * 2 * 2.pow(ev[\semi] / 12) },
		\cutoff, Pfunc { ~lead_cutoff } * Pseq([1, 0.7, 0.9, 0.6], inf),
		\res, 0.5,
		\sus, Pkey(\dur) * 0.9,
		\vibdepth, Pwhite(3, 7),
	)
);
)
