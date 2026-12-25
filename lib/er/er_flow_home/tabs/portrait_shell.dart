// ignore_for_file: invalid_use_of_protected_member
part of '../er_flow_home_widget.dart';

/// โหมดแนวตั้ง (แท็บเล็ตแนวตั้ง / มือถือ: จอกว้างน้อยกว่า 1000) มี layout ของตัวเองแบบแอปมือถือ
/// (ผู้ใช้ 2026-12-02: "ต้องวาง layout ใหม่สำหรับแนวตั้งโดยเฉพาะ ซึ่งมันจะเหมือนกับของ mobile")
/// แถบบน = ชื่อหน้า + ค้นหา แจ้งเตือน ผู้ใช้ · เนื้อหาเต็มจอ · แถบเมนูล่าง 5 ช่อง
/// ภาพรวม: หัว (24 ราย) → แถวการ์ดสถิติเลื่อนซ้ายขวา + ปุ่มส่งตรวจผู้ป่วยใหม่ → ตารางงาน
/// แนวนอน (กว้าง 1000 ขึ้นไป) ใช้แถวเดิม ราง + แผงกรมท่า + ฉาก ไม่เปลี่ยน
const double _ptBreak = 1000.0;

/// FAB แนวตั้งกางตัวเลือกอยู่
final ValueNotifier<bool> _ptFabOpen = ValueNotifier(false);

/// แถบเมนูลอยซ่อนอยู่ (เลื่อนเนื้อหาลง)
final ValueNotifier<bool> _ptNavHide = ValueNotifier(false);
int _ptNavSeq = 0;

/// ระยะเลื่อนแผ่นหน้าช่วงงานแนวตั้ง (หัวเลื่อน/จาง + ฉากมืดลงตาม)
final ValueNotifier<double> _ptPhaseY = ValueNotifier(0.0);

/// หน้ารายละเอียดผู้ป่วยบนมือถือ: ฉากหุบ (เลื่อนเนื้อหาลง) · กางคืนเมื่อเลื่อนกลับบนสุด
final ValueNotifier<bool> _ptDetFold = ValueNotifier(false);

/// เมนูโปรดบนแถบแท็บหน้าผู้ป่วยมือถือ (ผู้ใช้ปรับเองได้ · null = ค่าเริ่ม) · เก็บในเครื่อง
List<int>? _ptFavTabs;
bool _ptFavLoaded = false;
const String _ptFavKey = 'er_pt_fav_tabs';
const int _ptFavMax = 5;

/// หน้าผู้ป่วยมือถือ: เลื่อนทั้งหน้าแบบหน้าโปรไฟล์ (ฉาก → โปรไฟล์ → แท็บค้างใต้แถบบน → เนื้อหา)
/// [_ptDetFold] = เลื่อนจนโปรไฟล์พ้นจอ (แถบบนขึ้นชื่อ + ESI) · ค่าคำนวณจากระยะเลื่อน
final ScrollController _ptDetScroll = ScrollController(keepScrollOffset: false)
  ..addListener(() {
    _ptDetFold.value = _ptDetOff() >= _ptDetFoldAt;
  });

/// ระยะเลื่อนของหน้าผู้ป่วยมือถือ (ปลอดภัยตอนสลับหน้า: ตัวเลื่อนผูกสองหน้าชั่วขณะ = ใช้หน้าล่าสุด)
double _ptDetOff() =>
    _ptDetScroll.positions.isEmpty ? 0.0 : _ptDetScroll.positions.last.pixels;
double _ptDetFoldAt = 300.0;

/// แถบปุ่มล่างหน้าผู้ป่วยมือถือ: เลื่อนลง = ซ่อน (ไม่บังเนื้อหา) · เลื่อนขึ้น = แสดง (ผู้ใช้ 2026-12-08)
final ValueNotifier<bool> _ptDetBarHide = ValueNotifier(false);
Timer? _ptDetBarShow;

/// ความสูงฉาก cover ล่าสุด (แถบบนทึบขึ้นเมื่อเนื้อหาเลื่อนเข้าใต้แถบ)
double _ptDetHeroH = 200.0;

/// แผ่นกรอก workflow มือถือย่ออยู่ไหม (ผู้ใช้ 2026-12-08 compact mode: กรอกไปดูประวัติหน้าอื่นไป)
final ValueNotifier<bool> _ptWfMini = ValueNotifier(false);

/// ผูกฟัง _labOpen แล้ว (หน้าย่อยผลแล็บรายใบ = แถบบนเปลี่ยนชื่อ ไม่มี hero)
bool _ptLabListen = false;

/// ฉากห้อง 3D พร้อมแล้ว (ส่ง ready มาแล้วจาก WebView ตัวที่ mount อยู่ตอนนี้)
/// กลับเข้าหน้าช่วงงาน = ฉากโหลดใหม่ ~1-2 วินาที ระหว่างนั้นโชว์หน้าจอโหลดแทนพื้นเทา (ผู้ใช้ 2026-12-11)
final ValueNotifier<bool> _ptRoomReady = ValueNotifier(false);

/// state ของ ErRoom3D ตัวที่ส่ง ready ล่าสุด (ตัวใหม่ = ยังไม่พร้อม)
Object? _ptRoomReadyOf;

/// ทิศเลื่อนล่าสุดของหน้าผู้ป่วยมือถือ (+ = ขึ้น/หุบ) · ใช้ตัดสินตอนปล่อยมือ (snap แบบหน้า phase)
double _ptDetDir = 0.0;

/// เลื่อนครั้งนี้มาจากนิ้วผู้ใช้ (snap เฉพาะหลังปล่อยนิ้ว ไม่ snap ตอนแอนิเมชันของตัวเองจบ = กันวนค้าง)
bool _ptDetUser = false;

/// ปล่อยมือกลางทาง (ฉาก/โปรไฟล์หุบไม่สุด) = เลื่อนต่อจนสุดตามทิศที่ลาก แบบแผ่นหน้า phase
/// (ผู้ใช้ 2026-12-08 "behave การ collapse sliver เหมือนหน้านี้")
/// สัญญาณชีพอยู่นอกแฟ้มแท็บแล้ว (ผู้ใช้ 2026-12-09): snap เฉพาะช่วงฉาก + การ์ดโปรไฟล์
/// จุด snap = บนสุด หรือ หัวส่วนสัญญาณชีพชิดใต้แถบบน · ตั้งแต่สัญญาณชีพลงไป เลื่อนอิสระ (อ่านค่าได้)
void _ptDetSnap() {
  if (_ptDetScroll.positions.isEmpty) return;
  final pos = _ptDetScroll.positions.last;
  final ext = pos.maxScrollExtent;
  final o = pos.pixels;
  if (o <= 0.5 || o >= ext - 0.5) return;
  var a = ext;
  // จุด snap = ส่วนแรกใต้การ์ดโปรไฟล์: งานวันนี้ (ถ้ามี) ไม่งั้นสัญญาณชีพ
  // (ผู้ใช้ 2026-12-17 "ต้องแก้ sliver collapse ด้วย" · เดิม snap ข้ามงานวันนี้ไปสัญญาณชีพ)
  final ro = (_ptHasTasks ? _ptTaskSecKey : _ptVsSecKey)
      .currentContext
      ?.findRenderObject();
  if (ro is RenderBox && ro.attached && ro.hasSize) {
    a = (o +
            ro.localToGlobal(Offset.zero).dy -
            _ptDetBarBottom +
            _ptFoldTrim -
            _ptIdxH)
        .clamp(0.0, ext);
  }
  if (o >= a - 0.5) return;
  pos.animateTo(_ptDetDir > 0.0 ? a : 0.0,
      duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
}

/// สารบัญใต้แถบบน (ผู้ใช้ 2026-12-09 "index กดแล้วไป content นั้น ๆ"): หัวข้อแต่ละส่วน
/// น้ำหนัก · สัญญาณชีพ · เมนู (อาการสำคัญ/HPI แยกเป็นหน้าของตัวเอง ผู้ใช้ 2026-12-09)
/// + เมนูที่ใช้บ่อย (ผู้ใช้ 2026-12-11 "เพิ่มหัวข้อเมนูที่ใช้บ่อย")
const List<String> _ptIdxNames = [
  // งานวันนี้ (ผู้ใช้ 2026-12-17) · ผู้ป่วยที่ไม่มีงานวันนี้ = ไม่มีชิปนี้ (_ptHasTasks)
  'การดูแลผู้ป่วยวันนี้',
  'น้ำหนักและส่วนสูง',
  'สัญญาณชีพ',
  'เมนูที่ใช้บ่อย',
  'เมนูทั้งหมด',
];
// getter ยาวตามจำนวนหัวข้อ (ตัวแปร global สร้างครั้งเดียว เพิ่มหัวข้อแล้ว hot reload ไม่ขยาย)
final List<GlobalKey> _ptIdxKeyList = [];
List<GlobalKey> get _ptIdxKeys {
  while (_ptIdxKeyList.length < _ptIdxNames.length) {
    _ptIdxKeyList.add(GlobalKey());
  }
  return _ptIdxKeyList;
}

/// หน้าอาการสำคัญ + HPI บนมือถือ (เปิดจากไทล์ในเมนูทั้งหมด) · เลขหน้าเฉพาะมือถือ
const int _ptHxPage = 90;

/// หน้างานวันนี้บนมือถือ (เปิดจากการ์ดงานวันนี้ใต้โปรไฟล์) · เลขหน้าเฉพาะมือถือ
const int _ptTaskPage = 91;

/// หน้างานวันนี้: ประเภทงานที่กรอง (null = ทั้งหมด) · ปุ่มกรองขวาของแถบหัว
String? _ptTaskType;

/// ชิปสถานะหน้าการดูแลผู้ป่วยวันนี้: null = ทั้งหมด · 'late' = เลยเวลา · 'todo' = ยังไม่ได้ทำ (รวมที่เลยเวลา)
/// (ผู้ใช้ 2026-12-17 "เพิ่ม chip choice ให้เลือกว่า ที่เลยเวลา ที่ยังไม่ได้ทำ")
String? _ptTaskState;

/// ชิปสถานะค้างบนมีเงาเฉพาะตอนเนื้อหาลอดใต้ชิป (กฎ sticky pills: ไม่มีพื้นแถบ เงาตอนค้าง)
final ValueNotifier<bool> _ptTaskChipShadow = ValueNotifier<bool>(false);

/// การ์ดงานวันนี้บนหน้าผู้ป่วย: กองการ์ดกางอยู่
bool _ptStackOpen = false;

/// คัดลอกเนื้อหาแท็บที่เปิดในหน้าอาการสำคัญ/HPI (ตั้งโดย _ptHistory(full))
VoidCallback? _ptHxCopy;

/// เนื้อหาหน้าอาการสำคัญ/HPI เลื่อนลอดใต้แถบแท็บแล้ว (แสดงเงาใต้แถบ)
final ValueNotifier<bool> _ptHxShadow = ValueNotifier(false);

final ValueNotifier<int> _ptIdxOn = ValueNotifier(0);

/// แท็บที่เปิดในแฟ้มอาการสำคัญ/HPI (0 = อาการสำคัญ · 1 = HPI)
final ValueNotifier<int> _ptHxTab = ValueNotifier(0);
const double _ptIdxH = 46.0;

/// แถบบนตอนหุบเตี้ยลงเท่านี้ (สารบัญชิดแถวชื่อผู้ป่วย)
const double _ptFoldTrim = 12.0;

/// หน้าผู้ป่วยมือถือมีส่วนงานวันนี้ (ตั้งทุกครั้งที่ build) · ไม่มี = ไม่มีชิปและจุด snap ของส่วนนี้
bool _ptHasTasks = false;

/// ระยะแนวตั้งของหน้าผู้ป่วยมือถือ ชุดเดียวทั้งหน้า (ผู้ใช้ 2026-12-24 "check gap y consistency"):
/// จบส่วน → [_ptSecTop] → หัวข้อสูง [_ptSecHeadH] (ปุ่ม/ป้ายในแถวสูงไม่เกินนี้) → [_ptSecBot] → การ์ด
/// การ์ดถึงการ์ดข้ามหัวข้อ = 44 เสมอ · ไทล์ในส่วนเดียวกันห่าง [_ptTileGap]
const double _ptSecTop = 12.0,
    _ptSecHeadH = 28.0,
    _ptSecBot = 4.0,
    _ptTileGap = 8.0;

/// เส้นขอบของการ์ดทุกใบบนหน้าผู้ป่วยมือถือ (ขาว ขอบบาง มุม 16 ไม่มีเงา)
/// (ผู้ใช้ 2026-12-24 "outline inconsistency": เดิมมีแค่ไทล์ตัวเลขกับเมนู)
const Border _ptCardLine =
    Border.fromBorderSide(BorderSide(color: Color(0xFFDADCE0), width: 0.5));

/// แถวหัวข้อของส่วน: สูงคงที่ ข้อความอยู่กลาง
Widget _ptSecHead(Widget child) => SizedBox(
    height: _ptSecHeadH,
    child: Align(alignment: Alignment.centerLeft, child: child));

/// หัวส่วนงานวันนี้ (จุด snap แรกใต้การ์ดโปรไฟล์ เมื่อมีส่วนนี้)
final GlobalKey _ptTaskSecKey = GlobalKey();

/// ส่วนที่กำลังดู = หัวข้อสุดท้ายที่เลื่อนขึ้นถึงใต้สารบัญแล้ว
void _ptIdxSync() {
  var on = _ptHasTasks ? 0 : 1;
  for (var i = 0; i < _ptIdxNames.length; i++) {
    final ro = _ptIdxKeys[i].currentContext?.findRenderObject();
    if (ro is RenderBox && ro.attached && ro.hasSize) {
      if (ro.localToGlobal(Offset.zero).dy <=
          _ptDetBarBottom + _ptIdxH + 100.0) {
        on = i;
      }
    }
  }
  // เลื่อนสุดหน้าแล้ว = ส่วนสุดท้าย (หัวข้อสุดท้ายขึ้นไม่ถึงใต้สารบัญเพราะหน้าจบก่อน)
  if (_ptDetScroll.positions.isNotEmpty) {
    final pos = _ptDetScroll.positions.last;
    if (pos.pixels >= pos.maxScrollExtent - 2.0) on = _ptIdxNames.length - 1;
  }
  if (_ptIdxOn.value != on) _ptIdxOn.value = on;
}

/// กดสารบัญ = เลื่อนให้หัวข้อส่วนนั้นอยู่ใต้สารบัญพอดี
void _ptIdxGo(int i) {
  final ctx = _ptIdxKeys[i].currentContext;
  if (ctx == null) return;
  HapticFeedback.selectionClick();
  _ptIdxOn.value = i;
  if (i <= 2 && _ptDetScroll.positions.isNotEmpty) {
    // หัวข้อในส่วนหัว (งานวันนี้/น้ำหนัก/สัญญาณชีพ) = เลื่อนตัวนอก
    final pos = _ptDetScroll.positions.last;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox || !ro.attached) return;
    final dy = ro.localToGlobal(Offset.zero).dy;
    pos.animateTo(
        (pos.pixels + dy - (_ptDetBarBottom - _ptFoldTrim + _ptIdxH + 8.0))
            .clamp(0.0, pos.maxScrollExtent),
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic);
    return;
  }
  // หัวข้อในรายการเนื้อหา = เลื่อนรายการให้หัวข้ออยู่ใต้สารบัญพอดี (ผู้ใช้ 2026-12-11 "scroll to position ยังไม่แม่น")
  // เดิม ensureVisible ชิดขอบบนของรายการ = หัวข้อมุดใต้แถบบน/สารบัญที่ลอยทับ
  final sp = Scrollable.maybeOf(ctx)?.position;
  final ro = ctx.findRenderObject();
  if (sp == null || ro is! RenderBox || !ro.attached) return;
  final dy = ro.localToGlobal(Offset.zero).dy;
  final target = _ptDetBarBottom - _ptFoldTrim + _ptIdxH + 8.0;
  sp.animateTo((sp.pixels + dy - target).clamp(0.0, sp.maxScrollExtent),
      duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
}

/// หัวส่วนสัญญาณชีพ (จุด snap) · ขอบล่างแถบบน (พิกัดจอ)
final GlobalKey _ptVsSecKey = GlobalKey();
double _ptDetBarBottom = 0.0;

/// พื้นเทาระหว่างการ์ดหน้าผู้ป่วยมือถือ
const Color _ptPageGrey = Color(0xFFEEF0F3);

/// แถบแฟ้มแท็บใต้สัญญาณชีพ (ซ่อนไปก่อน ผู้ใช้ 2026-12-09) · เปิดคืน = true
const bool _ptFolderTabs = false;

/// โทนสีหน้าผู้ป่วยมือถือ: ขาว = _panel · surface = _panelSoft
/// (ผู้ใช้ 2026-12-09 ลอง #FCFBFF/#F1F1F3 แล้วให้ย้อนกลับเป็นสีเดิม)
const Color _ptWhite = _panel;
const Color _ptSurface = _panelSoft;

/// ย้อมภาพกรมท่าให้เป็นฟ้าพาสเทล: ตัวภาพ (104,120,168) → ฟ้า (165,200,245)
/// ส่วนขาวในภาพ (เท้า จอตาชั่ง ~245) คงเป็นขาว (ผู้ใช้ 2026-12-09) ภาพน้ำหนัก/ส่วนสูงบนมือถือ
const ColorFilter _ptPastelBlue = ColorFilter.matrix(<double>[
  0.64, 0, 0, 0, 98.5, //
  0, 0.44, 0, 0, 147.0,
  0, 0, 0.13, 0, 223.0,
  0, 0, 0, 1, 0,
]);

/// ไอคอนที่มาของจุดบนหุ่น = ไอคอนชุดเดียวกับรางขั้นตอน workflow แท็บเล็ต (Phosphor แบบทึบ)
/// CC = ประวัติ HPI · DX = วินิจฉัย · PE = ตรวจร่างกาย
Widget _ptSrcIcon(String src, {double size = 16.0, Color color = _blue}) {
  final key = switch (src) {
    'CC' => 'ประวัติ HPI',
    'DX' => 'วินิจฉัย',
    'PE' => 'ตรวจร่างกาย',
    _ => '',
  };
  final sol = _solarSteps[key];
  if (sol == null) {
    return Icon(Icons.place_outlined, size: size, color: color);
  }
  return _SolarIcon(key, size: size, stroke: 1.5, color: color, paths: sol.$2);
}

/// จุดบนหุ่นที่ hero หน้าผู้ป่วยมือถือกำลังซูม (null = ไม่ได้ซูม · ฉากเรืองแสงทุกจุดตามเดิม)
final ValueNotifier<String?> _ptFocusN = ValueNotifier(null);

/// มุมเอียงแบบ isometric ตอนซูมจุดบนหุ่น (ผู้ใช้ 2026-12-08): หมุนตัว + เอียง
const double _ptIsoSpin = 0.55, _ptIsoTilt = 0.3;

/// แถวการ์ดสลับผู้ป่วยบนฉาก (ปุ่มลูกศร ‹ › เลื่อนให้ใบที่เลือกอยู่ในจอ)
final ScrollController _ptPickCtl = ScrollController();
String? _ptPickLast;

/// เงาตัวหนังสือขาวบนฉาก 3D (อ่านออกบนพื้นสว่าง ผู้ใช้ 2026-12-04)
const List<Shadow> _ptTextShadow = [
  Shadow(color: Color(0x80000A1F), blurRadius: 8.0, offset: Offset(0.0, 1.0)),
];

/// กล้องฉากหน้าช่วงงานแนวตั้ง: มุมภาพแคบ (ซูมครึ่งตัว) + เลื่อนภาพให้ผู้ป่วยอยู่กลาง
/// (ผู้ใช้ 2026-12-04 "ต้องซูมกว่านี้ให้เห็นเพียงครึ่งตัว")
const double _ptSceneFov = 47.5;

/// ช่องฉากสูงกี่เท่าของหัวที่มองเห็น (จุดเล็งกล้อง = กลางช่อง = ขอบบนแผ่นรายชื่อ)
const double _ptSceneK = 2.4;
const double _ptSceneX = -163.0;

/// ฉากเตียงแนวตั้ง: เลื่อนจุดเล็งกล้อง (เมตร) ลบ = เตียงและจอมอนิเตอร์ไปทางขวาจอ พ้น headline
const double _ptBedShiftX = -0.6;

DateTime _ptFabAt = DateTime(2000);

/// ภาพรวมแนวตั้ง: แท็บ "สถิติ" เลือกอยู่ (false = ผู้ป่วย)
bool _ptStatsTab = false;

/// เมนูลัดใต้ hero กางอยู่ (ลูกศร ⌄ หุบ/กาง)
bool _ptMenuOpen = true;

/// เมนูตารางจากปุ่มลอย + (มือถือ) เปิดอยู่
final _ptAddOpen = ValueNotifier<bool>(false);

/// การ์ดที่กำลังขยายเป็นแผ่นกรอก (ตำแหน่งเริ่ม, ขั้น)
final _ptMorph = ValueNotifier<(Rect, int)?>(null);

/// ตำแหน่งการ์ดเมนูตรวจรักษา (สร้างใหม่ทุกครั้งที่กาง = เริ่มที่ขั้นแรกที่ยังไม่ครบ)
PageController _ptIntroPc = PageController(viewportFraction: 0.8);

/// ครั้งที่กางเมนูตรวจรักษา (เปลี่ยน = การ์ดเล่น appear ใหม่)
int _ptAddSeq = 0;

/// พยาบาล: ชุดเมนูที่เลือกหลังกด + (null = ยังไม่เลือก · 0 = เมนูพยาบาล · 1 = เมนูแพทย์)
/// (ผู้ใช้ 2026-12-11 "สำหรับพยบ กดปุ่มนี้แล้วให้เลือกก่อนว่าจะดูเมนูแพทย์หรือพยบ")
final ValueNotifier<int?> _ptAddKind = ValueNotifier(null);

/// แผ่นแนะนำการย่อหน้ากรอกแสดงไปแล้วในการเปิดแอปครั้งนี้
bool _ptPipHintDone = false;
DateTime _ptAddAt = DateTime(2000);

/// เมนูลัดกางแค่ไหน (0 หุบ · 1 กาง) ไล่ค่าตอนกดหุบ/กาง (ผู้ใช้ 2026-12-03 "ตอนหุบเมนูลัดไม่มี motion")
double _ptMenuK = 1.0;
int _ptMenuSeq = 0;

extension _TabsPortraitShellPart on _ErFlowHomeWidgetState {
  // ------------------------------------------------ หน้ารายละเอียดผู้ป่วย (มือถือ < 600)
  // ผู้ใช้ 2026-12-08 "ตามแผนเลย": แถบบน · ฉาก 3D บน · แผ่นเนื้อหา (แท็บเลื่อนแนวนอน) ล่าง
  // · ปุ่มบันทึกการตรวจลอยล่าง (แทนรางขั้นตอนขวา) · ขั้นตอนเปิดเต็มจอ

  void _ptDetGo(int i) {
    if (i == _detailTab) return;
    HapticFeedback.selectionClick();
    setState(() {
      FocusManager.instance.primaryFocus?.unfocus();
      _tabDir = _tabOrder(i) >= _tabOrder(_detailTab) ? 1 : -1;
      _detailTab = i;
      _markSeen(_caseP().hn, i);
      _orderEditing = null;
    });
    // สถานะหุบตามระยะเลื่อนจริง (เปลี่ยนหน้าตอนหัวหุบแล้ว = แถบบนยังเป็นแบบหุบ มีชื่อ + สารบัญ)
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _ptDetFold.value = _ptDetOff() >= _ptDetFoldAt);
  }

  Widget _ptDetailBody() {
    final p = _sceneSelected(_open!);
    final c = erCaseOf(p.hn);
    final mq = MediaQuery.of(context);
    // แถบสถานะเตี้ย (Android เช่น LG ~24–32) = เติมช่องหายใจ 8 ให้แถบบนไม่ชิดแถบสถานะ
    // iPhone แถบสถานะสูง (≥ 44) มีช่องว่างในตัวอยู่แล้ว (ผู้ใช้ 2026-12-09 "บน LG ชิด app bar")
    final top = mq.padding.top + (mq.padding.top < 40.0 ? 8.0 : 0.0);
    final inset = mq.padding.bottom;
    // แถบบนสูง 68 ให้หัวมีที่หายใจ (ผู้ใช้ 2026-12-08 "add room to breath")
    const barH = 68.0;
    _ptDetBarBottom = top + barH;
    // ความสูงฉาก cover = พอดี headline ที่สูงที่สุดของผู้ป่วยคนนี้ (ทุกจุดใช้ความสูงเดียว ไม่กระโดดตอนเปลี่ยนจุด)
    // + ห่างจุดบอกลำดับ 16 ถึงขอบบนรูปโปรไฟล์ (ผู้ใช้ 2026-12-08) + ส่วนรูปที่ล้นขึ้นมาจากแผ่น 30
    final plots = _ptPlots();
    final heroH = _ptHeroH(plots, mq.size.width);
    // เคสที่เปิด fast track = มีแท็บ Fast track (แบบรางซ้าย)
    _ftRailOn = _ftOf(p.hn).isNotEmpty;
    if (!_ftRailOn && _detailTab == _ftTab) _detailTab = 0;
    // แถบสถานะของหน้าผู้ป่วยเอง (ตัวเข้ม): เดิมไม่มี = ค้างค่าจากหน้าก่อน
    // (hero หน้าย่อยกรมท่าตั้งขาวไว้ กลับมาแล้วไอคอนขาวบนพื้นขาว) · หน้าย่อย/แผ่นกรอกทับด้วยค่าของตัวเอง
    return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Stack(children: [
          // ฉาก 3D ตัวเดิม (ไม่สร้าง WebView ใหม่) · ที่ตายตัว แผ่นเนื้อหาเลื่อนขึ้นทับเมื่อหุบ
          // หุ่นเยื้องขวามาก (ผู้ใช้ 2026-12-08 "ขยับ model ไปทางขวาเยอะ ๆ"): ช่องฉากเลื่อนขวา
          // ซ้ายว่างให้ headline · ส่วนที่ล้นขอบขวาถูกตัดโดยจอ
          // ฉากยาวขึ้นไปใต้แถบบน (แถบบนโปร่ง · ผู้ใช้ 2026-12-08)
          Positioned(
            left: _ptDetSceneDx,
            right: -_ptDetSceneDx,
            top: 0.0,
            height: top + barH + heroH + 24.0,
            child:
                // แผ่นกรอกย่อ = ฉากกลับมาที่หัวหน้าผู้ป่วย (ฉากเดียวย้ายช่อง ไม่สร้างใหม่) ผู้ใช้ 2026-12-08
                _SceneSlot(
                    id: 'detail',
                    on: _detail &&
                        !_studioOn &&
                        (!_speechOpen || _ptWfMini.value)),
          ),
          // ม่านสีพื้นฉากฝั่งซ้าย (หุ่นไม่บังข้อความ) คลุมตั้งแต่ขอบบนจอ ให้ต่อเนื่องทั้งฉาก ไม่มีรอยต่อใต้แถบบน
          Positioned(
            left: 0.0,
            right: 0.0,
            top: 0.0,
            height: top + barH + heroH + 24.0,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0xF2F1F3F4),
                      Color(0xD9F1F3F4),
                      Color(0x00F1F3F4)
                    ],
                    stops: [0.0, 0.45, 0.64],
                  ),
                ),
              ),
            ),
          ),
          // ทั้งหน้าเลื่อนเป็นชุดเดียว (ผู้ใช้ 2026-12-08 "motion และ behave การ collapse"):
          // ฉาก (headline) → การ์ดโปรไฟล์ → แท็บแฟ้มค้างใต้แถบบน → เนื้อหาแท็บ · ฉาก 3D อยู่กับที่ด้านหลัง
          Positioned(
            left: 0.0,
            right: 0.0,
            top: top + barH,
            bottom: 0.0,
            child: NotificationListener<ScrollNotification>(
              // ระหว่างลากเลื่อน = ซ่อนแถบปุ่มล่าง · หยุดเลื่อน = แสดงกลับ (ผู้ใช้ 2026-12-08)
              onNotification: (n) {
                if (n.metrics.axis != Axis.vertical) return false;
                if (n is ScrollUpdateNotification) {
                  _ptIdxSync();
                  final d0 = n.scrollDelta ?? 0.0;
                  if (d0.abs() > 0.5) _ptDetDir = d0;
                  if (n.dragDetails != null) _ptDetUser = true;
                }
                if (n is ScrollUpdateNotification && n.dragDetails != null) {
                  final d = n.scrollDelta ?? 0.0;
                  if (d.abs() > 2.0) {
                    _ptDetBarShow?.cancel();
                    _ptDetBarHide.value = true;
                  }
                } else if (n is ScrollEndNotification) {
                  // หยุดกลางทาง = ไปต่อจนสุด (หลังเฟรม ไม่เริ่มแอนิเมชันกลางการแจ้งเตือน)
                  // เฉพาะหลังนิ้วลาก: แอนิเมชัน snap จบก็ส่ง ScrollEnd ถ้า snap ซ้ำจะวนทุกเฟรมจนเลื่อนไม่ได้
                  if (_ptDetUser) {
                    _ptDetUser = false;
                    WidgetsBinding.instance
                        .addPostFrameCallback((_) => _ptDetSnap());
                  }
                  _ptDetBarShow?.cancel();
                  _ptDetBarShow = Timer(const Duration(milliseconds: 450),
                      () => _ptDetBarHide.value = false);
                }
                return false;
              },
              child: _ptDetScrollView(p, c, plots, heroH, top, barH, inset),
            ),
          ),
          Positioned(
              left: 0.0,
              right: 0.0,
              top: 0.0,
              child: _ptDetTop(p, c, top, barH)),
          // เมนูจากหน้าหลัก = เปิดเป็นหน้าเต็มจอจริง เลื่อนเข้าจากขวา (ผู้ใช้ 2026-12-09 "กดแล้วเข้าอีกหน้าจริง ๆ")
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, a) => SlideTransition(
                position: Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
                    .animate(a),
                child: child,
              ),
              child: _detailTab == 0
                  ? const SizedBox.shrink(key: ValueKey('pt-sub-none'))
                  : KeyedSubtree(
                      key: ValueKey('pt-sub-$_detailTab'),
                      child: _ptSubPage(p, top),
                    ),
            ),
          ),
          // ปุ่มลอยปุ่มเดียว มุมขวาล่าง (ผู้ใช้ 2026-12-09 เอา pill + ⋮ ออก) · แสดงตลอด ไม่ซ่อนตอนเลื่อน
          // แตะ = กางเมนูตารางขั้นตอนบันทึกข้างปุ่ม · + หมุนเป็น × (ผู้ใช้ 2026-12-10 "เอาแบบนี้")
          if (!_speechOpen && !_viewOnly)
            Positioned.fill(
                key: const ValueKey('pt-fab-layer'),
                child: _ptFabLayer(math.max(20.0, inset + 4.0), top)),
          // แผ่นกรอก workflow (compact mode ผู้ใช้ 2026-12-08): เต็ม = ขึ้นเกือบเต็มจอ · ย่อ = เหลือแถบหัวล่างจอ
          // ย่อแล้วหน้าผู้ป่วยข้างหลังเลื่อน/สลับแท็บดูประวัติได้ · ฟอร์มยังอยู่ (เลื่อนแผ่นลงนอกจอ ไม่สร้างใหม่)
          if (_speechOpen)
            Positioned.fill(
              // key: เลเยอร์ก่อนหน้าถูกถอดตอน morph จบ แผ่นกรอกต้องไม่ถูกจับคู่ผิดช่องแล้วสร้างใหม่
              key: const ValueKey('pt-speech-layer'),
              child: LayoutBuilder(builder: (context, box) {
                // มือถือ = หน้าใหม่เต็มจอ (ไม่ใช่แผ่นล่าง) เลื่อนเข้าจากขวา (ผู้ใช้ 2026-12-10)
                const fullTop = 0.0;
                final sheetH = box.maxHeight;
                return ValueListenableBuilder<bool>(
                  valueListenable: _ptWfMini,
                  builder: (context, mini, child) => Stack(children: [
                    // ม่านหลังแผ่นเต็ม (แตะ = ย่อ) · ย่อแล้วไม่มีม่าน แตะหน้าหลังได้
                    IgnorePointer(
                      ignoring: mini,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _ptWfMini.value = true),
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 260),
                          opacity: mini ? 0.0 : 1.0,
                          child: const ColoredBox(
                              color: Color(0x33000000),
                              child: SizedBox.expand()),
                        ),
                      ),
                    ),
                    // ย่อ = แผ่นเลื่อนพ้นจอทั้งแผ่น (ฟอร์มยังอยู่ ไม่สร้างใหม่) แทนที่ด้วยแคปซูลลอย
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 360),
                      curve: Curves.easeOutCubic,
                      left: 0.0,
                      right: 0.0,
                      top: mini ? box.maxHeight + 24.0 : fullTop,
                      height: sheetH,
                      child: IgnorePointer(
                        ignoring: mini,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 1.0, end: 0.0),
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOutCubic,
                          child: child!,
                          builder: (context, v, child) => FractionalTranslation(
                              translation: Offset(v, 0.0), child: child),
                        ),
                      ),
                    ),
                    // แคปซูลกำลังกรอก (แบบ mini player): ไอคอนขั้น + วงความคืบหน้า · ชื่อขั้น + สถานะ · ปุ่มขยาย
                    Positioned(
                      left: 16.0,
                      right: 16.0,
                      bottom: 12.0 + inset,
                      child: IgnorePointer(
                        ignoring: !mini,
                        child: AnimatedSlide(
                          duration: const Duration(milliseconds: 360),
                          curve: Curves.easeOutBack,
                          offset: mini ? Offset.zero : const Offset(0.0, 1.6),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 200),
                            opacity: mini ? 1.0 : 0.0,
                            // จอกว้าง (iPad แนวตั้ง) กว้างไม่เกิน 560 กลางจอ เท่าแถบเมนูล่าง (ผู้ใช้ 2026-12-16 "จำกัด max width")
                            child: Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 560.0),
                                child: _ptWfCapsule(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ]),
                  // บอกฟอร์มข้างในว่าอยู่ในโครงหน้ามือถือ (iPad แนวตั้งใช้โครงมือถือ แต่จอกว้างเกิน 600)
                  child: _PtPhoneShell(
                      on: _ptPhone, child: _ptWorkflowPage(top, inset)),
                );
              }),
            ),
          // เส้นเวลา (กว้าง 268 พอดีจอ) · ลิ้นชักจากขอบขวา แตะพื้นที่ว่างเพื่อปิด
          if (_timelineOpen)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _timelineOpen = false),
                child: const ColoredBox(color: Color(0x33000000)),
              ),
            ),
          Positioned(
            top: top,
            bottom: 0.0,
            right: 0.0,
            child: IgnorePointer(
              ignoring: !_timelineOpen,
              child: AnimatedSlide(
                // ปิดแล้วเลื่อนพ้นจอเกินเงา (เงาลิ้นชักไม่ลอดเป็นแถบเทาที่ขอบขวา)
                offset: _timelineOpen ? Offset.zero : const Offset(1.25, 0.0),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOutCubic,
                child: _detailTimeline(),
              ),
            ),
          ),
          // บันทึกส่งต่อ (F9): แท็บเล็ตแนวตั้ง = แผงกว้าง 440 ย่อให้พอดีจอ
          // มือถือ = หน้าเต็มจอแบบหน้ากรอกของ workflow (hero กรมท่าคลุมแถบสถานะ) เลื่อนขึ้นจากล่าง
          // (เดิม bottom sheet ห่างแถบสถานะ 8 ผู้ใช้ 2026-12-15 · 2026-12-16 "flow บันทึกส่งต่อยังไม่ mobile")
          // มือถือ = เปิดเป็นหน้าใหม่ (ไม่มีพื้นมืด แตะข้างนอกไม่มี) · แท็บเล็ต = ลิ้นชัก แตะพื้นหลังเพื่อปิด
          if (_f9Open && !_ptPhone)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _f9Close,
                child: const ColoredBox(color: Color(0x33000000)),
              ),
            ),
          Positioned(
            top: _ptPhone ? 0.0 : top,
            bottom: 0.0,
            left: 0.0,
            right: 0.0,
            child: IgnorePointer(
              ignoring: !_f9Open,
              child: AnimatedSlide(
                // มือถือ: เลื่อนเข้าจากขวาเต็มจอแบบเปิดหน้าใหม่ (ผู้ใช้ 2026-12-16 "page structure as a new page")
                offset: _f9Open
                    ? Offset.zero
                    : _ptPhone
                        ? const Offset(1.0, 0.0)
                        : const Offset(1.25, 0.0),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOutCubic,
                child: _ptPhone
                    ? _f9DrawerPanel()
                    : LayoutBuilder(builder: (context, box) {
                        final k = math.min(1.0, box.maxWidth / 440.0);
                        return FittedBox(
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: 440.0,
                            height: box.maxHeight / k,
                            child: _f9DrawerPanel(),
                          ),
                        );
                      }),
              ),
            ),
          ),
          // มือถือ: แผ่นเลือกเทมเพลตชุดคำสั่ง (ผู้ใช้ 2026-12-15 "เปลี่ยนเป็น bottom sheet") แบบเดียวกับแผ่น F9
          if (_ptPhone && _speechOpen) ...[
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_soTplSheet,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _soPickSheetClose,
                  child: AnimatedOpacity(
                    opacity: _soTplSheet ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 300),
                    child: const ColoredBox(color: Color(0x33000000)),
                  ),
                ),
              ),
            ),
            Positioned(
              key: const ValueKey('so-tpl-sheet'),
              top: top + 8.0,
              bottom: 0.0,
              left: 0.0,
              right: 0.0,
              child: IgnorePointer(
                ignoring: !_soTplSheet,
                child: AnimatedSlide(
                  offset: _soTplSheet ? Offset.zero : const Offset(0.0, 1.1),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOutCubic,
                  child: _soPickSheetPanel(),
                ),
              ),
            ),
            // แผ่นตะกร้าคำสั่ง (แตะปุ่มลอยตะกร้า)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_soCartOpen,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _soCartClose,
                  child: AnimatedOpacity(
                    opacity: _soCartOpen ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 300),
                    child: const ColoredBox(color: Color(0x33000000)),
                  ),
                ),
              ),
            ),
            Positioned(
              key: const ValueKey('so-cart-sheet'),
              top: top + 8.0,
              bottom: 0.0,
              left: 0.0,
              right: 0.0,
              child: IgnorePointer(
                ignoring: !_soCartOpen,
                child: AnimatedSlide(
                  offset: _soCartOpen ? Offset.zero : const Offset(0.0, 1.1),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOutCubic,
                  child: _soCartSheetPanel(),
                ),
              ),
            ),
            // กล่องคำแนะนำครั้งแรกที่เพิ่มรายการ ชี้ปุ่มคำสั่งที่เลือก (ผู้ใช้ 2026-12-15) บนสุด
            const Positioned.fill(
                key: ValueKey('so-tip-layer'), child: _SoTipLayer()),
          ],
        ]));
  }

  /// ความสูงฉาก cover ของหน้าผู้ป่วยมือถือ: บน 16 + headline สูงสุด + 16 + รูปโปรไฟล์ล้นขึ้นมา 30
  /// headline = บรรทัดที่มา 26 + หัวข้อ (≤ 2 บรรทัด) + 4 + คำอธิบาย (≤ 3 บรรทัด) + จุดบอกลำดับ 16
  double _ptHeroH(List<_PtPlot> plots, double screenW) {
    final w = screenW * 0.52;
    double h(String t, TextStyle st, int lines) {
      final tp = TextPainter(
        text: TextSpan(text: t, style: st),
        maxLines: lines,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: w);
      final v = tp.height;
      tp.dispose();
      return v;
    }

    var tallest = 0.0;
    for (final x in plots) {
      final v = 26.0 +
          h(x.title, _pt(22.0, color: _inkTitle).copyWith(height: 1.3), 2) +
          4.0 +
          h(x.sub, _pt(13.0, color: _ink2), 3) +
          (plots.length > 1 ? 16.0 : 0.0);
      if (v > tallest) tallest = v;
    }
    return math.max(150.0, 16.0 + tallest + 16.0);
  }

  /// ระยะเลื่อนช่องฉากไปขวา (หน้าผู้ป่วยมือถือ)
  double get _ptDetSceneDx => MediaQuery.sizeOf(context).width * 0.34;

  /// จุดบนหุ่นที่จะเล่นซูมทีละจุด (ชุดเดียวกับป้ายบนหุ่นแท็บเล็ต: CC ขึ้นก่อน ≤ 3 + หมุด PE)
  /// ชนิดที่แสดง = ค่าเริ่มต้นของเคส (CC + ชนิดที่มีจุด)
  List<_PtPlot> _ptPlots() {
    final c = _case;
    final ccText = c.cc.toLowerCase();
    bool inCc(ErBodyTarget t) =>
        t.hit.isNotEmpty && ccText.contains(t.hit.toLowerCase());
    final targets = [...erBodyTargets(c)]
      ..sort((a, b) => (inCc(a) ? 0 : 1).compareTo(inCc(b) ? 0 : 1));
    final all = <_PtPlot>[];
    final used = <String>{};
    for (final t in targets) {
      if (all.length >= 3) break;
      if (!used.add(t.code)) continue;
      final cc = _clyCcPhrase(t);
      final src = cc != null ? 'CC' : _clySource(t);
      final hit = t.hit.toLowerCase();
      final dx = c.dx
          .where((d) => hit.isNotEmpty && d.text.toLowerCase().contains(hit))
          .firstOrNull;
      all.add(_PtPlot(
        src: src,
        // DX = ชื่อการวินิจฉัยเต็ม (ไม่ตัดสั้นแบบป้ายข้างหุ่น) · คำอธิบาย = อวัยวะ/ส่วนที่เกี่ยวข้อง
        title: (src == 'CC' ? _ptClause(c.cc, t.hit) : null) ??
            (src == 'DX' ? dx?.text.split('(').first.trim() : null) ??
            cc ??
            _clyLabelText(t),
        // หัวข้อเป็นข้อความเดียวกับอาการสำคัญทั้งประโยค = ไม่พูดซ้ำ
        sub: src != 'CC'
            ? t.th
            : _ptClause(c.cc, t.hit)?.trim() == c.cc.trim()
                ? ''
                : c.cc,
        code: t.code,
        focus: _ptFocusOf(t),
        open: () => _openSymPane(t),
      ));
    }
    // หมุดที่ปักในภาพการตรวจร่างกาย: เล็งจุดบนผิวตรง ๆ
    final seen = <String>{};
    final shots = _peShots[c.hn] ?? const <_PeShot>[];
    for (final x in shots.reversed) {
      for (final st in x.d3) {
        final pts = st['pts'] as List?;
        final r = st['region'] as String?;
        if (pts?.length != 1 || r == null || !seen.add(r)) continue;
        var note = '';
        final photos = <Uint8List>[];
        for (final y in shots) {
          final log = y.noteLogBy[r];
          if (log != null && log.isNotEmpty) note = log.last.$1;
          if (note.isEmpty) note = y.notesBy[r] ?? '';
          photos.addAll(y.attachBy[r] ?? const <Uint8List>[]);
        }
        final where = _peName(r);
        // หัวข้อ = สิ่งที่พบ (วลีแรกของบันทึก เช่น "ต้นขาขวาผิดรูป บวม") · คำอธิบาย = ส่วนที่เหลือ
        final line = note.trim().split('\n').first;
        final (head, rest) = _ptLead(line);
        all.add(_PtPlot(
          src: 'PE',
          title:
              head ?? (st['label'] == null ? where : '${_peLabel(st)}$where'),
          sub: head == null ? where : (rest.isEmpty ? where : rest),
          code: 'pin:${st['id']}',
          photos: photos,
          // เล็งด้วยกระดูกของบริเวณ (เล็งจุดบนผิวตรง ๆ หมุนตัวไม่ได้) + มุม isometric
          focus: {
            ..._ptFocusId(_peRegions[r]?.$2 ?? r),
            'zoom': _peRegions[r]?.$3 ?? 0.7,
            'spin': _ptIsoSpin,
            'tilt': _ptIsoTilt,
          },
          open: _peOpenStudio,
        ));
      }
    }
    if (_bodyTagsHn != c.hn) {
      _bodyTagsHn = c.hn;
      _bodyTags
        ..clear()
        ..addAll({
          'CC',
          if (all.any((x) => x.src == 'DX')) 'DX',
          if (all.any((x) => x.src == 'PE')) 'PE',
        });
    }
    return [
      for (final x in all)
        if (_bodyTags.contains(x.src)) x
    ];
  }

  /// หัวข้อ headline ของจุด: วลีในอาการสำคัญที่พูดถึงตำแหน่งนั้นตรง ๆ (ผู้ใช้ 2026-12-08 "เห็นแล้วรู้เลยว่าเป็นอะไรที่จุดนั้น")
  /// เช่น "ศีรษะกระแทกพื้น" · "ปวดต้นขาขวามาก ต้นขาผิดรูป" · ไม่เจอ = null (ใช้ป้ายเดิม)
  String? _ptClause(String text, String hit) {
    if (hit.isEmpty) return null;
    final h = hit.toLowerCase();
    final hits = [
      for (final w in text.split(RegExp(r'[\s,]+')))
        if (w.isNotEmpty && w.toLowerCase().contains(h)) w
    ];
    if (hits.isEmpty) return null;
    final two = hits.take(2).join(' ');
    final out = two.length <= 32 ? two : hits.first;
    return out.length > 32 ? '${out.substring(0, 31)}…' : out;
  }

  /// วลีนำของบันทึก (หัวข้อสั้น ≤ 24 ตัว): วลีแรก + วลีถัดไปถ้ายังสั้นและไม่ใช่ตัวเลข/ขนาด
  /// คืน (หัวข้อ, ข้อความที่เหลือ) · ว่าง = (null, '')
  (String?, String) _ptLead(String text) {
    final ws = [
      for (final w in text.trim().split(RegExp(r'\s+')))
        if (w.isNotEmpty) w
    ];
    if (ws.isEmpty) return (null, '');
    var n = 1;
    var head = ws.first;
    while (n < ws.length &&
        !RegExp(r'\d').hasMatch(ws[n]) &&
        '$head ${ws[n]}'.length <= 24) {
      head = '$head ${ws[n]}';
      n++;
    }
    if (head.length > 32) head = '${head.substring(0, 31)}…';
    return (head, ws.skip(n).join(' '));
  }

  /// มุมกล้องของจุดบนหุ่น (กระดูกในโครงหุ่น + ระยะซูม) ตามชื่อส่วนของเป้าหมาย
  Map<String, Object?> _ptFocusOf(ErBodyTarget t) => {
        ..._ptFocusId(t.id, organ: t.kind == ErBodyKind.organ, side: t.side),
        'spin': _ptIsoSpin,
        'tilt': _ptIsoTilt,
      };

  Map<String, Object?> _ptFocusId(String raw,
      {bool organ = false, String? side}) {
    final id = raw.toLowerCase();
    final sd = side == 'l' ||
            id.endsWith('_l') ||
            id.startsWith('l-') ||
            id.startsWith('bl') ||
            id == 'luq' ||
            id == 'llq'
        ? 'L'
        : 'R';
    bool any(List<String> ks) => ks.any(id.contains);
    if (organ) {
      for (final (oid, _, f) in _peOrgans) {
        if (oid == id) return f;
      }
    }
    if (any(['skull', 'head', 'brain', 'face', 'eye'])) {
      return {'a': 'Head', 'zoom': 0.6};
    }
    if (any(['cspine', 'throat', 'neck'])) {
      return {'a': 'Head', 'b': 'Chest', 't': 0.6, 'zoom': 0.6};
    }
    if (any(['clavicle', 'shoulder', 'collar'])) {
      return {'a': 'Collar.$sd', 'zoom': 0.65};
    }
    if (any(['humerus', 'arm_'])) {
      return {'a': 'Collar.$sd', 'b': 'Forearm.$sd', 't': 0.5, 'zoom': 0.7};
    }
    if (any(['forearm', 'radius', 'ulna', 'elbow'])) {
      return {'a': 'Forearm.$sd', 'zoom': 0.65};
    }
    if (any(['hand', 'wrist', 'palm', 'finger'])) {
      return {'a': 'Palm.$sd', 'zoom': 0.55};
    }
    if (any(['femur', 'thigh', 'hip'])) {
      return {'a': 'Pelvis', 'b': 'Shin.$sd', 't': 0.5, 'zoom': 0.75};
    }
    if (any(['knee', 'tibia', 'shin', 'leg'])) {
      return {'a': 'Shin.$sd', 'zoom': 0.7};
    }
    if (any(['ankle', 'foot', 'toe', 'heel'])) {
      return {'a': 'Foot.$sd', 'zoom': 0.55};
    }
    if (any(['pelvis', 'suprapubic', 'groin', 'bladder', 'sacrum'])) {
      return {'a': 'Pelvis', 'zoom': 0.8};
    }
    if (any(['chest', 'rib', 'tspine', 'lung', 'heart', 'breast'])) {
      return {'a': 'Chest', 'zoom': 0.75};
    }
    // ท้อง (epigastric ruq luq rlq llq abdomen) · หลังส่วนล่าง
    return {'a': 'Belly', 'zoom': 0.8};
  }

  /// อ่านต่อของจุดบนหุ่น (ผู้ใช้ 2026-12-08): ครึ่งจอ · ภาพประกอบตามที่มา · ปุ่ม "เข้าใจแล้ว"
  /// ภาพ: อาการสำคัญ = คลิปบอร์ด · การวินิจฉัย = เอกสาร ICD · ตรวจร่างกาย = ภาพห้องตรวจ
  Future<void> _ptPlotRead(_PtPlot x) {
    final art = switch (x.src) {
      'DX' => const _IcdPaperArt(),
      'PE' => const _ExamHero(),
      _ => const _CcArt(),
    };
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.0))),
      builder: (ctx) {
        final inset = MediaQuery.of(ctx).padding.bottom;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.5,
          minChildSize: 0.35,
          maxChildSize: 0.92,
          snap: true,
          snapSizes: const [0.5],
          builder: (c, sc) => Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: SingleChildScrollView(
                controller: sc,
                padding: EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 96.0 + inset),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8.0),
                      Center(
                        child: Container(
                          width: 36.0,
                          height: 4.0,
                          decoration: BoxDecoration(
                            color: const Color(0xFFDADCE0),
                            borderRadius: BorderRadius.circular(100.0),
                          ),
                        ),
                      ),
                      // หัว: หัวข้ออย่างเดียว (ไม่มีบรรทัดที่มา) · เว้นขวาให้ภาพ hero ที่ลอยล้นขอบบน
                      Padding(
                        padding: const EdgeInsets.only(top: 28.0, right: 120.0),
                        child: Text(x.title,
                            style: _t(20.0, color: _inkTitle)
                                .copyWith(height: 1.3)),
                      ),
                      const SizedBox(height: 12.0),
                      Text(x.sub,
                          style: _t(14.5, color: _ink).copyWith(height: 1.55)),
                    ]),
              ),
            ),
            // ภาพ hero ลอยล้นขอบบนของ sheet (top offset) แบบแผ่นแพ้ยา/โรคประจำตัว
            Positioned(
              right: 16.0,
              top: -34.0,
              width: 124.0,
              height: 108.0,
              child: IgnorePointer(child: art),
            ),
            // ปุ่มลอยล่าง (กฎ footer): ปุ่มเดียว ข้อความล้วน
            Positioned(
              left: 20.0,
              right: 20.0,
              bottom: 12.0 + inset,
              child: _navBtn('เข้าใจแล้ว', Icons.check_rounded,
                  () => Navigator.of(ctx).pop()),
            ),
          ]),
        );
      },
    );
  }

  /// คำอธิบายฉากหน้าผู้ป่วยมือถือ (FYI): ที่มาของจุด · วิธีอ่าน · การแตะ
  /// โครงเดียวกับคำอธิบายแนวโน้ม (_ovTrendInfo) · กรอบไอคอนฟ้าอ่อน ไอคอนกรมท่า
  Future<void> _ptPlotInfo() {
    HapticFeedback.selectionClick();
    Widget sec(Widget ic, String title, List<String> lines) => Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 32.0,
              height: 32.0,
              decoration: const BoxDecoration(
                  color: Color(0xFFDBE5FC), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: ic,
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: _t(15.0, color: _inkTitle)),
                    const SizedBox(height: 4.0),
                    for (final l in lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3.0),
                        child: Text(l, style: _t(13.0, color: _ink2)),
                      ),
                  ]),
            ),
          ]),
        );
    final dc = DraggableScrollableController();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => DraggableScrollableSheet(
        controller: dc,
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.92,
        snap: true,
        snapSizes: const [0.6],
        builder: (c, sc) => Column(children: [
          const SizedBox(height: 8.0),
          Container(
            width: 36.0,
            height: 4.0,
            decoration: BoxDecoration(
              color: const Color(0xFFDADCE0),
              borderRadius: BorderRadius.circular(100.0),
            ),
          ),
          const SizedBox(height: 8.0),
          Expanded(
            child: _ptSheetFooter(ctx, dc,
                sc: sc,
                content: SingleChildScrollView(
                  controller: sc,
                  padding: const EdgeInsets.fromLTRB(22.0, 8.0, 22.0, 100.0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('ที่มาของตำแหน่งบนหุ่นจำลอง',
                            style: _t(18.0, color: _inkTitle)),
                        const SizedBox(height: 4.0),
                        Text(
                            'ระบบระบุตำแหน่งจากข้อมูลที่บันทึกในเวชระเบียนของผู้ป่วยรายนี้ เพื่อใช้ประกอบการพิจารณาเท่านั้น มิใช่การวินิจฉัย',
                            style: _t(13.0, color: _ink3)),
                        const SizedBox(height: 18.0),
                        sec(_ptSrcIcon('CC', size: 18.0), 'อาการสำคัญ', [
                          'ตำแหน่งที่ระบุในอาการสำคัญ แสดงสูงสุด 3 ตำแหน่ง',
                          'หัวข้อแสดงข้อความจากอาการสำคัญที่กล่าวถึงตำแหน่งนั้น',
                        ]),
                        sec(_ptSrcIcon('DX', size: 18.0), 'การวินิจฉัย', [
                          'อวัยวะหรือกระดูกที่ระบุในการวินิจฉัยหรือผลการตรวจทางรังสีวิทยา',
                        ]),
                        sec(_ptSrcIcon('PE', size: 18.0), 'ตรวจร่างกาย', [
                          'ตำแหน่งที่บันทึกไว้ในภาพการตรวจร่างกาย พร้อมผลการตรวจที่พบ',
                          'กรณีมีภาพถ่ายแนบ จะแสดงภาพย่อบนหุ่นจำลองบริเวณตำแหน่งดังกล่าว',
                        ]),
                        sec(
                            const Icon(Icons.visibility_outlined,
                                size: 18.0, color: _blue),
                            'การแสดงผล',
                            [
                              'บริเวณที่กำลังแสดงจะปรากฏเป็นสีจริง ส่วนอื่นของหุ่นจำลองจะแสดงเป็นสีเทา',
                              'ระบบแสดงทีละตำแหน่ง ตำแหน่งละ 6 วินาที สามารถแตะจุดใต้หัวข้อเพื่อเลือกตำแหน่งที่ต้องการ',
                              'แตะหัวข้อเพื่อดูรายละเอียดของตำแหน่งนั้น',
                            ]),
                      ]),
                )),
          ),
        ]),
      ),
    );
  }

  /// แถบบน: กลับ · ชื่อ + HN/เตียง · สายรัด ESI · บันทึกส่งต่อ (ไอคอน)
  Widget _ptDetTop(_P p, ErCase c, double top, double barH) {
    // แบบภาพอ้างอิง: ไม่มีแถบชื่อ · ปุ่มวงกลมลอยบนภาพ cover (ชื่อ/ESI ย้ายไปโปรไฟล์ต้นแผ่น)
    Widget round(IconData ic, VoidCallback onTap) => _Press(
          radius: 100.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              width: 40.0,
              height: 40.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.85),
                border: Border.all(color: const Color(0x1A000000), width: 0.5),
              ),
              child: Icon(ic, size: 22.0, color: _ink),
            ),
          ),
        );
    // หุบแผ่น (เลื่อนเนื้อหา) = แถบบนขาวทึบ + ชื่อผู้ป่วยต่อด้วยสายรัด ESI (ผู้ใช้ 2026-12-08)
    return ValueListenableBuilder<bool>(
      valueListenable: _ptDetFold,
      builder: (context, fold, _) => AnimatedBuilder(
        // พื้นแถบบนทึบขึ้นตามระยะเลื่อน: เริ่มทึบเมื่อเนื้อหาเข้าใกล้ใต้แถบ (ไม่ให้การ์ดลอดใต้แถบโปร่ง)
        animation: _ptDetScroll,
        builder: (context, child) {
          final off = _ptDetOff();
          final k = ((off - (_ptDetHeroH - 48.0)) / 40.0).clamp(0.0, 1.0);
          // เงาบาง ๆ ใต้แถบเมื่อเนื้อหาเลื่อนเข้าใต้แถบ (ผู้ใช้ 2026-12-09 "subtle shadow")
          // สารบัญขึ้นพร้อมชื่อผู้ป่วยบนแถบบน (ผู้ใช้ 2026-12-09 "แสดงพร้อม app header ไม่ใช่อยู่ตลอด")
          // เงาบาง ๆ ใต้ผืนขาว (แถบบน + สารบัญ)
          return DecoratedBox(
              decoration: BoxDecoration(
                color: _panel.withValues(alpha: k),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF1F2A44)
                          .withValues(alpha: fold ? 0.06 * k : 0.0),
                      blurRadius: 10.0,
                      offset: const Offset(0.0, 2.0)),
                ],
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                child!,
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  // สารบัญเฉพาะหน้าหลัก (หน้าย่อย เช่น อาการสำคัญ/HPI ไม่มีหัวข้อให้กระโดด)
                  child: fold && _detailTab == 0
                      ? SizedBox(height: _ptIdxH, child: _ptIdxBar())
                      : const SizedBox(width: double.infinity),
                ),
              ]));
        },
        // แถบหุบ (มีสารบัญ) เตี้ยลง ชิปไม่ห่างแถวชื่อ (ผู้ใช้ 2026-12-09 "ดูห่างกันจัง")
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          color: Colors.transparent,
          padding: EdgeInsets.fromLTRB(16.0, top, 16.0, 0.0),
          height: top + barH - (fold && _detailTab == 0 ? _ptFoldTrim : 0.0),
          child: Stack(clipBehavior: Clip.none, children: [
            // สายรัด ESI isometric ใหญ่ ล้นมุมขวาบน แบบการ์ดโปรไฟล์ (ผู้ใช้ 2026-12-09 "เอาใหญ่ ๆ ล้น ๆ")
            // ขึ้นพร้อมชื่อผู้ป่วยตอนแถบหุบ
            if (p.esi != null)
              // ตำแหน่ง/ขนาดเดียวกับสายบนการ์ดโปรไฟล์ (ผู้ใช้ 2026-12-09 "ใกล้ ๆ กัน จะได้ seamless")
              // ขอบขวาเนื้อหาแถบ = ขอบขวาการ์ดโปรไฟล์ · ตัดที่ขอบเดียวกัน (top -8 ≈ กลางแถวชื่อ)
              // ไม่ตัด เห็นสายทั้งเส้น (ผู้ใช้ 2026-12-09 "ไม่เอาโดนตัด")
              Positioned.fill(
                child: ClipRect(
                  clipBehavior: Clip.none,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Positioned(
                      // ขวาและขึ้นอีกนิด (ผู้ใช้ 2026-12-09) ปลายยังอยู่ในจอ
                      right: -30.0,
                      top: -14.0,
                      width: 128.0,
                      height: 72.0,
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 220),
                          opacity: fold ? 1.0 : 0.0,
                          child: OverflowBox(
                            maxWidth: 240.0,
                            maxHeight: 240.0,
                            child: RepaintBoundary(
                              child: Builder(builder: (context) {
                                final iso = Matrix4.identity()
                                  ..scaleByDouble(1.15, 0.577 * 1.15, 1.0, 1.0)
                                  ..rotateZ(-math.pi / 4);
                                Widget band() => _esiBand(p, p.esi!.color,
                                    t: 1.0, label: 'ESI ${p.esi!.level}');
                                return Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Transform.translate(
                                        offset: const Offset(0.0, 3.0),
                                        child: Transform(
                                          alignment: Alignment.center,
                                          transform: iso,
                                          child: ColorFiltered(
                                            colorFilter: const ColorFilter.mode(
                                                Color(0x59000000),
                                                BlendMode.srcATop),
                                            child: band(),
                                          ),
                                        ),
                                      ),
                                      Transform(
                                        alignment: Alignment.center,
                                        transform: iso,
                                        child: _PtGlint(child: band()),
                                      ),
                                    ]);
                              }),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            Row(children: [
              round(
                  Icons.arrow_back_rounded,
                  // ไม่มีแถบแท็บ: อยู่หน้าเมนูอื่น = กลับหน้าซักประวัติก่อน แล้วค่อยออกจากผู้ป่วย
                  () => !_ptFolderTabs && _detailTab != 0
                      ? _ptDetGo(0)
                      : setState(() {
                          FocusManager.instance.primaryFocus?.unfocus();
                          _detail = false;
                          _timelineOpen = false;
                          _ptDetFold.value = false;
                          // เปิดมาจากหน้าเหตุการณ์อุบัติเหตุหมู่ = กลับหน้านั้น
                          _mciPtReturn();
                        })),
              const SizedBox(width: 12.0),
              Expanded(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: fold ? 1.0 : 0.0,
                  child: IgnorePointer(
                    ignoring: !fold,
                    // สายรัด ESI ชิดขวาสุดของแถบ (ผู้ใช้ 2026-12-09 "wristband ไปขวา")
                    child: Row(children: [
                      // ชื่อ + อายุบรรทัดรอง (ผู้ใช้ 2026-12-09 "subtitle ใต้ชื่อ อายุ")
                      Expanded(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      _t(16.0, color: _inkTitle, height: 1.25)),
                              Text(c.ageText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(12.0, color: _ink3, height: 1.25)),
                            ]),
                      ),
                      const SizedBox(width: 8.0),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 8.0),
              // ขวาบน = บันทึกส่งต่อ (F9) ปุ่มหลักกรมท่าแบบแถบบนแท็บเล็ต (ผู้ใช้ 2026-12-08) · ดูอย่างเดียว = ไม่แสดง
              // แถบหุบ (ชื่อผู้ป่วย + สารบัญขึ้น) = ไม่แสดง · บนสุดยังแสดง (ผู้ใช้ 2026-12-09 "แค่ตอนใน header")
              if (!_viewOnly && !fold)
                _Press(
                  radius: 100.0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _saveF9,
                    // หุบ = เหลือไอคอนวงกลม (ผู้ใช้ 2026-12-08 "หดเป็น icon button")
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      height: 40.0,
                      width: fold ? 40.0 : 128.0,
                      decoration: BoxDecoration(
                        color: _blue,
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      child: ClipRect(
                        child: OverflowBox(
                          maxWidth: 128.0,
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.save_outlined,
                                    size: 18.0, color: Colors.white),
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOutCubic,
                                  child: fold
                                      ? const SizedBox.shrink()
                                      : Padding(
                                          padding:
                                              const EdgeInsets.only(left: 6.0),
                                          child: Text('บันทึกส่งต่อ',
                                              style: _t(13.5,
                                                  color: Colors.white)),
                                        ),
                                ),
                              ]),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  /// การ์ดโปรไฟล์ลอย + รอยเว้ามุมล่างขวาใส่ปุ่ม "แพ้ยา / โรคประจำตัว" (ผู้ใช้ 2026-12-08)
  /// กดปุ่ม = เปิดแผ่นแพ้ยา/โรคประจำตัวซ้อนกันแบบตอนเข้าเคสครั้งแรก (_factDeck)
  Widget _ptProfileCard(_P p, ErCase c) {
    final hasA = c.allergies.isNotEmpty, hasU = c.underlying.isNotEmpty;
    Widget head() => Padding(
          padding: const EdgeInsets.fromLTRB(0.0, 16.0, 0.0, 0.0),
          child: _ptProfileHead(p, c),
        );
    // ESI = สายรัดข้อมือวางราบแบบ isometric มุมขวาบน ล้นขอบการ์ด (ผู้ใช้ 2026-12-08 เอากลับมา)
    Widget withEsi(Widget card) => Stack(clipBehavior: Clip.none, children: [
          card,
          // ตัดสายรัดตามขอบการ์ด (ผู้ใช้ 2026-12-08 "clip content")
          if (p.esi != null)
            Positioned.fill(
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(16.0),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Positioned(
                        // ไม่ล้นขอบบน (sliver ฉากด้านบนวาดทับ) · ล้นขอบขวาเล็กน้อย
                        top: -20.0,
                        right: -44.0,
                        width: 128.0,
                        height: 72.0,
                        child: IgnorePointer(
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey('pt-det-esi-${p.hn}'),
                            tween: Tween(begin: 0.0, end: 1.0),
                            duration: const Duration(milliseconds: 1300),
                            builder: (context, v, _) {
                              // isometric: เอียงขึ้นขวา 45° แล้วบีบแนวตั้ง 57.7% (สายวางบนการ์ด มองเฉียงจากบน)
                              final iso = Matrix4.identity()
                                // ใหญ่ขึ้นเล็กน้อย ×1.15 (ผู้ใช้ 2026-12-09)
                                ..scaleByDouble(1.15, 0.577 * 1.15, 1.0, 1.0)
                                ..rotateZ(-math.pi / 4);
                              Widget band(Color col) => _esiBand(p, col,
                                  t: v, label: 'ESI ${p.esi!.level}');
                              return Center(
                                child: OverflowBox(
                                  maxWidth: 240.0,
                                  maxHeight: 240.0,
                                  child: RepaintBoundary(
                                    child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          // ความหนาสาย = เงาสีเข้มเยื้องลงล่าง
                                          Transform.translate(
                                            offset: const Offset(0.0, 3.0),
                                            child: Transform(
                                              alignment: Alignment.center,
                                              transform: iso,
                                              child: ColorFiltered(
                                                colorFilter:
                                                    const ColorFilter.mode(
                                                        Color(0x59000000),
                                                        BlendMode.srcATop),
                                                child: band(p.esi!.color),
                                              ),
                                            ),
                                          ),
                                          // แสงวาบวิ่งผ่านสายเป็นระยะตอนนิ่ง (shimmer idle ผู้ใช้ 2026-12-09)
                                          Transform(
                                            alignment: Alignment.center,
                                            transform: iso,
                                            child: _PtGlint(
                                                child: band(p.esi!.color)),
                                          ),
                                        ]),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ]))),
        ]);
    // การ์ดแบบภาพอ้างอิง (ผู้ใช้ 2026-12-09 "เอาให้เหมือน"): การ์ดขาวใบเดียว
    // รูป+ชื่อ → แถวตัวเลข → แถวปุ่ม 2 ปุ่มเต็มกว้าง สีอ่อนทั้งคู่ (ผู้ใช้ 2026-12-09)
    const r = 16.0;
    Widget btn(
            String text, String img, Color fg, Color bg, VoidCallback onTap) =>
        _Press(
          radius: 100.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              height: 44.0,
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              decoration: BoxDecoration(
                // ปุ่มสีทึบตามความหมาย (ผู้ใช้ 2026-12-09 "เอาสีปุ่มเป็น solid"):
                // แพ้ยา = แดง (ชุดเดียวกับหัวแท็บเล็ตที่แพ้ยาเป็นแดง) · โรคประจำตัว = กรมท่า
                color: bg,
                borderRadius: BorderRadius.circular(100.0),
                // ปุ่มรอง (ผู้ใช้ 2026-12-09 "เอา secondary"): พื้นขาว ขอบเทา 0.5 ชุดเดียวกับ kebab
                border: bg == _ptWhite
                    ? Border.all(color: const Color(0xFFDADCE0), width: 0.5)
                    : null,
              ),
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                // ไม่มีไอคอน (ผู้ใช้ 2026-12-09)
                Flexible(
                  // ไม่ตัดคำ: จอแคบย่อข้อความแทน
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(text, maxLines: 1, style: _t(14.0, color: fg)),
                  ),
                ),
              ]),
            ),
          ),
        );
    // ยุบเป็นปุ่มเดียว (ผู้ใช้ 2026-12-09): กด = เปิดแผ่นแพ้ยา/อาหาร + โรคประจำตัวซ้อนกัน
    // (_factDeck ชุดเดียวกับตอนเข้าเคสครั้งแรก) · มีอย่างเดียว = เปิดแผ่นเดียว
    final buttons = [
      if (hasA || hasU)
        (
          btn(
              hasA && hasU
                  ? 'การแพ้ยา/อาหารและโรคประจำตัว'
                  : hasA
                      ? 'การแพ้ยา/อาหาร'
                      : 'โรคประจำตัว',
              hasA ? 'ยา' : 'EMR',
              _blue,
              _ptWhite, () {
            HapticFeedback.selectionClick();
            final cards = [
              if (hasA) _allergySpec(c),
              if (hasU) _underlyingSpec(c),
            ];
            if (cards.length == 1) {
              final sp = cards.first;
              _factSheet(sp.title, sp.sub, sp.art, sp.list, tuck: sp.tuck);
            } else {
              _factDeck(cards);
            }
          }),
          1
        ),
    ];
    return withEsi(DecoratedBox(
      decoration: BoxDecoration(
        color: _ptWhite,
        // ไม่มีเงา เหมือนการ์ดอื่นในหน้า (ผู้ใช้ 2026-12-24 "เอาเงาของ patient profile ออก")
        borderRadius: BorderRadius.circular(r),
        border: _ptCardLine,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        head(),
        // ไม่มีปุ่มข้อมูลสำคัญ (ไม่แพ้ยา ไม่มีโรคประจำตัว) = ไม่มีแถวปุ่ม
        if (buttons.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
            child: Row(children: [
              // 2 ปุ่มกว้างเท่ากัน (ผู้ใช้ 2026-12-09) ชื่อสั้นพอดี: แพ้ยา/อาหาร · โรคประจำตัว
              for (final (k, (b, fl)) in buttons.indexed) ...[
                if (k > 0) const SizedBox(width: 8.0),
                Expanded(flex: fl, child: b),
              ],
              // ปุ่ม AI ขวาสุดเอาออก (ผู้ใช้ 2026-12-18) ใช้ chat bar ใบเตยข้าง FAB แทน
            ]),
          ),
      ]),
    ));
  }

  /// ผู้ป่วยที่มีแค่เตียงกับเวลาใน ER (ยังไม่มีหมู่เลือด / pain score)
  bool _ptFewStats(_P p, ErCase c) =>
      c.bloodGroup.isEmpty && c.painScore == null;

  /// เตียง | อยู่ใน ER เป็นไทล์คู่ใต้การ์ดโปรไฟล์ ไทล์ตัวเดียวกับส่วนสูง/BMI
  /// (ผู้ใช้ 2026-12-24 "แยก 2 col ล่างนี้ออกมา")
  Widget _ptFewTiles(_P p) {
    // ต่ำกว่าชั่วโมง = ตัวเลข + หน่วยเล็ก · เกินชั่วโมง = ข้อความเวลาเต็ม
    final short = p.waitMin < 60;
    // ภาพสองใบวางแนวเดียวกัน: กลางแนวตั้ง ห่างขอบขวาเท่ากัน (ผู้ใช้ 2026-12-24 "ยังดูไม่ลงตัว")
    // [f] = กรอบของตัวภาพจริงในไฟล์ (สัดส่วน 0..1) ตัดขอบว่างรอบภาพทิ้ง ไม่งั้นวางเท่ากันแล้วยังเหลื่อม
    Widget fit(Widget a, Rect f, double h) {
      final z = h / f.height;
      return SizedBox(
        width: f.width * z,
        height: h,
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: z,
          maxWidth: z,
          minHeight: z,
          maxHeight: z,
          child: Transform.translate(
              offset: Offset(-f.left * z, -f.top * z), child: a),
        ),
      );
    }

    // ซ้าย 16 = แนวเดียวกับการ์ดผู้ป่วยและการ์ดถัดไป
    Widget tile(String lb, String val, String unit, Widget art) => Expanded(
          child: Stack(children: [
            Positioned.fill(
              child: _ptTile(lb, val, unit, '', false,
                  w: null,
                  h: null,
                  // ขวาเว้นที่ให้ภาพ: เวลายาว (2 ชม. 15 นาที) ย่อลง ไม่ชนภาพ
                  pad: const EdgeInsets.fromLTRB(16.0, 12.0, 76.0, 12.0)),
            ),
            Positioned(
              right: 16.0,
              top: 0.0,
              bottom: 0.0,
              child: IgnorePointer(child: Center(child: art)),
            ),
          ]),
        );
    return SizedBox(
      height: 76.0,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        tile(
            'เตียง',
            p.bed ?? 'นั่งรอ',
            '',
            fit(
                Image.asset('assets/images/er_obs_bed.png',
                    filterQuality: FilterQuality.medium),
                const Rect.fromLTRB(0.067, 0.305, 0.935, 0.903),
                38.0)),
        const SizedBox(width: 8.0),
        tile(
            'อยู่ใน ER',
            short ? '${p.waitMin}' : _hm(p.waitMin),
            short ? 'นาที' : '',
            fit(
                // นาฬิกาเดิมสีแดง = ย้อมน้ำเงิน (แดงใช้เฉพาะผิดปกติ) · ไม่มีสายฟ้า (สายฟ้า = Fast track)
                const ColorFiltered(
                    colorFilter: ColorFilter.matrix([
                      0.204, 0.687, 0.069, 0, 10, //
                      0.174, 0.586, 0.059, 0, 46,
                      0.092, 0.308, 0.031, 0, 145,
                      0, 0, 0, 1, 0,
                    ]),
                    child: CustomPaint(
                        painter: _StopwatchArt(1.0, yaw: -0.55, boltScale: 0.0),
                        size: Size.infinite)),
                const Rect.fromLTRB(0.167, 0.046, 0.77, 0.764),
                46.0)),
      ]),
    );
  }

  /// โปรไฟล์ต้นแผ่น (ภาพอ้างอิงผู้ใช้ 2026-12-08): ข้างรูป = ชื่อ + ข้อมูลย่อ + แถวตัวเลข
  /// ถัดลงมา = ปุ่มข้อมูลสำคัญ (แพ้ยา โรคประจำตัว Fast track) · สายรัด ESI isometric ล้นขอบขวา
  /// [statsOf] = แถวตัวเลขของหน้าอื่น (เช่น ข้อมูลผู้ป่วย) · [esi] = เว้นที่ขวาให้สายรัด ESI
  Widget _ptProfileHead(_P p, ErCase c,
      {List<(String, String)>? statsOf, bool esi = true}) {
    // แถวตัวเลข: เตียง · อยู่ใน ER · Pain score (ผู้ใช้ 2026-12-08 HN ย้ายลงแถวล่าง หมู่เลือดไปต่อท้ายอายุ)
    final stats = statsOf ??
        [
          (p.bed ?? 'นั่งรอ', 'เตียง'),
          // หมู่เลือดย้ายจากบรรทัดย่อยมาแถวตัวเลข (ผู้ใช้ 2026-12-09)
          if (c.bloodGroup.isNotEmpty) (c.bloodGroup, 'หมู่เลือด'),
          if (c.painScore != null) ('${c.painScore}/10', 'Pain score'),
          // เวลาใน ER ท้ายสุด (ผู้ใช้ 2026-12-08)
          (_hm(p.waitMin), 'อยู่ใน ER'),
        ];
    // มีแค่เตียงกับเวลา = แยกเป็นไทล์ใต้การ์ด (_ptFewTiles)
    final few = statsOf == null && _ptFewStats(p, c);
    final sex = _sexOf(c.hn);
    // แถวข้อมูลสำคัญแบบรายการ (ภาพอ้างอิง ผู้ใช้ 2026-12-08): ไอคอน · ชื่อ · จำนวน · ›
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // รูป | ชื่อ ข้อมูลย่อ ตัวเลข: กลางแนวตั้งเสมอกับรูป (แบบภาพอ้างอิง ผู้ใช้ 2026-12-08)
        // คลีน: รูปไม่มีวงขาว/เงาหนา · ป้ายเดียวข้างชื่อ (ESI) · ตัวเลขห่างกันเท่า ๆ กัน ไม่มีสายฟ้า
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          const SizedBox(width: 16.0),
          // รูป + สายรัด ESI ทับขอบล่างรูป (แบบป้ายข้อมือ ผู้ใช้ 2026-12-08) · คลี่ตอนเข้าหน้า
          SizedBox(
            width: 68.0,
            height: 68.0,
            child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Container(
                    width: 68.0,
                    height: 68.0,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                          color: const Color(0x14000000), width: 0.5),
                    ),
                    child: ClipOval(
                      child: ColoredBox(
                        color: _panelSoft,
                        child: _facePic(p.hn,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, st) => const Icon(
                                Icons.person_rounded,
                                size: 36.0,
                                color: _ink3)),
                      ),
                    ),
                  ),
                  // เพศห้อยมุมขวาล่างของรูป (ผู้ใช้ 2026-12-08) วงกรมท่าขอบขาว ♀/♂ · ไม่รู้ = ไม่มีป้าย
                  if (sex.isNotEmpty)
                    Positioned(
                      right: -4.0,
                      bottom: -2.0,
                      child: Container(
                        width: 28.0,
                        height: 28.0,
                        decoration: BoxDecoration(
                          // เพศ (ผู้ใช้ 2026-12-18): วงขาว ไอคอนสี หญิง = ชมพู · ชาย = ฟ้า
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: const Color(0xFFDADCE0), width: 0.5),
                        ),
                        child: Icon(
                            sex == 'หญิง'
                                ? Icons.female_rounded
                                : Icons.male_rounded,
                            size: 18.0,
                            color: sex == 'หญิง'
                                ? const Color(0xFFE8559A)
                                : const Color(0xFF3B8DF0)),
                      ),
                    ),
                ]),
          ),
          const SizedBox(width: 16.0),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // HN อยู่บนชื่อ ชิดกันทั้ง 3 บรรทัด (ผู้ใช้ 2026-12-17 "เอาให้มันชิด ๆ กันสิ")
              Text('HN ${p.hn}',
                  maxLines: 1,
                  style: _t(11.5, color: _ink3).copyWith(height: 1.2)),
              Row(children: [
                Flexible(
                  child: Text(p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(17.0, color: _inkTitle).copyWith(height: 1.3)),
                ),
              ]),
              // บรรทัดย่อย: อายุ (HN ย้ายขึ้นบนชื่อ ผู้ใช้ 2026-12-17)
              _Marquee(c.ageText,
                  // ขนาดเท่าป้ายใต้ตัวเลข (เตียง) ผู้ใช้ 2026-12-08
                  style: _t(11.5, color: _ink3).copyWith(height: 1.2)),
            ]),
          ),
          // กันที่ขวาให้สายรัด ESI isometric มุมขวาบน ไม่ทับชื่อ/HN
          SizedBox(width: esi && p.esi != null ? 44.0 : 16.0),
        ]),
        // แถวตัวเลขขึ้นบรรทัดของตัวเอง กระจายเต็มกว้างการ์ด (ภาพอ้างอิงผู้ใช้ 2026-12-09)
        if (!few) const SizedBox(height: 16.0),
        if (!few)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            // สมดุล (ผู้ใช้ 2026-12-09): ช่องกว้างตามเนื้อหา ระยะห่างระหว่างช่องเท่ากัน
            // ช่องแรกชิดซ้าย ช่องสุดท้ายชิดขวา · จอแคบย่อทั้งแถวแทนล้น
            child: LayoutBuilder(
                builder: (context, box) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: box.maxWidth),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (final (v, lb) in stats)
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            // หน้าความปวด (ชุดเดียวกับป้าย Pain แท็บเล็ต _painPill) ผู้ใช้ 2026-12-08
                                            if (lb == 'Pain score' &&
                                                c.painScore != null) ...[
                                              Builder(builder: (context) {
                                                final t =
                                                    c.painScore!.clamp(0, 10) /
                                                        10.0;
                                                final col = _PainFaceSliderState
                                                    .colorAt(t);
                                                return Container(
                                                  width: 18.0,
                                                  height: 18.0,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: col,
                                                    border: Border.all(
                                                        color: Colors.white,
                                                        width: 1.0),
                                                  ),
                                                  child: CustomPaint(
                                                    painter: _PainFacePainter(
                                                        t,
                                                        const Color(0x00000000),
                                                        Color.lerp(
                                                            col,
                                                            Colors.black,
                                                            0.55)!,
                                                        sphere: true),
                                                  ),
                                                );
                                              }),
                                              const SizedBox(width: 4.0),
                                            ],
                                            Text(v,
                                                style:
                                                    _t(15.0, color: _inkTitle)),
                                          ]),
                                      const SizedBox(height: 1.0),
                                      Text(lb, style: _t(11.5, color: _ink3)),
                                    ]),
                            ]),
                      ),
                    )),
          ),
      ]),
    );
  }

  /// ปุ่มแถบล่างหน้าผู้ป่วย: ขาว ขอบเทาบาง เงานุ่ม สูง 48 (ชุดเดียวกับ navbar ลอย)
  Widget _ptBarPill(
          {required Widget child,
          required VoidCallback onTap,
          double? width}) =>
      _Press(
        radius: 100.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            width: width,
            height: 48.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(100.0),
              border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x1F000A2E),
                    blurRadius: 12.0,
                    offset: Offset(0.0, 4.0)),
              ],
            ),
            child: child,
          ),
        ),
      );

  /// แผ่นสรุปภาพรวมผู้ป่วยด้วย AI (ปุ่ม sparkle บนโปรไฟล์ ผู้ใช้ 2026-12-18)
  /// หัว = แอนิเมชันแฟ้มรวบรวมข้อมูล (_FolderIsoArt ตัวเดียวกับแบนเนอร์) + ชื่อ
  /// เนื้อ = การ์ด AI Overview ตัวเดิม ขยายเต็ม · rebuild เป็นระยะให้ผลที่โหลดเสร็จโผล่ในแผ่น
  /// ล่าง = ช่องถาม AI ต่อ (chat bar ข้าง FAB เปิดแผ่นนี้พร้อมคีย์บอร์ด [chat])
  Future<void> _ptAiSheet({bool chat = false}) async {
    await _ptAiLoad();
    if (!mounted) return;
    final key = _aovKey();
    // session ล่าสุดของผู้ป่วยนี้ (ยังไม่หมดอายุ) · ไม่มี = เริ่มใหม่ (ผู้ใช้ 2026-12-18 สูงสุด 5 · ลบเกิน 7 วัน)
    _ptAiPrune();
    final sessions = _ptAiSessions.putIfAbsent(key, () => []);
    _AiSession newSession() {
      final s = _AiSession(
          '${DateTime.now().microsecondsSinceEpoch}', DateTime.now());
      sessions.insert(0, s);
      return s;
    }

    var cur = sessions.isNotEmpty ? sessions.first : newSession();
    var log = cur.msgs;
    // หน้าประวัติแชต (รายการ session) แทนบทสนทนา
    var showHist = false;
    // คำตอบล่าสุดที่ต้องเลื่อนไปหา (GlobalKey ติดเฉพาะคำตอบนี้ใบเดียว)
    final answerKey = GlobalKey();
    _AiMsg? scrollTo;
    // เลื่อนแบบแอปแชตทั่วไป (ผู้ใช้ 2026-12-22 "improve scrolling behave to be more natural"):
    // ส่งคำถาม = เลื่อนครั้งเดียวให้คำถามขึ้นไปอยู่บนสุด คำตอบไหลต่อลงมาใต้คำถาม ไม่เลื่อนซ้ำ
    // ที่ว่างท้ายแชต = เท่าที่ต้องใช้ให้คำถามล่าสุดขึ้นบนสุดได้พอดี (เดิมเว้นตายตัว 55% ของจอ เลื่อนลงไปเจอที่ว่าง)
    // เปิดแผ่น = อยู่ท้ายแชตทันที ไม่เลื่อนให้เห็น
    final lastQKey = GlobalKey();
    final colKey = GlobalKey();
    // หัวแผ่นซ่อนระหว่างเลื่อนแชต แล้วกลับมาเมื่อหยุดเลื่อน (ผู้ใช้ 2026-12-22
    // "header ไม่เอาฟุ้งแล้ว เอาให้มันหายไปตอนกำลัง scroll")
    final hdrHide = ValueNotifier<bool>(false);
    Timer? hdrT;
    var tailOn = false;
    var tailNeed = 0.0;
    var padTopV = 0.0, padBotV = 0.0;
    // ข้อความที่เพิ่งคัดลอก (โชว์ "คัดลอกแล้ว")
    Object? copiedTag;
    // bubble ที่เปิด tooltip คัดลอกอยู่
    Object? tipTag;
    // คำตอบที่มีอยู่แล้วตอนเปิดแผ่น = ไม่เล่นแอนิเมชันปรากฏซ้ำ · คำตอบใหม่ = ค่อย ๆ ปรากฏ
    final shown = <_AiMsg>{
      for (final x in sessions)
        for (final m in x.msgs) m
    };
    // เปิดแชตไม่แสดง AI Overview เอง (ผู้ใช้ 2026-12-18) · ถามจากคำแนะนำ "สรุปภาพรวมผู้ป่วย" แทน
    _aovOpen.add(key);
    final ctl = TextEditingController();
    final focus = FocusNode();
    ModalRoute<dynamic>? sheetRoute;
    // ความสูงแผ่น (สัดส่วนจอ): เปิดมาครึ่งจอ (ผู้ใช้ 2026-12-18) · ลากหัวแผ่นขึ้น = เต็ม · ลงต่ำ = ปิด
    // ส่งคำถาม/แป้นพิมพ์ขึ้น = ขยายเต็มเอง
    var sheetF = 0.5;
    // แชตใหม่: สูงพอดีถึงคำแนะนำข้อสุดท้าย (ผู้ใช้ 2026-12-18) · วัดความสูงหัวแผ่น + เนื้อหาจริง
    // ลากหัวแผ่นแล้ว = ใช้ sheetF ตามที่ลาก
    double? headH, bodyH;
    var fitOff = false;
    var sheetDrag = false;
    final mood = ValueNotifier<_AiMood>(_AiMood.idle);
    // ปิดแผ่นระหว่างรอคำตอบ: คำตอบยังเก็บลง log (เปิดใหม่ก็เห็น) แต่ไม่แตะ notifier ที่ทิ้งแล้ว
    var closed = false;
    void setMood(_AiMood v) {
      if (!closed) mood.value = v;
    }

    final scroll = ScrollController();
    void syncMood() {
      if (closed) return;
      if (mood.value == _AiMood.think || mood.value == _AiMood.error) return;
      mood.value = focus.hasFocus && ctl.text.trim().isNotEmpty
          ? _AiMood.listen
          : _AiMood.idle;
    }

    ctl.addListener(syncMood);
    focus.addListener(syncMood);
    // วัดใหม่หลังวาด: ความสูงตั้งแต่ขอบบนคำถามล่าสุดถึงท้ายเนื้อหา เทียบกับความสูงช่องแชต
    void fitTail(StateSetter set) {
      if (!tailOn || !scroll.hasClients) return;
      final q = lastQKey.currentContext?.findRenderObject() as RenderBox?;
      final col = colKey.currentContext?.findRenderObject() as RenderBox?;
      if (q == null || col == null || !q.attached || !col.attached) return;
      final qTop = q.localToGlobal(Offset.zero, ancestor: col).dy;
      final below = col.size.height - qTop;
      final view = scroll.position.viewportDimension - padTopV - padBotV;
      final need = math.max(0.0, view - below);
      if ((need - tailNeed).abs() > 0.5) set(() => tailNeed = need);
    }

    Future<void> send(StateSetter set, [String? ask]) async {
      final q = (ask ?? ctl.text).trim();
      if (q.isEmpty || mood.value == _AiMood.think) return;
      HapticFeedback.selectionClick();
      ctl.clear();
      // สรุปภาพรวม = การ์ด AI Overview ตัวเดิม ไม่ถาม agent
      // ปิดบริการ AI Overview = ถามใบหม่อนตามปกติ
      if (q == _ptAiOverviewAsk && ErAi.can(ErAiPart.overview)) {
        _FeaturesPatientAiSummaryPart._aovAsked.add(key);
        final m = _AiMsg(q, overview: true)
          ..a = ''
          ..aAt = DateTime.now();
        set(() {
          showHist = false;
          log.add(m);
          cur.at = DateTime.now();
        });
        setState(() {});
        _ptAiSave();
        return;
      }
      final msg = _AiMsg(q);
      final mine = cur;
      set(() {
        showHist = false;
        sheetF = 0.92;
        log.add(msg);
        mine.at = DateTime.now();
      });
      setMood(_AiMood.think);
      // คำถามใหม่ขึ้นไปอยู่บนสุดของช่องแชต (เลื่อนครั้งเดียว): เปิดที่ว่างท้ายแชต วัดหลังวาด แล้วเลื่อนถึงท้าย
      tailOn = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        fitTail(set);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (scroll.hasClients) {
            scroll.animateTo(scroll.position.maxScrollExtent,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic);
          }
        });
      });
      try {
        final out = await ErAi.chat([
          {'role': 'system', 'content': _ptAiAgentSystem()},
          for (final m in log.where((m) => m != msg && m.a != null)) ...[
            {'role': 'user', 'content': m.q},
            {
              'role': 'assistant',
              'content': jsonEncode({'reply': m.a, 'cards': m.cards})
            },
          ],
          {'role': 'user', 'content': q},
        ], part: ErAiPart.chat, json: true, fast: true, maxTokens: 1800);
        var data = ErAi.extractJson(out);
        // บอกว่าร่างแต่ไม่มีการ์ด = ขอใหม่ 1 ครั้ง (ผู้ใช้ 2026-12-18 "ร่าง HPI" ได้แต่ข้อความ)
        final noCards =
            data?['cards'] is! List || (data!['cards'] as List).isEmpty;
        // ไม่มีการ์ดเลยทั้งที่ขอร่าง/ยืนยันแล้ว = ขอใหม่ 1 ครั้ง (รอบแรกต้องเป็นการ์ดทวน + ตัวเลือก)
        if (noCards &&
            (q.contains('ร่าง') || q.contains('ออก') || q.contains('สั่ง'))) {
          final again = await ErAi.chat([
            {'role': 'system', 'content': _ptAiAgentSystem()},
            {'role': 'user', 'content': q},
            {'role': 'assistant', 'content': out},
            {
              'role': 'user',
              'content':
                  'คำตอบนี้ยังไม่มีการ์ด ส่ง JSON ใหม่ตามขั้นทวนก่อนร่าง: ถ้ายังไม่ได้ยืนยัน = การ์ด facts "จะร่างตามนี้" + การ์ด choices '
                      'ถ้ายืนยันแล้ว = การ์ด draft doc consult หรือ medcert'
            },
          ], part: ErAiPart.chat, json: true, fast: true, maxTokens: 1800);
          data = ErAi.extractJson(again) ?? data;
        }
        debugPrint(
            'ErAi agent: ${out.length > 600 ? out.substring(0, 600) : out}');
        msg.a = _baitoeyLead(_baitoeyPolite(
            ((data?['reply'] ?? (data == null ? out : '')) as Object)
                .toString()
                .trim()));
        msg.cards = [
          for (final c
              in (data?['cards'] is List ? data!['cards'] as List : const []))
            if (c is Map) Map<String, dynamic>.from(c)
        ];
        msg.refs = [
          if (data?['sources'] is List)
            for (final x in data!['sources'] as List) '$x'
        ];
        msg.aAt = DateTime.now();
        setMood(_AiMood.idle);
      } catch (_) {
        msg.err = true;
        msg.aAt = DateTime.now();
        setMood(_AiMood.error);
        Future.delayed(const Duration(milliseconds: 950), () {
          if (!closed && mood.value == _AiMood.error) setMood(_AiMood.idle);
        });
      }
      mine.at = DateTime.now();
      _ptAiSave();
      if (closed) return;
      // คำตอบมาแล้ว: ไม่เลื่อนซ้ำ คำถามอยู่บนสุดแล้ว คำตอบไหลต่อลงมาใต้คำถาม
      // (เดิมเลื่อนอีกรอบให้รูปโปรไฟล์คำตอบขึ้นบนสุด = เลื่อนสองจังหวะ ดูกระตุก)
      if (focus.context?.mounted ?? false) set(() => scrollTo = msg);
    }

    // ที่ว่างท้ายแชต: พอให้คำถามล่าสุดขึ้นไปอยู่บนสุดของช่องแชตได้พอดี (ไม่เกินนั้น) · หน้าประวัติ = ไม่มี
    // ไม่นับเป็นเนื้อหา: ปุ่มลูกศรลงดูเฉพาะเนื้อหาจริง (ผู้ใช้ 2026-12-18 "icon scroll มาได้ไง")
    double tailPad() => !showHist && tailOn && log.isNotEmpty ? tailNeed : 0.0;

    void toEndNow() => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (scroll.hasClients) {
            scroll.jumpTo(scroll.position.maxScrollExtent);
          }
        });
    // เปิดจาก chat bar หรือมีบทสนทนาเดิม = อยู่ท้ายแชตตั้งแต่เฟรมแรก (ไม่เลื่อนให้เห็นตอนเปิด)
    if (chat || log.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 60), toEndNow);
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _ptWhite,
      // จอกว้าง (แท็บเล็ต) = แผ่นกว้างไม่เกิน 1040 กลางจอ: sidebar 280 + ช่องแชต 760 อ่านสบาย
      // (ผู้ใช้ 2026-12-22 "add maxWidth to this ai bottom sheet")
      constraints: const BoxConstraints(maxWidth: 1040.0),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) {
        sheetRoute = ModalRoute.of(ctx);
        Timer? tick;
        return StatefulBuilder(builder: (ctx, set) {
          tick ??= Timer.periodic(const Duration(milliseconds: 300), (_) {
            if (!ctx.mounted) {
              tick?.cancel();
              return;
            }
            set(() {});
          });
          final w = MediaQuery.sizeOf(ctx).width;
          // คำถามของเรา = bubble เทาชิดขวา
          // คัดลอกข้อความ (ผู้ใช้ 2026-12-18 "กด message แล้ว copy ได้"): กดค้างที่ข้อความ
          // หรือปุ่มคัดลอกใต้คำตอบ · แสดง "คัดลอกแล้ว" 1.6 วิ
          void copy(String t, Object tag) {
            HapticFeedback.mediumImpact();
            Clipboard.setData(ClipboardData(text: t));
            set(() => copiedTag = tag);
            Future.delayed(const Duration(milliseconds: 1600), () {
              if (ctx.mounted && copiedTag == tag) set(() => copiedTag = null);
            });
          }

          // ข้อความเรา: bubble เทาชิดขวา · แตะ (หรือกดค้าง) = tooltip "คัดลอก" เหนือ bubble
          // แตะ tooltip = คัดลอก แล้วขึ้น "คัดลอกแล้ว" (ผู้ใช้ 2026-12-18)
          Widget mine(String t, Object tag, {DateTime? at}) {
            final tip = tipTag == tag || copiedTag == tag;
            void toggle() {
              HapticFeedback.selectionClick();
              set(() => tipTag = tipTag == tag ? null : tag);
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const SizedBox(height: 20.0),
                AnimatedSize(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.bottomRight,
                  child: !tip
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 6.0),
                          child: GestureDetector(
                            onTap: () {
                              copy(t, tag);
                              set(() => tipTag = null);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12.0, vertical: 6.0),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2B2F38),
                                borderRadius: BorderRadius.circular(10.0),
                              ),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                        copiedTag == tag
                                            ? Icons.check_rounded
                                            : Icons.content_copy_rounded,
                                        size: 15.0,
                                        color: Colors.white),
                                    const SizedBox(width: 6.0),
                                    Text(
                                        copiedTag == tag
                                            ? 'คัดลอกแล้ว'
                                            : 'คัดลอก',
                                        style: _t(13.0, color: Colors.white)),
                                  ]),
                            ),
                          ),
                        ),
                ),
                GestureDetector(
                  onTap: toggle,
                  onLongPress: toggle,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: w * 0.78),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14.0, vertical: 10.0),
                    decoration: BoxDecoration(
                      // bubble ขาว ขอบบาง (ผู้ใช้ 2026-12-18) อยู่บนพื้น gradient · กดค้าง = เทาอ่อน
                      color: tip ? const Color(0xFFEFF4F8) : _ptWhite,
                      border: Border.all(
                          color: const Color(0xFFDADCE0), width: 0.5),
                      borderRadius: BorderRadius.circular(18.0),
                    ),
                    child: Text(t, style: _t(15.0, color: _ink, height: 1.5)),
                  ),
                ),
                // เวลาที่ถาม ใต้ bubble ชิดขวา
                if (at != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0, right: 6.0),
                    child: Text(_ptAiTime(at), style: _t(11.5, color: _ink3)),
                  ),
              ],
            );
          }

          // คำตอบ AI = เต็มกว้าง ไม่มีกรอบ มี sparkle เล็กนำ (แบบ Claude/Notion ผู้ใช้ 2026-12-18)
          Widget ai(List<Widget> body, {DateTime? at}) => Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    // ไม่มีรูปโปรไฟล์หัวคำตอบ (ผู้ใช้ 2026-12-18 "เอาหัวก่อน answer ออก") รูปอยู่บนหัวแผ่นแล้ว
                    children: [
                      ...body,
                      // เวลาที่ตอบ ท้ายคำตอบชิดซ้าย
                      if (at != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6.0),
                          child: Text(_ptAiTime(at),
                              style: _t(11.5, color: _ink3)),
                        ),
                    ]),
              );
          final c = _caseP();
          final kb = MediaQuery.viewInsetsOf(ctx).bottom;
          final inset = kb > 0 ? 0.0 : MediaQuery.paddingOf(ctx).bottom;
          // ครึ่งจอตอนเปิด · เต็ม 92% เมื่อลากขึ้น ส่งคำถาม หรือแป้นพิมพ์ขึ้น (หัวแผ่นติดบนเสมอ)
          final scrH = MediaQuery.sizeOf(ctx).height;
          const barH = 52.0;
          final footH = barH + 12.0 + inset;
          final fitH = !fitOff &&
                  kb == 0 &&
                  log.isEmpty &&
                  !showHist &&
                  headH != null &&
                  bodyH != null
              ? headH! + 16.0 + bodyH! + footH + 24.0
              : null;
          final full = fitH != null
              ? math.min(fitH, scrH * 0.92)
              : scrH * (kb > 0 ? 0.92 : sheetF);
          // chip คำแนะนำที่ยังไม่ได้ถาม: แสดงเมื่อคุยแล้วและไม่ได้รอคำตอบ
          // แสดงเฉพาะหลังคำถามแรกตอบแล้ว ถามต่อจากนั้น = ไม่แสดงอีก
          // (ผู้ใช้ 2026-12-22 "chip แนะนำคำถามให้แสดงเฉพาะหลังคำถามแรก")
          final chips = log.length != 1 ||
                  showHist ||
                  !(log.last.a != null || log.last.err)
              ? const <(IconData, String)>[]
              : [
                  for (final x in _ptAiSuggest())
                    if (!log.any((m) => m.q == x.$2)) x
                ];
          final chipsH = chips.isEmpty ? 0.0 : 50.0;
          // รอคำตอบแรก: ใบหม่อนตรงกลางเล่นท่าคิดต่อเลย (ผู้ใช้ 2026-12-18) ไม่ใช้ไอคอนคิดเล็ก
          // ท่าคิดตรงกลางตอนรอคำตอบแรก: เอาออก (ผู้ใช้ 2026-12-18 "เอาท่าคิดแบบเมื่อกี้ออก")
          const firstWait = false;
          final typing = ctl.text.trim().isNotEmpty;
          // ระยะบน/ล่างของช่องแชต (ตรงกับ padding ของรายการแชต ไม่นับที่ว่างท้ายแชต) ไว้คำนวณที่ว่างท้ายแชต
          padTopV = 16.0 + (headH ?? 64.0);
          padBotV = footH + 24.0 + chipsH;
          // แท็บเล็ต (จอกว้าง ≥ 900) = ประวัติแชตเป็น sidebar ซ้ายตลอด ไม่มีปุ่ม/หน้าประวัติแยก
          // (ผู้ใช้ 2026-12-22 "สำหรับ tablet เอาให้มันมี sidebar เป็นประวัติแชทสิ")
          final wide = w >= 900.0;
          if (wide) showHist = false;
          void openSession(_AiSession x) {
            set(() {
              cur = x;
              log = x.msgs;
              showHist = false;
            });
            toEndNow();
          }

          void freshSession() {
            set(() {
              // session ว่างอยู่แล้ว = ใช้อันนั้น ไม่สร้างซ้ำ
              cur = sessions.where((x) => x.msgs.isEmpty).firstOrNull ??
                  newSession();
              log = cur.msgs;
              showHist = false;
            });
          }

          Future<void> deleteSession(_AiSession x) async {
            final ok = await _paperDialog<bool>(ctx,
                heading: 'ลบแชตนี้?',
                sub: x.msgs.first.q,
                tone: _red,
                actions: [
                  ('ยกเลิก', false, false),
                  ('ลบแชต', true, true),
                ]);
            if (ok != true || !ctx.mounted) return;
            set(() {
              sessions.remove(x);
              if (identical(x, cur)) {
                cur = sessions.isNotEmpty ? sessions.first : newSession();
                log = cur.msgs;
              }
            });
            _ptAiSave();
          }

          List<Widget> hist() => _ptAiHistory(
              sessions, cur, openSession, freshSession, deleteSession);
          Widget sidebar() => _ptAiSidebar(
              sessions, cur, openSession, freshSession, deleteSession, inset);
          return Padding(
            padding: EdgeInsets.only(bottom: kb),
            child: AnimatedContainer(
              duration:
                  sheetDrag ? Duration.zero : const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              height: math.max(320.0, full - kb),
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (wide) sidebar(),
                    Expanded(
                        child: Stack(children: [
                      // พื้นแผ่นแบบ mesh gradient จาง ๆ (ผู้ใช้ 2026-12-18 "AI mesh gradient simple bg")
                      // ตัดตามมุมโค้งบนของแผ่น (พื้นไม่ทับมุม ผู้ใช้ 2026-12-18)
                      // หัวแผ่นพื้นขาว gradient เริ่มใต้เส้นคั่นหัวแผ่น (ผู้ใช้ 2026-12-18)
                      Positioned.fill(
                        child: ClipRRect(
                          // มี sidebar = มุมบนซ้ายของพื้นที่แชตชิด sidebar ไม่โค้ง
                          borderRadius: wide
                              ? const BorderRadius.only(
                                  topRight: Radius.circular(20.0))
                              : const BorderRadius.vertical(
                                  top: Radius.circular(20.0)),
                          child: Stack(children: [
                            const Positioned.fill(
                                child: ColoredBox(color: _ptWhite)),
                            Positioned(
                                left: 0.0,
                                right: 0.0,
                                bottom: 0.0,
                                top: 0.0,
                                child: const _AiMeshBg()),
                          ]),
                        ),
                      ),
                      Column(children: [
                        Expanded(
                          child: Stack(children: [
                            Positioned.fill(
                              child: ShaderMask(
                                blendMode: BlendMode.dstIn,
                                shaderCallback: (r) {
                                  final h = r.height;
                                  double at(double px) =>
                                      (1.0 - px / h).clamp(0.0, 1.0);
                                  return LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: const [
                                      Colors.white,
                                      Colors.white,
                                      Color(0x80FFFFFF),
                                      Color(0x33FFFFFF),
                                    ],
                                    stops: [
                                      0.0,
                                      at(footH + 16.0 + chipsH),
                                      at(barH / 2 + 12.0 + inset),
                                      1.0,
                                    ],
                                  ).createShader(r);
                                },
                                child: NotificationListener<ScrollNotification>(
                                    // เลื่อนแนวตั้งของแชตเท่านั้น (ไม่นับแถวการ์ดที่เลื่อนข้าง)
                                    onNotification: (n) {
                                      if (n.depth != 0 ||
                                          n.metrics.axis != Axis.vertical) {
                                        return false;
                                      }
                                      if (n is ScrollUpdateNotification &&
                                          n.metrics.pixels > 2.0) {
                                        hdrT?.cancel();
                                        hdrHide.value = true;
                                      } else if (n is ScrollEndNotification) {
                                        hdrT?.cancel();
                                        hdrT = Timer(
                                            const Duration(milliseconds: 350),
                                            () => hdrHide.value = false);
                                      }
                                      return false;
                                    },
                                    child: SingleChildScrollView(
                                      controller: scroll,
                                      // เด้งที่ขอบแบบ iOS ทุกเครื่อง ลากได้แม้เนื้อหาสั้น
                                      physics:
                                          const AlwaysScrollableScrollPhysics(
                                              parent: BouncingScrollPhysics()),
                                      padding: EdgeInsets.fromLTRB(
                                          16.0,
                                          16.0 + (headH ?? 64.0),
                                          16.0,
                                          footH +
                                              24.0 +
                                              chipsH +
                                              // คำตอบล่าสุด = เว้นที่ใต้คำตอบให้เลื่อนรูปโปรไฟล์ขึ้นไปบนสุดได้เสมอ
                                              // (ไม่งั้นเลื่อนได้แค่ถึงท้ายแชต คำตอบสั้นจะค้างอยู่ล่าง)
                                              tailPad()),
                                      child: _MeasureSize(
                                        onChange: (sz) {
                                          if (bodyH != sz.height &&
                                              ctx.mounted) {
                                            set(() => bodyH = sz.height);
                                            // คำตอบยาวขึ้น = ที่ว่างท้ายแชตลดลงตาม (คำถามยังอยู่บนสุด)
                                            WidgetsBinding.instance
                                                .addPostFrameCallback(
                                                    (_) => fitTail(set));
                                          }
                                        },
                                        child: Column(
                                            key: colKey,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              if (showHist)
                                                ...hist()
                                              else ...[
                                                // ต้นบทสนทนา: ใบเตยทักทาย (ไม่แสดง AI Overview เอง ผู้ใช้ 2026-12-18)
                                                // ไม่มีวงพื้นหลัง (ผู้ใช้ 2026-12-18 "เอาออก")
                                                // เริ่มคุยแล้ว = ไม่มีใบเตย + คำทักทาย (ผู้ใช้ 2026-12-18)
                                                if (log.isEmpty ||
                                                    firstWait) ...[
                                                  // ใบเตยแบบ flat เต็มตัว (Figma 1899:68 ผู้ใช้ 2026-12-18) แทนตัว 3D
                                                  // ตัวใหญ่ เห็นครึ่งตัวบน ล่างจางหายชิดหัวข้อ (ผู้ใช้ 2026-12-18)
                                                  Center(
                                                    child: SizedBox(
                                                      height: 190.0,
                                                      child: ShaderMask(
                                                        blendMode:
                                                            BlendMode.dstIn,
                                                        shaderCallback: (r) =>
                                                            const LinearGradient(
                                                          begin: Alignment
                                                              .topCenter,
                                                          end: Alignment
                                                              .bottomCenter,
                                                          colors: [
                                                            Colors.white,
                                                            Colors.white,
                                                            Color(0xC0FFFFFF),
                                                            Color(0x66FFFFFF),
                                                            Color(0x1FFFFFFF),
                                                            Color(0x00FFFFFF)
                                                          ],
// ไล่จางหลายจุด ใสหมดก่อนขอบล่าง 6% ขอบตัดไม่เหลือภาพเป็นเส้น (ผู้ใช้ 2026-12-18 "มีเส้นอีกแล้ว")
                                                          stops: [
                                                            0.0,
                                                            0.68,
                                                            0.8,
                                                            0.88,
                                                            0.94,
                                                            0.98
                                                          ],
                                                        ).createShader(r),
                                                        child: ClipRect(
                                                          child: OverflowBox(
                                                            alignment: Alignment
                                                                .topCenter,
                                                            maxHeight: 290.0,
                                                            child: _BmFigure(
                                                                height: 290.0,
                                                                thinking:
                                                                    firstWait),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  if (!firstWait) ...[
                                                    Text(
                                                        'สวัสดีค่ะ ${ErSession.instance.user?.name ?? ''}',
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: _t(14.0,
                                                            color: _ink2)),
                                                    const SizedBox(height: 2.0),
                                                    // เน้นคำถามชวนคุย (ผู้ใช้ 2026-12-18 "สลับการเน้น")
                                                    Text(
                                                        'วันนี้ให้ใบหม่อนช่วยอะไรดีคะ',
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: _t(17.0,
                                                            color: _ink)),
                                                  ],
                                                ],
                                                for (final m in log) ...[
                                                  KeyedSubtree(
                                                      key:
                                                          identical(m, log.last)
                                                              ? lastQKey
                                                              : null,
                                                      child: mine(m.q, (m, 'q'),
                                                          at: m.qAt)),
                                                  if (m.err)
                                                    ai(at: m.aAt, [
                                                      Text(
                                                          'ใบหม่อนตอบไม่ได้ตอนนี้ ลองถามใหม่อีกครั้งนะคะ',
                                                          style: _t(15.0,
                                                              color: _red))
                                                    ])
                                                  else if (m.overview)
                                                    ai(at: m.aAt, [
                                                      // การ์ดเก่าในประวัติแชต ตอนปิดบริการนี้แล้ว
                                                      if (ErAi.can(
                                                          ErAiPart.overview))
                                                        _aiOverview()
                                                      else
                                                        Text(
                                                            'AI Overview ปิดอยู่ค่ะ เปิดได้ที่ตั้งค่า ผู้ช่วย AI',
                                                            style: _t(15.0,
                                                                color: _ink2))
                                                    ])
                                                  else
                                                    // กำลังคิด → คำตอบ ต่อเนื่อง (ผู้ใช้ 2026-12-18 "motion ไม่ continue"):
                                                    // ไอคอนคิดอยู่ตำแหน่งรูปโปรไฟล์ จางสลับเป็นโปรไฟล์ในที่เดิม ข้อความสถานะจางออก
                                                    // คำตอบค่อย ๆ ปรากฏต่อลงมา ความสูงขยายลื่น
                                                    AnimatedSize(
                                                      duration: const Duration(
                                                          milliseconds: 360),
                                                      curve:
                                                          Curves.easeOutCubic,
                                                      alignment:
                                                          Alignment.topCenter,
                                                      child: AnimatedSwitcher(
                                                        duration:
                                                            const Duration(
                                                                milliseconds:
                                                                    320),
                                                        switchInCurve:
                                                            Curves.easeOut,
                                                        switchOutCurve:
                                                            Curves.easeIn,
                                                        layoutBuilder: (cur,
                                                                prev) =>
                                                            Stack(
                                                                alignment:
                                                                    Alignment
                                                                        .topLeft,
                                                                children: [
                                                              ...prev,
                                                              if (cur != null)
                                                                cur
                                                            ]),
                                                        child: m.a != null
                                                            ? KeyedSubtree(
                                                                key: ValueKey(
                                                                    ('a', m)),
                                                                child:
                                                                    _AiReveal(
                                                                        key: identical(m, scrollTo)
                                                                            ? answerKey
                                                                            : ValueKey(
                                                                                m),
                                                                        animate:
                                                                            !shown.contains(
                                                                                m),
                                                                        onDone: () =>
                                                                            shown.add(
                                                                                m),
                                                                        child: ai(
                                                                            at: m
                                                                                .aAt,
                                                                            [
                                                                              if (m.a!.isNotEmpty)
                                                                                GestureDetector(onLongPress: () => copy(_baitoeyPolite(m.a!), m), child: _aiMdText(_baitoeyPolite(m.a!), _t(15.0, color: _ink, height: 1.55).copyWith(fontWeight: FontWeight.w400), _t(15.0, color: _ink, height: 1.55).copyWith(fontWeight: FontWeight.w500))),
                                                                              // แท็บเล็ต: การ์ดร่างเรียงไปทางขวา
                                                                              ..._ptAiCardFlow(wide, [
                                                                                for (final (
                                                                                      ci,
                                                                                      cd
                                                                                    ) in _ptAiEnsureChoices(m.a, m.cards).indexed)
                                                                                  (
                                                                                    cd,
                                                                                    _ptAiCard(ctx, set, m, ci, cd,
                                                                                        ask: (q) => send(set, q),
                                                                                        // ตอบไปแล้ว = ข้อความถัดไปของเรา
                                                                                        answered: log.indexOf(m) < log.length - 1 ? log[log.indexOf(m) + 1].q : null,
                                                                                        typeOwn: () => focus.requestFocus())
                                                                                  ),
                                                                              ]),
                                                                              // คำเตือนครั้งเดียวต่อคำตอบ (แทนข้อความซ้ำทุกการ์ด ผู้ใช้ 2026-12-18)
                                                                              if (m.cards.any((c) => c['type'] == 'draft' || c['type'] == 'doc' || c['type'] == 'consult' || c['type'] == 'medcert'))
                                                                                Padding(
                                                                                  padding: const EdgeInsets.only(top: 8.0),
                                                                                  child: Text('ร่างโดย AI ตรวจก่อนใช้ทุกครั้งค่ะ', style: _t(12.0, color: _ink3)),
                                                                                ),
                                                                              // แถวท้ายคำตอบ (ผู้ใช้ 2026-12-18 "ปุ่มคัดลอกวางไม่เลิศ"): pill แหล่งข้อมูลซ้าย · ปุ่มคัดลอกไอคอนชิดขวา แถวเดียวกัน
                                                                              if (m.a!.isNotEmpty)
                                                                                _ptAiRefs(ctx, m, copied: copiedTag == m, onCopy: () => copy(_baitoeyPolite(m.a!), m)),
                                                                            ])))
                                                            : firstWait
                                                                ? const SizedBox(
                                                                    key: ValueKey(
                                                                        'fw'))
                                                                : KeyedSubtree(
                                                                    key:
                                                                        ValueKey((
                                                                      't',
                                                                      m
                                                                    )),
                                                                    child: _AiThinking(
                                                                        key: ValueKey(m),
                                                                        writing: _ptAiWriting(m.q, log),
                                                                        phases: _ptAiPhases(m.q),
                                                                        style: _t(14.0, color: _ink2))),
                                                      ),
                                                    ),
                                                ],
                                                // คำแนะนำ (แบบ Notion): ก่อนเริ่มคุย + ที่ยังไม่ได้ถามหลังคำตอบล่าสุด
                                                // เริ่มคุยแล้ว = chip ลอยเหนือช่องพิมพ์แทน (ผู้ใช้ 2026-12-18)
                                                if (log.isEmpty) ...[
                                                  const SizedBox(height: 16.0),
                                                  Text('แนะนำ',
                                                      style: _t(13.0,
                                                          color: _ink3)),
                                                  const SizedBox(height: 4.0),
                                                  for (final (ic, q)
                                                      in _ptAiSuggest())
                                                    if (!log
                                                        .any((m) => m.q == q))
                                                      _Press(
                                                        child: GestureDetector(
                                                          behavior:
                                                              HitTestBehavior
                                                                  .opaque,
                                                          onTap: () =>
                                                              send(set, q),
                                                          child: Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                                    vertical:
                                                                        10.0),
                                                            child:
                                                                Row(children: [
                                                              Icon(ic,
                                                                  size: 20.0,
                                                                  color: _blue),
                                                              const SizedBox(
                                                                  width: 12.0),
                                                              Expanded(
                                                                  child: Text(q,
                                                                      style: _t(
                                                                          15.0,
                                                                          color:
                                                                              _ink))),
                                                            ]),
                                                          ),
                                                        ),
                                                      ),
                                                ],
                                              ],
                                            ]),
                                      ),
                                    )),
                              ),
                            ),
                            // ปุ่มลูกศรลง: มีเนื้อหาด้านล่าง (ผู้ใช้ 2026-12-18) แตะ = เลื่อนลงท้ายแชต
                            Positioned(
                              left: 0.0,
                              right: 0.0,
                              bottom: footH + 10.0 + chipsH,
                              child: Center(
                                child: ListenableBuilder(
                                  listenable: scroll,
                                  builder: (context, _) {
                                    final more = !showHist &&
                                        scroll.hasClients &&
                                        scroll.position.hasContentDimensions &&
                                        scroll.position.extentAfter >
                                            tailPad() + 48.0;
                                    return IgnorePointer(
                                      ignoring: !more,
                                      child: AnimatedOpacity(
                                        opacity: more ? 1.0 : 0.0,
                                        duration:
                                            const Duration(milliseconds: 180),
                                        child: AnimatedScale(
                                          scale: more ? 1.0 : 0.8,
                                          duration:
                                              const Duration(milliseconds: 180),
                                          child: _Press(
                                            radius: 100.0,
                                            child: GestureDetector(
                                              onTap: () => scroll.animateTo(
                                                  math.max(
                                                      0.0,
                                                      scroll.position
                                                              .maxScrollExtent -
                                                          tailPad()),
                                                  duration: const Duration(
                                                      milliseconds: 360),
                                                  curve: Curves.easeOutCubic),
                                              child: Container(
                                                width: 38.0,
                                                height: 38.0,
                                                decoration: BoxDecoration(
                                                  color: _ptWhite,
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                      color: const Color(
                                                          0xFFDADCE0),
                                                      width: 0.5),
                                                  boxShadow: const [
                                                    BoxShadow(
                                                        color:
                                                            Color(0x1F000A2E),
                                                        blurRadius: 10.0,
                                                        offset:
                                                            Offset(0.0, 3.0)),
                                                  ],
                                                ),
                                                child: const Icon(
                                                    Icons
                                                        .arrow_downward_rounded,
                                                    size: 20.0,
                                                    color: _ink2),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            // chip คำแนะนำลอยเหนือช่องพิมพ์ (หลังข้อความแรก) เลื่อนแนวนอน แตะ = ถาม
                            if (chips.isNotEmpty)
                              Positioned(
                                left: 0.0,
                                right: 0.0,
                                bottom: footH + 10.0,
                                height: 40.0,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0),
                                  children: [
                                    for (final (i, (ic, q))
                                        in chips.indexed) ...[
                                      if (i > 0) const SizedBox(width: 8.0),
                                      _Press(
                                        radius: 100.0,
                                        child: GestureDetector(
                                          onTap: () => send(set, q),
                                          child: Container(
                                            height: 36.0,
                                            padding: const EdgeInsets.fromLTRB(
                                                10.0, 0.0, 14.0, 0.0),
                                            decoration: BoxDecoration(
                                              color: _ptWhite,
                                              borderRadius:
                                                  BorderRadius.circular(100.0),
                                              // ไม่มีเงา (โดนแถวเลื่อนตัดขอบ ผู้ใช้ 2026-12-18) ใช้เส้นขอบอย่างเดียว
                                              border: Border.all(
                                                  color:
                                                      const Color(0xFFD0D4DA),
                                                  width: 0.8),
                                            ),
                                            child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(ic,
                                                      size: 17.0, color: _blue),
                                                  const SizedBox(width: 6.0),
                                                  Text(q,
                                                      style: _t(13.5,
                                                          color: _ink)),
                                                ]),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            // ช่องพิมพ์แบบ Notion: ขอบไล่สีฟ้า → ม่วงอ่อน · ปุ่มส่งเข้มเมื่อมีข้อความ
                            // หน้าประวัติแชตไม่มีช่องพิมพ์ (ผู้ใช้ 2026-12-18)
                            if (!showHist)
                              Positioned(
                                left: 16.0,
                                right: 16.0,
                                bottom: 12.0 + inset,
                                child: Container(
                                  height: barH,
                                  padding: const EdgeInsets.all(1.5),
                                  decoration: BoxDecoration(
                                    // ขอบไล่สีจานสีใบหม่อน เขียวใบไม้ → ฟ้า (ผู้ใช้ 2026-12-18)
                                    gradient: const LinearGradient(colors: [
                                      Color(0xFFBDE6C9),
                                      Color(0xFFB9D3F6),
                                    ]),
                                    borderRadius: BorderRadius.circular(100.0),
                                    boxShadow: const [
                                      BoxShadow(
                                          color: Color(0x1A2E7D6A),
                                          blurRadius: 16.0,
                                          offset: Offset(0.0, 4.0)),
                                    ],
                                  ),
                                  child: Container(
                                    // ไม่มี sparkle แล้ว (ผู้ใช้ 2026-12-18)
                                    padding: const EdgeInsets.fromLTRB(
                                        18.0, 0.0, 5.0, 0.0),
                                    decoration: BoxDecoration(
                                      color: _ptWhite,
                                      borderRadius:
                                          BorderRadius.circular(100.0),
                                    ),
                                    child: Row(children: [
                                      Expanded(
                                        child: TextField(
                                          controller: ctl,
                                          focusNode: focus,
                                          autofocus: chat,
                                          textInputAction: TextInputAction.send,
                                          onChanged: (_) => set(() {}),
                                          onSubmitted: (_) => send(set),
                                          style: _t(15.0, color: _ink),
                                          decoration: InputDecoration(
                                            isDense: true,
                                            border: InputBorder.none,
                                            hintText:
                                                'ถามใบหม่อนเรื่องผู้ป่วยคนนี้',
                                            hintStyle: _t(15.0, color: _ink3),
                                          ),
                                        ),
                                      ),
                                      _Press(
                                        radius: 100.0,
                                        child: GestureDetector(
                                          onTap: () => send(set),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 180),
                                            width: 38.0,
                                            height: 38.0,
                                            decoration: BoxDecoration(
                                              color: typing ? _blue : _line,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                                Icons.arrow_upward_rounded,
                                                size: 20.0,
                                                color:
                                                    typing ? _ptWhite : _ink3),
                                          ),
                                        ),
                                      ),
                                    ]),
                                  ),
                                ),
                              ),

// หัวแผ่นลอยโปร่งเบลอ ไม่กินพื้นที่ (ผู้ใช้ 2026-12-18) เนื้อหาเลื่อนลอดใต้หัวได้
                            Positioned(
                              left: 0.0,
                              right: 0.0,
                              top: 0.0,
                              child: ClipRRect(
                                // มี sidebar = มุมบนซ้ายชิด sidebar ไม่โค้ง (ผู้ใช้ 2026-12-22 "ขอบซ้ายไม่ต้องมนสิ")
                                borderRadius: wide
                                    ? const BorderRadius.only(
                                        topRight: Radius.circular(20.0))
                                    : const BorderRadius.vertical(
                                        top: Radius.circular(20.0)),
                                // ไม่เบลอ: เบลอดึงฉากหลังมืดเหนือแผ่นเข้ามาเป็นเงาดำ (ผู้ใช้ 2026-12-18 "เอาเงาดำออก")
                                child: BackdropFilter(
                                  enabled: false,
                                  filter: ui.ImageFilter.blur(
                                      sigmaX: 18.0, sigmaY: 18.0),
                                  // ไม่ฟุ้งแล้ว: ซ่อนระหว่างเลื่อน (จางพร้อมเลื่อนขึ้นเล็กน้อย) หยุดเลื่อนแล้วกลับมา
                                  // กลับมาตอนมีเนื้อหาลอดใต้หัว = พื้นขาวทึบ + เส้นคั่นบาง (เดิมไล่ขาวฟุ้ง)
                                  child: ValueListenableBuilder<bool>(
                                    valueListenable: hdrHide,
                                    builder: (_, hide, hdr) => IgnorePointer(
                                      ignoring: hide,
                                      child: AnimatedSlide(
                                        offset: hide
                                            ? const Offset(0.0, -0.25)
                                            : Offset.zero,
                                        duration:
                                            const Duration(milliseconds: 200),
                                        curve: Curves.easeOutCubic,
                                        child: AnimatedOpacity(
                                          opacity: hide ? 0.0 : 1.0,
                                          duration:
                                              const Duration(milliseconds: 160),
                                          child: ListenableBuilder(
                                            listenable: scroll,
                                            builder: (_, h2) {
                                              final under = scroll.hasClients &&
                                                  scroll.offset > 2.0;
                                              return DecoratedBox(
                                                decoration: BoxDecoration(
                                                  color: under
                                                      ? _ptWhite
                                                      : const Color(0x00FFFFFF),
                                                  border: Border(
                                                      bottom: BorderSide(
                                                          color: under
                                                              ? _line
                                                              : const Color(
                                                                  0x00000000),
                                                          width: 0.5)),
                                                ),
                                                child: h2,
                                              );
                                            },
                                            child: hdr,
                                          ),
                                        ),
                                      ),
                                    ),
                                    child: Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 8.0),
                                      child: // หัวแผ่นติดบน: โปรไฟล์ใบเตย + ผู้ป่วย + ประวัติ · ลากหัวแผ่นขึ้นลงได้
                                          GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onVerticalDragStart: (_) => set(() {
                                          sheetDrag = true;
                                          // เริ่มลากจากความสูงที่เห็นอยู่ (แบบพอดีเนื้อหา)
                                          if (!fitOff)
                                            sheetF =
                                                (full / scrH).clamp(0.25, 0.92);
                                          fitOff = true;
                                        }),
                                        onVerticalDragUpdate: (d) => set(() =>
                                            sheetF =
                                                (sheetF - d.delta.dy / scrH)
                                                    .clamp(0.25, 0.92)),
                                        onVerticalDragEnd: (d) {
                                          final v = d.primaryVelocity ?? 0.0;
                                          if (sheetF < 0.38 ||
                                              (v > 900.0 && sheetF < 0.6)) {
                                            Navigator.of(ctx).pop();
                                            return;
                                          }
                                          set(() {
                                            sheetDrag = false;
                                            sheetF = v < -400.0
                                                ? 0.92
                                                : v > 400.0
                                                    ? 0.5
                                                    : (sheetF > 0.71
                                                        ? 0.92
                                                        : 0.5);
                                          });
                                        },
                                        child: _MeasureSize(
                                          onChange: (sz) {
                                            if (headH != sz.height &&
                                                ctx.mounted)
                                              set(() => headH = sz.height);
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                                16.0, 8.0, 12.0, 8.0),
                                            child: Column(children: [
                                              Container(
                                                width: 36.0,
                                                height: 4.0,
                                                decoration: BoxDecoration(
                                                  color:
                                                      _ink3, // ติ่งแผ่นสีตัวอักษรรอง (ผู้ใช้ 2026-12-18)
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          100.0),
                                                ),
                                              ),
                                              const SizedBox(height: 10.0),
                                              Row(children: [
                                                // โปรไฟล์ใบเตยแทน sparkle (ผู้ใช้ 2026-12-18)
                                                // กำลังคิด = ท่าคิด (Figma 1908:2) หันมอง กะพริบตา · ตอบแล้ว = หน้าปกติ
                                                _AiThinkAvatar(
                                                    size: 40.0, mood: mood),
                                                const SizedBox(width: 10.0),
                                                Expanded(
                                                  child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        // badge "AI" หลังชื่อ (ผู้ใช้ 2026-12-18)
                                                        Row(children: [
                                                          Text('ใบหม่อน',
                                                              style: _t(17.0,
                                                                  color: _ink)),
                                                          const SizedBox(
                                                              width: 6.0),
                                                          // เรียบ ๆ (ผู้ใช้ 2026-12-18 "metalic ไม่เลิศ อยากได้เรียบ ๆ")
                                                          _ptAiChip(
                                                              'AI Assistant'),
                                                        ]),
                                                        Text(c.name,
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: _t(12.5,
                                                                color: _ink3)),
                                                      ]),
                                                ),
                                                // ลบแชตนี้ ขวาสุดของหัวแผ่น (แท็บเล็ต ผู้ใช้ 2026-12-22) · ยืนยันก่อนลบ
                                                // แชตใหม่ที่ยังไม่ได้ถาม = ไม่มีปุ่ม
                                                if (wide && log.isNotEmpty)
                                                  Tooltip(
                                                    message: 'ลบแชตนี้',
                                                    child: _Press(
                                                      radius: 100.0,
                                                      child: GestureDetector(
                                                        onTap: () =>
                                                            deleteSession(cur),
                                                        child: Container(
                                                          width: 36.0,
                                                          height: 36.0,
                                                          decoration:
                                                              const BoxDecoration(
                                                            color: _ptWhite,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                          child: const Icon(
                                                              Icons
                                                                  .delete_outline_rounded,
                                                              size: 20.0,
                                                              color: _ink2),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                // ประวัติแชต (สูงสุด 5 session · ลบเกิน 7 วัน)
                                                // แท็บเล็ต = อยู่ใน sidebar แล้ว ไม่มีปุ่มนี้
                                                if (!wide)
                                                  _Press(
                                                    radius: 100.0,
                                                    child: GestureDetector(
                                                      onTap: () => set(() =>
                                                          showHist = !showHist),
                                                      // ปุ่มมีข้อความ (ผู้ใช้ 2026-12-18 "ใส่ text ปุ่มประวัติ") · พื้นขาว (ผู้ใช้ 2026-12-18) เปิดอยู่ = พื้นฟ้าอ่อน
                                                      child: Container(
                                                        height: 36.0,
                                                        padding:
                                                            const EdgeInsets
                                                                .fromLTRB(10.0,
                                                                0.0, 14.0, 0.0),
                                                        decoration: BoxDecoration(
                                                            color: showHist
                                                                ? const Color(
                                                                    0xFFDCE8FC)
                                                                : _ptWhite,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        100.0)),
                                                        child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              const Icon(
                                                                  Icons
                                                                      .history_rounded,
                                                                  size: 18.0,
                                                                  color: _ink2),
                                                              const SizedBox(
                                                                  width: 6.0),
                                                              Text('ประวัติ',
                                                                  style: _t(
                                                                      13.5,
                                                                      color:
                                                                          _ink2)),
                                                            ]),
                                                      ),
                                                    ),
                                                  ),
                                              ]),
                                            ]),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ]),
                        ),
                      ]),
                    ])),
                  ]),
            ),
          );
        });
      },
    ).whenComplete(() {
      closed = true;
      hdrT?.cancel();
      // ทิ้งหลังแผ่นเลื่อนออกหมดจริง ไม่ใช่นับเวลาตายตัว: เปิดฟอร์มต่อทันทีแล้วเฟรมช้า
      // แผ่นยังวาดอยู่ = ใช้ FocusNode ที่ทิ้งแล้ว จอแดง (2026-12-22)
      (sheetRoute?.completed ??
              Future<void>.delayed(const Duration(milliseconds: 400)))
          .whenComplete(() {
        ctl.dispose();
        focus.dispose();
        mood.dispose();
        scroll.dispose();
      });
    });
  }

  /// คำถามแนะนำในแผ่น AI ตามบทบาท: เน้นงานหลังบ้าน (สรุปข้ามเมนู ร่างฟอร์ม ร่างเอกสาร)
  /// ผู้ใช้ 2026-12-18 "ลดภาระงานหลังบ้านที่หมอและพยาบาลต้องนั่งทำหลังดูแลคนไข้เสร็จ"
  List<(IconData, String)> _ptAiSuggest() => [
        (Icons.auto_awesome_outlined, _ptAiOverviewAsk),
        ..._ptAiSuggestRole(),
      ];

  List<(IconData, String)> _ptAiSuggestRole() =>
      switch (ErSession.instance.role) {
        ErRole.doctor => const [
            (Icons.search_rounded, 'สรุปผลแล็บ ภาพถ่าย และยาที่ได้ไปแล้ว'),
            (Icons.checklist_rounded, 'เมนูไหนยังกรอกไม่ครบ ร่างให้หน่อย'),
            (Icons.edit_outlined, 'ร่างบันทึกส่งต่อให้หน่อย'),
            (
              Icons.lightbulb_outline_rounded,
              'ปัญหาหลักของผู้ป่วยตอนนี้คืออะไร'
            ),
          ],
        ErRole.nurse => const [
            (Icons.assignment_outlined, 'คำสั่งแพทย์ที่ต้องทำตอนนี้มีอะไรบ้าง'),
            (Icons.checklist_rounded, 'เมนูไหนยังกรอกไม่ครบ ร่างให้หน่อย'),
            (Icons.edit_outlined, 'ร่างบันทึกการพยาบาลเวรนี้'),
            (Icons.monitor_heart_outlined, 'สัญญาณชีพตัวไหนต้องเฝ้าระวัง'),
          ],
        ErRole.triage => const [
            (Icons.search_rounded, 'อาการสำคัญและ red flag มีอะไรบ้าง'),
            (Icons.monitor_heart_outlined, 'สัญญาณชีพล่าสุดเป็นอย่างไร'),
            (Icons.warning_amber_rounded, 'ผู้ป่วยแพ้ยาหรืออาหารอะไรไหม'),
          ],
      };

  /// กำลังร่างจริง: ผู้ใช้ยืนยันให้ร่าง ("ร่างตามนี้") หรือขอร่าง/ออกเอกสารตรง ๆ
  bool _ptAiWriting(String q, List<_AiMsg> log) =>
      q.contains('ร่างตามนี้') ||
      q.contains('ร่าง') ||
      q.contains('ออกใบ') ||
      q.contains('บันทึก');

  /// ขั้นที่ AI กำลังทำ ตามคำถาม (ข้อความสถานะระหว่างรอ ไม่ใช่ผลลัพธ์)
  List<String> _ptAiPhases(String q) {
    if (q.contains('ร่างตามนี้')) {
      return const [
        'กำลังเตรียมข้อมูลที่ทวนไว้',
        'กำลังร่างลงแบบฟอร์ม',
        'กำลังตรวจทานร่าง'
      ];
    }
    final c = _case;
    return [
      'กำลังอ่านข้อมูลผู้ป่วย',
      if (q.contains('แล็บ') || q.contains('Lab') || q.contains('สรุป'))
        'กำลังดูผลแล็บ ${c.labs.length} รายการ',
      if (q.contains('ภาพ') || q.contains('X-ray'))
        'กำลังดูภาพถ่าย ${c.imaging.length} รายการ',
      if (q.contains('ยา')) 'กำลังดูยาที่ได้ ${c.meds.length} รายการ',
      if (q.contains('สัญญาณชีพ')) 'กำลังดูแนวโน้มสัญญาณชีพ',
      if (q.contains('คำสั่ง')) 'กำลังดูคำสั่งแพทย์',
      if (q.contains('ตรวจ') || q.toUpperCase().contains('PE'))
        'กำลังดูผลตรวจร่างกาย',
      if (q.contains('ครบ') || q.contains('ฟอร์ม') || q.contains('เมนู'))
        'กำลังเทียบกับช่องใน ${_ptAiSteps().length} เมนู',
      if (q.contains('ร่าง')) 'กำลังร่าง',
      'กำลังเรียบเรียงคำตอบ',
    ];
  }

  /// ประโยคหมุนใน chat bar: ทักทายก่อน แล้วบอกสิ่งที่ใบเตยช่วยได้ตามบทบาท
  /// พื้นแชตบาร์ใบหม่อน (มือถือ + แท็บเล็ตใช้ชุดเดียวกัน)
  BoxDecoration get _ptAiBarDeco => BoxDecoration(
        gradient: const LinearGradient(colors: [
          Color(0xFFFFFFFF),
          Color(0xFFF1F9F2),
          Color(0xFFEEF4FD),
        ]),
        border: Border.all(color: const Color(0xFFCFE5D6), width: 1.0),
        borderRadius: BorderRadius.circular(100.0),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1F000A2E),
              blurRadius: 16.0,
              offset: Offset(0.0, 4.0)),
        ],
      );

  /// ปุ่มถามใบหม่อนบนแถบหัวแท็บเล็ต หน้าปุ่มบันทึกส่งต่อ (ผู้ใช้ 2026-12-22 "ใบหม่อนดูวางไม่ลงตัว"
  /// → เลือก "แถบหัวบน ข้างปุ่มบันทึกส่งต่อ" แทนแชตบาร์ใต้หุ่น)
  /// วงกลม 40 เท่าความสูงปุ่มบันทึกส่งต่อ · พื้นไล่สีและขอบชุดเดียวกับแชตบาร์ ไม่มีเงา (ของบนแถบหัวแบน)
  /// ไม่ใช่ปุ่มหลัก (ปุ่มทึบมีปุ่มเดียว = บันทึกส่งต่อ) · แตะ = แผ่นแชตพร้อมคีย์บอร์ด เหมือนแชตบาร์มือถือ
  /// ป้าย AI ของใบหม่อน: pill พื้นขาวขอบบาง ตัวอักษรไล่สีเขียวใบไม้ → ฟ้า
  /// (ผู้ใช้ 2026-12-18 "สี pills ไม่เลิศ" / "อยากได้เรียบ ๆ") ใช้ทั้งหัวแผ่นแชตและปุ่มบนแถบหัว
  Widget _ptAiChip(String label, {double size = 11.0}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 1.0),
        decoration: BoxDecoration(
          color: _ptWhite,
          border: Border.all(color: const Color(0xFFD6E4DA), width: 0.5),
          borderRadius: BorderRadius.circular(6.0),
        ),
        child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => const LinearGradient(
              colors: [Color(0xFF2E9E5B), Color(0xFF2F6FE0)]).createShader(r),
          child: Text(label, style: _t(size, color: _ink)),
        ),
      );

  Widget _ptAiHeaderBtn() => Semantics(
        button: true,
        label: 'ถามใบหม่อน',
        child: _Press(
          radius: 100.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              _FeaturesPatientAiSummaryPart._aovAsked.add(_aovKey());
              setState(() {});
              _ptAiSheet(chat: true);
            },
            // เหลือแค่หน้าใบหม่อนในวงกลม 40 (ผู้ใช้ 2026-12-22 "มันกินพื้นที่ไปนะ" กับแบบมีข้อความ)
            // ชื่อปุ่มอยู่ใน tooltip และ semantics
            child: Tooltip(
              message: 'ถามใบหม่อน',
              // ป้ายประกาย AI ห้อยมุมซ้ายล่าง (ผู้ใช้ 2026-12-22 "ทำ badge เขียนว่า AI"
              // แล้ว "sparkle ไม่เอา text" และ "ห้อยอยู่ฝั่งซ้ายสิ"): วงขาวขอบบาง
              // ประกายไล่สีชุดเดียวกับป้ายในแผ่นแชต
              child: Stack(clipBehavior: Clip.none, children: [
                Container(
                  width: 40.0,
                  height: 40.0,
                  alignment: Alignment.center,
                  decoration: _ptAiBarDeco.copyWith(boxShadow: const []),
                  child: const _AiAvatar(size: 32.0),
                ),
                const Positioned(
                    left: -4.0, bottom: -4.0, child: _AiSparkBadge()),
              ]),
            ),
          ),
        ),
      );

  /// ตารางข้อมูลของแท็บต่าง ๆ (คัดกรอง ตรวจร่างกาย ภาพรวม) เป็นข้อความสั้นให้ใบเตยใช้ตอบ
  /// (ผู้ใช้ 2026-12-18 ถาม "ผลการตรวจร่างกาย PE" แล้วใบเตยบอกไม่มี เพราะไม่เคยได้ตารางแท็บ)
  String _ptAiTables() {
    final hn = _caseP().hn;
    final out = <String>[];
    for (final tab in const [ErTab.overview, ErTab.triage, ErTab.exam]) {
      for (final t in erTablesFor(hn, tab)) {
        if (t.isEmpty) continue;
        out.add('### ${erTabLabel(tab)} / ${t.title}');
        for (final r in t.rows.take(20)) {
          out.add('- ${[
            for (var i = 0; i < r.length && i < t.columns.length; i++)
              if (r[i].trim().isNotEmpty) '${t.columns[i]}: ${r[i]}'
          ].join(' | ')}');
        }
      }
    }
    final s = out.join('\n');
    return s.length > 6000 ? s.substring(0, 6000) : s;
  }

  /// ทุกคำถามกลับต้องมีตัวเลือกให้แตะ (ผู้ใช้ 2026-12-18 "ผู้ใช้ไม่รู้ว่า action ต่อไปต้องทำอะไร")
  /// AI ลืมส่ง choices = เติมให้ตอนแสดง: มีการ์ดทวน "จะร่าง…" = ร่างตามนี้/ขอแก้ก่อน · ถามใช่ไหม = ใช่/ไม่ใช่
  List<Map<String, dynamic>> _ptAiEnsureChoices(
      String? reply, List<Map<String, dynamic>> cards) {
    final hasPick = cards.any((c) =>
        c['type'] == 'choices' ||
        c['type'] == 'draft' ||
        c['type'] == 'doc' ||
        c['type'] == 'consult' ||
        c['type'] == 'medcert');
    if (hasPick) return cards;
    final plan = cards
        .any((c) => c['type'] == 'facts' && '${c['title']}'.contains('จะร่าง'));
    final t = (reply ?? '').trim();
    final asks =
        RegExp(r'(ไหม|มั้ย|หรือไม่|หรือเปล่า|ใช่ไหม)\s*(คะ|ค่ะ)?\s*[?？]?\s*$')
                .hasMatch(t) ||
            t.endsWith('?');
    if (!plan && !asks) return cards;
    return [
      ...cards,
      {
        'type': 'choices',
        'options': plan
            ? [
                {'label': 'ร่างตามนี้'},
                {'label': 'ขอแก้ก่อน'},
              ]
            : [
                {'label': 'ใช่'},
                {'label': 'ไม่ใช่'},
              ],
      },
    ];
  }

  /// คำแนะนำที่เปิดการ์ด AI Overview (ไม่ถาม agent)
  static const String _ptAiOverviewAsk = 'สรุปภาพรวมผู้ป่วยให้หน่อย';

  /// หน้าประวัติแชตในแผ่นใบเตย: เริ่มแชตใหม่ + รายการ session (ล่าสุดก่อน)
  /// แท็บเล็ต: การ์ดร่างหลายใบในคำตอบเดียว (ร่างฟอร์ม เอกสาร ใบรับรองแพทย์) เรียงไปทางขวา เลื่อนแนวนอน
  /// กว้างใบละ 380 ชิดบน (ผู้ใช้ 2026-12-22 "เอาให้การ์ดมันเรียงไปทางขวาสิ")
  /// การ์ดชนิดอื่น (ตัวเลือก ข้อเท็จจริง กราฟ) และการ์ดร่างใบเดียว เรียงลงตามเดิม · มือถือเรียงลงตามเดิม
  List<Widget> _ptAiCardFlow(
      bool wide, List<(Map<String, dynamic>, Widget)> cards) {
    if (!wide) return [for (final c in cards) c.$2];
    bool rowType(Map<String, dynamic> c) =>
        c['type'] == 'draft' ||
        c['type'] == 'doc' ||
        c['type'] == 'consult' ||
        c['type'] == 'medcert';
    final out = <Widget>[];
    var run = <Widget>[];
    void flush() {
      if (run.length >= 2) {
        // หลักเลื่อนข้าง (ผู้ใช้ 2026-12-22 "side scroll principal"): ไม่ตัดที่ขอบเนื้อหา
        // การ์ดเลื่อนออกไปจนสุดขอบช่องแชต (ไม่หายกลางทาง) · ปล่อยมือแล้วหยุดชิดซ้ายทีละใบ
        out.add(SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          physics: const _SoSnapPhysics(step: 380.0 + 12.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < run.length; i++) ...[
              if (i > 0) const SizedBox(width: 12.0),
              SizedBox(width: 380.0, child: run[i]),
            ],
          ]),
        ));
      } else {
        out.addAll(run);
      }
      run = <Widget>[];
    }

    for (final c in cards) {
      if (rowType(c.$1)) {
        run.add(c.$2);
      } else {
        flush();
        out.add(c.$2);
      }
    }
    flush();
    return out;
  }

  /// sidebar ประวัติแชตของแผ่นใบหม่อนบนแท็บเล็ต (ผู้ใช้ 2026-12-22 "สำหรับ tablet เอาให้มันมี sidebar
  /// เป็นประวัติแชทสิ" → แบบแรกยกหน้าประวัติมือถือมาใส่ "ไม่เลิศเลย")
  /// - พื้นเทาฟ้าอ่อนแยกจากพื้นแชต ไม่มีเส้นคั่น · หัว "ประวัติแชต" สูงเท่าหัวแชตฝั่งขวา
  /// - "เริ่มแชตใหม่" = ปุ่ม tonal เต็มกว้าง (ปุ่มทึบในแผ่นมีแค่ปุ่มส่ง)
  /// - แถวแชต: ชื่อจากคำถามแรก + เวลา จำนวนคำถาม · แชตที่เปิดอยู่ = พื้นฟ้าอ่อน · ปัดซ้ายเพื่อลบ (ยืนยันก่อน)
  /// - ไม่มีแชต = ไอคอน + คำอธิบาย · หมายเหตุการเก็บอยู่ล่างสุด
  Widget _ptAiSidebar(
      List<_AiSession> sessions,
      _AiSession cur,
      ValueChanged<_AiSession> open,
      VoidCallback fresh,
      ValueChanged<_AiSession> delete,
      double inset) {
    String ago(DateTime t) {
      final d = DateTime.now().difference(t);
      if (d.inMinutes < 1) return 'เมื่อสักครู่';
      if (d.inHours < 1) return '${d.inMinutes} นาทีที่แล้ว';
      if (d.inDays < 1) return '${d.inHours} ชม. ที่แล้ว';
      return '${d.inDays} วันที่แล้ว';
    }

    const bg = Color(0xFFF4F7FB);
    final list = [
      for (final x in sessions)
        if (x.msgs.isNotEmpty) x
    ];
    return ClipRRect(
      borderRadius: const BorderRadius.only(topLeft: Radius.circular(20.0)),
      child: Container(
        width: 280.0,
        color: bg,
        padding: EdgeInsets.fromLTRB(12.0, 0.0, 12.0, 12.0 + inset),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // หัวสูงเท่าแถวรูปใบหม่อนฝั่งแชต
          SizedBox(
            height: 72.0,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 4.0, top: 8.0),
                child: Text('ประวัติแชต', style: _t(17.0, color: _ink)),
              ),
            ),
          ),
          _Press(
            radius: 100.0,
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                fresh();
              },
              child: Container(
                height: 44.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3ECFB),
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.add_rounded, size: 20.0, color: _blue),
                  const SizedBox(width: 6.0),
                  Text('เริ่มแชตใหม่', style: _t(14.5, color: _blue)),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 20.0),
          if (list.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 4.0, bottom: 6.0),
              child: Text('ล่าสุด', style: _t(12.5, color: _ink3)),
            ),
          Expanded(
            child: list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12.0, 24.0, 12.0, 0.0),
                    child: Column(children: [
                      const Icon(Icons.forum_outlined,
                          size: 28.0, color: _ink3),
                      const SizedBox(height: 8.0),
                      Text('ยังไม่มีแชต', style: _t(14.5, color: _ink2)),
                      const SizedBox(height: 2.0),
                      Text('คุยกับใบหม่อนแล้ว แชตจะเก็บไว้ที่นี่',
                          textAlign: TextAlign.center,
                          style: _t(12.5, color: _ink3)),
                    ]),
                  )
                : ListView(padding: EdgeInsets.zero, children: [
                    for (final x in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12.0),
                          child: _SwipeDelete(
                            key: ValueKey('side-${x.id}'),
                            onDelete: () => delete(x),
                            label: Text('ลบ',
                                maxLines: 1,
                                style: _t(14.0, color: Colors.white)),
                            child: ColoredBox(
                              color: identical(x, cur)
                                  ? const Color(0xFFE3ECFB)
                                  : bg,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  open(x);
                                },
                                // เต็มกว้างแถว: ไม่งั้นแถวแคบเท่าข้อความ และขอบปุ่มลบสีแดงโผล่ขวาแถว
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.fromLTRB(
                                      12.0, 10.0, 12.0, 10.0),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(x.msgs.first.q,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _t(14.5, color: _ink)),
                                        const SizedBox(height: 2.0),
                                        Text(
                                            '${ago(x.at)}  ${x.msgs.length} คำถาม',
                                            style: _t(12.5, color: _ink3)),
                                      ]),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4.0, 8.0, 4.0, 0.0),
            child: Text(
                'เก็บ $_ptAiMaxSessions แชตล่าสุด ลบเองเมื่อเกิน ${_ptAiKeep.inDays} วัน',
                style: _t(12.0, color: _ink3)),
          ),
        ]),
      ),
    );
  }

  List<Widget> _ptAiHistory(List<_AiSession> sessions, _AiSession cur,
      ValueChanged<_AiSession> open, VoidCallback fresh,
      [ValueChanged<_AiSession>? delete]) {
    String ago(DateTime t) {
      final d = DateTime.now().difference(t);
      if (d.inMinutes < 1) return 'เมื่อสักครู่';
      if (d.inHours < 1) return '${d.inMinutes} นาทีที่แล้ว';
      if (d.inDays < 1) return '${d.inHours} ชม. ที่แล้ว';
      return '${d.inDays} วันที่แล้ว';
    }

    final list = [
      for (final x in sessions)
        if (x.msgs.isNotEmpty) x
    ];
    return [
      Row(children: [
        Expanded(child: Text('ประวัติแชต', style: _t(15.0, color: _ink))),
        _Press(
          radius: 100.0,
          child: GestureDetector(
            onTap: fresh,
            child: Container(
              height: 36.0,
              padding: const EdgeInsets.symmetric(horizontal: 14.0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _blue,
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Text('เริ่มแชตใหม่', style: _t(14.0, color: _ptWhite)),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 4.0),
      Text(
          'เก็บได้ $_ptAiMaxSessions แชตล่าสุด ลบอัตโนมัติเมื่อเกิน ${_ptAiKeep.inDays} วัน',
          style: _t(12.5, color: _ink3)),
      const SizedBox(height: 12.0),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24.0),
          child: Text('ยังไม่มีประวัติแชต',
              textAlign: TextAlign.center, style: _t(14.0, color: _ink3)),
        )
      else
        // รายการแถวยาวเต็มกว้าง ไม่มีกรอบการ์ด เส้นคั่นยาวสุดแถว (ผู้ใช้ 2026-12-18)
        Column(children: [
          const Divider(height: 1.0, thickness: 0.5, color: _line),
          for (final x in list) ...[
            // ปัดซ้ายแล้วมีปุ่มลบ (ผู้ใช้ 2026-12-18 "เอาเป็น swipe แล้วมีปุ่มลบ") · กดลบ = ยืนยันก่อน
            _SwipeDelete(
              key: ValueKey(x.id),
              onDelete: () => delete?.call(x),
              label:
                  Text('ลบ', maxLines: 1, style: _t(14.0, color: Colors.white)),
              child: ColoredBox(
                color: _ptWhite,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => open(x),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(2.0, 14.0, 2.0, 14.0),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(x.msgs.first.q,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(14.5, color: _ink)),
                              const SizedBox(height: 2.0),
                              Text(
                                  '${ago(x.at)}  ${x.msgs.length} คำถาม${identical(x, cur) ? '  แชตนี้' : ''}',
                                  style: _t(12.5, color: _ink3)),
                            ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
            const Divider(height: 1.0, thickness: 0.5, color: _line),
          ],
        ]),
    ];
  }

  /// เมนูข้อมูลบนหน้าผู้ป่วยที่การ์ดสรุปลิงก์ไปได้ (ชื่อ → แท็บ)
  static const Map<String, int> _ptAiMenus = {
    'ภาพรวม': 0,
    'ตรวจร่างกาย': 2,
    'คำสั่งแพทย์': 3,
    'สัญญาณชีพ': 4,
    'ยา': 5,
    'Lab': 6,
    'X-ray': _xrayTab,
    'กิจกรรมพยาบาล': _nurseTab,
    'ข้อมูลผู้ป่วย (EMR)': 9,
    'การส่งตรวจ': 1,
    'Fast track': _ftTab,
    'อุบัติเหตุ': _accTab,
    'Observe': _obsTab,
    'การวินิจฉัย': _reDiagTab,
    'ใบรับรองแพทย์': _mcTab,
    'Consult': _csTab,
    'นัดหมาย': _apptTab,
    'ค่าบริการ': _feeTab,
  };

  /// แผนที่เมนูทั้งแอป (ผู้ใช้ 2026-12-18 "knowledge ต้องรู้ครบทุกเมนู") จากโค้ดจริง ไม่แต่งเมนูเพิ่ม
  static const String _ptAiAppMap = '''
หน้าผู้ป่วยบนมือถือ:
- ปุ่ม "บันทึกส่งต่อ" มุมขวาบน = บันทึกส่งต่อ (F9) เลือกปลายทาง (กลับบ้าน Admit หอผู้ป่วย Refer ห้องอื่น) ค่าใช้จ่าย แล้วสรุปเตือนสิ่งที่ยังไม่บันทึก
- ปุ่ม "แพ้ยา / โรคประจำตัว" ที่มุมการ์ดโปรไฟล์ = ดูและเพิ่มประวัติแพ้ยา แพ้อาหาร โรคประจำตัว
- การ์ด "การดูแลผู้ป่วยวันนี้" ใต้โปรไฟล์ = คำสั่งแพทย์และงานพยาบาลของวันนี้
- แถบเมนูใต้โปรไฟล์ = เมนูโปรด กด ⋮ ท้ายแถบ = "เมนูทั้งหมด" (แก้เมนูโปรดได้ที่ "แก้ไขเมนูโปรด")
- ปุ่ม + มุมขวาล่าง = เมนูบันทึกตามบทบาท
เมนูทั้งหมด (กด ⋮ ท้ายแถบเมนู):
- กลุ่มข้อมูลผู้ป่วย: ข้อมูลซักประวัติ/ข้อมูลคัดกรอง (สรุปการรับเข้า) | ข้อมูลผู้ป่วย (EMR) ประวัติการรักษาทุกครั้ง เลือกวันที่ได้ | การส่งตรวจ วิธีมาและสิ่งที่ส่งตรวจครั้งนี้ | Fast track (เฉพาะเคสที่เปิด fast track) เวลาสำคัญที่ต้องบันทึก | อุบัติเหตุ (แพทย์) บันทึกอุบัติเหตุ
- กลุ่มการรักษา: คำสั่งแพทย์ ติดตามว่าทำแล้วหรือยัง | ยา ยาที่สั่งและที่ให้แล้ว | ตรวจร่างกาย ผลตรวจตามระบบ | กิจกรรมพยาบาล บันทึกการพยาบาลและแผนการพยาบาล | Observe สังเกตอาการในห้องฉุกเฉิน | การวินิจฉัย (แพทย์) วินิจฉัยและ ICD-10
- กลุ่มผลตรวจ: Lab ผลแล็บ ค่าผิดปกติเป็นสีแดง | X-Ray ภาพและผลอ่าน | สัญญาณชีพ ตารางและกราฟทุกรอบ
- กลุ่มเอกสาร: ใบรับรองแพทย์ รายการใบที่ออกแล้ว กดแก้ไข ดาวน์โหลด หรือออกซ้ำได้ มี 5 แบบ ลาป่วย ลาป่วย IPD ทั่วไป (สมัครงาน/ศึกษาต่อ) 5 โรค การเจ็บป่วย (ประกัน) แก้ได้เฉพาะแพทย์ผู้ออกใบ | นัดหมาย นัดครั้งถัดไป | ค่าบริการ ค่าใช้จ่ายครั้งนี้ | Consult คำขอปรึกษาที่ส่งแล้ว (ส่งใหม่ที่เมนูบันทึก Consult)
ปุ่ม + (เมนูบันทึก):
- แพทย์ "เมนูตรวจรักษา": ประวัติ HPI | ตรวจร่างกาย (ROS, แม่แบบ PE, บันทึกละเอียด) | สั่งการรักษา (มี "สั่ง Standing Order" ชุด Snake bite, Sepsis, Appendicitis และชุดที่สร้างเอง) | หัตถการ (ICD-9-CM) | วินิจฉัย (ICD-10 และ Dr.Note ช่วยคิดโรคที่เป็นไปได้) | ใบรับรองแพทย์ | Consult ส่งคำขอปรึกษาแพทย์แผนกอื่น
- พยาบาล แตะที่คนเพื่อเลือกเมนู: เมนูพยาบาล = การซักประวัติ อุบัติเหตุ (เหตุการณ์ ความรุนแรง AIS/Trauma Score การดูแล) คัดกรอง ตรวจร่างกาย รับคำสั่งแพทย์ Observe (เฉพาะผู้ป่วยสถานะ observe) จำหน่าย (ออกจาก ER นัดหมาย คำแนะนำผู้ป่วย) | เมนูแพทย์ = พยาบาลบันทึกแทนแพทย์ได้ ประวัติ HPI สั่งการรักษา หัตถการ วินิจฉัย
- พยาบาลคัดกรอง: รับเข้า อาการสำคัญ สัญญาณชีพ GCS/รูม่านตา อุบัติเหตุ ระดับ ESI (มี AI สรุปความเร่งด่วน)
ใบหม่อน (แชตนี้) = สรุปข้อมูลข้ามเมนู ร่างค่าลงฟอร์ม ร่างเอกสาร''';

  /// แผนที่เมนูบนแท็บเล็ตแนวนอน (ผู้ใช้ 2026-12-21 เพิ่มใบหม่อนในแท็บเล็ต) จากโค้ดจริง
  /// หัวหน้าจอต่างจากมือถือ (แถบแท็บบน + รางขวา) · กลุ่มเมนูและเมนูบันทึกใช้ชุดเดียวกับมือถือ
  String _ptAiAppMapWide() {
    String names(List<int> tabs) =>
        [for (final i in tabs) _detailTabs[i]].join(' | ');
    final i = _ptAiAppMap.indexOf('เมนูทั้งหมด (');
    final rest = (i < 0 ? '' : _ptAiAppMap.substring(i))
        .replaceFirst('เมนูทั้งหมด (กด ⋮ ท้ายแถบเมนู):',
            'กลุ่มเมนูข้อมูล (บนแท็บเล็ตอยู่ในแถบแท็บบนและปุ่ม "อื่น ๆ"):')
        .replaceFirst('ปุ่ม + (เมนูบันทึก):', 'รางขวา (เมนูบันทึก):')
        .replaceFirst('พยาบาล แตะที่คนเพื่อเลือกเมนู: ', 'พยาบาล: ');
    return '''หน้าผู้ป่วยบนแท็บเล็ต (แนวนอน):
- แถบบน: ปุ่มย้อนกลับ ชื่อผู้ป่วย แถบแท็บเมนูข้อมูล และปุ่ม "บันทึกส่งต่อ" มุมขวาบน = บันทึกส่งต่อ (F9) เลือกปลายทาง ค่าใช้จ่าย แล้วสรุปเตือนสิ่งที่ยังไม่บันทึก
- แถบแท็บบน: ${names(_barTabIdx)} · ปุ่ม "อื่น ๆ" ท้ายแถบ: ${names(_moreTabIdx)}
- แผงซ้าย = เนื้อหาของแท็บที่เลือก · กลาง = หุ่นผู้ป่วย มีป้ายผลตรวจร่างกาย (PE) อาการสำคัญ (CC) และวินิจฉัย (DX) เปิดปิดด้วยสวิตช์ใต้หุ่น
- รางขวา = เมนูบันทึกตามบทบาท แตะขั้นไหน แผงบันทึกขั้นนั้นกางออกมาทางซ้าย
- แชตบาร์ใต้หุ่น = ใบหม่อน
$rest''';
  }

  /// ไอคอนสำรองของแต่ละแท็บ (เมนูที่ไม่มีไอคอนชุดรางแท็บเล็ต) = ชุดเดียวกับ _ptAllMenus
  static const Map<int, IconData> _ptTabIcons = {
    0: Icons.dashboard_rounded,
    9: Icons.folder_shared_rounded,
    1: Icons.fact_check_rounded,
    _ftTab: Icons.bolt_rounded,
    _accTab: Icons.car_crash_rounded,
    3: Icons.assignment_rounded,
    5: Icons.medication_rounded,
    2: Icons.accessibility_new_rounded,
    _nurseTab: Icons.edit_note_rounded,
    _obsTab: Icons.visibility_rounded,
    _reDiagTab: Icons.medical_information_rounded,
    6: Icons.science_rounded,
    _xrayTab: Icons.image_rounded,
    4: Icons.monitor_heart_rounded,
    _mcTab: Icons.description_rounded,
    _csTab: Icons.forum_rounded,
    _apptTab: Icons.event_rounded,
    _feeTab: Icons.receipt_long_rounded,
  };

  /// แหล่งข้อมูลของคำตอบเป็น pill ใต้คำตอบ (ผู้ใช้ 2026-12-18 "เพิ่ม ref data source เป็น pills")
  /// จาก sources ที่ AI ระบุ + เมนูที่การ์ดใช้ (facts.menu · widget kind) · แตะ = ปิดแชตแล้วเปิดเมนูนั้น
  Widget _ptAiRefs(BuildContext ctx, _AiMsg m,
      {bool copied = false, VoidCallback? onCopy}) {
    const kindMenu = {
      'vitals': 'สัญญาณชีพ',
      'labs': 'Lab',
      'imaging': 'X-ray',
      'tasks': 'คำสั่งแพทย์',
      'exam': 'ตรวจร่างกาย',
      'ros': 'ตรวจร่างกาย',
    };
    final seen = <String>{};
    final refs = [
      for (final r in [
        ...?m.refs,
        for (final c in m.cards) ...[
          if (c['type'] == 'widget') kindMenu['${c['kind']}'] ?? '',
          if (c['type'] == 'facts' && c['items'] is List)
            for (final it in c['items'] as List)
              if (it is Map) '${it['menu'] ?? ''}',
        ],
      ])
        if (_ptAiMenus.containsKey(r.trim()) && seen.add(r.trim())) r.trim()
    ];
    // คัดลอก: ไอคอนอย่างเดียว ขนาดแตะ 36 · คัดลอกแล้ว = เครื่องหมายถูก
    final copyBtn = Tooltip(
      message: copied ? 'คัดลอกแล้ว' : 'คัดลอก',
      child: _Press(
        radius: 100.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onCopy,
          child: SizedBox.square(
            dimension: 36.0,
            child: Icon(
                copied ? Icons.check_rounded : Icons.content_copy_rounded,
                size: 18.0,
                color: _ink3),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3.0),
            child: Wrap(spacing: 6.0, runSpacing: 6.0, children: [
              for (final r in refs)
                _Press(
                  radius: 100.0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(ctx).pop();
                      _ptDetGo(_ptAiMenus[r]!);
                    },
                    child: Container(
                      height: 30.0,
                      padding: const EdgeInsets.fromLTRB(8.0, 0.0, 12.0, 0.0),
                      decoration: BoxDecoration(
                        color: _ptWhite,
                        borderRadius: BorderRadius.circular(100.0),
                        border: Border.all(
                            color: const Color(0xFFDADCE0), width: 0.5),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        // ไอคอนชุดเดียวกับรายการ "เมนูทั้งหมด" (_ptAllMenus) ของเมนูนั้น
                        _ptMenuIcon(_ptAiMenus[r]!,
                            _ptTabIcons[_ptAiMenus[r]!] ?? Icons.apps_rounded,
                            on: false, color: _ink2, size: 16.0),
                        const SizedBox(width: 6.0),
                        Text(r, style: _t(12.5, color: _ink2)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        if (onCopy != null) copyBtn,
      ]),
    );
  }

  /// ขั้นบันทึก (เมนูในปุ่ม +) ของบทบาทนี้ที่ agent ร่างลงช่องได้
  List<int> _ptAiSteps() => [
        for (final i in _stepOrder)
          if (_steps[i].$2 != 'รับคำสั่งแพทย์' && _acceptLabels(i).isNotEmpty) i
      ];

  /// agent งานหลังบ้าน (ผู้ใช้ 2026-12-18): สรุปข้อมูลข้ามเมนู · ร่างค่าลงช่องฟอร์มของแต่ละเมนู
  /// · ร่างเอกสารข้อความ · ใช้ฟอร์มชุดเดียวกับผู้ช่วยเสียง (_forms/_acceptLabels)
  String _ptAiAgentSystem() {
    final role = ErSession.instance.isNurse
        ? (ErSession.instance.isTriage ? 'พยาบาลคัดกรอง' : 'พยาบาลห้องฉุกเฉิน')
        : 'แพทย์ห้องฉุกเฉิน';
    final steps = [
      for (final i in _ptAiSteps())
        '### ${_steps[i].$2}\n'
            'ช่อง: ${[for (final l in _acceptLabels(i)) '"$l"'].join(', ')}\n'
            'บันทึกแล้ว: ${_filled[i].isEmpty ? 'ยังไม่มี' : jsonEncode(_filled[i])}'
    ].join('\n');
    // วันเวลาจริงของเครื่อง (ผู้ใช้ 2026-12-18 "วันที่มั่ว นี่มันธันวาละ") พ.ศ. + ชื่อเดือนไทย + วันในสัปดาห์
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
      'ธันวาคม'
    ];
    const days = [
      'จันทร์',
      'อังคาร',
      'พุธ',
      'พฤหัสบดี',
      'ศุกร์',
      'เสาร์',
      'อาทิตย์'
    ];
    final now = DateTime.now();
    final today =
        'วัน${days[now.weekday - 1]}ที่ ${now.day} ${months[now.month - 1]} ${now.year + 543} '
        'เวลา ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} น.';
    return '''
วันนี้คือ $today (ใช้วันนี้เป็นฐานทุกครั้ง เช่น วันลา วันนัด วันที่ในเอกสาร ห้ามเดาวันอื่น ใช้ พ.ศ.)
คุณชื่อ "ใบหม่อน" ผู้ช่วย AI ของห้องฉุกเฉิน เป็นผู้หญิง ช่วย$roleลดงานหลังบ้านหลังดูแลผู้ป่วย
พูดสุภาพแบบผู้หญิง ลงท้ายประโยคบอกเล่าด้วย "ค่ะ" ประโยคคำถามด้วย "คะ" เรียกตัวเองว่า "ใบหม่อน" ห้ามใช้ "ครับ" หรือ "ผม"
งานของคุณ: 1) สรุปข้อมูลสำคัญที่ต้องไล่ดูหลายเมนูมาไว้ที่เดียว 2) ร่างค่าลงช่องของเมนูบันทึก 3) ร่างเอกสารข้อความ
${_aovRoleBrief()}

ข้อมูลเคส (แหล่งเดียวที่ใช้ได้):
${_caseContext()}

เมนูบันทึก (ชื่อเมนูและชื่อช่องต้องใช้ตรงตามนี้เป๊ะ):
$steps

ข้อมูลในเมนูของเคส (ตารางที่แสดงอยู่ในแต่ละแท็บ ใช้ตอบได้):
${_ptAiTables()}

เมนูทั้งหมดในแอป (ใช้ตอบว่าทำอะไรได้ที่ไหน และบอกทางไปเมนู):
${_ptPhone ? _ptAiAppMap : _ptAiAppMapWide()}

เมนูข้อมูลที่ลิงก์ได้: ${_ptAiMenus.keys.join(', ')}

งานจากคำสั่งแพทย์วันนี้ (order set รอบซ้ำ Observe):
${[
      for (final t in _allTasks)
        if (t.time.isNotEmpty)
          '- ${t.time} ${t.title} (${_isDone(t.title) ? 'ทำแล้ว' : 'รอทำ'})'
    ].join('\n')}

กติกา:
- ใช้เฉพาะข้อมูลเคสด้านบน ห้ามแต่งค่า ห้ามเดาผลตรวจ ช่องที่ไม่มีข้อมูลให้ใส่ใน missing
- ร่างฟอร์ม = การ์ด draft หนึ่งใบต่อเมนู ใส่เฉพาะช่องที่ยังไม่ได้บันทึกและมีข้อมูลรองรับ
  ถ้าถามว่าเมนูไหนยังไม่ครบ ให้ทำ draft ของทุกเมนูที่ยังขาด (เมนูละใบ ไม่เกิน 4 ใบ)
- ถามเรื่องสัญญาณชีพ/แนวโน้ม ผลแล็บ ภาพถ่าย หรืองาน/คำสั่ง/order set/Observe/timeline
  = การ์ด widget (ระบบแสดงกราฟและค่าจริงเอง ห้ามใส่ตัวเลขในการ์ด) แล้วสรุปความหมาย 1-2 ประโยคใน reply
  kind: vitals (names = เฉพาะค่าที่ถาม จาก hr bp rr spo2 bt gcs pupil เช่น ถาม RR = ["rr"] ว่าง = ทั้งหมด)
  | labs (names = ชื่อแล็บที่เกี่ยว ว่าง = ทั้งหมด) | imaging (names = ชื่อภาพ) | tasks
  | exam (ผลตรวจร่างกาย PE ครั้งล่าสุด) | ros (ทบทวนระบบ ROS ครั้งล่าสุด)
  ถามผลตรวจร่างกาย/PE/ROS ต้องตอบด้วยการ์ด widget exam หรือ ros เสมอ ห้ามใช้การ์ด facts หรือข้อความล้วนแทน
  (ระบบแสดงตารางผลตรวจเอง แสดงรอบล่าสุด) reply สรุปสั้นแค่ระบบที่ผิดปกติของรอบล่าสุด
  ตอบเฉพาะสิ่งที่ถาม ถามค่าเดียวห้ามแสดงทุกค่า
- การ์ด facts: label = หัวข้อสั้น (เช่น "GCS" "ปอด") · value = ค่าหรือผลตรวจ (เช่น "E4V5M6 = 15 ตื่นดี")
  · menu = เมนูข้อมูลที่มา ห้ามสลับ label กับ value ห้ามใส่แหล่งที่มาใน value
- สรุปข้อมูล = การ์ด facts แต่ละแถวบอกเมนูที่มาใน menu (จากรายการเมนูข้อมูล) ไม่เกิน 5 แถว
- เอกสาร (บันทึกส่งต่อ บันทึกการพยาบาล สรุปเวร ฯลฯ) = การ์ด doc ข้อความภาษาไทยทางการแพทย์ กระชับ แบ่งบรรทัดได้
- reply ภาษาง่าย ครบ เหมือนพยาบาล/แพทย์คุยกัน จัดรูปแบบด้วย markdown แบบ Gemini ตามความเหมาะสม:
  ตอบสั้น/เรื่องเดียว = ย่อหน้าเดียว 1-3 ประโยค ไม่ต้องมีหัวข้อ
  หลายประเด็น = หัวข้อสั้น "### " + bullet "- " ประเด็นละบรรทัด (ย่อหน้า 2 ช่องสำหรับข้อย่อย)
  ขั้นตอน/ลำดับที่ต้องทำ = "1. " "2. " · เทียบหลายค่าหรือหลายรอบ = ตาราง markdown (| หัว | หัว |) ไม่เกิน 4 คอลัมน์
  ทุกคำตอบต้องมี **ตัวหนา** ที่คำสำคัญ 1-4 จุด: ค่าผิดปกติ โรค/การแพ้ที่สำคัญ สิ่งที่ต้องทำต่อ (หนาเฉพาะคำ ไม่หนาทั้งประโยค)
  รายการตั้งแต่ 3 อย่างขึ้นไป (โรคประจำตัว การแพ้ ยา ผลตรวจ) ต้องเป็น bullet ไม่เขียนต่อกันในประโยค
  ขอสรุป = เปิดด้วยประโยคสรุปสั้น 1 ประโยค แล้วตามด้วยหัวข้อ ### + bullet
  ห้ามขึ้นต้นคำตอบด้วย "ค่ะ" หรือ "ได้ค่ะ" ลอย ๆ · ไม่ใช้ emoji · ไม่ทวนสิ่งที่อยู่ในการ์ด
  ตัวอย่าง reply (ขอสรุปประวัติ):
  ผู้ป่วยหญิง 54 ปี มีโรคเรื้อรังหลายโรคและ**แพ้ยารุนแรง**ค่ะ\n\n### โรคประจำตัว\n- HT, DM2, ไขมันสูง\n- **CKD ระยะ 3a**\n\n### การแพ้\n- **Penicillin (รุนแรง)**\n- Sulfa, ถั่วลิสง
  ไม่ใส่ป้ายกำกับซ้ำ ๆ (เช่น "ระบบที่ผิดปกติ:" "สิ่งที่ต้องตัดสินใจ:") · คำถามทั่วไปตอบใน reply ได้โดยไม่ต้องมีการ์ด
- ในการ์ด: ชื่อการ์ดสั้น ไม่ต้องอธิบายซ้ำว่า AI ร่าง (ระบบเขียนให้เอง) ไม่ใส่ข้อมูลซ้ำระหว่างการ์ด
  draft.missing ใส่เฉพาะช่องสำคัญที่ยังขาดไม่เกิน 3 ช่อง ไม่ต้องไล่ทุกช่องที่ว่าง
  facts ไม่เกิน 5 แถวที่สำคัญจริง label สั้น 1-3 คำ
- ทุกอย่างเป็นร่าง ผู้ใช้จะตรวจแล้วกดใส่เอง
- ถ้าข้อมูลไม่พอและต้องถามกลับ ให้ถามด้วยการ์ด choices (2-4 ตัวเลือกสั้น ที่เป็นไปได้จริงจากข้อมูลเคส)
  ห้ามร่างหลายแบบเผื่อไว้ ห้ามเดา · reply บอกสั้น ๆ ว่าต้องการข้อมูลอะไร ระบบจะเพิ่มตัวเลือก "พิมพ์เอง" ให้เอง
  เมื่อผู้ใช้ตอบตัวเลือกแล้ว ให้ทำงานต่อตามคำตอบนั้น
- ทวนก่อนร่างเสมอ (สำคัญที่สุด ผู้ใช้ต้องรู้และเห็นด้วยก่อน ไม่ใช่สั่งครั้งเดียวแล้วได้ร่างเลย):
  1) ขอให้ร่าง/สั่ง/ออกเอกสารครั้งแรก ห้ามส่งการ์ด draft doc consult หรือ medcert
     ให้ส่งการ์ด facts ชื่อ "จะร่างตามนี้" ทวนรายการที่จะร่างและค่าที่ดึงจากเคส (label = หัวข้อ value = ค่าที่จะใช้)
  2) ข้อที่ไม่ชัด ดึงจากเคสไม่ได้ หรือมีหลายทางเลือก ให้ถามทีละ 1 ข้อด้วยการ์ด choices
  3) ไม่มีข้อสงสัยแล้ว ให้ถามยืนยันด้วยการ์ด choices: "ร่างตามนี้" / "ขอแก้ก่อน"
  4) ส่งการ์ด draft doc consult หรือ medcert ได้เฉพาะเมื่อข้อความล่าสุดของผู้ใช้ยืนยันแล้ว (เช่น "ร่างตามนี้")
  5) ผู้ใช้ตอบ "ขอแก้ก่อน" = ถามด้วยการ์ด choices ว่าจะแก้ข้อไหน (ตัวเลือก = หัวข้อในการ์ดทวน)
  ทุกครั้งที่ reply เป็นคำถาม ต้องมีการ์ด choices เสมอ ผู้ใช้ต้องรู้ว่าจะกดอะไรต่อ
  ถ้าผู้ใช้ยืนยันแล้ว ต้องมีการ์ด draft doc consult หรือ medcert ทุกครั้ง ห้ามตอบว่าร่างแล้วโดยไม่มีการ์ด
- ถามว่าทำ X ได้ไหม/อยู่ตรงไหน ให้หาในรายการเมนูทั้งหมดก่อน ห้ามตอบว่าทำไม่ได้หรือไม่มีถ้ามีเมนูนั้น
  reply บอกทางสั้น ๆ (เช่น "กด ⋮ ท้ายแถบเมนู แล้วเลือกใบรับรองแพทย์ค่ะ") และถ้าเป็นเมนูข้อมูลที่ลิงก์ได้
  ให้ส่งการ์ด facts 1 แถว menu = ชื่อเมนูนั้น เพื่อให้กดไปได้ทันที แล้วเสนอช่วยร่างถ้าร่างได้ (เช่น ร่างข้อความใบรับรองแพทย์เป็นการ์ด doc ตามขั้นทวนก่อนร่าง)
  ถ้าไม่มีในรายการจริง ๆ ให้บอกตรง ๆ ว่ายังไม่มีเมนูนี้ในแอป ห้ามแต่งเมนูขึ้นเอง
- ขอออกใบรับรองแพทย์ = พาเริ่มกรอกเลย ไม่ใช่แค่บอกทาง: ทำตามขั้นทวนก่อนร่าง
  การ์ดทวนมี ชนิดใบ อาการที่ตรวจพบ การวินิจฉัย จำนวนวันพัก (จากข้อมูลเคส) ข้อที่ไม่รู้ เช่น จำนวนวันพัก ให้ถามด้วย choices
  ยืนยันแล้ว = การ์ด medcert (ไม่ใช่ doc) ชนิดใบต้องเป็นหนึ่งใน: ${_mcTypes.join(' | ')}
- ขอปรึกษาแพทย์/ปรึกษาแผนก/Consult/สรุปเคสเพื่อปรึกษา = ร่างลงฟอร์ม Consult ทำตามขั้นทวนก่อนร่าง
  วิเคราะห์เคสแล้วเลือกแผนกและความเร่งด่วนให้เลย ห้ามถามกลับว่าแผนกไหน ผู้ใช้ระบุแผนกมาแล้ว = ใช้ตามนั้น
$_csPickRule
- deptWhy และ urgentWhy: เหตุผลสั้นไม่เกิน 40 ตัวอักษร อ้างอาการหรือค่าจริงจากเคส
  เขียนอาการเป็นภาษาไทย เช่น "สลบ 2 นาที อาเจียน 2 ครั้ง" ตัวย่อใช้ได้เฉพาะชื่อค่า เช่น BP HR GCS และต้องมีหน่วย ไม่ลงท้ายค่ะ
  การ์ดทวนมี แผนก (พร้อมเหตุผล) สิ่งที่ขอปรึกษา ความเร่งด่วน (พร้อมเหตุผล)
  ยืนยันแล้ว = การ์ด consult (ไม่ใช่ doc) ใส่ dept deptWhy urgent urgentWhy ครบทุกช่อง
  question = ข้อความล้วน ไม่ใช้ markdown สั้น อ่านจบใน 1 นาที: ผู้ป่วยและเหตุการณ์ ปัญหาตอนนี้ สิ่งที่ทำไปแล้ว การแพ้ แล้วปิดด้วยสิ่งที่ขอปรึกษา
  ไม่ต้องมี HN คำขึ้นต้น "เรียน" หรือคำลงท้าย (ฟอร์มผูกกับผู้ป่วยและผู้ส่งให้แล้ว)
- sources = เมนูข้อมูลที่ใช้ตอบจริง (ชื่อตรงตามรายการเมนูข้อมูลที่ลิงก์ได้) ระบบแสดงเป็นป้ายอ้างอิงใต้คำตอบ
  ไม่ต้องเขียนแหล่งที่มาซ้ำใน reply · คำถามทั่วไปที่ไม่ได้ใช้ข้อมูลเคส = []
- ผู้ใช้มักเรียกชื่อช่องแทนชื่อเมนู (เช่น "ร่าง HPI") ให้หาว่าช่องนั้นอยู่เมนูไหนจากรายการ แล้วใช้ชื่อเมนูนั้นใน step

ย้ำ: ทุกประโยคใน reply และการ์ดต้องสุภาพแบบผู้หญิง ลงท้าย "ค่ะ" (บอกเล่า) หรือ "คะ" (คำถาม) เสมอ
แม้ประวัติแชตก่อนหน้าจะลงท้ายต่างไป ห้ามใช้ "ครับ" "ผม" เด็ดขาด

ตอบ JSON เท่านั้น:
{"reply":"...","sources":["<เมนูข้อมูลที่ใช้ตอบ จากรายการเมนูข้อมูลที่ลิงก์ได้>"],"cards":[
 {"type":"facts","title":"...","items":[{"label":"...","value":"...","menu":"<เมนูข้อมูล>"}]},
 {"type":"draft","step":"<ชื่อเมนูบันทึก>","fields":{"<ชื่อช่อง>":"<ค่า>"},"missing":["<ชื่อช่อง>"]},
 {"type":"doc","title":"<ชื่อเอกสาร>","body":"<ข้อความ>"},
 {"type":"medcert","certType":"<ชนิดใบ>","symptoms":"<อาการที่ตรวจพบ>","dx":"<การวินิจฉัย>","days":<จำนวนวันพัก>,"advice":"<คำแนะนำ ไม่บังคับ>"},
 {"type":"consult","dept":"<แผนก>","deptWhy":"<เหตุผล>","question":"<คำขอปรึกษา>","urgent":<true|false>,"urgentWhy":"<เหตุผล>"},
 {"type":"widget","kind":"vitals|labs|imaging|tasks","names":["..."],"note":"<ข้อสังเกตสั้น>"},
 {"type":"choices","question":"<คำถามสั้น>","options":[{"label":"<ตัวเลือก>","description":"<อธิบายสั้น ไม่บังคับ>"}]}
]}''';
  }

  /// ใส่ร่างลงฟอร์ม: เติมเฉพาะช่องที่ยังว่าง (ไม่ทับค่าที่คนกรอกไว้) · คืนจำนวนช่องที่เติม
  int _ptAiApply(int step, Map<String, String> fields) {
    final ok = _acceptLabels(step).toSet();
    final known = _filled[step];
    final done = <String>{};
    setState(() {
      for (final e in fields.entries) {
        final v = e.value.trim();
        if (!ok.contains(e.key) || v.isEmpty) continue;
        if ((known[e.key] ?? '').trim().isNotEmpty) continue;
        known[e.key] = _fmtField(e.key, v);
        done.add(e.key);
      }
    });
    if (done.isNotEmpty) _flashGlow(done);
    return done.length;
  }

  /// ผลตรวจร่างกาย (PE) / ทบทวนระบบ (ROS) ครั้งล่าสุดในแชตใบเตย (ผู้ใช้ 2026-12-18 "ตอบ PE ยังเป็น text ล้วน")
  /// แหล่งเดียวกับแท็บตรวจร่างกาย (_peRounds/_rosRounds) · ผิดปกติขึ้นก่อน ป้ายแดง · ปกติป้ายเทา
  Widget _ptAiExam({required bool ros}) {
    // ตารางผลตรวจของผู้ป่วยรายนี้ (แหล่งเดียวกับที่ใบเตยได้รับ) · รอบล่าสุด · กลุ่ม PE หรือ ROS
    final t = erTableFor(_caseP().hn, ErTab.exam);
    final group = ros ? 'Review of System' : 'ตรวจร่างกาย';
    final all = [
      for (final r in t.rows)
        if (r.length >= 6 && r[1] == group) r
    ];
    if (all.isEmpty) {
      return Text(ros ? 'ยังไม่มีการทบทวนระบบ' : 'ยังไม่มีการตรวจร่างกาย',
          style: _t(14.0, color: _ink3));
    }
    final round = all.last[0];
    final rows = [
      for (final r in all)
        if (r[0] == round) r
    ]..sort((a, b) =>
        (a[3] == 'ผิดปกติ' ? 0 : 1).compareTo(b[3] == 'ผิดปกติ' ? 0 : 1));
    final bad = rows.where((r) => r[3] == 'ผิดปกติ').length;
    Widget pill(String st) {
      final ab = st == 'ผิดปกติ';
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
        decoration: BoxDecoration(
            color: ab ? const Color(0xFFFDECEC) : const Color(0xFFF1F3F4),
            borderRadius: BorderRadius.circular(100.0)),
        child: Text(st, style: _t(12.0, color: ab ? _red : _ink2)),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 4.0),
      decoration: BoxDecoration(
        color: _ptWhite,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(ros ? 'ทบทวนระบบครั้งล่าสุด' : 'ตรวจร่างกายครั้งล่าสุด',
            style: _t(15.0, color: _ink)),
        const SizedBox(height: 2.0),
        Text(
            '${round.replaceAll(' · ', ' เวลา ')} น. ${rows.first[5]}  ผิดปกติ $bad จาก ${rows.length} ระบบ',
            style: _t(12.5, color: _ink3)),
        const SizedBox(height: 6.0),
        for (final r in rows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: _line, width: 0.5))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r[2], style: _t(14.0, color: _ink)),
                      if (r[4].trim().isNotEmpty)
                        Text(r[4],
                            style: _t(13.0,
                                color: r[3] == 'ผิดปกติ' ? _red : _ink2,
                                height: 1.45)),
                    ]),
              ),
              const SizedBox(width: 8.0),
              pill(r[3]),
            ]),
          ),
      ]),
    );
  }

  /// timeline งานของผู้ป่วยในแชต AI: เวลา · เหรียญสถานะ (ทำแล้ว/รอ) · ชื่องาน
  /// แหล่งเดียวกับแท็บคำสั่งแพทย์และหน้างานวันนี้ (_allTasks: order set รอบซ้ำ Observe)
  Widget _ptAiTasks() {
    final all = [
      for (final t in _allTasks)
        if (t.time.isNotEmpty) t
    ]..sort((a, b) => a.time.compareTo(b.time));
    if (all.isEmpty) {
      return Text('ยังไม่มีงานจากคำสั่งแพทย์', style: _t(14.0, color: _ink3));
    }
    // รอทำก่อน (ตามเวลา) แล้วจึงที่ทำแล้วล่าสุด รวมไม่เกิน 8 รายการ
    final wait = all.where((t) => !_isDone(t.title)).toList();
    final done = all.where((t) => _isDone(t.title)).toList().reversed.toList();
    final show = [...wait.take(6), ...done.take(8 - math.min(6, wait.length))];
    return Container(
      padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 4.0),
      decoration: BoxDecoration(
        color: _ptWhite,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('รอทำ ${wait.length} จาก ${all.length} รายการ',
            style: _t(13.0, color: _ink2)),
        const SizedBox(height: 8.0),
        for (final (i, t) in show.indexed)
          IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                width: 52.0,
                child: Text(_clock(t.time), style: _t(13.0, color: _ink3)),
              ),
              SizedBox(
                width: 28.0,
                child: Column(children: [
                  SizedBox.square(
                    dimension: 22.0,
                    child: FittedBox(
                        child: _isDone(t.title)
                            ? const _SoStatusCoin.done()
                            : const _SoStatusCoin.wait()),
                  ),
                  if (i < show.length - 1)
                    Expanded(
                        child: Container(
                            width: 1.5,
                            margin: const EdgeInsets.symmetric(vertical: 2.0),
                            color: _line)),
                ]),
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.title,
                            style: _t(14.0,
                                color: _isDone(t.title) ? _ink3 : _ink)),
                        if (t.detail.isNotEmpty)
                          Text(t.detail,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: _t(12.5, color: _ink3)),
                      ]),
                ),
              ),
            ]),
          ),
      ]),
    );
  }

  /// การ์ดคำตอบของ agent ในแผ่น AI (การ์ดซ้อนในแผ่นขาว = ขาว + เส้น 0.5)
  Widget _ptAiCard(BuildContext ctx, StateSetter set, _AiMsg m, int ci,
      Map<String, dynamic> c,
      {ValueChanged<String>? ask, String? answered, VoidCallback? typeOwn}) {
    final type = '${c['type']}';
    Widget shell(IconData ic, String title, String? sub, List<Widget> body) =>
        Container(
          margin: const EdgeInsets.only(top: 8.0),
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
          decoration: BoxDecoration(
            color: _ptWhite,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(ic, size: 20.0, color: _blue),
              const SizedBox(width: 8.0),
              Expanded(child: Text(title, style: _t(15.0, color: _ink))),
            ]),
            if (sub != null) ...[
              const SizedBox(height: 2.0),
              Text(sub, style: _t(12.0, color: _ink3)),
            ],
            const SizedBox(height: 8.0),
            ...body,
          ]),
        );
    Widget row(String label, String value, {VoidCallback? onTap}) =>
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: _line, width: 0.5))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: _t(12.0, color: _ink3)),
                      const SizedBox(height: 2.0),
                      Text(value, style: _t(14.0, color: _ink, height: 1.45)),
                    ]),
              ),
              if (onTap != null)
                const Padding(
                  padding: EdgeInsets.only(top: 8.0, left: 8.0),
                  child: Icon(Icons.chevron_right_rounded,
                      size: 20.0, color: _ink3),
                ),
            ]),
          ),
        );
    Widget pill(String label, VoidCallback onTap, {bool primary = false}) =>
        _Press(
          radius: 100.0,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              height: 44.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary ? _blue : _ptWhite,
                borderRadius: BorderRadius.circular(100.0),
                border:
                    primary ? null : Border.all(color: const Color(0xFFC4C7C5)),
              ),
              child: Text(label,
                  style: _t(14.0, color: primary ? _ptWhite : _blue)),
            ),
          ),
        );

    Widget md(String text) => _aiMdText(
        text,
        _t(14.0, color: _ink, height: 1.55)
            .copyWith(fontWeight: FontWeight.w400),
        _t(14.0, color: _ink, height: 1.55));

    // ร่าง Consult → เปิดฟอร์มจริงพร้อมข้อความ แผนก ความเร่งด่วน (แบบเดียวกับใบรับรองแพทย์)
    Widget consult(String text, String deptText,
        {String deptWhy = '', bool? urgent, String urgentWhy = ''}) {
      final q = _aiPlain(text);
      final dept = _csDeptIn(deptText);
      Future<void> open() async {
        final hn = _caseP().hn;
        final old = _csDraft?.hn == hn ? _csDraft : null;
        final typed = old?.q.text.trim() ?? '';
        // มีข้อความที่พิมพ์ค้างไว้ = ถามก่อน ไม่ทับเงียบ ๆ
        if (typed.isNotEmpty && typed != q) {
          final ok = await _paperDialog<bool>(ctx,
              heading: 'แทนที่ข้อความเดิม?',
              sub: 'มีคำขอปรึกษาที่พิมพ์ค้างไว้และยังไม่ได้ส่ง',
              icon: Icons.forum_outlined,
              actions: [
                ('ยกเลิก', false, false),
                ('แทนที่', true, true),
              ]);
          if (ok != true) return;
        }
        if (!ctx.mounted) return;
        Navigator.of(ctx).pop();
        _csOpenDraft(q, dept: dept, urgent: urgent);
      }

      return shell(Icons.forum_outlined, 'ร่างคำขอปรึกษา', null, [
        if (dept != null)
          row('แผนก', deptWhy.isEmpty ? dept : '$dept\n$deptWhy'),
        if (urgent == true)
          row('ความเร่งด่วน',
              urgentWhy.isEmpty ? 'เร่งด่วน' : 'เร่งด่วน\n$urgentWhy'),
        const Divider(height: 0.5, thickness: 0.5, color: _line),
        const SizedBox(height: 8.0),
        md(text.trim()),
        const SizedBox(height: 12.0),
        pill('เปิดฟอร์ม Consult', open),
      ]);
    }

    switch (type) {
      case 'facts':
        final items = c['items'] is List ? c['items'] as List : const [];
        return shell(
            Icons.search_rounded, '${c['title'] ?? 'สรุปข้อมูล'}', null, [
          for (final it in items)
            if (it is Map)
              row('${it['label'] ?? ''}', '${it['value'] ?? ''}',
                  onTap: _ptAiMenus['${it['menu']}'] == null
                      ? null
                      : () {
                          Navigator.of(ctx).pop();
                          _ptDetGo(_ptAiMenus['${it['menu']}']!);
                        }),
        ]);
      case 'draft':
        // หาเมนู: ชื่อตรง → ชื่อมีส่วนเหมือน → เมนูที่มีช่องตรงกับ fields มากที่สุด
        // (ผู้ใช้ 2026-12-18 "ร่าง HPI" แล้วการ์ดไม่ขึ้น: ชื่อเมนูจาก AI ไม่ตรง)
        final raw = '${c['step'] ?? ''}'.trim();
        final keys = [
          if (c['fields'] is Map)
            for (final k in (c['fields'] as Map).keys) '$k'
        ];
        final cand = _ptAiSteps();
        int hits(int i) {
          final ok = _acceptLabels(i).toSet();
          return keys.where(ok.contains).length;
        }

        final step = cand.where((i) => _steps[i].$2 == raw).firstOrNull ??
            cand
                .where((i) =>
                    raw.isNotEmpty &&
                    (_steps[i].$2.contains(raw) || raw.contains(_steps[i].$2)))
                .firstOrNull ??
            (keys.isEmpty
                ? null
                : (cand.toList()..sort((a, b) => hits(b) - hits(a)))
                    .where((i) => hits(i) > 0)
                    .firstOrNull);
        if (step == null) {
          // จับคู่ไม่ได้ = แสดงเนื้อร่างเป็นข้อความ ไม่หายเงียบ
          final f = c['fields'] is Map ? c['fields'] as Map : const {};
          return shell(Icons.edit_note_rounded, 'ร่าง$raw',
              'ยังไม่รู้ว่าเป็นช่องไหนในฟอร์ม', [
            for (final e in f.entries) row('${e.key}', '${e.value}'),
          ]);
        }
        final name = _steps[step].$2;
        final ok = _acceptLabels(step).toSet();
        final fields = <String, String>{
          if (c['fields'] is Map)
            for (final e in (c['fields'] as Map).entries)
              // ค่าว่างแบบ "-" "ไม่มีข้อมูล" = ไม่ใช่ร่าง ไปอยู่ในรายการยังไม่มีข้อมูล
              if (ok.contains('${e.key}') &&
                  !const {'', '-', '—', 'ไม่มี', 'ไม่มีข้อมูล', 'N/A', 'n/a'}
                      .contains('${e.value}'.trim()))
                '${e.key}': '${e.value}'.trim()
        };
        final missing = [
          if (c['missing'] is List)
            for (final x in c['missing'] as List)
              if (ok.contains('$x') && !fields.containsKey('$x')) '$x',
          // ช่องที่ AI ใส่ค่าว่างมา = ยังไม่มีข้อมูล
          if (c['fields'] is Map)
            for (final e in (c['fields'] as Map).entries)
              if (ok.contains('${e.key}') &&
                  !fields.containsKey('${e.key}') &&
                  !(c['missing'] is List &&
                      (c['missing'] as List).contains(e.key)))
                '${e.key}'
        ]
          // ช่องรายละเอียดย่อยไม่บังคับ ไม่นับ (ผู้ใช้ 2026-12-18 "what is this dump data")
          ..removeWhere((l) => l.endsWith('- รายละเอียด'));
        final put = m.applied[ci];
        void open() {
          Navigator.of(ctx).pop();
          if (step != _speechStep) _tplOpen = null;
          _accPaneDrop();
          _openSpeech(step: step);
          _ptSkipIntro();
        }

        // แท็บเล็ต + ช่องหลายระบบ (ตรวจร่างกาย) = แท็บตามระบบ แสดงทีละระบบ
        // (ผู้ใช้ 2026-12-22 "มันยาวไป ทำให้มันมี tab bar" → "แท็บในการ์ดตรวจร่างกาย")
        // ช่อง "X" กับ "X - รายละเอียด" อยู่แท็บเดียวกัน · ระบบที่ผิดปกติ = จุดแดงท้ายชื่อแท็บ
        final groups = <String, List<MapEntry<String, String>>>{};
        for (final e in fields.entries) {
          final g = e.key.replaceAll(RegExp(r'\s*-\s*รายละเอียด$'), '').trim();
          groups.putIfAbsent(g, () => []).add(e);
        }
        // ตั้งแต่ 3 กลุ่ม (สั่งการรักษา = ยา Lab อื่น ๆ ผู้ใช้ 2026-12-22 "tab bar") · วินิจฉัย 2 ช่อง = ไม่มีแท็บ
        final tabbed =
            MediaQuery.sizeOf(ctx).width >= 900.0 && groups.length >= 3;
        final tabKey = '${identityHashCode(m)}-$ci';
        final sel = groups.containsKey(_ptAiDraftTab[tabKey])
            ? _ptAiDraftTab[tabKey]!
            : (groups.isEmpty ? '' : groups.keys.first);
        bool abnormal(String g) => groups[g]!.any((e) =>
            !e.key.contains('รายละเอียด') &&
            e.value.toLowerCase().contains('abnormal'));
        return shell(Icons.edit_note_rounded, 'ร่าง$name', null, [
          if (!tabbed)
            for (final e in fields.entries) row(e.key, e.value)
          else ...[
            Container(
              decoration: const BoxDecoration(
                  border: Border(
                      top: BorderSide(color: _line, width: 0.5),
                      bottom: BorderSide(color: _line, width: 0.5))),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final g in groups.keys)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        set(() => _ptAiDraftTab[tabKey] = g);
                      },
                      child: Container(
                        height: 40.0,
                        padding: const EdgeInsets.symmetric(horizontal: 12.0),
                        decoration: BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  color: g == sel
                                      ? _blue
                                      : const Color(0x00000000),
                                  width: 2.5)),
                        ),
                        alignment: Alignment.center,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(g,
                              style: _t(13.5, color: g == sel ? _ink : _ink3)),
                          if (abnormal(g)) ...[
                            const SizedBox(width: 4.0),
                            Container(
                              width: 6.0,
                              height: 6.0,
                              decoration: BoxDecoration(
                                  color: _red, shape: BoxShape.circle),
                            ),
                          ],
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
            // ช่องหลักของแท็บ = ค่าอย่างเดียว (ชื่อแท็บบอกแล้ว) · ช่องรายละเอียด = มีป้าย "รายละเอียด"
            for (final e in groups[sel] ?? const <MapEntry<String, String>>[])
              if (e.key.contains('รายละเอียด'))
                row('รายละเอียด', e.value)
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10.0),
                  child:
                      Text(e.value, style: _t(14.0, color: _ink, height: 1.45)),
                ),
          ],
          if (missing.isNotEmpty)
            Container(
              padding: const EdgeInsets.only(top: 8.0),
              decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: _line, width: 0.5))),
              // ไม่เกิน 3 ช่อง = บอกชื่อ · มากกว่านั้น = บอกจำนวน ไม่ทิ้งรายชื่อยาว
              child: Text(
                  missing.length <= 3
                      ? 'ยังไม่มีข้อมูล ${missing.join(', ')}'
                      : 'ยังว่างอีก ${missing.length} ช่อง กรอกต่อในฟอร์มได้',
                  style: _t(12.5, color: _ink3, height: 1.45)),
            ),
          const SizedBox(height: 12.0),
          if (put == null && fields.isNotEmpty)
            pill('ใส่ลงฟอร์ม', () {
              HapticFeedback.selectionClick();
              final n = _ptAiApply(step, fields);
              set(() => m.applied[ci] = n);
            }) // ปุ่มรอง (primary ได้จุดเดียวในหน้า = ปุ่มส่งของช่องพิมพ์ ผู้ใช้ 2026-12-18)
          else ...[
            if (put != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(
                    put == 0
                        ? 'ช่องเหล่านี้มีค่าอยู่แล้ว ไม่ได้ทับ'
                        : 'ใส่ลงฟอร์มแล้ว $put ช่อง ยังไม่ได้บันทึก',
                    textAlign: TextAlign.center,
                    style: _t(12.5, color: _ink2)),
              ),
            pill('เปิด$name', open),
          ],
        ]);
      case 'widget':
        // widget จริงของหน้าผู้ป่วย (ผู้ใช้ 2026-12-18 "v/s ตอบเป็น widget และ chart ได้มั้ย
        // ผล lab ผล xray · timeline การติดตาม task order set observe") ค่าดึงจากแฟ้มเคสเอง
        final kind = '${c['kind']}';
        final names = [
          if (c['names'] is List)
            for (final x in c['names'] as List) '$x'
        ];
        final note = '${c['note'] ?? ''}'.trim();
        Widget body;
        switch (kind) {
          case 'vitals':
            // เฉพาะค่าที่ถาม (names จาก AI: hr bp rr spo2 bt gcs pupil) · ไม่ระบุ = ทั้งหมด
            const keyOf = {
              'hr': 'HR',
              'pulse': 'HR',
              'ชีพจร': 'HR',
              'bp': 'SBP',
              'sbp': 'SBP',
              'ความดัน': 'SBP',
              'rr': 'RR',
              'การหายใจ': 'RR',
              'spo2': 'SpO₂',
              'o2': 'SpO₂',
              'ออกซิเจน': 'SpO₂',
              'bt': 'BT',
              'temp': 'BT',
              'อุณหภูมิ': 'BT',
              'gcs': 'GCS',
              'pupil': 'pupil',
              'รูม่านตา': 'pupil',
            };
            final only = {
              for (final n in names)
                for (final e in keyOf.entries)
                  if (n.toLowerCase().replaceAll('₂', '2').contains(e.key))
                    e.value
            };
            body = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _ptVsGrid(only: only.isEmpty ? null : only));
          case 'labs':
            body = _aovLabs(ErUiBlock(ErUiType.labs, {
              'names': names,
              if (note.isNotEmpty) 'note': note,
            }));
          case 'imaging':
            body = _uiBlock(ErUiBlock(ErUiType.imaging, {'names': names}));
          case 'tasks':
            body = _ptAiTasks();
          case 'exam':
            body = _ptAiExam(ros: false);
          case 'ros':
            body = _ptAiExam(ros: true);
          default:
            return const SizedBox.shrink();
        }
        final link = switch (kind) {
          'vitals' => ('ดูสัญญาณชีพทั้งหมด', 4),
          'labs' => ('ดูผล Lab ทั้งหมด', 6),
          'imaging' => ('ดูภาพถ่ายทั้งหมด', _xrayTab),
          'exam' || 'ros' => ('ดูผลตรวจร่างกายทั้งหมด', 2),
          _ => ('ดูคำสั่งแพทย์', 3),
        };
        return Padding(
          padding: const EdgeInsets.only(top: 10.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            body,
            if (note.isNotEmpty && kind != 'labs') ...[
              const SizedBox(height: 6.0),
              Text(note, style: _t(13.0, color: _ink2, height: 1.45)),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0.0, 36.0)),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _ptDetGo(link.$2);
                },
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(link.$1, style: _t(14.0, color: _blue)),
                  const Icon(Icons.chevron_right_rounded,
                      size: 18.0, color: _blue),
                ]),
              ),
            ),
          ]),
        );
      case 'choices':
        // ถามกลับเป็นตัวเลือกให้แตะ (ผู้ใช้ 2026-12-18 "เหมือนเวลาคุณถามผม") · ข้อสุดท้าย = พิมพ์เอง
        final opts = [
          if (c['options'] is List)
            for (final o in c['options'] as List)
              if (o is Map)
                ('${o['label'] ?? ''}', '${o['description'] ?? ''}')
              else
                ('$o', '')
        ]
            // "พิมพ์เอง" ระบบเติมให้เองท้ายรายการ · AI ใส่มาซ้ำ = ตัดออก
            .where((o) =>
                o.$1.trim().isNotEmpty &&
                !RegExp(r'^(พิมพ์เอง|ระบุเอง|อื่น ?ๆ|กรอกเอง)')
                    .hasMatch(o.$1.trim()))
            .take(4)
            .toList();
        if (opts.isEmpty) return const SizedBox.shrink();
        final done = answered != null;
        Widget opt(int i, String label, String desc, {bool own = false}) {
          final picked = done && answered == label;
          return Opacity(
            opacity: done && !picked ? 0.45 : 1.0,
            child: _Press(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: done
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        own ? typeOwn?.call() : ask?.call(label);
                      },
                child: Container(
                  margin: const EdgeInsets.only(top: 8.0),
                  padding: const EdgeInsets.fromLTRB(12.0, 12.0, 14.0, 12.0),
                  decoration: BoxDecoration(
                    color: picked ? const Color(0xFFE6ECFA) : _ptWhite,
                    borderRadius: BorderRadius.circular(14.0),
                    border: Border.all(
                        color: picked ? _blue : const Color(0xFFD0D4DA),
                        width: picked ? 1.2 : 0.8),
                  ),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24.0,
                          height: 24.0,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: picked
                                ? const Color(0xFFCFDBF7)
                                : const Color(0xFFEFF4F8),
                            shape: BoxShape.circle,
                          ),
                          child: own
                              ? Icon(Icons.edit_rounded,
                                  size: 13.0, color: picked ? _blue : _ink2)
                              : Text('${i + 1}',
                                  style:
                                      _t(12.5, color: picked ? _blue : _ink2)),
                        ),
                        const SizedBox(width: 10.0),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(label,
                                    style: _t(14.5, color: _ink, height: 1.4)),
                                if (desc.trim().isNotEmpty)
                                  Text(desc,
                                      style:
                                          _t(12.5, color: _ink3, height: 1.4)),
                              ]),
                        ),
                      ]),
                ),
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if ('${c['question'] ?? ''}'.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text('${c['question']}', style: _t(14.0, color: _ink2)),
              ),
            for (final (i, (l, d)) in opts.indexed) opt(i, l, d),
            if (!done) opt(opts.length, 'พิมพ์เอง', '', own: true),
          ]),
        );
      case 'medcert':
        // ร่างใบรับรองแพทย์ (ผู้ใช้ 2026-12-18 "มันต้องพาเริ่มกรอกแล้วสิ") ค่าที่ยืนยันแล้ว → เปิดฟอร์มจริงพร้อมค่า
        final typ = _mcTypes.firstWhere((t) => t == '${c['certType']}',
            orElse: () => _mcTypes.firstWhere(
                (t) =>
                    '${c['certType']}'.trim().isNotEmpty &&
                    t.contains('${c['certType']}'.trim()),
                orElse: () => _mcTypes.first));
        String v(String k) {
          final x = '${c[k] ?? ''}'.trim();
          return const {'', '-', '—', 'ไม่มี', 'ไม่มีข้อมูล', 'null'}
                  .contains(x)
              ? ''
              : x;
        }

        final days = int.tryParse(v('days')) ?? 0;
        final sym = v('symptoms'), dx = v('dx'), adv = v('advice');
        void open() {
          Navigator.of(ctx).pop();
          _mcNew();
          final d = _mcDraft;
          if (d == null) return;
          d.type = typ;
          if (sym.isNotEmpty) d.symptoms.text = sym;
          if (dx.isNotEmpty) d.dx.text = dx;
          if (adv.isNotEmpty) d.advice.text = adv;
          if (days > 0) d.to = d.from.add(Duration(days: days - 1));
          _openMedCertPane();
        }

        return shell(Icons.description_outlined, 'ร่าง$typ', null, [
          if (sym.isNotEmpty) row('อาการที่ตรวจพบ', sym),
          if (dx.isNotEmpty) row('การวินิจฉัย', dx),
          if (days > 0) row('ให้พัก', '$days วัน'),
          if (adv.isNotEmpty) row('คำแนะนำ', adv),
          const SizedBox(height: 12.0),
          pill('เปิดฟอร์มใบรับรองแพทย์', open),
        ]);
      case 'consult':
        return consult('${c['question'] ?? ''}', '${c['dept'] ?? ''}',
            deptWhy: '${c['deptWhy'] ?? ''}'.trim(),
            urgent: c['urgent'] is bool ? c['urgent'] as bool : null,
            urgentWhy: '${c['urgentWhy'] ?? ''}'.trim());
      case 'doc':
        final body = '${c['body'] ?? ''}'.trim();
        // เอกสารขอปรึกษา = เปิดฟอร์ม Consult ได้เลย ไม่ใช่แค่คัดลอก
        // (ผู้ใช้ 2026-12-22 "ทำไมมันไม่ใช่ปุ่มพาไปหน้านั้นล่ะ") รวมแชตเก่าที่ร่างไว้ก่อนมีการ์ด consult
        final title = '${c['title'] ?? ''}';
        if (RegExp('ปรึกษา|consult', caseSensitive: false).hasMatch(title)) {
          return consult(body, '$title ${body.split('\n').first}');
        }
        final done = m.copied.contains(ci);
        return shell(
            Icons.description_outlined, '${c['title'] ?? 'เอกสาร'}', null, [
          md(body),
          const SizedBox(height: 12.0),
          pill(done ? 'คัดลอกแล้ว' : 'คัดลอก', () {
            HapticFeedback.selectionClick();
            Clipboard.setData(ClipboardData(text: _aiPlain(body)));
            set(() => m.copied.add(ci));
          }),
        ]);
    }
    return const SizedBox.shrink();
  }

  /// เมนู ⋮ (ปุ่มวงกลมล่างจอ): บันทึกส่งต่อ · เส้นเวลา · แพ้ยา/อาหาร · โรคประจำตัว · ที่มาของตำแหน่งบนหุ่น
  void _ptDetMenu(ErCase c) {
    HapticFeedback.selectionClick();
    final items = <(IconData, String, VoidCallback)>[
      (
        Icons.timeline_rounded,
        'เส้นเวลา',
        () => setState(() => _timelineOpen = true)
      ),
      if (c.allergies.isNotEmpty)
        (Icons.warning_amber_rounded, 'แพ้ยา / อาหาร', () => _allergySheet(c)),
      if (c.underlying.isNotEmpty)
        (
          Icons.local_hospital_outlined,
          'โรคประจำตัว',
          () => _underlyingSheet(c)
        ),
      (Icons.info_outline_rounded, 'ที่มาของตำแหน่งบนหุ่นจำลอง', _ptPlotInfo),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 8.0),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36.0,
                    height: 4.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDADCE0),
                      borderRadius: BorderRadius.circular(100.0),
                    ),
                  ),
                ),
                const SizedBox(height: 8.0),
                for (final (k, (icon, label, go)) in items.indexed) ...[
                  if (k > 0) const Divider(height: 1.0, color: _line),
                  InkWell(
                    onTap: () {
                      Navigator.of(ctx).pop();
                      go();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14.0),
                      child: Row(children: [
                        Icon(icon, size: 22.0, color: _blue),
                        const SizedBox(width: 14.0),
                        Expanded(
                            child: Text(label, style: _t(15.0, color: _ink))),
                        const Icon(Icons.chevron_right_rounded,
                            size: 20.0, color: _ink3),
                      ]),
                    ),
                  ),
                ],
              ]),
        ),
      ),
    );
  }

  /// แผ่นเนื้อหา: แถบแท็บเลื่อนแนวนอน (ล้นถึงขอบจอ) + หน้าของแท็บ
  Widget _ptDetScrollView(_P p, ErCase c, List<_PtPlot> plots, double heroH,
      double top, double barH, double inset) {
    // แท็บแบบแฟ้มชุดเดียวกับหน้าภาพรวม (ผู้ใช้ 2026-12-08 "ไปดูในหน้าภาพรวม"):
    // ที่เลือก = ขาวมุมบนโค้ง 20 ต่อเนื้อเดียวกับการ์ดเนื้อหา + มุมเว้า (_FolderFillet) สองข้าง · อื่น = ข้อความบนพื้นเทา
    // สูง 46 + ไอคอนกว้าง 52: เป้ากดใหญ่พอ (ผู้ใช้ 2026-12-09 "ปุ่มเล็กไปกดยาก")
    const tabH = 46.0;
    Widget chip(int i, bool on, VoidCallback onTap) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Stack(clipBehavior: Clip.none, children: [
            if (on) ...[
              const Positioned(
                left: -20.0,
                top: 0.0,
                width: 20.0,
                height: tabH,
                child: CustomPaint(
                    painter: _FolderFillet(
                        bodyTop: tabH, left: true, color: _ptWhite)),
              ),
              const Positioned(
                right: -20.0,
                top: 0.0,
                width: 20.0,
                height: tabH,
                child: CustomPaint(
                    painter: _FolderFillet(bodyTop: tabH, color: _ptWhite)),
              ),
            ],
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: tabH,
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? _ptWhite : _ptWhite.withValues(alpha: 0.0),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20.0)),
              ),
              // ที่เลือก = ชื่ออย่างเดียว · อื่น = ไอคอนอย่างเดียว (ผู้ใช้ 2026-12-08)
              child: on
                  ? Text(_ptTabName(i), style: _t(14.5, color: _blue))
                  : _ptMenuIcon(i, Icons.circle_outlined,
                      on: false, color: _ink2, size: 22.0),
            ),
          ]),
        );
    // แถบบนขึ้นชื่อเมื่อเลื่อนจนการ์ดโปรไฟล์พ้น (ประมาณความสูงการ์ด 190)
    if (!_ptFavLoaded) {
      _ptFavLoaded = true;
      SharedPreferences.getInstance().then((sp) {
        final l = sp.getStringList(_ptFavKey);
        if (l == null || !mounted) return;
        final favs = [
          for (final x in l)
            if (int.tryParse(x) case final v?) v
        ];
        // แท็บสัญญาณชีพ (4) ที่เคยเพิ่มเข้าเมนูโปรดชั่วคราว 2026-12-09 เอาออก
        // สัญญาณชีพอยู่นอกแฟ้มแท็บ ใต้การ์ดโปรไฟล์แทน
        if (sp.getBool('pt_fav_vs_added') == true) {
          sp.remove('pt_fav_vs_added');
          if (favs.remove(4)) {
            sp.setStringList(_ptFavKey, [for (final x in favs) '$x']);
          }
        }
        setState(() => _ptFavTabs = favs);
      });
    }
    _ptDetFoldAt = heroH + 150.0;
    // เปิดหน้าใหม่ = แสดงแถบปุ่มล่าง (ตั้งหลังเฟรม ห้ามแจ้ง listener ระหว่าง build)
    if (_ptDetScroll.positions.isEmpty && _ptDetBarHide.value) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _ptDetBarHide.value = false);
    }
    _ptDetHeroH = heroH;
    final heads = <Widget>[
      // ฉาก: headline + ม่านไล่เป็นขาวเหนือการ์ด (ม่านอยู่ใต้ตัวหนังสือ)
      // หัว (headline) เลื่อนช้ากว่าเนื้อหา (parallax) + จางหาย แบบหัวหน้า phase
      SliverToBoxAdapter(
        child: AnimatedBuilder(
          animation: _ptDetScroll,
          builder: (context, child) {
            final y = _ptDetOff().clamp(0.0, heroH);
            final t = y / heroH;
            return Transform.translate(
                offset: Offset(0.0, y * 0.45),
                child: Opacity(
                    opacity: (1.0 - t * 1.6).clamp(0.0, 1.0), child: child));
          },
          child: SizedBox(
            height: heroH,
            child: Stack(children: [
              const Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                height: 64.0,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        // ไล่ลงพื้นเทาใต้การ์ดโปรไฟล์ลอย (ผู้ใช้ 2026-12-08 "floating card")
                        colors: [
                          Color(0x00EEF0F3),
                          Color(0xB3EEF0F3),
                          _ptPageGrey
                        ],
                        stops: [0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              // แผ่นกรอกย่ออยู่ = หน้าผู้ป่วยใช้งานได้ตามปกติ (หัวเรื่อง/FYI แสดง)
              if (!_loading &&
                  (!_speechOpen || _ptWfMini.value) &&
                  _procSitePick == null)
                Positioned.fill(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _ptDetFold,
                    builder: (context, fold, _) => _PtPlotHero(
                      key: ValueKey(
                          'plot-${p.hn}-${plots.map((x) => x.code).join()}'),
                      paused: fold ||
                          // วาดภาพอยู่ = ใช้กล้องตัวเดียวกัน ห้ามวนซูมทับ
                          _studioOn ||
                          (_speechOpen && !_ptWfMini.value) ||
                          _timelineOpen ||
                          _f9Open,
                      plots: plots,
                      cc: c.cc,
                      dx: _ptDetSceneDx,
                      dy: -(top + barH),
                      spots: _hotspotsN,
                      onTap: (x) => x.open(),
                      onRead: _ptPlotRead,
                    ),
                  ),
                ),
              // FYI ล่างซ้ายของฉาก แนวเดียวกับจุดบอกลำดับ (ผู้ใช้ 2026-12-08)
              // ปุ่มชุดเดียวกับ FYI การ์ดสรุปบนแท็บเล็ต (วงขาวโปร่ง ไอคอน info)
              // แผ่นกรอกย่ออยู่ = หน้าผู้ป่วยใช้งานได้ตามปกติ (หัวเรื่อง/FYI แสดง)
              // ไม่มีจุดบนหุ่น = ไม่มีที่มาให้อธิบาย
              if (plots.isNotEmpty &&
                  !_loading &&
                  (!_speechOpen || _ptWfMini.value) &&
                  _procSitePick == null)
                Positioned(
                  left: 16.0,
                  bottom: 0.0,
                  child: Tooltip(
                    message: 'ที่มาของตำแหน่งบนหุ่นจำลอง',
                    child: Material(
                      // ไม่มีพื้นขาว (ผู้ใช้ 2026-12-08)
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _ptPlotInfo,
                        child: const SizedBox(
                          width: 32.0,
                          height: 32.0,
                          child: Icon(Icons.info_outline_rounded,
                              size: 18.0, color: _ink2),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
      // การ์ดโปรไฟล์
      SliverToBoxAdapter(
        // ขอบข้าง 16 บนพื้นเทา ไม่มีเงา (ผู้ใช้ 2026-12-24)
        // มุมล่างขวาเว้า (_NotchCardBorder) โอบปุ่มดูแพ้ยา/โรคประจำตัว
        child: ColoredBox(
          color: _ptPageGrey,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(children: [
              _ptProfileCard(p, c),
              if (_ptFewStats(p, c)) ...[
                const SizedBox(height: _ptTileGap),
                _ptFewTiles(p),
              ],
            ]),
          ),
        ),
      ),
      // งานวันนี้ของผู้ป่วยคนนี้ ใต้การ์ดโปรไฟล์ (ผู้ใช้ 2026-12-17) · ไม่มีงาน = ไม่แสดง
      if (_ptTasks(p) case final tasks?)
        SliverToBoxAdapter(
          child: ColoredBox(
            key: _ptTaskSecKey,
            color: _ptPageGrey,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16.0, _ptSecTop, 16.0, 0.0),
              child: tasks,
            ),
          ),
        ),
      // สัญญาณชีพนอกแฟ้มแท็บ ใต้การ์ดโปรไฟล์ เห็นทุกแท็บ (ผู้ใช้ 2026-12-09 "อยู่นอก folder section")
      SliverToBoxAdapter(
        child: ColoredBox(
          key: _ptVsSecKey,
          color: _ptPageGrey,
          child: Padding(
            padding: const EdgeInsets.only(bottom: _ptSecTop),
            child: _ptVitalsCompact(),
          ),
        ),
      ),
      // แท็บแฟ้มบนพื้นเทา ค้างใต้แถบบนตอนเลื่อน · ปุ่ม "ทั้งหมด" (ไอคอน) ค้างขวาสุดเสมอ
      // ซ่อนไปก่อน (ผู้ใช้ 2026-12-09 "เอา tab folder ออกไปก่อน") · เปิดคืน = _ptFolderTabs
      if (_ptFolderTabs)
        SliverPersistentHeader(
          pinned: true,
          delegate: _PtFixedHeader(
            fade: _ptWhite,
            height: 6.0 + tabH,
            child: ColoredBox(
              color: _ptPageGrey,
              child: Padding(
                padding: const EdgeInsets.only(top: 6.0),
                child: SizedBox(
                  height: tabH,
                  child: Row(children: [
                    Expanded(
                      // ขอบขวาไล่จางเป็นพื้นเทา (ผู้ใช้ 2026-12-08 "เพิ่มฟุ้ง") บอกว่าแท็บเลื่อนต่อได้
                      child: Stack(clipBehavior: Clip.none, children: [
                        Positioned.fill(
                          // ไม่ตัดขอบซ้าย: มุมเว้าของแท็บแรกเลยขอบจอ (ถูกจอตัดเอง)
                          child: ClipRect(
                            clipper: _PtNoLeftClip(),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              clipBehavior: Clip.none,
                              child: Row(children: [
                                // 4 เมนูหลักตามบทบาท (ผู้ใช้ 2026-12-08 เมนูเยอะ) · เมนูอื่นที่เปิดอยู่ขึ้นแทนช่องที่ 4
                                for (final (k, i) in _ptDetPrimary().indexed)
                                  Padding(
                                    // แท็บแรกเสมอขอบการ์ดโปรไฟล์ (16) ผู้ใช้ 2026-12-08
                                    padding: EdgeInsets.only(
                                        left: k == 0 ? 16.0 : 0.0),
                                    child: chip(
                                        i, i == _detailTab, () => _ptDetGo(i)),
                                  ),
                                const SizedBox(width: 24.0),
                              ]),
                            ),
                          ),
                        ),
                        const Positioned(
                          right: 0.0,
                          top: 0.0,
                          bottom: 0.0,
                          width: 32.0,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Color(0x00EEF0F3), _ptPageGrey],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    // ทั้งหมด = หน้าต่างรวมทุกเมนูแบ่งหมวด
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _ptAllMenus,
                      child: const SizedBox(
                        width: 52.0,
                        height: tabH,
                        child: Icon(Icons.more_vert_rounded,
                            size: 22.0, color: _ink2),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
    ];
    // หน้าหลัก (มือถือ): หัว + เมนู เป็นรายการเดียว จบที่เนื้อหาสุดท้าย + ระยะพ้นปุ่มลอยเท่านั้น
    // (bottom padding principle ผู้ใช้ 2026-12-09: NestedScrollView หุบหัวสุดแล้วเหลือพื้นว่างใต้เมนู)
    if (!_tplOn && !_loading) {
      return CustomScrollView(
        key: ValueKey('pt-det-scroll-${p.hn}'),
        controller: _ptDetScroll,
        // ไม่ให้ดึงเลยขอบ (iOS เด้ง = hero หดลอยกลางพื้นว่าง ผู้ใช้ 2026-12-11 "not allow overscroll")
        physics: const ClampingScrollPhysics(),
        slivers: [
          ...heads,
          SliverToBoxAdapter(
            child: ColoredBox(
              color: _ptPageGrey,
              child: Padding(
                padding: EdgeInsets.only(
                    bottom: 48.0 + 12.0 + MediaQuery.paddingOf(context).bottom),
                child: _ptStack(),
              ),
            ),
          ),
        ],
      );
    }
    return NestedScrollView(
      key: ValueKey('pt-det-scroll-${p.hn}'),
      controller: _ptDetScroll,
      physics: const ClampingScrollPhysics(),
      headerSliverBuilder: (context, inner) => heads,
      // เนื้อหาแท็บ (รายการข้างในใช้ตัวเลื่อนของหน้า: เลื่อนต่อเนื่องกับหัว)
      // ไม่มีแฟ้มแท็บ = เนื้อหาบนพื้นเทาต่อเนื่อง ไม่ใช่ตัวแฟ้มขาว (ผู้ใช้ 2026-12-09)
      body: ColoredBox(
        color: _ptFolderTabs ? _ptWhite : _ptPageGrey,
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: KeyedSubtree(
            key: ValueKey('pt-det-$_detailTab'),
            child: (_tplOn ? _tplOrders() : null) ??
                (_loading ? _clyBodySkeleton() : null) ??
                // หน้าอาการสำคัญ + HPI (ผู้ใช้ 2026-12-09 แยกจากหน้าหลัก)
                (_detailTab == _ptHxPage
                    ? ListView(
                        padding: EdgeInsets.fromLTRB(
                            0.0,
                            0.0,
                            0.0,
                            48.0 +
                                12.0 +
                                MediaQuery.paddingOf(context).bottom +
                                12.0),
                        children: _appearAll([_ptHistory(full: true)]),
                      )
                    : null) ??
                _clyTabAppear() ??
                _clyBento(),
          ),
        ),
      ),
    );
  }

  /// ไอคอนเมนูหน้าผู้ป่วยชุดเดียวกับรางเมนูซ้ายแท็บเล็ต (ผู้ใช้ 2026-12-08 "ไอคอนต้องเป็นแบบเดียวกับใน tablet")
  /// Phosphor (_solarRail) ก่อน · ไม่มี = Material ของราง (_railIcons) · เมนูที่รางไม่มี = [fallback]
  Widget _ptMenuIcon(int i, IconData fallback,
      {required bool on, required Color color, double size = 22.0}) {
    final key = switch (i) {
      0 => 'ภาพรวม',
      1 => 'การส่งตรวจ',
      2 => 'ตรวจร่างกาย',
      3 => 'คำสั่งแพทย์',
      5 => 'ยา',
      6 => 'Lab/X-Ray',
      // แท็บเล็ต: EMR อยู่ในกลุ่มรางที่ใช้ไอคอน 'ข้อมูลผู้ป่วย' · Lab/X-Ray ใช้ไอคอนกลุ่ม
      9 => 'ข้อมูลผู้ป่วย',
      _xrayTab => 'X-ray',
      _nurseTab => 'กิจกรรมพยาบาล',
      _ftTab => 'Fast track',
      _reDiagTab => 'การวินิจฉัย',
      _ => '',
    };
    final sol = _solarRail[key];
    if (sol != null) {
      return _SolarIcon(key,
          size: size,
          stroke: 1.5,
          color: color,
          // ตรวจร่างกาย: หัวทึบ ดูหนากว่าเพื่อน เพิ่มเส้นแค่ครึ่งเดียว
          // ผู้ใช้ 2026-12-14 "หนาไป" (0.5) → "บางไป" (0) = กลาง 0.25
          grow: (on ? 0.0 : (key == 'ตรวจร่างกาย' ? 0.25 : 0.5)) +
              (_figmaRailIcons.contains(key) ? 0.45 : 0.0),
          paths: on ? sol.$2 : sol.$1);
    }
    final ic = _FeaturesPatientOverviewPanelPart._railIcons[key];
    return Icon(ic == null ? fallback : (on ? ic.$2 : ic.$1),
        size: size, color: color);
  }

  /// เมนูโปรดค่าเริ่ม: ซักประวัติ · Fast track (ถ้ามี) · EMR · คำสั่งแพทย์ · กิจกรรมพยาบาล
  List<int> _ptDetDefaultFavs() =>
      <int>[0, if (_ftRailOn) _ftTab, 9, 3, _nurseTab];

  /// ชื่อเมนูหน้าผู้ป่วยบนมือถือ (ภาพรวม = ข้อมูลซักประวัติ/คัดกรอง ตามบทบาท)
  String _ptTabName(int i) => i == 0
      ? (ErSession.instance.isNurse ? 'ข้อมูลคัดกรอง' : 'ข้อมูลซักประวัติ')
      : i == 6
          ? 'Lab'
          : i == _xrayTab
              ? 'X-Ray'
              : _detailTabs[i];

  /// เมนูหลักบนแถบแฟ้ม (3–4 เมนู) · เปิดเมนูอื่นอยู่ = แทนช่องสุดท้าย
  List<int> _ptDetPrimary() {
    // ค่าเริ่ม (ผู้ใช้ 2026-12-08): ซักประวัติ · Fast track (ถ้ามี) · EMR · คำสั่งแพทย์ · กิจกรรมพยาบาล
    final base = _ptFavTabs != null
        ? [
            for (final i in _ptFavTabs!)
              if (i != _ftTab || _ftRailOn) i
          ]
        : <int>[0, if (_ftRailOn) _ftTab, 9, 3, _nurseTab];
    if (base.isEmpty) return [_detailTab];
    if (base.contains(_detailTab)) return base;
    return [...base.take(base.length - 1), _detailTab];
  }

  /// หน้าต่างรวมทุกเมนู (ผู้ใช้ 2026-12-08): ตารางไอคอนแบ่งหมวด · แตะ = ไปเมนูนั้น
  void _ptAllMenus() {
    HapticFeedback.selectionClick();
    final doctor = ErSession.instance.role == ErRole.doctor;
    final groups = <(String, List<(int, IconData)>)>[
      (
        'ข้อมูลผู้ป่วย',
        [
          (0, Icons.dashboard_rounded),
          (9, Icons.folder_shared_rounded),
          (1, Icons.fact_check_rounded),
          if (_ftRailOn) (_ftTab, Icons.bolt_rounded),
          if (doctor) (_accTab, Icons.car_crash_rounded),
        ]
      ),
      (
        'การรักษา',
        [
          (3, Icons.assignment_rounded),
          (5, Icons.medication_rounded),
          (2, Icons.accessibility_new_rounded),
          (_nurseTab, Icons.edit_note_rounded),
          (_obsTab, Icons.visibility_rounded),
          if (doctor) (_reDiagTab, Icons.medical_information_rounded),
        ]
      ),
      (
        'ผลตรวจ',
        [
          (6, Icons.science_rounded),
          (_xrayTab, Icons.image_rounded),
          (4, Icons.monitor_heart_rounded),
        ]
      ),
      (
        'เอกสาร',
        [
          (_mcTab, Icons.description_rounded),
          (_csTab, Icons.forum_rounded),
          (_apptTab, Icons.event_rounded),
          (_feeTab, Icons.receipt_long_rounded),
        ]
      ),
    ];
    var editing = false;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final favs = _ptFavTabs ?? _ptDetDefaultFavs();
        void save(List<int> next) {
          setState(() => _ptFavTabs = next);
          setS(() {});
          SharedPreferences.getInstance().then((sp) =>
              sp.setStringList(_ptFavKey, [for (final i in next) '$i']));
        }

        final icOf = {
          for (final (_, items) in groups)
            for (final (i, ic) in items) i: ic
        };
        // ช่องเมนู: badge null = ปกติ · false = ปุ่ม − (อยู่บนแถบ) · true = ปุ่ม + (เพิ่มได้)
        Widget tile(int i, IconData? ic,
            {required double w, bool? badge, required VoidCallback onTap}) {
          final cur = badge == null && i == _detailTab;
          final full = badge == true && favs.length >= _ptFavMax;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: SizedBox(
              width: w,
              child: Opacity(
                opacity: full ? 0.45 : 1.0,
                child: Column(children: [
                  Stack(clipBehavior: Clip.none, children: [
                    Container(
                      width: 48.0,
                      height: 48.0,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cur ? _blue : const Color(0xFFDBE5FC),
                      ),
                      alignment: Alignment.center,
                      child: _ptMenuIcon(i, ic ?? Icons.apps_rounded,
                          on: cur, color: cur ? Colors.white : _blue),
                    ),
                    if (badge != null)
                      Positioned(
                        right: -5.0,
                        top: -3.0,
                        child: Container(
                          width: 20.0,
                          height: 20.0,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: badge ? _blue : _ink2,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Icon(
                              badge ? Icons.add_rounded : Icons.remove_rounded,
                              size: 13.0,
                              color: Colors.white),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 6.0),
                  Text(_ptTabName(i),
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: _t(12.0, color: cur ? _blue : _ink)),
                ]),
              ),
            ),
          );
        }

        return ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                16.0, 8.0, 16.0, 16.0 + MediaQuery.of(ctx).padding.bottom),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 36.0,
                      height: 4.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDADCE0),
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12.0),
                  // หัว: ชื่อ + ปรับเมนูโปรด (ผู้ใช้ 2026-12-08 "custom fav menu")
                  Row(children: [
                    Expanded(
                        child: Text(editing ? 'แก้ไขเมนูโปรด' : 'เมนูทั้งหมด',
                            style: _t(18.0, color: _inkTitle))),
                    if (editing)
                      TextButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _ptFavTabs = null;
                          SharedPreferences.getInstance()
                              .then((sp) => sp.remove(_ptFavKey));
                          setState(() {});
                          setS(() {});
                        },
                        child:
                            Text('ค่าเริ่มต้น', style: _t(13.5, color: _ink2)),
                      ),
                    TextButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setS(() => editing = !editing);
                      },
                      child: Text(editing ? 'เสร็จ' : 'แก้ไขเมนูโปรด',
                          style: _t(13.5, color: _blue)),
                    ),
                  ]),
                  if (editing) ...[
                    // โหมดแก้ไข (ผู้ใช้ 2026-12-08 "ไม่เลิศ" ดาวทุกช่องรก): ส่วนบน = แถบแท็บจริงเรียงตามลำดับ
                    // ปุ่ม − เอาออก · ช่องว่างที่เหลือ · ด้านล่าง = เมนูอื่น ปุ่ม + เพิ่ม
                    const SizedBox(height: 12.0),
                    Container(
                      padding:
                          const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 14.0),
                      decoration: BoxDecoration(
                        color: _panelSoft,
                        borderRadius: BorderRadius.circular(16.0),
                      ),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(
                                  child: Text('เมนูบนแถบแท็บ',
                                      style: _t(13.5, color: _inkTitle))),
                              Text('${favs.length}/$_ptFavMax',
                                  style: _t(12.5, color: _ink3)),
                            ]),
                            const SizedBox(height: 12.0),
                            LayoutBuilder(builder: (context, box) {
                              final w = box.maxWidth / _ptFavMax;
                              return Row(children: [
                                for (var k = 0; k < _ptFavMax; k++)
                                  SizedBox(
                                    width: w,
                                    child: k < favs.length
                                        ? tile(favs[k], icOf[favs[k]],
                                            w: w,
                                            badge: false,
                                            onTap: () => save(
                                                [...favs]..remove(favs[k])))
                                        : Column(children: [
                                            Container(
                                              width: 48.0,
                                              height: 48.0,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                    color:
                                                        const Color(0xFFC4C7C5),
                                                    width: 1.0),
                                              ),
                                            ),
                                            const SizedBox(height: 6.0),
                                            Text('ว่าง',
                                                style: _t(12.0, color: _ink3)),
                                          ]),
                                  ),
                              ]);
                            }),
                          ]),
                    ),
                    const SizedBox(height: 8.0),
                    Text(
                        favs.length >= _ptFavMax
                            ? 'แถบแท็บเต็มแล้ว เอาเมนูด้านบนออกก่อนจึงจะเพิ่มเมนูใหม่ได้'
                            : 'แตะเมนูด้านล่างเพื่อเพิ่มลงแถบแท็บ แตะเมนูด้านบนเพื่อเอาออก',
                        style: _t(12.5, color: _ink3)),
                  ],
                  for (final (title, items) in groups)
                    if (!editing || items.any((e) => !favs.contains(e.$1))) ...[
                      const SizedBox(height: 16.0),
                      Text(title, style: _t(13.0, color: _ink3)),
                      const SizedBox(height: 8.0),
                      LayoutBuilder(builder: (context, box) {
                        const cols = 4, gap = 8.0;
                        final w = (box.maxWidth - gap * (cols - 1)) / cols;
                        return Wrap(spacing: gap, runSpacing: 12.0, children: [
                          for (final (i, ic) in items)
                            if (!editing || !favs.contains(i))
                              tile(i, ic, w: w, badge: editing ? true : null,
                                  onTap: () {
                                if (editing) {
                                  if (favs.length >= _ptFavMax) {
                                    HapticFeedback.heavyImpact();
                                    return;
                                  }
                                  save([...favs, i]);
                                  return;
                                }
                                Navigator.of(ctx).pop();
                                _ptDetGo(i);
                              }),
                        ]);
                      }),
                    ],
                ]),
          ),
        );
      }),
    );
  }

  /// ปุ่มลอย + เมนูตรวจรักษาแบบการ์ดหน้าแนะนำ (Figma 1625-2 ผู้ใช้ 2026-12-10)
  /// "มันคือหน้า instruction เหมือนของ tablet แต่เอามาเป็นเมนูให้เลือก พอกดแล้ว morph card shape to page"
  /// กด + = หน้าผู้ป่วยเบลอ · การ์ดหน้าแนะนำของแต่ละขั้นเรียงแนวนอน ปัดซ้ายขวา (ใบถัดไปโผล่ขวา)
  /// แตะการ์ด / เริ่มกรอก = การ์ดขยายรูปร่างเป็นแผ่นกรอกเต็มจอ แล้วเปิดขั้นนั้น (หน้าแนะนำของขั้น)
  /// ปุ่ม: ปิด = วงกรมท่า + · เปิด = วงขาว × (หมุน + 45°)
  Widget _ptFabLayer(double bottom, double top) => ValueListenableBuilder<bool>(
        valueListenable: _ptAddOpen,
        builder: (context, on, _) => ValueListenableBuilder<(Rect, int)?>(
          valueListenable: _ptMorph,
          builder: (context, morph, _) => ValueListenableBuilder<int?>(
            valueListenable: _ptAddKind,
            builder: (context, kind, _) =>
                _ptFabLayerBody(on, morph, bottom, top),
          ),
        ),
      );

  Widget _ptFabLayerBody(
      bool on, (Rect, int)? morph, double bottom, double top) {
    void close() => _ptAddOpen.value = false;
    // พยาบาล: เลือกชุดก่อน (เมนูพยาบาล | เมนูแพทย์) · ชุดแพทย์ = กลุ่มขั้นแพทย์ (HPI สั่งการรักษา หัตถการ วินิจฉัย)
    final nurse = ErSession.instance.isNurse;
    final kind = _ptAddKind.value;
    final choose = nurse && kind == null;
    final nurseSteps = [
      for (final i in _stepOrder)
        if (!_drGroup(i)) i
    ];
    final drSteps = [
      for (final i in _stepOrder)
        if (_drGroup(i)) i
    ];
    // ทุกขั้นตามบทบาท รวมขั้นย่อยในกลุ่ม (คัดกรอง สั่งการรักษา หัตถการ วินิจฉัย)
    // แท็บเล็ตแสดงเป็นเมนูย่อยใต้กลุ่มบนราง · มือถือไม่มีราง = การ์ดละขั้น
    // (ผู้ใช้ 2026-12-11 "ไม่ครบ ไปดู Tablet role พยบ" — เดิมกรองขั้นย่อยออกเหลือ 5 ขั้น)
    // ใบรับรองแพทย์ = การ์ดท้ายชุดแพทย์ แบบช่องท้ายรางแท็บเล็ต (ผู้ใช้ 2026-12-18 "เพิ่มเมนูใบรับรองแพทย์ด้วยสิ เหมือน tablet")
    final steps = !nurse
        ? [for (final i in _stepOrder) i, _ptMcCard, _ptCsCard]
        : (kind == 1 ? drSteps : nurseSteps);
    bool isDone(int i) {
      if (i <= _ptMcCard) return false;
      return _wfStepSaved(i);
    }

    const fab = 56.0, cardH = 320.0;
    final firstOpen = steps.indexWhere((i) => !isDone(i));

    // แตะการ์ด = ปิดเมนู แล้วเปิดขั้นนั้นเป็นหน้าใหม่เต็มจอ (ผู้ใช้ 2026-12-10 "ไม่ต้องมี morph" "เป็นหน้าใหม่")
    void go(int k) {
      HapticFeedback.selectionClick();
      final i = steps[k];
      _ptAddOpen.value = false;
      if (i == _ptCsCard) {
        _openConsultPane();
        return;
      }
      if (i == _ptMcCard) {
        // ฟอร์มใบใหม่ (ไม่ผ่านหน้าแนะนำ การ์ดบอกเนื้อหาแล้ว)
        if (_mcDraft?.hn != _caseP().hn) _mcNew();
        _openMedCertPane();
        return;
      }
      // รับคำสั่งแพทย์ (พยาบาล): มือถือไม่มีหน้าเลือกแฟ้ม = ไปหน้าคำสั่งแพทย์ (รายการ + ปุ่มรับคำสั่ง)
      // (ผู้ใช้ 2026-12-16 "ตอนกดปุ่มรับคำสั่งจาก FAB ไม่ต้องมีหน้านี้แล้ว")
      if (_steps[i].$2 == 'รับคำสั่งแพทย์') {
        if (_speechOpen) _closeSpeech();
        _ptDetGo(3);
        return;
      }
      if (i != _speechStep) _tplOpen = null;
      _accPaneDrop();
      _openSpeech(step: i);
      _ptSkipIntro();
      // ครั้งแรก: บอกว่าย่อหน้ากรอกได้ (หลังหน้าเลื่อนเข้าเสร็จ)
      Future.delayed(const Duration(milliseconds: 520), _ptPipHint);
    }

    // การ์ดแบบ Figma 1625-2: ป้ายขั้น (hero เล็ก) · รายการหัวข้อ (วงเลข + ชื่อ + คำอธิบาย) · ปุ่มเส้นขอบล่างสุด
    // กว้างครึ่งจอ เห็น 2 ใบ ไม่มีหัว "เกี่ยวกับแบบฟอร์มนี้" (ซ้ำทุกใบ)
    Widget card(int k) {
      final i = steps[k];
      final cs = i == _ptCsCard;
      final mc = i == _ptMcCard || cs;
      final name = cs
          ? 'Consult'
          : mc
              ? 'ใบรับรองแพทย์'
              : _steps[i].$2;
      final ok = isDone(i);
      final items = cs
          ? const [
              (Icons.forum_rounded, 'คำขอปรึกษา', ''),
              (Icons.forum_rounded, 'แพทย์ผู้ให้คำปรึกษา', ''),
            ]
          : mc
              ? const [
                  (Icons.description_rounded, 'ประเภทเอกสาร', ''),
                  (Icons.description_rounded, 'การตรวจและวินิจฉัย', ''),
                  (Icons.description_rounded, 'ระยะพักรักษา', ''),
                ]
              : _stepHowTo[name] ?? const <(IconData, String, String)>[];
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => go(k),
        child: Container(
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(20.0),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x1A000A2E),
                  blurRadius: 20.0,
                  offset: Offset(0.0, 6.0)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.fromLTRB(8.0, 0.0, 8.0, 8.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // hero = ป้ายแขวนของขั้นอย่างเดียว สลิงห้อยจากขอบบนการ์ด ไม่มีกรอบ/ไอคอนจาง (ผู้ใช้ 2026-12-10)
            SizedBox(
              height: 84.0,
              child: Stack(clipBehavior: Clip.none, children: [
                // ป้าย 91% ของขนาดจริง (ผู้ใช้ปรับ เล็กไป > ใหญ่ไปนิด > เล็กไปนิด) · ส่วนว่างขวาล้นแล้วถูกขอบการ์ดตัด
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (_, box) => FittedBox(
                      alignment: Alignment.topLeft,
                      child: mc
                          ? _ptMcSign((box.maxWidth + 8.0) / (84.0 / 92.0),
                              consult: cs)
                          : _ptSignFor(i, (box.maxWidth + 8.0) / (84.0 / 92.0)),
                    ),
                  ),
                ),
                if (ok)
                  const Positioned(
                    right: 4.0,
                    top: 10.0,
                    child: SizedBox.square(
                        dimension: 22.0,
                        child: FittedBox(child: _SoStatusCoin.done())),
                  ),
              ]),
            ),
            const SizedBox(height: 12.0),
            // รายการไม่เลื่อนในการ์ด (ListView ซ้อนแย่งท่าปัดแนวนอนบน Android "ไม่ตามนิ้ว")
            // ไม่มี ShaderMask (saveLayer ทุกเฟรมตอนปัด) · ยาวเกินการ์ด = ตัดที่ขอบ
            Expanded(
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: double.infinity,
                  child: Padding(
                    // อ่านง่ายบนมือถือ (ผู้ใช้ 2026-12-10 "restyle instruction focus on readability"):
                    // หัวรายการบอกว่าคืออะไร · เลขกรมท่าตัวเปล่า (ไม่มีวง) · ตัว 15 บรรทัดโปร่ง 1.4 · เส้นคั่นบาง
                    padding: const EdgeInsets.fromLTRB(8.0, 0.0, 8.0, 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('สิ่งที่ต้องบันทึก',
                            style: _t(12.5, color: _ink3)),
                        const SizedBox(height: 2.0),
                        for (final (n, (_, t, _)) in items.indexed)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            decoration: BoxDecoration(
                              border: n == 0
                                  ? null
                                  : const Border(
                                      top:
                                          BorderSide(color: _line, width: 0.5)),
                            ),
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 22.0,
                                    child: Text('${n + 1}',
                                        style: _num(15.0, color: _blue)
                                            .copyWith(height: 1.4)),
                                  ),
                                  Expanded(
                                    child: Text(t,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: _t(15.0,
                                            color: _inkTitle, height: 1.4)),
                                  ),
                                ]),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _Press(
              radius: 100.0,
              child: GestureDetector(
                onTap: () => go(k),
                child: Container(
                  height: 40.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(100.0),
                    border:
                        Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                  ),
                  child: Text(ok ? 'ดูและแก้ไข' : 'เริ่มกรอก',
                      style: _t(14.0, color: _blue)),
                ),
              ),
            ),
          ]),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        return Stack(children: [
          // หน้าผู้ป่วยข้างหลังเบลอ + ม่านจาง · แตะ = ปิด
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !on,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: close,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: on ? 1.0 : 0.0),
                  // ปิด: ม่านจางช้ากว่า รอการ์ดจมลงก่อน
                  duration: Duration(milliseconds: on ? 260 : 440),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => v == 0.0
                      ? const SizedBox.expand()
                      // ไม่เบลอทั้งจอ · ฟุ้งดำจากล่างขึ้นมาแค่ช่วงการ์ด (Figma 1625-2 ผู้ใช้ 2026-12-10)
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                const Color(0x00000000),
                                const Color(0x00000000),
                                Colors.black.withValues(alpha: 0.55 * v),
                                Colors.black.withValues(alpha: 0.7 * v),
                              ],
                              stops: const [0.0, 0.36, 0.52, 1.0],
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                ),
              ),
            ),
          ),
          // หัว + การ์ดเรียงแนวนอน (ใบถัดไปโผล่ขวา) อยู่เหนือปุ่มลอย
          // พยาบาลเลือกบทบาทแล้ว = แผ่นขยายขึ้นราวครึ่งจอ (ฉากซูมเข้าคนที่เลือก + รายการเมนูข้างใต้)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            // พยาบาล (แผ่นเลือกเมนู) บนจอกว้าง (iPad แนวตั้ง): กว้างไม่เกิน 560 กลางจอ
            // เท่าแถบเมนูล่าง/แคปซูล (ผู้ใช้ 2026-12-16 "tablet ตั้ง ก็ตั้ง maxWidth ด้วยสิ")
            left: nurse ? math.max(0.0, (box.maxWidth - 560.0) / 2) : 0.0,
            right: nurse ? math.max(0.0, (box.maxWidth - 560.0) / 2) : 0.0,
            // การ์ดชิดล่างจอ (Figma 1625-2) · ปุ่มลอยหลบไปตอนกาง ปิดด้วยแตะพื้นหลัง
            // พยาบาล = bottom sheet จริง: เต็มกว้าง ชิดขอบล่างจอ (ผู้ใช้ 2026-12-11 "ยังไม่เลิศ" รอบการ์ดลอย)
            bottom: nurse ? 0.0 : bottom - 6.0,
            height: nurse
                // สูงพอดีเนื้อหา: ฉาก 200 + หัว 76 + แถวละ 64 + ขอบล่าง (ไม่เหลือที่ว่างใต้รายการ)
                ? (kind != null
                    ? math.min(
                        box.maxHeight * 0.85,
                        200.0 +
                            76.0 +
                            64.0 * steps.length +
                            16.0 +
                            MediaQuery.paddingOf(context).bottom)
                    : cardH + 40.0 + bottom)
                : cardH + 40.0,
            child: IgnorePointer(
              ignoring: !on || morph != null,
              // เปิด/ปิด = การ์ดและหัวเล่น motion เอง (_PtRise): เปิดลอยขึ้นทีละใบ · ปิดย้อนลำดับ จมลง
              // (ผู้ใช้ 2026-12-10 "ทำให้ตอน collapse สอดคล้องกับ appear")
              child: Opacity(
                opacity: 1.0,
                child: Padding(
                  padding: EdgeInsets.zero,
                  // ชิดล่าง: การ์ดเลือกเมนู (เตี้ยกว่าการ์ดขั้น) หัว "เลือกเมนู" ลงมาติดการ์ด
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!nurse)
                          _PtRise(
                            key: ValueKey('pt-add-title-$_ptAddSeq'),
                            delay: 140,
                            lift: 24.0,
                            closeDelay: () => 0,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                  20.0, 0.0, 20.0, 12.0),
                              child: Row(children: [
                                // พยาบาลเลือกชุดแล้ว: แตะลูกศร = กลับไปเลือกชุด
                                if (nurse && !choose) ...[
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      _ptAddSeq++;
                                      _ptAddAt = DateTime.now();
                                      _ptAddKind.value = null;
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.only(right: 6.0),
                                      child: Icon(Icons.arrow_back_rounded,
                                          size: 20.0, color: Colors.white),
                                    ),
                                  ),
                                ],
                                Expanded(
                                  child: Text(
                                      choose
                                          ? 'เลือกเมนู'
                                          : nurse
                                              ? (kind == 1
                                                  ? 'เมนูแพทย์'
                                                  : 'เมนูพยาบาล')
                                              : 'เมนูตรวจรักษา',
                                      style: _t(16.0, color: Colors.white)),
                                ),
                                if (!choose)
                                  Text(
                                      'บันทึกแล้ว ${steps.where(isDone).length} จาก ${steps.where((i) => i > _ptMcCard).length} ขั้น',
                                      style: _t(12.5,
                                          color: const Color(0xD9FFFFFF))),
                              ]),
                            ),
                          ),
                        // พยาบาล: เลือกบทบาทจากฉาก → แผ่นขยายครึ่งจอ ซูมเข้าคนนั้น + รายการเมนูข้างใต้
                        // (ผู้ใช้ 2026-12-11 "เมื่อเลือก role แล้ว expand bottom sheet ไปครึ่งจอ แล้ว focus to that
                        // role image และด้านล่างเป็น instruction ว่ามีเมนูไรบ้าง")
                        if (nurse)
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.zero,
                              child: _PtRise(
                                key: ValueKey('pt-kind-$_ptAddSeq'),
                                delay: 0,
                                lift: 180.0,
                                closeDelay: () => 60,
                                child: _ptRoleSheet(
                                  kind,
                                  nurseSteps,
                                  drSteps,
                                  isDone,
                                  (k) {
                                    HapticFeedback.selectionClick();
                                    // เมนูแพทย์ (พยาบาล): รับคำสั่งจากแพทย์เด้งทีหลังตอนเข้าแต่ละขั้น (ไม่ถามที่นี่)
                                    _ptAddKind.value = k;
                                  },
                                  go,
                                  () {
                                    HapticFeedback.selectionClick();
                                    _ptAddKind.value = null;
                                  },
                                ),
                              ),
                            ),
                          )
                        else
                          SizedBox(
                            height: cardH,
                            child: PageView.builder(
                              key: ValueKey('pt-add-$_ptAddSeq-$kind'),
                              // ไม่ตัดขอบบน: การ์ดเด้งเกินขึ้นไปตอน appear ได้ (ผู้ใช้ 2026-12-10)
                              clipBehavior: Clip.none,
                              controller: _ptIntroPc,
                              // ปัดสุดขอบไม่เด้ง (ผู้ใช้ 2026-12-10 "ตอน scroll ไม่ต้องมีเด้ง")
                              physics: const PageScrollPhysics(
                                  parent: ClampingScrollPhysics()),
                              padEnds: false,
                              itemCount: steps.length,
                              // การ์ดลอยขึ้นจากล่างทีละใบแบบสปริง (ใบที่เห็นก่อน = ขึ้นก่อน)
                              itemBuilder: (_, k) => _PtRise(
                                key: ValueKey('pt-add-$_ptAddSeq-$k'),
                                // การ์ดที่โผล่เพราะปัดภายหลัง = ขึ้นทันที ไม่ลอยขึ้นใหม่
                                play: DateTime.now().difference(_ptAddAt) <
                                    const Duration(milliseconds: 700),
                                delay: 70 *
                                    (k - math.max(0, firstOpen))
                                        .clamp(0, 3)
                                        .toInt(),
                                lift: 180.0,
                                // ปิด: ย้อนลำดับของตอนเปิด (หัวก่อน > ใบขวา > ใบซ้าย)
                                closeDelay: () => (k -
                                            (_ptIntroPc.hasClients
                                                    ? _ptIntroPc.page ?? 0.0
                                                    : 0.0)
                                                .round()) >=
                                        1
                                    ? 40
                                    : 90,
                                child: Padding(
                                  padding: EdgeInsets.only(
                                      left: 12.0,
                                      right:
                                          k == steps.length - 1 ? 12.0 : 0.0),
                                  child: card(k),
                                ),
                              ),
                            ),
                          ),
                      ]),
                ),
              ),
            ),
          ),
          // ใบหม่อน = วงกลมรูปโปรไฟล์ชิดซ้ายทุกหน้า แตะ = แผ่นแชต
          // (ผู้ใช้ 2026-12-22 "หุบใบหม่อนเหลือแต่ profile และทำให้ฝั่งขวาเด่นกว่า")
          if (ErAi.can(ErAiPart.chat))
            Positioned(
              left: 20.0,
              bottom: bottom,
              child: IgnorePointer(
                ignoring: on,
                child: AnimatedOpacity(
                  opacity: on ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Semantics(
                    button: true,
                    label: 'ถามใบหม่อน',
                    child: _Press(
                      radius: 100.0,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _FeaturesPatientAiSummaryPart._aovAsked
                              .add(_aovKey());
                          setState(() {});
                          _ptAiSheet(chat: true);
                        },
                        child: const _AiPopAvatar(size: fab),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            right: 20.0,
            bottom: bottom,
            child: IgnorePointer(
              ignoring: on,
              child: AnimatedScale(
                // ปิดเมนู: ปุ่มกลับมาหลังการ์ดจมลงแล้ว (ไม่ซ้อนกับการ์ด)
                scale: on ? 0.6 : 1.0,
                duration: Duration(milliseconds: on ? 200 : 520),
                curve: on
                    ? Curves.easeIn
                    : const Interval(0.55, 1.0, curve: Curves.easeOutBack),
                child: AnimatedOpacity(
                  opacity: on ? 0.0 : 1.0,
                  duration: Duration(milliseconds: on ? 160 : 520),
                  curve: on
                      ? Curves.easeIn
                      : const Interval(0.55, 1.0, curve: Curves.easeOut),
                  child: Semantics(
                    button: true,
                    label: on ? 'ปิดเมนู' : 'เพิ่มบันทึก',
                    child: Tooltip(
                      message: on ? 'ปิดเมนู' : 'เพิ่มบันทึก',
                      child: _Press(
                        radius: 100.0,
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            if (!on) {
                              _ptAddKind.value = null;
                              _ptAddSeq++;
                              _ptAddAt = DateTime.now();
                              if (!_ptIntroPc.hasClients) _ptIntroPc.dispose();
                              _ptIntroPc = PageController(
                                  viewportFraction: 0.8,
                                  initialPage: math.max(0, firstOpen));
                            }
                            _ptAddOpen.value = !on;
                          },
                          // ปุ่มหลักมีคำกำกับ เด่นกว่าใบหม่อน (ผู้ใช้ 2026-12-22 "เพิ่มคำ label")
                          // กำลังอ่านออกเสียง = หุบเหลือ + ให้แคปซูลเสียงมีที่
                          child: ValueListenableBuilder<int?>(
                            valueListenable: _erSpeakState,
                            builder: (_, speak, __) => AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              height: fab,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 13.0),
                              decoration: BoxDecoration(
                                color: on ? _panel : _blue,
                                borderRadius: BorderRadius.circular(fab / 2),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Color(0x33000A2E),
                                      blurRadius: 16.0,
                                      offset: Offset(0.0, 6.0)),
                                ],
                              ),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AnimatedRotation(
                                      turns: on ? 0.125 : 0.0,
                                      duration:
                                          const Duration(milliseconds: 240),
                                      curve: Curves.easeOutCubic,
                                      child: TweenAnimationBuilder<Color?>(
                                        tween: ColorTween(
                                            end: on ? _inkTitle : Colors.white),
                                        duration:
                                            const Duration(milliseconds: 220),
                                        builder: (_, c, __) => Icon(
                                            Icons.add_rounded,
                                            size: 30.0,
                                            color: c),
                                      ),
                                    ),
                                    ClipRect(
                                      child: AnimatedAlign(
                                        alignment: Alignment.centerLeft,
                                        widthFactor: speak == null ? 1.0 : 0.0,
                                        duration:
                                            const Duration(milliseconds: 260),
                                        curve: Curves.easeOutCubic,
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                              left: 6.0, right: 9.0),
                                          child: Text('เพิ่มบันทึก',
                                              maxLines: 1,
                                              softWrap: false,
                                              style: _t(17.0,
                                                  color: on
                                                      ? _inkTitle
                                                      : Colors.white,
                                                  weight: FontWeight.w500)),
                                        ),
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
              ),
            ),
          ),
        ]);
      },
    );
  }

  /// แผ่นเลือกบทบาท (พยาบาล): ฉากห้องตรวจ แพทย์ซ้าย พยาบาลขวา
  /// ยังไม่เลือก = ฉากเต็มแผ่น + ป้ายใต้แต่ละคน · แตะครึ่งไหน = เลือกคนนั้น
  /// เลือกแล้ว = แผ่นขยาย (ตัวโฮสต์) ฉากหดเป็นแถบบน ซูมเข้าคนที่เลือก อีกคนจาง
  /// ใต้ฉาก = ชื่อเมนู + บันทึกแล้วกี่ขั้น + รายการขั้น (แตะ = เปิดขั้นนั้น) · ลูกศร = กลับไปเลือกคน
  Widget _ptRoleSheet(
      int? kind,
      List<int> nurseSteps,
      List<int> drSteps,
      bool Function(int) isDone,
      ValueChanged<int> onPick,
      ValueChanged<int> onStep,
      VoidCallback onBack) {
    Widget layer(String n) => Positioned.fill(
        child: Image.asset('assets/images/er_verbal_order_$n.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink()));
    const ease = Curves.easeOutCubic;
    const dur = Duration(milliseconds: 420);
    final list = kind == 1 ? drSteps : nurseSteps;
    final safeB = MediaQuery.paddingOf(context).bottom;
    // bottom sheet: มุมบนโค้ง 24 · เงาขึ้นด้านบน · ที่จับกลางขอบบน (วางทับฉาก)
    return Container(
      decoration: const BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
        boxShadow: [
          BoxShadow(
              color: Color(0x33000A2E),
              blurRadius: 24.0,
              offset: Offset(0.0, -4.0)),
        ],
      ),
      child: LayoutBuilder(builder: (_, box) {
        final w = box.maxWidth;
        // ฉาก: ยังไม่เลือก = เต็มแผ่น · เลือกแล้ว = แถบบนสูง 200
        final sceneH = kind == null ? box.maxHeight : 200.0;
        // Stack (ไม่ใช่ Column): ระหว่างแผ่นยืด/หด ความสูงฉากกับแผ่นไม่ล้นกัน
        return Stack(clipBehavior: Clip.none, children: [
          AnimatedPositioned(
            duration: dur,
            curve: ease,
            left: 0.0,
            right: 0.0,
            top: 0.0,
            height: sceneH,
            child: SizedBox.expand(
              child: LayoutBuilder(builder: (_, sb) {
                final h = sb.maxHeight;
                // ขนาดภาพจากความสูงฉากตอนยังไม่เลือก (คงที่ ไม่ยืดหดตามแผ่น) · คนสองคนกลางฉาก
                final side = math.max(w * 1.08, 320.0 * 1.2);
                final left = (w - side) / 2, top = -side * 0.05;
                return TweenAnimationBuilder<double>(
                  tween: Tween(end: kind == null ? 0.0 : 1.0),
                  duration: dur,
                  curve: ease,
                  builder: (_, t, __) {
                    // ซูมเข้าหน้าคนที่เลือก: จุดศีรษะ-อก ไปกลางแถบฉาก
                    final c = kind == 1
                        ? const Offset(0.37, 0.27)
                        : const Offset(0.67, 0.27);
                    final sc = 1.0 + 0.4 * t;
                    final px = left + side * c.dx, py = top + side * c.dy;
                    final tx = (w / 2 - px * sc) * t + 0.0 * (1 - t);
                    final ty = (h * 0.2 - py * sc) * t;
                    Widget person(int k, List<String> parts) => Positioned(
                          left: left,
                          top: top,
                          width: side,
                          height: side,
                          child: Opacity(
                            opacity: kind == null || kind == k
                                ? 1.0
                                : (1.0 - 0.8 * t),
                            child: Stack(
                                children: [for (final n in parts) layer(n)]),
                          ),
                        );
                    // ป้ายบทบาท: การ์ดกว้างเท่ากันสองใบ ชิดซ้าย ชื่อ + ลูกศร / ความคืบหน้า + แถบ
                    // ผู้ใช้ 2026-12-14 "มันควร inform เป็นระเบียบกว่านี้"
                    Widget tag(int k, String title, List<int> l) {
                      final done = l.where(isDone).length;
                      return Container(
                        padding:
                            const EdgeInsets.fromLTRB(14.0, 12.0, 10.0, 12.0),
                        decoration: BoxDecoration(
                          color: _panel,
                          borderRadius: BorderRadius.circular(16.0),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x1A0B1B3F),
                                blurRadius: 12.0,
                                offset: Offset(0.0, 4.0)),
                          ],
                        ),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: Text(title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(15.0,
                                          color: _inkTitle,
                                          weight: FontWeight.w500)),
                                ),
                                const Icon(Icons.chevron_right_rounded,
                                    size: 20.0, color: _ink3),
                              ]),
                              const SizedBox(height: 2.0),
                              Text('บันทึกแล้ว $done จาก ${l.length} ขั้น',
                                  style: _t(12.0,
                                      color: _ink3, weight: FontWeight.w500)),
                              const SizedBox(height: 8.0),
                              Padding(
                                padding: const EdgeInsets.only(right: 4.0),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(100.0),
                                  child: LinearProgressIndicator(
                                    value: l.isEmpty ? 0.0 : done / l.length,
                                    minHeight: 4.0,
                                    backgroundColor: const Color(0xFFE6EAF2),
                                    color: const Color(0xFF22B45E),
                                  ),
                                ),
                              ),
                            ]),
                      );
                    }

                    Widget zoom(List<Widget> kids) => Transform(
                          transform: Matrix4.identity()
                            ..translateByDouble(tx, ty, 0.0, 1.0)
                            ..scaleByDouble(sc, sc, 1.0, 1.0),
                          child: Stack(clipBehavior: Clip.none, children: kids),
                        );
                    final dr = person(1, const ['dbody', 'darm', 'dhead']);
                    final nr = person(0, const ['nbody', 'nhead']);
                    return Stack(clipBehavior: Clip.none, children: [
                      // ฉากหลัง + คนที่ไม่ได้เลือก: อยู่ในแผ่น (มุมบนโค้ง)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(24.0)),
                          child: ColoredBox(
                            color: _panelSoft,
                            child: zoom([
                              Positioned(
                                left: left,
                                top: top,
                                width: side,
                                height: side,
                                child: Opacity(
                                    opacity: 1.0 - 0.35 * t,
                                    child: Stack(children: [layer('bg')])),
                              ),
                              if (kind != 1) dr,
                              if (kind != 0) nr,
                            ]),
                          ),
                        ),
                      ),
                      // คนที่เลือก: ยื่นพ้นขอบบนของแผ่น (ตัดแค่ซ้าย/ขวา/ล่าง)
                      // ผู้ใช้ 2026-12-14 "เอาให้รูปมัน top ล้นและ bottom faded"
                      if (kind != null)
                        Positioned.fill(
                          child: ClipRect(
                            clipper: const _PtTopOpenClip(),
                            child: zoom([kind == 1 ? dr : nr]),
                          ),
                        ),
                      // เลือกแล้ว: ขอบล่างของฉากจางเป็นขาวต่อกับรายการ
                      if (kind != null)
                        Positioned(
                          left: 0.0,
                          right: 0.0,
                          bottom: 0.0,
                          height: 72.0,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: t,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Color(0x00FFFFFF), _panel],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      // ยังไม่เลือก: คำแนะนำบน + ป้ายใต้แต่ละคน + ฟุ้งขาวล่าง · เลือกแล้วจางหาย
                      if (t < 1.0) ...[
                        Positioned(
                          left: 0.0,
                          right: 0.0,
                          bottom: 0.0,
                          height: 150.0,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: 1.0 - t,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x00EEF1F8),
                                      Color(0xF2EEF1F8)
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16.0,
                          right: 16.0,
                          top: 14.0,
                          child: Opacity(
                            opacity: 1.0 - t,
                            child: Text('แตะที่คนเพื่อเลือกเมนู',
                                textAlign: TextAlign.center,
                                style: _t(13.0,
                                    color: _ink2, weight: FontWeight.w500)),
                          ),
                        ),
                        Positioned(
                          left: 0.0,
                          right: 0.0,
                          bottom: 14.0 + safeB,
                          child: Opacity(
                            opacity: 1.0 - t,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16.0),
                              child: Row(children: [
                                Expanded(child: tag(1, 'เมนูแพทย์', drSteps)),
                                const SizedBox(width: 12.0),
                                Expanded(
                                    child: tag(0, 'เมนูพยาบาล', nurseSteps)),
                              ]),
                            ),
                          ),
                        ),
                      ],
                      if (kind == null)
                        Positioned.fill(
                          child: Row(children: [
                            Expanded(
                                child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => onPick(1))),
                            Expanded(
                                child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => onPick(0))),
                          ]),
                        ),
                      // ที่จับของ bottom sheet
                      Positioned(
                        top: 8.0,
                        left: 0.0,
                        right: 0.0,
                        child: Opacity(
                          opacity: 1.0 - t,
                          child: Center(
                            child: Container(
                              width: 36.0,
                              height: 4.0,
                              decoration: BoxDecoration(
                                color: const Color(0x33000A2E),
                                borderRadius: BorderRadius.circular(100.0),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // เลือกแล้ว: ปุ่มกลับไปเลือกคน มุมซ้ายบนของฉาก
                      if (kind != null)
                        Positioned(
                          left: 12.0,
                          top: 12.0,
                          child: Opacity(
                            opacity: t,
                            child: _Press(
                              radius: 100.0,
                              child: GestureDetector(
                                onTap: onBack,
                                child: Container(
                                  width: 40.0,
                                  height: 40.0,
                                  decoration: const BoxDecoration(
                                      color: _panel, shape: BoxShape.circle),
                                  child: const Icon(Icons.arrow_back_rounded,
                                      size: 20.0, color: _inkTitle),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ]);
                  },
                );
              }),
            ),
          ),
          // รายการเมนูของบทบาท (แบบหน้าแนะนำ: หัว + รายการเลขกรมท่า · ครบ = เหรียญเขียว)
          if (kind != null)
            Positioned(
              left: 0.0,
              right: 0.0,
              top: 200.0,
              bottom: 0.0,
              child: TweenAnimationBuilder<double>(
                key: ValueKey('pt-role-list-$kind'),
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 360),
                curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
                builder: (_, v, child) => Opacity(
                    opacity: v,
                    child: Transform.translate(
                        offset: Offset(0.0, 16.0 * (1 - v)), child: child)),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 16.0 + safeB),
                  children: [
                    // หัว: ชื่อเมนู + คำแนะนำ ซ้าย · วงโดนัทความคืบหน้าขวา (บันทึกแล้ว/ทั้งหมด ขั้น)
                    // ผู้ใช้ 2026-12-14 "เอาให้เป็นระเบียบกว่านี้" แล้ว "เอาเป็นวงกลม donut"
                    Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(kind == 1 ? 'เมนูแพทย์' : 'เมนูพยาบาล',
                                  style: _t(19.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w700)),
                              const SizedBox(height: 2.0),
                              Text(
                                  'บันทึกแล้ว ${list.where(isDone).length} จาก ${list.length} ขั้น',
                                  style: _t(13.0,
                                      color: _ink3, weight: FontWeight.w500)),
                            ]),
                      ),
                      SizedBox.square(
                        dimension: 48.0,
                        child: CustomPaint(
                          painter: _MiniDonut(
                              list.isEmpty
                                  ? 0.0
                                  : list.where(isDone).length / list.length,
                              // สีเขียวเดียวกับเหรียญครบ (ผู้ใช้ 2026-12-14 "progress should be green")
                              const Color(0xFF22B45E)),
                          child: Center(
                            child: Text(
                                '${list.where(isDone).length}/${list.length}',
                                style: _num(13.0, color: _inkTitle)),
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12.0),
                    for (final (n, st) in list.indexed) ...[
                      InkWell(
                        onTap: () => onStep(n),
                        child: Container(
                          // คำอธิบายยาวได้ 2 บรรทัด (ผู้ใช้ 2026-12-14) · สูงอย่างน้อย 64
                          constraints: const BoxConstraints(minHeight: 64.0),
                          padding: const EdgeInsets.symmetric(vertical: 10.0),
                          decoration: BoxDecoration(
                            border: n == 0
                                ? null
                                : const Border(
                                    top: BorderSide(color: _line, width: 0.5)),
                          ),
                          // ไอคอนขั้น (ชุดรางขั้นตอนแท็บเล็ต) · ชื่อขั้น + สิ่งที่ต้องบันทึกในขั้นนั้น · ครบ = เหรียญเขียว
                          child: Row(children: [
                            SizedBox(
                              width: 36.0,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: _solarSteps[_steps[st].$2] != null
                                    ? _SolarIcon(_steps[st].$2,
                                        size: 22.0,
                                        stroke: 1.5,
                                        color: _blue,
                                        // หนาเท่ารางขั้นแท็บเล็ต (ไม่เลือก = grow 0.5) ผู้ใช้ 2026-12-14 "ไอคอนหัตถการ thin"
                                        grow: 0.5,
                                        paths: _solarSteps[_steps[st].$2]!.$1)
                                    : Icon(_steps[st].$1,
                                        size: 22.0, color: _blue),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_stepShown(_steps[st].$2),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: _t(15.5, color: _inkTitle)),
                                    if ((_stepHowTo[_steps[st].$2] ?? const [])
                                        .isNotEmpty)
                                      Text(
                                          [
                                            for (final (_, t, _)
                                                in _stepHowTo[_steps[st].$2]!)
                                              t
                                          ].join(' '),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: _t(12.5, color: _ink3)),
                                  ]),
                            ),
                            const SizedBox(width: 8.0),
                            // ขวา: ครบ = เหรียญเขียว · ยังไม่ครบ = ลูกศร (คอลัมน์กว้างเท่ากันทุกแถว)
                            SizedBox(
                              width: 22.0,
                              child: isDone(st)
                                  ? const SizedBox.square(
                                      dimension: 20.0,
                                      child: FittedBox(
                                          child: _SoStatusCoin.done()))
                                  : const Icon(Icons.chevron_right_rounded,
                                      size: 20.0, color: _ink3),
                            ),
                          ]),
                        ),
                      ),
                      // ใบรับรองแพทย์: แถวท้ายเมนูแพทย์ (เมนูย่อยในเมนูของแพทย์ แบบรางแท็บเล็ต ผู้ใช้ 2026-12-18)
                      if (kind == 1 && n == list.length - 1)
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _ptAddOpen.value = false;
                            if (_mcDraft?.hn != _caseP().hn) _mcNew();
                            _openMedCertPane();
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 64.0),
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            decoration: const BoxDecoration(
                              border: Border(
                                  top: BorderSide(color: _line, width: 0.5)),
                            ),
                            child: Row(children: [
                              const SizedBox(
                                width: 36.0,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Icon(Icons.description_outlined,
                                      size: 22.0, color: _blue),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('ใบรับรองแพทย์',
                                          style: _t(15.5, color: _inkTitle)),
                                      Text(
                                          'ประเภทเอกสาร การตรวจและวินิจฉัย ระยะพักรักษา',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: _t(12.5, color: _ink3)),
                                    ]),
                              ),
                              const SizedBox(width: 8.0),
                              const SizedBox(
                                width: 22.0,
                                child: Icon(Icons.chevron_right_rounded,
                                    size: 20.0, color: _ink3),
                              ),
                            ]),
                          ),
                        ),
                      // Consult: แถวท้ายเมนูพยาบาล (แท็บเล็ต = ช่องท้ายราง) ใช้ได้ทั้งแพทย์และพยาบาล
                      if (kind != 1 && n == list.length - 1)
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _ptAddOpen.value = false;
                            _openConsultPane();
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 64.0),
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            decoration: const BoxDecoration(
                              border: Border(
                                  top: BorderSide(color: _line, width: 0.5)),
                            ),
                            child: Row(children: [
                              const SizedBox(
                                width: 36.0,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _SolarIcon('ph-chats',
                                      size: 22.0, stroke: 1.5, color: _blue),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Consult',
                                          style: _t(15.5, color: _inkTitle)),
                                      Text('คำขอปรึกษา แพทย์ผู้ให้คำปรึกษา',
                                          style: _t(12.5, color: _ink3)),
                                    ]),
                              ),
                              const SizedBox(width: 8.0),
                              const SizedBox(
                                width: 22.0,
                                child: Icon(Icons.chevron_right_rounded,
                                    size: 20.0, color: _ink3),
                              ),
                            ]),
                          ),
                        ),
                      // อุบัติเหตุ: ต่อจากซักประวัติแบบรางขั้นตอนแท็บเล็ต (_accAfter) · มือถือเคยไม่มี
                      // (ผู้ใช้ 2026-12-17 "เมนูอุบัติเหตุหายไปไหน")
                      if (kind != 1 && _accAfter(st))
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _ptAddOpen.value = false;
                            _openAccidentPane();
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 64.0),
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            decoration: const BoxDecoration(
                              border: Border(
                                  top: BorderSide(color: _line, width: 0.5)),
                            ),
                            child: Row(children: [
                              const SizedBox(
                                width: 36.0,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Icon(Icons.car_crash_outlined,
                                      size: 22.0, color: _blue),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('อุบัติเหตุ',
                                          style: _t(15.5, color: _inkTitle)),
                                      Text('บันทึกข้อมูลอุบัติเหตุ',
                                          style: _t(12.5, color: _ink3)),
                                    ]),
                              ),
                              const SizedBox(width: 8.0),
                              SizedBox(
                                width: 22.0,
                                child: _accSaved(_caseP().hn)
                                    ? const SizedBox.square(
                                        dimension: 20.0,
                                        child: FittedBox(
                                            child: _SoStatusCoin.done()))
                                    : const Icon(Icons.chevron_right_rounded,
                                        size: 20.0, color: _ink3),
                              ),
                            ]),
                          ),
                        ),
                      // เมนูย่อย 3 ขั้นของอุบัติเหตุ (เหตุการณ์ ความรุนแรง การดูแล) ชุดเดียวกับรางแท็บเล็ต
                      // แตะ = เปิดฟอร์มที่ขั้นย่อยนั้น (ผู้ใช้ 2026-12-17 "มันจะมีย่อย 3 เมนู ไปเอามาให้ครบ")
                      if (kind != 1 && _accAfter(st))
                        for (final (gi, (name, _, _)) in _accRailSubs.indexed)
                          InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _ptAddOpen.value = false;
                              _openAccidentEditPane();
                              if (gi > 0) _accRailGo.value = gi;
                            },
                            child: Container(
                              constraints:
                                  const BoxConstraints(minHeight: 52.0),
                              padding: const EdgeInsets.fromLTRB(
                                  36.0, 8.0, 0.0, 8.0),
                              child: Row(children: [
                                Expanded(
                                  child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(name,
                                            style: _t(14.5, color: _inkTitle)),
                                        // หัวข้อในขั้นย่อย (คำเดียวกับหน้าแนะนำของขั้นย่อย)
                                        Text(
                                            [
                                              for (final (n, _)
                                                  in _accSubIntro[gi])
                                                n
                                            ].join(' '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _t(12.5, color: _ink3)),
                                      ]),
                                ),
                                const SizedBox(width: 8.0),
                                const SizedBox(
                                  width: 22.0,
                                  child: Icon(Icons.chevron_right_rounded,
                                      size: 20.0, color: _ink3),
                                ),
                              ]),
                            ),
                          ),
                    ],
                  ],
                ),
              ),
            ),
        ]);
      }),
    );
  }

  /// ป้ายบอกทางของขั้น [step] (แบบ _stepSign/_waySignHero แต่เลือกขั้นและความกว้างเองได้)
  /// ใช้ในการ์ดเมนูตรวจรักษา: แผ่นป้ายยืดเต็ม [w] (ผู้ใช้ 2026-12-10 "เอาป้ายกว้างกว่านี้")
  /// ฟอร์มใบรับรองแพทย์เปิดอยู่ = ป้ายหัวหน้าเป็น "ใบรับรองแพทย์" (เดิมขึ้นชื่อขั้นล่าสุด เช่น สั่งการรักษา)
  /// Consult ใช้โครงหน้าเดียวกัน (hero ตามหน้าในฟอร์ม + จุดบอกหน้า)
  bool get _ptMcOn =>
      _speechOpen && _accPane != null && (_mcPaneOn || _csPaneOn);

  /// การ์ดใบรับรองแพทย์ในเมนู + (ไม่ใช่ขั้นบันทึก)
  static const int _ptMcCard = -100;

  /// การ์ด Consult ในเมนู + (ไม่ใช่ขั้นบันทึก)
  static const int _ptCsCard = -101;

  /// ป้ายแขวน "ใบรับรองแพทย์" ขนาดเดียวกับป้ายขั้น (ชุดเดียวกับหน้าแนะนำแท็บเล็ต _mcIntro)
  Widget _ptMcSign(double w, {double cable = 30.0, bool consult = false}) =>
      SizedBox(
        width: w,
        height: cable + 62.0,
        child: ClipRect(
          child: _WaySign(
            key: ValueKey(consult ? 'pt-sign-cs' : 'pt-sign-mc'),
            names: [consult ? 'Consult' : 'ใบรับรองแพทย์'],
            icons: [consult ? Icons.forum_rounded : Icons.description_rounded],
            iconPaths: const [null],
            done: const [false],
            at: 0,
            busy: false,
            rowH: 50.0,
            cable: cable,
            tilt: 0.75,
            depth: 0.0022,
            style: _t(16.0, color: Colors.white, weight: FontWeight.w700),
            numStyle: _num(9.5, color: Colors.white),
          ),
        ),
      );

  Widget _ptSignFor(int step, double w, {double cable = 30.0}) {
    const rowH = 50.0;
    final order = _stepSignOrder(step);
    final base = _t(16.0, color: Colors.white, weight: FontWeight.w700);
    return SizedBox(
      width: w,
      height: cable + 62.0,
      child: ClipRect(
        child: _WaySign(
          // key แยกต่อขั้น: ไม่มี motion ไล่ชื่อจากขั้นอื่น (ผู้ใช้ 2026-12-10)
          key: ValueKey('pt-sign-$step'),
          names: [for (final i in order) _stepShown(_steps[i].$2)],
          icons: [for (final i in order) _steps[i].$1],
          iconPaths: [for (final i in order) _solarSteps[_steps[i].$2]?.$2],
          done: [
            for (final i in order)
              _clyStep(i).$2 > 0 && _clyStep(i).$1 == _clyStep(i).$2
          ],
          at: order.indexOf(step),
          busy: false,
          rowH: rowH,
          cable: cable,
          tilt: 0.75,
          depth: 0.0022,
          style: base,
          numStyle: _num(9.5, color: Colors.white),
        ),
      ),
    );
  }

  /// รายการขั้นตอนบันทึก (แทนรางขวา) แบบ stepper แนวตั้ง (ผู้ใช้ 2026-12-10 "ทำไงให้เลิศ")
  /// หัว = ชื่อ + บันทึกแล้วกี่ขั้น + แถบแบ่งช่องตามจำนวนขั้น
  /// ขั้นถัดไป (ขั้นแรกที่ยังไม่ครบ) = การ์ดเด่น + ปุ่มหลักปุ่มเดียวของแผ่น · ขั้นอื่น = แถวเรียบ
  /// ครบ = เหรียญ 2.5D (_SoStatusCoin.done) · ยังไม่ครบ = ไอคอนขั้นชุดรางแท็บเล็ตในวง #DBE5FC
  /// เส้นเชื่อมแนวตั้งระหว่างไอคอน · ความสูงแผ่นพอดีเนื้อหา
  void _ptStepSheet() {
    HapticFeedback.selectionClick();
    // ทุกขั้นรวมขั้นย่อยในกลุ่ม (ชุดเดียวกับการ์ดเมนูตรวจรักษา ผู้ใช้ 2026-12-11 "ไม่ครบ")
    final steps = [for (final i in _stepOrder) i];
    bool isDone(int i) => _wfStepSaved(i);

    final doneN = steps.where(isDone).length;
    final nextAt = steps.indexWhere((i) => !isDone(i));
    const rail = Color(0xFFE3E6EA);

    void open(BuildContext ctx, int i) {
      HapticFeedback.selectionClick();
      Navigator.of(ctx).pop();
      if (i != _speechStep) _tplOpen = null;
      _accPaneDrop();
      _openSpeech(step: i);
      _ptSkipIntro();
    }

    Widget icon(int i) {
      final (ok, n) = _clyStep(i);
      final label = _steps[i].$2;
      final sol = _solarSteps[label];
      if (isDone(i)) {
        return const SizedBox.square(
            dimension: 40.0,
            child: Center(
                child: SizedBox.square(
                    dimension: 30.0,
                    child: FittedBox(child: _SoStatusCoin.done()))));
      }
      return SizedBox.square(
        dimension: 40.0,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            decoration: const BoxDecoration(
                shape: BoxShape.circle, color: Color(0xFFDBE5FC)),
          ),
          if (n > 0 && ok > 0)
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: ok / n,
                strokeWidth: 2.0,
                strokeCap: StrokeCap.round,
                color: _blue,
              ),
            ),
          if (sol != null)
            _SolarIcon(label,
                size: 22.0, stroke: 1.5, color: _blue, paths: sol.$1)
          else
            const Icon(Icons.edit_note_rounded, size: 22.0, color: _blue),
        ]),
      );
    }

    String status(int i) {
      final (ok, n) = _clyStep(i);
      final saved = _wfStepSaved(i);
      return n == 0
          ? (saved ? 'บันทึกแล้ว' : 'ยังไม่มีรายการ')
          : saved
              ? (ok == n ? 'บันทึกครบแล้ว' : 'บันทึกแล้ว')
              : ok == 0 || ok == n
                  ? 'ยังไม่ได้บันทึก'
                  : 'บันทึกแล้ว $ok จาก $n รายการ';
    }

    // ช่องไอคอนซ้าย + เส้นเชื่อมบน/ล่าง · top = ระยะจากขอบบนแถวถึงไอคอน
    Widget lane(int k, double top) => SizedBox(
          width: 40.0,
          child: Column(children: [
            Container(
                width: 2.0,
                height: top,
                color: k > 0 ? rail : Colors.transparent),
            icon(steps[k]),
            Expanded(
              child: Container(
                  width: 2.0,
                  color: k < steps.length - 1 ? rail : Colors.transparent),
            ),
          ]),
        );

    Widget row(BuildContext ctx, int k) {
      final i = steps[k];
      final done = isDone(i);
      return InkWell(
        onTap: () => open(ctx, i),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            lane(k, 12.0),
            const SizedBox(width: 12.0),
            Expanded(
              child: SizedBox(
                height: 64.0,
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_stepShown(_steps[i].$2),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(15.0, color: _inkTitle)),
                      const SizedBox(height: 2.0),
                      Text(status(i),
                          style: _t(12.5, color: done ? _green : _ink3)),
                    ]),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20.0, color: _ink3),
          ]),
        ),
      );
    }

    // ขั้นถัดไป: การ์ดซ้อน (ขาว + เส้นขอบ 0.5) ชื่อ + สถานะ + ปุ่มกรมท่าเต็มกว้าง
    Widget nextCard(BuildContext ctx, int k) {
      final i = steps[k];
      final (ok, _) = _clyStep(i);
      return IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          lane(k, 22.0),
          const SizedBox(width: 12.0),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 14.0),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(16.0),
                  border:
                      Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 12.0,
                        offset: Offset(0.0, 4.0)),
                  ],
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ขั้นถัดไป', style: _t(12.0, color: _blue)),
                      const SizedBox(height: 2.0),
                      Text(_stepShown(_steps[i].$2),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(16.0, color: _inkTitle)),
                      const SizedBox(height: 2.0),
                      Text(status(i), style: _t(12.5, color: _ink3)),
                      const SizedBox(height: 12.0),
                      _Press(
                        radius: 100.0,
                        child: Material(
                          color: _blue,
                          borderRadius: BorderRadius.circular(100.0),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => open(ctx, i),
                            child: SizedBox(
                              height: 44.0,
                              width: double.infinity,
                              child: Center(
                                child: Text(
                                    ok > 0 ? 'บันทึกต่อ' : 'เริ่มบันทึก',
                                    style: _t(14.5, color: Colors.white)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ]),
              ),
            ),
          ),
        ]),
      );
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.92),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8.0),
          Container(
            width: 36.0,
            height: 4.0,
            decoration: BoxDecoration(
              color: const Color(0xFFDADCE0),
              borderRadius: BorderRadius.circular(100.0),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.fromLTRB(
                  16.0, 12.0, 16.0, 16.0 + MediaQuery.paddingOf(ctx).bottom),
              children: [
                Text('บันทึกการตรวจ', style: _t(18.0, color: _inkTitle)),
                const SizedBox(height: 2.0),
                Text(
                    doneN == steps.length
                        ? 'บันทึกครบทุกขั้นแล้ว'
                        : 'บันทึกแล้ว $doneN จาก ${steps.length} ขั้น',
                    style: _t(13.0, color: _ink3)),
                const SizedBox(height: 10.0),
                // แถบความคืบหน้าแบ่งช่องตามจำนวนขั้น (ครบ = กรมท่า)
                Row(children: [
                  for (final (k, i) in steps.indexed) ...[
                    if (k > 0) const SizedBox(width: 4.0),
                    Expanded(
                      child: Container(
                        height: 6.0,
                        decoration: BoxDecoration(
                          color: isDone(i) ? _blue : rail,
                          borderRadius: BorderRadius.circular(100.0),
                        ),
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 12.0),
                for (final (k, _) in steps.indexed)
                  if (k == nextAt) nextCard(ctx, k) else row(ctx, k),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  /// ขั้นตอนบันทึกเต็มจอ (มือถือ): หัว = ปิด + ชื่อขั้น (แตะ = เปลี่ยนขั้น) · เนื้อหาเดียวกับแผง workflow
  /// แคปซูลลอยตอนแผ่นกรอกย่อ (ผู้ใช้ 2026-12-08 compact "ไม่ creative"): ชุดเดียวกับปุ่มแถบล่าง (ขาว เงานุ่ม สูง 60)
  /// ซ้าย = ไอคอนขั้น (ชุดรางขั้นตอนแท็บเล็ต) ในวงความคืบหน้า · กลาง = ชื่อขั้น + สถานะ · ขวา = ปุ่มกรมท่าขยายกลับ
  /// แตะทั้งแคปซูล / ปัดขึ้น = ขยาย
  // ขนาดป้ายในแคปซูล: จอปกติ 85% จอแคบ (LG 360) 75% ให้ชื่อขั้นไม่ถูกตัด
  double get _ptCapSignK =>
      MediaQuery.sizeOf(context).width >= 380.0 ? 0.85 : 0.75;

  Widget _ptWfCapsule() {
    final label = _steps[_speechStep].$2;
    final (ok, n) = _clyStep(_speechStep);
    final p = _caseP();
    final title = _accPane != null
        ? (_csPaneOn
            ? 'Consult'
            : _mcPaneOn
                ? 'ใบรับรองแพทย์'
                : _symPaneOn
                    ? 'รายละเอียดอาการ'
                    : 'อุบัติเหตุ')
        : _stepShown(label);
    void expand() {
      HapticFeedback.selectionClick();
      _ptWfMini.value = false;
      setState(() {});
    }

    // stepper = หน้าของขั้นนี้ชุดเดียวกับ stepper บนแผ่นกรอก (_wfStepperMeta) · ท้ายสุด = หน้าสรุป
    // (ผู้ใช้ 2026-12-08 "อย่างน้อย 2 อันสุดท้ายคือหน้าสรุป") · ครบ/หน้านี้ = วงกรมท่า
    final seq = _wfReady ? _uiSeq : const <ErUiBlock>[];
    // ซักประวัติ (มือถือ): หน้าตามหัวข้อของซักประวัติ 3 หน้า + สรุป ชุดเดียวกับจุดบนแผ่นกรอก
    // (ไม่ใช่หน้าของ _uiSeq 8 หน้า ผู้ใช้ 2026-12-17)
    final hxMode = _ptPhone && label == 'ซักประวัติ' && _hxPhoneMeta.isNotEmpty;
    // คัดกรอง (มือถือ): 3 หน้า + สรุป เช่นเดียวกัน
    final admMode = _admPhoneOn;
    final shown = admMode
        ? <(int, (String, bool))>[
            for (final (i, m) in _admPhoneMeta.indexed) (i, m),
          ]
        : hxMode
            ? <(int, (String, bool))>[
                for (final (i, m) in _hxPhoneMeta.indexed) (i, m),
                (
                  _hxPhoneMeta.length,
                  ('สรุปก่อนบันทึก', _hxPhoneMeta.every((x) => x.$2))
                ),
              ]
            : seq.isEmpty
                ? const <(int, (String, bool))>[]
                : _wfStepperMeta(seq);
    final cur = admMode
        ? _admPage.clamp(0, 3)
        : hxMode
            ? (_uiIdx == 2
                ? _hxPhoneMeta.length
                : _hxPage.clamp(0, _hxPhoneMeta.length - 1))
            : seq.isEmpty
                ? -1
                : _pageAt(seq);
    // หน้าเยอะ (เช่น 7 หน้า) = ย่อวงให้พอดีความกว้าง ไม่ล้นขวา (วัดใน LayoutBuilder ของแถว)
    var dot = 28.0;
    Widget pageDot(int k) {
      final (page, (_, fin)) = shown[k];
      final here = page == cur;
      final on = here || fin;
      // สีตามสถานะ ชุดเดียวกับแถบขั้นหน้ากรอก (ผู้ใช้ 2026-12-10 "ทำไม stepper มีสีเดียว"):
      // กรอกครบ = เขียว · ผ่านแล้วยังขาด = ส้ม · กำลังกรอก = กรมท่า + วง · ยังไม่ถึง = เทา
      final hereIdx = shown.indexWhere((x) => x.$1 == cur);
      final fill = fin
          ? _green
          : here
              ? _blue
              : k < hereIdx
                  ? const Color(0xFFF29900)
                  : const Color(0xFFE3E6EA);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        // แตะเลข = ไปหน้านั้น (หน้าสรุปด้วย) แล้วขยายแผ่นกรอก
        onTap: () {
          HapticFeedback.selectionClick();
          if (admMode) {
            _admPage = page;
          } else if (hxMode) {
            // หน้าหัวข้อ = เปิดหน้านั้น · หน้าสรุป = ขยายกลับที่หน้าเดิม (สรุปต้องผ่านการเช็กปุ่มตรวจทาน)
            if (page < _hxPhoneMeta.length) {
              _uiIdx = 1;
              _hxPage = page;
            }
          } else {
            _pageGo(seq, page);
          }
          _ptWfMini.value = false;
          setState(() {});
        },
        child: Container(
          width: dot,
          height: dot,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            border: here
                ? Border.all(color: const Color(0xFFDBE5FC), width: 3.0)
                : null,
          ),
          alignment: Alignment.center,
          child: Text('${k + 1}',
              style: _num(13.0,
                  color: on || fill != const Color(0xFFE3E6EA)
                      ? Colors.white
                      : _ink3)),
        ),
      );
    }

    // เลื่อนหน้าอยู่ = การ์ดหุบเหลือแถวเดียว (ชื่อขั้น + ความคืบหน้า + กระดาษเล็ก) ไม่บังเนื้อหา
    // หยุดเลื่อน = กางกลับ (สัญญาณเดียวกับซ่อนแถบปุ่มล่าง _ptDetBarHide) ผู้ใช้ 2026-12-08
    return ValueListenableBuilder<bool>(
      valueListenable: _ptDetBarHide,
      builder: (context, slim, _) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: expand,
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0.0) < -120.0) expand();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: slim
              ? const EdgeInsets.fromLTRB(16.0, 6.0, 10.0, 6.0)
              : const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 12.0),
          // ตัดป้าย/สลิงที่ล้นตามขอบมนการ์ด
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(24.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x29000A2E),
                  blurRadius: 20.0,
                  offset: Offset(0.0, 8.0)),
            ],
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: slim ? 0.0 : _ptCapSignK * 220.0 - 42.0,
              height: slim ? 40.0 : 84.0,
              // ภาพประกอบ = ป้ายแขวนของขั้น ชุดเดียวกับ hero หน้ากรอก (ผู้ใช้ 2026-12-10 "รูปประกอบเปลี่ยนเป็นป้าย")
              // สลิงห้อยจากขอบบนการ์ด (เลยช่องว่างบน 12 ขึ้นไป ถูกตัดที่ขอบการ์ด) · ป้ายย่อ 85% (ผู้ใช้ 2026-12-10 "ป้ายเล็กไป" จาก 70%)
              // หุบ (เลื่อนอยู่) = ไม่มีป้าย · ป้ายอยู่ซ้าย (ผู้ใช้ 2026-12-10 "เอาป้ายไว้ซ้าย")
              child: slim
                  ? null
                  : Stack(clipBehavior: Clip.none, children: [
                      Positioned(
                        left: -16.0,
                        top: -12.0,
                        width: 220.0 * _ptCapSignK,
                        height: (44.0 + 62.0) * _ptCapSignK,
                        child: FittedBox(
                          fit: BoxFit.fill,
                          child: _ptMcOn
                              ? _ptMcSign(220.0,
                                  cable: 44.0, consult: _csPaneOn)
                              : _ptSignFor(_speechStep, 220.0, cable: 44.0),
                        ),
                      ),
                    ]),
            ),
            if (!slim) const SizedBox(width: 8.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(children: [
                      Flexible(
                        child: Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(17.0, color: _inkTitle)),
                      ),
                      const SizedBox(width: 6.0),
                      // ยังไม่ได้บันทึกเข้าระบบ = แบบร่าง (ผู้ใช้ 2026-12-08)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8.0, vertical: 2.0),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F3F4),
                          borderRadius: BorderRadius.circular(100.0),
                        ),
                        child: Text('แบบร่าง', style: _t(11.5, color: _ink2)),
                      ),
                    ]),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topLeft,
                      child: slim
                          ? const SizedBox(width: double.infinity)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                  const SizedBox(height: 1.0),
                                  Text(
                                      admMode
                                          ? 'กรอกครบ ${shown.take(3).where((x) => x.$2.$2).length} จาก 3 หน้า'
                                          : n == 0
                                              ? 'กำลังบันทึก ${p.name}'
                                              : 'บันทึกแล้ว $ok จาก $n รายการ',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(12.5, color: _ink3)),
                                  const SizedBox(height: 10.0),
                                  // แถวเลขหน้าในฟอร์ม + เส้นเชื่อม (กรมท่าเมื่อหน้าก่อนหน้ากรอกแล้ว)
                                  // ยืดเต็มความกว้าง: เส้นเชื่อมยืดตามพื้นที่ (ผู้ใช้ 2026-12-10 "stepper fill width")
                                  LayoutBuilder(builder: (_, rb) {
                                    // เส้นเชื่อมสั้นสุด 6 ต่อช่อง
                                    dot = math.min(
                                        28.0,
                                        (rb.maxWidth -
                                                6.0 * (shown.length - 1)) /
                                            math.max(1, shown.length));
                                    return Row(children: [
                                      for (var k = 0;
                                          k < shown.length;
                                          k++) ...[
                                        if (k > 0)
                                          Expanded(
                                            child: Container(
                                              height: 3.0,
                                              color: shown[k - 1].$2.$2
                                                  ? _green
                                                  : const Color(0xFFE3E6EA),
                                            ),
                                          ),
                                        pageDot(k),
                                      ],
                                    ]);
                                  }),
                                ]),
                    ),
                  ]),
            ),
            const SizedBox(width: 8.0),
            // กระดาษ isometric ปากกาเขียนบรรทัดไล่ไปเรื่อย ๆ (วนต่อเนื่อง)
            if (slim && n > 0) ...[
              Text('$ok/$n', style: _num(15.0, color: _ink2)),
              const SizedBox(width: 8.0),
            ],
          ]),
        ),
      ),
    );
  }

  /// แผ่นล่างแนะนำการย่อหน้ากรอก (ผู้ใช้ 2026-12-10 "เอาเป็น bottom sheet และเพิ่มปุ่มไม่ต้องแสดงอีก")
  /// แสดงครั้งเดียวต่อการเปิดแอป · "ไม่ต้องแสดงอีก" = จำในเครื่อง ไม่แสดงอีกเลย
  /// ภาพเคลื่อนไหว: หน้ากรอกเต็มจอ > แตะปุ่มย่อ > ย่อเป็นการ์ดล่างจอ > แตะการ์ด > กลับเต็มหน้า วนซ้ำ
  Future<void> _ptPipHint() async {
    if (!mounted || !_speechOpen || _ptWfMini.value || _ptPipHintDone) return;
    const key = 'er_pt_pip_hint_off2';
    try {
      final pref = await SharedPreferences.getInstance();
      if (pref.getBool(key) ?? false) return;
    } catch (_) {}
    if (!mounted || !_speechOpen) return;
    _ptPipHintDone = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20.0, 8.0, 20.0, 12.0 + MediaQuery.paddingOf(ctx).bottom),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDADCE0),
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                ),
              ),
              const SizedBox(height: 16.0),
              Container(
                height: 196.0,
                decoration: BoxDecoration(
                  color: _panelSoft,
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: const Center(
                    child: SizedBox(
                        width: 200.0, height: 180.0, child: _PtPipStory())),
              ),
              const SizedBox(height: 16.0),
              // UX writing (ผู้ใช้ 2026-12-10 "improve ux writing"): หัวบอกประโยชน์ · 3 ขั้นสั้น อ่านกวาดตาได้
              Text('ดูข้อมูลผู้ป่วยระหว่างกรอกได้',
                  style: _t(18.0, color: _inkTitle)),
              const SizedBox(height: 12.0),
              for (final (n, (lead, bold, tail)) in const [
                ('แตะ ', 'ย่อหน้าต่างนี้', ' มุมขวาบน'),
                ('ดูข้อมูลผู้ป่วยได้ตามปกติ ', 'สิ่งที่กรอกไว้ไม่หาย', ''),
                ('แตะ', 'การ์ดล่างจอ', 'เมื่อพร้อมกรอกต่อ'),
              ].indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 22.0,
                          child: Text('${n + 1}',
                              style: _num(15.0, color: _blue)
                                  .copyWith(height: 1.4)),
                        ),
                        Expanded(
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(text: lead),
                              TextSpan(
                                  text: bold,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: _inkTitle)),
                              TextSpan(text: tail),
                            ]),
                            style: _t(14.5, color: _ink2, height: 1.4),
                          ),
                        ),
                      ]),
                ),
              const SizedBox(height: 12.0),
              _Press(
                radius: 100.0,
                child: Material(
                  color: _blue,
                  borderRadius: BorderRadius.circular(100.0),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(ctx).pop(),
                    child: SizedBox(
                      height: 48.0,
                      child: Center(
                        child: Text('เข้าใจแล้ว',
                            style: _t(15.0, color: Colors.white)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4.0),
              // ปุ่มรอง: ข้อความเปล่า ใต้ปุ่มหลัก
              TextButton(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  try {
                    final pref = await SharedPreferences.getInstance();
                    await pref.setBool(key, true);
                  } catch (_) {}
                },
                style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(44.0)),
                child: Text('ไม่ต้องแสดงอีก', style: _t(14.0, color: _ink2)),
              ),
            ]),
      ),
    );
  }

  /// hero ของหน้ากรอกขั้น (มือถือ) = ป้ายแขวนของขั้น (ผู้ใช้ 2026-12-10 "เอาป้ายไปเป็น hero")
  /// พื้นเทาอ่อนแบบกล่อง hero หน้าแนะนำแท็บเล็ต เต็มกว้าง · สลิงห้อยจากขอบบนจอ · ไอคอนขั้นจางมุมขวาล่าง
  /// ปุ่มกลับ/ย่อ วงขาวบนพื้นอ่อน · แตะป้าย = เลือกขั้น
  /// มือถือ: ข้ามหน้าแนะนำของขั้น เข้าหน้ากรอกเลย (การ์ดในเมนูตรวจรักษาบอกเนื้อหาแล้ว)
  /// (ผู้ใช้ 2026-12-10 "skip หน้านี้ไปเลย") · พยาบาลสั่งการรักษาแทน = คงหน้าแนะนำ (ต้องระบุแพทย์ผู้สั่งก่อน)
  void _ptSkipIntro() {
    void tryGo([int left = 6]) {
      if (!mounted || !_speechOpen) return;
      final seq = _wfReady ? _uiSeq : const <ErUiBlock>[];
      if (seq.length < 2) {
        if (left > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) => tryGo(left - 1));
        }
        return;
      }
      if (!_ptWfOnIntro) return;
      _pageGo(seq, 1);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => tryGo());
  }

  /// อยู่หน้าแนะนำของขั้น (บล็อก brief intro) หรือยัง
  bool get _ptWfOnIntro {
    final seq = _uiSeq;
    if (_uiIdx < 0 || _uiIdx >= seq.length) return true;
    final b = seq[_uiIdx];
    return b.type == ErUiType.brief && b.data['intro'] == true;
  }

  /// ภาพประกอบของการ์ดฟอร์มในขั้นนั้น (ใช้เป็น hero ตอนเข้าขั้นแล้ว) · ไม่มี = ใช้ป้ายต่อ
  String? _ptWfArt(String label) => switch (label) {
        'ประวัติ HPI' => 'assets/images/er_hpi_doctor.png',
        // ภาพแพทย์เดิมเป็นภาพครึ่งตัวที่ตัดหัว (ผู้ใช้ 2026-12-15 "หัวขาด") = ใช้ภาพเอกสารกากบาทแดง
        // ชุดเดียวกับ hero หน้าการวินิจฉัยในเมนูแทน
        'วินิจฉัย' => 'assets/images/er_dx_text.png',
        'หัตถการ' => 'assets/images/er_hero_nurse_act.png',
        // รับคำสั่งแพทย์: ภาพเดียวกับการ์ดหน้ารวมของขั้น (มือถือไม่มีหัวการ์ดซ้ำ · ผู้ใช้ 2026-12-16)
        'รับคำสั่งแพทย์' => 'assets/images/er_hero_nurse_act.png',
        // ตรวจร่างกาย: ภาพวาดแพทย์ตรวจ (_ExamHero ตัวเดียวกับการ์ด PE แท็บเล็ต) ไม่ใช่ไฟล์ภาพ
        'ตรวจร่างกาย' => 'exam',
        'สังเกตอาการ' => 'assets/images/er_obs_bed.png',
        // คัดกรอง (มือถือ): ภาพตามหน้า · คลิปบอร์ดอาการ (หน้าแรกและสรุป) · ใบหน้า · เตียงเข็นด่วน
        'คัดกรอง' when _ptPhone => switch (_admPage) {
            1 => 'assets/images/er_face3d_3.png',
            2 => 'assets/images/er_ov_emergent_fig.png',
            _ => 'cc',
          },
        // ซักประวัติ: ภาพคลิปบอร์ดอาการสำคัญ (ชุดเดียวกับหน้าอาการสำคัญและ HPI) · ภาพถุงมือหัตถการไม่ตรงเรื่อง
        // (ผู้ใช้ 2026-12-17 "รูปประกอบไม่ใช่อันนี้")
        'ซักประวัติ' => 'cc',
        // สั่งการรักษา: ภาพใบ Standing Order (ชุดเดียวกับการ์ดแท็บเล็ต) แทนป้ายแขวน (ผู้ใช้ 2026-12-15 "mobile principle")
        'สั่งการรักษา' => 'assets/images/er_hero_standing_order.png',
        // จำหน่าย (มือถือ): ภาพของการ์ดในหน้านั้น เตียง = สภาพผู้ป่วย · ปฏิทิน = วันเวลาออก
        'ออกจาก ER' || 'จำหน่าย' when _ptPhone => _formAt == 1
            ? 'assets/images/er_os_calendar.png'
            : 'assets/images/er_obs_bed.png',
        _ => null,
      };

  /// มือถือ: แผงแสดงฟอร์มอุบัติเหตุอยู่ (ช่อง _accPane ใช้ร่วมกับใบรับรอง/วาดภาพ/อาการ)
  bool get _accPhoneOn =>
      _ptPhone &&
      _accPane != null &&
      !_mcPaneOn &&
      !_csPaneOn &&
      !_symPaneOn &&
      !_drawPaneOn;

  /// มือถือ ซักประวัติ (พยาบาล) หน้ากรอก/หน้าสรุป: hero + จุดบอกหน้าตามหัวข้อของซักประวัติ
  bool get _hxPhoneOn =>
      _ptPhone &&
      _wfReady &&
      _hxPhoneMeta.isNotEmpty &&
      (_uiIdx == 1 || _uiIdx == 2) &&
      _speechStep < _steps.length &&
      _steps[_speechStep].$2 == 'ซักประวัติ';

  /// stepper หน้าของขั้นใน hero (ผู้ใช้ 2026-12-10 "add stepper"): ชุดเดียวกับในแคปซูลย่อ (_wfStepperMeta)
  /// วงเลข + เส้นเชื่อม · หน้านี้/กรอกแล้ว = กรมท่า · หน้านี้มีวงฟ้าอ่อนรอบ · ท้ายสุด = หน้าสรุป · แตะ = ไปหน้านั้น
  Widget _ptWfStepper() {
    // ซักประวัติ (พยาบาล): จุด = หน้าหัวข้อ 3 หน้า + หน้าสรุป
    if (_hxPhoneOn) {
      final meta = [
        ..._hxPhoneMeta,
        ('สรุปก่อนบันทึก', _hxPhoneMeta.every((x) => x.$2)),
      ];
      final now = _uiIdx == 2
          ? meta.length - 1
          : _hxPage.clamp(0, _hxPhoneMeta.length - 1);
      return _ptStepDots(meta, now, (k) {
        if (k >= _hxPhoneMeta.length) return;
        setState(() {
          _uiIdx = 1;
          _hxPage = k;
        });
      });
    }
    // คัดกรอง (พยาบาล): จุด = 3 หน้า + หน้าสรุป
    if (_admPhoneOn) {
      return _ptStepDots(_admPhoneMeta, _admPage.clamp(0, 3),
          (k) => setState(() => _admPage = k));
    }
    // สังเกตอาการ (พยาบาล): จุดตามหน้าของ flow ตัวเอง (รับเข้า กิจกรรม สรุป) แทนหน้าของ _uiSeq
    if (_obsPhoneDots case (final meta, final now)) {
      return _ptStepDots(meta, now, (k) => _obsDotGo?.call(k));
    }
    final seq = _wfReady ? _uiSeq : const <ErUiBlock>[];
    final shown =
        seq.isEmpty ? const <(int, (String, bool))>[] : _wfStepperMeta(seq);
    if (shown.length < 2) return const SizedBox.shrink();
    final cur = _pageAt(seq);
    final now = math.max(0, shown.indexWhere((x) => x.$1 == cur));
    return _ptStepDots(
        [for (final x in shown) x.$2], now, (k) => _pageGo(seq, shown[k].$1));
  }

  /// จุดบอกหน้าของขั้น: [meta] = (ชื่อหน้า, กรอกครบ) · [now] = หน้าที่อยู่ · [go] = ไปหน้านั้น
  Widget _ptStepDots(
      List<(String, bool)> meta, int now, void Function(int) go) {
    if (meta.length < 2) return const SizedBox.shrink();
    // สถานะในแคปซูล (ผู้ใช้ 2026-12-10): กรอกครบ = จุดขาว · ยังขาด = จุดส้ม · กำลังกรอก = จุดขาวที่ปลาย
    // แคปซูลสีเดียวทั้งแท่ง สีบอกสถานะรวมของหน้าที่ผ่านมา (ผู้ใช้ 2026-12-10):
    // มีหน้าที่ผ่านแล้วยังขาด = ส้ม · ทุกหน้าถึงตอนนี้กรอกครบ = เขียว · กำลังกรอก = กรมท่า
    return _ptDots(
      n: meta.length,
      now: now.clamp(0, meta.length - 1),
      fill: (here) =>
          [for (var k = 0; k < here; k++) meta[k].$2].contains(false)
              ? const Color(0xFFF29900)
              : [for (var k = 0; k <= here; k++) meta[k].$2].every((x) => x)
                  ? _green
                  : _blue,
      miss: (k) => !meta[k].$2,
      tip: (k, here) => k == here
          ? 'กำลังกรอก'
          : meta[k].$2
              ? 'กรอกครบ'
              : k < here
                  ? 'ยังขาด'
                  : 'ยังไม่ได้กรอก',
      onTap: (k) {
        HapticFeedback.selectionClick();
        go(k);
      },
    );
  }

  /// จุดบอกหน้าแบบ onboarding dots (มือถือ ผู้ใช้ 2026-12-10 ภาพอ้างอิง): แคปซูลยืดจากหน้าแรกถึงหน้าที่อยู่
  /// (ปลายแคปซูล = หน้าที่อยู่ จุดขาวกลาง) · หน้าที่ยังไม่ถึง = จุดเทานอกแคปซูล · แตะจุด = ไปหน้านั้น
  /// [miss] = หน้าที่ผ่านแล้วยังขาด (จุดใหญ่ขึ้น) · ใช้ร่วม: stepper ของ workflow · flow บันทึกส่งต่อ (F9)
  Widget _ptDots({
    required int n,
    required int now,
    required Color Function(int here) fill,
    required String Function(int k, int here) tip,
    required void Function(int k) onTap,
    bool Function(int k)? miss,
  }) {
    const gap = 20.0, h = 20.0;
    // เปลี่ยนหน้า = เฟรมหนัก (ตัวเลื่อนสร้างใหม่ทั้งหน้า) ถ้าเริ่มยืดในเฟรมนั้น แคปซูลกระโดดถึงปลายเลย
    // จึงเลื่อนค่าหน้าที่อยู่ไปเฟรมถัดไป ให้ยืดครบทั้ง 260ms (ผู้ใช้ 2026-12-16 "ไม่มี motion smooth expand แล้ว")
    return _PtNextFrame(
        value: now,
        builder: (here) => SizedBox(
              width: (n - 1) * gap + h,
              height: 28.0,
              child: Stack(alignment: Alignment.centerLeft, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  width: here * gap + h,
                  height: h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100.0),
                    color: fill(here),
                  ),
                ),
                for (var k = 0; k < n; k++)
                  Positioned(
                    left: k * gap + h / 2 - 14.0,
                    top: 0.0,
                    width: 28.0,
                    height: 28.0,
                    child: Tooltip(
                      message: tip(k, here),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(k),
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            width: k > here
                                ? 7.0
                                : (k < here && (miss?.call(k) ?? false)
                                    ? 7.0
                                    : 5.5),
                            height: k > here
                                ? 7.0
                                : (k < here && (miss?.call(k) ?? false)
                                    ? 7.0
                                    : 5.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: k > here
                                  ? const Color(0xFFCDD2DA)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
            ));
  }

  /// หน้าว่างของขั้นกรอกบนมือถือ (กลาง ใช้ได้ทุกเมนู): ภาพนำการ์ดโครง (ไอคอนขั้น) · หัวข้อ · คำอธิบาย
  /// · ปุ่มหลักกรมท่าเต็มกว้าง · ปุ่มรองแคปซูลขาว (กี่ปุ่มก็ได้)
  /// (ผู้ใช้ 2026-12-14 "หน้าแบบนี้ยังไม่เลิศ ไม่ creative และต้องการให้มันเป็นกลางสามารถไปใช้ได้กับเมนูอื่น")
  Widget _ptEmptyStep({
    required String title,
    required String sub,
    // null = ไม่มีปุ่มหลัก (เช่น ผู้ที่ไม่มีสิทธิ์บันทึกในหน้าผู้ป่วย)
    required (IconData, String, VoidCallback)? primary,
    List<(IconData, String, VoidCallback)> more = const [],
    // ไอคอนของขั้นนี้แทนขั้นที่เปิดอยู่ (ใช้ในหน้าผู้ป่วยนอก workflow)
    String? step,
    // ไอคอนเฉพาะ (เมนูที่ไม่ใช่ขั้น เช่น อุบัติเหตุ)
    IconData? icon,
  }) {
    final label = step ?? _steps[_speechStep].$2;
    final sol = icon != null ? null : _solarSteps[label];
    final glyph = icon != null
        ? Icon(icon, size: 24.0, color: _blue)
        : sol != null
            ? _SolarIcon(label,
                size: 24.0, stroke: 1.5, color: _blue, grow: 0.5, paths: sol.$1)
            : Icon(_steps[_speechStep].$1, size: 24.0, color: _blue);
    Widget pill((IconData, String, VoidCallback) a) => _Press(
          radius: 100.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: a.$3,
            child: Container(
              height: 40.0,
              padding: const EdgeInsets.symmetric(horizontal: 14.0),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(100.0),
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(a.$1, size: 18.0, color: _blue),
                const SizedBox(width: 6.0),
                Text(a.$2, style: _t(14.0, color: _inkTitle)),
              ]),
            ),
          ),
        );
    // ภาพนำ = การ์ดโครงซ้อนเอียงกลางด้านบน (ลองการ์ดมุมซ้าย/ขวาแล้ว ผู้ใช้ 2026-12-14 "ยกเลิก เอาแบบแรก")
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 8.0),
      _PtEmptyArt(glyph: glyph),
      const SizedBox(height: 16.0),
      Text(title,
          textAlign: TextAlign.center, style: _t(18.0, color: _inkTitle)),
      const SizedBox(height: 4.0),
      Text(sub, textAlign: TextAlign.center, style: _t(14.0, color: _ink3)),
      if (primary != null) ...[
        const SizedBox(height: 20.0),
        _Press(
          radius: 100.0,
          child: Material(
            color: _blue,
            borderRadius: BorderRadius.circular(100.0),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: primary.$3,
              child: SizedBox(
                height: 48.0,
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(primary.$1, size: 20.0, color: Colors.white),
                  const SizedBox(width: 6.0),
                  Text(primary.$2, style: _t(15.0, color: Colors.white)),
                ]),
              ),
            ),
          ),
        ),
      ],
      if (more.isNotEmpty) ...[
        const SizedBox(height: 12.0),
        Center(
          child: Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.center,
              children: [for (final a in more) pill(a)]),
        ),
      ],
    ]);
  }

  /// ชื่อ + คำบรรยายบน hero ตามหน้าที่อยู่ (ผู้ใช้ 2026-12-10 "title hero ให้เปลี่ยนไปตาม step")
  /// หน้าสรุป = "สรุปก่อนบันทึก" · ขั้นที่มีหลายหน้า = ชื่อหน้านั้น · หน้าเดียว = ชื่อขั้น
  (String, String) _ptWfHeroText(String label) {
    const fill = 'กรุณากรอกข้อมูลให้ครบถ้วนถูกต้อง';
    // ฟอร์มอุบัติเหตุ (มือถือ): ชื่อหน้าของฟอร์ม (ผู้ใช้ 2026-12-17 "mobile")
    // ฟอร์มใบรับรองแพทย์ (มือถือ) ใช้ hero ชุดเดียวกัน (ผู้ใช้ 2026-12-18 "now do mobile")
    if (_accPhoneOn || (_ptPhone && _ptMcOn)) {
      if (_accPhoneHero.value case final h?) return (h.$1, h.$2);
    }
    // เมนูย่อยวาดภาพของขั้นตรวจร่างกาย (แท็บ "วาดภาพ") = ชื่อเมนูย่อย
    if (_drawPaneOn && _isPeStep(_speechStep)) return ('วาดภาพ', fill);
    // ซักประวัติ (พยาบาล): หน้าละหัวข้อ = ชื่อหัวข้อบน hero (ผู้ใช้ 2026-12-17 "mobile")
    if (_hxPhoneOn && _uiIdx == 1) {
      final i = _hxPage.clamp(0, _hxPhoneMeta.length - 1);
      final name = _hxPhoneMeta[i].$1;
      // คำบรรยาย = คำอธิบายของการ์ดในหน้านั้น (หัวการ์ดเอาออกบนมือถือ)
      return (
        name,
        switch (name) {
          'อาการสำคัญ' when erCaseOf(_caseP().hn).cc.trim().isNotEmpty =>
            'ทบทวนอาการจากจุดส่งตรวจ',
          'สัญญาณชีพ' => 'แตะรายการเพื่อหมุนเลือกค่า',
          'แพ้ยา บุหรี่ สุรา' => 'ต้องเลือกให้ครบก่อนบันทึก',
          _ => fill,
        }
      );
    }
    // คัดกรอง (พยาบาล): ชื่อหน้า + คำอธิบายคงที่ของหน้า
    if (_admPhoneOn) {
      final i = _admPage.clamp(0, 3);
      return (
        _admPhoneMeta[i].$1,
        const [
          'ประเภทผู้ป่วยและอาการที่มา',
          'GCS รูม่านตา และความปวด',
          'ประเมิน ESI ตามลำดับ',
          'แตะรายการเพื่อแก้',
        ][i]
      );
    }
    // สังเกตอาการ (พยาบาล): flow ของตัวเอง = ชื่อหน้าตามช่วงของ flow (ไม่ใช่หน้าของ _uiSeq)
    if (_obsPhoneHero case final h?) return h;
    final seq = _wfReady ? _uiSeq : const <ErUiBlock>[];
    if (seq.isEmpty || _uiIdx < 0 || _uiIdx >= seq.length) {
      return (_stepShown(label), fill);
    }
    final b = seq[_uiIdx];
    // รับคำสั่งแพทย์ หน้าเลือกแฟ้ม: คำบรรยาย = สิ่งที่ทำในหน้า (แทนหัวการ์ดที่เอาออกบนมือถือ)
    if (label == 'รับคำสั่งแพทย์' && _ptPhone && _recvSec == null) {
      return (label, 'เลือกแฟ้มที่จะรับคำสั่ง');
    }
    // ซักประวัติ หน้าสรุป (มือถือ): แถวแตะแก้ไม่ได้ = บอกให้ย้อนกลับไปแก้ (ข้อความเดิมของหัวหน้าสรุป)
    if (_hxPhoneOn && _uiIdx == 2) {
      // บรรทัดเดียว (ยาวกว่านี้ตัดสองบรรทัดเพราะภาพประกอบ)
      return ('สรุปก่อนบันทึก', 'กดย้อนกลับเพื่อแก้ไข');
    }
    if (b.type == ErUiType.nextStep && b.data['review'] == true) {
      // สั่งการรักษา: นับรายการคำสั่งที่ยังไม่ระบุ (ไม่ใช่ช่องของฟอร์ม) คำเดียวกับหน้าสรุปคำสั่ง
      if (_steps[_speechStep].$2 == 'สั่งการรักษา') {
        return ('สรุปก่อนบันทึก', _soReviewSub(short: true));
      }
      final missing = [
        for (final l in _stepLabels(_speechStep))
          if (!_fieldDone(_speechStep, l)) l
      ];
      return (
        'สรุปก่อนบันทึก',
        missing.isEmpty
            // มือถือ: บรรทัดเดียว (คำเดียวกับหน้าสรุป Observe) ยาวกว่านี้ตัดบรรทัดเพราะภาพ
            ? (_ptPhone
                ? 'แตะรายการเพื่อแก้'
                : 'ตรวจทานข้อมูล${_stepShown(label)} แตะรายการเพื่อแก้')
            : 'ยังขาด ${missing.length} ช่อง แตะรายการเพื่อกรอก'
      );
    }
    final shown = _wfStepperMeta(seq);
    final forms = shown.length - 1;
    final cur = _pageAt(seq);
    final here = shown.indexWhere((x) => x.$1 == cur);
    if (forms > 1 && here >= 0) {
      final name = shown[here].$2.$1;
      // มือถือ หน้าแฟ้มคำสั่ง: คำบรรยาย = สิ่งที่ต้องทำในหน้านี้ (แทนหัวแฟ้มซ้ำใต้ hero
      // ผู้ใช้ 2026-12-16 "title มันซ้ำซ้อน") · คำเดียวกับหัวแฟ้มบน tablet (_soFolderPage)
      final sub = !_ptPhone
          ? fill
          : switch (name) {
              'One Day' => 'เลือกรายการที่ทำครั้งเดียววันนี้',
              'Continuation' => 'เลือกรายการที่ทำซ้ำตามรอบ',
              'สภาพผู้ป่วย' => _formAllSub(_dispLabel),
              'วันเวลาออก' => _formAllSub(_outTimeLabel),
              _ => fill,
            };
      return (name, sub);
    }
    return (_stepShown(label), fill);
  }

  /// t = 0 กางสุด → 1 หุบเป็นแถบบน (sliver ของหน้ากรอก · ผู้ใช้ 2026-12-14 "ทำไม scroll แล้วไม่ sliver header")
  Widget _ptWfHero(double top, String title, VoidCallback toggle,
      {double t = 0.0}) {
    final label = _steps[_speechStep].$2;
    final sol = _solarSteps[label];
    // เข้าขั้นแล้ว (พ้นหน้าแนะนำ) = hero เปลี่ยนจากป้ายเป็นภาพของการ์ดฟอร์ม + ชื่อขั้น
    // (ผู้ใช้ 2026-12-10 "เวลาเข้า step ให้เปลี่ยน Hero ตามรูปการ์ด")
    // ฟอร์มอุบัติเหตุ (มือถือ): ภาพของหน้าในฟอร์ม ไม่ใช่ป้ายของขั้นที่เปิดค้าง
    // ฟอร์มยังไม่ตั้งค่า (เฟรมแรก) = ภาพตั้งต้น ความสูงต้องเท่า heroMax ของแผงเสมอ
    final accOn = _accPhoneOn || (_ptPhone && _ptMcOn);
    final acc = accOn ? _accPhoneHero.value : null;
    final art = accOn
        ? (acc?.$3 ?? 'assets/images/er_mci_card_fig.png')
        : _ptWfOnIntro
            ? null
            : _ptWfArt(label);
    // หน้าย่อยซ้อน (เพิ่ม/แก้รายการ): hero หุบเป็นแถบบน ปุ่มกลับ + ชื่อหน้าย่อย ไม่มีภาพ
    final nest = accOn || _ptWfOnIntro ? null : _wfNestedNav();
    Widget roundBtn(IconData ic, VoidCallback onTap) => _Press(
          radius: 100.0,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 44.0,
              height: 44.0,
              decoration: BoxDecoration(
                color: _panel,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              ),
              child: Icon(ic, size: 22.0, color: _inkTitle),
            ),
          ),
        );
    // ปุ่มโหมดย่อ (compact): มีทุกหน้าของ workflow รวมหน้าย่อยซ้อน
    Widget miniBtn() => ValueListenableBuilder<bool>(
          valueListenable: _ptWfMini,
          builder: (context, mini, _) => Tooltip(
            message: mini ? 'กรอกต่อ' : 'ย่อหน้าต่างนี้',
            child: _Press(
              radius: 100.0,
              child: GestureDetector(
                onTap: toggle,
                child: Container(
                  width: 44.0,
                  height: 44.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _panel,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                  ),
                  child: const SizedBox.square(
                      dimension: 22.0,
                      child: CustomPaint(painter: _PtPipMobileIcon(_inkTitle))),
                ),
              ),
            ),
          ),
        );
    final barTop = top + 8.0;
    // มือถือ: hero สีแบรนด์ ตัวอักษรขาว ไม่มีเส้นล่าง · แท็บเล็ต: โทนอ่อน + เส้นล่าง
    final heroBg = _ptPhone ? _phHero : _panelSoft;
    // ปุ่มบน hero: มือถือ = ขาวโปร่ง
    Widget glass(Widget w) => _ptPhone ? _ptHeroGlass(w) : w;
    final heroInk = _ptPhone ? Colors.white : _inkTitle;
    final heroInk2 = _ptPhone ? Colors.white.withValues(alpha: 0.85) : _ink3;
    final heroEdge =
        _ptPhone ? null : const Border(bottom: BorderSide(color: _line));
    // ป้ายอยู่ใต้แถวปุ่ม: แผ่นป้ายเริ่มที่ barTop + 56 · สลิงยาวขึ้นไปถึงขอบบนจอ
    final cable = barTop + 56.0;
    // ภาพการ์ด = hero แบบหน้าย่อย (ภาพใหญ่ขวาล่าง อยู่หลังแถวปุ่ม · ชื่อใหญ่ซ้ายล่าง) สูงเท่า hero หน้าย่อย
    if (nest != null) {
      return Container(
        // สีเดียวกับแถบหัวหน้าย่อยผลแล็บรายใบ: พื้น _panelSoft + เส้นล่าง
        height: barTop + 44.0 + 8.0,
        decoration: BoxDecoration(color: heroBg, border: heroEdge),
        padding: EdgeInsets.fromLTRB(16.0, barTop, 16.0, 8.0),
        child: Row(children: [
          glass(roundBtn(Icons.arrow_back_rounded, () {
            HapticFeedback.selectionClick();
            nest.$2();
            setState(() {});
          })),
          const SizedBox(width: 12.0),
          Expanded(
            child: Text(nest.$1,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(17.0, color: heroInk)),
          ),
          const SizedBox(width: 12.0),
          glass(miniBtn()),
        ]),
      );
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      height: art == null ? cable + 50.0 + 20.0 : barTop + 44.0 + 92.0,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(color: heroBg, border: heroEdge),
      child: Stack(clipBehavior: Clip.none, children: [
        if (art == null)
          Positioned(
            right: -4.0,
            bottom: -30.0,
            child: IgnorePointer(
              child: sol != null
                  ? _SolarIcon('',
                      size: 112.0,
                      color: _ptPhone
                          ? Colors.white.withValues(alpha: 0.14)
                          : _blue.withValues(alpha: 0.1),
                      paths: sol.$2)
                  : Icon(_steps[_speechStep].$1,
                      size: 112.0,
                      color: _ptPhone
                          ? Colors.white.withValues(alpha: 0.14)
                          : _blue.withValues(alpha: 0.1)),
            ),
          ),
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            child: art == null
                ? Stack(key: const ValueKey('wf-hero-sign'), children: [
                    Positioned(
                      left: 16.0,
                      top: 0.0,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _ptStepSheet,
                        child: _ptMcOn
                            ? _ptMcSign(300.0, cable: cable, consult: _csPaneOn)
                            : _ptSignFor(_speechStep, 300.0, cable: cable),
                      ),
                    ),
                  ])
                : Stack(key: ValueKey('wf-hero-$art'), children: [
                    // ภาพการ์ดชิดขวาล่างของ hero
                    Positioned(
                      right: -20.0,
                      bottom: -22.0,
                      width: 170.0,
                      height: 136.0,
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: (1.0 - t * 1.4).clamp(0.0, 1.0),
                          child: art == 'exam'
                              ? const _ExamHero()
                              // อาการสำคัญ: ภาพคลิปบอร์ดชุดเดียวกับหน้าอาการสำคัญและ HPI ในเมนูผู้ป่วย
                              : art == 'cc'
                                  ? Align(
                                      alignment: Alignment.bottomRight,
                                      child: Transform.flip(
                                          flipX: true,
                                          child: _CcArt(paths: _ptCcArtPaper6)))
                                  : Padding(
                                      // ปฏิทินเป็นภาพทรงสูง: ย่อลงไม่ให้ห่วงชนปุ่มย่อมุมขวาบน
                                      padding: EdgeInsets.only(
                                          top:
                                              art.endsWith('er_os_calendar.png')
                                                  ? 36.0
                                                  : 0.0),
                                      child: Image.asset(art,
                                          fit: BoxFit.contain,
                                          alignment: Alignment.bottomRight,
                                          filterQuality: FilterQuality.medium),
                                    ),
                        ),
                      ),
                    ),
                    // ชื่อขั้นเป็นหัวเรื่องธรรมดา ไม่มีลูกศร ⌄ แบบปุ่มเลือก (ผู้ใช้ 2026-12-10)
                    // ชื่อขั้นกลางแนวตั้งในช่วงใต้แถวปุ่มถึงขอบล่าง hero (ผู้ใช้ "alignment แปลก")
                    // ความสูงคงที่ (ไม่บีบตามหัวที่หุบ): หุบแล้วถูกตัดขอบล่าง + จางออก
                    Positioned(
                      left: 16.0,
                      right: 150.0,
                      top: barTop + 44.0,
                      height: 92.0,
                      child: Opacity(
                        opacity: (1.0 - t * 1.8).clamp(0.0, 1.0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          // ชื่อขั้น + คำบรรยาย (ผู้ใช้ 2026-12-10)
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // บรรทัดเดียว ชื่อยาว (เช่น "บันทึกการตรวจแบบละเอียด") ย่อขนาดให้พอดี
                                // ไม่ขึ้น 2 บรรทัดจนคำบรรยายชิดขอบล่าง (ผู้ใช้ 2026-12-14 "title hero")
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(_ptWfHeroText(label).$1,
                                      maxLines: 1,
                                      style: _t(26.0,
                                              color: heroInk,
                                              weight: FontWeight.w700)
                                          .copyWith(height: 1.2)),
                                ),
                                const SizedBox(height: 4.0),
                                Text(_ptWfHeroText(label).$2,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(13.5, color: heroInk2)),
                              ]),
                        ),
                      ),
                    ),
                  ]),
          ),
        ),
        Positioned(
          left: 16.0,
          right: 16.0,
          top: barTop,
          height: 44.0,
          child: Row(children: [
            glass(roundBtn(Icons.close_rounded, _closeSpeech)),
            // หุบแล้ว: ชื่อขั้น/หน้าขึ้นในแถบบน (จางเข้าช่วงท้ายของการหุบ)
            const SizedBox(width: 12.0),
            Expanded(
              child: Opacity(
                opacity: ((t - 0.55) / 0.45).clamp(0.0, 1.0),
                child: Text(_ptWfHeroText(label).$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(17.0, color: heroInk)),
              ),
            ),
            const SizedBox(width: 12.0),
            // ย่อ = ไปดูหน้าอื่นระหว่างกรอก (แคปซูลลอย) · ขยาย = กลับมากรอกต่อ
            // ปุ่มไอคอนอย่างเดียว วงเดียวกับปุ่มปิด (ผู้ใช้ 2026-12-10 "เอา text ออก") · ชื่อปุ่มอยู่ใน tooltip
            glass(miniBtn()),
          ]),
        ),
      ]),
    );
  }

  Widget _ptWorkflowPage(double top, double inset) {
    if (!_wfReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _wfMakeReady());
    }
    final title = _accPane != null
        ? (_csPaneOn
            ? 'Consult'
            : _mcPaneOn
                ? 'ใบรับรองแพทย์'
                : _symPaneOn
                    ? 'รายละเอียดอาการ'
                    : 'อุบัติเหตุ')
        : _stepShown(_steps[_speechStep].$2);
    void toggle() {
      HapticFeedback.selectionClick();
      _ptWfMini.value = !_ptWfMini.value;
      setState(() {});
    }

    // ความสูง hero (ตรงกับ _ptWfHero): หน้ากรอกที่มีภาพ = หุบได้ถึงแถบบน
    // หน้าแนะนำ (ป้ายแขวน) และหน้าย่อยซ้อน (แถบบนอยู่แล้ว) = คงที่
    final heroBar = top + 8.0 + 44.0 + 8.0;
    // ฟอร์มอุบัติเหตุ (มือถือ) = hero ภาพแบบหน้ากรอก หุบได้ ไม่ขึ้นกับหน้าของขั้นที่เปิดค้าง
    final accOn = _accPhoneOn || (_ptPhone && _ptMcOn);
    final heroOnIntro = _ptWfOnIntro && !accOn;
    final heroArt =
        accOn || (!heroOnIntro && _ptWfArt(_steps[_speechStep].$2) != null);
    final heroNest =
        !accOn && !heroOnIntro && _wfReady && _wfNestedNav() != null;
    final heroMax = heroNest
        ? heroBar
        : heroArt
            ? top + 8.0 + 44.0 + 92.0
            : top + 8.0 + 56.0 + 50.0 + 20.0;
    final heroMin = heroArt && !heroNest ? heroBar : heroMax;
    // ขั้นตรวจร่างกาย (พ้นหน้าแนะนำ หรืออยู่หน้าวาดภาพ) · ไม่ใช่หน้าย่อยซ้อน = มีแถบแท็บ PE/ROS · วาดภาพ
    final peTabs = _wfReady &&
        _isPeStep(_speechStep) &&
        (!heroOnIntro || _drawPaneOn) &&
        !heroNest;
    // เปลี่ยนหน้า (ขั้น/หน้าในขั้น/หน้าย่อย/รายการที่แก้) = เลื่อนกลับบนสุด hero กางใหม่
    // ตัวเลื่อนชั้นในของแต่ละหน้ามี key ของตัวเอง (สร้างใหม่ = เริ่มที่ 0 อยู่แล้ว)
    final sig = [
      _speechStep,
      _uiIdx,
      // จำหน่าย: ฟอร์มบล็อกเดียวหลายหน้า (หน้า SBAR ยาว) เปลี่ยนหน้า = เริ่มบนสุดเหมือนกัน
      if (_stepLabels(_speechStep).contains(_dispLabel)) _formAt,
      if (_admPhoneOn) _admPage,
      heroOnIntro,
      if (_wfReady) _wfNestedNav()?.$1,
      _procEdit,
      _accPane != null,
      _tplOn,
    ].join('|');
    // หน้าใหม่ (ตัวเลื่อนสร้างใหม่ อยู่บนสุด) = เงาชิปแถบค้างเริ่มปิด
    if (_ptPillSig != sig) {
      _ptPillSig = sig;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _ptPillShadow.value = false);
    }
    // sig = key ของตัวเลื่อน: เปลี่ยนหน้า = ตัวเลื่อนสร้างใหม่ (กลับบนสุด กาง hero) · ไม่ใช้ controller ร่วม
    // (controller ร่วมค้างกับตัวเลื่อนเก่า = จอแดง Null check ตอนหน้าใหม่สร้างรายการ)
    // หน้าเต็มจอ: ไม่มีมุมมน/ขีดจับ · หัวหน้าเว้นแถบสถานะ · ปุ่มซ้าย = ย้อนกลับ
    return AnnotatedRegion<SystemUiOverlayStyle>(
        // มือถือ: hero สีแบรนด์ = ไอคอนแถบสถานะขาว
        value:
            _ptPhone ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Material(
          color: _ptPhone ? _phBg : _panel,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // page structure แบบหน้าย่อยของมือถือ (ผู้ใช้ 2026-12-10 "page structure"):
            // hero กรมท่า = ปุ่มกลับ · ปุ่มย่อ · ชื่อขั้นใหญ่ (แตะ = เลือกขั้น) · ไอคอนขั้นจาง ๆ มุมขวาล่าง
            // hero หุบตามการเลื่อน (sliver pinned) · หน้าแนะนำ/หน้าย่อยซ้อน = ความสูงคงที่
            Expanded(
              // เงาใต้ชิปแถบค้าง = เฉพาะตอนค้างติดใต้แถบบน (hero หุบสุด = ตัวเลื่อนชั้นนอกสุดทาง)
              // (ผู้ใช้ 2026-12-15 "only when its in sticky state") · hero กาง = ไม่มีเงา
              child: Stack(children: [
                Positioned.fill(
                  child: NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
                          final m = n.metrics;
                          final on = m.maxScrollExtent > 0.5 &&
                              m.pixels >= m.maxScrollExtent - 0.5;
                          if (_ptPillShadow.value != on)
                            _ptPillShadow.value = on;
                        }
                        return false;
                      },
                      child: NestedScrollView(
                        key: ValueKey('pt-wf-nsv|$sig'),
                        headerSliverBuilder: (context, _) => [
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: _PtHeroDelegate(
                                heroMin,
                                heroMax,
                                // ฟอร์มอุบัติเหตุเปลี่ยนหน้า = hero เปลี่ยนชื่อ/ภาพตาม (ฟอร์มสร้างใหม่แยกจากแผง)
                                (t) => ValueListenableBuilder(
                                    valueListenable: _accPhoneHero,
                                    builder: (_, __, ___) => _ptWfHero(
                                        top, title, toggle,
                                        t: heroMax > heroMin ? t : 0.0))),
                          ),
                          // ขั้นตรวจร่างกาย: เมนูย่อยซ้อนแบบรางแท็บเล็ต (PE/ROS · วาดภาพ) เป็นแถบแท็บใต้ hero
                          // (ผู้ใช้ 2026-12-14 "ใน tablet ... มีเมนูที่ nested ย่อยไปอีกในเมนูตรวจร่างกาย")
                          // ขั้นคำวินิจฉัย: แถบปุ่ม เพิ่ม / เทมเพลต / Re-Diag ค้างใต้แถบหัว (ผู้ใช้ 2026-12-15)
                          if (peTabs)
                            SliverPersistentHeader(
                              pinned: true,
                              delegate: _PtWfTabsDelegate(
                                child: Row(children: [
                                  for (final (k, (lb, on, tap)) in [
                                    (
                                      'PE/ROS',
                                      !_drawPaneOn,
                                      () {
                                        HapticFeedback.selectionClick();
                                        _accPaneDrop();
                                        setState(() {});
                                      }
                                    ),
                                    (
                                      'วาดภาพ',
                                      _drawPaneOn,
                                      () {
                                        HapticFeedback.selectionClick();
                                        _openDrawPane();
                                      }
                                    ),
                                  ].indexed)
                                    Expanded(
                                      key: ValueKey('pe-tab-$k'),
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: on ? null : tap,
                                        // แบบแถบแท็บ CC/HPI: ชื่อ 15 · เลือก = เข้ม · เส้นใต้กรมท่า 2.5 เต็มช่อง
                                        child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              Text(lb,
                                                  style: _t(15.0,
                                                      color: on
                                                          ? _inkTitle
                                                          : _ink3,
                                                      weight: on
                                                          ? FontWeight.w700
                                                          : FontWeight.w500)),
                                              const SizedBox(height: 12.0),
                                              AnimatedContainer(
                                                duration: const Duration(
                                                    milliseconds: 200),
                                                height: 2.5,
                                                color: on
                                                    ? _blue
                                                    : Colors.transparent,
                                              ),
                                            ]),
                                      ),
                                    ),
                                ]),
                              ),
                            ),
                          // สั่งการรักษา หน้าแฟ้ม One Day / Continuation: แถบแท็บ 5 ประเภทใต้ hero
                          // (ผู้ใช้ 2026-12-16 "แบ่งเป็น 5 tab bar") · แฟ้มว่าง = ไม่มีแถบ
                          if (!heroOnIntro && !heroNest)
                            if (_soCatTabsFolder case final f?)
                              SliverPersistentHeader(
                                pinned: true,
                                delegate:
                                    _PtWfTabsDelegate(child: _soCatTabBar(f)),
                              ),
                          // ตรวจร่างกาย: แถบปุ่มอยู่ใต้แถบแท็บ PE/ROS (ผู้ใช้ 2026-12-15)
                          // หัตถการ: ปุ่มเพิ่ม/เลือกเทมเพลตค้างบนแบบเดียวกัน (ผู้ใช้ 2026-12-15 "เอาไว้ด้านบน sticky")
                          if (!heroOnIntro && !heroNest)
                            if (_ptStickyPills case final pills?)
                              SliverPersistentHeader(
                                pinned: true,
                                delegate: _DxStickyBar(
                                    child: ValueListenableBuilder<bool>(
                                        valueListenable: _ptPillShadow,
                                        builder: (_, on, __) =>
                                            _phPillRow(pills, shadow: on))),
                              ),
                        ],
                        // เว้นแถบ home ให้ปุ่ม footer ของฟอร์ม (ลอยทับเนื้อหา)
                        body: Padding(
                          padding: EdgeInsets.only(bottom: inset),
                          child: MediaQuery.removePadding(
                            context: context,
                            removeTop: true,
                            removeBottom: true,
                            child: !_wfReady
                                ? const SizedBox.expand()
                                : Stack(children: [
                                    Positioned.fill(
                                      child: IgnorePointer(
                                          child: SizedBox(key: _wfPanelKey)),
                                    ),
                                    Positioned.fill(
                                        child: _accPane != null
                                            ? (_csPaneOn
                                                ? KeyedSubtree(
                                                    key: _accPane!.key,
                                                    child: _csBody())
                                                : _mcPaneOn
                                                    ? KeyedSubtree(
                                                        key: _accPane!.key,
                                                        child: _mcTabBody(
                                                            edit: true))
                                                    : _accPane!)
                                            : (_tplOn
                                                ? _tplBody()
                                                : _clyGuideBody())),
                                  ]),
                          ),
                        ),
                      )),
                ),
                // stepper จุดเหนือปุ่มล่าง (ผู้ใช้ 2026-12-10 ภาพอ้างอิง onboarding dots)
                // หน้าย่อยซ้อน (เพิ่ม/แก้รายการ เช่น Diagnosis Text) ไม่ใช่หน้าของขั้น = ไม่มีจุดบอกหน้า
                // (ผู้ใช้ 2026-12-15 "stepper สามจุดล่างมาได้ไง")
                // อยู่นอกตัวเลื่อน: ตัวเลื่อนมี key ตามหน้า (สร้างใหม่ทุกหน้า) ถ้าอยู่ข้างในแคปซูลจะไม่ยืดนุ่ม
                // (ผู้ใช้ 2026-12-16 "ทำไมตอนกดถัดไปมันไม่มี motion smooth expand แล้วล่ะ")
                if (_wfReady &&
                    _accPane == null &&
                    !_tplOn &&
                    _wfNestedNav() == null)
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    bottom: inset + _wfFootH - 6.0,
                    child: Center(child: _ptWfStepper()),
                  ),
              ]),
            ),
          ]),
        ));
  }

  bool get _portrait => MediaQuery.sizeOf(context).width < _ptBreak;

  /// ภาพรวมแนวตั้ง: แท็บ "สถิติ" เปิดอยู่ (แนวนอนไม่มีแท็บนี้)
  bool get _ptStatsOn => _portrait && _ptStatsTab;

  /// มือถือ (กว้าง < 600): ย่อชิ้นบนแถบบนให้ชื่อหน้าไม่ถูกตัด
  /// แท็บเล็ตแนวตั้ง: หน้ารายละเอียดผู้ป่วยใช้โครงมือถือด้วย (ผู้ใช้ 2026-12-11 "หน้ารายละเอียดก็ใช้เหมือน mobile")
  bool get _ptPhone {
    return MediaQuery.sizeOf(context).width < 600.0 ||
        (_portrait && _detail && _open != null);
  }

  /// ความสูงหัว story ภาพรวม: มือถือ (ฉากขวาซ่อน เนื้อหาชิดบน) = 270 (คำอธิบาย 2 บรรทัด + แถวการ์ดเต็มจอพร้อมเงา) · อื่น ๆ = 296 ตามเดิม
  /// แนวตั้ง: + การ์ดเมนูใต้ hero ([_ptMenuH]) หุบไปพร้อม hero
  /// มือถือ 210 (ไทล์ย่อ + วง 124 ผู้ใช้ 2026-12-03 "compact view") · อื่น ๆ = 296
  // มือถือ 187: เนื้อหาเริ่มบน 0 (ตัวบอกรอบอยู่ใต้ชื่อหน้าแล้ว) + ข้อความถึงไทล์ +2 (ผู้ใช้ 2026-12-03 gap y)
  // มือถือ +4 = ระยะหัวข้อความที่เพิ่ม (ผู้ใช้ 2026-12-04 "ดูแออัด")
  // มือถือ +18 = บรรทัด HN ใต้ชื่อ · + _ovDotsH = แถวตัวบอกรอบกลางล่าง (ผู้ใช้ 2026-12-11)
  double get _ovHeroH =>
      (_ptPhone ? 191.0 + 18.0 : 296.0) + _ovDotsH + _ptMenuH;

  /// แถวตัวบอกรอบ hero ใต้แถวการ์ด (มือถือ) · อื่น ๆ ไม่มี
  double get _ovDotsH => _ptPhone ? 20.0 : 0.0;

  /// เมนูลัดใต้ hero แทน FAB (ผู้ใช้ 2026-12-03 Figma wireframe node 1408:54)
  /// หัว 36 + แถวปุ่มวง 48 + ชื่อ (กาง) · หุบ = เหลือหัว · แนวนอน = 0
  // จังหวะแนวตั้ง 16 (ผู้ใช้ 2026-12-03 "check gap y padding consistency"):
  // ไทล์ hero → ชื่อเมนูลัด 16 · ชื่อ → ยอดไอคอนลอย 16 · การ์ดเมนู → แท็บ 16
  // หัว 24 + ช่องไอคอนลอย 29 + แผ่นแฟ้ม 74 + ล่าง 12 (แท็บเว้นบนเองอีก 4)
  double get _ptMenuH => _portrait ? 36.0 + 103.0 * _ptMenuK : 0.0;

  /// หน้าหลักแนวตั้ง (ไม่ใช่หน้าผู้ป่วย/ลงทะเบียน/สแกนหน้า) ต่อขึ้นถึงขอบบนจอได้
  /// ใช้คู่กับ SafeArea(top: !_ptEdge) ใน er_flow_home_widget.dart (รออนุญาตแก้ไฟล์นั้น)
  bool get _ptEdge =>
      _portrait &&
      // มือถือ: หน้ารายละเอียดผู้ป่วยก็เต็มจอ (แถบบนเว้นแถบสถานะเอง)
      (_ptPhone || !(_detail && _open != null)) &&
      // มือถือ: หน้ารับผู้ป่วยวาดหลังแถบสถานะเอง (หัวขาวต้องถึงขอบบนจอ)
      (!_regOpen || (_ptPhone && _regQuick)) &&
      !_faceOpen;

  /// ระยะแถบสถานะที่แถบบนต้องเว้นเอง: SafeArea ด้านบนปิดอยู่ = padding จริง · เปิด = 0
  double get _ptBarTop => MediaQuery.paddingOf(context).top;

  /// ชื่อหน้าตามเมนูที่เลือก (คำเดียวกับรางซ้าย/แผง)
  String get _ptTitle => _open == null
      ? (_kpiOpen ? 'ตัวชี้วัด' : 'ภาพรวมห้องฉุกเฉิน')
      : _open!.label;

  /// เปลี่ยนเมนู: ตรรกะเดียวกับแท็บรางซ้าย (_sideTabs)
  void _ptGo(_Phase? phase, {bool kpi = false}) {
    if (_open == phase && _kpiOpen == kpi) return;
    HapticFeedback.selectionClick();
    _ptPhaseY.value = 0.0;
    // เปลี่ยนเมนูระหว่างแถวการ์ดผู้ป่วยกำลังเลื่อน = หยุดก่อน (แถวถูกทิ้งกลางแอนิเมชัน = แจ้งเตือนไปที่ element ที่ถูกถอดแล้ว หน้าภาพรวมค้าง)
    if (_ptPickCtl.hasClients) {
      for (final pos in _ptPickCtl.positions) {
        pos.jumpTo(pos.pixels);
      }
    }
    _ptPickLast = null;
    setState(() {
      _sideGoing = null;
      _open = phase;
      _kpiOpen = kpi;
      _detail = false;
      _zoom = null;
      _tlReset();
    });
    _simulateLoad(const Duration(milliseconds: 500));
  }

  Widget _portraitHome() => AnnotatedRegion<SystemUiOverlayStyle>(
      // ช่วงงาน: ฟุ้งดำจากขอบบน = ตัวแถบสถานะขาว
      // มือถือ ตัวชี้วัด: ภาพ hero ใต้แถบสถานะ (ม่านมืดขอบบน) = ตัวขาว
      value: (_open != null && !_kpiOpen) || (_ptPhone && _kpiOpen)
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Stack(children: [
        // มือถือ ตัวชี้วัด: ภาพ hero เต็มกว้างต่อขึ้นถึงขอบบนจอ (ใต้แถบสถานะ + แถบบน)
        // เลื่อนตามเนื้อหา · hero หุบ = ม่านสีพื้นทับจนภาพหาย (ไม่ใช้ Opacity) · ซ้ายไล่สีพื้นให้ตัวหนังสืออ่านชัด
        if (_ptPhone && _kpiOpen && _open == null) ...[
          Positioned.fill(child: ColoredBox(color: _phBg)),
          Positioned(
            left: 0.0,
            right: 0.0,
            top: 0.0,
            height: _ptBarTop + 60.0 + _kpiPhHeroH,
            child: IgnorePointer(
              child: ValueListenableBuilder<double>(
                valueListenable: _ptOvScrollY,
                builder: (context, y, _) {
                  final k = (y / _kpiPhHeroH).clamp(0.0, 1.0);
                  return Transform.translate(
                    offset: Offset(0.0, -y.clamp(0.0, _kpiPhHeroH)),
                    child: Stack(fit: StackFit.expand, children: [
                      Image.asset('assets/images/er_ov_lobby.jpg',
                          fit: BoxFit.cover,
                          alignment: const Alignment(0.35, 0.0)),
                      // ไม่มีหมอกขาว (ผู้ใช้ 2026-12-17 "แปลก ๆ" → "ภาพเต็มแต่ไม่มีหมอก"):
                      // ม่านมืดจาง ๆ ขอบบน (แถบสถานะ/ชื่อหน้าตัวขาว) + มุมซ้ายล่าง (ตัวเลข/ข้อความขาว) แบบหัวช่วงงาน
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x40000A1F), Color(0x00000A1F)],
                            stops: [0.0, 0.35],
                          ),
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Color(0x73000A1F),
                              Color(0x33000A1F),
                              Color(0x00000A1F)
                            ],
                            stops: [0.0, 0.35, 0.65],
                          ),
                        ),
                      ),
                      // ขอบล่าง (ตัวเลข/ข้อความ) ภาพสว่าง = ม่านมืดจากล่างขึ้น
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x00000A1F), Color(0x8C000A1F)],
                            stops: [0.45, 1.0],
                          ),
                        ),
                      ),
                      // hero หุบ = แถบบนเป็นกรมท่า (ชื่อหน้าขาวอ่านได้ตลอด)
                      ColoredBox(color: _blue.withValues(alpha: k)),
                    ]),
                  );
                },
              ),
            ),
          ),
        ],
        // ช่วงงาน: ฉากหลังแบบหัวภาพรวม ผืนเดียวยาวขึ้นใต้แถบบน (เจาะวงให้ฉาก 3D)
        // ช่วงงาน: พื้นหลังหัว = ฉาก 3D ทั้งผืน (ต่อขึ้นใต้แถบบน) · ช่องยาวลงใต้แผ่น (จุดเล็งกล้องกลางช่อง)
        if (_open != null && !_kpiOpen) ...[
          Positioned(
            left: 0.0,
            right: 0.0,
            top: 0.0,
            height: _ptSceneV * _ptSceneK,
            child: const _SceneSlot(id: 'beds', on: true),
          ),
          // เลื่อนแผ่นขึ้น = ฉากมืดลง (หัวจางหาย แผ่นเด่นขึ้น)
          Positioned(
            left: 0.0,
            right: 0.0,
            top: 0.0,
            height: _ptSceneV + 32.0,
            child: IgnorePointer(
              child: ValueListenableBuilder<double>(
                valueListenable: _ptPhaseY,
                builder: (context, y, _) => ColoredBox(
                  color: const Color(0xFF000A1F).withValues(
                      alpha:
                          0.55 * (y / _ptPhaseHeroH(_open!)).clamp(0.0, 1.0)),
                ),
              ),
            ),
          ),
          // ฟุ้งแบบแรก (ผู้ใช้ 2026-12-04 "เอาฟุ้งแบบแรกกลับมา"):
          // ม่านมืดขอบบน: แถบสถานะ (ตัวขาว) + ปุ่มขวาบนอ่านออกบนฉาก
          Positioned(
            left: 0.0,
            right: 0.0,
            top: 0.0,
            height: _ptBarTop + 72.0,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x33000A1F), Color(0x00000A1F)],
                  ),
                ),
              ),
            ),
          ),
          // ม่านมืดฝั่งซ้าย: ตัวหนังสือขาวอ่านออกบนฉาก (ผู้ป่วยอยู่ขวา)
          Positioned(
            left: 0.0,
            right: 0.0,
            top: 0.0,
            height: _ptSceneV + 32.0,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0x6B000A1F),
                      Color(0x33000A1F),
                      Color(0x00000A1F)
                    ],
                    stops: [0.0, 0.3, 0.55],
                  ),
                ),
              ),
            ),
          ),
          // หุบสุด (แผ่นเลื่อนขึ้นชนแถบบน): แถบบนเป็นกรมท่าต่อกับหัวแผ่น ไม่เห็นฉากค้างเป็นแถบ
          // สูงเลยแถบบน 24 = เติมหลังมุมโค้งแผ่นให้สีต่อกัน
          Positioned(
            left: 0.0,
            right: 0.0,
            top: 0.0,
            height: _ptBarTop + 60.0 + 24.0,
            child: IgnorePointer(
              child: ValueListenableBuilder<double>(
                valueListenable: _ptPhaseY,
                builder: (context, y, _) {
                  final h = _ptPhaseHeroH(_open!);
                  final k = ((y - (h - 80.0)) / 60.0).clamp(0.0, 1.0);
                  return ColoredBox(color: _blue.withValues(alpha: k));
                },
              ),
            ),
          ),
        ],
        Column(children: [
          // แถบบนเปลี่ยนตามการหุบแผ่น (ชื่อผู้ป่วย + ปุ่มดูข้อมูลแทนกระดิ่ง/โปรไฟล์)
          ValueListenableBuilder<double>(
              valueListenable: _ptPhaseY, builder: (_, __, ___) => _ptTopBar()),
          Expanded(
            child: Stack(children: [
              // เลื่อนเนื้อหาลง = ซ่อนแถบเมนูลอย · เลื่อนขึ้น = แสดง (ผู้ใช้ 2026-12-02 "on scroll ให้ซ่อน navbar")
              Positioned.fill(
                  child: NotificationListener<ScrollNotification>(
                // ลากเลื่อนลง = ซ่อน · เลื่อนขึ้น = แสดง · หยุดเลื่อน 0.5 วิ = แสดงกลับ (ผู้ใช้ 2026-12-02)
                onNotification: (n) {
                  if (n.metrics.axis != Axis.vertical) return false;
                  _ptOvScrollY.value = n.metrics.pixels;
                  if (n is ScrollEndNotification) {
                    final seq = ++_ptNavSeq;
                    Future.delayed(const Duration(milliseconds: 500), () {
                      if (seq == _ptNavSeq) _ptNavHide.value = false;
                    });
                    return false;
                  }
                  if (n is! ScrollUpdateNotification) return false;
                  final d = n.scrollDelta ?? 0.0;
                  if (n.dragDetails == null || d.abs() < 2.0) return false;
                  _ptNavSeq++;
                  _ptNavHide.value = d > 0.0;
                  return false;
                },
                child: _ptBody(),
              )),
              // เนื้อหาจางลงใต้แถบเมนูลอย (แบบ footer ลอยของแผง workflow)
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                // ฟุ้งน้อยลง: สั้นแค่ครึ่งล่างของแถบ จางไม่ทึบ (ผู้ใช้ 2026-12-04 "ฟุ้งเยอะเกิน")
                height: _ptNavReserve * 0.6,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      // ภาพรวม = จางหาขาว (แผ่นบอร์ดขาว ไม่ใช่แถบเทาใต้แถบเมนู ผู้ใช้ 2026-12-04 "navbar ไม่เลิศ")
                      // มือถือ ตัวชี้วัด = ขาว (เนื้อหาพื้นขาว ไม่ใช่สีแผงกรมท่า ผู้ใช้ 2026-12-17 "ล่างจอฟุ้งน้ำเงิน")
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          (_open == null && !_kpiOpen
                                  ? _panel
                                  : (_kpiOpen && !_ptPhone ? _lpBg : _panel))
                              .withValues(alpha: 0.0),
                          (_open == null && !_kpiOpen
                                  ? _panel
                                  : (_kpiOpen && !_ptPhone ? _lpBg : _panel))
                              .withValues(alpha: 0.8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // คีย์คงที่: ชิ้นก่อนหน้าใน Stack เปลี่ยนตามหน้า (ลำดับเลื่อน) แถบยังเป็นตัวเดิม
              // = แอนิเมชันเปลี่ยนช่องเล่นต่อเนื่อง (ไม่ถูกสร้างใหม่ทุกครั้งที่เปลี่ยนหน้า)
              Positioned(
                key: const ValueKey('pt-bottom-nav'),
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                child: ValueListenableBuilder<bool>(
                  valueListenable: _ptNavHide,
                  builder: (context, hide, child) => AnimatedSlide(
                    offset: hide ? const Offset(0.0, 1.4) : Offset.zero,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    child: IgnorePointer(ignoring: hide, child: child),
                  ),
                  child: _ptBottomBar(),
                ),
              ),
              // FAB อยู่ใต้หน้ารายละเอียดผู้ป่วยเท่านั้น (ผู้ใช้ 2026-12-17) · หน้าตัวชี้วัดไม่มี FAB
              // การแจ้งเตือนชุดเดียวกับแนวนอน: toast + การ์ดรายการลอยมุมขวาบน
              if (_alertsOpen)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _alertsOpen = false),
                  ),
                ),
              Positioned(right: 12.0, top: 8.0, child: _alertToasts()),
              Positioned(
                right: 12.0,
                top: 8.0,
                bottom: 12.0,
                child: IgnorePointer(
                  ignoring: !_alertsOpen,
                  child: AnimatedOpacity(
                    opacity: _alertsOpen ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    child: _alertCardOverlay(),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ]));

  /// พื้นที่ที่แถบเมนูลอยกินจากล่างจอ (แถบ 64 + ขอบล่าง) · เนื้อหาเลื่อนต้องเว้นท้ายเท่านี้
  double get _ptNavReserve =>
      72.0 + math.max(12.0, MediaQuery.paddingOf(context).bottom + 4.0) + 8.0;

  /// เนื้อหาเต็มจอ: ภาพรวม = บอร์ดภาพรวม (มีแถวสถิติแทรกใต้หัวเมื่อแนวตั้ง)
  /// ช่วงงาน / ตัวชี้วัด = เนื้อหาแผงเดิมเต็มกว้าง (ฉาก 3D ช่วงงานไม่แสดงในแนวตั้ง)
  Widget _ptBody() {
    if (_open == null && !_kpiOpen) return _stairScene();
    // ช่วงงาน: ฉาก 3D ด้านบน + แผ่นการ์ดรายชื่อด้านล่าง (ผู้ใช้ 2026-12-04 "แบ่ง section ด้านบนเป็น scene ล่างเป็น card list")
    if (!_kpiOpen) return _ptPhaseBody(_open!);
    return ColoredBox(
      // มือถือ ตัวชี้วัด = โปร่ง (ภาพ hero อยู่ชั้นหลังต่อขึ้นใต้แถบบน)
      color: _ptPhone ? Colors.transparent : _lpBg,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, if (current != null) current]),
        child: _loading
            ? _panelSkeleton(key: ValueKey('pt-sk-$_open-$_kpiOpen'))
            : _kpiOpen
                ? KeyedSubtree(
                    key: const ValueKey('pt-kpi'),
                    // มือถือ: hero + ไทล์ + เส้นทางผู้ป่วยในหน้าเลื่อนเดียว (ผู้ใช้ 2026-12-17)
                    child: _ptPhone
                        ? _kpiBoard(phoneTop: _kpiPhoneTiles())
                        : _kpiPanel())
                : _phasePanel(_open!, key: ValueKey('pt-$_open')),
      ),
    );
  }

  /// ความสูงหัวหน้าช่วงงานแนวตั้ง (ใต้แถบบน) ตาม Figma 1486:2:
  /// headline ผู้ป่วย + ปุ่มดูข้อมูล + แถวสลับผู้ป่วย แล้วแผ่นกรมท่าเริ่ม
  double _ptPhaseHeroH(_Phase phase) => 248.0;

  /// ความสูงหัวที่มองเห็นทั้งหมด (จากขอบบนจอ: แถบบน + หัว) = ส่วนฉาก 3D ที่เห็นเหนือแผ่น
  double get _ptSceneV => _ptBarTop + 60.0 + _ptPhaseHeroH(_open!);

  /// กล้องฉากหน้าช่วงงานแนวตั้ง: ครึ่งตัว ผู้ป่วยอยู่ฝั่งขวา (ซ้ายเป็น headline)
  /// ค่าเลื่อนภาพปรับตามความสูงช่อง (ภาพใหญ่ขึ้นตามช่อง) ค่าตั้งต้นจูนที่ช่องสูง 638
  // ฉากเตียงใช้มุมเดียวกับฉากนั่งรอ (เยื้องกึ่งกลางภาพ = เห็นเฉียงเล็กน้อย จอมอนิเตอร์เอียงตามห้อง)
  // ผู้ใช้ 2026-12-04: หมุนกล้อง/เตียงแล้วจอทะลุ ไม่เอียงตาม → กลับใช้แบบแรก
  ErCam get _ptRoomCam {
    final bed = _open != null &&
        _ofPhase(_open!).isNotEmpty &&
        _sceneSelected(_open!).bed != null;
    return _roomCam.copyWith(
      fov: _ptSceneFov,
      // ภาพย่อตามมุมกล้อง: ระยะเลื่อนคูณ tan(18°) / tan(fov / 2)
      // ฉากเตียง: มองหน้าตรง (ไม่เยื้องกึ่งกลางภาพ ผู้ใช้ 2026-12-04 "ปรับเตียงเป็นหน้าตรง") · นั่งรอ = เยื้องเดิม
      screenX: bed
          ? 0.0
          : _ptSceneX *
                  (_ptSceneV * _ptSceneK / 638.0) *
                  (math.tan(18.0 * math.pi / 180.0) /
                      math.tan(_ptSceneFov / 2.0 * math.pi / 180.0)) -
              MediaQuery.sizeOf(context).width * 0.3,
      // ฉากเตียง: จอมอนิเตอร์ห้ามโดน headline บัง (ผู้ใช้ 2026-12-04) → เลื่อนจุดเล็งไปซ้ายของห้อง = เตียง+จอไปขวาจอ
      // (เลื่อนกึ่งกลางภาพอย่างเดียวขยับเตียงได้น้อย เพราะกล้องเตียงจัดกึ่งกลางที่จุดโฟกัสเอง)
      shiftX: bed ? _ptBedShiftX : 0.0,
    );
  }

  /// ช่วงงานแนวตั้ง (Figma 1486:2 ผู้ใช้ 2026-12-04):
  /// หัว (บนฉาก 3D): headline ผู้ป่วยที่เลือก · ปุ่ม "ดูข้อมูลผู้ป่วย" · แถวการ์ดผู้ป่วยเลื่อนแนวนอน (แตะ = สลับคน)
  /// แผ่นกรมท่า: สถานะปัจจุบัน + ไอคอนช่วงงาน · แผ่นขาวซ้อน: สัญญาณชีพ (ไทล์เลื่อน) · อาการสำคัญ · ข้อมูลผู้ป่วย
  Widget _ptPhaseBody(_Phase phase) => LayoutBuilder(builder: (context, box) {
        final heroH = _ptPhaseHeroH(phase);
        final people = _ofPhase(phase);
        final sel = people.isEmpty ? null : _sceneSelected(phase);
        // เปลี่ยนคน (ลูกศร/แตะ) = แถวการ์ดเลื่อนให้ใบที่เลือกอยู่กลางจอ (กว้างใบ 160 + ช่อง 8)
        if (sel != null && sel.hn != _ptPickLast) {
          _ptPickLast = sel.hn;
          final at = people.indexWhere((p) => p.hn == sel.hn);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _ptPickCtl.positions.length != 1) return;
            final pos = _ptPickCtl.position;
            final to = (16.0 + at * 168.0 + 80.0 - pos.viewportDimension / 2)
                .clamp(0.0, pos.maxScrollExtent);
            _ptPickCtl.animateTo(to,
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic);
          });
        }
        return Stack(children: [
          // หน้าจอโหลดฉากย้ายไปชั้นฉาก (_sceneHost ใน body_scene.dart) อยู่ใต้แถบบน
          // แผ่นกรมท่า + แผ่นขาวซ้อน: หุบด้วยท่าลาก (ไม่ผูกกับความยาวเนื้อหา ผู้ใช้ 2026-12-04)
          // ลากขึ้น = หัวหุบ แผ่นชนแถบบน (แถบสถานะหุบใต้แถบบน) · หุบสุดแล้วเนื้อหาเลื่อนในแผ่น
          // เลื่อนเนื้อหาถึงบนสุดแล้วดึงลง = กางกลับ · ท้ายเนื้อหาเว้นแค่พ้นแถบเมนู (ไม่มีพื้นว่างเติม)
          Positioned.fill(
            child: _PtCollapseSheet(
              key: ValueKey('pt-sheet-$phase'),
              range: heroH + 56.0,
              top: heroH,
              header: SizedBox(
                height: 56.0,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 2.0),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                          sel == null
                              ? phase.label
                              : 'สถานะ ${sel.stage.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(15.0, color: Colors.white)),
                    ),
                    // ปุ่มดูข้อมูลผู้ป่วยย้ายมาอยู่หัวแผ่น (ผู้ใช้ 2026-12-04) · ขาวโปร่งบนกรมท่าแบบหัวการ์ดผู้ป่วยแท็บเล็ต
                    if (sel != null)
                      _Press(
                        radius: 100.0,
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _openDetail(sel);
                          },
                          child: Container(
                            height: 36.0,
                            padding:
                                const EdgeInsets.fromLTRB(14.0, 0.0, 8.0, 0.0),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(100.0),
                            ),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              Text('ดูข้อมูลผู้ป่วย',
                                  style: _t(13.5, color: Colors.white)),
                              const SizedBox(width: 2.0),
                              const Icon(Icons.chevron_right_rounded,
                                  size: 20.0, color: Colors.white),
                            ]),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
              bottomPad: _ptNavReserve + 8.0,
              child: sel == null
                  ? const SizedBox.shrink()
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      // ชิดบน (ค่าเริ่มต้นจัดกลาง)
                      layoutBuilder: (cur, prev) => Stack(
                          alignment: Alignment.topCenter,
                          children: [...prev, if (cur != null) cur]),
                      child: KeyedSubtree(
                        key: ValueKey('pt-sum-${sel.hn}'),
                        child: _ptSelSummary(sel),
                      ),
                    ),
            ),
          ),
          // หัวเคลื่อนตามการเลื่อน (แบบหัวภาพรวม): เลื่อนขึ้นช้ากว่าแผ่น (parallax) + จางหาย
          // อยู่เหนือแผ่น (รับแตะได้) แต่ตัดเฉพาะส่วนเหนือขอบแผ่น = ไม่ทับแผ่นตอนเลื่อน
          ValueListenableBuilder<double>(
            valueListenable: _ptPhaseY,
            builder: (context, y, child) {
              final t = (y / heroH).clamp(0.0, 1.0);
              return Positioned(
                left: 0.0,
                right: 0.0,
                top: 0.0,
                height: math.max(0.0, heroH - y),
                child: IgnorePointer(
                  ignoring: t > 0.4,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.topCenter,
                      minHeight: heroH,
                      maxHeight: heroH,
                      child: Opacity(
                        opacity: (1.0 - t * 1.6).clamp(0.0, 1.0),
                        child: Transform.translate(
                            offset: Offset(0.0, -y * 0.45),
                            child: SizedBox(height: heroH, child: child)),
                      ),
                    ),
                  ),
                ),
              );
            },
            child: Stack(children: [
              // ซ้าย: headline ผู้ป่วยที่เลือก + ปุ่มดูข้อมูล
              Positioned(
                left: 16.0,
                right: 150.0,
                top: 8.0,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  layoutBuilder: (cur, prev) => Stack(
                      alignment: Alignment.topLeft,
                      children: [...prev, if (cur != null) cur]),
                  child: sel == null
                      ? Text('ไม่มีผู้ป่วยในช่วง${phase.label}',
                          key: const ValueKey('none'),
                          style: _t(18.0, color: Colors.white))
                      : _ptSelHeadline(sel),
                ),
              ),
              // หัวแถวการ์ด: ผู้ป่วย x คน · ขวาสุด ลูกศร ‹ › เลื่อนไปคนก่อน/ถัดไป (ผู้ใช้ 2026-12-04)
              if (people.isNotEmpty)
                Positioned(
                  left: 16.0,
                  right: 16.0,
                  top: heroH - 136.0,
                  height: 32.0,
                  child: Row(children: [
                    Expanded(
                      child: Row(children: [
                        Text('ผู้ป่วย ${people.length} คน',
                            style: _t(14.0, color: Colors.white)
                                .copyWith(shadows: const [
                              Shadow(color: Color(0x66000A1F), blurRadius: 6.0)
                            ])),
                      ]),
                    ),
                    _ptPickArrow(Icons.chevron_left_rounded, people, sel, -1),
                    const SizedBox(width: 8.0),
                    _ptPickArrow(Icons.chevron_right_rounded, people, sel, 1),
                  ]),
                ),
              // แถวการ์ดผู้ป่วย (สลับคนที่ดูในฉาก): ใบที่เลือก = ขาวทึบ · อื่น = ขาวโปร่ง
              if (people.isNotEmpty)
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  // สูง +12 = ที่ให้รูปล้นขอบบนการ์ด (ListView ตัดขอบ)
                  top: heroH - 96.0,
                  height: 76.0,
                  child: ListView.separated(
                    controller: _ptPickCtl,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 0.0),
                    itemCount: people.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8.0),
                    itemBuilder: (context, i) =>
                        _ptPickCard(people[i], people[i].hn == sel?.hn),
                  ),
                ),
            ]),
          ),
        ]);
      });

  /// ปุ่มลูกศรเลื่อนผู้ป่วยบนฉาก: วงขาวโปร่ง 32 · สุดแถว = จาง กดไม่ได้
  Widget _ptPickArrow(IconData icon, List<_P> people, _P? sel, int dir) {
    final at = sel == null ? -1 : people.indexWhere((p) => p.hn == sel.hn);
    final to = at + dir;
    final ok = at >= 0 && to >= 0 && to < people.length;
    return _Press(
      radius: 100.0,
      child: GestureDetector(
        onTap: !ok
            ? null
            : () {
                HapticFeedback.selectionClick();
                setState(() => _sceneHn = people[to].hn);
              },
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: ok ? 1.0 : 0.4,
          child: Container(
            width: 32.0,
            height: 32.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.85),
              border: Border.all(color: const Color(0x1A000000), width: 0.5),
            ),
            child: Icon(icon, size: 22.0, color: _ink),
          ),
        ),
      ),
    );
  }

  /// ช่องหนึ่งของ segmented control บนฉาก: เลือก = แคปซูลเข้มขอบขาว ตัวขาว · ไม่เลือก = ตัวเทา · ท้าย = จำนวน
  /// segmented ทั่วไป | อุบัติเหตุหมู่ ต่อท้าย "ผู้ป่วย x คน" บนฉาก (ผู้ใช้ 2026-12-04)
  /// การ์ดสลับผู้ป่วยบนฉาก (160 × 64): ชื่อ + HN ซ้าย · รูปขวาบนล้นขอบบนเล็กน้อย · เลือก = ขาว · อื่น = เทาทึบ
  Widget _ptPickCard(_P p, bool on) => _Press(
        radius: 16.0,
        child: GestureDetector(
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            setState(() => _sceneHn = p.hn);
          },
          child: Stack(clipBehavior: Clip.none, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 160.0,
              height: 64.0,
              padding: const EdgeInsets.fromLTRB(14.0, 0.0, 58.0, 0.0),
              decoration: BoxDecoration(
                // ทึบทุกใบ (ไม่โปร่ง) · เลือก = ขาว · อื่น = เทาอ่อนทึบ ตัวจางลง (ผู้ใช้ 2026-12-04)
                color: on ? _panel : const Color(0xFFE3E7ED),
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: const Color(0x1A000000), width: 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ผู้บาดเจ็บอุบัติเหตุหมู่ = เลข MCI (คำแรกของชื่อมีแค่ "นาง" แยกคนไม่ได้)
                  Text(
                      RegExp(r'MCI-\d+').stringMatch(p.name) ??
                          p.name.split(' ').first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(13.0, color: on ? _ink : _ink2)),
                  const SizedBox(height: 2.0),
                  Text('HN ${p.hn}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(11.5, color: on ? _ink2 : _ink3)),
                ],
              ),
            ),
            // รูปล้นขอบบนการ์ด (top offset) ขอบขาวแยกจากฉาก
            // รูปมุมขวาบน ล้นขอบบน (แบบภาพประกอบบนการ์ดงาน top offset)
            // ขอบ: เส้นนอกเทาบาง + ช่องขาว (แยกรูปจากการ์ดและฉาก)
            Positioned(
              right: 8.0,
              top: -10.0,
              child: Container(
                width: 46.0,
                height: 46.0,
                padding: const EdgeInsets.all(2.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: _line, width: 1.0),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x1F000A2E),
                        blurRadius: 8.0,
                        offset: Offset(0.0, 2.0)),
                  ],
                ),
                child: ClipOval(
                  child: ColoredBox(
                    color: _panelSoft,
                    child: _facePic(p.hn,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (c, e, st) => const Icon(
                            Icons.person_rounded,
                            size: 24.0,
                            color: _ink3)),
                  ),
                ),
              ),
            ),
            // ห้อยมุมซ้ายล่างของรูป แบบ stacked (แนวเดียวกัน): สายฟ้า fast track ข้างหลังทางขวา · เหรียญ ESI ทับหน้าทางซ้าย
            // ตำแหน่งคงที่จากขอบรูป ทุกใบเท่ากัน (ผู้ใช้ 2026-12-04)
            if (_ftOf(p.hn).isNotEmpty)
              const Positioned(
                right: 30.0,
                top: 28.0,
                child: SizedBox(
                  width: 16.0,
                  height: 16.0,
                  child: FittedBox(child: _FtBolt()),
                ),
              ),
            Positioned(
              // ไม่มี fast track = เหรียญเดียวขยับเข้าเกาะขอบวงรูป (ไม่ลอยห่างจากรูป)
              right: _ftOf(p.hn).isNotEmpty ? 40.0 : 34.0,
              top: _ftOf(p.hn).isNotEmpty ? 28.0 : 26.0,
              child: Container(
                width: 16.0,
                height: 16.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.esi == null ? _g5 : p.esi!.hue,
                  border: Border.all(color: Colors.white, width: 1.2),
                ),
                child: Text(p.esi == null ? '?' : '${p.esi!.level}',
                    style: _num(9.5, color: Colors.white)),
              ),
            ),
          ]),
        ),
      );

  /// headline ผู้ป่วยที่เลือก (บนม่านมืดของฉาก ตัวขาว): สายรัด ESI · fast track · ที่อยู่ · ชื่อ · เวลา · ปุ่มดูข้อมูล
  Widget _ptSelHeadline(_P p) {
    final esi = p.esi;
    final limit = _limitFor(p.stage, p.esi);
    return Column(
      key: ValueKey('head-${p.hn}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // ป้ายเรียงแถวเดียวยาวไปทางขวา (ผู้ใช้ 2026-12-04 "เรียงยาวไปเลย"): เลยคอลัมน์ซ้ายไปทับฉากได้ ไม่ขึ้นบรรทัดใหม่
        SizedBox(
          height: 28.0,
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            maxWidth: double.infinity,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              // ESI = สายรัดข้อมือแบบการ์ดผู้ป่วยในผังเตียง (คลี่ใหม่เมื่อเปลี่ยนคน)
              TweenAnimationBuilder<double>(
                key: ValueKey('pt-esi-${p.hn}'),
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 1900),
                builder: (context, v, _) => RepaintBoundary(
                    child: _esiBand(p, esi?.color ?? _g5, t: v)),
              ),
              if (_ftOf(p.hn).isNotEmpty) ...[
                const SizedBox(width: 6.0),
                _ftBadge([
                  for (final id in _ftOf(p.hn).keys)
                    erFastTrackById(id)?.name ?? id
                ].join(' + ')),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 8.0),
        Text(p.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _t(22.0, color: Colors.white)
                .copyWith(height: 1.3, shadows: _ptTextShadow)),
        const SizedBox(height: 4.0),
        Text(
            limit == 0 && p.over
                ? 'ต้องพบแพทย์ทันที'
                : '${p.bed != null ? 'เตียง ${p.bed}' : 'นั่งรอ'}  อยู่ใน ER ${_hm(p.waitMin)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(13.5, color: const Color(0xD9FFFFFF))
                .copyWith(shadows: _ptTextShadow)),
      ],
    );
  }

  /// แถบสารบัญ (ชิปหัวข้อ) ใต้แถบบน · กด = เลื่อนไปส่วนนั้น · ไฮไลต์ส่วนที่กำลังดู
  Widget _ptIdxBar() => ValueListenableBuilder<int>(
        valueListenable: _ptIdxOn,
        builder: (context, on, _) => ListView.separated(
          scrollDirection: Axis.horizontal,
          // ชิดแถวบนขึ้น เว้นล่างให้หายใจ (ผู้ใช้ 2026-12-09 "spacing")
          padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 12.0),
          // สร้างครบทุกชิป (มี 6) ให้เลื่อนไปหาชิปที่อยู่นอกจอได้
          cacheExtent: 800.0,
          // ไม่มีงานวันนี้ = ไม่มีชิปแรก
          itemCount: _ptIdxNames.length - (_ptHasTasks ? 0 : 1),
          separatorBuilder: (_, __) => const SizedBox(width: 8.0),
          itemBuilder: (context, j) => Builder(builder: (context) {
            final i = j + (_ptHasTasks ? 0 : 1);
            return _ShowWhenOn(
                on: i == on,
                child: _Press(
                  radius: 100.0,
                  child: GestureDetector(
                    onTap: () => _ptIdxGo(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 14.0),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == on ? _blue : _panel,
                        borderRadius: BorderRadius.circular(100.0),
                        border: Border.all(
                            color: i == on ? _blue : const Color(0xFFDADCE0),
                            width: 0.5),
                      ),
                      child: Text(_ptIdxNames[i],
                          style:
                              _t(13.0, color: i == on ? Colors.white : _ink)),
                    ),
                  ),
                ));
          }),
        ),
      );

  /// สารบัญหน้าผลแล็บรายใบ: แผ่นล่างรายการหัวข้อที่มีอยู่จริงในหน้า (ผลตรวจ · กลุ่มผล · Insight · รายละเอียดใบสั่ง)
  Future<void> _ptLabToc(_LabOrder o) async {
    HapticFeedback.selectionClick();
    // ทุกหัวข้อของใบ ไม่ว่าอยู่แท็บไหน (เดิมกรองเฉพาะที่แสดงอยู่ = แท็บกราฟเทียบไม่มีสักหัวข้อ กดแล้วเงียบ
    // ผู้ใช้ 2026-12-11 "table of content ยังไม่เห็นใช้ได้เลย") · แตะหัวข้อแท็บอื่น = สลับแท็บแล้วเลื่อนไป
    final chartable =
        !o.pending && o.sheet != erSheetSelf && _labTrendable(o).isNotEmpty;
    final items = <(String, String, bool)>[
      ('r|${o.no}', 'ผลตรวจ', false),
      for (final (prof, _) in o.groups)
        ('g|${o.no}|$prof', prof.isEmpty ? 'รายการเดี่ยว' : prof, true),
      if (chartable) ('c|${o.no}', 'เทียบผลย้อนหลัง', false),
      ('i|${o.no}', 'Insight', false),
      ('d|${o.no}', 'รายละเอียดใบสั่ง', false),
    ];
    final id = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0.0, 8.0, 0.0, 12.0),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 36.0,
              height: 4.0,
              decoration: BoxDecoration(
                color: const Color(0xFFDADCE0),
                borderRadius: BorderRadius.circular(100.0),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 8.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('สารบัญ',
                    style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
              ),
            ),
            for (final (k, name, sub) in items)
              InkWell(
                onTap: () => Navigator.of(ctx).pop(k),
                child: Padding(
                  padding:
                      EdgeInsets.fromLTRB(sub ? 36.0 : 20.0, 13.0, 20.0, 13.0),
                  child: Row(children: [
                    Expanded(
                      child: Text(name,
                          style: _t(sub ? 14.0 : 15.0,
                              color: sub ? _ink2 : _ink,
                              weight: sub ? FontWeight.w500 : FontWeight.w600)),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        size: 20.0, color: _ink3),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
    if (id == null) return;
    // หัวข้อไม่อยู่ในแท็บที่เปิด = สลับแท็บ (กราฟเทียบ = แท็บกราฟ · อื่น = แท็บผลตรวจ) รอวาดเสร็จแล้วค่อยเลื่อน
    if (_labSecKeys[id]?.currentContext == null) {
      _labChart.value = id.startsWith('c|');
      for (var i = 0; i < 10 && _labSecKeys[id]?.currentContext == null; i++) {
        await WidgetsBinding.instance.endOfFrame;
      }
    }
    final ctx = _labSecKeys[id]?.currentContext;
    if (ctx == null || !ctx.mounted) return;
    await Scrollable.ensureVisible(ctx,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        alignment: 0.0);
  }

  /// หน้าย่อยเต็มจอ (เปิดจากเมนูทั้งหมด): แถบบน = กลับ + ชื่อหน้า · เนื้อหาของเมนูนั้น
  Widget _ptSubPage(_P p, double top) => AnnotatedRegion<SystemUiOverlayStyle>(
      // hero โทนอ่อนแบบหน้ากรอกข้อมูล = ไอคอนแถบสถานะสีเข้ม (ผู้ใช้ 2026-12-11)
      // มือถือ: hero สีแบรนด์ = ไอคอนขาว (ผู้ใช้ 2026-12-15)
      value: _ptPhone ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      // หน้าย่อยไม่มีแถบล่าง = ปิดท่าปัดขอบย้อนกลับของ iOS ที่นี่ด้วย (ใช้ปุ่มกลับในหัวแทน)
      // X-ray รายใบ: เปิด/ปิดใบ = สร้างหัวใหม่ (ไม่มี hero ตอนดูใบ)
      child: PopScope(
          canPop: false,
          // ผลแล็บรายใบด้วย: ฟังตรงที่นี่ (ตัวฟังแบบตั้งครั้งเดียวผูกกับ state เก่า
          // = หัวค้างชื่อใบเดิม กดกลับไม่ได้ ผู้ใช้ 2026-12-14 "ทำไมผมกดออกจากหน้านี้ไม่ได้")
          child: ValueListenableBuilder<String?>(
              valueListenable: _labOpen,
              builder: (_, __, ___) => ValueListenableBuilder<String?>(
                  valueListenable: _xrOpen,
                  builder: (_, __, ___) => _ptSubPageBody(p, top)))));

  Widget _ptSubPageBody(_P p, double top) {
    // หน้าย่อยในหน้าย่อย (ผลแล็บรายใบ): ไม่มี hero · แถบบนเป็นชื่อรายการที่ดูอยู่ · กลับ = กลับรายการ
    // (ผู้ใช้ 2026-12-11 "หน้าย่อย ๆ แบบนี้ไม่ต้องมี hero และให้ใส่ชื่อ menu บนเป็นชื่อรายการ Lab")
    if (!_ptLabListen) {
      _ptLabListen = true;
      _labOpen.addListener(() {
        if (mounted) setState(() {});
      });
    }
    final labO = _detailTab == 6
        ? _labOrders()
            .where((x) => '${_case.hn}|${x.no}' == _labOpen.value)
            .firstOrNull
        : null;
    // X-ray รายใบ: แบบเดียวกับผลแล็บรายใบ (ผู้ใช้ 2026-12-11 ดูหน้า X-ray รายใบบนมือถือ)
    final xrO = _detailTab == _xrayTab
        ? _xrOrders()
            .where((x) => '${_caseP().hn}|${x.no}' == _xrOpen.value)
            .firstOrNull
        : null;
    // ปุ่มบน hero: มือถือ = ขาวโปร่ง (hero กรมท่า)
    Widget glass(Widget w) => _ptPhone ? _ptHeroGlass(w) : w;
    // ช่องปุ่มในแถว hero (ปุ่มจริงอยู่ชั้นบนสุด): มือถือ = มองไม่เห็น กดไม่ได้ · แท็บเล็ตคงเดิม
    Widget heroSlot(Widget w) =>
        _ptPhone ? IgnorePointer(child: Opacity(opacity: 0.0, child: w)) : w;
    Widget backBtn() => _Press(
          radius: 100.0,
          child: GestureDetector(
            onTap: () {
              debugPrint(
                  'PTBACK labO=${labO?.no} open=${_labOpen.value} tab=$_detailTab');
              if (labO != null) {
                HapticFeedback.selectionClick();
                _labOpen.value = null;
                return;
              }
              if (xrO != null) {
                HapticFeedback.selectionClick();
                _xrOpen.value = null;
                return;
              }
              _ptDetGo(0);
            },
            // hero โทนอ่อน (แบบหน้ากรอกข้อมูล): ปุ่มวงขาวขอบบาง ไอคอนเข้ม
            child: Container(
              width: 44.0,
              height: 44.0,
              decoration: BoxDecoration(
                color: _panel,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              ),
              child: const Icon(Icons.arrow_back_rounded,
                  size: 22.0, color: _inkTitle),
            ),
          ),
        );
    Widget img(String a) => Image.asset(a,
        fit: BoxFit.contain,
        errorBuilder: (c, e, st) => const SizedBox.shrink());
    // hero ทุกหน้าย่อย แบบภาพอ้างอิง (ผู้ใช้ 2026-12-09 "ทุกหน้าใช้ hero แบบนี้")
    // ปุ่มกลับในตัว hero · ชื่อหน้า + คำอธิบายซ้าย · ภาพเมนูเดียวกับไทล์ ขวาชนขอบล่าง hero
    final (String title0, String desc0, Widget? art) = switch (_detailTab) {
      _ptHxPage => (
          'อาการสำคัญและ HPI',
          'อาการที่พามาและประวัติปัจจุบัน',
          // กลับด้านซ้าย-ขวา (ผู้ใช้ 2026-12-09)
          Transform.flip(flipX: true, child: _CcArt(paths: _ptCcArtPaper6))
        ),
      _ptTaskPage => (
          'การดูแลผู้ป่วยวันนี้',
          // บรรทัดเดียวไม่ถูกตัด (ภาพ hero กินที่ขวา)
          'คำสั่งแพทย์และกิจกรรมพยาบาล',
          img('assets/images/er_obs_round_add.png')
        ),
      // มือถือ: คำบรรยายบรรทัดเดียว (เดิมยาวจนถูกตัด · ผู้ใช้ 2026-12-16 "mobile")
      3 => (
          'คำสั่งแพทย์',
          _ptPhone
              ? 'ติดตามว่าแต่ละคำสั่งทำแล้วหรือยัง'
              : 'คำสั่งการรักษาจาก Order sheet ของแพทย์ '
                  'ติดตามว่าแต่ละรายการทำแล้วหรือยัง',
          // ภาพเดิมหัวขาดที่ขอบบน = วาดผมต่อ (ผู้ใช้ 2026-12-16 "เติมผม")
          _PtDocArt(art: img('assets/images/er_hero_standing_order.png'))
        ),
      _ftTab => (
          'Fast track',
          'เวลาสำคัญที่ต้องบันทึกตามทางด่วนของเคสนี้',
          const CustomPaint(
              painter: _StopwatchArt(1.0, yaw: -0.55, zap: 0.0),
              size: Size.infinite)
        ),
      6 => (
          'ผลแล็บ',
          'ผลตรวจทางห้องปฏิบัติการของครั้งนี้ ค่าผิดปกติเป็นสีแดง',
          img('assets/images/er_os_lab.png')
        ),
      _xrayTab => (
          'X-ray',
          'ภาพถ่ายรังสีและผลอ่านของครั้งนี้',
          img('assets/images/er_os_xray.png')
        ),
      // ภาพเอกสารกากบาทแดง (ชุดภาพขั้นวินิจฉัย) แทนภาพแพทย์ (ผู้ใช้ 2026-12-11 "มีรูปอื่นมั้ย" → "เอาดินสอออก")
      _reDiagTab => (
          'วินิจฉัย',
          'คำวินิจฉัยของแพทย์และรหัส ICD-10',
          Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 0.0, 28.0, 0.0),
              child: img('assets/images/er_dx_text.png'))
        ),
      _nurseTab => (
          'กิจกรรมพยาบาล',
          'บันทึกการพยาบาลและแผนการดูแล',
          img('assets/images/er_hero_nurse_act.png')
        ),
      5 => (
          'ยา',
          'รายการยาที่สั่งและให้แล้ว',
          img('assets/images/er_os_med.png')
        ),
      // ค่าบริการ: ชื่อ/คำอธิบายเดียวกับรายการเมนู + ภาพใบเสร็จ (ผู้ใช้ 2026-12-14)
      _feeTab => (
          'ค่าบริการ',
          'ค่าใช้จ่ายของการมาครั้งนี้',
          img('assets/images/er_hero_fee.png')
        ),
      // Observe: ชื่อ/คำอธิบายเดียวกับรายการเมนู + ภาพเตียงสังเกตอาการ (ผู้ใช้ 2026-12-14)
      _obsTab => (
          'Observe',
          'การสังเกตอาการในห้องฉุกเฉิน',
          img('assets/images/er_obs_bed.png')
        ),
      // ใบรับรองแพทย์: ชื่อ/คำอธิบายเดียวกับรายการเมนู + ภาพเอกสาร (ผู้ใช้ 2026-12-14)
      _csTab => (
          'Consult',
          'คำขอปรึกษาที่ส่งจากเคสนี้',
          img('assets/images/er_login_doctor.png')
        ),
      _mcTab => (
          'ใบรับรองแพทย์',
          'ออกและพิมพ์ใบรับรองแพทย์',
          img('assets/images/er_hero_med_cert.png')
        ),
      // นัดหมาย: ชื่อ/คำอธิบายเดียวกับรายการเมนู + ภาพปฏิทิน (ผู้ใช้ 2026-12-14)
      _apptTab => (
          'นัดหมาย',
          'นัดครั้งถัดไปของผู้ป่วย',
          img('assets/images/er_os_calendar.png')
        ),
      // สัญญาณชีพ: ชื่อ/คำอธิบายเดียวกับรายการเมนู + ภาพมอนิเตอร์ (ผู้ใช้ 2026-12-14)
      4 => (
          'สัญญาณชีพ',
          'ตารางและกราฟสัญญาณชีพทุกรอบ',
          img('assets/images/er_ic_vs_monitor.png')
        ),
      // ตรวจร่างกาย: ชื่อ/คำอธิบายเดียวกับรายการเมนู + ภาพไทล์ (ผู้ใช้ 2026-12-14)
      2 => (
          'ตรวจร่างกาย',
          'ผลตรวจร่างกายตามระบบ',
          // ภาพแพทย์ฟังปอด (ชุดเดียวกับหัวหน้าแท็บเล็ต) · ภาพไทล์มีพื้นขาวเป็นกล่อง
          const _ExamHero()
        ),
      // การส่งตรวจ: ชื่อ/คำอธิบายเดียวกับรายการเมนู + ภาพไทล์ (ผู้ใช้ 2026-12-14)
      1 => (
          'การส่งตรวจ',
          'ข้อมูลการมาและการส่งตรวจครั้งนี้',
          img('assets/images/er_hero_triage.png')
        ),
      // EMR: ชื่อ/คำอธิบายเดียวกับรายการเมนู + ภาพไทล์ (ผู้ใช้ 2026-12-14 ทำ mobile responsive ข้อมูลผู้ป่วย)
      9 => (
          'ข้อมูลผู้ป่วย',
          'ประวัติการรักษาทุกครั้งที่มา',
          img('assets/images/er_hero_personal.png')
        ),
      // อุบัติเหตุ: ภาพผู้บาดเจ็บชุดเดียวกับ hero ฟอร์มอุบัติเหตุบนมือถือ (ผู้ใช้ 2026-12-17 "รูปหาย")
      _accTab => (
          'อุบัติเหตุ',
          'บันทึกข้อมูลอุบัติเหตุ',
          img('assets/images/er_mci_card_fig.png')
        ),
      _ => (_ptTabName(_detailTab), '', null),
    };
    // ผลแล็บรายใบ: หัวแบบเดียวกับหน้ารายการผลแล็บ ชื่อ = รายการตรวจ · คำอธิบาย = เวลารายงานผล (ผู้ใช้ 2026-12-11)
    final title = labO != null
        ? _labItems(labO)
        : xrO != null
            ? (xrO.side == '-' ? xrO.item : '${xrO.item} ${xrO.side}')
            : title0;
    final desc = labO == null
        ? desc0
        : labO.pending
            ? 'รอผล สั่งเมื่อ ${_labThDate(labO.date)} ${_clock(labO.time)}'
            : 'รายงานผล ${_labThDate(labO.date)} ${_clock(_labHm(labO.time, labO.recv + labO.report))}';
    final barTitle = title;
    final body = _detailTab == _ptHxPage
        ? _ptHistory(full: true)
        : _detailTab == _ptTaskPage
            ? _ptTaskPageBody()
            : (_clyTabAppear() ?? const SizedBox.shrink());
    // ผลแล็บรายใบ: ขวาสุดของแถบหัว = ปุ่มสารบัญ (ผู้ใช้ 2026-12-11) แตะ = แผ่นหัวข้อ แตะหัวข้อ = เลื่อนไปส่วนนั้น
    final tocBtn = labO == null
        ? null
        : _Press(
            radius: 100.0,
            child: GestureDetector(
              onTap: () => _ptLabToc(labO),
              child: Container(
                width: 44.0,
                height: 44.0,
                decoration: BoxDecoration(
                  color: _panel,
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                ),
                child:
                    const Icon(Icons.toc_rounded, size: 22.0, color: _inkTitle),
              ),
            ),
          );
    // X-ray รายใบ: ใบอื่นของครั้งที่มาเดียวกัน = ปุ่ม ก่อนหน้า/ถัดไป ขวาของแถบหัว
    // (ผู้ใช้ 2026-12-11 "สำหรับในผลครั้งเดียวกัน เพิ่ม header ให้กดดูรายการถัดไปได้" · "เพิ่มในนี้")
    final xrSibs = xrO == null
        ? const <_XrOrder>[]
        : [
            for (final x in _xrOrders())
              if (x.visit == xrO.visit) x
          ];
    final xrAt = xrO == null ? -1 : xrSibs.indexWhere((x) => x.no == xrO.no);
    Widget? xrNav;
    if (xrSibs.length > 1) {
      Widget arrow(IconData ic, int to) {
        final ok = to >= 0 && to < xrSibs.length;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: !ok
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  _ptHxShadow.value = false;
                  _xrOpen.value = '${_caseP().hn}|${xrSibs[to].no}';
                },
          child: SizedBox(
            width: 40.0,
            height: 44.0,
            child: Icon(ic, size: 24.0, color: ok ? _inkTitle : _g4),
          ),
        );
      }

      xrNav = Container(
        height: 44.0,
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(100.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          arrow(Icons.chevron_left_rounded, xrAt - 1),
          // กว้างคงที่ + ตัวเลขกว้างเท่ากัน: เปลี่ยนใบแล้วปุ่มไม่ยืดหด (ผู้ใช้ 2026-12-11 "ต้องการให้มันเท่ากันเสมอ")
          SizedBox(
            width: 36.0,
            child: Text('${xrAt + 1}/${xrSibs.length}',
                textAlign: TextAlign.center,
                maxLines: 1,
                style: _num(13.5, color: _ink2, weight: FontWeight.w500)
                    .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()])),
          ),
          arrow(Icons.chevron_right_rounded, xrAt + 1),
        ]),
      );
    }
    // หน้าอาการสำคัญ/HPI ไม่มีปุ่มคัดลอกแล้ว: กดค้างที่ข้อความเพื่อเลือกคัดลอกเอง (ผู้ใช้ 2026-12-11 "เอาปุ่มคัดลอกออก")
    final copyBtn = _detailTab == _ptTaskPage
        ? _ptTaskTypePick()
        : _detailTab == 9 || _detailTab == _csTab
            ? (_detailTab == 9 ? _emrDatePick() : _csDatePick())
            // วินิจฉัย: ปุ่มเลือกวันที่มาอยู่แถบหัว (ผู้ใช้ 2026-12-15)
            : _detailTab == _reDiagTab && _pastVisits().length > 1
                ? _reDiagVisitPick()
                : _detailTab == _nurseTab
                    ? _actKindPick()
                    // คำสั่งแพทย์: ตัวกรองทั้งหมด / สำหรับพยาบาล (ผู้ใช้ 2026-12-16 "mobile")
                    : _detailTab == 3 && _soNurseHeaderPick() != null
                        ? _soNurseHeaderPick()
                        : _detailTab == 6 && labO == null
                            ? _labDayPicker(_labOrders(), header: true)
                            : _detailTab == 4
                                ? _vsRoundPick()
                                : _detailTab == _xrayTab && xrO == null
                                    ? _xrRangePick(header: true)
                                    : _detailTab != _ptHxPage
                                        ? (xrNav ?? tocBtn)
                                        : null;
    // hero หุบเป็นแถบบนตอนเลื่อน (sliver) แบบภาพอ้างอิง (ผู้ใช้ 2026-12-09 "sliver")
    // กาง = ปุ่มกลับ · ชื่อใหญ่ + คำอธิบาย · ภาพขวาล้นลงหลังแถบแท็บ
    // หุบ = แถบกรมท่า: ปุ่มกลับ · ชื่อกลาง · ปุ่มคัดลอก
    final barTop = top + 8.0;
    final minH = barTop + 44.0 + 8.0;
    // ผลแล็บรายใบ = ไม่มี hero (แถบหัวย่ออย่างเดียว)
    final maxH = labO != null || xrO != null
        ? minH
        : barTop + 44.0 + 24.0 + 32.0 + (desc.isNotEmpty ? 25.0 : 0.0) + 36.0;
    Widget hero(double t) {
      final big = (1.0 - t * 1.8).clamp(0.0, 1.0);
      // หุบสุด = สารบัญหัวข้อในเนื้อหาโผล่ (_clyInfoPage index) · ตั้งหลังเฟรม (อยู่ระหว่าง layout)
      final folded = t > 0.98;
      if (_ptSubFolded.value != folded) {
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _ptSubFolded.value = folded);
      }
      // ตัดที่ขอบล่าง hero: ภาพที่ล้นลงดูเหมือนอยู่หลังแถบแท็บ (ผู้ใช้ 2026-12-09 "รูปต้องอยู่หลัง")
      return Container(
        clipBehavior: Clip.hardEdge,
        // โทนอ่อนแบบหัวหน้ากรอกข้อมูล (_ptWfHero): พื้น _panelSoft + เส้นล่าง
        // มือถือ: hero สีแบรนด์ ไม่มีเส้นล่าง (ผู้ใช้ 2026-12-15 "change to brand")
        decoration: BoxDecoration(
          color: _ptPhone ? _phHero : _panelSoft,
          border:
              _ptPhone ? null : const Border(bottom: BorderSide(color: _line)),
        ),
        child: Stack(clipBehavior: Clip.none, children: [
          if (art != null)
            Positioned(
              right: -24.0,
              bottom: -26.0,
              width: 150.0,
              height: 120.0,
              child: IgnorePointer(
                  child: Opacity(
                      opacity: (1.0 - t * 1.4).clamp(0.0, 1.0), child: art)),
            ),
          Positioned(
            left: 16.0,
            right: art != null ? 136.0 : 16.0,
            bottom: 36.0,
            child: Opacity(
              opacity: big,
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: labO != null ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(labO != null ? 22.0 : 24.0,
                            color: _ptPhone ? Colors.white : _inkTitle,
                            weight: FontWeight.w700,
                            height: 1.25)),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: 6.0),
                      Text(desc,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(13.0,
                              color: _ptPhone
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : _ink2,
                              height: 1.45)),
                    ],
                  ]),
            ),
          ),
          Positioned(
            left: 16.0,
            right: 16.0,
            top: barTop,
            height: 44.0,
            child: Row(children: [
              // ปุ่มจริงวาดซ้ำทับบนสุด (ล่างของ Stack) · มือถือ: ชุดในแถวนี้ซ่อน (แค่จองที่)
              // ปุ่มขาวโปร่งสองชั้นซ้อน = แคปซูลซ้อนสองชั้น (ผู้ใช้ 2026-12-15 "ปุ่มวันที่มันแปลก ๆ")
              heroSlot(backBtn()),
              const SizedBox(width: 12.0),
              Expanded(
                child: Opacity(
                  opacity: ((t - 0.55) / 0.45).clamp(0.0, 1.0),
                  // ชื่อชิดซ้ายต่อจากปุ่มกลับ (ผู้ใช้ 2026-12-09)
                  child: Text(barTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          _t(17.0, color: _ptPhone ? Colors.white : _inkTitle)),
                ),
              ),
              const SizedBox(width: 12.0),
              copyBtn == null ? const SizedBox(width: 44.0) : heroSlot(copyBtn),
            ]),
          ),
        ]),
      );
    }

    // ปุ่มบนแถบหัว (กลับ · ปุ่มขวา) วาดซ้ำทับบนสุดตำแหน่งเดียวกัน: เนื้อหาใต้หัว (เช่น แถบแท็บผลแล็บรายใบ)
    // รับแตะก่อนหัว = กดกลับไม่ได้ (ผู้ใช้ 2026-12-14 "ทำไมผมกดออกจากหน้านี้ไม่ได้")
    return Stack(children: [
      Positioned.fill(
          child: ColoredBox(
              // ผลแล็บ (รายการ/รายใบ) = พื้นขาวแบบหน้า CC/HPI
              // มือถือ: ทุกหน้าพื้น EFF4F8 เนื้อหาอยู่ในการ์ดขาว (ผู้ใช้ 2026-12-15)
              color: _ptPhone
                  ? _phBg
                  : _detailTab == _ptHxPage || _detailTab == 6 || xrO != null
                      ? _panel
                      : _ptPageGrey,
              // เลื่อนในหน้าย่อย = สัญญาณเดียวกับหน้าหลัก: ลากอยู่ = แคปซูลกำลังกรอก/แถบล่างหุบ · หยุด = กางกลับ
              // (ผู้ใช้ 2026-12-10 "มันไม่ compact ตอน scroll")
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.axis != Axis.vertical) return false;
                  if (n is ScrollUpdateNotification &&
                      n.dragDetails != null &&
                      (n.scrollDelta ?? 0.0).abs() > 2.0) {
                    _ptDetBarShow?.cancel();
                    _ptDetBarHide.value = true;
                  } else if (n is ScrollEndNotification) {
                    _ptDetBarShow?.cancel();
                    _ptDetBarShow = Timer(const Duration(milliseconds: 450),
                        () => _ptDetBarHide.value = false);
                  }
                  return false;
                },
                child: NestedScrollView(
                  headerSliverBuilder: (context, inner) => [
                    SliverOverlapAbsorber(
                      handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                          context),
                      sliver: SliverPersistentHeader(
                        pinned: true,
                        delegate: _PtHeroDelegate(minH, maxH, hero),
                      ),
                    ),
                  ],
                  body: Builder(
                      builder: (context) => _PtOverlapPad(
                            handle:
                                NestedScrollView.sliverOverlapAbsorberHandleFor(
                                    context),
                            child: MediaQuery.removePadding(
                                context: context,
                                removeTop: true,
                                // bottom padding principle: แคปซูลกำลังกรอกลอยล่างจอ = เพิ่มระยะล่างของเนื้อหาในตัวเลื่อน
                                // (ผ่าน MediaQuery.padding ที่หน้าย่อยใช้เว้นท้ายอยู่แล้ว) ไม่หดกรอบ = เนื้อหาเลื่อนลอดใต้แคปซูลได้
                                // แต่เลื่อนสุดแล้วท้ายสุดอยู่เหนือแคปซูล (ผู้ใช้ 2026-12-10 "ไม่ควรบังแบบนี้")
                                child: ValueListenableBuilder<bool>(
                                  valueListenable: _ptWfMini,
                                  builder: (context, mini, child) {
                                    final mq = MediaQuery.of(context);
                                    return MediaQuery(
                                      data: mq.copyWith(
                                          padding: mq.padding.copyWith(
                                              bottom: mq.padding.bottom +
                                                  (_speechOpen && mini
                                                      ? 112.0
                                                      : 0.0))),
                                      child: child!,
                                    );
                                  },
                                  child: _PtSubHeroScope(child: body),
                                )),
                          )),
                ),
              ))),
      Positioned(
        left: 16.0,
        top: barTop,
        width: 44.0,
        height: 44.0,
        child: glass(backBtn()),
      ),
      if (copyBtn != null)
        Positioned(
            right: 16.0, top: barTop, height: 44.0, child: glass(copyBtn)),
    ]);
  }

  /// กล่องตัวเลข (bento / สัญญาณชีพ): ไม่ให้เลือกข้อความ
  /// ตัวเลขใน FittedBox สร้างใหม่บ่อย = SelectionArea หลุดทะเบียน (assert "selectable is not in this registrar"
  /// จอแดงใน debug · ผู้ใช้ 2026-12-14) · ตัวเลขพวกนี้ไม่ต้องคัดลอก/ฟังเสียง
  Widget _ptTile(String lb, String val, String unit, String sub, bool bad,
          {Widget? art,
          bool artWhole = false,
          double? w = 150.0,
          double? h = 66.0,
          Widget? chip,
          EdgeInsets? pad,
          double minVal = 0.0,
          IconData? subIcon}) =>
      SelectionContainer.disabled(
          child: _ptTileBody(lb, val, unit, sub, bad,
              art: art,
              artWhole: artWhole,
              w: w,
              h: h,
              chip: chip,
              pad: pad,
              minVal: minVal,
              subIcon: subIcon));

  Widget _ptTileBody(String lb, String val, String unit, String sub, bool bad,
          {Widget? art,
          bool artWhole = false,
          double? w = 150.0,
          double? h = 66.0,
          Widget? chip,
          EdgeInsets? pad,
          double minVal = 0.0,
          IconData? subIcon}) =>
      Container(
        clipBehavior: Clip.antiAlias,
        width: w,
        height: h,
        padding:
            pad ?? EdgeInsets.fromLTRB(12.0, 8.0, 8.0, h == null ? 8.0 : 0.0),
        decoration: BoxDecoration(
          // กดไม่ได้ = ขาวขอบบาง · surface ใช้เฉพาะการ์ดที่กดได้ (ผู้ใช้ 2026-12-09)
          color: _ptWhite,
          gradient: bad
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFF6F5), _ptWhite],
                  stops: [0.0, 0.5])
              : null,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child: Stack(clipBehavior: Clip.none, children: [
          if (art != null)
            // ตำแหน่งเดียวกับภาพในไทล์สัญญาณชีพ (_ovVsTile) · tile มี padding ซ้าย 12 บน 8
            Positioned(
              right: artWhole ? -4.0 : -20.0,
              top: artWhole ? 8.0 : 18.0,
              width: artWhole ? 58.0 : 44.0,
              height: artWhole ? 58.0 : 44.0,
              child: IgnorePointer(child: art),
            ),
          // ไทล์ยืดเต็มช่อง (bento) = ป้ายบนสุด ตัวเลขล่างสุด
          Positioned.fill(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: h == null
                      ? MainAxisAlignment.spaceBetween
                      : MainAxisAlignment.start,
                  children: [
                Row(children: [
                  Text(lb, style: _t(13.5, color: _inkTitle)),
                  // แบบไทล์สัญญาณชีพ (ผู้ใช้ 2026-12-09): ผิดปกติ = เหรียญเตือนข้างชื่อ
                  if (bad) ...[
                    const SizedBox(width: 6.0),
                    SizedBox.square(
                        dimension: 16.0, child: FittedBox(child: _vsBadCoin)),
                  ],
                  const SizedBox(width: 6.0),
                  // ป้ายมุมขวาบน = เม็ดเทาแบบป้ายแนวโน้มของไทล์สัญญาณชีพ
                  // ไม่มีป้าย = ข้อความรองชิดขวาบน (ผู้ใช้ 2026-12-08)
                  Expanded(
                    child: chip != null
                        ? Align(
                            alignment: Alignment.centerRight,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8.0, vertical: 2.0),
                                decoration: BoxDecoration(
                                  color: _ptSurface,
                                  borderRadius: BorderRadius.circular(100.0),
                                ),
                                child: chip,
                              ),
                            ),
                          )
                        : subIcon != null && sub.isNotEmpty
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                    Icon(subIcon, size: 13.0, color: _ink3),
                                    const SizedBox(width: 3.0),
                                    Flexible(
                                      child: Text(sub,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: _t(11.5, color: _ink3)),
                                    ),
                                  ])
                            : Text(sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: _t(11.5, color: _ink3)),
                  ),
                ]),
                if (h != null) const SizedBox(height: 2.0),
                // ช่องแคบ (BMI/BSA ใน bento) = ย่อตัวเลขแทนตัด
                // ไทล์สูงคงที่: ตัวเลขย่อลงได้ตามช่องที่เหลือ (ฟอนต์ที่บรรทัดสูงกว่า Google Sans ล้น 2 px
                // ผู้ใช้ 2026-12-15 ภาพการ์ดส่วนสูง "BOTTOM OVERFLOWED BY 2.0 PIXELS")
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    // [minVal] = ไทล์คู่กันย่อเท่ากัน ตัวเลขไม่ใหญ่เล็กต่างกัน
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: minVal),
                      child: Text.rich(TextSpan(children: [
                        TextSpan(
                            text: val,
                            style: _num(19.0, color: bad ? _vsHot : _inkTitle)),
                        TextSpan(text: ' $unit', style: _t(11.0, color: _ink3)),
                      ])),
                    ),
                  ),
                ),
              ])),
        ]),
      );

  /// ส่วนที่ยังไม่มีข้อมูล (มือถือ): บอกว่าอะไรจะขึ้นตรงนี้ และมาจากใคร
  /// (ผู้ใช้ 2026-12-24 "empty state ที่สื่อสารว่าข้อมูลอะไรบ้างจะปรากฏตรงนี้ และได้มาจากไหน")
  /// หัว = รอใคร / ยังไม่มีอะไร · [sub] = ที่มา · ภาพขวา = คนที่บันทึกข้อมูลนี้
  /// [items] = ค่าที่จะขึ้น (ชื่อ, ชื่อไฟล์ภาพสัญญาณชีพ หรือ IconData) แถวละ 3
  /// ไม่มี [title] = ขาดแค่บางค่า: แถวเดียว ค่าอยู่ซ้าย [sub] ชิดขวา
  Widget _ptWaitCard(
      {String? title,
      required String sub,
      Widget? art,
      double artW = 0.0,
      bool artDown = false,
      List<(String, Object)> items = const [],
      Key? itemsKey}) {
    Widget item((String, Object) e) {
      return Row(children: [
        // ค่าที่ไม่มีภาพในชุดสัญญาณชีพ (GCS รูม่านตา) = ไอคอนสองโทนกลางของแอป
        SizedBox.square(
          dimension: 30.0,
          child: switch (e.$2) {
            final IconData ic => OverflowBox(
                maxWidth: 48.0,
                maxHeight: 48.0,
                child: _McGIcon(ic, size: 48.0, navy: true, frame: false)),
            final v => Image.asset('assets/images/$v.png',
                fit: BoxFit.contain, filterQuality: FilterQuality.medium),
          },
        ),
        const SizedBox(width: 6.0),
        Expanded(
            child: Text(e.$1,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(13.0, color: _ink2))),
      ]);
    }

    if (title == null) {
      return Container(
        height: 60.0,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        decoration: BoxDecoration(
          color: _panel,
          border: _ptCardLine,
          borderRadius: BorderRadius.circular(16.0),
        ),
        child: Row(children: [
          for (final e in items) Expanded(flex: 10, child: item(e)),
          Expanded(
            flex: 11,
            child: Text(sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: _t(13.0, color: _ink3)),
          ),
        ]),
      );
    }
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _panel,
        border: _ptCardLine,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Stack(children: [
        if (art != null)
          Positioned(
              right: 0.0,
              bottom: artDown ? 0.0 : null,
              top: artDown ? null : 0.0,
              child: art),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.0, 16.0, 16.0 + artW, 16.0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: _t(16.0, color: _inkTitle)),
              const SizedBox(height: 4.0),
              Text(sub, style: _t(13.5, color: _ink2, height: 1.45)),
            ]),
          ),
          if (items.isNotEmpty)
            Container(
              key: itemsKey,
              margin: const EdgeInsets.symmetric(horizontal: 16.0),
              padding: const EdgeInsets.symmetric(vertical: 10.0),
              decoration: const BoxDecoration(
                border: Border(
                    top: BorderSide(color: Color(0xFFDADCE0), width: 0.5)),
              ),
              child: Column(children: [
                for (var i = 0; i < items.length; i += 3)
                  SizedBox(
                    height: 44.0,
                    child: Row(children: [
                      for (var k = i; k < i + 3; k++)
                        Expanded(
                            child: k < items.length
                                ? item(items[k])
                                : const SizedBox.shrink()),
                    ]),
                  ),
              ]),
            ),
        ]),
      ]),
    );
  }

  /// งานวันนี้ยังไม่มี: งานมาจากคำสั่งแพทย์และ Observe (_ptDayEvents)
  Widget _ptTaskWait() => _ptWaitCard(
        title: 'ยังไม่มีงานวันนี้',
        sub: 'งานจากคำสั่งแพทย์และ Observe\nจะขึ้นที่นี่ตามเวลา',
        artW: 80.0,
        artDown: true,
        art: SizedBox.square(
          dimension: 76.0,
          child: _PtDocArt(
              art: Image.asset('assets/images/er_hero_standing_order.png',
                  filterQuality: FilterQuality.medium)),
        ),
      );

  /// น้ำหนัก (หน้าปัด) | ส่วนสูง + BMI BSA แบบ bento (ชุดเดียวกับหน้าผู้ป่วย)
  /// ใช้ทั้งหน้าผู้ป่วยและหน้าการส่งตรวจมือถือ (ผู้ใช้ 2026-12-14 "พวกนี้ล่ะ")
  Widget _ptBodyBento() {
    final c = _case;
    if (!erBodyKnown(c)) {
      final kg = c.added?.kg, cm = c.added?.cm;
      if (kg == null && cm == null) {
        return _ptWaitCard(sub: 'รอพยาบาลวัด', items: const [
          ('น้ำหนัก', 'er_vs_ic_wt'),
          ('ส่วนสูง', 'er_vs_ic_ht'),
        ]);
      }
      // วัดมาค่าเดียว: ค่าที่มี + ค่าที่ยังรอ (BMI BSA ต้องมีครบสองค่า)
      String f(double v) =>
          v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);
      Widget t(String lb, double? v, String unit) => Expanded(
          child: _ptTile(
              lb, v == null ? 'รอวัด' : f(v), v == null ? '' : unit, '', false,
              w: null,
              h: null,
              pad: const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 12.0)));
      return SizedBox(
        height: 76.0,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          t('น้ำหนัก', kg, 'kg'),
          const SizedBox(width: _ptTileGap),
          t('ส่วนสูง', cm, 'cm'),
        ]),
      );
    }
    final b = erBody(c);
    const bmiPad = EdgeInsets.fromLTRB(12.0, 8.0, 4.0, 8.0);
    // ค่าครั้งก่อน (visit ล่าสุดใน EMR) → ป้ายการเปลี่ยนแปลงมุมขวาบน แบบไทล์สัญญาณชีพ
    // ไม่มี visit ก่อน = ไม่มีป้าย (ไม่แต่งค่า)
    double? prevOf(String k) {
      final past = _emrPast[c.hn];
      if (past == null || past.isEmpty) return null;
      DateTime d(String s) {
        final p = s.split('/');
        return DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]));
      }

      final last = (past.entries.toList()
            ..sort((a, b) => d(b.key).compareTo(d(a.key))))
          .first
          .value;
      final v = last.vitals.where((x) => x.$1.startsWith(k)).firstOrNull;
      return v == null ? null : double.tryParse(v.$2);
    }

    final prevKg = prevOf('น้ำหนัก'), prevCm = prevOf('ส่วนสูง');
    Widget deltaPill(double from, double to) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
          decoration: BoxDecoration(
            color: _ptSurface,
            borderRadius: BorderRadius.circular(100.0),
          ),
          child: _vsDeltaChip(from, to, _ink2),
        );
    return SizedBox(
      height: 140.0,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: Container(
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.fromLTRB(12.0, 8.0, 8.0, 8.0),
            decoration: BoxDecoration(
              // กดไม่ได้ = ขาวขอบบาง (ผู้ใช้ 2026-12-09 "surface เฉพาะการ์ดที่กดได้")
              color: _ptWhite,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            ),
            child: Stack(clipBehavior: Clip.none, children: [
              // แนวไทล์สัญญาณชีพ (ผู้ใช้ 2026-12-09 "ตกแต่ง เอาแนว v/s"): ภาพล้นขอบขวา ถูกขอบไทล์ตัด
              // ภาพตาชั่ง/ส่วนสูงโทนฟ้าพาสเทล (คู่กับพาสเทลแดงของค่าผิดปกติ) ผู้ใช้ 2026-12-09
              // สัดส่วนเท่าไทล์ v/s (ภาพ 44 ในไทล์สูง 66 → ~92 ในไทล์สูง 140)
              // หน้าปัดเข็มวัดน้ำหนัก (ผู้ใช้ 2026-12-09 "visualize เป็นหน้าเข็มวัด")
              // ค่าอยู่ในหน้าปัด ใต้จุดหมุน (ผู้ใช้ 2026-12-09 "ค่าต้องไปอยู่ใน object")
              Positioned(
                top: 30.0,
                left: 0.0,
                right: 4.0,
                bottom: 4.0,
                child: IgnorePointer(child: _PtWeightDial(kg: b.kg)),
              ),
              // ป้ายบนสุด ตัวเลขล่างสุด ใช้ความสูงเต็มไทล์ (ผู้ใช้ 2026-12-09)
              Positioned.fill(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // เวลาวัด = ชุดสัญญาณชีพแรก (ตารางคัดกรองใช้น้ำหนัก/ส่วนสูงจากรอบนี้)
                      Row(children: [
                        Text('น้ำหนัก', style: _t(13.5, color: _inkTitle)),
                        const Spacer(),
                        if (prevKg != null) deltaPill(prevKg, b.kg),
                      ]),
                    ]),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 8.0),
        Expanded(
          child: Column(children: [
            Expanded(
              child: _ptTile('ส่วนสูง', '${b.cm}', 'cm', '', false,
                  chip: prevCm == null
                      ? null
                      : deltaPill(prevCm, b.cm.toDouble()),
                  art: ColorFiltered(
                      colorFilter: _ptPastelBlue,
                      child: _vsArtImg(
                          ErVital(
                              icon: Icons.monitor_weight_outlined,
                              label: 'ส่วนสูง',
                              unit: 'cm',
                              series: [b.cm.toDouble()],
                              color: _inkTitle),
                          1.0)),
                  w: null,
                  h: null),
            ),
            const SizedBox(height: 8.0),
            Expanded(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                        child: _ptTile('BMI', b.bmi.toStringAsFixed(1), 'kg/m²',
                            '', b.bmi < 18.5 || b.bmi >= 25.0,
                            w: null, h: null, minVal: 76.0, pad: bmiPad)),
                    const SizedBox(width: 8.0),
                    Expanded(
                        child: _ptTile(
                            'BSA', b.bsa.toStringAsFixed(2), 'm²', '', false,
                            w: null, h: null, minVal: 76.0, pad: bmiPad)),
                  ]),
            ),
          ]),
        ),
      ]),
    );
  }

  /// งานวันนี้ของผู้ป่วย (เวลา, ชื่องาน, ที่มา, รอบที่, จำนวนรอบ, ทำแล้ว, ผู้ทำ, ไปบันทึก) เรียงตามเวลา
  /// คำสั่งแพทย์ = ตารางงานชุดเดียวกับ timeline หน้าภาพรวม (_ovSchedule) · กิจกรรมพยาบาล = แผนรอบ Observe
  /// ไปบันทึก = งานที่ยังไม่ทำ (ยังไม่ถึงรอบ = ถามก่อน)
  List<
      (
        DateTime,
        String,
        String,
        int?,
        int?,
        bool,
        String?,
        Future<void> Function()?
      )> _ptDayEvents(_P p) {
    final now = DateTime.now();
    final evs = <(
      DateTime,
      String,
      String,
      int?,
      int?,
      bool,
      String?,
      Future<void> Function()?
    )>[];
    final canRecv = ErSession.instance.isNurse &&
        _steps.any((x) => x.$2 == 'รับคำสั่งแพทย์');
    for (final (t, task, k, n, done) in _ovSchedule(p.hn, all: true)) {
      final rs = _taskRounds['${p.hn}|${task.title}'] ?? const [];
      final by = !done
          ? null
          : k != null && k - 1 < rs.length
              ? rs[k - 1].$1
              : _taskDoneBy[task.title];
      evs.add((
        t,
        task.title,
        'คำสั่งแพทย์',
        k,
        n,
        done,
        by,
        canRecv && !done
            ? () async {
                HapticFeedback.selectionClick();
                if (!await _roundEarlyOk(task.title, t,
                    heading: 'ยังไม่ถึงเวลาทำคำสั่งนี้')) {
                  return;
                }
                _recvGo(task.title);
              }
            // แพทย์ / ทำแล้ว = ดูรายการนี้ในหน้าคำสั่งแพทย์ (กาง + เลื่อนไปให้เห็น + ไฮไลต์)
            // (ผู้ใช้ 2026-12-17 "ทำไมกดแล้วไม่มีไรเกิดขึ้น" ตอนล็อกอินเป็นแพทย์)
            : () async {
                HapticFeedback.selectionClick();
                _recvViewSaved(task.title);
              },
      ));
    }
    final canObs =
        ErSession.instance.isNurse && _steps.any((x) => x.$2 == 'สังเกตอาการ');
    final d = _obsDrafts[p.hn];
    final who = d?.editing?.by ?? ErSession.instance.user?.name;
    for (final (ai, a) in (d?.plan ?? const <_ObsAct>[]).indexed) {
      final plan = _obsActPlan(a);
      for (final (k, (t, did)) in plan.indexed) {
        evs.add((
          did ?? t,
          a.name,
          // ที่มา = เมนู Observe (ป้ายห้อยท้ายชื่องาน)
          'Observe',
          k + 1,
          plan.length,
          did != null,
          did != null ? who : null,
          canObs && did == null
              ? () => _obsRecordGo(p, ai)
              // แพทย์ / ทำแล้ว = ดูกิจกรรมนี้ในหน้า Observe (แท็บสังเกตอาการ การ์ดกางไว้)
              : () async {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _obsFolderTab = 0;
                    _obsRecOpen.add(a.name);
                  });
                  _ptDetGo(_obsTab);
                },
        ));
      }
    }
    evs.removeWhere((e) => !DateUtils.isSameDay(e.$1, now));
    evs.sort((a, b) => a.$1.compareTo(b.$1));
    return evs;
  }

  /// การ์ดงาน 1 งาน = บล็อกงานของ timeline หน้าภาพรวม (ผู้ใช้ 2026-12-17 "ให้แต่ละ task มันเป็น card like this")
  /// พื้นตามสถานะ (ทำแล้ว เขียวอ่อน · เลยเวลา แดงอ่อน · ยังไม่ถึง กรมท่าอ่อน) · ภาพหมวดงานเอียงมุมขวาบน จางลงล่าง
  /// ชื่อสั้น (ตัดความถี่/จำนวนรอบ) · บรรทัดรอง = เวลา + รอบ (เลยเวลา = "เลย x นาที" แดง · ทำแล้ว = ✓)
  /// + ป้ายที่มา (คำสั่งแพทย์ / Observe) แคปซูลขาวแบบป้าย +N · แตะงานที่ยังไม่ทำ = ไปบันทึก
  Widget _ptDayItem(
      (
        DateTime,
        String,
        String,
        int?,
        int?,
        bool,
        String?,
        Future<void> Function()?
      ) e,
      Map<String, String> cats) {
    final now = DateTime.now();
    final (t, title, src, k, n, done, _, go) = e;
    final late = !done && !t.isAfter(now);
    final lateMin = now.difference(t).inMinutes;
    final name = title
        .replaceAll(RegExp(r'\s*×\s*\d+\s*$'), '')
        .replaceAll(RegExp(r'\s*ทุก\s*\d+\s*(นาที|ชม\.?|ชั่วโมง)'), '')
        .replaceFirstMapped(
            RegExp(r'^(Observe อาการ)\s*\d+\s*ชม\.?$'), (m) => m[1]!)
        .trim();
    final hm = '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')} น.';
    final sub = late
        ? (lateMin < 1
            ? 'เพิ่งเลยเวลา'
            : lateMin < 60
                ? 'เลย $lateMin นาที'
                : 'เลย ${lateMin ~/ 60} ชม.')
        : [hm, if (k != null && n != null) 'รอบ $k/$n'].join('  ');
    // สีตามกฎ 60-30-10 (ผู้ใช้ 2026-12-17 "check เรื่องสีด้วย"): ทุกการ์ด = surface ขาวบนพื้นหน้า EFF4F8
    // เลยเวลา = ตัวอักษร "เลย x นาที" แดงอย่างเดียว ไม่ทาพื้นแดง (ผู้ใช้ "ผมไม่ชอบสีแบบนี้")
    // ทำแล้ว = ตัวจาง เขียวเฉพาะ ✓ · ไม่ใช้ฟ้า/เขียวทาพื้นการ์ด
    const tint = _panel;
    // มุม 16 เท่าการ์ดสัญญาณชีพ/น้ำหนักในหน้าเดียวกัน (ผู้ใช้ 2026-12-17 "check border radius consistency")
    return _Press(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: go,
        child: Container(
          height: 84.0,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: tint,
            border: _ptCardLine,
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: Stack(children: [
            // ภาพหมวดงาน: เล็ก มุมขวาล่าง ล้นขอบเล็กน้อย จาง ๆ
            // (ผู้ใช้ 2026-12-17 "รูปใน timeline card ใหญ่ไป" · "เอาให้รูปอยู่มุมขวาล่าง จาง ๆ")
            Positioned(
              right: -4.0,
              bottom: -6.0,
              child: Opacity(
                opacity: 0.35,
                child: Image.asset(_ovTaskArt(_caseP().hn, title, cats),
                    width: 44.0, height: 44.0),
              ),
            ),
            Positioned(
              left: 12.0,
              right: 44.0,
              top: 0.0,
              bottom: 0.0,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // ป้ายที่มาอยู่บนชื่องาน (ผู้ใช้ 2026-12-17 "เอา badge task type ไว้บน title") · แคปซูลขาว (แบบป้าย +N ของบล็อกหน้าภาพรวม)
                    Container(
                      height: 18.0,
                      padding: const EdgeInsets.symmetric(horizontal: 7.0),
                      // บนการ์ดขาว = แคปซูลสีพื้นหน้า EFF4F8
                      decoration: BoxDecoration(
                        color: _phBg,
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        child: Text(src,
                            style: _t(11.0,
                                color: _ink2, weight: FontWeight.w500)),
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(14.0,
                            color: done ? _ink3 : _inkTitle,
                            weight: FontWeight.w700)),
                    const SizedBox(height: 2.0),
                    Row(children: [
                      if (done) ...[
                        Icon(Icons.check_circle_rounded,
                            size: 13.0, color: _green),
                        const SizedBox(width: 4.0),
                      ],
                      Flexible(
                        child: Text(sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _num(12.5,
                                color: late ? _red : _ink3,
                                weight:
                                    late ? FontWeight.w600 : FontWeight.w500)),
                      ),
                    ]),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  /// การ์ดงานวันนี้บนหน้าผู้ป่วย = ทางเข้าหน้างานวันนี้ (ผู้ใช้ 2026-12-17 "เอาให้มันเป็นหน้าของมันเลย")
  /// หัวข้อ "งานวันนี้ ›" = เข้าหน้า · การ์ด = งานด่วนที่สุด 2 งาน (เลยเวลาก่อน ไม่มีก็รอบถัดไป) แถวแบบ agenda
  /// ไม่มีงานวันนี้ = null (ไม่มีส่วนนี้ ไม่มีชิปสารบัญ)
  Widget? _ptTasks(_P p) {
    final now = DateTime.now();
    final evs = _ptDayEvents(p);
    // ทุกผู้ป่วยมีส่วนงานวันนี้ (ผู้ใช้ 2026-12-17 "timeline card should be at every patient details page")
    _ptHasTasks = true;
    bool late(DateTime t, bool done) => !done && !t.isAfter(now);
    final lateN = evs.where((e) => late(e.$1, e.$6)).length;
    final doneN = evs.where((e) => e.$6).length;
    // งานในกอง = เลยเวลาทั้งหมด + ที่จะถึงใน 2 ชม. (ไม่มีเลย = งานถัดไปใบเดียว) · ด่วนสุดอยู่บน
    final todo = [
      for (final e in evs)
        if (!e.$6) e
    ];
    final soon = [
      for (final e in todo)
        if (late(e.$1, false) ||
            e.$1.isBefore(now.add(const Duration(hours: 2))))
          e
    ];
    final shown = soon.isEmpty ? todo.take(1).toList() : soon;
    final cats = _soCatMap(p.hn);
    void openPage() {
      _ptTaskType = null;
      _ptDetGo(_ptTaskPage);
    }

    // การ์ดซ้อน (ผู้ใช้ 2026-12-17 "ถ้ามีเยอะเอาเป็น stacked เพื่อเพิ่ม visual ว่ามันมีหลายอัน")
    // แบบการ์ดแจ้งเตือนหน้าภาพรวม (_ovAlertStack): หุบ = ใบบนเต็ม + ขอบใบถัดไปโผล่ใต้ 2 ชั้น (แคบลง เข้มขึ้น)
    // แตะกอง = กางเป็นรายการ · กางแล้วแตะใบ = ไปบันทึก/ดูรายการ · "ย่อ" = ซ้อนกลับ
    const h = 84.0, gap = 8.0, step = 8.0, inset = 10.0;
    final n = shown.length;
    final open = _ptStackOpen || n <= 1;
    final total = n == 0
        ? 0.0
        : open
            ? n * h + (n - 1) * gap
            : h + step * math.min(2, n - 1);
    void toggle() {
      HapticFeedback.selectionClick();
      setState(() => _ptStackOpen = !_ptStackOpen);
    }

    // [j] = งานลำดับที่ j ใน shown · [i] = ช่องในกอง (0 = ใบหน้า) · [t] = ความคืบหน้าการสลับใบ 0..1
    // หุบ = ใบหน้าลงไปท้ายกอง (ผู้ใช้ 2026-12-17 เลือก "ใบหน้าลงไปท้ายกอง" หลังลอง ปัดซ้าย/จาง/rolodex):
    // ครึ่งแรก ใบหน้าเลื่อนลงต่ำกว่ากอง เนื้อหาจางเป็นแผ่นขาว · ครึ่งหลัง ลอดไปอยู่ชั้นล่างสุด (แคบลงตามชั้น)
    // ตลอดรอบ ใบหลังทุกใบขยับขึ้นหนึ่งชั้น · ใบถัดไปเนื้อหาจางเข้าช่วงท้าย
    // ไม่ใช้ Opacity (จางทับ WebView 3D = เป็นสีเทา): จางด้วยแผ่นขาวทับแทน · สลับชั้นตอนทั้งสองใบเป็นแผ่นขาว
    Widget layer(int j, int i, double t) {
      final back = math.min(n - 1, 2).toDouble();
      final leaving = !open && i == 0 && t > 0.0;
      // ลงพอเห็นว่าออกจากกอง ไม่ทับหัวข้อส่วนถัดไปมาก
      const drop = 24.0;
      double d, top;
      if (open) {
        d = 0.0;
        top = i * (h + gap);
      } else if (leaving) {
        if (t < 0.5) {
          d = 0.0;
          top = drop * Curves.easeOutCubic.transform(t / 0.5);
        } else {
          final p = Curves.easeInOutCubic.transform((t - 0.5) / 0.5);
          d = back * p;
          top = drop + (back * step - drop) * p;
        }
      } else {
        d = math.min(
            math.max(i - Curves.easeInOutCubic.transform(t), 0.0), 2.0);
        top = d * step;
      }
      Widget child = _ptDayItem(shown[j], cats);
      if (!open) {
        const blank = DecoratedBox(
          decoration: BoxDecoration(
            color: _panel,
            border: _ptCardLine,
            borderRadius: BorderRadius.all(Radius.circular(16.0)),
          ),
        );
        // ความขาวทับเนื้อหา: 0 = เห็นเนื้อหาเต็ม · 1 = แผ่นขาวเปล่า
        final veil = i == 0
            ? (leaving ? ((t - 0.08) / 0.34).clamp(0.0, 1.0) : 0.0)
            : i == 1 && t > 0.0
                ? 1.0 -
                    Curves.easeOut
                        .transform(((t - 0.55) / 0.45).clamp(0.0, 1.0))
                : 1.0;
        child = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: toggle,
          child: AbsorbPointer(
            child: veil <= 0.0
                ? child
                : veil >= 1.0
                    ? blank
                    : Stack(fit: StackFit.expand, children: [
                        child,
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: _panel.withValues(alpha: veil),
                            borderRadius:
                                const BorderRadius.all(Radius.circular(16.0)),
                          ),
                        ),
                      ]),
          ),
        );
      }
      return AnimatedPositioned(
        key: ValueKey('pt-task-$j'),
        // ระหว่างสลับ = ตามเฟรมของตัวขับ (ไม่หน่วง) · กาง/หุบ = เลื่อนนุ่ม
        duration: t > 0.0
            ? Duration.zero
            : Duration(milliseconds: 360 + (open ? math.min(i, 8) * 24 : 0)),
        curve: Curves.easeOutCubic,
        left: d * inset,
        right: d * inset,
        top: top,
        height: h,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.0),
            // หุบ = เงาสั้นคมชิดขอบล่างแยกชั้น ไม่ฟุ้งเป็นหมอกรอบการ์ด
            // (ผู้ใช้ 2026-12-17 "เงาเข้มไป" → "เงาแปลก ๆ")
            // ใบล่างสุดไม่มีเงา (ผู้ใช้ 2026-12-17 "เอาเงาการ์ดล่างสุดออก")
            boxShadow: !open && n > 1 && d < math.min(2, n - 1)
                ? const [
                    BoxShadow(
                        color: Color(0x120B1B3F),
                        blurRadius: 2.0,
                        spreadRadius: -0.5,
                        offset: Offset(0.0, 1.0)),
                  ]
                : null,
          ),
          child: child,
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // หัวข้อ + › = เข้าหน้างานวันนี้ (ผู้ใช้ 2026-12-17 "เอาให้ title มัน chevron แล้วก็เข้าไปเป็นหน้า")
      // ขวา = เลยเวลา (แดง) หรือทำแล้วกี่งาน · กองกางอยู่ = ปุ่ม "ย่อ"
      _ptSecHead(Row(children: [
        GestureDetector(
          key: _ptIdxKeys[0],
          behavior: HitTestBehavior.opaque,
          onTap: openPage,
          child: Row(children: [
            Text('การดูแลผู้ป่วยวันนี้', style: _t(14.0, color: _ink)),
            const Icon(Icons.chevron_right_rounded, size: 20.0, color: _ink),
          ]),
        ),
        const Spacer(),
        if (_ptStackOpen && n > 1)
          _Press(
            radius: 100.0,
            child: GestureDetector(
              onTap: toggle,
              child: Container(
                height: 28.0,
                padding: const EdgeInsets.fromLTRB(12.0, 0.0, 8.0, 0.0),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(100.0),
                  border:
                      Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('ย่อ', style: _t(12.5, color: _ink)),
                  const Icon(Icons.keyboard_arrow_up_rounded,
                      size: 18.0, color: _ink),
                ]),
              ),
            ),
          )
        // เลยเวลา = ป้าย + Solar History 2 (Figma 1801:208 ผู้ใช้ 2026-12-17)
        // ย่อสัดส่วนจากแบบ (ตัวอักษร 20 → 13) ให้พอดีแถวหัวข้อ
        else if (lateN > 0)
          // ขนาดเท่าปุ่ม "ย่อ" ในแถวเดียวกัน (สูง 28) ไม่ให้ป้ายดูโดด (ผู้ใช้ 2026-12-17)
          // ไม่มีพื้น/ขอบ เหลือไอคอน + ข้อความแดง (ผู้ใช้ 2026-12-17 "เอาเหลือแต่ icon and text")
          SizedBox(
            height: 28.0,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              _SolarIcon('sol-history2', size: 16.0, stroke: 1.0, color: _red),
              const SizedBox(width: 4.0),
              Text('เกินเวลา $lateN รายการ', style: _t(12.5, color: _red)),
            ]),
          )
        else if (evs.isNotEmpty)
          Text('ทำแล้ว $doneN/${evs.length}', style: _t(12.0, color: _ink3)),
      ])),
      const SizedBox(height: _ptSecBot),
      // ไม่มีงาน = บอกที่มาของงาน · ทำครบ = การ์ดขาวข้อความเดียว
      if (evs.isEmpty)
        _ptTaskWait()
      else if (n == 0)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          decoration: BoxDecoration(
            color: _panel,
            border: _ptCardLine,
            borderRadius: BorderRadius.circular(16.0),
          ),
          child:
              Text('ทำครบทุกงานของวันนี้แล้ว', style: _t(14.0, color: _green)),
        )
      else
        AnimatedContainer(
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          height: total,
          child: _PtShuffle(
            n: n,
            // หุบ + หลายใบ = สลับใบหน้าทุก 3.2 วินาที (ปิดเมื่อระบบลดการเคลื่อนไหว) · กาง = ลำดับเดิม ด่วนสุดบนสุด
            on: !open && n > 1 && !MediaQuery.disableAnimationsOf(context),
            builder: (r, t) {
              final tt = open ? 0.0 : t;
              int at(int i) => open ? i : (i + r) % n;
              // ครึ่งหลัง ใบที่ลงไปวาดก่อนสุด (อยู่หลังกอง) · ครึ่งแรกอยู่บนสุด
              return Stack(clipBehavior: Clip.none, children: [
                if (tt >= 0.5) layer(at(0), 0, tt),
                for (var i = n - 1; i >= 1; i--) layer(at(i), i, tt),
                if (tt < 0.5) layer(at(0), 0, tt),
              ]);
            },
          ),
        ),
    ]);
  }

  /// ชนิดงาน (ผู้ใช้ 2026-12-17 "task type แบบ การให้ยา หัตถการ อื่น ๆ"): หมวดในใบคำสั่งแพทย์
  /// (ชื่อเดียวกับหัวกลุ่มหน้าคำสั่งแพทย์) · กิจกรรมจาก Observe และหมวดอื่น = อื่น ๆ
  /// ที่มา (คำสั่งแพทย์ / Observe) แยกเป็นป้ายห้อยท้ายชื่องาน ไม่ใช่ชนิดงาน
  /// ชนิดงาน = ตามภาพประกอบบนการ์ด timeline (_ovTaskArt) ให้ตัวกรองตรงกับที่เห็น
  /// (ผู้ใช้ 2026-12-17 "update ให้สอดคล้องกับ task type on timeline")
  String _ptTaskTypeOf(String title, String src, Map<String, String> cats) =>
      switch (_ovTaskArt(_caseP().hn, title, cats)) {
        'assets/images/er_os_med.png' => 'การให้ยา',
        'assets/images/er_os_lab.png' => 'Lab',
        'assets/images/er_os_xray.png' => 'X-ray',
        'assets/images/er_os_proc_cap.png' => 'หัตถการ',
        _ => 'อื่น ๆ',
      };

  /// ปุ่มกรองประเภทงานขวาของแถบหัวหน้างานวันนี้ (ผู้ใช้ 2026-12-17 "header เพิ่มปุ่มให้กรองแยกตาม task type")
  /// หน้าตาเดียวกับตัวกรองหน้าคำสั่งแพทย์ (_soNurseHeaderPick) · แผ่นล่าง: ทั้งหมด + ประเภทที่มีงานวันนี้ (จำนวนงาน)
  Widget? _ptTaskTypePick() {
    final p = _caseP();
    final cats = _soCatMap(p.hn);
    final evs = _ptDayEvents(p);
    if (evs.isEmpty) return null;
    final count = <String, int>{};
    for (final e in evs) {
      final k = _ptTaskTypeOf(e.$2, e.$3, cats);
      count[k] = (count[k] ?? 0) + 1;
    }
    // แผ่นกรองแบบมือถือ (ผู้ใช้ 2026-12-17 "ไม่เลิศ"): พื้น EFF4F8 · การ์ดขาวใบเดียว
    // แถว = ภาพหมวดคำสั่ง (ชุดเดียวกับบล็อกงานหน้าภาพรวม) · ชื่อชนิด · จำนวนงานขวา · ✓ ที่เลือก
    // ชนิดที่ไม่มีงานวันนี้ = จาง แตะไม่ได้
    Future<void> pick() async {
      HapticFeedback.selectionClick();
      final opts = <(String, String, String, int)>[
        ('', 'ทั้งหมด', 'assets/images/er_obs_round_add.png', evs.length),
        (
          'การให้ยา',
          'การให้ยา',
          'assets/images/er_os_med.png',
          count['การให้ยา'] ?? 0
        ),
        ('Lab', 'Lab', 'assets/images/er_os_lab.png', count['Lab'] ?? 0),
        ('X-ray', 'X-ray', 'assets/images/er_os_xray.png', count['X-ray'] ?? 0),
        (
          'หัตถการ',
          'หัตถการ',
          'assets/images/er_os_proc_cap.png',
          count['หัตถการ'] ?? 0
        ),
        (
          'อื่น ๆ',
          'อื่น ๆ',
          'assets/images/er_os_other.png',
          count['อื่น ๆ'] ?? 0
        ),
      ];
      final cur = _ptTaskType ?? '';
      final r = await _placedSheet<String>(
        context: context,
        isScrollControlled: true,
        cardColor: _phBg,
        builder: (ctx) => Column(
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
                          Text('แสดงงาน', style: _t(20.0, color: _inkTitle)),
                          Text('กรองตามชนิดงานของวันนี้',
                              style: _t(13.0, color: _ink3)),
                        ]),
                  ),
                  IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: _ink2)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
                child: _phGroup([
                  for (final (v, label, art, n) in opts)
                    Opacity(
                      opacity: n == 0 ? 0.45 : 1.0,
                      child: Material(
                        color: _panel,
                        child: InkWell(
                          onTap: n == 0
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  Navigator.pop(ctx, v);
                                },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                                12.0, 10.0, 16.0, 10.0),
                            child: Row(children: [
                              SizedBox.square(
                                dimension: 40.0,
                                child: Image.asset(art,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.medium),
                              ),
                              const SizedBox(width: 12.0),
                              Expanded(
                                child: Text(label,
                                    style: _t(15.0,
                                        color: v == cur ? _blue : _inkTitle)),
                              ),
                              Text('$n งาน',
                                  style: _num(13.5,
                                      color: _ink3, weight: FontWeight.w500)),
                              SizedBox(
                                width: 32.0,
                                child: v == cur
                                    ? const Align(
                                        alignment: Alignment.centerRight,
                                        child: Icon(Icons.check_rounded,
                                            size: 22.0, color: _blue))
                                    : null,
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ]),
      );
      if (r != null && mounted) {
        setState(() => _ptTaskType = r.isEmpty ? null : r);
      }
    }

    return _Press(
      radius: 100.0,
      child: GestureDetector(
        onTap: pick,
        child: Container(
          height: 44.0,
          padding: const EdgeInsets.fromLTRB(14.0, 0.0, 10.0, 0.0),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(100.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.filter_list_rounded, size: 18.0, color: _blue),
            const SizedBox(width: 8.0),
            Text(_ptTaskType ?? 'ทั้งหมด',
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w500)),
            const SizedBox(width: 2.0),
            const Icon(Icons.expand_more_rounded, size: 20.0, color: _ink2),
          ]),
        ),
      ),
    );
  }

  /// หน้างานวันนี้ (หน้าย่อยของผู้ป่วยบนมือถือ): timeline แนวตั้งทั้งวัน
  /// (ผู้ใช้ 2026-12-17 "day timeline เหมือนในหน้าภาพรวม" · "timeline แนวตั้ง" · "เป็นหน้าของมันเลย")
  /// คั่นหัวชั่วโมง · เส้นตอนนี้ (ป้ายเวลากรมท่าแบบหัวเส้นตอนนี้ของหน้าภาพรวม) · กรองตามประเภทงาน (_ptTaskType)
  /// ไม่เลื่อนไปตอนนี้เอง (ensureVisible เลื่อนตัวนอกด้วย hero หุบค้าง ดึงกลับไม่ได้)
  Widget _ptTaskPageBody() {
    // ค่ากรองเดิมที่ไม่ใช่ชนิดงานแล้ว = ทั้งหมด
    if (!const ['การให้ยา', 'Lab', 'X-ray', 'หัตถการ', 'อื่น ๆ']
        .contains(_ptTaskType)) {
      _ptTaskType = null;
    }
    final p = _caseP();
    final now = DateTime.now();
    final cats = _soCatMap(p.hn);
    // กรองตามประเภทงาน (ปุ่มกรองขวาของแถบหัว · ผู้ใช้ 2026-12-17)
    final typed = [
      for (final e in _ptDayEvents(p))
        if (_ptTaskType == null ||
            _ptTaskTypeOf(e.$2, e.$3, cats) == _ptTaskType)
          e
    ];
    bool isLate(e) => !e.$6 && !e.$1.isAfter(now);
    final nLate = typed.where(isLate).length;
    final nTodo = typed.where((e) => !e.$6).length;
    final evs = [
      for (final e in typed)
        if (switch (_ptTaskState) {
          'late' => isLate(e),
          'todo' => !e.$6,
          _ => true,
        })
          e
    ];
    // ชิปเลือกสถานะ แบบชิปสารบัญหน้าผู้ป่วย (เลือก = กรมท่า · อื่น = ขาวขอบเทา) + จำนวนงาน
    Widget chip(String? key, String label, int n, bool shadow) {
      final on = _ptTaskState == key;
      return _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _ptTaskState = key);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            // ขนาด/เงาเดียวกับปุ่มค้างบนหน้าขั้น (_phPillRow): สูง 40 · เงากรมท่าโปร่งเฉพาะตอนค้าง
            height: 40.0,
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? _blue : _panel,
              borderRadius: BorderRadius.circular(100.0),
              border: Border.all(
                  color: on ? _blue : const Color(0xFFDADCE0), width: 0.5),
              boxShadow: [
                BoxShadow(
                  color: _blue.withValues(alpha: shadow ? 0.08 : 0.0),
                  blurRadius: 10.0,
                  offset: const Offset(0.0, 3.0),
                ),
              ],
            ),
            child: Text('$label $n',
                style: _t(14.0, color: on ? Colors.white : _inkTitle)),
          ),
        ),
      );
    }

    final chips = ValueListenableBuilder<bool>(
      valueListenable: _ptTaskChipShadow,
      builder: (_, sh, __) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Row(children: [
          chip(null, 'ทั้งหมด', typed.length, sh),
          const SizedBox(width: 8.0),
          chip('late', 'เลยเวลา', nLate, sh),
          const SizedBox(width: 8.0),
          chip('todo', 'ยังไม่ได้ทำ', nTodo, sh),
        ]),
      ),
    );
    // ชิปค้างบนตามกฎ sticky pills (ผู้ใช้ 2026-12-17 "sticky" → "sticky ผิดกฎ"):
    // ไม่มีพื้นแถบ เนื้อหาเลื่อนลอดใต้ชิป · hero → ชิป 16 · ชิป → การ์ดแรก 16 · เงาเฉพาะตอนเนื้อหาลอดใต้
    Widget sticky(Widget list) => Stack(children: [
          Positioned.fill(
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
                  final on = n.metrics.pixels > 0.5;
                  if (_ptTaskChipShadow.value != on) {
                    _ptTaskChipShadow.value = on;
                  }
                }
                return false;
              },
              child: list,
            ),
          ),
          Positioned(left: 0.0, right: 0.0, top: 16.0, child: chips),
        ]);
    const chipsH = 16.0 + 40.0 + 16.0;
    if (evs.isEmpty) {
      return sticky(ListView(
        padding: const EdgeInsets.fromLTRB(16.0, chipsH, 16.0, 0.0),
        children: [
          if (_ptTaskState == null && _ptTaskType == null)
            _ptTaskWait()
          else ...[
            const SizedBox(height: 24.0),
            Text(
                switch (_ptTaskState) {
                  'late' => 'ไม่มีงานที่เลยเวลา',
                  'todo' => 'ทำครบทุกงานแล้ว',
                  _ => 'ไม่มีงานประเภท$_ptTaskType วันนี้',
                },
                textAlign: TextAlign.center,
                style: _t(14.0, color: _ink3)),
          ],
        ],
      ));
    }
    // day timeline (ผู้ใช้ 2026-12-17 "มันขาด style day timeline ไปแล้วเนี่ย"):
    // ซ้าย = ป้ายชั่วโมง (ที่การ์ดแรกของชั่วโมง แบบมุมมองวันของปฏิทิน) · ราง = เส้นแนวตั้งต่อเนื่อง + จุดของงาน
    // (ทำแล้ว เขียว · เลยเวลา แดง · ยังไม่ถึง วงกรมท่า) · ขวา = การ์ดงาน · เส้นตอนนี้ตัดรางพร้อมป้ายเวลากรมท่า
    const labelW = 62.0, railW = 20.0, cardH = 84.0, gap = 8.0;
    const railCol = Color(0xFFD5DCE6);
    Widget rail({required bool first, required bool last, Widget? dot}) =>
        SizedBox(
          width: railW,
          child: Stack(alignment: Alignment.topCenter, children: [
            Positioned(
              top: first ? cardH / 2 : 0.0,
              bottom: last ? null : 0.0,
              height: last ? cardH / 2 : null,
              child: Container(width: 2.0, color: railCol),
            ),
            if (dot != null) Positioned(top: cardH / 2 - 6.0, child: dot),
          ]),
        );
    Widget dotOf(bool done, bool late) => Container(
          width: 12.0,
          height: 12.0,
          decoration: BoxDecoration(
            color: done
                ? _green
                : late
                    ? _red
                    : _panel,
            shape: BoxShape.circle,
            border: done || late ? null : Border.all(color: _blue, width: 2.0),
          ),
        );
    // ทุกเวลาลงท้าย น. (_clock · กฎเวลาในหน้าจอ ER)
    final nowHm = _clock('${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}');
    Widget nowRow({required bool first, required bool last}) => SizedBox(
          height: 28.0,
          child: Row(children: [
            SizedBox(
              width: labelW,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6.0, vertical: 3.0),
                  decoration: BoxDecoration(
                    color: _blue,
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                  child: Text(nowHm,
                      style: _num(11.5,
                          color: Colors.white, weight: FontWeight.w700)),
                ),
              ),
            ),
            SizedBox(
              width: railW,
              child: Stack(alignment: Alignment.center, children: [
                Positioned(
                  top: first ? 14.0 : 0.0,
                  bottom: last ? 14.0 : 0.0,
                  child: Container(width: 2.0, color: railCol),
                ),
                Container(
                  width: 10.0,
                  height: 10.0,
                  decoration:
                      const BoxDecoration(color: _blue, shape: BoxShape.circle),
                ),
              ]),
            ),
            Expanded(child: Container(height: 1.5, color: _blue)),
          ]),
        );
    final kids = <Widget>[];
    var nowDone = false;
    int? hour;
    for (final (ei, e) in evs.indexed) {
      final first = ei == 0 && kids.isEmpty;
      final last = ei == evs.length - 1;
      if (!nowDone && e.$1.isAfter(now)) {
        kids.add(nowRow(first: first, last: false));
        nowDone = true;
      }
      final newHour = e.$1.hour != hour;
      hour = e.$1.hour;
      final late = !e.$6 && !e.$1.isAfter(now);
      kids.add(IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: labelW,
            child: newHour
                ? Padding(
                    padding: const EdgeInsets.only(top: cardH / 2 - 9.0),
                    child: Text(_clock('${hour.toString().padLeft(2, '0')}:00'),
                        style:
                            _num(13.0, color: _ink2, weight: FontWeight.w600)),
                  )
                : null,
          ),
          rail(
              first: first && kids.isEmpty,
              last: last && nowDone,
              dot: dotOf(e.$6, late)),
          const SizedBox(width: 8.0),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0.0 : gap),
              child: _ptDayItem(e, cats),
            ),
          ),
        ]),
      ));
    }
    if (!nowDone) kids.add(nowRow(first: false, last: true));

    // หน้าย่อยเลื่อนในตัวเอง (แบบหน้าอื่นของผู้ป่วย) · ท้ายเว้นพ้นแถบเมนูล่าง
    return sticky(ListView(
      padding: EdgeInsets.fromLTRB(16.0, chipsH, 16.0,
          48.0 + 24.0 + MediaQuery.paddingOf(context).bottom),
      children: kids,
    ));
  }

  Widget _ptVitalsCompact() {
    final c = _case;
    // ไทล์แบบ _ovVsTile (150×66 ขอบเทาบาง มุม 16 · ผิดปกติ = ไล่แดงจาง ค่าแดง)
    // [art] = ภาพประกอบมุมขวาล่างแบบไทล์สัญญาณชีพ (น้ำหนัก/ส่วนสูง = ภาพชุดเดียวกับการ์ดคัดกรอง _vsArtImg)
    // [artWhole] = ภาพตัวหนังสือ (BMI/BSA) ต้องเห็นครบทุกตัว: วางในการ์ด ไม่ล้นขอบ (ผู้ใช้ 2026-12-08)
    // น้ำหนัก/ส่วนสูงวัดพร้อมสัญญาณชีพรอบแรก (ค่าเดียวกับตารางคัดกรอง erBody)
    final bodyAt = c.blank
        ? (c.added?.bodyAt == null ? '' : _clock(c.added!.bodyAt!))
        : c.times.isEmpty
            ? ''
            : _clock(c.times.first);
    // ผู้ป่วยใหม่ยังไม่ได้วัดอะไรเลย: รวมเป็นการ์ดเดียว ไม่ใช่หัวข้อว่างเรียงกัน (ผู้ใช้ 2026-12-23)
    if (c.blank &&
        c.times.isEmpty &&
        c.added?.kg == null &&
        c.added?.cm == null &&
        _ptNeuroMiss(c).length == 2) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16.0, _ptSecTop, 16.0, 0.0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _ptSecHead(Text('ผลวัดและการประเมิน', style: _t(14.0, color: _ink))),
          const SizedBox(height: _ptSecBot),
          KeyedSubtree(
            key: _ptIdxKeys[1],
            child: _ptWaitCard(
              title: 'รอผลจากพยาบาล',
              sub: 'วัดตอนคัดกรองหรือข้างเตียง\nค่าล่าสุดจะขึ้นที่นี่',
              artW: 126.0,
              art: Padding(
                padding: const EdgeInsets.only(top: 18.0, right: 12.0),
                child: Image.asset('assets/images/er_hero_triage.png',
                    width: 124.0, filterQuality: FilterQuality.medium),
              ),
              itemsKey: _ptIdxKeys[2],
              items: [
                const ('น้ำหนัก', 'er_vs_ic_wt'),
                const ('ส่วนสูง', 'er_vs_ic_ht'),
                const ('อุณหภูมิ', 'er_vs_ic_bt'),
                const ('ชีพจร', 'er_vs_ic_hr'),
                const ('ความดัน', 'er_vs_ic_bp'),
                const ('หายใจ', 'er_vs_ic_rr'),
                const ('ออกซิเจน', 'er_vs_ic_spo2'),
                ..._ptNeuroMiss(c),
              ],
            ),
          ),
        ]),
      );
    }
    return Container(
      // ล่างไม่เว้น: ระยะถึงการ์ดถัดไป = ช่อง 10 ของรายการ เท่าระหว่างการ์ดอื่น (ผู้ใช้ 2026-12-08)
      padding: const EdgeInsets.fromLTRB(16.0, _ptSecTop, 16.0, 0.0),
      // ไม่มีพื้นขาว อยู่บนพื้นเทาใต้การ์ดโปรไฟล์ (ผู้ใช้ 2026-12-09 "ไม่ต้องมี white bg")
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // น้ำหนักและส่วนสูง (+ BMI BSA) อยู่บนสัญญาณชีพ (ผู้ใช้ 2026-12-09 "ขยับไปแสดงบน v/s")
        // เวลาวัดชิดขวาของหัวข้อ แบบแถวสัญญาณชีพ (ผู้ใช้ 2026-12-09)
        _ptSecHead(Row(key: _ptIdxKeys[1], children: [
          Expanded(
              child: Text('น้ำหนักและส่วนสูง', style: _t(14.0, color: _ink))),
          if (c.added?.bodyFrom case final d?)
            Text('จาก visit ล่าสุด $d', style: _t(12.0, color: _ink3))
          else if (bodyAt.isNotEmpty)
            Text('วัดเมื่อ $bodyAt', style: _t(12.0, color: _ink3)),
        ])),
        const SizedBox(height: _ptSecBot),
        // bento (ผู้ใช้ 2026-12-09 เลือก "น้ำหนักใหญ่ซ้าย"):
        // ซ้าย = น้ำหนักตัวเลขใหญ่ + ภาพตาชั่ง · ขวาบน = ส่วนสูง · ขวาล่าง = BMI | BSA (ช่องแคบ ไม่มีภาพ)
        // BMI นอก 18.5–24.9 (WHO) = ผิดปกติ แบบแท็บเล็ต (_bodyRow)
        _ptBodyBento(),
        const SizedBox(height: _ptSecTop),
        // ไม่มีแถวหัวการ์ด (ภาพ + ชื่อ + ปุ่มบันทึกครั้งใหม่) ผู้ใช้ 2026-12-09
        // เหลือหัวข้อย่อยแบบน้ำหนักและส่วนสูง · เวลาวัดล่าสุดชิดขวา
        _ptSecHead(Row(key: _ptIdxKeys[2], children: [
          Expanded(child: Text('สัญญาณชีพ', style: _t(14.0, color: _ink))),
          Text(
              c.times.isEmpty
                  ? 'ยังไม่ได้วัด'
                  : 'วัดล่าสุด ${_clock(c.times.last)}',
              style: _t(12.0, color: _ink3)),
        ])),
        const SizedBox(height: _ptSecBot),
        // การ์ดสัญญาณชีพ 2 คอลัมน์ (ภาพอ้างอิงผู้ใช้ 2026-12-09 แบบแอปสุขภาพ):
        // ชื่อ (+เหรียญเตือน) · ค่าใหญ่ + หน่วย · กราฟเส้นย้อนหลังกลางการ์ด · เวลาวัดล่างสุด
        // แตะ = sheet รายละเอียด
        ..._ptVsGrid(),
        // ช่องว่างถึงกองการ์ดเนื้อหา = 10 ของลิสต์ เท่าระยะระหว่างการ์ด (ผู้ใช้ 2026-12-09 "gap y")
      ]),
    );
  }

  /// การ์ดสัญญาณชีพมือถือ 2 คอลัมน์ + GCS + รูม่านตา (ชุดเดียวกับหน้าผู้ป่วย)
  /// [first] = ค่ารอบแรก (ตอนคัดกรอง) ใช้ในหน้าการส่งตรวจ (ผู้ใช้ 2026-12-14 "ทำเป็น widget สิ")
  /// [at] = รอบที่ (0 = เก่าสุด) แสดงค่าของรอบนั้น · กราฟย่อถึงรอบนั้น (หน้าสัญญาณชีพมือถือเลือกตามเวลา)
  /// [only] = แสดงเฉพาะค่าเหล่านี้ (HR SBP RR SpO₂ BT GCS pupil) ใช้ในแชตใบเตย
  /// (ผู้ใช้ 2026-12-18 "ถามอันเดียวมันตอบมาหมดเลย") · null = ครบทุกค่า
  List<Widget> _ptVsGrid({bool first = false, int? at, Set<String>? only}) {
    final c = _case;
    final p = _caseP();
    // ผู้ป่วยใหม่: ที่ยังไม่ประเมินเป็นแถวข้อความ ไม่ใช่การ์ดเปล่ามีขีด
    final miss =
        only == null && c.blank ? _ptNeuroMiss(c) : const <(String, Object)>[];
    bool lacks(String k) => miss.any((e) => e.$1 == k);
    // GCS + รูม่านตา แบบการ์ดสัญญาณชีพ (ผู้ใช้ 2026-12-09 เลือกข้อ 1) · GCS คู่กับอุณหภูมิ
    final neuro = _ptNeuroCards();
    final cards = <Widget>[
      for (final (lb, v, lo, hi, _) in _ovVitalRanges(c).where((e) =>
          e.$2.isNotEmpty &&
          // ผู้ป่วยใหม่ที่วัดไม่ครบทุกค่า: ค่าที่ไม่ได้วัดเก็บเป็น 0 ไม่ใช่ผลจริง
          !(c.blank && e.$2.last <= 0.0) &&
          (only == null || only.contains(e.$1))))
        _ptVsCard(
            p,
            c,
            lb,
            first
                ? v.sublist(0, 1)
                : at != null
                    ? v.sublist(math.max(0, at.clamp(0, v.length - 1) - 5),
                        at.clamp(0, v.length - 1) + 1)
                    : (v.length > 6 ? v.sublist(v.length - 6) : v),
            lo,
            hi,
            first: first,
            at: at),
      if (only == null ? !lacks('GCS') : only.contains('GCS')) neuro.$1,
    ];
    Widget pair(Widget a, Widget? b) => SizedBox(
          height: 150.0,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: a),
            if (b != null) ...[
              const SizedBox(width: 8.0),
              Expanded(child: b),
            ],
          ]),
        );
    // จำนวนสัญญาณชีพเป็นคี่ = ตัวสุดท้ายเต็มแถว
    return [
      if (only == null && c.blank && c.times.isEmpty) ...[
        _ptWaitCard(
            title: 'รอผลจากพยาบาล',
            sub: 'วัดตอนคัดกรองหรือข้างเตียง ค่าล่าสุดจะขึ้นที่นี่',
            items: const [
              ('ชีพจร', 'er_vs_ic_hr'),
              ('ความดัน', 'er_vs_ic_bp'),
              ('หายใจ', 'er_vs_ic_rr'),
              ('ออกซิเจน', 'er_vs_ic_spo2'),
              ('อุณหภูมิ', 'er_vs_ic_bt'),
            ]),
        const SizedBox(height: _ptTileGap),
      ],
      for (var i = 0; i < cards.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 8.0),
        pair(cards[i], i + 1 < cards.length ? cards[i + 1] : null),
      ],
      if (only == null ? !lacks('รูม่านตา') : only.contains('pupil')) ...[
        if (cards.isNotEmpty) const SizedBox(height: 8.0),
        // รูม่านตาเต็มแถว (GCS ย้ายไปคู่กับอุณหภูมิ ผู้ใช้ 2026-12-09)
        SizedBox(height: 112.0, child: neuro.$2),
      ],
      if (miss.isNotEmpty) ...[
        if (cards.isNotEmpty) const SizedBox(height: 8.0),
        _ptWaitCard(sub: 'รอพยาบาลประเมิน', items: miss),
      ],
    ];
  }

  /// GCS / รูม่านตา ที่ยังไม่ประเมินของผู้ป่วยใหม่ (ชื่อ, ไอคอน)
  List<(String, Object)> _ptNeuroMiss(ErCase c) => [
        if (!RegExp(r'E\d').hasMatch(c.gcs ?? '') && erGcsClosed(c.gcs) == null)
          ('GCS', Icons.psychology_rounded),
        if (erPupilOf(c) == '-') ('รูม่านตา', Icons.visibility_rounded),
      ];

  /// GCS + รูม่านตา ในรูปการ์ดเดียวกับสัญญาณชีพ (_ptVsCardFrame): ชื่อซ้าย ป้ายระดับขวาบน ค่าล่าง
  /// GCS: กลาง = แถบ E V M เทียบคะแนนเต็ม (4/5/6) · ระดับตาม GCS 13–15 เล็กน้อย 9–12 ปานกลาง ≤8 รุนแรง
  /// รูม่านตา: กลาง = ภาพตาตามขนาดรูม่านตา (ภาพชุดเดียวกับแท็บเล็ต) · ป้าย ตอบสนอง / ช้า
  (Widget, Widget) _ptNeuroCards() {
    final c = _case;
    final m = RegExp(r'E(\d)\D*V(\d)\D*M(\d)').firstMatch(c.gcs ?? '');
    final e = m == null ? null : int.parse(m.group(1)!);
    final v = m == null ? null : int.parse(m.group(2)!);
    final mo = m == null ? null : int.parse(m.group(3)!);
    final total = m == null ? null : e! + v! + mo!;
    // ตาบวมปิด: บอก V M ที่ได้ ไม่มีคะแนนรวม
    final vm = erGcsClosed(c.gcs);
    final pupil = erPupilOf(c);
    // รายข้าง: ขนาดไม่เท่ากันต้องเห็น (ผู้ป่วยใหม่ = ค่าที่บันทึกจริง)
    final (pr, pl) = erPupilSides(c);
    final state = erPupilState(c);
    final slow = state?.$2 ?? false;
    final mm = double.tryParse(pr) ?? double.tryParse(pl) ?? 3.0;
    final gcs = _ptVsCardFrame(
      lb: 'GCS',
      val: total == null
          ? (vm == null ? '-' : 'EC V${vm.$1} M${vm.$2}')
          : '$total',
      unit: total == null ? '' : '/15',
      bad: (total ?? 15) <= 8,
      status: total == null
          ? null
          : total <= 8
              ? 'รุนแรง'
              : total <= 12
                  ? 'ปานกลาง'
                  : 'เล็กน้อย',
      // ภาพเดิมของ GCS: แถบระดับชุดเดียวกับแท็บเล็ต (_GcsBarPainter) + E V M (ผู้ใช้ 2026-12-09)
      middle: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        SizedBox(
            width: 128.0,
            height: 18.0,
            child: CustomPaint(painter: _GcsBarPainter(total))),
        const SizedBox(height: 6.0),
        Text(
            total == null
                ? (vm == null ? 'ยังไม่ประเมิน' : 'ตาบวมปิด ไม่มีคะแนนรวม')
                : 'E$e V$v M$mo',
            style: _t(12.0, color: _ink3)),
      ]),
      foot: '',
    );
    // รูม่านตาเต็มแถว (ผู้ใช้ 2026-12-09 "จัดวางไม่เลิศ"): ภาพตาเต็มความสูงชิดขวาถึงขอบการ์ด
    // ขอบซ้ายภาพจางเข้าพื้น · ซ้าย = ชื่อ + ป้ายสถานะ (บน) · ค่า (ล่าง) ไม่ทับภาพ
    final eye = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      ),
      child: Stack(children: [
        Positioned(
          top: 0.0,
          bottom: 0.0,
          right: 0.0,
          width: 220.0,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              colors: [Colors.transparent, Colors.black, Colors.black],
              stops: [0.0, 0.4, 1.0],
            ).createShader(r),
            child: Image.asset(
                'assets/images/er_pupil_${_sexOf(c.hn) == 'หญิง' ? 'f' : 'm'}${mm.round().clamp(1, 8)}.png',
                fit: BoxFit.cover,
                alignment: const Alignment(0.0, -0.3),
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14.0, 12.0, 12.0, 10.0),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('รูม่านตา', style: _t(13.5, color: _inkTitle)),
                  if (state != null) ...[
                    const SizedBox(width: 8.0),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10.0, vertical: 3.0),
                      decoration: BoxDecoration(
                        color: slow
                            ? const Color(0xFFFCE8E6)
                            : const Color(0xFFF1F2F4),
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      child: Text(state.$1,
                          style: _t(13.0, color: slow ? _red : _ink2)),
                    ),
                  ],
                ]),
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: pupil == '-' ? '-' : 'R $pr  L $pl',
                      style: _num(26.0, color: slow ? _red : _inkTitle)),
                  if (pupil != '-')
                    TextSpan(text: ' mm', style: _t(11.5, color: _ink3)),
                ])),
              ]),
        ),
      ]),
    );
    return (gcs, eye);
  }

  /// การ์ดสัญญาณชีพมือถือ (แบบแอปสุขภาพ): ชื่อ · ค่าใหญ่ · กราฟเส้น · เวลาวัดล่าสุด
  Widget _ptVsCardFrame(
          {required String lb,
          required String val,
          required String unit,
          required bool bad,
          required Widget middle,
          required String foot,
          Widget? chip,
          String? art,
          String? status,
          VoidCallback? onTap}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.fromLTRB(14.0, 12.0, 12.0, 10.0),
          decoration: BoxDecoration(
            // ขาวขอบบาง (ผู้ใช้ 2026-12-09 ลอง surface แล้ว "เอา surface ออกจาก v/s")
            color: _panel,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child: Stack(clipBehavior: Clip.none, children: [
            // ภาพประกอบใหญ่มุมขวาล่าง ล้นขอบ (ถูกขอบการ์ดตัด) แบบภาพในไทล์ v/s
            if (art != null)
              Positioned(
                right: -16.0,
                bottom: -18.0,
                width: 84.0,
                height: 84.0,
                child: IgnorePointer(
                    child: Image.asset(art,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium)),
              ),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // ชื่อซ้าย · ป้ายสถานะ สูง/ต่ำ/ปกติ ขวาบน (ผู้ใช้ 2026-12-09)
              Row(children: [
                Expanded(child: Text(lb, style: _t(13.5, color: _inkTitle))),
                if (status != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10.0, vertical: 3.0),
                    decoration: BoxDecoration(
                      // ป้ายสูง/ต่ำ/ปกติ ใหญ่ขึ้น (ผู้ใช้ 2026-12-09 "badge เล็กไป")
                      color: bad
                          ? const Color(0xFFFCE8E6)
                          : const Color(0xFFF1F2F4),
                      borderRadius: BorderRadius.circular(100.0),
                    ),
                    child: Text(status,
                        style: _t(13.0, color: bad ? _red : _ink2)),
                  ),
              ]),
              // ลำดับ: ชื่อ → กราฟ → ค่า (ผู้ใช้ 2026-12-09) · เวลาวัดอยู่หัวข้อแถวแล้ว
              Expanded(child: middle),
              // แถวค่า: ค่า + ป้ายการเปลี่ยนแปลงข้างค่า (ผู้ใช้ 2026-12-09)
              // พื้นขาวฟุ้งหลังตัวเลข (ไล่จากใสด้านบน) ไม่ให้ภาพ/echo ด้านหลังรบกวนการอ่าน
              DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                          color: Colors.white.withValues(alpha: 0.95),
                          blurRadius: 14.0,
                          spreadRadius: 4.0),
                    ],
                  ),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // ค่าได้ที่เต็มก่อน ย่อเฉพาะเมื่อไม่พอ (ไม่แบ่งครึ่งกับช่องว่าง)
                        Expanded(
                            child: Row(children: [
                          if (val.isNotEmpty)
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text.rich(TextSpan(children: [
                                  TextSpan(
                                      text: val,
                                      style: _num(24.0,
                                          color: bad ? _vsHot : _inkTitle)),
                                  TextSpan(
                                      text: ' $unit',
                                      style: _t(11.5, color: _ink3)),
                                ])),
                              ),
                            ),
                          if (chip != null) ...[
                            if (val.isNotEmpty) const SizedBox(width: 6.0),
                            chip,
                          ],
                        ])),
                      ])),
            ]),
          ]),
        ),
      );

  /// [first] = ค่ารอบแรก (คัดกรอง): ตัวล่างความดัน + เวลาวัด ของรอบแรกด้วย
  Widget _ptVsCard(
      _P p, ErCase c, String lb, List<double> v, double lo, double hi,
      {bool first = false, int? at}) {
    final dLast = c.dbp.isEmpty
        ? null
        : (first
            ? c.dbp.first
            : at != null
                ? c.dbp[at.clamp(0, c.dbp.length - 1)]
                : c.dbp.last);
    String f(double x) =>
        x == x.roundToDouble() ? x.toInt().toString() : x.toStringAsFixed(1);
    final bad = v.last < lo || v.last > hi;
    final ink = bad ? _red : _blue;
    final n = v.length;
    return _ptVsCardFrame(
      // หัวการ์ดเป็นชื่อไทย (ผู้ใช้ 2026-12-09) ชุดเดียวกับหัวแผ่นประวัติ _ptVsSheet
      lb: const {
            // ผู้ใช้ 2026-12-09 "hr = ชีพจร"
            'HR': 'ชีพจร',
            'SBP': 'ความดันโลหิต',
            'RR': 'อัตราการหายใจ',
            'BT': 'อุณหภูมิร่างกาย',
            'SpO₂': 'ออกซิเจนในเลือด',
          }[lb] ??
          lb,
      // ความดันแสดงตัวบน/ตัวล่าง (แบบภาพอ้างอิง 121/70) · SpO₂ ค่าอยู่ในลูกแก้วแล้ว
      // SpO₂ / BT: ค่าอยู่ในลูกแก้ว/กระเปาะแล้ว
      val: lb == 'SpO₂' || lb == 'BT'
          ? ''
          : lb == 'SBP' && dLast != null
              ? '${f(v.last)}/${f(dLast)}'
              : f(v.last),
      unit: _ovUnit(lb),
      bad: bad,
      status: v.last > hi
          ? 'สูง'
          : v.last < lo
              ? 'ต่ำ'
              : 'ปกติ',
      onTap: () => _ptVsSheet(p, lb),
      chip: n > 1
          ? Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F2F4),
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: _vsDeltaChip(v[n - 2], v.last, _ink2),
            )
          : null,
      // กราฟเส้นเรียบ (ชุดเดียวกับการ์ดสัญญาณชีพ) พื้นใต้เส้นไล่จาง
      // ภาพแทนค่าเฉพาะแต่ละชนิด (ผู้ใช้ 2026-12-09 "visualize ที่ represent ค่านั้น ๆ"):
      // HR = คลื่น ECG ตามอัตราเต้น · SBP = แถบความดันตัวล่าง–ตัวบนบนสเกล
      // RR = คลื่นหายใจตามอัตรา · SpO₂ = แถบเติมเปอร์เซ็นต์ · BT = เทอร์โมมิเตอร์
      // แถบเทาจาง = ช่วงปกติ (เกณฑ์เดียวกับ _ovVitalRanges)
      middle: lb == 'SpO₂'
          ? _PtSpo2Ball(v: v.last, ink: ink)
          : lb == 'RR'
              ? _PtLungs(rr: v.last, bad: bad, ink: ink)
              // ชีพจร = หัวใจเต้นตามอัตราจริง + echo 1 วงต่อครั้ง (Figma 1598:194 ผู้ใช้ 2026-12-09)
              : lb == 'HR'
                  ? _PtHeart(hr: v.last, ink: ink)
                  // อุณหภูมิ = ปรอทวัดไข้แนวนอน (ผู้ใช้ 2026-12-09 "visualize เป็นหลอด")
                  : lb == 'BT'
                      ? _PtThermo(v: v.last, lo: lo, hi: hi, ink: ink)
                      : Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _PtVsViz(lb, v.last, lo, hi, ink,
                                dbp:
                                    lb == 'SBP' && dLast != null ? dLast : null,
                                hist: v),
                          ),
                        ),
      foot: c.times.isEmpty
          ? ''
          : first
              ? 'วัดตอนคัดกรอง ${_clock(c.times.first)}'
              : at != null
                  ? 'วัดเมื่อ ${_clock(c.times[at.clamp(0, c.times.length - 1)])}'
                  : 'วัดล่าสุด ${_clock(c.times.last)}',
    );
  }

  void _ptVsSheet(_P p, String lb) {
    final label = lb == 'SBP' ? 'BP' : lb;
    final v = _caseVitals().where((x) => x.label == label).firstOrNull;
    if (v == null || v.series.isEmpty) return;
    HapticFeedback.selectionClick();
    // หัวการ์ดแสดงป้ายสถานะเมื่อการ์ดนั้นกางอยู่ (_vsOpen) · ปิด sheet = คืนค่าเดิม
    final prevOpen = _vsOpen;
    _vsOpen = label;
    _vsDetailPick = null;
    const cellH = 88.0, detailH = 334.0;
    final bad = v.color == _red;
    // ผสมแบบก่อน (ผู้ใช้ 2026-12-08): หัว = ชื่อเต็ม + เวลาวัดล่าสุด + ภาพประกอบ · ท้าย = ทุกรอบที่วัด
    final c = _case;
    final n = v.series.length;
    final dbp = label == 'BP' && c.dbp.length == n ? c.dbp : null;
    final (lo, hi) = _vsRange(label);
    String f(double x) => label == 'BT' ? x.toStringAsFixed(1) : '${x.round()}';
    String tm(int i) => i < c.times.length ? _clock(c.times[i]) : '';
    // ผู้วัดแต่ละรอบ (ผู้ใช้ 2026-12-08): จากตารางสัญญาณชีพของเคส (คอลัมน์ 0 = เวลา · 9 = ผู้วัด)
    // จับชื่อกับเจ้าหน้าที่ของกะ (รูป + ตำแหน่ง) แบบหน้าสัญญาณชีพ
    final rows = erTablesFor(c.hn, ErTab.vitals).first.rows;
    String whoAt(int i) {
      final t = i < c.times.length ? c.times[i] : null;
      final row = rows.where((r) => r.isNotEmpty && r[0] == t).firstOrNull ??
          (i < rows.length ? rows[i] : null);
      return row != null && row.length > 9 ? row[9] : '';
    }

    ErUser? staffOf(String who) {
      final first = who.split(' ').where((x) => !x.endsWith('.')).firstOrNull;
      if (first == null) return null;
      return erStaff.where((u) => u.name.contains(first)).firstOrNull;
    }

    bool badAt(int i) {
      final x = v.series[i];
      final d = dbp?[i];
      return x < lo || x > hi || (d != null && (d < 60 || d > 89));
    }

    final name = const {
          'HR': 'อัตราการเต้นหัวใจ',
          'BP': 'ความดันโลหิต',
          'RR': 'อัตราการหายใจ',
          'BT': 'อุณหภูมิร่างกาย',
          'SpO₂': 'ออกซิเจนในเลือด',
        }[label] ??
        label;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      // เปิดครึ่งจอก่อน (ผู้ใช้ 2026-12-08) ลากขึ้นได้
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.92,
        snap: true,
        snapSizes: const [0.5],
        builder: (ctx, sc) => StatefulBuilder(
          // _vsDetail เลือกรอบด้วย setState ของหน้า (ไม่ถึง route ของ sheet) → วาด sheet ใหม่ตามนิ้ว
          builder: (ctx, setS) {
            void again() => WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (ctx.mounted) setS(() {});
                });
            final inset = MediaQuery.of(ctx).padding.bottom;
            // footer (กฎ footer มือถือ): ปุ่มลอยทับเนื้อหาที่จางโปร่ง 50% → 20% · เข้าหน้ารายละเอียดผู้ป่วย แท็บสัญญาณชีพ
            return Stack(children: [
              Positioned.fill(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) {
                    final h = r.height;
                    double at(double px) => (1.0 - px / h).clamp(0.0, 1.0);
                    return LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: const [
                        Colors.white,
                        Colors.white,
                        Color(0x80FFFFFF),
                        Color(0x33FFFFFF),
                      ],
                      stops: [
                        0.0,
                        at(48.0 + 12.0 + inset + 16.0),
                        at(12.0 + inset + 24.0),
                        1.0,
                      ],
                    ).createShader(r);
                  },
                  child: SingleChildScrollView(
                    controller: sc,
                    padding: EdgeInsets.fromLTRB(
                        16.0, 8.0, 16.0, 48.0 + 12.0 + inset + 16.0),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 36.0,
                              height: 4.0,
                              decoration: BoxDecoration(
                                color: const Color(0xFFDADCE0),
                                borderRadius: BorderRadius.circular(100.0),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12.0),
                          Row(children: [
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name,
                                        style: _t(20.0, color: _inkTitle)),
                                    const SizedBox(height: 2.0),
                                    Text(
                                        'วัดล่าสุด ${tm(n - 1)}  ทั้งหมด $n รอบ',
                                        style: _t(13.0, color: _ink3)),
                                  ]),
                            ),
                            SizedBox.square(
                                dimension: 64.0, child: _vsArtImg(v, 1.0)),
                          ]),
                          const SizedBox(height: 12.0),
                          Listener(
                            onPointerDown: (_) => again(),
                            onPointerMove: (_) => again(),
                            onPointerUp: (_) => again(),
                            child: Container(
                              height: detailH,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: _panel,
                                borderRadius: BorderRadius.circular(16.0),
                              ),
                              foregroundDecoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16.0),
                                border: Border.all(
                                    color: const Color(0xFFDADCE0), width: 0.5),
                              ),
                              child: Stack(children: [
                                if (bad)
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
                                            colors: [
                                              Color(0xFFFFF6F5),
                                              Colors.white
                                            ],
                                            stops: [
                                              0.0,
                                              0.5
                                            ]),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  top: cellH - 8.0,
                                  left: 0.0,
                                  right: 0.0,
                                  height: detailH - cellH + 8.0,
                                  child: _vsDetail(v),
                                ),
                                Positioned(
                                  top: 0.0,
                                  left: 0.0,
                                  right: 0.0,
                                  height: cellH,
                                  child: _clyVitalTile(v,
                                      compact: true,
                                      chart: false,
                                      fill: true,
                                      flat: true,
                                      bentoHead: true),
                                ),
                              ]),
                            ),
                          ),
                          const SizedBox(height: 16.0),
                          Text('ทุกรอบที่วัด', style: _t(14.0, color: _ink)),
                          const SizedBox(height: 4.0),
                          // ล่าสุดก่อน · ค่าผิดปกติ = แดง · รอบแรก = แรกรับ
                          for (var i = n - 1; i >= 0; i--) ...[
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10.0),
                              child: Row(children: [
                                // รูปผู้วัด (วงกลมพื้นฟ้าอ่อน ครอปเห็นหน้า) แบบหน้าสัญญาณชีพ
                                Builder(builder: (_) {
                                  final face = staffOf(whoAt(i))?.face;
                                  return Container(
                                    width: 36.0,
                                    height: 36.0,
                                    clipBehavior: Clip.antiAlias,
                                    decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Color(0xFFDCE6F5)),
                                    child: face == null
                                        ? const Icon(Icons.person_rounded,
                                            size: 22.0, color: _blue)
                                        : Transform.scale(
                                            scale: 1.35,
                                            alignment:
                                                const Alignment(0.0, -0.55),
                                            child: Image.asset(face,
                                                width: 36.0,
                                                height: 36.0,
                                                fit: BoxFit.cover),
                                          ),
                                  );
                                }),
                                const SizedBox(width: 10.0),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            staffOf(whoAt(i))?.name ??
                                                (whoAt(i).isEmpty
                                                    ? '-'
                                                    : whoAt(i)),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _t(14.0, color: _inkTitle)),
                                        Text(
                                            [
                                              tm(i),
                                              if (staffOf(whoAt(i))
                                                  case final u?)
                                                u.roleLabel,
                                              if (i == 0) 'แรกรับ',
                                            ].join('  '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _t(12.0, color: _ink3)),
                                      ]),
                                ),
                                const SizedBox(width: 8.0),
                                Text.rich(TextSpan(children: [
                                  TextSpan(
                                      text: dbp == null
                                          ? f(v.series[i])
                                          : '${f(v.series[i])}/${f(dbp[i])}',
                                      style: _num(15.0,
                                          color:
                                              badAt(i) ? _vsHot : _inkTitle)),
                                  TextSpan(
                                      text: ' ${v.unit}',
                                      style: _t(11.0, color: _ink3)),
                                ])),
                              ]),
                            ),
                            if (i > 0) const Divider(height: 1.0, color: _line),
                          ],
                        ]),
                  ),
                ),
              ),
              // เปิดจากหน้าย่อยของผู้ป่วยอยู่แล้ว (เช่น หน้าสัญญาณชีพ) = ไม่ต้องมีปุ่มดูข้อมูล
              // ผู้ใช้ 2026-12-14 "เวลาเปิดดูในหน้าย่อยแบบนี้แล้วไม่ต้องมีปุ่มดูข้อมูลสิ"
              if (!(_detail && _detailTab != 0))
                Positioned(
                  left: 20.0,
                  right: 20.0,
                  bottom: 12.0 + inset,
                  child: _navBtn('ดูข้อมูลผู้ป่วย', Icons.chevron_right_rounded,
                      () {
                    Navigator.of(ctx).pop();
                    _openDetail(p, tab: 4);
                  }),
                ),
            ]);
          },
        ),
      ),
    ).whenComplete(() {
      _vsOpen = prevOpen;
      _vsDetailPick = null;
      if (mounted) setState(() {});
    });
  }

  /// แผ่นขาว (Figma 1486:2): สัญญาณชีพ (ไทล์เลื่อนแนวนอน) · อาการสำคัญ · ข้อมูลผู้ป่วย (รูปใหญ่ + ชื่อ + อายุ/เพศ/สิทธิ)
  Widget _ptSelSummary(_P p) {
    final c = erCaseOf(p.hn);
    final tiles = [
      for (final (lb, v, lo, hi, _) in _ovVitalRanges(c))
        if (v.isNotEmpty)
          // แตะไทล์ = รายละเอียดค่านั้นใน bottom sheet (ผู้ใช้ 2026-12-08)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _ptVsSheet(p, lb),
            child: _ovVsTile(c, lb, v.length > 6 ? v.sublist(v.length - 6) : v,
                v[math.max(0, v.length - 2)], v.last, lo, hi,
                chart: false),
          ),
    ];
    Widget head(String t) =>
        Text(t, style: _t(14.0, color: _ink, weight: FontWeight.w500));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // บนสุด = สรุปผู้ป่วย (ผู้ใช้ 2026-12-04 "ย้ายสรุปไว้บนสุด")
        // สรุปผู้ป่วย = แฟ้มแท็บ (ชุดเดียวกับแฟ้มคำสั่ง/สัญญาณชีพ) ผู้ใช้ 2026-12-04 "เอาเป็น folder style"
        // แท็บ = หัวข้อสไลด์สรุปเดิม (_waitSlides) · เนื้อหา: ไอคอน + หัวเรื่อง + รายละเอียด
        head('สรุปผู้ป่วย'),
        // ไม่เว้นเพิ่ม: แบนเนอร์เว้นบน 8 ในตัว (= ระยะหัวข้อ→เนื้อหา · ภาพประกอบล้นขึ้นในช่องนี้)
        // banner style (ผู้ใช้ 2026-12-04): การ์ดแบนเนอร์เต็มกว้าง ปัดซ้ายขวา + เลื่อนเองเป็นรอบ · จุดบอกหน้า
        _PtSumBanner(
            key: ValueKey('pt-banner-${p.hn}'), slides: _ptSumSlides(p)),
        const SizedBox(height: 16.0),
        if (tiles.isNotEmpty) ...[
          head('สัญญาณชีพ'),
          const SizedBox(height: 8.0),
          // ไทล์เลื่อนแนวนอน ล้นถึงขอบแผ่น (ไม่ตัดที่ระยะขอบ)
          LayoutBuilder(
            builder: (context, box) => SizedBox(
              height: 66.0,
              child: OverflowBox(
                alignment: Alignment.center,
                minWidth: box.maxWidth + 32.0,
                maxWidth: box.maxWidth + 32.0,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(children: [
                    for (final (i, t) in tiles.indexed) ...[
                      if (i > 0) const SizedBox(width: 8.0),
                      t,
                    ],
                  ]),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16.0),
        ],
        // อาการสำคัญ = การ์ดแบบหน้าผู้ป่วย: หัวข้อ + subtitle + ภาพประกอบเดิม (ใบบันทึก + หูฟัง) มุมขวาบน
        // ยังไม่บันทึก = ไม่มีการ์ดเปล่า (สไลด์บนบอกแล้วว่ายังไม่ได้บันทึก)
        if (c.cc.trim().isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 16.0),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0x1A000000), width: 0.5),
            ),
            child: Stack(clipBehavior: Clip.none, children: [
              const Positioned(
                top: -8.0,
                right: -4.0,
                width: 84.0,
                height: 60.0,
                child: IgnorePointer(
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: _ccArtFade,
                    child: _CcArt(),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 92.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('อาการสำคัญ',
                            style: _t(16.0,
                                color: _inkTitle, weight: FontWeight.w500)),
                        const SizedBox(height: 2.0),
                        Text('อาการที่พามาและประวัติปัจจุบัน',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(12.0,
                                color: _ink2, weight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  Text(c.cc,
                      style: _t(14.5, color: _inkTitle, weight: FontWeight.w500)
                          .copyWith(height: 1.55)),
                ],
              ),
            ]),
          ),
          const SizedBox(height: 16.0),
        ],
        // คำสั่ง | Fast track = แฟ้มตัวเดียวกับการ์ดบนฉาก phase ของแท็บเล็ต (_sceneOrdersFolder)
        // subtitle = ชื่อแพทย์ผู้สั่ง / บันทึกแล้ว n จาก m จุด (ผู้ใช้ 2026-12-08 "ตรง tablet")
        if (_Phase.of(p.stage) != _Phase.triage) ...[
          _NoCardRipple(child: _ptSceneOrders(p)),
          const SizedBox(height: 16.0),
        ],
        // ล่างสุด = ทางเข้าหน้ารายละเอียดผู้ป่วย (ผู้ใช้ 2026-12-04): แตะ = เปิดหน้าผู้ป่วยที่แท็บนั้นเลย
        head('ข้อมูลผู้ป่วย'),
        const SizedBox(height: 8.0),
        _ptDetailLinks(p),
      ],
    );
  }

  /// แฟ้มคำสั่ง | Fast track บนหน้า phase มือถือ = เนื้อหาเดียวกับ _sceneOrdersFolder ของแท็บเล็ต
  /// (หัว + subtitle ชื่อแพทย์ / บันทึกแล้ว n จาก m จุด) แต่ไม่เลื่อนในแฟ้ม: สูงสุด 5 รายการ
  /// มุมล่างขวาเว้า + ปุ่ม ดูอีก n รายการ / ดูทั้งหมด (ผู้ใช้ 2026-12-08)
  Widget _ptSceneOrders(_P p) {
    final fastAll = _fastTasks(p.hn);
    final fastTitles = {for (final t in fastAll) t.title};
    List<_Task> tasksOf(bool fast) => fast
        ? fastAll
        : _sortTasks([
            for (final t in _tasksOfHn(p.hn))
              if (!fastTitles.contains(t.title)) t
          ]);
    List<_Task> pendingOf(bool fast) => [
          for (final t in tasksOf(fast))
            if (!_isDone(t.title, p.hn)) t
        ];
    const maxRows = 5;
    Widget content(bool fast) {
      final all = tasksOf(fast);
      final pending = pendingOf(fast);
      final doctors = <String>[
        for (final t in all)
          if (t.by.isNotEmpty) t.by
      ].toSet().toList();
      final kpi = fast ? _ftKpiBrief(p.hn) : const <(String, String, Color)>[];
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openDetail(p, tab: fast ? _ftTab : 3),
          child: Padding(
            padding: const EdgeInsets.only(right: 76.0, bottom: 2.0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(fast ? 'เวลาสำคัญ Fast track' : 'คำสั่งแพทย์',
                    style: _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
                if (!fast && _orderNewOf(p.hn)) ...[
                  const SizedBox(width: 6.0),
                  _newDot(8.0),
                ],
              ]),
              const SizedBox(height: 1.0),
              Text(
                  fast
                      ? 'บันทึกแล้ว ${all.length - pending.length} จาก ${all.length} จุด'
                      : all.isEmpty
                          ? 'ยังไม่มีคำสั่งแพทย์'
                          : doctors.isEmpty
                              ? 'ทำครบแล้ว'
                              : doctors.join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12.0, color: _ink2, weight: FontWeight.w500)),
            ]),
          ),
        ),
        if (fast)
          for (final (i, (title, sub, c)) in kpi.take(maxRows).indexed)
            _gListRow(
              first: i == 0,
              compact: true,
              inset: 0.0,
              title: title,
              sub: sub,
              subColor: c,
              onTap: () => _openDetail(p, tab: _ftTab),
              trail: const Icon(Icons.chevron_right_rounded,
                  size: 20.0, color: _ink3),
            )
        else
          for (final (i, t) in pending.take(maxRows).indexed)
            _taskCheckRow(t, first: i == 0, inset: 0.0, icon: true),
      ]);
    }

    final onFast = _bentoFastTab && fastAll.isNotEmpty;
    final restN = onFast
        ? _ftKpiBrief(p.hn).length - maxRows
        : pendingOf(false).length - maxRows;
    return _soDeckFolder(
      [
        ('คำสั่ง', pendingOf(false).length, () => content(false)),
        if (fastAll.isNotEmpty)
          ('Fast track', pendingOf(true).length, () => content(true)),
      ],
      tab: (
        () => onFast ? 1 : 0,
        (i) => setState(() => _bentoFastTab = i == 1),
      ),
      overlays: [
        // ภาพมุมขวาบนชุดเดียวกับแท็บเล็ต (นาฬิกา Fast track / กระดาษ Standing order)
        if (onFast)
          const Positioned(
            right: 12.0,
            top: 46.0,
            width: 50.0,
            height: 54.0,
            child: IgnorePointer(child: _StopwatchHero(key: ValueKey('sw'))),
          )
        else
          Positioned(
            right: 8.0,
            top: 46.0,
            width: 76.0,
            height: 60.0,
            child: IgnorePointer(
              child: _dxArtFade(FittedBox(
                fit: BoxFit.contain,
                alignment: Alignment.topRight,
                child: SizedBox(
                  width: 256.0,
                  height: 200.0,
                  child: RepaintBoundary(
                    child: CustomPaint(
                        painter: _SoReadingPainter(
                            const AlwaysStoppedAnimation(0.865))),
                  ),
                ),
              )),
            ),
          ),
      ],
      notch: () => _notchMore(restN > 0 ? 'ดูอีก $restN รายการ' : 'ดูทั้งหมด',
          () => _openDetail(p, tab: onFast ? _ftTab : 3)),
    );
  }

  /// สไลด์สรุปผู้ป่วย = ชุดเดิม (_waitSlides) + แพ้ยา/อาหาร + โรคประจำตัว (ผู้ใช้ 2026-12-04)
  /// แพ้ = หน้าแดง (ผิดปกติ) · ไม่มีประวัติ = แจ้งว่าไม่มี (ไม่ซ่อน ผู้อ่านรู้ว่าตรวจแล้ว)
  List<_WaitSlide> _ptSumSlides(_P p) {
    final c = erCaseOf(p.hn);
    final groups = _allergyGroups(c.allergies);
    return [
      ..._waitSlides(p),
      groups.isEmpty
          ? _WaitSlide(
              'แพ้ยา / อาหาร',
              '',
              c.none('ไม่มีประวัติแพ้'),
              c.blank
                  ? 'ถามผู้ป่วยหรือญาติก่อนให้ยา'
                  : 'ไม่มีบันทึกการแพ้ยาและอาหาร',
              glyph: Icons.medication_rounded)
          : _WaitSlide(
              'แพ้ยา / อาหาร',
              '',
              [for (final (k, v) in groups) 'แพ้$k ${v.join(', ')}'].first,
              [for (final (k, v) in groups.skip(1)) 'แพ้$k ${v.join(', ')}']
                  .join('\n'),
              alert: true,
              glyph: Icons.medication_rounded),
      c.underlying.isEmpty
          ? _WaitSlide('โรคประจำตัว', '', c.none('ไม่มีโรคประจำตัว'),
              c.blank ? 'ถามผู้ป่วยหรือญาติเพิ่ม' : 'ไม่มีบันทึกโรคประจำตัว',
              glyph: Icons.local_hospital_rounded)
          : _WaitSlide('โรคประจำตัว', '', c.underlying.first,
              c.underlying.skip(1).join('\n'),
              glyph: Icons.local_hospital_rounded),
    ];
  }

  /// ทางเข้าหน้ารายละเอียดผู้ป่วย: ไทล์ 2 คอลัมน์ (ไอคอนแบบใบรับรองแพทย์ + ชื่อแท็บ + ›)
  /// เลขแท็บตาม [_detailTabs] · ไม่มีข้อมูล (ยา/แล็บ) = ไม่แสดงไทล์นั้น
  Widget _ptDetailLinks(_P p) {
    final c = erCaseOf(p.hn);
    final links = <(IconData, String, int)>[
      (Icons.dashboard_rounded, 'ภาพรวม', 0),
      (Icons.fact_check_rounded, 'การส่งตรวจ', 1),
      (Icons.monitor_heart_rounded, 'สัญญาณชีพ', 4),
      (Icons.assignment_rounded, 'คำสั่งแพทย์', 3),
      if (c.labs.isNotEmpty) (Icons.science_rounded, 'Lab', 6),
      if (c.meds.isNotEmpty) (Icons.medication_rounded, 'ยา', 5),
      (Icons.accessibility_new_rounded, 'ตรวจร่างกาย', 2),
      (Icons.edit_note_rounded, 'กิจกรรมพยาบาล', _nurseTab),
    ];
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth - 8.0) / 2.0;
      return Wrap(spacing: 8.0, runSpacing: 8.0, children: [
        for (final (icon, label, tab) in links)
          _Press(
            radius: 14.0,
            scale: 0.97,
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                _openDetail(p, tab: tab);
              },
              child: Container(
                width: w,
                height: 56.0,
                padding: const EdgeInsets.fromLTRB(10.0, 0.0, 6.0, 0.0),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(14.0),
                  border:
                      Border.all(color: const Color(0x1A000000), width: 0.5),
                ),
                child: Row(children: [
                  _McGIcon(icon, on: true, size: 34.0),
                  const SizedBox(width: 10.0),
                  Expanded(
                    // จอแคบ = ย่อชื่อเล็กน้อยแทนการตัด
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(label,
                          maxLines: 1,
                          style:
                              _t(13.5, color: _ink, weight: FontWeight.w500)),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      size: 20.0, color: _ink3),
                ]),
              ),
            ),
          ),
      ]);
    });
  }

  /// แถบบน: ชื่อหน้า · ค้นหาผู้ป่วย · แจ้งเตือน · ผู้ใช้ (ปุ่มเดียวกับรางซ้าย)
  Widget _ptTopBar() {
    final u = ErSession.instance.user;
    // ภาพรวม = แถบโปร่ง เห็นฉากหลังหัวภาพรวมผืนเดียวต่อขึ้นมา · หน้าอื่นพื้น _bg
    // [_ptBarTop] = ระยะแถบสถานะ เมื่อหน้าหลักต่อขึ้นถึงขอบบนจอ (0 = อยู่ใต้ SafeArea)
    final ov = _open == null && !_kpiOpen;
    return Container(
      height: 60.0 + _ptBarTop,
      // ช่วงงาน = ขาวต่อกับพื้นฉาก 3D ด้านล่าง
      // มือถือ ตัวชี้วัด = โปร่ง เห็นภาพ hero ต่อขึ้นใต้แถบบน (ผู้ใช้ 2026-12-17 "เอาล้นไปบนทั้งหมด")
      color: _kpiOpen && !_ptPhone ? _bg : Colors.transparent,
      padding: EdgeInsets.fromLTRB(16.0, _ptBarTop, 12.0, 0.0),
      child: Row(children: [
        // ชื่อหน้า + ปุ่มส่งตรวจ (ภาพรวม) ชิดซ้าย · ปุ่มค้นหา แจ้งเตือน ผู้ใช้ ชิดขวา
        Expanded(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    // ช่วงงาน: แผ่นหุบชนแถบบน = ชื่อหน้าเปลี่ยนเป็นชื่อผู้ป่วยที่เลือก (ผู้ใช้ 2026-12-04)
                    child: _open == null || _kpiOpen
                        ? Text(_ptTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // มือถือ ตัวชี้วัด = ขาวบนภาพ hero / แถบกรมท่าตอนหุบ
                            style: _t(_ptPhone ? 17.0 : 19.0,
                                    color: _ptPhone && _kpiOpen
                                        ? Colors.white
                                        : _inkTitle,
                                    weight: FontWeight.w700)
                                .copyWith(
                                    shadows: _ptPhone && _kpiOpen
                                        ? _ptTextShadow
                                        : null))
                        : ValueListenableBuilder<double>(
                            valueListenable: _ptPhaseY,
                            builder: (context, y, _) {
                              final people = _ofPhase(_open!);
                              final docked = people.isNotEmpty &&
                                  y >= _ptPhaseHeroH(_open!) + 16.0;
                              final t = docked
                                  ? _sceneSelected(_open!).name
                                  : _ptTitle;
                              return AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                transitionBuilder: (c, a) => FadeTransition(
                                    opacity: a,
                                    child: SlideTransition(
                                        position: Tween(
                                                begin: const Offset(0.0, 0.3),
                                                end: Offset.zero)
                                            .animate(a),
                                        child: c)),
                                layoutBuilder: (cur, prev) => Stack(
                                    alignment: Alignment.centerLeft,
                                    children: [...prev, if (cur != null) cur]),
                                child: Text(t,
                                    key: ValueKey(t),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(_ptPhone ? 17.0 : 19.0,
                                            color: Colors.white,
                                            weight: FontWeight.w700)
                                        .copyWith(shadows: _ptTextShadow)),
                              );
                            },
                          ),
                  ),
                  // ช่วงงาน: segmented ผู้ป่วยทั่วไป | อุบัติเหตุหมู่ ข้างชื่อหน้า
                  // มือถือ ภาพรวม: ⓘ แนวโน้มคำนวณอย่างไร ข้างชื่อหน้า (ผู้ใช้ 2026-12-03)
                  if (ov && _ptPhone)
                    Tooltip(
                      message: 'แนวโน้มคำนวณอย่างไร',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _ovTrendInfo,
                        // สูง 24 = แถวชื่อไม่สูงเกินตัวอักษร ตัวบอกรอบชิดใต้ชื่อได้
                        child: const SizedBox(
                          width: 36.0,
                          height: 24.0,
                          child: Icon(Icons.info_outline_rounded,
                              size: 18.0, color: _ink2),
                        ),
                      ),
                    ),
                ]),
                // ตัวบอกรอบ hero ย้ายไปกลางล่างของ hero แล้ว (ผู้ใช้ 2026-12-11) ดู _ovDotsH
              ]),
        ),
        // ช่วงงานหุบสุด: ขวาสุด = ปุ่มดูข้อมูลผู้ป่วย แทนกระดิ่ง/โปรไฟล์ (ผู้ใช้ 2026-12-04)
        if (_open != null && !_kpiOpen)
          ValueListenableBuilder<double>(
            valueListenable: _ptPhaseY,
            builder: (context, y, _) => !_ptDocked(y)
                ? const SizedBox.shrink()
                : _Press(
                    radius: 100.0,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _openDetail(_sceneSelected(_open!));
                      },
                      child: Container(
                        height: 36.0,
                        padding: const EdgeInsets.fromLTRB(14.0, 0.0, 8.0, 0.0),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(100.0),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('ดูข้อมูลผู้ป่วย',
                              style: _t(13.5, color: Colors.white)),
                          const SizedBox(width: 2.0),
                          const Icon(Icons.chevron_right_rounded,
                              size: 20.0, color: Colors.white),
                        ]),
                      ),
                    ),
                  ),
          ),
        // ส่งตรวจ / ค้นหาผู้ป่วย อยู่ที่ FAB มุมขวาล่าง (_ptFab)
        if (_open == null || _kpiOpen)
          Tooltip(
              message: 'แจ้งเตือน', child: _Press(child: _alertBellButton()))
        else
          ValueListenableBuilder<double>(
            valueListenable: _ptPhaseY,
            builder: (context, y, child) =>
                _ptDocked(y) ? const SizedBox.shrink() : child!,
            child: Tooltip(
                message: 'แจ้งเตือน', child: _Press(child: _alertBellButton())),
          ),
        if (u != null &&
            (_open == null || _kpiOpen || !_ptDocked(_ptPhaseY.value))) ...[
          const SizedBox(width: 8.0),
          // แตะ = แผ่นโปรไฟล์ (ไม่ออกจากระบบทันที: อยู่ติดกระดิ่ง แตะพลาดหลุดหน้า ER 2 ครั้ง 2026-12-02)
          Tooltip(
            message: '${u.name}\n${u.roleLabel}',
            child: _Press(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _ptProfileSheet(u),
                child: Container(
                  padding: const EdgeInsets.all(2.0),
                  decoration: BoxDecoration(
                    color: _panel,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFDADCE0)),
                  ),
                  child: CircleAvatar(
                      radius: 18.0, backgroundImage: AssetImage(u.face)),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  /// หน้าช่วงงานแนวตั้งหุบสุด (แผ่นชนแถบบน · ชื่อหน้าเป็นชื่อผู้ป่วย)
  bool _ptDocked(double y) =>
      _open != null &&
      !_kpiOpen &&
      _ofPhase(_open!).isNotEmpty &&
      y >= _ptPhaseHeroH(_open!) + 16.0;

  /// แถบเมนูลอย (ผู้ใช้ 2026-12-02 "อยากได้แบบ floating"): pill ขาวลอยเหนือเนื้อหา เว้นขอบรอบ
  /// 5 ช่อง: ภาพรวม · คัดกรอง · ตรวจรักษา · หลังการตรวจ · สังเกตอาการ
  /// (เดิมช่องท้าย = อื่น ๆ เปิดแผ่นเลือก สังเกตอาการ/ตัวชี้วัด · ตัวชี้วัดย้ายไปเมนูลัดแล้ว ผู้ใช้ 2026-12-03)
  /// ที่เลือก = แผ่น pill ฟ้าอ่อนเลื่อนไปหาช่องที่แตะ (ต่อเนื่อง ไม่กระโดด) ไอคอนทึบ ชื่อกรมท่าหนา
  /// เงาของลอย = กรมท่าโปร่ง ≤ 12% (design-rules ข้อ 4) · จอกว้าง (แท็บเล็ตแนวตั้ง) กว้างไม่เกิน 560 กลางจอ
  Widget _ptBottomBar() {
    final main = _Phase.values.toList();
    final items = <(IconData, IconData, String, bool, VoidCallback)>[
      (
        Icons.dashboard_outlined,
        Icons.dashboard_rounded,
        'ภาพรวม',
        _open == null && !_kpiOpen,
        () => _ptGo(null)
      ),
      for (final ph in main)
        (
          _sideOutline(_phaseIcon(ph)),
          // หลังการตรวจ = กระเป๋าแพทย์มีเครื่องหมายถูก (_NavBagCheckIcon) · signpost เป็นแค่ตัวระบุช่อง
          ph == _Phase.after ? Icons.signpost_rounded : _phaseIcon(ph),
          // ชื่อสั้นในแถบเมนู (ผู้ใช้ 2026-12-04 "navbar ไม่เลิศ")
          ph.label == 'หลังการตรวจ' ? 'หลังตรวจ' : ph.label,
          _open == ph,
          () => _ptGo(ph)
        ),
    ];
    final bottom = math.max(12.0, MediaQuery.paddingOf(context).bottom + 4.0);
    // แถบแบบภาพอ้างอิง (ผู้ใช้ 2026-12-15 "navbar" = แถบ Google Photos): แคปซูลขาวทึบ
    // ช่องที่เลือก = แคปซูลฟ้า ไอคอน + ชื่อ · ช่องอื่น = ไอคอนเปล่า (5 ช่องบนจอแคบ ใส่ชื่อทุกช่องไม่พอ)
    // ปุ่มค้นหาเป็นวงกลมแยก · ไม่เบลอฉากหลัง (ฉาก 3D WebView อยู่ใต้แถบ เบลอแล้วหนักเครื่อง)
    // สูง 60 ช่องไอคอน 34 = แคปซูลกว้างพอชื่อเต็ม "สังเกตอาการ" บน iPhone (จอแคบกว่านี้ตัด …)
    const h = 60.0;
    // ขาวทึบ (ผู้ใช้ 2026-12-15 "nav เอา solid white")
    final float = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(100.0),
      border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      boxShadow: const [
        BoxShadow(
            color: Color(0x1F0B1B3F),
            blurRadius: 24.0,
            offset: Offset(0.0, 8.0)),
      ],
    );
    const pillBg = Color(0xFFDBE5FC);
    Widget icon(IconData filled, bool on, double size) =>
        filled == Icons.signpost_rounded
            ? SizedBox(
                width: size,
                height: size,
                child: FittedBox(child: _NavBagCheckIcon(on: on)))
            // ในแคปซูล: วงของไอคอนสีเดียวกับแคปซูล (มองไม่เห็นวงซ้อน)
            : _McGIcon(filled, size: size, navy: on, backing: false, frame: on);
    // มือถือ: ปิดท่าปัดขอบซ้ายย้อนกลับของ iOS (ปัดกราฟ/carousel ใกล้ขอบแล้วหลุดออกจาก ER ไปหน้าแรกของแอปหลัก
    // ผู้ใช้ 2026-12-11 "เอา swap page ที่พากลับมาหน้านี้ออก") · PopScope อยู่ในหน้าหลักของ ER ทุกหน้า (แถบล่างแสดงเสมอ)
    return PopScope(
      canPop: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12.0, 0.0, 12.0, bottom),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560.0),
            child: Row(children: [
              Expanded(
                child: Container(
                  height: h,
                  padding: const EdgeInsets.symmetric(horizontal: 6.0),
                  decoration: float,
                  // เปลี่ยนเมนู = เฟรมหนัก (หน้าใหม่ทั้งหน้า) ถ้าเริ่มยืดในเฟรมนั้นแคปซูลกระโดดถึงปลาย
                  // จึงเลื่อนช่องที่เลือกไปเฟรมถัดไป ให้หด/ยืดครบทุกเฟรม (แบบจุดบอกหน้า _ptWfStepper)
                  child: _PtNextFrame(
                      value: items.indexWhere((x) => x.$4),
                      builder: (sel) => LayoutBuilder(builder: (context, box) {
                            // เปลี่ยนช่องแบบต่อเนื่อง (ผู้ใช้ 2026-12-15 "menu ตอนเปลี่ยนต้อง seamless smooth transition"):
                            // ทุกช่องเปลี่ยนความกว้างพร้อมกันด้วยเวลา/เส้นโค้งเดียวกัน = แคปซูลเดิมหด แคปซูลใหม่ขยาย
                            // ชื่อค่อย ๆ เผย/หุบตามความกว้าง พื้นแคปซูลจางเข้า/ออก · ผลรวมความกว้างคงที่ตลอด (ช่องสุดท้ายรับส่วนที่เหลือ)
                            const dur = Duration(milliseconds: 340);
                            const curve = Curves.easeInOutCubic;
                            const iconW = 34.0, iconS = 36.0;
                            final w = box.maxWidth;
                            double labelW(String t) {
                              final tp = TextPainter(
                                text: TextSpan(
                                    text: t,
                                    style: _t(14.0, weight: FontWeight.w500)),
                                maxLines: 1,
                                textDirection: TextDirection.ltr,
                                textScaler: MediaQuery.textScalerOf(context),
                              )..layout();
                              final v = tp.width;
                              tp.dispose();
                              return v;
                            }

                            // แคปซูล = ไอคอน + ชื่อ + ระยะ (ไม่เกินที่เหลือหลังช่องไอคอน 34 · ชื่อยาวเกิน = ตัด …)
                            final pillW = sel < 0
                                ? 0.0
                                : math.min(
                                    4.0 +
                                        iconS +
                                        4.0 +
                                        labelW(items[sel].$3) +
                                        16.0,
                                    w - iconW * (items.length - 1));
                            final otherW = sel < 0
                                ? w / items.length
                                : (w - pillW) / (items.length - 1);
                            // จอกว้าง 360: ช่องแคบกว่าไอคอน = ย่อไอคอนให้พอดีช่อง
                            // คิดจากชื่อที่ยาวที่สุด ไอคอนจึงขนาดเดิมทุกเมนู ไม่กระโดดตอนสลับ
                            final longest = [
                              for (final x in items) labelW(x.$3)
                            ].reduce(math.max);
                            final glyph = (w - 24.0 - iconS - longest) /
                                        (items.length - 1) >=
                                    iconS
                                ? iconS
                                : iconW;
                            // ชื่อยาวบนจอแคบ ("สังเกตอาการ") = ตัวเล็กลงนิดให้ครบทุกตัว
                            final nameK = sel < 0
                                ? 1.0
                                : math.min(
                                    1.0,
                                    (pillW - glyph - 23.0) /
                                        labelW(items[sel].$3));
                            Widget slot(int i) {
                              final (_, filled, label, _, tap) = items[i];
                              final on = i == sel;
                              final body = Semantics(
                                button: true,
                                selected: on,
                                label: label,
                                child: _Press(
                                  radius: 100.0,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: tap,
                                    child: SizedBox(
                                      height: h,
                                      child: Center(
                                        child: AnimatedContainer(
                                          duration: dur,
                                          curve: curve,
                                          height: h - 12.0,
                                          padding: EdgeInsets.fromLTRB(
                                              on ? 4.0 : 0.0,
                                              0.0,
                                              on ? 14.0 : 0.0,
                                              0.0),
                                          decoration: BoxDecoration(
                                            color: on
                                                ? pillBg
                                                : pillBg.withValues(alpha: 0.0),
                                            borderRadius:
                                                BorderRadius.circular(100.0),
                                          ),
                                          child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                SizedBox(
                                                    width: glyph,
                                                    child: AnimatedSwitcher(
                                                      duration: const Duration(
                                                          milliseconds: 220),
                                                      child: KeyedSubtree(
                                                        key: ValueKey(on),
                                                        child: icon(
                                                            filled, on, glyph),
                                                      ),
                                                    )),
                                                // ชื่อ: กว้างจาก 0 ถึงเต็มตามแคปซูล (ตัดส่วนที่ยังไม่เผย)
                                                Flexible(
                                                  child: ClipRect(
                                                    child: AnimatedSize(
                                                      duration: dur,
                                                      curve: curve,
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child: on
                                                          ? Padding(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .only(
                                                                      left:
                                                                          4.0),
                                                              // ตัดขอบแทน … ระหว่างแคปซูลขยาย (ผู้ใช้ 2026-12-16
                                                              // "ตอนมัน expand แล้วไม่ขึ้น ...")
                                                              child: Text(label,
                                                                  maxLines: 1,
                                                                  softWrap:
                                                                      false,
                                                                  overflow:
                                                                      TextOverflow
                                                                          .clip,
                                                                  style: _t(
                                                                      14.0 *
                                                                          nameK,
                                                                      color:
                                                                          _blue,
                                                                      weight: FontWeight
                                                                          .w500)),
                                                            )
                                                          : const SizedBox(
                                                              width: 0.0,
                                                              height: 0.0),
                                                    ),
                                                  ),
                                                ),
                                              ]),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                              // ช่องสุดท้ายรับส่วนที่เหลือ (ผลรวมไม่ล้นเพราะเศษทศนิยมระหว่างเคลื่อน)
                              if (i == items.length - 1)
                                return Expanded(child: body);
                              return AnimatedContainer(
                                duration: dur,
                                curve: curve,
                                width: on ? pillW : otherW,
                                child: body,
                              );
                            }

                            return Row(children: [
                              for (var i = 0; i < items.length; i++) slot(i),
                            ]);
                          })),
                ),
              ),
              const SizedBox(width: 8.0),
              // ปุ่มกลมแยกชิดขวา: ค้นหาผู้ป่วย · แตะ = ช่องค้นหาขยายจากปุ่มขึ้นไปบนจอ
              // ตำแหน่งปุ่มจาก context ของปุ่มเอง (ไม่ใช้ GlobalKey: ตอนเปลี่ยนบทบาทหน้าจางสลับ
              // มีแถบล่างสองชุดพร้อมกัน key ซ้ำ = ปุ่มหลุดจากแถบ ขนาดอนันต์ จอแดง · ผู้ใช้ 2026-12-16)
              _Press(
                radius: 100.0,
                child: Builder(
                  builder: (bctx) => GestureDetector(
                    onTap: () {
                      final rb = bctx.findRenderObject() as RenderBox?;
                      _openPatientSearch(
                          from: rb != null && rb.hasSize && rb.attached
                              ? rb.localToGlobal(Offset.zero) & rb.size
                              : null);
                    },
                    child: Container(
                      width: h,
                      height: h,
                      decoration: float,
                      child: const Center(
                          // ขนาดเท่าไอคอนช่องอื่นในแถบ (ผู้ใช้ 2026-12-15 "icon ค้นหาใหญ่ไป" ตอน 46)
                          child: _McGIcon(Icons.search_rounded,
                              size: 38.0, backing: false, frame: false)),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  /// แผ่นโปรไฟล์ผู้ใช้ (แนวตั้ง): รูป ชื่อ บทบาท + ข้อมูลเวร (ชุดเดียวกับการ์ดโปรไฟล์ใน sidebar)
  /// ปุ่ม "เปลี่ยนผู้ใช้" ต้องยืนยันก่อน (ออกจากระบบ = กลับหน้าเลือกบทบาท)
  /// มือถือ: แผ่นบัญชีผู้ใช้ (ภาพอ้างอิงผู้ใช้ 2026-12-15 "หน้า user setting ของ mobile เอาแบบนี้" = แผ่นบัญชีแบบ Google)
  /// แผ่นเกือบเต็มจอ พื้น EFF4F8 · "เสร็จ" มุมขวาบน · การ์ดขาว: รูป + ชื่อ + บทบาท + ปุ่ม ⌄ กางข้อมูลเจ้าหน้าที่
  /// + ปุ่มแคปซูล "เปลี่ยนผู้ใช้" · การ์ดรายการ: ตั้งค่า
  void _ptProfileSheet(ErUser u) {
    HapticFeedback.selectionClick();
    var more = false;
    // บทบาทที่ดูรายชื่ออยู่ (ย้ายการเลือกบทบาท/เจ้าหน้าที่จากหน้าเข้าสู่ระบบมาไว้ที่นี่ ผู้ใช้ 2026-12-15)
    var role = u.role;
    // เปลี่ยนเป็นเจ้าหน้าที่คนอื่น: เข้าใหม่ทั้งหน้า (state ตามบทบาทเริ่มใหม่ แบบเข้าจากหน้าเข้าสู่ระบบ)
    Future<void> pick(BuildContext ctx, ErUser n) async {
      if (n.id == u.id) return;
      HapticFeedback.selectionClick();
      Navigator.of(ctx).pop();
      await ErSession.instance.signIn(n);
      if (!mounted) return;
      context.pushReplacementNamed(ErFlowHomeWidget.routeName);
    }

    Widget rolePill(ErRole r, String label, VoidCallback onTap) {
      final on = role == r;
      return _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 36.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? const Color(0xFFE2EAF8) : _panel,
              borderRadius: BorderRadius.circular(100.0),
              border: on
                  ? null
                  : Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            ),
            child: Text(label,
                style: _t(14.0,
                    color: on ? _blue : _ink2, weight: FontWeight.w500)),
          ),
        ),
      );
    }

    Widget info(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6.0),
          child: Row(children: [
            Expanded(
              child: Text(k,
                  style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
            ),
            Text(v, style: _t(14.0, color: _inkTitle, weight: FontWeight.w500)),
          ]),
        );
    // แถวในการ์ดรายการ: ไอคอนเปล่า ไม่มีวงกรอบ (ผู้ใช้ 2026-12-15 "icon ไม่ต้องมี circle")
    // ขนาดตามภาพอ้างอิง (ผู้ใช้ 2026-12-15 "ทำไมมันดูใหญ่ ๆ")
    Widget listRow(IconData ic, String label, VoidCallback onTap) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 16.0, 12.0, 16.0),
            child: Row(children: [
              Icon(ic, size: 22.0, color: _inkTitle),
              const SizedBox(width: 14.0),
              Expanded(
                child: Text(label,
                    style: _t(15.0, color: _inkTitle, weight: FontWeight.w500)),
              ),
              const Icon(Icons.chevron_right_rounded, size: 22.0, color: _ink3),
            ]),
          ),
        );
    final top = MediaQuery.paddingOf(context).top;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _phBg,
      // สูงพอดีเนื้อหา ไม่มีเลื่อน (ผู้ใช้ 2026-12-15 "ไม่ต้องมี scroll และเอาให้ height เท่ากับเนื้อหาภายใน")
      // กาง ⌄ = แผ่นสูงขึ้นตามเนื้อหา · ไม่เกินใต้แถบสถานะ
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height - top - 8.0),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.0))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ไม่มีปุ่มเสร็จ (ผู้ใช้ 2026-12-15 "เอาปุ่มเสร็จออก") · ปิด = แตะนอกแผ่น/ปัดลง
                  // การ์ดโปรไฟล์: รูป + ชื่อ + บทบาท · แตะทั้งการ์ดเพื่อกาง/หุบข้อมูลเจ้าหน้าที่ (⌄ บอกสถานะ)
                  // ไม่มีปุ่มออกจากระบบ (ผู้ใช้ 2026-12-15 "เอาปุ่มนี้ออก และให้การ์ดเนี้ยมัน expand")
                  _Press(
                    radius: 24.0,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        set(() => more = !more);
                      },
                      child: Container(
                        padding:
                            const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
                        decoration: BoxDecoration(
                          color: _panel,
                          borderRadius: BorderRadius.circular(24.0),
                        ),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(children: [
                                Container(
                                  width: 48.0,
                                  height: 48.0,
                                  clipBehavior: Clip.antiAlias,
                                  decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFFDCE6F5)),
                                  child: Transform.scale(
                                    scale: 1.35,
                                    alignment: const Alignment(0.0, -0.55),
                                    child: Image.asset(u.face,
                                        width: 48.0,
                                        height: 48.0,
                                        fit: BoxFit.cover),
                                  ),
                                ),
                                const SizedBox(width: 12.0),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(u.name,
                                            style: _t(17.0,
                                                color: _inkTitle,
                                                weight: FontWeight.w500)),
                                        const SizedBox(height: 2.0),
                                        Text(u.roleLabel,
                                            style: _t(13.5,
                                                color: _ink2,
                                                weight: FontWeight.w500)),
                                      ]),
                                ),
                                const SizedBox(width: 8.0),
                                // ⌄ = สถานะกาง/หุบข้อมูลเจ้าหน้าที่ (รหัส ตำแหน่ง เวร)
                                Container(
                                  width: 32.0,
                                  height: 40.0,
                                  decoration: BoxDecoration(
                                    color: _phBg,
                                    borderRadius: BorderRadius.circular(100.0),
                                  ),
                                  child: AnimatedRotation(
                                    turns: more ? 0.5 : 0.0,
                                    duration: const Duration(milliseconds: 200),
                                    child: const Icon(Icons.expand_more_rounded,
                                        size: 22.0, color: _inkTitle),
                                  ),
                                ),
                              ]),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.topCenter,
                                child: more
                                    ? Padding(
                                        padding:
                                            const EdgeInsets.only(top: 12.0),
                                        child: Column(children: [
                                          info('รหัสเจ้าหน้าที่', u.id),
                                          info(
                                              'ตำแหน่ง',
                                              u.position
                                                  .replaceAll(' · ', ' ')),
                                          info('เวร', '${u.shift} น.'),
                                        ]),
                                      )
                                    : const SizedBox(width: double.infinity),
                              ),
                            ]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12.0),
                  // บทบาทและเจ้าหน้าที่: เลือกบทบาท แล้วแตะคนในเวรเพื่อเปลี่ยนผู้ใช้ (ผู้ใช้ 2026-12-15
                  // "ไม่ต้องเลือก role [ในหน้าเข้าสู่ระบบ] เอาไปใส่ใน user profile ใน ermenu")
                  // แถบพาดมุมขวาบน "DEV MODE" (ผู้ใช้ 2026-12-15 "พาดมุมขวาบนไว้ด้วยว่า dev mode")
                  // = เครื่องมือสลับผู้ใช้สำหรับทดสอบ ไม่ใช่ฟีเจอร์จริง · ตัดแถบตามมุมโค้งการ์ด
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24.0),
                    child: Stack(children: [
                      Container(
                        padding:
                            const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 6.0),
                        decoration: BoxDecoration(
                          color: _panel,
                          borderRadius: BorderRadius.circular(24.0),
                        ),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('บทบาท',
                                  style: _t(15.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w600)),
                              const SizedBox(height: 10.0),
                              Row(children: [
                                for (final (i, (r, label)) in const [
                                  (ErRole.doctor, 'แพทย์ ER'),
                                  (ErRole.nurse, 'พยาบาล ER'),
                                  (ErRole.triage, 'คัดกรอง'),
                                ].indexed) ...[
                                  if (i > 0) const SizedBox(width: 8.0),
                                  Expanded(
                                      child: rolePill(r, label, () {
                                    HapticFeedback.selectionClick();
                                    set(() => role = r);
                                  })),
                                ],
                              ]),
                              const SizedBox(height: 6.0),
                              for (final (i, n) in erStaff
                                  .where((x) => x.role == role)
                                  .indexed)
                                InkWell(
                                  onTap: () => pick(ctx, n),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10.0),
                                    decoration: BoxDecoration(
                                      border: i == 0
                                          ? null
                                          : const Border(
                                              top: BorderSide(
                                                  color: _line, width: 0.5)),
                                    ),
                                    child: Row(children: [
                                      CircleAvatar(
                                          radius: 18.0,
                                          backgroundColor:
                                              const Color(0xFFDCE6F5),
                                          backgroundImage: AssetImage(n.face)),
                                      const SizedBox(width: 12.0),
                                      Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(n.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: _t(14.5,
                                                      color: _inkTitle,
                                                      weight: FontWeight.w500)),
                                              Text('${n.shift} น.',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: _t(12.5,
                                                      color: _ink3,
                                                      weight: FontWeight.w500)),
                                            ]),
                                      ),
                                      // คนที่ใช้อยู่ = ติ๊ก
                                      if (n.id == u.id)
                                        const Icon(Icons.check_rounded,
                                            size: 22.0, color: _blue),
                                    ]),
                                  ),
                                ),
                            ]),
                      ),
                      // แถบพาดมุมเล็ก: กึ่งกลางแถบห่างมุม 27 ตามแนวทแยง (พ้นมุมโค้ง 24) หนา 14 ตัวอักษร 8
                      Positioned(
                        top: 12.0,
                        right: -21.0,
                        child: IgnorePointer(
                          child: Transform.rotate(
                            angle: math.pi / 4,
                            child: Container(
                              width: 80.0,
                              height: 14.0,
                              alignment: Alignment.center,
                              color: _blue,
                              child: const Text('DEV MODE',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 8.0,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0.4,
                                      height: 1.0)),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12.0),
                  // การ์ดรายการ (มือถือไม่มีรางซ้าย ผู้ใช้ 2026-12-11 "เพิ่มหน้าตั้งค่าบน mobile")
                  // ตั้งค่า · ออกจากเมนูห้องฉุกเฉิน (ผู้ใช้ 2026-12-15) = การ์ดเดียว คั่นเส้นบาง
                  Material(
                    color: _panel,
                    borderRadius: BorderRadius.circular(24.0),
                    clipBehavior: Clip.antiAlias,
                    child: Column(children: [
                      listRow(Icons.settings_outlined, 'ตั้งค่า', () {
                        Navigator.of(ctx).pop();
                        _openSettings();
                      }),
                      const Divider(height: 0.5, thickness: 0.5, color: _line),
                      // ออกจากโมดูล ER กลับเมนูหลักของ HOSxP (บิลด์เว็บมีแต่ ER = กลับหน้าเข้าสู่ระบบ ER)
                      listRow(Icons.logout_rounded, 'ออกจากเมนูห้องฉุกเฉิน',
                          () {
                        Navigator.of(ctx).pop();
                        HapticFeedback.selectionClick();
                        try {
                          context.goNamed('MainPage');
                        } catch (_) {
                          context.goNamed(ErLoginWidget.routeName);
                        }
                      }),
                    ]),
                  ),
                ]),
          ),
        ),
      ),
    );
  }

  /// ภาพรวมแนวตั้ง: ตัวสลับมุมมองใต้หัว (ผู้ใช้ 2026-12-02 "เพิ่ม tab bar ให้เลือกดูระหว่าง stats card และ section ล่าง")
  /// ผู้ป่วย = ตารางงาน/รายชื่อ (ค่าเริ่ม) · สถิติ = การ์ดสถิติชุดเดียวกับแผงกรมท่า
  /// มือถือ (รอบ 2 "tabbar ไม่เลิศ"): segmented control ร่องเทาอ่อน แผ่นขาวเลื่อนไปช่องที่เลือก (ต่อเนื่อง)
  /// [inCard] = อยู่บนสุดของการ์ดขาว (มือถือ) · แท็บเล็ตแนวตั้ง = บนพื้นหน้า
  Widget _ptViewTabs({bool inCard = false}) {
    final items = <(bool, String, String?)>[
      (false, 'ผู้ป่วย', '${_patients.length}'),
      (true, 'สถิติ', null),
    ];
    final sel = _ptStatsTab ? 1 : 0;
    return Padding(
      padding: inCard
          ? const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 0.0)
          : const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 10.0),
      child: Container(
        height: 40.0,
        padding: const EdgeInsets.all(3.0),
        decoration: BoxDecoration(
          color: _panelSoft,
          borderRadius: BorderRadius.circular(100.0),
        ),
        child: LayoutBuilder(builder: (context, box) {
          final cw = box.maxWidth / items.length;
          return Stack(children: [
            // แผ่นที่เลือก: ขาว เงากรมท่าบาง · เลื่อนตามช่อง
            AnimatedPositioned(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              left: cw * sel,
              top: 0.0,
              bottom: 0.0,
              width: cw,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(100.0),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x140B1B3F),
                        blurRadius: 6.0,
                        offset: Offset(0.0, 1.0)),
                  ],
                ),
              ),
            ),
            Row(children: [
              for (final (stats, label, count) in items)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (_ptStatsTab == stats) return;
                      HapticFeedback.selectionClick();
                      setState(() => _ptStatsTab = stats);
                    },
                    child: Center(
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(label,
                            style: _t(14.5,
                                color: _ptStatsTab == stats ? _blue : _ink2,
                                weight: _ptStatsTab == stats
                                    ? FontWeight.w700
                                    : FontWeight.w600)),
                        if (count != null) ...[
                          const SizedBox(width: 6.0),
                          Text(count,
                              style: _num(13.5,
                                  color: _ptStatsTab == stats ? _blue : _ink3,
                                  weight: FontWeight.w700)),
                        ],
                      ]),
                    ),
                  ),
                ),
            ]),
          ]);
        }),
      ),
    );
  }

  /// เมนูลัดใต้ hero (แนวตั้ง ภาพรวม): หัว (wireframe Figma 1408:54) ชื่อส่วน + ลูกศร ⌄ หุบ/กาง
  /// ตัวเมนู = แผ่นแฟ้ม 4 ช่อง ไม่มีการ์ดครอบ (ผู้ใช้ 2026-12-03 "เอาการ์ดขาวรอบออก ปรับเป็น folder style")
  /// แผ่นแฟ้ม: หูแฟ้มซ้ายบน (มุมเว้าต่อเนื้อแบบแท็บแฟ้มของแอป) · พื้นไล่สีพาสเทลประจำเมนูลงขาว
  /// ไอคอนลอยล้นหูแฟ้ม (top offset) · ชื่อหนา + คำอธิบายสั้นชิดซ้ายล่าง
  /// สีพาสเทลเลี่ยงแดง/ชมพู (แดงสงวนไว้บอกค่าผิดปกติ)
  /// ส่งตรวจ · ค้นหา · ตัวชี้วัด · แนวโน้มคำนวณอย่างไร (มือถือ)
  Widget _ptRichMenu() {
    // [art] = ภาพไอคอนจาก Figma (ตัวภาพกินราว 76% ของกรอบ: วาด 58 ในช่อง 44)
    Widget item(
            IconData ic, String title, String sub, Color tone, VoidCallback go,
            {String? art}) =>
        Expanded(
          child: _Press(
            radius: 14.0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                go();
              },
              // สูง 74: ใต้ไอคอนชิดชื่อเมนู (ผู้ใช้ 2026-12-03 "padding ใต้ icon เยอะไป" สองรอบ)
              child: SizedBox(
                height: 74.0,
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _PtFolderTile(tone)),
                  ),
                  Positioned(
                    left: 6.0,
                    top: -16.0,
                    width: 44.0,
                    height: 44.0,
                    child: art != null
                        ? OverflowBox(
                            maxWidth: 58.0,
                            maxHeight: 58.0,
                            child: Image.asset(art,
                                width: 58.0, height: 58.0, fit: BoxFit.contain),
                          )
                        : _McGIcon(ic, size: 44.0, navy: true),
                  ),
                  Positioned(
                    left: 10.0,
                    right: 6.0,
                    bottom: 8.0,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _t(13.5,
                                  color: _inkTitle, weight: FontWeight.w700)),
                          Text(sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _t(11.0,
                                  color: _ink3, weight: FontWeight.w500)),
                        ]),
                  ),
                ]),
              ),
            ),
          ),
        );
    const gap = SizedBox(width: 8.0);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          _ptMenuToggle();
        },
        child: SizedBox(
          height: 24.0,
          child: Row(children: [
            Text('เมนูลัด',
                style: _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
            const Spacer(),
            AnimatedRotation(
              turns: _ptMenuOpen ? 0.0 : -0.5,
              duration: const Duration(milliseconds: 220),
              child: const Icon(Icons.keyboard_arrow_down_rounded,
                  size: 24.0, color: _inkTitle),
            ),
          ]),
        ),
      ),
      // หุบ/กาง: ช่องสูงตาม [_ptMenuK] (hero ยุบตามทุกเฟรม) · แผ่นจางเร็วกว่าความสูง ไม่ทับแท็บข้างล่าง
      if (_ptMenuK > 0.0)
        SizedBox(
          height: 103.0 * _ptMenuK,
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: 103.0,
            maxHeight: 103.0,
            child: Opacity(
              opacity: Curves.easeIn.transform(_ptMenuK),
              child: Transform.translate(
                offset: Offset(0.0, -12.0 * (1.0 - _ptMenuK)),
                child: Column(children: [
                  // เว้นที่ให้ไอคอนที่ลอยล้นหูแฟ้ม (ยอดไอคอนห่างชื่อหัว 16)
                  const SizedBox(height: 29.0),
                  Row(children: [
                    // ไอคอนส่งตรวจ: Figma node 1409:96 (ผู้ใช้ 2026-12-03)
                    item(Icons.person_add_alt_1_rounded, 'ส่งตรวจ',
                        'ผู้ป่วยใหม่', _ptMenuTone, _openQuickRegister,
                        art: 'assets/images/menu_register.png'),
                    gap,
                    // ไอคอนตัวชี้วัด: Figma node 1418:141 (ผู้ใช้ 2026-12-03)
                    item(Icons.analytics_rounded, 'ตัวชี้วัด', 'ห้องฉุกเฉิน',
                        _ptMenuTone, () => _ptGo(null, kpi: true),
                        art: 'assets/images/menu_kpi.png'),
                    gap,
                    // อุบัติเหตุหมู่: เปิดหน้าส่งตรวจเข้าโหมด MCI ทันที · ไอคอน Figma node 1443:19 (ผู้ใช้ 2026-12-03)
                    // แทนเมนูแนวโน้ม (คำอธิบาย ย้ายไป ⓘ ข้างชื่อหน้า)
                    item(Icons.groups_rounded, 'อุบัติเหตุหมู่',
                        'รับผู้บาดเจ็บ', _ptMenuTone, () {
                      _openQuickRegister();
                      _mciOpen();
                    }, art: 'assets/images/menu_mci_s.png'),
                  ]),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }

  /// หุบ/กางเมนูลัด: ไล่ [_ptMenuK] 300 ms (easeInOutCubic) ทีละเฟรม · กดซ้ำกลางทาง = กลับทิศจากค่าปัจจุบัน
  /// (state นี้ไม่มี TickerProvider: วนตามจังหวะเฟรมด้วย endOfFrame แทน)
  Future<void> _ptMenuToggle() async {
    _ptMenuOpen = !_ptMenuOpen;
    final seq = ++_ptMenuSeq;
    final from = _ptMenuK, to = _ptMenuOpen ? 1.0 : 0.0;
    final sw = Stopwatch()..start();
    while (true) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || seq != _ptMenuSeq) return;
      final p = (sw.elapsedMicroseconds / 300000.0).clamp(0.0, 1.0);
      setState(() =>
          _ptMenuK = from + (to - from) * Curves.easeInOutCubic.transform(p));
      if (p >= 1.0) return;
    }
  }
}

/// สีหูแฟ้มเมนูลัด: ฟ้าอ่อนชุดกรอบไอคอนของแอป (กฎสี 60-30-10 · ผู้ใช้ 2026-12-03 "สีไม่เลิศ" แทนพาสเทลหลายสี)
const Color _ptMenuTone = Color(0xFFDBE5FC);

/// แผ่นแฟ้มเมนูลัด: หูแฟ้มซ้ายบน (กว้าง 55% สูง 18 มุมโค้ง 8 · มุมเว้า 8 ต่อเนื้อ) + ตัวแฟ้มมุม 14
/// พื้นไล่จาก [tone] ลงเกือบขาว
class _PtFolderTile extends CustomPainter {
  const _PtFolderTile(this.tone);
  final Color tone;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    const tabH = 18.0, tr = 8.0, f = 8.0, r = 14.0;
    final tabW = w * 0.55;
    final p = Path()
      ..moveTo(0.0, h - r)
      ..lineTo(0.0, tr)
      ..arcToPoint(const Offset(tr, 0.0), radius: const Radius.circular(tr))
      ..lineTo(tabW - tr, 0.0)
      ..arcToPoint(Offset(tabW, tr), radius: const Radius.circular(tr))
      ..lineTo(tabW, tabH - f)
      ..quadraticBezierTo(tabW, tabH, tabW + f, tabH)
      ..lineTo(w - r, tabH)
      ..arcToPoint(Offset(w, tabH + r), radius: const Radius.circular(r))
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(r, h)
      ..arcToPoint(Offset(0.0, h - r), radius: const Radius.circular(r))
      ..close();
    // เงานุ่มใต้แผ่น = แยกจากพื้นหลังสีอ่อน (ไม่มีการ์ดครอบแล้ว)
    canvas.drawShadow(p, const Color(0x400B1B3F), 3.0, false);
    // แฟ้มขาวทั้งแผ่น (ผู้ใช้ 2026-12-03 "ลองเอาเป็นสีขาว") · รูปหูแฟ้มเห็นจากเงา
    canvas.drawPath(p, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PtFolderTile o) => o.tone != tone;
}

/// ไอคอน "หลังตรวจ" ในแถบเมนูมือถือ: กระเป๋าแพทย์แบบช่องตรวจรักษา แต่ในกระเป๋าเป็นเครื่องหมายถูก (ตรวจเสร็จ)
/// สไตล์เดียวกับ _McGIcon: วงกลม + สัญลักษณ์สองโทนแบ่งแนวทแยง · ไม่รองขาว (เครื่องหมายถูกเจาะทะลุเห็นสีวง)
/// ผู้ใช้ 2026-12-04 "เอาเป็นรูปเหมือนของตรวจรักษา แต่ด้านในกระเป๋าเป็น checked icon"
class _NavBagCheckIcon extends StatelessWidget {
  const _NavBagCheckIcon({required this.on, this.white = false});

  final bool on;

  /// true = สองโทนขาว ไม่มีวง (แท็บที่เลือกในรางซ้าย tablet บนพื้นกรมท่า)
  final bool white;
  static const double size = 48.0;

  @override
  Widget build(BuildContext context) {
    final light = white
        ? const Color(0xFFD3D8E4)
        : on
            ? const Color(0xFF5A69B4)
            : _g5;
    final dark = white
        ? Colors.white
        : on
            ? const Color(0xFF2B3F96)
            : const Color(0xFF80868B);
    final g = 24.0 * size / 40.0;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // ไม่ได้เลือก = ไม่มีวงเทา (ผู้ใช้ 2026-12-04 "เอาวงล้อมเทา ๆ ออก")
        color: on && !white ? const Color(0xFFDBE5FC) : null,
      ),
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, light, dark, dark],
          stops: const [0.0, 0.5, 0.5, 1.0],
        ).createShader(r),
        child: SizedBox(
            width: g,
            height: g,
            child: CustomPaint(painter: _BagCheckPainter())),
      ),
    );
  }
}

class _BagCheckPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24.0);
    final white = Paint()..color = Colors.white;
    final clear = Paint()..blendMode = BlendMode.clear;
    canvas.saveLayer(const Rect.fromLTWH(0.0, 0.0, 24.0, 24.0), Paint());
    // หูหิ้ว (เจาะช่องกลาง) + ตัวกระเป๋า: พิกัดเดียวกับ path ของ Icons.medical_services_rounded
    canvas.drawRRect(
        RRect.fromLTRBR(8.0, 2.0, 16.0, 8.0, const Radius.circular(2.0)),
        white);
    canvas.drawRect(const Rect.fromLTRB(10.0, 4.0, 14.0, 6.0), clear);
    canvas.drawRRect(
        RRect.fromLTRBR(2.0, 6.0, 22.0, 22.0, const Radius.circular(2.0)),
        white);
    // เครื่องหมายถูกเจาะทะลุ: เส้นหนา 2 ปลายมน กลางที่ (12, 14) ขนาดเท่ากากบาทของช่องตรวจรักษา
    canvas.drawPath(
        Path()
          ..moveTo(8.6, 14.1)
          ..lineTo(11.0, 16.5)
          ..lineTo(15.6, 11.9),
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BagCheckPainter old) => false;
}

/// แบนเนอร์สรุปผู้ป่วย (หน้าช่วงงานมือถือ): สไลด์จาก _waitSlides เต็มกว้าง ปัดซ้ายขวาได้
/// เลื่อนเองทุก 5 วิ (แตะ/ปัด = หยุดรอบนั้น) · ซ้าย = หัวข้อ หัวเรื่อง รายละเอียด · ขวา = ภาพประกอบ
/// ผิดปกติ = พื้นแดงอ่อน หัวเรื่องแดง · ปกติ = พื้นฟ้าอ่อน
class _PtSumBanner extends StatefulWidget {
  const _PtSumBanner({super.key, required this.slides});
  final List<_WaitSlide> slides;
  @override
  State<_PtSumBanner> createState() => _PtSumBannerState();
}

class _PtSumBannerState extends State<_PtSumBanner> {
  // หน้าแบนเนอร์กว้างเท่าเนื้อหา แต่ตัวเลื่อนล้นถึงขอบจอ (side scroll ไม่ตัดที่ระยะขอบ) · ตั้งใน build
  PageController _pc = PageController();
  double _vf = 1.0;
  int _i = 0;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  void _arm() {
    _tick?.cancel();
    if (widget.slides.length < 2) return;
    _tick = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pc.hasClients) return;
      if (!TickerMode.valuesOf(context).enabled) return;
      final n = (_i + 1) % widget.slides.length;
      _pc.animateToPage(n,
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _pc.dispose();
    super.dispose();
  }

  /// ภาพประกอบขวาของแบนเนอร์: อาการสำคัญ = ใบบันทึก + หูฟัง · สัญญาณชีพ = คนบนจอวัด · อื่น = ไอคอนวงสองโทน
  Widget _art(_WaitSlide s) {
    if (s.tag == 'อาการสำคัญ') {
      return const SizedBox(
          width: 88.0, height: 66.0, child: IgnorePointer(child: _CcArt()));
    }
    if (s.tag == 'สัญญาณชีพ') {
      return SizedBox(
        width: 88.0,
        height: 66.0,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: -6.0,
            top: -16.0,
            width: 96.0,
            height: 96.0,
            child: IgnorePointer(
                child:
                    Transform.flip(flipX: true, child: const _RemeasureArt())),
          ),
        ]),
      );
    }
    return SizedBox(
        width: 88.0,
        height: 66.0,
        child: Center(
            child: _McGIcon(s.glyph, on: true, alert: s.alert, size: 58.0)));
  }

  /// หนึ่งหน้า: การ์ดเริ่มต่ำลง 14 · ภาพประกอบมุมขวาบนล้นขอบบนการ์ด (top offset)
  /// บรรทัดใหญ่ + บรรทัดรองของสไลด์ (วัดความสูงกับวาดใช้ตัวเดียวกัน)
  /// สัญญาณชีพผิดปกติ: เน้นที่ค่า (บรรทัดแรกของรายละเอียด) · "ผิดปกติ n ค่า" ลงเป็นบรรทัดรอง (ผู้ใช้ 2026-12-04)
  (String, String) _bigSub(_WaitSlide s) {
    final lines = s.body.split('\n').where((l) => l.trim().isNotEmpty).toList();
    return s.tag == 'สัญญาณชีพ' && s.alert && lines.isNotEmpty
        ? (lines.first, [s.title, ...lines.skip(1)].join('\n'))
        : (s.title, s.body);
  }

  Widget _page(_WaitSlide s) => Stack(clipBehavior: Clip.none, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4.0, 8.0, 4.0, 0.0),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            padding: const EdgeInsets.fromLTRB(16.0, 12.0, 104.0, 12.0),
            decoration: BoxDecoration(
              // ไล่สีบน → ล่างขาว ไม่มีเส้นขอบ (ผู้ใช้ 2026-12-04)
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: s.alert
                    ? const [Color(0xFFFDECEC), Colors.white]
                    : const [Color(0xFFE6EEFC), Colors.white],
              ),
              borderRadius: BorderRadius.circular(18.0),
            ),
            child: Builder(builder: (context) {
              final (big, sub) = _bigSub(s);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Text(s.tag,
                      style: _pt(12.5, color: _ink2, weight: FontWeight.w500)),
                  const SizedBox(height: 4.0),
                  Text(big,
                      style: _pt(18.0,
                          color: s.alert ? _red : _ink,
                          weight: FontWeight.w500)),
                  if (sub.isNotEmpty) ...[
                    const SizedBox(height: 4.0),
                    Text(sub,
                        style: _pt(13.0, color: _ink2, weight: FontWeight.w500)
                            .copyWith(height: 1.4)),
                  ],
                ],
              );
            }),
          ),
        ),
        Positioned(right: 12.0, top: 0.0, child: _art(s)),
      ]);

  @override
  Widget build(BuildContext context) {
    final n = widget.slides.length;
    if (n == 0) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // side scroll principle: ตัวเลื่อนกว้างเต็มจอ (ล้นระยะขอบแผ่น 16 ทั้งสองข้าง)
      // หน้าแบนเนอร์ = กว้างเท่าเนื้อหา (viewportFraction) ใบข้าง ๆ โผล่ที่ขอบจอ ไม่โดนตัดกลางทาง
      LayoutBuilder(builder: (context, box) {
        // หน้า = กว้างเนื้อหา + ช่อง 4 สองข้าง → ตัวการ์ดตรงแนวขอบเนื้อหา 16 พอดี (ไม่เยื้องเข้าใน)
        final vf = (box.maxWidth + 8.0) / (box.maxWidth + 32.0);
        if ((vf - _vf).abs() > 0.001) {
          _vf = vf;
          final old = _pc;
          _pc = PageController(viewportFraction: vf, initialPage: _i);
          WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
        }
        // ความสูง = หน้าที่ข้อความยาวสุด (วัดจริง) · ทุกหน้าสูงเท่ากัน ปัดแล้วไม่กระโดด
        final textW = box.maxWidth - 16.0 - 104.0;
        double hOf(String t, TextStyle st) {
          final tp = TextPainter(
              text: TextSpan(text: t, style: st),
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(context))
            ..layout(maxWidth: math.max(1.0, textW));
          return tp.height;
        }

        var bannerH = 0.0;
        for (final sl in widget.slides) {
          final (big, sub) = _bigSub(sl);
          final h = 12.0 +
              hOf(sl.tag, _pt(12.5, weight: FontWeight.w500)) +
              4.0 +
              hOf(big, _pt(18.0, weight: FontWeight.w500)) +
              (sub.isEmpty
                  ? 0.0
                  : 4.0 +
                      hOf(
                          sub,
                          _pt(13.0, weight: FontWeight.w500)
                              .copyWith(height: 1.4))) +
              12.0;
          // +4 = เส้นขอบ + ปัดเศษความสูงบรรทัด (กันล้นล่าง 1 px)
          bannerH = math.max(bannerH, h + 4.0);
        }
        return SizedBox(
          // +14 = ที่ให้ภาพประกอบล้นขอบบนการ์ด (PageView ตัดขอบ) · ไม่เตี้ยกว่า 118
          height: math.max(112.0, bannerH + 8.0),
          child: OverflowBox(
            minWidth: box.maxWidth + 32.0,
            maxWidth: box.maxWidth + 32.0,
            child: NotificationListener<ScrollStartNotification>(
              // ผู้ใช้ปัดเอง = เริ่มนับรอบใหม่ (ไม่เลื่อนแทรกระหว่างอ่าน)
              onNotification: (n) {
                if (n.dragDetails != null) _arm();
                return false;
              },
              child: PageView.builder(
                controller: _pc,
                itemCount: n,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (context, i) => _page(widget.slides[i]),
              ),
            ),
          ),
        );
      }),
      // จุดบอกหน้าใต้แบนเนอร์ กึ่งกลาง
      const SizedBox(height: 8.0),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var k = 0; k < n; k++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(horizontal: 3.0),
            width: k == _i ? 18.0 : 6.0,
            height: 6.0,
            decoration: BoxDecoration(
              color: k == _i ? _blue : const Color(0xFFC9CED8),
              borderRadius: BorderRadius.circular(3.0),
            ),
          ),
      ]),
    ]);
  }
}

/// แผ่นหน้าช่วงงานมือถือที่หุบด้วยท่าลาก: หัวแผ่น (กรมท่า 56) + แผ่นขาวที่เลื่อนเนื้อหาได้
/// ค่าหุบ 0..1 → ระยะเลื่อนแผ่น 0..[range] (ส่งออกที่ [_ptPhaseY] ให้หัว/ฉาก/แถบบนเคลื่อนตาม)
/// ยังไม่หุบสุด = ลากที่ไหนของแผ่นก็หุบ/กาง · หุบสุด = เนื้อหาเลื่อนได้ · เนื้อหาอยู่บนสุดแล้วดึงลง = กางกลับ
class _PtCollapseSheet extends StatefulWidget {
  const _PtCollapseSheet(
      {super.key,
      required this.range,
      required this.top,
      required this.header,
      required this.bottomPad,
      required this.child});
  final double range, top, bottomPad;
  final Widget header, child;
  @override
  State<_PtCollapseSheet> createState() => _PtCollapseSheetState();
}

class _PtCollapseSheetState extends State<_PtCollapseSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 320))
    ..addListener(() => _ptPhaseY.value = _c.value * widget.range);
  final ScrollController _sc = ScrollController();

  @override
  void initState() {
    super.initState();
    _ptPhaseY.value = 0.0;
  }

  @override
  void dispose() {
    _c.dispose();
    _sc.dispose();
    super.dispose();
  }

  void _drag(double dy) {
    _c.value = (_c.value - dy / widget.range).clamp(0.0, 1.0);
  }

  /// ค่าหุบตอนเริ่มลาก (ตัดสินทิศจากระยะที่ลากจริง)
  double _from = 0.0;

  /// กำลังดึงลงจากเนื้อหาบนสุดเพื่อกางแผ่น: ตัวเลื่อนต้องเปิดค้างจนปล่อยนิ้ว
  /// (เดิมพอแผ่นขยับ open = false ตัวเลื่อนถูกปิดกลางท่า ท่าลากตัด แผ่นเด้งกลับ
  /// ผู้ใช้ 2026-12-11 "เลื่อนขึ้นไม่ได้" บน iPhone)
  bool _pulling = false;

  void _settle(double v) {
    // ปัดเร็ว = ตามทิศ · ลากเกิน 24 px = ไปตามทิศที่ลาก · น้อยกว่านั้น = กลับที่เดิม
    final moved = (_c.value - _from) * widget.range;
    final bool up;
    if (v < -300.0) {
      up = true;
    } else if (v > 300.0) {
      up = false;
    } else if (moved.abs() > 24.0) {
      up = moved > 0.0;
    } else {
      up = _from > 0.5;
    }
    _c.animateTo(up ? 1.0 : 0.0, curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final open = _c.value >= 0.999;
          return Stack(clipBehavior: Clip.hardEdge, children: [
            Positioned(
              left: 0.0,
              right: 0.0,
              top: widget.top - _c.value * widget.range,
              bottom: 0.0,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                // ยังไม่หุบสุด: ตัวเลื่อนเนื้อหาปิด ท่าลากทั้งแผ่นมาที่นี่
                onVerticalDragStart: open ? null : (_) => _from = _c.value,
                onVerticalDragUpdate: open ? null : (d) => _drag(d.delta.dy),
                onVerticalDragEnd:
                    open ? null : (d) => _settle(d.primaryVelocity ?? 0.0),
                child: Container(
                  decoration: const BoxDecoration(
                    color: _blue,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24.0)),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        widget.header,
                        Expanded(
                          child: Container(
                            decoration: const BoxDecoration(
                              color: _panel,
                              borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(24.0)),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: NotificationListener<ScrollNotification>(
                              onNotification: (n) {
                                // หุบสุดแล้ว เนื้อหาอยู่บนสุด ดึงลงต่อ = กางแผ่นกลับ
                                if (n is ScrollStartNotification) {
                                  _from = _c.value;
                                }
                                if (n is OverscrollNotification &&
                                    n.overscroll < 0.0 &&
                                    n.dragDetails != null) {
                                  _pulling = true;
                                  _drag(-n.overscroll);
                                } else if (n is ScrollEndNotification) {
                                  final was = _pulling;
                                  _pulling = false;
                                  if (_c.value < 0.999 && _c.value > 0.0) {
                                    _settle(was
                                        ? (n.dragDetails?.primaryVelocity ??
                                            0.0)
                                        : 0.0);
                                  } else if (was) {
                                    setState(() {});
                                  }
                                }
                                return false;
                              },
                              child: SingleChildScrollView(
                                controller: _sc,
                                // หุบสุด: รับลากเสมอ (เนื้อหาสั้นก็ดึงลงเพื่อกางได้)
                                physics: open || _pulling
                                    ? const AlwaysScrollableScrollPhysics(
                                        parent: ClampingScrollPhysics())
                                    : const NeverScrollableScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                    16.0, 20.0, 16.0, widget.bottomPad),
                                child: widget.child,
                              ),
                            ),
                          ),
                        ),
                      ]),
                ),
              ),
            ),
          ]);
        },
      );
}

/// จุดบนหุ่นหนึ่งจุดของ hero หน้าผู้ป่วยมือถือ
class _PtPlot {
  const _PtPlot(
      {required this.src,
      required this.title,
      required this.sub,
      required this.code,
      required this.focus,
      required this.open,
      this.photos = const []});
  final String src, title, sub, code;

  /// รูปที่แนบไว้กับบริเวณนี้ในการตรวจร่างกาย
  final List<Uint8List> photos;
  final Map<String, Object?> focus;
  final VoidCallback open;
}

/// hero หน้าผู้ป่วยมือถือ: กล้องซูมไปทีละจุด (วนทุก 6 วินาที) · headline ฝั่งซ้ายบนม่านมืด
/// · วงเรืองที่จุดปัจจุบัน · จุดบอกลำดับ · แตะ headline = เปิดรายละเอียดจุดนั้น
class _PtPlotHero extends StatefulWidget {
  const _PtPlotHero(
      {super.key,
      required this.plots,
      required this.spots,
      this.paused = false,
      required this.onRead,
      required this.onTap,
      this.cc = '',
      this.dx = 0.0,
      this.dy = 0.0});

  /// อาการสำคัญ: ใช้เป็นหัวเมื่อไม่มีจุดบนหุ่นให้ชี้
  final String cc;

  /// ช่องฉากเลื่อนจากขอบซ้ายเท่านี้ (ตำแหน่งจุดจากฉาก + dx = ตำแหน่งในกรอบนี้)
  final double dx, dy;

  /// ฉากถูกบัง: หยุดวน (กล้องไม่ขยับ = ฉากไม่วาด)
  final bool paused;
  final List<_PtPlot> plots;
  final ValueNotifier<List<ErBedScreenPos>> spots;
  final Future<void> Function(_PtPlot) onRead;
  final ValueChanged<_PtPlot> onTap;
  @override
  State<_PtPlotHero> createState() => _PtPlotHeroState();
}

class _PtPlotHeroState extends State<_PtPlotHero>
    with SingleTickerProviderStateMixin {
  int _i = 0;
  Timer? _timer;

  /// เวลาที่เหลือของจุดปัจจุบัน (เติมในจุดบอกลำดับที่เลือก · ผู้ใช้ 2026-12-08 ให้รู้ว่าจะเปลี่ยนเมื่อไร)
  late final AnimationController _prog =
      AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void initState() {
    super.initState();
    // สร้างไว้ก่อน: ผู้ป่วยที่ไม่มีจุดให้ชี้ไม่เคยเรียกใช้ แล้วจะไปสร้างตอน dispose = error
    _prog.value = 0.0;
    // เริ่มซูมหลังฉากเข้าที่ (กล้องบินจากหน้าเตียงก่อน)
    _timer = Timer(const Duration(milliseconds: 900), () => _go(0));
  }

  /// ข้อความเต็มของจุด (sheet ของหน้า) · หยุดวนระหว่างอ่าน
  Future<void> _readMore(_PtPlot x) async {
    HapticFeedback.selectionClick();
    _timer?.cancel();
    _prog.stop();
    await widget.onRead(x);
    // ปิดแล้ววนต่อ
    if (mounted && !widget.paused && widget.plots.length > 1) {
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 6), () => _go(_i + 1));
      _prog.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant _PtPlotHero old) {
    super.didUpdateWidget(old);
    if (widget.paused && !old.paused) {
      _timer?.cancel();
      _prog.stop();
    }
    // ฉากถูกใช้ที่อื่นระหว่างนั้น (วาดภาพ/กรอกข้อมูล) = ตั้งกล้องคืน
    if (!widget.paused && old.paused && widget.plots.isEmpty) {
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 400), () => _go(0));
    }
    // กลับมาเห็นฉาก: อยู่จุดเดิมต่ออีกรอบก่อนไปจุดถัดไป
    if (!widget.paused && old.paused && widget.plots.length > 1) {
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 6), () => _go(_i + 1));
      _prog.forward(from: 0.0);
    }
  }

  void _go(int i) {
    if (!mounted || widget.paused) return;
    // ยังไม่มีข้อมูล = มุมเดียวกับตอนชี้จุดที่ศีรษะ ไม่ใช่หุ่นยืนเต็มตัว (ผู้ใช้ 2026-12-24)
    if (widget.plots.isEmpty) {
      _sceneCtl.focus(const {
        'a': 'Head',
        // เล็งเหนือศีรษะเล็กน้อย = หัวหุ่นไม่ชนปุ่มบันทึกส่งต่อ (หัวหน้านี้เตี้ยกว่าตอนมีข้อความ)
        'b': 'Chest',
        't': -0.1,
        'zoom': 0.6,
        'spin': _ptIsoSpin,
        'tilt': _ptIsoTilt,
      });
      return;
    }
    setState(() => _i = i % widget.plots.length);
    final cur = widget.plots[_i];
    _sceneCtl.focus(cur.focus);
    _ptFocusN.value = cur.code;
    _timer?.cancel();
    if (widget.plots.length > 1) {
      _timer = Timer(const Duration(seconds: 6), () => _go(_i + 1));
      _prog.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _prog.dispose();
    // ออกจากหน้า/เปลี่ยนชุดจุด = คืนกล้องทั้งตัว
    _sceneCtl.focus(null);
    // คืนการเรืองแสงทุกจุดหลังเฟรมนี้ (ห้ามแจ้ง listener ระหว่างรื้อ tree)
    WidgetsBinding.instance.addPostFrameCallback((_) => _ptFocusN.value = null);
    super.dispose();
  }

  /// บรรทัดนำบอกที่มา (ไม่มีพื้น): ไอคอนกรมท่า + ชื่อที่มา · ไอคอนชุดเดียวกับคำอธิบาย FYI
  Widget _srcTag(String s) => Row(mainAxisSize: MainAxisSize.min, children: [
        _ptSrcIcon(s),
        const SizedBox(width: 6.0),
        Text(_srcName(s), style: _pt(13.0, color: _ink2)),
      ]);

  /// สไลด์โปรไฟล์ (แบบหน้าโปรไฟล์ภาพอ้างอิงของผู้ใช้): รูปใหญ่ขอบขาว · ชื่อ · ข้อมูลย่อ · แถวตัวเลข
  String _srcName(String s) => switch (s) {
        'CC' => 'อาการสำคัญ',
        'DX' => 'การวินิจฉัย',
        'PE' => 'ตรวจร่างกาย',
        _ => s,
      };

  @override
  Widget build(BuildContext context) {
    final plots = widget.plots;
    if (plots.isEmpty) {
      // ไม่มีจุดบนหุ่น: บอกอาการสำคัญของคนนี้ หรือบอกว่ายังไม่ได้บันทึก (เดิมโล่งทั้งหัว · ผู้ใช้ 2026-12-23)
      final cc = widget.cc.trim();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 0.0, 16.0),
        child: FractionallySizedBox(
          alignment: Alignment.topLeft,
          widthFactor: 0.56,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _srcTag('CC'),
              const SizedBox(height: 6.0),
              Text(cc.isEmpty ? 'รอซักประวัติ' : cc,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: _pt(22.0, color: _inkTitle).copyWith(height: 1.3)),
              if (cc.isEmpty) ...[
                const SizedBox(height: 4.0),
                // บอกว่าหุ่นนี้ไว้ดูอะไร (ผู้ใช้ 2026-12-24)
                Text('บันทึกแล้ว จุดที่มีอาการจะขึ้นบนหุ่น',
                    style: _pt(13.0, color: _ink2).copyWith(height: 1.45)),
              ],
            ],
          ),
        ),
      );
    }
    final x = plots[_i.clamp(0, plots.length - 1)];
    return LayoutBuilder(builder: (context, box) {
      return Stack(clipBehavior: Clip.none, children: [
        // รูปที่แนบในการตรวจร่างกาย: วางบนหุ่นข้างหมุดของจุดที่ดูอยู่ (ผู้ใช้ 2026-12-08 "แสดงบนหุ่นสิ")
        if (x.photos.isNotEmpty)
          ValueListenableBuilder<List<ErBedScreenPos>>(
            valueListenable: widget.spots,
            builder: (context, spots, _) {
              final h =
                  spots.where((s) => s.code == x.code && s.visible).firstOrNull;
              if (h == null) return const SizedBox.shrink();
              // รูปย่อใบเดียว (รูปล่าสุด) + ป้าย "+n" เมื่อมีหลายรูป · แตะ = เปิดหน้าวาดภาพ
              const d = 56.0;
              final more = x.photos.length - 1;
              final left =
                  (h.dx + widget.dx + 14.0).clamp(8.0, box.maxWidth - d - 16.0);
              final top = (h.dy + widget.dy - d - 8.0)
                  .clamp(8.0, box.maxHeight - d - 8.0);
              return Positioned(
                left: left,
                top: top,
                child: GestureDetector(
                  onTap: () => widget.onTap(x),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('ph-${x.code}'),
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutBack,
                    builder: (context, k, child) => Transform.scale(
                        scale: 0.6 + 0.4 * k,
                        alignment: Alignment.bottomLeft,
                        child:
                            Opacity(opacity: k.clamp(0.0, 1.0), child: child)),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(
                        width: d,
                        height: d,
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12.0),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 8.0,
                                offset: Offset(0.0, 2.0))
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9.5),
                          child: Image.memory(x.photos.last,
                              fit: BoxFit.cover, gaplessPlayback: true),
                        ),
                      ),
                      if (more > 0)
                        Positioned(
                          right: -6.0,
                          top: -6.0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6.0, vertical: 1.0),
                            decoration: BoxDecoration(
                              color: _blue,
                              borderRadius: BorderRadius.circular(100.0),
                              border:
                                  Border.all(color: Colors.white, width: 1.5),
                            ),
                            child: Text('+$more',
                                style: _pt(11.0, color: Colors.white)),
                          ),
                        ),
                    ]),
                  ),
                ),
              );
            },
          ),
        // ชิดบนของฉาก (ผู้ใช้ 2026-12-08 "headline alignment start") · ล่างเว้นให้ปุ่ม FYI
        Positioned(
          left: 16.0,
          top: 16.0,
          bottom: 16.0,
          width: box.maxWidth * 0.52,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onTap(x),
            child: AnimatedSwitcher(
              layoutBuilder: (cur, prev) => Stack(
                  alignment: Alignment.topLeft,
                  children: [...prev, if (cur != null) cur]),
              // ต่อเนื่อง (ผู้ใช้ 2026-12-08): อันเดิมเลื่อนขึ้น+จางออกก่อน แล้วอันใหม่เลื่อนขึ้นจากล่าง+ชัดขึ้น
              // ไม่ซ้อนกันกลางทาง (ข้อความสองชุดทับกัน = กระตุก)
              duration: const Duration(milliseconds: 520),
              transitionBuilder: (c, a) {
                final incoming = c.key == ValueKey('plot-$_i-${x.code}');
                final fade = CurvedAnimation(
                    parent: a,
                    curve: incoming
                        ? const Interval(0.45, 1.0, curve: Curves.easeOut)
                        : const Interval(0.55, 1.0, curve: Curves.easeIn));
                return FadeTransition(
                  opacity: fade,
                  child: SlideTransition(
                    position: Tween(
                            begin: Offset(0.0, incoming ? 0.12 : -0.12),
                            end: Offset.zero)
                        .animate(CurvedAnimation(
                            parent: a,
                            curve: incoming
                                ? const Interval(0.45, 1.0,
                                    curve: Curves.easeOutCubic)
                                : const Interval(0.55, 1.0,
                                    curve: Curves.easeInCubic))),
                    child: c,
                  ),
                );
              },
              child: Column(
                key: ValueKey('plot-$_i-${x.code}'),
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _srcTag(x.src),
                  const SizedBox(height: 6.0),
                  Text(x.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _pt(22.0, color: _inkTitle).copyWith(height: 1.3)),
                  if (x.sub.isNotEmpty) const SizedBox(height: 4.0),
                  // คำอธิบายสูงสุด 3 บรรทัด (ผู้ใช้ 2026-12-08 เดิม 5 ชนปุ่ม FYI)
                  // ยาวเกิน 3 บรรทัด = ตัดแล้วต่อท้ายด้วย "… อ่านต่อ" (ผู้ใช้ 2026-12-08 text button ท้ายประโยค)
                  // แตะคำอธิบาย = ข้อความเต็มใน sheet
                  if (x.sub.isNotEmpty)
                    LayoutBuilder(builder: (context, c) {
                      final st = _pt(13.0, color: _ink2);
                      final more = _pt(13.0, color: _blue);
                      bool fits(String t, {bool tail = false}) {
                        final tp = TextPainter(
                          text: TextSpan(style: st, children: [
                            TextSpan(text: t),
                            if (tail) TextSpan(text: 'อ่านต่อ', style: more),
                          ]),
                          maxLines: 3,
                          textDirection: TextDirection.ltr,
                        )..layout(maxWidth: c.maxWidth);
                        final ok = !tp.didExceedMaxLines;
                        tp.dispose();
                        return ok;
                      }

                      if (fits(x.sub)) return Text(x.sub, style: st);
                      var lo = 0, hi = x.sub.length;
                      while (lo < hi) {
                        final m = (lo + hi + 1) ~/ 2;
                        if (fits('${x.sub.substring(0, m).trimRight()}… ',
                            tail: true)) {
                          lo = m;
                        } else {
                          hi = m - 1;
                        }
                      }
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _readMore(x),
                        child: Text.rich(
                          TextSpan(style: st, children: [
                            TextSpan(
                                text:
                                    '${x.sub.substring(0, lo).trimRight()}… '),
                            TextSpan(text: 'อ่านต่อ', style: more),
                          ]),
                          maxLines: 3,
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ),
        // จุดบอกลำดับ กลางล่างของฉาก (ผู้ใช้ 2026-12-08) · แตะ = ไปจุดนั้น
        if (plots.length > 1)
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 12.0,
            child: Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var k = 0; k < plots.length; k++)
                  GestureDetector(
                    onTap: () => _go(k),
                    // จุดที่เลือก = แถบยาว เติมสีกรมท่าตามเวลาที่เหลือก่อนเปลี่ยนจุด (แบบ story)
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      margin: const EdgeInsets.symmetric(horizontal: 3.0),
                      width: k == _i ? 24.0 : 6.0,
                      height: 6.0,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFFC4C7C5),
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      alignment: Alignment.centerLeft,
                      child: k == _i
                          ? AnimatedBuilder(
                              animation: _prog,
                              builder: (context, _) => FractionallySizedBox(
                                widthFactor: plots.length > 1
                                    ? _prog.value.clamp(0.0, 1.0)
                                    : 1.0,
                                heightFactor: 1.0,
                                child: const ColoredBox(color: _blue),
                              ),
                            )
                          : null,
                    ),
                  ),
              ]),
            ),
          ),
      ]);
    });
  }
}

/// หัวค้าง (pinned) ความสูงคงที่ของหน้าผู้ป่วยมือถือ (แถบแท็บแฟ้ม)
class _PtFixedHeader extends SliverPersistentHeaderDelegate {
  _PtFixedHeader(
      {required this.height, required this.child, this.fade = Colors.white});
  final double height;
  // สีจางใต้แถบแท็บ = สีพื้นเนื้อหา (แท็บภาพรวมบนมือถือ = เทา)
  final Color fade;
  final Widget child;
  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;
  @override
  Widget build(BuildContext context, double shrink, bool overlaps) =>
      Stack(clipBehavior: Clip.none, children: [
        SizedBox.expand(child: child),
        // เนื้อหาที่เลื่อนเข้าใต้แถบแท็บค่อย ๆ จางหาย ไม่ตัดแข็ง (ผู้ใช้ 2026-12-08 "ฟุ้ง ๆ")
        // วาดล้นขอบล่างของหัว (หัวค้างวาดทับเนื้อหาอยู่แล้ว)
        // ทึบช่วงบน 12 px ก่อนค่อยจาง: ขอบบนของการ์ดที่เลื่อนเข้ามาไม่โผล่เป็นเส้นเทาลอยใต้แถบ (ผู้ใช้ 2026-12-08)
        Positioned(
          left: 0.0,
          right: 0.0,
          bottom: -32.0,
          height: 32.0,
          child: IgnorePointer(
            // ค่าเริ่มต้น (ยังไม่มีเนื้อหาเลื่อนเข้าใต้แถบ) = ไม่ฟุ้ง (ผู้ใช้ 2026-12-09)
            child: AnimatedOpacity(
              opacity: overlaps ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 160),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [fade, fade, fade.withValues(alpha: 0.0)],
                    stops: const [0.0, 0.375, 1.0],
                  ),
                ),
              ),
            ),
          ),
        ),
      ]);
  @override
  bool shouldRebuild(_PtFixedHeader o) => true;
}

/// ตัดขอบขวา/บน/ล่างตามปกติ แต่ปล่อยด้านซ้าย (มุมเว้าของแท็บแรกเลยขอบจอได้)
class _PtNoLeftClip extends CustomClipper<Rect> {
  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-40.0, -40.0, size.width, size.height + 40.0);
  @override
  bool shouldReclip(_PtNoLeftClip old) => false;
}

/// กระดาษในการ์ดกำลังบันทึก (ผู้ใช้ 2026-12-08): ชุดเดียวกับกระดาษปลาย stepper (_PaperLayerPainter)
/// เข้ามา = มุมขวาล่างพับขึ้น (ท่าเดิม) · จากนั้นวนเติมบรรทัด skeleton ทีละเส้น แล้วจางเริ่มใหม่
/// ไม่สลับแผ่น
class _PtPaperFill extends StatefulWidget {
  const _PtPaperFill();
  @override
  State<_PtPaperFill> createState() => _PtPaperFillState();
}

class _PtPaperFillState extends State<_PtPaperFill>
    with TickerProviderStateMixin {
  late final AnimationController _fold = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));
  late final AnimationController _loop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 7000));
  Timer? _start;

  @override
  void initState() {
    super.initState();
    _start = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _fold.forward().whenComplete(() {
        if (mounted) _loop.repeat();
      });
    });
  }

  @override
  void dispose() {
    _start?.cancel();
    _fold.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_fold, _loop]),
        builder: (context, _) {
          final t = _loop.value;
          // ช้า ๆ ไม่แย่งสายตา: 0..0.6 เติมครบ 4 บรรทัด · ค้างนาน · 0.8..1 ค่อย ๆ จาง
          final fill = (t / 0.6).clamp(0.0, 1.0);
          final alpha =
              t < 0.8 ? 1.0 : 1.0 - Curves.easeInOut.transform((t - 0.8) / 0.2);
          return Stack(children: [
            const Positioned.fill(
                child: CustomPaint(
                    painter: _PaperLayerPainter(0.0, back: true, stack: 1))),
            Positioned.fill(
              child: CustomPaint(
                painter: _PaperLayerPainter(
                    Curves.easeOutBack.transform(_fold.value),
                    fill: _loop.isAnimating ? fill : 0.0,
                    fillAlpha: alpha),
              ),
            ),
          ]);
        },
      );
}

/// แสงวาบวิ่งผ่านลูก (ป้าย ESI) เป็นระยะ: วาบ 0.9 วิ แล้วพัก ~2.6 วิ วนไป
/// วาดเฉพาะบนพิกเซลของลูก (srcATop) ไม่เลยขอบ
class _PtGlint extends StatefulWidget {
  const _PtGlint({required this.child});
  final Widget child;

  @override
  State<_PtGlint> createState() => _PtGlintState();
}

class _PtGlintState extends State<_PtGlint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3500))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          // ช่วงแรกของรอบ = แสงวิ่งซ้าย → ขวา · ที่เหลือพัก (ไม่วาดแสง)
          final x =
              Curves.easeInOut.transform((_c.value / 0.26).clamp(0.0, 1.0));
          if (_c.value > 0.26) return child!;
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (r) => LinearGradient(
              begin: Alignment(-2.2 + 3.4 * x, -0.6),
              end: Alignment(-1.2 + 3.4 * x, 0.6),
              colors: const [
                Color(0x00FFFFFF),
                Color(0x8CFFFFFF),
                Color(0x00FFFFFF),
              ],
              stops: const [0.0, 0.5, 1.0],
            ).createShader(r),
            child: child,
          );
        },
      );
}

/// ภาพแทนค่าสัญญาณชีพแต่ละชนิด (การ์ดมือถือ)
class _PtVsViz extends CustomPainter {
  const _PtVsViz(this.lb, this.v, this.lo, this.hi, this.ink,
      {this.dbp, this.hist = const []});
  final String lb;
  final double v, lo, hi;
  final Color ink;
  final double? dbp;
  final List<double> hist;

  // สีเข้มขึ้น (ผู้ใช้ 2026-12-09 "สีจางเกิน")
  static const _track = Color(0xFFE1E4EA);

  @override
  void paint(Canvas cv, Size s) {
    if (lb == 'SBP') return _bp(cv, s);
    if (lb == 'HR') return _hr(cv, s);
    if (lb == 'BT') return _bt(cv, s);
    // แถบช่วงค่า (ภาพอ้างอิงผู้ใช้ 2026-12-09): รางเทา · ช่วงปกติลายเส้นเฉียง
    // ขีดตั้งสีที่ค่าปัจจุบัน (แดง = นอกช่วง กรมท่า = ปกติ) · ตัวเลขขอบช่วงปกติใต้แถบ
    final span = hi - lo;
    var a = lo - span * 0.9, b = hi + span * 0.9;
    if (v < a) a = v - span * 0.2;
    if (v > b) b = v + span * 0.2;
    double x(double t) => s.width * ((t - a) / (b - a)).clamp(0.0, 1.0);
    const h = 8.0;
    final y = s.height / 2 - h / 2 - 6.0;
    final track =
        RRect.fromLTRBR(0, y, s.width, y + h, const Radius.circular(h));
    cv.drawRRect(track, Paint()..color = _track);
    // ช่วงปกติ: พื้นเทาเข้มขึ้น + เส้นเฉียง
    final band = Rect.fromLTRB(x(lo), y, x(hi), y + h);
    cv.save();
    cv.clipRRect(track);
    cv.drawRect(band, Paint()..color = const Color(0xFFC3CAD6));
    cv.clipRect(band);
    final hatch = Paint()
      ..color = const Color(0xFF8E98A8)
      ..strokeWidth = 1.2;
    for (var hx = band.left - h; hx < band.right + h; hx += 4.0) {
      cv.drawLine(Offset(hx, y + h), Offset(hx + h, y), hatch);
    }
    cv.restore();
    // ขีดค่าปัจจุบัน
    final px = x(v).clamp(3.0, s.width - 3.0);
    cv.drawRRect(
        RRect.fromLTRBR(px - 3.0, y - 4.0, px + 3.0, y + h + 4.0,
            const Radius.circular(3.0)),
        Paint()..color = Colors.white);
    cv.drawRRect(
        RRect.fromLTRBR(px - 2.0, y - 3.0, px + 2.0, y + h + 3.0,
            const Radius.circular(2.0)),
        Paint()..color = ink);
    // ตัวเลขขอบช่วงปกติ
    String f(double t) =>
        t == t.roundToDouble() ? t.toInt().toString() : t.toStringAsFixed(1);
    for (final t in [lo, hi]) {
      final tp = TextPainter(
        text: TextSpan(
            text: f(t),
            style: const TextStyle(
                fontFamily: 'GoogleSans',
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF80868B))),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
          cv,
          Offset((x(t) - tp.width / 2).clamp(0.0, s.width - tp.width),
              y + h + 6.0));
    }
  }

  // ความดัน (ผู้ใช้ 2026-12-09 "เอาเหมือนเดิม"): แถบแบ่งช่วง ต่ำ | ปกติ | สูง + หมุดสามเหลี่ยมชี้ค่า
  // ช่วงตามเกณฑ์ _ovVitalRanges (90–140) · แดงอ่อน = นอกช่วง กรมท่าอ่อน = ปกติ
  /// ความดัน 5 ระดับตามภาพอ้างอิงผู้ใช้ 2026-12-09 (แถบสี + เงาสีจางใต้แถบ + สามเหลี่ยมชี้)
  /// เกณฑ์ AHA/ACC 2017: ต่ำ <90/<60 · ปกติ <120 และ <80 · สูงขึ้น 120–129 และ <80
  /// ระดับ 1 = 130–139 หรือ 80–89 · ระดับ 2 = ≥140 หรือ ≥90
  void _bp(Canvas cv, Size s) {
    const segs = [
      (60.0, 90.0, Color(0xFF6A9BF4)), // ต่ำ
      (90.0, 120.0, Color(0xFF6DBE6F)), // ปกติ
      (120.0, 130.0, Color(0xFFF2C744)), // สูงขึ้น
      (130.0, 140.0, Color(0xFFEE8A3A)), // ระดับ 1
      (140.0, 180.0, Color(0xFFD9534F)), // ระดับ 2
    ];
    int sCat(double x) => x < 90
        ? 0
        : x < 120
            ? 1
            : x < 130
                ? 2
                : x < 140
                    ? 3
                    : 4;
    final d = dbp;
    final dCat = d == null
        ? 0
        : d >= 90
            ? 4
            : d >= 80
                ? 3
                : 0;
    final sc = sCat(v);
    // ตัวบนต่ำ = ต่ำ · ไม่งั้นเอาระดับที่สูงกว่าระหว่างตัวบน/ตัวล่าง
    final cat = sc == 0 ? 0 : math.max(sc, dCat);
    _segBar(cv, s, segs, cat, cat == sc ? v : null);
  }

  /// ชีพจรแบบเดียวกับแถบความดัน (ผู้ใช้ 2026-12-09): ช้า <60 · ปกติ 60–100 · เร็ว >100
  /// (เกณฑ์เดียวกับ _ovVitalRanges)
  void _hr(Canvas cv, Size s) {
    const segs = [
      (30.0, 60.0, Color(0xFF6A9BF4)), // ช้า
      (60.0, 100.0, Color(0xFF6DBE6F)), // ปกติ
      (100.0, 180.0, Color(0xFFD9534F)), // เร็ว
    ];
    final cat = v < 60
        ? 0
        : v <= 100
            ? 1
            : 2;
    _segBar(cv, s, segs, cat, v);
  }

  /// อุณหภูมิแบบเดียวกับแถบความดัน (ผู้ใช้ 2026-12-09)
  /// ต่ำ <36 · ปกติ 36–37.5 (เกณฑ์ _ovVitalRanges) · ไข้ต่ำ 37.6–38.4 · ไข้ปานกลาง 38.5–39.4 · ไข้สูง ≥39.5
  void _bt(Canvas cv, Size s) {
    const segs = [
      (34.0, 36.0, Color(0xFF6A9BF4)), // ต่ำ
      (36.0, 37.5, Color(0xFF6DBE6F)), // ปกติ
      (37.5, 38.5, Color(0xFFF2C744)), // ไข้ต่ำ
      (38.5, 39.5, Color(0xFFEE8A3A)), // ไข้ปานกลาง
      (39.5, 41.0, Color(0xFFD9534F)), // ไข้สูง
    ];
    final cat = v < 36
        ? 0
        : v <= 37.5
            ? 1
            : v < 38.5
                ? 2
                : v < 39.5
                    ? 3
                    : 4;
    _segBar(cv, s, segs, cat, v);
  }

  /// แถบหลายระดับ: ช่องสีเท่ากัน + เงาสีจางใต้ช่อง + สามเหลี่ยมเทาชี้ระดับ
  /// x = ค่าที่ใช้วางในช่อง (null = กลางช่อง)
  void _segBar(Canvas cv, Size s, List<(double, double, Color)> segs, int cat,
      double? x) {
    const h = 10.0, gap = 3.0, fade = 22.0;
    final segW = (s.width - gap * (segs.length - 1)) / segs.length;
    final y = s.height / 2 - (h + fade) / 2 + 6.0;
    for (final (i, (_, _, col)) in segs.indexed) {
      final x0 = i * (segW + gap);
      final first = i == 0, last = i == segs.length - 1;
      // เงาสีจางใต้แถบ
      final fr = Rect.fromLTWH(x0, y + h / 2, segW, h / 2 + fade);
      cv.drawRect(
          fr,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [col.withValues(alpha: 0.28), col.withValues(alpha: 0.0)],
            ).createShader(fr));
      cv.drawRRect(
          RRect.fromLTRBAndCorners(x0, y, x0 + segW, y + h,
              topLeft: Radius.circular(first ? h / 2 : 2),
              bottomLeft: Radius.circular(first ? h / 2 : 2),
              topRight: Radius.circular(last ? h / 2 : 2),
              bottomRight: Radius.circular(last ? h / 2 : 2)),
          Paint()..color = col);
    }
    final (a, b, _) = segs[cat];
    final f = x == null ? 0.5 : ((x - a) / (b - a)).clamp(0.08, 0.92);
    final mx = cat * (segW + gap) + segW * f;
    final tri = Path()
      ..moveTo(mx - 7.0, y - 6.0)
      ..lineTo(mx + 7.0, y - 6.0)
      ..lineTo(mx, y + 3.0)
      ..close();
    cv.drawPath(
        tri,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeJoin = StrokeJoin.round);
    cv.drawPath(tri, Paint()..color = const Color(0xFF80868B));
  }

  @override
  bool shouldRepaint(_PtVsViz o) =>
      o.v != v || o.ink != ink || o.lb != lb || o.dbp != dbp;
}

/// SpO₂ = ลูกแก้วมีของเหลว (Figma 1585:47 เฉพาะลูกบอล) · ค่าตัวขาวในของเหลว
/// motion: เข้าฉากของเหลวเติมขึ้นจากก้น · จากนั้นผิวน้ำเป็นคลื่นช้า ๆ วนไป
class _PtSpo2Ball extends StatefulWidget {
  const _PtSpo2Ball({required this.v, required this.ink});
  final double v;
  final Color ink;

  @override
  State<_PtSpo2Ball> createState() => _PtSpo2BallState();
}

class _PtSpo2BallState extends State<_PtSpo2Ball>
    with TickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..forward();
  late final AnimationController _wave = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3200))
    ..repeat();

  @override
  void dispose() {
    _rise.dispose();
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_rise, _wave]),
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _PtBallPainter(widget.v, widget.ink,
                rise: Curves.easeOutCubic.transform(_rise.value),
                phase: _wave.value),
          ),
        ),
      );
}

class _PtBallPainter extends CustomPainter {
  const _PtBallPainter(this.v, this.ink,
      {required this.rise, required this.phase});
  final double v, rise, phase;
  final Color ink;

  @override
  void paint(Canvas cv, Size s) {
    // เว้นรอบลูก 8 (เงาฐานไม่โดนตัด ไม่ชนหัวการ์ด) (ผู้ใช้ 2026-12-09 "ยังไม่เลิศ")
    // เว้นล่างให้เงาสะท้อนสี (ผู้ใช้ 2026-12-09 "เพิ่ม reflection เหมือน hr bp")
    const refl = 12.0;
    final rad = math.min(s.height - refl, s.width) / 2 - 2.0;
    final c0 = Offset(s.width / 2, (s.height - refl) / 2);
    final ball = Rect.fromCircle(center: c0, radius: rad);
    // เงาสะท้อนสีของเหลวใต้ลูก ไล่จางลง (แบบแถบ HR/BP)
    final rr = Rect.fromLTWH(c0.dx - rad * 0.75, ball.bottom - rad * 0.35,
        rad * 1.5, rad * 0.35 + refl);
    cv.drawOval(
        rr,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [ink.withValues(alpha: 0.4), ink.withValues(alpha: 0.0)],
          ).createShader(rr));
    // แก้วเรียบ สีเทาอ่อนเรียบ (ผู้ใช้ 2026-12-09 "cleaner")
    cv.drawCircle(c0, rad, Paint()..color = const Color(0xFFF1F3F7));
    // ระดับตามค่า (สเกล 70–100% → 15–85% ของลูก) × การเติมตอนเข้าฉาก
    final lvl = (0.15 + 0.70 * ((v - 70.0) / 30.0).clamp(0.0, 1.0)) * rise;
    final top = ball.bottom - ball.height * lvl;
    const amp = 2.0;
    cv.save();
    cv.clipPath(Path()..addOval(ball));
    Path wave(double ph, double a, double dy) {
      final p = Path()..moveTo(ball.left, top + dy);
      for (var x = ball.left; x <= ball.right; x += 1.0) {
        p.lineTo(
            x,
            top +
                dy +
                a *
                    math.sin(
                        ((x - ball.left) / ball.width + ph) * 2 * math.pi));
      }
      return p
        ..lineTo(ball.right, ball.bottom)
        ..lineTo(ball.left, ball.bottom)
        ..close();
    }

    // ผิวบนสว่าง (ชมพู) แถบบาง ๆ แล้วเนื้อน้ำทับ ห่างลงมา 5 (แบบแถบผิวน้ำใน Figma)
    final light = Color.lerp(ink, Colors.white, 0.35)!;
    cv.drawPath(wave(-phase + 0.25, amp, 0.0), Paint()..color = light);
    cv.drawPath(wave(phase, amp, 5.0), Paint()..color = ink);
    // ฟองอากาศลอยขึ้นในของเหลว (ผู้ใช้ 2026-12-09 "เพิ่มฟองน้ำ") วนตามรอบคลื่น
    // จางลงเมื่อใกล้ผิวน้ำ · ไม่ลอยพ้นผิว
    if (rise > 0.9) {
      const bubbles = [
        (0.32, 0.00, 1.6),
        (0.66, 0.50, 1.3),
      ];
      final liquidTop = top + 6.0;
      for (final (fx, off, r) in bubbles) {
        final t = (phase + off) % 1.0;
        final y = ball.bottom - 4.0 - (ball.bottom - 4.0 - liquidTop) * t;
        final x = ball.left +
            ball.width * fx +
            2.0 * math.sin((t + off) * 2 * math.pi * 2);
        final a = (t < 0.15 ? t / 0.15 : (t > 0.8 ? (1 - t) / 0.2 : 1.0))
            .clamp(0.0, 1.0);
        cv.drawCircle(
            Offset(x, y),
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0
              ..color = Colors.white.withValues(alpha: 0.55 * a));
      }
    }
    cv.restore();
    // ขอบแก้วบาง
    cv.drawCircle(
        c0,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = const Color(0xFFD6DBE5));
    // แสงสะท้อนโค้งเดียวซ้ายบน
    cv.drawArc(
        ball.deflate(rad * 0.14),
        math.pi * 1.1,
        math.pi * 0.22,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = rad * 0.08
          ..color = Colors.white.withValues(alpha: 0.7));
    // ค่าตัวขาวในของเหลว (ผู้ใช้ 2026-12-09 "เอาค่าไปใส่ในน้ำแดง")
    final tp = TextPainter(
      text: TextSpan(children: [
        TextSpan(
            text: v == v.roundToDouble()
                ? v.toInt().toString()
                : v.toStringAsFixed(1),
            style: TextStyle(
                fontFamily: 'GoogleSans',
                fontSize: rad * 0.58,
                height: 1.0,
                fontWeight: FontWeight.w500,
                color: Colors.white)),
        TextSpan(
            text: '%',
            style: TextStyle(
                fontFamily: 'GoogleSans',
                fontSize: rad * 0.32,
                height: 1.0,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.9))),
      ]),
      textDirection: TextDirection.ltr,
    )..layout();
    final ty =
        math.max(top + 5.0, (top + ball.bottom) / 2 - tp.height / 2 - 2.0);
    if (rise > 0.6) {
      tp.paint(cv, Offset(c0.dx - tp.width / 2, ty));
    }
  }

  @override
  bool shouldRepaint(_PtBallPainter o) =>
      o.phase != phase || o.rise != rise || o.v != v || o.ink != ink;
}

/// RR = ปอดหายใจเข้าออกตามอัตราจริง + วงคลื่นแผ่ออกรอบปอด (ภาพอ้างอิงผู้ใช้ 2026-12-09)
/// ภาพปอดชุดเดียวกับไทล์สัญญาณชีพ (er_vs_ic[r]_rr) · 1 รอบ = 60/RR วินาที
class _PtLungs extends StatefulWidget {
  const _PtLungs({required this.rr, required this.bad, required this.ink});
  final double rr;
  final bool bad;
  final Color ink;

  @override
  State<_PtLungs> createState() => _PtLungsState();
}

class _PtLungsState extends State<_PtLungs>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      // 1 รอบ controller = 3 ลมหายใจ (60/RR วินาทีต่อครั้ง) · echo 1 วงต่อการหายใจ 1 ครั้ง
      duration: Duration(
          milliseconds: (3 * 60000 / widget.rr.clamp(4.0, 60.0)).round()))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _PtLungsPainter(_c.value, widget.ink),
          ),
        ),
      );
}

/// ปอดจาก Figma 1586:160 (path เวกเตอร์ต้นฉบับ กรอบ 512) (ผู้ใช้ 2026-12-09)
/// (d, เป็นหลอดลม?) · กลีบปอดพองเข้าออกตามจังหวะหายใจ หลอดลมนิ่ง
/// สี: ผิดปกติ = ชมพู/แดงตามแบบ · ปกติ = โทนกรมท่าอ่อน (กฎสีแดงเฉพาะค่าผิดปกติ)
const List<(String, bool)> _ptLungPaths = [
  (
    'M228.971 205.092C233.943 197.71 233.146 154.923 233.151 144.377L233.168 80.5283L233.107 64.5372C233.089 60.8655 232.768 56.713 233.488 53.1088C234.19 49.591 236.456 45.9555 239.494 44.0258C241.213 42.934 243.12 42.2383 245.122 41.8873C248.938 41.2183 264.262 41.1695 267.995 42.018C273.055 43.168 277.037 46.6243 278.707 51.5815C280.27 56.2238 279.452 74.4938 279.422 80.1653L278.922 149.665C278.932 163.386 278.903 177.398 279.89 191.087C280.065 193.522 281.743 203.124 282.825 204.843L283.237 204.798C282.855 200.261 283.225 194.633 283.56 189.996C284.797 172.871 288.913 154.541 299.835 140.881C305.955 133.227 315.217 128.272 325.035 127.564C341.43 126.382 359.265 136.726 371.39 147.034C373.13 148.514 375.495 150.336 377.085 151.839C405.705 178.901 429.172 212.885 446.705 248.069C448.452 251.575 450.132 254.635 451.767 258.212C462.13 280.875 469.415 303.275 475.733 327.293C479.028 339.68 481.657 352.235 483.615 364.902C484.572 370.74 485.577 376.792 486.087 382.677C488.825 414.155 487.957 470.768 445.955 474.67C429.375 476.21 409.72 467.465 394.545 461.42C387.183 458.493 379.725 455.81 372.187 453.372C365.108 451.182 357.95 449.255 350.73 447.592C343.228 445.87 336.367 444.675 329.15 441.818C322.617 439.238 316.583 435.538 311.32 430.885C288.337 410.88 280.667 370.65 278.77 341.767C277.23 318.312 278.282 293.315 280.163 269.902C280.395 267.015 280.905 257.85 281.73 255.607C280.068 253.622 274.628 249.474 272.435 247.359C266.312 241.45 261.19 235.782 255.9 229.128C250.43 236.36 244.302 243.068 237.592 249.166C236.106 250.54 230.868 254.428 230.426 255.765C231.088 258.75 231.04 262.312 231.286 265.395C233.089 285.38 234.127 305.703 233.682 325.755C233.341 341.168 231.922 356.288 228.995 371.32C223.921 398.522 211.265 430.21 183.456 441.145C168.818 446.9 151.117 447.655 135.6 452.605C113.724 459.583 95.7838 473.45 72.3895 474.915C36.834 477.143 25.8805 441.473 24.2999 412.573C23.2002 392.415 25.7733 372.973 29.3635 353.15C41.6195 282.892 73.545 217.553 121.436 164.708C136.214 148.649 159.977 128.167 182.822 127.325C192.413 126.948 201.749 130.464 208.708 137.074C226.378 153.785 228.422 182.418 228.971 205.092Z',
    false
  ),
  (
    'M230.426 255.765C231.088 258.75 231.04 262.312 231.286 265.395C233.089 285.38 234.127 305.702 233.682 325.755C233.341 341.168 231.922 356.288 228.995 371.32C223.921 398.523 211.265 430.21 183.456 441.145C168.818 446.9 151.117 447.655 135.6 452.605C113.724 459.583 95.7838 473.45 72.3895 474.915C36.834 477.143 25.8805 441.473 24.2999 412.573C23.2002 392.415 25.7733 372.972 29.3635 353.15C41.6195 282.892 73.545 217.553 121.436 164.708C136.214 148.649 159.977 128.167 182.822 127.325C192.413 126.947 201.749 130.464 208.708 137.074C226.378 153.785 228.422 182.418 228.971 205.092C228.487 207.757 227.059 210.664 225.902 213.078C219.352 226.756 208.195 237.021 196.765 246.625C192.585 250.077 188.486 253.645 184.061 256.795C167.961 268.28 146.593 267.468 127.99 264.233C119.966 262.988 106.262 258.062 103.64 269.685C102.574 274.41 105.158 279.26 109.727 280.932C113.553 282.33 116.42 283.12 120.451 283.693C132.688 285.43 145.125 285.088 157.456 284.978C153.405 292.988 149.534 300.742 144.531 308.242C131.406 327.925 106.203 326.722 89.0032 340.767C83.4072 345.06 75.7042 352.38 80.4115 360.003C83.5222 365.038 89.519 366.295 94.3617 363.05C97.338 361.055 100.285 358.463 103.15 356.285C105.786 354.288 108.522 352.425 111.347 350.707C121.329 344.752 129.522 343.612 139.507 339.142C140.317 352.64 140.257 366.953 135.083 379.665C133.258 384.15 129.768 388.503 128.984 393.25C128.518 396.065 130.227 399.497 132.306 401.337C134.208 403.022 136.865 404.11 139.458 403.87C143.148 403.53 145.812 401.492 148.059 398.717C150.456 395.758 152.047 392.723 153.781 389.413C160.995 375.658 158.555 361.61 158.982 346.717C159.29 336.035 161.279 324.535 166.48 315.003C174.418 300.45 187.331 288.52 200.107 278.228C206.995 272.68 214.328 267.505 221.42 262.207C222.62 261.312 229.532 255.985 230.211 255.643L230.426 255.765Z',
    false
  ),
  (
    'M228.971 205.092C233.943 197.71 233.146 154.923 233.151 144.377L233.168 80.5283L233.107 64.5372C233.089 60.8655 232.769 56.713 233.488 53.1088C234.19 49.591 236.456 45.9555 239.494 44.0258C241.213 42.934 243.12 42.2383 245.122 41.8873C248.938 41.2183 264.263 41.1695 267.995 42.018C273.055 43.168 277.037 46.6243 278.707 51.5815C280.27 56.2238 279.452 74.4938 279.422 80.1653L278.922 149.665C278.932 163.386 278.903 177.398 279.89 191.087C280.065 193.522 281.743 203.124 282.825 204.843L283.237 204.798C282.728 207.774 287.573 216.256 289.155 218.944C296.085 230.702 306.608 239.766 316.933 248.434C321.998 252.688 326.978 257.032 332.793 260.177C337.93 262.93 343.49 264.805 349.245 265.725C360.78 267.688 372.458 266.74 383.915 264.753C389.073 263.857 394.252 262.26 399.515 262.515C405.31 262.798 409.085 268.033 408.233 273.655C407.858 276.272 406.415 278.618 404.25 280.133C395.168 286.575 365.467 285.285 354.233 285.2C362.448 301.438 368.747 316.925 386.88 324.54C401.925 330.86 418.32 334.735 429.385 347.75C434.425 353.68 433.75 360.705 426.532 364.543C420.407 367.798 412.478 360.042 408.127 356.71C397.265 347.67 384.805 344.675 371.86 339.413C371.112 351.925 370.945 366.062 375.453 378.055C377.315 383.185 381.192 387.852 382.245 393.21C382.662 396.055 381.22 399.933 378.922 401.7C372.315 406.778 366.827 403.78 362.555 398.223C352.307 384.883 351.458 372.16 352.445 356.17C353.62 337.173 349.61 317.7 336.782 303.095C320.26 282.355 301.183 271.712 281.73 255.607C280.068 253.622 274.628 249.474 272.435 247.359C266.313 241.45 261.19 235.782 255.9 229.128C250.43 236.36 244.302 243.068 237.592 249.166C236.106 250.54 230.868 254.428 230.426 255.765L230.211 255.643C229.532 255.985 222.62 261.312 221.42 262.207C214.328 267.505 206.994 272.68 200.107 278.228C187.331 288.52 174.418 300.45 166.48 315.003C161.279 324.535 159.289 336.035 158.982 346.717C158.555 361.61 160.995 375.658 153.781 389.413C152.047 392.723 150.456 395.758 148.059 398.717C145.812 401.492 143.148 403.53 139.458 403.87C136.865 404.11 134.209 403.022 132.306 401.337C130.227 399.497 128.518 396.065 128.984 393.25C129.769 388.503 133.258 384.15 135.083 379.665C140.257 366.953 140.317 352.64 139.507 339.142C129.522 343.612 121.329 344.753 111.347 350.707C108.522 352.425 105.786 354.288 103.15 356.285C100.285 358.462 97.338 361.055 94.3617 363.05C89.519 366.295 83.5223 365.038 80.4115 360.003C75.7043 352.38 83.4073 345.06 89.0033 340.767C106.203 326.722 131.406 327.925 144.531 308.242C149.534 300.742 153.405 292.988 157.456 284.978C145.125 285.088 132.688 285.43 120.452 283.693C116.42 283.12 113.553 282.33 109.727 280.932C105.158 279.26 102.574 274.41 103.64 269.685C106.262 258.062 119.966 262.988 127.99 264.233C146.594 267.468 167.961 268.28 184.061 256.795C188.485 253.645 192.585 250.077 196.765 246.625C208.194 237.021 219.352 226.757 225.903 213.078C227.059 210.664 228.487 207.757 228.971 205.092Z',
    true
  ),
];

class _PtLungsPainter extends CustomPainter {
  const _PtLungsPainter(this.t, this.ink);
  final double t;
  final Color ink;

  static final List<(Path, bool)> _paths = [
    for (final (d, bronchi) in _ptLungPaths) (_SolarPainter._parse(d), bronchi)
  ];

  @override
  void paint(Canvas cv, Size s) {
    final bad = ink == _red;
    // โทนสีเรียบ: กลีบ + หลอดลมเข้มกว่า
    final hiC = bad ? const Color(0xFFFFB3C1) : const Color(0xFF9CC0FF);
    final midC = bad ? const Color(0xFFFA6D88) : const Color(0xFF3D7BFF);
    final tube = bad ? const Color(0xFFCD3756) : const Color(0xFF2448B8);
    // จังหวะหายใจ = 3 รอบต่อรอบ controller · echo ปล่อยตอนเริ่มหายใจเข้าแต่ละครั้ง
    // อยู่ได้ 3 ลมหายใจ → RR สูง วงถี่และเร็วกว่า (ผู้ใช้ 2026-12-09 "echo ตามค่า")
    final breath = 0.5 - 0.5 * math.cos(2 * math.pi * ((t * 3) % 1.0));
    final k = math.min(s.width, s.height) / 512.0;
    cv.save();
    cv.translate((s.width - 512.0 * k) / 2, (s.height - 512.0 * k) / 2);
    cv.scale(k);
    const mid = Offset(256.0, 280.0);
    final lobes = [
      for (final (p, bronchi) in _paths)
        if (!bronchi) p
    ];
    // echo = เส้นบางรูปทรงปอดแผ่ออก 1 วงต่อการหายใจ (ผู้ใช้ 2026-12-09 "cleaner")
    for (var i = 0; i < 3; i++) {
      final e = (t + i / 3) % 1.0;
      // วงห่างกันมากขึ้นแบบหัวใจ (ผู้ใช้ 2026-12-09 "ปอดด้วย")
      final sc = 1.04 + 1.0 * e;
      cv.save();
      cv.translate(mid.dx, mid.dy);
      cv.scale(sc);
      cv.translate(-mid.dx, -mid.dy);
      for (final p in lobes) {
        cv.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5.0 / sc
              ..color = midC.withValues(alpha: 0.35 * (1 - e)));
      }
      cv.restore();
    }
    final sc = 0.9 + 0.08 * breath;
    // เนื้อกลีบสีเรียบ ไล่อ่อนบนลงเข้มล่างเล็กน้อย
    for (final p in lobes) {
      final r = p.getBounds();
      final c = r.center;
      cv.save();
      cv.translate(c.dx, c.dy);
      cv.scale(sc);
      cv.translate(-c.dx, -c.dy);
      cv.drawPath(
          p,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(hiC, midC, 0.45)!, midC],
            ).createShader(r));
      cv.restore();
    }
    for (final (p, bronchi) in _paths) {
      if (bronchi) cv.drawPath(p, Paint()..color = tube);
    }
    cv.restore();
  }

  @override
  bool shouldRepaint(_PtLungsPainter o) => o.t != t || o.ink != ink;
}

/// มือถือ: HPI ยาวกางอยู่ไหม (ต่อ HN)
final ValueNotifier<String?> _ptHpiOpen = ValueNotifier(null);

/// อาการสำคัญ + HPI บนมือถือ (ผู้ใช้ 2026-12-09 "เหมาะกับ mobile focus on readability usability")
/// ข้อมูลชุดเดียวกับ _clyCc ของแท็บเล็ต แต่จัดแบบอ่านง่าย: ตัว 16 ระยะบรรทัดกว้าง
/// ตัวเลือกที่มาเป็นชิปเลื่อนแนวนอน (ไม่ตัดชื่อ/เวลา) · ปุ่มคัดลอกไอคอนมุมขวาบน
/// ที่มาของข้อความเต็มบรรทัด ไม่ตัด · HPI ยาว = เห็นต้นเรื่อง + "อ่านทั้งหมด"
extension _TabsPortraitHistoryPart on _ErFlowHomeWidgetState {
  Widget _ptHistory({bool full = false}) {
    final c = _case;
    // ---------- อาการสำคัญ
    final recs = erCcRecords(c);
    final multi = recs.length > 1;
    final aiRes = multi && ErAi.can(ErAiPart.draft) ? _ccAi[c.hn] : null;
    if (multi &&
        ErAi.can(ErAiPart.draft) &&
        aiRes == null &&
        !_ccAiBusy.contains(c.hn) &&
        !_ccAiErr.containsKey(c.hn)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ccAiRun(c.hn, recs));
    }
    final latest = recs.isEmpty ? null : recs.last;
    final lead = aiRes != null
        ? aiRes.sum
            .map((sg) => sg.text.trim())
            .where((t) => t.isNotEmpty)
            .join(' ')
        : (latest?.text ?? c.cc);
    final pick =
        _ccPick != null && _ccPick!.$1 == c.hn && _ccPick!.$2 < recs.length
            ? _ccPick!.$2
            : null;
    final pr = pick == null ? null : recs[pick];
    final ccText = (pr?.text ?? lead).trim();
    final ccSrc = pr != null
        ? 'บันทึกโดย ${pr.who} ${pr.role} เวลา ${_clock(pr.time)}'
        : !multi
            ? (latest == null
                ? 'จากจุดคัดกรอง'
                : 'บันทึกโดย ${latest.who} ${latest.role} เวลา ${_clock(latest.time)}')
            : aiRes != null
                ? 'สรุปโดย AI จาก ${recs.length} ช่วงเวลา ตรวจทานก่อนใช้'
                : _ccAiBusy.contains(c.hn)
                    ? 'AI กำลังสรุปอาการจากทุกช่วงเวลา'
                    : 'บันทึกล่าสุด เวลา ${_clock(latest!.time)}';

    // ---------- HPI (ข้อมูลชุดเดียวกับการ์ด HPI แท็บเล็ต)
    final tri = erTableFor(c.hn, ErTab.triage).rows;
    String cell(String k) =>
        tri.where((r) => r[1] == k).map((r) => r[2]).firstOrNull ?? '-';
    final info = {
      for (final r in erTablesFor(c.hn, ErTab.overview).first.rows) r[0]: r[1]
    };
    final log = <(String, String, String)>[
      if (c.hpi.trim().isNotEmpty)
        (cell('เวลาที่เข้าห้องฉุกเฉิน'), info['แพทย์เจ้าของไข้'] ?? '-', c.hpi),
      for (final e in erHpiExtra(c)) (e.time, e.who, e.text),
      ...?_hpiLog[c.hn],
    ];
    final byWho = <String, (String, String, String)>{};
    for (final e in log.reversed) {
      byWho.putIfAbsent(e.$2, () => e);
    }
    final whos = byWho.keys.toList();
    final hMulti = whos.length > 1;
    final sel =
        _hpiWho != null && _hpiWho!.$1 == c.hn && byWho.containsKey(_hpiWho!.$2)
            ? _hpiWho!.$2
            : (hMulti || whos.isEmpty ? null : whos.first);
    final cur = sel == null ? null : byWho[sel]!;
    final aiSum = hMulti && ErAi.can(ErAiPart.draft) ? _hpiSum[c.hn] : null;
    if (hMulti &&
        ErAi.can(ErAiPart.draft) &&
        aiSum == null &&
        !_hpiSumBusy.contains(c.hn) &&
        !_hpiSumErr.contains(c.hn)) {
      final rs = [
        for (final e in log) (who: e.$2, time: e.$1, text: _richPlain(e.$3))
      ];
      WidgetsBinding.instance.addPostFrameCallback((_) => _hpiSumRun(c.hn, rs));
    }
    final hLatest = whos.isEmpty ? null : byWho[whos.first]!;
    final hpiText = (cur != null
            ? _richPlain(cur.$3)
            : (aiSum ?? (hLatest == null ? '' : _richPlain(hLatest.$3))))
        .trim();
    String hm(String time) {
      final m = RegExp(r'^\d{1,2}:\d{2}').firstMatch(time);
      return m == null ? time : _clock(m.group(0)!);
    }

    final hpiSrc = cur != null
        ? 'บันทึกโดย ${cur.$2} เวลา ${hm(cur.$1)}'
        : hMulti
            ? (aiSum != null
                ? 'สรุปโดย AI จากแพทย์ ${whos.length} คน ตรวจทานก่อนใช้'
                : _hpiSumBusy.contains(c.hn)
                    ? 'AI กำลังสรุป HPI จากแพทย์ทุกคน'
                    // ปิด AI หรือสรุปไม่สำเร็จ = บันทึกล่าสุด (เดิมค้างคำว่ากำลังสรุป)
                    : hLatest == null
                        ? ''
                        : 'บันทึกล่าสุด เวลา ${hm(hLatest.$1)}')
            : '';

    // ---------- ชิ้นส่วนร่วม
    // ชิปเลือกที่มา: เลื่อนแนวนอน สูง 36 ชื่อ/เวลาเต็ม ไม่ถูกตัด
    // ชิปเบาลง (ผู้ใช้ 2026-12-09 "ทำไงให้เลิศ"): เลือก = พื้นฟ้าอ่อนตัวกรมท่า ไม่ทึบ · สูง 30
    // ขอบขวาจาง = บอกว่าเลื่อนต่อได้ ไม่ตัดแข็ง
    Widget chips(List<(String, bool, VoidCallback)> xs) => SizedBox(
          height: 30.0,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              colors: [Colors.black, Colors.black, Colors.transparent],
              stops: [0.0, 0.86, 1.0],
            ).createShader(r),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.hardEdge,
              itemCount: xs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8.0),
              itemBuilder: (_, i) {
                final (label, on, tap) = xs[i];
                return _Press(
                  radius: 100.0,
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      tap();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: on ? const Color(0xFFE2EAF8) : _ptWhite,
                        borderRadius: BorderRadius.circular(100.0),
                        border: Border.all(
                            color: on
                                ? const Color(0xFFE2EAF8)
                                : const Color(0xFFDADCE0),
                            width: 0.5),
                      ),
                      child: Text(label,
                          style: _t(13.0,
                              color: on ? _blue : _ink2,
                              weight: FontWeight.w500)),
                    ),
                  ),
                );
              },
            ),
          ),
        );

    Widget source(String s, {bool ai = false}) => s.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 12.0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: ai
                    ? const Icon(Icons.auto_awesome_rounded,
                        size: 14.0, color: _ink3)
                    : const _SolarIcon('sol-info',
                        size: 14.0, stroke: 1.2, color: _ink3),
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(s,
                    style: _t(12.5,
                        color: _ink3, weight: FontWeight.w500, height: 1.4)),
              ),
            ]),
          );

    // ตัวเนื้อหา 14.5 สีตัวหลัก _ink (ผู้ใช้ 2026-12-09 "too big too bold", "primary text color")
    // ผู้ใช้ 2026-12-09 "lighter": ยกเว้นกฎ w500 เฉพาะเนื้อหาอ่านยาว CC/HPI = w400
    final body = _t(14.5, color: _ink, height: 1.6)
        .copyWith(fontWeight: FontWeight.w400);

    // เต็มกว้างจอ ไม่มีมุมมน/ขอบข้าง (ผู้ใช้ 2026-12-09 "การ์ดไม่ต้องมี margin") · เส้นบาง บน/ล่าง
    // เนื้อหาแท็บในแฟ้ม (ตัวแฟ้มให้พื้น/ขอบ/ระยะเอง)
    Widget card(List<Widget> kids) =>
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids);

    void ccChoose(int? i) =>
        setState(() => _ccPick = i == null ? null : (c.hn, i));
    void hpiChoose(String? w) =>
        setState(() => _hpiWho = w == null ? null : (c.hn, w));

    // หัวข้ออยู่นอกการ์ด (ผู้ใช้ 2026-12-09 "title นอกการ์ด") · ในการ์ด = ชิปที่มา + เนื้อหา
    final cc = card([
      if (multi) ...[
        chips([
          ('สรุปทุกช่วง', pick == null, () => ccChoose(null)),
          // ใหม่ → เก่า
          for (var i = recs.length - 1; i >= 0; i--)
            (_clock(recs[i].time), pick == i, () => ccChoose(i)),
        ]),
        const SizedBox(height: 14.0),
      ],
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        layoutBuilder: (cur, prev) => Stack(
            alignment: Alignment.topLeft,
            children: [...prev, if (cur != null) cur]),
        // ประโยคแรก (อาการหลัก/กลไก) = บรรทัดนำตัวเข้ม · ที่เหลือ = รายละเอียด
        child: Builder(
            key: ValueKey('ptcc-$pick'),
            builder: (context) {
              if (ccText.isEmpty) return Text('—', style: body);
              final cut = ccText.indexOf(' ');
              final lead = cut < 0 ? ccText : ccText.substring(0, cut);
              final rest = cut < 0 ? '' : ccText.substring(cut + 1).trim();
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lead,
                        style: _t(16.0,
                            color: _inkTitle,
                            weight: FontWeight.w500,
                            height: 1.45)),
                    if (rest.isNotEmpty) ...[
                      const SizedBox(height: 4.0),
                      Text(rest, style: body),
                    ],
                  ]);
            }),
      ),
      // ที่มาในการ์ดเฉพาะตอนเลือกรอบที่บันทึก · สรุป AI ย้ายเป็นป้ายข้างหัวข้อ
      if (!(multi && pr == null)) source(ccSrc),
    ]);

    // HPI: แบ่งย่อหน้าตามบรรทัด เว้นระหว่างย่อหน้า · ยาวเกิน 8 บรรทัด = ย่อไว้
    final paras = [
      for (final s in hpiText.split('\n'))
        if (s.trim().isNotEmpty) s.trim()
    ];
    final hpi = card([
      if (hMulti) ...[
        chips([
          ('สรุปทุกคน', sel == null, () => hpiChoose(null)),
          for (final w in whos) (w, sel == w, () => hpiChoose(w)),
        ]),
        const SizedBox(height: 14.0),
      ],
      LayoutBuilder(builder: (context, box) {
        final all = paras.isEmpty ? '—' : paras.join('\n');
        final tp = TextPainter(
          text: TextSpan(text: all, style: body),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 8,
        )..layout(maxWidth: box.maxWidth);
        // หน้าของตัวเอง: อ่านเต็ม ไม่ย่อ (ผู้ใช้ 2026-12-09 แยกหน้า)
        final long = !full && tp.didExceedMaxLines;
        tp.dispose();
        final key = '${c.hn}|${sel ?? ''}';
        return ValueListenableBuilder<String?>(
          valueListenable: _ptHpiOpen,
          builder: (context, open, _) {
            final full = !long || open == key;
            final text =
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final (i, p) in paras.indexed) ...[
                if (i > 0) const SizedBox(height: 10.0),
                Text(p, style: body),
              ],
              if (paras.isEmpty) Text('—', style: body),
            ]);
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: full
                        ? text
                        : SizedBox(
                            // 6 บรรทัดแรก + ขอบล่างจางหาย (ต้นเรื่องอ่านได้ทันที)
                            height: 14.5 * 1.6 * 6,
                            child: ClipRect(
                              child: ShaderMask(
                                blendMode: BlendMode.dstIn,
                                shaderCallback: (r) => const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.white, Colors.transparent],
                                  stops: [0.6, 1.0],
                                ).createShader(r),
                                child: OverflowBox(
                                    alignment: Alignment.topLeft,
                                    maxHeight: double.infinity,
                                    child: text),
                              ),
                            ),
                          ),
                  ),
                  if (long) ...[
                    const SizedBox(height: 12.0),
                    // ปุ่มขอบเต็มกว้าง (แบบ "ดูรายการ") ไม่ใช่ลิงก์ข้อความ
                    _Press(
                      radius: 100.0,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _ptHpiOpen.value = full ? null : key;
                        },
                        child: Container(
                          height: 44.0,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _ptWhite,
                            borderRadius: BorderRadius.circular(100.0),
                            border: Border.all(
                                color: const Color(0xFFDADCE0), width: 0.5),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(full ? 'ย่อ' : 'อ่านทั้งหมด',
                                style: _t(14.0,
                                    color: _blue, weight: FontWeight.w500)),
                            const SizedBox(width: 4.0),
                            Icon(
                                full
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                size: 20.0,
                                color: _blue),
                          ]),
                        ),
                      ),
                    ),
                  ],
                ]);
          },
        );
      }),
      if (!(hMulti && cur == null)) source(hpiSrc),
    ]);

    // อาการสำคัญ + HPI รวมเป็นแฟ้มแท็บเดียว (ผู้ใช้ 2026-12-09 "รวบเป็น Folder Card")
    // แฟ้มชุดเดียวกับแฟ้มคำสั่งแพทย์ (_soDeckFolder) · ป้าย AI บนสุดของเนื้อหา · คัดลอก = ปุ่มท้ายแถวแท็บ
    // ป้าย "✦ สรุปโดย AI" · แตะ = ที่มาเต็ม (ตรวจทานก่อนใช้)
    Widget aiBadge(String src) => Tooltip(
          message: src,
          triggerMode: TooltipTriggerMode.tap,
          showDuration: const Duration(seconds: 4),
          // แบบปุ่ม AI ของแอป (ขอบไล่สี ฟ้า → ม่วง → ชมพู · พื้นขาว · ✦ ไล่สี) ผู้ใช้ 2026-12-09 "ไม่เลิศ"
          child: Container(
            padding: const EdgeInsets.all(1.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100.0),
              gradient: const LinearGradient(colors: [
                Color(0xFF4285F4),
                Color(0xFF9B72CB),
                Color(0xFFD96570)
              ]),
            ),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10.0, vertical: 3.0),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (r) => const LinearGradient(colors: [
                    Color(0xFF4285F4),
                    Color(0xFF9B72CB),
                    Color(0xFFD96570)
                  ]).createShader(r),
                  child: const Icon(Icons.auto_awesome_rounded,
                      size: 14.0, color: Colors.white),
                ),
                const SizedBox(width: 5.0),
                Text('สรุปโดย AI', style: _t(12.0, color: _ink2)),
              ]),
            ),
          ),
        );

    Widget withAi(String? ai, Widget body) => ai == null
        ? body
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(alignment: Alignment.centerLeft, child: aiBadge(ai)),
            const SizedBox(height: 10.0),
            body,
          ]);
    final ccAi = multi && pr == null && ccSrc.isNotEmpty ? ccSrc : null;
    final hpiAi = hMulti && cur == null && hpiSrc.isNotEmpty ? hpiSrc : null;
    // หน้าของตัวเอง: แถบแท็บเส้นใต้ (ไม่ใช่แฟ้ม) + พื้นขาวยาวถึงล่างจอ (ผู้ใช้ 2026-12-09)
    if (full) {
      // ปุ่มคัดลอกบน hero เรียกตัวนี้ (คัดลอกแท็บที่เปิดอยู่)
      _ptHxCopy = () => _ptHxTab.value == 0
          ? _copyText('CC', ccText, notify: true)
          : _copyText('HPI', hpiText, notify: true);
      Widget secHead(String t, {String? ai}) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(children: [
              Text(t, style: _t(14.0, color: _ink2)),
              if (ai != null) ...[const SizedBox(width: 8.0), aiBadge(ai)],
            ]),
          );
      // บล็อกสรุป: พื้นฟ้าอ่อนมุมมน ตัวนำเข้ม + รายละเอียด
      Widget summary(String lead0, String rest0, {String? ai}) => Container(
            padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 12.0),
            // พื้นฟ้าอ่อนไล่ลงเป็นขาวที่ขอบล่าง (ผู้ใช้ 2026-12-09)
            // มือถือหน้าเต็ม: การ์ดขาวบนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15 "FFFFFF as surface")
            decoration: full && _ptPhone
                ? BoxDecoration(
                    color: _panel, borderRadius: BorderRadius.circular(16.0))
                : BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFF1F5FD), Color(0x00F1F5FD)],
                    ),
                    borderRadius: BorderRadius.circular(16.0),
                  ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (lead0.isNotEmpty)
                Text(lead0,
                    style: _t(16.0,
                        color: _inkTitle,
                        weight: FontWeight.w500,
                        height: 1.45)),
              if (rest0.isNotEmpty) ...[
                const SizedBox(height: 4.0),
                Text(rest0, style: body),
              ],
              // ป้ายสรุปโดย AI อยู่ล่างสุดของบล็อก (ผู้ใช้ 2026-12-09)
              if (ai != null) ...[
                const SizedBox(height: 10.0),
                aiBadge(ai),
              ],
            ]),
          );
      (String, String) splitLead(String t) {
        final cut = t.indexOf(' ');
        return cut < 0 ? (t, '') : (t.substring(0, cut), t.substring(cut + 1));
      }

      // แถวไทม์ไลน์: เวลา | จุด + เส้น | ข้อความ + ผู้บันทึก
      Widget tlRow(String time, String who, String text,
              {bool first = false, bool last = false}) =>
          IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                width: 58.0,
                child: Padding(
                  padding: const EdgeInsets.only(top: 1.0),
                  child: Text(time,
                      style: _t(13.0,
                          color: first ? _blue : _ink2,
                          weight: FontWeight.w500)),
                ),
              ),
              SizedBox(
                width: 20.0,
                child: Column(children: [
                  const SizedBox(height: 5.0),
                  Container(
                    width: 10.0,
                    height: 10.0,
                    decoration: BoxDecoration(
                      color: first ? _blue : _panel,
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: first ? _blue : _g5, width: 2.0),
                    ),
                  ),
                  if (!last)
                    Expanded(
                        child: Container(
                            width: 1.5,
                            margin: const EdgeInsets.only(top: 4.0),
                            color: _line)),
                ]),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: last ? 0.0 : 18.0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ผู้บันทึกเป็นป้ายก่อนข้อความ (ผู้ใช้ 2026-12-09)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8.0, vertical: 2.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F2F4),
                            borderRadius: BorderRadius.circular(100.0),
                          ),
                          child: Text(who,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _t(12.0, color: _ink2)),
                        ),
                        const SizedBox(height: 6.0),
                        Text(text, style: body),
                      ]),
                ),
              ),
            ]),
          );
      // มือถือหน้าเต็ม: แถวตามช่วงเวลาอยู่ในการ์ดขาว (พื้นหน้า EFF4F8)
      Widget tlCard(List<Widget> rows) => full && _ptPhone
          ? Container(
              padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 4.0),
              decoration: BoxDecoration(
                  color: _panel, borderRadius: BorderRadius.circular(16.0)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: rows),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
      Widget srcLine(String t) => Padding(
            padding: const EdgeInsets.fromLTRB(4.0, 8.0, 4.0, 0.0),
            child:
                Text(t, style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
          );

      Widget ccFullView() {
        final (l0, r0) = splitLead(lead.trim());
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              secHead(multi ? 'สรุปอาการ' : 'อาการสำคัญ'),
              summary(l0, r0.trim(), ai: ccAi),
              // บันทึกครั้งเดียว: ไม่มีส่วนตามช่วงเวลา = บอกผู้บันทึกและเวลาใต้กล่อง (ผู้ใช้ 2026-12-11 "ข้อมูลขึ้นไม่ครบ")
              if (!multi) srcLine(ccSrc),
              // ระยะระหว่างส่วนกระชับขึ้น (ผู้ใช้ 2026-12-09 "gap y padding")
              if (multi) ...[
                const SizedBox(height: 18.0),
                secHead('อาการตามช่วงเวลา'),
                tlCard([
                  for (var i = recs.length - 1; i >= 0; i--)
                    tlRow(_clock(recs[i].time),
                        '${recs[i].who} ${recs[i].role}', recs[i].text,
                        first: i == recs.length - 1, last: i == 0),
                ]),
              ],
            ]);
      }

      Widget hpiFullView() {
        final sumText =
            (aiSum ?? (hLatest == null ? '' : _richPlain(hLatest.$3))).trim();
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              secHead(hMulti ? 'สรุปจากแพทย์ทุกคน' : 'ประวัติปัจจุบัน'),
              summary('', sumText, ai: hpiAi),
              if (!hMulti && hpiSrc.isNotEmpty) srcLine(hpiSrc),
              if (hMulti) ...[
                const SizedBox(height: 18.0),
                secHead('แยกตามแพทย์'),
                tlCard([
                  for (final (i, w) in whos.indexed)
                    tlRow(hm(byWho[w]!.$1), w, _richPlain(byWho[w]!.$3).trim(),
                        first: i == 0, last: i == whos.length - 1),
                ]),
              ],
            ]);
      }

      return ValueListenableBuilder<int>(
        valueListenable: _ptHxTab,
        builder: (context, tab, _) {
          Widget tabBtn(int i, String label) => Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _ptHxTab.value = i;
                  },
                  // แท็บที่เลือก = พื้นฟ้าอ่อนมุมบนมน + เส้นกรมท่าเต็มกว้างแท็บ (ผู้ใช้ 2026-12-09 เลือกข้อ 1)
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    // แบบภาพอ้างอิง: แถบแท็บพื้นเดียวกับเนื้อหา เต็มกว้าง ไม่มีพื้นรายแท็บ
                    color: Colors.transparent,
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(label,
                              style: _t(15.0,
                                  color: tab == i ? _inkTitle : _ink3,
                                  weight: tab == i
                                      ? FontWeight.w700
                                      : FontWeight.w500)),
                          const SizedBox(height: 12.0),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: 2.5,
                            color: tab == i ? _blue : Colors.transparent,
                          ),
                        ]),
                  ),
                ),
              );
          // มือถือ: พื้นหน้า EFF4F8 การ์ดเนื้อหาขาว · แถบแท็บคงพื้นขาว (ผู้ใช้ 2026-12-15)
          return ColoredBox(
            color: full && _ptPhone ? _phBg : _panel,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // แถบแท็บพื้นขาวเต็มกว้าง ต่อใต้ hero (ภาพอ้างอิงผู้ใช้ 2026-12-09)
                  Container(
                    height: 48.0,
                    color: _panel,
                    child: Row(children: [
                      tabBtn(0, 'อาการสำคัญ'),
                      tabBtn(1, 'HPI'),
                    ]),
                  ),
                  const Divider(height: 0.5, thickness: 0.5, color: _line),
                  // เงาบาง ๆ ใต้แถบแท็บเมื่อเนื้อหาเลื่อนลอดใต้ (ผู้ใช้ 2026-12-09 "subtle shadow")
                  Expanded(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (n.metrics.axis == Axis.vertical) {
                          final on = n.metrics.pixels > 0.5;
                          if (_ptHxShadow.value != on) _ptHxShadow.value = on;
                        }
                        return false;
                      },
                      child: Stack(children: [
                        Positioned.fill(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                                16.0,
                                16.0,
                                16.0,
                                48.0 +
                                    12.0 +
                                    MediaQuery.paddingOf(context).bottom +
                                    12.0),
                            // หน้าเต็ม (ผู้ใช้ 2026-12-09 "ไม่เลิศ"): อ่านได้ทั้งหมดในหน้าเดียว ไม่ต้องกดชิป
                            // บน = สรุป · ล่าง = ทุกช่วงเวลา (อาการสำคัญ) / ทุกแพทย์ (HPI)
                            child: tab == 0 ? ccFullView() : hpiFullView(),
                          ),
                        ),
                        Positioned(
                          left: 0.0,
                          right: 0.0,
                          top: 0.0,
                          height: 10.0,
                          child: IgnorePointer(
                            child: ValueListenableBuilder<bool>(
                              valueListenable: _ptHxShadow,
                              builder: (context, on, _) => AnimatedOpacity(
                                duration: const Duration(milliseconds: 160),
                                opacity: on ? 1.0 : 0.0,
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0x141F2A44),
                                        Color(0x001F2A44)
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ]),
          );
        },
      );
    }
    // แฟ้มชิดขอบจอ ไม่เว้นข้าง (ผู้ใช้ 2026-12-09 "เอาชิดขอบ")
    return KeyedSubtree(
      child: ValueListenableBuilder<int>(
        valueListenable: _ptHxTab,
        builder: (context, tab, _) => _soDeckFolder(
          [
            ('อาการสำคัญ', null, () => withAi(ccAi, cc)),
            ('HPI', null, () => withAi(hpiAi, hpi)),
          ],
          tab: (() => tab, (i) => _ptHxTab.value = i),
          // ตัวแฟ้มขาว ต่อกับแท็บที่เลือก (ผู้ใช้ 2026-12-09 "???" แฟ้มบนพื้นเทาเป็นเทาไม่ต่อกับแท็บขาว)
          fill: _panel,
          page: _ptPageGrey,
          // แท็บเริ่มที่ 16 แนวเดียวกับการ์ดด้านบน (ผู้ใช้ 2026-12-09)
          inset: 16.0,
          trailing: _Press(
            radius: 100.0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => tab == 0
                  ? _copyText('CC', ccText, notify: true)
                  : _copyText('HPI', hpiText, notify: true),
              child: const SizedBox(
                width: 36.0,
                height: 32.0,
                child: Icon(Icons.copy_rounded, size: 18.0, color: _blue),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// อุณหภูมิ = ปรอทแนวนอนแบบเดียวกับปอด RR / ลูกแก้ว SpO₂ (ผู้ใช้ 2026-12-09 เลือก "แบบปอด/ลูกแก้ว")
/// ไม่มีสเกล/ตัวเลข · กระเปาะใหญ่มีค่าตัวขาวข้างใน · ของเหลวมีมิติ + แสงเรืองรอบ
/// motion: ของเหลวไหลขึ้นตอนเข้าฉาก (แบบ flat ไม่มีแสงเรือง)
class _PtThermo extends StatefulWidget {
  const _PtThermo(
      {required this.v, required this.lo, required this.hi, required this.ink});
  final double v, lo, hi;
  final Color ink;

  @override
  State<_PtThermo> createState() => _PtThermoState();
}

class _PtThermoState extends State<_PtThermo> with TickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..forward();

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _rise,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _PtThermoPainter(widget.v, widget.ink,
                Curves.easeOutCubic.transform(_rise.value), 0.0),
          ),
        ),
      );
}

class _PtThermoPainter extends CustomPainter {
  const _PtThermoPainter(this.v, this.ink, this.t, this.g);
  final double v, t, g;
  final Color ink;

  static const _min = 34.0, _max = 41.0;

  @override
  void paint(Canvas cv, Size s) {
    // 3 ช่อง อ่านง่าย (ผู้ใช้ 2026-12-09 เลือก) · ขอบช่วงจาก NEWS2 (RCP 2017) คะแนน 0 = 36.1–38.0
    // ฟ้า = ตัวเย็น ≤36.0 · เขียว = ปกติ 36.1–38.0 · แดง = ไข้ ≥38.1
    const zones = [
      (_min, 36.05, Color(0xFF6A9BF4)),
      (36.05, 38.05, Color(0xFF6DBE6F)),
      (38.05, _max, Color(0xFFD9534F)),
    ];
    // ของเหลว = สีช่องที่ค่าตกอยู่
    final zc = zones.firstWhere((z) => v < z.$2, orElse: () => zones.last).$3;
    // flat (ผู้ใช้ 2026-12-09 "ต้องการให้มัน flat"): สีทึบ ไม่มีไล่สี/เงา/แสงเรือง/แสงสะท้อน
    // เว้นล่างให้เงาสะท้อนสี (ผู้ใช้ 2026-12-09 "เพิ่ม reflection เหมือน hr bp")
    const refl = 16.0;
    // การ์ดครึ่งแถว (คู่กับ GCS): กระเปาะเล็กลงตามความกว้าง หลอดยาวพอ (ผู้ใช้ 2026-12-09)
    final br =
        math.min(math.min(28.0, (s.height - refl) / 2 - 2.0), s.width * 0.15);
    final th = br * 0.62, wall = 3.5;
    final cy = (s.height - refl) / 2;
    final bx = br + 8.0;
    final x0 = bx + br * 0.7, x1 = s.width - 8.0;
    final tubeR = RRect.fromLTRBR(
        x0 - 6.0, cy - th / 2, x1, cy + th / 2, Radius.circular(th / 2));
    final lvl = ((v - _min) / (_max - _min)).clamp(0.05, 1.0);
    final lx = x0 + (x1 - x0 - th / 2) * lvl * t;
    // เงาสะท้อนสีใต้หลอด: ตามช่องเกณฑ์ (แบบแถบ HR/BP) + ใต้กระเปาะสีของเหลว
    double xz(double c) =>
        x0 + (x1 - x0 - th / 2) * ((c - _min) / (_max - _min));
    void fade(Rect r, Color col) => cv.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [col.withValues(alpha: 0.28), col.withValues(alpha: 0.0)],
          ).createShader(r));
    for (final (a, b, col) in zones) {
      fade(
          Rect.fromLTRB(math.max(xz(a), x0 - 6.0), cy,
              b >= _max ? x1 - th / 2 : xz(b) - 1.5, cy + th / 2 + refl + 2.0),
          col);
    }
    final bulbFade = Rect.fromLTWH(bx - br * 0.8, cy, br * 1.6, br + refl);
    cv.drawOval(
        bulbFade,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [zc.withValues(alpha: 0.3), zc.withValues(alpha: 0.0)],
          ).createShader(bulbFade));
    // แก้ว: เทาอ่อนทึบ
    const glassC = Color(0xFFEEF0F3);
    cv.drawRRect(tubeR, Paint()..color = glassC);
    cv.drawCircle(Offset(bx, cy), br, Paint()..color = glassC);
    // ช่องสีตามเกณฑ์ในหลอด (จาง) + เส้นแบ่งขาวที่เกณฑ์
    double xOf(double c) =>
        x0 + (x1 - x0 - th / 2) * ((c - _min) / (_max - _min));
    cv.save();
    cv.clipRRect(tubeR.deflate(wall));
    for (final (a, b, col) in zones) {
      cv.drawRect(
          Rect.fromLTRB(math.max(xOf(a), x0 - 8.0), cy - th / 2,
              b >= _max ? x1 : xOf(b), cy + th / 2),
          Paint()..color = col.withValues(alpha: 0.35));
      if (a > _min) {
        cv.drawLine(
            Offset(xOf(a), cy - th / 2),
            Offset(xOf(a), cy + th / 2),
            Paint()
              ..strokeWidth = 1.5
              ..color = glassC);
      }
    }
    cv.restore();
    // ของเหลว: สีทึบของช่องที่ค่าตกอยู่
    final fill = Paint()..color = zc;
    cv.drawRRect(
        RRect.fromLTRBR(x0 - 8.0, cy - th / 2 + wall, lx, cy + th / 2 - wall,
            Radius.circular(th / 2)),
        fill);
    cv.drawCircle(Offset(bx, cy), br - wall, fill);
    // ค่าตัวขาวในกระเปาะ
    if (t > 0.5) {
      final tp = TextPainter(
        text: TextSpan(
            text: '${v.toStringAsFixed(1)}°',
            style: TextStyle(
                fontFamily: 'GoogleSans',
                fontSize: br * 0.52,
                height: 1.0,
                fontWeight: FontWeight.w500,
                color: Colors.white
                    .withValues(alpha: ((t - 0.5) * 2).clamp(0.0, 1.0)))),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(cv, Offset(bx - tp.width / 2, cy - tp.height / 2 + 1.0));
    }
  }

  @override
  bool shouldRepaint(_PtThermoPainter o) =>
      o.t != t || o.g != g || o.v != v || o.ink != ink;
}

/// หัวใจจาก Figma 1598:194 (path เวกเตอร์ต้นฉบับ กรอบ 512) · (d, เป็นหลอดเลือด?)
const List<(String, bool)> _ptHeartPaths = [
  (
    'M199.458 173.447C200.333 171.884 203.63 160.491 204.684 157.71C210.804 141.571 220.033 126.911 232.212 114.656C234.47 112.384 239.487 108.24 242.231 105.907C246.493 102.64 251.812 99.9382 255.902 96.6095C258.047 94.862 254.537 87.9425 253.56 85.7688C251.227 80.7118 248.977 75.6185 246.806 70.491C245.169 66.6545 242.853 62.7615 243.69 58.43C244.837 53.134 249.416 50.3445 254.1 48.8168C262.93 45.9375 268.427 48.96 271.787 57.3648C274.618 64.4453 278.297 71.6565 281.342 78.6998C282.22 80.7248 282.955 83.086 284.3 84.8467C285.28 86.108 288.45 85.9355 289.837 85.594C292.57 84.7718 292.47 81.201 292.445 78.9088C292.395 74.1313 292.342 69.3578 292.455 64.5803C292.565 60.0143 292.365 55.465 292.46 50.8985C292.55 46.537 291.868 42.051 294.325 38.1317C298.71 31.1337 309.668 30.578 316.29 34.4335C319.987 36.5912 320.683 40.3358 321.07 44.2478C321.35 48.3258 321.05 52.5648 321.04 56.6645C321.02 63.8748 321.005 71.0938 321.017 78.304C321.017 79.888 321.042 83.8855 322.462 84.775C323.07 84.8705 323.583 85.0705 324.075 84.678C325.865 83.2515 327.45 79.8858 328.573 77.9195C331.677 72.5708 334.73 67.1898 337.722 61.777C339.537 58.5348 341.372 55.1035 343.407 51.9858C349.73 42.294 369.222 51.1213 367.215 61.9893C366.802 64.2228 364.635 67.887 363.457 70.0273C361.02 74.4725 358.56 78.9052 356.075 83.325C354.213 86.632 352.037 90.1903 350.71 93.7523C349.545 96.8828 350.787 97.9375 353.025 99.8305C359.175 105.036 364.992 111.135 368.767 118.313C379.6 137.384 357.617 149.867 341.597 141.803C339.092 140.426 336.765 138.52 334.388 136.969C318.942 126.906 298.618 126.035 283.195 136.873C272.772 144.199 265.605 156.357 261.605 168.506L261.462 168.952C272.56 167.913 285.417 171.638 293.742 179.189C304.315 188.693 310.37 198.964 314.418 212.537C320.825 211.317 332.48 211.713 338.92 212.779C342.138 213.634 346.765 214.779 349.772 216.023C360.46 220.441 369.902 230.24 375.603 240.152C390.293 265.69 392.027 296.99 386.22 325.365C385.65 328.15 384.235 333.38 383.395 336.22C378.28 353.5 370.057 372.077 360.522 387.592C340.142 420.192 314.39 453.25 281.27 473.567C265.81 483.052 249.066 482.722 233.667 473.865C218.87 465.355 206.785 454.06 194.94 441.902C184.609 431.3 174.558 420.702 165.415 409.057C144.069 383.772 125.381 356.817 112.77 326.06C109.787 317.925 106.815 309.385 104.844 300.937C103.192 293.855 102.516 285.343 101.84 278.1C98.457 241.868 115.508 196.203 148.806 177.787C161.966 171.46 173.116 168.959 187.888 170.648C191.668 171.081 195.037 172.038 198.74 172.684L199.458 173.447Z',
    false
  ),
  (
    'M199.458 173.447C200.333 171.884 203.63 160.491 204.684 157.71C210.804 141.571 220.033 126.911 232.212 114.656C234.47 112.384 239.487 108.24 242.231 105.907C246.493 102.64 251.812 99.9382 255.902 96.6095C258.048 94.862 254.537 87.9425 253.56 85.7688C251.228 80.7118 248.977 75.6185 246.806 70.491C245.169 66.6545 242.853 62.7615 243.69 58.43C244.837 53.134 249.416 50.3445 254.1 48.8168C262.93 45.9375 268.428 48.96 271.788 57.3648C274.618 64.4453 278.298 71.6565 281.342 78.6998C282.22 80.7248 282.955 83.086 284.3 84.8467C285.28 86.108 288.45 85.9355 289.837 85.594C292.57 84.7718 292.47 81.201 292.445 78.9088C292.395 74.1313 292.342 69.3578 292.455 64.5803C292.565 60.0143 292.365 55.465 292.46 50.8985C292.55 46.537 291.868 42.051 294.325 38.1317C298.71 31.1337 309.668 30.578 316.29 34.4335C319.988 36.5912 320.683 40.3358 321.07 44.2478C321.35 48.3258 321.05 52.5648 321.04 56.6645C321.02 63.8748 321.005 71.0938 321.017 78.304C321.017 79.888 321.042 83.8855 322.462 84.775C323.07 84.8705 323.583 85.0705 324.075 84.678C325.865 83.2515 327.45 79.8858 328.573 77.9195C331.678 72.5708 334.73 67.1898 337.723 61.777C339.538 58.5348 341.372 55.1035 343.408 51.9858C349.73 42.294 369.223 51.1213 367.215 61.9893C366.802 64.2228 364.635 67.887 363.457 70.0273C361.02 74.4725 358.56 78.9052 356.075 83.325C354.213 86.632 352.037 90.1903 350.71 93.7523C349.545 96.8828 350.787 97.9375 353.025 99.8305C359.175 105.036 364.992 111.135 368.767 118.313C379.6 137.384 357.618 149.867 341.598 141.803C339.092 140.426 336.765 138.52 334.388 136.969C318.943 126.906 298.618 126.035 283.195 136.873C272.773 144.199 265.605 156.357 261.605 168.506L261.462 168.952C260.327 171.015 259.34 175.039 258.85 177.353C256.055 190.884 256.56 204.888 260.318 218.184C265.48 235.867 275.313 249.821 291.573 258.895C315.108 272.603 344.073 258.687 366.04 276.86C369.013 279.32 372.47 281.988 373.557 285.938C375.83 294.18 367.33 300.233 360.3 295.282C356.442 292.565 353.233 289.067 349.045 286.81C336.758 279.655 321.335 282.113 307.513 280.403C311.473 285.853 315.205 292.375 316.948 298.825C319.965 309.997 319.023 318.935 327.23 328.4C330.438 332.25 334.3 334.772 338.557 337.347C344.69 341.055 355.603 343.067 354.223 352.415C353.475 357.488 347.6 360.117 343.142 358.742C333 355.615 320.612 345.677 313.74 337.955C302.32 361.302 287.382 373.385 286.15 401.182C285.91 406.592 286.165 413.337 279.84 415.4C277.565 416.15 275.083 415.925 272.98 414.777C267.123 411.522 267.295 403.037 267.855 397.323C269.758 377.872 281.63 361.27 291.35 345.015C298.723 332.287 303.425 317.832 299.802 303.122C295.677 286.377 282.31 276.147 270.017 265.4C266.98 262.743 262.923 259.228 260.283 256.168C256.57 269.858 244.227 284.952 233.345 292.582C214.668 305.442 196.952 317.192 198.018 342.785C198.26 348.585 199.303 359.565 193.546 362.71C187.034 366.267 180.821 361.31 180.107 354.668C178.136 336.305 184.117 319.108 194.283 304.135C185.339 305.055 178.436 305.987 170.455 310.62C167.127 312.545 164.077 314.918 161.393 317.67C157.149 321.942 154.009 328.33 147.479 328.388C145.596 328.407 143.77 327.742 142.338 326.52C140.538 325.022 139.443 322.842 139.318 320.505C139.07 316.195 142.788 311.565 145.565 308.6C154.623 298.937 167.118 293.127 180.062 290.9C186.304 289.825 192.837 289.355 199.16 288.46C213.872 286.375 226.711 279.345 235.428 267.088C241.029 259.138 243.875 249.574 243.531 239.856C243.179 229.456 239.411 219.629 233.469 211.168C201.092 248.872 162.263 228.232 131.633 265.328C129.723 267.638 127.542 270.555 125.507 272.67C125.224 251.573 138.537 239.292 156.964 231.687C166.519 227.744 176.586 223.004 183.479 215.129C192.88 204.647 195.603 191.391 198.617 178.117C198.863 177.032 199.55 174.462 199.458 173.447Z',
    true
  ),
  (
    'M293.742 179.189L294.027 178.941C296.935 176.359 299.907 172.905 302.927 170.258C305.522 167.983 307.993 165.996 310.908 164.109C332.065 149.484 358.722 145.438 383.862 143.853C389.75 143.482 395.873 142.895 401.818 143.217C423.41 143.026 423.74 182.933 403.73 185.846C399.16 186.511 392.438 186.068 387.978 186.078C372.11 186.112 355.215 188.019 345.462 202.184C343.145 205.551 341.178 209.591 338.92 212.779C332.48 211.713 320.825 211.317 314.418 212.537C310.37 198.964 304.315 188.693 293.742 179.189Z',
    true
  ),
  (
    'M148.806 177.787C149.259 175.905 149.012 164.85 149.011 161.98L149.021 109.178C149.046 101.572 148.711 92.9365 149.414 85.4135C149.855 82.456 151.218 79.0955 153.253 76.9208C159.852 69.8608 169.456 70.8668 178.083 70.823C186.36 70.781 196.172 74.365 197.939 83.4995C199.425 91.184 198.641 101.564 198.638 109.735L198.787 156.075C198.826 161.607 198.548 167.161 198.74 172.684C195.037 172.037 191.668 171.081 187.888 170.648C173.116 168.959 161.966 171.46 148.806 177.787Z',
    true
  ),
];

/// ชีพจร = หัวใจเต้นตามอัตราจริง (ตุบ-ตับ ต่อครั้ง) + echo เส้นบางรูปหัวใจ 1 วงต่อการเต้น 1 ครั้ง
/// ชุดเดียวกับปอด RR: ผิดปกติ = ชมพูแดง (สีต้นฉบับ) · ปกติ = ฟ้า
class _PtHeart extends StatefulWidget {
  const _PtHeart({required this.hr, required this.ink});
  final double hr;
  final Color ink;

  @override
  State<_PtHeart> createState() => _PtHeartState();
}

class _PtHeartState extends State<_PtHeart>
    with SingleTickerProviderStateMixin {
  // 1 รอบ controller = 3 ครั้งที่เต้น (60/HR วินาทีต่อครั้ง)
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: Duration(
          milliseconds: (3 * 60000 / widget.hr.clamp(30.0, 220.0)).round()))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _PtHeartPainter(_c.value, widget.ink),
          ),
        ),
      );
}

class _PtHeartPainter extends CustomPainter {
  const _PtHeartPainter(this.t, this.ink);
  final double t;
  final Color ink;

  static final List<(Path, bool)> _paths = [
    for (final (d, vessel) in _ptHeartPaths) (_SolarPainter._parse(d), vessel)
  ];

  @override
  void paint(Canvas cv, Size s) {
    final bad = ink == _red;
    // สีเดียวกับปอด RR เป๊ะ (ผู้ใช้ 2026-12-09)
    final bodyC = bad ? const Color(0xFFFA6D88) : const Color(0xFF3D7BFF);
    final hiC = bad ? const Color(0xFFFFB3C1) : const Color(0xFF9CC0FF);
    final vesC = bad ? const Color(0xFFCD3756) : const Color(0xFF2448B8);
    // จังหวะเต้น: ตุบเดียวสั้น ๆ ต่อครั้ง (ผู้ใช้ 2026-12-09 เลือก)
    final ph = (t * 3) % 1.0;
    double bump(double x, double at, double w) {
      final d = (x - at) / w;
      return d.abs() >= 1 ? 0.0 : 0.5 + 0.5 * math.cos(d * math.pi);
    }

    final beat = bump(ph, 0.07, 0.07);
    final k = math.min(s.width, s.height) / 512.0;
    cv.save();
    cv.translate((s.width - 512.0 * k) / 2, (s.height - 512.0 * k) / 2);
    cv.scale(k);
    const mid = Offset(256.0, 300.0);
    final body = [
      for (final (p, vessel) in _paths)
        if (!vessel) p
    ];
    // echo: เส้นบางรูปหัวใจแผ่ออก ปล่อยตอนเต้นแต่ละครั้ง อยู่ได้ 3 ครั้ง
    for (var i = 0; i < 3; i++) {
      final e = (t + i / 3) % 1.0;
      // วงห่างกันมากขึ้น: แผ่ไกลขึ้นต่อการเต้น 1 ครั้ง (ผู้ใช้ 2026-12-09 "echo เว้นห่าง ๆ")
      final sc = 1.02 + 1.0 * e;
      cv.save();
      cv.translate(mid.dx, mid.dy);
      cv.scale(sc);
      cv.translate(-mid.dx, -mid.dy);
      for (final p in body) {
        cv.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5.0 / sc
              ..color = bodyC.withValues(alpha: 0.35 * (1 - e)));
      }
      cv.restore();
    }
    // ตัวหัวใจ + หลอดเลือด พองตามจังหวะเต้น
    final sc = 0.9 + 0.035 * beat;
    cv.translate(mid.dx, mid.dy);
    cv.scale(sc);
    cv.translate(-mid.dx, -mid.dy);
    for (final (p, vessel) in _paths) {
      if (vessel) {
        cv.drawPath(p, Paint()..color = vesC);
      } else {
        final r = p.getBounds();
        cv.drawPath(
            p,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color.lerp(hiC, bodyC, 0.45)!, bodyC],
              ).createShader(r));
      }
    }
    cv.restore();
  }

  @override
  bool shouldRepaint(_PtHeartPainter o) => o.t != t || o.ink != ink;
}

/// หน้าปัดเข็มวัดน้ำหนักครึ่งวงกลม 0–150 kg (แบบ flat): ขีดทุก 10 · ตัวเลขทุก 50
/// ส่วนโค้งถึงค่า = ฟ้า · เข็มกรมท่าชี้ค่า · motion: เข็มกวาดจาก 0 ถึงค่าตอนเข้าฉาก
class _PtWeightDial extends StatefulWidget {
  const _PtWeightDial({required this.kg});
  final double kg;

  @override
  State<_PtWeightDial> createState() => _PtWeightDialState();
}

class _PtWeightDialState extends State<_PtWeightDial>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _PtDialPainter(
                widget.kg, Curves.easeOutCubic.transform(_c.value)),
          ),
        ),
      );
}

class _PtDialPainter extends CustomPainter {
  const _PtDialPainter(this.kg, this.t);
  final double kg, t;

  // หน้าจอตาชั่งแบบเข็ม (ผู้ใช้ 2026-12-09 "ยังไม่สื่อถึงหน้าจอตาชั่ง"):
  // ตัวเครื่องพาสเทล · ค่าบนสุด · ช่องหน้าต่างมีไม้บรรทัดตัวเลขเลื่อน ลูกศรมนคงที่กลางช่องชี้ค่า
  @override
  void paint(Canvas cv, Size s) {
    const body = Color(0xFFDCE6F8), ink = Color(0xFF1838A8);
    final bodyR = RRect.fromLTRBR(
        2.0, 2.0, s.width - 2.0, s.height - 2.0, const Radius.circular(18.0));
    cv.drawRRect(bodyR, Paint()..color = body);
    // ค่าบนตัวเครื่อง
    final tp = TextPainter(
      text: TextSpan(children: [
        TextSpan(
            text: kg.toStringAsFixed(1),
            style: const TextStyle(
                fontFamily: 'GoogleSans',
                fontSize: 22.0,
                height: 1.0,
                fontWeight: FontWeight.w500,
                color: ink)),
        const TextSpan(
            text: ' kg',
            style: TextStyle(
                fontFamily: 'GoogleSans',
                fontSize: 11.0,
                height: 1.0,
                fontWeight: FontWeight.w500,
                color: Color(0xFF5A6E9E))),
      ]),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(cv, Offset(s.width / 2 - tp.width / 2, 12.0));
    // ช่องหน้าต่าง
    final wy = 12.0 + tp.height + 8.0;
    final win = RRect.fromLTRBR(
        12.0, wy, s.width - 12.0, s.height - 12.0, const Radius.circular(10.0));
    cv.drawRRect(win, Paint()..color = Colors.white);
    cv.save();
    cv.clipRRect(win);
    // ไม้บรรทัดเลื่อน: 1 kg = 9 px · ขีดทุก 1 · ตัวเลขทุก 5
    const px = 9.0;
    final cx = s.width / 2;
    final shown = kg - 12.0 * (1 - t); // เลื่อนเข้าหาค่าตอนเข้าฉาก
    // ขีด + ตัวเลข (สูงรวม ~28) วางกลางช่องแนวตั้ง ไม่เบียดขอบล่าง (ผู้ใช้ 2026-12-09)
    final top = win.top + math.max(2.0, (win.height - 28.0) / 2 - 4.0);
    for (var v = (shown - 12).floor(); v <= (shown + 12).ceil(); v++) {
      final x = cx + (v - shown) * px;
      final major = v % 5 == 0;
      cv.drawLine(
          Offset(x, top + 6.0),
          Offset(x, top + (major ? 15.0 : 11.0)),
          Paint()
            ..strokeWidth = major ? 1.4 : 1.0
            ..strokeCap = StrokeCap.round
            ..color =
                major ? const Color(0xFF8E9BB5) : const Color(0xFFC3CCDC));
      if (major) {
        final np = TextPainter(
          text: TextSpan(
              text: '$v',
              style: const TextStyle(
                  fontFamily: 'GoogleSans',
                  fontSize: 10.0,
                  height: 1.0,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF8E9BB5))),
          textDirection: TextDirection.ltr,
        )..layout();
        np.paint(cv, Offset(x - np.width / 2, top + 18.0));
      }
    }
    // ขอบซ้ายขวาจาง (ดรัมหมุน)
    for (final left in [true, false]) {
      final r = Rect.fromLTWH(
          left ? win.left : win.right - 22.0, win.top, 22.0, win.height);
      cv.drawRect(
          r,
          Paint()
            ..shader = LinearGradient(
              begin: left ? Alignment.centerLeft : Alignment.centerRight,
              end: left ? Alignment.centerRight : Alignment.centerLeft,
              colors: [Colors.white, Colors.white.withValues(alpha: 0.0)],
            ).createShader(r));
    }
    cv.restore();
    // ลูกศรมนคงที่กลางช่อง ชี้ลง
    final arrow = Path()
      ..moveTo(cx - 6.0, win.top - 1.0)
      ..lineTo(cx + 6.0, win.top - 1.0)
      ..lineTo(cx, win.top + 7.0)
      ..close();
    cv.drawPath(
        arrow,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeJoin = StrokeJoin.round);
    cv.drawPath(arrow, Paint()..color = ink);
    cv.drawLine(
        Offset(cx, win.top + 6.0),
        Offset(cx, win.top + 18.0),
        Paint()
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..color = ink);
  }

  @override
  bool shouldRepaint(_PtDialPainter o) => o.kg != kg || o.t != t;
}

/// บอกหน้าข้างในว่าอยู่ใต้ hero หน้าย่อยมือถือแล้ว (หัวหน้าเดิมไม่ต้องซ้ำชื่อ/คำอธิบาย)
/// มือถือ: พื้นหน้า EFF4F8 · surface (การ์ด แผง ช่องกรอก) ขาว
/// (ผู้ใช้ 2026-12-15 "EFF4F8 as bg FFFFFF as surface" ทุกหน้าบนมือถือ) · getter = hot reload เห็นค่าใหม่
Color get _phBg => const Color(0xFFEFF4F8);

/// เงาชิปแถบค้างของหน้าขั้น: เปิดเมื่อชิปค้างติดใต้แถบบน (hero หุบสุด)
final ValueNotifier<bool> _ptPillShadow = ValueNotifier<bool>(false);

/// ขั้นตรวจร่างกายมือถือ: หน้าที่มีผลแล้ว 0 PE · 1 ROS · 2 ตรวจแบบละเอียด · null = ยังไม่มีผล ไม่มีแถบปุ่มค้าง
/// แต่ละหน้าตั้งค่าเองหลังเฟรม (แถบปุ่มค้างเป็นของหน้าที่เปิดอยู่ ไม่ค้างจากหน้าก่อน)
int? _pePillPage;
String _ptPillSig = '';

/// มือถือ: พื้น hero = สีแบรนด์ (กรมท่า _blue 001B7C) ตัวอักษรขาว
/// (ผู้ใช้ 2026-12-15 ลอง secondary 3E83E6 แล้ว "change to brand")
Color get _phHero => _blue;

/// มือถือ: ปุ่มบน hero กรมท่า = ขาวโปร่ง ไม่มีขอบ (ผู้ใช้ 2026-12-15 "ปุ่มเอาสีแบบโปร่ง ๆ")
/// พื้นปุ่ม = แคปซูลขาว 16% วาดเอง · ตัวกรองสีครอบปุ่มเดิม (วงขาว ปุ่มเลือกวัน/รอบ):
/// สีอ่อน (พื้นขาว เส้นขอบเทา) → โปร่งหมด · สีเข้ม (ไอคอน ตัวอักษร) → ขาวทึบ ไม่ต้องแก้สีในปุ่มแต่ละไฟล์
/// alpha' = 1.6A − 2L (L = ความสว่าง) · พื้นโปร่งเดิม (A = 0) คงโปร่ง
Widget _ptHeroGlass(Widget child) => DecoratedBox(
      decoration: const ShapeDecoration(
          color: Color(0x29FFFFFF), shape: StadiumBorder()),
      child: ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0, 0, 0, 0, 255, //
          0, 0, 0, 0, 255, //
          0, 0, 0, 0, 255, //
          -0.4252, -1.4304, -0.1444, 1.6, 0,
        ]),
        child: child,
      ),
    );

/// หน้ากรอก workflow อยู่ในโครงหน้ามือถือ ([on]) · iPad แนวตั้งหน้าผู้ป่วยใช้โครงมือถือด้วย (จอกว้าง 744)
/// ฟอร์มที่เลือกแบบด้วยความกว้างจอ (< 600) อ่านค่านี้เพิ่ม ไม่งั้นได้ฟอร์มแท็บเล็ตในโครงมือถือ
/// (ผู้ใช้ 2026-12-16 เจอ bug หน้า "เพิ่ม Diagnosis Text" บน iPad แนวตั้ง ช่องพิมพ์หุบเหลือแถบเทา)
class _PtPhoneShell extends InheritedWidget {
  const _PtPhoneShell({required this.on, required super.child});
  final bool on;
  static bool of(BuildContext c) =>
      c.getInheritedWidgetOfExactType<_PtPhoneShell>()?.on ?? false;
  @override
  bool updateShouldNotify(_PtPhoneShell old) => old.on != on;
}

class _PtSubHeroScope extends InheritedWidget {
  const _PtSubHeroScope({required super.child});

  static bool on(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PtSubHeroScope>() != null;

  @override
  bool updateShouldNotify(_PtSubHeroScope old) => false;
}

/// ภาพใบบันทึก + หูฟังแบบกระดาษมีสี (ฟ้าอ่อนโทนกรอบไอคอน) สำหรับ hero หน้าย่อย (ผู้ใช้ 2026-12-09 "ใส่สีให้กระดาษ")
/// เปลี่ยนเฉพาะหน้ากระดาษ #F3F2F4 → ขาว
/// เลื่อน path แบบพิกัดสัมบูรณ์ (M L C Z) ทั้งเส้น
String _ptShiftPath(String d, double dx, double dy) {
  var i = 0;
  return d.replaceAllMapped(RegExp(r'-?\d+(?:\.\d+)?'), (m) {
    final v = double.parse(m.group(0)!) + ((i++) % 2 == 0 ? dx : dy);
    return v.toStringAsFixed(1);
  });
}

final List<(String, int)> _ptCcArtPaper6 = [
  // หน้ากระดาษ (แทน path 0 ที่รวมขอบขาวรอบหูฟังไว้ด้วย): มุมกระดาษจาก path 0 เดิม
  (
    'M58.5 221L61.5 206.5L226 116.5L240 113L250 122L391.5 282L391 292.5L385 299L222.5 388.5L209 387L58.5 221Z',
    0xFFFFFFFF
  ),
  for (final (k, (d, c)) in _ccArtPaths.indexed)
    // ตัดตัวอักษร "อาการสำคัญ" บนกระดาษออก (path 16–24, 29) ผู้ใช้ 2026-12-09
    // + ตัดขอบขาวรอบภาพ (path 0 พื้นหลังรวม · 31 ปากกา · 39 หัวหูฟัง · 46 ปลายหูฟัง) บนพื้นกรมท่าเห็นเป็นเงาขาว
    if (!(k >= 16 && k <= 24) && k != 29 && !{0, 31, 39, 46}.contains(k))
      (
        d,
        // หน้ากระดาษ #F3F2F4 → ขาวล้วน · เส้นบรรทัด/เงาคงสีเดิม
        c == 0xFFF3F2F4 ? 0xFFFFFFFF : c
      ),
  // skeleton หัวกระดาษแทนตัวอักษรที่ตัดออก: เส้นบรรทัดบนสุดเลื่อนขึ้นหนึ่งบรรทัด สีเข้มกว่าเส้นเนื้อความ
  (_ptShiftPath(_ccArtPaths[11].$1, -28.0, -31.0), 0xFFAEB7CE),
];

/// hero หน้าย่อยแบบหุบได้: build(t) t = 0 กางสุด → 1 หุบเป็นแถบบน
class _PtHeroDelegate extends SliverPersistentHeaderDelegate {
  _PtHeroDelegate(this.minH, this.maxH, this.builder);
  final double minH, maxH;
  final Widget Function(double t) builder;
  @override
  double get minExtent => minH;
  @override
  double get maxExtent => maxH;
  @override
  Widget build(BuildContext context, double shrink, bool overlaps) =>
      // ไม่มี hero (max = min) = หุบสุดตลอด
      builder(maxH > minH ? (shrink / (maxH - minH)).clamp(0.0, 1.0) : 1.0);
  @override
  bool shouldRebuild(_PtHeroDelegate old) => true;
}

/// เว้นบนเนื้อหาเท่าความสูงหัวที่ทับอยู่ (SliverOverlapAbsorberHandle)
/// อัปเดตหลังเฟรม: handle แจ้งระหว่าง layout ของหัว (setState ตอนนั้นไม่ได้)
class _PtOverlapPad extends StatefulWidget {
  const _PtOverlapPad({required this.handle, required this.child});
  final SliverOverlapAbsorberHandle handle;
  final Widget child;

  @override
  State<_PtOverlapPad> createState() => _PtOverlapPadState();
}

class _PtOverlapPadState extends State<_PtOverlapPad> {
  double _pad = 0.0;
  bool _queued = false;

  void _onChange() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      final v = widget.handle.layoutExtent ?? 0.0;
      if (mounted && v != _pad) setState(() => _pad = v);
    });
  }

  @override
  void initState() {
    super.initState();
    widget.handle.addListener(_onChange);
    _onChange();
  }

  @override
  void didUpdateWidget(_PtOverlapPad old) {
    super.didUpdateWidget(old);
    if (old.handle != widget.handle) {
      old.handle.removeListener(_onChange);
      widget.handle.addListener(_onChange);
    }
  }

  @override
  void dispose() {
    widget.handle.removeListener(_onChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Padding(padding: EdgeInsets.only(top: _pad), child: widget.child);
}

/// appear ของการ์ดเมนูตรวจรักษา: ลอยขึ้น [lift] แบบสปริง + ขยายจาก 0.94 + จางเข้า หลัง [delay] ms
class _PtRise extends StatefulWidget {
  const _PtRise(
      {super.key,
      required this.child,
      this.delay = 0,
      this.lift = 120.0,
      this.play = true,
      this.closeDelay});
  final Widget child;
  final int delay;
  final bool play;

  /// ระยะรอก่อนจมลงตอนปิดเมนู (คำนวณตอนปิด ตามหน้าที่ปัดอยู่) · null = ไม่เล่นตอนปิด
  final int Function()? closeDelay;
  final double lift;
  @override
  State<_PtRise> createState() => _PtRiseState();
}

class _PtRiseState extends State<_PtRise> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 760));
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _ptAddOpen.addListener(_onOpen);
    // สร้างใหม่ตอนเมนูปิดอยู่ (เช่น กลับจากแผ่นกรอก) = ซ่อนไว้ ไม่ค้างบนจอ
    if (!_ptAddOpen.value) return;
    if (!widget.play) {
      _c.value = 1.0;
      return;
    }
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.forward();
    });
  }

  // ปิดเมนู = เล่นย้อน (easeOutBack ย้อน = ยกขึ้นนิดแล้วจมลง) สั้นกว่าตอนเปิด
  void _onOpen() {
    if (_ptAddOpen.value || widget.closeDelay == null) return;
    // จมลงตรง ๆ เร่งออก (ไม่ยกขึ้นก่อน) · จางช่วงท้าย · ย่อ 0.94 กลับ = ย้อนท่าตอนเปิด
    Future.delayed(Duration(milliseconds: widget.closeDelay!()), () {
      if (mounted) {
        setState(() => _closing = true);
        _c.animateBack(0.0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInCubic);
      }
    });
  }

  @override
  void dispose() {
    _ptAddOpen.removeListener(_onOpen);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value;
          final y = _closing ? t : Curves.easeOutBack.transform(t);
          return Opacity(
            opacity: _closing
                ? (t / 0.5).clamp(0.0, 1.0)
                : Curves.easeOut.transform((t / 0.35).clamp(0.0, 1.0)),
            child: Transform.translate(
              offset: Offset(0.0, widget.lift * (1.0 - y)),
              child: Transform.scale(
                  scale: 0.94 + 0.06 * Curves.easeOutCubic.transform(t),
                  alignment: Alignment.bottomCenter,
                  child: child),
            ),
          );
        },
        child: RepaintBoundary(child: widget.child),
      );
}

/// Material Symbols Rounded "picture_in_picture" (FILL 0, wght 400) วาดจาก path ต้นฉบับ
/// (ผู้ใช้ 2026-12-10 "icon picture in picture") · viewBox 0 -960 960 960
/// จอนอนมุมมน 80 เจาะใน · กล่องจอย่อมุมขวาบน มุม 40 เจาะใน
class _PtPipMobileIcon extends CustomPainter {
  const _PtPipMobileIcon(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 960.0;
    Rect r(double l, double t, double rr, double b) =>
        Rect.fromLTRB(l * k, (t + 960.0) * k, rr * k, (b + 960.0) * k);
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(RRect.fromRectAndRadius(
          r(80.0, -800.0, 880.0, -160.0), Radius.circular(80.0 * k)))
      ..addRect(r(160.0, -720.0, 800.0, -240.0))
      ..addRRect(RRect.fromRectAndRadius(
          r(440.0, -680.0, 760.0, -440.0), Radius.circular(40.0 * k)))
      ..addRect(r(520.0, -600.0, 680.0, -520.0));
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PtPipMobileIcon old) => old.color != color;
}

/// ภาพเคลื่อนไหวในหน้าต่างแนะนำการย่อ: มือถือ > หน้ากรอก (กล่องขาว) morph จากเต็มจอเป็นการ์ดล่างจอแล้วกลับ
class _PtPipStory extends StatefulWidget {
  const _PtPipStory();
  @override
  State<_PtPipStory> createState() => _PtPipStoryState();
}

class _PtPipStoryState extends State<_PtPipStory>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 6400))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) =>
              CustomPaint(painter: _PtPip3DPainter(_c.value)),
        ),
      );
}

/// ฉาก 3 มิติจริงของภาพแนะนำการย่อ (ผู้ใช้ 2026-12-10 "มิติปลอม ต้องของจริง"):
/// จุดทุกจุดผ่านกล้อง perspective (Matrix4) แล้วหารด้วย w · ผนังข้างของกล่องมน = รูปสี่เหลี่ยมต่อขอบ
/// ซ่อนผนังที่หันหนีกล้อง (ทิศการวนของรูปบนจอ) · ลงแสงตามทิศผนัง · หน้าบนวาดด้วย canvas.transform
/// (perspective จริงบนระนาบ) แล้วใช้ตัววาดหน้าจอ/การ์ดเดิมวาดเนื้อบนหน้านั้น
class _PtPip3DPainter extends CustomPainter {
  const _PtPip3DPainter(this.t);
  final double t;

  static const double _w = 96.0, _h = 164.0, _d = 12.0;

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  /// ขอบกล่องมนในระนาบ xy (ตามเข็มนาฬิกาบนจอ y ลง) · [n] จุดต่อมุม
  static List<Offset> _outline(Rect r, double rad, {int n = 6}) {
    final out = <Offset>[];
    final cs = [
      (Offset(r.right - rad, r.top + rad), -math.pi / 2),
      (Offset(r.right - rad, r.bottom - rad), 0.0),
      (Offset(r.left + rad, r.bottom - rad), math.pi / 2),
      (Offset(r.left + rad, r.top + rad), math.pi),
    ];
    for (final (c, a0) in cs) {
      for (var i = 0; i <= n; i++) {
        final a = a0 + (math.pi / 2) * i / n;
        out.add(c + Offset(math.cos(a), math.sin(a)) * rad);
      }
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final shrink = Curves.easeInOutCubic.transform(_seg(t, 0.26, 0.48));
    final grow = Curves.easeInOutCubic.transform(_seg(t, 0.80, 0.98));
    final p = shrink * (1.0 - grow);

    // กล้อง: เลื่อนจุดกลางเครื่องมากลางภาพ · perspective · เอนหลัง · หมุนในระนาบ
    final cam = Matrix4.identity()
      ..translate(size.width / 2, size.height / 2 - 6.0)
      ..setEntry(3, 2, 0.0024)
      ..rotateX(-0.72)
      ..rotateZ(-0.58)
      ..scale(1.06)
      ..translate(-_w / 2, -_h / 2);
    final m = cam.storage;
    Offset pr(double x, double y, double z) {
      final w = m[3] * x + m[7] * y + m[11] * z + m[15];
      return Offset((m[0] * x + m[4] * y + m[8] * z + m[12]) / w,
          (m[1] * x + m[5] * y + m[9] * z + m[13]) / w);
    }

    // แสงจากซ้ายบนหน้า (ทิศในพื้นที่วัตถุ ก่อนหมุนกล้อง)
    double light(Offset n) {
      final l = const Offset(-0.55, -0.35);
      final d = (n.dx * l.dx + n.dy * l.dy) / l.distance;
      return (0.5 + 0.5 * d).clamp(0.0, 1.0);
    }

    // กล่องมนหนาจริง: ผนัง (เฉพาะที่หันหากล้อง) + หน้าบน (เนื้อวาดด้วยตัววาด [face])
    void box(Rect r, double rad, double zBase, double depth, Color wallDark,
        Color wallLight, Color top, void Function(Canvas, Size)? face) {
      final o = _outline(r, rad);
      final zt = zBase - depth;
      for (var i = 0; i < o.length; i++) {
        final a = o[i], b = o[(i + 1) % o.length];
        final q = [
          pr(a.dx, a.dy, zBase),
          pr(b.dx, b.dy, zBase),
          pr(b.dx, b.dy, zt),
          pr(a.dx, a.dy, zt)
        ];
        // ทิศการวนบนจอ: หันหากล้อง = พื้นที่มีเครื่องหมายเดียวกับหน้าบน (หน้าบนวนตามเข็ม)
        var area = 0.0;
        for (var k = 0; k < 4; k++) {
          final u = q[k], v = q[(k + 1) % 4];
          area += u.dx * v.dy - v.dx * u.dy;
        }
        if (area <= 0.0) continue;
        final e = b - a;
        final n = Offset(e.dy, -e.dx) / (e.distance == 0 ? 1.0 : e.distance);
        final path = Path()..addPolygon(q, true);
        canvas.drawPath(
            path,
            Paint()
              ..color = Color.lerp(wallDark, wallLight, light(n))!
              ..isAntiAlias = true);
        canvas.drawPath(
            path,
            Paint()
              ..color = Color.lerp(wallDark, wallLight, light(n))!
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.6);
      }
      // หน้าบน: วาดในระนาบ z = zt ผ่าน perspective จริง
      canvas.save();
      canvas.transform((cam.clone()..translate(0.0, 0.0, zt)).storage);
      final rr = RRect.fromRectAndRadius(r, Radius.circular(rad));
      canvas.drawRRect(rr, Paint()..color = top);
      if (face != null) {
        canvas.save();
        canvas.clipRRect(rr);
        canvas.translate(r.left, r.top);
        face(canvas, r.size);
        canvas.restore();
      }
      canvas.restore();
    }

    // เงาบนโต๊ะ (z = 0)
    canvas.save();
    canvas.transform(cam.storage);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(4.0, 6.0, _w, _h), const Radius.circular(20.0)),
        Paint()
          ..color = const Color(0x38000A2E)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12.0));
    canvas.restore();

    // ตัวเครื่อง: กรอบกรมท่า + จอ
    const inset = 5.0;
    box(
        const Rect.fromLTWH(0, 0, _w, _h),
        18.0,
        0.0,
        _d,
        const Color(0xFF0B1A52),
        const Color(0xFF3550B0),
        const Color(0xFF243B8F), (c, sz) {
      final scr = RRect.fromRectAndRadius(
          Rect.fromLTWH(
              inset, inset, sz.width - inset * 2, sz.height - inset * 2),
          const Radius.circular(13.0));
      c.save();
      c.clipRRect(scr);
      c.translate(inset, inset);
      const _PtPipScreenPainter().paint(c, scr.outerRect.size);
      c.restore();
    });

    // การ์ดหน้ากรอก: เต็มจอ (ติดจอ) > ย่อเป็นการ์ดล่าง (ลอยขึ้นจากจอ)
    final full = Rect.fromLTWH(inset, inset, _w - inset * 2, _h - inset * 2);
    final compact = Rect.fromLTWH(10.0, _h - 34.0, _w - 20.0, 22.0);
    final r = Rect.lerp(full, compact, p)!;
    final lift = 0.5 + 12.0 * p;
    final zScreen = -_d;
    // เงาการ์ดบนจอ: ฟุ้งและห่างขึ้นตามระยะลอย
    canvas.save();
    canvas
        .transform((cam.clone()..translate(0.0, 0.0, zScreen - 0.05)).storage);
    canvas.drawRRect(
        RRect.fromRectAndRadius(r.shift(Offset(lift * 0.4, lift * 0.7)),
            const Radius.circular(10.0)),
        Paint()
          ..color = Color.fromRGBO(0, 10, 46, 0.10 + 0.16 * p)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.0 + 5.0 * p));
    canvas.restore();
    box(
        r,
        12.0 - 4.0 * p,
        zScreen - lift,
        2.5,
        const Color(0xFFB4BED0),
        const Color(0xFFE6EAF1),
        Colors.white,
        (c, sz) => _PtPipCardPainter(p, t).paint(c, sz));
  }

  @override
  bool shouldRepaint(_PtPip3DPainter old) => old.t != t;
}

/// หน้าจอเครื่อง: หน้าผู้ป่วย (โครงร่างการ์ด)
class _PtPipScreenPainter extends CustomPainter {
  const _PtPipScreenPainter();
  @override
  void paint(Canvas canvas, Size size) {
    const skel = Color(0xFFE3E7EE);
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFF4F6FA));
    final s = Paint()..color = skel;
    const l = 7.0;
    final w = size.width - 14.0;
    canvas.drawCircle(const Offset(l + 8.0, 16.0), 7.0, s);
    canvas.drawRRect(
        RRect.fromLTRBR(
            l + 20.0, 12.0, l + w - 8.0, 16.0, const Radius.circular(3.0)),
        s);
    canvas.drawRRect(
        RRect.fromLTRBR(
            l + 20.0, 20.0, l + w - 28.0, 24.0, const Radius.circular(3.0)),
        s);
    for (var i = 0; i < 4; i++) {
      final y = 34.0 + i * 24.0;
      canvas.drawRRect(
          RRect.fromLTRBR(
              l, y, l + (w - 6) / 2, y + 18.0, const Radius.circular(5.0)),
          Paint()..color = Colors.white);
      canvas.drawRRect(
          RRect.fromLTRBR(
              l + (w + 6) / 2, y, l + w, y + 18.0, const Radius.circular(5.0)),
          Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_PtPipScreenPainter old) => false;
}

/// หน้าการ์ดหน้ากรอก: เนื้อหน้ากรอก (จางตอนย่อ) · เนื้อการ์ดล่างจอ (โผล่ตอนย่อ) · วงนิ้วแตะ
class _PtPipCardPainter extends CustomPainter {
  const _PtPipCardPainter(this.p, this.t);
  final double p, t;

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    const navy = Color(0xFF14309E);
    const skel = Color(0xFFE3E7EE);
    final w = size.width, h = size.height;
    final fo = (1.0 - p * 1.6).clamp(0.0, 1.0);
    if (fo > 0.0) {
      final a = (fo * 255).round();
      canvas.drawRect(
          Rect.fromLTWH(0, 0, w, 38.0), Paint()..color = skel.withAlpha(a));
      canvas.drawRRect(
          RRect.fromLTRBR(8.0, 18.0, 56.0, 30.0, const Radius.circular(3.0)),
          Paint()..color = navy.withAlpha(a));
      canvas.drawRRect(
          RRect.fromLTRBR(
              w - 32.0, 6.0, w - 6.0, 15.0, const Radius.circular(5.0)),
          Paint()..color = Colors.white.withAlpha(a));
      for (var i = 0; i < 3; i++) {
        final y = 50.0 + i * 15.0;
        canvas.drawRRect(
            RRect.fromLTRBR(9.0, y, w - 9.0 - i * 12.0, y + 6.0,
                const Radius.circular(3.0)),
            Paint()..color = skel.withAlpha(a));
      }
      canvas.drawRRect(
          RRect.fromLTRBR(
              8.0, h - 19.0, w - 8.0, h - 8.0, const Radius.circular(6.0)),
          Paint()..color = navy.withAlpha(a));
    }
    final co = ((p - 0.6) / 0.4).clamp(0.0, 1.0);
    if (co > 0.0) {
      final a = (co * 255).round();
      final cy = h / 2;
      canvas.drawCircle(Offset(11.0, cy), 5.5,
          Paint()..color = const Color(0xFFDBE5FC).withAlpha(a));
      canvas.drawRRect(
          RRect.fromLTRBR(
              21.0, cy - 2.5, w - 24.0, cy + 2.5, const Radius.circular(3.0)),
          Paint()..color = skel.withAlpha(a));
      canvas.drawCircle(
          Offset(w - 11.0, cy), 5.5, Paint()..color = navy.withAlpha(a));
    }
    void tap(Offset at, double k) {
      if (k <= 0.0 || k >= 1.0) return;
      final o = math.sin(k * math.pi);
      canvas.drawCircle(
          at, 6.0 + 6.0 * k, Paint()..color = navy.withValues(alpha: 0.22 * o));
      canvas.drawCircle(
          at, 4.5, Paint()..color = navy.withValues(alpha: 0.6 * o));
    }

    if (p < 0.05) tap(Offset(w - 19.0, 10.5), _seg(t, 0.10, 0.27));
    if (p > 0.95) tap(Offset(w / 2, h / 2), _seg(t, 0.64, 0.81));
  }

  @override
  bool shouldRepaint(_PtPipCardPainter old) => old.p != p || old.t != t;
}

/// พื้นโหลดฉากห้อง (ดู [_ErFlowHomeWidgetState._ptRoomLoading])
class _PtRoomLoading extends StatefulWidget {
  const _PtRoomLoading();
  @override
  State<_PtRoomLoading> createState() => _PtRoomLoadingState();
}

class _PtRoomLoadingState extends State<_PtRoomLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        // ผนังห้อง: สว่างกลางบน เทาลงทางซ้ายและล่าง (สีจากฉากจริง)
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF9EA4AF), Color(0xFFC4C8CF), Color(0xFFB3B7C0)],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0x40798090), Color(0x00798090), Color(0x14798090)],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
        ),
        // แสงนุ่มวิ่งทแยงช้า ๆ = กำลังโหลด
        AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_c.value);
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-3.0 + 4.0 * t, -0.6),
                  end: Alignment(-1.0 + 4.0 * t, 0.6),
                  colors: const [
                    Color(0x00FFFFFF),
                    Color(0x59FFFFFF),
                    Color(0x00FFFFFF),
                  ],
                ),
              ),
            );
          },
        ),
      ]);
}

/// ตัดซ้าย/ขวา/ล่างตามขนาดจริง เปิดด้านบน (คนในแผ่นเลือกบทบาทยื่นพ้นขอบบน)
/// ภาพนำของหน้าว่างในขั้นกรอก (มือถือ): การ์ดโครงเปล่า 2 ใบซ้อนเอียง ลอยขึ้นลงช้า ๆ
/// ใบหน้า = ไอคอนของขั้น + แท่งข้อความจาง · มุมขวาบน = วง + กรมท่า (สื่อว่ารายการจะมาอยู่ตรงนี้)
/// ไม่มีเงา (กฎการ์ด) · พื้นขาวเส้นขอบบาง
/// (ลองแบบอื่นแล้ว: การ์ดเรียงข้างกัน / นอน isometric / มุมซ้ายขวา ผู้ใช้ 2026-12-14 "เอาแบบแรกนั่นแหละ")
class _PtEmptyArt extends StatefulWidget {
  const _PtEmptyArt({required this.glyph});
  final Widget glyph;
  @override
  State<_PtEmptyArt> createState() => _PtEmptyArtState();
}

class _PtEmptyArtState extends State<_PtEmptyArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3200))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  Widget _bar(double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: const Color(0xFFEEF1F5),
          borderRadius: BorderRadius.circular(h / 2),
        ),
      );

  Widget _card(double w, {Widget? lead, bool faint = false}) => Container(
        width: w,
        height: 72.0,
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
              color: faint ? const Color(0xFFE6E8EC) : const Color(0xFFDADCE0),
              width: 0.5),
        ),
        child: Row(children: [
          Container(
            width: 44.0,
            height: 44.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: faint ? const Color(0xFFF4F6F9) : const Color(0xFFDBE5FC),
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: lead,
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bar(w * 0.42, 10.0),
                  const SizedBox(height: 8.0),
                  _bar(w * 0.26, 8.0),
                ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 150.0,
        child: AnimatedBuilder(
          animation: _a,
          builder: (context, _) {
            final v = Curves.easeInOut.transform(_a.value);
            return Stack(alignment: Alignment.center, children: [
              // ใบหลัง: เอียงซ้าย จาง ลอยสวนทาง
              Transform.translate(
                offset: Offset(-18.0, -22.0 + 3.0 * v),
                child: Transform.rotate(
                    angle: -0.07,
                    child: Opacity(
                        opacity: 0.7, child: _card(200.0, faint: true))),
              ),
              // ใบหน้า: ไอคอนของขั้น + วง + มุมขวาบน
              Transform.translate(
                offset: Offset(10.0, 18.0 - 3.0 * v),
                child: Transform.rotate(
                  angle: 0.03,
                  child: Stack(clipBehavior: Clip.none, children: [
                    _card(236.0, lead: widget.glyph),
                    Positioned(
                      right: -10.0,
                      top: -10.0,
                      child: Container(
                        width: 30.0,
                        height: 30.0,
                        decoration: BoxDecoration(
                          color: _blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: _panel, width: 2.5),
                        ),
                        child: const Icon(Icons.add_rounded,
                            size: 18.0, color: Colors.white),
                      ),
                    ),
                  ]),
                ),
              ),
            ]);
          },
        ),
      );
}

class _PtTopOpenClip extends CustomClipper<Rect> {
  const _PtTopOpenClip();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0.0, -400.0, size.width, size.height);

  @override
  bool shouldReclip(covariant _PtTopOpenClip oldClipper) => false;
}

/// ตัวหนังสือแบบ _t สำหรับ widget นอก state (แถบเลือกข้อความ แถบเสียง): ฟอนต์เดียวกับแอป
/// (ผู้ใช้ 2026-12-14 "font ก็ไม่ตรง")
TextStyle _erTs(double size, Color color) => TextStyle(
    fontFamily: _fontFam,
    fontFamilyFallback: _fontFb,
    fontSize: size * _txtScale,
    color: color,
    fontWeight: FontWeight.w500,
    height: _fontLineH,
    leadingDistribution: TextLeadingDistribution.even,
    decoration: TextDecoration.none);

/// ข้อความที่เลือกอยู่ล่าสุด (SelectionArea.onSelectionChanged) ใช้กับเมนู "ฟังเสียง"
String _erSelText = '';

/// สถานะเสียงอ่าน: null = ไม่มี · 0 = กำลังเตรียมเสียง · 1 = กำลังอ่าน
final ValueNotifier<int?> _erSpeakState = ValueNotifier(null);

/// ข้อความที่กำลังอ่าน + ความคืบหน้า (ช่วงที่อ่านแล้ว / ทั้งหมด) สำหรับแถบเสียง
String _erSpeakText = '';

/// เสียงที่สังเคราะห์แล้วของข้อความล่าสุด (เล่นซ้ำได้ไม่ต้องสังเคราะห์ใหม่)
List<Uint8List> _erSpeakClips = [];
final ValueNotifier<double> _erSpeakProg = ValueNotifier(0.0);
OverlayEntry? _erIslandEntry;
int _erSpeakGen = 0;

/// อ่านข้อความที่เลือกออกเสียง (TTS ไทยของแอป ErAi.speak) · แบ่งเป็นช่วงสั้นไม่เกิน ~400 ตัว
/// ระหว่างอ่าน = แถบเสียง (audio island) ลอยด้านล่างจอ กดหยุดได้ (ผู้ใช้ 2026-12-14)
Future<void> _erSpeakSel(BuildContext context, String text) async {
  final t = text.trim();
  if (t.isEmpty) return;
  HapticFeedback.selectionClick();
  final gen = ++_erSpeakGen;
  final ov = Overlay.maybeOf(context, rootOverlay: true);
  if (_erIslandEntry == null && ov != null) {
    _erIslandEntry = OverlayEntry(builder: (_) => const _ErAudioIsland());
    ov.insert(_erIslandEntry!);
  }
  _erSpeakState.value = 0;
  _erSpeakText = t.replaceAll(RegExp(r'\s+'), ' ');
  _erSpeakProg.value = 0.0;
  try {
    await ErFeedback.stopMp3();
    final parts = <String>[];
    var buf = '';
    for (final w in t.split(RegExp(r'(?<=[\s.。!?])'))) {
      if ((buf + w).length > 400 && buf.isNotEmpty) {
        parts.add(buf);
        buf = '';
      }
      buf += w;
    }
    if (buf.trim().isNotEmpty) parts.add(buf);
    _erSpeakClips = [];
    for (final (i, part) in parts.indexed) {
      if (gen != _erSpeakGen) return;
      final mp3 = await ErAi.speak(part);
      if (gen != _erSpeakGen) return;
      _erSpeakClips.add(mp3);
      _erSpeakState.value = 1;
      _erSpeakProg.value = (i + 0.5) / parts.length;
      await ErFeedback.playMp3Wait(mp3);
      _erSpeakProg.value = (i + 1) / parts.length;
    }
    if (gen == _erSpeakGen) _erSpeakDone(gen);
  } catch (e) {
    debugPrint('ฟังเสียงไม่ได้: $e');
    if (gen == _erSpeakGen) _erSpeakStop();
  }
}

/// อ่านจบ: แถบเสียงค้างเป็น "อ่านจบแล้ว" + ปุ่มเล่นซ้ำ (ผู้ใช้ 2026-12-14 "พออ่านจบ มีปุ่มให้เล่นซ้ำได้")
/// ไม่แตะต่อ 8 วิ = ปิดเอง
void _erSpeakDone(int gen) {
  _erSpeakState.value = 2;
  _erSpeakProg.value = 1.0;
  Future.delayed(const Duration(seconds: 8), () {
    if (gen == _erSpeakGen && _erSpeakState.value == 2) _erSpeakStop();
  });
}

/// เล่นซ้ำจากเสียงที่เก็บไว้
Future<void> _erSpeakReplay() async {
  if (_erSpeakClips.isEmpty) return;
  HapticFeedback.selectionClick();
  final gen = ++_erSpeakGen;
  final clips = [..._erSpeakClips];
  _erSpeakState.value = 1;
  _erSpeakProg.value = 0.0;
  for (final (i, mp3) in clips.indexed) {
    if (gen != _erSpeakGen) return;
    _erSpeakProg.value = (i + 0.5) / clips.length;
    await ErFeedback.playMp3Wait(mp3);
    _erSpeakProg.value = (i + 1) / clips.length;
  }
  if (gen == _erSpeakGen) _erSpeakDone(gen);
}

/// หยุดอ่าน + ปิดแถบเสียง
void _erSpeakStop() {
  _erSpeakGen++;
  ErFeedback.stopMp3();
  final e = _erIslandEntry;
  _erIslandEntry = null;
  // เล่นท่าหายก่อน (หดลง + จาง) แล้วค่อยถอดออก (ผู้ใช้ 2026-12-14 "เพิ่ม appear และ collapse motion")
  final close = _erIslandClose;
  _erIslandClose = null;
  if (close != null && e != null) {
    close().whenComplete(() {
      if (e.mounted) e.remove();
      if (_erIslandEntry == null) _erSpeakState.value = null;
    });
  } else {
    e?.remove();
    _erSpeakState.value = null;
  }
}

/// ท่าหายของแถบเสียงที่เปิดอยู่ (ตั้งโดย _ErAudioIslandState)
Future<void> Function()? _erIslandClose;

/// แถบเสียงลอยด้านล่าง (แบบ dynamic island): แคปซูลกรมท่าเข้ม · แท่งเสียงขยับ · ข้อความสถานะ · ปุ่มหยุด
class _ErAudioIsland extends StatefulWidget {
  const _ErAudioIsland();
  @override
  State<_ErAudioIsland> createState() => _ErAudioIslandState();
}

class _ErAudioIslandState extends State<_ErAudioIsland>
    with TickerProviderStateMixin {
  // ท่าปรากฏ/หาย: ขยายจาก 60% + จาง + เลื่อนขึ้นเล็กน้อย จากมุมซ้ายล่าง
  late final AnimationController _show = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 220))
    ..forward();

  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat();

  // ค่าเริ่ม = วงกลมคลื่นเสียงอย่างเดียว · แตะ = กางเต็ม (ผู้ใช้ 2026-12-14) · อ่านจบ = กางเอง (เห็นปุ่มเล่นซ้ำ)
  bool _open = false;

  // อ่านจบ = กางเองครั้งเดียว (ยังหุบได้ภายหลัง)
  void _onState() {
    if (_erSpeakState.value == 2 && !_open && mounted) {
      setState(() => _open = true);
    }
  }

  @override
  void initState() {
    super.initState();
    _erSpeakState.addListener(_onState);
    _erIslandClose = () => _show.reverse();
  }

  @override
  void dispose() {
    _erSpeakState.removeListener(_onState);
    _show.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // แคปซูลแนวนอน ระนาบเดียวกับปุ่มลอย (+) ชิดซ้ายของปุ่ม สูงเท่าปุ่ม 56
    // (ผู้ใช้ 2026-12-14 "เอาให้มันเป็น island แนวนอนอยู่ระนาบเดียวกับ fab")
    // ซ้าย = วงลำโพง + คลื่นเสียง ล้อมด้วยวงความคืบหน้า · ขวา = หยุด (อ่านจบ = เล่นซ้ำ + ปิด)
    // ตำแหน่งปุ่มลอย: ขวา 20 · ล่าง max(20, safe + 4) · กว้าง 56 (_ptFabLayerBody)
    final bottom = math.max(20.0, MediaQuery.paddingOf(context).bottom + 4.0);
    Widget circleBtn(IconData ic, VoidCallback onTap,
            {Color bg = const Color(0x26FFFFFF), Color fg = Colors.white}) =>
        InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 44.0,
            height: 44.0,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(ic, size: 22.0, color: fg),
          ),
        );
    // กางแล้ว = ยาวเต็มจากขอบซ้ายถึงปุ่มลอย (ผู้ใช้ 2026-12-14 "ให้มันยาวเต็มไปเลยสิ")
    // หุบ = วงกลม 56 ข้างปุ่มลอย · กาง/หุบ = ความกว้างไล่ไปทางซ้าย เนื้อหาชิดซ้ายถูกตัดตามความกว้าง
    return Positioned(
      left: 16.0,
      right: 20.0 + 56.0 + 10.0,
      bottom: bottom,
      child: ValueListenableBuilder<int?>(
        valueListenable: _erSpeakState,
        builder: (context, st, _) => LayoutBuilder(builder: (context, box) {
          final open = _open;
          final full = box.maxWidth;
          return Align(
            // หุบ = วงกลมชิดซ้าย · กางไปทางขวาจนถึงปุ่มลอย (ผู้ใช้ 2026-12-14 "ชิดซ้ายนะ")
            alignment: Alignment.centerLeft,
            child: AnimatedBuilder(
              animation: _show,
              builder: (context, child) {
                final v =
                    Curves.easeOutBack.transform(_show.value).clamp(0.0, 1.2);
                return Opacity(
                  opacity: _show.value.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0.0, 16.0 * (1.0 - _show.value)),
                    child: Transform.scale(
                        scale: 0.6 + 0.4 * v,
                        alignment: Alignment.centerLeft,
                        child: child),
                  ),
                );
              },
              // แตะที่ไหนก็ได้บนแถบ (นอกปุ่ม) = กาง/หุบ (ผู้ใช้ 2026-12-14 "กดเพื่อ toggle expand collapse")
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _open = !_open);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  width: open ? full : 56.0,
                  height: 56.0,
                  child: Material(
                    color: const Color(0xFF0B0F1A),
                    borderRadius: BorderRadius.circular(100.0),
                    elevation: 12.0,
                    shadowColor: const Color(0x80000000),
                    clipBehavior: Clip.antiAlias,
                    child: OverflowBox(
                      alignment: Alignment.centerLeft,
                      minWidth: full,
                      maxWidth: full,
                      child: SizedBox(
                        width: full,
                        height: 56.0,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6.0),
                          child: Row(children: [
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _open = !_open);
                              },
                              child: SizedBox(
                                width: 44.0,
                                height: 44.0,
                                child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      ValueListenableBuilder<double>(
                                        valueListenable: _erSpeakProg,
                                        builder: (context, pr, _) =>
                                            SizedBox.square(
                                          dimension: 44.0,
                                          child: CircularProgressIndicator(
                                            value: st == 0 ? null : pr,
                                            strokeWidth: 2.5,
                                            backgroundColor:
                                                const Color(0x33FFFFFF),
                                            color: const Color(0xFF9DB4FF),
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 34.0,
                                        height: 34.0,
                                        decoration: const BoxDecoration(
                                            color: Color(0xFF1F3FAE),
                                            shape: BoxShape.circle),
                                        child: Center(
                                          child: AnimatedBuilder(
                                            animation: _c,
                                            builder: (context, _) => Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  for (var i = 0; i < 4; i++)
                                                    Container(
                                                      width: 2.5,
                                                      margin: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 1.2),
                                                      height: st == 1
                                                          ? 4.0 +
                                                              9.0 *
                                                                  (0.5 +
                                                                      0.5 *
                                                                          math.sin((_c.value + i * 0.27) *
                                                                              math.pi *
                                                                              2))
                                                          : 4.0 + 3.0 * (i % 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.white
                                                            .withValues(
                                                                alpha: st == 1
                                                                    ? 1.0
                                                                    : 0.5),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(2.0),
                                                      ),
                                                    ),
                                                ]),
                                          ),
                                        ),
                                      ),
                                    ]),
                              ),
                            ),
                            const SizedBox(width: 10.0),
                            // กลาง: สถานะ + ข้อความที่อ่าน (บรรทัดเดียว)
                            Expanded(
                              child: AnimatedOpacity(
                                // กาง/หุบ: เนื้อหากลางจางเข้า-ออกตามความกว้าง
                                opacity: open ? 1.0 : 0.0,
                                duration: const Duration(milliseconds: 220),
                                child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          st == 2
                                              ? 'อ่านจบแล้ว'
                                              : st == 1
                                                  ? 'กำลังอ่านออกเสียง'
                                                  : 'กำลังเตรียมเสียง',
                                          maxLines: 1,
                                          style: _erTs(
                                              11.5, const Color(0xFF9DB4FF))),
                                      Text(_erSpeakText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: _erTs(13.5, Colors.white)),
                                    ]),
                              ),
                            ),
                            const SizedBox(width: 6.0),
                            AnimatedOpacity(
                              opacity: open ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 220),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (st == 2) ...[
                                      circleBtn(
                                          Icons.replay_rounded, _erSpeakReplay,
                                          bg: Colors.white,
                                          fg: const Color(0xFF0B0F1A)),
                                      const SizedBox(width: 6.0),
                                    ],
                                    circleBtn(
                                        st == 2
                                            ? Icons.close_rounded
                                            : Icons.stop_rounded, () {
                                      HapticFeedback.selectionClick();
                                      _erSpeakStop();
                                    }),
                                  ]),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// แถบเมนูตอนกดค้างเลือกข้อความ (แทน Copy / Select All ของระบบ) ผู้ใช้ 2026-12-14
/// "custom ตรง copy select all พวกนี้เป็น toolbar ของแอป"
/// แคปซูลขาว ขอบบาง เงานุ่ม · ไอคอนกรมท่า + ชื่อไทย · คั่นด้วยเส้นบาง
Widget _erSelToolbar(BuildContext context, SelectableRegionState st) {
  // ไม่มีข้อความเลือกอยู่ (ไม่มีคำสั่งคัดลอก) = ไม่แสดงแถบ (กันแถบค้างเหลือแต่ "ฟังเสียง")
  if (!st.contextMenuButtonItems
      .any((it) => it.type == ContextMenuButtonType.copy)) {
    return const SizedBox.shrink();
  }
  return _ErSelBar(st: st);
}

/// แถบเลือกข้อความ: คัดลอก | ฟังเสียง (เลือกทั้งหมด → ฟังเสียง ผู้ใช้ 2026-12-14)
/// คัดลอกแล้ว = ขั้นหนึ่งของแถบเดิม: แถบอยู่ที่เดิม หดเปลี่ยนเป็น "✓ คัดลอกแล้ว" แล้วค่อยปิด + ยกเลิกการเลือก
/// (ผู้ใช้ 2026-12-14 "feedback คัดลอกแล้วควรเป็น stage นึงของ modal copy ... ใส่ motion on change")
class _ErSelBar extends StatefulWidget {
  const _ErSelBar({required this.st});
  final SelectableRegionState st;
  @override
  State<_ErSelBar> createState() => _ErSelBarState();
}

class _ErSelBarState extends State<_ErSelBar> {
  bool _copied = false;
  // จุดยึดแถบตอนเปิด: คัดลอกแล้วแถบอยู่ที่เดิม
  late final TextSelectionToolbarAnchors _anchors =
      widget.st.contextMenuAnchors;

  void _copy() {
    final text = _erSelText;
    if (text.trim().isNotEmpty) Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
    setState(() => _copied = true);
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      widget.st.clearSelection();
      widget.st.hideToolbar();
    });
  }

  void _speak() {
    final text = _erSelText;
    widget.st.clearSelection();
    widget.st.hideToolbar();
    _erSpeakSel(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final tt = _erTs(13.0, Colors.white);
    Widget btn(IconData ic, String label, VoidCallback onTap, bool first) =>
        Container(
          decoration: first
              ? null
              : const BoxDecoration(
                  border: Border(
                      left: BorderSide(color: Color(0x33FFFFFF), width: 0.5))),
          // GestureDetector (ไม่ใช่ InkWell): แถบถูกถอดแล้วคีย์บอร์ดยังแจ้ง InkWell ที่ตายแล้ว = assert
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12.0, 7.0, 13.0, 7.0),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(ic, size: 16.0, color: Colors.white),
                const SizedBox(width: 5.0),
                Text(label, style: tt),
              ]),
            ),
          ),
        );
    final menu = Row(
        key: const ValueKey('menu'),
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.content_copy_rounded, 'คัดลอก', _copy, true),
          if (ErAi.can(ErAiPart.voice))
            btn(Icons.volume_up_rounded, 'ฟังเสียง', _speak, false),
        ]);
    final done = Padding(
      key: const ValueKey('done'),
      padding: const EdgeInsets.fromLTRB(12.0, 7.0, 14.0, 7.0),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        // เช็กเด้งเข้า
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 380),
          curve: Curves.elasticOut,
          builder: (context, v, child) =>
              Transform.scale(scale: v, child: child),
          child: Icon(Icons.check_circle_rounded, size: 16.0, color: _green),
        ),
        const SizedBox(width: 6.0),
        Text('คัดลอกแล้ว', style: tt),
      ]),
    );
    return TextSelectionToolbar(
      anchorAbove: _anchors.primaryAnchor,
      anchorBelow: _anchors.secondaryAnchor ?? _anchors.primaryAnchor,
      // โทน overlay: แคปซูลกรมท่าเข้มโปร่งเล็กน้อย ตัวขาว (ไม่บังข้อความรอบ ๆ มาก)
      toolbarBuilder: (context, child) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xE6101A3A),
          borderRadius: BorderRadius.circular(100.0),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33000A2E),
                blurRadius: 12.0,
                offset: Offset(0, 3)),
          ],
        ),
        child: Material(color: Colors.transparent, child: child),
      ),
      children: [
        // หด/ขยายนุ่ม ๆ + จางสลับเนื้อหา
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (c, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(
                    scale: Tween(begin: 0.9, end: 1.0).animate(a), child: c)),
            child: _copied ? done : menu,
          ),
        ),
      ],
    );
  }
}

/// แถบแท็บเมนูย่อยของขั้นในหน้ากรอกมือถือ (แบบแถบแท็บ CC/HPI): สูง 48 + เส้นคั่น
/// เนื้อหาเลื่อนเข้าใต้แถบ = เงาจางใต้แถบ (กฎแถบแท็บมือถือ)
/// ส่งค่าใหม่ให้ [builder] ช้าไปหนึ่งเฟรม: แอนิเมชันที่ขึ้นกับค่านี้เริ่มหลังเฟรมหนัก (สร้างหน้าใหม่)
/// จึงเล่นครบทุกเฟรม ไม่กระโดดถึงปลาย
class _PtNextFrame extends StatefulWidget {
  const _PtNextFrame({required this.value, required this.builder});
  final int value;
  final Widget Function(int value) builder;
  @override
  State<_PtNextFrame> createState() => _PtNextFrameState();
}

class _PtNextFrameState extends State<_PtNextFrame> {
  late int _v = widget.value;

  @override
  void didUpdateWidget(_PtNextFrame old) {
    super.didUpdateWidget(old);
    if (widget.value != _v) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.value != _v) setState(() => _v = widget.value);
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(_v);
}

class _PtWfTabsDelegate extends SliverPersistentHeaderDelegate {
  _PtWfTabsDelegate({required this.child});
  final Widget child;
  @override
  double get minExtent => 48.5;
  @override
  double get maxExtent => 48.5;
  @override
  Widget build(BuildContext context, double shrink, bool overlaps) =>
      Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: _panel,
              border: Border(bottom: BorderSide(color: _line, width: 0.5)),
            ),
            child: child,
          ),
        ),
        Positioned(
          left: 0.0,
          right: 0.0,
          bottom: -10.0,
          height: 10.0,
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: overlaps ? 1.0 : 0.0,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x141F2A44), Color(0x001F2A44)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ]);
  @override
  bool shouldRebuild(_PtWfTabsDelegate old) => true;
}

/// ตัวขับการสลับใบของการ์ดซ้อน: ทุก [every] เดินค่า t 0 → 1 แล้วเลื่อนใบหน้าไปใบถัดไป (r + 1)
/// [on] = false (กางอยู่/ใบเดียว/ลดการเคลื่อนไหว) = หยุดที่ t = 0
class _PtShuffle extends StatefulWidget {
  const _PtShuffle({required this.n, required this.on, required this.builder});
  final int n;
  final bool on;
  final Widget Function(int r, double t) builder;
  @override
  State<_PtShuffle> createState() => _PtShuffleState();
}

class _PtShuffleState extends State<_PtShuffle>
    with SingleTickerProviderStateMixin {
  static const every = Duration(milliseconds: 3200);
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 760));
  Timer? _timer;
  int _r = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(every, (_) {
      if (!mounted || !widget.on || _c.isAnimating) return;
      _c.forward(from: 0.0).then((_) {
        if (!mounted) return;
        setState(() => _r = (_r + 1) % math.max(widget.n, 1));
        _c.value = 0.0;
      });
    });
  }

  @override
  void didUpdateWidget(_PtShuffle old) {
    super.didUpdateWidget(old);
    if (!widget.on) {
      _c.value = 0.0;
      _r = 0;
    }
    if (_r >= widget.n) _r = 0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => widget.builder(_r, _c.value),
      );
}

/// ไอคอนปุ่ม AI: sparkle 3 ดวง ขยับ 3 มิติ + แสงวิ้ง วน 3.8 วิ ตาม Figma 1806:2
/// (ผู้ใช้ 2026-12-18 "ใน figma มันมี animation ด้วยนะ") คีย์เฟรมคัดจาก motion context ตรง ๆ
/// ข้อความล้วนจาก markdown ของ AI สำหรับลงฟอร์ม/คัดลอก: ตัด # และ ** คงขึ้นบรรทัดและขีดนำ
String _aiPlain(String src) => src
    .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
    .replaceAll('**', '')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();

/// แสดงคำตอบ AI แบบ Gemini (ผู้ใช้ 2026-12-18 "text format เหมือน gemini มี title bullet list ตาราง"):
/// # / ## / ### = หัวข้อ · "- " "* " "• " = จุดนำ (ย่อหน้า 2 ช่อง = ระดับย่อย) · "1. " = ลำดับ
/// | a | b | = ตาราง (แถวแรก = หัวตาราง · แถว |---| ข้าม) · --- = เส้นคั่น · **คำ** = เน้น
/// เนื้อความปกติบางกว่าคำเน้น (base w400 · strong/หัวข้อ w500 ผู้ใช้ "ลด font weight ของ message ที่ไม่ได้เน้น")
Widget _aiMdText(String src, TextStyle base, TextStyle strong) {
  List<InlineSpan> inline(String line, TextStyle st) {
    final out = <InlineSpan>[];
    final parts = line.split('**');
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      out.add(TextSpan(
          text: parts[i],
          style: i.isOdd ? st.copyWith(fontWeight: strong.fontWeight) : st));
    }
    return out;
  }

  final fs = base.fontSize ?? 15.0;
  final title = strong.copyWith(fontSize: fs + 2.0, height: 1.4);
  final sub = strong.copyWith(fontSize: fs + 1.0, height: 1.4);
  final lines = src.trim().split('\n');
  final rows = <Widget>[];
  var gap = false;
  void add(Widget w, {double top = 0.0}) {
    final t = rows.isEmpty ? 0.0 : (gap ? math.max(top, 10.0) : top);
    rows.add(t > 0 ? Padding(padding: EdgeInsets.only(top: t), child: w) : w);
    gap = false;
  }

  List<String> cells(String l) {
    var t = l.trim();
    if (t.startsWith('|')) t = t.substring(1);
    if (t.endsWith('|')) t = t.substring(0, t.length - 1);
    return [for (final c in t.split('|')) c.trim()];
  }

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trimRight();
    if (line.trim().isEmpty) {
      gap = true;
      continue;
    }
    // ตาราง: แถวติดกันที่ขึ้นต้นด้วย |
    if (line.trimLeft().startsWith('|')) {
      final tbl = <List<String>>[];
      while (i < lines.length && lines[i].trimLeft().startsWith('|')) {
        final r = cells(lines[i]);
        if (!r.every((c) => RegExp(r'^:?-{2,}:?$').hasMatch(c))) tbl.add(r);
        i++;
      }
      i--;
      if (tbl.isEmpty) continue;
      final n = tbl.map((r) => r.length).reduce(math.max);
      add(
          top: 8.0,
          ClipRRect(
            borderRadius: BorderRadius.circular(12.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Table(
                  defaultColumnWidth: const IntrinsicColumnWidth(),
                  border: const TableBorder(
                      horizontalInside:
                          BorderSide(color: Color(0xFFE8EAED), width: 0.5)),
                  children: [
                    for (final (ri, r) in tbl.indexed)
                      TableRow(
                        decoration: ri == 0
                            ? const BoxDecoration(color: Color(0xFFF1F3F4))
                            : null,
                        children: [
                          for (var c = 0; c < n; c++)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                  12.0, 8.0, 12.0, 8.0),
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 200.0),
                                child: Text.rich(TextSpan(
                                    children: inline(c < r.length ? r[c] : '',
                                        ri == 0 ? strong : base))),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ));
      continue;
    }
    if (RegExp(r'^\s*(-{3,}|\*{3,}|_{3,})\s*$').hasMatch(line)) {
      add(top: 8.0, const Divider(height: 1.0, thickness: 0.5, color: _line));
      continue;
    }
    final h = RegExp(r'^\s*(#{1,6})\s+').firstMatch(line);
    if (h != null) {
      final txt = line.substring(h.end).replaceAll('**', '');
      add(top: 14.0, Text(txt, style: h.group(1)!.length <= 2 ? title : sub));
      continue;
    }
    final b = RegExp(r'^(\s*)([-*•]|\d+[.)])\s+').firstMatch(line);
    if (b != null) {
      final lvl = (b.group(1)!.replaceAll('\t', '  ').length ~/ 2).clamp(0, 3);
      final mark = b.group(2)!;
      final num = RegExp(r'\d').hasMatch(mark);
      add(
          top: 4.0,
          Padding(
            padding: EdgeInsets.only(left: 20.0 * lvl),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: num ? 22.0 : 18.0,
                child: num
                    ? Text(mark.replaceAll(')', '.'), style: base)
                    : Padding(
                        // จุดกลางบรรทัดแรก
                        padding: EdgeInsets.only(top: fs * 0.62, left: 4.0),
                        child: Container(
                          width: lvl == 0 ? 5.0 : 4.5,
                          height: lvl == 0 ? 5.0 : 4.5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: lvl == 0 ? base.color : null,
                            border: lvl == 0
                                ? null
                                : Border.all(color: base.color ?? _ink),
                          ),
                        ),
                      ),
              ),
              Expanded(
                  child: Text.rich(
                      TextSpan(children: inline(line.substring(b.end), base)))),
            ]),
          ));
      continue;
    }
    add(top: 4.0, Text.rich(TextSpan(children: inline(line, base))));
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
}

/// ใบเตยพูดสุภาพแบบผู้หญิงเสมอ (ผู้ใช้ 2026-12-18 "ลงท้ายด้วย คะ ค่ะ ตลอด"):
/// แปลงคำลงท้ายผู้ชายที่ AI หลุดมา · คำถาม (ไหม/มั้ย/หรือเปล่า/อะไร…) = คะ · บอกเล่า = ค่ะ
String _baitoeyPolite(String t) {
  const ask =
      r'(ไหม|มั้ย|หรือเปล่า|หรือยัง|อะไร|ยังไง|อย่างไร|เท่าไร|เมื่อไร|ไหน|ใคร|หรือไม่)';
  return t
      .replaceAllMapped(RegExp(ask + r'\s*(ครับ|คับ)'), (m) => '${m[1]}คะ')
      .replaceAll(RegExp(r'(ครับ|คับ)(?=\s*\?)'), 'คะ')
      .replaceAll(RegExp(r'นะครับ'), 'นะคะ')
      .replaceAll(RegExp(r'ครับผม|ครับ'), 'ค่ะ')
      .replaceAll(RegExp(r'(?<![ก-๙])ผม(?=จะ|ขอ|ได้|ช่วย|คิด|ไม่|เห็น|แนะนำ)'),
          'ใบหม่อน');
}

/// ตัดคำรับลอย ๆ หน้าคำตอบ ("ค่ะ " "ได้ค่ะ ") ที่ AI ชอบขึ้นต้น (ผู้ใช้ 2026-12-18 เห็น "ค่ะ ใบเตยสรุป…")
String _baitoeyLead(String t) =>
    t.replaceFirst(RegExp(r'^\s*(ได้)?(ค่ะ|คะ|ครับ)[\s,!]+'), '');

/// ข้อความถาม-ตอบกับใบเตย
class _AiMsg {
  _AiMsg(this.q, {this.overview = false}) : qAt = DateTime.now();
  final String q;
  String? a;

  /// เวลาที่ถาม / ตอบ (ผู้ใช้ 2026-12-22 "แชท bubble ต้องมีระบุเวลาที่ถามและตอบด้วยสิ")
  /// ข้อความเก่าก่อนมีช่องนี้ = null ไม่แสดงเวลา
  DateTime? qAt;
  DateTime? aAt;
  bool err = false;

  /// ข้อความนี้ = การ์ด AI Overview (คำแนะนำ "สรุปภาพรวมผู้ป่วย") ไม่ถาม agent
  final bool overview;

  /// การ์ดจาก agent: facts (สรุปข้ามเมนู) · draft (ร่างช่องฟอร์มของเมนู) · doc (ร่างเอกสารข้อความ) · widget
  List<Map<String, dynamic>> cards = const [];

  /// เมนูที่เป็นแหล่งข้อมูลของคำตอบ (ชื่อจาก _ptAiMenus) · null = ข้อความเก่าก่อนมีช่องนี้
  List<String>? refs;

  /// การ์ดร่างที่ใส่ลงฟอร์มแล้ว (index → จำนวนช่องที่เติม)
  final Map<int, int> applied = {};
  final Set<int> copied = {};

  Map<String, dynamic> toJson() => {
        'q': q,
        'a': a,
        'err': err,
        'ov': overview,
        'cards': cards,
        'applied': {for (final e in applied.entries) '${e.key}': e.value},
        'copied': copied.toList(),
        'refs': refs,
        'qAt': qAt?.toIso8601String(),
        'aAt': aAt?.toIso8601String(),
      };
  static _AiMsg fromJson(Map m) =>
      _AiMsg('${m['q']}', overview: m['ov'] == true)
        ..a = m['a'] as String?
        ..err = m['err'] == true
        ..qAt = DateTime.tryParse('${m['qAt'] ?? ''}')
        ..aAt = DateTime.tryParse('${m['aAt'] ?? ''}')
        ..refs = m['refs'] is List ? [for (final x in m['refs']) '$x'] : null
        ..cards = [
          if (m['cards'] is List)
            for (final c in m['cards'] as List)
              if (c is Map) Map<String, dynamic>.from(c)
        ]
        ..applied.addAll({
          if (m['applied'] is Map)
            for (final e in (m['applied'] as Map).entries)
              int.tryParse('${e.key}') ?? 0: (e.value as num).toInt()
        })
        ..copied.addAll([
          if (m['copied'] is List)
            for (final x in m['copied'] as List) (x as num).toInt()
        ]);
}

/// แชตหนึ่งรอบ (session) ของผู้ป่วยคนหนึ่ง
class _AiSession {
  _AiSession(this.id, this.at, [List<_AiMsg>? msgs]) : msgs = msgs ?? [];
  final String id;

  /// ใช้งานล่าสุด (นับอายุ 7 วันจากตรงนี้)
  DateTime at;
  final List<_AiMsg> msgs;
}

/// ประวัติแชตใบเตย ต่อผู้ป่วย+บทบาท (_aovKey): เก็บสูงสุด 5 session · ลบที่ไม่ได้ใช้เกิน 7 วัน
/// (ผู้ใช้ 2026-12-18) เก็บถาวรใน SharedPreferences ปิดแอปแล้วยังอยู่
final Map<String, List<_AiSession>> _ptAiSessions = {};
const int _ptAiMaxSessions = 5;
const Duration _ptAiKeep = Duration(days: 7);
const String _ptAiPrefKey = 'baitoey_chat_v1';
bool _ptAiLoaded = false;

/// ตัด session ที่หมดอายุ (เกิน 7 วัน) และเกิน 5 อันล่าสุด
void _ptAiPrune() {
  final cut = DateTime.now().subtract(_ptAiKeep);
  for (final l in _ptAiSessions.values) {
    l.removeWhere((s) => s.at.isBefore(cut));
    l.sort((a, b) => b.at.compareTo(a.at));
    if (l.length > _ptAiMaxSessions) l.removeRange(_ptAiMaxSessions, l.length);
  }
  _ptAiSessions.removeWhere((_, l) => l.isEmpty);
}

Future<void> _ptAiLoad() async {
  if (_ptAiLoaded) return;
  _ptAiLoaded = true;
  try {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_ptAiPrefKey);
    if (raw == null) return;
    final m = jsonDecode(raw);
    if (m is! Map) return;
    for (final e in m.entries) {
      if (e.value is! List) continue;
      _ptAiSessions['${e.key}'] = [
        for (final s in e.value as List)
          if (s is Map)
            _AiSession('${s['id']}',
                DateTime.tryParse('${s['at']}') ?? DateTime.now(), [
              if (s['msgs'] is List)
                for (final x in s['msgs'] as List)
                  if (x is Map) _AiMsg.fromJson(x)
            ]),
      ];
    }
    _ptAiPrune();
  } catch (_) {}
}

void _ptAiSave() {
  _ptAiPrune();
  final m = {
    for (final e in _ptAiSessions.entries)
      e.key: [
        for (final s in e.value)
          if (s.msgs.any((x) => x.a != null || x.err || x.overview))
            {
              'id': s.id,
              'at': s.at.toIso8601String(),
              'msgs': [
                for (final x in s.msgs)
                  if (x.a != null || x.err || x.overview) x.toJson()
              ],
            }
      ]
  };
  SharedPreferences.getInstance()
      .then((sp) => sp.setString(_ptAiPrefKey, jsonEncode(m)))
      .catchError((_) => true);
}

/// อารมณ์ของ sparkle (แนวคิดจาก Notion AI โดย Buck ผู้ใช้ 2026-12-18 ให้ศึกษา):
/// ตัวช่วยมีหลายสถานะ เปลี่ยนกันลื่น ตื่นตัวแต่ไม่รบกวน ตามสิ่งที่ผู้ใช้ทำ
/// idle = โยกเบา · listen = กำลังพิมพ์ ดาวเอนเข้าหาข้อความ · think = รอคำตอบ ดาวพองทีละดวง + แสงวิ้งถี่
/// error = ดาวแตกกระจายแวบหนึ่งแล้วกลับเข้าที่
enum _AiMood { idle, listen, think, error }

class _AiSparkle extends StatefulWidget {
  const _AiSparkle({this.size = 24.0, this.mood});
  final double size;
  final ValueNotifier<_AiMood>? mood;
  @override
  State<_AiSparkle> createState() => _AiSparkleState();
}

/// คีย์เฟรม: (เวลา %, ค่า, easing ของช่วงที่เริ่มจากจุดนี้ 0 linear 1 ease-out 2 ease-in-out 3 ease-in)
typedef _Kf = List<(double, double, int)>;

class _AiSparkleState extends State<_AiSparkle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3800))
    ..repeat();

  // เด้งขึ้นครั้งเดียวตอนเข้า แล้วค้างเป็นท่า idle (ผู้ใช้ 2026-12-18 "motion should be idle
  // not going back to appearing") รอบถัดไปค่า scale 0.008 = 1 ดาวไม่หดหายอีก
  bool _idle = false;
  double _last = 0.0;
  // น้ำหนักของแต่ละอารมณ์ ค่อย ๆ ไล่เข้าหาเป้า (เปลี่ยนสถานะลื่น ไม่กระตุก)
  double _wL = 0.0, _wT = 0.0;
  final Stopwatch _sw = Stopwatch()..start();
  double? _errAt;
  _AiMood _prev = _AiMood.idle;
  void _tick() {
    final v = _c.value;
    if (!_idle && (v < _last || v > 0.30)) _idle = true;
    _last = v;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static const _curves = <Curve>[
    Curves.linear,
    Cubic(0.0, 0.0, 0.58, 1.0),
    Cubic(0.42, 0.0, 0.58, 1.0),
    Cubic(0.42, 0.0, 1.0, 1.0),
  ];

  static double _at(_Kf k, double p) {
    if (p <= k.first.$1) return k.first.$2;
    for (var i = 0; i < k.length - 1; i++) {
      final a = k[i], b = k[i + 1];
      if (p <= b.$1) {
        final t = _curves[a.$3].transform((p - a.$1) / (b.$1 - a.$1));
        return a.$2 + (b.$2 - a.$2) * t;
      }
    }
    return k.last.$2;
  }

  // ดวงใหญ่ / ดวงบน / ดวงล่าง: กรอบในพื้นที่ 512 (x, y, w, h)
  static const _rects = [
    (46.55, 124.55, 271.7, 279.5),
    (269.55, 45.55, 160.55, 163.15),
    (294.9, 322.55, 133.9, 137.15),
  ];
  static const _names = ['l', 'u', 'd'];

  static final List<
      ({_Kf rot, _Kf scale, _Kf ty, _Kf rx, _Kf ry, List<_Kf> sh})> _motion = [
    (
      rot: [
        (0, 0, 0),
        (2.105, 0, 1),
        (11.842, -0.087266, 2),
        (16.842, -0.019199, 2),
        (38.947, 0.045379, 2),
        (56.842, -0.034907, 2),
        (87.105, 0, 0),
        (100, 0, 0)
      ],
      scale: [
        (0, 0.008, 0),
        (2.105, 0.008, 1),
        (11.842, 1.07, 2),
        (16.842, 1, 2),
        (38.947, 1.027, 2),
        (56.842, 0.989, 2),
        (87.105, 1, 3),
        (97.368, 0.008, 0),
        (100, 0.008, 0)
      ],
      ty: [
        (0, 0, 0),
        (2.105, 0, 1),
        (11.842, -5.22, 2),
        (16.842, -3.24, 2),
        (38.947, -9, 2),
        (56.842, 2.16, 2),
        (87.105, -3.42, 2),
        (97.368, 0, 0),
        (100, 0, 0)
      ],
      rx: [
        (0, 0, 0),
        (2.105, 0, 1),
        (11.842, 0.227, 2),
        (17.895, 0.14, 2),
        (40.789, 0.384, 2),
        (65, -0.297, 2),
        (77.895, -0.122, 2),
        (86.053, 0, 0),
        (100, 0, 0)
      ],
      ry: [
        (0, 0, 0),
        (2.105, 0, 1),
        (11.842, -0.489, 2),
        (17.895, -0.314, 2),
        (40.789, -0.838, 2),
        (65, 0.593, 2),
        (77.895, 0.262, 2),
        (86.053, 0, 0),
        (100, 0, 0)
      ],
      sh: [
        [
          (0, 0, 0),
          (14.211, 0, 1),
          (17.368, 0.65, 2),
          (22.368, 0, 0),
          (50.263, 0, 1),
          (53.421, 0.65, 2),
          (58.421, 0, 0),
          (100, 0, 0)
        ],
        [
          (0, 0, 0),
          (17.763, 0, 1),
          (20.921, 0.88, 2),
          (25.921, 0, 0),
          (53.816, 0, 1),
          (56.974, 0.88, 2),
          (61.974, 0, 0),
          (100, 0, 0)
        ],
        [
          (0, 0, 0),
          (21.316, 0, 1),
          (24.474, 0.7, 2),
          (29.474, 0, 0),
          (57.368, 0, 1),
          (60.526, 0.7, 2),
          (65.526, 0, 0),
          (100, 0, 0)
        ],
      ],
    ),
    (
      rot: [
        (0, 0, 0),
        (7.632, 0, 1),
        (15.263, 0.087266, 2),
        (20.263, 0.019199, 2),
        (44.737, -0.045379, 2),
        (62.632, 0.034907, 2),
        (84.211, 0, 0),
        (100, 0, 0)
      ],
      scale: [
        (0, 0.008, 0),
        (7.632, 0.008, 1),
        (15.263, 1.09, 2),
        (20.263, 1, 2),
        (44.737, 1.027, 2),
        (62.632, 0.989, 2),
        (84.211, 1, 3),
        (94.474, 0.008, 0),
        (100, 0.008, 0)
      ],
      ty: [
        (0, 0, 0),
        (7.632, 0, 1),
        (15.263, -4.64, 2),
        (20.263, -2.88, 2),
        (44.737, -8, 2),
        (62.632, 1.92, 2),
        (84.211, -3.04, 2),
        (94.474, 0, 0),
        (100, 0, 0)
      ],
      rx: [
        (0, 0, 0),
        (7.632, 0, 1),
        (15.263, 0.191, 2),
        (21.053, 0.117, 2),
        (40.789, 0.323, 2),
        (65, -0.249, 2),
        (77.895, -0.103, 2),
        (86.053, 0, 0),
        (100, 0, 0)
      ],
      ry: [
        (0, 0, 0),
        (7.632, 0, 1),
        (15.263, -0.411, 2),
        (21.053, -0.264, 2),
        (40.789, -0.704, 2),
        (65, 0.498, 2),
        (77.895, 0.22, 2),
        (86.053, 0, 0),
        (100, 0, 0)
      ],
      sh: [
        [
          (0, 0, 0),
          (21.316, 0, 1),
          (24.474, 0.65, 2),
          (29.474, 0, 0),
          (56.316, 0, 1),
          (59.474, 0.65, 2),
          (64.474, 0, 0),
          (100, 0, 0)
        ],
        [
          (0, 0, 0),
          (24.868, 0, 1),
          (28.026, 0.88, 2),
          (33.026, 0, 0),
          (59.868, 0, 1),
          (63.026, 0.88, 2),
          (68.026, 0, 0),
          (100, 0, 0)
        ],
        [
          (0, 0, 0),
          (28.421, 0, 1),
          (31.579, 0.7, 2),
          (36.579, 0, 0),
          (63.421, 0, 1),
          (66.579, 0.7, 2),
          (71.579, 0, 0),
          (100, 0, 0)
        ],
      ],
    ),
    (
      rot: [
        (0, 0, 0),
        (12.895, 0, 1),
        (21.053, -0.087266, 2),
        (26.053, -0.019199, 2),
        (50.526, 0.045379, 2),
        (68.421, -0.034907, 2),
        (81.316, 0, 0),
        (100, 0, 0)
      ],
      scale: [
        (0, 0.008, 0),
        (12.895, 0.008, 1),
        (21.053, 1.08, 2),
        (26.053, 1, 2),
        (50.526, 1.027, 2),
        (68.421, 0.989, 2),
        (81.316, 1, 3),
        (91.579, 0.008, 0),
        (100, 0.008, 0)
      ],
      ty: [
        (0, 0, 0),
        (12.895, 0, 1),
        (21.053, -4.06, 2),
        (26.053, -2.52, 2),
        (50.526, -7, 2),
        (68.421, 1.68, 2),
        (81.316, -2.66, 2),
        (91.579, 0, 0),
        (100, 0, 0)
      ],
      rx: [
        (0, 0, 0),
        (12.895, 0, 1),
        (21.053, 0.17, 2),
        (26.842, 0.105, 2),
        (40.789, 0.288, 2),
        (65, -0.223, 2),
        (77.895, -0.092, 2),
        (86.053, 0, 0),
        (100, 0, 0)
      ],
      ry: [
        (0, 0, 0),
        (12.895, 0, 1),
        (21.053, -0.367, 2),
        (26.842, -0.236, 2),
        (40.789, -0.628, 2),
        (65, 0.445, 2),
        (77.895, 0.196, 2),
        (86.053, 0, 0),
        (100, 0, 0)
      ],
      sh: [
        [
          (0, 0, 0),
          (27.632, 0, 1),
          (30.789, 0.65, 2),
          (35.789, 0, 0),
          (62.105, 0, 1),
          (65.263, 0.65, 2),
          (70.263, 0, 0),
          (100, 0, 0)
        ],
        [
          (0, 0, 0),
          (31.184, 0, 1),
          (34.342, 0.88, 2),
          (39.342, 0, 0),
          (65.658, 0, 1),
          (68.816, 0.88, 2),
          (73.816, 0, 0),
          (100, 0, 0)
        ],
        [
          (0, 0, 0),
          (34.737, 0, 1),
          (37.895, 0.7, 2),
          (42.895, 0, 0),
          (69.211, 0, 1),
          (72.368, 0.7, 2),
          (77.368, 0, 0),
          (100, 0, 0)
        ],
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final s = widget.size, k = s / 512.0;
    Widget img(String n) => Image.asset('assets/images/er_ais_$n.png',
        width: s, height: s, gaplessPlayback: true);
    return RepaintBoundary(
      child: SizedBox(
        width: s,
        height: s,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final p = _c.value * 100.0;
            _tick();
            final mood = widget.mood?.value ?? _AiMood.idle;
            final now = _sw.elapsedMilliseconds / 1000.0;
            if (mood == _AiMood.error && _prev != _AiMood.error) _errAt = now;
            _prev = mood;
            _wL += ((mood == _AiMood.listen ? 1.0 : 0.0) - _wL) * 0.12;
            _wT += ((mood == _AiMood.think ? 1.0 : 0.0) - _wT) * 0.10;
            // error: 0 → 1 → 0 ใน 0.9 วิ
            final e = _errAt == null ? 1.0 : (now - _errAt!) / 0.9;
            final burst = e < 1.0 ? math.sin(math.pi * e) : 0.0;
            return Stack(children: [
              for (var i = 0; i < 3; i++)
                Builder(builder: (context) {
                  final m = _motion[i], r = _rects[i];
                  final sc = _at(
                      _idle
                          ? [
                              for (final f in m.scale)
                                (f.$1, f.$2 < 0.5 ? 1.0 : f.$2, f.$3)
                            ]
                          : m.scale,
                      p);
                  final cx = (r.$1 + r.$3 / 2) * k, cy = (r.$2 + r.$4 / 2) * k;
                  // think: ดาวพองไล่ทีละดวง (ใหญ่ → บน → ล่าง)
                  final ph = (now * 1.4 - i / 3.0) % 1.0;
                  final pulse = math.max(0.0, math.sin(2 * math.pi * ph));
                  final sc2 =
                      sc * (1.0 + 0.16 * _wT * pulse) * (1.0 - 0.3 * burst);
                  // error: กระเด็นออกจากกลางภาพ
                  final dx = (cx / k - 256.0), dy = (cy / k - 256.0);
                  final dl = math.max(1.0, math.sqrt(dx * dx + dy * dy));
                  final bx = dx / dl * 70.0 * burst * k,
                      by = dy / dl * 70.0 * burst * k;
                  // ความหนา 3 มิติ: ซ้อนชั้นผิวข้าง (สีข้างจาก Figma ฟ้า→ม่วงเข้ม) จากหลังถึงหน้า
                  // ครึ่งความหนาในพื้นที่ 512 = 32 / 20 / 17 ตาม translateZ ของหน้าดวง
                  final half = [32.0, 20.0, 17.0][i] * k;
                  final base = Matrix4.translationValues(
                      cx + bx + 14.0 * k * _wL, cy + by + _at(m.ty, p) * k, 0.0)
                    ..multiply(
                        Matrix4.identity()..setEntry(3, 2, 1 / (700.0 * k)))
                    ..rotateZ(_at(m.rot, p) +
                        0.2 * _wT * math.sin(2 * math.pi * ph) +
                        0.7 * burst * (i.isEven ? 1 : -1))
                    ..scale(sc2, sc2, sc2)
                    ..rotateX(_at(m.rx, p) + 0.12 * _wL)
                    ..rotateY(_at(m.ry, p) - 0.5 * _wL);
                  Widget at(double z, Widget child) => Transform(
                      transform: base.clone()..translate(-cx, -cy, z),
                      child: child);
                  // หันหลังเข้าหาจอเมื่อไหร่ (cos ของมุมรวม < 0) ให้วาดกลับลำดับ
                  final front =
                      math.cos(_at(m.rx, p)) * math.cos(_at(m.ry, p)) >= 0;
                  const n = 10;
                  final sides = [
                    for (var q = 0; q < n; q++)
                      at(-half + 2 * half * q / (n - 1),
                          img('${_names[i]}_side')),
                  ];
                  final face = at(
                      -half - 0.01,
                      Stack(children: [
                        img('${_names[i]}_face'),
                        for (var j = 0; j < 3; j++)
                          // think: แสงวิ้งตามจังหวะพอง (ถี่กว่าปกติ)
                          if (math.max(_at(m.sh[j], p),
                                  _wT * 0.8 * pulse * (j == 1 ? 1.0 : 0.5)) >
                              0.01)
                            Opacity(
                                opacity: math
                                    .max(
                                        _at(m.sh[j], p),
                                        _wT *
                                            0.8 *
                                            pulse *
                                            (j == 1 ? 1.0 : 0.5))
                                    .clamp(0.0, 1.0),
                                child: img('${_names[i]}_sh${j + 1}')),
                      ]));
                  return Stack(
                      children:
                          front ? [...sides.reversed, face] : [face, ...sides]);
                }),
            ]);
          },
        ),
      ),
    );
  }
}

/// สถานะ "กำลังคิด" ในแชต AI (ผู้ใช้ 2026-12-18 "เหมือนคุณตอนกำลังคิด"): sparkle ท่า think
/// + ข้อความขั้นที่กำลังทำ เปลี่ยนทุก ~1.8 วิ มีแสงไล่ผ่านตัวอักษร + เวลาที่ผ่านไป
class _AiThinking extends StatefulWidget {
  const _AiThinking(
      {super.key,
      required this.phases,
      required this.style,
      this.writing = false});
  final List<String> phases;
  final TextStyle style;

  /// กำลังร่างเอกสาร/ฟอร์ม = ไอคอนเขียนเอกสาร (ผู้ใช้ 2026-12-18) แทน Star of Life
  final bool writing;
  @override
  State<_AiThinking> createState() => _AiThinkingState();
}

class _AiThinkingState extends State<_AiThinking>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();
  final Stopwatch _sw = Stopwatch()..start();
  final ValueNotifier<_AiMood> _mood = ValueNotifier(_AiMood.think);

  @override
  void dispose() {
    _c.dispose();
    _mood.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        // ตรงตำแหน่งเดียวกับรูปโปรไฟล์ของคำตอบ (บน 16 · กล่อง 26) ให้เปลี่ยนเป็นคำตอบได้ต่อเนื่อง
        padding: const EdgeInsets.only(top: 16.0),
        child: Row(children: [
          // รูป Star of Life ของ ER แทน sparkle (ผู้ใช้ 2026-12-18 "เอา shape ER มาใช้")
          SizedBox.square(
            dimension: 26.0,
            child: Center(
              child: widget.writing
                  ? const _AiWriteThink(size: 26.0)
                  : const _AiStarThink(size: 22.0),
            ),
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final secs = _sw.elapsed.inMilliseconds / 1000.0;
                // ขั้นสุดท้ายค้างไว้จนได้คำตอบ ไม่วนกลับไปขั้นแรก
                final k =
                    math.min((secs / 1.8).floor(), widget.phases.length - 1);
                final base = widget.style.color ?? const Color(0xFF6B7280);
                final t = _c.value;
                return Row(children: [
                  Flexible(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                              position: Tween(
                                      begin: const Offset(0.0, 0.4),
                                      end: Offset.zero)
                                  .animate(a),
                              child: child)),
                      child: ShaderMask(
                        key: ValueKey(k),
                        blendMode: BlendMode.srcIn,
                        // แสงไล่จากซ้ายไปขวาผ่านตัวอักษร
                        shaderCallback: (r) => LinearGradient(
                          colors: [
                            base,
                            base,
                            const Color(0xFF8E7CF0),
                            base,
                            base
                          ],
                          stops: [
                            0.0,
                            (t * 1.6 - 0.45).clamp(0.0, 1.0),
                            (t * 1.6 - 0.25).clamp(0.0, 1.0),
                            (t * 1.6 - 0.05).clamp(0.0, 1.0),
                            1.0
                          ],
                        ).createShader(r),
                        child: Text('${widget.phases[k]}…',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: widget.style),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Text('${secs.floor()} วิ',
                      style: widget.style
                          .copyWith(color: base.withValues(alpha: 0.6))),
                ]);
              },
            ),
          ),
        ]),
      );
}

/// สถานะกำลังคิดของใบเตย: Star of Life (เส้นเดียวกับหน้า login/ภาพรวม _erStarPath)
/// หมุนทีละแขน 60° แบบหยุดจังหวะ · พื้นไล่ฟ้า→ม่วงหายใจ · แสงวิ่งรอบขอบดาว
class _AiStarThink extends StatefulWidget {
  const _AiStarThink({this.size = 24.0});
  final double size;
  @override
  State<_AiStarThink> createState() => _AiStarThinkState();
}

class _AiStarThinkState extends State<_AiStarThink>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 5400))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) =>
                CustomPaint(painter: _AiStarThinkPainter(_c.value)),
          ),
        ),
      );
}

class _AiStarThinkPainter extends CustomPainter {
  _AiStarThinkPainter(this.v);
  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    // 6 จังหวะต่อรอบ: แต่ละจังหวะหมุน 60° (ease) แล้วค้าง
    final beat = v * 6.0, k = beat.floor(), f = beat - k;
    final turn =
        (k + Curves.easeInOutCubic.transform((f / 0.45).clamp(0.0, 1.0))) *
            math.pi /
            3;
    final pulse = 0.92 + 0.08 * math.sin(v * math.pi * 12);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(turn);
    canvas.scale(pulse);
    canvas.translate(-c.dx, -c.dy);
    final r = Offset.zero & size;
    final path = _erStarPath(r.deflate(size.width * 0.04));
    canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            // จานสีใบหม่อน (ผู้ใช้ 2026-12-18): เขียวใบไม้ → ฟ้า (ชุดเดียวกับป้าย AI Assistant)
            colors: [Color(0xFF5CC27F), Color(0xFF47A6C8), Color(0xFF3F86E8)],
          ).createShader(r));
    // แสงวิ่งรอบขอบ
    final m = path.computeMetrics().first;
    final len = m.length, start = (v * 3 % 1.0) * len, seg = len * 0.22;
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.07
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.85);
    canvas.drawPath(m.extractPath(start, math.min(len, start + seg)), glow);
    if (start + seg > len) {
      canvas.drawPath(m.extractPath(0.0, start + seg - len), glow);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AiStarThinkPainter old) => old.v != v;
}

/// สถานะกำลังร่างเอกสาร: ไอคอนเอกสาร+ดินสอลายเส้นมือ (Figma 1906:236 ผู้ใช้ 2026-12-18)
/// บรรทัดปรากฏซ้าย→ขวาทีละเส้น ดินสอเลื่อนตามปลายบรรทัดที่กำลังเขียน (สั่นนิด ๆ) · ครบแล้วค้าง จางแล้ววนใหม่
class _AiWriteThink extends StatefulWidget {
  const _AiWriteThink({this.size = 26.0});
  final double size;
  @override
  State<_AiWriteThink> createState() => _AiWriteThinkState();
}

class _AiWriteThinkState extends State<_AiWriteThink>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600))
    ..repeat();

  // บรรทัดในกรอบภาพ (สัดส่วน 0..1): ซ้าย ขวา กลางแนวตั้ง
  static const _lines = [
    (0.161, 0.627, 0.340),
    (0.161, 0.576, 0.470),
    (0.159, 0.478, 0.590),
  ];

  // ปลายไส้ดินสอในภาพเดิม
  static const _tip = (0.476, 0.854);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    Widget img(String n) => Image.asset('assets/images/er_docw2_$n.png',
        width: s, height: s, gaplessPlayback: true);
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: s,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final v = _c.value;
            // 0–0.75 เขียน 3 บรรทัด · 0.75–0.88 ค้าง · 0.88–1 จาง
            final w = (v / 0.75).clamp(0.0, 1.0) * 3.0;
            final fade = v < 0.88 ? 1.0 : (1.0 - (v - 0.88) / 0.12);
            var head = Offset(_lines[0].$1, _lines[0].$3);
            final kids = <Widget>[img('outline')];
            for (var i = 0; i < 3; i++) {
              final f = Curves.easeInOut.transform((w - i).clamp(0.0, 1.0));
              if (f <= 0.0) break;
              final (l, r, y) = _lines[i];
              final x = l + (r - l) * f;
              head = Offset(x, y);
              kids.add(ClipRect(
                clipper: _RectClip(Rect.fromLTRB(0, 0, s * x + 1.0, s)),
                child: Opacity(opacity: fade, child: img('l${i + 1}')),
              ));
            }
            // ดินสอ: ปลายไส้อยู่ที่หัวบรรทัด · สั่นขึ้นลงตอนเขียน · ค้าง/จาง = ยกขึ้นเล็กน้อย
            final writing = v < 0.75;
            final wob = writing ? math.sin(v * math.pi * 40) * 0.012 : -0.03;
            final dx = (head.dx - _tip.$1) * s,
                dy = (head.dy + 0.03 + wob - _tip.$2) * s;
            kids.add(Transform.translate(
                offset: Offset(dx, dy), child: img('pencil')));
            return Stack(clipBehavior: Clip.none, children: kids);
          },
        ),
      ),
    );
  }
}

class _RectClip extends CustomClipper<Rect> {
  const _RectClip(this.r);
  final Rect r;
  @override
  Rect getClip(Size size) => r;
  @override
  bool shouldReclip(_RectClip old) => old.r != r;
}

/// คำตอบใบเตยค่อย ๆ ปรากฏจากบนลงล่าง (ขอบนุ่มไล่ลง 1.1 วิ) · คำตอบเก่าแสดงทันที
class _AiReveal extends StatefulWidget {
  const _AiReveal(
      {super.key, required this.child, required this.animate, this.onDone});
  final Widget child;
  final bool animate;
  final VoidCallback? onDone;
  @override
  State<_AiReveal> createState() => _AiRevealState();
}

class _AiRevealState extends State<_AiReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      value: widget.animate ? 0.0 : 1.0);

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _c.forward().whenComplete(() => widget.onDone?.call());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          if (_c.value >= 1.0) return child!;
          final p = Curves.easeOutCubic.transform(_c.value);
          return ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: const [Colors.black, Colors.black, Colors.transparent],
              stops: [
                0.0,
                (p * 1.2 - 0.2).clamp(0.0, 1.0),
                (p * 1.2).clamp(0.0, 1.0)
              ],
            ).createShader(r),
            child: child,
          );
        },
      );
}

/// แถวที่ปัดซ้ายแล้วเผยปุ่ม "ลบ" สีแดงด้านขวา (แบบ iOS) · ปัดกลับ/แตะที่อื่น = ปิด
class _SwipeDelete extends StatefulWidget {
  const _SwipeDelete(
      {super.key,
      required this.child,
      required this.onDelete,
      required this.label});
  final Widget child;
  final VoidCallback onDelete;
  final Widget label;
  @override
  State<_SwipeDelete> createState() => _SwipeDeleteState();
}

class _SwipeDeleteState extends State<_SwipeDelete>
    with SingleTickerProviderStateMixin {
  static const double _w = 84.0;
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 220));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _settle(bool open) =>
      _c.animateTo(open ? 1.0 : 0.0, curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: (d) =>
            _c.value = (_c.value - d.delta.dx / _w).clamp(0.0, 1.0),
        onHorizontalDragEnd: (d) => _settle(
            (d.primaryVelocity ?? 0.0) < -200.0 ||
                (_c.value > 0.45 && (d.primaryVelocity ?? 0.0) <= 200.0)),
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, child) => Stack(children: [
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: () {
                      _settle(false);
                      widget.onDelete();
                    },
                    child: Container(
                      width: _w * math.max(_c.value, 0.001),
                      color: _red,
                      alignment: Alignment.center,
                      child: _c.value < 0.5 ? null : widget.label,
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(-_w * _c.value, 0.0),
                child: GestureDetector(
                  // เปิดค้างอยู่: แตะแถว = ปิดก่อน (ไม่เปิดแชต)
                  onTap: _c.value > 0.0 ? () => _settle(false) : null,
                  child: AbsorbPointer(absorbing: _c.value > 0.0, child: child),
                ),
              ),
            ]),
            child: widget.child,
          ),
        ),
      );
}

/// เวลาบน bubble แชต: วันนี้ = "14:05 น." · วันอื่น = "21 ธ.ค. 14:05 น."
String _ptAiTime(DateTime t) {
  const mo = [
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
    'ธ.ค.'
  ];
  final hm = _clock(
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
  final n = DateTime.now();
  final today = n.year == t.year && n.month == t.month && n.day == t.day;
  return today ? hm : '${t.day} ${mo[t.month - 1]} $hm';
}

/// แท็บที่เลือกในการ์ดร่างแบบมีแท็บ ('<คำตอบ>-<ลำดับการ์ด>' → ชื่อระบบ)
final Map<String, String> _ptAiDraftTab = {};

/// ใบเตยแบบ flat เต็มตัว (Figma 1899:68 ภาพ vector เรนเดอร์เป็น PNG 3 แบบ: ตาเปิด/ปิดครึ่ง/ปิด)
/// idle วน 4.2 วิ: ลอยขึ้นลงเบา ๆ · โยกตัวรอบเท้า ±1.2° · กะพริบตา 2 ครั้งต่อรอบ
/// พื้นแผ่นแชตใบเตย: mesh gradient เรียบ ๆ จากจานสีของตัวใบเตย (เขียวใบเตยเป็นสีเด่น)
/// เข้มด้านบนรอบตัวละคร จางเป็นขาวด้านล่าง ไม่รบกวนตัวหนังสือ · นิ่ง ไม่ขยับ
class _AiMeshBg extends StatelessWidget {
  const _AiMeshBg({this.card = false});

  /// การ์ดเตี้ย (หน้าตั้งค่า ผู้ช่วย AI): สีชุดเดียวกันแต่เต็มใบ ไม่จางเป็นขาวด้านล่าง
  /// ให้แถบสวิตช์สีขาวแยกจากพื้น (ผู้ใช้ 2026-12-25 "ปรับสีการ์ดนี้ตามสีใน ai chat")
  final bool card;
  @override
  Widget build(BuildContext context) {
    Widget blob(Alignment at, Color c, double r) => Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: at,
                radius: r,
                colors: [c, c.withValues(alpha: 0.0)],
              ),
            ),
          ),
        );
    if (card) {
      // เส้นไล่เดียว ไม่ซ้อนวงสี: วงซ้อนกันบนการ์ดเล็กแล้วออกเทาขุ่น
      return const IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFD3EFD2),
                Color(0xFFF4F5E2),
                Color(0xFFFCEEE2),
                Color(0xFFF0EFF8),
                Color(0xFFD8E5FC),
              ],
              stops: [0.0, 0.32, 0.56, 0.74, 1.0],
            ),
          ),
        ),
      );
    }
    return IgnorePointer(
      child: Stack(children: [
        const Positioned.fill(child: ColoredBox(color: _ptWhite)),
        // จานสีจากตัวใบเตย (ผู้ใช้ 2026-12-18): เขียวใบเตย (ใบไม้บนหมวก) = สีเด่น
        // ฟ้า (ขอบหมวก/ชุด) · พีช (ผิว) · เหลืองนวล (เกสรดอกไม้) อ่อนมาก
        // ลดความเข้ม (ผู้ใช้ 2026-12-18 "ลด intense gradient") ประมาณครึ่งหนึ่ง
        blob(const Alignment(-0.95, -0.95), const Color(0x8CD6F0D4), 0.95),
        blob(const Alignment(0.95, -0.85), const Color(0x8CDCE8FC), 0.85),
        blob(const Alignment(0.15, -0.35), const Color(0x66FFEBDC), 0.7),
        blob(const Alignment(-0.55, -0.1), const Color(0x4DFFF4CF), 0.5),
        // ล่างกลับเป็นขาว: อ่านคำตอบและช่องพิมพ์ชัด
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00FFFFFF), Color(0x00FFFFFF), _ptWhite],
                stops: [0.0, 0.45, 0.8],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// เล่นเฟรมจาก sprite sheet (แอนิเมชันใน Figma ที่เรนเดอร์เป็นภาพ) วนตาม duration
/// cols = จำนวนช่องต่อแถว · cell = ขนาดช่องในภาพ (px) · แสดงเต็ม width × height
class _AiSprite extends StatefulWidget {
  const _AiSprite(
      {super.key,
      required this.asset,
      required this.cols,
      required this.rows,
      required this.frames,
      required this.cellW,
      required this.cellH,
      required this.ms,
      required this.width,
      required this.height});
  final String asset;
  final int cols, rows, frames, ms;
  final double cellW, cellH, width, height;
  @override
  State<_AiSprite> createState() => _AiSpriteState();
}

class _AiSpriteState extends State<_AiSprite>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: widget.ms))
    ..repeat();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(AssetImage(widget.asset), context);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final kx = w.width / w.cellW, ky = w.height / w.cellH;
    return RepaintBoundary(
      child: SizedBox(
        width: w.width,
        height: w.height,
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final f = (_c.value * w.frames).floor() % w.frames;
              return OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: 0.0,
                minHeight: 0.0,
                maxWidth: double.infinity,
                maxHeight: double.infinity,
                child: Transform.translate(
                  offset: Offset(-(f % w.cols) * w.cellW * kx,
                      -(f ~/ w.cols) * w.cellH * ky),
                  child: Image.asset(w.asset,
                      width: w.cols * w.cellW * kx,
                      height: w.rows * w.cellH * ky,
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.medium),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// รูปโปรไฟล์ใบเตยบนหัวแชต: รอคำตอบ = ท่าคิด (Figma 1908:2 "Nurse · Thinking" ผู้ใช้ 2026-12-18)
/// หัวหันมองขึ้นขวาแล้วก้มลงซ้าย ตาเหลือบตาม กะพริบ วน 3.4 วิ · เฟรมจากแอนิเมชันใน Figma (เรนเดอร์ 20 fps)
/// เป็น sprite sheet 10 × 7 ช่อง ช่องละ 144 px (68 เฟรม) · ไม่ได้คิด = รูปโปรไฟล์ปกติ · สลับแบบจางข้าม
class _AiThinkAvatar extends StatefulWidget {
  const _AiThinkAvatar({required this.size, required this.mood});
  final double size;
  final ValueNotifier<_AiMood> mood;
  @override
  State<_AiThinkAvatar> createState() => _AiThinkAvatarState();
}

class _AiThinkAvatarState extends State<_AiThinkAvatar>
    with SingleTickerProviderStateMixin {
  static const _sheet = 'assets/images/er_baitoey_think.png';
  static const _cols = 10, _frames = 68, _cell = 144.0;
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3400));

  @override
  void initState() {
    super.initState();
    widget.mood.addListener(_sync);
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // โหลดภาพไว้ก่อน ไม่ให้ว่างแวบแรกตอนเริ่มคิด
    precacheImage(const AssetImage(_sheet), context);
  }

  void _sync() {
    final on = widget.mood.value == _AiMood.think;
    if (on && !_c.isAnimating) {
      _c.repeat();
    } else if (!on && _c.isAnimating) {
      _c.stop();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.mood.removeListener(_sync);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.mood.value == _AiMood.think;
    final k = widget.size / _cell;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      child: !on
          ? _AiAvatar(key: const ValueKey('av'), size: widget.size)
          : Container(
              key: const ValueKey('think'),
              width: widget.size,
              height: widget.size,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFDCE8FC), Color(0xFFE9E1FB)],
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) {
                  final f = (_c.value * _frames).floor() % _frames;
                  final col = f % _cols, row = f ~/ _cols;
                  return OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: 0.0,
                    minHeight: 0.0,
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: Transform.translate(
                      offset: Offset(-col * _cell * k, -row * _cell * k),
                      child: Image.asset(_sheet,
                          width: _cols * _cell * k,
                          height: 7 * _cell * k,
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.medium),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

/// ใบหม่อนเต็มตัว idle / ท่าคิด · สลับท่าแบบหันหน้าไปจริง (er_baimon_figure.dart)
class _BmFigure extends StatelessWidget {
  const _BmFigure({this.height = 180.0, this.thinking = false});
  final double height;
  final bool thinking;

  @override
  Widget build(BuildContext context) =>
      ErBaimonFigure(height: height, thinking: thinking);
}

/// ป้ายประกาย AI ห้อยมุมรูปใบหม่อน (แถบหัวแท็บเล็ต = ซ้ายล่าง · ปุ่มมือถือ = ขวาล่าง)
class _AiSparkBadge extends StatelessWidget {
  const _AiSparkBadge({this.size = 18.0});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _ptWhite,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFD6E4DA), width: 0.5),
        ),
        child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => const LinearGradient(
              colors: [Color(0xFF2E9E5B), Color(0xFF2F6FE0)]).createShader(r),
          child: Icon(Icons.auto_awesome_rounded,
              size: size * 2 / 3, color: Colors.white),
        ),
      );
}

/// ปุ่มใบหม่อนมุมซ้ายล่างมือถือ: วงกลมเป็นฉากหลัง หมวกและใบไม้ล้นพ้นขอบบน ช่วงไหล่ตัดตามวง
/// (ผู้ใช้ 2026-12-22 "เอาให้ใบหม่อนส่วนหัวล้นออกมาได้")
class _AiPopAvatar extends StatelessWidget {
  const _AiPopAvatar({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    // ภาพเต็มตัว: หัวกว้าง 68% ของวง เหลือที่ว่างรอบตัว หมวกพ้นขอบบนเล็กน้อย เสื้อเต็มก้นวง
    // (ผู้ใช้ 2026-12-22 "ลดใบหม่อนคือ size ทั้งตัว มันคับ circle เกินไป")
    // ในช่อง sprite 225 x 450: หัวกว้าง 172 กึ่งกลาง x 117 ยอดหมวก y 10
    final k = size * 0.68 / 172.0;
    final left = size / 2 - 117.0 * k, top = -size * 0.11 - 10.0 * k;
    return SizedBox.square(
      dimension: size,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _panel, width: 2.0),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFC9DCFB), Color(0xFFDDD3F8)],
              ),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x1F000A2E),
                    blurRadius: 16.0,
                    offset: Offset(0.0, 4.0)),
              ],
            ),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          child: ClipPath(
            clipper: _AiPopClip(circle: size, at: Offset(-left, -top)),
            child: _AiSprite(
                asset: 'assets/images/er_baitoey_idle_body.png',
                cols: 10,
                rows: 4,
                frames: 40,
                cellW: 225.0,
                cellH: 450.0,
                ms: 2000,
                width: 225.0 * k,
                height: 450.0 * k),
          ),
        ),
        // ผู้ใช้ 2026-12-22 "เพิ่มห้อย AI sparkle ด้วย" แล้ว "ห้อยขวาล่าง"
        const Positioned(
            right: -6.0, bottom: -4.0, child: _AiSparkBadge(size: 26.0)),
      ]),
    );
  }
}

/// ตัดเป็นรูปตัว U: ครึ่งล่างตามวงใน (เว้นขอบขาว) ครึ่งบนตั้งตรงขึ้นไปจนพ้นหมวก ต่อกันเนียนไม่มีรอยหยัก
class _AiPopClip extends CustomClipper<Path> {
  const _AiPopClip({required this.circle, required this.at});
  final double circle;

  /// มุมซ้ายบนของวงในพิกัดของภาพ
  final Offset at;

  @override
  Path getClip(Size size) {
    final r = circle / 2 - 2.0;
    final c = at + Offset(circle / 2, circle / 2);
    return Path.combine(
      PathOperation.union,
      Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      // เว้นบน 0.8: กันเส้นจางจากช่องข้างเคียงของ sprite
      Path()..addRect(Rect.fromLTRB(c.dx - r, 0.8, c.dx + r, c.dy)),
    );
  }

  @override
  bool shouldReclip(_AiPopClip old) => old.circle != circle || old.at != at;
}

/// รูปโปรไฟล์ใบเตย: หน้าตรงในวงกลมพื้นฟ้าม่วงอ่อน (หัวแชต + chat bar)
/// idle (ผู้ใช้ 2026-12-18 "ยังไม่เอา idle มาใส่"): แอนิเมชัน idle ของ Figma 1899:68
class _AiAvatar extends StatefulWidget {
  const _AiAvatar({super.key, this.size = 32.0, this.badge = false});
  final double size;

  /// sparkle เล็กห้อยมุมขวาล่าง บอกว่าเป็น AI (ผู้ใช้ 2026-12-18)
  final bool badge;
  @override
  State<_AiAvatar> createState() => _AiAvatarState();
}

class _AiAvatarState extends State<_AiAvatar> {
  @override
  Widget build(BuildContext context) {
    final size = widget.size, badge = widget.badge;
    // idle จาก Figma 1899:68 (หันหัว 3D เหลือบตา วน 2 วิ) เรนเดอร์ 20 fps ตัดเฉพาะหัว กรอบเดียวกับท่าคิด
    final face = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDCE8FC), Color(0xFFE9E1FB)],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: _AiSprite(
          asset: 'assets/images/er_baitoey_idle_av.png',
          cols: 10,
          rows: 4,
          frames: 40,
          cellW: 144.0,
          cellH: 144.0,
          ms: 2000,
          width: size,
          height: size),
    );
    if (!badge) return face;
    final b = size * 0.46;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [
        face,
        Positioned(
          right: -b * 0.18,
          bottom: -b * 0.12,
          child: Container(
            width: b,
            height: b,
            padding: EdgeInsets.all(b * 0.14),
            decoration: BoxDecoration(
              color: _ptWhite,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                    color: Color(0x1F000A2E),
                    blurRadius: 4.0,
                    offset: Offset(0.0, 1.0)),
              ],
            ),
            child: Image.asset('assets/images/er_ai_sparkle.png'),
          ),
        ),
      ]),
    );
  }
}

/// เพศของผู้ป่วย 'หญิง' / 'ชาย' · เคสไม่มีข้อมูลเพศ = ดูจากคำนำหน้าชื่อ · '' = ไม่รู้ (ไม่เดา)
/// (ผู้ใช้ 2026-12-24: นางสาวขึ้นสัญลักษณ์ผู้ชาย)
String _sexOf(String hn) {
  final s = erCaseOf(hn).sex;
  if (s.contains('หญิง')) return 'หญิง';
  if (s.contains('ชาย')) return 'ชาย';
  final n = _patients.where((p) => p.hn == hn).firstOrNull?.name.trim() ?? '';
  if (RegExp(r'^(นาง|น\.ส\.|ด\.ญ\.|เด็กหญิง)').hasMatch(n)) return 'หญิง';
  if (RegExp(r'^(นาย|ด\.ช\.|เด็กชาย)').hasMatch(n)) return 'ชาย';
  return '';
}

/// รูปหน้าผู้ป่วย · ผู้ป่วยที่ยังไม่รู้ว่าเป็นใคร (รอระบุตัวตน) = รูปเงาคน
/// ไม่ใช่รูปสุ่มของคนอื่น (ผู้ใช้ 2026-12-23) · รู้ตัวแล้ว = รูปเดียวกับที่เห็นตอนค้นหา
Widget _facePic(String hn,
    {BoxFit? fit,
    double? width,
    double? height,
    ImageErrorWidgetBuilder? errorBuilder}) {
  // ไม่มีข้อมูลผู้ป่วยเลย หรือยังไม่ระบุตัวตน = รูปเงาคน ไม่ใช้รูปคนอื่น
  if (erNewCases[hn]?.ageLabel != null ||
      (erCases[hn] == null && erNewCases[hn] == null)) {
    return SizedBox(
      width: width,
      height: height,
      child: ColoredBox(
        color: _panelSoft,
        child: LayoutBuilder(
          builder: (_, box) => Center(
            child: Icon(Icons.person_rounded,
                size: box.biggest.isFinite
                    ? box.biggest.shortestSide * 0.66
                    : 24.0,
                color: _ink3),
          ),
        ),
      ),
    );
  }
  final known = _mciPeople.where((x) => x.hn == hn).firstOrNull?.photo;
  return Image.asset(known ?? _faceUrl(hn),
      fit: fit, width: width, height: height, errorBuilder: errorBuilder);
}

/// ชิปในแถบเลื่อนแนวนอน: ถูกเลือกแล้ว = เลื่อนแถบให้เห็นเต็มชิป (เลื่อนเฉพาะแถบนี้ ไม่ขยับหน้า)
class _ShowWhenOn extends StatefulWidget {
  const _ShowWhenOn({required this.on, required this.child});
  final bool on;
  final Widget child;

  @override
  State<_ShowWhenOn> createState() => _ShowWhenOnState();
}

class _ShowWhenOnState extends State<_ShowWhenOn> {
  void _show() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final ro = context.findRenderObject();
        if (ro == null) return;
        Scrollable.maybeOf(context)?.position.ensureVisible(ro,
            alignment: 0.5,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic);
      });

  @override
  void initState() {
    super.initState();
    if (widget.on) _show();
  }

  @override
  void didUpdateWidget(_ShowWhenOn old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on) _show();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
