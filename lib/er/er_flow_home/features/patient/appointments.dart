// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

// แท็บ "นัดหมาย" ในหน้าผู้ป่วย: ดูประวัติการนัด (วันนี้ · ที่จะถึง · ผ่านมาแล้ว)
// และบันทึกนัดหมายใหม่ (วันเวลา · สถานที่/ผู้ตรวจ · เหตุที่นัด · คำแนะนำก่อนพบแพทย์)

/// ลำดับของแท็บนัดหมายใน _detailTabs (ต่อท้ายแท็บที่มีอยู่ ไม่ขยับเลขแท็บเดิม)
const int _apptTab = 11;

/// นัดหมายหนึ่งรายการ
class _Appt {
  _Appt({
    required this.clinic,
    required this.date,
    required this.start,
    required this.end,
    required this.dept,
    required this.room,
    required this.doctor,
    required this.reason,
    required this.madeBy,
    required this.madeOn,
    this.note = '',
    this.contact = '',
    this.prep = const [],
  });

  final String clinic;
  final DateTime date;
  final String start;
  final String end;
  final String dept;
  final String room;
  final String doctor;
  final String reason;
  final String madeBy;
  final DateTime madeOn;
  final String note;

  /// จุดที่ผู้ป่วยต้องไปติดต่อเมื่อมาตามนัด
  final String contact;

  /// สิ่งที่ต้องปฏิบัติตัวก่อนพบแพทย์ (ข้อละบรรทัด)
  final List<String> prep;
}

/// ฟอร์มนัดหมายใหม่ที่กำลังกรอก
class _ApptDraft {
  _ApptDraft(this.hn, {this.editing});

  /// เปิดจากนัดเดิมเพื่อแก้ไข: เติมค่าเดิมทุกช่อง บันทึกแล้วแทนที่นัดเดิม
  factory _ApptDraft.edit(String hn, _Appt a) {
    TimeOfDay? tm(String s) {
      final p = s.split(':');
      if (p.length != 2) return null;
      final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
      return h == null || m == null ? null : TimeOfDay(hour: h, minute: m);
    }

    return _ApptDraft(hn, editing: a)
      ..date = a.date
      ..start = tm(a.start)
      ..end = tm(a.end)
      ..dept = a.dept
      ..clinic = a.clinic
      ..doctor = a.doctor.isEmpty ? null : a.doctor
      ..room = a.room.isEmpty ? null : a.room
      ..reason = a.reason
      ..contact = a.contact.isEmpty ? null : a.contact
      ..note.text = a.note
      ..prep.text = a.prep.join('\n');
  }

  /// ผู้ป่วยเจ้าของฟอร์ม (เปลี่ยนผู้ป่วยแล้วฟอร์มไม่ตามไป)
  final String hn;

  /// นัดเดิมที่กำลังแก้ (null = นัดใหม่)
  final _Appt? editing;
  DateTime? date;
  TimeOfDay? start;
  TimeOfDay? end;
  String? dept;
  String? clinic;
  String? doctor;
  String? room;
  String? reason;
  String? contact;
  final TextEditingController note = TextEditingController();
  final TextEditingController prep = TextEditingController();

  /// ปุ่มนัดตามระยะที่เลือกอยู่ (เช่น "1 สัปดาห์") · เลือกวันเองแล้วล้าง
  String? quick;

  /// เลื่อนวันจากระยะที่เลือกเพราะตรงวันหยุด/คลินิกปิด (บอกผู้ใช้ว่าเลื่อนเพราะอะไร)
  String? shiftNote;

  /// กดบันทึกแล้วยังขาด: นับครั้ง ใช้เป็น key ให้แสงแดงกวาดผ่านแถวช่องบังคับที่ว่างทุกครั้งที่กด
  int nudge = 0;

  /// ช่องบังคับที่ยังว่าง (เรียงตามลำดับในฟอร์ม)
  List<String> get missing => [
        if (reason == null) 'เหตุที่นัด',
        if (clinic == null) 'คลินิก',
        if (date == null || start == null) 'วันเวลานัด',
      ];
}

/// นัดหมายของแต่ละ HN (ข้อมูลจำลองสำหรับเดโม · บันทึกใหม่เก็บในหน่วยความจำ)
final Map<String, List<_Appt>> _apptStore = {};

/// เลือกแล้วว่าไม่ต้องนัดติดตาม (HN → เหตุผล) · ขั้นจำหน่ายจึงนับว่าตัดสินใจเรื่องนัดแล้ว
final Map<String, String> _apptNone = {};

const List<String> _apptNoneReasons = [
  'อาการหายดี กลับมาเมื่อมีอาการ',
  'ไปตามนัดเดิมที่มีอยู่แล้ว',
  'ส่งต่อให้โรงพยาบาลหรือ รพ.สต. ใกล้บ้านติดตาม',
  'รับไว้รักษาในโรงพยาบาล',
  'ผู้ป่วยปฏิเสธการนัด',
];

/// ปุ่มนัดตามระยะ (ป้าย, จำนวนวัน)
const List<(String, int)> _apptQuick = [
  ('3 วัน', 3),
  ('1 สัปดาห์', 7),
  ('2 สัปดาห์', 14),
  ('1 เดือน', 30),
  ('3 เดือน', 90),
];

/// วันหยุดราชการ (ข้อมูลตัวอย่าง รอดึงจากปฏิทินวันหยุดของ HOSxP)
final Map<DateTime, String> _apptHolidays = {
  DateTime(2026, 1, 1): 'วันขึ้นปีใหม่',
  DateTime(2026, 3, 3): 'วันมาฆบูชา',
  DateTime(2026, 4, 6): 'วันจักรี',
  DateTime(2026, 4, 13): 'วันสงกรานต์',
  DateTime(2026, 4, 14): 'วันสงกรานต์',
  DateTime(2026, 4, 15): 'วันสงกรานต์',
  DateTime(2026, 5, 1): 'วันแรงงาน',
  DateTime(2026, 5, 4): 'วันฉัตรมงคล',
  DateTime(2026, 6, 1): 'ชดเชยวันวิสาขบูชา',
  DateTime(2026, 6, 3): 'วันเฉลิมพระชนมพรรษาพระราชินี',
  DateTime(2026, 7, 28): 'วันเฉลิมพระชนมพรรษา ร.10',
  DateTime(2026, 7, 29): 'วันอาสาฬหบูชา',
  DateTime(2026, 7, 30): 'วันเข้าพรรษา',
  DateTime(2026, 8, 12): 'วันแม่แห่งชาติ',
  DateTime(2026, 10, 13): 'วันนวมินทรมหาราช',
  DateTime(2026, 10, 23): 'วันปิยมหาราช',
  DateTime(2026, 12, 7): 'ชดเชยวันพ่อแห่งชาติ',
  DateTime(2026, 12, 10): 'วันรัฐธรรมนูญ',
  DateTime(2026, 12, 31): 'วันสิ้นปี',
  DateTime(2027, 1, 1): 'วันขึ้นปีใหม่',
  DateTime(2027, 4, 6): 'วันจักรี',
  DateTime(2027, 4, 13): 'วันสงกรานต์',
  DateTime(2027, 4, 14): 'วันสงกรานต์',
  DateTime(2027, 4, 15): 'วันสงกรานต์',
};

/// วันที่คลินิกเปิด (1 = จันทร์ … 5 = ศุกร์) · ไม่อยู่ในรายการ = จันทร์–ศุกร์ (ข้อมูลตัวอย่าง)
const Map<String, Set<int>> _apptClinicDays = {
  'คลินิกปอดอุดกั้นเรื้อรัง (COPD)': {2, 4},
  'คลินิกเบาหวาน': {1, 3},
  'คลินิกความดันโลหิตสูง': {3, 5},
  'คลินิกโรคหัวใจ': {4},
  'คลินิกกระดูกและข้อ': {2, 5},
};

const List<String> _thDayFull = [
  'จันทร์', 'อังคาร', 'พุธ', 'พฤหัสบดี', 'ศุกร์', 'เสาร์', 'อาทิตย์', //
];
const List<String> _thDayShort = ['จ.', 'อ.', 'พ.', 'พฤ.', 'ศ.', 'ส.', 'อา.'];

/// เหตุที่นัด → คลินิกที่มักใช้ (เติมให้เมื่อคลินิกยังว่าง)
const Map<String, String> _apptReasonPreset = {
  'ติดตามอาการหลังออกจากห้องฉุกเฉิน': 'คลินิกอายุรกรรมทั่วไป',
  'ตัดไหม / ทำแผล': 'คลินิกทำแผล',
  'ติดตามการรักษาโรคเรื้อรัง': 'คลินิกอายุรกรรมทั่วไป',
};

/// แพทย์ OPD ตามแผนก (ข้อมูลตัวอย่าง · นัดพบแพทย์ OPD ไม่ใช่แพทย์ ER ในเวร)
const Map<String, List<String>> _apptOpdDoctors = {
  'อายุรกรรม': ['พญ. วรรณา ศรีสุข', 'นพ. กิตติพงษ์ ใจดี', 'น.ส.รัตนาพร สีทน'],
  'ศัลยกรรม': ['นพ. ชยพล วงศ์ไทย', 'พญ. ณัฐธิดา แก้วมณี'],
  'ศัลยกรรมกระดูก': ['นพ. ภูมิพัฒน์ ทองคำ'],
  'กุมารเวชกรรม': ['พญ. ปิยะนุช รักษ์เด็ก'],
  'สูติ-นรีเวชกรรม': ['พญ. สุนิสา มีสุข'],
  'จักษุ': ['นพ. ธนากร แสงตา'],
  'หู คอ จมูก': ['พญ. อรอุมา ชัยมงคล'],
};

/// ฟอร์มที่เปิดอยู่ (null = หน้ารายการนัด)
_ApptDraft? _apptDraft;

/// แท็บนัดหมาย: วันที่เลือก / เดือนที่ดูในปฏิทิน (ต่อ HN)
final Map<String, DateTime> _apptDay = {};

/// แท็บแผงซ้ายนัดหมาย (ต่อ HN): 0 นัดที่จะถึง · 1 ประวัติการนัด · 2 ปฏิทิน
final Map<String, int> _apptLeftTab = {};
final Map<String, DateTime> _apptMonth = {};

/// คลินิกที่นัดได้ → (แผนก, ห้องตรวจ) · ข้อมูลตัวอย่าง (ยังไม่มี master คลินิกของ OPD)
/// card sorting 2026-11-30: คลินิก แผนก ห้องตรวจ ซ้ำกัน (เช่น คลินิกทำแผล = ศัลยกรรม ห้องทำแผล)
/// เลือกคลินิกอย่างเดียว แผนกและห้องตรวจตามมา (ยังเก็บครบสำหรับนัดใน HOSxP)
const Map<String, (String, String)> _apptClinicInfo = {
  'คลินิกอายุรกรรมทั่วไป': ('อายุรกรรม', 'ห้องตรวจอายุรกรรม 1'),
  'คลินิกเบาหวาน': ('อายุรกรรม', 'ห้องตรวจอายุรกรรม 1'),
  'คลินิกความดันโลหิตสูง': ('อายุรกรรม', 'ห้องตรวจอายุรกรรม 1'),
  'คลินิกปอดอุดกั้นเรื้อรัง (COPD)': ('อายุรกรรม', 'ห้องตรวจอายุรกรรม 2'),
  'คลินิกโรคหัวใจ': ('อายุรกรรม', 'ห้องตรวจอายุรกรรม 2'),
  'คลินิกศัลยกรรมทั่วไป': ('ศัลยกรรม', 'ห้องตรวจศัลยกรรม'),
  'คลินิกทำแผล': ('ศัลยกรรม', 'ห้องทำแผล'),
  'คลินิกกระดูกและข้อ': ('ศัลยกรรมกระดูก', 'ห้องตรวจกระดูก'),
  'คลินิกกุมารเวชกรรม': ('กุมารเวชกรรม', 'ห้องตรวจเด็ก'),
  'คลินิกฝากครรภ์และนรีเวช': ('สูติ-นรีเวชกรรม', 'ห้องตรวจสูติ-นรีเวช'),
  'คลินิกจักษุ': ('จักษุ', 'ห้องตรวจตา'),
  'คลินิกหู คอ จมูก': ('หู คอ จมูก', 'ห้องตรวจหู คอ จมูก'),
  'นัดกลับห้องฉุกเฉิน': ('เวชศาสตร์ฉุกเฉิน', 'ห้องฉุกเฉิน'),
};

