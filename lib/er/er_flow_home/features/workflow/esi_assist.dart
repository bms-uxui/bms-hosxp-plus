// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

// ------------------------------------------------ สรุปความเร่งด่วน (คัดกรอง)
// ทบทวนเคสตามจุดตัดสินใจของ ESI v4 แล้วแนะนำระดับพร้อมเหตุผล ให้พยาบาลยืนยัน
//  A ต้องช่วยชีวิตทันที → 1 · B เสี่ยงสูง/สับสน/ปวดรุนแรง → 2
//  C จำนวนทรัพยากรที่คาดว่าใช้ (≥2 → 3, 1 → 4, 0 → 5) · D สัญญาณชีพโซนอันตราย → พิจารณา 2

const List<String> _esiOptions = [
  'ภาวะวิกฤต',
  'เร่งด่วน',
  'เร่งด่วนปานกลาง',
  'อาการไม่รุนแรงมาก',
  'ไม่เร่งด่วน',
];

extension _FeaturesWorkflowEsiAssistPart on _ErFlowHomeWidgetState {
  /// ผลประเมิน: ระดับ · เหตุผล (ข้อความ, สำคัญ) · สัญญาณชีพเสี่ยง · ประโยคสรุป
  ({int level, List<(String, bool)> why, List<String> danger, String summary})
      _esiAssess() {
    final c = _case;
    final p = _caseP();
    // ยังไม่ได้วัดสัญญาณชีพ: ไม่เดาระดับให้ คงระดับที่ให้ไว้ตอนรับ
    if (c.times.isEmpty) {
      return (
        level: p.esi?.level ?? 3,
        why: [('ยังไม่ได้วัดสัญญาณชีพ', false)],
        danger: const <String>[],
        summary: 'ยังไม่มีข้อมูลพอให้ประเมิน วัดสัญญาณชีพก่อน'
      );
    }
    final hr = c.hr.last, sbp = c.sbp.last, spo2 = c.spo2.last;
    final rr = c.rr.last, bt = c.bt.last;
    final gcs = int.tryParse(c.gcsScore);
    final pain = c.painScore;
    final text = '${c.cc} ${c.hpi} ${c.condition}'.toLowerCase();
    bool has(List<String> ws) => ws.any(text.contains);
    final why = <(String, bool)>[];
    final danger = <String>[
      if (hr > 100) 'HR ${hr.round()}',
      if (rr > 20) 'RR ${rr.round()}',
      if (spo2 < 92) 'SpO₂ ${spo2.round()}%',
      if (sbp < 90) 'BP ${c.bp}',
      if (bt >= 38.5) 'BT ${bt.toStringAsFixed(1)}',
    ];
    int level;
    // A: ต้องช่วยชีวิตทันที
    final a = <String>[
      if (gcs != null && gcs <= 8) 'ไม่ตอบสนอง (GCS $gcs)',
      if (spo2 < 90) 'ออกซิเจนต่ำมาก (SpO₂ ${spo2.round()}%)',
      if (sbp < 90 && hr > 100) 'ภาวะช็อก (BP ${c.bp} · HR ${hr.round()})',
      if (rr < 8 || rr > 35) 'หายใจผิดปกติรุนแรง (RR ${rr.round()})',
      if (has(['หยุดหายใจ', 'หัวใจหยุด', 'cardiac arrest']))
        'หัวใจ/การหายใจหยุด',
    ];
    if (a.isNotEmpty) {
      level = 1;
      for (final x in a) {
        why.add((x, true));
      }
    } else {
      // B: เสี่ยงสูง สับสน/ซึม ปวดรุนแรง
      final b = <String>[
        if (p.type != null) 'เข้าเกณฑ์ช่องทางด่วน ${p.type!.label}',
        if (gcs != null && gcs < 15) 'ซึม/สับสน (GCS $gcs)',
        if (pain != null && pain >= 7) 'ปวดรุนแรง ($pain/10)',
        if (has(['เจ็บหน้าอก', 'แน่นหน้าอก']) && c.age >= 35)
          'เจ็บหน้าอกในผู้ใหญ่ อาจเป็นหัวใจขาดเลือด',
        if (has(['พูดไม่ชัด', 'ปากเบี้ยว', 'อ่อนแรงซีก']))
          'อาการสงสัยหลอดเลือดสมอง',
      ];
      if (b.isNotEmpty) {
        level = 2;
        for (final x in b) {
          why.add((x, true));
        }
      } else {
        // C: คาดการณ์ทรัพยากร (แล็บ ภาพถ่าย IV/ยาฉีด หัตถการ ปรึกษา)
        final many = has([
          'ปวดท้อง',
          'อุบัติเหตุ',
          'ล้ม',
          'หัก',
          'ผิดรูป',
          'ไข้',
          'หอบ',
          'อาเจียน',
          'เลือด',
          'ชัก',
          'หมดสติ',
        ]);
        final one =
            has(['แผล', 'ข้อเท้า', 'แพลง', 'ไอ', 'เจ็บคอ', 'ผื่น', 'ปวดหลัง']);
        if (many) {
          level = 3;
          why.add(
              ('คาดว่าต้องใช้ทรัพยากร ≥ 2 อย่าง (แล็บ · ภาพถ่าย · IV)', false));
        } else if (one) {
          level = 4;
          why.add(('คาดว่าต้องใช้ทรัพยากร 1 อย่าง', false));
        } else {
          level = 5;
          why.add(('ไม่น่าต้องใช้ทรัพยากรเพิ่ม', false));
        }
        // D: สัญญาณชีพโซนอันตราย → พิจารณาเลื่อนเป็น 2
        if (level == 3 && danger.isNotEmpty) {
          level = 2;
          why.add(('สัญญาณชีพอยู่ในโซนอันตราย: ${danger.join(', ')}', true));
        }
      }
    }
    final esi = _Esi.values[level - 1];
    final vit =
        'HR ${hr.round()} · BP ${c.bp} · SpO₂ ${spo2.round()}% · RR ${rr.round()}';
    final summary =
        '${c.sex} ${c.ageText} ${c.cc.split(' ').take(6).join(' ')} · $vit'
        ' → แนะนำ ESI $level (${esi.label}) ${level <= 2 ? 'ควรพบแพทย์ทันที' : level == 3 ? 'รอตรวจได้ไม่เกิน 30 นาที' : 'รอตามคิวได้'}';
    return (level: level, why: why, danger: danger, summary: summary);
  }

