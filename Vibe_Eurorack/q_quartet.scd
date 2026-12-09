// 海顿风格弦乐四重奏 - 四个声部
// 依赖: cv_config, cv_synthdefs, cv_calibration, cv_io, cv_gate_scheduler, q_config, q_conductor
//
// 海顿风格特征:
//   - Violin I 旋律主导, 长乐句为主
//   - Violin II 与 Viola 和声填充, 节奏对位
//   - Cello 低音线条, 根音为主偶尔走动
//   - 模进, 重复乐句, 对话式呼应

// ==========================================
// Violin I - 第一小提琴 (旋律声部)
// ==========================================
(
Pdef(\vln1,
    Pbind(
        \type, \rest,
        \dur, Pseq([
            // 乐句1: 上升动机 (I → V)
            2, 1, 1, 2, 1, 1,
            // 乐句2: 下降回应 (vi → IV)
            2, 2, 1, 1, 2,
            // 乐句3: 属七准备 (V7 → I)
            1, 1, 0.5, 0.5, 2, 2,
            // 乐句4: 终止式 (ii → V)
            2, 1, 1, 4,
        ], inf),
        \semi, Pseq([
            // 上升: 根音 → 三度 → 五度 → 八度
            0, 4, 7, 12, 7, 4,
            // 下降: 从高音回落
            12, 7, 4, 2, 0,
            // 属七: 更活跃的装饰
            7, 5, 4, 2, 0, 4,
            // 终止: 停留
            7, 4, 2, 0,
        ], inf),
        \callback, Pfunc { |ev|
            var root = ~chord_roots[~chord_idx];
            var octaveShift = ~q.octave.vln1 ? 0;
            var note = (root * 2.pow(ev[\semi] / 12)).cpsmidi.round + octaveShift;
            var synth = ~q.synths.vln1;
            if(synth.notNil) {
                synth.set(\note, note);
                ~gsNoteOn.(~q.vln1.gateOut, ev[\dur]);
            };
        }
    )
);
)

// ==========================================
// Violin II - 第二小提琴 (和声填充)
// ==========================================
(
Pdef(\vln2,
    Pbind(
        \type, \rest,
        \dur, Pseq([
            // 稳定的和声节奏, 比旋律更慢
            4, 4, 4, 4,
            2, 2, 4, 4,
            4, 4, 2, 2, 2, 2,
            4, 4, 4, 4,
        ], inf),
        \semi, Pseq([
            // 三度音为主 (与 Vln1 构成和声)
            4, 4, 3, 4,
            4, 7, 3, 4,
            4, 4, 3, 7, 4, 3,
            3, 4, 4, 4,
        ], inf),
        \callback, Pfunc { |ev|
            var root = ~chord_roots[~chord_idx];
            var octaveShift = ~q.octave.vln2 ? 0;
            var note = (root * 2.pow(ev[\semi] / 12)).cpsmidi.round + octaveShift;
            var synth = ~q.synths.vln2;
            if(synth.notNil) {
                synth.set(\note, note);
                ~gsNoteOn.(~q.vln2.gateOut, ev[\dur]);
            };
        }
    )
);
)

// ==========================================
// Viola - 中提琴 (内声部对位)
// ==========================================
(
Pdef(\vla,
    Pbind(
        \type, \rest,
        \dur, Pseq([
            // 与 Cello 形成对位, 中等节奏
            2, 2, 4, 2, 2, 4,
            4, 2, 2, 4, 4,
            2, 2, 2, 2, 4, 4,
            4, 2, 2, 4, 4,
        ], inf),
        \semi, Pseq([
            // 五度/七度为主, 充实内声部
            7, 4, 7, 3, 7, 7,
            4, 3, 7, 3, 7,
            7, 4, 3, 7, 4, 7,
            7, 3, 7, 4, 7,
        ], inf),
        \callback, Pfunc { |ev|
            var root = ~chord_roots[~chord_idx];
            var octaveShift = ~q.octave.vla ? 0;
            var note = (root * 2.pow(ev[\semi] / 12)).cpsmidi.round + octaveShift;
            var synth = ~q.synths.vla;
            if(synth.notNil) {
                synth.set(\note, note);
                ~gsNoteOn.(~q.vla.gateOut, ev[\dur]);
            };
        }
    )
);
)

// ==========================================
// Cello - 大提琴 (低音线条)
// ==========================================
(
Pdef(\vc,
    Pbind(
        \type, \rest,
        \dur, Pseq([
            // 根音为主, 偶尔走动 (古典低音线条)
            4, 4, 4, 4,
            4, 2, 2, 4, 4,
            4, 4, 4, 4,
            2, 2, 4, 4, 4,
        ], inf),
        \semi, Pseq([
            // 几乎全是根音 (0) 和五度 (7)
            0, 0, 0, 0,
            0, 0, 7, 0, 0,
            0, 0, 0, 0,
            0, 7, 0, 0, 0,
        ], inf),
        \callback, Pfunc { |ev|
            var root = ~chord_roots[~chord_idx];
            var octaveShift = ~q.octave.vc ? 0;
            var note = (root * 2.pow(ev[\semi] / 12)).cpsmidi.round + octaveShift;
            var synth = ~q.synths.vc;
            if(synth.notNil) {
                synth.set(\note, note);
                ~gsNoteOn.(~q.vc.gateOut, ev[\dur]);
            };
        }
    )
);
)
