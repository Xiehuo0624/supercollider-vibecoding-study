// Gate 调度器: 音符级自动 gate on/off
// 解决 Pbind callback 无法延迟关 gate 的问题
// 依赖: cv_config.scd, cv_synthdefs.scd, cv_io.scd

// 内部状态
~gs = (
    tasks: (),       // gateCh -> Task (正在运行的 gate off 延迟任务)
    legato: (),      // gateCh -> legato 值 (0~1, 默认 0.9)
    clock: nil,      // TempoClock 引用, startup 中设置
);

// 设置某通道的 legato
~gsLegato = { |gateCh, val| ~gs.legato[gateCh] = val };

// 开 gate + 调度关 gate
// pitchDur: 当前音符在时钟下的 dur (拍数)
(
~gsNoteOn = { |gateCh, pitchDur|
    var legato = ~gs.legato[gateCh] ? 0.9;
    var offBeat = pitchDur * legato;

    // 取消之前可能残留的 gate off 任务
    ~gs.tasks[gateCh] !? { ~gs.tasks[gateCh].stop };

    // gate on
    ~cvGateOn.(gateCh);

    // 调度 gate off
    if(~gs.clock.notNil) {
        ~gs.tasks[gateCh] = Task({
            offBeat.wait;
            ~cvGateOff.(gateCh);
        }, ~gs.clock).play;
    } {
        // 降级: 用 SystemClock + 秒 (不推荐, 会与 BPM 不同步)
        var offSec = offBeat * (60 / (~bpm ? 120));
        ~gs.tasks[gateCh] = Task({
            offSec.wait;
            ~cvGateOff.(gateCh);
        }).play;
    };
};
)

// 立即关 gate
(
~gsNoteOff = { |gateCh|
    ~gs.tasks[gateCh] !? { ~gs.tasks[gateCh].stop; ~gs.tasks[gateCh] = nil };
    ~cvGateOff.(gateCh);
};
)

// 全部 gate off
(
~gsAllOff = {
    ~gs.tasks.keysValuesDo({ |k, t|
        t.stop;
        ~cvGateOff.(k);
    });
    ~gs.tasks = ();
};
)
