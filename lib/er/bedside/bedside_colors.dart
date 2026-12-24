// ตั้งค่าสีประจำแต่ละระดับ ESI เอง (ผู้ใช้ 2026-12-21 "ทำหน้าตั้งค่าให้ custom สีแต่ละ level เองได้ไปเลย")
// อยู่ในหน้าตั้งค่า (bedside_settings.dart) · ปรับแล้วป้ายเปลี่ยนทันที · จำไว้ในเครื่อง (shared_preferences)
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

/// ปรับสีเป็นค่าร่าง (เขียนลงเครื่องตอนกดบันทึกในหน้าตั้งค่า)
void _setEsiColor(int esi, Color? c) {
  final m = {...bedsideEsiColors.value};
  c == null ? m.remove(esi) : m[esi] = c;
  bedsideEsiColors.value = m;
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

/// ปรับสีของระดับหนึ่ง (อยู่ในหน้าตั้งค่า)
class _EsiColorEditor extends StatelessWidget {
  const _EsiColorEditor({required this.esi});

  final int esi;

  /// ปรับสีของระดับที่เลือก: ชื่อระดับ → เฉด ความสด ความสว่าง → ชุดสี → รหัสสี + contrast
  @override
  Widget build(BuildContext context) {
    final e = esi;
    final c = _esiTone(e).color;
    final hsv = HSVColor.fromColor(c);
    final cr = _contrastOnWhiteText(c);
    final pass = cr >= 3.0;
    void set(HSVColor h) => _setEsiColor(e, h.toColor());
    final hex =
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                  data: const SliderThemeData(
                    trackHeight: 12.0,
                    activeTrackColor: Colors.transparent,
                    inactiveTrackColor: Colors.transparent,
                    overlayColor: Color(0x14000000),
                    thumbColor: Colors.white,
                    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 11.0),
                  ),
                  child: Slider(value: v.clamp(0.0, 1.0), onChanged: onChanged),
                ),
              ]),
            ),
          ),
        ]),
      );
}
