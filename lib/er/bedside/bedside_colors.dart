// ตั้งค่าสีประจำแต่ละระดับ ESI เอง (ผู้ใช้ 2026-12-21 "ทำหน้าตั้งค่าให้ custom สีแต่ละ level เองได้ไปเลย")
// เปิดจากเมนูช่วยเหลือ · ปรับแล้วป้ายเปลี่ยนทันที · จำไว้ในเครื่อง (shared_preferences)
part of 'bedside_display.dart';

/// สีตั้งต้นของแต่ละระดับ (ค่าที่ใช้มาตลอด)
const Map<int, Color> kEsiDefaultColors = {
  1: Color(0xFFA50021),
  2: Color(0xFFFF5733),
  3: Color(0xFFFFBC00),
  4: Color(0xFF006233),
  5: Color(0xFF06418F),
};

const Map<int, String> _kEsiLabels = {
  1: 'ฉุกเฉินวิกฤต',
  2: 'ฉุกเฉินมาก',
  3: 'เร่งด่วน',
  4: 'เร่งด่วนน้อย',
  5: 'ไม่เร่งด่วน',
};

/// สีที่ผู้ใช้ตั้งเอง (ระดับที่ไม่มีในนี้ = สีตั้งต้น) · ป้ายฟังค่านี้แล้ววาดใหม่ทันที
final ValueNotifier<Map<int, Color>> bedsideEsiColors =
    ValueNotifier<Map<int, Color>>(const {});

const String _kEsiColorsKey = 'bedside_esi_colors';

/// อ่านสีที่ตั้งไว้ในเครื่อง (รูปแบบ "1:FFA50021,3:FF..." )
Future<void> loadBedsideEsiColors() async {
  try {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kEsiColorsKey);
    if (raw == null || raw.isEmpty) return;
    final m = <int, Color>{};
    for (final part in raw.split(',')) {
      final kv = part.split(':');
      if (kv.length != 2) continue;
      final k = int.tryParse(kv[0]);
      final v = int.tryParse(kv[1], radix: 16);
      if (k != null && v != null && k >= 1 && k <= 5) m[k] = Color(v);
    }
    bedsideEsiColors.value = m;
  } catch (_) {}
}

Future<void> _saveEsiColors() async {
  try {
    final p = await SharedPreferences.getInstance();
    final m = bedsideEsiColors.value;
    if (m.isEmpty) {
      await p.remove(_kEsiColorsKey);
    } else {
      await p.setString(
          _kEsiColorsKey,
          [
            for (final e in m.entries)
              '${e.key}:${e.value.toARGB32().toRadixString(16).padLeft(8, '0')}'
          ].join(','));
    }
  } catch (_) {}
}

void _setEsiColor(int esi, Color? c) {
  final m = {...bedsideEsiColors.value};
  c == null ? m.remove(esi) : m[esi] = c;
  bedsideEsiColors.value = m;
  _saveEsiColors();
}

/// contrast ตามสูตร WCAG ของตัวขาวบนสี [c]
double _contrastOnWhiteText(Color c) {
  final l = c.computeLuminance();
  return 1.05 / (l + 0.05);
}

/// ชุดสีสำเร็จรูปให้เลือกเร็ว (โทนที่ใช้กับระดับความเร่งด่วนทั่วไป)
const List<Color> _kPresets = [
  Color(0xFFA50021),
  Color(0xFFD93025),
  Color(0xFFFF4B4B),
  Color(0xFFFF5733),
  Color(0xFFFF9600),
  Color(0xFFFFBC00),
  Color(0xFFFFD43B),
  Color(0xFF58CC02),
  Color(0xFF1B7034),
  Color(0xFF006233),
  Color(0xFF1CB0F6),
  Color(0xFF1A73E8),
  Color(0xFF06418F),
  Color(0xFFA560E8),
  Color(0xFF5F6368),
];

/// หน้าตั้งค่าสีประจำระดับ: ซ้าย = รายการ 5 ระดับ · ขวา = ตัวอย่าง + ปรับสี
class BedsideColorSettings extends StatefulWidget {
  const BedsideColorSettings({super.key, this.initial = 3});

  final int initial;

  @override
  State<BedsideColorSettings> createState() => _BedsideColorSettingsState();
}

class _BedsideColorSettingsState extends State<BedsideColorSettings> {
  late int _sel = widget.initial.clamp(1, 5);

  @override
  void initState() {
    super.initState();
    bedsideEsiColors.addListener(_changed);
  }