  Widget _esiAiCard() {
    final r = _esiAssess();
    final esi = _Esi.values[r.level - 1];
    const field = 'ระดับความเร่งด่วน (ESI)';
    final chosen = _filled[_speechStep][field];
    final applied = chosen == _esiOptions[r.level - 1];
    final saved = _caseP().esi;
    return Container(
      padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 12.0),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            if (ErAi.can(ErAiPart.suggest)) ...[
              const Icon(Icons.auto_awesome_rounded, size: 14.0, color: _blue),
              const SizedBox(width: 5.0),
            ],
            Expanded(
              child: Text(
                  ErAi.can(ErAiPart.suggest)
                      ? 'สรุปความเร่งด่วนโดย AI'
                      : 'สรุปความเร่งด่วน',
                  style: _t(12.0, color: _blueHue, weight: FontWeight.w700)),
            ),
            Text('ตรวจทานก่อนยืนยัน', style: _t(9.5, color: _ink3)),
          ]),
          const SizedBox(height: 10.0),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(mainAxisSize: MainAxisSize.min, children: [
              _EsiGauge(
                level: r.level,
                mark: saved?.level,
                width: 140.0,
                center: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('ESI',
                      style: _t(9.5, color: _ink2, weight: FontWeight.w500)),
                  Text('${r.level}',
                      style:
                          _num(30.0, color: _inkTitle, weight: FontWeight.w700)
                              .copyWith(height: 1.0)),
                ]),
              ),
              const SizedBox(height: 6.0),
              // ป้ายชื่อระดับใต้หน้าปัด แบบป้ายเป้าหมายของต้นฉบับ
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14.0, vertical: 4.0),
                decoration: BoxDecoration(
                  color: esi.color,
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Text(esi.en,
                    style:
                        _t(11.0, color: Colors.white, weight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(width: 12.0),
            Expanded(
              child: Text(r.summary,
                  style: _t(11.5, color: _inkTitle, height: 1.4)),
            ),
          ]),
          const SizedBox(height: 10.0),
          Text('เหตุผล', style: _t(9.5, color: _ink3, weight: FontWeight.w600)),
          const SizedBox(height: 2.0),
          for (final w in r.why)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 6.0,
                  height: 6.0,
                  margin: const EdgeInsets.only(top: 5.0, right: 7.0),
                  decoration: BoxDecoration(
                      color: w.$2 ? _red : _g5, shape: BoxShape.circle),
                ),
                Expanded(
                    child:
                        Text(w.$1, style: _t(11.0, color: _ink, height: 1.35))),
              ]),
            ),
          if (saved != null && saved.level != r.level)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text(
                  'ต่างจากที่บันทึกไว้ (ESI ${saved.level} · ${saved.label}) ควรทบทวน',
                  style: _t(10.5, color: _red, weight: FontWeight.w600)),
            ),
          const SizedBox(height: 12.0),
          Row(children: [
            Expanded(
              child: _Press(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _lastFilled = [(_speechStep, field, chosen)];
                      _filled[_speechStep][field] = _esiOptions[r.level - 1];
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 36.0,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: applied ? _panelSoft : _blue,
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Text(
                        applied ? '✓ ใช้ ESI ${r.level} แล้ว' : 'ใช้ ${esi.en}',
                        style: _t(11.5,
                            color: applied ? _blue : Colors.white,
                            weight: FontWeight.w700)),
                  ),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 6.0),
          Text(
              'ประเมินตามเกณฑ์ ESI v4 จากอาการสำคัญ สัญญาณชีพ GCS และระดับความปวด · เลือกระดับอื่นได้ในฟอร์ม',
              style: _t(9.0, color: _ink3, height: 1.35)),
        ],
      ),
    );
  }
}

/// หน้าปัดครึ่งวงแบ่ง 5 ช่อง ESI 5 (ซ้าย) → ESI 1 (ขวา) แบบ SegmentDial ของ er-registry
/// ช่องหนามุมมน ไล่สีตามระดับ เติมจากซ้ายถึงระดับปัจจุบัน
/// เข็มปลายจุด = ระดับที่ควรเป็น/ที่บันทึกไว้ เมื่อไม่ตรงกับระดับปัจจุบัน
class _EsiGauge extends StatefulWidget {
  const _EsiGauge({
    required this.level,
    required this.center,
    this.mark,
    this.width = 132.0,
  }) : markColor = _inkTitle;

  final int level;
  final int? mark;
  final Color markColor;
  final Widget center;
  final double width;

  @override
  State<_EsiGauge> createState() => _EsiGaugeState();
}

class _EsiGaugeState extends State<_EsiGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));
  double _from = 0.0;

  double get _to => (6 - widget.level).toDouble();

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void didUpdateWidget(_EsiGauge old) {
    super.didUpdateWidget(old);
    if (old.level != widget.level) {
      // จุดเริ่มกวาด = ตำแหน่งเข็มตอนนี้ (คิดจากระดับเดิม ไม่ใช่ระดับใหม่)
      final oldTo = (6 - old.level).toDouble();
      _from = _from + (oldTo - _from) * Curves.easeOutCubic.transform(_c.value);
      _c.forward(from: 0.0);
    }
  }

  double get _value =>
      _from + (_to - _from) * Curves.easeOutCubic.transform(_c.value);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    return SizedBox(
      width: w,
      height: _EsiGaugePainter.heightFor(w),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => CustomPaint(
          painter: _EsiGaugePainter(_value, widget.mark, widget.markColor),
          child: child,
        ),
        child: Align(alignment: Alignment.bottomCenter, child: widget.center),
      ),
    );
  }
}

class _EsiGaugePainter extends CustomPainter {
  _EsiGaugePainter(this.value, this.mark, this.markColor);

  /// 0..5 จำนวนช่องที่เติม (ESI n = 6 - n ช่อง)
  final double value;
  final int? mark;
  final Color markColor;

  /// ระยะเผื่อรอบวงให้จุดปลายเข็ม
  static double _pad(double w) => w * 0.06;
  static double heightFor(double w) => w / 2 + 1.0;

