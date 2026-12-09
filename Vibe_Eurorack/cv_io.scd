// CV 输出便利函数、校准结果查看、保存/加载
// 依赖: cv_config.scd, cv_synthdefs.scd

// 输出校准音高 (指定通道)
~cvPitch = { |note, outCh|
    var ch = ~cv.channels[outCh];
    if(ch.isNil) { "通道 % 未注册".format(outCh).warn; ^nil };
    if(ch.compBuf.isNil) { "通道 % 未校准, 先 ~calibrateCV.(%)".format(outCh, outCh).warn; ^nil };
    Synth(\cv_pitch_cal, [
        \out, outCh,
        \note, note,
        \buf, ch.compBuf.bufnum,
        \minV, ~cv.minV,
        \maxV, ~cv.maxV,
        \v0Note, ~cv.v0Note
    ]);
};

// Gate
~cvGateOn = { |outCh, hiV = 5|
    Synth(\cv_gate, [\out, outCh, \gate, 1, \hiV, hiV]);
};
~cvGateOff = { |outCh|
    Synth(\cv_gate, [\out, outCh, \gate, 0]);
};

// 显示校准结果
(
~calShow = { |outCh|
    var ch = ~cv.channels[outCh];
    if(ch.isNil) { "通道 % 未注册".format(outCh).warn; ^nil };
    if(ch.results.isNil) { "通道 % 无校准数据".format(outCh).postln; ^nil };
    "".postln;
    "=== 通道 % 校准结果 ===".format(outCh).postln;
    "输出电压  实测电压  偏差(mV)  偏差(cents)".postln;
    "--------  --------  --------  ----------".postln;
    ch.results.do({ |r|
        if(r[\measV].notNil) {
            " %.2fV    %.3fV   %+.1f     %+.1f".format(
                r[\outV], r[\measV],
                r[\errV] * 1000, r[\errCents]
            ).postln;
        } {
            " %.2fV    FAILED".format(r[\outV]).postln;
        };
    });
};
)

// 绘制偏差曲线
(
~calPlot = { |outCh|
    var ch = ~cv.channels[outCh];
    var valid;
    if(ch.isNil) { "通道 % 未注册".format(outCh).warn; ^nil };
    if(ch.results.isNil) { "通道 % 无校准数据".format(outCh).postln; ^nil };
    valid = ch.results.select({ |r| r[\measV].notNil });
    (
        \电压: valid.collect({ |r| r[\outV] }),
        \偏差_mV: valid.collect({ |r| r[\errV] * 1000 }),
        \偏差_cents: valid.collect({ |r| r[\errCents] })
    ).plot("通道 % CV 校准偏差".format(outCh), numChannels: 3);
};
)

// 验证补偿效果
(
~calVerify = { |outCh|
    var c = ~cv;
    var ch = c.channels[outCh];
    var valid, voltages;
    var minFreq, maxFreq;
    var cvOut, reader;
    var allPitches = List.new;
    var oscFunc;

    if(ch.isNil) { "通道 % 未注册".format(outCh).warn; ^nil };
    if(ch.compBuf.isNil) { "通道 % 无补偿表".format(outCh).postln; ^nil };
    if(ch.results.isNil) { "通道 % 无校准数据".format(outCh).postln; ^nil };

    valid = ch.results.select({ |r| r[\measV].notNil });
    voltages = valid.collect({ |r| r[\outV] });
    minFreq = ~v2freq.(c.minV) * 0.5;
    maxFreq = ~v2freq.(c.maxV) * 2;

    "=== 验证通道 % ===".format(outCh).postln;

    reader = Synth.tail(s, \cal_pitch_detect, [
        \in, ch.inCh, \minFreq, minFreq, \maxFreq, maxFreq
    ]);
    cvOut = Synth.head(s, \cv_pitch_cal, [
        \out, outCh, \buf, ch.compBuf.bufnum,
        \minV, c.minV, \maxV, c.maxV, \v0Note, c.v0Note
    ]);

    oscFunc = OSCFunc({ |msg|
        if(msg[3] > 0) { allPitches.add(msg[2]) };
    }, '/cal/pitch');

    Routine({
        1.wait;
        voltages.do({ |v, i|
            var note = ~v2note.(v);
            var startIdx, samples, median, measuredV, errCents;

            cvOut.set(\note, note);
            c.settle.wait;
            startIdx = allPitches.size;
            c.sampleTime.wait;
            samples = allPitches[startIdx..];

            if(samples.size >= 3) {
                var sorted = samples.sort;
                median = sorted[sorted.size div: 2];
                measuredV = ~freq2v.(median);
                errCents = (v - measuredV) * 1200;
                "[%/%] %.2fV → %.3fV (残差: %+.1fc)".format(
                    i + 1, voltages.size, v, measuredV, errCents.round(0.1)
                ).postln;
            } {
                "[%/%] %.2fV → ⚠ 检测失败".format(i + 1, voltages.size, v).postln;
            };
        });
        oscFunc.free;
        cvOut.free;
        reader.free;
        "=== 通道 % 验证完成 ===".format(outCh).postln;
    }).play(SystemClock);
};
)

// 保存 (per channel)
(
~calSave = { |outCh, path|
    var ch = ~cv.channels[outCh];
    if(ch.isNil) { "通道 % 未注册".format(outCh).warn; ^nil };
    if(ch.results.isNil) { "通道 % 无校准数据".format(outCh).postln; ^nil };
    path = path ?? {
        Document.current.path.dirname +/+ "cv_cal_ch%.scd".format(outCh)
    };
    (
        outCh: ch.outCh,
        inCh: ch.inCh,
        results: ch.results,
        absOffset: ch.absOffset,
        minV: ~cv.minV,
        maxV: ~cv.maxV,
        v0Note: ~cv.v0Note,
        vPerUnit: ~cv.vPerUnit,
    ).writeArchive(path);
    "通道 % 已保存: %".format(outCh, path).postln;
};
)

// 加载 (per channel)
(
~calLoad = { |outCh, path|
    var data, ch;
    path = path ?? {
        Document.current.path.dirname +/+ "cv_cal_ch%.scd".format(outCh)
    };
    data = Object.readArchive(path);
    if(~cv.channels[outCh].isNil) { ~cvReg.(data.outCh, data.inCh) };
    ch = ~cv.channels[outCh];
    ch.results = data.results;
    ch.absOffset = data.absOffset;
    ~buildCompBuf.(outCh);
    "通道 % 已加载: %".format(outCh, path).postln;
};
)

// 批量保存/加载
(
~calSaveAll = { |dir|
    dir = dir ?? { Document.current.path.dirname };
    ~cv.channels.keysValuesDo({ |k, v|
        if(v.results.notNil) { ~calSave.(k, dir +/+ "cv_cal_ch%.scd".format(k)) };
    });
};
)

(
~calLoadAll = { |dir|
    dir = dir ?? { Document.current.path.dirname };
    PathName(dir).files.select({ |f| f.extension == "scd" and: { f.basename.beginsWith("cv_cal_ch") } }).do({ |f|
        var data = Object.readArchive(f.fullPath);
        var ch = data.outCh;
        if(~cv.channels[ch].isNil) { ~cvReg.(data.outCh, data.inCh) };
        ~cv.channels[ch].results = data.results;
        ~cv.channels[ch].absOffset = data.absOffset;
        ~buildCompBuf.(ch);
        "通道 % 已加载: %".format(ch, f.fullPath).postln;
    });
};
)
