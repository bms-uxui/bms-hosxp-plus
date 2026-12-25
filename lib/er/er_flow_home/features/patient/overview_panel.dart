// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

/// key ของการ์ด V/S ใน section สัญญาณชีพ (ชิปใน AI Overview เลื่อนมาหา)
final Map<String, GlobalKey> _vsTileKeys = {};

/// การ์ด V/S ที่กำลังไฮไลต์หลังแตะชิปใน AI Overview
String? _vsFlash;

/// ครั้งที่บันทึกอาการที่เลือกดูในไทม์ไลน์ (HN, ลำดับ) · null = สรุปโดย AI
(String, int)? _ccPick;

/// HPI ที่เลือกดูในการ์ด HPI (HN, ผู้บันทึก) · null = ล่าสุด
(String, String)? _hpiWho;

/// การ์ดสัญญาณชีพที่กางรายละเอียดอยู่ (ชื่อค่า) · null = ไม่กาง
String? _vsOpen;

/// การ์ดที่เพิ่งกาง/หุบล่าสุด: วาดบนสุดระหว่างเคลื่อน (ไม่ถูกการ์ดอื่นทับ)
String? _vsTop;

/// รอบที่แตะเลือกบนกราฟรายละเอียด (null = ไม่ได้เลือก)
int? _vsDetailPick;

/// รอบที่เลือกล่าสุดในกราฟรายละเอียด (ป้ายจางออกที่ตำแหน่งเดิมตอนเลิกเลือก)
int _vsPickLast = 0;

/// ตำแหน่งนิ้วระหว่างลากบนกราฟรายละเอียด (ดัชนีรอบแบบมีเศษ) · null = ไม่ได้ลาก
/// notifier: ลากแล้ววาดเฉพาะกราฟ ไม่ rebuild ทั้งหน้า
final ValueNotifier<double?> _vsDragN = ValueNotifier(null);

/// เมนูย่อยของแท็บการส่งตรวจในหน้าผู้ป่วย: 0 ประวัติ · 1 คัดกรอง
int _clyTriPage = 1;

/// ค่าอ้างอิงของแถวที่มีเกณฑ์ (ผู้ใหญ่ · ตามการ์ด V/S ของหน้าคัดกรอง) แสดงใน badge หลังค่า
String? _vsRefOf(String label) => switch (label) {
      final l when l.startsWith('อุณหภูมิ') => '36.5–37.5',
      final l when l.startsWith('ความดัน') => '90–139/60–89',
      final l when l.startsWith('อัตราการเต้น') => '60–100',
      final l when l.startsWith('อัตราการหายใจ') => '12–20',
      final l when l.startsWith('ออกซิเจน') => '≥ 92',
      final l when l.startsWith('ระดับความเจ็บปวด') => '0–3',
      _ => null,
    };

/// สีค่าสัญญาณชีพผิดปกติ: กลับเป็นแดงเดิม (ทดลองส้ม #FF7240 แล้วไม่ใช้)
Color get _vsHot => _red;

/// ค่าสัญญาณชีพนอกช่วงปกติ (ช่วงเดียวกับ [_vsRefOf]) · ไม่ใช่ V/S หรืออ่านไม่ได้ = false
bool _vsBad(String label, String value) {
  final n = [
    for (final x in RegExp(r'\d+(\.\d+)?').allMatches(value))
      double.parse(x.group(0)!)
  ];
  if (n.isEmpty) return false;
  final v = n.first;
  return switch (label) {
    final l when l.startsWith('อุณหภูมิ') => v < 36.5 || v > 37.5,
    final l when l.startsWith('ความดัน') =>
      v < 90 || v > 139 || (n.length > 1 && (n[1] < 60 || n[1] > 89)),
    final l when l.startsWith('อัตราการเต้น') => v < 60 || v > 100,
    final l when l.startsWith('อัตราการหายใจ') => v < 12 || v > 20,
    final l when l.startsWith('ออกซิเจน') => v < 92,
    _ => false,
  };
}

/// ประเภทกิจกรรมที่เลือกดูในหน้ากิจกรรมพยาบาล (ชื่อขั้นในเมนูขวา · null = ทั้งหมด)
String? _actKind;

/// แท็บซักประวัติในหน้ากิจกรรมพยาบาล: true = เทียบทุกครั้งเป็นกราฟ · false = ไทม์ไลน์
bool _actChart = false;

const Color _cyBgTop = Color(0xFFF1F3F4);
const Color _cyBgBottom = Color(0xFFF1F3F4);
const Color _cyGlass = _panel;
const Color _cyEdge = _line;

/// ระบบร่างกายบนราง: ไอคอน · ชื่อ · อวัยวะที่ไฮไลต์ · ค่าที่เกี่ยวข้อง
const List<(IconData, String, List<String>, List<String>)> _clySystems = [
  (Icons.person_search_outlined, 'ภาพรวม', [], []),
  (
    Icons.favorite_border_rounded,
    'หัวใจและหลอดเลือด',
    ['heart'],
    ['HR', 'BP', 'Lactate', 'Trop', 'K']
  ),
  (
    Icons.air_rounded,
    'ระบบหายใจ',
    ['lungs', 'trachea'],
    ['SpO₂', 'RR', 'pCO2', 'pO2']
  ),
  (
    Icons.psychology_outlined,
    'สมองและระบบประสาท',
    ['brain'],
    ['DTX', 'Glucose', 'Na', 'BT']
  ),
  (
    Icons.lunch_dining_outlined,
    'ทางเดินอาหาร',
    ['stomach', 'liver', 'intestine', 'pancreas', 'esophagus'],
    ['AST', 'ALT', 'Lipase', 'Amylase', 'Bili', 'Hb']
  ),
  (
    Icons.water_drop_outlined,
    'ไตและทางเดินปัสสาวะ',
    ['kidneys', 'bladder'],
    ['Cr', 'BUN', 'Na', 'K']
  ),
  (
    Icons.accessibility_new_rounded,
    'กระดูกและกล้ามเนื้อ',
    [],
    ['Hb', 'CK', 'Pain']
  ),
  (
    Icons.bloodtype_outlined,
    'เลือดและการติดเชื้อ',
    [],
    ['Hb', 'WBC', 'Plt', 'Lactate', 'BT']
  ),
];

/// state ของส่วนนี้ (ใช้ได้ทั้ง library ผ่าน _ErFlowHomeWidgetState)
mixin _FeaturesPatientOverviewPanelState on State<ErFlowHomeWidget> {
  /// ทิศที่เปลี่ยนแท็บล่าสุด (1 = ไปขวา · -1 = ไปซ้าย) ใช้เลื่อนหน้าใหม่เข้า
  int _tabDir = 1;

  /// ส่วน HPI ในการ์ด CC: เลื่อนมาให้เห็น + ไฮไลต์ชั่วครู่ (ปุ่ม "ดูประวัติ HPI")
  final GlobalKey _hpiSecKey = GlobalKey();
  bool _hpiFlash = false;
  Timer? _hpiFlashT;

  /// ผล Lab ที่เลือกไว้เปรียบเทียบข้าม visit (ชื่อรายการ)
  final Set<String> _labSel = {};
}

/// หมวดของคำสั่งแพทย์ ตามลำดับแสดง (หน้ากิจกรรมพยาบาล + ขั้นรับคำสั่งแพทย์)
const List<String> _orderCats = [
  'ยา / เวชภัณฑ์',
  'Lab',
  'X-ray / ตรวจพิเศษ',
  'หัตถการ / การพยาบาล',
];

extension _FeaturesPatientOverviewPanelPart on _ErFlowHomeWidgetState {
  /// ไปแท็บภาพรวม เลื่อนถึงส่วน HPI ในการ์ด CC แล้วไฮไลต์ค้าง 2.5s ค่อยจาง
  void _showHpiHistory() {
    _hpiFlashT?.cancel();
    setState(() {
      _detailTab = 0;
      _hpiFlash = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _hpiSecKey.currentContext;
      if (!mounted || ctx == null) return;
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeInOutCubic,
          alignment: 0.1);
    });
    _hpiFlashT = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _hpiFlash = false);
    });
  }

  // ---- แผงขวา

  /// ไอคอน duotone ของแต่ละแท็บบนรางซ้าย (เทียบชื่อแท็บ): (เส้น, ทึบ)
  /// วาดทึบสีจางไว้ใต้เส้นสีเต็ม = สองโทน
  static const Map<String, (IconData, IconData)> _railIcons = {
    'ภาพรวม': (Icons.dashboard_outlined, Icons.dashboard_rounded),
    'การส่งตรวจ': (
      Icons.content_paste_search_outlined,
      Icons.content_paste_search_rounded
    ),
    'Lab': (Icons.science_outlined, Icons.science_rounded),
    'X-ray': (Icons.image_outlined, Icons.image_rounded),
    'ยา': (Icons.medication_outlined, Icons.medication_rounded),
    'ตรวจร่างกาย': (
      Icons.personal_injury_outlined,
      Icons.personal_injury_rounded
    ),
    'คำสั่งแพทย์': (Icons.assignment_outlined, Icons.assignment_rounded),
    'Fast track': (Icons.bolt_outlined, Icons.bolt_rounded),
    'EMR': (Icons.folder_shared_outlined, Icons.folder_shared_rounded),
    'ข้อมูลผู้ป่วย': (Icons.badge_outlined, Icons.badge_rounded),
    'Lab/X-Ray': (Icons.biotech_outlined, Icons.biotech_rounded),
    'กิจกรรมพยาบาล': (
      Icons.volunteer_activism_outlined,
      Icons.volunteer_activism_rounded
    ),
    'การวินิจฉัย': (Icons.history_outlined, Icons.history_rounded),
  };

  /// รางแท็บแนวตั้งแบบหน้าคัดกรอง (register_page _qTabsBody): ไอคอน + ชื่อ
  /// แท็บที่เลือก = แผ่นขาวเลื่อนไปหา ต่อกับแผงเนื้อหา มีมุมเว้าบน/ล่าง
  Widget _clyTabRail() {
    void go(int i) => setState(() {
          FocusManager.instance.primaryFocus?.unfocus();
          _tabDir = _tabOrder(i) >= _tabOrder(_detailTab) ? 1 : -1;
          _detailTab = i;
          _markSeen(_caseP().hn, i);
          _orderEditing = null;
        });
    final hn = _caseP().hn;
    // เคสที่เปิด fast track = มีเมนู Fast track ต่อท้ายราง
    _ftRailOn = _ftOf(hn).isNotEmpty;
    // เปลี่ยนไปเคสที่ไม่มี fast track ขณะอยู่แท็บนี้ = กลับภาพรวม
    if (!_ftRailOn && _detailTab == _ftTab) _detailTab = 0;
    // สูงเมนูย่อลงเมื่อเมนูเยอะ (เช่นมี Fast track) ให้ครบทุกเมนูในจอเดียว
    var tabH = 72.0;
    const tabGap = 4.0, slide = Duration(milliseconds: 260);
    final more = _moreTabIdx;
    final moreOn = more.contains(_detailTab);
    final bar = _barTabIdx;
    final onIdx = moreOn ? bar.length : bar.indexOf(_railLead(_detailTab));
    // เมนูย่อยที่เลือกในกลุ่ม: แท็บตรง + หน้าย่อยตรง (ประวัติ/คัดกรองเป็นแท็บเดียวกัน)
    int subSel(int lead) {
      final subs = _railSubs[lead] ?? const [];
      for (final (k, x) in subs.indexed) {
        if (x.$2 == _detailTab && (x.$3 == null || x.$3 == _clyTriPage)) {
          return k;
        }
      }
      return 0;
    }

    // แบบรางแท็บหน้าคัดกรอง: ไอคอน + ชื่อ · เลือก = ไอคอนฟ้า ชื่อเข้มตัวหนา
    // ไอคอน Phosphor: ไม่เลือก = Regular สีเทา · เลือก = Fill กรมท่า · ไม่มีในชุด = Material เดิม
    Widget head(IconData icon, String label, bool on,
            [IconData? fill, String? solar]) =>
        Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (_solarRail[solar ?? label] case final sol?)
            _SolarIcon(solar ?? label,
                size: 24.0,
                stroke: 1.5,
                color: on ? _blue : _ink3,
                // Regular บางไป: หนาขึ้นเล็กน้อย (Fill ไม่ต้อง)
                // ไอคอนเส้นจาก Figma (ไม่มีแบบทึบ) เส้นบางกว่า = หนาเพิ่มทั้งสองสถานะ
                grow: (on ? 0.0 : 0.5) +
                    (_figmaRailIcons.contains(solar ?? label) ? 0.45 : 0.0),
                paths: on ? sol.$2 : sol.$1)
          else
            Icon(icon, size: 24.0, color: on ? _blue : _ink3),
          const SizedBox(height: 4.0),
          AnimatedDefaultTextStyle(
            duration: slide,
            style: _t(10.5,
                color: on ? _inkTitle : _ink3,
                weight: on ? FontWeight.w700 : FontWeight.w500),
            // ชื่อแสดงบนราง (key แท็บคงเดิม): ภาพรวม → ข้อมูลซักประวัติ
            // (พยาบาล → ข้อมูลคัดกรอง 2026-10-20)
            child: Text(
                label == 'ภาพรวม'
                    ? (ErSession.instance.isNurse
                        ? 'ข้อมูลคัดกรอง'
                        : 'ข้อมูลซักประวัติ')
                    : label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center),
          ),
        ]);

    // เมนูย่อย: สูง 56 กดง่ายบนแท็บเล็ต · ที่เลือก = pill ฟ้าอ่อน ตัวฟ้า
    const subH = 56.0;
    Widget subItem(int lead, int k, (String, int, int?) x) {
      final on = subSel(lead) == k;
      final t = x.$1;
      return _Press(
        scale: 0.98,
        radius: 8.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            if (x.$2 != _detailTab) go(x.$2);
            if (x.$3 case final page?) setState(() => _clyTriPage = page);
          },
          // พื้น pill วาดแยก (เลื่อนตามแท็บที่เลือก) ที่นี่เหลือแค่ชื่อ
          child: Container(
            height: subH - 4.0,
            margin: const EdgeInsets.fromLTRB(8.0, 0.0, 6.0, 4.0),
            alignment: Alignment.center,
            child: AnimatedDefaultTextStyle(
              duration: slide,
              curve: Curves.easeOutCubic,
              style: _t(13.0,
                  color: on ? _blue : _ink2,
                  weight: on ? FontWeight.w700 : FontWeight.w500),
              child: Text(t,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
          ),
        ),
      );
    }

    Widget item(int i) {
      // กลุ่มที่มีเมนูย่อย: เลือกอยู่เมื่อแท็บปัจจุบันอยู่ในกลุ่ม
      final on = i == _railLead(_detailTab);
      final name = _railGroupName[i] ?? _detailTabs[i];
      final dot =
          (i == 6 && _labNewOf(hn).isNotEmpty) || (i == 3 && _orderNewOf(hn));
      final headBtn = _Press(
        radius: 16.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            // หัวกลุ่ม = เปิดเมนูย่อยแรก (ข้อมูลผู้ป่วย → EMR · Lab/X-Ray → Lab)
            go(_railSubs[i]?.first.$2 ?? i);
          },
          child: SizedBox(
            height: tabH,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                  // ไอคอนตามชื่อกลุ่มเดิม (แพทย์ใช้ชื่อ "EMR" แต่ไอคอนเดียวกับข้อมูลผู้ป่วย)
                  child: Builder(builder: (_) {
                final key = i == 1 ? 'ข้อมูลผู้ป่วย' : name;
                return head(_railIcons[key]?.$1 ?? Icons.circle_outlined, name,
                    on, _railIcons[key]?.$2, key);
              })),
              if (dot) Positioned(right: 14.0, top: 10.0, child: _newDot(8.0)),
            ]),
          ),
        ),
      );
      final subs = _railSubs[i];
      if (subs == null) return headBtn;
      // เมนูย่อยกางใต้แท็บที่เลือก พร้อมแผ่นขาวที่ยืดตาม (แบบหน้าส่งตรวจ)
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        headBtn,
        AnimatedSize(
          duration: slide,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: on
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: Stack(children: [
                    // pill ฟ้าอ่อนอันเดียว เลื่อนไปหาเมนูย่อยที่เลือก (ไม่จาง-ขึ้นใหม่)
                    AnimatedPositioned(
                      duration: slide,
                      curve: Curves.easeOutCubic,
                      left: 8.0,
                      right: 6.0,
                      top: subSel(i) * subH,
                      height: subH - 4.0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2EAF8),
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (k, x) in subs.indexed) subItem(i, k, x),
                      ],
                    ),
                  ]),
                )
              : const SizedBox(width: double.infinity),
        ),
      ]);
    }

    // มุมเว้าตรงรอยต่อแท็บกับแผง (ขาวเติมมุม เทาเจาะโค้ง)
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

    // แผ่นขาวของแท็บที่เลือก + มุมเว้า เลื่อนไปพร้อมกัน
    Widget blob() => AnimatedPositioned(
          duration: slide,
          curve: Curves.easeOutCubic,
          top: onIdx * (tabH + tabGap),
          left: 0.0,
          right: 0.0,
          height: tabH +
              ((_railSubs[_railLead(_detailTab)]?.length ?? 0) > 0
                  ? _railSubs[_railLead(_detailTab)]!.length * subH + 10.0
                  : 0.0),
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
              // แท็บแรกชิดขอบบนแผง ไม่ต้องมีมุมเว้าด้านบน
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

    // แท็บรอง: เมนู "อื่น ๆ" (ที่เลือกอยู่แสดงชื่อแท็บนั้น)
    // แตะ = bottom sheet เลือกเมนู (แทน popup เล็ก) ชุดเดียวกับ sheet ลำดับการตรวจของหน้า Lab
    // ไอคอน Phosphor (Regular) ชุดเดียวกับรางเมนู
    String moreIcon(int i) => switch (i) {
          4 => 'ph-heartbeat',
          _apptTab => 'ph-calendar-blank',
          _mcTab => 'ph-file-text-r',
          _csTab => 'ph-chats',
          _obsTab => 'ph-eye',
          _feeTab => 'ph-receipt',
          _accTab => 'ph-car-profile',
          _reDiagTab => 'ph-clock-counter-clockwise',
          _ => 'ph-file-text',
        };
    Widget moreTab() => Builder(
        builder: (bctx) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                showModalBottomSheet<int>(
                  context: bctx,
                  useRootNavigator: true,
                  // เมนูเยอะ (แพทย์) = ให้สูงได้เกินครึ่งจอ · ล้นจริงค่อยเลื่อนในรายการ
                  isScrollControlled: true,
                  backgroundColor: _panel,
                  constraints: const BoxConstraints(maxWidth: 560.0),
                  shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20.0))),
                  builder: (sctx) => SafeArea(
                    top: false,
                    child: Padding(
                      padding:
                          const EdgeInsets.fromLTRB(24.0, 12.0, 16.0, 16.0),
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              Expanded(
                                child: Text('เมนูอื่น ๆ',
                                    style: _t(17.0,
                                        color: _inkTitle,
                                        weight: FontWeight.w700)),
                              ),
                              IconButton(
                                tooltip: 'ปิด',
                                onPressed: () => Navigator.pop(sctx),
                                icon: const Icon(Icons.close_rounded,
                                    size: 22.0, color: _ink2),
                              ),
                            ]),
                            const SizedBox(height: 4.0),
                            // แถวเมนู: ไอคอน + ชื่อ · ที่เปิดอยู่ = พื้นฟ้าอ่อน ตัวกรมท่า ✓
                            Flexible(
                              child: SingleChildScrollView(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (final i in more)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                              bottom: 4.0),
                                          child: Material(
                                            color: i == _detailTab
                                                ? const Color(0xFFE2EAF8)
                                                : Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(12.0),
                                            clipBehavior: Clip.antiAlias,
                                            child: InkWell(
                                              onTap: () =>
                                                  Navigator.pop(sctx, i),
                                              child: SizedBox(
                                                height: 52.0,
                                                child: Row(children: [
                                                  const SizedBox(width: 12.0),
                                                  _SolarIcon(moreIcon(i),
                                                      size: 22.0,
                                                      stroke: 1.5,
                                                      color: i == _detailTab
                                                          ? _blue
                                                          : _ink2),
                                                  const SizedBox(width: 14.0),
                                                  Expanded(
                                                    child: Text(_detailTabs[i],
                                                        style: _t(15.0,
                                                            color:
                                                                i == _detailTab
                                                                    ? _blue
                                                                    : _inkTitle,
                                                            weight:
                                                                i == _detailTab
                                                                    ? FontWeight
                                                                        .w700
                                                                    : FontWeight
                                                                        .w500)),
                                                  ),
                                                  if (i == _detailTab)
                                                    const Icon(
                                                        Icons.check_rounded,
                                                        size: 20.0,
                                                        color: _blue)
                                                  else
                                                    const Icon(
                                                        Icons
                                                            .chevron_right_rounded,
                                                        size: 20.0,
                                                        color: _ink3),
                                                  const SizedBox(width: 12.0),
                                                ]),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ]),
                              ),
                            ),
                          ]),
                    ),
                  ),
                ).then((i) {
                  if (i != null && i != _detailTab) go(i);
                });
              },
              child: SizedBox(
                height: tabH,
                child: head(
                    Icons.more_horiz_rounded,
                    moreOn ? _detailTabs[_detailTab] : 'อื่น ๆ',
                    moreOn,
                    null,
                    'อื่น ๆ'),
              ),
            ));

    return SizedBox(
      width: 100.0,
      child: LayoutBuilder(builder: (context, box) {
        // +1 = ปุ่ม "อื่น ๆ"
        tabH = ((box.maxHeight / (bar.length + 1)) - tabGap).clamp(46.0, 72.0);
        return SingleChildScrollView(
          clipBehavior: Clip.none,
          child: Stack(clipBehavior: Clip.none, children: [
            if (onIdx >= 0) blob(),
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final i in bar) ...[item(i), const SizedBox(height: tabGap)],
              moreTab(),
            ]),
          ]),
        );
      }),
    );
  }

  Widget _clyPanel() {
    return ClipRect(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: _clyTabRail(),
        ),
        // แผงเนื้อหาขาวแผ่นเดียว (แบบหน้าคัดกรอง) · แท็บแรกเลือก = มุมบนซ้ายเหลี่ยมต่อกับแท็บ
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(20.0).copyWith(
                  topLeft: _barTabIdx.first == _detailTab
                      ? Radius.zero
                      : const Radius.circular(20.0)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // เปลี่ยนแท็บ: หน้าใหม่เลื่อนเข้าจากทิศของแท็บ (ขวา/ซ้ายตามลำดับบนแถบ)
                // พร้อมจาง ส่วนหน้าเดิมจางออกอยู่กับที่ · ไม่ซ้อนกันจนรก
                Expanded(
                  // ไปดูแหล่งอ้างอิงจากผลวิเคราะห์ AI: กรอบฟ้าเรืองรอบแผงชั่วครู่ (ไม่รับแตะ)
                  child: Stack(children: [
                    Positioned.fill(
                        child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      layoutBuilder: (cur, prev) => Stack(
                          alignment: Alignment.topCenter,
                          children: [...prev, if (cur != null) cur]),
                      transitionBuilder: (child, a) {
                        final incoming = child.key == _clyBodyKey;
                        if (!incoming) {
                          // หน้าเดิม: จางเร็ว (ครึ่งแรกของเวลา) ไม่เลื่อน
                          return FadeTransition(
                            opacity: CurvedAnimation(
                                parent: a, curve: const Interval(0.5, 1.0)),
                            child: child,
                          );
                        }
                        return FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween(
                                    begin: Offset(0.04 * _tabDir, 0.0),
                                    end: Offset.zero)
                                .animate(a),
                            child: child,
                          ),
                        );
                      },
                      child: KeyedSubtree(
                        key: _clyBodyKey,
                        // เลือกรายการใน Order Set แล้ว: แผงขวาเป็นฟอร์มกรอกรายละเอียดของรายการนั้น
                        child: (_tplOn ? _tplOrders() : null) ??
                            (_orderEditing != null && _speechOpen
                                ? ListView(
                                    padding: const EdgeInsets.all(12.0),
                                    children: [_orderEditorCard()],
                                  )
                                : null) ??
                            (_loading ? _clyBodySkeleton() : null) ??
                            _clyTabAppear() ??
                            _clyBento(),
                      ),
                    )),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ValueListenableBuilder<String?>(
                          valueListenable: _refFlash,
                          builder: (_, src, __) => AnimatedOpacity(
                            opacity: src == null ? 0.0 : 1.0,
                            duration:
                                Duration(milliseconds: src == null ? 700 : 180),
                            // ไม่ไฮไลต์ทั้งแผง: ไฮไลต์เฉพาะแถวที่อ้าง · ที่นี่เหลือแค่ป้ายบอกแหล่ง
                            child: Container(
                              alignment: Alignment.topCenter,
                              child: src == null
                                  ? null
                                  : Container(
                                      margin: const EdgeInsets.only(top: 10.0),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12.0, vertical: 6.0),
                                      decoration: BoxDecoration(
                                        color: _blue,
                                        borderRadius:
                                            BorderRadius.circular(100.0),
                                      ),
                                      child: Text('อ้างอิง: $src',
                                          style: _t(12.0,
                                              color: Colors.white,
                                              weight: FontWeight.w600)),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  /// เนื้อหาการ์ดขวาของแท็บอื่นนอกจากภาพรวม (null = ภาพรวม)
  /// หน้าแท็บที่ไม่ได้ห่อทีละชิ้น (X-ray, อุบัติเหตุ, นัดหมาย …) ปรากฏทั้งหน้าแบบเดียวกัน
  Widget? _clyTabAppear() {
    final b = _clyTabBody();
    if (b == null) return null;
    final perItem = _detailTab == 2 ||
        _detailTab == 3 ||
        _detailTab == 6 ||
        b is SingleChildScrollView;
    return perItem ? b : _Appear(index: 0, child: b);
  }

  /// หน้าข้อมูลแบบหน้าส่งตรวจ (register): หัว + รูปประกอบขวา แล้วการ์ดตามหัวข้อ
  /// การ์ด = (ชื่อ, แถว (หัวข้อ, ค่า, ผิดปกติ)) · ค่าผิดปกติสีแดง
  Widget _clyInfoPage(String title, String sub, String hero,
      List<(String, List<(String, String, bool)>)> cards,
      {Widget? tabs,
      Widget? below,
      String? by,
      String? at,
      Widget? heroArt,
      bool showArt = true,
      List<Widget> lead = const [],
      List<Widget> extra = const [],
      bool? empty,
      String? emptyTitle,
      String? emptySub,
      bool index = false,
      List<String>? indexNames,
      // มือถือ: การ์ดหัวข้อ-ค่า อยู่ท้ายหน้า ใต้ extra (เช่น ข้อมูลการเข้ารับบริการใต้การ์ดวินิจฉัย)
      bool cardsLast = false,
      Map<String, Widget> custom = const {}}) {
    // มือถือไม่มีแผงขวา เมนูอยู่ในปุ่มเพิ่มบันทึก: ตัดคำว่า "ทางขวา" ออก
    if (_ptPhone) {
      emptySub = emptySub?.replaceAll(RegExp(' ?ทางขวา'), '');
    }
    // empty state: ไม่มีข้อมูล = ภาพประกอบหัวหน้าเป็นโทนเทากลางหน้า + ข้อความ
    // empty null = ดูเอง (การ์ดว่างหมด และไม่มี lead/extra) · หน้าที่เนื้อหาอยู่ใน lead/extra ส่ง empty เอง
    final isEmpty = empty ??
        (cards.every((c) => c.$2.isEmpty) && lead.isEmpty && extra.isEmpty);
    // ผู้บันทึกและวันเวลา: จากแถว "พยาบาลคัดกรอง / เวลา" + วันที่เข้าห้องฉุกเฉิน
    final tri = erTableFor(_caseP().hn, ErTab.triage).rows;
    String? cell(String k) =>
        tri.where((r) => r[1] == k).map((r) => r[2]).firstOrNull;
    final byRaw = cell('พยาบาลคัดกรอง / เวลา') ?? '-';
    final byParts = byRaw.split(' · ');
    final recBy = by ?? byParts.first;
    final recAt = at ??
        [
          if (cell('วันที่เข้าห้องฉุกเฉิน') case final d? when d != '-') d,
          if (byParts.length > 1) byParts[1],
        ].join(' ');
    Widget kv((String, String, bool) r) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              // มือถือ: ช่องชื่อแคบลง ให้ค่าได้ที่มากขึ้น
              width: _ptPhone ? 116.0 : 170.0,
              child: Text(r.$1,
                  style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
            ),
            Expanded(
              child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: [
                    // ค่าที่มีเกณฑ์: ตัวเลขสีตามสถานะ (ปกติ เขียว · ผิดปกติ แดง)
                    Text(r.$2,
                        style: _t(14.0,
                            color: r.$3
                                ? _red
                                : (_vsRefOf(r.$1) != null && r.$2 != '-'
                                    ? _green
                                    : _inkTitle),
                            weight: FontWeight.w600)),
                    if (_vsRefOf(r.$1) case final ref? when r.$2 != '-')
                      _refBadge(ref, r.$3),
                  ]),
            ),
          ]),
        );
    // มือถือ: แถวแบบรายการตั้งค่า (ผู้ใช้ 2026-12-14 "ไม่เลิศ" กับชื่อ | ค่า สองคอลัมน์ที่ชื่อตัดบรรทัด)
    // ค่าสั้น = ชื่อซ้าย ค่าชิดขวา (สีตามสถานะ) + ค่าปกติตัวเล็กเทาใต้ค่า · ค่ายาว = ชื่อบน ค่าเต็มกว้างล่าง
    // คั่นแถวด้วยเส้นบาง
    Widget kvPhone((String, String, bool) r, bool first) {
      final ref = r.$2 != '-' ? _vsRefOf(r.$1) : null;
      final col = r.$3 ? _red : (ref != null ? _green : _inkTitle);
      final long = r.$2.length > 24 || r.$2.contains('\n');
      final label =
          Text(r.$1, style: _t(13.5, color: _ink2, weight: FontWeight.w500));
      final value = Text(r.$2,
          textAlign: long ? TextAlign.start : TextAlign.right,
          style: _t(15.0, color: col, weight: FontWeight.w500, height: 1.45));
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 11.0),
        decoration: first
            ? null
            : const BoxDecoration(
                border: Border(top: BorderSide(color: _line, width: 0.5))),
        child: long
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                label,
                const SizedBox(height: 4.0),
                value,
              ])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.only(top: 1.5),
                        child: label)),
                const SizedBox(width: 16.0),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  value,
                  if (ref != null)
                    Text('ค่าปกติ $ref',
                        style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
                ]),
              ]),
      );
    }

    // มือถือใต้ hero: ไม่มีการ์ดครอบ (แบบหน้า X-ray/วินิจฉัย/Fast track) หัวกลุ่ม + แถว คั่นกลุ่มด้วยเส้นบน
    // ผู้ใช้ 2026-12-14 "ทำ ข้อมูลผู้ป่วย ต่อ"
    // คีย์สารบัญติดกลุ่มแรกของชื่อนั้น (ชื่อซ้ำ เช่น ผลรังสีวิทยาหลายใบ = ชิปเดียว)
    final keyed = <String>{};
    // มือถือ (พื้นหน้า EFF4F8): กลุ่มละการ์ด surface ขาว มุม 16 ห่างกัน 12 (แทนเส้นคั่นกลุ่ม)
    // (ผู้ใช้ 2026-12-15 "EFF4F8 as bg FFFFFF as surface")
    // กลุ่มที่เป็น widget เฉพาะล้วน (การ์ดผู้ป่วย ไทล์สัญญาณชีพ) = เป็น surface เองแล้ว ไม่ครอบซ้อนอีกชั้น
    Widget flat(String name, List<(String, String, bool)> rows, bool first) =>
        Container(
          key: index && keyed.add(name) ? _clyIdxKey(name) : null,
          padding: custom[name] != null && rows.isEmpty
              ? const EdgeInsets.fromLTRB(4.0, 6.0, 4.0, 0.0)
              : const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 4.0),
          decoration: custom[name] != null && rows.isEmpty
              ? null
              : BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(16.0),
                ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(name,
                style: _t(17.0, color: _inkTitle, weight: FontWeight.w500)),
            const SizedBox(height: 2.0),
            // หัวข้อที่มี widget เฉพาะ (เช่น การ์ดสัญญาณชีพ) = widget ก่อน แล้วแถวที่เหลือ
            if (custom[name] case final w?) ...[
              const SizedBox(height: 8.0),
              w,
              const SizedBox(height: 12.0),
            ],
            for (final (j, r) in rows.indexed)
              kvPhone(r, j == 0 && custom[name] == null),
          ]),
        );
    List<Widget> flats(bool firstFlat) => [
          for (final (i, (name, rows)) in [
            for (final c in cards)
              if (c.$2.isNotEmpty || custom.containsKey(c.$1)) c
          ].indexed) ...[
            flat(name, rows, i == 0 && firstFlat),
            const SizedBox(height: 12.0),
          ],
        ];
    Widget card(String name, List<(String, String, bool)> rows) => Container(
          padding: const EdgeInsets.fromLTRB(20.0, 14.0, 16.0, 14.0),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(name,
                style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
            const SizedBox(height: 6.0),
            for (final r in rows) kv(r),
          ]),
        );
    // อยู่ใต้ hero หน้าย่อยมือถือ (มีชื่อหน้า + คำอธิบายแล้ว) = ไม่ซ้ำชื่อ/คำอธิบาย
    var underHero = false;
    Widget head() =>
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!underHero) ...[
            Text(title,
                style: _t(28.0, color: _inkTitle, weight: FontWeight.w700)),
            const SizedBox(height: 4.0),
            Text(sub, style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
          ],
          if (recBy != '-' && !isEmpty) ...[
            if (!underHero) const SizedBox(height: 8.0),
            // ข้อความบรรทัดเดียว ไม่มีไอคอน (น้ำหนักต่ำสุด w500)
            Text('บันทึกโดย $recBy${recAt.isEmpty ? '' : ' เมื่อ $recAt'}',
                style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
          ],
          if (tabs != null) ...[
            const SizedBox(height: 14.0),
            tabs,
          ],
        ]);
    // แผงแคบ (< 460) = ซ่อนรูปประกอบ ให้หัวข้อและ tab ใช้ความกว้างเต็ม ไม่ทับกัน
    return LayoutBuilder(builder: (context, box) {
      underHero = _PtSubHeroScope.on(context);
      // สร้างใหม่ทุกครั้งที่ builder รัน (เลื่อนแล้ว hero หุบ = builder นี้รันใหม่ ไม่งั้นคีย์หาย)
      keyed.clear();
      // showArt = false: ไม่มีภาพประกอบหัวหน้า (เช่น แบบร่างคำสั่งแพทย์)
      // empty state: ภาพย้ายไปกลางหน้า (โทนเทา) ไม่แสดงมุมขวาบน
      final art = showArt && !isEmpty && box.maxWidth >= 460.0 && !underHero;
      // รูปหัวหน้า: สูง 84–110 ตามความกว้าง · กว้างไม่เกิน 1.45 เท่าของสูง (กันทับหัวข้อ)
      // กว้างตามแผง (ภาพตัดแบบ cover ชิดมุมขวาล่าง)
      // ภาพฉากกว้าง (personal / triage ราว 2.3:1) = ช่องกว้างกว่า ตัดน้อยลง จัดกึ่งกลางเนื้อภาพ
      final wide = heroArt == null && (hero == 'personal' || hero == 'triage');
      final artW = wide
          ? (box.maxWidth * 0.38).clamp(200.0, 250.0)
          : (box.maxWidth * 0.3).clamp(170.0, 230.0);
      // มือถือใต้ hero หน้าย่อย: โครงเดียวกับหน้า CC/HPI (ผู้ใช้ 2026-12-11 "ไปดูจากหน้า cc hpi มา")
      // พื้นขาวทั้งหน้า · แถบแท็บเต็มกว้างสูง 48 + เส้นแบ่ง · เนื้อหาเว้นขอบ 16 · ท้ายเว้นพ้นปุ่มลอย
      if (underHero) {
        return ColoredBox(
          color: _phBg,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (below != null) ...[
              // แท็บของหลายหน้าเลื่อนซ้าย 12 ไว้แล้ว (ชดเชย padding 20 เดิม) = เว้นซ้าย 16 ให้ตรงขอบเนื้อหา
              // แถบแท็บพื้นขาวต่อใต้ hero แบบหน้า CC/HPI (พื้นหน้า EFF4F8 · ผู้ใช้ 2026-12-15)
              Container(
                  height: 48.0,
                  color: _panel,
                  child: Padding(
                      padding: const EdgeInsets.only(left: 16.0),
                      child: below)),
              const Divider(height: 0.5, thickness: 0.5, color: _line),
            ],
            Expanded(
              // เงาบาง ๆ ใต้แถบแท็บเมื่อเนื้อหาเลื่อนลอดใต้ (แบบหน้า CC/HPI · ผู้ใช้ 2026-12-11)
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.axis == Axis.vertical) {
                    final on = n.metrics.pixels > 0.5;
                    if (_ptHxShadow.value != on) _ptHxShadow.value = on;
                    if (index) _clyIdxSync(n.metrics);
                  }
                  return false;
                },
                child: Stack(key: index ? _clyIdxListKey : null, children: [
                  Positioned.fill(
                      child: ListView(
                    padding: EdgeInsets.fromLTRB(16.0, 16.0, 16.0,
                        48.0 + 24.0 + MediaQuery.paddingOf(context).bottom),
                    children: _appearAll([
                      if (isEmpty)
                        _clyEmptyState(
                            heroArt ??
                                Image.asset('assets/images/er_hero_$hero.png',
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.medium),
                            emptyTitle ?? 'ยังไม่มีข้อมูล$title',
                            emptySub ?? 'ข้อมูลจะแสดงที่นี่เมื่อมีการบันทึก')
                      else ...[
                        ...lead,
                        if (!cardsLast) ...flats(lead.isEmpty),
                        ...extra,
                        // ผู้ใช้ 2026-12-15 "ย้ายเป็นรายละเอียดด้านล่างแบบชิดซ้ายขวา"
                        if (cardsLast) ...[
                          const SizedBox(height: 12.0),
                          ...flats(true),
                        ],
                      ],
                    ]),
                  )),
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
                                colors: [Color(0x141F2A44), Color(0x001F2A44)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // สารบัญหัวข้อ: ลอยทับบนสุดของเนื้อหา โผล่เมื่อ hero หุบตอนเลื่อนเท่านั้น (แบบหน้ารายละเอียดผู้ป่วย)
                  // ผู้ใช้ 2026-12-14 "มันต้องแสดงก็ต่อเมื่อ header collapse on scroll ... ไม่ใช่แสดงตลอดเวลา"
                  if (index && !isEmpty)
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      top: 0.0,
                      height: _clyIdxH + 10.0,
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _ptSubFolded,
                        builder: (context, folded, child) => IgnorePointer(
                          ignoring: !folded,
                          child: AnimatedSlide(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            offset: Offset(0.0, folded ? 0.0 : -0.4),
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 180),
                              opacity: folded ? 1.0 : 0.0,
                              child: child,
                            ),
                          ),
                        ),
                        child: Column(children: [
                          Container(
                            height: _clyIdxH,
                            decoration: const BoxDecoration(
                              color: _panel,
                              border: Border(
                                  bottom: BorderSide(color: _line, width: 0.5)),
                            ),
                            child: _clyIdxBar(
                                indexNames ??
                                    {
                                      for (final c in cards)
                                        if (c.$2.isNotEmpty ||
                                            custom.containsKey(c.$1))
                                          c.$1
                                    }.toList(),
                                _t(13.0, color: Colors.white),
                                _t(13.0, color: _ink)),
                          ),
                          // เงาใต้สารบัญ (เนื้อหาเลื่อนลอดใต้)
                          const SizedBox(
                            height: 10.0,
                            child: DecoratedBox(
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
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
          ]),
        );
      }
      return ListView(
        // ระยะบนน้อยลง หัวหน้าชิดขึ้น (เดิม 24)
        padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 24.0),
        children: _appearAll([
          // หัวหน้าแบบหน้าส่งตรวจ: ชื่อ + คำอธิบายซ้าย · รูปประกอบชิดขวา
          // รูปหัวหน้าชิดขอบขวาและขอบบนของการ์ด (เลยระยะขอบหน้า 20/12) มุมขวาบนโค้งตามการ์ด
          // มีแถบ tab = ปลายล่างยืนบนเส้นใต้ tab · ไม่มี = ยาวถึงใต้หัวหน้า · ปลายล่างจาง
          Stack(clipBehavior: Clip.none, children: [
            if (art)
              Positioned(
                right: -20.0,
                top: -12.0,
                // ไม่มีแถบ tab = ปลายล่างจมใต้การ์ดแรก (แบบเดิมของหน้าส่งตรวจ)
                bottom: below != null ? 1.0 : -24.0,
                width: artW,
                child: ClipRRect(
                  borderRadius:
                      const BorderRadius.only(topRight: Radius.circular(20.0)),
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (r) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.white, Colors.white, Colors.transparent],
                      stops: [0.0, 0.6, 1.0],
                    ).createShader(r),
                    // ขอบซ้ายจางด้วย: ภาพที่มีพื้นหลังในตัวไม่เป็นเส้นตัดแข็งกลางหัวหน้า
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (r) => const LinearGradient(
                        colors: [Colors.transparent, Colors.white],
                        stops: [0.0, 0.3],
                      ).createShader(r),
                      child: FittedBox(
                        // รูปไฟล์ = เต็มมุม (cover) · ภาพวาดเอง (นาฬิกา ตรวจร่างกาย ฯลฯ) = ทั้งชิ้น (contain)
                        // ภาพฉากกว้าง = ทั้งภาพ (contain) ไม่ขยายจนล้น · ชิดขวาล่าง
                        fit: heroArt == null && !wide
                            ? BoxFit.cover
                            : BoxFit.contain,
                        alignment: Alignment.bottomRight,
                        clipBehavior: Clip.hardEdge,
                        child: heroArt ??
                            Image.asset('assets/images/er_hero_$hero.png',
                                filterQuality: FilterQuality.medium),
                      ),
                    ),
                  ),
                ),
              ),
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: EdgeInsets.only(right: art ? artW - 8.0 : 0.0),
                child: head(),
              ),
              if (below != null) ...[
                const SizedBox(height: 14.0),
                below,
                Container(height: 1.0, color: _line),
              ],
            ]),
          ]),
          SizedBox(height: below != null ? 16.0 : 14.0),
          if (isEmpty)
            _clyEmptyState(
                heroArt ??
                    Image.asset('assets/images/er_hero_$hero.png',
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium),
                emptyTitle ?? 'ยังไม่มีข้อมูล$title',
                emptySub ?? 'ข้อมูลจะแสดงที่นี่เมื่อมีการบันทึก')
          else ...[
            // ส่วนก่อนการ์ด (เช่น ปฏิทินนัด)
            ...lead,
            for (final (name, rows) in cards)
              if (rows.isNotEmpty) ...[
                card(name, rows),
                const SizedBox(height: 12.0),
              ],
            ...extra,
          ],
        ]),
      );
    });
  }

  /// empty state ของหน้าในแผงซ้าย: ภาพประกอบหัวหน้าโทนเทา + หัวข้อ + คำอธิบาย (กลางหน้า)
  /// ปรากฏ: ภาพลอยขึ้นจางเข้า แล้วข้อความตาม (เล่นครั้งเดียว · ชุดเดียวกับ _soEmpty)
  Widget _clyEmptyState(Widget art, String title, String sub) => Padding(
        padding: const EdgeInsets.only(top: 40.0, bottom: 24.0),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 900),
          builder: (context, t, child) {
            final a = Curves.easeOutCubic.transform((t / 0.45).clamp(0.0, 1.0));
            final b = Curves.easeOutCubic
                .transform(((t - 0.35) / 0.65).clamp(0.0, 1.0));
            return Column(children: [
              Opacity(
                opacity: a,
                child: Transform.translate(
                  offset: Offset(0.0, 16.0 * (1 - a)),
                  // โทนเทา (empty state ไม่ใช้สีเน้น)
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      0.2126, 0.7152, 0.0722, 0, 6, //
                      0.2126, 0.7152, 0.0722, 0, 6,
                      0.2126, 0.7152, 0.0722, 0, 12,
                      0, 0, 0, 0.7, 0,
                    ]),
                    child: SizedBox(
                        width: 200.0,
                        height: 150.0,
                        child: FittedBox(fit: BoxFit.contain, child: art)),
                  ),
                ),
              ),
              Opacity(
                opacity: b,
                child: Transform.translate(
                    offset: Offset(0.0, 8.0 * (1 - b)), child: child),
              ),
            ]);
          },
          child: Column(children: [
            const SizedBox(height: 16.0),
            Text(title,
                textAlign: TextAlign.center,
                style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
            const SizedBox(height: 6.0),
            Text(sub,
                textAlign: TextAlign.center,
                style: _t(13.0, color: _ink3, weight: FontWeight.w500)
                    .copyWith(height: 1.5)),
          ]),
        ),
      );

  /// แถวของตารางคัดกรองตามหมวด (ด้านซ้าย/ขวา ไม่มีบริบท = ใส่ชื่อหมวดนำหน้า)
  List<(String, String, bool)> _clyTriRows(Set<String> cats) {
    final t = erTableFor(_caseP().hn, ErTab.triage);
    return [
      for (final (i, r) in t.rows.indexed)
        if (cats.contains(r[0]))
          (
            r[0].startsWith('รูม่านตา') ? 'รูม่านตา ${r[1]}' : r[1],
            r[2],
            t.alerts.contains((i, 2)),
          ),
    ];
  }

  /// แท็บการส่งตรวจ = คัดกรอง (เมนูย่อยของ "ข้อมูลผู้ป่วย" บนราง คู่กับ EMR)
  Widget _clyTriageBody() =>
      // ประวัติย้ายไปรวมกับ EMR (แท็บ 9) · แท็บนี้เหลือคัดกรอง
      _clyTriageInfo();

  /// คัดกรอง: อาการ สัญญาณชีพ ระดับ ESI (แบบแท็บคัดกรองของหน้าส่งตรวจ)
  /// ข้อมูลจากจุดคัดกรองอย่างเดียว (ซักประวัติพยาบาลย้ายไปหน้ากิจกรรมพยาบาล)
  Widget _clyTriageInfo() => _clyTriageSent();

  /// หมวดของซักประวัติหนึ่งครั้ง ตามโครงหน้าซักประวัติ: แสดงทุกแถว ไม่ได้กรอก = "-"
  /// ใช้ทั้งแท็บพยาบาล (หน้าคัดกรอง) และไทม์ไลน์กิจกรรมพยาบาล
  List<(String, List<(String, String, bool)>)> _hxSections(
      Map<String, String> r) {
    final female = erCaseOf(_caseP().hn).sex.startsWith('ห');
    List<(String, String, bool)> rows(List<String> keys,
            [Map<String, String> names = const {}]) =>
        [
          for (final k in keys)
            (
              names[k] ?? k,
              (r[k] ?? '').isEmpty ? '-' : r[k]!,
              _vsBad(k, r[k] ?? '')
            ),
        ];
    return [
      ('อาการ', rows(const ['อาการสำคัญ'])),
      (
        'สัญญาณชีพ',
        rows(const [
          'ความดันโลหิต (mmHg)',
          'อัตราการเต้นหัวใจ (bpm)',
          'อัตราการหายใจ (/min)',
          'ออกซิเจนในเลือด (%)',
          'อุณหภูมิ (°C)',
        ])
      ),
      (
        'ข้อมูลร่างกาย',
        rows([
          'รอบเอว (cm)',
          'เส้นรอบศีรษะ (cm)',
          if (female) ...['ตั้งครรภ์', 'ให้นมบุตร', 'FP'],
          'G6PD',
        ], const {
          'FP': 'วางแผนครอบครัว'
        })
      ),
      ('ประวัติ', rows(const ['การแพ้ยา', 'การสูบบุหรี่', 'การดื่มสุรา'])),
    ];
  }

  /// หน้ากิจกรรมพยาบาล: หัวหน้าแบบหน้าคัดกรอง + ไทม์ไลน์ในการ์ด (ล่าสุดบนสุด)
  /// หมวดของคำสั่ง (ข้อมูลคำสั่งไม่มีหมวด: จัดจากไอคอน + คำในชื่อ)
  /// ใช้ร่วมกันระหว่างหน้ากิจกรรมพยาบาล (ซ้าย) และขั้นรับคำสั่งแพทย์ (แผง workflow)
  String _orderCat(_Task t) {
    final x = t.title;
    // ตัวย่อเป็นคำเต็ม (case-sensitive) ไม่ให้ "ct" ใน Lactate/Tazobactam หลุดเข้าหมวดนี้
    if (RegExp(r'\b(X-?ray|CT|CXR|MRI|EKG|ECG)\b').hasMatch(x) ||
        x.contains('อัลตราซาวด์')) {
      return 'X-ray / ตรวจพิเศษ';
    }
    if (t.icon == Icons.science_rounded ||
        t.icon == Icons.water_drop_rounded ||
        RegExp(r'เจาะ|เก็บ|CBC|Lactate|Troponin|DTX|culture|Lab',
                caseSensitive: false)
            .hasMatch(x)) {
      return 'Lab';
    }
    if (t.icon == Icons.medication_rounded || x.startsWith('ให้')) {
      return 'ยา / เวชภัณฑ์';
    }
    return 'หัตถการ / การพยาบาล';
  }

  /// สรุปเป็นประโยคจาก AI ของการ์ดสรุปงานพยาบาล (HN → ข้อความ) · กำลังสรุป (HN)
  static final Map<String, String> _nurseAiText = {};
  static final Set<String> _nurseAiBusy = {};

  /// การ์ดสรุปงานพยาบาล (หัวหน้าแท็บกิจกรรมพยาบาล): ทำอะไร ใครทำ ทันเวลาไหม
  /// คิดจากข้อมูลจริงของเคส ไม่ใช้ AI · ทันเวลา = รับคำสั่งภายใน 30 นาทีหลังสั่ง · รอบ Observe เลยเวลา = แดง
  Widget _nurseInsight() {
    final p = _caseP();
    final now = DateTime.now();
    DateTime? at(String hhmm) {
      final m = RegExp(r'(\d{1,2})[:.](\d{2})').firstMatch(hhmm);
      if (m == null) return null;
      return DateTime(now.year, now.month, now.day, int.parse(m.group(1)!),
          int.parse(m.group(2)!));
    }

    final tasks = [
      for (final t in _allTasks)
        if (t.time.isNotEmpty) t
    ];
    final got = [
      for (final t in tasks)
        if (_isDone(t.title)) t
    ];
    final wait = tasks.length - got.length;
    // ทันเวลา: เวลารับ - เวลาสั่ง ≤ 30 นาที
    var onTime = 0, late = 0;
    final mins = <int>[];
    for (final t in got) {
      final a = at(t.time), b = _taskDoneAt[t.title];
      if (a == null || b == null) continue;
      final m = b.difference(a).inMinutes;
      mins.add(m);
      m <= 30 ? onTime++ : late++;
    }
    // รอรับนานสุด (คำสั่งที่ยังไม่รับ)
    final waitLong = [
      for (final t in tasks)
        if (!_isDone(t.title) && at(t.time) != null)
          (t, now.difference(at(t.time)!).inMinutes)
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    // ใครทำ: ผู้รับคำสั่ง + ผู้บันทึกรอบ Observe
    final who = <String, int>{};
    for (final t in got) {
      final b = _taskDoneBy[t.title];
      if (b != null) who[b] = (who[b] ?? 0) + 1;
    }
    final d = _obsDrafts[p.hn];
    final obsBy = d?.editing?.by ?? ErSession.instance.user?.name;
    var obsDone = 0, obsLate = 0;
    for (final a in d?.plan ?? const <_ObsAct>[]) {
      obsDone += a.recs.length;
      for (final (t, did) in _obsActPlan(a)) {
        if (did == null && t.isBefore(now)) obsLate++;
      }
    }
    if (obsDone > 0 && obsBy != null) who[obsBy] = (who[obsBy] ?? 0) + obsDone;
    final people = who.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // ค่าใหญ่ = ตัวเลขเฉย ๆ · แดงเฉพาะบรรทัดรองที่ผิดเวลา (แดง = ผิดปกติเท่านั้น)
    // มือถือ: ตัวเลขกึ่งกลางคอลัมน์ (ผู้ใช้ 2026-12-14 "ทำ text align center")
    Widget stat(String label, String value, String sub, {Color? tone}) =>
        Expanded(
          child: Column(
              crossAxisAlignment: _ptPhone
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Text(label,
                    textAlign: _ptPhone ? TextAlign.center : TextAlign.start,
                    style: _t(12.5, color: _ink2, weight: FontWeight.w500)),
                const SizedBox(height: 2.0),
                Text(value,
                    style:
                        _num(22.0, color: _inkTitle, weight: FontWeight.w700)),
                Text(sub,
                    maxLines: 1,
                    textAlign: _ptPhone ? TextAlign.center : TextAlign.start,
                    overflow: TextOverflow.ellipsis,
                    style: _t(12.0,
                        color: tone ?? _ink3,
                        weight:
                            tone == null ? FontWeight.w500 : FontWeight.w600)),
              ]),
        );
    // ประเด็นที่ต้องติดตาม (เล่าเป็นเรื่อง): อะไร · ตั้งแต่เมื่อไร · นานแค่ไหน · ครั้งต่อไป
    // (หัวข้อ, รายละเอียด, ทำแล้ว/ทั้งหมด สำหรับแถบ, ด่วน = แดง)
    String hm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} น.';
    String dur(int m) => m < 60
        ? '$m นาที'
        : m < 1440
            ? '${m ~/ 60} ชม.${m % 60 == 0 ? '' : ' ${m % 60} นาที'}'
            : '${m ~/ 1440} วัน';
    final points = <(String, String, int, int, bool)>[
      for (final a in d?.plan ?? const <_ObsAct>[])
        if (_obsActPlan(a)
                .where((x) => x.$2 == null && x.$1.isBefore(now))
                .toList()
            case final miss when miss.isNotEmpty)
          (
            a.name,
            'เลยเวลา ${miss.length} รอบ ตั้งแต่ ${hm(miss.first.$1)}'
                '${a.recs.isEmpty ? '' : ' • บันทึกล่าสุด ${hm(DateTime(now.year, now.month, now.day, a.recs.last.$1.hour, a.recs.last.$1.minute))}'}',
            a.recs.length,
            a.rounds,
            true,
          ),
      for (final (t, m) in waitLong.take(2))
        if (m > 30)
          (
            t.title,
            'รอรับคำสั่ง ${dur(m)} • สั่ง ${_clock(t.time)} ${t.by}',
            0,
            0,
            true,
          ),
      if (late > 0)
        (
          'รับคำสั่งช้ากว่า 30 นาที $late รายการ',
          mins.isEmpty
              ? ''
              : 'เฉลี่ยรับคำสั่ง ${(mins.reduce((a, b) => a + b) / mins.length).round()} นาทีหลังสั่ง',
          onTime,
          onTime + late,
          false,
        ),
    ];
    // ---- สรุปเป็นประโยคด้วย AI: อ่านเฉพาะข้อเท็จจริงที่นับไว้ข้างบน (ไม่ให้ข้อมูลอื่น = ไม่มีอะไรให้เดา)
    // ตรวจซ้ำ: ตัวเลขในคำตอบต้องอยู่ในข้อเท็จจริง มิฉะนั้นไม่แสดง · บอกเสมอว่าเป็นสรุปจากระบบ (P8)
    final facts = [
      'คำสั่งแพทย์ทั้งหมด ${tasks.length} รายการ รับแล้ว ${got.length} รอรับ $wait',
      if (got.isNotEmpty)
        'รับภายใน 30 นาที $onTime รายการ ช้ากว่า 30 นาที $late รายการ',
      if (mins.isNotEmpty)
        'รับคำสั่งเฉลี่ย ${(mins.reduce((a, b) => a + b) / mins.length).round()} นาทีหลังสั่ง',
      for (final (t, m) in waitLong.take(3))
        if (m > 0) 'รอรับ: ${t.title} สั่งเมื่อ ${_clock(t.time)} รอมา $m นาที',
      for (final a in d?.plan ?? const <_ObsAct>[])
        'สังเกตอาการ: ${a.name} บันทึกแล้ว ${a.recs.length} จาก ${a.rounds} รอบ'
            '${_obsActPlan(a).where((x) => x.$2 == null && x.$1.isBefore(now)).isEmpty ? '' : ' เลยเวลา ${_obsActPlan(a).where((x) => x.$2 == null && x.$1.isBefore(now)).length} รอบ'}',
      for (final e in people.take(4)) 'ผู้ทำ: ${e.key} ${e.value} รายการ',
    ];
    final aiText = _nurseAiText[p.hn];
    final aiBusy = _nurseAiBusy.contains(p.hn);
    Future<void> runAi() async {
      if (_nurseAiBusy.contains(p.hn)) return;
      HapticFeedback.selectionClick();
      setState(() => _nurseAiBusy.add(p.hn));
      String out = '';
      try {
        out = await ErAi.chat([
          {
            'role': 'system',
            'content': '''
สรุปงานพยาบาลของผู้ป่วยรายนี้ให้หัวหน้าเวรอ่านใน 2-3 ประโยค จากข้อเท็จจริงที่ให้เท่านั้น
- บอกว่าทำอะไรไปแล้ว ใครทำ ทันเวลาไหม และสิ่งที่ต้องติดตามต่อ (ถ้ามี)
- ตัวเลขทุกตัวต้องตรงกับข้อเท็จจริง ห้ามเพิ่มข้อมูล ห้ามวินิจฉัย ห้ามแนะนำการรักษา
- ภาษาไทยสุภาพ กระชับ ไม่มีหัวข้อ ไม่มีสัญลักษณ์นำหน้า'''
          },
          {'role': 'user', 'content': facts.join('\n')},
        ], part: ErAiPart.draft, fast: true, temperature: 0.1, maxTokens: 300);
      } catch (_) {}
      final txt = out.trim();
      final src = facts.join(' ').replaceAll(',', '');
      final bad = RegExp(r'\d+(?:\.\d+)?')
          .allMatches(txt.replaceAll(',', ''))
          .map((m) => m.group(0)!)
          .any((x) =>
              !RegExp('(?<![\\d.])${RegExp.escape(x)}(?![\\d])').hasMatch(src));
      if (!mounted) return;
      setState(() {
        _nurseAiBusy.remove(p.hn);
        if (txt.isNotEmpty && !bad) {
          _nurseAiText[p.hn] = txt;
        } else {
          _nurseAiText.remove(p.hn);
        }
      });
    }

    // ส่วนสรุป AI ใต้หัวการ์ด: ยังไม่สรุป = ปุ่ม · กำลังสรุป = ไอคอนแหล่งข้อมูลวนเด้ง · มีผล = ข้อความ + ป้ายสรุปจากระบบ
    const aiGrad = [Color(0xFF4285F4), Color(0xFF9B72CB), Color(0xFFD96570)];
    // มีผล = ข้อความวางตรงในการ์ด (การ์ดทั้งใบเป็นแบบ AI: ขอบไล่สี + พื้นฟ้าอ่อน) ไม่ซ้อนกล่อง
    // หัว "สรุปจาก AI" + เมนู ⋮ (มือถือ: แถวตัวเลขอยู่ใต้หัวนี้ ผู้ใช้ 2026-12-18 "ย้ายลงมาใต้ title")
    final Widget aiHead = Row(children: [
      ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) =>
            const LinearGradient(colors: aiGrad).createShader(r),
        child: const Icon(Icons.auto_awesome_rounded, size: 16.0),
      ),
      const SizedBox(width: 6.0),
      Expanded(
        child: Text('สรุปจาก AI',
            style: _t(12.5, color: _blue, weight: FontWeight.w700)),
      ),
      // เมนู ⋮ แบบ AI Overview: สรุปใหม่
      PopupMenuButton<int>(
        tooltip: 'ตัวเลือก',
        position: PopupMenuPosition.under,
        color: _panel,
        enabled: !aiBusy,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
        onSelected: (_) => runAi(),
        itemBuilder: (_) => [
          PopupMenuItem<int>(
            value: 0,
            height: 44.0,
            child: Row(children: [
              const Icon(Icons.refresh_rounded, size: 18.0, color: _blue),
              const SizedBox(width: 10.0),
              Text('สรุปใหม่',
                  style: _t(13.0, color: _inkTitle, weight: FontWeight.w600)),
            ]),
          ),
        ],
        child: const SizedBox(
          width: 32.0,
          height: 32.0,
          child: Icon(Icons.more_vert_rounded, size: 20.0, color: _ink2),
        ),
      ),
    ]);
    // ข้อความสรุป + ป้ายสรุปจากระบบ (ไม่มีหัว)
    final Widget? aiBody = aiText == null
        ? null
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(aiText,
                style: _t(14.0,
                    color: _inkTitle, height: 1.5, weight: FontWeight.w500)),
            const SizedBox(height: 6.0),
            Text('สรุปจากข้อมูลในระบบ โปรดตรวจสอบกับบันทึกจริง',
                style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
          ]);
    final aiPart = aiText != null
        ? Padding(
            padding: EdgeInsets.zero,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              aiHead,
              const SizedBox(height: 6.0),
              Text(aiText,
                  style: _t(14.0,
                      color: _inkTitle, height: 1.5, weight: FontWeight.w500)),
              const SizedBox(height: 6.0),
              Text('สรุปจากข้อมูลในระบบ โปรดตรวจสอบกับบันทึกจริง',
                  style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
            ]),
          )
        : Padding(
            padding: EdgeInsets.zero,
            child: Align(
              // มือถือ: ปุ่มอยู่ล่างตัวเลข กว้างเต็มการ์ด (ผู้ใช้ 2026-12-14 "ปุ่มขยาย width เต็ม")
              alignment: _ptPhone ? Alignment.center : Alignment.centerLeft,
              child: (_ptPhone
                  ? (Widget w) => SizedBox(width: double.infinity, child: w)
                  : (Widget w) => w)(_Press(
                child: Container(
                  padding: const EdgeInsets.all(1.2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100.0),
                    gradient: const LinearGradient(colors: aiGrad),
                  ),
                  child: Material(
                    color: _panel,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: aiBusy ? null : runAi,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 10.0),
                        child:
                            (_ptPhone ? (Widget w) => Center(heightFactor: 1.0, child: w) : (Widget w) => w)(
                                aiBusy
                                    ? const _AovSources(icons: [
                                        Icons.assignment_outlined,
                                        Icons.schedule_rounded,
                                        Icons.person_outline_rounded,
                                      ], loading: true, ink: _blue, wave: true)
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                            ShaderMask(
                                              blendMode: BlendMode.srcIn,
                                              shaderCallback: (r) =>
                                                  const LinearGradient(
                                                          colors: aiGrad)
                                                      .createShader(r),
                                              child: const Icon(
                                                  Icons.auto_awesome_rounded,
                                                  size: 19.0),
                                            ),
                                            const SizedBox(width: 8.0),
                                            Text('AI สรุปงานพยาบาล',
                                                style: _t(13.0,
                                                    color: _inkTitle,
                                                    weight: FontWeight.w600)),
                                          ])),
                      ),
                    ),
                  ),
                ),
              )),
            ),
          );

    // การ์ดแบบ AI Overview หน้าข้อมูลคัดกรอง ไม่มีขอบ · ไม่มีหัวการ์ด (เริ่มที่สรุปจาก AI)
    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20.0, 14.0, 16.0, 16.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.0),
          // ไล่ฟ้าบน → ขาวล่าง · ฟ้าเข้มขึ้น (เดิม EEF3FE กลืนกับพื้นหน้า EFF4F8 ผู้ใช้ 2026-12-18)
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFD6E2FB), Color(0xFFFFFFFF)],
          ),
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // มือถือ: ตัวเลขก่อน แล้วปุ่ม/ผลสรุป AI ล่างสุด (ผู้ใช้ 2026-12-14 "เอาปุ่มไว้ล่าง")
          // มีผลสรุปแล้ว = หัว "สรุปจาก AI" บนสุด · ตัวเลขใต้หัว · ข้อความสรุปล่าง (ผู้ใช้ 2026-12-18)
          if (!_ptPhone) ...[aiPart, const SizedBox(height: 14.0)],
          if (_ptPhone && aiBody != null) ...[
            aiHead,
            const SizedBox(height: 8.0),
          ],
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            stat('รับคำสั่งแล้ว', '${got.length}/${tasks.length}',
                wait == 0 ? 'ครบทุกรายการ' : 'รอรับ $wait รายการ'),
            stat('ทันเวลา', got.isEmpty ? '-' : '$onTime/${onTime + late}',
                'รับภายใน 30 นาที',
                tone: late > 0 ? _red : null),
            stat('สังเกตอาการ', '$obsDone รอบ',
                obsLate == 0 ? 'ตามเวลา' : 'เลยเวลา $obsLate รอบ',
                tone: obsLate > 0 ? _red : null),
          ]),
          if (_ptPhone) ...[
            const SizedBox(height: 16.0),
            aiBody ?? aiPart,
          ],
          if (points.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12.0),
              child: Divider(height: 1.0, color: _line),
            ),
            // แถวเรียบแบบรายการในแอป (_gListRow): เหรียญสถานะ · หัวข้อ · รายละเอียด · ทำแล้ว/ทั้งหมด
            // ไม่มีกล่องสี/แถบซ้าย · แดงเฉพาะตัวเลขที่เลยเวลา · ไล่โผล่ทีละแถวเบา ๆ
            Text('ต้องติดตาม',
                style: _t(12.5, color: _ink2, weight: FontWeight.w500)),
            for (final (i, (title, sub, done, all, urgent)) in points.indexed)
              _Appear(
                key: ValueKey('nurse-pt-${p.hn}-$i-$title'),
                index: i,
                child: _gListRow(
                  first: i == 0,
                  inset: 0.0,
                  lead: SizedBox.square(
                    dimension: 32.0,
                    child: FittedBox(
                      child: done > 0
                          ? const _SoStatusCoin.next()
                          : const _SoStatusCoin.wait(),
                    ),
                  ),
                  title: title,
                  sub: sub,
                  trail: all > 0
                      ? Text('$done/$all',
                          style: _num(14.0,
                              color: urgent ? _red : _ink2,
                              weight: FontWeight.w700))
                      : null,
                ),
              ),
            const SizedBox(height: 4.0),
          ],
          if (people.isNotEmpty) ...[
            const SizedBox(height: 6.0),
            Text('ผู้ทำ',
                style: _t(12.5, color: _ink2, weight: FontWeight.w500)),
            const SizedBox(height: 4.0),
            for (final e in people.take(4))
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Row(children: [
                  Expanded(
                    child: Text(e.key,
                        style: _t(13.5,
                            color: _inkTitle, weight: FontWeight.w600)),
                  ),
                  Text('${e.value} รายการ',
                      style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
                ]),
              ),
          ],
        ]),
      ),
    );
  }

  /// คำสั่งแพทย์จัดตามหมวด (ยา/เวชภัณฑ์ · Lab · X-ray · หัตถการ/การพยาบาล)
  /// แต่ละรายการ: ชื่อ · ป้ายสถานะ (รอรับคำสั่ง / รอบ k/N / รับแล้ว) · ชิปเวลาที่สั่ง ผู้สั่ง จำนวนรอบ
  /// หมวดคำสั่งที่มีรายการ (ลำดับเดียวกับ _nurseOrderGroups) ใช้ทำสารบัญมือถือ
  List<String> _nurseOrderCats() {
    final have = {
      for (final t in _allTasks)
        if (t.time.isNotEmpty) _orderCat(t)
    };
    return [
      for (final g in const [
        'ยา / เวชภัณฑ์',
        'Lab',
        'X-ray / ตรวจพิเศษ',
        'หัตถการ / การพยาบาล'
      ])
        if (have.contains(g)) g
    ];
  }

  Widget _nurseOrderGroups() {
    final tasks = [
      for (final t in _allTasks)
        if (t.time.isNotEmpty) t
    ]..sort((a, b) => a.time.compareTo(b.time));
    String cat(_Task t) => _orderCat(t);

    const order = [
      'ยา / เวชภัณฑ์',
      'Lab',
      'X-ray / ตรวจพิเศษ',
      'หัตถการ / การพยาบาล'
    ];
    Widget status(_Task t) {
      final done = _isDone(t.title);
      final rec = _taskRounds[_roundKey(t)];
      final n =
          int.tryParse(RegExp(r'×(\d+)').firstMatch(t.title)?.group(1) ?? '') ??
              0;
      final (Color c, String txt) = done
          ? (_green, 'รับแล้ว')
          : rec != null && rec.isNotEmpty
              ? (_blue, 'รอบ ${rec.length}${n > 0 ? '/$n' : ''}')
              : (_ink3, 'รอรับคำสั่ง');
      return Text(txt, style: _t(12.5, color: c, weight: FontWeight.w600));
    }

    // บรรทัดสถานะแบบแถวคำสั่งในภาพรวม: สั่งเมื่อ/โดย · รับหรือรอบล่าสุด
    String sub(_Task t) {
      final at = _taskDoneAt[t.title];
      final by = _taskDoneBy[t.title];
      final rec = _taskRounds[_roundKey(t)];
      return [
        'สั่ง ${_clock(t.time)} ${t.by}',
        if (at != null) 'รับ ${_taskClock(at)}${by == null ? '' : ' $by'}',
        if (at == null && rec != null && rec.isNotEmpty)
          'รอบล่าสุด ${_taskClock(rec.last.$2)} ${rec.last.$1}',
      ].join('  ');
    }

    // แถวไทม์ไลน์แนวตั้ง (ชุดเดียวกับกิจกรรมการพยาบาลในแท็บ Observe): จุด + เส้นต่อรายการถัดไป
    // ความสูงตามเนื้อหา (ไม่ fix 92 ที่เว้นช่องว่างใหญ่) · เวลาบรรทัดบน ชื่อ ผู้สั่ง · สถานะขวาบน
    // จุด: รับแล้ว = เขียวทึบ · กำลังทำรอบ = น้ำเงินทึบ · รอรับ = วงเทา
    Widget tlRow(_Task t, bool end) {
      final done = _isDone(t.title);
      final rec = _taskRounds[_roundKey(t)];
      final going = rec != null && rec.isNotEmpty;
      final dot = done ? _green : (going ? _blue : _g5);
      return IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 20.0,
            child: Column(children: [
              Container(
                width: 10.0,
                height: 10.0,
                margin: const EdgeInsets.only(top: 4.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done || going ? dot : _panel,
                  border: Border.all(color: dot, width: 2.0),
                ),
              ),
              if (!end)
                Expanded(
                  child: Container(
                      width: 2.0,
                      margin: const EdgeInsets.symmetric(vertical: 2.0),
                      color: const Color(0xFFDADCE0)),
                ),
            ]),
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: end ? 0.0 : 14.0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(_clock(t.time),
                            style: _num(12.0,
                                color: _ink3, weight: FontWeight.w600)),
                      ),
                      status(t),
                    ]),
                    Text.rich(TextSpan(children: [
                      TextSpan(
                          text: t.title,
                          style: _t(14.0,
                              color: _inkTitle, weight: FontWeight.w600)),
                      if (t.urgent)
                        TextSpan(
                            text: '  ด่วน',
                            style:
                                _t(12.0, color: _red, weight: FontWeight.w700)),
                    ])),
                    Text(
                        sub(t).replaceFirst(
                            RegExp(r'^สั่ง \S+ น\. '), 'สั่งโดย '),
                        style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
                  ]),
            ),
          ),
        ]),
      );
    }

    // มือถือ: ลด cognitive load (ผู้ใช้ 2026-12-14 "timeline อ่านยาก ลด cognitive load หน่อย")
    // จัดกลุ่มตามเวลาสั่ง + ผู้สั่ง (บอกครั้งเดียวเป็นหัวกลุ่มเล็ก) · แถว = เหรียญสถานะ + ชื่อคำสั่ง
    // ไม่ซ้ำ "รอรับคำสั่ง" ทุกแถว (เหรียญบอกแล้ว) · กำลังทำรอบ = รอบ x/y ขวา · รับแล้ว = เวลารับใต้ชื่อ
    List<Widget> phoneGroup(List<_Task> list) {
      // แยกตามสถานะให้เห็นทันทีว่ารับแล้วหรือยัง (ผู้ใช้ 2026-12-14 "ดูไม่รู้ว่ารับไปรึยัง")
      // หัวกลุ่ม = เหรียญสถานะ + ชื่อสถานะ + จำนวน · แถว = ชื่อคำสั่ง + บรรทัดรองตามสถานะ
      // ลำดับ: กำลังทำ → รอรับคำสั่ง → รับแล้ว
      final going = <_Task>[], wait = <_Task>[], done = <_Task>[];
      for (final t in list) {
        final rec = _taskRounds[_roundKey(t)];
        if (_isDone(t.title)) {
          done.add(t);
        } else if (rec != null && rec.isNotEmpty) {
          going.add(t);
        } else {
          wait.add(t);
        }
      }
      Widget row(_Task t, int kind) {
        final rec = _taskRounds[_roundKey(t)];
        final n = int.tryParse(
                RegExp(r'×(\d+)').firstMatch(t.title)?.group(1) ?? '') ??
            0;
        final at = _taskDoneAt[t.title];
        final by = _taskDoneBy[t.title];
        final sub = switch (kind) {
          0 =>
            'รอบ ${rec!.length}${n > 0 ? '/$n' : ''}  ล่าสุด ${_taskClock(rec.last.$2)} ${rec.last.$1}',
          2 =>
            'รับ ${at == null ? '' : _taskClock(at)}${by == null ? '' : ' $by'}',
          _ => 'สั่ง ${_clock(t.time)} ${t.by}',
        };
        return Padding(
          padding: const EdgeInsets.fromLTRB(28.0, 2.0, 0.0, 2.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: t.title,
                  style: _t(15.0,
                      color: kind == 2 ? _ink2 : _inkTitle,
                      weight: FontWeight.w500,
                      height: 1.35)),
              if (t.urgent)
                TextSpan(
                    text: '  ด่วน',
                    style: _t(12.5, color: _red, weight: FontWeight.w500)),
            ])),
            // บรรทัดรอง (เวลาสั่ง/ผู้สั่ง/เวลารับ) เอาออก: การ์ดละเอียดเกิน (ผู้ใช้ 2026-12-18 "card has too much details")
            // เหลือเฉพาะรอบของคำสั่งที่กำลังทำ (สิ่งที่ต้องทำต่อ)
            if (kind == 0)
              Text(sub, style: _t(12.5, color: _blue, weight: FontWeight.w500)),
          ]),
        );
      }

      Widget head(int kind, String label, int count, bool first) => Padding(
            padding: EdgeInsets.only(top: first ? 0.0 : 12.0, bottom: 2.0),
            child: Row(children: [
              SizedBox.square(
                dimension: 20.0,
                child: FittedBox(
                    child: kind == 2
                        ? const _SoStatusCoin.done()
                        : kind == 0
                            ? const _SoStatusCoin.next()
                            : const _SoStatusCoin.wait()),
              ),
              const SizedBox(width: 8.0),
              Text('$label $count รายการ',
                  style: _t(13.5,
                      color: kind == 2
                          ? _green
                          : kind == 0
                              ? _blue
                              : _ink2,
                      weight: FontWeight.w500)),
            ]),
          );
      final out = <Widget>[];
      for (final (kind, label, l) in [
        (0, 'กำลังทำ', going),
        (1, 'รอรับคำสั่ง', wait),
        (2, 'รับแล้ว', done),
      ]) {
        if (l.isEmpty) continue;
        out.add(head(kind, label, l.length, out.isEmpty));
        for (final t in l) {
          out.add(row(t, kind));
        }
      }
      return out;
    }

    final groups = <String, List<_Task>>{};
    for (final t in tasks) {
      (groups[cat(t)] ??= []).add(t);
    }
    // มือถือ: การ์ดละหมวดแบบสรุปคำสั่งในหน้ารับคำสั่ง (ผู้ใช้ 2026-12-14 "card sorting เหมือนหน้าตาใน order sheet")
    // พื้นเทาอ่อนมุม 16 · ชื่อหมวดเล็กเทา + รับแล้ว x จาก y · ภาพหมวด 3D มุมขวาบน · รายการ = เหรียญ + ชื่อ
    if (_ptPhone) {
      const arts = {
        'ยา / เวชภัณฑ์': ('การให้ยา', 'assets/images/er_os_med.png'),
        'Lab': ('Lab', 'assets/images/er_os_lab.png'),
        'X-ray / ตรวจพิเศษ': ('X-ray', 'assets/images/er_os_xray.png'),
        'หัตถการ / การพยาบาล': ('หัตถการ', 'assets/images/er_os_proc_cap.png'),
      };
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final g in order)
          if (groups[g] case final list?)
            Container(
              key: _clyIdxKey(g),
              // การ์ดหมวดห่างกัน 12 (gap y ผู้ใช้ 2026-12-18)
              margin: const EdgeInsets.only(bottom: 12.0),
              padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 10.0),
              // การ์ดขาวบนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15 เดิมเทาอ่อนบนพื้นขาว)
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  top: -4.0,
                  right: -4.0,
                  width: 40.0,
                  height: 40.0,
                  child: Image.asset(
                      arts[g]?.$2 ?? 'assets/images/er_os_other.png',
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                      errorBuilder: (c, e, st) => const SizedBox.shrink()),
                ),
                Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 48.0),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(arts[g]?.$1 ?? g,
                                  style: _t(16.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w500)),
                              Text(
                                  'รับแล้ว ${list.where((t) => _isDone(t.title)).length} จาก ${list.length}',
                                  style: _t(12.5,
                                      color: _ink3, weight: FontWeight.w500)),
                            ]),
                      ),
                      const SizedBox(height: 8.0),
                      // แถบรับแล้ว/ทั้งหมด (เขียวแบบความคืบหน้าในแผ่นเมนู)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(100.0),
                        child: LinearProgressIndicator(
                          value: list.isEmpty
                              ? 0.0
                              : list.where((t) => _isDone(t.title)).length /
                                  list.length,
                          minHeight: 4.0,
                          backgroundColor: const Color(0xFFDDE2EC),
                          color: const Color(0xFF22B45E),
                        ),
                      ),
                      const SizedBox(height: 14.0),
                      // หลายรายการ = หุบเห็นส่วนบน ขอบล่างจาง + ปุ่ม "ดูรายการ" (แบบดูเพิ่มทั้งแอป)
                      _soFoldBox(
                        open: _actFoldOpen.contains(g),
                        onToggle: () => setState(() => _actFoldOpen.contains(g)
                            ? _actFoldOpen.remove(g)
                            : _actFoldOpen.add(g)),
                        peek: 120.0,
                        more: 'ดูรายการ',
                        less: 'ซ่อนรายการ',
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: phoneGroup(list)),
                      ),
                    ]),
              ]),
            ),
      ]);
    }
    // การ์ดละหมวด แบบการ์ดข้อมูลในหน้า (หัวข้อ + จำนวน) · แถวรายการภาษาเดียวกับ V/S
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final g in order)
        if (groups[g] case final list?)
          // มือถือ: หมวดละการ์ดขาว (ไม่มีเส้นขอบ) บนพื้นหน้า EFF4F8 ห่างกัน 12 · คีย์สารบัญ
          // (ผู้ใช้ 2026-12-15 "FFFFFF as surface" แทนแบบไม่มีการ์ด คั่นเส้นบน)
          Container(
            key: _ptPhone ? _clyIdxKey(g) : null,
            margin: _ptPhone
                ? const EdgeInsets.only(top: 12.0)
                : const EdgeInsets.only(bottom: 12.0),
            padding: _ptPhone
                ? const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 8.0)
                : const EdgeInsets.fromLTRB(20.0, 14.0, 16.0, 10.0),
            decoration: _ptPhone
                ? BoxDecoration(
                    color: _panel, borderRadius: BorderRadius.circular(16.0))
                : BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(16.0),
                    border:
                        Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                  ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(g,
                          style: _t(_ptPhone ? 17.0 : 16.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                    ),
                    Text(
                        _ptPhone
                            ? 'รับแล้ว ${list.where((t) => _isDone(t.title)).length} จาก ${list.length}'
                            : '${list.length} รายการ',
                        style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
                  ]),
                  const SizedBox(height: 4.0),
                  const SizedBox(height: 8.0),
                  if (_ptPhone)
                    ...phoneGroup(list)
                  else
                    for (final (i, t) in list.indexed)
                      tlRow(t, i == list.length - 1),
                ]),
          ),
    ]);
  }

  /// ไอคอนเมนูที่มาของบันทึก (ป้ายในไทม์ไลน์): ไอคอนขั้นจากรางแท็บเล็ต · ไม่มีหมวด = กิจกรรมพยาบาล
  Widget _actSrcIcon(String? kind) {
    const size = 12.0;
    if (kind == null) {
      if (_solarRail['กิจกรรมพยาบาล'] case final sol?) {
        return _SolarIcon('กิจกรรมพยาบาล',
            size: size, stroke: 1.5, color: _ink2, grow: 0.5, paths: sol.$1);
      }
      return const Icon(Icons.edit_note_rounded, size: size, color: _ink2);
    }
    if (_solarSteps[kind] case final sol?) {
      return _SolarIcon(kind,
          size: size, stroke: 1.5, color: _ink2, grow: 0.5, paths: sol.$1);
    }
    final i = _steps.indexWhere((s) => s.$2 == kind);
    return Icon(i < 0 ? Icons.edit_note_rounded : _steps[i].$1,
        size: size, color: _ink2);
  }

  /// มือถือ หน้ากิจกรรมพยาบาล: ทางลัดแถวเดียวไปหน้าคำสั่งแพทย์ (แทนรายการคำสั่งที่ซ้ำ)
  /// บอกจำนวนที่ยังรอรับ · แตะ = เปิดหน้าคำสั่งแพทย์ (ดูรายละเอียด/รับคำสั่งได้ที่นั่น)
  Widget _actOrdersLink() {
    // นับชุดเดียวกับการ์ดสรุปงานพยาบาล (_nurseInsight): เฉพาะคำสั่งที่มีเวลาสั่ง
    final all = [
      for (final t in _allTasks)
        if (t.time.isNotEmpty) t
    ];
    final wait = all.where((t) => !_isDone(t.title)).length;
    return _Press(
      radius: 16.0,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _ptDetGo(3),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 12.0, 14.0),
          // แท็บเล็ต: การ์ดขาวขอบบางแบบการ์ดอื่นในหน้า
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(16.0),
            border: _ptPhone
                ? null
                : Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child: Row(children: [
            SizedBox.square(
              dimension: 28.0,
              child: FittedBox(
                  child: wait == 0
                      ? const _SoStatusCoin.done()
                      : const _SoStatusCoin.wait()),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('คำสั่งแพทย์', style: _t(15.0, color: _inkTitle)),
                    Text(
                        wait == 0
                            ? 'รับครบ ${all.length} รายการ'
                            : 'รอรับ $wait จาก ${all.length} รายการ',
                        style: _t(12.5, color: _ink3)),
                  ]),
            ),
            const Icon(Icons.chevron_right_rounded, size: 22.0, color: _ink3),
          ]),
        ),
      ),
    );
  }

  /// มือถือ: ปุ่มกรองหมวดบันทึกในแถบหัวหน้ากิจกรรมพยาบาล (ขวาบน แบบปุ่มเลือกวันที่หน้าข้อมูลผู้ป่วย)
  /// แตะ = แผ่นล่างรายการหมวด (ทั้งหมด + หมวดที่มีบันทึก) เลือกแล้วปิดทันที
  Widget? _actKindPick() {
    if (!_ptPhone) return null;
    final all = _nurseNotesOf(_caseP());
    final kinds = {for (final n in all) n.kind ?? 'การพยาบาล'};
    final tabs = [
      for (final st in _stepOrder)
        if (kinds.contains(_steps[st].$2)) _steps[st].$2
    ];
    if (tabs.isEmpty) return null;
    final cur = tabs.contains(_actKind) ? _actKind : null;
    Future<void> pick() async {
      HapticFeedback.selectionClick();
      final r = await showModalBottomSheet<String>(
        context: context,
        useRootNavigator: true,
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
                  child: Text('แสดงบันทึก',
                      style:
                          _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
                ),
              ),
              for (final (k, label) in [
                ('', 'ทั้งหมด'),
                for (final t in tabs) (t, t),
              ])
                InkWell(
                  onTap: () => Navigator.of(ctx).pop(k),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 14.0),
                    child: Row(children: [
                      Expanded(
                        child: Text(label,
                            style: _t(15.0,
                                color: _inkTitle, weight: FontWeight.w500)),
                      ),
                      if ((cur ?? '') == k)
                        const Icon(Icons.check_rounded,
                            size: 22.0, color: _blue),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      );
      if (r != null && mounted) {
        setState(() => _actKind = r.isEmpty ? null : r);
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
            Text(cur ?? 'ทั้งหมด',
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w500)),
            const SizedBox(width: 2.0),
            const Icon(Icons.expand_more_rounded, size: 20.0, color: _ink2),
          ]),
        ),
      ),
    );
  }

  Widget _clyNurseActPage() {
    final p = _caseP();
    // ล่าสุดบนสุด เรียงตามเวลาจริง (ข้อมูลเดิมบางเคสเรียงไม่ตรงเวลา)
    final all = [..._nurseNotesOf(p)]..sort((a, b) => b.time.compareTo(a.time));
    // หมวดของบันทึก = ขั้นในเมนูขวาของพยาบาล (ติดมากับบันทึก ไม่เดาจากข้อความ)
    String kindOf(ErNote n) => n.kind ?? 'การพยาบาล';

    // tab ตามลำดับเมนูขวา เฉพาะประเภทที่มีบันทึก
    final kinds = {for (final n in all) kindOf(n)};
    final tabs = [
      for (final st in _stepOrder)
        if (kinds.contains(_steps[st].$2)) _steps[st].$2
    ];
    if (_actKind != null && !tabs.contains(_actKind)) _actKind = null;
    final notes = [
      for (final n in all)
        if (_actKind == null || kindOf(n) == _actKind) n
    ];
    final last = notes.firstOrNull;
    // tab แบบ Google: ตัวหนังสือ + เส้นใต้น้ำเงินใต้ tab ที่เลือก เลื่อนแนวนอนได้
    Widget tab(String? k, String label) {
      final on = _actKind == k;
      // มือถือ: แท็บแบบ CC/HPI (ชื่อ 15 เข้ม/เทา · เส้นกรมท่า 2.5 เต็มกว้างแท็บ · สูง 48)
      if (_ptPhone) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            setState(() => _actKind = k);
          },
          child: SizedBox(
            height: 48.0,
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Text(label,
                    maxLines: 1,
                    style: _t(15.0,
                        color: on ? _inkTitle : _ink3,
                        weight: on ? FontWeight.w700 : FontWeight.w500)),
              ),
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
            setState(() => _actKind = k);
          },
          child: IntrinsicWidth(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 9.0),
                    child: Text(label,
                        textAlign: TextAlign.center,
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

    // มือถือ: ไม่เกิน 4 แท็บ = แบ่งเต็มกว้างเท่ากัน · มากกว่านั้นเลื่อนข้าง (แบบเดียวกัน)
    // มือถือ: ไม่มีแถบแท็บ ตัวกรองย้ายเป็นปุ่มในแถบหัว (_actKindPick) ผู้ใช้ 2026-12-14 "ย้ายไปเป็นปุ่มใน header"
    final tabBar = tabs.isEmpty || _ptPhone
        ? null
        : _ptPhone
            ? Transform.translate(
                offset: const Offset(-16.0, 0.0),
                child: SizedBox(
                  width: MediaQuery.sizeOf(context).width,
                  child: tabs.length + 1 <= 4
                      ? Row(children: [
                          Expanded(child: tab(null, 'ทั้งหมด')),
                          for (final k in tabs) Expanded(child: tab(k, k)),
                        ])
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(children: [
                            tab(null, 'ทั้งหมด'),
                            for (final k in tabs) tab(k, k),
                          ]),
                        ),
                ),
              )
            : Transform.translate(
                offset: const Offset(-12.0, 0.0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    tab(null, 'ทั้งหมด'),
                    for (final k in tabs) tab(k, k),
                  ]),
                ),
              );
    // รายการซักประวัติ: หาบันทึกต้นทางจาก "ครั้งที่ n" แล้วแสดงเป็นหมวดแบบหน้าซักประวัติ
    final recs = _hxRecs[p.hn] ?? const <Map<String, String>>[];
    Map<String, String>? recOf(ErNote n) {
      final m = RegExp(r'^ซักประวัติ ครั้งที่ (\d+)').firstMatch(n.text);
      final k = m == null ? null : int.parse(m.group(1)!) - 1;
      return k != null && k < recs.length ? recs[k] : null;
    }

    Widget hxBody(Map<String, String> r) => Container(
          margin: const EdgeInsets.only(top: 6.0),
          padding: const EdgeInsets.fromLTRB(14.0, 10.0, 12.0, 10.0),
          decoration: BoxDecoration(
            color: _panelSoft,
            borderRadius: BorderRadius.circular(8.0),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (gi, (name, rows)) in _hxSections(r).indexed) ...[
              if (gi > 0) const SizedBox(height: 8.0),
              Text(name,
                  style: _t(12.5, color: _inkTitle, weight: FontWeight.w700)),
              for (final (k, v, _) in rows)
                Padding(
                  padding: const EdgeInsets.only(top: 3.0),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 150.0,
                          child: Text(k,
                              style: _t(12.0,
                                  color: _ink2, weight: FontWeight.w500)),
                        ),
                        Expanded(
                          child: Text(v,
                              style: _t(12.5,
                                  color: _inkTitle, weight: FontWeight.w600)),
                        ),
                      ]),
                ),
            ],
          ]),
        );

    Widget row(int i, ErNote n) {
      final end = i == notes.length - 1;
      final rec = recOf(n);
      // มือถือ: สูงตามเนื้อหา (ข้อความยาวไม่ล้น) · ช่องเวลาแคบลง
      return SizedBox(
        // สูงตามเนื้อหาทั้งมือถือและแท็บเล็ต (ป้ายที่มาเพิ่มบรรทัด · เดิมแท็บเล็ตสูงคงที่ 92)
        height: null,
        child: IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: _ptPhone ? 56.0 : 64.0,
            child: Text(_clock(n.time),
                style: _num(13.0,
                    color: i == 0 ? _inkTitle : _ink3,
                    weight: FontWeight.w600)),
          ),
          SizedBox(
            width: 16.0,
            child: Column(children: [
              const SizedBox(height: 5.0),
              Container(
                width: 8.0,
                height: 8.0,
                decoration: BoxDecoration(
                    color: i == 0 ? _blue : _g5, shape: BoxShape.circle),
              ),
              if (!end) Expanded(child: Container(width: 1.0, color: _line)),
            ]),
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: end ? 0.0 : 14.0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // มือถือ: ป้ายที่มา = เมนูที่บันทึกมา (ผู้ใช้ 2026-12-18 "บอก source ว่าบันทึกมาจากเมนูอะไร")
                    // แคปซูลแบบป้ายที่มาของการ์ดงานวันนี้ (_ptDayItem) · ไม่มีหมวด = การพยาบาล
                    ...[
                      Container(
                        height: 18.0,
                        padding: const EdgeInsets.symmetric(horizontal: 7.0),
                        decoration: BoxDecoration(
                          color: _phBg,
                          borderRadius: BorderRadius.circular(100.0),
                        ),
                        // ไอคอนเมนู (ชุดรางขั้นตอนแท็บเล็ต _solarSteps · ผู้ใช้ 2026-12-18) + ชื่อเมนู
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          _actSrcIcon(n.kind),
                          const SizedBox(width: 4.0),
                          Text(
                              n.kind == null
                                  ? 'การพยาบาล'
                                  : _stepShown(n.kind!),
                              style: _t(11.0,
                                  color: _ink2, weight: FontWeight.w500)),
                        ]),
                      ),
                      const SizedBox(height: 4.0),
                    ],
                    Text(rec == null ? n.text : n.text.split('\n').first,
                        style: _t(14.0,
                            color: _inkTitle,
                            weight: i == 0 ? FontWeight.w600 : FontWeight.w500,
                            height: 1.45)),
                    if (rec != null) hxBody(rec),
                    // ไม่รู้ผู้บันทึก = ไม่มีบรรทัดชื่อ (ไม่ใส่คำกลาง ๆ แทนชื่อ)
                    if (n.by.trim().isNotEmpty) ...[
                      const SizedBox(height: 2.0),
                      Text(n.by,
                          style:
                              _t(12.0, color: _ink3, weight: FontWeight.w500)),
                    ],
                  ]),
            ),
          ),
        ])),
      );
    }

    // แท็บซักประวัติ: สลับไทม์ไลน์ / เทียบเป็นกราฟ (segmented แบบ Google)
    final hxTab = _actKind == 'ซักประวัติ' && recs.isNotEmpty;
    final chart = hxTab && _actChart;
    Widget modeBtn(bool c, IconData ic, String label) {
      final on = _actChart == c;
      return _Press(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            setState(() => _actChart = c);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.fromLTRB(10.0, 6.0, 12.0, 6.0),
            decoration: BoxDecoration(
              color: on ? _blue.withValues(alpha: 0.08) : Colors.transparent,
              borderRadius: BorderRadius.circular(100.0),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(ic, size: 16.0, color: on ? _blue : _ink2),
              const SizedBox(width: 6.0),
              Text(label,
                  style: _t(13.0,
                      color: on ? _blue : _ink2,
                      weight: on ? FontWeight.w600 : FontWeight.w500)),
            ]),
          ),
        ),
      );
    }

    final modeBar = Container(
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        modeBtn(false, Icons.view_agenda_outlined, 'ไทม์ไลน์'),
        modeBtn(true, Icons.show_chart_rounded, 'กราฟเปรียบเทียบ'),
      ]),
    );

    // มือถือ (mobile principle ผู้ใช้ 2026-12-18): หัวข้อ 14 บนพื้นหน้า ห่าง 8 แล้วการ์ดขาวมุม 16 ครอบไทม์ไลน์
    // (เดิมไม่มีการ์ดครอบ ไทม์ไลน์วางบนพื้นหน้าตรง ๆ)
    final timelineBody = <Widget>[
      if (chart)
        _hxCompare(recs)
      else if (notes.isEmpty)
        Text('ยังไม่มีบันทึกทางการพยาบาล',
            style: _t(13.0, color: _ink3, weight: FontWeight.w500))
      else
        for (final (i, n) in notes.indexed) row(i, n),
    ];
    final timeline = _ptPhone
        ? Padding(
            key: _clyIdxKey('บันทึกทางการพยาบาล'),
            // บนสุดของหน้า: ไม่เว้นบน (ระยะ hero → เนื้อหาเป็นของหน้า)
            padding: EdgeInsets.zero,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text('บันทึกทางการพยาบาล',
                          style: _t(14.0, color: _ink)),
                    ),
                    Text(
                        chart
                            ? 'เทียบ ${recs.length} ครั้ง'
                            : '${notes.length} บันทึก',
                        style: _t(12.5, color: _ink3)),
                    if (hxTab) ...[const SizedBox(width: 12.0), modeBar],
                  ]),
                  const SizedBox(height: 8.0),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(16.0),
                    ),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: timelineBody),
                  ),
                ]),
          )
        : Container(
            key: _ptPhone ? _clyIdxKey('บันทึกทางการพยาบาล') : null,
            padding: _ptPhone
                ? const EdgeInsets.only(top: 16.0)
                : const EdgeInsets.fromLTRB(20.0, 14.0, 16.0, 16.0),
            // มือถือ: เส้นบนเฉพาะเมื่อมีหมวดคำสั่งอยู่ด้านบน (หมวดเดียว = ไม่มีเส้นลอย)
            decoration: _ptPhone
                ? (_actKind == null || _actKind == 'รับคำสั่งแพทย์'
                    ? const BoxDecoration(
                        border:
                            Border(top: BorderSide(color: _line, width: 0.5)))
                    : null)
                : BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(16.0),
                    border:
                        Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                  ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text('บันทึกทางการพยาบาล',
                          style: _t(_ptPhone ? 17.0 : 16.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                    ),
                    Text(
                        chart
                            ? 'เทียบ ${recs.length} ครั้ง'
                            : '${notes.length} บันทึก',
                        style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
                    if (hxTab) ...[const SizedBox(width: 12.0), modeBar],
                  ]),
                  const SizedBox(height: 12.0),
                  if (chart)
                    _hxCompare(recs)
                  else if (notes.isEmpty)
                    Text('ยังไม่มีบันทึกทางการพยาบาล',
                        style: _t(13.0, color: _ink3, weight: FontWeight.w500))
                  else
                    for (final (i, n) in notes.indexed) row(i, n),
                ]),
          );
    return _clyInfoPage(
        'กิจกรรมพยาบาล', 'บันทึกการพยาบาลตามเวลา', 'nurse_act', const [],
        empty: all.isEmpty && _allTasks.isEmpty,
        emptyTitle: 'ยังไม่มีกิจกรรมพยาบาล',
        emptySub: 'บันทึกได้ที่เมนูการพยาบาลทางขวา\nรายการจะเรียงตามเวลาที่นี่',
        by: last?.by ?? '-',
        at: last == null ? '' : _clock(last.time),
        // แถบ tab เต็มความกว้างใต้หัวหน้า (ในคอลัมน์ข้างรูปแคบไป)
        below: tabBar,
        // มือถือ: สารบัญหมวดคำสั่ง + บันทึก โผล่เมื่อ hero หุบ (ผู้ใช้ 2026-12-14 ทำ กิจกรรมพยาบาล ต่อ)
        // มือถือ: หน้านี้เหลือบันทึกเป็นหลัก ไม่มีหมวดคำสั่งให้ข้าม = ไม่มีสารบัญ
        index: false,
        indexNames: [
          if (_actKind == null || _actKind == 'รับคำสั่งแพทย์')
            for (final g in _nurseOrderCats()) g,
          'บันทึกทางการพยาบาล',
        ],
        // คำสั่งแพทย์ตามหมวด + สถานะ (ต้นแบบหน้ากิจกรรมพยาบาล HOSxP) เหนือไทม์ไลน์
        // แสดงผลอย่างเดียว · รับคำสั่งที่แผงขวา
        extra: [
          // มือถือ (ผู้ใช้ 2026-12-18 "หน้านี้มีประโยชน์อะไร ... ซ้ำกับหน้าคำสั่งแพทย์"):
          // หน้านี้ = สิ่งที่พยาบาลทำ/บันทึกแล้ว · บันทึกทางการพยาบาลบนสุด เด่นที่สุด
          // คำสั่งที่ต้องทำ = ทางลัดแถวเดียวไปหน้าคำสั่งแพทย์ (รับคำสั่งได้จริงที่นั่น) ไม่แสดงรายการซ้ำ
          // สรุป AI + ตัวเลข = ท้ายหน้า
          // แท็บเล็ตใช้โครงเดียวกัน (ผู้ใช้ 2026-12-18 "ปรับ tablet เป็นแบบนี้ด้วย")
          timeline,
          const SizedBox(height: 16.0),
          if (_allTasks.isNotEmpty) ...[
            _actOrdersLink(),
            const SizedBox(height: 16.0),
          ],
          if (_actKind == null && ErAi.can(ErAiPart.draft)) _nurseInsight(),
        ]);
  }

  /// เทียบซักประวัติทุกครั้ง: กราฟต่อค่า (เส้นโค้ง ค่ากำกับทุกจุด เวลาใต้จุด ครั้งล่าสุดจุดใหญ่)
  /// แล้วตารางข้อมูลอื่นเทียบทีละครั้ง (เปลี่ยนจากครั้งก่อน = ตัวหนาน้ำเงิน)
  Widget _hxCompare(List<Map<String, String>> recs) {
    List<double> nums(String? v) => [
          for (final m in RegExp(r'\d+(\.\d+)?').allMatches(v ?? ''))
            double.parse(m.group(0)!)
        ];
    String timeOf(Map<String, String> r) =>
        r['เวลา'] == null ? '' : '${r['เวลา']} น.';
    String fmt(String key, double v) => key.startsWith('อุณหภูมิ')
        ? v.toStringAsFixed(1)
        : v == v.roundToDouble()
            ? v.toInt().toString()
            : v.toStringAsFixed(1);
    // ลำดับเดียวกับการ์ด V/S ในหน้าซักประวัติ: น้ำหนัก ส่วนสูง รอบเอว เส้นรอบศีรษะ
    // แล้ว BP HR RR BT SpO₂
    const metrics = [
      ('น้ำหนัก (kg)', 'น้ำหนัก', 'kg'),
      ('ส่วนสูง (cm)', 'ส่วนสูง', 'cm'),
      ('รอบเอว (cm)', 'รอบเอว', 'cm'),
      ('เส้นรอบศีรษะ (cm)', 'เส้นรอบศีรษะ', 'cm'),
      ('ความดันโลหิต (mmHg)', 'ความดันโลหิต', 'mmHg'),
      ('อัตราการเต้นหัวใจ (bpm)', 'อัตราการเต้นหัวใจ', 'bpm'),
      ('อัตราการหายใจ (/min)', 'อัตราการหายใจ', '/min'),
      ('อุณหภูมิ (°C)', 'อุณหภูมิ', '°C'),
      ('ออกซิเจนในเลือด (%)', 'ออกซิเจนในเลือด', '%'),
    ];
    final charted = [
      for (final m in metrics)
        if (recs.any((r) => nums(r[m.$1]).isNotEmpty)) m
    ];

    // ช่วงค่าปกติ (ตัวบนของ BP) ใช้วาดแถบในกราฟ · เกณฑ์เดียวกับ _vsBad
    (double, double)? refOf(String key) => switch (key) {
          final k when k.startsWith('อุณหภูมิ') => (36.5, 37.5),
          final k when k.startsWith('ความดัน') => (90.0, 139.0),
          final k when k.startsWith('อัตราการเต้น') => (60.0, 100.0),
          final k when k.startsWith('อัตราการหายใจ') => (12.0, 20.0),
          final k when k.startsWith('ออกซิเจน') => (92.0, 100.0),
          _ => null,
        };

    Widget tile((String, String, String) m) {
      final (key, name, unit) = m;
      // แกน x เดียวกันทุกการ์ด = ซักประวัติทุกครั้ง · ครั้งที่ไม่ได้วัด = ช่องว่าง
      final vals = [for (final r in recs) nums(r[key])];
      final idx = [
        for (var i = 0; i < vals.length; i++)
          if (vals[i].isNotEmpty) i
      ];
      final last = idx.last;
      final lastV = vals[last];
      final bp = key.startsWith('ความดัน');
      final bad = _vsBad(key, recs[last][key]!);
      final ref = _vsRefOf(key);
      return Container(
        padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 10.0),
        decoration: BoxDecoration(
          color: _panelSoft,
          borderRadius: BorderRadius.circular(8.0),
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(13.5, color: _inkTitle, weight: FontWeight.w600)),
            ),
            if (ref != null)
              Text('ปกติ $ref',
                  style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
          ]),
          const SizedBox(height: 2.0),
          Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                    bp && lastV.length > 1
                        ? '${fmt(key, lastV[0])}/${fmt(key, lastV[1])}'
                        : fmt(key, lastV[0]),
                    style: _num(22.0,
                        color: bad ? _vsHot : _inkTitle,
                        weight: FontWeight.w700)),
                const SizedBox(width: 4.0),
                Text(unit,
                    style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
                if (idx.length > 1) ...[
                  const SizedBox(width: 8.0),
                  _vsDeltaChip(
                      vals[idx.first][0], lastV[0], bad ? _vsHot : _ink2),
                ] else ...[
                  const SizedBox(width: 8.0),
                  Text('วัดครั้งเดียว',
                      style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
                ],
              ]),
          const SizedBox(height: 6.0),
          SizedBox(
            // สูงเท่ากันทุกใบ: การ์ดแถวเดียวกันขอบล่างตรงกัน (BP ต้องมีที่ให้ค่าตัวล่าง)
            height: 96.0,
            child: CustomPaint(
              size: Size.infinite,
              painter: _HxCmpChart(
                values: [for (final v in vals) v.isEmpty ? null : v[0]],
                values2: bp
                    ? [for (final v in vals) v.length > 1 ? v[1] : null]
                    : null,
                labels: [for (final v in vals) v.isEmpty ? '' : fmt(key, v[0])],
                ref: refOf(key),
              ),
            ),
          ),
          const SizedBox(height: 4.0),
          // เวลาใต้แต่ละช่อง (ช่องกว้างเท่ากัน = ตรงกับจุดในกราฟ) เฉพาะครั้งที่วัด
          // ช่องแคบ (หลายครั้ง) = แสดงแค่ครั้งแรกกับครั้งล่าสุดที่วัด ไม่ให้เวลาชนกัน
          LayoutBuilder(builder: (context, box) {
            final roomy = box.maxWidth / recs.length >= 60.0;
            return Row(children: [
              for (var i = 0; i < recs.length; i++)
                Expanded(
                  child: Text(
                      vals[i].isNotEmpty &&
                              (roomy || i == idx.first || i == last)
                          ? timeOf(recs[i])
                          : '',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.visible,
                      softWrap: false,
                      style: _num(11.0,
                          color: i == last ? _inkTitle : _ink3,
                          weight: FontWeight.w500)),
                ),
            ]);
          }),
        ]),
      );
    }

    // ตารางข้อมูลอื่น (ไม่ใช่ค่าที่มีกราฟแล้ว) แถวที่ว่างทุกครั้งไม่แสดง
    final keys = <String>[];
    final cells = <Map<String, String>>[];
    final skip = {for (final m in charted) m.$1, 'อาการสำคัญ'};
    for (final r in recs) {
      final m = <String, String>{};
      for (final (sec, rows) in _hxSections(r)) {
        if (sec == 'สัญญาณชีพ') continue;
        for (final (k, v, _) in rows) {
          if (skip.contains(k)) continue;
          m[k] = v;
          if (!keys.contains(k)) keys.add(k);
        }
      }
      cells.add(m);
    }
    keys.removeWhere((k) => cells.every((m) => (m[k] ?? '-') == '-'));

    final table = Table(
      columnWidths: const {0: FixedColumnWidth(150.0)},
      defaultColumnWidth: const FixedColumnWidth(140.0),
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        TableRow(
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFE8EAED)))),
          children: [
            const SizedBox.shrink(),
            for (final (i, r) in recs.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ครั้งที่ ${i + 1}',
                          style: _t(12.5,
                              color: _inkTitle, weight: FontWeight.w600)),
                      Text(timeOf(r),
                          style: _num(11.5,
                              color: _ink3, weight: FontWeight.w500)),
                    ]),
              ),
          ],
        ),
        for (final k in keys)
          TableRow(children: [
            Padding(
              padding: const EdgeInsets.only(top: 8.0, right: 12.0),
              child: Text(k,
                  style: _t(12.5, color: _ink2, weight: FontWeight.w500)),
            ),
            for (final (i, m) in cells.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 8.0, right: 12.0),
                child: Builder(builder: (_) {
                  final v = m[k] ?? '-';
                  final changed = i > 0 && v != (cells[i - 1][k] ?? '-');
                  return Text(v,
                      style: _t(12.5,
                          color: changed ? _blue : _inkTitle,
                          weight: changed ? FontWeight.w700 : FontWeight.w500));
                }),
              ),
          ]),
      ],
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (charted.isEmpty)
        Text('ยังไม่มีค่าสัญญาณชีพให้เทียบ',
            style: _t(13.0, color: _ink3, weight: FontWeight.w500))
      else
        LayoutBuilder(builder: (context, box) {
          final cols = box.maxWidth >= 520.0 ? 2 : 1;
          final w = (box.maxWidth - 12.0 * (cols - 1)) / cols;
          // จำนวนคี่: ใบท้ายเต็มแถว ไม่ให้อยู่เดี่ยวครึ่งแถว
          final wide = cols == 2 && charted.length.isOdd;
          return Wrap(spacing: 12.0, runSpacing: 12.0, children: [
            for (final (i, m) in charted.indexed)
              SizedBox(
                  width: wide && i == charted.length - 1 ? box.maxWidth : w,
                  child: _Appear(index: i, child: tile(m))),
          ]);
        }),
      if (keys.isNotEmpty) ...[
        const SizedBox(height: 20.0),
        Text('ข้อมูลอื่น',
            style: _t(14.0, color: _inkTitle, weight: FontWeight.w600)),
        const SizedBox(height: 2.0),
        Text('ตัวหนาสีน้ำเงิน คือค่าที่เปลี่ยนจากครั้งก่อน',
            style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
        const SizedBox(height: 10.0),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: table),
      ],
    ]);
  }

  /// แท็บการส่งตรวจ: ข้อมูลจากจุดคัดกรอง
  Widget _clyTriageSent() {
    final vsRows = _clyTriRows({
      'Vital Sign',
      'การประเมินระดับความรู้สึกตัว (GCS)',
      'ระดับความเจ็บปวด',
      'รูม่านตา (Pupils)'
    });
    var esiRows = _clyTriRows({'ระดับความเร่งด่วน (ESI)', 'ผู้คัดกรอง'});
    // ผู้ป่วยใหม่: ระดับที่ตัวผู้ป่วย + คนที่คัดแยกล่าสุดจริง (มีข้อมูลส่งตรวจแล้วเท่านั้น)
    if (_case.blank && vsRows.isNotEmpty) {
      final p = _caseP();
      final log = _triLog[p.hn]?.lastOrNull;
      esiRows = [
        if (p.esi case final e?)
          ('ระดับความเร่งด่วน (ESI)', 'ESI ${e.level} · ${e.label}', false),
        if (log != null)
          ('พยาบาลคัดกรอง / เวลา', '${log.$6} · ${_qClock(log.$1)} น.', false),
      ];
    }
    String val(List<(String, String, bool)> rows, String k) =>
        rows.where((r) => r.$1.startsWith(k)).firstOrNull?.$2 ?? '-';
    // มือถือ: ทุกค่าเป็น widget ชุดเดียวกับหน้าผู้ป่วย (ผู้ใช้ 2026-12-14 "ทำเป็น widget สิ" · "พวกนี้ล่ะ")
    // สัญญาณชีพ = น้ำหนัก/ส่วนสูง bento + การ์ดสัญญาณชีพรอบคัดกรอง + ไทล์ความรู้สึกตัว | ความเจ็บปวด
    // ระดับ ESI = การ์ดระดับ + ผู้คัดกรอง/เวลา
    Widget? vsCustom;
    Widget? esiCustom;
    if (_ptPhone) {
      final conscious = val(vsRows, 'ความรู้สึกตัว');
      final pain = val(vsRows, 'ระดับความเจ็บปวด');
      final painN = int.tryParse(pain.split(' ').first);
      vsCustom =
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _ptBodyBento(),
        const SizedBox(height: 8.0),
        ..._ptVsGrid(first: true),
        const SizedBox(height: 8.0),
        SizedBox(
          height: 76.0,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
                child: _ptTile('ความรู้สึกตัว', conscious, '', '', false,
                    w: null, h: null)),
            const SizedBox(width: 8.0),
            Expanded(
                child: _ptTile(
                    'ความเจ็บปวด',
                    painN?.toString() ?? pain,
                    painN == null ? '' : '/10',
                    // ช่องแคบ ไม่ใส่ค่าปกติ (ถูกตัด) · เกินเกณฑ์ = เหรียญเตือน + ค่าแดง
                    '',
                    painN != null && painN > 3,
                    w: null,
                    h: null)),
          ]),
        ),
      ]);
      final esi = val(esiRows, 'ระดับความเร่งด่วน').split(' · ');
      final by = val(esiRows, 'พยาบาลคัดกรอง').split(' · ');
      final p = _caseP();
      final col = p.esi?.color ?? _ink2;
      // สายรัด ESI isometric ล้นขอบขวาของการ์ด (ชุดเดียวกับการ์ดโปรไฟล์ผู้ป่วย) ผู้ใช้ 2026-12-14 "wristband สิ"
      final iso = Matrix4.identity()
        ..scaleByDouble(1.7, 0.577 * 1.7, 1.0, 1.0)
        ..rotateZ(-math.pi / 4);
      Widget band() =>
          _esiBand(p, col, t: 1.0, label: 'ESI ${p.esi?.level ?? '-'}');
      esiCustom = Container(
        height: 96.0,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child: Stack(children: [
          if (p.esi != null)
            Positioned(
              top: -30.0,
              right: -70.0,
              width: 220.0,
              height: 156.0,
              child: IgnorePointer(
                child: Center(
                  child: OverflowBox(
                    maxWidth: 360.0,
                    maxHeight: 360.0,
                    child: Stack(alignment: Alignment.center, children: [
                      // ความหนาสาย = เงาสีเข้มเยื้องลงล่าง
                      Transform.translate(
                        offset: const Offset(0.0, 3.0),
                        child: Transform(
                          alignment: Alignment.center,
                          transform: iso,
                          child: ColorFiltered(
                            colorFilter: const ColorFilter.mode(
                                Color(0x59000000), BlendMode.srcATop),
                            child: band(),
                          ),
                        ),
                      ),
                      Transform(
                          alignment: Alignment.center,
                          transform: iso,
                          child: _PtGlint(child: band())),
                    ]),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 16.0,
            top: 0.0,
            bottom: 0.0,
            right: 120.0,
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(esi.first,
                      style:
                          _t(17.0, color: _inkTitle, weight: FontWeight.w500)),
                  if (esi.length > 1)
                    Text(esi.sublist(1).join(' '),
                        style: _t(13.5, color: col, weight: FontWeight.w500)),
                  const SizedBox(height: 4.0),
                  Text(
                      [
                        if (by.first != '-') 'คัดกรองโดย ${by.first}',
                        if (by.length > 1) 'เวลา ${by.sublist(1).join(' ')}',
                      ].join(' '),
                      style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
                ]),
          ),
        ]),
      );
    }
    return _clyInfoPage(
        emptyTitle: 'ยังไม่มีข้อมูลการส่งตรวจ',
        emptySub: 'ข้อมูลจะแสดงเมื่อพยาบาลคัดกรองบันทึก',
        'การส่งตรวจ',
        'ข้อมูลที่บันทึกจากหน้าคัดกรองและส่งตรวจ',
        'triage',
        [
          ('อาการ', _clyTriRows({'ประเภทผู้ป่วย', 'อาการสำคัญ'})),
          // มือถือ: ทุกแถวอยู่ใน widget แล้ว = ไม่มีแถวซ้ำ
          ('สัญญาณชีพ', _ptPhone ? const [] : vsRows),
          ('ระดับ ESI', _ptPhone ? const [] : esiRows),
        ],
        // มือถือ: สารบัญหัวข้อโผล่เมื่อ hero หุบ (ผู้ใช้ 2026-12-14 ทำ การส่งตรวจ ต่อ)
        index: _ptPhone,
        custom: {
          if (vsCustom != null) 'สัญญาณชีพ': vsCustom,
          if (esiCustom != null) 'ระดับ ESI': esiCustom,
        });
  }

  /// แถวสัญญาณชีพที่การ์ด (_ptVsGrid) แสดงแล้ว
  bool _clyVsInCard(String label) => const [
        'อุณหภูมิ',
        'ความดัน',
        'อัตราการเต้น',
        'อัตราการหายใจ',
        'ออกซิเจน',
        'การลืมตา',
        'ตอบสนองการพูด',
        'การเคลื่อนไหว',
        'รูม่านตา',
      ].any(label.startsWith);

  Widget? _clyTabBody() {
    if (_detailTab == _ftTab && _ftOf(_caseP().hn).isEmpty) _detailTab = 0;
    if (_detailTab == 1) return _clyTriageBody();
    // แท็บแล็บ: เลือกรายการเปรียบเทียบข้าม visit ก่อน แล้วตามด้วยตารางผลเต็ม
    // แบบหน้าการสั่ง Lab ของ HOSxP: รายการใบสั่ง → แตะใบ → ผลของใบนั้น (ปุ่มกลับติดบน)
    if (_detailTab == 6) {
      return ValueListenableBuilder<String?>(
        valueListenable: _labOpen,
        builder: (context, open, _) {
          final orders = _labOrders();
          final o =
              orders.where((x) => '${_case.hn}|${x.no}' == open).firstOrNull;
          if (o != null) {
            // มีค่าตัวเลขให้วาดกราฟ = มีปุ่มสลับโหมด ผลตรวจ | กราฟเทียบ
            // ปุ่มกราฟเทียบ: มีรายการที่มีผลมากกว่า 1 ครั้งอย่างน้อย 1 รายการ
            final chartable = !o.pending &&
                o.sheet != erSheetSelf &&
                _labTrendable(o).isNotEmpty;
            return ValueListenableBuilder<bool>(
              valueListenable: _labChart,
              builder: (context, chart, _) => Column(children: [
                // มือถือ: แถบแท็บ ผลตรวจ | กราฟเทียบ แบบหน้า CC/HPI ใต้แถบบน (สารบัญเอาออก ผู้ใช้ 2026-12-11)
                // พื้นขาวบนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15 "tab bar สีขาว")
                if (_ptPhone && chartable) ...[
                  Container(
                    height: 48.0,
                    color: _panel,
                    child: Row(children: [
                      for (final (c, label) in const [
                        (false, 'ผลตรวจ'),
                        (true, 'กราฟเทียบ')
                      ])
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (chart == c) return;
                              HapticFeedback.selectionClick();
                              _labChart.value = c;
                            },
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(label,
                                      style: _t(15.0,
                                          color: chart == c ? _inkTitle : _ink3,
                                          weight: chart == c
                                              ? FontWeight.w700
                                              : FontWeight.w500)),
                                  const SizedBox(height: 12.0),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    height: 2.5,
                                    color:
                                        chart == c ? _blue : Colors.transparent,
                                  ),
                                ]),
                          ),
                        ),
                    ]),
                  ),
                  const Divider(height: 0.5, thickness: 0.5, color: _line),
                ],
                // ใต้ชื่อใบ = วันเวลารายงานผล (ยังไม่รายงาน = รอผล)
                _labBackBar(
                  '${o.sheet.replaceFirst(RegExp(r'^ใบสั่ง\s*LAB\s*'), '')}  #${o.no}',
                  sub: o.pending
                      ? 'รอผล'
                      : 'รายงานผล ${_labThDate(o.date)} ${_clock(_labHm(o.time, o.recv + o.report))}',
                  // สถานะผลมุมขวาบน: แตะ = timeline ของใบ
                  trail: _labStatusBadge(o),
                ),
                Expanded(
                  // เงาบาง ๆ ใต้แถบแท็บเมื่อเนื้อหาเลื่อนลอดใต้ (แบบหน้า CC/HPI · ผู้ใช้ย้ำ 2026-12-11)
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
                          child: ListView(
                        padding: const EdgeInsets.all(12.0),
                        // key ตามใบ + โหมด: เปิดใบใหม่/สลับโหมด = เล่น appear ใหม่
                        children: [
                          KeyedSubtree(
                              key: ValueKey(
                                  '${_case.hn}|${o.no}|${chart && chartable}'),
                              child: chart && chartable
                                  // กราฟเทียบ + Insight ล่างสุด (ชุดเดียวกับหน้าผลตรวจ)
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                          StatefulBuilder(
                                              builder: (_, ss) =>
                                                  _labCompareChart(o, ss)),
                                          const SizedBox(height: 12.0),
                                          _Appear(
                                              index: 4,
                                              child: StatefulBuilder(
                                                  builder: (_, ss) =>
                                                      _labInsight(
                                                          o, _labCard, ss))),
                                        ])
                                  : _labOrderDetail(o)),
                        ],
                      )),
                      if (_ptPhone)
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
          }
          // โครงหน้าเดียวกับหน้ายา/กิจกรรมพยาบาล · ดูผลได้ 2 แบบ (ER-7721):
          // ตามใบสั่ง (เลือกใบดูรายละเอียด) · ผลทุกใบเรียงตามวัน
          return _clyInfoPage(
              'Lab', 'ผลตรวจทางห้องปฏิบัติการทุกครั้งที่มา', 'lab', const [],
              by: '-',
              empty: orders.isEmpty,
              emptyTitle: 'ยังไม่มีผล Lab',
              emptySub:
                  'สั่งตรวจได้ที่เมนูสั่งการรักษา\nผลจะแสดงที่นี่เมื่อห้องปฏิบัติการรายงาน',
              heroArt: SizedBox.square(
                dimension: 200.0,
                child: Padding(
                  // ขวดเอียงไปขวา: เว้นขวาไม่ให้โดนขอบการ์ดตัด · ก้นขวดยืนเหนือเส้นใต้แท็บ
                  padding: const EdgeInsets.fromLTRB(56.0, 36.0, 30.0, 6.0),
                  child: Image.asset('assets/images/er_os_lab.png',
                      fit: BoxFit.contain, alignment: Alignment.bottomRight),
                ),
              ),
              // การ์ดเปรียบเทียบผล Lab และมุมมอง ผลทุกใบ เอาออกก่อน (2026-11-09)
              // เลือกวันที่มา แสดงเฉพาะใบของวันนั้น (ไม่ไล่ยาวทุกครั้งที่มา)
              // แถบวันที่มีผล Lab เป็นแท็บใต้หัวหน้า (แท็บแรก = ล่าสุด)
              // มือถือ: ปุ่มเลือกวันอยู่ขวาของหัวรายการ (ไม่มีแถบบน ผู้ใช้ 2026-12-11)
              below: _ptPhone
                  ? null
                  : Transform.translate(
                      offset: const Offset(-12.0, 0.0),
                      child: _labDayPicker(orders),
                    ),
              // เปลี่ยนแท็บวัน = สร้างรายการใหม่ (key) ให้การ์ดไล่ขึ้นทีละใบ ไม่ซ้อนจางของเดิม
              extra: [
                KeyedSubtree(
                  key: ValueKey('lab-orders${_labDayOf(orders)}'),
                  // มือถือ: ปุ่มเลือกวันย้ายไปแถบหัว (ผู้ใช้ 2026-12-14 "date drop down move up to header")
                  child: _labOrderList(_labDayOrders(orders)),
                ),
              ]);
        },
      );
    }
    // แท็บยา: หน้าข้อมูลแบบเดียวกับกิจกรรมพยาบาล · แท็บ ยา | ค่าบริการ
    if (_detailTab == 5) return _clyMedsPage();
    // แท็บสัญญาณชีพ: หน้าข้อมูลแบบเดียวกับหน้ายา (table_view.dart)
    if (_detailTab == 4) return _clyVitalsPage();
    if (_detailTab == _feeTab) return _clyFeesPage();
    final table =
        _detailTab < _tabTables.length ? _tabTables[_detailTab] : null;
    if (table != null && (_tableOnly || (_hasToggle && _tableView))) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: _Appear(
            index: 0, child: ErDetailTable(hn: _caseP().hn, tab: table)),
      );
    }
    return switch (_detailTab) {
      2 => _examPage(),
      // สั่งการรักษาใน workflow: สำรับการ์ดเต็มความสูงแผง (ไม่อยู่ในรายการเลื่อน)
      3 when _soDeckOn => _soDeck(),
      // แท็บคำสั่งแพทย์: หน้าข้อมูลแบบ EMR (tab ครั้งที่บันทึก + การ์ด One Day / Continuation)
      3 => _orderRecord(),
      8 => _kbPanel(),
      _apptTab => _apptTabBody(),
      _mcTab => _mcTabBody(),
      _csTab => _csList(),
      _obsTab => _obsTabBody(),
      _accTab => _accTabBody(),
      _xrayTab => _xrayTabBody(),
      _nurseTab => _clyNurseActPage(),
      _ftTab => _ftTabBody(),
      _reDiagTab => _reDiagPage(),
      9 => _emrTab(),
      10 => _progressTab(),
      _ => null,
    };
  }

  /// หน้ายา: คำสั่งยาและเวชภัณฑ์อย่างเดียว (ค่าบริการแยกไปเมนู อื่น ๆ)
  Widget _clyMedsPage() {
    final hn = _caseP().hn;
    final meds = erTablesFor(hn, ErTab.meds).first;
    // บันทึกล่าสุด = ยาที่ให้ล่าสุด (ไม่ใช่ผู้คัดกรอง)
    final given = [
      for (final r in meds.rows)
        if (r.length > 10 && r[8] == 'ให้แล้ว') r
    ]..sort((a, b) => a[9].compareTo(b[9]));
    return _clyInfoPage(
        'ยา', 'คำสั่งยาและเวชภัณฑ์ของการมาครั้งนี้', 'med', const [],
        empty: meds.rows.isEmpty,
        emptyTitle: 'ยังไม่มีคำสั่งยา',
        emptySub:
            'สั่งยาได้ที่เมนูสั่งการรักษา\nรายการจะแสดงที่นี่เมื่อแพทย์สั่ง',
        by: given.isEmpty ? '-' : given.last[10],
        at: given.isEmpty ? '' : _clock(given.last[9]),
        // ขวดยาเป็นภาพทรงสูง: เว้นขอบบนซ้ายในกรอบ (ช่องภาพย่อทั้งกรอบให้พอดี)
        // ขวดจึงเหลือราว 65% ไม่เด่นกว่าหัวข้อ
        heroArt: SizedBox.square(
          dimension: 200.0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(70.0, 70.0, 0.0, 0.0),
            child: Image.asset('assets/images/er_os_med.png',
                fit: BoxFit.contain, alignment: Alignment.bottomRight),
          ),
        ),
        extra: [
          ValueListenableBuilder<Set<String>>(
            valueListenable: erTableHighlight,
            builder: (_, hl, __) => _medListCard(meds, hl),
          ),
        ]);
  }

  /// หน้าค่าบริการ (เมนู อื่น ๆ): ยอดรวม + แยกหมวด
  Widget _clyFeesPage() => _clyInfoPage(
      'ค่าบริการ', 'ค่าบริการของการมาครั้งนี้', 'fee', const [],
      by: '-',
      empty: erServiceTable(_caseP().hn).rows.isEmpty,
      emptyTitle: 'ยังไม่มีค่าบริการ',
      emptySub: 'ค่ายา ค่าตรวจ และค่าหัตถการ\nจะแสดงที่นี่เมื่อมีรายการ',
      // มือถือ: สารบัญหมวดค่าบริการ โผล่เมื่อ hero หุบ (ผู้ใช้ 2026-12-14 "add index")
      index: _ptPhone,
      indexNames: {
        for (final r in erServiceTable(_caseP().hn).rows)
          _mv(r, 5).isEmpty ? 'อื่น ๆ' : _mv(r, 5)
      }.toList(),
      // ใบเสร็จจาก Figma (HOSXP V6 ER 932:2447) · หัวหน้านี้เตี้ย (ไม่มีแท็บ) ภาพจึงแทบเต็มกรอบ
      heroArt: SizedBox.square(
        dimension: 200.0,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10.0, 0.0, 0.0, 0.0),
          child: Image.asset('assets/images/er_hero_fee.png',
              fit: BoxFit.contain, alignment: Alignment.bottomRight),
        ),
      ),
      extra: [
        ValueListenableBuilder<Set<String>>(
          valueListenable: erTableHighlight,
          builder: (_, hl, __) => _medFeeCard(erServiceTable(_caseP().hn), hl),
        ),
      ]);

  /// ค่าในตาราง ('-' = ว่าง)
  String _mv(List<String> r, int i) {
    final x = i < r.length ? r[i].trim() : '';
    return x == '-' ? '' : x;
  }

  bool _mHit(List<String> r, Set<String> hl) =>
      hl.isNotEmpty && r.any((c) => erHighlightTokens(c).any(hl.contains));

  BoxDecoration get _mCardDeco => BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      );

  /// ยา: ที่ต้องให้เด่นสุด (กรอบกรมท่า) · ให้แล้วเป็นแถวสั้น ✓ ล่าสุดก่อน พับได้
  // คอลัมน์: 0 เวลาสั่ง 1 ชื่อ 2 Dose 3 Route 4 ความถี่ 5 จำนวน 6 หน่วย 7 ผู้สั่ง 8 สถานะ 9 เวลาให้ 10 ผู้ให้
  Widget _medListCard(ErTable t, Set<String> hl) {
    bool given(List<String> r) => _mv(r, 8) == 'ให้แล้ว';
    String how(List<String> r) => [
          for (final i in [2, 3, 4])
            if (_mv(r, i).isNotEmpty) _mv(r, i)
        ].join('   ');
    final wait = [
      for (final r in t.rows)
        if (!given(r)) r
    ]..sort((a, b) => _mv(a, 0).compareTo(_mv(b, 0)));
    final done = [
      for (final r in t.rows)
        if (given(r)) r
    ]..sort((a, b) => _mv(b, 9).compareTo(_mv(a, 9)));
    final orderers = {
      for (final r in t.rows)
        if (_mv(r, 7).isNotEmpty) _mv(r, 7)
    };

    // มือถือ: ไม่ซ้อนการ์ด · หัวกลุ่มสถานะ = เหรียญ + ชื่อสถานะ + จำนวน (แบบหน้ากิจกรรมพยาบาล)
    // แถว = ชื่อยาเต็มกว้าง · วิธีให้ · บรรทัดเวลา (สั่ง/ให้ + ผู้ให้) ใต้ชื่อ ไม่แย่งที่ด้านขวา
    // แสดงครบทุกรายการ (ไม่พับ) ผู้ใช้ 2026-12-14 "mobile responsive" หน้ายา
    if (_ptPhone) {
      Widget head(bool ok, String text, bool first) => Padding(
            padding: EdgeInsets.only(top: first ? 12.0 : 18.0, bottom: 2.0),
            child: Row(children: [
              SizedBox.square(
                dimension: 20.0,
                child: FittedBox(
                    child: ok
                        ? const _SoStatusCoin.done()
                        : const _SoStatusCoin.wait()),
              ),
              const SizedBox(width: 8.0),
              Text(text,
                  style: _t(13.5,
                      color: ok ? _green : _ink2, weight: FontWeight.w500)),
            ]),
          );
      Widget prow(List<String> r, bool first) {
        final ok = given(r);
        final qty =
            _mv(r, 5).isEmpty ? '' : 'เบิก ${_mv(r, 5)} ${_mv(r, 6)}'.trim();
        final meta = ok
            ? 'ให้ ${_clock(_mv(r, 9))} ${_mv(r, 10)}'
            : [
                'สั่ง ${_clock(_mv(r, 0))}',
                if (_mv(r, 8) == 'จ่ายแล้ว')
                  'ห้องยาจ่ายแล้ว'
                else if (qty.isNotEmpty)
                  qty,
              ].join('  ');
        return Container(
          decoration: BoxDecoration(
            color: _mHit(r, hl) ? _blue.withValues(alpha: 0.08) : null,
            border: first
                ? null
                : const Border(top: BorderSide(color: _line, width: 0.5)),
          ),
          // เส้นคั่นเยื้องตามชื่อยา (ไม่ยาวถึงใต้เหรียญหัวกลุ่ม)
          margin: const EdgeInsets.only(left: 28.0),
          padding: const EdgeInsets.symmetric(vertical: 10.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_mv(r, 1),
                style: _t(15.0,
                    color: _inkTitle, weight: FontWeight.w500, height: 1.35)),
            if (how(r).isNotEmpty)
              Text(how(r),
                  style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
            const SizedBox(height: 2.0),
            Text(meta, style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
          ]),
        );
      }

      // การ์ดขาวบนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15 "FFFFFF as surface")
      return Container(
        padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 6.0),
        decoration: BoxDecoration(
            color: _panel, borderRadius: BorderRadius.circular(16.0)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('ยาและเวชภัณฑ์',
              style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
          if (orderers.length == 1)
            Text('สั่งโดย ${orderers.first}',
                style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
          if (wait.isNotEmpty) ...[
            head(false, 'รอให้ ${wait.length} รายการ', true),
            for (final (i, r) in wait.indexed) prow(r, i == 0),
          ],
          if (done.isNotEmpty) ...[
            head(true, 'ให้แล้ว ${done.length} รายการ', wait.isEmpty),
            for (final (i, r) in done.indexed) prow(r, i == 0),
          ],
        ]),
      );
    }

    // แถวยา: วงสถานะนำหน้า (นาฬิกา = รอให้ · ✓ = ให้แล้ว แบบแผงรับคำสั่งแพทย์)
    // ชื่อ + วิธีให้ ซ้าย · เวลาที่เกี่ยวข้อง ขวา · เส้นคั่นเฉพาะระหว่างแถว
    Widget row(List<String> r, bool first) {
      final ok = given(r);
      final qty =
          _mv(r, 5).isEmpty ? '' : 'เบิก ${_mv(r, 5)} ${_mv(r, 6)}'.trim();
      return Container(
        decoration: BoxDecoration(
          color: _mHit(r, hl) ? _blue.withValues(alpha: 0.08) : null,
          border: first ? null : const Border(top: BorderSide(color: _line)),
        ),
        padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 12.0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // เหรียญสถานะ 2.5D ชุดเดียวกับหน้าคำสั่งแพทย์
          ok ? const _SoStatusCoin.done() : const _SoStatusCoin.wait(),
          const SizedBox(width: 12.0),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_mv(r, 1),
                  style: _t(15.0, color: _ink, weight: FontWeight.w600)),
              const SizedBox(height: 2.0),
              Text(how(r),
                  style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
            ]),
          ),
          const SizedBox(width: 12.0),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(ok ? _clock(_mv(r, 9)) : 'สั่ง ${_clock(_mv(r, 0))}',
                style: _num(13.0, color: _ink, weight: FontWeight.w600)),
            const SizedBox(height: 2.0),
            Text(
                ok
                    ? _mv(r, 10)
                    : _mv(r, 8) == 'จ่ายแล้ว'
                        ? 'ห้องยาจ่ายแล้ว'
                        : qty,
                style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
          ]),
        ]),
      );
    }

    // การ์ดซ้อน: ขาว ขอบ 0.5 · ระยะในแถว (12) น้อยกว่าระยะหัวการ์ด (20)
    Widget nest(List<List<String>> xs) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, r) in xs.indexed) row(r, i == 0),
          ]),
        );

    Widget label(String t) => Padding(
          padding: const EdgeInsets.only(top: 14.0, bottom: 8.0),
          child:
              Text(t, style: _t(13.0, color: _ink2, weight: FontWeight.w700)),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(20.0, 14.0, 16.0, 14.0),
      decoration: _mCardDeco,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('ยาและเวชภัณฑ์',
            style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
        if (orderers.length == 1) ...[
          const SizedBox(height: 2.0),
          Text('สั่งโดย ${orderers.first}',
              style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
        ],
        if (t.rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: Text('ยังไม่มีคำสั่งยา',
                style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
          ),
        if (wait.isNotEmpty) ...[
          label('รอให้ ${wait.length} รายการ'),
          nest(wait),
        ],
        if (done.isNotEmpty) ...[
          label('ให้แล้ว ${done.length} รายการ'),
          // ดูเพิ่มแบบเดียวกับทั้งแอป: หุบเห็นส่วนบน ขอบล่างจาง + ปุ่ม pill เต็มกว้าง
          _soFoldBox(
            open: _medAll,
            onToggle: () => setState(() => _medAll = !_medAll),
            peek: 200.0,
            more: 'ดูรายการ',
            less: 'ซ่อนรายการ',
            child: nest(done),
          ),
        ],
      ]),
    );
  }

  /// ค่าบริการ: ยอดรวมบนหัวการ์ด · แยกหมวดพร้อมยอดย่อย
  // คอลัมน์: 0 เวลา 1 รายการ 2 จำนวน 3 ราคา/หน่วย 4 รวม 5 หมวด 6 สถานะชำระ 7 ผู้สั่ง
  Widget _medFeeCard(ErTable t, Set<String> hl) {
    double n(String v) => double.tryParse(v.replaceAll(',', '')) ?? 0;
    String baht(double v) {
      final p = v.toStringAsFixed(2).split('.');
      return '${p[0].replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}.${p[1]}';
    }

    // ไม่มีราคา (ค่ายายังไม่ต่อข้อมูลจริง) = ไม่นับในยอด และบอกตรง ๆ
    bool priced(List<String> r) => _mv(r, 4).isNotEmpty;
    final total = t.rows.fold<double>(0, (a, r) => a + n(_mv(r, 4)));
    final unpriced = t.rows.where((r) => !priced(r)).length;
    final groups = <String, List<List<String>>>{};
    for (final r in t.rows) {
      (groups[_mv(r, 5).isEmpty ? 'อื่น ๆ' : _mv(r, 5)] ??= []).add(r);
    }
    // ยอดที่ผู้ป่วยต้องจ่ายเอง (สิทธิไม่ครอบคลุม) แยกจากที่เบิกกองทุน
    final self = t.rows
        .where((r) => _mv(r, 6) == 'ผู้ป่วยชำระเอง')
        .fold<double>(0, (a, r) => a + n(_mv(r, 4)));
    final right = erCaseOf(_caseP().hn).right.trim();

    // แถวรายการ: ชื่อ + เวลา (และจำนวน × ราคา ถ้ามากกว่า 1) ซ้าย · ยอดเงินขวา
    Widget row(List<String> r, bool first) => Container(
          decoration: BoxDecoration(
            color: _mHit(r, hl) ? _blue.withValues(alpha: 0.08) : null,
            border: first ? null : const Border(top: BorderSide(color: _line)),
          ),
          padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 12.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_mv(r, 1),
                        style: _t(15.0, color: _ink, weight: FontWeight.w600)),
                    const SizedBox(height: 2.0),
                    Text(
                        [
                          _clock(_mv(r, 0)),
                          if (!priced(r) && _mv(r, 2).isNotEmpty)
                            'เบิก ${_mv(r, 2)} ${_mv(r, 8)}'.trim()
                          else if (n(_mv(r, 2)) > 1)
                            '${_mv(r, 2)} × ${baht(n(_mv(r, 3)))}',
                        ].join('   '),
                        style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
                  ]),
            ),
            const SizedBox(width: 12.0),
            priced(r)
                ? Text(baht(n(_mv(r, 4))),
                    style: _num(15.0, color: _ink, weight: FontWeight.w600))
                : Text('ยังไม่มีราคา',
                    style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
          ]),
        );

    // การ์ดซ้อน: ขาว ขอบ 0.5 · ระยะในแถว (12) น้อยกว่าหัวการ์ด (20)
    Widget nest(List<List<String>> xs) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, r) in xs.indexed) row(r, i == 0),
          ]),
        );

    // มือถือ: ไม่ซ้อนการ์ด (ผู้ใช้ 2026-12-14 ทำ ค่าบริการ ต่อ)
    // สรุปยอดบนแผ่น surface (ยอดรวม ตัวใหญ่ + สิทธิ + ส่วนที่ชำระเอง) · หมวด = หัวข้อ + ยอดย่อย
    // แถว = ชื่อ + เวลา/จำนวน ซ้าย · ยอดเงินขวา · เส้นคั่นเยื้อง
    if (_ptPhone) {
      Widget prow(List<String> r, bool first) => Container(
            decoration: BoxDecoration(
              color: _mHit(r, hl) ? _blue.withValues(alpha: 0.08) : null,
              border: first
                  ? null
                  : const Border(top: BorderSide(color: _line, width: 0.5)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_mv(r, 1),
                          style: _t(15.0,
                              color: _inkTitle,
                              weight: FontWeight.w500,
                              height: 1.35)),
                      Text(
                          [
                            _clock(_mv(r, 0)),
                            if (!priced(r) && _mv(r, 2).isNotEmpty)
                              'เบิก ${_mv(r, 2)} ${_mv(r, 8)}'.trim()
                            else if (n(_mv(r, 2)) > 1)
                              '${_mv(r, 2)} × ${baht(n(_mv(r, 3)))}',
                          ].join('  '),
                          style:
                              _t(12.5, color: _ink3, weight: FontWeight.w500)),
                    ]),
              ),
              const SizedBox(width: 12.0),
              priced(r)
                  ? Text(baht(n(_mv(r, 4))),
                      style:
                          _num(15.0, color: _inkTitle, weight: FontWeight.w600))
                  : Text('ยังไม่มีราคา',
                      style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
            ]),
          );
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // การ์ดขาวบนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15 "FFFFFF as surface")
        Container(
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(16.0),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Text(
                    unpriced > 0
                        ? 'ยอดรวม ${t.rows.length - unpriced} รายการ ยังไม่รวมค่ายา'
                        : 'ยอดรวม ${t.rows.length} รายการ',
                    style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
              ),
              if (right.isNotEmpty && right != '-')
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10.0, vertical: 4.0),
                  decoration: BoxDecoration(
                    color: _phBg,
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                  child: Text('สิทธิ $right',
                      style: _t(12.5, color: _ink2, weight: FontWeight.w500)),
                ),
            ]),
            const SizedBox(height: 4.0),
            Text('฿${baht(total)}',
                style: _num(30.0, color: _inkTitle, weight: FontWeight.w700)),
            if (self > 0)
              Text('ผู้ป่วยชำระเอง ฿${baht(self)}',
                  style: _t(13.0, color: _red, weight: FontWeight.w500)),
          ]),
        ),
        if (t.rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12.0),
            child: Text('ยังไม่มีค่าบริการ',
                style: _t(14.0, color: _ink3, weight: FontWeight.w500)),
          ),
        // หมวดละการ์ดขาว ห่างกัน 12 (หัวหมวด + ยอดย่อย · แถวรายการคั่นเส้นบาง)
        for (final MapEntry(key: g, value: xs) in groups.entries)
          Container(
            key: _clyIdxKey(g),
            margin: const EdgeInsets.only(top: 12.0),
            padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 4.0),
            decoration: BoxDecoration(
                color: _panel, borderRadius: BorderRadius.circular(16.0)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2.0),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: Text(g,
                                  style: _t(17.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w700))),
                          const SizedBox(width: 12.0),
                          Text(
                              xs.any(priced)
                                  ? '฿${baht(xs.fold<double>(0, (a, r) => a + n(_mv(r, 4))))}'
                                  : '${xs.length} รายการ',
                              style: _num(14.0,
                                  color: _ink2, weight: FontWeight.w600)),
                        ]),
                  ),
                  for (final (i, r) in xs.indexed) prow(r, i == 0),
                ]),
          ),
      ]);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 16.0),
      decoration: _mCardDeco,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // หัวการ์ด = ยอดรวม (สิ่งที่มาดูหน้านี้) · ป้ายสิทธิอยู่กึ่งกลางแนวตั้ง
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  unpriced > 0
                      ? 'ยอดรวม ${t.rows.length - unpriced} รายการ ยังไม่รวมค่ายา'
                      : 'ยอดรวม ${t.rows.length} รายการ',
                  style: _t(13.0, color: _ink3, weight: FontWeight.w600)),
              const SizedBox(height: 2.0),
              Text('฿${baht(total)}',
                  style: _num(26.0, color: _inkTitle, weight: FontWeight.w700)),
            ]),
          ),
          if (right.isNotEmpty && right != '-')
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
              decoration: BoxDecoration(
                color: _panelSoft,
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Text('สิทธิ $right',
                  style: _t(12.5, color: _ink2, weight: FontWeight.w600)),
            ),
        ]),
        // แสดงเฉพาะเมื่อผู้ป่วยต้องจ่ายเอง
        if (self > 0) ...[
          const SizedBox(height: 6.0),
          Text('ผู้ป่วยชำระเอง ฿${baht(self)}',
              style: _t(13.0, color: _ink2, weight: FontWeight.w600)),
        ],
        if (t.rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: Text('ยังไม่มีค่าบริการ',
                style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
          ),
        // หมวด: หัวข้อ + ยอดย่อย เป็นข้อความ (ไม่ใช้แถบทึบ) แล้วการ์ดซ้อนของรายการ
        for (final MapEntry(key: g, value: xs) in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Text(g,
                      style: _t(13.0, color: _ink2, weight: FontWeight.w700))),
              const SizedBox(width: 12.0),
              Text(
                  xs.any(priced)
                      ? baht(xs.fold<double>(0, (a, r) => a + n(_mv(r, 4))))
                      : '${xs.length} รายการ',
                  style: _num(13.0, color: _ink2, weight: FontWeight.w700)),
            ]),
          ),
          nest(xs),
        ],
      ]),
    );
  }

  /// ห่อแต่ละชิ้นในหน้าให้ปรากฏไล่กัน (ช่องว่าง SizedBox ไม่นับลำดับ)
  List<Widget> _appearAll(List<Widget> items) {
    var n = 0;
    return [
      for (final w in items)
        w is SizedBox && w.child == null ? w : _Appear(index: n++, child: w)
    ];
  }

  ValueKey<String> get _clyBodyKey => ValueKey(
      'cly$_detailTab$_tableView${_orderEditing ?? ''}${_tplOn ? 'tpl' : ''}');

  /// พื้นการ์ด (clean flat): ขาวเรียบ + เส้นขอบ 0.5 ไม่มีเงา
  /// การ์ดหลักแบบ Google (Ads/AdSense) เดียวกับหน้าคัดกรอง: ขาว ขอบเทา #DADCE0 มุม 16 ไม่มีเงา
  BoxDecoration get _clyCardDeco => BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      );

  /// พื้นการ์ดย่อย (ค่าแต่ละตัว): ขาวเรียบ ขอบบอกสถานะ (แดง = ผิดปกติ)
  /// การ์ดย่อยแบบหน้าคัดกรอง: ขาว ขอบเทามุม 16 · ขอบสีเมื่อบอกสถานะ
  BoxDecoration _clyTileDeco({Color edge = _line}) => BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
            color: edge == _line ? const Color(0xFFDADCE0) : edge,
            width: edge == _line ? 0.5 : 1.5),
      );

  /// การ์ดสัญญาณชีพ: ค่าล่าสุด + แท่งย้อนหลังเล็ก ๆ ต่อค่า
  /// อาการสำคัญ (CC) ตัวเต็ม ย้ายจากแถบบนมาไว้บนสุดของภาพรวม
  /// อาการสำคัญ (บันทึกได้หลายคน เลือกดูของแต่ละคน) + HPI
  /// ภาพประกอบของบันทึกอาการ: ระบบร่างกายที่ถูกพูดถึงก่อนในข้อความ (ไม่เข้าคำไหน = ภาพผู้ป่วยทั่วไป)
  String _ccArt(String text) {
    const map = [
      ('er_pe_sys_extremities', r'ขา|แขน|เข่า|ข้อ|เท้า|มือ|กระดูก|ผิดรูป|ขยับ'),
      ('er_pe_sys_neuro', r'ศีรษะ|หัว|สลบ|ชัก|ซึม|เวียน|หมดสติ|อ่อนแรง'),
      ('er_ros_sys_gi', r'อาเจียน|คลื่นไส้|ท้อง|ถ่าย'),
      ('er_ros_sys_resp', r'หอบ|ไอ|หายใจ|วี้ด|เหนื่อย'),
      ('er_pe_sys_heart', r'หน้าอก|ใจสั่น|แน่นอก'),
      ('er_ros_sys_constitutional', r'ไข้|หนาวสั่น|อ่อนเพลีย'),
    ];
    var best = 'er_pe_sys_ga', at = 1 << 30;
    for (final (img, pat) in map) {
      final i = text.indexOf(RegExp(pat));
      if (i >= 0 && i < at) {
        at = i;
        best = img;
      }
    }
    return 'assets/images/$best.png';
  }

  /// หัวกลุ่มย่อยในการ์ดอาการสำคัญ: เส้นคั่นบาง + ชื่อกลุ่ม (หน้าตาเดียวกันทุกกลุ่ม)
  Widget _ccSecHead(String t) => Padding(
        padding: const EdgeInsets.only(top: 16.0, bottom: 10.0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Divider(height: 1.0, color: _line),
          const SizedBox(height: 14.0),
          Text(t, style: _t(13.5, color: _ink2, weight: FontWeight.w600)),
        ]),
      );

  Widget _clyCc() {
    final c = _case;
    final recs = erCcRecords(c);
    // HPI ที่แพทย์บันทึกใน workflow ก่อน · ไม่มีใช้ของเดิมในแฟ้ม
    String hpi = c.hpi;
    if (_speechHn == c.hn) {
      for (final m in _filled) {
        final v = (m['HPI'] ?? '').trim();
        // ยังเป็น template ที่มีช่อง [ ] ค้าง = ยังเขียนไม่เสร็จ ใช้ของในแฟ้มก่อน
        if (v.isNotEmpty && (!v.contains('[') || c.hpi.isEmpty)) {
          // เอาเครื่องหมาย rich text (# **) ออกก่อนแสดง/คัดลอกในการ์ด
          hpi = _richPlain(v);
          break;
        }
      }
    }
    // หัวแบบการ์ดคำสั่งแพทย์: ชื่อใหญ่ + บรรทัดรอง · ไม่มี avatar ซ้อนบนหัว (ชื่อไม่ถูกตัด)
    // เนื้อหา: อาการล่าสุด (หลายคนบันทึก = สรุป AI) แล้วไทม์ไลน์คอลัมน์เวลาแบบกิจกรรมพยาบาล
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
    final ccCopy = recs.isEmpty ? c.cc : lead;

    // แถวไทม์ไลน์: เวลา | จุด + เส้น | อาการ ณ เวลานั้น + ผู้บันทึก
    Widget tlRow(int i) {
      final r = recs[i];
      final last = i == recs.length - 1;
      // AI บอกสิ่งที่เปลี่ยนในช่วงนั้น (ตัดเวลาที่ AI ใส่ซ้ำหน้าข้อความ) · ไม่มี = ข้อความที่บันทึกจริง
      final note = aiRes != null && i < aiRes.time.length
          ? aiRes.time[i].text
              .replaceFirst(
                  RegExp(r'^\s*\d{1,2}[:.]\d{2}\s*(น\.)?\s*[:\-–·]?\s*'), '')
              .trim()
          : r.text;
      // ไทม์ไลน์แนวนอน เรียงใหม่ → เก่า (ล่าสุดอยู่ซ้ายสุด เห็นก่อนโดยไม่ต้องเลื่อน)
      // บน = รางเวลา: จุด + เส้นเชื่อมไปใบถัดไป · ล่าง = การ์ด: ล่าสุด ขาวขอบเทา ตัวเข้ม
      // ครั้งก่อน พื้นเทาจางไม่มีขอบ ตัวรอง
      final end = i == 0; // ใบขวาสุด (เก่าสุด) ไม่มีเส้นต่อ
      return SizedBox(
        width: 236.0,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(
              width: 10.0,
              height: 10.0,
              decoration: BoxDecoration(
                color: last ? _blue : _panel,
                shape: BoxShape.circle,
                border: Border.all(color: last ? _blue : _g5, width: 2.0),
              ),
            ),
            Expanded(
              child: Container(
                  height: 1.0,
                  margin: const EdgeInsets.only(left: 6.0, right: 6.0),
                  color: end ? Colors.transparent : _line),
            ),
          ]),
          const SizedBox(height: 6.0),
          Row(children: [
            Text(_clock(r.time),
                style: _num(13.0,
                    color: last ? _inkTitle : _ink2, weight: FontWeight.w700)),
            if (last && recs.length > 1) ...[
              const SizedBox(width: 8.0),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 1.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2EAF8),
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Text('ล่าสุด',
                    style: _t(11.0, color: _blue, weight: FontWeight.w600)),
              ),
            ],
          ]),
          const SizedBox(height: 8.0),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(right: 10.0),
              padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 10.0),
              decoration: BoxDecoration(
                color: last ? _panel : const Color(0xFFF4F5F7),
                borderRadius: BorderRadius.circular(12.0),
                border: last
                    ? Border.all(color: const Color(0xFFDADCE0), width: 0.5)
                    : null,
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ข้อความ + ภาพประกอบของระบบร่างกายที่พูดถึงในบันทึกนั้น (ภาพชุด PE/ROS ของแอป)
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(note,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: _t(13.0,
                                    color: last ? _inkTitle : _ink2,
                                    weight: last
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    height: 1.45)),
                          ),
                          const SizedBox(width: 8.0),
                          // ภาพมีพื้นขาวทึบ: คูณสีกับพื้นการ์ด ให้พื้นภาพกลืนกับการ์ดเทา
                          Image.asset(_ccArt(note),
                              width: 40.0,
                              height: 40.0,
                              fit: BoxFit.contain,
                              color: last ? _panel : const Color(0xFFF4F5F7),
                              colorBlendMode: BlendMode.multiply),
                        ]),
                    const SizedBox(height: 10.0),
                    const Spacer(),
                    // ผู้บันทึก: รูปหน้า + ชื่อ + บทบาท ชิดล่างการ์ด
                    Row(children: [
                      _procFaces([r.who]),
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.who,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(12.0,
                                      color: _ink, weight: FontWeight.w600)),
                              Text(r.role,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(11.0,
                                      color: _ink3, weight: FontWeight.w500)),
                            ]),
                      ),
                    ]),
                  ]),
            ),
          ),
        ]),
      );
    }

    // แบ่งเป็น 2 การ์ด (Figma 2026-11-17): บน = อาการสำคัญ (สรุป + อาการตามช่วงเวลา)
    // ขอบล่างขวาของการ์ดบนเว้าเป็นขั้น (_NotchCardBorder) · ล่าง = HPI การ์ดปกติ
    // เลือกครั้งที่บันทึกในไทม์ไลน์ = การ์ดซ้ายแสดงข้อความที่คนนั้นบันทึก · ไม่เลือก = สรุปโดย AI
    final pick =
        _ccPick != null && _ccPick!.$1 == c.hn && _ccPick!.$2 < recs.length
            ? _ccPick!.$2
            : null;
    final pr = pick == null ? null : recs[pick];
    void choose(int? i) {
      HapticFeedback.selectionClick();
      setState(() => _ccPick = i == null ? null : (c.hn, i));
    }

    // ไทม์ไลน์แบบกะทัดรัด (แนวตั้ง): จุด + เส้น · เวลา (ล่าสุด = ป้าย) · อาการ 2 บรรทัด · ผู้บันทึก
    // เรียงใหม่ → เก่า
    Widget tlCompact(int i) {
      final r = recs[i];
      final last = i == recs.length - 1;
      final end = i == 0;
      final note = aiRes != null && i < aiRes.time.length
          ? aiRes.time[i].text
              .replaceFirst(
                  RegExp(r'^\s*\d{1,2}[:.]\d{2}\s*(น\.)?\s*[:\-–·]?\s*'), '')
              .trim()
          : r.text;
      final on = i == pick;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        // แตะ = ดูครั้งนี้ทางซ้าย · แตะซ้ำ = กลับไปสรุปโดย AI (ไม่มีแถวสรุปแยก)
        onTap: () => choose(on ? null : i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: EdgeInsets.only(bottom: end ? 0.0 : 6.0),
          padding: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            color: on ? const Color(0xFFE2EAF8) : _panel,
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                width: 14.0,
                child: Column(children: [
                  const SizedBox(height: 5.0),
                  Container(
                    width: 10.0,
                    height: 10.0,
                    decoration: BoxDecoration(
                      color: last ? _blue : _panel,
                      shape: BoxShape.circle,
                      border: Border.all(color: last ? _blue : _g5, width: 2.0),
                    ),
                  ),
                  if (!end)
                    Expanded(
                        child: Container(
                            width: 1.0,
                            margin: const EdgeInsets.symmetric(vertical: 3.0),
                            color: _line)),
                ]),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.zero,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // บรรทัดหัว: เวลา + ป้าย "ล่าสุด" (ไม่แสดงชื่อผู้บันทึก: ดูได้ในการ์ดซ้ายเมื่อกดเลือก)
                        Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8.0,
                            runSpacing: 2.0,
                            children: [
                              Text(_clock(r.time),
                                  style: _num(13.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w700)),
                              if (last && recs.length > 1)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7.0, vertical: 1.0),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE2EAF8),
                                    borderRadius: BorderRadius.circular(100.0),
                                  ),
                                  child: Text('ล่าสุด',
                                      style: _t(10.5,
                                          color: _blue,
                                          weight: FontWeight.w600)),
                                ),
                            ]),
                        const SizedBox(height: 4.0),
                        // อาการไม่เกิน 2 บรรทัด (ข้อความเต็มดูทางซ้ายเมื่อกดเลือก)
                        Text(note,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _t(13.5,
                                color: _ink,
                                weight: FontWeight.w500,
                                height: 1.5)),
                      ]),
                ),
              ),
            ]),
          ),
        ),
      );
    }

    // จอแคบ (แผงหด/แบ่งจอ): bento เรียงบนลงล่างแทนซ้าย-ขวา
    return LayoutBuilder(builder: (context, box) {
      final narrow = box.maxWidth < 560.0;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // bento: ซ้าย = การ์ดอาการสำคัญ (สรุป) · ขวา = ไทม์ไลน์อาการแบบกะทัดรัด (หลายคนบันทึก) สูงเท่ากัน
        // แฟ้มแท็บ (แบบแฟ้ม One Day / Continuation): แท็บ = ภาพรวม (สรุป AI) + ไทม์ไลน์อาการแต่ละครั้ง
        // เนื้อหา = อาการของแท็บที่เลือก · มุมซ้ายล่างเว้าเดิม (ปุ่มคัดลอก + ที่มา)
        () {
          // ภาพประกอบ (ใบบันทึก + หูฟัง) ขอบล่างจางหาย
          const ccArt = IgnorePointer(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: _ccArtFade,
              child: _CcArt(),
            ),
          );
          // หัวการ์ด (ชื่อ + subtitle) · ในแฟ้มแท็บอยู่กับตัวแฟ้ม ไม่สลับตามแท็บ
          final ccTitle = // จัดกลุ่ม (card sorting 2026-11-17): สรุปอาการ → อาการตามช่วงเวลา → HPI แยกการ์ด
              Padding(
            // เว้นขวาให้ภาพประกอบ
            padding: const EdgeInsets.only(right: 92.0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('อาการสำคัญ',
                  style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
              const SizedBox(height: 2.0),
              // subtitle คงที่ (บอกว่าการ์ดนี้คืออะไร ไม่ใช่จำนวน/เวลา)
              Text('อาการที่พามาและประวัติปัจจุบัน',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12.0, color: _ink2, weight: FontWeight.w500)),
            ]),
          );
          Widget ccInnerOf(bool art) =>
              Stack(clipBehavior: Clip.none, children: [
                if (art)
                  const Positioned(
                    top:
                        -8.0, // การ์ดเดียว (ไม่มีแท็บ): อยู่ในการ์ด ไม่ทับการ์ดด้านบน
                    right: -4.0,
                    width: 84.0,
                    height: 60.0,
                    child: ccArt,
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (art) ...[ccTitle, const SizedBox(height: 16.0)],
                    // สรุปอาการ: ตัวใหญ่สุดของการ์ด
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      switchInCurve: Curves.easeOutCubic,
                      layoutBuilder: (cur, prev) => Stack(
                          alignment: Alignment.topLeft,
                          children: [...prev, if (cur != null) cur]),
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                            position: Tween(
                                    begin: const Offset(0.0, 0.08),
                                    end: Offset.zero)
                                .animate(a),
                            child: child),
                      ),
                      // สลับข้อความตามที่เลือกในไทม์ไลน์
                      child: KeyedSubtree(
                        key: ValueKey('cc-left-$pick'),
                        child: _copyable(
                            'CC',
                            pr?.text ?? ccCopy,
                            Text(
                                (pr?.text ?? lead).isEmpty
                                    ? '—'
                                    : (pr?.text ?? lead),
                                style: _t(15.0,
                                    color: _inkTitle,
                                    weight: FontWeight.w500,
                                    height: 1.55))),
                      ),
                    ),
                  ],
                ),
              ]);
          Widget ccFooter() => Stack(children: [
                Positioned(
                    left: 16.0,
                    right: _NotchCardBorder.stepW + 12.0,
                    top: 0.0,
                    bottom: 0.0,
                    child: Padding(
                      padding: const EdgeInsets.only(
                          top: _NotchCardBorder.gap, bottom: 6.0),
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: Builder(builder: (context) {
                            // 2 บรรทัด (ที่จำกัดข้างปุ่มคัดลอก): ชื่อผู้บันทึก (เด่น) · บทบาท + เวลา (รอง)
                            // สรุปโดย AI: ข้อความสรุป · ตรวจทานก่อนใช้
                            final who = pr ?? (!multi ? latest : null);
                            final (l1, l2) = who != null
                                ? (who.who, '${who.role}  ${_clock(who.time)}')
                                : latest == null
                                    ? ('จากจุดคัดกรอง', '')
                                    : aiRes != null
                                        ? (
                                            'สรุปโดย AI จาก ${recs.length} บันทึก',
                                            'ตรวจทานก่อนใช้'
                                          )
                                        : _ccAiBusy.contains(c.hn)
                                            ? ('AI กำลังสรุป', '')
                                            : (
                                                'บันทึกล่าสุด',
                                                _clock(latest.time)
                                              );
                            final ai = who == null &&
                                multi &&
                                ErAi.can(ErAiPart.draft);
                            // สรุป AI เสร็จแล้ว: บรรทัดเดียว ไอคอน i + ข้อความเทา
                            if (ai && aiRes != null) {
                              return Align(
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const _SolarIcon('sol-info',
                                            size: 14.0,
                                            stroke: 1.2,
                                            color: _ink3),
                                        const SizedBox(width: 5.0),
                                        Flexible(
                                          child: Text(
                                              'ข้อมูลนี้ถูกสรุปโดย AI จากอาการสำคัญทั้งหมด ${recs.length} ช่วงเวลา',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: _t(12.0,
                                                  color: _ink3,
                                                  weight: FontWeight.w500)),
                                        ),
                                      ]));
                            }
                            return Row(children: [
                              if (ai) ...[
                                Icon(Icons.auto_awesome_rounded,
                                    size: 16.0,
                                    color: aiRes == null ? _ink3 : _blue),
                                const SizedBox(width: 8.0),
                              ],
                              Flexible(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(l1,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: _t(12.5,
                                              color: _ink,
                                              weight: FontWeight.w600)),
                                      if (l2.isNotEmpty)
                                        Text(l2,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _t(11.5,
                                                color: _ink3,
                                                weight: FontWeight.w500)),
                                    ]),
                              ),
                            ]);
                          })),
                    )),
                Positioned(
                    right: 0.0,
                    top: 0.0,
                    bottom: 0.0,
                    width: _NotchCardBorder.stepW,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                          _NotchCardBorder.gap, _NotchCardBorder.gap, 0.0, 0.0),
                      child: _Press(
                        radius: 100.0,
                        child: GestureDetector(
                          onTap: () => _copyText('CC + HPI',
                              'CC: ${pr?.text ?? ccCopy}\nHPI: $hpi',
                              notify: true),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2EAF8),
                              borderRadius: BorderRadius.circular(100.0),
                            ),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.copy_rounded,
                                  size: 16.0, color: _blue),
                              const SizedBox(width: 6.0),
                              Text('คัดลอก',
                                  style: _t(13.5,
                                      color: _blue, weight: FontWeight.w600)),
                            ]),
                          ),
                        ),
                      ),
                    )),
              ]);
          // ยังไม่มีใครบันทึก = บอกตรง ๆ แบบการ์ด HPI ไม่มีผู้บันทึกหรือปุ่มคัดลอก
          if (recs.isEmpty && lead.isEmpty) {
            return Container(
              padding: const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 16.0),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(18.0),
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ccTitle,
                    const SizedBox(height: 12.0),
                    Text('ยังไม่ได้บันทึก',
                        style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
                  ]),
            );
          }
          if (!multi) {
            return Stack(children: [
              Container(
                padding: const EdgeInsets.fromLTRB(
                    20.0, 16.0, 16.0, 6.0 + _NotchCardBorder.stepH),
                decoration: const ShapeDecoration(
                    color: _panel, shape: _NotchCardBorder()),
                child: ccInnerOf(true),
              ),
              Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: 0.0,
                  height: _NotchCardBorder.stepH,
                  child: ccFooter()),
            ]);
          }
          final n = recs.length;
          // มือถือ: แท็บไม่พอที่ (เวลาถูกตัดเป็น "10:10 ...") ผู้ใช้ 2026-12-08
          // = ภาพรวม + รอบล่าสุด + แท็บ "อื่น ๆ (x)" (แตะ = เลือกรอบที่เก่ากว่าใน sheet)
          // 4 แท็บ + ช่องโค้งยังกว้างกว่าการ์ด 360 → เหลือ 3 แท็บ
          final fold = _ptPhone && n > 1;
          final older = fold && pick != null && pick < n - 1;
          // sheet มือถือตามแบบแผ่นล่างของแอป: ลากได้ ครึ่งจอ มีขีดจับ · หัว + คำอธิบาย
          // แถวเรียบแบบเดียวกันทั้งแผ่น (เวลา | ผู้บันทึก | ✓) · แตะแถว = เลือกรอบนั้น
          void pickOlder() {
            HapticFeedback.selectionClick();
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: _panel,
              shape: const RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(20.0))),
              builder: (ctx) => DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.5,
                minChildSize: 0.3,
                maxChildSize: 0.92,
                snap: true,
                snapSizes: const [0.5],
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
                  Expanded(
                    child: ListView(
                      controller: sc,
                      padding: EdgeInsets.fromLTRB(16.0, 12.0, 16.0,
                          16.0 + MediaQuery.paddingOf(ctx).bottom),
                      children: [
                        Text('อาการสำคัญรอบก่อนหน้า',
                            style: _t(18.0, color: _inkTitle)),
                        const SizedBox(height: 2.0),
                        Text('เลือกรอบที่ต้องการดูอาการสำคัญ',
                            style: _t(13.0, color: _ink3)),
                        const SizedBox(height: 8.0),
                        for (var k = n - 2; k >= 0; k--) ...[
                          if (k < n - 2)
                            const Divider(height: 1.0, color: _line),
                          InkWell(
                            onTap: () {
                              Navigator.of(ctx).pop();
                              choose(k);
                            },
                            child: SizedBox(
                              height: 56.0,
                              child: Row(children: [
                                SizedBox(
                                  width: 80.0,
                                  child: Text(_clock(recs[k].time),
                                      style: _num(15.0, color: _inkTitle)),
                                ),
                                Expanded(
                                  child: Text(recs[k].who,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(14.0, color: _ink2)),
                                ),
                                if (k == pick)
                                  const Icon(Icons.check_rounded,
                                      size: 20.0, color: _blue)
                                else
                                  const Icon(Icons.chevron_right_rounded,
                                      size: 20.0, color: _ink3),
                              ]),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ]),
              ),
            );
          }

          return _soDeckFolder(
              fold
                  ? [
                      ('ภาพรวม', null, () => ccInnerOf(false)),
                      (_clock(recs[n - 1].time), null, () => ccInnerOf(false)),
                      (
                        // ชื่อแท็บ = จำนวนรอบที่เก่ากว่า (ผู้ใช้ 2026-12-08 "อื่น ๆ (x)") · เลือกแล้ว = เวลารอบนั้น
                        older
                            ? '${_clock(recs[pick].time)} ▾'
                            : 'อื่น ๆ (${n - 1})',
                        null,
                        () => ccInnerOf(false)
                      ),
                    ]
                  : [
                      ('ภาพรวม', null, () => ccInnerOf(false)),
                      for (var k = n - 1; k >= 0; k--)
                        (_clock(recs[k].time), null, () => ccInnerOf(false)),
                    ],
              tab: fold
                  ? (
                      () => pick == null
                          ? 0
                          : pick == n - 1
                              ? 1
                              : 2,
                      (i) =>
                          i == 2 ? pickOlder() : choose(i == 0 ? null : n - 1),
                    )
                  : (
                      () => pick == null ? 0 : n - pick,
                      (i) => choose(i == 0 ? null : n - i),
                    ),
              notch: ccFooter,
              // มือถือ: แท็บชิด (ระยะในแท็บน้อยลง) ไม่ตัดเวลา
              dense: fold,
              keepOverlays: fold,
              // แท็บ "อื่น ๆ" ที่เลือกอยู่ (ชื่อ = เวลารอบนั้น ▾) แตะซ้ำ = เปิดตัวเลือกรอบอีกครั้ง
              reselect: fold ? (i) => i == 2 ? pickOlder() : null : null,
              header: Padding(
                  padding: const EdgeInsets.only(bottom: 16.0), child: ccTitle),
              // ภาพประกอบอยู่กับตัวแฟ้ม ไม่สลับ/วาดใหม่ตามแท็บ
              // มือถือ: ภาพอยู่ในตัวแฟ้มใต้แถวแท็บ ไม่ทับแท็บขวาสุด (ผู้ใช้ 2026-12-08)
              overlays: [
                Positioned(
                  top: fold ? 46.0 : 24.0,
                  right: 10.0,
                  width: 84.0,
                  height: 60.0,
                  child: ccArt,
                ),
              ]);
        }(),
        const SizedBox(height: 10.0),
        // การ์ด HPI แยก: แพทย์หลายคน = bento ซ้าย HPI · ขวาการ์ดเลือกแพทย์
        Builder(builder: (context) {
          final tri = erTableFor(c.hn, ErTab.triage).rows;
          String cell(String k) =>
              tri.where((r) => r[1] == k).map((r) => r[2]).firstOrNull ?? '-';
          final info = {
            for (final r in erTablesFor(c.hn, ErTab.overview).first.rows)
              r[0]: r[1]
          };
          final log = <(String, String, String)>[
            if (c.hpi.trim().isNotEmpty)
              (
                cell('เวลาที่เข้าห้องฉุกเฉิน'),
                info['แพทย์เจ้าของไข้'] ?? '-',
                c.hpi
              ),
            // แพทย์คนอื่นที่บันทึก HPI เพิ่ม (ค่าจำลอง)
            for (final e in erHpiExtra(c)) (e.time, e.who, e.text),
            ...?_hpiLog[c.hn],
          ];
          // แพทย์แต่ละคน = HPI ล่าสุดของคนนั้น (เรียงล่าสุดก่อน)
          final byWho = <String, (String, String, String)>{};
          for (final e in log.reversed) {
            byWho.putIfAbsent(e.$2, () => e);
          }
          final whos = byWho.keys.toList();
          final multi = whos.length > 1;
          // หลายคน: ค่าเริ่ม = สรุปจากทุกผู้บันทึก (null) · แตะแพทย์ = ดู HPI ของคนนั้น
          final sel = _hpiWho != null &&
                  _hpiWho!.$1 == c.hn &&
                  byWho.containsKey(_hpiWho!.$2)
              ? _hpiWho!.$2
              : (multi || whos.isEmpty ? null : whos.first);
          final cur = sel == null ? null : byWho[sel]!;
          final aiSum =
              multi && ErAi.can(ErAiPart.draft) ? _hpiSum[c.hn] : null;
          if (multi &&
              ErAi.can(ErAiPart.draft) &&
              aiSum == null &&
              !_hpiSumBusy.contains(c.hn) &&
              !_hpiSumErr.contains(c.hn)) {
            final recs = [
              for (final e in log)
                (who: e.$2, time: e.$1, text: _richPlain(e.$3))
            ];
            WidgetsBinding.instance
                .addPostFrameCallback((_) => _hpiSumRun(c.hn, recs));
          }
          // ข้อความที่แสดง: แพทย์ที่เลือก > สรุป AI > ล่าสุด (ระหว่างรอสรุป)
          final latest = whos.isEmpty ? null : byWho[whos.first]!;
          final shown = cur != null
              ? _richPlain(cur.$3)
              : (aiSum ?? (latest == null ? '' : _richPlain(latest.$3)));
          final isAi = multi && cur == null && aiSum != null;
          String hmOf(String time) {
            final m = RegExp(r'^\d{1,2}:\d{2}').firstMatch(time);
            return m == null ? time : _clock(m.group(0)!);
          }

          void choose(String? w) {
            HapticFeedback.selectionClick();
            setState(() => _hpiWho = w == null ? null : (c.hn, w));
          }

          // ที่มาของข้อความ มุมขวาล่าง แถวเดียวกับปุ่มคัดลอก (แบบการ์ดอาการสำคัญ)
          Widget source() {
            if (isAi) {
              return Align(
                alignment: Alignment.centerLeft,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const _SolarIcon('sol-info',
                      size: 14.0, stroke: 1.2, color: _ink3),
                  const SizedBox(width: 5.0),
                  Flexible(
                    child: Text(
                        'ข้อมูลนี้ถูกสรุปโดย AI จาก HPI ของแพทย์ทั้งหมด ${whos.length} คน',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
                  ),
                ]),
              );
            }
            final who = cur ?? latest;
            final (l1, l2) = who == null
                ? ('', '')
                : multi && cur == null
                    ? (
                        _hpiSumBusy.contains(c.hn)
                            ? 'AI กำลังสรุป'
                            : 'บันทึกล่าสุด',
                        hmOf(who.$1)
                      )
                    : (who.$2, 'บันทึก ${hmOf(who.$1)}');
            return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(12.5, color: _ink, weight: FontWeight.w600)),
                  if (l2.isNotEmpty)
                    Text(l2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
                ]);
          }

          // ข้อความ HPI ของแท็บ (สรุป AI หรือของแพทย์ที่เลือก)
          Widget hpiText() => AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: _hpiFlash
                      ? _blue.withValues(alpha: 0.06)
                      : _blue.withValues(alpha: 0.0),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: shown.isEmpty
                    ? Text('ยังไม่ได้บันทึก',
                        style: _t(13.5, color: _ink3, weight: FontWeight.w500))
                    : Text(_prettyHpi(shown),
                        style: _t(14.0,
                            color: _inkTitle,
                            weight: FontWeight.w500,
                            height: 1.55)),
              );
          // ภาพประกอบ HPI (ใบประวัติ + แว่นขยาย) ขอบล่างจาง แบบการ์ดอาการสำคัญ
          const hpiArt = IgnorePointer(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: _ccArtFade,
              child: _CcArt(
                  paths: _hpiArtPaths,
                  src: Rect.fromLTRB(14.0, 74.0, 494.0, 437.0)),
            ),
          );
          // ชื่อ + subtitle คงที่ (แบบการ์ดอาการสำคัญ) · เว้นขวาให้ภาพประกอบ
          final hpiTitle = Padding(
              padding: const EdgeInsets.only(right: 92.0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('ประวัติปัจจุบัน (HPI)',
                        style: _t(17.0,
                            color: _inkTitle, weight: FontWeight.w700)),
                    const SizedBox(height: 2.0),
                    Text('ลำดับอาการตั้งแต่เริ่มป่วยจนมาถึงโรงพยาบาล',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(12.0, color: _ink2, weight: FontWeight.w500)),
                  ]));
          // แถบล่างในรอยเว้ามุมขวาล่าง: ที่มา (ซ้าย) + ปุ่มคัดลอก (ในรอยเว้า)
          Widget hpiFooter() => Stack(children: [
                Positioned(
                  left: 16.0,
                  right: _NotchCardBorder.stepW + 12.0,
                  top: 0.0,
                  bottom: 0.0,
                  child: Padding(
                    padding: const EdgeInsets.only(
                        top: _NotchCardBorder.gap, bottom: 6.0),
                    child:
                        Align(alignment: Alignment.centerLeft, child: source()),
                  ),
                ),
                Positioned(
                  right: 0.0,
                  top: 0.0,
                  bottom: 0.0,
                  width: _NotchCardBorder.stepW,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                        _NotchCardBorder.gap, _NotchCardBorder.gap, 0.0, 0.0),
                    child: _Press(
                      radius: 100.0,
                      child: GestureDetector(
                        onTap: () => _copyText('HPI', shown, notify: true),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2EAF8),
                            borderRadius: BorderRadius.circular(100.0),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.copy_rounded,
                                size: 16.0, color: _blue),
                            const SizedBox(width: 6.0),
                            Text('คัดลอก',
                                style: _t(13.5,
                                    color: _blue, weight: FontWeight.w600)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ]);
          if (whos.isEmpty) {
            return Container(
              key: _hpiSecKey,
              padding: const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 16.0),
              decoration: _clyCardDeco,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    hpiTitle,
                    const SizedBox(height: 12.0),
                    hpiText()
                  ]),
            );
          }
          // แพทย์คนเดียว: การ์ดเว้ามุมขวาล่าง (ไม่มีแท็บ)
          if (!multi) {
            return Stack(key: _hpiSecKey, children: [
              Container(
                padding: const EdgeInsets.fromLTRB(
                    20.0, 16.0, 16.0, 6.0 + _NotchCardBorder.stepH),
                decoration: const ShapeDecoration(
                    color: _panel, shape: _NotchCardBorder()),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      hpiTitle,
                      const SizedBox(height: 12.0),
                      hpiText()
                    ]),
              ),
              const Positioned(
                  top: 6.0, // การ์ดเดียว (ไม่มีแท็บ): อยู่ในการ์ด
                  right: 10.0,
                  width: 84.0,
                  height: 60.0,
                  child: hpiArt),
              Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: 0.0,
                  height: _NotchCardBorder.stepH,
                  child: hpiFooter()),
            ]);
          }
          // แฟ้มแท็บแบบการ์ดอาการสำคัญ: ภาพรวม (สรุป AI) + แพทย์แต่ละคน · หัวการ์ดนิ่ง
          return KeyedSubtree(
              key: _hpiSecKey,
              child: _soDeckFolder(
                  [
                    ('ภาพรวม', null, hpiText),
                    for (final w in whos) (w, null, hpiText),
                  ],
                  tab: (
                    () => sel == null ? 0 : whos.indexOf(sel) + 1,
                    (i) => choose(i == 0 ? null : whos[i - 1]),
                  ),
                  notch: hpiFooter,
                  header: Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: hpiTitle),
                  // ภาพประกอบอยู่กับตัวแฟ้ม ไม่สลับ/วาดใหม่ตามแท็บ
                  // มือถือ: ใต้แถวแท็บ (ชื่อแพทย์ยาว แท็บถูกบีบ) และวาดเสมอ แบบการ์ดอาการสำคัญ (ผู้ใช้ 2026-12-08)
                  keepOverlays: _ptPhone,
                  overlays: [
                    Positioned(
                        top: _ptPhone ? 46.0 : 24.0,
                        right: 10.0,
                        width: 84.0,
                        height: 60.0,
                        child: hpiArt),
                  ]));
        }),
      ]);
    });
  }

  /// bento 2 ช่อง (6:5 สูงเท่ากัน) · จอแคบ = เรียงบนลงล่าง · ไม่มีขวา = ซ้ายเต็มแถว
  Widget _bento2(bool narrow, Widget l, Widget? r) {
    if (r == null) return l;
    if (narrow) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [l, const SizedBox(height: 10.0), r]);
    }
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(flex: 6, child: l),
        const SizedBox(width: 10.0),
        Expanded(flex: 5, child: r),
      ]),
    );
  }

  /// แถบสัญญาณชีพที่ยุบแล้ว (ติดด้านบนตอนเลื่อนลง): HR BP RR BT SpO₂ แถวเดียว
  /// ค่าผิดปกติ = แดง + เหรียญเตือนเล็กหลังชื่อ · แตะ = เลื่อนกลับไปการ์ดเต็ม
  Widget _vsPinBar(double k) {
    final vs = _caseVitals();
    // motion dock (k 0 → 1): แถบยุบนิดแล้วเด้งเข้าที่ · ค่าเด้งขึ้นทีละช่องไล่จากซ้าย
    final land = 0.97 + 0.03 * Curves.easeOutBack.transform(k);
    double itemK(int i) =>
        Interval((0.08 * i).clamp(0.0, 0.5), (0.5 + 0.08 * i).clamp(0.0, 1.0),
                curve: Curves.easeOutBack)
            .transform(k);
    final items = [
      for (final l in const ['HR', 'BP', 'RR', 'BT', 'SpO₂'])
        if (vs.where((v) => v.label == l && v.series.isNotEmpty).firstOrNull
            case final v?)
          v
    ];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        final c = _vsCardKey.currentContext;
        if (c != null) {
          Scrollable.ensureVisible(c,
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic);
        }
      },
      child: Transform.scale(
        scaleY: land,
        child: Container(
          height: 56.0,
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            // ลอยเหนือเนื้อหา: ฟุ้งขาวรอบแถบ (ไม่ใช่เงาเข้ม) กลืนกับพื้นแผง
            boxShadow: const [
              BoxShadow(
                  color: Colors.white, blurRadius: 18.0, spreadRadius: 6.0),
            ],
          ),
          child: Row(children: [
            for (final (i, v) in items.indexed) ...[
              if (i > 0)
                Container(
                    width: 1.0,
                    height: 26.0,
                    margin: const EdgeInsets.symmetric(horizontal: 8.0),
                    color: _line),
              Expanded(
                child: Opacity(
                  opacity: (0.35 + 0.65 * itemK(i)).clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0.0, 7.0 * (1.0 - itemK(i))),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Flexible(
                              child: Text(v.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(11.5,
                                      color: _ink3, weight: FontWeight.w500)),
                            ),
                            if (v.color == _red) ...[
                              const SizedBox(width: 4.0),
                              SizedBox.square(
                                  dimension: 13.0,
                                  child: FittedBox(child: _vsBadCoin)),
                            ],
                          ]),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                                v.display ?? _vsValue(v, v.series.length - 1),
                                maxLines: 1,
                                style: _num(16.0,
                                    color: v.color == _red ? _red : _inkTitle,
                                    weight: FontWeight.w700)),
                          ),
                        ]),
                  ),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _clyVitals() {
    // มือถือ: แบบอัดแน่น (ตาราง 3×2 + แถว GCS/รูม่านตา) ผู้ใช้ 2026-12-08 "ลอง"
    if (_ptPhone) return _ptVitalsCompact();
    // ใช้ HR ชื่อเดียวทั้งระบบ (เลิกแยก PR/Pulse ที่ใช้ค่าชุดเดียวกัน)
    final vs = _caseVitals();
    // การ์ดครอบทั้งส่วนสัญญาณชีพ (2026-10-20) · ใต้การ์ด V/S = ปุ่ม แสดงเพิ่ม/แสดงน้อยลง
    // แบบ AI Overview กางประวัติการวัดทุกรอบในการ์ดเดียวกัน
    return Container(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 16.0),
      // ไม่มีขอบ: บนขาว ไล่ลงเป็นสีของการ์ด AI Overview
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFEEF3FE), Color(0xFFF7F4FD)],
          stops: [0.0, 0.6, 1.0],
        ),
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        // hero ภาพประกอบ: อยู่ข้างหลังเนื้อหา (ค่าร่างกาย การ์ด V/S ทับบนภาพ)
        // ชิ้นส่วนโผล่ออกจากกลางภาพ แล้ว idle
        // ย่อให้อยู่ในแถบหัว (ชื่อ + ปุ่มวัดซ้ำ) ไม่ทับแถวค่าร่างกาย
        // ภาพใหญ่มุมขวาบน ไม่ตัดขอบ (2026-10-22)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // หัวการ์ด (hero): ชื่อ + เวลาวัดล่าสุด + ปุ่มวัดซ้ำ ซ้าย · ภาพประกอบเคลื่อนไหวขวา
            // แบบการ์ดคำสั่งแพทย์ (ภาพคลิปบอร์ดมุมขวาบน) 2026-10-20
            // หัวการ์ด: ชื่อ + เวลาวัดล่าสุด · ปุ่มวัดซ้ำข้างชื่อ · ภาพ hero มุมขวาบน
            // เว้นขวาให้ภาพ hero (140) ไม่ทับปุ่ม
            _vsHeadRow(
                sub: _case.times.isEmpty
                    ? 'ยังไม่ได้วัด'
                    : 'วัดล่าสุด ${_clock(_case.times.last)}'),
            const SizedBox(height: 14.0),
            // ค่าร่างกาย (น้ำหนัก ส่วนสูง BMI BSA) อยู่บน stat card
            _bodyRow(),
            const SizedBox(height: 14.0),
            // แผงแคบ: ขึ้นแถวใหม่แทนการบีบ (ช่องไม่แคบกว่า 112 กราฟอ่านออก)
            if (_case.times.isNotEmpty) _vsBento(vs),
            // GCS + รูม่านตา ต่อจาก V/S (ย้ายมาจากแท็บการส่งตรวจ ER-9264)
            const SizedBox(height: 12.0),
            _neuroRow(),
            // ประวัติการวัดทุกรอบเอาออกจากการ์ดนี้ (2026-11-17) ดูได้ในเมนูสัญญาณชีพ
          ],
        ),
      ]),
    );
  }

  /// ตารางค่าที่วัดทุกรอบ (ในการ์ดสัญญาณชีพ กางจากปุ่ม แสดงเพิ่ม): คอลัมน์ = เวลาที่วัด (ล่าสุดซ้าย) · แถว = BP HR RR BT SpO₂
  /// ค่านอกช่วงปกติ = แดง (ช่วงเดียวกับการ์ด V/S) · รอบมาก = เลื่อนแนวนอน
  Widget _clyVsHistory() {
    final c = _case;
    final n = c.times.length;
    final idx = [for (var i = n - 1; i >= 0; i--) i];
    String f0(double v) => v.round().toString();
    final rows = <(String, String Function(int), bool Function(int))>[
      (
        'ความดัน (mmHg)',
        (i) => '${f0(c.sbp[i])}/${f0(c.dbp[i])}',
        (i) => c.sbp[i] < 90 || c.sbp[i] > 139 || c.dbp[i] < 60 || c.dbp[i] > 89
      ),
      (
        'ชีพจร (/min)',
        (i) => f0(c.hr[i]),
        (i) => c.hr[i] < 60 || c.hr[i] > 100
      ),
      ('หายใจ (/min)', (i) => f0(c.rr[i]), (i) => c.rr[i] < 12 || c.rr[i] > 20),
      (
        'อุณหภูมิ (°C)',
        (i) => c.bt[i].toStringAsFixed(1),
        (i) => c.bt[i] < 36.5 || c.bt[i] > 37.5
      ),
      ('SpO₂ (%)', (i) => f0(c.spo2[i]), (i) => c.spo2[i] < 92),
    ];
    const labelW = 116.0, colW = 86.0;
    Widget cell(String t,
            {bool bad = false, bool head = false, bool first = false}) =>
        SizedBox(
          width: colW,
          child: Text(t,
              textAlign: TextAlign.center,
              style: head
                  ? _t(12.0,
                      color: first ? _inkTitle : _ink3,
                      weight: first ? FontWeight.w700 : FontWeight.w500)
                  : _num(14.0,
                      color: bad ? _vsHot : _inkTitle,
                      weight: first ? FontWeight.w700 : FontWeight.w500)),
        );
    // หัวเล็ก + ตาราง (อยู่ในการ์ดสัญญาณชีพ กางจากปุ่ม แสดงเพิ่ม)
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Icon(Icons.history_rounded, size: 18.0, color: _blue),
        const SizedBox(width: 8.0),
        Expanded(
          child: Text('ประวัติการวัด',
              style: _t(15.0, color: _inkTitle, weight: FontWeight.w600)),
        ),
        Text('วัดแล้ว $n ครั้ง',
            style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
      ]),
      const SizedBox(height: 8.0),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ชื่อค่าคงที่ซ้าย · คอลัมน์เวลาเลื่อนแนวนอนได้
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 26.0),
          for (final r in rows)
            SizedBox(
              height: 30.0,
              width: labelW,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(r.$1,
                    style: _t(12.0, color: _ink2, weight: FontWeight.w500)),
              ),
            ),
        ]),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                height: 26.0,
                child: Row(children: [
                  for (final (k, i) in idx.indexed)
                    cell(_clock(c.times[i]), head: true, first: k == 0),
                ]),
              ),
              for (final r in rows)
                SizedBox(
                  height: 30.0,
                  child: Row(children: [
                    for (final (k, i) in idx.indexed)
                      cell(r.$2(i), bad: r.$3(i), first: k == 0),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    ]);
  }

  /// icon ของ HOSxP+ (glyph ขาวพื้นโปร่ง ย้อมสีได้) ตามชื่อค่าสัญญาณชีพ/ร่างกาย
  /// หัวการ์ดสัญญาณชีพ: ภาพ + ชื่อ + [sub] ซ้าย · ปุ่ม "บันทึกครั้งใหม่" ขวา (action เดียวของการ์ด)
  /// ใช้ร่วมกันระหว่างการ์ดในหน้าภาพรวมกับแท็บสัญญาณชีพ (ตารางเวลา)
  Widget _vsHeadRow({required String sub}) => Padding(
        padding: const EdgeInsets.only(bottom: 10.0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          // ภาพประกอบหน้าชื่อการ์ด: เป็นชิ้นในแถวเดียวกับชื่อ (กึ่งกลางแนวตั้งตรงกับชื่อและปุ่ม)
          // ขอบซ้ายของการ์ดในภาพตรงกับขอบซ้ายของเนื้อหา · กลับด้านซ้ายขวาให้หันเข้าหาชื่อ
          SizedBox(
            width: 44.0,
            height: 40.0,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned(
                left: -24.0,
                top: -15.0,
                width: 96.0,
                height: 96.0,
                child: IgnorePointer(
                    child: Transform.flip(
                        flipX: true, child: const _RemeasureArt())),
              ),
            ]),
          ),
          const SizedBox(width: 10.0),
          // จอแคบ (มือถือ LG): ชื่อ/เวลาวัดหดได้ ไม่ดันปุ่มวัดซ้ำล้นขวา
          // Expanded = ชื่อกินที่ว่างทั้งหมด ปุ่มถูกดันชิดขวาเสมอ (Flexible flex 20 + Spacer
          // ทำให้ Spacer ได้ที่แค่ 1/21 ปุ่มไม่ชิดขวาบน tablet)
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('สัญญาณชีพ',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          _t(17.0, color: _inkTitle, weight: FontWeight.w600)),
                  Text(sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(12.0, color: _ink3)),
                ]),
          ),
          // วัดซ้ำผูกกับคำสั่งแพทย์: มีคำสั่งวัดสัญญาณชีพที่ยังไม่ครบ (วัดเป็นรอบ / แพทย์ขอวัดซ้ำ)
          // = แตะแล้วไปแท็บคำสั่งแพทย์ที่คำสั่งนั้น
          // ไม่มีคำสั่งค้าง = วัดเองตามเดิม (ซักประวัติหน้าสัญญาณชีพ)
          ...() {
            final hxAt = _steps.indexWhere((x) => x.$2 == 'ซักประวัติ');
            final ord = _allTasks
                .where((t) =>
                    _taskKind(t) == 'vs' &&
                    // เฉพาะคำสั่งวัดสัญญาณชีพจริง (Neuro sign ใช้ฟอร์มกลุ่มเดียวกัน แต่ไม่ใช่การวัดซ้ำ)
                    !t.title.toLowerCase().contains('neuro') &&
                    !_isDone(t.title))
                // ด่วนก่อน
                .fold<_Task?>(null,
                    (p, t) => p == null || (t.urgent && !p.urgent) ? t : p);
            if (hxAt < 0 && ord == null) return const <Widget>[];
            // ปุ่มอยู่ขวาสุดของแถวหัว (ชิดภาพประกอบ) · คำสั่งที่ผูกอยู่ถัดจากชื่อการ์ด
            return <Widget>[
              // ไม่แสดงข้อความคำสั่งข้างชื่อการ์ด (เอาออก 2026-11-17) ปุ่มยังพาไปที่คำสั่งนั้น
              const SizedBox(width: 16.0),
              _Press(
                radius: 100.0,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    // มีคำสั่งค้าง = ไปแท็บคำสั่งแพทย์ เลื่อนไปที่คำสั่งนั้น
                    if (ord != null) {
                      _soGoTo(ord.title);
                      if (_detailTab != 3) setState(() => _detailTab = 3);
                      return;
                    }
                    _accPaneDrop();
                    _hxJumpTo = 1;
                    _openSpeech(step: hxAt);
                    setState(() {
                      _uiIdx = 1;
                      _hxPage = 1;
                    });
                  },
                  child: Container(
                    height: 40.0,
                    padding: EdgeInsets.fromLTRB(
                        18.0, 0.0, _ptPhone ? 18.0 : 6.0, 0.0),
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(100.0),
                      border: Border.all(
                          color: const Color(0xFFDADCE0), width: 0.5),
                    ),
                    // ขอบล่างตัดตามความโค้งของปุ่ม · ด้านบนเปิด ภาพล้นขึ้นเหนือปุ่มได้
                    child: ClipPath(
                        clipper: const _PillOverflowTop(18.0, 6.0),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('บันทึกครั้งใหม่',
                              style: _t(13.5,
                                  color: _blue, weight: FontWeight.w600)),
                          // มือถือ: ไม่มีภาพมอนิเตอร์ไปก่อน (ผู้ใช้ 2026-12-09)
                          if (!_ptPhone) ...[
                            const SizedBox(width: 6.0),
                            // ภาพมอนิเตอร์ + ป้ายเพิ่ม 2.5D (Figma 1243-440) ต่อท้ายข้อความ
                            // ตัวเครื่องและจอโทน ghost ชุดเดียวกับภาพในการ์ดสัญญาณชีพ · เส้นกราฟในจอขาว · ป้าย + ฟ้า
                            // ใหญ่กว่าความสูงปุ่ม · ขยับขึ้นเหนือขอบบน ขอบล่าง/บนถูกขอบ pill ตัด
                            SizedBox(
                              width: 62.0,
                              height: 40.0,
                              child: Stack(clipBehavior: Clip.none, children: [
                                Positioned(
                                  left: 0.0,
                                  top: -13.0,
                                  width: 62.0,
                                  height: 62.0,
                                  child: Image.asset(
                                      'assets/images/er_ic_vs_monitor.png',
                                      filterQuality: FilterQuality.medium),
                                ),
                              ]),
                            ),
                          ],
                        ])),
                  ),
                ),
              ),
            ];
          }(),
        ]),
      );

  static const Map<String, String> _vsGlyph = {
    'HR': 'assets/images/heart-rate_(1).png',
    'Pulse': 'assets/images/pulse-rate.png',
    'BP': 'assets/images/blood-pressure_(1).png',
    'SpO₂': 'assets/images/o2.png',
    'RR': 'assets/images/lungs_(1).png',
    'BT': 'assets/images/thermometer.png',
    'น้ำหนัก': 'assets/images/weight-scale_(1).png',
    'ส่วนสูง': 'assets/images/height_(1).png',
    'BMI': 'assets/images/bmi.png',
  };

  Widget _vsIcon(String label, IconData fallback, double size, Color color) {
    final a = _vsGlyph[label];
    if (a == null) return Icon(fallback, size: size, color: color);
    return Image.asset(a,
        width: size,
        height: size,
        color: color,
        colorBlendMode: BlendMode.srcIn,
        errorBuilder: (_, __, ___) => Icon(fallback, size: size, color: color));
  }

  /// แถว GCS (รวม + E V M) และรูม่านตา L/R ค่าเดียวกับตารางคัดกรอง
  /// GCS < 15 หรือรูม่านตาตอบสนองช้า = แดง · ยังไม่ประเมิน = ขีด
  /// [pair] = บังคับคู่กันแถวเดียวแม้แผงแคบ (มือถือ ผู้ใช้ 2026-12-09) แถบ GCS สั้นลง
  Widget _neuroRow({bool pair = false}) {
    final m = RegExp(r'E(\d)\D*V(\d)\D*M(\d)').firstMatch(_case.gcs ?? '');
    final e = m == null ? null : int.parse(m.group(1)!);
    final v = m == null ? null : int.parse(m.group(2)!);
    final mo = m == null ? null : int.parse(m.group(3)!);
    final total = m == null ? null : e! + v! + mo!;
    final vm = erGcsClosed(_case.gcs); // ตาบวมปิด: ไม่มีคะแนนรวม
    final pupil = erPupilOf(_case);
    final pupilBad = erPupilState(_case)?.$2 ?? false;
    final (pr, pl) = erPupilSides(_case);
    // แบบการ์ด V/S: พื้นขาวขอบบาง (ผิดปกติ = แดงทึบ ตัวขาว) · ภาพประกอบชิดขวา
    // bg = ภาพเต็มการ์ด (ชิดขวา เต็มความสูง) จางเข้าพื้นการ์ดทางซ้ายใต้ข้อความ
    Widget tile(String label, String value, String sub, bool bad, Widget art,
            {Widget? bg}) =>
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 92.0),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              // มือถือ (pair): ขาว _ptWhite ขอบบาง (กดไม่ได้ = ไม่ใช้ surface ผู้ใช้ 2026-12-09)
              color: bad ? _vsHot : (pair ? _ptWhite : _panel),
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                  color: bad ? _vsHot : const Color(0xFFDADCE0), width: 0.5),
            ),
            child: Stack(children: [
              if (bg != null)
                // ภาพชิดขวา เต็มความสูงการ์ด กว้างตามสัดส่วนภาพ (เห็นสองตา) · ซ้ายจางเข้าพื้น
                Positioned(
                  top: 0.0,
                  bottom: 0.0,
                  right: 0.0,
                  // คู่แถวเดียวบนมือถือ: ภาพแคบลง ไม่ทับชื่อ/ค่า
                  width: pair ? 64.0 : 210.0,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (r) => const LinearGradient(
                      colors: [Colors.transparent, Colors.black, Colors.black],
                      stops: [0.0, 0.35, 1.0],
                    ).createShader(r),
                    child: bg,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 12.0, 10.0, 12.0),
                child: Row(children: [
                  Expanded(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label,
                              style: _t(13.0,
                                  color: bad ? Colors.white : _inkTitle,
                                  weight: FontWeight.w600)),
                          const SizedBox(height: 2.0),
                          // " /15" ท้ายค่า = ตัวเล็กสีรอง (แบบหน้าประเมิน GCS)
                          Text.rich(
                              TextSpan(
                                  text: value
                                      .split(' /')
                                      .first
                                      .replaceAll(RegExp(r' mm$'), ''),
                                  children: [
                                    // หน่วย mm = ป้ายเล็กบางสีรอง
                                    if (value.endsWith(' mm'))
                                      TextSpan(
                                          text: ' mm',
                                          style: _t(13.0,
                                              color: bad
                                                  ? const Color(0xE6FFFFFF)
                                                  : _ink3,
                                              weight: FontWeight.w500)),
                                    if (value.contains(' /'))
                                      TextSpan(
                                          text: ' /${value.split(' /').last}',
                                          style: _t(13.0,
                                              color: bad
                                                  ? const Color(0xE6FFFFFF)
                                                  : _ink3,
                                              weight: FontWeight.w500)),
                                  ]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _num(20.0,
                                  color: bad ? Colors.white : _inkTitle,
                                  weight: FontWeight.w700)),
                          Text(sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _t(12.0,
                                  color: bad ? const Color(0xE6FFFFFF) : _ink3,
                                  weight: FontWeight.w500)),
                        ]),
                  ),
                  art,
                ]),
              ),
            ]),
          ),
        );
    // รูม่านตา: สองตา (ขวาของผู้ป่วยอยู่ซ้าย) ขนาดรูม่านตาตามมม.
    final mm = double.tryParse(
            RegExp(r'(\d+(?:\.\d+)?)\s*mm').firstMatch(pupil)?.group(1) ??
                '') ??
        3.0;
    // หน้าเดียวกับหุ่น 3D ในหน้าคัดกรอง (ภาพนิ่งเรนเดอร์ไว้ ชาย/หญิง × รูม่านตา 1–8 มม.)
    // ไม่ใช้ WebView ในการ์ด (เบา) · ขอบภาพจางเข้าพื้นการ์ด
    // ภาพตาจากหุ่น 3D หน้าคัดกรอง (ภาพนิ่ง ชาย/หญิง × รูม่านตา 1–8 มม.) ครอปเฉพาะแถบตา
    // กรอบมุมมนขอบขาวบาง ไม่จางขอบ (บนพื้นแดงจางแล้วดูเลอะ)
    // ภาพหน้าจากหุ่น 3D หน้าคัดกรอง เต็มการ์ด (ภาพนิ่ง ชาย/หญิง × รูม่านตา 1–8 มม.)
    // ซูมที่แถบตา (ตาเต็มความสูงการ์ด) ไม่ใช่ทั้งหน้า
    final pupilBg = ClipRect(
        // ภาพชิดบน (ตาอยู่ ~35 จากบน) · ขยายรอบแนวตา · เลื่อนลงให้ตาอยู่กลางการ์ด
        child: Transform.translate(
            offset: const Offset(14.0, 4.0),
            // ภาพหันข้างเรนเดอร์จากหุ่น 3D ตัวเดียวกับหน้าคัดกรอง (กล้องเยื้อง 0.5 rad) ไม่ใช่หมุนภาพแบน
            child: Transform.scale(
                scale: 1.1,
                alignment: const Alignment(0.0, -0.24),
                child: Image.asset(
                    'assets/images/er_pupil_${_sexOf(_case.hn) == 'หญิง' ? 'f' : 'm'}${mm.round().clamp(1, 8)}.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()))));
    // GCS: แถบคะแนนชุดเดียวกับหน้าประเมิน GCS (คะแนนใหญ่ /15 · E V M · ระดับ + แถบ 3–15)
    // 2 ช่องต่อแถว: GCS (แถบคะแนน) | รูม่านตา · สูงเท่ากัน
    // GCS แบบเดียวกับช่องรูม่านตา: ชื่อ · คะแนนใหญ่ /15 · E V M · ระดับ + แถบ 3–15 ชิดขวา
    final gcs = Row(children: [
      tile(
          'GCS',
          total == null
              ? (vm == null ? '-' : 'EC V${vm.$1} M${vm.$2}')
              : '$total /15',
          total == null
              ? (vm == null ? 'ยังไม่ประเมิน' : 'ตาบวมปิด')
              : 'E$e V$v M$mo',
          (total ?? 15) <= 8,
          Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                    total == null
                        ? ''
                        : total <= 8
                            ? 'Severe'
                            : total <= 12
                                ? 'Moderate'
                                : 'Mild',
                    // ฝั่งขวาเด่น: ระดับตัวใหญ่หนา + แถบยาวขึ้น
                    style: _t(17.0,
                        color: (total ?? 15) <= 8
                            ? Colors.white
                            : (total ?? 15) <= 12
                                ? const Color(0xFFDC8610)
                                : _inkTitle,
                        weight: FontWeight.w700)),
                const SizedBox(height: 8.0),
                SizedBox(
                    width: pair ? 64.0 : 128.0,
                    height: 18.0,
                    child: CustomPaint(painter: _GcsBarPainter(total))),
              ])),
    ]);
    final pupilTile = Row(children: [
      tile(
          'รูม่านตา',
          pupil == '-' ? '-' : 'R $pr  L $pl mm',
          pupil == '-'
              ? 'ยังไม่ประเมิน'
              : _case.blank
                  ? erPupilState(_case)?.$1 ?? ''
                  : pupil.split(' · ').skip(1).join(' '),
          pupilBad,
          const SizedBox.shrink(),
          bg: pupilBg),
    ]);
    // responsive: แผงกว้าง = คู่กันแถวเดียว · แผงแคบ = ซ้อนสองแถว (แถบ GCS กว้างตายตัว ไม่ล้น)
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < 420.0 && !pair) {
        return Column(children: [
          SizedBox(height: 92.0, child: gcs),
          const SizedBox(height: 10.0),
          SizedBox(height: 92.0, child: pupilTile),
        ]);
      }
      return SizedBox(
          height: 92.0,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: gcs),
            const SizedBox(width: 10.0),
            Expanded(child: pupilTile),
          ]));
    });
  }

  Widget _bodyRow() {
    if (!erBodyKnown(_case)) {
      final kg = _case.added?.kg, cm = _case.added?.cm;
      return Text(
          kg != null
              ? 'น้ำหนัก $kg kg ส่วนสูงยังไม่ได้วัด'
              : cm != null
                  ? 'ส่วนสูง ${cm.toStringAsFixed(0)} cm น้ำหนักยังไม่ได้วัด'
                  : 'น้ำหนัก ส่วนสูง ยังไม่ได้วัด',
          style: _t(13.0, color: _ink3));
    }
    final b = erBody(_case);
    String n1(double x) =>
        x % 1 == 0 ? x.toStringAsFixed(0) : x.toStringAsFixed(1);
    final bt = _case.bt.lastOrNull;
    // ค่าผิดปกติเป็นแดง: BT นอก 36.0–37.5 °C · BMI นอก 18.5–24.9 (WHO)
    // น้ำหนัก / ส่วนสูง / BSA ไม่มีช่วงปกติตายตัว
    final items = [
      ('น้ำหนัก', n1(b.kg), 'kg', false),
      ('ส่วนสูง', '${b.cm}', 'cm', false),
      // อุณหภูมิล่าสุด ต่อจากส่วนสูง (แถวนี้ต้องคงเดิม ผู้ใช้ยืนยัน 2026-10-14)
      if (bt != null && bt > 0.0) ('BT', n1(bt), '°C', bt < 36.0 || bt > 37.5),
      ('BMI', b.bmi.toStringAsFixed(1), 'kg/m²', b.bmi < 18.5 || b.bmi >= 25.0),
      ('BSA', b.bsa.toStringAsFixed(2), 'm²', false),
    ];
    // ไม่มีเส้นคั่นใต้แถว (ระยะห่างแยกส่วนพอ)
    final row = Container(
      padding: const EdgeInsets.only(bottom: 4.0),
      // แผงแคบ: ค่าเรียงต่อกันขึ้นบรรทัดใหม่ (ไม่มีเส้นคั่น) แทนการบีบจนล้น
      child: LayoutBuilder(builder: (context, box) {
        // ไอคอนกึ่งกลางแนวตั้งของแถว · ข้อความ (ชื่อ ค่า หน่วย) ยังเรียงตาม baseline
        Widget item(int i) => Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                  child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(items[i].$1,
                      style: _t(12.0, color: items[i].$4 ? _red : _ink3)),
                  const SizedBox(width: 6.0),
                  Text(items[i].$2,
                      style: _num(16.0,
                          color: items[i].$4 ? _red : _inkTitle,
                          weight: FontWeight.w600)),
                  const SizedBox(width: 2.0),
                  Text(items[i].$3, style: _t(11.0, color: _ink3)),
                ],
              )),
            ]);
        // กว้างพอเรียงบรรทัดเดียว (ไม่มีเส้นคั่น): กระจายเต็มความกว้าง 2026-10-20
        if (box.maxWidth >= 420.0 && box.maxWidth < items.length * 118.0) {
          return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [for (var i = 0; i < items.length; i++) item(i)]);
        }
        if (box.maxWidth < items.length * 118.0) {
          return Wrap(spacing: 16.0, runSpacing: 6.0, children: [
            for (var i = 0; i < items.length; i++) item(i),
          ]);
        }
        return Row(children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(
                  width: 1.0,
                  height: 18.0,
                  margin: const EdgeInsets.symmetric(horizontal: 10.0),
                  color: _line),
            Expanded(child: item(i)),
          ],
        ]);
      }),
    );
    // น้ำหนักจาก visit ก่อน: บอกที่มา ไม่ให้เข้าใจว่าชั่งวันนี้
    final from = _case.added?.bodyFrom;
    if (from == null) return row;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      row,
      Text('น้ำหนัก ส่วนสูง จาก visit ล่าสุด $from',
          style: _t(12.0, color: _ink3)),
    ]);
  }

  /// การ์ดผลแล็บล่าสุด: ค่า · H/L · ช่วงอ้างอิง · ตำแหน่งเทียบช่วงปกติ
  Widget _clyLabs() {
    // ภาษาเดียวกับเมนู Lab: ใบสั่งของครั้งนี้เรียงแถว (เหรียญสถานะ 2.5D · ชื่อรายการ · แบบฟอร์ม เวลา แผนก
    // · ผิดปกติ n / รอผล) · แตะใบ = แท็บ Lab ที่หน้าผลใบนั้น · ท้าย = ปุ่มดูทั้งหมด
    final now = [
      for (final o in _labOrders())
        if (o.visit == 0) o
    ];
    // eGFR (profile ไต: eGFR คำนวณจาก Cr + BUN Cr Na K Cl HCO₃): เปิด = ค่าชุดไตขึ้นก่อนรายการใบสั่ง
    final renal = _egfrProfile(erLabVisits(_case).first.labs);
    final on = _egfrOn && renal.isNotEmpty;
    return _bentoCard(
      title: 'ผลแล็บ',
      sub: 'ผลตรวจทางห้องปฏิบัติการของครั้งนี้',
      smallArt: true,
      // ภาพมุมขวา: ขวดแล็บ ↔ หลอดเลือด + ใบผล eGFR (Figma 1163:1354) จางสลับ + ขยายนิด ๆ
      artChild: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        switchInCurve: Curves.easeOutBack,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(
              scale: Tween(begin: 0.8, end: 1.0).animate(a),
              alignment: Alignment.bottomRight,
              child: c),
        ),
        child: on
            ? const KeyedSubtree(
                key: ValueKey('art-egfr'),
                child: _CcArt(
                    paths: _egfrArtPaths,
                    src: Rect.fromLTRB(42.0, 77.0, 486.0, 437.0)))
            : Image.asset('assets/images/er_os_lab.png',
                key: const ValueKey('art-lab'),
                fit: BoxFit.contain,
                alignment: Alignment.topRight,
                filterQuality: FilterQuality.medium),
      ),
      trail: renal.isEmpty
          ? null
          : Align(alignment: Alignment.centerLeft, child: _egfrPill(on)),
      more: 'ดูผลแล็บทั้งหมด',
      onMore: () => setState(() => _detailTab = 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // ชุดไต: การ์ดยืด/หดนุ่ม ๆ พร้อมจาง · ช่องผลลอยขึ้นทีละใบตอนเปิด (_Appear)
        AnimatedSize(
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            layoutBuilder: (cur, prev) =>
                Stack(alignment: Alignment.topCenter, children: [
              for (final p in prev)
                Positioned(left: 0.0, right: 0.0, top: 0.0, child: p),
              if (cur != null) cur,
            ]),
            child: on
                ? Padding(
                    key: const ValueKey('renal-on'),
                    padding: const EdgeInsets.only(bottom: 12.0),
                    // ช่องผลแบบหน้าผลใบสั่งในเมนู Lab (แถวละ 2 ใบ)
                    child: _clyCardGrid([
                      for (final (i, l) in renal.indexed)
                        _Appear(
                            index: i,
                            child: _flashWrap(
                                'lab:${l.name}', _labResultTile(l, i)))
                    ], per: 2, gap: 8.0, minW: 150.0),
                  )
                : const SizedBox(
                    key: ValueKey('renal-off'), width: double.infinity),
          ),
        ),
        now.isEmpty
            ? Text('ยังไม่มีผลแล็บ',
                style: _t(13.0, color: _ink3, weight: FontWeight.w500))
            : _labOrderList(now,
                byline: false, onOpen: () => setState(() => _detailTab = 6)),
      ]),
    );
  }

  /// ปุ่มเปิด/ปิดชุดไต (eGFR) ในการ์ดผลแล็บ · Google style: เปิด = พื้นฟ้าอ่อน ตัวกรมท่า ✓
  /// ปิด = ขาว ขอบเทา + · สลับสี/ไอคอนนุ่ม ๆ
  Widget _egfrPill(bool on) => _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _egfrOn = !_egfrOn);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 34.0,
            padding: const EdgeInsets.fromLTRB(10.0, 0.0, 14.0, 0.0),
            decoration: BoxDecoration(
              color: on ? const Color(0xFFE2EAF8) : _panel,
              borderRadius: BorderRadius.circular(100.0),
              border: Border.all(
                  color: on ? const Color(0x00C4C7CC) : const Color(0xFFC4C7CC),
                  width: 1.0),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (c, a) =>
                    ScaleTransition(scale: a, child: c),
                // ไอคอนเอกสาร (ใบผลค่าไต) · เปิดอยู่ = แบบทึบ
                child: Icon(
                    on ? Icons.description_rounded : Icons.description_outlined,
                    key: ValueKey(on),
                    size: 18.0,
                    color: on ? _blue : _ink2),
              ),
              const SizedBox(width: 4.0),
              Text('ดูค่าการทำงานของไต (eGFR)',
                  style: _t(13.0,
                      color: on ? _blue : _ink2, weight: FontWeight.w600)),
            ]),
          ),
        ),
      );

  /// ช่องผลตัวเลขแบบหน้าผลใบสั่งในเมนู Lab: การ์ดซ้อนขาว ขอบ 0.5 · เหรียญสถานะ 2.5D · ชื่อ · ผล + หน่วย
  /// footer = ป้ายค่าปกติ + ช่วง · ผิดปกติ = ไล่สีส้มเตือนจางจากขอบบน (ชุดเดียวกับ resultRow)
  Widget _labResultTile(ErLab l, int n) {
    String fv(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : '$v';
    final bad = l.abnormal;
    final unit =
        l.isNumeric ? _FeaturesPatientAiSummaryPart._labUnit(l.name) : '';
    // eGFR = ค่าต่ำสุดอย่างเดียว (≥ 60)
    final ref = !l.isNumeric
        ? ''
        : l.name == 'eGFR'
            ? '≥ ${fv(l.lo)}'
            : '${fv(l.lo)}-${fv(l.hi)}';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _panel,
        gradient: bad
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x0FF29900), Color(0x00F29900)],
                stops: [0.0, 0.6])
            : null,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10.0, 8.0, 12.0, 8.0),
          child: Row(children: [
            SizedBox.square(
              dimension: 28.0,
              child: FittedBox(
                child: _CoinPop(
                  index: n,
                  child: bad
                      ? const _SoStatusCoin.abnormal()
                      : const _SoStatusCoin.done(),
                ),
              ),
            ),
            const SizedBox(width: 10.0),
            Expanded(
              child: Text(l.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(14.0, color: _ink, weight: FontWeight.w600)),
            ),
            const SizedBox(width: 8.0),
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: l.resultText,
                  style: _num(15.0,
                      color: bad ? _labWarn : _inkTitle,
                      weight: FontWeight.w700)),
              if (unit.isNotEmpty)
                TextSpan(
                    text: ' $unit',
                    style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
            ])),
          ]),
        ),
        if (ref.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(10.0, 5.0, 12.0, 5.0),
            child: Row(children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5.0, vertical: 1.0),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(4.0),
                  border: Border.all(color: _line),
                ),
                child: Text('ค่าปกติ',
                    style: _t(10.5, color: _ink3, weight: FontWeight.w600)),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(ref,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: _num(12.0, color: _ink2, weight: FontWeight.w500)),
              ),
            ]),
          ),
      ]),
    );
  }

  /// การ์ดผล Lab หนึ่งรายการ ตามชนิด: ตัวเลข (H/L + แถบจุด) · ข้อความ · ภาพ
  /// แตะ = เลือก/เอาออกจากการเปรียบเทียบ (วงกรมท่า = เลือกอยู่)
  Widget _clyLabTile(ErLab l, {bool pick = false}) {
    // pick = โหมดเลือกเปรียบเทียบ (แท็บแล็บ) · ภาพรวม: แตะแล้วไปเทียบที่แท็บแล็บ
    final on = pick && _labSel.contains(l.name);
    final hi = l.isNumeric && l.value > l.hi,
        lo = l.isNumeric && l.value < l.lo;
    final bad = l.abnormal;
    String f(double x) =>
        x % 1 == 0 ? x.toStringAsFixed(0) : x.toStringAsFixed(1);
    Widget flag(String t) => Container(
          constraints: const BoxConstraints(minWidth: 15.0),
          height: 15.0,
          padding: const EdgeInsets.symmetric(horizontal: 3.0),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: _glossGrad(_red),
            borderRadius: BorderRadius.circular(4.0),
            boxShadow: _glossLift(_red),
          ),
          foregroundDecoration: const _InnerGloss(4.0, dark: true),
          child: Text(t,
              style: _t(8.5, color: Colors.white, weight: FontWeight.w800)),
        );
    final body = switch (l.type) {
      ErLabType.numeric => [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(f(l.value),
                      style: _num(15.0,
                          color: bad ? _red : _inkTitle,
                          weight: FontWeight.w600)),
                  Text(' | ', style: _t(9.0, color: _ink3)),
                  // eGFR เกณฑ์ปกติเป็นขั้นต่ำ (≥ 60) ไม่ใช่เพดาน
                  Text(l.name == 'eGFR' ? '≥${f(l.lo)}' : f(l.hi),
                      style: _num(9.5, color: _ink3)),
                ]),
          ),
          const SizedBox(height: 6.0),
          _labDots(l.value, l.hi, bad, dots: 10),
        ],
      ErLabType.text => [
          Text(l.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _t(12.5,
                  color: bad ? _red : _inkTitle, weight: FontWeight.w600)),
        ],
      ErLabType.pdf => [
          Row(children: [
            const Icon(Icons.picture_as_pdf_outlined, size: 16.0, color: _ink2),
            const SizedBox(width: 4.0),
            Expanded(
              child: Text(l.text.isEmpty ? 'PDF' : l.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12.0,
                      color: bad ? _red : _inkTitle, weight: FontWeight.w600)),
            ),
          ]),
        ],
      ErLabType.image => [
          ClipRRect(
            borderRadius: BorderRadius.circular(6.0),
            child: Image.asset(l.image,
                height: 34.0, width: double.infinity, fit: BoxFit.cover),
          ),
          if (l.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3.0),
              child: Text(l.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(9.5,
                      color: bad ? _red : _ink2, weight: FontWeight.w600)),
            ),
        ],
    };
    return _Press(
      child: GestureDetector(
        onLongPress: () => _copyText(l.name, _labCopy(l)),
        onTap: () => setState(() {
          if (!pick) {
            _labSel
              ..clear()
              ..add(l.name);
            _detailTab = 6;
          } else if (on) {
            _labSel.remove(l.name);
          } else {
            _labSel.add(l.name);
          }
        }),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8.0, 7.0, 8.0, 8.0),
          decoration: _clyTileDeco(edge: on ? _blue : _line).copyWith(
              border:
                  Border.all(color: on ? _blue : _line, width: on ? 1.6 : 1.0)),
          foregroundDecoration: const _InnerGloss(10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                if (l.type != ErLabType.numeric) ...[
                  Icon(
                      l.type == ErLabType.image
                          ? Icons.image_rounded
                          : Icons.notes_rounded,
                      size: 11.0,
                      color: _ink3),
                  const SizedBox(width: 3.0),
                ],
                Expanded(
                  child: Text(l.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(9.5, color: _ink2)),
                ),
                // ป้าย H/L แบบรายงานแล็บ · ข้อความ/ภาพที่ผิดปกติ = !
                if (hi || lo) flag(hi ? 'H' : 'L') else if (bad) flag('!'),
                // ผลใหม่ที่ยังไม่เปิดดู
                if (_labNewOf(_case.hn).contains(l.name)) ...[
                  const SizedBox(width: 4.0),
                  _newDot(8.0),
                ],
              ]),
              const SizedBox(height: 2.0),
              ...body,
            ],
          ),
        ),
      ),
    );
  }

  /// ผลของชุดผล 1 visit จัดเป็น ใบสั่ง → [(Profile ว่าง = รายการเดี่ยว, [(ผล, ค่าอ้างอิง)])]
  /// สั่ง Profile ไหนได้ผลทุกรายการในชุด (ที่เคสไม่มีเติมค่าปกติจาก erLabRefs) เรียงตามแค็ตตาล็อก
  Map<String, List<(String, List<(ErLab, ErLabRef?)>)>> _labGroups(
      List<ErLab> labs) {
    final real = <String, ErLab>{};
    final profiles = <String>{}, singles = <String>{};
    final others = <ErLab>[];
    for (final l in labs) {
      assert(erLabAtValid(l.at), 'ผล ${l.name} ไม่มีในแค็ตตาล็อก: ${l.at}');
      final a = l.at;
      if (a.sheet.isEmpty) {
        others.add(l);
        continue;
      }
      real['${a.sheet}|${a.item}'] = l;
      (a.profile.isEmpty ? singles : profiles)
          .add('${a.sheet}|${a.profile.isEmpty ? a.item : a.profile}');
    }
    final sheets = <String, List<(String, List<(ErLab, ErLabRef?)>)>>{};
    final seen = <String>{};
    final cr = real['$erSheetBio|Creatinine'];
    for (final form in erLabForms.values) {
      for (final (sheet, tests) in form) {
        for (final (test, results) in tests) {
          final prof = results.isNotEmpty;
          if (!(prof ? profiles : singles).contains('$sheet|$test')) continue;
          if (!seen.add('$sheet|$test')) continue;
          final rows = <(ErLab, ErLabRef?)>[];
          for (final m in prof ? results : [test]) {
            final at = (sheet: sheet, profile: prof ? test : '', item: m);
            final ref = erLabRefOf(at);
            var l = real['$sheet|$m'];
            // eGFR คำนวณจาก Creatinine จริง (ไม่ใช้ค่าจำลอง)
            if (l == null && m == 'eGFR(CKD-EPI)' && cr != null) {
              l = ErLab(m, _egfr(cr.value, _case.age, _female).roundToDouble(),
                  60, 200,
                  at: at);
            }
            // ค่าที่สัมพันธ์กับผลจริงในใบเดียวกัน (ไม่ให้ค่าจำลองขัดกัน)
            // Hct ≈ Hb × 3 · RBC ≈ Hb / 2.9 · Cl ≈ Na − 34 (anion gap ปกติ)
            final hb = real['$sheet|Hemoglobin'];
            final na = real['$sheet|Sodium'];
            if (l == null && ref != null && ref.normal.isEmpty) {
              final v = switch (m) {
                'Hematocrit' when hb != null => hb.value * 3,
                'RBC' when hb != null => hb.value / 2.9,
                'Chloride' when na != null => na.value - 34,
                _ => null,
              };
              if (v != null) {
                l = ErLab(m, double.parse(v.toStringAsFixed(1)), ref.lo, ref.hi,
                    at: at);
              }
            }
            if (l == null && ref != null) {
              // ผลข้อความ: ค่าจำลอง (show) ต่างจากค่าปกติ = ผิดปกติ
              l = ref.normal.isEmpty
                  ? ErLab(m, ref.mock, ref.lo, ref.hi, at: at)
                  : ErLab.text(m, ref.show.isEmpty ? ref.normal : ref.show,
                      flagged: ref.show.isNotEmpty && ref.show != ref.normal,
                      at: at);
            }
            if (l != null) rows.add((l, ref));
          }
          (sheets[sheet] ??= []).add((prof ? test : '', rows));
        }
      }
    }
    if (others.isNotEmpty) {
      sheets['ใบสั่ง LAB อื่น ๆ'] = [
        ('', [for (final l in others) (l, null)])
      ];
    }
    return sheets;
  }

  /// ใบสั่ง Lab ทุก visit ใหม่ → เก่า (แบบหน้าการสั่ง Lab ของ HOSxP): ใบละเลข
  /// ใบที่สั่งพร้อมกันจากแบบฟอร์มเดียว (เช่น Biochemistry + Hematology) แยกเป็นคนละใบ
  /// เลขที่ เวลา ผู้สั่งของ visit เก่าเป็นค่าจำลองคงที่ต่อ HN + วันที่
  List<_LabOrder> _labOrders() {
    final c = _case;
    final out = <_LabOrder>[];
    // ใบสั่งจากคำสั่งแพทย์ visit นี้: เลขเดียวกับประวัติคำสั่ง · ยังไม่ทำ = ใบรอผล
    final fromOrders = _soLabOrdersOf(c.hn);
    for (final (vi, v) in erLabVisits(c).indexed) {
      final h = '${c.hn}|${v.date}'
          .codeUnits
          .fold<int>(7, (a, x) => (a * 31 + x) % 9973);
      String two(int x) => x.toString().padLeft(2, '0');
      final time = vi == 0 && c.times.isNotEmpty
          ? c.times.first
          : '${two(8 + h % 3)}:${two(5 + h % 50)}';
      final by = vi == 0
          ? (ErSession.instance.user?.name ?? 'แพทย์เวร')
          : const [
              'นพ. ธีรภัทร อ.',
              'พญ. ศิริพร กิตติวงศ์',
              'นพ. กิตติพัฒน์ ร.'
            ][h % 3];
      for (final (si, e) in _labGroups(v.labs).entries.indexed) {
        // ผลของ visit นี้ = ใบที่ทำแล้วในคำสั่งแพทย์ (ใบเดียวกัน) → ใช้เลข/เวลา/ผู้สั่งของใบนั้น
        // จับคู่ด้วยใบเดียวกัน + รายการที่สั่งตรงกับผลที่มี (ไม่ใช่แค่ใบเดียวกัน)
        // ผลออกแล้ว = ถือว่าใบนั้นทำแล้ว แม้สถานะในคำสั่งยังไม่อัปเดต
        final got = {
          for (final (prof, rows) in e.value)
            if (prof.isNotEmpty)
              prof
            else ...[for (final r in rows) r.$1.at.item]
        };
        final ord = vi != 0
            ? null
            : fromOrders
                .where((x) => x.sheet == e.key && x.tests.any(got.contains))
                .firstOrNull;
        out.add((
          no: ord?.no ?? '${365514 - vi * 4127 - h % 300 + si}',
          sheet: e.key,
          date: v.date,
          time: ord?.time ?? time,
          place: v.place.replaceAll(' · ', ' '),
          by: ord?.by ?? by,
          visit: vi,
          // นาทีที่รับสิ่งส่งตรวจ / รายงานผล นับจากเวลาสั่ง
          recv: 8 + (h + si) % 12,
          report: 55 + (h * 7 + si * 13) % 60,
          groups: e.value,
          pending: false,
        ));
      }
      // ใบรอผล: สั่งใน visit นี้แต่ยังไม่มีผล ขึ้นบนสุดของ visit
      if (vi == 0) {
        final shown = {for (final o in out) o.no};
        // ใบที่จับคู่กับผลไปแล้ว (ผลออก) ไม่ขึ้นเป็นรอผลซ้ำ
        final today = v.date;
        out.insertAll(0, [
          for (final x in fromOrders)
            if (!x.done && !shown.contains(x.no))
              (
                no: x.no,
                sheet: x.sheet,
                date: today,
                time: x.time,
                place: v.place.replaceAll(' · ', ' '),
                by: x.by,
                visit: 0,
                recv: 0,
                report: 0,
                groups: [
                  for (final t in x.tests)
                    (
                      erLabForms.values
                              .expand((f) => f)
                              .expand((sh) => sh.$2)
                              .any((y) => y.$1 == t && y.$2.isNotEmpty)
                          ? t
                          : '',
                      [
                        (
                          ErLab.text(t, 'รอผล',
                              at: (sheet: x.sheet, profile: '', item: t)),
                          null
                        )
                      ]
                    )
                ],
                pending: true,
              ),
        ]);
      }
    }
    return out;
  }

  /// badge ค่าปกติ (ค่าอ้างอิง) แบบ chip ของ Google ใช้ร่วมหน้าคัดกรองและผล Lab
  /// หน้าคัดกรอง: ปกติ = เขียว ติ๊ก · ผิดปกติ = แดง (ข้อยกเว้นสีเขียวใน design-rules)
  /// plain = เทาเหมือนกันทุกอัน ไม่มีไอคอน (ผล Lab: ผล + ป้าย H/L บอกผิดปกติอยู่แล้ว)
  Widget _refBadge(String ref, bool bad, {bool plain = false}) => plain
      ? Container(
          height: 24.0,
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          decoration: BoxDecoration(
            color: _panelSoft,
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('ค่าปกติ $ref',
                style: _num(12.0, color: _ink2, weight: FontWeight.w600)),
          ]),
        )
      : Container(
          height: 24.0,
          padding: const EdgeInsets.fromLTRB(6.0, 0.0, 8.0, 0.0),
          decoration: BoxDecoration(
            color: (bad ? _red : _green).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
                bad
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                size: 14.0,
                color: bad ? _red : _green),
            const SizedBox(width: 4.0),
            Text('ค่าปกติ $ref',
                style: _num(12.0,
                    color: bad ? _red : _green, weight: FontWeight.w600)),
          ]),
        );

  /// ดูใบรายงานผล PDF: แผ่นล่างติดขอบจอ (มุมโค้งเฉพาะด้านบน) กว้างพอดีหน้า A4
  /// หัวแผ่น = ชื่อผล · ดาวน์โหลด · แชร์ · ปิด · เลื่อนหน้า หนีบซูม
  /// กดดาวน์โหลด/แชร์: ปิดแผ่นก่อน แล้วขึ้นคำเตือน (design-rules: ห้าม dialog ซ้อนบน sheet)
  /// ยกเลิก = เปิดแผ่นกลับมา · รับทราบ = ทำงานนั้นต่อ (แผ่นไม่กลับมา)
  Future<void> _labPdfView(String title, String asset) async {
    final file = title.replaceAll(RegExp(r'[^A-Za-z0-9ก-๙]+'), '_');
    // ตำแหน่งปุ่มแชร์บนจอ (iPad ต้องใช้วางแผ่นแชร์ของระบบ)
    Rect? shareAt;
    final what = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      // ปิดได้ทางปุ่ม × เท่านั้น: แตะพื้นหลัง/ลากลง/ปุ่มย้อนกลับ ไม่ปิด
      isDismissible: false,
      enableDrag: false,
      backgroundColor: _panel,
      barrierColor: Colors.black.withValues(alpha: 0.25),
      constraints: const BoxConstraints(maxWidth: 560.0),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      clipBehavior: Clip.antiAlias,
      builder: (ctx) {
        return PopScope(
          canPop: false,
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.88,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20.0, 12.0, 8.0, 8.0),
                    child: Row(children: [
                      Expanded(
                        child: Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(18.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                      ),
                      IconButton(
                        tooltip: 'ปิด',
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded,
                            color: _ink2, size: 22.0),
                      ),
                    ]),
                  ),
                  const Divider(height: 1.0, thickness: 1.0, color: _line),
                  // footer ลอยทับเอกสาร (แบบ footer แผงของแอป): ไม่มีแถบ ไม่มีเส้นคั่น
                  // เอกสารจางหายใต้ปุ่ม (ไล่พื้นเทาเข้มขึ้นจากใส)
                  Expanded(
                    child: Stack(children: [
                      Positioned.fill(child: ErPdfView(asset: asset)),
                      Positioned(
                        left: 0.0,
                        right: 0.0,
                        bottom: 0.0,
                        child: IgnorePointer(
                          child: Container(
                            height: 110.0,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x00F1F3F4), Color(0xFFF1F3F4)],
                                stops: [0.0, 0.55],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0.0,
                        right: 0.0,
                        bottom: 0.0,
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                                16.0, 8.0, 16.0, 12.0),
                            child: Row(children: [
                              // ปุ่มหลักเต็มกว้าง (pill กรมท่าทึบ) · แชร์เป็นไอคอนข้าง ๆ
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () =>
                                      Navigator.pop(ctx, 'ดาวน์โหลด'),
                                  icon: const Icon(Icons.download_rounded,
                                      size: 20.0),
                                  label: const Text('ดาวน์โหลด'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _blue,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(48.0),
                                    shape: const StadiumBorder(),
                                    textStyle:
                                        _t(15.0, weight: FontWeight.w600),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              // แชร์ = ปุ่มไอคอนอย่างเดียว (ตำแหน่งปุ่มใช้วางแผ่นแชร์ของระบบบน iPad)
                              Builder(
                                  // ปุ่มรอง: วงกลมขาวขอบเทา สูงเท่าปุ่มหลัก (48)
                                  // (แอปใช้ Material 2 จึงวาดพื้นเองแทน IconButton.styleFrom)
                                  builder: (bctx) => Tooltip(
                                        message: 'แชร์',
                                        child: Material(
                                          color: _panel,
                                          elevation: 1.0,
                                          shape: const CircleBorder(
                                              side: BorderSide(
                                                  color: Color(0xFFC4C7CC))),
                                          clipBehavior: Clip.antiAlias,
                                          child: InkWell(
                                            onTap: () {
                                              final box =
                                                  bctx.findRenderObject()
                                                      as RenderBox?;
                                              shareAt = box == null
                                                  ? null
                                                  : box.localToGlobal(
                                                          Offset.zero) &
                                                      box.size;
                                              Navigator.pop(ctx, 'แชร์');
                                            },
                                            child: const SizedBox(
                                              width: 48.0,
                                              height: 48.0,
                                              child: Icon(
                                                  Icons.ios_share_rounded,
                                                  size: 22.0,
                                                  color: _blue),
                                            ),
                                          ),
                                        ),
                                      )),
                            ]),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ]),
          ),
        );
      },
    );
    if (what == null || !mounted) return;
    // เตือนการใช้ข้อมูลผู้ป่วย (PDPA) แล้วต้องกดรับทราบ
    final ok = await _paperAsk<bool>(
          heading: 'ข้อควรระวังก่อน$what',
          sub:
              'เอกสารนี้มีข้อมูลสุขภาพของผู้ป่วย เป็นข้อมูลส่วนบุคคลที่อ่อนไหว '
              'ใช้เพื่อการรักษาผู้ป่วยรายนี้เท่านั้น ห้ามส่งต่อให้ผู้ไม่เกี่ยวข้อง '
              'หรือเผยแพร่ในช่องทางสาธารณะ และลบไฟล์เมื่อไม่ใช้แล้ว '
              'ผู้$whatต้องรับผิดชอบตาม พ.ร.บ.คุ้มครองข้อมูลส่วนบุคคล',
          icon: Icons.privacy_tip_outlined,
          tone: _blue,
          actions: const [
            ('ยกเลิก', false, false),
            ('รับทราบ', true, false),
          ],
        ) ==
        true;
    if (!mounted) return;
    // ยกเลิก = แผ่นเดิมกลับมา
    if (!ok) {
      await _labPdfView(title, asset);
      return;
    }
    if (what == 'แชร์') {
      await erPdfShare(asset, file, origin: shareAt);
      return;
    }
    await erPdfToFile(asset, file, docs: true);
    HapticFeedback.mediumImpact();
    if (mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('บันทึก $file.pdf ในเครื่องแล้ว')));
    }
  }

  /// วันที่แบบ วัน เดือนย่อ ปี (23 ก.ย. 69) ชุดเดียวกับตารางเปรียบเทียบผล Lab
  String _labThDate(String d) {
    const m = [
      'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', //
      'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
    ];
    final p = d.split('/');
    final mo = p.length == 3 ? int.tryParse(p[1]) : null;
    if (mo == null || mo < 1 || mo > 12) return d;
    final y = p[2].length == 4 ? p[2].substring(2) : p[2];
    return '${int.tryParse(p[0]) ?? p[0]} ${m[mo - 1]} $y';
  }

  /// ครั้งที่มาที่เลือกดู (0 = ครั้งนี้) · เลือกไว้แต่ไม่มีในคนไข้นี้ = ครั้งนี้
  int _labDayOf(List<_LabOrder> orders) =>
      orders.any((o) => o.visit == _labDay) ? _labDay : 0;

  List<_LabOrder> _labDayOrders(List<_LabOrder> orders) {
    final d = _labDayOf(orders);
    return [
      for (final o in orders)
        if (o.visit == d) o
    ];
  }

  /// แถบเลือกวัน: วันที่มีผล Lab เท่านั้น ใหม่ไปเก่า · ที่เลือก = พื้นฟ้าอ่อน ขอบกรมท่า
  /// [header] = ปุ่มในแถบหัวหน้าย่อยมือถือ (สูง 44 ขอบบาง แบบปุ่มเลือกวันหน้าข้อมูลผู้ป่วย)
  Widget _labDayPicker(List<_LabOrder> orders, {bool header = false}) {
    final days = <int, _LabOrder>{};
    for (final o in orders) {
      days.putIfAbsent(o.visit, () => o);
    }
    final cur = _labDayOf(orders);
    final first = days.keys.isEmpty ? 0 : days.keys.first;

    // แท็บขีดใต้แบบหน้ากิจกรรมพยาบาล
    Widget tab(int v, _LabOrder o) {
      final on = v == cur;
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            setState(() => _labDay = v);
          },
          child: IntrinsicWidth(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 9.0),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(v == first ? 'ล่าสุด' : _labThDate(o.date),
                              style: _num(14.0,
                                  color: on ? _blue : _ink2,
                                  weight:
                                      on ? FontWeight.w600 : FontWeight.w500)),
                        ]),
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

    // มือถือ: ปุ่มเลือกวัน (ผู้ใช้ 2026-12-11 "ไม่เอา tab เอาเป็นปุ่มกดแล้วเลือกวัน")
    // ปุ่มกรอบมน ไอคอนปฏิทิน + วันที่ที่ดูอยู่ · แตะ = แผ่นล่างรายการวันที่มีผล Lab (ที่เลือกอยู่มีเครื่องหมายถูก)
    if (_ptPhone) {
      // ยังไม่มีผล Lab = ไม่มีวันให้เลือก (กันอ่าน days[cur] ว่าง)
      if (!days.containsKey(cur)) return const SizedBox.shrink();
      String label(int v, _LabOrder o) =>
          v == first ? 'ล่าสุด ${_labThDate(o.date)}' : _labThDate(o.date);
      Future<void> pick() async {
        HapticFeedback.selectionClick();
        final keys = days.keys.toList();
        var pickedI = math.max(0, keys.indexOf(cur));
        final wc = FixedExtentScrollController(initialItem: pickedI);
        final v = await showModalBottomSheet<int>(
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
                    child: Text('เลือกวันที่ตรวจ',
                        style: _t(17.0,
                            color: _inkTitle, weight: FontWeight.w700)),
                  ),
                ),
                // วงล้อเลือกวัน แบบตัวเลือกเวลาแท็บเล็ต (ผู้ใช้ 2026-12-11 "เอาที่เป็นเลื่อน ๆ แบบนี้")
                // แถบกลาง E2EAF8 = วันที่เลือก · นอกแถบจาง 35% · ปุ่มหลักเดียว "ยืนยัน"
                StatefulBuilder(builder: (ctx2, set) {
                  return Column(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(
                      height: 44.0 * 5,
                      child: Stack(alignment: Alignment.center, children: [
                        Container(
                          height: 44.0,
                          margin: const EdgeInsets.symmetric(horizontal: 20.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2EAF8),
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                        ),
                        ListWheelScrollView.useDelegate(
                          controller: wc,
                          itemExtent: 44.0,
                          diameterRatio: 1.6,
                          perspective: 0.004,
                          overAndUnderCenterOpacity: 0.35,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (i) {
                            HapticFeedback.selectionClick();
                            set(() => pickedI = i);
                          },
                          childDelegate: ListWheelChildBuilderDelegate(
                            childCount: keys.length,
                            builder: (_, i) => Center(
                              child: Text(label(keys[i], days[keys[i]]!),
                                  style: _t(18.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w600)),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 0.0),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48.0,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: _blue,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(100.0)),
                          ),
                          onPressed: () => Navigator.of(ctx).pop(keys[pickedI]),
                          child: Text('ยืนยัน',
                              style: _t(15.0,
                                  color: Colors.white,
                                  weight: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ]);
                }),
              ]),
            ),
          ),
        );
        if (v != null && v != cur && mounted) setState(() => _labDay = v);
      }

      return _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: pick,
          child: Container(
            height: header ? 44.0 : 36.0,
            padding: header
                ? const EdgeInsets.fromLTRB(14.0, 0.0, 10.0, 0.0)
                : const EdgeInsets.fromLTRB(12.0, 0.0, 8.0, 0.0),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(100.0),
              border: Border.all(
                  color: const Color(0xFFDADCE0), width: header ? 0.5 : 1.0),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.calendar_today_rounded,
                  size: 16.0, color: _blue),
              const SizedBox(width: 8.0),
              Text(label(cur, days[cur]!),
                  style: _t(14.0,
                      color: _inkTitle,
                      weight: header ? FontWeight.w500 : FontWeight.w600)),
              const SizedBox(width: 2.0),
              const Icon(Icons.expand_more_rounded, size: 20.0, color: _ink2),
            ]),
          ),
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final MapEntry(key: v, value: o) in days.entries) tab(v, o),
      ]),
    );
  }

  /// Insight ผล Lab: สรุปจำนวนแย่ลง/ดีขึ้น/คงที่ + ไทล์แนวโน้มต่อค่า (โครงเดียวกับไทล์แนวโน้มหน้าภาพรวม:
  /// ชื่อ + ป้ายต่าง + ค่าใหญ่ + "จาก" + กราฟ _OvSpark บนช่วงปกติ + footer)
  /// เทียบได้เฉพาะผลตัวเลขที่มีในครั้งที่เลือก · ไม่มีครั้งก่อนเลย = ไม่แสดง section
  Widget _labInsight(
      _LabOrder o,
      Widget Function(String, List<Widget>, {Widget? trail}) card,
      StateSetter ss) {
    final visits = erLabVisits(_case);
    final cur = [
      for (final g in o.groups)
        for (final r in g.$2)
          if (r.$1.isNumeric) r.$1
    ];
    // หน่วยตามแถวผลด้านบน (ค่าจากแค็ตตาล็อกก่อน ไม่มีค่อยเดา)
    final units = {
      for (final g in o.groups)
        for (final r in g.$2)
          r.$1: (r.$2?.unit.isNotEmpty ?? false)
              ? r.$2!.unit
              : _FeaturesPatientAiSummaryPart._labUnit(r.$1.name)
    };
    ErLab? at(int vi, ErLab l) {
      for (final p in visits[vi].labs) {
        if (p.isNumeric && p.at.sheet == l.at.sheet && p.at.item == l.at.item) {
          return p;
        }
      }
      return null;
    }

    // ครั้งที่เทียบได้: เก่ากว่าใบนี้ และมีอย่างน้อย 1 รายการตรงกัน (ใหม่ไปเก่า)
    final opts = [
      for (var i = o.visit + 1; i < visits.length; i++)
        if (cur.any((l) => at(i, l) != null)) i
    ];
    if (cur.isEmpty || opts.isEmpty) return const SizedBox.shrink();
    final key = '${_case.hn}|${o.no}';
    // ครั้งที่เลือกเทียบ (เลือกได้หลายครั้ง) · ไม่มี = ครั้งก่อนล่าสุด
    final sel = {...?_labCmpSet[key]}.where(opts.contains).toSet();
    if (sel.isEmpty) sel.add(opts.first);
    final picks = [
      for (final i in opts)
        if (sel.contains(i)) i
    ]; // ใหม่ → เก่า

    // ห่างจากช่วงปกติเท่าไร (0 = อยู่ในช่วง) ใช้ตัดสินแย่ลง/ดีขึ้น
    double off(double v, ErLab l) =>
        v < l.lo ? l.lo - v : (v > l.hi ? v - l.hi : 0.0);
    String fv(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : '$v';
    // (ค่าตอนนี้, ค่าที่เทียบ, ทิศ: 1 แย่ลง -1 ดีขึ้น 0 คงที่, ชุดค่าเก่า→ใหม่)
    final items = <(ErLab, double, int, List<double>)>[];
    // ค่าที่เทียบ = ครั้งที่เลือกที่ใหม่ที่สุดที่มีรายการนี้ (ป้ายต่าง + สรุป)
    // กราฟ = ทุกครั้งที่เลือก เก่า → ใหม่ แล้วจบที่ค่าครั้งนี้
    final hist = <ErLab, List<(int, double)>>{};
    for (final l in cur) {
      final got = [
        for (final i in picks)
          if (at(i, l) case final x?) (i, x.value)
      ];
      if (got.isEmpty) continue;
      hist[l] = got;
      final p = at(got.first.$1, l)!;
      final a = off(p.value, l), b = off(l.value, l);
      final eps = (l.hi - l.lo).abs() * 0.02 + 1e-9;
      final dir = b > a + eps ? 1 : (b < a - eps ? -1 : 0);
      final series = <double>[
        for (final g in got.reversed) g.$2,
        l.value,
      ];
      items.add((l, p.value, dir, series));
    }
    // แย่ลงก่อน แล้วผิดปกติ แล้วที่เหลือ
    items.sort((x, y) {
      final d = y.$3.compareTo(x.$3);
      if (d != 0) return d;
      return (y.$1.abnormal ? 1 : 0).compareTo(x.$1.abnormal ? 1 : 0);
    });
    final worse = items.where((x) => x.$3 == 1).length;
    final better = items.where((x) => x.$3 == -1).length;
    final date = _labThDate(visits[picks.first].date);

    // ชิปครั้งที่เทียบ (เลือกได้หลายอัน · ต้องเหลืออย่างน้อย 1)
    // แบบ pill เลือกใช้/เลือกอยู่ของหน้าคำสั่งแพทย์: ไม่เลือก = ขอบเทา · เลือก = พื้น surface ตัวกรมท่า (ไม่มีไอคอน)
    // ชิปแรก = ครั้งนี้ (วันที่ล่าสุด) เลือกอยู่เสมอ กดเอาออกไม่ได้
    Widget chip(int i) {
      final self = i == o.visit;
      final on = self || sel.contains(i);
      return _Press(
        child: GestureDetector(
          onTap: () {
            if (self || (on && sel.length == 1)) return;
            HapticFeedback.selectionClick();
            ss(() => _labCmpSet[key] = on ? (sel..remove(i)) : (sel..add(i)));
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 32.0,
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            decoration: BoxDecoration(
              color: on ? _panelSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(100.0),
              border:
                  Border.all(color: on ? _panelSoft : const Color(0xFFDADCE0)),
            ),
            child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(_labThDate(visits[i].date),
                      style: _num(13.0,
                          color: on ? _blue : _ink2, weight: FontWeight.w600)),
                ]),
          ),
        ),
      );
    }

    // change motion ตอนเปลี่ยนครั้งที่เทียบ: ส่วนที่เปลี่ยนจางเข้า + เลื่อนขึ้นเล็กน้อย 220ms
    // (ตาราง Motion: เปลี่ยนเล็ก 160-220 easeOutCubic) · ส่วนที่ไม่เปลี่ยน (ชื่อ ค่าครั้งนี้) นิ่ง
    final sig = picks.join(',');
    // bySig = false: key ตามข้อความเอง (เปลี่ยนเฉพาะเมื่อข้อความเปลี่ยนจริง ไม่ใช่ทุกครั้งที่กดชิป)
    Widget swap(String id, Widget child,
            {Alignment align = Alignment.topLeft, bool bySig = true}) =>
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (cur, prev) => Stack(
              alignment: align, children: [...prev, if (cur != null) cur]),
          transitionBuilder: (c, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.0, 0.25), end: Offset.zero)
                  .animate(anim),
              child: c,
            ),
          ),
          child: KeyedSubtree(
              key: ValueKey(bySig ? '$id|$sig' : id), child: child),
        );

    // ไทล์ต่อค่า (โครงไทล์แนวโน้มหน้าภาพรวม)
    Widget tile((ErLab, double, int, List<double>) x) {
      final (l, a, dir, series) = x;
      final b = l.value;
      final tc = l.abnormal ? _labWarn : _ink;
      final pc = dir == 1 ? _labWarn : _ink2;
      final unit = units[l] ?? '';
      // มือถือ: แถวเดียวต่อค่า (ผู้ใช้ 2026-12-11 "กินพื้นที่") ชื่อ + ค่าปกติซ้าย · กราฟเส้นเล็กกลาง ·
      // ค่าล่าสุด + การเปลี่ยนแปลงขวา (สีตามแนวโน้ม: แย่ลง = ส้มเตือน · ดีขึ้น = เขียว · คงที่ = เทา)
      if (_ptPhone) {
        final dc = dir == 1
            ? _labWarn
            : dir == -1
                ? const Color(0xFF1E8E3E)
                : _ink2;
        return Container(
          padding: const EdgeInsets.fromLTRB(14.0, 10.0, 14.0, 10.0),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(14.0),
          ),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.at.item.isEmpty ? l.name : l.at.item,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(14.0, color: _ink, weight: FontWeight.w600)),
                    Text('ค่าปกติ ${fv(l.lo)}-${fv(l.hi)}',
                        style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
                  ]),
            ),
            const SizedBox(width: 8.0),
            SizedBox(
              width: 72.0,
              height: 30.0,
              child: _LabSpark([
                for (final g in hist[l]!.reversed) g.$1,
                -1,
              ], series, tc,
                  lo: l.lo,
                  hi: l.hi,
                  label:
                      const TextStyle(fontSize: 1.0, color: Color(0x00000000))),
            ),
            const SizedBox(width: 12.0),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: fv(b),
                    style: _num(16.0, color: tc, weight: FontWeight.w700)),
                if (unit.isNotEmpty)
                  TextSpan(
                      text: ' $unit',
                      style: _t(11.0, color: _ink3, weight: FontWeight.w500)),
              ])),
              swap(
                  'pill',
                  align: Alignment.centerRight,
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(
                        b == a
                            ? Icons.trending_flat_rounded
                            : (b > a
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded),
                        size: 14.0,
                        color: dc),
                    const SizedBox(width: 3.0),
                    Text(
                        '${dir == 1 ? 'แย่ลง' : dir == -1 ? 'ดีขึ้น' : 'คงที่'} '
                        '${fv(double.parse((b - a).abs().toStringAsFixed(2)))}',
                        style: _t(11.5, color: dc, weight: FontWeight.w600)),
                  ])),
            ]),
          ]),
        );
      }
      return Container(
        clipBehavior: Clip.antiAlias,
        // มือถือ: การ์ด surface ไม่มีขอบ ชุดเดียวกับกลุ่มผลด้านบน (ผู้ใช้ 2026-12-11 "insight ยังไม่เลิศ")
        decoration: _ptPhone
            ? BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(14.0),
              )
            : BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12.0, 10.0, 12.0, 0.0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  // ชื่อเดียวกับแถวผลด้านบน (ชื่อตาม HOSxP)
                  child: Text(l.at.item.isEmpty ? l.name : l.at.item,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(12.5, color: _ink2, weight: FontWeight.w600)),
                ),
                const SizedBox(width: 6.0),
                // badge แนวโน้ม: แย่ลง = ส้มเตือน · ดีขึ้น = เขียว · คงที่ = เทา
                swap(
                    'trend',
                    align: Alignment.centerRight,
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7.0, vertical: 1.0),
                      decoration: BoxDecoration(
                        color: (dir == 1
                                ? _labWarn
                                : dir == -1
                                    ? const Color(0xFF1E8E3E)
                                    : _ink2)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      child: Text(
                          dir == 1
                              ? 'แย่ลง'
                              : dir == -1
                                  ? 'ดีขึ้น'
                                  : 'คงที่',
                          style: _t(11.0,
                              color: dir == 1
                                  ? _labWarn
                                  : dir == -1
                                      ? const Color(0xFF1E8E3E)
                                      : _ink2,
                              weight: FontWeight.w600)),
                    )),
                const SizedBox(width: 4.0),
                swap(
                    'pill',
                    align: Alignment.centerRight,
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6.0, vertical: 1.0),
                      decoration: BoxDecoration(
                        color: pc.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(
                            b == a
                                ? Icons.trending_flat_rounded
                                : (b > a
                                    ? Icons.trending_up_rounded
                                    : Icons.trending_down_rounded),
                            size: 14.0,
                            color: pc),
                        const SizedBox(width: 3.0),
                        Text(fv(double.parse((b - a).abs().toStringAsFixed(2))),
                            style:
                                _num(11.0, color: pc, weight: FontWeight.w700)),
                      ]),
                    )),
              ]),
              const SizedBox(height: 2.0),
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: fv(b),
                    style: _num(22.0, color: tc, weight: FontWeight.w800)),
                if (unit.isNotEmpty)
                  TextSpan(
                      text: ' $unit',
                      style: _t(11.0, color: _ink3, weight: FontWeight.w500)),
              ])),
              // ค่าที่เทียบ + กราฟ: เปลี่ยนตามครั้งที่เลือก · ความสูงการ์ดยืดหดนุ่ม
              AnimatedSize(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeInOutCubic,
                // ชิดซ้าย (topCenter ทำให้ "จาก …" ที่แคบกว่าการ์ดไปอยู่กลาง)
                alignment: Alignment.topLeft,
                // กว้างเต็มการ์ดเสมอ: AnimatedSize ยืดหดแค่แนวตั้ง (ค่าด้านขวาไม่ถูกตัดระหว่างเปลี่ยน)
                child: SizedBox(
                    width: double.infinity,
                    child: swap(
                        'from',
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (picks.length == 1)
                                Text('จาก ${fv(a)}',
                                    style: _num(11.5,
                                        color: _ink3, weight: FontWeight.w500))
                              else
                                // เลือกหลายครั้ง: ค่าของแต่ละครั้ง ใหม่ → เก่า (ครั้งที่ไม่มีรายการนี้ = -)
                                // แถวแรก = ครั้งนี้ (จุดขวาสุดของกราฟ) จำนวนแถวจึงเท่าจำนวนจุด
                                ...[
                                Row(children: [
                                  Expanded(
                                    child: Text(
                                        'ครั้งนี้ ${_labThDate(o.date)}',
                                        style: _num(11.5,
                                            color: _ink2,
                                            weight: FontWeight.w600)),
                                  ),
                                  Text(fv(b),
                                      style: _num(11.5,
                                          color: tc, weight: FontWeight.w700)),
                                ]),
                                for (final i in picks)
                                  Row(children: [
                                    Expanded(
                                      child: Text(_labThDate(visits[i].date),
                                          style: _num(11.5,
                                              color: _ink3,
                                              weight: FontWeight.w500)),
                                    ),
                                    Text(
                                        [
                                              for (final g in hist[l]!)
                                                if (g.$1 == i) fv(g.$2)
                                            ].firstOrNull ??
                                            '-',
                                        style: _num(11.5,
                                            color: _ink2,
                                            weight: FontWeight.w600)),
                                  ]),
                              ],
                            ]))),
              ),
              const SizedBox(height: 4.0),
              // กราฟเปลี่ยนแบบต่อเนื่อง: เส้นเดิม morph ไปเส้นใหม่ (ไม่จางสลับ)
              SizedBox(
                height: 80.0,
                width: double.infinity,
                child: _LabSpark([
                  for (final g in hist[l]!.reversed) g.$1,
                  -1,
                ], series, tc,
                    lo: l.lo,
                    hi: l.hi,
                    label: _num(10.5, color: _ink2, weight: FontWeight.w600)),
              ),
            ]),
          ),
          // footer: ป้ายค่าปกติซ้าย ช่วงค่าขวา (ชุดเดียวกับ footer การ์ดผลด้านบน) ไม่มีพื้น
          Container(
            padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 8.0),
            child: Row(children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5.0, vertical: 1.0),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(4.0),
                  border: Border.all(color: _line),
                ),
                child: Text('ค่าปกติ',
                    style: _t(10.5, color: _ink3, weight: FontWeight.w600)),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text('${fv(l.lo)}-${fv(l.hi)}',
                    textAlign: TextAlign.end,
                    style: _num(12.0, color: _ink2, weight: FontWeight.w500)),
              ),
            ]),
          ),
        ]),
      );
    }

    // เทียบกับ: ชิปทุกครั้งที่เทียบได้ ใหม่ → เก่า ที่หัวการ์ดขวาบน (ล้น = เลื่อนแนวนอน)
    // chips: กว้าง = หัวการ์ดขวาบน (กว้างสุด 440) · แคบ = แถวเต็มใต้หัว
    Widget chips(bool narrow) => ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: narrow ? double.infinity : 440.0),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('เทียบกับ',
                  style: _t(13.5, color: _ink2, weight: FontWeight.w500)),
              for (final i in [o.visit, ...opts]) ...[
                const SizedBox(width: 8.0),
                chip(i),
              ],
            ]),
          ),
        );
    // ---- บทวิเคราะห์ (สรุปจากกฎในระบบ ไม่ใช่การวินิจฉัย: แพทย์ตัดสินเอง P8) ----
    String nm(ErLab l) => l.at.item.isEmpty ? l.name : l.at.item;
    String band(ErLab l) => l.value > l.hi
        ? 'สูงกว่าค่าปกติ'
        : (l.value < l.lo ? 'ต่ำกว่าค่าปกติ' : 'อยู่ในค่าปกติ');
    final abn = cur.where((l) => l.abnormal).length;
    final lead =
        StringBuffer('ผลครั้งนี้ผิดปกติ $abn จาก ${cur.length} รายการ ');
    if (items.isEmpty) {
      lead.write('ไม่มีรายการที่ตรงกับผลวันที่ $date ให้เทียบ');
    } else if (worse > 0 && better == 0) {
      lead.write('และแย่ลง $worse รายการเมื่อเทียบกับผลวันที่ $date');
    } else if (worse > 0) {
      lead.write(
          'แย่ลง $worse ดีขึ้น $better รายการ เมื่อเทียบกับผลวันที่ $date');
    } else if (better > 0) {
      lead.write('และดีขึ้น $better รายการเมื่อเทียบกับผลวันที่ $date');
    } else {
      lead.write('ค่าใกล้เคียงกับผลวันที่ $date');
    }
    // รายละเอียด: รายการที่แย่ลง/ดีขึ้น · เลือกหลายครั้ง = เล่าแนวโน้มตั้งแต่ครั้งเก่าสุดที่เลือก
    final detail = <String>[];
    // ที่ดีขึ้นหรือคงที่: ดีขึ้น = เข้าใกล้ค่าปกติ · คงที่ในค่าปกติ = ยืนยันว่ายังดี
    final good = <String>[];
    for (final (l, a, dir, series) in items) {
      final u = units[l] ?? '';
      if (dir == 0) {
        if (!l.abnormal) {
          good.add('${nm(l)} อยู่ในค่าปกติ (${fv(l.value)} $u) '
              'ใกล้เคียงกับผลวันที่ $date');
        } else {
          detail
              .add('${nm(l)} ยังผิดปกติเท่าเดิม ${fv(l.value)} $u ${band(l)}');
        }
        continue;
      }
      if (dir == -1) {
        good.add(l.abnormal
            ? '${nm(l)} ดีขึ้นจาก ${fv(a)} เป็น ${fv(l.value)} $u '
                'เข้าใกล้ค่าปกติแต่ยัง${band(l).replaceFirst('กว่าค่าปกติ', '')}อยู่'
            : '${nm(l)} ดีขึ้นจาก ${fv(a)} เป็น ${fv(l.value)} $u '
                'กลับมาอยู่ในค่าปกติ');
        continue;
      }
      final h = hist[l]!;
      final up = l.value > a;
      final steady = series.length > 2 &&
          [
            for (var k = 1; k < series.length; k++)
              up ? series[k] >= series[k - 1] : series[k] <= series[k - 1]
          ].every((x) => x);
      if (steady) {
        detail.add(
            '${nm(l)} ${up ? 'เพิ่มขึ้น' : 'ลดลง'}ต่อเนื่อง ${series.length} ครั้ง '
            'จาก ${fv(series.first)} (${_labThDate(visits[h.last.$1].date)}) '
            'เป็น ${fv(l.value)} $u ${band(l)}');
      } else {
        detail.add(
            '${nm(l)} ${up ? 'เพิ่ม' : 'ลด'}จาก ${fv(a)} เป็น ${fv(l.value)} $u '
            '${band(l)}');
      }
    }
    // ข้อแนะนำตามชนิดผล (knowledge.md ข้อ 70) เฉพาะรายการที่ผิดปกติ
    final tips = <String>[];
    void tip(String t) {
      if (!tips.contains(t)) tips.add(t);
    }

    for (final l in cur.where((l) => l.abnormal)) {
      final n = nm(l).toLowerCase();
      final hiV = l.value > l.hi;
      if (n.contains('wbc')) {
        tip(hiV
            ? 'WBC สูง: ประเมินการติดเชื้อร่วมกับไข้ ชีพจร และหาแหล่งติดเชื้อ'
            : 'WBC ต่ำ: ระวังภูมิคุ้มกันต่ำ ทบทวนยาที่กดไขกระดูก');
      } else if (n.contains('hemoglobin') ||
          n == 'hb' ||
          n.contains('hematocrit')) {
        if (!hiV) {
          tip('Hb ต่ำลง: ติดตามภาวะซีดและเลือดออก พิจารณาจองเลือดถ้ายังลดต่อ');
        }
      } else if (n.contains('plt')) {
        if (!hiV) {
          tip('เกล็ดเลือดต่ำ: ระวังเลือดออก ทบทวนยาต้านเกล็ดเลือดและยาละลายลิ่มเลือด');
        }
      } else if (n.contains('creatinine') || n.contains('egfr')) {
        tip('การทำงานของไตลดลง: ทบทวนขนาดยาที่ขับทางไต เลี่ยงยาที่เป็นพิษต่อไต');
      } else if (n.contains('sodium')) {
        tip(hiV
            ? 'Na สูง: ประเมินภาวะขาดน้ำ'
            : 'Na ต่ำ: ประเมินสารน้ำและอาการทางระบบประสาท');
      } else if (n.contains('potassium')) {
        tip(hiV
            ? 'K สูง: ตรวจ EKG และติดตามระดับ K ใกล้ชิด'
            : 'K ต่ำ: ติดตาม EKG และพิจารณาเสริม K');
      } else if (n.contains('lactate')) {
        tip('Lactate สูง: ประเมินการไหลเวียนเลือดและภาวะ sepsis');
      }
    }
    final watch = [
      for (final x in items)
        if (x.$3 == 1 || x.$1.abnormal) nm(x.$1)
    ];
    if (watch.isNotEmpty)
      tip('ตรวจซ้ำ ${watch.join(', ')} เพื่อดูแนวโน้มต่อเนื่อง');

    const aiGrad = [Color(0xFF4285F4), Color(0xFF9B72CB), Color(0xFFD96570)];
    // บทวิเคราะห์แบบรายการสั้น: ประโยคนำ แล้วบรรทัดละประเด็น ไม่มีกล่อง/ขอบไล่สี
    // นำบรรทัด: ที่ต้องระวัง = เหรียญเตือน · ดีขึ้น/คงที่ = เหรียญติ๊ก · ข้อแนะนำ = ✦ ไล่สี AI
    Widget item(Widget lead, String t) => Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                width: 20.0,
                height: 22.0,
                child: Center(
                    child: SizedBox.square(dimension: 20.0, child: lead))),
            const SizedBox(width: 10.0),
            Expanded(
              child: Text(t,
                  style: _t(14.0,
                      color: _ink2, weight: FontWeight.w500, height: 1.55)),
            ),
          ]),
        );
    final spark = ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: aiGrad)
          .createShader(r),
      child: const Icon(Icons.auto_awesome_rounded, size: 18.0),
    );
    // กดชิปแล้ว render ใหม่เฉพาะบรรทัดที่ข้อความเปลี่ยน · บรรทัดเดิมนิ่ง (key = ข้อความ)
    // บรรทัดเพิ่ม/หาย = ความสูงยืดหดนุ่ม
    final analysis = AnimatedSize(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
      alignment: Alignment.topCenter,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        swap(
            lead.toString(),
            bySig: false,
            Text(lead.toString(),
                style: _ptPhone
                    ? _t(15.0,
                        color: _inkTitle, weight: FontWeight.w600, height: 1.5)
                    : _t(16.0,
                        color: _ink, weight: FontWeight.w500, height: 1.55))),
        for (final t in detail)
          KeyedSubtree(
              key: ValueKey('d|$t'),
              child: item(const FittedBox(child: _SoStatusCoin.abnormal()), t)),
        for (final t in good)
          KeyedSubtree(
              key: ValueKey('g|$t'),
              child: item(const FittedBox(child: _SoStatusCoin.done()), t)),
      ]),
    );
    // คำแนะนำจาก AI: การ์ดเดียวล่างสุดของ section (ภาษาการ์ดขอ AI ใน design-rules:
    // พื้นไล่ฟ้าอ่อน → ม่วงอ่อน แนวทแยง ไม่มีขอบ) · หัว ✦ + รายการ + คำกำกับ
    final advice = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEEF3FE), Color(0xFFF7F4FD)],
        ),
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: AnimatedSize(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              spark,
              const SizedBox(width: 8.0),
              Text('คำแนะนำจาก AI',
                  style: _t(15.0, color: _inkTitle, weight: FontWeight.w600)),
            ]),
            const SizedBox(height: 4.0),
            for (final t in tips)
              Padding(
                key: ValueKey('t|$t'),
                padding: const EdgeInsets.only(top: 6.0),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(4.0, 9.0, 12.0, 0.0),
                        child: SizedBox.square(
                          dimension: 5.0,
                          child: DecoratedBox(
                              decoration: BoxDecoration(
                                  color: Color(0xFF9B72CB),
                                  shape: BoxShape.circle)),
                        ),
                      ),
                      Expanded(
                        child: Text(t,
                            style: _t(14.0,
                                color: _ink2,
                                weight: FontWeight.w500,
                                height: 1.55)),
                      ),
                    ]),
              ),
            const SizedBox(height: 10.0),
            Text('สรุปจากผลตรวจในระบบ ใช้ประกอบการตัดสินใจของแพทย์',
                style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
          ])),
    );

    // responsive: แผงแคบ (< 600) = ชิปลงมาเป็นแถวใต้หัว · ไทล์ใบละอย่างน้อย 260 (ไม่พอ = ใบเดียวต่อแถว)
    return LayoutBuilder(builder: (_, outer) {
      final narrow = outer.maxWidth < 600.0;
      return card('Insight', trail: narrow ? null : chips(false), [
        if (narrow) ...[
          chips(true),
          const SizedBox(height: 12.0),
        ],
        // มือถือ: บทสรุป + รายการค่าที่เปลี่ยน อยู่ในการ์ด surface
        _ptPhone
            ? Container(
                padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 12.0),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(14.0),
                ),
                child: analysis,
              )
            : analysis,
        if (items.isNotEmpty) ...[
          const SizedBox(height: 10.0),
          // ไทล์เท่ากันทุกใบ แถวละ 2 เมื่อกว้างพอ
          LayoutBuilder(builder: (_, bc) {
            const gap = 8.0;
            final n = bc.maxWidth >= 2 * 260.0 + gap ? 2 : 1;
            final w = (bc.maxWidth - gap * (n - 1)) / n;
            return Wrap(spacing: gap, runSpacing: gap, children: [
              // key ตามรายการ: เรียงใหม่ (แย่ลงขึ้นก่อน) แล้วกราฟยังผูกกับ lab ตัวเดิม ไม่ morph ข้ามตัว
              for (final x in items)
                SizedBox(
                    key: ValueKey(
                        '${x.$1.at.sheet}|${x.$1.at.item}|${x.$1.name}'),
                    width: w,
                    child: tile(x)),
            ]);
          }),
        ],
        if (tips.isNotEmpty) ...[
          const SizedBox(height: 12.0),
          advice,
        ],
      ]);
    });
  }

  /// badge สถานะผลของใบ (เทา): ยืนยันผลแล้ว / รายงานผลเอง / ยังไม่รายงานผล + ⌄
  /// แตะ = popover timeline ใต้ badge (สั่ง → รับสิ่งส่งตรวจ → รายงานผล → ยืนยันผล)
  Widget _labStatusBadge(_LabOrder o) {
    final self = o.sheet == erSheetSelf;
    final label = o.pending
        ? 'ยังไม่รายงานผล'
        : self
            ? 'รายงานผลเอง'
            : 'ยืนยันผลแล้ว';
    final rep = o.recv + o.report;
    return Builder(
      builder: (bctx) => Material(
        color: Colors.transparent, // ไม่มีพื้น (เหรียญ + คำ) แตะ = timeline
        borderRadius: BorderRadius.circular(100.0),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            // bottom sheet ติดขอบล่าง กว้างสุด 560 (ชุดเดียวกับตัวดู PDF)
            showModalBottomSheet<void>(
              context: bctx,
              useRootNavigator: true,
              backgroundColor: _panel,
              constraints: const BoxConstraints(maxWidth: 560.0),
              shape: const RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(20.0))),
              builder: (sctx) => SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24.0, 12.0, 16.0, 20.0),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(
                            child: Text('ลำดับการตรวจ',
                                style: _t(17.0,
                                    color: _inkTitle, weight: FontWeight.w700)),
                          ),
                          IconButton(
                            tooltip: 'ปิด',
                            onPressed: () => Navigator.pop(sctx),
                            icon: const Icon(Icons.close_rounded,
                                size: 22.0, color: _ink2),
                          ),
                        ]),
                        const SizedBox(height: 8.0),
                        // แถบสถานะชุดเดียวกับใบสั่ง Lab ในหน้าคำสั่งแพทย์ (_soLabTrack)
                        _soLabTrack(
                          const ['ส่งคำสั่ง', 'รับคำสั่ง', 'รายงานผล'],
                          o.pending ? 0 : 2,
                          [
                            o.time,
                            o.pending ? null : _labHm(o.time, o.recv),
                            o.pending ? null : _labHm(o.time, rep),
                          ],
                        ),
                        const SizedBox(height: 8.0),
                      ]),
                ),
              ),
            );
          },
          child: Container(
            height: 32.0,
            padding: const EdgeInsets.fromLTRB(6.0, 0.0, 6.0, 0.0),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              // เหรียญสถานะ 2.5D (ยืนยันแล้ว = ✓ · รอผล = นาฬิกาทราย)
              SizedBox.square(
                dimension: 20.0,
                child: FittedBox(
                    child: o.pending
                        ? const _SoStatusCoin.lab()
                        : const _SoStatusCoin.done()),
              ),
              const SizedBox(width: 6.0),
              Text(label,
                  style: _t(13.0, color: _ink, weight: FontWeight.w600)),
            ]),
          ),
        ),
      ),
    );
  }

  /// หัวการ์ดใบผล (ทั้งสองโหมด): ชื่อรายการตรวจของใบ ชิดซ้าย
  /// sub = เวลารายงานผล + นานเท่าไรหลังสั่ง (ยังไม่รายงาน = รอผล)
  Widget _labCardTitle(_LabOrder o) {
    // มือถือ: ชื่อรายการอยู่ในแถบบนแล้ว · เวลารายงานอยู่ในรายละเอียดใบสั่ง
    if (_ptPhone) return const SizedBox.shrink();
    final rep = o.recv + o.report;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_labItems(o),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
      const SizedBox(height: 2.0),
      Text(
          o.pending
              ? 'รอผล สั่งเมื่อ ${_labThDate(o.date)} ${_clock(o.time)}'
              : 'รายงานผล ${_labThDate(o.date)} ${_clock(_labHm(o.time, rep))} '
                  '(${rep >= 60 ? '${rep ~/ 60} ชม. ' : ''}${rep % 60} นาทีหลังสั่ง)',
          style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
    ]);
  }

  /// ชื่อใบตามรายการตรวจ: Profile (ถ้ามี) ไม่งั้นชื่อรายการ คั่นด้วย ,
  String _labItems(_LabOrder o) => [
        for (final (prof, rows) in o.groups)
          if (prof.isNotEmpty)
            prof
          else
            for (final r in rows) r.$1.at.item
      ].join(', ');

  /// แผนกที่สั่ง (คอลัมน์แผนกในหน้าประวัติการสั่ง Lab ของ HOSxP): จากที่ตรวจของครั้งที่มา
  /// ครั้งนี้ = ห้องฉุกเฉิน · ครั้งก่อน = OPD/คลินิกที่มา
  String _labDept(_LabOrder o) {
    final p = o.place.replaceAll('วันนี้', '').trim();
    return p == 'ER' ? 'ห้องฉุกเฉิน (ER)' : p;
  }

  int _labAbn(_LabOrder o) => o.sheet == erSheetSelf
      ? 0
      : o.groups.fold(0, (a, g) => a + g.$2.where((r) => r.$1.abnormal).length);

  String _labHm(String hm, int addMin) {
    final p = hm.split(':');
    if (p.length != 2) return hm;
    final t =
        (int.tryParse(p[0]) ?? 0) * 60 + (int.tryParse(p[1]) ?? 0) + addMin;
    return '${(t ~/ 60 % 24).toString().padLeft(2, '0')}:${(t % 60).toString().padLeft(2, '0')}';
  }

  /// รายการใบสั่ง Lab (หน้าแรกของแท็บ Lab): แถวละใบ แตะเพื่อดูผลของใบนั้น
  /// [onOpen] = ทำเพิ่มเมื่อแตะใบ (การ์ดในภาพรวม: สลับไปแท็บ Lab ก่อนเปิดหน้าผล)
  Widget _labOrderList(List<_LabOrder> orders,
      {VoidCallback? onOpen, bool byline = true, Widget? pick}) {
    final hn = _case.hn;
    // ลำดับในแต่ละครั้งที่มา: ผิดปกติก่อน แล้วรอผล แล้วปกติ (เห็นเรื่องที่ต้องดูก่อน)
    int rank(_LabOrder o) => o.pending
        ? 1
        : _labAbn(o) > 0
            ? 0
            : 2;
    final visits = <int, List<_LabOrder>>{};
    for (final o in orders) {
      (visits[o.visit] ??= []).add(o);
    }

    // การ์ดใบสั่ง (Figma 934:2670 แบบย่อ): ชื่อรายการ + แบบฟอร์ม เวลา · สถานะชิดขวา
    // สถานะเป็นเหรียญ 2.5D ทุกใบ: ผิดปกติ = สามเหลี่ยมส้ม ! · รอผล = นาฬิกาทราย · ผลออก = ใบผล
    // แถวใบสั่งในการ์ดซ้อนเดียว (ไม่ใช่การ์ดเทาแยกทุกใบ) · เส้นคั่นเฉพาะระหว่างแถว
    // ปกติไม่มีป้ายสถานะ (เหรียญบอกแล้ว) · ป้ายเหลือแค่ผิดปกติ/รอผล
    Widget card(_LabOrder o, int i, bool first) {
      final abn = _labAbn(o);
      final bad = !o.pending && abn > 0;
      final items = _labItems(o);
      return Material(
        color: Colors.transparent,
        clipBehavior: Clip.hardEdge,
        shape: first
            ? const RoundedRectangleBorder()
            : const Border(top: BorderSide(color: _line)),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onOpen?.call();
            _labOpen.value = '$hn|${o.no}';
          },
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                _ptPhone ? 0.0 : 12.0,
                _ptPhone ? 10.0 : 12.0,
                _ptPhone ? 0.0 : 8.0,
                _ptPhone ? 10.0 : 12.0),
            child: Row(children: [
              SizedBox(
                width: 40.0,
                height: 40.0,
                child: Stack(clipBehavior: Clip.none, children: [
                  Center(
                    // เหรียญเด้งเข้าหลังการ์ดขึ้นมาแล้ว
                    child: _CoinPop(
                      index: i,
                      child: bad
                          ? const _SoStatusCoin.abnormal()
                          : o.pending
                              ? const _SoStatusCoin.lab()
                              : o.sheet == erSheetSelf
                                  ? const _SoStatusCoin.done()
                                  : const _SoStatusCoin.result(),
                    ),
                  ),
                  // จำนวนผลผิดปกติ: ป้ายมุมขวาล่างของเหรียญ สีส้มเดียวกับสามเหลี่ยม
                  // (_PeBadge25D kind 1 หน้าเหรียญ 0xFFF29900) ขอบขาวแยกจากเหรียญ
                  if (bad)
                    Positioned(
                      right: -4.0,
                      bottom: -2.0,
                      child: Container(
                        constraints: const BoxConstraints(
                            minWidth: 20.0, minHeight: 20.0),
                        padding: const EdgeInsets.symmetric(horizontal: 5.0),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF29900),
                          borderRadius: BorderRadius.circular(100.0),
                          border: Border.all(color: _panel, width: 2.0),
                        ),
                        child: Text('$abn',
                            style: _num(11.0,
                                color: Colors.white, weight: FontWeight.w700)),
                      ),
                    ),
                ]),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // มือถือ: ป้ายสถานะอยู่บนชื่อรายการ (ผู้ใช้ 2026-12-11 "badge สถานะ เอาไว้บน title")
                      if (_ptPhone && (o.pending || bad)) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8.0, vertical: 1.0),
                          decoration: BoxDecoration(
                            color: bad
                                ? _labWarn.withValues(alpha: 0.12)
                                : _panelSoft,
                            borderRadius: BorderRadius.circular(100.0),
                          ),
                          child: Text(o.pending ? 'รอผล' : 'ผิดปกติ $abn',
                              style: _t(12.0,
                                  color: bad ? _labWarn : _ink2,
                                  weight: FontWeight.w600)),
                        ),
                        const SizedBox(height: 4.0),
                      ],
                      Text(items,
                          maxLines: _ptPhone ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              _t(15.0, color: _ink, weight: FontWeight.w600)),
                      const SizedBox(height: 2.0),
                      if (_ptPhone) ...[
                        // กระชับ 2 บรรทัด (ผู้ใช้ 2026-12-11 "จัดเรียงกินพื้นที่มาก"): แผนกแล็บ เวลา + ชิปสถานะแถวเดียว
                        // ห้องตรวจแสดงเฉพาะที่ไม่ใช่ห้องฉุกเฉิน (ส่วนใหญ่ซ้ำกันทุกแถว)
                        const SizedBox(height: 2.0),
                        Row(children: [
                          Flexible(
                            child: Text(
                                [
                                  o.sheet.replaceFirst(
                                      RegExp(r'^ใบสั่ง\s*LAB\s*'), ''),
                                  _clock(o.time),
                                  if (!_labDept(o).contains('ER') &&
                                      !_labDept(o).contains('ฉุกเฉิน'))
                                    _labDept(o),
                                ].join('  '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _t(13.0,
                                    color: _ink3, weight: FontWeight.w500)),
                          ),
                        ]),
                      ] else
                        Text(
                            '${o.sheet.replaceFirst(RegExp(r'^ใบสั่ง\s*LAB\s*'), '')} • ${_clock(o.time)} • ${_labDept(o)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(13.0,
                                color: _ink3, weight: FontWeight.w500)),
                    ]),
              ),
              if (!_ptPhone && (o.pending || bad)) ...[
                const SizedBox(width: 12.0),
                Text(o.pending ? 'รอผล' : 'ผิดปกติ $abn',
                    style: _t(13.0,
                        color: bad ? _labWarn : _ink3,
                        weight: FontWeight.w600)),
              ],
              const SizedBox(width: 4.0),
              const Icon(Icons.chevron_right_rounded, size: 20.0, color: _ink3),
            ]),
          ),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (vi, xs) in visits.values.indexed) ...[
        // หัวช่วงครั้งที่มา: ที่ตรวจ วันที่ · ผู้สั่ง (ถ้าทุกใบคนเดียวกัน ไม่ต้องซ้ำในการ์ด)
        Padding(
          padding: EdgeInsets.fromLTRB(4.0, vi == 0 ? 2.0 : 18.0, 4.0, 8.0),
          // มือถือ: วันที่กับผู้สั่งซ้อนสองบรรทัด (ไม่เบียดกันจนตัด)
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
                child: Flex(
                    direction: _ptPhone ? Axis.vertical : Axis.horizontal,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: _ptPhone
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.end,
                    children: [
                  Flexible(
                    // แนวตั้ง (มือถือ) ความสูงไม่จำกัด = ห้ามมี flex
                    flex: _ptPhone ? 0 : 1,
                    fit: _ptPhone ? FlexFit.loose : FlexFit.tight,
                    // หัวช่วง = วันที่ตรวจ (แผนกอยู่ในแต่ละใบแล้ว)
                    child: Text(
                        xs.first.visit == 0
                            ? 'ผลตรวจครั้งนี้ ${_labThDate(xs.first.date)}'
                            : 'ผลตรวจวันที่ ${_labThDate(xs.first.date)}',
                        style: _t(13.5, color: _ink2, weight: FontWeight.w700)),
                  ),
                  if (byline && {for (final o in xs) o.by}.length == 1)
                    Text('สั่งโดย ${xs.first.by}',
                        style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
                ])),
            // มือถือ: ปุ่มเลือกวันชิดขวาของหัวครั้งแรก (ผู้ใช้ 2026-12-11 "เอาไว้ขวาสิ")
            if (pick != null && vi == 0) ...[
              const SizedBox(width: 8.0),
              pick,
            ],
          ]),
        ),
        // มือถือ: พื้นหน้า EFF4F8 = รายการอยู่ในการ์ดขาว (ผู้ใช้ 2026-12-15 "FFFFFF as surface") · เส้นคั่นระหว่างแถว
        Container(
          clipBehavior: Clip.antiAlias,
          padding: _ptPhone
              ? const EdgeInsets.symmetric(horizontal: 12.0)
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
            for (final (i, o) in ([...xs]
                  ..sort((a, b) => rank(a).compareTo(rank(b))))
                .indexed)
              _Appear(index: i, child: card(o, i, i == 0)),
          ]),
        ),
      ],
    ]);
  }

  /// หน้าผลของใบสั่ง 1 ใบ: หัวใบ (สั่ง รับ รายงาน สิ่งส่งตรวจ) → รายการที่สั่ง (ITEM/PROFILE)
  /// → ผลการตรวจจัดตาม Profile + เทียบผลครั้งก่อน
  /// การ์ดแบบหน้าข้อมูล: ขาว ขอบบาง หัวการ์ด 16 ตัวหนา (ใช้ทั้งโหมดผลตรวจและกราฟเทียบ)
  Widget _labCard(String title, List<Widget> body, {Widget? trail}) => _ptPhone
      // มือถือ: การ์ดขาวบนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15) ไม่มีเส้นขอบ
      // ระยะระหว่างการ์ด = ของหน้าผู้เรียก (12) ไม่ใส่ margin ซ้ำ (ผู้ใช้ "gap y")
      ? Container(
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 12.0),
          decoration: BoxDecoration(
              color: _panel, borderRadius: BorderRadius.circular(16.0)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Text(title,
                    style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
              ),
              if (trail != null) trail,
            ]),
            const SizedBox(height: 10.0),
            ...body,
          ]),
        )
      : Container(
          padding: const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 16.0),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Text(title,
                    style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
              ),
              if (trail != null) trail,
            ]),
            const SizedBox(height: 10.0),
            ...body,
          ]),
        );

  Widget _labOrderDetail(_LabOrder o) {
    final self = o.sheet == erSheetSelf;
    final rows = [for (final g in o.groups) ...g.$2];
    // แถวสุดท้ายของแต่ละกลุ่ม (มือถือ: ไม่มีเส้นคั่นล่างในการ์ด surface)
    final lastOfGroup = {
      for (final g in o.groups)
        if (g.$2.isNotEmpty) g.$2.last.$1
    };
    final rep = o.recv + o.report;
    final specs = {
      for (final (prof, rs) in o.groups)
        erLabSpecimen(o.sheet, prof.isNotEmpty ? prof : rs.first.$1.at.item)
    };
    Widget card(String title, List<Widget> body, {Widget? trail}) =>
        _labCard(title, body, trail: trail);

    // แถวผล: ชื่อ + ค่าปกติ (+ หมายเหตุ) ซ้าย · ผล (ผิดปกติแดง !) + เทียบครั้งก่อน ขวา

    String fv(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : '$v';
    // appear: การ์ดผลไล่ลำดับตามที่แสดง (_Appear จาง + ลอยขึ้น) · เหรียญโผล่หมุนแบบหน้าคำสั่งแพทย์ (_CoinPop)
    final seq = <ErLab, int>{for (final (i, x) in rows.indexed) x.$1: i};
    Widget resultRow(ErLab l, ErLabRef? r) {
      final bad = !self && !o.pending && l.abnormal;
      final n = seq[l] ?? 0;
      // หน่วย: ผลข้อความมีหน่วยได้ (2-3 cell/HPF แบบหน้าผล Microscopy ของ HOSxP)
      final unit = (r?.unit.isNotEmpty ?? false)
          ? r!.unit
          : l.isNumeric
              ? _FeaturesPatientAiSummaryPart._labUnit(l.name)
              : '';
      // ค่าปกติ: ตัวเลข = ช่วง lo-hi · ข้อความ = ค่าปกติที่เป็นข้อความ (Yellow, Not found, Adequate)
      // ไม่มีค่าปกติ = ไม่มี footer (HOSxP เว้นว่าง)
      final ref = o.pending
          ? ''
          : l.isNumeric
              ? '${fv(l.lo)}-${fv(l.hi)}'
              : (r?.normal ?? '');
      // การ์ดซ้อนเล็ก (ขาว ขอบ 0.5) แถวละ 2 ใบ: บน = เหรียญ ชื่อ ผล · ล่าง = footer ค่าปกติ
      // มือถือ (mobile principle ผู้ใช้ 2026-12-11): แถวเรียบบนพื้นขาว ไม่ซ้อนการ์ด · เส้นคั่นล่าง
      // เหรียญ · ชื่อ (+ ค่าปกติบรรทัดล่าง) · ผล + หน่วยชิดขวา · ผลแบบภาพ/PDF ยังใช้ไทล์เดิม
      if (_ptPhone && l.type != ErLabType.pdf && l.type != ErLabType.image) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 10.0),
          decoration: BoxDecoration(
              border: lastOfGroup.contains(l)
                  ? null
                  : const Border(bottom: BorderSide(color: _line))),
          child: Row(children: [
            SizedBox.square(
              dimension: 24.0,
              child: FittedBox(
                child: _CoinPop(
                  index: n,
                  child: o.pending
                      ? const _SoStatusCoin.lab()
                      : bad
                          ? const _SoStatusCoin.abnormal()
                          : const _SoStatusCoin.done(),
                ),
              ),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.at.item.isEmpty ? l.name : l.at.item,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _t(14.5, color: _ink, weight: FontWeight.w600)),
                    if (ref.isNotEmpty)
                      Text('ค่าปกติ $ref',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              _t(12.5, color: _ink3, weight: FontWeight.w500)),
                  ]),
            ),
            const SizedBox(width: 12.0),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150.0),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: l.resultText,
                      style: _num(16.0,
                          color: bad
                              ? _labWarn
                              : o.pending
                                  ? _ink3
                                  : _inkTitle,
                          weight: FontWeight.w700)),
                  if (unit.isNotEmpty && !o.pending)
                    TextSpan(
                        text: ' $unit',
                        style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
                ]),
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ]),
        );
      }
      final tile = Container(
        clipBehavior: Clip.antiAlias,
        // ผิดปกติ = ไล่สีส้มเตือนจางจากขอบบน (สีเดียวกับเหรียญสามเหลี่ยม 0xFFF29900) จนขาว
        decoration: BoxDecoration(
          color: _panel,
          gradient: bad
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x0FF29900), Color(0x00F29900)],
                  stops: [0.0, 0.6])
              : null,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10.0, 8.0, 12.0, 8.0),
            child: Row(children: [
              // เหรียญสถานะ 2.5D หน้าสุด (ผิดปกติ = สามเหลี่ยมเตือน · ปกติ = ✓ · รอผล = นาฬิกาทราย)
              SizedBox.square(
                dimension: 28.0,
                child: FittedBox(
                  child: _CoinPop(
                    index: n,
                    child: o.pending
                        ? const _SoStatusCoin.lab()
                        : bad
                            ? const _SoStatusCoin.abnormal()
                            : const _SoStatusCoin.done(),
                  ),
                ),
              ),
              const SizedBox(width: 10.0),
              // ชื่อ/ผลยาวเกินช่อง = เลื่อนข้อความเอง (_Marquee) ไม่ขยายการ์ดเต็มแถว
              // สูงตายตัว: แถวห่อ IntrinsicHeight แต่ _Marquee (LayoutBuilder) ตอบขนาด intrinsic ไม่ได้
              Expanded(
                child: SizedBox(
                  height: 22.0,
                  child: _Marquee(l.at.item.isEmpty ? l.name : l.at.item,
                      style: _t(14.0, color: _ink, weight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 8.0),
              // ค่าผล + หน่วยเล็กต่อท้าย · ผลข้อความยาว = เลื่อนเอง
              if (!l.isNumeric && !o.pending)
                Flexible(
                  child: SizedBox(
                      height: 22.0,
                      child: _Marquee(
                          unit.isEmpty ? l.resultText : '${l.resultText} $unit',
                          style: _num(15.0,
                              color: bad ? _labWarn : _inkTitle,
                              weight: FontWeight.w700))),
                )
              else
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: l.resultText,
                      style: _num(15.0,
                          color: bad
                              ? _labWarn
                              : o.pending
                                  ? _ink3
                                  : _inkTitle,
                          weight: FontWeight.w700)),
                  if (unit.isNotEmpty && !o.pending)
                    TextSpan(
                        text: ' $unit',
                        style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
                ])),
            ]),
          ),
          // footer ซ้อนในการ์ด: ป้ายค่าปกติเล็กซ้าย · ช่วงค่าปกติขวา (ไม่มีพื้น)
          if (ref.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(10.0, 5.0, 12.0, 5.0),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 5.0, vertical: 1.0),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(4.0),
                    border: Border.all(color: _line),
                  ),
                  child: Text('ค่าปกติ',
                      style: _t(10.5, color: _ink3, weight: FontWeight.w600)),
                ),
                const SizedBox(width: 8.0),
                // เต็มความกว้าง footer: ป้ายชิดซ้าย · ค่าชิดขวา
                Expanded(
                  child: Text(ref,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: _num(12.0, color: _ink2, weight: FontWeight.w500)),
                ),
              ]),
            ),
          // ผลเป็น PDF: footer แบบเดียวกับผลชนิดรูป · ป้าย "PDF" ซ้าย ภาพย่อหน้าแรกขวา
          if (l.type == ErLabType.pdf && l.image.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10.0, 0.0, 12.0, 6.0),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 5.0, vertical: 1.0),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(4.0),
                    border: Border.all(color: _line),
                  ),
                  child: Text('PDF',
                      style: _t(10.5, color: _ink3, weight: FontWeight.w600)),
                ),
                const Spacer(),
                // ขอบวาดทับภาพ (foreground) ภาพไม่ล้นขอบมุมโค้ง
                ClipRRect(
                  borderRadius: BorderRadius.circular(6.0),
                  child: Container(
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6.0),
                      border: Border.all(color: const Color(0xFFDADCE0)),
                    ),
                    child: ErPdfThumb(asset: l.image),
                  ),
                ),
              ]),
            ),
          // ผลเป็นรูป (PBS): footer แบบเดียวกับค่าปกติ · ป้าย "ภาพผล" ซ้าย ภาพย่อขวา
          // แตะภาพ = เต็มจอ (ตัวดูภาพเดียวกับ X-ray)
          if (l.type == ErLabType.image && l.image.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10.0, 0.0, 12.0, 6.0),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 5.0, vertical: 1.0),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(4.0),
                    border: Border.all(color: _line),
                  ),
                  child: Text('ภาพผล',
                      style: _t(10.5, color: _ink3, weight: FontWeight.w600)),
                ),
                const Spacer(),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6.0),
                  child: Image.asset(l.image,
                      width: 36.0, height: 22.0, fit: BoxFit.cover),
                ),
              ]),
            ),
        ]),
      );
      // ผลเป็นรูป / PDF: แตะทั้งการ์ด = เปิดเต็มจอ (รูป = ตัวดูภาพเดียวกับ X-ray)
      if (l.type != ErLabType.image && l.type != ErLabType.pdf ||
          l.image.isEmpty) {
        return _Appear(index: n, child: tile);
      }
      return _Appear(
          index: n,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12.0),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => l.type == ErLabType.pdf
                  ? _labPdfView(l.at.item.isEmpty ? l.name : l.at.item, l.image)
                  : _xrayView([
                      ErImage(l.at.item.isEmpty ? l.name : l.at.item, l.text,
                          l.image)
                    ], 0),
              child: tile,
            ),
          ));
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // บนสุด = ผลตรวจ: หัวการ์ดบอกสรุป (เหรียญ + ผิดปกติกี่รายการ) แล้วการ์ดผลตามกลุ่ม Profile
      // มือถือ: ไม่ครอบการ์ด เนื้อหาบนพื้นขาวตรง ๆ (mobile principle ผู้ใช้ 2026-12-11)
      Container(
        padding: _ptPhone
            ? const EdgeInsets.fromLTRB(4.0, 4.0, 4.0, 0.0)
            : const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 16.0),
        decoration: _ptPhone
            ? null
            : BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // บนสุดของการ์ด = ชื่อรายการตรวจ แล้วปุ่มสลับเต็มความกว้าง (ตำแหน่งเดียวกับหน้ากราฟเทียบ)
          _labCardTitle(o),
          // มือถือ: หัวข้อ "ผลตรวจ" รวมกลุ่มผลทั้งหมด (ขนาดเดียวกับหัว Insight/รายละเอียดใบสั่ง)
          if (_ptPhone)
            Padding(
              key: _labSecKey('r|${o.no}'),
              padding: const EdgeInsets.only(bottom: 10.0),
              child: Row(children: [
                Expanded(
                  child: Text('ผลตรวจ',
                      style:
                          _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
                ),
              ]),
            ),
          // มือถือ: ปุ่มสลับย้ายไปแถบแท็บบนแล้ว = ไม่เว้นช่องไว้ (ผู้ใช้ 2026-12-11 "ยังห่างอยู่")
          if (!_ptPhone &&
              !o.pending &&
              !self &&
              _labTrendable(o).isNotEmpty) ...[
            const SizedBox(height: 12.0),
            _labModeToggle(false),
          ],
          for (final (prof, rs) in o.groups) ...[
            // หัวกลุ่มเป็นแถว Profile | ชื่อ (_soKv ชุดเดียวกับรายละเอียดใบสั่ง)
            Padding(
              key: _ptPhone ? _labSecKey('g|${o.no}|$prof') : null,
              // มือถือ กลุ่มแรก: ชิดใต้แถบแท็บ (ListView เว้นบน 12 แล้ว ผู้ใช้ 2026-12-11 "gap y")
              padding: EdgeInsets.only(
                  top:
                      _ptPhone && identical(rs, o.groups.first.$2) ? 0.0 : 14.0,
                  bottom: 8.0),
              // มือถือ: หัวกลุ่มเป็นชื่อกลุ่มอย่างเดียว ชิดซ้าย (ไม่มีคำว่า Profile ผู้ใช้ 2026-12-11)
              child: _ptPhone
                  ? Text(prof.isEmpty ? 'รายการเดี่ยว' : prof,
                      style: _t(14.0, color: _ink2, weight: FontWeight.w600))
                  : _soKv('Profile', prof.isEmpty ? 'รายการเดี่ยว' : prof),
            ),
            // แถวรายการในการ์ดซ้อน (แบบรายการใบสั่ง): ชื่อ + ค่าปกติ ซ้าย · ผล + ป้าย H/L ขวา
            // แถวละ 2 ใบเสมอ · ผลยาวไม่กินเต็มแถว: ข้อความเลื่อนเองในช่อง (_Marquee)
            // · แผงแคบกว่า 2 × 240 = ใบเดียวต่อแถว
            // มือถือ: กลุ่มผลอยู่ในการ์ด surface (ฟ้าเทาอ่อน ไม่มีขอบ ผู้ใช้ 2026-12-11 "add surface card")
            _ptPhone
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                    child: LayoutBuilder(builder: (context, box) {
                      const gap = 8.0;
                      final two = box.maxWidth >= 2 * 240.0 + gap;
                      final rows = <List<(ErLab, ErLabRef?)>>[];
                      final half = <(ErLab, ErLabRef?)>[];
                      for (final x in rs) {
                        if (!two) {
                          rows.add([x]);
                        } else {
                          half.add(x);
                          if (half.length == 2) {
                            rows.add([...half]);
                            half.clear();
                          }
                        }
                      }
                      // ใบครึ่งแถวที่เหลือ: วางคู่ช่องว่าง (ไม่ยืดเต็มแถว)
                      if (half.isNotEmpty)
                        rows.add([...half, (half.first.$1, null)]);
                      return Column(children: [
                        for (final (i, row) in rows.indexed)
                          Padding(
                            padding: EdgeInsets.only(top: i == 0 ? 0.0 : gap),
                            child: IntrinsicHeight(
                              child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (final (k, x) in row.indexed) ...[
                                      if (k > 0) const SizedBox(width: gap),
                                      Expanded(
                                        child: row.length == 2 &&
                                                k == 1 &&
                                                identical(x.$1, row.first.$1) &&
                                                x.$2 == null
                                            ? const SizedBox.shrink()
                                            : resultRow(x.$1, x.$2),
                                      ),
                                    ],
                                  ]),
                            ),
                          ),
                      ]);
                    }),
                  )
                : LayoutBuilder(builder: (context, box) {
                    const gap = 8.0;
                    final two = box.maxWidth >= 2 * 240.0 + gap;
                    final rows = <List<(ErLab, ErLabRef?)>>[];
                    final half = <(ErLab, ErLabRef?)>[];
                    for (final x in rs) {
                      if (!two) {
                        rows.add([x]);
                      } else {
                        half.add(x);
                        if (half.length == 2) {
                          rows.add([...half]);
                          half.clear();
                        }
                      }
                    }
                    // ใบครึ่งแถวที่เหลือ: วางคู่ช่องว่าง (ไม่ยืดเต็มแถว)
                    if (half.isNotEmpty)
                      rows.add([...half, (half.first.$1, null)]);
                    return Column(children: [
                      for (final (i, row) in rows.indexed)
                        Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0.0 : gap),
                          child: IntrinsicHeight(
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final (k, x) in row.indexed) ...[
                                    if (k > 0) const SizedBox(width: gap),
                                    Expanded(
                                      child: row.length == 2 &&
                                              k == 1 &&
                                              identical(x.$1, row.first.$1) &&
                                              x.$2 == null
                                          ? const SizedBox.shrink()
                                          : resultRow(x.$1, x.$2),
                                    ),
                                  ],
                                ]),
                          ),
                        ),
                    ]);
                  }),
          ],
        ]),
      ),
      // Insight: สรุปผลใบนี้เทียบครั้งก่อน (เลือกครั้งที่จะเทียบได้)
      if (!self && !o.pending) ...[
        const SizedBox(height: 12.0),
        // rebuild เฉพาะ section นี้ตอนกดชิป (setState ของหน้าไม่ถึงรายละเอียดใบที่เปิดอยู่)
        // ปรากฏต่อจากการ์ดผล
        _Appear(
            key: _ptPhone ? _labSecKey('i|${o.no}') : null,
            index: 8,
            child:
                StatefulBuilder(builder: (_, ss) => _labInsight(o, card, ss))),
      ],
      const SizedBox(height: 12.0),
      // รายละเอียดใบสั่ง (ข้อมูลรอง): เวลาสั่ง รับ รายงาน สิ่งส่งตรวจ
      // แถวหัวข้อซ้าย ค่าขวา ไม่มีเส้นคั่น (_soKvGrid + _soKv ชุดเดียวกับสรุปใบสั่งในหน้าคำสั่งแพทย์)
      _Appear(
          key: _ptPhone ? _labSecKey('d|${o.no}') : null,
          index: 8,
          child: card('รายละเอียดใบสั่ง', [
            _soKvGrid([
              // มือถือ: รวมข้อมูลหัวใบ (รายการตรวจ ใบสั่ง เลขที่ สถานะ) ไว้ที่นี่
              if (_ptPhone) ...[
                _soKv('รายการตรวจ', _labItems(o)),
                _soKv('ใบสั่ง',
                    '${o.sheet.replaceFirst(RegExp(r'^ใบสั่ง\s*LAB\s*'), '')} #${o.no}'),
                _soKv(
                    'สถานะ',
                    o.pending
                        ? 'ยังไม่รายงานผล'
                        : self
                            ? 'รายงานผลเอง'
                            : 'ยืนยันผลแล้ว'),
              ],
              _soKv('สั่งเมื่อ', '${_labThDate(o.date)} ${_clock(o.time)}'),
              _soKv('ผู้สั่ง', o.by),
              _soKv('แผนกที่สั่ง', _labDept(o)),
              if (!self && !o.pending)
                _soKv('รับสิ่งส่งตรวจ', _clock(_labHm(o.time, o.recv))),
              if (!o.pending)
                _soKv(
                    'รายงานผล',
                    '${_clock(_labHm(o.time, rep))} '
                        '(${rep >= 60 ? '${rep ~/ 60} ชม. ' : ''}${rep % 60} นาทีหลังสั่ง)'),
              _soKv('สิ่งส่งตรวจ', specs.join(', ')),
            ]),
          ])),
    ]);
  }

  /// หัวหน้าใบผล: breadcrumb "Lab › ชื่อใบ" (ชุด _CrumbPrev/_CrumbSep เดียวกับหน้านัดหมาย/หัตถการ)
  /// แตะ Lab = กลับรายการใบสั่ง · trail ขวาบน (สถานะผล) · sub = เวลารายงานผล (เก็บไว้ใช้ภายหลัง)
  // มือถือ: ข้อมูลใบ (ชื่อใบ เลขที่ สถานะ) ย้ายไปรวมในรายละเอียดใบสั่งด้านล่าง (ผู้ใช้ 2026-12-11)
  Widget _labBackBar(String title, {String? sub, Widget? trail}) => _ptPhone
      ? const SizedBox.shrink()
      : Padding(
          padding: EdgeInsets.fromLTRB(_ptPhone ? 16.0 : 20.0, 10.0, 16.0, 6.0),
          child: Row(children: [
            // มือถือ: ปุ่มกลับอยู่ในแถบบนแล้ว = ไม่มี breadcrumb
            if (!_ptPhone) ...[
              _CrumbPrev('Lab', onTap: () {
                HapticFeedback.selectionClick();
                _labOpen.value = null;
              }),
              const _CrumbSep(),
            ],
            Expanded(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(14.0, color: _inkTitle, weight: FontWeight.w600)),
            ),
            if (trail != null) ...[const SizedBox(width: 8.0), trail],
          ]),
        );

  /// สลับโหมดหน้าใบผล: ผลตรวจ | กราฟเทียบ (แบบปุ่มมุมมองหน้ารายชื่อ _boardViewToggle:
  /// ที่เลือก = pill กรมท่า ไอคอน + ข้อความ · ที่ไม่เลือก = ไอคอนอย่างเดียว)
  // มือถือ: สลับโหมดด้วยแถบแท็บบนสุดแทน (ไม่มีปุ่มในเนื้อหา)
  Widget _labModeToggle(bool chart) => _ptPhone
      ? const SizedBox.shrink()
      : _LabModeToggle(
          chart: chart,
          label: (t, on) =>
              _t(14.0, color: on ? _ink : _ink3, weight: FontWeight.w600),
        );

  /// โหมดกราฟเทียบ (แบบกราฟหลายค่าของนาฬิกาวิ่ง): ชิปเลือกรายการ (สูงสุด 3) ·
  /// แถวอ่านค่า ณ วันที่เลือก · กราฟซ้อนหลายเส้น แต่ละเส้นใช้สเกลของตัวเอง ·
  /// แตะ/ลากบนกราฟ = เลื่อนเส้นตั้งไปวันอื่น (ค่าเปลี่ยนตาม)
  /// รายการตัวเลขในใบที่มีผลอย่างน้อย 2 ครั้ง (ครั้งนี้ + ย้อนหลัง) = เทียบเป็นเส้นได้
  /// มีผลครั้งเดียว = จุดเดียว เทียบไม่ได้ จึงไม่ให้เลือกในกราฟเทียบ
  List<(ErLab, ErLabRef?)> _labTrendable(_LabOrder o) {
    final visits = erLabVisits(_case);
    return [
      for (final g in o.groups)
        for (final r in g.$2)
          if (r.$1.isNumeric &&
              [
                for (var i = o.visit + 1; i < visits.length; i++)
                  ...visits[i].labs
              ].any((p) =>
                  p.isNumeric &&
                  p.at.sheet == r.$1.at.sheet &&
                  p.at.item == r.$1.at.item))
            r
    ];
  }

  /// [full] = มุมมองเต็มจอแนวนอน (มือถือ): ค่า ณ วันที่เลือก · กราฟเต็มพื้นที่ · ชิปเลือกรายการแถวล่าง
  Widget _labCompareChart(_LabOrder o, StateSetter ss, {bool full = false}) {
    final visits = erLabVisits(_case);
    final key = '${_case.hn}|${o.no}';
    String nm(ErLab l) => l.at.item.isEmpty ? l.name : l.at.item;
    String fv(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : '$v';
    // เฉพาะรายการที่มีผลมากกว่า 1 ครั้ง
    final cur = <(ErLab, String)>[
      for (final r in _labTrendable(o))
        (
          r.$1,
          (r.$2?.unit.isNotEmpty ?? false)
              ? r.$2!.unit
              : _FeaturesPatientAiSummaryPart._labUnit(r.$1.name)
        )
    ];
    ErLab? at(int vi, ErLab l) {
      if (vi == o.visit) return l;
      for (final p in visits[vi].labs) {
        if (p.isNumeric && p.at.sheet == l.at.sheet && p.at.item == l.at.item) {
          return p;
        }
      }
      return null;
    }

    // ค่าเริ่ม 2 รายการ: ผิดปกติก่อน (ทุกรายการมีผลย้อนหลังแล้ว)
    final sel = _labChartSel.putIfAbsent(key, () {
      int rank(ErLab l) => l.abnormal ? 0 : 1;
      final ls = [for (final (l, _) in cur) l]
        ..sort((a, b) => rank(a).compareTo(rank(b)));
      return [for (final l in ls.take(math.min(2, ls.length))) nm(l)];
    });
    // สีเส้น: ชุดสีกราฟ (ข้อยกเว้น 60-30-10 สำหรับกราฟหลายเส้น) ไม่ใช้แดง/ส้มเตือน
    const palette = [
      Color(0xFF1A73E8),
      Color(0xFF12A4AF),
      Color(0xFF9334E6),
      Color(0xFFE8710A),
      Color(0xFF5F6368),
    ];
    final picked = [
      for (final (l, u) in cur)
        if (sel.contains(nm(l))) (l, u)
    ];
    // แกน x = ทุกครั้งที่มีรายการที่เลือกอย่างน้อย 1 ค่า เก่า → ใหม่ (จบที่ใบนี้)
    final xs = [
      for (var i = visits.length - 1; i >= o.visit; i--)
        if (picked.any((x) => at(i, x.$1) != null)) i
    ];
    final series = [
      for (final (k, (l, u)) in picked.indexed)
        _LabCmpSeries(
          id: nm(l),
          unit: u,
          col: palette[sel.indexOf(nm(l)) % palette.length],
          v: [for (final i in xs) at(i, l)?.value],
          lo: l.lo,
          hi: l.hi,
          order: k,
        ),
    ];
    final scrub = (_labChartAt[key] ?? xs.length - 1).clamp(0, xs.length - 1);

    /// [val] = ค่า ณ วันที่เลือก ต่อท้ายชื่อในชิปที่เลือกอยู่ (มือถือ: รวมแถวค่าเข้าชิป ผู้ใช้ 2026-12-11)
    /// [valW] = กว้างช่องตัวเลขคงที่ (ค่ายาวสุดทุกวัน) เลื่อนกราฟแล้วชิปไม่ขยับ (ผู้ใช้ 2026-12-11 "เวียนหัว")
    Widget chip(ErLab l,
        {String? val, String? unit, bool bad = false, double? valW}) {
      final id = nm(l);
      final on = sel.contains(id);
      // เลือกครบ 5 แล้ว = chip ที่เหลือแสดงอยู่แต่กดไม่ได้ (จาง) · เอาอันเดิมออกก่อนถึงเลือกใหม่ได้
      final full = !on && sel.length >= _labChartMax;
      final col = on ? palette[sel.indexOf(id) % palette.length] : _ink3;
      final chipW = _Press(
        child: GestureDetector(
          onTap: () {
            if (full || (on && sel.length == 1)) return;
            HapticFeedback.selectionClick();
            ss(() => on ? sel.remove(id) : sel.add(id));
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 32.0,
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            // มือถือ (บนการ์ด surface): ที่เลือก = ขาวทึบ ไม่กลืนกับพื้นการ์ด (ผู้ใช้ 2026-12-11 "สีชิปมันกลืน")
            decoration: BoxDecoration(
              color: on
                  ? (_ptPhone ? Colors.white : _panelSoft)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(100.0),
              border: Border.all(
                  color: on
                      ? (_ptPhone ? Colors.white : _panelSoft)
                      : const Color(0xFFDADCE0)),
              boxShadow: on && _ptPhone
                  ? const [
                      BoxShadow(
                          color: Color(0x140B1B3F),
                          blurRadius: 4.0,
                          offset: Offset(0.0, 1.0)),
                    ]
                  : null,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (on) ...[
                Container(
                    width: 8.0,
                    height: 8.0,
                    decoration:
                        BoxDecoration(color: col, shape: BoxShape.circle)),
                const SizedBox(width: 6.0),
              ],
              Text(id,
                  style: _t(13.0,
                      color: on ? _blue : _ink2, weight: FontWeight.w600)),
              if (on && val != null) ...[
                const SizedBox(width: 6.0),
                SizedBox(
                  width: valW,
                  child: Text(val,
                      textAlign: TextAlign.right,
                      style: _num(13.5,
                              color: bad ? _labWarn : _inkTitle,
                              weight: FontWeight.w700)
                          .copyWith(fontFeatures: const [
                        FontFeature.tabularFigures()
                      ])),
                ),
                if (unit != null && unit.isNotEmpty) ...[
                  const SizedBox(width: 3.0),
                  Text(unit,
                      style: _t(11.0, color: _ink3, weight: FontWeight.w500)),
                ],
              ],
            ]),
          ),
        ),
      );
      return AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: full ? 0.4 : 1.0,
        child: IgnorePointer(ignoring: full, child: chipW),
      );
    }

    final vi = xs.isEmpty ? o.visit : xs[scrub];
    // แถวอ่านค่า ณ วันที่เลือก (แบบกราฟหลายค่าของนาฬิกาวิ่ง): วันที่ แล้วทุกเส้น
    // ● ชื่อ ค่าตัวใหญ่ หน่วย · ผิดปกติ = ส้มเตือน · เลื่อนวัน = ค่าใหม่จางเข้า
    // ความกว้างตายตัว (เลื่อนวันแล้วแถวไม่ขยับ): วัดข้อความที่กว้างสุดของทุกครั้ง
    double widest(Iterable<String> texts, TextStyle st) => texts
        .map((t) => (TextPainter(
                text: TextSpan(text: t, style: st),
                textDirection: TextDirection.ltr,
                textScaler: MediaQuery.textScalerOf(context))
              ..layout())
            .width)
        .fold(0.0, math.max);
    final dateSt = _num(14.0, color: _ink2, weight: FontWeight.w500);
    // ตัวเลขกว้างเท่ากันทุกหลัก (tabular) + ชิดขวาติดหน่วย: นับขึ้น/ลงแล้วไม่สั่น
    final valSt = _num(22.0, color: _inkTitle, weight: FontWeight.w700)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    String dateText(int i) => i == o.visit
        ? 'ครั้งนี้ ${_labThDate(visits[i].date)}'
        : _labThDate(visits[i].date);

    // จำนวนทศนิยมของรายการ = มากสุดของทุกครั้ง (นับเลขแล้วไม่กระโดดหลัก)
    int decimals(ErLab l) => [
          for (final i in xs)
            if (at(i, l) case final x?)
              fv(x.value).contains('.') ? fv(x.value).split('.').last.length : 0
        ].fold(0, math.max);

    Widget value(ErLab l, String u) {
      final v = at(vi, l);
      final valW = widest([
            '-',
            for (final i in xs)
              if (at(i, l) case final x?) x.value.toStringAsFixed(decimals(l))
          ], valSt) +
          1.0;
      return Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 9.0,
            height: 9.0,
            decoration: BoxDecoration(
                color: palette[sel.indexOf(nm(l)) % palette.length],
                shape: BoxShape.circle)),
        const SizedBox(width: 6.0),
        Text(nm(l), style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
        const SizedBox(width: 6.0),
        // เลื่อนวัน = ตัวเลขนับขึ้น/ลงจากค่าเดิมไปค่าใหม่ 320ms (ทศนิยมตามค่าของรายการนี้)
        // วันที่ไม่มีค่า = "-" ทันที
        SizedBox(
          width: valW,
          child: v == null
              ? Text('-', textAlign: TextAlign.right, style: valSt)
              : TweenAnimationBuilder<double>(
                  tween: Tween(end: v.value),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (_, x, __) => Text(x.toStringAsFixed(decimals(l)),
                      textAlign: TextAlign.right,
                      style: valSt.copyWith(
                          color: v.abnormal ? _labWarn : _inkTitle)),
                ),
        ),
        const SizedBox(width: 4.0),
        // หน่วยอยู่นิ่ง (ไม่สลับตามค่า)
        Text(u, style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
      ]);
    }

    Widget chartW() => _LabCmpChart(
          series: series,
          dates: [
            for (final i in xs)
              i == o.visit ? 'ครั้งนี้' : _labThDate(visits[i].date)
          ],
          at: scrub,
          dateStyle: _num(12.0, color: _ink3, weight: FontWeight.w500),
          onAt: (i) {
            if (i == scrub) return;
            HapticFeedback.selectionClick();
            ss(() => _labChartAt[key] = i);
          },
        );

    // เต็มจอแนวนอน (ผู้ใช้ 2026-12-11 "ปุ่ม fullscreen กดแล้วเข้าดูแบบแนวนอน แล้วมีปุ่ม chip ให้เลือกเทียบ")
    if (full) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 10.0, 12.0, 10.0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dateText(vi), style: dateSt),
                    const SizedBox(height: 2.0),
                    Wrap(spacing: 20.0, runSpacing: 4.0, children: [
                      for (final (l, u) in picked) value(l, u),
                    ]),
                  ]),
            ),
            _Press(
              radius: 100.0,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40.0,
                  height: 40.0,
                  decoration: BoxDecoration(
                    color: _panel,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                  ),
                  child: const Icon(Icons.close_fullscreen_rounded,
                      size: 19.0, color: _inkTitle),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 8.0),
          Expanded(child: chartW()),
          const SizedBox(height: 10.0),
          SizedBox(
            height: 36.0,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: cur.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8.0),
              itemBuilder: (_, i) => chip(cur[i].$1),
            ),
          ),
        ]),
      );
    }

    // มือถือ: รวมเป็นการ์ด surface ใบเดียว (ผู้ใช้ 2026-12-11 "จัดวางกระจัดกระจาย")
    // ค่า ณ วันที่ + ปุ่มเต็มจอ → กราฟ → คำแนะนำ → เส้นคั่น → เลือกรายการ + ชิป
    if (_ptPhone) {
      Future<void> openFull() async {
        HapticFeedback.selectionClick();
        // เต็มจอ = ซ่อนแถบสถานะ (แนวตั้ง) ไม่ขัดกับเนื้อหาแนวนอน · ปิดแล้วคืน
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
        await Navigator.of(context).push(PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 260),
          reverseTransitionDuration: const Duration(milliseconds: 200),
          pageBuilder: (_, __, ___) => Scaffold(
            backgroundColor: _panel,
            body: SafeArea(
              child: RotatedBox(
                quarterTurns: 1,
                child: StatefulBuilder(
                    builder: (_, ss2) => _labCompareChart(o, ss2, full: true)),
              ),
            ),
          ),
          transitionsBuilder: (_, a, __, c) =>
              FadeTransition(opacity: a, child: c),
        ));
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        // กลับมา = ซิงก์รายการ/วันที่ที่เลือกในเต็มจอ
        ss(() {});
      }

      ;

      // ล่าง 0 = ระยะถึงการ์ด Insight เป็น 12 ของหน้าผู้เรียกอย่างเดียว (ผู้ใช้ 2026-12-15 "gap y")
      return Padding(
        padding: const EdgeInsets.fromLTRB(0.0, 4.0, 0.0, 0.0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // จุดหมายของสารบัญ (แท็บกราฟเทียบ)
          Text('เทียบผลย้อนหลัง',
              key: _labSecKey('c|${o.no}'),
              style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
          const SizedBox(height: 10.0),
          Container(
            padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 14.0),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(14.0),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // วันที่ที่ดูอยู่ (ค่าแต่ละรายการอยู่ในรายการใต้กราฟ) · ปุ่มเต็มจอชิดขวาในแถวเดียวกัน
                  // (เดิมลอยเหนือกราฟด้วย top ติดลบ = อยู่นอกกรอบของ Stack แตะไม่ติด ผู้ใช้ 2026-12-11 "บน iphone กด fullscreen ไม่ได้")
                  Row(children: [
                    Expanded(child: Text(dateText(vi), style: dateSt)),
                    _Press(
                      radius: 100.0,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: openFull,
                        // ปุ่มไอคอนอย่างเดียว ลูกศรขยายทแยง · ขาวโปร่ง ไม่มีขอบ ไอคอนเทา
                        child: Container(
                          width: 32.0,
                          height: 32.0,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.7),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.open_in_full_rounded,
                              size: 15.0, color: _ink3),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 4.0),
                  // กราฟล้นระยะในการ์ด 10 ต่อข้าง (ผู้ใช้ 2026-12-11 "margin side เยอะไป")
                  SizedBox(
                    height: 220.0,
                    child: LayoutBuilder(
                        builder: (context, b) => OverflowBox(
                              minWidth: b.maxWidth + 20.0,
                              maxWidth: b.maxWidth + 20.0,
                              child: chartW(),
                            )),
                  ),
                  const SizedBox(height: 14.0),
                  // มือถือ: ชิปเลือกรายการ (มีค่า ณ วันที่เลือก) อยู่ใต้กราฟ (ผู้ใช้ 2026-12-11 "ย้ายไปไว้ใต้กราฟ")
                  // ไม่มีบรรทัดบอกจำนวนสูงสุด (ผู้ใช้ 2026-12-11) · เตือนเฉพาะตอนเลือกครบแล้ว
                  // หัวกำกับรายการ (ผู้ใช้ 2026-12-11 "เพิ่ม label กำกับว่า เลือกรายการ")
                  Padding(
                    padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
                    child: Text('เลือกรายการ',
                        style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
                  ),
                  // ไม่มีข้อความเตือนตอนเลือกครบ (ผู้ใช้ 2026-12-11 "ไม่ต้องแจ้ง") · แถวที่เหลือจางและกดไม่ได้แทน
                  // แถวละรายการ (ผู้ใช้ 2026-12-11 "แสดงเป็น row บรรทัดของแต่ละอัน")
                  // จุดสี/วงกรอบ · ชื่อ · ค่า + หน่วยชิดขวา (ช่องคงที่) · ที่เลือก = พื้นขาว · แตะ = สลับเลือก
                  for (final (l, u) in cur)
                    () {
                      final id = nm(l);
                      final on = sel.contains(id);
                      final lock = !on && sel.length >= _labChartMax;
                      final col = on
                          ? palette[sel.indexOf(id) % palette.length]
                          : _ink3;
                      final v = at(vi, l);
                      final st = _num(14.0,
                              color: !on
                                  ? _ink3
                                  : (v?.abnormal ?? false)
                                      ? _labWarn
                                      : _inkTitle,
                              weight: FontWeight.w700)
                          .copyWith(fontFeatures: const [
                        FontFeature.tabularFigures()
                      ]);
                      return AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: lock ? 0.4 : 1.0,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (lock || (on && sel.length == 1)) return;
                            HapticFeedback.selectionClick();
                            ss(() => on ? sel.remove(id) : sel.add(id));
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            height: 48.0,
                            margin: const EdgeInsets.only(bottom: 4.0),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12.0),
                            // (ผู้ใช้ 2026-12-11 "outline" → "surface" → "เอา surface ออก" = โปร่ง ช่องติ๊กบอกสถานะแทน)
                            decoration: BoxDecoration(
                              color: on ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: Row(children: [
                              // ช่องติ๊ก (ผู้ใช้ 2026-12-11 "เพิ่ม icon checkbox"): ติ๊กแล้ว = สีของเส้นในกราฟ (เป็นคำอธิบายสีด้วย)
                              // ยังไม่ติ๊ก = กรอบเทา
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 20.0,
                                height: 20.0,
                                decoration: BoxDecoration(
                                  color: on ? col : Colors.white,
                                  borderRadius: BorderRadius.circular(6.0),
                                  border: Border.all(
                                      color: on ? col : const Color(0xFFB8BEC9),
                                      width: 1.5),
                                ),
                                child: on
                                    ? const Icon(Icons.check_rounded,
                                        size: 15.0, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 12.0),
                              Expanded(
                                child: Text(id,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(14.0,
                                        color: on ? _ink : _ink2,
                                        weight: on
                                            ? FontWeight.w600
                                            : FontWeight.w500)),
                              ),
                              // ค่าบน หน่วยล่าง ชิดขวาสุด (ผู้ใช้ 2026-12-11 "เอาหน่วยไว้ด้านล่างและ alignment end")
                              Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                        v == null
                                            ? '-'
                                            : v.value
                                                .toStringAsFixed(decimals(l)),
                                        style: st),
                                    Text(u,
                                        style: _t(11.0,
                                            color: _ink3,
                                            weight: FontWeight.w500,
                                            height: 1.1)),
                                  ]),
                            ]),
                          ),
                        ),
                      );
                    }(),
                ]),
          ),
        ]),
      );
    }

    return Container(
      // มือถือ: ล่าง 0 = ระยะถึงการ์ด Insight เป็น 12 ของหน้าผู้เรียกอย่างเดียว (ผู้ใช้ 2026-12-15 "gap y")
      padding: _ptPhone
          ? const EdgeInsets.fromLTRB(4.0, 4.0, 4.0, 0.0)
          : const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 16.0),
      decoration: _ptPhone
          ? null
          : BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // บนสุด = ชื่อรายการตรวจ + ปุ่มสลับเต็มความกว้าง (ตำแหน่งเดียวกับหน้าผลตรวจ)
        _labCardTitle(o),
        if (!_ptPhone) ...[
          const SizedBox(height: 12.0),
          _labModeToggle(true),
        ],
        // มือถือ: หัวข้อแท็บกราฟเทียบ ชุดเดียวกับหัว "ผลตรวจ" (ผู้ใช้ 2026-12-11 "เพิ่ม title")
        if (_ptPhone) ...[
          Text('เทียบผลย้อนหลัง',
              style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
          const SizedBox(height: 4.0),
        ],
        if (!_ptPhone) const SizedBox(height: 12.0),
        // มือถือ: ชิปเลือกรายการอยู่ใต้กราฟ (ผู้ใช้ 2026-12-11 "move chips below chart")
        if (!_ptPhone) ...[
          // คำเตือนขึ้นเฉพาะตอนเลือกครบแล้ว (chip ที่เหลือจาง กดไม่ได้)
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topLeft,
            child: sel.length >= _labChartMax
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: Text(
                        'เลือกครบ $_labChartMax รายการแล้ว เอารายการเดิมออกก่อนถึงจะเลือกเพิ่มได้',
                        style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
                  )
                : const SizedBox(width: double.infinity),
          ),
          // เนื้อหาปรากฏทีละส่วน · หัวการ์ด (ชื่อ + ปุ่มสลับ) นิ่ง
          _Appear(
            index: 0,
            child: Wrap(spacing: 8.0, runSpacing: 8.0, children: [
              for (final (l, _) in cur) chip(l),
            ]),
          ),
          const SizedBox(height: 16.0),
        ],
        _Appear(
          index: 1,
          // วันที่บรรทัดบน · ค่าทุกเส้นบรรทัดเดียว (กว้างไม่พอ = ย่อทั้งแถวเท่ากัน สเกลคงที่ทุกวัน)
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(dateText(vi), style: dateSt),
            const SizedBox(height: 2.0),
            // ช่องกว้างตายตัวทุกค่า: ตัดบรรทัดเมื่อเกินความกว้าง (เลือกได้ถึง 5) ตำแหน่งยังนิ่งทุกวัน
            Wrap(spacing: 20.0, runSpacing: 4.0, children: [
              for (final (l, u) in picked) value(l, u),
            ]),
          ]),
        ),
        const SizedBox(height: 14.0),
        _Appear(
          index: 2,
          // มือถือ: กราฟอยู่ในการ์ด surface · ปุ่มไอคอนเต็มจอลอยมุมขวาบนของกราฟ (ผู้ใช้ 2026-12-11)
          child: !_ptPhone
              ? SizedBox(height: 250.0, child: chartW())
              : Container(
                  padding: const EdgeInsets.fromLTRB(12.0, 14.0, 12.0, 8.0),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(14.0),
                  ),
                  child: Stack(clipBehavior: Clip.none, children: [
                    SizedBox(height: 250.0, child: chartW()),
                    Positioned(
                      top: -6.0,
                      right: -4.0,
                      child: _Press(
                        radius: 100.0,
                        child: GestureDetector(
                          onTap: () async {
                            HapticFeedback.selectionClick();
                            // เต็มจอ = ซ่อนแถบสถานะ (แนวตั้ง) ไม่ขัดกับเนื้อหาแนวนอน · ปิดแล้วคืน
                            SystemChrome.setEnabledSystemUIMode(
                                SystemUiMode.immersive);
                            await Navigator.of(context)
                                .push(PageRouteBuilder<void>(
                              transitionDuration:
                                  const Duration(milliseconds: 260),
                              reverseTransitionDuration:
                                  const Duration(milliseconds: 200),
                              pageBuilder: (_, __, ___) => Scaffold(
                                backgroundColor: _panel,
                                body: SafeArea(
                                  child: RotatedBox(
                                    quarterTurns: 1,
                                    child: StatefulBuilder(
                                        builder: (_, ss2) => _labCompareChart(
                                            o, ss2,
                                            full: true)),
                                  ),
                                ),
                              ),
                              transitionsBuilder: (_, a, __, c) =>
                                  FadeTransition(opacity: a, child: c),
                            ));
                            SystemChrome.setEnabledSystemUIMode(
                                SystemUiMode.edgeToEdge);
                            // กลับมา = ซิงก์รายการ/วันที่ที่เลือกในเต็มจอ
                            ss(() {});
                          },
                          // ปุ่มไอคอนอย่างเดียว ลูกศรขยายทแยง (ไม่ใช้ไอคอนกรอบมุม)
                          child: Container(
                            width: 34.0,
                            height: 34.0,
                            decoration: BoxDecoration(
                              color: _panel,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: const Color(0xFFDADCE0), width: 0.5),
                            ),
                            child: const Icon(Icons.open_in_full_rounded,
                                size: 16.0, color: _blue),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
        ),
        const SizedBox(height: 8.0),
        Row(children: [
          const Icon(Icons.touch_app_rounded, size: 15.0, color: _ink3),
          const SizedBox(width: 6.0),
          Expanded(
            child: Text('แตะหรือลากบนกราฟเพื่อดูค่าแต่ละครั้ง',
                style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
          ),
        ]),
        if (_ptPhone) ...[
          const SizedBox(height: 18.0),
          Text('เลือกรายการ (สูงสุด $_labChartMax)',
              style: _t(13.0, color: _ink2, weight: FontWeight.w600)),
          const SizedBox(height: 10.0),
          // คำเตือนขึ้นเฉพาะตอนเลือกครบแล้ว (chip ที่เหลือจาง กดไม่ได้)
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topLeft,
            child: sel.length >= _labChartMax
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: Text(
                        'เลือกครบ $_labChartMax รายการแล้ว เอารายการเดิมออกก่อนถึงจะเลือกเพิ่มได้',
                        style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
                  )
                : const SizedBox(width: double.infinity),
          ),
          // เนื้อหาปรากฏทีละส่วน · หัวการ์ด (ชื่อ + ปุ่มสลับ) นิ่ง
          _Appear(
            index: 0,
            child: Wrap(spacing: 8.0, runSpacing: 8.0, children: [
              for (final (l, _) in cur) chip(l),
            ]),
          ),
        ],
      ]),
    );
  }

  /// แถบจุดของค่าแล็บ (แบบเดิมจากการ์ดแล็บ ผัง 181:3803)
  /// จุดถี่ ๆ บอกระดับ ขีดคั่นคือเพดานปกติ จุดที่เลยขีดคือส่วนที่ผิดปกติ
  Widget _labDots(double value, double hi, bool bad, {int dots = 16}) {
    final tone = bad ? _red : _blue;
    final scale = hi * 1.45;
    final filled = ((value / scale) * dots).round().clamp(0, dots);
    final markAt = ((hi / scale) * dots).round().clamp(1, dots - 1);
    return Container(
      height: 12.0,
      padding: const EdgeInsets.symmetric(horizontal: 3.0),
      decoration: BoxDecoration(
        color: _panelSoft,
        borderRadius: BorderRadius.circular(100.0),
      ),
      child: Row(children: [
        for (var i = 0; i < dots; i++) ...[
          if (i == markAt)
            Container(
              width: 1.2,
              height: 8.0,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              color: _ink3,
            ),
          Expanded(
            child: Center(
              child: Container(
                width: 3.0,
                height: 3.0,
                decoration: BoxDecoration(
                  color: i < filled ? tone : _ink3.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  /// แตะการ์ด V/S = preview กราฟลอยเหนือการ์ด (แตะที่อื่น = ปิด)
  Widget _vsPeek(ErVital v, Widget tile) => _VsPeek(
      preview: () => _clyVitalTile(v, fill: true, big: true, reveal: true),
      child: tile);

  /// การ์ด V/S ใน bento: มี key ให้ชิป AI เลื่อนมาหา + กรอบฟ้าไฮไลต์ชั่วครู่
  Widget _vsFlashWrap(ErVital v, Widget tile) => _flashWrap(v.label, tile);

  /// การ์ดที่ชิปใน AI Overview ชี้มาได้ (V/S = ชื่อค่า · แล็บ = 'lab:ชื่อ')
  Widget _flashWrap(String id, Widget tile) => KeyedSubtree(
        key: _vsTileKeys.putIfAbsent(id, GlobalKey.new),
        // passthrough: การ์ดได้ขนาดจากแม่เหมือนไม่มี wrapper (แถวแล็บไม่มีความสูงตายตัว)
        child: Stack(fit: StackFit.passthrough, children: [
          tile,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _vsFlash == id ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 250),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(color: _blue, width: 3.0),
                  ),
                ),
              ),
            ),
          ),
        ]),
      );

  /// แตะชิปใน AI Overview: เลื่อนไปการ์ดค่านั้นใน section สัญญาณชีพ แล้วไฮไลต์
  void _vsJump(String label, [int tries = 0]) {
    final c = _vsTileKeys[label]?.currentContext;
    if (c == null) {
      // การ์ดยังไม่ถูกสร้าง (รายการเลื่อนสร้างทีละส่วน) = เลื่อนลงทีละหน้าจอแล้วหาใหม่
      if (tries >= 6) return;
      final anchor = _vsTileKeys.values
          .map((k) => k.currentContext)
          .whereType<BuildContext>()
          .firstOrNull;
      final pos = anchor == null ? null : Scrollable.maybeOf(anchor)?.position;
      if (pos == null || pos.pixels >= pos.maxScrollExtent) return;
      pos
          .animateTo(
              math.min(pos.pixels + pos.viewportDimension * 0.8,
                  pos.maxScrollExtent),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut)
          .then((_) {
        if (mounted) _vsJump(label, tries + 1);
      });
      return;
    }
    if (tries == 0) HapticFeedback.selectionClick();
    Scrollable.ensureVisible(c,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: 0.3);
    setState(() => _vsFlash = label);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted && _vsFlash == label) setState(() => _vsFlash = null);
    });
  }

  /// stat card สัญญาณชีพ: แตะ/ลากบนแท่งเพื่อเลือกรอบการวัด · แตะสองครั้ง = กลับล่าสุด
  /// หัวการ์ดแสดงค่าและเวลาของรอบที่เลือก · ใต้แท่งมีเวลาวัดทุกรอบ
  /// การ์ดค่าสัญญาณชีพหนึ่งค่า · of = เคสอื่น (การ์ดรายเตียง) ไม่ใส่ = เคสที่เปิดอยู่
  /// [bedCard] = การ์ดในผังเตียง: บอกเวลาที่ตรวจต่อท้ายชื่อค่า · มุมขวาเว้นให้ปุ่ม ‹ ›
  /// bento เรียงตามใบคัดกรอง: BP → PR → RR → BT → SpO₂ (→ HR จาก monitor)
  /// แถวบน BP ใหญ่ (2 ส่วน กราฟสูง) + PR · แถวล่างที่เหลือการ์ดเล็กเรียงกัน
  /// เหรียญเตือนของสัญญาณชีพ: ป้ายสามเหลี่ยม 2.5D ชุดเดิม หมุนเฉดส้มเป็นแดง (กฎสี: ผิดปกติ = แดง)
  /// เฉพาะการ์ดสัญญาณชีพ · เหรียญเตือนของแล็บ/ตรวจร่างกายยังเป็นส้มตามเดิม
  Widget get _vsBadCoin => const _VsBadCoin();

  Widget _vsBento(List<ErVital> vs) {
    // ตาราง 3 คอลัมน์ การ์ดค่าอย่างเดียวทุกใบ (ไม่มีกราฟในการ์ด แตะการ์ด V/S เพื่อดูกราฟ)
    // HR BP RR / BT SpO₂ DTX · DTX = น้ำตาลในเลือดปลายนิ้ว (ผลล่าสุดจากแล็บของเคส)
    ErVital? by(String l) => vs.where((v) => v.label == l).firstOrNull;
    const gap = 10.0, cellH = 88.0;
    final dtx = _case.labs
        .where((l) =>
            l.isNumeric &&
            (l.name == 'Blood sugar' ||
                l.name == 'Glucose' ||
                l.name.startsWith('DTX')))
        .lastOrNull;
    // แตะการ์ด = กางรายละเอียด (กราฟ + สถิติ) ใต้แถวของการ์ดนั้น · แตะซ้ำ/กด × = หุบ
    final shown = <ErVital>[
      for (final l in const ['HR', 'BP', 'RR', 'BT', 'SpO₂'])
        if (by(l) case final v?) v,
    ];
    final open = shown.where((v) => v.label == _vsOpen).firstOrNull;
    // ghost = เงาของการ์ดที่กำลังจางออกจากที่เดิม (แตะไม่ได้ ไม่มีคีย์ไฮไลต์ซ้ำ)
    Widget tap(ErVital v, {bool ghost = false}) {
      // ภาพประกอบวาดที่ระดับการ์ด (ชิ้นเดียว เลื่อน/ขยายต่อเนื่องตอนกาง) ไม่วาดในไทล์
      final tile = _clyVitalTile(v,
          compact: true, chart: false, fill: true, flat: true, bentoHead: true);
      if (ghost) return tile;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() {
            _vsTop = v.label;
            _vsDetailPick = null;
            _vsOpen = _vsOpen == v.label ? null : v.label;
          });
        },
        child: _vsFlashWrap(v, tile),
      );
    }

    final dtxTile = _clyVitalTile(
        ErVital(
          icon: Icons.water_drop_outlined,
          label: 'DTX',
          unit: 'mg/dL',
          series: [dtx?.value ?? 0.0],
          color: (dtx?.abnormal ?? false) ? _red : _inkTitle,
          display: dtx == null
              ? '—'
              : (dtx.value % 1 == 0
                  ? dtx.value.toStringAsFixed(0)
                  : dtx.value.toStringAsFixed(1)),
        ),
        compact: true,
        chart: false,
        fill: true,
        ghostArt: true,
        bentoHead: true);
    // แบบการ์ดตรวจร่างกาย (PE): การ์ดที่แตะขยายเป็นใบเต็มแถวอยู่บนสุดของแถวตัวเอง
    // (เนื้อหารายละเอียดอยู่ในการ์ดใบเดียวกัน) · การ์ดที่เหลือเรียง 3 คอลัมน์ต่อจากนั้น
    // motion: ทุกใบเป็นชิ้นเดิมตลอด (คีย์ตามชื่อค่า) ตำแหน่ง/ขนาดเลื่อนไปที่ใหม่พร้อมกัน
    // ใบที่แตะโตจากช่องของตัวเองเป็นเต็มแถว เนื้อหาค่อย ๆ เปลี่ยนเป็นรายละเอียด · หุบ = ย้อนทางเดิม
    const detailH = 334.0;
    const dur = Duration(milliseconds: 380);
    const curve = Curves.easeInOutCubic;
    return LayoutBuilder(builder: (context, box) {
      // responsive: แผงแคบ = 2 คอลัมน์ (การ์ดไม่เล็กจนชื่อ/ค่าเบียด) · ปกติ 3 คอลัมน์
      final w = box.maxWidth;
      final cols = w < 420.0 ? 2 : 3;
      final cw = (w - (cols - 1) * gap) / cols;
      final ids = [for (final v in shown) v.label, 'DTX'];
      // กติกาเดียวกับกริดการ์ดตรวจร่างกาย (PE): ลำดับการ์ดไม่เปลี่ยน
      // การ์ดที่กาง = เต็มแถว (ขึ้นแถวใหม่ถ้าแถวนั้นมีการ์ดอยู่แล้ว) · ใบถัดไปเริ่มแถวใหม่ใต้การ์ดที่กาง
      final at = <String, Rect>{};
      var y = 0.0, col = 0;
      for (final id in ids) {
        if (id == open?.label) {
          if (col > 0) {
            y += cellH + gap;
            col = 0;
          }
          at[id] = Rect.fromLTWH(0.0, y, w, detailH);
          y += detailH + gap;
        } else {
          at[id] = Rect.fromLTWH(col * (cw + gap), y, cw, cellH);
          if (++col == cols) {
            y += cellH + gap;
            col = 0;
          }
        }
      }
      final total = col > 0 ? y + cellH : math.max(0.0, y - gap);
      // การ์ดกางกว้างพอวางภาพข้างกราฟ (ตรงกับเงื่อนไขใน _vsDetail)
      final artWide = w - 28.0 >= 520.0;
      // เนื้อการ์ด: กรอบเดียวตลอด · หัว (เนื้อหาการ์ดเล็ก) ตรึงบนสุด · รายละเอียดอยู่ใต้หัว
      Widget card(String id, {bool ghost = false}) {
        final v = shown.where((x) => x.label == id).firstOrNull;
        if (v == null) return dtxTile;
        final on = !ghost && v == open;
        return AnimatedContainer(
          duration: dur,
          curve: curve,
          clipBehavior: Clip.antiAlias,
          // morph รูปทรง: มุมโค้งมนขึ้นเมื่อกาง
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(16.0),
          ),
          // ขอบวาดทับเนื้อหา: พื้นไล่สีของการ์ดผิดปกติไม่บังเส้นขอบ มุมโค้งเรียบเท่ากันทุกใบ
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
          ),
          child: Stack(children: [
            // โทนอุ่นของการ์ดผิดปกติ: สูงเท่าหัวเสมอ (ไม่ยืดตามการ์ด)
            if (v.color == _red)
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
            // ภาพประกอบชิ้นเดียว (shared element): หุบ = ghost มุมขวาล่างล้นขอบ · กาง = ใหญ่ข้างกราฟ
            // เลื่อน/ขยาย/เข้มขึ้นไปพร้อมการ์ดที่โต (จังหวะเดียวกัน) · หุบ = ย้อนทางเดิม
            // การ์ดแคบ (กราฟเต็มกว้าง) = กางแล้วภาพจางหายที่มุมเดิม
            AnimatedPositioned(
              duration: dur,
              curve: curve,
              right: on && artWide ? 12.0 : -16.0,
              top: on && artWide ? cellH + 6.0 : cellH - 46.0,
              width: on && artWide ? 140.0 : 66.0,
              height: on && artWide ? 140.0 : 66.0,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: dur,
                  curve: curve,
                  opacity: v.color == _red
                      ? (on && !artWide ? 0.0 : 1.0)
                      : (on ? (artWide ? 0.35 : 0.0) : 0.15),
                  child: _vsArtImg(v, 1.0),
                ),
              ),
            ),
            if (!ghost)
              Positioned(
                top: cellH - 8.0,
                left: 0.0,
                right: 0.0,
                height: detailH - cellH + 8.0,
                child: AnimatedSwitcher(
                  duration: dur,
                  // เข้า: รอให้การ์ดโตก่อนแล้วค่อยชัด · ออก: จางเร็วก่อนการ์ดหด
                  switchInCurve:
                      const Interval(0.35, 1.0, curve: Curves.easeOut),
                  switchOutCurve:
                      const Interval(0.6, 1.0, curve: Curves.easeIn),
                  child: on
                      ? KeyedSubtree(
                          key: const ValueKey('body'), child: _vsDetail(v))
                      : const SizedBox.expand(key: ValueKey('none')),
                ),
              ),
            Positioned(
              top: 0.0,
              left: 0.0,
              right: 0.0,
              height: cellH,
              child: tap(v, ghost: ghost),
            ),
          ]),
        );
      }

      // motion ชุดเดียวกับการ์ด PE: ทุกใบเลื่อนตำแหน่ง/ขนาดไปพร้อมกัน จังหวะเดียว
      Widget morph(String id) {
        final r = at[id]!;
        return AnimatedPositioned(
          key: ValueKey('vs-cell-$id'),
          duration: dur,
          curve: curve,
          left: r.left,
          top: r.top,
          width: r.width,
          height: r.height,
          child: card(id),
        );
      }

      final top = _vsTop != null && ids.contains(_vsTop) ? _vsTop : null;
      return AnimatedContainer(
        duration: dur,
        curve: curve,
        height: total,
        child: Stack(clipBehavior: Clip.none, children: [
          for (final id in ids)
            if (id != top) morph(id),
          if (top != null) morph(top),
        ]),
      );
    });
  }

  /// ป้ายสถานะเทียบค่าปกติ (หัวการ์ดที่กางอยู่ หน้าเหรียญสถานะ): สูง/ต่ำกว่าปกติ = แดง · ปกติ = เขียว
  Widget _vsStatusBadge(ErVital v) {
    final n = v.series.length;
    final isBp = v.label == 'BP';
    final dbp = isBp && _case.dbp.length == n ? _case.dbp : null;
    final (lo, hi) = switch (v.label) {
      'HR' => (60.0, 100.0),
      'BP' => (90.0, 139.0),
      'RR' => (12.0, 20.0),
      'BT' => (36.5, 37.5),
      _ => (94.0, 100.0),
    };
    final last = v.series.last;
    final dLast = dbp?.last;
    final high = last > hi || (dLast != null && dLast > 89);
    final low = last < lo || (dLast != null && dLast < 60);
    String f(double x) =>
        v.label == 'BT' ? x.toStringAsFixed(1) : '${x.round()}';
    final range = isBp
        ? '90–139/60–89'
        : v.label == 'SpO₂'
            ? '≥ 94'
            : '${f(lo)}–${f(hi)}';
    final c = high || low ? _vsHot : _green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(100.0),
      ),
      child: Text(
          '${high ? 'สูงกว่าปกติ' : low ? 'ต่ำกว่าปกติ' : 'ปกติ'} ($range)',
          maxLines: 1,
          style: _t(11.5, color: c, weight: FontWeight.w600)),
    );
  }

  /// รายละเอียดของค่าสัญญาณชีพ (กางจากการ์ด): ชื่อเต็ม + ค่าล่าสุด + สถานะเทียบค่าปกติ
  /// กราฟแนวโน้มทุกรอบที่วัด (แถบช่วงค่าปกติ ค่ากำกับทุกจุด เวลาใต้แกน) + สถิติ ต่ำสุด สูงสุด เฉลี่ย เปลี่ยนจากแรกรับ
  Widget _vsDetail(ErVital v) {
    final n = v.series.length;
    final isBp = v.label == 'BP';
    final dbp = isBp && _case.dbp.length == n ? _case.dbp : null;
    final (lo, hi) = _vsRange(v.label);
    final name = const {
          'HR': 'อัตราการเต้นหัวใจ',
          'BP': 'ความดันโลหิต',
          'RR': 'อัตราการหายใจ',
          'BT': 'อุณหภูมิร่างกาย',
          'SpO₂': 'ออกซิเจนในเลือด',
        }[v.label] ??
        v.label;
    final last = v.series.last;
    final dLast = dbp?.last;
    final high = last > hi || (dLast != null && dLast > 89);
    final low = last < lo || (dLast != null && dLast < 60);
    final bad = high || low;
    String f(double x) =>
        v.label == 'BT' ? x.toStringAsFixed(1) : '${x.round()}';
    var iMin = 0, iMax = 0;
    for (var i = 1; i < n; i++) {
      if (v.series[i] < v.series[iMin]) iMin = i;
      if (v.series[i] > v.series[iMax]) iMax = i;
    }
    final avg = v.series.reduce((a, b) => a + b) / n;
    final avg2 = dbp == null ? null : dbp.reduce((a, b) => a + b) / n;
    final diff = last - v.series.first;
    // ไอคอนซ้าย (กรอบมนจาง) · ขวา = ชื่อสถิติ ด้านบน + ตัวเลข ด้านล่าง
    Widget stat(String k, String val, IconData ic) => Expanded(
          child: Row(children: [
            Container(
              width: 30.0,
              height: 30.0,
              decoration: BoxDecoration(
                color: _blue.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(9.0),
              ),
              child: Icon(ic, size: 16.0, color: _blue),
            ),
            const SizedBox(width: 8.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
                    const SizedBox(height: 1.0),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(val,
                          style: _num(15.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                    ),
                  ]),
            ),
          ]),
        );
    // เฉพาะส่วนที่งอกใต้หัวการ์ด (หัว = การ์ดเล็กใบเดิม ไม่เปลี่ยน): สถานะ กราฟ สถิติ
    final chart = _vsDetailChartBox(v, dbp, isBp, lo, hi, f);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 0.0, 12.0, 14.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // กราฟ | ภาพประกอบใหญ่ของค่านั้นด้านขวา (การ์ดกว้าง ≥ 520 · แคบ = กราฟเต็มกว้าง)
        LayoutBuilder(
            builder: (context, outer) =>
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Expanded(child: chart),
                  // ที่ว่างข้างกราฟ: ภาพประกอบจริงวาดที่ระดับการ์ด (เลื่อนมาจากมุมการ์ดตอนกาง)
                  if (outer.maxWidth >= 520.0) const SizedBox(width: 152.0),
                ])),
        const SizedBox(height: 12.0),
        const Divider(height: 1.0, color: _line),
        const SizedBox(height: 10.0),
        Row(children: [
          stat('ต่ำสุด', _vsValue(v, iMin, null), Icons.south_rounded),
          stat('สูงสุด', _vsValue(v, iMax, null), Icons.north_rounded),
          stat('เฉลี่ย', avg2 == null ? f(avg) : '${f(avg)}/${f(avg2)}',
              Icons.functions_rounded),
          stat(
              'เปลี่ยนจากแรกรับ',
              diff.abs() < 0.05
                  ? 'คงที่'
                  : '${diff > 0 ? '+' : '−'}${v.label == 'BT' ? diff.abs().toStringAsFixed(1) : diff.abs().round()}',
              Icons.trending_flat_rounded),
        ]),
      ]),
    );
  }

  /// ช่วงค่าปกติ (ต่ำ, สูง) ของกราฟรายละเอียด · BP = ตัวบน
  (double, double) _vsRange(String label) => switch (label) {
        'HR' || 'Pulse' || 'PR' => (60.0, 100.0),
        'BP' => (90.0, 139.0),
        'RR' => (12.0, 20.0),
        'BT' => (36.5, 37.5),
        // เกณฑ์เดียวกับที่การ์ดใช้ตัดสินผิดปกติ (SpO₂ ต่ำกว่า 94)
        _ => (94.0, 100.0),
      };

  /// เนื้อแฟ้มสัญญาณชีพบนฉากเตียง (หน้าละหนึ่งค่า · หัวแฟ้มเป็นแท็บทุกค่าใน _bedVitals)
  /// ค่าล่าสุด + การเปลี่ยนแปลงจากแรกรับ (ขวา) + ภาพประกอบ ghost
  /// + กราฟแบบรายละเอียดหน้าผู้ป่วย (แกนตั้งแบบกราฟความดัน ขีดช่วงค่าปกติ เวลาใต้แกน)
  Widget _bedVsPage(ErVital v, ErCase c) {
    final n = v.series.length;
    final bad = v.color == _red;
    final dbp = v.label == 'BP' && c.dbp.length == n ? c.dbp : null;
    final (lo, hi) = _vsRange(v.label);
    String fmt(double x) =>
        v.label == 'BT' ? x.toStringAsFixed(1) : '${x.round()}';
    return Stack(children: [
      // ค่าผิดปกติ = โทนอุ่นจากขอบบน (ต่อกับพื้นแท็บที่เลือก)
      if (bad)
        const Positioned(
          top: 0.0,
          left: 0.0,
          right: 0.0,
          height: 96.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFF6F5), Colors.white]),
            ),
          ),
        ),
      // ภาพประกอบ ghost ล้นขอบขวา ใต้ป้ายการเปลี่ยนแปลง (กราฟวาดทับ)
      Positioned(
        right: -16.0,
        top: 30.0,
        width: 62.0,
        height: 62.0,
        child: IgnorePointer(child: _vsArtImg(v, 0.15)),
      ),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 0.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(v.display ?? _vsValue(v, n - 1, c),
                          style: _num(22.0,
                              color: bad ? _vsHot : _inkTitle,
                              weight: FontWeight.w700)),
                      const SizedBox(width: 4.0),
                      Text(v.unit, style: _t(12.0, color: _ink3)),
                    ]),
              ),
            ),
            // ทรงเดียวกับป้ายในหน้าผู้ป่วย: pill เทาอ่อน ไม่ใช้สีบอกดี/แย่
            if (n > 1) ...[
              const SizedBox(width: 6.0),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F2F4),
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: _vsDeltaChip(v.series.first, v.series.last, _ink2),
              ),
            ],
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12.0, 0.0, 12.0, 4.0),
            child: CustomPaint(
              size: Size.infinite,
              painter: _VsDetailChart(
                values: v.series,
                values2: dbp,
                labels: [for (final x in v.series) fmt(x)],
                labels2: dbp == null ? null : [for (final x in dbp) fmt(x)],
                times: [
                  for (var i = 0; i < n; i++)
                    i < c.times.length ? _clock(c.times[i]) : ''
                ],
                lo: lo,
                hi: hi,
                openTop: v.label == 'SpO₂',
                unit: v.unit,
              ),
            ),
          ),
        ),
      ]),
    ]);
  }

  /// กราฟในรายละเอียดค่าสัญญาณชีพ (แยกจาก _vsDetail ให้วางคู่ภาพประกอบได้)
  Widget _vsDetailChartBox(ErVital v, List<double>? dbp, bool isBp, double lo,
      double hi, String Function(double) f) {
    final n = v.series.length;
    final ts = _case.times;
    // แตะ/ลากบนกราฟ = เลือกรอบที่ใกล้นิ้วที่สุด (เส้นดิ่ง + ป้ายค่าและเวลา) · แตะจุดเดิมซ้ำ = เลิกเลือก
    return LayoutBuilder(builder: (context, box) {
      // แตะ = เลือกรอบ (แตะเดิมซ้ำ = เลิกเลือก)
      void tapAt(double dx) {
        final i = _VsDetailChart.hit(dx, box.maxWidth, n, isBp);
        if (i == _vsDetailPick) {
          setState(() => _vsDetailPick = null);
        } else {
          HapticFeedback.selectionClick();
          setState(() {
            _vsDetailPick = i;
            _vsPickLast = i;
          });
        }
      }

      // ลาก = ป้ายไหลตามนิ้วต่อเนื่อง · ผ่านจุดวัด = haptic · ปล่อย = ดีดเข้าจุดใกล้สุด
      void dragTo(double dx) {
        final fx = _VsDetailChart.hitF(dx, box.maxWidth, n, isBp);
        final prev = _vsDragN.value;
        if (prev != null && prev.round() != fx.round()) {
          HapticFeedback.selectionClick();
        }
        _vsDragN.value = fx;
      }

      void dragStart(double dx) {
        final i = _VsDetailChart.hit(dx, box.maxWidth, n, isBp);
        _vsDragN.value = _VsDetailChart.hitF(dx, box.maxWidth, n, isBp);
        HapticFeedback.selectionClick();
        setState(() {
          _vsDetailPick = i;
          _vsPickLast = i;
        });
      }

      void dragEnd() {
        final fx = _vsDragN.value;
        if (fx == null) return;
        final i = fx.round();
        setState(() {
          _vsDetailPick = i;
          _vsPickLast = i;
        });
        _vsDragN.value = null;
      }

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => tapAt(d.localPosition.dx),
        onHorizontalDragStart: (d) => dragStart(d.localPosition.dx),
        onHorizontalDragUpdate: (d) => dragTo(d.localPosition.dx),
        onHorizontalDragEnd: (_) => dragEnd(),
        onHorizontalDragCancel: dragEnd,
        child: SizedBox(
          height: 168.0,
          // เส้นกราฟวาดจากซ้ายไปขวาตอนกาง
          child: TweenAnimationBuilder<double>(
            key: ValueKey('vs-detail-${v.label}-${_case.hn}'),
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, k, child) =>
                ClipRect(clipper: _RevealClip(k), child: child),
            // ป้าย focus: เลื่อนไหลระหว่างรอบ (ตำแหน่ง) + ขยายเด้ง/จางเข้าออก (การมองเห็น)
            // ลากอยู่ = ตามนิ้ว (หน่วงสั้นมากให้ลื่น) · ไม่ได้ลาก = ดีดเข้ารอบที่เลือก
            child: ValueListenableBuilder<double?>(
              valueListenable: _vsDragN,
              builder: (context, drag, _) => TweenAnimationBuilder<double>(
                tween: Tween(
                    end: drag ?? (_vsDetailPick ?? _vsPickLast).toDouble()),
                duration: Duration(milliseconds: drag != null ? 70 : 320),
                curve: drag != null ? Curves.linear : Curves.easeOutBack,
                builder: (context, pf, _) => TweenAnimationBuilder<double>(
                  tween: Tween(end: _vsDetailPick == null ? 0.0 : 1.0),
                  duration:
                      Duration(milliseconds: _vsDetailPick == null ? 180 : 360),
                  curve: _vsDetailPick == null
                      ? Curves.easeIn
                      : Curves.easeOutBack,
                  builder: (context, ta, _) => CustomPaint(
                    size: Size.infinite,
                    painter: _VsDetailChart(
                      pickF: pf,
                      tipA: ta,
                      values: v.series,
                      values2: dbp,
                      labels: [for (var i = 0; i < n; i++) f(v.series[i])],
                      labels2: dbp == null ? null : [for (final x in dbp) f(x)],
                      times: [
                        for (var i = 0; i < n; i++)
                          i < ts.length ? _clock(ts[i]) : ''
                      ],
                      lo: lo,
                      hi: hi,
                      // SpO₂ ไม่มีเพดานบน: แถบค่าปกติถึงขอบบนกราฟ
                      openTop: v.label == 'SpO₂',
                      unit: v.unit,
                      pick: _vsDetailPick == null
                          ? null
                          : _vsDetailPick!.clamp(0, n - 1),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  /// ภาพประกอบ ghost ของค่านั้น: มุมขวาล่างการ์ด ล้นขอบขวาและล่างมาก ๆ
  /// ไอคอน 2.5D (Figma 1235-123) ตัดแผ่นหกเหลี่ยมออก สีเป็นกรมท่าตามความสว่างเดิม (ไม่ใช้สีที่สื่อความเร่งด่วน)
  /// ค่าผิดปกติ = ชุดโทนแดง (er_vs_icr_*) ชุดเดียวที่มีสี
  /// โปร่งจาง ไม่แย่งสายตาจากตัวเลข · กางการ์ดดูรายละเอียด = จางหาย ไม่ทับกราฟ
  /// ภาพประกอบ 2.5D ของค่านั้น: ค่าผิดปกติ = พาสเทลแดงทึบ + idle color motion · ค่าปกติ = กรมท่าโปร่ง [normalOpacity]
  Widget _vsArtImg(ErVital v, double normalOpacity) {
    final bad = v.color == _red;
    final img = Image.asset(
        'assets/images/er_vs_ic${bad ? 'r' : ''}_${const {
              'HR': 'hr',
              'Pulse': 'hr',
              'PR': 'hr',
              'BP': 'bp',
              'RR': 'rr',
              'BT': 'bt',
              'SpO₂': 'spo2',
              'SpO2': 'spo2',
              'SBP': 'bp',
              'DTX': 'dtx',
              // น้ำหนัก ส่วนสูง (Figma 1359:3) ไม่มีค่าผิดปกติ = ไม่มีไฟล์ icr
              'น้ำหนัก': 'wt',
              'ส่วนสูง': 'ht',
              // ตัวหนังสือ 3D (Blender ผู้ใช้ 2026-12-08) · BSA ไม่มีค่าผิดปกติ = ไม่มีไฟล์ icr
              'BMI': 'bmi',
              'BSA': 'bsa',
            }[v.label] ?? 'hr'}.png',
        // ค่าผิดปกติเท่านั้นที่มีสี: พาสเทลแดงแสดงทึบ (โปร่งแล้วผสมพื้นอุ่นของการ์ด = ชมพูหม่น)
        opacity: AlwaysStoppedAnimation(bad ? 1.0 : normalOpacity),
        filterQuality: FilterQuality.medium);
    return bad ? _VsGhostIdle(child: img) : img;
  }

  Widget _vsGhost(ErVital v) {
    return Positioned(
      right: -16.0,
      bottom: -20.0,
      width: 66.0,
      height: 66.0,
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _vsOpen == v.label ? 0.0 : 1.0,
          duration: const Duration(milliseconds: 200),
          // ค่าผิดปกติ: idle color motion (สีหายใจ + แสงวาบ) · ค่าปกติ = นิ่ง
          child: _vsArtImg(v, 0.15),
        ),
      ),
    );
  }

  Widget _clyVitalTile(ErVital v,
      {ErCase? of,
      bool big = false,
      bool bedCard = false,
      bool compact = false,
      bool fill = false,
      bool chart = true,
      // flat = ไม่มีพื้น/ขอบของตัวเอง (กรอบการ์ดอยู่ที่ตัวห่อ เช่นตารางสัญญาณชีพที่ขยายได้)
      bool flat = false,
      bool reveal = false,
      // ghostArt = ภาพประกอบจาง ๆ ของค่านั้นมุมขวาล่าง (ตารางสัญญาณชีพหน้าผู้ป่วย)
      bool ghostArt = false,
      // bentoHead = เหรียญเตือนต่อท้ายชื่อ · การเปลี่ยนแปลงมุมขวาบน (ตารางสัญญาณชีพหน้าผู้ป่วย)
      bool bentoHead = false}) {
    final n = v.series.length;
    final ts = (of ?? _case).times;
    // การ์ดบนฉากเตียง: ค่าล่าสุดเสมอ (ไม่ตามรอบที่เลือกดูในหน้าผู้ป่วย) ทุกใบหน้าตาเหมือนกัน
    final pick = bedCard ? n - 1 : (_vsPick[v.label] ?? n - 1).clamp(0, n - 1);
    final latest = pick == n - 1;
    final bad = v.color == _red;
    String timeAt(int i) => i < ts.length ? ts[i] : '';
    void choose(double dx, double w) {
      final i = (dx / w * n).floor().clamp(0, n - 1);
      if (i != _vsPick[v.label]) setState(() => _vsPick[v.label] = i);
    }

    // Material 3: ค่าผิดปกติ = error container (แดงอ่อน) ตัวเลข/กราฟสีแดง
    // ค่าปกติ = surface container (เทาอ่อน) ไม่มีเส้นขอบ
    // ป้ายชื่อ/เวลาไม่แดง (แดงเฉพาะตัวเลขกับกราฟ) ลดพื้นที่สีแดง
    // ผิดปกติแบบการ์ดผลแล็บ: การ์ดขาว ไล่สีส้มจางจากขอบบน · เหรียญเตือนหน้าชื่อ · ค่า/กราฟส้ม
    // footer = ป้าย "ค่าปกติ" ซ้าย ช่วงค่าขวา
    // ช่วงค่าปกติ (ผู้ใหญ่ · ชุดเดียวกับ [_vsRefOf]) แสดงใน footer ของการ์ด
    final ref = switch (v.label) {
      'HR' || 'Pulse' || 'PR' => '60–100',
      'BP' => '90–139/60–89',
      'SBP' => '90–139',
      'RR' => '12–20',
      'BT' => '36.5–37.5',
      'SpO₂' || 'SpO2' => '≥ 92',
      'DTX' => '70–140',
      _ => null,
    };
    // ผิดปกติ = แดง (กฎสีของแอป: แดงเฉพาะค่าผิดปกติ) + เหรียญสามเหลี่ยม · ปกติ = เหรียญ ✓
    final hot = _vsHot;
    final fillC = (bad ? hot : _blue).withValues(alpha: 0.14);
    // เหรียญเตือน 2.5D เฉพาะค่าผิดปกติ (การ์ดผังเตียงไม่มี: มุมนั้นเป็นปุ่ม ‹ ›)
    // bedCard + bentoHead = ไทล์นอกหน้าผู้ป่วย (เช่น การ์ดแนวโน้มหน้าภาพรวม): ค่าล่าสุดเสมอ แต่มีเหรียญเหมือนเดิม
    final coinOn =
        ref != null && v.display != '—' && (!bedCard || bentoHead) && bad;
    // กราฟเต็มการ์ด: หัว/ค่ามี padding · กราฟ + เวลาชิดขอบซ้ายขวาล่าง
    return Container(
      clipBehavior: flat ? Clip.none : Clip.antiAlias,
      decoration: flat
          ? null
          : BoxDecoration(
              // แบบการ์ดหน้าคัดกรอง: ขาว ขอบเทา มุม 12 · ย้อนดูรอบเก่า = ขอบสี
              // ค่าผิดปกติ = แดงทึบ ตัวอักษร/กราฟขาว (แบบการ์ดหน้าคัดกรอง)
              color: _panel,
              gradient: bad
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      // สีทึบ (ส้มอ่อน → ขาว): ไล่สีโปร่งทำให้พื้นม่วงฟ้าของการ์ดใหญ่ทะลุขึ้นมา ดูเทาหม่น
                      colors: [Color(0xFFFFF6F5), Colors.white],
                      stops: [0.0, 0.5])
                  : null,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                  color: latest ? const Color(0xFFDADCE0) : _blue,
                  width: latest ? 0.5 : 2.0),
            ),
      child:
          Stack(fit: StackFit.passthrough, clipBehavior: Clip.none, children: [
        if (ghostArt) _vsGhost(v),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // หัวการ์ดแบบหน้าคัดกรอง: ชื่อ + ค่าปกติจาง · ค่าใหญ่ · ชื่อไทย + เวลา | ไอคอนวงกลมขวาบน
            _vsHead(
              !chart && fill,
              Padding(
                padding: EdgeInsets.fromLTRB(
                    16.0, 14.0, 12.0, !chart && fill ? 14.0 : 0.0),
                child: Stack(fit: StackFit.passthrough, children: [
                  Row(
                      crossAxisAlignment: !chart && fill
                          ? CrossAxisAlignment.stretch
                          : CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                              mainAxisAlignment: !chart && fill
                                  ? MainAxisAlignment.spaceBetween
                                  : MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // bento: ชื่อ (ตัด … เมื่อแคบ) + เหรียญเตือนต่อท้าย · badge การเปลี่ยนแปลงชิดขวา
                                // แคบมาก = ซ่อน badge (ชื่อกับเหรียญสำคัญกว่า)
                                if (bentoHead)
                                  LayoutBuilder(builder: (context, box) {
                                    final badge = pick > 0 &&
                                        (bedCard || _vsOpen != v.label) &&
                                        box.maxWidth >= 120.0;
                                    return Row(children: [
                                      Expanded(
                                        child: Row(children: [
                                          Flexible(
                                              child: Text.rich(
                                            TextSpan(children: [
                                              TextSpan(
                                                  text: v.label == 'Pulse'
                                                      ? 'PR'
                                                      : v.label,
                                                  style: _t(15.0,
                                                      color: _inkTitle,
                                                      weight: FontWeight.w600)),
                                              // เวลาที่วัด (ของรอบที่ดู) ต่อท้ายชื่อ · แสดงเฉพาะตอนย้อนดูรอบเก่า

                                              // (รอบล่าสุด = เวลาอยู่ที่หัวการ์ดสัญญาณชีพแล้ว ไม่ซ้ำทุกใบ)

                                              if (n > 1 && !latest)
                                                TextSpan(
                                                    text:
                                                        '   ${_ago(timeAt(pick))}',
                                                    style: _t(11.0,
                                                        color: latest
                                                            ? _ink3
                                                            : _blue,
                                                        weight:
                                                            FontWeight.w500)),
                                            ]),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          )),
                                          if (coinOn) ...[
                                            const SizedBox(width: 6.0),
                                            SizedBox.square(
                                              dimension: 19.0,
                                              child:
                                                  FittedBox(child: _vsBadCoin),
                                            ),
                                          ],
                                        ]),
                                      ),
                                      if (badge) ...[
                                        const SizedBox(width: 6.0),
                                        // ทรงเดียวกับป้ายสถานะ (pill) พื้นเทาอ่อน ไม่ใช้สีบอกดี/แย่
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8.0, vertical: 2.0),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F2F4),
                                            borderRadius:
                                                BorderRadius.circular(100.0),
                                          ),
                                          child: _vsDeltaChip(v.series[0],
                                              v.series[pick], _ink2),
                                        ),
                                      ],
                                    ]);
                                  })
                                else
                                  Row(children: [
                                    Expanded(
                                        child: Text.rich(
                                      TextSpan(children: [
                                        TextSpan(
                                            text: v.label == 'Pulse'
                                                ? 'PR'
                                                : v.label,
                                            style: _t(15.0,
                                                color: _inkTitle,
                                                weight: FontWeight.w600)),
                                        // เวลาที่วัด (ของรอบที่ดู) ต่อท้ายชื่อ · แสดงเฉพาะตอนย้อนดูรอบเก่า

                                        // (รอบล่าสุด = เวลาอยู่ที่หัวการ์ดสัญญาณชีพแล้ว ไม่ซ้ำทุกใบ)

                                        if (n > 1 && !latest)
                                          TextSpan(
                                              text: '   ${_ago(timeAt(pick))}',
                                              style: _t(11.0,
                                                  color: latest ? _ink3 : _blue,
                                                  weight: FontWeight.w500)),
                                      ]),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    )),
                                    // เว้นที่ให้เหรียญมุมขวาบน
                                    const SizedBox(width: 26.0),
                                  ]),
                                const SizedBox(height: 6.0),
                                // ค่าตัวเลขขนาดเท่ากันทุกการ์ด: ที่ไม่พอ = ตัดหน่วยก่อน แล้วตัดตัวเปลี่ยนแปลง
                                // (BP "88/56 mmHg ↓24" ยาวกว่าเพื่อน เดิมย่อทั้งแถวจนตัวเล็ก)
                                LayoutBuilder(builder: (context, box) {
                                  final val = latest
                                      ? (v.display ?? _vsValue(v, pick, of))
                                      : _vsValue(v, pick, of);
                                  final valSt = _num(compact ? 22.0 : 26.0,
                                      color: bad ? hot : _inkTitle,
                                      weight: FontWeight.w700);
                                  final unitSt = _t(12.0, color: _ink3);
                                  final sc = MediaQuery.textScalerOf(context);
                                  double tw(String t, TextStyle st) =>
                                      (TextPainter(
                                              text:
                                                  TextSpan(text: t, style: st),
                                              textDirection: TextDirection.ltr,
                                              textScaler: sc)
                                            ..layout())
                                          .width;
                                  final d = pick > 0
                                      ? (v.series[pick] - v.series[0]).abs()
                                      : 0.0;
                                  final vw = tw(val, valSt);
                                  final uw = 4.0 + tw(v.unit, unitSt);
                                  // ความกว้างจริงของชิปเปลี่ยนแปลง (ข้อความเดียวกับ _vsDeltaChip)
                                  final dTxt = d < 0.05
                                      ? 'คงที่'
                                      : d < 10 && d != d.roundToDouble()
                                          ? d.toStringAsFixed(1)
                                          : d.round().toString();
                                  final dw = pick > 0
                                      ? 8.0 +
                                          (d < 0.05 ? 0.0 : 15.0) +
                                          tw(
                                              dTxt,
                                              d < 0.05
                                                  ? _t(12.0,
                                                      weight: FontWeight.w700)
                                                  : _num(12.0,
                                                      weight: FontWeight.w700))
                                      : 0.0;
                                  final room = box.maxWidth;
                                  final showDelta = !bentoHead &&
                                      pick > 0 &&
                                      (vw + dw <= room || vw + uw + dw <= room);
                                  final showUnit =
                                      vw + uw + (showDelta ? dw : 0.0) <= room;
                                  return FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(val, style: valSt),
                                          if (showUnit) ...[
                                            const SizedBox(width: 4.0),
                                            Text(v.unit, style: unitSt),
                                          ],
                                          // เปลี่ยนจากรอบแรก (แรกรับ) ถึงรอบที่ดู: ไอคอนลูกศร + ค่าที่เปลี่ยน
                                          if (showDelta) ...[
                                            const SizedBox(width: 8.0),
                                            _vsDeltaChip(v.series[0],
                                                v.series[pick], _ink2),
                                          ],
                                        ]),
                                  );
                                }),
                                // ไม่แสดงช่วงค่าปกติในการ์ด (เอาออก 2026-11-17) เหรียญกับสีค่าบอกสถานะพอ
                              ]),
                        ),
                      ]),
                  // เหรียญเตือน 2.5D มุมขวาบนเฉพาะค่าผิดปกติ · ค่าปกติ/ยังไม่มีค่า = ไม่มีเหรียญ
                  // การ์ดผังเตียง: มุมนี้เป็นปุ่ม ‹ ›
                  if (coinOn && !bentoHead)
                    Positioned(
                      top: 0.0,
                      right: 0.0,
                      child: SizedBox.square(
                        dimension: 19.0,
                        child: FittedBox(child: _vsBadCoin),
                      ),
                    ),
                  // การ์ดที่กางอยู่ (bento): ป้ายสถานะเทียบค่าปกติ หน้าเหรียญสถานะ
                  if (flat && _vsOpen == v.label && v.display != '—')
                    Positioned(
                      top: 0.0,
                      right: bad && !bentoHead ? 27.0 : 0.0,
                      child: _vsStatusBadge(v),
                    ),
                ]),
              ),
            ),
            // chart: false = การ์ดแค่ค่า (bento) · แตะเพื่อดูกราฟ
            if (!chart && !fill) const SizedBox(height: 14.0),
            if (chart) const SizedBox(height: 2.0),
            if (chart)
              _vsFlex(fill, LayoutBuilder(builder: (context, box) {
                final w = box.maxWidth;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => choose(d.localPosition.dx, w),
                  onHorizontalDragUpdate: (d) => choose(d.localPosition.dx, w),
                  onDoubleTap: () => setState(() => _vsPick.remove(v.label)),
                  child: Column(children: [
                    // กราฟเส้น: จุดทุกรอบ + ค่ากำกับ · รอบที่เลือก = จุดใหญ่
                    _vsGraphBox(
                      fill: fill,
                      // สูงพอให้ค่ากำกับบน/ล่างเส้น (BP สองเส้น) ไม่เบียดกัน
                      height: big ? 80.0 : 52.0,
                      child: TweenAnimationBuilder<double>(
                        // reveal: เส้นกราฟค่อย ๆ วาดจากซ้ายไปขวาตอนเปิด preview
                        tween: Tween(begin: reveal ? 0.0 : 1.0, end: 1.0),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (context, k, child) =>
                            ClipRect(clipper: _RevealClip(k), child: child),
                        child: CustomPaint(
                          painter: _VsSpark(
                            values: v.series,
                            // BP: เส้นตัวล่าง (diastolic) คู่กับตัวบน
                            values2:
                                v.unit == 'mmHg' ? (of ?? _case).dbp : null,
                            labels: [
                              for (var i = 0; i < n; i++)
                                v.unit == 'mmHg'
                                    ? v.series[i].round().toString()
                                    : _vsValue(v, i, of),
                            ],
                            pick: pick,
                            ink: bad ? hot : _blue,
                            faint: _ink3,
                            fill: fillC,
                            // trend แบบเรียบ: เส้นโค้ง + พื้นไล่จาง จุดเดียวที่รอบที่เลือก
                            clean: true,
                            // preview (แตะการ์ด): ป้ายค่าทุกจุด + เวลาวัด
                            allLabels: reveal,
                            times: [for (var i = 0; i < n; i++) timeAt(i)],
                          ),
                        ),
                      ),
                    ),
                  ]),
                );
              })),
          ],
        ),
      ]),
    );
  }

  /// การเปลี่ยนแปลง: ไอคอนลูกศรขึ้น/ลง + ค่า · ไม่เปลี่ยน = "คงที่"
  Widget _vsDeltaChip(double from, double to, Color c) {
    final d = to - from;
    if (d.abs() < 0.05) {
      return Text('คงที่', style: _t(12.0, color: c, weight: FontWeight.w700));
    }
    final v = d.abs() < 10 && d != d.roundToDouble()
        ? d.abs().toStringAsFixed(1)
        : d.abs().round().toString();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      // ลูกศรแนวโน้ม (เส้นกราฟขึ้น/ลง) แทนลูกศรตรง
      Icon(d > 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
          size: 16.0, color: c),
      const SizedBox(width: 3.0),
      Text(v, style: _num(12.0, color: c, weight: FontWeight.w700)),
    ]);
  }

  /// หัวการ์ด: การ์ดค่าอย่างเดียวที่สูงตายตัว = ยืดเต็มการ์ด (ค่าชิดล่าง)
  Widget _vsHead(bool expand, Widget child) =>
      expand ? Expanded(child: child) : child;

  /// fill = การ์ดสูงตายตัว (bento): ส่วนกราฟยืดเต็มที่เหลือ
  Widget _vsFlex(bool fill, Widget child) =>
      fill ? Expanded(child: child) : child;
  Widget _vsGraphBox(
          {required bool fill,
          required double height,
          required Widget child}) =>
      fill
          ? Expanded(child: SizedBox(width: double.infinity, child: child))
          : SizedBox(height: height, width: double.infinity, child: child);

  /// ไอคอนค่า V/S ชุดเดียวกับการ์ดหน้าคัดกรอง: BP/PR = ภาพประกอบ Figma
  /// ค่าอื่น = ไอคอนในวงกลมพื้นอ่อน (ผิดปกติ = แดงอ่อน)
  /// แถวรายการที่แตะได้ (ภาษาเดียวกับแถว V/S ในซักประวัติ = หน้าตั้งค่า Google):
  /// เส้นคั่นบน (ยกเว้นแถวแรก) · ไอคอนวง · ชื่อ + ป้ายเล็ก · บรรทัดสถานะ · ลูกศรขวา
  /// ใช้กับทุก list ที่แตะได้ ให้หน้าตาเหมือนกันทั้งแอป
  Widget _gListRow({
    Widget? lead,
    required String title,
    String? note,
    // ป้ายเล็กพื้นเทาหลังชื่อ (เช่น "ถ้ามี" ช่องไม่บังคับ)
    String? badge,
    Color noteColor = _ink3,
    required String sub,
    Color subColor = _ink3,
    VoidCallback? onTap,
    bool first = false,
    bool compact = false,
    bool dim = false,
    Widget? trail,
    double inset = 0.0,
    int? titleLines,
    int? subLines,
    bool alignTop = false,
    Widget? top,
    // บรรทัดรองแบบภาพ (เช่น แถบรอบของคำสั่ง) แทนข้อความ [sub]
    Widget? subRow,
  }) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        if (!first)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: const Divider(
                height: 1.0, thickness: 1.0, color: Color(0xFFE8EAED)),
          ),
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                inset, compact ? 8.0 : 12.0, inset, compact ? 8.0 : 12.0),
            child: Row(
                crossAxisAlignment: alignTop
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  if (lead != null) ...[
                    lead,
                    SizedBox(width: compact ? 10.0 : 14.0),
                  ],
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // ป้ายเหนือชื่อ (เช่น รหัส ICD-10)
                          // ป้ายเหนือชื่อ หรือแทนบรรทัดชื่อทั้งบรรทัด (title ว่าง)
                          if (top != null) top,
                          if (top != null && title.isNotEmpty)
                            const SizedBox(height: 4.0),
                          if (title.isNotEmpty)
                            Text.rich(
                              TextSpan(children: [
                                TextSpan(
                                    text: title,
                                    style: _t(compact ? 13.0 : 14.5,
                                        color: dim ? _ink3 : _inkTitle,
                                        weight: FontWeight.w500)),
                                if (note != null)
                                  TextSpan(
                                      text: '  $note',
                                      style: _t(compact ? 11.0 : 12.0,
                                          color: noteColor,
                                          weight: noteColor == _ink3
                                              ? FontWeight.w500
                                              : FontWeight.w700)),
                                if (badge != null)
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Container(
                                      margin: const EdgeInsets.only(left: 8.0),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6.0, vertical: 1.0),
                                      decoration: BoxDecoration(
                                        color: _panelSoft,
                                        borderRadius:
                                            BorderRadius.circular(6.0),
                                      ),
                                      child: Text(badge,
                                          style: _t(11.5,
                                              color: _ink2,
                                              weight: FontWeight.w600)),
                                    ),
                                  ),
                              ]),
                              maxLines: titleLines ?? (compact ? 1 : 3),
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (subRow != null) ...[
                            const SizedBox(height: 6.0),
                            subRow,
                          ] else if (sub.isNotEmpty) ...[
                            SizedBox(height: compact ? 1.0 : 2.0),
                            Text(sub,
                                maxLines: subLines ?? (compact ? 1 : 2),
                                overflow: TextOverflow.ellipsis,
                                style: _t(compact ? 11.5 : 13.0,
                                    color: subColor, weight: FontWeight.w500)),
                          ],
                        ]),
                  ),
                  const SizedBox(width: 8.0),
                  trail ??
                      (onTap == null
                          ? const SizedBox.shrink()
                          : Icon(Icons.chevron_right_rounded,
                              size: compact ? 20.0 : 22.0, color: _ink3)),
                ]),
          ),
        ),
      ]);

  /// ไอคอนวงหน้าแถว (โทนตามสถานะ: กรมท่า = รอ · เขียว = เสร็จ · แดง = ผิดปกติ/ด่วน)
  Widget _gLead(IconData icon, {Color tone = _blue, double size = 40.0}) =>
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: tone.withValues(alpha: tone == _blue ? 0.08 : 0.12),
            shape: BoxShape.circle),
        child: Icon(icon, size: size * 0.5, color: tone),
      );

  /// art: false = ไอคอนในวงแบบเดียวกันทุกค่า (ไม่ใช้ภาพประกอบของ BP/BT/HR)
  Widget _vsBadge(String label, bool bad,
      {double size = 28.0, bool art = true}) {
    final img = !art
        ? null
        : switch (label) {
            'BP' => 'assets/images/er_vs_bp.png',
            // BT: ภาพชุดเดียวกับ BP/HR (Figma 414:55)
            'BT' => 'assets/images/er_vs_bt3d.png',
            'HR' || 'Pulse' || 'PR' => 'assets/images/er_vs_pr.png',
            _ => null,
          };
    if (img != null) {
      return SizedBox(
        width: size,
        height: size,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: 0.0,
            bottom: 0.0,
            width: label == 'BP' ? size : size * 0.895,
            height: label == 'BP' ? size : size * 0.895,
            child: DecoratedBox(
              decoration: BoxDecoration(
                  // บนการ์ดแดงทึบ: วงสีแดงเข้มกว่าการ์ด (เหมือนหน้าคัดกรอง)
                  color: bad
                      ? Color.lerp(_vsHot, Colors.black, 0.22)!
                      : const Color(0xFFEDEDF0),
                  shape: BoxShape.circle),
            ),
          ),
          Positioned.fill(child: Image.asset(img)),
        ]),
      );
    }
    const icons = {
      'HR': Icons.favorite_rounded,
      'Pulse': Icons.favorite_rounded,
      'PR': Icons.favorite_rounded,
      'BP': Icons.speed_rounded,
      'RR': Icons.air_rounded,
      'BT': Icons.thermostat_rounded,
      'SpO₂': Icons.water_drop_rounded,
      'SpO2': Icons.water_drop_rounded,
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bad
            ? Color.lerp(_red, Colors.black, 0.22)!
            : _blue.withValues(alpha: 0.08),
        shape: BoxShape.circle,
      ),
      child: Icon(icons[label] ?? Icons.favorite_rounded,
          size: size * 0.55, color: bad ? Colors.white : _blue),
    );
  }

  Widget _clyEmpty(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10.0),
        child: Text(text, style: _t(11.0, color: _ink3)),
      );

  /// กริด 3 คอลัมน์ การ์ดในแถวเดียวกันสูงเท่ากัน
  /// grid คอลัมน์เท่ากัน ช่องสูงเท่ากันในแถว · minW > 0 = responsive:
  /// จำนวนคอลัมน์ลดตามความกว้างแผง (ช่องไม่แคบกว่า minW) สูงสุด per คอลัมน์
  /// equal = false: ไม่ยืดช่องให้สูงเท่ากัน (ช่องที่มี LayoutBuilder ข้างใน
  /// วัด intrinsic height ไม่ได้ เช่น tile สัญญาณชีพที่มีกราฟ)
  Widget _clyCardGrid(List<Widget> items,
      {int per = 3, double gap = 8.0, double minW = 0.0, bool equal = true}) {
    Widget row(int i, int n) => Row(
          crossAxisAlignment:
              equal ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
          children: [
            for (var j = i; j < i + n; j++) ...[
              if (j > i) SizedBox(width: gap),
              Expanded(
                  child: j < items.length ? items[j] : const SizedBox.shrink()),
            ],
          ],
        );
    Widget rows(int n) => Column(children: [
          for (var i = 0; i < items.length; i += n)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0.0 : gap),
              child: equal ? IntrinsicHeight(child: row(i, n)) : row(i, n),
            ),
        ]);
    if (minW <= 0.0) return rows(per);
    return LayoutBuilder(
        builder: (context, box) =>
            rows(((box.maxWidth + gap) / (minW + gap)).floor().clamp(1, per)));
  }
}

/// กราฟเส้นสัญญาณชีพในการ์ด: แบ่งช่องเท่ากันตามจำนวนรอบ (ตรงกับแถวเวลาใต้กราฟ)
/// พื้นใต้เส้นไล่จาง · จุดทุกรอบ + ค่ากำกับเหนือจุด · รอบที่เลือกจุดใหญ่ตัวหนา
/// values2 = เส้นที่สอง (BP ตัวล่าง) ค่ากำกับอยู่ใต้จุด
class _VsSpark extends CustomPainter {
  _VsSpark({
    required this.values,
    required this.labels,
    required this.pick,
    required this.ink,
    required this.faint,
    required this.fill,
    this.values2,
    this.clean = false,
    this.allLabels = false,
    this.times = const [],
    this.tagSize = 9.5,
    this.topPad,
  }) : ref = null;

  /// ระยะเว้นบนเส้น (แทนค่าเริ่มต้นที่เผื่อป้ายค่า) · ช่องเล็กที่ไม่มีป้ายค่าใช้น้อยลงให้เส้นไม่แบน
  final double? topPad;

  /// ขนาดค่ากำกับในโหมดเรียบ (จุดที่เลือก +1) · ตารางเวลาแท็บสัญญาณชีพใช้ใหญ่กว่าในการ์ด
  final double tagSize;

  /// ป้ายค่าทุกจุด + เวลาที่วัดใต้แต่ละจุด (preview กราฟ)
  final bool allLabels;
  final List<String> times;

  /// ช่วงค่าปกติ (ref) ของเส้นหลัก: วาดเป็นแถบขอบเส้นประ (โหมดเรียบ)
  final (double, double)? ref;

  /// โหมดเรียบแบบ Google: ไม่มีป้ายค่า ไม่มีจุดทุกรอบ (จุดเฉพาะรอบที่เลือก)
  final bool clean;
  final List<double> values;
  final List<String> labels;
  final int pick;
  final Color ink;
  final Color faint;
  final Color fill;
  final List<double>? values2;

  /// เส้นโค้ง monotone (Fritsch–Carlson) ผ่านทุกจุด ต่อปลายถึงขอบตามความชัน
  static (Path, List<Offset>) _curve(List<Offset> pts, Size size, double top) {
    final n = pts.length;
    double edgeY(Offset a, Offset b, double x) {
      if ((b.dx - a.dx).abs() < 0.01) return a.dy;
      final y = a.dy + (b.dy - a.dy) * (x - a.dx) / (b.dx - a.dx);
      return y.clamp(top, size.height - 1.0);
    }

    final left = Offset(0.0, n > 1 ? edgeY(pts[0], pts[1], 0.0) : pts[0].dy);
    final right = Offset(size.width,
        n > 1 ? edgeY(pts[n - 2], pts[n - 1], size.width) : pts[0].dy);
    final c = [left, ...pts, right];
    final m = c.length;
    final d = [
      for (var i = 0; i < m - 1; i++)
        (c[i + 1].dy - c[i].dy) / (c[i + 1].dx - c[i].dx)
    ];
    final t = List<double>.filled(m, 0.0);
    t[0] = d[0];
    t[m - 1] = d[m - 2];
    for (var i = 1; i < m - 1; i++) {
      t[i] = d[i - 1] * d[i] <= 0 ? 0.0 : (d[i - 1] + d[i]) / 2;
    }
    for (var i = 0; i < m - 1; i++) {
      if (d[i] == 0) {
        t[i] = 0.0;
        t[i + 1] = 0.0;
        continue;
      }
      final a0 = t[i] / d[i], b0 = t[i + 1] / d[i];
      final h = a0 * a0 + b0 * b0;
      if (h > 9.0) {
        final k = 3.0 / math.sqrt(h);
        t[i] = k * a0 * d[i];
        t[i + 1] = k * b0 * d[i];
      }
    }
    final line = Path()..moveTo(c[0].dx, c[0].dy);
    for (var i = 0; i < m - 1; i++) {
      final dx = (c[i + 1].dx - c[i].dx) / 3;
      line.cubicTo(c[i].dx + dx, c[i].dy + t[i] * dx, c[i + 1].dx - dx,
          c[i + 1].dy - t[i + 1] * dx, c[i + 1].dx, c[i + 1].dy);
    }
    return (line, c);
  }

  TextPainter _labelTp(String s, bool on, double cw) => TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            fontFamily: _fontFam,
            fontFamilyFallback: _fontFb,
            fontSize: on ? 9.0 : 8.0,
            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            color: on ? ink : faint,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: math.max(cw + 6.0, 40.0));

  /// ค่ากำกับจุด: จุดเว้นจุด (ล่าสุดเสมอ) + จุดที่เลือก · ไม่ให้เบียดกัน
  /// ป้ายที่จะทับป้ายที่วาดแล้ว (ห่างไม่ถึง 4) ข้ามไป · ป้ายไม่ล้นขอบการ์ด
  void _labels(
      Canvas canvas, Size size, List<String> text, List<Offset> pts, double cw,
      {bool below = false}) {
    final n = pts.length;
    // จุดเว้นจุด นับจากล่าสุดย้อนหลัง (ล่าสุดมีป้ายเสมอ) + จุดที่เลือก
    final order = <int>[
      if (pick >= 0 && pick < n) pick,
      for (var i = n - 1; i >= 0; i -= 2) i,
    ];
    final used = <Rect>[];
    for (final i in {...order}) {
      final on = i == pick;
      final tp = _labelTp(text[i], on, cw);
      final x = (pts[i].dx - tp.width / 2)
          .clamp(0.0, math.max(0.0, size.width - tp.width))
          .toDouble();
      final y =
          below ? pts[i].dy + 7.0 : math.max(0.0, pts[i].dy - 8.0 - tp.height);
      final r = Rect.fromLTWH(x, y, tp.width, tp.height);
      if (used.any((u) => u.inflate(4.0).overlaps(r))) continue;
      used.add(r);
      tp.paint(canvas, r.topLeft);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    if (n == 0) return;
    final two = values2 != null && values2!.length == n;
    // สองเส้น: เว้นล่างให้ค่ากำกับใต้เส้นล่าง
    // เว้นบน/ล่างให้ป้ายที่ห่างจากจุด 8
    final top = topPad ?? (clean ? 22.0 : 17.0),
        bottom = clean ? (two ? 20.0 : 8.0) : (two ? 18.0 : 4.0);
    final all = [...values, if (two) ...values2!];
    final hi = all.reduce(math.max), lo = all.reduce(math.min);
    final span = hi - lo == 0 ? 1.0 : hi - lo;
    final cw = size.width / n;
    Offset at(double v, int i) => Offset(
        cw * (i + 0.5),
        hi == lo
            ? (top + size.height - bottom) / 2
            : top + (size.height - top - bottom) * (1 - (v - lo) / span));
    // มีช่วงค่าปกติ = กราฟแถบ ref · ไม่มี = เส้นโค้งเรียบ (ด้านล่าง)
    if (clean && ref != null) {
      _refChart(canvas, size, n, two);
      return;
    }
    final pts = [for (var i = 0; i < n; i++) at(values[i], i)];
    final (line, chain) = _curve(pts, size, top);
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0.0, size.height)
      ..close();
    // ไล่จากสีเต็มที่จุดสูงสุดของเส้น ลงไปโปร่งใสที่ขอบล่าง
    final topY = chain.map((p) => p.dy).reduce(math.min);
    canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [fill, fill.withValues(alpha: 0.0)],
          ).createShader(Rect.fromLTRB(0.0, topY, size.width, size.height)));
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = clean ? 2.2 : 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(line, stroke);
    List<Offset> pts2 = const [];
    if (two) {
      pts2 = [for (var i = 0; i < n; i++) at(values2![i], i)];
      final (line2, _) = _curve(pts2, size, top);
      canvas.drawPath(
          line2,
          stroke
            ..color = ink.withValues(alpha: 0.6)
            ..strokeWidth = 1.4);
    }
    void dot(Offset p, bool on) {
      canvas.drawCircle(p, on ? 3.6 : 2.2, Paint()..color = ink);
      if (on) {
        canvas.drawCircle(
            p,
            3.6,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2);
      }
    }

    if (clean) {
      // จุดรอบแรก (เล็ก) + รอบที่เลือก (ใหญ่) พร้อมค่ากำกับ ให้เห็นว่าเปลี่ยนจากเท่าไรเป็นเท่าไร
      final k = (pick >= 0 && pick < n) ? pick : n - 1;
      final keep = allLabels ? {for (var i = 0; i < n; i++) i} : {0, k};
      for (final i in keep) {
        dot(pts[i], i == k);
        if (two) dot(pts2[i], i == k);
      }
      void tag(String t, Offset p, {bool below = false, bool strong = false}) {
        final tp = TextPainter(
          text: TextSpan(
              text: t,
              style: TextStyle(
                  fontFamily: _fontFam,
                  fontSize: strong ? tagSize + 1.0 : tagSize,
                  fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
                  color: strong ? ink : faint)),
          textDirection: TextDirection.ltr,
        )..layout();
        final x = (p.dx - tp.width / 2).clamp(2.0, size.width - tp.width - 2.0);
        final y = below
            ? math.min(size.height - tp.height, p.dy + 5.0)
            : math.max(0.0, p.dy - tp.height - 5.0);
        tp.paint(canvas, Offset(x, y));
      }

      for (final i in keep) {
        tag(labels[i], pts[i], strong: i == k);
        if (two) {
          tag(values2![i].round().toString(), pts2[i],
              below: true, strong: i == k);
        }
      }
      // เวลาที่วัดชิดขอบล่างใต้แต่ละจุด (preview)
      if (allLabels && times.isNotEmpty) {
        for (var i = 0; i < n && i < times.length; i++) {
          if (times[i].isEmpty) continue;
          final tp = TextPainter(
            text: TextSpan(
                text: times[i],
                style: TextStyle(
                    fontFamily: _fontFam,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: faint)),
            textDirection: TextDirection.ltr,
          )..layout();
          final x = (pts[i].dx - tp.width / 2)
              .clamp(2.0, size.width - tp.width - 2.0);
          tp.paint(canvas, Offset(x, size.height - tp.height - 2.0));
        }
      }
      return;
    }
    for (var i = 0; i < n; i++) {
      dot(pts[i], i == pick);
      if (two) dot(pts2[i], i == pick);
    }
    _labels(canvas, size, labels, pts, cw);
    if (two) {
      _labels(canvas, size, [for (final v in values2!) v.round().toString()],
          pts2, cw,
          below: true);
    }
  }

  /// กราฟแบบเรียบ: แถบช่วงค่าปกติ (ref) ขอบเส้นประ + ค่าขอบช่วงกำกับขวา
  /// เส้นข้อมูลทึบ จุดทุกรอบ · จุดที่หลุดช่วงปกติเป็นแดง · จุดที่เลือกใหญ่
  /// BP: เส้นตัวบนเทียบช่วงปกติตัวบน + เส้นตัวล่างจาง
  void _refChart(Canvas canvas, Size size, int n, bool two) {
    const labelW = 26.0, top = 8.0, bottom = 8.0;
    final w = size.width - labelW;
    final all = [
      ...values,
      if (two) ...values2!,
      if (ref != null) ...[ref!.$1, ref!.$2],
    ];
    final hi = all.reduce(math.max), lo = all.reduce(math.min);
    final span = hi - lo == 0 ? 1.0 : hi - lo;
    double y(double v) =>
        top + (size.height - top - bottom) * (1 - (v - lo) / span);
    final cw = w / n;
    Offset at(double v, int i) => Offset(cw * (i + 0.5), y(v));
    const okC = Color(0xFF001B7C), badC = Color(0xFFD93025);
    // แถบค่าปกติ
    if (ref != null) {
      final r = Rect.fromLTRB(0.0, y(ref!.$2), w, y(ref!.$1));
      canvas.drawRect(r, Paint()..color = okC.withValues(alpha: 0.06));
      final dash = Paint()
        ..color = const Color(0xFF9AA0A6)
        ..strokeWidth = 1.0;
      for (final yy in [r.top, r.bottom]) {
        for (var x = 0.0; x < w; x += 6.0) {
          canvas.drawLine(
              Offset(x, yy), Offset(math.min(x + 3.0, w), yy), dash);
        }
      }
      void tag(double v, double yy) {
        final tp = TextPainter(
          text: TextSpan(
              text: v == v.roundToDouble() ? '${v.toInt()}' : '$v',
              style: TextStyle(
                  fontFamily: _fontFam,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF80868B))),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
            canvas,
            Offset(w + 4.0,
                (yy - tp.height / 2).clamp(0.0, size.height - tp.height)));
      }

      tag(ref!.$2, r.top);
      tag(ref!.$1, r.bottom);
    }
    bool out(double v) => ref != null && (v < ref!.$1 || v > ref!.$2);
    void series(List<double> vs, {bool faint = false, bool judge = true}) {
      final pts = [for (var i = 0; i < n; i++) at(vs[i], i)];
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final q in pts.skip(1)) {
        path.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = okC.withValues(alpha: faint ? 0.35 : 0.85)
            ..strokeWidth = faint ? 1.4 : 2.0
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round);
      for (var i = 0; i < n; i++) {
        final on = i == pick;
        final c = judge && out(vs[i]) ? badC : okC;
        final r = on ? 4.0 : (faint ? 2.0 : 2.6);
        canvas.drawCircle(
            pts[i], r, Paint()..color = c.withValues(alpha: faint ? 0.5 : 1.0));
        if (on && !faint) {
          canvas.drawCircle(
              pts[i],
              r,
              Paint()
                ..color = Colors.white
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.4);
        }
      }
    }

    if (two) series(values2!, faint: true, judge: false);
    series(values);
  }

  @override
  bool shouldRepaint(_VsSpark o) =>
      o.pick != pick ||
      o.ink != ink ||
      o.values.join(',') != values.join(',') ||
      o.labels.join(',') != labels.join(',') ||
      (o.values2 ?? const []).join(',') != (values2 ?? const []).join(',');
}

/// ปรากฏทีละชิ้นตอนเปลี่ยนหน้า: จาง + ลอยขึ้น 12px · ชิ้นถัดไปช้ากว่ากัน 45ms
/// สร้างใหม่ทุกครั้งที่เปลี่ยนแท็บ (หน้าอยู่ใต้ KeyedSubtree ของแท็บ)
/// เหรียญสถานะเข้าแบบเดียวกับการ์ดรายการในหน้าคำสั่งแพทย์: โผล่ขึ้นจากล่าง 56 พร้อมหมุนรอบแกน Y
/// 1.5 รอบ แล้วนิ่งที่มุมเอียงปกติ · การ์ดตัดขอบ = เห็นโผล่จากล่าง · ไล่ตามลำดับแถว (เล่นครั้งเดียว)
class _CoinPop extends StatelessWidget {
  const _CoinPop({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final lag = 90 * index.clamp(0, 8);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 900 + lag),
      curve: Interval(lag / (900 + lag), 1.0, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, v, child) => Transform.translate(
        offset: Offset(0.0, (1.0 - v) * 56.0),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.003)
            ..rotateY((1.0 - v) * math.pi * 3.0),
          child: child,
        ),
      ),
    );
  }
}

class _Appear extends StatefulWidget {
  const _Appear({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_Appear> createState() => _AppearState();
}

class _AppearState extends State<_Appear> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360));
  late final Animation<double> _a =
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    // ไม่เกิน 8 ลำดับ: รายการยาว ๆ ไม่ต้องรอนาน
    final delay = 60 + 45 * widget.index.clamp(0, 8);
    Future.delayed(Duration(milliseconds: delay), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  // RepaintBoundary ใต้ transform: เลื่อน/จางเข้าแล้วไม่วาดเนื้อการ์ดใหม่ทุกเฟรม (แค่ย้าย layer)
  Widget build(BuildContext context) => FadeTransition(
        opacity: _a,
        child: AnimatedBuilder(
          animation: _a,
          builder: (context, child) => Transform.translate(
              offset: Offset(0.0, 12.0 * (1.0 - _a.value)), child: child),
          child: RepaintBoundary(child: widget.child),
        ),
      );
}

/// แตะ = แสดง preview ลอยเหนือ child · แตะที่ไหนก็ได้/ออกจากหน้า = ปิด (ไม่ค้าง)
class _VsPeek extends StatefulWidget {
  const _VsPeek({required this.preview, required this.child});

  final Widget Function() preview;
  final Widget child;

  @override
  State<_VsPeek> createState() => _VsPeekState();
}

class _VsPeekState extends State<_VsPeek> {
  OverlayEntry? _entry;

  void _close() {
    _entry?.remove();
    _entry = null;
  }

  void _open() {
    _close();
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    HapticFeedback.mediumImpact();
    final o = box.localToGlobal(Offset.zero);
    final screen = MediaQuery.sizeOf(context);
    const w = 420.0, h = 220.0;
    final left = (o.dx + box.size.width / 2 - w / 2)
        .clamp(12.0, screen.width - w - 12.0);
    final top = (o.dy - h - 8.0).clamp(12.0, screen.height - h - 12.0);
    final preview = widget.preview();
    _entry = OverlayEntry(
      builder: (_) => Stack(children: [
        // แตะที่ไหนก็ได้ = ปิด preview
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            child: const ColoredBox(color: Color(0x14000000)),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          width: w,
          height: h,
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.9, end: 1.0),
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              builder: (context, k, child) => Opacity(
                  opacity: ((k - 0.9) * 10).clamp(0.0, 1.0),
                  child: Transform.scale(scale: k, child: child)),
              child: Material(
                color: Colors.transparent,
                elevation: 12.0,
                shadowColor: const Color(0x330B1B3F),
                borderRadius: BorderRadius.circular(12.0),
                child: preview,
              ),
            ),
          ),
        ),
      ]),
    );
    Overlay.of(context).insert(_entry!);
  }

  @override
  void deactivate() {
    _close();
    super.deactivate();
  }

  @override
  void dispose() {
    _close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: _open,
        child: widget.child,
      );
}

/// ตัดให้เห็นแค่ส่วนซ้าย k (0..1) ของความกว้าง: เส้นกราฟค่อย ๆ วาดจากซ้ายไปขวา
class _RevealClip extends CustomClipper<Rect> {
  const _RevealClip(this.k);
  final double k;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, -20, size.width * k, size.height + 40);

  @override
  bool shouldReclip(_RevealClip old) => old.k != k;
}

/// กราฟเทียบซักประวัติ: ช่องเท่ากันต่อครั้ง · ครั้งที่ไม่ได้วัดเว้นว่าง (เส้นต่อข้ามไป)
/// แถบช่วงค่าปกติขอบเส้นประ · จุดนอกช่วง = แดง · ครั้งล่าสุดที่วัด = จุดใหญ่ขอบขาว
/// values2 = ตัวล่างของ BP (เส้นจาง ค่ากำกับใต้จุด)
class _HxCmpChart extends CustomPainter {
  _HxCmpChart({
    required this.values,
    required this.labels,
    this.values2,
    this.ref,
  });

  final List<double?> values;
  final List<double?>? values2;
  final List<String> labels;
  final (double, double)? ref;

  static const _ok = Color(0xFF001B7C), _bad = Color(0xFFD93025);

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    if (n == 0) return;
    final two = values2 != null;
    const top = 20.0;
    final bottom = two ? 18.0 : 6.0;
    final all = [
      ...values.whereType<double>(),
      if (two) ...values2!.whereType<double>(),
      if (ref != null) ...[ref!.$1, ref!.$2],
    ];
    if (all.isEmpty) return;
    var lo = all.reduce(math.min), hi = all.reduce(math.max);
    final pad = (hi - lo).abs() < 0.01 ? 1.0 : (hi - lo) * 0.08;
    lo -= pad;
    hi += pad;
    final cw = size.width / n;
    double y(double v) =>
        top + (size.height - top - bottom) * (1 - (v - lo) / (hi - lo));
    if (ref != null) {
      final r = Rect.fromLTRB(0.0, y(ref!.$2), size.width, y(ref!.$1));
      canvas.drawRect(r, Paint()..color = _ok.withValues(alpha: 0.05));
      final dash = Paint()
        ..color = const Color(0xFFBDC1C6)
        ..strokeWidth = 1.0;
      for (final yy in [r.top, r.bottom]) {
        for (var x = 0.0; x < size.width; x += 6.0) {
          canvas.drawLine(
              Offset(x, yy), Offset(math.min(x + 3.0, size.width), yy), dash);
        }
      }
    }
    bool out(double v) => ref != null && (v < ref!.$1 || v > ref!.$2);
    final lastI = values.lastIndexWhere((v) => v != null);

    void tag(String t, Offset p, Color c,
        {bool below = false, bool strong = false}) {
      final tp = TextPainter(
        text: TextSpan(
            text: t,
            style: TextStyle(
                fontFamily: _fontFam,
                fontSize: strong ? 11.0 : 10.0,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
                color: c)),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (p.dx - tp.width / 2).clamp(0.0, size.width - tp.width);
      final yy = below
          ? math.min(size.height - tp.height, p.dy + 5.0)
          : math.max(0.0, p.dy - tp.height - 5.0);
      tp.paint(canvas, Offset(x, yy));
    }

    void series(List<double?> vs, {required bool faint}) {
      final pts = <(int, Offset)>[
        for (var i = 0; i < n; i++)
          if (vs[i] case final v?) (i, Offset(cw * (i + 0.5), y(v)))
      ];
      if (pts.isEmpty) return;
      if (pts.length > 1) {
        final path = Path()..moveTo(pts.first.$2.dx, pts.first.$2.dy);
        for (final (_, q) in pts.skip(1)) {
          path.lineTo(q.dx, q.dy);
        }
        canvas.drawPath(
            path,
            Paint()
              ..color = _ok.withValues(alpha: faint ? 0.35 : 0.85)
              ..strokeWidth = faint ? 1.4 : 2.0
              ..style = PaintingStyle.stroke
              ..strokeJoin = StrokeJoin.round
              ..strokeCap = StrokeCap.round);
      }
      for (final (i, p) in pts) {
        final v = vs[i]!;
        final isLast = i == lastI;
        final c = !faint && out(v) ? _bad : _ok;
        final r = faint ? 2.4 : (isLast ? 4.6 : 3.4);
        canvas.drawCircle(
            p, r, Paint()..color = c.withValues(alpha: faint ? 0.5 : 1.0));
        if (isLast && !faint) {
          canvas.drawCircle(
              p,
              r,
              Paint()
                ..color = Colors.white
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.4);
        }
        if (faint) {
          tag(v.round().toString(), p, const Color(0xFF80868B), below: true);
        } else {
          tag(labels[i], p,
              out(v) ? _bad : (isLast ? _ok : const Color(0xFF5F6368)),
              strong: isLast);
        }
      }
    }

    if (two) series(values2!, faint: true);
    series(values, faint: false);
  }

  @override
  bool shouldRepaint(_HxCmpChart o) =>
      o.values.join(',') != values.join(',') ||
      (o.values2 ?? const []).join(',') != (values2 ?? const []).join(',') ||
      o.ref != ref;
}

/// เมนูที่ใช้ไอคอนเส้นจาก Figma (เส้นบางกว่าชุด Phosphor ต้องเพิ่มความหนา)
const Set<String> _figmaRailIcons = {'กิจกรรมพยาบาล'};

/// เมนูรางซ้าย: ไอคอน Phosphor (MIT) แปลงจาก SVG เป็น path 24×24 (M L C Z) · (d, ทึบ?, evenOdd?) · (Regular, Fill)
/// ไม่เลือก = Regular · เลือก = Fill
const Map<String, (List<(String, bool, bool)>, List<(String, bool, bool)>)>
    _solarRail = {
  'ภาพรวม': (
    [
      (
        'M9.75 3.75L5.25 3.75C4.987 3.75 4.728 3.819 4.5 3.951C4.272 4.083 4.083 4.272 3.951 4.5C3.819 4.728 3.75 4.987 3.75 5.25L3.75 9.75C3.75 10.013 3.819 10.272 3.951 10.5C4.083 10.728 4.272 10.917 4.5 11.049C4.728 11.181 4.987 11.25 5.25 11.25L9.75 11.25C10.013 11.25 10.272 11.181 10.5 11.049C10.728 10.917 10.917 10.728 11.049 10.5C11.181 10.272 11.25 10.013 11.25 9.75L11.25 5.25C11.25 4.987 11.181 4.728 11.049 4.5C10.917 4.272 10.728 4.083 10.5 3.951C10.272 3.819 10.013 3.75 9.75 3.75M9.75 9.75L5.25 9.75L5.25 5.25L9.75 5.25ZM18.75 3.75L14.25 3.75C13.987 3.75 13.728 3.819 13.5 3.951C13.272 4.083 13.083 4.272 12.951 4.5C12.819 4.728 12.75 4.987 12.75 5.25L12.75 9.75C12.75 10.013 12.819 10.272 12.951 10.5C13.083 10.728 13.272 10.917 13.5 11.049C13.728 11.181 13.987 11.25 14.25 11.25L18.75 11.25C19.013 11.25 19.272 11.181 19.5 11.049C19.728 10.917 19.917 10.728 20.049 10.5C20.181 10.272 20.25 10.013 20.25 9.75L20.25 5.25C20.25 4.987 20.181 4.728 20.049 4.5C19.917 4.272 19.728 4.083 19.5 3.951C19.272 3.819 19.013 3.75 18.75 3.75M18.75 9.75L14.25 9.75L14.25 5.25L18.75 5.25ZM9.75 12.75L5.25 12.75C4.987 12.75 4.728 12.819 4.5 12.951C4.272 13.083 4.083 13.272 3.951 13.5C3.819 13.728 3.75 13.987 3.75 14.25L3.75 18.75C3.75 19.013 3.819 19.272 3.951 19.5C4.083 19.728 4.272 19.917 4.5 20.049C4.728 20.181 4.987 20.25 5.25 20.25L9.75 20.25C10.013 20.25 10.272 20.181 10.5 20.049C10.728 19.917 10.917 19.728 11.049 19.5C11.181 19.272 11.25 19.013 11.25 18.75L11.25 14.25C11.25 13.987 11.181 13.728 11.049 13.5C10.917 13.272 10.728 13.083 10.5 12.951C10.272 12.819 10.013 12.75 9.75 12.75M9.75 18.75L5.25 18.75L5.25 14.25L9.75 14.25ZM18.75 12.75L14.25 12.75C13.987 12.75 13.728 12.819 13.5 12.951C13.272 13.083 13.083 13.272 12.951 13.5C12.819 13.728 12.75 13.987 12.75 14.25L12.75 18.75C12.75 19.013 12.819 19.272 12.951 19.5C13.083 19.728 13.272 19.917 13.5 20.049C13.728 20.181 13.987 20.25 14.25 20.25L18.75 20.25C19.013 20.25 19.272 20.181 19.5 20.049C19.728 19.917 19.917 19.728 20.049 19.5C20.181 19.272 20.25 19.013 20.25 18.75L20.25 14.25C20.25 13.987 20.181 13.728 20.049 13.5C19.917 13.272 19.728 13.083 19.5 12.951C19.272 12.819 19.013 12.75 18.75 12.75M18.75 18.75L14.25 18.75L14.25 14.25L18.75 14.25Z',
        true,
        false
      )
    ],
    [
      (
        'M11.25 5.25L11.25 9.75C11.25 10.013 11.181 10.272 11.049 10.5C10.917 10.728 10.728 10.917 10.5 11.049C10.272 11.181 10.013 11.25 9.75 11.25L5.25 11.25C4.987 11.25 4.728 11.181 4.5 11.049C4.272 10.917 4.083 10.728 3.951 10.5C3.819 10.272 3.75 10.013 3.75 9.75L3.75 5.25C3.75 4.987 3.819 4.728 3.951 4.5C4.083 4.272 4.272 4.083 4.5 3.951C4.728 3.819 4.987 3.75 5.25 3.75L9.75 3.75C10.013 3.75 10.272 3.819 10.5 3.951C10.728 4.083 10.917 4.272 11.049 4.5C11.181 4.728 11.25 4.987 11.25 5.25M18.75 3.75L14.25 3.75C13.987 3.75 13.728 3.819 13.5 3.951C13.272 4.083 13.083 4.272 12.951 4.5C12.819 4.728 12.75 4.987 12.75 5.25L12.75 9.75C12.75 10.013 12.819 10.272 12.951 10.5C13.083 10.728 13.272 10.917 13.5 11.049C13.728 11.181 13.987 11.25 14.25 11.25L18.75 11.25C19.013 11.25 19.272 11.181 19.5 11.049C19.728 10.917 19.917 10.728 20.049 10.5C20.181 10.272 20.25 10.013 20.25 9.75L20.25 5.25C20.25 4.987 20.181 4.728 20.049 4.5C19.917 4.272 19.728 4.083 19.5 3.951C19.272 3.819 19.013 3.75 18.75 3.75M9.75 12.75L5.25 12.75C4.987 12.75 4.728 12.819 4.5 12.951C4.272 13.083 4.083 13.272 3.951 13.5C3.819 13.728 3.75 13.987 3.75 14.25L3.75 18.75C3.75 19.013 3.819 19.272 3.951 19.5C4.083 19.728 4.272 19.917 4.5 20.049C4.728 20.181 4.987 20.25 5.25 20.25L9.75 20.25C10.013 20.25 10.272 20.181 10.5 20.049C10.728 19.917 10.917 19.728 11.049 19.5C11.181 19.272 11.25 19.013 11.25 18.75L11.25 14.25C11.25 13.987 11.181 13.728 11.049 13.5C10.917 13.272 10.728 13.083 10.5 12.951C10.272 12.819 10.013 12.75 9.75 12.75M18.75 12.75L14.25 12.75C13.987 12.75 13.728 12.819 13.5 12.951C13.272 13.083 13.083 13.272 12.951 13.5C12.819 13.728 12.75 13.987 12.75 14.25L12.75 18.75C12.75 19.013 12.819 19.272 12.951 19.5C13.083 19.728 13.272 19.917 13.5 20.049C13.728 20.181 13.987 20.25 14.25 20.25L18.75 20.25C19.013 20.25 19.272 20.181 19.5 20.049C19.728 19.917 19.917 19.728 20.049 19.5C20.181 19.272 20.25 19.013 20.25 18.75L20.25 14.25C20.25 13.987 20.181 13.728 20.049 13.5C19.917 13.272 19.728 13.083 19.5 12.951C19.272 12.819 19.013 12.75 18.75 12.75',
        true,
        false
      )
    ]
  ),
  'Fast track': (
    [
      (
        'M20.23 11.078C20.202 10.958 20.144 10.847 20.062 10.754C19.981 10.662 19.877 10.591 19.762 10.548L14.361 8.522L15.735 1.647C15.76 1.52 15.751 1.388 15.71 1.265C15.669 1.142 15.596 1.032 15.499 0.945C15.403 0.859 15.285 0.799 15.159 0.771C15.032 0.743 14.9 0.749 14.776 0.788C14.652 0.826 14.54 0.896 14.452 0.991L3.952 12.241C3.866 12.331 3.805 12.44 3.772 12.56C3.739 12.679 3.737 12.805 3.765 12.926C3.793 13.047 3.85 13.159 3.932 13.252C4.013 13.345 4.117 13.416 4.233 13.46L9.636 15.486L8.265 22.353C8.24 22.48 8.249 22.612 8.29 22.735C8.331 22.858 8.404 22.968 8.501 23.055C8.597 23.141 8.715 23.201 8.841 23.229C8.968 23.257 9.1 23.251 9.224 23.212C9.348 23.174 9.46 23.104 9.548 23.009L20.048 11.759C20.132 11.669 20.193 11.56 20.224 11.441C20.256 11.323 20.258 11.198 20.23 11.078M10.253 20.062L11.235 15.152C11.258 15.036 11.254 14.917 11.223 14.804C11.191 14.69 11.134 14.586 11.054 14.499C10.975 14.412 10.876 14.344 10.766 14.303L5.812 12.442L13.746 3.942L12.765 8.853C12.742 8.968 12.746 9.088 12.777 9.201C12.809 9.315 12.866 9.419 12.946 9.506C13.025 9.593 13.124 9.66 13.234 9.702L18.184 11.558Z',
        true,
        false
      )
    ],
    [
      (
        'M20.048 11.762L9.548 23.012C9.46 23.107 9.348 23.177 9.224 23.215C9.1 23.254 8.968 23.259 8.841 23.232C8.715 23.204 8.597 23.144 8.501 23.058C8.404 22.971 8.331 22.861 8.29 22.738C8.249 22.615 8.24 22.483 8.265 22.356L9.639 15.481L4.237 13.452C4.121 13.409 4.017 13.337 3.935 13.244C3.854 13.151 3.796 13.039 3.769 12.918C3.741 12.798 3.743 12.672 3.776 12.552C3.808 12.433 3.87 12.323 3.955 12.233L14.455 0.983C14.544 0.889 14.656 0.819 14.78 0.78C14.904 0.742 15.035 0.736 15.162 0.763C15.289 0.791 15.407 0.851 15.503 0.938C15.6 1.024 15.672 1.135 15.714 1.258C15.755 1.381 15.764 1.512 15.739 1.64L14.361 8.522L19.763 10.548C19.879 10.592 19.981 10.663 20.062 10.756C20.143 10.848 20.2 10.96 20.228 11.08C20.256 11.2 20.254 11.325 20.222 11.444C20.19 11.563 20.129 11.672 20.045 11.762Z',
        true,
        false
      )
    ]
  ),
  'ข้อมูลผู้ป่วย': (
    [
      (
        'M18.75 10.5C18.75 10.632 18.715 10.761 18.65 10.875C18.584 10.989 18.489 11.084 18.375 11.15C18.261 11.215 18.132 11.25 18 11.25L14.25 11.25C14.092 11.25 13.937 11.2 13.809 11.107C13.681 11.014 13.586 10.882 13.537 10.732C13.488 10.581 13.488 10.419 13.537 10.268C13.586 10.118 13.681 9.986 13.809 9.893C13.937 9.8 14.092 9.75 14.25 9.75L18 9.75C18.132 9.75 18.261 9.785 18.375 9.85C18.489 9.916 18.584 10.011 18.65 10.125C18.715 10.239 18.75 10.368 18.75 10.5M18 12.75L14.25 12.75C14.092 12.75 13.937 12.8 13.809 12.893C13.681 12.986 13.586 13.118 13.537 13.268C13.488 13.419 13.488 13.581 13.537 13.732C13.586 13.882 13.681 14.014 13.809 14.107C13.937 14.2 14.092 14.25 14.25 14.25L18 14.25C18.158 14.25 18.313 14.2 18.441 14.107C18.569 14.014 18.664 13.882 18.713 13.732C18.762 13.581 18.762 13.419 18.713 13.268C18.664 13.118 18.569 12.986 18.441 12.893C18.313 12.8 18.158 12.75 18 12.75M21.75 5.25L21.75 18.75C21.75 19.013 21.681 19.272 21.549 19.5C21.417 19.728 21.228 19.917 21 20.049C20.772 20.181 20.513 20.25 20.25 20.25L3.75 20.25C3.487 20.25 3.228 20.181 3 20.049C2.772 19.917 2.583 19.728 2.451 19.5C2.319 19.272 2.25 19.013 2.25 18.75L2.25 5.25C2.25 4.987 2.319 4.728 2.451 4.5C2.583 4.272 2.772 4.083 3 3.951C3.228 3.819 3.487 3.75 3.75 3.75L20.25 3.75C20.513 3.75 20.772 3.819 21 3.951C21.228 4.083 21.417 4.272 21.549 4.5C21.681 4.728 21.75 4.987 21.75 5.25M20.25 18.75L20.25 5.25L3.75 5.25L3.75 18.75ZM12.726 15.562C12.765 15.716 12.755 15.878 12.697 16.025C12.639 16.173 12.536 16.298 12.402 16.383C12.268 16.468 12.111 16.509 11.953 16.499C11.795 16.489 11.644 16.43 11.521 16.329C11.399 16.228 11.312 16.091 11.273 15.938C11.026 14.976 10.048 14.25 8.999 14.25C7.95 14.25 6.973 14.976 6.726 15.938C6.686 16.091 6.599 16.228 6.477 16.329C6.354 16.43 6.203 16.489 6.045 16.499C5.887 16.509 5.73 16.468 5.596 16.383C5.463 16.298 5.359 16.173 5.301 16.025C5.243 15.878 5.233 15.716 5.273 15.562C5.393 15.114 5.597 14.691 5.872 14.317C6.148 13.942 6.491 13.623 6.884 13.374C6.463 12.956 6.175 12.421 6.058 11.839C5.941 11.256 5.999 10.652 6.226 10.103C6.452 9.554 6.837 9.084 7.33 8.754C7.824 8.423 8.405 8.247 8.999 8.247C9.593 8.247 10.174 8.423 10.668 8.754C11.161 9.084 11.546 9.554 11.772 10.103C11.999 10.652 12.057 11.256 11.94 11.839C11.823 12.421 11.535 12.956 11.114 13.374C11.507 13.622 11.851 13.942 12.127 14.316C12.403 14.691 12.606 15.113 12.727 15.562ZM9 12.75C9.297 12.75 9.587 12.662 9.833 12.497C10.08 12.332 10.272 12.098 10.386 11.824C10.499 11.55 10.529 11.248 10.471 10.957C10.413 10.666 10.27 10.399 10.061 10.189C9.851 9.98 9.584 9.837 9.293 9.779C9.002 9.721 8.7 9.751 8.426 9.864C8.152 9.978 7.918 10.17 7.753 10.417C7.588 10.663 7.5 10.953 7.5 11.25C7.5 11.513 7.569 11.772 7.701 12C7.833 12.228 8.022 12.417 8.25 12.549C8.478 12.681 8.737 12.75 9 12.75',
        true,
        false
      )
    ],
    [
      (
        'M10.5 11.25C10.5 11.547 10.412 11.837 10.247 12.083C10.082 12.33 9.848 12.522 9.574 12.636C9.3 12.749 8.998 12.779 8.707 12.721C8.416 12.663 8.149 12.52 7.939 12.311C7.73 12.101 7.587 11.834 7.529 11.543C7.471 11.252 7.501 10.95 7.614 10.676C7.728 10.402 7.92 10.168 8.167 10.003C8.413 9.838 8.703 9.75 9 9.75C9.263 9.75 9.522 9.819 9.75 9.951C9.978 10.083 10.167 10.272 10.299 10.5C10.431 10.728 10.5 10.987 10.5 11.25M21.75 5.25L21.75 18.75C21.75 19.013 21.681 19.272 21.549 19.5C21.417 19.728 21.228 19.917 21 20.049C20.772 20.181 20.513 20.25 20.25 20.25L3.75 20.25C3.487 20.25 3.228 20.181 3 20.049C2.772 19.917 2.583 19.728 2.451 19.5C2.319 19.272 2.25 19.013 2.25 18.75L2.25 5.25C2.25 4.987 2.319 4.728 2.451 4.5C2.583 4.272 2.772 4.083 3 3.951C3.228 3.819 3.487 3.75 3.75 3.75L20.25 3.75C20.513 3.75 20.772 3.819 21 3.951C21.228 4.083 21.417 4.272 21.549 4.5C21.681 4.728 21.75 4.987 21.75 5.25M12.727 15.562C12.606 15.113 12.403 14.691 12.127 14.316C11.852 13.942 11.508 13.622 11.115 13.374C11.536 12.956 11.824 12.421 11.941 11.839C12.058 11.256 12 10.652 11.773 10.103C11.547 9.554 11.162 9.084 10.669 8.754C10.175 8.423 9.594 8.247 9 8.247C8.406 8.247 7.825 8.423 7.331 8.754C6.838 9.084 6.453 9.554 6.227 10.103C6 10.652 5.942 11.256 6.059 11.839C6.176 12.421 6.464 12.956 6.885 13.374C6.492 13.623 6.149 13.942 5.873 14.317C5.597 14.691 5.394 15.114 5.273 15.562C5.234 15.716 5.244 15.878 5.302 16.025C5.36 16.173 5.463 16.298 5.597 16.383C5.731 16.468 5.888 16.509 6.046 16.499C6.204 16.489 6.355 16.43 6.478 16.329C6.6 16.228 6.687 16.091 6.727 15.938C6.974 14.977 7.951 14.25 9 14.25C10.049 14.25 11.027 14.975 11.273 15.938C11.313 16.091 11.4 16.228 11.522 16.329C11.645 16.43 11.796 16.489 11.954 16.499C12.112 16.509 12.269 16.468 12.403 16.383C12.537 16.298 12.64 16.173 12.698 16.025C12.756 15.878 12.766 15.716 12.727 15.562M18.75 13.5C18.75 13.368 18.715 13.239 18.65 13.125C18.584 13.011 18.489 12.916 18.375 12.85C18.261 12.785 18.132 12.75 18 12.75L14.25 12.75C14.092 12.75 13.937 12.8 13.809 12.893C13.681 12.986 13.586 13.118 13.537 13.268C13.488 13.419 13.488 13.581 13.537 13.732C13.586 13.882 13.681 14.014 13.809 14.107C13.937 14.2 14.092 14.25 14.25 14.25L18 14.25C18.132 14.25 18.261 14.215 18.375 14.15C18.489 14.084 18.584 13.989 18.65 13.875C18.715 13.761 18.75 13.632 18.75 13.5M18.75 10.5C18.75 10.368 18.715 10.239 18.65 10.125C18.584 10.011 18.489 9.916 18.375 9.85C18.261 9.785 18.132 9.75 18 9.75L14.25 9.75C14.092 9.75 13.937 9.8 13.809 9.893C13.681 9.986 13.586 10.118 13.537 10.268C13.488 10.419 13.488 10.581 13.537 10.732C13.586 10.882 13.681 11.014 13.809 11.107C13.937 11.2 14.092 11.25 14.25 11.25L18 11.25C18.132 11.25 18.261 11.215 18.375 11.15C18.489 11.084 18.584 10.989 18.65 10.875C18.715 10.761 18.75 10.632 18.75 10.5',
        true,
        false
      )
    ]
  ),
  'การส่งตรวจ': (
    [
      (
        'M18.75 3L15.351 3C14.787 2.369 14.057 1.91 13.244 1.676C12.431 1.442 11.569 1.442 10.756 1.676C9.943 1.91 9.213 2.369 8.649 3L5.25 3C4.987 3 4.728 3.069 4.5 3.201C4.272 3.333 4.083 3.522 3.951 3.75C3.819 3.978 3.75 4.237 3.75 4.5L3.75 20.25C3.75 20.513 3.819 20.772 3.951 21C4.083 21.228 4.272 21.417 4.5 21.549C4.728 21.681 4.987 21.75 5.25 21.75L18.75 21.75C19.013 21.75 19.272 21.681 19.5 21.549C19.728 21.417 19.917 21.228 20.049 21C20.181 20.772 20.25 20.513 20.25 20.25L20.25 4.5C20.25 4.237 20.181 3.978 20.049 3.75C19.917 3.522 19.728 3.333 19.5 3.201C19.272 3.069 19.013 3 18.75 3M12 3C12.527 3 13.044 3.139 13.5 3.402C13.956 3.665 14.335 4.044 14.598 4.5C14.861 4.956 15 5.473 15 6L9 6C9 5.473 9.139 4.956 9.402 4.5C9.665 4.044 10.044 3.665 10.5 3.402C10.956 3.139 11.473 3 12 3M18.75 20.25L5.25 20.25L5.25 4.5L7.758 4.5C7.587 4.982 7.5 5.489 7.5 6L7.5 6.75C7.5 6.882 7.535 7.011 7.6 7.125C7.666 7.239 7.761 7.334 7.875 7.4C7.989 7.465 8.118 7.5 8.25 7.5L15.75 7.5C15.882 7.5 16.011 7.465 16.125 7.4C16.239 7.334 16.334 7.239 16.4 7.125C16.465 7.011 16.5 6.882 16.5 6.75L16.5 6C16.5 5.489 16.413 4.982 16.242 4.5L18.75 4.5Z',
        true,
        false
      )
    ],
    [
      (
        'M18.75 3L15.351 3C14.787 2.369 14.057 1.91 13.244 1.676C12.431 1.442 11.569 1.442 10.756 1.676C9.943 1.91 9.213 2.369 8.649 3L5.25 3C4.987 3 4.728 3.069 4.5 3.201C4.272 3.333 4.083 3.522 3.951 3.75C3.819 3.978 3.75 4.237 3.75 4.5L3.75 20.25C3.75 20.513 3.819 20.772 3.951 21C4.083 21.228 4.272 21.417 4.5 21.549C4.728 21.681 4.987 21.75 5.25 21.75L18.75 21.75C19.013 21.75 19.272 21.681 19.5 21.549C19.728 21.417 19.917 21.228 20.049 21C20.181 20.772 20.25 20.513 20.25 20.25L20.25 4.5C20.25 4.237 20.181 3.978 20.049 3.75C19.917 3.522 19.728 3.333 19.5 3.201C19.272 3.069 19.013 3 18.75 3M12 3C12.527 3 13.044 3.139 13.5 3.402C13.956 3.665 14.335 4.044 14.598 4.5C14.861 4.956 15 5.473 15 6L9 6C9 5.473 9.139 4.956 9.402 4.5C9.665 4.044 10.044 3.665 10.5 3.402C10.956 3.139 11.473 3 12 3',
        true,
        false
      )
    ]
  ),
  // Figma 479:132 หมวกพยาบาลมีกากบาท · เลือก = หมวกทึบ เจาะกากบาท + เส้นแบ่งแถบ
  'กิจกรรมพยาบาล': (
    [
      (
        'M11.714 4.465C12.017 4.447 12.328 4.462 12.632 4.47C14.414 4.512 17.401 4.841 18.933 5.72C19.194 5.87 19.482 6.116 19.646 6.37C19.947 6.834 20.164 7.668 20.354 8.21C20.507 8.651 20.696 9.094 20.817 9.545C21.388 9.745 23.111 10.346 23.489 10.719C23.64 10.868 23.746 11.113 23.75 11.324C23.752 11.452 23.732 11.574 23.691 11.695C23.562 12.074 23.393 12.446 23.245 12.818L22.296 15.212L21.385 17.519C21.213 17.961 21.043 18.403 20.865 18.843C20.674 19.313 20.229 19.603 19.718 19.533C19.439 19.495 19.166 19.437 18.891 19.386C18.453 19.303 18.014 19.231 17.573 19.17C15.892 18.931 14.058 18.752 12.358 18.757C10.526 18.745 8.696 18.865 6.882 19.117C6.342 19.19 5.803 19.273 5.266 19.366C4.537 19.495 3.652 19.817 3.19 18.973C3.037 18.694 2.929 18.358 2.813 18.059L2.215 16.53L1.053 13.569C0.82 12.979 0.592 12.385 0.354 11.797C0.237 11.512 0.203 11.267 0.336 10.979C0.525 10.569 0.942 10.444 1.325 10.276C1.922 10.016 2.534 9.802 3.147 9.584C3.237 9.384 3.352 9.028 3.429 8.812L3.933 7.399C4.042 7.091 4.137 6.76 4.301 6.478C4.625 5.918 5.159 5.646 5.743 5.439C6.989 5 8.32 4.743 9.632 4.599C10.323 4.526 11.018 4.481 11.714 4.465ZM12.721 18.037C14.47 18.078 16.216 18.229 17.947 18.49C18.366 18.554 18.784 18.624 19.202 18.7C19.67 18.785 19.998 18.999 20.193 18.482C21.092 16.095 22.083 13.74 22.989 11.358C23.009 11.305 22.867 11.172 22.797 11.139C19.364 9.504 15.487 8.972 11.716 9.011C11.59 9.012 11.46 9.011 11.335 9.018C8.093 9.103 4.832 9.594 1.829 10.875C0.77 11.326 0.911 11.157 1.327 12.214L1.984 13.881L3.262 17.139C3.438 17.584 3.601 18.035 3.782 18.478C3.847 18.635 3.908 18.822 4.11 18.816C4.335 18.811 4.554 18.76 4.774 18.72C5.025 18.676 5.276 18.634 5.528 18.594C7.244 18.308 8.977 18.128 10.715 18.056C11.257 18.033 12.194 18.002 12.721 18.037ZM4.07 9.303C6.74 8.59 9.494 8.238 12.258 8.258C14.3 8.262 16.336 8.471 18.335 8.883C18.788 8.98 19.497 9.143 19.932 9.288C19.744 8.807 19.584 8.317 19.405 7.833C19.298 7.54 19.171 7.088 19 6.84C18.845 6.616 18.509 6.381 18.257 6.277C16.674 5.622 14.869 5.364 13.166 5.289C12.784 5.272 12.149 5.24 11.781 5.266C10.006 5.336 8.281 5.485 6.572 6.021C5.981 6.206 5.192 6.411 4.909 7.03C4.822 7.221 4.753 7.441 4.682 7.64L4.276 8.776C4.222 8.929 4.145 9.17 4.07 9.303Z',
        true,
        false
      ),
      (
        'M11.314 10.846L12.244 10.844C13.026 10.842 13.419 10.813 13.356 11.776C13.341 12.016 13.387 12.307 13.336 12.551C13.684 12.528 14.062 12.554 14.406 12.55C15.204 12.537 15.136 13.132 15.122 13.672C15.096 14.703 15.362 15.337 14.008 15.233C13.838 15.22 13.535 15.241 13.341 15.226C13.36 15.606 13.38 16.095 13.337 16.475C13.307 16.735 13.051 16.909 12.788 16.919L11.385 16.924C10.867 16.923 10.674 16.738 10.675 16.21C10.676 15.887 10.678 15.558 10.681 15.235C10.119 15.221 8.773 15.458 8.91 14.546C8.978 14.091 8.661 12.682 9.309 12.579C9.687 12.518 10.28 12.554 10.689 12.541C10.687 12.519 10.685 12.497 10.684 12.475C10.66 12.138 10.664 11.614 10.692 11.273C10.716 10.965 11.028 10.855 11.314 10.846ZM11.348 11.524C11.362 11.796 11.359 12.076 11.36 12.343C11.36 12.862 11.431 13.285 10.743 13.244C10.38 13.223 9.96 13.273 9.597 13.238C9.606 13.421 9.607 14.411 9.579 14.545C9.962 14.545 10.347 14.544 10.729 14.549C10.973 14.551 11.229 14.558 11.33 14.812C11.4 14.986 11.327 16.188 11.362 16.241L11.382 16.244L12.689 16.247C12.625 15.898 12.688 15.304 12.672 14.935C12.654 14.495 13.264 14.545 13.572 14.544L14.448 14.542C14.429 14.375 14.424 13.414 14.438 13.235C14.024 13.266 13.573 13.233 13.153 13.241C12.456 13.255 12.721 12.489 12.669 12.052C12.656 11.943 12.694 11.58 12.654 11.521L12.643 11.523C12.236 11.525 11.751 11.536 11.348 11.524Z',
        true,
        false
      )
    ],
    [
      (
        'M11.714 4.465C12.017 4.447 12.328 4.462 12.632 4.47C14.414 4.512 17.401 4.841 18.933 5.72C19.194 5.87 19.482 6.116 19.646 6.37C19.947 6.834 20.164 7.668 20.354 8.21C20.507 8.651 20.696 9.094 20.817 9.545C21.388 9.745 23.111 10.346 23.489 10.719C23.64 10.868 23.746 11.113 23.75 11.324C23.752 11.452 23.732 11.574 23.691 11.695C23.562 12.074 23.393 12.446 23.245 12.818L22.296 15.212L21.385 17.519C21.213 17.961 21.043 18.403 20.865 18.843C20.674 19.313 20.229 19.603 19.718 19.533C19.439 19.495 19.166 19.437 18.891 19.386C18.453 19.303 18.014 19.231 17.573 19.17C15.892 18.931 14.058 18.752 12.358 18.757C10.526 18.745 8.696 18.865 6.882 19.117C6.342 19.19 5.803 19.273 5.266 19.366C4.537 19.495 3.652 19.817 3.19 18.973C3.037 18.694 2.929 18.358 2.813 18.059L2.215 16.53L1.053 13.569C0.82 12.979 0.592 12.385 0.354 11.797C0.237 11.512 0.203 11.267 0.336 10.979C0.525 10.569 0.942 10.444 1.325 10.276C1.922 10.016 2.534 9.802 3.147 9.584C3.237 9.384 3.352 9.028 3.429 8.812L3.933 7.399C4.042 7.091 4.137 6.76 4.301 6.478C4.625 5.918 5.159 5.646 5.743 5.439C6.989 5 8.32 4.743 9.632 4.599C10.323 4.526 11.018 4.481 11.714 4.465Z M4.07 9.303C6.74 8.59 9.494 8.238 12.258 8.258C14.3 8.262 16.336 8.471 18.335 8.883C18.788 8.98 19.497 9.143 19.932 9.288C19.744 8.807 19.584 8.317 19.405 7.833C19.298 7.54 19.171 7.088 19 6.84C18.845 6.616 18.509 6.381 18.257 6.277C16.674 5.622 14.869 5.364 13.166 5.289C12.784 5.272 12.149 5.24 11.781 5.266C10.006 5.336 8.281 5.485 6.572 6.021C5.981 6.206 5.192 6.411 4.909 7.03C4.822 7.221 4.753 7.441 4.682 7.64L4.276 8.776C4.222 8.929 4.145 9.17 4.07 9.303Z',
        true,
        false
      ),
      // ทึบเฉพาะส่วนล่างของหมวก (ส่วนบนเป็นเส้นแบบ Regular) · กากบาทเจาะขาว
      (
        '!M11.177 11.689L12.588 11.689L12.588 13.164L14.064 13.164L14.064 14.575L12.588 14.575L12.588 16.05L11.177 16.05L11.177 14.575L9.702 14.575L9.702 13.164L11.177 13.164Z',
        true,
        false
      )
    ]
  ),
  'Lab/X-Ray': (
    [
      (
        'M22.281 8.094L16.656 2.469C16.563 2.376 16.446 2.309 16.319 2.275C16.192 2.241 16.058 2.241 15.931 2.275C15.804 2.309 15.687 2.376 15.594 2.469L3.479 14.585C2.852 15.211 2.44 16.021 2.301 16.896C2.163 17.772 2.305 18.669 2.707 19.458C3.11 20.248 3.752 20.89 4.542 21.293C5.331 21.695 6.228 21.837 7.104 21.699C7.979 21.56 8.789 21.148 9.415 20.521L19.905 10.031L21.987 9.337C22.109 9.297 22.218 9.226 22.304 9.132C22.39 9.038 22.451 8.923 22.48 8.798C22.51 8.674 22.507 8.544 22.472 8.421C22.437 8.298 22.371 8.186 22.281 8.095ZM8.354 19.46C7.949 19.85 7.432 20.104 6.875 20.186C6.318 20.268 5.749 20.174 5.249 19.916C4.749 19.659 4.341 19.251 4.084 18.751C3.826 18.251 3.732 17.682 3.814 17.125C3.896 16.568 4.15 16.051 4.54 15.646L7.24 12.946C8.034 12.674 9.279 12.571 10.903 13.415C11.897 13.934 12.795 14.165 13.581 14.233ZM19.263 8.663C19.152 8.7 19.052 8.762 18.969 8.844L15.26 12.554C14.466 12.826 13.221 12.929 11.597 12.085C10.603 11.566 9.705 11.335 8.919 11.267L16.125 4.06L20.362 8.297Z',
        true,
        false
      )
    ],
    [
      (
        'M22.281 8.094L16.656 2.469C16.563 2.376 16.446 2.309 16.319 2.275C16.192 2.241 16.058 2.241 15.931 2.275C15.804 2.309 15.687 2.376 15.594 2.469L3.479 14.585C2.852 15.211 2.44 16.021 2.301 16.896C2.163 17.772 2.305 18.669 2.707 19.458C3.11 20.248 3.752 20.89 4.542 21.293C5.331 21.695 6.228 21.837 7.104 21.699C7.979 21.56 8.789 21.148 9.415 20.521L19.905 10.031L21.987 9.337C22.109 9.297 22.218 9.226 22.304 9.132C22.39 9.038 22.451 8.923 22.48 8.798C22.51 8.674 22.507 8.544 22.472 8.421C22.437 8.298 22.371 8.186 22.281 8.095ZM19.263 8.663C19.152 8.7 19.052 8.762 18.969 8.844L15.26 12.554C14.466 12.826 13.221 12.929 11.597 12.085C10.603 11.566 9.705 11.335 8.919 11.267L16.125 4.06L20.362 8.297Z',
        true,
        false
      )
    ]
  ),
  'Lab': (
    [
      (
        'M22.281 8.094L16.656 2.469C16.563 2.376 16.446 2.309 16.319 2.275C16.192 2.241 16.058 2.241 15.931 2.275C15.804 2.309 15.687 2.376 15.594 2.469L3.479 14.585C2.852 15.211 2.44 16.021 2.301 16.896C2.163 17.772 2.305 18.669 2.707 19.458C3.11 20.248 3.752 20.89 4.542 21.293C5.331 21.695 6.228 21.837 7.104 21.699C7.979 21.56 8.789 21.148 9.415 20.521L19.905 10.031L21.987 9.337C22.109 9.297 22.218 9.226 22.304 9.132C22.39 9.038 22.451 8.923 22.48 8.798C22.51 8.674 22.507 8.544 22.472 8.421C22.437 8.298 22.371 8.186 22.281 8.095ZM8.354 19.46C7.949 19.85 7.432 20.104 6.875 20.186C6.318 20.268 5.749 20.174 5.249 19.916C4.749 19.659 4.341 19.251 4.084 18.751C3.826 18.251 3.732 17.682 3.814 17.125C3.896 16.568 4.15 16.051 4.54 15.646L7.24 12.946C8.034 12.674 9.279 12.571 10.903 13.415C11.897 13.934 12.795 14.165 13.581 14.233ZM19.263 8.663C19.152 8.7 19.052 8.762 18.969 8.844L15.26 12.554C14.466 12.826 13.221 12.929 11.597 12.085C10.603 11.566 9.705 11.335 8.919 11.267L16.125 4.06L20.362 8.297Z',
        true,
        false
      )
    ],
    [
      (
        'M22.281 8.094L16.656 2.469C16.563 2.376 16.446 2.309 16.319 2.275C16.192 2.241 16.058 2.241 15.931 2.275C15.804 2.309 15.687 2.376 15.594 2.469L3.479 14.585C2.852 15.211 2.44 16.021 2.301 16.896C2.163 17.772 2.305 18.669 2.707 19.458C3.11 20.248 3.752 20.89 4.542 21.293C5.331 21.695 6.228 21.837 7.104 21.699C7.979 21.56 8.789 21.148 9.415 20.521L19.905 10.031L21.987 9.337C22.109 9.297 22.218 9.226 22.304 9.132C22.39 9.038 22.451 8.923 22.48 8.798C22.51 8.674 22.507 8.544 22.472 8.421C22.437 8.298 22.371 8.186 22.281 8.095ZM19.263 8.663C19.152 8.7 19.052 8.762 18.969 8.844L15.26 12.554C14.466 12.826 13.221 12.929 11.597 12.085C10.603 11.566 9.705 11.335 8.919 11.267L16.125 4.06L20.362 8.297Z',
        true,
        false
      )
    ]
  ),
  'ยา': (
    [
      (
        'M20.289 3.713C19.67 3.093 18.898 2.647 18.051 2.42C17.205 2.193 16.313 2.193 15.466 2.42C14.62 2.647 13.848 3.093 13.228 3.713L3.713 13.227C2.983 13.976 2.506 14.935 2.35 15.969C2.195 17.003 2.368 18.061 2.845 18.991C3.322 19.922 4.079 20.679 5.01 21.156C5.94 21.633 6.998 21.806 8.032 21.65C9.066 21.494 10.025 21.018 10.774 20.288L20.29 10.773C20.909 10.153 21.354 9.381 21.58 8.534C21.806 7.688 21.806 6.797 21.58 5.951C21.353 5.104 20.908 4.333 20.289 3.713M9.713 19.227C9.192 19.749 8.518 20.092 7.79 20.208C7.061 20.323 6.315 20.205 5.658 19.87C5 19.535 4.466 19.001 4.131 18.344C3.796 17.686 3.678 16.94 3.793 16.211C3.908 15.483 4.251 14.809 4.773 14.288L9 10.06L13.941 15ZM19.229 9.713L15 13.94L10.061 9L14.289 4.773C14.813 4.261 15.484 3.927 16.208 3.818C16.932 3.708 17.672 3.829 18.323 4.163C18.975 4.497 19.505 5.027 19.839 5.678C20.173 6.33 20.294 7.07 20.184 7.794C20.075 8.518 19.741 9.189 19.229 9.712M17.782 7.719C17.876 7.812 17.943 7.929 17.977 8.056C18.011 8.183 18.011 8.317 17.977 8.444C17.943 8.571 17.876 8.688 17.782 8.781L15.532 11.031C15.439 11.124 15.323 11.191 15.196 11.225C15.069 11.259 14.935 11.259 14.808 11.224C14.681 11.19 14.565 11.123 14.472 11.03C14.379 10.937 14.312 10.821 14.278 10.694C14.244 10.567 14.244 10.433 14.278 10.306C14.312 10.178 14.379 10.062 14.472 9.969L16.722 7.719C16.815 7.626 16.931 7.559 17.058 7.525C17.185 7.491 17.319 7.491 17.446 7.525C17.573 7.559 17.689 7.626 17.782 7.719',
        true,
        false
      )
    ],
    [
      (
        'M20.29 3.713C19.67 3.093 18.898 2.647 18.052 2.42C17.205 2.193 16.313 2.193 15.467 2.42C14.62 2.647 13.848 3.093 13.228 3.713L3.713 13.227C2.983 13.976 2.506 14.935 2.35 15.969C2.195 17.003 2.368 18.061 2.845 18.991C3.322 19.922 4.079 20.679 5.01 21.156C5.94 21.633 6.998 21.806 8.032 21.65C9.066 21.494 10.025 21.018 10.774 20.288L20.29 10.773C20.909 10.153 21.354 9.381 21.58 8.534C21.807 7.688 21.807 6.797 21.58 5.951C21.354 5.105 20.909 4.333 20.29 3.713M19.229 9.713L14.471 14.469L9.532 9.531L14.289 4.773C14.813 4.261 15.484 3.927 16.208 3.818C16.932 3.708 17.672 3.829 18.323 4.163C18.975 4.497 19.505 5.027 19.839 5.678C20.173 6.33 20.294 7.07 20.184 7.794C20.075 8.518 19.741 9.189 19.229 9.712M17.782 7.719C17.876 7.812 17.943 7.929 17.977 8.056C18.011 8.183 18.011 8.317 17.977 8.444C17.943 8.571 17.876 8.688 17.782 8.781L15.533 11.031C15.439 11.124 15.323 11.191 15.196 11.225C15.069 11.259 14.935 11.259 14.808 11.224C14.681 11.19 14.565 11.123 14.472 11.03C14.379 10.937 14.312 10.821 14.278 10.694C14.244 10.567 14.244 10.433 14.278 10.306C14.312 10.178 14.379 10.062 14.472 9.969L16.722 7.719C16.815 7.626 16.931 7.559 17.058 7.525C17.185 7.491 17.319 7.491 17.446 7.525C17.573 7.559 17.689 7.626 17.782 7.719',
        true,
        false
      )
    ]
  ),
  'ตรวจร่างกาย': (
    [
      (
        'M15 3.75C15 3.157 14.824 2.577 14.494 2.083C14.165 1.59 13.696 1.205 13.148 0.978C12.6 0.751 11.997 0.692 11.415 0.808C10.833 0.923 10.298 1.209 9.879 1.629C9.459 2.048 9.173 2.583 9.058 3.165C8.942 3.747 9.001 4.35 9.228 4.898C9.455 5.446 9.84 5.915 10.333 6.244C10.827 6.574 11.407 6.75 12 6.75C12.527 6.75 13.044 6.611 13.5 6.348C13.956 6.085 14.335 5.706 14.598 5.25C14.861 4.794 15 4.277 15 3.75M12 5.25C11.703 5.25 11.413 5.162 11.167 4.997C10.92 4.832 10.728 4.598 10.614 4.324C10.501 4.05 10.471 3.748 10.529 3.457C10.587 3.166 10.73 2.899 10.939 2.689C11.149 2.48 11.416 2.337 11.707 2.279C11.998 2.221 12.3 2.251 12.574 2.364C12.848 2.478 13.082 2.67 13.247 2.917C13.412 3.163 13.5 3.453 13.5 3.75C13.5 4.013 13.431 4.272 13.299 4.5C13.167 4.728 12.978 4.917 12.75 5.049C12.522 5.181 12.263 5.25 12 5.25M21.703 8.223C21.647 7.944 21.526 7.683 21.352 7.459C21.177 7.235 20.953 7.054 20.696 6.931C20.44 6.808 20.159 6.746 19.875 6.75L4.125 6.75C3.784 6.75 3.45 6.843 3.158 7.019C2.866 7.194 2.627 7.446 2.468 7.747C2.309 8.048 2.234 8.387 2.253 8.728C2.271 9.068 2.382 9.397 2.574 9.678C2.765 9.96 3.03 10.185 3.339 10.328L3.352 10.328L8.109 12.423L6.141 19.897C5.977 20.258 5.931 20.662 6.011 21.051C6.091 21.439 6.291 21.793 6.584 22.06C6.877 22.328 7.247 22.496 7.642 22.54C8.036 22.585 8.434 22.503 8.779 22.307C9.124 22.111 9.398 21.811 9.562 21.45L12 17.243L14.438 21.45C14.61 21.796 14.885 22.08 15.226 22.264C15.566 22.447 15.955 22.521 16.338 22.475C16.722 22.429 17.083 22.266 17.37 22.007C17.657 21.748 17.858 21.407 17.944 21.03C18.029 20.653 17.997 20.259 17.85 19.901L15.881 12.428L20.639 10.332L20.651 10.332C20.913 10.217 21.144 10.043 21.326 9.824C21.509 9.605 21.638 9.346 21.704 9.068C21.769 8.79 21.769 8.501 21.703 8.223M20.034 8.963L14.697 11.313C14.589 11.361 14.493 11.433 14.419 11.525C14.344 11.617 14.292 11.725 14.267 11.84C14.242 11.956 14.244 12.076 14.274 12.19L16.418 20.344C16.429 20.387 16.445 20.43 16.464 20.47C16.496 20.538 16.507 20.613 16.495 20.686C16.484 20.76 16.451 20.828 16.401 20.883C16.351 20.937 16.285 20.976 16.213 20.994C16.141 21.011 16.065 21.007 15.996 20.981C15.949 20.964 15.907 20.938 15.871 20.905C15.835 20.872 15.805 20.832 15.785 20.787C15.775 20.767 15.765 20.747 15.753 20.728L12.649 15.375C12.583 15.261 12.488 15.167 12.374 15.101C12.26 15.036 12.131 15.001 12 15.001C11.869 15.001 11.74 15.036 11.626 15.101C11.512 15.167 11.417 15.261 11.351 15.375L8.25 20.723C8.238 20.742 8.228 20.762 8.218 20.782C8.197 20.827 8.168 20.867 8.132 20.9C8.096 20.934 8.053 20.96 8.007 20.977C7.937 21.002 7.862 21.006 7.79 20.989C7.717 20.971 7.652 20.933 7.602 20.878C7.552 20.823 7.519 20.755 7.507 20.681C7.496 20.608 7.507 20.533 7.538 20.466C7.558 20.425 7.573 20.383 7.584 20.339L9.726 12.188C9.756 12.073 9.758 11.953 9.733 11.837C9.708 11.722 9.656 11.614 9.581 11.522C9.507 11.43 9.411 11.358 9.303 11.31L3.966 8.963C3.905 8.934 3.852 8.889 3.815 8.833C3.777 8.777 3.756 8.711 3.753 8.643C3.749 8.576 3.764 8.509 3.796 8.449C3.828 8.389 3.875 8.339 3.933 8.304C3.991 8.269 4.057 8.25 4.125 8.25L19.875 8.25C19.943 8.25 20.009 8.268 20.068 8.303C20.126 8.338 20.174 8.388 20.206 8.447C20.238 8.507 20.253 8.575 20.25 8.642C20.247 8.71 20.226 8.776 20.188 8.832C20.151 8.889 20.098 8.934 20.037 8.963Z',
        true,
        false
      )
    ],
    [
      (
        'M9.375 3.375C9.375 2.856 9.529 2.348 9.817 1.917C10.106 1.485 10.516 1.148 10.995 0.95C11.475 0.751 12.003 0.699 12.512 0.8C13.021 0.902 13.489 1.152 13.856 1.519C14.223 1.886 14.473 2.354 14.575 2.863C14.676 3.372 14.624 3.9 14.425 4.38C14.227 4.859 13.89 5.269 13.458 5.558C13.027 5.846 12.519 6 12 6C11.539 6 11.087 5.879 10.688 5.648C10.288 5.418 9.957 5.087 9.727 4.688C9.496 4.288 9.375 3.836 9.375 3.375M21.337 8.678C21.292 8.456 21.196 8.246 21.056 8.067C20.916 7.888 20.737 7.743 20.532 7.645C20.327 7.546 20.102 7.497 19.875 7.5L4.125 7.5C3.852 7.5 3.585 7.574 3.351 7.715C3.118 7.855 2.927 8.057 2.799 8.298C2.672 8.539 2.612 8.81 2.627 9.082C2.642 9.355 2.731 9.618 2.884 9.843C3.037 10.069 3.249 10.248 3.497 10.362L3.502 10.362L8.555 12.587L6.5 20.396C6.396 20.634 6.355 20.894 6.382 21.152C6.409 21.41 6.502 21.656 6.652 21.867C6.803 22.078 7.005 22.247 7.24 22.357C7.439 22.451 7.655 22.5 7.875 22.5C8.158 22.5 8.435 22.421 8.674 22.271C8.914 22.12 9.106 21.905 9.229 21.651L12 16.875L14.773 21.656C14.91 21.936 15.131 22.165 15.405 22.314C15.679 22.462 15.992 22.521 16.301 22.483C16.61 22.446 16.9 22.313 17.13 22.103C17.36 21.893 17.519 21.617 17.585 21.313C17.651 21.008 17.621 20.691 17.498 20.405L15.443 12.595L20.506 10.368C20.714 10.275 20.898 10.135 21.043 9.959C21.188 9.783 21.29 9.576 21.341 9.353C21.392 9.131 21.391 8.9 21.337 8.678',
        true,
        false
      )
    ]
  ),
  'คำสั่งแพทย์': (
    [
      (
        'M15.75 14.25C15.75 14.382 15.715 14.511 15.65 14.625C15.584 14.739 15.489 14.834 15.375 14.9C15.261 14.965 15.132 15 15 15L9 15C8.842 15 8.687 14.95 8.559 14.857C8.431 14.764 8.336 14.632 8.287 14.482C8.238 14.331 8.238 14.169 8.287 14.018C8.336 13.868 8.431 13.736 8.559 13.643C8.687 13.55 8.842 13.5 9 13.5L15 13.5C15.132 13.5 15.261 13.535 15.375 13.6C15.489 13.666 15.584 13.761 15.65 13.875C15.715 13.989 15.75 14.118 15.75 14.25M15 10.5L9 10.5C8.842 10.5 8.687 10.55 8.559 10.643C8.431 10.736 8.336 10.868 8.287 11.018C8.238 11.169 8.238 11.331 8.287 11.482C8.336 11.632 8.431 11.764 8.559 11.857C8.687 11.95 8.842 12 9 12L15 12C15.158 12 15.313 11.95 15.441 11.857C15.569 11.764 15.664 11.632 15.713 11.482C15.762 11.331 15.762 11.169 15.713 11.018C15.664 10.868 15.569 10.736 15.441 10.643C15.313 10.55 15.158 10.5 15 10.5M20.25 4.5L20.25 20.25C20.25 20.513 20.181 20.772 20.049 21C19.917 21.228 19.728 21.417 19.5 21.549C19.272 21.681 19.013 21.75 18.75 21.75L5.25 21.75C4.987 21.75 4.728 21.681 4.5 21.549C4.272 21.417 4.083 21.228 3.951 21C3.819 20.772 3.75 20.513 3.75 20.25L3.75 4.5C3.75 4.237 3.819 3.978 3.951 3.75C4.083 3.522 4.272 3.333 4.5 3.201C4.728 3.069 4.987 3 5.25 3L8.649 3C9.213 2.369 9.943 1.91 10.756 1.676C11.569 1.442 12.431 1.442 13.244 1.676C14.057 1.91 14.787 2.369 15.351 3L18.75 3C19.013 3 19.272 3.069 19.5 3.201C19.728 3.333 19.917 3.522 20.049 3.75C20.181 3.978 20.25 4.237 20.25 4.5M9 6L15 6C15 5.367 14.799 4.749 14.427 4.237C14.055 3.724 13.529 3.343 12.927 3.147C12.325 2.951 11.675 2.951 11.073 3.147C10.471 3.343 9.945 3.724 9.573 4.237C9.201 4.749 9 5.367 9 6M18.75 4.5L16.242 4.5C16.413 4.982 16.5 5.489 16.5 6L16.5 6.75C16.5 6.882 16.465 7.011 16.4 7.125C16.334 7.239 16.239 7.334 16.125 7.4C16.011 7.465 15.882 7.5 15.75 7.5L8.25 7.5C8.118 7.5 7.989 7.465 7.875 7.4C7.761 7.334 7.666 7.239 7.6 7.125C7.535 7.011 7.5 6.882 7.5 6.75L7.5 6C7.5 5.489 7.587 4.982 7.758 4.5L5.25 4.5L5.25 20.25L18.75 20.25Z',
        true,
        false
      )
    ],
    [
      (
        'M18.75 3L15.351 3C14.787 2.369 14.057 1.91 13.244 1.676C12.431 1.442 11.569 1.442 10.756 1.676C9.943 1.91 9.213 2.369 8.649 3L5.25 3C4.987 3 4.728 3.069 4.5 3.201C4.272 3.333 4.083 3.522 3.951 3.75C3.819 3.978 3.75 4.237 3.75 4.5L3.75 20.25C3.75 20.513 3.819 20.772 3.951 21C4.083 21.228 4.272 21.417 4.5 21.549C4.728 21.681 4.987 21.75 5.25 21.75L18.75 21.75C19.013 21.75 19.272 21.681 19.5 21.549C19.728 21.417 19.917 21.228 20.049 21C20.181 20.772 20.25 20.513 20.25 20.25L20.25 4.5C20.25 4.237 20.181 3.978 20.049 3.75C19.917 3.522 19.728 3.333 19.5 3.201C19.272 3.069 19.013 3 18.75 3M12 3C12.527 3 13.044 3.139 13.5 3.402C13.956 3.665 14.335 4.044 14.598 4.5C14.861 4.956 15 5.473 15 6L9 6C9 5.473 9.139 4.956 9.402 4.5C9.665 4.044 10.044 3.665 10.5 3.402C10.956 3.139 11.473 3 12 3M15 15L9 15C8.842 15 8.687 14.95 8.559 14.857C8.431 14.764 8.336 14.632 8.287 14.482C8.238 14.331 8.238 14.169 8.287 14.018C8.336 13.868 8.431 13.736 8.559 13.643C8.687 13.55 8.842 13.5 9 13.5L15 13.5C15.158 13.5 15.313 13.55 15.441 13.643C15.569 13.736 15.664 13.868 15.713 14.018C15.762 14.169 15.762 14.331 15.713 14.482C15.664 14.632 15.569 14.764 15.441 14.857C15.313 14.95 15.158 15 15 15M15 12L9 12C8.842 12 8.687 11.95 8.559 11.857C8.431 11.764 8.336 11.632 8.287 11.482C8.238 11.331 8.238 11.169 8.287 11.018C8.336 10.868 8.431 10.736 8.559 10.643C8.687 10.55 8.842 10.5 9 10.5L15 10.5C15.158 10.5 15.313 10.55 15.441 10.643C15.569 10.736 15.664 10.868 15.713 11.018C15.762 11.169 15.762 11.331 15.713 11.482C15.664 11.632 15.569 11.764 15.441 11.857C15.313 11.95 15.158 12 15 12',
        true,
        false
      )
    ]
  ),
  'อื่น ๆ': (
    [
      (
        'M13.125 12C13.125 12.222 13.059 12.44 12.935 12.625C12.812 12.81 12.636 12.954 12.431 13.039C12.225 13.125 11.999 13.147 11.781 13.103C11.562 13.06 11.362 12.953 11.205 12.795C11.047 12.638 10.94 12.438 10.897 12.219C10.853 12.001 10.875 11.775 10.961 11.569C11.046 11.364 11.19 11.188 11.375 11.065C11.56 10.941 11.778 10.875 12 10.875C12.197 10.875 12.391 10.927 12.562 11.026C12.734 11.124 12.876 11.266 12.974 11.438C13.073 11.609 13.125 11.803 13.125 12M18.375 10.875C18.153 10.875 17.935 10.941 17.75 11.065C17.565 11.188 17.421 11.364 17.336 11.569C17.25 11.775 17.228 12.001 17.272 12.219C17.315 12.438 17.422 12.638 17.58 12.795C17.737 12.953 17.937 13.06 18.156 13.103C18.374 13.147 18.6 13.125 18.806 13.039C19.011 12.954 19.187 12.81 19.31 12.625C19.434 12.44 19.5 12.222 19.5 12C19.5 11.803 19.448 11.609 19.349 11.438C19.251 11.266 19.109 11.124 18.938 11.026C18.766 10.927 18.572 10.875 18.375 10.875M5.625 10.875C5.403 10.875 5.185 10.941 5 11.065C4.815 11.188 4.671 11.364 4.586 11.569C4.5 11.775 4.478 12.001 4.522 12.219C4.565 12.438 4.672 12.638 4.83 12.795C4.987 12.953 5.187 13.06 5.406 13.103C5.624 13.147 5.85 13.125 6.056 13.039C6.261 12.954 6.437 12.81 6.56 12.625C6.684 12.44 6.75 12.222 6.75 12C6.75 11.803 6.698 11.609 6.599 11.438C6.501 11.266 6.359 11.124 6.188 11.026C6.016 10.927 5.822 10.875 5.625 10.875',
        true,
        false
      )
    ],
    [
      (
        'M21 7.5L3 7.5C2.737 7.5 2.478 7.569 2.25 7.701C2.022 7.833 1.833 8.022 1.701 8.25C1.569 8.478 1.5 8.737 1.5 9L1.5 15C1.5 15.263 1.569 15.522 1.701 15.75C1.833 15.978 2.022 16.167 2.25 16.299C2.478 16.431 2.737 16.5 3 16.5L21 16.5C21.263 16.5 21.522 16.431 21.75 16.299C21.978 16.167 22.167 15.978 22.299 15.75C22.431 15.522 22.5 15.263 22.5 15L22.5 9C22.5 8.737 22.431 8.478 22.299 8.25C22.167 8.022 21.978 7.833 21.75 7.701C21.522 7.569 21.263 7.5 21 7.5M5.625 13.125C5.403 13.125 5.185 13.059 5 12.935C4.815 12.812 4.671 12.636 4.586 12.431C4.5 12.225 4.478 11.999 4.522 11.781C4.565 11.562 4.672 11.362 4.83 11.205C4.987 11.047 5.187 10.94 5.406 10.897C5.624 10.853 5.85 10.875 6.056 10.961C6.261 11.046 6.437 11.19 6.56 11.375C6.684 11.56 6.75 11.778 6.75 12C6.75 12.197 6.698 12.391 6.599 12.562C6.501 12.734 6.359 12.876 6.188 12.974C6.016 13.073 5.822 13.125 5.625 13.125M12 13.125C11.778 13.125 11.56 13.059 11.375 12.935C11.19 12.812 11.046 12.636 10.961 12.431C10.875 12.225 10.853 11.999 10.897 11.781C10.94 11.562 11.047 11.362 11.205 11.205C11.362 11.047 11.562 10.94 11.781 10.897C11.999 10.853 12.225 10.875 12.431 10.961C12.636 11.046 12.812 11.19 12.935 11.375C13.059 11.56 13.125 11.778 13.125 12C13.125 12.197 13.073 12.391 12.974 12.562C12.876 12.734 12.734 12.876 12.562 12.974C12.391 13.073 12.197 13.125 12 13.125M18.375 13.125C18.153 13.125 17.935 13.059 17.75 12.935C17.565 12.812 17.421 12.636 17.336 12.431C17.25 12.225 17.228 11.999 17.272 11.781C17.315 11.562 17.422 11.362 17.58 11.205C17.737 11.047 17.937 10.94 18.156 10.897C18.374 10.853 18.6 10.875 18.806 10.961C19.011 11.046 19.187 11.19 19.31 11.375C19.434 11.56 19.5 11.778 19.5 12C19.5 12.197 19.448 12.391 19.349 12.562C19.251 12.734 19.109 12.876 18.938 12.974C18.766 13.073 18.572 13.125 18.375 13.125',
        true,
        false
      )
    ]
  ),
  'สัญญาณชีพ': (
    [
      (
        'M6.75 13.5L3 13.5C2.842 13.5 2.687 13.45 2.559 13.357C2.431 13.264 2.336 13.132 2.287 12.982C2.238 12.831 2.238 12.669 2.287 12.518C2.336 12.368 2.431 12.236 2.559 12.143C2.687 12.05 2.842 12 3 12L6.349 12L7.626 10.084C7.694 9.981 7.787 9.897 7.896 9.838C8.005 9.78 8.126 9.749 8.25 9.749C8.374 9.749 8.495 9.78 8.604 9.838C8.713 9.897 8.806 9.981 8.874 10.084L11.25 13.646L12.126 12.334C12.194 12.231 12.287 12.147 12.396 12.089C12.505 12.03 12.626 12 12.75 12L15 12C15.158 12 15.313 12.05 15.441 12.143C15.569 12.236 15.664 12.368 15.713 12.518C15.762 12.669 15.762 12.831 15.713 12.982C15.664 13.132 15.569 13.264 15.441 13.357C15.313 13.45 15.158 13.5 15 13.5L13.151 13.5L11.874 15.416C11.806 15.519 11.713 15.603 11.604 15.662C11.495 15.72 11.374 15.751 11.25 15.751C11.126 15.751 11.005 15.72 10.896 15.662C10.787 15.603 10.694 15.519 10.626 15.416L8.25 11.852L7.374 13.164C7.306 13.267 7.213 13.352 7.104 13.411C6.995 13.469 6.874 13.5 6.75 13.5M16.688 3.75C14.752 3.75 13.057 4.583 12 5.99C10.943 4.583 9.248 3.75 7.312 3.75C6.293 3.751 5.291 4.02 4.408 4.531C3.525 5.041 2.791 5.775 2.281 6.658C1.77 7.541 1.501 8.543 1.5 9.562L1.5 9.773C1.505 9.932 1.56 10.085 1.657 10.21C1.754 10.335 1.888 10.426 2.041 10.471C2.193 10.515 2.355 10.51 2.504 10.456C2.653 10.402 2.781 10.303 2.871 10.172C2.96 10.041 3.005 9.885 3 9.727L3 9.562C3.001 8.806 3.201 8.063 3.579 7.407C3.958 6.752 4.502 6.208 5.157 5.829C5.813 5.451 6.556 5.251 7.312 5.25C9.136 5.25 10.667 6.221 11.306 7.781C11.363 7.919 11.459 8.036 11.582 8.119C11.706 8.202 11.851 8.246 12 8.246C12.149 8.246 12.294 8.202 12.418 8.119C12.541 8.036 12.637 7.919 12.694 7.781C13.333 6.218 14.864 5.25 16.688 5.25C17.444 5.251 18.187 5.451 18.843 5.829C19.498 6.208 20.042 6.752 20.421 7.407C20.799 8.063 20.999 8.806 21 9.562C21 14.588 13.71 19.139 12 20.138C10.985 19.546 8.003 17.7 5.749 15.243C5.66 15.146 5.547 15.074 5.421 15.034C5.295 14.995 5.162 14.989 5.033 15.017C4.904 15.046 4.786 15.108 4.688 15.197C4.591 15.286 4.519 15.399 4.48 15.525C4.44 15.65 4.434 15.784 4.463 15.913C4.492 16.041 4.553 16.16 4.643 16.257C7.565 19.445 11.48 21.571 11.645 21.66C11.754 21.719 11.876 21.75 12 21.75C12.124 21.75 12.246 21.719 12.355 21.66C12.77 21.437 22.5 16.125 22.5 9.562C22.499 8.543 22.23 7.541 21.719 6.658C21.209 5.775 20.475 5.041 19.592 4.531C18.709 4.02 17.707 3.751 16.688 3.75',
        true,
        false
      )
    ],
    [
      (
        'M22.5 9.562C22.5 16.125 12.77 21.437 12.355 21.656C12.246 21.715 12.124 21.746 12 21.746C11.876 21.746 11.754 21.715 11.645 21.656C11.331 21.487 5.687 18.404 2.956 14.073C2.921 14.016 2.901 13.951 2.9 13.884C2.898 13.817 2.914 13.751 2.947 13.693C2.979 13.635 3.026 13.586 3.084 13.552C3.141 13.518 3.207 13.5 3.274 13.5L6.75 13.5C6.874 13.5 6.995 13.47 7.104 13.411C7.213 13.353 7.306 13.269 7.374 13.166L8.25 11.854L10.626 15.416C10.686 15.507 10.765 15.583 10.858 15.64C10.951 15.697 11.055 15.733 11.163 15.745C11.271 15.758 11.381 15.747 11.484 15.712C11.566 15.685 11.643 15.643 11.712 15.59C11.78 15.537 11.839 15.472 11.886 15.399L13.151 13.5L15 13.5C15.137 13.5 15.272 13.463 15.39 13.392C15.508 13.32 15.603 13.218 15.667 13.096C15.73 12.975 15.759 12.837 15.75 12.7C15.739 12.573 15.696 12.45 15.625 12.343C15.554 12.236 15.458 12.149 15.345 12.089C15.231 12.029 15.105 11.998 14.977 12L12.75 12C12.626 12 12.505 12.03 12.396 12.089C12.287 12.147 12.194 12.231 12.126 12.334L11.25 13.646L8.874 10.084C8.814 9.993 8.734 9.917 8.642 9.86C8.549 9.803 8.444 9.767 8.336 9.754C8.228 9.742 8.118 9.753 8.015 9.788C7.933 9.815 7.856 9.857 7.788 9.91C7.72 9.964 7.661 10.028 7.614 10.101L6.349 12L2.206 12C2.153 12 2.1 11.989 2.052 11.967C2.003 11.946 1.96 11.914 1.924 11.874C1.889 11.834 1.863 11.787 1.847 11.737C1.621 11.034 1.504 10.301 1.5 9.562C1.501 8.543 1.77 7.541 2.281 6.658C2.791 5.775 3.525 5.041 4.408 4.531C5.291 4.02 6.293 3.751 7.312 3.75C9.248 3.75 10.943 4.583 12 5.99C13.057 4.583 14.752 3.75 16.688 3.75C17.707 3.751 18.709 4.02 19.592 4.531C20.475 5.041 21.209 5.775 21.719 6.658C22.23 7.541 22.499 8.543 22.5 9.562',
        true,
        false
      )
    ]
  ),
  'ภาพถ่าย': (
    [
      (
        'M20.25 3.75L3.75 3.75C3.487 3.75 3.228 3.819 3 3.951C2.772 4.083 2.583 4.272 2.451 4.5C2.319 4.728 2.25 4.987 2.25 5.25L2.25 18.75C2.25 19.013 2.319 19.272 2.451 19.5C2.583 19.728 2.772 19.917 3 20.049C3.228 20.181 3.487 20.25 3.75 20.25L20.25 20.25C20.513 20.25 20.772 20.181 21 20.049C21.228 19.917 21.417 19.728 21.549 19.5C21.681 19.272 21.75 19.013 21.75 18.75L21.75 5.25C21.75 4.987 21.681 4.728 21.549 4.5C21.417 4.272 21.228 4.083 21 3.951C20.772 3.819 20.513 3.75 20.25 3.75M20.25 5.25L20.25 14.883L17.806 12.44C17.62 12.253 17.388 12.12 17.133 12.051C16.879 11.983 16.611 11.983 16.357 12.051C16.103 12.12 15.871 12.253 15.684 12.44L13.809 14.315L9.684 10.19C9.498 10.004 9.266 9.87 9.012 9.802C8.758 9.734 8.49 9.734 8.236 9.802C7.982 9.87 7.75 10.004 7.564 10.19L3.75 14.003L3.75 5.25ZM3.75 16.125L8.625 11.25L16.125 18.75L3.75 18.75ZM20.25 18.75L18.247 18.75L14.872 15.375L16.747 13.5L20.25 17.004ZM13.5 9.375C13.5 9.153 13.566 8.935 13.69 8.75C13.813 8.565 13.989 8.421 14.194 8.336C14.4 8.25 14.626 8.228 14.844 8.272C15.063 8.315 15.263 8.422 15.42 8.58C15.578 8.737 15.685 8.937 15.728 9.156C15.772 9.374 15.75 9.6 15.664 9.806C15.579 10.011 15.435 10.187 15.25 10.31C15.065 10.434 14.847 10.5 14.625 10.5C14.428 10.5 14.234 10.448 14.062 10.349C13.891 10.251 13.749 10.109 13.651 9.938C13.552 9.766 13.5 9.572 13.5 9.375',
        true,
        false
      )
    ],
    [
      (
        'M20.25 3.75L3.75 3.75C3.487 3.75 3.228 3.819 3 3.951C2.772 4.083 2.583 4.272 2.451 4.5C2.319 4.728 2.25 4.987 2.25 5.25L2.25 18.75C2.25 19.013 2.319 19.272 2.451 19.5C2.583 19.728 2.772 19.917 3 20.049C3.228 20.181 3.487 20.25 3.75 20.25L20.25 20.25C20.513 20.25 20.772 20.181 21 20.049C21.228 19.917 21.417 19.728 21.549 19.5C21.681 19.272 21.75 19.013 21.75 18.75L21.75 5.25C21.75 4.987 21.681 4.728 21.549 4.5C21.417 4.272 21.228 4.083 21 3.951C20.772 3.819 20.513 3.75 20.25 3.75M14.625 8.25C14.847 8.25 15.065 8.316 15.25 8.44C15.435 8.563 15.579 8.739 15.664 8.944C15.75 9.15 15.772 9.376 15.728 9.594C15.685 9.813 15.578 10.013 15.42 10.17C15.263 10.328 15.063 10.435 14.844 10.478C14.626 10.522 14.4 10.5 14.194 10.414C13.989 10.329 13.813 10.185 13.69 10C13.566 9.815 13.5 9.597 13.5 9.375C13.5 9.178 13.552 8.984 13.651 8.812C13.749 8.641 13.891 8.499 14.062 8.401C14.234 8.302 14.428 8.25 14.625 8.25M20.25 18.75L3.75 18.75L3.75 15.065L8.094 10.719C8.187 10.626 8.304 10.559 8.431 10.525C8.558 10.491 8.692 10.491 8.819 10.525C8.946 10.559 9.063 10.626 9.156 10.719L15.469 17.031C15.581 17.143 15.725 17.216 15.882 17.241C16.038 17.266 16.199 17.241 16.34 17.169C16.481 17.097 16.596 16.982 16.668 16.841C16.74 16.7 16.765 16.539 16.741 16.383C16.716 16.226 16.642 16.081 16.53 15.969L14.874 14.315L16.219 12.969C16.312 12.876 16.428 12.809 16.555 12.775C16.682 12.741 16.816 12.741 16.943 12.775C17.07 12.809 17.186 12.876 17.279 12.969L20.25 15.944Z',
        true,
        false
      )
    ]
  ),
  'ฟอร์ม HOSxP': (
    [
      (
        'M20.031 7.719L14.781 2.469C14.711 2.4 14.628 2.345 14.537 2.307C14.446 2.269 14.349 2.25 14.25 2.25L5.25 2.25C4.987 2.25 4.728 2.319 4.5 2.451C4.272 2.583 4.083 2.772 3.951 3C3.819 3.228 3.75 3.487 3.75 3.75L3.75 20.25C3.75 20.513 3.819 20.772 3.951 21C4.083 21.228 4.272 21.417 4.5 21.549C4.728 21.681 4.987 21.75 5.25 21.75L18.75 21.75C19.013 21.75 19.272 21.681 19.5 21.549C19.728 21.417 19.917 21.228 20.049 21C20.181 20.772 20.25 20.513 20.25 20.25L20.25 8.25C20.25 8.151 20.231 8.054 20.193 7.963C20.155 7.872 20.1 7.789 20.031 7.719M15 4.81L17.69 7.5L15 7.5ZM18.75 20.25L5.25 20.25L5.25 3.75L13.5 3.75L13.5 8.25C13.5 8.382 13.535 8.511 13.6 8.625C13.666 8.739 13.761 8.834 13.875 8.9C13.989 8.965 14.118 9 14.25 9L18.75 9ZM15.75 12.75C15.75 12.882 15.715 13.011 15.65 13.125C15.584 13.239 15.489 13.334 15.375 13.4C15.261 13.465 15.132 13.5 15 13.5L9 13.5C8.842 13.5 8.687 13.45 8.559 13.357C8.431 13.264 8.336 13.132 8.287 12.982C8.238 12.831 8.238 12.669 8.287 12.518C8.336 12.368 8.431 12.236 8.559 12.143C8.687 12.05 8.842 12 9 12L15 12C15.132 12 15.261 12.035 15.375 12.1C15.489 12.166 15.584 12.261 15.65 12.375C15.715 12.489 15.75 12.618 15.75 12.75M15.75 15.75C15.75 15.882 15.715 16.011 15.65 16.125C15.584 16.239 15.489 16.334 15.375 16.4C15.261 16.465 15.132 16.5 15 16.5L9 16.5C8.842 16.5 8.687 16.45 8.559 16.357C8.431 16.264 8.336 16.132 8.287 15.982C8.238 15.831 8.238 15.669 8.287 15.518C8.336 15.368 8.431 15.236 8.559 15.143C8.687 15.05 8.842 15 9 15L15 15C15.132 15 15.261 15.035 15.375 15.1C15.489 15.166 15.584 15.261 15.65 15.375C15.715 15.489 15.75 15.618 15.75 15.75',
        true,
        false
      )
    ],
    [
      (
        'M20.031 7.719L14.781 2.469C14.711 2.4 14.628 2.345 14.537 2.307C14.446 2.269 14.349 2.25 14.25 2.25L5.25 2.25C4.987 2.25 4.728 2.319 4.5 2.451C4.272 2.583 4.083 2.772 3.951 3C3.819 3.228 3.75 3.487 3.75 3.75L3.75 20.25C3.75 20.513 3.819 20.772 3.951 21C4.083 21.228 4.272 21.417 4.5 21.549C4.728 21.681 4.987 21.75 5.25 21.75L18.75 21.75C19.013 21.75 19.272 21.681 19.5 21.549C19.728 21.417 19.917 21.228 20.049 21C20.181 20.772 20.25 20.513 20.25 20.25L20.25 8.25C20.25 8.151 20.231 8.054 20.193 7.963C20.155 7.872 20.1 7.789 20.031 7.719M15 16.5L9 16.5C8.842 16.5 8.687 16.45 8.559 16.357C8.431 16.264 8.336 16.132 8.287 15.982C8.238 15.831 8.238 15.669 8.287 15.518C8.336 15.368 8.431 15.236 8.559 15.143C8.687 15.05 8.842 15 9 15L15 15C15.158 15 15.313 15.05 15.441 15.143C15.569 15.236 15.664 15.368 15.713 15.518C15.762 15.669 15.762 15.831 15.713 15.982C15.664 16.132 15.569 16.264 15.441 16.357C15.313 16.45 15.158 16.5 15 16.5M15 13.5L9 13.5C8.842 13.5 8.687 13.45 8.559 13.357C8.431 13.264 8.336 13.132 8.287 12.982C8.238 12.831 8.238 12.669 8.287 12.518C8.336 12.368 8.431 12.236 8.559 12.143C8.687 12.05 8.842 12 9 12L15 12C15.158 12 15.313 12.05 15.441 12.143C15.569 12.236 15.664 12.368 15.713 12.518C15.762 12.669 15.762 12.831 15.713 12.982C15.664 13.132 15.569 13.264 15.441 13.357C15.313 13.45 15.158 13.5 15 13.5M14.25 8.25L14.25 4.125L18.375 8.25Z',
        true,
        false
      )
    ]
  ),
  'EMR': (
    [
      (
        'M20.12 18.621C20.54 18.201 20.826 17.667 20.942 17.085C21.058 16.503 20.998 15.899 20.771 15.351C20.545 14.803 20.16 14.334 19.667 14.004C19.173 13.674 18.593 13.498 18 13.498C17.406 13.498 16.826 13.674 16.332 14.004C15.839 14.334 15.455 14.803 15.228 15.351C15.001 15.899 14.941 16.503 15.057 17.085C15.173 17.667 15.46 18.201 15.879 18.621C15.488 18.87 15.147 19.19 14.873 19.564C14.599 19.938 14.396 20.359 14.275 20.807C14.241 20.934 14.242 21.068 14.276 21.195C14.31 21.322 14.377 21.438 14.47 21.531C14.564 21.624 14.68 21.691 14.807 21.725C14.87 21.741 14.935 21.75 15 21.75C15.11 21.75 15.218 21.726 15.317 21.679C15.417 21.633 15.505 21.565 15.575 21.481C15.646 21.397 15.697 21.298 15.725 21.192C15.99 20.196 16.926 19.5 18 19.5C19.074 19.5 20.01 20.196 20.275 21.192C20.307 21.322 20.373 21.44 20.466 21.536C20.558 21.632 20.675 21.701 20.804 21.736C20.932 21.772 21.068 21.773 21.196 21.738C21.325 21.704 21.443 21.636 21.536 21.542C21.63 21.447 21.697 21.329 21.73 21.2C21.763 21.071 21.761 20.935 21.725 20.807C21.604 20.359 21.401 19.937 21.127 19.564C20.852 19.19 20.511 18.87 20.12 18.621M18 15C18.297 15 18.587 15.088 18.833 15.253C19.08 15.418 19.272 15.652 19.386 15.926C19.499 16.2 19.529 16.502 19.471 16.793C19.413 17.084 19.27 17.351 19.061 17.561C18.851 17.77 18.584 17.913 18.293 17.971C18.002 18.029 17.7 17.999 17.426 17.886C17.152 17.772 16.918 17.58 16.753 17.333C16.588 17.087 16.5 16.797 16.5 16.5C16.5 16.237 16.569 15.978 16.701 15.75C16.833 15.522 17.022 15.333 17.25 15.201C17.478 15.069 17.737 15 18 15M20.25 6.75L12.31 6.75L9.75 4.19C9.611 4.05 9.446 3.939 9.264 3.863C9.082 3.788 8.887 3.749 8.69 3.75L3.75 3.75C3.487 3.75 3.228 3.819 3 3.951C2.772 4.083 2.583 4.272 2.451 4.5C2.319 4.728 2.25 4.987 2.25 5.25L2.25 18.807C2.25 19.06 2.317 19.309 2.443 19.528C2.57 19.747 2.752 19.929 2.971 20.056C3.19 20.183 3.439 20.25 3.692 20.25L11.303 20.25C11.461 20.25 11.615 20.2 11.743 20.107C11.871 20.014 11.967 19.882 12.016 19.732C12.065 19.581 12.065 19.419 12.016 19.268C11.967 19.118 11.871 18.986 11.743 18.893C11.615 18.8 11.461 18.75 11.303 18.75L3.75 18.75L3.75 8.25L20.25 8.25L20.25 11.25C20.25 11.408 20.3 11.563 20.393 11.691C20.486 11.819 20.618 11.914 20.768 11.963C20.919 12.012 21.081 12.012 21.232 11.963C21.382 11.914 21.514 11.819 21.607 11.691C21.7 11.563 21.75 11.408 21.75 11.25L21.75 8.25C21.75 7.987 21.681 7.728 21.549 7.5C21.417 7.272 21.228 7.083 21 6.951C20.772 6.819 20.513 6.75 20.25 6.75M8.69 5.25L10.19 6.75L3.75 6.75L3.75 5.25Z',
        true,
        false
      )
    ],
    [
      (
        'M21.725 20.807C21.764 20.955 21.757 21.113 21.705 21.257C21.652 21.402 21.556 21.526 21.43 21.615C21.304 21.703 21.154 21.75 21 21.75L15 21.75C14.847 21.75 14.698 21.703 14.572 21.615C14.447 21.528 14.351 21.404 14.298 21.26C14.245 21.117 14.237 20.961 14.275 20.812C14.396 20.365 14.598 19.943 14.873 19.569C15.147 19.195 15.488 18.875 15.879 18.625C15.46 18.206 15.174 17.671 15.058 17.089C14.942 16.507 15.001 15.904 15.228 15.356C15.455 14.807 15.84 14.339 16.333 14.009C16.826 13.679 17.407 13.503 18 13.503C18.593 13.503 19.174 13.679 19.667 14.009C20.16 14.339 20.545 14.807 20.772 15.356C20.999 15.904 21.058 16.507 20.942 17.089C20.826 17.671 20.54 18.206 20.121 18.625C20.511 18.874 20.852 19.193 21.126 19.566C21.401 19.939 21.604 20.36 21.725 20.807M21.75 8.25L21.75 11.25C21.75 11.408 21.7 11.563 21.607 11.691C21.514 11.819 21.382 11.914 21.232 11.963C21.081 12.012 20.919 12.012 20.768 11.963C20.618 11.914 20.486 11.819 20.393 11.691C20.3 11.563 20.25 11.408 20.25 11.25L20.25 8.25L3.75 8.25L3.75 18.75L11.303 18.75C11.461 18.75 11.615 18.8 11.743 18.893C11.871 18.986 11.967 19.118 12.016 19.268C12.065 19.419 12.065 19.581 12.016 19.732C11.967 19.882 11.871 20.014 11.743 20.107C11.615 20.2 11.461 20.25 11.303 20.25L3.692 20.25C3.439 20.25 3.19 20.183 2.971 20.056C2.752 19.93 2.57 19.748 2.444 19.529C2.317 19.31 2.25 19.061 2.25 18.808L2.25 5.25C2.25 4.987 2.319 4.728 2.451 4.5C2.583 4.272 2.772 4.083 3 3.951C3.228 3.819 3.487 3.75 3.75 3.75L8.69 3.75C8.887 3.749 9.082 3.788 9.264 3.863C9.446 3.939 9.611 4.05 9.75 4.19L12.31 6.75L20.25 6.75C20.513 6.75 20.772 6.819 21 6.951C21.228 7.083 21.417 7.272 21.549 7.5C21.681 7.728 21.75 7.987 21.75 8.25M10.19 6.75L8.69 5.25L3.75 5.25L3.75 6.75Z',
        true,
        false
      )
    ]
  ),
  'Progress note': (
    [
      (
        'M8.25 9C8.25 8.868 8.285 8.739 8.35 8.625C8.416 8.511 8.511 8.416 8.625 8.35C8.739 8.285 8.868 8.25 9 8.25L15 8.25C15.158 8.25 15.313 8.3 15.441 8.393C15.569 8.486 15.664 8.618 15.713 8.768C15.762 8.919 15.762 9.081 15.713 9.232C15.664 9.382 15.569 9.514 15.441 9.607C15.313 9.7 15.158 9.75 15 9.75L9 9.75C8.868 9.75 8.739 9.715 8.625 9.65C8.511 9.584 8.416 9.489 8.35 9.375C8.285 9.261 8.25 9.132 8.25 9M9 12.75L15 12.75C15.158 12.75 15.313 12.7 15.441 12.607C15.569 12.514 15.664 12.382 15.713 12.232C15.762 12.081 15.762 11.919 15.713 11.768C15.664 11.618 15.569 11.486 15.441 11.393C15.313 11.3 15.158 11.25 15 11.25L9 11.25C8.842 11.25 8.687 11.3 8.559 11.393C8.431 11.486 8.336 11.618 8.287 11.768C8.238 11.919 8.238 12.081 8.287 12.232C8.336 12.382 8.431 12.514 8.559 12.607C8.687 12.7 8.842 12.75 9 12.75M12 14.25L9 14.25C8.842 14.25 8.687 14.3 8.559 14.393C8.431 14.486 8.336 14.618 8.287 14.768C8.238 14.919 8.238 15.081 8.287 15.232C8.336 15.382 8.431 15.514 8.559 15.607C8.687 15.7 8.842 15.75 9 15.75L12 15.75C12.158 15.75 12.313 15.7 12.441 15.607C12.569 15.514 12.664 15.382 12.713 15.232C12.762 15.081 12.762 14.919 12.713 14.768C12.664 14.618 12.569 14.486 12.441 14.393C12.313 14.3 12.158 14.25 12 14.25M21 4.5L21 14.69C21.001 14.887 20.962 15.082 20.887 15.264C20.811 15.446 20.7 15.611 20.56 15.75L15.75 20.56C15.611 20.7 15.446 20.811 15.264 20.887C15.082 20.962 14.887 21.001 14.69 21L4.5 21C4.237 21 3.978 20.931 3.75 20.799C3.522 20.667 3.333 20.478 3.201 20.25C3.069 20.022 3 19.763 3 19.5L3 4.5C3 4.237 3.069 3.978 3.201 3.75C3.333 3.522 3.522 3.333 3.75 3.201C3.978 3.069 4.237 3 4.5 3L19.5 3C19.763 3 20.022 3.069 20.25 3.201C20.478 3.333 20.667 3.522 20.799 3.75C20.931 3.978 21 4.237 21 4.5M4.5 19.5L14.25 19.5L14.25 15C14.25 14.868 14.285 14.739 14.35 14.625C14.416 14.511 14.511 14.416 14.625 14.35C14.739 14.285 14.868 14.25 15 14.25L19.5 14.25L19.5 4.5L4.5 4.5ZM15.75 15.75L15.75 18.441L18.44 15.75Z',
        true,
        false
      )
    ],
    [
      (
        'M19.5 3L4.5 3C4.237 3 3.978 3.069 3.75 3.201C3.522 3.333 3.333 3.522 3.201 3.75C3.069 3.978 3 4.237 3 4.5L3 19.5C3 19.763 3.069 20.022 3.201 20.25C3.333 20.478 3.522 20.667 3.75 20.799C3.978 20.931 4.237 21 4.5 21L14.69 21C14.887 21 15.082 20.962 15.264 20.886C15.446 20.811 15.611 20.7 15.75 20.56L20.56 15.75C20.7 15.611 20.811 15.446 20.886 15.264C20.962 15.082 21 14.887 21 14.69L21 4.5C21 4.237 20.931 3.978 20.799 3.75C20.667 3.522 20.478 3.333 20.25 3.201C20.022 3.069 19.763 3 19.5 3M9 8.25L15 8.25C15.158 8.25 15.313 8.3 15.441 8.393C15.569 8.486 15.664 8.618 15.713 8.768C15.762 8.919 15.762 9.081 15.713 9.232C15.664 9.382 15.569 9.514 15.441 9.607C15.313 9.7 15.158 9.75 15 9.75L9 9.75C8.842 9.75 8.687 9.7 8.559 9.607C8.431 9.514 8.336 9.382 8.287 9.232C8.238 9.081 8.238 8.919 8.287 8.768C8.336 8.618 8.431 8.486 8.559 8.393C8.687 8.3 8.842 8.25 9 8.25M12 15.75L9 15.75C8.842 15.75 8.687 15.7 8.559 15.607C8.431 15.514 8.336 15.382 8.287 15.232C8.238 15.081 8.238 14.919 8.287 14.768C8.336 14.618 8.431 14.486 8.559 14.393C8.687 14.3 8.842 14.25 9 14.25L12 14.25C12.158 14.25 12.313 14.3 12.441 14.393C12.569 14.486 12.664 14.618 12.713 14.768C12.762 14.919 12.762 15.081 12.713 15.232C12.664 15.382 12.569 15.514 12.441 15.607C12.313 15.7 12.158 15.75 12 15.75M9 12.75C8.842 12.75 8.687 12.7 8.559 12.607C8.431 12.514 8.336 12.382 8.287 12.232C8.238 12.081 8.238 11.919 8.287 11.768C8.336 11.618 8.431 11.486 8.559 11.393C8.687 11.3 8.842 11.25 9 11.25L15 11.25C15.158 11.25 15.313 11.3 15.441 11.393C15.569 11.486 15.664 11.618 15.713 11.768C15.762 11.919 15.762 12.081 15.713 12.232C15.664 12.382 15.569 12.514 15.441 12.607C15.313 12.7 15.158 12.75 15 12.75ZM15 19.19L15 15L19.191 15Z',
        true,
        false
      )
    ]
  ),
  'นัดหมาย': (
    [
      (
        'M19.5 3L17.25 3L17.25 2.25C17.25 2.092 17.2 1.937 17.107 1.809C17.014 1.681 16.882 1.586 16.732 1.537C16.581 1.488 16.419 1.488 16.268 1.537C16.118 1.586 15.986 1.681 15.893 1.809C15.8 1.937 15.75 2.092 15.75 2.25L15.75 3L8.25 3L8.25 2.25C8.25 2.092 8.2 1.937 8.107 1.809C8.014 1.681 7.882 1.586 7.732 1.537C7.581 1.488 7.419 1.488 7.268 1.537C7.118 1.586 6.986 1.681 6.893 1.809C6.8 1.937 6.75 2.092 6.75 2.25L6.75 3L4.5 3C4.237 3 3.978 3.069 3.75 3.201C3.522 3.333 3.333 3.522 3.201 3.75C3.069 3.978 3 4.237 3 4.5L3 19.5C3 19.763 3.069 20.022 3.201 20.25C3.333 20.478 3.522 20.667 3.75 20.799C3.978 20.931 4.237 21 4.5 21L19.5 21C19.763 21 20.022 20.931 20.25 20.799C20.478 20.667 20.667 20.478 20.799 20.25C20.931 20.022 21 19.763 21 19.5L21 4.5C21 4.237 20.931 3.978 20.799 3.75C20.667 3.522 20.478 3.333 20.25 3.201C20.022 3.069 19.763 3 19.5 3M6.75 4.5L6.75 5.25C6.75 5.408 6.8 5.563 6.893 5.691C6.986 5.819 7.118 5.914 7.268 5.963C7.419 6.012 7.581 6.012 7.732 5.963C7.882 5.914 8.014 5.819 8.107 5.691C8.2 5.563 8.25 5.408 8.25 5.25L8.25 4.5L15.75 4.5L15.75 5.25C15.75 5.408 15.8 5.563 15.893 5.691C15.986 5.819 16.118 5.914 16.268 5.963C16.419 6.012 16.581 6.012 16.732 5.963C16.882 5.914 17.014 5.819 17.107 5.691C17.2 5.563 17.25 5.408 17.25 5.25L17.25 4.5L19.5 4.5L19.5 7.5L4.5 7.5L4.5 4.5ZM19.5 19.5L4.5 19.5L4.5 9L19.5 9ZM13.125 12.375C13.125 12.597 13.059 12.815 12.935 13C12.812 13.185 12.636 13.329 12.431 13.414C12.225 13.5 11.999 13.522 11.781 13.478C11.562 13.435 11.362 13.328 11.205 13.17C11.047 13.013 10.94 12.813 10.897 12.594C10.853 12.376 10.875 12.15 10.961 11.944C11.046 11.739 11.19 11.563 11.375 11.44C11.56 11.316 11.778 11.25 12 11.25C12.197 11.25 12.391 11.302 12.562 11.401C12.734 11.499 12.876 11.641 12.974 11.812C13.073 11.984 13.125 12.178 13.125 12.375M17.25 12.375C17.25 12.597 17.184 12.815 17.06 13C16.937 13.185 16.761 13.329 16.556 13.414C16.35 13.5 16.124 13.522 15.906 13.478C15.687 13.435 15.487 13.328 15.33 13.17C15.172 13.013 15.065 12.813 15.022 12.594C14.978 12.376 15 12.15 15.086 11.944C15.171 11.739 15.315 11.563 15.5 11.44C15.685 11.316 15.903 11.25 16.125 11.25C16.322 11.25 16.516 11.302 16.688 11.401C16.859 11.499 17.001 11.641 17.099 11.812C17.198 11.984 17.25 12.178 17.25 12.375M9 16.125C9 16.347 8.934 16.565 8.81 16.75C8.687 16.935 8.511 17.079 8.306 17.164C8.1 17.25 7.874 17.272 7.656 17.228C7.437 17.185 7.237 17.078 7.08 16.92C6.922 16.763 6.815 16.563 6.772 16.344C6.728 16.126 6.75 15.9 6.836 15.694C6.921 15.489 7.065 15.313 7.25 15.19C7.435 15.066 7.653 15 7.875 15C8.072 15 8.266 15.052 8.438 15.151C8.609 15.249 8.751 15.391 8.849 15.562C8.948 15.734 9 15.928 9 16.125M13.125 16.125C13.125 16.347 13.059 16.565 12.935 16.75C12.812 16.935 12.636 17.079 12.431 17.164C12.225 17.25 11.999 17.272 11.781 17.228C11.562 17.185 11.362 17.078 11.205 16.92C11.047 16.763 10.94 16.563 10.897 16.344C10.853 16.126 10.875 15.9 10.961 15.694C11.046 15.489 11.19 15.313 11.375 15.19C11.56 15.066 11.778 15 12 15C12.197 15 12.391 15.052 12.562 15.151C12.734 15.249 12.876 15.391 12.974 15.562C13.073 15.734 13.125 15.928 13.125 16.125M17.25 16.125C17.25 16.347 17.184 16.565 17.06 16.75C16.937 16.935 16.761 17.079 16.556 17.164C16.35 17.25 16.124 17.272 15.906 17.228C15.687 17.185 15.487 17.078 15.33 16.92C15.172 16.763 15.065 16.563 15.022 16.344C14.978 16.126 15 15.9 15.086 15.694C15.171 15.489 15.315 15.313 15.5 15.19C15.685 15.066 15.903 15 16.125 15C16.322 15 16.516 15.052 16.688 15.151C16.859 15.249 17.001 15.391 17.099 15.562C17.198 15.734 17.25 15.928 17.25 16.125',
        true,
        false
      )
    ],
    [
      (
        'M19.5 3L17.25 3L17.25 2.25C17.25 2.092 17.2 1.937 17.107 1.809C17.014 1.681 16.882 1.586 16.732 1.537C16.581 1.488 16.419 1.488 16.268 1.537C16.118 1.586 15.986 1.681 15.893 1.809C15.8 1.937 15.75 2.092 15.75 2.25L15.75 3L8.25 3L8.25 2.25C8.25 2.092 8.2 1.937 8.107 1.809C8.014 1.681 7.882 1.586 7.732 1.537C7.581 1.488 7.419 1.488 7.268 1.537C7.118 1.586 6.986 1.681 6.893 1.809C6.8 1.937 6.75 2.092 6.75 2.25L6.75 3L4.5 3C4.237 3 3.978 3.069 3.75 3.201C3.522 3.333 3.333 3.522 3.201 3.75C3.069 3.978 3 4.237 3 4.5L3 19.5C3 19.763 3.069 20.022 3.201 20.25C3.333 20.478 3.522 20.667 3.75 20.799C3.978 20.931 4.237 21 4.5 21L19.5 21C19.763 21 20.022 20.931 20.25 20.799C20.478 20.667 20.667 20.478 20.799 20.25C20.931 20.022 21 19.763 21 19.5L21 4.5C21 4.237 20.931 3.978 20.799 3.75C20.667 3.522 20.478 3.333 20.25 3.201C20.022 3.069 19.763 3 19.5 3M7.875 17.25C7.653 17.25 7.435 17.184 7.25 17.06C7.065 16.937 6.921 16.761 6.836 16.556C6.75 16.35 6.728 16.124 6.772 15.906C6.815 15.687 6.922 15.487 7.08 15.33C7.237 15.172 7.437 15.065 7.656 15.022C7.874 14.978 8.1 15 8.306 15.086C8.511 15.171 8.687 15.315 8.81 15.5C8.934 15.685 9 15.903 9 16.125C9 16.322 8.948 16.516 8.849 16.688C8.751 16.859 8.609 17.001 8.438 17.099C8.266 17.198 8.072 17.25 7.875 17.25M12 17.25C11.778 17.25 11.56 17.184 11.375 17.06C11.19 16.937 11.046 16.761 10.961 16.556C10.875 16.35 10.853 16.124 10.897 15.906C10.94 15.687 11.047 15.487 11.205 15.33C11.362 15.172 11.562 15.065 11.781 15.022C11.999 14.978 12.225 15 12.431 15.086C12.636 15.171 12.812 15.315 12.935 15.5C13.059 15.685 13.125 15.903 13.125 16.125C13.125 16.322 13.073 16.516 12.974 16.688C12.876 16.859 12.734 17.001 12.562 17.099C12.391 17.198 12.197 17.25 12 17.25M12 13.5C11.778 13.5 11.56 13.434 11.375 13.31C11.19 13.187 11.046 13.011 10.961 12.806C10.875 12.6 10.853 12.374 10.897 12.156C10.94 11.937 11.047 11.737 11.205 11.58C11.362 11.422 11.562 11.315 11.781 11.272C11.999 11.228 12.225 11.25 12.431 11.336C12.636 11.421 12.812 11.565 12.935 11.75C13.059 11.935 13.125 12.153 13.125 12.375C13.125 12.572 13.073 12.766 12.974 12.938C12.876 13.109 12.734 13.251 12.562 13.349C12.391 13.448 12.197 13.5 12 13.5M16.125 17.25C15.903 17.25 15.685 17.184 15.5 17.06C15.315 16.937 15.171 16.761 15.086 16.556C15 16.35 14.978 16.124 15.022 15.906C15.065 15.687 15.172 15.487 15.33 15.33C15.487 15.172 15.687 15.065 15.906 15.022C16.124 14.978 16.35 15 16.556 15.086C16.761 15.171 16.937 15.315 17.06 15.5C17.184 15.685 17.25 15.903 17.25 16.125C17.25 16.322 17.198 16.516 17.099 16.688C17.001 16.859 16.859 17.001 16.688 17.099C16.516 17.198 16.322 17.25 16.125 17.25M16.125 13.5C15.903 13.5 15.685 13.434 15.5 13.31C15.315 13.187 15.171 13.011 15.086 12.806C15 12.6 14.978 12.374 15.022 12.156C15.065 11.937 15.172 11.737 15.33 11.58C15.487 11.422 15.687 11.315 15.906 11.272C16.124 11.228 16.35 11.25 16.556 11.336C16.761 11.421 16.937 11.565 17.06 11.75C17.184 11.935 17.25 12.153 17.25 12.375C17.25 12.572 17.198 12.766 17.099 12.938C17.001 13.109 16.859 13.251 16.688 13.349C16.516 13.448 16.322 13.5 16.125 13.5M19.5 7.5L4.5 7.5L4.5 4.5L6.75 4.5L6.75 5.25C6.75 5.408 6.8 5.563 6.893 5.691C6.986 5.819 7.118 5.914 7.268 5.963C7.419 6.012 7.581 6.012 7.732 5.963C7.882 5.914 8.014 5.819 8.107 5.691C8.2 5.563 8.25 5.408 8.25 5.25L8.25 4.5L15.75 4.5L15.75 5.25C15.75 5.408 15.8 5.563 15.893 5.691C15.986 5.819 16.118 5.914 16.268 5.963C16.419 6.012 16.581 6.012 16.732 5.963C16.882 5.914 17.014 5.819 17.107 5.691C17.2 5.563 17.25 5.408 17.25 5.25L17.25 4.5L19.5 4.5Z',
        true,
        false
      )
    ]
  ),
  'ใบรับรองแพทย์': (
    [
      (
        'M12 12.75C12 12.882 11.965 13.011 11.9 13.125C11.834 13.239 11.739 13.334 11.625 13.4C11.511 13.465 11.382 13.5 11.25 13.5L6.75 13.5C6.592 13.5 6.437 13.45 6.309 13.357C6.181 13.264 6.086 13.132 6.037 12.982C5.988 12.831 5.988 12.669 6.037 12.518C6.086 12.368 6.181 12.236 6.309 12.143C6.437 12.05 6.592 12 6.75 12L11.25 12C11.382 12 11.511 12.035 11.625 12.1C11.739 12.166 11.834 12.261 11.9 12.375C11.965 12.489 12 12.618 12 12.75M11.25 9L6.75 9C6.592 9 6.437 9.05 6.309 9.143C6.181 9.236 6.086 9.368 6.037 9.518C5.988 9.669 5.988 9.831 6.037 9.982C6.086 10.132 6.181 10.264 6.309 10.357C6.437 10.45 6.592 10.5 6.75 10.5L11.25 10.5C11.408 10.5 11.563 10.45 11.691 10.357C11.819 10.264 11.914 10.132 11.963 9.982C12.012 9.831 12.012 9.669 11.963 9.518C11.914 9.368 11.819 9.236 11.691 9.143C11.563 9.05 11.408 9 11.25 9M21.75 15.138L21.75 21C21.751 21.132 21.717 21.262 21.652 21.377C21.587 21.492 21.492 21.588 21.378 21.655C21.264 21.721 21.134 21.756 21.002 21.757C20.869 21.757 20.74 21.722 20.625 21.656L18.375 20.368L16.125 21.656C16.01 21.722 15.881 21.757 15.748 21.757C15.616 21.756 15.486 21.721 15.372 21.655C15.258 21.588 15.163 21.492 15.098 21.377C15.033 21.262 14.999 21.132 15 21L15 18.75L3.75 18.75C3.487 18.75 3.228 18.681 3 18.549C2.772 18.417 2.583 18.228 2.451 18C2.319 17.772 2.25 17.513 2.25 17.25L2.25 5.25C2.25 4.987 2.319 4.728 2.451 4.5C2.583 4.272 2.772 4.083 3 3.951C3.228 3.819 3.487 3.75 3.75 3.75L20.25 3.75C20.513 3.75 20.772 3.819 21 3.951C21.228 4.083 21.417 4.272 21.549 4.5C21.681 4.728 21.75 4.987 21.75 5.25L21.75 8.112C22.384 8.719 22.842 9.486 23.075 10.332C23.308 11.178 23.308 12.072 23.075 12.918C22.842 13.764 22.384 14.531 21.75 15.138M15 17.25L15 15.138C14.349 14.51 13.885 13.712 13.661 12.835C13.437 11.959 13.461 11.036 13.732 10.173C14.002 9.309 14.508 8.537 15.191 7.945C15.875 7.352 16.711 6.961 17.604 6.817C18.498 6.672 19.414 6.779 20.25 7.125L20.25 5.25L3.75 5.25L3.75 17.25ZM20.25 16.125C19.656 16.373 19.019 16.501 18.375 16.501C17.731 16.501 17.094 16.373 16.5 16.125L16.5 19.708L18 18.849C18.113 18.785 18.242 18.751 18.372 18.751C18.503 18.751 18.631 18.785 18.744 18.849L20.244 19.708ZM21.75 11.625C21.75 10.958 21.552 10.305 21.181 9.75C20.81 9.195 20.283 8.762 19.667 8.507C19.05 8.251 18.371 8.185 17.717 8.315C17.062 8.445 16.46 8.767 15.989 9.239C15.517 9.71 15.195 10.312 15.065 10.967C14.935 11.621 15.001 12.3 15.257 12.917C15.512 13.533 15.945 14.06 16.5 14.431C17.055 14.802 17.708 15 18.375 15C18.967 15 19.549 14.844 20.062 14.548C20.576 14.252 21.002 13.826 21.298 13.312C21.594 12.799 21.75 12.217 21.75 11.625',
        true,
        false
      )
    ],
    [
      (
        'M21.75 8.112L21.75 5.25C21.75 4.987 21.681 4.728 21.549 4.5C21.417 4.272 21.228 4.083 21 3.951C20.772 3.819 20.513 3.75 20.25 3.75L3.75 3.75C3.487 3.75 3.228 3.819 3 3.951C2.772 4.083 2.583 4.272 2.451 4.5C2.319 4.728 2.25 4.987 2.25 5.25L2.25 17.25C2.25 17.513 2.319 17.772 2.451 18C2.583 18.228 2.772 18.417 3 18.549C3.228 18.681 3.487 18.75 3.75 18.75L15 18.75L15 21C14.999 21.132 15.033 21.262 15.098 21.377C15.163 21.492 15.258 21.588 15.372 21.655C15.486 21.721 15.616 21.756 15.748 21.757C15.881 21.757 16.01 21.722 16.125 21.656L18.375 20.368L20.625 21.656C20.74 21.722 20.869 21.757 21.002 21.757C21.134 21.756 21.264 21.721 21.378 21.655C21.492 21.588 21.587 21.492 21.652 21.377C21.717 21.262 21.751 21.132 21.75 21L21.75 15.138C22.384 14.531 22.842 13.764 23.075 12.918C23.308 12.072 23.308 11.178 23.075 10.332C22.842 9.486 22.384 8.719 21.75 8.112M12 13.5L6.75 13.5C6.592 13.5 6.437 13.45 6.309 13.357C6.181 13.264 6.086 13.132 6.037 12.982C5.988 12.831 5.988 12.669 6.037 12.518C6.086 12.368 6.181 12.236 6.309 12.143C6.437 12.05 6.592 12 6.75 12L12 12C12.158 12 12.313 12.05 12.441 12.143C12.569 12.236 12.664 12.368 12.713 12.518C12.762 12.669 12.762 12.831 12.713 12.982C12.664 13.132 12.569 13.264 12.441 13.357C12.313 13.45 12.158 13.5 12 13.5M12 10.5L6.75 10.5C6.592 10.5 6.437 10.45 6.309 10.357C6.181 10.264 6.086 10.132 6.037 9.982C5.988 9.831 5.988 9.669 6.037 9.518C6.086 9.368 6.181 9.236 6.309 9.143C6.437 9.05 6.592 9 6.75 9L12 9C12.158 9 12.313 9.05 12.441 9.143C12.569 9.236 12.664 9.368 12.713 9.518C12.762 9.669 12.762 9.831 12.713 9.982C12.664 10.132 12.569 10.264 12.441 10.357C12.313 10.45 12.158 10.5 12 10.5M20.25 19.707L18.75 18.848C18.637 18.784 18.508 18.75 18.378 18.75C18.247 18.75 18.119 18.784 18.006 18.848L16.506 19.707L16.506 16.125C17.1 16.373 17.737 16.501 18.381 16.501C19.024 16.501 19.662 16.373 20.256 16.125ZM18.375 15C17.708 15 17.055 14.802 16.5 14.431C15.945 14.06 15.512 13.533 15.257 12.917C15.001 12.3 14.935 11.621 15.065 10.967C15.195 10.312 15.517 9.71 15.989 9.239C16.46 8.767 17.062 8.445 17.717 8.315C18.371 8.185 19.05 8.251 19.667 8.507C20.283 8.762 20.81 9.195 21.181 9.75C21.552 10.305 21.75 10.958 21.75 11.625C21.75 12.217 21.594 12.799 21.298 13.312C21.002 13.826 20.576 14.252 20.062 14.548C19.549 14.844 18.967 15 18.375 15',
        true,
        false
      )
    ]
  ),
  'อุบัติเหตุ': (
    [
      (
        'M22.2 17.633L14.002 3.396C13.797 3.047 13.504 2.758 13.153 2.557C12.802 2.356 12.405 2.25 12 2.25C11.595 2.25 11.198 2.356 10.847 2.557C10.496 2.758 10.203 3.047 9.998 3.396L1.8 17.633C1.603 17.971 1.499 18.355 1.499 18.745C1.499 19.136 1.603 19.52 1.8 19.857C2.002 20.208 2.294 20.499 2.646 20.7C2.998 20.901 3.397 21.004 3.802 21L20.198 21C20.603 21.004 21.002 20.9 21.353 20.699C21.704 20.498 21.996 20.208 22.198 19.857C22.396 19.52 22.5 19.136 22.5 18.746C22.5 18.355 22.397 17.971 22.2 17.633M20.9 19.106C20.828 19.228 20.726 19.329 20.602 19.398C20.479 19.467 20.34 19.502 20.198 19.5L3.802 19.5C3.66 19.502 3.521 19.467 3.398 19.398C3.274 19.329 3.172 19.228 3.1 19.106C3.036 18.997 3.001 18.872 3.001 18.744C3.001 18.617 3.036 18.492 3.1 18.383L11.299 4.145C11.372 4.023 11.475 3.923 11.598 3.853C11.721 3.784 11.86 3.747 12.002 3.747C12.143 3.747 12.283 3.784 12.406 3.853C12.529 3.923 12.632 4.023 12.705 4.145L20.903 18.383C20.968 18.492 21.001 18.618 21 18.745C21 18.872 20.965 18.997 20.9 19.106M11.25 13.5L11.25 9.75C11.25 9.592 11.3 9.437 11.393 9.309C11.486 9.181 11.618 9.086 11.768 9.037C11.919 8.988 12.081 8.988 12.232 9.037C12.382 9.086 12.514 9.181 12.607 9.309C12.7 9.437 12.75 9.592 12.75 9.75L12.75 13.5C12.75 13.658 12.7 13.813 12.607 13.941C12.514 14.069 12.382 14.164 12.232 14.213C12.081 14.262 11.919 14.262 11.768 14.213C11.618 14.164 11.486 14.069 11.393 13.941C11.3 13.813 11.25 13.658 11.25 13.5M13.125 16.875C13.125 17.097 13.059 17.315 12.935 17.5C12.812 17.685 12.636 17.829 12.431 17.914C12.225 18 11.999 18.022 11.781 17.978C11.562 17.935 11.362 17.828 11.205 17.67C11.047 17.513 10.94 17.313 10.897 17.094C10.853 16.876 10.875 16.65 10.961 16.444C11.046 16.239 11.19 16.063 11.375 15.94C11.56 15.816 11.778 15.75 12 15.75C12.197 15.75 12.391 15.802 12.562 15.901C12.734 15.999 12.876 16.141 12.974 16.312C13.073 16.484 13.125 16.678 13.125 16.875',
        true,
        false
      )
    ],
    [
      (
        'M22.2 17.633L14.002 3.396C13.797 3.047 13.504 2.758 13.153 2.557C12.802 2.356 12.405 2.25 12 2.25C11.595 2.25 11.198 2.356 10.847 2.557C10.496 2.758 10.203 3.047 9.998 3.396L1.8 17.633C1.603 17.971 1.499 18.355 1.499 18.745C1.499 19.136 1.603 19.52 1.8 19.857C2.002 20.208 2.294 20.499 2.646 20.7C2.998 20.901 3.397 21.004 3.802 21L20.198 21C20.603 21.004 21.002 20.9 21.353 20.699C21.704 20.498 21.996 20.208 22.198 19.857C22.396 19.52 22.5 19.136 22.5 18.746C22.5 18.355 22.397 17.971 22.2 17.633M11.25 9.75C11.25 9.592 11.3 9.437 11.393 9.309C11.486 9.181 11.618 9.086 11.768 9.037C11.919 8.988 12.081 8.988 12.232 9.037C12.382 9.086 12.514 9.181 12.607 9.309C12.7 9.437 12.75 9.592 12.75 9.75L12.75 13.5C12.75 13.658 12.7 13.813 12.607 13.941C12.514 14.069 12.382 14.164 12.232 14.213C12.081 14.262 11.919 14.262 11.768 14.213C11.618 14.164 11.486 14.069 11.393 13.941C11.3 13.813 11.25 13.658 11.25 13.5ZM12 18C11.778 18 11.56 17.934 11.375 17.81C11.19 17.687 11.046 17.511 10.961 17.306C10.875 17.1 10.853 16.874 10.897 16.656C10.94 16.437 11.047 16.237 11.205 16.08C11.362 15.922 11.562 15.815 11.781 15.772C11.999 15.728 12.225 15.75 12.431 15.836C12.636 15.921 12.812 16.065 12.935 16.25C13.059 16.435 13.125 16.653 13.125 16.875C13.125 17.072 13.073 17.266 12.974 17.438C12.876 17.609 12.734 17.751 12.562 17.849C12.391 17.948 12.197 18 12 18',
        true,
        false
      )
    ]
  ),
  'X-ray': (
    [
      (
        'M21 3.75L21 7.5C21 7.658 20.95 7.813 20.857 7.941C20.764 8.069 20.632 8.164 20.482 8.213C20.331 8.262 20.169 8.262 20.018 8.213C19.868 8.164 19.736 8.069 19.643 7.941C19.55 7.813 19.5 7.658 19.5 7.5L19.5 4.5L16.5 4.5C16.342 4.5 16.187 4.45 16.059 4.357C15.931 4.264 15.836 4.132 15.787 3.982C15.738 3.831 15.738 3.669 15.787 3.518C15.836 3.368 15.931 3.236 16.059 3.143C16.187 3.05 16.342 3 16.5 3L20.25 3C20.382 3 20.511 3.035 20.625 3.1C20.739 3.166 20.834 3.261 20.9 3.375C20.965 3.489 21 3.618 21 3.75M7.5 19.5L4.5 19.5L4.5 16.5C4.5 16.342 4.45 16.187 4.357 16.059C4.264 15.931 4.132 15.836 3.982 15.787C3.831 15.738 3.669 15.738 3.518 15.787C3.368 15.836 3.236 15.931 3.143 16.059C3.05 16.187 3 16.342 3 16.5L3 20.25C3 20.382 3.035 20.511 3.1 20.625C3.166 20.739 3.261 20.834 3.375 20.9C3.489 20.965 3.618 21 3.75 21L7.5 21C7.658 21 7.813 20.95 7.941 20.857C8.069 20.764 8.164 20.632 8.213 20.482C8.262 20.331 8.262 20.169 8.213 20.018C8.164 19.868 8.069 19.736 7.941 19.643C7.813 19.55 7.658 19.5 7.5 19.5M20.25 15.75C20.118 15.75 19.989 15.785 19.875 15.85C19.761 15.916 19.666 16.011 19.6 16.125C19.535 16.239 19.5 16.368 19.5 16.5L19.5 19.5L16.5 19.5C16.342 19.5 16.187 19.55 16.059 19.643C15.931 19.736 15.836 19.868 15.787 20.018C15.738 20.169 15.738 20.331 15.787 20.482C15.836 20.632 15.931 20.764 16.059 20.857C16.187 20.95 16.342 21 16.5 21L20.25 21C20.382 21 20.511 20.965 20.625 20.9C20.739 20.834 20.834 20.739 20.9 20.625C20.965 20.511 21 20.382 21 20.25L21 16.5C21 16.368 20.965 16.239 20.9 16.125C20.834 16.011 20.739 15.916 20.625 15.85C20.511 15.785 20.382 15.75 20.25 15.75M3.75 8.25C3.882 8.25 4.011 8.215 4.125 8.15C4.239 8.084 4.334 7.989 4.4 7.875C4.465 7.761 4.5 7.632 4.5 7.5L4.5 4.5L7.5 4.5C7.658 4.5 7.813 4.45 7.941 4.357C8.069 4.264 8.164 4.132 8.213 3.982C8.262 3.831 8.262 3.669 8.213 3.518C8.164 3.368 8.069 3.236 7.941 3.143C7.813 3.05 7.658 3 7.5 3L3.75 3C3.618 3 3.489 3.035 3.375 3.1C3.261 3.166 3.166 3.261 3.1 3.375C3.035 3.489 3 3.618 3 3.75L3 7.5C3 7.632 3.035 7.761 3.1 7.875C3.166 7.989 3.261 8.084 3.375 8.15C3.489 8.215 3.618 8.25 3.75 8.25M7.5 6.75L16.5 6.75C16.632 6.75 16.761 6.785 16.875 6.85C16.989 6.916 17.084 7.011 17.15 7.125C17.215 7.239 17.25 7.368 17.25 7.5L17.25 16.5C17.25 16.632 17.215 16.761 17.15 16.875C17.084 16.989 16.989 17.084 16.875 17.15C16.761 17.215 16.632 17.25 16.5 17.25L7.5 17.25C7.368 17.25 7.239 17.215 7.125 17.15C7.011 17.084 6.916 16.989 6.85 16.875C6.785 16.761 6.75 16.632 6.75 16.5L6.75 7.5C6.75 7.368 6.785 7.239 6.85 7.125C6.916 7.011 7.011 6.916 7.125 6.85C7.239 6.785 7.368 6.75 7.5 6.75M8.25 15.75L15.75 15.75L15.75 8.25L8.25 8.25Z',
        true,
        false
      )
    ],
    [
      (
        'M21 3.75L21 7.5C21 7.658 20.95 7.813 20.857 7.941C20.764 8.069 20.632 8.164 20.482 8.213C20.331 8.262 20.169 8.262 20.018 8.213C19.868 8.164 19.736 8.069 19.643 7.941C19.55 7.813 19.5 7.658 19.5 7.5L19.5 4.5L16.5 4.5C16.342 4.5 16.187 4.45 16.059 4.357C15.931 4.264 15.836 4.132 15.787 3.982C15.738 3.831 15.738 3.669 15.787 3.518C15.836 3.368 15.931 3.236 16.059 3.143C16.187 3.05 16.342 3 16.5 3L20.25 3C20.382 3 20.511 3.035 20.625 3.1C20.739 3.166 20.834 3.261 20.9 3.375C20.965 3.489 21 3.618 21 3.75M7.5 19.5L4.5 19.5L4.5 16.5C4.5 16.342 4.45 16.187 4.357 16.059C4.264 15.931 4.132 15.836 3.982 15.787C3.831 15.738 3.669 15.738 3.518 15.787C3.368 15.836 3.236 15.931 3.143 16.059C3.05 16.187 3 16.342 3 16.5L3 20.25C3 20.382 3.035 20.511 3.1 20.625C3.166 20.739 3.261 20.834 3.375 20.9C3.489 20.965 3.618 21 3.75 21L7.5 21C7.658 21 7.813 20.95 7.941 20.857C8.069 20.764 8.164 20.632 8.213 20.482C8.262 20.331 8.262 20.169 8.213 20.018C8.164 19.868 8.069 19.736 7.941 19.643C7.813 19.55 7.658 19.5 7.5 19.5M20.25 15.75C20.118 15.75 19.989 15.785 19.875 15.85C19.761 15.916 19.666 16.011 19.6 16.125C19.535 16.239 19.5 16.368 19.5 16.5L19.5 19.5L16.5 19.5C16.342 19.5 16.187 19.55 16.059 19.643C15.931 19.736 15.836 19.868 15.787 20.018C15.738 20.169 15.738 20.331 15.787 20.482C15.836 20.632 15.931 20.764 16.059 20.857C16.187 20.95 16.342 21 16.5 21L20.25 21C20.382 21 20.511 20.965 20.625 20.9C20.739 20.834 20.834 20.739 20.9 20.625C20.965 20.511 21 20.382 21 20.25L21 16.5C21 16.368 20.965 16.239 20.9 16.125C20.834 16.011 20.739 15.916 20.625 15.85C20.511 15.785 20.382 15.75 20.25 15.75M3.75 8.25C3.882 8.25 4.011 8.215 4.125 8.15C4.239 8.084 4.334 7.989 4.4 7.875C4.465 7.761 4.5 7.632 4.5 7.5L4.5 4.5L7.5 4.5C7.658 4.5 7.813 4.45 7.941 4.357C8.069 4.264 8.164 4.132 8.213 3.982C8.262 3.831 8.262 3.669 8.213 3.518C8.164 3.368 8.069 3.236 7.941 3.143C7.813 3.05 7.658 3 7.5 3L3.75 3C3.618 3 3.489 3.035 3.375 3.1C3.261 3.166 3.166 3.261 3.1 3.375C3.035 3.489 3 3.618 3 3.75L3 7.5C3 7.632 3.035 7.761 3.1 7.875C3.166 7.989 3.261 8.084 3.375 8.15C3.489 8.215 3.618 8.25 3.75 8.25M6.75 7.5L6.75 16.5C6.75 16.632 6.785 16.761 6.85 16.875C6.916 16.989 7.011 17.084 7.125 17.15C7.239 17.215 7.368 17.25 7.5 17.25L16.5 17.25C16.632 17.25 16.761 17.215 16.875 17.15C16.989 17.084 17.084 16.989 17.15 16.875C17.215 16.761 17.25 16.632 17.25 16.5L17.25 7.5C17.25 7.368 17.215 7.239 17.15 7.125C17.084 7.011 16.989 6.916 16.875 6.85C16.761 6.785 16.632 6.75 16.5 6.75L7.5 6.75C7.368 6.75 7.239 6.785 7.125 6.85C7.011 6.916 6.916 7.011 6.85 7.125C6.785 7.239 6.75 7.368 6.75 7.5',
        true,
        false
      )
    ]
  ),
  'Observe': (
    [
      (
        'M23.185 11.696C23.152 11.622 22.358 9.861 20.593 8.095C18.241 5.743 15.27 4.5 12 4.5C8.73 4.5 5.759 5.743 3.407 8.095C1.642 9.861 0.844 11.625 0.815 11.696C0.772 11.792 0.75 11.896 0.75 12.001C0.75 12.106 0.772 12.21 0.815 12.306C0.847 12.38 1.642 14.14 3.407 15.906C5.759 18.257 8.73 19.5 12 19.5C15.27 19.5 18.241 18.257 20.593 15.906C22.358 14.14 23.152 12.38 23.185 12.306C23.228 12.21 23.25 12.106 23.25 12.001C23.25 11.896 23.228 11.792 23.185 11.696M12 18C9.114 18 6.593 16.951 4.507 14.883C3.65 14.031 2.922 13.06 2.344 12C2.922 10.94 3.65 9.969 4.507 9.117C6.593 7.049 9.114 6 12 6C14.886 6 17.407 7.049 19.493 9.117C20.351 9.968 21.081 10.939 21.661 12C20.985 13.262 18.04 18 12 18M12 7.5C11.11 7.5 10.24 7.764 9.5 8.258C8.76 8.753 8.183 9.456 7.843 10.278C7.502 11.1 7.413 12.005 7.586 12.878C7.76 13.751 8.189 14.553 8.818 15.182C9.447 15.811 10.249 16.24 11.122 16.414C11.995 16.587 12.9 16.498 13.722 16.157C14.544 15.817 15.247 15.24 15.742 14.5C16.236 13.76 16.5 12.89 16.5 12C16.499 11.21 16.291 10.435 15.896 9.751C15.501 9.067 14.933 8.499 14.249 8.104C13.565 7.709 12.79 7.501 12 7.5M12 15C11.407 15 10.827 14.824 10.333 14.494C9.84 14.165 9.455 13.696 9.228 13.148C9.001 12.6 8.942 11.997 9.058 11.415C9.173 10.833 9.459 10.298 9.879 9.879C10.298 9.459 10.833 9.173 11.415 9.058C11.997 8.942 12.6 9.001 13.148 9.228C13.696 9.455 14.165 9.84 14.494 10.333C14.824 10.827 15 11.407 15 12C15 12.527 14.861 13.044 14.598 13.5C14.335 13.956 13.956 14.335 13.5 14.598C13.044 14.861 12.527 15 12 15',
        true,
        false
      )
    ],
    [
      (
        'M23.185 11.696C23.152 11.622 22.358 9.861 20.593 8.095C18.241 5.743 15.27 4.5 12 4.5C8.73 4.5 5.759 5.743 3.407 8.095C1.642 9.861 0.844 11.625 0.815 11.696C0.772 11.792 0.75 11.896 0.75 12.001C0.75 12.106 0.772 12.21 0.815 12.306C0.847 12.38 1.642 14.14 3.407 15.906C5.759 18.257 8.73 19.5 12 19.5C15.27 19.5 18.241 18.257 20.593 15.906C22.358 14.14 23.152 12.38 23.185 12.306C23.228 12.21 23.25 12.106 23.25 12.001C23.25 11.896 23.228 11.792 23.185 11.696M12 15.75C11.258 15.75 10.533 15.53 9.917 15.118C9.3 14.706 8.819 14.12 8.535 13.435C8.252 12.75 8.177 11.996 8.322 11.268C8.467 10.541 8.824 9.873 9.348 9.348C9.873 8.824 10.541 8.467 11.268 8.322C11.996 8.177 12.75 8.252 13.435 8.535C14.12 8.819 14.706 9.3 15.118 9.917C15.53 10.533 15.75 11.258 15.75 12C15.75 12.658 15.577 13.305 15.248 13.875C14.918 14.445 14.445 14.918 13.875 15.248C13.305 15.577 12.658 15.75 12 15.75',
        true,
        false
      )
    ]
  ),
  'การวินิจฉัย': (
    [
      (
        'M12.75 7.5L12.75 11.575L16.136 13.607C16.272 13.688 16.379 13.811 16.441 13.957C16.502 14.103 16.517 14.264 16.481 14.419C16.445 14.573 16.362 14.712 16.242 14.816C16.123 14.92 15.973 14.983 15.816 14.997C15.658 15.011 15.5 14.975 15.364 14.893L11.614 12.643C11.503 12.576 11.411 12.482 11.347 12.369C11.283 12.257 11.25 12.129 11.25 12L11.25 7.5C11.25 7.342 11.3 7.187 11.393 7.059C11.486 6.931 11.618 6.836 11.768 6.787C11.919 6.738 12.081 6.738 12.232 6.787C12.382 6.836 12.514 6.931 12.607 7.059C12.7 7.187 12.75 7.342 12.75 7.5M12 3C10.817 2.997 9.645 3.229 8.552 3.682C7.459 4.135 6.467 4.8 5.633 5.639C4.951 6.329 4.345 6.993 3.75 7.688L3.75 6C3.75 5.842 3.7 5.687 3.607 5.559C3.514 5.431 3.382 5.336 3.232 5.287C3.081 5.238 2.919 5.238 2.768 5.287C2.618 5.336 2.486 5.431 2.393 5.559C2.3 5.687 2.25 5.842 2.25 6L2.25 9.75C2.25 9.882 2.285 10.011 2.35 10.125C2.416 10.239 2.511 10.334 2.625 10.4C2.739 10.465 2.868 10.5 3 10.5L6.75 10.5C6.908 10.5 7.063 10.45 7.191 10.357C7.319 10.264 7.414 10.132 7.463 9.982C7.512 9.831 7.512 9.669 7.463 9.518C7.414 9.368 7.319 9.236 7.191 9.143C7.063 9.05 6.908 9 6.75 9L4.594 9C5.264 8.211 5.932 7.467 6.693 6.697C7.735 5.654 9.062 4.942 10.506 4.649C11.951 4.357 13.45 4.496 14.816 5.05C16.182 5.604 17.354 6.549 18.187 7.766C19.019 8.982 19.474 10.418 19.495 11.891C19.517 13.365 19.103 14.813 18.306 16.053C17.51 17.293 16.365 18.272 15.016 18.865C13.667 19.459 12.172 19.641 10.72 19.39C9.267 19.14 7.92 18.466 6.848 17.454C6.733 17.346 6.586 17.276 6.429 17.256C6.272 17.235 6.112 17.265 5.973 17.341C5.834 17.417 5.722 17.535 5.655 17.678C5.587 17.821 5.566 17.983 5.595 18.138C5.624 18.294 5.702 18.437 5.817 18.546C7.04 19.699 8.561 20.488 10.209 20.821C11.857 21.155 13.565 21.02 15.14 20.432C16.715 19.845 18.094 18.827 19.121 17.496C20.148 16.165 20.781 14.572 20.949 12.9C21.117 11.227 20.813 9.541 20.072 8.032C19.331 6.523 18.182 5.252 16.755 4.362C15.329 3.473 13.681 3.001 12 3',
        true,
        false
      )
    ],
    [
      (
        'M21 12C21 13.758 20.485 15.477 19.519 16.946C18.553 18.414 17.178 19.568 15.564 20.264C13.95 20.96 12.167 21.169 10.436 20.863C8.705 20.558 7.101 19.752 5.823 18.546C5.708 18.437 5.63 18.294 5.601 18.138C5.571 17.983 5.592 17.821 5.66 17.678C5.728 17.535 5.84 17.417 5.979 17.341C6.118 17.265 6.278 17.235 6.435 17.256C6.592 17.276 6.739 17.346 6.854 17.454C7.926 18.466 9.273 19.139 10.726 19.39C12.178 19.64 13.673 19.457 15.022 18.864C16.371 18.27 17.515 17.291 18.312 16.051C19.108 14.811 19.522 13.363 19.5 11.889C19.478 10.415 19.023 8.98 18.19 7.764C17.358 6.547 16.185 5.603 14.82 5.049C13.454 4.495 11.954 4.356 10.51 4.649C9.065 4.942 7.739 5.654 6.697 6.697C6.376 7.022 6.061 7.352 5.752 7.688L7.281 9.219C7.386 9.324 7.457 9.458 7.486 9.604C7.515 9.749 7.5 9.9 7.443 10.037C7.387 10.174 7.29 10.291 7.167 10.374C7.044 10.456 6.898 10.5 6.75 10.5L3 10.5C2.868 10.5 2.739 10.465 2.625 10.4C2.511 10.334 2.416 10.239 2.35 10.125C2.285 10.011 2.25 9.882 2.25 9.75L2.25 6C2.25 5.852 2.294 5.706 2.376 5.583C2.459 5.46 2.576 5.363 2.713 5.307C2.85 5.25 3.001 5.235 3.146 5.264C3.292 5.293 3.426 5.364 3.531 5.469L4.688 6.628C4.989 6.301 5.301 5.972 5.631 5.639C6.889 4.379 8.493 3.52 10.239 3.172C11.985 2.823 13.796 3.001 15.442 3.682C17.087 4.363 18.494 5.517 19.483 6.997C20.472 8.478 21 10.219 21 12M12 6.75C11.868 6.75 11.739 6.785 11.625 6.85C11.511 6.916 11.416 7.011 11.35 7.125C11.285 7.239 11.25 7.368 11.25 7.5L11.25 12C11.25 12.129 11.283 12.257 11.347 12.369C11.411 12.482 11.503 12.576 11.614 12.643L15.364 14.893C15.5 14.975 15.658 15.011 15.816 14.997C15.973 14.983 16.123 14.92 16.242 14.816C16.362 14.712 16.445 14.573 16.481 14.419C16.517 14.264 16.502 14.103 16.441 13.957C16.379 13.811 16.272 13.688 16.136 13.607L12.75 11.575L12.75 7.5C12.75 7.368 12.715 7.239 12.65 7.125C12.584 7.011 12.489 6.916 12.375 6.85C12.261 6.785 12.132 6.75 12 6.75',
        true,
        false
      )
    ]
  ),
};

/// ภาพประกอบ hero การ์ดสัญญาณชีพ แยกเลเยอร์ (จอผู้ป่วย การ์ดค่า การ์ดกราฟ ป้ายลูกศรวน)
/// ปรากฏ: ชิ้นส่วนทยอยเข้า (ทรงกลม → การ์ดหลัง → เส้นชีพจรวาด → การ์ดหน้า → หัวใจ → ป้าย)
/// idle วน: การ์ดลอยสวนกัน หัวใจเต้น 2 จังหวะ เส้นชีพจรวาดใหม่ ลูกศรหมุน 1 รอบ
class _RemeasureArt extends StatefulWidget {
  const _RemeasureArt();
  @override
  State<_RemeasureArt> createState() => _RemeasureArtState();
}

class _RemeasureArtState extends State<_RemeasureArt>
    with TickerProviderStateMixin {
  // ท่าเข้าเล่นครั้งเดียว (ไม่วนแล้ว 2026-10-22) แล้วอยู่ใน idle
  late final AnimationController _in = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4200))
    ..forward();

  // idle: การ์ดกลางนิ่ง · หัวใจเต้น การ์ดข้างลอยสวนกัน เส้นกราฟวาดใหม่ · เล่น 3 รอบแล้วพัก
  // (วนตลอด = ทั้งหน้าที่มีฉาก 3D/WebView ต้อง composite ใหม่ทุกเฟรม → กระตุกทั้งแอป)
  late final AnimationController _loop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4200))
    ..repeat(count: 3);

  @override
  void dispose() {
    _in.dispose();
    _loop.dispose();
    super.dispose();
  }

  static Widget _img(String k) => Image.asset('assets/images/er_vs_rm2_$k.png',
      fit: BoxFit.contain, gaplessPlayback: true);

  @override
  Widget build(BuildContext context) => RepaintBoundary(
          child: AnimatedBuilder(
        animation: Listenable.merge([_in, _loop]),
        builder: (context, _) {
          // ช่วงเข้าของแต่ละชิ้น (0..1)
          double seg(double a, double b, [Curve c = Curves.easeOutCubic]) =>
              c.transform(((_in.value - a) / (b - a)).clamp(0.0, 1.0));
          final t = _loop.value;
          final wave = math.sin(t * 2 * math.pi);
          // หัวใจเต้น 2 จังหวะต้นรอบ
          double beat(double c) {
            final d = ((t - c).abs() / 0.07).clamp(0.0, 1.0);
            return 0.5 + 0.5 * math.cos(math.pi * d);
          }

          // story ตอนเข้า: หัวใจโผล่แล้วเต้นแรก 2 จังหวะ (ก่อน idle)
          double bump(double c) {
            final d = ((_in.value - c).abs() / 0.04).clamp(0.0, 1.0);
            return 0.5 + 0.5 * math.cos(math.pi * d);
          }

          final firstBeat = math.max(bump(0.66), bump(0.73));
          final heart = 1.0 +
              (_in.value < 1.0
                  ? 0.1 * firstBeat
                  : 0.07 * math.max(beat(0.1), beat(0.24)));
          // เส้นชีพจร: วาดครั้งเดียวตอนปรากฏ แล้วค้างไว้
          final draw = _in.value < 1.0 ? seg(0.8, 1.0) : 1.0;

          Widget part(String k,
                  {double dx = 0.0,
                  double dy = 0.0,
                  double scale = 1.0,
                  double turn = 0.0,
                  double op = 1.0,
                  Alignment at = Alignment.center}) =>
              Positioned.fill(
                child: Opacity(
                  opacity: op.clamp(0.0, 1.0),
                  child: FractionalTranslation(
                    translation: Offset(dx, dy),
                    child: Transform.rotate(
                      angle: turn * 2 * math.pi,
                      alignment: at,
                      child: Transform.scale(
                          scale: scale, alignment: at, child: _img(k)),
                    ),
                  ),
                ),
              );

          // การ์ดกลางหมุน 3 มิติ: พลิกขึ้นจากด้านล่าง (rotateX 80° → 0 รอบขอบล่าง + เอียง Y เล็กน้อย มีมุมมอง)
          // extrusion: ซ้อนชั้นหลังหลายชั้นเลื่อนแกน z (สีเข้มลง) = ความหนาของการ์ดตอนหมุน
          // ด้านหน้า/หลังสลับลำดับวาดตามทิศที่หันเข้าหากล้อง
          Widget flip3d(String kName, double x, double y, double op, double sc,
              Alignment at) {
            const n = 5, depth = 0.8;
            // หันหน้าเข้ากล้อง = วาดชั้นลึกก่อน หน้าการ์ดทีหลัง · หันหลัง = กลับลำดับ (หลังการ์ดสีเรียบอยู่บน)
            final facing = math.cos(y) * math.cos(x) >= 0.0;
            Widget layer(int k) {
              Widget img = _img(kName);
              if (k > 0 || !facing) {
                img = ColorFiltered(
                  colorFilter: ColorFilter.mode(
                      k == n - 1
                          ? const Color(0xFFDDE3EE)
                          : const Color(0xFFB9C3D6),
                      BlendMode.srcATop),
                  child: img,
                );
              }
              return Positioned.fill(
                child: Transform(
                  alignment: at,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0025)
                    ..rotateX(x)
                    ..rotateY(y)
                    ..translateByDouble(0.0, 0.0, k * depth, 1.0)
                    ..scaleByDouble(sc, sc, 1.0, 1.0),
                  child: img,
                ),
              );
            }

            return Positioned.fill(
              child: Opacity(
                opacity: op.clamp(0.0, 1.0),
                child: Stack(children: [
                  if (facing)
                    for (var k = n - 1; k >= 0; k--) layer(k)
                  else
                    for (var k = 0; k < n; k++) layer(k),
                ]),
              ),
            );
          }

          // จุดกำเนิด = กลางวงกลม · ชิ้นส่วนพุ่งออกจากจุดนี้ไปที่ของตัวเอง (เด้งเลยนิด แล้วเข้าที่)
          const core = Offset(0.52, 0.45);
          ({double dx, double dy, double sc, double rot, double op}) emerge(
              double a, double b, Offset home) {
            final raw = ((_in.value - a) / (b - a)).clamp(0.0, 1.0);
            final m = Curves.easeOutQuart.transform(raw);
            final o = Curves.easeOut.transform((raw / 0.6).clamp(0.0, 1.0));
            final back = 1.0 - m;
            return (
              dx: (core.dx - home.dx) * back,
              dy: (core.dy - home.dy) * back,
              sc: 0.7 + 0.3 * m,
              rot: -0.04 * back,
              op: o,
            );
          }

          // การ์ดกลาง (จอ + หัวใจ): พลิก 3 มิติขึ้นจากด้านล่าง (เด้งเลยนิดแล้วเข้าที่)
          // story ตอนเข้า (2026-10-22):
          // 1 การ์ดจอหมุนขึ้นจากล่าง จบท่าเอียง → 2 เส้นสแกนกวาดจอบนลงล่าง
          // → 3 หัวใจโผล่ตอนสแกนผ่าน แล้วเต้น 2 จังหวะ → 4 บันทึกซ้ายเขียนออกจากซ้ายไปขวา
          // → 5 การ์ดกราฟขวาโผล่ เส้นชีพจรวาด
          final rise = Curves.easeOutQuart
              .transform(((_in.value - 0.02) / 0.45).clamp(0.0, 1.0));
          final riseOp = Curves.easeOut
              .transform(((_in.value - 0.02) / 0.3).clamp(0.0, 1.0));
          final scanRaw = ((_in.value - 0.36) / 0.26).clamp(0.0, 1.0);
          final scan = Curves.easeInOut.transform(scanRaw);
          final scanOp = 0.6 * math.sin(math.pi * scanRaw);
          // หมุนรอบแกนตั้งครึ่งรอบ + พลิกจากเอนหลัง ขณะลอยขึ้นจากใต้ภาพ
          // การ์ดกลางหมุนขึ้นมาจบที่ท่าเอียงเลย (ไม่ตั้งตรงก่อน) แล้วค้างไว้ หันขวา เอนหลังนิด
          final tilt = rise;
          final tiltX = 0.2 * tilt;
          final tiltY = 0.45 * tilt;
          final flipX = -0.45 * (1.0 - rise) + tiltX;
          final flipY = -0.35 * (1.0 - rise) + tiltY;
          final sc = (
            dx: 0.0,
            dy: 0.18 * (1.0 - rise),
            sc: 0.96 + 0.04 * rise,
            rot: 0.0,
            op: riseOp,
          );
          final ht = emerge(0.44, 0.62, const Offset(0.508, 0.333));
          // การ์ดรอบ ๆ: out = ทิศที่สไลด์ออก (-1 ซ้าย / 1 ขวา)
          Widget side(
              {required double a,
              required double b,
              required double out,
              required double z,
              required double float,
              required Widget child}) {
            final raw = ((_in.value - a) / (b - a)).clamp(0.0, 1.0);
            final m = Curves.easeOutQuart.transform(raw);
            final o = Curves.easeOut.transform((raw / 0.7).clamp(0.0, 1.0));
            final back = 1.0 - m;
            return Positioned.fill(
              child: Opacity(
                opacity: o,
                child: Transform(
                  alignment: const Alignment(0.016, 0.6),
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0025)
                    ..rotateX(tiltX)
                    ..rotateY(tiltY + 0.18 * out * back)
                    ..translateByDouble(
                        -0.08 * 150.0 * out * back,
                        (0.008 * wave * float) * 150.0,
                        z * (0.4 + 0.6 * m),
                        1.0),
                  child: SizedBox.expand(child: child),
                ),
              ),
            );
          }

          // ทุกอย่างที่อยู่บนจอการ์ดกลาง เอียงตามการ์ด (ลอยหน้าจอ z)
          Widget onScreen(double z, Widget child) => Transform(
                alignment: const Alignment(0.016, 0.6),
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0025)
                  ..rotateX(tiltX)
                  ..rotateY(tiltY)
                  ..translateByDouble(0.0, 0.0, z * tilt, 1.0),
                child: SizedBox.expand(child: child),
              );
          const heartAt = Alignment(0.016, -0.334);
          // ขอบล่างฟุ้ง: ไล่จางหายลงล่าง (ShaderMask dstIn)
          return ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                    stops: [0.0, 0.44, 0.74],
                  ).createShader(r),
              child: Stack(clipBehavior: Clip.none, children: [
                // ไม่มีวงกลมพื้นหลัง (2026-10-20): ชิ้นส่วนโผล่จากกลางภาพ
                FractionalTranslation(
                  translation: Offset(0.0, sc.dy),
                  child: SizedBox.expand(
                    child: Stack(children: [
                      flip3d('screen', flipX, flipY, sc.op, sc.sc,
                          const Alignment(0.016, 0.6)),
                    ]),
                  ),
                ),
                // เส้นสแกนกวาดจอ (บนลงล่าง) ในกรอบจอฟ้า
                if (scanOp > 0.0)
                  onScreen(
                    -2.0,
                    LayoutBuilder(builder: (context, k) {
                      final w = k.maxWidth, h = k.maxHeight;
                      return Stack(children: [
                        Positioned(
                          left: w * 0.315,
                          width: w * 0.39,
                          top: h * (0.19 + 0.4 * scan) - 7.0,
                          height: 14.0,
                          child: Opacity(
                            opacity: scanOp,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x00FFFFFF),
                                    Color(0xE6FFFFFF),
                                    Color(0x00FFFFFF),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ]);
                    }),
                  ),
                // หัวใจโผล่ตอนสแกนผ่าน · เอียงตามการ์ดกลาง ลอยหน้าการ์ดนิด (z)
                onScreen(
                  -8.0,
                  Stack(children: [
                    part('heart',
                        dx: ht.dx,
                        dy: ht.dy,
                        scale: ht.sc * heart,
                        op: ht.op * sc.op,
                        at: heartAt),
                  ]),
                ),
// การ์ดกราฟย้ายไปฝั่งซ้าย (2026-10-22) · เอาการ์ดบันทึกซ้ายเดิมออก
// อยู่ในมิติเดียวกับการ์ดกลาง (เอียงตาม ลอยหน้าจอ z) · เข้าแบบแจกไพ่ สไลด์ออกทางซ้าย
                side(
                    a: 0.62,
                    b: 0.88,
                    out: -1.0,
                    z: -28.0,
                    float: 1.0,
                    // การ์ดกราฟวาดเป็น widget (คมกว่าภาพ): พื้นขาว ขอบบาง ไม่มีเงา · ทับขอบซ้ายการ์ดกลาง
                    child: LayoutBuilder(builder: (context, k) {
                      final w = k.maxWidth, h = k.maxHeight;
                      return Stack(children: [
                        // การ์ดกราฟเล็ก (เส้นชีพจร) เอาออก 2026-11-17 เหลือการ์ดหลักใบเดียว
                      ]);
                    })),
                // ป้ายลูกศรวนสีฟ้าเอาออก (2026-10-22)
              ]));
        },
      ));
}

/// เส้นชีพจรในการ์ดกราฟ: วาดจากซ้ายไปขวาตาม t (0..1) + จุดปลายเส้น
class _PulseCardPainter extends CustomPainter {
  const _PulseCardPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path();
    for (var i = 0; i <= 60; i++) {
      final x = i / 60;
      final y = 0.55 -
          0.22 * math.sin(x * 2 * math.pi * 1.25 - 0.6) * (0.6 + 0.4 * x);
      final p = Offset(w * (0.12 + 0.76 * x), h * y);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    final m = path.computeMetrics().first;
    final cut = m.extractPath(0.0, m.length * t.clamp(0.0, 1.0));
    canvas.drawPath(
        cut,
        Paint()
          ..color = const Color(0xFFE5484D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.6, h * 0.06)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    if (t > 0.02) {
      final tip = m.getTangentForOffset(m.length * t.clamp(0.0, 1.0));
      if (tip != null) {
        canvas.drawCircle(tip.position, math.max(2.0, h * 0.07),
            Paint()..color = const Color(0xFFE5484D));
      }
    }
  }

  @override
  bool shouldRepaint(_PulseCardPainter o) => o.t != t;
}

/// ใบสั่ง Lab 1 ใบในแท็บ Lab (ค่าจำลองจากผลแต่ละ visit) · visit 0 = ครั้งนี้
/// recv/report = นาทีที่รับสิ่งส่งตรวจ และรายงานผลหลังรับ
typedef _LabOrder = ({
  String no,
  String sheet,
  String date,
  String time,
  String place,
  String by,
  int visit,
  int recv,
  int report,
  List<(String, List<(ErLab, ErLabRef?)>)> groups,

  /// สั่งแล้วยังไม่มีผล (ใบจากคำสั่งแพทย์ที่ยังไม่ทำ)
  bool pending,
});

/// ใบสั่ง Lab ที่เปิดดูผลอยู่ ('HN|เลขที่') · null = หน้ารายการใบสั่ง
final ValueNotifier<String?> _labOpen = ValueNotifier(null);

/// กุญแจหัวข้อหน้าผลแล็บรายใบ (มือถือ) ให้ปุ่มสารบัญในแถบหัวเลื่อนไปหา (ผู้ใช้ 2026-12-11)
final Map<String, GlobalKey> _labSecKeys = {};
GlobalKey _labSecKey(String id) => _labSecKeys.putIfAbsent(id, GlobalKey.new);

/// หน้าใบผล Lab: โหมดกราฟเทียบ (false = ผลตรวจ)
final ValueNotifier<bool> _labChart = ValueNotifier(false);

/// โหมดที่ปุ่มสลับแสดงล่าสุด: ปุ่มถูกสร้างใหม่ในการ์ดของอีกโหมด จึงเริ่มจากค่านี้แล้วเลื่อนไปค่าใหม่
var _labModeShown = false;

/// ปุ่มสลับ ผลตรวจ | กราฟเทียบ: พื้น surface เทา (ตัวดำ) เลื่อนไปช่องที่เลือก (ขนาดตามช่อง) ·
/// ช่องที่เลือก = ไอคอน + คำ (คำยืดออก) · ไม่เลือก = ไอคอนอย่างเดียว
/// สร้างใหม่หลังสลับ = เริ่มที่โหมดเดิม แล้วเล่นไปโหมดใหม่ 260ms (ไม่กระโดด)
class _LabModeToggle extends StatefulWidget {
  const _LabModeToggle({required this.chart, required this.label});
  final bool chart;
  final TextStyle Function(String, bool) label;
  @override
  State<_LabModeToggle> createState() => _LabModeToggleState();
}

class _LabModeToggleState extends State<_LabModeToggle> {
  /// เริ่มที่โหมดที่แสดงล่าสุด แล้วเล่นไปโหมดใหม่ในเฟรมถัดไป
  late bool _shown = _labModeShown;

  static const _dur = Duration(milliseconds: 280);
  static const _curve = Curves.easeInOutCubic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _go());
  }

  @override
  void didUpdateWidget(_LabModeToggle old) {
    super.didUpdateWidget(old);
    if (old.chart != widget.chart) _go();
  }

  void _go() {
    if (!mounted || _shown == widget.chart) return;
    setState(() => _shown = widget.chart);
    _labModeShown = widget.chart;
  }

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.format_list_bulleted_rounded, 'ผลตรวจ'),
      (Icons.show_chart_rounded, 'กราฟเทียบ'),
    ];
    final sel = _shown ? 1 : 0;
    // เต็มความกว้าง: 2 ช่องเท่ากัน ไอคอน + คำทั้งสองช่อง · พื้นเทาเลื่อนไปช่องที่เลือก
    return LayoutBuilder(builder: (_, bc) {
      // กว้างใน = กว้างทั้งหมด − padding 2×2 − ขอบ 0.5×2
      final half = (bc.maxWidth - 5.0) / 2;
      Widget seg(int k) {
        final (icon, t) = items[k];
        final on = k == sel;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if ((widget.chart ? 1 : 0) == k) return;
            HapticFeedback.selectionClick();
            _labChart.value = k == 1;
          },
          child: SizedBox(
            width: half,
            height: 38.0,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: on ? _ink : _ink3),
                duration: _dur,
                builder: (_, c, __) => Icon(icon, size: 20.0, color: c),
              ),
              const SizedBox(width: 8.0),
              AnimatedDefaultTextStyle(
                duration: _dur,
                style: widget.label(t, on),
                child: Text(t),
              ),
            ]),
          ),
        );
      }

      return Container(
        padding: const EdgeInsets.all(2.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(100.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child: Stack(children: [
          AnimatedPositioned(
            duration: _dur,
            curve: _curve,
            left: sel == 0 ? 0.0 : half,
            top: 0.0,
            width: half,
            height: 38.0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F4),
                borderRadius: BorderRadius.circular(100.0),
              ),
            ),
          ),
          Row(children: [seg(0), seg(1)]),
        ]),
      );
    });
  }
}

/// กราฟเทียบ: เลือกได้สูงสุดกี่เส้น
const _labChartMax = 5;

/// กราฟเทียบ: ใบ ('HN|เลขที่') → รายการที่เลือก (เรียงตามลำดับที่เลือก) / ตำแหน่งเส้นตั้ง
final _labChartSel = <String, List<String>>{};
final _labChartAt = <String, int>{};

/// เส้นหนึ่งในกราฟเทียบ: ค่าต่อจุดบนแกน x (null = ไม่ได้ตรวจครั้งนั้น)
class _LabCmpSeries {
  const _LabCmpSeries({
    required this.id,
    required this.unit,
    required this.col,
    required this.v,
    required this.lo,
    required this.hi,
    required this.order,
  });
  final String id, unit;
  final Color col;
  final List<double?> v;
  final double lo, hi;
  final int order;
}

/// กราฟเทียบหลายเส้น: เส้นตาราง 5 เส้น · แต่ละเส้นสเกลตัวเอง (รวมช่วงปกติ) ·
/// เส้นตั้ง + จุดทุกเส้นที่ตำแหน่งที่เลือก · แตะ/ลาก = เลื่อนไปจุดใกล้สุด ·
/// เส้นที่เพิ่งเลือกวาดจากซ้ายไปขวา 520ms
class _LabCmpChart extends StatefulWidget {
  const _LabCmpChart({
    required this.series,
    required this.dates,
    required this.at,
    required this.dateStyle,
    required this.onAt,
  });
  final List<_LabCmpSeries> series;
  final List<String> dates;
  final int at;
  final TextStyle dateStyle;
  final ValueChanged<int> onAt;
  @override
  State<_LabCmpChart> createState() => _LabCmpChartState();
}

// ตัวควบคุม 2 ตัว (วาดเส้น + ไหลเข้าจุดหลังลาก) = ต้องใช้ TickerProviderStateMixin
// (Single… สร้างตัวที่สองไม่ได้ ลากแล้วพัง ผู้ใช้ 2026-12-11 "ทำไมมันลากไม่ไป")
class _LabCmpChartState extends State<_LabCmpChart>
    with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520));

  /// เส้นที่กำลังวาดเข้า (เส้นเดิมเต็มอยู่แล้ว)
  Set<String> _fresh = {};

  /// เส้นที่เพิ่งเอาออก: ลบจากขวาไปซ้าย + จางหาย แล้วทิ้ง
  List<_LabCmpSeries> _gone = const [];

  @override
  void initState() {
    super.initState();
    _fresh = {for (final s in widget.series) s.id};
    _c.forward();
  }

  @override
  void didUpdateWidget(_LabCmpChart old) {
    super.didUpdateWidget(old);
    final had = {for (final s in old.series) s.id};
    final add = {
      for (final s in widget.series)
        if (!had.contains(s.id)) s.id
    };
    final now = {for (final s in widget.series) s.id};
    final gone = [
      for (final s in old.series)
        // แกนวันที่เปลี่ยนจำนวนจุด = วาดเส้นเก่าต่อไม่ได้ ข้าม
        if (!now.contains(s.id) && s.v.length == widget.dates.length) s
    ];
    if (add.isNotEmpty || gone.isNotEmpty) {
      _fresh = add;
      _gone = gone;
      _c.forward(from: 0.0).whenComplete(() {
        if (mounted && _gone.isNotEmpty) setState(() => _gone = const []);
      });
    }
  }

  /// ตำแหน่งไฮไลต์แบบต่อเนื่อง (ดัชนีมีเศษ) ระหว่างลาก · ปล่อยนิ้ว = ไหลเข้าจุดที่ใกล้สุด (แบบกราฟ V/S)
  /// ผู้ใช้ 2026-12-11 "behave การ interact chart ไม่เหมือน (กราฟสัญญาณชีพ)"
  double? _f;
  late final AnimationController _snap = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 220))
    ..addListener(() {
      if (_snapFrom != null) {
        setState(() => _f = _snapFrom! +
            (widget.at - _snapFrom!) *
                Curves.easeOutCubic.transform(_snap.value));
      }
    })
    ..addStatusListener((st) {
      if (st == AnimationStatus.completed) {
        setState(() {
          _f = null;
          _snapFrom = null;
        });
      }
    });
  double? _snapFrom;

  @override
  void dispose() {
    _tipT?.cancel();
    _snap.dispose();
    _c.dispose();
    super.dispose();
  }

  static const _padL = 24.0, _padR = 24.0, _axisH = 30.0;

  double _hitF(double x, double w) {
    final n = widget.dates.length;
    if (n <= 1) return 0.0;
    final t = ((x - _padL) / (w - _padL - _padR)).clamp(0.0, 1.0);
    return t * (n - 1);
  }

  int _hit(double x, double w) => _hitF(x, w).round();

  void _follow(double x, double w) {
    _tipShow();
    _snap.stop();
    _snapFrom = null;
    final f = _hitF(x, w);
    setState(() => _f = f);
    if (f.round() != widget.at) widget.onAt(f.round());
  }

  bool _tipOn = false;
  Timer? _tipT;
  void _tipShow() {
    _tipT?.cancel();
    if (!_tipOn) setState(() => _tipOn = true);
  }

  void _tipLater() {
    _tipT?.cancel();
    _tipT = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _tipOn = false);
    });
  }

  void _release() {
    _tipLater();
    if (_f == null) return;
    _snapFrom = _f;
    _snap.forward(from: 0.0);
  }

  static String _fmt(double v) {
    final t = v.toStringAsFixed(2);
    return t.contains('.')
        ? t.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
        : t;
  }

  /// ป้ายค่า ณ วันที่ใกล้แถบที่สุด: วันที่ + ค่าทุกเส้น (จุดสีตามเส้น)
  /// วางข้างแถบ ฝั่งที่มีที่ว่าง (ครึ่งซ้าย = ขวาของแถบ · ครึ่งขวา = ซ้ายของแถบ)
  Widget _tip(double w) {
    final n = widget.dates.length;
    if (n == 0 || widget.series.isEmpty) return const SizedBox.shrink();
    final p = (_f ?? widget.at.toDouble()).clamp(0.0, (n - 1).toDouble());
    final i = p.round();
    final bx = n <= 1 ? w / 2 : _padL + (w - _padL - _padR) * p / (n - 1);
    final rows = [
      for (final s in widget.series)
        if (i < s.v.length && s.v[i] != null) (s, s.v[i]!)
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    final right = bx < w / 2;
    // สไตล์จากตัวกราฟ (คลาสนี้ไม่มี _t/_num ของหน้าหลัก)
    final base = widget.dateStyle;
    TextStyle st(double size, Color c, {bool bold = false}) => base.copyWith(
        fontSize: size,
        color: c,
        fontWeight: bold ? FontWeight.w600 : FontWeight.w500);
    // ตารางอ่านง่าย (ผู้ใช้ 2026-12-11 "แบบนี้อ่านไม่รู้เรื่อง"): คอลัมน์ ชื่อ | ค่า (ชิดขวา) | หน่วย
    // ตัวเลขตรงหลักกัน · ห่างแถว 4 · ป้ายไม่ล้นขอบกราฟ
    final card = Container(
      padding: const EdgeInsets.fromLTRB(12.0, 10.0, 12.0, 10.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1F0B1B3F), blurRadius: 12.0, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.dates[i], style: st(12.5, _ink2, bold: true)),
            const SizedBox(height: 6.0),
            Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                for (final (s, v) in rows)
                  TableRow(children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: Container(
                          width: 8.0,
                          height: 8.0,
                          decoration: BoxDecoration(
                              color: s.col, shape: BoxShape.circle)),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 3.0, 12.0, 3.0),
                      child: Text(s.id,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: st(12.5, _ink2)),
                    ),
                    Text(_fmt(v),
                        textAlign: TextAlign.right,
                        style: st(
                            13.5, v < s.lo || v > s.hi ? _labWarn : _inkTitle,
                            bold: true)),
                    Padding(
                      padding: const EdgeInsets.only(left: 4.0),
                      child: Text(s.unit, style: st(11.0, _ink3)),
                    ),
                  ]),
              ],
            ),
          ]),
    );
    // วางข้างแถบ ฝั่งที่ว่าง · ชนขอบ = เลื่อนเข้าในกรอบ (ไม่ถูกตัด)
    // แสดงตอนแตะ/ลาก แล้วจางหายหลังปล่อย 2 วิ (ป้ายใหญ่บังเส้นถ้าค้างตลอด · ค่าคงอยู่ในรายการใต้กราฟ)
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _tipOn ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 200),
          child: CustomSingleChildLayout(
            delegate: _LabTipLayout(bx: bx, right: right),
            child: card,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, bc) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            _tipShow();
            widget.onAt(_hit(d.localPosition.dx, bc.maxWidth));
          },
          onTapUp: (_) => _tipLater(),
          onTapCancel: _tipLater,
          onHorizontalDragStart: (d) =>
              _follow(d.localPosition.dx, bc.maxWidth),
          onHorizontalDragUpdate: (d) =>
              _follow(d.localPosition.dx, bc.maxWidth),
          onHorizontalDragEnd: (_) => _release(),
          onHorizontalDragCancel: _release,
          // ป้ายค่าที่จุดที่เลือก/ลากอยู่ (ผู้ใช้ 2026-12-11 "แสดง tooltip ด้วยสิ") ข้างแถบไฮไลต์
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
                child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => CustomPaint(
                size: Size.infinite,
                painter: _LabCmpPaint(
                  [..._gone, ...widget.series],
                  widget.dates,
                  widget.at,
                  widget.dateStyle,
                  _fresh,
                  Curves.easeOutCubic.transform(_c.value),
                  gone: {for (final s in _gone) s.id},
                  pos: _f ?? widget.at.toDouble(),
                ),
              ),
            )),
            _tip(bc.maxWidth),
          ]),
        ),
      );
}

/// วางป้ายค่าข้างแถบไฮไลต์: ครึ่งซ้าย = ขวาของแถบ · ครึ่งขวา = ซ้ายของแถบ · ไม่ล้นกรอบกราฟ
class _LabTipLayout extends SingleChildLayoutDelegate {
  const _LabTipLayout({required this.bx, required this.right});
  final double bx;
  final bool right;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) =>
      BoxConstraints(maxWidth: c.maxWidth - 8.0, maxHeight: c.maxHeight);

  @override
  Offset getPositionForChild(Size size, Size child) {
    final x = right ? bx + 18.0 : bx - 18.0 - child.width;
    return Offset(
        x.clamp(4.0, math.max(4.0, size.width - child.width - 4.0)), 4.0);
  }

  @override
  bool shouldRelayout(_LabTipLayout o) => o.bx != bx || o.right != right;
}

class _LabCmpPaint extends CustomPainter {
  const _LabCmpPaint(
      this.series, this.dates, this.at, this.dateStyle, this.fresh, this.t,
      {this.gone = const {}, double? pos})
      : pos = pos ?? -1.0;

  /// ตำแหน่งไฮไลต์ต่อเนื่อง (ลากตามนิ้ว) · -1 = ที่ [at]
  final double pos;

  /// เส้นที่กำลังถูกเอาออก (ลบขวา→ซ้าย + จาง)
  final Set<String> gone;
  final List<_LabCmpSeries> series;
  final List<String> dates;
  final int at;
  final TextStyle dateStyle;
  final Set<String> fresh;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const l = _LabCmpChartState._padL, r = _LabCmpChartState._padR;
    final h = size.height - _LabCmpChartState._axisH;
    const top = 10.0;
    final w = size.width - l - r;
    final n = dates.length;
    double x(int i) => n <= 1 ? l + w : l + w * i / (n - 1);
    // เส้นตารางแนวนอน
    final grid = Paint()
      ..color = const Color(0xFFE8EAED)
      ..strokeWidth = 1.0;
    for (var k = 0; k <= 4; k++) {
      final y = top + (h - top) * k / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    // ป้ายวันที่ใต้แกน · ที่เลือก = pill กรมท่าตัวขาว · ชนกัน = เว้นบางป้าย
    var lastRight = -1e9;
    for (var i = 0; i < n; i++) {
      final on = i == at;
      final tp = TextPainter(
          text: TextSpan(
              text: dates[i],
              style: on
                  ? dateStyle.copyWith(
                      color: const Color(0xFF202124),
                      fontWeight: FontWeight.w700)
                  : dateStyle),
          textDirection: TextDirection.ltr)
        ..layout();
      const px = 8.0;
      final dx = (x(i) - tp.width / 2).clamp(px, size.width - tp.width - px);
      if (dx < lastRight + 10.0 && !on && i != n - 1) continue;
      // ที่เลือก = ตัวหนาเข้ม (แบบแกนเวลากราฟ V/S ไม่ใช่ pill ทึบ)
      tp.paint(canvas, Offset(dx, h + 7.0));
      lastRight = dx + tp.width;
    }
    // ตำแหน่งที่เลือก (แบบกราฟ V/S): แถบไฮไลต์จาง + เส้นนำสายตาไล่จาง · ไหลตามนิ้วต่อเนื่อง
    final px0 =
        n <= 1 ? l + w : l + w * (pos < 0 ? at.toDouble() : pos) / (n - 1);
    if (n > 0) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(px0 - 16.0, 0.0, px0 + 16.0, h),
              const Radius.circular(10.0)),
          Paint()..color = const Color(0xFF1A73E8).withValues(alpha: 0.06));
      canvas.drawLine(
          Offset(px0, top),
          Offset(px0, h),
          Paint()
            ..strokeWidth = 1.2
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF1A73E8).withValues(alpha: 0.0),
                const Color(0xFF1A73E8).withValues(alpha: 0.35),
              ],
            ).createShader(Rect.fromLTRB(px0 - 1, top, px0 + 1, h)));
    }
    for (final s in series) {
      final vs = [
        for (final v in s.v)
          if (v != null) v
      ];
      if (vs.isEmpty) continue;
      var mn = math.min(vs.reduce(math.min), s.lo);
      var mx = math.max(vs.reduce(math.max), s.hi);
      final pad = (mx - mn) * 0.12 + 1e-6;
      mn -= pad;
      mx += pad;
      double y(double v) => top + (h - top) * (1.0 - (v - mn) / (mx - mn));
      final pts = [
        for (var i = 0; i < n; i++)
          if (s.v[i] != null) (i, Offset(x(i), y(s.v[i]!)))
      ];
      final out = gone.contains(s.id);
      final reveal = out ? 1.0 - t : (fresh.contains(s.id) ? t : 1.0);
      if (out && reveal <= 0.0) continue;
      // เส้นที่กำลังออก: จางตามไปด้วย (วาดผ่าน layer โปร่ง)
      if (out) {
        canvas.saveLayer(Offset.zero & size,
            Paint()..color = Colors.black.withValues(alpha: reveal));
      }
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, l + w * reveal + 6.0, h));
      // เส้นโค้ง monotone แบบกราฟ V/S (ไม่เลยปลายจุดแรก/สุดท้าย)
      final offs = [for (final (_, o) in pts) o];
      final path = Path()..moveTo(offs.first.dx, offs.first.dy);
      if (offs.length > 1) {
        final m = offs.length;
        final d = [
          for (var i = 0; i < m - 1; i++)
            (offs[i + 1].dy - offs[i].dy) / (offs[i + 1].dx - offs[i].dx)
        ];
        final tg = List<double>.filled(m, 0.0);
        tg[0] = d[0];
        tg[m - 1] = d[m - 2];
        for (var i = 1; i < m - 1; i++) {
          tg[i] = d[i - 1] * d[i] <= 0 ? 0.0 : (d[i - 1] + d[i]) / 2;
        }
        for (var i = 0; i < m - 1; i++) {
          final dx = (offs[i + 1].dx - offs[i].dx) / 3;
          path.cubicTo(
              offs[i].dx + dx,
              offs[i].dy + tg[i] * dx,
              offs[i + 1].dx - dx,
              offs[i + 1].dy - tg[i + 1] * dx,
              offs[i + 1].dx,
              offs[i + 1].dy);
        }
      }
      // พื้นใต้เส้นไล่จาง (จางมาก: หลายเส้นซ้อนยังอ่านออก)
      final area = Path.from(path)
        ..lineTo(offs.last.dx, h)
        ..lineTo(offs.first.dx, h)
        ..close();
      final topY = offs.map((o) => o.dy).reduce(math.min);
      canvas.drawPath(
          area,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                s.col.withValues(alpha: 0.10),
                s.col.withValues(alpha: 0.0)
              ],
            ).createShader(Rect.fromLTRB(0, topY, size.width, h)));
      canvas.drawPath(
          path,
          Paint()
            ..color = s.col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round);
      for (final (i, o) in pts) {
        // จุดเล็กใต้จุดใหญ่: ซ่อนเฉพาะตอนหยุดนิ่งที่วันที่เลือก (ลากอยู่ = จุดใหญ่วิ่งไปที่อื่น เห็นจุดเล็กครบ)
        if (i == at && (pos < 0 || (pos - at).abs() < 0.02)) continue;
        canvas.drawCircle(o, 3.0, Paint()..color = Colors.white);
        canvas.drawCircle(
            o,
            3.0,
            Paint()
              ..color = s.col
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5);
      }
      canvas.restore();
      // จุดใหญ่ (ขอบขาว + วงฟุ้งแบบกราฟ V/S): วิ่งไปตามเส้นตามเส้นตั้งที่ลากอยู่
      // (ผู้ใช้ 2026-12-11 "dot มันต้องตามด้วยดิ") · หยุดนิ่ง = ที่จุดของวันที่เลือก
      if (reveal >= 1.0) {
        final p = pos < 0 ? at.toDouble() : pos;
        final gx = n <= 1 ? x(at) : l + w * p / (n - 1);
        Offset? o;
        if (offs.length == 1) {
          if ((offs.first.dx - gx).abs() < 0.5) o = offs.first;
        } else if (gx >= offs.first.dx - 0.5 && gx <= offs.last.dx + 0.5) {
          // ช่วงโค้งที่ครอบ gx · จุดคุมแกน x อยู่ที่ 1/3 = x เป็นเส้นตรงตาม t
          final m = offs.length;
          var k = 0;
          while (k < m - 2 && gx > offs[k + 1].dx) {
            k++;
          }
          final a0 = offs[k], a1 = offs[k + 1];
          final d0 = (a1.dy - a0.dy) / (a1.dx - a0.dx);
          double tan(int j) {
            if (j == 0 || j == m - 1) {
              return j == 0
                  ? (offs[1].dy - offs[0].dy) / (offs[1].dx - offs[0].dx)
                  : (offs[m - 1].dy - offs[m - 2].dy) /
                      (offs[m - 1].dx - offs[m - 2].dx);
            }
            final l0 =
                (offs[j].dy - offs[j - 1].dy) / (offs[j].dx - offs[j - 1].dx);
            final l1 =
                (offs[j + 1].dy - offs[j].dy) / (offs[j + 1].dx - offs[j].dx);
            return l0 * l1 <= 0 ? 0.0 : (l0 + l1) / 2;
          }

          final dx = (a1.dx - a0.dx) / 3;
          final y1 = a0.dy + tan(k) * dx, y2 = a1.dy - tan(k + 1) * dx;
          final tt = ((gx - a0.dx) / (a1.dx - a0.dx)).clamp(0.0, 1.0);
          final u = 1 - tt;
          final yy = u * u * u * a0.dy +
              3 * u * u * tt * y1 +
              3 * u * tt * tt * y2 +
              tt * tt * tt * a1.dy;
          o = Offset(gx, d0.isFinite ? yy : a0.dy);
        }
        if (o != null) {
          canvas.drawCircle(
              o, 13.0, Paint()..color = s.col.withValues(alpha: 0.16));
          canvas.drawCircle(o, 8.0, Paint()..color = Colors.white);
          canvas.drawCircle(o, 6.0, Paint()..color = s.col);
        }
      }
      if (out) canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LabCmpPaint o) => true;
}

/// กราฟแนวโน้ม Lab (สไตล์เดียวกับ _OvSpark) ที่เปลี่ยนชุดค่าแบบต่อเนื่อง 420ms:
/// ทุกจุดผูกกับครั้งที่ตรวจ (keys) · จุดเดิมเลื่อนไปตำแหน่งใหม่ · จุดใหม่งอกจากจุดข้างเคียง
/// จุดที่เอาออกหุบเข้าจุดข้างเคียง · สเกลแกนตั้งไล่ตามค่าที่เห็น · ป้ายค่าขึ้นตอนเส้นนิ่ง
class _LabSpark extends StatefulWidget {
  const _LabSpark(this.keys, this.v, this.col,
      {this.lo, this.hi, required this.label});

  /// ตัวระบุจุด เรียงเก่า → ใหม่ (เช่น ครั้งที่มา) ยาวเท่า v
  final List<int> keys;
  final List<double> v;
  final Color col;
  final double? lo, hi;

  /// ตัวอักษรป้ายค่า (_num ของหน้า: ฟอนต์ + ขนาดตามการตั้งค่า)
  final TextStyle label;
  @override
  State<_LabSpark> createState() => _LabSparkState();
}

/// จุดบนกราฟ: ตำแหน่งแนวนอน 0..1 + ค่า
typedef _SpPt = ({double x, double v});

class _LabSparkState extends State<_LabSpark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420), value: 1.0);

  /// ต้น/ปลายของแต่ละจุด (ตามลำดับวาด) ระหว่างเปลี่ยน
  List<(_SpPt, _SpPt)> _path = const [];

  static Map<int, _SpPt> _layout(List<int> k, List<double> v) => {
        for (var i = 0; i < k.length; i++)
          k[i]: (x: k.length == 1 ? 1.0 : i / (k.length - 1), v: v[i]),
      };

  List<_SpPt> _now() {
    final t = Curves.easeInOutCubic.transform(_c.value);
    if (t >= 1.0 || _path.isEmpty) {
      return _layout(widget.keys, widget.v).values.toList();
    }
    return [
      for (final (a, b) in _path)
        (x: a.x + (b.x - a.x) * t, v: a.v + (b.v - a.v) * t)
    ];
  }

  @override
  void didUpdateWidget(_LabSpark old) {
    super.didUpdateWidget(old);
    final same = old.keys.length == widget.keys.length &&
        [
          for (var i = 0; i < old.keys.length; i++)
            old.keys[i] == widget.keys[i] && old.v[i] == widget.v[i]
        ].every((x) => x);
    if (same) return;
    // ต้นทาง = สิ่งที่เห็นอยู่ (กดรัวไม่กระโดด) · ใช้ตำแหน่งปลายของจุดเดิมเป็นตัวแทน key
    final fromNow = _c.value >= 1.0 || _path.isEmpty
        ? _layout(old.keys, old.v)
        : () {
            final cur = _now();
            final ks = _pathKeys;
            return {
              for (var i = 0; i < ks.length; i++)
                if (ks[i] != null) ks[i]!: cur[i]
            };
          }();
    final to = _layout(widget.keys, widget.v);
    final union = {...fromNow.keys, ...to.keys}.toList()
      ..sort((a, b) => _order(a).compareTo(_order(b)));
    // จุดข้างเคียงที่มีอยู่อีกฝั่ง (ใช้เป็นที่งอก/ที่หุบ)
    _SpPt near(int k, Map<int, _SpPt> m) {
      final i = union.indexOf(k);
      for (var d = 1; d < union.length; d++) {
        for (final j in [i - d, i + d]) {
          if (j >= 0 && j < union.length && m.containsKey(union[j])) {
            return m[union[j]]!;
          }
        }
      }
      return (x: 1.0, v: widget.v.isEmpty ? 0.0 : widget.v.last);
    }

    _path = [
      for (final k in union)
        (fromNow[k] ?? near(k, fromNow), to[k] ?? near(k, to)),
    ];
    _pathKeys = [for (final k in union) to.containsKey(k) ? k : null];
    _c.forward(from: 0.0);
  }

  /// key ของแต่ละจุดใน _path (null = จุดที่กำลังหุบหาย)
  List<int?> _pathKeys = const [];

  /// ลำดับเก่า → ใหม่: key = ครั้งที่มา (เลขมาก = เก่า) · -1 = ครั้งนี้ อยู่ขวาสุด
  static int _order(int k) => k < 0 ? 1 << 30 : -k;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static const _labTop = 16.0;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final a = ((_c.value - 0.7) / 0.3).clamp(0.0, 1.0);
          // ป้าย = ค่าจริงปลายทางเท่านั้น (ไม่ใช่ค่าระหว่าง morph) · จุดที่กำลังหุบหาย = ไม่มีป้าย
          String fv(double x) => x % 1 == 0 ? x.toStringAsFixed(0) : '$x';
          final moving = _c.value < 1.0 && _path.isNotEmpty;
          final labels = moving
              ? [
                  for (var i = 0; i < _path.length; i++)
                    _pathKeys[i] == null ? null : fv(_path[i].$2.v)
                ]
              : [for (final v in widget.v) fv(v)];
          return CustomPaint(
            size: Size.infinite,
            painter: _LabSparkPaint(
                _now(), widget.col, _labTop, a, widget.label, labels,
                lo: widget.lo, hi: widget.hi),
          );
        },
      );
}

/// วาดกราฟ Lab แบบ _OvSpark (แถบค่าปกติเขียวจาง + เส้นประ · พื้นใต้เส้นไล่จาง ·
/// จุดเล็กทุกครั้ง · จุดล่าสุดใหญ่) แต่รับตำแหน่งแนวนอนเองได้ + ป้ายค่าเหนือจุด
class _LabSparkPaint extends CustomPainter {
  const _LabSparkPaint(
      this.p, this.col, this.top, this.alpha, this.style, this.labels,
      {this.lo, this.hi});
  final List<_SpPt> p;

  /// ข้อความป้ายต่อจุด (ยาวเท่า p) · null = ไม่วาด
  final List<String?> labels;
  final Color col;
  final double top, alpha;
  final TextStyle style;
  final double? lo, hi;

  @override
  void paint(Canvas canvas, Size size) {
    if (p.length < 2) return;
    final h = size.height - top;
    final vs = [for (final q in p) q.v];
    var mn = vs.reduce(math.min), mx = vs.reduce(math.max);
    final span0 = math.max(mx - mn, 1e-6);
    if (lo != null && lo! < mn && mn - lo! < span0 * 1.2) mn = lo!;
    if (hi != null && hi! > mx && hi! - mx < span0 * 1.2) mx = hi!;
    final pad = (mx - mn) * 0.18 + 1e-6;
    mn -= pad;
    mx += pad;
    double y(double x) => top + h * (1.0 - (x - mn) / (mx - mn));
    Offset at(_SpPt q) => Offset(4.0 + (size.width - 8.0) * q.x, y(q.v));
    final box = Rect.fromLTWH(0.0, top, size.width, h);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(box, const Radius.circular(4.0)));
    if (lo != null && hi != null) {
      final t0 = y(hi!).clamp(top, size.height),
          b0 = y(lo!).clamp(top, size.height);
      if (b0 > t0) {
        canvas.drawRect(Rect.fromLTRB(0, t0, size.width, b0),
            Paint()..color = const Color(0xFF1E8E3E).withValues(alpha: 0.07));
      }
      for (final b in [hi!, lo!]) {
        final yy = y(b);
        if (yy <= top || yy >= size.height) continue;
        for (var x = 0.0; x < size.width; x += 5.0) {
          canvas.drawLine(
              Offset(x, yy),
              Offset(x + 2.5, yy),
              Paint()
                ..color = const Color(0xFF1E8E3E).withValues(alpha: 0.45)
                ..strokeWidth = 1.0);
        }
      }
    }
    final line = Path()..moveTo(at(p.first).dx, at(p.first).dy);
    for (final q in p.skip(1)) {
      line.lineTo(at(q).dx, at(q).dy);
    }
    final area = Path.from(line)
      ..lineTo(at(p.last).dx, size.height)
      ..lineTo(at(p.first).dx, size.height)
      ..close();
    canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [col.withValues(alpha: 0.22), col.withValues(alpha: 0.0)],
          ).createShader(box));
    canvas.restore();
    canvas.drawPath(
        line,
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round);
    for (final q in p.take(p.length - 1)) {
      canvas.drawCircle(at(q), 2.0, Paint()..color = Colors.white);
      canvas.drawCircle(
          at(q),
          2.0,
          Paint()
            ..color = col.withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2);
    }
    canvas.drawCircle(at(p.last), 4.0, Paint()..color = Colors.white);
    canvas.drawCircle(at(p.last), 3.0, Paint()..color = col);
    // ป้ายค่าเหนือจุด (ขึ้นตอนเส้นนิ่ง) · จุดล่าสุด = สีเส้น ตัวหนา
    if (alpha <= 0.0 || labels.length != p.length) return;
    for (var i = 0; i < p.length; i++) {
      final text = labels[i];
      if (text == null) continue;
      final last = i == p.length - 1;
      final o = at(p[i]);
      final tp = TextPainter(
        text: TextSpan(
            text: text,
            style: style.copyWith(
                color: (last ? col : _ink2).withValues(alpha: alpha),
                fontWeight: last ? FontWeight.w700 : FontWeight.w600)),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (o.dx - tp.width / 2).clamp(0.0, size.width - tp.width);
      final dy = (o.dy - tp.height - 4.0).clamp(0.0, size.height - tp.height);
      tp.paint(canvas, Offset(dx, dy));
    }
  }

  @override
  bool shouldRepaint(_LabSparkPaint o) => true;
}

/// รายการยาที่ให้แล้ว: กางทั้งหมดไหม
var _medAll = false;

/// ครั้งที่มาที่เลือกดูในแท็บ Lab (0 = ครั้งนี้)
var _labDay = 0;

/// Insight ผล Lab: ใบสั่ง ('HN|เลขที่') → ครั้งที่มาที่เลือกเทียบ (หลายครั้ง · ไม่มี = ครั้งก่อนล่าสุด)
final _labCmpSet = <String, Set<int>>{};

/// สีตัวอักษรผลผิดปกติในหน้า Lab: ส้มเข้มชุดเดียวกับเหรียญสามเหลี่ยมเตือน
/// (หน้าเหรียญ 0xFFF29900 จางเกินอ่านบนพื้นขาว จึงใช้เฉดขอบ 0xFFC07400)
const Color _labWarn = Color(0xFFC07400);

/// กราฟรายละเอียดสัญญาณชีพ: ตัวเลขแกนตั้งซ้าย · แถบช่วงค่าปกติ (เขียวอ่อน ขอบเส้นประ)
/// เส้นโค้งผ่านทุกรอบที่วัด + ค่ากำกับทุกจุด (นอกช่วงปกติ = ส้ม) · เวลาใต้แกน
/// values2 = เส้นที่สอง (ความดันตัวล่าง) สีอ่อนกว่า ค่ากำกับใต้จุด
class _VsDetailChart extends CustomPainter {
  _VsDetailChart({
    required this.values,
    required this.labels,
    required this.times,
    required this.lo,
    required this.hi,
    this.values2,
    this.labels2,
    this.openTop = false,
    this.unit = '',
    this.pick,
    this.pickF,
    this.tipA = 1.0,
    this.compact = false,
  });

  /// กราฟในไทล์เล็ก (การ์ดแนวโน้มหน้าภาพรวม): ขอบในแคบ เส้นแกน 2 ระดับ · เวลาเฉพาะรอบแรกกับล่าสุด ไม่มีขีด
  final bool compact;

  /// รอบที่เลือก (แตะบนกราฟ) · หน่วยของค่า (ในป้าย)
  final int? pick;

  /// ตำแหน่งป้าย focus แบบต่อเนื่อง (ดัชนีรอบ มีเศษระหว่างเลื่อน) · การมองเห็นป้าย 0–1 (เกิน 1 = เด้ง)
  final double? pickF;
  final double tipA;
  final String unit;

  /// ระยะจากขอบถึงจุดแรก/สุดท้าย: (แกนซ้าย, เว้นซ้าย, เว้นขวา) · ความดันใช้ชุดของตัวเอง
  static (double, double, double) _pad(bool bp) =>
      bp ? (36.0, 14.0, 30.0) : (36.0, 22.0, 22.0);

  /// รอบที่ใกล้ตำแหน่งนิ้ว dx ที่สุด
  static int hit(double dx, double w, int n, bool bp) =>
      hitF(dx, w, n, bp).round();

  /// ตำแหน่งนิ้ว dx เป็นดัชนีรอบแบบต่อเนื่อง (มีเศษ) สำหรับลากไหลตามนิ้ว
  static double hitF(double dx, double w, int n, bool bp) {
    if (n < 2) return 0.0;
    final (ax, l, r) = _pad(bp);
    return ((dx - ax - l) / (w - ax - l - r) * (n - 1))
        .clamp(0.0, n - 1.0)
        .toDouble();
  }

  /// ป้าย focus ของรอบที่เลือก: แถบไฮไลต์แนวตั้งจาง · เส้นนำสายตาไล่จาง · จุดมีวงฟุ้ง
  /// การ์ดขาวลอยเหนือจุด (ที่ไม่พอ = ใต้จุด) มีหางชี้ · ค่าใหญ่ + หน่วย / เวลา + สถานะ (ผิดปกติ = แดง)
  /// [a] = การมองเห็น (ขยายจากหางชี้ + จาง)
  void _tip(Canvas canvas, Size size, double x, List<double> ys, double base,
      String value, String time, String? status, double a) {
    if (a <= 0.01) return;
    final o = a.clamp(0.0, 1.0);
    final c = status != null ? _vsHot : _blue;
    final yTop = ys.reduce(math.min);
    // แถบไฮไลต์ของรอบนี้
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(x - 16.0, 0.0, x + 16.0, base),
            const Radius.circular(10.0)),
        Paint()..color = _blue.withValues(alpha: 0.05 * o));
    // เส้นนำสายตา: จากจุดลงฐาน ไล่จาง
    canvas.drawLine(
        Offset(x, yTop),
        Offset(x, base),
        Paint()
          ..strokeWidth = 1.2
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              c.withValues(alpha: 0.5 * o),
              c.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTRB(x - 1.0, yTop, x + 1.0, base)));
    for (final y in ys) {
      canvas.drawCircle(Offset(x, y), 13.0 * o,
          Paint()..color = c.withValues(alpha: 0.12 * o));
      canvas.drawCircle(Offset(x, y), 7.0,
          Paint()..color = Colors.white.withValues(alpha: o));
      canvas.drawCircle(
          Offset(x, y), 4.4, Paint()..color = c.withValues(alpha: o));
    }
    // ป้ายบรรทัดเดียวเหนือจุดเสมอ: ค่าใหญ่ + หน่วย · เวลา · สถานะ (ผิดปกติ = แดง)
    // ยื่นเลยขอบบนกราฟได้ (พื้นที่ว่างเหนือกราฟ) · หางชี้ลงที่จุด
    final parts = value.split(' ');
    final num = parts.first, unit = parts.skip(1).join(' ');
    final tv = _tp(num, 15.0, FontWeight.w700,
        (status != null ? _vsHot : _inkTitle).withValues(alpha: o));
    final tu = _tp(unit, 11.0, FontWeight.w500, _ink3.withValues(alpha: o));
    final tt = _tp(time, 11.0, FontWeight.w500, _ink3.withValues(alpha: o));
    final ts = status == null
        ? null
        : _tp(status, 11.0, FontWeight.w600, _vsHot.withValues(alpha: o));
    final bw = tv.width +
        (unit.isEmpty ? 0.0 : 4.0 + tu.width) +
        10.0 +
        tt.width +
        (ts == null ? 0.0 : 6.0 + ts.width) +
        24.0;
    final bh = tv.height + 10.0;
    const arrow = 6.0, gap = 8.0;
    final bx = (x - bw / 2).clamp(0.0, size.width - bw).toDouble();
    final by = math.max(-18.0, yTop - gap - arrow - bh);
    final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(bx, by, bw, bh), Radius.circular(bh / 2));
    final ax = x.clamp(bx + bh / 2, bx + bw - bh / 2).toDouble();
    final tail = Path()
      ..moveTo(ax - 6.0, by + bh - 0.5)
      ..lineTo(ax, by + bh + arrow)
      ..lineTo(ax + 6.0, by + bh - 0.5)
      ..close();
    final shape = Path.combine(PathOperation.union, Path()..addRRect(r), tail);
    // ขยายจากปลายหางชี้
    final pivot = Offset(ax, by + bh + arrow);
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    final k = 0.86 + 0.14 * a;
    canvas.scale(k, k);
    canvas.translate(-pivot.dx, -pivot.dy);
    canvas.drawShadow(
        shape, const Color(0xFF0B1B3F).withValues(alpha: 0.5 * o), 4.0, false);
    canvas.drawPath(shape, Paint()..color = Colors.white.withValues(alpha: o));
    canvas.drawPath(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = const Color(0xFFDADCE0).withValues(alpha: o));
    // ทุกชิ้นวางบนเส้นฐานตัวอักษรเดียวกัน
    final baseY = by + 5.0 + tv.height * 0.78;
    var cx = bx + 12.0;
    tv.paint(canvas, Offset(cx, by + 5.0));
    cx += tv.width;
    if (unit.isNotEmpty) {
      tu.paint(canvas, Offset(cx + 4.0, baseY - tu.height * 0.78));
      cx += 4.0 + tu.width;
    }
    tt.paint(canvas, Offset(cx + 10.0, baseY - tt.height * 0.78));
    cx += 10.0 + tt.width;
    ts?.paint(canvas, Offset(cx + 6.0, baseY - ts.height * 0.78));
    canvas.restore();
  }

  final List<double> values;
  final List<double>? values2;
  final List<String> labels, times;
  final List<String>? labels2;
  final double lo, hi;
  final bool openTop;

  TextPainter _tp(String t, double size, FontWeight w, Color c) => TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: _fontFam,
            fontFamilyFallback: _fontFb,
            fontSize: size,
            fontWeight: w,
            color: c,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

  /// กราฟความดัน (สองเส้น): เส้นตรงต่อจุด · จุด/ช่วงเส้นที่นอกค่าปกติเป็นสีเตือน
  /// เส้นประจุดแนวนอนที่เลขกลม (60 120 180) · ขีดสีเตือนที่แกนซ้าย = เพดานค่าปกติของแต่ละเส้น
  /// ค่ากำกับเฉพาะจุดสูงสุดของตัวบนและต่ำสุดของตัวล่าง · ขีด + เวลาใต้แกน
  void _paintBp(Canvas canvas, Size size) {
    final n = values.length;
    final v2 = values2!;
    const axisW = 36.0, top = 24.0, bottom = 30.0, padL = 14.0, padR = 30.0;
    const ok = Color(0xFF2F6BF0);
    final all = [...values, ...v2];
    final tLo = (all.reduce(math.min) / 60).floor() * 60.0;
    final tHi = (all.reduce(math.max) / 60).ceil() * 60.0;
    final vMin = tLo - 18.0, vMax = tHi + 8.0;
    final base = size.height - bottom;
    double yOf(double v) =>
        top + (base - top) * (1 - (v - vMin) / (vMax - vMin));
    double xOf(int i) => n < 2
        ? (axisW + size.width) / 2
        : axisW + padL + (size.width - axisW - padL - padR) * i / (n - 1);
    // เส้นประจุด + ตัวเลขแกนตั้ง
    final dot = Paint()..color = _ink3.withValues(alpha: 0.45);
    for (var v = tLo; v <= tHi; v += 60.0) {
      final y = yOf(v);
      for (var x = axisW; x < size.width; x += 7.0) {
        canvas.drawCircle(Offset(x, y), 0.8, dot);
      }
      final t = _tp(v.round().toString(), 11.0, FontWeight.w500, _ink3);
      t.paint(canvas, Offset(axisW - 10.0 - t.width, y - t.height / 2));
    }
    // ขีดเพดานค่าปกติ (ตัวบน 139 · ตัวล่าง 89) ระหว่างตัวเลขแกนกับกราฟ (ไม่ทับตัวเลข)
    final mark = Paint()
      ..color = _vsHot
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (final v in [hi, 89.0]) {
      canvas.drawLine(
          Offset(axisW - 7.0, yOf(v)), Offset(axisW - 2.0, yOf(v)), mark);
    }
    void series(List<double> vals, bool Function(double) out) {
      final pts = [for (var i = 0; i < n; i++) Offset(xOf(i), yOf(vals[i]))];
      Color col(int i) => out(vals[i]) ? _vsHot : ok;
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      // ช่วงเส้น: ครึ่งแรกสีของจุดต้น ครึ่งหลังสีของจุดปลาย
      for (var i = 0; i < n - 1; i++) {
        final mid = Offset.lerp(pts[i], pts[i + 1], 0.5)!;
        canvas.drawLine(pts[i], mid, line..color = col(i));
        canvas.drawLine(mid, pts[i + 1], line..color = col(i + 1));
      }
      for (var i = 0; i < n; i++) {
        canvas.drawCircle(pts[i], 3.4, Paint()..color = col(i));
      }
    }

    series(values, (v) => v < lo || v > hi);
    series(v2, (v) => v < 60.0 || v > 89.0);
    // ค่ากำกับ: สูงสุดของตัวบน (เหนือจุด) · ต่ำสุดของตัวล่าง (ใต้จุด)
    var iMax = 0, iMin = 0;
    for (var i = 1; i < n; i++) {
      if (values[i] > values[iMax]) iMax = i;
      if (v2[i] < v2[iMin]) iMin = i;
    }
    void tag(int i, double v, bool below, bool bad) {
      final t =
          _tp('${v.round()} mmHg', 11.5, FontWeight.w600, bad ? _vsHot : ok);
      t.paint(
          canvas,
          Offset(
              (xOf(i) - t.width / 2)
                  .clamp(axisW, size.width - t.width)
                  .toDouble(),
              below ? yOf(v) + 9.0 : yOf(v) - 10.0 - t.height));
    }

    // เลือกรอบอยู่ = ซ่อนป้ายสูงสุด/ต่ำสุด (ป้ายของรอบที่เลือกแทน)
    if (pick == null) {
      tag(iMax, values[iMax], false, values[iMax] < lo || values[iMax] > hi);
      tag(iMin, v2[iMin], true, v2[iMin] < 60.0 || v2[iMin] > 89.0);
    }
    if (pickF != null) {
      final f = pickF!.clamp(0.0, n - 1.0);
      final i0 = f.floor(), i1 = math.min(i0 + 1, n - 1), t = f - i0;
      final i = f.round();
      double at(List<double> s) => s[i0] + (s[i1] - s[i0]) * t;
      final hiS = values[i] > hi || v2[i] > 89.0;
      final loS = values[i] < lo || v2[i] < 60.0;
      _tip(
          canvas,
          size,
          xOf(i0) + (xOf(i1) - xOf(i0)) * t,
          [yOf(at(values)), yOf(at(v2))],
          base,
          '${values[i].round()}/${v2[i].round()} $unit',
          times[i],
          hiS ? 'สูงกว่าปกติ' : (loS ? 'ต่ำกว่าปกติ' : null),
          tipA);
    }
    // ขีดบอกรอบที่วัด + เวลา (รอบล่าสุด = ขีดกรมท่า)
    for (var i = 0; i < n; i++) {
      final x = xOf(i), lastPt = i == n - 1;
      canvas.drawLine(
          Offset(x, base + 4.0),
          Offset(x, base + 9.0),
          Paint()
            ..color = lastPt ? _blue : _ink3.withValues(alpha: 0.6)
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round);
      final t = _tp(times[i], 10.5, lastPt ? FontWeight.w600 : FontWeight.w500,
          lastPt ? _ink2 : _ink3);
      t.paint(
          canvas,
          Offset(
              (x - t.width / 2).clamp(axisW, size.width - t.width).toDouble(),
              base + 13.0));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    if (n == 0) return;
    if (values2 != null) return _paintBp(canvas, size);
    final axisW = compact ? 24.0 : 36.0,
        top = compact ? 14.0 : 22.0,
        bottom = compact ? 14.0 : 30.0,
        padL = compact ? 10.0 : 22.0,
        padR = compact ? 12.0 : 22.0;
    final all = [...values, ...?values2, lo, if (!openTop) hi];
    var vMax = all.reduce(math.max), vMin = all.reduce(math.min);
    final span = math.max(vMax - vMin, 1.0);
    // เผื่อบน/ล่างให้ค่ากำกับไม่ชนขอบ
    vMax += span * 0.18;
    vMin -= span * 0.18;
    final base = size.height - bottom;
    double yOf(double v) =>
        top + (base - top) * (1 - (v - vMin) / (vMax - vMin));
    double xOf(int i) => n < 2
        ? (axisW + size.width) / 2
        : axisW + padL + (size.width - axisW - padL - padR) * i / (n - 1);

    // แกนตั้งแบบเดียวกับกราฟความดัน: เส้นประจุดที่เลขกลม + ตัวเลขเทา
    // ขีดแดงสั้นที่แกนซ้าย = ขอบช่วงค่าปกติ (ไม่มีแถบพื้น/เส้นยาวที่แกน)
    final step = () {
      final raw = (vMax - vMin) / (compact ? 2.0 : 3.0);
      for (final c in const [0.5, 1.0, 2.0, 5.0, 10.0, 20.0, 25.0, 50.0]) {
        if (c >= raw * 0.8) return c;
      }
      return 100.0;
    }();
    final dot = Paint()..color = _ink3.withValues(alpha: 0.45);
    for (var v = (vMin / step).ceil() * step; v <= vMax; v += step) {
      final y = yOf(v);
      // ไม่ชิดขอบบน/ฐานจนตัวเลขชน
      if (y < top - 6.0 || y > base - 8.0) continue;
      for (var x = axisW; x < size.width; x += 7.0) {
        canvas.drawCircle(Offset(x, y), 0.8, dot);
      }
      final t = _tp(step < 1 ? v.toStringAsFixed(1) : v.round().toString(),
          compact ? 9.0 : 11.0, FontWeight.w500, _ink3);
      t.paint(canvas, Offset(axisW - 10.0 - t.width, y - t.height / 2));
    }
    final mark = Paint()
      ..color = _vsHot
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (final v in [if (!openTop) hi, lo]) {
      canvas.drawLine(
          Offset(axisW - 7.0, yOf(v)), Offset(axisW - 2.0, yOf(v)), mark);
    }
    // ไม่มีเส้นฐาน (แบบกราฟความดัน) · ขีดเวลาใต้กราฟวาดท้าย

    void series(List<double> vals, List<String> lbl, Color ink, bool below,
        double lo2, double hi2) {
      final pts = [for (var i = 0; i < n; i++) Offset(xOf(i), yOf(vals[i]))];
      final (line, _) = _VsSpark._curve(pts, Size(size.width, base), top);
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(
          pts.first.dx - 1.0, 0.0, pts.last.dx + 1.0, size.height));
      // ไม่มีพื้นใต้เส้น (แบบกราฟความดัน)
      canvas.drawPath(
          line,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeJoin = StrokeJoin.round
            ..color = ink);
      canvas.restore();
      for (var i = 0; i < n; i++) {
        final out = vals[i] < lo2 || vals[i] > hi2;
        final c = out ? _vsHot : ink;
        final lastPt = i == n - 1;
        canvas.drawCircle(
            pts[i],
            compact ? (lastPt ? 4.8 : 3.6) : (lastPt ? 6.0 : 4.6),
            Paint()..color = Colors.white);
        canvas.drawCircle(
            pts[i],
            compact ? (lastPt ? 3.4 : 2.4) : (lastPt ? 4.2 : 3.0),
            Paint()..color = c);
        // จุดที่เลือกอยู่: ป้าย focus แสดงค่าแทน (ไม่ซ้อนเลขใต้ป้าย)
        if (tipA > 0.3 && pickF != null && pickF!.round() == i) continue;
        final t = _tp(
            lbl[i],
            compact ? (lastPt ? 10.5 : 9.5) : (lastPt ? 12.5 : 11.0),
            lastPt ? FontWeight.w700 : FontWeight.w600,
            out ? _vsHot : _ink2);
        t.paint(
            canvas,
            Offset(
                (pts[i].dx - t.width / 2)
                    .clamp(axisW, size.width - t.width)
                    .toDouble(),
                below
                    ? pts[i].dy + 8.0
                    : pts[i].dy - (compact ? 6.0 : 9.0) - t.height));
      }
    }

    if (values2 != null && labels2 != null) {
      series(values2!, labels2!, const Color(0xFF7DA2F5), true, 60.0, 89.0);
    }
    series(values, labels, const Color(0xFF2F6BF0), false, lo,
        openTop ? double.infinity : hi);

    // ขีดบอกรอบที่วัด + เวลา ใต้กราฟ (รอบล่าสุด = ขีดกรมท่า) แบบกราฟความดัน
    // ไทล์เล็ก: เวลาเฉพาะรอบแรกกับรอบล่าสุด ชิดฐาน (ทุกรอบเบียดกันอ่านไม่ออก)
    for (var i = 0; i < n && compact; i++) {
      final lastPt = i == n - 1;
      if (i != 0 && !lastPt) continue;
      final t = _tp(times[i], 9.0, lastPt ? FontWeight.w600 : FontWeight.w500,
          lastPt ? _ink2 : _ink3);
      t.paint(
          canvas,
          Offset(
              (xOf(i) - t.width / 2)
                  .clamp(axisW, size.width - t.width)
                  .toDouble(),
              base + 2.0));
    }
    for (var i = 0; i < n && !compact; i++) {
      final x = xOf(i), lastPt = i == n - 1;
      canvas.drawLine(
          Offset(x, base + 4.0),
          Offset(x, base + 9.0),
          Paint()
            ..color = lastPt ? _blue : _ink3.withValues(alpha: 0.6)
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round);
      final t = _tp(times[i], 10.5, lastPt ? FontWeight.w600 : FontWeight.w500,
          lastPt ? _ink2 : _ink3);
      t.paint(
          canvas,
          Offset(
              (x - t.width / 2).clamp(axisW, size.width - t.width).toDouble(),
              base + 13.0));
    }
    if (pickF != null) {
      final f = pickF!.clamp(0.0, n - 1.0);
      final i0 = f.floor(), i1 = math.min(i0 + 1, n - 1), t = f - i0;
      final i = f.round();
      final v = values[i];
      final out = v < lo || (!openTop && v > hi);
      _tip(
          canvas,
          size,
          xOf(i0) + (xOf(i1) - xOf(i0)) * t,
          [yOf(values[i0] + (values[i1] - values[i0]) * t)],
          base,
          '${labels[i]} $unit',
          times[i],
          out ? (v < lo ? 'ต่ำกว่าปกติ' : 'สูงกว่าปกติ') : null,
          tipA);
    }
  }

  @override
  bool shouldRepaint(_VsDetailChart old) =>
      old.pick != pick ||
      old.pickF != pickF ||
      old.tipA != tipA ||
      old.compact != compact ||
      old.values.join(',') != values.join(',') ||
      old.values2?.join(',') != values2?.join(',') ||
      old.times.join(',') != times.join(',');
}

/// เหรียญเตือน (แดง) ของการ์ดสัญญาณชีพที่ผิดปกติ + idle เป็นเรื่องสั้น 3 จังหวะ ทุก ~3.6 วินาที:
/// 1) ติ้ง: เด้งขึ้นพองออกแล้วกลับ 2) หมุนรอบตัวหนึ่งรอบ 3) shimmer: แถบแสงกวาดเฉียงผ่านหน้าเหรียญ แล้วพัก
/// วาดใน RepaintBoundary ของตัวเอง (เหรียญเล็ก 22px) ไม่ทำให้การ์ดทั้งใบวาดใหม่
class _VsBadCoin extends StatefulWidget {
  const _VsBadCoin();
  @override
  State<_VsBadCoin> createState() => _VsBadCoinState();
}

class _VsBadCoinState extends State<_VsBadCoin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3600))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // หมุนเฉดส้มของป้ายเดิมเป็นแดง (กฎสี: ผิดปกติ = แดง) · ขาว/เทาไม่เปลี่ยน
  static const _red = ColorFilter.matrix(<double>[
    0.9846,
    0.5221,
    -0.5066,
    0,
    0,
    -0.0435,
    0.873,
    0.1706,
    0,
    0,
    0.4765,
    -0.2776,
    0.8011,
    0,
    0,
    0,
    0,
    0,
    1,
    0
  ]);

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            double seg(double a, double b) =>
                ((t - a) / (b - a)).clamp(0.0, 1.0);
            // 1) ติ้ง (0–14%): เด้งขึ้น + พอง แล้วกลับลงแบบเด้งเบา
            final d = seg(0.0, 0.14);
            final ding = math.sin(d * math.pi);
            // 2) หมุน (12–44%): หนึ่งรอบ เร่งแล้วชะลอ
            final spin = Curves.easeInOutCubic.transform(seg(0.12, 0.44));
            // 3) shimmer (44–64%): แถบแสงกวาดซ้ายล่างไปขวาบน
            final sh = seg(0.44, 0.64);
            Widget coin = ColorFiltered(
              colorFilter: _red,
              child: _PeBadge25D(
                  kind: 1, size: 36.0, tilt: 0.55 + 2 * math.pi * spin),
            );
            if (sh > 0.0 && sh < 1.0) {
              final p = -0.4 + 1.8 * sh;
              coin = ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (r) => LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: const [
                    Color(0x00FFFFFF),
                    Color(0xD9FFFFFF),
                    Color(0x00FFFFFF)
                  ],
                  stops: [
                    (p - 0.18).clamp(0.0, 1.0),
                    p.clamp(0.0, 1.0),
                    (p + 0.18).clamp(0.0, 1.0)
                  ],
                ).createShader(r),
                child: coin,
              );
            }
            return Transform.translate(
              offset: Offset(0.0, -5.0 * ding),
              child: Transform.scale(scale: 1.0 + 0.2 * ding, child: coin),
            );
          },
        ),
      );
}

/// ภาพประกอบการ์ดอาการสำคัญ (Figma 1134:900): ใบบันทึก "อาการสำคัญ" ปากกา หูฟังแพทย์
/// แปลงจาก SVG 512×512 เป็น (path, สี) วาดด้วย CustomPainter (ไม่เพิ่มไฟล์ asset / แพ็กเกจ svg)
const List<(String, int)> _ccArtPaths = [
  (
    'M66.2 202.7C66 199.4 66.3 198.3 69.4 196.7C75.8 193.4 82.2 190.2 88.6 186.9L149.3 155.6L201.9 128.5L218.1 120.2C237.1 110.3 234.4 110.3 248.8 125.5L271.7 149.6C274.3 152.3 279.2 157.6 281.8 159.8L282.1 160C283 159.3 283.5 159.1 284.5 158.5C284.5 157.4 284.4 156.6 284.3 155.4C283.7 148.8 285.8 143.3 291.3 139.4C292.8 138.3 294.7 137.5 295.9 136.2C296.3 131.1 299 131.2 302.4 128.9C311.4 122.7 320.5 135.8 312.4 142.2C312.2 142.3 312 142.5 311.8 142.7C314.5 146.4 316.4 149.8 311.8 153.2C310.7 154 306.4 156.1 305.2 156.1C301.1 156.2 299.5 157 296.5 160.4C300.8 171.4 321.7 189.5 331.3 196.8C333.1 198.2 340.8 203.6 341.5 204.6C345.9 204 349 206.4 352.5 208.7C367.6 218.4 385.3 227.3 403.8 224.5C408.2 223.8 414.5 222 418 219C420.9 217.6 425 213.5 424.9 210.1C424.8 199.4 418.7 188.2 415 178.4C414 175.9 413.3 174.3 413.3 171.7C413.4 171.4 413.5 170.6 413.6 170.2C414.1 168.9 414.8 168.1 415.8 167.2C418.1 165.9 419 166.3 421.3 165.7C422.6 166.7 423.7 167 425 168.1C429.4 172.4 435.8 194.3 437.6 201.1C440.5 211.8 438.4 221.4 429.9 228.5C433.5 231.1 438.1 236.2 441.2 239.5C454.2 253 466.1 269.5 469.1 288.5C469.6 292 469.9 295.4 470.1 298.9C469.7 303.3 469.4 307.6 468.5 312C465.9 324.6 459 336 449.1 344.2C436.4 354.8 423 358.1 407.3 360.6C407.3 354.5 405.8 351.8 403.1 346.5C406.1 345.7 411 345.3 414.3 344.6C425.7 342.2 436.8 337.1 444.5 328.2C445.3 327.3 446.8 325.8 446.7 324.6C446.6 322.5 448.2 318.1 448.7 315.8C449.9 310.5 449.7 304.7 449 299.3C446.8 282.7 433.9 267.7 422.8 255.8C419.3 252.1 414.5 247 410.6 244C406.5 244.4 403.5 245 399.2 245.1C379.8 245.7 366.9 240.3 349.9 233.1C352.4 236.2 358.3 242.1 361.2 245.1L379.6 264.7C382.5 267.9 386 271.3 388.6 274.7C389.3 275.5 389.5 276.9 389.5 277.9C389.5 278.7 389.5 279.4 389.6 280.1C391.3 281.3 393.6 283.6 394.6 285.3C398.9 292.1 389.6 295.1 385.3 297.6C385.2 299 385 300.3 384.9 301.7C382.5 304.5 375.2 307.6 371.7 309.6C358.7 316.5 345.6 323.3 332.4 330.1C305.6 344.4 278.6 358.6 251.6 372.5C242 377.5 232.5 382.7 222.9 387.6C218.3 389.9 212.6 390 208.8 386.2C205.8 383.3 202.8 379.7 199.9 376.6L184.9 359.9L140.1 310.5L83.2 248.6L68.9 233C65.6 229.5 62.3 226.2 59.4 222.5C57.6 220.2 57.9 218.7 58.2 216C60.7 213 62.3 212.6 65.9 211.3C66.1 210.1 66 204.6 66.2 202.7Z',
    0xFFF3F2F4
  ),
  (
    'M66.2 202.7C68.3 204.1 72.5 209 74.3 211L92 229.9L184.4 330.6L205.9 354.1C208.8 357.2 212.5 362.1 215.8 364.5C217.3 365.6 219.5 366 221.4 365.8C224.7 365.3 245.9 353.5 250.5 351.1L340.8 304.1L374.1 286.8C378.6 284.5 383.2 282.2 387.8 279.9C388.3 279.6 389.1 278.4 389.5 277.9C389.5 278.7 389.5 279.4 389.6 280.1C391.3 281.3 393.6 283.6 394.6 285.3C398.9 292.1 389.6 295.1 385.3 297.6C385.2 299 385 300.3 384.9 301.7C382.5 304.5 375.2 307.6 371.7 309.6C358.7 316.5 345.6 323.3 332.4 330.1C305.6 344.4 278.6 358.6 251.6 372.5C242 377.5 232.5 382.7 222.9 387.6C218.3 389.9 212.6 390 208.8 386.2C205.8 383.3 202.8 379.7 199.9 376.6L184.9 359.9L140.1 310.5L83.2 248.6L68.9 233C65.6 229.5 62.3 226.2 59.4 222.5C57.6 220.2 57.9 218.7 58.2 216C60.7 213 62.3 212.6 65.9 211.3C66.1 210.1 66 204.6 66.2 202.7Z',
    0xFFF3F2F4
  ),
  (
    'M66.2 202.7C68.3 204.1 72.5 209 74.3 211L92 229.9L184.4 330.6L205.9 354.1C208.8 357.2 212.5 362.1 215.8 364.5C217.3 365.6 219.5 366 221.4 365.8C224.7 365.3 245.9 353.5 250.5 351.1L340.8 304.1L374.1 286.8C378.6 284.5 383.2 282.2 387.8 279.9C388.3 279.6 389.1 278.4 389.5 277.9C389.5 278.7 389.5 279.4 389.6 280.1C389.2 282.8 390.3 286.4 388.3 288.8C387.7 289.6 386.4 290.5 385.4 290.9C378.4 294.3 371.5 298 364.6 301.6L298.8 336L248.6 362.2C240.1 366.7 231.5 371.3 222.9 375.7C221.6 376.4 220.5 376.6 219.1 376.8C217.3 377.1 214.2 376.3 213 375.1C210.5 372.6 208 369.7 205.6 367.1L191.2 351.3L140.6 295.8L93.3 244.2L76.8 226.4C73.6 223 70.3 219.5 67.3 216C66.1 214.6 66 213 65.9 211.3C66.1 210.1 66 204.6 66.2 202.7Z',
    0xFFAEB7CE
  ),
  (
    'M421.3 165.7C422.6 166.7 423.7 167 425 168.1C429.4 172.4 435.8 194.3 437.6 201.1C440.5 211.8 438.4 221.4 429.9 228.5C433.5 231.1 438.1 236.2 441.2 239.5C454.2 253 466.1 269.5 469.1 288.5C469.6 292 469.9 295.4 470.1 298.9C469.7 303.3 469.4 307.6 468.5 312C465.9 324.6 459 336 449.1 344.2C436.4 354.8 423 358.1 407.3 360.6C407.3 354.5 405.8 351.8 403.1 346.5C406.1 345.7 411 345.3 414.3 344.6C425.7 342.2 436.8 337.1 444.5 328.2C445.3 327.3 446.8 325.8 446.7 324.6L447.1 324.7C448.3 323.9 450 321 450.7 319.7C468.2 288.2 439.7 254.8 416.9 235.7C415.9 236 414.9 236.3 413.9 236.6C388.2 243.1 364 232.7 342.7 219.5C339.2 217.3 337.7 216.2 336.7 212.1C336.9 210.3 337 209.7 337.6 208C339.1 206.3 339.7 205.9 341.5 204.6C345.9 204 349 206.4 352.5 208.7C367.6 218.4 385.3 227.3 403.8 224.5C408.2 223.8 414.5 222 418 219C420.9 217.6 425 213.5 424.9 210.1C424.8 199.4 418.7 188.2 415 178.4C414 175.9 413.3 174.3 413.3 171.7C413.4 171.4 413.5 170.6 413.6 170.2C414.1 168.9 414.8 168.1 415.8 167.2C418.1 165.9 419 166.3 421.3 165.7Z',
    0xFF26407B
  ),
  (
    'M421.3 165.7C422.6 166.7 423.7 167 425 168.1L424.6 168.8C422.9 169 420.9 168.3 419.5 168.8C416.8 169.7 416.3 172.5 413.3 171.7C413.4 171.4 413.5 170.6 413.6 170.2C414.1 168.9 414.8 168.1 415.8 167.2C418.1 165.9 419 166.3 421.3 165.7Z',
    0xFF2C63BF
  ),
  (
    'M421.4 175.5C422.2 175.5 423.2 175.3 423.9 175.9C426.1 177.5 431.1 193.5 432 197C432.6 199.2 433 201.4 433.3 203.6C433.9 209 432.5 212.8 429.1 217.1C428.1 217.5 427.4 218 426.5 217.2C426.3 215.3 428.1 213.2 428.7 211.3C430.8 205.1 428.8 199.8 427.3 193.9C426.6 191 421.1 177.2 421.4 175.5Z',
    0xFF2C63BF
  ),
  (
    'M295.9 136.2C296.3 131.1 299 131.2 302.4 128.9C311.4 122.7 320.5 135.8 312.4 142.2C312.2 142.3 312 142.5 311.8 142.7C314.5 146.4 316.4 149.8 311.8 153.2C310.7 154 306.4 156.1 305.2 156.1C301.1 156.2 299.5 157 296.5 160.4C300.8 171.4 321.7 189.5 331.3 196.8C333.1 198.2 340.8 203.6 341.5 204.6C339.7 205.9 339.1 206.3 337.6 208C335.3 206.9 331.4 204 329.2 202.4C316 192.8 303.5 181.3 293.2 168.5C291.6 166.6 290.2 164.5 288.8 162.4C287.3 160.2 286.1 157.3 284.3 155.4C283.7 148.8 285.8 143.3 291.3 139.4C292.8 138.3 294.7 137.5 295.9 136.2Z',
    0xFFD8DAE5
  ),
  (
    'M295.9 136.2C296.3 131.1 299 131.2 302.4 128.9C311.4 122.7 320.5 135.8 312.4 142.2C312.2 142.3 312 142.5 311.8 142.7L311.5 142.8C307.5 144.3 305.7 146.5 301.4 144.9C301.3 143.1 301.2 142.1 300.7 140.3C299.4 138.2 298.5 136.8 295.9 136.2Z',
    0xFF2D3E5B
  ),
  (
    'M311.8 142.7C314.5 146.4 316.4 149.8 311.8 153.2C310.7 154 306.4 156.1 305.2 156.1C301.1 156.2 299.5 157 296.5 160.4L296.2 160.5C294.4 159 294.4 156.5 293.9 154.6C293.5 150.3 297.4 145.7 301.4 144.9C305.7 146.5 307.5 144.3 311.5 142.8L311.8 142.7Z',
    0xFFF3F2F4
  ),
  (
    'M300.7 140.3C301.2 142.1 301.3 143.1 301.4 144.9C297.4 145.7 293.5 150.3 293.9 154.6C293.8 155.2 293.9 154.9 293.6 155.5C292.6 154.3 292.3 150.7 292.6 149.2C293.6 144.4 296.9 142.9 300.3 140.6L300.7 140.3Z',
    0xFFAEB7CE
  ),
  (
    'M284.3 155.4C286.1 157.3 287.3 160.2 288.8 162.4C290.2 164.5 291.6 166.6 293.2 168.5C303.5 181.3 316 192.8 329.2 202.4C331.4 204 335.3 206.9 337.6 208C337 209.7 336.9 210.3 336.7 212.1C333.6 211.2 319.2 199.8 316.2 197.1C310.9 192.2 304.9 184.9 299.7 179.6C295.9 175.7 291.7 171.1 288.2 166.9C286.6 164.9 285.6 161.3 284.6 158.9L284.5 158.5C284.5 157.4 284.4 156.6 284.3 155.4Z',
    0xFFAEB7CE
  ),
  (
    'M275.7 182C276.9 181.9 278 181.9 279.1 182.4C281.7 183.6 284 186.2 281.7 188.9C281.2 189.5 279.4 190.6 278.6 191C270.1 195.4 261.6 199.9 253.1 204.3L208 227.6L181.2 241.4C177 243.5 169.1 248 165.1 249.5C162.1 250.2 159.8 249.6 158.3 246.6C156.8 243.8 159.4 242.1 161.7 240.9C167.9 237.6 174.3 234.3 180.6 231.1L221.2 210.1L256.2 192C261.9 189.1 270.1 184.5 275.7 182Z',
    0xFFD8DAE5
  ),
  (
    'M300.2 212.5C301.7 212.4 303.1 212.4 304.4 213.2C308.4 215.7 307.7 218.7 303.8 220.8C295.1 225.4 286.3 229.9 277.5 234.5L224.6 262L202.5 273.5C200.2 274.7 194.4 277.9 192.2 278.4C190.8 278.7 189.7 278.8 188.4 278.2C186.4 277.3 184.6 274.5 186 272.4C186.7 271.4 188.8 270 189.9 269.4C199.1 264.7 208.3 259.9 217.4 255.2L274.1 225.8C281 222.3 287.8 218.5 294.7 215C296.5 214 298.2 213.1 300.2 212.5Z',
    0xFFD8DAE5
  ),
  (
    'M322.1 254C324.8 253.8 327.8 254.5 329 257.3C329.3 258 329.3 258.9 329 259.6C328.4 261.1 327.3 261.8 326 262.5C318.1 266.7 310.1 270.7 302.2 274.8L266.3 293.1L238.8 307.3C234.9 309.3 228.6 312.9 224.7 314.5C219 315.8 214.6 310.2 219.8 306.5C221.2 305.5 224.5 304 226.2 303.1L239 296.5L280.7 275.1L307.7 261.2C311.8 259.1 318 255.6 322.1 254Z',
    0xFFD8DAE5
  ),
  (
    'M291.7 238.3C297.2 237.8 301.5 243.1 295.5 246.3C288.9 249.9 282.3 253.3 275.7 256.7L237.6 276.6L218.1 286.9C214.8 288.6 209.3 291.7 205.9 292.9C204.6 293.1 203.2 293.3 202 292.6C197.9 290.3 197.9 286.9 202.1 284.7C207.3 281.9 212.5 279.3 217.7 276.6L254.6 257.3L279.3 244.4C281.6 243.2 289.6 238.9 291.7 238.3Z',
    0xFFD8DAE5
  ),
  (
    'M258.8 212.5C261.4 212.4 263.9 213.3 265.3 215.7C266.5 218.1 264.1 219.9 262.2 221C257.4 223.5 252.6 226 247.7 228.5L218.7 243.6L193.8 256.4C189.6 258.6 182.7 262.4 178.5 264.1C175.8 264.5 173.3 263.8 172.1 261C170.8 258.1 173.2 256.7 175.4 255.5C181.7 252.1 188.1 248.9 194.4 245.6L227 228.8L247.2 218.3C250.4 216.6 255.6 213.7 258.8 212.5Z',
    0xFFD8DAE5
  ),
  (
    'M241.3 146.2C243.3 146.7 251.6 155.9 253.8 157.7C262.2 164.5 244.3 170.8 244.9 165C246.6 163.4 251 164.3 251.5 161.5C251.3 160.6 250.4 159.2 249.5 159C247.9 161.1 246 162.1 243.4 162.2C233.9 162.8 235.3 150.6 225.4 158.5C226.9 158.6 227.6 158.7 229.1 159C230 160.7 231.8 163.6 233.6 164.3C235.2 164.1 237.3 164.3 236.7 166.5C235.6 167.6 234.1 168 232.6 168.4C230.4 167.3 226.8 163.7 225.4 161.6C221.2 160.1 219.4 158.6 223.6 155.2C227.3 152.1 231.6 151.2 235.9 153.9C238.1 155.3 239.7 157.5 242.1 158.5C243.5 159.1 245.5 158.6 246 157.1C246 154.6 240.5 150.6 238.5 148.2L238.2 147.9C239.2 147.3 240.3 146.7 241.3 146.2Z',
    0xFF26407B
  ),
  (
    'M182.3 167.3C183 167.2 183.8 167.2 184.6 167.3C189.1 168 187.1 170.4 188.5 172.2C192.1 172.9 189.6 174.7 190.6 175.5C191.4 176.1 196.5 180 197.5 181.2C198.2 182 200 183.2 200.2 184.4C200.6 186.6 197.5 187 196.3 185.7C195.2 184.7 193.8 183.4 192.6 182.2C190.7 182.9 187.6 183.9 187.5 186.3C188.6 188.4 191.2 186.9 192.6 186C193.8 186.7 194.8 187.2 194.4 188.7C193.7 189.5 193 189.8 192 190.3C188.6 191.2 182.2 190 182.9 185.1C183.3 182.5 187.9 180.6 190.3 179.5C189.2 178.9 188.2 178.6 187.1 178.1C183.5 179 183.3 180.6 180.2 182.2C179.2 181.8 179.1 181.8 178.5 180.9C177.6 177 185.6 175.8 186.2 174.1C185.7 173.8 184.8 173.6 184.3 173.6C179.7 173.5 177 169.9 182.3 167.3Z',
    0xFF26407B
  ),
  (
    'M213.5 160.8C214 160.8 214.6 160.8 215.1 160.8C220.5 160.8 225.1 166.7 229 170.6C227.5 171.5 226.9 171.8 225.4 172.5C222.3 170.1 219.4 165.7 215.7 164.3C214.8 164 213.4 163.8 212.5 164.4C209.4 166.5 210.9 167.8 212.6 169.8C212.9 169.7 215 167.8 216.4 167C217.4 167.8 218.2 168.7 219.1 169.6C214.9 172 215.7 172.7 218.9 175.8C217.6 176.7 216.8 177.1 215.4 177.8C212.8 175.5 207.7 171.4 206.5 168.5C204.6 164 210 161.6 213.5 160.8Z',
    0xFF26407B
  ),
  (
    'M118.5 210.1C123.3 209.9 130.6 213.9 130.1 219.7C129.8 223.5 123.2 226 119.9 225.2C116.8 224.4 114.8 222.2 113.1 219.6C114.6 218.4 117.7 215.8 119.6 216.6C120.2 217.3 120.7 217.6 120.7 218.5C120.4 219.3 119.1 219.8 118.3 220.3C124.2 224.6 127.5 219.5 123.9 215.6C122.7 214.3 121.1 213.5 119.3 213.5C116 213.4 113.9 215.7 111.7 217.8C110.8 217 109.8 216.2 108.9 215.5C111.5 212 114.3 210.6 118.5 210.1Z',
    0xFF26407B
  ),
  (
    'M145.1 196.1C151.1 195.5 156.2 202.1 159.9 206.3C158.6 207.1 157.8 207.4 156.4 208C153.9 205.6 150.3 201.6 147.3 199.7C146.1 198.9 142 200.3 141.3 202C141.7 202.7 141.7 202.5 142.6 202.7C143.7 203.2 149.7 209.7 150.8 210.8C149.3 211.8 148.8 212 147.2 212.8C145.2 211 143.1 208.6 141.1 206.8C139.3 205.2 138 204.4 136.2 202.5C136 199.4 142.5 196.6 145.1 196.1Z',
    0xFF26407B
  ),
  (
    'M172.3 182.3C174.3 182 174.8 183.5 175.7 184.9C174 185.2 168.3 186 168.6 188.5C170.5 189.8 177.2 186.6 180.2 188.3C181.4 188.7 182.9 189.6 183.3 191C184.8 195.5 178.1 197.3 175.3 198.1C173.7 198.3 171.4 197.6 171.5 195.9C172.6 194.7 179 195 179 191.8C176.9 189.8 169.1 194.1 166.3 191.8C159.8 186.6 168 183.1 172.3 182.3Z',
    0xFF26407B
  ),
  (
    'M129.2 204.1C129.9 204 131 204 131.6 204.1C135.4 204.8 141.5 211.6 143.7 214.6C142.6 215.2 141.4 215.6 140.3 216.1C139.5 215.6 138.3 214.4 137.6 213.7C133.2 209.2 131.3 204.9 125.5 210C124.5 209.2 123.8 208.6 122.9 207.7C124.9 205.5 126.3 204.6 129.2 204.1Z',
    0xFF26407B
  ),
  (
    'M156.7 190C157.6 190 158.2 190.1 159.1 190.2C162.2 190.6 169.5 198.1 170.9 200.5C169.8 201.2 168.8 201.7 167.6 202.3C166.8 201.6 165.5 200.2 164.7 199.4C160.5 195.2 158.3 191.1 152.9 196.1C151.7 195.3 151.1 195.2 150.8 193.8C151.3 191.5 154.6 190.4 156.7 190Z',
    0xFF26407B
  ),
  (
    'M197.6 169C203.3 168.9 205.8 173.1 209.6 176.6C210.5 177.4 211.4 178.4 212.2 179.4C211 180.2 210 180.6 208.8 181.2L206 178.4C204.7 177.2 203.4 175.9 202.1 174.6C198.9 171.5 197 172.2 194.2 175.2C193.4 174.5 192.5 174.1 192.1 173.1C192 170.7 195.7 169.5 197.6 169Z',
    0xFF26407B
  ),
  (
    'M174.7 280.6C181.2 279.7 184.7 286 178.4 288.2C175.8 288.7 172.8 288.4 171.6 285.7C171.2 284.9 171.2 284 171.5 283.2C172.1 281.6 173.4 281.2 174.7 280.6Z',
    0xFFD8DAE5
  ),
  (
    'M159.4 264.8C160.4 264.7 162.1 264.6 162.9 264.8C167.4 266.2 168.6 270.4 163.8 272.5C157.6 273.2 153.2 268 159.4 264.8Z',
    0xFFD8DAE5
  ),
  (
    'M204.7 314.5C210.5 313.9 215.3 319.1 209.3 322.4C203.1 323.5 198.7 317.9 204.7 314.5Z',
    0xFFD8DAE5
  ),
  (
    'M145 248.8C151.5 248.2 155 253.9 148.8 256.5C142.6 257.1 138.5 251.6 145 248.8Z',
    0xFFD8DAE5
  ),
  (
    'M215.6 153.9C216.8 154.6 217.2 155.2 218 156.3C214.2 158.6 211.1 161.2 206.7 160.4C205.4 159.5 205 159 204.1 157.8C205 157.2 205.7 156.6 206.8 156.5C210.3 157.6 212.2 155.8 215.6 153.9Z',
    0xFF26407B
  ),
  (
    'M50.5 258.7C47.7 256.5 44.9 253.8 44.8 250C44.8 247.7 45.7 245.5 47.3 243.9C49 242.2 51.3 241.2 53.8 241.2C58.1 241.2 61.2 245.4 64 248.3C70.7 248.2 73.4 250.8 78 255.4C96 273.2 113.9 291.1 131.7 309.1L147.3 324.8C149.4 327 154.7 331.9 156.5 334.2C162.3 339.3 173.8 355.4 176.8 362.8C177.4 365 178.5 366.6 179.1 368.5C180 369.9 182.9 372.9 182.3 374.3C181.1 377.3 178.8 376 177.4 375C178.2 378.8 177.7 383.3 172.7 381.1C170.7 380.2 168.7 378.4 166.8 377.6C153.4 372.3 142 364.5 131.6 354.6C123.4 346.8 114.9 338.8 106.5 331.2C101.4 326.5 95.7 320.3 89.9 316.6C86.3 317.8 83.8 317.9 80.6 315.3C77.3 312.4 74.2 309.2 71 306.2C64.6 300.1 58.2 294 51.8 287.9C48 284.2 43.5 280.3 40 276.5C36.8 273 38.8 269.4 42.3 267C41.3 264.1 41.2 263.7 41.6 260.6C44.7 256.2 49.2 255.4 49.1 261.8C49.7 261.2 50.3 260.7 50.9 260.1C51.1 259.2 51.1 259.7 50.5 258.7Z',
    0xFF397BE2
  ),
  (
    'M41.6 260.6C44.7 256.2 49.2 255.4 49.1 261.8C46.4 270.7 51.1 272.9 56.9 278.7C66.2 288.2 75.8 297.5 85.3 306.8C88.8 310.2 92.8 311.1 95 305.8L123.5 334C128.2 338.6 135 345.8 139.7 349.8C140.1 348.8 140.4 345.6 140.7 344C144.1 336.6 148.6 334.4 156.5 334.2C162.3 339.3 173.8 355.4 176.8 362.8C177.4 365 178.5 366.6 179.1 368.5C180 369.9 182.9 372.9 182.3 374.3C181.1 377.3 178.8 376 177.4 375C178.2 378.8 177.7 383.3 172.7 381.1C170.7 380.2 168.7 378.4 166.8 377.6C153.4 372.3 142 364.5 131.6 354.6C123.4 346.8 114.9 338.8 106.5 331.2C101.4 326.5 95.7 320.3 89.9 316.6C86.3 317.8 83.8 317.9 80.6 315.3C77.3 312.4 74.2 309.2 71 306.2C64.6 300.1 58.2 294 51.8 287.9C48 284.2 43.5 280.3 40 276.5C36.8 273 38.8 269.4 42.3 267C41.3 264.1 41.2 263.7 41.6 260.6Z',
    0xFFF3F2F4
  ),
  (
    'M156.5 334.2C162.3 339.3 173.8 355.4 176.8 362.8C177.4 365 178.5 366.6 179.1 368.5C180 369.9 182.9 372.9 182.3 374.3C181.1 377.3 178.8 376 177.4 375C176.2 373.9 175.9 373.6 174.6 372.7C173 372.5 169.4 370.9 167.8 370.2C159.3 366.2 146.3 356.5 139.7 349.8C140.1 348.8 140.4 345.6 140.7 344C144.1 336.6 148.6 334.4 156.5 334.2Z',
    0xFF26407B
  ),
  (
    'M174.4 361.9C175.2 362.2 176 362.5 176.8 362.8C177.4 365 178.5 366.6 179.1 368.5C180 369.9 182.9 372.9 182.3 374.3C181.1 377.3 178.8 376 177.4 375C176.2 373.9 175.9 373.6 174.6 372.7C173 372.5 169.4 370.9 167.8 370.2C168.4 369.6 168.1 367.6 169 365.7C170.5 363.3 171.8 362.7 174.4 361.9Z',
    0xFFD8DAE5
  ),
  (
    'M175.2 369.7C176.5 368.5 177.3 368 179.1 368.5C180 369.9 182.9 372.9 182.3 374.3C181.1 377.3 178.8 376 177.4 375C176.2 373.9 175.9 373.6 174.6 372.7C174.4 371.3 174.6 370.9 175.2 369.7Z',
    0xFF26407B
  ),
  (
    'M167.8 370.2C168.4 369.6 168.1 367.6 169 365.7C171 367.6 172.5 369 175.2 369.7C174.6 370.9 174.4 371.3 174.6 372.7C173 372.5 169.4 370.9 167.8 370.2Z',
    0xFFAEB7CE
  ),
  (
    'M50.5 258.7C47.7 256.5 44.9 253.8 44.8 250C44.8 247.7 45.7 245.5 47.3 243.9C49 242.2 51.3 241.2 53.8 241.2C58.1 241.2 61.2 245.4 64 248.3C58.7 249.9 56.7 251.4 53.9 256C53.4 257.4 53 258.5 52.5 259.9C53.4 260 55 260.1 55.6 260.6C59.6 264.1 63.6 268.4 67.4 272.2L92.7 297.2C94.5 300.8 94.8 301.7 95 305.8C92.8 311.1 88.8 310.2 85.3 306.8C75.8 297.5 66.2 288.2 56.9 278.7C51.1 272.9 46.4 270.7 49.1 261.8C49.7 261.2 50.3 260.7 50.9 260.1C51.1 259.2 51.1 259.7 50.5 258.7Z',
    0xFF26407B
  ),
  (
    'M92.7 297.2C95 298.2 102.6 306.2 104.8 308.4L127.1 330.8C130.3 334 133.5 337 136.7 340.2C138 341.6 139.2 342.8 140.7 344C140.4 345.6 140.1 348.8 139.7 349.8C135 345.8 128.2 338.6 123.5 334L95 305.8C94.8 301.7 94.5 300.8 92.7 297.2Z',
    0xFF2C63BF
  ),
  (
    'M407.3 360.6C423 358.1 436.4 354.8 449.1 344.2C459 336 465.9 324.6 468.5 312C469.4 307.6 469.7 303.3 470.1 298.9C473.7 309.5 470.4 325.3 465.5 334.9C456.5 352.2 441.4 363.4 423.4 369.5C420.8 370.4 418.1 371.1 415.5 371.7C414.3 371.9 409.7 372.6 409.4 373.6C406.3 385.2 397.7 392.8 386.5 396.8C365.9 404.2 332 398.7 323.2 376.1C320.5 369.3 322.7 358.2 329.6 354.8C332.3 347.9 335.6 343.2 341.9 339.4C344.6 332.1 347.1 328.9 354.4 325.6C363 321.8 372.7 321.5 381.4 324.8C389.3 327.9 394 332.3 396 340.5C399.5 342.3 400.8 345.1 403.1 346.5C405.8 351.8 407.3 354.5 407.3 360.6Z',
    0xFFAEB7CE
  ),
  (
    'M407.3 360.6C423 358.1 436.4 354.8 449.1 344.2C459 336 465.9 324.6 468.5 312C469.4 307.6 469.7 303.3 470.1 298.9C473.7 309.5 470.4 325.3 465.5 334.9C456.5 352.2 441.4 363.4 423.4 369.5C420.8 370.4 418.1 371.1 415.5 371.7C414.3 371.9 409.7 372.6 409.4 373.6C406.3 385.2 397.7 392.8 386.5 396.8C365.9 404.2 332 398.7 323.2 376.1C320.5 369.3 322.7 358.2 329.6 354.8C329.7 357.3 329.2 360 329.3 362.7C330.1 364 330 365 330.5 366.4C340.4 389.4 373.4 393 393.1 381.7C397.8 378.9 401.8 375.1 404.7 370.4C405.7 368.8 406.3 366.4 406.9 364.6C407 364.3 406.9 364.4 407.2 364.4L407.4 365.2C407.6 363.9 407.4 361.9 407.3 360.6Z',
    0xFFF3F2F4
  ),
  (
    'M329.3 362.7C330.1 364 330 365 330.5 366.4C340.4 389.4 373.4 393 393.1 381.7C397.8 378.9 401.8 375.1 404.7 370.4C405.7 368.8 406.3 366.4 406.9 364.6C407 364.3 406.9 364.4 407.2 364.4L407.4 365.2C407.1 367.4 406.7 369.9 405.9 372C393.8 402.6 329.2 398 329.3 362.7Z',
    0xFF54637D
  ),
  (
    'M341.9 339.4C344.6 332.1 347.1 328.9 354.4 325.6C363 321.8 372.7 321.5 381.4 324.8C389.3 327.9 394 332.3 396 340.5C396 346.9 395 351.3 390 355.7C383.5 361.4 376.3 362.7 368 362.8C362.8 362.7 360.4 362.1 355.5 360.4C351.8 358.7 350.1 357.6 347 354.8C342.3 348.7 342 347.1 341.9 339.4Z',
    0xFF26407B
  ),
  (
    'M367.9 328.1C373.1 327.9 378.9 329.2 383.2 332.4C388.3 336.2 390.5 342.9 385.9 348.2C382 352.8 376.7 354.1 371 354.8C364.9 355.1 358.8 353.9 354 350C347.7 345.1 348.4 336.9 354.7 332.4C358.8 329.3 362.9 328.4 367.9 328.1Z',
    0xFFD8DAE5
  ),
  (
    'M367.6 335.3C377.8 333.8 383.4 346.3 370.6 348.2C357.3 348.8 356.1 336.7 367.6 335.3Z',
    0xFFAEB7CE
  ),
  (
    'M355.5 360.4C360.4 362.1 362.8 362.7 368 362.8C368.4 363.5 368 373.3 368 375C362.6 375 359.3 374.3 354.5 371.7C354.8 371 355 363.1 355.5 360.4Z',
    0xFFD8DAE5
  ),
  (
    'M347 354.8C350.1 357.6 351.8 358.7 355.5 360.4C355 363.1 354.8 371 354.5 371.7C350.7 369.7 347.7 365.8 346.8 361.6C346.5 360 346.2 356.2 347 354.8Z',
    0xFFD8DAE5
  ),
  (
    'M336.2 127C340.2 127.5 345.8 125.2 349.8 124.6C364 122.2 377.5 126.1 387.9 136.1C390.9 138.9 394 141.4 396.9 144.8C397.7 146 398.5 147.2 399.7 147.9C402 148.4 409.3 163.2 411.1 165.7C411.8 166.8 412.7 169 413.6 170.2C413.5 170.6 413.4 171.4 413.3 171.7C413.3 174.3 414 175.9 415 178.4C418.7 188.2 424.8 199.4 424.9 210.1C425 213.5 420.9 217.6 418 219C418 217.9 418.3 216.6 418.4 215.5C419 206.3 414.9 197.4 411.2 189.2C409.4 185.3 409.1 181.6 407.6 177.9C406.6 175.2 403.7 171 402 168.4C395.9 158.8 389 148.2 380.4 140.6C369.2 130.6 352.9 128.8 339.8 136.1C338.1 137.1 336.8 138.6 335.2 140.2C330.5 145 319.4 146.9 318.2 138.1C317.8 134.5 321.4 132.4 323.7 130L324 129.8C324.4 129.8 326.4 130.2 327.3 130.3C330.5 130.4 332.1 128.6 334.9 127.3C335.7 126.9 335.6 126.8 336.2 127Z',
    0xFFF3F2F4
  ),
  (
    'M334.8 112.6C344.6 106.5 357.3 102.1 368.9 104.7C374.2 105.9 379.2 108.2 383.5 111.5C392.2 118 402.6 133.5 408.3 142.7C411.7 148.3 415.1 154.1 418.3 159.9C418.9 161 421 164.6 421.3 165.7C419 166.3 418.1 165.9 415.8 167.2C414.8 168.1 414.1 168.9 413.6 170.2C412.7 169 411.8 166.8 411.1 165.7C409.3 163.2 402 148.4 399.7 147.9C399.7 146.8 399.4 146.7 398.7 145.8C398.2 144.4 394.8 139.3 393.8 138C384.1 124.2 373.6 110.3 354.5 114.5C348.3 115.9 344.9 118.1 339.4 120.8L338.2 117.3C337.2 115.5 336.1 114.2 334.8 112.6Z',
    0xFFD8DAE5
  ),
  (
    'M338.2 117.3C342.1 114.5 349.1 111.5 353.7 110.4C381.3 103.5 396.4 136.1 408.7 154.9C410.2 157.2 414.3 166.1 415.8 167.2C414.8 168.1 414.1 168.9 413.6 170.2C412.7 169 411.8 166.8 411.1 165.7C409.3 163.2 402 148.4 399.7 147.9C399.7 146.8 399.4 146.7 398.7 145.8C398.2 144.4 394.8 139.3 393.8 138C384.1 124.2 373.6 110.3 354.5 114.5C348.3 115.9 344.9 118.1 339.4 120.8L338.2 117.3Z',
    0xFFAEB7CE
  ),
  (
    'M324 129.8C322.9 128.5 321.2 127.6 320.3 125.9C317.4 119.6 320.7 115.4 326.4 113C330.6 111.1 330.6 111.1 334.8 112.6C336.1 114.2 337.2 115.5 338.2 117.3L339.4 120.8C339.6 124.8 337.8 124.6 336.2 127C335.6 126.8 335.7 126.9 334.9 127.3C332.1 128.6 330.5 130.4 327.3 130.3C326.4 130.2 324.4 129.8 324 129.8Z',
    0xFF2E3E5B
  ),
];

class _CcArt extends StatelessWidget {
  const _CcArt({this.paths = _ccArtPaths, this.src = _CcArtPainter.ccSrc});

  /// (path, สี) บนกรอบ 512 · src = กรอบเนื้อภาพที่ครอปให้เต็มพื้นที่วาด
  final List<(String, int)> paths;
  final Rect src;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
        // เข้าฉากครั้งเดียว: จางเข้า + ขยายเล็กน้อย
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.scale(scale: 0.86 + 0.14 * t, child: child)),
          child: CustomPaint(
              size: Size.infinite, painter: _CcArtPainter(paths, src)),
        ),
      );
}

class _CcArtPainter extends CustomPainter {
  const _CcArtPainter(this.paths, this.src);
  final List<(String, int)> paths;
  final Rect src;
  static const ccSrc = Rect.fromLTRB(36.0, 96.0, 476.0, 404.0);
  // แปลง path ครั้งเดียวต่อชุดภาพ
  static final Map<List<(String, int)>, List<(Path, Paint)>> _cache = {};

  @override
  void paint(Canvas canvas, Size size) {
    final parts = _cache.putIfAbsent(
        paths,
        () => [
              for (final (d, c) in paths)
                (_SolarPainter._parse(d), Paint()..color = Color(c))
            ]);
    final k = math.min(size.width / src.width, size.height / src.height);
    canvas.translate(
        (size.width - src.width * k) / 2, (size.height - src.height * k) / 2);
    canvas.scale(k);
    canvas.translate(-src.left, -src.top);
    for (final (p, paint) in parts) {
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(_CcArtPainter o) => o.paths != paths || o.src != src;
}

/// ขอบการ์ดที่มุมล่างขวาเว้าเป็นขั้น (Figma การ์ดอาการสำคัญ 2026-11-17):
/// ด้านขวาจบสูงกว่าด้านซ้าย [stepH] · รอยต่อเว้าโค้งเข้า (inverse corner) · มุมอื่นโค้ง [r]
/// ขอบล่างภาพประกอบการ์ดอาการสำคัญจางหาย
Shader _ccArtFade(Rect r) => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
      stops: [0.5, 1.0],
    ).createShader(r);

class _NotchCardBorder extends ShapeBorder {
  const _NotchCardBorder(
      {this.w = stepW,
      this.tw = 0.0,
      this.th = 0.0,
      this.left = false,
      this.tl = r});

  /// รัศมีมุมซ้ายบน (0 = เหลี่ยม ต่อกับแท็บแฟ้มที่ชิดซ้าย)
  final double tl;

  /// รอยเว้าล่างอยู่มุมซ้ายแทนขวา (กลับด้านทั้งรูปทรง)
  final bool left;

  /// ความกว้างรอยเว้า (รวม gap) · ค่าปกติ = ปุ่มคัดลอก
  final double w;

  /// รอยเว้ามุมขวาบน (กว้าง, สูง) ข้างชื่อการ์ด · 0 = ไม่มี
  final double tw, th;

  /// ความกว้าง/สูงของขั้นที่หายไปมุมล่างขวา
  /// รอยเว้าโอบปุ่ม pill (สูง 40) ห่างเท่ากันรอบ [gap] (แบบรอยบากการ์ดคำสั่งแพทย์ _SoNotch):
  /// มุมในเว้าโค้งรัศมีเท่าปลายปุ่ม + gap = เส้นขอบขนานกับปลายปุ่มพอดี
  static const gap = 8.0, pillH = 40.0;
  static const stepW = 128.0 + gap, stepH = pillH + gap;
  static const r = 16.0, ir = pillH / 2 + gap, rs = 14.0;

  Path _path(Rect b) {
    if (!left) return _pathR(b);
    final m = Matrix4.identity()
      ..translate(b.left + b.right)
      ..scale(-1.0, 1.0);
    return _pathR(b).transform(m.storage);
  }

  Path _pathR(Rect b) {
    final l = b.left, t = b.top, rt = b.right, bt = b.bottom;
    final sy = bt - stepH, sx = rt - w;
    // วาดแบบรอยเว้าขวาแล้วกลับด้านเมื่อ left: มุมซ้ายบนจริง = มุมขวาบนของรูปนี้
    final rl = left ? r : tl, rr = left ? tl : r;
    final p = Path()..moveTo(l + rl, t);
    if (tw > 0.0 && th > 0.0) {
      // มุมขวาบนเว้าลง: ขอบบนจบที่ชื่อการ์ด → ลงตามรอยเว้า (มุมในโค้งเข้า) → ขอบขวา
      final tx = rt - tw, ty = t + th;
      const ti = 16.0;
      p
        ..lineTo(tx - rs, t)
        ..arcToPoint(Offset(tx, t + rs), radius: const Radius.circular(rs))
        ..lineTo(tx, ty - ti)
        ..arcToPoint(Offset(tx + ti, ty),
            radius: const Radius.circular(ti), clockwise: false)
        ..lineTo(rt - rs, ty)
        ..arcToPoint(Offset(rt, ty + rs), radius: const Radius.circular(rs));
    } else {
      p
        ..lineTo(rt - rr, t)
        ..arcToPoint(Offset(rt, t + rr), radius: Radius.circular(rr));
    }
    return p
      ..lineTo(rt, sy - rs)
      ..arcToPoint(Offset(rt - rs, sy), radius: const Radius.circular(rs))
      ..lineTo(sx + ir, sy)
      ..arcToPoint(Offset(sx, sy + ir),
          radius: const Radius.circular(ir), clockwise: false)
      ..lineTo(sx, bt - rs)
      ..arcToPoint(Offset(sx - rs, bt), radius: const Radius.circular(rs))
      ..lineTo(l + r, bt)
      ..arcToPoint(Offset(l, bt - r), radius: const Radius.circular(r))
      ..lineTo(l, t + rl)
      ..arcToPoint(Offset(l + rl, t), radius: Radius.circular(rl))
      ..close();
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  // เส้นขอบอยู่ด้านในขอบรูปทรงทั้งเส้น (แบบ Border ของ BoxDecoration)
  // เดิมเส้นคร่อมขอบ ครึ่งนอกทับพื้นหลัง: การ์ดอยู่ตำแหน่งเศษพิกเซล (ตอนเลื่อนหน้า) ขอบล่างจางจนแทบหาย
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) =>
      canvas.drawPath(
          _path(rect.deflate(0.25)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.5
            ..color = const Color(0xFFDADCE0));

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object o) =>
      o is _NotchCardBorder &&
      o.w == w &&
      o.tw == tw &&
      o.th == th &&
      o.left == left &&
      o.tl == tl;

  @override
  int get hashCode => Object.hash(w, tw, th, left, tl);
}

/// ภาพประกอบ eGFR (Figma 1163:1354): หลอดเลือด + ใบผล eGFR รูปไต
const List<(String, int)> _egfrArtPaths = [
  (
    'M161.8 241.3C161.3 238.3 163.2 229.7 163.8 226.3C164.9 219.7 166.1 213.2 167.3 206.6L180.4 136L186.6 102.4C186.9 100.5 187.2 98.5 187.7 96.6C189 90.2 189 82.3 195.7 78.9C198 77.7 200.8 77.1 203.4 77.5C208.8 78.3 214.2 79.4 219.7 80.3L260.9 87.8L374.6 108.2L415 115.5C425.3 117.2 435.6 119 445.8 121C451.1 122 456.5 122.9 461.8 123.8C463.1 124.1 464.4 124.2 465.7 124.6C472.6 126.1 478.2 127.8 482.4 134.1C484.8 137.8 485.5 141.2 485 145.6C484.5 149.7 483.6 154 482.8 158.1L478.8 179.2L465.4 249.6L448 342.8L440 386.7C438.4 395 437 403.5 435.3 411.7C434.1 417.5 429.9 423 424.9 426.1C421.3 428.4 417.1 429.6 412.8 429.5C408.1 429.5 400.9 428.2 396 427.5L363.9 422.5L256.9 406L223.8 400.9C219.4 400.2 209.3 398.3 205.2 398C206.1 389.4 204.4 384.1 202 376.1C201 374.4 191 340.9 190.7 338.4C189.6 336.4 187.6 328.6 186.8 326.1C186.2 325.1 184.2 317.7 183.7 316C182.8 314 180.7 306.3 180.2 304.1C179.4 302.9 172.1 278 171.1 274.6C168.4 266 165 254.9 162.4 246C162.1 245.2 161.5 243.2 161.7 242.4C161.8 241.7 161.8 242.3 161.8 241.6C161.8 241.5 161.8 241.4 161.8 241.3Z',
    0xFFF3F5F6
  ),
  (
    'M465.7 124.6C472.6 126.1 478.2 127.8 482.4 134.1C484.8 137.8 485.5 141.2 485 145.6C484.5 149.7 483.6 154 482.8 158.1L478.8 179.2L465.4 249.6L448 342.8L440 386.7C438.4 395 437 403.5 435.3 411.7C434.1 417.5 429.9 423 424.9 426.1C421.3 428.4 417.1 429.6 412.8 429.5C408.1 429.5 400.9 428.2 396 427.5L363.9 422.5L256.9 406L223.8 400.9C219.4 400.2 209.3 398.3 205.2 398C206.1 389.4 204.4 384.1 202 376.1C204.9 376.8 208.7 377.5 211.6 378.1L230.3 382.2L287.7 394.8L377.6 414.7C386.6 416.7 395.5 419 404.4 421.1C409.7 422.3 414.2 422.5 417.6 417.5C418.9 415.5 419.6 413.1 420 410.7C422 399.9 423.9 389 425.8 378.1L439.7 301.9L460.8 188L466.4 157C467.5 151.2 469.4 142.9 470 137.3C470.1 136 470.1 134.6 469.8 133.3C469.5 131 467.6 125.9 465.7 124.6Z',
    0xFFCFD4DF
  ),
  (
    'M180.2 304.1C191.1 305.9 202.7 308.3 213.6 310.4L288.5 324.9L335.9 334L351.8 337.1C354.9 337.7 362.3 338.4 364.2 341.1C366.7 344.7 363.8 351.1 358.9 349.9C347 347.8 335.3 345.5 323.6 343.2L264.4 331.7L211.8 321.6C204 320.1 196.2 318.5 188.4 317C186.9 316.7 185.1 316.4 183.7 316C182.8 314 180.7 306.3 180.2 304.1Z',
    0xFFCFD4DF
  ),
  (
    'M186.8 326.1C209.2 330.2 232 334.9 254.3 339.3L279.1 344.1C281.9 344.7 294.7 346.3 296.4 348.8C299.2 353 296.1 359.2 290.4 357.8C285.1 356.9 280.2 355.8 275.1 354.8L242.7 348.5L207.4 341.7C202.4 340.7 195.5 339.5 190.7 338.4C189.6 336.4 187.6 328.6 186.8 326.1Z',
    0xFFCFD4DF
  ),
  (
    'M194.3 229.3C196.8 229.1 204.6 230.8 207.4 231.4L226.8 235L271.6 243.4C278.8 244.8 286.1 246.1 293.4 247.5C298.4 248.6 301 252.9 300.3 257.9C298.6 268 296.7 278.1 294.7 288.1C293.4 294.8 293.9 303.6 285.9 305.7C282.5 306.2 266.6 302.8 262.1 301.9L222.8 294.4L199.3 290C195.3 289.2 190.3 288.4 186.4 287.4C185.1 287.1 183.9 286.6 182.8 285.8C179.7 283.6 179 280.3 179.6 276.8C181.9 263.4 184.3 249.9 186.8 236.6C187.5 232.6 190.2 229.9 194.3 229.3Z',
    0xFFC6ECDD
  ),
  (
    'M201 244C203.7 243.9 211.8 245.6 214.8 246.2L237.2 250.4L262.9 255.2C267.6 256.1 272.3 256.9 277 257.9C280.7 258.7 282.7 261.3 281.5 265.1C280.8 267.2 279.6 268.2 277.7 269.2C275.8 269.3 267.6 267.7 265.4 267.3L235.3 261.6L212.4 257.4C208.6 256.6 204.8 256 201 255C197.5 254.1 196.3 250.9 197.5 247.6C198.2 245.7 199.2 244.8 201 244Z',
    0xFF5BBCA2
  ),
  (
    'M197.2 265C200.4 264.9 206.6 266.3 210 266.9L228.5 270.4L245.6 273.6C249.4 274.3 253.3 274.9 257.1 275.9C258.2 276.3 259.6 277.5 260 278.6C261.4 282.2 260.1 285.3 256.6 286.8C253 286.8 246.8 285.5 243.1 284.8L222.8 281L206.4 277.9C201.6 277 191.1 276.8 193.6 268.9C194.2 266.9 195.4 265.9 197.2 265Z',
    0xFF5BBCA2
  ),
  (
    'M357.7 218.8C357.7 219.6 358.8 224.1 359.1 225.1C363 240.8 352 259.2 334.3 253.2C320.4 248.5 315.8 232.8 316.3 219.5C316.9 202.2 325.6 186 338.1 174.3C344.8 168.2 353.1 162.7 362.5 163C372.5 163.4 377.9 171.4 377.3 180.9C376.8 188.7 373.3 196.1 367.6 201.5C365.4 203.6 363.2 205.2 361 207.2C358.4 209.2 356.5 215 357.2 218.1C357.3 218.3 357.6 218.7 357.7 218.8Z',
    0xFFE45F5D
  ),
  (
    'M397.5 213.6C397.4 212.1 394.7 207.7 393.8 205.8C385.4 188 399.8 160 420.6 175.4C430.2 182.5 435.1 199.4 436.4 210.8C438.1 226.3 434.5 242.3 424.8 254.7C417.3 264.3 402.9 269.8 392.6 261.5C383.9 254.4 386.5 239.1 392.4 231.1C393.5 229.7 395.6 226.8 396.2 225.3C397.8 223.5 400.2 215 397.5 213.6Z',
    0xFFE45F5D
  ),
  (
    'M202.1 172.8C204.9 172.7 210.6 174.1 213.5 174.7L237.6 179.2L278.1 186.8C285.2 188.1 292.4 189.4 299.4 190.8C301.1 191.2 301.9 191.8 303 192.9C304.5 196.8 303.8 200.8 299.4 202C295.6 201.9 285.3 199.7 281.2 198.9L246 192.4L217 186.9C212 186 206.7 185.1 201.7 183.8C199.6 183.3 198.8 182.3 197.8 180.4C197.6 176.5 198.1 174.3 202.1 172.8Z',
    0xFFCFD4DF
  ),
  (
    'M198.4 194.3C203.1 194.8 210.9 196.4 215.8 197.4L245.8 203C250.1 203.8 254.4 204.6 258.7 205.4C264 206.3 273.3 206.7 270.3 214.7C269.6 216.6 268.4 217.4 266.6 218.1C260.6 217.7 198.2 206.2 196.1 205C195 204.3 194.2 202.9 193.9 201.7C193.4 200 193.8 198.2 194.7 196.8C195.6 195.4 196.8 194.7 198.4 194.3Z',
    0xFFCFD4DF
  ),
  (
    'M291.9 134.4C301 136.5 319.2 136.2 312 152.6C310.9 155 308.2 156.5 305.6 157.1C307 161.4 308.3 165.7 309.7 169.9C308.1 169.8 303.4 169.4 302.4 168.4C301.2 164.6 300 160.7 299 156.9C297.3 156.5 295.9 156.3 294.1 156.1C293.6 159.7 292.8 163.3 292.1 166.8C290 166.4 287.7 166.1 285.5 165.6C286.5 162.3 287.3 157.2 288 153.7L291.9 134.4Z',
    0xFF1D2735
  ),
  (
    'M297.1 141.5C299.5 141.9 304.2 142.3 305.8 144.1C307.7 146.1 306.7 149.3 304.7 151C302 152 298.3 150.9 295.3 150.3C296 147.5 296.7 144.4 297.1 141.5Z',
    0xFFF3F5F6
  ),
  (
    'M361 207.2C377.8 212.3 373 229.2 370.5 242.2C369 250.4 367.4 258.6 365.8 266.8C365.5 268.8 364.8 273.6 362.1 273.3C360.5 273.1 359.5 273.1 358.4 271.8C357.2 268.6 362.7 247.3 363.3 242.2C364.2 234.7 369.4 220.9 357.7 218.8C357.6 218.7 357.3 218.3 357.2 218.1C356.5 215 358.4 209.2 361 207.2Z',
    0xFFCF4A49
  ),
  (
    'M396.2 225.3C395.2 225.3 394.1 225.2 393 225.3C390.3 225.7 388.2 227.4 386.8 229.7C383 235.7 379.5 258.5 378 266.7C377.7 268.8 377.4 273.1 375.9 274.7C375.6 275.2 375.1 275.3 374.6 275.4C373.2 275.5 371.5 275.1 370.4 274.3C369.1 272.2 371.3 264 371.8 261.3L375.2 243.4C377.7 230.6 380.3 212.3 397.5 213.6C400.2 215 397.8 223.5 396.2 225.3Z',
    0xFFCF4A49
  ),
  (
    'M244.7 126C252.5 125.3 258.3 128.6 260.5 136.3C258.4 136.8 256.6 137.4 254.3 137.9C253.5 135.8 252.8 134 250.6 133C245.9 130.8 241.3 132.9 239.2 137.5C235.3 146.6 241.1 156.1 251.5 151.5C251.8 150.3 252.1 148.7 252.3 147.4C250.2 146.9 248.2 146.6 246.1 146.3L246.6 143.2C246.7 142.2 246.7 142.1 247 141.2C248.2 140.8 257.7 142.7 259.8 143.1C259.1 146.9 258.3 150.8 257.5 154.6C255.3 156.4 252.9 157.7 250.1 158.3C246 159.3 241.7 158.6 238.1 156.4C228.9 150.6 229.5 136.2 237.2 129.4C239.5 127.4 241.8 126.7 244.7 126Z',
    0xFF1D2735
  ),
  (
    'M215.1 128.5C226 127.7 229.5 135 227.4 144.6C222.8 143.8 216 142.3 211.5 141.9C212.3 147.5 216.5 150 221.4 146.5L221.9 146.4C223.2 147.3 224.6 148.7 225.8 149.9C221.7 153.6 215.8 154.7 211.1 151.7C201.8 145.8 204.7 131.2 215.1 128.5Z',
    0xFF1D2735
  ),
  (
    'M216.6 133.5C221 133.7 221.8 135 222.6 139.1C221.6 139 220.6 138.8 219.7 138.7L212.3 137.4C213.7 135.2 214.1 134.3 216.6 133.5Z',
    0xFFF3F5F6
  ),
  (
    'M267.4 130L287.7 133.6L286.4 139.6C281.9 138.9 277.2 137.9 272.6 137.1C272.4 139.1 271.7 142.3 271.2 144.4C275.4 145.1 279.5 145.9 283.7 146.7L282.7 151.4L282.5 152.1C281.2 152.8 272 150.7 270.1 150.3C269.2 154.1 268.5 158.3 267.7 162.2L261.2 161.1C262.3 157.1 263.3 151.4 264.1 147.3C265.2 141.6 266.5 135.7 267.4 130Z',
    0xFF1D2735
  ),
  (
    'M42.8 155.3C42.2 153.6 42.3 152.2 43 150.5C46.7 142.2 65.7 134.2 74 130.9C85.9 126.1 119 115.7 130.9 121C132.7 121.8 133.8 122.9 134.5 124.7C139.9 140.9 145.8 157 150.2 173.4C151.8 179.5 143.9 183.1 143.5 185C146.2 192.1 159.9 239.8 161.4 241.5L161.8 241.3C161.8 241.4 161.8 241.5 161.8 241.6C161.8 242.3 161.8 241.7 161.7 242.4C161.5 243.2 162.1 245.2 162.4 246C165 254.9 168.4 266 171.1 274.6C172.1 278 179.4 302.9 180.2 304.1C180.7 306.3 182.8 314 183.7 316C184.2 317.7 186.2 325.1 186.8 326.1C187.6 328.6 189.6 336.4 190.7 338.4C191 340.9 201 374.4 202 376.1C204.4 384.1 206.1 389.4 205.2 398C204 406.6 202.2 409.9 197.4 416.9C200.2 418.2 204.1 420.5 205.3 423.5C205.7 424.8 205.7 426.2 205.1 427.4C203.6 430.5 198.3 432.6 195.1 433.5C180.6 437.5 162 436.4 147.6 432.4C141.4 430.7 135.2 427.3 129.6 424.5L113.3 416.3L75.6 397.1C68.1 393.3 60.7 389.6 53.2 385.9C50.4 384.6 47.2 381.7 49.4 378.6C52.9 373.6 61.2 371 66.9 369.5C79.5 366.4 93.8 365.4 106.6 368.2C109.8 368.9 116.4 372.5 119.2 374.2C119.6 373.2 115.7 361.6 115.1 359.6L105.9 329.6L84.1 257.4C80.8 246.9 77.5 236.3 74.4 225.7C73.3 222.2 70 211.9 69.6 208.5C65.5 208.1 59.5 207.6 57.7 203.3C55.7 198.3 54.2 192.8 52.6 187.6C49.2 176.8 46 166.1 42.8 155.3Z',
    0xFFD2E2FC
  ),
  (
    'M85.6 237.5C91.4 225.6 134.3 219 146.5 223.9C148.1 225.3 148.3 225.9 148.9 227.9C150.6 232.5 152 237.7 153.4 242.4L159.6 262.6L179 326.1L191.8 368.1C193.3 373 197 384.1 197.6 388.6C198.4 394.4 197.5 400.3 194.9 405.6C189.4 417.3 174.7 425 162.1 423.2C161.5 421.4 158.4 418.9 157.2 417.2C155.9 415.4 154.1 413.3 153.1 411.3C149.4 403.7 147.2 395.3 144.7 387.3C142.6 380.6 140.2 373.6 138.8 366.8C134.5 367.7 129.1 369.8 125.2 366.9C122.7 364.6 121.7 358.9 120.7 355.6L114.8 336.5L100.8 291.3C98.8 284.5 96.6 277.7 94.8 270.8C94.5 269.5 94.2 268.4 94.6 267.1C94.2 266.4 92.7 260.8 92.3 259.6L86.6 240.7C86.2 239.7 85.9 238.6 85.6 237.5Z',
    0xFFA82C32
  ),
  (
    'M94.6 267.1C96.8 262.2 101 262.1 105.7 261.2C109.1 260.5 112.5 259.7 115.8 258.8C120.4 257.5 124.9 256.1 129.4 254.6C132.3 253.7 135.2 252.6 138.1 251.8C143.2 250.5 145.1 253.8 146.4 258C147.9 262.8 149.2 267.6 150.7 272.3L164.6 317.3L170.8 337.8C172 341.6 173.1 345.3 174.1 349.1C176.2 357 167.6 358.5 161.8 360.3C154.9 362.6 148 364.5 141 366.3C140.2 366.4 139.5 366.6 138.8 366.8C134.5 367.7 129.1 369.8 125.2 366.9C122.7 364.6 121.7 358.9 120.7 355.6L114.8 336.5L100.8 291.3C98.8 284.5 96.6 277.7 94.8 270.8C94.5 269.5 94.2 268.4 94.6 267.1Z',
    0xFFF3F5F6
  ),
  (
    'M135.9 315.9C139.5 316.3 150.1 327.1 152 330.6C155.6 337.1 154.3 343.7 147.5 347.4C140.1 351 132.1 346.7 130.9 338.5C130.4 335.1 131.2 330.6 132.1 327.4C132.9 324.1 134 318.5 135.9 315.9Z',
    0xFFE45F5D
  ),
  (
    'M137.6 269.5C141.1 269.3 142 271.7 143 274.5C142.4 276.2 141.9 277.5 140.2 278.3C137.3 279.6 134.1 280.5 131 281.4C125.1 283.2 119.2 284.9 113.3 286.5C110.8 286.6 108.7 285.9 107.9 283.3C107.6 282.2 107.7 280.9 108.3 279.9C109.6 277.5 113.2 276.8 115.6 276.1C123 274.1 130.3 271.7 137.6 269.5Z',
    0xFFCFD4DF
  ),
  (
    'M142.2 287.3C142.8 287.3 143.2 287.3 143.7 287.6C144.5 288 145.3 288.9 145.5 289.7C145.8 290.6 145.5 291.5 145 292.2C143.5 294.5 121.2 300.2 117.3 300.9C115.7 301.1 114.4 300.8 113.9 299.2C112.6 295.2 118.7 294.2 121.1 293.6C128.2 291.8 135.2 289.2 142.2 287.3Z',
    0xFFCFD4DF
  ),
  (
    'M85.6 237.5C91.4 225.6 134.3 219 146.5 223.9C148.1 225.3 148.3 225.9 148.9 227.9C148.8 228 148.7 228.1 148.5 228.1C146.5 229.1 144.7 232 142.2 233.2C128.8 239.8 103.7 245.5 89.2 241.2C88.4 241 87.5 240.5 86.6 240.7C86.2 239.7 85.9 238.6 85.6 237.5Z',
    0xFFCF4A49
  ),
  (
    'M42.8 155.3C42.2 153.6 42.3 152.2 43 150.5C46.7 142.2 65.7 134.2 74 130.9C85.9 126.1 119 115.7 130.9 121C132.7 121.8 133.8 122.9 134.5 124.7C139.9 140.9 145.8 157 150.2 173.4C151.8 179.5 143.9 183.1 143.5 185C143 185 137.3 188.6 136.7 189.1C124.3 195.8 114.3 199.7 100.7 203.7C92.2 205.8 85.6 207.3 76.7 208.2L69.6 208.5C65.5 208.1 59.5 207.6 57.7 203.3C55.7 198.3 54.2 192.8 52.6 187.6C49.2 176.8 46 166.1 42.8 155.3Z',
    0xFF2266D6
  ),
  (
    'M42.8 155.3C55.5 159.4 70.1 155.9 82.7 152.6C83.3 155.5 85.7 160.7 85.9 162.8C87.6 169 89.7 175.3 91.6 181.5C93 186 94.4 192.6 97.6 196C97.9 197.5 99.9 202.4 100.7 203.7C92.2 205.8 85.6 207.3 76.7 208.2L69.6 208.5C65.5 208.1 59.5 207.6 57.7 203.3C55.7 198.3 54.2 192.8 52.6 187.6C49.2 176.8 46 166.1 42.8 155.3Z',
    0xFF2E78EB
  ),
  (
    'M72.7 162.5C76.6 162.4 77 165.1 78 168.3C80 174.8 82.1 181.3 84.1 187.9C85 190.6 86.7 194.9 85.9 197.8C85.6 198.8 84.3 199.2 83.4 199.6C82.9 199.5 82.3 199.4 81.9 199.4C81.1 199.3 79.9 198.1 79.6 197.4C77.2 191.5 75.5 184.8 73.5 178.7C72.4 174.9 71 171.1 70 167.2C69.3 164.7 70.7 163.5 72.7 162.5Z',
    0xFF2266D6
  ),
  (
    'M57.5 164.5C60.3 164.6 60.9 166.3 61.7 168.8C64.7 178.5 67.9 188.2 70.5 198C71.1 199.9 69.1 200.8 67.6 201.3C65.4 201.1 64.4 200 63.8 198C62 192.5 60.3 187.1 58.7 181.6C57.4 177.2 55.6 172.9 54.9 168.4C54.5 166.3 55.6 165.1 57.5 164.5Z',
    0xFF2266D6
  ),
  (
    'M42.8 155.3C42.2 153.6 42.3 152.2 43 150.5C46.7 142.2 65.7 134.2 74 130.9C85.9 126.1 119 115.7 130.9 121C132.7 121.8 133.8 122.9 134.5 124.7C132.5 128.3 129.8 131.3 126.4 133.7C113.3 142.7 97.7 147.9 82.7 152.6C70.1 155.9 55.5 159.4 42.8 155.3Z',
    0xFF5896F8
  ),
  (
    'M85.9 162.8C85.9 161.6 86.4 160.5 87.3 159.7C87.9 159.1 89.5 158.6 90.4 158.7C91.2 158.8 91.8 159.1 92.3 159.8C93.9 161.7 102.2 188.8 102.7 192.1C101.8 195.2 100.9 195.7 97.6 196C94.4 192.6 93 186 91.6 181.5C89.7 175.3 87.6 169 85.9 162.8Z',
    0xFF1652B6
  ),
  (
    'M104.4 153.3C104.9 153.2 105.4 153.2 106 153.2C107 153.2 107.7 153.5 108.4 154.3C109.5 155.4 119.1 185.4 118.9 186.6C118.7 188.2 117.7 189.3 116.5 190.1C115.9 190.2 115.4 190.3 114.9 190.3C113.9 190.2 113.1 189.8 112.4 189C111.1 187.4 101.8 158.2 102.1 156.1C102.3 154.8 103.4 154 104.4 153.3Z',
    0xFF1652B6
  ),
  (
    'M120.3 146.2C123.6 146.4 124.2 148.4 125.1 151.3C127.8 160.1 130.8 168.8 133.4 177.6C134.2 180.4 133.6 181.7 131.1 183.1C126.6 182.9 126.6 180 125.3 176.1C122.8 168 120 159.9 117.5 151.8C116.7 149.1 117.7 147.3 120.3 146.2Z',
    0xFF1652B6
  ),
  (
    'M197.4 416.9C200.2 418.2 204.1 420.5 205.3 423.5C205.7 424.8 205.7 426.2 205.1 427.4C203.6 430.5 198.3 432.6 195.1 433.5C180.6 437.5 162 436.4 147.6 432.4C141.4 430.7 135.2 427.3 129.6 424.5L113.3 416.3L75.6 397.1C68.1 393.3 60.7 389.6 53.2 385.9C50.4 384.6 47.2 381.7 49.4 378.6C52.9 373.6 61.2 371 66.9 369.5C79.5 366.4 93.8 365.4 106.6 368.2C109.8 368.9 116.4 372.5 119.2 374.2C120.1 374.9 121.4 379.8 121.8 381.1C123.4 386.4 125 391.7 126.6 397C128.2 402.1 129.6 407.3 132.1 412C139.2 425.5 154 433.2 169.2 431.4C177.7 430.4 185.9 427.2 192.5 421.6C194.2 420.2 196 418 197.4 416.9Z',
    0xFFF3F5F6
  ),
  (
    'M100.7 203.7C114.3 199.7 124.3 195.8 136.7 189.1C137.6 192.8 139 196.5 140.1 200.1C142 206.2 143.8 212.2 145.8 218.2C146.3 219.8 147.3 222.3 146.5 223.9C134.3 219 91.4 225.6 85.6 237.5C85.1 236.9 77.7 211.4 76.7 208.2C85.6 207.3 92.2 205.8 100.7 203.7Z',
    0xFFF3F5F6
  ),
  (
    'M125.2 366.9C129.1 369.8 134.5 367.7 138.8 366.8C140.2 373.6 142.6 380.6 144.7 387.3C147.2 395.3 149.4 403.7 153.1 411.3C154.1 413.3 155.9 415.4 157.2 417.2C158.4 418.9 161.5 421.4 162.1 423.2C157.4 423.3 150.9 420.5 147.1 417.8C143.6 415.3 140.6 412.1 138.5 408.3C135.3 402.6 132.3 390 130.1 383.3C128.9 379.8 125.8 370 125.2 366.9Z',
    0xFFCF4A49
  ),
];

/// ภาพประกอบการ์ด HPI (Figma 1145:1219): ใบ "HPI History of Present Illness" + แว่นขยาย
const List<(String, int)> _hpiArtPaths = [
  (
    'M29.9 190.1C29.7 188.2 30.4 187.3 32.2 186.4C34.1 185.5 36.1 184.7 38 183.8L50.5 178L91.7 158.9L214.8 102C227.2 96.2 239.6 90.5 252 84.9C255.1 83.5 265.2 78.7 267.9 78.2C270.6 79.8 282.8 94.2 285.7 97.5L320.5 136.2L413 239.2L452.1 282.6C455.1 286 469.9 301.6 471.4 304.9C471.6 306.6 472.3 310.5 471.3 311.8C470.2 313.2 468.5 313.7 467.4 314.8C458.9 326.3 457.2 325.7 444.5 331.3C454.6 340.1 465.3 348.5 475.6 357.1C479.6 360.5 484 363.9 487.9 367.4C490.3 370.4 490.5 374 490.2 377.7C489.7 382.7 486.6 386 483.1 389.3C483 389.4 482.9 390 482.9 390.2C481.4 397.1 473.5 402 467 403.1C462.3 403.9 459.1 402.7 455.5 399.8C451.5 396.7 447.6 393.4 443.6 390.2L412 364.5C407 360.5 399.9 354.4 394.8 350.8L394.6 350.6L256.8 410.3C240.2 417.6 222 425.2 205.6 432.9C199.9 426.7 193 417.7 187.4 411L152.6 369.2C108.1 315.2 63.3 261.6 18 208.3C20.4 206.1 27.8 202.4 31 200.5C30.1 197.6 30.1 193.3 29.9 190.1Z',
    0xFFF9F9F9
  ),
  (
    'M29.9 190.1C31.8 191.3 39.4 200.9 41.4 203.3L60.2 225.8L183.8 373.7L205.2 399.4C208.7 403.5 213.2 408.6 216.3 412.9C220.7 410.5 228.3 407.5 233.2 405.5L263.3 392.4L358 351.6C357 351.1 350 351.8 348 351.7C342 351.5 336.1 350.8 330.2 349.6C317 346.6 300.2 338.9 292.7 327.1C288.9 329.2 282.4 331.9 278.2 333.7L253 344.8L229.9 354.9C224.8 357.2 219.7 359.6 214.5 361.8C212.3 362.8 209.4 363.8 208 361.2C207.4 360.1 207.2 359.9 207.5 358.7C209 356.8 219.9 352.5 222.8 351.2L251.2 338.6L275.2 328.1C278.4 326.7 286.2 323 289.2 322.2C288.4 320.8 287.7 319.3 287 317.8C283.2 308.4 283.3 297.8 287.3 288.5C289.1 284.3 295 274.1 299.4 272.4C298.8 275.9 298.2 280.8 298.5 284.4C298.5 289 298.3 294 298.7 298.5C299.5 307 304.6 316.1 310.7 322C333.2 343.9 371.6 346.3 399.4 333.6C402.3 332.2 404.8 330.5 407.6 329C408.9 330.2 410.5 331.8 411.9 332.7C412.7 331.2 413.1 330 414.1 328.3C417.2 323.8 417.3 324.7 421.1 321.8L421.3 321.7C425.6 319.9 428.7 319.5 432.9 321.8C434.9 323.5 436.7 325 438.7 326.6C440.3 328 442.8 330.4 444.5 331.3C454.6 340.1 465.3 348.5 475.6 357.1C479.6 360.5 484 363.9 487.9 367.4C490.3 370.4 490.5 374 490.2 377.7C489.7 382.7 486.6 386 483.1 389.3C483 389.4 482.9 390 482.9 390.2C481.4 397.1 473.5 402 467 403.1C462.3 403.9 459.1 402.7 455.5 399.8C451.5 396.7 447.6 393.4 443.6 390.2L412 364.5C407 360.5 399.9 354.4 394.8 350.8L394.6 350.6L256.8 410.3C240.2 417.6 222 425.2 205.6 432.9C199.9 426.7 193 417.7 187.4 411L152.6 369.2C108.1 315.2 63.3 261.6 18 208.3C20.4 206.1 27.8 202.4 31 200.5C30.1 197.6 30.1 193.3 29.9 190.1Z',
    0xFFDADFE7
  ),
  (
    'M421.3 321.7C425.6 319.9 428.7 319.5 432.9 321.8C434.9 323.5 436.7 325 438.7 326.6C440.3 328 442.8 330.4 444.5 331.3C454.6 340.1 465.3 348.5 475.6 357.1C479.6 360.5 484 363.9 487.9 367.4C490.3 370.4 490.5 374 490.2 377.7C489.7 382.7 486.6 386 483.1 389.3C483 389.4 482.9 390 482.9 390.2C482.8 389.7 482.9 389.9 482.5 389.5C477.9 391.8 473.3 392.3 468.9 388.9C464.8 385.7 460.7 382.3 456.7 379L436.1 362C429.4 356.4 419.3 348.6 412.9 342.4C410.9 340.5 411.4 335.6 411.9 332.7C412.7 331.2 413.1 330 414.1 328.3C417.2 323.8 417.3 324.7 421.1 321.8L421.3 321.7Z',
    0xFF4E535E
  ),
  (
    'M414.1 328.3C414.6 329.7 414.7 330.9 414.8 332.4C418.6 336.2 423.9 340.3 428.1 343.8L445.7 358.4L459.9 370.1C462.7 372.4 469.1 378.6 472.6 378.5C476.7 378.5 482.2 375.9 485 372.8C487.2 370.6 486.8 369.2 487.9 367.4C490.3 370.4 490.5 374 490.2 377.7C489.7 382.7 486.6 386 483.1 389.3C483 389.4 482.9 390 482.9 390.2C482.8 389.7 482.9 389.9 482.5 389.5C477.9 391.8 473.3 392.3 468.9 388.9C464.8 385.7 460.7 382.3 456.7 379L436.1 362C429.4 356.4 419.3 348.6 412.9 342.4C410.9 340.5 411.4 335.6 411.9 332.7C412.7 331.2 413.1 330 414.1 328.3Z',
    0xFF373B45
  ),
  (
    'M29.9 190.1C31.8 191.3 39.4 200.9 41.4 203.3L60.2 225.8L183.8 373.7L205.2 399.4C208.7 403.5 213.2 408.6 216.3 412.9C220.7 410.5 228.3 407.5 233.2 405.5L263.3 392.4L358 351.6C362.6 350.3 372.4 344.5 377.2 343.6C369.3 346.9 361 350.8 353.1 354.2L278.3 386.4L235.8 404.8C229.7 407.4 223.2 410 217.2 412.8C216.9 413.4 216.5 418.5 216.4 419.5L216.7 419.7C218.4 419.3 228.1 414.9 230.7 413.8L275.9 394.1L351.9 361.2L377.1 350.3C378.6 349.6 391.1 344.2 391.7 344.4C390.7 345 388.7 345.7 387.4 346.2C383.2 348.1 379 349.9 374.8 351.6L344 365L262.6 400.3C247.4 406.9 231.4 413.6 216.5 420.4C215.4 419.1 214 417.8 212.9 416.5C210.6 413.7 208.2 410.9 205.9 408.1L179.6 376.7C147.6 338.2 115.4 299.8 82.9 261.5L47.9 220.4C42.7 214.3 35.8 206.7 31 200.5C30.1 197.6 30.1 193.3 29.9 190.1Z',
    0xFFC6C8CF
  ),
  (
    'M307.9 255.4C311.2 251.9 313.8 249.3 317.7 246.4C330.6 237 346.9 232.7 362.6 232.4C381.7 232.1 401.9 237.4 416 250.9C426.8 261.3 429.8 273.2 429 287.8C429.1 302.1 427.7 308 418.6 319.5C419.7 320.3 420.4 320.7 421.3 321.7L421.1 321.8C417.3 324.7 417.2 323.8 414.1 328.3C413.1 330 412.7 331.2 411.9 332.7C410.5 331.8 408.9 330.2 407.6 329C404.8 330.5 402.3 332.2 399.4 333.6C371.6 346.3 333.2 343.9 310.7 322C304.6 316.1 299.5 307 298.7 298.5C298.3 294 298.5 289 298.5 284.4C298.2 280.8 298.8 275.9 299.4 272.4C300.2 269.6 301.1 267.4 302.2 264.8C303.8 261.5 305.9 258.4 307.9 255.4Z',
    0xFF428AFE
  ),
  (
    'M298.5 284.4C299.4 287.4 300 290.9 301.2 293.7C320.5 339.3 403.4 338.7 425.1 295.8C426.4 293.2 427.2 290.6 428.4 288C428.6 287.9 428.8 287.9 429 287.8C429.1 302.1 427.7 308 418.6 319.5C419.7 320.3 420.4 320.7 421.3 321.7L421.1 321.8C417.3 324.7 417.2 323.8 414.1 328.3C413.1 330 412.7 331.2 411.9 332.7C410.5 331.8 408.9 330.2 407.6 329C404.8 330.5 402.3 332.2 399.4 333.6C371.6 346.3 333.2 343.9 310.7 322C304.6 316.1 299.5 307 298.7 298.5C298.3 294 298.5 289 298.5 284.4Z',
    0xFF2261C6
  ),
  (
    'M310.2 284C308.2 279.7 311.1 270.2 313.3 266.2C332.1 231.3 403.4 232 416.7 271.5C417.5 273.9 418.6 281.5 417.4 283.7C417.7 288.8 412.5 297.8 409.2 301.4C388.1 324.3 345.4 325.5 321.9 305.5C317.2 301.5 308.9 290.5 310.2 284Z',
    0xFFDADFE7
  ),
  (
    'M310.2 284C308.2 279.7 311.1 270.2 313.3 266.2C332.1 231.3 403.4 232 416.7 271.5C417.5 273.9 418.6 281.5 417.4 283.7C406.6 239 321.4 239.4 310.2 284Z',
    0xFF2361C5
  ),
  (
    'M302.2 264.8C300.3 264.9 286 271.5 283.4 272.6L216.7 302.1C210.3 304.9 203.3 308.4 196.6 310.6C194.4 311.4 192.5 309.5 192.3 307.2C192.8 305.9 194.7 304.9 195.9 304.4C204.1 300.6 212.5 297.1 220.7 293.4L284.4 265.2C287.8 263.7 305.7 255.5 307.9 255.4C305.9 258.4 303.8 261.5 302.2 264.8Z',
    0xFFDADFE7
  ),
  (
    'M432.9 321.8C433.6 321.3 439.9 318.8 441 318.3L459.6 310.4C463 308.9 468.4 306.8 471.4 304.9C471.6 306.6 472.3 310.5 471.3 311.8C470.2 313.2 468.5 313.7 467.4 314.8C458.9 326.3 457.2 325.7 444.5 331.3C442.8 330.4 440.3 328 438.7 326.6C436.7 325 434.9 323.5 432.9 321.8Z',
    0xFFC6C8CF
  ),
  (
    'M438.7 326.6C441.5 325.1 465.6 314.5 467.4 314.8C458.9 326.3 457.2 325.7 444.5 331.3C442.8 330.4 440.3 328 438.7 326.6Z',
    0xFFDADFE7
  ),
  (
    'M250.1 144.2C239.2 143.4 226.3 135.4 230.1 122.6C231.6 117.5 235.6 114.7 240.1 112.2C252.4 105.6 276.5 109.9 277.8 126.5C277.9 128.3 277.4 130.3 276.7 132C274.6 138.6 265.8 143.2 259.4 144.1C257.1 144.4 252.4 144.9 250.1 144.2Z',
    0xFFDADFE7
  ),
  (
    'M250.1 144.2C249.9 143.2 249 141.2 248.9 140.4C248.5 133.7 258.1 129.5 263.3 128.6C269.1 127.7 272.4 128.9 276.7 132C274.6 138.6 265.8 143.2 259.4 144.1C257.1 144.4 252.4 144.9 250.1 144.2Z',
    0xFF428AFE
  ),
  (
    'M247.5 117.3C250.2 117.1 252.3 116.9 254.9 118.1C257.5 119.4 260.1 122.5 258.5 125.5C257.5 127.5 255.3 128.5 253.3 129.2C251.2 129.8 249 129.7 246.9 129C240.3 126.4 240.5 119.9 247.5 117.3Z',
    0xFF428AFE
  ),
  (
    'M325.9 196.3C328.1 196.1 331.3 196.8 330.8 200.1C330.7 200.8 329.4 201.9 328.7 202.1C325.6 203.3 322.6 204.6 319.6 206L289.3 219.3L227.9 246.5L189 263.8C182.7 266.5 174.1 270.8 168 273C166.3 273.4 164.4 272.9 163.5 271.4C161.4 268 168.7 266 171 264.9L184.9 258.7L230.5 238.5L302.9 206.4C310.4 203.2 318.3 199.3 325.9 196.3Z',
    0xFFDADFE7
  ),
  (
    'M341.4 216C344.3 215.7 346.9 217 345.9 220C345.4 221.5 337 224.6 335.3 225.3L313.3 235L253.1 261.4L207.1 281.7L192.3 288.3C189.3 289.6 186.1 291.2 183 292.2C182.5 292.3 181.9 292.4 181.3 292.3C180.3 292 179 291.4 178.5 290.4C177.7 288.6 179.6 287 181 286.3C189.9 282.4 198.8 278.5 207.6 274.6L265.4 249.2L317.5 226.2C325.2 222.9 333.6 218.9 341.4 216Z',
    0xFFDADFE7
  ),
  (
    'M235.2 196C240.2 195.7 244.9 200.5 239 203.5C234 205.9 228.8 208.1 223.7 210.4L195.5 223.2L164.9 237C159.6 239.4 152.3 242.9 147 244.9C146 245.1 144.6 245.3 143.6 244.9C139.2 243.1 139.3 239.4 143.5 237.4C149.6 234.5 155.6 231.9 161.6 229.1L194.9 214C203.9 209.8 213 205.8 222.1 201.8C226.1 199.9 231.1 197.4 235.2 196Z',
    0xFFDADFE7
  ),
  (
    'M280.3 193.8C281.8 193.9 283.6 194.4 284.2 195.9C285.7 199.2 278 201.4 275.7 202.4L261.9 208.5L217.8 228.2L177.8 246.1C171.3 249 161.5 253.7 155 256C150.4 256.4 149.1 252.1 152.3 250.6C181.4 237.5 210.6 224.6 239.7 211.5L264.9 200.2C268.3 198.7 277.2 194.5 280.3 193.8Z',
    0xFFDADFE7
  ),
  (
    'M117.6 175.6C119.7 175.4 121.6 175.4 123.6 176.1C127.4 177.3 132.4 181.5 130.5 185.9C128.7 190 123.5 191.9 119.7 193.4C121.8 195.8 123.7 198.5 126 200.9C124.7 201.7 122.6 202.6 121.2 203.3L120.3 203.6C119.6 203.4 104.5 184.8 102.5 182.3C106.7 180 113.1 177 117.6 175.6Z',
    0xFF373B45
  ),
  (
    'M118.1 180.5C120.4 180.4 124.9 181.9 123.9 185C123.2 187.1 119.2 188.6 117.3 189.5L117 189.6C116 189.4 112.6 184.7 111.4 183.4C113.8 182.4 115.6 181.4 118.1 180.5Z',
    0xFFF9F9F9
  ),
  (
    'M275.5 345.3C277.3 345.2 278.7 346 279.7 347.6C280.7 349.2 279 350.3 277.7 350.9C274.9 352.3 272.1 353.5 269.2 354.7L252.9 361.9C243.3 366.2 231.8 371.7 222.3 375.4C220.7 375.7 219 375.4 218.2 373.9C217.8 373.1 217.5 372.2 217.8 371.3C218.1 370.7 218.8 370.4 219.4 370.1C223.2 368.1 227.1 366.5 230.9 364.8L247.3 357.5C255.3 354 267.6 348 275.5 345.3Z',
    0xFFDADFE7
  ),
  (
    'M96.5 185L97 185C97.8 185.7 98.5 186.7 99.2 187.6C104.3 193.9 109.6 200 114.5 206.4C112.6 207.3 110.6 208.1 108.7 209L101.3 200.1C97.4 201.8 93.6 203.6 89.7 205.5C92.3 208.2 94.7 211.4 97 214.4C95.3 215.1 93.5 215.9 91.8 216.7L91.5 216.8C90.4 216.4 75.5 198.1 73.7 195.8C75.8 194.6 77.3 193.9 79.5 193C81.4 195.8 84.4 198.6 86.3 201.5C89.7 200.2 94.8 197.5 98.1 195.8C96.3 194.2 92.7 189.5 91.1 187.5L96.5 185Z',
    0xFF373B45
  ),
  (
    'M255.8 293.8C258.3 293.8 260.6 295.7 259.6 298.3C258.8 299 257.5 299.7 256.5 300.1C243.5 305.9 230.5 311.5 217.6 317.3C213.8 318.9 209.7 321 205.8 322C202.3 322.7 200.9 319.3 202 317.8C203.2 316.1 212.7 312.4 214.6 311.5L233 303.4L246.2 297.6C248.7 296.4 253.2 294.4 255.8 293.8Z',
    0xFFDADFE7
  ),
  (
    'M292 140C294.8 139.8 297.2 141.5 296.4 143.4C295.8 145 283.7 149.9 282.1 150.6C273.3 154.6 264.6 158.6 255.8 162.5C253.8 162.7 252.9 162.5 251.7 160.6C251.2 160 251.3 159.5 251.5 158.8C252.1 158.1 252.9 157.6 253.7 157.2C263.4 152.6 273.2 148.3 282.9 143.9C285.9 142.6 288.9 141.1 292 140Z',
    0xFFDADFE7
  ),
  (
    'M132.6 168.2C133.7 168.1 136.8 172.4 137.7 173.4C142.1 178.7 146.5 184.1 150.9 189.4C149.3 190 147.2 191.1 145.6 191.8C144.3 191.6 140.2 186.2 139.2 185L127.3 170.7L132.6 168.2Z',
    0xFF373B45
  ),
  (
    'M287.9 154.5C289.8 154.4 292.2 155.3 291.7 157.5C290.2 159 266.4 169.4 262.8 170.8C260.8 171.5 259.1 170.4 259 168.2C259.8 166.5 284.4 156.1 287.9 154.5Z',
    0xFFDADFE7
  ),
  (
    'M127.4 244.1C138 244.7 139 255.2 128.6 256.7C118.1 256.7 116.6 245.7 127.4 244.1Z',
    0xFF428AFE
  ),
  (
    'M148.6 271.8C157.9 271.3 161.4 281.1 151.4 283.7C147.8 284.3 143.1 283 142.2 278.9C141.9 277.6 142.1 276.2 142.8 275.1C144.2 273 146.3 272.2 148.6 271.8Z',
    0xFF32AB4D
  ),
  (
    'M164.6 291.3C167.7 291 171.9 292.7 172.8 296C173.1 297.4 172.9 298.8 172.2 299.9C170.9 302.1 168.9 302.7 166.7 303.3C163.3 303.3 159 302.4 158.1 298.6C157.7 297.3 157.9 295.9 158.6 294.7C159.9 292.5 162.2 291.9 164.6 291.3Z',
    0xFFFEC235
  ),
  (
    'M178.8 310.6C182 310.4 185.7 311.6 187 314.8C187.5 316 187.5 317.4 186.9 318.6C185.7 321 183.4 321.7 181 322.4C177.9 322.7 174 321.4 172.8 318.2C172.4 316.9 172.5 315.5 173.2 314.3C174.4 312 176.6 311.2 178.8 310.6Z',
    0xFFF15652
  ),
  (
    'M156.2 197.5C157.9 197.5 159.6 198.2 160 200C159.5 201.7 157.6 201.8 156.7 203C156.9 204.5 158.7 204.4 158.5 206.2C156.9 205.4 153.7 200.9 152.1 199.1C153.6 198.4 154.6 198 156.2 197.5Z',
    0xFF373B45
  ),
  (
    'M156.1 198.2C157 198.2 157.8 198.4 158.5 199C159.2 200.9 157.8 201.5 156.4 202.3C155.3 202.1 153.8 200.5 154 199.2C154.5 198.5 155.3 198.5 156.1 198.2Z',
    0xFFF9F9F9
  ),
  (
    'M124.1 215C127.7 215.9 130.5 219 125.7 220.9C121.8 220.5 118.8 216.2 124.1 215Z',
    0xFF373B45
  ),
  (
    'M123.1 215.8C125.5 215.7 128.9 217.4 126.5 219.9C123.9 220.3 120.8 218.6 123.1 215.8Z',
    0xFFF9F9F9
  ),
  (
    'M142.3 206.2C146 205.9 150.6 208.8 146.6 211.5C143.2 212 139.3 209.2 142.3 206.2Z',
    0xFF373B45
  ),
  (
    'M142.8 206.7C145.1 206.7 148.4 208 146.5 210.8C143.7 211.2 140.9 209.7 142.8 206.7Z',
    0xFFF9F9F9
  ),
  (
    'M179.3 189.3C181.6 189.1 181.6 189.5 183.5 190.9C182.1 191.6 180.3 192.1 179.9 193.7L180.2 194.1C181.9 194.6 182.9 194 183.9 192.6L184 192.4L184.3 192.7C183.9 198.1 173 192.4 179.3 189.3Z',
    0xFF373B45
  ),
  (
    'M178.9 190.1C179.9 189.9 180.9 189.6 181.7 190.4C181.5 191.2 181.5 191 180.6 191.7C179.6 192.3 179.5 192.5 178.5 192.3L178.2 191.8C178.2 190.9 178.4 190.8 178.9 190.1Z',
    0xFFF9F9F9
  ),
  (
    'M214.7 173.3C215.9 173.4 216.7 173.8 217.5 174.7C217.7 176 215.1 175.8 213.9 177.4C214.2 178.3 214 178 214.7 178.5C216.3 178.7 217.7 177.8 218.5 176.4C218.9 176.8 218.8 176.6 218.9 177.2C218.6 178 218.2 178.3 217.5 178.6C216.7 179.1 215.6 179.2 214.7 178.9C211.9 178 210.4 174.3 214.7 173.3Z',
    0xFF373B45
  ),
  (
    'M213.9 174C214.9 174 215.7 173.8 216.2 174.8C215.8 175.6 215.8 175.4 214.9 176C213.9 176.4 213.7 176.6 212.8 176.1L212.7 175.6C213 174.6 213.2 174.6 213.9 174Z',
    0xFFF9F9F9
  ),
  (
    'M103.4 221.4C104.9 221.7 108.7 226.8 109.5 228.3L109.3 228.6C108.4 228.2 107.2 226.3 106.5 225.4C105.2 226.1 103.2 227 101.8 227.6C102.8 228.6 103.7 229.7 104.7 230.8L104.2 231C103 230.6 99.1 225.4 98.3 224.2L98.5 224C100 224.5 100.5 226.6 101.7 227C103.2 226.1 104.5 225.5 106 224.7C104.9 223.4 104.1 222.9 103.4 221.4Z',
    0xFF373B45
  ),
  (
    'M168.2 194.5C169.1 194.6 171.1 195.1 171.2 196.2C170.6 197.1 168.7 198.2 167.6 197.8C168.2 196.7 169.5 197.4 170.1 196.3C169.5 195.5 168.7 195.2 167.7 195C165.8 195.8 167.1 197.9 167.8 199C171.1 200.5 170 198.8 172.5 198.4L172.4 198.7C171.6 199.6 170.1 200.7 168.9 200.2C165.7 199.1 163.9 196 168.2 194.5Z',
    0xFF373B45
  ),
  (
    'M135.3 209.1C135.7 209.3 135.8 209.3 136.1 209.5C136.7 211.1 138.3 215.6 138.6 217.2C138.2 218.1 138.5 217.8 137.7 218.3C136.8 215.4 138.1 216.1 135.1 214.3C133.8 213.4 132.4 212.7 131 211.9L131.1 211.6C132.5 211.5 135.4 213.7 137.2 214.7C136.3 212.8 135.5 211.2 135.3 209.1Z',
    0xFF373B45
  ),
  (
    'M172.9 192C174.1 191.9 174.3 191.8 175.4 192.2L175.5 192.4C174.4 192.6 173.2 192.8 172.3 193.4L172.3 193.8C173.8 194.6 176.4 194.1 178.2 195C179 196.3 177.6 197 176.6 197.6C175.6 197.8 174.8 198 174 197.3L174.2 197C175.7 196.9 176.5 197.1 177.4 195.8C177 194.2 173.7 196.1 171.8 194.6C171.3 193.8 171.4 194.2 171.5 193.2C171.9 192.5 172.1 192.4 172.9 192Z',
    0xFF373B45
  ),
  (
    'M207.6 176.2C210 176.2 210.1 177.2 212 178.7C212.6 179.2 213.2 179.9 213.2 180.7L212.8 181C210.7 180 210.6 175.5 206.6 177.7L206.3 177.8C206.2 179 208.7 181 209.3 182.5C208.1 182.1 204.6 179 205.3 177.7C206.2 177.2 206.7 176.8 207.6 176.2Z',
    0xFF373B45
  ),
  (
    'M113.1 219.8C114 219.8 114.6 219.7 115.3 220.2C114.2 220.5 113.3 220.8 112.2 221.2L112.1 221.6C113.3 222.3 115.7 222.2 117.5 223C118.1 223.7 118.1 223.3 118 224.1C117.3 224.9 117.2 224.9 116.2 225.4C115.3 225.6 114.4 225.8 113.7 225.4L113.6 225C114.5 224.3 116.6 225.1 117 223.7C115.5 222.5 112.3 223.6 111 221.7L111.1 221.2C111.9 220.3 112 220.2 113.1 219.8Z',
    0xFF373B45
  ),
  (
    'M219.6 170.7C220.7 170.6 221 170.5 221.7 171.2C220.6 171.6 219.5 171.4 218.7 172.2L218.7 172.6C220.3 173.5 222.8 172.8 224.5 173.9C225.2 175.3 223.5 175.9 222.4 176.5L221 176.4C220.4 176.1 220.5 176.3 220.3 175.8C221.3 175.7 222.9 175.6 223.6 174.9L223.5 174.4C221.8 173.3 218.6 174.3 217.5 172.5L217.6 172.1C218.3 171.3 218.6 171.2 219.6 170.7Z',
    0xFF373B45
  ),
  (
    'M185.8 186.2C186.2 186.2 187.1 186.2 187.4 186.4C188.6 187.4 190.9 189.2 191.3 190.6L191 191C189.2 190.5 188.6 185.6 184.6 187.7L184.4 187.8C184.4 188.6 186.3 190.9 187 192.4L187 192.6C185.8 191.6 184.1 189.4 183 188.2L185.8 186.2Z',
    0xFF373B45
  ),
  (
    'M225.2 168.3C226.1 168.3 226.4 168.1 227.2 168.5C225.9 168.9 225.1 168.9 224.3 169.8L224.3 170.2C225.9 171 228.3 169.9 229.8 171.3C230.2 172.2 230.1 171.7 229.9 172.7C229.3 173.4 228.9 173.4 228 173.8C227.7 173.8 227.3 173.9 226.9 174L226.7 173.6L226.1 173.8L226 173.6C227.1 173.2 229.1 172.9 229.2 171.8C227.7 171 225.1 172 223.6 170.8C223.3 169.8 223.3 170.3 223.5 169.3C224.2 168.6 224.3 168.6 225.2 168.3Z',
    0xFF373B45
  ),
  (
    'M147.1 200.8L147.7 201.1L147.9 201.5C147.2 202.1 146.8 202.1 147 203C148.5 204.4 148.1 203 149.7 203.3L149.8 203.6L148.8 204.3L148.7 204.7C149.5 206 150.7 207.2 151.7 208.4L151.9 208.6L151.8 209C150.4 208.9 148.9 205.5 147.6 204.9C147.1 204.6 147.6 205.3 146.6 205.1C145.8 203.3 145.7 202.1 147.1 200.8Z',
    0xFF4E535E
  ),
  (
    'M188.5 182.9L189.3 183.2C189.8 183.8 189.8 184 190.5 184.4C190.9 184 191.2 183.9 191.6 183.6L192.1 183.9L192.1 184.3C191.5 184.8 191.5 184.8 191 185.3C191.2 186.6 192.1 186.9 193.1 187.6C194.4 188.5 194.5 188.4 196 188.1C194.6 191.2 192.3 187.9 191.2 186.6C190.4 185.6 189.9 185.8 188.7 185.7L188.6 185.5C189.1 185 189 185.2 189.1 184.5C188.7 183.8 188.7 183.8 188.5 182.9Z',
    0xFF4E535E
  ),
  (
    'M115.8 216.3C117.2 217 119.5 221.7 121.5 222C122.2 221.6 121.9 221.7 122.7 221.6L123.1 222.1C120.8 223.6 119.6 221.8 117.9 220.2C116.5 218.9 115.8 218.3 115.8 216.3Z',
    0xFF4E535E
  ),
  (
    'M129.9 211.9L130.4 212.1C129.8 213.9 129 213.3 128.7 213.7C129.1 215.8 132 216.6 131.3 218.7C130.4 218 127.8 214.6 127.2 213.6C128.4 213.1 128.6 213 129.7 212.1L129.9 211.9Z',
    0xFF4E535E
  ),
  (
    'M194.6 179.1L195.3 179.3C196.5 180.3 200.6 185.3 201.3 186.6C199.6 186.2 195.4 180.8 194.6 179.1Z',
    0xFF373B45
  ),
  (
    'M163.3 196.4L163.8 196.5L164 196.9C163.7 197.5 162.8 198 162.2 198.4C163.1 199.6 164.6 201.3 165.3 202.5L165 203C164.1 202.2 161.8 199.3 160.9 198.3L161.2 197.8C162.2 197.4 162.5 197.2 163.3 196.4Z',
    0xFF4E535E
  ),
  (
    'M200.2 176.2C201.3 176.7 206.3 182.8 206.6 184C205.2 183.5 200.3 177.5 200.2 176.2Z',
    0xFF373B45
  ),
  (
    'M197.5 177.5C198.5 177.8 202.6 183.2 203.5 184.4L203.4 184.8L203 184.8C201.8 183.5 197.4 178.9 197.5 177.5Z',
    0xFF373B45
  ),
  (
    'M107.8 222C108.9 222.1 112.1 226 112.8 227.1C111.4 227.3 108.3 223.1 107.8 222Z',
    0xFF373B45
  ),
];

/// ภาพ ghost ของค่าผิดปกติ: idle color motion รอบละ 2.8 วิ
/// สีหายใจช้า ๆ (พาสเทล ↔ แดงของแอปเข้มขึ้นนิด) + แสงวาบพาดเฉียงหนึ่งครั้งต่อรอบ
/// ระบบตั้งลดการเคลื่อนไหว = นิ่ง
class _VsGhostIdle extends StatefulWidget {
  const _VsGhostIdle({required this.child});

  final Widget child;

  @override
  State<_VsGhostIdle> createState() => _VsGhostIdleState();
}

class _VsGhostIdleState extends State<_VsGhostIdle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2800))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          final t = _c.value;
          // หายใจ 0 → 1 → 0 แบบนุ่ม (cos)
          final b = 0.5 - 0.5 * math.cos(t * 2 * math.pi);
          // แสงวาบช่วงท้ายรอบ (55–85%) พาดจากซ้ายล่างไปขวาบน
          final s = ((t - 0.55) / 0.3).clamp(0.0, 1.0);
          final x = -1.6 + 3.2 * Curves.easeInOut.transform(s);
          final glow = s > 0.0 && s < 1.0 ? 0.55 : 0.0;
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (r) => LinearGradient(
              begin: Alignment(x - 0.5, 1.0),
              end: Alignment(x + 0.5, -1.0),
              colors: [
                Colors.white.withValues(alpha: 0.0),
                Colors.white.withValues(alpha: glow),
                Colors.white.withValues(alpha: 0.0),
              ],
              stops: const [0.3, 0.5, 0.7],
            ).createShader(r),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                  _red.withValues(alpha: 0.28 * b), BlendMode.srcATop),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

/// clip ของปุ่มที่มีภาพล้น: รูป pill (ตัดขอบล่าง/มุมโค้ง) รวมกับพื้นที่ตั้งแต่ครึ่งบนขึ้นไป (ล้นขึ้นได้)
/// ใช้กับเนื้อหาข้างใน padding ของปุ่ม: [padL]/[padR] = padding ซ้าย/ขวาของปุ่ม
class _PillOverflowTop extends CustomClipper<Path> {
  const _PillOverflowTop(this.padL, this.padR);

  final double padL, padR;

  @override
  Path getClip(Size s) {
    final r = s.height / 2;
    final pill = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTRB(-padL, 0.0, s.width + padR, s.height),
          Radius.circular(r)));
    final top = Path()..addRect(Rect.fromLTRB(-padL, -80.0, s.width + padR, r));
    return Path.combine(PathOperation.union, pill, top);
  }

  @override
  bool shouldReclip(_PillOverflowTop old) =>
      old.padL != padL || old.padR != padR;
}

/// motion ตอนแถบสัญญาณชีพเข้าที่ (dock): เปลี่ยนเป็น docked = เล่น 0 → 1 ครั้งหนึ่ง + haptic
/// ออกจาก dock = รีเซ็ต (รอเล่นใหม่รอบหน้า) · ระบบลดการเคลื่อนไหว = นิ่งที่ 1
class _VsDock extends StatefulWidget {
  const _VsDock({required this.docked, required this.builder});

  final bool docked;
  final Widget Function(double k) builder;

  @override
  State<_VsDock> createState() => _VsDockState();
}

class _VsDockState extends State<_VsDock> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
      value: widget.docked ? 1.0 : 0.0);

  @override
  void didUpdateWidget(_VsDock old) {
    super.didUpdateWidget(old);
    if (widget.docked && !old.docked) {
      HapticFeedback.selectionClick();
      _c.forward(from: 0.0);
    } else if (!widget.docked && old.docked) {
      _c.value = 0.0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.builder(1.0);
    return AnimatedBuilder(
        animation: _c, builder: (context, _) => widget.builder(_c.value));
  }
}

// ---- สารบัญหัวข้อในหน้าย่อยมือถือ (_clyInfoPage index: true) ----
// เปิดได้ทีละหน้า = ใช้ตัวแปรชุดเดียว · คีย์ตามชื่อหัวข้อ
final Map<String, GlobalKey> _clyIdxKeyMap = {};
final List<String> _clyIdxNames = [];
final ValueNotifier<int> _clyIdxOn = ValueNotifier(0);
final GlobalKey _clyIdxListKey = GlobalKey();

/// ความสูงแถบสารบัญ (ลอยทับบนสุดของเนื้อหา)
const double _clyIdxH = 52.0;

/// hero หน้าย่อยมือถือหุบสุดแล้ว (ตั้งจาก _PtHeroDelegate) = สารบัญโผล่
final ValueNotifier<bool> _ptSubFolded = ValueNotifier(false);
final ScrollController _clyIdxChipCtl = ScrollController();
final Map<int, GlobalKey> _clyIdxChipKeys = {};

GlobalKey _clyIdxKey(String name) =>
    _clyIdxKeyMap.putIfAbsent(name, GlobalKey.new);

/// ขอบบนของรายการเนื้อหา (พิกัดจอ)
double _clyIdxTop() {
  final ro = _clyIdxListKey.currentContext?.findRenderObject();
  return ro is RenderBox && ro.attached
      ? ro.localToGlobal(Offset.zero).dy
      : 0.0;
}

/// หัวข้อที่กำลังดู = หัวข้อสุดท้ายที่เลื่อนขึ้นถึงขอบบนรายการแล้ว · สุดหน้า = หัวข้อสุดท้าย
void _clyIdxSync(ScrollMetrics m) {
  // ใต้แถบสารบัญ (ลอยทับ) + ระยะเผื่อ
  final top = _clyIdxTop() + _clyIdxH + 40.0;
  var on = 0;
  for (var i = 0; i < _clyIdxNames.length; i++) {
    final ro =
        _clyIdxKeyMap[_clyIdxNames[i]]?.currentContext?.findRenderObject();
    if (ro is RenderBox &&
        ro.attached &&
        ro.localToGlobal(Offset.zero).dy <= top) {
      on = i;
    }
  }
  if (m.pixels >= m.maxScrollExtent - 2.0 && m.maxScrollExtent > 0) {
    on = _clyIdxNames.length - 1;
  }
  if (_clyIdxOn.value != on) {
    _clyIdxOn.value = on;
    // เลื่อนแถวชิปอย่างเดียว (ensureVisible เลื่อนทุกตัวเลื่อนชั้นนอกด้วย = หน้าเด้งกลับบนสุด)
    final ro = _clyIdxChipKeys[on]?.currentContext?.findRenderObject();
    if (ro is RenderBox && ro.attached && _clyIdxChipCtl.hasClients) {
      // แถวชิปเต็มกว้างจอ (เริ่ม x = 0): ให้ชิปอยู่กลางแถว
      final pos = _clyIdxChipCtl.position;
      final cx = ro.localToGlobal(Offset(ro.size.width / 2, 0.0)).dx;
      _clyIdxChipCtl.animateTo(
          (pos.pixels + cx - pos.viewportDimension / 2)
              .clamp(0.0, pos.maxScrollExtent),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic);
    }
  }
}

/// แตะชิป = เลื่อนให้หัวข้ออยู่ชิดขอบบนรายการ (เว้น 12)
void _clyIdxGo(int i) {
  if (i >= _clyIdxNames.length) return;
  final ctx = _clyIdxKeyMap[_clyIdxNames[i]]?.currentContext;
  if (ctx == null) return;
  HapticFeedback.selectionClick();
  _clyIdxOn.value = i;
  final sp = Scrollable.maybeOf(ctx)?.position;
  final ro = ctx.findRenderObject();
  if (sp == null || ro is! RenderBox || !ro.attached) return;
  final dy = ro.localToGlobal(Offset.zero).dy;
  sp.animateTo(
      (sp.pixels + dy - (_clyIdxTop() + _clyIdxH + 12.0))
          .clamp(0.0, sp.maxScrollExtent),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic);
}

/// แถบชิปสารบัญ (แบบ _ptIdxBar หน้าผู้ป่วย): เลือกอยู่ = กรมท่า ตัวขาว
Widget _clyIdxBar(List<String> names, TextStyle onS, TextStyle offS) {
  if (_clyIdxNames.join('|') != names.join('|')) {
    _clyIdxNames
      ..clear()
      ..addAll(names);
    _clyIdxOn.value = 0;
  }
  return ValueListenableBuilder<int>(
    valueListenable: _clyIdxOn,
    builder: (context, on, _) => ListView.separated(
      controller: _clyIdxChipCtl,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 10.0),
      itemCount: names.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8.0),
      itemBuilder: (context, i) => KeyedSubtree(
        key: _clyIdxChipKeys.putIfAbsent(i, GlobalKey.new),
        child: _Press(
          radius: 100.0,
          child: GestureDetector(
            onTap: () => _clyIdxGo(i),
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
              child: Text(names[i], style: i == on ? onS : offS),
            ),
          ),
        ),
      ),
    ),
  );
}

/// มือถือ หน้ากิจกรรมพยาบาล: การ์ดหมวดคำสั่งที่กางดูรายการทั้งหมดอยู่
final Set<String> _actFoldOpen = {};