  /// ช่องครึ่งวงมุมมนจริง (โค้งนอก → มุม → ขอบรัศมี → มุม → โค้งใน)
  static Path _sector(
      Offset c, double rIn, double rOut, double a0, double a1, double k) {
    Offset at(double r, double a) => c + Offset(math.cos(a), math.sin(a)) * r;
    final dO = k / rOut, dI = k / rIn;
    final corner = Radius.circular(k);
    return Path()
      ..moveTo(at(rOut, a0 + dO).dx, at(rOut, a0 + dO).dy)
      ..arcTo(Rect.fromCircle(center: c, radius: rOut), a0 + dO,
          a1 - a0 - dO * 2, false)
      ..arcToPoint(at(rOut - k, a1), radius: corner)
      ..lineTo(at(rIn + k, a1).dx, at(rIn + k, a1).dy)
      ..arcToPoint(at(rIn, a1 - dI), radius: corner)
      ..arcTo(Rect.fromCircle(center: c, radius: rIn), a1 - dI,
          -(a1 - a0 - dI * 2), false)
      ..arcToPoint(at(rIn + k, a0), radius: corner)
      ..lineTo(at(rOut - k, a0).dx, at(rOut - k, a0).dy)
      ..arcToPoint(at(rOut, a0 + dO), radius: corner)
      ..close();
  }

  /// เข็มจากขอบในทะลุขอบนอก ขอบขาวรอบ ปลายเป็นจุด
  static void _needle(Canvas canvas, Offset c, double a, double rIn,
      double rOut, double reach, double w, Color color) {
    final dir = Offset(math.cos(a), math.sin(a));
    final p1 = c + dir * (rIn - (rOut - rIn) * 0.12);
    final p2 = c + dir * (rOut + reach);
    final pen = Paint()
      ..strokeCap = StrokeCap.round
      ..color = Colors.white
      ..strokeWidth = w * 2.0;
    canvas.drawLine(p1, p2, pen);
    canvas.drawCircle(p2, w * 1.7, pen..style = PaintingStyle.fill);
    pen
      ..color = color
      ..strokeWidth = w;
    canvas.drawLine(p1, p2, pen);
    canvas.drawCircle(p2, w * 1.15, pen);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pad = _pad(size.width);
    final rOut = size.width / 2 - pad;
    final th = rOut * 0.28;
    final rIn = rOut - th;
    final c = Offset(size.width / 2, pad + rOut);
    final k = math.max(1.5, th * 0.16);
    const seg = math.pi / 5;
    final gap = math.max(1.5, th * 0.14) / rOut;
    final level = (6 - value.round()).clamp(1, 5);
    final hue = _Esi.values[level - 1].color;
    final bounds = Rect.fromLTWH(0, pad, size.width, rOut);

    // แสงฟุ้งสีระดับกลางหน้าปัด (ครึ่งบน)
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, size.width, c.dy));
    final glow = Rect.fromCenter(
        center: c + Offset(0, -rOut * 0.1),
        width: rOut * 1.6,
        height: rOut * 1.3);
    canvas.drawOval(
        glow,
        Paint()
          ..shader = RadialGradient(colors: [
            hue.withValues(alpha: 0.18),
            hue.withValues(alpha: 0.0),
          ]).createShader(glow));
    canvas.restore();

    // เงามันด้านบนของทุกช่อง แบบ specular ของต้นฉบับ
    final gloss = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.white.withValues(alpha: 0.55),
        Colors.white.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.6],
    ).createShader(bounds);

    const trackFill = Color(0xFFFBFAF7);
    const trackRim = Color(0xFFE8E4DA);
    for (var i = 0; i < 5; i++) {
      final t = (value - i).clamp(0.0, 1.0);
      // ช่องที่เติมไล่จากสีระดับแบบอ่อนไปเข้ม ตาม ramp ของต้นฉบับ
      final ramp = Color.lerp(Color.lerp(hue, Colors.white, 0.55)!,
          Color.lerp(hue, Colors.white, 0.05)!, i / 4)!;
      final fill = Color.lerp(trackFill, ramp, t)!;
      final rim = Color.lerp(trackRim, Color.lerp(ramp, hue, 0.6)!, t)!;
      final a0 = math.pi + i * seg + gap / 2;
      final path = _sector(c, rIn, rOut, a0, a0 + seg - gap, k);
      canvas.drawPath(path, Paint()..color = fill);
      canvas.drawPath(path, Paint()..shader = gloss);
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.8, th * 0.07)
            ..color = rim);
    }

    final w = math.max(1.6, th * 0.2);
    // เข็มแดง = ระดับที่ควรเป็น เมื่อไม่ตรงกับระดับปัจจุบัน
    final m = mark;
    if (m != null && m != level) {
      _needle(canvas, c, math.pi + (5.5 - m) * seg, rIn, rOut, pad * 0.45, w,
          markColor);
    }
    // เส้นกำกับชี้กลางช่องระดับปัจจุบัน วิ่งตามสีที่เติม
    final at = (value - 0.5).clamp(0.5, 4.5);
    _needle(canvas, c, math.pi + at * seg, rIn, rOut, pad * 0.45, w,
        Color.lerp(hue, Colors.black, 0.1)!);
  }

  @override
  bool shouldRepaint(_EsiGaugePainter old) =>
      old.value != value || old.mark != mark || old.markColor != markColor;
}

// ------------------------------------------------ คัดกรองของพยาบาลบนมือถือ
/// ขั้นคัดกรอง (เมนูพยาบาล) บนมือถือ: 3 หน้า + สรุป · hero เป็นหัวหน้า · หัวข้อบนพื้นหน้า
/// + การ์ดขาวใบเดียวต่อหัวข้อ · รายการยาวเลือกในแผ่นล่าง (การ์ด ER-2192)
extension _TriagePhonePart on _ErFlowHomeWidgetState {
  /// อยู่ในหน้ากรอกของขั้นคัดกรองบนมือถือ (พ้นหน้าแนะนำ)
  bool get _admPhoneOn =>
      _ptPhone &&
      _wfReady &&
      _uiIdx >= 1 &&
      ErSession.instance.role == ErRole.nurse &&
      _speechStep < _steps.length &&
      _steps[_speechStep].$2 == 'คัดกรอง';

  /// (ชื่อหน้า, กรอกครบ) ของแต่ละหน้า · ท้ายสุด = หน้าสรุป
  List<(String, bool)> get _admPhoneMeta {
    final pages = [
      (
        'อาการสำคัญ',
        _triType.isNotEmpty &&
            (_qCc.isNotEmpty || _regCtl('cc').text.trim().isNotEmpty)
      ),
      ('ระดับความรู้สึกตัว', _triE != null && _triV != null && _triM != null),
      // ได้ ESI 1-2 จากข้อ 1-2 แล้ว ไม่ต้องนับกิจกรรม
      (
        'ความเร่งด่วน',
        _triAct.isNotEmpty || (_admWithVs(_triAdvise).$1 ?? 9) <= 2
      ),
    ];
    return [...pages, ('สรุปก่อนบันทึก', pages.every((p) => p.$2))];
  }

