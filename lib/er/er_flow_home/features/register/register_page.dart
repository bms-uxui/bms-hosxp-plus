// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

// ------------------------------------------------ ลงทะเบียนผู้ป่วยใหม่
// แทนหน้า "ลงทะเบียนข้อมูลผู้ป่วยฉุกเฉิน" ของแอปเดิม (regis_patientipd_e_r)
// เก็บเฉพาะข้อมูลประจำตัว · ข้อมูลการมา สัญญาณชีพ GCS ESI อยู่ใน workflow คัดกรองแล้ว
// ลงทะเบียนเสร็จ = เข้ารายชื่อ "รอคัดกรอง" ทันที

mixin _FeaturesRegisterRegisterPageState on State<ErFlowHomeWidget> {
  /// หน้าลงทะเบียนเปิดอยู่
  bool _regOpen = false;

  /// ช่องพิมพ์: name · cid · phone · allergy · addr
  final Map<String, TextEditingController> _regIn = {};

  /// ค่าที่เลือก: prefix · job · ethnic · nation · religion · marital
  final Map<String, String> _regPick = {};

  String? _regSex;
  String? _regBlood;
  DateTime? _regDob;

  /// รูปถ่ายผู้ป่วย (จำลอง: ใช้รูปจากชุดใบหน้า)
  String? _regPhoto;

  /// ยาที่แพ้ · ไม่มีประวัติแพ้ = ยืนยันแล้วว่าไม่มี (ต่างจากยังไม่ได้ถาม)
  final List<String> _regAllergy = [];

  /// โรคประจำตัวจากประวัติ (ว่าง = ไม่มีข้อมูล หรือไม่มีโรค)
  final List<String> _regUnder = [];
  bool _regNoAllergy = false;

  /// ผู้ป่วยนิรนาม (หมดสติ ไม่มีบัตร) ลงทะเบียนก่อน แก้ชื่อทีหลัง
  bool _regUnknown = false;

  /// HN ที่ออกให้ตอนเปิดหน้า
  String _regHn = '';

  /// ผู้ป่วยที่ลงทะเบียนเพิ่มในรอบนี้ (นับเลขผู้ป่วยนิรนาม)
  int _regCount = 0;

  /// โหมดลงทะเบียนด่วน (เปิดจากขั้นคัดกรอง): ระบุตัวตน + อาการสำคัญ แล้วส่ง Triage
  bool _regQuick = false;

  /// มาโดย · อาการสำคัญที่เลือก · ผู้แจ้งข้อมูล · พบในระบบ HIS แล้ว · เวลามาถึง
  String _qArrive = 'เดินมา';
  final Set<String> _qCc = {};

  /// อาการสำคัญจากคำเล่า (knowledge ข้อ 78): ตัวเลือกที่ระบบเลือกให้ ('type:…' 'cc:…' 'pain:…')
  /// _qCcNo = ที่ผู้ใช้เอาออกเองแล้ว ไม่เลือกให้ซ้ำ · _qCcAiDone = ข้อความล่าสุดที่ส่งให้ AI แล้ว
  final Set<String> _qCcAuto = {};

  /// เวลาที่ AI เติมแต่ละช่อง ('type:…' 'pain:…') ให้ช่องนั้นเรืองแสงแวบหนึ่ง (_QAiGlow)
  final Map<String, DateTime> _qCcGlowAt = {};

  /// เวลาล่าสุดที่ AI เติมช่องในกลุ่ม [prefixes] (เช่น 'vs:' 'gcs:') ให้การ์ดนั้นเรืองแสง
  DateTime? _qGlowOf(List<String> prefixes) {
    DateTime? at;
    for (final e in _qCcGlowAt.entries) {
      if (prefixes.any(e.key.startsWith) &&
          (at == null || e.value.isAfter(at))) {
        at = e.value;
      }
    }
    return at;
  }

  final Set<String> _qCcNo = {};
  Timer? _qCcTimer;
  String _qCcAiDone = '';
  bool _qCcAiBusy = false;
  ErSpeechInput? _qCcSp;

  /// แผ่นสติกเกอร์อาการ (แตะ "+ เพิ่มอาการ" ในโน้ต) เปิดอยู่
  bool _qCcTray = false;

  /// โหมดพิมพ์คำเล่า (ปุ่มกลมคีย์บอร์ดในการ์ดอาการสำคัญ)
  bool _qCcTyping = false;

  /// พูดแก้คำเล่า (ผู้ใช้ 2026-12-25 "ใช้ voice สั่งแก้เฉพาะจุด" · แนวเดียวกับจอซักประวัติของ CIS):
  /// ไมค์เปิดค้าง พูดจบหนึ่งคำสั่ง = แก้ให้เห็นทันที แล้วฟังคำสั่งต่อไป จนกด "เสร็จ"
  bool _qCcFix = false;

  /// กำลังแก้ตามคำสั่ง · กด "เสร็จ" แล้วรอคำสั่งสุดท้าย
  bool _qCcFixBusy = false, _qCcFixEnd = false;

  /// ท่อนเสียงที่ยังทำไม่เสร็จ และคิวที่ลงคำเล่าทีละท่อน
  int _qCcParts = 0;
  Future<void> _qCcQueue = Future<void>.value();

  /// คำสั่งที่ได้ยินล่าสุด · แก้ไม่ได้เพราะอะไร
  String _qCcHeard = '', _qCcFixMsg = '';

  /// คำเล่าก่อนแก้ครั้งล่าสุด (โชว์ขีดฆ่า/พิมพ์ใหม่จนจบ) · เลขรอบให้เล่นใหม่ทุกครั้ง
  String? _qCcWas;
  int _qCcWasN = 0;

  /// ย้อนการแก้ทีละครั้ง: คำเล่าก่อนแก้ + สิ่งที่ระบบเลือกไว้ตอนนั้น
  final List<(String, List<String>)> _qCcBack = [];

  /// คำในคำเล่าที่ AI ยกมายืนยันแต่ละตัวเลือก (คำนั้นหายไป = ถอดตัวเลือกนั้น)
  final Map<String, String> _qCcWhy = {};
  Timer? _qCcFixTick;
  ErPauseDetector _qCcPause = ErPauseDetector();

  /// กดบันทึกในโหมดพิมพ์แล้ว รอ AI กรอกเสร็จ (การ์ดพิมพ์ยังเปิด ป้าย/ปุ่มขึ้น loading แล้วค่อยปิด)
  bool _qCcSaving = false;
  String _qInformant = 'ผู้ป่วยเอง';
  bool _qFound = false;

  /// น้ำหนัก ส่วนสูง จาก visit ล่าสุดใน HOSxP (kg, cm, วันที่) · null = ไม่มีประวัติ
  (double, double, DateTime)? _qLastWt;

  /// กำลังอ่านบัตร (เล่นเส้นสแกนบนบัตรจำลอง)
  bool _qReading = false;

  /// หน้าจออ่านบัตร (การ์ดใหญ่กลางจอ) เปิดอยู่ · แยกจาก [_qReading] ที่เป็นสถานะ "กำลังทำงาน" ของปุ่มอื่น
  /// (ถ่ายภาพบัตร · บัตรในหน้าคัดกรอง) ไม่ให้กดถ่ายภาพบัตรแล้วไปเปิดหน้าจออ่านบัตร
  bool _qRdView = false;

  /// หน้าค้นหาผู้ป่วยด้วย HN (การ์ดใหญ่กลางจอ ขยายจากการ์ด "ค้นหาโดย HN")
  bool _qHnView = false;

  /// หน้าถ่ายภาพบัตร (การ์ดใหญ่ ขยายจากการ์ด "ถ่ายภาพบัตรประชาชน"): ช่องกล้อง + กรอบบัตรให้เล็ง
  /// [_qCamStage] 0 เล็ง · 1 ถ่ายแล้ว กำลังอ่านข้อมูลจากภาพ · 2 ผลสแกนใบหน้า (ในการ์ด)
  /// · 3 ไม่มีในรายชื่อ = เลือกวิธีลงทะเบียนผู้ป่วยใหม่ (ในการ์ด)
  bool _qCamOn = false;
  int _qCamStage = 0;

  /// ภาพที่ถ่ายจากหน้ากล้อง · '' = เครื่องไม่มีกล้อง (ภาพจำลอง)
  String? _qCamShot;

  /// การ์ดกล้องใบเดียวกันใช้ 2 แบบ: false = ถ่ายภาพบัตร · true = สแกนใบหน้า (กรอบวงรี กล้องหน้า)
  bool _qCamFace = false;

  /// สแกนใบหน้า ขั้น 2 (ผล): ผู้ป่วยที่หน้าคล้าย (HN, ความคล้าย) · [_qFaceSel] = รายที่เลือก (เริ่ม = คล้ายที่สุด)
  List<(String, double)> _qFaceHits = const [];
  int _qFaceSel = 0;

  /// ขั้นตอนอ่านบัตรจำลอง (เต็มจอ): 0 ค้นหาเครื่อง · 1 พบบัตร · 2 อ่านชิป · 3 ค้นประวัติ HOSxP · 4 เสร็จ
  int _qRdStep = -1;
  double _qRdPct = 0.0; // ความคืบหน้าอ่านชิป 0–1
  String _qRdItem = ''; // ส่วนที่กำลังอ่าน (ข้อมูลส่วนตัว ที่อยู่ รูปถ่าย)
  bool _qRdNoDev = false; // ไม่พบเครื่องอ่านบัตร
  int _qRdRun = 0; // รอบการอ่าน (กดยกเลิก = รอบเก่าหยุดเอง)
  bool _qRdOnline =
      true; // สถานะเครื่องอ่านบัตรล่าสุด (การ์ดซ้อนบนช่องอ่านบัตร)
  bool _qRdDemoNoDev =
      false; // สาธิต: เปิดจากการกดค้าง = กดเริ่มอ่านแล้วไม่พบเครื่อง

  /// เคสอุบัติเหตุ: เป็นอุบัติเหตุหมู่ (MCI) ไหม · null = ยังไม่ตอบ
  bool? _qMci;

  /// รูปหน้าผู้ป่วยที่ถ่ายตอนรับ (กรณีด่วน ยังไม่รู้ตัวตน) เก็บไว้ในเคส
  String? _qShot;

  /// debugger ไซเรน 3D (debug build): ท่า (x, y, z, scale) + กรอบ (right, bottom, size)
  bool _srDebug = false;
  (double, double, double, double) _srPose = (-0.13, -1.98, -0.38, 0.63);
  (double, double, double) _srBox = (2.0, -10.0, 116.0);

  DateTime _qAt = DateTime.now();

  // ---------------------------------------------- หน้าคัดกรอง (triage_page.dart)
  /// ผู้ป่วยที่กำลังคัดกรอง (null = ไม่ได้เปิดหน้าคัดกรอง)
  _P? _triP;
  final Map<String, TextEditingController> _triIn = {};

  /// ตำแหน่ง bottom sheet เลือกค่า V/S: left / center / right (จำใน prefs)
  String _wheelAlign = 'center';
  bool _wheelAlignLoaded = false;

  bool _triOcrBusy = false;
  // เวลาที่วัดสัญญาณชีพ: จับตอนกรอกค่าแรก (ไม่ใช่เวลาปัจจุบัน)
  DateTime? _triVsAt;

  /// กลุ่มอายุสำหรับ V/S dangerous zone (null = ยังไม่ได้เลือก)
  String? _triBand;
  int? _triPain;

  /// ข้อที่ติ๊กในขั้น "จะเสียชีวิต" และ "เสี่ยง ซึม ปวด"
  final Set<String> _triRisk = {};

  /// Red flag ที่พยาบาลติ๊ก ('โรค:เกณฑ์') และเวลา LKW ของ Stroke
  final Set<String> _triRed = {};
  TimeOfDay? _triLkw;

  /// กิจกรรม/ทรัพยากรที่คาดว่าต้องใช้ ('ไม่มี' = ไม่มีกิจกรรม)
  final Set<String> _triAct = {};

  /// NEWS: ได้ออกซิเจน / ผู้ป่วย COPD (ใช้เกณฑ์ SpO₂ แถว COPD)
  bool _triO2 = false;
  bool _triCopd = false;

  /// พยาบาลยืนยันว่าไม่ยกเป็น ESI 2: 'pain' = ปวดจากกระดูก/กล้ามเนื้อ รอได้
  /// 'vs' = วัด V/S ซ้ำแล้วกลับมาปกติ (ESI v5: reassess ก่อน uptriage)
  final Set<String> _triWaive = {};

  /// แท็บข้างซ้าย (Figma 356-178): ประวัติ | คัดกรอง | สรุป
  String _qTab = 'ประวัติ';

  /// การ์ด _qCard วางในพื้นที่แคบ (แผง workflow): หัวซ้อนบรรทัด ระยะขอบน้อยลง
  bool _qCardNarrow = false;

  /// การ์ด V/S แบบแถวรายการเรียบ (ชื่อซ้าย ค่าขวา ›) ไม่มีไอคอน ไม่มีน้ำหนัก/ส่วนสูง (กิจกรรมสังเกตอาการ)
  bool _qVsPlain = false;

  /// แท็บย่อยแนวนอนของแต่ละหน้า (card sorting แบบ AdSense): หน้า → แท็บย่อยที่เลือก
  final Map<String, String> _qSubOf = {};

  final Map<String, GlobalKey> _qFieldKeys = {};
  final Map<String, FocusNode> _qFieldFocus = {};

  /// key ของแต่ละหัวข้อ ใช้เลื่อนไปจากสารบัญ
  final Map<String, GlobalKey> _qSecKeys = {};

  /// ผู้ป่วยใหม่: อ่านบัตรได้แต่ไม่พบใน HOSxP → ต้องกรอกข้อมูลเพิ่ม (ออก HN ใหม่)
  bool _qNew = false;

  /// หน้าแรกตอนกดลงทะเบียน: 1 ดึงข้อมูลผู้ป่วย → 2 เข้าสู่การคัดกรอง
  bool _qIntro = true;

  /// ระหว่างสร้างการ์ดของขั้นปัจจุบัน: การ์ดแสดงแบบเปิดเต็ม ไม่มีหัว accordion
  bool _qFlat = false;

  /// จากหน้าคัดกรองเดิม (add_screening): เวร ข้อมูลการมา GCS รูม่านตา ความรู้สึกตัว
  String? _qShift;
  String? _qArrType;
  String? _qFrom;
  String? _qBringer;
  String? _triE, _triV, _triM;
  final Map<String, String> _triPupil = {};
  // ปรับขนาดรูม่านตาสองข้างพร้อมกัน (ส่วนใหญ่เท่ากัน) · ปิด = ปรับแยกข้าง
  bool _triPupilLink = true;
  // หน้าคัดกรอง: แผงรูม่านตากางอยู่ (ปิด = banner) · ไม่ใช่ทุกคนที่ต้องประเมิน
  bool _triPupilOpen = false;
  // หน้าคัดกรอง: ข้อที่กำลังถามในการ์ดความรู้สึกตัว/GCS (0 รู้สึกตัว · 1 E · 2 V · 3 M)
  int _triNeuroAt = 0;
  bool _triNeuroFwd = true;

  /// คำตอบเพิ่งมาจากปุ่ม "ปกติทุกค่า" = ป้ายบนแท็บขึ้นไล่จากซ้ายไปขวา
  bool _triNeuroAll = false;
  // คำตอบก่อนกด "ปกติทุกค่า" (กดซ้ำ = คืนค่าเดิม)
  List<String?>? _triNeuroPrev;
  // ตาที่กำลังเลื่อน slider ('R'/'L') กล้องซูมเข้าตานั้น · ปล่อยนิ้วแล้วถอยกลับ
  String? _triPupilFocus;
  Timer? _triPupilFocusT;

  /// เชื่อมแถบระดับความเจ็บปวดกับ tooltip วิธีใช้: 1 = นิ้วอยู่บนแถบ tooltip หลบ ([ErHowToButton])
  final _triPainGuide = ValueNotifier<int>(0);

  /// วาดทั้งหน้าใหม่หลังการ์ด GCS ขยับจบ ([_neuroSet])
  Timer? _triNeuroT;
  String? _triLoc;

  /// ประเภทผู้ป่วย (เลือกได้หลายอย่าง) เช่น Trauma, Stroke, Sepsis
  final Set<String> _triType = {};

  /// แพทย์เวรที่พยาบาลคัดกรอง assign ให้เคสนี้ (เลือกได้หลายคน · พยาบาล ER เปลี่ยนต่อได้)
  final List<String> _triDoctors = [];

  /// ข้อมูลรับเข้าห้องฉุกเฉิน (ตามฟอร์ม HOSxP): ธง
  final Set<String> _qFlags = {};

  /// ประวัติการคัดแยก: hn → [(เวลา, ระดับเดิม, ระดับใหม่, ครั้ง, เหตุผล, ผู้บันทึก)]
  final Map<String, List<(DateTime, int?, int, String, String, String)>>
      _triLog = {};

  /// ระดับที่พยาบาลเลือกเอง (null = ใช้ระดับที่ระบบแนะนำ)
  int? _triPick;

  /// ข้อมูลที่ได้จากหน้าลงทะเบียน: hn → (มาโดย, อาการสำคัญ, แพ้ยา)
  final Map<String, (String, List<String>, List<String>)> _regSent = {};

  /// การมาถึงที่กรอกตอนรับ: hn → เวลา เวร ประเภทการมา หน่วยที่ส่งมา ผู้นำส่ง
  final Map<
      String,
      ({
        DateTime at,
        String? shift,
        String? type,
        String? from,
        String? bringer
      })> _regArr = {};
}

extension _FeaturesRegisterRegisterPagePart on _ErFlowHomeWidgetState {
  static const List<String> _regPrefixes = [
    'นาย',
    'นาง',
    'นางสาว',
    'ด.ช.',
    'ด.ญ.',
  ];
  static const Map<String, List<String>> _regChoices = {
    'job': [
      'รับจ้างทั่วไป',
      'เกษตรกร',
      'ค้าขาย',
      'รับราชการ',
      'พนักงานบริษัท',
      'นักเรียน/นักศึกษา',
      'ไม่ได้ประกอบอาชีพ',
    ],
    'ethnic': ['ไทย', 'จีน', 'ลาว', 'กัมพูชา', 'เมียนมา', 'อื่น ๆ'],
    'nation': ['ไทย', 'ลาว', 'กัมพูชา', 'เมียนมา', 'อื่น ๆ'],
    'religion': ['พุทธ', 'อิสลาม', 'คริสต์', 'อื่น ๆ', 'ไม่นับถือศาสนา'],
    'marital': ['โสด', 'สมรส', 'หม้าย', 'หย่า', 'แยกกันอยู่'],
  };

  /// ยาที่แพ้บ่อย ให้แตะเพิ่มได้เลย
  static const List<String> _regCommonAllergy = [
    'Penicillin',
    'Sulfa',
    'NSAIDs',
    'Aspirin',
    'Contrast media',
  ];

  static const List<String> _thMonths = [
    'ม.ค.',
    'ก.พ.',
    'มี.ค.',
    'เม.ย.',
    'พ.ค.',
    'มิ.ย.',
    'ก.ค.',
    'ส.ค.',
    'ก.ย.',
    'ต.ค.',
    'พ.ย.',
    'ธ.ค.',
  ];

  TextEditingController _regCtl(String k) =>
      _regIn.putIfAbsent(k, TextEditingController.new);

  /// พยาบาลคัดกรอง: login แล้วเข้าหน้าส่งตรวจ/คัดกรอง (ระบุตัวตนผู้ป่วย) ทันที
  void _triageLanding() {
    if (ErSession.instance.isTriage && !_regOpen) _openQuickRegister();
  }

  /// พยาบาลคัดกรองนอกหน้าส่งตรวจ/คัดกรอง = ดูอย่างเดียว (เปิดแผ่นแก้ไข/เมนูขั้นงานไม่ได้)
  bool get _viewOnly => ErSession.instance.isTriage && !_regOpen;

  /// แตะสิ่งที่แก้ไขได้ตอนดูอย่างเดียว = บอกสั้น ๆ แทนการเปิดแผ่น
  void _viewOnlyNotice() {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('พยาบาลคัดกรองดูข้อมูลได้อย่างเดียว',
              style: _t(13.0, color: Colors.white))));
  }

  void _openRegister() => setState(() {
        _regWipe();
        _regOpen = true;
      });

  /// ล้างข้อมูลตัวบุคคลทั้งหมด + ออก HN ใหม่ (เรียกใน setState)
  /// เปิดหน้าลงทะเบียน · ไม่ใช่ผู้ป่วยรายนี้ · เริ่มผู้ป่วยไม่ทราบชื่อ
  /// (เดิม HN เพศ แพ้ยา ของคนที่อ่านบัตรก่อนหน้าติดไปกับผู้ป่วยไม่ทราบชื่อ)
  void _regWipe() {
    for (final c in _regIn.values) {
      c.clear();
    }
    _regPick
      ..clear()
      ..addAll({'nation': 'ไทย', 'ethnic': 'ไทย'});
    _regSex = null;
    _regBlood = null;
    _regDob = null;
    _regPhoto = null;
    _regAllergy.clear();
    _regUnder.clear();
    _regNoAllergy = false;
    _regUnknown = false;
    _qFound = false;
    _qNew = false;
    _qLastWt = null;
    // น้ำหนัก ส่วนสูงที่เติมจากประวัติ
    _triCtl('wt').clear();
    _triCtl('ht').clear();
    // HN ใหม่: ปี พ.ศ. 2 หลัก + ลำดับ
    final now = DateTime.now();
    _regHn = '${(now.year + 543) % 100}'
        '${(now.millisecondsSinceEpoch % 10000000).toString().padLeft(7, '0')}';
  }

  /// เลือกสภาพผู้ป่วยตอนมาถึง แล้วเติมฟอร์มที่เกี่ยวข้องให้ (แก้ทีหลังได้) · knowledge ข้อ 0
  /// เดินมา = มาเอง/มาเอง/ผู้ป่วยเอง · อุ้มมา = มาเอง/ญาติ/ญาติ · รถนั่ง = ประเภทการมามาเอง
  /// เปลนอน = ไม่เดา (ต้องเลือกระดับหน่วยกู้ชีพเอง) · ญาติมาแทน = ผู้นำส่งญาติ ผู้แจ้งข้อมูลญาติ
  void _qSetArrive(String l) {
    setState(() {
      _qArrive = l;
      switch (l) {
        case 'เดินมา':
          _qArrType = 'มาเอง';
          _qBringer = 'มาเอง';
          _qInformant = 'ผู้ป่วยเอง';
        case 'อุ้มมา':
          _qArrType = 'มาเอง';
          _qBringer = 'ญาติ';
          _qInformant = 'ญาติ';
        case 'รถนั่ง':
          _qArrType = 'มาเอง';
        case 'ญาติมาแทน':
          _qBringer = 'ญาติ';
          _qInformant = 'ญาติ';
      }
    });
  }

  /// HN ใหม่ของผู้ป่วยใหม่: ปี พ.ศ. 2 หลัก + ลำดับ 7 หลัก = 9 หลัก (knowledge ข้อ 82 · mock)
  String _regNewHn() {
    final now = DateTime.now();
    return '${(now.year + 543) % 100}'
        '${(now.millisecondsSinceEpoch % 10000000).toString().padLeft(7, '0')}';
  }

  /// เปิดลงทะเบียนด่วน (ขั้นคัดกรอง)
  void _openQuickRegister() {
    _openRegister();
    setState(() {
      _regQuick = true;
      _qIntro = true;
      _qReading = false;
      _qRdView = false;
      _qHnView = false;
      _qCamOn = false;
      _mci.on = false;
      _qRdStep = -1;
      _qRdRun++;
      _qNew = false;
      _qArrive = 'เดินมา';
      _qCc.clear();
      _qCcAuto.clear();
      _qCcNo.clear();
      _qCcWhy.clear();
      _qCcFixReset();
      _qCcBack.clear();
      _qCcWas = null;
      _qCcAiDone = '';
      _qInformant = 'ผู้ป่วยเอง';
      _qFound = false;
      _qLastWt = null;
      _qAt = DateTime.now();
      _qMci = null;
      _qShot = null;
      _qFlags.clear();
      _qTab = 'ประวัติ';
      _qSubOf.clear();
      final h = DateTime.now().hour;
      _qShift = h >= 8 && h < 16 ? 'เวรเช้า' : (h >= 16 ? 'เวรบ่าย' : 'เวรดึก');
      _qArrType = null;
      _qFrom = null;
      _qBringer = null;
      _triReset();
    });
  }

  void _closeRegister() {
    FocusManager.instance.primaryFocus?.unfocus();
    // ปิดหน้าพิมพ์ที่ค้าง แล้วคืนที่วางหน้าพิมพ์ให้แผง workflow
    _wfTextClose(null);
    _ftInPage = false;
    _ftPageRebuild = null;
    setState(() {
      _regOpen = false;
      _regQuick = false;
      _triP = null;
    });
  }

  /// อ่านบัตรประชาชน (จำลอง): เติมข้อมูลจากบัตรให้ตรวจทาน
  void _regReadCard() {
    HapticFeedback.selectionClick();
    setState(() {
      _regUnknown = false;
      _regPick['prefix'] = 'นาย';
      _regCtl('name').text = 'ทดลอง ทดสอบ';
      _regCtl('cid').text = '1 1037 00123 45 6';
      _regCtl('addr').text =
          '99/1 หมู่ 3 ถ.เจริญนคร แขวงคลองสาน เขตคลองสาน กรุงเทพมหานคร 10600';
      _regDob = DateTime(1985, 3, 12);
      _regSex = 'ชาย';
      _regPick['religion'] = 'พุทธ';
      _regPhoto ??= _faceUrl(_regHn);
    });
  }

  String get _regName {
    if (_regUnknown) return _regUnknownName;
    final n = _regCtl('name').text.trim();
    return n.isEmpty ? '' : '${_regPick['prefix'] ?? ''}$n';
  }

  /// ชื่อชั่วคราวผู้ป่วยไม่ทราบชื่อ: อาการสำคัญ + วันเวลาที่บันทึก
  /// เช่น "เจ็บหน้าอก 2 ต.ค. 16:58 น." (ไม่เลือกอาการ = "ไม่ทราบชื่อ ...")
  String get _regUnknownName {
    final typed = _regCtl('cc').text.trim();
    final cc = _qCc.isNotEmpty
        ? _qCc.first
        : typed.isNotEmpty
            ? typed
            : 'ไม่ทราบชื่อ';
    return '$cc ${_qAt.day} ${_thMonths[_qAt.month - 1]} ${_clock(_qClock(_qAt))}';
  }

  bool get _regReady => _regName.isNotEmpty && _regSex != null;

  String _regAge(DateTime d) {
    final now = DateTime.now();
    var y = now.year - d.year;
    var m = now.month - d.month;
    if (now.day < d.day) m--;
    if (m < 0) {
      y--;
      m += 12;
    }
    return y > 0 ? '$y ปี $m เดือน' : '$m เดือน';
  }

  String _thDate(DateTime d) =>
      '${d.day} ${_thMonths[d.month - 1]} ${d.year + 543}';

  Future<void> _regPickDob() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _regDob ?? DateTime(now.year - 40),
      firstDate: DateTime(1900),
      lastDate: now,
      initialEntryMode: DatePickerEntryMode.input,
      helpText: 'วัน เดือน ปี เกิด (ค.ศ.)',
    );
    if (d != null) setState(() => _regDob = d);
  }

  void _regAddAllergy(String a) {
    final v = a.trim();
    if (v.isEmpty || _regAllergy.contains(v)) return;
    setState(() {
      _regAllergy.add(v);
      _regNoAllergy = false;
    });
  }

  /// ลงทะเบียน: เข้าคิวรอคัดกรอง แล้วกางรายชื่อช่วงคัดกรองให้เห็นทันที
  void _saveRegister() {
    if (!_regReady) return;
    final name = _regName;
    _patients.insert(
        0, _P(_regHn, name, _Stage.triage, 0, note: 'ลงทะเบียนใหม่'));
    _regCount++;
    ErFeedback.confirm();
    unawaited(Posthog().capture(
      eventName: 'patient_registered',
      properties: {'registration_type': 'standard'},
    ).catchError((_) {}));
    try {
      Posthog().logger.info(
        'ER patient registration completed',
        {'registration_type': 'standard'},
      );
    } catch (_) {}
    setState(() {
      _regOpen = false;
      _open = _Phase.triage;
      _listFilter = _ListFilter.all;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('ลงทะเบียน $name (HN $_regHn) แล้ว · รอคัดกรอง',
            style: _t(12.0, color: Colors.white))));
  }

  // ------------------------------------------------------------ ชิ้นส่วน UI

  Widget _regCard(String title, IconData icon, Widget child,
      {Widget? trailing}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 16.0),
      decoration: _clyCardDeco,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(icon, size: 16.0, color: _blue),
            const SizedBox(width: 6.0),
            Expanded(
              child: Text(title,
                  style: _t(12.5, color: _inkTitle, weight: FontWeight.w700)),
            ),
            if (trailing != null) trailing,
          ]),
          const SizedBox(height: 12.0),
          child,
        ],
      ),
    );
  }

  Widget _regLabel(String l, {bool req = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 5.0),
        child: Text.rich(
            TextSpan(children: [
              TextSpan(text: l),
              if (req) TextSpan(text: ' *', style: _t(11.0, color: _red)),
            ]),
            style: _t(11.0, color: _ink2, weight: FontWeight.w600)),
      );

  InputDecoration _regDeco(String hint, {Widget? prefix}) => InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: _t(12.5, color: _g5),
        prefixIcon: prefix,
        prefixIconConstraints:
            const BoxConstraints(minWidth: 36.0, minHeight: 20.0),
        filled: true,
        fillColor: _panel,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: const BorderSide(color: _line)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: const BorderSide(color: _blue, width: 1.4)),
        disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: const BorderSide(color: _line)),
      );

  /// ช่องกรอกแบบ outlined + floating label ของ Google (Material 3)
  /// ป้ายอยู่ในช่องตอนว่าง ลอยขึ้นขอบบนเมื่อพิมพ์/มีค่า · helper = คำอธิบายใต้ช่อง
  InputDecoration _qFloat(String label, {IconData? icon, String? helper}) =>
      InputDecoration(
        labelText: label,
        labelStyle: _t(14.0, color: _ink2, weight: FontWeight.w500),
        floatingLabelStyle: _t(13.0, color: _blue, weight: FontWeight.w600),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        helperText: helper,
        helperStyle: _t(12.0, color: _ink3, weight: FontWeight.w500),
        prefixIcon: icon == null ? null : Icon(icon, size: 20.0, color: _ink3),
        filled: true,
        fillColor: _panel,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 18.0),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide: const BorderSide(color: Color(0xFF80868B))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide: const BorderSide(color: _blue, width: 2.0)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
      );

  Widget _regText(String k, String label, String hint,
      {bool req = false,
      TextInputType? type,
      IconData? icon,
      bool enabled = true,
      int lines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _regLabel(label, req: req),
        TextField(
          controller: _regCtl(k),
          enabled: enabled,
          // พิมพ์ในช่องเลย ไม่เปิดหน้าย่อย (ผู้ใช้ 2026-11-27 "เก็บกวาดให้หมด")
          keyboardType: type,
          minLines: lines,
          maxLines: lines,
          textInputAction:
              lines > 1 ? TextInputAction.newline : TextInputAction.next,
          onChanged: (_) => setState(() {}),
          style: _t(13.0, color: _inkTitle, weight: FontWeight.w500),
          decoration: _regDeco(hint,
              prefix:
                  icon == null ? null : Icon(icon, size: 16.0, color: _ink3)),
        ),
      ],
    );
  }

  /// ช่องเลือกจากรายการ (หน้าตาเหมือนช่องพิมพ์ + ลูกศร)
  Widget _regSelect(String k, String label, {List<String>? items}) {
    final opts = items ?? _regChoices[k]!;
    final v = _regPick[k];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _regLabel(label),
        PopupMenuButton<String>(
          tooltip: label,
          position: PopupMenuPosition.under,
          color: _panel,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
          onSelected: (s) => setState(() => _regPick[k] = s),
          itemBuilder: (_) => [
            for (final o in opts)
              PopupMenuItem(
                value: o,
                height: 40.0,
                child: Row(children: [
                  Expanded(
                      child: Text(o,
                          style: _t(12.5,
                              color: o == v ? _blue : _ink,
                              weight:
                                  o == v ? FontWeight.w700 : FontWeight.w500))),
                  if (o == v)
                    const Icon(Icons.check_rounded, size: 16.0, color: _blue),
                ]),
              ),
          ],
          child: Container(
            height: 44.0,
            padding: const EdgeInsets.only(left: 12.0, right: 8.0),
            decoration: BoxDecoration(
              color: _panelSoft,
              borderRadius: BorderRadius.circular(10.0),
              border: Border.all(color: _line, width: 0.5),
            ),
            child: Row(children: [
              Expanded(
                child: Text(v ?? 'เลือก',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(13.0, color: v == null ? _g5 : _inkTitle)),
              ),
              const Icon(Icons.expand_more_rounded, size: 18.0, color: _ink3),
            ]),
          ),
        ),
      ],
    );
  }

  /// ปุ่มเลือกแบบเม็ดยาเรียงกัน (เพศ · หมู่เลือด) ที่เลือก = กรมท่านูน
  Widget _regSeg(List<String> opts, String? v, ValueChanged<String> on) {
    return Container(
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        color: _panelSoft,
        borderRadius: BorderRadius.circular(11.0),
        border: Border.all(color: _line, width: 0.5),
      ),
      child: Row(children: [
        for (final o in opts)
          Expanded(
            child: _Press(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  on(o);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 36.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: o == v ? _glossGrad(_blue) : null,
                    borderRadius: BorderRadius.circular(9.0),
                    boxShadow: o == v ? _glossLift(_blue) : null,
                  ),
                  foregroundDecoration:
                      o == v ? const _InnerGloss(9.0, dark: true) : null,
                  child: Text(o,
                      style: _t(12.5,
                          color: o == v ? Colors.white : _ink2,
                          weight: o == v ? FontWeight.w700 : FontWeight.w500)),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _regChip(String t, {VoidCallback? onTap, VoidCallback? onDel}) {
    final on = onDel != null;
    return _Press(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.fromLTRB(10.0, 5.0, on ? 5.0 : 10.0, 5.0),
          decoration: BoxDecoration(
            color: on ? _red.withValues(alpha: 0.08) : _panel,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(
                color: on ? _red.withValues(alpha: 0.4) : _line,
                width: on ? 1.0 : 0.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (!on) ...[
              const Icon(Icons.add_rounded, size: 14.0, color: _ink3),
              const SizedBox(width: 3.0),
            ],
            Text(t,
                style: _t(11.5,
                    color: on ? _red : _ink2,
                    weight: on ? FontWeight.w700 : FontWeight.w500)),
            if (on) ...[
              const SizedBox(width: 2.0),
              GestureDetector(
                onTap: onDel,
                child: Icon(Icons.close_rounded, size: 15.0, color: _red),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ การ์ดแต่ละใบ

  /// การ์ดตัวตน: รูป · HN · เพศ · หมู่เลือด
  Widget _regIdCard() {
    final photo = _regPhoto;
    return Container(
      padding: const EdgeInsets.fromLTRB(16.0, 18.0, 16.0, 16.0),
      decoration: _clyCardDeco,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: _Press(
              child: GestureDetector(
                // ถ่ายรูป (จำลอง): ใช้รูปจากชุดใบหน้า
                onTap: () =>
                    setState(() => _regPhoto = photo ?? _faceUrl(_regHn)),
                child: Stack(clipBehavior: Clip.none, children: [
                  Container(
                    width: 104.0,
                    height: 104.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFDCE6F5),
                      border: Border.all(color: _panel, width: 3.0),
                      boxShadow: _glossLift(const Color(0xFF0B1B3F)),
                    ),
                    child: ClipOval(
                      child: photo == null
                          ? const Icon(Icons.person_rounded,
                              size: 56.0, color: _blue4)
                          : Image.asset(photo, fit: BoxFit.cover),
                    ),
                  ),
                  Positioned(
                    right: 0.0,
                    bottom: 2.0,
                    child: Container(
                      width: 30.0,
                      height: 30.0,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _glossGrad(_blue),
                        border: Border.all(color: _panel, width: 2.0),
                      ),
                      child: const Icon(Icons.photo_camera_rounded,
                          size: 15.0, color: Colors.white),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 12.0),
          Center(
            child: Text(_regName.isEmpty ? 'ผู้ป่วยใหม่' : _regName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(15.0,
                    color: _regName.isEmpty ? _g5 : _inkTitle,
                    weight: FontWeight.w700)),
          ),
          const SizedBox(height: 2.0),
          Center(
            child: Text(
                _regDob == null
                    ? 'HN $_regHn'
                    : 'HN $_regHn · ${_regAge(_regDob!)}',
                style: _num(11.5, color: _ink3)),
          ),
          const SizedBox(height: 16.0),
          _regLabel('เพศ', req: true),
          _regSeg(const ['ชาย', 'หญิง', 'ไม่ระบุ'], _regSex,
              (s) => setState(() => _regSex = s)),
          const SizedBox(height: 14.0),
          _regLabel('หมู่เลือด'),
          _regSeg(const ['A', 'B', 'AB', 'O', '?'], _regBlood,
              (s) => setState(() => _regBlood = s)),
        ],
      ),
    );
  }

  Widget _regPersonCard(bool wide) {
    Widget pair(Widget a, Widget b) => wide
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: a),
            const SizedBox(width: 12.0),
            Expanded(child: b),
          ])
        : Column(children: [a, const SizedBox(height: 12.0), b]);
    return _regCard(
      'ข้อมูลส่วนตัว',
      Icons.badge_rounded,
      Column(children: [
        if (_regUnknown)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: _panelSoft,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Text(
                'ลงทะเบียนเป็น "$_regName" ก่อน แก้ชื่อได้เมื่อทราบตัวตน',
                style: _t(12.0, color: _ink2)),
          )
        else
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 120.0,
              child: _regSelect('prefix', 'คำนำหน้า', items: _regPrefixes),
            ),
            const SizedBox(width: 12.0),
            Expanded(
                child: _regText('name', 'ชื่อ-นามสกุล', 'ชื่อ นามสกุล',
                    req: true)),
          ]),
        const SizedBox(height: 12.0),
        pair(
          _regText('cid', 'เลขบัตรประชาชน', '0 0000 00000 00 0',
              type: TextInputType.number,
              icon: Icons.credit_card_rounded,
              enabled: !_regUnknown),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _regLabel('วัน เดือน ปี เกิด'),
              _Press(
                child: GestureDetector(
                  onTap: _regPickDob,
                  child: Container(
                    height: 44.0,
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    decoration: BoxDecoration(
                      color: _panelSoft,
                      borderRadius: BorderRadius.circular(10.0),
                      border: Border.all(color: _line, width: 0.5),
                    ),
                    child: Row(children: [
                      const Icon(Icons.cake_rounded, size: 16.0, color: _ink3),
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: Text(
                            _regDob == null
                                ? 'เลือกวันเกิด'
                                : _thDate(_regDob!),
                            style: _t(13.0,
                                color: _regDob == null ? _g5 : _inkTitle)),
                      ),
                      if (_regDob != null)
                        Text(_regAge(_regDob!),
                            style: _t(11.0,
                                color: _blue, weight: FontWeight.w600)),
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12.0),
        pair(
          _regText('phone', 'เบอร์โทรศัพท์', '090-000-0000',
              type: TextInputType.phone, icon: Icons.call_rounded),
          _regSelect('job', 'อาชีพ'),
        ),
      ]),
      trailing: _Press(
        child: GestureDetector(
          onTap: () => setState(() => _regUnknown = !_regUnknown),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
                _regUnknown
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                size: 18.0,
                color: _regUnknown ? _blue : _ink3),
            const SizedBox(width: 4.0),
            Text('ไม่ทราบชื่อ', style: _t(11.5, color: _ink2)),
          ]),
        ),
      ),
    );
  }

  Widget _regGeneralCard(bool wide) {
    final items = [
      _regSelect('ethnic', 'เชื้อชาติ'),
      _regSelect('nation', 'สัญชาติ'),
      _regSelect('religion', 'ศาสนา'),
      _regSelect('marital', 'สถานภาพ'),
    ];
    return _regCard(
      'ข้อมูลทั่วไป',
      Icons.people_alt_rounded,
      wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 12.0),
                Expanded(child: items[i]),
              ],
            ])
          : Wrap(runSpacing: 12.0, children: items),
    );
  }

  /// การแพ้ยา: ข้อมูลความปลอดภัย แพ้ = ชิปแดง · ยืนยันไม่มี = ติ๊ก
  Widget _regAllergyCard() {
    return _regCard(
      'ประวัติการแพ้ยา',
      Icons.medication_rounded,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _regCtl('allergy'),
            enabled: !_regNoAllergy,
            // แตะ = แผ่นพิมพ์ชื่อยาที่แพ้ · ส่ง = เพิ่มเป็นรายการ
            readOnly: true,
            showCursor: false,
            onTap: () async {
              final v = await _ftOpen(context,
                  title: 'เพิ่มประวัติแพ้ยา', hint: 'พิมพ์ชื่อยาที่แพ้');
              if (v == null || v.isEmpty || !mounted) return;
              _regAddAllergy(v);
              _regCtl('allergy').clear();
            },
            textInputAction: TextInputAction.done,
            onSubmitted: (s) {
              _regAddAllergy(s);
              _regCtl('allergy').clear();
            },
            style: _t(13.0, color: _inkTitle),
            decoration: _regDeco(
                _regNoAllergy
                    ? 'ยืนยันแล้วว่าไม่มีประวัติแพ้'
                    : 'พิมพ์ชื่อยาแล้วกด ✓',
                prefix:
                    const Icon(Icons.search_rounded, size: 16.0, color: _ink3)),
          ),
          const SizedBox(height: 10.0),
          Wrap(spacing: 6.0, runSpacing: 6.0, children: [
            for (final a in _regAllergy)
              _regChip(a, onDel: () => setState(() => _regAllergy.remove(a))),
            if (!_regNoAllergy)
              for (final a in _regCommonAllergy)
                if (!_regAllergy.contains(a))
                  _regChip(a, onTap: () => _regAddAllergy(a)),
          ]),
        ],
      ),
      trailing: _Press(
        child: GestureDetector(
          onTap: () => setState(() {
            _regNoAllergy = !_regNoAllergy;
            if (_regNoAllergy) _regAllergy.clear();
          }),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
                _regNoAllergy
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                size: 18.0,
                color: _regNoAllergy ? _blue : _ink3),
            const SizedBox(width: 4.0),
            Text('ไม่มีประวัติแพ้', style: _t(11.5, color: _ink2)),
          ]),
        ),
      ),
    );
  }

  Widget _regAddressCard() => _regCard(
        'ที่อยู่',
        Icons.location_on_rounded,
        _regText('addr', 'ที่อยู่ปัจจุบัน',
            'บ้านเลขที่ หมู่ ซอย ถนน ตำบล อำเภอ จังหวัด รหัสไปรษณีย์',
            lines: 2),
      );

  // ------------------------------------------------------------ ทั้งหน้า

  Widget _registerPage() {
    if (_regQuick) return _quickRegisterPage();
    final w = MediaQuery.sizeOf(context).width;
    final wide = w >= 760.0;
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    final now = TimeOfDay.now();
    final hhmm =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _regPersonCard(wide),
        const SizedBox(height: 12.0),
        _regAllergyCard(),
        const SizedBox(height: 12.0),
        _regGeneralCard(wide),
        const SizedBox(height: 12.0),
        _regAddressCard(),
      ],
    );

    return Material(
      color: _panelSoft,
      child: Column(children: [
        // แถบบน: กลับ · ชื่อหน้า · อ่านบัตรประชาชน
        Container(
          height: 58.0,
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          decoration: const BoxDecoration(
            color: _panel,
            border: Border(bottom: BorderSide(color: _line)),
          ),
          child: Row(children: [
            _topIcon(Icons.arrow_back_rounded, false, _closeRegister),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('ส่งตรวจและคัดกรองผู้ป่วย',
                      style:
                          _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
                  Text('เข้าห้องฉุกเฉิน $hhmm น.',
                      style: _t(10.5, color: _ink3)),
                ],
              ),
            ),
            SizedBox(
              width: 170.0,
              child: _navBtn(
                  'อ่านบัตรประชาชน', Icons.contact_mail_rounded, _regReadCard,
                  primary: false),
            ),
          ]),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0 + kb),
            child: wide
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 250.0, child: _regIdCard()),
                    const SizedBox(width: 12.0),
                    Expanded(child: right),
                  ])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _regIdCard(),
                      const SizedBox(height: 12.0),
                      right,
                    ],
                  ),
          ),
        ),
        // แถบล่าง: ยกเลิก · ลงทะเบียน (ต้องมีชื่อ + เพศ)
        Container(
          padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 12.0),
          decoration: const BoxDecoration(
            color: _panel,
            border: Border(top: BorderSide(color: _line)),
          ),
          child: Row(children: [
            Expanded(
              child: Text(
                  _regReady
                      ? 'ลงทะเบียนแล้วจะเข้าคิว "รอคัดกรอง" ทันที'
                      : 'กรอกชื่อ (หรือเลือกไม่ทราบชื่อ) และเพศ',
                  style: _t(11.0, color: _ink3)),
            ),
            SizedBox(
              width: 120.0,
              child: _navBtn('ยกเลิก', Icons.close_rounded, _closeRegister,
                  primary: false),
            ),
            const SizedBox(width: 10.0),
            SizedBox(
              width: 220.0,
              child: _navBtn('ลงทะเบียน', Icons.how_to_reg_rounded,
                  _regReady ? _saveRegister : null),
            ),
          ]),
        ),
      ]),
    );
  }

  /// ปุ่มเปิดหน้าลงทะเบียน บนสุดของแผงซ้ายหน้าภาพรวม (พื้นกรมท่า)
  /// quick = เปิดหน้าลงทะเบียนด่วน (ใช้ในขั้นคัดกรอง)
  Widget _registerButton({bool quick = false}) => _Press(
        child: GestureDetector(
          onTap: quick ? _openQuickRegister : _openRegister,
          child: Container(
            height: 40.0,
            decoration: BoxDecoration(
              gradient: _glossWhite,
              borderRadius: BorderRadius.circular(11.0),
              boxShadow: _glossLift(const Color(0xFF000A2E)),
            ),
            foregroundDecoration: const _InnerGloss(11.0),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.person_add_alt_1_rounded,
                  size: 18.0, color: _blue),
              const SizedBox(width: 6.0),
              Text('ส่งตรวจและคัดกรองผู้ป่วย',
                  style: _t(12.5, color: _blue, weight: FontWeight.w700)),
            ]),
          ),
        ),
      );
}

/// มาโดย (ตัวเลือกจริงของหน้าลงทะเบียน ER)
/// สภาพผู้ป่วยตอนมาถึง ตาม app เดิม (master er_patient_condition)
const List<(String, IconData)> _qArrivals = [
  ('เดินมา', Icons.directions_walk_rounded),
  ('อุ้มมา', Icons.child_care_rounded),
  ('รถนั่ง', Icons.accessible_rounded),
  ('เปลนอน', Icons.airline_seat_flat_rounded),
  ('ญาติมาแทน', Icons.family_restroom_rounded),
];

/// อาการสำคัญแบบแตะเลือก: (อาการ, อาการวิกฤต = อยู่กลุ่มวิกฤต)
/// ข้อความป้ายการ์ดอาการสำคัญ: ปกติ · กำลังฟัง · กำลังถอดเสียง (แท็บแฟ้มกว้างตามข้อความที่ยาวสุด)
/// รอยเว้าปุ่มหลักการ์ดอาการสำคัญ: ปุ่มสูง 44 + ระยะห่าง 8
const double _qCcNotchH = 52.0;

/// ความสูงแถบผู้ซักประวัติในการ์ดอาการสำคัญ
const double _qCcByH = 58.0;

const List<String> _qCcTagLabels = [
  'AI ช่วยวิเคราะห์',
  'กำลังฟังอยู่...',
  'กำลังถอดเสียง...'
];

const List<(String, bool)> _qCcOpts = [
  ('หมดสติ', true),
  ('เจ็บหน้าอก', true),
  ('หายใจไม่ออก', true),
  ('แขนขาอ่อนแรง', true),
  ('ชัก', true),
  ('เลือดออกมาก', true),
  ('อุบัติเหตุรุนแรง', true),
  // งู แมงป่อง ตะขาบ ผึ้ง ต่อ: อาจต้อง antivenom (Standing order Snake bite)
  ('สัตว์มีพิษกัด', true),
  ('ไข้', false),
  ('ปวดท้อง', false),
  ('เวียนศีรษะ', false),
  ('แผล/บาดเจ็บ', false),
  ('ปวดศีรษะ', false),
  ('แพ้ยา/แพ้อาหาร', false),
];

/// คำในคำเล่าอาการสำคัญ → ตัวเลือกที่เลือกให้เอง (knowledge ข้อ 78) · 'type:' ประเภทผู้ป่วย · 'cc:' ชิปอาการ
/// คำกว้างที่เตือนเกินจริงไม่ใส่ (เช่น "อ่อนแรง" เฉย ๆ = อ่อนเพลียทั่วไป) · ตามหลัง ไม่/ไม่มี/ไม่ได้/ปฏิเสธ = ไม่นับ
const List<(List<String>, List<String>)> _qCcRules = [
  (
    [
      'รถชน',
      'ชนกัน',
      'ชนเสา',
      'ชนท้าย',
      'ชนประสานงา',
      'ถูกรถชน',
      'รถล้ม',
      'รถคว่ำ',
      'พลิกคว่ำ',
      'มอเตอร์ไซค์',
      'จักรยานยนต์',
      'mva',
      'mca',
      'ตกจากที่สูง',
      'ตกจากหลังคา',
      'ตกจากชั้น',
      'ตกจากนั่งร้าน',
      'ตกบันได',
      'ตกต้นไม้',
      'ตกตึก',
      'ถูกแทง',
      'มีดแทง',
      'โดนแทง',
      'ถูกยิง',
      'โดนยิง',
      'ถูกทำร้าย'
    ],
    ['type:อุบัติเหตุ', 'cc:อุบัติเหตุรุนแรง']
  ),
  (
    [
      'หกล้ม',
      'ลื่นล้ม',
      'บาดเจ็บ',
      'แผล',
      'ฉีกขาด',
      'ถลอก',
      'กระดูกหัก',
      'ข้อเท้าพลิก',
      'ไฟไหม้',
      'ไหม้',
      'น้ำร้อนลวก',
      'ไฟฟ้าช็อต',
      'ไฟช็อต',
      'ไฟดูด',
      'มีดบาด',
      'โดนมีด',
      'ถูกแทง',
      'มีดแทง',
      'โดนแทง',
      'สุนัขกัด',
      'หมากัด',
      'แมวกัด',
      'ถูกตี',
      'โดนตี',
      'ทะเลาะวิวาท'
    ],
    ['type:อุบัติเหตุ', 'cc:แผล/บาดเจ็บ']
  ),
  (
    [
      'งูกัด',
      'งูเห่า',
      'งูเขียว',
      'แมงป่อง',
      'ตะขาบ',
      'ผึ้งต่อย',
      'ต่อต่อย',
      'แตนต่อย'
    ],
    ['type:อุบัติเหตุ', 'cc:สัตว์มีพิษกัด']
  ),
  (
    [
      'หมดสติ',
      'ไม่รู้สึกตัว',
      'เรียกไม่ตื่น',
      'ปลุกไม่ตื่น',
      'ปลุกตื่นยาก',
      'ไม่ตอบสนอง',
      'ซึมลง',
      'เป็นลม',
      'unconscious'
    ],
    ['type:ฉุกเฉิน', 'cc:หมดสติ']
  ),
  (
    ['เจ็บหน้าอก', 'แน่นหน้าอก', 'เจ็บอก', 'แน่นอก', 'จุกอก', 'chestpain'],
    ['type:ฉุกเฉิน', 'cc:เจ็บหน้าอก']
  ),
  (
    [
      'หายใจไม่ออก',
      'หายใจไม่อิ่ม',
      'หอบ',
      'หายใจลำบาก',
      'เหนื่อยหอบ',
      'dyspnea',
      'sob'
    ],
    ['type:ฉุกเฉิน', 'cc:หายใจไม่ออก']
  ),
  (
    [
      'แขนขาอ่อนแรง',
      'แขนอ่อนแรง',
      'ขาอ่อนแรง',
      'อ่อนแรงครึ่งซีก',
      'อ่อนแรงซีก',
      'ซีกขวาอ่อนแรง',
      'ซีกซ้ายอ่อนแรง',
      'ชาครึ่งซีก',
      'ชาซีก',
      'ปากเบี้ยว',
      'หน้าเบี้ยว',
      'มุมปากตก',
      'พูดไม่ชัด',
      'stroke'
    ],
    ['type:ฉุกเฉิน', 'cc:แขนขาอ่อนแรง']
  ),
  (['ชัก', 'seizure'], ['type:ฉุกเฉิน', 'cc:ชัก']),
  (
    [
      'เลือดออกมาก',
      'ไหลไม่หยุด',
      'ออกไม่หยุด',
      'ตกเลือด',
      'อาเจียนเป็นเลือด',
      'ถ่ายเป็นเลือด',
      'ไอเป็นเลือด',
      'ถ่ายดำ'
    ],
    ['type:ฉุกเฉิน', 'cc:เลือดออกมาก']
  ),
  // ภาวะฉุกเฉินที่ไม่มีชิปอาการ: เลือกประเภทอย่างเดียว
  (
    [
      'กินยาเกินขนาด',
      'ยาเกินขนาด',
      'overdose',
      'ยาฆ่าหญ้า',
      'ยาฆ่าแมลง',
      'ยาเบื่อ',
      'กินสารพิษ',
      'น้ำตาลต่ำ',
      'hypoglycemia'
    ],
    ['type:ฉุกเฉิน']
  ),
  (['ไข้', 'ตัวร้อน', 'หนาวสั่น', 'fever'], ['cc:ไข้']),
  (['ปวดท้อง', 'ท้องเสีย', 'จุกท้อง', 'ปวดบิด'], ['cc:ปวดท้อง']),
  (
    ['เวียนหัว', 'เวียนศีรษะ', 'บ้านหมุน', 'มึน', 'เดินเซ', 'dizzy'],
    ['cc:เวียนศีรษะ']
  ),
  (['ปวดหัว', 'ปวดศีรษะ', 'headache'], ['cc:ปวดศีรษะ']),
  (
    ['แพ้ยา', 'แพ้อาหาร', 'ผื่นขึ้น', 'ผื่นคัน', 'ลมพิษ', 'ปากบวม', 'ตาบวม'],
    ['cc:แพ้ยา/แพ้อาหาร']
  ),
];

/// คำประสมที่มีคำค้นอยู่ข้างในแต่ความหมายอื่น = ไม่นับ (พบจากชุดทดสอบความครอบคลุม)
/// คำเล่า → GCS (knowledge ข้อ 78): วลีที่บอกระดับชัด · ลำดับในแต่ละองค์ประกอบ = ค่าแรกที่เจอชนะ
const List<(String, List<String>)> _qGcsRules = [
  ('E1', ['ไม่ลืมตา', 'ไม่ลืมเลย']),
  ('E2', ['ลืมตาเมื่อเจ็บ', 'ลืมเมื่อเจ็บ']),
  ('E3', ['ลืมตาเมื่อเรียก', 'เรียกแล้วลืมตา']),
  ('E4', ['ลืมตาเอง', 'ลืมตาได้เอง']),
  ('V1', ['ไม่ส่งเสียง', 'ไม่ออกเสียง', 'ไม่มีเสียง', 'ไม่พูดเลย']),
  ('V2', ['ส่งเสียงไม่เป็นคำ', 'ร้องคราง', 'ครางอือ']),
  ('V3', ['พูดเป็นคำๆ', 'พูดเป็นคำ', 'พูดไม่เป็นประโยค']),
  ('V4', ['พูดสับสน', 'ตอบสับสน']),
  ('V5', ['พูดคุยรู้เรื่อง', 'พูดรู้เรื่อง']),
  ('M6', ['ทำตามคำสั่งได้', 'ทำตามสั่งได้']),
  ('M5', ['ปัดจุดเจ็บ', 'ปัดมือ', 'รู้ตำแหน่งเจ็บ']),
  ('M4', ['ชักแขนหนี', 'ชักขาหนี', 'ดึงแขนหนี']),
  ('M3', ['เกร็งงอ']),
  ('M2', ['เกร็งเหยียด']),
  ('M1', ['ไม่ขยับ', 'ไม่เคลื่อนไหว']),
];

/// คำเล่า → ระดับความรู้สึกตัว (หนักสุดก่อน) · "ซับสน" = พิมพ์ผิดที่เจอบ่อย
const List<(String, List<String>)> _qLocRules = [
  ('ไม่รู้สึกตัว', ['ไม่รู้สึกตัว', 'หมดสติ']),
  ('ซึมมาก', ['ซึมมาก', 'ปลุกไม่ตื่น']),
  ('ซึม', ['ซึม']),
  ('สับสน', ['สับสน', 'ซับสน']),
  ('ตื่นดี', ['ตื่นดี', 'รู้ตัวดี', 'รู้สึกตัวดี']),
];

const Map<String, List<String>> _qCcSkip = {
  'ไข้': ['คนไข้'],
  'แผล': ['แผลผ่าตัด', 'แผลกดทับ', 'แผลเบาหวาน', 'แผลเรื้อรัง'],
  'มึน': ['มึนเมา'],
  'หอบ': ['หอบของ', 'หอบหิ้ว'],
};

/// นาฬิกาเรื่องเล่าของภาพ hero: ทุกชั้นอ่านเวลาเดียวกัน · เริ่มนับใหม่เมื่อการ์ดขึ้น
final Stopwatch _qGearClock = Stopwatch()..start();
int _qStoryStart = 0;

/// ดาว ER รอหน้าเลื่อนเข้า [_qAppearDelayMs] แล้วเปิดประตู 1.1 วิ · ฟองแรกเริ่มออกตอนประตูเปิดเกือบสุด
const int _qAppearDelayMs = 350;
const int _qAppearMs = _qAppearDelayMs + 900;

/// ภาพ hero การ์ดอาการสำคัญ: ดาว ER เป็นประตูมิติจริง (ผู้ใช้ 2026-11-27 "shape ต้องทำหน้าที่เป็น portal จริง")
/// กรอบรูปดาวมีความหนา (ดาวแห่งชีวิต = แท่งมุมมน 3 แท่งไขว้ 60°) ข้างในทั้งรูปดาวเป็นช่องเปิด
/// มองทะลุเข้าไปเป็นอุโมงค์รูปดาวลึก ผนังด้านในไล่แสง ปลายอุโมงค์สว่าง · หมุนในอวกาศแล้วฉายแบบ perspective
/// เรื่อง (วนทุก 10 วินาที): 1 ปุ่มไมค์ลอยมาจากก้นอุโมงค์ ทะลุกรอบออกมา ถูกกด (ยุบ เปลี่ยนเป็นเปิด) แล้วเลื่อนไปซ้ายล่าง
/// 2 ฟองผู้ป่วยออกมา คลื่นเสียงขยับตอนเล่า 3 ฟอง AI ออกมา จุดสามจุดเด้ง (วิเคราะห์) แล้วขึ้นประกาย + บรรทัดผล
/// 4 ทุกชิ้นถอยกลับเข้าอุโมงค์ · ชิ้นที่ยังอยู่ข้างในเห็นได้แค่ผ่านช่องรูปดาว ตอนทะลุกรอบเผยจากบนลงล่าง
/// (แบบตัวละครหัวโผล่พ้นวงในหน้าภาพรวม) · ลอยหน้ากรอบแล้วมีเงาตกบนขอบกรอบ
/// มีคำเล่าแล้ว/ปิดแอนิเมชันในเครื่อง = ภาพนิ่งขั้นได้ผล · กำลังฟังจริง = ไมค์เปิด + คลื่นฟองผู้ป่วยตามเสียงไมค์
/// 4 ชั้น (แทรกแผงการ์ดได้): 0 เงากรอบบนฉาก · 1 ในอุโมงค์ · 3 กรอบ · 2 ชิ้นที่ออกมา + เงา + ประกาย (เหนือแผง)
class _QVoiceGear extends StatefulWidget {
  const _QVoiceGear(
      {required this.layer,
      required this.play,
      this.listening = false,
      this.floor = 1e4});
  final int layer;
  final bool play;
  final bool listening;

  /// ขอบบนของแผงการ์ด (พิกัดในกล่องภาพ) · ชั้น 2 วาดเหนือแผง จึงไม่ระบายเลยเส้นนี้ในช่องประตู
  final double floor;
  @override
  State<_QVoiceGear> createState() => _QVoiceGearState();
}

class _QVoiceGearState extends State<_QVoiceGear>
    with TickerProviderStateMixin {
  late final AnimationController _tick =
      AnimationController(vsync: this, duration: const Duration(seconds: 1));

  /// ดาว ER โผล่ตอนการ์ดขึ้น (ผู้ใช้ 2026-11-27 "เพิ่ม appear motion ให้ shape ER"):
  /// หมุนเข้า + ขยายเด้ง + จางเข้า 0.9 วิ · ทุกชั้นของดาว (เงา อุโมงค์ กรอบ) เริ่มพร้อมกัน
  /// ฟองเริ่มเรื่องหลังดาวขึ้นเสร็จ (เลื่อน _qStoryStart ไป [_qAppearMs])
  late final AnimationController _in = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));
  bool _still = true;

  void _sync() {
    _still = !(widget.play || widget.listening) ||
        MediaQuery.of(context).disableAnimations;
    if (_still || widget.layer != 2) {
      _tick.stop();
    } else if (!_tick.isAnimating) {
      _tick.repeat();
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.layer == 2) {
      _qStoryStart = _qGearClock.elapsedMilliseconds + _qAppearMs;
    } else {
      // รอหน้าเลื่อนเข้าเสร็จก่อน (ไม่งั้นเล่นจบระหว่างหน้ายังจาง มองไม่เห็น)
      Future.delayed(const Duration(milliseconds: _qAppearDelayMs), () {
        if (mounted) _in.forward();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _QVoiceGear old) {
    super.didUpdateWidget(old);
    if (old.play != widget.play || old.listening != widget.listening) _sync();
  }

  @override
  void dispose() {
    _tick.dispose();
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: widget.layer != 2
              // เงา อุโมงค์ กรอบ นิ่ง: วาดครั้งเดียว (ขยับแค่ตอนโผล่)
              ? AnimatedBuilder(
                  animation: _in,
                  builder: (context, _) => CustomPaint(
                    painter: _QVoiceGearPainter(
                        layer: widget.layer,
                        t: 0.0,
                        still: true,
                        level: -1.0,
                        intro: MediaQuery.of(context).disableAnimations
                            ? 1.0
                            : _in.value),
                  ),
                )
              : AnimatedBuilder(
                  animation: _tick,
                  builder: (context, _) {
                    _QVoiceGearPainter mk(int only) => _QVoiceGearPainter(
                          layer: 2,
                          // ก่อนดาวขึ้นเสร็จ = 0 (ยังไม่มีฟอง)
                          t: math.max(
                              0.0,
                              (_qGearClock.elapsedMilliseconds - _qStoryStart) /
                                  1000.0),
                          still: _still && !widget.listening,
                          level: widget.listening ? erMicLevel.value : -1.0,
                          floor: widget.floor,
                          only: only,
                        );
                    // liquid glass (ผู้ใช้ "Bubble ยังไม่ liquid glass เลย หลังต้องเบลอ"):
                    // ทีละชิ้นจากไกลไปใกล้ = เบลอของจริงข้างหลังตามรูปหน้าชิ้น แล้ววาดชิ้นทับ
                    // ส่วนที่ยังอยู่หลังประตู เบลอเฉพาะในช่องประตู (เหนือแผงการ์ด)
                    final base = mk(-2);
                    return LayoutBuilder(builder: (context, box) {
                      final sz = box.biggest;
                      final open = base.openPath(sz);
                      Widget blur(Path p, double fade) => ClipPath(
                            clipper: _QPathClip(p),
                            child: BackdropFilter(
                              filter: ui.ImageFilter.blur(
                                  sigmaX: 6.0 * fade, sigmaY: 6.0 * fade),
                              child: const SizedBox.expand(),
                            ),
                          );
                      return Stack(fit: StackFit.expand, children: [
                        CustomPaint(painter: base),
                        for (final (kind, ahead, behind, fade)
                            in base.glassItems(sz)) ...[
                          if (behind != null)
                            ClipPath(
                              clipper: _QPathClip(open),
                              child: ClipPath(
                                clipper: _QPathClip(Path()
                                  ..addRect(Rect.fromLTRB(
                                      -1e4, -1e4, 1e4, widget.floor))),
                                child: blur(behind, fade),
                              ),
                            ),
                          if (ahead != null) blur(ahead, fade),
                          CustomPaint(painter: mk(kind)),
                        ],
                      ]);
                    });
                  },
                ),
        ),
      );
}

/// ไอคอนสีของแอป (ผู้ใช้ 2026-11-27 "สีไอคอนของเรานะ"): Material มน สองโทนกรมท่าแบ่งแนวทแยง
/// ซ้ายบนสว่าง #5A69B4 · ขวาล่างเข้ม #2B3F96 (สูตรเดียวกับ _McGIcon ในเมนูใบรับรองแพทย์ ไม่มีกรอบวง)
class _QDuoIcon extends StatelessWidget {
  const _QDuoIcon(this.icon, {this.size = 24.0});
  final IconData icon;
  final double size;
  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_blue3, _blue3, _blue2, _blue2],
          stops: [0.0, 0.5, 0.5, 1.0],
        ).createShader(r),
        child: Icon(icon, size: size, color: Colors.white),
      );
}

/// ไอคอนผู้ใช้อัตโนมัติ (ภาพต้นแบบจากผู้ใช้ 2026-12-25): วงผู้ใช้เลื่อนเข้ามา ทิ้งเงาวงไว้ข้างหลัง
/// สัดส่วนกว้าง : สูง = 35 : 24 · สีกรมท่าของแอปแทนม่วง
class _QAutoUserIcon extends CustomPainter {
  const _QAutoUserIcon();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    final c = Offset(size.width - r, r);
    void dot(double dx, double dy, double k, Color color) => canvas.drawCircle(
        c + Offset(dx * r, dy * r), k * r, Paint()..color = color);
    dot(-0.925, 0.0, 1.0, const Color(0xFFA6B4E0));
    dot(-0.275, 0.0, 1.0, _blue);
    dot(0.0, 0.0, 1.0, Colors.white);
    dot(0.0, -0.36, 0.283, _blue);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: c + Offset(0.0, 0.317 * r),
                width: 1.1 * r,
                height: 0.45 * r),
            Radius.circular(0.225 * r)),
        Paint()..color = _blue);
  }

  @override
  bool shouldRepaint(covariant _QAutoUserIcon old) => false;
}

/// แผงขาวยกลอยในการ์ดอาการสำคัญ: มุมโค้ง 20 · มุมขวาล่างเว้า [bw]×[bh] ร่วมศูนย์กับรอยเว้าของการ์ด
/// (แผงอยู่ห่างขอบการ์ด 12 → มุมนูนปากรอยเว้า 10 · มุมเว้าด้านใน = รอยเว้าสูง − 10) · เงาขึ้นด้านบน + ขอบดำ 7%
class _QNotchPanelPaint extends CustomPainter {
  const _QNotchPanelPaint(this.bw, this.bh);
  final double bw, bh;

  Path _path(Size s) {
    const r = 20.0, rr = 10.0;
    final w = s.width, h = s.height;
    final p = Path()
      ..moveTo(0.0, r)
      ..arcToPoint(const Offset(r, 0.0), radius: const Radius.circular(r))
      ..lineTo(w - r, 0.0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r));
    if (bw > 4.0 && bh > 4.0) {
      final x = w - bw, y = h - bh, qc = bh - rr;
      p
        ..lineTo(w, y - rr)
        ..arcToPoint(Offset(w - rr, y), radius: const Radius.circular(rr))
        ..lineTo(x + qc, y)
        ..arcToPoint(Offset(x, y + qc),
            radius: Radius.circular(qc), clockwise: false)
        ..lineTo(x, h - rr)
        ..arcToPoint(Offset(x - rr, h), radius: const Radius.circular(rr));
    } else {
      p
        ..lineTo(w, h - r)
        ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r));
    }
    return p
      ..lineTo(r, h)
      ..arcToPoint(Offset(0.0, h - r), radius: const Radius.circular(r))
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p = _path(size);
    canvas.drawPath(
        p.shift(const Offset(0.0, -6.0)),
        Paint()
          ..color = const Color(0x14000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14.0));
    canvas.drawPath(p, Paint()..color = Colors.white);
    canvas.drawPath(
        p,
        Paint()
          ..color = const Color(0x12000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0);
  }

  @override
  bool shouldRepaint(covariant _QNotchPanelPaint old) =>
      old.bw != bw || old.bh != bh;
}

/// พื้นการ์ดรูปแฟ้มแบบวาด (ไม่ตัดลูก): ขาว + เส้นขอบดำ 10% ตามรูปแฟ้มของแอป (_qFolderPath)
class _QFolderFill extends CustomPainter {
  const _QFolderFill(this.tab, this.bw, this.bh, {this.edge = true});
  final double tab, bw, bh;
  final bool edge;
  @override
  void paint(Canvas canvas, Size size) {
    final p = _qFolderPath(size, tab, bw: bw, bh: bh);
    canvas.drawPath(p, Paint()..color = _panel);
    if (edge) {
      canvas.drawPath(
          p,
          Paint()
            ..color = const Color(0x1A000000)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0);
    }
  }

  @override
  bool shouldRepaint(covariant _QFolderFill o) =>
      o.tab != tab || o.bw != bw || o.bh != bh || o.edge != edge;
}

/// การ์ดซ้อนเว้ามุมขวาล่าง (การ์ดพิมพ์คำเล่า): ขาว ขอบ 0.5 #DADCE0 ไม่มีเงา · มุมโค้ง 14
/// ห่างขอบการ์ดนอก 8 → มุมนูนปากรอยเว้า 14 (22 − 8) · มุมเว้าด้านใน = รอยเว้าสูง − 14 (ร่วมศูนย์กับปุ่ม)
class _QNotchNestPaint extends CustomPainter {
  const _QNotchNestPaint(this.bw, this.bh);
  final double bw, bh;

  @override
  void paint(Canvas canvas, Size size) {
    const r = 14.0, rr = 14.0;
    final w = size.width, h = size.height;
    final x = w - bw, y = h - bh, qc = bh - rr;
    final p = Path()
      ..moveTo(0.0, r)
      ..arcToPoint(const Offset(r, 0.0), radius: const Radius.circular(r))
      ..lineTo(w - r, 0.0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
      ..lineTo(w, y - rr)
      ..arcToPoint(Offset(w - rr, y), radius: const Radius.circular(rr))
      ..lineTo(x + qc, y)
      ..arcToPoint(Offset(x, y + qc),
          radius: Radius.circular(qc), clockwise: false)
      ..lineTo(x, h - rr)
      ..arcToPoint(Offset(x - rr, h), radius: const Radius.circular(rr))
      ..lineTo(r, h)
      ..arcToPoint(Offset(0.0, h - r), radius: const Radius.circular(r))
      ..close();
    canvas.drawPath(p, Paint()..color = Colors.white);
    canvas.drawPath(
        p,
        Paint()
          ..color = const Color(0xFFDADCE0)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5);
  }

  @override
  bool shouldRepaint(covariant _QNotchNestPaint old) =>
      old.bw != bw || old.bh != bh;
}

/// ส่วนนิ่งของภาพ (ดาว อุโมงค์ เงา) ถ่ายเป็นภาพครั้งเดียวหลัง [readyAfter] แล้ววาดภาพนั้นแทน
/// (วัดบนเว็บ 2026-11-30: ฟองวน 12-20 fps เทียบหน้าอื่น 60 · CPU 90% อยู่ใน CanvasKit
/// เพราะเว็บไม่ cache ภาพของ RepaintBoundary ทุกเฟรมวาดผนังอุโมงค์ 28 ชั้นใหม่หมด)
/// ขนาดเปลี่ยน / hot reload = ถ่ายใหม่ · ใช้ทุกแพลตฟอร์ม
class _QStaticSnap extends StatefulWidget {
  const _QStaticSnap({required this.child, required this.readyAfter});
  final Widget child;
  final Duration readyAfter;
  @override
  State<_QStaticSnap> createState() => _QStaticSnapState();
}

class _QStaticSnapState extends State<_QStaticSnap> {
  final _key = GlobalKey();
  ImageInfo? _snap;
  Size? _snapSize;
  Timer? _t;
  int _gen = 0;

  /// ทิ้งภาพแล้ว = ของข้างในขึ้นใหม่ตั้งแต่ต้น ต้องรอเต็ม [readyAfter] ทุกครั้ง (ถ่ายก่อน = ได้ภาพเปล่า ดาวหาย)
  void _schedule(Duration after) {
    _t?.cancel();
    final gen = ++_gen;
    _t = Timer(after, () async {
      if (!mounted || gen != _gen) return;
      // หน้าถูกบังอยู่ = แอนิเมชันหยุด ยังไม่ขึ้นครบ
      if (!TickerMode.getNotifier(context).value) {
        _schedule(widget.readyAfter);
        return;
      }
      final ro = _key.currentContext?.findRenderObject();
      // (debugNeedsPaint ใช้ไม่ได้ใน release) · ถ่ายหลังขึ้นเสร็จ ภาพนิ่งแล้ว
      if (ro is! RenderRepaintBoundary || !ro.hasSize) {
        _schedule(const Duration(milliseconds: 200));
        return;
      }
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final img = await ro.toImage(pixelRatio: dpr);
      if (!mounted || gen != _gen) {
        img.dispose();
        return;
      }
      setState(() {
        _snap?.dispose();
        _snap = ImageInfo(image: img, scale: dpr);
        _snapSize = ro.size;
      });
    });
  }

  void _drop() {
    _gen++;
    _snap?.dispose();
    _snap = null;
    _snapSize = null;
  }

  @override
  void initState() {
    super.initState();
    _schedule(widget.readyAfter);
  }

  @override
  void reassemble() {
    super.reassemble();
    setState(_drop);
    _schedule(widget.readyAfter);
  }

  @override
  void dispose() {
    _t?.cancel();
    _snap?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final snap = _snap;
        if (snap != null && _snapSize == box.biggest) {
          return RawImage(
              image: snap.image,
              scale: snap.scale,
              width: box.maxWidth,
              height: box.maxHeight,
              fit: BoxFit.fill);
        }
        if (snap != null) {
          // ขนาดเปลี่ยน: กลับไปวาดสด แล้วถ่ายใหม่
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            setState(_drop);
            _schedule(widget.readyAfter);
          });
        }
        return RepaintBoundary(key: _key, child: widget.child);
      });
}

/// ตัดตามรูป [p] (พิกัดของ widget) · ใช้ตัดเบลอฉากหลังตามรูปหน้าฟอง
class _QPathClip extends CustomClipper<Path> {
  const _QPathClip(this.p);
  final Path p;
  @override
  Path getClip(Size size) => p;
  @override
  bool shouldReclip(covariant _QPathClip old) => true;
}

/// ฉากหลังก้อนสีนุ่มของภาพ hero การ์ดอาการสำคัญ (วาดที่ตำแหน่งกล่องภาพ [at] ขนาด [d])
class _QGlassBackdrop extends CustomPainter {
  const _QGlassBackdrop(this.at, this.d);
  final Offset at;
  final double d;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    _QVoiceGearPainter.blobs(canvas, Size(d, d));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QGlassBackdrop old) =>
      old.at != at || old.d != d;
}

/// เรืองแสงสี AI รอบช่องที่ AI เพิ่งเติมให้ (ผู้ใช้ 2026-11-27 เลือก "ช่องที่ถูกเติมเรืองแสง"):
/// ขอบไล่สีฟ้า ม่วง ชมพูหมุนรอบช่อง + แสงฟุ้ง จางเข้า ค้าง แล้วจางออกใน 1.8 วินาที · เล่นครั้งเดียวต่อเวลาที่เติม
/// [at] = เวลาที่ AI เติมช่องนี้ (null/เก่ากว่า 2 วินาที = ไม่เล่น) · [inset] = ระยะที่หักออก (เช่น margin ใต้การ์ด)
class _QAiGlow extends StatefulWidget {
  const _QAiGlow(
      {required this.at,
      required this.child,
      this.radius = 8.0,
      this.inset = EdgeInsets.zero});
  final DateTime? at;
  final Widget child;
  final double radius;
  final EdgeInsets inset;
  @override
  State<_QAiGlow> createState() => _QAiGlowState();
}

class _QAiGlowState extends State<_QAiGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));
  DateTime? _played;

  void _maybePlay() {
    final at = widget.at;
    if (at == null || at == _played) return;
    if (DateTime.now().difference(at).inMilliseconds > 2000) return;
    _played = at;
    _c.forward(from: 0.0);
  }

  @override
  void initState() {
    super.initState();
    _maybePlay();
  }

  @override
  void didUpdateWidget(covariant _QAiGlow old) {
    super.didUpdateWidget(old);
    _maybePlay();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          widget.child,
          Positioned.fill(
            child: Padding(
              padding: widget.inset,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) => _c.value <= 0.0 || _c.value >= 1.0
                      ? const SizedBox()
                      : CustomPaint(
                          painter: _QAiGlowPainter(_c.value, widget.radius)),
                ),
              ),
            ),
          ),
        ],
      );
}

class _QAiGlowPainter extends CustomPainter {
  const _QAiGlowPainter(this.t, this.radius);
  final double t, radius;

  @override
  void paint(Canvas canvas, Size size) {
    double ss(double a, double b, double x) {
      final k = ((x - a) / (b - a)).clamp(0.0, 1.0);
      return k * k * (3.0 - 2.0 * k);
    }

    // เส้นขอบไล่สี AI คม ๆ แบบปุ่ม "AI สรุปงานพยาบาล" (ผู้ใช้ 2026-11-27 แสงฟุ้งเดิม "ไม่เลิศ ไม่ชอบ"):
    // ไม่มีหมอกเบลอ · สีหมุนรอบขอบหนึ่งรอบ จางเข้า ค้าง แล้วจางออก
    final a = ss(0.0, 0.12, t) * (1.0 - ss(0.6, 1.0, t));
    if (a <= 0.0) return;
    final rr = RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(0.5), Radius.circular(radius));
    canvas.saveLayer((Offset.zero & size).inflate(4.0),
        Paint()..color = Colors.black.withValues(alpha: a));
    canvas.drawRRect(
        rr,
        Paint()
          ..shader = SweepGradient(
            transform: GradientRotation(t * math.pi * 2.0),
            colors: const [
              Color(0xFF4285F4),
              Color(0xFF9B72CB),
              Color(0xFFD96570),
              Color(0xFF4285F4),
            ],
          ).createShader(Offset.zero & size)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QAiGlowPainter old) =>
      old.t != t || old.radius != radius;
}

/// คลื่นเสียงจริงในแถบอัดเสียง: แท่งมนขาว ระดับเสียงไมค์ (erMicLevel) ไหลเข้าจากขวา
class _QLiveWave extends StatefulWidget {
  const _QLiveWave({this.color = Colors.white, this.height = 28.0});
  final Color color;
  final double height;
  @override
  State<_QLiveWave> createState() => _QLiveWaveState();
}

class _QLiveWaveState extends State<_QLiveWave> {
  static const _n = 32;
  final List<double> _lv = List.filled(_n, 0.08, growable: true);

  void _tick() {
    if (!mounted) return;
    setState(() {
      _lv.removeAt(0);
      _lv.add((0.1 + erMicLevel.value * 1.5).clamp(0.08, 1.0));
    });
  }

  @override
  void initState() {
    super.initState();
    erMicLevel.addListener(_tick);
  }

  @override
  void dispose() {
    erMicLevel.removeListener(_tick);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size(double.infinity, widget.height),
      painter: _QLiveWavePainter(List.of(_lv), widget.color));
}

class _QLiveWavePainter extends CustomPainter {
  const _QLiveWavePainter(this.v, [this.color = Colors.white]);
  final List<double> v;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final n = v.length, gap = size.width / n, bw = math.min(3.0, gap * 0.5);
    final p = Paint()
      ..strokeWidth = bw
      ..strokeCap = StrokeCap.round;
    final cy = size.height / 2;
    for (var i = 0; i < n; i++) {
      // แท่งเก่าทางซ้ายจางลง
      p.color = color.withValues(alpha: 0.35 + 0.65 * i / (n - 1));
      final hh = math.max(bw, (size.height - bw) * v[i]) / 2;
      final x = gap * (i + 0.5);
      canvas.drawLine(Offset(x, cy - hh), Offset(x, cy + hh), p);
    }
  }

  @override
  bool shouldRepaint(covariant _QLiveWavePainter old) => true;
}

/// จุด 3D (x, y, z) ของภาพ hero
typedef _QV3 = (double, double, double);

/// กล้อง 3D ของภาพ hero: หมุนวัตถุ (ในระนาบ rz → เอนหลัง rx → หันข้าง ry) แล้วฉายแบบ perspective (ระยะกล้อง f)
/// แกนวัตถุ: x ขวา · y ลง · z เข้าหากล้อง · จุดกำเนิด = กลางกล่องภาพ [c]
class _Q3 {
  _Q3(this.c, this.f, {double rx = 0.44, double ry = -0.40, double rz = 0.24}) {
    final cx = math.cos(rx), sx = math.sin(rx);
    final cy = math.cos(ry), sy = math.sin(ry);
    final cz = math.cos(rz), sz = math.sin(rz);
    // M = Ry · Rx · Rz
    m00 = cy * cz + sy * sx * sz;
    m01 = -cy * sz + sy * sx * cz;
    m02 = sy * cx;
    m10 = cx * sz;
    m11 = cx * cz;
    m12 = -sx;
    m20 = -sy * cz + cy * sx * sz;
    m21 = sy * sz + cy * sx * cz;
    m22 = cy * cx;
  }
  final Offset c;
  final double f;
  late final double m00, m01, m02, m10, m11, m12, m20, m21, m22;

  /// ทิศไฟ (ในพิกัดกล้อง): มาจากบนซ้ายด้านหน้า
  static const lx = -0.46, ly = -0.70, lz = 0.55;

  (double, double, double) rot(double x, double y, double z) => (
        m00 * x + m01 * y + m02 * z,
        m10 * x + m11 * y + m12 * z,
        m20 * x + m21 * y + m22 * z
      );

  Offset proj(double x, double y, double z) {
    final (X, Y, Z) = rot(x, y, z);
    final k = f / (f - Z);
    return c + Offset(X * k, Y * k);
  }

  /// ขนาดบนจอของความยาว 1 หน่วยที่ความลึกของจุดนี้
  double scaleAt(double x, double y, double z) => f / (f - rot(x, y, z).$3);

  /// ทิศไฟในพิกัดวัตถุ (Mᵀ · L) สำหรับฉายเงา
  (double, double, double) get lightObj {
    final n = math.sqrt(lx * lx + ly * ly + lz * lz);
    final x = lx / n, y = ly / n, z = lz / n;
    return (
      m00 * x + m10 * y + m20 * z,
      m01 * x + m11 * y + m21 * z,
      m02 * x + m12 * y + m22 * z
    );
  }
}

class _QVoiceGearPainter extends CustomPainter {
  const _QVoiceGearPainter(
      {required this.layer,
      required this.t,
      required this.still,
      required this.level,
      this.intro = 1.0,
      this.floor = 1e4,
      this.only = -1});

  final int layer;
  final bool still;
  final double t;

  /// ไม่ใช้แล้ว คงไว้ให้ hot reload ได้โดยไม่ต้อง restart
  final double intro;

  /// ระดับเสียงไมค์ 0–1 ตอนกำลังฟังจริง · -1 = ไม่ได้ฟัง
  final double level;

  /// ขอบบนของแผงการ์ด (พิกัดในกล่องภาพ)
  final double floor;

  /// ชั้น 2: -1 = วาดทุกอย่าง · -2 = เฉพาะส่วนประกอบ (เงา แสง ประกาย) ไม่วาดชิ้น · 0–2 = วาดเฉพาะชิ้นนั้น
  /// (ชิ้นแยกวาดทีละชิ้นจากไกลไปใกล้ คั่นด้วยเบลอฉากหลังจริงตามรูปหน้าชิ้น ดู _QVoiceGearState)
  final int only;

  // liquid glass (ผู้ใช้ 2026-11-27 "เอาแบบนี้ liquid glass" ref Liquid Glass Recorder):
  // ฉากหลังก้อนสีนุ่ม ฟ้า ม่วง ชมพู (_blobs) · ดาว = กระจกใสหักเหฉากหลัง (ขยาย + เลื่อน) ขอบสะท้อนแสงขาว
  // ฟอง/ไมค์ = แคปซูลกระจกใส หน้าขาวโปร่ง ไอคอน/คลื่นเสียงขาว · ในอุโมงค์ = แสง AI เรืองชมพูกลาง
  static const _ai = [Color(0xFF4285F4), Color(0xFF9B72CB), Color(0xFFD96570)];
  static const _glassA = 1.0;
  static const _rimHi = Color(0x52FFFFFF);
  static const _rimLo = Color(0x1AFFFFFF);
  static const _sideLo = Color(0xFF8FA6E6);
  static const _sideHi = Color(0xFFFFFFFF);
  // ในอุโมงค์ = แสงจากปลายอุโมงค์ (ผู้ใช้ "แสงด้านในแปลก ๆ": เดิมผนังมืดลงตามความลึกแล้วกระโดดเป็นก้นสีชมพูสว่าง)
  // ผนังใกล้ฟ้าม่วงกลาง → ลึกสว่างขึ้นเป็นชมพูอ่อน ต่อเนียนกับขอบก้นอุโมงค์ · ก้น = ชมพูเกือบขาวกลาง
  static const _wallNear = Color(0xFF6E7FE0);
  static const _wallFar = Color(0xFFEFB3D6);
  static const _b1Hi = Color(0x66FFFFFF);
  static const _b1Lo = Color(0x24FFFFFF);
  static const _b1SideLo = Color(0x80B9C8F2);
  static const _b1SideHi = Color(0xCCFFFFFF);
  static const _b2Hi = Color(0x66FFFFFF);
  static const _b2Lo = Color(0x24FFFFFF);
  static const _b2SideLo = Color(0x80E2C3D8);
  static const _b2SideHi = Color(0xCCFFFFFF);
  static const _micHi = Color(0x66FFFFFF);
  static const _micLo = Color(0x24FFFFFF);
  static const _micInk = Color(0xFFFFFFFF);

  /// ฉากหลังแสงนวลหลังดาว (พิกัดกล่องภาพ) ใช้ทั้งฉากหลังการ์ด (_QGlassBackdrop) และภาพหักเหในกระจกดาว
  /// (ผู้ใช้ "ฟุ้งหลังไม่สวย": เดิมก้อนสีใหญ่เข้มกระจายเลยดาว → แสงจางชิดหลังดาว ไล่จางถึงศูนย์ที่ขอบ ดูเป็นดาวเรืองแสง)
  static void blobs(Canvas canvas, Size sz) {
    final u = sz.width / 132.0;
    final c = sz.center(Offset.zero);
    for (final (o, r, col) in const [
      (Offset(-18.0, 12.0), 54.0, Color(0x404285F4)),
      (Offset(20.0, -8.0), 48.0, Color(0x38D96570)),
      (Offset(10.0, 20.0), 40.0, Color(0x309B72CB)),
    ]) {
      final at = c + o * u;
      canvas.drawCircle(
          at,
          r * u,
          Paint()
            ..shader = RadialGradient(colors: [
              col,
              col.withValues(alpha: col.a * 0.45),
              col.withValues(alpha: 0.0),
            ], stops: const [
              0.0,
              0.5,
              1.0
            ]).createShader(Rect.fromCircle(center: at, radius: r * u)));
    }
  }

  /// ขอบกระจก: แสงฟุ้งขาวด้านใน + เส้นสะท้อนแสง สว่างมุมซ้ายบนและขวาล่าง (แบบ liquid glass)
  static void glassEdge(Canvas canvas, Path p, double u, {Path? clip}) {
    final b = p.getBounds();
    canvas.save();
    canvas.clipPath(clip ?? p);
    canvas.drawPath(
        p,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0 * u
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.0 * u));
    canvas.restore();
    canvas.drawPath(
        p,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              Colors.white.withValues(alpha: 0.25),
              Colors.white.withValues(alpha: 0.2),
              Colors.white.withValues(alpha: 0.9),
            ],
            stops: const [0.0, 0.4, 0.62, 1.0],
          ).createShader(b)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1 * u
          ..strokeJoin = StrokeJoin.round);
  }

  // ไมค์ตอนกำลังฟังจริง = ทึบสี AI ไอคอนขาว
  static const _liveHi = Color(0xFF4285F4);
  static const _liveLo = Color(0xFF9B72CB);

  /// ไล่สี AI ตามตำแหน่ง 0–1 (ฟ้า → ม่วง → ชมพู)
  static Color _aiAt(double x) => x < 0.5
      ? Color.lerp(_ai[0], _ai[1], x * 2.0)!
      : Color.lerp(_ai[1], _ai[2], (x - 0.5) * 2.0)!;

  static Shader _aiShader(Rect r) => const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _ai)
      .createShader(r);
  static const _micR = 12.0, _micT = 6.0;
  static const _bars1 = [.4, .7, .5, .95, .65, .85, .5, .75, .45, .6, .35];
  static const _bars2 = [.45, .8, .55, .95, .6, .75, .4, .6, .35];

  // ขนาดในหน่วยภาพ (กล่องกว้าง 132 หน่วย)
  static const _starS = 127.0, _barW = 38.0; // ดาวยาว · แขนกว้าง
  static const _rimW = 6.0, _rimD = 10.0; // ขอบกรอบกว้าง · หนา
  static const _tunD = 46.0; // อุโมงค์ลึก
  static const _bT = 7.0; // ความหนาฟอง
  static const _b1W = 60.0, _b1H = 30.0, _b2W = 54.0, _b2H = 27.0;

  /// เส้นรอบนอก (หน่วยภาพ จุดกำเนิดกลาง) สุ่มจุดเท่ากันตามความยาว
  static List<Offset> _ring(Path p, int n) {
    final m = p.computeMetrics().first;
    return [
      for (var i = 0; i < n; i++)
        m.getTangentForOffset(m.length * i / n)!.position
    ];
  }

  /// ดาวแห่งชีวิต = แท่งมุมมน 3 แท่งไขว้ 60° (ขอบกรอบหนาเท่ากันทุกด้าน)
  static Path _bars3(double w, double l, double r) {
    Path? p;
    for (var k = 0; k < 3; k++) {
      final b = (Path()
            ..addRRect(RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset.zero, width: w, height: l),
                Radius.circular(r))))
          .transform(Matrix4.rotationZ(k * math.pi / 3.0).storage);
      p = p == null ? b : Path.combine(PathOperation.union, p, b);
    }
    return p!;
  }

  static final List<Offset> _outer = _ring(_bars3(_barW, _starS, 7.0), 320);
  static final List<Offset> _inner =
      _ring(_bars3(_barW - 2.0 * _rimW, _starS - 2.0 * _rimW, 3.0), 320);

  /// ฟองแชท: แคปซูล + หางโค้งต่อเนื่องจากขอบล่าง (ซ้าย = ผู้ป่วย · ขวา = AI)
  static Path _bubblePath(double w, double h, bool tailLeft) {
    final r = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    final body = Path()
      ..addRRect(RRect.fromRectAndRadius(r, Radius.circular(h / 2)));
    final sx = tailLeft ? 1.0 : -1.0;
    final x0 = tailLeft ? r.left : r.right;
    final tail = Path()
      ..moveTo(x0 + sx * w * 0.20, r.bottom - h * 0.30)
      ..quadraticBezierTo(x0 + sx * w * 0.14, r.bottom + h * 0.22,
          x0 - sx * w * 0.02, r.bottom + h * 0.34)
      ..quadraticBezierTo(x0 + sx * w * 0.24, r.bottom + h * 0.30,
          x0 + sx * w * 0.42, r.bottom - h * 0.20)
      ..close();
    return Path.combine(PathOperation.union, body, tail);
  }

  static final List<Offset> _b1Ring = _ring(_bubblePath(_b1W, _b1H, true), 96);
  static final List<Offset> _b2Ring = _ring(_bubblePath(_b2W, _b2H, false), 90);
  static final List<Offset> _micRing = [
    for (var i = 0; i < 48; i++)
      Offset(math.cos(i / 48 * math.pi * 2), math.sin(i / 48 * math.pi * 2)) *
          _micR
  ];

  /// ตัวไมค์ (แคปซูล) บนหน้าปุ่ม
  static final List<Offset> _micCap = _ring(
      Path()
        ..addRRect(RRect.fromRectAndRadius(
            const Rect.fromLTRB(-2.8, -7.5, 2.8, 1.5),
            const Radius.circular(2.8))),
      28);

  /// ชิ้นที่ลอยอยู่เฟรมนี้ เรียงจากไกลไปใกล้: ((ตำแหน่ง, ความลึก, ขนาด), ชนิด 0 ไมค์ 1 ฟองผู้ป่วย 2 ฟอง AI, e)
  List<((Offset, double, double), int, double)> _items() {
    final live = level >= 0.0;
    final p = (still || live) ? 0.5 : (t % 8.0) / 8.0;
    final e0 = _ss(0.0, 0.22, p) * (1.0 - _ss(0.86, 0.98, p));
    final e1 = _ss(0.08, 0.30, p) * (1.0 - _ss(0.82, 0.94, p));
    final e2 = _ss(0.18, 0.40, p) * (1.0 - _ss(0.76, 0.88, p));
    return [
      if (e0 > 0.001) (_pose(const Offset(-40.0, 16.0), 10.0, e0), 0, e0),
      if (e1 > 0.001) (_pose(const Offset(-8.0, -26.0), 16.0, e1), 1, e1),
      if (e2 > 0.001) (_pose(const Offset(26.0, 6.0), 11.0, e2), 2, e2),
    ]..sort((a, b) => a.$1.$2.compareTo(b.$1.$2));
  }

  /// ช่องประตูรูปดาว (พิกัดกล่องภาพ)
  Path openPath(Size sz) {
    final u = sz.width / 132.0;
    return _poly(_Q3(sz.center(Offset.zero), 3.4 * sz.width), u, _inner,
        Offset.zero, 1.0, 0.0);
  }

  /// หน้าชิ้นที่ลอยอยู่ เรียงจากไกลไปใกล้: (ชนิด, ส่วนที่พ้นประตู, ส่วนที่ยังอยู่หลังประตู, ความจาง)
  /// ใช้ตัดเบลอฉากหลังจริง (BackdropFilter) ให้ฟองเป็นกระจกฝ้า · คำนวณแบบเดียวกับหน้าชิ้นใน _slab3d
  List<(int, Path?, Path?, double)> glassItems(Size sz) {
    final u = sz.width / 132.0;
    final q = _Q3(sz.center(Offset.zero), 3.4 * sz.width);
    final out = <(int, Path?, Path?, double)>[];
    for (final ((at, z, k), kind, e) in _items()) {
      final pitch = 1.05 * (1.0 - e);
      final ca = math.cos(pitch), sa = math.sin(pitch);
      final ring = kind == 0 ? _micRing : (kind == 1 ? _b1Ring : _b2Ring);
      final poly = <_QV3>[
        for (final r in ring)
          (
            at.dx * u + r.dx * k * u,
            at.dy * u + r.dy * k * u * ca,
            z * u - r.dy * k * u * sa
          )
      ];
      final (f, b) = _split(poly);
      Path? path(List<_QV3> l) => l.length < 3
          ? null
          : (Path()
            ..addPolygon([for (final v in l) q.proj(v.$1, v.$2, v.$3)], true));
      out.add((kind, path(f), path(b), _ss(0.0, 0.6, e)));
    }
    return out;
  }

  static double _ss(double a, double b, double x) {
    final k = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return k * k * (3.0 - 2.0 * k);
  }

  static double _area(List<Offset> r) {
    var a = 0.0;
    for (var i = 0; i < r.length; i++) {
      final p = r[i], q = r[(i + 1) % r.length];
      a += p.dx * q.dy - q.dx * p.dy;
    }
    return a;
  }

  static Path _poly(
          _Q3 q, double u, List<Offset> ring, Offset at, double k, double z) =>
      Path()
        ..addPolygon([
          for (final p in ring)
            q.proj((at.dx + p.dx * k) * u, (at.dy + p.dy * k) * u, z * u)
        ], true);

  /// ผนังรอบวง (หน่วยภาพ) จาก z = [za] ถึง [zb] · [inward] = หันเข้าใน (ผนังอุโมงค์) · ตัดด้านที่หันหนีกล้อง
  /// คืน (ความลึก, รูป, สี) ให้เรียงวาดไกล→ใกล้
  List<(double, Path, Color)> _walls(
      _Q3 q,
      double u,
      List<Offset> ring,
      Offset at,
      double k,
      double za,
      double zb,
      bool inward,
      Color Function(double lit) shade) {
    final n = ring.length;
    final out = (_area(ring) > 0.0) != inward;
    final pts = [for (final p in ring) (at + p * k) * u];
    final fa = [for (final p in pts) q.proj(p.dx, p.dy, za * u)];
    final fb = [for (final p in pts) q.proj(p.dx, p.dy, zb * u)];
    final ln = math.sqrt(_Q3.lx * _Q3.lx + _Q3.ly * _Q3.ly + _Q3.lz * _Q3.lz);
    final res = <(double, Path, Color)>[];
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final d = pts[j] - pts[i];
      final dl = d.distance;
      if (dl < 1e-6) continue;
      final nx = (out ? d.dy : -d.dy) / dl, ny = (out ? -d.dx : d.dx) / dl;
      final (rx, ry, rz) = q.rot(nx, ny, 0.0);
      final m = (pts[i] + pts[j]) / 2.0;
      final (mx, my, mz) = q.rot(m.dx, m.dy, (za + zb) / 2.0 * u);
      if (rx * -mx + ry * -my + rz * (q.f - mz) <= 0.0) continue;
      final lit =
          ((rx * _Q3.lx + ry * _Q3.ly + rz * _Q3.lz) / ln).clamp(0.0, 1.0);
      res.add((
        mz,
        Path()..addPolygon([fa[i], fa[j], fb[j], fb[i]], true),
        shade(lit)
      ));
    }
    return res;
  }

  void _drawWalls(Canvas canvas, List<(double, Path, Color)> w) {
    w.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, p, col) in w) {
      canvas.drawPath(p, Paint()..color = col);
      canvas.drawPath(
          p,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8);
    }
  }

  /// เงาของเส้นรอบ (ที่ z = [z] หน่วยภาพ) ฉายตามแสงลงระนาบ z = [onto]
  Path _shadow(_Q3 q, double u, List<Offset> ring, Offset at, double k,
      double z, double onto) {
    final (lx, ly, lz) = q.lightObj;
    final pts = <Offset>[];
    for (final p in ring) {
      final o = (at + p * k) * u;
      final s = (z - onto) * u / lz;
      pts.add(q.proj(o.dx - lx * s, o.dy - ly * s, onto * u));
    }
    return Path()..addPolygon(pts, true);
  }

  Paint _grad(Path p, Color hi, Color lo) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [hi, lo],
    ).createShader(p.getBounds());

  /// ท่าชิ้นที่ออกจากอุโมงค์: e 0 = ก้นอุโมงค์ (ไกล เล็ก) · 1 = ลอยตำแหน่งจริงหน้ากรอบ
  /// เคลื่อนเป็นเส้นตรงนุ่ม (ผู้ใช้ 2026-11-27 "ตอนออกมาต้องการให้มัน linear smooth"):
  /// ตำแหน่ง ความลึก ขนาด ไปพร้อมกันด้วยค่าเดียว ไม่เด้งเกิน · จังหวะเร่ง/ผ่อนนุ่มมาจาก e (smoothstep)
  (Offset, double, double) _pose(Offset to, double zTo, double e) {
    final z = -_tunD + 4.0 + (zTo + _tunD - 4.0) * e;
    final at = Offset.lerp(const Offset(0.0, 6.0), to, e)!;
    return (at, z, 0.7 + 0.3 * e);
  }

  /// แบ่งรูปหลายเหลี่ยม 3D (พิกัดวัตถุ px) ด้วยระนาบประตู z = 0 → (ส่วนที่พ้นประตู, ส่วนที่ยังอยู่หลังประตู)
  static (List<_QV3>, List<_QV3>) _split(List<_QV3> poly) {
    final f = <_QV3>[], b = <_QV3>[];
    for (var i = 0; i < poly.length; i++) {
      final p = poly[i], r = poly[(i + 1) % poly.length];
      final pf = p.$3 >= 0.0, rf = r.$3 >= 0.0;
      (pf ? f : b).add(p);
      if (pf != rf) {
        final k = p.$3 / (p.$3 - r.$3);
        final m = (p.$1 + (r.$1 - p.$1) * k, p.$2 + (r.$2 - p.$2) * k, 0.0);
        f.add(m);
        b.add(m);
      }
    }
    return (f, b);
  }

  /// วัตถุนูน 3D (ฟองแชท/ปุ่มไมค์) ที่ผ่านระนาบประตูได้จริง: เงย [pitch] รอบแกนนอนกลางชิ้น (> 0 = ขอบบนเข้าหากล้อง)
  /// ทุกหน้า (ด้านข้าง หน้าชิ้น ลายบนหน้า) ถูกตัดด้วยระนาบ z = 0 ทุกเฟรม:
  /// ส่วนหลังระนาบเห็นผ่านช่องดาวเท่านั้น · ส่วนที่พ้นแล้วเห็นเต็ม → เผยต่อเนื่องตามเส้นตัด ไม่มีรอยกวาด
  /// [content] วาดลายบนหน้าชิ้น: ให้จุดบนหน้า (หน่วยภาพ สัมพัทธ์กลางชิ้น) → เติมรูป / ลากเส้น
  void _slab3d(
      Canvas canvas,
      _Q3 q,
      double u,
      Path open,
      List<Offset> ring,
      Offset at,
      double k,
      double zf,
      double pitch,
      double thick,
      Color hi,
      Color lo,
      Color sLo,
      Color sHi,
      void Function(
              void Function(List<Offset> poly, Paint paint) fill,
              void Function(Offset a, Offset b, double width, [Color? color])
                  line)
          content) {
    final ca = math.cos(pitch), sa = math.sin(pitch);
    _QV3 loc(double x, double y, double z) =>
        (at.dx * u + x, at.dy * u + y * ca + z * sa, zf * u - y * sa + z * ca);
    _QV3 face(Offset p) => loc(p.dx * k * u, p.dy * k * u, 0.0);
    Offset pj(_QV3 v) => q.proj(v.$1, v.$2, v.$3);
    Path path(List<_QV3> poly) =>
        Path()..addPolygon([for (final v in poly) pj(v)], true);
    final n = ring.length;
    final cw = _area(ring) > 0.0;
    final fr = [for (final p in ring) face(p)];
    final bk = [
      for (final p in ring) loc(p.dx * k * u, p.dy * k * u, -thick * u)
    ];
    final ln = math.sqrt(_Q3.lx * _Q3.lx + _Q3.ly * _Q3.ly + _Q3.lz * _Q3.lz);
    bool facing(_QV3 nrm, _QV3 c) {
      final (rx, ry, rz) = q.rot(nrm.$1, nrm.$2, nrm.$3);
      final (mx, my, mz) = q.rot(c.$1, c.$2, c.$3);
      return rx * -mx + ry * -my + rz * (q.f - mz) > 0.0;
    }

    double lit(_QV3 nrm) {
      final (rx, ry, rz) = q.rot(nrm.$1, nrm.$2, nrm.$3);
      return ((rx * _Q3.lx + ry * _Q3.ly + rz * _Q3.lz) / ln).clamp(0.0, 1.0);
    }

    // (ความลึก, รูป 3D, สี, เป็นด้านข้าง)
    final faces = <(double, List<_QV3>, Paint, bool)>[];
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final d = ring[j] - ring[i];
      final dl = d.distance;
      if (dl < 1e-6) continue;
      final nx = (cw ? d.dy : -d.dy) / dl, ny = (cw ? -d.dx : d.dx) / dl;
      final nrm = (nx, ny * ca, -ny * sa);
      final c = (
        (fr[i].$1 + bk[j].$1) / 2.0,
        (fr[i].$2 + bk[j].$2) / 2.0,
        (fr[i].$3 + bk[j].$3) / 2.0
      );
      if (!facing(nrm, c)) continue;
      faces.add((
        q.rot(c.$1, c.$2, c.$3).$3,
        [fr[i], fr[j], bk[j], bk[i]],
        Paint()..color = Color.lerp(sLo, sHi, 0.15 + 0.85 * lit(nrm))!,
        true
      ));
    }
    final fc = loc(0.0, 0.0, 0.0);
    final showFace = facing((0.0, sa, ca), fc);
    if (showFace) faces.add((1e9, fr, _grad(path(fr), hi, lo), false));
    faces.sort((a, b) => a.$1.compareTo(b.$1));
    // ส่วนหลังระนาบ / ส่วนที่พ้นแล้ว: (รูป, สี, ปิดรอยต่อ) และเส้น (จุด, จุด, สี)
    final behind = <(Path, Paint, bool)>[], ahead = <(Path, Paint, bool)>[];
    for (final (_, poly, paint, side) in faces) {
      final (fp, bp) = _split(poly);
      if (bp.length >= 3) behind.add((path(bp), paint, side));
      if (fp.length >= 3) ahead.add((path(fp), paint, side));
    }
    final lBehind = <(Offset, Offset, Paint)>[],
        lAhead = <(Offset, Offset, Paint)>[];
    if (showFace) {
      final sc = q.scaleAt(fc.$1, fc.$2, fc.$3);
      content((poly, paint) {
        final (fp, bp) = _split([for (final p in poly) face(p)]);
        if (bp.length >= 3) behind.add((path(bp), paint, false));
        if (fp.length >= 3) ahead.add((path(fp), paint, false));
      }, (a0, b0, width, [color]) {
        final a = face(a0), b = face(b0);
        final paint = Paint()
          ..color = color ?? Colors.white
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width * u * k * sc;
        if (a.$3 >= 0.0 && b.$3 >= 0.0) {
          lAhead.add((pj(a), pj(b), paint));
        } else if (a.$3 < 0.0 && b.$3 < 0.0) {
          lBehind.add((pj(a), pj(b), paint));
        } else {
          final kk = a.$3 / (a.$3 - b.$3);
          final m = (a.$1 + (b.$1 - a.$1) * kk, a.$2 + (b.$2 - a.$2) * kk, 0.0);
          final (fa, ba) = a.$3 >= 0.0 ? (a, b) : (b, a);
          lAhead.add((pj(fa), pj(m), paint));
          lBehind.add((pj(m), pj(ba), paint));
        }
      });
    }
    void draw(
        List<(Path, Paint, bool)> list, List<(Offset, Offset, Paint)> lines) {
      for (final (p, paint, side) in list) {
        canvas.drawPath(p, paint);
        // หน้าชิ้น (ไล่สี): เงาวาวกระจกจากมุมซ้ายบน + ขอบสว่าง
        // หน้าชิ้น (ไล่สี) = กระจก: แสงฟุ้งขอบใน + เส้นสะท้อนแสง
        if (!side && paint.shader != null) glassEdge(canvas, p, u);
        // ด้านข้างโปร่ง: ไม่ลากเส้นปิดรอยต่อ (ซ้อนกันเป็นเส้นเข้ม)
        if (side && paint.color.a > 0.99) {
          // ปิดรอยต่อระหว่างชิ้นด้านข้าง
          canvas.drawPath(
              p,
              Paint()
                ..color = paint.color
                ..style = PaintingStyle.stroke
                ..strokeWidth = 0.8);
        }
      }
      for (final (a, b, paint) in lines) {
        canvas.drawLine(a, b, paint);
      }
    }

    if (behind.isNotEmpty || lBehind.isNotEmpty) {
      canvas.save();
      canvas.clipPath(open);
      canvas.clipRect(Rect.fromLTRB(-1e4, -1e4, 1e4, floor));
      draw(behind, lBehind);
      canvas.restore();
    }
    draw(ahead, lAhead);
  }

  @override
  void paint(Canvas canvas, Size sz) {
    // ประตูมิติเปิด (ผู้ใช้ 2026-11-27 "เพิ่ม appear motion ให้ shape ER" → รอบแรกหมุน/ขยาย 2D "ไม่เลิศ"):
    // [intro] 0 → 1 · ดาวหมุนรอบแกนตัวเองบนพื้นเอียงแบบเหรียญ (3D จริง) + ขยายเด้ง + จางเข้า
    // → ช่องประตูเปิดจากกลางแบบม่านตา (ตอนแรกหน้าดาวทึบทั้งดวง) + แสง AI วาบออกจากช่อง
    final a = layer == 2 ? 1.0 : intro.clamp(0.0, 1.0);
    double seg(double from, double len) => ((a - from) / len).clamp(0.0, 1.0);
    final grow = 0.35 + 0.65 * Curves.easeOutBack.transform(seg(0.0, 0.6));
    final spin = 1.5 * (1.0 - Curves.easeOutCubic.transform(seg(0.0, 0.7)));
    final iris = Curves.easeOutCubic.transform(seg(0.38, 0.5));
    final u = sz.width / 132.0 * grow;
    final q = _Q3(sz.center(Offset.zero), 3.4 * sz.width, rz: 0.24 + spin);
    final open = _poly(q, u, _inner, Offset.zero, iris, 0.0);
    final fadeIn = seg(0.0, 0.22);
    if (layer != 2 && a < 1.0) {
      canvas.saveLayer(
          null, Paint()..color = Colors.black.withValues(alpha: fadeIn));
      _paintStar(canvas, sz, u, q, open, iris, a);
      canvas.restore();
      return;
    }
    _paintStar(canvas, sz, u, q, open, iris, a);
  }

  void _paintStar(Canvas canvas, Size sz, double u, _Q3 q, Path open,
      double iris, double a) {
    if (layer == 1 && iris <= 0.0) return;
    if (layer == 0) {
      // เงากรอบตกบนฉากหลัง (ฉากอยู่ลึกหลังกรอบ)
      canvas.drawPath(
          _shadow(q, u, _outer, Offset.zero, 1.0, -_rimD, -_rimD - 30.0),
          Paint()
            ..color = const Color(0xFF2B3F96).withValues(alpha: 0.12)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6.0 * u));
      return;
    }
    if (layer == 1) {
      // ---- ในอุโมงค์ (เห็นผ่านช่องรูปดาวเท่านั้น): ผนังด้านในไล่จากเทากลาง (ใกล้) ไปเข้ม (ไกล) ไม่มีสีขาว (ผู้ใช้ "เอาสีขาว ๆ ออก")
      canvas.save();
      canvas.clipPath(open);
      final far = _poly(q, u, _inner, Offset.zero, iris, -_tunD);
      final fb = far.getBounds();
      canvas.drawPath(
          far,
          Paint()
            ..shader = RadialGradient(
              colors: const [
                Color(0xFFFFF1F6),
                Color(0xFFFAC8DF),
                Color(0xFFEFB3D6)
              ],
              stops: const [0.0, 0.55, 1.0],
            ).createShader(Rect.fromCircle(
                center: fb.center, radius: fb.longestSide * 0.55)));
      // แบ่งถี่ให้ไล่สีผนังเนียน (9 ชิ้นเห็นเป็นแถบขั้นบันได) · ชั้นนี้วาดครั้งเดียว
      const seg = 28;
      final w = <(double, Path, Color)>[];
      for (var i = 0; i < seg; i++) {
        final za = -_tunD * i / seg, zb = -_tunD * (i + 1) / seg;
        final d = (i + 0.5) / seg;
        final base =
            Color.lerp(_wallNear, _wallFar, Curves.easeIn.transform(d))!;
        w.addAll(_walls(
            q,
            u,
            _inner,
            Offset.zero,
            iris,
            za,
            zb,
            true,
            // ยิ่งลึกยิ่งเรือง: เงาตามมุมผนังจางลงตามความลึก
            (lit) => Color.lerp(const Color(0xFF4A4FC2), base,
                (0.55 + 0.45 * lit) * (1.0 - d) + d)!));
      }
      _drawWalls(canvas, w);
      canvas.restore();
      return;
    }
    if (layer == 3) {
      // ---- กรอบรูปดาว = กระจกใส: ด้านข้าง (ความหนากระจก) โปร่ง · หน้ากรอบหักเหฉากหลัง (ขยาย + เลื่อน) + ฝ้าขาวบาง
      // + ขอบสะท้อนแสงขาว (ขอบนอกและขอบช่องประตู)
      canvas.saveLayer(
          null, Paint()..color = Colors.black.withValues(alpha: 0.5));
      _drawWalls(
          canvas,
          _walls(q, u, _outer, Offset.zero, 1.0, 0.0, -_rimD, false,
              (lit) => Color.lerp(_sideLo, _sideHi, 0.2 + 0.8 * lit)!));
      canvas.restore();
      final outer = _poly(q, u, _outer, Offset.zero, 1.0, 0.0);
      final rim = Path.combine(PathOperation.difference, outer, open);
      final c = sz.center(Offset.zero);
      canvas.save();
      canvas.clipPath(rim);
      canvas.translate(c.dx - 3.0 * u, c.dy - 3.0 * u);
      canvas.scale(1.12);
      canvas.translate(-c.dx, -c.dy);
      blobs(canvas, sz);
      canvas.restore();
      canvas.drawPath(rim, _grad(outer, _rimHi, _rimLo));
      glassEdge(canvas, outer, u, clip: rim);
      if (iris > 0.0) glassEdge(canvas, open, u, clip: rim);
      // แสง AI วาบออกจากช่องตอนประตูเปิด
      final flash = math.sin(math.pi * ((a - 0.42) / 0.5).clamp(0.0, 1.0));
      if (flash > 0.0) {
        final oc = open.getBounds().center;
        final rr = (18.0 + 46.0 * iris) * u;
        canvas.drawCircle(
            oc,
            rr,
            Paint()
              ..shader = RadialGradient(colors: [
                Colors.white.withValues(alpha: 0.85 * flash),
                const Color(0xFFF5A3C7).withValues(alpha: 0.45 * flash),
                const Color(0xFF9B72CB).withValues(alpha: 0.0),
              ], stops: const [
                0.0,
                0.4,
                1.0
              ]).createShader(Rect.fromCircle(center: oc, radius: rr)));
      }
      return;
    }

    // ================= ชั้นที่ออกมา: ฟองแชทโผล่จากประตูแล้ววน =================
    // (ผู้ใช้ 2026-11-27 "story ซับซ้อนไป เอาแค่ให้มันโผล่ออกมาแล้วก็ loop") วนทุก 8 วินาที:
    // ฟองผู้ป่วยโผล่ → ฟอง AI โผล่ตาม → ลอยค้าง คลื่นเสียงขยับ → กลับเข้าประตูทีละอัน → ว่างครู่หนึ่ง
    // ตอนผ่านประตูฟองเงยขอบบนนำออกมาก่อนแล้วค่อยตั้งตรง ตัดด้วยระนาบประตูจริงทุกเฟรม (ผู้ใช้ "ตอนโผล่ยังไม่เนียน")
    // นิ่ง (มีคำเล่าแล้ว/ปิดแอนิเมชัน) = ทั้งสองฟองลอยอยู่ · กำลังฟังจริง = ฟองผู้ป่วยขยับตามเสียงไมค์
    final live = level >= 0.0;
    final p = (still || live) ? 0.5 : (t % 8.0) / 8.0;
    // ไมค์ออกก่อน เข้าเป็นอันสุดท้าย (ผู้ใช้ "เอาไอคอนไมค์มาใส่ด้วย") · ฟองผู้ป่วย · ฟอง AI
    final sink = _ss(0.78, 0.95, p);
    final talk1 = live
        ? (0.25 + 1.6 * level).clamp(0.0, 1.0)
        : (still ? 0.6 : 0.5 + 0.5 * math.sin(t * 1.6));
    final talk2 = live ? 0.3 : (still ? 0.6 : 0.5 - 0.5 * math.sin(t * 1.6));
    final base = only == -1 || only == -2;
    final items = [
      for (final it in _items())
        if (only == -1 || only == it.$2) it
    ];
    List<Offset> ringOf(int kind) =>
        kind == 0 ? _micRing : (kind == 1 ? _b1Ring : _b2Ring);

    // กำลังฟังจริง: ในประตูสว่างขึ้นตามเสียงพูด (เทาอ่อน ไม่ใช่ขาว) · ไม่ระบายลงบนแผงการ์ด
    if (base && live && level > 0.02) {
      final ob = open.getBounds();
      canvas.save();
      canvas.clipPath(open);
      canvas.clipRect(Rect.fromLTRB(-1e4, -1e4, 1e4, floor));
      canvas.drawRect(
          ob,
          Paint()
            ..shader = RadialGradient(colors: [
              const Color(0xFFC4C4C4)
                  .withValues(alpha: 0.8 * level.clamp(0.0, 1.0)),
              const Color(0xFFC4C4C4).withValues(alpha: 0.0),
            ]).createShader(Rect.fromCircle(
                center: ob.center + Offset(4.0 * u, 6.0 * u),
                radius: ob.shortestSide * 0.6)));
      canvas.restore();
    }

    // เงาบนขอบกรอบ: ค่อย ๆ เข้มขึ้นเมื่อชิ้นพ้นประตูหมดแล้ว
    final outer = _poly(q, u, _outer, Offset.zero, 1.0, 0.0);
    canvas.save();
    canvas.clipPath(Path.combine(PathOperation.difference, outer, open));
    for (final ((at, z, k), kind, e)
        in base ? _items() : <((Offset, double, double), int, double)>[]) {
      final a = 0.20 * _ss(0.8, 1.0, e);
      if (a <= 0.001) continue;
      canvas.drawPath(
          _shadow(
              q, u, ringOf(kind), at, k, z - (kind == 0 ? _micT : _bT), 0.0),
          Paint()
            ..color = Colors.black.withValues(alpha: a)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3.0 * u));
    }
    canvas.restore();

    for (final ((at, z, k), kind, e)
        in only == -2 ? <((Offset, double, double), int, double)>[] : items) {
      // เงยราว 60° ตอนอยู่ก้นอุโมงค์ → ตั้งตรงเมื่อออกมาลอยแล้ว
      final pitch = 1.05 * (1.0 - e);
      // ค่อย ๆ จางเข้าตอนโผล่ / จางออกตอนกลับเข้าประตู (ผู้ใช้ "ตอน appear เอาให้มันโผล่ fade ออกมา")
      final fade = _ss(0.0, 0.6, e);
      // กระจก: ทุกชิ้นวาดบนชั้นโปร่ง (รวมการจางตอนโผล่)
      const layered = true;
      canvas.saveLayer(null,
          Paint()..color = Colors.black.withValues(alpha: fade * _glassA));
      if (kind == 0) {
        // ---- ปุ่มไมค์ทรงกระบอก: ปกติหน้าขาวไอคอนเทาเข้ม · กำลังฟังจริง = เปิด (หน้าเทาเข้ม ไอคอนขาว)
        // + วงกระเพื่อมสองชั้นขยายตามระดับเสียง
        final inkC = live ? Colors.white : _micInk;
        if (live) {
          for (var r = 0; r < 2; r++) {
            final fr = (t * 0.9 + r * 0.5) % 1.0;
            canvas.drawPath(
                _poly(q, u, _micRing, at, k * (1.0 + 0.9 * fr), z),
                Paint()
                  ..color = Colors.black.withValues(
                      alpha: (1.0 - fr) * (0.12 + 0.3 * level.clamp(0.0, 1.0)))
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 1.6 * u);
          }
        }
        _slab3d(
            canvas,
            q,
            u,
            open,
            _micRing,
            at,
            k,
            z,
            pitch,
            _micT,
            live ? _liveHi : _micHi,
            live ? _liveLo : _micLo,
            _sideLo,
            _sideHi, (fill, line) {
          fill(_micCap, Paint()..color = inkC);
          for (var i = 0; i < 12; i++) {
            final a0 = i / 12 * math.pi, a1 = (i + 1) / 12 * math.pi;
            line(
                Offset(5.0 * math.cos(a0), -1.0 + 5.0 * math.sin(a0)),
                Offset(5.0 * math.cos(a1), -1.0 + 5.0 * math.sin(a1)),
                1.5,
                inkC);
          }
          line(const Offset(0.0, 4.0), const Offset(0.0, 6.5), 1.5, inkC);
          line(const Offset(-2.8, 6.5), const Offset(2.8, 6.5), 1.5, inkC);
        });
        if (layered) canvas.restore();
        continue;
      }
      // ---- ฟองแชท + คลื่นเสียงขาว (สองฟองคุยสลับกันเบา ๆ)
      final b1 = kind == 1;
      final w = b1 ? _b1W : _b2W, h = b1 ? _b1H : _b2H;
      final bars = b1 ? _bars1 : _bars2;
      final talk = b1 ? talk1 : talk2;
      final maxH = b1 ? 17.0 : 14.0;
      _slab3d(
          canvas,
          q,
          u,
          open,
          ringOf(kind),
          at,
          k,
          z,
          pitch,
          _bT,
          b1 ? _b1Hi : _b2Hi,
          b1 ? _b1Lo : _b2Lo,
          b1 ? _b1SideLo : _b2SideLo,
          b1 ? _b1SideHi : _b2SideHi, (fill, line) {
        final x0 = -w / 2 + h * 0.42, x1 = w / 2 - h * 0.42;
        final step = (x1 - x0) / (bars.length - 1);
        for (var i = 0; i < bars.length; i++) {
          final jj = still ? 1.0 : (0.6 + 0.4 * math.sin(t * 9.0 + i * 1.3));
          final hh = maxH * bars[i] * (0.4 + 0.6 * talk * jj);
          final x = x0 + step * i;
          // คลื่นเสียงขาวบนกระจก + เงาจางใต้เส้น (อ่านออกบนฉากหลังสีอ่อน)
          line(Offset(x + 0.3, -hh / 2 + 0.8), Offset(x + 0.3, hh / 2 + 0.8),
              2.4, const Color(0x332B3F96));
          line(Offset(x, -hh / 2), Offset(x, hh / 2), 2.2);
        }
      });
      if (layered) canvas.restore();
    }

    // ---- ประกาย 4 แฉกแบนรอบภาพ: ขึ้นตามฟอง หายตอนฟองกลับเข้าประตู
    if (!base) return;
    final c = sz.center(Offset.zero);
    final glow = still ? 1.0 : _ss(0.05, 0.25, p) * (1.0 - sink);
    void spark(Offset o, double r) {
      if (r <= 0.0) return;
      final qq = r * 0.22;
      canvas.drawPath(
          Path()
            ..moveTo(o.dx, o.dy - r)
            ..quadraticBezierTo(o.dx + qq, o.dy - qq, o.dx + r, o.dy)
            ..quadraticBezierTo(o.dx + qq, o.dy + qq, o.dx, o.dy + r)
            ..quadraticBezierTo(o.dx - qq, o.dy + qq, o.dx - r, o.dy)
            ..quadraticBezierTo(o.dx - qq, o.dy - qq, o.dx, o.dy - r)
            ..close(),
          Paint()..shader = _aiShader(Rect.fromCircle(center: o, radius: r)));
    }

    final tw = still ? 0.0 : math.sin(t * 2.6);
    // ประกายบนซ้ายเอาออก (ผู้ใช้ 2026-11-27 "เอาดาวบนซ้ายออก")
    spark(c + Offset(66.0 * u, -52.0 * u), 8.5 * u * glow * (1.0 - 0.16 * tw));
    spark(c + Offset(-74.0 * u, 6.0 * u), 7.0 * u * glow * (1.0 + 0.12 * tw));
  }

  @override
  bool shouldRepaint(covariant _QVoiceGearPainter o) =>
      o.t != t ||
      o.level != level ||
      o.still != still ||
      o.layer != layer ||
      o.intro != intro;
}

/// ไอคอนผู้ช่วย AI (ผู้ใช้ 2026-11-27 "วาดไอคอนนี้ เปลี่ยน nested icon เป็น spark"):
/// duotone กรมท่า: ฟองคำพูดโทนอ่อน (หางมุมซ้ายล่าง) + spark 4 แฉกโทนเข้มซ้อนมุมขวาล่าง
class _QAiBubble extends StatelessWidget {
  const _QAiBubble({this.size = 20.0});
  final double size;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _QAiBubblePainter());
}

class _QAiBubblePainter extends CustomPainter {
  const _QAiBubblePainter();

  @override
  void paint(Canvas canvas, Size sz) {
    final w = sz.width, h = sz.height;
    // duotone (ผู้ใช้ 2026-11-27 "อยากได้แบบ duotone"): สีเดียวสองโทนตามกฎไอคอนกรมท่าของแอป
    // ชั้นรอง = ฟองคำพูด กรมท่าโปร่ง 32% · ชั้นหลัก = spark กรมท่าทึบ · ช่องขาวคั่นสองชั้น
    const ink = Color(0xFF2B3F96);
    final bubble = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.04, h * 0.08, w * 0.82, h * 0.66),
          Radius.circular(w * 0.32)))
      ..moveTo(w * 0.18, h * 0.62)
      ..lineTo(w * 0.10, h * 0.92)
      ..lineTo(w * 0.42, h * 0.70)
      ..close();
    canvas.drawPath(bubble, Paint()..color = ink.withValues(alpha: 0.32));
    final c = Offset(w * 0.68, h * 0.66), r = w * 0.31, k = r * 0.16;
    final spark = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + k, c.dy - k, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + k, c.dy + k, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - k, c.dy + k, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - k, c.dy - k, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(
        spark,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.08
          ..strokeJoin = StrokeJoin.round);
    canvas.drawPath(spark, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(covariant _QAiBubblePainter old) => false;
}

/// ซักประวัติ (มือถือ): ข้อความที่วิเคราะห์หาอาการไปแล้ว (จากจุดส่งตรวจ + อาการเพิ่มเติม) · เปลี่ยน = วิเคราะห์ใหม่
String _qCcHxSrc = '';

/// มือถือ: ไอคอนอาการสำคัญ Solar Linear ชุดเดียว (ชื่อใน _solarIcons) · ผู้ใช้ 2026-12-17 "icon ไม่เลิศ"
const Map<String, String> _qCcSolar = {
  'หมดสติ': 'sol-cc-sleeping',
  'เจ็บหน้าอก': 'sol-cc-heart-pulse',
  'หายใจไม่ออก': 'sol-cc-wind',
  'แขนขาอ่อนแรง': 'sol-cc-accessibility',
  'ชัก': 'sol-cc-bolt',
  'เลือดออกมาก': 'sol-cc-waterdrop',
  'อุบัติเหตุรุนแรง': 'sol-cc-car',
  'สัตว์มีพิษกัด': 'sol-cc-bug',
  'ไข้': 'sol-cc-thermometer',
  'ปวดท้อง': 'sol-cc-sad-circle',
  'เวียนศีรษะ': 'sol-cc-tornado',
  'แผล/บาดเจ็บ': 'sol-cc-medical-kit',
  'ปวดศีรษะ': 'sol-cc-confounded-circle',
  'แพ้ยา/แพ้อาหาร': 'sol-cc-pill',
};

/// ไอคอนอาการสำคัญ (แผ่นสติกเกอร์อาการในโน้ต)
const Map<String, IconData> _qCcIcons = {
  'หมดสติ': Icons.airline_seat_flat_rounded,
  'เจ็บหน้าอก': Icons.favorite_border_rounded,
  'หายใจไม่ออก': Icons.air_rounded,
  'แขนขาอ่อนแรง': Icons.accessibility_new_rounded,
  'ชัก': Icons.bolt_rounded,
  'เลือดออกมาก': Icons.water_drop_outlined,
  'อุบัติเหตุรุนแรง': Icons.car_crash_outlined,
  'สัตว์มีพิษกัด': Icons.pest_control_outlined,
  'ไข้': Icons.thermostat_rounded,
  'ปวดท้อง': Icons.sick_outlined,
  'เวียนศีรษะ': Icons.cyclone_rounded,
  'แผล/บาดเจ็บ': Icons.healing_outlined,
  'ปวดศีรษะ': Icons.psychology_alt_outlined,
  'แพ้ยา/แพ้อาหาร': Icons.no_food_outlined,
};

extension _QuickRegisterPart on _ErFlowHomeWidgetState {
  /// ปฏิเสธ = คำอยู่ถัดจาก "ไม่ / ไม่มี / ไม่ได้ / ปฏิเสธ" (+ "อาการ") ทันที · "ไม่สบาย เจ็บหน้าอก" ยังนับ
  bool _qCcNegated(String pre) =>
      const ['ไม่', 'ไม่มี', 'ไม่ได้', 'ปฏิเสธ'].any((w) =>
          pre.endsWith(w) || pre.endsWith('$wอาการ') || pre.endsWith('$wการ'));

  /// กฎคำ: คืนตัวเลือกที่พบในคำเล่า (ข้ามคำที่ถูกปฏิเสธ) + คะแนนปวด "ปวด 7/10"
  List<String> _qCcRulePicks(String text) {
    final t = text.toLowerCase().replaceAll(' ', '');
    bool hit(String w) {
      var i = t.indexOf(w);
      while (i >= 0) {
        final skip = (_qCcSkip[w] ?? const <String>[]).any((c) {
          final o = c.indexOf(w);
          return i - o >= 0 && t.startsWith(c, i - o);
        });
        if (!skip && !_qCcNegated(t.substring((i - 14).clamp(0, i), i))) {
          return true;
        }
        i = t.indexOf(w, i + w.length);
      }
      return false;
    }

    final out = <String>[
      for (final (words, picks) in _qCcRules)
        if (words.any(hit)) ...picks,
    ];
    // มี /10 กำกับ = เว้นตำแหน่งที่ปวดไว้ก่อนตัวเลขได้ ("ปวดท้องด้านขวา 8/10") · ไม่ใช่วันที่ ("ตั้งแต่ 5/10")
    final m =
        RegExp(r'(?:ปวด|เจ็บ|pain)(?:(?!ตั้งแต่|วันที่|เมื่อ|gcs)\D){0,40}?(\d{1,2})\s*(?:/\s*10(?![\d/])|เต็ม\s*10)')
                .firstMatch(text.toLowerCase()) ??
            RegExp(r'(?:ปวด|เจ็บ|pain)(?:(?!gcs)\D){0,8}?(\d{1,2})\s*คะแนน')
                .firstMatch(text.toLowerCase());
    // พูดเป็นคำ: "ปวดแปดเต็มสิบ" ต้องมี เต็มสิบ/คะแนน กำกับ ("ปวดมาตั้งแต่เจ็ดโมง" ไม่ใช่คะแนน)
    const nums = [
      'ศูนย์', 'หนึ่ง', 'สอง', 'สาม', 'สี่', 'ห้า', //
      'หก', 'เจ็ด', 'แปด', 'เก้า', 'สิบ'
    ];
    final w =
        RegExp('(?:ปวด|เจ็บ)(?:ระดับ|ประมาณ|คะแนน|ที่)*(${nums.join('|')})'
                '(?:(?:เต็ม|จาก|ทับ|/)(?:สิบ|10)|คะแนน)')
            .firstMatch(t);
    final n = m != null
        ? int.tryParse(m.group(1)!)
        : w == null
            ? null
            : nums.indexOf(w.group(1)!);
    if (n != null && n <= 10) out.add('pain:$n');
    // สัญญาณชีพจากคำเล่า (ผู้ใช้ 2026-11-27 "v/s ก็ต้องเลือกให้ด้วยสิ"): ต้องมีชื่อค่าอยู่หน้าตัวเลข · ค่านอกช่วงไม่เอา
    final bp = RegExp(
            r'(?:ความดัน(?:โลหิต)?|bp)\D{0,8}?(\d{2,3})\s*/\s*(\d{2,3})',
            caseSensitive: false)
        .firstMatch(text);
    if (bp != null) {
      final sb = int.parse(bp.group(1)!), db = int.parse(bp.group(2)!);
      if (sb >= 50 && sb <= 260 && db >= 20 && db <= 160 && db < sb) {
        out
          ..add('vs:sbp:$sb')
          ..add('vs:dbp:$db');
      }
    }
    void num(String key, String re, double lo, double hi) {
      final x = RegExp(re, caseSensitive: false).firstMatch(text);
      final v = x == null ? null : double.tryParse(x.group(1)!);
      if (v != null && v >= lo && v <= hi) {
        out.add('vs:$key:${v == v.roundToDouble() ? v.round() : v}');
      }
    }

    num('hr', r'(?:ชีพจร|หัวใจเต้น|\bhr\b|\bpr\b|pulse)\D{0,8}?(\d{2,3})', 20,
        250);
    num(
        'rr',
        r'(?:หายใจ|\brr\b)\D{0,10}?(\d{1,2})\s*(?:ครั้ง|/\s*(?:นาที|min))',
        4,
        70);
    num('bt', r'(?:ไข้|อุณหภูมิ|\bbt\b|temp)\D{0,8}?(\d{2}(?:\.\d)?)', 34, 43);
    num('spo2', r'(?:spo2|spo₂|\bsat|ออกซิเจน)\D{0,8}?(\d{2,3})', 50, 100);
    num('dtx', r'(?:dtx|น้ำตาล)\D{0,8}?(\d{2,3})', 20, 700);
    // GCS: วลีที่บอกระดับชัดเท่านั้น (ทำตามคำสั่งไม่ได้เฉย ๆ ยังไม่รู้ M ไม่เดา) · องค์ประกอบละ 1 ค่า (แรกสุดชนะ)
    for (final (lv, words) in _qGcsRules) {
      if (words.any(hit)) out.add('gcs:$lv');
    }
    // ความรู้สึกตัว: หนักสุดก่อน (ซึม + สับสน = ซึม)
    for (final (lv, words) in _qLocRules) {
      if (words.any(hit)) out.add('loc:$lv');
    }
    return out;
  }

  /// ประเภทผู้ป่วยตามชิปอาการ: อาการวิกฤตทางอายุรกรรม = ฉุกเฉิน · อุบัติเหตุรุนแรง/สัตว์มีพิษ = อุบัติเหตุ
  /// (แผล/บาดเจ็บเฉย ๆ ไม่สรุปเป็นอุบัติเหตุ: อาจเป็นแผลกดทับ/แผลผ่าตัด)
  Set<String> _qCcTypesOf(Iterable<String> picks) {
    const med = {
      'cc:หมดสติ',
      'cc:เจ็บหน้าอก',
      'cc:หายใจไม่ออก',
      'cc:แขนขาอ่อนแรง',
      'cc:ชัก',
      'cc:เลือดออกมาก'
    };
    const tra = {'cc:อุบัติเหตุรุนแรง', 'cc:สัตว์มีพิษกัด'};
    return {
      if (picks.any(med.contains)) 'type:ฉุกเฉิน',
      if (picks.any(tra.contains)) 'type:อุบัติเหตุ',
    };
  }

  /// คำเล่าถูกแก้: ถอดเฉพาะสิ่งที่ "ระบบ" เลือกไว้และคำเล่าไม่ได้บอกแล้ว แล้วเลือกตามคำเล่าใหม่
  /// (เดิม "ปวด 7" แก้เป็น "ปวด 5" แล้วคะแนนค้างที่ 7) · สิ่งที่ผู้ใช้เลือกหรือแก้เองไม่แตะ
  void _qCcResync(String text) {
    final now = _qCcRulePicks(text).toSet();
    // ช่องที่มีได้ค่าเดียว: คะแนนปวด ความรู้สึกตัว E V M สัญญาณชีพแต่ละตัว
    String slot(String p) => switch (p.substring(0, p.indexOf(':'))) {
          'pain' => 'pain',
          'loc' => 'loc',
          'gcs' => p.substring(0, 5),
          'vs' => p.substring(0, p.lastIndexOf(':')),
          _ => p,
        };
    final said = {for (final p in now) slot(p): p};
    final flat = text.toLowerCase().replaceAll(' ', '');
    bool still(String p) {
      if (now.contains(p)) return true;
      if (said[slot(p)] != null) return false;
      // ตัวเลขที่ AI อ่านให้: ตัวเลขนั้นต้องยังอยู่ในคำเล่า
      if (p.startsWith('pain:') || p.startsWith('vs:')) {
        final n = RegExp.escape(p.substring(p.lastIndexOf(':') + 1));
        return RegExp('(?<![\\d.])$n(?![\\d.]*\\d)').hasMatch(text);
      }
      // ตัวเลือกที่ AI เลือก: คำที่ยกมายังอยู่ และไม่ได้กลายเป็นคำปฏิเสธ
      final why = (_qCcWhy[p] ?? '').toLowerCase().replaceAll(' ', '');
      if (why.isEmpty) return false;
      for (var i = flat.indexOf(why); i >= 0; i = flat.indexOf(why, i + 1)) {
        if (!_qCcNegated(flat.substring((i - 14).clamp(0, i), i))) return true;
      }
      return false;
    }

    final keep = {
      for (final p in _qCcAuto)
        if (!p.startsWith('type:') && still(p)) p
    };
    final types = _qCcTypesOf({...keep, ...now});
    final drop = [
      for (final p in _qCcAuto)
        if (p.startsWith('type:')
            ? !types.contains(p) && !still(p)
            : !keep.contains(p))
          p
    ];
    if (drop.isNotEmpty) {
      setState(() {
        for (final p in drop) {
          _qCcAuto.remove(p);
          _qCcWhy.remove(p);
          final v = p.substring(p.indexOf(':') + 1);
          switch (p.substring(0, p.indexOf(':'))) {
            case 'type':
              _triType.remove(v);
            case 'cc':
              _qCc.remove(v);
            // ค่าที่ผู้ใช้แก้ต่อเองแล้วไม่ตรงกับที่ระบบใส่ = ไม่ล้าง
            case 'pain':
              if ('$_triPain' == v) _triPain = null;
            case 'vs':
              final k = v.indexOf(':');
              final c = _triCtl(v.substring(0, k));
              if (c.text.trim() == v.substring(k + 1)) c.clear();
            case 'gcs':
              if (v[0] == 'E' && (_triE?.startsWith(v) ?? false)) _triE = null;
              if (v[0] == 'V' && (_triV?.startsWith(v) ?? false)) _triV = null;
              if (v[0] == 'M' && (_triM?.startsWith(v) ?? false)) _triM = null;
            case 'loc':
              if (_triLoc == v) _triLoc = null;
          }
        }
      });
    }
    _qCcApply(now);
  }

  /// เลือกให้แบบเพิ่มเท่านั้น (ไม่ถอดสิ่งที่ผู้ใช้เลือกเอง) · ข้ามสิ่งที่ผู้ใช้เคยเอาออก · จำว่าอันไหนระบบเลือก
  void _qCcApply(Iterable<String> picks) {
    final added = <String>[];
    final all = picks.toSet();
    all.addAll(_qCcTypesOf(all));
    for (final p in all) {
      if (_qCcNo.contains(p) || _qCcAuto.contains(p)) continue;
      final i = p.indexOf(':');
      final kind = p.substring(0, i), v = p.substring(i + 1);
      switch (kind) {
        case 'type':
          if (v != 'ตรวจโรคทั่วไป' &&
              _triTypeOpts.any((o) => o.$1 == v) &&
              _triType.add(v)) {
            added.add(p);
          }
        case 'cc':
          if (_qCcOpts.any((o) => o.$1 == v) && _qCc.add(v)) added.add(p);
        case 'pain':
          final n = int.tryParse(v);
          if (n != null && _triPain == null) {
            _triPain = n;
            added.add(p);
          }
        // สัญญาณชีพ 'vs:sbp:140' · เติมเฉพาะช่องที่ยังว่าง
        case 'vs':
          final j = v.indexOf(':');
          final c = _triCtl(v.substring(0, j));
          if (c.text.trim().isEmpty) {
            c.text = v.substring(j + 1);
            added.add(p);
          }
        // GCS 'gcs:E1' → ตัวเลือกเต็มของ E/V/M · เติมเฉพาะองค์ประกอบที่ยังว่าง
        case 'gcs':
          final o = [..._triEOpts, ..._triVOpts, ..._triMOpts]
              .where((x) => x.startsWith(v))
              .firstOrNull;
          if (o == null) break;
          if (v.startsWith('E') && _triE == null) {
            _triE = o;
            added.add(p);
          } else if (v.startsWith('V') && _triV == null) {
            _triV = o;
            added.add(p);
          } else if (v.startsWith('M') && _triM == null) {
            _triM = o;
            added.add(p);
          }
        case 'loc':
          if (_triLoc == null && _triLocOpts.contains(v)) {
            _triLoc = v;
            added.add(p);
          }
      }
    }
    if (added.isEmpty) return;
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    setState(() {
      _qCcAuto.addAll(added);
      // ช่องที่ถูกเติมเรืองแสงแทนข้อความแจ้ง (ผู้ใช้ 2026-11-27 "แบบนี้เค้าไม่อ่านหรอก")
      for (final p in added) {
        _qCcGlowAt[p] = now;
      }
    });
  }

  /// พิมพ์/พูดคำเล่า: กฎคำทันที · หยุดพิมพ์ 1.4 วินาที = ให้ AI อ่านซ้ำหาสิ่งที่กฎคำไม่เจอ
  void _qCcChanged() {
    final text = _regCtl('cc').text.trim();
    // ล้างช่องคำเล่า = เริ่มเรื่องใหม่: ลืมสิ่งที่เคยยกเลิก (ไม่งั้นคำเล่าใหม่ถูกบล็อกจากเรื่องเก่า)
    if (text.isEmpty) {
      _qCcNo.clear();
      _qCcAiDone = '';
    }
    // แก้เองแล้ว: ย้อนการพูดแก้ก่อนหน้าไม่ได้อีก
    _qCcBack.clear();
    _qCcWas = null;
    _qCcFixMsg = '';
    setState(() {});
    _qCcApply(_qCcRulePicks(text));
    _qCcTimer?.cancel();
    // หยุดพิมพ์แล้วค่อยถอดสิ่งที่คำเล่าไม่ได้บอกแล้ว (ระหว่างลบคำเพื่อพิมพ์ใหม่ยังไม่ถอด)
    _qCcTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      _qCcResync(text);
      if (text.length >= 6) unawaited(_qCcAi(text));
    });
  }

  /// AI (ErAi เร็ว, JSON) เลือกจากตัวเลือกที่มีอยู่เท่านั้น · ผิดพลาด/ช้า = เงียบ (กฎคำยังทำงาน)
  Future<void> _qCcAi(String text) async {
    if (!ErAi.can(ErAiPart.suggest) ||
        !mounted ||
        text == _qCcAiDone ||
        _qCcAiBusy) return;
    _qCcAiDone = text;
    setState(() => _qCcAiBusy = true);
    try {
      // ไม่ให้ AI เลือก "ตรวจโรคทั่วไป" (ลดความเร่งด่วน = พยาบาลตัดสินเอง) · ทดสอบชุดใหม่ 40 เคส: เลือกเกิน 14 → 3
      final types = [
        for (final o in _triTypeOpts)
          if (o.$1 != 'ตรวจโรคทั่วไป') o.$1
      ];
      final ccs = [for (final o in _qCcOpts) o.$1];
      final opts = [
        for (final t in types) 'type:$t',
        for (final c in ccs) 'cc:$c',
        for (final o in [..._triEOpts, ..._triVOpts, ..._triMOpts])
          if (!o.startsWith('C')) 'gcs:${o.substring(0, 2)}',
        for (final l in _triLocOpts) 'loc:$l',
      ];
      // ทุกตัวที่เลือกต้องยกคำจากคำเล่ามายืนยัน (ตรวจซ้ำในแอป) = ไม่เดาอาการที่ไม่ได้พูดถึง
      // ทดสอบ 2026-11-27 ชุดใหม่ 40 เคส: precision 96% ไม่มีอาการที่เดาขึ้นมาเอง (เดิมเดา "หมดสติ" จาก "งูกัด")
      final raw = await ErAi.chat([
        {
          'role': 'system',
          'content': 'คุณช่วยพยาบาลคัดกรองห้องฉุกเฉิน อ่านคำเล่าอาการสำคัญแล้วเลือกตัวเลือกที่คำเล่าบอกไว้ '
              'ตอบ JSON เท่านั้น รูปแบบ {"items":[{"pick":"ตัวเลือก","quote":"ข้อความที่คัดลอกจากคำเล่าตรงตัว"}],"pain":null,'
              '"vs":{"sbp":null,"dbp":null,"hr":null,"rr":null,"bt":null,"spo2":null,"dtx":null}} '
              'pick เลือกจาก ${jsonEncode(opts)} '
              'ทุกตัวต้องมี quote ที่คัดลอกจากคำเล่าตรงตัว (สั้นที่สุดที่ยืนยันได้) ห้ามเดาอาการที่คำเล่าไม่ได้พูดถึง '
              'type:อุบัติเหตุ = บาดเจ็บจากเหตุภายนอก (ชน ล้ม ตก ถูกทำร้าย สัตว์กัดต่อย ไฟไหม้ ฯลฯ) '
              'type:ฉุกเฉิน = เจ็บป่วยที่อันตราย/รอไม่ได้ '
              'pain = คะแนนปวด 0-10 ถ้าบอกเป็นตัวเลข ไม่งั้น null '
              'vs = สัญญาณชีพที่คำเล่าบอกเป็นตัวเลขเท่านั้น (ความดัน ชีพจร การหายใจ อุณหภูมิ ออกซิเจน น้ำตาล) ไม่บอก = null '
              'gcs:E/V/M = GCS เลือกเฉพาะเมื่อคำเล่าบอกระดับชัด (เช่น ไม่ลืมตา = gcs:E1) ห้ามเดาจากอาการอื่น '
              'loc: = ระดับความรู้สึกตัว (ตื่นดี สับสน ซึม ซึมมาก ไม่รู้สึกตัว) '
              'อาการที่ถูกปฏิเสธ (เช่น ไม่มีไข้) ไม่ต้องเลือก',
        },
        {'role': 'user', 'content': text},
      ],
              part: ErAiPart.suggest,
              fast: true,
              json: true,
              temperature: 0.0,
              maxTokens: 450)
          .timeout(const Duration(seconds: 12));
      final j =
          jsonDecode(raw.substring(raw.indexOf('{'), raw.lastIndexOf('}') + 1));
      if (!mounted || _regCtl('cc').text.trim() != text) return;
      for (final it in (j['items'] as List? ?? const [])) {
        if (it is Map && '${it['quote'] ?? ''}'.trim().isNotEmpty) {
          _qCcWhy['${it['pick']}'.trim()] = '${it['quote']}'.trim();
        }
      }
      _qCcApply([
        for (final it in (j['items'] as List? ?? const []))
          if (it is Map &&
              opts.contains('${it['pick']}'.trim()) &&
              '${it['quote'] ?? ''}'.trim().isNotEmpty &&
              text.contains('${it['quote']}'.trim()) &&
              // M (การเคลื่อนไหว) จาก AI ต้องมีวลีบอกระดับชัดในคำที่ยก (กันเดา เช่น "ทำตามคำสั่งไม่ได้" ≠ M3)
              _qGcsQuoteOk('${it['pick']}'.trim(), '${it['quote']}'))
            '${it['pick']}'.trim(),
        if (j['pain'] is num) 'pain:${(j['pain'] as num).round()}',
        // ค่าสัญญาณชีพต้องมีตัวเลขนั้นอยู่ในคำเล่าจริง (กันเดาค่า)
        if (j['vs'] is Map)
          for (final e in (j['vs'] as Map).entries)
            if (e.value is num &&
                const ['sbp', 'dbp', 'hr', 'rr', 'bt', 'spo2', 'dtx']
                    .contains(e.key) &&
                text.contains(
                    (e.value as num) == (e.value as num).roundToDouble()
                        ? '${(e.value as num).round()}'
                        : '${e.value}'))
              'vs:${e.key}:${(e.value as num) == (e.value as num).roundToDouble() ? (e.value as num).round() : e.value}',
      ]);
    } catch (_) {
      // ไม่มีเน็ต/รูปแบบผิด: ใช้ผลจากกฎคำอย่างเดียว
    } finally {
      if (mounted) {
        setState(() => _qCcAiBusy = false);
        // คำเล่าเปลี่ยนระหว่างที่ AI อ่านรอบเก่า (พูดแก้ติด ๆ กัน) = อ่านรอบล่าสุดให้ด้วย
        final cur = _regCtl('cc').text.trim();
        if (cur != text && cur.length >= 6 && !_qCcTyping) {
          unawaited(_qCcAi(cur));
        }
      }
    }
  }

  /// GCS M จาก AI ใช้ได้เมื่อคำที่ยกมามีวลีของระดับนั้น (_qGcsRules) · ตัวเลือกอื่นผ่านเสมอ
  bool _qGcsQuoteOk(String pick, String quote) {
    if (!pick.startsWith('gcs:M')) return true;
    final q = quote.replaceAll(' ', '');
    final words =
        _qGcsRules.where((r) => r.$1 == pick.substring(4)).expand((r) => r.$2);
    return words.any(q.contains);
  }

  /// ผู้ใช้เอาตัวเลือกที่ระบบเลือกออกเอง = จำไว้ ไม่เลือกให้ซ้ำ
  void _qCcForget(String key) {
    if (_qCcAuto.remove(key)) _qCcNo.add(key);
  }

  /// ยกเลิกทุกอย่างที่ระบบเลือกจากคำเล่า
  void _qCcUndoAll() {
    HapticFeedback.selectionClick();
    setState(() {
      for (final p in _qCcAuto) {
        final i = p.indexOf(':');
        final kind = p.substring(0, i), v = p.substring(i + 1);
        if (kind == 'type') _triType.remove(v);
        if (kind == 'cc') _qCc.remove(v);
        if (kind == 'pain') _triPain = null;
        if (kind == 'vs') {
          final j = v.indexOf(':');
          final c = _triCtl(v.substring(0, j));
          if (c.text.trim() == v.substring(j + 1)) c.clear();
        }
        if (kind == 'gcs') {
          if (v.startsWith('E')) _triE = null;
          if (v.startsWith('V')) _triV = null;
          if (v.startsWith('M')) _triM = null;
        }
        if (kind == 'loc') _triLoc = null;
      }
      _qCcNo.addAll(_qCcAuto);
      _qCcAuto.clear();
    });
  }

  // ---------------------------------------------------------------- พูดเพิ่มหรือแก้
  // ปุ่มเดียว (ผู้ใช้ 2026-12-25 "ทำไมต้องแยกปุ่มเป็นปุ่มพูดแก้"): พูดอะไรก็ได้ แอปแยกเองว่าเพิ่มหรือแก้
  // หน้าเดียวตั้งแต่พูดครั้งแรก ("มันต้องค้างอยู่ในหน้า transcript สิ"): ปิดเมื่อกดหรือพูดว่า "เสร็จ" เท่านั้น
  // ไมค์เปิดต่อเนื่อง ตัดเป็นท่อนทุกครั้งที่จบประโยค ท่อนก่อนหน้าประมวลผลไปโดยคำที่พูดต่อไม่หาย
  void _qCcFixStart() {
    HapticFeedback.selectionClick();
    setState(() {
      _qCcFix = true;
      _qCcFixEnd = _qCcFixBusy = false;
      _qCcHeard = _qCcFixMsg = '';
      _qCcWas = null;
      _qCcParts = 0;
    });
    unawaited(_qCcFixListen());
  }

  /// เปิดไมค์ค้างไว้ · จบประโยค = ส่งท่อนนั้นไปถอดเสียง
  /// เงียบ 25 วินาที = พักไมค์ แต่หน้ายังอยู่ กด "พูดต่อ" ได้ · ออกจากหน้า = ปิด
  Future<void> _qCcFixListen() async {
    final sp = _qCcSp ??= ErSpeechInput();
    if (sp.busy || sp.state == ErSpeechState.listening) return;
    await sp.toggle();
    if (!mounted) return;
    if (!_qCcFix) return sp.cancel();
    if (sp.state != ErSpeechState.listening) {
      // เปิดไมค์ไม่ได้ = บอกเสมอ
      _triToast(sp.state == ErSpeechState.permissionDenied
          ? 'ใช้ไมค์ไม่ได้ เปิดสิทธิ์ไมโครโฟนในการตั้งค่าเครื่องก่อน'
          : 'เปิดไมค์ไม่สำเร็จ ลองอีกครั้ง');
      setState(_qCcFixReset);
      return;
    }
    _qCcPause = ErPauseDetector();
    var idle = 0;
    _qCcFixTick?.cancel();
    _qCcFixTick = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!mounted) return t.cancel();
      if (!_qCcFix || !_regOpen) {
        t.cancel();
        if (_qCcFix) setState(_qCcFixReset);
        return;
      }
      if (sp.state != ErSpeechState.listening) {
        t.cancel();
        setState(() {});
        return;
      }
      if (_qCcPause.add(erMicLevel.value, 100)) {
        idle = 0;
        _qCcPause = ErPauseDetector();
        _qCcTake(sp);
      } else if (!_qCcPause.heard && _qCcParts == 0 && (idle += 100) >= 25000) {
        t.cancel();
        unawaited(sp.cancel());
        setState(() {});
      }
    });
    setState(() {});
  }

  /// เอาท่อนที่เพิ่งพูดจบไปทำ · ถอดเสียงพร้อมกันได้หลายท่อน แต่ลงคำเล่าทีละท่อนตามลำดับที่พูด
  void _qCcTake(ErSpeechInput sp) {
    // null = ถอดไม่สำเร็จ
    final heard = sp
        .segment()
        .then<String?>((t) => t.trim(), onError: (Object _) => null);
    setState(() {
      _qCcParts++;
      _qCcFixBusy = true;
    });
    _qCcQueue = _qCcQueue.then((_) async {
      final said = await heard;
      if (mounted && _qCcFix) await _qCcHear(said);
    }).whenComplete(() {
      if (!mounted) return;
      setState(() {
        _qCcParts = math.max(0, _qCcParts - 1);
        _qCcFixBusy = _qCcParts > 0;
        if (_qCcFix && _qCcFixEnd && _qCcParts == 0) _qCcFixReset();
      });
    });
  }

  /// หนึ่งท่อนที่ได้ยิน: จบ · ย้อน · เพิ่มหรือแก้คำเล่า
  Future<void> _qCcHear(String? said) async {
    if (said == null) {
      setState(() {
        _qCcHeard = '';
        _qCcFixMsg = 'ถอดเสียงไม่สำเร็จ ลองพูดอีกครั้ง';
      });
      return;
    }
    // เสียงรอบข้าง ไม่ใช่คำพูด
    if (said.isEmpty) return;
    // ทั้งประโยคเท่านั้น ("เสร็จงานแล้วเริ่มปวดหัว" = คำเล่า)
    if (RegExp(r'^(?:เสร็จ|พอ|จบ|เรียบร้อย)(?:แล้ว)?(?:ครับ|ค่ะ|คะ)?$')
        .hasMatch(said.replaceAll(RegExp(r'[\s.!]'), ''))) {
      _qCcFixEnd = true;
      return;
    }
    if (RegExp(r'^(?:ย้อน|เอาคืน|ยกเลิก(?:อัน|เมื่อกี้|การแก้|ล่าสุด|$))')
        .hasMatch(said)) {
      _qCcHeard = said;
      _qCcBack.isEmpty
          ? setState(() => _qCcFixMsg = 'ยังไม่มีอะไรให้ย้อน')
          : _qCcFixUndo();
      return;
    }
    setState(() {
      _qCcHeard = said;
      _qCcFixMsg = '';
    });
    final was = _regCtl('cc').text.trim();
    ErVoiceEdit? e;
    try {
      e = await ErVoiceEdit.run(was, said);
    } catch (_) {
      // ปิดบริการเสียงกลางคัน
    }
    if (!mounted || !_qCcFix) return;
    if (e != null && e.problem == null) {
      _qCcBack.add((was, [..._qCcAuto]));
      _qCcFixPut(was, e.text);
    } else {
      setState(
          () => _qCcFixMsg = e?.problem ?? 'บันทึกไม่สำเร็จ ลองพูดอีกครั้ง');
    }
  }

  /// ลงคำเล่าใหม่ + เล่นเอฟเฟกต์แก้ เพิ่ม ลบ (ตัวเดียวกับ HPI) + ปรับสิ่งที่ระบบเลือกให้ตรง
  void _qCcFixPut(String was, String text) {
    HapticFeedback.selectionClick();
    setState(() {
      _regCtl('cc').text = text;
      _qCcWas = was;
      _qCcWasN++;
      _qCcFixMsg = '';
    });
    _qCcTimer?.cancel();
    _qCcResync(text);
    if (text.length >= 6) unawaited(_qCcAi(text));
  }

  void _qCcFixUndo() {
    if (_qCcBack.isEmpty) return;
    final (text, auto) = _qCcBack.removeLast();
    _qCcFixPut(_regCtl('cc').text.trim(), text);
    _qCcApply(auto);
  }

  /// กด "เสร็จ": ยังพูดค้างหรือมีท่อนที่กำลังทำอยู่ = เก็บให้ครบก่อนค่อยปิด
  void _qCcFixDone() {
    HapticFeedback.selectionClick();
    final sp = _qCcSp;
    if (sp?.state == ErSpeechState.listening) {
      _qCcFixTick?.cancel();
      if (_qCcPause.heard) _qCcTake(sp!);
    }
    if (_qCcParts > 0) {
      setState(() => _qCcFixEnd = true);
      return;
    }
    setState(() {
      _qCcFixReset();
      // เอฟเฟกต์เล่นในการ์ดไปแล้ว ไม่เล่นซ้ำบนแผง
      _qCcWas = null;
    });
  }

  /// ออกจากโหมดพูดแก้ ปิดไมค์ (เรียกใน setState)
  void _qCcFixReset() {
    _qCcFixTick?.cancel();
    if (_qCcFix) unawaited(_qCcSp?.cancel());
    _qCcFix = _qCcFixBusy = _qCcFixEnd = false;
    _qCcHeard = _qCcFixMsg = '';
    if (!_regOpen) {
      _qCcBack.clear();
      _qCcWas = null;
    }
  }

  String _qClock(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// ค้นหา/อ่านบัตร (จำลอง): พบประวัติใน HIS แล้วเติมข้อมูลให้ตรวจทาน
  void _qLookup() {
    HapticFeedback.selectionClick();
    setState(() {
      // ได้ข้อมูลผู้ป่วยแล้ว = ออกจากหน้าแรก เข้าสู่การคัดกรองหน้าอาการทันที
      // (ข้อมูลจาก HOSxP ครบแล้ว ไม่ต้องผ่านหน้าประวัติ)
      _qIntro = false;
      _qTab = 'คัดกรอง';
      _qSubOf['คัดกรอง'] = 'อาการ';
      _regUnknown = false;
      _qNew = false;
      _qFound = true;
      _qLastWt = (68.0, 170.0, DateTime(2026, 8, 14));
      // น้ำหนัก ส่วนสูง เติมจาก visit ล่าสุดให้เลย (แก้ได้)
      _triCtl('wt').text = '68';
      _triCtl('ht').text = '170';
      _regHn = '000012345';
      _regPick['prefix'] = 'นาย';
      _regCtl('name').text = 'สมชาย ใจดี';
      _regCtl('cid').text = '3 4001 00123 45 6';
      _regCtl('phone').text = '081-234-5678';
      _regCtl('addr').text = '123 ม.1 ต.ในเมือง อ.เมือง จ.ขอนแก่น';
      _regDob = DateTime(1962, 1, 1);
      _triBand = _triBandOf(DateTime.now().year - 1962);
      _regSex = 'ชาย';
      _regAllergy
        ..clear()
        ..add('Penicillin');
      _regUnder
        ..clear()
        ..addAll(const ['DM', 'HT']);
      _regBlood = 'O';
      // รูปจากบัตร (จำลอง: ใช้ใบหน้าชายให้ตรงกับเพศในบัตร)
      _regPhoto = _faceUrl('670123456');
    });
  }

  /// อ่านบัตรผู้ป่วยใหม่ (จำลอง): มีข้อมูลบนบัตร แต่ไม่มีประวัติใน HOSxP
  Future<void> _qReadNew() async {
    if (_qReading) return;
    HapticFeedback.mediumImpact();
    setState(() => _qReading = true);
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    setState(() {
      _qReading = false;
      _qIntro = false;
      _qNew = true;
      _qFound = false;
      _qLastWt = null;
      _regUnknown = false;
      _regHn = '';
      _regPick['prefix'] = 'นางสาว';
      _regCtl('name').text = 'พิมพ์ชนก แสงทอง';
      _regCtl('cid').text = '1 1037 00456 78 9';
      _regCtl('phone').clear();
      _regCtl('addr').text = '45/12 ม.3';
      _regCtl('addr_prov').text = 'ขอนแก่น';
      _regCtl('addr_amp').text = 'เมืองขอนแก่น';
      _regCtl('addr_tam').text = 'ศิลา';
      _regCtl('addr_zip').text = '40000';
      _regPick['nation'] = 'ไทย';
      _regPick['ethnic'] = 'ไทย';
      _regDob = DateTime(1998, 6, 14);
      _regSex = 'หญิง';
      _regAllergy.clear();
      _regUnder.clear();
      _regBlood = null;
      _regPhoto = _faceUrl('670123459');
      _triBand = _triBandOf(DateTime.now().year - 1998);
    });
  }

  /// ส่งเข้า Triage (หรือ RESUS ทันที): เข้ารายชื่อขั้นคัดกรองพร้อมอาการสำคัญ
  /// esi = คัดกรองในหน้าลงทะเบียนแล้ว → ส่งรอตรวจพร้อมระดับ
  void _qSend({bool resus = false, int? esi}) {
    if (!resus && !_regReady) return;
    final name = _regName.isEmpty ? 'ไม่ทราบชื่อ #${_regCount + 1}' : _regName;
    final cc = _qCc.isEmpty ? '' : ' ${_qCc.join(', ')}';
    // ผู้ป่วยใหม่: ออก HN ใหม่ (ถ้ายังไม่ได้กดออกจากหน้าสรุป)
    if (_qNew && _regHn.isEmpty) _regHn = _regNewHn();
    _regSent[_regHn] = (_qArrive, _qCc.toList(), _regAllergy.toList());
    if (erCases[_regHn] == null) {
      erNewCases[_regHn] = erBlankCase(_regHn,
          sex: _regSex == 'ไม่ระบุ' ? null : _regSex,
          age: _regUnknown || _regDob == null ? null : erAgeOf(_regDob!).$1,
          dob: _regUnknown ? null : _regDob,
          bloodGroup: _regBlood == '?' ? '' : _regBlood ?? '',
          cc: _qCc.join(', '),
          allergies: _regAllergy.toList(),
          underlying: _regUnder.toList());
    }
    _regArr[_regHn] = (
      at: _qAt,
      shift: _qShift,
      type: _qArrType,
      from: _qFrom,
      bringer: _qBringer
    );
    _triVsCommit(_regHn);
    // อาการที่เลือก + ข้อความที่พิมพ์เพิ่ม (เหมือนหน้าสรุป)
    _triInfoCommit(_regHn, neuro: true, cc: true);
    if (resus || esi != null) {
      _triLogAdd(_regHn, null, resus ? 1 : esi!,
          resus ? 'ส่ง RESUS ทันที' : _triAdvise().$2.join(', '));
    }
    _patients.insert(
        0,
        _P(
            _regHn,
            name,
            esi != null && !resus ? _Stage.waitDoctor : _Stage.triage,
            // นับจากเวลามาถึงที่กรอก ไม่ใช่ตอนกดส่ง
            DateTime.now().difference(_qAt).inMinutes.clamp(0, 99999),
            esi: resus
                ? _Esi.one
                : esi == null
                    ? null
                    : _Esi.values[esi - 1],
            type: _triPtype(),
            note: resus ? 'ส่งเข้า RESUS$cc' : '$_qArrive$cc'));
    // fast track ที่เปิดตอนคัดกรองติดไปกับผู้ป่วย (นาฬิกาเดินจากเวลาเปิด)
    _ftOpened[_regHn] = Map.of(_triFt);
    _ftReal.add(_regHn);
    _ftCriteria[_regHn] = _triFtCriteria();
    _regCount++;
    ErFeedback.confirm();
    unawaited(Posthog().capture(
      eventName: 'patient_quick_triaged',
      properties: {
        if (resus ? 1 : esi case final l?) 'triage_level': l,
        'sent_to_resuscitation': resus,
        if (_triPtype()?.name case final t?) 'patient_type': t,
      },
    ).catchError((_) {}));
    setState(() {
      _regOpen = false;
      _regQuick = false;
      _open =
          esi != null && !resus ? _Phase.of(_Stage.waitDoctor) : _Phase.triage;
      // เปิดคนที่เพิ่งส่ง ไม่ใช่คนแรกในคิว
      _sceneHn = _regHn;
      _listFilter = _ListFilter.all;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
            resus
                ? 'ส่ง $name เข้า RESUS แล้ว'
                : esi != null
                    ? 'ลงทะเบียน $name เป็น ESI $esi แล้ว ส่ง${_triZoneOf(esi).$1} ${_triZoneOf(esi).$2}'
                    : 'ลงทะเบียน $name แล้ว ส่งเข้าคิวคัดกรอง',
            style: _t(12.0, color: Colors.white))));
  }

  /// ปุ่มตัวเลือกใหญ่ (มาโดย / ผู้แจ้ง)
  Widget _qOpt(String label, IconData? icon, bool on, VoidCallback onTap,
          {double h = 52.0}) =>
      _Press(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: h,
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            // แบบชิปของ Google: เลือกแล้ว = พื้นฟ้าอ่อน ขอบน้ำเงิน ตัวน้ำเงิน + ✓
            decoration: BoxDecoration(
              color: on ? const Color(0xFFE2EAF8) : _panel,
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(
                  color: on ? _blue : const Color(0xFFDADCE0),
                  width: on ? 1.5 : 0.5),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (on) ...[
                const Icon(Icons.check_rounded, size: 18.0, color: _blue),
                const SizedBox(width: 6.0),
              ] else if (icon != null) ...[
                Icon(icon, size: 20.0, color: _ink2),
                const SizedBox(width: 7.0),
              ],
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(13.0,
                        color: on ? _blue : _inkTitle,
                        weight: on ? FontWeight.w600 : FontWeight.w500)),
              ),
            ]),
          ),
        ),
      );

  // focus ต่อช่อง: rebuild ตอนเข้า/ออกช่อง ให้ข้อความเตือนขึ้นหลังกรอกเสร็จ
  FocusNode _qFocusOf(String k) => _qFieldFocus.putIfAbsent(k,
      () => FocusNode()..addListener(() => mounted ? setState(() {}) : null));

  /// เบอร์โทรไทย: มือถือ 06/08/09 = 10 หลัก, บ้าน 02-07 = 9 หลัก
  static String? _phoneIssue(String text) {
    final d = text.replaceAll(RegExp(r'\D'), '');
    if (d.isEmpty) return null;
    if (!RegExp(r'^0[2-9]').hasMatch(d) && d.length > 1) {
      return 'เบอร์ต้องขึ้นต้นด้วย 02 ถึง 09';
    }
    final need = _PhoneMask.lenOf(d);
    if (d.length < need) return 'เบอร์ยังไม่ครบ ต้องมี $need หลัก';
    return null;
  }

  bool get _qPhoneOk {
    final t = _regCtl('phone').text;
    return t.trim().isNotEmpty && _phoneIssue(t) == null;
  }

  /// เตือนเฉพาะช่องเบอร์ ตอนไม่ได้พิมพ์อยู่ (ไม่กวนระหว่างพิมพ์)
  String? _qPhoneErr(String k, TextInputType? kb) {
    if (kb != TextInputType.phone) return null;
    if (_qFieldFocus[k]?.hasFocus ?? false) return null;
    return _phoneIssue(_regCtl(k).text);
  }

  // key + focus ต่อช่อง ใช้กับปุ่ม "ไปที่ช่องที่ยังว่าง"
  Widget _qField(String k, String label,
          {IconData? icon, TextInputType? kb, String? helper}) =>
      KeyedSubtree(
        key: _qFieldKeys.putIfAbsent(k, GlobalKey.new),
        child: TextField(
          controller: _regCtl(k),
          focusNode: _qFocusOf(k),
          // พิมพ์ในช่องเลย ไม่เปิดหน้าย่อย (ผู้ใช้ 2026-11-27 "ไม่เอาหน้าย่อยแบบนี้")
          keyboardType: kb,
          inputFormatters: kb == TextInputType.phone ? [_PhoneMask()] : null,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          onChanged: (_) => setState(() {}),
          style: _t(15.0, color: _inkTitle, weight: FontWeight.w500),
          decoration: _qFloat(label, icon: icon, helper: helper)
              .copyWith(errorText: _qPhoneErr(k, kb)),
        ),
      );

  /// แถวกรอกข้อความแบบเดียวกับแถวข้อมูล: ชื่อซ้าย (180) | ช่องพิมพ์ไร้กรอบขวา
  Widget _qEditRow(String k, String label, String hint,
      {TextInputType? kb, bool last = false}) {
    final node = _qFocusOf(k);
    return KeyedSubtree(
      key: _qFieldKeys.putIfAbsent(k, GlobalKey.new),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // แตะทั้งแถว = พิมพ์ในแถวเลย (ไม่เปิดหน้าย่อย)
        onTap: node.requestFocus,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56.0),
          decoration: BoxDecoration(
            border: last
                ? null
                : const Border(bottom: BorderSide(color: Color(0xFFE8EAED))),
          ),
          child: Row(children: [
            SizedBox(
              width: 180.0,
              child: Text(label,
                  style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
            ),
            Expanded(
              child: TextField(
                controller: _regCtl(k),
                focusNode: node,
                keyboardType: kb,
                inputFormatters:
                    kb == TextInputType.phone ? [_PhoneMask()] : null,
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                onChanged: (_) => setState(() {}),
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w500),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  errorText: _qPhoneErr(k, kb),
                  errorStyle: _t(12.0, color: _red, weight: FontWeight.w500),
                  hintText: hint,
                  hintStyle: _t(14.0, color: _g5, weight: FontWeight.w500),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14.0),
                ),
              ),
            ),
            const Icon(Icons.edit_outlined, size: 18.0, color: _blue),
          ]),
        ),
      ),
    );
  }

  /// รายการจาก master data (โหลดตอนเปิดแอป) ถ้ายังไม่มีตารางใช้รายการสำรอง
  List<String> _qMaster(String id) {
    final m = _masterNames(id);
    if (m.isNotEmpty) return m;
    return switch (id) {
      'er_nationality' => const [
          'ไทย',
          'จีน',
          'ลาว',
          'กัมพูชา',
          'เมียนมา',
          'เวียดนาม',
          'มาเลเซีย',
          'สิงคโปร์',
          'อินโดนีเซีย',
          'ฟิลิปปินส์',
          'อินเดีย',
          'ญี่ปุ่น',
          'เกาหลีใต้',
          'อเมริกัน',
          'อังกฤษ',
          'เยอรมัน',
          'ฝรั่งเศส',
          'รัสเซีย',
          'ออสเตรเลีย',
          'ไม่ทราบสัญชาติ',
          'ไร้สัญชาติ',
          'อื่น ๆ'
        ],
      'er_occupation' => const [
          'ไม่มีอาชีพ / ว่างงาน',
          'เด็กยังไม่เข้าเรียน',
          'นักเรียน',
          'นักศึกษา',
          'เกษตรกร (ทำนา ทำไร่ ทำสวน)',
          'ประมง',
          'เลี้ยงสัตว์',
          'รับจ้างทั่วไป',
          'ผู้ใช้แรงงาน',
          'ขับรถรับจ้าง',
          'ช่างฝีมือ',
          'ค้าขาย',
          'ธุรกิจส่วนตัว',
          'รับราชการ',
          'ทหาร',
          'ตำรวจ',
          'ครู / อาจารย์',
          'บุคลากรสาธารณสุข',
          'พนักงานรัฐวิสาหกิจ',
          'ลูกจ้างหน่วยงานรัฐ',
          'พนักงานบริษัท',
          'แม่บ้าน / พ่อบ้าน',
          'พระภิกษุ / นักบวช',
          'ข้าราชการบำนาญ',
          'อื่น ๆ'
        ],
      'er_drug_allergy' => const [
          'Penicillin',
          'Amoxicillin',
          'Ampicillin',
          'Cloxacillin',
          'Ceftriaxone',
          'Cephalexin',
          'Cefazolin',
          'Sulfonamide (Co-trimoxazole)',
          'Erythromycin',
          'Azithromycin',
          'Ciprofloxacin',
          'Levofloxacin',
          'Vancomycin',
          'Metronidazole',
          'Tetracycline',
          'Aspirin',
          'Ibuprofen',
          'Diclofenac',
          'Naproxen',
          'Mefenamic acid',
          'Paracetamol',
          'Tramadol',
          'Morphine',
          'Pethidine',
          'Codeine',
          'Allopurinol',
          'Carbamazepine',
          'Phenytoin',
          'Lamotrigine',
          'Iodinated contrast media',
          'Lidocaine',
          'Heparin',
          'Chlorpheniramine',
          'Metoclopramide',
          'Latex'
        ],
      _ => const [],
    };
  }

  /// แถวตัวเลือกแบบชิป: ชื่อซ้าย | ชิปเลือกได้ 1 ค่า (แตะซ้ำ = ยกเลิก)
  Widget _qChipRow(String k, String label, List<String> opts,
      {bool last = false}) {
    final v = _regPick[k];
    return KeyedSubtree(
      key: _qFieldKeys.putIfAbsent(k, GlobalKey.new),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56.0),
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: Color(0xFFE8EAED))),
        ),
        child: Row(children: [
          SizedBox(
            width: 180.0,
            child: Text(label,
                style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
          ),
          Expanded(
            child: Wrap(spacing: 8.0, runSpacing: 8.0, children: [
              for (final o in opts)
                SizedBox(
                  width: 96.0,
                  child: _qOpt(
                      o,
                      null,
                      v == o,
                      () => setState(
                          () => v == o ? _regPick.remove(k) : _regPick[k] = o),
                      h: 40.0),
                ),
            ]),
          ),
        ]),
      ),
    );
  }

  /// แถวตัวเลือก (หน้าตาเดียวกับ [_qChipRow]) ผูกกับค่าภายนอก เช่น เพศ ([_regSex])
  Widget _qChoiceRow(
          String label, List<String> opts, String? v, ValueChanged<String> pick,
          {bool last = false}) =>
      Container(
        constraints: const BoxConstraints(minHeight: 56.0),
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: Color(0xFFE8EAED))),
        ),
        child: Row(children: [
          SizedBox(
            width: 180.0,
            child: Text(label,
                style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
          ),
          Expanded(
            child: Wrap(spacing: 8.0, runSpacing: 8.0, children: [
              for (final o in opts)
                SizedBox(
                  width: 96.0,
                  child: _qOpt(o, null, v == o, () => pick(o), h: 40.0),
                ),
            ]),
          ),
        ]),
      );

  /// ประวัติแพ้ยา: เลือกได้หลายตัวจาก master รายชื่อยา ว่าง = ไม่มีประวัติแพ้
  Widget _qAllergyRow() => KeyedSubtree(
        key: _qFieldKeys.putIfAbsent('allergy', GlobalKey.new),
        child: _Press(
          scale: 0.99,
          radius: 4.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _qAllergySheet,
            child: Container(
              constraints: const BoxConstraints(minHeight: 56.0),
              padding: const EdgeInsets.symmetric(vertical: 10.0),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFE8EAED))),
              ),
              child: Row(children: [
                SizedBox(
                  width: 180.0,
                  child: Text('ประวัติแพ้ยา',
                      style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
                ),
                Expanded(
                  child: _regAllergy.isEmpty
                      ? Text(
                          _qFound || _regNoAllergy
                              ? 'ไม่มีประวัติแพ้ แตะเพื่อเลือกยา'
                              : 'ยังไม่ได้ถาม แตะเพื่อเลือกยา',
                          style: _t(14.0, color: _g5, weight: FontWeight.w500))
                      : Wrap(spacing: 6.0, runSpacing: 6.0, children: [
                          for (final a in _regAllergy)
                            _regChip(a,
                                onDel: () =>
                                    setState(() => _regAllergy.remove(a))),
                        ]),
                ),
                const Icon(Icons.add_rounded, size: 20.0, color: _blue),
              ]),
            ),
          ),
        ),
      );

  /// sheet แพ้ยา หน้าตาเดียวกับ _qSheetPick (กว้าง 560 มีที่จับ) แต่เลือกได้หลายตัว
  /// ประวัติแพ้ยา: แผ่นเลือกจากรายการชุดเดียวกับทั้งแอป (_listFlow) · เลือกได้หลายตัว
  /// ค้นหาไม่เจอ = แถว "เพิ่ม" พิมพ์ชื่อยาเองได้
  void _qAllergySheet() {
    HapticFeedback.selectionClick();
    _listFlow([
      _ListStep('ประวัติแพ้ยา', _qMaster('er_drug_allergy'),
          many: true,
          custom: true,
          current: () => _regAllergy.join('\n'),
          apply: (v) => setState(() {
                _regAllergy
                  ..clear()
                  ..addAll(v.split('\n').where((x) => x.trim().isNotEmpty));
                if (_regAllergy.isNotEmpty) _regNoAllergy = false;
              })),
    ]);
  }

  /// แถวเลือกค่าแบบเดียวกับแถวข้อมูล: ชื่อซ้าย | ค่า (หรือ "เลือก") | ลูกศร
  Widget _qPickRow(String k, String label, List<String> opts,
      {bool last = false}) {
    final v = _regPick[k];
    return KeyedSubtree(
      key: _qFieldKeys.putIfAbsent(k, GlobalKey.new),
      child: _Press(
        scale: 0.99,
        radius: 4.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _qSheetPick(
              label, v, opts, (x) => setState(() => _regPick[k] = x)),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56.0),
            decoration: BoxDecoration(
              border: last
                  ? null
                  : const Border(bottom: BorderSide(color: Color(0xFFE8EAED))),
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
  }

  /// ช่องของผู้ป่วยใหม่ที่ยังว่าง: (key ช่อง, ชื่อ, เป็นช่องพิมพ์)
  List<(String, String, bool)> _qNewMissing() => [
        if (!_qPhoneOk) ('phone', 'เบอร์โทรศัพท์', true),
        for (final (k, l) in const [
          ('job', 'อาชีพ'),
          ('blood', 'หมู่เลือด'),
          ('ethnic', 'เชื้อชาติ'),
          ('nation', 'สัญชาติ'),
          ('religion', 'ศาสนา'),
          ('marital', 'สถานภาพ'),
        ])
          if (_regPick[k] == null) (k, l, false),
        for (final (k, l) in const [
          ('addr_prov', 'จังหวัด'),
          ('addr_amp', 'อำเภอ'),
          ('addr_tam', 'ตำบล'),
          ('addr_zip', 'รหัสไปรษณีย์'),
        ])
          if (_regCtl(k).text.trim().isEmpty) (k, l, true),
      ];

  /// เลื่อนไปช่องว่างช่องแรก · ช่องพิมพ์ = เปิดคีย์บอร์ดให้
  void _qGoMissing() {
    final m = _qNewMissing();
    if (m.isEmpty) return;
    final (k, _, typed) = m.first;
    final c = _qFieldKeys[k]?.currentContext;
    if (c == null) return;
    Scrollable.ensureVisible(c,
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            alignment: 0.3)
        .then((_) {
      if (typed) _qFieldFocus[k]?.requestFocus();
    });
  }

  /// อ่านบัตร: เส้นสแกนวิ่งบนบัตรสักครู่ แล้วข้อมูลไหลเข้าบัตร
  /// หน้าสรุปก่อนส่งตรวจ: ข้อมูลทุกแท็บในหน้าเดียว แต่ละการ์ดกด "แก้ไข" กลับไปแท็บนั้น
  Widget _qSummary(Widget esi) {
    String? txt(String k) {
      final t = _regCtl(k).text.trim();
      return t.isEmpty ? null : t;
    }

    String? f(String k) {
      final v = _triVal(k);
      if (v == null) return null;
      return v == v.roundToDouble() ? '${v.toInt()}' : '$v';
    }

    final dob = _regDob;
    final age = dob == null ? null : erAgeOf(dob).$1;
    final news = _triNews();
    final risk = _triNewsRisk();
    final gcs = _triCtl('gcs').text;
    String? pupil(String side) {
      final mm = _triPupil[side];
      if (mm == null) return null;
      final r = _triPupil['${side}r'];
      return '$mm มม.${r == null ? '' : ' $r'}';
    }

    Widget kv(String k, String? v, {bool red = false, Widget? trail}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5.0),
          child: Row(
              crossAxisAlignment: trail == null
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 130.0,
                  child: Text(k,
                      style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
                ),
                Expanded(
                  child: Text(v ?? 'ยังไม่ได้กรอก',
                      style: _t(14.0,
                          color: v == null
                              ? _g5
                              : red
                                  ? _red
                                  : _inkTitle,
                          weight:
                              v == null ? FontWeight.w500 : FontWeight.w600)),
                ),
                if (trail != null) trail,
              ]),
        );

    Widget card(String title, String tab, String? sub, List<Widget> rows) =>
        Container(
          margin: const EdgeInsets.only(bottom: 12.0),
          padding: const EdgeInsets.fromLTRB(20.0, 14.0, 12.0, 14.0),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Text(title,
                    style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _qTab = tab;
                  if (sub != null) _qSubOf[tab] = sub;
                }),
                child: Text('แก้ไข',
                    style: _t(13.0, color: _blue, weight: FontWeight.w600)),
              ),
            ]),
            const SizedBox(height: 4.0),
            ...rows,
          ]),
        );

    final vs = [
      (
        'BP',
        f('sbp') == null || f('dbp') == null
            ? null
            : '${f('sbp')}/${f('dbp')} mmHg'
      ),
      ('HR', f('hr') == null ? null : '${f('hr')} bpm'),
      ('RR', f('rr') == null ? null : '${f('rr')} /min'),
      ('BT', f('bt') == null ? null : '${f('bt')} °C'),
      ('SpO₂', f('spo2') == null ? null : '${f('spo2')} %'),
      if (f('dtx') != null) ('DTX', '${f('dtx')} mg/dL'),
      ('น้ำหนัก', f('wt') == null ? null : '${f('wt')} kg'),
      ('ส่วนสูง', f('ht') == null ? null : '${f('ht')} cm'),
    ];
    final cc = [..._qCc, if (txt('cc') case final c?) c];

    // แผง ESI ชิดบนขวา · ซ้าย = หัวข้อ + การ์ดสรุปเลื่อนได้
    // (แผง ESI มี Expanded ข้างใน ใส่ใน scroll ไม่ได้)
    return Padding(
      padding: const EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 16.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('สรุปก่อนส่งตรวจ',
                style: _t(28.0, color: _inkTitle, weight: FontWeight.w700)),
            const SizedBox(height: 4.0),
            Text('ตรวจทานข้อมูลทั้งหมด แล้วยืนยันระดับ ESI เพื่อส่งตรวจ',
                style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
            const SizedBox(height: 20.0),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24.0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      card('ผู้ป่วย', 'ประวัติ', 'ผู้ป่วย', [
                        kv(
                            'ชื่อ',
                            // ไม่ทราบชื่อ = ชื่อชั่วคราวที่ระบบตั้งให้
                            _regUnknown
                                ? _regName
                                : txt('name') == null
                                    ? null
                                    : '${_regPick['prefix'] ?? ''}${txt('name')}'),
                        kv(
                            'HN',
                            _regHn.isEmpty
                                ? (_qNew
                                    ? 'ผู้ป่วยใหม่ (ออก HN เมื่อส่งตรวจ)'
                                    : null)
                                : _regHn,
                            // ผู้ป่วยใหม่: ออก HN ได้เลยจากหน้าสรุป ไม่ต้องรอส่งตรวจ
                            trail: _qNew && _regHn.isEmpty
                                ? _miniBtn(Icons.badge_outlined, 'ออก HN',
                                    () => setState(() => _regHn = _regNewHn()),
                                    tooltip: 'ออก HN ใหม่ให้ผู้ป่วย')
                                : null),
                        kv(
                            'เพศ อายุ',
                            _regSex == null
                                ? null
                                : '$_regSex${age == null ? '' : ' $age ปี'}'),
                        kv('โทรศัพท์', txt('phone')),
                        kv(
                            'แพ้ยา',
                            // ยังไม่ได้ถาม ≠ ไม่แพ้: บอกว่าไม่มีได้เฉพาะเมื่อมีประวัติหรือยืนยันแล้ว
                            _regAllergy.isEmpty
                                ? (_qFound || _regNoAllergy
                                    ? 'ไม่มีประวัติแพ้ยา'
                                    : null)
                                : _regAllergy.join(', '),
                            red: _regAllergy.isNotEmpty),
                      ]),
                      card('การมาถึง', 'ประวัติ', 'การมาถึง', [
                        kv('เวลามาถึง',
                            '${_clock(_qClock(_qAt))}${_qShift == null ? '' : '  $_qShift'}'),
                        kv('มาโดย', _qArrive),
                        kv('ประเภทการมา', _qArrType),
                        kv('ผู้นำส่ง', _qBringer),
                        kv('ผู้แจ้งข้อมูล', _qInformant),
                      ]),
                      card('อาการ', 'คัดกรอง', 'อาการ', [
                        kv('ประเภทผู้ป่วย',
                            _triType.isEmpty ? null : _triType.join(', ')),
                        kv('อาการสำคัญ', cc.isEmpty ? null : cc.join(', ')),
                        kv(
                            'Red flag',
                            _triRedHits().isEmpty
                                ? 'ไม่เข้าเกณฑ์'
                                : _triRedHits()
                                    .map((h) => '${h.$1} (${h.$2.join(', ')})')
                                    .join(', '),
                            red: _triRedHits().isNotEmpty),
                      ]),
                      card('สัญญาณชีพ', 'คัดกรอง', 'สัญญาณชีพ', [
                        for (final (k, v) in vs) kv(k, v),
                        kv(
                            'NEWS2',
                            news == null || risk == null
                                ? null
                                : '${news.$1} คะแนน ${risk.$1}',
                            red: (risk?.$3 ?? 0) >= 2),
                        kv(
                            'GCS',
                            gcs.isEmpty
                                ? switch (_triGcsClosed()) {
                                    final s? => '$s ตาบวมปิด ไม่มีคะแนนรวม',
                                    _ => null,
                                  }
                                : '$gcs/15  ${_triE ?? ''} ${_triV ?? ''} ${_triM ?? ''}'
                                    .trim(),
                            red: (int.tryParse(gcs) ?? 15) <= 12),
                        kv(
                            'รูม่านตา',
                            pupil('R') == null && pupil('L') == null
                                ? null
                                : 'ขวา ${pupil('R') ?? '-'}  ซ้าย ${pupil('L') ?? '-'}'),
                        kv('ระดับความเจ็บปวด',
                            _triPain == null ? null : '$_triPain/10',
                            red: (_triPain ?? 0) >= 7),
                      ]),
                      card('ระดับ ESI', 'คัดกรอง', 'ระดับ ESI', [
                        kv('ช่วยชีวิต / เสี่ยง',
                            _triRisk.isEmpty ? 'ไม่มี' : _triRisk.join(', '),
                            red: _triRisk.isNotEmpty),
                        kv(
                            'กิจกรรมที่ต้องทำ',
                            _triAct.isEmpty
                                ? null
                                : _triAct
                                    .map((a) =>
                                        a == 'ไม่มี' ? 'ไม่มีกิจกรรม' : a)
                                    .join(', ')),
                      ]),
                    ]),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 16.0),
        SizedBox(width: 320.0, child: esi),
      ]),
    );
  }

  /// ถ่ายภาพบัตร (จำลอง): ผู้ป่วยรายนี้ส่งตรวจไปแล้ว = เตือนก่อนเปิดซ้ำ แล้วพาไปเคสเดิม
  Future<void> _qReadDup() async {
    if (_qReading) return;
    HapticFeedback.mediumImpact();
    setState(() => _qReading = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _qReading = false);
    final p = _patients.first;
    final at = DateTime.now().subtract(Duration(minutes: p.waitMin));
    const stage = {
      _Stage.triage: 'รอคัดกรอง',
      _Stage.waitDoctor: 'รอตรวจ',
    };
    HapticFeedback.heavyImpact();
    showDialog<void>(
      context: context,
      barrierColor: const Color(0x66101828),
      builder: (ctx) => Dialog(
        backgroundColor: _panel,
        insetPadding: const EdgeInsets.all(24.0),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.0)),
        child: SizedBox(
          width: 440.0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48.0,
                  height: 48.0,
                  decoration: BoxDecoration(
                    color: _blue.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.assignment_turned_in_rounded,
                      size: 24.0, color: _blue),
                ),
                const SizedBox(height: 14.0),
                Text('ผู้ป่วยรายนี้ส่งตรวจไปแล้ว',
                    style: _t(18.0, color: _inkTitle, weight: FontWeight.w700)),
                const SizedBox(height: 4.0),
                Text('ไม่ต้องลงทะเบียนซ้ำ ไปต่อที่เคสเดิมได้เลย',
                    style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
                const SizedBox(height: 16.0),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14.0),
                  decoration: BoxDecoration(
                    color: _panelSoft,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name,
                            style: _t(15.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                        const SizedBox(height: 2.0),
                        Text('HN ${p.hn}',
                            style: _t(12.5,
                                color: _ink2, weight: FontWeight.w500)),
                        const SizedBox(height: 10.0),
                        Text(
                            'ส่งตรวจเมื่อ ${_clock(_qClock(at))}  ${stage[p.stage] ?? ''} ${p.waitMin} นาที',
                            style: _t(12.5,
                                color: _ink2, weight: FontWeight.w600)),
                      ]),
                ),
                const SizedBox(height: 20.0),
                Row(children: [
                  Expanded(
                    child: SizedBox(
                      height: 48.0,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFFDADCE0), width: 0.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0)),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: Text('ปิด',
                            style: _t(14.0,
                                color: _ink2, weight: FontWeight.w600)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48.0,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _blue,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _closeRegister();
                          _openPatient(p);
                        },
                        icon: const Icon(Icons.arrow_forward_rounded,
                            size: 18.0, color: Colors.white),
                        label: Text('ไปที่เคสนี้',
                            style: _t(14.0,
                                color: Colors.white, weight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// อ่านบัตรประชาชน (จำลองขั้นตอนจริง เต็มจอ): ค้นหาเครื่องอ่าน → พบบัตร → อ่านข้อมูลจากชิป (ข้อมูลส่วนตัว
  /// ที่อยู่ รูปถ่าย พร้อม %) → ค้นประวัติใน HOSxP → สำเร็จ แล้วเข้าหน้าคัดกรอง · [noDevice] = จำลองไม่พบเครื่อง
  Future<void> _qRead({bool noDevice = false}) async {
    if (_qRdStep >= 0 && !_qRdNoDev) return;
    HapticFeedback.mediumImpact();
    final run = ++_qRdRun;
    setState(() {
      _qRdView = true;
      _qRdNoDev = false;
      _qRdStep = 0;
      _qRdPct = 0.0;
      _qRdItem = '';
    });
    bool alive() => mounted && run == _qRdRun && _qRdView;
    Future<bool> wait(int ms) async {
      await Future.delayed(Duration(milliseconds: ms));
      return alive();
    }

    if (!await wait(1200)) return;
    if (noDevice) {
      HapticFeedback.heavyImpact();
      setState(() {
        _qRdNoDev = true;
        _qRdOnline = false;
      });
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _qRdStep = 1;
      _qRdOnline = true;
    });
    if (!await wait(800)) return;
    setState(() => _qRdStep = 2);
    for (final (item, to) in const [
      ('ข้อมูลส่วนตัว', 0.4),
      ('ที่อยู่', 0.65),
      ('รูปถ่าย', 1.0)
    ]) {
      setState(() => _qRdItem = item);
      while (_qRdPct < to - 1e-6) {
        if (!await wait(40)) return;
        setState(() => _qRdPct = math.min(to, _qRdPct + 0.02));
      }
      if (!await wait(160)) return;
    }
    HapticFeedback.selectionClick();
    setState(() => _qRdStep = 3);
    if (!await wait(1000)) return;
    HapticFeedback.mediumImpact();
    // เสร็จ: เติมข้อมูลผู้ป่วยจริง (ชุดเดียวกับ _qLookup) แต่ยังอยู่หน้าจออ่านบัตร
    // แสดงสรุปผู้ป่วยที่อ่านได้ + ปุ่ม "เข้าสู่การคัดกรอง" (ไปต่อเองเมื่อครบ 3 วินาที)
    _qLookup();
    setState(() {
      _qIntro = true;
      _qRdStep = 4;
    });
    if (!await wait(3200)) return;
    _qReadContinue();
  }

  /// จบการอ่านบัตร → เข้าหน้าคัดกรอง (ข้อมูลถูกเติมไว้แล้วตอนอ่านเสร็จ)
  void _qReadContinue() {
    if (_qRdStep != 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _qRdRun++;
      _qRdView = false;
      _qRdStep = -1;
      _qIntro = false;
    });
  }

  /// เปิดหน้าจออ่านบัตร (ยังไม่อ่าน): รอผู้ใช้เสียบบัตรแล้วกด "เริ่มอ่านบัตร" · [noDevice] = สาธิตไม่พบเครื่อง
  void _qReadOpen({bool noDevice = false}) {
    HapticFeedback.selectionClick();
    final rb = _qReadKey.currentContext?.findRenderObject() as RenderBox?;
    final st = _qStageKey.currentContext?.findRenderObject() as RenderBox?;
    if (rb != null && st != null && rb.hasSize) {
      _qMorphFrom = rb.localToGlobal(Offset.zero, ancestor: st) & rb.size;
    }
    _qKind = 'read';
    setState(() {
      _qRdRun++;
      _qRdView = true;
      _qRdNoDev = false;
      _qRdDemoNoDev = noDevice;
      _qRdStep = -1;
      _qRdPct = 0.0;
      _qRdItem = '';
    });
  }

  /// บัตรในหน้าคัดกรองด่วน (ไม่มีหน้าจออ่านบัตร): อ่านเร็วแบบเดิม
  Future<void> _qReadQuick() async {
    if (_qReading) return;
    HapticFeedback.mediumImpact();
    setState(() => _qReading = true);
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    _qLookup();
    setState(() => _qReading = false);
  }

  void _qReadCancel() {
    HapticFeedback.selectionClick();
    setState(() {
      // อ่านเสร็จแล้วแต่ไม่ใช่คนนี้ = ข้อมูลที่อ่านได้ต้องไม่ค้าง
      if (_qRdStep >= 4) _regWipe();
      _qRdRun++;
      _qRdView = false;
      _qRdNoDev = false;
      _qRdStep = -1;
    });
  }

  /// ป้ายในแถบแฟ้มของการ์ดวิธีดึงข้อมูล: pill เส้นขอบ ตัวเข้ม (แบบภาพอ้างอิง)
  /// ความกว้างป้าย (ใช้กำหนดความกว้างแถบแฟ้มให้พอดีป้าย)
  double _qTagW(String label, {bool lead = false}) {
    final tp = TextPainter(
        text: TextSpan(text: label, style: _t(12.0, weight: FontWeight.w600)),
        textDirection: TextDirection.ltr,
        maxLines: 1)
      ..layout();
    return tp.width + (lead ? 6.0 + 18.0 + 5.0 : 12.0) + 12.0 + 2.0;
  }

  Widget _qTag(String label,
          {Widget? lead, Color? color, Color? fill, Color? border}) =>
      Container(
        height: 28.0,
        padding: EdgeInsets.fromLTRB(lead == null ? 12.0 : 6.0, 0.0, 12.0, 0.0),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(100.0),
          border: Border.all(color: border ?? color ?? _ink3, width: 1.0),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (lead != null) ...[lead, const SizedBox(width: 5.0)],
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(12.0,
                    color: color ?? _inkTitle, weight: FontWeight.w600)),
          ),
        ]),
      );

  /// ป้ายสถานะเครื่องอ่านบัตร (การ์ดอ่านบัตร): พร้อม = เหรียญถูก · ไม่พบ (ครั้งล่าสุด) = ข้อความแดง
  Widget _qReaderTag() => _qRdOnline
      // พร้อม = ป้ายเขียวทึบ ตัวขาว + วงถูกขาว (ตามที่ผู้ใช้กำหนด)
      ? _qTag('เครื่องอ่านพร้อม',
          color: Colors.white,
          border: _green,
          fill: _green,
          lead: const Icon(Icons.check_circle_rounded,
              size: 18.0, color: Colors.white))
      : _qTag('ไม่พบเครื่องอ่าน', color: _red);

  /// การ์ดวิธีดึงข้อมูล: หัวเว้าแบบแฟ้ม (แถบซ้ายสูง ป้ายอยู่ในแถบ · ขั้นเว้าลง) ชื่อตัวใหญ่ (ทั้งการ์ดคือปุ่ม)
  /// ครึ่งล่าง = ภาพเต็มกว้างชิดขอบล่าง (ตัดตามรูปการ์ด) · ขาว ขอบเทา 0.5 ไม่มีเงา
  Widget _qMethodCard(
      {required Widget tag,
      required String title,
      required Widget image,
      required VoidCallback onTap,
      VoidCallback? onLong,
      bool compact = false,
      bool enabled = true,
      int lines = 1,
      double imageW = 118.0,
      Offset imageOut = const Offset(6.0, 10.0),
      required double tagW}) {
    final tab = 14.0 + tagW + 12.0;
    // ปิดใช้ (เช่น ไม่พบเครื่องอ่าน): จาง แตะไม่ได้ (กดค้างยังใช้ได้ถ้ามี)
    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: _qMethodCardBody(
          tab, tag, title, image, enabled ? onTap : null, onLong, compact,
          lines: lines, imageW: imageW, imageOut: imageOut),
    );
  }

  Widget _qMethodCardBody(double tab, Widget tag, String title, Widget image,
      VoidCallback? onTap, VoidCallback? onLong, bool compact,
      {int lines = 1,
      double imageW = 118.0,
      Offset imageOut = const Offset(6.0, 10.0)}) {
    return _Press(
      scale: 0.98,
      radius: 22.0,
      child: GestureDetector(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap();
              },
        onLongPress: onLong,
        child: CustomPaint(
          foregroundPainter: _QFolderTabEdge(tab),
          child: ClipPath(
            clipper: _QFolderTabClip(tab),
            child: ColoredBox(
              color: _panel,
              // เล็ก = ภาพแท็บเล็ตทางขวา ใต้ไหล่แฟ้ม (ชิดขวาล่าง ล้นขอบได้) · ใหญ่ = ภาพครึ่งล่าง
              child: Stack(children: [
                if (compact)
                  Positioned(
                      right: -imageOut.dx,
                      bottom: -imageOut.dy,
                      top: _QFolderTabClip.notch + 10.0,
                      width: imageW,
                      child: image),
                Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding:
                            const EdgeInsets.fromLTRB(14.0, 10.0, 12.0, 0.0),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                  child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: tag)),
                            ]),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(16.0, compact ? 4.0 : 8.0,
                            compact ? 110.0 : 16.0, 0.0),
                        child: Text(title,
                            maxLines: compact ? lines : 2,
                            overflow: TextOverflow.ellipsis,
                            style: _t(compact ? 17.0 : 19.0,
                                color: _inkTitle,
                                weight: FontWeight.w500,
                                height: 1.25)),
                      ),
                      if (!compact)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: image,
                          ),
                        ),
                    ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  /// ภาพการ์ดอ่านบัตร: เครื่องอ่านบัตรขยับ (บัตรเข้าช่อง ไฟ shimmer) ไม่มีพื้นสี
  Widget _qImgReader() => const Padding(
        padding: EdgeInsets.fromLTRB(14.0, 0.0, 14.0, 10.0),
        child: Center(child: _QReaderArt(reading: false)),
      );

  /// ภาพการ์ดถ่ายภาพบัตร: พยาบาลถือบัตรแล้วใช้แท็บเล็ตถ่าย (Figma 1318:109 ตัดพื้นหลัง เติมผมส่วนบน
  /// บัตรในมือ/บนจอวาดใหม่เป็นบัตรประชาชน: แถบหัว ตรา ชิปทอง รูปขวา แถบข้อความ)
  /// ภาพตัดขอบขวา/ล่างอยู่แล้ว = ชิดมุมขวาล่างของการ์ด (ขอบภาพจบที่ขอบการ์ดพอดี)
  // ภาพ + idle motion ในพิกัดเดียวกับ viewBox ของ SVG ต้นฉบับ ([vw]×[vh]) · ย่อพอดีกรอบ ชิดขวาล่าง
  Widget _qIdleArt(String asset, double vw, double vh, _QIdle idle) =>
      FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.bottomRight,
        child: SizedBox(
          width: vw,
          height: vh,
          child: Stack(fit: StackFit.expand, children: [
            Image.asset(asset, fit: BoxFit.fill),
            idle,
          ]),
        ),
      );

  /// idle: ทุก ~4 วินาที แท็บเล็ตถ่ายภาพ = จอบัตรวาบขาว แล้วเหรียญถูกเด้งที่มุมบัตร (จับภาพได้)
  Widget _qImgPhoto() => _qIdleArt(
      'assets/images/er_intake_cam.png',
      512.0,
      576.0,
      const _QIdle(
          period: 4200, dur: 1700, delay: 1400, painter: _QIdlePhoto.new));

  /// ภาพการ์ดสแกนใบหน้า: มือถือแท็บเล็ต จอเป็นรูปหน้าผู้ป่วยในมุมกรอบสแกนเขียว (ชิ้นส่วนจาก Figma 1318:109)
  /// idle: เส้นสแกนเขียวกวาดบนลงล่างผ่านรูปหน้าทุก ~3.6 วินาที
  Widget _qImgFace(String face, {bool small = false}) => _qIdleArt(
      'assets/images/er_intake_face.png',
      226.0,
      240.0,
      const _QIdle(
          period: 3600, dur: 1500, delay: 900, painter: _QIdleFace.new));

  /// ภาพการ์ดค้นหา HN: มือถือแท็บเล็ต จอเป็นช่องค้นหา + แถวผลลัพธ์ที่พบผู้ป่วย
  /// idle: พิมพ์ HN ในช่องค้นหา (แถบค่อย ๆ โผล่) แล้วแถวผลลัพธ์ขึ้นทุก ~4.8 วินาที
  Widget _qImgHn(String face, {bool small = false}) => _qIdleArt(
      'assets/images/er_intake_hn.png',
      226.0,
      240.0,
      const _QIdle(
          period: 4800, dur: 2600, delay: 1800, painter: _QIdleHn.new));

  /// มือถือ: ภาพเต็มทั้งแท็บเล็ตและมือ ไม่มีส่วนขาด (ผู้ใช้ 2026-12-23 "รูปมันขาด ๆ เอาเต็ม ๆ")
  /// ภาพชุดบนตัดมาจากรูปพยาบาล มุมขวาล่างของแท็บเล็ตกับแขนถูกตัวบัง
  Widget _qImgFaceFull() => _qIdleArt(
      'assets/images/er_intake_face_full.png',
      320.0,
      320.0,
      const _QIdle(
          period: 3600, dur: 1500, delay: 900, painter: _QIdleFull.face));

  /// กรอกชื่อ: แท็บเล็ตตัวเดียวกับภาพค้นหา HN วาดจอทับเป็นฟอร์มชื่อ + แป้นพิมพ์
  /// (ผู้ใช้ 2026-12-23 ป้ายชื่อสีฟ้าวาดใหม่ "ยังดูไม่เข้าพวก")
  Widget _qImgNameFull() => _qStillFull(_QIdleFull.name());

  /// แท็บเล็ตภาพเดียวกันแบบนิ่ง (หน้าระบุตัวตน ผู้ใช้ 2026-12-23 "motion เยอะไป") · [screen] = วาดจอทับ
  Widget _qStillFull([CustomPainter? screen]) => FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.bottomRight,
        child: SizedBox(
          width: 320.0,
          height: 320.0,
          child: CustomPaint(
            foregroundPainter: screen,
            child: Image.asset('assets/images/er_intake_hn_full.png',
                fit: BoxFit.fill),
          ),
        ),
      );
  Widget _qImgHnFull() => _qIdleArt(
      'assets/images/er_intake_hn_full.png',
      320.0,
      320.0,
      const _QIdle(
          period: 4800, dur: 2600, delay: 1800, painter: _QIdleFull.hn));

  /// ผลการอ่านบัตร (ขั้นเสร็จ): การ์ดผู้ป่วย (รูปจากบัตร · ชื่อ · HN · อายุ · เลขบัตรปิดบางส่วน · แพ้ยา)
  /// + ปุ่ม "เข้าสู่การคัดกรอง" ที่ค่อย ๆ เติมเต็มใน 3 วินาทีแล้วไปต่อเอง (แตะเพื่อไปทันที) · ยกเลิกได้
  /// การ์ดผู้ป่วยที่อ่าน/พบในระบบ (หน้าอ่านบัตร และระบุตัวตนอุบัติเหตุหมู่): รูป + เหรียญสำเร็จ · ชื่อ HN อายุ เลขบัตร · แพ้ยา
  Widget _qPersonCard(
      {String? photo,
      required String name,
      required String hn,
      int? age,
      String? cid,
      String allergy = ''}) {
    Widget meta(String k, String v) => Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Row(children: [
            SizedBox(
              width: 64.0,
              child: Text(k,
                  style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
            ),
            Expanded(
              child: Text(v,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _num(13.0, color: _inkTitle, weight: FontWeight.w600)),
            ),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(clipBehavior: Clip.none, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12.0),
            child: photo == null
                ? Container(
                    width: 72.0, height: 88.0, color: const Color(0xFFDBE5FC))
                : Image.asset(photo,
                    width: 72.0, height: 88.0, fit: BoxFit.cover),
          ),
          const Positioned(
            right: -8.0,
            bottom: -8.0,
            child: SizedBox.square(
                dimension: 26.0, child: FittedBox(child: _SoStatusCoin.done())),
          ),
        ]),
        const SizedBox(width: 16.0),
        Expanded(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(18.0, color: _inkTitle, weight: FontWeight.w700)),
                const SizedBox(height: 2.0),
                meta('HN', hn),
                if (age != null) meta('อายุ', '$age ปี'),
                if (cid != null) meta('เลขบัตร', cid),
                if (allergy.isNotEmpty) ...[
                  const SizedBox(height: 8.0),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10.0, vertical: 3.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFCE8E6),
                      borderRadius: BorderRadius.circular(100.0),
                    ),
                    child: Text('แพ้ยา $allergy',
                        style: _t(12.0, color: _red, weight: FontWeight.w700)),
                  ),
                ],
              ]),
        ),
      ]),
    );
  }

  Widget _qReadResult() {
    final age = _regDob == null ? null : erAgeOf(_regDob!).$1;
    Widget meta(String k, String v) => Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Row(children: [
            SizedBox(
              width: 64.0,
              child: Text(k,
                  style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
            ),
            Expanded(
              child: Text(v,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _num(13.0, color: _inkTitle, weight: FontWeight.w600)),
            ),
          ]),
        );
    return _QRise(
      delay: 0,
      dy: 16.0,
      ms: 420,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _qPersonCard(
            photo: _regPhoto,
            name: _regName,
            hn: _regHn,
            age: age,
            cid: _qMaskCid(_regCtl('cid').text),
            allergy: _regAllergy.join(', ')),
        const SizedBox(height: 20.0),
        // ปุ่มหลัก: แถบเติมเต็มใน 3 วินาที = ไปต่อเอง
        _Press(
          radius: 100.0,
          child: GestureDetector(
            onTap: _qReadContinue,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(100.0),
              child: SizedBox(
                height: 48.0,
                child: Stack(fit: StackFit.expand, children: [
                  ColoredBox(color: _blue.withValues(alpha: 0.75)),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 3200),
                    builder: (context, k, _) => FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: k,
                      child: const ColoredBox(color: _blue),
                    ),
                  ),
                  Center(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('เข้าสู่การคัดกรอง',
                          style: _t(15.0,
                              color: Colors.white, weight: FontWeight.w700)),
                      const SizedBox(width: 6.0),
                      const Icon(Icons.arrow_forward_rounded,
                          size: 18.0, color: Colors.white),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        Center(
          child: _Press(
            radius: 100.0,
            child: GestureDetector(
              onTap: _qReadCancel,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
                child: Text('ไม่ใช่ผู้ป่วยรายนี้',
                    style: _t(13.0, color: _ink2, weight: FontWeight.w600)),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  /// เปิดหน้าค้นหาด้วย HN: การ์ด "ค้นหาโดย HN" ขยายเป็นการ์ดใหญ่กลางจอ (ช่องค้นหาโฟกัสทันที)
  void _qSearchOpen() {
    HapticFeedback.selectionClick();
    final hb = _qHnKey.currentContext?.findRenderObject() as RenderBox?;
    final st = _qStageKey.currentContext?.findRenderObject() as RenderBox?;
    if (hb != null && st != null && hb.hasSize) {
      _qMorphFromHn = hb.localToGlobal(Offset.zero, ancestor: st) & hb.size;
    }
    _qKind = 'hn';
    _regCtl('q').clear();
    _regCtl('qName').clear();
    _phFindEdit = _phNameGone = _phNameDup = false;
    _phFindKind = 0;
    setState(() => _qHnView = true);
  }

  /// เปิดหน้าถ่ายภาพบัตร: ขยายจากการ์ดในเมนู (แบบการ์ดอ่านบัตร)
  void _qCamOpen({bool face = false}) {
    HapticFeedback.selectionClick();
    final cb = (face ? _qFaceKey : _qCamKey).currentContext?.findRenderObject()
        as RenderBox?;
    final st = _qStageKey.currentContext?.findRenderObject() as RenderBox?;
    if (cb != null && st != null && cb.hasSize) {
      final r = cb.localToGlobal(Offset.zero, ancestor: st) & cb.size;
      if (face) {
        _qMorphFromFace = r;
      } else {
        _qMorphFromCam = r;
      }
    }
    _qKind = face ? 'face' : 'cam';
    setState(() {
      _qCamFace = face;
      _qCamOn = true;
      _qCamStage = 0;
    });
  }

  /// สแกนใบหน้า: การ์ดใหญ่แบบเดียวกับถ่ายภาพบัตร (ขยายจากการ์ดในเมนู)
  void _qFaceOpen() => _qCamOpen(face: true);

  void _qCamClose() {
    HapticFeedback.selectionClick();
    setState(() => _qCamOn = false);
  }

  /// ถ่าย: เปิดหน้ากล้องเต็มจอ (กรอบบัตร + ชัตเตอร์) · ได้ภาพ = แสดงในช่องกล้องของการ์ด
  /// + อ่านข้อมูลจากภาพ แล้วหดกลับ ไปผลเดิมของการ์ดนี้ (พบว่าผู้ป่วยส่งตรวจไปแล้ว)
  /// สแกนใบหน้า: กล้องหน้าเต็มจอ (กรอบวงรี) → เทียบใบหน้า แล้วหดกลับ ไปหน้าผลผู้ป่วยที่หน้าตรงกัน
  Future<void> _qCamShoot() async {
    if (_qCamStage != 0) return;
    HapticFeedback.selectionClick();
    final face = _qCamFace;
    final text = _t(15.0, color: Colors.white, weight: FontWeight.w600);
    final shot = face
        ? await showFaceCamera(context, simFace: _qSimFace, text: text)
        : await showIdCardCamera(context,
            simCard: const _QIdCard(w: 290.0), text: text);
    if (shot == null || !mounted || !_qCamOn) return;
    setState(() {
      _qCamShot = shot;
      _qCamStage = 1;
    });
    if (face) {
      // เทียบใบหน้า แล้วแสดงผลในการ์ดเดิม (ไม่เปิดหน้าต่างใหม่)
      final path = shot.isEmpty ? _qSimFace : shot;
      final Uint8List bytes;
      try {
        bytes = path.startsWith('assets/')
            ? (await rootBundle.load(path)).buffer.asUint8List()
            : await XFile(path).readAsBytes();
      } catch (_) {
        return;
      }
      final hits =
          _faceRank(bytes, male: path.startsWith('assets/images/er_face3d'));
      Future.delayed(const Duration(milliseconds: 1600), () {
        if (!mounted || !_qCamOn || _qCamStage != 1) return;
        HapticFeedback.mediumImpact();
        setState(() {
          _qFaceHits = hits;
          _qFaceSel = 0;
          _qCamStage = 2;
        });
      });
      return;
    }
    Future.delayed(Duration(milliseconds: _ptPhone ? 2600 : 1600), () {
      if (!mounted || !_qCamOn) return;
      // มือถือ: แสดงผลในฉากเดิม (ผู้ป่วยรายนี้ส่งตรวจไปแล้ว)
      if (_ptPhone) {
        HapticFeedback.mediumImpact();
        return setState(() => _qCamStage = 2);
      }
      setState(() => _qCamOn = false);
      Future.delayed(const Duration(milliseconds: 620), () {
        if (mounted) _qReadDup();
      });
    });
  }

  /// เปิดเคสผู้ป่วยที่เลือกจากผลสแกนใบหน้า (ไม่ต้องลงทะเบียนซ้ำ)
  void _qFaceOpenSel() {
    if (_qFaceHits.isEmpty) return;
    final hn = _qFaceHits[_qFaceSel.clamp(0, _qFaceHits.length - 1)].$1;
    final p = _patients.where((x) => x.hn == hn).firstOrNull;
    if (p == null) return;
    HapticFeedback.selectionClick();
    setState(() => _qCamOn = false);
    _faceOpenPatient(p);
  }

  /// สแกนใหม่ = กลับไปเล็งกรอบในการ์ดเดิม
  void _qFaceRescan() {
    HapticFeedback.selectionClick();
    setState(() {
      _qCamStage = 0;
      _qFaceHits = const [];
    });
  }

  /// ไม่มีในรายชื่อ = ขั้นเลือกวิธีลงทะเบียนผู้ป่วยใหม่ในการ์ดเดิม (ไม่ทิ้งไปหน้าฟอร์มเปล่า)
  void _qFaceRegisterNew() {
    HapticFeedback.selectionClick();
    setState(() => _qCamStage = 3);
  }

  /// ผู้ป่วยใหม่ → อ่านบัตรประชาชน (ปิดการ์ดนี้ แล้วเปิดการ์ดอ่านบัตร)
  void _qFaceNewRead() {
    HapticFeedback.selectionClick();
    setState(() => _qCamOn = false);
    Future.delayed(const Duration(milliseconds: 620), () {
      if (mounted) _qReadOpen();
    });
  }

  /// ผู้ป่วยใหม่ → ถ่ายภาพบัตร (เปลี่ยนการ์ดนี้เป็นโหมดถ่ายภาพบัตร ไม่ต้องปิดเปิดใหม่)
  void _qFaceNewPhoto() {
    HapticFeedback.selectionClick();
    _qKind = 'cam';
    setState(() {
      _qCamFace = false;
      _qCamStage = 0;
      _qFaceHits = const [];
    });
  }

  /// ผู้ป่วยใหม่ → ไม่ทราบชื่อ ลงทะเบียนก่อน (ทางเดียวกับปุ่มในเมนู)
  void _qFaceNewUnknown() {
    HapticFeedback.selectionClick();
    setState(() => _qCamOn = false);
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      _qUnknownOpen();
    });
  }

  /// ไม่มีในรายชื่อ (คอลัมน์ขวา): ยังไม่มีประวัติ = ผู้ป่วยใหม่ เลือกวิธีระบุตัวตน (แถวรายการ ไม่มีปุ่มแข่งกัน)
  Widget _qFaceNewOptions() => Column(
          key: const ValueKey('face-new'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('ยังไม่มีประวัติในระบบ',
                style: _t(24.0, color: _inkTitle, weight: FontWeight.w700)),
            const SizedBox(height: 2.0),
            Text('ลงทะเบียนเป็นผู้ป่วยใหม่ เลือกวิธีที่สะดวก',
                style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
            const SizedBox(height: 14.0),
            _gListRow(
              first: true,
              lead: const _McGIcon(Icons.credit_card_rounded, navy: true),
              title: 'อ่านบัตรประชาชน',
              sub: 'เสียบบัตรที่เครื่องอ่าน ได้ข้อมูลครบที่สุด',
              onTap: _qFaceNewRead,
            ),
            _gListRow(
              lead: const _McGIcon(Icons.photo_camera_rounded, navy: true),
              title: 'ถ่ายภาพบัตรประชาชน',
              sub: 'ใช้กล้องของเครื่องนี้ เมื่อไม่มีเครื่องอ่านบัตร',
              onTap: _qFaceNewPhoto,
            ),
            _gListRow(
              lead: const _McGIcon(Icons.person_off_rounded, navy: true),
              title: 'ไม่ทราบชื่อ ลงทะเบียนก่อน',
              sub: 'ผู้ป่วยไม่มีบัตรหรือพูดไม่ได้ ระบุตัวตนทีหลัง',
              onTap: _qFaceNewUnknown,
            ),
            const SizedBox(height: 18.0),
            Align(
              alignment: Alignment.centerLeft,
              child: _qPill('กลับไปดูรายชื่อ', () {
                HapticFeedback.selectionClick();
                setState(() => _qCamStage = 2);
              }),
            ),
          ]);

  /// ผลสแกนใบหน้า (คอลัมน์ขวาของการ์ด): การ์ดผู้ป่วยรายที่เลือก (ภาษาเดียวกับผลอ่านบัตร) +
  /// รายอื่นที่หน้าคล้ายเป็นแถวรายการ (แตะ = เลือก) · ปุ่มหลัก "เปิดเคส" อยู่ในรอยเว้าการ์ด · "สแกนใหม่" บนช่องกล้อง
  Widget _qFaceResult() {
    final hits = [
      for (final (hn, sc) in _qFaceHits)
        for (final p in _patients)
          if (p.hn == hn) (p, sc),
    ];
    if (hits.isEmpty) return const SizedBox();
    final sel = _qFaceSel.clamp(0, hits.length - 1);
    final (p, sc) = hits[sel];
    final c = erCaseOf(p.hn);
    Widget meta(String k, String v) => Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Row(children: [
            SizedBox(
              width: 64.0,
              child: Text(k,
                  style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
            ),
            Expanded(
              child: Text(v,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _num(13.0, color: _inkTitle, weight: FontWeight.w600)),
            ),
          ]),
        );
    final others = [
      for (final (i, h) in hits.indexed)
        if (i != sel) (i, h),
    ];
    return Column(
        key: ValueKey('face-res-$sel'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('พบผู้ป่วยที่หน้าตรงกัน',
              style: _t(24.0, color: _inkTitle, weight: FontWeight.w700)),
          const SizedBox(height: 2.0),
          Text('ถามชื่อให้ตรงกับข้อมูลก่อนเปิดเคสทุกครั้ง',
              style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
          const SizedBox(height: 12.0),
          // รายที่เลือก: การ์ดซ้อน ขาว ขอบ 0.5 (แบบผลอ่านบัตร)
          Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12.0),
                child: _facePic(p.hn,
                    width: 60.0, height: 72.0, fit: BoxFit.cover),
              ),
              const SizedBox(width: 16.0),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(p.name,
                                  maxLines: 2,
                                  style: _t(18.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 8.0),
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('${(sc * 100).round()}%',
                                      style: _num(20.0,
                                          color: _blue,
                                          weight: FontWeight.w700)),
                                  Text('ความคล้าย',
                                      style: _t(11.0,
                                          color: _ink3,
                                          weight: FontWeight.w500)),
                                ]),
                          ]),
                      meta('HN', p.hn),
                      meta('อายุ', c.ageText),
                      if (c.allergies.isNotEmpty) ...[
                        const SizedBox(height: 8.0),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10.0, vertical: 3.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCE8E6),
                            borderRadius: BorderRadius.circular(100.0),
                          ),
                          child: Text('แพ้ยา ${c.allergies.join(', ')}',
                              style: _t(12.0,
                                  color: _red, weight: FontWeight.w700)),
                        ),
                      ],
                    ]),
              ),
            ]),
          ),
          const SizedBox(height: 12.0),
          if (others.isNotEmpty) ...[
            Text('หน้าคล้ายรายอื่น แตะเพื่อเลือก',
                style: _t(12.0, color: _ink3, weight: FontWeight.w600)),
            for (final (j, (i, (q, s2))) in others.indexed)
              _gListRow(
                first: j == 0,
                compact: true,
                lead: ClipOval(
                  child: _facePic(q.hn,
                      width: 36.0, height: 36.0, fit: BoxFit.cover),
                ),
                title: q.name,
                sub: 'HN ${q.hn}',
                trail: Text('${(s2 * 100).round()}%',
                    style: _num(14.0, color: _ink2, weight: FontWeight.w600)),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _qFaceSel = i);
                },
              ),
          ],
          // ไม่มีใครตรง = ตัวเลือกสุดท้ายของรายการ (ไม่ใช่ปุ่มแข่งกับปุ่มหลัก)
          _gListRow(
            first: others.isEmpty,
            compact: true,
            lead: const SizedBox.square(
                dimension: 36.0,
                child: FittedBox(
                    child:
                        _McGIcon(Icons.person_add_alt_1_rounded, navy: true))),
            title: 'ไม่มีในรายชื่อนี้',
            sub: 'ลงทะเบียนเป็นผู้ป่วยใหม่',
            onTap: _qFaceRegisterNew,
          ),
          // ปุ่มหลัก "เปิดเคส" อยู่ในรอยเว้ามุมขวาล่างของการ์ด · "สแกนใหม่" อยู่บนช่องกล้อง
          // เว้นที่เหนือรอยเว้า (รายการไม่ทับปุ่มหลัก)
          const SizedBox(height: 40.0),
        ]);
  }

  /// ภาพใบหน้าจำลอง (เครื่องไม่มีกล้อง) = หุ่น 3D มองตรง (ภาพเดียวกับช่องกล้อง [FaceSim])
  String get _qSimFace => FaceSim.frames.first;

  void _qSearchClose() {
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _qHnView = false);
  }

  /// เปิดโหมดอุบัติเหตุหมู่ (จากหน้าส่งตรวจ หรือจากคำถาม MCI ในหน้าคัดกรอง)
  /// เปิดเป็นการ์ดใหญ่ขยายจากการ์ดในเมนู (แบบการ์ดอ่านบัตร): เหตุการณ์ที่ยังรับอยู่ หรือขั้นตอน + ปุ่มเปิดเหตุการณ์
  void _mciOpen() {
    _mciDoneHns = []; // ออกจากสถานะส่งสำเร็จ
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    final mb = _qMciKey.currentContext?.findRenderObject() as RenderBox?;
    final st = _qStageKey.currentContext?.findRenderObject() as RenderBox?;
    if (mb != null && st != null && mb.hasSize) {
      _qMorphFromMci = mb.localToGlobal(Offset.zero, ancestor: st) & mb.size;
    }
    _qKind = 'mci';
    final m = _mci;
    final live = m.events.lastIndexWhere((e) => e.active);
    setState(() {
      _qIntro = true;
      m.on = true;
      if (live >= 0) m.cur = live;
      // มือถือ: เห็นรายการเหตุก่อนเสมอ แม้ยังไม่มีเหตุ (ผู้ใช้ 2026-12-23)
      m.step = 5;
      if (_ptPhone) m.events.removeWhere((e) => e.blank);
    });
  }

  /// เริ่มเหตุการณ์ใหม่ = กลุ่มถัดไป (A B C …) · ร่างที่ยังไม่ได้เริ่มรับถูกทิ้ง
  void _mciNewEvent() {
    _mciDoneHns = []; // ออกจากสถานะส่งสำเร็จ
    final m = _mci;
    m.events.removeWhere((e) => e.blank);
    m.events.add(_MciEvent(m.nextGroup()));
    m
      ..cur = m.events.length - 1
      ..step = 0;
    _regCtl('mciPlace').clear();
    _regCtl('mciName').clear();
    _mciSlot = 0;
    _mciCoinSt.clear();
  }

  /// เปิดภาพรวมของกลุ่ม [e] (การ์ดกลุ่มในแผงรายชื่อ)
  void _mciOpenBoard(_MciEvent e) {
    _mciDoneHns = []; // ออกจากสถานะส่งสำเร็จ
    _openQuickRegister();
    _qKind = 'mci';
    final m = _mci;
    setState(() => m
      ..on = true
      ..cur = m.events.indexOf(e)
      ..step = 3);
  }

  /// ออกจากหน้าผู้ป่วยที่เปิดจากหน้าเหตุการณ์ = กลับหน้าเหตุการณ์นั้น (เปิดมาจากที่อื่น = ไม่ทำอะไร)
  void _mciPtReturn() {
    final b = _mciPtBack;
    _mciPtBack = null;
    if (b == null || b.hn != _sceneHn || !_mci.events.contains(b.ev)) return;
    setState(() => _open = b.open);
    _mciOpenBoard(b.ev);
  }

  /// เปิดหน้าผู้ป่วยของผู้บาดเจ็บที่ระบุตัวตนแล้ว จากหน้าเหตุการณ์
  void _mciOpenPatient(_MciCase c) {
    final p = _patients.where((x) => x.hn == _mciHnNow(c)).firstOrNull;
    if (p == null) return;
    final ev = _mci.ev;
    final from = _open;
    _mciClose();
    _faceOpenPatient(p);
    // กดกลับจากหน้าผู้ป่วย = กลับมาหน้าเหตุการณ์นี้
    setState(() {
      _detailTab = 0;
      _mciPtBack = (ev: ev, hn: p.hn, open: from);
    });
  }

  /// สลับไปดูกลุ่มอื่นในภาพรวม
  void _mciPickGroup(_MciEvent e) {
    HapticFeedback.selectionClick();
    _mciFormSave();
    final m = _mci;
    setState(() => m
      ..cur = m.events.indexOf(e)
      ..step = 3);
  }

  void _mciClose() {
    _mciDoneHns = []; // ออกจากสถานะส่งสำเร็จ
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    _mciFormSave();
    final m = _mci;
    setState(() {
      m.on = false;
      // ร่างที่ยังไม่ได้เริ่มรับ = ทิ้ง
      final keep = m.events.isEmpty ? null : m.ev;
      m.events.removeWhere((e) => e.blank);
      m.cur = keep == null ? 0 : math.max(0, m.events.indexOf(keep));
    });
  }

  /// ช่องชื่อเหตุ/สถานที่ใช้ร่วมกันทุกเหตุการณ์: ออกจากหน้าเหตุการณ์ = เก็บลงเหตุนั้น
  void _mciFormSave() {
    final m = _mci;
    if (m.events.isEmpty || !m.active || m.step != 0) return;
    m.title = _regCtl('mciName').text.trim();
    m.place = _regCtl('mciPlace').text.trim();
  }

  void _mciGo(int step) {
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    _mciFormSave();
    // เข้าหน้าเหตุการณ์ของเหตุที่เปิดแล้ว = แสดงชื่อ/สถานที่ของเหตุนั้น ไม่ใช่ของเหตุล่าสุดที่พิมพ์
    if (step == 0 && _mci.events.isNotEmpty && _mci.active) {
      _regCtl('mciName').text = _mci.title;
      _regCtl('mciPlace').text = _mci.place;
    }
    setState(() {
      _mci.step = step;
      _mciDoneHns = [];
    });
  }

  void _mciSetExpected(int n) {
    HapticFeedback.selectionClick();
    // อุบัติเหตุหมู่ = ผู้บาดเจ็บอย่างน้อย 2 ราย
    setState(() => _mci.expected = n.clamp(2, 99));
  }

  /// เริ่มรับ: จำสถานที่เกิดเหตุ แล้วไปหน้ารับผู้บาดเจ็บ
  void _mciStart() {
    HapticFeedback.mediumImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    final m = _mci;
    setState(() {
      m.place = _regCtl('mciPlace').text.trim();
      m.title = _regCtl('mciName').text.trim();
      m.active = true;
      m.openedAt = DateTime.now();
      m.step = 1;
    });
  }

  String _mciNewHn() {
    final m = _mci;
    m.hnBase ??= int.parse(_regNewHn());
    return '${m.hnBase! + m.hnSeq++}';
  }

  /// รับผู้บาดเจ็บ 1 ราย ตามสีที่คัดแยก: ได้ HN และหมายเลขป้ายถัดไป (MCI-001 นับต่อเนื่องทุกสี) ทันที
  void _mciAdd(int tag) {
    HapticFeedback.lightImpact();
    final m = _mci;
    final c =
        _MciCase(_mciNewHn(), tag, m.nextNo(), DateTime.now(), m.ev.group);
    setState(() {
      m.cases.add(c);
      m.sortCases();
      m.lastHn = c.hn;
    });
  }

  /// เปลี่ยนสี (คัดแยกซ้ำ): หมายเลขป้ายเดิม (แบบ HOSxP ER: เลขผูกกับป้ายที่ติดตัว ไม่เปลี่ยนตามสี)
  void _mciRetag(_MciCase c, int tag) {
    if (c.tag == tag) return;
    HapticFeedback.selectionClick();
    final m = _mci;
    setState(() {
      c.tag = tag;
      m.sortCases();
      m.lastHn = c.hn;
    });
  }

  Future<void> _mciRemove(_MciCase c) async {
    final ok = await _paperDialog<bool>(context,
        heading: 'ลบ ${c.name}?',
        sub: 'ลบออกจากรายการที่ยังไม่ได้ส่ง หมายเลขป้ายนี้จะไม่ถูกใช้ซ้ำ',
        actions: const [('ยกเลิก', false, false), ('ลบ', true, true)]);
    if (ok != true || !mounted) return;
    setState(() => _mci.cases.remove(c));
  }

  /// ส่งทุกรายเข้าห้องฉุกเฉินทีเดียว: สีที่มี ESI = รอตรวจตามระดับ · ดำ = อยู่ในรายชื่อคัดกรอง (พื้นที่แยก)
  void _mciSend() {
    final m = _mci;
    final n = m.cases.length;
    if (n == 0 || m.sent.length + n < 2) return;
    final hns = <String>[];
    for (final c in m.cases.reversed) {
      final lv = _mciTags[c.tag].esi;
      _patients.insert(
          0,
          _P(c.hn, c.name, lv != null ? _Stage.waitDoctor : _Stage.triage, 0,
              esi: lv == null ? null : _Esi.values[lv - 1],
              type: _Ptype.trauma,
              note: 'อุบัติเหตุหมู่'));
      erNewCases[c.hn] = erBlankCase(c.hn,
          sex: c.sex == 'ไม่ทราบ' ? null : c.sex, ageLabel: c.age);
      m.sent[c.hn] = c;
      hns.insert(0, c.hn);
    }
    m.cases.clear();
    m.lastHn = null;
    _regCount += n;
    ErFeedback.confirm();
    unawaited(Posthog().capture(
      eventName: 'mci_registered',
      properties: {'patient_count': n},
    ).catchError((_) {}));
    // อยู่หน้าเดิม แสดงสถานะส่งสำเร็จ (ผู้ใช้ 2026-12-02) · ออกไปรายชื่อผู้ป่วยเมื่อกดเอง
    setState(() {
      _mciDoneHns = hns;
      _mciDoneAt = DateTime.now();
    });
  }

  /// หลังส่งสำเร็จ: ไปที่รายชื่อผู้ป่วย (มีสีที่ได้ระดับ = กลุ่มรอตรวจ · มีแต่ดำ = คัดกรอง)
  void _mciLeaveDone() {
    final m = _mci;
    // มือถือ: หน้าตรวจรักษาเปิดทีละคน ไม่มีแถบรายชื่อ → ไปหน้าเหตุการณ์ (การ์ดทุกคนที่เพิ่งส่ง)
    // (ผู้ใช้ 2026-12-23 "กดไปดูหน้ารายชื่อผู้ป่วยทำไมพามานี่")
    if (_ptPhone) {
      HapticFeedback.selectionClick();
      setState(() {
        _mciDoneHns = [];
        m.step = 3;
      });
      return;
    }
    bool lit(String hn) => _mciTags[m.sent[hn]?.tag ?? 3].esi != null;
    final colored = _mciDoneHns.any(lit);
    final show = _mciDoneHns.where((hn) => lit(hn) == colored).firstOrNull;
    setState(() {
      if (show != null) _sceneHn = show;
      _mciDoneHns = [];
      m.on = false;
      m.listOnly = true;
      _regOpen = false;
      _regQuick = false;
      _open = colored ? _Phase.of(_Stage.waitDoctor) : _Phase.triage;
      _listFilter = _ListFilter.all;
    });
  }

  /// ค้นหาให้ญาติ (คู่มือ HOSxP ER หัวข้อ "ค้นหาให้ญาติ (แจ้งญาติแล้ว)"):
  /// ญาติมักรู้แค่ลักษณะหรือการแต่งกาย → พิมพ์ค้นหา ชื่อ ลักษณะ การแต่งกาย เพศ วัย สี หมายเลขป้าย HN
  /// เหลือเฉพาะรายที่ตรง · แตะราย = ใส่ "แจ้งผู้ใด / ช่องทาง" แล้วกด แจ้งญาติแล้ว (เก็บเวลาที่แจ้ง)
  Future<void> _mciRelatives() async {
    final m = _mci;
    final q = TextEditingController();
    final who = TextEditingController();
    String? open;
    String nameOf(_MciCase c) =>
        // รวมเวชระเบียนแล้ว = ชื่อจริง (เดิมหาด้วย HN ชั่วคราว ค้นชื่อจริงไม่เจอ)
        _patients.where((p) => p.hn == _mciHnNow(c)).firstOrNull?.name ??
        c.name;
    await _paperDialog<bool>(context,
        heading: 'ค้นหาให้ญาติ',
        sub: _ptPhone
            ? 'พิมพ์ชื่อ ลักษณะ หรือหมายเลขป้าย'
            : 'พิมพ์ชื่อ ลักษณะ การแต่งกาย หรือหมายเลขป้าย',
        icon: Icons.person_search_rounded,
        body: StatefulBuilder(builder: (context, setLocal) {
      final key = q.text.trim().toLowerCase();
      final all = m.sent.values.toList()
        ..sort((a, b) =>
            a.tag != b.tag ? a.tag.compareTo(b.tag) : a.no.compareTo(b.no));
      final hits = [
        for (final c in all)
          if (key.isEmpty ||
              [
                nameOf(c),
                c.desc,
                c.sex ?? '',
                c.age ?? '',
                'สี${_mciTags[c.tag].name}',
                c.tagNo,
                _mciHnNow(c),
              ].any((s) => s.toLowerCase().contains(key)))
            c
      ];
      Widget input(TextEditingController ctl, String hint,
              {IconData? icon, ValueChanged<String>? onChanged}) =>
          Container(
            height: 44.0,
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            decoration: BoxDecoration(
              color: _panelSoft,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Row(children: [
              if (icon != null) ...[
                Icon(icon, size: 18.0, color: _ink3),
                const SizedBox(width: 8.0),
              ],
              Expanded(
                child: TextField(
                  controller: ctl,
                  onChanged: onChanged,
                  style: _t(15.0, color: _inkTitle, weight: FontWeight.w600),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: _t(14.0, color: _ink3, weight: FontWeight.w500),
                  ),
                ),
              ),
            ]),
          );
      return SizedBox(
        width: 460.0,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              input(q, 'เช่น เสื้อแดง ผู้หญิง MCI-003',
                  icon: Icons.search_rounded,
                  onChanged: (_) => setLocal(() {})),
              const SizedBox(height: 8.0),
              ConstrainedBox(
                // มือถือ: แป้นพิมพ์ขึ้น = รายชื่อเตี้ยลง เลื่อนดู (เดิมล้น)
                constraints: BoxConstraints(
                    maxHeight:
                        _ptPhone && View.of(context).viewInsets.bottom > 0.0
                            ? 124.0
                            : 320.0),
                child: hits.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20.0),
                        child: Text('ไม่พบผู้บาดเจ็บที่ตรงกับคำค้น',
                            textAlign: TextAlign.center,
                            style: _t(14.0,
                                color: _ink3, weight: FontWeight.w500)),
                      )
                    : ListView(shrinkWrap: true, children: [
                        for (final (i, c) in hits.indexed) ...[
                          if (i > 0) Container(height: 1.0, color: _line),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setLocal(() {
                              open = open == c.hn ? null : c.hn;
                              who.text = c.notified ?? '';
                            }),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10.0),
                              child: Row(children: [
                                Container(
                                  width: 10.0,
                                  height: 10.0,
                                  decoration: BoxDecoration(
                                      color: _mciTags[c.tag].color,
                                      shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 10.0),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(nameOf(c),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _t(14.0,
                                                color: _inkTitle,
                                                weight: FontWeight.w700)),
                                        Text(
                                            [
                                              c.tagNo,
                                              if (c.sex != null) c.sex!,
                                              if (c.age != null) c.age!,
                                              if (c.desc.isNotEmpty) c.desc,
                                            ].join('  '),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: _t(12.5,
                                                color: _ink3,
                                                weight: FontWeight.w500)),
                                      ]),
                                ),
                                if (c.notified != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8.0, vertical: 2.0),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE6F4EA),
                                      borderRadius:
                                          BorderRadius.circular(100.0),
                                    ),
                                    child: Text('แจ้งญาติแล้ว',
                                        style: _t(11.5,
                                            color: const Color(0xFF137333),
                                            weight: FontWeight.w600)),
                                  ),
                              ]),
                            ),
                          ),
                          // แจ้งญาติแล้ว: แจ้งผู้ใด / ช่องทาง (เช่น แจ้งบิดาทางโทรศัพท์)
                          if (open == c.hn)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: Row(children: [
                                Expanded(
                                    child: input(who, 'แจ้งผู้ใด / ช่องทาง')),
                                const SizedBox(width: 8.0),
                                _Press(
                                  radius: 100.0,
                                  child: GestureDetector(
                                    onTap: () {
                                      final t = who.text.trim();
                                      if (t.isEmpty) return;
                                      HapticFeedback.selectionClick();
                                      setLocal(() {
                                        c
                                          ..notified = t
                                          ..notifiedAt = DateTime.now();
                                        open = null;
                                      });
                                      setState(() {});
                                    },
                                    child: Container(
                                      height: 44.0,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16.0),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: _blue,
                                        borderRadius:
                                            BorderRadius.circular(100.0),
                                      ),
                                      child: Text('แจ้งญาติแล้ว',
                                          style: _t(14.0,
                                              color: Colors.white,
                                              weight: FontWeight.w700)),
                                    ),
                                  ),
                                ),
                              ]),
                            ),
                        ],
                      ]),
              ),
            ]),
      );
    }), actions: const [('ปิด', true, true)]);
    // หน้าต่างยังเลื่อนปิดอยู่ ช่องพิมพ์ยังใช้ตัวควบคุมนี้: ทิ้งทันที = จอแดง
    Future.delayed(const Duration(milliseconds: 700), () {
      q.dispose();
      who.dispose();
    });
  }

  Future<void> _mciEnd() async {
    final ok = await _paperDialog<bool>(context,
        heading: 'ปิดเหตุ ${_mci.ev.label}?',
        sub:
            'หยุดรับผู้บาดเจ็บของกลุ่มนี้ ผู้ที่ยังไม่ระบุตัวตนยังอยู่ในรายการรอระบุตัวตน',
        icon: Icons.flag_rounded,
        actions: const [('ยกเลิก', false, false), ('ปิดเหตุ', true, true)]);
    if (ok != true || !mounted) return;
    final m = _mci;
    setState(() {
      final e = m.ev;
      e
        ..active = false
        ..cases.clear();
      // มือถือ: ปิดเหตุแล้วกลับไปรายการเหตุ
      m.on = _ptPhone;
      if (_ptPhone) m.step = 5;
      // ระบุตัวตนครบแล้ว = ปิดกลุ่มนี้ไปเลย (การ์ดในแผงรายชื่อหายไป)
      if (e.waiting.isEmpty) m.events.remove(e);
      m.cur = math.max(0, math.min(m.cur, m.events.length - 1));
      if (m.events.every((x) => x.sent.isEmpty)) m.listOnly = false;
      if (m.events.every((x) => !x.active)) {
        m
          ..hnBase = null
          ..hnSeq = 0;
      }
    });
  }

  void _mciIdentifyOpen(String hn) {
    HapticFeedback.selectionClick();
    _mciIdDone = null; // เข้าระบุรายใหม่ = ออกจากสถานะสำเร็จของรายก่อน
    _mciIdHit = null;
    // เลข/ชื่อที่พิมพ์ของคนก่อนต้องไม่ค้างมาถึงคนนี้
    _regCtl('q').clear();
    _regCtl('qName').clear();
    _phFindEdit = _phNameGone = _phNameDup = false;
    _regCtl('mciId').clear();
    _regCtl('mciPtName').clear();
    setState(() => _mci
      ..identifyHn = hn
      ..idMethod = -1
      ..idReading = false
      ..idFound = false
      ..step = 4);
  }

  /// เลือกวิธีระบุตัวตน · อ่านบัตร = จำลองอ่าน 0.9 วิ แล้วพบในระบบ
  void _mciIdMethod(int k) {
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    final m = _mci;
    final run = ++_mciIdRun;
    setState(() {
      m
        ..idMethod = k
        ..idFound = false
        ..idReading = k == 0;
      _mciIdStep = k == 0 ? 0 : -1;
      _mciIdPct = 0.0;
      _mciIdItem = '';
    });
    if (k != 0) return;
    // อ่านบัตรจำลอง: ขั้นเดียวกับหน้าอ่านบัตร (เชื่อมเครื่อง → พบบัตร → อ่านชิป → ค้นประวัติ → เสร็จ)
    bool alive() => mounted && run == _mciIdRun && m.idMethod == 0;
    Future<bool> wait(int ms) async {
      await Future.delayed(Duration(milliseconds: ms));
      return alive();
    }

    () async {
      if (!await wait(700)) return;
      setState(() => _mciIdStep = 1);
      if (!await wait(600)) return;
      setState(() => _mciIdStep = 2);
      for (final (item, to) in const [
        ('ข้อมูลส่วนตัว', 0.4),
        ('ที่อยู่', 0.65),
        ('รูปถ่าย', 1.0)
      ]) {
        setState(() => _mciIdItem = item);
        while (_mciIdPct < to - 1e-6) {
          if (!await wait(30)) return;
          setState(() => _mciIdPct = math.min(to, _mciIdPct + 0.03));
        }
      }
      setState(() => _mciIdStep = 3);
      if (!await wait(700)) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _mciIdStep = 4;
        m
          ..idReading = false
          ..idFound = true;
      });
    }();
  }

  /// ค้นหา: ต้องตรงทั้งค่า (HN เลขบัตร หรือเบอร์โทร) เหมือนหน้าค้นหา HN
  void _mciIdSearch(String q) {
    final d = q.replaceAll(RegExp(r'[\s-]'), '');
    setState(() => _mci.idFound =
        d == _mciRec.hn || d == _mciRec.cid || d == _mciRec.phone);
  }

  /// รวมเวชระเบียน (พบในระบบ) หรือบันทึกชื่อจริง (ผู้ป่วยใหม่): ถามยืนยันก่อน
  Future<void> _mciMerge({String? asName}) async {
    final m = _mci;
    final hn = m.identifyHn;
    if (hn == null) return;
    final i = _patients.indexWhere((p) => p.hn == hn);
    if (i < 0) return;
    final manual = asName != null || m.idMethod == 2;
    final name =
        asName ?? (manual ? _regCtl('mciPtName').text.trim() : _mciRec.name);
    if (name.isEmpty) return;
    final newHn = manual ? hn : _mciRec.hn;
    if (!manual && m.isMci(newHn)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('HN $newHn รวมกับผู้บาดเจ็บรายอื่นไปแล้ว',
              style: _t(12.0, color: Colors.white))));
      return;
    }
    // ชื่อเดิม = ชื่อบนการ์ดผู้บาดเจ็บที่เห็นอยู่ (สี + MCI-001 + กลุ่ม)
    final old = m.sent[hn]?.name ?? _patients[i].name;
    final ok = await _paperDialog<bool>(context,
        heading: manual ? 'บันทึกชื่อจริง?' : 'รวมเวชระเบียน?',
        sub: manual
            ? '$old จะเปลี่ยนเป็น $name แล้วเปลี่ยนป้ายข้อมือให้ตรง'
            : 'ประวัติของ $old ย้ายไปอยู่ $name HN $newHn',
        icon: Icons.how_to_reg_rounded,
        actions: [
          ('ยกเลิก', false, false),
          (manual ? 'บันทึก' : 'รวม', true, true)
        ]);
    if (ok != true || !mounted) return;
    final p = _patients[i];
    setState(() {
      _patients[i] = _P(newHn, name, p.stage, p.waitMin,
          esi: p.esi, bed: p.bed, note: p.note, type: p.type);
      final c = m.sent.remove(hn);
      if (c != null) m.sent[newHn] = c;
      // หน้าผู้ป่วยที่เปิดค้างอยู่ตาม HN ใหม่ไปด้วย (ไม่งั้นหา HN เดิมไม่เจอ แล้วไปแสดงผู้ป่วยคนแรก)
      if (_sceneHn == hn) _sceneHn = newHn;
      if (!manual) {
        // HN จริง: เท่าที่ระบบมี (อายุ เพศ แพ้ยา โรคประจำตัว) · สัญญาณชีพที่วัดแล้วย้ายตามมา
        final r = _mciPeople.firstWhere((x) => x.hn == newHn);
        erNewCases[newHn] = erBlankCase(newHn,
            sex: r.sex,
            age: r.age,
            allergies: [if (r.allergy.isNotEmpty) r.allergy],
            underlying: r.under);
        erNewCases.remove(hn);
        _mciMoveRecords(hn, newHn);
      }
      m.identified.add(newHn);
      // อยู่หน้าเดิม (การ์ดเดิมใต้พื้นเขียว) แล้วแสดงสำเร็จ ไม่เด้งกลับภาพรวม
      m.identifyHn = newHn;
      _mciIdDone =
          (old: old, name: name, hn: newHn, manual: manual, at: DateTime.now());
    });
  }

  /// ย้ายทุกอย่างที่บันทึกไว้กับ HN ชั่วคราวไปอยู่ HN จริง (2026-12-24)
  /// กล่องยืนยันบอกว่า "ประวัติย้ายไปอยู่ …" เดิมย้ายแค่สัญญาณชีพ ซักประวัติ คำสั่ง ภาพวาดหายจากหน้าผู้ป่วย
  /// เพิ่มที่เก็บข้อมูลต่อ HN ใหม่ = เพิ่มในรายการนี้ด้วย
  void _mciMoveRecords(String from, String to) {
    // คีย์ 3 แบบ: HN ล้วน · 'HN|…' · 'H:HN:…' (สำเนาค่าของคำสั่งในประวัติ)
    String? key(String k) => k == from
        ? to
        : k.startsWith('$from|')
            ? '$to${k.substring(from.length)}'
            : k.startsWith('H:$from:')
                ? 'H:$to${k.substring(from.length + 2)}'
                : null;
    void map(Map<String, dynamic> m) {
      for (final k in m.keys.toList()) {
        final n = key(k);
        if (n == null) continue;
        final v = m.remove(k), old = m[n];
        // HN จริงมีข้อมูลอยู่แล้ว = รวมกัน ไม่ทับ
        if (old is List && v is List) {
          old.addAll(v);
        } else if (old is Map && v is Map) {
          v.forEach((a, b) => old.putIfAbsent(a, () => b));
        } else if (old is Set && v is Set) {
          old.addAll(v);
        } else {
          m[n] = v;
        }
      }
    }

    void set(Set<String> x) {
      for (final k in x.toList()) {
        if (key(k) case final n?) {
          x
            ..remove(k)
            ..add(n);
        }
      }
    }

    for (final m in <Map<String, dynamic>>[
      // สัญญาณชีพ คัดกรอง ซักประวัติ
      erVsAdded, erAdded, _hxRecs, _triLog, _regSent, _regArr, _ftOpened,
      _ftCriteria,
      // HPI ตรวจร่างกาย หัตถการ อุบัติเหตุ
      _hpiLog, _peShots, _procShots, _accStore, _accDrafts, _accNarratives,
      _accNarrBy, _accLive,
      // คำสั่งแพทย์และผลการทำ
      _soSaved, _soAccepted, _soKeyedBy, _soOrderBy, _soOrderAt, _soVal,
      _soNote,
      _soOpt, _soCats, _soSoap, _taskExtra, _taskRounds, _taskRec,
      // Observe แผนพยาบาล นัด ใบรับรอง Consult
      _obsRec, _obsDrafts, _ndxStore, _apptStore, _apptNone, _mcStore, _csSent,
    ]) {
      map(m);
    }
    for (final x in [
      _hxSaved, _ftReal, _ftDoneSeeded, _orderTaskSeeded, _labSeen,
      _orderSeen, //
      _soContHn, _soSetPicked, _soDraftHn, _icd9ProcDismissed, _pinned,
    ]) {
      set(x);
    }
    // ฟอร์มที่กรอกค้างอยู่ยังเป็นของคนเดิม
    if (_speechHn == from) _speechHn = to;
    if (_wfVsFor == from) _wfVsFor = to;
    if (_admFor == from) _admFor = to;
  }

  /// หน้าเขียวหลังรวมเวชระเบียน / บันทึกชื่อจริง (แท็บเล็ตและมือถือ)
  Widget _mciIdDoneView(
          ({String old, String name, String hn, bool manual, DateTime at}) d) =>
      _MciSentSuccess(
        key: ValueKey('mci-id-done-${d.hn}-${d.at}'),
        count: 0,
        at: d.at,
        by: ErSession.instance.user?.name ?? '',
        base: _t(16.0),
        title: d.manual ? 'บันทึกชื่อจริงเรียบร้อย' : 'รวมเวชระเบียนเรียบร้อย',
        lines: [
          d.manual
              ? '${d.old}${_ptPhone ? '\n' : ' '}เปลี่ยนเป็น ${d.name} แล้ว'
              : 'ประวัติของ ${d.old}${_ptPhone ? '\n' : ' '}ย้ายไปอยู่ ${d.name}${_ptPhone ? '\n' : ' '}HN ${d.hn}',
          if (d.manual) 'เปลี่ยนป้ายข้อมือให้ตรง',
          if (_mci.waiting.isNotEmpty)
            'รอระบุตัวตนอีก ${_mci.waiting.length} ราย',
        ],
        listLabel:
            _mci.waiting.isNotEmpty ? 'ระบุรายถัดไป' : 'ดูผู้บาดเจ็บทั้งหมด',
        onList: () => _mciIdLeave(next: _mci.waiting.isNotEmpty),
        moreLabel: _mci.waiting.isNotEmpty ? 'ดูผู้บาดเจ็บทั้งหมด' : null,
        onMore: _mciIdLeave,
      );

  /// ออกจากสถานะรวมเวชระเบียนสำเร็จ: [next] = ระบุรายถัดไปที่ยังรอ · ไม่งั้นกลับภาพรวมผู้บาดเจ็บ
  void _mciIdLeave({bool next = false}) {
    final m = _mci;
    final w = m.waiting;
    _mciIdDone = null;
    if (next && w.isNotEmpty) {
      _mciIdentifyOpen(w.first);
      return;
    }
    setState(() => m
      ..identifyHn = null
      ..step = 3);
  }

  /// เลือกผู้ป่วยจากผลค้นหา → เติมข้อมูลจาก HOSxP แล้วเข้าหน้าคัดกรอง
  void _qSearchPick() {
    FocusManager.instance.primaryFocus?.unfocus();
    _qLookup();
    setState(() => _qHnView = false);
  }

  // ---------------------------------------------------------------- อุบัติเหตุหมู่: ชิ้นส่วน UI

  /// ปุ่ม pill ของการ์ดใหญ่ (หลัก = กรมท่าทึบ · รอง = ขาวขอบเทา) · onTap null = จาง กดไม่ได้
  Widget _mciPill(String label, VoidCallback? onTap, {bool primary = false}) =>
      Opacity(
        opacity: onTap == null ? 0.4 : 1.0,
        child: _Press(
          radius: 100.0,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              height: 46.0,
              // กว้างขั้นต่ำ: ปุ่มใน footer อยู่ตำแหน่งเดิมทุกหน้า แม้ข้อความยาวไม่เท่ากัน
              constraints: BoxConstraints(minWidth: primary ? 200.0 : 120.0),
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              decoration: BoxDecoration(
                color: primary ? _blue : _panel,
                borderRadius: BorderRadius.circular(100.0),
                border: primary ? null : Border.all(color: _line),
              ),
              // กว้างตามข้อความ (ไม่ยืดเต็มแผงเมื่ออยู่ใน Column stretch)
              child: Center(
                widthFactor: 1.0,
                child: Text(label,
                    style: _t(15.0,
                        color: primary ? Colors.white : _inkTitle,
                        weight: FontWeight.w700)),
              ),
            ),
          ),
        ),
      );

  // ชิปเลือกของโหมดอุบัติเหตุหมู่: สูง 44 (เป้าแตะนิ้วพอดีตอนรีบ ผู้ใช้ 2026-12-01 "ปุ่มเล็กไป")
  Widget _mciChip(String label, bool on, VoidCallback onTap) => _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 44.0,
            constraints: const BoxConstraints(minWidth: 72.0),
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            decoration: BoxDecoration(
              color: on ? _blue : _panel,
              borderRadius: BorderRadius.circular(100.0),
              border: Border.all(color: on ? _blue : _line),
            ),
            // กว้างตามข้อความ (ใน Wrap ถ้าใช้ alignment จะยืดเต็มแถว)
            child: Center(
              widthFactor: 1.0,
              child: Text(label,
                  style: _t(14.5,
                      color: on ? Colors.white : _inkTitle,
                      weight: FontWeight.w600)),
            ),
          ),
        ),
      );

  /// ตัวเลือกแบบแบ่งช่อง (เพศ วัย): แตะช่องที่เลือกอยู่ซ้ำ = ล้าง
  Widget _mciSeg(
          List<String> opts, String? value, ValueChanged<String?> pick) =>
      Container(
        height: 30.0,
        // ขอบวาดทับด้านบน (ช่องที่เลือกทาสีไม่ทับเส้นขอบ)
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100.0),
          border: Border.all(color: _line),
        ),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(100.0),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final o in opts)
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                pick(value == o ? null : o);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(horizontal: 10.0),
                alignment: Alignment.center,
                color: value == o ? _blue : _panel,
                child: Text(o,
                    style: _t(12.0,
                        color: value == o ? Colors.white : _ink2,
                        weight: FontWeight.w600)),
              ),
            ),
        ]),
      );

  /// วงแทนรูปหน้าของผู้บาดเจ็บที่ยังไม่ระบุตัวตน: ขอบสีคัดแยก + หมายเลขป้าย
  Widget _mciAvatar(int tag, int no, double size) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _panelSoft,
          border: Border.all(color: _mciTags[tag].color, width: 3.0),
        ),
        child: Text('$no',
            style:
                _num(size * 0.36, color: _inkTitle, weight: FontWeight.w700)),
      );

  /// วงหมายเลขป้าย (ทึบสีคัดแยก) ใช้ในรายการรับ/ป้ายข้อมือ
  Widget _mciToken(int tag, int no, {double size = 40.0}) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration:
            BoxDecoration(shape: BoxShape.circle, color: _mciTags[tag].color),
        child: Text('$no',
            style:
                _num(size * 0.38, color: _mciOn(tag), weight: FontWeight.w700)),
      );

  String _mciTime(DateTime t) => _clock(
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');

  /// ชื่อเหตุที่แสดง (ป้ายแฟ้ม รายการเหตุ สลับเหตุ) · ชื่อซ้ำกับเหตุอื่น = ต่อท้ายเวลาเปิดให้แยกได้
  String _mciName(_MciEvent e) {
    final dup =
        _mci.events.where((x) => x != e && x.label == e.label).isNotEmpty;
    return dup && e.openedAt != null
        ? '${e.label} (${_mciTime(e.openedAt!)})'
        : e.label;
  }

  Widget _mciLabel(String s) =>
      Text(s, style: _t(13.0, color: _ink2, weight: FontWeight.w600));

  // ---------------------------------------------------------------- 1 เริ่มรับเหตุการณ์
  /// ขั้นเปิดเหตุ (หัวข้อตาม METHANE ของ HOSxP ER · กรอกเท่าที่รู้):
  /// ซ้าย = การ์ดข้อมูลเหตุ (ชื่อเหตุการณ์ · สถานที่ · แหล่งแจ้ง · สิทธิ) แถวเดียวกันทั้งการ์ด (ป้าย 150 | ค่า)
  /// ขวา = การ์ดจำนวนผู้บาดเจ็บ (ตัวเลขเด่นสุด ใช้เตรียมคน/เตียง) ปุ่ม − + และปุ่มลัด
  Widget _mciSetupView() {
    final m = _mci;
    Widget round(IconData ic, VoidCallback? onTap, {double d = 48.0}) =>
        Opacity(
          opacity: onTap == null ? 0.35 : 1.0,
          child: _Press(
            radius: 100.0,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                width: d,
                height: d,
                decoration: BoxDecoration(
                  color: _panel,
                  shape: BoxShape.circle,
                  border: Border.all(color: _line),
                ),
                child: Icon(ic, size: 24.0, color: _inkTitle),
              ),
            ),
          ),
        );
    // แถวในการ์ด: ป้าย (+ คำอธิบาย) ซ้าย 150 · ค่าขวา · เส้นคั่นบาง
    // การ์ดสูงเต็มพื้นที่ (ผู้ใช้ 2026-12-01 "height ยาวสุด") = แถวแบ่งความสูงเท่ากัน เนื้อหากลางแถว
    Widget row(String label, String? hint, Widget child, {bool last = false}) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              border: last
                  ? null
                  : const Border(
                      bottom: BorderSide(color: Color(0xFFEEF0F3), width: 1.0)),
            ),
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              SizedBox(
                width: 150.0,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label,
                            style: _t(14.0,
                                color: _inkTitle, weight: FontWeight.w600)),
                        if (hint != null) ...[
                          const SizedBox(height: 2.0),
                          Text(hint,
                              style: _t(12.0,
                                  color: _ink3, weight: FontWeight.w500)),
                        ],
                      ]),
                ),
              ),
              Expanded(child: child),
            ]),
          ),
        );
    Widget field(String key, String hint) => Container(
          height: 44.0,
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: _panelSoft,
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: TextField(
            controller: _regCtl(key),
            style: _t(15.0, color: _inkTitle, weight: FontWeight.w600),
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: hint,
              hintStyle: _t(14.0, color: _ink3, weight: FontWeight.w500),
            ),
          ),
        );
    BoxDecoration card() => BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(18.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        );
    // การ์ดข้อมูลเหตุ
    final info = Container(
      padding: const EdgeInsets.fromLTRB(18.0, 4.0, 18.0, 4.0),
      decoration: card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        row('ชื่อเหตุการณ์', 'ประเภทเหตุ',
            field('mciName', 'เช่น รถบัสพลิกคว่ำ ไฟไหม้โรงงาน')),
        row('สถานที่เกิดเหตุ', 'ที่อยู่ชั่วคราวของทุกราย',
            field('mciPlace', 'เช่น ถนนพหลโยธิน กม. 12')),
        row(
          'แหล่งแจ้ง',
          null,
          Wrap(spacing: 8.0, runSpacing: 8.0, children: [
            for (final r in _mciSources)
              _mciChip(r, m.source == r, () {
                HapticFeedback.selectionClick();
                // แตะซ้ำ = ล้าง (ไม่บังคับ)
                setState(() => m.source = m.source == r ? '' : r);
              }),
          ]),
        ),
        row(
          'สิทธิการรักษาหลัก',
          'แก้รายคนได้ภายหลัง',
          Wrap(spacing: 8.0, runSpacing: 8.0, children: [
            // ชื่อสั้นบนชิป (ชิปใหญ่ 44 วางแถวเดียวได้) · ค่าที่เก็บยังเป็นชื่อเต็ม
            for (final r in _mciRights)
              _mciChip(r.startsWith('พ.ร.บ.') ? 'พ.ร.บ.' : r, m.right == r, () {
                HapticFeedback.selectionClick();
                setState(() => m.right = r);
              }),
          ]),
          last: true,
        ),
      ]),
    );
    // การ์ดจำนวนผู้บาดเจ็บ: ตัวเลขใหญ่กลางการ์ด · − + ข้างตัวเลข · ปุ่มลัดเรียงล่าง
    final count = Container(
      padding: const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 18.0),
      decoration: card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('จำนวนผู้บาดเจ็บ',
            style: _t(14.0, color: _inkTitle, weight: FontWeight.w600)),
        Text('ระบุจำนวนผู้บาดเจ็บ',
            style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
        const Spacer(),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          round(Icons.remove_rounded,
              m.expected > 2 ? () => _mciSetExpected(m.expected - 1) : null),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${m.expected}',
                style: _num(48.0, color: _inkTitle, weight: FontWeight.w700)),
            Text('ราย', style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
          ]),
          round(Icons.add_rounded,
              m.expected < 99 ? () => _mciSetExpected(m.expected + 1) : null),
        ]),
        const Spacer(),
        // ปุ่มลัดจำนวนที่แจ้งบ่อย (ไม่ต้องกด + ทีละครั้ง) · กว้างเท่ากันเต็มแถว
        Row(children: [
          for (final (i, q) in const [5, 10, 20, 30].indexed) ...[
            if (i > 0) const SizedBox(width: 6.0),
            Expanded(
              child: _Press(
                radius: 100.0,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _mciSetExpected(q);
                  },
                  child: Container(
                    height: 44.0,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: m.expected == q
                          ? const Color(0xFFE2EAF8)
                          : _panelSoft,
                      borderRadius: BorderRadius.circular(100.0),
                    ),
                    child: Text('$q',
                        style: _num(15.0,
                            color: m.expected == q ? _blue : _ink2,
                            weight: FontWeight.w700)),
                  ),
                ),
              ),
            ),
          ],
        ]),
      ]),
    );
    return Column(
        key: const ValueKey('mci-setup'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // หัวข้อ + คำแนะนำใต้หัวข้อ (แบบ HOSxP ER: กรอกเท่าที่รู้ อย่ารอครบก่อนเปิดเหตุ)
          Text('เปิดเหตุการณ์',
              style: _t(24.0, color: _inkTitle, weight: FontWeight.w700)),
          const SizedBox(height: 2.0),
          Text('กรอกเท่าที่รู้ ใส่ค่าประมาณได้ แก้ได้ภายหลัง',
              style: _t(13.5, color: _ink2, weight: FontWeight.w500)),
          const SizedBox(height: 16.0),
          // การ์ดสองใบสูงเต็มพื้นที่ถึงเส้น footer
          Expanded(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: info),
              const SizedBox(width: 14.0),
              SizedBox(width: 236.0, child: count),
            ]),
          ),
        ]);
  }

  // ---------------------------------------------------------------- 2 รับผู้บาดเจ็บ
  /// ขั้นรับผู้บาดเจ็บ = carousel ป้ายผู้บาดเจ็บแนวตั้ง (ผู้ใช้ 2026-12-01: การ์ดแนวตั้ง ใหญ่ ปัดทีละใบ หน้าตาแบบป้ายจริง)
  /// ป้ายละ 1 ราย ตามจำนวนที่แจ้งในขั้นเหตุการณ์ (รับเกิน = มีป้ายว่างต่อให้เสมอ) · ใบปัจจุบันใหญ่กลาง ใบข้าง ๆ เล็กจาง
  /// ป้ายว่างถัดไป = เลือกสีตามป้ายคัดแยก → พลิกไปด้านตั้งค่า (เลขป้ายใหญ่ ชื่อชั่วคราว HN บาร์โค้ด เพศ วัย)
  /// แตะแถบสีบนป้าย = พลิกกลับไปเปลี่ยนสี · ปัด / แตะป้ายข้าง ๆ = ไปรายนั้น
  // ---- การ์ดผู้บาดเจ็บ (ใช้ร่วม: กองการ์ดขั้นรับผู้บาดเจ็บ และหน้าตรวจก่อนส่ง)
  /// [c] = รายนั้น (null = ช่องยังไม่คัดแยก) · [waitNo] = ช่องที่ยังไม่ถึง (ภาพจาง + "รายที่ n รอรับ")
  /// [figOn] = ใบหน้ากอง: แสดงตัวคนและข้อความ (ใบหลังซ่อน)
  Widget _mciCard(_MciCase? c, double w, double h,
      {bool figOn = true,
      int? waitNo,
      bool compact = false,
      bool check = false,
      bool flat = false}) {
    // การ์ดผู้บาดเจ็บตาม Figma (HOSXP V6 ER 1387:384): การ์ดขาวมุม 40/501 · ภาพประกอบบนสุด (367/698 ของการ์ด)
    // มุมมนทั้ง 4 มุม พื้น #F5F5F5 · ล่าง = หัวข้อ + ปุ่ม 2×2 · ภาพเปลี่ยนตามเพศ/วัย (Figma 1387:385)
    Widget shell(double w, Widget child) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(w * 40.0 / 501.0),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x1A0B1B3F),
                  blurRadius: 18.0,
                  offset: Offset(0.0, 6.0)),
            ],
          ),
          child: child,
        );
    // ภาพประกอบผู้บาดเจ็บ: ยังไม่ระบุเพศ/วัย = ภาพหลักของการ์ด (ห้อง ER + ชายแขนคล้องผ้า)
    // ระบุแล้ว = ภาพตามเพศ/วัย (เด็ก ผู้ใหญ่ สูงอายุ × ชาย หญิง)
    String? variantOf(_MciCase? c) => _mciVariant(c?.sex, c?.age);

    // ยกภาพ (พื้นห้อง + ตัวคน) ขึ้นจากตำแหน่ง Figma เพื่อให้ส่วนล่างของการ์ดขึ้นไปได้โดยไม่ทับข้อมือ
    const lift = 14.0;
    // หัวยื่นพ้นขอบบนการ์ด (ทุกแบบเท่ากัน)
    double popOf(double w) => w * 0.11;

    // ภาพจางลงด้านล่างกลืนกับตัวการ์ด: (ตำแหน่งในภาพ 0..1, ความทึบของภาพ) · เริ่มจางช้าแล้วเร็วขึ้นช่วงท้าย
    const fade = [
      (0.3, 1.0),
      (0.52, 0.62),
      (0.7, 0.24),
      (0.84, 0.0),
      (1.0, 0.0),
    ];
    // ตัวคนจางตามพื้นห้องแต่ช้ากว่า (ขาโปร่ง) ช่วงยาวให้นุ่ม · จางหมดก่อนขอบส่วนล่างการ์ด (artOv)
    // จางหมดก่อนขอบล่าง ไม่ให้เส้นขอบเฝือก/เตียงที่จางครึ่ง ๆ โผล่เป็นเส้น
    const figFade = [
      (0.5, 1.0),
      (0.64, 0.74),
      (0.76, 0.32),
      (0.84, 0.0),
      (1.0, 0.0),
    ];
    // พื้นห้องตาม Figma (547×547 ที่ -23, -59 ในกรอบ 501×367) · ทุกเพศ/วัยใช้พื้นเดียวกัน · ตัวคนอยู่ชั้นบน (popFig)
    // พื้นห้องจางลงด้านล่างด้วย mask ที่ตัวภาพ (ไม่ใช้สีขาวทับ: ทับแล้วขอบล่างที่ตัดมนมีภาพซึมเป็นเส้น)
    Widget art(double w, double h, _MciCase? c) {
      final r = w * 40.0 / 501.0;
      final s = w / 501.0;
      return ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: SizedBox(
          width: w,
          height: h,
          child: ColoredBox(
            color: _panel,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  for (final f in fade) Colors.black.withValues(alpha: f.$2)
                ],
                stops: [for (final f in fade) f.$1],
              ).createShader(rect),
              // ภาพจบที่ 90% ความสูง (ช่วงที่จางหมดแล้ว) ขอบ mask ด้านล่างจึงไม่มีภาพซึมเป็นเส้น
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: w,
                  height: h * 0.9,
                  child: Stack(clipBehavior: Clip.hardEdge, children: [
                    Positioned(
                      left: -23.0 * s,
                      top: -(59.0 + lift) * s,
                      width: 547.0 * s,
                      height: 547.0 * s,
                      child: Image.asset('assets/images/er_mci_card_bg.png',
                          fit: BoxFit.cover),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // ตัวคนทั้งตัว (ตามเพศ/วัย) ชั้นบนสุด: หัวล้นขอบบนการ์ด ตัดข้างและล่างตามกรอบภาพ (มุมล่างมน)
    Widget popFig(double w, double imgH, double pop, _MciCase? c) {
      final s = w / 501.0;
      final r = w * 40.0 / 501.0;
      final variant = variantOf(c);
      final fig = _mciFig(variant);
      final ext = 80.0 * s, mH = imgH + pop + ext;
      // ตำแหน่งในภาพ (0..1 ของความสูงภาพในการ์ด) → ตำแหน่งใน mask
      double at(double t) => (ext + pop + t * imgH) / mH;
      return IgnorePointer(
        child: ClipPath(
          clipper: _MciTopOpenClip(top: pop, radius: r),
          child: SizedBox(
            width: w,
            height: imgH + pop,
            child: Stack(clipBehavior: Clip.none, children: [
              // ตัวคนจางลงด้านล่าง (figFade)
              // mask สูงเกินขอบบน [ext] เพื่อไม่ตัดผมที่ล้นขึ้นไป
              Positioned(
                left: 0.0,
                top: -ext,
                width: w,
                height: mH,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black,
                      for (final f in figFade)
                        Colors.black.withValues(alpha: f.$2)
                    ],
                    stops: [0.0, for (final f in figFade) at(f.$1)],
                  ).createShader(rect),
                  // ตัดตัวคนที่ 90% ของภาพ (จางหมดแล้ว) ข้างในกรอบ mask: ขอบ mask ล่างไม่มีตัวคนซึมเป็นเส้น
                  child: Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                          width: w,
                          height: ext + pop + imgH * 0.9,
                          child: ClipRect(
                            child: Stack(clipBehavior: Clip.none, children: [
                              Positioned(
                                left: -23.0 * s,
                                top: ext - (59.0 + lift) * s,
                                width: 547.0 * s,
                                height: 547.0 * s,
                                // เพศไม่ทราบ = ตัวคนสีเทา (ค่อย ๆ จางสีออก)
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(
                                      end: c?.sex == 'ไม่ทราบ' ? 0.0 : 1.0),
                                  duration: const Duration(milliseconds: 280),
                                  builder: (context, v, child) => ColorFiltered(
                                    colorFilter: ColorFilter.matrix(_mciSat(v)),
                                    child: child,
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 260),
                                    child: Image.asset(fig,
                                        key: ValueKey(fig),
                                        fit: BoxFit.fill,
                                        gaplessPlayback: true),
                                  ),
                                ),
                              ),
                            ]),
                          ))),
                ),
              ),
            ]),
          ),
        ),
      );
    }

    // ส่วนล่างของการ์ดขึ้นไปซ้อนช่วงที่ภาพจางหมดแล้ว (ภาพยังวาดเต็มสูง ปลายภาพอยู่ใต้ส่วนล่าง)
    const artOv = 0.16;
    Widget artBox(double imgH, Widget child) => SizedBox(
          height: imgH * (1.0 - artOv),
          child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: imgH,
              maxHeight: imgH,
              child: child),
        );

    // มือถือ: ใบกว้างเต็มแถว คนซ้าย ข้อมูลขวา ห้องฉุกเฉินเป็นฉากทั้งใบจางไปทางข้อความ
    // เลขป้ายอยู่บนสายรัดสีระดับ (_esiBand ตัวเดียวกับการ์ดแท็บเล็ต คลี่ตอนเลือกสี)
    // (ผู้ใช้ 2026-12-23 "การ์ดซ้าย ข้อมูลขวา" แล้ว "ด้านบนมันดูโล้น ๆ")
    if (compact) {
      // นั่งบนขอบล่างของการ์ด: มือกับสะโพกอยู่ที่ 0.79 ของภาพตัวคน (ทุกเพศ/วัยวาดกรอบเดียวกัน)
      // (ผู้ใช้ 2026-12-23 "ตัวมันต้องนั่งอยู่ขอบล่าง") ต่ำกว่านั้นถูกขอบการ์ดตัด · หัวยื่นพ้นขอบบน
      final fw = h * 1.46, pop = h * 0.15;
      final fig = _mciFig(variantOf(c));
      Widget mask(Alignment a, Alignment b, List<(double, double)> st,
              Widget child) =>
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => LinearGradient(
              begin: a,
              end: b,
              colors: [
                for (final x in st) Colors.black.withValues(alpha: x.$2)
              ],
              stops: [for (final x in st) x.$1],
            ).createShader(r),
            child: child,
          );
      Widget line(String l) => Padding(
            padding: const EdgeInsets.only(top: 3.0),
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(l, style: _t(13.0, color: _ink2))),
          );
      final tg = c == null ? null : _mciTags[c.tag];
      return Stack(clipBehavior: Clip.none, children: [
        Container(
          width: w,
          height: h,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(24.0),
            boxShadow: flat
                ? null
                : const [
                    BoxShadow(
                        color: Color(0x1A0B1B3F),
                        blurRadius: 18.0,
                        offset: Offset(0.0, 6.0)),
                  ],
          ),
          child: mask(
            Alignment.topCenter,
            Alignment.bottomCenter,
            const [(0.0, 1.0), (0.55, 0.85), (0.92, 0.0), (1.0, 0.0)],
            mask(
              Alignment.centerLeft,
              Alignment.centerRight,
              const [(0.0, 1.0), (0.42, 0.8), (0.62, 0.28), (1.0, 0.16)],
              OverflowBox(
                alignment: const Alignment(0.0, -0.55),
                maxHeight: w,
                child: Image.asset('assets/images/er_mci_card_bg.png',
                    width: w, height: w, fit: BoxFit.cover),
              ),
            ),
          ),
        ),
        ...[
          Positioned(
            left: 0.0,
            top: -pop,
            width: w,
            height: h + pop,
            child: IgnorePointer(
              child: ClipPath(
                clipper: _MciTopOpenClip(top: pop, radius: 24.0),
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned(
                    left: -4.0,
                    top: pop + h - fw * 0.79,
                    width: fw,
                    height: fw,
                    // เพศไม่ทราบ = ตัวคนสีเทา
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: c?.sex == 'ไม่ทราบ' ? 0.0 : 1.0),
                      duration: const Duration(milliseconds: 280),
                      builder: (context, v, child) => ColorFiltered(
                        colorFilter: ColorFilter.matrix(_mciSat(v)),
                        child: child,
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        child: Image.asset(fig,
                            key: ValueKey(fig),
                            fit: BoxFit.fill,
                            gaplessPlayback: true),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          Positioned(
            left: w * 0.605,
            right: 12.0,
            top: 0.0,
            // ขาอยู่ใต้ข้อความ
            bottom: check ? 4.0 : h * 0.16,
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 34.0,
                    child: FittedBox(
                      alignment: Alignment.centerLeft,
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey('mci-wide-band-${c?.hn}-${c?.tag}'),
                        tween: Tween(begin: c == null ? 1.0 : 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 1100),
                        builder: (context, v, _) => _esiBand(
                            null, tg?.color ?? const Color(0xFFB4BCCB),
                            esi: tg?.esi == null
                                ? null
                                : _Esi.values[tg!.esi! - 1],
                            t: v,
                            label: c?.tagNo ?? 'ยังไม่คัดแยก',
                            ink: c == null ? _ink2 : _inkTitle,
                            width: 102.0,
                            strap: true,
                            plateW: 66.0),
                      ),
                    ),
                  ),
                  SizedBox(height: check ? 4.0 : 8.0),
                  if (c == null)
                    line('เลือกระดับด้านล่าง')
                  // ตรวจก่อนส่ง: ระดับ · เพศ วัย (ขาด = บอก) · HN · จุดสังเกต
                  else if (check) ...[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_mciLevel(c.tag),
                          style: _t(16.0,
                              color: Color.lerp(_mciTags[c.tag].color,
                                  Colors.black, c.tag == 1 ? 0.45 : 0.15)!)),
                    ),
                    line(c.sex == null && c.age == null
                        ? 'ยังไม่ระบุเพศและวัย'
                        : [
                            if (c.sex == null)
                              'ยังไม่ระบุเพศ'
                            else if (c.sex == 'ไม่ทราบ')
                              'ไม่ทราบเพศ'
                            else
                              c.sex!,
                            c.age ?? 'ยังไม่ระบุวัย',
                          ].join(' ')),
                    line('HN ${_mciHnNow(c)}'),
                    if (c.desc.trim().isNotEmpty)
                      Padding(
                        // เว้นที่ให้ดินสอมุมขวาล่าง
                        padding: const EdgeInsets.only(top: 3.0, right: 26.0),
                        child: Text(c.desc.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(13.0, color: _ink2)),
                      ),
                  ] else ...[
                    line(
                        '${c.prefix}สี${_mciTags[c.tag].name} กลุ่ม ${c.group}'),
                    line('HN ${c.hn}'),
                    line('รับ ${_mciTime(c.at)}'),
                  ],
                ]),
          ),
        ],
      ]);
    }

    // การ์ดพรีวิว (กองซ้าย): แสดงผลอย่างเดียว ปรับค่าที่แผงขวา
    // บน = ภาพ (หัวยื่นพ้นการ์ด ป้ายข้อมือสีระดับ) · ล่าง = เลขป้าย ชื่อ HN + เพศ วัย ปลายทาง
    // ป้ายที่ยังไม่ถึง (ตามจำนวนที่แจ้ง): ภาพจาง + รอรับ
    if (waitNo != null) {
      return shell(
          w,
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Opacity(opacity: 0.45, child: art(w, w * 367.0 / 501.0, null)),
            Expanded(
              child: Center(
                child: Text('รายที่ $waitNo  รอรับ',
                    style: _t(14.0, color: _ink3, weight: FontWeight.w600)),
              ),
            ),
          ]));
    }
    final s = w / 501.0;
    // ภาพสูงตามความกว้าง (สัดส่วนภาพ Figma 501 × 367) · การ์ดสั้นลงแล้ว ภาพไม่บีบ
    final imgH = w * 367.0 / 501.0;
    final tg = c == null ? null : _mciTags[c.tag];
    // แถวข้อมูล: ชื่อซ้าย ค่าชิดขวา เส้นคั่นระหว่างแถว (แบบเดียวกันทั้งการ์ด)
    // สูง 30 (แสดงผลอย่างเดียว ไม่ใช่ปุ่ม) ให้ 4 แถวพอดีการ์ดในแถวภาพรวมโดยไม่ต้องย่อตัวหนังสือ
    Widget row(String l, String? v) => SizedBox(
          height: 30.0,
          child: Row(children: [
            Text(l, style: _t(13.0, color: _ink3, weight: FontWeight.w600)),
            const SizedBox(width: 12.0),
            // ยาวเกินช่อง (เช่น ลักษณะ / การแต่งกาย) = ตัววิ่ง (_Marquee ชุดเดียวกับหน้าผู้ป่วย) ไม่ตัด …
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: _Marquee(v ?? 'ยังไม่ระบุ',
                    style: _t(14.0,
                        color: v == null ? _ink3 : _inkTitle,
                        weight: v == null ? FontWeight.w500 : FontWeight.w600)),
              ),
            ),
          ]),
        );
    final card = shell(
        w,
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          artBox(
              imgH,
              Stack(children: [
                art(w, imgH, c),
              ])),
          // ใบหลังในกอง: ไม่แสดงข้อความ (ขอบใบที่โผล่ไม่รกด้วยชื่อ/แถวข้อมูล)
          if (!figOn)
            const Spacer()
          else
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20.0, 6.0, 20.0, 14.0),
                // ชื่อ + HN บน · แถวข้อมูลชิดล่าง · พื้นที่ไม่พอ = ย่อทั้งก้อน (ไม่ล้น)
                child: LayoutBuilder(
                  builder: (context, bc) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: bc.maxWidth,
                      // เนื้อหาสูงราว 167 (ชื่อ HN 42 + ระดับ 32 + 3 แถว × 30 + เส้น) · ต่ำกว่านี้ค่อยย่อ
                      height: math.max(bc.maxHeight, 167.0),
                      child: c == null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                  const SizedBox(height: 10.0),
                                  Text('ยังไม่คัดแยก',
                                      style: _t(17.0,
                                          color: _inkTitle,
                                          weight: FontWeight.w700)),
                                  const SizedBox(height: 4.0),
                                  Text('เลือกระดับความเร่งด่วนที่แผงด้านขวา',
                                      style: _t(13.0,
                                          color: _ink3,
                                          weight: FontWeight.w500)),
                                ])
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                  // ชื่อชั่วคราว (สี + หมายเลขป้าย MCI-001) + HN
                                  Text(c.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(16.0,
                                          color: _inkTitle,
                                          weight: FontWeight.w700)),
                                  const SizedBox(height: 2.0),
                                  // รวมเวชระเบียนแล้ว = HN จริง
                                  Text(
                                      'HN ${_mciHnNow(c)}  รับ ${_mciTime(c.at)}',
                                      style: _num(12.5,
                                          color: _ink3,
                                          weight: FontWeight.w500)),
                                  const Spacer(),
                                  // ระดับความเร่งด่วน = สายรัดสีระดับ (_esiBand คลี่ม้วนเมื่อสีเปลี่ยน) ชื่อสีบนแผ่นป้าย (คำเดียวกับแผงขวา)
                                  SizedBox(
                                    height: 32.0,
                                    child: Row(children: [
                                      // การ์ดแคบ (มีแถบใต้การ์ด) = ชื่อแถวย่อ สายรัดเต็มเสมอ
                                      Expanded(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text('ระดับความเร่งด่วน',
                                              style: _t(13.0,
                                                  color: _ink3,
                                                  weight: FontWeight.w600)),
                                        ),
                                      ),
                                      const SizedBox(width: 8.0),
                                      TweenAnimationBuilder<double>(
                                        key: ValueKey(
                                            'mci-card-band-${c.hn}-${c.tag}'),
                                        tween: Tween(begin: 0.0, end: 1.0),
                                        duration:
                                            const Duration(milliseconds: 1100),
                                        builder: (context, v, _) => _esiBand(
                                            null, tg!.color,
                                            esi: tg.esi == null
                                                ? null
                                                : _Esi.values[tg.esi! - 1],
                                            t: v,
                                            label: tg.esi == null
                                                ? 'เสียชีวิต'
                                                : _mciLevel(c.tag),
                                            // เหลืองบนขาวอ่านยาก = เข้มขึ้น (สูตรเดียวกับ ESI 3)
                                            ink: c.tag == 1
                                                ? Color.lerp(tg.color,
                                                    Colors.black, 0.45)
                                                : null,
                                            width: 112.0,
                                            strap: true,
                                            plateW: 78.0),
                                      ),
                                    ]),
                                  ),
                                  Container(height: 1.0, color: _line),
                                  row('เพศ', c.sex),
                                  Container(height: 1.0, color: _line),
                                  row('วัย', c.age),
                                  // ลักษณะ / การแต่งกาย (กรอกตอนรับ) ช่วยญาติและทีมจำตัวผู้บาดเจ็บ
                                  Container(height: 1.0, color: _line),
                                  row(
                                      'ลักษณะ / การแต่งกาย',
                                      c.desc.trim().isEmpty
                                          ? null
                                          : c.desc.trim()),
                                ]),
                    ),
                  ),
                ),
              ),
            ),
        ]));
    if (!figOn && c == null) return card;
    return Stack(clipBehavior: Clip.none, children: [
      card,
      Positioned(
        left: 0.0,
        top: -popOf(w),
        width: w,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 280),
          opacity: figOn ? 1.0 : 0.0,
          child: popFig(w, imgH, popOf(w), c),
        ),
      ),
    ]);
  }

  /// ชิ้นส่วนขั้นรับผู้บาดเจ็บ ใช้ตัวเดียวกันทั้งแท็บเล็ต (_mciReceiveView) และมือถือ (_phMci):
  /// กองการ์ด · จุดบอกราย · ปุ่มสี 4 ปุ่ม · เพศ · วัย (ผู้ใช้ 2026-12-23 "why it looks nothing like tablet")
  /// [compact] = มือถือ: การ์ดเตี้ย (ภาพ + ชื่อ ค่าที่เลือกอยู่ในปุ่มใต้การ์ดแล้ว)
  ({
    Widget deck,
    Widget dots,
    Widget colors,
    Widget sex,
    Widget age,
    _MciCase? curC,
    int cur,
    int n,
    void Function(int) go,
  }) _mciReceiveParts({bool compact = false}) {
    final m = _mci;
    // มือถือจอสูง: ปุ่มสูงขึ้น เอาที่ว่างรอบการ์ดมาใช้ (ผู้ใช้ 2026-12-23 "gap y บนเยอะจัง")
    final roomy = compact && MediaQuery.sizeOf(context).height >= 800.0;
    final order = [...m.cases]..sort((a, b) => a.at.compareTo(b.at));
    // จำนวนการ์ด = จำนวนที่แจ้งในขั้นแรก (ไม่มีช่องเกินให้เพิ่มรายจากหน้านี้)
    // รับครบแล้ว = ไม่มีช่องว่าง · ลบรายออก = ช่องว่างกลับมา
    // มือถือ: หักรายที่ส่งไปแล้ว · กด "รับเพิ่ม" ตอนครบ (_mciSlot = จำนวนที่รับ) = เปิดช่องเกินที่แจ้ง 1 ช่อง
    final due = m.expected - (compact ? m.sent.length : 0);
    final n = math.max(math.max(due, order.length),
        _mciSlot == order.length ? order.length + 1 : 1);
    final last = order.length < n ? order.length : n - 1;
    final cur = math.min(math.max(_mciSlot, 0), math.max(0, last));
    void goSlot(int k) {
      if (k < 0 || k > last || k == cur) return;
      HapticFeedback.selectionClick();
      setState(() {
        _mciSlot = k;
        _mciRetagHn = null;
      });
    }

    // รูปรับหมุด 3 จุดบนสายช่วงหลังป้าย (ซ้อนบน _esiBand ไม่แก้ตัวกลาง) · ขึ้นหลังสายคลี่เสร็จ
    Widget holed(Widget band, double t) => Stack(children: [
          band,
          Positioned(
            right: 10.0,
            top: 0.0,
            bottom: 0.0,
            child: Opacity(
              opacity: ((t - 0.8) / 0.2).clamp(0.0, 1.0),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 5.0),
                  Container(
                    width: 4.0,
                    height: 4.0,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.75),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ]);

    // ปุ่มสีระดับ (แผงขวา): ยังไม่คัดแยก = รับรายใหม่ · คัดแยกแล้ว = เปลี่ยนสี
    // ยังไม่เลือก = การ์ดขาวขอบเทา (แบบปุ่มเพศ/วัย) · เลือกแล้ว = พื้นสีอ่อน ขอบสีระดับ
    // + สายรัดข้อมือ _esiBand (ตัวเดียวกับหน้าภาพรวม/คัดกรอง) แนวตั้งทางขวา คลี่ออกตอนเลือก
    // สายรัดข้อมือ isometric ของระดับ [t] · [v] = คลี่แล้วแค่ไหน (0.3 = ยังม้วน · 1 = คลี่สุด ล็อกแล้ว)
    // ใช้ร่วม: ปุ่มระดับบนแท็บเล็ต และช่องระดับบนมือถือ
    Widget isoStrap(int t, double v) {
      final tg = _mciTags[t];
      // isometric 45°: หมุน 135° แล้วบีบแนวตั้งเหลือ 57.7% (สายวางราบ มองเฉียงจากบน)
      // หมุดอยู่ปลายขวาบน (มุมปุ่ม) ม้วนคลี่เข้ามาทางซ้ายล่าง
      // + ความหนาสาย = เงาสีเข้มเยื้องลงล่าง · สายคือ _esiBand ตัวเดิม (ป้ายว่าง)
      final iso = Matrix4.identity()
        ..scaleByDouble(1.0, 0.577, 1.0, 1.0)
        ..rotateZ(math.pi * 3 / 4);
      final strap = holed(
          _esiBand(null, tg.color,
              esi: tg.esi == null ? null : _Esi.values[tg.esi! - 1],
              t: v,
              label: '',
              width: 80.0,
              strap: true,
              plateW: 32.0),
          v);
      return Stack(alignment: Alignment.center, children: [
        Transform.translate(
          offset: const Offset(0.0, 4.0),
          child: Transform(
            alignment: Alignment.center,
            transform: iso,
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                  Color.lerp(tg.color, Colors.black, 0.4)!, BlendMode.srcIn),
              child: strap,
            ),
          ),
        ),
        Transform(
          alignment: Alignment.center,
          transform: iso,
          child: strap,
        ),
      ]);
    }

    void pick(int t, _MciCase? c) {
      if (c == null) {
        _mciSlot = cur;
        _mciAdd(t);
      } else {
        _mciRetag(c, t);
        setState(() => _mciRetagHn = null);
      }
    }

    Widget colorPick(int t, _MciCase? c) {
      final tg = _mciTags[t];
      final sel = c != null && c.tag == t;
      final deep = Color.lerp(tg.color, Colors.black, t == 1 ? 0.45 : 0.15)!;
      return Expanded(
        child: _Press(
          radius: 12.0,
          scale: 0.97,
          child: GestureDetector(
            onTap: () {
              pick(t, c);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: sel ? tg.color.withValues(alpha: 0.12) : Colors.white,
                borderRadius: BorderRadius.circular(12.0),
              ),
              // ขอบวาดทับบนสุด: สายลอดใต้ขอบ มุมมนยังครบ
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(
                    color: sel ? tg.color : _line, width: sel ? 1.5 : 1.0),
              ),
              child: LayoutBuilder(
                builder: (context, bc) => Stack(children: [
                  Positioned.fill(
                    right: 12.0,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_mciLevel(t),
                                    style: _t(15.0,
                                        color: deep, weight: FontWeight.w700)),
                                Text(_mciLevelSub(t),
                                    style: _t(11.5,
                                        color: sel ? _ink2 : _ink3,
                                        weight: FontWeight.w500)),
                              ]),
                        ),
                      ),
                    ),
                  ),
                  if (sel)
                    // สายโผล่จากมุมขวาบน ล้นขอบปุ่ม (ปุ่มตัดส่วนเกิน) · ปลายหมุด/ป้ายชี้เข้าปุ่ม
                    Positioned(
                      // เยื้องออกมุม: คำยาวสุด "ฉุกเฉินวิกฤต" ต้องอ่านครบ
                      right: -38.0,
                      top: -24.0,
                      width: 96.0,
                      height: 64.0,
                      // เลือกสีนี้ = สายม้วนคลี่ออก + กดหมุด (ท่าปรากฏของ _esiBand)
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey('mci-pick-band-$t-${c.hn}'),
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 1100),
                        builder: (context, v, child) => Center(
                          child: OverflowBox(
                            maxWidth: 200.0,
                            maxHeight: 200.0,
                            child: isoStrap(t, v),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
      );
    }

    // ตัวเลือกเพศ/วัย (แผงขวา): ปุ่มแยก 3 ช่องเต็มกว้าง รูปหน้าคน (ชุดเดียวกับการ์ด) บน ข้อความล่าง (สูง 54 แตะง่าย)
    // เลือกแล้ว = พื้นฟ้าอ่อน ขอบและตัวกรมท่าหนา (Google style) · แตะซ้ำ = ยกเลิก · ยังไม่คัดแยก = จางกดไม่ได้
    Widget opts(List<(String, Widget)> items, String? v,
            ValueChanged<String?>? pick) =>
        IgnorePointer(
          ignoring: pick == null,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: pick == null ? 0.4 : 1.0,
            child: compact
                // มือถือ: แถบเดียวต่อแถว แผ่นขาวเลื่อนไปหาตัวเลือก
                ? _MciSeg(
                    key: ValueKey('mci-seg-${items.first.$1}-$cur'),
                    items: [for (final it in items) it.$1],
                    value: v,
                    height: roomy ? 50.0 : 46.0,
                    onPick: pick)
                : Row(children: [
                    for (final (i, it) in items.indexed) ...[
                      if (i > 0) const SizedBox(width: 8.0),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            pick?.call(v == it.$1 ? null : it.$1);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            height: 52.0,
                            decoration: BoxDecoration(
                              color: v == it.$1
                                  ? _blue.withValues(alpha: 0.08)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12.0),
                              border: Border.all(
                                  color: v == it.$1 ? _blue : _line,
                                  width: v == it.$1 ? 1.5 : 1.0),
                            ),
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  it.$2,
                                  const SizedBox(height: 3.0),
                                  Text(it.$1,
                                      maxLines: 1,
                                      style: _t(13.0,
                                          color: v == it.$1 ? _blue : _ink2,
                                          weight: v == it.$1
                                              ? FontWeight.w700
                                              : FontWeight.w600)),
                                ]),
                          ),
                        ),
                      ),
                    ],
                  ]),
          ),
        );

    // การ์ดในกอง: ใช้การ์ดตัวกลาง (_mciCard) ตัวเดียวกับหน้าตรวจก่อนส่ง
    Widget previewOf(int k, double w, double h, {bool figOn = true}) =>
        _mciCard(k < order.length ? order[k] : null, w, h, figOn: figOn);
    Widget waitOf(int k, double w, double h) =>
        _mciCard(null, w, h, waitNo: k + 1);

    // ตำแหน่งในกอง (d = k - ใบปัจจุบัน): 0 = ใบหน้า · 1, 2 = รายถัดไปเยื้องขวา เล็กลง เอียงเป็นพัด
    // -1 = รายก่อนหน้าเยื้องซ้าย (แตะ = ย้อนกลับ) · ไกลกว่านั้น = ซ่อนหลังกอง
    (double, double, double, double) slotOf(int d, double cw) => switch (d) {
          <= -2 => (-cw * 0.24, 0.86, -0.08, 0.0),
          -1 => (-cw * 0.14, 0.93, -0.04, 1.0),
          0 => (0.0, 1.0, 0.0, 1.0),
          1 => (cw * 0.15, 0.93, 0.04, 1.0),
          2 => (cw * 0.28, 0.86, 0.08, 1.0),
          _ => (cw * 0.36, 0.8, 0.11, 0.0),
        };

    final curC = cur < order.length ? order[cur] : null;

    var dragX = 0.0; // ระยะที่ปัดกองการ์ด
    // มือถือ: carousel ปัดตามนิ้ว เห็นขอบใบก่อน/ถัดไปสองข้าง (ผู้ใช้ 2026-12-23)
    final carousel = LayoutBuilder(builder: (context, box) {
      const frac = 0.88, gap = 10.0, pop = 26.0;
      final cw = box.maxWidth * frac - gap;
      final ch = math.min(box.maxHeight - pop - 8.0, cw * 0.62);
      return _MciCarousel(
        fraction: frac,
        count: last + 1,
        index: cur,
        onIndex: goSlot,
        builder: (k) => Center(
          child: Padding(
            // นับหัวที่ยื่นพ้นการ์ดด้วย กลางจึงอยู่กลางจริง
            padding: const EdgeInsets.only(top: pop / 2.0),
            child: SizedBox(
              width: cw,
              height: ch,
              child: _mciCard(k < order.length ? order[k] : null, cw, ch,
                  compact: true),
            ),
          ),
        ),
      );
    });
    return (
      deck: compact
          ? carousel
          : LayoutBuilder(builder: (context, box) {
              final h = box.maxHeight;
              final w = box.maxWidth;
              // การ์ด 501 × 664 (สั้นกว่า Figma 698: ข้อมูลในการ์ด = ระดับ เพศ วัย) · เว้นด้านบนให้หัวที่ยื่นพ้นการ์ด · กองกว้าง ~1.4 ใบ
              final topRoom = math.min(64.0, h * 0.15);
              final cardH =
                  math.min(h - topRoom - 8.0, w / 1.5 * 664.0 / 501.0);
              final cardW = cardH * 501.0 / 664.0;
              final x0 = (w - cardW * 1.42) / 2 + cardW * 0.14;
              final ks = [
                for (var k = cur - 2; k <= cur + 3; k++)
                  if (k >= 0 && k < n) k
              ]..sort((a, b) {
                  // วาดใบไกลก่อน ใบหน้าสุดท้าย (ขวาอยู่หลังซ้ายในระยะเท่ากัน)
                  int key(int k) =>
                      k == cur ? 0 : -2 * (k - cur).abs() + (k < cur ? 1 : 0);
                  return key(a).compareTo(key(b));
                });
              return GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (_) => dragX = 0.0,
                onHorizontalDragUpdate: (dd) => dragX += dd.delta.dx,
                // ปัดเร็ว หรือปัดช้าแต่ไกลพอ
                onHorizontalDragEnd: (dd) {
                  final v = dd.primaryVelocity ?? 0.0;
                  if (v < -120.0 || (v < 120.0 && dragX < -48.0)) {
                    goSlot(cur + 1);
                  } else if (v > 120.0 || dragX > 48.0) {
                    goSlot(cur - 1);
                  }
                },
                child: Stack(clipBehavior: Clip.none, children: [
                  for (final k in ks)
                    Builder(
                        key: ValueKey('mci-stack-$k'),
                        builder: (context) {
                          final d = k - cur;
                          final (dx, sc, rot, op) = slotOf(d, cardW);
                          const dur = Duration(milliseconds: 380);
                          const cv = Curves.easeOutCubic;
                          // ขนาดการ์ดเปลี่ยน (หมุนจอ) = ย่อขยายทั้งใบ เนื้อหาไม่ล้นระหว่างเคลื่อน
                          final body = FittedBox(
                              child: SizedBox(
                                  width: cardW,
                                  height: cardH,
                                  child: k > order.length
                                      ? waitOf(k, cardW, cardH)
                                      : previewOf(k, cardW, cardH,
                                          figOn: d == 0)));
                          return AnimatedPositioned(
                            duration: dur,
                            curve: cv,
                            left: x0 + dx,
                            top: topRoom,
                            width: cardW,
                            height: cardH,
                            child: AnimatedOpacity(
                              duration: dur,
                              opacity: op,
                              child: AnimatedRotation(
                                duration: dur,
                                curve: cv,
                                alignment: Alignment.bottomLeft,
                                turns: rot / (2 * math.pi),
                                child: AnimatedScale(
                                  duration: dur,
                                  curve: cv,
                                  alignment: Alignment.bottomLeft,
                                  scale: sc,
                                  child: d == 0
                                      ? body
                                      : GestureDetector(
                                          onTap: () => goSlot(k),
                                          child: AbsorbPointer(child: body),
                                        ),
                                ),
                              ),
                            ),
                          );
                        }),
                ]),
              );
            }),
      dots: Wrap(children: [
        for (var k = 0; k < n; k++)
          // พื้นที่แตะกว้างกว่าจุด (แตะง่าย)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => goSlot(k),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 4.0, vertical: 10.0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                width: k == cur ? 22.0 : 8.0,
                height: 8.0,
                decoration: BoxDecoration(
                  color: k < order.length
                      ? _mciTags[order[k].tag].color
                      : (k == cur ? _blue : const Color(0xFFD5D9E0)),
                  borderRadius: BorderRadius.circular(100.0),
                ),
              ),
            ),
          ),
      ]),
      colors: compact
          ? _MciLevelBoxes(
              key: ValueKey('mci-level-$cur'),
              tag: curC?.tag,
              height: roomy ? 116.0 : 100.0,
              onPick: (t) => pick(t, curC))
          : SizedBox(
              height: 132.0,
              child: Column(children: [
                Expanded(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        colorPick(0, curC),
                        const SizedBox(width: 10.0),
                        colorPick(1, curC),
                      ]),
                ),
                const SizedBox(height: 10.0),
                Expanded(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        colorPick(2, curC),
                        const SizedBox(width: 10.0),
                        colorPick(3, curC),
                      ]),
                ),
              ]),
            ),
      sex: opts([
        ('ชาย', _mciHead(_mciVariant('ชาย', curC?.age))),
        ('หญิง', _mciHead(_mciVariant('หญิง', curC?.age))),
        ('ไม่ทราบ', _mciHead(_mciVariant(null, curC?.age), grey: true)),
      ], curC?.sex, curC == null ? null : (v) => setState(() => curC.sex = v)),
      age: opts([
        for (final ag in const ['เด็ก', 'ผู้ใหญ่', 'สูงอายุ'])
          (
            ag,
            _mciHead(_mciVariant(curC?.sex, ag), grey: curC?.sex == 'ไม่ทราบ')
          ),
      ], curC?.age, curC == null ? null : (v) => setState(() => curC.age = v)),
      curC: curC,
      cur: cur,
      n: n,
      go: goSlot,
    );
  }

  Widget _mciReceiveView() {
    final p = _mciReceiveParts();
    final curC = p.curC;
    final cur = p.cur, n = p.n;
    final goSlot = p.go;
    Widget label(String t) => Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child:
              Text(t, style: _t(13.0, color: _ink2, weight: FontWeight.w600)),
        );

    // แผงขวา: ปรับค่าของรายที่อยู่หน้ากอง · ปุ่มหลักของแผง = รายถัดไป
    // แผงขวา: หัว (รายที่ n + ลบ) คงที่ · ยุบตอนเลื่อน (ชื่อเล็กลง บรรทัดรองหาย เส้นใต้หัวขึ้น)
    // ส่วนตั้งค่าเลื่อนได้ (ระยะห่างสบายตา)
    // รายถัดไป = ปุ่มลอยเหนือเนื้อหาที่จางลง (หลัก footer เดียวกับแผง workflow: _wfFadePage ไม่มีแถบขาว ข้อความล้วน)
    final panel =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ValueListenableBuilder<double>(
        valueListenable: _mciPanelOff,
        builder: (context, off, del) {
          // 0 = กางเต็ม · 1 = ยุบ (เลื่อนลงเกิน 48)
          final t = Curves.easeOut.transform((off / 48.0).clamp(0.0, 1.0));
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('รายที่ ${cur + 1}',
                              style: _t(18.0 - 3.0 * t,
                                  color: _inkTitle, weight: FontWeight.w700)),
                          ClipRect(
                            child: Align(
                              alignment: Alignment.topLeft,
                              heightFactor: 1.0 - t,
                              child: Opacity(
                                opacity: 1.0 - t,
                                child: Text(
                                    curC == null ? 'ยังไม่คัดแยก' : curC.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(12.5,
                                        color: _ink3, weight: FontWeight.w500)),
                              ),
                            ),
                          ),
                        ]),
                  ),
                  if (del != null) del,
                ]),
                SizedBox(height: 12.0 - 4.0 * t),
                // เส้นใต้หัวขึ้นตอนเนื้อหาเลื่อนลอดใต้หัว
                Opacity(
                    opacity: t, child: Container(height: 1.0, color: _line)),
              ]);
        },
        child: curC == null
            ? null
            :
// ลบรายนี้: ปุ่มรอง pill ขาวขอบเทา มีคำกำกับ (ยืนยันก่อนลบใน _mciRemove)
            _Press(
                radius: 100.0,
                child: GestureDetector(
                  onTap: () => _mciRemove(curC),
                  child: Container(
                    height: 36.0,
                    padding: const EdgeInsets.fromLTRB(10.0, 0.0, 14.0, 0.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(100.0),
                      border: Border.all(color: _line),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.delete_outline_rounded,
                          size: 18.0, color: _ink2),
                      const SizedBox(width: 4.0),
                      Text('ลบรายนี้',
                          style:
                              _t(13.0, color: _ink2, weight: FontWeight.w600)),
                    ]),
                  ),
                ),
              ),
      ),
      Expanded(
        child: _wfFadePage(
          NotificationListener<ScrollUpdateNotification>(
            onNotification: (n) {
              if (n.depth == 0) _mciPanelOff.value = n.metrics.pixels;
              return false;
            },
            child: SingleChildScrollView(
              // เนื้อหาสุดท้ายเลื่อนพ้นปุ่มลอยได้
              padding: const EdgeInsets.only(bottom: 80.0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    label('ระดับความเร่งด่วน'),
                    p.colors,
                    const SizedBox(height: 20.0),
                    label('เพศ'),
                    p.sex,
                    const SizedBox(height: 20.0),
                    label('วัย'),
                    p.age,
                    const SizedBox(height: 20.0),
                    label('ลักษณะ / การแต่งกาย'),
                    // ใช้ค้นหาให้ญาติ (HOSxP ER: ญาติมักรู้แค่ลักษณะหรือการแต่งกาย)
                    IgnorePointer(
                      ignoring: curC == null,
                      child: Opacity(
                        opacity: curC == null ? 0.4 : 1.0,
                        child: Container(
                          height: 44.0,
                          padding: const EdgeInsets.symmetric(horizontal: 14.0),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: _panelSoft,
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                          child: TextField(
                            key: ValueKey('mci-desc-${curC?.hn}'),
                            // ตัวควบคุมแยกต่อราย (สลับรายแล้วข้อความเป็นของรายนั้น ไม่รีเซ็ตเคอร์เซอร์ตอน rebuild)
                            controller: _regCtl('mciDesc-${curC?.hn ?? ''}'),
                            onChanged: (v) => curC?.desc = v.trim(),
                            style: _t(14.5,
                                color: _inkTitle, weight: FontWeight.w600),
                            decoration: InputDecoration(
                              isCollapsed: true,
                              border: InputBorder.none,
                              hintText: 'เช่น เสื้อแดง กางเกงยีนส์ ผมยาว',
                              hintStyle: _t(13.5,
                                  color: _ink3, weight: FontWeight.w500),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ]),
            ),
          ),
          Builder(builder: (context) {
            final on = curC != null && cur + 1 < n;
            return Opacity(
              opacity: on ? 1.0 : 0.4,
              child: _Press(
                radius: 100.0,
                child: GestureDetector(
                  onTap: on ? () => goSlot(cur + 1) : null,
                  child: Container(
                    height: 48.0,
                    alignment: Alignment.center,
                    // ปุ่มรองแบบ footer workflow: ขาว ขอบเทา C4C7C5 ข้อความล้วน (ปุ่มหลักคือ ถัดไป ที่ footer การ์ด)
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(100.0),
                      border: Border.all(color: const Color(0xFFC4C7C5)),
                    ),
                    child: Text('รายถัดไป',
                        style: _t(15.0, color: _blue, weight: FontWeight.w700)),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    ]);

    // หัวข้ออยู่เฉพาะคอลัมน์ซ้าย · แผงขวาสูงเต็มตั้งแต่บนสุด (เนื้อหาในแผงขึ้นไปได้อีก)
    return Row(
        key: const ValueKey('mci-receive'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ซ้าย: หัวข้อ + กองการ์ดพรีวิว + จุดบอกตำแหน่ง
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // หัวข้อ + คำแนะนำใต้หัวข้อ (แบบเดียวกับขั้นเปิดเหตุการณ์)
                  Text('รับผู้บาดเจ็บ',
                      style:
                          _t(24.0, color: _inkTitle, weight: FontWeight.w700)),
                  const SizedBox(height: 2.0),
                  Text('ปัดกองการ์ดหรือแตะใบด้านหลังเพื่อเปลี่ยนราย',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(13.5, color: _ink2, weight: FontWeight.w500)),
                  const SizedBox(height: 10.0),
                  Expanded(
                    child: p.deck,
                  ),
                  const SizedBox(height: 10.0),
                  // จุดบอกตำแหน่ง: สีตามป้ายที่รับแล้ว · ใบปัจจุบันยาวกว่า
                  p.dots,
                ]),
          ),
          const SizedBox(width: 20.0),
          Container(width: 1.0, color: _line),
          const SizedBox(width: 20.0),
          // ขวา: แผงปรับค่า (สูงเต็ม ตั้งแต่บนสุดของการ์ด)
          SizedBox(width: 300.0, child: panel),
        ]);
  }

  // ---------------------------------------------------------------- 3 ตรวจก่อนส่ง

  // ---- ภาพผู้บาดเจ็บ (ใช้ร่วม: การ์ดรับผู้บาดเจ็บ ปุ่มเพศ/วัย หน้าตรวจก่อนส่ง)
  /// แบบภาพตามเพศ/วัย · null = ชายวัยผู้ใหญ่ / ยังไม่ระบุ (ภาพหลัก Figma 1387:384)
  String? _mciVariant(String? sex, String? age) {
    final f = sex == 'หญิง';
    return switch (age) {
      'เด็ก' => f ? 'girl' : 'boy',
      'สูงอายุ' => f ? 'elder_w' : 'elder_m',
      _ => f ? 'woman' : null,
    };
  }

  /// ภาพตัวคน (โปร่งใส) ทุกแบบวาดในกรอบเดียวกับภาพหลัก (Figma 512 → 547 ที่ -23, -59)
  String _mciFig(String? variant) => variant == null
      ? 'assets/images/er_mci_card_fig.png'
      : 'assets/images/er_mci_fig_$variant.png';

  // ไดคัทแบบสติกเกอร์: หัว + ผมครบ ตัดเฉพาะใต้คอเป็นเส้นโค้ง + ขอบขาวรอบเงา · [grey] = เพศไม่ทราบ
  // [popOut] = กินที่แค่ครึ่งล่าง หัวยื่นพ้นขอบบนของปุ่ม (ปุ่มเพศ/วัย) · false = กินที่เต็มสูง (แถวรายชื่อ)
  Widget _mciHead(String? variant,
      {bool grey = false, bool popOut = true, double scale = 1.0}) {
    final w = 40.0 * scale, h = 38.0 * scale, box = 20.0 * scale;
    final sz = 132.0 * scale;
    final (cx, cy, k) = _mciHeads[variant]!;
    final z = sz * k;
    Widget cut(Widget img) => ClipPath(
          clipper: const _MciBustClip(),
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: w / 2 - cx * z,
              top: h * 0.45 - cy * z,
              width: z,
              height: z,
              child: img,
            ),
          ]),
        );
    final img = Image.asset(_mciFig(variant), fit: BoxFit.fill);
    return SizedBox(
      width: w,
      height: popOut ? box : h,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: 0.0,
          right: 0.0,
          top: popOut ? box - h : 0.0,
          height: h,
          child: Stack(clipBehavior: Clip.none, children: [
            // เงาจาง + ขอบขาว = เงาตัวคนสีเดียวเยื้องรอบทิศ
            Positioned.fill(
              child: Transform.translate(
                offset: const Offset(0.0, 1.5),
                child: cut(ColorFiltered(
                  colorFilter: const ColorFilter.mode(
                      Color(0x260B1B3F), BlendMode.srcIn),
                  child: img,
                )),
              ),
            ),
            for (final o in const [
              Offset(1.6, 0.0),
              Offset(-1.6, 0.0),
              Offset(0.0, 1.6),
              Offset(0.0, -1.6),
              Offset(1.15, 1.15),
              Offset(-1.15, 1.15),
              Offset(1.15, -1.15),
              Offset(-1.15, -1.15),
            ])
              Positioned.fill(
                child: Transform.translate(
                  offset: o,
                  child: cut(ColorFiltered(
                    colorFilter:
                        const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                    child: img,
                  )),
                ),
              ),
            Positioned.fill(
              child: cut(ColorFiltered(
                colorFilter: ColorFilter.matrix(_mciSat(grey ? 0.0 : 1.0)),
                child: img,
              )),
            ),
          ]),
        ),
      ]),
    );
  }

  // ---- banner ป้ายข้อมือ (หน้าตรวจก่อนส่ง และส่งสำเร็จ)
  // banner ป้ายข้อมือแบบ Google: ข้อความซ้าย · รูปประกอบมือใส่สายรัดข้อมือ (er_kpi_wrist.png ภาพเดิมของแอป)
  // วางชิดขวา โคนแขนจางลงที่ขอบล่าง มือยื่นพ้นขอบบนของ banner (แบบรูปประกอบการ์ดอื่น)
  // ที่มา: คู่มือ HOSxP ER เส้นทางอุบัติเหตุหมู่ "ระบบ ER ยังไม่มีใบพิมพ์ป้ายข้อมือของชื่อชั่วคราว"
  Widget _mciWristBanner() => Stack(clipBehavior: Clip.none, children: [
        Container(
          width: double.infinity, // เต็มความกว้างแผง ไม่หดตามข้อความ
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 84.0, 16.0),
          decoration: BoxDecoration(
            color: const Color(0xFFE2EAF8),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ติดป้ายข้อมือให้ทุกราย',
                style: _t(14.0,
                    color: const Color(0xFF202124), weight: FontWeight.w700)),
            const SizedBox(height: 4.0),
            Text(
                'ใช้ชื่อชั่วคราวและ HN ตามรายชื่อนี้\nระบบยังพิมพ์ป้ายให้ไม่ได้',
                style: _t(12.5,
                    color: const Color(0xFF5F6368), weight: FontWeight.w500)),
          ]),
        ),
        Positioned(
          right: -10.0,
          bottom: 0.0,
          width: 124.0,
          height: 124.0,
          child: IgnorePointer(
            child: Image.asset('assets/images/er_kpi_wrist.png',
                fit: BoxFit.contain),
          ),
        ),
      ]);

  /// แถวการ์ดผู้บาดเจ็บเลื่อนแนวนอน (หน้าตรวจก่อนส่ง / ส่งสำเร็จ)
  /// พื้นที่เลื่อนล้นเข้าไปในระยะขอบ [bleedL]/[bleedR] (การ์ดเลื่อนออกที่ขอบเส้นคั่น ไม่ใช่ขอบเนื้อหา)
  /// เว้นบนให้หัวที่ยื่นพ้นการ์ด และเว้นล่างให้เงาการ์ด · พอดีพื้นที่ = จัดกลาง · เกิน = เลื่อน
  Widget _mciCardStrip(List<_MciCase> list,
      {ScrollController? ctl,
      double bleedL = 24.0,
      double bleedR = 20.0,
      double maxCardW = 1e9,
      ValueChanged<double>? onCardW,
      ValueChanged<_MciCase>? onTap,
      // ส่งแล้ว: แถบใต้การ์ด "ระบุตัวตน" หรือชื่อจริง (ชุดเดียวกับมือถือ)
      bool idFoot = false}) {
    const gap = 16.0;
    final foot = idFoot ? 44.0 : 0.0;
    // มีแถบใต้การ์ด = ไม่มีเงา คืนที่ให้การ์ด
    final shadowRoom = idFoot ? 8.0 : 30.0;
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight - foot;
      final topRoom = math.min(64.0, h * 0.15);
      // ทรงสูงกว่า Figma นิด (700/501) การ์ดในแถวสูงจำกัด → แคบลงนิด ภาพเล็กลง เหลือที่ให้ 4 แถวข้อมูล
      final ch = math.min(h - topRoom - shadowRoom,
          math.min(box.maxWidth / 1.5, maxCardW) * 700.0 / 501.0);
      final cw = ch * 501.0 / 700.0;
      onCardW?.call(cw);
      final total = list.length * cw + math.max(0, list.length - 1) * gap;
      final side = math.max(0.0, (box.maxWidth - total) / 2);
      final w = box.maxWidth + bleedL + bleedR;
      return OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: w,
        maxWidth: w,
        child: Transform.translate(
          offset: Offset(-bleedL, 0.0),
          child: ListView.separated(
            controller: ctl,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.only(
                top: topRoom,
                bottom: shadowRoom,
                left: bleedL + side,
                right: bleedR + side),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: gap),
            itemBuilder: (context, i) {
              final face = SizedBox(
                  width: cw,
                  height: ch,
                  child: _mciCard(list[i], cw, ch, flat: idFoot));
              final card = !idFoot
                  ? face
                  : SizedBox(
                      width: cw,
                      height: ch + foot,
                      child: Stack(clipBehavior: Clip.none, children: [
                        Positioned(
                          left: 0.0,
                          right: 0.0,
                          top: ch - 28.0,
                          bottom: 0.0,
                          child: _phMciIdFoot(
                              list[i], 28.0, () => onTap?.call(list[i])),
                        ),
                        face,
                      ]),
                    );
              return Align(
                alignment: Alignment.topCenter,
                child: onTap == null
                    ? card
                    : _Press(
                        radius: 20.0,
                        scale: 0.98,
                        child: GestureDetector(
                            onTap: () => onTap(list[i]), child: card)),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _mciReviewView() {
    final m = _mci;
    // เรียงตามความเร่งด่วน (แดง เหลือง เขียว ดำ) แล้วตามเวลารับ
    final order = [...m.cases]..sort((a, b) =>
        a.tag != b.tag ? a.tag.compareTo(b.tag) : a.at.compareTo(b.at));
    final line = Container(height: 1.0, color: _line);
    // แถวข้อมูล: ชื่อซ้าย ค่าขวา เส้นคั่น (แบบเดียวกันทั้งแผง)
    Widget infoRow(String l, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 72.0,
              child: Text(l,
                  style: _t(13.0, color: _ink3, weight: FontWeight.w600)),
            ),
            Expanded(
              child: Text(v,
                  style: _t(13.5, color: _inkTitle, weight: FontWeight.w600)),
            ),
          ]),
        );

    // แผงขวา: รายชื่อ · ข้อมูลที่ใส่ให้ทุกราย · banner ป้ายข้อมือ
    final panel =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // รายชื่อทุกราย (ลำดับเดียวกับการ์ด) · แตะ = เลื่อนการ์ดไปรายนั้น
      Text('รายชื่อ',
          style: _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
      const SizedBox(height: 4.0),
      for (final (i, c) in order.indexed) ...[
        if (i > 0) line,
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!_mciReviewCtl.hasClients) return;
            HapticFeedback.selectionClick();
            _mciReviewCtl.animateTo(
                (i * (_mciReviewCardW + 16.0))
                    .clamp(0.0, _mciReviewCtl.position.maxScrollExtent),
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Row(children: [
              Container(
                width: 10.0,
                height: 10.0,
                decoration: BoxDecoration(
                    color: _mciTags[c.tag].color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(13.5, color: _inkTitle, weight: FontWeight.w600)),
              ),
              const SizedBox(width: 8.0),
              Text('HN ${c.hn}',
                  style: _num(12.0, color: _ink3, weight: FontWeight.w500)),
            ]),
          ),
        ),
      ],
      const SizedBox(height: 22.0),
      Text('ข้อมูลที่ใส่ให้ทุกราย',
          style: _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
      const SizedBox(height: 4.0),
      infoRow('ที่อยู่', m.place.isEmpty ? 'โรงพยาบาล' : m.place),
      line,
      infoRow('สิทธิ', m.right),
      line,
      infoRow('วันเกิด', '1 ม.ค. ปีตามวัยที่ประเมิน'),
      line,
      infoRow('เลขบัตร', 'ออกให้ชั่วคราว'),
      const SizedBox(height: 36.0),
      _mciWristBanner(),
    ]);

    return Column(
        key: const ValueKey('mci-review'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // หัวข้อ + คำแนะนำใต้หัวข้อ (แบบเดียวกับขั้นอื่น)
          Text('ตรวจก่อนส่ง',
              style: _t(24.0, color: _inkTitle, weight: FontWeight.w700)),
          const SizedBox(height: 2.0),
          Text('ตรวจรายชื่อแยกตามสี แล้วส่งเข้ารายชื่อห้องฉุกเฉินพร้อมกัน',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _t(13.5, color: _ink2, weight: FontWeight.w500)),
          const SizedBox(height: 6.0),

          Expanded(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // ซ้าย: การ์ดทุกราย ขนาดเท่าขั้นรับผู้บาดเจ็บ (_mciCard ตัวเดียวกัน) เลื่อนดูแนวนอน
              // พื้นที่เลื่อนล้นถึงเส้นคั่นทั้งสองข้าง (ซ้าย = ราง ขวา = แผงขวา)
              Expanded(
                child: _mciCardStrip(order,
                    ctl: _mciReviewCtl,
                    bleedL: 24.0,
                    bleedR: 20.0,
                    onCardW: (w) => _mciReviewCardW = w),
              ),
              const SizedBox(width: 20.0),
              Container(width: 1.0, color: _line),
              const SizedBox(width: 20.0),
              SizedBox(
                width: 300.0,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: panel,
                ),
              ),
            ]),
          ),
        ]);
  }

  // ---------------------------------------------------------------- 4 ภาพรวมเหตุการณ์
  // ภาษาเดียวกับแผงหน้าผู้ป่วย: การ์ด _dxCard (ชื่อ + คำอธิบาย + ภาพมุมขวา) · การ์ดซ้อนขาวขอบ 0.5 ระยะใน 8
  // · แถวรายการ _gListRow · การกระทำรอง = แผ่นปุ่ม _dxTiles (ไม่ใช้ลิงก์ข้อความ)
  /// ภาพรวมเหตุการณ์ (หลังส่งเข้า ER): ภาษาเดียวกับขั้นรับ/ตรวจก่อนส่ง
  /// หัว = ชื่อเหตุ + สถานะ · หลายเหตุการณ์ = ชิปสลับเหตุการณ์ใต้หัว (+ เหตุการณ์ใหม่)
  /// ซ้าย = การ์ดผู้บาดเจ็บที่รอระบุตัวตน (การ์ดตัวเดียวกับขั้นรับ) แตะ = ระบุตัวตน
  /// ขวา = สรุปจำนวน · รายชื่อรอระบุตัวตน · การกระทำรอง (ค้นหาให้ญาติ ปิดเหตุ: คำตามคู่มือ HOSxP ER)
  Widget _mciBoardView() {
    final m = _mci;
    final line = Container(height: 1.0, color: _line);
    final total = m.sent.length;
    final waiting = [
      for (final hn in m.waiting)
        if (m.sent[hn] != null) m.sent[hn]!
    ];
    final known = [
      for (final e in m.sent.entries)
        if (m.identified.contains(e.key)) e.value
    ]..sort((a, b) =>
        a.tag != b.tag ? a.tag.compareTo(b.tag) : a.no.compareTo(b.no));
    String realName(_MciCase c) {
      final hn = _mciHnNow(c);
      return _patients.where((p) => p.hn == hn).firstOrNull?.name ?? c.name;
    }

    // แถวรายชื่อในแผงขวา: จุดสีระดับ + ชื่อ
    Widget person(_MciCase c, String name, VoidCallback onTap) =>
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Row(children: [
              Container(
                width: 10.0,
                height: 10.0,
                decoration: BoxDecoration(
                    color: _mciTags[c.tag].color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(13.5, color: _inkTitle, weight: FontWeight.w600)),
              ),
              const Icon(Icons.chevron_right_rounded, size: 20.0, color: _ink3),
            ]),
          ),
        );
    final sub = [
      if (m.title.isNotEmpty && m.place.isNotEmpty) m.place,
      if (m.openedAt != null) 'เริ่มรับ ${_mciTime(m.openedAt!)}',
      m.active ? 'กำลังรับผู้บาดเจ็บ' : 'ปิดเหตุแล้ว',
    ].join(' ');
    // ปุ่มรองแบบแถว (ขาวขอบเทา ไอคอน + ข้อความ) ในแผงขวา
    Widget act(IconData ic, String label, VoidCallback? onTap) => Opacity(
          opacity: onTap == null ? 0.4 : 1.0,
          child: _Press(
            radius: 100.0,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                height: 44.0,
                padding: const EdgeInsets.symmetric(horizontal: 14.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(100.0),
                  border: Border.all(color: _line),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(ic, size: 18.0, color: _blue),
                  const SizedBox(width: 6.0),
                  Text(label,
                      style: _t(13.5, color: _blue, weight: FontWeight.w600)),
                ]),
              ),
            ),
          ),
        );
    // ชิปเหตุการณ์ (เลือกแล้ว = pill ฟ้าอ่อน ตัวกรมท่าหนา)
    Widget evChip(String label, bool on, VoidCallback onTap,
            {IconData? icon}) =>
        _Press(
          radius: 100.0,
          child: GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 34.0,
              padding: const EdgeInsets.symmetric(horizontal: 14.0),
              decoration: BoxDecoration(
                color: on ? _blue.withValues(alpha: 0.08) : Colors.white,
                borderRadius: BorderRadius.circular(100.0),
                border: Border.all(color: on ? _blue : _line),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[
                  Icon(icon, size: 16.0, color: _blue),
                  const SizedBox(width: 4.0),
                ],
                Text(label,
                    style: _t(13.0,
                        color: on ? _blue : _ink2,
                        weight: on ? FontWeight.w700 : FontWeight.w600)),
              ]),
            ),
          ),
        );
    final panel =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('$total',
                style: _num(30.0, color: _inkTitle, weight: FontWeight.w700)),
            Text(' ราย',
                style: _t(13.5, color: _ink3, weight: FontWeight.w500)),
            const Spacer(),
            Text('จากที่แจ้ง ${m.expected} ราย',
                style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
          ]),
      const SizedBox(height: 20.0),
      if (waiting.isNotEmpty) ...[
        Text('รอระบุตัวตน ${waiting.length} ราย',
            style: _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
        const SizedBox(height: 2.0),
        Text('ถามชื่อให้ตรงกับป้ายข้อมือก่อนทุกครั้ง',
            style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
        const SizedBox(height: 4.0),
        for (final (i, c) in waiting.indexed) ...[
          if (i > 0) line,
          person(c, c.name, () => _mciIdentifyOpen(c.hn)),
        ],
        if (known.isNotEmpty) const SizedBox(height: 20.0),
      ],
      // ระบุแล้ว: ชื่อจริง แตะ = หน้าผู้ป่วย (เดิม iPad ไม่มีรายชื่อนี้ มีแต่บนมือถือ)
      if (known.isNotEmpty) ...[
        Text(
            waiting.isEmpty
                ? 'ระบุตัวตนครบทุกรายแล้ว'
                : 'ระบุตัวตนแล้ว ${known.length} ราย',
            style: _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
        const SizedBox(height: 4.0),
        for (final (i, c) in known.indexed) ...[
          if (i > 0) line,
          person(c, realName(c), () => _mciOpenPatient(c)),
        ],
      ],
      const SizedBox(height: 22.0),
      Wrap(spacing: 8.0, runSpacing: 8.0, children: [
        act(Icons.groups_rounded, 'ค้นหาให้ญาติ', _mciRelatives),
        act(Icons.flag_rounded, 'ปิดเหตุ', m.active ? _mciEnd : null),
      ]),
    ]);
    return Column(
        key: const ValueKey('mci-board'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // หัวข้อ + สถานะใต้หัวข้อ (แบบเดียวกับขั้นอื่น)
          Text(_mciName(m.ev),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _t(24.0, color: _inkTitle, weight: FontWeight.w700)),
          const SizedBox(height: 2.0),
          Text(sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _t(13.5, color: _ink2, weight: FontWeight.w500)),
          const SizedBox(height: 12.0),
          // สลับเหตุการณ์ + เปิดเหตุการณ์ใหม่
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              if (m.shown.length > 1)
                for (final e in m.shown) ...[
                  evChip(_mciName(e), e == m.ev, () => _mciPickGroup(e)),
                  const SizedBox(width: 8.0),
                ],
              evChip('เหตุการณ์ใหม่', false, () {
                HapticFeedback.selectionClick();
                setState(_mciNewEvent);
              }, icon: Icons.add_rounded),
            ]),
          ),
          Expanded(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                // คนที่ยังรอขึ้นก่อน แล้วต่อด้วยคนที่ระบุแล้ว
                child: _mciCardStrip([...waiting, ...known],
                    bleedL: 32.0,
                    bleedR: 20.0,
                    idFoot: true,
                    onTap: (c) => known.contains(c)
                        ? _mciOpenPatient(c)
                        : _mciIdentifyOpen(c.hn)),
              ),
              const SizedBox(width: 20.0),
              Container(width: 1.0, color: _line),
              const SizedBox(width: 20.0),
              SizedBox(
                width: 300.0,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: panel,
                ),
              ),
            ]),
          ),
        ]);
  }

  // ---------------------------------------------------------------- 5 ระบุตัวตน
  /// เปิดวิธีระบุตัวตนเป็น modal: การ์ดแฟ้มขยายจากการ์ดที่แตะ (แบบเมนูคัดกรอง) ไปเป็นการ์ดใหญ่กลางจอ
  /// 0 อ่านบัตร = เครื่องอ่าน + ขั้นตอนอ่าน (_qReadRows) แล้วผลอ่าน (_qPersonCard)
  /// 1 ค้นหา = ช่องค้นหา แล้วผล · 2 กรอกชื่อเอง = ช่องชื่อ · ยืนยันแล้วหดกลับ ผลไปอยู่ในหน้าระบุตัวตน
  Future<void> _mciIdOpen(int k) async {
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    final m = _mci;
    final hn = m.identifyHn;
    final rb = _mciIdKeys[k].currentContext?.findRenderObject() as RenderBox?;
    final src = rb != null && rb.hasSize
        ? rb.localToGlobal(Offset.zero) & rb.size
        : null;
    final tag = const ['เครื่องอ่านพร้อม', 'พิมพ์ค้นหา', 'ผู้ป่วยใหม่'][k];
    final title =
        const ['อ่านบัตรประชาชน', 'ค้นหาผู้ป่วยในระบบ', 'กรอกชื่อเอง'][k];
    // สถานะภายใน modal
    var step = k == 0 ? 0 : -1;
    var pct = 0.0, item = '';
    var found = false;
    var started = false;
    StateSetter? setLocal;
    var open = true;
    final cid = _mciRec.cid;
    final cidText = _qMaskCid(
        '${cid[0]}-${cid.substring(1, 5)}-${cid.substring(5, 10)}-${cid.substring(10, 12)}-${cid[12]}');
    final searchCtl = TextEditingController();
    final nameCtl = TextEditingController(text: _regCtl('mciPtName').text);

    Future<void> read() async {
      Future<bool> wait(int ms) async {
        await Future.delayed(Duration(milliseconds: ms));
        return open && mounted;
      }

      void up(VoidCallback f) => setLocal?.call(f);
      if (!await wait(700)) return;
      up(() => step = 1);
      if (!await wait(600)) return;
      up(() => step = 2);
      for (final (it, to) in const [
        ('ข้อมูลส่วนตัว', 0.4),
        ('ที่อยู่', 0.65),
        ('รูปถ่าย', 1.0)
      ]) {
        up(() => item = it);
        while (pct < to - 1e-6) {
          if (!await wait(30)) return;
          up(() => pct = math.min(to, pct + 0.03));
        }
      }
      up(() => step = 3);
      if (!await wait(700)) return;
      HapticFeedback.mediumImpact();
      up(() {
        step = 4;
        found = true;
      });
    }

    Widget person() => _qPersonCard(
        // รูปเดียวกับผู้ป่วยจำลองของหน้าอ่านบัตร (สมชาย ใจดี)
        photo: _mciRec.photo,
        name: _mciRec.name,
        hn: _mciRec.hn,
        age: _mciRec.age,
        cid: cidText,
        allergy: _mciRec.allergy);

    Widget field(TextEditingController ctl, String hint,
            ValueChanged<String> onChanged) =>
        Container(
          height: 48.0,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: _panelSoft,
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: TextField(
            controller: ctl,
            autofocus: true,
            onChanged: onChanged,
            style: _t(16.0, color: _inkTitle, weight: FontWeight.w600),
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: hint,
              hintStyle: _t(14.5, color: _ink3, weight: FontWeight.w500),
            ),
          ),
        );

    // ซ่อนการ์ดต้นทางระหว่างเปิด (การ์ดที่ขยายคือการ์ดใบเดียวกัน)
    setState(() => _mciIdMorph = k);
    final ok = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: const Color(0x660B1B3F),
      transitionDuration: const Duration(milliseconds: 420),
      // ไม่จางทั้งการ์ด (ค่าเริ่มต้นของ dialog) การ์ดทึบตลอด ขยาย/หดอย่างเดียว
      transitionBuilder: (ctx, a, b, child) => child,
      pageBuilder: (ctx, anim, _) {
        final size = MediaQuery.sizeOf(ctx);
        final w = math.min(820.0, size.width - 96.0);
        // แป้นพิมพ์ขึ้น = การ์ดเตี้ยลงและอยู่เหนือแป้น ช่องกรอกกับปุ่มต้องเห็นเสมอ
        final kb = MediaQuery.viewInsetsOf(ctx).bottom;
        final top = kb > 0.0 ? MediaQuery.paddingOf(ctx).top + 8.0 : 0.0;
        final room = size.height - top - (kb > 0.0 ? kb + 16.0 : 0.0);
        final h = math.min(480.0, kb > 0.0 ? room : room - 140.0);
        final dst =
            Rect.fromLTWH((size.width - w) / 2, top + (room - h) / 2, w, h);
        final from = src ?? dst.deflate(40.0);
        final tab = 14.0 + _qTagW(tag) + 12.0 + 6.0;
        return StatefulBuilder(builder: (ctx, set) {
          setLocal = set;
          if (k == 0 && !started) {
            started = true;
            read();
          }
          final ready = switch (k) {
            0 => step >= 4,
            1 => found,
            _ => nameCtl.text.trim().isNotEmpty,
          };
          // ขวา: หัวข้อ สถานะ เนื้อหา ปุ่ม
          final right = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                    k == 0
                        ? (ready ? 'อ่านบัตรเรียบร้อย' : 'กำลังอ่านบัตรประชาชน')
                        : title,
                    style: _t(24.0, color: _inkTitle, weight: FontWeight.w700)),
                const SizedBox(height: 4.0),
                Text(
                    switch (k) {
                      0 => ready
                          ? 'ตรวจชื่อกับผู้บาดเจ็บก่อนใช้'
                          : 'อย่าดึงบัตรออกระหว่างอ่านข้อมูล',
                      1 => 'HN เลขบัตร หรือเบอร์โทร ให้ตรงทั้งหมด',
                      _ => 'ชื่อ นามสกุล ตามที่ผู้ป่วยหรือญาติบอก',
                    },
                    style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
                const SizedBox(height: 20.0),
                if (k == 0 && !ready)
                  ..._qReadRows(step: step, pct: pct, item: item),
                if (k == 1)
                  field(searchCtl, 'เช่น 000012345', (v) {
                    final d = v.replaceAll(RegExp(r'[\s-]'), '');
                    set(() => found = d == _mciRec.hn ||
                        d == _mciRec.cid ||
                        d == _mciRec.phone);
                  }),
                if (k == 2)
                  field(nameCtl, 'เช่น สมหญิง ใจงาม', (_) => set(() {})),
                if (k == 1 && !found && searchCtl.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 10.0),
                  Text('ยังไม่พบ พิมพ์ให้ตรงทั้งหมด',
                      style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
                ],
                if (ready && k != 2) ...[
                  if (k == 1) const SizedBox(height: 14.0),
                  person(),
                ],
                const SizedBox(height: 22.0),
                Wrap(spacing: 10.0, runSpacing: 10.0, children: [
                  if (ready)
                    _qPill(k == 2 ? 'ใช้ชื่อนี้' : 'ใช้ผู้ป่วยรายนี้',
                        () => Navigator.of(ctx).pop(true),
                        primary: true),
                  _qPill('ยกเลิก', () => Navigator.of(ctx).pop(false)),
                ]),
              ]);
          final left = switch (k) {
            0 => Center(
                child: _QReaderArt(
                    view: _qIsoView,
                    intro: false,
                    stage: step,
                    reading: step == 2)),
            1 => _qImgHn(_mciRec.photo),
            _ => Image.asset('assets/images/er_hero_personal.png',
                fit: BoxFit.contain),
          };
          // ภาพเดียวกันตลอดทาง: จากมุมขวาของการ์ดเล็ก → คอลัมน์ซ้ายของการ์ดใหญ่ (แบบเมนูคัดกรอง)
          final leftW = (dst.width - 28.0 - 36.0 - 32.0) * 10.0 / 21.0;
          final dImg =
              Rect.fromLTWH(28.0, 56.0, leftW, dst.height - 56.0 - 28.0);
          final sImg = Rect.fromLTRB(
              from.width - 96.0 + 6.0,
              _QFolderTabClip.notch + 10.0,
              from.width + 6.0,
              from.height + 10.0);
          return AnimatedBuilder(
            animation: anim,
            builder: (context, _) {
              final e = (anim.status == AnimationStatus.reverse
                      ? Curves.easeInCubic
                      : Curves.easeOutCubic)
                  .transform(anim.value);
              final r = Rect.lerp(from, dst, e)!;
              final img = Rect.lerp(sImg, dImg, e)!;
              // เนื้อหาขวาขึ้นช่วงท้าย · ชื่อในการ์ดเล็กจางออกช่วงต้น
              final fade = ((e - 0.6) / 0.4).clamp(0.0, 1.0);
              final small = (1.0 - e * 2.5).clamp(0.0, 1.0);
              return Stack(children: [
                Positioned.fromRect(
                  rect: r,
                  child: Material(
                    type: MaterialType.transparency,
                    child: CustomPaint(
                      foregroundPainter: _QFolderTabEdge(tab),
                      child: ClipPath(
                        clipper: _QFolderTabClip(tab),
                        child: ColoredBox(
                          color: _panel,
                          child: Stack(children: [
                            Positioned.fromRect(rect: img, child: left),
                            Positioned(
                                left: 14.0 + 4.0 * e,
                                top: 10.0 + 2.0 * e,
                                child: ready && k != 2
                                    ? _qTag('พบในระบบ',
                                        color: Colors.white,
                                        fill: _green,
                                        border: _green,
                                        lead: const Icon(
                                            Icons.check_circle_rounded,
                                            size: 18.0,
                                            color: Colors.white))
                                    : _qTag(tag)),
                            // ชื่อเดิมของการ์ดเล็ก (ตำแหน่งเดียวกับ _qMethodCard compact)
                            if (small > 0.0)
                              Positioned(
                                left: 16.0,
                                top: 46.0,
                                child: Opacity(
                                  opacity: small,
                                  child: Text(title,
                                      style: _t(17.0,
                                          color: _inkTitle,
                                          weight: FontWeight.w500,
                                          height: 1.25)),
                                ),
                              ),
                            // เนื้อหาขวา วางในขนาดปลายทาง (ไม่บีบระหว่างขยาย)
                            Positioned(
                              left: 28.0 + leftW + 32.0,
                              top: 56.0,
                              width: dst.width - (28.0 + leftW + 32.0) - 36.0,
                              height: dst.height - 56.0 - 28.0,
                              child: Opacity(
                                opacity: fade,
                                child: IgnorePointer(
                                  ignoring: fade < 1.0,
                                  child: Center(
                                      child:
                                          SingleChildScrollView(child: right)),
                                ),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ]);
            },
          );
        });
      },
    );
    open = false;
    final name = nameCtl.text.trim();
    // การ์ดหดกลับถึงที่แล้ว = แสดงการ์ดต้นทางคืน
    Future.delayed(const Duration(milliseconds: 430), () {
      if (mounted) setState(() => _mciIdMorph = null);
    });
    // ทิ้งตัวควบคุมหลังการ์ดหดกลับเสร็จ (ระหว่างหดยังวาดช่องกรอกอยู่ ทิ้งก่อน = จอแดง)
    Future.delayed(const Duration(milliseconds: 700), () {
      searchCtl.dispose();
      nameCtl.dispose();
    });
    if (ok != true || !mounted || hn == null) return;
    setState(() {
      m
        ..idMethod = k
        ..idReading = false
        ..idFound = k != 2;
      if (k == 2) _regCtl('mciPtName').text = name;
      _mciIdStep = -1;
      _mciIdSeq++;
    });
  }

  /// การ์ดเล็กข้อมูลสำคัญในการ์ดผู้ป่วยจริง (แพ้ยา / โรคประจำตัว) ไม่มีภาพประกอบ (ผู้ใช้ 2026-12-02)
  /// ชื่อหัวข้อชิดบน · ชิปค่าชิดล่าง
  Widget _mciFactTile(String label, Color bg, Color ink, List<String> values) =>
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14.0),
        ),
        child: LayoutBuilder(builder: (context, c) {
          return Stack(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10.0, 10.0, 10.0, 10.0),
              // ชื่อหัวข้อชิดบน · ชิปค่าชิดล่าง (ข้อความเต็มความสูงการ์ด)
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        maxLines: 1,
                        style: _t(13.5, color: ink, weight: FontWeight.w700)),
                    if (values.isEmpty)
                      Text('ไม่มีข้อมูล',
                          style:
                              _t(13.0, color: _ink3, weight: FontWeight.w600))
                    else
                      Wrap(spacing: 4.0, runSpacing: 4.0, children: [
                        for (final v in values)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10.0, vertical: 3.0),
                            decoration: BoxDecoration(
                              color: ink,
                              borderRadius: BorderRadius.circular(100.0),
                            ),
                            child: Text(v,
                                style: _t(13.0,
                                    color: Colors.white,
                                    weight: FontWeight.w700)),
                          ),
                      ]),
                  ]),
            ),
          ]);
        }),
      );

  /// HN ปัจจุบันของผู้บาดเจ็บที่ส่งแล้ว (รวมเวชระเบียนแล้ว = HN จริง · ตัวเคสยังจำ HN ชั่วคราว)
  String _mciHnNow(_MciCase c) {
    for (final e in _mci.events) {
      for (final x in e.sent.entries) {
        if (identical(x.value, c)) return x.key;
      }
    }
    return c.hn;
  }

  /// คนในระบบที่ "พบ" สำหรับผู้บาดเจ็บที่กำลังระบุ (จำลอง จาก [_mciPeople]):
  /// รายนี้รวมแล้ว = คนเดิมของรายนี้ · ยังไม่รวม = คนที่ยังไม่ถูกรวมกับรายอื่น เพศ/วัยตรงกับผู้บาดเจ็บก่อน
  /// ทุกคนถูกรวมหมดแล้ว = คนแรก (หน้าจะบอกว่ารวมไปแล้ว ให้ใช้วิธีอื่น)
  _MciPerson get _mciRec {
    final m = _mci;
    final cur = m.identifyHn;
    for (final p in _mciPeople) {
      if (p.hn == cur) return p;
    }
    if (_mciIdHit case final p?) return p;
    final c = cur == null ? null : m.sent[cur];
    final free = [
      for (final p in _mciPeople)
        if (!m.isMci(p.hn)) p
    ];
    if (free.isEmpty) return _mciPeople.first;
    bool sexOk(_MciPerson p) =>
        c?.sex == null || c!.sex == 'ไม่ทราบ' || p.sex == c.sex;
    bool ageOk(_MciPerson p) => switch (c?.age) {
          null => true,
          'เด็ก' => p.age < 15,
          'สูงอายุ' => p.age >= 60,
          _ => p.age >= 15 && p.age < 60,
        };
    return free.where((p) => sexOk(p) && ageOk(p)).firstOrNull ??
        free.where(sexOk).firstOrNull ??
        free.first;
  }

  /// ระบุตัวตน: ภาษาเดียวกับขั้นรับผู้บาดเจ็บ
  /// ซ้าย = หัวข้อ + การ์ดผู้บาดเจ็บ (การ์ดตัวเดียวกับขั้นรับ) → การ์ดผู้ป่วยจริง (หลังพบ/กรอกชื่อ)
  /// ขวา = วิธีระบุ 3 แบบ (ช่องกรอกอยู่ใต้วิธีที่เลือก) · เตือนแพ้ยา · ถามชื่อให้ตรงกับป้ายข้อมือ
  /// รวมเวชระเบียน = เมนูรวมข้อมูลเวชระเบียน (X) ของ HOSxP: ประวัติ HN ชั่วคราวย้ายไป HN จริง
  Widget _mciIdentifyView() {
    final m = _mci;
    final hn = m.identifyHn;
    final c = hn == null ? null : m.sent[hn];
    if (hn == null || c == null) return const SizedBox(key: ValueKey('mci-id'));
    final manual = m.idMethod == 2;
    final name = _regCtl('mciPtName').text.trim();
    final ready = manual ? name.isNotEmpty : m.idFound;
    final cid = _mciRec.cid;
    final cidText =
        '${cid[0]}-${cid.substring(1, 5)}-${cid.substring(5, 10)}-${cid.substring(10, 12)}-${cid[12]}';

    // วิธีระบุ: การ์ดแฟ้ม (folder) ชุดเดียวกับเมนูคัดกรอง (_qMethodCard) · ป้ายในแถบแฟ้มบอกสถานะ
    // เลือกแล้ว = ป้ายพื้นกรมท่า · พบแล้ว = ป้ายพื้นเขียว ✓ · ช่องกรอกอยู่ใต้การ์ดที่เลือก
    // คนที่พบรวมกับผู้บาดเจ็บรายอื่นไปแล้ว (คนจริงคนเดียวเป็น 2 รายไม่ได้) = รวมไม่ได้ บอกบนการ์ดเลย
    final used =
        !manual && m.idFound && hn != _mciRec.hn && m.isMci(_mciRec.hn);
    final usedBy = used
        ? m.events
            .map((e) => e.sent[_mciRec.hn])
            .whereType<_MciCase>()
            .firstOrNull
        : null;
    Widget method(int k, String tag, String title, Widget image) {
      final on = m.idMethod == k;
      final found = on && k != 2 && m.idFound;
      final label = found
          ? 'พบในระบบ'
          : on && k == 0 && m.idReading
              ? 'กำลังอ่านบัตร'
              : tag;
      final t = found
          ? _qTag(label,
              color: Colors.white,
              fill: _green,
              border: _green,
              lead: const Icon(Icons.check_circle_rounded,
                  size: 18.0, color: Colors.white))
          : on
              ? _qTag(label, color: Colors.white, fill: _blue, border: _blue)
              : _qTag(label);
      return Padding(
        padding: const EdgeInsets.only(bottom: 10.0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            key: _mciIdKeys[k],
            height: 100.0,
            child: Opacity(
              opacity: _mciIdMorph == k ? 0.0 : 1.0,
              child: _qMethodCard(
                  compact: true,
                  tag: t,
                  tagW: _qTagW(label, lead: found),
                  title: title,
                  imageW: 96.0,
                  image: image,
                  // ได้ผลแล้ว = เหลือแตะได้เฉพาะวิธีที่ใช้ (ทำซ้ำได้) วิธีอื่นจางและแตะไม่ได้
                  // ยกเว้น HN ที่พบรวมกับผู้บาดเจ็บรายอื่นไปแล้ว (รวมไม่ได้) = เปิดวิธีอื่นให้ลองต่อ
                  enabled: !ready || on || used,
                  // แตะ = การ์ดขยายเป็น modal (แบบเมนูคัดกรอง)
                  onTap: () => _mciIdOpen(k)),
            ),
          ),
        ]),
      );
    }

    // การ์ดปลายทาง (ขนาดเท่าการ์ดผู้บาดเจ็บ): ยังไม่ระบุ = พื้นเทาอ่อน + คำแนะนำ · พบแล้ว = ผู้ป่วยจริง
    // การ์ดปลายทาง (กว้างเท่าการ์ดผู้บาดเจ็บ) ใช้ UI หน้าอ่านบัตร:
    // กำลังอ่าน = ขั้นตอนอ่านบัตร (_qReadRows) · พบแล้ว / กรอกชื่อ = การ์ดผู้ป่วยจริงแนวตั้ง · ยังไม่เลือก = กรอบเทาอ่อน
    Widget target(double w, double h) {
      final r = w * 40.0 / 501.0;
      if (m.idMethod == 0 && m.idReading) {
        return SizedBox(
          width: w,
          height: h,
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('กำลังอ่านบัตรประชาชน',
                    style: _t(18.0, color: _inkTitle, weight: FontWeight.w700)),
                const SizedBox(height: 2.0),
                Text('อย่าดึงบัตรออกระหว่างอ่านข้อมูล',
                    style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
                const SizedBox(height: 10.0),
                ..._qReadRows(
                    step: _mciIdStep, pct: _mciIdPct, item: _mciIdItem),
              ]),
        );
      }
      if (ready) {
        // การ์ดผู้ป่วยจริง รูปทรงเดียวกับการ์ดผู้บาดเจ็บ (แนวตั้ง ขนาดเท่ากัน) วางคู่กันอ่านง่าย
        // บน = รูป (จางลงล่าง) + ป้ายสถานะ · ล่าง = ชื่อ HN + แถวข้อมูล ชื่อซ้าย ค่าขวา เส้นคั่น
        final imgH = 64.0;
        Widget row(String l, Widget v) => SizedBox(
              height: 36.0,
              child: Row(children: [
                Text(l, style: _t(13.0, color: _ink3, weight: FontWeight.w600)),
                const Spacer(),
                v,
              ]),
            );
        Widget val(String t) =>
            Text(t, style: _t(14.0, color: _inkTitle, weight: FontWeight.w600));
        // แบบแผ่นข้อมูลผู้ป่วย (bottom sheet หน้าภาพรวม): รูปวงกลมขอบขาวลอยล้นขอบบนการ์ด มุมซ้าย
        // พื้นบนไล่สีเขียวอ่อน (พบในระบบ) จางเป็นขาว · ชื่อ HN ตำแหน่งเดียวกับการ์ดผู้บาดเจ็บ
        const av = 84.0;
        return SizedBox(
          width: w,
          height: h,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(r),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x1A0B1B3F),
                        blurRadius: 18.0,
                        offset: Offset(0.0, 6.0)),
                  ],
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: imgH,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              used
                                  ? const Color(0xFFFCE8E6)
                                  : const Color(0xFFE3F3E8),
                              const Color(0x00FFFFFF)
                            ],
                          ),
                        ),
                        alignment: Alignment.topRight,
                        padding:
                            const EdgeInsets.fromLTRB(0.0, 14.0, 14.0, 0.0),
                        // รวมกับรายอื่นแล้ว = ป้ายแดง (ผิดปกติ ต้องแก้) แทนป้ายเขียว
                        child: used
                            ? _qTag('รวมไปแล้ว',
                                color: Colors.white,
                                fill: _red,
                                border: _red,
                                lead: const Icon(Icons.error_rounded,
                                    size: 18.0, color: Colors.white))
                            : _qTag(manual ? 'ชื่อจริง' : 'พบในระบบ',
                                color: Colors.white,
                                fill: _green,
                                border: _green,
                                lead: const Icon(Icons.check_circle_rounded,
                                    size: 18.0, color: Colors.white)),
                      ),
                      Expanded(
                        child: Padding(
                          padding:
                              const EdgeInsets.fromLTRB(20.0, 4.0, 20.0, 14.0),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(manual ? name : _mciRec.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(16.0,
                                        color: _inkTitle,
                                        weight: FontWeight.w700)),
                                const SizedBox(height: 2.0),
                                Text(
                                    manual
                                        ? 'HN $hn (เดิม)'
                                        : 'HN ${_mciRec.hn}  อายุ ${_mciRec.age} ปี',
                                    style: _num(12.5,
                                        color: _ink3, weight: FontWeight.w500)),
                                // รวมกับรายอื่นแล้ว: บอกว่ารายไหน และให้ใช้วิธีอื่น (ปุ่มรวมปิดไว้)
                                if (usedBy != null) ...[
                                  const SizedBox(height: 6.0),
                                  Text('รวมกับ ${usedBy.name} แล้ว',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(13.0,
                                          color: _red,
                                          weight: FontWeight.w600)),
                                ],
                                // ค่า = ผู้ป่วยจำลองเดียวกับหน้าอ่านบัตร (แพ้ Penicillin · DM, HT · ชาย · 68 กก. 170 ซม.)
                                if (manual) ...[
                                  const Spacer(),
                                  row('เวชระเบียน', val('ใช้ HN เดิม')),
                                ] else ...[
                                  const SizedBox(height: 10.0),
                                  // แพ้ยา / โรคประจำตัว = การ์ดเล็ก 2 ใบเรียงกัน (ภาพประกอบชุดหน้าผู้ป่วย)
                                  // แพ้ยา: พื้นแดงอ่อน ชิปแดงทึบ · โรคประจำตัว: พื้นฟ้าอ่อน ชิปกรมท่าต่อโรค
                                  // 2 การ์ดขยายเต็มพื้นที่ว่างระหว่างชื่อกับแถวข้อมูล
                                  Expanded(
                                    child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          for (final (i, f) in [
                                            // ไม่มีข้อมูล = พื้นเทา ไม่ใช้สีแดง/กรมท่า (ไม่ใช่ค่าผิดปกติ)
                                            (
                                              'แพ้ยา',
                                              _mciRec.allergy.isEmpty
                                                  ? _panelSoft
                                                  : const Color(0xFFFCE8E6),
                                              _mciRec.allergy.isEmpty
                                                  ? _ink2
                                                  : _red,
                                              [
                                                if (_mciRec.allergy.isNotEmpty)
                                                  _mciRec.allergy
                                              ]
                                            ),
                                            (
                                              'โรคประจำตัว',
                                              _mciRec.under.isEmpty
                                                  ? _panelSoft
                                                  : const Color(0xFFE2EAF8),
                                              _mciRec.under.isEmpty
                                                  ? _ink2
                                                  : _blue,
                                              _mciRec.under
                                            ),
                                          ].indexed) ...[
                                            if (i > 0)
                                              const SizedBox(width: 8.0),
                                            Expanded(
                                                child: _mciFactTile(
                                                    f.$1, f.$2, f.$3, f.$4)),
                                          ],
                                        ]),
                                  ),
                                  const SizedBox(height: 4.0),
                                  // รายละเอียดย่อยครบชุด (ค่าเดียวกับผู้ป่วยจำลองของหน้าอ่านบัตร)
                                  row('เพศ', val(_mciRec.sex)),
                                  Container(height: 1.0, color: _line),
                                  row(
                                      'น้ำหนัก ส่วนสูง',
                                      _mciRec.wtHt == null
                                          ? Text('ไม่มีข้อมูล',
                                              style: _t(14.0,
                                                  color: _ink3,
                                                  weight: FontWeight.w500))
                                          : val(_mciRec.wtHt!)),
                                  Container(height: 1.0, color: _line),
                                  row('เลขบัตร', val(_qMaskCid(cidText))),
                                  Container(height: 1.0, color: _line),
                                  row('โทร',
                                      val('${_mciRec.phone.substring(0, 3)}-${_mciRec.phone.substring(3, 6)}-${_mciRec.phone.substring(6)}')),
                                ],
                              ]),
                        ),
                      ),
                    ]),
              ),
            ),
            // รูปผู้ป่วยวงกลม ขอบขาว ลอยล้นขอบบน (top offset) แบบแผ่นข้อมูลผู้ป่วย
            Positioned(
              left: 18.0,
              top: -av * 0.4,
              child: Container(
                width: av,
                height: av,
                decoration: const BoxDecoration(
                  color: _panelSoft,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: Color(0x290B1B3F),
                        blurRadius: 12.0,
                        offset: Offset(0.0, 4.0)),
                  ],
                ),
                foregroundDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3.0),
                ),
                clipBehavior: Clip.antiAlias,
                child: manual
                    ? const Icon(Icons.person_rounded,
                        size: 44.0, color: Color(0xFFC9D2E0))
                    : Image.asset(_mciRec.photo, fit: BoxFit.cover),
              ),
            ),
          ]),
        );
      }
      final notFound = m.idMethod == 1 &&
          !m.idFound &&
          _regCtl('mciId').text.trim().isNotEmpty;
      return Container(
        width: w,
        height: h,
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: _panelSoft,
          borderRadius: BorderRadius.circular(r),
        ),
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.person_search_rounded, size: 36.0, color: _ink3),
          const SizedBox(height: 12.0),
          Text(
              notFound
                  ? 'ยังไม่พบ พิมพ์ให้ตรงทั้งหมด'
                  : 'เลือกวิธีระบุตัวตน\nที่แผงด้านขวา',
              textAlign: TextAlign.center,
              style: _t(14.0, color: _ink2, weight: FontWeight.w600)),
        ]),
      );
    }

    final panel = SingleChildScrollView(
      padding: const EdgeInsets.only(top: 4.0, bottom: 12.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('ระบุด้วย',
            style: _t(13.0, color: _ink2, weight: FontWeight.w600)),
        const SizedBox(height: 8.0),
        method(0, 'เครื่องอ่านพร้อม', 'อ่านบัตรประชาชน', _qImgReader()),
        method(1, 'พิมพ์ค้นหา', 'ค้นหาผู้ป่วยในระบบ',
            _qImgHn(_faceUrl('670123456'), small: true)),
        method(
          2,
          'ผู้ป่วยใหม่',
          'กรอกชื่อเอง',
          // ภาพแฟ้มประวัติ (ภาพเดิมของแอป) ยกพ้นขอบล่างที่ตัด
          Padding(
            padding: const EdgeInsets.only(bottom: 14.0, right: 4.0),
            child: Image.asset('assets/images/er_hero_personal.png',
                fit: BoxFit.contain, alignment: Alignment.bottomRight),
          ),
        ),
        const SizedBox(height: 8.0),
        Text('ถามชื่อให้ตรงกับป้ายข้อมือก่อนทุกครั้ง',
            style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
      ]),
    );

    return Row(
        key: const ValueKey('mci-id'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(manual ? 'บันทึกชื่อจริง' : 'ระบุตัวตน',
                      style:
                          _t(24.0, color: _inkTitle, weight: FontWeight.w700)),
                  const SizedBox(height: 2.0),
                  Text(
                      manual
                          ? 'ใช้เวชระเบียน HN เดิม เปลี่ยนชื่อชั่วคราวเป็นชื่อจริง'
                          : 'พบแล้วรวมเวชระเบียน ประวัติการรักษาครั้งนี้ย้ายไปอยู่ HN จริง',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(13.5, color: _ink2, weight: FontWeight.w500)),
                  Expanded(
                    child: LayoutBuilder(builder: (context, box) {
                      const arrowW = 44.0;
                      final topRoom = math.min(64.0, box.maxHeight * 0.15);
                      final ch = math.min(box.maxHeight - topRoom - 24.0,
                          (box.maxWidth - arrowW) / 2 * 664.0 / 501.0);
                      final cw = ch * 501.0 / 664.0;
                      return Padding(
                        padding: EdgeInsets.only(top: topRoom),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                  width: cw,
                                  height: ch,
                                  child: _mciCard(c, cw, ch)),
                              SizedBox(
                                width: arrowW,
                                height: ch,
                                child: Icon(Icons.arrow_forward_rounded,
                                    color: ready ? _blue : _line, size: 28.0),
                              ),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                child: KeyedSubtree(
                                    key: ValueKey(
                                        'mci-id-target-$ready-${m.idMethod}-${m.idReading}-$_mciIdSeq'),
                                    // พบผู้ป่วย = การ์ดปรากฏแบบสำเร็จ (เขียวเต็มใบ ✓ → เผยข้อมูล → shimmer)
                                    child: ready && !used
                                        ? _MciFoundAppear(
                                            radius: cw * 40.0 / 501.0,
                                            size: Size(cw, ch),
                                            label: manual
                                                ? 'ได้ชื่อจริงแล้ว'
                                                : 'พบในระบบ',
                                            child: target(cw, ch))
                                        : target(cw, ch)),
                              ),
                            ]),
                      );
                    }),
                  ),
                ]),
          ),
          const SizedBox(width: 20.0),
          Container(width: 1.0, color: _line),
          const SizedBox(width: 20.0),
          // แผงวิธีระบุแคบลง ให้การ์ดสองใบทางซ้ายได้ที่มากขึ้น
          SizedBox(width: 264.0, child: panel),
        ]);
  }

  /// การ์ดแฟ้มใบใหญ่โหมดอุบัติเหตุหมู่ (ภาษาเดียวกับการ์ดอ่านบัตร/ค้นหา) · เนื้อในเปลี่ยนตามขั้น
  Widget _mciView() {
    final m = _mci;
    // ปิดกลุ่มสุดท้ายแล้ว (ระหว่างการ์ดหดกลับ) = ไม่มีอะไรให้วาด
    if (m.events.isEmpty) return const SizedBox(key: ValueKey('q-mci'));
    final active = m.active;
    final label = m.active ? _mciName(m.ev) : 'เหตุการณ์ใหม่';
    final tab = 14.0 + _qTagW(label, lead: true) + 12.0 + 6.0;
    final body = switch (m.step) {
      0 => _mciSetupView(),
      1 => _mciReceiveView(),
      2 => _mciReviewView(),
      3 => _mciBoardView(),
      _ => _mciIdentifyView(),
    };
    return Padding(
      key: const ValueKey('q-mci'),
      // dock ซ่อนระหว่างเปิดการ์ด = ใช้ความสูงจอเต็ม (ไม่เว้นล่างให้ dock)
      padding: const EdgeInsets.fromLTRB(32.0, 16.0, 32.0, 16.0),
      child: Center(
        child: ConstrainedBox(
          // สูงเต็มจอ (เว้นขอบ 16) ให้การ์ดผู้บาดเจ็บใหญ่ขึ้น · กว้างไม่เกิน 1040
          constraints: const BoxConstraints(maxWidth: 1040.0, maxHeight: 720.0),
          child: CustomPaint(
            foregroundPainter: _QFolderTabEdge(tab),
            child: ClipPath(
              clipper: _QFolderTabClip(tab),
              child: ColoredBox(
                color: _panel,
                child: Stack(children: [
                  Positioned(
                      left: 18.0,
                      top: 12.0,
                      child: active
                          ? _qTag(label,
                              color: Colors.white,
                              fill: _blue,
                              border: _blue,
                              lead: const Icon(Icons.groups_rounded,
                                  size: 18.0, color: Colors.white))
                          : _qTag(label,
                              color: _blue,
                              border: _blue,
                              lead: const Icon(Icons.groups_rounded,
                                  size: 18.0, color: _blue))),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24.0, 56.0, 28.0, 20.0),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ขั้นลงทะเบียน (เหตุการณ์ → รับ → ตรวจก่อนส่ง) = stepper แนวตั้งคอลัมน์ซ้าย · เนื้อหาขวา
                          Expanded(
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (m.step <= 2) ...[
                                    SizedBox(
                                        width: 232.0, child: _mciStepRail()),
                                    const SizedBox(width: 24.0),
                                  ],
                                  Expanded(
                                    child: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 240),
                                      child: body,
                                    ),
                                  ),
                                ]),
                          ),
                          const SizedBox(height: 12.0),
                          Container(height: 1.0, color: _line),
                          const SizedBox(height: 12.0),
                          _mciFooter(),
                        ]),
                  ),
                  // ส่งสำเร็จ: เขียวทั้งการ์ด (ภาษาเดียวกับบันทึกสำเร็จของ workflow) อยู่หน้าเดิมจนผู้ใช้กดไปต่อ
                  if (_mciDoneHns.isNotEmpty)
                    Positioned.fill(
                      child: _MciSentSuccess(
                        key: ValueKey('mci-sent-${_mciDoneHns.join()}'),
                        count: _mciDoneHns.length,
                        at: _mciDoneAt,
                        by: ErSession.instance.user?.name ?? '',
                        base: _t(16.0),
                        onList: _mciLeaveDone,
                        onMore: () => _mciGo(1),
                      ),
                    ),
                  // รวมเวชระเบียน / บันทึกชื่อจริงสำเร็จ: ภาษาเดียวกับส่งสำเร็จ (เขียวแผ่จากปุ่ม + เหรียญ + confetti)
                  // ข้อความ = ข้อความเดียวกับหน้าต่างยืนยันก่อนรวม · ยังมีรายรอ = ปุ่มหลัก ระบุรายถัดไป
                  if (_mciIdDone case final d? when _mci.step == 4)
                    Positioned.fill(child: _mciIdDoneView(d)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// ลงทะเบียนส่งตรวจอุบัติเหตุหมู่ (ชื่อเมนูตาม HOSxP): การ์ดแฟ้มใหญ่ที่ขยายจากการ์ดในเมนู แบบเดียวกับการ์ดอ่านบัตร
  /// ซ้าย = ภาพทีมเข็นเปลผู้บาดเจ็บ · ขวา = หัวข้อ + เหตุการณ์ที่ยังรับอยู่ (แตะ = ดูภาพรวม) หรือขั้นตอน + ปุ่ม
  /// [rightOnly] = วาดเฉพาะคอลัมน์ขวา (ไม่มีกรอบ ป้าย ภาพ) ใช้ซ้อนบนการ์ดที่กำลังขยาย
  Widget _mciIntroView({bool rightOnly = false}) {
    final m = _mci;
    final live = [
      for (final e in m.events)
        if (e.active) e
    ];
    final tab = 14.0 + _qTagW(_mciTagLabel) + 12.0 + 6.0;
    Widget stepRow(String title, String sub) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 9.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox.square(
                dimension: 30.0, child: FittedBox(child: _SoStatusCoin.wait())),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: _t(15.0,
                            color: _inkTitle, weight: FontWeight.w600)),
                    const SizedBox(height: 1.0),
                    Text(sub,
                        style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
                  ]),
            ),
          ]),
        );
    return Padding(
      key: const ValueKey('q-mci-intro'),
      padding: const EdgeInsets.fromLTRB(40.0, 24.0, 40.0, 96.0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940.0, maxHeight: 540.0),
          child: CustomPaint(
            foregroundPainter: rightOnly ? null : _QFolderTabEdge(tab),
            child: ClipPath(
              clipper: _QFolderTabClip(tab),
              child: ColoredBox(
                color: rightOnly ? const Color(0x00000000) : _panel,
                child: Stack(children: [
                  if (!rightOnly)
                    Positioned(
                        left: 18.0, top: 12.0, child: _qTag(_mciTagLabel)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28.0, 56.0, 36.0, 28.0),
                    child: Row(children: [
                      // ซ้าย: ภาพเดียวกับการ์ดในเมนู (ขยายต่อจากภาพเล็ก)
                      Expanded(
                        flex: 11,
                        child: rightOnly
                            ? const SizedBox()
                            : SizedBox.expand(
                                child: _mciArt(at: Alignment.center),
                              ),
                      ),
                      const SizedBox(width: 36.0),
                      Expanded(
                        flex: 9,
                        child: _QRise(
                          delay: 0,
                          dy: 14.0,
                          ms: 360,
                          instant: true,
                          // แนวตั้งหัวข้อขึ้น 2 บรรทัด สูงเกินการ์ดได้ = เลื่อนดู
                          child: Center(
                              child: SingleChildScrollView(
                                  child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                Text(
                                    live.isEmpty
                                        ? 'ลงทะเบียนส่งตรวจอุบัติเหตุหมู่'
                                        : 'ผู้บาดเจ็บมาจากเหตุการณ์ไหน',
                                    style: _t(26.0,
                                        color: _inkTitle,
                                        weight: FontWeight.w700)),
                                const SizedBox(height: 4.0),
                                Text(
                                    live.isEmpty
                                        ? 'ลงทะเบียนชั่วคราวตามสีที่คัดแยก แล้วระบุตัวตนทีหลัง'
                                        : 'เหตุการณ์เดิม แตะเพื่อดูภาพรวม ถ้าเป็นเหตุอื่นให้เปิดเหตุการณ์ใหม่',
                                    style: _t(14.0,
                                        color: _ink2, weight: FontWeight.w500)),
                                const SizedBox(height: 18.0),
                                if (live.isEmpty) ...[
                                  stepRow('แจ้งจำนวนผู้บาดเจ็บ',
                                      'ตามที่ 1669 หรือหน่วยกู้ภัยแจ้งมา'),
                                  stepRow('ลงทะเบียนตามสีที่คัดแยก',
                                      'หมายเลขป้าย เช่น MCI-001'),
                                  stepRow('ส่งเข้าห้องฉุกเฉิน',
                                      'ติดป้ายข้อมือให้ตรงกับชื่อชั่วคราวและ HN'),
                                  stepRow('ระบุตัวตนทีหลัง',
                                      'รวมเวชระเบียนเมื่อรู้ชื่อจริง'),
                                ] else
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxHeight: 220.0),
                                    child: ListView(
                                        shrinkWrap: true,
                                        padding: EdgeInsets.zero,
                                        children: [
                                          for (final (i, e) in live.indexed)
                                            _gListRow(
                                              first: i == 0,
                                              lead: const _McGIcon(
                                                  Icons.groups_rounded,
                                                  navy: true),
                                              title: _mciName(e),
                                              sub: [
                                                if (e.openedAt != null)
                                                  'เริ่มรับ ${_mciTime(e.openedAt!)}',
                                                'รับแล้ว ${e.sent.length + e.cases.length} จาก ${e.expected} ราย',
                                              ].join(' '),
                                              onTap: () {
                                                HapticFeedback.selectionClick();
                                                setState(() => m
                                                  ..cur = m.events.indexOf(e)
                                                  ..step = 3);
                                              },
                                            ),
                                        ]),
                                  ),
                                // ปุ่มหลักนำหน้า ปุ่มรองตามใต้ (แบบการ์ดอ่านบัตร)
                                const SizedBox(height: 26.0),
                                Wrap(
                                    spacing: 10.0,
                                    runSpacing: 10.0,
                                    children: [
                                      _qPill(
                                          live.isEmpty
                                              ? 'เปิดเหตุการณ์'
                                              : 'เปิดเหตุการณ์ใหม่', () {
                                        HapticFeedback.selectionClick();
                                        setState(_mciNewEvent);
                                      }, primary: true, shimmer: true),
                                      _qPill('ยกเลิก', _mciClose),
                                    ]),
                              ]))),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// หน้าถ่ายภาพบัตรประชาชน (การ์ดแฟ้มใหญ่แบบการ์ดอ่านบัตร): ซ้าย = ช่องกล้องพร้อมกรอบบัตรให้เล็ง
  /// ขวา = หัวข้อ ขั้นตอน ปุ่มถ่าย · [rightOnly] = วาดเฉพาะคอลัมน์ขวา ใช้ซ้อนบนการ์ดที่กำลังขยาย
  Widget _qCamPage({bool rightOnly = false}) {
    final face = _qCamFace;
    final tagLabel =
        face ? 'สำหรับผู้ป่วยที่มีในระบบ' : 'ใช้กล้องของเครื่องนี้';
    final tab = 14.0 + _qTagW(tagLabel) + 12.0 + 6.0;
    final shot = _qCamStage >= 1;
    final notched = face && _qCamStage == 2;
    // รอยเว้าพอดีปุ่มหลัก "เปิดเคสผู้ป่วยรายนี้" (สูง 44 + ระยะห่าง 8 · กว้างตามข้อความ + ขอบใน + 8)
    final nw = (TextPainter(
                text: TextSpan(
                    text: 'เปิดเคสผู้ป่วยรายนี้',
                    style: _t(14.0, weight: FontWeight.w700)),
                textDirection: TextDirection.ltr,
                maxLines: 1)
              ..layout())
            .width +
        44.0 +
        40.0 +
        8.0;
    const nh = 52.0;
    // ข้อความตามแบบ: บัตร = ถ่ายภาพบัตรแล้วอ่านข้อมูล · ใบหน้า = สแกนแล้วเทียบกับรูปในระบบ
    final (title, sub, steps, cta) = face
        ? (
            shot ? 'กำลังเทียบใบหน้า' : 'สแกนใบหน้า',
            shot
                ? 'เทียบกับรูปผู้ป่วย ${_patients.length} รายในห้องฉุกเฉิน'
                : 'ให้ใบหน้าผู้ป่วยอยู่ในกรอบ แล้วกดสแกนใบหน้า',
            [
              ('ให้ใบหน้าอยู่ในกรอบ', 'มองตรงที่กล้อง ใบหน้าเต็มวงรี'),
              ('ถอดแมสก์และแว่นดำ', 'เห็นตา จมูก และปากชัด'),
              ('เทียบกับรูปในระบบ', 'ผู้ป่วยที่มีประวัติใน HOSxP'),
              ('ยืนยันชื่อและ HN', 'ตรวจกับผู้ป่วยก่อนเปิดทุกครั้ง'),
            ],
            'สแกนใบหน้า',
          )
        : (
            shot ? 'กำลังอ่านบัตรจากภาพ' : 'ถ่ายภาพบัตรประชาชน',
            shot
                ? 'ถือเครื่องไว้ก่อน อีกสักครู่'
                : 'วางบัตรด้านหน้าให้พอดีกรอบ แล้วกดถ่ายภาพ',
            [
              ('วางบัตรให้พอดีกรอบ', 'ขอบบัตรชิดมุมกรอบทั้ง 4 มุม'),
              ('ถือให้นิ่ง ไม่มีแสงสะท้อน', 'เห็นเลขบัตรและรูปชัด'),
              ('อ่านข้อมูลจากภาพ', 'เลขบัตร ชื่อ วันเกิด ที่อยู่'),
              ('ค้นหาประวัติใน HOSxP', 'จับคู่เลขบัตรกับ HN'),
            ],
            'ถ่ายภาพ',
          );
    Widget coin(int i) => SizedBox.square(
          dimension: 30.0,
          child: FittedBox(
            child: shot && i < 2
                ? const _SoStatusCoin.done()
                : (shot ? i == 2 : i == 0)
                    ? const _SoStatusCoin.next()
                    : const _SoStatusCoin.wait(),
          ),
        );
    Widget row(int i, String title, String sub) {
      final on = shot ? i == 2 : i == 0;
      return AnimatedOpacity(
        duration: const Duration(milliseconds: 260),
        opacity: on || (shot && i < 2) || (!shot && i == 1) ? 1.0 : 0.45,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            coin(i),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: _t(15.0,
                            color: _inkTitle,
                            weight: on ? FontWeight.w700 : FontWeight.w600)),
                    const SizedBox(height: 1.0),
                    Text(sub,
                        style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
                  ]),
            ),
          ]),
        ),
      );
    }

    return Padding(
      key: const ValueKey('q-cam'),
      padding: const EdgeInsets.fromLTRB(40.0, 24.0, 40.0, 96.0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940.0, maxHeight: 540.0),
          // ผลสแกนใบหน้า: รอยเว้ามุมขวาล่างของการ์ด วางปุ่มหลัก "เปิดเคส" (โตขึ้นนุ่ม ๆ ตอนผลขึ้น)
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: notched ? 1.0 : 0.0),
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
            builder: (context, k, _) => Stack(children: [
              Positioned.fill(
                child: CustomPaint(
                  foregroundPainter: rightOnly
                      ? null
                      : _QFolderTabEdge(tab, bw: nw * k, bh: nh * k),
                  child: ClipPath(
                    clipper: _QFolderTabClip(tab, bw: nw * k, bh: nh * k),
                    child: ColoredBox(
                      color: rightOnly ? const Color(0x00000000) : _panel,
                      child: Stack(children: [
                        if (!rightOnly)
                          Positioned(
                              left: 18.0, top: 12.0, child: _qTag(tagLabel)),
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(28.0, 56.0, 36.0, 28.0),
                          child: Row(children: [
                            // ซ้าย: ช่องกล้อง + กรอบบัตร (ภาพจำลองจนกว่าจะต่อกล้องจริง)
                            Expanded(
                              flex: 11,
                              child: rightOnly
                                  ? const SizedBox()
                                  : Stack(fit: StackFit.expand, children: [
                                      _QCamFinder(
                                          shot: shot,
                                          done: _qCamStage >= 2,
                                          noMatch: _qCamStage == 3,
                                          photo: shot ? _qCamShot : null,
                                          face: face ? _qSimFace : null),
                                      // สแกนใหม่ = ปุ่มบนช่องกล้อง (สแกนหน้าซ้ำ) ไม่แข่งกับปุ่มหลัก
                                      if (face && _qCamStage >= 2)
                                        Positioned(
                                          left: 0.0,
                                          right: 0.0,
                                          bottom: 16.0,
                                          child: Center(
                                            child: _Press(
                                              radius: 100.0,
                                              child: GestureDetector(
                                                onTap: _qFaceRescan,
                                                child: Container(
                                                  height: 40.0,
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 16.0),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.5),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            100.0),
                                                  ),
                                                  child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        const Icon(
                                                            Icons
                                                                .refresh_rounded,
                                                            size: 18.0,
                                                            color:
                                                                Colors.white),
                                                        const SizedBox(
                                                            width: 6.0),
                                                        Text('สแกนใหม่',
                                                            style: _t(14.0,
                                                                color: Colors
                                                                    .white,
                                                                weight:
                                                                    FontWeight
                                                                        .w600)),
                                                      ]),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ]),
                            ),
                            const SizedBox(width: 36.0),
                            Expanded(
                              flex: 9,
                              child: _QRise(
                                delay: 0,
                                dy: 14.0,
                                ms: 360,
                                instant: true,
                                child: face && _qCamStage >= 2
                                    ? Center(
                                        child: SingleChildScrollView(
                                            child: AnimatedSwitcher(
                                                duration: const Duration(
                                                    milliseconds: 240),
                                                child: _qCamStage == 3
                                                    ? _qFaceNewOptions()
                                                    : _qFaceResult())))
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                            Text(title,
                                                style: _t(26.0,
                                                    color: _inkTitle,
                                                    weight: FontWeight.w700)),
                                            const SizedBox(height: 4.0),
                                            Text(sub,
                                                style: _t(14.0,
                                                    color: _ink2,
                                                    weight: FontWeight.w500)),
                                            const SizedBox(height: 22.0),
                                            for (final (i, (a, b))
                                                in steps.indexed)
                                              row(i, a, b),
                                            const SizedBox(height: 26.0),
                                            if (!shot)
                                              Wrap(
                                                  spacing: 10.0,
                                                  runSpacing: 10.0,
                                                  children: [
                                                    _qPill(cta, _qCamShoot,
                                                        primary: true,
                                                        shimmer: true),
                                                    _qPill(
                                                        'ยกเลิก', _qCamClose),
                                                  ]),
                                          ]),
                              ),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
              if (!rightOnly && k > 0.0)
                Positioned(
                  right: 0.0,
                  bottom: 0.0,
                  width: nw,
                  height: nh,
                  child: Opacity(
                    opacity: _qc((k - 0.4) / 0.6),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8.0, 8.0, 0.0, 0.0),
                      child: _qPill('เปิดเคสผู้ป่วยรายนี้', _qFaceOpenSel,
                          primary: true),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  /// การ์ดถ่ายภาพบัตร (เมนู) → การ์ดใหญ่ แบบต่อเนื่อง: กล้องซูมเข้าไปที่จอแท็บเล็ตในภาพพยาบาล
  /// (หมุนจอให้ตรง) จอแท็บเล็ตกลายเป็นช่องกล้องของการ์ดใหญ่ ซึ่งเริ่มที่ท่าบัตรพอดีกรอบเหมือนบนจอ
  /// ภาพพยาบาลจางออกระหว่างซูม · ชื่อการ์ดเดิมจาง · ป้ายเลื่อนเข้าที่
  Widget _qMorphCam(Rect src, Rect dst, double e) {
    final face = _qCamFace;
    final tagLabel =
        face ? 'สำหรับผู้ป่วยที่มีในระบบ' : 'ใช้กล้องของเครื่องนี้';
    // ภาพในเมนู: viewBox · กลางจอแท็บเล็ต · ความกว้างจอ · มุมหมุนให้จอตั้งตรง
    final (vw, vh, sc, sw, rot) = face
        ? (226.0, 240.0, const Offset(110.0, 118.0), 120.0, 0.27)
        : (512.0, 576.0, const Offset(223.0, 342.0), 117.0, 0.16);
    double ss(double a, double b, double x) {
      final t = _qc((x - a) / (b - a));
      return t * t * (3.0 - 2.0 * t);
    }

    final r = Rect.lerp(src, dst, e)!;
    final tab = (14.0 + _qTagW(tagLabel) + 12.0) + 6.0 * e;
    // ภาพในการ์ดเล็ก (contain ชิดขวาล่าง)
    final box = Rect.fromLTRB(src.width - 112.0, _QFolderTabClip.notch + 10.0,
        src.width + 6.0, src.height + 10.0);
    final ia = vw / vh;
    final iw = box.width / box.height > ia ? box.height * ia : box.width;
    final ih = iw / ia;
    final img = Rect.fromLTWH(box.right - iw, box.bottom - ih, iw, ih);
    final k = iw / vw;
    final p0 = sc * k;
    final dFin = Rect.fromLTRB(28.0, 56.0,
        28.0 + (dst.width - 100.0) * 11.0 / 20.0, dst.height - 28.0);
    final w0 = sw * k;
    final scr0 = Rect.fromCenter(
        center: img.topLeft + p0,
        width: w0,
        height: w0 * dFin.height / dFin.width);
    final fin = Rect.lerp(scr0, dFin, e)!;
    final zoom = fin.width / w0;
    final ang = rot * e;
    final m = Matrix4.identity()
      ..translateByDouble(
          fin.center.dx - img.left, fin.center.dy - img.top, 0.0, 1.0)
      ..rotateZ(ang)
      ..scaleByDouble(zoom, zoom, 1.0, 1.0)
      ..translateByDouble(-p0.dx, -p0.dy, 0.0, 1.0);
    return Positioned.fromRect(
      rect: r,
      child: CustomPaint(
        foregroundPainter: _QFolderTabEdge(tab),
        child: ClipPath(
          clipper: _QFolderTabClip(tab),
          child: ColoredBox(
            color: _panel,
            child: Stack(children: [
              // ภาพพยาบาลถือแท็บเล็ต: ซูมเข้าที่จอ แล้วจางออก
              Positioned.fromRect(
                rect: img,
                child: Opacity(
                  opacity: 1.0 - ss(0.2, 0.62, e),
                  child: Transform(
                      transform: m,
                      child: face
                          ? _qImgFace(_qSimFace, small: true)
                          : _qImgPhoto()),
                ),
              ),
              // ช่องกล้อง (วาดที่ขนาดจริงแล้วย่อ) โตจากตำแหน่งจอแท็บเล็ต
              Positioned.fromRect(
                rect: fin,
                child: Opacity(
                  opacity: ss(0.04, 0.42, e),
                  child: FittedBox(
                    fit: BoxFit.fill,
                    child: SizedBox(
                      width: dFin.width,
                      height: dFin.height,
                      child: _QCamFinder(
                          shot: false,
                          still: true,
                          face: face ? _qSimFace : null),
                    ),
                  ),
                ),
              ),
              Positioned(
                  left: 14.0 + 4.0 * e,
                  top: 10.0 + 2.0 * e,
                  child: _qTag(tagLabel)),
              Positioned(
                left: 16.0,
                top: 42.0,
                child: Opacity(
                  opacity: _qc(1.0 - e * 2.5),
                  child: Text(face ? 'สแกนใบหน้า' : 'ถ่ายภาพบัตรประชาชน',
                      style: _t(17.0,
                          color: _inkTitle,
                          weight: FontWeight.w500,
                          height: 1.25)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  /// ภาพอุบัติเหตุหมู่ (ไม่มีพื้นหลัง) · การ์ดเล็ก = ชิดขวาล่าง · การ์ดใหญ่ = กลางคอลัมน์ซ้าย
  Widget _mciArt({Alignment at = Alignment.bottomRight}) => Align(
        alignment: at,
        child: AspectRatio(
          aspectRatio: _mciArtAspect,
          // idle: ไฟไซเรนกะพริบ แดง 2 ครั้ง สลับน้ำเงิน 2 ครั้ง (หลังคาเก๋ง + ไฟท้ายรถ) วนต่อเนื่อง
          child: _qIdleArt(
              _mciArtAsset,
              _mciArtW,
              _mciArtH,
              const _QIdle(
                  period: 1400,
                  dur: 1400,
                  delay: 200,
                  painter: _QIdleSiren.new)),
        ),
      );

  /// การ์ดอุบัติเหตุหมู่ในเมนู → การ์ดใหญ่: กรอบโตจากตำแหน่งเดิม ภาพเลื่อนจากมุมขวาล่างไปซ้าย ชื่อเดิมจาง
  Widget _qMorphMci(Rect src, Rect dst, double e) {
    final r = Rect.lerp(src, dst, e)!;
    final tab = (14.0 + _qTagW(_mciTagLabel) + 12.0) + 6.0 * e;
    const asp = _mciArtAspect;
    Rect fit(Rect a, {bool corner = false}) {
      final w = a.width / a.height > asp ? a.height * asp : a.width;
      final h = w / asp;
      return corner
          ? Rect.fromLTWH(a.right - w, a.bottom - h, w, h)
          : Rect.fromCenter(center: a.center, width: w, height: h);
    }

    // ตำแหน่งภาพเล็ก = ช่องภาพของการ์ดเล็ก (_qMethodCardBody compact) · ภาพใหญ่ = คอลัมน์ซ้ายของ _mciIntroView
    final sImg = fit(
        Rect.fromLTRB(
            src.width + _mciCardArtOut.dx - _mciCardArtW,
            _QFolderTabClip.notch + 10.0,
            src.width + _mciCardArtOut.dx,
            src.height + _mciCardArtOut.dy),
        corner: true);
    final dImg = fit(Rect.fromLTRB(28.0, 56.0,
        28.0 + (dst.width - 100.0) * 11.0 / 20.0, dst.height - 28.0));
    return Positioned.fromRect(
      rect: r,
      child: CustomPaint(
        foregroundPainter: _QFolderTabEdge(tab),
        child: ClipPath(
          clipper: _QFolderTabClip(tab),
          child: ColoredBox(
            color: _panel,
            child: Stack(children: [
              Positioned.fromRect(
                rect: Rect.lerp(sImg, dImg, e)!,
                child: _mciArt(),
              ),
              Positioned(
                  left: 14.0 + 4.0 * e,
                  top: 10.0 + 2.0 * e,
                  child: _qTag(_mciTagLabel)),
              Positioned(
                left: 16.0,
                top: 42.0,
                width: math.max(0.0, src.width - 126.0),
                child: Opacity(
                  opacity: (1.0 - e * 2.5).clamp(0.0, 1.0),
                  child: Text('อุบัติเหตุหมู่',
                      maxLines: 1,
                      style: _t(17.0,
                          color: _inkTitle,
                          weight: FontWeight.w500,
                          height: 1.25)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  /// stepper แนวตั้งคอลัมน์ซ้ายของการ์ดอุบัติเหตุหมู่ (ผู้ใช้ 2026-12-01 "stepper ไปอยู่ซ้าย")
  /// ไม่มีพื้นกล่อง (เส้นคั่นบางขวาแยกจากเนื้อหา) · เหรียญเลขขั้น 2.5D (ครบ = เขียว ✓ · ขั้นนี้ = ฟ้า · ยังไม่ถึง = เทา)
  /// เปลี่ยนขั้นแบบต่อเนื่อง (ผู้ใช้ "onchange ไม่ continue"): แถบพื้นฟ้าอ่อนแผ่นเดียวเลื่อนไปขั้นใหม่
  /// เส้นต่อค่อย ๆ เติมเขียวจากบนลงล่าง แล้วเหรียญขั้นถัดไปเด้งเปลี่ยน (ตามลำดับเวลา ไม่กระโดดพร้อมกัน)
  /// แตะกระโดดได้ (ยังไม่เริ่ม = ไปขั้นรับได้ด้วยการเริ่ม · ไม่มีผู้บาดเจ็บ = ข้ามไปตรวจไม่ได้)
  Widget _mciStepRail() {
    final m = _mci;
    final steps = [
      ('เหตุการณ์', 'ชื่อเหตุ จำนวน สถานที่', m.active),
      ('รับผู้บาดเจ็บ', 'ลงทะเบียนตามสีคัดแยก', m.cases.isNotEmpty),
      ('ตรวจก่อนส่ง', 'ทวนรายชื่อแล้วส่งเข้า ER', _mciDoneHns.isNotEmpty),
    ];
    const itemH = 64.0, gapH = 22.0;
    const move = Duration(milliseconds: 420);
    void go(int i) {
      if (i == m.step) return;
      HapticFeedback.selectionClick();
      if (i >= 1 && !m.active) {
        _mciStart();
        return;
      }
      if (i == 2 && m.cases.isEmpty) return;
      _mciGo(i);
    }

    // เหรียญขั้นพลิก (ผู้ใช้ "เอาหมุน แต่ไม่กระตุก"): หมุนรอบแกนตั้งรวดเดียว 0→180° โค้งนุ่ม
    // ครึ่งแรก = หน้าเดิม · เลย 90° = หน้าใหม่ (หมุนต่อจากมุมเดิม ไม่มีช่วงหายวูบ) · ยกขึ้นเล็กน้อยกลางการพลิก
    // ผ่านขั้น (ฟ้า → เขียว ✓) เล่นทันที · เริ่มขั้น (เทา → ฟ้า) รอเส้นเติมถึงก่อน · ลงหน้าใหม่ = วงกระจายแบบแผง workflow
    // เล่นเฉพาะตอนสถานะเปลี่ยน (เปิดการ์ดครั้งแรก / ย้อนขั้น = ไม่เล่น)
    Widget face(String st, int i) => switch (st) {
          'd' => const _SoStatusCoin.done(),
          'c' => _SoStatusCoin.label('${i + 1}',
              face: const [Color(0xFF8DB4FF), Color(0xFF3E73E6)],
              side: const [Color(0xFF2F5CC4), Color(0xFF1E3F94)]),
          _ => _SoStatusCoin.label('${i + 1}',
              face: const [Color(0xFFF4F6FA), Color(0xFFD6DCE6)],
              side: const [Color(0xFFBCC4D0), Color(0xFF9EA8B7)],
              ink: const Color(0xFF5F6B7D)),
        };
    Widget coin(int i, bool done) {
      // ส่งแล้ว = ขั้นปัจจุบันเป็นเหรียญสำเร็จ (พลิกเขียว)
      final st = i == m.step && !(done && _mciDoneHns.isNotEmpty)
          ? 'c'
          : (done || i < m.step)
              ? 'd'
              : 'w';
      final prev = _mciCoinSt[i];
      _mciCoinSt[i] = st;
      final play = prev != null &&
          ((prev == 'c' && st == 'd') || (prev == 'w' && st == 'c'));
      const d = 30.0;
      // หน้าเหรียญวาดครั้งเดียวต่อสถานะ (RepaintBoundary) แอนิเมชันแค่หมุนภาพ = ลื่น
      Widget sized(Widget w) => RepaintBoundary(
          child: SizedBox.square(dimension: d, child: FittedBox(child: w)));
      final front = sized(face(prev ?? 'w', i));
      final back = sized(face(st, i));
      return TweenAnimationBuilder<double>(
        key: ValueKey('coin-$i-$st'),
        tween: Tween(begin: play ? 0.0 : 1.0, end: 1.0),
        duration: const Duration(milliseconds: 900),
        builder: (context, t, _) {
          if (t >= 1.0) return back;
          final from = st == 'd' ? 0.0 : 0.42;
          double seg(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
          final p = Curves.easeInOutCubic.transform(seg(from, from + 0.5));
          final angle = p * math.pi;
          final showBack = angle > math.pi / 2;
          final lift = 1.0 + 0.14 * math.sin(p * math.pi);
          final ring = Curves.easeOutCubic.transform(seg(from + 0.45, 1.0));
          final ringC = st == 'd' ? _green : const Color(0xFF3E73E6);
          return SizedBox.square(
            dimension: d,
            child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.002)
                      ..rotateY(showBack ? angle - math.pi : angle)
                      ..scaleByDouble(lift, lift, 1.0, 1.0),
                    child: showBack ? back : front,
                  ),
                  if (ring > 0.0 && ring < 1.0)
                    IgnorePointer(
                      child: OverflowBox(
                        maxWidth: d * 2.2,
                        maxHeight: d * 2.2,
                        child: Container(
                          width: d * (1.0 + 0.9 * ring),
                          height: d * (1.0 + 0.9 * ring),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: ringC.withValues(
                                    alpha: (st == 'd' ? 0.6 : 0.35) *
                                        (1.0 - ring)),
                                width: 2.0),
                          ),
                        ),
                      ),
                    ),
                ]),
          );
        },
      );
    }

    return Container(
      padding: const EdgeInsets.only(right: 18.0, top: 4.0),
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: Color(0xFFEEF0F3), width: 1.0)),
      ),
      alignment: Alignment.topLeft,
      child: SizedBox(
        height: steps.length * itemH + (steps.length - 1) * gapH,
        child: Stack(children: [
          // แถบขั้นปัจจุบัน: แผ่นเดียวเลื่อนตามขั้น
          AnimatedPositioned(
            duration: move,
            curve: Curves.easeInOutCubic,
            left: 0.0,
            right: 0.0,
            top: m.step.clamp(0, steps.length - 1) * (itemH + gapH),
            height: itemH,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFEEF3FC),
                borderRadius: BorderRadius.circular(14.0),
              ),
            ),
          ),
          // เส้นต่อระหว่างขั้น: รางเทา + เติมเขียวจากบนลงล่าง (ผ่านขั้นแล้ว)
          for (var i = 0; i < steps.length - 1; i++)
            Positioned(
              left: 24.0,
              top: i * (itemH + gapH) + itemH / 2 + 17.0,
              width: 2.0,
              height: itemH / 2 - 17.0 + gapH + itemH / 2 - 17.0,
              child: Stack(children: [
                const Positioned.fill(
                    child: ColoredBox(color: Color(0xFFD5D9E0))),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: i < m.step ? 1.0 : 0.0),
                  duration: move,
                  curve: Curves.easeInOutCubic,
                  builder: (context, v, _) => Align(
                    alignment: Alignment.topCenter,
                    heightFactor: 1.0,
                    child: FractionallySizedBox(
                      heightFactor: v,
                      widthFactor: 1.0,
                      alignment: Alignment.topCenter,
                      child: ColoredBox(color: _green),
                    ),
                  ),
                ),
              ]),
            ),
          for (final (i, (title, sub, done)) in steps.indexed)
            Positioned(
              left: 0.0,
              right: 0.0,
              top: i * (itemH + gapH),
              height: itemH,
              child: _Press(
                radius: 14.0,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => go(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    child: Row(children: [
                      coin(i, done),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AnimatedDefaultTextStyle(
                                duration: move,
                                style: _t(15.0,
                                    color: i == m.step ? _blue : _inkTitle,
                                    weight: FontWeight.w700),
                                child: Text(title),
                              ),
                              Text(sub,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(12.0,
                                      color: _ink3, weight: FontWeight.w500)),
                            ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  /// footer เดียวกันทุกหน้า: ซ้าย = ข้อมูล/ลิงก์รอง · ขวาสุด = ปุ่มรอง แล้วปุ่มหลัก (ตำแหน่งเดิมทุกหน้า)
  Widget _mciFooter() {
    final m = _mci;
    final n = m.cases.length;
    // อุบัติเหตุหมู่ = อย่างน้อย 2 รายต่อเหตุการณ์ (รวมที่ส่งไปแล้ว) · รับเพิ่มทีหลังทีละรายได้
    final enough = n > 0 && m.sent.length + n >= 2;
    final (
      Widget? left,
      String? sec,
      VoidCallback? secTap,
      String main,
      VoidCallback? mainTap
    ) = switch (m.step) {
      0 => (
          null,
          m.active ? 'ปิด' : 'ยกเลิก',
          _mciClose,
          m.active ? 'ถัดไป' : 'เริ่มรับผู้บาดเจ็บ',
          m.active ? () => _mciGo(1) : _mciStart,
        ),
      1 => (
          Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('รับแล้ว ',
                    style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
                Text('$n',
                    style: _num(22.0, color: _blue, weight: FontWeight.w700)),
                Text(' ราย จากที่แจ้ง ${m.expected} ราย',
                    style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
                if (!enough && m.sent.isEmpty)
                  Text('  รับอย่างน้อย 2 รายก่อนไปต่อ',
                      style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
              ]),
          'ย้อนกลับ',
          () => _mciGo(0),
          'ถัดไป',
          enough ? () => _mciGo(2) : null,
        ),
      // ส่งแล้ว: ปุ่มหลัก = ไปรายชื่อผู้ป่วย · รอง = รับผู้บาดเจ็บเพิ่ม (เหตุการณ์เดิม)
      2 when _mciDoneHns.isNotEmpty => (
          null,
          'รับผู้บาดเจ็บเพิ่ม',
          () => _mciGo(1),
          'ไปที่รายชื่อผู้ป่วย',
          _mciLeaveDone,
        ),
      2 => (
          const SizedBox(),
          'ย้อนกลับ',
          () => _mciGo(1),
          'ส่งเข้าห้องฉุกเฉิน $n ราย',
          enough ? _mciSend : null,
        ),
      // การกระทำรอง (ค้นหาให้ญาติ เหตุการณ์ใหม่ ปิดเหตุ) อยู่ในการ์ดเป็นแผ่นปุ่ม ไม่ใช่ลิงก์ใน footer
      3 => (
          null,
          m.active ? 'ปิด' : null,
          m.active ? _mciClose : null,
          m.active ? 'รับผู้บาดเจ็บเพิ่ม' : 'ปิด',
          m.active ? () => _mciGo(1) : _mciClose,
        ),
      _ => (
          null,
          'ย้อนกลับ',
          () => _mciGo(3),
          m.idMethod == 2 ? 'บันทึกชื่อ' : 'รวมเวชระเบียน',
          // พบคนที่รวมกับรายอื่นไปแล้ว = ปิดปุ่มรวม (การ์ดผู้ป่วยบอกเหตุผล)
          (m.idMethod == 2
                  ? _regCtl('mciPtName').text.trim().isNotEmpty
                  : m.idFound &&
                      !(m.identifyHn != _mciRec.hn && m.isMci(_mciRec.hn)))
              ? _mciMerge
              : null,
        ),
    };
    return SizedBox(
      height: 46.0,
      child: Row(children: [
        Expanded(child: left ?? const SizedBox.shrink()),
        if (sec != null) ...[
          _mciPill(sec, secTap),
          const SizedBox(width: 10.0),
        ],
        _mciPill(main, mainTap, primary: true),
      ]),
    );
  }

  /// การ์ดเหตุการณ์ในแผงรายชื่อ (พื้นกรมท่า) 1 ใบต่อเหตุการณ์ · แตะ = ภาพรวมของเหตุการณ์นั้น
  /// ภาพทีมเข็นเปล (ภาพเดิมของเมนูอุบัติเหตุหมู่) ยื่นพ้นมุมขวาบนของการ์ด
  /// แถวหน้าผู้บาดเจ็บ = หน้าไดคัทชุดเดียวกับขั้นรับ (เพศ/วัยจริง ไม่ทราบเพศ = เทา) ซ้อนกัน
  /// ใต้หน้าแต่ละคน = ขีดสีระดับ · เกิน 5 คน = +n · ข้อความ: จำนวน และรอระบุตัวตน
  Widget _mciPlanCard(_MciEvent m) {
    final list = m.sent.values.toList()
      ..sort((a, b) =>
          a.tag != b.tag ? a.tag.compareTo(b.tag) : a.at.compareTo(b.at));
    final named = m.title.isNotEmpty || m.place.isNotEmpty;
    // เว้นบนให้ภาพที่ยื่นพ้นขอบการ์ด (ไม่ทับของที่อยู่เหนือการ์ด)
    return Padding(
      padding: const EdgeInsets.only(top: 18.0),
      child: _Press(
        radius: 12.0,
        scale: 0.98,
        child: GestureDetector(
          onTap: () => _mciOpenBoard(m),
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14.0, 12.0, 12.0, 12.0),
              decoration: _lpCardDeco,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ชื่อเหตุ (เว้นขวาให้ภาพ)
                    Padding(
                      padding: const EdgeInsets.only(right: 96.0),
                      child: Text(_mciName(m),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              _t(14.0, color: _lpInk, weight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 1.0),
                    Text(
                        !m.active
                            ? 'ปิดเหตุแล้ว'
                            : named && m.openedAt != null
                                ? 'อุบัติเหตุหมู่ เริ่ม ${_mciTime(m.openedAt!)}'
                                : 'กำลังรับผู้บาดเจ็บ',
                        style:
                            _t(11.5, color: _lpInk2, weight: FontWeight.w500)),
                    const SizedBox(height: 12.0),
                    Row(children: [
                      _mciFaceStack(list),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text('${list.length}',
                                        style: _num(20.0,
                                            color: _lpInk,
                                            weight: FontWeight.w700)),
                                    Text(' ราย',
                                        style: _t(12.0,
                                            color: _lpInk2,
                                            weight: FontWeight.w500)),
                                  ]),
                              if (m.waiting.isNotEmpty)
                                Text('รอระบุตัวตน ${m.waiting.length}',
                                    style: _t(11.5,
                                        color: _lpInk2,
                                        weight: FontWeight.w500)),
                            ]),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: _lpInk2),
                    ]),
                  ]),
            ),
            // ภาพทีมเข็นเปล ยื่นพ้นขอบบนขวาของการ์ด
            Positioned(
              right: -6.0,
              top: -22.0,
              width: 120.0,
              child: IgnorePointer(
                child: Image.asset(_mciArtAsset, fit: BoxFit.contain),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// หน้าผู้บาดเจ็บซ้อนกัน (หน้าไดคัทชุดเดียวกับขั้นรับ) + ขีดสีระดับใต้หน้า · เกิน [max] = +n
  Widget _mciFaceStack(List<_MciCase> list,
      {double face = 34.0, int max = 5, bool light = false}) {
    final step = face * 0.7;
    final shown = list.take(max).toList();
    final more = list.length > max;
    Color dot(int t) => light
        ? _mciTags[t].color
        : t == 3
            ? const Color(0xB3FFFFFF)
            : _onDark(_mciTags[t].color);
    Widget ring(Widget child, {Color? fill}) => Container(
          width: face,
          height: face,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill ??
                (light ? const Color(0xFFDBE5FC) : const Color(0xFFE6EBF2)),
            shape: BoxShape.circle,
            border: Border.all(
                color: light ? Colors.white : const Color(0xFF1A2F6B),
                width: 2.0),
          ),
          child: child,
        );
    return SizedBox(
      height: face + 7.0,
      width: shown.isEmpty
          ? face
          : face + step * (shown.length - 1) + (more ? step : 0.0),
      child: Stack(clipBehavior: Clip.none, children: [
        if (shown.isEmpty)
          ring(
              const Icon(Icons.person_outline_rounded,
                  size: 16.0, color: _lpInk2),
              fill: const Color(0x1FFFFFFF)),
        for (final (i, c) in shown.indexed)
          Positioned(
            left: i * step,
            top: 0.0,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ring(ClipOval(
                child: Center(
                  child: _mciHead(_mciVariant(c.sex, c.age),
                      grey: c.sex == 'ไม่ทราบ',
                      popOut: false,
                      scale: face / 34.0 * 0.78),
                ),
              )),
              const SizedBox(height: 3.0),
              Container(
                width: face * 0.4,
                height: 4.0,
                decoration: BoxDecoration(
                  color: dot(c.tag),
                  borderRadius: BorderRadius.circular(100.0),
                ),
              ),
            ]),
          ),
        if (more)
          Positioned(
            left: shown.length * step,
            top: 0.0,
            child: ring(
                Text('+${list.length - max}',
                    style: _num(face * 0.34,
                        color: light ? _blue : _lpInk,
                        weight: FontWeight.w700)),
                fill: light ? null : const Color(0xFF2A4180)),
          ),
      ]),
    );
  }

  /// การ์ดอุบัติเหตุหมู่ในแผงรายชื่อ: เหตุการณ์เดียว = การ์ดเต็ม (_mciPlanCard)
  /// หลายเหตุการณ์ = การ์ดเดียวรวม (ภาพประกอบครั้งเดียว) หัว "อุบัติเหตุหมู่ n เหตุการณ์"
  /// แถวละเหตุการณ์: ชื่อ สถานะ · หน้าซ้อน 3 + n · จำนวน · แตะแถว = ภาพรวมของเหตุการณ์นั้น
  Widget _mciPlanCards() {
    final evs = _mci.shown;
    if (evs.isEmpty) return const SizedBox.shrink();
    if (evs.length == 1) return _mciPlanCard(evs.first);
    final total = evs.fold(0, (a, e) => a + e.sent.length);
    Widget row(_MciEvent m) {
      final list = m.sent.values.toList()
        ..sort((a, b) =>
            a.tag != b.tag ? a.tag.compareTo(b.tag) : a.at.compareTo(b.at));
      return _Press(
        radius: 10.0,
        scale: 0.98,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _mciOpenBoard(m),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_mciName(m),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              _t(13.5, color: _lpInk, weight: FontWeight.w700)),
                      const SizedBox(height: 1.0),
                      Text(
                          !m.active
                              ? 'ปิดเหตุแล้ว'
                              : m.waiting.isNotEmpty
                                  ? 'รอระบุตัวตน ${m.waiting.length}'
                                  : 'กำลังรับผู้บาดเจ็บ',
                          style: _t(11.5,
                              color: _lpInk2, weight: FontWeight.w500)),
                    ]),
              ),
              _mciFaceStack(list, face: 26.0, max: 3),
              const SizedBox(width: 6.0),
              SizedBox(
                width: 30.0,
                child: Text('${list.length}',
                    textAlign: TextAlign.right,
                    style: _num(16.0, color: _lpInk, weight: FontWeight.w700)),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 20.0, color: _lpInk2),
            ]),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 18.0),
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14.0, 12.0, 8.0, 4.0),
          decoration: _lpCardDeco,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.only(right: 96.0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('อุบัติเหตุหมู่',
                        style:
                            _t(14.0, color: _lpInk, weight: FontWeight.w700)),
                    const SizedBox(height: 1.0),
                    Text('${evs.length} เหตุการณ์ รวม $total ราย',
                        style:
                            _t(11.5, color: _lpInk2, weight: FontWeight.w500)),
                  ]),
            ),
            const SizedBox(height: 6.0),
            for (final (i, e) in evs.indexed) ...[
              if (i > 0) Container(height: 1.0, color: const Color(0x1FFFFFFF)),
              row(e),
            ],
          ]),
        ),
        Positioned(
          right: -6.0,
          top: -22.0,
          width: 110.0,
          child: IgnorePointer(
            child: Image.asset(_mciArtAsset, fit: BoxFit.contain),
          ),
        ),
      ]),
    );
  }

  /// ชิปตัวกรอง "อุบัติเหตุหมู่" ในแผงรายชื่อ (แบบเดียวกับชิป Fast track)
  Widget _mciListChip(int n) {
    final on = _mci.listOnly;
    return _Press(
      child: GestureDetector(
        onTap: () => setState(() {
          _mci.listOnly = !_mci.listOnly;
          _ftOnly = false;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 32.0,
          padding: const EdgeInsets.fromLTRB(8.0, 0.0, 12.0, 0.0),
          decoration: BoxDecoration(
            color: on ? Colors.white : const Color(0x1FFFFFFF),
            borderRadius: BorderRadius.circular(8.0),
            border:
                Border.all(color: on ? Colors.white : const Color(0x1FFFFFFF)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(on ? Icons.check_rounded : Icons.groups_rounded,
                size: 16.0, color: on ? _blue : _lpInk),
            const SizedBox(width: 4.0),
            Text('อุบัติเหตุหมู่',
                style: _t(12.5,
                    color: on ? _blue : _lpInk, weight: FontWeight.w600)),
            const SizedBox(width: 6.0),
            Text('$n',
                style: _num(12.5,
                    color: on ? _blue : _lpInk2, weight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  /// การ์ดค้นหา HN ระหว่างขยาย/หด: กรอบแฟ้ม ป้าย ชื่อ ภาพแท็บเล็ต เลื่อน/ขยายจากตำแหน่งเดิม
  Widget _qMorphHn(Rect src, Rect dst, double e) {
    final r = Rect.lerp(src, dst, e)!;
    final tw = _qTagW('พิมพ์ค้นหา');
    final tab = (14.0 + tw + 12.0) + 6.0 * e;
    Rect fit(Rect a) {
      const asp = 226.0 / 240.0;
      final h = a.width / a.height > asp ? a.height : a.width / asp;
      return Rect.fromLTWH(a.right - h * asp, a.bottom - h, h * asp, h);
    }

    final sImg = Rect.fromLTRB(src.width - 124.0, _QFolderTabClip.notch + 10.0,
        src.width + 6.0, src.height + 10.0);
    final da = Rect.fromLTRB(28.0, 70.0, dst.width * 0.42, dst.height - 10.0);
    final dsz = math.min(da.width, da.height);
    final dImg = Rect.fromCenter(center: da.center, width: dsz, height: dsz);
    // ภาพเต็ม (viewBox 106,152 กว้าง 268) วางให้ทับภาพเล็ก (viewBox 111,160 ขนาด 226×240) พอดี
    // แล้วค่อยขยายไปตำแหน่งในการ์ดใหญ่ = ภาพเดียวตลอดทาง ไม่มีเงาซ้อนจากการสลับภาพ
    final sm = fit(sImg);
    final k = sm.width / 226.0;
    final sFull = Rect.fromLTWH(
        sm.left - 5.0 * k, sm.top - 8.0 * k, 268.0 * k, 268.0 * k);
    final img = Rect.lerp(sFull, dImg, e)!;
    return Positioned.fromRect(
      rect: r,
      child: CustomPaint(
        foregroundPainter: _QFolderTabEdge(tab),
        child: ClipPath(
          clipper: _QFolderTabClip(tab),
          child: ColoredBox(
            color: _panel,
            child: Stack(children: [
              Positioned.fromRect(
                rect: img,
                child: Image.asset('assets/images/er_intake_hn_full.png',
                    fit: BoxFit.fill),
              ),
              Positioned(
                  left: 14.0 + 4.0 * e,
                  top: 10.0 + 2.0 * e,
                  child: _qTag('พิมพ์ค้นหา')),
              Positioned(
                left: 16.0,
                top: 46.0,
                child: Opacity(
                  opacity: (1.0 - e * 2.5).clamp(0.0, 1.0),
                  child: Text('ค้นหาโดย HN',
                      style: _t(17.0,
                          color: _inkTitle,
                          weight: FontWeight.w500,
                          height: 1.25)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  /// หน้าค้นหาผู้ป่วยด้วย HN (การ์ดแฟ้มใหญ่กลางจอ): ซ้าย = ภาพแท็บเล็ตค้นหา · ขวา = หัวข้อ ช่องค้นหา ผลลัพธ์
  /// พบเมื่อพิมพ์ตรงทั้งค่า (exact match: HN เลขบัตร เบอร์โทร หรือชื่อเต็ม ในข้อมูล HOSxP จำลอง) · แตะผลลัพธ์ = เข้าคัดกรอง
  /// [rightOnly] = วาดเฉพาะคอลัมน์ขวา (ไม่มีกรอบ ป้าย ภาพ · ช่องค้นหาเป็นภาพนิ่ง) ใช้ซ้อนบนการ์ดที่กำลังขยาย
  Widget _qSearchView({bool rightOnly = false}) {
    final ctl = _regCtl('q');
    final q = ctl.text.trim();
    final digits = q.replaceAll(RegExp(r'\D'), '');
    // ระเบียนใน HOSxP (จำลอง ชุดเดียวกับ _qLookup)
    const rec = (
      name: 'นายสมชาย ใจดี',
      hn: '000012345',
      cid: '3400100123456',
      phone: '0812345678',
      age: 64,
      allergy: 'Penicillin',
    );
    // ต้องตรงทั้งค่า (exact match) จึงพบ: HN 9 หลัก · เลขบัตร 13 หลัก · เบอร์โทร 10 หลัก · หรือชื่อเต็ม
    final hit = (digits.isNotEmpty &&
            digits.length == q.replaceAll(RegExp(r'[\s-]'), '').length &&
            (digits == rec.hn || digits == rec.cid || digits == rec.phone)) ||
        (digits.isEmpty &&
            (q == rec.name || q == rec.name.replaceFirst('นาย', '')));
    // ครบหลักแล้วแต่ไม่ตรง = ไม่พบ · ยังไม่ครบ = บอกให้พิมพ์ให้ครบ
    final full = digits.length == 9 ||
        digits.length == 10 ||
        digits.length == 13 ||
        (digits.isEmpty && q.length >= 4);
    final tw = _qTagW('พิมพ์ค้นหา');
    final tab = 14.0 + tw + 12.0 + 6.0;
    Widget hint(IconData ic, String t) => Padding(
          padding: const EdgeInsets.only(top: 18.0),
          child: Row(children: [
            Icon(ic, size: 18.0, color: _ink3),
            const SizedBox(width: 8.0),
            Expanded(
              child: Text(t,
                  style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
            ),
          ]),
        );
    return Padding(
      key: const ValueKey('q-search'),
      padding: const EdgeInsets.fromLTRB(40.0, 24.0, 40.0, 96.0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940.0, maxHeight: 540.0),
          child: CustomPaint(
            foregroundPainter: rightOnly ? null : _QFolderTabEdge(tab),
            child: ClipPath(
              clipper: _QFolderTabClip(tab),
              child: ColoredBox(
                color: rightOnly ? const Color(0x00000000) : _panel,
                child: Stack(children: [
                  if (!rightOnly)
                    Positioned(
                        left: 18.0, top: 12.0, child: _qTag('พิมพ์ค้นหา')),
                  LayoutBuilder(builder: (context, b) {
                    return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ซ้าย: ภาพแท็บเล็ตค้นหา ชิดล่าง (ต่อจากภาพในการ์ดเล็ก)
                          SizedBox(
                            width: b.maxWidth * 0.42,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                  28.0, 70.0, 0.0, 10.0),
                              // ภาพเต็มใบ (แท็บเล็ตครบ + มือมีแขนเสื้อ) ไม่โดนตัดกลางการ์ด
                              child: rightOnly
                                  ? const SizedBox()
                                  : Image.asset(
                                      'assets/images/er_intake_hn_full.png',
                                      fit: BoxFit.contain,
                                      alignment: Alignment.center),
                            ),
                          ),
                          const SizedBox(width: 36.0),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                  0.0, 64.0, 36.0, 28.0),
                              child: _QRise(
                                delay: 0,
                                dy: 14.0,
                                ms: 360,
                                instant: true,
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('ค้นหาผู้ป่วย',
                                          style: _t(26.0,
                                              color: _inkTitle,
                                              weight: FontWeight.w700)),
                                      const SizedBox(height: 4.0),
                                      Text(
                                          'พิมพ์ HN เลขบัตรประชาชน หรือเบอร์โทรให้ตรงทั้งหมด',
                                          style: _t(14.0,
                                              color: _ink2,
                                              weight: FontWeight.w500)),
                                      const SizedBox(height: 18.0),
                                      // ช่องค้นหา pill ขอบกรมท่า (แบบในภาพประกอบ)
                                      Container(
                                        height: 52.0,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16.0),
                                        decoration: BoxDecoration(
                                          color: _panel,
                                          borderRadius:
                                              BorderRadius.circular(100.0),
                                          border: Border.all(
                                              color: _blue, width: 1.4),
                                        ),
                                        child: Row(children: [
                                          const Icon(Icons.search_rounded,
                                              size: 22.0, color: _blue),
                                          const SizedBox(width: 10.0),
                                          Expanded(
                                            // ภาพนิ่งตอนการ์ดกำลังขยาย/หด (ไม่ autofocus ซ้อน)
                                            child: rightOnly
                                                ? Text(
                                                    q.isEmpty
                                                        ? 'HN เลขบัตร หรือเบอร์โทร'
                                                        : q,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.clip,
                                                    style: q.isEmpty
                                                        ? _t(15.0,
                                                            color: _ink3,
                                                            weight:
                                                                FontWeight.w500)
                                                        : _t(16.0,
                                                            color: _inkTitle,
                                                            weight: FontWeight
                                                                .w600))
                                                : TextField(
                                                    controller: ctl,
                                                    autofocus: true,
                                                    onChanged: (_) =>
                                                        setState(() {}),
                                                    onSubmitted: (_) {
                                                      if (hit) _qSearchPick();
                                                    },
                                                    style: _t(16.0,
                                                        color: _inkTitle,
                                                        weight:
                                                            FontWeight.w600),
                                                    decoration: InputDecoration(
                                                      isCollapsed: true,
                                                      border: InputBorder.none,
                                                      hintText:
                                                          'HN เลขบัตร หรือเบอร์โทร',
                                                      hintStyle: _t(15.0,
                                                          color: _ink3,
                                                          weight:
                                                              FontWeight.w500),
                                                    ),
                                                  ),
                                          ),
                                          if (q.isNotEmpty)
                                            GestureDetector(
                                              onTap: () =>
                                                  setState(() => ctl.clear()),
                                              child: const Icon(
                                                  Icons.cancel_rounded,
                                                  size: 20.0,
                                                  color: _ink3),
                                            ),
                                        ]),
                                      ),
                                      if (!hit && !full)
                                        hint(
                                            Icons.info_outline_rounded,
                                            q.isEmpty
                                                ? 'พิมพ์ให้ครบ HN 9 หลัก เลขบัตร 13 หลัก หรือเบอร์โทร 10 หลัก'
                                                : 'พิมพ์ต่อให้ครบ (ตอนนี้ ${digits.length} หลัก)')
                                      else if (!hit)
                                        hint(Icons.search_off_rounded,
                                            'ไม่พบผู้ป่วยที่ตรงกัน ตรวจตัวเลขอีกครั้ง')
                                      else ...[
                                        const SizedBox(height: 16.0),
                                        Text('พบ 1 ราย',
                                            style: _t(12.0,
                                                color: _ink3,
                                                weight: FontWeight.w600)),
                                        const SizedBox(height: 8.0),
                                        _Press(
                                          scale: 0.98,
                                          radius: 16.0,
                                          child: GestureDetector(
                                            onTap: _qSearchPick,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.all(12.0),
                                              decoration: BoxDecoration(
                                                color: _panel,
                                                borderRadius:
                                                    BorderRadius.circular(16.0),
                                                border: Border.all(
                                                    color:
                                                        const Color(0xFFDADCE0),
                                                    width: 0.5),
                                              ),
                                              child: Row(children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          10.0),
                                                  child: Image.asset(
                                                      _faceUrl('670123456'),
                                                      width: 52.0,
                                                      height: 60.0,
                                                      fit: BoxFit.cover),
                                                ),
                                                const SizedBox(width: 12.0),
                                                Expanded(
                                                  child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(rec.name,
                                                            style: _t(16.0,
                                                                color:
                                                                    _inkTitle,
                                                                weight:
                                                                    FontWeight
                                                                        .w700)),
                                                        const SizedBox(
                                                            height: 2.0),
                                                        Text(
                                                            'HN ${rec.hn}  อายุ ${rec.age} ปี',
                                                            style: _num(12.5,
                                                                color: _ink2,
                                                                weight:
                                                                    FontWeight
                                                                        .w600)),
                                                        const SizedBox(
                                                            height: 6.0),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal:
                                                                      9.0,
                                                                  vertical:
                                                                      2.0),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: const Color(
                                                                0xFFFCE8E6),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        100.0),
                                                          ),
                                                          child: Text(
                                                              'แพ้ยา ${rec.allergy}',
                                                              style: _t(11.5,
                                                                  color: _red,
                                                                  weight:
                                                                      FontWeight
                                                                          .w700)),
                                                        ),
                                                      ]),
                                                ),
                                                const Icon(
                                                    Icons.chevron_right_rounded,
                                                    color: _ink3),
                                              ]),
                                            ),
                                          ),
                                        ),
                                      ],
                                      const Spacer(),
                                      _Press(
                                        radius: 100.0,
                                        child: GestureDetector(
                                          onTap: _qSearchClose,
                                          child: Container(
                                            height: 44.0,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: _panel,
                                              borderRadius:
                                                  BorderRadius.circular(100.0),
                                              border: Border.all(color: _line),
                                            ),
                                            child: Text('ยกเลิก',
                                                style: _t(14.0,
                                                    color: _inkTitle,
                                                    weight: FontWeight.w700)),
                                          ),
                                        ),
                                      ),
                                    ]),
                              ),
                            ),
                          ),
                        ]);
                  }),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// การ์ดอ่านบัตรระหว่างขยาย/หด ([e] 0 = ในเมนู · 1 = การ์ดใหญ่): กรอบ แถบแฟ้ม ป้าย เครื่องอ่าน
  /// เลื่อน/ขยายต่อเนื่องจากตำแหน่งเดิม · ชื่อการ์ดเดิมจางออกช่วงแรก
  Widget _qMorphCard(Rect src, Rect dst, double e) {
    final r = Rect.lerp(src, dst, e)!;
    final online = _qRdOnline;
    final label = online ? 'เครื่องอ่านพร้อม' : 'ไม่พบเครื่องอ่าน';
    final tw = _qTagW(label, lead: online);
    final tab = (14.0 + tw + 12.0) + 6.0 * e;
    Rect fit(Rect a) {
      const asp = 834.0 / 558.0;
      final w = a.width / a.height > asp ? a.height * asp : a.width;
      return Rect.fromCenter(center: a.center, width: w, height: w / asp);
    }

    final sArt =
        fit(Rect.fromLTRB(14.0, 78.0, src.width - 14.0, src.height - 10.0));
    final aw = (dst.width - 100.0) * 11.0 / 20.0;
    final dArt = fit(Rect.fromLTRB(28.0, 56.0, 28.0 + aw, dst.height - 28.0));
    final art = Rect.lerp(sArt, dArt, e)!;
    return Positioned.fromRect(
      rect: r,
      child: CustomPaint(
        foregroundPainter: _QFolderTabEdge(tab),
        child: ClipPath(
          clipper: _QFolderTabClip(tab),
          child: ColoredBox(
            color: _panel,
            child: Stack(children: [
              Positioned(
                left: 14.0 + 4.0 * e,
                top: 10.0 + 2.0 * e,
                child: _qReaderTag(),
              ),
              Positioned(
                left: 16.0,
                top: 46.0,
                child: Opacity(
                  opacity: (1.0 - e * 2.5).clamp(0.0, 1.0),
                  child: Text('อ่านบัตรประชาชน',
                      style: _t(19.0,
                          color: _inkTitle,
                          weight: FontWeight.w500,
                          height: 1.25)),
                ),
              ),
              Positioned.fromRect(
                rect: art,
                child: const _QReaderArt(
                    view: _qIsoView, intro: false, stage: -1, reading: false),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  /// หน้าจออ่านบัตรเต็มจอ (ทับหน้าแรกการส่งตรวจ): ซ้าย = เครื่องอ่าน + บัตรบนแผงกรมท่าลายบัตรจิ๋ว (สแกนวน)
  /// ขวา = หัวข้อสถานะ + ขั้นตอน 4 ข้อ (เหรียญสถานะ) · อ่านชิปมีแถบ % · ใต้ขั้นตอน = ปุ่ม (เริ่มอ่าน / ยกเลิก / ลองใหม่ ถ่ายภาพแทน)
  /// [rightOnly] = วาดเฉพาะคอลัมน์ขวา (ไม่มีกรอบ ป้าย ภาพ) ใช้ซ้อนบนการ์ดที่กำลังขยาย
  /// ขั้นตอนอ่านบัตร (เหรียญสถานะ + ชื่อขั้น + คำอธิบาย + แถบความคืบหน้า) ใช้ร่วม: หน้าอ่านบัตร และระบุตัวตนอุบัติเหตุหมู่
  /// [step] -1 รอ · 0 เชื่อมเครื่อง · 1 พบบัตร · 2 อ่านชิป · 3 ค้นประวัติ · 4 เสร็จ
  List<Widget> _qReadRows(
      {required int step,
      required double pct,
      String item = '',
      bool noDev = false,
      // จองที่แถบ % ไว้ทุกขั้น = ความสูงไม่ขยับ (มือถือ)
      bool keepBar = false}) {
    final done = step >= 4;
    final pctN = (pct * 100).round();
    Widget coin(int i) => SizedBox.square(
          dimension: 30.0,
          child: FittedBox(
            child: noDev && i == 0
                ? const _SoStatusCoin.wait(icon: 'ph-scan')
                : step > i || done
                    ? const _SoStatusCoin.done()
                    : step == i
                        ? const _SoStatusCoin.next()
                        : const _SoStatusCoin.wait(),
          ),
        );
    Widget row(int i, String title, String sub, {Widget? extra}) {
      final on = step == i && !noDev;
      final past = step > i || done;
      return AnimatedOpacity(
        duration: const Duration(milliseconds: 260),
        opacity: past || on || (noDev && i == 0) ? 1.0 : 0.45,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            coin(i),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: _t(15.0,
                            color: _inkTitle,
                            weight: on ? FontWeight.w700 : FontWeight.w600)),
                    const SizedBox(height: 1.0),
                    Text(sub,
                        style: _t(12.5,
                            color: noDev && i == 0 ? _red : _ink3,
                            weight: FontWeight.w500)),
                    if (extra != null) ...[const SizedBox(height: 8.0), extra],
                  ]),
            ),
          ]),
        ),
      );
    }

    return [
      row(
          0,
          'เชื่อมต่อเครื่องอ่านบัตร',
          noDev
              ? 'ไม่พบเครื่องที่ช่อง USB'
              : step < 0
                  ? 'ตรวจหาเครื่องที่ช่อง USB'
                  : step == 0
                      ? 'กำลังค้นหาเครื่อง'
                      : 'พบเครื่อง Smart Card Reader (USB)'),
      row(1, 'ตรวจพบบัตรประชาชน',
          step > 1 || done ? 'ชิปพร้อมอ่าน' : 'รอเสียบบัตร'),
      row(
          2,
          'อ่านข้อมูลจากชิป',
          step < 2
              ? 'ข้อมูลส่วนตัว ที่อยู่ รูปถ่าย'
              : step == 2
                  ? 'กำลังอ่าน$item $pctN%'
                  : 'อ่านครบ 100%',
          extra: step == 2 || keepBar
              ? Opacity(
                  opacity: step == 2 ? 1.0 : 0.0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4.0),
                    child: SizedBox(
                      height: 8.0,
                      child: Stack(children: [
                        const Positioned.fill(
                            child: ColoredBox(color: Color(0xFFE6EAF2))),
                        Positioned.fill(
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: pct,
                            heightFactor: 1.0,
                            child: const ColoredBox(color: _blue),
                          ),
                        ),
                      ]),
                    ),
                  ))
              : null),
      row(
          3,
          'ค้นหาประวัติใน HOSxP',
          step < 3
              ? 'จับคู่เลขบัตรกับ HN'
              : step == 3
                  ? 'กำลังค้นหา'
                  : 'พบประวัติผู้ป่วย'),
    ];
  }

  Widget _qReadingView({bool rightOnly = false}) {
    final noDev = _qRdNoDev, step = _qRdStep;
    final done = step >= 4;
    final ready = step < 0 && !noDev;
    final title = ready
        ? 'อ่านบัตรประชาชน'
        : noDev
            ? 'ไม่พบเครื่องอ่านบัตร'
            : done
                ? 'อ่านบัตรเรียบร้อย'
                : 'กำลังอ่านบัตรประชาชน';
    final sub = ready
        ? 'เสียบบัตรที่เครื่องอ่านให้สุด แล้วกดเริ่มอ่านบัตร'
        : noDev
            ? 'ตรวจสาย USB ของเครื่องอ่านบัตร แล้วลองใหม่อีกครั้ง'
            : done
                ? 'กำลังเข้าสู่การคัดกรอง'
                : 'อย่าดึงบัตรออกระหว่างอ่านข้อมูล';
    Widget pill(String label, VoidCallback onTap,
            {bool primary = false, bool shimmer = false}) =>
        _qPill(label, onTap, primary: primary, shimmer: shimmer);
    // การ์ดแฟ้มใบใหญ่กลางจอ (ภาษาเดียวกับหน้าเมนู): ป้ายสถานะเครื่องอ่านในแถบแฟ้ม
    // ซ้าย = เครื่องอ่าน + บัตรบนพื้นขาว (ล้อตามขั้นตอน) · ขวา = หัวข้อ ขั้นตอน ปุ่ม · พื้นหลัง/dock ของหน้าเมนูยังอยู่
    final tagLabel = noDev ? 'ไม่พบเครื่องอ่าน' : 'เครื่องอ่านพร้อม';
    final tag = noDev
        ? _qTag(tagLabel, color: _red)
        : _qTag(tagLabel,
            color: Colors.white,
            border: _green,
            fill: _green,
            lead: const Icon(Icons.check_circle_rounded,
                size: 18.0, color: Colors.white));
    final tab = 14.0 + _qTagW(tagLabel, lead: !noDev) + 12.0 + 6.0;
    return Padding(
      key: const ValueKey('q-reading'),
      padding: const EdgeInsets.fromLTRB(40.0, 24.0, 40.0, 96.0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940.0, maxHeight: 540.0),
          child: CustomPaint(
            foregroundPainter: rightOnly ? null : _QFolderTabEdge(tab),
            child: ClipPath(
              clipper: _QFolderTabClip(tab),
              child: ColoredBox(
                color: rightOnly ? const Color(0x00000000) : _panel,
                child: Stack(children: [
                  if (!rightOnly) Positioned(left: 18.0, top: 12.0, child: tag),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28.0, 56.0, 36.0, 28.0),
                    child: Row(children: [
                      // ซ้าย: เครื่องอ่าน + บัตร ล้อตามขั้นตอน (รอเสียบ → ค้นหาเครื่อง → บัตรเข้าช่อง → อ่านชิป → ค้นประวัติ → เสร็จ)
                      Expanded(
                        flex: 11,
                        child: Center(
                          child: rightOnly
                              ? const SizedBox()
                              : _QReaderArt(
                                  view: _qIsoView,
                                  intro: false,
                                  stage: step,
                                  noDevice: noDev,
                                  reading: !noDev && step == 2),
                        ),
                      ),
                      const SizedBox(width: 36.0),
                      // ขวา: สถานะ + ขั้นตอน + ปุ่ม (จางเข้าต่อจากการ์ดที่ขยายเสร็จ)
                      Expanded(
                        flex: 9,
                        child: _QRise(
                          delay: 0,
                          dy: 14.0,
                          ms: 360,
                          instant: true,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  child: Text(title,
                                      key: ValueKey(title),
                                      style: _t(26.0,
                                          color: _inkTitle,
                                          weight: FontWeight.w700)),
                                ),
                                const SizedBox(height: 4.0),
                                Text(sub,
                                    style: _t(14.0,
                                        color: _ink2, weight: FontWeight.w500)),
                                const SizedBox(height: 22.0),
                                if (done) _qReadResult(),
                                if (!done) ...[
                                  ..._qReadRows(
                                      step: step,
                                      pct: _qRdPct,
                                      item: _qRdItem,
                                      noDev: noDev),
                                ],
                                // ปุ่มอยู่ใต้ขั้นตอน (ต่อจากสิ่งที่อ่าน) · ปุ่มหลักนำหน้า · อ่านอยู่ = เหลือยกเลิก · เสร็จ = ไม่มีปุ่ม
                                if (!done) ...[
                                  const SizedBox(height: 26.0),
                                  Wrap(
                                      spacing: 10.0,
                                      runSpacing: 10.0,
                                      children: [
                                        if (ready)
                                          pill(
                                              'เริ่มอ่านบัตร',
                                              () => _qRead(
                                                  noDevice: _qRdDemoNoDev),
                                              primary: true,
                                              shimmer: true),
                                        if (noDev) ...[
                                          pill('ลองใหม่', () => _qRead(),
                                              primary: true),
                                          pill('ถ่ายภาพบัตรแทน', () {
                                            _qReadCancel();
                                            _qReadDup();
                                          }),
                                        ],
                                        pill(noDev ? 'ปิด' : 'ยกเลิก',
                                            _qReadCancel),
                                      ]),
                                ],
                              ]),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// ปุ่ม pill ของการ์ดใหญ่ (อ่านบัตร อุบัติเหตุหมู่): กว้างเต็มคอลัมน์ · หลัก = กรมท่า (shimmer ได้) · รอง = ขาวขอบเทา
  Widget _qPill(String label, VoidCallback onTap,
          {bool primary = false, bool shimmer = false}) =>
      _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: onTap,
          child: _QShimmer(
            on: shimmer,
            child: Container(
              height: 44.0,
              padding: const EdgeInsets.symmetric(horizontal: 22.0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary ? _blue : _panel,
                borderRadius: BorderRadius.circular(100.0),
                border: primary ? null : Border.all(color: _line),
              ),
              child: Text(label,
                  style: _t(14.0,
                      color: primary ? Colors.white : _inkTitle,
                      weight: FontWeight.w700)),
            ),
          ),
        ),
      );

  /// ปิดเลขบัตร (PDPA): เห็นหลักแรกกับ 3 หลักท้าย ที่เหลือเป็น x
  /// เช่น 3 4001 00123 45 6 → 3 xxxx xxxxx 45 6
  String _qMaskCid(String cid) {
    var n = 0;
    final digits = cid.replaceAll(RegExp(r'\D'), '').length;
    return cid.split('').map((ch) {
      if (!RegExp(r'\d').hasMatch(ch)) return ch;
      n++;
      return n == 1 || n > digits - 3 ? ch : 'x';
    }).join();
  }

  /// ข้อมูลหน้าบัตรจากที่อ่านได้ (ชื่อไทยแยกชื่อ/สกุล อังกฤษเป็นตัวอย่างถอดเสียง)
  _IdFace _qFace() {
    String th(DateTime d) => _thDate(d);
    const en = [
      'Jan.',
      'Feb.',
      'Mar.',
      'Apr.',
      'May',
      'Jun.',
      'Jul.',
      'Aug.',
      'Sep.',
      'Oct.',
      'Nov.',
      'Dec.'
    ];
    String eng(DateTime d) => '${d.day} ${en[d.month - 1]} ${d.year}';
    final dob = _regDob;
    final issue = DateTime(2024, 3, 28), exp = DateTime(2033, 3, 28);
    return _IdFace(
      cid: _qMaskCid(_regCtl('cid').text),
      nameTh: _regName,
      first: 'Mr. Somchai',
      last: 'Jaidee',
      dobTh: dob == null ? '-' : th(dob),
      dobEn: dob == null ? '-' : eng(dob),
      religion: _regPick['religion'] ?? 'พุทธ',
      addr1: '123 หมู่ที่ 1',
      addr2: 'ต.ในเมือง อ.เมืองขอนแก่น จ.ขอนแก่น',
      issueTh: th(issue),
      issueEn: eng(issue),
      expTh: th(exp),
      expEn: eng(exp),
    );
  }

  /// หน้าบัตรประชาชนแบบบัตรจริง (สัดส่วน 85.6 × 54 มม.)
  /// ยังไม่อ่าน = บัตรตัวอย่างค่าจาง + ป้าย "แตะเพื่ออ่านบัตร" · กำลังอ่าน = แสงสแกนกวาด
  Widget _qIdCard() {
    final filled = _qFound;
    return _Press(
      scale: 0.98,
      child: GestureDetector(
        onTap: _qReadQuick,
        child: AspectRatio(
          aspectRatio: 480 / 303,
          child: Container(
            decoration: BoxDecoration(
              // พื้นบัตรตาม Figma 345-35: ฟ้าไล่เฉดบนลงล่าง
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFD3E5F5),
                  Color(0xFFDFECF8),
                  Color(0xFFE8F2FB)
                ],
                stops: [0.0, 0.45, 1.0],
              ),
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: const Color(0xFFB9D2EC), width: 1.2),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x1A001334),
                    blurRadius: 14.0,
                    offset: Offset(0, 6)),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(builder: (context, c) {
              final w = c.maxWidth, h = c.maxHeight;
              return Stack(children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _IdFacePainter(filled ? _qFace() : const _IdFace(),
                        blank: !filled),
                  ),
                ),
                // รูปถ่ายในกรอบรูปของบัตร (พิกัด 358,151 – 457,271)
                if (filled && _regPhoto != null)
                  Positioned(
                    left: w * 358 / 480,
                    top: h * 151 / 303,
                    width: w * 99 / 480,
                    height: h * 120 / 303,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4.0),
                      child: ColorFiltered(
                        // รูปบนบัตรจริงเป็นโทนจาง
                        colorFilter: const ColorFilter.matrix([
                          0.6,
                          0.3,
                          0.1,
                          0,
                          10,
                          0.3,
                          0.6,
                          0.1,
                          0,
                          10,
                          0.3,
                          0.3,
                          0.4,
                          0,
                          20,
                          0,
                          0,
                          0,
                          1,
                          0,
                        ]),
                        child: Image.asset(_regPhoto!, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                if (!filled)
                  Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14.0, vertical: 8.0),
                      decoration: BoxDecoration(
                        color: _blue,
                        borderRadius: BorderRadius.circular(100.0),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x33001334),
                              blurRadius: 10.0,
                              offset: Offset(0, 3)),
                        ],
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(
                            _qReading
                                ? Icons.sync_rounded
                                : Icons.contactless_rounded,
                            size: 16.0,
                            color: Colors.white),
                        const SizedBox(width: 6.0),
                        Text(_qReading ? 'กำลังอ่านบัตร' : 'แตะเพื่ออ่านบัตร',
                            style: _t(12.0,
                                color: Colors.white, weight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                if (_qReading)
                  Positioned.fill(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 1100),
                      curve: Curves.easeInOut,
                      builder: (context, v, _) => Align(
                        alignment: Alignment(0.0, -1.0 + 2.0 * v),
                        child: Container(
                          height: 3.0,
                          decoration: BoxDecoration(
                            color: const Color(0xFF5FB2FF),
                            boxShadow: [
                              BoxShadow(
                                  color: const Color(0xFF5FB2FF)
                                      .withValues(alpha: 0.6),
                                  blurRadius: 12.0,
                                  spreadRadius: 2.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ]);
            }),
          ),
        ),
      ),
    );
  }

  /// การ์ดเรียบ (clean): พื้นขาว หัวข้อเล็กเทา ไม่มีแถบสี
  /// การ์ดหัวข้อ · ส่ง sum มา = เป็น accordion (เปิดทีละหัวข้อ แบบ workflow อุบัติเหตุ)
  /// ย่อแล้วเห็นสรุปสั้น + วงสถานะ ✓ ครบ
  Widget _qCard(String title, Widget child,
      {String? count,
      Widget? trailing,
      Widget? action,
      EdgeInsets? pad,
      String? sum,
      bool done = false,
      bool keepTitle = false,
      Gradient? gradient}) {
    // แบบหน้าตั้งค่า Google (AdSense): section ขอบเส้นเทาบาง มุม 8 ไม่มีเงา
    // หัวข้อ + คำอธิบายเล็กใต้หัวข้อ · เปิดทุกหัวข้อ ไม่พับ
    final showTitle = !_qFlat || keepTitle;
    count ??= _qCardSub[title];
    return Container(
      // มือถือ: แถวแตะ (InkWell) ไม่ล้นมุมโค้ง
      clipBehavior: _ptPhone ? Clip.antiAlias : Clip.none,
      // มือถือ กิจกรรมสังเกตอาการ: การ์ดยืมวางในการ์ดขาวของหน้า ไม่เว้นท้าย
      margin: _qVsPlain && _ptPhone
          ? EdgeInsets.zero
          : const EdgeInsets.only(bottom: 16.0),
      // แผงแคบ: ไม่มีขอบและไม่มีระยะในการ์ด ระยะข้างมาจากรายการของแผง
      padding: _qCardNarrow
          ? EdgeInsets.zero
          : pad == null
              ? const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 22.0)
              : pad.copyWith(left: 24.0, right: 24.0),
      decoration: BoxDecoration(
        color: _panel,
        // ไล่สีจางจากขอบบน (เช่นการ์ด Fast track = แดงอ่อน)
        gradient: gradient,
        // มือถือ: มุม 16 เท่าการ์ดอื่นของหน้ามือถือ (ผู้ใช้ 2026-12-17 "rounded")
        borderRadius: BorderRadius.circular(_ptPhone ? 16.0 : 8.0),
        // แผงแคบ (workflow): ไม่มีเส้นขอบ วางบนแผงขาวตรง ๆ ไม่เป็นกรอบซ้อนกรอบ
        border: _qCardNarrow
            ? null
            : Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // แผงแคบ (เช่นในแผง workflow): ปุ่มท้ายหัวลงบรรทัดใหม่ ไม่บีบชื่อหัวข้อ
          if ((showTitle || trailing != null) && _qCardNarrow)
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // action = ปุ่มขวามือ กึ่งกลางแนวตั้งของหัวข้อ + คำอธิบาย
              Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showTitle)
                          Text(title,
                              style: _t(16.0,
                                  color: _inkTitle, weight: FontWeight.w600)),
                        if (count != null) ...[
                          const SizedBox(height: 2.0),
                          Text(count,
                              style: _t(12.5,
                                  color: _ink3, weight: FontWeight.w500)),
                        ],
                      ]),
                ),
                if (action != null) action,
              ]),
              if (trailing != null) ...[
                const SizedBox(height: 10.0),
                trailing,
              ],
            ])
          else if (showTitle || trailing != null)
            Row(
                // ไม่มีคำอธิบาย = ชื่อบรรทัดเดียว กึ่งกลางเดียวกับปุ่มขวา
                crossAxisAlignment: action != null || count == null
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showTitle)
                          Text(title,
                              style: _t(_ptPhone ? 16.0 : 21.0,
                                  color: _inkTitle, weight: FontWeight.w600)),
                        if (count != null) ...[
                          const SizedBox(height: 2.0),
                          Text(count,
                              style: _t(12.5,
                                  color: _ink3, weight: FontWeight.w500)),
                        ],
                      ],
                    ),
                  ),
                  if (action != null) action,
                  if (trailing != null) trailing,
                ]),
          // ระยะใต้หัวการ์ด: ไม่มีหัว (ซ่อนชื่อในแผงแคบ) = ไม่เว้น
          if (showTitle || trailing != null) const SizedBox(height: 16.0),
          // มือถือ ไม่มีหัวการ์ด (hero เป็นหัวหน้า): ปุ่มของการ์ดยังอยู่ ชิดขวาบน
          if (!showTitle && trailing == null && action != null && _ptPhone) ...[
            Align(alignment: Alignment.centerRight, child: action),
            const SizedBox(height: 12.0),
          ],
          child,
        ],
      ),
    );
  }

  /// การ์ดอาการสำคัญ ใช้ทั้งหน้าคัดกรองและแผง workflow
  /// บนสุด = อาการจากจุดส่งตรวจ แล้วช่องพิมพ์อาการเพิ่มเติม
  /// ชิปข้อความแยกกลุ่ม วิกฤต (จุดแดงที่หัวกลุ่ม) กับ ทั่วไป · [fromTriage] = อาการจากจุดส่งตรวจ
  /// แตะเลือก/เอาออกอาการสำคัญ · เอาออกตัวที่ระบบเลือกจากคำเล่า = ไม่เลือกให้ซ้ำ
  void _qCcToggle(String l) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_qCc.remove(l)) {
        _qCcForget('cc:$l');
      } else {
        _qCc.add(l);
      }
    });
  }

  /// การ์ดอาการสำคัญตาม Figma 1372:128 (ยังไม่พูด) / 1372:151 (กำลังฟัง) (ผู้ใช้ 2026-11-27)
  /// ป้าย #F3F3F3 "AI ช่วยวิเคราะห์" · หัวข้อ 20 Medium "ลงบันทึกอาการสำคัญ" (มีคำเล่า = คำเล่าแทนหัวข้อ)
  /// วงกลม hero 496 ล้นขวา 151 (ไล่ #D9D9D9→#737373 ทึบ 10%) + ไอคอนผู้ช่วย AI ตรงจุด "Hero Image"
  /// ล่าง: ปุ่มยาว "บันทึกด้วยเสียงพูด" (ไอคอนไมค์ Figma) | ปุ่มกลมคีย์บอร์ด = โหมดพิมพ์ · ขอบดำ 19% สูง 48
  /// กำลังฟัง = ป้าย "กำลังฟังอยู่..." + คำเล่า + ส่วนที่รอ (ดำ 20%) ไม่มีปุ่ม (ตามเฟรม) · แตะการ์ด = หยุดและบันทึก
  Widget _qCcNote(int crit,
      {bool notched = true, double? tab, double notchK = 1.0}) {
    final sp = _qCcSp;
    return AnimatedBuilder(
      animation: sp ?? const AlwaysStoppedAnimation(0),
      builder: (context, _) {
        final st = sp?.state ?? ErSpeechState.idle;
        final rec = st == ErSpeechState.listening;
        final busy =
            st == ErSpeechState.processing || st == ErSpeechState.permission;
        // พูดแก้ = การ์ดอัดเสียงค้างไว้ตลอด (ระหว่างแก้และเปิดไมค์รอบใหม่)
        final live = rec || busy || _qCcFix;
        final text = _regCtl('cc').text.trim();
        // คำเล่าในแผง 16 สีหัวข้อ (ผู้ใช้ 2026-11-27 ดำ 20 "ใหญ่ หนา ไป") · น้ำหนักต่ำสุด w500 ตามกฎแอป
        final big =
            _t(16.0, color: _inkTitle, weight: FontWeight.w500, height: 1.5);
        final faint = big.copyWith(color: Colors.black.withValues(alpha: 0.2));
        // ป้ายในแท็บแฟ้ม (แบบการ์ดอื่นของหน้า) · กำลังฟัง/ถอดเสียง = เปลี่ยนข้อความ
        final tag = _qTag(rec
            ? _qCcTagLabels[1]
            : busy
                ? _qCcTagLabels[2]
                : ErAi.can(ErAiPart.suggest)
                    ? _qCcTagLabels[0]
                    : 'เลือกอาการให้');
        final critBadge = crit <= 0
            ? null
            : Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10.0, vertical: 3.0),
                decoration: BoxDecoration(
                  color: _red,
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Text('วิกฤต $crit',
                    style:
                        _t(12.0, color: Colors.white, weight: FontWeight.w700)),
              );
        final Widget body;
        if (_qCcTyping && !live) {
          body = TextField(
            controller: _regCtl('cc'),
            autofocus: true,
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            minLines: 2,
            maxLines: 8,
            maxLength: 300,
            // เล่าอาการ = เลือกประเภทผู้ป่วย/อาการ/คะแนนปวดให้ (knowledge ข้อ 78)
            onChanged: (_) => _qCcChanged(),
            style: big,
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              counterText: '',
              hintText: 'พิมพ์คำเล่าอาการ',
              hintStyle: faint,
              contentPadding: EdgeInsets.zero,
            ),
          );
        } else if (text.isEmpty && !live) {
          body = Text(
              ErAi.can(ErAiPart.voice)
                  ? 'แตะ "บันทึกด้วยเสียงพูด" แล้วให้ผู้ป่วยเล่าได้เลย'
                  : 'แตะ "พิมพ์คำเล่า" แล้วพิมพ์ตามที่ผู้ป่วยเล่า',
              style: _t(16.0, color: _ink3, weight: FontWeight.w500));
        } else {
          // คำเล่า (ดำ) + ส่วนที่กำลังฟัง/ถอด (ดำ 20%) แบบเฟรมกำลังฟัง
          body = Text.rich(
              TextSpan(children: [
                TextSpan(text: text, style: big),
                if (live)
                  TextSpan(
                      text: text.isEmpty
                          ? (rec ? 'พูดได้เลย…' : 'กำลังถอดเสียง…')
                          : (rec ? ' พูดต่อได้…' : ' …'),
                      style: faint),
              ]),
              // คำเล่าในช่องไม่เกิน 3 บรรทัด (ผู้ใช้ 2026-11-27 "max 3 lines") แตะเพื่อดู/แก้ทั้งหมด
              maxLines: 3,
              overflow: TextOverflow.ellipsis);
        }
        // รอยเว้าค่อย ๆ ปิดตอนอัดเสียง (notchK 1 → 0 ตามการ์ด)
        final nw = notched ? _qCcNotchW * notchK : 0.0;
        final nh = notched ? _qCcNotchH * notchK : 0.0;
        final showPicked = text.isNotEmpty || _qCc.isNotEmpty || _qCcTray;
        final showField = text.isNotEmpty ||
            _qCcTyping ||
            live ||
            _qCc.isNotEmpty ||
            _qCcTray;
        // จัดวางใหม่แบบมีมิติ (ผู้ใช้ 2026-11-27 "ไม่มีมิติ เปลี่ยนการจัดวางการ์ดใหม่"):
        // ชั้น 1 ฉากหลังไล่เทาอ่อน + เฟืองโผล่ขึ้นจากหลังแผง · ชั้น 2 ป้าย + หัวข้อซ้าย
        // ชั้น 3 แผงขาวยกลอยทับขอบล่างฉาก (คำเล่าจริง สติกเกอร์ ปุ่มพูด/พิมพ์)
        // ชั้น 4 ฟองเสียงลอยอยู่หน้าแผง (ฟองล่างล้ำขอบแผงลงมา = มีความลึก)
        const stageH = 180.0, panelTop = stageH - 34.0;
        // วนตลอด รวมตอนมีคำเล่าแล้ว (ผู้ใช้ 2026-11-27 "motion loop ของรูป hero มันหายไปตอนเป็น state นี้")
        // กำลังฟังจริง = ฟองขยับตามเสียงไมค์แทน (listening)
        final play = !live;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          child: LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth;
            // การ์ดแคบ (แผงขวาของ workflow ~350): ภาพเล็กลง หัวข้อเล็กลงอยู่ซ้ายภาพไม่ทับกัน
            // ซ่อนคำอธิบาย (ไม่งั้นตัดลงไปทับปุ่มในรอยเว้า) · การ์ดกว้าง = เหมือนเดิม
            final narrow = w < 460.0;
            // การ์ดกว้างมีแถบผู้ซักประวัติสองบรรทัดใต้คำอธิบาย
            final emptyH = stageH + (narrow ? 16.0 : 34.0);
            final gearD = narrow ? 112.0 : 150.0;
            // ชิดขวา ใหญ่ขึ้น ล้นขอบบน (ผู้ใช้ "make it bigger" "move right")
            final gx = w - gearD - 24.0, gy = 62.0 - gearD / 2;
            return Stack(clipBehavior: Clip.none, children: [
              // ฉากหลัง: ไล่ขาว→ม่วงอ่อน + แสงนวลหลังเฟือง
              // ตัดเฉพาะพื้นฉากตามรูปแฟ้ม (แท็บ + รอยเว้า) แล้ววาดเส้นขอบแฟ้มทับ · ภาพ hero ไม่ถูกตัด
              Positioned.fill(
                child: CustomPaint(
                  foregroundPainter: (tab == null || _qCardNarrow)
                      ? null
                      : _QFolderTabEdge(tab, bw: nw, bh: nh),
                  child: ClipPath(
                    clipper: tab == null
                        ? null
                        : _QFolderTabClip(tab, bw: nw, bh: nh),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(
                              ((gx + gearD / 2) / w) * 2.0 - 1.0, 0.25),
                          radius: 1.1,
                          colors: const [Color(0xFFEEF3FE), Color(0xFFFFFFFF)],
                        ),
                      ),
                      // ก้อนสีนุ่มหลังดาว ให้กระจกมีอะไรหักเห (liquid glass)
                      child: CustomPaint(
                          painter: _QGlassBackdrop(Offset(gx, gy), gearD)),
                    ),
                  ),
                ),
              ),
              // ดาว อุโมงค์ เงา = ส่วนนิ่ง: ขึ้นเสร็จแล้วถ่ายเป็นภาพครั้งเดียว (_QStaticSnap) เผื่อขอบ 40
              Positioned(
                left: gx - 40.0,
                top: gy - 40.0,
                width: gearD + 80.0,
                height: gearD + 80.0,
                child: _QStaticSnap(
                  readyAfter: const Duration(
                      milliseconds: _qAppearDelayMs + 1100 + 150),
                  child: Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: Stack(fit: StackFit.expand, children: [
                      _QVoiceGear(layer: 0, play: play, listening: rec),
                      _QVoiceGear(layer: 1, play: play, listening: rec),
                      _QVoiceGear(layer: 3, play: play, listening: rec),
                    ]),
                  ),
                ),
              ),
              // ป้ายอยู่ในแท็บแฟ้ม (18, 12) · หัวข้อชิดบนใต้แท็บ (28, 56) แบบการ์ดแฟ้มอื่นของหน้า
              Positioned(left: 18.0, top: 12.0, child: tag),
              Positioned(
                left: 28.0,
                top: 56.0,
                width: narrow ? math.max(120.0, gx - 32.0) : w * 0.46,
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                          // แคบ = ตัดบรรทัดตามวลี (ไม่ให้ตัดกลางคำ "อาการ|สำคัญ")
                          child: Text(
                              narrow
                                  ? 'ลงบันทึก\nอาการสำคัญ'
                                  : 'ลงบันทึกอาการสำคัญ',
                              style: _t(narrow ? 22.0 : 26.0,
                                  color: Colors.black,
                                  weight: FontWeight.w700,
                                  height: 1.2)),
                        ),
                        if (critBadge != null) ...[
                          const SizedBox(width: 10.0),
                          critBadge,
                        ],
                      ]),
                      if (!narrow) ...[
                        const SizedBox(height: 8.0),
                        Text(
                            '${ErAi.can(ErAiPart.voice) ? 'พูดหรือ' : ''}พิมพ์ตามที่ผู้ป่วยเล่า '
                            '${ErAi.can(ErAiPart.suggest) ? 'AI เลือกอาการให้' : 'ระบบเลือกอาการที่ตรงคำให้'}',
                            style: _t(14.0,
                                color: _ink2, weight: FontWeight.w500)),
                      ],
                    ]),
              ),
              // แผงขาวยกลอยแบบช่องพิมพ์แชท (ผู้ใช้ 2026-11-27 "card height is too much"):
              // คำเล่าอยู่ซ้าย ปุ่มพิมพ์ + ปุ่มหลักอยู่ในรอยเว้าขวาล่าง (มุมเว้าร่วมศูนย์ ห่างเท่ากัน 12)
              // กำลังฟัง = คลื่นเสียงจริง + เวลาที่อัดใต้คำเล่า
              // ยังไม่มีคำเล่า = ไม่ต้องมีช่อง (ผู้ใช้ 2026-11-27 "ตอนก็ยังไม่ต้องมี field สิ") มีแค่ปุ่มในรอยเว้า
              // เริ่มพิมพ์/พูด/มีอาการที่เลือก = ช่องค่อย ๆ ขยายออกมา
              // ฟองเสียงกับประกาย AI = มีเฉพาะตอนเปิด AI
              if (ErAi.can(ErAiPart.voice))
                Positioned(
                  left: gx,
                  top: gy,
                  width: gearD,
                  height: gearD,
                  child: _QVoiceGear(
                      layer: 2,
                      play: play,
                      listening: rec,
                      floor: (showField
                              ? panelTop - (live ? 10.0 : 0.0)
                              : emptyH) -
                          gy),
                ),
              // การ์ดอัดเสียงขึ้นบังหัวข้อ (ผู้ใช้ 2026-11-27 "ให้มันขึ้นบัง headline ไปเลย") อยู่ชั้นบนสุดเหนือภาพ hero
              // ช่อง/การ์ดอัดเสียงเปลี่ยนแบบนุ่ม (ผู้ใช้ 2026-11-27 "appear bottom sheet ไม่ smooth เลย"):
              // ความสูงขยาย 320 ms พร้อมเนื้อหาจางเข้าและเลื่อนขึ้นเล็กน้อย · รอยเว้าปิด/เปิดจังหวะเดียวกัน
              AnimatedSize(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  reverseDuration: const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (cur, prev) => Stack(
                      alignment: Alignment.topCenter,
                      children: [...prev, if (cur != null) cur]),
                  transitionBuilder: (child, an) => FadeTransition(
                    opacity: an,
                    child: SlideTransition(
                      position: Tween(
                              begin: const Offset(0.0, 0.05), end: Offset.zero)
                          .animate(an),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(!showField
                        ? 0
                        : _qCcFix
                            ? 4
                            : (live ? 1 : (_qCcTyping ? 3 : 2))),
                    child: !showField
                        ? SizedBox(
                            width: double.infinity,
                            height: emptyH,
                            child: narrow
                                ? null
                                : Align(
                                    alignment: Alignment.bottomLeft,
                                    child: Padding(
                                      padding: EdgeInsets.fromLTRB(
                                          // ขอบแถบตรงกับหัวข้อ
                                          28.0,
                                          0.0,
                                          nw + 12.0,
                                          16.0),
                                      child: _qCcBy(),
                                    ),
                                  ),
                          )
                        : _qCcFix
                            ? _qCcFixSheet(rec, text, 60.0)
                            // โหมดพิมพ์ = การ์ดซ้อนบังหัวข้อแบบโหมดอัดเสียง (ผู้ใช้ 2026-11-27 เลือก "ทำแบบโหมดอัดเสียง")
                            : _qCcTyping
                                ? _qCcTypeCard(60.0)
                                : Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        12.0, panelTop, 12.0, 12.0),
                                    child: CustomPaint(
                                      painter: _QNotchPanelPaint(nw, nh),
                                      child: ConstrainedBox(
                                        // ป้าย AI มุมขวาบนต้องอยู่เหนือรอยเว้า: แผงสูงพอ (รอยเว้า 52 + ป้าย)
                                        constraints: BoxConstraints(
                                            minHeight: (_qCcAiBusy ||
                                                    _qCcFilledCount > 0)
                                                ? 104.0
                                                : 68.0),
                                        child: Stack(children: [
                                          Padding(
                                            padding: EdgeInsets.fromLTRB(
                                                22.0,
                                                20.0,
                                                notched ? nw + 6.0 : 20.0,
                                                16.0),
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  // แตะคำเล่า = กลับไปพิมพ์แก้
                                                  GestureDetector(
                                                    behavior:
                                                        HitTestBehavior.opaque,
                                                    onTap: () => setState(() =>
                                                        _qCcTyping = true),
                                                    child: _qCcWas != null
                                                        ? _qCcDiffText(
                                                            text, big)
                                                        : body,
                                                  ),
                                                  ..._qCcAfterFix(),
                                                  if (!narrow)
                                                    const SizedBox(
                                                        height: _qCcByH + 10.0),
                                                ]),
                                          ),
                                          if (!narrow)
                                            Positioned(
                                                left: 22.0,
                                                right: nw + 10.0,
                                                bottom: 14.0,
                                                child: _qCcBy()),
                                          // มุมขวาบนของช่อง: AI กรอกให้กี่ช่อง / กำลังกรอก (ผู้ใช้ 2026-11-27)
                                          Positioned(
                                            top: 14.0,
                                            right: 14.0,
                                            child: _qCcFillBadge(),
                                          ),
                                        ]),
                                      ),
                                    ),
                                  ),
                  ),
                ),
              ),
            ]);
          }),
        );
      },
    );
  }

  /// การ์ดอาการสำคัญแบบเดิม (ก่อนออกแบบ hero ใหม่ 2026-11-27) สำหรับแผง workflow ที่แคบ
  /// ผู้ใช้ 2026-12-01: "ในแผง workflow ใช้ design เก่า แยกได้" · หน้าคัดกรองส่งตรวจใช้ _qCcCard (hero)
  /// บนสุด = อาการจากจุดส่งตรวจ แล้วช่องพิมพ์อาการเพิ่มเติม
  /// ชิปข้อความแยกกลุ่ม วิกฤต (จุดแดงที่หัวกลุ่ม) กับ ทั่วไป · [fromTriage] = อาการจากจุดส่งตรวจ
  Widget _qCcCardClassic({String? fromTriage}) {
    final crit = _qCcOpts.where((o) => o.$2 && _qCc.contains(o.$1)).length;
    final typed = _regCtl('cc').text.trim();
    final tri = (fromTriage ?? '').isEmpty ? null : fromTriage!;
    Widget group(String title, List<Widget> chips, {bool dot = false}) {
      return Padding(
        padding: const EdgeInsets.only(top: 16.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (dot) ...[
              Container(
                  width: 8.0,
                  height: 8.0,
                  decoration:
                      BoxDecoration(color: _red, shape: BoxShape.circle)),
              const SizedBox(width: 6.0),
            ],
            Text(title, style: _t(12.5, color: _ink2, weight: FontWeight.w600)),
          ]),
          const SizedBox(height: 8.0),
          Wrap(spacing: 8.0, runSpacing: 8.0, children: chips),
        ]),
      );
    }

    void openTriage() {
      HapticFeedback.selectionClick();
      final i = _detailTabs.indexOf('การส่งตรวจ');
      // มือถือ: ขั้นตอนเต็มจอบังหน้าผู้ป่วย = พับเป็นแคปซูล (compact) แล้วไปหน้าการส่งตรวจ
      // (ผู้ใช้ 2026-12-17 "ต้องกดดูการส่งตรวจได้ และให้ compact this page" · แบบปุ่ม Re-Diag)
      if (_ptPhone) {
        _ptWfMini.value = true;
        _ptDetGo(i);
        setState(() {});
        return;
      }
      setState(() {
        FocusManager.instance.primaryFocus?.unfocus();
        _tabDir = _tabOrder(i) >= _tabOrder(_detailTab) ? 1 : -1;
        _detailTab = i;
        _markSeen(_caseP().hn, i);
      });
    }

    // อุบัติเหตุ: ถามต่อว่าเป็นอุบัติเหตุหมู่ไหม (MCI ใช้ขั้นตอนต่างออกไป)
    Widget mci() => Container(
          // มือถือ: การ์ดขาวแบบเดียวกับแถวอื่นของหน้า (พื้นหน้าเป็นเทาอยู่แล้ว)
          padding: _ptPhone
              ? const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 12.0)
              : const EdgeInsets.fromLTRB(12.0, 10.0, 10.0, 10.0),
          margin:
              _ptPhone ? EdgeInsets.zero : const EdgeInsets.only(bottom: 10.0),
          decoration: BoxDecoration(
            color: _qMci == true
                ? Color.alphaBlend(_red.withValues(alpha: 0.06), _panel)
                : _ptPhone
                    ? _panel
                    : _panelSoft,
            borderRadius: BorderRadius.circular(_ptPhone ? 16.0 : 12.0),
            border: Border.all(
                color: _qMci == true
                    ? _red.withValues(alpha: 0.4)
                    : _red.withValues(alpha: 0.0)),
          ),
          child: Row(children: [
            Icon(Icons.groups_rounded,
                size: 18.0, color: _qMci == true ? _red : _ink2),
            const SizedBox(width: 8.0),
            Expanded(
              child: Text('เป็นอุบัติเหตุหมู่ (MCI) ไหม',
                  style: _t(_ptPhone ? 14.5 : 12.5,
                      color: _inkTitle, weight: FontWeight.w600)),
            ),
            for (final (l, v) in const [('ไม่ใช่', false), ('ใช่', true)])
              Padding(
                padding: const EdgeInsets.only(left: 6.0),
                child: _Press(
                    radius: 100.0,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _qMci = v);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: EdgeInsets.symmetric(
                            horizontal: 14.0, vertical: _ptPhone ? 10.0 : 6.0),
                        decoration: BoxDecoration(
                          color: _qMci == v ? (v ? _red : _blue) : _panel,
                          borderRadius: BorderRadius.circular(100.0),
                          border: Border.all(
                              color: _qMci == v ? (v ? _red : _blue) : _line),
                        ),
                        child: Text(l,
                            style: _t(12.0,
                                color: _qMci == v ? Colors.white : _ink2,
                                weight: FontWeight.w600)),
                      ),
                    )),
              ),
          ]),
        );

    // มือถือ (hero = หัวหน้า · _qFlat): หัวข้อบนพื้นหน้า + การ์ดขาวใบเดียวต่อส่วน (mobile principle)
    // (ผู้ใช้ 2026-12-17 "การจัดวางไม่เหมาะกับ mobile เลย")
    if (_ptPhone && _qFlat) {
      // อาการที่พบ = หยิบจากคำเล่าเอง (ผู้ใช้ 2026-12-17 "เอาให้แอปฉลาด ... ไปหยิบและวิเคราะห์จากการซักประวัติด้านบน")
      // กฎคำชุดเดียวกับหน้าคัดกรอง (_qCcRulePicks · knowledge ข้อ 78) เฉพาะอาการ ไม่แตะประเภทผู้ป่วย/สัญญาณชีพ
      // ที่ระบบเลือก = ✦ · ผู้ใช้เอาออกแล้วไม่เลือกกลับซ้ำ (_qCcNo)
      // ทุกครั้งที่สร้างหน้า: อาการที่คำเล่าบอกแต่ยังไม่อยู่ในรายการ = เติมให้ (เว้นที่ผู้ใช้เอาออกเอง _qCcNo)
      // ไม่จำว่าเคยวิเคราะห์ข้อความนี้แล้ว: รายการถูกล้าง (เปิดขั้นใหม่) ก็เติมกลับได้
      final src = [tri ?? '', typed].join(' ').trim();
      if (src != _qCcHxSrc) _qCcHxSrc = src;
      final miss = src.isEmpty
          ? const <String>[]
          : [
              for (final p in _qCcRulePicks(src))
                if (p.startsWith('cc:') &&
                    !_qCcNo.contains(p) &&
                    !_qCc.contains(p.substring(3)))
                  p
            ];
      if (miss.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            for (final p in miss) {
              if (_qCc.add(p.substring(3))) _qCcAuto.add(p);
            }
          });
        });
      }
      Widget head(String t, {bool dot = false, Widget? trail}) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(children: [
              if (dot) ...[
                Container(
                    width: 8.0,
                    height: 8.0,
                    decoration:
                        BoxDecoration(color: _red, shape: BoxShape.circle)),
                const SizedBox(width: 6.0),
              ],
              Expanded(child: Text(t, style: _t(14.0, color: _ink))),
              if (trail != null) trail,
            ]),
          );
      Widget box(Widget child) => Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: child,
          );
      void editTyped() => _ftEditCtl(context, _regCtl('cc'),
          title: 'อาการเพิ่มเติม',
          hint: 'พิมพ์อาการที่ไม่มีในรายการ',
          then: (_) => setState(() {}));
      // ปุ่มคัดลอกวางทับกลางเส้นคั่น (ภายในการ์ดเดียว)
      final copyBtn = _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _regCtl('cc').text = tri ?? '');
          },
          child: Container(
            height: 36.0,
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(100.0),
              border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.arrow_downward_rounded,
                  size: 16.0, color: _blue),
              const SizedBox(width: 6.0),
              Text('คัดลอกมาแก้ไข', style: _t(13.0, color: _blue)),
            ]),
          ),
        ),
      );
      final typedRow = _Press(
        radius: 12.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: editTyped,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('อาการเพิ่มเติม (ถ้ามี)',
                        style: _t(12.5, color: _ink3)),
                    const SizedBox(height: 4.0),
                    Text(typed.isEmpty ? 'พิมพ์อาการที่ไม่มีในรายการ' : typed,
                        style:
                            _t(14.0, color: typed.isEmpty ? _ink3 : _inkTitle)
                                .copyWith(height: 1.45)),
                  ]),
            ),
            const SizedBox(width: 8.0),
            const Padding(
              padding: EdgeInsets.only(top: 18.0),
              child: Icon(Icons.edit_outlined, size: 18.0, color: _ink3),
            ),
          ]),
        ),
      );
      // อาการเป็นแถวในการ์ดขาวใบเดียว คั่นเส้น (ผู้ใช้ 2026-12-17 เลือก "แถวรายการในการ์ดเดียว")
      // แถว = ไอคอนสองโทน (ชุด _qCcIcons สไตล์เมนูใบรับรองแพทย์) + ชื่อ + ช่องติ๊กขวา
      // เลือก = ติ๊กทึบ (วิกฤต = แดง เพราะผิดปกติ · ทั่วไป = กรมท่า) · ✦ = ระบบเลือกจากคำเล่า
      Widget grid(bool crit, [VoidCallback? also]) {
        final opts = [
          for (final o in _qCcOpts)
            if (o.$2 == crit) o.$1
        ];
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: Column(children: [
            for (final (i, l) in opts.indexed) ...[
              if (i > 0)
                const Divider(height: 0.5, thickness: 0.5, color: _line),
              Builder(builder: (context) {
                final on = _qCc.contains(l);
                // เลือกแล้วสีเดียว กรมท่า ไม่แดง (ผู้ใช้ 2026-12-17 "เลือกแล้วไม่ต้องแดง") · วิกฤตบอกที่จุดแดงหัวกลุ่ม
                final c = _blue;
                final auto = _qCcAuto.contains('cc:$l');
                return InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (on) {
                        _qCc.remove(l);
                        _qCcForget('cc:$l');
                      } else {
                        _qCc.add(l);
                      }
                    });
                    also?.call();
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56.0),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 8.0),
                      child: Row(children: [
                        // ไอคอนเส้นอย่างเดียว ไม่มีวงกลมรอง (ผู้ใช้ 2026-12-17 "ไม่เอาวงกลม") · เลือกแล้ว = สีเดียวกับติ๊ก
                        SizedBox.square(
                          dimension: 28.0,
                          child: _SolarIcon(_qCcSolar[l] ?? 'sol-cc-pill',
                              size: 26.0, stroke: 1.6, color: on ? c : _blue),
                        ),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: Text(l,
                              style: _t(15.0, color: on ? c : _inkTitle)),
                        ),
                        // checkbox มุมมน + micro-interaction (ผู้ใช้ 2026-12-17 "add rounded checkbox more and micro interaction")
                        _QCheck(on: on, color: c, auto: auto),
                      ]),
                    ),
                  ),
                );
              }),
            ],
          ]),
        );
      }

      // แผ่นล่างเลือกอาการ: หัว "อาการที่พบ" + × · วิกฤต / ทั่วไป เป็นแถวในการ์ดขาว · แตะ = เลือก/เอาออกทันที
      void pickSheet() {
        HapticFeedback.selectionClick();
        _placedSheet<void>(
          context: context,
          isScrollControlled: true,
          cardColor: _phBg,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setS) => ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(ctx).height * 0.85),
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
                                Text('อาการที่พบ',
                                    style: _t(20.0, color: _inkTitle)),
                                Text('ไม่บังคับ เลือกได้หลายอาการ',
                                    style: _t(13.0, color: _ink3)),
                              ]),
                        ),
                        IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon:
                                const Icon(Icons.close_rounded, color: _ink2)),
                      ]),
                    ),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        padding:
                            const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
                        children: [
                          head('วิกฤต', dot: true),
                          grid(true, () => setS(() {})),
                          const SizedBox(height: 16.0),
                          head('ทั่วไป'),
                          grid(false, () => setS(() {})),
                        ],
                      ),
                    ),
                    // ปุ่มหลักท้ายแผ่น (ผู้ใช้ 2026-12-17 "ต้องมี action button ด้านล่าง bottomsheet")
                    Padding(
                      padding: EdgeInsets.fromLTRB(16.0, 8.0, 16.0,
                          16.0 + MediaQuery.paddingOf(ctx).bottom),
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
                          child: Text(
                              _qCc.isEmpty
                                  ? 'ไม่มีอาการตามรายการ'
                                  : 'ยืนยัน ${_qCc.length} อาการ',
                              style: _t(15.0, color: Colors.white)),
                        ),
                      ),
                    ),
                  ]),
            ),
          ),
        );
      }

      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // จากจุดส่งตรวจ + อาการเพิ่มเติม = การ์ดเดียว คั่นด้วยเส้นที่มีปุ่มคัดลอกกลางเส้น
        // (ผู้ใช้ 2026-12-17 "merge ให้มันเป็นการ์ดเดียวกันที่คั่นด้วยปุ่มนี้")
        head(tri != null ? 'จากจุดส่งตรวจ' : 'อาการเพิ่มเติม',
            trail: tri == null
                ? null
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: openTriage,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('ดูการส่งตรวจ', style: _t(13.0, color: _blue)),
                      const Icon(Icons.chevron_right_rounded,
                          size: 18.0, color: _blue),
                    ]),
                  )),
        box(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (tri != null) ...[
            Text(tri, style: _t(14.0, color: _inkTitle).copyWith(height: 1.45)),
            SizedBox(
              height: 56.0,
              child: Stack(alignment: Alignment.center, children: [
                Container(height: 0.5, color: _line),
                Container(
                  color: _panel,
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: copyBtn,
                ),
              ]),
            ),
          ],
          typedRow,
        ])),
        const SizedBox(height: 16.0),
        // อาการที่พบ ไม่บังคับ (ผู้ใช้ 2026-12-17 "ไม่ได้จำเป็นต้องเลือก ... inform ก่อนแล้วกดเพื่อเปิดเมนู"):
        // แถวเดียวบอกว่าไม่บังคับ + สรุปที่เลือก · แตะ = แผ่นล่างรายการ วิกฤต / ทั่วไป
        head('อาการที่พบ (ถ้ามี)'),
        _Press(
          radius: 16.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: pickSheet,
            child: box(Row(children: [
              _McGIcon(Icons.checklist_rounded, size: 36.0, navy: true),
              const SizedBox(width: 12.0),
              Expanded(
                child: _qCc.isEmpty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Text('เลือกจากรายการอาการ',
                                style: _t(15.0, color: _inkTitle)),
                            const SizedBox(height: 2.0),
                            Text('ไม่บังคับ เลือกเมื่อมีอาการตรงกับรายการ',
                                style: _t(12.5, color: _ink3)),
                          ])
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Row(children: [
                              if (_qCc
                                  .any((l) => _qCcAuto.contains('cc:$l'))) ...[
                                const Icon(Icons.auto_awesome_rounded,
                                    size: 14.0, color: _blue),
                                const SizedBox(width: 4.0),
                              ],
                              Flexible(
                                child: Text(
                                    _qCc.any((l) => _qCcAuto.contains('cc:$l'))
                                        ? 'หยิบจากคำเล่า ${_qCc.length} อาการ แตะเพื่อแก้'
                                        : 'เลือกแล้ว ${_qCc.length} อาการ',
                                    style: _t(12.5, color: _ink3)),
                              ),
                            ]),
                            const SizedBox(height: 2.0),
                            // สรุปที่เลือก สีเดียว ไม่แดง (ผู้ใช้ 2026-12-17 "เลือกแล้วไม่ต้องแดง")
                            Text(_qCc.join(', '),
                                style: _t(15.0, color: _inkTitle)
                                    .copyWith(height: 1.4)),
                          ]),
              ),
              const SizedBox(width: 8.0),
              const Icon(Icons.chevron_right_rounded, size: 22.0, color: _ink3),
            ])),
          ),
        ),
        if (_qCc.contains('อุบัติเหตุรุนแรง')) ...[
          const SizedBox(height: 8.0),
          mci(),
        ],
      ]);
    }

    return _qCard(
      'อาการสำคัญ',
      sum: [..._qCc, typed].where((x) => x.isNotEmpty).join(', '),
      done: _qCc.isNotEmpty || typed.isNotEmpty,
      // คำอธิบายบอกว่าต้องทำอะไรในการ์ดนี้ (ไม่แทนด้วยจำนวนที่เลือก ชิปบอกอยู่แล้ว)
      count: tri != null ? 'ทบทวนอาการจากจุดส่งตรวจ' : null,
      // ซักประวัติ: ปุ่มเปิดแท็บการส่งตรวจ ขวามือหัวการ์ด
      action: tri == null
          ? null
          : TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: _blue,
                // ปุ่มรองแบบ tonal: พื้นฟ้าอ่อน สูง 40 มุม 10
                backgroundColor: const Color(0xFFE2EAF8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.0)),
                visualDensity: VisualDensity.compact,
                minimumSize: const Size(0.0, 40.0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 14.0),
              ),
              onPressed: openTriage,
              icon: const Icon(Icons.open_in_new_rounded, size: 16.0),
              label: Text('ดูการส่งตรวจ',
                  style: _t(12.5, color: _blue, weight: FontWeight.w600)),
            ),
      trailing: crit > 0
          ? Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
              decoration: BoxDecoration(
                color: _red,
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Text('วิกฤต $crit',
                  style:
                      _t(10.5, color: Colors.white, weight: FontWeight.w700)),
            )
          : null,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // อาการจากจุดส่งตรวจ: ข้อความอ้างอิงให้ทวน (มักเป็นประโยคยาว ไม่ใช่ชิป)
          if (tri != null)
            Container(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.fromLTRB(14.0, 10.0, 14.0, 12.0),
              decoration: BoxDecoration(
                color: _panelSoft,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('จากจุดส่งตรวจ',
                        style: _t(12.0, color: _ink2, weight: FontWeight.w600)),
                    const SizedBox(height: 4.0),
                    Text(tri,
                        style: _t(13.0,
                            color: _inkTitle,
                            weight: FontWeight.w500,
                            height: 1.45)),
                  ]),
            ),
          // เส้นคั่นระหว่างอาการจากจุดส่งตรวจกับช่องพิมพ์ ปุ่ม "คัดลอกมาแก้ไข" วางทับกลางเส้น
          // กดแล้วคัดข้อความจากจุดส่งตรวจลงช่องอาการเพิ่มเติม (แก้ต่อได้)
          if (tri != null)
            SizedBox(
              height: 56.0,
              child: Stack(alignment: Alignment.center, children: [
                Container(height: 1.0, color: const Color(0xFFE3E8F2)),
                Container(
                  color: _panel,
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _blue,
                      backgroundColor: _panel,
                      side: const BorderSide(
                          color: Color(0xFFDADCE0), width: 0.5),
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0.0, 36.0),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 14.0),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _regCtl('cc').text = tri);
                    },
                    icon: const Icon(Icons.arrow_downward_rounded, size: 16.0),
                    label: Text('คัดลอกมาแก้ไข',
                        style: _t(12.5, color: _blue, weight: FontWeight.w600)),
                  ),
                ),
              ]),
            ),
          // พิมพ์อาการที่ไม่มีในรายการ (ช่องข้อความธรรมดา ไม่กรองชิป)
          TextField(
            controller: _regCtl('cc'),
            readOnly: true,
            showCursor: false,
            onTap: () => _ftEditCtl(context, _regCtl('cc'),
                title: 'อาการเพิ่มเติม',
                hint: 'พิมพ์อาการที่ไม่มีในรายการ',
                then: (_) => setState(() {})),
            // ข้อความยาว (เติมจากจุดส่งตรวจ) ขยายได้ถึง 5 บรรทัด
            minLines: 1,
            maxLines: 5,
            maxLength: 200,
            onChanged: (_) => setState(() {}),
            style: _t(15.0, color: _inkTitle, weight: FontWeight.w500),
            decoration: _qFloat('อาการเพิ่มเติม (ถ้ามี)').copyWith(
              counterText: '',
              // ไอคอนดินสอเล็กกว่าไอคอนช่องทั่วไป (16) ชิดข้อความ ห่าง 8
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 14.0, right: 8.0),
                child: Icon(Icons.edit_outlined, size: 16.0, color: _ink3),
              ),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 0.0, minHeight: 0.0),
              contentPadding: const EdgeInsets.fromLTRB(0.0, 18.0, 16.0, 18.0),
            ),
          ),
          group(
              'วิกฤต',
              [
                for (final o in _qCcOpts)
                  if (o.$2) _qCcTile(o.$1, true)
              ],
              dot: true),
          group('ทั่วไป', [
            for (final o in _qCcOpts)
              if (!o.$2) _qCcTile(o.$1, false)
          ]),
          const SizedBox(height: 12.0),
          // อุบัติเหตุ: ถามต่อว่าเป็นอุบัติเหตุหมู่ไหม (MCI ใช้ขั้นตอนต่างออกไป)
          if (_qCc.contains('อุบัติเหตุรุนแรง')) mci(),
        ],
      ),
    );
  }

  Widget _qCcCard({String? fromTriage}) {
    final crit = _qCcOpts.where((o) => o.$2 && _qCc.contains(o.$1)).length;
    final tri = (fromTriage ?? '').isEmpty ? null : fromTriage!;
    final act = tri == null
        ? null
        : TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: _blue,
              // ปุ่มรองแบบ tonal: พื้นฟ้าอ่อน สูง 40 มุม 10
              backgroundColor: const Color(0xFFE2EAF8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0)),
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0.0, 40.0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 14.0),
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              final i = _detailTabs.indexOf('การส่งตรวจ');
              setState(() {
                FocusManager.instance.primaryFocus?.unfocus();
                _tabDir = _tabOrder(i) >= _tabOrder(_detailTab) ? 1 : -1;
                _detailTab = i;
                _markSeen(_caseP().hn, i);
              });
            },
            icon: const Icon(Icons.open_in_new_rounded, size: 16.0),
            label: Text('ดูการส่งตรวจ',
                style: _t(12.5, color: _blue, weight: FontWeight.w600)),
          );
    // การ์ดเดียว (ผู้ใช้ 2026-11-27 "เอาเป็นการ์ดเดียวสิ ไม่ต้องมีการ์ดนอกอาการสำคัญ"):
    // banner = หัวการ์ดอาการสำคัญเอง · ใต้ banner = สติกเกอร์อาการ คำถาม MCI · อาการจากจุดส่งตรวจอยู่บนสุด
    // หัวการ์ดแบบแฟ้ม (ผู้ใช้ 2026-11-27 "ทำหัวการ์ดเป็น Folder style"): ใช้แฟ้มเดียวกับการ์ดอื่นของหน้า
    // แท็บซ้ายพอดีป้าย (กว้างตามป้ายที่ยาวสุดของทุกสถานะ ไม่กระดิกตอนเริ่ม/หยุดฟัง) ไหล่โค้งลงไปทางขวา
    final tab = 14.0 +
        [for (final l in _qCcTagLabels) _qTagW(l)].reduce(math.max) +
        12.0 +
        6.0;
    // ปุ่มหลัก "บันทึกด้วยเสียงพูด" ในรอยเว้ามุมขวาล่าง (ผู้ใช้ 2026-11-27 "ทำปุ่มบันทึกด้วยเสียงเป็นปุ่ม มุมเว้าขวาล่าง")
    // แบบปุ่ม "เปิดเคสผู้ป่วยรายนี้": รอยเว้าสูง 52 = ปุ่ม 44 + ระยะห่าง 8 · กว้างตามข้อความที่ยาวสุด + 8
    final nw = _qCcNotchW;
    final sp0 = _qCcSp;
    return AnimatedBuilder(
      animation: sp0 ?? const AlwaysStoppedAnimation(0),
      builder: (context, _) {
        final st0 = sp0?.state ?? ErSpeechState.idle;
        final live0 = _qCcFix ||
            st0 == ErSpeechState.listening ||
            st0 == ErSpeechState.processing ||
            st0 == ErSpeechState.permission;
        // อัดเสียง = รอยเว้าค่อย ๆ ปิด ปุ่มในรอยเว้าจางหาย (ปุ่มหยุดอยู่ในแผ่นล่างแทน)
        return TweenAnimationBuilder<double>(
          tween: Tween(end: live0 ? 0.0 : 1.0),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          builder: (context, k, _) => Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            // ไม่ตัดเนื้อหาตามรูปแฟ้ม: ภาพ hero ล้นขอบบนของการ์ดได้ (ผู้ใช้ 2026-11-27 "allow overflow top")
            child: Stack(clipBehavior: Clip.none, children: [
              CustomPaint(
                painter: _QFolderFill(tab, nw * k, _qCcNotchH * k,
                    edge: !_qCardNarrow),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (tri != null)
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(22.0, 18.0, 22.0, 0.0),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (act != null)
                                  Align(
                                      alignment: Alignment.centerRight,
                                      child: act),
                                const SizedBox(height: 8.0),
                                // อาการจากจุดส่งตรวจ: ข้อความอ้างอิงให้ทวน (มักเป็นประโยคยาว ไม่ใช่ชิป)
                                if (tri != null)
                                  Container(
                                    margin: EdgeInsets.zero,
                                    padding: const EdgeInsets.fromLTRB(
                                        14.0, 10.0, 14.0, 12.0),
                                    decoration: BoxDecoration(
                                      color: _panelSoft,
                                      borderRadius: BorderRadius.circular(8.0),
                                    ),
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('จากจุดส่งตรวจ',
                                              style: _t(12.0,
                                                  color: _ink2,
                                                  weight: FontWeight.w600)),
                                          const SizedBox(height: 4.0),
                                          Text(tri,
                                              style: _t(13.0,
                                                  color: _inkTitle,
                                                  weight: FontWeight.w500,
                                                  height: 1.45)),
                                        ]),
                                  ),
                                // เส้นคั่นระหว่างอาการจากจุดส่งตรวจกับช่องพิมพ์ ปุ่ม "คัดลอกมาแก้ไข" วางทับกลางเส้น
                                // กดแล้วคัดข้อความจากจุดส่งตรวจลงช่องอาการเพิ่มเติม (แก้ต่อได้)
                                if (tri != null)
                                  SizedBox(
                                    height: 56.0,
                                    child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Container(
                                              height: 1.0,
                                              color: const Color(0xFFE3E8F2)),
                                          Container(
                                            color: _panel,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8.0),
                                            child: OutlinedButton.icon(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: _blue,
                                                backgroundColor: _panel,
                                                side: const BorderSide(
                                                    color: Color(0xFFDADCE0),
                                                    width: 0.5),
                                                shape: const StadiumBorder(),
                                                minimumSize:
                                                    const Size(0.0, 36.0),
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 14.0),
                                              ),
                                              onPressed: () {
                                                HapticFeedback.selectionClick();
                                                setState(() =>
                                                    _regCtl('cc').text = tri);
                                              },
                                              icon: const Icon(
                                                  Icons.arrow_downward_rounded,
                                                  size: 16.0),
                                              label: Text('คัดลอกมาแก้ไข',
                                                  style: _t(12.5,
                                                      color: _blue,
                                                      weight: FontWeight.w600)),
                                            ),
                                          ),
                                        ]),
                                  ),
                              ]),
                        ),
                      _qCcNote(crit,
                          notched: true,
                          tab: tri == null ? tab : null,
                          notchK: k),
                      // คำถาม MCI เอาออกจากการ์ดอาการสำคัญ (ผู้ใช้ 2026-11-27 "เอาออก") · โหมดอุบัติเหตุหมู่เปิดจากการ์ด MCI ของหน้าแรก
                    ]),
              ),
              Positioned(
                right: 0.0,
                bottom: 0.0,
                width: nw,
                height: _qCcNotchH,
                child: IgnorePointer(
                  ignoring: k < 0.5,
                  child: Opacity(
                    opacity: _qc((k - 0.4) / 0.6),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8.0, 8.0, 0.0, 0.0),
                      // โหมดพิมพ์ = ปุ่ม "บันทึก" ในรอยเว้า (ผู้ใช้ 2026-11-27 "ปุ่มเสร็จเปลี่ยนเป็น บันทึก และเอาเว้า")
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: _qCcTyping
                            ? KeyedSubtree(
                                key: const ValueKey('save'),
                                child: _qCcSaveBtn())
                            : Row(key: const ValueKey('idle'), children: [
                                if (ErAi.can(ErAiPart.voice)) ...[
                                  _qCcKb(),
                                  const SizedBox(width: 8.0),
                                  // มีคำเล่าแล้ว = ปุ่มเดียว พูดเพิ่มหรือแก้ก็ได้ แอปแยกเอง
                                  Expanded(
                                      child:
                                          _regCtl('cc').text.trim().isNotEmpty
                                              ? _qCcPill('พูดเพิ่มหรือแก้',
                                                  Icons.mic_rounded,
                                                  solid: true,
                                                  height: 44.0,
                                                  onTap: _qCcFixStart)
                                              : _qCcCta()),
                                ] else
                                  Expanded(child: _qCcTypeCta()),
                              ]),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  /// ความกว้างรอยเว้าปุ่มหลักการ์ดอาการสำคัญ: ข้อความที่ยาวสุดของทุกสถานะ + ไอคอน 22 + 8 + ขอบใน 44 + ระยะห่าง 8
  double get _qCcNotchW =>
      [
        for (final l in const [
          'บันทึกด้วยเสียงพูด',
          'หยุดและบันทึก',
          'กำลังถอดเสียง…'
        ])
          (TextPainter(
                  text: TextSpan(
                      text: l, style: _t(14.0, weight: FontWeight.w700)),
                  textDirection: TextDirection.ltr,
                  maxLines: 1)
                ..layout())
              .width
      ].reduce(math.max) +
      22.0 +
      8.0 +
      44.0 +
      8.0 +
      // ปุ่มพิมพ์วงกลม 44 + ระยะห่าง 8 (อยู่ในรอยเว้าข้างปุ่มหลัก)
      44.0 +
      8.0;

  /// การ์ดพิมพ์คำเล่า (ผู้ใช้ 2026-11-27 เลือก "ทำแบบโหมดอัดเสียง"): การ์ดซ้อนบังหัวข้อ แบบเดียวกับการ์ดอัดเสียง
  /// ป้ายไอคอนคีย์บอร์ด "พิมพ์คำเล่า" + ตัวนับ · ช่องพิมพ์ตัวใหญ่หลายบรรทัด · อาการที่ระบบเลือกให้ · ปุ่มหลัก "เสร็จ"
  Widget _qCcTypeCard(double top) {
    // ขนาดเดียวกับคำเล่าในแผง (สลับพิมพ์ ↔ แผง ตัวหนังสือไม่กระโดด)
    final big =
        _t(16.0, color: _inkTitle, weight: FontWeight.w500, height: 1.5);
    final n = _regCtl('cc').text.characters.length;
    final nw = _qCcNotchW;
    return LayoutBuilder(builder: (context, box) {
      final slim = box.maxWidth < 460.0;
      return Padding(
        padding: EdgeInsets.fromLTRB(8.0, top - 10.0, 8.0, 8.0),
        // การ์ดซ้อนเว้ามุมขวาล่างร่วมศูนย์กับรอยเว้าของการ์ด (ปุ่ม "บันทึก" อยู่ในรอยเว้า)
        child: CustomPaint(
          painter: _QNotchNestPaint(nw, _qCcNotchH),
          child: Stack(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 18.0, 20.0, 0.0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      const _QDuoIcon(Icons.keyboard_alt_rounded, size: 20.0),
                      const SizedBox(width: 8.0),
                      Text('พิมพ์คำเล่า',
                          style:
                              _t(14.0, color: _blue, weight: FontWeight.w600)),
                      const Spacer(),
                      // กดบันทึกแล้ว: loading เริ่มที่นี่ ตำแหน่งเดียวกับป้ายบนแผงคำเล่า (ปิดการ์ดแล้วกลายเป็น ✓ ที่เดิม)
                      if (_qCcSaving)
                        _qCcFillBadge()
                      else
                        Text('$n/300 ตัวอักษร',
                            style: _num(13.0,
                                color: _ink3, weight: FontWeight.w500)),
                    ]),
                    const SizedBox(height: 12.0),
                    TextField(
                      controller: _regCtl('cc'),
                      autofocus: true,
                      readOnly: _qCcSaving,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 300,
                      // เล่าอาการ = เลือกประเภทผู้ป่วย/อาการ/คะแนนปวดให้ (knowledge ข้อ 78)
                      onChanged: (_) => _qCcChanged(),
                      style: big,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        counterText: '',
                        hintText:
                            'พิมพ์คำเล่าอาการ เช่น ขี่มอเตอร์ไซค์ล้ม แผลที่ขา ปวด 7/10',
                        hintMaxLines: 2,
                        hintStyle: big.copyWith(
                            color: Colors.black.withValues(alpha: 0.25)),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    // มุมซ้ายล่าง = แถบผู้ซักประวัติ (พยาบาลมักพิมพ์ชื่อตัวเองต่อท้ายคำเล่า) · แคบ = ไม่มีแถบ
                    SizedBox(height: slim ? 36.0 : _qCcByH + 14.0),
                  ]),
            ),
            if (!slim)
              Positioned(
                  left: 20.0, right: nw + 10.0, bottom: 14.0, child: _qCcBy()),
          ]),
        ),
      );
    });
  }

  /// แถบมุมซ้ายล่างของการ์ด: ระบบบันทึกชื่อผู้ซักประวัติตามบัญชีที่เข้าใช้งาน
  /// (ผู้ใช้ 2026-12-25: พยาบาลพิมพ์ชื่อตัวเองในคำเล่าตามความเคยชิน · "simple and clear banner" ข้อความตามที่ผู้ใช้กำหนด)
  /// ชื่อลงข้อมูลคัดกรองจริงตอนบันทึก ([ErAdded.by])
  /// บรรทัดบน = ชื่อบัญชี · บรรทัดล่าง = หน้าที่ในงานนี้
  Widget _qCcBy() {
    final name = ErSession.instance.user?.name.replaceFirst('. ', '.');
    // กว้างเท่าเนื้อหา ชิดซ้าย
    return Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1.0,
      child: Container(
        height: _qCcByH,
        padding: const EdgeInsets.fromLTRB(14.0, 0.0, 20.0, 0.0),
        decoration: BoxDecoration(
          color: const Color(0xFFE8EFFC),
          borderRadius: BorderRadius.circular(10.0),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const CustomPaint(size: Size(46.7, 32.0), painter: _QAutoUserIcon()),
          const SizedBox(width: 12.0),
          Flexible(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name ?? 'ระบบจะบันทึกชื่อผู้ใช้อัตโนมัติ',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(15.0,
                          color: _inkTitle,
                          weight: FontWeight.w700,
                          height: 1.35)),
                  if (name != null)
                    Text('ผู้ซักประวัติ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(13.0,
                            color: _ink2,
                            weight: FontWeight.w500,
                            height: 1.4)),
                ]),
          ),
        ]),
      ),
    );
  }

  /// คำเล่าที่เพิ่งพูดแก้: เพิ่ม = เขียวลอยขึ้น · แก้ = ขีดฆ่าแล้วคำใหม่มาแทน · ลบ = แดง ([ErTextDiff])
  Widget _qCcDiffText(String text, TextStyle style) => ErTextDiff(
        key: ValueKey('ccfix$_qCcWasN'),
        before: _qCcWas ?? text,
        after: text,
        style: style,
        onDone: () {
          if (mounted) setState(() => _qCcWas = null);
        },
      );

  /// ใต้คำเล่าหลังออกจากโหมดพูดแก้: ย้อนการแก้ · เหตุที่เปิดไมค์ไม่ได้
  List<Widget> _qCcAfterFix() => [
        if (_qCcFixMsg.isNotEmpty) ...[
          const SizedBox(height: 8.0),
          Text(_qCcFixMsg,
              style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
        ],
        if (_qCcBack.isNotEmpty) ...[
          const SizedBox(height: 10.0),
          Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                  width: 96.0,
                  child: _qCcPill('ย้อน', Icons.undo_rounded,
                      height: 40.0, onTap: _qCcFixUndo))),
        ],
      ];

  /// ปุ่มขอบบางพื้นขาว / ทึบกรมท่าของการ์ดคำเล่า
  Widget _qCcPill(String label, IconData? icon,
          {bool solid = false,
          bool busy = false,
          double height = 48.0,
          double size = 14.0,
          VoidCallback? onTap}) =>
      _Press(
        radius: 100.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: height,
            decoration: BoxDecoration(
              color: busy
                  ? const Color(0xFFF1F3F4)
                  : solid
                      ? _blue
                      : Colors.white,
              borderRadius: BorderRadius.circular(100.0),
              border: solid || busy
                  ? null
                  : Border.all(color: const Color(0xFFDADCE0)),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (busy)
                const SizedBox(
                    width: 18.0,
                    height: 18.0,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.0, color: _blue))
              else if (icon != null)
                Icon(icon, size: 18.0, color: solid ? Colors.white : _blue),
              if (busy || icon != null) const SizedBox(width: 6.0),
              Text(label,
                  style: _t(size,
                      color: busy
                          ? _ink2
                          : solid
                              ? Colors.white
                              : _blue,
                      weight: FontWeight.w700)),
            ]),
          ),
        ),
      );

  /// การ์ดพูดเพิ่มหรือแก้: โครงเดียวกับการ์ดอัดเสียง · คำเล่าเปลี่ยนให้เห็นสดระหว่างที่ไมค์ยังเปิด
  /// บรรทัดใต้คำเล่า = ตัวอย่างคำสั่ง → ที่ได้ยินล่าสุด / แก้ไม่ได้เพราะอะไร · ล่าง = ย้อน | เสร็จ
  Widget _qCcFixSheet(bool rec, String text, double top) {
    final big = _t(20.0, color: Colors.black, weight: FontWeight.w500);
    // ไมค์เปิดตลอด พูดต่อได้แม้ท่อนก่อนยังทำไม่เสร็จ
    final live = rec && !_qCcFixEnd;
    // เปิดไมค์อยู่ / พักไมค์เพราะเงียบนาน: หน้าค้างไว้ คำเล่าไม่หาย
    final open = _qCcSp?.busy ?? false;
    final held = !live && !open && !_qCcFixEnd;
    final head = live
        ? (text.isEmpty ? 'กำลังฟังอยู่' : 'พูดเพิ่มหรือแก้ได้เลย')
        : open
            ? 'กำลังเปิดไมค์'
            : held
                ? 'พักไมค์แล้ว'
                : 'กำลังบันทึก';
    final heard = _qCcHeard.isEmpty ? '' : 'ได้ยินว่า "$_qCcHeard"';
    final note = _qCcFixMsg.isNotEmpty
        ? [heard, _qCcFixMsg].where((x) => x.isNotEmpty).join('\n')
        : heard.isNotEmpty
            ? heard
            : text.isEmpty
                ? 'เช่น "ผู้ป่วยแจ้งว่าปวดท้องมาตั้งแต่ตีสาม"'
                : 'เช่น "ปวดหัวด้วย"  "แก้ขาซ้ายเป็นขาขวา"  "ลบมีไข้ออก"';
    return Padding(
      padding: EdgeInsets.fromLTRB(8.0, top - 10.0, 8.0, 8.0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20.0, 18.0, 20.0, 20.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            ValueListenableBuilder<double>(
              valueListenable: erMicLevel,
              builder: (context, v, _) => SizedBox.square(
                dimension: 10.0,
                child: Center(
                  child: Container(
                    width: live ? 6.0 + 4.0 * v.clamp(0.0, 1.0) : 6.0,
                    height: live ? 6.0 + 4.0 * v.clamp(0.0, 1.0) : 6.0,
                    decoration: BoxDecoration(
                        color: live ? _blue : _ink3, shape: BoxShape.circle),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            Text(head,
                style: _t(14.0,
                    color: live ? _blue : _ink2, weight: FontWeight.w600)),
            const Spacer(),
            // ท่อนที่เพิ่งพูดจบกำลังถอดเสียง ไมค์ยังฟังต่อ
            AnimatedOpacity(
              opacity: _qCcParts > 0 && !_qCcFixEnd ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 160),
              child: Text('กำลังถอดเสียง…',
                  style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
            ),
          ]),
          const SizedBox(height: 12.0),
          if (_qCcWas != null)
            _qCcDiffText(text, big)
          else
            Text(text.isEmpty ? 'พูดได้เลย…' : text,
                style: text.isEmpty
                    ? big.copyWith(color: Colors.black.withValues(alpha: 0.25))
                    : big),
          const SizedBox(height: 12.0),
          // สองบรรทัดเสมอ: ข้อความเปลี่ยนแล้วปุ่มไม่กระโดด
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42.0),
            child: Text(note,
                style: _t(14.0,
                    color: _qCcFixMsg.isNotEmpty ? _inkTitle : _ink2,
                    weight: FontWeight.w500,
                    height: 1.45)),
          ),
          const SizedBox(height: 8.0),
          SizedBox(
            height: 48.0,
            child: live
                ? const _QLiveWave(color: _blue, height: 48.0)
                : held
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                            width: 120.0,
                            child: _qCcPill('พูดต่อ', Icons.mic_rounded,
                                height: 44.0,
                                onTap: () => unawaited(_qCcFixListen()))))
                    : const SizedBox(),
          ),
          const SizedBox(height: 18.0),
          Row(children: [
            if (_qCcBack.isNotEmpty) ...[
              Expanded(
                child: _qCcPill('ย้อน', Icons.undo_rounded,
                    size: 15.0, onTap: _qCcFixBusy ? null : _qCcFixUndo),
              ),
              const SizedBox(width: 8.0),
            ],
            Expanded(
              child: _qCcPill(_qCcFixEnd ? 'กำลังบันทึก…' : 'เสร็จ', null,
                  solid: true,
                  busy: _qCcFixEnd,
                  size: 15.0,
                  onTap: _qCcFixEnd ? null : _qCcFixDone),
            ),
          ]),
        ]),
      ),
    );
  }

  /// จำนวนช่องที่ AI กรอกให้จากคำเล่า (นับเป็นช่อง: ความดันบน/ล่าง = 1 ช่อง · อาการทั้งหมด = 1 ช่อง)
  int get _qCcFilledCount => {
        for (final p in _qCcAuto)
          if (p.startsWith('type:'))
            'type'
          else if (p.startsWith('cc:'))
            'cc'
          else if (p.startsWith('vs:sbp') || p.startsWith('vs:dbp'))
            'bp'
          else if (p.startsWith('vs:'))
            p.substring(0, p.lastIndexOf(':'))
          else if (p.startsWith('gcs:'))
            'gcs${p[4]}'
          else
            p.substring(0, p.indexOf(':'))
      }.length;

  /// ป้ายมุมขวาบนของช่องคำเล่า (ผู้ใช้ 2026-11-27 "เอาเป็น badge จาง ๆ และมี checked icon
  /// wording: กรอกอัตโนมัติได้ x ช่อง ใส่ appear motion ด้วย"):
  /// เสร็จ = พื้นเขียวจาง + ✓ วงเขียว (สีเดียวกับรายการขวา) "กรอกอัตโนมัติได้ n ช่อง"
  /// กำลังอ่าน = พื้นเทาจาง + วงหมุน "กำลังกรอกอัตโนมัติ…"
  /// ขึ้น/เปลี่ยน = จางเข้า + ขยายเด้ง แล้ว ✓ เด้งตามอีกจังหวะ
  Widget _qCcFillBadge() {
    final n = _qCcFilledCount;
    final busy = _qCcAiBusy || _qCcSaving;
    if (!busy && n == 0) return const SizedBox.shrink();
    final ink = Color.lerp(_green, Colors.black, 0.3)!;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 360),
      reverseDuration: const Duration(milliseconds: 160),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (cur, prev) => Stack(
          alignment: Alignment.centerRight,
          children: [...prev, if (cur != null) cur]),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: const Interval(0.0, 0.6)),
        child: ScaleTransition(
          scale: Tween(begin: 0.82, end: 1.0).animate(anim),
          alignment: Alignment.centerRight,
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey(busy ? -1 : n),
        height: 28.0,
        padding: const EdgeInsets.fromLTRB(7.0, 0.0, 11.0, 0.0),
        decoration: BoxDecoration(
          color:
              busy ? const Color(0xFFF1F3F4) : _green.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(100.0),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (busy)
            const Padding(
              padding: EdgeInsets.all(2.0),
              child: SizedBox(
                  width: 12.0,
                  height: 12.0,
                  child: CircularProgressIndicator(
                      strokeWidth: 1.6, color: _ink3)),
            )
          else
            TweenAnimationBuilder<double>(
              key: ValueKey('ok$n'),
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 520),
              curve: const Interval(0.3, 1.0, curve: Curves.easeOutBack),
              builder: (context, v, child) =>
                  Transform.scale(scale: v, child: child),
              child:
                  Icon(Icons.check_circle_rounded, size: 16.0, color: _green),
            ),
          const SizedBox(width: 5.0),
          Text(busy ? 'กำลังกรอกอัตโนมัติ…' : 'กรอกอัตโนมัติได้ $n ช่อง',
              style:
                  _t(12.5, color: busy ? _ink2 : ink, weight: FontWeight.w600)),
        ]),
      ),
    );
  }

  /// ปุ่ม "บันทึก" ในรอยเว้าตอนพิมพ์: ทึบกรมท่า เครื่องหมายถูกขาว
  /// story การโหลดเริ่มในการ์ดพิมพ์ (ผู้ใช้ 2026-11-27 "story การโหลดต้องขึ้นตั้งแต่ในหน้านี้"):
  /// กด = ปิดคีย์บอร์ด กฎคำเติมทันที · ปุ่มเป็นวงหมุน "กำลังบันทึก…" + ป้าย "กำลังกรอกอัตโนมัติ…" มุมขวาบน
  /// AI อ่านเสร็จ (หรือเกิน 15 วิ) แล้วค่อยปิดการ์ดพิมพ์ → แผงคำเล่าขึ้นป้าย ✓ ที่ตำแหน่งเดิม
  Widget _qCcSaveBtn() => _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: _qCcSaving
              ? null
              : () async {
                  HapticFeedback.selectionClick();
                  FocusManager.instance.primaryFocus?.unfocus();
                  final text = _regCtl('cc').text.trim();
                  if (text.isEmpty) {
                    setState(() => _qCcTyping = false);
                    return;
                  }
                  _qCcTimer?.cancel();
                  // กฎคำรอบสุดท้าย (รวมสัญญาณชีพ/GCS) แล้วให้ AI อ่านซ้ำแม้ข้อความเดิม (ผู้ใช้กดบันทึก = อยากให้กรอก)
                  _qCcApply(_qCcRulePicks(text));
                  setState(() => _qCcSaving = true);
                  // AI รอบที่อ่านอยู่ (จากตอนพิมพ์) ให้จบก่อน ไม่เกิน 10 วิ
                  for (var i = 0; i < 100 && _qCcAiBusy; i++) {
                    await Future<void>.delayed(
                        const Duration(milliseconds: 100));
                  }
                  _qCcAiDone = '';
                  await _qCcAi(text)
                      .timeout(const Duration(seconds: 15), onTimeout: () {});
                  if (!mounted) return;
                  setState(() {
                    _qCcSaving = false;
                    _qCcTyping = false;
                  });
                },
          child: Container(
            height: 44.0,
            decoration: BoxDecoration(
              color: _blue,
              borderRadius: BorderRadius.circular(100.0),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (_qCcSaving)
                const SizedBox(
                    width: 18.0,
                    height: 18.0,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.0, color: Colors.white))
              else
                const Icon(Icons.check_rounded,
                    size: 20.0, color: Colors.white),
              const SizedBox(width: 8.0),
              Text(_qCcSaving ? 'กำลังบันทึก…' : 'บันทึก',
                  style:
                      _t(14.0, color: Colors.white, weight: FontWeight.w700)),
            ]),
          ),
        ),
      );

  /// ปุ่มพิมพ์ (รอง) ในรอยเว้าข้างปุ่มหลัก: วงกลมขาวขอบเทา ไอคอนสองโทนกรมท่าของแอป
  /// เปิดโหมดพิมพ์ = ฟ้าอ่อนขอบกรมท่า (ตัวเลือกที่เลือกอยู่) · กำลังฟัง/ถอดเสียง = จาง กดไม่ได้
  Widget _qCcKb() {
    final sp = _qCcSp;
    return AnimatedBuilder(
      animation: sp ?? const AlwaysStoppedAnimation(0),
      builder: (context, _) {
        final st = sp?.state ?? ErSpeechState.idle;
        final live = st == ErSpeechState.listening ||
            st == ErSpeechState.processing ||
            st == ErSpeechState.permission;
        return _Press(
          radius: 1000.0,
          child: GestureDetector(
            onTap: live
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    setState(() => _qCcTyping = !_qCcTyping);
                  },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 44.0,
              height: 44.0,
              decoration: BoxDecoration(
                color: _qCcTyping ? const Color(0xFFE2EAF8) : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                    color: _qCcTyping ? _blue : const Color(0xFFDADCE0),
                    width: _qCcTyping ? 1.4 : 1.0),
              ),
              alignment: Alignment.center,
              child: Opacity(
                  opacity: live ? 0.4 : 1.0,
                  child:
                      const _QDuoIcon(Icons.keyboard_alt_rounded, size: 22.0)),
            ),
          ),
        );
      },
    );
  }

  /// ปุ่มหลักในรอยเว้าเมื่อปิด AI: พิมพ์คำเล่า (ไม่มีปุ่มพูด)
  Widget _qCcTypeCta() => _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _qCcTyping = true);
          },
          child: Container(
            height: 44.0,
            decoration: BoxDecoration(
                color: _blue, borderRadius: BorderRadius.circular(100.0)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.keyboard_alt_rounded,
                  size: 20.0, color: Colors.white),
              const SizedBox(width: 8.0),
              Text('พิมพ์คำเล่า',
                  style:
                      _t(14.0, color: Colors.white, weight: FontWeight.w700)),
            ]),
          ),
        ),
      );

  /// ปุ่มหลักในรอยเว้าตอนยังไม่มีคำเล่า: เปิดหน้าฟัง (หน้าเดียวกับพูดเพิ่มหรือแก้)
  Widget _qCcCta() => _qCcPill('บันทึกด้วยเสียงพูด', Icons.mic_rounded,
      solid: true, height: 44.0, onTap: _qCcFixStart);

  /// header แบบโปรไฟล์ผู้ป่วย (เหมือนหน้ารายละเอียดผู้ป่วย): รูป + เพศ
  /// ชื่อ อายุ HN | แพ้ยา โรคประจำตัว · ยังไม่ระบุตัวตน = รูปว่าง + คำแนะนำ
  Widget _qProfileHeader() {
    final known = _regName.isNotEmpty;
    final photo = _regUnknown ? null : _regPhoto;
    // อายุแบบหน้ารายละเอียดผู้ป่วย: x ปี y เดือน
    final meta = [
      if (_regDob != null) _regAge(_regDob!),
      if (_regSex != null && _regSex != 'ไม่ระบุ') _regSex!,
      if (_qFound || ((_qNew || _regUnknown) && _regHn.isNotEmpty))
        'HN $_regHn',
      if (_regBlood case final b? when b != '?') 'หมู่เลือด $b',
    ];
    final (sug, _) = _triAdvise();
    final level = _triPick ?? sug;
    final esi = level == null ? null : _Esi.values[level - 1];
    final gcs = _triVal('gcs');
    final waited = DateTime.now().difference(_qAt).inMinutes.clamp(0, 99999);
    // ข้อมูลสำคัญชุดเดียวกับหน้ารายละเอียด: แพ้ยา โรคประจำตัว GCS สภาพ อยู่ใน ER
    final facts = [
      (
        'แพ้ยา / อาหาร',
        _regAllergy.isEmpty
            ? (_triP != null
                ? erCaseOf(_triP!.hn).none('ไม่มี')
                : _qFound
                    ? 'ไม่มี'
                    : '-')
            : _regAllergy.join(', ').toUpperCase(),
        _regAllergy.isNotEmpty
      ),
      (
        'โรคประจำตัว',
        _regUnder.isNotEmpty
            ? _regUnder.join(', ')
            : _triP != null
                ? erCaseOf(_triP!.hn).none('ไม่มี')
                : '-',
        false
      ),
      (
        'GCS',
        gcs == null
            ? _triGcsClosed() ?? '-'
            : (gcs == gcs.roundToDouble() ? '${gcs.toInt()}' : '$gcs'),
        gcs != null && gcs <= 12
      ),
      ('สภาพ', _qArrive, false),
      ('อยู่ใน ER', _hm(waited), false),
    ];
    Widget fact((String, String, bool) f) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(f.$1, style: _t(9.0, color: f.$3 ? _red : _ink3)),
            Text(f.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(11.0,
                    color: f.$3 ? _red : _inkTitle, weight: FontWeight.w600)),
          ],
        );
    return Row(children: [
      Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 38.0,
          height: 38.0,
          decoration: const BoxDecoration(
            color: _panelSoft,
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: photo != null
              ? Image.asset(photo, fit: BoxFit.cover)
              : Icon(
                  _regUnknown
                      ? Icons.person_off_outlined
                      : Icons.person_rounded,
                  size: 22.0,
                  color: _ink3),
        ),
        if (_regSex == 'ชาย' || _regSex == 'หญิง')
          Positioned(
            right: -3.0,
            bottom: -3.0,
            child: Container(
              width: 17.0,
              height: 17.0,
              decoration: BoxDecoration(
                gradient: _glossGrad(_blue),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              foregroundDecoration: const _InnerGloss(100.0, dark: true),
              child: Icon(
                  _regSex == 'หญิง' ? Icons.female_rounded : Icons.male_rounded,
                  size: 11.0,
                  color: Colors.white),
            ),
          ),
      ]),
      const SizedBox(width: 10.0),
      Expanded(
        flex: 4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(children: [
              Flexible(
                child: Text(known ? _regName : 'ยังไม่ระบุตัวตน',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(13.5,
                        color: known ? _inkTitle : _ink3,
                        weight: FontWeight.w600)),
              ),
              // ESI ตามที่คัดกรองอยู่ + pain score แบบหน้ารายละเอียด
              if (esi != null) ...[
                const SizedBox(width: 8.0),
                // สายรัดข้อมือ ESI ชุดเดียวกับหน้ารายละเอียด/การ์ดเตียง
                // เปลี่ยนระดับ = คลี่ม้วนใหม่
                TweenAnimationBuilder<double>(
                  key: ValueKey('tri-band-${esi.level}'),
                  tween: Tween(begin: 0.24, end: 1.0),
                  duration: const Duration(milliseconds: 1100),
                  builder: (context, v, _) =>
                      _esiBand(null, esi.color, t: v, esi: esi),
                ),
              ],
              if (_triPain case final ps?) ...[
                const SizedBox(width: 6.0),
                _painPill(ps),
              ],
            ]),
            const SizedBox(height: 1.0),
            Text(
                meta.isNotEmpty
                    ? meta.join('   ')
                    : _regUnknown
                        ? 'ชื่อชั่วคราว ระบุตัวตนทีหลังได้'
                        : 'อ่านบัตรหรือค้นหาผู้ป่วย',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(10.0, color: _ink2)),
          ],
        ),
      ),
      Container(
        width: 1.0,
        height: 30.0,
        margin: const EdgeInsets.symmetric(horizontal: 12.0),
        color: _line,
      ),
      Expanded(
        flex: 8,
        child: Row(children: [
          for (var k = 0; k < facts.length; k++) ...[
            if (k > 0) const SizedBox(width: 12.0),
            Expanded(flex: k < 2 ? 3 : 2, child: fact(facts[k])),
          ],
        ]),
      ),
    ]);
  }

  /// คำอธิบายใต้ชื่อแท็บ (หัวหน้า)
  static const Map<String, String> _qTabSub = {
    'ประวัติ': 'ข้อมูลจากบัตรประชาชนและ HOSxP ตรวจทาน แล้วกรอกส่วนที่ยังขาด',
    'คัดกรอง': 'อาการ สัญญาณชีพ และข้อบ่งชี้ เพื่อหาระดับความเร่งด่วน (ESI)',
    'สรุป': 'ระดับที่ระบบแนะนำ ตรวจทานก่อนส่งตรวจ',
  };

  /// คำอธิบายใต้หัวข้อการ์ด (ใช้เมื่อการ์ดไม่ได้ส่ง count มาเอง)
  static const Map<String, String> _qCardSub = {
    'ข้อมูลผู้ป่วย': 'ข้อมูลจากบัตรประชาชนและประวัติใน HOSxP',
    'การเข้าห้องฉุกเฉิน': 'วันเวลาที่มาถึง เวร และสภาพผู้ป่วยตอนมาถึง',
    'ข้อมูลการมา': 'วิธีที่ผู้ป่วยมาถึง และผู้นำส่ง',
    'ผู้แจ้งข้อมูล': 'ใครเป็นผู้ให้ข้อมูลอาการและประวัติ',
    'อาการสำคัญ': 'อาการหลักที่ทำให้ผู้ป่วยมาห้องฉุกเฉิน',
    'สัญญาณชีพ': 'ค่าที่เกินเกณฑ์จะเป็นสีแดง',
    'NEWS2': 'คำนวณจากสัญญาณชีพที่กรอก',
    '1  จะเสียชีวิต ต้องช่วยทันที': 'ใช่ข้อใดข้อหนึ่ง = ESI 1',
    '2  เสี่ยง ซึม ปวด': 'ใช่ข้อใดข้อหนึ่ง = ESI 2',
    '3  กิจกรรมที่คาดว่าต้องทำ': 'มากกว่า 1 = ESI 3, 1 = ESI 4, ไม่มี = ESI 5',
    'ระบุตัวตน': 'อ่านบัตรประชาชน หรือค้นหาผู้ป่วย',
  };

  /// เนื้อหาแบบแท็บแนวตั้ง (Figma 356-178): ซ้าย = แท็บไอคอน · ขวา = แผงหัวข้อ
  /// ประวัติ = ผู้ป่วย เข้าห้อง การมา ผู้แจ้ง รับเข้า
  /// คัดกรอง = ประเภท อาการ V/S GCS NEWS2 ขั้น 1-3 · สรุป = ESI + ส่ง RESUS
  Widget _qTabsBody(Widget who, Widget cc, Widget arrive, Widget idCard,
      Widget informant, Widget esi) {
    // หน้านี้เป็นที่วางหน้าพิมพ์ (ช่องข้อความเปิดเป็นหน้าย่อยในแผงขวา แบบเมนูอุบัติเหตุ ไม่ใช่แผ่นลอย)
    _ftInPage = true;
    _ftPageRebuild = () {
      if (mounted) setState(() {});
    };
    const tabs = [
      ('ประวัติ', Icons.person_outline_rounded, 'ข้อมูลผู้ป่วย'),
      ('คัดกรอง', Icons.zoom_in_rounded, 'ประเภทผู้ป่วย'),
      ('สรุป', Icons.format_list_bulleted_rounded, ''),
    ];
    // ค่าเก่าที่ไม่ตรงแท็บใด = แท็บแรก
    if (!tabs.any((t) => t.$1 == _qTab)) _qTab = tabs.first.$1;
    // หัวข้อของแท็บ: (ชื่อ, กรอกครบ, การ์ด) · ใช้ทั้งเนื้อหาและสารบัญขวา
    final ccDone = _qCc.isNotEmpty || _regCtl('cc').text.trim().isNotEmpty;
    final adv = _triAdvise().$1;
    final tri = _qTab == 'คัดกรอง' ? _triAssessCards() : const <Widget>[];
    final secs = <(String, bool, Widget)>[
      if (_qTab == 'ประวัติ') ...[
        (
          'ข้อมูลผู้ป่วย',
          // ผู้ป่วยใหม่: ครบเมื่อกรอกช่องที่ขาดครบ
          _regReady && (!_qNew || _qNewMissing().isEmpty),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!_qFound && !_qNew) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420.0),
                    child: idCard),
              ),
              const SizedBox(height: 10.0),
            ],
            who,
          ])
        ),
        ('การเข้าห้องฉุกเฉิน', _qShift != null, _qVisitInCard(arrive)),
        (
          'ข้อมูลการมา',
          _qArrType != null && _qBringer != null,
          _qArrivalCard()
        ),
        ('ผู้แจ้งข้อมูล', true, informant),
        ('การรับเข้าห้องฉุกเฉิน', true, _qAdmitCard()),
      ],
      if (_qTab == 'คัดกรอง') ...[
        ('ประเภทผู้ป่วย', _triType.isNotEmpty, _triTypeCard()),
        ('อาการสำคัญ', ccDone, cc),
        ('Fast track', _triFt.isNotEmpty, tri[7]),
        (
          'สัญญาณชีพ',
          _triVal('hr') != null &&
              _triVal('rr') != null &&
              _triVal('sbp') != null,
          tri[0]
        ),
        (
          'ความรู้สึกตัว GCS',
          _triVal('gcs') != null || _triGcsClosed() != null,
          tri[1]
        ),
        ('ระดับความเจ็บปวด', _triPain != null, tri[6]),
        // NEWS2: แสดงเป็น banner ใต้การ์ดสัญญาณชีพแล้ว ไม่มีการ์ดแยก (tri[2])
        ('ต้องช่วยชีวิตทันที', adv != null, tri[3]),
        ('เสี่ยง ซึม ปวด', adv != null, tri[4]),
        ('กิจกรรมที่ต้องทำ', _triAct.isNotEmpty || (adv ?? 9) <= 2, tri[5]),
      ],
    ];
    // หน้าประวัติ: จัดหัวข้อเป็นกลุ่ม แสดงทีละกลุ่มตามแท็บย่อย
    const groups = {
      'ข้อมูลผู้ป่วย': 'ผู้ป่วย',
      'การเข้าห้องฉุกเฉิน': 'การมาถึง',
      'ข้อมูลการมา': 'การมาถึง',
      'ผู้แจ้งข้อมูล': 'การมาถึง',
      'การรับเข้าห้องฉุกเฉิน': 'การรับบริการ',
      // คัดกรอง: อาการ → สัญญาณชีพ → ระดับ ESI
      'ประเภทผู้ป่วย': 'อาการ',
      'อาการสำคัญ': 'อาการ',
      'Fast track': 'อาการ',
      'สัญญาณชีพ': 'สัญญาณชีพ',
      'ความรู้สึกตัว GCS': 'สัญญาณชีพ',
      'ระดับความเจ็บปวด': 'สัญญาณชีพ',
      'ต้องช่วยชีวิตทันที': 'ระดับ ESI',
      'เสี่ยง ซึม ปวด': 'ระดับ ESI',
      'กิจกรรมที่ต้องทำ': 'ระดับ ESI',
    };
    final subTabs = switch (_qTab) {
      'ประวัติ' => const ['ผู้ป่วย', 'การมาถึง', 'การรับบริการ'],
      'คัดกรอง' => const ['อาการ', 'สัญญาณชีพ', 'ระดับ ESI'],
      _ => const <String>[],
    };
    final hasSub = subTabs.isNotEmpty;
    final sub = _qSubOf[_qTab] ?? (hasSub ? subTabs.first : '');
    // สารบัญใช้ทุกหัวข้อของแท็บ (จัดตามกลุ่ม) · เนื้อหาแสดงเฉพาะกลุ่มที่เลือก
    final allSecs = [...secs];
    if (hasSub) {
      secs.retainWhere((x) => groups[x.$1] == sub);
    }
    // การ์ดค่อย ๆ ปรากฏไล่ทีละใบ (เล่นใหม่ทุกครั้งที่เปลี่ยนเมนู เพราะ scroll view มี key ตามเมนู)
    final cards = [
      for (final (i, (k, _, w)) in secs.indexed)
        KeyedSubtree(
            key: _qSecKeys.putIfAbsent('$_qTab|$k', GlobalKey.new),
            child: _Appear(index: i + 1, child: w)),
    ];
    // สารบัญขวา (On this page): จุดสถานะ ✓ + ชื่อหัวข้อ แตะเพื่อเลื่อนไป
    // รายการย่อยในสารบัญ: (ชื่อ, ครบ, key ช่องที่จะเลื่อนไป)
    bool has(String k) => _regCtl(k).text.trim().isNotEmpty;
    bool vs(String k) => _triVal(k) != null;
    List<(String, bool, String?)> subsOf(String sec) => switch (sec) {
          'ข้อมูลผู้ป่วย' when _qNew => [
              ('ข้อมูลจากบัตร', true, null),
              ('ที่อยู่ปัจจุบัน', has('addr_prov') && has('addr_zip'), 'addr'),
              ('เบอร์โทรศัพท์', _qPhoneOk, 'phone'),
              ('ประวัติแพ้ยา', true, 'allergy'),
              ('อาชีพ', _regPick['job'] != null, 'job'),
              ('หมู่เลือด', _regPick['blood'] != null, 'blood'),
              ('เชื้อชาติ', _regPick['ethnic'] != null, 'ethnic'),
              ('สัญชาติ', _regPick['nation'] != null, 'nation'),
              ('ศาสนา', _regPick['religion'] != null, 'religion'),
              ('สถานภาพ', _regPick['marital'] != null, 'marital'),
            ],
          'ข้อมูลผู้ป่วย' when _regUnknown => [
              ('ชื่อชั่วคราว', true, null),
              ('เพศ', _regSex != null && _regSex != 'ไม่ระบุ', null),
              ('เบอร์ผู้นำส่งหรือญาติ', _qPhoneOk, 'phone'),
            ],
          'ข้อมูลผู้ป่วย' => [
              ('ข้อมูลจากบัตร / HOSxP', _qFound, null),
              if (_qFound) ('ประวัติแพ้ยา', true, 'allergy'),
              ('เบอร์โทรศัพท์', _qPhoneOk, 'phone'),
            ],
          'การเข้าห้องฉุกเฉิน' => [
              ('วันเวลาเข้าห้อง', true, null),
              ('เวร', _qShift != null, null),
              ('สภาพผู้ป่วย', true, null),
            ],
          'ข้อมูลการมา' => [
              ('ประเภทการมา', _qArrType != null, 'pick:ประเภทการมา'),
              ('ผู้นำส่ง', _qBringer != null, 'pick:ผู้นำส่ง'),
            ],
          'การรับเข้าห้องฉุกเฉิน' => [
              ('แผนก', true, null),
              ('UCEP คดี DOA', true, null),
            ],
          'สัญญาณชีพ' => [
              ('BP', vs('sbp') && vs('dbp'), 'vs:sbp'),
              ('HR', vs('hr'), 'vs:hr'),
              ('RR', vs('rr'), 'vs:rr'),
              ('BT', vs('bt'), 'vs:bt'),
              ('SpO₂', vs('spo2'), 'vs:spo2'),
              // ฟอร์มนี้ไม่มีช่อง DTX: ขึ้นเมื่อได้ค่าจากคำเล่าเท่านั้น
              if (vs('dtx')) ('DTX', true, null),
              ('น้ำหนัก ส่วนสูง', vs('wt') && vs('ht'), 'vs:wt'),
            ],
          'ความรู้สึกตัว GCS' => [
              ('ความรู้สึกตัว', _triLoc != null, null),
              ('GCS', vs('gcs') || _triGcsClosed() != null, 'pick:การลืมตา'),
              ('รูม่านตา', _triPupil.isNotEmpty, 'pupil'),
            ],
          _ => const [],
        };
    void jumpTo(String sec, String? field) {
      void go() {
        final c = (field == null ? null : _qFieldKeys[field]?.currentContext) ??
            _qSecKeys['$_qTab|$sec']?.currentContext;
        // รูม่านตาอยู่ใน banner: แตะจากสารบัญ = กางแผงให้ด้วย (แผงเลื่อนตัวเองให้เห็นครบ)
        if (field == 'pupil' && c != null && !_triPupilOpen) {
          setState(() => _triPupilOpen = true);
        }
        if (c != null) {
          Scrollable.ensureVisible(c,
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              alignment: field == null ? 0.02 : 0.3);
        }
      }

      final g = groups[sec];
      if (hasSub && g != null && g != sub) {
        setState(() => _qSubOf[_qTab] = g);
        WidgetsBinding.instance.addPostFrameCallback((_) => go());
      } else {
        go();
      }
    }

    Widget toc() {
      final done = allSecs.where((x) => x.$2).length;
      return Padding(
        padding: const EdgeInsets.fromLTRB(0.0, 28.0, 20.0, 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // หัวสารบัญ: ชื่อ + จำนวนที่กรอก · donut ความคืบหน้าสีเขียวด้านขวา
            Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ในหน้านี้',
                          style:
                              _t(12.0, color: _ink3, weight: FontWeight.w600)),
                      const SizedBox(height: 2.0),
                      Text('กรอกแล้ว $done จาก ${allSecs.length}',
                          style: _t(13.0,
                              color: _inkTitle, weight: FontWeight.w600)),
                    ]),
              ),
              TweenAnimationBuilder<double>(
                tween:
                    Tween(end: allSecs.isEmpty ? 0.0 : done / allSecs.length),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                builder: (_, x, __) => SizedBox(
                  width: 40.0,
                  height: 40.0,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: x,
                        strokeWidth: 5.0,
                        strokeCap: StrokeCap.round,
                        backgroundColor: _panelSoft,
                        color: _green,
                      ),
                    ),
                    Text('${(x * 100).round()}%',
                        style: _num(10.0,
                            color: _inkTitle, weight: FontWeight.w700)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 12.0),
            Container(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < allSecs.length; i++) ...[
                    if (hasSub &&
                        (i == 0 ||
                            groups[allSecs[i].$1] != groups[allSecs[i - 1].$1]))
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                            12.0, i == 0 ? 0.0 : 10.0, 4.0, 2.0),
                        child: Text(groups[allSecs[i].$1] ?? '',
                            style: _t(11.0,
                                color: groups[allSecs[i].$1] == sub
                                    ? _blue
                                    : _ink3,
                                weight: FontWeight.w700)),
                      ),
                    () {
                      final (k, ok, _) = allSecs[i];
                      // แสดงรายการย่อยเฉพาะหัวข้อในแท็บย่อยที่เปิดอยู่
                      final subs = !hasSub || groups[k] == sub
                          ? subsOf(k)
                          : const <(String, bool, String?)>[];
                      return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Press(
                              scale: 0.99,
                              radius: 6.0,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => jumpTo(k, null),
                                child: Container(
                                  constraints:
                                      const BoxConstraints(minHeight: 40.0),
                                  padding: const EdgeInsets.fromLTRB(
                                      12.0, 6.0, 4.0, 6.0),
                                  child: Row(children: [
                                    Icon(
                                        ok
                                            ? Icons.check_circle_rounded
                                            : Icons
                                                .radio_button_unchecked_rounded,
                                        size: 16.0,
                                        color: ok ? _green : _g5),
                                    const SizedBox(width: 8.0),
                                    Expanded(
                                      child: Text(k,
                                          style: _t(12.5,
                                              color: ok ? _ink2 : _inkTitle,
                                              weight: FontWeight.w500)),
                                    ),
                                  ]),
                                ),
                              ),
                            ),
                            // รายการย่อย: เยื้องใต้หัวข้อ จุดเขียว = ครบ
                            // ขยายแบบยืดความสูง + ไล่จางเข้าทีละแถว
                            AnimatedSize(
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              alignment: Alignment.topCenter,
                              child: subs.isEmpty
                                  ? const SizedBox(width: double.infinity)
                                  : TweenAnimationBuilder<double>(
                                      key: ValueKey('toc:$k'),
                                      tween: Tween(begin: 0.0, end: 1.0),
                                      duration: Duration(
                                          milliseconds: 220 + 40 * subs.length),
                                      builder: (_, t, __) {
                                        // แถวที่ n เริ่มช้ากว่าแถวก่อนเล็กน้อย
                                        Widget appear(int n, Widget w) {
                                          final x =
                                              ((t * (subs.length + 3) - n) / 3)
                                                  .clamp(0.0, 1.0);
                                          final e =
                                              Curves.easeOutCubic.transform(x);
                                          return Opacity(
                                            opacity: e,
                                            child: Transform.translate(
                                                offset:
                                                    Offset(0.0, (1 - e) * -6.0),
                                                child: w),
                                          );
                                        }

                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            for (final (n, (sl, sok, sf))
                                                in subs.indexed)
                                              appear(
                                                  n,
                                                  _Press(
                                                    scale: 0.99,
                                                    radius: 6.0,
                                                    child: GestureDetector(
                                                      behavior: HitTestBehavior
                                                          .opaque,
                                                      onTap: () =>
                                                          jumpTo(k, sf),
                                                      child: Container(
                                                        constraints:
                                                            const BoxConstraints(
                                                                minHeight:
                                                                    30.0),
                                                        padding:
                                                            const EdgeInsets
                                                                .fromLTRB(36.0,
                                                                4.0, 4.0, 4.0),
                                                        child: Row(children: [
                                                          Container(
                                                            width: 6.0,
                                                            height: 6.0,
                                                            decoration:
                                                                BoxDecoration(
                                                              color: sok
                                                                  ? _green
                                                                  : _g5,
                                                              shape: BoxShape
                                                                  .circle,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              width: 8.0),
                                                          Expanded(
                                                            child: Text(sl,
                                                                style: _t(11.5,
                                                                    color: sok
                                                                        ? _ink3
                                                                        : _ink2,
                                                                    weight: FontWeight
                                                                        .w500)),
                                                          ),
                                                        ]),
                                                      ),
                                                    ),
                                                  )),
                                          ],
                                        );
                                      },
                                    ),
                            ),
                          ]);
                    }(),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    // แท็บแนวตั้ง (Figma 356-178): แท็บที่เลือกพื้นขาวต่อเนื่องกับหน้าเนื้อหา
    // มุมเว้าตรงรอยต่อแท็บกับการ์ด (ขาวเติมมุม เทาเจาะโค้ง)
    Widget fillet({required bool top}) => SizedBox(
          width: 16.0,
          height: 16.0,
          child: ColoredBox(
            color: _panel,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _panelSoft,
                borderRadius: top
                    ? const BorderRadius.only(
                        bottomRight: Radius.circular(16.0))
                    : const BorderRadius.only(topRight: Radius.circular(16.0)),
              ),
            ),
          ),
        );
    final firstOn = tabs.isNotEmpty && _qTab == tabs.first.$1;
    final onIdx = tabs.indexWhere((t) => t.$1 == _qTab);
    const tabH = 78.0, tabGap = 4.0, slide = Duration(milliseconds: 260);
    // เมนูย่อย (เดิมเป็นแท็บแนวนอนในการ์ด) กางใต้แท็บที่เลือก
    // สูง 56 กดง่ายบนแท็บเล็ต (ปุ่มจริง 52 เว้นระยะ 4)
    const subH = 56.0;
    final openH = tabH + (hasSub ? subTabs.length * subH + 10.0 : 0.0);
    Widget subItem(String t) {
      final on = sub == t;
      return _Press(
        scale: 0.98,
        radius: 8.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => _qSubOf[_qTab] = t);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: subH - 4.0,
            margin: const EdgeInsets.fromLTRB(8.0, 0.0, 6.0, 4.0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color:
                  on ? const Color(0xFFE2EAF8) : _panel.withValues(alpha: 0.0),
              borderRadius: BorderRadius.circular(8.0),
            ),
            child: Text(t,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(14.0,
                    color: on ? _blue : _ink2,
                    weight: on ? FontWeight.w700 : FontWeight.w500)),
          ),
        ),
      );
    }

    // ตัวแท็บโปร่ง พื้นขาวเป็นแผ่นเดียวที่เลื่อนไปหาแท็บที่เลือก (ด้านล่าง)
    Widget tab((String, IconData, String) t) {
      final on = _qTab == t.$1;
      final head = _Press(
        radius: 16.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => _qTab = t.$1);
          },
          child: SizedBox(
            height: tabH,
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(t.$2, size: 26.0, color: on ? _blue : _ink3),
              const SizedBox(height: 4.0),
              AnimatedDefaultTextStyle(
                duration: slide,
                style: _t(10.5,
                    color: on ? _inkTitle : _ink3,
                    weight: on ? FontWeight.w700 : FontWeight.w500),
                child: Text(t.$1, textAlign: TextAlign.center),
              ),
            ]),
          ),
        ),
      );
      // กาง/หุบเมนูย่อยพร้อมกับแผ่นขาวที่ยืดตาม (ใช้เวลาเดียวกัน)
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        head,
        AnimatedSize(
          duration: slide,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: on && hasSub
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final st in subTabs) subItem(st),
                    const SizedBox(height: 10.0),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ]);
    }

    // แผ่นขาวของแท็บที่เลือก + มุมเว้าบน/ล่าง เลื่อนไปพร้อมกัน
    Widget blob() => AnimatedPositioned(
          duration: slide,
          curve: Curves.easeOutCubic,
          top: onIdx * (tabH + tabGap),
          left: 0.0,
          right: 0.0,
          height: openH,
          child: IgnorePointer(
            child: Stack(clipBehavior: Clip.none, children: [
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius:
                        BorderRadius.horizontal(left: Radius.circular(16.0)),
                  ),
                ),
              ),
              // แท็บแรกชิดขอบบนการ์ด ไม่ต้องมีมุมเว้าด้านบน
              Positioned(
                right: 0.0,
                top: -16.0,
                child: AnimatedOpacity(
                    opacity: onIdx == 0 ? 0.0 : 1.0,
                    duration: slide,
                    child: fillet(top: true)),
              ),
              Positioned(right: 0.0, bottom: -16.0, child: fillet(top: false)),
            ]),
          ),
        );

    // หน้าโล่งแบบ AdSense: พื้นขาวทั้งหน้า เนื้อหากว้างไม่เกิน 880 กึ่งกลาง
    // แผงใหญ่เป็นการ์ดขาวมุมโค้งบนพื้นเทา (แท็บที่เลือกต่อกับการ์ด)
    return Container(
      color: _panelSoft,
      padding: const EdgeInsets.fromLTRB(0.0, 12.0, 12.0, 12.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          width: 124.0,
          color: _panelSoft,
          padding: const EdgeInsets.only(left: 8.0),
          // แป้นพิมพ์ขึ้นแล้วเตี้ยกว่าเมนู = เลื่อนได้ ไม่ล้น
          child: SingleChildScrollView(
              clipBehavior: Clip.none,
              child: Stack(clipBehavior: Clip.none, children: [
                if (onIdx >= 0) blob(),
                Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final t in tabs) ...[
                        tab(t),
                        const SizedBox(height: tabGap),
                      ],
                    ]),
              ])),
        ),
        Expanded(
          child: AnimatedContainer(
            duration: slide,
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: _panel,
              // แท็บแรกเลือกอยู่: มุมบนซ้ายเหลี่ยม ต่อกับแท็บเป็นแผ่นเดียว
              borderRadius: BorderRadius.circular(20.0).copyWith(
                  topLeft: firstOn ? Radius.zero : const Radius.circular(20.0)),
            ),
            clipBehavior: Clip.antiAlias,
            child: _wfText != null
                // หน้าพิมพ์: breadcrumb กลับหน้าเดิม + กล่องพิมพ์ เต็มแผง (ชุดเดียวกับ Doctor Note)
                ? ColoredBox(
                    key: ObjectKey(_wfText),
                    color: _panel,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                                24.0, 16.0, 16.0, 6.0),
                            child: Row(children: [
                              _CrumbPrev(_qTab,
                                  onTap: () => _wfTextClose(null)),
                              const _CrumbSep(),
                              Expanded(
                                child: Text(_wfText!.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(14.0,
                                        color: _inkTitle,
                                        weight: FontWeight.w600)),
                              ),
                            ]),
                          ),
                          Expanded(child: _FtPage(req: _wfText!)),
                        ]),
                  )
                : _qTab == 'สรุป'
                    // สรุปทุกอย่างในหน้าเดียวก่อนส่งตรวจ + ระดับ ESI ด้านขวา
                    ? _qSummary(esi)
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Expanded(
                              child: Stack(children: [
                                Positioned.fill(
                                  child: SingleChildScrollView(
                                    // เปลี่ยนเมนู/เมนูย่อย = scroll view ใหม่ เริ่มบนสุดเสมอ
                                    key: ValueKey('qscroll|$_qTab|$sub'),
                                    padding: EdgeInsets.fromLTRB(
                                        24.0, 28.0, 24.0, 32.0),
                                    child: Center(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                            maxWidth: 880.0),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            // หัวหน้าแบบ AdSense: ชื่อ + คำอธิบายซ้าย (ชิดบน) · รูปประกอบชิดขวา
                                            _Appear(
                                                index: 0,
                                                // ไม่ใช้ IntrinsicHeight: วัดความสูงข้อความไทยขาดไป 3 px = ล้นใต้การ์ด ESI
                                                // ชิดล่าง: รูปประกอบยืนบนขอบการ์ดแรกทุกหน้า แม้หัวข้อสูงไม่เท่ากัน (ผู้ใช้ 2026-11-27)
                                                // กรอบรูปเตี้ยกว่าข้อความทุกหน้า (56) ความสูงแถว = ข้อความ ข้อความจึงยังชิดบน
                                                child: Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.end,
                                                    children: [
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(_qTab,
                                                                style: _t(26.0,
                                                                    color:
                                                                        _inkTitle,
                                                                    weight: FontWeight
                                                                        .w500)),
                                                            const SizedBox(
                                                                height: 6.0),
                                                            Text(
                                                                (_regUnknown &&
                                                                        _qTab ==
                                                                            'ประวัติ'
                                                                    ? 'ยังไม่ทราบตัวตน กรอกเท่าที่รู้ ระบุชื่อจริงทีหลังได้'
                                                                    : _qTabSub[
                                                                            _qTab] ??
                                                                        ''),
                                                                style: _t(14.0,
                                                                    color:
                                                                        _ink2,
                                                                    weight: FontWeight
                                                                        .w500)),
                                                            // ระดับ ESI แบบ real time ใต้คำอธิบายหน้าคัดกรอง
                                                            if (_qTab ==
                                                                'คัดกรอง') ...[
                                                              const SizedBox(
                                                                  height: 16.0),
                                                              _triEsiDock(),
                                                            ],
                                                            // แพ้ยา: banner แดงใต้คำอธิบายหน้า (ข้อมูลอันตราย ต้องเห็นก่อน)
                                                            if (_qTab ==
                                                                    'ประวัติ' &&
                                                                _regAllergy
                                                                    .isNotEmpty) ...[
                                                              const SizedBox(
                                                                  height: 16.0),
                                                              _qBanner(
                                                                  Icons
                                                                      .warning_rounded,
                                                                  'แพ้ยา ${_regAllergy.join(', ').toUpperCase()}',
                                                                  _red,
                                                                  sub: _qFound
                                                                      ? 'จากประวัติใน HOSxP ตรวจสอบกับผู้ป่วยอีกครั้ง'
                                                                      : 'ตรวจสอบกับผู้ป่วยอีกครั้ง'),
                                                            ],
                                                            // ผู้ป่วยใหม่: ช่องที่ยังขาด + ปุ่มไปที่ช่องว่าง
                                                            if (_qTab ==
                                                                    'ประวัติ' &&
                                                                _qNew) ...[
                                                              const SizedBox(
                                                                  height: 12.0),
                                                              () {
                                                                final miss =
                                                                    _qNewMissing();
                                                                return _qBanner(
                                                                    miss.isEmpty
                                                                        ? Icons
                                                                            .check_circle_rounded
                                                                        : Icons
                                                                            .person_add_alt_1_rounded,
                                                                    miss.isEmpty
                                                                        ? 'ข้อมูลผู้ป่วยใหม่ครบแล้ว'
                                                                        : 'ผู้ป่วยใหม่ กรอกอีก ${miss.length} ช่องให้ครบ',
                                                                    _blue,
                                                                    sub: _regHn
                                                                            .isNotEmpty
                                                                        ? 'ออก HN $_regHn แล้ว'
                                                                        : miss
                                                                                .isEmpty
                                                                            ? 'ระบบจะออก HN ให้เมื่อส่งต่อ'
                                                                            : 'ไม่พบประวัติใน HOSxP',
                                                                    action: miss
                                                                            .isEmpty
                                                                        ? null
                                                                        : 'ไปที่ช่องที่ยังว่าง',
                                                                    onAction:
                                                                        _qGoMissing,
                                                                    // ออก HN ได้เลย แสดงที่ header ทันที
                                                                    action2: _regHn
                                                                            .isEmpty
                                                                        ? 'ออก HN'
                                                                        : null,
                                                                    onAction2: () =>
                                                                        setState(() =>
                                                                            _regHn =
                                                                                _regNewHn()));
                                                              }(),
                                                            ],
                                                          ],
                                                        ),
                                                      ),
                                                      // รูปประกอบต่อหน้า (Figma 357-263, 357-301)
                                                      if (const {
                                                        'ประวัติ': 'personal',
                                                        'คัดกรอง': 'triage',
                                                      }[_qTab]
                                                          case final hero?) ...[
                                                        const SizedBox(
                                                            width: 16.0),
                                                        // รูปยืนบนขอบบนการ์ดแรก ปลายรูปจมใต้การ์ด · กินที่แถวหัวแค่ 56 (รูปสูง 112 ล้นกรอบขึ้นบน)
                                                        // แถวหัวไม่สูงตามรูป = การ์ดแรกขึ้นมาชิดหัวข้อ ไม่มีที่ว่างใต้คำอธิบาย (ผู้ใช้ 2026-11-27 "ยกการ์ดขึ้น")
                                                        SizedBox(
                                                          width: 260.0,
                                                          height: 56.0,
                                                          child: OverflowBox(
                                                            alignment: Alignment
                                                                .bottomRight,
                                                            maxHeight: 112.0,
                                                            child: Transform
                                                                .translate(
                                                              offset:
                                                                  const Offset(
                                                                      0.0,
                                                                      32.0),
                                                              child: Image.asset(
                                                                  'assets/images/er_hero_$hero.png',
                                                                  height: 112.0,
                                                                  fit: BoxFit
                                                                      .contain),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ])),
                                            const SizedBox(height: 4.0),
                                            const SizedBox(height: 16.0),
                                            ...cards,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ]),
                            ),
                            // สารบัญยาว (มีรายการย่อย) เลื่อนในตัว
                            SizedBox(
                                width: 220.0,
                                child: SingleChildScrollView(child: toc())),
                          ]),
          ),
        ),
      ]),
    );
  }

  /// ชิปอาการแบบ Google filter chip: ข้อความล้วน เลือกแล้วมีเครื่องหมายถูก
  /// เลือกอาการวิกฤต = แดง (ผิดปกติ) · อาการอื่น = กรมท่า
  Widget _qCcTile(String l, bool crit) {
    final on = _qCc.contains(l);
    final c = crit ? _red : _blue;
    return _Press(
      radius: 8.0,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() {
            if (on) {
              _qCc.remove(l);
              _qCcForget('cc:$l');
            } else {
              _qCc.add(l);
            }
          });
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.only(
                left: on ? 8.0 : 14.0, right: 14.0, top: 8.0, bottom: 8.0),
            decoration: BoxDecoration(
              color: on ? c.withValues(alpha: 0.08) : _panel,
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(
                  color: on ? c : const Color(0xFFDADCE0),
                  width: on ? 1.0 : 0.5),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (on) ...[
                // ✦ = ระบบเลือกให้จากคำเล่า · ✓ = ผู้ใช้เลือกเอง
                Icon(
                    _qCcAuto.contains('cc:$l')
                        ? Icons.auto_awesome_rounded
                        : Icons.check_rounded,
                    size: 18.0,
                    color: c),
                const SizedBox(width: 4.0),
              ],
              Flexible(
                child: Text(l,
                    style: _t(13.0,
                        color: on ? c : _inkTitle, weight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  /// ปุ่มกลับวงขาวโปร่งบนหัวกรมท่า (มือถือ)
  Widget _qBarBack(String tip, VoidCallback onTap) => Tooltip(
        message: tip,
        child: _Press(
          radius: 100.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: DecoratedBox(
              decoration: BoxDecoration(
                  color: _panel,
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: const Color(0xFFDADCE0), width: 0.5)),
              child: const SizedBox.square(
                dimension: 44.0,
                child: Icon(Icons.arrow_back_rounded,
                    size: 22.0, color: _inkTitle),
              ),
            ),
          ),
        ),
      );

  /// ไม่ทราบชื่อ: ลงทะเบียนด้วยชื่อชั่วคราวแล้วเข้าหน้าคัดกรองเลย
  void _qUnknownOpen() => setState(() {
        _regWipe();
        // มือถือเปิดหน้านี้ค้างรับหลายคน: เวลาในชื่อชั่วคราวต้องเป็นของคนนี้ (ชื่อไม่ซ้ำกัน)
        _qAt = DateTime.now();
        _regUnknown = true;
        _regSex = 'ไม่ระบุ';
        _qIntro = false;
      });

  /// หน้าแรกของการส่งตรวจบนมือถือ = เครื่องอ่านบัตร (ผู้ใช้ 2026-12-22 กริดการ์ด 5 ใบ "ไม่เลิศอะ")
  /// ครึ่งบน = ฉากพื้นเรียบสว่าง บัตรประชาชนกับเครื่องอ่าน เลื่อนบัตรเข้าช่องแล้วอ่านต่อในฉากเดิม
  /// ครึ่งล่าง = แผ่นขาว: วิธีอื่น 4 วง + ไม่ทราบชื่อ → ขั้นตอนการอ่าน → ผู้ป่วยที่อ่านได้
  Widget _qIntroPhone(EdgeInsets pad, ErUser? user) {
    final step = _qRdView ? _qRdStep : -1;
    final noDev = (_qRdView && _qRdNoDev) || !_qRdOnline;
    // ได้ตัวผู้ป่วยแล้ว (จากบัตร กล้อง หน้า หรือ HN) · หรือผู้ป่วยไม่ทราบชื่อ
    final unknown = !_qIntro && _regUnknown;
    final done = step >= 4 || (!_qIntro && !_regUnknown);
    final busy = step >= 0 && !noDev && !done;
    final title = unknown
        ? 'ผู้ป่วยไม่ทราบชื่อ'
        : done
            ? 'พบผู้ป่วยแล้ว'
            : noDev
                ? 'ไม่พบเครื่องอ่านบัตร'
                : busy
                    ? 'กำลังอ่านบัตร'
                    : 'เสียบบัตรประชาชนผู้ป่วย';
    final sub = unknown
        ? 'ใช้ชื่อชั่วคราวไปก่อน ระบุตัวตนทีหลังได้'
        : done
            ? 'ตรวจชื่อให้ตรงก่อนส่งเข้าคิวคัดกรอง'
            : noDev
                ? 'ตรวจสาย USB'
                : busy
                    ? 'อย่าเพิ่งดึงบัตรออก'
                    : 'เครื่องอ่านพร้อม';

    void read() => _qRead(noDevice: _qRdDemoNoDev);
    // เริ่มเลือกวิธีใหม่
    void reset() {
      _qReadCancel();
      setState(() {
        _regWipe();
        _qIntro = true;
      });
    }

    // banner แถวเดียว: ต้องทำอะไร + เครื่องพร้อมไหม | ปุ่ม · พื้นขาวเรียบ ไม่มีเงา จุดสีบอกสถานะ
    // (ผู้ใช้ 2026-12-23 ให้รวมเป็น banner พร้อมปุ่ม · ฉบับเหรียญ + 3 บรรทัด + ปุ่มเต็มกว้าง "too much going on")
    Widget readerBanner() => Container(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 12.0),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(20.0),
          ),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(title,
                          maxLines: 1,
                          style: _t(17.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 2.0),
                    Row(children: [
                      Container(
                        width: 8.0,
                        height: 8.0,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: noDev ? _red : _green),
                      ),
                      const SizedBox(width: 6.0),
                      Flexible(
                        child: Text(sub,
                            maxLines: 1, style: _t(13.0, color: _ink2)),
                      ),
                    ]),
                  ]),
            ),
            const SizedBox(width: 12.0),
            noDev
                ? _qPill('ลองใหม่', () {
                    HapticFeedback.selectionClick();
                    // บัตรเสียบค้างอยู่ = อ่านต่อเลย · ยังไม่เสียบ = กลับไปพร้อมรอบัตร
                    final inserted = _qRdView;
                    setState(() {
                      _qRdDemoNoDev = false;
                      _qRdOnline = true;
                    });
                    if (inserted) _qRead();
                  }, primary: true)
                : _qPill('อ่านบัตร', read, primary: true),
          ]),
        );

    Widget reader(BoxConstraints box) {
      // เครื่อง + บัตรพอดีที่ว่าง (จอเตี้ย/แผ่นล่างสูงขึ้นระหว่างอ่าน = ย่อตาม)
      final w = math.min((box.maxWidth - 32.0) / 1.25,
          (box.maxHeight - 24.0) / 1.14 * _qIsoView.aspect);
      return w < 60.0
          ? const SizedBox.shrink()
          : Center(
              child: GestureDetector(
                // กดค้าง (สาธิต): จำลองเครื่องหลุด / พบเครื่องอีกครั้ง · หน้าบอกทันที ไม่ต้องรอเสียบบัตร
                onLongPress: busy || done || unknown
                    ? null
                    : () => setState(() {
                          _qRdOnline = noDev;
                          _qRdNoDev = false;
                          _qRdDemoNoDev = false;
                          HapticFeedback.heavyImpact();
                        }),
                child: _QSlotScene(
                    stage: done ? 4 : (unknown ? -1 : step),
                    noDevice: noDev && !done && !unknown,
                    width: w,
                    onInsert: read),
              ),
            );
    }

    // แท็บ: ส่งตรวจรายคน | อุบัติเหตุหมู่ (ผู้ใช้ 2026-12-22 "ควรแบ่งเป็น 2 tab bar")
    // แบบเดียวกับแท็บ CC/HPI · แสดงเฉพาะหน้าแรกของแต่ละแท็บ เข้าขั้นถัดไปแล้วซ่อน (ไม่หลุดกลางทาง)
    Widget tab(String label, bool on, VoidCallback onTap) => Expanded(
          child: Semantics(
            button: true,
            selected: on,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (on) return;
                HapticFeedback.selectionClick();
                onTap();
              },
              child: Column(children: [
                Expanded(
                  child: Center(
                    child: Text(label,
                        maxLines: 1,
                        style: _t(15.0,
                            color: on ? _inkTitle : _ink3,
                            weight: on ? FontWeight.w700 : FontWeight.w500)),
                  ),
                ),
                Container(
                    height: 2.5,
                    color: on ? _blue : _blue.withValues(alpha: 0.0)),
              ]),
            ),
          ),
        );
    final bare =
        !_mci.on && !_qHnView && !_qCamOn && !busy && !done && !unknown;
    final tabs = bare ||
        (_mci.on &&
            _mciDoneHns.isEmpty &&
            (_mci.events.isEmpty || _mci.step == 5));
    Widget scene(_PhStage st) => Column(children: [
          Container(
            decoration: BoxDecoration(
              color: tabs ? _panel : _panel.withValues(alpha: 0.0),
              border: Border(
                  bottom: BorderSide(
                      color: tabs ? _line : _line.withValues(alpha: 0.0),
                      width: 0.5)),
            ),
            padding: EdgeInsets.only(top: pad.top + 8.0),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(children: [
                  _qBarBack('ย้อนกลับ', () {
                    HapticFeedback.selectionClick();
                    st.back();
                  }),
                  const SizedBox(width: 12.0),
                  Expanded(
                    // ขั้นรับผู้บาดเจ็บ: ชื่อหน้าอยู่ในแถบบน (ที่เหลือให้กองการ์ดกับฟอร์ม)
                    child: _phBarTitle.contains(st.id)
                        ? Text(st.title, style: _t(17.0, color: _inkTitle))
                        : Opacity(
                            opacity: tabs ? 1.0 : 0.0,
                            child: Text('รับผู้ป่วย',
                                style: _t(17.0, color: _inkTitle)),
                          ),
                  ),
                  if (st.id == 'mci-board' && _mci.sent.isNotEmpty)
                    Tooltip(
                      message: 'ค้นหาให้ญาติ',
                      child: _Press(
                        radius: 100.0,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _mciRelatives();
                          },
                          child: Container(
                            width: 44.0,
                            height: 44.0,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                color: _panel,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: const Color(0xFFDADCE0),
                                    width: 0.5)),
                            child: const Icon(Icons.person_search_rounded,
                                size: 22.0, color: _inkTitle),
                          ),
                        ),
                      ),
                    ),
                  if (st.id == 'mci-tag')
                    if (_mciReceiveParts().curC case final c?)
                      _Press(
                        radius: 100.0,
                        child: GestureDetector(
                          onTap: () => _mciRemove(c),
                          child: Container(
                            height: 36.0,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 14.0),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _panel,
                              borderRadius: BorderRadius.circular(100.0),
                              border: Border.all(color: _line),
                            ),
                            child:
                                Text('ลบรายนี้', style: _t(13.0, color: _ink2)),
                          ),
                        ),
                      ),
                  if (user != null) ...[
                    const SizedBox(width: 8.0),
                    _Press(
                      radius: 100.0,
                      child: GestureDetector(
                        onTap: () => _ptProfileSheet(user),
                        child: CircleAvatar(
                            radius: 22.0,
                            backgroundColor: Colors.white,
                            child: CircleAvatar(
                                radius: 20.0,
                                backgroundImage: AssetImage(user.face))),
                      ),
                    ),
                  ],
                ]),
              ),
              if (tabs)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: SizedBox(
                    height: 48.0,
                    child: Row(children: [
                      tab('ส่งตรวจ', !_mci.on, _mciClose),
                      tab('อุบัติเหตุหมู่', _mci.on, _mciOpen),
                    ]),
                  ),
                ),
            ]),
          ),
          if (!_phBarTitle.contains(st.id)) SizedBox(height: bare ? 8.0 : 20.0),
          // เปลี่ยนหน้า/สลับแท็บ = ขึ้นทันที ไม่มี motion (ผู้ใช้ 2026-12-23)
          // หน้าแรก: หัวข้ออยู่ใน banner ใต้ภาพเครื่องอ่านแล้ว
          if (!bare && st.title.isNotEmpty && !_phBarTitle.contains(st.id)) ...[
            Text(st.title,
                textAlign: TextAlign.center,
                style: _t(26.0,
                    color: _inkTitle, weight: FontWeight.w700, height: 1.25)),
            const SizedBox(height: 4.0),
            Text(st.sub,
                textAlign: TextAlign.center,
                style: _t(14.0, color: _ink2, height: 1.45)),
          ],
          Expanded(
            child: KeyedSubtree(
              key: ValueKey('ph-star-${st.id}'),
              child: LayoutBuilder(builder: (_, box) => st.star(box)),
            ),
          ),
        ]);

    // วิธีอื่น: ภาพชุดเดิม เต็มภาพ ชิดมุมขวาล่างของการ์ด (ขอบภาพจบที่ขอบการ์ดพอดี ไม่ครอบวง)
    // (ผู้ใช้ 2026-12-22 ภาพในวง "รูปโดนตัด" · ของจิ๋ววาดใหม่ "อยากใช้รูปเดิม")
    // การ์ดขาวลอยบนพื้น เงานุ่ม (ผู้ใช้ 2026-12-22 "การ์ดเมนูลอย ๆ ไม่ต้องอยู่ใน bottom sheet")
    BoxDecoration floatDeco(double radius) => BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: const [
            BoxShadow(
                color: Color(0x140B1B3F),
                blurRadius: 18.0,
                offset: Offset(0.0, 6.0))
          ],
        );
    // bento (ผู้ใช้ 2026-12-22 "bento"): ถ่ายภาพบัตรใบสูงซ้าย · สแกนใบหน้าและค้นหา HN ซ้อนขวา
    // สูงตามจอ: จอเตี้ยการ์ดเตี้ยลง ฉากเครื่องอ่านยังเหลือที่
    const bentoGap = 12.0;
    final bentoH =
        (MediaQuery.sizeOf(context).height * 0.275).clamp(188.0, 240.0);
    // [top] = ภาพเริ่มใต้ชื่อเท่านี้ (ภาพชิดขวาล่าง ไม่ทับชื่อ)
    Widget way(int i, String label, Widget art, VoidCallback onTap,
            {double top = 22.0, bool full = false}) =>
        _Press(
          radius: 20.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Container(
              height: double.infinity,
              decoration: floatDeco(22.0),
              clipBehavior: Clip.antiAlias,
              child: Stack(children: [
                // ภาพใต้ชื่อ ชิดขวาล่าง (ไม่ทับชื่อ)
                // [full] = ภาพไม่ชนขอบ ลอยในการ์ดทั้งภาพ
                Positioned(
                    left: 8.0,
                    right: full ? 6.0 : 0.0,
                    top: top,
                    bottom: full ? 2.0 : 0.0,
                    child: art),
                Positioned(
                  left: 14.0,
                  right: 8.0,
                  top: 13.0,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label,
                          maxLines: 1,
                          style: _t(15.0, color: _inkTitle, height: 1.3)),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        );
    Widget cta(String label, VoidCallback onTap) => SizedBox(
          height: 52.0,
          child: FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: _blue,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100.0))),
            onPressed: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Text(label, style: _t(16.0, color: Colors.white)),
          ),
        );
    Widget other(String label) => TextButton(
        onPressed: reset, child: Text(label, style: _t(14.0, color: _ink2)));
    Widget sexPill(String x) => Expanded(
          child: _Press(
            radius: 100.0,
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _regSex = x);
              },
              child: Container(
                height: 44.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _regSex == x ? const Color(0xFFDBE5FC) : _panel,
                  borderRadius: BorderRadius.circular(100.0),
                  border: Border.all(color: _regSex == x ? _blue : _line),
                ),
                child: Text(x,
                    style: _t(14.0, color: _regSex == x ? _blue : _inkTitle)),
              ),
            ),
          ),
        );

    final Widget sheet = unknown
        ? Column(
            key: const ValueKey('q-unknown'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
                Text('ชื่อชั่วคราว', style: _t(13.0, color: _ink3)),
                const SizedBox(height: 2.0),
                Text(_regUnknownName, style: _t(18.0, color: _inkTitle)),
                const SizedBox(height: 2.0),
                Text('HN $_regHn', style: _num(13.0, color: _ink2)),
                const SizedBox(height: 18.0),
                Text('เพศ', style: _t(13.0, color: _ink3)),
                const SizedBox(height: 8.0),
                Row(children: [
                  sexPill('ชาย'),
                  const SizedBox(width: 8.0),
                  sexPill('หญิง'),
                  const SizedBox(width: 8.0),
                  sexPill('ไม่ระบุ'),
                ]),
                const SizedBox(height: 20.0),
                cta('ส่งเข้าคิวคัดกรอง', _qSend),
                other('กลับไปเลือกวิธีอื่น'),
              ])
        : done
            ? Column(
                key: const ValueKey('q-done'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                    _qPersonCard(
                        photo: _regPhoto,
                        name: _regName,
                        hn: _regHn,
                        age: _regDob == null ? null : erAgeOf(_regDob!).$1,
                        cid: _qMaskCid(_regCtl('cid').text),
                        allergy: _regAllergy.join(', ')),
                    const SizedBox(height: 16.0),
                    cta('ส่งเข้าคิวคัดกรอง', _qSend),
                    other('ไม่ใช่ผู้ป่วยรายนี้'),
                  ])
            : busy
                ? Column(
                    key: const ValueKey('q-steps'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                        ..._qReadRows(
                            step: step,
                            pct: _qRdPct,
                            item: _qRdItem,
                            keepBar: true),
                        const SizedBox(height: 8.0),
                        Center(child: _qPill('ยกเลิก', _qReadCancel)),
                      ])
                : Column(
                    key: const ValueKey('q-ways'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                        // สถานะเครื่องอ่าน + ปุ่ม อยู่ใต้ภาพเครื่อง (ผู้ใช้ 2026-12-23 "เอาไว้ล่างรูป")
                        Semantics(liveRegion: true, child: readerBanner()),
                        const SizedBox(height: 20.0),
                        // ทางเลือก: เส้นคั่นซ้ายขวา คำอยู่กลาง (ผู้ใช้ 2026-12-23)
                        Row(children: [
                          const Expanded(
                              child: Divider(
                                  height: 1.0,
                                  thickness: 1.0,
                                  color: Color(0xFFD5DCE6))),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12.0),
                            child: Text('หรือใช้วิธีอื่น',
                                style: _t(14.0, color: _ink2)),
                          ),
                          const Expanded(
                              child: Divider(
                                  height: 1.0,
                                  thickness: 1.0,
                                  color: Color(0xFFD5DCE6))),
                        ]),
                        const SizedBox(height: 16.0),
                        SizedBox(
                          height: bentoH,
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: way(
                                      0, 'ถ่ายภาพบัตร', _qImgPhoto(), _qCamOpen,
                                      top: 44.0),
                                ),
                                const SizedBox(width: bentoGap),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(
                                          child: way(1, 'สแกนใบหน้า',
                                              _qImgFaceFull(), _qFaceOpen,
                                              full: true),
                                        ),
                                        const SizedBox(height: bentoGap),
                                        Expanded(
                                          child: way(2, 'ค้นหา HN',
                                              _qImgHnFull(), _qSearchOpen,
                                              full: true),
                                        ),
                                      ]),
                                ),
                              ]),
                        ),
                        const SizedBox(height: 12.0),
                        DecoratedBox(
                          decoration: floatDeco(20.0),
                          child: Material(
                            color: const Color(0x00FFFFFF),
                            borderRadius: BorderRadius.circular(20.0),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _qUnknownOpen();
                              },
                              // ภาพ = สายรัดข้อมือที่ยังไม่มีชื่อ เข้าชุดกับการ์ดวิธีอื่น
                              // (ผู้ใช้ 2026-12-23 แถวไอคอน + ลูกศร "ไม่เลิศ")
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                    14.0, 8.0, 14.0, 8.0),
                                child: Row(children: [
                                  Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('ไม่ทราบชื่อ',
                                              style:
                                                  _t(15.0, color: _inkTitle)),
                                          Text('ลงทะเบียนก่อน ระบุชื่อทีหลัง',
                                              style: _t(13.0, color: _ink2)),
                                        ]),
                                  ),
                                  const SizedBox(width: 12.0),
                                  const SizedBox(
                                    width: 112.0,
                                    height: 64.0,
                                    child: _QIdle(
                                        period: 4600,
                                        dur: 1900,
                                        delay: 2400,
                                        painter: _QBlankBand.new),
                                  ),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      ]);

    final read0 = (
      id: 'read',
      title: title,
      sub: sub,
      star: reader,
      sheet: sheet,
      back: () {
        if (_qRdView || !_qIntro) return reset();
        _closeRegister();
      },
    );
    // หน้าที่เปิดอยู่: ทุกวิธีใช้ฉากเดียวกัน เปลี่ยนแค่ของชิ้นเอกกับแผ่นล่าง
    final _PhStage st = _mci.on
        ? _phMci()
        : _qHnView
            ? _phFind()
            : _qCamOn
                ? (_qCamFace ? _phFace() : _phCard())
                : read0;
    final float = bare || st.id == 'mci-id-ways' || st.id == 'find';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      // พื้นเรียบสีเดียวกับทุกหน้า (ผู้ใช้ 2026-12-22 ไม่เอาฉากน้ำเงินไล่สี "เอาคลีน ๆ")
      child: ColoredBox(
        color: _phBg,
        child: Stack(children: [
          Column(children: [
            Expanded(child: scene(st)),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                // เมนูเลือกวิธี = การ์ดลอยบนพื้น ไม่มีแผ่น · ขั้นอื่นมีแผ่นขาวขึ้นมา
                color: float ? _panel.withValues(alpha: 0.0) : _panel,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28.0)),
              ),
              padding: EdgeInsets.fromLTRB(
                  16.0,
                  float ? 0.0 : 22.0,
                  16.0,
                  math.max(
                      16.0, MediaQuery.viewPaddingOf(context).bottom + 4.0)),
              child: ConstrainedBox(
                key: ValueKey('ph-sheet-${st.id}'),
                // แผ่นยาว (รายการเยอะ/จอเตี้ย) = เลื่อนในแผ่น ฉากยังเหลือที่
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height *
                        (st.id == 'mci-tag' || st.id == 'mci-check'
                            ? 0.6
                            : 0.56)),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  // เงาการ์ดลอยไม่ถูกตัดที่ขอบ
                  clipBehavior: float ? Clip.none : Clip.hardEdge,
                  child: st.sheet,
                ),
              ),
            ),
          ]),
          if (_mciIdDone case final d? when _mci.on && _mci.step == 4)
            Positioned.fill(child: _mciIdDoneView(d)),
          // ส่งผู้บาดเจ็บสำเร็จ: เขียวเต็มจอ (ภาษาเดียวกับบันทึกสำเร็จ) จนผู้ใช้กดไปต่อ
          if (_mci.on && _mciDoneHns.isNotEmpty)
            Positioned.fill(
              child: _MciSentSuccess(
                key: ValueKey('mci-sent-${_mciDoneHns.join()}'),
                count: _mciDoneHns.length,
                at: _mciDoneAt,
                by: ErSession.instance.user?.name ?? '',
                base: _t(16.0),
                listLabel: 'ดูรายชื่อผู้บาดเจ็บ',
                onList: _mciLeaveDone,
                onMore: () => _mciGo(1),
              ),
            ),
        ]),
      ),
    );
  }

  /// หน้าแรกของการส่งตรวจ: โครงมินิมอล (ทักทาย + การ์ด 2 ใหญ่ 2 เล็ก) ในภาษาของแอป
  /// พื้น _bg · การ์ดขาว _clyCardDeco · ทางหลัก (อ่านบัตร) = การ์ดกรมท่าทึบ · ไอคอนแบบเมนูใบรับรองแพทย์
  /// ป้ายทาง = pill (ปัจจุบัน = ฟ้าอ่อนตัวกรมท่าหนา) · ปุ่มรอง = pill ขาวขอบเทา · ได้ข้อมูลแล้ว (_qLookup) เข้าหน้าคัดกรองทันที
  Widget _qIntroPage() {
    final user = ErSession.instance.user;
    final who = (user?.name ?? '').split(' ').take(2).join(' ');
    final waitN = _patients.where((p) => p.stage == _Stage.triage).length;
    final phone = _ptPhone;
    final pad = MediaQuery.paddingOf(context);

    // การ์ดวิธีดึงข้อมูล: ชื่อ + คำอธิบาย (คงที่) บนซ้าย · ไอคอนวงล่างซ้าย · ทางหลัก = กรมท่า ตัวขาว
    // รายการใน dock (ภาษาเดียวกับรางเมนูซ้ายของแอป): ช่องเท่ากัน ไอคอน + ชื่อ
    // ไม่เลือก = ไอคอนเส้น + ชื่อเทา · เลือกอยู่ = แผ่นกรมท่าทึบ ไอคอนทึบ/ชื่อขาวหนา
    Widget side(IconData icon, String label,
            {bool on = false, IconData? onIcon, VoidCallback? onTap}) =>
        _Press(
          radius: 16.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              width: 80.0,
              height: 58.0,
              decoration: BoxDecoration(
                color: on ? _blue : null,
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(on ? (onIcon ?? icon) : icon,
                        size: 22.0, color: on ? Colors.white : _ink3),
                    const SizedBox(height: 3.0),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label,
                          maxLines: 1,
                          style: _t(10.5,
                              color: on ? Colors.white : _ink3,
                              weight: on ? FontWeight.w700 : FontWeight.w500)),
                    ),
                  ]),
            ),
          ),
        );

    return Material(
      color: phone ? _phBg : _bg,
      child: Stack(children: [
        // พื้นหลัง: ภาพทางเดินโรงพยาบาล (ภาพชุดเดียวกับแอป) เต็มจอ ชิดขวา
        // ทับด้วยสีพื้น _bg ไล่จากทึบซ้าย → โปร่งขวา ตัวหนังสือ/การ์ดยังอ่านชัด ฉากลึกโผล่ฝั่งขวา
        // พื้นหลัง = ภาพทางเดินเดิมขยายละเอียดไว้ในไฟล์ (lanczos 2048 + เพิ่มความคมเล็กน้อย ไม่เบลอ)
        // ภาพต้นฉบับ 768 px ให้ Flutter ขยายเต็มจอเองแล้วแตกเป็นขั้น
        // มือถือ: หัวกรมท่า + พื้นหน้าเรียบแบบหน้าอื่น ไม่มีภาพพื้นหลัง
        if (!phone)
          Positioned.fill(
            child: _QRise(
                delay: 0,
                dy: 0.0,
                scale: 1.06,
                ms: 900,
                child: Image.asset('assets/images/er_intake_bg.jpg',
                    fit: BoxFit.cover, alignment: const Alignment(0.7, 0.0))),
          ),
        if (!phone)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    _bg.withValues(alpha: 0.97),
                    _bg.withValues(alpha: 0.86),
                    _bg.withValues(alpha: 0.4),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),
        SafeArea(
          child: Stack(children: [
            // dock ล่างกลาง (ลอย): ปุ่มเดียว "หน้าหลัก"
            // (รูปผู้ใช้ย้ายไปขวาบนเหนือ bento)
            // มือถือ: ปุ่มกลับอยู่บนหัวหน้าแล้ว
            if (!phone)
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 16.0,
                // การ์ดใหญ่เปิดอยู่ (อ่านบัตร ค้นหา อุบัติเหตุหมู่) มี footer ของตัวเอง = ซ่อน dock
                // (ไม่ให้มีปุ่ม "ย้อนกลับ" สองชุดบนจอเดียว)
                child: IgnorePointer(
                  ignoring: _qRdView || _qHnView || _mci.on || _qCamOn,
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeInOutCubic,
                    offset: Offset(0.0,
                        _qRdView || _qHnView || _mci.on || _qCamOn ? 1.6 : 0.0),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 240),
                      opacity: _qRdView || _qHnView || _mci.on || _qCamOn
                          ? 0.0
                          : 1.0,
                      child: _QRise(
                        delay: 480,
                        dy: 80.0,
                        ms: 620,
                        curve: Curves.easeOutBack,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(6.0),
                            decoration: BoxDecoration(
                              color: _panel,
                              borderRadius: BorderRadius.circular(22.0),
                              border: Border.all(color: _line),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x1A0B1B3F),
                                    blurRadius: 20.0,
                                    offset: Offset(0.0, 6.0)),
                              ],
                            ),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              // ปุ่มเดียว: กลับหน้าหลัก (ย้อนกลับ / ห้องฉุกเฉิน / ส่งตรวจ ซ้ำกันหมด)
                              side(Icons.home_outlined, 'หน้าหลัก',
                                  onTap: _closeRegister),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            // เนื้อหา: เมนู ↔ การ์ดอ่านบัตร แบบต่อเนื่อง: การ์ด "อ่านบัตรประชาชน" ขยายจากตำแหน่งในเมนูเป็นการ์ดใหญ่กลางจอ
            // (เครื่องอ่าน/ป้ายเลื่อนไปที่ใหม่ ชื่อเดิมจาง · การ์ดอื่นจางออก) ปิด = หดกลับที่เดิม · พื้นหลัง/dock คงอยู่
            LayoutBuilder(builder: (context, box) {
              final dw = math.min(940.0, box.maxWidth - 80.0);
              final dh = math.min(540.0, box.maxHeight - 120.0);
              final dst = Rect.fromLTWH(40.0 + (box.maxWidth - 80.0 - dw) / 2,
                  24.0 + (box.maxHeight - 120.0 - dh) / 2, dw, dh);
              final stage = KeyedSubtree(
                key: _qStageKey,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(
                      // มือถือ: อ่านบัตรในฉากเดิม ไม่เปิดหน้าย่อย
                      end:
                          !phone && (_qRdView || _qHnView || _mci.on || _qCamOn)
                              ? 1.0
                              : 0.0),
                  duration: const Duration(milliseconds: 560),
                  curve: Curves.easeInOutCubic,
                  builder: (context, e, _) {
                    // เมนูนิ่งอยู่ = จำตำแหน่งการ์ดอ่านบัตรไว้ (ใช้เป็นจุดเริ่ม/จุดจบของการขยาย)
                    // มือถือ: การ์ดเล็กขยายเป็นการ์ดแท็บเล็ตไม่ลงตัว = จางสลับ (ไม่จำตำแหน่ง)
                    if (e == 0.0 && !phone) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        final rb = _qReadKey.currentContext?.findRenderObject()
                            as RenderBox?;
                        final st = _qStageKey.currentContext?.findRenderObject()
                            as RenderBox?;
                        if (rb != null &&
                            st != null &&
                            rb.hasSize &&
                            st.attached) {
                          _qMorphFrom =
                              rb.localToGlobal(Offset.zero, ancestor: st) &
                                  rb.size;
                        }
                        final hb = _qHnKey.currentContext?.findRenderObject()
                            as RenderBox?;
                        if (hb != null &&
                            st != null &&
                            hb.hasSize &&
                            st.attached) {
                          _qMorphFromHn =
                              hb.localToGlobal(Offset.zero, ancestor: st) &
                                  hb.size;
                        }
                        final fb = _qFaceKey.currentContext?.findRenderObject()
                            as RenderBox?;
                        if (fb != null &&
                            st != null &&
                            fb.hasSize &&
                            st.attached) {
                          _qMorphFromFace =
                              fb.localToGlobal(Offset.zero, ancestor: st) &
                                  fb.size;
                        }
                        final cb = _qCamKey.currentContext?.findRenderObject()
                            as RenderBox?;
                        if (cb != null &&
                            st != null &&
                            cb.hasSize &&
                            st.attached) {
                          _qMorphFromCam =
                              cb.localToGlobal(Offset.zero, ancestor: st) &
                                  cb.size;
                        }
                        final mb = _qMciKey.currentContext?.findRenderObject()
                            as RenderBox?;
                        if (mb != null &&
                            st != null &&
                            mb.hasSize &&
                            st.attached) {
                          _qMorphFromMci =
                              mb.localToGlobal(Offset.zero, ancestor: st) &
                                  mb.size;
                        }
                      });
                    }
                    // การ์ดต้นทางของการขยาย (อุบัติเหตุหมู่ขยายจากเมนูเฉพาะหน้าแรก · กลุ่มที่เปิดจากแผงรายชื่อ = จางเข้า)
                    final from = switch (_qKind) {
                      'hn' => _qMorphFromHn,
                      'cam' => _qMorphFromCam,
                      'face' => _qMorphFromFace,
                      'mci' => _mci.step == 5 ? _qMorphFromMci : null,
                      _ => _qMorphFrom,
                    };
                    return Stack(
                        clipBehavior: phone ? Clip.none : Clip.hardEdge,
                        children: [
                          // มือถือ: หัวกรมท่ายาวขึ้นไปหลังแถบสถานะ (นอกขอบ SafeArea)
                          if (phone && e < 1.0)
                            Positioned(
                              left: 0.0,
                              right: 0.0,
                              top: -pad.top,
                              bottom: -pad.bottom,
                              child: IgnorePointer(
                                ignoring: e > 0.0,
                                child: Opacity(
                                    opacity: (1.0 - e * 1.8).clamp(0.0, 1.0),
                                    child: _qIntroPhone(pad, user)),
                              ),
                            ),
                          // เมนูคงอยู่ตลอด (ซ่อนเมื่อขยายเต็ม) = ไม่เล่น motion เปิดหน้าซ้ำตอนหดกลับ
                          if (!phone)
                            TickerMode(
                              enabled: e < 1.0,
                              child: Offstage(
                                offstage: e >= 1.0,
                                child: IgnorePointer(
                                  ignoring: e > 0.0,
                                  child: Opacity(
                                    opacity: (1.0 - e * 1.8).clamp(0.0, 1.0),
                                    child: Padding(
                                      // จอแคบกว่า bento (แท็บเล็ตแนวตั้ง) = เว้นขอบข้าง
                                      padding: EdgeInsets.fromLTRB(
                                          box.maxWidth < 868.0 ? 24.0 : 0.0,
                                          0.0,
                                          box.maxWidth < 868.0 ? 24.0 : 0.0,
                                          70.0),
                                      child: Center(
                                        child: SizedBox(
                                          width: 820.0,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              // ทักทาย: ชื่อ (รอง) · จำนวนรอคัดกรอง (หลัก ตัวเลขกรมท่า)
                                              // รูปผู้ใช้อยู่ขวาสุด ชิดขอบขวาของ bento (ย้ายออกจาก dock)
                                              Row(children: [
                                                Expanded(
                                                  child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        _QRise(
                                                          delay: 120,
                                                          child: Text(
                                                              'สวัสดี $who',
                                                              style: _t(20.0,
                                                                  color: _ink2,
                                                                  weight:
                                                                      FontWeight
                                                                          .w500)),
                                                        ),
                                                        const SizedBox(
                                                            height: 2.0),
                                                        _QRise(
                                                          delay: 200,
                                                          child: Text.rich(
                                                              waitN > 0
                                                                  ? TextSpan(
                                                                      children: [
                                                                          const TextSpan(
                                                                              text: 'มีผู้ป่วยรอคัดกรอง '),
                                                                          TextSpan(
                                                                              text: '$waitN',
                                                                              style: const TextStyle(color: _blue)),
                                                                          const TextSpan(
                                                                              text: ' ราย'),
                                                                        ])
                                                                  : const TextSpan(
                                                                      text:
                                                                          'ยังไม่มีผู้ป่วยรอคัดกรอง'),
                                                              style: _t(28.0,
                                                                  color:
                                                                      _inkTitle,
                                                                  weight:
                                                                      FontWeight
                                                                          .w700)),
                                                        ),
                                                      ]),
                                                ),
                                                if (user != null)
                                                  _QRise(
                                                    delay: 200,
                                                    child: Tooltip(
                                                      message: user.name,
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(2.0),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: _panel,
                                                          shape:
                                                              BoxShape.circle,
                                                          border: Border.all(
                                                              color: _line),
                                                          boxShadow: const [
                                                            BoxShadow(
                                                                color: Color(
                                                                    0x140B1B3F),
                                                                blurRadius:
                                                                    12.0,
                                                                offset: Offset(
                                                                    0.0, 4.0)),
                                                          ],
                                                        ),
                                                        child: CircleAvatar(
                                                            radius: 24.0,
                                                            backgroundImage:
                                                                AssetImage(
                                                                    user.face)),
                                                      ),
                                                    ),
                                                  ),
                                              ]),
                                              const SizedBox(height: 28.0),
                                              // วิธีดึงข้อมูล 4 ทาง แบบ bento (อ่านบัตร · ถ่ายภาพบัตร ใหญ่ | สแกนหน้า / ค้นหา HN เล็กซ้อน)
                                              // ทุกใบ = การ์ดหัวเว้าแบบแฟ้ม (ป้ายในแถบแฟ้ม · ปุ่ม › · ชื่อ) ภาพประกอบไม่มีพื้นสี
                                              SizedBox(
                                                height: 330.0,
                                                child: Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .stretch,
                                                    children: [
                                                      Expanded(
                                                        flex: 5,
                                                        child: _QRise(
                                                          delay: 320,
                                                          dy: 26.0,
                                                          scale: 0.96,
                                                          // ระหว่างขยาย = ซ่อนตัวจริง (การ์ดที่ขยายวาดแทน)
                                                          child: Opacity(
                                                            key: _qReadKey,
                                                            opacity: e > 0.0 &&
                                                                    _qKind ==
                                                                        'read'
                                                                ? 0.0
                                                                : 1.0,
                                                            child: _qMethodCard(
                                                                tag:
                                                                    _qReaderTag(),
                                                                tagW: _qRdOnline
                                                                    ? _qTagW(
                                                                        'เครื่องอ่านพร้อม',
                                                                        lead:
                                                                            true)
                                                                    : _qTagW(
                                                                        'ไม่พบเครื่องอ่าน'),
                                                                title:
                                                                    'อ่านบัตรประชาชน',
                                                                image:
                                                                    _qImgReader(),
                                                                onTap:
                                                                    _qReadOpen,
                                                                // ไม่พบเครื่องอ่าน = ปิดใช้ช่องนี้ (ไปใช้กล้องหรือค้นหาแทน)
                                                                enabled:
                                                                    _qRdOnline,
                                                                // กดค้าง (สาธิต): พร้อม = จำลองไม่พบเครื่อง · ปิดอยู่ = ตรวจพบเครื่องอีกครั้ง
                                                                onLong: () => _qRdOnline
                                                                    ? _qReadOpen(
                                                                        noDevice:
                                                                            true)
                                                                    : setState(() =>
                                                                        _qRdOnline =
                                                                            true)),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                          width: 12.0),
                                                      Expanded(
                                                        flex: 5,
                                                        // ถ่ายภาพบัตร (บน) · ลงทะเบียนส่งตรวจอุบัติเหตุหมู่ (ล่าง) = bento ย่อยแบบคอลัมน์ขวา
                                                        child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .stretch,
                                                            children: [
                                                              Expanded(
                                                                child: _QRise(
                                                                  delay: 400,
                                                                  dy: 26.0,
                                                                  scale: 0.96,
                                                                  // ระหว่างขยาย = ซ่อนตัวจริง (การ์ดที่ขยายวาดแทน)
                                                                  child: Opacity(
                                                                      key:
                                                                          _qCamKey,
                                                                      opacity: e > 0.0 &&
                                                                              _qKind ==
                                                                                  'cam'
                                                                          ? 0.0
                                                                          : 1.0,
                                                                      child: _qMethodCard(
                                                                          compact:
                                                                              true,
                                                                          lines:
                                                                              2,
                                                                          tag: _qTag(
                                                                              'ใช้กล้องของเครื่องนี้'),
                                                                          tagW: _qTagW(
                                                                              'ใช้กล้องของเครื่องนี้'),
                                                                          title:
                                                                              'ถ่ายภาพบัตรประชาชน',
                                                                          image:
                                                                              _qImgPhoto(),
                                                                          onTap:
                                                                              _qCamOpen)),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                  height: 12.0),
                                                              Expanded(
                                                                child: _QRise(
                                                                  delay: 440,
                                                                  dy: 26.0,
                                                                  scale: 0.96,
                                                                  // ชื่อเมนูตาม HOSxP: ลงทะเบียนส่งตรวจอุบัติเหตุหมู่
                                                                  // ระหว่างขยาย = ซ่อนตัวจริง (การ์ดที่ขยายวาดแทน)
                                                                  child: Opacity(
                                                                      key:
                                                                          _qMciKey,
                                                                      opacity: e > 0.0 &&
                                                                              _qKind ==
                                                                                  'mci' &&
                                                                              _mci.step ==
                                                                                  5
                                                                          ? 0.0
                                                                          : 1.0,
                                                                      child: _qMethodCard(
                                                                          compact:
                                                                              true,
                                                                          tag: _qTag(
                                                                              _mciTagLabel),
                                                                          tagW: _qTagW(
                                                                              _mciTagLabel),
                                                                          title:
                                                                              'อุบัติเหตุหมู่',
                                                                          image:
                                                                              _mciArt(),
                                                                          imageW:
                                                                              _mciCardArtW,
                                                                          imageOut:
                                                                              _mciCardArtOut,
                                                                          onTap:
                                                                              _mciOpen)),
                                                                ),
                                                              ),
                                                            ]),
                                                      ),
                                                      const SizedBox(
                                                          width: 12.0),
                                                      Expanded(
                                                        flex: 4,
                                                        child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .stretch,
                                                            children: [
                                                              Expanded(
                                                                child: _QRise(
                                                                  delay: 480,
                                                                  dy: 26.0,
                                                                  scale: 0.96,
                                                                  // ระหว่างขยาย = ซ่อนตัวจริง (การ์ดที่ขยายวาดแทน)
                                                                  child: Opacity(
                                                                      key:
                                                                          _qFaceKey,
                                                                      opacity: e > 0.0 &&
                                                                              _qKind ==
                                                                                  'face'
                                                                          ? 0.0
                                                                          : 1.0,
                                                                      child: _qMethodCard(
                                                                          compact:
                                                                              true,
                                                                          tag: _qTag(
                                                                              'สำหรับผู้ป่วยที่มีในระบบ'),
                                                                          tagW: _qTagW(
                                                                              'สำหรับผู้ป่วยที่มีในระบบ'),
                                                                          title:
                                                                              'สแกนใบหน้า',
                                                                          image: _qImgFace(
                                                                              _faceUrl(_patients.first.hn),
                                                                              small: true),
                                                                          onTap: _qFaceOpen)),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                  height: 12.0),
                                                              Expanded(
                                                                child: _QRise(
                                                                  delay: 560,
                                                                  dy: 26.0,
                                                                  scale: 0.96,
                                                                  child: Opacity(
                                                                      key:
                                                                          _qHnKey,
                                                                      opacity: e > 0.0 &&
                                                                              _qKind ==
                                                                                  'hn'
                                                                          ? 0.0
                                                                          : 1.0,
                                                                      child: _qMethodCard(
                                                                          compact:
                                                                              true,
                                                                          tag: _qTag(
                                                                              'พิมพ์ค้นหา'),
                                                                          tagW: _qTagW(
                                                                              'พิมพ์ค้นหา'),
                                                                          title:
                                                                              'ค้นหาโดย HN',
                                                                          lines:
                                                                              2,
                                                                          image: _qImgHn(
                                                                              _faceUrl(_patients.first.hn),
                                                                              small: true),
                                                                          onTap: _qSearchOpen)),
                                                                ),
                                                              ),
                                                            ]),
                                                      ),
                                                    ]),
                                              ),
                                              const SizedBox(height: 16.0),
                                              // ทางลัดผู้ป่วยไม่ทราบชื่อ (ปุ่มรอง pill ขาวขอบเทา)
                                              _QRise(
                                                  delay: 640,
                                                  child: Row(children: [
                                                    _Press(
                                                      radius: 100.0,
                                                      child: GestureDetector(
                                                        onTap: _qUnknownOpen,
                                                        child: Container(
                                                          height: 40.0,
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal:
                                                                      16.0),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: _panel,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        100.0),
                                                            border: Border.all(
                                                                color: _line),
                                                          ),
                                                          child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: [
                                                                const Icon(
                                                                    Icons
                                                                        .person_off_outlined,
                                                                    size: 18.0,
                                                                    color:
                                                                        _ink2),
                                                                const SizedBox(
                                                                    width: 6.0),
                                                                Text(
                                                                    'ไม่ทราบชื่อ ลงทะเบียนก่อน',
                                                                    style: _t(
                                                                        13.0,
                                                                        color:
                                                                            _inkTitle,
                                                                        weight:
                                                                            FontWeight.w600)),
                                                              ]),
                                                        ),
                                                      ),
                                                    ),
                                                  ])),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          // ยังไม่รู้ตำแหน่งการ์ดในเมนู (เช่น เปิดค้างไว้ก่อน reload) = จางสลับแทนการขยาย
                          if (e > 0.0 && e < 1.0)
                            _qKind == 'mci'
                                ? (from != null
                                    ? _qMorphMci(from, dst, e)
                                    // เปิดกลุ่มจากแผงรายชื่อ (ไม่มีการ์ดต้นทาง) = จางเข้าพร้อมขยายนิด
                                    : Opacity(
                                        opacity: e,
                                        child: Transform.scale(
                                            scale: 0.96 + 0.04 * e,
                                            child: _mci.step == 5
                                                ? _mciIntroView()
                                                : _mciView())))
                                : _qKind == 'cam' || _qKind == 'face'
                                    ? (from == null
                                        ? Opacity(
                                            opacity: e, child: _qCamPage())
                                        : _qMorphCam(from, dst, e))
                                    : _qKind == 'hn'
                                        ? (_qMorphFromHn == null
                                            ? Opacity(
                                                opacity: e,
                                                child: _qSearchView())
                                            : _qMorphHn(_qMorphFromHn!, dst, e))
                                        : (_qMorphFrom == null
                                            ? Opacity(
                                                opacity: e,
                                                child: _qReadingView())
                                            : _qMorphCard(
                                                _qMorphFrom!, dst, e)),
                          // คอลัมน์ขวาของการ์ดใหญ่ จางเข้า/ออกครึ่งหลังของการขยาย ตัดตามขอบการ์ดที่กำลังโต
                          // (ตอนเปิดเสร็จ = หน้าจริงตรงตำแหน่งเดิม ไม่มีเนื้อหาโผล่ทีหลัง · ตอนปิด = ค่อย ๆ จางออก ไม่หายวับ)
                          if (e > 0.0 && e < 1.0 && from != null)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: ClipRect(
                                  clipper: _QRectClip(Rect.lerp(from, dst, e)!),
                                  child: Opacity(
                                    opacity: ((e - 0.5) / 0.5).clamp(0.0, 1.0),
                                    child: switch (_qKind) {
                                      'hn' => _qSearchView(rightOnly: true),
                                      'mci' => _mciIntroView(rightOnly: true),
                                      'cam' ||
                                      'face' =>
                                        _qCamPage(rightOnly: true),
                                      _ => _qReadingView(rightOnly: true),
                                    },
                                  ),
                                ),
                              ),
                            ),
                          if (e >= 1.0)
                            _qKind == 'mci'
                                // หน้าแรก (การ์ดแบบอ่านบัตร) ↔ การ์ดกลุ่ม = จางสลับ
                                ? AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 320),
                                    child: _mci.step == 5
                                        ? _mciIntroView()
                                        : _mciView())
                                : _qKind == 'cam' || _qKind == 'face'
                                    ? _qCamPage()
                                    : _qKind == 'hn'
                                        ? _qSearchView()
                                        : _qReadingView(),
                        ]);
                  },
                ),
              );
              // มือถือมีแผ่นพิมพ์ของตัวเองแล้ว
              return phone
                  ? stage
                  : _KbLift(
                      // ค้นหา: เผื่อการ์ดผลใต้ช่องให้เห็นครบ รวมป้ายแพ้ยา
                      below: _qHnView ? 164.0 : 24.0,
                      child: stage);
            }),
          ]),
        ),
      ]),
    );
  }

  Widget _quickRegisterPage() {
    // มือถือ: ทั้งการรับผู้ป่วยอยู่ในฉากเดียว (ยืนยันตัวตน → ส่งเข้าคิวคัดกรอง)
    // ฟอร์มด้านล่างเป็นแบบแท็บเล็ต จอแคบวาดไม่ได้ · คัดกรองต่อในเมนูพยาบาลของผู้ป่วย
    if (_ptPhone) {
      // พื้นสว่างเต็มจอ = แถบสถานะตัวเข้มเสมอ (หน้าข้างใต้เป็นหัวกรมท่า ใช้ตัวขาว)
      return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark, child: _qIntroPage());
    }
    if (_qIntro) return _qIntroPage();
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    final (sug, why) = _triAdvise();
    final level = _triPick ?? sug;

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // อ่านบัตรแล้วซ่อนบัตร (ชื่อ เลขบัตร อยู่ใน header แล้ว)
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          // ไม่ทราบชื่อ = ไม่มีบัตรให้แสดง (ชื่อชั่วคราวอยู่ใน header และข้อมูลผู้ป่วยแล้ว)
          child: _qFound || _regUnknown
              ? const SizedBox(width: double.infinity)
              : _qIdCard(),
        ),
      ],
    );

    // -------------------------------------------- ขวา: stacked cards ตามลำดับงาน
    // bento: ช่องแคบข้างข้อมูลผู้ป่วย ตัวเลือกเรียงลง
    // สภาพผู้ป่วย: แถวเดียว 5 ช่อง (อยู่ในการ์ดการเข้าห้องฉุกเฉิน)
    final arrive = _qGrid(
        5,
        [
          // ชื่อเต็มไม่ตัดคำ: ไม่ใส่ไอคอนในแถวนี้
          for (final (l, _) in _qArrivals)
            _qOpt(l, null, _qArrive == l, () => _qSetArrive(l), h: 44.0),
        ],
        gap: 6.0);

    final who = _qCard(
      'ข้อมูลผู้ป่วย',
      sum: [
        if (_regName.isNotEmpty) _regName,
        if (_qFound || ((_qNew || _regUnknown) && _regHn.isNotEmpty))
          'HN $_regHn',
        if (_regAllergy.isNotEmpty) 'แพ้ ${_regAllergy.join(', ')}',
      ].join('  '),
      done: _regReady,
      count: _qFound
          ? 'พบใน HOSxP  HN $_regHn'
          : _qNew
              ? 'ผู้ป่วยใหม่ ไม่มีประวัติใน HOSxP'
              : _regUnknown
                  ? 'ไม่ทราบตัวตน ลงทะเบียนด้วยชื่อชั่วคราว'
                  : null,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // รูปหน้าที่ถ่ายไว้ตอนรับ (ยังไม่ทราบชื่อ)
          if (_qShot != null)
            Container(
              margin: const EdgeInsets.only(bottom: 10.0),
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: _panelSoft,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8.0),
                  child: Image.file(File(_qShot!),
                      width: 56.0, height: 56.0, fit: BoxFit.cover),
                ),
                const SizedBox(width: 10.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('รูปหน้าผู้ป่วย เก็บในเคสแล้ว',
                          style: _t(12.5,
                              color: _inkTitle, weight: FontWeight.w600)),
                      Text('ใช้ยืนยันตัวตนภายหลัง เมื่อรู้ชื่อหรือญาติมาถึง',
                          style:
                              _t(11.0, color: _ink3, weight: FontWeight.w500)),
                    ],
                  ),
                ),
              ]),
            ),
          // ข้อมูลที่มีอยู่แล้ว (บัตร/HIS): แถวอ่านอย่างเดียว แตะ ✎ เพื่อแก้
          if (_qFound) ...[
            _qRow('ชื่อ-สกุล', _regName, src: 'จากบัตรประชาชน'),
            _qRow('เลขประจำตัวประชาชน', _qMaskCid(_regCtl('cid').text)),
            _qRow(
                'วันเกิด',
                _regDob == null
                    ? ''
                    : '${_thDate(_regDob!)}  (${_regAge(_regDob!)})'),
            _qRow('เพศ', _regSex ?? ''),
            _qRow('HN', _regHn, src: 'จาก HOSxP'),
            // แพ้ยาจาก HOSxP: แก้/เพิ่มได้ ตรวจสอบกับผู้ป่วยอีกครั้ง
            _qAllergyRow(),
            _qRow('สิทธิการรักษา', 'UC (บัตรทอง)'),
            _qRow('โรคประจำตัว',
                _regUnder.isEmpty ? 'ยังไม่มีข้อมูล' : _regUnder.join(', ')),
            _qRow('มาล่าสุด', '12 ส.ค. 2567  OPD', last: true),
            const SizedBox(height: 16.0),
          ],
          // อ่านบัตรแล้ว: ชื่อ วันเกิด เพศ อยู่บนบัตรแล้ว ไม่กรอกซ้ำ เหลือเบอร์โทร
          // ข้อมูลที่ต้องกรอก/ยืนยัน: ป้ายชื่อเหนือช่อง + ช่องกรอก
          if (_qFound)
            _qField('phone', 'เบอร์โทรศัพท์ที่ติดต่อได้',
                icon: Icons.phone_rounded,
                kb: TextInputType.phone,
                helper: 'ยืนยันกับผู้ป่วยหรือญาติ แก้ได้ถ้าเปลี่ยนเบอร์')
          // ผู้ป่วยใหม่ (มีบัตร ไม่มีใน HOSxP): ข้อมูลบนบัตร = แถวอ่าน · ที่เหลือกรอก
          else if (_qNew) ...[
            _qRow('ชื่อ-สกุล', _regName, src: 'จากบัตรประชาชน'),
            _qRow('เลขประจำตัวประชาชน', _qMaskCid(_regCtl('cid').text)),
            _qRow(
                'วันเกิด',
                _regDob == null
                    ? ''
                    : '${_thDate(_regDob!)}  (${_regAge(_regDob!)})'),
            _qRow('เพศ', _regSex ?? ''),
            _qRow(
                'ที่อยู่ตามบัตร',
                '${_regCtl('addr').text} ต.${_regCtl('addr_tam').text} '
                    'อ.${_regCtl('addr_amp').text} จ.${_regCtl('addr_prov').text}'),
            const SizedBox(height: 20.0),
            Text('ที่อยู่ปัจจุบัน',
                style: _t(15.0, color: _inkTitle, weight: FontWeight.w600)),
            Padding(
              padding: const EdgeInsets.only(top: 2.0, bottom: 4.0),
              child: Text('เติมจากที่อยู่ตามบัตรให้แล้ว แก้ได้ถ้าย้ายที่อยู่',
                  style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
            ),
            _qEditRow('addr', 'บ้านเลขที่ หมู่ ซอย ถนน', 'กรอกที่อยู่'),
            _qEditRow('addr_tam', 'ตำบล / แขวง', 'กรอกตำบล'),
            _qEditRow('addr_amp', 'อำเภอ / เขต', 'กรอกอำเภอ'),
            _qEditRow('addr_prov', 'จังหวัด', 'กรอกจังหวัด'),
            _qEditRow('addr_zip', 'รหัสไปรษณีย์', 'กรอกรหัส',
                kb: TextInputType.number),
            // ข้อมูลที่ต้องกรอกเพิ่ม: ชื่อซ้าย | ช่องกรอกขวา
            const SizedBox(height: 20.0),
            _qEditRow('phone', 'เบอร์โทรศัพท์ *', 'กรอกเบอร์โทร',
                kb: TextInputType.phone),
            _qAllergyRow(),
            _qPickRow('job', 'อาชีพ', _qMaster('er_occupation')),
            _qChipRow(
                'blood', 'หมู่เลือด', const ['A', 'B', 'AB', 'O', 'ไม่ทราบ']),
            _qPickRow('ethnic', 'เชื้อชาติ', _qMaster('er_nationality')),
            _qPickRow('nation', 'สัญชาติ', _qMaster('er_nationality')),
            _qPickRow('religion', 'ศาสนา',
                _FeaturesRegisterRegisterPagePart._regChoices['religion']!),
            _qChipRow('marital', 'สถานภาพ',
                _FeaturesRegisterRegisterPagePart._regChoices['marital']!,
                last: true),
          ]
          // ไม่มีบัตร: กรอกเองทั้งหมด (floating label)
          else ...[
            // ไม่ทราบชื่อ: แถวแบบเดียวกันทั้งการ์ด (ชื่อซ้าย | ค่าขวา เส้นคั่น) ไม่ปนช่องกรอกหลายแบบ
            // อายุ = ช่วงวัย (ไม่รู้วันเกิด) · ไม่มีช่องชื่อ-สกุล
            if (_regUnknown) ...[
              _qRow('ชื่อชั่วคราว', _regName, src: 'แก้ได้เมื่อทราบตัวตน'),
              // HN ออกให้อัตโนมัติตั้งแต่เปิดลงทะเบียน (ผู้ใช้ 2026-11-27 "เจนมาเองโดย default ไม่ต้องมีปุ่ม")
              _qRow('HN', _regHn,
                  src: 'ออกให้อัตโนมัติ ใช้สั่งการรักษาได้ทันที'),
              _qChoiceRow('เพศ *', const ['ชาย', 'หญิง', 'ไม่ระบุ'], _regSex,
                  (v) => setState(() => _regSex = v)),
              _qChipRow('age_band', 'อายุโดยประมาณ',
                  const ['เด็ก', 'ผู้ใหญ่', 'สูงอายุ']),
              _qEditRow('phone', 'เบอร์ผู้นำส่งหรือญาติ', 'กรอกเบอร์โทร',
                  kb: TextInputType.phone, last: true),
            ] else ...[
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: _qField('name', 'ชื่อ-สกุล *')),
                const SizedBox(width: 12.0),
                Expanded(
                  flex: 2,
                  child: _qField('phone', 'เบอร์โทรศัพท์',
                      icon: Icons.phone_rounded, kb: TextInputType.phone),
                ),
              ]),
              const SizedBox(height: 14.0),
              _qRow(
                  'วันเกิด',
                  _regDob == null
                      ? 'แตะเพื่อเลือก'
                      : '${_thDate(_regDob!)}  (${_regAge(_regDob!)})',
                  onEdit: _regPickDob),
              const SizedBox(height: 12.0),
              Text('เพศ *',
                  style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
              const SizedBox(height: 6.0),
              _regSeg(const ['ชาย', 'หญิง', 'ไม่ระบุ'], _regSex,
                  (v) => setState(() => _regSex = v)),
            ],
          ],
        ],
      ),
    );

    final cc = _qCcCard();

    final informant = _qCard(
      'ผู้แจ้งข้อมูล',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 2 × 2 (อยู่คอลัมน์ซ้ายใต้บัตร)
          for (final row in const [
            [
              ('ผู้ป่วยเอง', Icons.person_rounded),
              ('ญาติ', Icons.family_restroom_rounded)
            ],
            [
              ('เจ้าหน้าที่ EMS', Icons.medical_services_rounded),
              ('อื่น ๆ', Icons.more_horiz_rounded)
            ],
          ]) ...[
            if (row !=
                const [
                  ('ผู้ป่วยเอง', Icons.person_rounded),
                  ('ญาติ', Icons.family_restroom_rounded)
                ])
              const SizedBox(height: 8.0),
            Row(children: [
              for (final (i, (l, ic)) in row.indexed) ...[
                if (i > 0) const SizedBox(width: 8.0),
                Expanded(
                    child: _qOpt(l, ic, _qInformant == l,
                        () => setState(() => _qInformant = l),
                        h: 42.0)),
              ],
            ]),
          ],
          // ผู้แจ้งไม่ใช่ผู้ป่วย: แถวแบบเดียวกับการ์ดอื่น (ชื่อซ้าย | พิมพ์ในแถวขวา)
          if (_qInformant != 'ผู้ป่วยเอง') ...[
            const SizedBox(height: 6.0),
            _qEditRow('inf_name', 'ชื่อผู้แจ้ง', 'กรอกชื่อผู้แจ้ง'),
            _qEditRow('inf_phone', 'เบอร์โทรผู้แจ้ง', 'กรอกเบอร์โทร',
                kb: TextInputType.phone, last: true),
          ],
        ],
      ),
    );

    final page = Material(
      color: _panel,
      child: Column(children: [
        Container(
          height: 58.0,
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          decoration: const BoxDecoration(
            color: _panel,
            border: Border(bottom: BorderSide(color: _line)),
          ),
          // ซ้าย: กลับ + โปรไฟล์ผู้ป่วย · ขวา: ทางลัดระบุตัวตน
          child: Stack(alignment: Alignment.center, children: [
            Row(children: [
              _topIcon(Icons.arrow_back_rounded, false, _closeRegister),
              const SizedBox(width: 12.0),
              // โปรไฟล์ผู้ป่วยใช้พื้นที่ที่เหลือทั้งหมด
              Expanded(child: _qProfileHeader()),
              const SizedBox(width: 12.0),
              // ปุ่มหลักขวาบน (แคปซูลกรมท่า): ตรวจทานก่อนส่ง / ส่งเข้าคิวคัดกรอง
              // หน้าสรุป = ปุ่มส่งตรวจอยู่ล่างแผง ESI ขวา (ไม่ซ้ำขวาบน)
              if (_qTab != 'สรุป')
                _Press(
                  radius: 100.0,
                  child: GestureDetector(
                    // นอกหน้าสรุป = ไปตรวจทานที่หน้าสรุปก่อน · ในหน้าสรุป = ส่งจริง
                    onTap: !_regReady
                        ? null
                        : _qTab == 'สรุป'
                            // ผู้ป่วยในคิว = อัปเดตรายเดิม · ลงทะเบียนใหม่ = ส่งเข้าระบบ
                            ? () => _triP != null && level != null
                                ? _triSend(level)
                                : _qSend(esi: level)
                            : () {
                                HapticFeedback.selectionClick();
                                setState(() => _qTab = 'สรุป');
                              },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 40.0,
                      padding: const EdgeInsets.symmetric(horizontal: 22.0),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _regReady ? _blue : _line,
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(
                            _qTab != 'สรุป'
                                ? 'ตรวจทานก่อนส่ง'
                                : level == null
                                    ? 'ส่งเข้าคิวคัดกรอง'
                                    : 'ส่งตรวจ',
                            style: _t(13.5,
                                color: _regReady ? Colors.white : _ink3,
                                weight: FontWeight.w700)),
                        const SizedBox(width: 6.0),
                        Icon(Icons.arrow_forward_rounded,
                            size: 18.0,
                            color: _regReady ? Colors.white : _ink3),
                      ]),
                    ),
                  ),
                ),
              const SizedBox(width: 12.0),
            ]),
          ]),
        ),
        Expanded(
          child: DecoratedBox(
            decoration: const BoxDecoration(color: _panel),
            // ขั้นแรก: อ่านบัตรอย่างเดียว · อ่านแล้ว (หรือไม่ทราบชื่อ) ฟอร์มค่อยเลื่อนเข้ามา
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 360),
              switchInCurve: Curves.easeOutCubic,
              // ชิดบน (ค่าเริ่มต้นจัดกลาง ทำให้มีช่องว่างเหนือฟอร์ม)
              layoutBuilder: (cur, prev) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...prev, if (cur != null) cur]),
              transitionBuilder: (c, an) => FadeTransition(
                opacity: an,
                child: SlideTransition(
                  position:
                      Tween(begin: const Offset(0.0, 0.03), end: Offset.zero)
                          .animate(an),
                  child: c,
                ),
              ),
              child: KeyedSubtree(
                key: const ValueKey('form'),
                child: Padding(
                  padding: EdgeInsets.only(bottom: kb),
                  // Figma 356-178: แท็บแนวตั้งซ้าย + แผงเนื้อหาเดียว
                  child: _qTabsBody(
                      who,
                      cc,
                      arrive,
                      left,
                      informant,
                      _triEsiPanel(sug, why, level,
                          // ปุ่มส่งตรวจล่างแผงขวา: ส่งหลังเลือกแพทย์เวรเสร็จ
                          footer: SizedBox(
                            width: double.infinity,
                            height: 48.0,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: _blue,
                                disabledBackgroundColor: _line,
                                shape: const StadiumBorder(),
                              ),
                              onPressed: !_regReady
                                  ? null
                                  : () => _triP != null && level != null
                                      ? _triSend(level)
                                      : _qSend(esi: level),
                              icon: const Icon(Icons.check_rounded,
                                  size: 20.0, color: Colors.white),
                              label: Text(
                                  level == null
                                      ? 'ส่งเข้าคิวคัดกรอง'
                                      : 'ส่งตรวจ',
                                  style: _t(15.0,
                                      color: Colors.white,
                                      weight: FontWeight.w700)),
                            ),
                          ),
                          // เปลี่ยนระดับเองอยู่บนสุดแล้ว การ์ดเริ่มต่อจากนั้น
                          cardTop: 0.0)),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
    if (!_srDebug) return page;
    return Stack(children: [
      page,
      Positioned(left: 16.0, bottom: 90.0, width: 360.0, child: _srDebugger()),
    ]);
  }

  /// ตัวปรับมุม/ขนาด/ตำแหน่งไซเรน 3D (debug)
  Widget _srDebugger() {
    final p = _srPose, b = _srBox;
    Widget sl(
            String k, double v, double min, double max, ValueChanged<double> on,
            {int dp = 2, Color? c}) =>
        Row(children: [
          SizedBox(
              width: 36.0,
              child: Text(k,
                  style: _t(11.0,
                      color: c ?? _inkTitle, weight: FontWeight.w700))),
          Expanded(
            child: Slider(
                value: v.clamp(min, max), min: min, max: max, onChanged: on),
          ),
          SizedBox(
              width: 44.0,
              child: Text(v.toStringAsFixed(dp),
                  textAlign: TextAlign.right, style: _num(10.5, color: _ink2))),
        ]);
    return Material(
      elevation: 8.0,
      borderRadius: BorderRadius.circular(12.0),
      color: _panel,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12.0, 6.0, 8.0, 8.0),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Text('Siren 3D (debug)',
                style: _t(12.0, color: _inkTitle, weight: FontWeight.w700)),
            const Spacer(),
            TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(
                      text:
                          'pose (${p.$1.toStringAsFixed(2)}, ${p.$2.toStringAsFixed(2)}, '
                          '${p.$3.toStringAsFixed(2)}, ${p.$4.toStringAsFixed(2)}) '
                          'box right ${b.$1.toStringAsFixed(0)} bottom ${b.$2.toStringAsFixed(0)} size ${b.$3.toStringAsFixed(0)}'));
                  HapticFeedback.mediumImpact();
                },
                child: Text('คัดลอกค่า', style: _t(11.0, color: _blue))),
            TextButton(
                onPressed: () => setState(() {
                      _srPose = (-0.13, -1.98, -0.38, 0.63);
                      _srBox = (2.0, -10.0, 116.0);
                    }),
                child: Text('รีเซ็ต', style: _t(11.0, color: _ink2))),
            IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _srDebug = false),
                icon: const Icon(Icons.close_rounded, size: 18.0)),
          ]),
          sl('เอียง X', p.$1, -1.5, 1.5,
              (x) => setState(() => _srPose = (x, p.$2, p.$3, p.$4))),
          sl('หัน Y', p.$2, -3.14, 3.14,
              (x) => setState(() => _srPose = (p.$1, x, p.$3, p.$4))),
          sl('เอียง Z', p.$3, -1.5, 1.5,
              (x) => setState(() => _srPose = (p.$1, p.$2, x, p.$4))),
          sl('ขนาด', p.$4, 0.4, 2.0,
              (x) => setState(() => _srPose = (p.$1, p.$2, p.$3, x))),
          sl('ขวา', b.$1, -60, 120,
              (x) => setState(() => _srBox = (x, b.$2, b.$3)),
              dp: 0, c: _blue),
          sl('ล่าง', b.$2, -80, 40,
              (x) => setState(() => _srBox = (b.$1, x, b.$3)),
              dp: 0, c: _blue),
          sl('กรอบ', b.$3, 60, 200,
              (x) => setState(() => _srBox = (b.$1, b.$2, x)),
              dp: 0, c: _blue),
        ]),
      ),
    );
  }
}

// ------------------------------------------------ ภาพบัตรประชาชน
// หน้าบัตรพอร์ตจาก Kiosk-Insurance (ui/welcome/Machine.kt drawIdCard)

/// แปลง path แบบง่าย (M L V H Z และ h v แบบสัมพัทธ์) ที่ใช้ในภาพนี้
Path _svgPath(String d) {
  final p = Path();
  final re = RegExp(r'([MLVHZmlvhz])([^MLVHZmlvhz]*)');
  var x = 0.0, y = 0.0;
  for (final m in re.allMatches(d)) {
    final cmd = m.group(1)!;
    final n = RegExp(r'-?\d*\.?\d+')
        .allMatches(m.group(2)!)
        .map((e) => double.parse(e.group(0)!))
        .toList();
    switch (cmd) {
      case 'M':
        for (var i = 0; i + 1 < n.length; i += 2) {
          x = n[i];
          y = n[i + 1];
          i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
        }
      case 'L':
        for (var i = 0; i + 1 < n.length; i += 2) {
          x = n[i];
          y = n[i + 1];
          p.lineTo(x, y);
        }
      case 'V':
        y = n.first;
        p.lineTo(x, y);
      case 'H':
        x = n.first;
        p.lineTo(x, y);
      case 'h':
        x += n.first;
        p.lineTo(x, y);
      case 'v':
        y += n.first;
        p.lineTo(x, y);
      case 'Z' || 'z':
        p.close();
    }
  }
  return p;
}

class _IdGeo {
  static final chipLines =
      _svgPath('M84 111.6 h64 M103.2 90 v60 M128.8 90 v60');
}

/// ข้อมูลบนหน้าบัตร (ว่าง = ตัวอย่าง XXXX แบบบัตรตัวอย่าง)
class _IdFace {
  const _IdFace({
    this.cid = '0 0000 00000 00 0',
    this.nameTh = 'XXXXX XXXXXXXXX',
    this.first = 'XXXXX',
    this.last = 'XXXXX',
    this.dobTh = 'xx xxx xxxx',
    this.dobEn = 'xx xxx. xxxx',
    this.religion = 'xxxx',
    this.addr1 = 'xx/xx หมู่ที่ xx ถนน xxxxx',
    this.addr2 = 'ต.xxxxx อ.xxxx จ.xxxxx',
    this.issueTh = 'xx xxx xxxx',
    this.issueEn = 'xx xxx. xxxx',
    this.expTh = 'xx xxx xxxx',
    this.expEn = 'xx xxx. xxxx',
  });
  final String cid, nameTh, first, last, dobTh, dobEn, religion;
  final String addr1, addr2, issueTh, issueEn, expTh, expEn;
}

/// หน้าบัตรประชาชนแบบเดียวกับบัตรจริง (พิกัดบัตร 480 × 303 ยืดเต็มพื้นที่)
/// พื้นลายบัตรวาดด้วยรูปด้านหลัง painter นี้วาดตรา ชิป ข้อความ และกรอบรูป
class _IdFacePainter extends CustomPainter {
  const _IdFacePainter(this.d, {this.blank = false});

  final _IdFace d;

  /// ยังไม่อ่านบัตร: ค่าเป็นตัวจาง
  final bool blank;

  static const _ink = Color(0xFF1E2A5A), _blueT = Color(0xFF1F6FD8);

  void _tx(Canvas c, double x, double y, double size, String s,
      {bool blue = false,
      bool bold = false,
      bool value = false,
      double ls = 0}) {
    final col = blue ? _blueT : _ink;
    final tp = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              fontFamily: 'NotoSansThai',
              fontSize: size,
              letterSpacing: ls,
              color: value && blank ? col.withValues(alpha: 0.35) : col,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
        c,
        Offset(x,
            y - tp.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = canvas;
    c.save();
    c.scale(size.width / 480, size.height / 303);
    const ph = Color(0xFFC9DCF0), phLine = Color(0xFF8FB4DC);
    final fill = Paint()..color = ph.withValues(alpha: 0.6);
    final line = Paint()
      ..color = phLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    // ตราครุฑ (วงกลมซ้ายบน) · แถบไมโครเท็กซ์ซ้าย · ลายเซ็น
    c.drawCircle(const Offset(47, 34), 27.25, fill);
    c.drawCircle(const Offset(47, 34), 27.25, line);
    final band =
        RRect.fromLTRBR(21.75, 88.75, 40.25, 263.25, const Radius.circular(8));
    c.drawRRect(band, fill);
    c.drawRRect(band, line);
    // ชิปทอง
    final chip =
        RRect.fromLTRBR(84.6, 90.6, 147.4, 149.4, const Radius.circular(9));
    c.drawRRect(
        chip,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFF8D67A), Color(0xFFF2C14E), Color(0xFFD9A63A)],
            stops: [0, .6, 1],
          ).createShader(const Rect.fromLTRB(84.6, 90.6, 147.4, 149.4)));
    final chipLine = Paint()
      ..color = const Color(0xFF8A6A20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    c.drawRRect(chip, chipLine);
    c.drawPath(_IdGeo.chipLines, chipLine);
    c.drawLine(
        const Offset(75, 58.5),
        const Offset(470, 58.5),
        Paint()
          ..color = const Color(0xFF7FB2E5)
          ..strokeWidth = 1.5);
    // หัวบัตร
    _tx(c, 89, 30.6, 18, 'บัตรประจำตัวประชาชน', bold: true);
    _tx(c, 274, 29.8, 15, 'Thai National ID Card', blue: true, bold: true);
    _tx(c, 89, 45.3, 9, 'เลขประจำตัวประชาชน');
    _tx(c, 89, 54.9, 7.5, 'Identification Number', blue: true);
    _tx(c, 209, 53.7, 16, d.cid, bold: true, value: true, ls: 1.2);
    // ชื่อ
    _tx(c, 75, 77.3, 9, 'ชื่อตัวและชื่อสกุล');
    _tx(c, 181, 79.9, 14, d.nameTh, bold: true, value: true);
    _tx(c, 176, 104.8, 8.5, 'Name', blue: true);
    _tx(c, 219, 106, 13, d.first, bold: true, value: true);
    _tx(c, 176, 125.8, 8.5, 'Last name', blue: true);
    _tx(c, 219, 127, 13, d.last, bold: true, value: true);
    // เกิด ศาสนา ที่อยู่
    _tx(c, 195, 152.7, 10.5, 'เกิดวันที่ ${d.dobTh}', value: true);
    _tx(c, 195, 170.3, 9, 'Date of Birth ${d.dobEn}', blue: true, value: true);
    _tx(c, 195, 191.7, 10.5, 'ศาสนา ${d.religion}', value: true);
    _tx(c, 75, 211.7, 10.5, 'ที่อยู่ ${d.addr1}', bold: true, value: true);
    _tx(c, 75, 228.7, 10.5, d.addr2, value: true);
    // วันออกบัตร · ลายเซ็น · วันหมดอายุ
    _tx(c, 75, 248.8, 8.5, d.issueTh, bold: true, value: true);
    _tx(c, 75, 259.4, 8, 'วันออกบัตร');
    _tx(c, 75, 270.4, 8, d.issueEn, blue: true, value: true);
    _tx(c, 75, 281.4, 8, 'Date of Issue', blue: true);
    c.drawCircle(const Offset(195, 253), 16.25, fill);
    c.drawCircle(const Offset(195, 253), 16.25, line);
    _tx(c, 165, 285.9, 7.5, 'เจ้าพนักงานออกบัตร');
    _tx(c, 287, 248.8, 8.5, d.expTh, bold: true, value: true);
    _tx(c, 287, 259.4, 8, 'วันหมดอายุ');
    _tx(c, 287, 270.4, 8, d.expEn, blue: true, value: true);
    _tx(c, 287, 281.4, 8, 'Date of Expiry', blue: true);
    // เลขหลังบัตร (laser) มุมขวาล่าง ตาม Figma 345-35
    _tx(c, 358, 292.9, 7.5, '0000-00-00000000', value: true);
    // กรอบรูป (รูปจริงวางทับจากภายนอก)
    final photo = RRect.fromLTRBR(358, 151, 457, 271, const Radius.circular(6));
    c.drawRRect(photo, Paint()..color = Colors.white);
    if (blank) {
      c.save();
      c.clipRRect(photo);
      c.drawOval(
          Rect.fromCircle(center: const Offset(407.5, 187), radius: 16.8),
          fill);
      c.drawOval(
          Rect.fromCenter(
              center: const Offset(407.5, 255.4), width: 75.2, height: 84),
          fill);
      c.restore();
    }
    c.drawRRect(photo, line);
    c.restore();
  }

  @override
  bool shouldRepaint(_IdFacePainter old) => old.d != d || old.blank != blank;
}

/// พื้นปุ่ม RESUS: แสงเรืองแดงส้มจากไซเรนเต้นเป็นจังหวะ + แถบแสงเฉียงกวาดผ่านช้า ๆ
class _ResusGlow extends StatefulWidget {
  const _ResusGlow();

  @override
  State<_ResusGlow> createState() => _ResusGlowState();
}

class _ResusGlowState extends State<_ResusGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2800))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            // เต้นเร็ว 3 ครั้งต่อรอบ (จังหวะไฟหมุน)
            final pulse = (math.sin(t * math.pi * 6) + 1) / 2;
            // แสงเฉียงกวาดช่วงต้นรอบ แล้วพัก
            final sweep = (t / 0.4).clamp(0.0, 1.0);
            final c = -0.2 + 1.4 * Curves.easeInOut.transform(sweep);
            return Stack(children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.85, 0.6),
                      radius: 1.1,
                      colors: [
                        const Color(0xFFFFB199)
                            .withValues(alpha: 0.35 + 0.35 * pulse),
                        const Color(0x00FF5A47),
                      ],
                    ),
                  ),
                ),
              ),
              // shimmer: แถบแสงเฉียงกว้างกวาดทั้งปุ่ม
              if (sweep < 1.0)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: const Alignment(-1.0, -0.6),
                        end: const Alignment(1.0, 0.6),
                        colors: const [
                          Color(0x00FFFFFF),
                          Color(0x00FFFFFF),
                          Color(0x8CFFFFFF),
                          Color(0x00FFFFFF),
                          Color(0x00FFFFFF),
                        ],
                        stops: [
                          0.0,
                          (c - 0.14).clamp(0.0, 1.0),
                          c.clamp(0.0, 1.0),
                          (c + 0.14).clamp(0.0, 1.0),
                          1.0,
                        ],
                      ),
                    ),
                  ),
                ),
            ]);
          },
        ),
      );
}

/// mask เบอร์โทรไทย: 081-234-5678 (มือถือ) 02-123-4567 (กทม.) 053-123-456 (ภูมิภาค)
class _PhoneMask extends TextInputFormatter {
  static int lenOf(String d) => d.length >= 2 && '689'.contains(d[1]) ? 10 : 9;

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'\D'), '');
    final old = oldValue.text.replaceAll(RegExp(r'\D'), '');
    // ลบโดนขีด: ตัวเลขเท่าเดิม → ลบตัวเลขก่อนขีดไปด้วย
    if (newValue.text.length < oldValue.text.length &&
        d == old &&
        d.isNotEmpty) {
      d = d.substring(0, d.length - 1);
    }
    if (d.isNotEmpty && d[0] != '0') d = '0$d';
    // หลักที่ 2 ต้องเป็น 2-9 (ไม่มีเบอร์ 00x / 01x)
    if (d.length >= 2 && '01'.contains(d[1])) d = d.substring(0, 1);
    if (d.length > lenOf(d)) d = d.substring(0, lenOf(d));
    final cuts = d.length <= 2 || lenOf(d) == 10
        ? [3, 6]
        : d.startsWith('02')
            ? [2, 5]
            : [3, 6];
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (cuts.contains(i)) b.write('-');
      b.write(d[i]);
    }
    final t = b.toString();
    return TextEditingValue(
        text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}

/// บัตรประชาชน (ภาพประกอบ ตาม Figma 345:35 "Thai National ID Card"): พื้นฟ้าอ่อน ขอบฟ้า · ตราวงกลม · หัวไทย/อังกฤษ
/// เลขบัตร · ชื่อ · ชิปทอง · แถบโฮโลแกรมซ้าย · ช่องรูป · ที่อยู่ · วันออก/หมดอายุ · ข้อมูลเป็นตัวอย่าง (XXXXX)
/// วาดด้วยวิดเจ็ตบนผืน 290×184 แล้วย่อ/ขยายตาม [w] (ไม่ใช้ไฟล์ภาพ = hot reload ได้)
// ignore: unused_element
class _QIdCard extends StatelessWidget {
  const _QIdCard({this.w = 104.0});
  final double w;

  static const _ink = Color(0xFF1E2A5A), _en = Color(0xFF1F6FD8);

  TextStyle _s(double size, {bool bold = false, Color c = _ink}) => TextStyle(
      fontFamily: _fontFam,
      fontFamilyFallback: _fontFb,
      fontSize: size,
      height: 1.15,
      color: c,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500);

  @override
  Widget build(BuildContext context) {
    Widget at(double x, double y, Widget c) =>
        Positioned(left: x, top: y, child: c);
    Widget tx(double x, double y, String t, double size,
            {bool bold = false, Color c = _ink}) =>
        at(x, y, Text(t, style: _s(size, bold: bold, c: c)));
    return SizedBox(
      width: w,
      height: w / 290.0 * 184.0,
      child: FittedBox(
        child: Container(
          width: 290.0,
          height: 184.0,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE8F1FB), Color(0xFFD3E4F7)],
            ),
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: const Color(0xFF9DBCE4), width: 1.2),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x33000A2E),
                  blurRadius: 14.0,
                  offset: Offset(0.0, 6.0)),
            ],
          ),
          child: Stack(clipBehavior: Clip.none, children: [
            // ตราวงกลม
            at(
                10.0,
                10.0,
                Container(
                  width: 32.0,
                  height: 32.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFCFE0F5),
                    border:
                        Border.all(color: const Color(0xFF9DBCE4), width: 1.0),
                  ),
                )),
            tx(50.0, 9.0, 'บัตรประจำตัวประชาชน', 11.0, bold: true),
            tx(170.0, 10.5, 'Thai National ID Card', 9.2, bold: true, c: _en),
            tx(50.0, 25.0, 'เลขประจำตัวประชาชน', 5.5),
            tx(50.0, 31.5, 'Identification Number', 4.6, c: _en),
            tx(124.0, 24.0, '0 0000 00000 00 0', 9.8, bold: true),
            // เส้นใต้หัวบัตร
            at(
                48.0,
                41.0,
                Container(
                    width: 232.0, height: 0.9, color: const Color(0xFF7FA6DA))),
            tx(44.0, 50.0, 'ชื่อตัวและชื่อสกุล', 5.5),
            tx(110.0, 46.0, 'XXXXX XXXXXXXXX', 8.6, bold: true),
            tx(100.0, 62.0, 'Name', 5.2, c: _en),
            tx(118.0, 59.5, 'XXXXX', 8.0, bold: true),
            tx(94.0, 74.0, 'Last name', 5.2, c: _en),
            tx(122.0, 71.5, 'XXXXX', 8.0, bold: true),
            // แถบโฮโลแกรมซ้าย
            at(
                14.0,
                52.0,
                Container(
                  width: 10.0,
                  height: 106.0,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC6DAF3),
                    borderRadius: BorderRadius.circular(5.0),
                    border:
                        Border.all(color: const Color(0xFF9DBCE4), width: 0.8),
                  ),
                )),
            // ชิปทอง
            at(
                44.0,
                66.0,
                Container(
                  width: 38.0,
                  height: 30.0,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF2CF63), Color(0xFFD9A93A)],
                    ),
                    borderRadius: BorderRadius.circular(5.0),
                    border:
                        Border.all(color: const Color(0xFFB98A24), width: 0.8),
                  ),
                  child: CustomPaint(painter: _QChipLines()),
                )),
            tx(110.0, 88.0, 'เกิดวันที่ 28 มี.ค. 2537', 6.4),
            tx(110.0, 97.0, 'Date of Birth 28 Mar. 1994', 5.5, c: _en),
            tx(110.0, 108.0, 'ศาสนา พุทธ', 6.4),
            // ช่องรูป
            at(
                218.0,
                84.0,
                Container(
                  width: 60.0,
                  height: 74.0,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F8FD),
                    borderRadius: BorderRadius.circular(4.0),
                    border:
                        Border.all(color: const Color(0xFF9DBCE4), width: 0.9),
                  ),
                  child: Stack(alignment: Alignment.center, children: [
                    Positioned(
                      top: 12.0,
                      child: Container(
                        width: 20.0,
                        height: 20.0,
                        decoration: const BoxDecoration(
                            shape: BoxShape.circle, color: Color(0xFFC6DAF3)),
                      ),
                    ),
                    Positioned(
                      bottom: -10.0,
                      child: Container(
                        width: 44.0,
                        height: 38.0,
                        decoration: const BoxDecoration(
                          color: Color(0xFFC6DAF3),
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(22.0)),
                        ),
                      ),
                    ),
                  ]),
                )),
            tx(44.0, 122.0, 'ที่อยู่ xx/xx หมู่ที่ xx ถนน xxxxx', 6.4,
                bold: true),
            tx(44.0, 131.5, 'แขวง xxxxx อ.xxxx จ.xxxxx', 6.4),
            tx(44.0, 146.0, '28 มี.ค. 2567', 5.2, bold: true),
            tx(44.0, 152.5, 'วันออกบัตร', 4.9),
            tx(44.0, 158.5, '28 Mar. 2024', 4.9, c: _en),
            tx(44.0, 164.5, 'Date of Issue', 4.9, c: _en),
            // ตราเจ้าพนักงาน + ลายมือชื่อ
            at(
                112.0,
                146.0,
                Container(
                  width: 15.0,
                  height: 15.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFF9DBCE4), width: 0.9),
                  ),
                )),
            at(
                130.0,
                151.0,
                Container(
                  width: 22.0,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC6DAF3),
                    borderRadius: BorderRadius.circular(3.0),
                  ),
                )),
            tx(108.0, 165.0, 'เจ้าพนักงานออกบัตร', 4.6),
            tx(176.0, 140.0, '28 มี.ค. 2576', 5.2, bold: true),
            tx(176.0, 146.5, 'วันหมดอายุ', 4.9),
            tx(176.0, 152.5, '28 Mar. 2033', 4.9, c: _en),
            tx(176.0, 158.5, 'Date of Expiry', 4.9, c: _en),
            tx(222.0, 165.0, '0000-00-00000000', 4.6),
          ]),
        ),
      ),
    );
  }
}

/// เส้นแบ่งช่องบนชิปทอง (แบบชิปสมาร์ทการ์ด)
class _QChipLines extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFB98A24)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    final w = size.width, h = size.height;
    canvas.drawLine(Offset(w * 0.34, 0), Offset(w * 0.34, h), p);
    canvas.drawLine(Offset(w * 0.66, 0), Offset(w * 0.66, h), p);
    canvas.drawLine(Offset(0, h * 0.5), Offset(w * 0.34, h * 0.5), p);
    canvas.drawLine(Offset(w * 0.66, h * 0.5), Offset(w, h * 0.5), p);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.34, h * 0.22, w * 0.32, h * 0.56),
            const Radius.circular(2.0)),
        p);
  }

  @override
  bool shouldRepaint(_QChipLines old) => false;
}

/// มุมกล้องของภาพเครื่องอ่าน isometric (Blender toon 3 ชั้นกล้องเดียวกัน ortho): ไฟล์ · สัดส่วนภาพ · ตำแหน่งในภาพ (สัดส่วน)
/// ระยะดึงบัตรออก · ไฟสถานะ · ปากช่อง → ปลายบัตร (แนวแสงสแกน)
class _QView {
  const _QView(this.pre, this.aspect, this.out, this.led, this.slot, this.tip,
      {required this.a,
      required this.b,
      required this.c,
      required this.d,
      required this.chip,
      required this.ex,
      required this.ey});
  final String pre;
  final double aspect;
  final Offset out, led, slot, tip;

  /// หน้าบัตรส่วนที่โผล่: a/b = ปากช่อง (ซ้าย/ขวาบัตร) · d/c = ปลายบัตร · ชิปบนหลังเครื่อง + แกน x/y ของผิวบน (รัศมีชิป)
  final Offset a, b, c, d, chip, ex, ey;
}

/// การ์ดอ่านบัตรในเมนู + กรอบเวที (หาตำแหน่งเริ่มของการ์ดที่ขยาย) · ตำแหน่งเริ่มที่จับไว้ตอนกด
final _qReadKey = GlobalKey();
final _qHnKey = GlobalKey();
final _qStageKey = GlobalKey();
Rect? _qMorphFrom; // ตำแหน่งการ์ดอ่านบัตรในเมนู
Rect? _qMorphFromHn; // ตำแหน่งการ์ดค้นหา HN ในเมนู
final _qMciKey = GlobalKey();
final _qCamKey = GlobalKey();
Rect? _qMorphFromCam; // ตำแหน่งการ์ดถ่ายภาพบัตรในเมนู
final _qFaceKey = GlobalKey();
Rect? _qMorphFromFace; // ตำแหน่งการ์ดสแกนใบหน้าในเมนู
Rect? _qMorphFromMci; // ตำแหน่งการ์ดอุบัติเหตุหมู่ในเมนู
const _mciTagLabel = 'ผู้บาดเจ็บหลายราย';

/// ภาพรับผู้บาดเจ็บหมู่ (Figma 1342:333 ตัดพื้นหลังออก เหลือรถพยาบาล ทีมเข็นเปล ป้ายคัดแยก + เงานุ่ม)
/// รถต่อยาวตามเส้น perspective เดิม + วาดเก๋งหน้า ไฟไซเรน ล้อหน้า (ต้นฉบับโดนขอบภาพตัด) · เงาแบบ vector (สีอ่อนสีเดียว ขอบคม ทอดลงขวาทิศเดียวกันทั้งภาพ) · ภาพ 1285×899
const _mciArtAsset = 'assets/images/er_mci_scene.png';
const _mciArtW = 1285.0, _mciArtH = 899.0;
const _mciArtAspect = _mciArtW / _mciArtH;

/// ภาพในการ์ดเมนู: ใหญ่กว่าการ์ดเล็กอื่น (ฉากมีหลายคน) ล้นขอบขวาล่าง
const _mciCardArtW = 176.0;
const _mciCardArtOut = Offset(14.0, 14.0);
String _qKind = 'read'; // การ์ดที่กำลังขยาย/เปิดอยู่: 'read' | 'hn' | 'mci'

/// โหมดอุบัติเหตุหมู่ (MCI) ตามแผนรับอุบัติเหตุหมู่ของโรงพยาบาลจริง (รพ.โคกเจริญ รพ.ระนอง) + HOSxP:
/// เริ่มรับ (จำนวนที่แจ้ง สถานที่ ประเภทเหตุ · ไม่มีระดับแผน: ชื่อ/เกณฑ์ต่างกันทุก รพ. ผู้ใช้ไม่เข้าใจ) → รับผู้บาดเจ็บทีละรายตามสีที่คัดแยกหน้าประตู ได้ชื่อชั่วคราว + HN ทันที
/// ("นาย สีแดง MCI-001 กลุ่ม A": คำนำหน้าตามเพศที่เห็น · ชื่อ = สีโซน · หมายเลขป้าย MCI-001 แบบ HOSxP ER
///  นับต่อเนื่องทุกสีในเหตุการณ์เดียว เปลี่ยนสีแล้วเลขเดิม (ผู้ใช้ 2026-12-02) · กลุ่ม = เหตุการณ์ (แบบ Group A ของ HOSxP))
/// → ตรวจก่อนส่ง + ป้ายข้อมือ → ระหว่างเหตุการณ์ (ภาพรวมเหตุการณ์) → ระบุตัวตน/รวมเวชระเบียนทีหลัง
/// docs/knowledge.md ข้อ 50 · wireframe: claude.ai/artifact/9xuEZKupLpkXbmgWinivyy
class _MciCase {
  _MciCase(this.hn, this.tag, this.no, this.at, this.group);
  final String hn;
  int tag;
  int no;

  /// กลุ่มของเหตุการณ์ (A B C … แบบ Group A ของ HOSxP)
  final String group;

  /// 'ชาย' | 'หญิง' | null (ยังไม่ระบุ)
  String? sex;

  /// 'เด็ก' | 'ผู้ใหญ่' | 'สูงอายุ' | null
  String? age;
  final DateTime at;

  /// ลักษณะ / การแต่งกาย (HOSxP ER "ชื่อ / ลักษณะ (ถ้าไม่ทราบชื่อ)") ใช้ค้นหาให้ญาติ
  String desc = '';

  /// แจ้งญาติแล้ว: แจ้งผู้ใด / ช่องทาง + เวลา (HOSxP ER "แจ้งญาติแล้ว") · null = ยังไม่แจ้ง
  String? notified;
  DateTime? notifiedAt;

  String get prefix => switch ((sex, age)) {
        ('ชาย', 'เด็ก') => 'ด.ช. ',
        ('หญิง', 'เด็ก') => 'ด.ญ. ',
        ('ชาย', _) => 'นาย ',
        ('หญิง', _) => 'นาง ',
        _ => '',
      };

  /// หมายเลขป้าย (HOSxP ER "หมายเลขป้าย MCI" เช่น MCI-001) ไม่ซ้ำในเหตุการณ์เดียว
  String get tagNo => 'MCI-${no.toString().padLeft(3, '0')}';

  /// "นาย สีแดง MCI-001 กลุ่ม A": กลุ่มต่อท้าย = ชื่อไม่ชนกันเมื่อมีหลายเหตุการณ์พร้อมกัน
  String get name => '${prefix}สี${_mciTags[tag].name} $tagNo กลุ่ม $group';
}

/// หน้าผู้ป่วยที่เปิดจากหน้าเหตุการณ์: เหตุการณ์ + HN + เมนูที่อยู่ก่อนเปิด (ใช้ตอนกดกลับ)
({_MciEvent ev, String hn, _Phase? open})? _mciPtBack;

/// ขั้นรับผู้บาดเจ็บ: ป้ายที่กำลังพลิกกลับไปเปลี่ยนสี (HN) · null = ไม่มี
String? _mciRetagHn;

/// ขั้นรับผู้บาดเจ็บ: ช่องที่กำลังดู (ลำดับที่รับ 0..รับแล้ว · = จำนวนที่รับ = รายใหม่)
int _mciSlot = 0;
// มือถือ: คนที่พิมพ์ค้นเจอ (null = คนที่ระบบเลือกให้ ดู _mciRec)
_MciPerson? _mciIdHit;
// ระบุตัวตนด้วยบัตร: ขั้นอ่านบัตรจำลอง (ชุดเดียวกับหน้าอ่านบัตร _qReadRows) · -1 = ไม่ได้อ่าน
int _mciIdStep = -1;
// นับครั้งที่ยืนยันผล = คีย์การ์ดผลลัพธ์ ยืนยันซ้ำก็เล่นพลิกการ์ดใหม่
int _mciIdSeq = 0;
double _mciIdPct = 0.0;
String _mciIdItem = '';
int _mciIdRun = 0;
// การ์ดวิธีระบุตัวตน 3 ใบ (จุดเริ่มของ modal ที่ขยายจากการ์ด)
final _mciIdKeys = [GlobalKey(), GlobalKey(), GlobalKey()];
// การ์ดวิธีที่กำลังขยายเป็น modal (ซ่อนตัวจริงไว้) · null = ไม่มี
int? _mciIdMorph;
// แผงขวาขั้นรับผู้บาดเจ็บ: ระยะเลื่อนของส่วนตั้งค่า (หัวแผงยุบตาม)
final _mciPanelOff = ValueNotifier<double>(0.0);
// ส่งเข้าห้องฉุกเฉินแล้ว (ชุดล่าสุด): ไม่ว่าง = ขั้นตรวจก่อนส่งแสดงสถานะส่งสำเร็จ อยู่หน้าเดิม
List<String> _mciDoneHns = [];
DateTime _mciDoneAt = DateTime.now();
// รวมเวชระเบียน / บันทึกชื่อจริงสำเร็จ: อยู่หน้าระบุตัวตน เขียวทั้งการ์ด จนผู้ใช้กดไปต่อ
({String old, String name, String hn, bool manual, DateTime at})? _mciIdDone;
// หน้าตรวจก่อนส่ง: แถวการ์ดเลื่อนแนวนอน (แตะรายชื่อในแผงขวา = เลื่อนไปการ์ดนั้น)
final _mciReviewCtl = ScrollController();
double _mciReviewCardW = 250.0;

/// สถานะเหรียญขั้นล่าสุดที่วาด (stepper อุบัติเหตุหมู่): เล่นแอนิเมชันเฉพาะตอนเปลี่ยน
final Map<int, String> _mciCoinSt = {};

/// เหตุการณ์อุบัติเหตุหมู่ 1 กลุ่ม: ผู้บาดเจ็บ หมายเลขป้าย และสถานะแยกกันต่อกลุ่ม
/// (เกิดหลายเหตุพร้อมกันได้ เช่น รถชนบนถนน = กลุ่ม A · ไฟไหม้โรงงาน = กลุ่ม B)
class _MciEvent {
  _MciEvent(this.group);
  final String group;
  int expected = 2; // เริ่มที่จำนวนน้อยสุดของอุบัติเหตุหมู่ (ผู้ใช้ 2026-12-23)
  String place = '';

  /// ไม่มีช่องเลือกชนิด (เมนูนี้คืออุบัติเหตุหมู่อยู่แล้ว ผู้ใช้ 2026-12-01) · ใช้เป็นชื่อสำรองของเหตุ
  /// ประเภทเหตุ / ชื่อเหตุการณ์ (พิมพ์เอง แบบ T ของ METHANE ใน HOSxP ER) · แหล่งแจ้ง
  String kind = 'อุบัติเหตุหมู่';
  String title = '';

  /// แหล่งแจ้ง: เลือก 1669 ไว้ก่อน (ส่วนใหญ่แจ้งผ่านสายด่วน 1669 · ผู้ใช้ 2026-12-01)
  String source = '1669';
  String right = 'พ.ร.บ. ผู้ประสบภัยจากรถ';

  /// ชื่อที่แสดงของเหตุ: ชื่อเหตุการณ์ → สถานที่ → ชนิด
  /// ชื่อที่แสดงของเหตุ = ชื่อที่ผู้ใช้ตั้ง (ผู้ใช้ 2026-12-01 "ต้องตามชื่อที่เค้าตั้ง" ไม่ใช่กลุ่ม A B C)
  /// ยังไม่ตั้งชื่อ = สถานที่ → "อุบัติเหตุหมู่ hh:mm น." (เวลาเปิด) → "เหตุการณ์ใหม่"
  /// ตัวอักษรกลุ่ม (group) ใช้ภายในเท่านั้น: ต่อท้ายชื่อชั่วคราวผู้บาดเจ็บกันชื่อซ้ำข้ามเหตุ (แบบ Group A ของ HOSxP)
  String get label {
    if (title.isNotEmpty) return title;
    if (place.isNotEmpty) return place;
    final t = openedAt;
    if (t == null) return 'เหตุการณ์ใหม่';
    final hm =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return '$kind ${_clock(hm)}';
  }

  /// เหตุการณ์ยังดำเนินอยู่ (ยังไม่กดปิดเหตุ)
  bool active = false;
  DateTime? openedAt;

  /// รับแล้วแต่ยังไม่ส่ง (เรียงตามสี แล้วตามหมายเลขป้าย)
  final List<_MciCase> cases = [];
  String? lastHn;

  /// ส่งเข้าห้องฉุกเฉินแล้ว: HN → ข้อมูลตอนรับ (สี หมายเลขป้าย เพศ วัย เวลา)
  final Map<String, _MciCase> sent = {};
  final Set<String> identified = {};

  /// หมายเลขป้ายล่าสุดที่ออกในเหตุการณ์นี้ (นับต่อเนื่องทุกสี · ไม่ใช้ซ้ำแม้ลบ = ป้ายไม่ชนกัน)
  /// nullable + เริ่มจากเลขสูงสุดที่มีอยู่: เหตุการณ์ที่สร้างก่อนเปลี่ยนวิธีนับ (hot reload) ไม่พัง
  int? tagSeq;

  int nextNo() {
    final top = [
      for (final c in cases) c.no,
      for (final c in sent.values) c.no,
    ].fold(0, (a, b) => a > b ? a : b);
    return tagSeq = (tagSeq ?? top) + 1;
  }

  void sortCases() => cases.sort(
      (a, b) => a.tag != b.tag ? a.tag.compareTo(b.tag) : a.no.compareTo(b.no));

  /// ยังไม่ระบุตัวตน เรียงตามสี แล้วตามหมายเลขป้าย (แดงก่อน)
  List<String> get waiting {
    final l = [
      for (final h in sent.keys)
        if (!identified.contains(h)) h
    ];
    l.sort((a, b) {
      final x = sent[a]!, y = sent[b]!;
      return x.tag != y.tag ? x.tag.compareTo(y.tag) : x.no.compareTo(y.no);
    });
    return l;
  }

  /// แสดงการ์ดในแผงรายชื่อ: ยังรับอยู่ หรือยังมีคนรอระบุตัวตน
  bool get visible => active || waiting.isNotEmpty;

  /// ยังไม่ได้เริ่มรับและไม่มีใครเลย (ร่างที่ยกเลิกได้)
  bool get blank => !active && cases.isEmpty && sent.isEmpty;
}

class _MciForm {
  /// การ์ดอุบัติเหตุหมู่เปิดอยู่บนหน้าส่งตรวจ
  bool on = false;

  /// 0 เริ่มรับ · 1 รับผู้บาดเจ็บ · 2 ตรวจก่อนส่ง · 3 ภาพรวมเหตุการณ์ · 4 ระบุตัวตน
  int step = 0;

  /// ทุกเหตุการณ์ (กลุ่ม) · [cur] = กลุ่มที่กำลังดู
  final List<_MciEvent> events = [];
  int cur = 0;
  _MciEvent get ev => events[cur.clamp(0, events.length - 1)];

  // ค่าของกลุ่มที่กำลังดู (หน้าจอทุกขั้นอ่าน/เขียนผ่านตัวนี้)
  int get expected => ev.expected;
  set expected(int v) => ev.expected = v;
  String get place => ev.place;
  set place(String v) => ev.place = v;
  String get kind => ev.kind;
  set kind(String v) => ev.kind = v;
  String get title => ev.title;
  set title(String v) => ev.title = v;
  String get source => ev.source;
  set source(String v) => ev.source = v;
  String get right => ev.right;
  set right(String v) => ev.right = v;
  bool get active => ev.active;
  set active(bool v) => ev.active = v;
  DateTime? get openedAt => ev.openedAt;
  set openedAt(DateTime? v) => ev.openedAt = v;
  List<_MciCase> get cases => ev.cases;
  String? get lastHn => ev.lastHn;
  set lastHn(String? v) => ev.lastHn = v;
  Map<String, _MciCase> get sent => ev.sent;
  Set<String> get identified => ev.identified;
  List<String> get waiting => ev.waiting;
  int nextNo() => ev.nextNo();
  void sortCases() => ev.sortCases();

  /// HN ชั่วคราวเรียงกันทั้งโรงพยาบาล (ไม่ชนกันข้ามกลุ่ม)
  int? hnBase;
  int hnSeq = 0;

  /// ตัวกรอง "อุบัติเหตุหมู่" ในแผงรายชื่อ
  bool listOnly = false;

  /// ระบุตัวตน: HN ชั่วคราวที่กำลังระบุ · วิธี (-1 ยังไม่เลือก · 0 อ่านบัตร · 1 ค้นหา · 2 กรอกชื่อเอง)
  String? identifyHn;
  int idMethod = -1;
  bool idReading = false;
  bool idFound = false;

  /// ผู้ป่วยรายนี้มาจากอุบัติเหตุหมู่กลุ่มใดก็ได้
  bool isMci(String hn) => events.any((e) => e.sent.containsKey(hn));

  /// กลุ่มที่ยังแสดงอยู่ (รับอยู่ หรือมีคนรอระบุตัวตน)
  List<_MciEvent> get shown => [
        for (final e in events)
          if (e.visible) e
      ];

  /// ตัวอักษรกลุ่มถัดไปที่ยังไม่ถูกใช้
  String nextGroup() {
    final used = {for (final e in events) e.group};
    for (var i = 0; i < 26; i++) {
      final g = String.fromCharCode(65 + i);
      if (!used.contains(g)) return g;
    }
    return 'Z';
  }
}

final _mci = _MciForm();

/// สีคัดแยก: สี ชื่อ ความหมาย ระดับคัดแยกแรก (ESI)
/// ระดับ = ค่าเริ่มต้น er_mci_colour_triage_map ของ HOSxP ER (R=1;Y=2;G=4;B=ว่าง = ดำไม่ให้ระดับ)
/// ความหมาย = หลัก START รอทีมคลินิกยืนยัน (knowledge ข้อ 50)
const List<({Color color, String name, String meaning, int? esi})> _mciTags = [
  (color: Color(0xFFBE1E2D), name: 'แดง', meaning: 'ต้องรักษาทันที', esi: 1),
  (
    color: Color(0xFFE8B10C),
    name: 'เหลือง',
    meaning: 'รอได้ ต้องเฝ้าดู',
    esi: 2
  ),
  (
    color: Color(0xFF006838),
    name: 'เขียว',
    meaning: 'เดินได้ บาดเจ็บเล็กน้อย',
    esi: 4
  ),
  (
    color: Color(0xFF2B2F36),
    name: 'ดำ',
    meaning: 'เสียชีวิตหรือเกินเยียวยา',
    esi: null
  ),
];

/// ชื่อระดับที่แสดงให้ผู้ใช้ = คำเดียวกับป้ายข้างเตียง (bedside_colors.dart _kEsiLabels · ผู้ใช้ 2026-12-23)
/// จับคู่ผ่าน ESI ของสีนั้น · ดำ = HOSxP ไม่ให้ระดับ ป้ายข้างเตียงไม่มีคำ จึงใช้ความหมายเดิมของสี
const Map<int, String> _esiLevelTh = {
  1: 'ฉุกเฉินวิกฤต',
  2: 'ฉุกเฉินมาก',
  3: 'เร่งด่วน',
  4: 'เร่งด่วนน้อย',
  5: 'ไม่เร่งด่วน',
};
String _mciLevel(int tag) => _esiLevelTh[_mciTags[tag].esi] ?? 'เสียชีวิต';
String _mciLevelSub(int tag) =>
    _mciTags[tag].esi == null ? 'ไม่มีระดับ ESI' : _mciTags[tag].meaning;

/// สีตัวอักษรบนพื้นสีคัดแยก (เหลือง = ตัวเข้ม)
Color _mciOn(int tag) => tag == 1 ? _inkTitle : Colors.white;

/// ชื่อชั่วคราว → (สี, หมายเลขป้าย) ใช้วาดรูปแทนหน้าในรายชื่อ · null = ไม่ใช่ชื่อชั่วคราวอุบัติเหตุหมู่
(int, int)? _mciParse(String name) {
  final m =
      RegExp(r'สี(แดง|เหลือง|เขียว|ดำ) (?:MCI-|อันดับ)(\d+)').firstMatch(name);
  if (m == null) return null;
  final t = _mciTags.indexWhere((x) => x.name == m.group(1));
  return t < 0 ? null : (t, int.parse(m.group(2)!));
}

/// แหล่งแจ้งเหตุ (HOSxP ER หน้าเปิดเหตุ)
const List<String> _mciSources = ['1669', 'กู้ภัย', 'ตำรวจ'];

const List<String> _mciRights = ['พ.ร.บ. ผู้ประสบภัยจากรถ', 'ชำระเงินเอง'];

/// คนในระบบ (จำลอง) สำหรับระบุตัวตนอุบัติเหตุหมู่ (อ่านบัตร / ค้นหา) · เลือกต่อรายด้วย [_mciRec]
/// คนแรก = ผู้ป่วยจำลองเดียวกับหน้าอ่านบัตร (_qLookup: สมชาย ใจดี แพ้ Penicillin โรคประจำตัว DM HT)
/// ที่เหลือ = คนสมมติ (ผู้ใช้ 2026-12-02 ให้สร้างเพิ่ม: อ่านบัตรแต่ละรายได้คนไม่ซ้ำ)
/// คนสมมติไม่ใส่ข้อมูลการแพทย์ (แพ้ยา โรคประจำตัว น้ำหนัก ส่วนสูง) = แสดง "ไม่มีข้อมูล"
/// รูป = ชุดรูปหน้าของแอป (ผู้ใหญ่ทั้งหมด) เลือกให้ตรงเพศ อายุตามรูป · เลขบัตรผ่านหลักตรวจสอบ
typedef _MciPerson = ({
  String name,
  String hn,
  String cid,
  String phone,
  int age,
  String allergy,
  List<String> under,
  String sex,
  int dobY,
  String? wtHt,
  String photo,
});

final List<_MciPerson> _mciPeople = [
  (
    name: 'นายสมชาย ใจดี',
    hn: '000012345',
    cid: '3400100123456',
    phone: '0812345678',
    age: 64,
    allergy: 'Penicillin',
    under: const ['DM', 'HT'],
    sex: 'ชาย',
    dobY: 1962,
    wtHt: '68 กก. 170 ซม.',
    photo: _faceUrl('670123456'),
  ),
  (
    name: 'นางสาวพิมพ์ลดา ศรีงาม',
    hn: '000012346',
    cid: '1101400457120',
    phone: '0891122334',
    age: 28,
    allergy: '',
    under: const [],
    sex: 'หญิง',
    dobY: 1998,
    wtHt: null,
    photo: 'assets/images/faces/face1.jpg',
  ),
  (
    name: 'นายธนวัฒน์ บุญมา',
    hn: '000012347',
    cid: '1102900214537',
    phone: '0865544321',
    age: 32,
    allergy: '',
    under: const [],
    sex: 'ชาย',
    dobY: 1994,
    wtHt: null,
    photo: 'assets/images/faces/face3.jpg',
  ),
  (
    name: 'นางบุญเรือน คำแก้ว',
    hn: '000012348',
    cid: '3400201177367',
    phone: '0937788990',
    age: 52,
    allergy: '',
    under: const [],
    sex: 'หญิง',
    dobY: 1974,
    wtHt: null,
    photo: 'assets/images/faces/face4.jpg',
  ),
  (
    name: 'นายอดิศร พรหมมา',
    hn: '000012349',
    cid: '3100500382411',
    phone: '0814455667',
    age: 38,
    allergy: '',
    under: const [],
    sex: 'ชาย',
    dobY: 1988,
    wtHt: null,
    photo: 'assets/images/faces/face0.jpg',
  ),
];

const _qIsoView = _QView(
    'assets/images/er_id_reader_',
    834.0 / 558.0,
    Offset(0.1653, 0.1159),
    Offset(0.3342, 0.5726),
    Offset(0.5033, 0.5217),
    Offset(0.8396, 0.7576),
    a: Offset(0.3728, 0.6517),
    b: Offset(0.6338, 0.3917),
    c: Offset(0.9702, 0.6276),
    d: Offset(0.7091, 0.8876),
    chip: Offset(0.1614, 0.3685),
    ex: Offset(0.2127, 0.4045),
    ey: Offset(0.2044, 0.3256));

/// [stage] (หน้าจออ่านบัตร) = ภาพล้อตามขั้นตอนทางขวา: −1 รอเสียบ (บัตรอยู่นอกเครื่อง ขยับชี้เข้าช่องเป็นระยะ)
/// 0 ค้นหาเครื่อง (ไฟเครื่องกะพริบ + วงสัญญาณ) · 1 พบบัตร (บัตรเลื่อนเข้าช่อง) · 2 อ่านชิป (shimmer วน ไฟกะพริบถี่)
/// 3 ค้นประวัติ HOSxP (ป้ายค้นหาหมุนเหนือบัตร) · 4 เสร็จ (เหรียญเครื่องหมายถูกเด้งขึ้น) · [noDevice] = เครื่องจาง ไฟดับ ป้าย USB
class _QReaderArt extends StatefulWidget {
  const _QReaderArt(
      {required this.reading,
      this.view = _qIsoView,
      this.intro = true,
      this.stage,
      this.drag,
      this.noDevice = false});
  final bool reading, intro, noDevice;
  final _QView view;
  final int? stage;

  /// มือถือ: ระยะที่ผู้ใช้เลื่อนบัตรเข้าช่องเอง 0 = อยู่นอกเครื่อง · 1 = เสียบสุด (null = เล่นตาม [stage])
  final double? drag;

  /// ตอนอยู่นอกเครื่อง บัตรห่างช่องกี่เท่าของระยะปกติ (เห็นบัตรทั้งใบ)
  static const far = 1.6;

  @override
  State<_QReaderArt> createState() => _QReaderArtState();
}

class _QReaderArtState extends State<_QReaderArt>
    with TickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      value: widget.intro ? 0.0 : 1.0);
  late final AnimationController _scan = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));
  // บัตรเข้าช่อง (หน้าจออ่านบัตร): 0 = อยู่นอก · 1 = เสียบแล้ว
  late final AnimationController _ins = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      value: 1.0); // บัตรเสียบอยู่แล้ว (ต่อจากภาพในเมนู)
  // ชี้เข้าช่องตอนรอเสียบ (เล่นเป็นระยะ)
  late final AnimationController _nudge = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
  Timer? _t;

  bool get _staged => widget.stage != null;
  bool get _searching => widget.stage == 0 && !widget.noDevice;
  bool get _loop => widget.reading || _searching;

  @override
  void initState() {
    super.initState();
    if (widget.intro) {
      Future.delayed(const Duration(milliseconds: 620), () {
        if (mounted) _in.forward();
      });
    }
    Future.delayed(Duration(milliseconds: widget.intro ? 1650 : 150), () {
      if (!mounted) return;
      if (_loop) {
        _scan.repeat();
      } else if (!_staged) {
        _scan.forward(from: 0.0);
      }
    });
    _t = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted) return;
      if (!_staged) {
        if (!widget.reading) _scan.forward(from: 0.0);
      } else if (widget.stage! < 0 && !widget.noDevice) {
        _nudge.forward(from: 0.0);
      }
    });
    // เปิดมาเป็น "รอเสียบบัตร": บัตรเริ่มเสียบอยู่ (ต่อจากภาพในเมนู) แล้วดึงออกจากช่องให้ตรงสถานะ
    // จากนั้นขยับชี้เข้าช่องเป็นระยะ · กดเริ่มอ่าน (พบบัตร) = เลื่อนกลับเข้าช่อง
    if (_staged && widget.stage! < 1) {
      Future.delayed(const Duration(milliseconds: 380), () {
        if (mounted && (widget.stage ?? 9) < 1) _ins.reverse();
      });
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted && (widget.stage ?? 0) < 0) _nudge.forward(from: 0.0);
      });
    }
  }

  @override
  void didUpdateWidget(_QReaderArt old) {
    super.didUpdateWidget(old);
    final was = old.reading || (old.stage == 0 && !old.noDevice);
    if (_loop && !was) _scan.repeat();
    if (!_loop && was) {
      _staged ? (_scan..stop()).value = 0.0 : _scan.forward();
    }
    final st = widget.stage ?? 9, os = old.stage ?? 9;
    if (st >= 1 && os < 1 && st < 4) _ins.forward();
    // อ่านเสร็จ = บัตรเลื่อนออกจากช่อง (คืนบัตรให้ผู้ป่วย)
    if (st >= 4 && os < 4) _ins.reverse();
    if (st < 1 && os >= 1) _ins.reverse();
  }

  @override
  void dispose() {
    _t?.cancel();
    _in.dispose();
    _scan.dispose();
    _ins.dispose();
    _nudge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vw = widget.view;
    final stage = widget.stage;
    return AspectRatio(
      aspectRatio: vw.aspect,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        Offset px(Offset q) => Offset(q.dx * w, q.dy * h);
        return AnimatedBuilder(
          animation: Listenable.merge([_in, _scan, _ins, _nudge]),
          builder: (context, _) {
            final v = _in.value;
            final appear =
                Curves.easeOutCubic.transform((v / 0.35).clamp(0.0, 1.0));
            final drop = _staged
                ? Curves.easeOutBack.transform(_ins.value)
                : Curves.easeOutBack
                    .transform(((v - 0.25) / 0.6).clamp(0.0, 1.0));
            // ชี้เข้าช่อง: ขยับเข้าหาช่อง 18% ของระยะ แล้วถอยกลับ
            final nudge = math.sin(_nudge.value * math.pi) * 0.18;
            final drag = widget.drag;
            final lift = drag != null
                ? _QReaderArt.far * (1.0 - drag - (drag < 0.01 ? nudge : 0.0))
                : (1.0 - drop - (drop < 0.01 ? nudge : 0.0));
            final s = _scan.value;
            final on = _scan.isAnimating;
            // มือถือ: ไฟเขียวเรืองค้างตอนพร้อม
            final ready = drag != null && (stage ?? 0) < 0;
            final led = widget.noDevice
                ? 0.0
                : widget.reading
                    ? (0.5 + 0.5 * math.sin(s * math.pi * 6)).abs()
                    : _searching
                        ? 0.25 + 0.75 * (0.5 + 0.5 * math.sin(s * math.pi * 4))
                        : (stage ?? -9) >= 3
                            ? 0.9
                            : ready
                                ? 0.6
                                : on && !_staged
                                    ? math.sin(s * math.pi)
                                    : 0.0;
            // shimmer บนบัตร: อ่านชิป = วน · เมนู = 1 รอบเป็นระยะ
            final flow = widget.reading
                ? 1.0
                : on && !_staged
                    ? math.sin(s * math.pi)
                    : 0.0;
            final cardOpacity =
                _staged ? 1.0 : (drop * 3.0).clamp(0.0, 1.0).toDouble();
            return Opacity(
              opacity: appear,
              child: Transform.translate(
                offset: Offset(0.0, 14.0 * (1.0 - appear)),
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(
                    child: Opacity(
                      opacity: widget.noDevice ? 0.5 : 1.0,
                      child: Stack(children: [
                        Positioned.fill(child: Image.asset('${vw.pre}l.png')),
                        Positioned.fill(
                          child: Transform.translate(
                            offset: Offset(
                                vw.out.dx * w * lift, vw.out.dy * h * lift),
                            child: Opacity(
                              opacity: cardOpacity,
                              // shimmer: แถบแสงขาวนุ่มกว้าง ทแยงวิ่งซ้าย → ขวาบนเนื้อบัตร (ท่าเดียวกับ _Shimmer ของแอป)
                              child: ShaderMask(
                                blendMode: BlendMode.srcATop,
                                shaderCallback: (r) => LinearGradient(
                                  begin: Alignment(-2.6 + 4.0 * s, -0.3),
                                  end: Alignment(-0.6 + 4.0 * s, 0.3),
                                  colors: [
                                    const Color(0x00FFFFFF),
                                    Color.fromRGBO(255, 255, 255, 0.6 * flow),
                                    const Color(0x00FFFFFF),
                                  ],
                                  stops: const [0.0, 0.5, 1.0],
                                ).createShader(r),
                                child: Image.asset('${vw.pre}c.png'),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(child: Image.asset('${vw.pre}u.png')),
                      ]),
                    ),
                  ),
                  // ไม่พบเครื่อง: ไฟดับ (ไฟเขียววาดติดมากับภาพเครื่อง)
                  if (widget.noDevice)
                    Positioned(
                      left: (vw.led.dx - 0.017) * w,
                      top: vw.led.dy * h - 0.011 * w,
                      width: 0.034 * w,
                      height: 0.022 * w,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFF5F6879),
                          borderRadius:
                              BorderRadius.all(Radius.elliptical(20.0, 13.0)),
                        ),
                      ),
                    ),
                  // ค้นหาเครื่อง: วงสัญญาณกระจายจากไฟเครื่อง
                  if (_searching)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                            painter: _QPing(center: px(vw.led), t: s)),
                      ),
                    ),
                  if (led > 0.01)
                    Positioned(
                      left: vw.led.dx * w - 9.0,
                      top: vw.led.dy * h - 9.0,
                      child: Container(
                        width: 18.0,
                        height: 18.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [
                            Color.fromRGBO(255, 255, 255, led),
                            (stage ?? -9) >= 4 || ready
                                ? Color.fromRGBO(92, 216, 144, 0.9 * led)
                                : Color.fromRGBO(111, 168, 255, 0.85 * led),
                            (stage ?? -9) >= 4 || ready
                                ? const Color(0x005CD890)
                                : const Color(0x006FA8FF),
                          ], stops: const [
                            0.0,
                            0.35,
                            1.0
                          ]),
                        ),
                      ),
                    ),
                  // ไม่พบเครื่อง: ป้าย USB ขาดบนตัวเครื่อง
                  if (widget.noDevice)
                    Positioned(
                      left: px(vw.chip).dx - 26.0,
                      top: px(vw.chip).dy - 26.0,
                      child: Container(
                        width: 52.0,
                        height: 52.0,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                                color: Color(0x33000A2E),
                                blurRadius: 12.0,
                                offset: Offset(0.0, 4.0)),
                          ],
                        ),
                        child: Icon(Icons.usb_off_rounded,
                            size: 26.0, color: _red),
                      ),
                    ),
                  // เสร็จ: ไฟเครื่องเขียวค้าง + วงแสงเขียวกระจายจากไฟ 1 ครั้ง (อ่านสำเร็จ)
                  if ((stage ?? -9) >= 4)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (context, k, _) => CustomPaint(
                              painter: _QDoneRing(center: px(vw.led), t: k)),
                        ),
                      ),
                    ),
                ]),
              ),
            );
          },
        );
      }),
    );
  }
}

/// ฉากเครื่องอ่านบัตรบนมือถือ: เลื่อนบัตรเข้าช่องด้วยนิ้ว (หรือแตะ) = เริ่มอ่าน
/// ปล่อยก่อนครึ่งทาง = บัตรเด้งกลับ · อ่านเสร็จ/ยกเลิก/ไม่พบเครื่อง = บัตรเลื่อนออกเอง
class _QSlotScene extends StatefulWidget {
  const _QSlotScene(
      {required this.stage,
      required this.noDevice,
      required this.width,
      required this.onInsert});
  final int stage;
  final bool noDevice;

  /// ความกว้างเครื่องอ่าน (บัตรตอนอยู่นอกเครื่องยื่นออกไปอีกราว 1/4)
  final double width;
  final VoidCallback onInsert;

  @override
  State<_QSlotScene> createState() => _QSlotSceneState();
}

class _QSlotSceneState extends State<_QSlotScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: widget.stage >= 0 && widget.stage < 4 && !widget.noDevice
          ? 1.0
          : 0.0);

  bool get _busy => widget.stage >= 0 && !widget.noDevice;

  void _insert() {
    if (_busy) return;
    // เครื่องหลุดอยู่ = บัตรเด้งกลับ (ต้องหาเครื่องให้เจอก่อน)
    if (widget.noDevice) {
      HapticFeedback.heavyImpact();
      _eject();
      return;
    }
    _c.animateTo(1.0, curve: Curves.easeOutCubic).whenComplete(() {
      if (!mounted || _busy) return;
      HapticFeedback.mediumImpact();
      widget.onInsert();
    });
  }

  void _eject() => _c.animateTo(0.0,
      duration: const Duration(milliseconds: 520), curve: Curves.easeOutBack);

  @override
  void didUpdateWidget(_QSlotScene old) {
    super.didUpdateWidget(old);
    final was = old.stage >= 0 && old.stage < 4 && !old.noDevice;
    final now = widget.stage >= 0 && widget.stage < 4 && !widget.noDevice;
    if (was && !now) _eject();
    if (!was && now && _c.value < 1.0) {
      _c.animateTo(1.0, curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width, h = w / _qIsoView.aspect;
    final travel = _qIsoView.out.dx * w * _QReaderArt.far;
    return Semantics(
      button: true,
      label: 'เสียบบัตรประชาชนผู้ป่วยเพื่อเริ่มอ่าน',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _insert,
        onHorizontalDragStart: (_) {
          if (!_busy) HapticFeedback.selectionClick();
        },
        onHorizontalDragUpdate: (d) {
          if (_busy) return;
          _c.value = (_c.value - d.delta.dx / travel).clamp(0.0, 1.0);
        },
        onHorizontalDragEnd: (d) {
          if (_busy) return;
          if (_c.value > 0.5 || (d.primaryVelocity ?? 0.0) < -300.0) {
            _insert();
          } else {
            _eject();
          }
        },
        child: SizedBox(
          width: w * 1.25,
          height: h * 1.14,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Stack(clipBehavior: Clip.none, children: [
              // เงาบนโต๊ะ: ใต้เครื่อง · ใต้บัตร (ตามบัตร)
              for (final (dx, dy, sw) in [
                (0.02 + 0.125 * _c.value, 0.40 + 0.07 * _c.value, 0.52),
                (
                  0.62 - 0.26 * _c.value * 0.5,
                  0.92 - 0.12 * _c.value,
                  0.56 - 0.1 * _c.value
                ),
              ])
                Positioned(
                  left: w * dx,
                  top: h * dy,
                  width: w * sw,
                  height: h * 0.30,
                  child: Transform.rotate(
                    angle: 0.42,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.rectangle,
                        borderRadius:
                            BorderRadius.all(Radius.elliptical(90, 40)),
                        boxShadow: [
                          BoxShadow(color: Color(0x3D0B1B3F), blurRadius: 24.0)
                        ],
                      ),
                    ),
                  ),
                ),
              // บัตรเข้าเครื่อง = ทั้งชุดเลื่อนมากึ่งกลางฉาก
              Positioned(
                left: w * 0.125 * _c.value,
                top: h * 0.07 * _c.value,
                width: w,
                height: h,
                child: _QReaderArt(
                    intro: false,
                    stage: widget.stage,
                    drag: _c.value.clamp(0.0, 1.0),
                    noDevice: widget.noDevice,
                    reading: !widget.noDevice && widget.stage == 2),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// วงสัญญาณกระจายจากจุด [center] (ค้นหาเครื่องอ่านบัตร): 2 วงสลับกัน ขยายแล้วจาง
class _QPing extends CustomPainter {
  const _QPing({required this.center, required this.t});
  final Offset center;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var r = 0; r < 2; r++) {
      final p = (t * 2 + r * 0.5) % 1.0;
      canvas.drawCircle(
          center,
          8.0 + 30.0 * p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = Color.fromRGBO(143, 184, 255, 0.9 * (1.0 - p)));
    }
  }

  @override
  bool shouldRepaint(_QPing old) => old.t != t || old.center != center;
}

/// motion ตอนเปิดหน้าส่งตรวจ: เลื่อนขึ้น [dy] + จางเข้า (+ ขยายจาก [scale]) หลังรอ [delay] ms
/// ใช้เรียงลำดับ: พื้นหลังค่อย ๆ นิ่ง → ทักทาย 2 บรรทัด → การ์ดทีละใบ → ปุ่มล่าง · dock เด้งขึ้นจากขอบล่าง
/// แท็บเล็ต: แป้นพิมพ์ขึ้นมาบังช่องที่กำลังพิมพ์ = เลื่อนทั้งการ์ดขึ้นเท่าที่ต้องใช้
/// (หน้านี้ไม่ย่อตามแป้นพิมพ์ ช่องครึ่งล่างของการ์ดเคยพิมพ์แล้วมองไม่เห็น)
class _KbLift extends StatefulWidget {
  const _KbLift({required this.child, this.below = 24.0});
  final Widget child;

  /// ระยะใต้ช่องที่ต้องเห็นเหนือแป้นพิมพ์
  final double below;
  @override
  State<_KbLift> createState() => _KbLiftState();
}

class _KbLiftState extends State<_KbLift> with WidgetsBindingObserver {
  final GlobalKey _inner = GlobalKey();
  double _up = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_measure);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_measure);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() => _measure();

  @override
  void didUpdateWidget(_KbLift old) {
    super.didUpdateWidget(old);
    if (old.below != widget.below) _measure();
  }

  void _measure() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final v = View.of(context);
        final kb = v.viewInsets.bottom / v.devicePixelRatio;
        final f = FocusManager.instance.primaryFocus?.context;
        final outer = context.findRenderObject();
        final inner = _inner.currentContext?.findRenderObject();
        final box = f?.findRenderObject();
        var up = 0.0;
        if (kb > 0.0 &&
            f != null &&
            f.findAncestorStateOfType<_KbLiftState>() == this &&
            outer is RenderBox &&
            box is RenderBox &&
            box.hasSize) {
          // วัดในพิกัดของเนื้อหา ไม่รวมระยะที่เลื่อนอยู่
          final bottom = outer.localToGlobal(Offset.zero).dy +
              box
                  .localToGlobal(Offset(0.0, box.size.height), ancestor: inner)
                  .dy;
          final limit =
              v.physicalSize.height / v.devicePixelRatio - kb - widget.below;
          up = math.max(0.0, bottom - limit);
        }
        if ((up - _up).abs() > 0.5) setState(() => _up = up);
      });

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: _up),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        // เลื่อนอยู่ = ตัดที่ขอบล่างแถบสถานะ ไม่ให้การ์ดไปซ้อนใต้นาฬิกา
        builder: (context, v, child) => ClipRect(
          clipBehavior: v > 0.0 ? Clip.hardEdge : Clip.none,
          child: Transform.translate(offset: Offset(0.0, -v), child: child),
        ),
        child: KeyedSubtree(key: _inner, child: widget.child),
      );
}

class _QRise extends StatefulWidget {
  const _QRise(
      {super.key,
      required this.delay,
      required this.child,
      this.dy = 18.0,
      this.scale = 1.0,
      this.ms = 520,
      this.curve = Curves.easeOutCubic,
      this.instant = false});
  final int delay, ms;

  /// แสดงทันที (ไม่เล่น) · ใช้เมื่อมีการจางเข้าจากภายนอกแล้ว (เช่น การ์ดขยาย)
  final bool instant;
  final double dy, scale;
  final Curve curve;
  final Widget child;

  @override
  State<_QRise> createState() => _QRiseState();
}

class _QRiseState extends State<_QRise> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.ms),
      value: widget.instant ? 1.0 : 0.0);

  @override
  void initState() {
    super.initState();
    if (widget.instant) return;
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: widget.curve);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final k = a.value;
        return Opacity(
          opacity: Curves.easeOut.transform(_c.value),
          child: Transform.translate(
            offset: Offset(0.0, widget.dy * (1.0 - k)),
            child: Transform.scale(
                scale: widget.scale + (1.0 - widget.scale) * k, child: child),
          ),
        );
      },
      child: RepaintBoundary(child: widget.child),
    );
  }
}

/// รูปการ์ดหัวเว้าแบบแฟ้ม: แถบซ้ายพอดีป้าย (กว้าง [tab] px) สูงเต็ม แล้วไหล่โค้ง S นุ่มลง [notch] ไปทางขวา
/// มุมนอกโค้ง 22 ทุกมุม (รวมมุมขวาบนของส่วนที่เตี้ยลง)
/// [bw]×[bh] > 0 = รอยเว้ามุมขวาล่าง (วางปุ่มรองในรอยเว้า แบบการ์ดคำสั่งแพทย์)
/// สัดส่วน: มุมนูนสองมุมที่ปากรอยเว้า = รัศมีเดียวกับมุมการ์ด (22) · มุมเว้าด้านใน = รัศมีปุ่มแคปซูล + ระยะห่าง 8
/// (โค้งร่วมศูนย์กับปุ่ม ระยะห่างรอบปุ่มเท่ากันตลอด) · รอยเว้าสูง 52 = ปุ่มสูง 44 + ระยะห่าง 8
Path _qFolderPath(Size s, double tab, {double bw = 0.0, double bh = 0.0}) {
  const r = 22.0, n = _QFolderTabClip.notch, c = 18.0;
  // การ์ดแคบกว่าแถบแฟ้ม (จอมือถือ) = ค่าต่ำสุดเกินค่าสูงสุด clamp แล้ว error ทั้งหน้าไม่วาด กดอะไรไม่ได้
  const lo = r + c + 8.0;
  final t = tab.clamp(lo, math.max(lo, s.width - r - c - 8.0));
  final p = Path()
    ..moveTo(0.0, r)
    ..quadraticBezierTo(0.0, 0.0, r, 0.0)
    ..lineTo(t - c, 0.0)
    ..cubicTo(t - c * 0.25, 0.0, t - c * 0.15, n, t + c * 0.6, n)
    ..lineTo(s.width - r, n)
    ..quadraticBezierTo(s.width, n, s.width, n + r);
  if (bw > 4.0 && bh > 4.0) {
    final x = s.width - bw, y = s.height - bh;
    // ระหว่างรอยเว้ากำลังโต: ย่อรัศมีตามความสูง (มุมนูน + มุมเว้า = ความสูงรอยเว้าพอดี)
    final rr = math.min(r, bh * 22.0 / 52.0), qc = bh - rr;
    p
      ..lineTo(s.width, y - rr)
      ..arcToPoint(Offset(s.width - rr, y),
          radius: Radius.circular(rr), clockwise: true)
      ..lineTo(x + qc, y)
      ..arcToPoint(Offset(x, y + qc),
          radius: Radius.circular(qc), clockwise: false)
      ..lineTo(x, s.height - rr)
      ..arcToPoint(Offset(x - rr, s.height),
          radius: Radius.circular(rr), clockwise: true);
  } else {
    p
      ..lineTo(s.width, s.height - r)
      ..quadraticBezierTo(s.width, s.height, s.width - r, s.height);
  }
  return p
    ..lineTo(r, s.height)
    ..quadraticBezierTo(0.0, s.height, 0.0, s.height - r)
    ..close();
}

class _QFolderTabClip extends CustomClipper<Path> {
  const _QFolderTabClip(this.tab, {this.bw = 0.0, this.bh = 0.0});
  final double tab, bw, bh;
  static const notch = 18.0;

  @override
  Path getClip(Size size) => _qFolderPath(size, tab, bw: bw, bh: bh);

  @override
  bool shouldReclip(_QFolderTabClip old) =>
      old.tab != tab || old.bw != bw || old.bh != bh;
}

/// เส้นขอบบางของการ์ดแฟ้ม (ทับภาพล่างด้วย = ขอบต่อเนื่องรอบรูปทรง)
/// ตัดเป็นสี่เหลี่ยมตามกรอบที่กำหนด (ใช้ตัดเนื้อหาให้อยู่ในการ์ดที่กำลังขยาย)
class _QRectClip extends CustomClipper<Rect> {
  const _QRectClip(this.rect);
  final Rect rect;
  @override
  Rect getClip(Size size) => rect;
  @override
  bool shouldReclip(_QRectClip old) => old.rect != rect;
}

class _QFolderTabEdge extends CustomPainter {
  const _QFolderTabEdge(this.tab, {this.bw = 0.0, this.bh = 0.0});
  final double tab, bw, bh;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
      _qFolderPath(size, tab, bw: bw, bh: bh),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0xFFDADCE0));

  @override
  bool shouldRepaint(_QFolderTabEdge old) =>
      old.tab != tab || old.bw != bw || old.bh != bh;
}

/// idle motion ของภาพประกอบหน้าส่งตรวจ: เล่น [dur] ms ทุก [period] ms (Timer สั่งทีละรอบ ระหว่างพักไม่วาดเฟรม)
/// [painter] วาดทับภาพตามค่า t (0–1 ระหว่างเล่น · พัก = 1 = สถานะจบรอบ)
class _QIdle extends StatefulWidget {
  const _QIdle(
      {required this.period,
      required this.dur,
      required this.delay,
      required this.painter});
  final int period, dur, delay;
  final CustomPainter Function(double t) painter;

  @override
  State<_QIdle> createState() => _QIdleState();
}

class _QIdleState extends State<_QIdle> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: widget.dur), value: 1.0);
  Timer? _t, _d;

  @override
  void initState() {
    super.initState();
    _d = Timer(Duration(milliseconds: widget.delay), () {
      if (!mounted) return;
      _c.forward(from: 0.0);
      _t = Timer.periodic(Duration(milliseconds: widget.period), (_) {
        if (mounted) _c.forward(from: 0.0);
      });
    });
  }

  @override
  void dispose() {
    _d?.cancel();
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) =>
              CustomPaint(painter: widget.painter(_c.value)),
        ),
      );
}

double _qc(double x) => x.clamp(0.0, 1.0).toDouble();

/// ช่องกล้องถ่ายภาพบัตร: กรอบบัตร (สัดส่วนบัตรประชาชน) ตรงกลาง นอกกรอบมืดลง · มุมกรอบขาว → เขียวเมื่อบัตรพอดี
/// ยังไม่ต่อกล้องจริง (ต้องเพิ่มแพ็กเกจ camera) = ภาพจำลอง: บัตรค่อย ๆ เลื่อนเข้ากรอบ พอดี แล้วเลื่อนออก วนไป
/// [shot] = ถ่ายแล้ว: วาบขาว ภาพนิ่งที่ตำแหน่งพอดีกรอบ เส้นสแกนวิ่งระหว่างอ่าน
class _QCamFinder extends StatefulWidget {
  const _QCamFinder(
      {required this.shot,
      this.photo,
      this.still = false,
      this.face,
      this.done = false,
      this.noMatch = false});
  final bool shot;

  /// เทียบเสร็จแล้ว (แสดงผลอยู่): ไม่มีเส้นสแกน ป้ายบอกผล
  final bool done;

  /// ผู้ใช้เลือกว่าไม่มีในรายชื่อ: ป้ายบอก "ยังไม่มีประวัติในระบบ" (สีกลาง ไม่ใช่เขียว)
  final bool noMatch;

  /// สแกนใบหน้า: กรอบวงรี + รูปใบหน้าจำลอง (asset) · null = ถ่ายภาพบัตร
  final String? face;

  /// ภาพนิ่งท่าพอดีกรอบ (ใช้ระหว่างการ์ดขยายจากเมนู)
  final bool still;

  /// ภาพที่ถ่ายจริง (path) · ว่าง/null = ใช้บัตรจำลอง
  final String? photo;

  @override
  State<_QCamFinder> createState() => _QCamFinderState();
}

class _QCamFinderState extends State<_QCamFinder>
    with TickerProviderStateMixin {
  // เริ่มที่จังหวะล็อกกรอบ (ต่อจากภาพบนจอแท็บเล็ตในเมนูที่บัตรพอดีกรอบอยู่แล้ว) แล้วเล่าเรื่องวนต่อ
  late final AnimationController _aim = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 6000), value: 0.54);

  @override
  void initState() {
    super.initState();
    if (!widget.still) _aim.repeat();
  }

  late final AnimationController _flash = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didUpdateWidget(_QCamFinder old) {
    super.didUpdateWidget(old);
    if (widget.shot && !old.shot) {
      _aim.stop();
      _flash.forward(from: 0.0);
    } else if (!widget.shot && old.shot) {
      _flash.value = 0.0;
      _aim.repeat();
    }
  }

  @override
  void dispose() {
    _aim.dispose();
    _flash.dispose();
    super.dispose();
  }

  // ท่าบัตรจำลองตามเวลา (หมุนแบบ 3D): 0–0.34 พลิกเข้า (หมุนแกน Y จากเกือบตั้งฉาก + เอียงแกน X แล้ววางราบ
  // เกินนิดแล้วนิ่ง) · 0.34–0.82 พอดีกรอบ · 0.82–1 พลิกออกอีกทางแล้วจาง (วนใหม่)
  static IdCardPose _pose(double t) => IdCardPose.at(t);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18.0),
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final face = widget.face;
        // กรอบบัตร: กว้าง 78% ของช่อง สัดส่วน 290:184 (บัตรประชาชน) · ใบหน้า = วงรีตั้ง สูงเกือบเต็มช่อง
        final fw = math.min(w * 0.78, (h - 96.0) * 290.0 / 184.0);
        final oh = h - 120.0;
        final frame = face != null
            ? Rect.fromCenter(
                center: Offset(w / 2, h / 2 + 12.0),
                width: oh * 0.78,
                height: oh)
            : Rect.fromCenter(
                center: Offset(w / 2, h / 2 + 8.0),
                width: fw,
                height: fw * 184.0 / 290.0);
        return AnimatedBuilder(
          animation: Listenable.merge([_aim, _flash]),
          builder: (context, _) {
            final tt = widget.shot || widget.still ? 0.7 : _aim.value;
            final p = _pose(tt);
            final fp = FacePose.at(tt);
            final fit = widget.shot || (face != null ? fp.fit : p.fit);
            final f = _flash.value;
            final real = (widget.photo ?? '').isNotEmpty;
            return Stack(children: [
              if (real)
                Positioned.fill(
                  child: kIsWeb
                      ? Image.network(widget.photo!, fit: BoxFit.cover)
                      : Image.file(File(widget.photo!), fit: BoxFit.cover),
                ),
              // พื้นโต๊ะใต้กล้อง (จำลอง)
              if (!real)
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.0, -0.2),
                        radius: 1.1,
                        colors: [Color(0xFF5A6478), Color(0xFF2A303A)],
                      ),
                    ),
                  ),
                ),
              // ใบหน้า: ภาพจากกล้องจำลอง เลื่อน/ซูมจนหน้าอยู่กลางวงรี
              if (!real && face != null)
                Positioned.fill(child: FaceSim(pose: fp, frame: frame)),
              // บัตร (หมุนแบบ 3D มี perspective)
              if (!real && face == null)
                Positioned.fromRect(
                  rect: frame,
                  child: Transform.translate(
                    offset: Offset(p.dx * w, p.dy * h),
                    child: IdCard3D(pose: p, face: const _QIdCard(w: 290.0)),
                  ),
                ),
              // กรอบ: นอกกรอบมืด + มุมกรอบ
              Positioned.fill(
                child: CustomPaint(
                    painter: IdCardFramePainter(
                        frame: frame,
                        fit: fit,
                        snap: face != null ? fp.snap : p.snap,
                        oval: face != null)),
              ),
              // คำแนะนำเหนือกรอบ
              Positioned(
                left: 0.0,
                right: 0.0,
                top: face != null ? 12.0 : frame.top - 46.0,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Container(
                      key: ValueKey(fit),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14.0, vertical: 7.0),
                      decoration: BoxDecoration(
                        color: fit && !widget.noMatch
                            ? _green
                            : Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      child: Text(
                          widget.noMatch
                              ? 'ยังไม่มีประวัติในระบบ'
                              : widget.done
                                  ? 'พบผู้ป่วยที่หน้าตรงกัน'
                                  : widget.shot
                                      ? face != null
                                          ? 'สแกนแล้ว กำลังเทียบใบหน้า'
                                          : 'ถ่ายแล้ว กำลังอ่านข้อมูล'
                                      : fit
                                          ? face != null
                                              ? 'พอดีกรอบแล้ว กดสแกนได้เลย'
                                              : 'พอดีกรอบแล้ว กดถ่ายภาพได้เลย'
                                          : face != null
                                              ? 'ให้ใบหน้าอยู่ในกรอบ'
                                              : 'วางบัตรด้านหน้าให้พอดีกรอบ',
                          style: TextStyle(
                              fontFamily: _fontFam,
                              fontFamilyFallback: _fontFb,
                              fontSize: 13.0,
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ),
              // ถ่ายแล้ว: เส้นสแกนวิ่งบนบัตร
              if (widget.shot && !widget.done && f > 0.15)
                Positioned(
                  left: frame.left + 10.0,
                  width: frame.width - 20.0,
                  top: frame.top +
                      frame.height * ((f - 0.15) / 0.85 * 2.0 % 1.0),
                  height: 3.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                            color: _green.withValues(alpha: 0.9),
                            blurRadius: 12.0,
                            spreadRadius: 2.0),
                      ],
                    ),
                  ),
                ),
              // วาบขาวตอนกดถ่าย
              if (f > 0.0 && f < 0.25)
                Positioned.fill(
                  child: ColoredBox(
                      color: Colors.white
                          .withValues(alpha: 0.9 * (1.0 - f / 0.25))),
                ),
            ]);
          },
        );
      }),
    );
  }
}

/// อุบัติเหตุหมู่: ไฟไซเรนกะพริบ (พิกัดภาพ 1285×899) · แดงกะพริบคู่ครึ่งรอบแรก น้ำเงินกะพริบคู่ครึ่งหลัง
/// แสงฟุ้งเป็นวงไล่สีรอบดวงไฟ + แกนขาวที่ดวงไฟ (ดวงไฟติด) · ไฟเหลืองหายใจช้า
class _QIdleSiren extends CustomPainter {
  const _QIdleSiren(this.t);
  final double t;

  static const _barRed = Offset(128.6, 129.7), _barBlue = Offset(144.8, 137.6);
  static const _reds = [
    Offset(383.8, 178.4),
    Offset(452.2, 184.4),
    Offset(727.6, 134.0)
  ];
  static const _blues = [Offset(532.2, 171.2), Offset(661.8, 146.4)];
  static const _amber = Offset(599.2, 158.2);

  // กะพริบคู่: ติด [a, a+0.1] และ [a+0.16, a+0.26]
  static double _blink(double t, double a) {
    double bump(double s, double e) =>
        t < s || t > e ? 0.0 : math.sin(math.pi * (t - s) / (e - s));
    return math.max(bump(a, a + 0.1), bump(a + 0.16, a + 0.26));
  }

  void _glow(Canvas canvas, Offset c, Color col, double k, double r) {
    if (k <= 0.0) return;
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            col.withValues(alpha: 0.8 * k),
            col.withValues(alpha: 0.3 * k),
            col.withValues(alpha: 0.0),
          ], stops: const [
            0.0,
            0.35,
            1.0
          ]).createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(
        c, r * 0.14, Paint()..color = Colors.white.withValues(alpha: 0.7 * k));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const red = Color(0xFFFF4B3E), blue = Color(0xFF3D8BFF);
    final kr = _blink(t, 0.0), kb = _blink(t, 0.5);
    _glow(canvas, _barRed, red, kr, 96.0);
    _glow(canvas, _barBlue, blue, kb, 96.0);
    for (final p in _reds) {
      _glow(canvas, p, red, kr * 0.9, 62.0);
    }
    for (final p in _blues) {
      _glow(canvas, p, blue, kb * 0.9, 62.0);
    }
    _glow(canvas, _amber, const Color(0xFFFFB020),
        0.35 * (0.5 - 0.5 * math.cos(2.0 * math.pi * t)), 34.0);
  }

  @override
  bool shouldRepaint(_QIdleSiren old) => old.t != t;
}

/// ถ่ายภาพบัตร: วาบขาวบนบัตรในจอ (พิกัด SVG 512×576 เลื่อนลง 64) แล้วเหรียญถูกเขียวเด้งที่มุมขวาบนของบัตร
class _QIdlePhoto extends CustomPainter {
  const _QIdlePhoto(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1.0) return;
    canvas.save();
    canvas.translate(0.0, 64.0);
    const tl = Offset(182.6, 254.5), tr = Offset(263.2, 240.2);
    const br = Offset(279.8, 285.9), bl = Offset(200.4, 304.4);
    const c = Offset(231.5, 271.3);
    Offset ex(Offset p) => c + (p - c) * 1.06;
    final flash = t < 0.12 ? t / 0.12 : _qc(1.0 - (t - 0.12) / 0.3);
    if (flash > 0.0) {
      canvas.drawPath(
          Path()
            ..moveTo(ex(tl).dx, ex(tl).dy)
            ..lineTo(ex(tr).dx, ex(tr).dy)
            ..lineTo(ex(br).dx, ex(br).dy)
            ..lineTo(ex(bl).dx, ex(bl).dy)
            ..close(),
          Paint()..color = Color.fromRGBO(255, 255, 255, 0.9 * flash));
    }
    // เหรียญถูก: เด้งหลังวาบ แล้วจางก่อนจบรอบ
    final pop = Curves.easeOutBack.transform(_qc((t - 0.3) / 0.25));
    final fade = _qc((1.0 - t) / 0.15);
    if (pop > 0.0) {
      final p = tr + const Offset(-2.0, -2.0);
      final r = 9.0 * pop;
      canvas.drawCircle(
          p, r, Paint()..color = Color.fromRGBO(92, 216, 144, fade));
      final ck = Path()
        ..moveTo(p.dx - r * 0.42, p.dy)
        ..lineTo(p.dx - r * 0.1, p.dy + r * 0.32)
        ..lineTo(p.dx + r * 0.45, p.dy - r * 0.3);
      canvas.drawPath(
          ck,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2 * pop
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = Color.fromRGBO(255, 255, 255, fade));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_QIdlePhoto old) => old.t != t;
}

/// สายรัดข้อมือคล้องเป็นวงของผู้ป่วยไม่ทราบชื่อ (112×64): ป้ายขาวมี ? แทนรูป
/// idle: แถบชื่อชั่วคราวค่อย ๆ พิมพ์ลงบนป้าย · พัก = พิมพ์ครบ
class _QBlankBand extends CustomPainter {
  const _QBlankBand(this.t);
  final double t;

  static const _c = Offset(56.0, 20.0); // กลางวงบน
  // สูงน้อยกว่าความลึกของวง = มองทะลุกลางวงได้ (ไม่งั้นดูเป็นตลับกลม)
  static const _rx = 50.0, _ry = 17.0, _h = 24.0;

  /// จุดบนผิวด้านหน้า: [a] องศารอบวง (0 = หน้าสุด) · [v] ลงจากขอบบน
  static Offset _at(double a, double v) {
    final q = a * math.pi / 180.0;
    return Offset(_c.dx + _rx * math.sin(q), _c.dy + _ry * math.cos(q) + v);
  }

  static Path _patch(double a0, double a1, double v0, double v1) {
    final p = Path();
    for (var i = 0; i <= 24; i++) {
      final o = _at(a0 + (a1 - a0) * i / 24.0, v0);
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    for (var i = 24; i >= 0; i--) {
      final o = _at(a0 + (a1 - a0) * i / 24.0, v1);
      p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  void _bar(Canvas canvas, double a0, double a1, double v, Color c) {
    if (a1 - a0 < 0.5) return;
    final p = Path();
    for (var i = 0; i <= 16; i++) {
      final o = _at(a0 + (a1 - a0) * i / 16.0, v);
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3.4
          ..color = c);
  }

  /// แผ่นมุมมน = ถมแล้วลากขอบหนามุมมนสีเดียวกัน
  void _round(Canvas canvas, Path p, Color c, double r) {
    canvas.drawPath(p, Paint()..color = c);
    canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = r * 2.0
          ..color = c);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // เอียงนิด เหมือนวางไว้ (ท่าเดียวกับแท็บเล็ตในการ์ดอื่น)
    canvas.translate(size.width / 2.0, size.height / 2.0);
    canvas.rotate(-0.10);
    canvas.translate(-56.0, -32.0);
    // ผิวในของวง
    canvas.drawPath(
        _patch(90.0, 270.0, 0.0, _h), Paint()..color = const Color(0xFF2554BB));
    // ความหนาของสาย: ขอบบนสว่าง
    canvas.drawOval(
        Rect.fromCenter(center: _c, width: _rx * 2.0, height: _ry * 2.0),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFF8FB4FF));
    // ผิวหน้า
    canvas.drawPath(
        _patch(-90.0, 90.0, 0.0, _h), Paint()..color = const Color(0xFF4273E3));
    canvas.drawPath(
        _patch(62.0, 90.0, 0.0, _h), Paint()..color = const Color(0xFF3563CF));
    // แป๊กล็อกสาย
    for (final v in [7.5, 16.5]) {
      final o = _at(63.0, v);
      canvas.drawOval(Rect.fromCenter(center: o, width: 4.0, height: 5.0),
          Paint()..color = const Color(0xFFDBE5FC));
    }
    // ป้ายขาว
    _round(canvas, _patch(-58.0, 45.0, 5.0, _h - 5.0), Colors.white, 2.0);
    // ช่องรูป: ไม่รู้ว่าเป็นใคร
    _round(canvas, _patch(-53.0, -26.0, 6.5, _h - 6.5), const Color(0xFFC9DBFF),
        1.5);
    final q = TextPainter(
        text: TextSpan(
            text: '?',
            style: _qSceneText(12.5, color: _blue, weight: FontWeight.w700)
                .copyWith(height: 1.0)),
        textDirection: TextDirection.ltr)
      ..layout();
    final o = _at(-39.0, _h / 2.0);
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(0.26);
    q.paint(canvas, Offset(-q.width / 2.0, -q.height / 2.0));
    canvas.restore();
    // ชื่อชั่วคราว (พิมพ์) + บรรทัด HN
    final type = t >= 1.0 ? 1.0 : _qc((t - 0.12) / 0.6);
    _bar(canvas, -14.0, -14.0 + 52.0 * type, 9.0, _blue);
    _bar(canvas, -14.0, 16.0, 15.6, const Color(0xFFB6BCD0));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_QBlankBand old) => old.t != t;
}

/// วาด idle เดิม (พิกัด 226×240) ลงบนภาพเต็ม 320×320: ภาพเดียวกัน ต่างแค่ขนาดและตำแหน่ง
class _QIdleFull extends CustomPainter {
  _QIdleFull.face(double t) : child = _QIdleFace(t);
  _QIdleFull.hn(double t) : child = _QIdleHn(t);
  _QIdleFull.name() : child = const _QNameScreen();
  _QIdleFull.miss([double pop = 1.0]) : child = _QMissScreen(pop);
  final CustomPainter child;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(14.17, 9.43);
    canvas.scale(1.1956);
    child.paint(canvas, const Size(226.0, 240.0));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_QIdleFull old) => true;
}

/// สแกนหน้า: เส้นสแกนเขียวเรืองกวาดบนลงล่างในช่องรูปหน้าบนจอ (พิกัด SVG viewBox 118,160 226×240)
class _QIdleFace extends CustomPainter {
  const _QIdleFace(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1.0) return;
    canvas.save();
    canvas.translate(-118.0, -160.0);
    const tl = Offset(191.9, 248.7), tr = Offset(245.5, 235.7);
    const br = Offset(271.7, 304.4), bl = Offset(217.1, 316.1);
    canvas.clipPath(Path()
      ..moveTo(tl.dx, tl.dy)
      ..lineTo(tr.dx, tr.dy)
      ..lineTo(br.dx, br.dy)
      ..lineTo(bl.dx, bl.dy)
      ..close());
    final e = Curves.easeInOutSine.transform(t);
    final env = math.sin(t * math.pi);
    for (var k = 0; k < 6; k++) {
      final q = _qc(e - k * 0.03);
      final a = Offset.lerp(tl, bl, q)!, b = Offset.lerp(tr, br, q)!;
      canvas.drawLine(
          a,
          b,
          Paint()
            ..strokeWidth = k == 0 ? 2.0 : 4.0
            ..color = k == 0
                ? Color.fromRGBO(92, 216, 144, env)
                : Color.fromRGBO(92, 216, 144, 0.16 * env * (1.0 - k / 6.0)));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_QIdleFace old) => old.t != t;
}

/// ค้นหา HN: บนจอแท็บเล็ต (ระนาบจอเอียงตามมุมมอง = matrix เดียวกับ SVG) พิมพ์ = แผ่นขาวทับแถบข้อความค่อย ๆ หด
/// แล้วแถวผลลัพธ์ปรากฏ (แผ่นสีจอทับจางหาย) · พัก = แสดงครบ
class _QIdleHn extends CustomPainter {
  const _QIdleHn(this.t);
  final double t;

  static final Float64List _m = Float64List.fromList([
    0.972123, -0.234473, 0, 0, //
    0.387425, 0.921901, 0, 0, //
    0, 0, 1, 0, //
    141.900, 203.700, 0, 1,
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1.0) return;
    canvas.save();
    canvas.translate(-118.0, -160.0);
    canvas.transform(_m);
    const x = 9.349, y = 60.115, ry = 89.115, bw = 98.160, tw = 49.080;
    final inA = _qc(t / 0.06);
    final type = _qc((t - 0.08) / 0.42);
    final found = _qc((t - 0.58) / 0.1);
    final x0 = x + 25.0 + tw * type;
    if (type < 1.0) {
      canvas.drawRect(Rect.fromLTRB(x0, y + 5.0, x + 25.0 + tw + 6.0, y + 17.0),
          Paint()..color = Color.fromRGBO(255, 255, 255, inA));
    }
    if (found < 1.0) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(x - 0.6, ry - 0.6, bw + 1.2, 31.2),
              const Radius.circular(8.0)),
          Paint()..color = Color.fromRGBO(65, 74, 96, inA * (1.0 - found)));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_QIdleHn old) => old.t != t;
}

/// กรอกชื่อ: จอเดียวกับ [_QIdleHn] แต่เป็นฟอร์มผู้ป่วยใหม่ (ยังไม่มีรูป) มีแป้นพิมพ์ · ภาพนิ่ง
/// การ์ดขาวทับแถบค้นหาและแถวผลลัพธ์ของภาพเดิมพอดี (ขอบขวาเดียวกัน ไม่ทับนิ้วโป้ง)
class _QNameScreen extends CustomPainter {
  const _QNameScreen();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(-118.0, -160.0);
    canvas.transform(_QIdleHn._m);
    Paint fill(int c) => Paint()..color = Color(c);
    RRect rr(double l, double t, double r, double b, double q) =>
        RRect.fromRectAndRadius(Rect.fromLTRB(l, t, r, b), Radius.circular(q));
    canvas.drawRRect(rr(8.7, 30.0, 108.1, 120.0, 9.0), fill(0xFFFFFFFF));
    // รูปผู้ป่วยใหม่ = เงาคน ยังไม่มีรูป
    final pic = rr(18.0, 39.0, 46.0, 73.0, 5.0);
    canvas.drawRRect(pic, fill(0xFFDCE3EF));
    canvas.save();
    canvas.clipRRect(pic);
    canvas.drawCircle(const Offset(32.0, 53.0), 6.6, fill(0xFFA9B4CA));
    canvas.drawOval(
        const Rect.fromLTRB(20.5, 62.5, 43.5, 86.0), fill(0xFFA9B4CA));
    canvas.restore();
    canvas.drawRRect(rr(54.0, 47.0, 96.0, 53.0, 3.0), fill(0xFFB9BFD1));
    canvas.drawRRect(rr(54.0, 59.0, 82.0, 65.0, 3.0), fill(0xFFB9BFD1));
    // ช่องชื่อที่กำลังพิมพ์
    canvas.drawRRect(rr(18.0, 84.0, 99.0, 108.0, 7.0), fill(0xFFE8EDF6));
    canvas.drawRRect(rr(26.0, 92.6, 76.0, 99.4, 3.4), fill(0xFF001A80));
    canvas.drawRRect(rr(80.0, 89.4, 82.2, 102.6, 1.0), fill(0xFF001A80));
    // แป้นพิมพ์
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 7; c++) {
        final l = 9.4 + c * 14.1, y = 129.0 + r * 13.4;
        canvas.drawRRect(rr(l, y, l + 11.6, y + 10.6, 2.6), fill(0xFF5C6682));
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_QNameScreen old) => false;
}

/// ค้นแล้วไม่พบ: จอเดียวกับ [_QIdleHn] แถวผลลัพธ์กลายเป็นเงาคนว่าง + กากบาทแดงแทนเครื่องหมายถูกเขียว
class _QMissScreen extends CustomPainter {
  const _QMissScreen(this.pop);

  /// กากบาทเด้งขึ้น 0..1
  final double pop;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(-118.0, -160.0);
    canvas.transform(_QIdleHn._m);
    Paint fill(int c) => Paint()..color = Color(c);
    RRect rr(double l, double t, double r, double b, double q) =>
        RRect.fromRectAndRadius(Rect.fromLTRB(l, t, r, b), Radius.circular(q));
    // ทับแถวผลลัพธ์เดิม (ขนาดเดียวกับที่ _QIdleHn ใช้ทับ)
    canvas.drawRRect(rr(8.7, 88.5, 108.1, 119.7, 8.0), fill(0xFFFFFFFF));
    final pic = rr(14.6, 93.6, 36.0, 114.6, 3.6);
    canvas.drawRRect(pic, fill(0xFFDCE3EF));
    canvas.save();
    canvas.clipRRect(pic);
    canvas.drawCircle(const Offset(25.3, 101.6), 4.4, fill(0xFFA9B4CA));
    canvas.drawOval(
        const Rect.fromLTRB(17.2, 107.6, 33.4, 124.0), fill(0xFFA9B4CA));
    canvas.restore();
    canvas.drawRRect(rr(42.0, 97.4, 82.0, 102.2, 2.4), fill(0xFFDCE1EA));
    canvas.drawRRect(rr(42.0, 106.2, 68.0, 111.0, 2.4), fill(0xFFDCE1EA));
    const c = Offset(95.2, 104.0);
    if (pop <= 0.0) return canvas.restore();
    canvas.translate(c.dx, c.dy);
    canvas.scale(pop);
    canvas.translate(-c.dx, -c.dy);
    canvas.drawCircle(c, 6.8, fill(0xFFD93025));
    final x = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        c + const Offset(-2.4, -2.4), c + const Offset(2.4, 2.4), x);
    canvas.drawLine(
        c + const Offset(2.4, -2.4), c + const Offset(-2.4, 2.4), x);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_QMissScreen old) => old.pop != pop;
}

/// อ่านบัตรสำเร็จ: วงแสงเขียว 2 วงกระจายจากไฟเครื่องแล้วจาง (เล่นครั้งเดียว)
class _QDoneRing extends CustomPainter {
  const _QDoneRing({required this.center, required this.t});
  final Offset center;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var r = 0; r < 2; r++) {
      final p = ((t - r * 0.25) / 0.75).clamp(0.0, 1.0);
      if (p <= 0.0 || p >= 1.0) continue;
      canvas.drawCircle(
          center,
          8.0 + 46.0 * p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5 * (1.0 - p) + 0.5
            ..color = Color.fromRGBO(92, 216, 144, 0.9 * (1.0 - p)));
    }
  }

  @override
  bool shouldRepaint(_QDoneRing old) => old.t != t || old.center != center;
}

/// shimmer บนปุ่มหลัก: แถบแสงขาวนุ่มทแยงวิ่งซ้าย → ขวาเฉพาะบนเนื้อปุ่ม ทุก ~2.6 วินาที
/// (Timer สั่งทีละรอบ ระหว่างพักไม่วาดเฟรม) · [on] = false = ไม่มีผล
class _QShimmer extends StatefulWidget {
  const _QShimmer({required this.child, this.on = true});
  final Widget child;
  final bool on;

  @override
  State<_QShimmer> createState() => _QShimmerState();
}

class _QShimmerState extends State<_QShimmer>
    with SingleTickerProviderStateMixin {
  // สร้างตอนเริ่มเลย (ไม่ lazy): ปุ่มที่ไม่เคยแสดงประกาย ถ้าสร้างใน dispose จะ assert (ancestor ถูกถอดแล้ว)
  late final AnimationController _c;
  Timer? _t, _d;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100), value: 1.0);
    if (!widget.on) return;
    _d = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      _c.forward(from: 0.0);
      _t = Timer.periodic(const Duration(milliseconds: 2600), (_) {
        if (mounted) _c.forward(from: 0.0);
      });
    });
  }

  @override
  void dispose() {
    _d?.cancel();
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.on) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final v = Curves.easeInOutSine.transform(_c.value);
        if (_c.value >= 1.0) return child!;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (r) => LinearGradient(
            begin: Alignment(-2.4 + 4.4 * v, -0.6),
            end: Alignment(-1.4 + 4.4 * v, 0.6),
            colors: const [
              Color(0x00FFFFFF),
              Color(0x59FFFFFF),
              Color(0x00FFFFFF),
            ],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(r),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// กรอบตัดตัวคนบนการ์ดผู้บาดเจ็บ: เปิดด้านบน [top] พิกเซล (หัวยื่นพ้นขอบการ์ด) · ข้างและล่างตามกรอบภาพ มุมล่างมน [radius]
/// จุดกลางหน้าในกรอบภาพตัวคน (x, y, ย่อ) · เด็กหัวใหญ่กว่า (สัดส่วนการ์ตูน) ย่อให้เท่าผู้ใหญ่และยกให้คางพ้นเส้นตัด
const _mciHeads = <String?, (double, double, double)>{
  null: (0.45, 0.19, 1.0),
  'woman': (0.44, 0.195, 1.0),
  'boy': (0.44, 0.255, 0.85),
  'girl': (0.43, 0.28, 0.83),
  'elder_m': (0.44, 0.19, 1.0),
  'elder_w': (0.435, 0.195, 1.0),
};

/// เมทริกซ์ความอิ่มสี: 1 = สีเดิม · 0 = เทา (น้ำหนักความสว่าง Rec. 709)
List<double> _mciSat(double s) {
  const r = 0.2126, g = 0.7152, b = 0.0722;
  final i = 1.0 - s;
  return [
    r * i + s, g * i, b * i, 0.0, 0.0, //
    r * i, g * i + s, b * i, 0.0, 0.0, //
    r * i, g * i, b * i + s, 0.0, 0.0, //
    0.0, 0.0, 0.0, 1.0, 0.0, //
  ];
}

/// หน้าส่งสำเร็จของอุบัติเหตุหมู่ (เขียวทั้งการ์ด) ภาษาเดียวกับบันทึกสำเร็จของ workflow ([_SaveBurst]):
/// 1) สีเขียวแผ่จากปุ่มส่ง (มุมขวาล่าง) จนเต็มการ์ด 2) เหรียญสำเร็จดีดขึ้น พลิก แล้วลงกลาง + confetti
/// 3) "ส่งเข้าห้องฉุกเฉินเรียบร้อย" + จำนวน เวลา 4) ปุ่มขาว ไปรายชื่อผู้ป่วย / รับเพิ่ม
/// ไม่ปิดเอง (ผู้ใช้ 2026-12-02: ส่งแล้วอยู่หน้าเดิม)
class _MciSentSuccess extends StatefulWidget {
  const _MciSentSuccess(
      {super.key,
      required this.count,
      required this.at,
      required this.by,
      required this.base,
      required this.onList,
      required this.onMore,
      this.title = 'ส่งเข้าห้องฉุกเฉินเรียบร้อย',
      this.lines,
      this.listLabel = 'ไปที่รายชื่อผู้ป่วย',
      this.moreLabel = 'รับผู้บาดเจ็บเพิ่ม'});
  final int count;
  final DateTime at;
  final String by;
  final TextStyle base;
  final VoidCallback onList, onMore;
  // ใช้ซ้ำกับรวมเวชระเบียนสำเร็จ: หัวข้อ บรรทัดรอง ชื่อปุ่ม (moreLabel null = ไม่มีปุ่มรอง)
  final String title;
  final List<String>? lines;
  final String listLabel;
  final String? moreLabel;

  @override
  State<_MciSentSuccess> createState() => _MciSentSuccessState();
}

class _MciSentSuccessState extends State<_MciSentSuccess>
    with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600))
    ..addListener(() {
      if (!_confetti.isRunning && _c.value >= 0.5) {
        _confetti.start();
        _fx.forward();
        HapticFeedback.mediumImpact();
      }
    })
    ..forward();
  final _confetti = Stopwatch();
  // confetti ร่วงจนจบ ~1.9 วิหลังเริ่ม (นานกว่าแอนิเมชันหลัก): ตัวนับแยกให้วาดต่อจนร่วงหมด ไม่ค้างกลางอากาศ
  late final AnimationController _fx = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void dispose() {
    _fx.dispose();
    _c.dispose();
    super.dispose();
  }

  static double _seg(double v, double a, double b,
          [Curve c = Curves.easeOutCubic]) =>
      c.transform(((v - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => GestureDetector(
        // กันแตะทะลุไปหน้าตรวจก่อนส่งข้างใต้
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          final center = Offset(w / 2, h * 0.36);
          // ปุ่มส่งอยู่มุมขวาล่างของการ์ด (footer)
          final from = Offset(w - 124.0, h - 44.0);
          return AnimatedBuilder(
            animation: Listenable.merge([_c, _fx]),
            builder: (context, _) {
              // มือถือ: ปุ่มแบ่งครึ่งเต็มกว้าง (เดิมกว้างตามข้อความ ล้นจอ 360)
              final phone = MediaQuery.sizeOf(context).width < 600.0;
              Widget wide(Widget w) => phone ? Expanded(child: w) : w;
              final t = _c.value;
              final green = _seg(t, 0.0, 0.3, Curves.easeInOutCubic);
              // เหรียญ: ดีดจากปุ่มส่ง โค้งขึ้นเลยกลางแล้วตกลงกลาง พลิก 3 รอบ เร็วแล้วช้า
              const t0 = 0.16, t1 = 0.5;
              final fly = ((t - t0) / (t1 - t0)).clamp(0.0, 1.0);
              final x = from.dx +
                  (center.dx - from.dx) * Curves.easeOutCubic.transform(fly);
              final y = from.dy +
                  (center.dy - from.dy) * Curves.easeOutBack.transform(fly);
              final flip =
                  (1 - Curves.easeOutCubic.transform(fly)) * math.pi * 6.0;
              final settle = t > t1
                  ? math.sin((t - t1) / 0.12 * math.pi * 2) *
                      math.exp(-(t - t1) / 0.05) *
                      0.25
                  : 0.0;
              final sc = 1.3 + 1.3 * Curves.easeOutCubic.transform(fly);
              final label = _seg(t, 0.5, 0.66);
              final act = _seg(t, 0.62, 0.82);
              final hh = widget.at.hour.toString().padLeft(2, '0');
              final mm = widget.at.minute.toString().padLeft(2, '0');
              TextStyle ts(double size, FontWeight wt, [double a = 1.0]) =>
                  widget.base.copyWith(
                      fontSize: size,
                      fontWeight: wt,
                      color: Colors.white.withValues(alpha: a),
                      decoration: TextDecoration.none);
              return Stack(children: [
                Positioned.fill(
                  child: CustomPaint(painter: _MciGreenArt(green, from)),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                        painter: _SaveConfetti(
                            sec: _confetti.elapsedMilliseconds / 1000.0,
                            from: center,
                            clip: Offset.zero & Size(w, h))),
                  ),
                ),
                if (t >= t0)
                  Positioned(
                    left: x - 70.0,
                    top: y - 70.0,
                    width: 140.0,
                    height: 140.0,
                    child: IgnorePointer(
                      child: CustomPaint(
                          painter: _CoinFlipArt(
                              flip: flip + settle + 0.5 * fly,
                              yaw: -0.38 * Curves.easeOutCubic.transform(fly),
                              roll: -0.35 * (1 - fly) + 0.08 * fly,
                              scale: sc / 2.6)),
                    ),
                  ),
                Positioned(
                  left: 24.0,
                  right: 24.0,
                  top: center.dy + 76.0,
                  child: Opacity(
                    opacity: label,
                    child: Transform.translate(
                      offset: Offset(0.0, 8.0 * (1 - label)),
                      child: Column(children: [
                        Text(widget.title,
                            textAlign: TextAlign.center,
                            style: ts(24.0, FontWeight.w700)),
                        const SizedBox(height: 6.0),
                        for (final l in widget.lines ??
                            [
                              'ผู้บาดเจ็บ ${widget.count} ราย อยู่ในรายชื่อรอตรวจห้องฉุกเฉิน'
                            ])
                          Text(l,
                              textAlign: TextAlign.center,
                              style: ts(15.0, FontWeight.w600, 0.95)),
                        const SizedBox(height: 4.0),
                        Text(
                            '${widget.by.isEmpty ? '' : '${widget.by}  '}เวลา $hh:$mm น.',
                            textAlign: TextAlign.center,
                            style: ts(13.0, FontWeight.w500, 0.85)),
                      ]),
                    ),
                  ),
                ),
                // ปุ่ม: ไปรายชื่อผู้ป่วย (หลัก ขาว) · รับผู้บาดเจ็บเพิ่ม (รอง ขอบขาว) ตำแหน่งเดียวกับ footer เดิม
                Positioned(
                  left: phone ? 16.0 : null,
                  right: phone ? 16.0 : 28.0,
                  // มือถือ: พ้นแถบ home ระดับเดียวกับปุ่มหลักหน้าอื่น
                  bottom: phone
                      ? MediaQueryData.fromView(View.of(context))
                              .viewPadding
                              .bottom +
                          4.0
                      : 20.0,
                  child: IgnorePointer(
                    ignoring: act < 0.5,
                    child: Opacity(
                      opacity: act,
                      child: Transform.translate(
                        offset: Offset(0.0, 12.0 * (1 - act)),
                        child: Row(
                            mainAxisSize:
                                phone ? MainAxisSize.max : MainAxisSize.min,
                            children: [
                              if (widget.moreLabel case final more?) ...[
                                wide(_Press(
                                  radius: 100.0,
                                  child: GestureDetector(
                                    onTap: widget.onMore,
                                    child: Container(
                                      height: 46.0,
                                      padding: EdgeInsets.symmetric(
                                          horizontal: phone ? 10.0 : 22.0),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(100.0),
                                        border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.7)),
                                      ),
                                      child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(more,
                                              style:
                                                  ts(15.0, FontWeight.w700))),
                                    ),
                                  ),
                                )),
                                const SizedBox(width: 10.0),
                              ],
                              wide(_Press(
                                radius: 100.0,
                                child: GestureDetector(
                                  onTap: widget.onList,
                                  child: Container(
                                    height: 46.0,
                                    padding: EdgeInsets.symmetric(
                                        horizontal: phone ? 10.0 : 28.0),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius:
                                          BorderRadius.circular(100.0),
                                    ),
                                    child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(widget.listLabel,
                                            style: widget.base.copyWith(
                                                fontSize: 15.0,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFF1E8E3E),
                                                decoration:
                                                    TextDecoration.none))),
                                  ),
                                ),
                              )),
                            ]),
                      ),
                    ),
                  ),
                ),
              ]);
            },
          );
        }),
      );
}

/// พื้นเขียวของหน้าส่งสำเร็จ: วงกลมแผ่จากปุ่มส่งจนเต็มการ์ด · สีชุดเดียวกับบันทึกสำเร็จของ workflow
class _MciGreenArt extends CustomPainter {
  _MciGreenArt(this.v, this.from);
  final double v;
  final Offset from;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.clipRect(r);
    canvas.drawCircle(
      from,
      v * (size.height + size.width) * 1.1,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2FA352), Color(0xFF1E8E3E)],
        ).createShader(r),
    );
  }

  @override
  bool shouldRepaint(_MciGreenArt o) => o.v != v || o.from != from;
}

/// การ์ดผู้ป่วยจริงปรากฏแบบพลิกการ์ด 3D (หน้าระบุตัวตนอุบัติเหตุหมู่):
/// 1) หน้าการ์ดสีเขียว (ภาษาเดียวกับบันทึกสำเร็จ) เลื่อนเข้าจากลูกศร + เหรียญ ✓ เด้ง พร้อมข้อความ [label]
/// (รวม 3.4 วิ: เข้า 0.6 · ค้างหน้าเขียวให้อ่านทัน · พลิก 1.7 เร่งนุ่มแบบ sine · แสงกวาด 0.7)
/// 2) พลิกรอบแกนตั้ง: ง้างถอยนิด แล้วพลิกเลยไปนิดก่อนเข้าที่ · การ์ดมีความหนา (ชั้นเขียว/ชั้นขาว)
///    ยกลอยและเอียงหลังตอนกลางทาง เงาที่พื้นแคบลงตามมุมและฟุ้งขึ้นตามความสูง
///    หน้าที่หันออกมืดลง แสงสะท้อนไล่ผ่านหน้าการ์ดตามมุม
/// 3) ด้านหลัง = การ์ดข้อมูลผู้ป่วย ([child]) แถบแสงกวาดทแยง 1 รอบ แล้วเหลือการ์ดเปล่า ๆ (ไม่มี transform)
class _MciFoundAppear extends StatefulWidget {
  const _MciFoundAppear(
      {required this.child,
      required this.size,
      required this.radius,
      this.label = 'พบในระบบ'});
  final Widget child;
  final Size size;
  final double radius;
  final String label;

  @override
  State<_MciFoundAppear> createState() => _MciFoundAppearState();
}

class _MciFoundAppearState extends State<_MciFoundAppear>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3400))
    ..forward();

  // มุมมอง ความหนา จำนวนชั้นของสันการ์ด · เส้นโค้งพลิก = ง้างถอยก่อน แล้วเลยไปนิดก่อนเข้าที่
  static const _persp = 0.0017;
  static const _thick = 10.0;
  static const _slices = 12;
  static const _flipCurve = Cubic(0.37, -0.05, 0.45, 1.06);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double _seg(double v, double a, double b,
          [Curve c = Curves.easeOutCubic]) =>
      c.transform(((v - a) / (b - a)).clamp(0.0, 1.0));

  BorderRadius get _br => BorderRadius.circular(widget.radius);

  Widget _frontFace(double coin) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: _br,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3DB35E), Color(0xFF1E8E3E)],
          ),
        ),
        child: Center(
          child: Transform.scale(
            scale: coin,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox.square(
                  dimension: 72.0,
                  child: FittedBox(child: _SoStatusCoin.done())),
              const SizedBox(height: 12.0),
              Text(widget.label,
                  style:
                      _pt(20.0, color: Colors.white, weight: FontWeight.w700)),
            ]),
          ),
        ),
      );

  /// เงามืดตามมุม + แถบแสงสะท้อน (ตำแหน่ง [glare] -1.6..1.6) ทับหน้าการ์ด
  Widget _lit(Widget face, double shade, double glare, double glareA) =>
      Stack(clipBehavior: Clip.none, children: [
        face,
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: _br,
                color: Color.fromRGBO(11, 27, 63, shade),
              ),
            ),
          ),
        ),
        if (glareA > 0.01 && glare > -1.6 && glare < 1.6)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: _br,
                  gradient: LinearGradient(
                    begin: Alignment(glare - 0.7, -1.0),
                    end: Alignment(glare + 0.7, 1.0),
                    colors: [
                      const Color(0x00FFFFFF),
                      Color.fromRGBO(255, 255, 255, glareA),
                      const Color(0x00FFFFFF),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ]);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value;
          if (t >= 1.0) return child!;
          final w = widget.size.width, h = widget.size.height;
          final enter = _seg(t, 0.0, 0.17);
          final coin = _seg(t, 0.04, 0.22, Curves.easeOutBack);
          final f = _flipCurve.transform(((t - 0.30) / 0.50).clamp(0.0, 1.0));
          final a = math.pi * f;
          final lift = math.sin(a.clamp(0.0, math.pi));
          final showFront = math.cos(a) > 0.0;
          final shine = _seg(t, 0.80, 1.0, Curves.easeInOutSine);
          final dx = -40.0 * (1.0 - enter);
          final s = (0.92 + 0.08 * enter) * (1.0 + 0.05 * lift);
          final base = Matrix4.identity()
            ..setEntry(3, 2, _persp)
            ..translateByDouble(dx, -18.0 * lift, 0.0, 1.0)
            ..scaleByDouble(s, s, s, 1.0)
            ..rotateX(-0.16 * lift)
            ..rotateY(a);
          Widget layer(double z, Widget c, {bool flipBack = false}) {
            final m = base.clone()..translateByDouble(0.0, 0.0, z, 1.0);
            if (flipBack) m.rotateY(math.pi);
            return Positioned.fill(
              child: Transform(
                  alignment: Alignment.center, transform: m, child: c),
            );
          }

          // สันการ์ด: ครึ่งหน้า = เขียวเข้ม ครึ่งหลัง = ขาวเทา (การ์ด 2 ชั้นประกบกัน)
          Widget slice(int k) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: _br,
                  color: k <= _slices ~/ 2
                      ? const Color(0xFF15703A)
                      : const Color(0xFFCDD5E0),
                ),
              );
          double zOf(int k) => -_thick / 2 + _thick * k / _slices;

          Widget face;
          if (showFront) {
            // หันออกจากแสง = มืดลง · แสงสะท้อนวิ่งซ้าย→ขวาระหว่าง 0→90°
            face = _lit(
                _frontFace(coin),
                0.42 * (1.0 - math.cos(a)),
                -1.6 + 3.2 * (a / (math.pi / 2)).clamp(0.0, 1.0),
                a > 0.02 ? 0.35 : 0.0);
          } else {
            Widget back = child!;
            if (t > 0.80) {
              back = ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (r) => LinearGradient(
                  begin: Alignment(-2.4 + 4.4 * shine, -0.6),
                  end: Alignment(-1.4 + 4.4 * shine, 0.6),
                  colors: const [
                    Color(0x00FFFFFF),
                    Color(0x99FFFFFF),
                    Color(0x00FFFFFF),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ).createShader(r),
                child: back,
              );
            }
            face = _lit(
                back,
                0.42 * (1.0 - math.cos(a).abs()),
                -1.6 +
                    3.2 * ((a - math.pi / 2) / (math.pi / 2)).clamp(0.0, 1.0),
                0.22);
          }

          // เงาที่พื้น: กว้างตามความกว้างที่เห็น ฟุ้งและจางลงเมื่อยกสูง · จางหายตอนลงที่ (ให้เงาการ์ดจริงรับต่อ)
          final sw = w * (0.1 + 0.9 * math.cos(a).abs()) * 0.9;
          final shadowA =
              0.24 * (1.0 - 0.45 * lift) * enter * (1.0 - _seg(t, 0.82, 0.97));
          return Opacity(
            opacity: _seg(t, 0.0, 0.12),
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  left: (w - sw) / 2 + dx,
                  top: h - 26.0,
                  width: sw,
                  height: 22.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100.0),
                      boxShadow: [
                        BoxShadow(
                          color: Color.fromRGBO(11, 27, 63, shadowA),
                          blurRadius: 16.0 + 26.0 * lift,
                          offset: Offset(0.0, 10.0 + 14.0 * lift),
                        ),
                      ],
                    ),
                  ),
                ),
                if (showFront) ...[
                  for (var k = _slices; k >= 0; k--) layer(zOf(k), slice(k)),
                  layer(-_thick / 2, face),
                ] else ...[
                  for (var k = 0; k <= _slices; k++) layer(zOf(k), slice(k)),
                  layer(_thick / 2, face, flipBack: true),
                ],
              ]),
            ),
          );
        },
        child: widget.child,
      );
}

/// รูปหน้าไดคัทในปุ่มเพศ/วัย: บนและข้างเปิด (ผมไม่โดนตัด) · ล่างตัดใต้คอเป็นเส้นโค้งลง
class _MciBustClip extends CustomClipper<Path> {
  const _MciBustClip();

  @override
  Path getClip(Size s) => Path()
    ..moveTo(-s.width * 0.6, -s.height)
    ..lineTo(s.width * 1.6, -s.height)
    ..lineTo(s.width * 1.6, s.height * 0.7)
    ..quadraticBezierTo(
        s.width * 0.5, s.height * 1.08, -s.width * 0.6, s.height * 0.7)
    ..close();

  @override
  bool shouldReclip(_MciBustClip oldClipper) => false;
}

/// หน้ามือถือที่ชื่อหน้าอยู่ในแถบบน (ที่เหลือให้การ์ด)
const _phBarTitle = {
  'mci-setup',
  'mci-tag',
  'mci-check',
  'mci-board',
  'mci-id',
  'mci-id-ways',
  'find',
  'find-ok'
};

/// ตัวเลขแบบมาตรวัด: เพิ่ม = เลื่อนขึ้น ลด = เลื่อนลง กดรัวแล้ววิ่งผ่านทุกเลขต่อเนื่อง
/// (ผู้ใช้ 2026-12-23 "motion counting number") · ค่าเดียวสปริงเดียว เปลี่ยนเป้ากลางทางไม่สะดุด
class _RollNum extends StatefulWidget {
  const _RollNum(
      {required this.value,
      required this.unit,
      required this.style,
      required this.unitStyle});
  final int value;
  final String unit;
  final TextStyle style, unitStyle;

  @override
  State<_RollNum> createState() => _RollNumState();
}

class _RollNumState extends State<_RollNum>
    with SingleTickerProviderStateMixin {
  static const _w = 15.0; // ความถี่สปริง (หน่วงพอดี ไม่เด้งเลย)
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 640), value: 1.0);
  late double _to = widget.value * 1.0;
  double _a = 0.0, _b = 0.0; // ระยะและแรงส่งตอนเริ่มรอบนี้

  double get _t => _c.value * 0.64;
  double get _now =>
      _c.value >= 1.0 ? _to : _to + (_a + _b * _t) * math.exp(-_w * _t);
  double get _speed =>
      _c.value >= 1.0 ? 0.0 : (_b - _w * (_a + _b * _t)) * math.exp(-_w * _t);

  @override
  void didUpdateWidget(_RollNum old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    final x = _now, v = _speed;
    _to = widget.value * 1.0;
    _a = x - _to;
    _b = v + _w * _a;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1.0;
    } else {
      _c.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ts = MediaQuery.textScalerOf(context);
    return Semantics(
      label: '${widget.value}${widget.unit}',
      liveRegion: true,
      child: SizedBox(
        height: ts.scale(widget.style.fontSize!) * (widget.style.height ?? 1.3),
        child: CustomPaint(
            size: Size.infinite,
            painter: _RollNumPaint(_c, () => _now, widget.unit, widget.style,
                widget.unitStyle, ts)),
      ),
    );
  }
}

class _RollNumPaint extends CustomPainter {
  _RollNumPaint(
      Listenable tick, this.v, this.unit, this.style, this.unitStyle, this.ts)
      : super(repaint: tick);
  final double Function() v;
  final String unit;
  final TextStyle style, unitStyle;
  final TextScaler ts;

  TextPainter _tp(String s, TextStyle st, [double a = 1.0]) => TextPainter(
      text: TextSpan(
          text: s,
          style:
              st.copyWith(color: st.color!.withValues(alpha: st.color!.a * a))),
      textDirection: TextDirection.ltr,
      textScaler: ts)
    ..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final x = math.max(0.0, v());
    // หลักหน่วยเลื่อนตามค่าตรง ๆ · หลักถัดไปเลื่อนเฉพาะช่วงทด (9 → 10)
    final cells = <({int a, int b, double f, double show, double w})>[];
    for (var p = 1; p == 1 || p <= x + 1.0; p *= 10) {
      final base = (x / p).floorToDouble();
      final f = p == 1 ? x - base : (x - base * p - (p - 1)).clamp(0.0, 1.0);
      final show = p == 1 ? 1.0 : (base + f).clamp(0.0, 1.0);
      if (show == 0.0) break;
      final a = base.toInt() % 10, b = (a + 1) % 10;
      final wa = _tp('$a', style).width, wb = _tp('$b', style).width;
      final blank = p > 1 && base == 0.0; // ไม่มีเลข 0 นำหน้า
      cells.insert(0, (
        a: blank ? -1 : a,
        b: b,
        f: f,
        show: show,
        w: blank ? wb * f : wa + (wb - wa) * f
      ));
    }
    final u = _tp(unit, unitStyle);
    final total = cells.fold(u.width, (s, c) => s + c.w);
    final probe = _tp('0', style);
    final top = (size.height - probe.height) / 2.0;
    final line =
        top + probe.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    final roll = probe.height * 0.52;
    var dx = (size.width - total) / 2.0;
    for (final c in cells) {
      void digit(int d, double off, double a) {
        if (d < 0 || a <= 0.0) return;
        final g = _tp('$d', style, a.clamp(0.0, 1.0));
        g.paint(canvas, Offset(dx + (c.w - g.width) / 2.0, top + off));
      }

      digit(c.a, -c.f * roll, 1.0 - c.f * 1.5);
      digit(c.b, (1.0 - c.f) * roll, 1.0 - (1.0 - c.f) * 1.5);
      dx += c.w;
    }
    u.paint(
        canvas,
        Offset(dx,
            line - u.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
  }

  @override
  bool shouldRepaint(_RollNumPaint old) => true;
}

/// แถบเลือก 1 อย่าง (เพศ / วัย บนมือถือ): แผ่นขาวเลื่อนไปหาตัวเลือก ขอบนำไปก่อน ขอบหลังตาม = ยืดนิดระหว่างทาง
/// (ผู้ใช้ 2026-12-23 "เอาปุ่มสีขาว และเพิ่ม motion ตอนที่มัน slide ไป option นั้น")
/// ลากได้: แผ่นตามนิ้ว ปล่อยแล้วเข้าช่องใต้นิ้ว · เลือกครั้งแรก = แผ่นโผล่ในช่องนั้น · แตะซ้ำ = ยกเลิก แผ่นจางหาย · บันทึกตอนเลื่อนถึง (เหตุผลเดียวกับกล่องระดับ)
class _MciSeg extends StatefulWidget {
  const _MciSeg(
      {super.key,
      required this.items,
      required this.value,
      required this.height,
      required this.onPick,
      this.clear = true});
  final List<String> items;
  final String? value;
  final double height;
  final ValueChanged<String?>? onPick;

  /// แตะซ้ำ = ยกเลิกได้ (false = ต้องมีตัวที่เลือกเสมอ)
  final bool clear;

  @override
  State<_MciSeg> createState() => _MciSegState();
}

class _MciSegState extends State<_MciSeg> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360), value: 1.0)
    ..addStatusListener((st) {
      if (st == AnimationStatus.completed) _commit();
    });
  late int _sel = _at(widget.value); // -1 = ยังไม่เลือก
  // แผ่นขาว: ขอบซ้าย ขอบขวา (หน่วย = ช่อง) ความทึบ · เริ่มต้นของการเลื่อนรอบนี้
  late (double, double, double) _from = _rest(_sel, _sel);
  late (double, double, double) _to = _from;
  VoidCallback? _pending;

  // ลากอยู่: แผ่นไล่ตามนิ้วทุกเฟรม ขอบฝั่งที่ลากไปไล่เร็วกว่า = ยืดตามจังหวะมือ (ผู้ใช้ 2026-12-23 "ตอน ondrag ด้วยนะ")
  late final _follow = createTicker((_) => _chase());
  final _live = ValueNotifier<(double, double, double)?>(null);
  double _finger = 0.0; // ตำแหน่งนิ้ว (หน่วย = ช่อง)
  int _over = -1;

  void _chase() {
    final v = _live.value;
    if (v == null) return;
    final to = (_finger - 0.5).clamp(0.0, widget.items.length - 1.0);
    final right = to >= v.$1;
    final l = v.$1 + (to - v.$1) * (right ? 0.22 : 0.42);
    final r = v.$2 + (to + 1.0 - v.$2) * (right ? 0.42 : 0.22);
    _live.value = (l, r, v.$3 + (1.0 - v.$3) * 0.3);
  }

  void _dragTo(double x) {
    _finger = x;
    final k = x.floor().clamp(0, widget.items.length - 1);
    if (k != _over) HapticFeedback.selectionClick();
    _over = k;
  }

  void _dragStart(double x) {
    if (widget.onPick == null) return;
    final now = _now();
    _c.stop();
    _over = x.floor().clamp(0, widget.items.length - 1);
    _finger = x;
    // ยังไม่มีแผ่น: โผล่ใต้นิ้ว
    _live.value = now.$3 < 0.05 ? (_over + 0.08, _over + 0.92, 0.0) : now;
    _follow.start();
  }

  void _dragEnd({bool cancel = false}) {
    final v = _live.value;
    if (v == null) return;
    _follow.stop();
    final k = cancel ? _sel : _over;
    if (k != _sel && k >= 0) {
      final pick = widget.onPick;
      _pending = () => pick?.call(widget.items[k]);
    }
    setState(() {
      _live.value = null;
      _from = v;
      _to = _rest(k, _over);
      _sel = k;
    });
    _c.forward(from: 0.0);
  }

  int _at(String? v) => v == null ? -1 : widget.items.indexOf(v);

  /// ตำแหน่งนิ่งของช่อง [k] · ไม่เลือก = อยู่ที่เดิม ([was]) แต่จาง
  static (double, double, double) _rest(int k, int was) => k >= 0
      ? (k.toDouble(), k + 1.0, 1.0)
      : (math.max(0, was) + 0.08, math.max(0, was) + 0.92, 0.0);

  (double, double, double) _now() {
    if (_live.value case final live?) return live;
    final v = _c.value;
    final lead = Curves.easeOutCubic.transform(v);
    final trail = Curves.easeInOutCubic.transform(v);
    final right = _to.$1 >= _from.$1;
    double mix(double a, double b, double t) => a + (b - a) * t;
    return (
      mix(_from.$1, _to.$1, right ? trail : lead),
      mix(_from.$2, _to.$2, right ? lead : trail),
      mix(_from.$3, _to.$3, lead)
    );
  }

  void _go(int k) {
    final now = _now();
    setState(() {
      // แผ่นยังไม่โผล่: เริ่มจากช่องที่เลือกเลย ไม่ลากมาจากช่องอื่น
      _from = now.$3 < 0.05 && k >= 0 ? (k + 0.08, k + 0.92, 0.0) : now;
      _to = _rest(k, _sel);
      _sel = k;
    });
    _c.forward(from: 0.0);
  }

  void _tap(int k) {
    final pick = widget.onPick;
    if (pick == null) return;
    HapticFeedback.selectionClick();
    if (k == _sel && !widget.clear) return;
    final next = k == _sel ? -1 : k;
    _pending = () => pick(next < 0 ? null : widget.items[next]);
    _go(next);
  }

  void _commit() {
    final f = _pending;
    _pending = null;
    f?.call();
  }

  @override
  void didUpdateWidget(_MciSeg old) {
    super.didUpdateWidget(old);
    if (_pending == null && _live.value == null && _at(widget.value) != _sel) {
      _go(_at(widget.value));
    }
  }

  @override
  void dispose() {
    final f = _pending;
    _pending = null;
    if (f != null) WidgetsBinding.instance.addPostFrameCallback((_) => f());
    _follow.dispose();
    _live.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        height: widget.height,
        padding: const EdgeInsets.all(4.0),
        decoration: BoxDecoration(
          color: const Color(0xFFEBF0F7),
          borderRadius: BorderRadius.circular(16.0),
        ),
        child: LayoutBuilder(builder: (context, box) {
          final cell = box.maxWidth / widget.items.length;
          return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) =>
                  _dragStart(d.localPosition.dx / cell),
              onHorizontalDragUpdate: (d) => _dragTo(d.localPosition.dx / cell),
              onHorizontalDragEnd: (_) => _dragEnd(),
              onHorizontalDragCancel: () => _dragEnd(cancel: true),
              child: AnimatedBuilder(
                animation: Listenable.merge([_c, _live]),
                builder: (context, _) {
                  final (l, r, a) = _now();
                  return Stack(children: [
                    if (a > 0.0)
                      Positioned(
                        left: l * cell,
                        top: 0.0,
                        bottom: 0.0,
                        width: (r - l) * cell,
                        child: Opacity(
                          opacity: a.clamp(0.0, 1.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      child: Row(children: [
                        for (final (k, n) in widget.items.indexed)
                          Expanded(
                            child: Semantics(
                              button: true,
                              selected: k == _sel,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _tap(k),
                                child: Center(
                                  // ตัวหนังสือเปลี่ยนสีตามแผ่นที่เลื่อนผ่าน
                                  child: Text(n,
                                      maxLines: 1,
                                      style: _qSceneText(16.0,
                                          color: Color.lerp(
                                              _ink2,
                                              _blue,
                                              a *
                                                  (math.min(r, k + 1.0) -
                                                          math.max(l, k * 1.0))
                                                      .clamp(0.0, 1.0))!)),
                                ),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ]);
                },
              ));
        }),
      );
}

/// เลือกระดับคัดแยกบนมือถือ: 4 กล่องบีบอยู่ในแถว แตะ = กล่องนั้นขยายเห็นรายละเอียด กล่องอื่นหดให้
/// (ผู้ใช้ 2026-12-23 "กล่องที่ตอนแรกมันโดนบีบ พอกดแล้วค่อย expand เห็นรายละเอียด")
/// บีบ = สายรัดคล้องเป็นวง + ชื่อสั้น · ขยาย = ชื่อเต็ม คำอธิบาย สายเส้นเดียวกันคลี่ออก (_MciBandMorph)
/// หนักอยู่ซ้าย ทิศเดียวกับ slider ESI · เสียชีวิตติดกับวิกฤต
class _MciLevelBoxes extends StatefulWidget {
  const _MciLevelBoxes(
      {super.key,
      required this.tag,
      required this.height,
      required this.onPick});

  /// ลำดับใน [_mciTags] · null = ยังไม่คัดแยก
  final int? tag;
  final double height;
  final ValueChanged<int> onPick;

  @override
  State<_MciLevelBoxes> createState() => _MciLevelBoxesState();
}

class _MciLevelBoxesState extends State<_MciLevelBoxes>
    with SingleTickerProviderStateMixin {
  static const _order = [3, 0, 1, 2]; // ดำ แดง เหลือง เขียว
  static const _names = [
    'เสียชีวิต',
    'ฉุกเฉิน\nวิกฤต',
    'ฉุกเฉิน\nมาก',
    'เร่งด่วน\nน้อย'
  ];
  static const _gap = 8.0;

  /// กล่องที่ขยายหนักกว่ากล่องที่หุบกี่เท่า (0.46 ต่อ 0.18 ของแถว)
  static const _grow = 2.556;

  // ทุกอย่างในแถว (ความกว้าง ข้อความ สายรัด) เดินด้วยตัวเดียวกัน = ต่อเนื่องเป็นท่าเดียว
  // (ผู้ใช้ 2026-12-23 "expand motion ไม่ต่อเนื่องเลย": เดิมวงจางออกแล้วเส้นโผล่ แต่ละส่วนคนละจังหวะ)
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 560), value: 1.0)
    ..addStatusListener((st) {
      if (st == AnimationStatus.completed) _commit();
    });
  late int? _sel = widget.tag;
  late List<double> _from = [for (final t in _order) t == _sel ? 1.0 : 0.0];

  /// เลือกแล้วแต่ยังไม่บันทึก: บันทึกตอนขยายเสร็จ (หน้าทั้งหน้าวาดใหม่ตอนบันทึก ถ้าทำพร้อมกันจะกระตุก)
  /// ออกจากหน้า/เปลี่ยนรายก่อนเสร็จ = บันทึกทันที
  VoidCallback? _pending;

  double _open(int k) {
    final e = Curves.easeInOutCubic.transform(_c.value);
    return _from[k] + ((_order[k] == _sel ? 1.0 : 0.0) - _from[k]) * e;
  }

  void _go(int? tag) {
    final now = [for (var k = 0; k < 4; k++) _open(k)];
    setState(() {
      _from = now;
      _sel = tag;
    });
    _c.forward(from: 0.0);
  }

  void _tap(int tag) {
    if (tag == _sel) return;
    HapticFeedback.mediumImpact();
    final pick = widget.onPick;
    _pending = () => pick(tag);
    _go(tag);
  }

  void _commit() {
    final f = _pending;
    _pending = null;
    f?.call();
  }

  @override
  void didUpdateWidget(_MciLevelBoxes old) {
    super.didUpdateWidget(old);
    if (_pending == null && widget.tag != _sel) _go(widget.tag);
  }

  @override
  void dispose() {
    final f = _pending;
    _pending = null;
    if (f != null) WidgetsBinding.instance.addPostFrameCallback((_) => f());
    _c.dispose();
    super.dispose();
  }

  /// คำอธิบายในกล่องที่ขยาย · เหลือง: ตัด "รอได้" ออก (ขัดกับชื่อ ฉุกเฉินมาก · knowledge ข้อ 88 รอทีมคลินิก)
  static String _about(int tag) => tag == 1 ? 'ต้องเฝ้าดู' : _mciLevelSub(tag);

  @override
  Widget build(BuildContext context) => SizedBox(
        height: widget.height,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth - _gap * 3.0;
          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final o = [for (var k = 0; k < 4; k++) _open(k)];
              final sum = o.fold<double>(4.0, (a, x) => a + (_grow - 1.0) * x);
              return Row(children: [
                for (var k = 0; k < 4; k++) ...[
                  if (k > 0) const SizedBox(width: _gap),
                  _box(k, o[k],
                      width: w * (1.0 + (_grow - 1.0) * o[k]) / sum,
                      big: w * _grow / (3.0 + _grow)),
                ],
              ]);
            },
          );
        }),
      );

  Widget _box(int k, double o, {required double width, required double big}) {
    final t = _order[k], c = _mciTags[t].color, h = widget.height;
    final ink = Color.lerp(c, Colors.black, t == 1 ? 0.45 : 0.15)!;
    final shut = (1.0 - o / 0.4).clamp(0.0, 1.0);
    final full = ((o - 0.45) / 0.45).clamp(0.0, 1.0);
    return Semantics(
      button: true,
      selected: t == _sel,
      label: '${_mciLevel(t)} ${_about(t)}',
      onTap: () => _tap(t),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tap(t),
        child: Container(
          width: width,
          height: h,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            // ยังไม่เลือก = ไม่มีกล่อง สายรัดกับชื่ออยู่บนพื้นขาว (ผู้ใช้ 2026-12-23 เบียด)
            color: c.withValues(alpha: 0.12 * o),
            borderRadius: BorderRadius.circular(16.0),
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: c.withValues(alpha: o), width: 1.5),
          ),
          child: Stack(clipBehavior: Clip.none, children: [
            // สายรัดเส้นเดียว: วงกลางบน → คลี่เป็นเส้นวางมุมขวาล่าง
            Positioned(
              left: width / 2.0 + (width / 2.0 - 53.0) * o - 50.0,
              top: 36.0 + (h - 36.0 - 36.0) * o - 40.0,
              width: 100.0,
              height: 80.0,
              child: CustomPaint(painter: _MciBandMorph(c, o)),
            ),
            if (shut > 0.0)
              Positioned(
                left: 6.0,
                right: 6.0,
                bottom: 14.0,
                child: Opacity(
                  opacity: shut,
                  // สูงเท่ากันทุกกล่อง (ชื่อ 1 หรือ 2 บรรทัด อยู่กลางระดับเดียวกัน)
                  child: SizedBox(
                    height: 36.0,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_names[k],
                          textAlign: TextAlign.center,
                          style: _qSceneText(13.0, color: ink)
                              .copyWith(height: 1.3)),
                    ),
                  ),
                ),
              ),
            if (full > 0.0)
              Positioned(
                left: 14.0,
                top: 12.0,
                width: big - 26.0,
                child: Opacity(
                  opacity: full,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(_mciLevel(t),
                              maxLines: 1,
                              style: _qSceneText(17.0, color: ink)),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(_about(t),
                              maxLines: 1,
                              style: _qSceneText(13.0, color: _ink2)),
                        ),
                      ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// สายรัดข้อมือเส้นเดียวที่คลี่ได้จริง (แผ่นยาวงอใน 3 มิติ): [u] 0 = คล้องเป็นวงตั้งอยู่ มองทะลุกลางวง
/// 1 = คลี่ตรงวางราบแบบ isometric (หน้าตาเดียวกับสายบนปุ่มระดับของแท็บเล็ต) · ระหว่างทาง = วงอ้าออกแล้วเอนลง
class _MciBandMorph extends CustomPainter {
  const _MciBandMorph(this.color, this.u);
  final Color color;
  final double u;

  @override
  void paint(Canvas canvas, Size size) {
    double mix(double a, double b, double t) => a + (b - a) * t;
    final bend = 1.0 - (u / 0.85).clamp(0.0, 1.0);
    final lie = ((u - 0.1) / 0.9).clamp(0.0, 1.0);
    final len = mix(104.0, 88.0, u), wid = mix(12.0, 24.5, u);
    final k = 2.0 * math.pi * bend / len;
    final flat = k < 1e-4;
    // ระยะลึกเฉลี่ย: จุดกลางของสายอยู่กลางภาพเสมอ
    final half = k * len / 2.0;
    final mean = flat ? 0.0 : (1.0 - math.sin(half) / half) / k;
    final ph = math.pi / 2.0 * lie, ya = math.pi / 4.0 * lie;
    final el = mix(27.0, 35.26, lie) * math.pi / 180.0;
    final sp = math.sin(ph), cp = math.cos(ph);
    final sy = math.sin(ya), cy = math.cos(ya);
    final se = math.sin(el), ce = math.cos(el);

    // จุดบนสาย: [a] ตามยาว · [w] ตามกว้าง → (จุดบนจอ, ความลึก)
    (Offset, double) at(double a, double w) {
      final x = flat ? a : math.sin(k * a) / k;
      final d = flat ? 0.0 : (1.0 - math.cos(k * a)) / k - mean;
      final y = w * cp - d * sp, z = w * sp + d * cp;
      final x2 = x * cy - z * sy, z2 = x * sy + z * cy;
      return (Offset(x2, -(y * ce + z2 * se)), z2 * ce - y * se);
    }

    bool faces(double a) {
      final nx = math.sin(k * a), nn = math.cos(k * a);
      final y = nn * sp, z = -nn * cp;
      return y * se - (nx * sy + z * cy) * ce > 0.0;
    }

    // ปลายสายมนเมื่อคลี่ · เป็นวง = ปลายตรงชนกันสนิท (ไม่มีรอยบากหลังวง)
    final r = mix(0.01, 5.0, (u / 0.5).clamp(0.0, 1.0));
    double halfW(double a) {
      final d = a.abs() - (len / 2.0 - r);
      return d <= 0.0
          ? wid / 2.0
          : wid / 2.0 - r + math.sqrt(math.max(0.0, r * r - d * d));
    }

    canvas.save();
    canvas.translate(size.width / 2.0, size.height / 2.0);
    canvas.rotate(-0.10 * (1.0 - u));
    if (u < 1.0) {
      canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(0.0, 9.0), width: 36.0, height: 15.0),
          Paint()
            ..color =
                const Color(0xFF0B1B3F).withValues(alpha: 0.18 * (1.0 - u))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0));
    }

    const n = 44;
    double sAt(int i) {
      // ถี่ที่ปลาย (ขอบมน)
      final q = i / n;
      return len * (q - 0.5 - 0.06 * math.sin(2.0 * math.pi * q));
    }

    final quads = <(double, Path, bool, double, Offset, Offset)>[];
    for (var i = 0; i < n; i++) {
      final a = sAt(i), b = sAt(i + 1), m = (a + b) / 2.0;
      final (p0, _) = at(a, halfW(a));
      final (p1, _) = at(b, halfW(b));
      final (p2, _) = at(b, -halfW(b));
      final (p3, _) = at(a, -halfW(a));
      quads.add((
        at(m, 0.0).$2,
        Path()
          ..moveTo(p0.dx, p0.dy)
          ..lineTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(p3.dx, p3.dy)
          ..close(),
        faces(m),
        math.max(0.0, math.sin(k * m)) * bend,
        p0,
        p1
      ));
    }
    quads.sort((a, b) => b.$1.compareTo(a.$1)); // ไกลก่อน

    final edge = Color.lerp(color, Colors.black, 0.4)!;
    Paint seam(Color c, double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w
      ..color = c;
    // ความหนา: ชั้นเข้มใต้สายตอนวางราบ
    final drop = 4.2 * lie;
    if (drop > 0.2) {
      for (final q in quads) {
        final p = q.$2.shift(Offset(0.0, drop));
        canvas.drawPath(p, Paint()..color = edge);
        canvas.drawPath(p, seam(edge, 0.8));
      }
    }
    final rim = Color.lerp(color, Colors.white, 0.45)!
        .withValues(alpha: (1.0 - u * 1.4).clamp(0.0, 1.0));
    for (final (_, p, front, side, r0, r1) in quads) {
      final c = front ? Color.lerp(color, Colors.black, 0.22 * side)! : edge;
      canvas.drawPath(p, Paint()..color = c);
      canvas.drawPath(p, seam(c, 0.7));
      if (rim.a > 0.0) canvas.drawLine(r0, r1, seam(rim, 1.1));
    }

    // ป้ายขาว หมุดล็อก รูปรับ: พิมพ์บนผิวด้านหน้า
    final a0 = len * mix(-0.15, -0.10, u), a1 = len * mix(0.10, 0.30, u);
    if (faces((a0 + a1) / 2.0)) {
      final hw = wid * 0.33;
      final plate = Path();
      for (var i = 0; i <= 12; i++) {
        final (o, _) = at(a0 + (a1 - a0) * i / 12.0, hw);
        i == 0 ? plate.moveTo(o.dx, o.dy) : plate.lineTo(o.dx, o.dy);
      }
      for (var i = 12; i >= 0; i--) {
        final (o, _) = at(a0 + (a1 - a0) * i / 12.0, -hw);
        plate.lineTo(o.dx, o.dy);
      }
      plate.close();
      canvas.drawPath(plate, Paint()..color = Colors.white);
      canvas.drawPath(plate, seam(Colors.white, 1.6));
    }
    void dot(double a, double r, double alpha) {
      if (alpha <= 0.0 || !faces(a)) return;
      final p = Path();
      for (var i = 0; i < 14; i++) {
        final q = i * math.pi / 7.0;
        final (o, _) = at(a + r * math.cos(q), r * math.sin(q));
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(
          p..close(), Paint()..color = Colors.white.withValues(alpha: alpha));
    }

    dot(len * mix(0.155, 0.41, u), mix(1.5, 3.0, u), 0.85);
    for (var i = 0; i < 3; i++) {
      dot(-len / 2.0 + 12.0 + 9.0 * i, 2.1,
          0.75 * ((u - 0.7) / 0.3).clamp(0.0, 1.0));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MciBandMorph old) => old.u != u || old.color != color;
}

/// จุดสังเกต แบบ isometric (กลางกรอบ) มุมเดียวกับสายรัดบนปุ่มระดับและเครื่องอ่านบัตร:
/// เสื้อยืดวางราบมีความหนา · แว่นขยายลอยเหนือเสื้อ ส่องลายดาว เงาทอดลงบนเสื้อ (ผู้ใช้ 2026-12-23)
class _MciShirt extends CustomPainter {
  const _MciShirt();

  @override
  void paint(Canvas canvas, Size size) {
    const k = 0.84;
    // วาดในระนาบพื้น (u ไปขวาล่าง · v ไปซ้ายล่าง) ยกสูงจากพื้น [z]
    void plane(double z, void Function() draw) {
      canvas.save();
      canvas.transform(Float64List.fromList([
        0.866 * k, 0.5 * k, 0, 0, //
        -0.866 * k, 0.5 * k, 0, 0, //
        0, 0, 1, 0, //
        size.width / 2.0, size.height / 2.0 + 3.0 - z, 0, 1,
      ]));
      draw();
      canvas.restore();
    }

    Paint line(Color c, double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w
      ..color = c;

    // เสื้อ: กึ่งกลางที่ (0,0) คอชี้ขวาบน
    final shirt = (Path()
          ..moveTo(15.0, 3.0)
          ..quadraticBezierTo(22.0, 11.5, 29.0, 3.0)
          ..quadraticBezierTo(34.0, 4.2, 36.5, 7.5)
          ..lineTo(43.0, 17.0)
          ..lineTo(35.6, 22.0)
          ..lineTo(33.4, 19.0)
          ..quadraticBezierTo(33.0, 28.0, 34.2, 38.0)
          ..quadraticBezierTo(22.0, 40.0, 9.8, 38.0)
          ..quadraticBezierTo(11.0, 28.0, 10.6, 19.0)
          ..lineTo(8.4, 22.0)
          ..lineTo(1.0, 17.0)
          ..lineTo(7.5, 7.5)
          ..quadraticBezierTo(10.0, 4.2, 15.0, 3.0)
          ..close())
        .shift(const Offset(-22.0, -21.0));
    const thick = 4.0;
    // ความหนา แล้วผิวบน
    for (var z = 0.0; z < thick; z += 0.5) {
      plane(z, () {
        canvas.drawPath(shirt, Paint()..color = const Color(0xFF1B4FBE));
        canvas.drawPath(shirt, line(const Color(0xFF1B4FBE), 1.6));
      });
    }
    // แว่นอยู่ช่วงชายเสื้อ: เห็นคอและแขนเสื้อครบ
    const lens = Offset(3.0, 9.0);
    const r = 8.2;
    plane(thick, () {
      canvas.drawPath(shirt, Paint()..color = const Color(0xFF3A80FA));
      canvas.drawPath(shirt, line(const Color(0xFF3A80FA), 1.6));
      canvas.save();
      canvas.clipPath(shirt);
      final fold = line(const Color(0xFF2461D8), 1.8);
      canvas.drawLine(const Offset(11.4, -2.0), const Offset(10.4, -9.0), fold);
      canvas.drawLine(
          const Offset(-11.4, -2.0), const Offset(-10.4, -9.0), fold);
      // คอและปลายแขนขลิบขาว: มองปุ๊บรู้ว่าเป็นเสื้อ
      final trim = line(Colors.white, 2.6);
      canvas.drawPath(
          Path()
            ..moveTo(-7.4, -18.4)
            ..quadraticBezierTo(0.0, -8.4, 7.4, -18.4),
          trim);
      canvas.drawLine(const Offset(20.2, -4.6), const Offset(14.0, -0.4), trim);
      canvas.drawLine(
          const Offset(-20.2, -4.6), const Offset(-14.0, -0.4), trim);
      // เงาแว่นบนเสื้อ
      canvas.drawCircle(
          lens,
          r,
          line(const Color(0x4D0B1B3F), 4.0)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6));
      canvas.restore();
    });

    // แว่นขยาย: ลอยเหนือเสื้อ ด้ามไปขวาล่าง
    const h0 = Offset(3.0 + r + 1.0, 9.0), h1 = Offset(3.0 + r + 11.0, 9.0);
    const up = 9.0;
    const side = Color(0xFF000F55);
    for (var z = up; z < up + 3.0; z += 0.5) {
      plane(z, () {
        canvas.drawCircle(lens, r, line(side, 2.8));
        canvas.drawLine(h0, h1, line(side, 4.6));
      });
    }
    plane(up + 1.0, () {
      canvas.drawCircle(
          lens, r - 1.0, Paint()..color = const Color(0xFF9CC2FF));
    });
    plane(up + 3.0, () {
      final star = Path();
      for (var i = 0; i < 10; i++) {
        final a = -math.pi / 2.0 + i * math.pi / 5.0;
        final q = i.isEven ? 5.8 : 2.6;
        final pt = lens + Offset(math.cos(a) * q, math.sin(a) * q + 0.4);
        i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
      }
      star.close();
      canvas.drawPath(star, line(Colors.white, 1.4));
      canvas.drawPath(star, Paint()..color = Colors.white);
      canvas.drawLine(h0, h1, line(const Color(0xFF2A48C8), 4.6));
      canvas.drawCircle(lens, r, line(const Color(0xFF2A48C8), 2.8));
      // แสงบนขอบแว่น
      canvas.drawArc(Rect.fromCircle(center: lens, radius: r), math.pi * 0.9,
          math.pi * 0.5, false, line(const Color(0xFF9DB4FF), 1.2));
    });
  }

  @override
  bool shouldRepaint(_MciShirt old) => false;
}

/// ระนาบพื้น isometric ของภาพในช่องพิมพ์ (u ไปขวาล่าง · v ไปซ้ายล่าง) ยกสูงจากพื้น [z]
void _mciPlane(Canvas canvas, Size size, double k, double dy, double z,
    void Function() draw) {
  canvas.save();
  canvas.transform(Float64List.fromList([
    0.866 * k, 0.5 * k, 0, 0, //
    -0.866 * k, 0.5 * k, 0, 0, //
    0, 0, 1, 0, //
    size.width / 2.0, size.height / 2.0 + dy - z, 0, 1,
  ]));
  draw();
  canvas.restore();
}

/// เหตุการณ์: กรวยจราจรวางบนพื้น (ชุดสีเดียวกับ [_MciShirt])
class _MciCone extends CustomPainter {
  const _MciCone();

  @override
  void paint(Canvas canvas, Size size) {
    // เล็กกว่าช่อง มีที่ว่างบนล่าง (ผู้ใช้ 2026-12-23 "ใหญ่ล้นไป")
    canvas.translate(size.width / 2.0, size.height / 2.0);
    canvas.scale(0.74);
    canvas.translate(-size.width / 2.0, -size.height / 2.0);
    const k = 0.84, dy = 13.0;
    void plane(double z, void Function() draw) =>
        _mciPlane(canvas, size, k, dy, z, draw);
    final base = RRect.fromRectAndRadius(
        Rect.fromCircle(center: Offset.zero, radius: 14.0),
        const Radius.circular(4.0));
    const slab = 3.6, tall = 31.0;
    for (var z = 0.0; z < slab; z += 0.5) {
      plane(z, () {
        canvas.drawRRect(base, Paint()..color = const Color(0xFF000F55));
      });
    }
    plane(slab, () {
      canvas.drawRRect(base, Paint()..color = const Color(0xFF2A48C8));
      // เงากรวยบนฐาน
      canvas.drawCircle(const Offset(1.6, 1.6), 10.2,
          Paint()..color = const Color(0x4D000F55));
    });
    // ตัวกรวย: แผ่นวงกลมซ้อนกันขึ้นไป แถบขาว 2 แถบ · ไล่สีซ้ายสว่างขวาเข้ม
    for (var z = 0.0; z <= tall; z += 0.4) {
      final h = z / tall;
      final r = 9.4 - 7.2 * h;
      final white = (h > 0.26 && h < 0.44) || (h > 0.62 && h < 0.78);
      plane(slab + z, () {
        final box = Rect.fromCircle(center: Offset.zero, radius: r);
        canvas.drawCircle(
            Offset.zero,
            r,
            Paint()
              ..shader = LinearGradient(
                begin: const Alignment(-0.7, 0.7),
                end: const Alignment(0.7, -0.7),
                colors: white
                    ? const [Colors.white, Color(0xFFBFD0F2)]
                    : const [Color(0xFF4C8DFF), Color(0xFF1B4FBE)],
              ).createShader(box));
      });
    }
    plane(slab + tall, () {
      canvas.drawCircle(
          Offset.zero, 2.2, Paint()..color = const Color(0xFF9CC2FF));
    });
  }

  @override
  bool shouldRepaint(_MciCone old) => false;
}

/// สถานที่: แผนที่พับกางบนพื้น หมุดปักลงบนถนน (ชุดสีเดียวกับ [_MciShirt])
class _MciMap extends CustomPainter {
  const _MciMap();

  @override
  void paint(Canvas canvas, Size size) {
    // เล็กกว่าช่อง มีที่ว่างบนล่าง (ผู้ใช้ 2026-12-23 "ใหญ่ล้นไป")
    canvas.translate(size.width / 2.0, size.height / 2.0);
    canvas.scale(0.76);
    canvas.translate(-size.width / 2.0, -size.height / 2.0);
    const k = 0.84, dy = 9.0;
    void plane(double z, void Function() draw) =>
        _mciPlane(canvas, size, k, dy, z, draw);
    final sheet = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 36.0, height: 32.0),
        const Radius.circular(3.0));
    const thick = 2.6;
    for (var z = 0.0; z < thick; z += 0.5) {
      plane(z, () {
        canvas.drawRRect(sheet, Paint()..color = const Color(0xFF1B4FBE));
      });
    }
    plane(thick, () {
      canvas.save();
      canvas.clipRRect(sheet);
      canvas.drawRRect(sheet, Paint()..color = const Color(0xFF3A80FA));
      Paint road(double w, Color c) => Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w
        ..color = c;
      // แม่น้ำ แล้วถนนตัดกัน
      canvas.drawPath(
          Path()
            ..moveTo(-20.0, -9.0)
            ..quadraticBezierTo(-8.0, -14.0, -5.0, -18.0),
          road(6.0, const Color(0xFF9CC2FF)));
      canvas.drawLine(const Offset(-20.0, 3.0), const Offset(20.0, 3.0),
          road(4.2, Colors.white));
      canvas.drawLine(const Offset(8.0, -18.0), const Offset(8.0, 18.0),
          road(3.2, Colors.white));
      // รอยพับ 3 ท่อน: ท่อนกลางเข้มกว่า
      canvas.drawRect(const Rect.fromLTRB(-6.0, -18.0, 6.0, 18.0),
          Paint()..color = const Color(0x1F000F55));
      canvas.restore();
      // เงาหมุด
      canvas.drawCircle(
          const Offset(0.0, 3.0),
          3.6,
          Paint()
            ..color = const Color(0x66000F55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4));
    });
    // หมุด: ตั้งตรง ปลายแตะถนน
    final tip = Offset(size.width / 2.0 - 0.866 * k * 3.0,
        size.height / 2.0 + dy + 0.5 * k * 3.0 - thick);
    const r = 8.4;
    Path pin(double dx) {
      final c = tip + Offset(dx, -20.0);
      return Path()
        ..moveTo(tip.dx + dx * 0.3, tip.dy)
        ..quadraticBezierTo(c.dx - r * 0.55, c.dy + r * 1.35, c.dx - r, c.dy)
        ..arcToPoint(Offset(c.dx + r, c.dy), radius: const Radius.circular(r))
        ..quadraticBezierTo(
            c.dx + r * 0.55, c.dy + r * 1.35, tip.dx + dx * 0.3, tip.dy)
        ..close();
    }

    canvas.drawPath(pin(2.2), Paint()..color = const Color(0xFF000F55));
    canvas.drawPath(pin(0.0), Paint()..color = const Color(0xFF2A48C8));
    canvas.drawCircle(
        tip + const Offset(0.0, -20.0), 3.5, Paint()..color = Colors.white);
    canvas.drawArc(
        Rect.fromCircle(center: tip + const Offset(0.0, -20.0), radius: 6.6),
        math.pi * 1.0,
        math.pi * 0.42,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.3
          ..color = const Color(0xFF9DB4FF));
  }

  @override
  bool shouldRepaint(_MciMap old) => false;
}

/// ช่องตัวเลขของหน้าค้นหา: กลุ่ม ช่องไฟ และความกว้างต่อหลัก (ทุกหลักกว้างเท่ากัน กล่องกว้างตามจำนวนหลัก)
const _phSlotPad = 6.0;
double _phSlotSize(int len) => len > 10 ? 22.0 : 26.0;
({List<int> groups, double gap, double w}) _phSlots(double width, int len) {
  final groups = switch (len) {
    13 => const [1, 4, 5, 2, 1],
    10 => const [3, 3, 4],
    _ => [len],
  };
  final gap = groups.length > 3 ? 6.0 : 8.0;
  final w = (width -
          gap * (groups.length - 1) -
          (_phSlotPad * 2.0 + 3.0) * groups.length) /
      len;
  return (groups: groups, gap: gap, w: math.max(0.0, w));
}

/// แป้นค้นหา ↔ ไม่พบผู้ป่วย ในชิ้นเดียว ตัวควบคุมเดียว:
/// เลขที่พิมพ์ลอยจากช่องมารวมกันใต้หัวข้อ · แป้นเลื่อนลง · แท็บเล็ตเลื่อนขึ้นมาแทนการ์ด · กากบาทเด้งปิดท้าย
/// แก้ตัวเลข = เล่นย้อนกลับ เลขลอยกลับเข้าช่องเดิม
class _PhFindFlip extends StatefulWidget {
  const _PhFindFlip(
      {super.key,
      required this.miss,
      required this.q,
      required this.len,
      required this.kind,
      required this.foot,
      required this.panel,
      required this.slot,
      required this.small,
      required this.label,
      required this.hero,
      required this.field,
      required this.hint,
      required this.keys,
      required this.art,
      required this.title,
      required this.actions});
  final bool miss;
  final String q, kind;
  final int len;

  /// ระยะขอบล่างจอที่แผ่นแป้นพิมพ์ต้องลงไปถึง
  final double foot;
  final Color panel;
  final TextStyle slot, small, label;
  final Widget Function(double w, double h) hero;
  final Widget Function(bool hide) field;
  final Widget Function(double pop) art;
  final Widget hint, keys, title, actions;

  @override
  State<_PhFindFlip> createState() => _PhFindFlipState();
}

class _PhFindFlipState extends State<_PhFindFlip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 820),
      reverseDuration: const Duration(milliseconds: 600),
      value: widget.miss ? 1.0 : 0.0);
  final _stack = GlobalKey(), _field = GlobalKey(), _line = GlobalKey();

  // เลขที่ไม่พบล่าสุด: ยังต้องวาดระหว่างย้อนกลับ
  late String _q = widget.miss ? widget.q : '';
  late String _kind = widget.kind;
  late int _len = widget.len;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // ภาพแท็บเล็ตพร้อมก่อน ไม่ค้างตอนขึ้นครั้งแรก
    precacheImage(
        const AssetImage('assets/images/er_intake_hn_full.png'), context);
  }

  @override
  void didUpdateWidget(_PhFindFlip old) {
    super.didUpdateWidget(old);
    if (widget.miss) {
      _q = widget.q;
      _kind = widget.kind;
      _len = widget.len;
    }
    if (old.miss == widget.miss) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = widget.miss ? 1.0 : 0.0;
    } else {
      widget.miss ? _c.forward() : _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // เปิดหน้ามาที่แถบเลขบัตร/เบอร์โทรโดยยังไม่เคยไม่พบ = _q ยังว่าง ตัดกลุ่มไม่ได้
  String get _typed => switch (_len) {
        13 when _q.length == 13 =>
          '${_q[0]} ${_q.substring(1, 5)} ${_q.substring(5, 10)} ${_q.substring(10, 12)} ${_q[12]}',
        10 when _q.length == 10 =>
          '${_q.substring(0, 3)} ${_q.substring(3, 6)} ${_q.substring(6)}',
        _ => _q,
      };

  TextSpan _span({double label = 1.0, bool show = true}) => TextSpan(
          style: widget.label
              .copyWith(color: widget.label.color!.withValues(alpha: label)),
          children: [
            TextSpan(text: '$_kind  '),
            TextSpan(
                text: _typed,
                style: show
                    ? widget.small
                    : widget.small.copyWith(color: const Color(0x00000000))),
          ]);

  static double _iv(double t, double a, double b, [Curve c = Curves.linear]) =>
      c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final ts = MediaQuery.textScalerOf(context);
    Widget rise(double k, double dy, Widget child) => Opacity(
        opacity: k,
        child: Transform.translate(
            offset: Offset(0.0, dy * (1.0 - k)), child: child));
    // สร้างครั้งเดียวต่อการเปลี่ยนข้อมูล ระหว่างเคลื่อนไหวแค่เลื่อน/จาง ไม่สร้างใหม่ทุกเฟรม
    final hero = RepaintBoundary(
      child: LayoutBuilder(
          builder: (_, b) =>
              Center(child: widget.hero(b.maxWidth, b.maxHeight))),
    );
    final shown = widget.field(false), hidden = widget.field(true);
    final keys = RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
            color: widget.panel,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28.0))),
        padding: EdgeInsets.fromLTRB(16.0, 22.0, 16.0, widget.foot),
        child: widget.keys,
      ),
    );
    final still = widget.art(0.0), done = widget.art(1.0);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final fly = t > 0.0 && t < 1.0;
        final out = _iv(t, 0.0, 0.34, Curves.easeInOut);
        // รอให้เลขผ่านไปก่อน รูปกับหัวข้อค่อยขึ้น (ไม่ทับกัน)
        final art = _iv(t, 0.4, 0.86, Curves.easeOutCubic);
        return LayoutBuilder(
          builder: (context, box) => Stack(
              key: _stack,
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                // หน้าแป้นพิมพ์ (อยู่ตลอด: การ์ดไม่เล่นสายรัดซ้ำตอนกลับมา)
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: 0.0,
                  bottom: -widget.foot,
                  child: Offstage(
                    offstage: t >= 1.0,
                    child: IgnorePointer(
                      ignoring: widget.miss || t > 0.3,
                      child: Column(children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                                16.0, 0.0, 16.0, 14.0),
                            child: Column(children: [
                              Expanded(
                                child: Opacity(
                                  opacity: 1.0 - out,
                                  child: Transform.translate(
                                    offset: Offset(0.0, -22.0 * out),
                                    child: Transform.scale(
                                      scale: 1.0 - 0.05 * out,
                                      child: hero,
                                    ),
                                  ),
                                ),
                              ),
                              Opacity(
                                key: _field,
                                opacity: 1.0 - _iv(t, 0.04, 0.36),
                                child: fly ? hidden : shown,
                              ),
                              const SizedBox(height: 10.0),
                              SizedBox(
                                height: 52.0,
                                child: Align(
                                  alignment: const Alignment(0.0, -0.6),
                                  child: Opacity(
                                      opacity: 1.0 - _iv(t, 0.0, 0.18),
                                      child: widget.hint),
                                ),
                              ),
                            ]),
                          ),
                        ),
                        FractionalTranslation(
                          translation: Offset(0.0,
                              1.04 * _iv(t, 0.0, 0.56, Curves.easeInOutCubic)),
                          child: keys,
                        ),
                      ]),
                    ),
                  ),
                ),
                // หน้าไม่พบ: รูปกับข้อความเป็นกลุ่มเดียว ค่อนไปทางบนกึ่งกลาง · จอเตี้ย = รูปย่อ
                Offstage(
                  offstage: t <= 0.0,
                  child: IgnorePointer(
                    ignoring: !widget.miss || t < 0.8,
                    child: Column(children: [
                      const Spacer(flex: 2),
                      rise(
                        art,
                        64.0,
                        Transform.scale(
                          scale: 0.92 + 0.08 * art,
                          child: SizedBox.square(
                              dimension: math.max(
                                  0.0, math.min(280.0, box.maxHeight - 230.0)),
                              child: t <= 0.78
                                  ? still
                                  : t >= 1.0
                                      ? done
                                      : widget.art(_iv(
                                          t, 0.78, 1.0, Curves.easeOutBack))),
                        ),
                      ),
                      const SizedBox(height: 18.0),
                      rise(_iv(t, 0.58, 0.9, Curves.easeOutCubic), 14.0,
                          widget.title),
                      const SizedBox(height: 6.0),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text.rich(
                              _span(label: _iv(t, 0.64, 0.88), show: !fly),
                              key: _line,
                              maxLines: 1),
                        ),
                      ),
                      const Spacer(flex: 3),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: rise(_iv(t, 0.6, 0.96, Curves.easeOutCubic),
                            26.0, widget.actions),
                      ),
                    ]),
                  ),
                ),
                if (fly)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _PhDigitFly(
                          e: _iv(t, 0.03, 0.62, Curves.easeInOutCubic),
                          q: _q,
                          len: _len,
                          from: _field,
                          to: _line,
                          stack: _stack,
                          slot: widget.slot,
                          small: widget.small,
                          line: _span(),
                          skip: _kind.length + 2,
                          ts: ts),
                    ),
                  ),
              ]),
        );
      },
    );
  }
}

/// ที่ว่างใต้แถบเลือกตอนพิมพ์ชื่อ: สูงตามแป้นพิมพ์ของเครื่อง แถบเลือกอยู่เหนือแป้นพอดี ไม่โดนทับ
/// (หน้าจอหลักไม่หดตามแป้นพิมพ์ ตัวนี้จึงฟังความสูงเอง วาดใหม่เฉพาะตัวเอง)
class _PhKeyboardRoom extends StatefulWidget {
  const _PhKeyboardRoom(
      {required this.min, required this.under, required this.child});

  /// ความสูงตอนไม่มีแป้น · ระยะขอบล่างจอที่แผ่นเว้นไว้อยู่แล้ว
  final double min, under;
  final Widget child;

  @override
  State<_PhKeyboardRoom> createState() => _PhKeyboardRoomState();
}

class _PhKeyboardRoomState extends State<_PhKeyboardRoom>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final v = View.of(context);
    final kb = v.viewInsets.bottom / v.devicePixelRatio;
    return SizedBox(
      height: math.max(widget.min, kb - widget.under),
      child: Align(alignment: Alignment.topCenter, child: widget.child),
    );
  }
}

/// ตัวเลขทีละหลักลอยจากช่องพิมพ์ไปรวมกันในบรรทัดใต้หัวข้อ (วัดตำแหน่งต้นทาง/ปลายทางจริงตอนวาด)
class _PhDigitFly extends CustomPainter {
  _PhDigitFly(
      {required this.e,
      required this.q,
      required this.len,
      required this.from,
      required this.to,
      required this.stack,
      required this.slot,
      required this.small,
      required this.line,
      required this.skip,
      required this.ts});
  final double e;
  final String q;
  final int len, skip;
  final GlobalKey from, to, stack;
  final TextStyle slot, small;
  final TextSpan line;
  final TextScaler ts;

  @override
  void paint(Canvas canvas, Size size) {
    RenderBox? rb(GlobalKey k) =>
        k.currentContext?.findRenderObject() as RenderBox?;
    final s = rb(stack), a = rb(from), b = rb(to);
    if (s == null || a == null || b == null || !a.hasSize || !b.hasSize) return;
    final pa = a.localToGlobal(Offset.zero, ancestor: s);
    final pb = b.localToGlobal(Offset.zero, ancestor: s);
    TextPainter tp(InlineSpan x) =>
        TextPainter(text: x, textDirection: TextDirection.ltr, textScaler: ts)
          ..layout();
    double base(TextPainter x) =>
        x.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    // ปลายทาง: ตำแหน่งของแต่ละหลักในบรรทัดจริง (ข้ามช่องไฟของกลุ่ม)
    final end = tp(line);
    final plain = line.toPlainText();
    final at = [
      for (var i = skip; i < plain.length; i++)
        if (plain[i] != ' ') i
    ];
    final shrink = small.fontSize! / slot.fontSize!;
    if (len == 0) {
      // ชื่อ: ลอยทั้งข้อความ จากกลางช่องไปกลางตำแหน่งในบรรทัด
      final d = tp(TextSpan(text: q, style: slot));
      final r = end.getBoxesForSelection(
          TextSelection(baseOffset: skip, extentOffset: plain.length));
      if (r.isEmpty) return;
      final ax = pa.dx + a.size.width / 2.0;
      final ay = pa.dy + a.size.height / 2.0 - d.height / 2.0 + base(d);
      final bx = pb.dx + (r.first.left + r.last.right) / 2.0;
      canvas
        ..save()
        ..translate(ax + (bx - ax) * e, ay + (pb.dy + base(end) - ay) * e)
        ..scale(1.0 + (shrink - 1.0) * e);
      d.paint(canvas, Offset(-d.width / 2.0, -base(d)));
      canvas.restore();
      return;
    }
    final (:groups, :gap, :w) = _phSlots(a.size.width, len);
    var x = 0.0, i = 0;
    for (final n in groups) {
      for (var g = 0; g < n && i < q.length; g++, i++) {
        final d = tp(TextSpan(text: q[i], style: slot));
        final ax = pa.dx + x + 1.5 + _phSlotPad + w * (g + 0.5);
        final ay = pa.dy + a.size.height / 2.0 - d.height / 2.0 + base(d);
        final r = i < at.length
            ? end
                .getBoxesForSelection(
                    TextSelection(baseOffset: at[i], extentOffset: at[i] + 1))
                .firstOrNull
            : null;
        final bx = pb.dx + (r == null ? 0.0 : (r.left + r.right) / 2.0);
        final by = pb.dy + base(end);
        canvas
          ..save()
          ..translate(ax + (bx - ax) * e, ay + (by - ay) * e)
          ..scale(1.0 + (shrink - 1.0) * e);
        d.paint(canvas, Offset(-d.width / 2.0, -base(d)));
        canvas.restore();
      }
      x += w * n + _phSlotPad * 2.0 + 3.0 + gap;
    }
  }

  @override
  bool shouldRepaint(_PhDigitFly old) => true;
}

/// การ์ดผู้บาดเจ็บบนมือถือ: ปัดทีละราย · [index] เปลี่ยนจากข้างนอก (รายถัดไป / แตะจุด) = เลื่อนไปเอง
class _MciCarousel extends StatefulWidget {
  const _MciCarousel(
      {required this.fraction,
      required this.count,
      required this.index,
      required this.onIndex,
      required this.builder});
  final double fraction;
  final int count, index;
  final ValueChanged<int> onIndex;
  final Widget Function(int) builder;

  @override
  State<_MciCarousel> createState() => _MciCarouselState();
}

class _MciCarouselState extends State<_MciCarousel> {
  late final PageController _c = PageController(
      viewportFraction: widget.fraction, initialPage: widget.index);
  bool _auto = false; // กำลังเลื่อนตามปุ่ม/จุด: ไม่รายงานหน้าที่ผ่าน

  @override
  void didUpdateWidget(_MciCarousel old) {
    super.didUpdateWidget(old);
    if (widget.index == old.index || !_c.hasClients) return;
    if (_c.page?.round() == widget.index) return; // มาจากการปัดเอง
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !_c.hasClients) return;
      _auto = true;
      await _c.animateToPage(widget.index,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic);
      _auto = false;
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageView.builder(
        controller: _c,
        clipBehavior: Clip.none,
        itemCount: widget.count,
        onPageChanged: (k) {
          if (!_auto) widget.onIndex(k);
        },
        itemBuilder: (_, k) => widget.builder(k),
      );
}

class _MciTopOpenClip extends CustomClipper<Path> {
  const _MciTopOpenClip({required this.top, required this.radius});
  final double top;
  final double radius;

  // ด้านบนเปิดสูงพอให้ผมทั้งหัวพ้นขอบ (ไม่ตัดผม) · ตัดเฉพาะข้างและล่าง
  @override
  Path getClip(Size size) => Path()
    ..addRRect(RRect.fromRectAndCorners(
      Rect.fromLTWH(0.0, -size.height, size.width, size.height * 2.0),
      bottomLeft: Radius.circular(radius),
      bottomRight: Radius.circular(radius),
    ));

  @override
  bool shouldReclip(_MciTopOpenClip old) =>
      old.top != top || old.radius != radius;
}

/// checkbox มุมมน (ผู้ใช้ 2026-12-17 "add rounded checkbox more and micro interaction with checked and uncheck")
/// ติ๊ก = กล่องยุบเล็กน้อยแล้วเด้งขยาย พื้นสีเติมจากกลาง เส้นติ๊กวาดจากซ้ายไปขวา
/// เอาออก = เส้นติ๊กหดกลับ พื้นจางเป็นกรอบเทา · [auto] = ระบบเลือกจากคำเล่า (✦ แทนติ๊ก)
class _QCheck extends StatefulWidget {
  const _QCheck({required this.on, required this.color, this.auto = false});
  final bool on, auto;
  final Color color;
  @override
  State<_QCheck> createState() => _QCheckState();
}

class _QCheckState extends State<_QCheck> with TickerProviderStateMixin {
  late final AnimationController _v = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: widget.on ? 1.0 : 0.0);
  late final AnimationController _pop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 240));

  @override
  void didUpdateWidget(_QCheck old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) {
      widget.on ? _v.forward() : _v.reverse();
      _pop.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _v.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_v, _pop]),
        builder: (context, _) {
          // นุ่ม (ผู้ใช้ 2026-12-17 "motion checkbox ไม่เลิศ ไม่ smooth"): สีค่อย ๆ เปลี่ยนทั้งกล่อง
          // ขยายขึ้นนิดเดียวครั้งเดียว (ไม่ยุบ ไม่เด้งซ้ำ) · ติ๊กวาดตามหลังสี
          final t = Curves.easeInOut.transform(_v.value);
          final scale = _pop.isAnimating
              ? 1.0 +
                  0.08 *
                      math.sin(math.pi * Curves.easeOut.transform(_pop.value))
              : 1.0;
          return Transform.scale(
            scale: scale,
            child: SizedBox.square(
              dimension: 24.0,
              child: CustomPaint(
                painter: _QCheckPainter(t, widget.color, widget.auto),
              ),
            ),
          );
        },
      );
}

class _QCheckPainter extends CustomPainter {
  _QCheckPainter(this.t, this.color, this.auto);
  final double t;
  final Color color;
  final bool auto;
  @override
  void paint(Canvas canvas, Size size) {
    final r =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8.0));
    // พื้นจางเข้าทั้งกล่อง + กรอบเปลี่ยนสีพร้อมกัน (ไม่ใช้วงกลมขยายจากกลาง)
    canvas.drawRRect(r, Paint()..color = color.withValues(alpha: t));
    canvas.drawRRect(
        r.deflate(0.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Color.lerp(const Color(0xFFC4C7CC), color, t)!);
    if (t <= 0.35) return;
    final k = Curves.easeOut.transform(((t - 0.35) / 0.65).clamp(0.0, 1.0));
    final w = size.width;
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    if (auto) {
      // ✦ ระบบเลือกให้: ดาวสี่แฉกเล็กขยายตาม k
      final c = size.center(Offset.zero);
      final s = w * 0.28 * k;
      final path = Path()
        ..moveTo(c.dx, c.dy - s)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s);
      canvas.drawPath(path, Paint()..color = Colors.white);
      return;
    }
    // เส้นติ๊กวาดตาม k (ขาสั้นก่อน ขายาวต่อ)
    final a = Offset(w * 0.27, w * 0.52),
        b = Offset(w * 0.44, w * 0.68),
        c2 = Offset(w * 0.74, w * 0.36);
    final path = Path()..moveTo(a.dx, a.dy);
    if (k < 0.4) {
      final q = k / 0.4;
      path.lineTo(a.dx + (b.dx - a.dx) * q, a.dy + (b.dy - a.dy) * q);
    } else {
      final q = (k - 0.4) / 0.6;
      path
        ..lineTo(b.dx, b.dy)
        ..lineTo(b.dx + (c2.dx - b.dx) * q, b.dy + (c2.dy - b.dy) * q);
    }
    canvas.drawPath(path, ink);
  }

  @override
  bool shouldRepaint(_QCheckPainter old) =>
      old.t != t || old.color != color || old.auto != auto;
}

// ============================================================================
// รับผู้ป่วยบนมือถือ: ถ่ายภาพบัตร · สแกนใบหน้า · ค้นหา HN · อุบัติเหตุหมู่
// ทุกหน้าใช้ฉากเดียวกับเครื่องอ่านบัตร (_qIntroPhone): ของจริงชิ้นเดียวกลางฉาก + แผ่นขาวล่าง
// (ผู้ใช้ 2026-12-22 "เลิศ ทำ 4 หน้าที่เหลือต่อเลย")

/// หนึ่งหน้าในฉากรับผู้ป่วยบนมือถือ
typedef _PhStage = ({
  String id,
  String title,
  String sub,
  Widget Function(BoxConstraints) star,
  Widget sheet,
  VoidCallback back
});

/// ค้นหา: 0 HN · 1 เลขบัตรประชาชน · 2 เบอร์โทร · 3 ชื่อ
int _phFindKind = 0;

/// ไม่พบแล้วกด "แก้ตัวเลข" = แป้นกลับมาพร้อมเลขเดิม (แตะแป้นครั้งต่อไป = กลับสู่ปกติ)
bool _phFindEdit = false;
const _phFindLen = [9, 13, 10, 0];

/// ค้นด้วยชื่อ: กดค้นหาแล้วไม่มีในระบบ
bool _phNameGone = false;

/// ชื่อและนามสกุลตรงกันมากกว่า 1 คน: ไม่แสดงรายชื่อ ให้ค้นด้วยเลขแทน
bool _phNameDup = false;
final _phNameFocus = FocusNode();

/// ชื่อสำหรับเทียบ: ตัดคำนำหน้าและช่องว่างซ้ำ
String _phNameKey(String s) => s
    .trim()
    .replaceFirst(
        RegExp(r'^(นางสาว|นาย|นาง|น\.ส\.|ด\.ช\.|ด\.ญ\.|เด็กชาย|เด็กหญิง)\s*'),
        '')
    .replaceAll(RegExp(r'\s+'), ' ');

extension _IntakePhonePart on _ErFlowHomeWidgetState {
  Widget _phCta(String label, VoidCallback? onTap) => SizedBox(
        height: 52.0,
        width: double.infinity,
        child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: _blue,
              disabledBackgroundColor: const Color(0xFFC9D0DC),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100.0))),
          onPressed: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
          child: Text(label, style: _t(16.0, color: Colors.white)),
        ),
      );

  /// กด "รายถัดไป" ทันทีหลังแตะระดับ: ระดับบันทึกตอนกล่องขยายจบ รอแล้วค่อยไป ไม่ทิ้งการกด
  Future<void> _phMciNextSoon() async {
    for (var i = 0; i < 12; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 60));
      if (!mounted || !_mci.on || _mci.step != 1) return;
      final p = _mciReceiveParts(compact: true);
      if (p.curC == null) continue;
      p.go(p.cur + 1);
      return;
    }
  }

  /// ปุ่มรองข้าง [_phCta]: สูงเท่ากัน พื้นขาวขอบบาง
  Widget _phGhost(String label, VoidCallback onTap, {IconData? icon}) =>
      SizedBox(
        height: 52.0,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
              backgroundColor: _panel,
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              side: const BorderSide(color: _line),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100.0))),
          onPressed: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              _McGIcon(icon, navy: true, frame: false, size: 40.0),
              const SizedBox(width: 2.0),
            ],
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(16.0, color: _inkTitle)),
            ),
          ]),
        ),
      );

  Widget _phLink(String label, VoidCallback onTap) => Center(
        child: TextButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Text(label, style: _t(14.0, color: _ink2))),
      );

  /// คำแนะนำสั้นก่อนถ่าย/สแกน: ไอคอน + ข้อความ
  Widget _phTip(IconData ic, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10.0),
        child: Row(children: [
          Icon(ic, size: 20.0, color: _blue),
          const SizedBox(width: 12.0),
          Expanded(child: Text(text, style: _t(14.0, color: _ink2))),
        ]),
      );

  /// ปุ่มชัตเตอร์กลม
  Widget _phShutter(String label, VoidCallback onTap) => Semantics(
        button: true,
        label: label,
        child: Center(
          child: _Press(
            radius: 100.0,
            scale: 0.92,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                width: 76.0,
                height: 76.0,
                padding: const EdgeInsets.all(5.0),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _blue, width: 3.0)),
                child: const DecoratedBox(
                    decoration:
                        BoxDecoration(color: _blue, shape: BoxShape.circle)),
              ),
            ),
          ),
        ),
      );

  /// ขั้นตอนระหว่างรอ: ผ่านแล้ว = เหรียญเขียว · กำลังทำ = เหรียญน้ำเงิน
  List<Widget> _phSteps(List<(String, String)> rows, int at) => [
        for (final (i, (t, d)) in rows.indexed)
          AnimatedOpacity(
            duration: const Duration(milliseconds: 260),
            opacity: i <= at ? 1.0 : 0.45,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9.0),
              child: Row(children: [
                SizedBox.square(
                  dimension: 30.0,
                  child: FittedBox(
                      child: i < at
                          ? const _SoStatusCoin.done()
                          : i == at
                              ? const _SoStatusCoin.next()
                              : const _SoStatusCoin.wait()),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t, style: _t(15.0, color: _inkTitle)),
                        Text(d, style: _t(12.5, color: _ink3)),
                      ]),
                ),
              ]),
            ),
          ),
      ];

  /// ผู้ป่วยที่อยู่ในห้องฉุกเฉินแล้ว: การ์ด + เปิดเคสเดิม (ไม่ลงทะเบียนซ้ำ)
  Widget _phExisting(_P p, {required String id, required VoidCallback onNot}) {
    final c = erCaseOf(p.hn);
    return Column(
        key: ValueKey(id),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _qPersonCard(
              photo: _faceUrl(p.hn),
              name: p.name,
              hn: p.hn,
              age: c.ageLabel == null ? c.age : null,
              allergy: c.allergies.join(', ')),
          const SizedBox(height: 16.0),
          _phCta('เปิดเคสผู้ป่วย', () {
            setState(() {
              _qCamOn = false;
              _qHnView = false;
            });
            _faceOpenPatient(p);
          }),
          _phLink('ไม่ใช่ผู้ป่วยรายนี้', onNot),
        ]);
  }

  // ------------------------------------------------------------ ถ่ายภาพบัตร
  _PhStage _phCard() {
    final stage = _qCamStage.clamp(0, 2);
    // จำลอง: บัตรตรงกับผู้ป่วยที่มีชื่อและมีเคสอยู่แล้ว (ไม่ใช่รายไม่ทราบชื่อที่เพิ่งส่ง)
    final p = _patients.firstWhere((p) => erCases[p.hn] != null,
        orElse: () => _patients.first);
    return (
      id: 'card',
      title: const ['ถ่ายภาพบัตร', 'กำลังอ่านจากภาพ', 'ส่งตรวจไปแล้ว'][stage],
      sub: const [
        'วางบัตรให้เต็มกรอบ แล้วกดถ่าย',
        'รอสักครู่ ไม่ต้องถือบัตรค้างไว้',
        'ไม่ต้องลงทะเบียนซ้ำ ไปต่อที่เคสเดิม'
      ][stage],
      star: (box) => Center(
            child: _QAimScene(
                stage: stage,
                photo: stage == 0 ? null : _qCamShot,
                width: math.min(box.maxWidth - 84.0,
                    (box.maxHeight - 64.0) / 184.0 * 290.0),
                onTap: _qCamShoot),
          ),
      sheet: stage == 0
          ? Column(key: const ValueKey('cam-0'), children: [
              _phTip(Icons.wb_sunny_outlined, 'แสงพอ ไม่มีเงาสะท้อนบนบัตร'),
              _phTip(Icons.crop_free_rounded, 'เห็นเลขบัตรและรูปครบทั้งใบ'),
              const SizedBox(height: 10.0),
              _phShutter('ถ่ายภาพบัตร', _qCamShoot),
              const SizedBox(height: 4.0),
            ])
          : stage == 1
              ? Column(
                  key: const ValueKey('cam-1'),
                  children: _phSteps(const [
                    ('ถ่ายภาพแล้ว', 'เห็นบัตรครบทั้งใบ'),
                    ('อ่านข้อมูลจากภาพ', 'เลขบัตร ชื่อ วันเกิด ที่อยู่'),
                    ('ค้นหาประวัติใน HOSxP', 'จับคู่เลขบัตรกับ HN'),
                  ], 1))
              : _phExisting(p, id: 'cam-2', onNot: () {
                  setState(() => _qCamStage = 0);
                }),
      back: _qCamClose,
    );
  }

  // ------------------------------------------------------------ สแกนใบหน้า
  _PhStage _phFace() {
    // 3 = ไม่มีในรายชื่อ (แท็บเล็ต) · มือถือกลับไปเลือกวิธีอื่นในฉากหลักแทน
    final stage = _qCamStage.clamp(0, 2);
    final hits = [
      for (final (hn, sc) in _qFaceHits)
        for (final p in _patients)
          if (p.hn == hn) (p, sc),
    ];
    final sel = hits.isEmpty ? 0 : _qFaceSel.clamp(0, hits.length - 1);
    final got = stage == 2 && hits.isNotEmpty;
    final pool = {
      for (final p in _patients) _faceUrl(p.hn),
    }.take(6).toList();
    Widget result() {
      final (p, _) = hits[sel];
      final c = erCaseOf(p.hn);
      return Column(
          key: ValueKey('face-2-$sel'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(p.name, style: _t(20.0, color: _inkTitle)),
            const SizedBox(height: 2.0),
            Text(
                [
                  'HN ${p.hn}',
                  if (c.ageLabel == null) 'อายุ ${c.ageText}',
                ].join('  '),
                style: _num(14.0, color: _ink2)),
            const SizedBox(height: 6.0),
            // มีบรรทัดนี้เสมอ: สลับคนแล้วแผ่นไม่ขยับ
            Text(
                c.allergies.isNotEmpty
                    ? 'แพ้ยา ${c.allergies.join(', ')}'
                    : c.blank
                        ? 'ยังไม่มีข้อมูลแพ้ยา'
                        : 'ไม่พบประวัติแพ้ยาในระบบ',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(14.0, color: c.allergies.isNotEmpty ? _red : _ink3)),
            if (hits.length > 1) ...[
              const SizedBox(height: 18.0),
              Text('หน้าคล้ายอีก ${hits.length - 1} ราย แตะเพื่อเทียบ',
                  style: _t(13.0, color: _ink3)),
              const SizedBox(height: 10.0),
              Row(children: [
                for (final (i, (q, sc)) in hits.indexed)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _qFaceSel = i);
                      },
                      child: Column(children: [
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: i == sel
                                      ? _blue
                                      : const Color(0x00000000),
                                  width: 2.0)),
                          child: CircleAvatar(
                              radius: 24.0,
                              backgroundImage: AssetImage(_faceUrl(q.hn))),
                        ),
                        const SizedBox(height: 4.0),
                        Text('${(sc * 100).round()}%',
                            style: _num(13.0, color: i == sel ? _blue : _ink2)),
                      ]),
                    ),
                  ),
              ]),
            ],
            const SizedBox(height: 18.0),
            _phCta('เปิดเคสผู้ป่วยรายนี้', _qFaceOpenSel),
            _phLink('ไม่มีในรายชื่อนี้ ใช้วิธีอื่น', _qCamClose),
          ]);
    }

    return (
      id: 'face',
      title: got
          // ต่ำกว่า 80% = แค่คล้าย ไม่ใช้คำว่าตรงกัน/สีเขียว
          ? '${hits[sel].$2 >= 0.8 ? 'หน้าตรงกัน' : 'หน้าคล้าย'} ${(hits[sel].$2 * 100).round()}%'
          : stage == 0
              ? 'สแกนใบหน้า'
              : 'กำลังเทียบใบหน้า',
      sub: got
          ? hits[sel].$2 >= 0.8
              ? 'ถามชื่อผู้ป่วยให้ตรงก่อนเปิดเคส'
              : 'อาจเป็นคนละคน ถามชื่อและดูบัตรก่อน'
          : stage == 0
              ? 'ให้ใบหน้าผู้ป่วยอยู่ในวง แล้วกดสแกน'
              : 'เทียบกับผู้ป่วย ${_patients.length} รายในห้องฉุกเฉิน',
      star: (box) => Center(
            child: _QFaceScene(
                stage: got ? 2 : math.min(stage, 1),
                photo: stage == 0 ? null : _qCamShot,
                match: got ? _faceUrl(hits[sel].$1.hn) : null,
                strong: !got || hits[sel].$2 >= 0.8,
                pool: pool,
                size: Size(box.maxWidth, box.maxHeight),
                onTap: _qCamShoot),
          ),
      sheet: got
          ? result()
          : stage == 0
              ? Column(key: const ValueKey('face-0'), children: [
                  _phTip(Icons.masks_outlined, 'ถอดแมสก์และแว่นดำก่อนสแกน'),
                  _phTip(Icons.visibility_outlined, 'มองตรงมาที่กล้อง'),
                  const SizedBox(height: 10.0),
                  _phShutter('สแกนใบหน้า', _qCamShoot),
                  const SizedBox(height: 4.0),
                ])
              : Column(
                  key: const ValueKey('face-1'),
                  children: _phSteps(const [
                    ('ได้ภาพใบหน้าแล้ว', 'เห็นตา จมูก และปากชัด'),
                    ('เทียบกับรูปในระบบ', 'หาผู้ป่วยที่หน้าใกล้เคียงที่สุด'),
                    ('ยืนยันชื่อและ HN', 'ตรวจกับผู้ป่วยก่อนเปิดเคส'),
                  ], 1)),
      back: _qCamClose,
    );
  }

  /// ช่องตัวเลข: หนึ่งกล่องต่อหนึ่งกลุ่มเลขตามที่พิมพ์จริง (HN ทั้งชุด · เลขบัตร 1-4-5-2-1 · เบอร์โทร 3-3-4)
  /// ขีด = หลักที่ยังไม่พิมพ์ ขีดกรมท่า = หลักถัดไป · ขอบ: กรมท่า = กำลังพิมพ์ เขียว = พบ แดง = ไม่พบ
  /// (ผู้ใช้ 2026-12-23 กล่องละหลัก 13 กล่องผอมเกินไป)
  Widget _phDigits(String q, int len,
      {bool ok = false, bool miss = false, bool hide = false}) {
    final size = _phSlotSize(len);
    const pad = _phSlotPad;
    Widget slot(int i, double w) => SizedBox(
          width: w,
          child: i < q.length
              ? Center(
                  child: Text(q[i],
                      style: _num(size,
                          color: hide
                              ? const Color(0x00000000)
                              : miss
                                  ? _red
                                  : _inkTitle,
                          weight: FontWeight.w600)))
              : Align(
                  alignment: const Alignment(0.0, 0.42),
                  child: Container(
                    width: math.min(16.0, w * 0.62),
                    height: 2.5,
                    decoration: BoxDecoration(
                        color: i == q.length ? _blue : const Color(0xFFC9D2E0),
                        borderRadius: BorderRadius.circular(2.0)),
                  ),
                ),
        );
    return Semantics(
      label: q.isEmpty ? 'ยังไม่ได้พิมพ์' : q.split('').join(' '),
      excludeSemantics: true,
      child: LayoutBuilder(builder: (context, box) {
        final (:groups, :gap, :w) = _phSlots(box.maxWidth, len);
        var at = 0;
        return Row(children: [
          for (final (g, n) in groups.indexed) ...[
            if (g > 0) SizedBox(width: gap),
            () {
              final from = at;
              at += n;
              final on = q.length >= from && q.length < from + n;
              return Container(
                height: 56.0,
                padding: const EdgeInsets.symmetric(horizontal: pad),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(16.0),
                  border: Border.all(
                      color: ok
                          ? _green
                          : on
                              ? _blue
                              : _panel,
                      width: 1.5),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = from; i < from + n; i++) slot(i, w),
                ]),
              );
            }(),
          ],
        ]);
      }),
    );
  }

  /// ข้อความผิดพลาด: บรรทัดเดียว ตัวแดง ไม่มีแถบไม่มีกรอบ (ผู้ใช้ 2026-12-23 "อยากได้เรียบ ๆ")
  Widget _phErr(String text) => Semantics(
        liveRegion: true,
        child: Text(text,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: _t(17.0, color: _red, weight: FontWeight.w700)),
      );

  /// ช่องพิมพ์ชื่อ: กล่องเดียวกับช่องตัวเลข
  Widget _phNameField(TextEditingController ctl,
          {required bool hide, required VoidCallback onSearch}) =>
      Container(
        height: 56.0,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: hide ? _panel : _blue, width: 1.5)),
        child: TextField(
          controller: ctl,
          focusNode: _phNameFocus,
          autofocus: true,
          textAlign: TextAlign.center,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() => _phNameGone = _phNameDup = false),
          onSubmitted: (_) => onSearch(),
          style: _num(21.0,
              color: hide ? const Color(0x00000000) : _inkTitle,
              weight: FontWeight.w600),
          decoration: InputDecoration(
            isCollapsed: true,
            border: InputBorder.none,
            hintText: 'ชื่อ นามสกุล',
            hintStyle: _t(18.0, color: const Color(0xFFA9B1BF)),
          ),
        ),
      );

  // ------------------------------------------------------------ ค้นหาผู้ป่วย
  /// [onHit] = โหมดระบุตัวตนอุบัติเหตุหมู่: พิมพ์ครบแล้วตรงกับคนในระบบ = ส่งคนนั้นกลับ
  _PhStage _phFind(
      {ValueChanged<_MciPerson>? onHit,
      VoidCallback? onBack,
      ValueChanged<String>? onNew,
      Widget Function(double w, double h)? hero}) {
    final ctl = _regCtl('q');
    final len = _phFindLen[_phFindKind];
    // เบอร์โทรขึ้นต้นด้วย 0 เสมอ: ใส่ให้เลย ลบไม่ได้ (ผู้ใช้ 2026-12-23)
    final tel = _phFindKind == 2;
    String cur() {
      final d = ctl.text.replaceAll(RegExp(r'\D'), '');
      return tel && !d.startsWith('0') ? '0$d' : d;
    }

    final q = cur();
    final blank = q.length <= (tel ? 1 : 0);
    final byName = _phFindKind == 3;
    final full = !byName && q.length >= len;
    // ระเบียนใน HOSxP (จำลอง ชุดเดียวกับ _qLookup / _qSearchView)
    const rec = (hn: '000012345', cid: '3400100123456', phone: '0812345678');
    final isRec =
        onHit == null && full && q == [rec.hn, rec.cid, rec.phone][_phFindKind];
    // HN ของคนที่อยู่ในห้องฉุกเฉินแล้ว
    final here = onHit == null && full && _phFindKind == 0
        ? _patients.where((p) => p.hn == q).firstOrNull
        : null;
    final miss = full && !isRec && here == null;
    void clear() => setState(() {
          _phFindEdit = _phNameGone = _phNameDup = false;
          ctl.clear();
          _regCtl('qName').clear();
        }); // อ่านค่าล่าสุดจากช่องเสมอ ([cur]): แตะรัวเร็วกว่าหนึ่งเฟรม ค่าใน [q] ยังเก่า = เลขหาย
    void key(String d) {
      final now = cur();
      if (now.length >= len) return;
      HapticFeedback.lightImpact();
      if (tel && now == '0' && d == '0') return; // กด 0 ตามความเคยชิน = ไม่ซ้ำ
      final next = now + d;
      _phFindEdit = false;
      setState(() => ctl.text = next);
      if (next.length < len) return;
      HapticFeedback.mediumImpact();
      final hit = _mciPeople
          .where((p) => [p.hn, p.cid, p.phone][_phFindKind] == next)
          .firstOrNull;
      if (hit != null) onHit?.call(hit);
      final found = onHit != null
          ? hit != null
          : next == [rec.hn, rec.cid, rec.phone][_phFindKind] ||
              (_phFindKind == 0 && _patients.any((p) => p.hn == next));
      if (found) return;
      // มองแป้นอยู่ก็รู้ว่าไม่พบ: สั่นแรง 2 จังหวะ
      HapticFeedback.heavyImpact();
      Future.delayed(
          const Duration(milliseconds: 130), HapticFeedback.heavyImpact);
    }

    void del() {
      final now = cur();
      if (now.length <= (tel ? 1 : 0)) return;
      HapticFeedback.selectionClick();
      _phFindEdit = false;
      setState(() => ctl.text = now.substring(0, now.length - 1));
    }

    Widget k(Widget child, VoidCallback? onTap, {String? label}) => Expanded(
          child: Semantics(
            button: onTap != null,
            label: label,
            child: _Press(
              radius: 16.0,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Container(
                  height: 54.0,
                  alignment: Alignment.center,
                  decoration: onTap == null
                      ? null
                      : BoxDecoration(
                          color: _phBg,
                          borderRadius: BorderRadius.circular(16.0)),
                  child: child,
                ),
              ),
            ),
          ),
        );
    Widget num(String d) => k(
        Text(d,
            style:
                _num(24.0, color: miss ? const Color(0xFFB4BCCB) : _inkTitle)),
        () => key(d));
    Widget line(List<Widget> xs) => Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Row(children: [
            for (final (i, x) in xs.indexed) ...[
              if (i > 0) const SizedBox(width: 8.0),
              x,
            ],
          ]),
        );
    const kinds = ['HN', 'เลขบัตร', 'เบอร์โทร', 'ชื่อ'];
    // ค้นด้วยชื่อ (ผู้ใช้ 2026-12-23 "เอาไปรวมด้วยสิ ระบุด้วยชื่อ")
    // PDPA (ผู้ใช้ 2026-12-23): ห้ามขึ้นรายชื่อระหว่างพิมพ์ ห้ามบอกชื่อใกล้เคียง
    // แสดงผลเฉพาะเมื่อชื่อและนามสกุลตรงทั้งหมด และตรงคนเดียวเท่านั้น (คำนำหน้าไม่ต้องพิมพ์)
    final nameCtl = _regCtl('qName');
    final typedName = nameCtl.text.trim();
    final want = _phNameKey(typedName);
    final whole = want.contains(' ');
    void search() {
      if (!whole) {
        HapticFeedback.selectionClick();
        _phNameFocus.requestFocus();
        return;
      }
      // ระบุตัวตนอุบัติเหตุหมู่ = ค้นคนในระบบ · รับผู้ป่วยปกติ = ระเบียน HOSxP + คนที่อยู่ในห้องแล้ว
      // (เดิม else ไปผูกกับ if ชั้นใน หน้ารับผู้ป่วยจึงขึ้นไม่พบทุกครั้งแม้ชื่อตรง)
      final hits = onHit != null
          ? {
              for (final p in _mciPeople)
                if (_phNameKey(p.name) == want) p.hn
            }
          : {
              if (_phNameKey('นายสมชาย ใจดี') == want) rec.hn,
              for (final p in _patients)
                if (_phNameKey(p.name) == want) p.hn,
            };
      FocusManager.instance.primaryFocus?.unfocus();
      if (hits.length == 1) {
        HapticFeedback.mediumImpact();
        if (onHit != null) {
          onHit(_mciPeople.firstWhere((x) => x.hn == hits.first));
        } else {
          setState(() {
            _phFindKind = 0;
            ctl.text = hits.first;
          });
        }
        return;
      }
      HapticFeedback.heavyImpact();
      Future.delayed(
          const Duration(milliseconds: 130), HapticFeedback.heavyImpact);
      setState(() => hits.isEmpty ? _phNameGone = true : _phNameDup = true);
    }

    void edit() {
      if (!byName) return setState(() => _phFindEdit = true);
      setState(() => _phNameGone = false);
      Future.delayed(const Duration(milliseconds: 420), () {
        if (mounted && _phFindKind == 3) _phNameFocus.requestFocus();
      });
    }

    Widget other() => _phLink('ใช้วิธีอื่น', () {
          clear();
          (onBack ?? _qSearchClose)();
        });
    // ภาพบน (คนที่กำลังระบุ หรือแท็บเล็ตใบเดียวกับการ์ดที่กดมา) · ช่องตัวเลขตรง ๆ ครบหลัก · บรรทัดเดียวบอกสถานะ
    // (ผู้ใช้ 2026-12-23 สายรัดเอียงโดนตัดขอบ "ไม่ผ่านนะแบบนี้")
    final ok = isRec || here != null;
    // คำไทยติดกัน เว้นวรรคเฉพาะ HN
    final what =
        const [' HN ', 'เลขบัตรประชาชน', 'เบอร์โทร', 'ชื่อ'][_phFindKind];
    final keys = Column(
      key: const ValueKey('find-keys'),
      children: [
        _MciSeg(
            key: const ValueKey('find-kind'),
            items: kinds,
            value: kinds[_phFindKind],
            height: 46.0,
            clear: false,
            onPick: (o) => setState(() {
                  _phFindKind = kinds.indexOf(o!);
                  _phFindEdit = _phNameGone = _phNameDup = false;
                  ctl.clear();
                  nameCtl.clear();
                })),
        if (byName) ...[
          // แป้นพิมพ์ของเครื่องขึ้นทับตรงนี้ · ปิดแป้น = เห็นปุ่มค้นหา
          const SizedBox(height: 10.0),
          _PhKeyboardRoom(
            min: 244.0,
            under:
                math.max(16.0, MediaQuery.viewPaddingOf(context).bottom + 4.0),
            child: _phCta('ค้นหา', whole ? search : null),
          ),
        ] else ...[
          const SizedBox(height: 6.0),
          line([num('1'), num('2'), num('3')]),
          line([num('4'), num('5'), num('6')]),
          line([num('7'), num('8'), num('9')]),
          line([
            k(Text('ล้าง', style: _t(15.0, color: _ink2)),
                blank ? null : clear),
            num('0'),
            k(const Icon(Icons.backspace_outlined, size: 22.0, color: _ink2),
                blank ? null : del,
                label: 'ลบ'),
          ]),
        ],
      ],
    );
    if (!ok) {
      // ไม่พบ = หน้าว่างหน้าเดียว: แท็บเล็ตตัวเดียวกับการ์ดค้นหา ผลบนจอเป็นไม่พบ · เลขที่พิมพ์ · ทางไปต่อ
      // (ผู้ใช้ 2026-12-23 เส้นแดง แถบแดง ช่องแดง และแผ่นข้อความ ไม่ผ่านทั้งหมด "อยากได้เรียบ ๆ")
      // แป้นพิมพ์กับหน้าไม่พบอยู่ในชิ้นเดียว เปลี่ยนไปมาต่อเนื่อง (ผู้ใช้ 2026-12-23 "ขอ transition หน่อยสิ")
      final gone = byName ? _phNameGone : miss && !_phFindEdit;
      final tone = byName ? _inkTitle : _red;
      return (
        id: 'find',
        title: 'ค้นหาผู้ป่วย',
        sub: '',
        star: (box) => _PhFindFlip(
              key: const ValueKey('find-flip'),
              miss: gone,
              q: byName ? typedName : q,
              len: len,
              kind: kinds[_phFindKind],
              foot: math.max(
                  16.0, MediaQuery.viewPaddingOf(context).bottom + 4.0),
              panel: _panel,
              slot: _num(byName ? 21.0 : _phSlotSize(len),
                  color: tone, weight: FontWeight.w600),
              small: _num(18.0, color: tone, weight: FontWeight.w600),
              label: _t(16.0, color: _ink2),
              hero: (w, h) => hero != null
                  ? hero(w, h)
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10.0),
                      child: byName ? _qImgNameFull() : _qStillFull()),
              field: (hide) => byName
                  ? _phNameField(nameCtl, hide: hide, onSearch: search)
                  : _phDigits(q, len, miss: miss, hide: hide),
              hint: Text(
                  byName
                      ? _phNameDup
                          ? 'มีชื่อนี้มากกว่า 1 คน ค้นด้วย HN หรือเลขบัตรแทน'
                          : 'พิมพ์ชื่อและนามสกุลให้ตรงทั้งหมด'
                      : miss && _phFindEdit
                          ? 'ลบตัวที่ผิดแล้วพิมพ์ใหม่'
                          : 'พิมพ์$whatให้ครบ $len หลัก',
                  maxLines: 1,
                  style: _t(14.0, color: _ink2)),
              keys: keys,
              art: (pop) => _qStillFull(_QIdleFull.miss(pop)),
              title: Semantics(
                liveRegion: gone,
                child: Text('ไม่พบผู้ป่วย',
                    style: _t(26.0,
                        color: _inkTitle,
                        weight: FontWeight.w700,
                        height: 1.25)),
              ),
              actions: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (byName && onNew != null) ...[
                      _phCta('บันทึกเป็นผู้ป่วยใหม่', () => onNew(typedName)),
                      _phLink('แก้ชื่อ', edit),
                    ] else ...[
                      _phCta(byName ? 'แก้ชื่อ' : 'แก้ตัวเลข', edit),
                      other(),
                    ],
                  ]),
            ),
        sheet: const SizedBox.shrink(),
        back: gone ? edit : onBack ?? _qSearchClose,
      );
    }
    return (
      id: 'find-ok',
      title: 'ค้นหาผู้ป่วย',
      sub: '',
      star: (box) => Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 14.0),
            child: Column(children: [
              Expanded(
                child: LayoutBuilder(
                    builder: (_, b) => Center(
                        child: hero != null
                            ? hero(b.maxWidth, b.maxHeight)
                            : Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10.0),
                                child: _qStillFull()))),
              ),
              _phDigits(q, len, ok: true),
              const SizedBox(height: 10.0),
              SizedBox(
                height: 52.0,
                child: Align(
                  alignment: const Alignment(0.0, -0.6),
                  child: Text(
                      here != null
                          ? 'อยู่ในห้องฉุกเฉินแล้ว ไม่ต้องลงทะเบียนซ้ำ'
                          : 'พบผู้ป่วยแล้ว ตรวจชื่อให้ตรงก่อนไปต่อ',
                      maxLines: 1,
                      style: _t(14.0, color: _ink2)),
                ),
              ),
            ]),
          ),
      sheet: here != null
          ? _phExisting(here, id: 'find-here', onNot: clear)
          : Column(
              key: const ValueKey('find-ok'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                  _qPersonCard(
                      photo: _faceUrl('670123456'),
                      name: 'นายสมชาย ใจดี',
                      hn: rec.hn,
                      age: 64,
                      allergy: 'Penicillin'),
                  const SizedBox(height: 16.0),
                  _phCta('ส่งเข้าคิวคัดกรอง', () {
                    _qSearchPick();
                    _qSend();
                  }),
                  _phLink('ไม่ใช่ผู้ป่วยรายนี้', clear),
                ]),
      back: onBack ?? _qSearchClose,
    );
  }

  /// จำนวนผู้บาดเจ็บของเหตุการณ์ = ต้องรออีกกี่คน ไม่ให้ลบเลขเอง
  /// (ผู้ใช้ 2026-12-23 "รับแล้ว 0 คืออะไรก็ไม่รู้" · "แจ้งไว้ 8 มาถึงแล้ว 2" "ยังไม่สื่อ")
  String _phMciCount(int came, int told) => came == 0
      ? 'รอผู้บาดเจ็บ $told ราย'
      : came < told
          ? 'มาแล้ว $came ราย รออีก ${told - came} ราย'
          : came == told
              ? 'มาครบ $told รายแล้ว'
              : 'มาแล้ว $came ราย เกินที่แจ้ง ${came - told} ราย';

  /// ลักษณะ / การแต่งกาย (ใช้ค้นหาให้ญาติ): แตะ = แผ่นพิมพ์ติดคีย์บอร์ดแบบ HPI
  /// ปุ่มขาวขอบเทาแบบเดียวกับเพศ/วัย มีภาพเสื้อกับแว่นขยาย (ผู้ใช้ 2026-12-23 กล่องเทา "ไม่เลิศ")
  Widget _phMciDesc(_MciCase? c, {double h = 52.0}) => _phMciSlot(
        art: const _MciShirt(),
        value: c?.desc ?? '',
        hint: 'จุดสังเกต เช่น เสื้อผ้า ทรงผม',
        h: h,
        onTap: c == null
            ? null
            : () async {
                final v = await _ptQuickInput(
                    c.desc, 'เช่น เสื้อแดง กางเกงยีนส์ ผมยาว');
                if (v == null || !mounted) return;
                setState(() => c.desc = v.trim());
                // ช่องเดียวกับแท็บเล็ต
                _regCtl('mciDesc-${c.hn}').text = c.desc;
              },
      );

  /// ช่องพิมพ์ของอุบัติเหตุหมู่บนมือถือ: ภาพ isometric บอกว่าช่องนี้คืออะไร แตะ = แป้นพิมพ์
  Widget _phMciSlot(
          {required CustomPainter art,
          required String value,
          required String hint,
          required VoidCallback? onTap,
          double h = 54.0}) =>
      Opacity(
        opacity: onTap == null ? 0.4 : 1.0,
        child: Semantics(
          button: true,
          label: value.isEmpty ? hint : '$hint: $value',
          excludeSemantics: true,
          child: _Press(
            radius: 16.0,
            scale: 0.98,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Container(
                height: h,
                decoration: BoxDecoration(
                  color: const Color(0xFFEBF0F7),
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned(
                    // อยู่ในปุ่มทั้งชิ้น กึ่งกลางแนวตั้ง (ผู้ใช้ 2026-12-23 "ไม่ต้องล้นขอบบน")
                    left: 6.0,
                    top: 0.0,
                    bottom: 0.0,
                    width: 68.0,
                    child: CustomPaint(painter: art),
                  ),
                  Positioned.fill(
                    left: 80.0,
                    right: 14.0,
                    child: Row(children: [
                      Expanded(
                        child: Text(value.isEmpty ? hint : value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(16.0,
                                color: value.isEmpty ? _ink2 : _inkTitle)),
                      ),
                      const SizedBox(width: 8.0),
                      const Icon(Icons.edit_outlined, size: 18.0, color: _ink3),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );

  /// แถบใต้การ์ดผู้บาดเจ็บ: ระบุตัวตน · ระบุแล้ว = ชื่อจริง (ผู้ใช้ 2026-12-23 "footer นี้ต้องทำหน้าที่ระบุตัวตน")
  /// ระบุแล้ว แตะ = เปิดหน้าผู้ป่วย [onOpen] (ผู้ใช้ 2026-12-24) · [under] = ส่วนที่อยู่ใต้การ์ด
  Widget _phMciIdFoot(_MciCase c, double under, VoidCallback onOpen) {
    final hn = _mciHnNow(c);
    // สีตามระดับ เข้าชุดกับสายรัดบนการ์ด (ผู้ใช้ 2026-12-23 ฟ้าอ่อน "สี footer ยังไม่เลิศ")
    final tint = _mciTags[c.tag].color;
    final ink = Color.lerp(tint, Colors.black, c.tag == 1 ? 0.45 : 0.15)!;
    final done = _mci.identified.contains(hn);
    final name = _patients.where((p) => p.hn == hn).firstOrNull?.name ?? c.name;
    return Semantics(
      button: true,
      child: Material(
        color: Color.lerp(Colors.white, tint, c.tag == 1 ? 0.2 : 0.14),
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(24.0)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: done ? onOpen : () => _mciIdentifyOpen(hn),
          child: Padding(
            padding: EdgeInsets.fromLTRB(10.0, under, 12.0, 0.0),
            child: Row(children: [
              if (done)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.0),
                  child: SizedBox.square(
                      dimension: 20.0,
                      child: FittedBox(child: _SoStatusCoin.done())),
                )
              else
                SizedBox.square(
                  dimension: 36.0,
                  // สองโทนทแยงแบบ _McGIcon ในสีระดับ
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (r) => LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(ink, Colors.white, 0.3)!,
                        Color.lerp(ink, Colors.white, 0.3)!,
                        ink,
                        ink,
                      ],
                      stops: const [0.0, 0.5, 0.5, 1.0],
                    ).createShader(r),
                    child: const Icon(Icons.badge_rounded,
                        size: 21.0, color: Colors.white),
                  ),
                ),
              Expanded(
                child: Text(done ? name : 'ระบุตัวตน',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(15.0, color: _inkTitle)),
              ),
              Icon(Icons.chevron_right_rounded, size: 20.0, color: ink),
            ]),
          ),
        ),
      ),
    );
  }

  /// ระบุตัวตนผู้บาดเจ็บบนมือถือ (งานเดียวกับ _mciIdentifyView ของแท็บเล็ต วางบน-ล่าง):
  /// บน = การ์ดผู้บาดเจ็บใบเดิม ใช้เทียบกับตัวจริงตลอดทาง · ล่าง = วิธี 3 แบบ → คนที่พบ → รวมเวชระเบียน
  /// อ่านบัตร = ฉากเครื่องอ่านเดียวกับหน้าส่งตรวจ · ค้นหา = หน้าพิมพ์ HN เดียวกัน (_phFind)
  _PhStage _phMciId(String hn, _MciCase c) {
    final m = _mci;
    void clear() {
      ++_mciIdRun;
      _mciIdHit = null;
      _mciIdStep = -1;
      _regCtl('q').clear();
      _regCtl('qName').clear();
      _phFindEdit = _phNameGone = _phNameDup = false;
      m
        ..idMethod = -1
        ..idReading = false
        ..idFound = false;
    }

    void redo() => setState(clear);
    void toBoard() => setState(() {
          clear();
          m
            ..identifyHn = null
            ..step = 3;
        });
    if (m.idMethod == 1 && !m.idFound) {
      return _phFind(
          onHit: (p) => setState(() {
                _mciIdHit = p;
                m.idFound = true;
              }),
          onBack: redo,
          onNew: (name) => _mciMerge(asName: name),
          // การ์ดผู้บาดเจ็บค้างอยู่ระหว่างพิมพ์
          hero: (w, h) => _mciCard(
              c, w, math.max(110.0, math.min(w * 0.56, h - 34.0)),
              compact: true, check: true, flat: true));
    }
    final reading = m.idMethod == 0 && m.idReading;
    final who = _mciRec;
    // คนจริงคนเดียวเป็นผู้บาดเจ็บ 2 รายไม่ได้
    final used = m.idFound && hn != who.hn && m.isMci(who.hn);
    final usedBy =
        used ? m.events.map((e) => e.sent[who.hn]).nonNulls.firstOrNull : null;
    final cid = who.cid;

    // เลือกวิธี = bento การ์ดขาวลอยบนพื้น แบบหน้าส่งตรวจ (ผู้ใช้ 2026-12-23 สามกล่องเท่ากันในแผ่น "เมนูยังไม่เลิศ")
    // 2 ทาง: เสียบบัตร (บอกว่าเครื่องพร้อมไหม) · ค้นหา
    final noDev = !_qRdOnline;
    // สูงตามจอ: จอเตี้ยการ์ดเตี้ยลง การ์ดผู้บาดเจ็บยังเหลือที่
    final sh = MediaQuery.sizeOf(context).height;
    BoxDecoration box() =>
        BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(22.0));
    void reader() {
      if (noDev) {
        setState(() => _qRdOnline = true);
      } else {
        _mciIdMethod(0);
      }
    }

    void find() {
      _phFindKind = 0;
      _mciIdMethod(1);
    }

    // การ์ดเต็มแถว: ชื่อ คำอธิบาย ปุ่ม อยู่ซ้าย ภาพอยู่ขวา
    Widget wide(String title, Widget sub, Widget pill, Widget art,
            VoidCallback onTap) =>
        _Press(
          radius: 22.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              height: (sh * 0.214).clamp(140.0, 186.0),
              decoration: box(),
              clipBehavior: Clip.antiAlias,
              child: Stack(children: [
                Positioned(
                    right: 0.0,
                    top: 6.0,
                    bottom: 6.0,
                    width: 188.0,
                    child: art),
                Positioned(
                  left: 16.0,
                  top: 16.0,
                  bottom: 16.0,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: _t(17.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                        const SizedBox(height: 2.0),
                        sub,
                        const Spacer(),
                        pill,
                      ]),
                ),
              ]),
            ),
          ),
        );
    final ways = Column(
        key: const ValueKey('mci-id-ways'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ผู้ใช้ 2026-12-23 ให้มีป้ายกำกับส่วนนี้
          Text('กรุณาเลือกวิธีระบุตัวตน',
              style: _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
          const SizedBox(height: 12.0),
          wide(
              noDev ? 'ไม่พบเครื่องอ่านบัตร' : 'เสียบบัตรประชาชน',
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 8.0,
                  height: 8.0,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: noDev ? _red : _green),
                ),
                const SizedBox(width: 6.0),
                Text(noDev ? 'ตรวจสาย USB' : 'เครื่องอ่านพร้อม',
                    style: _t(13.0, color: _ink2)),
              ]),
              _qPill(noDev ? 'ลองใหม่' : 'อ่านบัตร', reader, primary: true),
              Opacity(
                  opacity: noDev ? 0.45 : 1.0,
                  child: Center(
                      // นิ่ง ไฟเขียวติดค้าง ไม่มีแสงวิ่ง (ผู้ใช้ 2026-12-23 "motion เยอะไป")
                      child: _QReaderArt(
                          reading: false,
                          intro: false,
                          stage: -1,
                          drag: 1.0,
                          noDevice: noDev))),
              reader),
          const SizedBox(height: 12.0),
          // ค้นหาที่เดียว: ตัวเลขหรือชื่อ (ผู้ใช้ 2026-12-23 "เอาไปรวมด้วยสิ ระบุด้วยชื่อ")
          wide(
              'ค้นหาผู้ป่วย',
              Text('HN เลขบัตร\nเบอร์โทร หรือชื่อ',
                  style: _t(13.0, color: _ink2, height: 1.4)),
              _qPill('ค้นหา', find),
              Center(child: _qStillFull()),
              find),
        ]);

    final Widget sheet = reading
        ? Column(
            key: const ValueKey('mci-id-read'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
                ..._qReadRows(
                    step: _mciIdStep,
                    pct: _mciIdPct,
                    item: _mciIdItem,
                    keepBar: true),
                const SizedBox(height: 8.0),
                Center(child: _qPill('ยกเลิก', redo)),
              ])
        : m.idFound
            ? Column(
                key: const ValueKey('mci-id-found'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                    _qPersonCard(
                        photo: who.photo,
                        name: who.name,
                        hn: who.hn,
                        age: who.age,
                        cid: _qMaskCid(
                            '${cid[0]}-${cid.substring(1, 5)}-${cid.substring(5, 10)}-${cid.substring(10, 12)}-${cid[12]}'),
                        allergy: who.allergy),
                    const SizedBox(height: 12.0),
                    // รวมไปแล้ว = ปุ่มหลักคือทางไปต่อ ไม่ใช่ปุ่มรวมที่กดไม่ได้
                    if (used) ...[
                      _phErr(
                          'รวมกับ ${usedBy?.tagNo ?? 'ผู้บาดเจ็บรายอื่น'} ไปแล้ว'),
                      const SizedBox(height: 12.0),
                      _phCta('ใช้วิธีอื่น', redo),
                    ] else ...[
                      Text('ถามชื่อให้ตรงกับป้ายข้อมือก่อนรวม',
                          textAlign: TextAlign.center,
                          style: _t(14.0, color: _ink2)),
                      const SizedBox(height: 12.0),
                      _phCta('รวมเวชระเบียน', _mciMerge),
                      _phLink('ไม่ใช่ผู้ป่วยรายนี้', redo),
                    ],
                  ])
            : ways;
    return (
      id: m.idMethod == -1 ? 'mci-id-ways' : 'mci-id',
      title: 'ระบุตัวตน',
      sub: '',
      star: (box) {
        if (reading) {
          final w = math.max(
              60.0,
              math.min((box.maxWidth - 32.0) / 1.25,
                  (box.maxHeight - 24.0) / 1.14 * _qIsoView.aspect));
          return Center(
              child: _QSlotScene(
                  stage: _mciIdStep,
                  noDevice: false,
                  width: w,
                  onInsert: () {}));
        }
        final w = box.maxWidth - 32.0;
        final h = math.max(120.0, math.min(w * 0.56, box.maxHeight - 48.0));
        return Center(
            child: _mciCard(c, w, h, compact: true, check: true, flat: true));
      },
      sheet: sheet,
      back: m.idMethod == -1 ? toBoard : redo,
    );
  }

  /// ตรวจก่อนส่ง: การ์ดใบเดียวกับขั้นรับผู้บาดเจ็บ (แท็บเล็ตก็ใช้การ์ดขั้นรับ) เรียงลงมา แตะ = แก้รายนั้น
  /// คนน้อย = ใบใหญ่เท่าขั้นรับ · คนเยอะ = ใบเตี้ยลง เลื่อนดู
  /// (ผู้ใช้ 2026-12-23 ป้ายลอย "ไม่เลิศ" · ฉากคนนั่งเรียง + แถวรายชื่อ "ไม่ผ่าน")
  Widget _phMciCheckList(
      List<_MciCase> list, BoxConstraints box, ValueChanged<_MciCase> onTap,
      {Set<String>? known}) {
    // ส่งแล้ว: แตะการ์ดเปิดหน้าผู้ป่วยได้เมื่อระบุตัวตนแล้ว (ผู้ใช้ 2026-12-24)
    bool can(_MciCase c) => known == null || known.contains(_mciHnNow(c));
    const side = 16.0, bottom = 18.0;
    final w = box.maxWidth - side * 2.0;
    // หัวยื่นพ้นการ์ดราว 8 · เว้นระหว่างใบ 16 (เดิม 35 ผู้ใช้ 2026-12-23 "gap y ห่างกันเกิน")
    const gap = 16.0, top = 22.0;
    final n = list.length;
    // ส่งแล้ว: ใต้การ์ดมีแถบ "ระบุตัวตน" ของรายนั้นโผล่ออกมา (ผู้ใช้ 2026-12-23 "ใต้การ์ด แบบ nested footer")
    final foot = known == null ? 0.0 : 44.0;
    final fit = (box.maxHeight - top - bottom - gap * (n - 1)) / n - foot;
    final h = fit.clamp(140.0, w * 0.56);
    final all = (h + foot) * n + gap * (n - 1);
    final long = all > box.maxHeight - top - bottom + 1.0;
    // เลื่อนได้ = จางที่ขอบบน/ล่าง ไม่ตัดห้วน
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.fromRGBO(0, 0, 0, long ? 0.0 : 1.0),
          const Color(0xFF000000),
          const Color(0xFF000000),
          Color.fromRGBO(0, 0, 0, long ? 0.0 : 1.0),
        ],
        stops: const [0.0, 0.035, 0.94, 1.0],
      ).createShader(r),
      child: ListView(
        primary: false,
        physics: const ClampingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            side,
            math.max(top, (box.maxHeight + top - bottom - all) / 2.0),
            side,
            bottom),
        children: [
          for (final (i, c) in list.indexed)
            SizedBox(
              height: h + foot + (i == n - 1 ? 0.0 : gap),
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: w,
                  height: h + foot,
                  child: Stack(clipBehavior: Clip.none, children: [
                    if (known != null)
                      Positioned(
                        left: 0.0,
                        right: 0.0,
                        top: h - 28.0, // เริ่มใต้การ์ด โผล่พ้นขอบล่าง [foot]
                        bottom: 0.0,
                        child: _phMciIdFoot(c, 28.0, () {
                          HapticFeedback.selectionClick();
                          onTap(c);
                        }),
                      ),
                    IgnorePointer(
                      ignoring: !can(c),
                      child: _Press(
                        radius: 24.0,
                        scale: 0.98,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onTap(c);
                          },
                          child: Stack(clipBehavior: Clip.none, children: [
                            _mciCard(c, w, h,
                                compact: true,
                                check: true,
                                flat: known != null),
                            // ก่อนส่ง = แก้ไข · ส่งแล้ว ลูกศรอยู่ที่แถบใต้การ์ด
                            if (known == null)
                              const Positioned(
                                right: 12.0,
                                bottom: 11.0,
                                child: Icon(Icons.edit_outlined,
                                    size: 18.0, color: _ink3),
                              ),
                          ]),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// แถวเหตุการณ์ (มือถือ): ชื่อ + จำนวน | หน้าผู้บาดเจ็บซ้อนกันพร้อมขีดสีระดับ (ชุดเดียวกับการ์ดเหตุการณ์แท็บเล็ต)
  /// แต่ละเหตุดูต่างกันจากคนที่มาถึง ไม่ใช่ไอคอนเดิมซ้ำทุกแถว (ผู้ใช้ 2026-12-23)
  Widget _phMciEventRow(_MciEvent e,
      {required bool first, required VoidCallback onTap}) {
    final list = [...e.sent.values, ...e.cases]..sort((a, b) =>
        a.tag != b.tag ? a.tag.compareTo(b.tag) : a.at.compareTo(b.at));
    final at = e.openedAt == null ? '' : _mciTime(e.openedAt!);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 72.0),
        padding: const EdgeInsets.symmetric(vertical: 10.0),
        decoration: BoxDecoration(
          border: first
              ? null
              : const Border(top: BorderSide(color: _line, width: 0.5)),
        ),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_mciName(e),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(16.0, color: _inkTitle)),
              const SizedBox(height: 2.0),
              // ยังไม่ตั้งชื่อ = ชื่อมีเวลาอยู่แล้ว ไม่บอกซ้ำ
              if (at.isNotEmpty && !_mciName(e).contains(at))
                Text('เริ่มรับ $at', style: _t(13.0, color: _ink2)),
              Text(
                  e.active
                      ? _phMciCount(list.length, e.expected)
                      : 'รอระบุตัวตน ${e.waiting.length} ราย',
                  style: _t(13.0, color: _ink2)),
            ]),
          ),
          if (list.isNotEmpty) ...[
            const SizedBox(width: 10.0),
            _mciFaceStack(list, face: 36.0, max: 3, light: true),
          ],
          const SizedBox(width: 4.0),
          const Icon(Icons.chevron_right_rounded, size: 20.0, color: _ink3),
        ]),
      ),
    );
  }

  /// จำนวนตามสี (เฉพาะสีที่มีคน)
  List<Widget> _phMciDots(List<_MciCase> list) => [
        for (final (i, t) in _mciTags.indexed)
          if (list.any((c) => c.tag == i)) ...[
            const SizedBox(width: 12.0),
            Container(
              width: 10.0,
              height: 10.0,
              decoration: BoxDecoration(color: t.color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5.0),
            Text('${list.where((c) => c.tag == i).length}',
                style: _num(15.0, color: _inkTitle)),
          ],
      ];

  /// ข้อมูลที่ระบบใส่ให้ทุกราย (แท็บเล็ตแสดงเป็น 4 แถวในแผงขวา): แตะ = แผ่นล่าง
  Widget _phMciShared() {
    final m = _mci;
    final rows = [
      ('ที่อยู่', m.place.isEmpty ? 'โรงพยาบาล' : m.place),
      ('สิทธิ', m.right),
      ('วันเกิด', '1 ม.ค. ปีตามวัยที่ประเมิน'),
      ('เลขบัตร', 'ออกให้ชั่วคราว'),
    ];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        _placedSheet<void>(
          context: context,
          cardColor: _panel,
          builder: (ctx) => Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 20.0),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('ข้อมูลที่ใส่ให้ทุกราย',
                      style:
                          _t(18.0, color: _inkTitle, weight: FontWeight.w700)),
                  const SizedBox(height: 8.0),
                  for (final (i, r) in rows.indexed)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 13.0),
                      decoration: BoxDecoration(
                        border: i == 0
                            ? null
                            : const Border(
                                top: BorderSide(color: _line, width: 0.5)),
                      ),
                      child: Row(children: [
                        SizedBox(
                            width: 84.0,
                            child: Text(r.$1, style: _t(14.0, color: _ink2))),
                        Expanded(
                            child:
                                Text(r.$2, style: _t(15.0, color: _inkTitle))),
                      ]),
                    ),
                ]),
          ),
        );
      },
      child: Container(
        height: 48.0,
        decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: _line, width: 0.5))),
        child: Row(children: [
          Expanded(
              child:
                  Text('ข้อมูลที่ใส่ให้ทุกราย', style: _t(14.0, color: _ink2))),
          const Icon(Icons.chevron_right_rounded, size: 20.0, color: _ink3),
        ]),
      ),
    );
  }

  Widget _phMciHero(BoxConstraints box, {double k = 1.0}) => SizedBox(
        width: math.min(box.maxWidth - 40.0, 330.0) * k,
        child: _mciArt(at: Alignment.center),
      );

  _PhStage _phMci() {
    final m = _mci;
    final live = [
      for (final e in m.events)
        if (e.active) e
    ];
    // หน้าแรกของแท็บ: กลับ = ออกจากการรับผู้ป่วย
    void leave() {
      _mciClose();
      _closeRegister();
    }

    // ปิดเหตุแล้วแต่ยังมีคนรอระบุตัวตน: ยังต้องกลับเข้าไปทำต่อได้
    final closed = [
      for (final e in m.events)
        if (!e.active && e.visible) e
    ];
    // กลับไปรายการเหตุ = หน้าแรกของแท็บ
    void toList() => setState(() {
          m.events.removeWhere((e) => e.blank);
          m.cur = 0;
          m.step = 5;
        });

    // หน้าแรกของแท็บ = รายการเหตุเสมอ แม้ยังไม่มีเหตุ (ผู้ใช้ 2026-12-23 "ต้องเห็นรายการของเคส mci ก่อน")
    if (m.step == 5 || m.events.isEmpty) {
      Widget head(String t) => Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: Text(t,
                style: _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
          );
      void open(_MciEvent e) => setState(() {
            m.cur = m.events.indexOf(e);
            // รับค้างอยู่ยังไม่ส่ง = กลับไปรับรายถัดไปต่อ · ไม่มีค้าง = หน้าเหตุการณ์
            final pending = e.active && e.cases.isNotEmpty;
            if (pending) _mciSlot = e.cases.length;
            m.step = pending ? 1 : 3;
          });
      return (
        id: 'mci',
        title: 'ลงทะเบียนอุบัติเหตุหมู่',
        sub: live.isEmpty
            ? 'เปิดเหตุการณ์ใหม่เมื่อได้รับแจ้งเหตุ'
            : 'เลือกเหตุการณ์ด้านล่าง หรือเปิดใหม่ถ้ายังไม่มี',
        star: (box) => Center(child: _phMciHero(box)),
        sheet: Column(
            key: const ValueKey('mci-pick'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // บอกว่ารายการนี้คืออะไร (ผู้ใช้ 2026-12-23)
              head('เหตุการณ์ที่กำลังรับอยู่'),
              if (live.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10.0),
                  child:
                      Text('ยังไม่มีเหตุการณ์', style: _t(15.0, color: _ink3)),
                ),
              for (final (i, e) in live.indexed)
                _phMciEventRow(e, first: i == 0, onTap: () => open(e)),
              if (closed.isNotEmpty) ...[
                const SizedBox(height: 14.0),
                head('ปิดเหตุแล้ว รอระบุตัวตน'),
                for (final (i, e) in closed.indexed)
                  _phMciEventRow(e, first: i == 0, onTap: () => open(e)),
              ],
              const SizedBox(height: 16.0),
              // มีเหตุรับอยู่ = งานหลักคือเข้าเหตุนั้น ปุ่มเปิดใหม่เป็นทางเลือก
              live.isEmpty
                  ? _phCta('เปิดเหตุการณ์ใหม่', () => setState(_mciNewEvent))
                  : _phGhost('เปิดเหตุการณ์ใหม่', () => setState(_mciNewEvent)),
            ]),
        back: leave,
      );
    }
    final n = m.cases.length;
    final expected = m.expected;
    final cases = [...m.cases];
    final known = {...m.identified};
    final enough = n > 0 && m.sent.length + n >= 2;

    if (m.step == 0) {
      Widget round(IconData ic, String tip, VoidCallback? onTap) => Semantics(
            button: true,
            label: tip,
            child: Opacity(
              opacity: onTap == null ? 0.35 : 1.0,
              child: _Press(
                radius: 100.0,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: Container(
                    width: 56.0,
                    height: 56.0,
                    decoration: BoxDecoration(
                        color: _panel,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFFDADCE0), width: 0.5)),
                    child: Icon(ic, size: 28.0, color: _inkTitle),
                  ),
                ),
              ),
            ),
          );
      // เหตุที่เปิดแล้วใช้ค่าของเหตุนั้น แก้แล้วเก็บทันที (ช่องกลางใช้ร่วมกันทุกเหตุ เดิมชื่อของร่างใหม่โผล่ในเหตุอื่น)
      Widget slot(String key, CustomPainter art, String hint, String eg) {
        final name = key == 'mciName';
        final v = !m.active
            ? _regCtl(key).text.trim()
            : name
                ? m.title
                : m.place;
        return _phMciSlot(
          art: art,
          value: v,
          hint: hint,
          onTap: () async {
            HapticFeedback.selectionClick();
            final ev = m.ev;
            final live = m.active;
            final r = (await _ptQuickInput(v, eg))?.trim();
            if (r == null || !mounted) return;
            setState(() {
              if (!live) {
                _regCtl(key).text = r;
              } else if (name) {
                ev.title = r;
              } else {
                ev.place = r;
              }
            });
          },
        );
      }

      Widget seg(String label, Widget child) => Row(children: [
            SizedBox(
                width: 98.0,
                child: Text(label, style: _t(15.0, color: _inkTitle))),
            Expanded(child: child),
          ]);
      return (
        id: 'mci-setup',
        // หน้าย่อยของรายการเหตุ: ชื่อหน้าอยู่แถบบน · คำถามอยู่ในฉาก ชิดซ้าย ภาพรถขวาล้นขอบจอ (ผู้ใช้ 2026-12-23)
        title: m.active ? 'ข้อมูลเหตุการณ์' : 'เหตุการณ์ใหม่',
        sub: '',
        star: (box) {
          // ท้ายภาพล้นขอบขวา · รถไม่ชนหัวข้อและตัวนับ
          final w = math.max(
              0.0,
              math.min(
                  box.maxWidth * 0.7, (box.maxHeight - 90.0) * _mciArtAspect));
          final h = w / _mciArtAspect;
          return Stack(clipBehavior: Clip.none, children: [
            Positioned(
              right: -w * 0.25,
              top: 26.0,
              width: w,
              height: h,
              child: _mciArt(at: Alignment.center),
            ),
            Positioned(
              left: 16.0,
              top: 18.0,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ผู้บาดเจ็บกี่ราย',
                        style: _t(26.0,
                            color: _inkTitle,
                            weight: FontWeight.w700,
                            height: 1.25)),
                    const SizedBox(height: 4.0),
                    Text('กรุณาระบุจำนวนผู้บาดเจ็บ',
                        style: _t(14.0, color: _ink2, height: 1.45)),
                  ]),
            ),
            // ตัวนับอยู่กลางจอ (ผู้ใช้ 2026-12-23)
            Positioned(
              left: 0.0,
              right: 0.0,
              bottom: 18.0,
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                round(Icons.remove_rounded, 'ลดจำนวน',
                    expected > 2 ? () => _mciSetExpected(expected - 1) : null),
                SizedBox(
                  width: 150.0,
                  child: _RollNum(
                    value: expected,
                    unit: ' ราย',
                    style:
                        _num(56.0, color: _inkTitle, weight: FontWeight.w600),
                    unitStyle: _t(16.0, color: _ink2),
                  ),
                ),
                round(Icons.add_rounded, 'เพิ่มจำนวน',
                    expected < 99 ? () => _mciSetExpected(expected + 1) : null),
              ]),
            ),
          ]);
        },
        sheet: Column(
            key: const ValueKey('mci-setup'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ภาษาเดียวกับหน้ารับผู้บาดเจ็บ: ช่องพิมพ์มีภาพ + แถบเลื่อน (ผู้ใช้ 2026-12-23 ฟอร์มเดิม "ไม่เลิศ")
              slot('mciName', const _MciCone(), 'เหตุการณ์ เช่น รถบัสพลิกคว่ำ',
                  'เช่น รถบัสพลิกคว่ำ'),
              const SizedBox(height: 10.0),
              slot('mciPlace', const _MciMap(), 'สถานที่ เช่น ถนนพหลโยธิน',
                  'เช่น ถนนพหลโยธิน กม. 12'),
              const SizedBox(height: 18.0),
              seg(
                  'แหล่งแจ้ง',
                  _MciSeg(
                      key: ValueKey('mci-src-${m.cur}'),
                      items: _mciSources,
                      value: m.source.isEmpty ? null : m.source,
                      height: 46.0,
                      onPick: (v) => setState(() => m.source = v ?? ''))),
              const SizedBox(height: 10.0),
              seg(
                  'สิทธิการรักษา',
                  _MciSeg(
                      key: ValueKey('mci-right-${m.cur}'),
                      items: const ['พ.ร.บ.', 'ชำระเงินเอง'],
                      value: m.right.startsWith('พ.ร.บ.') ? 'พ.ร.บ.' : m.right,
                      height: 46.0,
                      clear: false,
                      onPick: (v) => setState(() => m.right =
                          _mciRights.firstWhere((x) => x.startsWith(v!))))),
              const SizedBox(height: 22.0),
              _phCta(m.active ? 'ถัดไป' : 'เริ่มรับผู้บาดเจ็บ',
                  m.active ? () => _mciGo(1) : _mciStart),
            ]),
        // กลับ = รายการเหตุ (เดิมกลับไปหน้าติดสายรัด ซึ่งย้อนมาหน้านี้อีก วนออกไม่ได้)
        back: toList,
      );
    }

    if (m.step == 1) {
      // ชิ้นเดียวกับแท็บเล็ต วางบน-ล่าง: กองการ์ดบน · ระดับ เพศ วัย ลักษณะ ในแผ่นล่าง
      final p = _mciReceiveParts(compact: true);
      final c = p.curC;
      // รับครบตามที่แจ้งแล้ว (รวมที่ส่งไปก่อนหน้า)
      final full = m.sent.length + n >= expected;
      final roomy = MediaQuery.sizeOf(context).height >= 800.0;

      return (
        id: 'mci-tag',
        title: 'รายที่ ${m.sent.length + p.cur + 1}',
        sub: '',
        star: (box) => Column(children: [
              Expanded(
                child: p.deck,
              ),
              p.dots,
            ]),
        sheet: Column(
            key: const ValueKey('mci-receive'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ตัวเลือกบอกตัวเองอยู่แล้ว ไม่ต้องมีชื่อหัวข้อ
              p.colors,
              SizedBox(height: roomy ? 22.0 : 14.0),
              p.sex,
              const SizedBox(height: 10.0),
              p.age,
              const SizedBox(height: 10.0),
              _phMciDesc(c, h: roomy ? 54.0 : 48.0),
              SizedBox(height: roomy ? 30.0 : 18.0),
              // ปุ่มขวา = สิ่งที่ทำต่อเสมอ: ยังไม่ครบ = รายถัดไป (กดซ้ำทุกคน) · ครบแล้ว = ตรวจก่อนส่ง
              // ปุ่มซ้าย = ทางเลือก โผล่เฉพาะตอนกดได้ (ผู้ใช้ 2026-12-23 "footer ไม่สอดคล้องกับ user behave")
              Row(children: [
                if (full ? c != null && enough : enough) ...[
                  Expanded(
                    flex: 5,
                    child: full
                        ? _phGhost('รับเพิ่ม',
                            () => setState(() => _mciSlot = m.cases.length))
                        : _phGhost('ตรวจก่อนส่ง', () => _mciGo(2)),
                  ),
                  const SizedBox(width: 10.0),
                ],
                Expanded(
                  flex: 7,
                  child: full
                      ? _phCta('ตรวจก่อนส่ง', enough ? () => _mciGo(2) : null)
                      : GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: c == null ? _phMciNextSoon : null,
                          child: _phCta('รายถัดไป',
                              c == null ? null : () => p.go(p.cur + 1)),
                        ),
                ),
              ]),
            ]),
        back: () => _mciGo(0),
      );
    }

    if (m.step == 2) {
      // เรียงตามความเร่งด่วนแล้วตามเวลารับ (ลำดับเดียวกับแท็บเล็ต)
      final list = [...cases]..sort((a, b) =>
          a.tag != b.tag ? a.tag.compareTo(b.tag) : a.at.compareTo(b.at));
      void edit(_MciCase c) {
        final at = [...m.cases]..sort((a, b) => a.at.compareTo(b.at));
        _mciSlot = at.indexOf(c);
        _mciGo(1);
      }

      return (
        id: 'mci-check',
        title: 'ตรวจก่อนส่ง',
        sub: '',
        star: (box) => _phMciCheckList(list, box, edit),
        sheet: Column(
            key: const ValueKey('mci-review'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // จำนวนรวม + จำนวนตามสี (เฉพาะสีที่มีคน)
              Row(children: [
                Expanded(
                  child: Text('ผู้บาดเจ็บ $n ราย',
                      style:
                          _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
                ),
                ..._phMciDots(cases),
              ]),
              const SizedBox(height: 6.0),
              // แท็บเล็ตแสดง 4 แถว · มือถือแตะดู
              _phMciShared(),
              const SizedBox(height: 10.0),
              _phCta('ส่งเข้าห้องฉุกเฉิน $n ราย', enough ? _mciSend : null),
              _phLink('รับผู้บาดเจ็บเพิ่ม', () {
                _mciSlot = m.cases.length;
                _mciGo(1);
              }),
            ]),
        back: () => _mciGo(1),
      );
    }

    if (m.step == 4) {
      final hn = m.identifyHn;
      final c = hn == null ? null : m.sent[hn];
      if (hn != null && c != null) return _phMciId(hn, c);
    }

    // หน้าเหตุการณ์: การ์ดผู้บาดเจ็บใบเดียวกับขั้นรับ/ตรวจ (แท็บเล็ตก็ใช้การ์ด) แตะ = หน้าผู้ป่วย (ระบุตัวตนแล้ว)
    final sent = m.sent.values.toList()
      ..sort((a, b) =>
          a.tag != b.tag ? a.tag.compareTo(b.tag) : a.no.compareTo(b.no));
    return (
      id: 'mci-board',
      title: _mciName(m.ev),
      sub: '',
      star: (box) => sent.isEmpty
          ? Center(child: _phMciHero(box))
          : _phMciCheckList(sent, box, (c) {
              _mciOpenPatient(c);
            }, known: known),
      sheet: Column(
          key: const ValueKey('mci-board'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: Text(
                    m.active
                        ? _phMciCount(sent.length, m.expected)
                        : 'ผู้บาดเจ็บ ${sent.length} ราย',
                    style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
              ),
              ..._phMciDots(sent),
            ]),
            if (m.waiting.isNotEmpty)
              Text('รอระบุตัวตน ${m.waiting.length} ราย',
                  style: _t(13.0, color: _ink2)),
            const SizedBox(height: 14.0),
            // ระบุตัวตนอยู่ที่แถบใต้การ์ดแต่ละราย · ค้นหาให้ญาติอยู่มุมขวาบน · ปิดเหตุ = งานรองข้างปุ่มหลัก
            if (m.active)
              Row(children: [
                Expanded(
                    flex: 3,
                    child:
                        _phGhost('ปิดเหตุ', _mciEnd, icon: Icons.flag_rounded)),
                const SizedBox(width: 10.0),
                Expanded(
                  flex: 5,
                  child: _phCta(
                      sent.isEmpty ? 'รับผู้บาดเจ็บ' : 'รับผู้บาดเจ็บเพิ่ม',
                      () => _mciGo(1)),
                ),
              ]),
          ]),
      back: toList,
    );
  }
}

/// มุมกรอบเล็ง 4 มุม
class _QAimCorners extends CustomPainter {
  const _QAimCorners(this.color);
  final Color color;
  static const len = 30.0, r = 18.0;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (var i = 0; i < 4; i++) {
      canvas.save();
      canvas.translate(
          i == 1 || i == 2 ? s.width : 0.0, i > 1 ? s.height : 0.0);
      canvas.scale(i == 1 || i == 2 ? -1.0 : 1.0, i > 1 ? -1.0 : 1.0);
      canvas.drawPath(
          Path()
            ..moveTo(0.0, len)
            ..lineTo(0.0, r)
            ..quadraticBezierTo(0.0, 0.0, r, 0.0)
            ..lineTo(len, 0.0),
          p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_QAimCorners old) => old.color != color;
}

/// ฉากถ่ายภาพบัตร: บัตร 3 มิติลอยในกรอบเล็ง · ถ่ายแล้ว = บัตรตั้งตรง กรอบเขียว แสงสแกนกวาด
class _QAimScene extends StatefulWidget {
  const _QAimScene(
      {required this.stage,
      required this.width,
      required this.onTap,
      this.photo});

  /// 0 เล็ง · 1 กำลังอ่าน · 2 เสร็จ
  final int stage;
  final double width;
  final String? photo;
  final VoidCallback onTap;

  @override
  State<_QAimScene> createState() => _QAimSceneState();
}

class _QAimSceneState extends State<_QAimScene> with TickerProviderStateMixin {
  late final AnimationController _idle =
      AnimationController(vsync: this, duration: const Duration(seconds: 7))
        ..repeat();
  late final AnimationController _lock = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: widget.stage > 0 ? 1.0 : 0.0);
  late final AnimationController _scan = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void initState() {
    super.initState();
    if (widget.stage == 1) _scan.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_QAimScene old) {
    super.didUpdateWidget(old);
    if (widget.stage == old.stage) return;
    widget.stage > 0 ? _lock.forward() : _lock.reverse();
    widget.stage == 1 ? _scan.repeat(reverse: true) : _scan.stop();
  }

  @override
  void dispose() {
    _idle.dispose();
    _lock.dispose();
    _scan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width, h = w / 290.0 * 184.0;
    final photo = widget.photo;
    final Widget face = photo == null || photo.isEmpty || kIsWeb
        ? const _QIdCard(w: 290.0)
        : ClipRRect(
            borderRadius: BorderRadius.circular(12.0),
            child: Image.file(File(photo),
                width: 290.0, height: 184.0, fit: BoxFit.cover));
    return Semantics(
      button: widget.stage == 0,
      label: 'ถ่ายภาพบัตร',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.stage == 0 ? widget.onTap : null,
        child: AnimatedBuilder(
          animation: Listenable.merge([_idle, _lock, _scan]),
          builder: (context, _) {
            final a = _idle.value * 2.0 * math.pi;
            final k = 1.0 - Curves.easeOutCubic.transform(_lock.value);
            final gap = 20.0 + 5.0 * math.sin(a * 2.0) * k;
            return SizedBox(
              width: w + 60.0,
              height: h + 60.0,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(
                  width: w,
                  height: h,
                  child: IdCard3D(
                      pose: IdCardPose(
                          0.0,
                          0.012 * math.sin(a) * k,
                          (0.10 + 0.05 * math.sin(a)) * k,
                          0.20 * math.cos(a) * k,
                          0.03 * math.sin(a) * k,
                          1.0,
                          widget.stage > 0,
                          0.0),
                      face: face),
                ),
                SizedBox(
                  width: w + gap * 2.0,
                  height: h + gap * 2.0,
                  child: CustomPaint(
                      painter: _QAimCorners(
                          Color.lerp(_blue, _green, _lock.value)!)),
                ),
                if (widget.stage == 1)
                  SizedBox(
                    width: w,
                    height: h,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12.0 * w / 290.0),
                      child: Align(
                        alignment: Alignment(0.0, -1.3 + 2.6 * _scan.value),
                        child: Container(
                          height: 56.0,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x005CD890),
                                Color(0x995CD890),
                                Color(0x005CD890)
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
            );
          },
        ),
      ),
    );
  }
}

/// ฉากสแกนใบหน้า: หน้าในวงสแกน (ขีดรอบวง) → เทียบกับรูปผู้ป่วยที่วนรอบวง → วางสองหน้าคู่กันให้เทียบ
class _QFaceScene extends StatefulWidget {
  const _QFaceScene(
      {required this.stage,
      required this.pool,
      required this.size,
      required this.onTap,
      this.photo,
      this.match,
      this.strong = true});
  final int stage;

  /// คะแนนสูงพอจะบอกว่าตรงกัน (วงเขียว) · ไม่ถึง = วงขาว
  final bool strong;
  final String? photo, match;
  final List<String> pool;
  final Size size;
  final VoidCallback onTap;

  @override
  State<_QFaceScene> createState() => _QFaceSceneState();
}

class _QFaceSceneState extends State<_QFaceScene>
    with TickerProviderStateMixin {
  late final AnimationController _idle =
      AnimationController(vsync: this, duration: const Duration(seconds: 8))
        ..repeat();
  late final AnimationController _pair = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
      value: widget.stage == 2 ? 1.0 : 0.0);

  @override
  void didUpdateWidget(_QFaceScene old) {
    super.didUpdateWidget(old);
    if (widget.stage == 2 && old.stage != 2) _pair.forward();
    if (widget.stage != 2 && old.stage == 2) _pair.reverse();
  }

  @override
  void dispose() {
    _idle.dispose();
    _pair.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = widget.size.width, sh = widget.size.height;
    final big = math.min(sw * 0.58, sh - 96.0).clamp(60.0, 260.0).toDouble();
    final small = math.min(big, math.min(sw * 0.36, sh - 40.0));
    final photo = widget.photo;
    Widget shot(double yaw) =>
        photo == null || photo.isEmpty || photo.startsWith('assets/') || kIsWeb
            ? LayoutBuilder(
                builder: (_, b) => FaceSim(
                    pose: FacePose(0.0, 0.0, 1.0, yaw, true, 0.0),
                    frame: Rect.fromCenter(
                        center: Offset(b.maxWidth / 2, b.maxHeight * 0.48),
                        width: b.maxWidth * 0.62,
                        height: b.maxHeight * 0.8)))
            : Image.file(File(photo), fit: BoxFit.cover);
    return Semantics(
      button: widget.stage == 0,
      label: 'สแกนใบหน้า',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.stage == 0 ? widget.onTap : null,
        child: SizedBox(
          width: sw,
          height: sh,
          child: AnimatedBuilder(
            animation: Listenable.merge([_idle, _pair]),
            builder: (context, _) {
              final v = _idle.value, a = v * 2.0 * math.pi;
              final p = Curves.easeInOutCubic.transform(_pair.value);
              final d = big + (small - big) * p;
              final cy = sh / 2.0;
              final gap = small * 0.54;
              final cx = sw / 2.0 - gap * p;
              final busy = widget.stage == 1;
              final ok = widget.strong ? _green : const Color(0xFFB0BACB);
              return Stack(clipBehavior: Clip.none, children: [
                // ขีดรอบวง: นิ่ง = หายใจ · กำลังเทียบ = คลื่นวิ่งรอบ · ตรงกัน = เขียว
                Positioned(
                  left: cx - d / 2.0 - 26.0,
                  top: cy - d / 2.0 - 26.0,
                  width: d + 52.0,
                  height: d + 52.0,
                  child: Opacity(
                    opacity: 1.0 - p,
                    child: CustomPaint(
                        painter:
                            _QScanTicks(t: v, busy: busy, r: d / 2.0 + 8.0)),
                  ),
                ),
                // รูปผู้ป่วยในระบบวนรอบวงตอนกำลังเทียบ
                if (busy)
                  for (final (i, url) in widget.pool.indexed)
                    () {
                      final th =
                          a * 1.5 + i * 2.0 * math.pi / widget.pool.length;
                      final rx = big / 2.0 + 44.0, ry = big / 2.0 + 30.0;
                      final near = 0.5 + 0.5 * math.sin(th * 1.0 + a * 3.0);
                      return Positioned(
                        left: sw / 2.0 + rx * math.cos(th) - 22.0,
                        top: cy + ry * math.sin(th) - 22.0,
                        child: Opacity(
                          opacity: 0.45 + 0.55 * near,
                          child: CircleAvatar(
                              radius: 22.0,
                              backgroundColor: Colors.white,
                              child: CircleAvatar(
                                  radius: 20.0,
                                  backgroundImage: AssetImage(url))),
                        ),
                      );
                    }(),
                // หน้าที่ตรงกันในระบบ (ขวา)
                if (p > 0.0 && widget.match != null)
                  Positioned(
                    left: sw / 2.0 + gap * p - small / 2.0,
                    top: cy - small / 2.0,
                    width: small,
                    height: small,
                    child: Opacity(
                      opacity: p,
                      child: _ring(
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            child: Image.asset(widget.match!,
                                key: ValueKey(widget.match),
                                width: small,
                                height: small,
                                fit: BoxFit.cover),
                          ),
                          ok),
                    ),
                  ),
                // หน้าที่สแกน (ซ้าย/กลาง)
                Positioned(
                  left: cx - d / 2.0,
                  top: cy - d / 2.0,
                  width: d,
                  height: d,
                  child: _ring(
                      Stack(fit: StackFit.expand, children: [
                        shot(widget.stage == 0
                            ? 0.22 + 0.22 * math.sin(a)
                            : 0.0),
                        if (busy)
                          Align(
                            alignment: Alignment(0.0,
                                -1.2 + 2.4 * (0.5 + 0.5 * math.sin(a * 5))),
                            child: Container(
                              height: 40.0,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x005CD890),
                                    Color(0x885CD890),
                                    Color(0x005CD890)
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ]),
                      Color.lerp(Colors.white, ok, p)!),
                ),
                // ป้ายใต้สองวง
                if (p > 0.6) ...[
                  for (final (t, x) in [
                    ('ที่สแกน', sw / 2.0 - gap),
                    ('ในระบบ', sw / 2.0 + gap)
                  ])
                    Positioned(
                      left: x - 60.0,
                      width: 120.0,
                      top: cy + small / 2.0 + 8.0,
                      child: Text(t,
                          textAlign: TextAlign.center,
                          style: _qSceneText(13.0).copyWith(color: _ink2)),
                    ),
                ],
              ]);
            },
          ),
        ),
      ),
    );
  }

  Widget _ring(Widget child, Color c) => DecoratedBox(
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c,
            boxShadow: const [
              BoxShadow(
                  color: Color(0x1F0B1B3F),
                  blurRadius: 24.0,
                  offset: Offset(0.0, 10.0))
            ]),
        child: Padding(
            padding: const EdgeInsets.all(4.0), child: ClipOval(child: child)),
      );
}

TextStyle _qSceneText(double size,
        {Color color = Colors.white, FontWeight weight = FontWeight.w500}) =>
    TextStyle(
        fontFamily: _fontFam,
        fontFamilyFallback: _fontFb,
        fontSize: size,
        height: 1.35,
        color: color,
        fontWeight: weight,
        fontFeatures: const [FontFeature.tabularFigures()]);

/// ขีดรอบวงสแกน
class _QScanTicks extends CustomPainter {
  const _QScanTicks({required this.t, required this.busy, required this.r});
  final double t, r;
  final bool busy;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    const n = 72;
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4;
    for (var i = 0; i < n; i++) {
      final th = i * 2.0 * math.pi / n;
      final wave = busy
          ? math.pow(0.5 + 0.5 * math.cos(th - t * 2.0 * math.pi * 5.0), 4.0)
          : 0.25 + 0.2 * math.sin(t * 2.0 * math.pi * 3.0 + i * 0.5);
      final len = 6.0 + 10.0 * wave;
      p.color = Color.lerp(
          const Color(0xFFB5C3DB), _green, busy ? wave.toDouble() : 0.0)!;
      final dir = Offset(math.cos(th), math.sin(th));
      canvas.drawLine(c + dir * r, c + dir * (r + len), p);
    }
  }

  @override
  bool shouldRepaint(_QScanTicks old) =>
      old.t != t || old.busy != busy || old.r != r;
}

String _hexOf(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
