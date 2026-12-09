// CV 相关 SynthDef

// 校准用: 输出稳定 DC
(
SynthDef(\cal_cv_out, { |out = 0, scVal = 0|
    Out.ar(out, DC.ar(scVal));
}).add;
)

// 校准用: 音频输入 → Pitch 检测
(
SynthDef(\cal_pitch_detect, { |in = 0, minFreq = 20, maxFreq = 8000|
    var sig = SoundIn.ar(in);
    var freq, hasFreq;
    #freq, hasFreq = Pitch.kr(sig, minFreq: minFreq, maxFreq: maxFreq, execFreq: 50, median: 7);
    SendReply.kr(Impulse.kr(20), '/cal/pitch', [freq, hasFreq]);
}).add;
)

// 校准后: 音高输出 (补偿表查找)
(
SynthDef(\cv_pitch_cal, { |out = 0, note = 60, buf = -1, minV = 0.5, maxV = 5.0, v0Note = 12|
    var desiredV = (note - v0Note) / 12;
    var frames = BufFrames.ir(buf);
    var index = (desiredV - minV).clip(0, maxV - minV) / (maxV - minV) * (frames - 1);
    var correctedVal = BufRd.ar(1, buf, K2A.ar(index), 0, 1);
    Out.ar(out, correctedVal);
}).add;
)

// Gate 输出
(
SynthDef(\cv_gate, { |out = 0, gate = 1, hiV = 5|
    Out.ar(out, DC.ar(gate * ~v2sc.(hiV)));
}).add;
)
