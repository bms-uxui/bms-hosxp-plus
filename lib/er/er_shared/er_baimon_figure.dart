/// ใบหม่อนเต็มตัว (Figma 1899:68 idle · 1908:2 ท่าคิด) สลับท่าแบบหันหน้าไปจริง ไม่เฟดภาพซ้อน
/// (ผู้ใช้ 2026-12-22 "onChange motion จาก idle เป็น thinking มันไม่เนียนเลย")
///
/// สองท่าเป็นภาพคนละชุด (ท่าคิดมีแสงเงา หมวกหนา) เฟดทับกันแล้วเห็นตาซ้อน จึงต่อกันสามจังหวะ:
/// 1) เร่งท่าเดิมกลับมาท่าตรง 2) ดัดภาพทั้งสองตามตาข่ายจุดเดียวกัน (ตา หมวก ใบไม้ ผม เลื่อนไปด้วยกัน)
/// พร้อมไล่สีจากภาพหนึ่งไปอีกภาพ 3) เล่นท่าใหม่ต่อจากท่าตรง
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// ช่องของ sprite (px) · ทั้งสองแผ่น 10 ช่องต่อแถว 20 เฟรมต่อวินาที
const double _cw = 225.0, _ch = 450.0, _fps = 20.0;
const int _cols = 10, _idleN = 40, _thinkN = 68;

/// ตาข่ายช่องละ 15 px (16 คอลัมน์ x 15 แถวบน) ระยะเลื่อนของท่าตรง idle → ท่าตรงของท่าคิด
/// คู่ (dx, dy) หน่วย 0.1 px · ต่ำกว่าอกลงไปไม่ขยับ
const int _gx = 16, _gy = 15;
const double _gs = 15.0;
const List<int> _shift = [
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  27,
  19,
  24,
  29,
  13,
  30,
  9,
  8,
  -3,
  -16,
  -48,
  -8,
  -48,
  -3,
  -52,
  -12,
  -72,
  -25,
  -97,
  -30,
  -119,
  -27,
  -125,
  -13,
  -105,
  -2,
  -68,
  4,
  0,
  0,
  0,
  0,
  52,
  27,
  42,
  45,
  3,
  63,
  -12,
  42,
  27,
  -27,
  -26,
  -20,
  -60,
  -5,
  -74,
  -4,
  -80,
  -15,
  -103,
  -28,
  -139,
  -26,
  -154,
  -7,
  -131,
  5,
  -90,
  11,
  0,
  0,
  0,
  0,
  71,
  29,
  64,
  49,
  0,
  84,
  -78,
  108,
  -13,
  25,
  -7,
  -3,
  -36,
  3,
  -65,
  -1,
  -73,
  -17,
  -86,
  -35,
  -136,
  -39,
  -155,
  -14,
  -133,
  7,
  -95,
  16,
  0,
  0,
  0,
  0,
  68,
  25,
  57,
  42,
  7,
  65,
  -40,
  73,
  -21,
  46,
  7,
  23,
  11,
  22,
  36,
  14,
  48,
  -7,
  -28,
  -44,
  -105,
  -61,
  -120,
  -20,
  -109,
  9,
  -83,
  19,
  0,
  0,
  0,
  0,
  45,
  19,
  29,
  31,
  1,
  41,
  -15,
  36,
  -7,
  42,
  13,
  50,
  49,
  40,
  97,
  22,
  102,
  -3,
  43,
  -32,
  -26,
  -34,
  -56,
  5,
  -75,
  16,
  -63,
  19,
  0,
  0,
  0,
  0,
  16,
  11,
  -1,
  21,
  -19,
  38,
  -22,
  52,
  -5,
  60,
  30,
  59,
  85,
  39,
  127,
  18,
  129,
  -3,
  93,
  -16,
  38,
  -8,
  -28,
  6,
  -62,
  10,
  -49,
  12,
  0,
  0,
  0,
  0,
  -8,
  1,
  -25,
  8,
  -39,
  37,
  -37,
  82,
  5,
  79,
  70,
  49,
  119,
  22,
  139,
  1,
  126,
  -14,
  91,
  -20,
  41,
  -11,
  -27,
  -2,
  -63,
  -1,
  -42,
  1,
  0,
  0,
  0,
  0,
  -23,
  -9,
  -36,
  -9,
  -38,
  13,
  -20,
  54,
  27,
  54,
  88,
  23,
  130,
  3,
  151,
  1,
  131,
  -11,
  96,
  -16,
  46,
  -10,
  -26,
  -1,
  -59,
  -6,
  -46,
  -11,
  0,
  0,
  0,
  0,
  -27,
  -11,
  -31,
  -13,
  -20,
  -2,
  10,
  15,
  48,
  17,
  66,
  -2,
  107,
  -9,
  149,
  0,
  143,
  -4,
  110,
  -20,
  66,
  -19,
  -19,
  -3,
  -64,
  -16,
  -60,
  -27,
  0,
  0,
  0,
  0,
  -25,
  -7,
  -23,
  -6,
  -7,
  -5,
  25,
  -2,
  58,
  5,
  75,
  5,
  99,
  0,
  131,
  10,
  124,
  3,
  86,
  -15,
  37,
  -10,
  -27,
  -4,
  -74,
  -31,
  -72,
  -40,
  0,
  0,
  0,
  0,
  -21,
  -1,
  -20,
  1,
  -9,
  0,
  9,
  3,
  35,
  15,
  66,
  17,
  65,
  6,
  83,
  10,
  65,
  5,
  21,
  2,
  -18,
  10,
  -51,
  -12,
  -74,
  -38,
  -64,
  -38,
  0,
  0,
  0,
  0,
  -16,
  0,
  -16,
  1,
  -17,
  1,
  -24,
  4,
  -23,
  10,
  6,
  8,
  2,
  0,
  22,
  4,
  10,
  2,
  -7,
  1,
  -10,
  -6,
  -31,
  -10,
  -51,
  -27,
  -39,
  -22,
  0,
  0,
  0,
  0,
  -10,
  0,
  -13,
  0,
  -22,
  0,
  -47,
  1,
  -76,
  2,
  -43,
  0,
  -6,
  -2,
  6,
  0,
  8,
  1,
  5,
  -7,
  11,
  -24,
  -1,
  1,
  -19,
  -5,
  -15,
  -4,
  0,
  0,
  0,
  0,
  -6,
  0,
  -10,
  0,
  -18,
  -1,
  -29,
  0,
  -30,
  0,
  -20,
  -1,
  -8,
  -1,
  0,
  0,
  2,
  -1,
  4,
  -6,
  2,
  -4,
  -2,
  5,
  -7,
  5,
  -6,
  3,
  0,
  0,
];

