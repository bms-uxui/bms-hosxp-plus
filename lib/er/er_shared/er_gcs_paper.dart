/// ใบประเมิน GCS + แว่นขยาย (ภาพจาก Figma 2086:537): หนึ่งคำถาม = กระดาษหนึ่งแผ่น
///
/// พัก = ท่าหยิบกระดาษจาก Figma วนต่อเนื่อง (ใบบนยก ขอบโค้ง แว่นไล่อ่าน) เฉพาะตอนอยู่ในจอ
/// เปลี่ยนข้อ = แผ่นบนถูกเปิดจากมุมล่างขวา ข้ามขอบบนไปวางด้านหลัง · ย้อนข้อ = พลิกกลับมาทับ
///
/// ท่าพลิกเรียบ จังหวะเดียว: พับที่ขอบบน โค้งเท่ากันทั้งแผ่น ไม่สะบัด วางแล้วตรงแนวเดิม
/// (ผู้ใช้ 2026-12-25 "พลิกสมจริงเกินไป": เดิมจำลองฟิสิกส์ของกระดาษ)
/// คำนวณไว้ล่วงหน้าใน assets/images/er_gcs_flip.bin: int16 จำนวนเฟรม แถว คอลัมน์
/// แล้วตามด้วย x y z ของทุกจุด × 8000
/// (x = ขวาง y = ห่างจากขอบบน z = สูงจากโต๊ะ หน่วย = ความยาวกระดาษ)
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// เนื้อหาหนึ่งแผ่น · [dots] = สีของตัวเลือกเรียงจากบน · [sel] = บรรทัดที่เลือก (-1 = ยังไม่ตอบ)
class ErGcsPage {
  const ErGcsPage(
      {required this.head,
      required this.sub,
      required this.dots,
      this.headColor = const Color(0xFF41434B),
      this.sel = -1});
  final String head, sub;
  final Color headColor;
  final List<Color> dots;
  final int sel;

  bool same(ErGcsPage o) =>
      o.head == head &&
      o.sub == sub &&
      o.headColor == headColor &&
      o.sel == sel &&
      o.dots.length == dots.length;
}

class ErGcsPaper extends StatefulWidget {
  const ErGcsPaper(
      {super.key,
      required this.pages,
      required this.at,
      required this.size,
      required this.text});
  final List<ErGcsPage> pages;
  final int at;
  final double size;

  /// ฟอนต์ของแอป (ขนาดและสีตั้งในกระดาษเอง)
  final TextStyle text;

  @override
  State<ErGcsPaper> createState() => _ErGcsPaperState();
}

class _ErGcsPaperState extends State<ErGcsPaper> with TickerProviderStateMixin {
  static const Duration _flipT = Duration(milliseconds: 440),
      _poseT = Duration(milliseconds: 4800);

  /// ท่าพักขยับแค่นี้ของท่าใน Figma (ผู้ใช้ 2026-12-25 "ลด motion")
  static const double _calm = 0.35;
  // เวลาเดินเท่ากันตลอด จังหวะเร่ง/หน่วงอยู่ในข้อมูลท่าพลิกแล้ว
  late final AnimationController _flip =
      AnimationController(vsync: this, value: 1.0, duration: _flipT)
        ..addStatusListener((s) {
          // วางลงแล้ว เริ่มท่าพักรอบใหม่จากต้น
          if (s == AnimationStatus.completed && _pose.isAnimating) {
            _pose
              ..reset()
              ..repeat();
          }
        });
  late final AnimationController _lens = AnimationController(
      vsync: this, value: 1.0, duration: const Duration(milliseconds: 340));
  late final AnimationController _pose =
      AnimationController(vsync: this, duration: _poseT);
  late int _from = widget.at, _to = widget.at;
  late Offset _lensA = _restOf(widget.pages[widget.at]), _lensB = _lensA;
  ScrollPosition? _pos;
  final Map<int, (ErGcsPage, ui.Image)> _faces = {};
  static _Flip? _mesh;

  @override
  void initState() {
    super.initState();
    if (_mesh == null) _loadMesh();
  }

