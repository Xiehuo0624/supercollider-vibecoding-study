// Pad 音序 — 跟随 conductor 和弦，自动适配大小三和弦
(
Pdef(\pad_seq,
	Pbind(
		\instrument, \pad,
		\out, Pfunc { ~pad_out },
		\amp, Pfunc { ~pad_amp },
		\dur, 16,
		\freq, Pfunc { var r = ~chord_roots[~chord_idx] * 4; r * ~chord_intervals[~chord_idx] },
		\cutoff, Pfunc { ~pad_cutoff },
		\atk, 3,
		\rel, 6,
		\spread, 0.85,
	)
);
)
