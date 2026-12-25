/// แสดงการแก้ข้อความแบบต่อเนื่อง ไม่มีคำกระโดด (ผู้ใช้ 2026-12-25 "motion การแก้ไขยังไม่ลื่น")
///
/// ทุกคำอยู่คนละตำแหน่งในสามภาพ: ก่อนแก้ → เห็นทั้งเก่าและใหม่ → หลังแก้ แล้วเลื่อนระหว่างภาพ
/// 1. ขีดฆ่าลากจากซ้ายไปขวา ข้อความข้าง ๆ เลื่อนเปิดที่ คำใหม่ลอยขึ้นไล่ทีละตัว พื้นเขียว
/// 2. ค้างให้อ่าน
/// 3. คำเก่าจางออก ข้อความเลื่อนชิดกัน พื้นเขียวจางเป็นปกติ
library;

import 'dart:math' as math;
import 'dart:ui' as ui show BoxHeightStyle, lerpDouble;

import 'package:flutter/material.dart';

class ErTextDiff extends StatefulWidget {
  const ErTextDiff(
      {super.key,
      required this.before,
      required this.after,
      required this.style,
      this.onDone});
  final String before, after;
  final TextStyle style;
  final VoidCallback? onDone;

  @override
  State<ErTextDiff> createState() => _ErTextDiffState();
}

class _ErTextDiffState extends State<ErTextDiff>
    with SingleTickerProviderStateMixin {
  // มิลลิวินาที: เปิดที่ + ขีดฆ่า · ค้างให้อ่าน · ปิดที่
  static const int _openMs = 420, _holdMs = 1900, _closeMs = 380;
  late final List<(int, String)> _ops = diff(widget.before, widget.after);
  late final AnimationController _c;
  late final int _insMs;
  _Plan? _plan;

  @override
  void initState() {
    super.initState();
    final ins = _ops
        .where((o) => o.$1 == 1)
        .fold(0, (a, o) => a + o.$2.characters.length);
    // คำใหม่ไล่ขึ้นตัวละ 16 ms ข้อความยาวเร่งให้จบไม่เกิน 0.9 วินาที
    _insMs = math.min(ins * 16, 900);
    _c = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: _openMs + _insMs + _holdMs + _closeMs))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone?.call();
      })
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    _plan?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        final style = DefaultTextStyle.of(context).style.merge(widget.style);
        if (_plan == null || !_plan!.fits(box.maxWidth, style, scaler)) {
          _plan?.dispose();
          _plan = _Plan(_ops, box.maxWidth, style, scaler);
        }
        final plan = _plan!;
        final calm = MediaQuery.disableAnimationsOf(context);
        return Semantics(
          label: widget.after,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final ms = _c.value * _c.duration!.inMilliseconds;
              double at(double from, double len) => calm
                  ? (ms >= from ? 1.0 : 0.0)
                  : ((ms - from) / len).clamp(0.0, 1.0);
              final close = _openMs + _insMs + _holdMs.toDouble();
              final open = Curves.easeInOutCubic.transform(at(0.0, 320.0));
              final shut = Curves.easeInOutCubic
                  .transform(at(close, _closeMs.toDouble()));
              return CustomPaint(
                size: Size(box.maxWidth, plan.heightAt(open, shut)),
                painter: _DiffPainter(
                    plan: plan,
                    open: open,
                    shut: shut,
                    strike: Curves.easeInOut.transform(at(0.0, 280.0)),
                    ms: ms,
                    insMs: _insMs,
                    calm: calm),
              );
            },
          ),
        );
      });

  /// 0 = เหมือนเดิม · 1 = เพิ่ม · -1 = ลบ (กติกาเดียวกับเอฟเฟกต์เดิมของ HPI)
  /// ช่องว่างของแบบฟอร์ม "[...]" ทั้งก้อนเป็นหน่วยเดียว · ช่วงเหมือนสั้น ๆ คั่นการแก้ = รวมเป็นลบแล้วเพิ่ม
  static List<(int, String)> diff(String a, String b) {
    List<String> cut(String t) {
      final out = <String>[], ch = t.characters.toList();
      for (var i = 0; i < ch.length; i++) {
        final end = ch[i] == '[' ? ch.indexOf(']', i) : -1;
        out.add(end > i ? ch.sublist(i, end + 1).join() : ch[i]);
        if (end > i) i = end;
      }
      return out;
    }

    final x = cut(a), y = cut(b), n = x.length, m = y.length;
    final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        dp[i][j] = x[i] == y[j]
            ? dp[i + 1][j + 1] + 1
            : math.max(dp[i + 1][j], dp[i][j + 1]);
      }
    }
    final raw = <(int, String)>[];
    void add(int k, String c) => raw.isNotEmpty && raw.last.$1 == k
        ? raw.last = (k, raw.last.$2 + c)
        : raw.add((k, c));
    var i = 0, j = 0;
    while (i < n || j < m) {
      if (i < n && j < m && x[i] == y[j]) {
        add(0, x[i++]);
        j++;
      } else if (j >= m || (i < n && dp[i + 1][j] >= dp[i][j + 1])) {
        add(-1, x[i++]);
      } else {
        add(1, y[j++]);
      }
    }
    final out = <(int, String)>[];
    var del = '', ins = '';
    void flush() {
      if (del.isNotEmpty) out.add((-1, del));
      if (ins.isNotEmpty) out.add((1, ins));
      del = ins = '';
    }

    for (var k = 0; k < raw.length; k++) {
      final (t, s) = raw[k];
      final between = k > 0 && k < raw.length - 1;
      if (t == 0 && !(between && s.characters.length <= 2)) {
        flush();
        out.add((0, s));
      } else {
        if (t <= 0) del += s;
        if (t >= 0) ins += s;
      }
    }
    flush();
    return out;
  }
}

