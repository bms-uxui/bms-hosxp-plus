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
// ปุ่มค้นหาลอยในแถบเมนู: ตำแหน่งต้นทางของท่าเปิดหน้าค้นหา
final GlobalKey _ptNavSearchKey = GlobalKey();
int _ptNavSeq = 0;

/// ระยะเลื่อนแผ่นหน้าช่วงงานแนวตั้ง (หัวเลื่อน/จาง + ฉากมืดลงตาม)
final ValueNotifier<double> _ptPhaseY = ValueNotifier(0.0);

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

/// เมนูลัดกางแค่ไหน (0 หุบ · 1 กาง) ไล่ค่าตอนกดหุบ/กาง (ผู้ใช้ 2026-12-03 "ตอนหุบเมนูลัดไม่มี motion")
double _ptMenuK = 1.0;
int _ptMenuSeq = 0;

extension _TabsPortraitShellPart on _ErFlowHomeWidgetState {
  bool get _portrait => MediaQuery.sizeOf(context).width < _ptBreak;

  /// ภาพรวมแนวตั้ง: แท็บ "สถิติ" เปิดอยู่ (แนวนอนไม่มีแท็บนี้)
  bool get _ptStatsOn => _portrait && _ptStatsTab;

  /// มือถือ (กว้าง < 600): ย่อชิ้นบนแถบบนให้ชื่อหน้าไม่ถูกตัด
  bool get _ptPhone => MediaQuery.sizeOf(context).width < 600.0;

  /// ความสูงหัว story ภาพรวม: มือถือ (ฉากขวาซ่อน เนื้อหาชิดบน) = 270 (คำอธิบาย 2 บรรทัด + แถวการ์ดเต็มจอพร้อมเงา) · อื่น ๆ = 296 ตามเดิม
  /// แนวตั้ง: + การ์ดเมนูใต้ hero ([_ptMenuH]) หุบไปพร้อม hero
  /// มือถือ 210 (ไทล์ย่อ + วง 124 ผู้ใช้ 2026-12-03 "compact view") · อื่น ๆ = 296
  // มือถือ 187: เนื้อหาเริ่มบน 0 (ตัวบอกรอบอยู่ใต้ชื่อหน้าแล้ว) + ข้อความถึงไทล์ +2 (ผู้ใช้ 2026-12-03 gap y)
  // มือถือ +4 = ระยะหัวข้อความที่เพิ่ม (ผู้ใช้ 2026-12-04 "ดูแออัด")
  double get _ovHeroH => (_ptPhone ? 191.0 : 296.0) + _ptMenuH;

  /// เมนูลัดใต้ hero แทน FAB (ผู้ใช้ 2026-12-03 Figma wireframe node 1408:54)
  /// หัว 36 + แถวปุ่มวง 48 + ชื่อ (กาง) · หุบ = เหลือหัว · แนวนอน = 0
  // จังหวะแนวตั้ง 16 (ผู้ใช้ 2026-12-03 "check gap y padding consistency"):
  // ไทล์ hero → ชื่อเมนูลัด 16 · ชื่อ → ยอดไอคอนลอย 16 · การ์ดเมนู → แท็บ 16
  // หัว 24 + ช่องไอคอนลอย 29 + แผ่นแฟ้ม 74 + ล่าง 12 (แท็บเว้นบนเองอีก 4)
  double get _ptMenuH => _portrait ? 36.0 + 103.0 * _ptMenuK : 0.0;

