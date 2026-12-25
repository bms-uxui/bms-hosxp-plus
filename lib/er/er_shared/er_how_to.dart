/// ปุ่ม "ดูวิธีใช้" พร้อม tooltip สาธิต ใช้ซ้ำได้กับทุกแถบเลื่อนของ ER
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

/// ปุ่ม "ดูวิธีใช้" พร้อม tooltip ที่เด้งออกจากปุ่ม: ชื่อ ภาพสาธิตมือลากหน้าวนไป คำแนะนำ ปุ่มปิด
/// ขึ้นเองทุกครั้งที่ปุ่มอยู่ในจอ (ผู้ใช้ 2026-12-25 "มันต้องแสดงตลอดนะ") · นิ้วอยู่บนแถบ = หลบให้เห็นคะแนน ปล่อยแล้วกลับมา
/// กด "เข้าใจแล้ว" = ปิดจนกว่าจะเปิดหน้านี้ใหม่ · กดปุ่ม = เปิดหรือปิดได้เสมอ
class ErHowToButton extends StatefulWidget {
  const ErHowToButton(
      {super.key,
      required this.text,
      required this.used,
      required this.demo,
      required this.style,
      required this.link,
      required this.child});

  /// คำแนะนำหนึ่งบรรทัด
  final String text;

  /// ภาพสาธิตกว้าง 216 · รับเวลา 0–1 ของหนึ่งรอบ
  final Widget Function(double t) demo;

  /// ฟอนต์และสีตัวหนังสือของแอป · [link] = สีปุ่ม
  final TextStyle style;
  final Color link;

  /// 1 = นิ้วอยู่บนแถบจริง
  final ValueNotifier<int> used;
  final Widget child;

  @override
  State<ErHowToButton> createState() => _ErHowToButtonState();
}

