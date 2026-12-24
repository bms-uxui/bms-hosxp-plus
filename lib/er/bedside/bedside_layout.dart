// รูปแบบหน้าจอป้ายเตียง 2 แบบ ผู้ใช้เลือกเองได้ในหน้าตั้งค่า (จำไว้ในเครื่อง)
// ที่มา: feedback ว่าเลขเตียงเล็ก (ผู้ใช้ 2026-12-24 "ทำ 2 layout ให้ผู้ใช้เลือกใช้ได้เอง")
part of 'bedside_display.dart';

enum BedsideLayout {
  /// เลขเตียงมุมขวาบน การ์ดงานเรียงแนวนอนด้านล่าง
  cardsBelow,

  /// เลขเตียงมุมซ้ายล่าง การ์ดงานเรียงลงด้านขวา
  cardsRight,
}

const Map<BedsideLayout, String> _kLayoutNames = {
  BedsideLayout.cardsBelow: 'การ์ดด้านล่าง',
  BedsideLayout.cardsRight: 'การ์ดด้านขวา',
};

/// รูปแบบที่ใช้อยู่ · ป้ายฟังค่านี้แล้ววาดใหม่ทันที
final ValueNotifier<BedsideLayout> bedsideLayout =
    ValueNotifier<BedsideLayout>(BedsideLayout.cardsBelow);

/// สายรัด ESI แสดงชื่อระดับต่อท้ายไหม: ปิด = "ESI 3" · เปิด = "ESI 3 เร่งด่วน"
/// (ผู้ใช้ 2026-12-24 "เอาแค่ level esi x และทำให้ตั้งค่าการแสดง label esi x {label} ได้")
final ValueNotifier<bool> bedsideEsiLabel = ValueNotifier<bool>(false);

/// ปิดชื่อผู้ป่วยไหม: ปิดอยู่ = ชื่อจริง "นายสมชาย" · เปิด = "นายส*** ม***" และ HN เหลือ 4 ตัวท้าย
/// (ผู้ใช้ 2026-12-24 "1. แสดงแค่ชื่อจริง 2. ปิดชื่อและนามสกุล แสดงเป็นตามรูปนี้" รูปมี HN ••••9739)
final ValueNotifier<bool> bedsideMaskName = ValueNotifier<bool>(false);

/// ตัวแรกของคำ + *** (จำนวนดอกจันคงที่ ไม่บอกความยาวชื่อ)
/// ขึ้นต้นด้วยสระหน้า (เ แ โ ใ ไ) = เก็บพยัญชนะตัวถัดไปด้วย เช่น เก***
String _maskWord(String w) {
  if (w.isEmpty) return '';
  final n = 'เแโใไ'.contains(w[0]) && w.length > 1 ? 2 : 1;
  return '${w.substring(0, n)}***';
}

/// ไม่เว้นวรรคหลังคำนำหน้า เว้นเฉพาะระหว่างชื่อกับนามสกุล (หลักเกณฑ์การเว้นวรรค
/// ราชบัณฑิตฯ ข้อ ๒.๑ และ ๑.๒.๒ เช่น "นายเสริม วินิจฉัยกุล")
String _bedsideName(BedsidePatient p, bool mask) => mask
    ? '${p.prefix}${_maskWord(p.firstName)} ${_maskWord(p.lastName)}'
        .trimRight()
    : '${p.prefix}${p.firstName}';

String _bedsideHn(BedsidePatient p, bool mask) =>
    mask && p.hn.length > 4 ? '••••${p.hn.substring(p.hn.length - 4)}' : p.hn;

const String _kMaskNameKey = 'bedside_mask_name';
const String _kLayoutKey = 'bedside_layout',
    _kEsiLabelKey = 'bedside_esi_label';

Future<void> loadBedsideLayout() async {
  try {
    final p = await SharedPreferences.getInstance();
    bedsideEsiLabel.value = p.getBool(_kEsiLabelKey) ?? false;
    bedsideMaskName.value = p.getBool(_kMaskNameKey) ?? false;
    final v = BedsideLayout.values.asNameMap()[p.getString(_kLayoutKey)];
    if (v != null) bedsideLayout.value = v;
  } catch (_) {}
}

/// ค่าทั้งหมดของหน้าตั้งค่า: ระหว่างปรับ ป้ายใช้ค่าร่างทันที (เห็นในภาพตัวอย่าง)
/// เขียนลงเครื่องเมื่อกดบันทึก · ออกโดยไม่บันทึก = กลับไปใช้ [use] ของชุดเดิม
class _BedsidePrefs {
  const _BedsidePrefs({
    this.layout = BedsideLayout.cardsBelow,
    this.maskName = false,
    this.esiLabel = false,
    this.colors = const {},
  });

  /// ค่าเริ่มต้นของแอป
  static const defaults = _BedsidePrefs();

  static _BedsidePrefs now() => _BedsidePrefs(
        layout: bedsideLayout.value,
        maskName: bedsideMaskName.value,
        esiLabel: bedsideEsiLabel.value,
        colors: bedsideEsiColors.value,
      );

  final BedsideLayout layout;
  final bool maskName, esiLabel;
  final Map<int, Color> colors;

  bool same(_BedsidePrefs o) =>
      layout == o.layout &&
      maskName == o.maskName &&
      esiLabel == o.esiLabel &&
      mapEquals(colors, o.colors);

  void use() {
    bedsideLayout.value = layout;
    bedsideMaskName.value = maskName;
    bedsideEsiLabel.value = esiLabel;
    bedsideEsiColors.value = colors;
  }

  Future<void> save() async {
    use();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kLayoutKey, layout.name);
      await p.setBool(_kMaskNameKey, maskName);
      await p.setBool(_kEsiLabelKey, esiLabel);
    } catch (_) {}
    await _saveEsiColors();
  }
}