  /// หน้าหลักแนวตั้ง (ไม่ใช่หน้าผู้ป่วย/ลงทะเบียน/สแกนหน้า) ต่อขึ้นถึงขอบบนจอได้
  /// ใช้คู่กับ SafeArea(top: !_ptEdge) ใน er_flow_home_widget.dart (รออนุญาตแก้ไฟล์นั้น)
  bool get _ptEdge =>
      _portrait && !(_detail && _open != null) && !_regOpen && !_faceOpen;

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
      value: _open != null && !_kpiOpen
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Stack(children: [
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
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          (_open == null && !_kpiOpen
                                  ? _panel
                                  : (_kpiOpen ? _lpBg : _panel))
                              .withValues(alpha: 0.0),
                          (_open == null && !_kpiOpen
                                  ? _panel
                                  : (_kpiOpen ? _lpBg : _panel))
                              .withValues(alpha: 0.8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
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
              // FAB: แตะ = กางตัวเลือก ส่งตรวจผู้ป่วยใหม่ / ค้นหาผู้ป่วย (ผู้ใช้ 2026-12-02)
              ..._ptFab(),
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
      64.0 + math.max(12.0, MediaQuery.paddingOf(context).bottom + 4.0) + 8.0;

  /// เนื้อหาเต็มจอ: ภาพรวม = บอร์ดภาพรวม (มีแถวสถิติแทรกใต้หัวเมื่อแนวตั้ง)
  /// ช่วงงาน / ตัวชี้วัด = เนื้อหาแผงเดิมเต็มกว้าง (ฉาก 3D ช่วงงานไม่แสดงในแนวตั้ง)
  Widget _ptBody() {
    if (_open == null && !_kpiOpen) return _stairScene();
    // ช่วงงาน: ฉาก 3D ด้านบน + แผ่นการ์ดรายชื่อด้านล่าง (ผู้ใช้ 2026-12-04 "แบ่ง section ด้านบนเป็น scene ล่างเป็น card list")
    if (!_kpiOpen) return _ptPhaseBody(_open!);
    return ColoredBox(
      color: _lpBg,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, if (current != null) current]),
        child: _loading
            ? _panelSkeleton(key: ValueKey('pt-sk-$_open-$_kpiOpen'))
            : _kpiOpen
                ? KeyedSubtree(
                    key: const ValueKey('pt-kpi'), child: _kpiPanel())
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
                  Text(p.name.split(' ').first,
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
                    child: Image.asset(_faceUrl(p.hn),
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

  /// แผ่นขาว (Figma 1486:2): สัญญาณชีพ (ไทล์เลื่อนแนวนอน) · อาการสำคัญ · ข้อมูลผู้ป่วย (รูปใหญ่ + ชื่อ + อายุ/เพศ/สิทธิ)
  Widget _ptSelSummary(_P p) {
    final c = erCaseOf(p.hn);
    final tiles = [
      for (final (lb, v, lo, hi, _) in _ovVitalRanges(c))
        if (v.isNotEmpty)
          _ovVsTile(c, lb, v.length > 6 ? v.sublist(v.length - 6) : v,
              v[math.max(0, v.length - 2)], v.last, lo, hi,
              chart: false),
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
                          style:
                              _t(12.0, color: _ink2, weight: FontWeight.w500)),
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
        // ล่างสุด = ทางเข้าหน้ารายละเอียดผู้ป่วย (ผู้ใช้ 2026-12-04): แตะ = เปิดหน้าผู้ป่วยที่แท็บนั้นเลย
        head('ข้อมูลผู้ป่วย'),
        const SizedBox(height: 8.0),
        _ptDetailLinks(p),
      ],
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
          ? const _WaitSlide('แพ้ยา / อาหาร', '', 'ไม่มีประวัติแพ้',
              'ไม่มีบันทึกการแพ้ยาและอาหาร', glyph: Icons.medication_rounded)
          : _WaitSlide(
              'แพ้ยา / อาหาร',
              '',
              [for (final (k, v) in groups) 'แพ้$k ${v.join(', ')}'].first,
              [for (final (k, v) in groups.skip(1)) 'แพ้$k ${v.join(', ')}']
                  .join('\n'),
              alert: true,
              glyph: Icons.medication_rounded),
      c.underlying.isEmpty
          ? const _WaitSlide(
              'โรคประจำตัว', '', 'ไม่มีโรคประจำตัว', 'ไม่มีบันทึกโรคประจำตัว',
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
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(13.5, color: _ink, weight: FontWeight.w500)),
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
      color: _kpiOpen ? _bg : Colors.transparent,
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
                            style: _t(_ptPhone ? 17.0 : 19.0,
                                color: _inkTitle, weight: FontWeight.w700))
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
                // มือถือ ภาพรวม: ตัวบอกรอบ hero ชิดใต้ชื่อหน้า (ผู้ใช้ 2026-12-03)
                if (ov && _ptPhone) _ovHeroDots(),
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

  /// FAB มุมขวาล่าง เหนือแถบเมนูลอย: วงกรมท่า + · แตะ = ม่านจาง + ตัวเลือกเลื่อนขึ้นทีละอัน
  /// ตัวเลือก (pill ขาว ไอคอนกรอบ #DBE5FC แบบใบรับรองแพทย์ + ชื่อ): ส่งตรวจผู้ป่วยใหม่ · ค้นหาผู้ป่วย
  /// + หมุนเป็น × ตอนกาง · แตะม่าน / × = หุบ · เลือกแล้วหุบก่อนเปิดหน้านั้น
  List<Widget> _ptFab() {
    final base = _ptNavReserve + 4.0;
    void close() => _ptFabOpen.value = false;
    // มือถือ หน้าภาพรวม: ปุ่มคำอธิบาย (FYI) ของหัวแนวโน้มและตารางงานย้ายมาอยู่ในเมนูนี้ (บนสุด = รอง)
    final ov = _open == null && !_kpiOpen;
    // ภาพรวม: ใช้การ์ดเมนูใต้ hero แทน FAB (ผู้ใช้ 2026-12-03)
    // ช่วงงานแนวตั้ง: การ์ดผู้ป่วยเต็มกว้างในแผ่นล่าง ไม่มี FAB ทับ
    if (ov || !_kpiOpen) return const [];
    final acts = <(IconData, String, VoidCallback)>[
      if (_ptPhone && ov) ...[
        (Icons.insights_rounded, 'แนวโน้มคำนวณอย่างไร', _ovTrendInfo),
      ],
      (Icons.person_search_rounded, 'ค้นหาผู้ป่วย', _openPatientSearch),
      (
        Icons.person_add_alt_1_rounded,
        'ส่งตรวจผู้ป่วยใหม่',
        _openQuickRegister
      ),
    ];
    return [
      // ม่านจาง (กรมท่าโปร่ง) แตะ = หุบ
      Positioned.fill(
        child: ValueListenableBuilder<bool>(
          valueListenable: _ptFabOpen,
          builder: (context, open, _) => IgnorePointer(
            ignoring: !open,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: close,
              child: AnimatedOpacity(
                opacity: open ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: const ColoredBox(color: Color(0x660B1B3F)),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        right: 16.0,
        bottom: 0.0,
        child: ValueListenableBuilder<bool>(
            valueListenable: _ptNavHide,
            // แถบเมนูซ่อน = FAB ลงไปชิดล่าง (เหลือระยะขอบปลอดภัย)
            builder: (context, hide, fab) => AnimatedPadding(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.only(
                      bottom: hide
                          ? math.max(
                              16.0, MediaQuery.paddingOf(context).bottom + 4.0)
                          : base),
                  child: fab,
                ),
            child: ValueListenableBuilder<bool>(
              valueListenable: _ptFabOpen,
              builder: (context, open, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, (ic, label, go)) in acts.indexed)
                      // ตัวเลือกล่างขึ้นก่อน (ใกล้นิ้ว) · บนตามหลังเล็กน้อย
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: open ? 1.0 : 0.0),
                        duration: Duration(
                            milliseconds:
                                open ? 260 + 60 * (acts.length - 1 - i) : 160),
                        curve: open ? Curves.easeOutBack : Curves.easeInCubic,
                        builder: (context, k, child) => IgnorePointer(
                          ignoring: !open,
                          child: Opacity(
                            opacity: k.clamp(0.0, 1.0),
                            child: Transform.translate(
                                offset: Offset(0.0, 16.0 * (1.0 - k)),
                                child: child),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: _Press(
                            radius: 100.0,
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                close();
                                go();
                              },
                              child: Container(
                                height: 52.0,
                                padding: const EdgeInsets.fromLTRB(
                                    8.0, 0.0, 18.0, 0.0),
                                decoration: BoxDecoration(
                                  color: _panel,
                                  borderRadius: BorderRadius.circular(100.0),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Color(0x1F0B1B3F),
                                        blurRadius: 16.0,
                                        offset: Offset(0.0, 6.0)),
                                  ],
                                ),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _McGIcon(ic, size: 36.0, navy: true),
                                      const SizedBox(width: 10.0),
                                      Text(label,
                                          style: _t(15.0,
                                              color: _inkTitle,
                                              weight: FontWeight.w700)),
                                    ]),
                              ),
                            ),
                          ),
                        ),
                      ),
                    _Press(
                      radius: 100.0,
                      child: GestureDetector(
                        onTap: () {
                          // กันแตะซ้อน (สองเหตุการณ์ในเสี้ยววินาที = เปิดแล้วปิดทันที)
                          final now = DateTime.now();
                          if (now.difference(_ptFabAt).inMilliseconds < 250)
                            return;
                          _ptFabAt = now;
                          HapticFeedback.selectionClick();
                          _ptFabOpen.value = !open;
                        },
                        child: Container(
                          width: 56.0,
                          height: 56.0,
                          decoration: const BoxDecoration(
                            color: _blue,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: Color(0x1F0B1B3F),
                                  blurRadius: 16.0,
                                  offset: Offset(0.0, 6.0)),
                            ],
                          ),
                          child: AnimatedRotation(
                            turns: open ? 0.125 : 0.0,
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: const Icon(Icons.add_rounded,
                                size: 28.0, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ]),
            )),
      ),
    ];
  }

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
    const h = 60.0;
    // ของลอย: ขาว + เส้นขอบบาง + เงากรมท่าโปร่ง ≤ 12% (design-rules ข้อ 4)
    final float = BoxDecoration(
      color: _panel,
      borderRadius: BorderRadius.circular(100.0),
      border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      boxShadow: const [
        BoxShadow(
            color: Color(0x1F0B1B3F),
            blurRadius: 24.0,
            offset: Offset(0.0, 8.0)),
      ],
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(16.0, 0.0, 16.0, bottom),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560.0),
          child: Row(children: [
            // แท็บ: ไอคอนอย่างเดียว ไม่มีชื่อ (ผู้ใช้ 2026-12-04 "ไม่ต้องมี text label")
            // ไอคอนสไตล์แอป (_McGIcon: วงกลม + สัญลักษณ์สองโทนแนวทแยง ผู้ใช้ "เอาไอคอน style เรา")
            // ที่เลือก = วงฟ้า #DBE5FC สัญลักษณ์กรมท่า · ไม่เลือก = วงเทา สัญลักษณ์เทา · ชื่อยังอยู่ใน Semantics
            Expanded(
              child: Container(
                height: h,
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                decoration: float,
                child: Row(children: [
                  for (final (_, filled, label, on, tap) in items)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: on,
                        label: label,
                        child: _Press(
                          radius: 100.0,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: tap,
                            child: Center(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                child: KeyedSubtree(
                                  key: ValueKey(on),
                                  child: filled == Icons.signpost_rounded
                                      ? _NavBagCheckIcon(on: on)
                                      : _McGIcon(filled,
                                          size: 42.0,
                                          navy: on,
                                          backing: false,
                                          frame: on),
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
            const SizedBox(width: 10.0),
            // ปุ่มกลมลอยชิดขวา (แบบ iOS 26): ค้นหาผู้ป่วย · โทนเทาเหมือนช่องที่ไม่ได้เลือก (ปุ่มคำสั่ง ไม่ใช่หน้าปัจจุบัน ผู้ใช้ 2026-12-04) · แตะ = ช่องค้นหาขยายจากปุ่มขึ้นไปบนจอ
            _Press(
              radius: 100.0,
              child: GestureDetector(
                onTap: () {
                  final rb = _ptNavSearchKey.currentContext?.findRenderObject()
                      as RenderBox?;
                  _openPatientSearch(
                      from: rb != null && rb.hasSize && rb.attached
                          ? rb.localToGlobal(Offset.zero) & rb.size
                          : null);
                },
                child: Container(
                  key: _ptNavSearchKey,
                  width: h,
                  height: h,
                  decoration: float,
                  child: const Center(
                      child: _McGIcon(Icons.search_rounded,
                          size: 44.0, backing: false, frame: false)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// แผ่นโปรไฟล์ผู้ใช้ (แนวตั้ง): รูป ชื่อ บทบาท + ข้อมูลเวร (ชุดเดียวกับการ์ดโปรไฟล์ใน sidebar)
  /// ปุ่ม "เปลี่ยนผู้ใช้" ต้องยืนยันก่อน (ออกจากระบบ = กลับหน้าเลือกบทบาท)
  void _ptProfileSheet(ErUser u) {
    HapticFeedback.selectionClick();
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(children: [
            SizedBox(
              width: 110.0,
              child: Text(k,
                  style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
            ),
            Expanded(
              child: Text(v,
                  style: _t(14.0, color: _inkTitle, weight: FontWeight.w600)),
            ),
          ]),
        );
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 12.0),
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
                Row(children: [
                  Container(
                    width: 64.0,
                    height: 64.0,
                    clipBehavior: Clip.antiAlias,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Color(0xFFDCE6F5)),
                    child: Transform.scale(
                      scale: 1.35,
                      alignment: const Alignment(0.0, -0.55),
                      child: Image.asset(u.face,
                          width: 64.0, height: 64.0, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(width: 14.0),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.name,
                              style: _t(18.0,
                                  color: _inkTitle, weight: FontWeight.w700)),
                          Text(u.roleLabel,
                              style: _t(13.5,
                                  color: _ink3, weight: FontWeight.w500)),
                        ]),
                  ),
                ]),
                const SizedBox(height: 12.0),
                row('รหัสเจ้าหน้าที่', u.id),
                row('ตำแหน่ง', u.position.replaceAll(' · ', ' ')),
                row('เวร', '${u.shift} น.'),
                const SizedBox(height: 16.0),
                // ปุ่มรอง (ขาวขอบเทา): ยืนยันก่อนออกจากระบบ
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48.0),
                    side: const BorderSide(color: Color(0xFFDADCE0)),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: ctx,
                      builder: (d) => AlertDialog(
                        title: Text('เปลี่ยนผู้ใช้?',
                            style: _t(18.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                        content: Text('ออกจากระบบแล้วกลับไปหน้าเลือกบทบาท',
                            style: _t(14.0,
                                color: _ink2, weight: FontWeight.w500)),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.of(d).pop(false),
                              child: Text('ยกเลิก',
                                  style: _t(14.0,
                                      color: _ink2, weight: FontWeight.w600))),
                          FilledButton(
                              style:
                                  FilledButton.styleFrom(backgroundColor: _red),
                              onPressed: () => Navigator.of(d).pop(true),
                              child: Text('เปลี่ยนผู้ใช้',
                                  style: _t(14.0,
                                      color: Colors.white,
                                      weight: FontWeight.w700))),
                        ],
                      ),
                    );
                    if (ok != true || !mounted) return;
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    await ErSession.instance.signOut();
                    if (!mounted) return;
                    context.goNamed(ErLoginWidget.routeName);
                  },
                  icon: const Icon(Icons.swap_horiz_rounded,
                      size: 20.0, color: _ink2),
                  label: Text('เปลี่ยนผู้ใช้',
                      style:
                          _t(15.0, color: _inkTitle, weight: FontWeight.w600)),
                ),
              ]),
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
  const _NavBagCheckIcon({required this.on});

  final bool on;
  static const double size = 42.0;

  @override
  Widget build(BuildContext context) {
    final light = on ? const Color(0xFF5A69B4) : _g5;
    final dark = on ? const Color(0xFF2B3F96) : const Color(0xFF80868B);
    final g = 24.0 * size / 40.0;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // ไม่ได้เลือก = ไม่มีวงเทา (ผู้ใช้ 2026-12-04 "เอาวงล้อมเทา ๆ ออก")
        color: on ? const Color(0xFFDBE5FC) : null,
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
              // สัญญาณชีพ: เน้นที่ค่า (บรรทัดแรกของรายละเอียด) · "ผิดปกติ n ค่า" ลงเป็นบรรทัดรอง (ผู้ใช้ 2026-12-04)
              final lines =
                  s.body.split('\n').where((l) => l.trim().isNotEmpty).toList();
              final vs = s.tag == 'สัญญาณชีพ' && lines.isNotEmpty;
              final big = vs ? lines.first : s.title;
              final sub = vs ? [s.title, ...lines.skip(1)].join('\n') : s.body;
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
          final h = 12.0 +
              hOf(sl.tag, _pt(12.5, weight: FontWeight.w500)) +
              4.0 +
              hOf(sl.title, _pt(18.0, weight: FontWeight.w500)) +
              (sl.body.isEmpty
                  ? 0.0
                  : 4.0 +
                      hOf(
                          sl.body,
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
                                  _drag(-n.overscroll);
                                } else if (n is ScrollEndNotification &&
                                    _c.value < 0.999 &&
                                    _c.value > 0.0) {
                                  _settle(0.0);
                                }
                                return false;
                              },
                              child: SingleChildScrollView(
                                controller: _sc,
                                // หุบสุด: รับลากเสมอ (เนื้อหาสั้นก็ดึงลงเพื่อกางได้)
                                physics: open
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