/// การปฏิบัติตัวก่อนมาพบแพทย์ที่ตั้งค่าไว้กับห้องตรวจ (ข้อมูลตัวอย่าง)
const Map<String, List<String>> _apptRoomPrep = {
  'ห้องตรวจอายุรกรรม 1': [
    'งดน้ำงดอาหารหลังเวลา 20.00 น.',
    'นำยาเดิมที่ทานอยู่มาด้วย',
    'มาเจาะเลือดก่อนพบแพทย์ 1 ชั่วโมง',
  ],
  'ห้องตรวจอายุรกรรม 2': [
    'นำยาเดิมที่ทานอยู่มาด้วย',
    'วัดความดันโลหิตที่บ้านและจดบันทึกมาด้วย',
  ],
  'ห้องตรวจศัลยกรรม': [
    'ห้ามแผลโดนน้ำ',
    'นำฟิล์มเอกซเรย์เดิมมาด้วย',
  ],
  'ห้องตรวจกระดูก': [
    'นำฟิล์มเอกซเรย์เดิมมาด้วย',
    'ใส่เฝือก/อุปกรณ์พยุงมาตามเดิม',
    'หากปวดบวมมากขึ้นให้มาก่อนนัด',
  ],
  'ห้องทำแผล': [
    'ห้ามแผลโดนน้ำ',
    'มาตัดไหมตามวันนัด',
  ],
};

/// ข้อความหมายเหตุสำเร็จรูปให้ค้นหาและเลือกใช้ (ข้อมูลตัวอย่าง)
const List<String> _apptNotePhrases = [
  'ติดตามผลเลือดที่ส่งจากห้องฉุกเฉิน',
  'ติดตามผลเอกซเรย์ / CT',
  'ติดตามผลเพาะเชื้อ',
  'ประเมินอาการหลังให้ยา',
  'ทบทวนยาและปรับขนาดยา',
  'ยาเดิมเพียงพอถึงวันนัด',
  'ให้ญาติมาด้วยในวันนัด',
  'ผู้ป่วยติดต่อยาก โทรยืนยันนัดก่อน 1 วัน',
  'หากอาการแย่ลงให้มาห้องฉุกเฉินได้ทันที',
  'นัดพร้อมผลตรวจจากโรงพยาบาลอื่น',
];

/// จุดติดต่อเมื่อมาตามนัด (ข้อมูลตัวอย่าง)
const List<String> _apptContacts = [
  'ห้องบัตร (เวชระเบียน)',
  'จุดคัดกรอง OPD',
  'จุดซักประวัติหน้าห้องตรวจ',
  'เคาน์เตอร์คลินิกพิเศษ',
  'ห้องเจาะเลือด / Lab',
  'ห้องเอกซเรย์',
  'ห้องฉุกเฉิน (ER)',
];

const List<String> _apptReasons = [
  'ติดตามอาการหลังออกจากห้องฉุกเฉิน',
  'ฟังผลตรวจทางห้องปฏิบัติการ',
  'ฟังผลเอกซเรย์ / CT',
  'ตัดไหม / ทำแผล',
  'ติดตามการรักษาโรคเรื้อรัง',
  'ตรวจคลื่นสะท้อนหัวใจด้วยการใส่สายตรวจผ่านหลอดอาหาร (TEE)',
];

const List<String> _thMon = [
  'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', //
  'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
];

/// วันที่แบบไทย พ.ศ. เช่น "1 ต.ค. 2569"
String _apptDate(DateTime d) =>
    '${d.day} ${_thMon[d.month - 1]} ${d.year + 543}';

String _apptHm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// วันที่พร้อมวันในสัปดาห์ เช่น "อ. 1 ธ.ค. 2569"
String _apptDateW(DateTime d) =>
    '${_thDayShort[d.weekday - 1]} ${_apptDate(d)}';

/// วันนั้นนัดไม่ได้เพราะอะไร (null = นัดได้)
/// วันหยุดราชการ · เสาร์อาทิตย์ (OPD ปิด ยกเว้นนัดกลับห้องฉุกเฉิน) · วันที่คลินิกไม่เปิด
String? _apptDayIssue(DateTime d, {String? clinic, String? dept}) {
  final day = _dayOnly(d);
  if (_apptHolidays[day] case final h?) return 'วันหยุดราชการ ($h)';
  // นัดกลับห้องฉุกเฉิน: ER เปิดทุกวัน (ไม่ติดเสาร์อาทิตย์)
  final erOnly = dept == 'เวชศาสตร์ฉุกเฉิน';
  if (erOnly) return null;
  if (day.weekday >= 6) return 'วัน${_thDayFull[day.weekday - 1]} OPD ปิด';
  if (_apptClinicDays[clinic] case final days?
      when !days.contains(day.weekday)) {
    final open = [for (final w in days.toList()..sort()) _thDayFull[w - 1]];
    return '$clinic เปิดเฉพาะวัน${open.join(' และ ')}';
  }
  return null;
}

/// วันแรกที่นัดได้ตั้งแต่ [d] (เลื่อนไปข้างหน้าไม่เกิน 14 วัน)
DateTime _apptNextOpen(DateTime d, {String? clinic, String? dept}) {
  var day = _dayOnly(d);
  for (var i = 0; i < 14; i++) {
    if (_apptDayIssue(day, clinic: clinic, dept: dept) == null) return day;
    day = day.add(const Duration(days: 1));
  }
  return _dayOnly(d);
}

/// ตัวอย่างนัดของผู้ป่วย: นัดที่ผ่านมาแล้ว 1 รายการทุกคน
/// นัดที่จะถึงมีเฉพาะบางเคส (HN เลขท้ายคี่) ให้เห็นทั้งกรณีมีนัดและยังไม่มีนัด
List<_Appt> _apptSeed(String hn) {
  // ผู้ป่วยใหม่ยังไม่มีนัด
  if (erCaseOf(hn).blank) return [];
  final today = _dayOnly(DateTime.now());
  const copd = 'คลินิกปอดอุดกั้นเรื้อรัง (COPD)';
  final hasNext =
      (int.tryParse(hn.isEmpty ? '' : hn[hn.length - 1]) ?? 1).isOdd;
  return [
    if (hasNext)
      _Appt(
        clinic: copd,
        date: _apptNextOpen(today.add(const Duration(days: 7)), clinic: copd),
        start: '13:00',
        end: '13:30',
        dept: 'อายุรกรรม',
        room: 'ห้องตรวจอายุรกรรม 2',
        doctor: 'น.ส.รัตนาพร สีทน',
        reason: 'ติดตามอาการหลังออกจากห้องฉุกเฉิน',
        madeBy: 'น.ส.รัตนาพร สีทน',
        madeOn: today,
        contact: 'จุดซักประวัติหน้าห้องตรวจ',
        prep: const ['นำยาพ่นและยาเดิมที่ใช้อยู่มาด้วย'],
      ),
    _Appt(
      clinic: 'คลินิกความดันโลหิตสูง',
      date: today.subtract(const Duration(days: 42)),
      start: '09:00',
      end: '09:30',
      dept: 'อายุรกรรม',
      room: 'ห้องตรวจอายุรกรรม 1',
      doctor: 'นพ. ธีรภัทร อ.',
      reason: 'ติดตามการรักษาโรคเรื้อรัง',
      madeBy: 'นพ. ธีรภัทร อ.',
      madeOn: today.subtract(const Duration(days: 90)),
      note: 'ปรับยาความดันเพิ่ม',
      prep: const ['นำยาเดิมที่ทานอยู่มาด้วย'],
    ),
  ];
}

extension _FeaturesPatientAppointmentsPart on _ErFlowHomeWidgetState {
  List<_Appt> _apptsOf(String hn) =>
      _apptStore.putIfAbsent(hn, () => _apptSeed(hn));