  @override
  void dispose() {
    bedsideEsiColors.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Color _colorOf(int e) => bedsideEsiColors.value[e] ?? kEsiDefaultColors[e]!;

  /// คืนค่าเริ่มต้นทุกระดับ: ถามก่อน (ยกเลิก + คืนค่า สีแดง)
  Future<void> _restoreAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('คืนค่าสีเริ่มต้นทุกระดับ',
            style: _bs(18.0, FontWeight.w700, color: _kInk)),
        content: Text('สีที่ปรับไว้ของทุกระดับจะกลับเป็นสีเริ่มต้น',
            style: _bs(15.0, FontWeight.w500, color: _kGrey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child:
                Text('ยกเลิก', style: _bs(15.0, FontWeight.w500, color: _kInk)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('คืนค่า',
                style: _bs(15.0, FontWeight.w700, color: _kFtRed)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    bedsideEsiColors.value = const {};
    _saveEsiColors();
  }

  /// แนวนอน: แถบบน (กลับ ชื่อหน้า ปุ่มคืนค่าเริ่มต้น) · ซ้าย = ตัวอย่างป้ายจริงย่อ + เลือกระดับ
  /// · ขวา = ปรับสี (ผู้ใช้ 2026-12-21 "ผมต้องการให้เห็น preview ของจริงด้วย และมีปุ่ม restore to default")
  @override
  Widget build(BuildContext context) {
    final custom = bedsideEsiColors.value.isNotEmpty;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4.0, 4.0, 16.0, 0.0),
            child: Row(children: [
              IconButton(
                tooltip: 'กลับ',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded, color: _kInk),
              ),
              Text('สีประจำระดับ ESI',
                  style: _bs(20.0, FontWeight.w700, color: _kInk)),
              const Spacer(),
              // ปุ่มคืนค่าเริ่มต้น (Duolingo ขาว ขอบเทา) · ยังไม่ได้ปรับ = จาง แตะไม่ได้
              Opacity(
                opacity: custom ? 1.0 : 0.45,
                child: GestureDetector(
                  onTap: custom ? _restoreAll : null,
                  child: Container(
                    height: 38.0,
                    padding: const EdgeInsets.symmetric(horizontal: 14.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(color: _kEdge, width: 2.0),
                      boxShadow: const [
                        BoxShadow(color: _kEdge, offset: Offset(0.0, 3.0)),
                      ],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.restart_alt_rounded,
                          size: 20.0, color: _kInk),
                      const SizedBox(width: 6.0),
                      Text('คืนค่าเริ่มต้น',
                          style: _bs(14.0, FontWeight.w700, color: _kInk)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 6.0, 16.0, 10.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 11,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(child: _realPreview()),
                        const SizedBox(height: 10.0),
                        _levelChips(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16.0),
                  Expanded(
                    flex: 8,
                    child: SingleChildScrollView(child: _controls(_sel)),
                  ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }

  /// ตัวอย่างของจริง: หน้าป้ายเตียงตัวจริงย่อขนาด ระดับที่เลือก สีที่ปรับ (แตะไม่ได้)
  Widget _realPreview() => AspectRatio(
        aspectRatio: _kW / _kH,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: _kEdge, width: 2.0),
          ),
          clipBehavior: Clip.antiAlias,
          child: IgnorePointer(
            child: BedsideDisplay(
              key: ValueKey('preview-$_sel'),
              esi: _sel,
              fastTracks: const [],
              preview: true,
            ),
          ),
        ),
      );

  /// เลือกระดับ: ชิป ESI 1–5 พร้อมวงสีปัจจุบัน · เลือกอยู่ = ขอบฟ้าพื้นฟ้าอ่อน (Duolingo)
  Widget _levelChips() => Wrap(spacing: 8.0, runSpacing: 8.0, children: [
        for (var e = 1; e <= 5; e++)
          GestureDetector(
            onTap: () => setState(() => _sel = e),
            child: Container(
              height: 40.0,
              padding: const EdgeInsets.symmetric(horizontal: 10.0),
              decoration: BoxDecoration(
                color: _sel == e ? _kSelFill : Colors.white,
                borderRadius: BorderRadius.circular(12.0),
                border:
                    Border.all(color: _sel == e ? _kSel : _kEdge, width: 2.0),
                boxShadow: [
                  BoxShadow(
                      color: _sel == e ? _kSel : _kEdge,
                      offset: const Offset(0.0, 3.0)),
                ],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 18.0,
                  height: 18.0,
                  decoration:
                      BoxDecoration(color: _colorOf(e), shape: BoxShape.circle),
                ),
                const SizedBox(width: 6.0),
                Text('ESI $e', style: _bs(14.0, FontWeight.w700, color: _kInk)),
              ]),
            ),
          ),
      ]);

  /// ปรับสีของระดับที่เลือก: ชื่อระดับ → เฉด ความสด ความสว่าง → ชุดสี → รหัสสี + contrast
  Widget _controls(int e) {
    final c = _colorOf(e);
    final hsv = HSVColor.fromColor(c);
    final cr = _contrastOnWhiteText(c);
    final pass = cr >= 3.0;
    void set(HSVColor h) => _setEsiColor(e, h.toColor());
    final hex =
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text('ESI $e ${_kEsiLabels[e]}',
              style: _bs(16.0, FontWeight.w700, color: _kInk)),
          const Spacer(),
          if (bedsideEsiColors.value.containsKey(e))
            GestureDetector(
              onTap: () => _setEsiColor(e, null),
              child: Text('คืนค่าเดิมระดับนี้',
                  style: _bs(13.0, FontWeight.w500, color: _kGrey)
                      .copyWith(decoration: TextDecoration.underline)),
            ),
        ]),
        const SizedBox(height: 6.0),
        _slider(
          'เฉดสี',
          hsv.hue / 360.0,
          [
            for (var i = 0; i <= 6; i++)
              HSVColor.fromAHSV(1.0, i * 60.0, 1.0, 1.0).toColor()
          ],
          (v) => set(hsv.withHue(v * 360.0)),
        ),
        _slider(
          'ความสด',
          hsv.saturation,
          [
            hsv.withSaturation(0.0).toColor(),
            hsv.withSaturation(1.0).toColor()
          ],
          (v) => set(hsv.withSaturation(v)),
        ),
        _slider(
          'ความสว่าง',
          hsv.value,
          [Colors.black, hsv.withValue(1.0).toColor()],
          (v) => set(hsv.withValue(v)),
        ),
        const SizedBox(height: 6.0),
        Wrap(spacing: 6.0, runSpacing: 6.0, children: [
          for (final p in _kPresets)
            GestureDetector(
              key: ValueKey('preset-${p.toARGB32()}'),
              onTap: () => _setEsiColor(e, p),
              child: Container(
                width: 26.0,
                height: 26.0,
                decoration: BoxDecoration(
                  color: p,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color:
                          p.toARGB32() == c.toARGB32() ? _kInk : Colors.white,
                      width: 3.0),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 10.0),
        Text(hex, style: _bs(15.0, FontWeight.w700, color: _kInk)),
        const SizedBox(height: 2.0),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(pass ? Icons.check_circle_rounded : Icons.error_rounded,
              size: 16.0, color: pass ? _kDone : _kFtRed),
          const SizedBox(width: 4.0),
          Expanded(
            child: Text(
                'ตัวขาวบนสีนี้ ${cr.toStringAsFixed(2)}:1 ${pass ? 'ผ่าน' : 'ไม่ผ่าน'} WCAG ตัวใหญ่ (3:1)',
                style:
                    _bs(13.0, FontWeight.w500, color: pass ? _kGrey : _kFtRed)),
          ),
        ]),
      ],
    );
  }

  /// แถบเลื่อนพื้นไล่สี: ป้ายซ้าย + แถบ
  Widget _slider(String label, double v, List<Color> colors,
          ValueChanged<double> onChanged) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 2.0),
        child: Row(children: [
          SizedBox(
            width: 70.0,
            child:
                Text(label, style: _bs(14.0, FontWeight.w500, color: _kGrey)),
          ),
          Expanded(
            child: SizedBox(
              height: 34.0,
              child: Stack(alignment: Alignment.center, children: [
                Container(
                  height: 12.0,
                  margin: const EdgeInsets.symmetric(horizontal: 12.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6.0),
                    gradient: LinearGradient(colors: colors),
                  ),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 12.0,
                    activeTrackColor: Colors.transparent,
                    inactiveTrackColor: Colors.transparent,
                    overlayColor: const Color(0x14000000),
                    thumbColor: Colors.white,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 11.0),
                  ),
                  child: Slider(value: v.clamp(0.0, 1.0), onChanged: onChanged),
                ),
              ]),
            ),
          ),
        ]),
      );
}
