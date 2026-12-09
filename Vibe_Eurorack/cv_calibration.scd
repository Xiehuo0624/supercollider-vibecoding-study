// 校准流程: 跟踪校准、绝对音高、构建补偿表
// 依赖: cv_config.scd, cv_synthdefs.scd

// 跟踪校准 (per channel)
(
~calibrateCV = { |outCh|
    var c = ~cv;
    var ch = c.channels[outCh];
    var stepV, voltages, minFreq, maxFreq;
    var cvOut, reader;
    var allPitches = List.new;
    var results = List.new;
    var oscFunc;

    if(ch.isNil) { "通道 % 未注册, 先执行 ~cvReg.(outCh, inCh)".format(outCh).warn; ^nil };
    if(s.serverRunning.not) { "请先启动 Server!".warn; ^nil };

    stepV = (c.maxV - c.minV) / (c.steps - 1);
    voltages = Array.series(c.steps, c.minV, stepV);
    minFreq = ~v2freq.(c.minV) * 0.5;
    maxFreq = ~v2freq.(c.maxV) * 2;

    "=== V/Oct 校准 | Out % | In % ===".format(ch.outCh, ch.inCh).postln;
    "范围: %.1fV - %.1fV, % 点".format(c.minV, c.maxV, c.steps).postln;
    "2秒后开始... (可随时 ~calAbort.() 中断)".postln;

    c.calRunning = outCh;
    ~cv.cleanup = [
        Synth.tail(s, \cal_pitch_detect, [\in, ch.inCh, \minFreq, minFreq, \maxFreq, maxFreq]),
        Synth.head(s, \cal_cv_out, [\out, ch.outCh, \scVal, 0])
    ];
    reader = ~cv.cleanup[0];
    cvOut = ~cv.cleanup[1];

    oscFunc = OSCFunc({ |msg|
        if(msg[3] > 0) { allPitches.add(msg[2]) };
    }, '/cal/pitch');

    Routine({
        2.wait;

        voltages.do({ |v, i|
            var scVal = ~v2sc.(v);
            var startIdx, samples, median, measuredV;

            cvOut.set(\scVal, scVal);
            c.settle.wait;

            startIdx = allPitches.size;
            c.sampleTime.wait;

            samples = allPitches[startIdx..];

            if(samples.size >= 3) {
                var sorted = samples.sort;
                median = sorted[sorted.size div: 2];
                measuredV = ~freq2v.(median);
                results.add((
                    outV: v, measV: measuredV, freq: median,
                    errV: v - measuredV,
                    errCents: (v - measuredV) * 1200
                ));
                "[%/%] %.2fV → %.1fHz → %.3fV (%+.1fmV / %+.1fc)".format(
                    i + 1, c.steps, v, median, measuredV,
                    ((v - measuredV) * 1000).round(0.1),
                    ((v - measuredV) * 1200).round(0.1)
                ).postln;
            } {
                results.add((outV: v, measV: nil, freq: nil, errV: nil, errCents: nil));
                "[%/%] %.2fV → ⚠ 检测失败".format(i + 1, c.steps, v).postln;
            };
        });

        oscFunc.free;
        ~cv.cleanup.do(_.free); ~cv.cleanup = nil;
        c.calRunning = nil;

        ch.results = results.array;

        if(results.select({ |r| r[\measV].notNil }).size >= 3) {
            ~buildCompBuf.(outCh);
            "=== 通道 % 校准完成, In % 已释放 ===".format(outCh, ch.inCh).postln;
        } {
            "有效测量点不足3个，请检查接线。".warn;
        };
    }).play(SystemClock);
};
)

