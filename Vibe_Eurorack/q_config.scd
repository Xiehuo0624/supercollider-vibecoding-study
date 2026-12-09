// 四重奏声部配置与路由
// Violin I / Violin II / Viola / Cello
// 每个声部: pitchOut (V/Oct) + gateOut (Gate)

~q = (
    // 通道映射: 修改以匹配你的声卡接线
    vln1: (pitchOut: 0, gateOut: 1),
    vln2: (pitchOut: 2, gateOut: 3),
    vla:  (pitchOut: 4, gateOut: 5),
    vc:   (pitchOut: 6, gateOut: 7),

    // 八度偏移: MIDI note 会加上此值
    // Violin I 高八度, Violin II 中音区, Viola 中低, Cello 低八度
    octave: (
        vln1: 12,
        vln2: 0,
        vla:  0,
        vc:   -12,
    ),

    // 默认 legato
    legato: (
        vln1: 0.9,
        vln2: 0.9,
        vla:  0.9,
        vc:   0.9,
    ),

    // gate 电压
    gateV: 5,

    // 当前活跃的 pitch synth (运行中)
    synths: (),
);

// 便利: 获取声部名
~qParts = [\vln1, \vln2, \vla, \vc];

// 初始化 legato
~qParts.do({ |part| ~gsLegato.(~q[part].gateOut, ~q.legato[part]) });

// 启动声部: 为每个声部创建持续运行的 pitch synth
(
~qStart = {
    ~qParts.do({ |part|
        var pitchOut = ~q[part].pitchOut;
        // 先释放旧的
        ~q.synths[part] !? { ~q.synths[part].free };
        ~q.synths[part] = ~cvPitch.(60 + (~q.octave[part] ? 0), pitchOut);
    });
};
)

// 停止所有声部
(
~qStop = {
    ~qParts.do({ |part|
        ~q.synths[part] !? { ~q.synths[part].free; ~q.synths[part] = nil };
        ~gsNoteOff.(~q[part].gateOut);
    });
});
)
