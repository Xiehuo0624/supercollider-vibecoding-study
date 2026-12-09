// Kick 音序 — 四四拍 + 动态力度
(
Pdef(\kick_seq,
	Pbind(
		\instrument, \kick,
		\out, Pfunc { ~kick_out },
		\freq, 35,  // 必须显式指定！Pbind默认freq=261.63Hz会覆盖SynthDef的默认值
		\sidechain_out, Pfunc { ~sidechain_bus.index },
		\sidechain_send, 1,  // 启用侧链发送
		\amp, Pfunc { ~kick_amp } * Pseq([1, 0.9, 0.95, 0.85, 1, 0.88, 0.92, 0.9], inf),
		\pan, Pfunc { ~kick_pan },
		\dur, 1,
	)
);
)