// 绝对音高校准 (per channel)
(
~calTune = { |outCh, refNote = 60|
    var c = ~cv;
    var ch = c.channels[outCh];
    var refV = ~note2v.(refNote);
    var minFreq = ~v2freq.(refV) * 0.5;
    var maxFreq = ~v2freq.(refV) * 2;
    var cvOut, reader;
    var allPitches = List.new;
    var oscFunc;

    if(ch.isNil) { "通道 % 未注册".format(outCh).warn; ^nil };
    if(s.serverRunning.not) { "请先启动 Server!".warn; ^nil };

    "=== 绝对音高 | Out % | In % | MIDI % ===".format(ch.outCh, ch.inCh, refNote).postln;

    c.calRunning = outCh;
    ~cv.cleanup = [
        Synth.tail(s, \cal_pitch_detect, [\in, ch.inCh, \minFreq, minFreq, \maxFreq, maxFreq]),
        Synth.head(s, \cal_cv_out, [\out, ch.outCh, \scVal, 0])
    ];
    reader = ~cv.cleanup[0];
    cvOut = ~cv.cleanup[1];

    oscFunc = OSCFunc({ |msg|
        if(msg[3] > 0) { allPitches.add(msg[2]) };
    }, '/cal/pitch');

    Routine({
        var startIdx, samples, sorted, median, measuredV, offsetV, offsetCents;

        if(ch.compBuf.notNil) {
            cvOut.free;
            cvOut = Synth.head(s, \cv_pitch_cal, [
                \out, ch.outCh, \note, refNote,
                \buf, ch.compBuf.bufnum,
                \minV, c.minV, \maxV, c.maxV, \v0Note, c.v0Note
            ]);
        } {
            cvOut.set(\scVal, ~v2sc.(refV));
        };

        1.wait;
        startIdx = allPitches.size;
        c.sampleTime.wait;
        samples = allPitches[startIdx..];

        oscFunc.free;
        ~cv.cleanup.do(_.free); ~cv.cleanup = nil;
        c.calRunning = nil;

        if(samples.size >= 3) {
            sorted = samples.sort;
            median = sorted[sorted.size div: 2];
            measuredV = ~freq2v.(median);
            offsetV = refV - measuredV;
            offsetCents = offsetV * 1200;
            ch.absOffset = offsetV;

            "实测: %.1fHz | 偏移: %+.1fmV / %+.1fc".format(median, offsetV * 1000, offsetCents).postln;
            ~buildCompBuf.(outCh);
            "=== 通道 % 调音完成, In % 已释放 ===".format(outCh, ch.inCh).postln;
        } {
            "⚠ 检测失败, 请检查接线".warn;
        };
    }).play(SystemClock);
};
)

// 构建补偿查找表 (per channel)
(
~buildCompBuf = { |outCh|
    var c = ~cv;
    var ch = c.channels[outCh];
    var valid, bufSize = 1024, bufData;
    var outVs, errVs;

    if(ch.isNil) { "通道 % 未注册".format(outCh).warn; ^nil };
    valid = ch.results.select({ |r| r[\measV].notNil });
    if(valid.size < 2) { "通道 %: 有效校准点不足2个".format(outCh).warn; ^nil };

    outVs = valid.collect({ |r| r[\outV] });
    errVs = valid.collect({ |r| r[\errV] });

    if(ch.compBuf.notNil) { ch.compBuf.free };
    ch.compBuf = Buffer.alloc(s, bufSize, 1);

    bufData = FloatArray.new(bufSize);

    bufSize.do({ |i|
        var desiredV = c.minV + (i / (bufSize - 1)) * (c.maxV - c.minV);
        var err, correctedV, frac, lo, hi, t;

        if(desiredV <= outVs.first) {
            err = errVs.first;
        } {
            if(desiredV >= outVs.last) {
                err = errVs.last;
            } {
                frac = outVs.indexInBetween(desiredV);
                lo = floor(frac).asInteger;
                hi = min(lo + 1, valid.size - 1);
                t = frac - lo;
                err = errVs[lo] + (errVs[hi] - errVs[lo]) * t;
            };
        };

        correctedV = desiredV + err + ch.absOffset;
        bufData[i] = ~v2sc.(correctedV);
    });

    ch.compBuf.loadCollection(bufData);

    "通道 % 补偿表: % 点, 最大偏差 %mV, offset %+.1fmV".format(
        outCh, bufSize,
        (valid.collect({ |r| r[\errV].abs }).maxItem * 1000).round(0.1),
        ch.absOffset * 1000
    ).postln;
};
)