  void _loadMesh() => _Flip.load().then((m) {
        _mesh = m;
        if (mounted) setState(() {});
      });

  /// hot reload: รับท่าพลิกและจังหวะใหม่ทันที
  @override
  void reassemble() {
    super.reassemble();
    _flip.duration = _flipT;
    _pose.duration = _poseT;
    for (final f in _faces.values) {
      f.$2.dispose();
    }
    _faces.clear();
    if (_pose.isAnimating) _pose.repeat();
    _loadMesh();
  }

  Offset _restOf(ErGcsPage p) => p.sel < 0
      ? Offset.zero
      : _Sheet.flat(182.0, _Sheet.rowY(p.sel, p.dots.length)) -
          const Offset(364.0, 287.0);

  Offset get _lensNow =>
      Offset.lerp(_lensA, _lensB, Curves.easeOutCubic.transform(_lens.value))!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = Scrollable.maybeOf(context)?.position;
    if (p != _pos) {
      _pos?.removeListener(_seen);
      _pos = p?..addListener(_seen);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _seen());
  }

  @override
  void didUpdateWidget(ErGcsPaper old) {
    super.didUpdateWidget(old);
    final target = _restOf(widget.pages[widget.at]);
    if (target != _lensB) {
      _lensA = _lensNow;
      _lensB = target;
      _lens.forward(from: 0.0);
    }
    if (widget.at != _to) {
      _from = _to;
      _to = widget.at;
      _flip.forward(from: 0.0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _seen());
  }

  // หน้ากำลังถูกถอดหรือย้าย (สลับเมนูย่อย): เลิกฟังการเลื่อนทันที ไม่ไปถามตำแหน่งของชิ้นที่ไม่อยู่บนจอแล้ว
  bool _live = true;

  @override
  void deactivate() {
    _live = false;
    _pos?.removeListener(_seen);
    _pos = null;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _live = true;
  }

  @override
  void dispose() {
    _pos?.removeListener(_seen);
    _flip.dispose();
    _lens.dispose();
    _pose.dispose();
    for (final f in _faces.values) {
      f.$2.dispose();
    }
    super.dispose();
  }

  /// วนท่าพักเฉพาะตอนเห็นบนจอ (เลื่อนพ้นจอ = หยุด ไม่กินเครื่อง)
  void _seen() {
    if (!mounted || !_live) return;
    final b = context.findRenderObject();
    if (b is! RenderBox || !b.attached || !b.hasSize) return;
    final top = b.localToGlobal(Offset.zero).dy;
    final on = !MediaQuery.disableAnimationsOf(context) &&
        top < MediaQuery.sizeOf(context).height - 20.0 &&
        top + b.size.height > 100.0;
    if (on == _pose.isAnimating) return;
    on ? _pose.repeat() : _pose.stop();
  }

  /// หน้ากระดาษเป็นภาพ (ใช้ปูบนแผ่นที่โค้ง) วาดใหม่เมื่อเนื้อหาเปลี่ยน
  ui.Image _face(int i) {
    final p = widget.pages[i], had = _faces[i];
    if (had != null && had.$1.same(p)) return had.$2;
    had?.$2.dispose();
    final img = _Sheet.face(p, widget.text);
    _faces[i] = (p, img);
    return img;
  }

  // ---- ท่าจาก Figma (ไทม์ไลน์ 0–1)
  static double _key(double t, List<(double, double)> k) {
    for (var i = 1; i < k.length; i++) {
      if (t <= k[i].$1) {
        final (a, x) = k[i - 1];
        final (b, y) = k[i];
        return x + (y - x) * Curves.easeInOut.transform((t - a) / (b - a));
      }
    }
    return k.last.$2;
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.size / 512.0;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_flip, _lens, _pose]),
          builder: (context, _) {
            final f = _flip.value;
            // กำลังพลิก = ท่าพักวางลงเร็ว ๆ ก่อน ไม่แย่งกัน
            final amp =
                _calm * (f < 1.0 ? (1.0 - f * 5.0).clamp(0.0, 1.0) : 1.0);
            final t = _pose.value;
            final rot = amp *
                _key(t, const [
                  (0.0, 0.0),
                  (0.10625, 0.0),
                  (0.23125, -0.055851),
                  (0.32188, -0.069813),
                  (0.39063, -0.061087),
                  (0.55, 0.0),
                  (1.0, 0.0),
                ]);
            final up = Offset(
                    _key(t, const [
                      (0.0, 0.0),
                      (0.11563, 0.0),
                      (0.17813, -2.0),
                      (0.275, -8.0),
                      (0.32813, -10.0),
                      (0.3875, -9.0),
                      (0.47813, -3.0),
                      (0.55, 0.0),
                      (1.0, 0.0),
                    ]),
                    _key(t, const [
                      (0.0, 0.0),
                      (0.11563, 0.0),
                      (0.17813, -7.0),
                      (0.275, -29.0),
                      (0.32813, -35.0),
                      (0.3875, -32.0),
                      (0.47813, -10.0),
                      (0.55, 0.0),
                      (1.0, 0.0),
                    ])) *
                amp;
            final curl = amp *
                _key(t, const [
                  (0.0, 0.0),
                  (0.08756, 0.0),
                  (0.19369, 1.0),
                  (0.38147, 1.0),
                  (0.50603, 0.0),
                  (1.0, 0.0),
                ]);
            // แว่น: ไล่อ่านเป็นวงรี (ท่า Figma) + เลื่อนไปบรรทัดที่เลือก + ยกหลบมือที่เปิดกระดาษ
            final a = 2.0 * math.pi * t;
            final read = Offset(-68.0 + 68.0 * math.cos(a),
                    -27.0 + 27.0 * math.cos(a) - 29.0 * math.sin(a)) *
                amp;
            final hop = f < 1.0
                ? _key(
                    f, const [(0.0, 0.0), (0.2, 1.0), (0.55, 1.0), (1.0, 0.0)])
                : 0.0;
            final lens = _lensNow + read + Offset(30.0 * hop, 20.0 * hop) + up;
            Widget pic(String name, Rect r) => Positioned(
                  left: r.left * k,
                  top: r.top * k,
                  width: r.width * k,
                  height: r.height * k,
                  child: Image.asset('assets/images/$name.webp',
                      fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                );
            return Stack(clipBehavior: Clip.none, children: [
              pic('er_gcs_stack', const Rect.fromLTWH(0, 0, 512, 512)),
              Positioned.fill(
                child: CustomPaint(
                  painter: _Sheet(
                      k: k,
                      faces: [
                        for (var i = 0; i < widget.pages.length; i++) _face(i)
                      ],
                      mesh: _mesh,
                      from: _from,
                      to: _to,
                      t: f,
                      rot: rot,
                      up: up,
                      curl: curl),
                ),
              ),
              Positioned(
                left: (286.2 + lens.dx) * k,
                top: (232.4 + lens.dy) * k,
                width: 204.4 * k,
                height: 159.1 * k,
                child: Transform.rotate(
                  angle: rot + 0.0735 * math.sin(a) * amp + 0.05 * hop,
                  alignment: const Alignment(-0.2, -0.39),
                  child: Transform.scale(
                    scale: 1.0 + 0.04 * hop,
                    child: Image.asset('assets/images/er_gcs_lens.webp',
                        fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

/// จุดของกระดาษที่กำลังพลิกทุกเฟรม (คำนวณไว้ล่วงหน้า)
class _Flip {
  _Flip(this.n, this.ny, this.nx, this.data);
  final int n, ny, nx;
  final Float32List data;

  static Future<_Flip> load() async {
    final b = await rootBundle.load('assets/images/er_gcs_flip.bin');
    int at(int i) => b.getInt16(i * 2, Endian.little);
    final n = at(0), ny = at(1), nx = at(2);
    final d = Float32List(n * ny * nx * 3);
    for (var i = 0; i < d.length; i++) {
      d[i] = at(3 + i) / 8000.0;
    }
    return _Flip(n, ny, nx, d);
  }

  /// ท่าที่เวลา [t] (0 = วางราบ · 1 = พลิกไปวางหลังขอบบนแล้ว)
  Float32List at(double t) {
    final m = ny * nx * 3, x = t.clamp(0.0, 1.0) * (n - 1);
    final i = x.floor().clamp(0, n - 2), f = x - i;
    final out = Float32List(m);
    for (var j = 0; j < m; j++) {
      final a = data[i * m + j];
      out[j] = a + (data[(i + 1) * m + j] - a) * f;
    }
    return out;
  }
}

class _Sheet extends CustomPainter {
  _Sheet(
      {required this.k,
      required this.faces,
      required this.mesh,
      required this.from,
      required this.to,
      required this.t,
      required this.rot,
      required this.up,
      required this.curl});
  final double k, t, rot, curl;
  final List<ui.Image> faces;
  final _Flip? mesh;
  final int from, to;
  final Offset up;

  // ---- กระดาษ 264 × 292 วางในมุมเดียวกับภาพกองกระดาษ (มุมบนซ้าย บนขวา ล่างขวา ล่างซ้าย)
  static const double w = 264.0, h = 292.0;
  static const Offset _tl = Offset(30.0, 189.5),
      _tr = Offset(268.0, 77.5),
      _br = Offset(472.0, 305.0),
      _bl = Offset(217.0, 413.0);
  static const double _tall =
      233.0; // ความสูงแนวตั้งหนึ่งหน่วยที่เห็นในมุมมองนี้

  /// แนวขวางของกระดาษที่ระยะ [y] จากขอบบน (0–1) · ใกล้คนดูกว้างกว่าเล็กน้อย
  static Offset _across(double y) =>
      Offset.lerp(_tr - _tl, _br - _bl, y.clamp(-0.6, 1.0))!;

  /// จุดบนกระดาษที่วางราบ → จุดในภาพ 512
  static Offset flat(double x, double y) {
    final v = y / h;
    return Offset.lerp(_tl, _bl, v)! + _across(v) * (x / w);
  }

  static double rowY(int i, int n) =>
      126.0 + i * math.min(27.0, 138.0 / (n - 1));

  // ---- ผืนภาพ: ซ้าย = หน้ากระดาษ · แถบขวา = สีหลังกระดาษ
  static const double _px = 2.6;

  static ui.Image face(ErGcsPage p, TextStyle text) {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec)..scale(_px);
    c.drawRect(const Rect.fromLTWH(w + 2.0, 0.0, 30.0, h),
        Paint()..color = const Color(0xFFEAF0FA));
    c.save();
    c.clipRect(const Rect.fromLTWH(0.0, 0.0, w, h));
    _content(c, p, text);
    c.restore();
    final pic = rec.endRecording();
    final img = pic.toImageSync(((w + 32.0) * _px).ceil(), (h * _px).ceil());
    pic.dispose();
    return img;
  }

  static void _content(Canvas c, ErGcsPage p, TextStyle text) {
    // ขาวล้วน + ขอบบาง: วางบนหัวการ์ดสีอ่อนแล้วยังเห็นขอบกระดาษ
    c.drawRect(const Rect.fromLTWH(0, 0, w, h),
        Paint()..color = const Color(0xFFFFFFFF));
    c.drawRect(
        const Rect.fromLTWH(1.0, 1.0, w - 2.0, h - 2.0),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = const Color(0xFFCBD8EE));
    void write(String s, double size, Color col, Offset at, FontWeight fw) {
      final tp = TextPainter(
          text: TextSpan(
              text: s,
              style: text.copyWith(
                  fontSize: size, color: col, fontWeight: fw, height: 1.1)),
          textDirection: TextDirection.ltr,
          maxLines: 1)
        ..layout();
      tp.paint(c, at);
      tp.dispose();
    }

    write(p.head, 48.0, p.headColor, const Offset(32.0, 18.0), FontWeight.w800);
    write(p.sub, 14.5, const Color(0xFF3A3F4A), const Offset(34.0, 74.0),
        FontWeight.w600);
    // รูปผู้ป่วยมุมขวา
    const o = Offset(222.0, 46.0);
    c.drawCircle(o, 23.0, Paint()..color = const Color(0xFFCDD6E6));
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: 23.0)));
    c.drawCircle(o - const Offset(0.0, 6.0), 8.5,
        Paint()..color = const Color(0xFF3F89FE));
    c.drawOval(
        Rect.fromCenter(
            center: o + const Offset(0.0, 18.0), width: 30.0, height: 24.0),
        Paint()..color = const Color(0xFF3F89FE));
    c.restore();
    void bar(double x0, double x1, double y, double th, Color col) =>
        c.drawRRect(
            RRect.fromLTRBR(
                x0, y - th / 2, x1, y + th / 2, Radius.circular(th / 2)),
            Paint()..color = col);
    bar(196.0, 246.0, 84.0, 6.5, const Color(0xFFCDD6E6));
    bar(212.0, 246.0, 96.0, 6.5, const Color(0xFFCDD6E6));
    const len = [158.0, 186.0, 138.0, 170.0, 122.0, 150.0];
    final n = p.dots.length;
    for (var i = 0; i < n; i++) {
      final y = rowY(i, n), on = i == p.sel, off = p.sel >= 0 && !on;
      if (on) {
        c.drawRRect(
            RRect.fromLTRBR(
                18.0, y - 13.0, 246.0, y + 13.0, const Radius.circular(13.0)),
            Paint()..color = p.dots[i].withValues(alpha: 0.18));
      }
      c.drawCircle(Offset(35.0, y), on ? 8.5 : 7.0,
          Paint()..color = p.dots[i].withValues(alpha: off ? 0.4 : 1.0));
      bar(56.0, 56.0 + len[i % 6], y, 8.5,
          on ? p.dots[i].withValues(alpha: 0.6) : const Color(0xFFCDD6E6));
    }
  }

  static Offset _proj(double x, double y, double z) =>
      _tl + (_bl - _tl) * y + _across(y) * (x * h / w) - Offset(0.0, z * _tall);

  /// วาดกระดาษหนึ่งแผ่นจากตำแหน่งจุด [g] (แถว × คอลัมน์ × xyz)
  void _draw(Canvas c, ui.Image img, Float32List g, int ny, int nx) {
    final m = ny * nx;
    // ทิศตั้งฉากของแต่ละจุด (เฉลี่ยจากเพื่อนบ้าน) ใช้ไล่แสงให้นุ่ม
    final nrm = Float32List(m * 3);
    for (var j = 0; j < ny; j++) {
      for (var i = 0; i < nx; i++) {
        final l = (j * nx + (i > 0 ? i - 1 : 0)) * 3,
            r = (j * nx + (i < nx - 1 ? i + 1 : i)) * 3,
            u = ((j > 0 ? j - 1 : 0) * nx + i) * 3,
            d = ((j < ny - 1 ? j + 1 : j) * nx + i) * 3;
        final ax = g[r] - g[l],
            ay = g[r + 1] - g[l + 1],
            az = g[r + 2] - g[l + 2];
        final bx = g[d] - g[u],
            by = g[d + 1] - g[u + 1],
            bz = g[d + 2] - g[u + 2];
        final x = ay * bz - az * by,
            y = az * bx - ax * bz,
            z = ax * by - ay * bx;
        final q = 1.0 / (math.sqrt(x * x + y * y + z * z) + 1e-9);
        final o = (j * nx + i) * 3;
        nrm[o] = x * q;
        nrm[o + 1] = y * q;
        nrm[o + 2] = z * q;
      }
    }
    // เรียงช่องจากไกลไปใกล้ตามทิศมอง
    const vx = -0.650, vy = 0.748, vz = 1.0;
    final cells = <(double, int, int)>[];
    double deep(int o) => g[o] * vx + g[o + 1] * vy + g[o + 2] * vz;
    for (var j = 0; j < ny - 1; j++) {
      for (var i = 0; i < nx - 1; i++) {
        final o = (j * nx + i) * 3;
        cells.add((
          deep(o) + deep(o + 3) + deep(o + nx * 3) + deep(o + nx * 3 + 3),
          j,
          i
        ));
      }
    }
    cells.sort((a, b) => a.$1.compareTo(b.$1));
    final n = cells.length;
    final pos = Float32List(n * 8), uv = Float32List(n * 8);
    final col = Int32List(n * 4);
    final idx = Uint16List(n * 6);
    for (var q = 0; q < n; q++) {
      final (_, j, i) = cells[q];
      final e = [
        j * nx + i,
        j * nx + i + 1,
        (j + 1) * nx + i + 1,
        (j + 1) * nx + i
      ];
      final s = [
        for (final v in e) _proj(g[v * 3], g[v * 3 + 1], g[v * 3 + 2])
      ];
      final a = s[2] - s[0], b = s[3] - s[1];
      final front = a.dx * b.dy - a.dy * b.dx > 0.0;
      for (var v = 0; v < 4; v++) {
        final o = q * 8 + v * 2, node = e[v] * 3;
        pos[o] = s[v].dx;
        pos[o + 1] = s[v].dy;
        final row = e[v] ~/ nx, cl = e[v] % nx;
        uv[o] = front ? cl / (nx - 1) * w * _px : (w + 16.0) * _px;
        uv[o + 1] = row / (ny - 1) * (h * _px - 1.0);
        // แสงเข้าจากซ้ายบน · วางราบ = สว่างเต็ม
        final sg = front ? 1.0 : -1.0;
        final l = sg *
            (nrm[node] * -0.345 +
                nrm[node + 1] * 0.246 +
                nrm[node + 2] * 0.906);
        final lum = (0.86 + 0.155 * math.max(0.0, l)).clamp(0.0, 1.0);
        final c8 = (lum * 255.0).round();
        // เงาอมฟ้าเล็กน้อย เข้ากับพื้น
        final bl = math.min(255, c8 + ((255 - c8) * 0.22).round());
        col[q * 4 + v] =
            (0xFF000000 | (c8 << 16) | (c8 << 8) | bl).toSigned(32);
      }
      final o = q * 6, p = q * 4;
      idx
        ..[o] = p
        ..[o + 1] = p + 1
        ..[o + 2] = p + 2
        ..[o + 3] = p
        ..[o + 4] = p + 2
        ..[o + 5] = p + 3;
    }
    final vs = ui.Vertices.raw(ui.VertexMode.triangles, pos,
        textureCoordinates: uv, colors: col, indices: idx);
    c.drawVertices(
        vs,
        BlendMode.modulate,
        Paint()
          ..shader = ui.ImageShader(
              img, TileMode.clamp, TileMode.clamp, Matrix4.identity().storage,
              filterQuality: FilterQuality.medium));
    vs.dispose();
  }

  /// เงาของกระดาษที่ลอยอยู่ ตกลงบนกองกระดาษ/โต๊ะ
  void _shade(Canvas c, Float32List g, int ny, int nx) {
    var top = 0.0;
    for (var i = 2; i < g.length; i += 3) {
      top = math.max(top, g[i]);
    }
    if (top < 0.01) return;
    final pos = Float32List(ny * nx * 2);
    for (var v = 0; v < ny * nx; v++) {
      final z = math.max(0.0, g[v * 3 + 2]);
      final y = g[v * 3 + 1] + z * 0.12;
      final o = _proj(g[v * 3] + z * 0.30, y, y > 0.0 ? 0.0 : -0.05);
      pos[v * 2] = o.dx;
      pos[v * 2 + 1] = o.dy;
    }
    final idx = Uint16List((ny - 1) * (nx - 1) * 6);
    var o = 0;
    for (var j = 0; j < ny - 1; j++) {
      for (var i = 0; i < nx - 1; i++) {
        final a = j * nx + i;
        for (final v in [a, a + 1, a + nx + 1, a, a + nx + 1, a + nx]) {
          idx[o++] = v;
        }
      }
    }
    final vs = ui.Vertices.raw(ui.VertexMode.triangles, pos, indices: idx);
    c.saveLayer(
        null,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.11)
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 7.0, sigmaY: 7.0));
    c.drawVertices(vs, BlendMode.src, Paint()..color = const Color(0xFF1B2C5E));
    c.restore();
    vs.dispose();
  }

  /// แผ่นที่กำลังพลิก · พ้นขอบบนไปแล้วจางหายไปหลังกอง ไม่ค้างอยู่ข้างหลัง
  void _turned(Canvas c, int page, Float32List g, int ny, int nx, double p) {
    final a =
        1.0 - Curves.easeInOut.transform(((p - 0.5) / 0.4).clamp(0.0, 1.0));
    if (a <= 0.0) return;
    if (a < 1.0) {
      c.saveLayer(null, Paint()..color = Colors.black.withValues(alpha: a));
    }
    _shade(c, g, ny, nx);
    _draw(c, faces[page], g, ny, nx);
    if (a < 1.0) c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(k);
    final fwd = to > from;
    final run = t < 1.0 && to != from && mesh != null;
    final base = !run ? to : (fwd ? to : from);

    final m = mesh;
    // แผ่นที่กำลังใช้ + ท่ายกจาก Figma (หมุนรอบจุดเดียวกับในไฟล์)
    const ny = 15, nx = 5;
    final g = Float32List(ny * nx * 3);
    for (var j = 0; j < ny; j++) {
      final y = j / (ny - 1);
      final lift =
          16.0 * curl * math.pow(math.max(0.0, 1.0 - y / 0.42), 2.0) / _tall;
      for (var i = 0; i < nx; i++) {
        final o = (j * nx + i) * 3;
        g[o] = i / (nx - 1) * w / h;
        g[o + 1] = y;
        g[o + 2] = lift.toDouble();
      }
    }
    final lifted = up.dy.abs() / 35.0;
    if (lifted > 0.02) {
      // เงาใต้ใบที่ยกขึ้น
      canvas.drawPath(
          Path()..addPolygon([_tl, _tr, _br, _bl], true),
          Paint()
            ..color = const Color(0xFF1B2C5E).withValues(alpha: 0.13 * lifted)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0));
    }
    const o = Offset(0.5957 * 512.0, 0.69922 * 512.0);
    canvas
      ..save()
      ..translate(up.dx + o.dx, up.dy + o.dy)
      ..rotate(rot)
      ..translate(-o.dx, -o.dy);
    _draw(canvas, faces[base], g, ny, nx);
    canvas.restore();
    if (!run || m == null) return;

    // พลิกหลายแผ่นเมื่อข้ามข้อ: ออกตัวไล่กัน
    final n = (to - from).abs();
    const lag = 0.17;
    final tt = t * (1.0 + (n - 1) * lag);
    double at(int own) {
      final q = (tt - own * lag).clamp(0.0, 1.0);
      return fwd ? q : 1.0 - q;
    }

    // แผ่นที่ไปอยู่ด้านหลังแล้วซ้อนกลับลำดับกับแผ่นที่ยังอยู่ด้านหน้า
    final list = [
      for (var j = 0; j < n; j++)
        (fwd ? from + j : to + j, at(fwd ? j : n - 1 - j))
    ]..sort((a, b) => (a.$2 > 0.45) == (b.$2 > 0.45)
        ? (a.$2 > 0.45 ? a.$1.compareTo(b.$1) : b.$1.compareTo(a.$1))
        : (a.$2 > 0.45 ? -1 : 1));
    for (final (page, p) in list) {
      _turned(canvas, page, m.at(p), m.ny, m.nx, p);
    }
  }

  @override
  bool shouldRepaint(_Sheet o) {
    if (o.t != t ||
        o.k != k ||
        o.from != from ||
        o.to != to ||
        o.rot != rot ||
        o.up != up ||
        o.curl != curl ||
        o.mesh != mesh) {
      return true;
    }
    for (var i = 0; i < faces.length; i++) {
      if (!identical(faces[i], o.faces[i])) return true;
    }
    return false;
  }
}