  /// แท็บนัดหมาย (แผงซ้าย แสดงผลอย่างเดียว): หน้าข้อมูลแบบ EMR
  /// นัดที่จะถึง (การ์ดเต็ม) → ประวัติการนัด → ปฏิทินเดือน (จุด = มีนัด)
  /// ระหว่างกรอกฟอร์มนัด (แผงขวา) = ปฏิทินขึ้นบนสุด แตะวันเพื่อเลือกวันนัดได้
  Widget _apptTabBody() {
    final hn = _caseP().hn;
    final all = _apptsOf(hn);
    final today = _dayOnly(DateTime.now());
    final draft = _apptEditing ? _apptDraft : null;
    final upcoming = [
      for (final a in all)
        if (!_dayOnly(a.date).isBefore(today) && a != draft?.editing) a
    ]..sort((a, b) {
        final c = a.date.compareTo(b.date);
        return c != 0 ? c : a.start.compareTo(b.start);
      });
    final past = [
      for (final a in all)
        if (_dayOnly(a.date).isBefore(today)) a
    ]..sort((a, b) => b.date.compareTo(a.date));

    String or(String v) => v.trim().isEmpty ? '-' : v;
    String until(DateTime d) {
      final n = _dayOnly(d).difference(today).inDays;
      return n == 0 ? 'วันนี้' : 'อีก $n วัน';
    }

    final cards = <(String, List<(String, String, bool)>)>[
      for (final a in upcoming)
        (
          a.clinic,
          [
            ('วันนัด', '${_apptDateW(a.date)}  (${until(a.date)})', false),
            (
              'เวลา',
              a.end.isEmpty ? '${a.start} น.' : '${a.start} - ${a.end} น.',
              false
            ),
            ('แพทย์', or(a.doctor), false),
            ('แผนก', or(a.dept), false),
            ('ห้องตรวจ', or(a.room), false),
            ('เหตุที่นัด', or(a.reason), false),
            if (a.contact.isNotEmpty) ('ติดต่อที่', a.contact, false),
            if (a.note.isNotEmpty) ('หมายเหตุ', a.note, false),
            if (a.prep.isNotEmpty)
              (
                'ปฏิบัติตัวก่อนพบแพทย์',
                [for (final (i, x) in a.prep.indexed) '${i + 1}. $x']
                    .join('\n'),
                false
              ),
            ('ผู้ทำนัด', '${or(a.madeBy)} เมื่อ ${_apptDate(a.madeOn)}', false),
          ]
        ),
    ];
    final last = all.isEmpty
        ? null
        : (all.toList()..sort((a, b) => b.madeOn.compareTo(a.madeOn))).first;

    // หัวข้อส่วน + คำต่อท้ายจาง (เช่น จำนวน)
    Widget title(String t, [String tail = '']) => Padding(
          padding: const EdgeInsets.fromLTRB(4.0, 6.0, 4.0, 10.0),
          child: Text.rich(TextSpan(children: [
            TextSpan(
                text: t,
                style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
            if (tail.isNotEmpty)
              TextSpan(
                  text: '  $tail',
                  style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
          ])),
        );

    // ประวัติการนัด: การ์ดเดียว แถวละนัด (วันที่ · คลินิก · เหตุที่นัด · หมายเหตุ)
    // มือถือ: ไม่มีการ์ดครอบ · วันที่บนสุด แล้วคลินิก/รายละเอียดเต็มกว้าง (สองคอลัมน์เบียดจนตัดบรรทัด)
    // มือถือ: การ์ดขาวไม่มีเส้นขอบ บนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15 "FFFFFF as surface")
    Widget history() => Container(
          padding: _ptPhone
              ? const EdgeInsets.symmetric(horizontal: 16.0)
              : EdgeInsets.zero,
          decoration: _ptPhone
              ? BoxDecoration(
                  color: _panel, borderRadius: BorderRadius.circular(16.0))
              : BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(16.0),
                  border:
                      Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, a) in past.indexed)
              Container(
                padding: _ptPhone
                    ? const EdgeInsets.symmetric(vertical: 12.0)
                    : const EdgeInsets.fromLTRB(20.0, 12.0, 16.0, 12.0),
                decoration: BoxDecoration(
                  border: i == 0
                      ? null
                      : const Border(top: BorderSide(color: _line, width: 0.5)),
                ),
                child: Flex(
                    direction: _ptPhone ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: _ptPhone ? null : 150.0,
                        child: Text(_apptDateW(a.date),
                            style: _num(_ptPhone ? 13.0 : 14.0,
                                color: _ink2, weight: FontWeight.w600)),
                      ),
                      if (_ptPhone) const SizedBox(height: 4.0),
                      Flexible(
                        flex: _ptPhone ? 0 : 1,
                        fit: _ptPhone ? FlexFit.loose : FlexFit.tight,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.clinic,
                                  style: _t(_ptPhone ? 15.0 : 14.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w600)),
                              const SizedBox(height: 2.0),
                              Text(
                                  [
                                    a.reason,
                                    if (a.doctor.isNotEmpty) a.doctor,
                                  ].join('  '),
                                  style: _t(13.0,
                                      color: _ink3, weight: FontWeight.w500)),
                              if (a.note.isNotEmpty)
                                Text('หมายเหตุ: ${a.note}',
                                    style: _t(13.0,
                                        color: _ink3, weight: FontWeight.w500)),
                            ]),
                      ),
                    ]),
              ),
          ]),
        );

    if (draft != null) {
      // โหมดเลือกวัน: ปฏิทินบนสุด วันที่เลือก = วันนัดในฟอร์ม
      final sel = draft.date == null ? null : _dayOnly(draft.date!);
      final month =
          _apptMonth[hn] ?? DateTime((sel ?? today).year, (sel ?? today).month);
      final issue = sel == null
          ? null
          : _apptDayIssue(sel, clinic: draft.clinic, dept: draft.dept);
      return _clyInfoPage(
        'นัดหมาย',
        'แตะวันบนปฏิทินเพื่อเลือกวันนัด',
        'personal',
        cards,
        empty: false,
        by: last == null ? '-' : or(last.madeBy),
        at: last == null ? '' : _apptDate(last.madeOn),
        lead: [
          _apptCalendar(hn, all, month, sel, today, pick: draft),
          Padding(
            padding: const EdgeInsets.fromLTRB(4.0, 10.0, 4.0, 14.0),
            child: sel == null
                ? Text('ยังไม่ได้เลือกวันนัด',
                    style: _t(13.0, color: _ink3, weight: FontWeight.w500))
                : Text.rich(TextSpan(children: [
                    TextSpan(
                        text: 'วันนัด ${_apptDateW(sel)}',
                        style: _t(14.0,
                            color: _inkTitle, weight: FontWeight.w700)),
                    TextSpan(
                        text: '  ${until(sel)}',
                        style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
                    if (issue != null)
                      TextSpan(
                          text: '\n$issue',
                          style:
                              _t(13.0, color: _red, weight: FontWeight.w600)),
                  ])),
          ),
          if (upcoming.isNotEmpty)
            title('นัดที่มีอยู่', '${upcoming.length} รายการ'),
        ],
        extra: [
          if (past.isNotEmpty) ...[
            const SizedBox(height: 4.0),
            title('ประวัติการนัด', '${past.length} รายการ'),
            history(),
          ],
        ],
      );
    }

    final day = _apptDay[hn];
    final month = _apptMonth[hn] ??
        DateTime((upcoming.firstOrNull?.date ?? today).year,
            (upcoming.firstOrNull?.date ?? today).month);
    final onDay = day == null
        ? const <_Appt>[]
        : ([
            for (final a in all)
              if (_dayOnly(a.date) == day) a
          ]..sort((a, b) => a.start.compareTo(b.start)));
    final none = _apptNone[hn];
    // แท็บใต้หัวหน้า (แบบหน้า Lab / คำสั่งแพทย์): นัดที่จะถึง | ประวัติการนัด | ปฏิทิน
    final tabNames = [
      upcoming.isEmpty ? 'นัดที่จะถึง' : 'นัดที่จะถึง ${upcoming.length}',
      past.isEmpty ? 'ประวัติการนัด' : 'ประวัติการนัด ${past.length}',
      'ปฏิทิน',
    ];
    final tab = (_apptLeftTab[hn] ?? 0).clamp(0, tabNames.length - 1);
    Widget tabItem(int i) {
      final on = i == tab;
      // มือถือ: แท็บแบบ CC/HPI (ชื่อ 15 เข้ม/เทา · เส้นกรมท่า 2.5 เต็มกว้างแท็บ · สูง 48)
      if (_ptPhone) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            setState(() => _apptLeftTab[hn] = i);
          },
          child: SizedBox(
            height: 48.0,
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(tabNames[i],
                  maxLines: 1,
                  style: _t(15.0,
                      color: on ? _inkTitle : _ink3,
                      weight: on ? FontWeight.w700 : FontWeight.w500)),
              const SizedBox(height: 12.0),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 2.5,
                color: on ? _blue : Colors.transparent,
              ),
            ]),
          ),
        );
      }
      return _Press(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            setState(() => _apptLeftTab[hn] = i);
          },
          child: IntrinsicWidth(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 9.0),
                    child: Text(tabNames[i],
                        style: _t(14.0,
                            color: on ? _blue : _ink2,
                            weight: on ? FontWeight.w600 : FontWeight.w500)),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: 3.0,
                    decoration: BoxDecoration(
                      color: on ? _blue : Colors.transparent,
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3.0)),
                    ),
                  ),
                ]),
          ),
        ),
      );
    }

    // มือถือ: เต็มกว้างแบ่งเท่ากัน (ผู้ใช้ 2026-12-14 ทำ นัดหมาย ต่อ)
    final tabs = _ptPhone
        ? Transform.translate(
            offset: const Offset(-16.0, 0.0),
            child: SizedBox(
              width: MediaQuery.sizeOf(context).width,
              child: Row(children: [
                for (var i = 0; i < tabNames.length; i++)
                  Expanded(child: tabItem(i)),
              ]),
            ),
          )
        : Transform.translate(
            offset: const Offset(-12.0, 0.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (var i = 0; i < tabNames.length; i++) tabItem(i),
              ]),
            ),
          );

    // มือถือ: ข้อมูลไม่มาก = รวมทุกส่วนในหน้าเดียว ไม่มีแท็บ (ผู้ใช้ 2026-12-14 "รวบ tab ในหน้าเดียวได้")
    // นัดที่จะถึง → ประวัติการนัด → ปฏิทิน
    Widget sec(String t, [String tail = '']) => Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: Row(children: [
            Expanded(
                child: Text(t,
                    style:
                        _t(17.0, color: _inkTitle, weight: FontWeight.w700))),
            if (tail.isNotEmpty)
              Text(tail,
                  style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
          ]),
        );
    final List<Widget>? phoneBody = !_ptPhone
        ? null
        : [
            sec('นัดที่จะถึง',
                upcoming.isEmpty ? '' : '${upcoming.length} นัด'),
            for (final a in upcoming) ...[
              _apptCard(a, until(a.date)),
              const SizedBox(height: 12.0),
            ],
            if (upcoming.isEmpty) ...[
              _apptNoneCard(none),
              const SizedBox(height: 12.0),
            ],
            const SizedBox(height: 12.0),
            sec('ประวัติการนัด', past.isEmpty ? '' : '${past.length} นัด'),
            if (past.isEmpty)
              Text('ยังไม่มีประวัติการนัด',
                  style: _t(14.0, color: _ink3, weight: FontWeight.w500))
            else
              history(),
            const SizedBox(height: 24.0),
            sec('ปฏิทิน'),
            _apptCalendar(hn, all, month, day, today),
            if (day != null) ...[
              const SizedBox(height: 12.0),
              if (onDay.isEmpty)
                _apptNoneCard(null, text: '${_apptDateW(day)} ไม่มีนัด')
              else
                for (final a in onDay) ...[
                  _apptCard(
                      a,
                      _dayOnly(a.date).isBefore(today)
                          ? 'ผ่านมาแล้ว'
                          : until(a.date)),
                  const SizedBox(height: 12.0),
                ],
            ],
          ];
    final List<Widget> body = phoneBody ??
        switch (tab) {
          // นัดที่จะถึง: การ์ดละนัด (แบบการ์ดใบรับรองแพทย์) · ไม่มีนัด = บอกเหตุผล/ยังไม่มี
          0 => [
              for (final a in upcoming) ...[
                _apptCard(a, until(a.date)),
                const SizedBox(height: 12.0),
              ],
              if (upcoming.isEmpty) _apptNoneCard(none),
            ],
          1 => past.isEmpty
              ? [_apptNoneCard(null, text: 'ยังไม่มีประวัติการนัด')]
              : [history()],
          _ => [
              _apptCalendar(hn, all, month, day, today),
              // วันที่แตะบนปฏิทิน: การ์ดนัดของวันนั้น
              if (day != null) ...[
                const SizedBox(height: 12.0),
                if (onDay.isEmpty)
                  _apptNoneCard(null, text: '${_apptDateW(day)} ไม่มีนัด')
                else
                  for (final a in onDay) ...[
                    _apptCard(
                        a,
                        _dayOnly(a.date).isBefore(today)
                            ? 'ผ่านมาแล้ว'
                            : until(a.date)),
                    const SizedBox(height: 12.0),
                  ],
              ],
            ],
        };
    return _clyInfoPage(
      'นัดหมาย',
      // คำอธิบายหน้า = หน้านี้มีอะไร (คงที่) ไม่ใช่วิธีใช้
      'นัดติดตามของผู้ป่วยรายนี้',
      'personal',
      const [],
      empty: all.isEmpty && none == null,
      emptyTitle: 'ยังไม่มีนัดหมาย',
      emptySub: 'ลงนัดได้ที่เมนู "จำหน่าย" ทางขวา\nนัดทั้งหมดจะแสดงที่นี่',
      by: last == null ? '-' : or(last.madeBy),
      at: last == null ? '' : _apptDate(last.madeOn),
      below: _ptPhone ? null : tabs,
      lead: body,
    );
  }

  /// มือถือ: บัตรนัด (ผู้ใช้ 2026-12-14 "ไม่เลิศ ไม่ creative")
  /// บน = แผ่นปฏิทินฉีกกรมท่า (เดือน · วันที่ตัวใหญ่ · วัน) คู่กับคลินิก เวลา ห้อง + นับถอยหลัง
  /// รอยปรุตั๋ว (รอยบากสองข้าง + เส้นประ) · ล่าง = แถวไอคอน แพทย์ เหตุที่นัด ติดต่อที่ · เตรียมตัวเป็นเช็กลิสต์
  Widget _apptTicket(_Appt a, String badge) {
    final d = a.date;
    final time = a.end.isEmpty ? '${a.start} น.' : '${a.start}–${a.end} น.';
    Widget info(IconData ic, String k, String v) => Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 32.0,
              height: 32.0,
              decoration:
                  const BoxDecoration(color: _panel, shape: BoxShape.circle),
              child: Icon(ic, size: 18.0, color: _blue),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k,
                        style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
                    Text(v,
                        style: _t(15.0,
                            color: _inkTitle,
                            weight: FontWeight.w500,
                            height: 1.35)),
                  ]),
            ),
          ]),
        );
    const notch = 12.0;
    return Container(
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000A2E),
              blurRadius: 16.0,
              offset: Offset(0.0, 4.0)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // ส่วนบน: แผ่นปฏิทิน + คลินิก
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 76.0,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(14.0),
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              ),
              child: Column(children: [
                Container(
                  width: double.infinity,
                  color: _blue,
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  alignment: Alignment.center,
                  child: Text('${_thMon[d.month - 1]} ${(d.year + 543) % 100}',
                      style: _t(12.5,
                          color: Colors.white, weight: FontWeight.w500)),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2.0),
                  child: Text('${d.day}',
                      style: _num(32.0,
                          color: _inkTitle, weight: FontWeight.w700)),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6.0),
                  child: Text(_thDayFull[d.weekday - 1],
                      style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
                ),
              ]),
            ),
            const SizedBox(width: 14.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10.0, vertical: 3.0),
                      decoration: BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      child: Text(badge,
                          style:
                              _t(12.5, color: _blue, weight: FontWeight.w500)),
                    ),
                    const SizedBox(height: 6.0),
                    Text(a.clinic,
                        style: _t(17.0,
                            color: _inkTitle,
                            weight: FontWeight.w700,
                            height: 1.3)),
                    const SizedBox(height: 4.0),
                    Row(children: [
                      const Icon(Icons.schedule_rounded,
                          size: 15.0, color: _ink3),
                      const SizedBox(width: 4.0),
                      Text(time,
                          style:
                              _t(13.5, color: _ink2, weight: FontWeight.w500)),
                    ]),
                    if (a.dept.isNotEmpty || a.room.isNotEmpty)
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2.0),
                              child: Icon(Icons.location_on_outlined,
                                  size: 15.0, color: _ink3),
                            ),
                            const SizedBox(width: 4.0),
                            Expanded(
                              child: Text(
                                  [a.dept, a.room]
                                      .where((x) => x.isNotEmpty)
                                      .join('  '),
                                  style: _t(13.5,
                                      color: _ink2, weight: FontWeight.w500)),
                            ),
                          ]),
                  ]),
            ),
          ]),
        ),
        // รอยปรุตั๋ว: รอยบากครึ่งวงกลมสองข้าง + เส้นประ
        SizedBox(
          height: notch * 2,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: notch + 6.0,
              right: notch + 6.0,
              top: notch - 0.5,
              child: Row(children: [
                for (var i = 0; i < 40; i++)
                  Expanded(
                    child: Container(
                      height: 1.0,
                      margin: const EdgeInsets.symmetric(horizontal: 2.0),
                      color: const Color(0xFFC9CFDA),
                    ),
                  ),
              ]),
            ),
            for (final left in [true, false])
              Positioned(
                left: left ? -notch : null,
                right: left ? null : -notch,
                top: 0.0,
                child: Container(
                  width: notch * 2,
                  height: notch * 2,
                  // รอยบาก = สีพื้นหน้า (มือถือ EFF4F8) ให้ดูเป็นรูทะลุ ไม่ใช่วงขาวนูน
                  decoration: BoxDecoration(
                      color: _ptPhone ? _phBg : _panel, shape: BoxShape.circle),
                ),
              ),
          ]),
        ),
        // ส่วนล่าง: รายละเอียด
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 4.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (a.doctor.isNotEmpty)
              info(Icons.person_outline_rounded, 'แพทย์', a.doctor),
            if (a.reason.isNotEmpty)
              info(Icons.assignment_outlined, 'เหตุที่นัด', a.reason),
            if (a.contact.isNotEmpty)
              info(Icons.where_to_vote_outlined, 'ติดต่อที่', a.contact),
            if (a.note.isNotEmpty)
              info(Icons.sticky_note_2_outlined, 'หมายเหตุ', a.note),
            if (a.prep.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12.0),
                padding: const EdgeInsets.fromLTRB(14.0, 10.0, 14.0, 10.0),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('เตรียมตัวก่อนมา',
                          style:
                              _t(12.5, color: _ink3, weight: FontWeight.w500)),
                      const SizedBox(height: 6.0),
                      for (final x in a.prep)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4.0),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2.0),
                                  child: Icon(Icons.check_circle_rounded,
                                      size: 18.0, color: _blue),
                                ),
                                const SizedBox(width: 8.0),
                                Expanded(
                                  child: Text(x,
                                      style: _t(14.5,
                                          color: _inkTitle,
                                          weight: FontWeight.w500)),
                                ),
                              ]),
                        ),
                    ]),
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text('ทำนัดโดย ${a.madeBy} เมื่อ ${_apptDate(a.madeOn)}',
                  style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
            ),
          ]),
        ),
      ]),
    );
  }

  /// การ์ดนัดหนึ่งรายการ (แบบการ์ดใบรับรองแพทย์): หัว = คลินิก + สถานที่ · มุมขวา = อีกกี่วัน
  /// บรรทัดเด่น = วันเวลานัด · แถวข้อมูล ชื่อซ้าย 130 ค่าขวา · การเตรียมตัวเป็นข้อ · ท้าย = ผู้ทำนัด
  Widget _apptCard(_Appt a, String badge) {
    if (_ptPhone) return _apptTicket(a, badge);
    var narrow = false;
    Widget kv(String k, Widget v) {
      final label =
          Text(k, style: _t(13.0, color: _ink2, weight: FontWeight.w500));
      return Padding(
        padding: EdgeInsets.symmetric(vertical: narrow ? 4.0 : 5.0),
        child: narrow
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [label, const SizedBox(height: 1.0), v])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 130.0, child: label),
                Expanded(child: v),
              ]),
      );
    }

    Widget val(String t) => Text(t,
        style:
            _t(14.0, color: _inkTitle, height: 1.4, weight: FontWeight.w600));
    final place = [
      if (a.dept.isNotEmpty) 'แผนก${a.dept}',
      if (a.room.isNotEmpty) a.room,
    ].join('  ');
    return LayoutBuilder(builder: (context, box) {
      narrow = box.maxWidth < 440.0;
      return Container(
        padding: const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 14.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.clinic,
                        style: _t(16.0,
                            color: _inkTitle, weight: FontWeight.w700)),
                    if (place.isNotEmpty) ...[
                      const SizedBox(height: 2.0),
                      Text(place,
                          style:
                              _t(13.0, color: _ink3, weight: FontWeight.w500)),
                    ],
                  ]),
            ),
            const SizedBox(width: 12.0),
            // อีกกี่วัน = สิ่งที่ถามบ่อยที่สุด เด่นมุมขวา (แบบจำนวนวันพักในใบรับรอง)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
              decoration: BoxDecoration(
                color: _blue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Text(badge,
                  style: _t(13.0, color: _blue, weight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 12.0),
          // วันเวลานัด: ตัวใหญ่ อ่านได้ในแวบเดียว
          Row(children: [
            const Icon(Icons.event_rounded, size: 20.0, color: _blue),
            const SizedBox(width: 8.0),
            Expanded(
              child: Text(
                  '${_apptDateW(a.date)}  '
                  '${a.end.isEmpty ? a.start : '${a.start}–${a.end}'} น.',
                  style: _num(17.0, color: _inkTitle, weight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 10.0),
          const Divider(height: 1.0, thickness: 0.5, color: Color(0xFFE8EAED)),
          const SizedBox(height: 6.0),
          if (a.doctor.isNotEmpty) kv('แพทย์', val(a.doctor)),
          kv('เหตุที่นัด', val(a.reason.isEmpty ? '-' : a.reason)),
          if (a.contact.isNotEmpty) kv('ติดต่อที่', val(a.contact)),
          if (a.prep.isNotEmpty)
            kv(
                'เตรียมตัว',
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final x in a.prep)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2.0),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 7.0, right: 8.0),
                              child: Container(
                                  width: 5.0,
                                  height: 5.0,
                                  decoration: const BoxDecoration(
                                      color: _ink2, shape: BoxShape.circle)),
                            ),
                            Expanded(child: val(x)),
                          ]),
                    ),
                ])),
          if (a.note.isNotEmpty) kv('หมายเหตุ', val(a.note)),
          const SizedBox(height: 6.0),
          Text(
              'ทำนัดโดย ${a.madeBy.isEmpty ? '-' : a.madeBy} '
              'เมื่อ ${_apptDate(a.madeOn)}',
              style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
        ]),
      );
    });
  }

  /// การ์ดข้อความเดียว (ไม่มีนัด / ไม่มีการนัดติดตาม + เหตุผล)
  Widget _apptNoneCard(String? reason, {String? text}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 16.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              text ??
                  (reason == null ? 'ไม่มีนัดที่จะถึง' : 'ไม่มีการนัดติดตาม'),
              style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
          if (reason != null) ...[
            const SizedBox(height: 4.0),
            Text('เหตุผล: $reason',
                style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
          ],
        ]),
      );

  /// ปฏิทินเดือน (แบบ Google Calendar): เลื่อนเดือน · วันนี้ = วงขอบ · วันที่เลือก = วงทึบ
  /// วันที่มีนัด = จุดใต้เลข (ที่จะถึง น้ำเงิน · ผ่านแล้ว เทา) · วันหยุดราชการ = เลขแดง
  /// [pick] = ฟอร์มนัดที่กำลังกรอก: แตะวัน = ตั้งวันนัด (วันที่ผ่านมาแล้วแตะไม่ได้)
  Widget _apptCalendar(
      String hn, List<_Appt> all, DateTime month, DateTime? day, DateTime today,
      {_ApptDraft? pick}) {
    const months = [
      'มกราคม',
      'กุมภาพันธ์',
      'มีนาคม',
      'เมษายน',
      'พฤษภาคม',
      'มิถุนายน',
      'กรกฎาคม',
      'สิงหาคม',
      'กันยายน',
      'ตุลาคม',
      'พฤศจิกายน',
      'ธันวาคม',
    ];
    const wd = ['อา', 'จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส'];
    final has = <DateTime, int>{};
    for (final a in all) {
      if (a == pick?.editing) continue;
      final d = _dayOnly(a.date);
      has[d] = (has[d] ?? 0) + 1;
    }
    final first = DateTime(month.year, month.month);
    final lead = first.weekday % 7; // อาทิตย์ = 0
    final n = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((lead + n) / 7).ceil();
    void goMonth(int k) {
      HapticFeedback.selectionClick();
      setState(() => _apptMonth[hn] = DateTime(month.year, month.month + k));
    }

    Widget navBtn(IconData icon, VoidCallback onTap, String tip) => IconButton(
          onPressed: onTap,
          tooltip: tip,
          icon: Icon(icon, size: 22.0, color: _ink2),
        );

    Widget cell(int i) {
      final dn = i - lead + 1;
      if (dn < 1 || dn > n) return const SizedBox(height: 44.0);
      final d = DateTime(month.year, month.month, dn);
      final isSel = d == day;
      final isToday = d == today;
      final cnt = has[d] ?? 0;
      final pastDay = d.isBefore(today);
      final holiday = _apptHolidays.containsKey(d);
      // โหมดเลือกวัน: วันที่นัดไม่ได้ (วันหยุด เสาร์อาทิตย์ คลินิกปิด) = เลขจาง
      final closed = pick != null &&
          _apptDayIssue(d, clinic: pick.clinic, dept: pick.dept) != null;
      final canTap = pick == null || !pastDay;
      final numStyle = _num(14.0,
          color: isSel
              ? Colors.white
              : (cnt > 0
                  ? _blue
                  : (holiday
                      ? _red.withValues(alpha: 0.8)
                      : (pastDay || closed ? _ink3 : _inkTitle))),
          weight:
              cnt > 0 || isSel || isToday ? FontWeight.w700 : FontWeight.w500);
      return Tooltip(
        message: _apptHolidays[d] ?? '',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: !canTap
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (pick != null) {
                      pick
                        ..date = d
                        ..quick = null
                        ..shiftNote = null;
                    } else {
                      // แตะวันเดิมซ้ำ = เลิกเลือก
                      if (_apptDay[hn] == d) {
                        _apptDay.remove(hn);
                      } else {
                        _apptDay[hn] = d;
                      }
                    }
                  });
                },
          child: SizedBox(
            height: 44.0,
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 32.0,
                height: 32.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  // วันที่มีนัด = วงฟ้าจาง (มือถือเดิมวงขาวบนพื้นเทา · การ์ดขาวแล้ว 2026-12-15)
                  color: isSel
                      ? _blue
                      : (cnt > 0 ? _blue.withValues(alpha: 0.08) : null),
                  shape: BoxShape.circle,
                  border: isToday && !isSel
                      ? Border.all(color: _blue, width: 1.5)
                      : null,
                ),
                child: Text('$dn', style: numStyle),
              ),
              const SizedBox(height: 3.0),
              // จุดนัด (สูงสุด 3)
              SizedBox(
                height: 5.0,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var k = 0; k < cnt.clamp(0, 3); k++)
                    Container(
                      width: 5.0,
                      height: 5.0,
                      margin: const EdgeInsets.symmetric(horizontal: 1.0),
                      decoration: BoxDecoration(
                          color: pastDay ? _ink3 : _blue,
                          shape: BoxShape.circle),
                    ),
                ]),
              ),
            ]),
          ),
        ),
      );
    }

    final thisMonth = month.year == today.year && month.month == today.month;
    // มือถือ: พื้น surface ไม่มีขอบ (ผู้ใช้ 2026-12-14 "ใส่สี surface")
    // surface = ขาวบนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15 "FFFFFF as surface")
    return Container(
      padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 12.0),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16.0),
        border: _ptPhone
            ? null
            : Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const SizedBox(width: 8.0),
          Expanded(
            child: Text('${months[month.month - 1]} ${month.year + 543}',
                style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
          ),
          if (!thisMonth)
            TextButton(
              onPressed: () => setState(
                  () => _apptMonth[hn] = DateTime(today.year, today.month)),
              child: Text('เดือนนี้',
                  style: _t(14.0, color: _blue, weight: FontWeight.w600)),
            ),
          navBtn(Icons.chevron_left_rounded, () => goMonth(-1), 'เดือนก่อน'),
          navBtn(Icons.chevron_right_rounded, () => goMonth(1), 'เดือนถัดไป'),
        ]),
        const SizedBox(height: 4.0),
        Row(children: [
          for (final (i, w) in wd.indexed)
            Expanded(
              child: Center(
                child: Text(w,
                    style: _t(12.5,
                        color: i == 0 ? _red.withValues(alpha: 0.8) : _ink3,
                        weight: FontWeight.w600)),
              ),
            ),
        ]),
        const SizedBox(height: 4.0),
        for (var r = 0; r < rows; r++)
          Row(children: [
            for (var c = 0; c < 7; c++) Expanded(child: cell(r * 7 + c)),
          ]),
      ]),
    );
  }

  // ------------------------------------------------ หน้านัดหมายในแผง workflow (ขั้นจำหน่าย)

  /// อยู่ในฟอร์มนัดของผู้ป่วยนี้ (หัวแผงเป็น breadcrumb · footer = ยกเลิก | บันทึก)
  bool get _apptEditing => _apptDraft?.hn == _caseP().hn;

  /// หน้านัดหมาย (เมนูย่อย จำหน่าย › นัดหมาย) ภาษาเดียวกับการ์ดอื่นในแผงขวา (Doctor Note / อุบัติเหตุ):
  /// การ์ดหัวข้อ ชื่อ คำอธิบาย ภาพมุมขวา · แผ่นปุ่ม เพิ่มนัด | ไม่ต้องนัด · นัดที่ลงแล้วเป็นแถวเหรียญ
  /// แตะแถว = แก้นัด · ปุ่มขวา = ลบ (ยืนยันก่อน) · กำลังลง/แก้นัด = ฟอร์มนัด
  Widget _apptWfPage() {
    // ยังไม่มีนัดและยังไม่เลือกไม่ต้องนัด = ฟอร์มอยู่ในหน้านี้เลย (ไม่ต้องกดเพิ่มนัดก่อน)
    if (_apptInline) {
      _apptInlineDraft();
      return _apptForm(inline: true, only: 0);
    }
    if (_apptEditing) return _apptForm();
    final hn = _caseP().hn;
    final today = _dayOnly(DateTime.now());
    final next = [
      for (final a in _apptsOf(hn))
        if (!_dayOnly(a.date).isBefore(today)) a
    ]..sort((a, b) {
        final c = a.date.compareTo(b.date);
        return c != 0 ? c : a.start.compareTo(b.start);
      });
    final none = _apptNone[hn];
    final pickNone = _apptPickNone;

    Widget del(String tip, Future<void> Function() onTap) => IconButton(
          onPressed: onTap,
          tooltip: tip,
          iconSize: 20.0,
          constraints: const BoxConstraints(minWidth: 40.0, minHeight: 40.0),
          icon: const Icon(Icons.delete_outline_rounded, color: _ink3),
        );

    return _dxCard(
      'นัดติดตาม',
      'นัดผู้ป่วยกลับมาตรวจหลังออกจากห้องฉุกเฉิน',
      _apptArt('assets/images/er_os_calendar.png'),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // มีนัดแล้ว = เพิ่มนัดอีกอัน (ไม่ต้องนัดไม่มีที่นี่: ยังไม่มีนัด = ฟอร์มในหน้าพร้อมปุ่มไม่ต้องนัด)
        // เลือกไม่ต้องนัดแล้ว = ไม่มีแผ่นปุ่ม (ลบแถวไม่ต้องนัด = กลับเป็นฟอร์มนัดในหน้า)
        if (next.isNotEmpty)
          _dxTiles([
            (Icons.add_rounded, 'เพิ่มนัด', () => _apptOpen(_ApptDraft(hn))),
          ]),
        // นัดที่ลงแล้ว / เหตุผลที่ไม่มีการนัด: การ์ดซ้อนชุดเดียวกับแถวในฟอร์ม
        if (next.isNotEmpty || none != null)
          _nestCard(
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, a) in next.indexed)
              _gListRow(
                first: i == 0,
                inset: 8.0,
                lead: const _McGIcon(Icons.event_rounded, navy: true),
                title: a.clinic,
                titleLines: 2,
                sub: [
                  '${_apptDateW(a.date)} '
                      '${a.end.isEmpty ? a.start : '${a.start}–${a.end}'} น.',
                  if (a.doctor.isNotEmpty) a.doctor,
                ].join('  '),
                onTap: () => _apptOpen(_ApptDraft.edit(hn, a)),
                trail: del('ลบนัดหมายนี้', () => _apptDelete(a)),
              ),
            // เลือกว่าไม่ต้องนัดแล้ว: เหตุผลเป็นหัวแถว · แตะ = เปลี่ยนเหตุผล
            if (next.isEmpty && none != null)
              _gListRow(
                first: true,
                inset: 8.0,
                lead: const _McGIcon(Icons.event_busy_rounded, navy: true),
                title: none,
                titleLines: 2,
                sub: 'ไม่มีการนัดติดตาม',
                onTap: pickNone,
                trail: del('ลบไม่มีการนัดติดตาม', () async {
                  if (!await _wfTextConfirmDelete('ไม่มีการนัดติดตาม') ||
                      !mounted) {
                    return;
                  }
                  setState(() => _apptNone.remove(hn));
                }),
              ),
          ])),
      ]),
    );
  }

  /// การ์ดแบบ _dxCard (ชื่อ คำอธิบาย ภาพมุมขวา) ที่มีปุ่มในรอยเว้ามุมขวาล่าง
  /// รอยเว้า = ปุ่มสูง 44 + ช่องว่าง 8 · มุมเว้าใน = รัศมีปุ่ม + ช่องว่าง (ร่วมศูนย์กับปุ่ม)
  /// มุมนูนปากรอยเว้า = รัศมีการ์ด 16 · เว้นที่ใต้เนื้อหาเท่าความสูงรอยเว้า
  Widget _apptNotchCard(String title, String sub, Widget art, Widget body,
      String label, VoidCallback onTap) {
    const pillH = 44.0, gap = 8.0;
    final ts = _t(13.5, color: _blue, weight: FontWeight.w600);
    final tw = (TextPainter(
            text: TextSpan(text: label, style: ts),
            textDirection: TextDirection.ltr,
            maxLines: 1)
          ..layout())
        .width;
    final pillW = tw + 40.0;
    final bw = pillW + gap, bh = pillH + gap;
    return LayoutBuilder(builder: (context, box) {
      final showArt = box.maxWidth >= 280.0;
      return Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _ApptNotchPainter(bw, bh))),
        ClipPath(
          clipper: _ApptNotchClip(bw, bh),
          child: Stack(children: [
            if (showArt)
              Positioned(
                  right: -8.0,
                  top: 0.0,
                  width: 150.0,
                  height: 110.0,
                  child: art),
            // ที่ว่างซ้ายรอยเว้า: ภาพเดียวกับมุมขวาบน เทาอ่อนทึบ จมขอบล่าง จางลง
            // (ชุดเดียวกับมุมซ้ายล่างการ์ดประเภทคำสั่งในหน้า One Day)
            Positioned(
              left: 18.0,
              bottom: 6.0,
              width: 76.0,
              height: 44.0,
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                  stops: [0.0, 0.3, 1.0],
                ).createShader(r),
                child: ClipRect(
                  clipper: const _SoClipBelow(0.0),
                  child: Stack(clipBehavior: Clip.none, children: [
                    Positioned(
                      left: 0.0,
                      bottom: -18.0,
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.matrix([
                          0.13, 0.43, 0.04, 0, 102, //
                          0.13, 0.43, 0.04, 0, 102,
                          0.13, 0.43, 0.04, 0, 106,
                          0, 0, 0, 1, 0,
                        ]),
                        child: Image.asset('assets/images/er_os_calendar.png',
                            width: 60.0, height: 60.0),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(8.0, 16.0, 8.0, bh),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text(title,
                          style: _t(17.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 4.0),
                    Padding(
                      padding: EdgeInsets.only(
                          left: 8.0, right: showArt ? 130.0 : 8.0),
                      child: Text(sub,
                          style:
                              _t(12.5, color: _ink3, weight: FontWeight.w500)),
                    ),
                    const SizedBox(height: 16.0),
                    body,
                  ]),
            ),
          ]),
        ),
        // ปุ่มในรอยเว้า: ปุ่มรอง (secondary) พื้นเทาฟ้าอ่อน ตัวกรมท่า แบบปุ่มเพิ่มรายการในหน้า One Day
        Positioned(
          right: 0.0,
          bottom: 0.0,
          width: pillW,
          height: pillH,
          child: _Press(
            child: Material(
              color: const Color(0xFFE2EAF8),
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
                child: Center(child: Text(label, style: ts)),
              ),
            ),
          ),
        ),
      ]);
    });
  }

  /// ภาพมุมขวาของการ์ดนัดหมาย: ไอคอนสี่เหลี่ยมวางพอดีมุม (แบบการ์ดเล่าเหตุการณ์)
  Widget _apptArt(String asset) => Padding(
        padding: const EdgeInsets.fromLTRB(56.0, 14.0, 14.0, 22.0),
        child: Image.asset(asset,
            fit: BoxFit.contain,
            alignment: Alignment.topRight,
            filterQuality: FilterQuality.medium),
      );

  /// หน้าแนะนำของเมนูย่อยนัดหมาย (จำหน่าย › นัดหมาย): โครงเดียวกับหน้าแนะนำของขั้น/เมนูย่อยอุบัติเหตุ
  Widget _apptIntro() => _stepIntroView(
        sign: _waySignHero(
          name: 'นัดหมาย',
          names: const ['นัดหมาย'],
          icons: const [Icons.event_rounded],
          iconPaths: const [null],
          done: [_apptDecided(_caseP().hn)],
          at: 0,
        ),
        mark: Icon(Icons.event_rounded,
            size: 112.0, color: _blue.withValues(alpha: 0.1)),
        // ชื่อหัวข้อตรงกับชื่อการ์ดในฟอร์ม · คำอธิบายสั้นบรรทัดเดียว ภาษาคนหน้างาน
        items: const [
          ('ข้อมูลการนัด', 'เหตุที่นัด คลินิก แพทย์ และวันเวลานัด'),
          ('คำแนะนำผู้ป่วย', 'จุดติดต่อและสิ่งที่ต้องเตรียมมา ไม่บังคับ'),
          ('ไม่มีการนัดติดตาม', 'บอกเหตุผล เช่น อาการหายดี'),
        ],
      );

  /// นัดที่จะถึงของ HN นี้
  bool _apptHasUpcoming(String hn) {
    final today = _dayOnly(DateTime.now());
    return _apptsOf(hn).any((a) => !_dayOnly(a.date).isBefore(today));
  }

  /// หน้านัดหมายแสดงฟอร์มในหน้าเลย: ยังไม่มีนัดที่จะถึง ยังไม่เลือกไม่ต้องนัด และไม่ได้แก้นัดเดิมอยู่
  /// (มีนัดแล้ว = หน้ารายการ + เพิ่มนัดอีกอันเปิดเป็นหน้าย่อย)
  bool get _apptInline {
    final hn = _caseP().hn;
    if (_apptNone.containsKey(hn) || _apptHasUpcoming(hn)) return false;
    final d = _apptDraft;
    return d == null || d.hn != hn || d.editing == null;
  }

  /// ฟอร์มในหน้าของผู้ป่วยนี้ (สร้างเมื่อยังไม่มี)
  _ApptDraft _apptInlineDraft() {
    final hn = _caseP().hn;
    if (_apptDraft?.hn != hn) _apptDraft = _ApptDraft(hn);
    return _apptDraft!;
  }

  /// ฟอร์มนัดมีค่าที่กรอกไว้แล้ว (เลือกไม่ต้องนัดตอนนี้ = ถามก่อนล้าง)
  bool _apptHasInput(_ApptDraft d) =>
      d.reason != null ||
      d.clinic != null ||
      d.doctor != null ||
      d.date != null ||
      d.start != null ||
      d.contact != null ||
      d.prep.text.trim().isNotEmpty ||
      d.note.text.trim().isNotEmpty;

  /// เลือกไม่ต้องนัดติดตาม (เหตุผล) · ฟอร์มที่กรอกค้างไว้ = ยืนยันล้างก่อน
  Future<void> _apptPickNone() async {
    final hn = _caseP().hn;
    final v = await _listSheet('เหตุผลที่ไม่มีการนัดติดตาม', _apptNoneReasons,
        current: _apptNone[hn]);
    if (v == null || !mounted) return;
    final d = _apptDraft;
    if (d != null && d.hn == hn && d.editing == null && _apptHasInput(d)) {
      final ok = await _askDelete(
          'ล้างนัดที่กรอกไว้?',
          'เลือกไม่มีการนัดติดตามแล้ว ข้อมูลนัดที่กรอกไว้จะหายไป',
          'ล้างข้อมูล');
      if (ok != true || !mounted) return;
    }
    setState(() {
      _apptNone[hn] = v;
      if (_apptDraft?.hn == hn && _apptDraft?.editing == null) _apptClose();
    });
  }

  /// ตัดสินใจเรื่องนัดแล้ว: มีนัดที่จะถึง หรือเลือกว่าไม่ต้องนัด (ใช้กับ ✓ บน stepper)
  bool _apptDecided(String hn) {
    final today = _dayOnly(DateTime.now());
    return _apptNone.containsKey(hn) ||
        _apptsOf(hn).any((a) => !_dayOnly(a.date).isBefore(today));
  }

  /// เปิดฟอร์มนัด + แผงซ้ายไปหน้านัดหมาย (ปฏิทินเลือกวัน) แบบขั้นอื่นที่ซ้ายเปิดข้อมูลของขั้นนั้น
  void _apptOpen(_ApptDraft d) => setState(() {
        _apptDraft = d;
        _detailTab = _apptTab;
        if (d.date case final v?) {
          _apptMonth[d.hn] = DateTime(v.year, v.month);
        } else {
          _apptMonth.remove(d.hn);
        }
      });

  /// ปิดฟอร์มนัด (เรียกใน setState) · stepper ที่หุบตอนเลื่อนฟอร์มลงกลับมาแสดง
  /// (หน้ารายการนัดสั้น เลื่อนขึ้นให้ stepper โผล่เองไม่ได้)
  void _apptClose() {
    _apptDraft = null;
    _hxStepHidden.value = false;
  }

  /// ตั้งวันนัดจากฟอร์ม (ปฏิทินซ้ายเลื่อนไปเดือนนั้นด้วย) · เรียกใน setState
  void _apptSetDate(_ApptDraft d, DateTime v) {
    d.date = v;
    _apptMonth[d.hn] = DateTime(v.year, v.month);
  }

  /// breadcrumb ของฟอร์มนัด: จำหน่าย › นัดหมายใหม่/แก้นัดหมาย · แตะส่วนแรก = กลับรายการ
  Widget _apptCrumb() => Padding(
        padding: const EdgeInsets.fromLTRB(20.0, 10.0, 16.0, 6.0),
        child: Row(children: [
          _CrumbPrev('นัดหมาย', onTap: () => setState(_apptClose)),
          const _CrumbSep(),
          Flexible(
            child: Text(
                _apptDraft?.editing == null ? 'นัดหมายใหม่' : 'แก้นัดหมาย',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w600)),
          ),
        ]),
      );

  /// ลบนัดหลังยืนยัน (กันลบพลาด)
  Future<void> _apptDelete(_Appt a) async {
    final p = _caseP();
    final ok = await _askDelete(
        'ลบการนัดหมายนี้?',
        '${a.clinic} ${_apptDate(a.date)} ${a.start} น.\n'
            'ลบแล้วนัดนี้จะหายจากรายการของ ${p.name}',
        'ลบการนัดหมาย');
    if (ok != true || !mounted) return;
    setState(() => _apptsOf(p.hn).remove(a));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('ลบนัด ${_apptDate(a.date)} ${a.start} น. แล้ว',
            style: _t(12.0, color: Colors.white))));
  }

  // ------------------------------------------------ ฟอร์มบันทึกนัดหมาย

  // ฟอร์มนัดหมายภาษาเดียวกับเมนูอื่นในแผงขวา (หน้าอุบัติเหตุ / การวินิจฉัย):
  // การ์ดหัวข้อ (_dxCard) ชื่อ คำอธิบาย ภาพมุมขวา · แผ่นปุ่ม เพิ่ม/แก้ไข (_dxTiles)
  // แถวรายการ (_gListRow) เหรียญ 2.5D: ว่าง = เทา "ยังไม่ได้เลือก" · มีค่า = กรมท่า ค่าเป็นหัวแถว ชื่อช่องบรรทัดรอง
  // แตะแถว = sheet เลือกต่อเนื่อง (_listFlow) จากช่องนั้น · ช่องบังคับที่ขาดตอนกดบันทึก = แสงแดงกวาดผ่านแถว

  /// ช่องของการ์ดนัดหมาย: (การ์ด, ชื่อช่อง, ไอคอน, บังคับ, ค่าที่แสดง)
  List<(int, String, IconData, bool, String?)> _apptFields(_ApptDraft d) {
    String? lines(TextEditingController c) {
      final l = [
        for (final x in c.text.split('\n'))
          if (x.trim().isNotEmpty) x.trim()
      ];
      return l.isEmpty ? null : l.join(', ');
    }

    final today = _dayOnly(DateTime.now());
    final n = d.date == null ? 0 : _dayOnly(d.date!).difference(today).inDays;
    // card sorting 2026-11-30: 10 ช่อง 3 การ์ด → 7 ช่อง 2 การ์ด
    // คลินิก (แผนก ห้องตรวจตามมา) · วันและเวลาเป็นแถวเดียว · คำแนะนำผู้ป่วยรวมไว้การ์ดเดียว
    return [
      (0, 'เหตุที่นัด', Icons.assignment_rounded, true, d.reason),
      (0, 'คลินิก', Icons.local_hospital_rounded, true, d.clinic),
      (0, 'นัดพบแพทย์', Icons.medical_services_rounded, false, d.doctor),
      (
        0,
        'วันเวลานัด',
        Icons.event_rounded,
        true,
        d.date == null || d.start == null
            ? null
            : '${_apptDateW(d.date!)} ${d.end == null ? _apptHm(d.start!) : '${_apptHm(d.start!)}–${_apptHm(d.end!)}'} น.'
                '  (${n == 0 ? 'วันนี้' : 'อีก $n วัน'})'
      ),
      (1, 'ติดต่อที่', Icons.place_rounded, false, d.contact),
      (
        1,
        'คำแนะนำก่อนมาพบแพทย์',
        Icons.checklist_rounded,
        false,
        lines(d.prep)
      ),
      (1, 'หมายเหตุ', Icons.sticky_note_2_rounded, false, lines(d.note)),
    ];
  }

  /// คลินิกที่แนะนำ: จากโรคประจำตัวของผู้ป่วยและเหตุที่นัด (เหตุผลสั้นบอกที่มา)
  List<(String, String)> _apptClinicSuggest(_ApptDraft d) {
    final out = <String, String>{};
    for (final u in _case.underlying) {
      final t = u.toLowerCase();
      if (t.contains('copd') || t.contains('ปอด') || t.contains('หอบ')) {
        out.putIfAbsent(
            'คลินิกปอดอุดกั้นเรื้อรัง (COPD)', () => 'โรคประจำตัว $u');
      }
      if (t.contains('เบาหวาน') || t.contains('dm')) {
        out.putIfAbsent('คลินิกเบาหวาน', () => 'โรคประจำตัว $u');
      }
      if (t.contains('ความดัน') || t.contains('ht')) {
        out.putIfAbsent('คลินิกความดันโลหิตสูง', () => 'โรคประจำตัว $u');
      }
      if (t.contains('หัวใจ') || t.contains('cad') || t.contains('hf')) {
        out.putIfAbsent('คลินิกโรคหัวใจ', () => 'โรคประจำตัว $u');
      }
    }
    if (_apptReasonPreset[d.reason] case final c?) {
      out.putIfAbsent(c, () => 'ตามเหตุที่นัด');
    }
    return [for (final e in out.entries.take(3)) (e.key, e.value)];
  }

  /// ชื่อคลินิกสั้น (หัวหน้าเลือกบอกว่า "คลินิก" แล้ว ไม่ซ้ำทุกช่อง)
  String _apptClinicShort(String c) =>
      c.startsWith('คลินิก') ? c.substring('คลินิก'.length).trim() : c;

  /// วันที่นัดได้ของคลินิกนี้ (ข้อความในกล่องเด่นของแผ่นวันเวลานัด)
  String _apptOpenNote(_ApptDraft d) {
    if (d.dept == 'เวชศาสตร์ฉุกเฉิน') return 'นัดกลับห้องฉุกเฉินได้ทุกวัน';
    final name = d.clinic == null ? 'OPD' : _apptClinicShort(d.clinic!);
    if (_apptClinicDays[d.clinic] case final days?) {
      final open = [for (final w in days.toList()..sort()) _thDayFull[w - 1]];
      return '$name เปิดเฉพาะวัน${open.join(' และ ')} (ยกเว้นวันหยุดราชการ)';
    }
    return '$name เปิดวันจันทร์ถึงศุกร์ (ยกเว้นวันหยุดราชการ)';
  }

  /// เลือกคลินิก: แผนกและห้องตรวจตามคลินิก · แพทย์ที่เลือกไว้ไม่อยู่แผนกนี้ = ล้าง (เรียกใน setState)
  void _apptSetClinic(_ApptDraft d, String c) {
    d.clinic = c;
    final info = _apptClinicInfo[c];
    d.dept = info?.$1;
    d.room = info?.$2;
    if (d.doctor != null && !_apptOpdDocs(d.dept).contains(d.doctor)) {
      d.doctor = null;
    }
  }

  /// ล้างค่าช่อง (หลังยืนยันลบ)
  void _apptClear(_ApptDraft d, String l) {
    switch (l) {
      case 'เหตุที่นัด':
        d.reason = null;
      case 'คลินิก':
        d
          ..clinic = null
          ..dept = null
          ..room = null;
      case 'นัดพบแพทย์':
        d.doctor = null;
      case 'วันเวลานัด':
        d
          ..date = null
          ..quick = null
          ..shiftNote = null
          ..start = null
          ..end = null;
      case 'ติดต่อที่':
        d.contact = null;
      case 'คำแนะนำก่อนมาพบแพทย์':
        d.prep.clear();
      case 'หมายเหตุ':
        d.note.clear();
    }
  }

  /// คำแนะนำก่อนมาพบแพทย์ที่ให้เลือก: ที่ตั้งค่าไว้กับห้องตรวจขึ้นก่อน แล้วข้อทั่วไป
  List<String> _apptPrepOpts(_ApptDraft d) => {
        ...?_apptRoomPrep[d.room],
        'นำบัตรประชาชนและบัตรนัดมาด้วย',
        for (final l in _apptRoomPrep.values) ...l,
      }.toList();

  /// sheet เลือกต่อเนื่องของการ์ด [card] เริ่มที่ช่อง [from] · ข้ามช่องที่มีค่าแล้วเอง (_listFlow)
  Future<void> _apptPickFlow(_ApptDraft d, int card, String from) async {
    final today = _dayOnly(DateTime.now());
    // วันเริ่มต้น = วันที่เลือกไว้ หรืออีก 1 สัปดาห์ · ตรงวันปิด = เลื่อนไปวันเปิดถัดไป
    final day0 = _apptNextOpen(d.date ?? today.add(const Duration(days: 7)),
        clinic: d.clinic, dept: d.dept);
    final st0 = d.start ?? const TimeOfDay(hour: 9, minute: 0);
    // แผ่นวันเวลาเดียว (ปฏิทิน | วงล้อเวลา) แบบที่ใช้ทั้งแอป
    final dtSt = _DtState(
        DateTime(day0.year, day0.month, day0.day, st0.hour, st0.minute));
    // ปุ่มนัดตามระยะที่แตะในแผ่นวันเวลา (ใช้เมื่อกด "ใช้วันเวลานี้")
    String? quick = d.quick, shift = d.shiftNote;
    String lines(TextEditingController c) => c.text.trim();

    Widget chip(String t, bool on, VoidCallback onTap) => InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(100.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding:
                const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
            decoration: BoxDecoration(
              color: on ? _blue : _panel,
              borderRadius: BorderRadius.circular(100.0),
              border: Border.all(
                  color: on ? _blue : const Color(0xFFDADCE0), width: 0.5),
            ),
            child: Text(t,
                style: _t(13.5,
                    color: on ? Colors.white : _ink2,
                    weight: on ? FontWeight.w700 : FontWeight.w600)),
          ),
        );

    // ตัวเลือกคลินิก: ชื่อสั้น (ไม่ซ้ำคำว่าคลินิก) + บรรทัดรองในวงเล็บ (sheet แสดงเป็นบรรทัดที่สอง)
    final sug = _apptClinicSuggest(d);
    final clinicOrder = [
      for (final (c, _) in sug) c,
      for (final c in _apptClinicInfo.keys)
        if (!sug.any((x) => x.$1 == c)) c,
    ];
    // บรรทัดรอง = ห้องตรวจอย่างเดียว (ที่แนะนำอยู่หัวข้อ "แนะนำ" ของ sheet แทนข้อความยาว)
    final clinicDisp = {
      for (final c in clinicOrder)
        c: '${_apptClinicShort(c).replaceAll('(', '').replaceAll(')', '')} '
            '(${_apptClinicInfo[c]!.$2})',
    };
    final clinicBack = {for (final e in clinicDisp.entries) e.value: e.key};
    // รายชื่อแพทย์ (แก้ในที่เมื่อเลือกคลินิก: ขั้นแพทย์อ่านรายการนี้สด)
    final docOpts = [..._apptOpdDocs(d.dept)];

    final steps = <String, _ListStep>{
      'เหตุที่นัด': _ListStep('เหตุที่นัด', _apptReasons,
          current: () => d.reason,
          apply: (v) => setState(() {
                d.reason = v;
                // เหตุที่นัดที่มีคลินิกประจำ: เติมให้เมื่อคลินิกยังว่าง
                if (d.clinic == null) {
                  if (_apptReasonPreset[v] case final c?) _apptSetClinic(d, c);
                }
              })),
      // คลินิกอย่างเดียว: แผนกและห้องตรวจตามคลินิก · sheet มาตรฐาน (ค้นหา + การ์ด 2 คอลัมน์)
      // ที่แนะนำ (โรคประจำตัว/เหตุที่นัด) = หัวข้อ "แนะนำ" · ที่เหลือหลังปุ่ม "ดูคลินิกอื่น"
      'คลินิก':
          _ListStep('คลินิก', [for (final c in clinicOrder) clinicDisp[c]!],
              featured: [for (final (c, _) in sug) clinicDisp[c]!],
              current: () => d.clinic == null ? null : clinicDisp[d.clinic],
              apply: (v) => setState(() {
                    _apptSetClinic(d, clinicBack[v] ?? v);
                    // แพทย์ในขั้นถัดไปของ sheet เดียวกัน = ตามแผนกของคลินิกที่เพิ่งเลือก
                    docOpts
                      ..clear()
                      ..addAll(_apptOpdDocs(d.dept));
                  })),
      'นัดพบแพทย์': _ListStep('นัดพบแพทย์', docOpts,
          current: () => d.doctor, apply: (v) => setState(() => d.doctor = v)),
      // วันและเวลาในแผ่นเดียว: ปุ่มนัดตามระยะ · ปฏิทิน | วงล้อเวลา · ใช้วันเวลานี้
      'วันเวลานัด': _ListStep('วันเวลานัด', const [],
          current: () =>
              d.date == null || d.start == null ? null : _apptDateW(d.date!),
          apply: (_) {},
          page: (done) => StatefulBuilder(builder: (_, ss) {
                final issue =
                    _apptDayIssue(dtSt.sel, clinic: d.clinic, dept: d.dept);
                String hm(DateTime x) =>
                    '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}';
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 16.0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ปุ่มนัดตามระยะ: ตรงวันหยุด/คลินิกปิด = เลื่อนไปวันเปิดถัดไป แล้วบอกเหตุผล
                        Wrap(spacing: 8.0, runSpacing: 8.0, children: [
                          for (final (label, days) in _apptQuick)
                            chip('อีก $label', quick == label, () {
                              final want = today.add(Duration(days: days));
                              final got = _apptNextOpen(want,
                                  clinic: d.clinic, dept: d.dept);
                              final why = _apptDayIssue(want,
                                  clinic: d.clinic, dept: d.dept);
                              ss(() {
                                // คงเวลาที่เลือกไว้ เปลี่ยนแค่วัน
                                dtSt
                                  ..sel = DateTime(got.year, got.month, got.day,
                                      dtSt.sel.hour, dtSt.sel.minute)
                                  ..month = DateTime(got.year, got.month);
                                quick = label;
                                shift = got == want || why == null
                                    ? null
                                    : 'เลื่อนจาก ${_apptDateW(want)} เพราะ$why';
                              });
                            }),
                        ]),
                        // วันที่คลินิกเปิด: กล่องเด่น (ฟ้าอ่อน ไอคอน + ตัวกรมท่าหนา) · วันปิดในปฏิทินจาง แตะไม่ได้
                        Container(
                          margin: const EdgeInsets.only(top: 12.0),
                          padding:
                              const EdgeInsets.fromLTRB(12.0, 10.0, 12.0, 10.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2EAF8),
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.event_available_rounded,
                                    size: 20.0, color: _blue),
                                const SizedBox(width: 8.0),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(_apptOpenNote(d),
                                            style: _t(14.0,
                                                color: _blue,
                                                weight: FontWeight.w700)),
                                        // เลื่อนจากปุ่มตามระยะ / วันที่เลือกไว้ปิด = บอกเหตุผล
                                        if (shift ?? issue case final t?)
                                          Text(t,
                                              style: _t(12.5,
                                                  color: _ink2,
                                                  weight: FontWeight.w500)),
                                      ]),
                                ),
                              ]),
                        ),
                        _dtPanel(
                            dtSt,
                            (f) {
                              // แตะวันบนปฏิทินเอง = ไม่ใช่ปุ่มตามระยะ (หมุนเวลาไม่นับ)
                              final before = _dayOnly(dtSt.sel);
                              ss(f);
                              if (_dayOnly(dtSt.sel) != before) {
                                ss(() {
                                  quick = null;
                                  shift = null;
                                });
                              }
                            },
                            first: today,
                            last: today.add(const Duration(days: 730)),
                            quickItems: const [],
                            dayEnabled: (x) =>
                                _apptDayIssue(x,
                                    clinic: d.clinic, dept: d.dept) ==
                                null,
                            useLabel: 'ใช้วันเวลานี้',
                            caption: (x) => '${_apptDateW(x)} ${_clock(hm(x))}',
                            onUse: (x) {
                              setState(() {
                                _apptSetDate(d, _dayOnly(x));
                                d.start =
                                    TimeOfDay(hour: x.hour, minute: x.minute);
                                d.end = null;
                                d.quick = quick;
                                d.shiftNote = shift;
                              });
                              done();
                            }),
                      ]),
                );
              })),
      'ติดต่อที่': _ListStep('ติดต่อที่', _apptContacts,
          current: () => d.contact,
          apply: (v) => setState(() => d.contact = v)),
      'คำแนะนำก่อนมาพบแพทย์': _ListStep(
          'คำแนะนำก่อนมาพบแพทย์', _apptPrepOpts(d),
          short: 'คำแนะนำ',
          many: true,
          custom: true,
          current: () => lines(d.prep),
          apply: (v) => setState(() => d.prep.text = v)),
      'หมายเหตุ': _ListStep('หมายเหตุ', _apptNotePhrases,
          many: true,
          custom: true,
          current: () => lines(d.note),
          apply: (v) => setState(() => d.note.text = v)),
    };
    final labels = [
      for (final f in _apptFields(d))
        if (f.$1 == card) f.$2
    ];
    final at = labels.indexOf(from).clamp(0, labels.length - 1);
    // แถววันเวลานัด = 2 ขั้นใน sheet เดียว (เลือกวัน → เลือกเวลา)
    await _listFlow([for (final l in labels.sublist(at)) steps[l]!]);
    dtSt.dispose();
    if (mounted) setState(() {});
  }

  /// ฟอร์มนัด (ในแผง workflow ขั้นจำหน่าย · footer ของแผง = ย้อนกลับ | บันทึก)
  /// [inline] = ฟอร์มในหน้านัดหมาย (ยังไม่มีนัด): การ์ดแรกเป็น "นัดติดตาม" แผ่นปุ่ม เพิ่ม | ไม่ต้องนัด
  /// [only] = การ์ดเดียว (0 นัดติดตาม · 1 คำแนะนำผู้ป่วย) แยกเป็นหน้าใน stepper ของเมนูย่อย
  Widget _apptForm({bool inline = false, int? only}) {
    final d = _apptDraft!;
    final fields = _apptFields(d);

    Widget row((int, String, IconData, bool, String?) f, bool first) {
      final (_, l, icon, must, val) = f;
      final has = val != null && val.isNotEmpty;
      final label = must ? '$l *' : l;
      final when = l == 'วันเวลานัด';
      // วันนัดที่นัดไม่ได้ (วันหยุด/คลินิกปิด) = ชื่อช่อง + เหตุผล สีแดง
      final issue = when && d.date != null
          ? _apptDayIssue(d.date!, clinic: d.clinic, dept: d.dept)
          : null;
      // เลือกวันแล้วแต่ยังไม่เลือกเวลา: วันเป็นหัวแถว บอกว่ายังขาดเวลา (เหรียญยังเทา)
      final half = when && !has && d.date != null;
      final sub = half
          ? '$label  ยังไม่ได้เลือกเวลา'
          : !has
              ? 'ยังไม่ได้เลือก'
              : issue != null
                  ? '$label  $issue'
                  // คลินิก: แผนกและห้องตรวจที่ตามมา
                  : l == 'คลินิก' && d.dept != null
                      ? '$label  แผนก${d.dept} ${d.room ?? ''}'.trimRight()
                      : label;
      final r = _gListRow(
        first: first,
        inset: 8.0,
        // ไอคอนแบบเมนูใบรับรองแพทย์ (วงกลม + สัญลักษณ์สองโทน): กรอกแล้ว = กรมท่า · ว่าง = เทา
        lead: _McGIcon(icon, navy: has),
        title: has
            ? val
            : half
                ? _apptDateW(d.date!)
                : label,
        titleLines: 2,
        badge: !has && !must ? 'ถ้ามี' : null,
        sub: sub,
        subLines: 2,
        subColor: issue != null ? _red : _ink3,
        onTap: () => _apptPickFlow(d, f.$1, l),
        // มีค่า = ลบค่านี้ได้ (ยืนยันก่อนทุกครั้ง)
        trail: !has && !half
            ? null
            : IconButton(
                onPressed: () async {
                  if (!await _wfTextConfirmDelete(l) || !mounted) return;
                  HapticFeedback.selectionClick();
                  setState(() => _apptClear(d, l));
                },
                tooltip: 'ลบ$l',
                iconSize: 20.0,
                constraints:
                    const BoxConstraints(minWidth: 40.0, minHeight: 40.0),
                icon: const Icon(Icons.delete_outline_rounded, color: _ink3),
              ),
      );
      // กดบันทึกแล้วยังขาด: แสงแดงกวาดผ่านแถวช่องบังคับที่ว่าง (แบบหน้าอุบัติเหตุ)
      if (!must || has || d.nudge == 0) return r;
      return Stack(children: [
        Positioned.fill(
          top: first ? 0.0 : 1.0,
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.0),
              child: _SoSuccessSweep(
                  key: ValueKey('apptnudge$l${d.nudge}'),
                  fromLeft: true,
                  color: _red,
                  fresh: true),
            ),
          ),
        ),
        r,
      ]);
    }

    Widget card(int i, String title, String sub, String asset) {
      final mine = [
        for (final f in fields)
          if (f.$1 == i) f
      ];
      // ไม่มีปุ่ม เพิ่ม/แก้ไข: ซ้ำกับแตะแถว (เปิด sheet ที่ช่องเดียวกัน)
      // แถวอยู่ในการ์ดซ้อน (ขาว ขอบ 0.5 มุม 16 · ห่างขอบการ์ดนอก 8 น้อยกว่าหัวข้อ 16)
      final body = _nestCard(Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final (k, f) in mine.indexed) row(f, k == 0)]));
      return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        // ฟอร์มในหน้า: ไม่ต้องนัดติดตาม = ปุ่มในรอยเว้ามุมขวาล่างของการ์ด
        child: inline && i == 0
            ? _apptNotchCard(title, sub, _apptArt(asset), body,
                'ไม่มีการนัดติดตาม', _apptPickNone)
            : _dxCard(title, sub, _apptArt(asset), body),
      );
    }

    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (only != 1)
            inline
                ? card(
                    0,
                    'นัดติดตาม',
                    'นัดผู้ป่วยกลับมาตรวจหลังออกจากห้องฉุกเฉิน',
                    'assets/images/er_os_calendar.png')
                : card(
                    0,
                    'ข้อมูลการนัด',
                    'เหตุที่นัด คลินิก และวันเวลาที่ผู้ป่วยต้องมา',
                    'assets/images/er_os_calendar.png'),
          if (only != 0)
            card(1, 'คำแนะนำผู้ป่วย', 'จุดติดต่อและสิ่งที่ต้องเตรียมมา',
                'assets/images/er_os_note_add.png'),
        ]);
  }

  /// หน้าสรุปก่อนบันทึกของเมนูย่อยนัดหมาย (แบบหน้าสรุปขั้นย่อยของอุบัติเหตุ):
  /// หัวข้อใหญ่ + บอกจำนวนช่องที่ขาด · การ์ดละหมวด แถว = ชื่อช่องซ้าย ค่าชิดขวา
  /// ว่าง = ป้าย "ยังไม่ได้กรอก" (บังคับ = แดง · ไม่บังคับ = เทา) · แตะแถว = กลับไปกรอกช่องนั้น
  Widget _apptReviewPage() {
    final hn = _caseP().hn;
    final d = _apptInline
        ? _apptInlineDraft()
        : _apptEditing
            ? _apptDraft
            : null;
    final seq = _uiSeq;

    Widget row(String k, String? val,
        {bool must = false, VoidCallback? onTap}) {
      final ok = (val ?? '').trim().isNotEmpty;
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 160.0,
              child: Text(must ? '$k *' : k,
                  style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: ok
                    ? Text(val!.trim(),
                        textAlign: TextAlign.right,
                        style: _t(13.5,
                            color: _inkTitle,
                            height: 1.4,
                            weight: FontWeight.w600))
                    : Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10.0, vertical: 2.0),
                        decoration: BoxDecoration(
                          color: must
                              ? _red.withValues(alpha: 0.1)
                              : const Color(0xFFF1F3F4),
                          borderRadius: BorderRadius.circular(100.0),
                        ),
                        child: Text('ยังไม่ได้กรอก',
                            style: _t(12.5,
                                color: must ? _red : _ink2,
                                weight: FontWeight.w600)),
                      ),
              ),
            ),
          ]),
        ),
      );
    }

    Widget sumCard(String name, List<Widget> rows) => Container(
          margin: const EdgeInsets.only(bottom: 12.0),
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 8.0),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(name,
                style: _t(15.0, color: _inkTitle, weight: FontWeight.w600)),
            const SizedBox(height: 4.0),
            ...rows,
          ]),
        );

    final cards = <Widget>[];
    var missing = 0;
    if (d != null) {
      missing = d.missing.length;
      final fields = _apptFields(d);
      void edit(int card, String l) {
        final pg =
            card == 0 ? _apptPageOf(seq) : _blockPageOf(seq, 'appt_advice');
        if (pg != null) _pageGo(seq, pg);
        _apptPickFlow(d, card, l);
      }

      for (final (card, name) in const [
        (0, 'นัดติดตาม'),
        (1, 'คำแนะนำผู้ป่วย')
      ]) {
        cards.add(sumCard(name, [
          for (final (c, l, _, must, val) in fields)
            if (c == card) row(l, val, must: must, onTap: () => edit(card, l)),
        ]));
      }
    } else {
      final today = _dayOnly(DateTime.now());
      final next = [
        for (final a in _apptsOf(hn))
          if (!_dayOnly(a.date).isBefore(today)) a
      ]..sort((a, b) => a.date.compareTo(b.date));
      for (final a in next) {
        void open() => _apptOpen(_ApptDraft.edit(hn, a));
        cards.add(sumCard(a.clinic, [
          row('วันเวลานัด',
              '${_apptDateW(a.date)} ${a.end.isEmpty ? a.start : '${a.start}–${a.end}'} น.',
              onTap: open),
          row('นัดพบแพทย์', a.doctor, onTap: open),
          row('แผนก', '${a.dept} ${a.room}'.trim(), onTap: open),
          row('เหตุที่นัด', a.reason, onTap: open),
          row('ติดต่อที่', a.contact, onTap: open),
          row('คำแนะนำก่อนมาพบแพทย์', a.prep.join(', '), onTap: open),
          row('หมายเหตุ', a.note, onTap: open),
        ]));
      }
      if (next.isEmpty) {
        cards.add(sumCard('นัดติดตาม', [
          row('การนัด', 'ไม่มีการนัดติดตาม'),
          row('เหตุผล', _apptNone[hn]),
        ]));
      }
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('สรุปก่อนบันทึก',
          style: _t(20.0, color: _inkTitle, weight: FontWeight.w700)),
      const SizedBox(height: 2.0),
      Text(
          missing == 0
              ? 'ตรวจทานนัดหมาย แตะรายการเพื่อแก้'
              : 'ยังขาด $missing ช่อง แตะรายการเพื่อกรอก',
          style: _t(12.5,
              color: missing == 0 ? _ink3 : _blue, weight: FontWeight.w500)),
      const SizedBox(height: 16.0),
      ...cards,
    ]);
  }

  /// หน้า "คำแนะนำ" (หน้าที่ 2 ของเมนูย่อยนัดหมาย): จุดติดต่อ เตรียมตัว หมายเหตุ ของนัดที่กำลังลง
  /// ไม่มีนัดที่กำลังลง (มีนัดแล้ว) = รายการนัด แตะ = แก้คำแนะนำของนัดนั้น
  Widget _apptAdvicePage() {
    if (_apptInline) {
      _apptInlineDraft();
      return _apptForm(only: 1);
    }
    if (_apptEditing) return _apptForm(only: 1);
    final hn = _caseP().hn;
    final today = _dayOnly(DateTime.now());
    final next = [
      for (final a in _apptsOf(hn))
        if (!_dayOnly(a.date).isBefore(today)) a
    ]..sort((a, b) => a.date.compareTo(b.date));
    return _dxCard(
      'คำแนะนำผู้ป่วย',
      'จุดติดต่อและสิ่งที่ต้องเตรียมมา',
      _apptArt('assets/images/er_os_note_add.png'),
      next.isEmpty
          ? Padding(
              padding: const EdgeInsets.fromLTRB(8.0, 0.0, 8.0, 16.0),
              child: Text(
                  _apptNone.containsKey(hn)
                      ? 'ไม่มีการนัดติดตาม จึงไม่ต้องให้คำแนะนำ'
                      : 'ยังไม่มีนัด',
                  style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
            )
          : _nestCard(
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (i, a) in next.indexed)
                () {
                  final tips = [
                    if (a.contact.isNotEmpty) a.contact,
                    ...a.prep,
                    if (a.note.isNotEmpty) a.note,
                  ];
                  return _gListRow(
                    first: i == 0,
                    inset: 8.0,
                    lead: _McGIcon(Icons.checklist_rounded,
                        navy: tips.isNotEmpty),
                    title: '${a.clinic}  ${_apptDateW(a.date)}',
                    titleLines: 2,
                    sub: tips.isEmpty ? 'ยังไม่ได้ให้คำแนะนำ' : tips.join(', '),
                    subLines: 2,
                    onTap: () => _apptOpen(_ApptDraft.edit(hn, a)),
                  );
                }(),
            ])),
    );
  }

  /// แพทย์ OPD ของแผนกที่เลือก (ยังไม่เลือกแผนก = ทุกแผนก) · ไม่ใช่แพทย์ ER ในเวร
  List<String> _apptOpdDocs(String? dept) =>
      _apptOpdDoctors[dept] ?? [for (final l in _apptOpdDoctors.values) ...l];

  /// แพทย์ ER จาก master er_doctor (ไม่มี master = รายชื่อแพทย์ในกะ) · ใช้ในใบรับรองแพทย์/สังเกตอาการ
  List<String> _apptDoctors() {
    final m = ErMaster.maybe?.table('er_doctor')?.activeItems;
    return [
      if (m != null)
        for (final it in m) it.name
      else
        for (final u in erStaff)
          if (u.role == ErRole.doctor) u.name
    ];
  }

  void _apptSave() {
    final d = _apptDraft;
    if (d == null) return;
    // ยังขาดช่องบังคับ (ปุ่ม "ไปช่องที่ขาด"): แสงแดงกวาดผ่านแถวที่ขาด + เปิดเลือกช่องแรกที่ขาด
    if (d.missing.isNotEmpty) {
      // อยู่หน้าคำแนะนำ: กลับหน้านัดติดตามก่อน (เห็นแถวที่ขาด) แล้วค่อยเปิดเลือก
      final seq = _uiSeq;
      if (_uiIdx < seq.length &&
          (seq[_uiIdx].data['appt_advice'] == true ||
              seq[_uiIdx].data['appt_review'] == true)) {
        if (_apptPageOf(seq) case final pg?) _pageGo(seq, pg);
      }
      setState(() => d.nudge++);
      final f = _apptFields(d).firstWhere((f) => f.$4 && f.$5 == null);
      _apptPickFlow(d, f.$1, f.$2);
      return;
    }
    final p = _caseP();
    final a = _Appt(
      clinic: d.clinic!,
      date: d.date!,
      start: _apptHm(d.start!),
      end: d.end == null ? '' : _apptHm(d.end!),
      dept: d.dept ?? '',
      room: d.room ?? '',
      doctor: d.doctor ?? '',
      reason: d.reason!,
      contact: d.contact ?? '',
      // แก้ไข: คงผู้ทำนัด/วันที่ทำนัดเดิม
      madeBy: d.editing?.madeBy ?? ErSession.instance.user?.name ?? '',
      madeOn: d.editing?.madeOn ?? DateTime.now(),
      note: d.note.text.trim(),
      prep: [
        for (final l in d.prep.text.split('\n'))
          if (l.trim().isNotEmpty) l.trim()
      ],
    );
    final list = _apptsOf(p.hn);
    final at = d.editing == null ? -1 : list.indexOf(d.editing!);
    unawaited(Posthog().capture(
      eventName: 'follow_up_appointment_saved',
      properties: {'action': at >= 0 ? 'updated' : 'created'},
    ).catchError((_) {}));
    // บันทึกสำเร็จแบบเดียวกับทุกขั้น (พื้นเขียวแผ่จากปุ่ม + หน้าสำเร็จ) ไม่ใช่ snackbar
    // ปิด = หุบแผง แผงซ้ายเปิดนัดหมาย · "ดูที่บันทึก" = แผงซ้ายนัดหมาย
    _wfSaveBurst(at >= 0 ? 'แก้ไขนัดหมาย' : 'นัดหมาย',
        atFull: () => setState(() {
              if (at >= 0) {
                list[at] = a;
              } else {
                list.add(a);
              }
              _apptNone.remove(p.hn);
              _apptClose();
              // ปฏิทินซ้ายไปเดือนของนัดที่เพิ่งบันทึก
              _apptMonth[p.hn] = DateTime(a.date.year, a.date.month);
            }),
        onClose: () {
          setState(() {
            _detailTab = _apptTab;
            _apptLeftTab[p.hn] = 0;
          });
          _closeSpeech();
        },
        onView: () => setState(() {
              _detailTab = _apptTab;
              _apptLeftTab[p.hn] = 0;
            }));
  }

  /// บันทึกเมนูย่อยนัดหมาย (ไม่มีนัดที่กำลังลง): มีนัดแล้ว / เลือกไม่มีการนัดติดตาม
  /// = หน้าบันทึกสำเร็จแบบทุกขั้น · ปิด = หุบแผง แผงซ้ายเปิดนัดหมาย
  void _apptConfirm() {
    final hn = _caseP().hn;
    _wfSaveBurst(
        _apptNone.containsKey(hn) && !_apptHasUpcoming(hn)
            ? 'ไม่มีการนัดติดตาม'
            : 'นัดหมาย',
        onClose: () {
          setState(() {
            _detailTab = _apptTab;
            _apptLeftTab[hn] = 0;
          });
          _closeSpeech();
        },
        onView: () => setState(() {
              _detailTab = _apptTab;
              _apptLeftTab[hn] = 0;
            }));
  }

  // ---- ช่องกรอกแบบกระชับ (นัดหมาย · ใบรับรองแพทย์ · อุบัติเหตุ · คัดกรอง):
  // ป้ายบนช่อง w600 · พื้น _panelSoft · สูง 36 (ผู้ใช้ขอให้เล็กกว่าหน้าเต็มที่สูง 44)

  Widget _apptLabel(String t, {bool must = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 3.0),
        child: Text.rich(TextSpan(children: [
          TextSpan(
              text: t, style: _t(9.5, color: _ink2, weight: FontWeight.w600)),
          if (must)
            TextSpan(
                text: ' *',
                style: _t(9.5, color: _red, weight: FontWeight.w700)),
        ])),
      );

  /// ช่องแตะเลือก · must = ช่องบังคับ: ยังว่างอยู่ = ขอบแดง + พื้นแดงจาง + ไอคอนเตือน
  Widget _apptBox(String text,
      {required bool filled,
      required IconData icon,
      required VoidCallback onTap,
      bool must = false,
      bool compact = false,
      Widget? trailing}) {
    final missing = must && !filled;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.0),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        height: 36.0,
        padding: const EdgeInsets.only(left: 10.0, right: 8.0),
        decoration: BoxDecoration(
          color: missing ? _red.withValues(alpha: 0.05) : _panelSoft,
          borderRadius: BorderRadius.circular(10.0),
          border: Border.all(
              color: missing
                  ? _red.withValues(alpha: 0.7)
                  : (filled ? _blue.withValues(alpha: 0.5) : _line),
              width: missing ? 1.5 : 1.0),
        ),
        child: Row(children: [
          // compact (ช่องแคบ เช่น เวลา) = ไม่มีไอคอนเตือนนำหน้า ข้อความจะได้ไม่ถูกตัด
          if (missing && !compact) ...[
            Icon(Icons.error_outline_rounded, size: 16.0, color: _red),
            const SizedBox(width: 6.0),
          ],
          Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(10.5,
                    color: filled ? _inkTitle : (missing ? _red : _g5),
                    weight: filled ? FontWeight.w600 : FontWeight.w500)),
          ),
          if (trailing != null) ...[
            trailing,
            const SizedBox(width: 4),
          ],
          Icon(icon, size: 15.0, color: missing ? _red : _ink3),
        ]),
      ),
    );
  }

  Widget _apptSelect(String label, String? value, List<String> opts,
          void Function(String) set,
          {bool must = false, bool? warn, String? hint}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _apptLabel(label, must: must),
          // warn = ขึ้นแดงเมื่อว่าง (ฟอร์มนัด: หลังกดบันทึก) · ไม่ส่ง = ตาม must
          _apptBox(value ?? (hint ?? 'เลือก$label'),
              filled: value != null,
              must: warn ?? must,
              icon: Icons.expand_more_rounded, onTap: () async {
            final v = await _listSheet(label, opts, current: value);
            if (v != null && mounted) setState(() => set(v));
          }),
        ],
      );

  Widget _apptTextArea(TextEditingController c, String hint,
          {ValueChanged<String>? onChanged,
          int minLines = 2,
          int maxLines = 6,
          Widget? suffixIcon}) =>
      TextField(
        controller: c,
        onChanged: onChanged,
        minLines: minLines,
        readOnly: true,
        showCursor: false,
        onTap: () => _ftEditCtl(context, c, title: 'พิมพ์ข้อความ', hint: hint,
            then: (v) {
          onChanged?.call(v);
          setState(() {});
        }),
        maxLines: maxLines,
        keyboardType:
            maxLines == 1 ? TextInputType.text : TextInputType.multiline,
        style: _t(11.0, height: 1.4),
        decoration: InputDecoration(
          hintText: hint,
          suffixIcon: suffixIcon,
          hintStyle: _t(11.0, color: _g5),
          isDense: true,
          filled: true,
          fillColor: _panelSoft,
          contentPadding: const EdgeInsets.all(10.0),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: const BorderSide(color: _line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: BorderSide(color: _blue.withValues(alpha: 0.6)),
          ),
        ),
      );
}

