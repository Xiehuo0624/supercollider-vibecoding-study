// Bell 音序 — 琶音式和弦内音，空灵点缀
(
Pdef(\bell_seq,
	Pbind(
		\instrument, \bell,
		\out, Pfunc { ~bell_out },
		\amp, Pfunc { ~bell_amp } * Pwhite(0.5, 1.0),
		\pan, Pfunc { ~bell_pan } + Pwhite(-0.3, 0.3),
		\dur, Pseq([0.5, 1, 0.5, 1, 0.5, 1.5, 0.75, 0.75], inf),
		\semi, Pfunc { ~chord_semi[~chord_idx].choose },
		\freq, Pfunc { |ev| ~chord_roots[~chord_idx] * 8 * 2.pow(ev[\semi] / 12) },
		\decay, Pseq([1.5, 0.8, 1.2, 0.6, 1.0, 2.0, 0.9, 1.3], inf),
	)
);
)
