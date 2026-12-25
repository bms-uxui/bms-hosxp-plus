/// ปุ่มลัด "ปกติทุกค่า" ของการ์ด GCS · วัตถุเดียวสองสภาพ
///
/// ยังไม่เลือก = ปุ่มเขียวมีช่องติ๊กว่าง · เลือกแล้ว = ป้ายขาวบอกค่าที่เลือกอยู่
/// กดแล้วสีเขียวทั้งปุ่มหดเข้าไปเป็นช่องที่ถูกติ๊ก เผยค่าออกมาจากข้างหลัง (จังหวะเดียว 350 ms)
/// ยกเลิก = เล่นย้อนกลับ
library;

import 'package:flutter/material.dart';

class ErGcsQuick extends StatefulWidget {
  const ErGcsQuick(
      {super.key,
      required this.on,
      required this.values,
      required this.onTap,
      required this.text,
      required this.number,
      required this.ink,
      required this.link});
  final bool on;

  /// ค่าที่เลือกอยู่ (ใช้เมื่อ [on])
  final List<String> values;
  final VoidCallback onTap;

  /// ฟอนต์ของแอป: ข้อความ และตัวเลข
  final TextStyle text, number;
  final Color ink, link;

  @override
  State<ErGcsQuick> createState() => _ErGcsQuickState();
}