/// การ์ดมุม 16 ที่มีรอยเว้ามุมขวาล่าง (กว้าง bw สูง bh) สำหรับปุ่มในรอยเว้า
Path _apptNotchPath(Size s, double bw, double bh) {
  const r = 16.0;
  final x = s.width - bw, y = s.height - bh;
  // มุมเว้าใน = รัศมีปุ่ม (bh - 8) / 2 + ช่องว่าง 8 → ร่วมศูนย์กับปุ่ม
  final qc = (bh - 8.0) / 2 + 8.0;
  return Path()
    ..moveTo(0.0, r)
    ..arcToPoint(const Offset(r, 0.0), radius: const Radius.circular(r))
    ..lineTo(s.width - r, 0.0)
    ..arcToPoint(Offset(s.width, r), radius: const Radius.circular(r))
    ..lineTo(s.width, y - r)
    ..arcToPoint(Offset(s.width - r, y), radius: const Radius.circular(r))
    ..lineTo(x + qc, y)
    ..arcToPoint(Offset(x, y + qc),
        radius: Radius.circular(qc), clockwise: false)
    ..lineTo(x, s.height - r)
    ..arcToPoint(Offset(x - r, s.height), radius: const Radius.circular(r))
    ..lineTo(r, s.height)
    ..arcToPoint(Offset(0.0, s.height - r), radius: const Radius.circular(r))
    ..close();
}

class _ApptNotchClip extends CustomClipper<Path> {
  const _ApptNotchClip(this.bw, this.bh);
  final double bw, bh;
  @override
  Path getClip(Size size) => _apptNotchPath(size, bw, bh);
  @override
  bool shouldReclip(_ApptNotchClip old) => old.bw != bw || old.bh != bh;
}

/// พื้นขาว + ขอบ 0.5 #DADCE0 ตามรูปการ์ดเว้า (ชุดเดียวกับ _dxCard)
class _ApptNotchPainter extends CustomPainter {
  const _ApptNotchPainter(this.bw, this.bh);
  final double bw, bh;
  @override
  void paint(Canvas canvas, Size size) {
    final p = _apptNotchPath(size, bw, bh);
    canvas.drawPath(p, Paint()..color = _panel);
    canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5
          ..color = const Color(0xFFDADCE0));
  }

  @override
  bool shouldRepaint(_ApptNotchPainter old) => old.bw != bw || old.bh != bh;
}