  /// เริ่มคัดกรองของเคส: ผลประเมินที่ค้างจากเคสอื่นต้องไม่ติดมา
  /// อาการสำคัญและสัญญาณชีพใช้ช่องร่วมกับซักประวัติ: ซักประวัติของเคสนี้ค้างอยู่ = ใช้ต่อ
  /// ไม่อย่างนั้น = อาการจากซักประวัติที่บันทึกล่าสุดของเคส (ไม่มี = ว่าง)
  void _admFresh(String hn) {
    if (_admFor == hn) return;
    // อายุที่เดาจากวัยของผู้ป่วยใหม่ไม่นับเป็นอายุจริง
    final cs = erCaseOf(hn);
    _triReset(age: cs.ageLabel == null ? cs.age : null, vs: false);
    _admFor = hn;
    if (_wfVsFor == hn) return;
    _wfVsFor = null;
    _qCc.clear();
    _qCcHxSrc = '';
    _qCcNo.clear();
    _qCcAuto.clear();
    final rest = <String>[];
    // ผู้ป่วยใหม่ที่มีอาการสำคัญแล้ว = เริ่มจากข้อความนั้น (บันทึกซ้ำแล้วของเดิมไม่หาย)
    final seed = cs.blank && cs.cc.trim().isNotEmpty
        ? cs.cc
        : _hxRecs[hn]?.last['อาการสำคัญ'] ?? '';
    for (final x in seed.split(', ')) {
      if (_qCcOpts.any((o) => o.$1 == x)) {
        _qCc.add(x);
      } else if (x.trim().isNotEmpty) {
        rest.add(x.trim());
      }
    }
    _regCtl('cc').text = rest.join(', ');
  }

  /// คำนวณด้วยสัญญาณชีพของเคสนี้: ค่าที่กรอกค้างในซักประวัติของเคส ช่องที่ว่าง = ค่าวัดล่าสุดของเคส
  /// (ช่องกรอกใช้ร่วมกันทุกเคส จึงไม่อ่านตรง ๆ)
  T _admWithVs<T>(T Function() f) {
    final hn = _caseP().hn;
    final mine = _wfVsFor == hn;
    final c = erCaseOf(hn); // ผู้ป่วยใหม่ที่วัดแล้วก็ใช้ค่าที่วัดของตัวเอง
    double? v(String k, List<double> old) {
      final now = mine ? double.tryParse(_triCtl(k).text.trim()) : null;
      if (now != null) return now;
      return old.isEmpty || old.last <= 0.0 ? null : old.last;
    }

    _triVsFrom = {
      'sbp': v('sbp', c.sbp),
      'dbp': v('dbp', c.dbp),
      'hr': v('hr', c.hr),
      'rr': v('rr', c.rr),
      'spo2': v('spo2', c.spo2),
      'bt': v('bt', c.bt),
    };
    try {
      return f();
    } finally {
      _triVsFrom = null;
    }
  }

  /// บันทึกขั้นคัดกรองของพยาบาล (แท็บเล็ตและมือถือ): ผลลงที่ตัวผู้ป่วยจริง
  /// ESI ประเภท Fast track · ผู้ป่วยใหม่ได้ GCS รูม่านตา ความปวด อาการสำคัญด้วย
  /// ระดับที่ประเมินได้ต่างจากระดับเดิม = ถามก่อน ไม่เปลี่ยนให้เอง (P8 ความปลอดภัยผู้ป่วย)
  Future<void> _admSave() async {
    final p = _caseP();
    final (lv, why) = _admWithVs(_triAdvise);
    final cur = p.esi?.level;
    var level = lv ?? cur;
    if (lv != null && cur != null && lv != cur) {
      final change = await _paperDialog<bool>(context,
          heading: 'เปลี่ยนเป็น ESI $lv?',
          sub: 'ตอนนี้เป็น ESI $cur\nผลประเมินครั้งนี้ได้ ESI $lv',
          icon: Icons.swap_vert_rounded,
          actions: [
            ('คง ESI $cur', false, false),
            ('เปลี่ยน', true, true),
          ]);
      // ปิดกล่องโดยไม่เลือก = ยังไม่บันทึก
      if (change == null || !mounted) return;
      if (!change) level = cur;
    }
    final type = _triPtype();
    final ft = Map.of(_triFt), crit = _triFtCriteria();
    _wfSaveBurst('คัดกรอง', atFull: () {
      setState(() {
        _speechDone.add(_speechStep);
        _triInfoCommit(p.hn, neuro: true, cc: true);
        final i = _patients.indexWhere((x) => x.hn == p.hn);
        if (i >= 0) {
          final q = _patients[i];
          _patients[i] = _P(q.hn, q.name, q.stage, q.waitMin,
              esi: level == null ? q.esi : _Esi.values[level - 1],
              bed: q.bed,
              note: q.note,
              type: type ?? q.type);
        }
        // ประเมินได้ระดับ = ลงประวัติคัดแยกทุกครั้ง · คงระดับเดิม = บอกผลที่ประเมินได้ไว้ด้วย
        if (lv != null && level != null) {
          _triLogAdd(
              p.hn,
              cur,
              level,
              level == lv
                  ? why.join(', ')
                  : 'คง ESI $level ผลประเมินได้ ESI $lv: ${why.join(', ')}');
        }
        if (ft.isNotEmpty) {
          // แฟ้มที่เปิดอยู่แล้วคงเวลาเดิม
          _ftOpened[p.hn] = {...ft, ..._ftOf(p.hn)};
          _ftCriteria[p.hn] = {...?_ftCriteria[p.hn], ...crit};
          if (erCaseOf(p.hn).blank) _ftReal.add(p.hn);
        }
      });
    }, onClose: () {
      _admPage = 0;
      _closeSpeech();
    });
  }