class _ErGcsQuickState extends State<ErGcsQuick>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      value: widget.on ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 350),
      reverseDuration: const Duration(milliseconds: 260));
  // ค่าล่าสุดที่โชว์ ใช้ต่อระหว่างเล่นย้อนกลับ
  late List<String> _values = widget.values;
  bool _down = false;

  @override
  void didUpdateWidget(ErGcsQuick old) {
    super.didUpdateWidget(old);
    if (widget.on) _values = widget.values;
    if (old.on == widget.on) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = widget.on ? 1.0 : 0.0;
    } else {
      widget.on ? _c.forward() : _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    TextPainter tp(String s, TextStyle st) => TextPainter(
        text: TextSpan(text: s, style: st),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1)
      ..layout();
    final bold =
        widget.text.copyWith(fontSize: 15.0, fontWeight: FontWeight.w700);
    final p = _QuickPainter(
      c: _c,
      ask: tp('ปกติทุกค่า', bold.copyWith(color: Colors.white)),
      done: tp('ปกติทุกค่า', bold.copyWith(color: widget.ink)),
      values: [
        for (final v in _values)
          tp(
              v,
              widget.number.copyWith(
                  fontSize: 15.0,
                  fontWeight: FontWeight.w700,
                  color: _QuickPainter.green))
      ],
      undo: tp(
          'ยกเลิก',
          widget.text.copyWith(
              fontSize: 14.0, fontWeight: FontWeight.w600, color: widget.link)),
    );
    Widget area(double left, double? width, {double? right}) => Positioned(
          left: width == null ? left : (right == null ? left : null),
          right: right ?? (width == null ? 0.0 : null),
          width: width,
          top: 0.0,
          bottom: 0.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _down = true),
            onTapUp: (_) => setState(() => _down = false),
            onTapCancel: () => setState(() => _down = false),
            onTap: widget.onTap,
          ),
        );
    return Semantics(
      button: true,
      checked: widget.on,
      label: 'ปกติทุกค่า',
      child: AnimatedScale(
        scale: _down ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 90),
        // ขนาดคงที่เท่าตอนเลือกแล้ว: ขยับ = วาดใหม่อย่างเดียว ไม่จัดหน้าใหม่
        child: RepaintBoundary(
          child: CustomPaint(
            painter: p,
            child: SizedBox(
              width: p.w1,
              height: _QuickPainter.h,
              child: Stack(children: [
                // เลือกแล้ว: แตะที่ช่องหรือชื่อ = เอาติ๊กออก · แตะที่ค่า = ไม่มีผล
                if (!widget.on)
                  area(0.0, p.w0)
                else ...[
                  area(0.0, p.leftHit),
                  area(0.0, p.undoHit, right: 0.0),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickPainter extends CustomPainter {
  _QuickPainter(
      {required this.c,
      required this.ask,
      required this.done,
      required this.values,
      required this.undo})
      : super(repaint: c);
  final Animation<double> c;
  final TextPainter ask, done, undo;
  final List<TextPainter> values;

  static const Color green = Color(0xFF01863A);

  /// ออกตัวทันที แล้วค่อย ๆ นุ่มจนหยุด ใช้โค้งเดียวกันทั้งขอบปุ่มและสีเขียว
  static const Curve _soft = Cubic(0.25, 0.1, 0.1, 1.0);
  static const double h = 46.0, _x = 48.0, _gap = 10.0;
  static const Rect _box = Rect.fromLTWH(18.0, 13.0, 20.0, 20.0);

  static double _in(double t, double a, double b, [Curve k = Curves.linear]) =>
      k.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  double get w0 => _x + ask.width + 20.0;
  double get _line =>
      _x + done.width + values.fold(0.0, (s, v) => s + _gap + v.width) + 14.0;
  double get undoHit => 14.0 + undo.width + 18.0;
  double get leftHit => _x + done.width + 5.0;
  double get w1 => _line + 1.0 + undoHit;
  double widthAt(double t) => w0 + (w1 - w0) * _in(t, 0.0, 1.0, _soft);

  @override
  void paint(Canvas canvas, Size size) {
    final t = c.value, w = widthAt(t);
    final pill = RRect.fromLTRBR(
        0.25, 0.25, w - 0.25, h - 0.25, const Radius.circular(h / 2));
    void write(TextPainter p, double x, [double a = 1.0]) {
      if (a <= 0.0) return;
      final at = Offset(x, (h - p.height) / 2);
      if (a < 1.0) {
        canvas.saveLayer((at & p.size).inflate(4.0),
            Paint()..color = Colors.black.withValues(alpha: a));
      }
      p.paint(canvas, at);
      if (a < 1.0) canvas.restore();
    }

    if (t > 0.0) {
      canvas.save();
      canvas.clipRRect(pill);
      canvas.drawRRect(pill, Paint()..color = Colors.white);
      write(done, _x);
      var x = _x + done.width;
      for (var i = 0; i < values.length; i++) {
        final a = 0.22 + 0.11 * i;
        final e = _in(t, a, a + 0.42, Curves.easeOutCubic);
        write(values[i], x + _gap - 12.0 * (1.0 - e), e);
        x += _gap + values[i].width;
      }
      final e = _in(t, 0.6, 1.0, Curves.easeOut);
      canvas.drawRect(Rect.fromLTWH(_line, 13.0, 1.0, 20.0),
          Paint()..color = const Color(0xFFDADCE0).withValues(alpha: e));
      write(undo, _line + 1.0 + 14.0, e);
      canvas.restore();
      canvas.drawRRect(
          pill,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.5
            ..color = const Color(0xFFDADCE0));
    }

    // สีเขียว: กวาดเข้าจากขวา พร้อมยุบบนล่างลงเป็นช่องติ๊ก
    final ex = _in(t, 0.0, 0.9, _soft);
    final ey = _in(t, 0.08, 1.0, _soft);
    double mix(double a, double b, double e) => a + (b - a) * e;
    final fill = RRect.fromLTRBR(
        mix(0.0, _box.left, ey),
        mix(0.0, _box.top, ey),
        mix(w0, _box.right, ex),
        mix(h, _box.bottom, ey),
        Radius.circular(mix(h / 2, 4.5, ey)));
    canvas.save();
    canvas.clipRRect(fill);
    canvas.drawRRect(fill, Paint()..color = green);
    write(ask, _x);
    canvas.restore();

    // ช่องว่าง → เครื่องหมายถูกที่ลากตามเส้น
    final open = 1.0 - _in(t, 0.0, 0.3);
    if (open > 0.0) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              _box.deflate(2.0), const Radius.circular(3.0)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = Colors.white.withValues(alpha: open));
    }
    final tick = _in(t, 0.25, 0.8, Curves.easeOutCubic);
    if (tick > 0.0) {
      const a = Offset(22.6, 23.4),
          b = Offset(26.4, 27.2),
          d = Offset(33.6, 19.2);
      final l1 = (b - a).distance, l2 = (d - b).distance, s = tick * (l1 + l2);
      final path = Path()..moveTo(a.dx, a.dy);
      final m = Offset.lerp(a, b, (s / l1).clamp(0.0, 1.0))!;
      path.lineTo(m.dx, m.dy);
      if (s > l1) {
        final n = Offset.lerp(b, d, (s - l1) / l2)!;
        path.lineTo(n.dx, n.dy);
      }
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_QuickPainter old) => true;
}
