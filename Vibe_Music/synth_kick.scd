// Industrial Techno Kick — Deep / Heavy / Relentless
// 低沉强劲的经典工业Techno底鼓
// 特征: 缓慢音高下滑→深沉sub, 厚重失真, 长尾, 闷击攻击
(
SynthDef(\kick, {
	var attack, sub, body, distorted, sig, env;

	// ── Attack: 短促低频闷击，而非尖锐click
	// 工业kick的打击感来自中低频的"噗"而非高频的"嗒"
	attack = SinOsc.ar(XLine.kr(\freq.kr(35) * 8, \freq.kr * 2, 0.006));
	attack = attack * Env.perc(0, 0.012, 1, -8).ar;

	// ── Sub: 核心——缓慢而深的音高下滑
	// 从约140Hz滑至~35Hz，下滑时间0.08s，制造深沉的"坠击"感
	sub = SinOsc.ar(XLine.kr(\freq.kr(35) * 4, \freq.kr, 0.08));
	sub = sub * Env.perc(0.001, 0.9, 1, -6).ar;  // 长尾巴，慢衰减

	// ── Body: 中频厚度，给失真提供谐波素材
	body = SinOsc.ar(\freq.kr * 3) * Env.perc(0, 0.15, 0.5, -4).ar;
	body = body + (SinOsc.ar(\freq.kr * 5) * Env.perc(0, 0.08, 0.15, -4).ar);

	// ── 混合
	sig = (attack * 0.8) + (sub * 1.0) + (body * 0.4);

	// ── 重失真链: 多级drive，工业味的关键
	// 第一级: 硬削波产生谐波
	sig = sig * 3.5;
	sig = (sig).distort;  // soft clip但比tanh更激进
	// 第二级: 再推一层
	sig = sig * 1.8;
	sig = tanh(sig);

	// ── 低通滤波: 去掉失真产生的刺耳高频，保留沉闷的力量感
	sig = LPF.ar(sig, 800, 1.0);
	sig = LPF.ar(sig, 600, 0.7);  // 双重LPF让高衰减更陡

	// ── 总线包络: 确保尾部干净切断
	env = Env.perc(0, 1.2, 1, -4).ar(Done.freeSelf);
	sig = sig * env;

	// ── 最终输出
	sig = Pan2.ar(sig, \pan.kr(0)) * \amp.kr(1);
	Out.ar(\out.kr(0), sig);
	Out.ar(\sidechain_out.kr(0), sig * \sidechain_send.kr(0));  // 侧链发送，默认send=0不输出
}).add;
)