  Widget _admPhoneBody() {
    final pg = _admPage.clamp(0, 3);
    void save() => _admSave();
    final body = switch (pg) {
      0 => _admPageCc(),
      1 => _admPageGcs(),
      2 => _admPageEsi(),
      _ => _admPageReview(),
    };
    return _wfFadePage(
      ListView(
        // key ตามหน้า: เปลี่ยนหน้า = เริ่มบนสุดเสมอ (design rule)
        key: ValueKey('wf-adm-ph-$pg'),
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 96.0),
        children: [
          for (final (i, w) in body.indexed)
            _Appear(key: ValueKey('adm-ph-$pg-$i'), index: i, child: w),
        ],
      ),
      Padding(
        key: _wfBtnKey,
        padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
        child: Row(children: [
          // หน้าแรก: ออกได้จากปุ่มปิดบนหัวแล้ว ไม่มีปุ่มย้อนซ้ำ
          _wfFootBack(pg == 0 ? null : () => setState(() => _admPage = pg - 1)),
          Expanded(
            child: SizedBox(
              // จุดเริ่มแอนิเมชันบันทึกสำเร็จ
              key: pg == 3 ? _wfSaveBtnKey : null,
              child: _navBtn(
                  const ['ถัดไป', 'ถัดไป', 'ตรวจทาน', 'บันทึก'][pg],
                  pg == 3 ? Icons.check_rounded : Icons.chevron_right_rounded,
                  pg == 3 ? save : () => setState(() => _admPage = pg + 1),
                  trailing: pg < 3),
            ),
          ),
        ]),
      ),
      top: 16.0,
    );
  }

  /// หัวข้อบนพื้นหน้า · [first] = หัวข้อแรก (hero → หัวข้อ 16 จากรายการ)
  Widget _admHead(String t, {String? note, bool first = false}) => Padding(
        padding: EdgeInsets.only(top: first ? 0.0 : 16.0, bottom: 8.0),
        child: Row(children: [
          Expanded(child: Text(t, style: _t(14.0, color: _ink))),
          if (note != null) Text(note, style: _t(12.5, color: _ink3)),
        ]),
      );

  /// การ์ดขาวใบเดียวของหัวข้อ แถวคั่นด้วยเส้นเต็มกว้าง (มุม 16 เท่าการ์ดอาการสำคัญ)
  Widget _admGroup(List<Widget> rows) => Material(
        color: _panel,
        borderRadius: BorderRadius.circular(16.0),
        clipBehavior: Clip.antiAlias,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0) const Divider(height: 0.5, thickness: 0.5, color: _line),
            r,
          ],
        ]),
      );

  // ---- หน้า 1 อาการสำคัญ
  List<Widget> _admPageCc() {
    const desc = {
      'อุบัติเหตุ': 'บาดเจ็บ (Trauma)',
      'ฉุกเฉิน': 'เจ็บป่วยฉุกเฉิน',
      'ตรวจโรคทั่วไป': 'ไม่ฉุกเฉิน',
    };
    final flat = _qFlat;
    _qFlat = true;
    final cc = _qCcCardClassic(fromTriage: erCaseOf(_caseP().hn).cc.trim());
    _qFlat = flat;
    final why = _admWithVs(_triFtWhy);
    return [
      _admHead('ประเภทผู้ป่วย', note: 'เลือกได้หลายอย่าง', first: true),
      _admGroup([
        for (final (t, ic, _) in _triTypeOpts)
          _gListRow(
            first: true,
            inset: 16.0,
            lead: _pickIcon(ic),
            title: t,
            sub: desc[t] ?? '',
            trail: _QCheck(on: _triType.contains(t), color: _blue),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (_triType.remove(t)) {
                  _qCcForget('type:$t');
                } else {
                  _triType.add(t);
                }
              });
            },
          ),
      ]),
      const SizedBox(height: 16.0),
      cc,
      _admHead('Fast track (ถ้ามี)'),
      _admGroup([
        // แฟ้มที่ระบบแนะนำขึ้นก่อน
        for (final id in [
          ..._triFtOrder.where(why.containsKey),
          ..._triFtOrder.where((x) => !why.containsKey(x)),
        ])
          ..._admFtRows(id, why[id]),
      ]),
    ];
  }

  /// แฟ้ม fast track: สวิตช์เปิด/ปิด · เปิดแล้ว = แถวเกณฑ์ที่พบ (+ LKW ของ Stroke) ต่อท้าย
  List<Widget> _admFtRows(String id, String? hint) {
    const icons = {
      'trauma': Icons.car_crash_rounded,
      'stroke': Icons.psychology_rounded,
      'stemi': Icons.monitor_heart_rounded,
      'sepsis': Icons.coronavirus_rounded,
      'head': Icons.personal_injury_rounded,
    };
    final t = erFastTrackById(id)!;
    final at = _triFt[id];
    final on = at != null;
    final g = _triFtGroup[id];
    final items = g == null
        ? const <String>[]
        : _triRedFlags.firstWhere((e) => e.$1 == g).$2;
    final auto = _admWithVs(_triRedAuto);
    bool has(String i) => auto.contains('$g:$i') || _triRed.contains('$g:$i');
    final found = items.where(has).toList();
    Widget more(String title, String? v, String empty, VoidCallback tap) =>
        _gListRow(
          first: true,
          inset: 16.0,
          // เยื้องเท่าชื่อแฟ้ม = เป็นรายละเอียดของแฟ้มข้างบน
          lead: const SizedBox(width: 24.0),
          title: title,
          sub: v ?? empty,
          subColor: v == null ? _ink3 : _inkTitle,
          onTap: tap,
        );
    return [
      _gListRow(
        first: true,
        inset: 16.0,
        lead: _pickIcon(icons[id]!),
        title: t.name,
        sub: on
            ? 'เปิดเมื่อ ${_taskClock(at)} กำลังจับเวลา'
            : hint != null
                ? 'แนะนำ: $hint'
                : t.criteria.first,
        subColor: on
            ? _ftRed
            : hint != null
                ? _blue
                : _ink3,
        trail: Switch(
          value: on,
          onChanged: (v) => _triFtToggle(id, v),
          activeThumbColor: Colors.white,
          activeTrackColor: _ftRed,
        ),
        onTap: () => _triFtToggle(id, !on),
      ),
      if (on && g != null)
        more(
            'เกณฑ์ที่พบ',
            found.isEmpty ? null : found.join(', '),
            'เลือกข้อที่ตรงกับผู้ป่วย',
            () => _admPickSheet(
                  title: 'เกณฑ์ที่พบ',
                  sub: '${t.name} เลือกได้หลายข้อ',
                  groups: [
                    [for (final i in items) (i, null)]
                  ],
                  isOn: has,
                  locked: (i) => auto.contains('$g:$i'),
                  toggle: (i) => setState(() =>
                      _triRed.remove('$g:$i') ? null : _triRed.add('$g:$i')),
                )),
      if (on && id == 'stroke')
        more(
            'เวลาปกติครั้งสุดท้าย (LKW)',
            _triLkw == null
                ? null
                : _clock('${_triLkw!.hour.toString().padLeft(2, '0')}:'
                    '${_triLkw!.minute.toString().padLeft(2, '0')}'),
            'เลือกเวลา',
            _triLkwPick),
    ];
  }

  // ---- หน้า 2 ระดับความรู้สึกตัว · การ์ดชุดเดียวกับกิจกรรม Neuro sign / Pain score ใน Observe
  List<Widget> _admPageGcs() {
    final (flat, plain, noKeys) = (_qFlat, _qVsPlain, _qNoKeys);
    _qFlat = _qVsPlain = _qNoKeys = _qCardNarrow = true;
    final tri = _triAssessCards();
    _qFlat = flat;
    _qVsPlain = plain;
    _qNoKeys = noKeys;
    _qCardNarrow = false;
    Widget box(Widget w) =>
        _admGroup([Padding(padding: const EdgeInsets.all(12.0), child: w)]);
    return [
      _admHead('ความรู้สึกตัวและรูม่านตา', first: true),
      box(tri[1]),
      _admHead('ระดับความเจ็บปวด'),
      box(tri[6]),
    ];
  }

  // ---- หน้า 3 ความเร่งด่วน
  List<Widget> _admPageEsi() => [
        _admHead('ระดับที่แนะนำ', first: true),
        _admEsiCard(),
        _admHead('ประเมินตามลำดับ'),
        _admGroup(_admEsiRows()),
      ];

  /// ผลตามบัตร MOPH ED Triage (_triAdvise) อัปเดตทันทีที่กรอก · พยาบาลเป็นผู้ยืนยัน
  Widget _admEsiCard() {
    final (lv, why) = _admWithVs(_triAdvise);
    final esi = lv == null ? null : _Esi.values[lv - 1];
    final hn = _caseP().hn;
    final typed = _wfVsFor == hn &&
        ['sbp', 'hr', 'rr', 'spo2', 'bt']
            .any((k) => double.tryParse(_triCtl(k).text.trim()) != null);
    final times = erCaseOf(hn).times;
    final src = typed
        ? 'ใช้สัญญาณชีพที่กรอกในซักประวัติ'
        : times.isEmpty
            ? null
            : 'ใช้สัญญาณชีพล่าสุด ${_clock(times.last)}';
    return _admGroup([
      Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 64.0,
            height: 64.0,
            decoration: BoxDecoration(
              color: esi?.color ?? _panelSoft,
              borderRadius: BorderRadius.circular(16.0),
            ),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('ESI',
                  style: _t(12.0, color: esi == null ? _ink3 : Colors.white)),
              Text(lv == null ? '-' : '$lv',
                  style: _num(28.0,
                          color: esi == null ? _ink3 : Colors.white,
                          weight: FontWeight.w500)
                      .copyWith(height: 1.1)),
            ]),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  lv == null
                      ? 'ข้อมูลยังไม่พอ'
                      : '${esi!.label} ${_triZoneOf(lv).$2}',
                  style: _t(16.0, color: _inkTitle)),
              const SizedBox(height: 2.0),
              Text(
                  lv == null
                      ? 'เลือกกิจกรรมที่คาดว่าต้องทำในข้อ 3'
                      : why.join(', '),
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: _t(14.0, color: _ink2, height: 1.45)
                      .copyWith(fontWeight: FontWeight.w400)),
              if (src != null) ...[
                const SizedBox(height: 4.0),
                Text(src, style: _t(12.5, color: _ink3)),
              ],
            ]),
          ),
        ]),
      ),
    ]);
  }

  /// 3 ข้อของบัตรคัดกรอง: แตะ = แผ่นล่างเลือกข้อที่พบ · แถวบอกผลที่ได้ หรือข้อที่เลือกแล้ว
  List<Widget> _admEsiRows() {
    final lv = _admWithVs(_triAdvise).$1;
    final life = [
      for (final (o, _) in _triLifeOpts)
        if (_triRisk.contains(o)) o
    ];
    final risk = [
      for (final (o, _) in _triRiskOpts)
        if (_triRisk.contains(o)) o
    ];
    final acts = [for (final a in _triAct) a == 'ไม่มี' ? 'ไม่มีกิจกรรม' : a];
    void riskToggle(String o) =>
        setState(() => _triRisk.remove(o) ? null : _triRisk.add(o));
    Widget row(int n, String title, List<String> on, String empty,
            VoidCallback tap) =>
        _gListRow(
          first: true,
          inset: 16.0,
          lead: Container(
            width: 40.0,
            height: 40.0,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: Color(0xFFD2E3FD), shape: BoxShape.circle),
            child: Text('$n',
                style: _num(17.0,
                    color: const Color(0xFF1967D3), weight: FontWeight.w500)),
          ),
          title: title,
          sub: empty,
          subRow: on.isEmpty
              ? null
              : Text(on.join(', '),
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: _t(14.0, color: _ink2, height: 1.45)
                      .copyWith(fontWeight: FontWeight.w400)),
          alignTop: on.isNotEmpty,
          onTap: tap,
        );
    final hint = _triFastHint();
    final hintId = hint?.$2.toLowerCase();
    return [
      row(
          1,
          'จะเสียชีวิต ต้องช่วยทันที',
          life,
          'พบข้อใดข้อหนึ่ง = ESI 1',
          () => _admPickSheet(
                title: 'จะเสียชีวิต ต้องช่วยทันที',
                sub: 'พบข้อใดข้อหนึ่ง = ESI 1',
                groups: [_triLifeOpts],
                isOn: _triRisk.contains,
                empty: 'ไม่พบข้อใด',
                toggle: riskToggle,
              )),
      row(
          2,
          'เสี่ยง ซึม ปวด',
          risk,
          'พบข้อใดข้อหนึ่ง = ESI 2',
          () => _admPickSheet(
                title: 'เสี่ยง ซึม ปวด',
                sub: 'พบข้อใดข้อหนึ่ง = ESI 2',
                groups: [_triRiskOpts],
                isOn: _triRisk.contains,
                empty: 'ไม่พบข้อใด',
                toggle: riskToggle,
              )),
      // อาการสำคัญเข้าข่าย Fast track แต่ยังไม่เปิดแฟ้ม = เตือนให้ยืนยัน
      if (hint != null &&
          !_triRisk.contains('Fast track') &&
          !_triFt.containsKey(hintId))
        _gListRow(
          first: true,
          inset: 16.0,
          lead: const SizedBox(
              width: 40.0,
              child: Icon(Icons.bolt_rounded, size: 24.0, color: _ftRed)),
          title: 'เข้าข่าย Fast track ${hint.$2}',
          sub: 'จากอาการ "${hint.$1}" แตะเพื่อเปิด',
          onTap: () => _triFtToggle(hintId!, true),
        ),
      row(
          3,
          'กิจกรรมที่คาดว่าต้องทำ',
          acts,
          (lv ?? 9) <= 2
              ? 'ไม่ต้องเลือก ได้ ESI $lv แล้ว'
              : 'มากกว่า 1 = ESI 3, 1 = ESI 4, ไม่มี = ESI 5',
          () => _admPickSheet(
                title: 'กิจกรรมที่คาดว่าต้องทำ',
                sub: 'มากกว่า 1 = ESI 3, 1 = ESI 4, ไม่มี = ESI 5',
                groups: [
                  [for (final a in _triActOpts) (a, null)],
                  [('ไม่มี', null)],
                ],
                label: (a) => a == 'ไม่มี'
                    ? 'ไม่มีกิจกรรม (มาตามนัด ขอใบรับรองแพทย์)'
                    : a,
                note: 'นับตามชนิด เลือดกับปัสสาวะ = Lab 1 อย่าง '
                    'หัตถการใหญ่ (ให้ยานอนหลับ) นับ 2\n'
                    'ไม่นับ DTX ข้างเตียง ยากิน วัคซีนบาดทะยัก ทำแผลธรรมดา เฝือก',
                isOn: _triAct.contains,
                toggle: _triActToggle,
              )),
    ];
  }

  // ---- หน้า 4 สรุปก่อนบันทึก · แตะแถว = กลับไปแก้หน้านั้น
  List<Widget> _admPageReview() {
    void go(int p) {
      HapticFeedback.selectionClick();
      setState(() => _admPage = p);
    }

    int? sc(String? x) =>
        x == null || x.startsWith('C') ? null : int.tryParse(x.substring(1, 2));
    final (e, v, m) = (sc(_triE), sc(_triV), sc(_triM));
    String? eye(String s) => _triPupil[s] == null
        ? null
        : '${_triPupil[s]} มม. ${_triPupil['${s}r'] ?? ''}'.trim();
    final cc = [..._qCc, _regCtl('cc').text.trim()]
        .where((x) => x.isNotEmpty)
        .join(', ');
    final pain = _triPain;
    Widget row(String k, String? val, int p, [String hint = 'ยังไม่ระบุ']) =>
        _phFieldBox(k, val, () => go(p), hint: hint);
    // ไม่ได้ติ๊ก ≠ ประเมินแล้วไม่พบ: บอกตามจริงว่าไม่ได้เลือก
    Widget found(String k, List<String> on) =>
        row(k, on.join(', '), 2, 'ไม่ได้เลือก');
    return [
      _admHead('ระดับที่แนะนำ', first: true),
      _admEsiCard(),
      _admHead('อาการสำคัญ'),
      _admGroup([
        row('ประเภทผู้ป่วย', _triType.join(', '), 0),
        row('อาการสำคัญ', cc, 0),
        row(
            'Fast track',
            _triFt.isEmpty
                ? 'ไม่ได้เปิด'
                : [
                    for (final id in _triFt.keys)
                      erFastTrackById(id)?.name ?? id
                  ].join(', '),
            0),
      ]),
      _admHead('ระดับความรู้สึกตัว'),
      _admGroup([
        row('ความรู้สึกตัว', _triLoc, 1),
        row(
            'GCS',
            e == null || v == null || m == null
                ? switch (_triGcsClosed()) {
                    final s? => '$s ตาบวมปิด ไม่มีคะแนนรวม',
                    _ => null,
                  }
                : '${e + v + m}/15 (E$e V$v M$m)',
            1),
        row(
            'รูม่านตา',
            [
              if (eye('R') case final r?) 'ขวา $r',
              if (eye('L') case final l?) 'ซ้าย $l',
            ].join(', '),
            1),
        row(
            'ความปวด',
            pain == null
                ? null
                : '$pain/10 ${_TriagePagePart._painBands.firstWhere((b) => pain >= b.$1 && pain <= b.$2).$3}',
            1),
      ]),
      _admHead('ความเร่งด่วน'),
      _admGroup([
        found('จะเสียชีวิต ต้องช่วยทันที', [
          for (final (o, _) in _triLifeOpts)
            if (_triRisk.contains(o)) o
        ]),
        found('เสี่ยง ซึม ปวด', [
          for (final (o, _) in _triRiskOpts)
            if (_triRisk.contains(o)) o
        ]),
        row(
            'กิจกรรมที่คาดว่าต้องทำ',
            [for (final a in _triAct) a == 'ไม่มี' ? 'ไม่มีกิจกรรม' : a]
                .join(', '),
            2),
      ]),
    ];
  }

  /// ความรู้สึกตัว → ลืมตา (E) → พูด (V) → เคลื่อนไหว (M) ในแผ่นเดียว
  /// เลือกแล้วเลื่อนไปข้อถัดไปเอง ข้อสุดท้ายปิดแผ่น (ผู้ใช้ 2026-12-22 "auto เปิดไปอันถัดไปเลยสิ")
  /// เนื้อหาสูงเท่ากันทุกข้อ แผ่นจึงไม่กระโดด · [at] = ข้อที่เริ่ม
  void _admNeuroSheet(int at, VoidCallback syncGcs) {
    HapticFeedback.selectionClick();
    const names = [
      'ความรู้สึกตัว',
      'การลืมตา (E)',
      'การพูด (V)',
      'การเคลื่อนไหว (M)'
    ];
    const bodyH = 284.0;
    var i = at;
    var fwd = true;
    // กำลังรอเลื่อนไปข้อถัดไป: แตะซ้ำระหว่างนี้ไม่ข้ามสองข้อ
    var moving = false;
    String? value(int k) => [_triLoc, _triE, _triV, _triM][k];
    void put(int k, String? v) => setState(() {
          switch (k) {
            case 0:
              _triLoc = v;
            case 1:
              _triE = v;
            case 2:
              _triV = v;
            default:
              _triM = v;
          }
          syncGcs();
        });
    _placedSheet<void>(
      context: context,
      cardColor: _phBg,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        void go(int to) {
          if (to >= names.length) return Navigator.pop(ctx);
          setS(() {
            fwd = to > i;
            i = to;
          });
        }

        // โชว์ข้อที่เลือกครู่หนึ่งก่อน แล้วค่อยเลื่อน
        Future<void> pick(String v) async {
          if (moving) return;
          moving = true;
          put(i, v);
          setS(() {});
          await Future<void>.delayed(const Duration(milliseconds: 280));
          moving = false;
          if (ctx.mounted) go(i + 1);
        }

        final cur = value(i);
        final body = i == 0
            ? _admGroup([
                for (final o in _triLocOpts)
                  InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      pick(o);
                    },
                    child: SizedBox(
                      height: 56.0,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Row(children: [
                          Expanded(
                              child:
                                  Text(o, style: _t(15.0, color: _inkTitle))),
                          _radioRing(o == cur),
                        ]),
                      ),
                    ),
                  ),
              ])
            : _gcsRow(names[i], const ['', 'E', 'V', 'M'][i],
                [_triEOpts, _triVOpts, _triMOpts][i - 1], cur, pick,
                tileH: (bodyH - 6.0) / 2);
        return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24.0, 20.0, 12.0, 12.0),
                child: Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(names[i], style: _t(20.0, color: _inkTitle)),
                          Text('ข้อ ${i + 1} จาก ${names.length}',
                              style: _t(13.0, color: _ink3)),
                        ]),
                  ),
                  if (cur != null)
                    TextButton(
                        onPressed: () {
                          if (moving) return;
                          HapticFeedback.selectionClick();
                          put(i, null);
                          setS(() {});
                        },
                        child: Text('ล้าง', style: _t(14.0, color: _ink2))),
                  IconButton(
                      tooltip: 'ปิด',
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: _ink2)),
                ]),
              ),
              SizedBox(
                height: bodyH,
                child: ClipRect(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (c, old) => Stack(
                        alignment: Alignment.topCenter,
                        children: [...old, if (c != null) c]),
                    // ข้อใหม่เข้าจากด้านที่ไป ข้อเก่าออกอีกด้าน
                    transitionBuilder: (c, a) {
                      final isNew = c.key == ValueKey('neuro-$i');
                      final dx = (isNew ? 1.0 : -1.0) * (fwd ? 1.0 : -1.0);
                      return SlideTransition(
                        position:
                            Tween(begin: Offset(dx, 0.0), end: Offset.zero)
                                .animate(a),
                        child: c,
                      );
                    },
                    child: Padding(
                      key: ValueKey('neuro-$i'),
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: body,
                    ),
                  ),
                ),
              ),
              // ปุ่มรอง (สีอ่อน): ทางหลักคือแตะเลือกแล้วไปเอง
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(children: [
                  if (i > 0) ...[
                    Tooltip(
                      message: 'ข้อก่อนหน้า',
                      child: Material(
                        color: const Color(0xFFDBE5FC),
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            if (moving) return;
                            HapticFeedback.selectionClick();
                            go(i - 1);
                          },
                          child: const SizedBox.square(
                            dimension: 48.0,
                            child: Icon(Icons.arrow_back_rounded,
                                size: 22.0, color: _blue),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10.0),
                  ],
                  Expanded(
                    child: SizedBox(
                      height: 48.0,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFDBE5FC),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(100.0)),
                        ),
                        onPressed: () {
                          if (moving) return;
                          HapticFeedback.selectionClick();
                          go(i + 1);
                        },
                        child: Text(
                            i == names.length - 1
                                ? 'เสร็จ'
                                : cur == null
                                    ? 'ข้ามข้อนี้'
                                    : 'ถัดไป',
                            style: _t(15.0, color: _blue)),
                      ),
                    ),
                  ),
                ]),
              ),
            ]);
      }),
    );
  }

  /// แผ่นล่างเลือกหลายข้อ (แบบแผ่น "อาการที่พบ"): หัวข้อ + × · แถวในการ์ดขาว ติ๊กขวา · ปุ่มยืนยัน
  /// [locked] = ข้อที่ระบบคำนวณให้ เอาออกเองไม่ได้ · [note] = คำอธิบายใต้รายการ
  void _admPickSheet({
    required String title,
    required String sub,
    required List<List<(String, IconData?)>> groups,
    required bool Function(String) isOn,
    required void Function(String) toggle,
    bool Function(String)? locked,
    String Function(String)? label,
    String? note,
    // คำบนปุ่มตอนยังไม่เลือกข้อใด
    String empty = 'เสร็จ',
  }) {
    HapticFeedback.selectionClick();
    _placedSheet<void>(
      context: context,
      cardColor: _phBg,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final n =
            [for (final g in groups) ...g].where((o) => isOn(o.$1)).length;
        return ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.85),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24.0, 20.0, 12.0, 8.0),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: _t(20.0, color: _inkTitle)),
                            Text(sub, style: _t(13.0, color: _ink3)),
                          ]),
                    ),
                    IconButton(
                        tooltip: 'ปิด',
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded, color: _ink2)),
                  ]),
                ),
                Flexible(
                  // ขอบล่างจาง = เห็นว่ารายการยังเลื่อนต่อได้
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (r) => LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white,
                        Colors.white,
                        Colors.white.withValues(alpha: 0.0)
                      ],
                      stops: [
                        0.0,
                        (1.0 - 24.0 / r.height).clamp(0.0, 1.0),
                        1.0
                      ],
                    ).createShader(r),
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 24.0),
                      children: [
                        for (final (i, g) in groups.indexed) ...[
                          if (i > 0) const SizedBox(height: 12.0),
                          _admGroup([
                            for (final (o, ic) in g)
                              InkWell(
                                onTap: (locked?.call(o) ?? false)
                                    ? null
                                    : () {
                                        HapticFeedback.selectionClick();
                                        toggle(o);
                                        setS(() {});
                                      },
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(minHeight: 56.0),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16.0, vertical: 8.0),
                                    child: Row(children: [
                                      if (ic != null) ...[
                                        _pickIcon(ic),
                                        const SizedBox(width: 14.0),
                                      ],
                                      Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(label?.call(o) ?? o,
                                                  style: _t(15.0,
                                                      color: _inkTitle)),
                                              if (locked?.call(o) ?? false)
                                                Text('ระบบคำนวณให้',
                                                    style:
                                                        _t(12.5, color: _ink3)),
                                            ]),
                                      ),
                                      const SizedBox(width: 12.0),
                                      _QCheck(on: isOn(o), color: _blue),
                                    ]),
                                  ),
                                ),
                              ),
                          ]),
                        ],
                        if (note != null)
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(4.0, 12.0, 4.0, 0.0),
                            child: Text(note,
                                style: _t(12.5, color: _ink3, height: 1.45)),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
                  child: SizedBox(
                    height: 52.0,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _blue,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100.0)),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(ctx);
                      },
                      child: Text(n == 0 ? empty : 'ยืนยัน $n ข้อ',
                          style: _t(15.0, color: Colors.white)),
                    ),
                  ),
                ),
              ]),
        );
      }),
    );
  }
}