class ErBaimonFigure extends StatefulWidget {
  const ErBaimonFigure({super.key, this.height = 180.0, this.thinking = false});
  final double height;
  final bool thinking;
  @override
  State<ErBaimonFigure> createState() => _ErBaimonFigureState();
}

class _ErBaimonFigureState extends State<ErBaimonFigure>
    with SingleTickerProviderStateMixin {
  static const _idleAsset =
      AssetImage('assets/images/er_baitoey_idle_body.png');
  static const _thinkAsset =
      AssetImage('assets/images/er_baitoey_think_body.png');

  final _pose = _Pose();
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  final List<(ImageStream, ImageStreamListener)> _streams = [];

  @override
  void initState() {
    super.initState();
    _pose.m = widget.thinking ? 1.0 : 0.0;
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streams.isNotEmpty) return;
    void load(AssetImage a, void Function(ui.Image) put) {
      final s = a.resolve(createLocalImageConfiguration(context));
      final l = ImageStreamListener((info, _) {
        put(info.image);
        _pose.changed();
      });
      s.addListener(l);
      _streams.add((s, l));
    }

    load(_idleAsset, (i) => _pose.idle = i);
    load(_thinkAsset, (i) => _pose.think = i);
  }

  @override
  void dispose() {
    _ticker.dispose();
    for (final (s, l) in _streams) {
      s.removeListener(l);
    }
    _pose.dispose();
    super.dispose();
  }

  void _tick(Duration t) {
    final dt = ((t - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = t;
    _pose.step(dt, widget.thinking);
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size(widget.height / 2.0, widget.height),
          painter: _BaimonPainter(_pose),
        ),
      );
}

/// ท่าปัจจุบัน: เฟรมของแต่ละแผ่น + ช่วงเชื่อม m (0 = idle · 1 = คิด)
class _Pose extends ChangeNotifier {
  ui.Image? idle, think;
  double fi = 0.0, ft = 0.0, m = 0.0;

  /// เวลาของช่วงเชื่อม (วินาที) · ความเร็วตอนเร่งกลับมาท่าตรง (เท่า)
  static const double _morph = 0.32, _rush = 3.0;

  void changed() => notifyListeners();

  void step(double dt, bool toThink) {
    if (idle == null || think == null) return;
    final was = (fi.floor(), ft.floor(), m);
    if (toThink) {
      if (m >= 1.0) {
        ft = (ft + dt * _fps) % _thinkN;
      } else if (m > 0.0 || _idleHome(dt)) {
        m = (m + dt / _morph).clamp(0.0, 1.0);
        fi = ft = 0.0;
      }
    } else {
      if (m <= 0.0) {
        fi = (fi + dt * _fps) % _idleN;
      } else if (m < 1.0 || _thinkHome(dt)) {
        m = (m - dt / _morph).clamp(0.0, 1.0);
        fi = ft = 0.0;
      }
    }
    // วาดใหม่เฉพาะตอนภาพเปลี่ยน (20 ครั้งต่อวินาที · ช่วงเชื่อมทุกเฟรม)
    if (was != (fi.floor(), ft.floor(), m)) notifyListeners();
  }