/// ข้อความหนึ่งท่อนที่เคลื่อนไปด้วยกัน: ชนิด (0 เดิม · 1 เพิ่ม · -1 ลบ) และตำแหน่งในสามภาพ
class _Run {
  _Run(this.kind, this.text, this.a, this.m, this.f, this.width, this.order);
  final int kind;
  String text;
  final Offset? a, m, f;
  double width;

  /// ลำดับของตัวอักษรที่เพิ่ม (ไล่ขึ้นทีละตัว)
  final int order;
  late TextPainter tp;
  late double lead;
}

/// วางข้อความสามภาพ แล้วจับคู่ตำแหน่งของทุกท่อน
class _Plan {
  _Plan(List<(int, String)> ops, this.width, this.style, this.scaler) {
    TextPainter lay(String t) => TextPainter(
        text: TextSpan(text: t, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler)
      ..layout(maxWidth: width);
    String join(bool Function(int) keep) => [
          for (final o in ops)
            if (keep(o.$1)) o.$2
        ].join();
    final pa = lay(join((k) => k <= 0)),
        pm = lay(join((_) => true)),
        pf = lay(join((k) => k >= 0));
    _h = [pa.height, pm.height, pf.height];
    line = pm.preferredLineHeight;
    Rect? box(TextPainter p, int i, int len) {
      final b = p.getBoxesForSelection(
          TextSelection(baseOffset: i, extentOffset: i + len),
          boxHeightStyle: ui.BoxHeightStyle.tight);
      return b.isEmpty ? null : b.first.toRect();
    }

    var ia = 0, im = 0, jf = 0, n = 0;
    for (final (k, s) in ops) {
      _Run? run;
      for (final g in s.characters) {
        final ra = k <= 0 ? box(pa, ia, g.length) : null,
            rm = box(pm, im, g.length),
            rf = k >= 0 ? box(pf, jf, g.length) : null;
        if (k <= 0) ia += g.length;
        im += g.length;
        if (k >= 0) jf += g.length;
        if (rm == null) continue;
        // ต่อท่อนเดิมได้เมื่อยังอยู่บรรทัดเดียวกันและเลื่อนเท่ากันทุกภาพ · คำเพิ่มแยกทีละตัว
        final last = run;
        bool joins(Offset? p, Rect? q) =>
            (p == null) == (q == null) &&
            (p == null ||
                ((p.dx + last!.width - q!.left).abs() < 0.6 &&
                    (p.dy - q.top).abs() < 0.6));
        // ช่องว่างหน้าคำที่ลบแยกเป็นท่อนเอง เส้นขีดฆ่าจึงเริ่มตรงคำ
        final lead = k == -1 && last != null && last.text.trim().isEmpty;
        if (k != 1 &&
            last != null &&
            !(lead && g.trim().isNotEmpty) &&
            joins(last.a, ra) &&
            joins(last.m, rm) &&
            joins(last.f, rf)) {
          last
            ..text += g
            ..width = rm.right - last.m!.dx;
          continue;
        }
        run = _Run(k, g, ra?.topLeft, rm.topLeft, rf?.topLeft, rm.width,
            k == 1 ? n++ : 0);
        runs.add(run);
      }
    }
    inserted = math.max(1, n);
    for (final r in runs) {
      r.tp = TextPainter(
          text: TextSpan(text: r.text, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler)
        ..layout();
      final b = r.tp.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: r.text.length),
          boxHeightStyle: ui.BoxHeightStyle.tight);
      r.lead = b.isEmpty ? 0.0 : b.first.top;
      // ช่องว่างท้ายคำที่ลบก็ไม่ขีด
      final body = r.text.trimRight();
      if (r.kind == -1 && body.isNotEmpty && body != r.text) {
        r.width = r.tp
            .getOffsetForCaret(TextPosition(offset: body.length), Rect.zero)
            .dx;
      }
    }
    pa.dispose();
    pm.dispose();
    pf.dispose();
  }

  final double width;
  final TextStyle style;
  final TextScaler scaler;
  late final List<double> _h;
  late final double line;
  late final int inserted;
  final runs = <_Run>[];

  bool fits(double w, TextStyle s, TextScaler t) =>
      w == width && s == style && t == scaler;

  double heightAt(double open, double shut) =>
      ui.lerpDouble(ui.lerpDouble(_h[0], _h[1], open)!, _h[2], shut)!;

