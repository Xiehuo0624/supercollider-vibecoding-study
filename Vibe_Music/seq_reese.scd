// Reese Bass 音序 — 跟随 conductor 和弦，律动感节奏
(
Pdef(\reese_seq,
	Pbind(
		\instrument, \reese,
		\out, Pfunc { ~reese_out },
		\sidechain_in, Pfunc { ~sidechain_bus.index },
		\sc_depth, Pfunc { ~sc_depth },
		\sc_release, Pfunc { ~sc_release },
		\amp, Pfunc { ~reese_amp },
		\pan, Pfunc { ~reese_pan },
		\dur, Pseq([0.75, 0.25, 0.5, 0.5, 0.75, 0.25, 0.5, 0.5], inf),
		\semi, Pn(Plazy { Pseq(~bass_semi, 1) }, inf),
		\freq, Pfunc { |ev| ~chord_roots[~chord_idx] * 2.pow(ev[\semi] / 12) },
		\cutoff, Pseq([2200, 800, 1500, 600, 2800, 1000, 1800, 700], inf),
		\res, 0.65,
		\decay, Pseq([0.1, 0.05, 0.12, 0.08, 0.1, 0.05, 0.15, 0.08], inf),
		\accent, Pseq([1, 0.7, 0.9, 0.6, 1, 0.7, 0.85, 0.6], inf),
		\sus, Pseq([0.25, 0.08, 0.18, 0.12, 0.25, 0.08, 0.2, 0.12], inf),
	)
);
)