  /// idle: เฟรม 38-39 และ 0-3 คือท่าตรง · เดินต่อไปข้างหน้าหรือถอยกลับ แล้วแต่ทางไหนใกล้
  bool _idleHome(double dt) {
    if (fi < 4.0 || fi >= 38.0) return true;
    fi += (fi < 20.0 ? -1.0 : 1.0) * dt * _fps * _rush;
    return false;
  }

  /// ท่าคิด: เฟรม 63-67 และ 0-3 คือท่าตรง · 13-17 และ 32-50 เป็นภาพนิ่ง ข้ามได้ไม่กระตุก
  bool _thinkHome(double dt) {
    if (ft < 4.0 || ft >= 63.0) return true;
    if (ft > 13.0 && ft < 18.0) ft = 13.0;
    if (ft >= 32.0 && ft < 50.0) ft = 50.0;
    ft += (ft < 23.0 ? -1.0 : 1.0) * dt * _fps * _rush;
    return false;
  }
}

class _BaimonPainter extends CustomPainter {
  _BaimonPainter(this.pose) : super(repaint: pose);
  final _Pose pose;

  static const Rect _cell = Rect.fromLTWH(0.0, 0.0, _cw, _ch);
  static final Uint16List _tris = () {
    // แถวสุดท้าย (_gy) = ขอบล่างของภาพ
    final out = <int>[];
    for (var y = 0; y < _gy; y++) {
      for (var x = 0; x < _gx - 1; x++) {
        final a = y * _gx + x;
        out.addAll([a, a + 1, a + _gx, a + 1, a + _gx + 1, a + _gx]);
      }
    }
    return Uint16List.fromList(out);
  }();

  /// จุดตาข่ายที่เลื่อนไป [t] ของระยะทั้งหมด
  static Float32List _grid(double t) {
    final out = Float32List((_gy + 1) * _gx * 2);
    var n = 0;
    for (var y = 0; y <= _gy; y++) {
      for (var x = 0; x < _gx; x++) {
        final move = y < _gy;
        out[n] = x * _gs + (move ? _shift[n] * 0.1 * t : 0.0);
        out[n + 1] =
            (move ? y * _gs : _ch) + (move ? _shift[n + 1] * 0.1 * t : 0.0);
        n += 2;
      }
    }
    return out;
  }

  static final Float32List _at0 = _grid(0.0), _at1 = _grid(1.0);

  void _frame(Canvas c, ui.Image img, double f) {
    final i = f.floor();
    c.drawImageRect(
        img,
        Rect.fromLTWH(i % _cols * _cw, i ~/ _cols * _ch, _cw, _ch),
        _cell,
        Paint()..filterQuality = FilterQuality.medium);
  }

  void _mesh(Canvas c, ui.Image img, Float32List tex, Float32List pos,
      double alpha, BlendMode mode) {
    c.saveLayer(
        _cell,
        Paint()
          ..blendMode = mode
          ..color = Color.fromRGBO(0, 0, 0, alpha));
    final v = ui.Vertices.raw(VertexMode.triangles, pos,
        textureCoordinates: tex, indices: _tris);
    c.drawVertices(
        v,
        BlendMode.src,
        Paint()
          ..shader = ui.ImageShader(
              img, TileMode.clamp, TileMode.clamp, Matrix4.identity().storage,
              filterQuality: FilterQuality.medium));
    v.dispose();
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final a = pose.idle, b = pose.think;
    if (a == null || b == null) return;
    canvas.save();
    canvas.scale(size.width / _cw, size.height / _ch);
    canvas.clipRect(_cell);
    if (pose.m <= 0.0) {
      _frame(canvas, a, pose.fi);
    } else if (pose.m >= 1.0) {
      _frame(canvas, b, pose.ft);
    } else {
      final e = Curves.easeInOut.transform(pose.m);
      final pos = _grid(e);
      // บวกสองภาพตามสัดส่วน = ไม่มีจังหวะโปร่งกลางทาง
      canvas.saveLayer(_cell, Paint());
      _mesh(canvas, a, _at0, pos, 1.0 - e, BlendMode.srcOver);
      _mesh(canvas, b, _at1, pos, e, BlendMode.plus);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BaimonPainter old) => old.pose != pose;
}
