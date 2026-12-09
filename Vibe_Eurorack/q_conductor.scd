// 海顿风格弦乐四重奏 - Conductor
// 和声进行: 典型古典时期 I-V-vi-IV-V-I 结构, D大调
// 每个和弦持续 8 拍 (2 小节), 一个完整循环 64 拍 (16 小节)
(
~chord_idx = 0;

// D大调: D E F# G A B C#
// 根音频率, 用于 Pfunc { ~chord_roots[~chord_idx] }
~chord_roots = [
    73.4,   // 0: D  - I    (D大调主和弦)
    55,     // 1: A  - V    (属和弦)
    65.4,   // 2: B  - vi   (平行小调)
    98,     // 3: G  - IV   (下属和弦)
    55,     // 4: A  - V    (属和弦, 回归准备)
    73.4,   // 5: D  - I    (主和弦回归)
    82.4,   // 6: E  - ii   (二级, 过渡)
    55,     // 7: A  - V    (属和弦, 半终止)
];

// 和弦类型: 每个和弦上方的音程 (半音), 相对于根音
// 用于构建三和弦/七和弦
~chord_intervals = [
    [0, 4, 7],       // I:   D 大三和弦
    [0, 4, 7],       // V:   A 大三和弦
    [0, 3, 7],       // vi:  B 小三和弦
    [0, 4, 7],       // IV:  G 大三和弦
    [0, 4, 7, 10],   // V7:  A 属七和弦
    [0, 4, 7],       // I:   D 大三和弦
    [0, 3, 7],       // ii:  E 小三和弦
    [0, 4, 7],       // V:   A 大三和弦
];

Pdef(\conductor,
    Pbind(
        \type, \rest,
        \dur, 8,
        \chordIdx, Pseq([0, 1, 2, 3, 4, 5, 6, 7], inf),
        \finish, Pfunc { |ev| ~chord_idx = ev[\chordIdx]; ev }
    )
);
)