class _ErHowToButtonState extends State<ErHowToButton>
    with TickerProviderStateMixin {
  /// ขอบล่างของ tooltip ต่ำกว่าขอบล่างปุ่มเท่านี้ (ระยะถึงแถบ)
  static const double _drop = 28.0;
  final _link = LayerLink();
  final _portal = OverlayPortalController();
  // สร้างใน initState เท่านั้น: ถ้ารอสร้างตอนใช้ครั้งแรก แล้วหน้าถูกปิดก่อนที่ tooltip จะเคยขึ้น
  // dispose จะเป็นคนสร้าง แล้วหน้าพังเป็นจอแดง (เจอจริง 2026-12-25)
  late final AnimationController _in, _loop;
  ScrollPosition? _scroll;
  Timer? _wait;
  bool _on = false, _closed = false;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 4600));
    _in = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 280),
        reverseDuration: const Duration(milliseconds: 140))
      ..addStatusListener((s) {
        if (s == AnimationStatus.dismissed && _portal.isShowing) {
          _portal.hide();
          _loop.stop();
        }
      });
    widget.used.addListener(_touch);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = Scrollable.maybeOf(context)?.position;
    if (p != _scroll) {
      _scroll?.removeListener(_look);
      _scroll = p?..addListener(_look);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  // หน้ากำลังถูกถอดหรือย้าย (สลับเมนูย่อย): เลิกฟังการเลื่อนทันที ไม่ไปถามตำแหน่งของชิ้นที่ไม่อยู่บนจอแล้ว
  bool _live = true;

  @override
  void deactivate() {
    _live = false;
    _scroll?.removeListener(_look);
    _scroll = null;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _live = true;
  }

  @override
  void dispose() {
    widget.used.removeListener(_touch);
    _scroll?.removeListener(_look);
    _wait?.cancel();
    _in.dispose();
    _loop.dispose();
    super.dispose();
  }

  /// จับแถบ = หลบทันที · ปล่อยแล้วรอเลขคะแนนหายก่อนค่อยกลับมา
  void _touch() {
    _wait?.cancel();
    _wait = null;
    if (widget.used.value > 0) {
      _set(false);
    } else {
      _look(after: 1300);
    }
  }

  void _done() {
    _closed = true;
    _wait?.cancel();
    _wait = null;
    _set(false);
  }

  void _tap() {
    HapticFeedback.selectionClick();
    if (_on) return _done();
    _closed = false;
    _set(true);
  }

  /// ปุ่มอยู่ในจอ = ขึ้น (รอให้หยุดเลื่อนครู่หนึ่ง) · พ้นจอ = หลบทันที
  void _look({int after = 500}) {
    if (!mounted || !_live) return;
    final b = context.findRenderObject();
    if (b is! RenderBox || !b.attached || !b.hasSize) return;
    final y = b.localToGlobal(Offset.zero).dy;
    final fit = y > 240.0 &&
        y + b.size.height < MediaQuery.sizeOf(context).height - 60.0;
    if (!fit) {
      _wait?.cancel();
      _wait = null;
      _set(false);
    } else if (!_on && _wait == null && !_closed && widget.used.value == 0) {
      _wait = Timer(Duration(milliseconds: after), () {
        _wait = null;
        if (mounted && _live) _set(true);
      });
    }
  }

  void _set(bool v) {
    if (!mounted || v == _on) return;
    _on = v;
    if (v) {
      _portal.show();
      _in.forward();
      if (MediaQuery.disableAnimationsOf(context)) {
        _loop.value = 0.5;
      } else {
        _loop.repeat();
      }
    } else {
      _in.reverse();
    }
  }

  @override
  Widget build(BuildContext context) => CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: (_) => Positioned(
            left: 0.0,
            top: 0.0,
            child: CompositedTransformFollower(
              link: _link,
              showWhenUnlinked: false,
              // ซ้ายของปุ่ม ขอบล่างจบก่อนถึงแถบ สูงขึ้นไปด้านบน
              targetAnchor: Alignment.bottomLeft,
              followerAnchor: Alignment.bottomRight,
              offset: const Offset(-4.0, _drop),
              child: AnimatedBuilder(
                animation: _in,
                // โผล่ออกมาจากปุ่ม (จุดหมุนอยู่ที่ปลายลูกศร)
                builder: (_, c) => Opacity(
                  opacity: _in.value,
                  child: Transform.scale(
                    scale: 0.7 + 0.3 * Curves.easeOutBack.transform(_in.value),
                    alignment: const Alignment(1.0, 0.45),
                    child: c,
                  ),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: CustomPaint(
                    painter: const _TipPainter(fromBottom: _drop + 20.0),
                    child: Padding(
                      // ขวาเผื่อความยาวลูกศร 8
                      padding:
                          const EdgeInsets.fromLTRB(12.0, 10.0, 20.0, 12.0),
                      child: SizedBox(
                        width: 216.0,
                        // เรียงลงมา: ชื่อ → ภาพสาธิต → คำแนะนำ → ปุ่ม (ผู้ใช้ 2026-12-25)
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('วิธีใช้',
                                  style: widget.style.copyWith(
                                      fontSize: 15.0,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6.0),
                              Container(
                                decoration: BoxDecoration(
                                    color: const Color(0xFFE6EDF8),
                                    borderRadius: BorderRadius.circular(12.0)),
                                child: AnimatedBuilder(
                                    animation: _loop,
                                    builder: (_, __) =>
                                        widget.demo(_loop.value)),
                              ),
                              const SizedBox(height: 8.0),
                              Text(widget.text,
                                  style: widget.style.copyWith(
                                      fontSize: 14.0,
                                      fontWeight: FontWeight.w500)),
                              const SizedBox(height: 8.0),
                              _Tap(
                                onTap: _done,
                                child: Container(
                                  height: 40.0,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                      color: const Color(0xFFE6EDF8),
                                      borderRadius:
                                          BorderRadius.circular(12.0)),
                                  child: Text('เข้าใจแล้ว',
                                      style: widget.style.copyWith(
                                          fontSize: 14.0,
                                          color: widget.link,
                                          fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          child: _Tap(onTap: _tap, child: widget.child),
        ),
      );
}

/// พื้น tooltip ขาว เส้นขอบบาง ไม่มีเงา (ผู้ใช้ 2026-12-25) · ลูกศรชี้ขวาหาปุ่ม
class _TipPainter extends CustomPainter {
  const _TipPainter({required this.fromBottom});

  /// ความสูงปลายลูกศรจากขอบล่าง
  final double fromBottom;

  @override
  void paint(Canvas canvas, Size size) {
    const tail = 8.0;
    final b = size.width - tail, y = size.height - fromBottom;
    final path = Path.combine(
        PathOperation.union,
        Path()
          ..addRRect(RRect.fromLTRBR(
              0.0, 0.0, b, size.height, const Radius.circular(18.0))),
        Path()
          ..moveTo(b - 1.0, y - 9.0)
          ..lineTo(b - 1.0, y + 9.0)
          ..lineTo(b + tail - 1.5, y + 1.5)
          ..quadraticBezierTo(b + tail, y, b + tail - 1.5, y - 1.5)
          ..close());
    canvas
      ..drawPath(path, Paint()..color = Colors.white)
      ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..color = const Color(0xFFC3CBD8));
  }

  @override
  bool shouldRepaint(_TipPainter old) => false;
}

/// แตะแล้วยุบเล็กน้อย
class _Tap extends StatefulWidget {
  const _Tap({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Tap> createState() => _TapState();
}

class _TapState extends State<_Tap> {
  bool _down = false;

  void _set(bool v) => mounted ? setState(() => _down = v) : null;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(
            scale: _down ? 0.96 : 1.0,
            duration: const Duration(milliseconds: 90),
            child: widget.child),
      );
}