  void dispose() {
    for (final r in runs) {
      r.tp.dispose();
    }
  }
}

class _DiffPainter extends CustomPainter {
  _DiffPainter(
      {required this.plan,
      required this.open,
      required this.shut,
      required this.strike,
      required this.ms,
      required this.insMs,
      required this.calm});
  final _Plan plan;
  final double open, shut, strike, ms;
  final int insMs;
  final bool calm;

  static const Color _green = Color(0xFF12713F),
      _greenBg = Color(0xFF1E8E3E),
      _red = Color(0xFFD93025),
      _grey = Color(0xFF80868B);

  @override
  void paint(Canvas canvas, Size size) {
    final ink = plan.style.color ?? Colors.black;
    final runs = plan.runs;
    // พื้นเขียวเป็นแถบเดียวต่อบรรทัด ปลายขวาวิ่งตามตัวอักษรที่กำลังขึ้น (วาดทีละตัวจะเห็นรอยต่อ)
    for (var i = 0; i < runs.length; i++) {
      if (runs[i].kind != 1) continue;
      final y = runs[i].m!.dy, first = Offset.lerp(runs[i].m, runs[i].f, shut)!;
      var right = first.dx;
      var k = i;
      for (; k < runs.length && runs[k].kind == 1; k++) {
        final r = runs[k];
        if ((r.m!.dy - y).abs() > 1.0) break;
        final e = _rise(r);
        if (e > 0.0) {
          right = Offset.lerp(r.m, r.f, shut)!.dx + r.width * e;
        }
      }
      if (right > first.dx) {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTRB(first.dx - 1.0, first.dy - 1.0, right + 1.0,
                    first.dy + _tall(runs[i]) + 1.0),
                const Radius.circular(4.0)),
            Paint()..color = _greenBg.withValues(alpha: 0.15 * (1.0 - shut)));
      }
      i = k - 1;
    }
    for (var i = 0; i < runs.length; i++) {
      final r = runs[i];
      final h = r.tp.height;
      switch (r.kind) {
        case 0:
          final p = Offset.lerp(Offset.lerp(r.a, r.m, open), r.f, shut)!;
          _text(canvas, r, p, ink, 1.0);
        case -1:
          // ลบอย่างเดียว = แดง · มีคำใหม่มาแทน = เทา
          final swapped = _swapped(i);
          final to = swapped ? _grey : _red;
          final p = Offset.lerp(r.a, r.m, open)!;
          final a =
              1.0 - Curves.easeOut.transform((shut * 1.8).clamp(0.0, 1.0));
          if (a <= 0.0 || r.text.trim().isEmpty) continue;
          final box = Rect.fromLTWH(p.dx, p.dy - 1.0, r.width, _tall(r) + 2.0);
          if (!swapped) {
            canvas.drawRRect(
                RRect.fromRectAndRadius(box, const Radius.circular(4.0)),
                Paint()..color = _red.withValues(alpha: 0.12 * strike * a));
          }
          _text(canvas, r, p, Color.lerp(ink, to, strike)!, a);
          final y = p.dy + _tall(r) * 0.58;
          canvas.drawLine(
              Offset(p.dx, y),
              Offset(p.dx + r.width * strike, y),
              Paint()
                ..strokeWidth = math.max(1.4, h * 0.055)
                ..strokeCap = StrokeCap.round
                ..color = to.withValues(alpha: a));
        default:
          final e = _rise(r);
          if (e <= 0.0) continue;
          final p = Offset.lerp(r.m, r.f, shut)!;
          _text(canvas, r, p + Offset(0.0, 7.0 * (1.0 - e)),
              Color.lerp(_green, ink, shut)!, e);
      }
    }
  }

  /// คำเพิ่มขึ้นมาแล้วแค่ไหน 0–1 (ไล่ทีละตัวจากซ้าย)
  double _rise(_Run r) {
    if (calm) return 1.0;
    final from = 130.0 + insMs * r.order / plan.inserted;
    return Curves.easeOutCubic.transform(((ms - from) / 240.0).clamp(0.0, 1.0));
  }

  /// คำที่ลบมีคำใหม่มาแทนที่เดียวกัน (ข้ามช่องว่าง)
  bool _swapped(int i) {
    for (var k = i + 1; k < plan.runs.length; k++) {
      if (plan.runs[k].kind != -1) return plan.runs[k].kind == 1;
    }
    return false;
  }

  double _tall(_Run r) => math.min(plan.line, r.tp.height);

  void _text(Canvas canvas, _Run r, Offset p, Color color, double alpha) {
    if (r.text.trim().isEmpty) return;
    final c = color.withValues(alpha: color.a * alpha);
    final now = (r.tp.text! as TextSpan).style!.color;
    if (now != c) {
      r.tp
        ..text = TextSpan(text: r.text, style: plan.style.copyWith(color: c))
        ..layout();
    }
    r.tp.paint(canvas, p - Offset(0.0, r.lead));
  }

  @override
  bool shouldRepaint(_DiffPainter old) =>
      old.ms != ms || old.plan != plan || old.shut != shut;
}
