// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

// ------------------------------------------------ หน้าคัดกรอง (พยาบาลคัดกรอง)
// งานเดียว: ตัดสินระดับ ESI ให้เร็ว แล้วส่งเข้าห้องตรวจ
// ซ้าย = ข้อมูลจากหน้าลงทะเบียน (ไม่ถามซ้ำ) · กลาง = วัดและประเมิน
// ขวา = ESI ที่ระบบแนะนำ + เหตุผล พยาบาลยืนยันเสมอ
// เกณฑ์ตามบัตร "การคัดแยกระดับความรุนแรง ESI 5 ระดับ"
// (MOPH ED Triage กรมการแพทย์ กระทรวงสาธารณสุข 2561) กติกาข้อ 51

/// ขั้น 1 จะเสียชีวิต ต้องช่วยทันที → ESI 1 (ส่วนที่เป็นตัวเลขคำนวณจาก V/S)
const List<(String, IconData)> _triLifeOpts = [
  ('ต้อง CPR', Icons.monitor_heart_rounded),
  ('ต้องใส่ท่อช่วยหายใจ', Icons.air_rounded),
  ('ต้องใส่ ICD', Icons.medical_services_rounded),
  ('หยุดหายใจ (Apnea)', Icons.do_not_disturb_on_rounded),
  ('หัวใจเต้นผิดจังหวะ', Icons.favorite_rounded),
  ('ชัก', Icons.bolt_rounded),
  ('น้ำตาลในเลือดต่ำ', Icons.water_drop_rounded),
  ('กินยาเกินขนาด', Icons.medication_rounded),
  ('Trauma ต้องให้สารน้ำ', Icons.car_crash_rounded),
  ('ตกที่สูงและซึม', Icons.stairs_rounded),
  ('แพ้รุนแรง (Anaphylaxis)', Icons.coronavirus_rounded),
];

/// ขั้น 2 เสี่ยง ซึม ปวด → ESI 2 (GCS 9–12, ปวด ≥ 7, ไข้ทารก คำนวณให้)
const List<(String, IconData)> _triRiskOpts = [
  ('Fast track', Icons.bolt_rounded),
  ('ซึม สับสน', Icons.psychology_alt_rounded),
  ('เสี่ยงต่อการฆ่าตัวตาย', Icons.report_rounded),
  ('เข็มทิ่มตำ เจ้าหน้าที่', Icons.vaccines_rounded),
  ('ได้ยาเคมีบำบัดแล้วมีไข้', Icons.thermostat_rounded),
  ('ถูกข่มขืน', Icons.shield_rounded),
];

/// อาการสำคัญที่เข้าข่าย Fast track: (คำในอาการ, ชื่อ fast track)
/// จากการทดสอบกับข้อมูลจริง เคสที่ควรเป็น ESI 2 แต่หลุดเป็น 3 ส่วนใหญ่คือ
/// เจ็บหน้าอกกับอาการ stroke ระบบจึงเตือนให้ติ๊ก (พยาบาลยืนยันเอง)
/// Fast track ที่เปิดในหน้าคัดกรองนี้: รหัสแฟ้ม → เวลาเปิด (ส่งต่อไป _ftOpened ตอนส่ง)
final Map<String, DateTime> _triFt = {};

/// การ์ด Fast track ในหน้าคัดกรอง (แบนเนอร์ ESI แตะแล้วเลื่อนมาหา)
final GlobalKey _triFtKey = GlobalKey();

/// เกณฑ์ที่ใช้เปิดแฟ้ม fast track ต่อเคส (HN → รหัสแฟ้ม → เกณฑ์)
final Map<String, Map<String, List<String>>> _ftCriteria = {};

/// แฟ้มที่บังคับ ESI อย่างน้อย 2 (ช่องทางด่วนทางหลอดเลือด/ติดเชื้อ)
const Set<String> _ftEsi2 = {'stroke', 'stemi', 'sepsis'};

const List<(String, String)> _triFastWords = [
  ('เจ็บหน้าอก', 'STEMI'),
  ('แน่นหน้าอก', 'STEMI'),
  ('เจ็บอก', 'STEMI'),
  // stroke เฉพาะอาการชัด (ข้างเดียว/พูด/หน้า) คำกว้างอย่าง "แขนขาอ่อนแรง"
  // เตือนเกินจริง: ทดสอบแล้ว 42 จาก 75 รายผู้เชี่ยวชาญให้ระดับ 3
  ('อ่อนแรงครึ่งซีก', 'Stroke'),
  ('อ่อนแรงซีก', 'Stroke'),
  ('อ่อนแรงข้างเดียว', 'Stroke'),
  ('พูดไม่ชัด', 'Stroke'),
  ('ปากเบี้ยว', 'Stroke'),
  ('หน้าเบี้ยว', 'Stroke'),
  ('ชาครึ่งซีก', 'Stroke'),
  ('ชาซีก', 'Stroke'),
];

/// Red Flag 4 โรคสำคัญ (แบบฟอร์ม ER TRIAGE AUDIT ข้อ 4): (โรค, เกณฑ์)
/// เกณฑ์ช่วงเวลา (< 24 ชม. / < 72 ชม.) ใช้ประกอบ ไม่นับเป็น red flag เดี่ยว ๆ
const List<(String, List<String>)> _triRedFlags = [
  (
    'TBI',
    ['< 24 ชม.', 'GCS < 15', 'หมดสติ', 'อาเจียนซ้ำ', 'ชัก', 'ปวดศีรษะมาก']
  ),
  ('STEMI', ['Chest pain', 'เหงื่อแตก', 'ECG STEMI']),
  (
    'Stroke',
    [
      '< 72 ชม.',
      'FAST (+)',
      'แขนขาอ่อนแรง',
      'พูดไม่ชัด',
      'ปากเบี้ยว',
      'ชาครึ่งซีก'
    ]
  ),
  ('Sepsis', ['NEWS > 4', 'ซึม', 'สงสัยติดเชื้อ', 'V/S ผิดปกติ']),
];
const Set<String> _triRedWindow = {'< 24 ชม.', '< 72 ชม.'};

/// ประเภทผู้ป่วย: (ชื่อ, ไอคอน, ระดับขั้นต่ำ) · null = ไม่บังคับระดับ
/// Stroke/STEMI/Sepsis = fast track → อย่างน้อย ESI 2 · Septic shock = ESI 1
/// Trauma/TBI = ใช้จัดกลุ่มและเรียก trauma team ระดับตามอาการ
const List<(String, IconData, int?)> _triTypeOpts = [
  // ประเภทหลักตาม master er_patient_type (ไม่รวม fast track Stroke/STEMI/Sepsis)
  ('อุบัติเหตุ', Icons.car_crash_rounded, null),
  ('ฉุกเฉิน', Icons.emergency_rounded, null),
  ('ตรวจโรคทั่วไป', Icons.medical_services_outlined, null),
];

/// ตัวเลือกจากหน้าคัดกรองเดิม (add_screening)
const List<String> _qShifts = ['เวรเช้า', 'เวรบ่าย', 'เวรดึก'];
const List<String> _qArrTypes = [
  'มาเอง',
  'ส่งตัวโดย First responder',
  'ส่งตัวโดย BLS',
  'ส่งตัวโดย ILS',
  'ส่งตัวโดย ALS',
  'ส่งต่อจากสถานพยาบาลอื่นๆ',
  'อื่นๆ',
  'ไม่ทราบ',
];
const List<String> _qFroms = [
  'สถานีอนามัย',
  'โรงพยาบาลชุมชน',
  'โรงพยาบาลทั่วไป (จังหวัด)',
  'โรงพยาบาลศูนย์',
  'โรงพยาบาลมหาวิทยาลัย',
  'โรงพยาบาลจิตเวช',
];
const List<String> _qBringers = [
  'มาเอง',
  'ญาติ',
  'หน่วยกู้ชีพ ระดับพื้นฐาน (BLS)',
  'หน่วยกู้ชีพ ระดับกลาง (ILS)',
  'หน่วยกู้ชีพ ระดับสูง (ALS)',
  'รถพยาบาลโรงพยาบาลต้นทาง',
  'เจ้าหน้าที่ตำรวจ',
  'อื่นๆ',
];
const List<String> _triEOpts = [
  'E4 ลืมตาได้เอง',
  'E3 ลืมตาเมื่อถูกเรียก',
  'E2 ลืมเมื่อเจ็บ',
  'E1 ไม่ลืมเลย(ไม่มีการตอบสนอง)',
  'C-ตาบวมปิด',
];
const List<String> _triVOpts = [
  'V5 พูดคุยได้แต่ไม่สับสน',
  'V4 พูดคุยได้แต่สับสน',
  'V3 พูดเป็นคำๆ',
  'V2 ส่งเสียงไม่เป็นคำ',
  'V1 ไม่ออกเสียงเลย',
];
const List<String> _triMOpts = [
  'M6 ทำตามคำสั่งได้',
  'M5 ทราบตำแหน่งที่ได้รับบาดเจ็บ',
  'M4 ซักแขนขาหนี',
  'M3 แขนที่ Ab.flex',
  'M2 แขนมี Ab.ext',
  'M1 ไม่เคลื่อนไหว',
];
const List<String> _triLocOpts = [
  'ตื่นดี',
  'สับสน',
  'ซึม',
  'ซึมมาก',
  'ไม่รู้สึกตัว',
];
const List<String> _triPupilSizes = ['1', '2', '3', '4', '5', '6', '7', '8'];
const List<String> _triPupilReacts = ['React', 'Sluggish', 'Fixed'];

/// ข้อมูลรับเข้าห้องฉุกเฉิน (ตามฟอร์ม HOSxP "การรับเข้าห้องฉุกเฉิน")

/// แผนก: backend ผูกกับจุดบริการอยู่แล้ว แสดงอย่างเดียว (จำลอง)
const String _qDeptName = 'อุบัติเหตุและฉุกเฉิน';

/// ธงรับเข้า: (ชื่อ, ไอคอน)
const List<(String, IconData)> _qFlagOpts = [
  ('เป็นการรักษาด่วน (UCEP)', Icons.emergency_rounded),
  ('กลับมารักษาซ้ำ', Icons.replay_rounded),
  ('ผู้ป่วยคดี', Icons.gavel_rounded),
  ('เสียชีวิตก่อนมาถึง รพ.', Icons.heart_broken_rounded),
];

/// ขั้น 3 กิจกรรมที่คาดว่าต้องทำ: 0 = ESI 5, 1 = ESI 4, มากกว่า 1 = ESI 3
/// นับตามชนิด ไม่ใช่จำนวนการตรวจ (CBC + ปัสสาวะ = Lab 1 อย่าง) ตาม ESI v5
/// หัตถการใหญ่ (ให้ยานอนหลับทำหัตถการ) นับ 2
const List<String> _triActOpts = [
  'Lab',
  'X-ray',
  'EKG',
  'U/S',
  'CT/MRI',
  'IV fluid',
  'ยาฉีด/พ่นยา',
  'Consult',
  'หัตถการง่าย',
  'หัตถการใหญ่',
];

/// V/S dangerous zone ตามกลุ่มอายุ: (กลุ่ม, PR เกิน, RR เกิน) · SpO₂ < 92 ทุกกลุ่ม
const List<(String, double, double)> _triBands = [
  ('< 3 เดือน', 180.0, 50.0),
  ('3 เดือน-3 ปี', 160.0, 40.0),
  ('3-8 ปี', 140.0, 30.0),
  ('> 8 ปี', 100.0, 20.0),
];

/// สัญญาณชีพ: (key, ชื่อ, หน่วย) เรียงตามใบคัดกรองกระดาษ
/// BP PR RR BT SpO₂ GCS DTX (sbp/dbp แสดงเป็นแถว BP เดียว)
const List<(String, String, String)> _triVsFields = [
  ('sbp', 'ความดันโลหิต', 'mmHg'),
  ('dbp', 'ความดันตัวล่าง', 'mmHg'),
  ('hr', 'อัตราการเต้นหัวใจ', 'bpm'),
  ('rr', 'อัตราการหายใจ', '/min'),
  ('bt', 'อุณหภูมิ', '°C'),
  ('spo2', 'ออกซิเจนในเลือด', '%'),
  ('gcs', 'ความรู้สึกตัว', '/15'),
  ('dtx', 'น้ำตาลปลายนิ้ว', 'mg/dL'),
  ('wt', 'น้ำหนัก / ส่วนสูง', 'kg'),
  ('ht', 'ส่วนสูง', 'cm'),
  ('waist', 'รอบเอว', 'cm'),
  ('head', 'เส้นรอบศีรษะ', 'cm'),
];

/// รอบเอว: เลือกหน่วยใน wheel เป็นนิ้ว (เก็บค่าเป็น cm เสมอ แปลง 1 นิ้ว = 2.54 cm)
bool _waistInch = false;

/// การ์ด V/S แสดงรอบเอว เส้นรอบศีรษะ เพิ่ม (ขั้นสัญญาณชีพของพยาบาล ตามแบบ HOSxP)
bool _triVsExtra = false;

/// แถวเรียบ (_qVsPlain) แต่ยังต้องมีน้ำหนัก ส่วนสูง (+รอบเอว ศีรษะ ตาม _triVsExtra): ซักประวัติบนมือถือ
/// (กิจกรรมสังเกตอาการไม่ต้องมี = false)
bool _qVsPlainBody = false;

/// ชื่อหลักของแถวตามใบคัดกรองกระดาษ (ชื่อไทยเป็นป้ายจางต่อท้าย)
const Map<String, String> _triVsEn = {
  'sbp': 'BP',
  'hr': 'HR',
  'rr': 'RR',
  'bt': 'BT',
  'spo2': 'SpO₂',
  'gcs': 'GCS',
  'dtx': 'DTX',
  'wt': 'น้ำหนัก',
  'ht': 'ส่วนสูง',
  'waist': 'รอบเอว',
  'head': 'เส้นรอบศีรษะ',
};

/// ที่ตรวจและเวลาที่ต้องได้รับการช่วยเหลือตามระดับ (ตามบัตร)
(String, String) _triZoneOf(int level) => switch (level) {
      1 => ('ห้องฉุกเฉิน', 'ช่วยเหลือทันที'),
      2 => ('ห้องฉุกเฉิน', 'ภายใน 15 นาที'),
      3 => ('OPD/ER', 'ภายใน 30 นาที'),
      4 => ('OPD', 'ภายใน 60 นาที'),
      _ => ('OPD', 'รอได้ 120 นาที'),
    };

/// สัญญาณชีพที่ใช้คำนวณแทนค่าในช่องกรอก (ตั้งชั่วคราวระหว่างเรียก _admWithVs) · null = ใช้ช่องกรอก
Map<String, double?>? _triVsFrom;

/// ลำดับแฟ้ม fast track ในการ์ด และกลุ่ม red flag ของแต่ละแฟ้ม (Trauma ไม่มีเกณฑ์ย่อย)
const List<String> _triFtOrder = [
  'trauma',
  'stroke',
  'stemi',
  'sepsis',
  'head'
];
const Map<String, String> _triFtGroup = {
  'stroke': 'Stroke',
  'stemi': 'STEMI',
  'sepsis': 'Sepsis',
  'head': 'TBI'
};

extension _TriagePagePart on _ErFlowHomeWidgetState {
  TextEditingController _triCtl(String k) =>
      _triIn.putIfAbsent(k, TextEditingController.new);

  double? _triVal(String k) => (_triVsFrom?.containsKey(k) ?? false)
      ? _triVsFrom![k]
      : double.tryParse(_triCtl(k).text.trim());

  /// ข้อความอาการสำคัญของผู้ป่วยที่กำลังคัดกรอง
  /// (หน้าคัดกรอง = จากการลงทะเบียน/แฟ้ม · หน้าลงทะเบียน = ที่เลือกอยู่)
  String _triCcText() {
    final p = _triP;
    if (p == null) return '${_qCc.join(' ')} ${_regCtl('cc').text}';
    final reg = _regSent[p.hn];
    if (reg != null) return reg.$2.join(' ');
    return erCases[p.hn]?.cc ?? p.note;
  }

  /// Fast track ที่อาการสำคัญเข้าข่าย: (คำที่เจอ, ชนิด) · null = ไม่เข้าข่าย
  (String, String)? _triFastHint() {
    final cc = _triCcText();
    for (final w in _triFastWords) {
      if (cc.contains(w.$1)) return w;
    }
    return null;
  }

  /// กลุ่มอายุจากอายุเป็นปี (0 ปี แยก < 3 เดือนไม่ได้ ให้พยาบาลเลือกเอง)
  /// อายุไม่ทราบ = ผู้ใหญ่ (> 8 ปี) · 0 ปี (< 1 ปี) ถือเป็น 3 เดือน-3 ปี
  String? _triBandOf(int? age) => age == null
      ? '> 8 ปี'
      : age == 0
          ? '3 เดือน-3 ปี'
          : age >= 9
              ? '> 8 ปี'
              : age >= 3
                  ? '3-8 ปี'
                  : '3 เดือน-3 ปี';

  /// โหลดตำแหน่ง sheet ที่จำไว้ในเครื่อง (ครั้งแรกครั้งเดียว) ใช้ร่วมกับ sheet V/S
  void _loadSheetAlign() {
    if (_wheelAlignLoaded) return;
    _wheelAlignLoaded = true;
    SharedPreferences.getInstance().then((p) {
      final v = p.getString('er_wheel_align');
      if (mounted) {
        setState(() {
          if (v != null) _wheelAlign = v;
        });
      }
    });
  }

  /// bottom sheet กลางของ ER: การ์ดลอยมุม 20 วางซ้าย/กลาง/ขวาตามที่จำไว้
  /// ตำแหน่งอื่นเป็นกรอบ ghost ข้าง sheet แตะเพื่อย้าย (design rule: ทุก sheet ต้องมี)
  /// รับพารามิเตอร์ชื่อเดียวกับ showModalBottomSheet ใช้แทนกันได้ทันที
  Future<T?> _placedSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    Color? backgroundColor,
    // สีพื้นการ์ดแผ่น (มือถือ = พื้นหน้า EFF4F8 ให้การ์ดขาวในแผ่นเด่น) · null = ขาว
    Color? cardColor,
    Color? barrierColor,
    bool isScrollControlled = true,
    BoxConstraints? constraints,
    ShapeBorder? shape,
    // ภาพประกอบโผล่เหนือขอบบนขวาของแผ่น (top offset) · ไม่ถูกตัดตามมุมการ์ด
    Widget? topArt,
    // ชั้นภาพทับเต็มกว้างการ์ด ชิดขอบบน ไม่ถูกตัด (เช่น หัวคนในภาพประกอบล้นเหนือการ์ด)
    Widget? overArt,
    // ลากแผ่นได้แบบแผ่นพิมพ์ลอย (_FtSheet): จับแถบบนสุด ลากไปไหนก็ได้
    // ปล่อย = สปริงลงติดขอบล่าง ณ แนวนอนที่ลากไว้
    bool draggable = false,
    // ชื่อบนแคปซูลตอนหด (draggable): แตะข้างนอก = หดเป็นแคปซูลเล็กชิดล่าง ให้อ่านข้อมูลข้างหลังได้
    String? compactLabel,
    // ตำแหน่งของแผ่นนี้ ('left' | 'center' | 'right') แทนตำแหน่งที่จำไว้
    // ระบุ = แผ่นนี้อยู่ที่นี่เสมอ ไม่มีกรอบ ghost ให้ย้ายซ้าย/ขวา
    String? align,
  }) {
    // พยาบาลคัดกรองนอกหน้าคัดกรอง = ดูอย่างเดียว (ไม่เปิดแผ่นแก้ไขใด ๆ)
    if (_viewOnly) {
      _viewOnlyNotice();
      return Future.value(null);
    }
    // ตั้งค่าฟอร์มสั่งจริงใน Form Builder: เปิดในแผงขวาแทนแผ่นลอย
    if (_soPanelNav?.currentState case final panel?) {
      return panel.push<T>(_soPanelRoute<T>(builder));
    }
    // หดอยู่ไหม (เฉพาะแผ่นที่ลากได้) · แตะข้างนอกตอนหดแล้ว = ปิดแผ่น
    final compact = ValueNotifier<bool>(false);
    _loadSheetAlign();
    var place = align ?? _wheelAlign;
    final maxW = (constraints?.maxWidth.isFinite ?? false)
        ? constraints!.maxWidth
        : 560.0;
    return showModalBottomSheet<T>(
      context: context,
      // ลากเองได้ = ปิดการลากลงเพื่อปิดของระบบ (แย่งท่าทางกัน)
      enableDrag: !draggable,
      backgroundColor: Colors.transparent,
      // ลากได้ = วาดพื้นมืดเอง (จางออกตอนหดเป็นแคปซูล)
      barrierColor: draggable
          ? Colors.transparent
          : barrierColor ?? Colors.black.withValues(alpha: 0.25),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final size = MediaQuery.sizeOf(ctx);
        final sw = size.width;
        // มือถือ (< 600): แผ่นเต็มกว้าง ชิดล่าง ไม่มีขอบข้าง/ช่องว่างล่าง (ผู้ใช้ 2026-12-02)
        final full = sw < 600.0;
        final w = full ? sw : math.min(maxW, sw - 24.0);
        const order = ['left', 'center', 'right'];
        final x0 = full
            ? 0.0
            : switch (place) {
                'left' => 12.0,
                'right' => sw - 12.0 - w,
                _ => (sw - w) / 2,
              };
        final cur = order.indexOf(place);
        List<(String, double, double)> slots(
            List<String> vs, double from, double to) {
          if (vs.isEmpty || to - from < 120.0) return const [];
          final gw = (to - from - 12.0 * (vs.length - 1)) / vs.length;
          return [
            for (final (n, v) in vs.indexed) (v, from + n * (gw + 12.0), gw)
          ];
        }

        final ghosts = align != null || full
            ? const <(String, double, double)>[]
            : [
                ...slots(order.sublist(0, cur), 12.0, x0 - 12.0),
                ...slots(order.sublist(cur + 1), x0 + w + 12.0, sw - 12.0),
              ];
        const names = {'left': 'ซ้าย', 'center': 'กลาง', 'right': 'ขวา'};
        const icons = {
          'left': Icons.align_horizontal_left_rounded,
          'center': Icons.align_horizontal_center_rounded,
          'right': Icons.align_horizontal_right_rounded,
        };
        final card = Container(
          width: w,
          constraints: BoxConstraints(maxHeight: size.height * 0.88),
          margin: EdgeInsets.only(bottom: full ? 0.0 : 12.0),
          // มือถือ: เว้นแถบโฮมด้านล่างในแผ่น (พื้นขาวลงถึงขอบจอ)
          padding: EdgeInsets.only(
              bottom: full ? MediaQuery.viewPaddingOf(ctx).bottom : 0.0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: cardColor ?? _panel,
            borderRadius: full
                ? const BorderRadius.vertical(top: Radius.circular(20.0))
                : BorderRadius.circular(20.0),
          ),
          child: builder(ctx),
        );
        // แตะพื้นที่ว่างเหนือ sheet = ปิด (พื้นที่ sheet เต็มจอ barrier รับแตะไม่ถึง)
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (draggable && !compact.value) {
              HapticFeedback.selectionClick();
              compact.value = true;
              return;
            }
            Navigator.of(ctx).maybePop();
          },
          child: Stack(children: [
            if (draggable)
              Positioned.fill(
                child: IgnorePointer(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: compact,
                    builder: (_, c, __) => AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      color: Colors.black.withValues(
                          alpha: c ? 0.0 : (barrierColor?.a ?? 0.25)),
                    ),
                  ),
                ),
              ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: sw,
                child: Stack(children: [
                  for (final (v, gx, gw) in ghosts)
                    AnimatedPositioned(
                      key: ValueKey('ghost-$v'),
                      duration: _sheetMove,
                      curve: Curves.easeOutCubic,
                      left: gx,
                      width: gw,
                      top: 0.0,
                      bottom: 12.0,
                      child: ValueListenableBuilder<bool>(
                        // หดเป็นแคปซูล = ซ่อนปุ่มย้ายตำแหน่ง
                        valueListenable: compact,
                        builder: (_, c, child) => AnimatedOpacity(
                          opacity: c ? 0.0 : 1.0,
                          duration: const Duration(milliseconds: 200),
                          child: IgnorePointer(ignoring: c, child: child),
                        ),
                        child: _ghostIn(_Press(
                          radius: 20.0,
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _wheelAlign = v);
                              place = v;
                              setS(() {});
                              SharedPreferences.getInstance().then(
                                  (p) => p.setString('er_wheel_align', v));
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(20.0),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.3)),
                              ),
                              alignment: Alignment.center,
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(
                                    10.0, 6.0, 12.0, 6.0),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(100.0),
                                ),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(icons[v], size: 16.0, color: _ink2),
                                      const SizedBox(width: 6.0),
                                      Text('ย้ายมา${names[v]}',
                                          style: _t(12.0,
                                              color: _ink2,
                                              weight: FontWeight.w600)),
                                    ]),
                              ),
                            ),
                          ),
                        )),
                      ),
                    ),
                  // การ์ดไม่ positioned = Stack สูงเท่าการ์ด ghost จึงสูงเท่า sheet
                  Align(
                    alignment: Alignment.bottomLeft,
                    heightFactor: 1.0,
                    child: AnimatedPadding(
                      duration: _sheetMove,
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.only(left: x0),
                      // กันแตะในการ์ดทะลุไปปิด sheet
                      child: GestureDetector(
                          onTap: () {},
                          child: topArt == null && overArt == null
                              ? (draggable
                                  ? _DockDrag(
                                      compact: compact,
                                      label: compactLabel,
                                      child: card)
                                  : card)
                              : Stack(clipBehavior: Clip.none, children: [
                                  draggable
                                      ? _DockDrag(
                                          compact: compact,
                                          label: compactLabel,
                                          child: card)
                                      : card,
                                  if (overArt != null)
                                    Positioned(
                                        left: 0.0,
                                        right: 0.0,
                                        top: 0.0,
                                        child: IgnorePointer(child: overArt)),
                                  if (topArt != null)
                                    Positioned(
                                        right: 24.0, top: -36.0, child: topArt),
                                ])),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        );
      }),
    ).whenComplete(compact.dispose);
  }

  /// เวลาเลื่อน sheet ไปตำแหน่งใหม่ (ghost เลื่อนตามช่วงเดียวกัน)
  static const _sheetMove = Duration(milliseconds: 420);

  /// ghost ใหม่ (ตรงที่ sheet เพิ่งออกไป) ค่อย ๆ โผล่หลัง sheet เลื่อนพ้น
  Widget _ghostIn(Widget child) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: _sheetMove,
        curve: const Interval(0.45, 1.0, curve: Curves.easeOut),
        builder: (_, v, c) => Opacity(
          opacity: v,
          child: Transform.scale(scale: 0.96 + 0.04 * v, child: c),
        ),
        child: child,
      );

  /// ภาพประกอบสัญญาณชีพ (ชุดเดียวกัน): BP · HR · BT (Figma 414:55)
  String _vsImg(String k) => switch (k) {
        'sbp' => 'assets/images/er_vs_bp.png',
        'bt' => 'assets/images/er_vs_bt3d.png',
        _ => 'assets/images/er_vs_pr.png',
      };

  /// ปุ่มหัวการ์ด (แผงแคบ): แคปซูลขาวขอบเทาบาง แบบปุ่ม "+ วัดซ้ำ" (ปุ่มรอง ไม่แย่งปุ่มหลักของแผง)
  /// ไอคอน + ชื่อสีกรมท่า สูง 36 · กำลังอ่าน = วงหมุนแทนไอคอน
  Widget _triIconBtn(IconData ic, String tip, VoidCallback onTap,
          {bool busy = false}) =>
      _Press(
        radius: 100.0,
        child: Material(
          color: _panel,
          shape: const StadiumBorder(
              side: BorderSide(color: Color(0xFFC4C7CC), width: 0.8)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: busy ? null : onTap,
            child: Container(
              height: 36.0,
              padding: const EdgeInsets.fromLTRB(12.0, 0.0, 14.0, 0.0),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                busy
                    ? const SizedBox(
                        width: 16.0,
                        height: 16.0,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.0, color: _blue))
                    : Icon(ic, size: 18.0, color: _blue),
                const SizedBox(width: 6.0),
                Text(busy ? 'กำลังอ่าน' : tip,
                    style: _t(13.0, color: _blue, weight: FontWeight.w600)),
              ]),
            ),
          ),
        ),
      );

  /// ปุ่มแคปซูลหัวการ์ด (ทึบ = หลัก · ขอบ = รอง)
  Widget _triPill(IconData ic, String t, VoidCallback onTap,
          {bool busy = false,
          bool primary = true,
          bool big = false,
          Color? fill,
          Color? ink}) =>
      _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: busy ? null : onTap,
          child: Container(
            height: big ? 46.0 : 40.0,
            padding: EdgeInsets.symmetric(horizontal: big ? 18.0 : 14.0),
            decoration: BoxDecoration(
              color: fill ?? (primary ? _blue : _panel),
              borderRadius: BorderRadius.circular(100.0),
              border: Border.all(
                  color: fill ?? (primary ? _blue : const Color(0xFFDADCE0)),
                  width: primary ? 1.0 : 0.5),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (busy)
                SizedBox(
                  width: 16.0,
                  height: 16.0,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.0,
                      color: ink ?? (primary ? Colors.white : _blue)),
                )
              else
                Icon(ic,
                    size: big ? 20.0 : 18.0,
                    color: ink ?? (primary ? Colors.white : _blue)),
              SizedBox(width: big ? 7.0 : 6.0),
              Text(busy ? 'กำลังอ่าน' : t,
                  style: _t(big ? 15.0 : 12.5,
                      color: ink ?? (primary ? Colors.white : _blue),
                      weight: FontWeight.w700)),
            ]),
          ),
        ),
      );

  /// สแกนจอ monitor (OCR): ถ่ายรูป/เลือกรูป → AI อ่านตัวเลขบนจอ → เติมลงช่อง
  /// ส่งเฉพาะรูปจอ monitor (ไม่มีข้อมูลระบุตัวผู้ป่วย) · พยาบาลตรวจทานก่อนยืนยัน
  Future<void> _triVsScan() async {
    final src = await _placedSheet<ImageSource>(
      context: context,
      backgroundColor: _panel,
      constraints: const BoxConstraints(maxWidth: 520.0),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 18.0, 20.0, 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('สแกนจอ monitor',
                  style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
              Text('ถ่ายให้เห็นตัวเลข HR BP SpO₂ RR ชัด ๆ ระบบจะอ่านค่าให้',
                  style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
              const SizedBox(height: 14.0),
              _qOpt('ถ่ายรูปจอ', Icons.photo_camera_rounded, false,
                  () => Navigator.of(ctx).pop(ImageSource.camera),
                  h: 52.0),
              const SizedBox(height: 8.0),
              _qOpt('เลือกรูปจากเครื่อง', Icons.photo_library_rounded, false,
                  () => Navigator.of(ctx).pop(ImageSource.gallery),
                  h: 52.0),
            ],
          ),
        ),
      ),
    );
    if (src == null || !mounted) return;
    XFile? shot;
    try {
      shot = await ImagePicker()
          .pickImage(source: src, maxWidth: 1280, imageQuality: 80);
    } catch (_) {
      shot = null;
    }
    if (shot == null || !mounted) {
      if (src == ImageSource.camera && mounted) {
        _triToast('เปิดกล้องไม่ได้ ลองเลือกรูปจากเครื่อง');
      }
      return;
    }
    setState(() => _triOcrBusy = true);
    try {
      final text = await ErAi.vision(
          'This is a patient vital-sign monitor screen. '
          'Read the numbers and reply ONLY JSON: '
          '{"sbp":n,"dbp":n,"hr":n,"rr":n,"spo2":n,"bt":n}. '
          'Use null for values not shown. BP shown as SYS/DIA. '
          'Temperature in Celsius.',
          await shot.readAsBytes());
      final m = ErAi.extractJson(text) ?? const <String, dynamic>{};
      var n = 0;
      if (!mounted) return;
      setState(() {
        for (final k in const ['sbp', 'dbp', 'hr', 'rr', 'spo2', 'bt']) {
          final v = m[k];
          if (v is num) {
            _triCtl(k).text =
                v == v.roundToDouble() ? '${v.toInt()}' : v.toString();
            n++;
          }
        }
      });
      _triToast(n == 0
          ? 'อ่านตัวเลขจากรูปไม่ได้ ลองถ่ายใหม่ให้ชัดขึ้น'
          : 'อ่านจากจอแล้ว $n ช่อง ตรวจทานก่อนยืนยัน');
    } catch (_) {
      _triToast('ส่งรูปไปอ่านไม่สำเร็จ ลองอีกครั้ง');
    } finally {
      if (mounted) setState(() => _triOcrBusy = false);
    }
  }

  void _triToast(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(t, style: _t(12.0, color: Colors.white))));
  }

  /// พูดสัญญาณชีพทั้งชุด → ถอดเสียง (หน้าต่างพูดของ workflow) → แยกตัวเลขลงช่อง
  Future<void> _triVsSpeak() async {
    final text = await _voiceTextDialog(
      title: 'พูดสัญญาณชีพ',
      initial: '',
      hint: 'เช่น ความดัน 120/80 ชีพจร 88 หายใจ 20 ออกซิเจน 98 '
          'อุณหภูมิ 37.5 GCS 15',
      okText: 'ใส่ค่า',
      autoMic: true,
    );
    if (text == null || text.trim().isEmpty || !mounted) return;
    final got = _triVsParse(text);
    setState(() {
      for (final e in got.entries) {
        _triCtl(e.key).text = e.value;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
            got.isEmpty
                ? 'ไม่พบตัวเลขสัญญาณชีพในคำพูด'
                : 'ใส่ค่าแล้ว ${got.length} ช่อง ตรวจทานก่อนยืนยัน',
            style: _t(12.0, color: Colors.white))));
  }

  /// แยกค่า V/S จากข้อความ: คำนำ (ไทย/อังกฤษ) ตามด้วยตัวเลข · BP รับ 120/80
  Map<String, String> _triVsParse(String raw) {
    final t = raw.toLowerCase().replaceAll(',', ' ');
    final out = <String, String>{};
    const numRe = r'(\d{1,3}(?:\.\d)?)';
    final bp = RegExp(
            r'(?:ความดัน|bp|บีพี|ความดันโลหิต)\D{0,6}(\d{2,3})\s*(?:/|ทับ|ส่วน|over)\s*(\d{2,3})')
        .firstMatch(t);
    if (bp != null) {
      out['sbp'] = bp.group(1)!;
      out['dbp'] = bp.group(2)!;
    }
    const words = {
      'hr': ['ชีพจร', 'หัวใจ', 'hr', 'pulse', 'พีอาร์', 'pr'],
      'rr': ['หายใจ', 'rr', 'อาร์อาร์'],
      'spo2': ['ออกซิเจน', 'ออกซิ', 'sat', 'spo2', 'โอทู', 'o2'],
      'bt': ['อุณหภูมิ', 'ไข้', 'temp', 'บีที', 'bt'],
      'gcs': ['gcs', 'จีซีเอส', 'ความรู้สึกตัว'],
      'sbp': ['sbp'],
      'dbp': ['dbp'],
    };
    for (final e in words.entries) {
      if (out.containsKey(e.key)) continue;
      for (final w in e.value) {
        final m = RegExp('${RegExp.escape(w)}\\D{0,8}$numRe').firstMatch(t);
        if (m != null) {
          out[e.key] = m.group(1)!;
          break;
        }
      }
    }
    return out;
  }

  /// สรุป V/S บรรทัดเดียว (หัว accordion ตอนย่อ)
  String _triVsSum() {
    String? f(String k) {
      final v = _triVal(k);
      if (v == null) return null;
      return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    }

    return [
      if (f('sbp') != null) 'BP ${f('sbp')}/${f('dbp') ?? '-'}',
      if (f('hr') != null) 'HR ${f('hr')}',
      if (f('rr') != null) 'RR ${f('rr')}',
      if (f('spo2') != null) 'SpO₂ ${f('spo2')}%',
      if (f('bt') != null) 'T ${f('bt')}',
      if (f('gcs') != null) 'GCS ${f('gcs')}',
    ].join('  ');
  }

  /// ล้างค่าประเมินคัดกรอง (เปิดหน้าคัดกรอง/ลงทะเบียนใหม่)
  /// [vs] = false: เก็บค่าสัญญาณชีพในช่องไว้ (ใช้ร่วมกับซักประวัติ) ล้างเฉพาะผลประเมิน
  void _triReset({int? age, bool vs = true}) {
    _admFor = null;
    if (vs) {
      for (final c in _triIn.values) {
        c.clear();
      }
    } else {
      _triCtl('gcs').clear();
    }
    _triBand = _triBandOf(age);
    _triPain = null;
    _triRisk.clear();
    _triAct.clear();
    _triPick = null;
    _triO2 = false;
    _triCopd = false;
    _triWaive.clear();
    _triType.clear();
    _triFt.clear();
    _triRed.clear();
    _triLkw = null;
    _triE = _triV = _triM = null;
    _triPupil.clear();
    _triPupilLink = true;
    _triPupilOpen = false;
    _triNeuroAt = 0;
    _triNeuroPrev = null;
    _triLoc = null;
  }

  /// ประเภทหลักสำหรับรายชื่อ/ทางด่วน (enum เดิมมี 4 ชนิด)
  _Ptype? _triPtype() {
    if (_triType.contains('Sepsis')) {
      return _Ptype.sepsis;
    }
    if (_triType.contains('STEMI')) return _Ptype.stemi;
    if (_triType.contains('Stroke')) return _Ptype.stroke;
    if (_triType.contains('อุบัติเหตุ')) {
      return _Ptype.trauma;
    }
    return null;
  }

  /// NEWS ตามแบบประเมินสัญญาณชีพและ NEWS ของ รพ. (ประเมินในผู้ป่วยสงสัย Sepsis)
  /// คืน (คะแนนรวม, [(รายการ, คะแนน)]) · null = ยังไม่มีค่าใดเลย
  (int, List<(String, int)>)? _triNews() {
    final bt = _triVal('bt'), hr = _triVal('hr'), sbp = _triVal('sbp');
    final rr = _triVal('rr'), spo2 = _triVal('spo2'), gcs = _triVal('gcs');
    if ([bt, hr, sbp, rr, spo2].every((v) => v == null)) return null;
    final parts = <(String, int)>[
      if (bt != null)
        (
          'T',
          bt <= 35
              ? 3
              : bt <= 36
                  ? 1
                  : bt <= 38
                      ? 0
                      : bt <= 39
                          ? 1
                          : 2
        ),
      if (hr != null)
        (
          'HR',
          hr <= 40
              ? 3
              : hr <= 50
                  ? 1
                  : hr <= 90
                      ? 0
                      : hr <= 110
                          ? 1
                          : hr <= 130
                              ? 2
                              : 3
        ),
      if (sbp != null)
        (
          'SBP',
          sbp <= 90
              ? 3
              : sbp <= 100
                  ? 2
                  : sbp <= 110
                      ? 1
                      : sbp <= 219
                          ? 0
                          : 3
        ),
      if (rr != null)
        (
          'RR',
          rr <= 8
              ? 3
              : rr <= 11
                  ? 1
                  : rr <= 20
                      ? 0
                      : rr <= 24
                          ? 2
                          : 3
        ),
      if (spo2 != null)
        (
          _triCopd ? 'SpO₂ (COPD)' : 'SpO₂',
          !_triCopd
              ? (spo2 <= 91
                  ? 3
                  : spo2 <= 93
                      ? 2
                      : spo2 <= 95
                          ? 1
                          : 0)
              // แถว COPD: 88-92 หรือ ≥ 93 หายใจเอง = 0 · ให้ O2 แล้วยิ่งสูงยิ่งได้คะแนน
              : spo2 <= 83
                  ? 3
                  : spo2 <= 85
                      ? 2
                      : spo2 <= 87
                          ? 1
                          : spo2 <= 92 || !_triO2
                              ? 0
                              : spo2 <= 94
                                  ? 1
                                  : spo2 <= 96
                                      ? 2
                                      : 3
        ),
      ('O2', _triO2 ? 2 : 0),
      (
        'ความรู้สึกตัว',
        // CVPU = สับสนใหม่ / ตอบเสียง / ตอบเจ็บ / ไม่ตอบสนอง
        _triRisk.contains('ซึม สับสน') ||
                (gcs != null && gcs < 15) ||
                (_triLoc != null && _triLoc != 'ตื่นดี')
            ? 3
            : 0
      ),
    ];
    return (parts.fold(0, (a, p) => a + p.$2), parts);
  }

  /// เปิดหน้าคัดกรองของผู้ป่วยรายนี้ (ล้างค่าประเมินเดิม)
  /// คัดกรองผู้ป่วยในคิว: ใช้หน้าเดียวกับ "ส่งตรวจและคัดกรอง" (layout/ข้อมูลชุดเดียวกัน)
  /// เติมข้อมูลจากการลงทะเบียน/เคส แล้วเริ่มที่ คัดกรอง › อาการ
  void _openTriage(_P p) {
    final c = erCases[p.hn];
    final now = erCaseOf(p.hn);
    final reg = _regSent[p.hn];
    _openQuickRegister();
    setState(() {
      _triReset(age: c?.age);
      _triP = p;
      _qIntro = false;
      _qFound = true;
      _qTab = 'คัดกรอง';
      _qSubOf['คัดกรอง'] = 'อาการ';
      _regHn = p.hn;
      // เวลามาถึง = ตอนเข้าคิว (เวลาที่รอจริง)
      _qAt = DateTime.now().subtract(Duration(minutes: p.waitMin));
      // แยกคำนำหน้าออกจากชื่อ
      const pre = ['นางสาว', 'นาง', 'นาย', 'ด.ช.', 'ด.ญ.'];
      final px = pre.where(p.name.startsWith).firstOrNull;
      if (px != null) _regPick['prefix'] = px;
      _regCtl('name').text =
          px == null ? p.name : p.name.substring(px.length).trim();
      _regPhoto = _faceUrl(p.hn);
      if (c != null) {
        _regSex = c.sex;
        _regDob = DateTime(DateTime.now().year - c.age, 1, 1);
      } else {
        // ผู้ป่วยใหม่: เท่าที่รู้ตอนรับ
        _regSex = const {'ชาย', 'หญิง'}.contains(now.sex) ? now.sex : null;
        _regDob = now.dob;
      }
      // โรคประจำตัว หมู่เลือด ของคนนี้จริง (เดิมขึ้น DM, HT และหมู่เลือด O ทุกคน)
      _regUnder
        ..clear()
        ..addAll(now.underlying);
      _regBlood = now.bloodGroup.isEmpty ? null : now.bloodGroup;
      _regAllergy
        ..clear()
        ..addAll(reg?.$3 ?? now.allergies);
      _qArrive = reg?.$1 ?? c?.arrival ?? _qArrive;
      _qCc
        ..clear()
        ..addAll(reg?.$2 ?? const []);
      // ข้อความที่พิมพ์เพิ่มตอนรับกลับมาด้วย ไม่ใช่เฉพาะตัวเลือก
      _regCtl('cc').text = c != null
          ? (_qCc.isEmpty ? c.cc : '')
          : now.cc.split(', ').where((x) => !_qCc.contains(x)).join(', ');
    });
  }

  void _closeTriage() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _triP = null;
      _regOpen = false;
      _regQuick = false;
    });
  }

  /// ค่า V/S ที่เข้าเกณฑ์ dangerous zone ของกลุ่มอายุ (ว่าง = ปกติ)
  /// suffix '' = ค่าแรก · '2' = ค่าที่วัดซ้ำ
  List<String> _triDanger([String suffix = '']) {
    String n(double v) =>
        v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    final band = _triBands.where((b) => b.$1 == _triBand).firstOrNull;
    final hr = _triVal('hr$suffix'), rr = _triVal('rr$suffix');
    final spo2 = _triVal('spo2$suffix');
    return [
      if (band != null && hr != null && hr > band.$2)
        'ชีพจร ${n(hr)} > ${n(band.$2)} ครั้ง/นาที',
      if (band != null && rr != null && rr > band.$3)
        'หายใจ ${n(rr)} > ${n(band.$3)} ครั้ง/นาที',
      if (spo2 != null && spo2 < 92) 'SpO₂ ${n(spo2)}% < 92',
    ];
  }

  /// วัดซ้ำครบทุกค่าที่เกิน และกลับมาปกติทั้งหมด (ESI v5: reassess ก่อน uptriage)
  /// ทดสอบแล้ว: ติ๊กเฉย ๆ ลดผิด 15-18% จึงต้องกรอกค่าที่วัดซ้ำจริง
  bool _triRecheckOk() {
    final band = _triBands.where((b) => b.$1 == _triBand).firstOrNull;
    if (band == null) return false;
    final hr = _triVal('hr'), rr = _triVal('rr'), spo2 = _triVal('spo2');
    final hr2 = _triVal('hr2'), rr2 = _triVal('rr2'), sp2 = _triVal('spo22');
    if (hr != null && hr > band.$2 && (hr2 == null || hr2 > band.$2)) {
      return false;
    }
    if (rr != null && rr > band.$3 && (rr2 == null || rr2 > band.$3)) {
      return false;
    }
    if (spo2 != null && spo2 < 92 && (sp2 == null || sp2 < 92)) return false;
    return _triDanger().isNotEmpty;
  }

  /// เกณฑ์ red flag ที่ระบบติ๊กให้เองจากข้อมูลที่กรอก ('โรค:เกณฑ์')
  Set<String> _triRedAuto() {
    final gcs = _triVal('gcs');
    final news = _triNews()?.$1;
    return {
      if (gcs != null && gcs < 15) 'TBI:GCS < 15',
      if (news != null && news > 4) 'Sepsis:NEWS > 4',
      if (const ['ซึม', 'ซึมมาก'].contains(_triLoc) ||
          _triRisk.contains('ซึม สับสน'))
        'Sepsis:ซึม',
      if (_triDanger().isNotEmpty) 'Sepsis:V/S ผิดปกติ',
    };
  }

  /// โรคที่เข้า red flag: (โรค, เกณฑ์ที่พบ) · ต้องมีเกณฑ์ที่พยาบาลติ๊กเองอย่างน้อย 1 ข้อ
  /// (ไม่นับช่วงเวลา) ข้อที่ระบบติ๊กให้ใช้ประกอบ ไม่ยกระดับเองลำพัง
  List<(String, List<String>)> _triRedHits() {
    final auto = _triRedAuto();
    return [
      // นับเฉพาะกลุ่มที่เปิดแฟ้มอยู่ (ชิปเกณฑ์มีเฉพาะแฟ้มที่เปิด)
      for (final (g, items) in _triRedFlags)
        if (_triFt.containsKey(_ftIdOf(g)) &&
            items.any(
                (i) => !_triRedWindow.contains(i) && _triRed.contains('$g:$i')))
          (
            g,
            [
              for (final i in items)
                if (_triRed.contains('$g:$i') || auto.contains('$g:$i')) i
            ]
          ),
    ];
  }

  /// ไล่ตามบัตร MOPH ED Triage 2561:
  /// จะเสียชีวิต → เสี่ยง ซึม ปวด → นับกิจกรรม → ESI 3 + V/S ผิดปกติ = ESI 2
  /// คืน (ระดับ, เหตุผล) · ระดับ null = ข้อมูลยังไม่พอตัดสิน
  (int?, List<String>) _triAdvise() {
    String n(double v) =>
        v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    final sbp = _triVal('sbp'), dbp = _triVal('dbp'), rr = _triVal('rr');
    final spo2 = _triVal('spo2'), bt = _triVal('bt'), gcs = _triVal('gcs');
    final map = (sbp != null && dbp != null) ? (sbp + 2 * dbp) / 3 : null;

    // 1 จะเสียชีวิต ต้องช่วยทันที
    final life = <String>[
      for (final (t, _, lv) in _triTypeOpts)
        if (lv == 1 && _triType.contains(t)) t,
      for (final (o, _) in _triLifeOpts)
        if (_triRisk.contains(o)) o,
      if (gcs != null && gcs <= 8) 'GCS ${n(gcs)} ≤ 8',
      if (_triLoc == 'ไม่รู้สึกตัว') 'ความรู้สึกตัว: ไม่รู้สึกตัว',
      if (spo2 != null && spo2 < 90) 'SpO₂ ${n(spo2)}% < 90',
      if (sbp != null && sbp < 90) 'Shock: SBP ${n(sbp)} < 90 mmHg',
      if (map != null && map < 60 && !(sbp != null && sbp < 90))
        'Shock: MAP ${map.round()} < 60 mmHg',
      if (rr != null && rr <= 6) 'หายใจ ${n(rr)} ครั้ง/นาที',
    ];
    if (life.isNotEmpty) return (1, life);

    // 2 เสี่ยง ซึม ปวด
    final risk = <String>[
      for (final (t, _, lv) in _triTypeOpts)
        if (lv == 2 && _triType.contains(t)) 'Fast track $t',
      // เปิด Fast track Stroke/STEMI/Sepsis = อย่างน้อย ESI 2
      for (final id in _triFt.keys)
        if (_ftEsi2.contains(id))
          'Fast track ${erFastTrackById(id)?.name ?? id}',
      for (final (g, f) in _triRedHits()) 'Red flag $g: ${f.join(', ')}',
      for (final (o, _) in _triRiskOpts)
        if (_triRisk.contains(o)) o,
      if (gcs != null && gcs >= 9 && gcs <= 12) 'GCS ${n(gcs)} (9-12)',
      if (const ['สับสน', 'ซึม', 'ซึมมาก'].contains(_triLoc))
        'ความรู้สึกตัว: $_triLoc',
      if ((_triPain ?? 0) >= 7 && !_triWaive.contains('pain'))
        'Pain score $_triPain ≥ 7',
      if (_triBand == '< 3 เดือน' && bt != null && bt > 38)
        'อายุ < 3 เดือน ไข้ ${n(bt)} °C > 38',
      if (_triBand == '< 3 เดือน' && bt != null && bt < 36)
        'อายุ < 3 เดือน ตัวเย็น ${n(bt)} °C < 36',
    ];
    if (risk.isNotEmpty) return (2, risk);

    // 3 ประเมินแนวโน้มการใช้ทรัพยากร
    final acts = _triAct.where((a) => a != 'ไม่มี').toList();
    final nAct = acts.length + (acts.contains('หัตถการใหญ่') ? 1 : 0);
    final kidFever = _triBand == '3 เดือน-3 ปี' && bt != null && bt > 39;
    if (nAct > 1 || kidFever) {
      final why = [
        if (nAct > 1) 'มีมากกว่า 1 กิจกรรม: ${acts.join(', ')}',
        if (kidFever) 'อายุ 3 เดือน-3 ปี ไข้ ${n(bt)} °C > 39',
      ];
      // ESI 3 + V/S ผิดปกติ → ESI 2
      final danger = _triDanger();
      if (danger.isNotEmpty && !_triRecheckOk()) {
        return (2, ['ESI 3 + V/S dangerous zone', ...danger, ...why]);
      }
      return (
        3,
        [
          ...why,
          if (danger.isNotEmpty) 'วัด V/S ซ้ำแล้วกลับมาปกติ',
        ]
      );
    }
    if (nAct == 1) return (4, ['มี 1 กิจกรรม: ${acts.first}']);
    if (_triAct.contains('ไม่มี')) return (5, ['ไม่มีกิจกรรม']);
    return (null, const []);
  }

  /// เก็บค่าที่ไม่ใช่สัญญาณชีพลงเคสของผู้ป่วยใหม่ หน้าผู้ป่วยเห็นทันที (2026-12-24)
  /// ช่องกรอกใช้ร่วมกันทุกเคส: เก็บเฉพาะกลุ่มที่ฟอร์มที่กำลังบันทึกเป็นเจ้าของ
  /// [body] น้ำหนัก ส่วนสูง · [neuro] ความรู้สึกตัว GCS รูม่านตา ความปวด · [cc] อาการสำคัญ
  /// ช่องว่าง = ไม่ทับค่าเดิม
  void _triInfoCommit(String hn,
      {bool body = false, bool neuro = false, bool cc = false}) {
    if (!erCaseOf(hn).blank) return;
    final a = ErAdded();
    final old = erAdded[hn];
    a
      ..cc = old?.cc
      ..by = old?.by
      ..gcs = old?.gcs
      ..loc = old?.loc
      ..kg = old?.kg
      ..cm = old?.cm
      ..pain = old?.pain
      ..pupilR = old?.pupilR
      ..pupilL = old?.pupilL
      ..bodyAt = old?.bodyAt
      ..bodyFrom = old?.bodyFrom
      ..at = old?.at;
    var any = false;
    if (body) {
      final kg = _triVal('wt'), cm = _triVal('ht');
      if (kg != null && kg > 0.0) a.kg = kg;
      if (cm != null && cm > 0.0) a.cm = cm;
      if (kg != null || cm != null) {
        // ค่าเดิมจาก visit ก่อนที่ยังไม่ได้แก้ = ไม่ใช่ค่าที่วัดตอนนี้ (มีผลกับขนาดยา)
        final last = _qLastWt;
        final prior = last != null &&
            (kg == null || kg == last.$1) &&
            (cm == null || cm == last.$2);
        a
          ..bodyAt = prior ? null : _qClock(_triVsAt ?? DateTime.now())
          ..bodyFrom = prior
              ? '${last.$3.day} ${_FeaturesRegisterRegisterPagePart._thMonths[last.$3.month - 1]} ${(last.$3.year + 543) % 100}'
              : null;
        any = true;
      }
    }
    if (neuro) {
      // ประเมินไม่ครบ E V M = ยังไม่ลง · ตาบวมปิด (C) ลงเป็น C V M ไม่มีคะแนนรวม
      int? sc(String? x) => x == null || x.startsWith('C')
          ? null
          : int.tryParse(x.substring(1, 2));
      if ((sc(_triE) != null || (_triE?.startsWith('C') ?? false)) &&
          sc(_triV) != null &&
          sc(_triM) != null) {
        a.gcs = '$_triE $_triV $_triM';
        any = true;
      }
      if (_triLoc case final l?) {
        a.loc = l;
        any = true;
      }
      if (_triPain case final p?) {
        a.pain = p;
        any = true;
      }
      (double?, String?)? eye(String k) {
        final mm = double.tryParse(_triPupil[k] ?? ''), re = _triPupil['${k}r'];
        return mm == null && re == null ? null : (mm, re);
      }

      if (eye('R') case final r?) {
        a.pupilR = r;
        any = true;
      }
      if (eye('L') case final l?) {
        a.pupilL = l;
        any = true;
      }
    }
    if (cc) {
      final t = [..._qCc, _regCtl('cc').text.trim()]
          .where((x) => x.isNotEmpty)
          .join(', ');
      if (t.isNotEmpty) {
        a.cc = t;
        a.by = ErSession.instance.user?.name ?? a.by;
        any = true;
      }
    }
    if (any) {
      a.at ??= _qClock(_qAt);
      erAdded[hn] = a;
    }
  }

  /// ส่งค่า V/S ที่กรอกตอนคัดกรองไปเป็นรอบล่าสุดของผู้ป่วย (หน้าผู้ป่วยเห็นทันที)
  /// ค่าที่ไม่ได้วัด ใช้ค่าล่าสุดเดิมของเคส · ไม่กรอกเลย = ไม่เพิ่มรอบ
  void _triVsCommit(String hn) {
    _triInfoCommit(hn, body: true);
    const keys = ['hr', 'sbp', 'dbp', 'spo2', 'rr', 'bt'];
    if (keys.every((k) => _triVal(k) == null)) return;
    final c = erCaseOf(hn);
    double v(String k, List<double> old) =>
        _triVal(k) ?? (old.isEmpty ? 0.0 : old.last);
    erVsAdd(
        hn,
        _qClock(_triVsAt ?? DateTime.now()),
        v('hr', c.hr),
        v('sbp', c.sbp),
        v('dbp', c.dbp),
        v('spo2', c.spo2),
        v('rr', c.rr),
        v('bt', c.bt));
  }

  void _triSend(int level) {
    final p = _triP!;
    _triVsCommit(p.hn);
    _triInfoCommit(p.hn, neuro: true);
    final i = _patients.indexWhere((x) => x.hn == p.hn);
    final cc = _regSent[p.hn]?.$2 ?? const [];
    _triLogAdd(p.hn, p.esi?.level, level, _triAdvise().$2.join(', '));
    final done = _P(p.hn, p.name, _Stage.waitDoctor, 0,
        esi: _Esi.values[level - 1],
        bed: p.bed,
        type: _triPtype() ?? p.type,
        note: cc.isEmpty ? p.note : cc.join(', '));
    if (i >= 0) {
      _patients[i] = done;
    } else {
      _patients.insert(0, done);
    }
    // fast track ที่เปิดในหน้านี้ไปติดตามต่อในหน้าผู้ป่วย (ไม่เปิด = ไม่มีแฟ้ม)
    _ftOpened[p.hn] = Map.of(_triFt);
    _ftReal.add(p.hn);
    _ftCriteria[p.hn] = _triFtCriteria();
    ErFeedback.confirm();
    unawaited(Posthog().capture(
      eventName: 'patient_triage_completed',
      properties: {
        'triage_level': level,
        if ((_triPtype() ?? p.type)?.name case final t?) 'patient_type': t,
        'fast_track_enabled': _triFt.isNotEmpty,
      },
    ).catchError((_) {}));
    _closeTriage();
    setState(() => _open = _Phase.of(_Stage.waitDoctor));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
            'คัดกรอง ${p.name} เป็น ESI $level แล้ว ส่ง${_triZoneOf(level).$1} ${_triZoneOf(level).$2}',
            style: _t(12.0, color: Colors.white))));
  }

  /// การ์ด ESI ใต้คำอธิบายหน้าคัดกรอง: ระดับที่ระบบแนะนำ อัปเดตทันทีที่กรอก
  /// แตะเพื่อไปแท็บย่อย "ระดับ ESI" ดูเหตุผลและยืนยัน
  Widget _triEsiDock() {
    final (sug, why) = _triAdvise();
    final level = _triPick ?? sug;
    final esi = level == null ? null : _Esi.values[level - 1];
    // สีสายรัด: ระดับ ESI · ยังไม่มีระดับ = สายเทา
    // ตัวอักษรสีระดับบนป้ายขาว: ESI 3 (ส้ม) เข้มขึ้นให้อ่านผ่าน AA
    // บรรทัด Fast track: เปิดแล้วก่อน ไม่มีค่อยดูที่ระบบแนะนำ
    final ftWhy = _triFt.isEmpty ? _triFtWhy() : const <String, String>{};
    String nm(String id) => erFastTrackById(id)?.name ?? id;
    final (String, Color)? ft = _triFt.isNotEmpty
        ? (
            '${_triFt.keys.map(nm).join(', ')}  เปิดเมื่อ ${_taskClock(_triFt.values.reduce((a, b) => a.isBefore(b) ? a : b))} นาฬิกาเดินแล้ว',
            _ftRed
          )
        : ftWhy.isNotEmpty
            ? (
                'แนะนำ ${nm(ftWhy.keys.first)} จาก${ftWhy.values.first}',
                const Color(0xFFB06000)
              )
            : null;

    // การ์ดขาวขอบสีระดับ: เลขระดับ + ชื่อ + ที่มา | เหตุผล
    final label = AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      padding: const EdgeInsets.fromLTRB(12.0, 12.0, 18.0, 12.0),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: (esi?.color ?? _g5).withValues(alpha: 0.5)),
      ),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              // เลขระดับในกล่องสี ESI เปลี่ยนแบบเลื่อนจางเมื่อระดับเปลี่ยน
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                width: 48.0,
                height: 48.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: esi == null ? _panelSoft : esi.color,
                  borderRadius: BorderRadius.circular(6.0),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  transitionBuilder: (c, a) => FadeTransition(
                      opacity: a,
                      child: ScaleTransition(
                          scale: Tween(begin: 0.6, end: 1.0).animate(a),
                          child: c)),
                  child: Text(level == null ? '?' : '$level',
                      key: ValueKey(level),
                      style: _num(22.0,
                          color: esi == null ? _ink3 : Colors.white,
                          weight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 14.0),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                          esi == null
                              ? 'ESI ยังประเมินไม่ได้'
                              : 'ESI $level ${esi.en}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(15.0,
                              color: esi == null ? _ink2 : esi.color,
                              weight: FontWeight.w700)),
                      Text(
                          esi == null
                              ? 'กรอกอาการ สัญญาณชีพ และกิจกรรมที่ต้องทำ'
                              : _triPick != null
                                  ? 'เลือกโดยพยาบาล'
                                  : 'แนะนำโดยระบบ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              _t(12.5, color: _ink3, weight: FontWeight.w500)),
                    ]),
              ),
              if (level != null) ...[
                const SizedBox(width: 10.0),
                // แบนเนอร์แคบ: เหตุผลหดก่อน ชื่อระดับไม่โดนบีบ
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 200.0),
                    child: Text(
                        why.isEmpty
                            ? 'พยาบาลเลือกระดับเอง'
                            : why.length == 1
                                ? why.first
                                : '${why.first} และอีก ${why.length - 1} ข้อ',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: _t(12.0, color: _ink2, weight: FontWeight.w600)),
                  ),
                ),
              ],
              const SizedBox(width: 4.0),
              const Icon(Icons.chevron_right_rounded, size: 22.0, color: _ink3),
            ]),
            // Fast track ในป้ายเดียวกัน: เปิดแล้ว (แดง) หรือแนะนำ (ส้ม)
            // เคสทั่วไปไม่มีบรรทัดนี้ · แตะ = ไปการ์ด Fast track
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: ft == null
                  ? const SizedBox(width: double.infinity)
                  : GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _triGoFt,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Column(children: [
                          const Divider(height: 1.0, color: Color(0xFFE8EAED)),
                          const SizedBox(height: 8.0),
                          Row(children: [
                            Icon(Icons.bolt_rounded, size: 18.0, color: ft.$2),
                            const SizedBox(width: 4.0),
                            Expanded(
                              child: Text(ft.$1,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(13.0,
                                      color: ft.$2, weight: FontWeight.w600)),
                            ),
                            Text(_triFt.isEmpty ? 'ไปเปิดแฟ้ม' : 'ดูแฟ้ม',
                                style: _t(12.5,
                                    color: _blue, weight: FontWeight.w600)),
                            const SizedBox(width: 26.0),
                          ]),
                        ]),
                      ),
                    ),
            ),
          ]),
    );

    return _Press(
      radius: 8.0,
      child: GestureDetector(
        onTap: () => setState(() => _qSubOf['คัดกรอง'] = 'ระดับ ESI'),
        child: label,
      ),
    );
  }

  /// ไปการ์ด Fast track (แท็บย่อยอาการ) แล้วเลื่อนให้เห็น
  void _triGoFt() {
    HapticFeedback.selectionClick();
    setState(() => _qSubOf['คัดกรอง'] = 'อาการ');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _triFtKey.currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeInOutCubic,
          alignment: 0.05);
    });
  }

  // ------------------------------------------------------------ กลาง
  /// บันทึกประวัติการคัดแยก (เวลาจัดความเร่งด่วนเสร็จ = เวลาของรายการแรก)
  void _triLogAdd(String hn, int? from, int to, String why) {
    final log = _triLog.putIfAbsent(hn, () => []);
    log.add((
      DateTime.now(),
      from,
      to,
      log.isEmpty ? 'คัดแยกครั้งแรก' : 'คัดแยกซ้ำ',
      why,
      ErSession.instance.user?.name ?? '-',
    ));
  }

  /// ข้อมูลรับเข้าห้องฉุกเฉิน: เวลารับเข้า สภาพ ประเภท แผนก + ธง (UCEP ซ้ำ คดี DOA)
  /// แพทย์เวร (หน้าสรุปก่อนส่งตรวจ ใต้ระดับ ESI): พยาบาลคัดกรอง assign ได้หลายคน
  /// คนแรก = แพทย์หลัก · พยาบาล ER เปลี่ยนต่อได้ · รายชื่อ = แพทย์ในกะ + master er_doctor
  Widget _triDoctorPick() {
    String short(String n) => n.split(' ').take(2).join(' ');
    final docs = <(String, String?)>[
      for (final u in erStaff)
        if (u.role == ErRole.doctor) (u.name, u.face),
      for (final it in ErMaster.maybe?.table('er_doctor')?.activeItems ??
          const <ErMasterItem>[])
        // ชื่อย่อซ้ำกับแพทย์ในกะ · แพทย์สาขาอื่น (วงเล็บ) · บัญชีทดสอบ = ไม่แสดง
        if (!erStaff.any((u) => short(u.name) == short(it.name)) &&
            !it.name.contains('(') &&
            !it.name.contains('ทดสอบ') &&
            !it.name.contains('ทดลอง'))
          (it.name, null),
    ];
    // ปุ่มต่อคน (ผู้ใช้ 2026-11-27 "ไม่เลิศ"): บทบาทเห็นจากตัวปุ่มเลย
    // เลือกแล้ว = ฟ้าอ่อน ตัวกรมท่า (กฎตัวเลือก ไม่ใช้กรมท่าทึบที่สงวนให้ปุ่มหลัก "ส่งตรวจ")
    // แพทย์หลัก = ขอบหนา + ป้าย "แพทย์หลัก" กรมท่า · แพทย์ร่วม = ขอบบาง + คำว่าแพทย์ร่วม · ยังไม่เลือก = ขาว ขอบเทา
    // ชื่อบรรทัดบน บทบาทบรรทัดล่าง (ยังไม่เลือก = ชื่ออย่างเดียว)
    Widget pill(String name, String? face, double cw) {
      final i = _triDoctors.indexOf(name);
      final on = i >= 0, main = i == 0;
      final ink = on ? _blue : _inkTitle;
      return _Press(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(
                () => on ? _triDoctors.remove(name) : _triDoctors.add(name));
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: cw,
            height: 58.0,
            padding: const EdgeInsets.fromLTRB(7.0, 7.0, 12.0, 7.0),
            decoration: BoxDecoration(
              color: on ? const Color(0xFFE2EAF8) : _panel,
              borderRadius: BorderRadius.circular(100.0),
              border: Border.all(
                  color: on ? _blue : const Color(0xFFDADCE0),
                  width: main ? 2.0 : (on ? 1.0 : 0.8)),
            ),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(2.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on ? Colors.white : Colors.transparent,
                ),
                child: CircleAvatar(
                  radius: 20.0,
                  backgroundColor: _bg,
                  backgroundImage: face == null ? null : AssetImage(face),
                  child: face == null
                      ? const Icon(Icons.person_rounded,
                          size: 20.0, color: _ink3)
                      : null,
                ),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(short(name),
                          maxLines: 1,
                          style: _t(15.0,
                              color: ink,
                              weight: on ? FontWeight.w700 : FontWeight.w600)),
                    ),
                    if (main)
                      Container(
                        margin: const EdgeInsets.only(top: 2.0),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7.0, vertical: 1.0),
                        decoration: BoxDecoration(
                            color: _blue,
                            borderRadius: BorderRadius.circular(100.0)),
                        child: Text('แพทย์หลัก',
                            maxLines: 1,
                            style: _t(10.5,
                                color: Colors.white, weight: FontWeight.w700)),
                      )
                    else if (on)
                      Text('แพทย์ร่วม',
                          maxLines: 1,
                          style:
                              _t(11.5, color: _blue, weight: FontWeight.w600)),
                  ],
                ),
              ),
            ]),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: 34.0,
          child: Row(children: [
            Text('แพทย์เวร',
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w700)),
            const Spacer(),
            // เลือก ≥ 2 คน: ปุ่มสลับแพทย์หลักไปคนถัดไป (ปุ่มจริง ไม่ใช่ลิงก์ข้อความ)
            if (_triDoctors.length > 1)
              _Press(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _triDoctors.add(_triDoctors.removeAt(0)));
                  },
                  child: Container(
                    height: 34.0,
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(100.0),
                      border: Border.all(
                          color: const Color(0xFFDADCE0), width: 0.8),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.swap_horiz_rounded,
                          size: 18.0, color: _blue),
                      const SizedBox(width: 6.0),
                      Text('สลับแพทย์หลัก',
                          style:
                              _t(12.5, color: _blue, weight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
        // ยังไม่เลือกใคร = บอกวิธีเลือก · เลือกแล้ว บทบาทอยู่บนปุ่ม ไม่ต้องสรุปซ้ำ
        if (_triDoctors.isEmpty)
          Text('แตะเลือกได้หลายคน คนแรกเป็นแพทย์หลัก',
              style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
        const SizedBox(height: 8.0),
        // ขนาดสำหรับแท็บเล็ต: 2 คอลัมน์ ปุ่มสูง 58
        LayoutBuilder(builder: (context, box) {
          final cw = (box.maxWidth - 8.0) / 2;
          return Wrap(spacing: 8.0, runSpacing: 8.0, children: [
            for (final (n, f) in docs) pill(n, f, cw),
          ]);
        }),
      ]),
    );
  }

  Widget _qAdmitCard() {
    const subs = {
      'เป็นการรักษาด่วน (UCEP)': 'เข้าเกณฑ์เจ็บป่วยวิกฤต ใช้สิทธิ UCEP',
      'กลับมารักษาซ้ำ': 'กลับมาด้วยอาการเดิมภายใน 48 ชั่วโมง',
      'ผู้ป่วยคดี': 'ต้องเก็บหลักฐาน แจ้งตำรวจ',
      'เสียชีวิตก่อนมาถึง รพ.': 'Dead on arrival',
    };
    return _qCard(
      'การรับเข้าห้องฉุกเฉิน',
      count: 'ข้อมูลประกอบการรับบริการ',
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // แผนก: มีอยู่แล้วจาก backend (ผูกกับจุดบริการ) = แถวอ่านอย่างเดียว
        _qRow('แผนก', _qDeptName, src: 'ตามจุดบริการที่ลงชื่อเข้าใช้'),
        // ตัวเลือกเปิด/ปิด = แถวสวิตช์
        for (var i = 0; i < _qFlagOpts.length; i++)
          _qSwitchRow(
              _qFlagOpts[i].$1,
              subs[_qFlagOpts[i].$1] ?? '',
              _qFlags.contains(_qFlagOpts[i].$1),
              (v) => setState(() => v
                  ? _qFlags.add(_qFlagOpts[i].$1)
                  : _qFlags.remove(_qFlagOpts[i].$1)),
              last: i == _qFlagOpts.length - 1),
      ]),
    );
  }

  // ------------------------------------------------ รูปแบบแสดงข้อมูลแบบ Google settings
  // ข้อมูลที่มีอยู่แล้ว = แถวอ่านอย่างเดียว (ชื่อช่องเทาซ้าย | ค่า | ✎ แก้)
  // ข้อมูลที่ต้องกรอก = ช่องกรอก/ตัวเลือก · ประกาศสำคัญ = banner ไอคอน + ข้อความ
  // ตัวเลือกเปิด/ปิด = แถวสวิตช์

  /// แถวข้อมูลอ่านอย่างเดียว · onEdit = แตะทั้งแถวเพื่อแก้ (มี ✎) · src = ที่มาของข้อมูล
  Widget _qRow(String k, String v,
      {VoidCallback? onEdit,
      bool bad = false,
      String? src,
      bool last = false}) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: 52.0),
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFE8EAED))),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        SizedBox(
          width: 180.0,
          child:
              Text(k, style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(v.isEmpty ? '-' : v,
                  style: _t(14.0,
                      color: bad ? _red : (v.isEmpty ? _ink3 : _inkTitle),
                      weight: FontWeight.w500)),
              if (src != null)
                Text(src,
                    style: _t(11.0, color: _ink3, weight: FontWeight.w500)),
            ],
          ),
        ),
        if (onEdit != null)
          const Icon(Icons.edit_outlined, size: 18.0, color: _blue),
      ]),
    );
    if (onEdit == null) return row;
    return _Press(
      scale: 0.99,
      radius: 4.0,
      child: GestureDetector(
          behavior: HitTestBehavior.opaque, onTap: onEdit, child: row),
    );
  }

  /// banner แบบ Google (AdSense): พื้นสีอ่อนเรียบ ไม่มีขอบ ไอคอนวงกลมซ้าย
  /// หัวข้อ + คำอธิบาย · ปุ่มข้อความ (text button) ชิดขวา
  Widget _qBanner(IconData ic, String text, Color tone,
      {String? sub,
      String? action,
      VoidCallback? onAction,
      String? action2,
      VoidCallback? onAction2}) {
    final isRed = tone == _red;
    final bg = isRed ? const Color(0xFFFCE8E6) : const Color(0xFFE2EAF8);
    final fg = isRed ? const Color(0xFFC5221F) : const Color(0xFF1967D2);
    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 12.0, 14.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Row(children: [
        Container(
          width: 36.0,
          height: 36.0,
          decoration:
              const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: Icon(ic, size: 20.0, color: fg),
        ),
        const SizedBox(width: 14.0),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text,
                  style: _t(14.0,
                      color: const Color(0xFF202124), weight: FontWeight.w600)),
              if (sub != null) ...[
                const SizedBox(height: 2.0),
                Text(sub,
                    style: _t(13.0,
                        color: const Color(0xFF5F6368),
                        weight: FontWeight.w500)),
              ],
            ],
          ),
        ),
        // ปุ่มข้อความ (เช่น ไปที่ช่องที่ยังว่าง / ออก HN) เรียงต่อกันชิดขวา
        for (final (t, f) in [(action, onAction), (action2, onAction2)])
          if (t != null)
            _Press(
              radius: 4.0,
              child: GestureDetector(
                onTap: f,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40.0),
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  alignment: Alignment.center,
                  child: Text(t,
                      style: _t(14.0, color: fg, weight: FontWeight.w600)),
                ),
              ),
            ),
      ]),
    );
  }

  /// แถวสวิตช์ (เปิด/ปิด) แบบหน้าตั้งค่า: ชื่อ + คำอธิบาย | Switch
  Widget _qSwitchRow(String k, String sub, bool on, ValueChanged<bool> set,
          {bool last = false}) =>
      _Press(
        scale: 0.99,
        radius: 4.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            set(!on);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 56.0),
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            decoration: BoxDecoration(
              border: last
                  ? null
                  : const Border(bottom: BorderSide(color: Color(0xFFE8EAED))),
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k,
                        style: _t(14.0,
                            color: _inkTitle, weight: FontWeight.w500)),
                    Text(sub,
                        style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
                  ],
                ),
              ),
              Switch(
                value: on,
                activeThumbColor: Colors.white,
                activeTrackColor: _blue,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  set(v);
                },
              ),
            ]),
          ),
        ),
      );

  /// กรอบแขนสายรัด ESI ในการ์ดพระเอก (ขวา, กว้าง, ล่าง) · สูงเต็มการ์ด · ขวาติดลบ = ล้นขอบขวา (ถูกตัด)
  static const _esiArmBox = (-40.0, 196.0, 0.0);

  /// ท่า/กล้องของแขนสายรัด (ค่าที่ไม่ระบุใช้ค่าเริ่มต้นใน ErEsiGauge3D)
  static const Map<String, double> _esiArmPose = {
    // ถอยกล้องให้แขนเล็กลง มือทั้งมืออยู่ในกรอบ (ผู้ใช้ 2026-11-26 "แขนใหญ่ไป")
    'd': 1.12,
    'ly': -0.095,
    // ไม่จางทั้งปลายนิ้วและท่อนแขน ("ไม่เอาฟุ้ง") · ท่อนแขนยาวลงไปถูกขอบล่างการ์ดตัด
    'tf': 0.0,
    'ef': 0.0,
  };

  /// slider ระดับ ESI 1–5 = [_EsiLevelSlider] (หน้าตาและการเคลื่อนไหวชุดเดียวกับแถบคะแนนปวด)
  /// ยังไม่เลือกเอง = วงอยู่ที่ระดับที่ระบบแนะนำ
  Widget _esiSlider(int? level, int? sug, ValueChanged<int> pick) =>
      _EsiLevelSlider(value: level ?? sug, suggested: sug, onChanged: pick);

  /// แถวเลือกค่า (หน้าตาเดียวกับ [_qPickRow]) ผูกกับค่าภายนอก: ชื่อซ้าย 180 | ค่า ⌄ · แตะ = แผ่นเลือก
  Widget _qPickRowV(
          String label, String? v, List<String> opts, ValueChanged<String> pick,
          {bool last = false}) =>
      // key 'pick:ชื่อช่อง' = รายการ "ในหน้านี้" เลื่อนมาหาช่องที่ยังว่างได้
      KeyedSubtree(
        key: _qNoKeys
            ? null
            : _qFieldKeys.putIfAbsent('pick:$label', GlobalKey.new),
        child: _Press(
          scale: 0.99,
          radius: 4.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _qSheetPick(label, v, opts, pick),
            child: Container(
              constraints: const BoxConstraints(minHeight: 56.0),
              decoration: BoxDecoration(
                border: last
                    ? null
                    : const Border(
                        bottom: BorderSide(color: Color(0xFFE8EAED))),
              ),
              child: Row(children: [
                SizedBox(
                  width: 180.0,
                  child: Text(label,
                      style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
                ),
                Expanded(
                  child: Text(v ?? 'เลือก',
                      style: _t(14.0,
                          color: v == null ? _g5 : _inkTitle,
                          weight: FontWeight.w500)),
                ),
                const Icon(Icons.expand_more_rounded, size: 20.0, color: _blue),
              ]),
            ),
          ),
        ),
      );

  /// bottom sheet เลือกค่าจากรายการ (ใช้ทั้งช่องเลือกและแถวเลือก)
  void _qSheetPick(
      String k, String? v, List<String> opts, ValueChanged<String> on) {
    HapticFeedback.selectionClick();
    _placedSheet<void>(
      context: context,
      backgroundColor: _panel,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560.0),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20.0, 10.0, 20.0, 16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40.0,
                    height: 4.0,
                    decoration: BoxDecoration(
                      color: _line,
                      borderRadius: BorderRadius.circular(2.0),
                    ),
                  ),
                ),
                const SizedBox(height: 14.0),
                Text(k,
                    style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
                const SizedBox(height: 8.0),
                for (final o in opts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6.0),
                    child: _qOpt(o, null, o == v, () {
                      on(o);
                      Navigator.of(ctx).pop();
                    }, h: 52.0),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// grid คอลัมน์เท่ากัน
  Widget _qGrid(int cols, List<Widget> kids, {double gap = 8.0}) =>
      LayoutBuilder(builder: (context, bc) {
        final w = (bc.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (final k in kids) SizedBox(width: w, child: k),
        ]);
      });

  /// การเข้าห้องฉุกเฉิน: วันที่ เวลา เวร + สภาพผู้ป่วย (หน้าคัดกรองเดิม ส่วนแรก)
  Widget _qVisitInCard(Widget arrive) {
    Future<void> pickArrive() async {
      final now = DateTime.now();
      final d = await _dtSheet(
        title: 'วันเวลาเข้าห้องฉุกเฉิน',
        initial: _qAt.isAfter(now) ? now : _qAt,
        first: now.subtract(const Duration(days: 7)),
        last: now,
        pastQuick: true,
      );
      if (d != null && mounted) setState(() => _qAt = d);
    }

    final hhmm =
        '${_qAt.hour.toString().padLeft(2, '0')}:${_qAt.minute.toString().padLeft(2, '0')}';
    return _qCard(
      'การเข้าห้องฉุกเฉิน',
      sum: '${_thDate(_qAt)} ${_clock(hhmm)}  ${_qShift ?? ''}  $_qArrive',
      done: _qShift != null,
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // วันเวลา เวร: ระบบเติมให้แล้ว = แถวอ่าน แตะเพื่อแก้
        // วันเวลาเข้าห้อง: แผ่นปฏิทิน + วงล้อเวลาของ ER (_dtSheet) ชุดเดียวกับ "สั่งเมื่อ"
        _qRow('วันที่เข้าห้องฉุกเฉิน', _thDate(_qAt), onEdit: pickArrive),
        _qRow('เวลาที่เข้าห้องฉุกเฉิน', _clock(hhmm), onEdit: pickArrive),
        _qRow('เวร', _qShift ?? '', onEdit: () {
          final i = _qShifts.indexOf(_qShift ?? '');
          setState(() => _qShift = _qShifts[(i + 1) % _qShifts.length]);
        }, src: 'ตามเวลาปัจจุบัน แตะเพื่อเปลี่ยน', last: true),
        const SizedBox(height: 16.0),
        Text('สภาพผู้ป่วย',
            style: _t(11.5, color: _ink2, weight: FontWeight.w600)),
        const SizedBox(height: 6.0),
        arrive,
      ]),
    );
  }

  /// ข้อมูลการมา: ประเภทการมา มาจากหน่วยบริการ (เฉพาะส่งต่อ) ผู้นำส่ง
  Widget _qArrivalCard() {
    final refer = _qArrType == 'ส่งต่อจากสถานพยาบาลอื่นๆ';
    return _qCard(
      'ข้อมูลการมา',
      sum: [_qArrType, if (refer) _qFrom, _qBringer]
          .whereType<String>()
          .join('  '),
      done: _qArrType != null && _qBringer != null,
      // แถวแบบเดียวกับข้อมูลผู้ป่วย: ชื่อซ้าย | ค่าที่เลือก ⌄ ขวา (แตะ = แผ่นเลือก) ไม่ใช่กล่อง dropdown
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _qPickRowV(
            'ประเภทการมา',
            _qArrType,
            _qArrTypes,
            (v) => setState(() {
                  _qArrType = v;
                  // เติมผู้นำส่งตามประเภทการมา (แก้ทีหลังได้)
                  final by = switch (v) {
                    'มาเอง' => 'มาเอง',
                    'ส่งตัวโดย BLS' => 'หน่วยกู้ชีพ ระดับพื้นฐาน (BLS)',
                    'ส่งตัวโดย ILS' => 'หน่วยกู้ชีพ ระดับกลาง (ILS)',
                    'ส่งตัวโดย ALS' => 'หน่วยกู้ชีพ ระดับสูง (ALS)',
                    'ส่งต่อจากสถานพยาบาลอื่นๆ' => 'รถพยาบาลโรงพยาบาลต้นทาง',
                    _ => null,
                  };
                  if (by != null) _qBringer = by;
                })),
        if (refer)
          _qPickRowV('มาจากหน่วยบริการ', _qFrom, _qFroms,
              (v) => setState(() => _qFrom = v)),
        _qPickRowV('ผู้นำส่ง', _qBringer, _qBringers,
            (v) => setState(() => _qBringer = v),
            last: true),
      ]),
    );
  }

  /// ความรู้สึกตัว + GCS (E V M → คะแนนลงช่อง GCS) + รูม่านตา ซ้าย/ขวา
  Widget _triNeuroCard() {
    int? sc(String? s) => s == null ? null : int.tryParse(s.substring(1, 2));
    final e = _triE == 'C-ตาบวมปิด' ? null : sc(_triE);
    final v = sc(_triV), m = sc(_triM);
    void syncGcs() {
      final ee = _triE == 'C-ตาบวมปิด' ? null : sc(_triE);
      final vv = sc(_triV), mm = sc(_triM);
      // คะแนนรวมมาจาก E V M เท่านั้น เลือกไม่ครบ = ยังไม่มีค่า
      _triCtl('gcs').text =
          ee != null && vv != null && mm != null ? '${ee + vv + mm}' : '';
    }

    String pupil(String side) {
      final s = _triPupil[side], r = _triPupil['${side}r'];
      if (s == null && r == null) return '-';
      return '${s == null ? '-' : '$s mm'} ${r ?? ''}'.trim();
    }

    final gcsText = e != null && v != null && m != null
        ? 'GCS ${e + v + m} (E$e V$v M$m)'
        : null;
    // แผงแคบ (กิจกรรมสังเกตอาการ): แถวเรียบแบบรายการวันเวลา (_procRow) ชื่อซ้าย ค่าขวา ›
    // E V M แตะแล้วเปิด sheet การ์ดภาพเต็มกว้าง (ชุดเดียวกับหน้าคัดกรอง) · รูม่านตา = หน้า 3D เดิม
    if (_qVsPlain) {
      String? optLabel(String k, List<String> opts, String? cur) {
        if (cur == null) return null;
        final sc = cur.startsWith('C') ? 'C' : cur.substring(1, 2);
        return '$k$sc ${_TriagePagePart._gcsShort[k]![opts.indexOf(cur)]}';
      }

      void pickGcs(String name, String k, List<String> opts, String? cur,
              void Function(String) set) =>
          _placedSheet<void>(
            context: context,
            constraints: const BoxConstraints(maxWidth: 720.0),
            builder: (ctx) => Container(
              padding: const EdgeInsets.fromLTRB(24.0, 18.0, 12.0, 24.0),
              decoration: const BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.all(Radius.circular(20.0)),
              ),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(name,
                            style: _t(22.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                      ),
                      IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, color: _ink2)),
                    ]),
                    const SizedBox(height: 8.0),
                    Padding(
                      padding: const EdgeInsets.only(right: 12.0),
                      child: _gcsRow(name, k, opts, cur, (x) {
                        Navigator.pop(ctx);
                        setState(() {
                          set(x);
                          syncGcs();
                        });
                      }),
                    ),
                  ]),
            ),
          );

      final sum = gcsText == null ? null : e! + v! + m!;
      final aniso = _triPupil['R'] != null &&
          _triPupil['L'] != null &&
          (double.parse(_triPupil['R']!) - double.parse(_triPupil['L']!))
                  .abs() >=
              1;
      return KeyedSubtree(
        key: _qNoKeys
            ? null
            : _qFieldKeys.putIfAbsent('gcs:card', GlobalKey.new),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // การ์ดคะแนน GCS ใบเดี่ยว แบบการ์ด ISS/RTS หน้าอุบัติเหตุ: ชื่อ · ตัวเลขใหญ่ (เด้งเมื่อเปลี่ยน) · ป้ายระดับ
          // ใต้ = แถบช่วง 3–15 (≤ 8 รุนแรง · 9–12 ปานกลาง · 13–15 เล็กน้อย) จุดเลื่อนไปที่ค่าจริง
          Builder(builder: (_) {
            const amber = Color(0xFFDC8610);
            final col = sum == null
                ? _ink3
                : sum <= 8
                    ? _red
                    : sum <= 12
                        ? amber
                        : _green;
            final lv = sum == null
                ? null
                : sum <= 8
                    ? 'Severe'
                    : sum <= 12
                        ? 'Moderate'
                        : 'Mild';
            double f(num x) => (x - 3) / 12;
            return Container(
              margin: const EdgeInsets.fromLTRB(0.0, 4.0, 0.0, 8.0),
              padding: const EdgeInsets.fromLTRB(14.0, 10.0, 14.0, 10.0),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text('GCS',
                          style:
                              _t(12.5, color: _ink2, weight: FontWeight.w600)),
                      const SizedBox(width: 8.0),
                      KeyedSubtree(
                        key: ValueKey('obs-gcs-$sum'),
                        child: _PeStatusPop(
                          delay: Duration.zero,
                          child: Text(sum == null ? '—' : '$sum',
                              style: _num(20.0,
                                  color: sum == null
                                      ? _ink3
                                      : sum <= 8
                                          ? _red
                                          : _inkTitle,
                                  weight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      Text('E${e ?? '-'} V${v ?? '-'} M${m ?? '-'}',
                          style: _num(12.0,
                              color: _ink3, weight: FontWeight.w600)),
                      const Spacer(),
                      if (lv != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7.0, vertical: 1.0),
                          decoration: BoxDecoration(
                            color: col.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(100.0),
                          ),
                          child: Text(lv,
                              style: _t(11.0,
                                  color: col, weight: FontWeight.w700)),
                        )
                      else
                        Text('รอ E V M',
                            style: _t(11.0,
                                color: _ink3, weight: FontWeight.w500)),
                    ]),
                    const SizedBox(height: 6.0),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: sum == null ? -1.0 : f(sum)),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      builder: (_, t, __) => SizedBox(
                        height: 12.0,
                        width: double.infinity,
                        child: CustomPaint(
                            painter: _AccBandPainter(bands: [
                          (f(3), f(8), _red.withValues(alpha: 0.75)),
                          (f(9), f(12), amber.withValues(alpha: 0.45)),
                          (f(13), f(15), const Color(0xFFB0B5BB)),
                        ], at: t < 0 ? null : t, dot: col)),
                      ),
                    ),
                  ]),
            );
          }),
          _procRow('ความรู้สึกตัว', _triLoc,
              first: true,
              placeholder: 'ยังไม่ประเมิน',
              // มือถือ: แผ่นเดียวต่อเนื่อง 4 ข้อ เลือกแล้วไปข้อถัดไปเอง (ผู้ใช้ 2026-12-22)
              onTap: () => _ptPhone
                  ? _admNeuroSheet(0, syncGcs)
                  : _soFilterSheet(
                      title: 'ความรู้สึกตัว',
                      cats: [('ความรู้สึกตัว', _triLocOpts)],
                      current: _triLoc,
                      onPick: (o) => setState(() => _triLoc = o),
                    )),
          _procRow('การลืมตา', optLabel('E', _triEOpts, _triE),
              placeholder: 'ยังไม่ประเมิน',
              onTap: () => _ptPhone
                  ? _admNeuroSheet(1, syncGcs)
                  : pickGcs('การลืมตา (E)', 'E', _triEOpts, _triE,
                      (x) => _triE = _triE == x ? null : x)),
          _procRow('การพูด', optLabel('V', _triVOpts, _triV),
              placeholder: 'ยังไม่ประเมิน',
              onTap: () => _ptPhone
                  ? _admNeuroSheet(2, syncGcs)
                  : pickGcs('การตอบสนองทางวาจา (V)', 'V', _triVOpts, _triV,
                      (x) => _triV = _triV == x ? null : x)),
          _procRow('การเคลื่อนไหว', optLabel('M', _triMOpts, _triM),
              placeholder: 'ยังไม่ประเมิน',
              onTap: () => _ptPhone
                  ? _admNeuroSheet(3, syncGcs)
                  : pickGcs('การตอบสนองทางการเคลื่อนไหว (M)', 'M', _triMOpts,
                      _triM, (x) => _triM = _triM == x ? null : x)),
          const Divider(height: 1.0, indent: 8.0, endIndent: 8.0, color: _line),
          Padding(
            padding: const EdgeInsets.fromLTRB(8.0, 14.0, 8.0, 8.0),
            child: Text('รูม่านตา',
                style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
          ),
          _pupilFace(),
          if (aniso) ...[
            const SizedBox(height: 10.0),
            _qBanner(
                Icons.warning_rounded,
                'รูม่านตาไม่เท่ากัน ขวา ${_triPupil['R']} มม. ซ้าย ${_triPupil['L']} มม.',
                _red,
                sub:
                    'Anisocoria ต่างกันตั้งแต่ 1 มม. ประเมินระบบประสาทซ้ำและแจ้งแพทย์'),
          ],
          const SizedBox(height: 12.0),
        ]),
      );
    }
    final aniso = _triPupil['R'] != null &&
        _triPupil['L'] != null &&
        (double.parse(_triPupil['R']!) - double.parse(_triPupil['L']!)).abs() >=
            1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      KeyedSubtree(
        key: _qNoKeys
            ? null
            : _qFieldKeys.putIfAbsent('gcs:card', GlobalKey.new),
        // AI เพิ่งเติม GCS / ความรู้สึกตัวจากคำเล่า = การ์ดเรืองแสงแวบหนึ่ง
        child: _QAiGlow(
          at: _qGlowOf(const ['gcs:', 'loc:']),
          inset: const EdgeInsets.only(bottom: 16.0),
          // การ์ดรูปแฟ้มแบบการ์ดอาการสำคัญ: ป้ายในหูแฟ้ม
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: Builder(builder: (context) {
              const label = 'GCS';
              final tab = 14.0 + _qTagW(label) + 12.0 + 6.0;
              return Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  child: CustomPaint(
                    foregroundPainter: _QFolderTabEdge(tab),
                    child: ClipPath(
                      clipper: _QFolderTabClip(tab),
                      // หัวเทาไล่ลงมาเป็นขาวก่อนถึงแท็บ · แท็บและตัวเลือกพื้นขาว
                      child: Column(children: [
                        Container(
                          height: _neuroHeadH,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFEEF1F5), _panel]),
                          ),
                        ),
                        const Expanded(
                            child: SizedBox(
                                width: double.infinity,
                                child: ColoredBox(color: _panel))),
                      ]),
                    ),
                  ),
                ),
                Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // คนไข้ส่วนใหญ่ปกติ: แตะเดียวครบความรู้สึกตัว E V M แล้วค่อยแก้ข้อที่ต่าง
                      // ไม่รวมรูม่านตา (เป็นค่าที่ต้องวัด) · กดซ้ำ = คืนคำตอบก่อนหน้า
                      // อยู่ใน builder ของตัวเอง: แตะแล้ววาดใหม่เฉพาะส่วนนี้ ([_neuroSet])
                      RepaintBoundary(
                        child: StatefulBuilder(
                            builder: (_, set) => _neuroLive(set, syncGcs)),
                      ),
                      const SizedBox(height: 24.0),
                    ]),
                Positioned(left: 18.0, top: 12.0, child: _qTag(label)),
              ]);
            }),
          ),
        ),
      ),
      // รูม่านตา: อยู่นอกการ์ด GCS (ผู้ใช้ 2026-12-25) banner ภาพหุ่นหันข้าง
      // กดแล้วหน้าเดียวกันหันมากางเป็นการ์ดประเมินของตัวเอง
      _pupilPanel(),
      // รูม่านตาไม่เท่ากัน ≥ 1 มม.: banner แดงแบบเดียวกับแพ้ยา
      if (aniso) ...[
        const SizedBox(height: 10.0),
        _qBanner(
            Icons.warning_rounded,
            'รูม่านตาไม่เท่ากัน ขวา ${_triPupil['R']} มม. ซ้าย ${_triPupil['L']} มม.',
            _red,
            sub:
                'Anisocoria ต่างกันตั้งแต่ 1 มม. ประเมินระบบประสาทซ้ำและแจ้งแพทย์'),
      ],
      const SizedBox(height: 16.0),
    ]);
  }

  /// แตะในการ์ด GCS: วาดใหม่เฉพาะหัวการ์ดกับตัวเลือกก่อน ให้ท่าขยับลื่น
  /// แล้วค่อยวาดทั้งหน้า (สารบัญขวา แถบบน) หลังขยับจบ
  void _neuroSet(StateSetter set, VoidCallback f) {
    set(f);
    _triNeuroT?.cancel();
    _triNeuroT = Timer(const Duration(milliseconds: 460), () {
      if (mounted) setState(() {});
    });
  }

  Widget _neuroLive(StateSetter set, VoidCallback syncGcs) {
    int? sc(String? s) => s == null ? null : int.tryParse(s.substring(1, 2));
    final good = [
      _triLocOpts.first,
      _triEOpts.first,
      _triVOpts.first,
      _triMOpts.first
    ];
    final now = [_triLoc, _triE, _triV, _triM];
    final normal =
        [for (var k = 0; k < 4; k++) now[k] == good[k]].every((x) => x);
    void setNormal() {
      HapticFeedback.mediumImpact();
      _neuroSet(set, () {
        final to = normal
            ? (_triNeuroPrev ?? const <String?>[null, null, null, null])
            : good;
        _triNeuroPrev = normal ? null : now;
        _triNeuroAll = !normal;
        _triLoc = to[0];
        _triE = to[1];
        _triV = to[2];
        _triM = to[3];
        syncGcs();
      });
    }

    return _neuroStage(_triE == 'C-ตาบวมปิด' ? null : sc(_triE), sc(_triV),
        sc(_triM), syncGcs, (f) => _neuroSet(set, f),
        quick: _neuroQuick(normal, setNormal));
  }

  /// ปุ่มลัด "ปกติทุกค่า" ([ErGcsQuick]): กดแล้วสีเขียวหดเป็นช่องที่ถูกติ๊ก เผยค่าทั้งสี่ข้อ
  /// (ผู้ใช้ 2026-12-25 "แค่เปลี่ยนสีเปลี่ยนคำมันดูไม่สื่อ" "motion ยังไม่เลิศ")
  /// แก้ข้อใดข้อหนึ่ง = กลับเป็นปุ่มเขียว
  Widget _neuroQuick(bool normal, VoidCallback onTap) => ErGcsQuick(
        on: normal,
        values: [
          if (normal) ...[
            _triLoc!,
            'E${_triE!.substring(1, 2)}',
            'V${_triV!.substring(1, 2)}',
            'M${_triM!.substring(1, 2)}'
          ]
        ],
        onTap: onTap,
        text: _t(15.0),
        number: _num(15.0),
        ink: _inkTitle,
        link: _blue,
      );

  /// ความสูงหัวแฟ้มของการ์ด GCS: ก้อนซ้าย ชื่อ ปุ่มลัด เรียงลงมา · ขวา = ใบประเมิน
  static const double _neuroHeadH = 152.0;

  /// แถบแท็บสี่ข้อใต้หัวแฟ้ม
  static const double _neuroTabH = 52.0;

  // ---------------------------------------------------------- GCS แบบภาพ
  /// ป้ายสั้นใต้ภาพของแต่ละตัวเลือก (ตามลำดับใน _triEOpts/_triVOpts/_triMOpts)
  static const Map<String, List<String>> _gcsShort = {
    // คำตามแผ่นประเมิน GCS มาตรฐาน
    'E': [
      'ลืมตาเอง',
      'ลืมตาเมื่อเรียก',
      'ลืมตาเมื่อเจ็บ',
      'ไม่ลืมตา',
      'ตาบวมปิด'
    ],
    'V': [
      'พูดคุยรู้เรื่อง',
      'พูดสับสน',
      'พูดเป็นคำ ๆ',
      'ส่งเสียงไม่เป็นคำ',
      'ไม่ออกเสียง'
    ],
    'M': [
      'ทำตามคำสั่งได้',
      'ระบุตำแหน่งเจ็บ',
      'ถอนหนีความเจ็บ',
      'เกร็งงอผิดปกติ',
      'เกร็งเหยียด',
      'ไม่ตอบสนอง'
    ],
  };

  /// ตาบวมปิด และเลือก V M แล้ว = ประเมินครบ แต่ไม่มีคะแนนรวม · คืน "EC V5 M6"
  String? _triGcsClosed() =>
      (_triE?.startsWith('C') ?? false) && _triV != null && _triM != null
          ? 'EC ${_triV!.substring(0, 2)} ${_triM!.substring(0, 2)}'
          : null;

  /// ความรู้สึกตัว + GCS ในหน้าคัดกรอง (ผู้ใช้ 2026-12-25 "ยังไม่เลิศและใช้ยาก": เดิม 21 ตัวเลือกพร้อมกัน)
  /// ซ้าย = ผู้ป่วยคนเดียว แสดงภาพตามคำตอบล่าสุด + คะแนนรวม
  /// ขวา = ถามทีละข้อ แตะที่เดิม เลือกแล้วไปข้อที่ยังว่างเอง (จังหวะเดียวกับ [_admNeuroSheet])
  Widget _neuroStage(int? e, int? v, int? m, VoidCallback syncGcs,
      void Function(VoidCallback) redraw,
      {required Widget quick}) {
    const names = ['ความรู้สึกตัว', 'การลืมตา', 'การพูด', 'การเคลื่อนไหว'];
    const keys = ['', 'E', 'V', 'M'];
    final opts = [_triLocOpts, _triEOpts, _triVOpts, _triMOpts];
    final cur = [_triLoc, _triE, _triV, _triM];
    final at = _triNeuroAt.clamp(0, 3);
    String score(String o) => o.startsWith('C') ? 'C' : o.substring(1, 2);

    void put(int k, String? x) {
      switch (k) {
        case 0:
          _triLoc = x;
        case 1:
          _triE = x;
        case 2:
          _triV = x;
        default:
          _triM = x;
      }
    }

    void go(int k) {
      _triNeuroFwd = k >= _triNeuroAt;
      _triNeuroAt = k;
    }

    void pick(String o) {
      HapticFeedback.selectionClick();
      redraw(() {
        _triNeuroAll = false;
        // แตะซ้ำ = ล้างข้อนี้ อยู่ที่เดิม
        if (cur[at] == o) {
          put(at, null);
          syncGcs();
          return;
        }
        put(at, o);
        syncGcs();
        // ข้อถัดไปที่ยังว่าง (วนกลับมาข้อที่ข้ามไว้) · ครบแล้ว = อยู่ที่เดิม
        for (var n = 1; n < 4; n++) {
          final k = (at + n) % 4;
          if (cur[k] == null) return go(k);
        }
      });
    }

    final sum = e != null && v != null && m != null ? e + v + m : null;
    // ผลรวม มุมขวาบนของหัวการ์ด (ผู้ใช้ 2026-12-25): ขึ้นเมื่อครบ E V M เท่านั้น
    final (lv, note, tone) = sum == null
        ? (_triGcsClosed() != null ? 'ตาบวมปิด' : null, 'ไม่มีคะแนนรวม', _ink2)
        : sum <= 8
            ? ('Severe', 'ดูแล\nทางเดินหายใจ', _red)
            : sum <= 12
                ? ('Moderate', null, const Color(0xFFDC8610))
                : ('Mild', null, _inkTitle);
    final result =
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: ScaleTransition(
                      scale: Tween(begin: 0.8, end: 1.0).animate(a), child: c)),
              child: Text(sum == null ? '–' : '$sum',
                  key: ValueKey(sum),
                  style: _num(44.0,
                          color: sum == null ? _g5 : tone,
                          weight: FontWeight.w700)
                      .copyWith(height: 1.1)),
            ),
            Text(' /15',
                style: _t(18.0, color: _ink3, weight: FontWeight.w500)),
          ]),
      if (lv != null) ...[
        Text(lv, style: _t(16.0, color: tone, weight: FontWeight.w700)),
        if (note != null)
          Text(note,
              textAlign: TextAlign.right,
              style:
                  _t(13.0, color: tone, weight: FontWeight.w600, height: 1.25)),
      ],
    ]);

    // สีของตัวเลือก (กล่อง แท็บ และจุดบนกระดาษใช้ชุดเดียวกัน) ดีสุดเขียว → แย่สุดแดง
    // ความรู้สึกตัวไม่มีคะแนน ใช้ลำดับห้าขั้นชุดเดียวกับ V
    (Color, Color) toneOf(int k, String o) => k == 0
        ? _gcsTone('V', '${5 - opts[0].indexOf(o)}')
        : _gcsTone(keys[k], score(o));
    // สีของคำตอบ · ยังไม่ตอบ = null
    Color? tint(int k) => cur[k] == null ? null : toneOf(k, cur[k]!).$1;

    // ใบประเมิน: หนึ่งข้อหนึ่งแผ่น เปลี่ยนข้อ = พลิกหน้า ([ErGcsPaper])
    const subs = [
      'Glasgow Coma Score',
      'Eye opening',
      'Verbal response',
      'Motor response'
    ];
    Widget paper(double d) => ErGcsPaper(
          size: d,
          at: at,
          text: _t(14.0),
          pages: [
            for (var k = 0; k < 4; k++)
              ErGcsPage(
                head: k == 0
                    ? 'GCS'
                    : cur[k] == null
                        ? keys[k]
                        : '${keys[k]}${score(cur[k]!)}',
                sub: subs[k],
                headColor: k == 0 || cur[k] == null
                    ? const Color(0xFF41434B)
                    : tint(k)!,
                dots: [for (final o in opts[k]) toneOf(k, o).$1],
                sel: cur[k] == null ? -1 : opts[k].indexOf(cur[k]!),
              ),
          ],
        );

    // หูดัชนีของแฟ้ม หนึ่งข้อหนึ่งหู วาดด้วยเส้นขอบ ไม่มีพื้นสี (ผู้ใช้ 2026-12-25 "tabbar ไม่เลิศ"
    // "เอาแค่สี surface ออก"): ข้อที่เปิดอยู่ = หูเปิดต่อกับตัวเลือกข้างล่าง เลื่อนไปพร้อมรายการ
    // ตอบแล้ว = ป้ายคะแนนสีเดียวกับในปุ่ม
    final tabs = SizedBox(
      height: _TriagePagePart._neuroTabH,
      child: Stack(children: [
        Positioned.fill(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: at.toDouble()),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => CustomPaint(painter: _NeuroTabPainter(v, 4)),
          ),
        ),
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: _NeuroTabPainter.side),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var k = 0; k < 4; k++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (k == at) return;
                    HapticFeedback.selectionClick();
                    redraw(() => go(k));
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                        8.0, _NeuroTabPainter.inset, 8.0, 0.0),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(names[k],
                              maxLines: 1,
                              softWrap: false,
                              style: _t(16.0,
                                  color: k == at ? _blue : _ink2,
                                  weight: k == at
                                      ? FontWeight.w700
                                      : FontWeight.w600)),
                          // ป้ายคำตอบเด้งขึ้น ชื่อขยับหลบให้ · เลือกทุกค่า = ไล่ทีละแท็บ
                          TweenAnimationBuilder<double>(
                            tween: Tween(end: cur[k] == null ? 0.0 : 1.0),
                            duration: Duration(
                                milliseconds:
                                    210 + (_triNeuroAll ? 45 * k : 0)),
                            curve: _triNeuroAll
                                ? Interval(45 * k / (210 + 45 * k), 1.0,
                                    curve: Curves.easeOutBack)
                                : Curves.easeOutBack,
                            builder: (_, v, c) => Align(
                              widthFactor: v.clamp(0.0, 1.0),
                              child: Transform.scale(
                                  scale: math.max(0.0, v), child: c),
                            ),
                            child: cur[k] == null
                                ? const SizedBox(width: 40.0, height: 24.0)
                                : Container(
                                    height: 24.0,
                                    alignment: Alignment.center,
                                    margin: const EdgeInsets.only(left: 8.0),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8.0),
                                    decoration: BoxDecoration(
                                        color: tint(k),
                                        borderRadius:
                                            BorderRadius.circular(6.0)),
                                    child: Text(
                                        k == 0
                                            ? cur[k]!
                                            : '${keys[k]}${score(cur[k]!)}',
                                        maxLines: 1,
                                        softWrap: false,
                                        style: _num(13.0,
                                                color: Colors.white,
                                                weight: FontWeight.w700)
                                            .copyWith(height: 1.2)),
                                  ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );

    // ตัวเลือกของข้อนี้ (ผู้ใช้ 2026-12-25 "กล่องใหญ่ ๆ แถวละ 2 card"): ป้ายคะแนนบนซ้าย ชื่อล่างซ้าย
    // ภาพใหญ่ชิดขวาล่าง (Figma 2141:4407) · เลือกแล้ว กล่องอื่นจางลง
    Widget box(int i, double h, double w, double cw) {
      final o = opts[at][i];
      final on = cur[at] == o;
      final (solid, soft) = toneOf(at, o);
      // ภาพทุกกล่องในข้อเดียวกันใช้อัตราขยายเดียวกัน คนไข้ตัวเท่ากัน · เว้นที่ให้ชื่อทางซ้าย
      final room = cw - 142.0;
      return _Press(
        scale: 0.985,
        radius: 16.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => pick(o),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: cur[at] == null || on ? 1.0 : 0.55,
            child: Container(
              width: w,
              height: h,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                  color: soft, borderRadius: BorderRadius.circular(16.0)),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.0),
                border: on ? Border.all(color: _blue, width: 2.0) : null,
              ),
              child: Stack(children: [
                if (at == 1)
                  Positioned(
                    // ภาพที่มีพยาบาล ยื่นมาจากขอบกล่อง
                    right: i == 1 || i == 2 ? 0.0 : 12.0,
                    bottom: 0.0,
                    child:
                        _gcsFlat(i, math.min(h * 0.68 / 105.0, room / 253.0)),
                  )
                else
                  Positioned(
                    // การพูดเว้นขอบขวา · การเคลื่อนไหวมือผู้ตรวจยื่นมาจากขอบ
                    right: at == 3 ? 0.0 : 12.0,
                    bottom: 0.0,
                    child: _gcsFlatVM(
                        at == 0 ? 'L' : keys[at],
                        i,
                        math.min(h * 0.7 / const [80.4, 0.0, 83.8, 90.5][at],
                            room / (at == 0 ? 169.0 : 152.4))),
                  ),
                if (at > 0)
                  Positioned(
                    left: 14.0,
                    top: 14.0,
                    child: Container(
                      width: 56.0,
                      height: 38.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: solid,
                          borderRadius: BorderRadius.circular(10.0)),
                      child: Text('${keys[at]}${score(o)}',
                          style: _num(20.0,
                              color: Colors.white, weight: FontWeight.w700)),
                    ),
                  )
                else
                  Positioned(left: 14.0, top: 14.0, child: _radioRing(on)),
                Positioned(
                  left: 14.0,
                  right: 14.0,
                  bottom: 12.0,
                  child: Text(at == 0 ? o : _gcsShort[keys[at]]![i],
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: _t(cw < 300.0 ? 16.0 : 18.0,
                          color: _inkTitle, weight: FontWeight.w700)),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    final list = ClipRect(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (c, a) {
          final isNew = c.key == ValueKey('gcs-step-$at');
          // 1.04 = เว้นช่องระหว่างรายการเก่ากับใหม่ตอนเลื่อน
          final dx = (isNew ? 1.04 : -1.04) * (_triNeuroFwd ? 1.0 : -1.0);
          return SlideTransition(
              position:
                  Tween(begin: Offset(dx, 0.0), end: Offset.zero).animate(a),
              child: c);
        },
        child: LayoutBuilder(
          key: ValueKey('gcs-step-$at'),
          builder: (_, c) {
            // แถวละสอง · จำนวนคี่ = ตัวสุดท้ายเต็มแถว ไม่เหลือช่องว่าง
            const gap = 10.0;
            final n = opts[at].length, lines = (n + 1) ~/ 2;
            final h = (c.maxHeight - gap * (lines - 1)) / lines;
            final cw = (c.maxWidth - gap) / 2;
            return Column(children: [
              for (var i = 0; i < n; i += 2) ...[
                if (i > 0) const SizedBox(height: gap),
                if (i + 1 < n)
                  Row(children: [
                    box(i, h, cw, cw),
                    const SizedBox(width: gap),
                    box(i + 1, h, cw, cw),
                  ])
                else
                  box(i, h, c.maxWidth, cw),
              ],
            ]);
          },
        ),
      ),
    );

    // หัวการ์ด: ซ้าย ชื่อกับปุ่มลัด · มุมขวาบน คะแนนรวม · ใบประเมินเยื้องซ้ายล่างของคะแนน ล้นขอบล่างของหัว
    // (ผู้ใช้ 2026-12-25 "ลด motion ลดขนาด" "คะแนนเอาอยู่มุมขวาบน header")
    final title = Text('Glasgow Coma Score',
        style: _t(21.0, color: _inkTitle, weight: FontWeight.w600));
    return LayoutBuilder(builder: (context, bc) {
      // ที่ของคะแนนกว้างคงที่ ใบประเมินไม่ขยับตามตัวเลข · จอแคบ = ไม่มีใบประเมิน
      const d = 170.0, scoreW = 124.0;
      final art = bc.maxWidth >= 620.0;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: _TriagePagePart._neuroHeadH,
          child: Stack(clipBehavior: Clip.none, children: [
            // ล่างค่อย ๆ จางหายก่อนถึงแท็บ (เผื่อด้านบนและซ้ายไว้ให้แผ่นที่กำลังพลิก)
            if (art)
              Positioned(
                right: 0.0,
                width: 320.0,
                top: -200.0,
                bottom: 0.0,
                child: IgnorePointer(
                  child: ClipRect(
                    child: Stack(children: [
                      Positioned(
                          right: 66.0,
                          bottom: -62.0,
                          child: RepaintBoundary(child: paper(d))),
                      // สีเดียวกับพื้นหัวการ์ดตรงนั้น ทับจากใสไปทึบ (เบากว่าการทำ mask ทุกเฟรม)
                      Positioned(
                        left: 0.0,
                        right: 0.0,
                        bottom: 0.0,
                        height: 46.0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color.lerp(
                                          const Color(0xFFEEF1F5),
                                          _panel,
                                          1.0 -
                                              46.0 /
                                                  _TriagePagePart._neuroHeadH)!
                                      .withValues(alpha: 0.0),
                                  _panel
                                ]),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            Positioned(right: 24.0, top: 34.0, child: result),
            Positioned(
              left: 24.0,
              right: 24.0 + scoreW,
              top: 48.0,
              child: title,
            ),
            Positioned(
              left: 24.0,
              right: art ? 66.0 + d : 24.0 + scoreW,
              bottom: 16.0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(fit: BoxFit.scaleDown, child: quick),
              ),
            ),
          ]),
        ),
        tabs,
        Padding(
          padding: const EdgeInsets.fromLTRB(24.0, 16.0, 24.0, 0.0),
          child: SizedBox(height: 368.0, child: list),
        ),
      ]);
    });
  }

  /// สีของคะแนน GCS (แบบจาก Figma): ดีสุดเขียว ฟ้า เหลือง ส้ม แย่สุดแดง · C = เทา (ให้คะแนนไม่ได้)
  /// คืน (สีป้าย, พื้นปุ่ม)
  static (Color, Color) _gcsTone(String key, String score) {
    const green = (Color(0xFF019841), Color(0xFFE4F3EA)),
        blue = (Color(0xFF0267E4), Color(0xFFE2EDFC)),
        yellow = (Color(0xFFF5A800), Color(0xFFFEF3DA)),
        orange = (Color(0xFFEE7422), Color(0xFFFDEBDD)),
        red = (Color(0xFFE93729), Color(0xFFFDE6E4)),
        grey = (Color(0xFF6B7684), Color(0xFFEEF0F3));
    return switch ((key, score)) {
      (_, 'C') => grey,
      (_, '1') => red,
      ('E', '4') || ('V', '5') || ('M', '6') => green,
      ('E', '3') || ('V', '4') || ('M', '5') => blue,
      ('E', '2') || ('V', '3') || ('M', '4') => yellow,
      _ => orange,
    };
  }

  /// ภาพข้อลืมตา (Figma 2142:170 · 189 · 225 · 256) ขนาดในแบบ · ภาพสุดท้าย (ตาบวมปิด) ต่อจากภาพไม่ลืมตา
  static const List<Size> _gcsFlatSize = [
    Size(171.0, 100.0),
    Size(253.0, 102.0),
    Size(242.0, 105.0),
    Size(162.0, 91.0),
    Size(162.0, 91.0),
  ];

  /// ภาพข้อความรู้สึกตัว (L · Figma 2151:9563) พูด และเคลื่อนไหว (2149:6656 · 2150:8532
  /// กลับด้านให้คนไข้หันทางเดียวกันทุกข้อ)
  static const Map<String, List<Size>> _gcsVMSize = {
    'L': [
      Size(164.9, 80.4),
      Size(164.2, 75.1),
      Size(152.6, 73.8),
      Size(147.0, 71.9),
      Size(169.0, 74.3),
    ],
    'V': [
      Size(152.4, 83.8),
      Size(140.4, 82.0),
      Size(123.7, 81.0),
      Size(108.7, 79.4),
      Size(121.5, 77.6),
    ],
    'M': [
      Size(110.0, 83.4),
      Size(149.2, 81.6),
      Size(149.2, 85.0),
      Size(115.8, 85.7),
      Size(127.3, 90.5),
      Size(136.4, 88.2),
    ],
  };

  /// กว้างเท่ากันทุกภาพในข้อ ชิดซ้าย · [i] = ลำดับจากดีสุด · [k] = อัตราขยายจากขนาดในแบบ
  Widget _gcsFlatVM(String key, int i, double k) {
    final all = _TriagePagePart._gcsVMSize[key]!, z = all[i] * k;
    return SizedBox(
      width: all.map((s) => s.width).reduce(math.max) * k,
      child: Align(
        alignment: Alignment.bottomLeft,
        heightFactor: 1.0,
        child: Image.asset(
            'assets/images/er_gcs_flat_${key.toLowerCase()}${all.length - i}.webp',
            width: z.width,
            height: z.height,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium),
      ),
    );
  }

  /// [k] = อัตราขยายจากขนาดในแบบ
  Widget _gcsFlat(int i, double k) {
    final z = _gcsFlatSize[i] * k;
    return SizedBox(
      width: z.width,
      height: z.height,
      child: Stack(children: [
        Positioned.fill(
          child: Image.asset(
              'assets/images/er_gcs_flat_${const [
                'e4',
                'e3',
                'e2',
                'e1',
                'ec'
              ][i]}.webp',
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium),
        ),
        // คำพูดของพยาบาลในกล่อง
        if (i == 1)
          Positioned(
            left: 91.0 * k,
            top: 0.0,
            width: 76.0 * k,
            height: 44.0 * k,
            child: Center(
              child: Text('ลืมตาค่ะ',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: _t(math.max(14.0 * k, 9.0),
                      color: _blue, weight: FontWeight.w700, height: 1.2)),
            ),
          ),
      ]),
    );
  }

  /// หนึ่งข้อของ GCS: ป้ายซ้าย + การ์ดภาพเรียงจากดีสุดไปแย่สุด
  /// [tileH] = เฉพาะการ์ดภาพสูงเท่านี้ ไม่มีหัวแถว (แผ่นต่อเนื่องบนมือถือมีหัวของตัวเอง)
  Widget _gcsRow(String name, String key, List<String> opts, String? cur,
      ValueChanged<String> on,
      {double? tileH}) {
    final short = _TriagePagePart._gcsShort[key]!;
    // หัวแถว: ชื่อไทยสั้นเป็นหลัก (ตามแผ่นประเมิน GCS) · ตัวอักษร E V M + ชื่ออังกฤษตัวเล็กเป็นรอง
    final title = Text(
        const {'E': 'การลืมตา', 'V': 'การพูด', 'M': 'การเคลื่อนไหว'}[key]!,
        style: _t(14.0, color: _inkTitle, weight: FontWeight.w600));
    final sub = Text(
        '$key  ${const {
          'E': 'Eye opening',
          'V': 'Verbal',
          'M': 'Motor'
        }[key]!}',
        style: _t(11.5, color: _ink3, weight: FontWeight.w500));
    Widget tiles(bool compact) => Row(children: [
          for (var i = 0; i < opts.length; i++) ...[
            if (i > 0) const SizedBox(width: 6.0),
            Expanded(
              child: _gcsTile(key, i, opts[i], short[i], cur == opts[i], () {
                HapticFeedback.selectionClick();
                on(opts[i]);
              }, compact: compact),
            ),
          ],
        ]);
    // แผงแคบ (workflow): ชื่อแถวขึ้นบน ช่องเต็มความกว้าง · ช่องแคบ = เลขคะแนนอย่างเดียว
    // คำอธิบายของตัวเลือกที่เลือกแสดงใต้แถวแทน (2026-10-20 ช่องล้นในแผงแคบ)
    return LayoutBuilder(builder: (context, bc) {
      if (bc.maxWidth >= 520.0) {
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 104.0,
            child: Padding(
              padding: const EdgeInsets.only(top: 10.0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, sub]),
            ),
          ),
          Expanded(child: tiles(false)),
        ]);
      }
      // แผงแคบมาก (คัดกรองในแผงพยาบาล): แถวเดียวแล้วช่องแคบกว่า 96 = แตกเป็นกริด
      // 3 คอลัมน์ (E/V 3+2 · M 3+3) ภาพกับคำอธิบายครบ · ความสูงตามความกว้างช่อง 2026-10-29
      const gap = 6.0;
      final n = opts.length;
      final cols = (bc.maxWidth - gap * (n - 1)) / n >= 96.0 ? n : (n + 1) ~/ 2;
      final w = (bc.maxWidth - gap * (cols - 1)) / cols;
      final compact = w < 72.0;
      final h = tileH ?? (w * 1.2).clamp(104.0, 132.0);
      final sel = cur == null ? -1 : opts.indexOf(cur);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (tileH == null) ...[
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            title,
            const SizedBox(width: 8.0),
            Expanded(
              child: Padding(
                  padding: const EdgeInsets.only(bottom: 3.0), child: sub),
            ),
          ]),
          const SizedBox(height: 8.0),
        ],
        Wrap(spacing: gap, runSpacing: gap, children: [
          for (var i = 0; i < n; i++)
            SizedBox(
              width: w,
              child: _gcsTile(key, i, opts[i], short[i], cur == opts[i], () {
                HapticFeedback.selectionClick();
                on(opts[i]);
              }, compact: compact, height: h),
            ),
        ]),
        if (tileH == null && compact && sel >= 0) ...[
          const SizedBox(height: 6.0),
          Text(
              '$key${opts[sel].startsWith('C') ? 'C' : opts[sel].substring(1, 2)} ${short[sel]}',
              style: _t(12.0, color: _blue, weight: FontWeight.w600)),
        ],
      ]);
    });
  }

  /// ภาพของตัวเลือก E V M ([i] = ลำดับในรายการ ดีสุดก่อน) · [s] = ขนาดของป้ายที่ทับภาพ เทียบกับไทล์เดิม
  /// [bare] = ภาพใหญ่: ไม่ทาพื้นหลัง และกล่องคำพูดเล็กลงชิดขวา ไม่บังหน้า
  Widget _gcsPic(String key, int i,
          {bool on = false, double s = 1.0, bool bare = false, Color? melt}) =>
      Stack(children: [
        // พื้นหลังภาพ
        if (!bare)
          Positioned.fill(
              child: ColoredBox(
                  color:
                      on ? const Color(0xFFD2E3FC) : const Color(0xFFE9EDF1))),
        // M: ภาพท่าจากหุ่น 3D ตัวเดียวกับหน้าผู้ป่วย (จัดท่าแขนแล้วเรนเดอร์ flat)
        // V: หน้าด้านข้างจากหุ่น 3D (อ้าปาก / ปิดปากหลับตา) + กล่องคำพูดทับด้านขวา
        if (key == 'V') ...[
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 0.0,
            top: 0.0,
            child: Image.asset(
                'assets/images/er_gcs_v_${i == 4 ? 'silent' : 'talk'}.png',
                fit: BoxFit.cover,
                alignment: const Alignment(-1.0, -0.3)),
          ),
          Positioned.fill(
              child: Transform.scale(
                  scale: bare ? 0.76 : 1.0,
                  alignment: const Alignment(1.0, 0.35),
                  child: CustomPaint(painter: _GcsPicPainter('Vb', i, on)))),
        ],
        // E: ภาพใกล้ตาจากหุ่น 3D (ลืม / หลับ / บวมปิด) เต็มแถบล่าง
        if (key == 'E')
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 0.0,
            top: 0.0,
            child: Image.asset(
                'assets/images/er_gcs_${const [
                  'e4',
                  'e3',
                  'e2',
                  'e_closed',
                  'e_swollen'
                ][i]}.png',
                fit: BoxFit.cover,
                // ตาชิดซ้ายบน จมูกขวาล่าง (เห็นว่าเป็นหน้าคน)
                alignment: const Alignment(-0.45, -0.1)),
          ),
        // M: หุ่น 3D มีโครงกระดูก (er_patient_figure) นอนบนเตียง จัดท่าแขนแล้วเรนเดอร์ flat + เส้นขอบ
        // (เรนเดอร์ใหม่ 2026-11-26 ภาพเดิมมีเบลอฝังในไฟล์) · ไฟล์ครอปจัตุรัสรอบท่าแล้ว = กึ่งกลาง
        if (key == 'M')
          Positioned.fill(
            child: Image.asset('assets/images/er_gcs_m${6 - i}.png',
                fit: BoxFit.cover,
                // เตียงสีขาวในภาพกลืนเป็นสีพื้นปุ่ม ไม่เป็นกล่องขาว
                color: melt,
                colorBlendMode: melt == null ? null : BlendMode.modulate,
                // M6 ยืนตรง: แถวเตี้ยต้องเห็นหัว ท่าอื่นนอน = กึ่งกลาง
                alignment: Alignment(0.0, i == 0 ? -1.0 : 0.0)),
          ),
        // M3 M2: สายฟ้า 3D = เกร็ง (แบบภาพ GCS มาตรฐาน)
        if (key == 'M' && (i == 3 || i == 4))
          Positioned(
            left: 8.0 * s,
            top: 8.0 * s,
            width: 30.0 * s,
            height: 30.0 * s,
            child: Image.asset('assets/images/er_gcs_bolt.png'),
          ),
        // E3: ขีดเสียงเรียก 3D กระจายจากขวาเข้าหาหน้า
        if (key == 'E' && i == 1)
          Positioned(
            right: 6.0 * s,
            top: 14.0 * s,
            width: 26.0 * s,
            height: 44.0 * s,
            child: Image.asset('assets/images/er_gcs_call.png'),
          ),
      ]);

  Widget _gcsTile(
      String key, int i, String opt, String label, bool on, VoidCallback tap,
      {bool compact = false, double height = 132.0}) {
    // คะแนนจากตัวเลือก (E4, V5, M6) · C = ตาบวมปิด
    final score = opt.startsWith('C') ? 'C' : opt.substring(1, 2);
    return _Press(
      radius: 10.0,
      child: GestureDetector(
        onTap: tap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: on ? const Color(0xFFE2EAF8) : const Color(0xFFF7F8F9),
            borderRadius: BorderRadius.circular(12.0),
          ),
          // ขอบวาดทับด้านบนสุด (ภาพ/เบลอไม่กลบขอบ) · เลือกแล้ว = ขอบน้ำเงินหนา
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
                color: on ? _blue : Colors.black.withValues(alpha: 0.06),
                width: on ? 2.5 : 0.5),
          ),
          // ภาพด้านบน · แถบชื่อทึบด้านล่าง (ตัวอักษรไม่ทับภาพ ภาพไม่ถูกไล่สีขาวจนซีด)
          child: Column(children: [
            Expanded(
              child: _gcsPic(key, i, on: on),
            ),
            Container(
              height: compact ? 30.0 : 44.0,
              width: double.infinity,
              color: on ? const Color(0xFFE2EAF8) : _panel,
              padding: const EdgeInsets.fromLTRB(8.0, 0.0, 6.0, 0.0),
              child: Row(
                  // ช่องแคบ: เลขคะแนนกลางช่อง ไม่มีคำอธิบาย (แสดงใต้แถวแทน)
                  mainAxisAlignment: compact
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    Text(score,
                        style: _num(20.0,
                            color: on ? _blue : _inkTitle,
                            weight: FontWeight.w700)),
                    if (!compact) const SizedBox(width: 6.0),
                    if (!compact)
                      Expanded(
                        child: Text(label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _t(11.5,
                                color: on ? _blue : _ink2,
                                weight: FontWeight.w600,
                                height: 1.2)),
                      ),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  /// หน้าคัดกรอง: ไม่ใช่ทุกคนที่ต้องประเมินรูม่านตา จึงเริ่มเป็น banner (ผู้ใช้ 2026-12-25)
  /// กด = กางแผง ([_PupilPanel]) · ประเมินแล้วย่อ = banner บอกค่าที่บันทึก
  Widget _pupilPanel() => KeyedSubtree(
        key: _qNoKeys ? null : _qFieldKeys.putIfAbsent('pupil', GlobalKey.new),
        child: _PupilPanel(
          open: _triPupilOpen,
          onOpen: (v) => setState(() => _triPupilOpen = v),
          female: _regSex == 'หญิง',
          values: Map.of(_triPupil),
          focus: _triPupilFocus,
          sliderR: _pupilVSlider('R', 'ตาขวา'),
          sliderL: _pupilVSlider('L', 'ตาซ้าย'),
          link: _pupilLinkBtn(),
          reactR: _pupilReactBar('R', label: 'ขวา'),
          reactL: _pupilReactBar('L', label: 'ซ้าย'),
          text: _t,
          number: _num,
        ),
      );

  /// ใบหน้าเดียว สองตา: ตาขวาของผู้ป่วยอยู่ซ้ายจอ (มองหน้าผู้ป่วย)
  /// slider แนวตั้งขนาดรูม่านตาข้างใบหน้า · ปุ่มใต้ตา = ปรับพร้อมกัน / แยกข้าง
  /// ปฏิกิริยาต่อแสงขวา/ซ้ายใต้ภาพ · ใช้แบบเดียวกันทุกขนาดแผง (2026-10-29)
  Widget _pupilFace() {
    double? mmOf(String side) =>
        _triPupil[side] == null ? null : double.parse(_triPupil[side]!);
    // อ่านค่าตอน build (LayoutBuilder เรียกทีหลัง ตอนนั้นธงคืนค่าแล้ว)
    final plain = _qVsPlain;

    return LayoutBuilder(builder: (context, bc) {
      // แผงแคบ (workflow): ภาพเตี้ยลง กล้องซูมเข้าตาใกล้กว่า (ช่องภาพแคบ)
      final narrow = bc.maxWidth < 2 * 236.0 + 48.0;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          height: narrow ? 268.0 : 320.0,
          padding: const EdgeInsets.fromLTRB(8.0, 10.0, 8.0, 10.0),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8F9),
            borderRadius: BorderRadius.circular(12.0),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(children: [
            _pupilVSlider('R', 'ตาขวา'),
            Expanded(
              child: Stack(children: [
                // ใบหน้าจากหุ่น 3D ตัวเดียวกับหน้ารายละเอียดผู้ป่วย
                // span = ความกว้างที่เห็น (ม.) ตาสองข้างเต็มช่อง ไม่มีแผงลอยทับแล้ว
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10.0),
                    child: ErFace3D(
                        key: const ValueKey('face3d-v13'),
                        mmR: mmOf('R'),
                        mmL: mmOf('L'),
                        female: _regSex == 'หญิง',
                        span: narrow ? 0.08 : 0.12,
                        focus: _triPupilFocus),
                  ),
                ),
                Positioned(
                    left: 0.0,
                    right: 0.0,
                    bottom: 0.0,
                    child: Center(child: _pupilLinkBtn())),
              ]),
            ),
            _pupilVSlider('L', 'ตาซ้าย'),
          ]),
        ),
        // แผงแคบ (กิจกรรมสังเกตอาการ): ปฏิกิริยาต่อแสง = แถวเรียบสองแถว (ขวา · ซ้าย) แตะเลือกจากรายการ
        // ไม่บีบ segmented 3 ช่องสองชุดในแถวเดียว
        if (plain) ...[
          // แผงแคบ: ปฏิกิริยาต่อแสงตามปุ่ม ปรับพร้อมกัน/แยกข้าง บนหน้า (ชุดเดียวกับขนาด)
          // พร้อมกัน = แถบเดียวเต็มกว้าง ใช้ทั้งสองข้าง · แยกข้าง = ตาขวา / ตาซ้าย ซ้อนกัน
          Padding(
            padding: const EdgeInsets.fromLTRB(8.0, 14.0, 8.0, 0.0),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('ปฏิกิริยาต่อแสง',
                      style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
                  const SizedBox(height: 8.0),
                  if (_triPupilLink)
                    _pupilReactBar('R', both: true)
                  else ...[
                    _pupilReactBar('R', label: 'ตาขวา'),
                    const SizedBox(height: 8.0),
                    _pupilReactBar('L', label: 'ตาซ้าย'),
                  ],
                ]),
          ),
        ] else ...[
          const SizedBox(height: 10.0),
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0, left: 2.0),
            child: Text('ปฏิกิริยาต่อแสง',
                style: _t(11.5, color: _ink3, weight: FontWeight.w600)),
          ),
          Row(children: [
            Expanded(child: _pupilReactBar('R', label: 'ขวา')),
            const SizedBox(width: 8.0),
            Expanded(child: _pupilReactBar('L', label: 'ซ้าย')),
          ]),
        ],
      ]);
    });
  }

  /// ปรับสองข้างพร้อมกัน (ค่าเริ่ม · ส่วนใหญ่เท่ากัน) ↔ ปรับแยกข้าง (รูม่านตาไม่เท่ากัน)
  Widget _pupilLinkBtn() {
    final on = _triPupilLink;
    return _Press(
      radius: 18.0,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _triPupilLink = !on);
        },
        // พื้นที่แตะสูง 40 · ตัวปุ่ม 34
        child: SizedBox(
          height: 40.0,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              height: 34.0,
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              decoration: BoxDecoration(
                color: on ? const Color(0xFFE2EAF8) : _panel,
                borderRadius: BorderRadius.circular(17.0),
                border: Border.all(color: on ? _blue : _line),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(on ? Icons.link_rounded : Icons.link_off_rounded,
                    size: 16.0, color: on ? _blue : _ink2),
                const SizedBox(width: 4.0),
                Text(on ? 'ปรับพร้อมกัน' : 'ปรับแยกข้าง',
                    style: _t(11.5,
                        color: on ? _blue : _ink2, weight: FontWeight.w600)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  /// ปฏิกิริยาต่อแสงหนึ่งข้าง: segmented control แถวเดียว · label = ชื่อข้างเหนือแถบ
  /// both = ค่าเดียวใช้ทั้งสองข้าง (ปรับพร้อมกัน)
  Widget _pupilReactBar(String side, {String? label, bool both = false}) {
    final react = _triPupil['${side}r'];
    final bar = Container(
      height: 40.0,
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        color: _panelSoft,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Row(children: [
        for (final r in _triPupilReacts)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                ErFeedback.tap();
                setState(() {
                  for (final sd in both ? const ['R', 'L'] : [side]) {
                    react == r
                        ? _triPupil.remove('${sd}r')
                        : _triPupil['${sd}r'] = r;
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: react == r ? _panel : _panelSoft,
                  borderRadius: BorderRadius.circular(8.0),
                  boxShadow: react == r
                      ? [
                          BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 4.0,
                              offset: const Offset(0.0, 1.0)),
                        ]
                      : null,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(r,
                      style: _t(12.5,
                          color: react == r ? _blue : _ink2,
                          weight:
                              react == r ? FontWeight.w700 : FontWeight.w500)),
                ),
              ),
            ),
          ),
      ]),
    );
    if (label == null) return bar;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 4.0, left: 2.0),
        child:
            Text(label, style: _t(10.5, color: _ink3, weight: FontWeight.w600)),
      ),
      bar,
    ]);
  }

  /// slider แนวตั้งขนาดรูม่านตาหนึ่งข้าง วางข้างใบหน้า: 8 มม. บน → 1 มม. ล่าง
  /// แตะ/ลากเลือก · แตะค่าเดิม = ล้าง · หัวจับแสดงจุดรูม่านตาตามขนาด
  Widget _pupilVSlider(String side, String name) {
    final size = _triPupil[side];
    final idx = size == null ? -1 : _triPupilSizes.indexOf(size);
    const thumb = 30.0, trackX = 40.0, anim = Duration(milliseconds: 140);
    return SizedBox(
      width: 64.0,
      child: Column(children: [
        Text(name, style: _t(11.0, color: _ink3, weight: FontWeight.w600)),
        Text(size == null ? '–' : '$size mm',
            style: _num(14.0,
                color: size == null ? _ink3 : _blue, weight: FontWeight.w700)),
        const SizedBox(height: 6.0),
        Expanded(
          child: LayoutBuilder(builder: (context, box) {
            final n = _triPupilSizes.length;
            final step = (box.maxHeight - thumb) / (n - 1);
            // จุดกึ่งกลางของแต่ละค่า: ค่ามากอยู่บน
            double yOf(int i) => thumb / 2 + (n - 1 - i) * step;
            void pick(double dy, {bool toggle = false}) {
              final i =
                  ((n - 1) - ((dy - thumb / 2) / step).round()).clamp(0, n - 1);
              final v = _triPupilSizes[i];
              if (v == size && !toggle) return;
              // เสียงคลิก + สั่นแบบปุ่มกด ทุกครั้งที่ค่าเปลี่ยน (ลากผ่านแต่ละ มม. = หนึ่งคลิก)
              ErFeedback.tap();
              // ปรับพร้อมกัน = ตั้งค่าเดียวกันทั้งสองข้าง
              setState(() {
                for (final s in _triPupilLink ? const ['R', 'L'] : [side]) {
                  v == size ? _triPupil.remove(s) : _triPupil[s] = v;
                }
              });
            }

            // เน้นตาข้างนี้ระหว่างแตะ/ลาก · ปล่อยแล้ว 1.2 วิ กล้องถอยกลับมุมปกติ
            void focus() {
              _triPupilFocusT?.cancel();
              if (_triPupilFocus != side) {
                setState(() => _triPupilFocus = side);
              }
            }

            void release() {
              _triPupilFocusT?.cancel();
              _triPupilFocusT = Timer(const Duration(milliseconds: 1200), () {
                if (mounted) setState(() => _triPupilFocus = null);
              });
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => focus(),
              onTapUp: (d) {
                pick(d.localPosition.dy, toggle: true);
                release();
              },
              onTapCancel: release,
              onVerticalDragStart: (d) {
                focus();
                pick(d.localPosition.dy);
              },
              onVerticalDragUpdate: (d) => pick(d.localPosition.dy),
              onVerticalDragEnd: (_) => release(),
              onVerticalDragCancel: release,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  left: trackX - 3.0,
                  width: 6.0,
                  top: thumb / 2,
                  bottom: thumb / 2,
                  child: DecoratedBox(
                      decoration: BoxDecoration(
                          color: _line,
                          borderRadius: BorderRadius.circular(3.0))),
                ),
                if (idx >= 0)
                  AnimatedPositioned(
                    duration: anim,
                    curve: Curves.easeOutCubic,
                    left: trackX - 3.0,
                    width: 6.0,
                    top: yOf(idx),
                    bottom: thumb / 2,
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            color: _blue,
                            borderRadius: BorderRadius.circular(3.0))),
                  ),
                for (var i = 0; i < n; i++) ...[
                  Positioned(
                    left: 0.0,
                    width: 20.0,
                    top: yOf(i) - 8.0,
                    height: 16.0,
                    child: Center(
                      child: Text(_triPupilSizes[i],
                          style: _num(11.0,
                              color: i == idx ? _blue : _ink3,
                              weight: i == idx
                                  ? FontWeight.w700
                                  : FontWeight.w600)),
                    ),
                  ),
                  // จุดตามขนาดจริง (สเกลเดียวกับหัวจับ) ไม่เกินระยะห่างระหว่างค่า
                  Builder(builder: (context) {
                    final d = math.min(
                        2.0 + double.parse(_triPupilSizes[i]) * 2.0,
                        step - 3.0);
                    return Positioned(
                      left: trackX - d / 2,
                      top: yOf(i) - d / 2,
                      width: d,
                      height: d,
                      child: DecoratedBox(
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < idx
                                  ? _blue
                                  : const Color(0xFF1B1310)
                                      .withValues(alpha: 0.85))),
                    );
                  }),
                ],
                if (idx >= 0)
                  AnimatedPositioned(
                    duration: anim,
                    curve: Curves.easeOutCubic,
                    left: trackX - thumb / 2,
                    top: yOf(idx) - thumb / 2,
                    width: thumb,
                    height: thumb,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _panel,
                        shape: BoxShape.circle,
                        border: Border.all(color: _blue, width: 2.0),
                        boxShadow: [
                          BoxShadow(
                              color: const Color(0xFF0B1B3F)
                                  .withValues(alpha: 0.12),
                              blurRadius: 6.0,
                              offset: const Offset(0.0, 2.0)),
                        ],
                      ),
                      // จุดรูม่านตาตามมิลลิเมตร (ขนาดเดียวกับปุ่มในแผงกว้าง)
                      child: Center(
                        child: AnimatedContainer(
                          duration: anim,
                          width: 2.0 + double.parse(size!) * 2.0,
                          height: 2.0 + double.parse(size) * 2.0,
                          decoration: const BoxDecoration(
                              color: Color(0xFF1B1310), shape: BoxShape.circle),
                        ),
                      ),
                    ),
                  ),
              ]),
            );
          }),
        ),
      ]),
    );
  }

  /// การ์ดประเภทผู้ป่วย (อยู่บนสุดของส่วนคัดกรอง/หน้าลงทะเบียน)
  Widget _triTypeCard() {
    // คำอธิบายสั้นใต้ชื่อ (แบบการ์ดตัวเลือก onboarding)
    const desc = {
      'อุบัติเหตุ': 'บาดเจ็บ (Trauma)',
      'ฉุกเฉิน': 'เจ็บป่วยฉุกเฉิน',
      'ตรวจโรคทั่วไป': 'ไม่ฉุกเฉิน',
      'Stroke': 'อ่อนแรงครึ่งซีก พูดไม่ชัด',
      'STEMI': 'เจ็บหน้าอกจากหัวใจ',
      'Sepsis': 'สงสัยติดเชื้อในกระแสเลือด',
    };
    Widget tile(String t, IconData ic, int? lv) {
      final on = _triType.contains(t);
      // fast track = แดง · กลุ่มทั่วไป = กรมท่า
      final tone = lv == null ? _blue : _red;
      return _Press(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              if (on) {
                _triType.remove(t);
                _qCcForget('type:$t');
              } else {
                _triType.add(t);
              }
            });
          },
          // AI เพิ่งเติมประเภทนี้จากคำเล่า = ขอบไล่สี AI วาบหนึ่งรอบ
          child: _QAiGlow(
            at: _qCcGlowAt['type:$t'],
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 104.0,
              padding: const EdgeInsets.fromLTRB(14.0, 12.0, 12.0, 12.0),
              // แบบ Google: เลือกแล้ว = พื้นอ่อน ขอบสี ไม่ทึบ
              decoration: BoxDecoration(
                color: on ? tone.withValues(alpha: 0.08) : _panel,
                borderRadius: BorderRadius.circular(8.0),
                border: Border.all(
                    color: on ? tone : const Color(0xFFDADCE0),
                    width: on ? 1.5 : 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(ic, size: 24.0, color: tone),
                    const Spacer(),
                    if (on)
                      Container(
                        width: 22.0,
                        height: 22.0,
                        decoration: BoxDecoration(
                          color: tone,
                          borderRadius: BorderRadius.circular(100.0),
                        ),
                        // เลือกแล้ว = ✓ เสมอ ใครเลือกก็ตาม (ผู้ใช้ 2026-11-27 ✦ ที่ AI เลือก "ไม่ชอบ")
                        // AI เติมให้ = ขอบไล่สีวาบหนึ่งรอบ (_QAiGlow) + ป้าย "AI กรอกให้ n ช่อง" ในการ์ดอาการสำคัญ
                        child: const Icon(Icons.check_rounded,
                            size: 14.0, color: Colors.white),
                      ),
                  ]),
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(t,
                        maxLines: 1,
                        style: _t(16.0,
                            color: on ? tone : _inkTitle,
                            weight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 2.0),
                  Text(desc[t] ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _t(11.0, color: _ink3, weight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return _qCard(
      'ประเภทผู้ป่วย',
      sum: _triType.join(', '),
      done: _triType.isNotEmpty,
      count: 'เลือกได้หลายอย่าง',
      _qGrid(3, [for (final (t, ic, lv) in _triTypeOpts) tile(t, ic, lv)],
          gap: 10.0),
    );
  }

  /// การ์ดประเมินคัดกรอง (ใช้ทั้งหน้าคัดกรองและหน้าลงทะเบียน)
  List<Widget> _triAssessCards() {
    // GCS ไม่ต้องกรอก: คำนวณจาก E V M ทุกครั้ง (เลือกไม่ครบ / ตาบวมปิด = ว่าง)
    int? sc(String? x) =>
        x == null || x.startsWith('C') ? null : int.tryParse(x.substring(1, 2));
    final ge = sc(_triE), gv = sc(_triV), gm = sc(_triM);
    _triCtl('gcs').text =
        ge != null && gv != null && gm != null ? '${ge + gv + gm}' : '';
    final band = _triBands.where((b) => b.$1 == _triBand).firstOrNull;
    // ค่าผิดปกติ (แดง): เกณฑ์จากบัตร ED Triage
    // ค่าวัดซ้ำ (hr2, rr2, spo22) ใช้เกณฑ์เดียวกับค่าแรก
    bool bad(String key, double v) => switch (const {
              'hr2': 'hr',
              'rr2': 'rr',
              'spo22': 'spo2',
            }[key] ??
            key) {
          // ต่ำ = shock ตามบัตร (ตัวล่าง < 60) · สูง ≥ 180/110 · ตัวล่าง/ตัวบนสูง = แสดงแดงเท่านั้น (ไม่ใช่เกณฑ์ ESI)
          'sbp' => v < 90 || v >= 180,
          'dbp' => v < 60 || v >= 110,
          // ทุกค่ามีทั้งต่ำและสูง (แสดงแดงเท่านั้น) · ยังไม่เลือกกลุ่มอายุ = ใช้เกณฑ์ผู้ใหญ่ (> 8 ปี)
          'hr' => v < 50 || v > (band ?? _triBands.last).$2,
          'rr' => v < 10 || v > (band ?? _triBands.last).$3,
          'spo2' => v < 92,
          'bt' => v < 35 || v > 38,
          'gcs' => v <= 12,
          'dtx' => v < 70 || v >= 250,
          _ => false,
        };
    // เหตุผลที่แดง (ตรงกับ bad): ต่ำ/สูงกว่าเกณฑ์ + ตัวเลขเกณฑ์ · ปกติ = null
    String? why(String key, double v) {
      final hi = band ?? _triBands.last;
      String lo(String n) => 'ต่ำกว่า $n';
      String up(String n) => 'สูงกว่า $n';
      String upEq(String n) => 'สูงตั้งแต่ $n';
      return switch (
          const {'hr2': 'hr', 'rr2': 'rr', 'spo22': 'spo2'}[key] ?? key) {
        'sbp' => v < 90 ? lo('90') : (v >= 180 ? upEq('180') : null),
        'dbp' => v < 60 ? lo('60') : (v >= 110 ? upEq('110') : null),
        'hr' =>
          v < 50 ? lo('50') : (v > hi.$2 ? up(hi.$2.round().toString()) : null),
        'rr' =>
          v < 10 ? lo('10') : (v > hi.$3 ? up(hi.$3.round().toString()) : null),
        'spo2' => v < 92 ? lo('92') : null,
        'bt' => v < 35 ? lo('35') : (v > 38 ? up('38') : null),
        'gcs' => v <= 12 ? 'ต่ำ ≤ 12' : null,
        'dtx' => v < 70 ? lo('70') : (v >= 250 ? upEq('250') : null),
        _ => null,
      };
    }

    // ช่องกรอกตัวเลข (outlined) ใช้ทั้งแถวและกล่องวัดซ้ำ
    // เปิด wheel เลือกค่า (กำหนดหลังตาราง range ด้านล่าง)
    late final void Function(String) openWheel;

    // ช่วงค่าที่เป็นไปได้ทางสรีระ: นอกช่วง = น่าจะพิมพ์ผิด (ไม่ใช่ค่าผิดปกติ)
    const range = {
      'sbp': (40.0, 300.0),
      'dbp': (20.0, 200.0),
      'hr': (20.0, 250.0),
      'rr': (4.0, 80.0),
      'bt': (30.0, 43.0),
      'spo2': (50.0, 100.0),
      'gcs': (3.0, 15.0),
      'dtx': (10.0, 800.0),
      'wt': (0.5, 300.0),
      'ht': (30.0, 250.0),
      'waist': (30.0, 200.0),
      'head': (25.0, 70.0),
    };
    String fmt(double x) =>
        x == x.roundToDouble() ? x.toInt().toString() : x.toString();
    // หน้านี้มีรอบเอว/เส้นรอบศีรษะไหม (จำค่าตอนสร้างหน้า _triVsExtra ถูกคืนเป็น false หลังสร้างการ์ด)
    final extraNow = _triVsExtra;
    openWheel = (String k) {
      if (!_wheelAlignLoaded) {
        _wheelAlignLoaded = true;
        SharedPreferences.getInstance().then((p) {
          final v = p.getString('er_wheel_align');
          _waistInch = p.getBool('er_waist_inch') ?? false;
          if (mounted) {
            setState(() {
              if (v != null) _wheelAlign = v;
            });
          }
        });
      }
      // ค่าที่วัดคู่กัน เลือกใน sheet เดียว: BP ตัวบน/ตัวล่าง · น้ำหนัก/ส่วนสูง
      final keys = switch (k) {
        'sbp' || 'dbp' => const ['sbp', 'dbp'],
        'wt' || 'ht' => const ['wt', 'ht'],
        _ => [k],
      };
      // ลำดับกรอก: น้ำหนัก/ส่วนสูง → (รอบเอว → เส้นรอบศีรษะ ถ้าหน้านี้มี) → BP → HR → RR → BT → SpO₂
      // (ผู้ใช้ 2026-12-17 "you forget something": ถัดไปจากรอบเอว/ศีรษะเคยจบที่ "เสร็จ")
      final order = [
        'wt',
        if (extraNow) ...['waist', 'head'],
        'sbp',
        'hr',
        'rr',
        'bt',
        'spo2'
      ];
      final at = order.indexOf(keys.first);
// ถัดไป = ค่าแรกหลังจากนี้ที่ยังว่าง (กรอกแล้ว/ดึงจาก visit ก่อน = ข้าม) · ไม่เหลือ = เสร็จ
      bool empty(String o) => switch (o) {
            'sbp' => _triVal('sbp') == null || _triVal('dbp') == null,
            'wt' => _triVal('wt') == null || _triVal('ht') == null,
            _ => _triVal(o) == null,
          };
      final String? next =
          at < 0 ? null : order.skip(at + 1).where(empty).firstOrNull;
      String baseOf(String x) =>
          x.endsWith('2') && x != 'spo2' ? x.substring(0, x.length - 1) : x;
      // จุดเริ่ม wheel: ค่าที่กรอกแล้ว > ค่าจาก visit ล่าสุด > ค่ากลางของช่วงปกติ
      final last = _qLastWt;
      double start(String x) =>
          _triVal(x) ??
          switch (baseOf(x)) {
            'wt' => last?.$1 ?? 60.0,
            'ht' => last?.$2 ?? 165.0,
            'sbp' => 120.0,
            'dbp' => 80.0,
            'hr' => 80.0,
            'rr' => 18.0,
            'bt' => 36.8,
            'spo2' => 98.0,
            'dtx' => 100.0,
            'waist' => 80.0,
            'head' => 55.0,
            _ => 0.0,
          };
      const colName = {
        'sbp': 'ตัวบน',
        'dbp': 'ตัวล่าง',
        'wt': 'น้ำหนัก',
        'ht': 'ส่วนสูง',
      };
      const units = {
        'sbp': 'mmHg',
        'dbp': 'mmHg',
        'hr': 'bpm',
        'rr': '/min',
        'bt': '°C',
        'spo2': '%',
        'dtx': 'mg/dL',
        'waist': 'cm',
        'head': 'cm',
        'wt': 'kg',
        'ht': 'cm',
      };
      // ค่าเปลี่ยน = sheet วาดใหม่ (พื้นแดง + เหรียญเตือนตามค่าล่าสุด)
      final vsTick = ValueNotifier<int>(0);
      // เพิ่งกลายเป็นผิดปกติ = สั่นเตือนครั้งเดียว (ไม่สั่นซ้ำระหว่างหมุนในโซนผิดปกติ)
      var lastAbn = false;
      void put(String x, double v) {
        // หมุน wheel = วาดใหม่เฉพาะ sheet (ไม่วาดทั้งหน้าที่มีฉาก 3D = ลื่น) · ปิด sheet แล้วค่อยวาดหน้า
        _triCtl(x).text = fmt(double.parse(v.toStringAsFixed(1)));
        vsTick.value++;
      }

      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.25),
        // สูงตามเนื้อหา (ค่าเริ่มต้นจำกัด 9/16 จอ ทำให้ปุ่มล้นบน iPad mini)
        isScrollControlled: true,
        builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
          // ระดับแดงของ sheet (0–1) ตั้งใน builder ด้านล่าง · ตัวอักษรบนพื้นแดงใช้แดงเข้มแทนเทา
          var tint = 0.0;
          // ตัวอักษรบนพื้นแดง = แดงเข้มแทนเทา (อ่านง่าย)
          Color onTint(Color c) =>
              Color.lerp(c, const Color(0xFF8C1D18), tint)!;
          Widget wheel(int count, int initial, String Function(int) label,
                  bool Function(int) hot, ValueChanged<int> on,
                  {double? width, Key? key}) =>
              SizedBox(
                key: key,
                width: width,
                height: 220.0,
                child: ListWheelScrollView.useDelegate(
                  controller: FixedExtentScrollController(initialItem: initial),
                  itemExtent: 44.0,
                  diameterRatio: 1.8,
                  perspective: 0.004,
                  useMagnifier: true,
                  magnification: 1.18,
                  // ค่าบน/ล่างของแถวกลาง: จางพออ่านออก (บนพื้นแดงด้วย)
                  overAndUnderCenterOpacity: 0.55,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) {
                    HapticFeedback.selectionClick();
                    on(i);
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: count,
                    builder: (_, i) => Center(
                      child: Text(label(i),
                          style: _num(24.0,
                              color: hot(i) ? _red : _inkTitle,
                              weight: FontWeight.w700)),
                    ),
                  ),
                ),
              );

          Widget column(String x) {
            final base = baseOf(x);
            // รอบเอวหน่วยนิ้ว: wheel เป็นนิ้วเต็ม 12–79 · เก็บเป็น cm
            if (base == 'waist' && _waistInch) {
              final v = _triVal(x) ?? start(x);
              const mn = 12, mx = 79;
              final inch = (v / 2.54).round().clamp(mn, mx);
              return Column(mainAxisSize: MainAxisSize.min, children: [
                // แสดงค่า cm ในบรรทัดหัวคอลัมน์ (ไม่เพิ่มบรรทัด = sheet สูงเท่าโหมด cm)
                Text(
                    'รอบเอว  นิ้ว  (${fmt(double.parse((_triVal(x) ?? v).toStringAsFixed(1)))} cm)',
                    style: _t(12.5,
                        color: onTint(_ink2), weight: FontWeight.w600)),
                const SizedBox(height: 6.0),
                Row(children: [
                  Expanded(
                      child: wheel(mx - mn + 1, inch - mn, (i) => '${mn + i}',
                          (i) => false, (i) => put(x, (mn + i) * 2.54),
                          key: const ValueKey('waist-in'))),
                ]),
              ]);
            }
            final (lo, hi) = range[base]!;
            final v = _triVal(x) ?? start(x);
            final mn = lo.ceil(), mx = hi.floor();
            final whole = v.floor().clamp(mn, mx);
            final cols = <Widget>[
              Expanded(
                  flex: 2,
                  child: wheel(
                      mx - mn + 1,
                      whole - mn,
                      (i) => '${mn + i}',
                      key: ValueKey('$x-cm'),
                      (i) => bad(base, (mn + i).toDouble()), (i) {
                    final d = base == 'bt'
                        ? (_triVal(x) ?? v) - (_triVal(x) ?? v).floor()
                        : 0.0;
                    put(x, mn + i + d);
                  })),
              // BT มีทศนิยม 1 ตำแหน่ง: wheel ที่สอง
              if (base == 'bt') ...[
                Text('.',
                    style:
                        _num(24.0, color: _inkTitle, weight: FontWeight.w700)),
                Expanded(
                    child: wheel(
                  10,
                  ((v - v.floor()) * 10).round().clamp(0, 9),
                  (i) => '$i',
                  (i) => bad(base, (_triVal(x) ?? v).floor() + i / 10),
                  (i) => put(x, (_triVal(x) ?? v).floor() + i / 10),
                )),
              ],
            ];
            return Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                  '${colName[base] ?? (_triVsEn[base] ?? base)}  ${units[base] ?? ''}',
                  style:
                      _t(12.5, color: onTint(_ink2), weight: FontWeight.w600)),
              const SizedBox(height: 6.0),
              Row(children: cols),
            ]);
          }

          // ตำแหน่ง sheet ซ้าย/กลาง/ขวา (ถนัดมือ) จำค่าในเครื่อง
          Alignment at(String v) => switch (v) {
                'left' => Alignment.bottomLeft,
                'right' => Alignment.bottomRight,
                _ => Alignment.bottomCenter,
              };
          // ตำแหน่งอื่นแสดงเป็นกรอบ ghost ในพื้นที่ว่างข้าง sheet (ไม่ทับ sheet)
          // แตะ ghost = ย้าย sheet ไปตำแหน่งนั้น (จำในเครื่อง)
          final sw = MediaQuery.sizeOf(ctx).width;
          final w = math.min(520.0, sw - 24.0);
          const order = ['left', 'center', 'right'];
          final x0 = switch (_wheelAlign) {
            'left' => 12.0,
            'right' => sw - 12.0 - w,
            _ => (sw - w) / 2,
          };
          final cur = order.indexOf(_wheelAlign);
          final leftSide = order.sublist(0, cur),
              rightSide = order.sublist(cur + 1);
          // แบ่งพื้นที่ว่างแต่ละฝั่งให้ ghost เท่า ๆ กัน
          List<(String, double, double)> slots(
              List<String> vs, double from, double to) {
            if (vs.isEmpty || to - from < 120.0) return const [];
            final gw = (to - from - 12.0 * (vs.length - 1)) / vs.length;
            return [
              for (final (n, v) in vs.indexed) (v, from + n * (gw + 12.0), gw)
            ];
          }

          final ghosts = [
            ...slots(leftSide, 12.0, x0 - 12.0),
            ...slots(rightSide, x0 + w + 12.0, sw - 12.0),
          ];
          const names = {'left': 'ซ้าย', 'center': 'กลาง', 'right': 'ขวา'};
          const icons = {
            'left': Icons.align_horizontal_left_rounded,
            'center': Icons.align_horizontal_center_rounded,
            'right': Icons.align_horizontal_right_rounded,
          };
          return Stack(children: [
            for (final (v, gx, gw) in ghosts)
              AnimatedPositioned(
                key: ValueKey('ghost-$v'),
                duration: _sheetMove,
                curve: Curves.easeOutCubic,
                left: gx,
                width: gw,
                top: 0.0,
                bottom: 12.0,
                child: _ghostIn(_Press(
                  radius: 20.0,
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _wheelAlign = v);
                      setS(() {});
                      SharedPreferences.getInstance()
                          .then((p) => p.setString('er_wheel_align', v));
                    },
                    // เบา ๆ: กรอบเส้นจาง + ชิปเล็กตรงกลาง (ไม่แย่งสายตาจาก sheet)
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(20.0),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3)),
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        padding:
                            const EdgeInsets.fromLTRB(10.0, 6.0, 12.0, 6.0),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(100.0),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(icons[v], size: 16.0, color: _ink2),
                          const SizedBox(width: 6.0),
                          Text('ย้ายมา${names[v]}',
                              style: _t(12.0,
                                  color: _ink2, weight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
                )),
              ),
            AnimatedAlign(
                duration: _sheetMove,
                curve: Curves.easeOutCubic,
                heightFactor: 1.0,
                alignment: at(_wheelAlign),
                child: ValueListenableBuilder<int>(
                  valueListenable: vsTick,
                  builder: (context, _, child) {
                    // ค่าที่เลือกผิดปกติ: พื้น sheet ไล่แดงอ่อนจากบน + เหรียญเตือนข้างชื่อ
                    final abn = keys.any((x) {
                      final v = _triVal(x);
                      return v != null && bad(baseOf(x), v);
                    });
                    if (abn && !lastAbn) HapticFeedback.mediumImpact();
                    lastAbn = abn;
                    // begin 0: เปิดแผ่นตอนค่าผิดปกติอยู่แล้วก็เล่น appear (ไม่โผล่แดงทันที)
                    return TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: abn ? 1.0 : 0.0),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) {
                        tint = t;
                        return Container(
                          constraints: const BoxConstraints(maxWidth: 520.0),
                          margin:
                              const EdgeInsets.fromLTRB(12.0, 0.0, 12.0, 12.0),
                          padding:
                              const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 16.0),
                          // ผิดปกติ: blob แดงลอยเบา ๆ ด้านล่าง (ชั้นหลังเนื้อหา) + ขอบแดงจาง ค่อย ๆ เปลี่ยนตาม t
                          decoration: BoxDecoration(
                            color: _panel,
                            borderRadius: BorderRadius.circular(20.0),
                            border: Border.all(
                                color: _red.withValues(alpha: 0.35 * t),
                                width: 1.0),
                          ),
                          child: Stack(clipBehavior: Clip.none, children: [
                            if (t > 0.0)
                              Positioned(
                                left: -20.0,
                                right: -20.0,
                                top: -16.0,
                                bottom: -16.0,
                                child: IgnorePointer(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(20.0),
                                    child: _VsAlertBlobs(t: t),
                                  ),
                                ),
                              ),
                            SafeArea(
                              top: false,
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(children: [
                                      // ชื่อค่า + ชื่อไทยจาง ๆ ต่อท้าย
                                      Text.rich(TextSpan(children: [
                                        TextSpan(
                                            text: keys.length > 1 &&
                                                    keys.first == 'sbp'
                                                ? 'BP'
                                                : keys.length > 1
                                                    ? 'น้ำหนัก / ส่วนสูง'
                                                    : (_triVsEn[baseOf(k)] ??
                                                        k),
                                            style: _t(17.0,
                                                color: onTint(_inkTitle),
                                                weight: FontWeight.w700)),
                                        // ชื่อไทยซ้ำชื่อหลัก (รอบเอว เส้นรอบศีรษะ) ไม่ต่อท้าย
                                        if (!const {'wt', 'waist', 'head'}
                                            .contains(keys.first))
                                          TextSpan(
                                              text:
                                                  '  ${_triVsFields.firstWhere((f) => f.$1 == baseOf(keys.first)).$2}',
                                              style: _t(13.0,
                                                  color: onTint(_ink3),
                                                  weight: FontWeight.w500)),
                                      ])),
                                      const Spacer(),
                                      // ผิดปกติ: ป้ายเหตุผลต่อค่า (ลูกศรลง = ต่ำ · ขึ้น = สูง + เกณฑ์) แถวเดียวกับชื่อ
                                      // ไม่เพิ่มความสูง · เว้นขวาให้เหรียญเตือนที่ยื่นมุมขวาบน
                                      if (tint > 0.0)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                              right: 44.0),
                                          // ป้ายเลื่อนเข้าจากขวา (ทางเหรียญ) พร้อมจางเข้า
                                          child: Transform.translate(
                                              offset: Offset(
                                                  18.0 * (1.0 - tint), 0.0),
                                              child: Opacity(
                                                opacity: tint,
                                                child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      for (final x in keys)
                                                        if (_triVal(x)
                                                            case final v?)
                                                          if (why(baseOf(x), v)
                                                              case final w?)
                                                            Container(
                                                              margin:
                                                                  const EdgeInsets
                                                                      .only(
                                                                      left:
                                                                          6.0),
                                                              padding:
                                                                  const EdgeInsets
                                                                      .fromLTRB(
                                                                      6.0,
                                                                      3.0,
                                                                      10.0,
                                                                      3.0),
                                                              decoration:
                                                                  BoxDecoration(
                                                                // หัวอยู่บนพื้นขาว: ป้ายพื้นแดงอ่อน
                                                                color: _red
                                                                    .withValues(
                                                                        alpha:
                                                                            0.08),
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            100.0),
                                                              ),
                                                              child: Row(
                                                                  mainAxisSize:
                                                                      MainAxisSize
                                                                          .min,
                                                                  children: [
                                                                    Icon(
                                                                        w.startsWith('ต่ำ')
                                                                            ? Icons
                                                                                .south_rounded
                                                                            : Icons
                                                                                .north_rounded,
                                                                        size:
                                                                            15.0,
                                                                        color:
                                                                            _red),
                                                                    const SizedBox(
                                                                        width:
                                                                            3.0),
                                                                    Text(
                                                                        keys.length > 1 && keys.first == 'sbp'
                                                                            ? '${x == 'sbp' ? 'ตัวบน' : 'ตัวล่าง'}$w'
                                                                            : w,
                                                                        style: _t(
                                                                            12.5,
                                                                            color:
                                                                                const Color(0xFF8C1D18),
                                                                            weight: FontWeight.w700)),
                                                                  ]),
                                                            ),
                                                    ]),
                                              )),
                                        ),
                                      // รอบเอว: สลับหน่วย ซม. / นิ้ว (จำไว้ในเครื่อง)
                                      if (keys.first == 'waist')
                                        SegmentedButton<bool>(
                                          segments: [
                                            ButtonSegment(
                                                value: false,
                                                label: Text('ซม.',
                                                    style: _t(13.0,
                                                        color: _waistInch
                                                            ? _ink2
                                                            : Colors.white,
                                                        weight:
                                                            FontWeight.w600))),
                                            ButtonSegment(
                                                value: true,
                                                label: Text('นิ้ว',
                                                    style: _t(13.0,
                                                        color: _waistInch
                                                            ? Colors.white
                                                            : _ink2,
                                                        weight:
                                                            FontWeight.w600))),
                                          ],
                                          selected: {_waistInch},
                                          showSelectedIcon: false,
                                          style: SegmentedButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                            selectedBackgroundColor: _blue,
                                            selectedForegroundColor:
                                                Colors.white,
                                            foregroundColor: _ink2,
                                            side: const BorderSide(
                                                color: Color(0xFFDADCE0),
                                                width: 0.5),
                                          ),
                                          onSelectionChanged: (v) {
                                            HapticFeedback.selectionClick();
                                            _waistInch = v.first;
                                            SharedPreferences.getInstance()
                                                .then((p) => p.setBool(
                                                    'er_waist_inch', v.first));
                                            setS(() {});
                                          },
                                        ),
                                    ]),
                                    const SizedBox(height: 8.0),
                                    Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          // แถบเลือกกลาง wheel
                                          Positioned(
                                            left: 0.0,
                                            right: 0.0,
                                            top: 24.0 + 110.0 - 22.0,
                                            height: 44.0,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: Color.lerp(
                                                    _panelSoft,
                                                    _red.withValues(
                                                        alpha: 0.12),
                                                    t),
                                                borderRadius:
                                                    BorderRadius.circular(12.0),
                                              ),
                                            ),
                                          ),
                                          Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                for (final (n, x)
                                                    in keys.indexed) ...[
                                                  if (n > 0)
                                                    Padding(
                                                      padding: const EdgeInsets
                                                          .fromLTRB(16.0, 24.0,
                                                          16.0, 0.0),
                                                      child: Text(
                                                          keys.first == 'sbp'
                                                              ? '/'
                                                              : '',
                                                          style: _num(26.0,
                                                              color: _ink3,
                                                              weight: FontWeight
                                                                  .w500)),
                                                    ),
                                                  Expanded(child: column(x)),
                                                ],
                                              ]),
                                        ]),
                                    const SizedBox(height: 12.0),
                                    Row(children: [
                                      // ไม่ได้วัดค่านี้: ล้างค่า แล้วไปค่าถัดไป
                                      Expanded(
                                        child: SizedBox(
                                          height: 48.0,
                                          child: OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              // พื้นขาวทึบ (ไม่โปร่งเห็น blob แดงด้านหลัง)
                                              backgroundColor: _panel,
                                              side: const BorderSide(
                                                  color: Color(0xFFDADCE0),
                                                  width: 0.5),
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12.0)),
                                            ),
                                            onPressed: () {
                                              for (final x in keys) {
                                                _triCtl(x).clear();
                                              }
                                              setState(() {});
                                              Navigator.pop(ctx);
                                              if (next != null) {
                                                WidgetsBinding.instance
                                                    .addPostFrameCallback(
                                                        (_) => openWheel(next));
                                              }
                                            },
                                            child: Text('ข้าม ไม่ได้วัด',
                                                style: _t(14.0,
                                                    color: _ink2,
                                                    weight: FontWeight.w600)),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10.0),
                                      Expanded(
                                        flex: 2,
                                        child: SizedBox(
                                          height: 48.0,
                                          child: FilledButton(
                                            style: FilledButton.styleFrom(
                                              backgroundColor: _blue,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12.0)),
                                            ),
                                            // ยังไม่เลื่อน = ใช้ค่าที่ wheel แสดงอยู่ · แล้วเปิดค่าถัดไปต่อเลย
                                            onPressed: () {
                                              for (final x in keys) {
                                                if (_triVal(x) == null)
                                                  put(x, start(x));
                                              }
                                              Navigator.pop(ctx);
                                              if (next != null) {
                                                WidgetsBinding.instance
                                                    .addPostFrameCallback(
                                                        (_) => openWheel(next));
                                              }
                                            },
                                            child: Text(
                                                next == null
                                                    ? 'เสร็จ'
                                                    : 'ถัดไป  ${_triVsEn[next] ?? next}',
                                                style: _t(15.0,
                                                    color: Colors.white,
                                                    weight: FontWeight.w700)),
                                          ),
                                        ),
                                      ),
                                    ]),
                                  ]),
                            ),
                            // ผิดปกติ: เหรียญเตือนมุมขวาบน ยื่นพ้นขอบบนของ sheet (ไม่เพิ่มความสูง sheet)
                            Positioned(
                              top: -34.0,
                              right: -6.0,
                              // เหรียญหล่นลงมาเกาะมุม + เด้งเบา ๆ (easeOutBack) · ออก = หดหาย
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 480),
                                reverseDuration:
                                    const Duration(milliseconds: 200),
                                transitionBuilder: (c, a) {
                                  final e = CurvedAnimation(
                                      parent: a,
                                      curve: Curves.easeOutBack,
                                      reverseCurve: Curves.easeInCubic);
                                  return FadeTransition(
                                    opacity: CurvedAnimation(
                                        parent: a,
                                        curve: const Interval(0.0, 0.5)),
                                    child: SlideTransition(
                                      position: Tween(
                                              begin: const Offset(0.0, -0.5),
                                              end: Offset.zero)
                                          .animate(e),
                                      child: ScaleTransition(
                                          scale: Tween(begin: 0.5, end: 1.0)
                                              .animate(e),
                                          child: c),
                                    ),
                                  );
                                },
                                child: abn
                                    // เปิดแผ่นตอนผิดปกติ: เหรียญหล่นลงตาม t (เด้งเบา ๆ)
                                    ? Transform.translate(
                                        key: const ValueKey('vs-bad'),
                                        offset: Offset(
                                            0.0,
                                            -18.0 *
                                                (1.0 -
                                                    Curves.easeOutBack
                                                        .transform(t))),
                                        child: Opacity(
                                          opacity: t.clamp(0.0, 1.0),
                                          child: Transform.scale(
                                            scale: 0.5 +
                                                0.5 *
                                                    Curves.easeOutBack
                                                        .transform(t),
                                            child: const SizedBox(
                                                width: 48.0,
                                                height: 48.0,
                                                child: FittedBox(
                                                    child: _VsBadCoin())),
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(
                                        key: ValueKey('vs-ok')),
                              ),
                            ),
                          ]),
                        );
                      },
                    );
                  },
                )),
          ]);
        }),
      ).whenComplete(() {
        if (mounted) setState(() {});
      });
    };
    // ข้อความเตือนของแถว (null = ถูกต้อง)
    String? invalid(String k) {
      final ks = k == 'sbp' ? ['sbp', 'dbp'] : [k];
      for (final x in ks) {
        final v = _triVal(x);
        final r = range[x];
        if (_triCtl(x).text.trim().isNotEmpty && v == null)
          return 'ตัวเลขไม่ถูกต้อง';
        if (v != null && r != null && (v < r.$1 || v > r.$2)) {
          return 'ค่าที่เป็นไปได้ ${fmt(r.$1)}–${fmt(r.$2)}';
        }
      }
      final sb = _triVal('sbp'), db = _triVal('dbp');
      if (k == 'sbp' && sb != null && db != null && db >= sb) {
        return 'ตัวล่างต้องน้อยกว่าตัวบน';
      }
      return null;
    }

    // ค่าปกติเป็น placeholder จาง ๆ ในช่อง (ไม่มีข้อความใต้ชื่อ ให้หน้าโล่ง)
    // เกณฑ์อันตรายใช้เตือนสีแดงในช่อง
    String normal(String k) => switch (k) {
          'sbp' => '90–139',
          'dbp' => '60–89',
          'hr' => band == null ? '-' : '≤ ${band.$2.toInt()}',
          'rr' => band == null ? '-' : '≤ ${band.$3.toInt()}',
          'spo2' => '≥ 92',
          'bt' => '36.5–37.5',
          'gcs' => '15',
          'dtx' => '70–140',
          _ => '-',
        };

    Widget grid(int cols, List<Widget> kids,
            {double gap = 8.0, double? runGap}) =>
        LayoutBuilder(builder: (context, bc) {
          final w = (bc.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(spacing: gap, runSpacing: runGap ?? gap, children: [
            for (final k in kids) SizedBox(width: w, child: k),
          ]);
        });

    // การ์ด V/S หนึ่งค่า: ชื่อ + ไอคอนมุมขวา, ค่าใหญ่, ช่วงปกติ | เส้นคั่น | ลิงก์กรอกค่า
    // แตะทั้งการ์ด = เปิด wheel · สลับพิมพ์เองแล้วค่าเป็นช่องกรอก
    Widget vsCard(String k) {
      const icons = {
        'sbp': Icons.speed_rounded,
        'hr': Icons.monitor_heart_rounded,
        'rr': Icons.air_rounded,
        'bt': Icons.thermostat_rounded,
        'spo2': Icons.water_drop_rounded,
        'wt': Icons.monitor_weight_rounded,
        'ht': Icons.height_rounded,
        'dtx': Icons.bloodtype_rounded,
        'waist': Icons.straighten_rounded,
        'head': Icons.face_rounded,
      };
      const th = {
        'sbp': 'ความดันโลหิต',
        'hr': 'อัตราการเต้นหัวใจ',
        'rr': 'การหายใจ',
        'bt': 'อุณหภูมิ',
        'spo2': 'ออกซิเจนในเลือด',
        'wt': 'น้ำหนัก',
        'ht': 'ส่วนสูง',
        'dtx': 'น้ำตาลปลายนิ้ว',
        'waist': 'รอบเอว',
        'head': 'เส้นรอบศีรษะ',
      };
      final unit = _triVsFields.firstWhere((f) => f.$1 == k).$3;
      final keys = k == 'sbp' ? const ['sbp', 'dbp'] : [k];
      final vals = [for (final x in keys) _triVal(x)];
      final has = vals.every((v) => v != null);
      final red = [
        for (final (n, x) in keys.indexed)
          if (vals[n] != null && bad(x, vals[n]!)) x
      ].isNotEmpty;
      final err = invalid(k);
      final last = _qLastWt;
      final fromVisit = last != null &&
          ((k == 'wt' && vals.first == last.$1) ||
              (k == 'ht' && vals.first == last.$2));
      final range0 = switch (k) {
        'wt' || 'ht' || 'waist' || 'head' => null,
        'sbp' => 'ปกติ ${normal('sbp')}/${normal('dbp')}',
        'dtx' => 'ถ้ามี  ปกติ ${normal(k)}',
        _ => 'ปกติ ${normal(k)}',
      };
      final desc = err ??
          (fromVisit
              ? 'จาก visit ล่าสุด ${last.$3.day} ${_FeaturesRegisterRegisterPagePart._thMonths[last.$3.month - 1]} ${(last.$3.year + 543) % 100}'
              : th[k]!);
      // แผง workflow (วัดซ้ำ): เทียบกับค่ารอบก่อนของเคส บอกว่าเพิ่ม/ลดเท่าไร
      String? delta;
      if (_qCardNarrow && has) {
        final c = erCaseOf(_caseP().hn);
        final prev = switch (k) {
          'sbp' => c.sbp,
          'hr' => c.hr,
          'rr' => c.rr,
          'bt' => c.bt,
          'spo2' => c.spo2,
          _ => const <double>[],
        };
        if (prev.isNotEmpty) {
          final d = vals.first! - prev.last;
          final dec = k == 'bt' ? 1 : 0;
          final mag = d.abs().toStringAsFixed(dec);
          delta = d.abs() < (k == 'bt' ? 0.05 : 0.5)
              ? 'เท่ารอบก่อน'
              : '${d > 0 ? '↑' : '↓'} $mag จากรอบก่อน';
        }
      }
      // แผงแคบ (workflow): แถวแบบหน้าตั้งค่า Google เหมือนขั้นแพ้ยา บุหรี่ สุรา
      // ไอคอน + ชื่อ + ค่า (แดง = ผิดปกติ) แตะแล้วเลือกค่าด้วยวงล้อ
      // แถวเรียบแบบรายการวันเวลา (_procRow): ชื่อซ้าย ค่าขวา (แดง = ผิดปกติ) › · แตะ = วงล้อเดิม
      if (_qVsPlain) {
        // มือถือ: แถวแบบฟอร์มมือถือ (_phFieldBox) เส้นคั่นเต็มกว้าง ระยะ 12 ไม่มีลูกศร
        final ph = _ptPhone;
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (k != 'sbp')
            ph
                ? const Divider(height: 0.5, thickness: 0.5, color: _line)
                : const Divider(
                    height: 1.0, indent: 8.0, endIndent: 8.0, color: _line),
          InkWell(
            key: _qNoKeys
                ? null
                : _qFieldKeys.putIfAbsent('vs:$k', GlobalKey.new),
            onTap: () => openWheel(k),
            borderRadius: BorderRadius.circular(ph ? 0.0 : 12.0),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: ph ? 48.0 : 56.0),
              child: Padding(
                padding: ph
                    ? const EdgeInsets.all(12.0)
                    : const EdgeInsets.fromLTRB(8.0, 10.0, 4.0, 10.0),
                child: Row(children: [
                  Text(th[k]!,
                      style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Text(
                        has
                            ? '${vals.map((v) => fmt(v!)).join('/')} $unit'
                            : 'ยังไม่วัด',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(14.0,
                            color: !has
                                ? _ink3
                                : red
                                    ? _red
                                    : _inkTitle,
                            weight: has ? FontWeight.w600 : FontWeight.w500)),
                  ),
                  if (!ph) ...[
                    const SizedBox(width: 4.0),
                    const Icon(Icons.chevron_right_rounded,
                        size: 22.0, color: _ink3),
                  ],
                ]),
              ),
            ),
          ),
        ]);
      }
      if (_qCardNarrow) {
        final value = has
            ? '${vals.map((v) => fmt(v!)).join('/')} $unit${delta == null ? '' : '   $delta'}'
            : 'ยังไม่วัด';
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (k != 'wt')
            const Divider(
                height: 1.0, thickness: 1.0, color: Color(0xFFE8EAED)),
          InkWell(
            key: _qNoKeys
                ? null
                : _qFieldKeys.putIfAbsent('vs:$k', GlobalKey.new),
            onTap: () => openWheel(k),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Row(children: [
                // รูปประกอบเดิมของการ์ด V/S: BP/HR = ภาพ Figma บนวงสี · อื่น = ไอคอนในวง
                // ชุดไอคอน Figma (ภาพสี ไม่มีวงหลัง) สำหรับค่าที่มีในชุด · น้ำหนัก ส่วนสูง รอบเอว ศีรษะ = แบบเดิม
                if (_vsFigmaIcon(k, size: 40.0) case final fig?)
                  fig
                else
                  SizedBox(
                    width: 40.0,
                    height: 40.0,
                    child: Stack(clipBehavior: Clip.none, children: [
                      Positioned.fill(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: red
                                ? _red.withValues(alpha: 0.12)
                                : has
                                    ? _green.withValues(alpha: 0.12)
                                    : _blue.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                      if (const {'sbp', 'hr', 'bt'}.contains(k))
                        Positioned.fill(
                          child: Image.asset(_vsImg(k)),
                        )
                      else
                        Center(
                          child: Icon(icons[k],
                              size: 20.0,
                              color: red
                                  ? _red
                                  : has
                                      ? _green
                                      : _blue),
                        ),
                    ]),
                  ),
                const SizedBox(width: 14.0),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(TextSpan(children: [
                          TextSpan(
                              text: th[k]!,
                              style: _t(14.5,
                                  color: _inkTitle, weight: FontWeight.w500)),
                          if (range0 != null)
                            TextSpan(
                                text: '  $range0',
                                style: _t(12.0,
                                    color: _ink3, weight: FontWeight.w500)),
                        ])),
                        const SizedBox(height: 2.0),
                        Text(err ?? (fromVisit ? '$value  ($desc)' : value),
                            style: _t(13.0,
                                color: err != null || red
                                    ? _red
                                    : has
                                        ? _blue
                                        : _ink3,
                                weight: FontWeight.w500)),
                      ]),
                ),
                const Icon(Icons.chevron_right_rounded,
                    size: 22.0, color: _ink3),
              ]),
            ),
          ),
        ]);
      }
      // แผงกว้าง: การ์ดแบบตารางสัญญาณชีพหน้ารายละเอียดผู้ป่วย (_vsBento) ใช้ไทล์ตัวเดียวกัน (_clyVitalTile)
      // การ์ดขาว ขอบเทา 0.5 มุม 16 · ผิดปกติ = ไล่สีอุ่นจากขอบบน + เหรียญเตือน ค่าแดง · ภาพประกอบจางมุมขวาล่าง
      const cellH = 88.0;
      final ev = ErVital(
        icon: icons[k]!,
        label: _triVsEn[k] ?? k,
        unit: unit,
        series: [has ? vals.first! : 0.0],
        color: red ? _red : _inkTitle,
        display: has ? vals.map((v) => fmt(v!)).join('/') : '—',
      );
      final art = const {'sbp', 'hr', 'rr', 'bt', 'spo2', 'dtx', 'wt', 'ht'}
          .contains(k);
      return _Press(
        child: GestureDetector(
          onTap: () => openWheel(k),
          child: Container(
            key: _qNoKeys
                ? null
                : _qFieldKeys.putIfAbsent('vs:$k', GlobalKey.new),
            height: err == null ? cellH : cellH + 18.0,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16.0),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                  color: err != null ? _red : const Color(0xFFDADCE0),
                  width: err != null ? 1.0 : 0.5),
            ),
            child: Stack(children: [
              if (red)
                const Positioned(
                  top: 0.0,
                  left: 0.0,
                  right: 0.0,
                  height: cellH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFFFF6F5), Colors.white],
                          stops: [0.0, 0.5]),
                    ),
                  ),
                ),
              if (art)
                Positioned(
                  right: -16.0,
                  top: cellH - 46.0,
                  width: 66.0,
                  height: 66.0,
                  child: IgnorePointer(child: _vsArtImg(ev, 0.15)),
                ),
              Positioned(
                top: 0.0,
                left: 0.0,
                right: 0.0,
                height: cellH,
                child: _clyVitalTile(ev,
                    compact: true,
                    chart: false,
                    fill: true,
                    flat: true,
                    bentoHead: true),
              ),
              if (err != null)
                Positioned(
                  left: 16.0,
                  right: 12.0,
                  bottom: 6.0,
                  child: Text(err,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(11.5, color: _red, weight: FontWeight.w500)),
                ),
            ]),
          ),
        ),
      );
    }

    // ติ๊กได้หลายข้อ (ขั้น 1 และ 2 ใช้ชุดเดียวกัน)
    Widget check(String o, IconData ic) {
      final on = _triRisk.contains(o);
      return _Press(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => on ? _triRisk.remove(o) : _triRisk.add(o));
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 44.0,
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            decoration: BoxDecoration(
              color: on ? _red.withValues(alpha: 0.08) : _panel,
              borderRadius: BorderRadius.circular(12.0),
              border:
                  Border.all(color: on ? _red : _line, width: on ? 1.6 : 0.5),
            ),
            child: Row(children: [
              Icon(ic, size: 18.0, color: on ? _red : _ink2),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(o,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(12.5,
                        color: on ? _red : _inkTitle,
                        weight: on ? FontWeight.w700 : FontWeight.w600)),
              ),
              if (on) Icon(Icons.check_circle_rounded, size: 18.0, color: _red),
            ]),
          ),
        ),
      );
    }

    final acts = _triAct.where((a) => a != 'ไม่มี').length +
        (_triAct.contains('หัตถการใหญ่') ? 1 : 0);
    // ยืนยันไม่ยกระดับ (ESI v5): ติ๊กแล้วระบบไม่นับข้อนั้นเป็น ESI 2
    Widget waive(String key, String label) {
      final on = _triWaive.contains(key);
      return _Press(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => on ? _triWaive.remove(key) : _triWaive.add(key));
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 44.0),
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            decoration: BoxDecoration(
              color: _qFlat ? _panel : _panelSoft,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Row(children: [
              Icon(
                  on
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 20.0,
                  color: on ? _blue : _ink3),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(label,
                    style: _t(12.0,
                        color: on ? _blue : _ink2, weight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
      );
    }

    // จับเวลาวัดตอนมีค่าแรก ล้างค่าหมด = ยังไม่ได้วัด
    // น้ำหนัก ส่วนสูง (อาจดึงจาก visit ก่อน) ไม่นับเป็นเวลาวัด
    final anyVs = _triVsFields.any((f) =>
        !const {'wt', 'ht', 'waist', 'head'}.contains(f.$1) &&
        _triVal(f.$1) != null);
    if (!anyVs) {
      _triVsAt = null;
    } else {
      _triVsAt ??= DateTime.now();
    }
    return [
      // NEWS2: banner ใต้การ์ดสัญญาณชีพ ขึ้นเมื่อค่าพอคำนวณ
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _QAiGlow(
          // AI เพิ่งเติมสัญญาณชีพจากคำเล่า = การ์ดเรืองแสงแวบหนึ่ง
          at: _qGlowOf(const ['vs:']),
          // มือถือ กิจกรรมสังเกตอาการ: แถวอยู่ในการ์ดขาวของหน้า ไม่เว้นท้ายการ์ด
          inset: _qVsPlain && _ptPhone
              ? EdgeInsets.zero
              : const EdgeInsets.only(bottom: 16.0),
          child: _qCard(
            'สัญญาณชีพ',
            sum: _triVsSum(),
            done: _triVal('hr') != null &&
                _triVal('rr') != null &&
                _triVal('sbp') != null,
            count: _triVsAt == null
                ? 'แตะการ์ดเพื่อหมุนเลือกค่า'
                : 'วัดเมื่อ ${_clock(_qClock(_triVsAt!))}',
            // ทางลัดกรอก V/S: สแกนจอ monitor (OCR) หรือพูดค่าทั้งชุด
            // แผงแคบ (workflow): ไอคอนเล็กขวามือหัวข้อ ไม่แย่งปุ่มหลักของแผง (P9)
            // แผงแคบ: สแกนจอ / พูด อยู่ที่ปุ่มกลมใน footer ของแผง (_triFillMenu)
            action: null,
            trailing: _qCardNarrow ||
                    !(ErAi.can(ErAiPart.scan) || ErAi.can(ErAiPart.voice))
                ? null
                : Wrap(spacing: 8.0, runSpacing: 8.0, children: [
                    if (ErAi.can(ErAiPart.scan))
                      _triPill(
                          Icons.document_scanner_rounded, 'สแกนจอ', _triVsScan,
                          busy: _triOcrBusy, primary: false),
                    if (ErAi.can(ErAiPart.voice))
                      _triPill(
                          Icons.mic_rounded, 'กรอกโดยใช้เสียง', _triVsSpeak),
                  ]),
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // กลุ่มอายุ (dangerous zone) คำนวณจากอายุผู้ป่วยเอง ไม่ต้องเลือก
              // การ์ดค่าละใบ 2 คอลัมน์ (ลำดับตามใบคัดกรอง) แตะเพื่อเลือกค่าด้วย wheel
              // แผงกว้าง 3 คอลัมน์ ระยะ 10 เท่าตารางสัญญาณชีพหน้าผู้ป่วย
              grid(_qCardNarrow ? 1 : 3, gap: _qCardNarrow ? 0.0 : 10.0, [
                // น้ำหนัก ส่วนสูง บนสุด (ไม่มี DTX)
                for (final k in [
                  if (!_qVsPlain || _qVsPlainBody) ...['wt', 'ht'],
                  if (_triVsExtra && (!_qVsPlain || _qVsPlainBody)) ...[
                    'waist',
                    'head'
                  ],
                  'sbp',
                  'hr',
                  'rr',
                  'bt',
                  'spo2',
                ])
                  vsCard(k),
              ]),
              // V/S เกินเกณฑ์: วัดซ้ำ ถ้ากลับมาปกติครบจึงไม่ยกเป็น ESI 2
            ]),
          ),
        ),
        // แถวเรียบ (กิจกรรมสังเกตอาการ): ไม่แสดง NEWS2
        if (!_qVsPlain)
          if (_triNewsBanner() case final b?) b,
      ]),
      _triNeuroCard(),
      _triNewsCard(),
      _qCard(
        '1  จะเสียชีวิต ต้องช่วยทันที',
        sum: [
          for (final (o, _) in _triLifeOpts)
            if (_triRisk.contains(o)) o
        ].join(', '),
        done: _triAdvise().$1 != null,
        count: 'ใช่ = ESI 1',
        grid(2, [for (final (o, ic) in _triLifeOpts) check(o, ic)]),
      ),
      _qCard(
        '2  เสี่ยง ซึม ปวด',
        sum: [
          for (final (o, _) in _triRiskOpts)
            if (_triRisk.contains(o)) o,
          if (_triPain != null) 'Pain $_triPain',
        ].join(', '),
        done: _triAdvise().$1 != null,
        count: 'ใช่ = ESI 2',
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // อาการสำคัญเข้าข่าย Fast track แต่ยังไม่ติ๊ก = เตือนให้ยืนยัน
          if (_triFastHint() case (final w, final kind)
              when !_triRisk.contains('Fast track') &&
                  !_triType.contains(kind)) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(12.0, 8.0, 8.0, 8.0),
              decoration: BoxDecoration(
                color: _red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Row(children: [
                Icon(Icons.bolt_rounded, size: 18.0, color: _red),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Text('อาการ "$w" เข้าข่าย Fast track $kind',
                      style: _t(12.5, color: _red, weight: FontWeight.w700)),
                ),
                _Press(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _triType.add(kind);
                        // เปิด fast track พร้อมเวลาเปิด (นาฬิกาเริ่มเดิน)
                        _triFt.putIfAbsent(
                            kind.toLowerCase(), () => DateTime.now());
                      });
                    },
                    child: Container(
                      height: 36.0,
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _red,
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Text('เลือก $kind',
                          style: _t(12.0,
                              color: Colors.white, weight: FontWeight.w700)),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 8.0),
          ],
          grid(2, [for (final (o, ic) in _triRiskOpts) check(o, ic)]),
        ]),
      ),
      _qCard(
        '3  กิจกรรมที่คาดว่าต้องทำ',
        sum: _triAct.map((a) => a == 'ไม่มี' ? 'ไม่มีกิจกรรม' : a).join(', '),
        done: _triAct.isNotEmpty || (_triAdvise().$1 ?? 9) <= 2,
        // ยังไม่เลือก = ต้องเลือก (จากการทดสอบ ข้อนี้มีผลต่อความแม่นมากที่สุด)
        // ได้ ESI 1-2 จากขั้น 1-2 แล้ว ไม่ต้องนับกิจกรรม
        trailing: _triAct.isEmpty && _triAdvise().$1 == null
            ? Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                decoration: BoxDecoration(
                  color: _red,
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Text('ต้องเลือก',
                    style:
                        _t(11.0, color: Colors.white, weight: FontWeight.w700)),
              )
            : null,
        count: _triAct.isEmpty
            ? 'มากกว่า 1 = ESI 3, 1 = ESI 4, ไม่มี = ESI 5'
            : _triAct.contains('ไม่มี')
                ? 'ไม่มีกิจกรรม'
                : '$acts กิจกรรม',
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          grid(5, [
            for (final a in _triActOpts)
              _qOpt(a, null, _triAct.contains(a), () => _triActToggle(a),
                  h: 44.0),
          ]),
          const SizedBox(height: 6.0),
          Text(
              'นับตามชนิด (เลือดกับปัสสาวะ = Lab 1 อย่าง) หัตถการใหญ่ (ให้ยานอนหลับ) นับ 2  '
              'ไม่นับ: DTX ข้างเตียง ยากิน วัคซีนบาดทะยัก ทำแผลธรรมดา เฝือก',
              style: _t(10.5, color: _ink3, weight: FontWeight.w500)),
          const SizedBox(height: 8.0),
          _qOpt('ไม่มีกิจกรรม (มาตามนัด ขอใบรับรองแพทย์)', null,
              _triAct.contains('ไม่มี'), () => _triActToggle('ไม่มี'),
              h: 44.0),
        ]),
      ),
      _triPainCard(waive),
      _triRedCard(),
    ];
  }

  /// การ์ด Fast track (รวม Red Flag 4 โรค) แบบหน้า Settings ของ Google:
  /// แฟ้มละแถว (ไอคอนในวงกลม · ชื่อ · บรรทัดรอง) เปิดด้วยสวิตช์
  /// บรรทัดรอง = เหตุผลที่ระบบแนะนำ หรือเวลาเปิด · เปิดแล้วกางเกณฑ์เป็นชิปให้ติ๊กประกอบ
  /// เหตุผลที่ระบบแนะนำแต่ละแฟ้ม fast track (รหัสแฟ้ม → เหตุผล)
  Map<String, String> _triFtWhy() {
    final auto = _triRedAuto();
    // ไม่นับเกณฑ์ที่ติ๊กในการ์ด (ชิปมีไว้บันทึกเหตุผลของแฟ้มที่เปิดแล้ว)
    final why = <String, String>{};
    if (_triFastHint() case (final w, final kind)) {
      why[kind.toLowerCase()] = 'อาการ "$w"';
    }
    for (final k in auto) {
      why[_ftIdOf(k.split(':').first)] ??= 'ระบบคำนวณ ${k.split(':').last}';
    }
    if (_triType.contains('อุบัติเหตุ')) why['trauma'] ??= 'ประเภทอุบัติเหตุ';
    return why;
  }

  /// ติ๊กกิจกรรมที่คาดว่าต้องทำ · "ไม่มี" กับข้ออื่นเลือกพร้อมกันไม่ได้
  void _triActToggle(String a) => setState(() {
        if (a == 'ไม่มี') {
          final was = _triAct.contains('ไม่มี');
          _triAct.clear();
          if (!was) _triAct.add('ไม่มี');
        } else {
          _triAct.remove('ไม่มี');
          _triAct.contains(a) ? _triAct.remove(a) : _triAct.add(a);
        }
      });

  /// เปิด/ปิดแฟ้ม fast track · ปิด = ล้างเกณฑ์ที่ติ๊กไว้ (ไม่ค้างแบบมองไม่เห็นแล้วยังดัน ESI)
  void _triFtToggle(String id, bool v) {
    HapticFeedback.selectionClick();
    final g = _triFtGroup[id];
    setState(() {
      if (v) {
        _triFt[id] = DateTime.now();
      } else {
        _triFt.remove(id);
        if (g != null) _triRed.removeWhere((k) => k.startsWith('$g:'));
        if (id == 'stroke') _triLkw = null;
      }
    });
  }

  /// เลือกเวลาปกติครั้งสุดท้าย (LKW): วงล้อเวลาของ ER แทนนาฬิกาของระบบ
  Future<void> _triLkwPick() async {
    final now = DateTime.now();
    final init = _triLkw == null
        ? now
        : DateTime(
            now.year, now.month, now.day, _triLkw!.hour, _triLkw!.minute);
    final d = await _dtSheet(
      title: 'เวลาปกติครั้งสุดท้าย (LKW)',
      initial: init.isAfter(now) ? now : init,
      first: now.subtract(const Duration(days: 1)),
      last: now,
      timeOnly: true,
    );
    if (d != null && mounted) {
      setState(() => _triLkw = TimeOfDay.fromDateTime(d));
    }
  }

  Widget _triRedCard() {
    final auto = _triRedAuto();
    final why = _triFtWhy();
    final lift = why.keys.toSet();
    const icons = {
      'stroke': Icons.psychology_outlined,
      'stemi': Icons.monitor_heart_outlined,
      'sepsis': Icons.coronavirus_outlined,
      'head': Icons.personal_injury_outlined,
      'trauma': Icons.car_crash_outlined,
    };

    // เกณฑ์เป็น filter chip · ข้อที่ระบบคำนวณได้ติ๊กให้เอง
    Widget chip(String g, String i) {
      final k = '$g:$i';
      final isAuto = auto.contains(k);
      final on = isAuto || _triRed.contains(k);
      return FilterChip(
        selected: on,
        showCheckmark: true,
        label: Text(isAuto ? '$i (อัตโนมัติ)' : i),
        labelStyle: _t(12.5,
            color: on ? _ftRedDeep : _ink2,
            weight: on ? FontWeight.w600 : FontWeight.w500),
        selectedColor: _ftRedSoft,
        checkmarkColor: _ftRed,
        backgroundColor: _panel,
        side: BorderSide(color: on ? _ftRed : const Color(0xFFDADCE0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
        visualDensity: VisualDensity.compact,
        onSelected: isAuto
            ? null
            : (_) {
                HapticFeedback.selectionClick();
                setState(() => on ? _triRed.remove(k) : _triRed.add(k));
              },
      );
    }

    Widget lkwChip() => ActionChip(
          avatar: const Icon(Icons.schedule_rounded, size: 16.0, color: _ink2),
          label: Text(_triLkw == null
              ? 'เวลาปกติครั้งสุดท้าย (LKW)'
              : 'LKW ${_clock('${_triLkw!.hour.toString().padLeft(2, '0')}:${_triLkw!.minute.toString().padLeft(2, '0')}')}'),
          labelStyle: _t(12.5, color: _ink2, weight: FontWeight.w600),
          backgroundColor: _panel,
          side: const BorderSide(color: Color(0xFFDADCE0), width: 0.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
          visualDensity: VisualDensity.compact,
          onPressed: _triLkwPick,
        );

    Widget row(String id, {bool first = false}) {
      final t = erFastTrackById(id)!;
      final at = _triFt[id];
      final on = at != null;
      final hint = why[id];
      final g = _triFtGroup[id];
      void toggle(bool v) => _triFtToggle(id, v);

      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!first) const Divider(height: 1.0, color: Color(0xFFE8EAED)),
        InkWell(
          onTap: () => toggle(!on),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 40.0,
                height: 40.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  // เปิดแล้ว = วงแดงทึบ เด่นสุดในการ์ด
                  color: on
                      ? _ftRed
                      : hint != null
                          ? const Color(0xFFFEF7E0)
                          : _blue.withValues(alpha: 0.08),
                ),
                child: Icon(icons[id],
                    size: 20.0,
                    color: on
                        ? Colors.white
                        : hint != null
                            ? const Color(0xFFB06000)
                            : _blue),
              ),
              const SizedBox(width: 14.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.name,
                        style: _t(15.0,
                            color: on ? _ftRed : _inkTitle,
                            weight: on ? FontWeight.w700 : FontWeight.w600)),
                    const SizedBox(height: 2.0),
                    Text(
                        on
                            ? 'เปิดเมื่อ ${_taskClock(at)} นาฬิกาเริ่มเดินแล้ว'
                            : hint != null
                                ? 'แนะนำ: $hint'
                                : t.criteria.first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(12.5,
                            color: on
                                ? _ftRed
                                : hint != null
                                    ? const Color(0xFFB06000)
                                    : _ink3,
                            weight: FontWeight.w500)),
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              Switch(
                value: on,
                onChanged: toggle,
                activeThumbColor: Colors.white,
                activeTrackColor: _ftRed,
              ),
            ]),
          ),
        ),
        // เปิดแล้ว หรือแนะนำ = กางเกณฑ์ (ติ๊กประกอบ ไม่บังคับ)
        // กางเฉพาะแฟ้มที่เปิดแล้ว = บันทึกว่าเปิดเพราะเกณฑ์ข้อไหน
        // กาง/หุบ: ความสูงยืดตาม แล้วชิปค่อย ๆ โผล่ไล่ทีละอัน (จาง + ลอยขึ้น)
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: g != null && on
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(54.0, 0.0, 0.0, 14.0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // หัวข้อย่อยคั่นชื่อแฟ้มกับเกณฑ์
                        Text('เกณฑ์ที่พบ (เลือกได้หลายข้อ)',
                            style: _t(12.5,
                                color: _ink2, weight: FontWeight.w600)),
                        const SizedBox(height: 8.0),
                        Wrap(spacing: 6.0, runSpacing: 6.0, children: [
                          for (final (n, w) in [
                            for (final i
                                in _triRedFlags.firstWhere((e) => e.$1 == g).$2)
                              chip(g, i),
                            if (g == 'Stroke') lkwChip(),
                          ].indexed)
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: Duration(milliseconds: 260 + 45 * n),
                              curve: Interval((45 * n) / (260 + 45 * n), 1.0,
                                  curve: Curves.easeOutCubic),
                              builder: (context, v, child) => Opacity(
                                opacity: v,
                                child: Transform.translate(
                                  offset: Offset(0.0, 8.0 * (1.0 - v)),
                                  child: Transform.scale(
                                      scale: 0.92 + 0.08 * v, child: child),
                                ),
                              ),
                              child: w,
                            ),
                        ]),
                      ]),
                )
              : const SizedBox(width: double.infinity),
        ),
      ]);
    }

    return KeyedSubtree(
      key: _triFtKey,
      child: _qCard(
        'Fast track',
        sum: [for (final id in _triFt.keys) erFastTrackById(id)?.name ?? id]
            .join(', '),
        done: _triFt.isNotEmpty,
        // อธิบายว่า fast track คืออะไร (สถานะรายแฟ้มอยู่ในแต่ละแถวแล้ว)
        count:
            'ช่องทางด่วนสำหรับโรคที่รอไม่ได้ เปิดแล้วทีมเริ่มจับเวลาตามเป้าการรักษา',
        // แดงจาง ๆ จากขอบบน บอกว่าเป็นเรื่องเร่งด่วน (ไม่ทาแดงทั้งการ์ด)
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          // อ่อนมาก + สั้น: ตัวหนังสือหัวการ์ดยังคมชัด
          colors: [Color(0xFFFEF4F3), Color(0x00FFFFFF)],
          stops: [0.0, 0.3],
        ),
        // hero นาฬิกาจับเวลา (ชุดเดียวกับแท็บ Fast track ในการ์ดคำสั่ง)
        // ภาพใหญ่แต่ไม่ดันหัวการ์ดให้สูงขึ้น: ล้นขึ้น/ลงจากช่องหัวข้อได้
        action: SizedBox(
          width: 96.0,
          height: 44.0,
          child: OverflowBox(
            maxWidth: 96.0,
            maxHeight: 108.0,
            child: Transform.translate(
              offset: const Offset(0.0, 12.0),
              child: const SizedBox(
                width: 96.0,
                height: 108.0,
                child: _StopwatchHero(key: ValueKey('tri-ft')),
              ),
            ),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // ที่ระบบแนะนำ (จากอาการ ประเภท ค่าที่คำนวณ) ขึ้นก่อน
          // กดสวิตช์หรือติ๊กเกณฑ์ในการ์ดนี้แล้วแถวไม่ย้ายที่
          for (final (k, id) in [
            ..._triFtOrder.where(lift.contains),
            ..._triFtOrder.where((id) => !lift.contains(id)),
          ].indexed)
            row(id, first: k == 0),
        ]),
      ),
    );
  }

  /// เกณฑ์ที่ใช้เปิดแต่ละแฟ้ม (ติ๊กเอง + ระบบคำนวณ + LKW ของ Stroke)
  /// เก็บไปกับแฟ้มตอนส่ง ให้ทีมที่รับต่อและการทบทวน KPI เห็นเหตุผล
  Map<String, List<String>> _triFtCriteria() {
    final auto = _triRedAuto();
    return {
      for (final id in _triFt.keys)
        id: [
          for (final (g, items) in _triRedFlags)
            if (_ftIdOf(g) == id)
              for (final i in items)
                if (_triRed.contains('$g:$i') || auto.contains('$g:$i')) i,
          if (id == 'stroke' && _triLkw != null)
            'LKW ${_clock('${_triLkw!.hour.toString().padLeft(2, '0')}:${_triLkw!.minute.toString().padLeft(2, '0')}')}',
        ],
    };
  }

  /// รหัสแฟ้ม fast track ของกลุ่ม red flag (TBI = Head injury)
  String _ftIdOf(String g) => g == 'TBI' ? 'head' : g.toLowerCase();

  /// ระดับปวด (NRS 0–10): ช่วงตามใบคัดกรอง ≥ 7 = ปวดมาก พิจารณา ESI 2
  static const _painBands = [
    (0, 0, 'ไม่ปวด', Icons.sentiment_very_satisfied_rounded),
    (1, 3, 'ปวดน้อย', Icons.sentiment_satisfied_rounded),
    (4, 6, 'ปวดปานกลาง', Icons.sentiment_dissatisfied_rounded),
    (7, 10, 'ปวดมาก', Icons.sentiment_very_dissatisfied_rounded),
  ];

  Widget _triPainCard(Widget Function(String, String) waive) {
    final cur = _triPain;
    final band = cur == null
        ? null
        : _painBands.firstWhere((b) => cur >= b.$1 && cur <= b.$2);
    // AI เพิ่งเติมคะแนนปวดจากคำเล่า = การ์ดเรืองแสงแวบหนึ่ง (หักระยะใต้การ์ด 16)
    DateTime? painAt;
    for (final e in _qCcGlowAt.entries) {
      if (e.key.startsWith('pain:') &&
          (painAt == null || e.value.isAfter(painAt))) {
        painAt = e.value;
      }
    }
    return _QAiGlow(
      at: painAt,
      inset: const EdgeInsets.only(bottom: 16.0),
      child: _qCard(
        'ระดับความเจ็บปวด',
        sum: cur == null ? '' : 'Pain $cur/10 ${band!.$3}',
        done: cur != null,
        count: 'Pain Score',
        action: _qVsPlain
            ? null
            : ErHowToButton(
                text: 'เลื่อนเพื่อเลือกระดับความเจ็บปวด',
                used: _triPainGuide,
                demo: _painDemo,
                style: _t(14.0, color: _inkTitle),
                link: _blue,
                child: Container(
                  height: 40.0,
                  padding: const EdgeInsets.fromLTRB(12.0, 0.0, 16.0, 0.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F2F4),
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 18.0, color: _inkTitle),
                    const SizedBox(width: 6.0),
                    Text('ดูวิธีใช้',
                        style: _t(13.0,
                            color: _inkTitle, weight: FontWeight.w600)),
                  ]),
                ),
              ),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // แผงแคบ (กิจกรรมสังเกตอาการ): หัวแถว Pain score ค่าขวา (แดง ≥ 7) แทนป้ายช่วงใต้แถบ
          if (_qVsPlain)
            Padding(
              padding: const EdgeInsets.fromLTRB(0.0, 4.0, 0.0, 12.0),
              child: Row(children: [
                Text('Pain score',
                    style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Text(cur == null ? 'ยังไม่ระบุ' : '$cur ${band!.$3}',
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(14.0,
                          color: cur == null
                              ? _ink3
                              : cur >= 7
                                  ? _red
                                  : _inkTitle,
                          weight:
                              cur == null ? FontWeight.w500 : FontWeight.w600)),
                ),
              ]),
            ),
          // ที่ให้ป้ายคะแนนเหนือวงหน้า ไม่ชนชื่อการ์ด
          if (!_qVsPlain) const SizedBox(height: 12.0),
          // แถบเลื่อนหน้า (2026-10-20): ลาก/แตะบนแถบ 0–10 · วงหน้าสีใหญ่เลื่อนไปตามคะแนน
          // หน้าเปลี่ยนรูปแบบ morph (ยิ้ม → เฉย → ปวด) และสีไล่ตามคะแนน
          _PainFaceSlider(
            value: cur,
            quiet: _qVsPlain,
            guide: _qVsPlain ? null : _triPainGuide,
            zones: !_qVsPlain,
            // แจ้งค่าเมื่อปล่อย/แตะเท่านั้น (ลากไม่ rebuild ทั้งหน้า)
            onChanged: (v) {
              if (v != _triPain) setState(() => _triPain = v);
            },
          ),
          // ESI v5: ปวด ≥ 7 "พิจารณา" ESI 2 ไม่ใช่ทุกราย
          // ปวดจากกระดูก/กล้ามเนื้อที่ไม่มีปัญหาเส้นเลือด/ประสาท รอได้
          if ((cur ?? 0) >= 7) ...[
            const SizedBox(height: 10.0),
            waive('pain',
                'ปวดจากกระดูก/กล้ามเนื้อ ไม่มีปัญหาเส้นเลือด/ประสาท ให้ยาแก้ปวดแล้วรอได้'),
          ],
        ]),
      ),
    );
  }

  /// ระดับความเสี่ยง NEWS2 (RCP 2017): (ชื่อ, การตอบสนอง, ระดับ 0-3)
  /// 0 = 0 · 1-4 ต่ำ · มีข้อใดได้ 3 = ต่ำ-กลาง · 5-6 กลาง · ≥ 7 สูง
  (String, String, int)? _triNewsRisk() {
    final n = _triNews();
    if (n == null) return null;
    final (total, parts) = n;
    if (total >= 7) {
      return ('เสี่ยงสูง', 'ทีมฉุกเฉินประเมินทันที เฝ้าระวังต่อเนื่อง', 3);
    }
    if (total >= 5) {
      return ('เสี่ยงปานกลาง', 'แพทย์ประเมินด่วน วัด V/S ทุก 1 ชม.', 2);
    }
    if (parts.any((p) => p.$2 >= 3)) {
      return ('เสี่ยงต่ำ-ปานกลาง', 'มีข้อได้ 3 คะแนน แจ้งแพทย์ประเมินด่วน', 1);
    }
    if (total >= 1) return ('เสี่ยงต่ำ', 'วัด V/S ทุก 4-6 ชม.', 0);
    return ('ปกติ', 'วัด V/S ทุก 12 ชม.', 0);
  }

  /// การ์ด NEWS: คะแนนรวมจาก V/S ที่กรอก + ได้ O2 / COPD
  /// ≥ 4 = รายงานแพทย์เพื่อ Take protocol sepsis (ตามแบบประเมินของ รพ.)
  /// banner NEWS2 ใต้คำอธิบายหน้าคัดกรอง · null = ค่ายังไม่พอคำนวณ
  /// เสี่ยงปานกลางขึ้นไป (หรือ ≥ 4) = แดง พร้อมการตอบสนองตามระดับ
  Widget? _triNewsBanner() {
    final news = _triNews();
    final risk = _triNewsRisk();
    if (news == null || risk == null) return null;
    final total = news.$1;
    final alarm = risk.$3 >= 1 || total >= 4;
    // แผงแคบ (workflow): ปุ่ม "สูตร" อยู่ใน banner ด้านขวา (ช่อง action ของ banner)
    // ข้อความตัดขึ้นบรรทัดใหม่ก่อนถึงปุ่ม ไม่ทับกัน
    if (_qCardNarrow) {
      return _qBanner(
          alarm ? Icons.warning_rounded : Icons.monitor_heart_rounded,
          'NEWS2 $total คะแนน ${risk.$1}',
          alarm ? _red : _blue,
          sub: total >= 4
              ? '${risk.$2} รายงานแพทย์ เพื่อ Take protocol sepsis'
              : risk.$2,
          action: 'สูตร',
          onAction: () => _triNewsInfo(news.$2));
    }
    return Stack(children: [
      _qBanner(alarm ? Icons.warning_rounded : Icons.monitor_heart_rounded,
          'NEWS2 $total คะแนน ${risk.$1}', alarm ? _red : _blue,
          sub: total >= 4
              ? '${risk.$2} รายงานแพทย์ เพื่อ Take protocol sepsis'
              : risk.$2),
      // ปุ่ม i + ป้าย "สูตรคำนวณ": พื้นขาว กึ่งกลางแนวตั้งของ banner
      Positioned(
        right: 12.0,
        top: 0.0,
        bottom: 0.0,
        child: Center(
          child: _Press(
            radius: 18.0,
            child: GestureDetector(
              onTap: () => _triNewsInfo(news.$2),
              child: Container(
                height: 36.0,
                padding: const EdgeInsets.fromLTRB(10.0, 0.0, 12.0, 0.0),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(18.0),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.info_outline_rounded,
                      size: 18.0, color: alarm ? _red : _blue),
                  const SizedBox(width: 5.0),
                  Text('สูตรคำนวณ',
                      style: _t(12.5,
                          color: alarm ? _red : _blue,
                          weight: FontWeight.w600)),
                ]),
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  /// sheet อธิบายสูตร NEWS2 (RCP 2017) พร้อมคะแนนแต่ละข้อของผู้ป่วย
  void _triNewsInfo(List<(String, int)> parts) {
    const rows = <(String, List<String>)>[
      // (ข้อ, ช่วงค่าที่ได้คะแนน 3 2 1 0 1 2 3)
      ('RR (/min)', ['≤ 8', '', '9–11', '12–20', '', '21–24', '≥ 25']),
      ('SpO₂ ชุด 1 (%)', ['≤ 91', '92–93', '94–95', '≥ 96', '', '', '']),
      (
        'SpO₂ ชุด 2 COPD (%)',
        [
          '≤ 83',
          '84–85',
          '86–87',
          '88–92 หรือ ≥ 93 ไม่ได้ O₂',
          '93–94 ได้ O₂',
          '95–96 ได้ O₂',
          '≥ 97 ได้ O₂'
        ]
      ),
      ('ได้ออกซิเจน', ['', 'ได้', '', 'ไม่ได้', '', '', '']),
      ('SBP (mmHg)', ['≤ 90', '91–100', '101–110', '111–219', '', '', '≥ 220']),
      (
        'HR (/min)',
        ['≤ 40', '', '41–50', '51–90', '91–110', '111–130', '≥ 131']
      ),
      ('ความรู้สึกตัว', ['', '', '', 'ตื่นดี (A)', '', '', 'สับสนใหม่ V P U']),
      (
        'อุณหภูมิ (°C)',
        ['≤ 35.0', '', '35.1–36.0', '36.1–38.0', '38.1–39.0', '≥ 39.1', '']
      ),
    ];
    const pts = ['3', '2', '1', '0', '1', '2', '3'];
    Widget cell(String t, {bool head = false, Color? bg}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 8.0),
          color: bg,
          alignment: Alignment.center,
          child: Text(t,
              textAlign: TextAlign.center,
              style: _t(head ? 12.0 : 11.5,
                  color: head ? _ink2 : _inkTitle,
                  weight: head ? FontWeight.w700 : FontWeight.w500)),
        );
    Color? tint(int col) => switch (col) {
          0 || 6 => _red.withValues(alpha: 0.10),
          1 || 5 => const Color(0xFFDC8610).withValues(alpha: 0.10),
          2 || 4 => const Color(0xFFF2C94C).withValues(alpha: 0.14),
          _ => null,
        };
    _placedSheet<void>(
      context: context,
      backgroundColor: _panel,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 820.0),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 20.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('สูตรคำนวณ NEWS2',
                style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
            Text(
                'National Early Warning Score 2 (Royal College of Physicians 2017) '
                'ให้คะแนน 0–3 ทีละข้อจากสัญญาณชีพ แล้วรวมกัน',
                style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
            const SizedBox(height: 12.0),
            Table(
              border: TableBorder.all(color: _line, width: 0.5),
              columnWidths: const {0: FlexColumnWidth(1.6)},
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                    decoration: const BoxDecoration(color: _panelSoft),
                    children: [
                      cell('คะแนน', head: true),
                      for (final p in pts) cell(p, head: true),
                    ]),
                for (final (n, v) in rows)
                  TableRow(children: [
                    cell(n, head: true),
                    for (var k = 0; k < 7; k++)
                      cell(v[k], bg: v[k].isEmpty ? null : tint(k)),
                  ]),
              ],
            ),
            const SizedBox(height: 14.0),
            Text('แปลผลคะแนนรวม',
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w700)),
            const SizedBox(height: 4.0),
            for (final t in const [
              '0–4 เสี่ยงต่ำ ประเมินตามรอบปกติ',
              'มี 3 คะแนนในข้อใดข้อหนึ่ง เสี่ยงต่ำ-ปานกลาง แจ้งแพทย์ประเมิน',
              '5–6 เสี่ยงปานกลาง แพทย์ประเมินด่วน',
              '7 ขึ้นไป เสี่ยงสูง ทีมฉุกเฉินประเมินทันที เฝ้าระวังต่อเนื่อง',
              'ER นี้: NEWS ≥ 4 รายงานแพทย์ เพื่อ Take protocol sepsis',
            ])
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Text(t,
                    style: _t(12.5, color: _ink2, weight: FontWeight.w500)),
              ),
            const SizedBox(height: 14.0),
            Text('คะแนนของผู้ป่วยรายนี้',
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w700)),
            const SizedBox(height: 6.0),
            Wrap(spacing: 6.0, runSpacing: 6.0, children: [
              for (final (k, v) in parts)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10.0, vertical: 5.0),
                  decoration: BoxDecoration(
                    color: v >= 3 ? _red.withValues(alpha: 0.1) : _panelSoft,
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                  child: Text('$k  $v',
                      style: _t(12.0,
                          color: v >= 3 ? _red : _inkTitle,
                          weight: FontWeight.w600)),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _triNewsCard() {
    final news = _triNews();
    final total = news?.$1;
    final hot = (total ?? 0) >= 4;
    final risk = _triNewsRisk();
    final riskC = (risk?.$3 ?? 0) >= 1 ? _red : _ink2;
    Widget toggle(String l, bool on, VoidCallback tap) =>
        _qOpt(l, null, on, () => setState(tap), h: 44.0);
    return _qCard(
      'NEWS2',
      sum: total == null ? '' : 'รวม $total คะแนน ${risk!.$1}',
      done: total != null,
      count: total == null ? 'กรอกสัญญาณชีพ' : 'รวม $total คะแนน',
      trailing: total == null
          ? null
          : Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
              decoration: BoxDecoration(
                color: (risk?.$3 ?? 0) >= 1 ? _red : _panelSoft,
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Text(risk?.$1 ?? '',
                  style: _t(11.0,
                      color: (risk?.$3 ?? 0) >= 1 ? Colors.white : _ink2,
                      weight: FontWeight.w700)),
            ),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
              child: toggle('ได้ออกซิเจน', _triO2, () => _triO2 = !_triO2)),
          const SizedBox(width: 8.0),
          Expanded(
              child:
                  toggle('ผู้ป่วย COPD', _triCopd, () => _triCopd = !_triCopd)),
        ]),
        if (news != null) ...[
          const SizedBox(height: 10.0),
          Wrap(spacing: 6.0, runSpacing: 6.0, children: [
            for (final (k, v) in news.$2)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
                decoration: BoxDecoration(
                  color: v >= 3
                      ? _red.withValues(alpha: 0.1)
                      : v > 0
                          ? _panelSoft
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(100.0),
                  border: Border.all(
                      color: v >= 3 ? _red : _line, width: v >= 3 ? 1.0 : 0.5),
                ),
                child: Text('$k  $v',
                    style: _t(11.5,
                        color: v >= 3 ? _red : _inkTitle,
                        weight: FontWeight.w600)),
              ),
          ]),
        ],
        // การตอบสนองตามระดับ NEWS2
        if (risk != null) ...[
          const SizedBox(height: 10.0),
          Row(children: [
            Icon(Icons.schedule_rounded, size: 16.0, color: riskC),
            const SizedBox(width: 6.0),
            Expanded(
              child: Text('${risk.$1}: ${risk.$2}',
                  style: _t(12.0, color: riskC, weight: FontWeight.w600)),
            ),
          ]),
        ],
        if (hot) ...[
          const SizedBox(height: 10.0),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
            decoration: BoxDecoration(
              color: _red.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Row(children: [
              Icon(Icons.campaign_rounded, size: 18.0, color: _red),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text('NEWS ≥ 4 รายงานแพทย์ เพื่อ Take protocol sepsis',
                    style: _t(12.5, color: _red, weight: FontWeight.w700)),
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  // ------------------------------------------------------------ ขวา
  /// footer = ปุ่มท้าย panel (null = ยืนยันและส่งผู้ป่วยในหน้าคัดกรอง)
  /// extra = เนื้อหาต่อท้ายเหตุผล (หน้าลงทะเบียน: สรุปข้อมูลที่กรอก)
  /// [cardTop] = ระยะการ์ดจากขอบบนแผง (หน้าสรุปใช้ให้เสมอการ์ดฝั่งซ้าย)
  Widget _triEsiPanel(int? sug, List<String> why, int? level,
      {Widget? footer, Widget? extra, double cardTop = 0.0}) {
    final esi = level == null ? null : _Esi.values[level - 1];
    final zone = level == null ? null : _triZoneOf(level);
    final note = _triPick != null
        ? 'เลือกเอง (ระบบแนะนำ ESI ${sug ?? '-'})'
        : sug == null
            ? (_triAct.isEmpty
                ? 'เลือกกิจกรรมที่คาดว่าต้องทำ (ขั้น 3) เพื่อดูระดับแนะนำ'
                : 'กรอกข้อมูลตรงกลางเพื่อดูระดับแนะนำ')
            : 'ระบบแนะนำจากข้อมูลที่กรอก';
    // ข้อเท็จจริงของระดับ (ส่งไปที่ / การตรวจ): ป้ายเล็กบน ค่าหนาล่าง
    Widget fact(IconData ic, String label, String value, {Color? color}) =>
        Padding(
          padding: const EdgeInsets.only(top: 10.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 1.0),
              child: Icon(ic, size: 16.0, color: _ink3),
            ),
            const SizedBox(width: 6.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: _t(11.0, color: _ink3, weight: FontWeight.w500)),
                    Text(value,
                        style: _t(14.0,
                            color: color ?? _inkTitle,
                            weight: FontWeight.w700)),
                  ]),
            ),
          ]),
        );
    return Container(
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(20.0),
      ),
      padding: const EdgeInsets.all(14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // การ์ดพระเอก "สายรัดข้อมือ" (ผู้ใช้เลือกแนวนี้ 2026-11-26):
          // แขน 3D ใหญ่ชิดขวา (ล้นขอบแล้วถูกตัดตามมุมการ์ด ปลายนิ้วจางขึ้นด้านบน)
          // ซ้าย = ระดับ ESI ตัวใหญ่ + เหตุผล + ส่งไปที่/การตรวจ · ล่าง = แถบเลือกระดับ วางหน้าท่อนแขน
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: cardTop),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                // ขอบวาดทับแขน 3D (แขนล้นถึงขอบได้โดยไม่บังเส้นขอบ)
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.0),
                  border:
                      Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                ),
                child: Stack(children: [
                  // แสงฟุ้งสีระดับ ESI หลังแขน (ผู้ใช้ 2026-11-27) · radial gradient ไม่ใช้ blur · เปลี่ยนระดับ = สีค่อย ๆ เปลี่ยน
                  if (esi != null)
                    Positioned.fill(
                      child: TweenAnimationBuilder<double>(
                        // ปรากฏ: แสงค่อย ๆ ฟุ้งขึ้น
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOut,
                        builder: (context, glow, _) =>
                            TweenAnimationBuilder<Color?>(
                          tween: ColorTween(end: esi.color),
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOut,
                          builder: (context, c, _) {
                            final k = c ?? esi.color;
                            return Stack(children: [
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      // gentle (ผู้ใช้ 2026-11-27): จางกว่าเดิม แผ่กว้าง ขอบนุ่ม
                                      center: const Alignment(0.6, -0.05),
                                      radius: 1.2,
                                      colors: [
                                        k.withValues(alpha: 0.13 * glow),
                                        k.withValues(alpha: 0.05 * glow),
                                        k.withValues(alpha: 0.0 * glow),
                                      ],
                                      stops: const [0.0, 0.55, 1.0],
                                    ),
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      center: const Alignment(-0.9, 1.05),
                                      radius: 0.9,
                                      colors: [
                                        k.withValues(alpha: 0.05 * glow),
                                        k.withValues(alpha: 0.0 * glow),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ]);
                          },
                        ),
                      ),
                    ),
                  if (level != null)
                    Positioned(
                      top: 0.0,
                      bottom: _esiArmBox.$3,
                      right: _esiArmBox.$1,
                      width: _esiArmBox.$2,
                      child: ErEsiGauge3D(level: level, pose: _esiArmPose),
                    ),
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 12.0, 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: FractionallySizedBox(
                              widthFactor: level == null ? 1.0 : 0.56,
                              alignment: Alignment.topLeft,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (level == null) ...[
                                    const Icon(Icons.speed_rounded,
                                        size: 30.0, color: _g5),
                                    const SizedBox(height: 4.0),
                                    Text('ยังไม่มีระดับ',
                                        style: _t(15.0,
                                            color: _inkTitle,
                                            weight: FontWeight.w700)),
                                  ] else
                                    // ป้ายระดับใหญ่ เปลี่ยนแล้วขยายเข้า · ปรากฏครั้งแรก = ลำดับที่ 0 ของเรื่อง
                                    _Appear(
                                      index: 0,
                                      child: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 320),
                                        switchInCurve: Curves.easeOutBack,
                                        transitionBuilder: (c, a) =>
                                            FadeTransition(
                                          opacity: a,
                                          child: ScaleTransition(
                                              scale: Tween(begin: 0.7, end: 1.0)
                                                  .animate(a),
                                              alignment: Alignment.centerLeft,
                                              child: c),
                                        ),
                                        child: Column(
                                            key: ValueKey(level),
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text('ESI $level',
                                                  style: _num(34.0,
                                                      color: esi!.color,
                                                      weight: FontWeight.w800)),
                                              Text(esi.label,
                                                  style: _t(15.0,
                                                      color: _inkTitle,
                                                      weight: FontWeight.w700)),
                                              Text(esi.en,
                                                  style: _t(11.5,
                                                      color: _ink3,
                                                      weight: FontWeight.w500)),
                                            ]),
                                      ),
                                    ),
                                  const SizedBox(height: 8.0),
                                  _Appear(
                                    index: 1,
                                    child: Text(note,
                                        style: _t(11.5,
                                            color: _ink3,
                                            weight: FontWeight.w500)),
                                  ),
                                  const SizedBox(height: 6.0),
                                  Expanded(
                                    child: SingleChildScrollView(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          for (final w in why)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: 6.0),
                                              child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              top: 6.0),
                                                      child: Container(
                                                        width: 6.0,
                                                        height: 6.0,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: (sug ?? 5) <= 2
                                                              ? _red
                                                              : _ink3,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8.0),
                                                    Expanded(
                                                      child: Text(w,
                                                          style: _t(12.5,
                                                              color: _inkTitle,
                                                              weight: FontWeight
                                                                  .w600)),
                                                    ),
                                                  ]),
                                            ),
                                          if (extra != null) ...[
                                            const SizedBox(height: 10.0),
                                            extra,
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (zone != null) ...[
                                    _Appear(
                                        index: 3,
                                        child: fact(Icons.place_outlined,
                                            'ส่งไปที่', zone.$1)),
                                    _Appear(
                                        index: 4,
                                        child: fact(Icons.schedule_rounded,
                                            'การตรวจ', zone.$2,
                                            color: level! <= 2 ? _red : null)),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8.0),
                          // แถบเลือกระดับ (ลาก/แตะ) วางหน้าท่อนแขน · กลับไประดับที่แนะนำ = ยกเลิกการเลือกเอง
                          _Appear(
                            index: 5,
                            child: _esiSlider(level, sug, (l) {
                              HapticFeedback.selectionClick();
                              setState(() => _triPick = l == sug ? null : l);
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 12.0),
          // NEWS ประกอบการตัดสิน (≥ 4 รายงานแพทย์)
          if (_triNews() case (final n, _))
            Container(
              margin: const EdgeInsets.only(bottom: 12.0),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              decoration: BoxDecoration(
                color: n >= 4 ? _red.withValues(alpha: 0.08) : _panelSoft,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Row(children: [
                Text('NEWS2',
                    style: _t(12.0, color: _ink2, weight: FontWeight.w600)),
                const SizedBox(width: 8.0),
                Text('$n',
                    style: _num(18.0,
                        color: n >= 4 ? _red : _inkTitle,
                        weight: FontWeight.w800)),
                const Spacer(),
                Text(n >= 4 ? 'รายงานแพทย์' : (_triNewsRisk()?.$1 ?? ''),
                    style: _t(12.0,
                        color: n >= 4 || (_triNewsRisk()?.$3 ?? 0) >= 1
                            ? _red
                            : _ink3,
                        weight: FontWeight.w600)),
              ]),
            ),
          _triDoctorPick(),
          footer ??
              _navBtn('ส่งตรวจ', Icons.check_rounded,
                  level == null ? null : () => _triSend(level)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------- ภาพประกอบ GCS
/// แถบคะแนน GCS 3–15: ช่วงรุนแรง/ปานกลาง/เล็กน้อย + จุดตำแหน่งคะแนน
class _GcsBarPainter extends CustomPainter {
  _GcsBarPainter(this.sum);
  final int? sum;

  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2;
    double x(num v) => (v - 3) / 12 * s.width;
    final p = Paint()
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;
    for (final (a, b, col) in [
      (3, 8, _red.withValues(alpha: 0.35)),
      (9, 12, const Color(0xFFDC8610).withValues(alpha: 0.35)),
      (13, 15, const Color(0xFFB0B5BB)),
    ]) {
      p.color = col;
      c.drawLine(
          Offset(x(a) + 3, y), Offset(x(b) - 3 + (b == 15 ? 0 : 3), y), p);
    }
    if (sum != null) {
      final col = sum! <= 8
          ? _red
          : sum! <= 12
              ? const Color(0xFFDC8610)
              : _inkTitle;
      c.drawCircle(Offset(x(sum!), y), 6.0, Paint()..color = _panel);
      c.drawCircle(Offset(x(sum!), y), 4.5, Paint()..color = col);
    }
  }

  @override
  bool shouldRepaint(_GcsBarPainter o) => o.sum != sum;
}

/// ภาพของแต่ละตัวเลือก (flat pictogram): E = ตา · V = กล่องคำพูด · M = ท่าร่างกาย
/// พื้นวงกลมอ่อน ลายเส้นหนาปลายมน เติมสี ตัวกระตุ้น (เสียง/เจ็บ) เป็นป้ายมุม
class _GcsPicPainter extends CustomPainter {
  _GcsPicPainter(this.kind, this.i, this.on);
  final String kind;
  final int i;
  final bool on;

  Color get _ink => on ? _blue : const Color(0xFF3C4650);

  @override
  void paint(Canvas c, Size s) {
    // ภาพเต็มการ์ด: วางครึ่งล่าง เว้นมุมบนซ้ายให้ตัวเลข/คำอธิบาย
    // V M: แถบพื้นอ่อนครึ่งล่างแบบเดียวกับผิวของ E · ภาพอยู่ในแถบ
    final band = Rect.fromLTRB(0, s.height * 0.42, s.width, s.height);
    // Vb = ชั้นกล่องคำพูดอย่างเดียว วางทับภาพหน้าจากหุ่น 3D (ไม่ทาพื้น)
    if (kind != 'Vb')
      c.drawRect(
          band,
          Paint()
            ..color = on ? const Color(0xFFD2E3FC) : const Color(0xFFE9EDF1));
    var r = math.min(s.width * 0.4, s.height * 0.26);
    var ctr = Offset(s.width / 2, s.height * 0.72);
    // ชั้นกล่องคำพูด: ภาพหน้าเต็มการ์ดแล้ว ปากอยู่ราวกลางการ์ด
    if (kind == 'Vb') ctr = Offset(s.width / 2, s.height * 0.6);
    if (kind == 'E') {
      // ตา: ระยะใกล้มุม 3/4 ผิวเต็มความกว้างครึ่งล่างของการ์ด ดั้งจมูกด้านซ้าย
      // (ครึ่งบนเป็นพื้นการ์ดเรียบ ให้ตัวเลข/คำอธิบายอ่านง่าย)
      final bg = Rect.fromLTRB(0, s.height * 0.42, s.width, s.height);
      c.save();
      c.clipRect(bg);
      c.drawRect(
          bg,
          Paint()
            ..shader = LinearGradient(colors: [
              const Color(0xFFD9A587),
              const Color(0xFFF0CDB5),
              const Color(0xFFF4D6C2),
            ], stops: const [
              0.0,
              0.35,
              1.0
            ]).createShader(bg));
      if (on) c.drawRect(bg, Paint()..color = _blue.withValues(alpha: 0.10));
      r = math.min(s.width * 0.44, s.height * 0.36);
      ctr = Offset(s.width * 0.56, s.height * 0.76);
    }
    c.save();
    c.translate(ctr.dx, ctr.dy);
    c.scale(r / 30.0); // วาดในกรอบ -30..30
    switch (kind) {
      case 'E':
        _eye(c);
      case 'V' || 'Vb':
        _talk(c);
      default:
        // M ใช้ภาพเรนเดอร์จากหุ่น 3D (assets/images/er_gcs_m*.png) วาดแค่แถบพื้น
        break;
    }
    c.restore();
    if (kind == 'E') c.restore();
  }

  Paint _stroke(double w, [Color? col]) => Paint()
    ..color = col ?? _ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill(Color col) => Paint()..color = col;

  // ---- E: ตาระยะใกล้มุม 3/4 (หัวตาชิดดั้งจมูกด้านซ้าย หางตาด้านขวา)
  void _eye(Canvas c) {
    const shadow = Color(0x55A0634A);
    // ดั้งจมูก + ปลายจมูก (โปรไฟล์ด้านซ้าย)
    c.drawPath(
        Path()
          ..moveTo(-24, -34)
          ..quadraticBezierTo(-22, -6, -34, 16),
        Paint()
          ..color = shadow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round);
    c.drawPath(
        Path()
          ..moveTo(-40, 14)
          ..quadraticBezierTo(-30, 22, -22, 18),
        Paint()
          ..color = shadow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round);
    // คิ้วโค้ง หนาที่หัวคิ้ว
    c.drawPath(
        Path()
          ..moveTo(-14, -20)
          ..quadraticBezierTo(4, -29, 26, -19)
          ..quadraticBezierTo(5, -25, -14, -17)
          ..close(),
        Paint()..color = const Color(0xFF4A3426));
    if (i == 4) {
      // ตาบวมปิด: เปลือกตาบวมนูนช้ำ
      c.drawOval(
          Rect.fromCenter(center: const Offset(5, 0), width: 40, height: 22),
          Paint()..color = const Color(0xFFC07F96));
      c.drawOval(
          Rect.fromCenter(center: const Offset(4, -2), width: 30, height: 13),
          Paint()..color = const Color(0xFFDCA0B3));
      c.drawPath(
          Path()
            ..moveTo(-12, 6)
            ..quadraticBezierTo(5, 11, 22, 5),
          _stroke(2.2, const Color(0xFF7A4A5A)));
      return;
    }
    final open = const [1.0, 0.8, 0.45, 0.0, 0.0][i];
    // รอยพับเปลือกตาบน
    c.drawPath(
        Path()
          ..moveTo(-10, -9)
          ..quadraticBezierTo(6, -17, 22, -8),
        _stroke(1.6, shadow));
    const inner = Offset(-12, 2), outer = Offset(23, -1);
    final h = 10.0 * open;
    final eye = Path()
      ..moveTo(inner.dx, inner.dy)
      ..cubicTo(-6, -h * 1.5, 12, -h * 1.6, outer.dx, outer.dy)
      ..cubicTo(14, h * 1.1, -4, h * 1.2, inner.dx, inner.dy)
      ..close();
    if (open > 0) {
      c.drawPath(eye, Paint()..color = const Color(0xFFF8F3EE));
      c.save();
      c.clipPath(eye);
      // ม่านตาทรงรีตามมุมมอง 3/4
      final ic = const Offset(5, 0);
      final ir = Rect.fromCenter(center: ic, width: 15, height: 18);
      c.drawOval(
          ir,
          Paint()
            ..shader = const RadialGradient(
                    colors: [Color(0xFF9A6B42), Color(0xFF4A2F1C)])
                .createShader(ir));
      c.drawOval(Rect.fromCenter(center: ic, width: 6.5, height: 8),
          Paint()..color = const Color(0xFF0E0806));
      c.drawCircle(const Offset(8, -3), 1.8, Paint()..color = Colors.white);
      // เปลือกตาบนทอดเงา
      c.drawRect(
          Rect.fromLTRB(-14, -16, 26, -h * 0.4),
          Paint()
            ..shader = const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFE3AE90), Color(0x00E3AE90)])
                .createShader(Rect.fromLTRB(-14, -16, 26, -h * 0.4 + 0.1)));
      c.restore();
      c.drawPath(eye, _stroke(1.8, const Color(0xFF4A3426)));
    } else {
      // ปิดตา: เส้นโค้งลง + ขนตาด้านหางตา
      c.drawPath(
          Path()
            ..moveTo(inner.dx, inner.dy)
            ..quadraticBezierTo(6, 9, outer.dx, outer.dy),
          _stroke(2.2, const Color(0xFF4A3426)));
      for (final t in [0.35, 0.55, 0.75, 0.92]) {
        final x = inner.dx + (outer.dx - inner.dx) * t;
        final y = 5.5 - 7 * (t - 0.5) * (t - 0.5) * 4 / 4;
        c.drawLine(Offset(x, y), Offset(x + 2.5, y + 4),
            _stroke(1.6, const Color(0xFF4A3426)));
      }
    }
  }

  // ---- V: หน้าด้านข้าง (หันขวา) ระยะใกล้ + กล่องคำพูดข้างปาก
  void _talk(Canvas c) {
    _bubble(c);
  }

  // กล่องคำพูดข้างปาก: ทรงมนเป็นชิ้นเดียวกับหาง เนื้อหาเป็นคำพูดจริงตามระดับ V
  void _bubble(Canvas c) {
    // กรอบกล่อง (พิกัดภาพ -30..30) หางชี้ลงซ้ายไปที่ปาก
    const l = 4.0, t = -32.0, r = 50.0, b = -6.0, rad = 9.0;
    final shape = Path()
      ..moveTo(l + rad, t)
      ..lineTo(r - rad, t)
      ..arcToPoint(const Offset(r, t + rad), radius: const Radius.circular(rad))
      ..lineTo(r, b - rad)
      ..arcToPoint(const Offset(r - rad, b), radius: const Radius.circular(rad))
      ..lineTo(l + 15, b)
      // หางเรียวโค้งต่อจากขอบล่าง
      ..quadraticBezierTo(l + 9, b + 3, l + 1, b + 8)
      ..quadraticBezierTo(l + 5, b + 2, l + 6, b)
      ..lineTo(l + rad, b)
      ..arcToPoint(const Offset(l, b - rad), radius: const Radius.circular(rad))
      ..lineTo(l, t + rad)
      ..arcToPoint(const Offset(l + rad, t), radius: const Radius.circular(rad))
      ..close();
    final mute = i == 4;
    final fill = on ? const Color(0xFFEAF1FF) : Colors.white;
    // เงานุ่มใต้กล่อง
    c.drawPath(
        shape.shift(const Offset(0, 1.8)),
        Paint()
          ..color =
              const Color(0xFF1F2A37).withValues(alpha: mute ? 0.05 : 0.14)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6));
    c.drawPath(shape, _fill(mute ? fill.withValues(alpha: 0.75) : fill));
    c.drawPath(
        shape,
        _stroke(
            0.9,
            (on ? _blue : const Color(0xFF9AA4B2))
                .withValues(alpha: mute ? 0.5 : 0.7)));
    final ink = on ? _blue : const Color(0xFF2B3440);
    const ctr = Offset((l + r) / 2, (t + b) / 2);
    void say(String txt, double size, {FontWeight w = FontWeight.w700}) {
      final tp = TextPainter(
          text: TextSpan(
              text: txt,
              style: TextStyle(
                  color: ink, fontSize: size, fontWeight: w, height: 1.0)),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr)
        ..layout(maxWidth: r - l - 6);
      tp.paint(c, ctr - Offset(tp.width / 2, tp.height / 2));
    }

    switch (i) {
      case 0: // พูดรู้เรื่อง: ประโยคสมบูรณ์
        say('สบายดี', 10.5);
      case 1: // สับสน
        say('?', 17.0, w: FontWeight.w800);
      case 2: // เป็นคำ ๆ ไม่ต่อกัน
        say('…บ้าน…', 10.0);
      case 3: // ส่งเสียงไม่เป็นคำ: คลื่นเสียงโค้งมน
        final p = Path()..moveTo(l + 9, ctr.dy);
        for (var k = 0; k < 6; k++) {
          p.relativeQuadraticBezierTo(2.8, k.isEven ? -7.0 : 7.0, 5.6, 0);
        }
        c.drawPath(p, _stroke(2.2, ink));
      default: // ไม่ออกเสียง: ลำโพงปิดเสียง
        final g = _stroke(1.8, ink.withValues(alpha: 0.5));
        final sp = Path()
          ..moveTo(ctr.dx - 9, ctr.dy - 3)
          ..lineTo(ctr.dx - 5, ctr.dy - 3)
          ..lineTo(ctr.dx, ctr.dy - 8)
          ..lineTo(ctr.dx, ctr.dy + 8)
          ..lineTo(ctr.dx - 5, ctr.dy + 3)
          ..lineTo(ctr.dx - 9, ctr.dy + 3)
          ..close();
        c.drawPath(sp, g);
        c.drawLine(
            Offset(ctr.dx + 4, ctr.dy - 4), Offset(ctr.dx + 11, ctr.dy + 4), g);
        c.drawLine(
            Offset(ctr.dx + 11, ctr.dy - 4), Offset(ctr.dx + 4, ctr.dy + 4), g);
    }
  }

  @override
  bool shouldRepaint(_GcsPicPainter o) =>
      o.kind != kind || o.i != i || o.on != on;
}

/// เกจ ESI แบบ 3D: เอียงมีมุมมอง (perspective) + ความหนาด้านล่าง + เงาพื้น
/// เปิดหรือเปลี่ยนระดับ = เกจพลิกจากแนวตั้งลงมาเอียง (ครั้งเดียว ไม่วนตลอด)
class _EsiGauge3D extends StatefulWidget {
  const _EsiGauge3D({
    required this.level,
    required this.center,
  })  : width = 180.0,
        mark = null;

  final int level;
  final int? mark;
  final Widget center;
  final double width;

  @override
  State<_EsiGauge3D> createState() => _EsiGauge3DState();
}

class _EsiGauge3DState extends State<_EsiGauge3D>
    with TickerProviderStateMixin {
  // เปิดครั้งแรก: เกจพลิกลงมาเอียง
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..forward();
  // เปลี่ยนระดับ: เกจเด้ง (ยุบแล้วขยาย) + เอียงโยกเล็กน้อย
  late final AnimationController _p = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 650));

  @override
  void didUpdateWidget(_EsiGauge3D old) {
    super.didUpdateWidget(old);
    if (old.level != widget.level) _p.forward(from: 0.0);
  }

  @override
  void dispose() {
    _c.dispose();
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = _Esi.values[widget.level - 1].color;
    Widget gauge(Widget center) => _EsiGauge(
        level: widget.level,
        mark: widget.mark,
        width: widget.width,
        center: center);
    // สีความหนา/เงาไล่จากระดับเดิมไประดับใหม่
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: target),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, color, _) =>
          Stack(alignment: Alignment.bottomCenter, children: [
        tilted(color ?? target, gauge),
        // ตัวหนังสือกลางเกจตั้งตรง อ่านง่าย · เปลี่ยนระดับ = ป้ายใหม่ขยายเข้า
        Padding(
          padding: const EdgeInsets.only(bottom: 2.0),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: ScaleTransition(
                  scale: Tween(begin: 0.6, end: 1.0).animate(a), child: child),
            ),
            child:
                KeyedSubtree(key: ValueKey(widget.level), child: widget.center),
          ),
        ),
      ]),
    );
  }

  Widget tilted(Color color, Widget Function(Widget) gauge) {
    return AnimatedBuilder(
      animation: Listenable.merge([_c, _p]),
      builder: (context, child) {
        final t = Curves.easeOutBack.transform(_c.value);
        // เด้งตอนเปลี่ยนระดับ: 0 → 1 → 0 แบบหน่วง
        final bump = math.sin(math.pi * _p.value) * (1.0 - _p.value * 0.4);
        // เอียงหน้าเกจไปด้านหลัง 1.1 → 0.62 เรเดียน (perspective แรง: ล่างใหญ่ หัวแคบ) (+ โยกตอนเปลี่ยนระดับ)
        final tilt = 1.1 - 0.48 * t + 0.12 * bump;
        return Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0048)
            ..rotateX(tilt)
            ..scaleByDouble(1.0 + 0.06 * bump, 1.0 + 0.06 * bump, 1.0, 1.0),
          child: child,
        );
      },
      child: Stack(clipBehavior: Clip.none, children: [
        // เงาพื้นนุ่ม ๆ ใต้เกจ (สีตามระดับ)
        Positioned(
          left: widget.width * 0.1,
          right: widget.width * 0.1,
          bottom: -10.0,
          height: 22.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100.0),
              boxShadow: [
                BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 18.0,
                    spreadRadius: -4.0),
              ],
            ),
          ),
        ),
        // ความหนา: เกจสีเข้มซ้อนเลื่อนลงทีละพิกเซล
        for (var k = 6; k >= 1; k--)
          Transform.translate(
            offset: Offset(0.0, k * 1.6),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                  Color.lerp(color, Colors.black, 0.35)!
                      .withValues(alpha: 0.85),
                  BlendMode.srcATop),
              child: gauge(const SizedBox.shrink()),
            ),
          ),
        gauge(const SizedBox.shrink()),
      ]),
    );
  }
}

/// แถบคะแนนความปวด 0–10 แบบหน้าอีโมจิ: แถบเทาอ่อนมีหน้าจาง 6 จุด (0 2 4 6 8 10)
/// วงหน้าสีใหญ่ (ล้นแถบ) เลื่อนไปตามคะแนน · หน้า morph ต่อเนื่อง ยิ้ม → เฉย → ปวด
/// สีไล่ เขียว → เหลือง → น้ำตาล → ส้ม → ม่วง · ลากหรือแตะบนแถบเพื่อเลือก
class _PainFaceSlider extends StatefulWidget {
  const _PainFaceSlider(
      {required this.value,
      required this.onChanged,
      this.quiet = false,
      this.zones = false,
      this.guide});
  final int? value;

  /// มีชื่อระดับใต้ตัวเลข (หน้าคัดกรอง) · false = ตัวเลขอย่างเดียว (แผงแคบ)
  final bool zones;

  /// 1 = นิ้วอยู่บนแถบ · 0 = ปล่อยแล้ว ให้ tooltip วิธีใช้หลบระหว่างเลื่อน ([ErHowToButton])
  final ValueNotifier<int>? guide;

  /// ไม่เล่นเสียงตอนเลื่อน/แตะ (กิจกรรมสังเกตอาการ)
  final bool quiet;
  final ValueChanged<int> onChanged;

  @override
  State<_PainFaceSlider> createState() => _PainFaceSliderState();
}

/// ประสิทธิภาพ: ระหว่างลากไม่ setState ทั้งหน้า (แจ้งค่าเมื่อปล่อย/แตะเท่านั้น)
/// วงหน้าอยู่ชั้นของตัวเอง ฟังแค่ ValueNotifier (ตำแหน่งนิ้ว + ทิศหัน) · แถบพื้นหลังนิ่งใน RepaintBoundary
/// ลาก = วงตามนิ้วทันที หน้า morph ตามตำแหน่ง หันตามความเร็วนิ้ว · ปล่อย = เลื่อนเข้าคะแนนใกล้สุดแบบนุ่ม
class _PainFaceSliderState extends State<_PainFaceSlider>
    with SingleTickerProviderStateMixin {
  static const _stops = [
    Color(0xFF8FAA5F), // 0
    Color(0xFFF2B726), // 2.5
    Color(0xFFAD7B55), // 5
    Color(0xFFF08A3A), // 7.5
    Color(0xFFB27CF2), // 10
  ];

  static Color colorAt(double t) {
    final x = (t.clamp(0.0, 1.0)) * (_stops.length - 1);
    final i = x.floor().clamp(0, _stops.length - 2);
    return Color.lerp(_stops[i], _stops[i + 1], x - i)!;
  }

  /// ตำแหน่งวง 0..1 (ทั้งตอนลากและตอนวิ่งเข้าคะแนน) · ทิศหันหน้า −1..1
  final _pos = ValueNotifier<double>(0.0);
  final _turn = ValueNotifier<double>(0.0);

  /// วิ่งเข้าคะแนน / หันกลับกลาง หลังปล่อย
  /// แรงบีบตอนลงจุด 0..1
  final _land = ValueNotifier<double>(0.0);

  // สร้างเมื่อใช้ครั้งแรก · ยังไม่เคยแตะ = ไม่มี (ห้ามสร้างตอน dispose: หา ancestor ไม่ได้แล้ว)
  AnimationController? _settleC;
  AnimationController get _settle => _settleC ??= AnimationController(
      vsync: this, duration: const Duration(milliseconds: 560))
    ..addListener(_tick);
  double _from = 0.0, _to = 0.0, _prevPos = 0.0;
  bool _dragging = false;

  /// ป้ายคะแนนลอยเหนือวงหน้าระหว่างเลื่อน (ผู้ใช้ 2026-12-25) · ปล่อยแล้วค้างครู่หนึ่งให้อ่าน
  final _tag = ValueNotifier<bool>(false);
  Timer? _tagT;

  void _tagFor([int? ms]) {
    _tagT?.cancel();
    _tag.value = true;
    if (ms == null) return;
    _tagT = Timer(Duration(milliseconds: ms), () {
      if (mounted) _tag.value = false;
    });
  }

  int? _step;

  @override
  void initState() {
    super.initState();
    _pos.value = (widget.value ?? 0) / 10.0;
    _step = widget.value;
  }

  @override
  void didUpdateWidget(covariant _PainFaceSlider old) {
    super.didUpdateWidget(old);
    if (!_dragging && widget.value != null && widget.value != _step) {
      _step = widget.value;
      _animTo(widget.value! / 10.0);
    }
  }

  /// ตัวเลข 0–10 และชื่อระดับใต้ตัวเลขของช่วงนั้น ตัวหนังสือล้วน (ผู้ใช้ 2026-12-25: เส้นสี่ท่อน "ไม่เลิศ"
  /// กล่องสี่ช่อง "ผู้ใช้จะงงว่าต้องกดตรงไหน") สิ่งเดียวที่ดูกดได้คือแถบ · ระดับที่อยู่ = เข้ม สีตามหน้าอีโมจิ
  Widget _scaleText(double x0, double x1, bool has) {
    const bands = _TriagePagePart._painBands;
    double x(double v) => x0 + (x1 - x0) * v / 10;
    return SizedBox(
      height: 44.0,
      child: ValueListenableBuilder<double>(
        valueListenable: _pos,
        builder: (context, t, _) {
          final f = t.clamp(0.0, 1.0), on = has ? (f * 10).round() : -1;
          final ink = Color.lerp(colorAt(f), Colors.black, 0.5)!;
          return Stack(clipBehavior: Clip.none, children: [
            for (var i = 0; i <= 10; i++)
              Positioned(
                left: x(i.toDouble()) - 14.0,
                width: 28.0,
                top: 0.0,
                height: 22.0,
                child: Center(
                  child: Text('$i',
                      style: _pt(on == i ? 16.0 : 14.0,
                          color: on == i ? _inkTitle : _ink2,
                          weight: on == i ? FontWeight.w700 : FontWeight.w500)),
                ),
              ),
            for (final b in bands)
              Positioned(
                left: x((b.$1 + b.$2) / 2) - 60.0,
                width: 120.0,
                top: 23.0,
                child: Text(b.$3,
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: _pt(13.0,
                        color: on >= b.$1 && on <= b.$2 ? ink : _ink3,
                        weight: on >= b.$1 && on <= b.$2
                            ? FontWeight.w700
                            : FontWeight.w500)),
              ),
          ]);
        },
      ),
    );
  }

  void _tick() {
    // เข้าคะแนน: ออกตัวนุ่ม เร่ง แล้วเลยเป้านิดดีดกลับ (snap back) ไม่พุ่งทันที
    final e = const _SnapCurve().transform(_settle.value);
    _pos.value = _from + (_to - _from) * e;
    // ตอนถึง: บีบแบนแล้วคืนรูป (squash) ตามแรงดีด
    _land.value = math.sin(_settle.value * math.pi) *
        (1.0 - _settle.value) *
        ((_to - _from).abs() * 10).clamp(0.4, 1.0);
    // หันตามความเร็วของวงจริง (ใช้ได้ทั้งแตะและปล่อยหลังลาก) · หยุด = คืนกลางเอง
    final v = _pos.value - _prevPos;
    _prevPos = _pos.value;
    final want = (v * 30.0).clamp(-1.0, 1.0);
    _turn.value = _settle.value >= 1.0 ? 0.0 : _turn.value * 0.45 + want * 0.55;
  }

  void _animTo(double target) {
    _from = _pos.value;
    _prevPos = _pos.value;
    _to = target;
    // ระยะไกล = นานขึ้น (ไม่พุ่ง) · 0→10 ≈ 0.8 วินาที
    _settle.duration =
        Duration(milliseconds: (380 + 440 * (_to - _from).abs()).round());
    _settle.forward(from: 0.0);
  }

  @override
  void dispose() {
    _tagT?.cancel();
    _tag.dispose();
    _settleC?.dispose();
    _land.dispose();
    _pos.dispose();
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final has = widget.value != null || _dragging;
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      // แถบแคบ (แผงขวา): วงหน้าเล็กลง = ช่วง 0–10 กว้างขึ้น เลขครบทุกตัวไม่ชิดกัน
      final narrow = w < 360.0;
      final knob = narrow ? 44.0 : 60.0, trackH = narrow ? 36.0 : 48.0;
      final face = narrow ? 26.0 : 32.0;
      final x0 = knob / 2, x1 = w - knob / 2;
      double frac(double dx) => ((dx - x0) / (x1 - x0)).clamp(0.0, 1.0);

      void startDrag(double dx) {
        _settle.stop();
        _land.value = 0.0;
        if (!_dragging) setState(() => _dragging = true);
        _tagFor();
        _pos.value = frac(dx);
      }

      void moveDrag(double dx, double delta) {
        _pos.value = frac(dx);
        // ไว: 3 px/เฟรม = หันเต็ม · เฉลี่ยกับค่าก่อนหน้า ไม่สั่น
        // หันตามความเร็วนิ้ว แบบกรองนุ่ม (ไม่สะบัดไปมาตามเฟรม)
        _turn.value =
            _turn.value * 0.75 + (delta / 4.0).clamp(-1.0, 1.0) * 0.25;
        final s = (_pos.value * 10).round();
        if (s != _step) {
          _step = s;
          if (!widget.quiet) ErFeedback.pain(s);
        }
      }

      void endDrag() {
        final s = (_pos.value * 10).round();
        _dragging = false;
        _step = s;
        _animTo(s / 10.0);
        _tagFor(1000);
        widget.onChanged(s);
      }

      // จับหรือแตะได้ทั้งแถบ ตัวเลข และชื่อระดับ
      return Listener(
        onPointerDown: (_) => widget.guide?.value = 1,
        onPointerUp: (_) => widget.guide?.value = 0,
        onPointerCancel: (_) => widget.guide?.value = 0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            final s = (frac(d.localPosition.dx) * 10).round();
            if (!widget.quiet) ErFeedback.pain(s);
            _step = s;
            _animTo(s / 10.0);
            _tagFor(1300);
            widget.onChanged(s);
          },
          onHorizontalDragStart: (d) => startDrag(d.localPosition.dx),
          onHorizontalDragUpdate: (d) =>
              moveDrag(d.localPosition.dx, d.delta.dx),
          onHorizontalDragEnd: (_) => endDrag(),
          onHorizontalDragCancel: endDrag,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: knob + 4.0,
              child: Stack(clipBehavior: Clip.none, children: [
                // แถบ + หน้าจาง: นิ่ง วาดครั้งเดียว
                Positioned.fill(
                  child: RepaintBoundary(
                    child: Stack(clipBehavior: Clip.none, children: [
                      Positioned(
                        left: 0.0,
                        right: 0.0,
                        top: (knob + 4.0 - trackH) / 2,
                        height: trackH,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0xFFF1F2F4),
                            borderRadius:
                                BorderRadius.all(Radius.circular(100.0)),
                          ),
                        ),
                      ),
                      for (var k = 0; k <= 5; k++)
                        Positioned(
                          left: x0 + (x1 - x0) * k / 5 - face / 2,
                          top: (knob + 4.0) / 2 - face / 2,
                          width: face,
                          height: face,
                          child: CustomPaint(
                              painter: _PainFacePainter(
                                  k / 5,
                                  const Color(0x00000000),
                                  const Color(0xFFB4B8BE))),
                        ),
                    ]),
                  ),
                ),
                // วงหน้า: ชั้นแยก ฟังแค่ตำแหน่ง/ทิศหัน
                if (has)
                  ValueListenableBuilder<double>(
                    valueListenable: _pos,
                    builder: (context, t, child) => Positioned(
                      left: x0 + (x1 - x0) * t.clamp(-0.03, 1.03) - knob / 2,
                      top: 2.0,
                      width: knob,
                      height: knob,
                      child: child!,
                    ),
                    // ปรากฏครั้งแรก: โผล่จากเล็กแบบสปริง
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      builder: (context, a, child) =>
                          Transform.scale(scale: a, child: child),
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: Listenable.merge([_pos, _turn, _land]),
                          builder: (context, _) {
                            final t = _pos.value.clamp(0.0, 1.0);
                            final c = colorAt(t);
                            final sq = _land.value;
                            return Transform(
                                alignment: Alignment.bottomCenter,
                                transform: Matrix4.diagonal3Values(
                                    1.0 + 0.12 * sq, 1.0 - 0.10 * sq, 1.0),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: c,
                                    boxShadow: [
                                      BoxShadow(
                                          color: c.withValues(alpha: 0.35),
                                          blurRadius: 12.0,
                                          offset: const Offset(0.0, 4.0)),
                                    ],
                                  ),
                                  child: _PainFaceIdle(
                                      t: t,
                                      ink: Color.lerp(c, Colors.black, 0.55)!,
                                      turn: _turn.value),
                                ));
                          },
                        ),
                      ),
                    ),
                  ),
                if (has)
                  ValueListenableBuilder<double>(
                    valueListenable: _pos,
                    builder: (context, v, _) {
                      final f = v.clamp(0.0, 1.0);
                      return Positioned(
                        left: x0 + (x1 - x0) * f - 40.0,
                        width: 80.0,
                        top: -44.0,
                        height: 44.0,
                        child: IgnorePointer(
                          child: ValueListenableBuilder<bool>(
                            valueListenable: _tag,
                            // โผล่และหุบที่ปลายลูกศร เหมือนงอกจากวงหน้า
                            builder: (_, on, c) => AnimatedOpacity(
                              opacity: on ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 120),
                              child: AnimatedScale(
                                scale: on ? 1.0 : 0.5,
                                alignment: Alignment.bottomCenter,
                                duration:
                                    Duration(milliseconds: on ? 220 : 140),
                                curve: on ? Curves.easeOutBack : Curves.easeIn,
                                child: c,
                              ),
                            ),
                            child: Center(
                              child: CustomPaint(
                                painter: _ScoreDropPainter(colorAt(f)),
                                child: SizedBox(
                                  width: 48.0,
                                  height: 44.0,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 8.0),
                                    child: _RollNumber((f * 10).round(),
                                        style: _pt(24.0,
                                            color: Colors.white,
                                            weight: FontWeight.w700)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ]),
            ),
            SizedBox(height: widget.zones ? 6.0 : 4.0),
            if (widget.zones)
              _scaleText(x0, x1, has)
            else
              // ตัวเลข 0–10 ใต้แถบ (ตัวที่ใกล้วงที่สุดหนา)
              SizedBox(
                height: 18.0,
                child: ValueListenableBuilder<double>(
                  valueListenable: _pos,
                  builder: (context, t, _) {
                    final on = has ? (t * 10).round() : -1;
                    return Stack(children: [
                      for (var i = 0; i <= 10; i++)
                        Positioned(
                          left: x0 + (x1 - x0) * i / 10 - 12.0,
                          width: 24.0,
                          child: Text('$i',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontFamily: _fontFam,
                                  fontFamilyFallback: _fontFb,
                                  fontSize: (narrow ? 12.0 : 12.5) * _txtScale,
                                  color: on == i ? _inkTitle : _ink3,
                                  fontWeight: on == i
                                      ? FontWeight.w700
                                      : FontWeight.w500)),
                        ),
                    ]);
                  },
                ),
              ),
          ]),
        ),
      );
    });
  }
}

/// ภาพสาธิตใน tooltip วิธีใช้ของแถบความเจ็บปวด ([ErHowToButton]) · [t] = 0–1 หนึ่งรอบ
/// จับที่ 0 → ลากไป 7 หยุด → ลากกลับมา 3 หยุด → ปล่อย → กลับที่เดิม · วาดด้วยหน้าและสีชุดเดียวกับแถบจริง
double _painDemoEase(double t, double a, double b) =>
    Curves.easeInOutSine.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

double _painDemoPath(double t) => t < 0.46
    ? 0.7 * _painDemoEase(t, 0.14, 0.44)
    : t < 0.80
        ? 0.7 - 0.4 * _painDemoEase(t, 0.54, 0.76)
        : 0.3 - 0.3 * _painDemoEase(t, 0.90, 1.0);

Widget _painDemo(double t) {
  const w = 216.0, h = 56.0, knob = 36.0, face = 17.0, cy = 25.0;
  final v = _painDemoPath(t);
  final c = _PainFaceSliderState.colorAt(v);
  final a = _painDemoEase(t, 0.0, 0.08) * (1.0 - _painDemoEase(t, 0.84, 0.92));
  double x(double f) => 6.0 + knob / 2 + (w - 12.0 - knob) * f;
  return SizedBox(
    width: w,
    height: h,
    child: Stack(clipBehavior: Clip.none, children: [
      Positioned(
        left: 6.0,
        right: 6.0,
        top: cy - 12.0,
        height: 24.0,
        child: const DecoratedBox(
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.all(Radius.circular(100.0))),
        ),
      ),
      for (var k = 0; k <= 5; k++)
        Positioned(
          left: x(k / 5) - face / 2,
          top: cy - face / 2,
          width: face,
          height: face,
          child: CustomPaint(
              painter: _PainFacePainter(
                  k / 5, const Color(0x00000000), const Color(0xFFB4B8BE))),
        ),
      Positioned(
        left: x(v) - knob / 2,
        top: cy - knob / 2,
        width: knob,
        height: knob,
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: c),
          child: CustomPaint(
              painter: _PainFacePainter(v, const Color(0x00000000),
                  Color.lerp(c, Colors.black, 0.55)!,
                  sphere: true)),
        ),
      ),
      Positioned(
        left: x(v) + 3.0,
        top: cy + 5.0,
        child: Opacity(
          opacity: a,
          child: const Icon(Icons.touch_app_rounded,
              size: 28.0,
              color: _blue,
              shadows: [Shadow(color: Colors.white, blurRadius: 4.0)]),
        ),
      ),
    ]),
  );
}

/// พื้นป้ายคะแนนเหนือวงหน้า สีเดียวกับหน้าอีโมจิ ลูกศรชี้ลง
class _ScoreDropPainter extends CustomPainter {
  const _ScoreDropPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const tail = 7.0;
    final b = size.height - tail - 1.0, x = size.width / 2;
    final path = Path.combine(
        PathOperation.union,
        Path()
          ..addRRect(RRect.fromLTRBR(
              0.0, 0.0, size.width, b, const Radius.circular(14.0))),
        Path()
          ..moveTo(x - 8.0, b - 1.0)
          ..lineTo(x + 8.0, b - 1.0)
          ..lineTo(x + 1.5, b + tail - 1.5)
          ..quadraticBezierTo(x, b + tail, x - 1.5, b + tail - 1.5)
          ..close());
    canvas..drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ScoreDropPainter old) => old.color != color;
}

/// ตัวเลขวิ่งแบบมิเตอร์: เลขเดิมเลื่อนออก เลขใหม่เลื่อนเข้า ขึ้นเมื่อเพิ่ม ลงเมื่อลด
/// เลื่อนเร็วข้ามหลายขั้น = วิ่งผ่านเลขระหว่างทางไม่กระโดด
class _RollNumber extends StatelessWidget {
  const _RollNumber(this.value, {required this.style});
  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value.toDouble()),
        duration: Duration(
            milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 200),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => LayoutBuilder(builder: (_, box) {
          final h = box.maxHeight, lo = v.floor(), f = v - lo;
          Widget digit(int n, double dy, double a) => Positioned(
                left: 0.0,
                right: 0.0,
                top: dy,
                height: h,
                child: Opacity(
                    opacity: a.clamp(0.0, 1.0),
                    child: Center(child: Text('$n', style: style))),
              );
          return ClipRect(
            child: Stack(children: [
              digit(lo, -f * h, 1.0 - f * 1.2),
              if (f > 0.001) digit(lo + 1, (1.0 - f) * h, f * 1.2),
            ]),
          );
        }),
      );
}

/// หน้าอีโมจิ morph ต่อเนื่องตาม t (0 ไม่ปวด … 1 ปวดมากที่สุด)
/// ทุกหน้าใช้รูปร่างชุดเดียวกัน (ตา/ปาก = รูปเลนส์จากเส้นโค้งบน-ล่าง) แล้วไล่ค่าระหว่างหน้าหลัก 5 หน้า
/// ตาและปากจึงค่อย ๆ เปลี่ยนรูปไม่กระโดด (ไม่มีการจางสลับรูป)
class _PainFacePainter extends CustomPainter {
  const _PainFacePainter(this.t, this.bg, this.ink,
      {this.turn = 0.0,
      this.sphere = false,
      this.blink = 0.0,
      this.lift = 0.0});

  /// กะพริบตา 0 (ลืม) … 1 (ปิดสนิท) · lift = ยกมุมปากเพิ่ม (หน่วยรัศมี)
  final double blink;
  final double lift;
  final double t;
  final Color bg;
  final Color ink;

  /// หันหน้า −1 (ซ้าย) … 1 (ขวา): ตา/ปากเลื่อนไปทางขอบวงและบีบแคบ (เหมือนหมุนบนลูกบอล)
  final double turn;

  /// แรเงาทรงกลม (แสงขาวมุมบนซ้าย + เงาขอบล่างขวา)
  final bool sphere;

  // หน้าหลัก (หน่วย = รัศมี): ตา (ปลายตา y, โค้งบน, โค้งล่าง) · ปาก (ครึ่งกว้าง, มุมปาก y, โค้งบน, โค้งล่าง)
  // ค่าบวก = ลง · โค้งบน = โค้งล่าง → เส้น · ต่างกัน → เลนส์ทึบ (ตาลืม/ปากอ้า)
  static const _keys = <List<double>>[
    // 0 ยิ้มกว้าง ตาหยี ^ ^ ปากเส้นโค้งยิ้ม (ไม่อ้า)
    [-0.12, -0.30, -0.30, 0.38, -0.06, 0.12, 0.12],
    // 2.5 ยิ้ม ตาจุด
    [-0.16, -0.30, -0.02, 0.30, -0.03, 0.08, 0.08],
    // 5 เฉย ตาจุด ปากตรง
    [-0.16, -0.30, -0.02, 0.24, 0.00, 0.00, 0.00],
    // 7.5 เศร้า ตาจุดเล็ก ปากคว่ำ
    [-0.16, -0.24, -0.06, 0.28, 0.05, -0.04, -0.04],
    // 10 ปวดมาก ตาปิดคว่ำ ปากเส้นโค้งคว่ำ (ไม่อ้า)
    [-0.18, -0.08, -0.08, 0.34, 0.08, -0.08, -0.08],
  ];

  static List<double> _at(double t) {
    final x = t.clamp(0.0, 1.0) * (_keys.length - 1);
    final i = x.floor().clamp(0, _keys.length - 2);
    // smoothstep ระหว่างหน้าหลัก: เข้า/ออกแต่ละหน้านุ่ม
    final f = x - i;
    final e = f * f * (3 - 2 * f);
    return [
      for (var k = 0; k < _keys[i].length; k++)
        _keys[i][k] + (_keys[i + 1][k] - _keys[i][k]) * e
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final rc = Offset(r, r);
    if (sphere) {
      final rect = Rect.fromCircle(center: rc, radius: r);
      canvas.drawCircle(
          rc,
          r,
          Paint()
            ..shader = RadialGradient(
              center: Alignment(-0.35 - 0.3 * turn, -0.45),
              radius: 1.0,
              colors: [
                Colors.white.withValues(alpha: 0.32),
                Colors.white.withValues(alpha: 0.0),
                Colors.black.withValues(alpha: 0.16),
              ],
              stops: const [0.0, 0.55, 1.0],
            ).createShader(rect));
    }
    final v = _at(t);
    final (eyeY, eyeTop, eyeBot) = (v[0], v[1], v[2]);
    final (mw, mCorner, mTop, mBot) = (v[3], v[4], v[5], v[6]);
    final fill = Paint()
      ..color = ink
      ..style = PaintingStyle.fill;
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // หมุนบนทรงกลม: ย้ายกึ่งกลางหน้าไปตามทิศ แล้วบีบแนวนอน (cos ของมุมหมุน)
    final ang = turn * 0.95;
    canvas.save();
    if (sphere) {
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: rc, radius: r)));
    }
    canvas.translate(rc.dx + math.sin(ang) * r * 0.62, rc.dy);
    canvas.scale(math.cos(ang), 1.0);

    // เลนส์: ปลายซ้าย-ขวา + โค้งบน/ล่าง (ควบคุมแบบ quadratic: ยอดโค้ง = 2 × control − ปลาย)
    void lens(double cx, double halfW, double endY, double top, double bot) {
      final a = Offset((cx - halfW) * r, endY * r);
      final b = Offset((cx + halfW) * r, endY * r);
      final ct = Offset(cx * r, (2 * top - endY) * r);
      final cb = Offset(cx * r, (2 * bot - endY) * r);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(ct.dx, ct.dy, b.dx, b.dy)
        ..quadraticBezierTo(cb.dx, cb.dy, a.dx, a.dy)
        ..close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, line);
    }

    // ตา: ครึ่งกว้างเล็กลงเมื่อเป็นจุด (เลนส์สูง) ใหญ่ขึ้นเมื่อเป็นเส้นโค้ง
    // กะพริบ: โค้งบน-ล่างของตาเข้าหากันที่ระดับปลายตา
    final bt = eyeTop + (eyeY - eyeTop) * blink;
    final bb = eyeBot + (eyeY - eyeBot) * blink;
    final eyeOpen = (bb - bt).abs().clamp(0.0, 0.3) / 0.3;
    final ew = 0.15 - 0.07 * eyeOpen;
    for (final sx in const [-0.36, 0.36]) {
      lens(sx, ew, eyeY, bt, bb);
    }
    // ปาก (lift = มุมปากขยับเล็กน้อยตอน idle)
    lens(0.0, mw, 0.30 + mCorner - lift, 0.30 + mTop, 0.30 + mBot);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PainFacePainter o) =>
      o.t != t ||
      o.ink != ink ||
      o.bg != bg ||
      o.turn != turn ||
      o.blink != blink ||
      o.lift != lift;
}

/// idle ของวงหน้า ตามระดับ: ยิ้ม (0–3) = เด้งขึ้นลงเบา + มุมปากยก · เฉย (4–6) = กะพริบตา
/// ปวด (7–10) = สั่นซ้ายขวาถี่ + หรี่ตา · ทุกระดับกะพริบตาเป็นระยะ
class _PainFaceIdle extends StatefulWidget {
  const _PainFaceIdle({required this.t, required this.ink, required this.turn});
  final double t;
  final Color ink;
  final double turn;
  @override
  State<_PainFaceIdle> createState() => _PainFaceIdleState();
}

class _PainFaceIdleState extends State<_PainFaceIdle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3200))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final ph = _c.value;
          final t = widget.t;
          final happy = (1.0 - t / 0.35).clamp(0.0, 1.0);
          final pain = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
          // กะพริบ 1 ครั้งต่อรอบ (ช่วง 0.86–0.94) · ปวดหรี่ตาค้างบางส่วน
          final bp = ((ph - 0.86) / 0.08).clamp(0.0, 1.0);
          final blink = math.max(math.sin(bp * math.pi), 0.25 * pain);
          final wave = math.sin(ph * 2 * math.pi * 2);
          final shake = math.sin(ph * 2 * math.pi * 14) * 1.6 * pain;
          return Transform.translate(
            offset: Offset(shake, -2.0 * happy * wave.abs()),
            child: CustomPaint(
              painter: _PainFacePainter(t, const Color(0x00000000), widget.ink,
                  turn: widget.turn,
                  sphere: true,
                  blink: blink,
                  lift: 0.04 * happy * wave.abs()),
            ),
          );
        },
      );
}

/// แถบเลือกระดับ ESI 1–5 ใช้ภาษาเดียวกับ [_PainFaceSlider] (ผู้ใช้ 2026-11-26 "ไปดู slider ที่อื่นมาใช้สิ"):
/// แถบเทาอ่อน + เลขจางทุกขั้น · วงสีระดับ ESI (ล้นแถบ) มีเลขระดับ เลื่อนตามค่า สีไล่ระหว่างระดับตอนลาก
/// ลากหรือแตะบนแถบ · ปล่อยแล้วเข้าขั้นใกล้สุดด้วย [_SnapCurve] + ยุบตอนลงจุด · คำว่า "แนะนำ" ใต้ระดับที่ระบบแนะนำ
class _EsiLevelSlider extends StatefulWidget {
  const _EsiLevelSlider(
      {required this.value, required this.suggested, required this.onChanged});

  /// ระดับปัจจุบัน 1–5 (null = ยังไม่มีทั้งค่าที่เลือกและค่าแนะนำ → ไม่มีวง)
  final int? value;
  final int? suggested;
  final ValueChanged<int> onChanged;

  @override
  State<_EsiLevelSlider> createState() => _EsiLevelSliderState();
}

class _EsiLevelSliderState extends State<_EsiLevelSlider>
    with SingleTickerProviderStateMixin {
  static double _tOf(int l) => (l - 1) / 4.0;
  static int _lvOf(double t) => (t.clamp(0.0, 1.0) * 4).round() + 1;

  /// สีระหว่างขั้น = ไล่สีระดับข้างเคียง (ตอนลาก/วิ่ง)
  static Color colorAt(double t) {
    final x = t.clamp(0.0, 1.0) * 4;
    final i = x.floor().clamp(0, 3);
    return Color.lerp(_Esi.values[i].color, _Esi.values[i + 1].color, x - i)!;
  }

  final _pos = ValueNotifier<double>(0.5);
  final _land = ValueNotifier<double>(0.0);
  AnimationController? _settleC;
  AnimationController get _settle => _settleC ??= AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520))
    ..addListener(_tick);
  double _from = 0.0, _to = 0.0;
  bool _dragging = false;
  int? _step;

  @override
  void initState() {
    super.initState();
    _step = widget.value;
    _pos.value = _tOf(widget.value ?? 3);
  }

  @override
  void didUpdateWidget(covariant _EsiLevelSlider old) {
    super.didUpdateWidget(old);
    if (!_dragging && widget.value != null && widget.value != _step) {
      _step = widget.value;
      _animTo(_tOf(widget.value!));
    }
  }

  void _tick() {
    final e = const _SnapCurve().transform(_settle.value);
    _pos.value = _from + (_to - _from) * e;
    _land.value = math.sin(_settle.value * math.pi) *
        (1.0 - _settle.value) *
        ((_to - _from).abs() * 4).clamp(0.4, 1.0);
  }

  void _animTo(double t) {
    _from = _pos.value;
    _to = t;
    _settle.duration =
        Duration(milliseconds: (380 + 440 * (_to - _from).abs()).round());
    _settle.forward(from: 0.0);
  }

  void _commit(int l) {
    _step = l;
    _animTo(_tOf(l));
    widget.onChanged(l);
  }

  @override
  void dispose() {
    _settleC?.dispose();
    _land.dispose();
    _pos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final has = widget.value != null || _dragging;
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      // แผงขวาแคบ: วง/แถบเล็กลงแบบแถบคะแนนปวด
      final narrow = w < 360.0;
      final knob = narrow ? 44.0 : 60.0, trackH = narrow ? 36.0 : 48.0;
      final x0 = knob / 2, x1 = w - knob / 2;
      double frac(double dx) => ((dx - x0) / (x1 - x0)).clamp(0.0, 1.0);
      TextStyle num(double size, Color c, FontWeight fw) => TextStyle(
          fontFamily: _fontFam,
          fontFamilyFallback: _fontFb,
          fontSize: size * _txtScale,
          height: 1.0,
          color: c,
          fontWeight: fw);

      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            HapticFeedback.selectionClick();
            _commit(_lvOf(frac(d.localPosition.dx)));
          },
          onHorizontalDragStart: (d) {
            _settle.stop();
            _land.value = 0.0;
            if (!_dragging) setState(() => _dragging = true);
            _pos.value = frac(d.localPosition.dx);
          },
          onHorizontalDragUpdate: (d) {
            _pos.value = frac(d.localPosition.dx);
            final l = _lvOf(_pos.value);
            if (l != _step) {
              _step = l;
              HapticFeedback.selectionClick();
            }
          },
          onHorizontalDragEnd: (_) {
            _dragging = false;
            _commit(_lvOf(_pos.value));
          },
          onHorizontalDragCancel: () {
            _dragging = false;
            _commit(_lvOf(_pos.value));
          },
          child: SizedBox(
            height: knob + 4.0,
            child: Stack(clipBehavior: Clip.none, children: [
              // แถบ + เลขจาง: นิ่ง วาดครั้งเดียว
              Positioned.fill(
                child: RepaintBoundary(
                  child: Stack(clipBehavior: Clip.none, children: [
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      top: (knob + 4.0 - trackH) / 2,
                      height: trackH,
                      // แถบขาว + ขอบเทาบาง: เด่นบนพื้นการ์ดที่มีแสงสีระดับ (ผู้ใช้ 2026-11-27 "สีมันกลืน")
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              const BorderRadius.all(Radius.circular(100.0)),
                          border: Border.all(
                              color: const Color(0xFFDADCE0), width: 1.0),
                        ),
                      ),
                    ),
                    for (var l = 1; l <= 5; l++)
                      Positioned(
                        left: x0 + (x1 - x0) * _tOf(l) - 14.0,
                        width: 28.0,
                        top: 0.0,
                        bottom: 0.0,
                        child: Center(
                          child: Text('$l',
                              style: num(narrow ? 14.0 : 16.0, _ink3,
                                  FontWeight.w600)),
                        ),
                      ),
                  ]),
                ),
              ),
              // วงสีระดับ: ชั้นแยก ฟังแค่ตำแหน่ง
              if (has)
                ValueListenableBuilder<double>(
                  valueListenable: _pos,
                  builder: (context, t, child) => Positioned(
                    left: x0 + (x1 - x0) * t.clamp(-0.03, 1.03) - knob / 2,
                    top: 2.0,
                    width: knob,
                    height: knob,
                    child: child!,
                  ),
                  // ปรากฏครั้งแรก: โผล่จากเล็กแบบสปริง
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutBack,
                    builder: (context, a, child) =>
                        Transform.scale(scale: a, child: child),
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_pos, _land]),
                        builder: (context, _) {
                          final t = _pos.value.clamp(0.0, 1.0);
                          final c = colorAt(t);
                          final sq = _land.value;
                          return Transform(
                            alignment: Alignment.bottomCenter,
                            transform: Matrix4.diagonal3Values(
                                1.0 + 0.12 * sq, 1.0 - 0.10 * sq, 1.0),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: c,
                                boxShadow: [
                                  BoxShadow(
                                      color: c.withValues(alpha: 0.35),
                                      blurRadius: 12.0,
                                      offset: const Offset(0.0, 4.0)),
                                ],
                              ),
                              child: Center(
                                child: Text('${_lvOf(t)}',
                                    style: num(narrow ? 19.0 : 24.0,
                                        Colors.white, FontWeight.w700)),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        // ระดับที่ระบบแนะนำ: คำว่า "แนะนำ" ใต้ขั้นนั้น
        if (widget.suggested != null) ...[
          const SizedBox(height: 4.0),
          SizedBox(
            height: 16.0,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned(
                left: x0 + (x1 - x0) * _tOf(widget.suggested!) - 30.0,
                width: 60.0,
                child: Text('แนะนำ',
                    textAlign: TextAlign.center,
                    style: num(11.5, _ink3, FontWeight.w500)),
              ),
            ]),
          ),
        ],
      ]);
    });
  }
}

/// เคิร์ฟเข้าคะแนน: easeInOut เดินทาง (ถึงเลยเป้า 6% ที่ 70%) แล้วหน่วงกลับเข้าที่แบบสปริงเบา
class _SnapCurve extends Curve {
  const _SnapCurve();
  @override
  double transformInternal(double t) {
    const peak = 0.7, over = 0.06;
    if (t < peak) {
      final x = t / peak;
      final e = x < 0.5 ? 4 * x * x * x : 1 - math.pow(-2 * x + 2, 3) / 2;
      return e * (1.0 + over);
    }
    final x = (t - peak) / (1 - peak);
    // หน่วงกลับ 1+over → 1 พร้อมแกว่งเล็กน้อย
    return 1.0 + over * math.cos(x * math.pi * 1.5) * math.exp(-4.0 * x);
  }
}

/// แผ่นที่ลากได้ (แบบแผ่นพิมพ์ลอย _FtSheet): แถบจับบนสุด ลากไปไหนก็ได้
/// ปล่อย = สปริงลงติดขอบล่าง ณ แนวนอนที่ลากไว้ (ไม่ล้นขอบจอ)
class _DockDrag extends StatefulWidget {
  const _DockDrag({required this.child, required this.compact, this.label});
  final Widget child;

  /// หดเป็นแคปซูล (แตะข้างนอก) · แตะแคปซูล = กางกลับ
  final ValueNotifier<bool> compact;
  final String? label;
  @override
  State<_DockDrag> createState() => _DockDragState();
}

class _DockDragState extends State<_DockDrag>
    with SingleTickerProviderStateMixin {
  Offset _d = Offset.zero;
  Animation<Offset>? _a;
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420))
    ..addListener(() {
      final a = _a;
      if (a != null && mounted) setState(() => _d = a.value);
    });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _end() {
    // แนวนอน: จำกัดให้การ์ดอยู่ในจอ · แนวตั้ง: กลับขอบล่าง
    var dx = _d.dx;
    final box = context.findRenderObject();
    if (box is RenderBox && box.attached) {
      final left = box.localToGlobal(Offset.zero).dx - _d.dx;
      final sw = MediaQuery.sizeOf(context).width;
      dx = dx.clamp(8.0 - left, sw - 8.0 - left - box.size.width).toDouble();
    }
    _a = Tween(begin: _d, end: Offset(dx, 0.0))
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack));
    _c.forward(from: 0.0);
  }

  // แคปซูลตอนหด: ชิดล่างกลางแผ่น · แตะ = กางกลับ (แบบแผ่นพิมพ์ลอย)
  Widget _pill() => Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color: _panel,
          elevation: 6.0,
          shadowColor: Colors.black.withValues(alpha: 0.25),
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              widget.compact.value = false;
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 11.0, 12.0, 11.0),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.auto_awesome_rounded,
                    size: 18.0, color: _blue),
                const SizedBox(width: 8.0),
                Text(widget.label ?? 'เปิดต่อ',
                    style: TextStyle(
                        fontFamily: _fontFam,
                        fontFamilyFallback: _fontFb,
                        fontSize: 14.0 * _txtScale,
                        color: _inkTitle,
                        fontWeight: _minW(FontWeight.w600))),
                const SizedBox(width: 4.0),
                const Icon(Icons.keyboard_arrow_up_rounded,
                    size: 20.0, color: _ink2),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: widget.compact,
        builder: (context, c, _) => AnimatedSize(
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeInOutCubicEmphasized,
          alignment: Alignment.bottomCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            layoutBuilder: (cur, prev) => Stack(
                alignment: Alignment.bottomCenter,
                children: [...prev, if (cur != null) cur]),
            child: c
                ? KeyedSubtree(key: const ValueKey('pill'), child: _pill())
                : KeyedSubtree(
                    key: const ValueKey('full'), child: _full(context)),
          ),
        ),
      );

  Widget _full(BuildContext context) => Transform.translate(
        offset: _d,
        child: Stack(children: [
          widget.child,
          // แถบจับ: พื้นที่บนสุดของการ์ด + ขีดเทากลาง
          Positioned(
            left: 0.0,
            right: 0.0,
            top: 0.0,
            height: 22.0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) => _c.stop(),
              onPanUpdate: (u) => setState(() => _d += u.delta),
              onPanEnd: (_) => _end(),
              child: Center(
                child: Container(
                  width: 36.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5D8DD),
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                ),
              ),
            ),
          ),
        ]),
      );
}

/// aura แดงรอบขอบด้านในของแผ่นค่าสัญญาณชีพเมื่อค่าผิดปกติ (subtle)
/// วาดเส้นขอบโค้งซ้อนหลายชั้นที่จางลงเข้าหากลาง (ไม่ใช้ blur) · หายใจช้า ๆ · t = ระดับแดง 0–1
class _VsAlertBlobs extends StatefulWidget {
  const _VsAlertBlobs({required this.t});
  final double t;

  @override
  State<_VsAlertBlobs> createState() => _VsAlertBlobsState();
}

class _VsAlertBlobsState extends State<_VsAlertBlobs>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 6000))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          painter: _VsAuraPainter(_c, widget.t),
          size: Size.infinite,
        ),
      );
}

class _VsAuraPainter extends CustomPainter {
  _VsAuraPainter(this.anim, this.t) : super(repaint: anim);
  final Animation<double> anim;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final v = anim.value;
    // หายใจช้า ๆ (75–100%) + แสงเข้มวิ่งรอบขอบช้า ๆ (SweepGradient หมุน) · เข้า = aura ลามจากขอบเข้ามา
    final breath = 0.75 + 0.25 * (0.5 + 0.5 * math.sin(v * 2 * math.pi));
    // เห็นชัดขึ้นบนจอจริง (Xiaomi สว่าง): ขอบกว้าง ~44 px เข้มขึ้น แต่ยังจางนุ่มเข้าหากลาง
    const step = 2.0;
    final layers = (6 + 16 * t).round();
    final base = 0.40 * t * breath;
    final rect = Offset.zero & size;
    final sweep = SweepGradient(
      colors: const [
        Color(0xFFFFFFFF),
        Color(0x66FFFFFF),
        Color(0x40FFFFFF),
        Color(0x66FFFFFF),
        Color(0xFFFFFFFF),
      ],
      stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
      transform: GradientRotation(v * 2 * math.pi),
    ).createShader(rect);
    canvas.saveLayer(rect, Paint());
    for (var i = 0; i < layers; i++) {
      final inset = 0.8 + i * step;
      final f = 1.0 - i / layers;
      final rr = RRect.fromRectAndRadius(
          rect.deflate(inset), Radius.circular(math.max(0.0, 20.0 - inset)));
      canvas.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = step + 0.2
            ..color = _red.withValues(alpha: base * f * f));
    }
    // คูณด้วยแสงวิ่ง: ช่วงหนึ่งของขอบเข้ม อีกช่วงจางลง (นุ่ม ๆ ไม่มีขอบตัด)
    canvas.drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = sweep);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VsAuraPainter o) => o.t != t;
}

/// ฟอร์มซักประวัติที่ถูกยืมไปวางในหน้าอื่น (การ์ด V/S ในหน้าบันทึกรับคำสั่ง · Observe · ฟอร์มสั่งการรักษา)
/// = ไม่ผูก GlobalKey ของช่อง (ใช้เลื่อนไปช่องในฟอร์มซักประวัติเท่านั้น) · หน้าเหล่านั้นจางสลับหน้า
/// สร้างฟอร์มซ้อนสองชุด key ซ้ำ = จอแดง (ผู้ใช้ 2026-12-16 "ทำไมเป็นอยู่เรื่อยเลย")
/// ระดับบนสุด (ไม่ใช่ฟิลด์ใน State) = hot reload ได้ · ตั้ง/คืนค่ารอบการเรียก _triAssessCards แบบ _qFlat
bool _qNoKeys = false;

/// รูม่านตาในหน้าคัดกรอง: banner ↔ แผงประเมิน เป็นของชิ้นเดียวกัน
///
/// ย่อ = ภาพหุ่นหันข้าง ไฟฉายส่องตา รูม่านตาหดหนึ่งครั้งตอนเลื่อนมาเห็น
/// กาง = แผงขยายพร้อมหน้าหันมาตรง จังหวะเดียวตั้งแต่กด จบใน 350 ms (ผู้ใช้ 2026-12-25)
/// ภาพระหว่างหันเป็นเฟรมที่เรนเดอร์จากฉาก [ErFace3D] ตัวเดียวกัน (assets/images/pupil/)
/// หน้าตรงแล้วฉาก 3D ที่โหลดรอไว้หลังพื้น banner มารับต่อในท่าเดียวกัน
class _PupilPanel extends StatefulWidget {
  const _PupilPanel({
    required this.open,
    required this.onOpen,
    required this.female,
    required this.values,
    required this.focus,
    required this.sliderR,
    required this.sliderL,
    required this.link,
    required this.reactR,
    required this.reactL,
    required this.text,
    required this.number,
  });

  final bool open;
  final ValueChanged<bool> onOpen;
  final bool female;

  /// 'R' 'L' = ขนาด (mm) · 'Rr' 'Lr' = ปฏิกิริยาต่อแสง
  final Map<String, String> values;
  final String? focus;
  final Widget sliderR, sliderL, link, reactR, reactL;

  /// สไตล์ข้อความ / ตัวเลขของหน้า (_t / _num)
  final TextStyle Function(double size, {Color color, FontWeight weight}) text,
      number;

  @override
  State<_PupilPanel> createState() => _PupilPanelState();
}

class _PupilPanelState extends State<_PupilPanel>
    with TickerProviderStateMixin {
  // กาง 0 → 1
  late final AnimationController _c = AnimationController(
      vsync: this,
      value: widget.open ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 350),
      reverseDuration: const Duration(milliseconds: 320))
    ..addStatusListener((_) => _meet());
  // ออกตัวทันทีที่กด แล้วนุ่มตอนจบ · ขาย่อใช้โค้งกลับด้าน (ออกตัวทันทีเหมือนกัน)
  static const Curve _ease = Cubic(0.3, 0.0, 0.15, 1.0);
  late final CurvedAnimation _t =
      CurvedAnimation(parent: _c, curve: _ease, reverseCurve: _ease.flipped);
  // ไฟฉายส่อง → รูม่านตาหด (เล่นครั้งเดียว)
  late final AnimationController _light = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1300));
  ScrollPosition? _pos;
  Timer? _lightT;

  // ฉาก 3D: _warm = มีฉาก (หลังพื้น banner) · _ready = โหลดครบ วาดหน้าตรงแล้ว
  // _veil = พื้นทับฉากไว้ · _reveal = ถอดเฟรมภาพ เห็นฉากจริง
  late bool _warm = widget.open;
  bool _ready = false, _reveal = false, _veil = true, _loaded = false;
  int _run = 0;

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
  void didUpdateWidget(_PupilPanel old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) widget.open ? _expand() : _collapse();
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
    _lightT?.cancel();
    _t.dispose();
    _c.dispose();
    _light.dispose();
    super.dispose();
  }

  /// banner เลื่อนเข้ามาเห็นทั้งใบ = ไฟฉายส่องตาหนึ่งครั้ง
  void _seen() {
    if (!mounted || !_live || _lightT != null || _light.value > 0) return;
    final b = context.findRenderObject();
    if (b is! RenderBox || !b.attached || !b.hasSize) return;
    final y = b.localToGlobal(Offset(0.0, b.size.height / 2)).dy;
    if (y < 120.0 || y > MediaQuery.sizeOf(context).height - 90.0) return;
    _loadTurn();
    if (MediaQuery.disableAnimationsOf(context)) {
      _light.value = 1.0;
      setState(() => _warm = true);
      return;
    }
    _lightT = Timer(const Duration(milliseconds: 380), () {
      if (!mounted) return;
      // โหลดหุ่นหลังไฟส่องจบ ไม่แย่งเครื่องตอนกำลังขยับ
      _light.forward().whenComplete(() {
        if (mounted && !_warm) setState(() => _warm = true);
      });
    });
  }

  /// เฟรมตอนหันหน้า: ถอดรหัสรอไว้ก่อนกด
  void _loadTurn() {
    if (_loaded) return;
    _loaded = true;
    for (var k = 1; k <= _turnN; k++) {
      precacheImage(AssetImage(_turnImg(k)), context);
    }
  }

  void _expand() {
    ++_run;
    _lightT?.cancel();
    _light.animateTo(1.0, duration: const Duration(milliseconds: 200));
    _loadTurn();
    _scrollTo();
    setState(() => _warm = true);
    _c.forward();
  }

  /// หน้าตรงแล้วและฉากพร้อม: เปิดพื้นที่ทับฉาก รอฉากขึ้นจอจริง แล้วค่อยถอดเฟรมภาพ
  Future<void> _meet() async {
    if (!mounted || !widget.open || !_veil || !_ready || !_c.isCompleted) {
      return;
    }
    final run = _run;
    setState(() => _veil = false);
    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (mounted && run == _run) setState(() => _reveal = true);
  }

  /// เฟรมหน้าตรงเหมือนฉากทุกอย่าง จึงสลับกลับแล้วหันพร้อมย่อได้ทันทีที่กด
  void _collapse() {
    ++_run;
    setState(() {
      _reveal = false;
      _veil = true;
    });
    _c.reverse();
  }

  /// เลื่อนหน้าไปพร้อมการกาง ให้เห็นแผงครบถึงแถบปฏิกิริยาต่อแสง
  void _scrollTo() {
    final p = _pos;
    final b = context.findRenderObject();
    if (p == null || b is! RenderBox || !b.hasSize) return;
    final view = p.context.storageContext.findRenderObject();
    if (view is! RenderBox) return;
    final top = b.localToGlobal(Offset.zero, ancestor: view).dy;
    final bottom = top +
        _earH +
        _headH +
        _openH(b.size.width - 2 * _pad) +
        _footH +
        _pad +
        16.0;
    final by = math.min(bottom - view.size.height, top - 12.0);
    if (by <= 0.0) return;
    p.animateTo(p.pixels + by, duration: _c.duration!, curve: _ease);
  }

  static const double _headH = 44.0, _footH = 92.0, _pad = 16.0;

  /// ความสูงส่วนหูแฟ้ม (ป้าย) เหนือหัวข้อตอนกาง
  static const double _earH = 40.0;
  static bool _narrowAt(double w) => w < 2 * 236.0 + 48.0;
  static double _openH(double w) => _narrowAt(w) ? 268.0 : 320.0;

  // ---- ภาพหุ่นหันข้าง 1800 × 600 · ตาซ้ายของผู้ป่วยอยู่กลางภาพพอดี
  static const double _ar = 3.0, _patchW = 140 / 1800, _patchH = 140 / 600;

  /// กลางม่านตาในภาพ (สัดส่วน): ตาซ้าย (ใกล้) · ตาขวา (ไกล)
  Offset _eyeAt(int row) => widget.female
      ? (row == 0 ? const Offset(0.4833, 0.5033) : const Offset(0.3206, 0.4750))
      : (row == 0
          ? const Offset(0.4833, 0.5150)
          : const Offset(0.3200, 0.4800));

  String get _sex => widget.female ? 'f' : 'm';
  String get _img => 'assets/images/pupil/side_$_sex';

  // ---- เฟรมตอนหัน 990 × 450 · k = 1–15 (0 = ภาพหันข้าง)
  // ความสูงที่กล้องเห็น (เมตร): หันข้าง 0.084 → หน้าตรงตามสัดส่วนช่อง · เฟรมเผื่อขอบไว้ถึง 1.45 เท่า
  static const int _turnN = 15;
  static const double _sideM = 0.084, _frontM = 0.1233, _turnAr = 990 / 450;
  static const Offset _nearM = Offset(0.0329, 0.0040);
  String _turnImg(int k) =>
      'assets/images/pupil/turn_$_sex${'$k'.padLeft(2, '0')}.webp';
  static double _span(double end, double e) =>
      _sideM * math.pow(end / _sideM, e).toDouble();

  /// ม่านตาหนึ่งข้างจากแผ่นรวม 9 ช่อง (0 = ยังไม่ประเมิน · 1–8 = มม.)
  Widget _iris(int row, int col, double w, double h, double opacity) {
    final c = _eyeAt(row);
    final pw = _patchW * w, ph = _patchH * h;
    return Positioned(
      left: c.dx * w - pw / 2,
      top: c.dy * h - ph / 2,
      width: pw,
      height: ph,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment(-1.0 + 2.0 * col / 8, row == 0 ? -1.0 : 1.0),
          minWidth: pw * 9,
          maxWidth: pw * 9,
          minHeight: ph * 2,
          maxHeight: ph * 2,
          child: Image.asset('${_img}_eyes.webp',
              fit: BoxFit.fill,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
              opacity: AlwaysStoppedAnimation(opacity)),
        ),
      ),
    );
  }

  /// หน้าหุ่นเฟรมที่ [k] (1–[_turnN]) สูง [h] · รูม่านตาวาดทับตามค่าที่บันทึก
  Widget _turn(int k, double h, double e) {
    double? mm(String s) => double.tryParse(widget.values[s] ?? '');
    return SizedBox(
      width: h * _turnAr,
      height: h,
      child: CustomPaint(
        foregroundPainter: _PupilDots(
            row: (widget.female ? _turnF : _turnM)[k - 1],
            mmR: mm('R'),
            mmL: mm('L'),
            e: e),
        child: Image.asset(_turnImg(k),
            fit: BoxFit.fill,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium),
      ),
    );
  }

  /// ภาพหันข้าง (ย่ออยู่) สูง [h]
  Widget _face(double h) {
    final w = h * _ar;
    final lit = const Interval(0.0, 0.34, curve: Curves.easeOut)
        .transform(_light.value);
    // รูม่านตาหดหลังไฟมาถึงเล็กน้อย เหมือนตาจริง
    final react = const Interval(0.22, 0.86, curve: Curves.easeInOutCubic)
        .transform(_light.value);
    Iterable<Widget> eye(int row, String side) sync* {
      final v = double.tryParse(widget.values[side] ?? '');
      final mm = (v ?? 6.0 - 3.0 * react).clamp(1.0, 8.0);
      final lo = mm.floor(), f = mm - lo;
      yield _iris(row, lo, w, h, 1.0);
      if (f > 0.02) yield _iris(row, lo + 1, w, h, f);
    }

    return SizedBox(
      width: w,
      height: h,
      child: Stack(children: [
        Positioned.fill(
            child: Image.asset('${_img}_dim.webp',
                fit: BoxFit.fill, gaplessPlayback: true)),
        if (lit > 0.0)
          Positioned.fill(
              child: Image.asset('$_img.webp',
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                  opacity: AlwaysStoppedAnimation(lit))),
        ...eye(1, 'R'),
        ...eye(0, 'L'),
        // ประกายไฟฉายบนตา (หุ่นหญิงมีมาในภาพแล้ว · หุ่นชายจุดนั้นอยู่ใต้เปลือกตา)
        if (!widget.female && lit > 0.0)
          Positioned(
            left: (0.4852 - 0.0027) * w,
            top: 0.4856 * h - 0.0027 * w,
            width: 0.0054 * w,
            height: 0.0054 * w,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.95 * lit),
              ),
            ),
          ),
      ]),
    );
  }

  /// ปุ่มเปิดแบบประเมิน มุมขวาบน (ที่เดียวกับปุ่มย่อตอนกาง) · แตะทั้ง banner ก็เปิด
  Widget _openBtn() {
    final done = widget.values.isNotEmpty;
    return _Press(
      radius: 100.0,
      child: Container(
        height: 40.0,
        padding: const EdgeInsets.symmetric(horizontal: 18.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(100.0),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(done ? 'แก้ไขค่า' : 'เปิดแบบประเมิน',
              style: widget.text(13.0, color: _blue, weight: FontWeight.w700)),
        ]),
      ),
    );
  }

  Widget _words(bool narrow) {
    String? mm(String s) =>
        widget.values[s] == null ? null : '${widget.values[s]} mm';
    final done = widget.values.isNotEmpty;
    final off = widget.values['R'] != null &&
        widget.values['L'] != null &&
        (double.parse(widget.values['R']!) - double.parse(widget.values['L']!))
                .abs() >=
            1;
    Widget side(String name, String s) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(name,
                  style:
                      widget.text(12.0, color: _ink2, weight: FontWeight.w600)),
              Text(mm(s) ?? '–',
                  style: widget.number(20.0,
                      color: off ? _red : _inkTitle, weight: FontWeight.w700)),
              Text(widget.values['${s}r'] ?? 'ยังไม่ระบุปฏิกิริยา',
                  style: widget.text(12.0,
                      color: widget.values['${s}r'] == null ? _ink3 : _ink2,
                      weight: FontWeight.w600)),
            ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (done)
          Row(mainAxisSize: MainAxisSize.min, children: [
            side('รูม่านตาขวา', 'R'),
            const SizedBox(width: 28.0),
            side('รูม่านตาซ้าย', 'L'),
          ])
        else ...[
          Text('เริ่มประเมินรูม่านตา',
              style: widget.text(narrow ? 18.0 : 22.0,
                  color: _inkTitle, weight: FontWeight.w700)),
          const SizedBox(height: 2.0),
          Text('ขนาดและปฏิกิริยาต่อแสงของตาทั้งสองข้าง',
              maxLines: 2,
              style: widget.text(13.0, color: _ink2, weight: FontWeight.w500)),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      // กางแล้ว = การ์ดของตัวเอง เนื้อในเว้นขอบ [_pad] · ย่อ = banner เต็มกว้าง
      final wOpen = box.maxWidth - 2 * _pad;
      final narrow = _narrowAt(wOpen);
      const shutH = 140.0;
      final openH = _openH(wOpen);
      // หัวแฟ้มแบบการ์ด GCS (ผู้ใช้ 2026-12-25): ป้ายอยู่ในหู · ยังไม่ประเมิน = หากมี (ไม่บังคับ)
      final done = widget.values.isNotEmpty;
      final label = done ? 'ประเมินแล้ว' : 'หากมี';
      final tagStyle = widget.text(14.0,
          color: done ? _inkTitle : Colors.white, weight: FontWeight.w700);
      final tagW = (TextPainter(
                  text: TextSpan(text: label, style: tagStyle),
                  textDirection: TextDirection.ltr,
                  textScaler: MediaQuery.textScalerOf(context),
                  maxLines: 1)
                ..layout())
              .width +
          28.0;
      final tab = 18.0 + tagW + 14.0;
      return AnimatedBuilder(
        animation: Listenable.merge([_c, _light]),
        builder: (context, _) {
          final t = _t.value;
          double mix(double a, double b) => a + (b - a) * t;
          final pad = _pad * t, w = box.maxWidth - 2 * pad;
          // ฉาก 3D อยู่กับที่บนจอตลอดการกาง (ขอบเว้นเข้ามาเท่าไร เลื่อนกลับเท่านั้น)
          final faceR = Rect.fromLTRB(
              72.0 + _pad - pad, 10.0, wOpen - 72.0 + _pad - pad, openH - 10.0);
          // ภาพ: banner = เห็นหน้าข้างครบถึงใบหู ชิดขวา ปุ่มเปิดทับได้ · กาง = ตาอยู่กลางช่อง สูงเท่าฉาก 3D พอดี
          const shutFace = 142.0;
          final viewH = mix(shutFace, faceR.height);
          final eyeX = mix(w - (narrow ? 92.0 : 176.0), faceR.center.dx);
          final eyeY = mix(80.0, faceR.center.dy);
          // หันหน้า: เฟรมใกล้สุด แล้วขยาย/เลื่อนชดเชยให้ต่อเนื่องกว่าจำนวนเฟรม
          final k = (t * _turnN).round(), ek = k / _turnN;
          final endM = math.max(
              2 * (narrow ? 0.08 : 0.12) * faceR.height / faceR.width, 0.07);
          final ppm = viewH / _span(endM, t);
          final faceH = ppm * _span(_frontM, ek) * (1.0 + 0.45 * ek);
          final faceW = faceH * (k == 0 ? _ar : _turnAr);
          final yaw = 42.0 * math.pi / 180.0 * (1.0 - t);
          final dx = _nearM.dx * (t - ek) * math.cos(yaw) * ppm,
              dy = -_nearM.dy * (t - ek) * ppm;
          final clip = Rect.lerp(Rect.fromLTWH(0.0, 0.0, w, shutH), faceR, t)!;
          final wordsOn = (1.0 - _c.value * 3.2).clamp(0.0, 1.0);
          final toolsOn = ((_c.value - 0.62) / 0.38).clamp(0.0, 1.0);
          final ground = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color.lerp(const Color(0xFFE9F0FC), const Color(0xFFF7F8F9), t)!,
              Color.lerp(const Color(0xFFC9DBF7), const Color(0xFFF7F8F9), t)!,
            ],
          );
          // ย่อ = ภาพเต็มรูปแฟ้ม · กาง = หูกับไหล่ยุบ เหลือช่องสี่เหลี่ยมในการ์ดแฟ้ม
          final scene = ClipPath(
            clipper: _PupilFolderClip(tab, t),
            child: Container(
              height: mix(shutH, openH),
              decoration: BoxDecoration(gradient: ground),
              child: Stack(clipBehavior: Clip.none, children: [
                if (_warm)
                  Positioned.fromRect(
                    rect: faceR,
                    child: ClipRRect(
                      clipper: _PupilSceneClip(
                          _veil ? mix(shutH, openH) - 12.0 : double.infinity),
                      child: ErFace3D(
                        key: const ValueKey('face3d-front'),
                        mmR: double.tryParse(widget.values['R'] ?? ''),
                        mmL: double.tryParse(widget.values['L'] ?? ''),
                        female: widget.female,
                        span: narrow ? 0.08 : 0.12,
                        focus: widget.focus,
                        intro: false,
                        onShown: () {
                          _ready = true;
                          _meet();
                        },
                      ),
                    ),
                  ),
                if (_warm && _veil)
                  Positioned.fill(
                      child: DecoratedBox(
                          decoration: BoxDecoration(gradient: ground))),
                Positioned.fromRect(
                  rect: clip,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _reveal ? 0.0 : 1.0,
                      duration: Duration(milliseconds: _reveal ? 0 : 90),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(mix(16.0, 10.0)),
                        child: Stack(clipBehavior: Clip.none, children: [
                          Positioned(
                            left: eyeX + dx - clip.left - faceW / 2,
                            top: eyeY + dy - clip.top - faceH / 2,
                            child: k == 0 ? _face(faceH) : _turn(k, faceH, t),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
                if (wordsOn > 0.0)
                  Positioned(
                    left: narrow ? 16.0 : 24.0,
                    top: 48.0,
                    height: shutH - 48.0,
                    width: narrow ? w - 16.0 - 150.0 : w - 24.0 - 370.0,
                    child: Opacity(opacity: wordsOn, child: _words(narrow)),
                  ),
                if (wordsOn > 0.0)
                  Positioned(
                    right: 16.0,
                    top: _QFolderTabClip.notch + 14.0,
                    child: Opacity(opacity: wordsOn, child: _openBtn()),
                  ),
                if (_c.value > 0.0) ...[
                  for (final (left, s) in [
                    (8.0, widget.sliderR),
                    (w - 72.0, widget.sliderL)
                  ])
                    Positioned(
                      left: left,
                      top: 10.0,
                      width: 64.0,
                      height: openH - 20.0,
                      child: Opacity(opacity: toolsOn, child: s),
                    ),
                  Positioned(
                    left: 72.0,
                    right: 72.0,
                    top: openH - 50.0,
                    height: 40.0,
                    child: Opacity(
                        opacity: toolsOn, child: Center(child: widget.link)),
                  ),
                ],
              ]),
            ),
          );
          return Stack(children: [
            if (_c.value > 0.0)
              Positioned.fill(
                child: Opacity(
                  opacity: t,
                  child: CustomPaint(
                    foregroundPainter: _QFolderTabEdge(tab),
                    child: ClipPath(
                      clipper: _QFolderTabClip(tab),
                      child: const Column(children: [
                        SizedBox(
                          height: 100.0,
                          width: double.infinity,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0xFFEEF1F5), _panel]),
                            ),
                          ),
                        ),
                        Expanded(
                            child: SizedBox(
                                width: double.infinity,
                                child: ColoredBox(color: _panel))),
                      ]),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(pad, _earH * t, pad, pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_c.value > 0.0)
                    ClipRect(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        heightFactor: t,
                        child: Opacity(
                          opacity: toolsOn,
                          child: SizedBox(
                            height: _headH,
                            child: Row(children: [
                              Expanded(
                                child: Text('รูม่านตา (Pupils)',
                                    style: widget.text(21.0,
                                        color: _inkTitle,
                                        weight: FontWeight.w600)),
                              ),
                              _Press(
                                radius: 100.0,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    widget.onOpen(false);
                                  },
                                  child: SizedBox(
                                    height: 44.0,
                                    child: Row(children: [
                                      const SizedBox(width: 12.0),
                                      Text('ย่อ',
                                          style: widget.text(13.0,
                                              color: _blue,
                                              weight: FontWeight.w600)),
                                      Icon(Icons.keyboard_arrow_up_rounded,
                                          size: 20.0, color: _blue),
                                    ]),
                                  ),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  // ทั้ง banner กดได้ ไม่ต้องเล็งปุ่ม
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.open
                        ? null
                        : () {
                            HapticFeedback.mediumImpact();
                            widget.onOpen(true);
                          },
                    child: scene,
                  ),
                  if (_c.value > 0.0)
                    ClipRect(
                      child: Align(
                        alignment: Alignment.topCenter,
                        heightFactor: t,
                        child: Opacity(
                          opacity: toolsOn,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 10.0),
                              Padding(
                                padding: const EdgeInsets.only(
                                    bottom: 4.0, left: 2.0),
                                child: Text('ปฏิกิริยาต่อแสง',
                                    style: widget.text(11.5,
                                        color: _ink3, weight: FontWeight.w600)),
                              ),
                              Row(children: [
                                Expanded(child: widget.reactR),
                                const SizedBox(width: 8.0),
                                Expanded(child: widget.reactL),
                              ]),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              left: 18.0,
              top: 12.0,
              child: Container(
                height: 28.0,
                width: tagW,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done ? _panel : _blue,
                  borderRadius: BorderRadius.circular(100.0),
                  border: Border.all(color: done ? _ink3 : _blue, width: 1.0),
                ),
                child: Text(label, maxLines: 1, style: tagStyle),
              ),
            ),
          ]);
        },
      );
    });
  }
}

/// รูปของภาพในแผงรูม่านตา: [t] 0 = รูปแฟ้มเต็มใบ · 1 = ช่องสี่เหลี่ยมมุมมน (หูกับไหล่ยุบลงพร้อมกัน)
class _PupilFolderClip extends CustomClipper<Path> {
  const _PupilFolderClip(this.tab, this.t);
  final double tab, t;

  @override
  Path getClip(Size size) {
    if (t <= 0.0) return _qFolderPath(size, tab);
    final n = _QFolderTabClip.notch * (1.0 - t), r = 22.0 - 10.0 * t;
    const c = 18.0;
    final w = size.width, h = size.height;
    return Path()
      ..moveTo(0.0, r)
      ..quadraticBezierTo(0.0, 0.0, r, 0.0)
      ..lineTo(tab - c, 0.0)
      ..cubicTo(tab - c * 0.25, 0.0, tab - c * 0.15, n, tab + c * 0.6, n)
      ..lineTo(w - r, n)
      ..quadraticBezierTo(w, n, w, n + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0.0, h, 0.0, h - r)
      ..close();
  }

  @override
  bool shouldReclip(_PupilFolderClip old) => old.tab != tab || old.t != t;
}

/// เส้นขอบของหูดัชนี: เส้นล่างเต็มการ์ด วิ่งขึ้นโอบข้อที่เปิดอยู่ ([at] เลื่อนได้ระหว่างข้อ)
/// หูเริ่มแนวเดียวกับตัวเลือก ([side]) โคนบานออก
class _NeuroTabPainter extends CustomPainter {
  const _NeuroTabPainter(this.at, this.n);
  final double at;
  final int n;
  static const double inset = 8.0, side = 24.0, _r = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = (size.width - 2 * side) / n, h = size.height - 0.5;
    final a = side + at * w, b = a + w;
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(
        Path()
          ..moveTo(0.0, h)
          ..lineTo(a - _r, h)
          ..quadraticBezierTo(a, h, a, h - _r)
          ..lineTo(a, inset + _r)
          ..quadraticBezierTo(a, inset, a + _r, inset)
          ..lineTo(b - _r, inset)
          ..quadraticBezierTo(b, inset, b, inset + _r)
          ..lineTo(b, h - _r)
          ..quadraticBezierTo(b, h, b + _r, h)
          ..lineTo(size.width, h),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = const Color(0xFFC3CBD8));
  }

  @override
  bool shouldRepaint(_NeuroTabPainter old) => old.at != at;
}

/// ช่องของฉาก 3D ในแผงรูม่านตา · ตอนยังทับไว้ ตัดให้จบก่อนขอบล่างของ banner
/// ฉากจะได้ไม่แลบเป็นเส้นบาง ๆ ใต้ขอบ
class _PupilSceneClip extends CustomClipper<RRect> {
  const _PupilSceneClip(this.maxH);
  final double maxH;

  @override
  RRect getClip(Size size) => RRect.fromRectAndRadius(
      Rect.fromLTWH(0.0, 0.0, size.width, math.min(size.height, maxH)),
      const Radius.circular(10.0));

  @override
  bool shouldReclip(_PupilSceneClip old) => old.maxH != maxH;
}

/// ตำแหน่งตาในเฟรมหันหน้า 1–15 (วัดจากฉากตอนเรนเดอร์ ต่อเฟรม: ตาขวาแล้วตาซ้าย)
/// ข้างละ 6 ค่า: กลางลูกตา x y · ระยะไปผิวตาด้านที่มอง x y · รัศมีแนวนอน/ตั้ง (หน่วยความสูงภาพ)
List<List<double>> _turnRows(String s) => [
      for (final l in s.trim().split('\n'))
        [for (final v in l.trim().split(' ')) double.parse(v)]
    ];
final List<List<double>> _turnM = _turnRows('''
.2892 .4790 -.0323 -.0012 .1036 .1225 .5088 .4977 -.0261 -.0004 .1399 .1494
.2958 .4801 -.0298 -.0011 .1020 .1184 .5174 .4955 -.0226 -.0004 .1352 .1422
.3032 .4809 -.0274 -.0010 .1005 .1143 .5257 .4933 -.0194 -.0005 .1304 .1353
.3113 .4815 -.0251 -.0009 .0988 .1104 .5336 .4912 -.0163 -.0005 .1254 .1288
.3200 .4818 -.0228 -.0009 .0970 .1066 .5411 .4893 -.0135 -.0006 .1204 .1224
.3291 .4818 -.0205 -.0009 .0950 .1028 .5481 .4874 -.0109 -.0007 .1154 .1164
.3386 .4817 -.0183 -.0009 .0930 .0992 .5545 .4856 -.0085 -.0007 .1103 .1105
.3483 .4815 -.0162 -.0009 .0908 .0956 .5603 .4841 -.0063 -.0008 .1053 .1050
.3582 .4811 -.0142 -.0009 .0885 .0921 .5655 .4826 -.0043 -.0009 .1003 .0997
.3682 .4806 -.0122 -.0009 .0861 .0886 .5701 .4814 -.0026 -.0009 .0954 .0946
.3781 .4800 -.0103 -.0009 .0835 .0853 .5741 .4803 -.0010 -.0009 .0906 .0897
.3880 .4794 -.0085 -.0009 .0809 .0820 .5774 .4794 .0004 -.0010 .0859 .0851
.3977 .4788 -.0068 -.0010 .0782 .0788 .5801 .4786 .0017 -.0010 .0813 .0807
.4071 .4782 -.0052 -.0010 .0754 .0756 .5822 .4780 .0028 -.0010 .0768 .0765
.4163 .4776 -.0037 -.0010 .0725 .0725 .5837 .4776 .0037 -.0010 .0725 .0725
''');
final List<List<double>> _turnF = _turnRows('''
.2898 .4790 -.0322 -.0012 .1035 .1225 .5087 .4977 -.0261 -.0004 .1399 .1494
.2964 .4801 -.0298 -.0011 .1020 .1183 .5173 .4955 -.0226 -.0004 .1352 .1422
.3038 .4809 -.0274 -.0010 .1004 .1143 .5256 .4934 -.0194 -.0005 .1304 .1354
.3118 .4814 -.0250 -.0009 .0987 .1103 .5335 .4913 -.0163 -.0005 .1254 .1288
.3204 .4817 -.0227 -.0009 .0969 .1065 .5410 .4893 -.0135 -.0006 .1204 .1224
.3295 .4818 -.0205 -.0009 .0950 .1028 .5480 .4874 -.0109 -.0007 .1154 .1164
.3389 .4817 -.0183 -.0009 .0929 .0991 .5544 .4856 -.0085 -.0007 .1104 .1106
.3486 .4814 -.0162 -.0009 .0908 .0955 .5602 .4841 -.0063 -.0008 .1053 .1050
.3584 .4811 -.0141 -.0009 .0885 .0920 .5655 .4826 -.0043 -.0009 .1004 .0997
.3684 .4806 -.0122 -.0009 .0860 .0886 .5701 .4814 -.0026 -.0009 .0954 .0946
.3783 .4800 -.0103 -.0009 .0835 .0852 .5740 .4803 -.0010 -.0009 .0906 .0897
.3881 .4794 -.0085 -.0009 .0809 .0819 .5774 .4794 .0004 -.0010 .0859 .0851
.3978 .4788 -.0068 -.0010 .0782 .0787 .5801 .4786 .0017 -.0010 .0813 .0807
.4072 .4782 -.0052 -.0010 .0754 .0756 .5822 .4780 .0028 -.0010 .0769 .0765
.4163 .4776 -.0037 -.0010 .0725 .0725 .5837 .4776 .0037 -.0010 .0726 .0726
''');

/// รูม่านตาบนเฟรมหันหน้า: วงรีตามมุมที่ตาหัน ขนาดตามมิลลิเมตร (สูตรเดียวกับ shader ของ [ErFace3D])
class _PupilDots extends CustomPainter {
  _PupilDots(
      {required this.row,
      required this.mmR,
      required this.mmL,
      required this.e});
  final List<double> row;
  final double? mmR, mmL;

  /// 0 = หันข้าง · 1 = หน้าตรง (ยังไม่มีค่า = ค่อย ๆ จางเป็นสีเดียวกับฉาก)
  final double e;

  @override
  void paint(Canvas canvas, Size s) {
    for (final (o, mm) in [(0, mmR), (6, mmL)]) {
      final a = math.acos(0.84) * (mm ?? 3.0) / 11.0;
      final c = Offset((row[o] + row[o + 2] * math.cos(a)) * s.width,
          (row[o + 1] + row[o + 3] * math.cos(a)) * s.height);
      canvas.drawOval(
          Rect.fromCenter(
              center: c,
              width: 2 * row[o + 4] * math.sin(a) * s.height,
              height: 2 * row[o + 5] * math.sin(a) * s.height),
          Paint()
            ..color = Color.lerp(const Color(0xFF080504),
                const Color(0xFF594538), mm == null ? e : 0.0)!);
    }
  }

  @override
  bool shouldRepaint(_PupilDots o) =>
      o.row != row || o.mmR != mmR || o.mmL != mmL || o.e != e;
}
