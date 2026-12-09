// CV 配置、通道管理、转换工具、资源清理

~cv = (
    vPerUnit: 10,     // 满量程电压 (±10V → 10)
    minV: 0.5,        // 校准最低电压
    maxV: 5.0,        // 校准最高电压
    steps: 19,        // 采样点数
    settle: 0.3,      // 电压稳定等待(秒)
    sampleTime: 0.5,  // 采样窗口(秒)
    v0Note: 12,       // 0V 对应 MIDI note (12=C0)
    channels: (),     // pitch CV 通道注册表, 键=输出通道号
    calRunning: nil,  // 当前校准中的 outCh, nil=空闲
    cleanup: nil,     // 校准中资源 [reader, cvOut], 用于中断清理
);

// 转换工具
~v2note = { |v| ~cv.v0Note + (v * 12) };
~note2v = { |note| (note - ~cv.v0Note) / 12 };
~v2freq = { |v| ~v2note.(v).midicps };
~freq2v = { |freq| ~note2v.(freq.cpsmidi) };
~v2sc = { |v| v / ~cv.vPerUnit };

// 注册 pitch CV 通道
(
~cvReg = { |outCh, inCh|
    ~cv.channels[outCh] = (
        outCh: outCh,
        inCh: inCh,
        compBuf: nil,
        results: nil,
        absOffset: 0,
    );
    "已注册 pitch CV 通道: out %, in %".format(outCh, inCh).postln;
};
)

// 注销
(
~cvUnreg = { |outCh|
    var ch = ~cv.channels[outCh];
    if(ch.notNil) {
        if(ch.compBuf.notNil) { ch.compBuf.free };
        ~cv.channels[outCh] = nil;
        "已注销 pitch CV 通道: out %".format(outCh).postln;
    };
};
)

// 查看已注册通道
(
~cvList = {
    "=== 已注册 Pitch CV 通道 ===".postln;
    if(~cv.channels.isEmpty) { "  (无)".postln } {
        ~cv.channels.keysValuesDo({ |k, v|
            var cal = if(v.compBuf.isNil) { "未校准" } { "已校准" };
            "  Out % | In % | % | absOffset: %+.1fmV".format(
                v.outCh, v.inCh, cal, v.absOffset * 1000
            ).postln;
        });
    };
};
)

// 强制清理校准资源
(
~calAbort = {
    ~cv.cleanup !? { ~cv.cleanup.do(_.free); ~cv.cleanup = nil };
    ~cv.calRunning = nil;
    "已强制清理校准资源, 输入通道已释放".postln;
};
)
