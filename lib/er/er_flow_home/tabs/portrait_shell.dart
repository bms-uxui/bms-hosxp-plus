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

  Widget _portraitHome() => Column(children: [
        _ptTopBar(),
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
                        (_open == null && !_kpiOpen ? _panel : _lpBg)
                            .withValues(alpha: 0.0),
                        (_open == null && !_kpiOpen ? _panel : _lpBg)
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
      ]);

  /// พื้นที่ที่แถบเมนูลอยกินจากล่างจอ (แถบ 64 + ขอบล่าง) · เนื้อหาเลื่อนต้องเว้นท้ายเท่านี้
  double get _ptNavReserve =>
      64.0 + math.max(12.0, MediaQuery.paddingOf(context).bottom + 4.0) + 8.0;

  /// เนื้อหาเต็มจอ: ภาพรวม = บอร์ดภาพรวม (มีแถวสถิติแทรกใต้หัวเมื่อแนวตั้ง)
  /// ช่วงงาน / ตัวชี้วัด = เนื้อหาแผงเดิมเต็มกว้าง (ฉาก 3D ช่วงงานไม่แสดงในแนวตั้ง)
  Widget _ptBody() {
    if (_open == null && !_kpiOpen) return _stairScene();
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

  /// แถบบน: ชื่อหน้า · ค้นหาผู้ป่วย · แจ้งเตือน · ผู้ใช้ (ปุ่มเดียวกับรางซ้าย)
  Widget _ptTopBar() {
    final u = ErSession.instance.user;
    // ภาพรวม = แถบโปร่ง เห็นฉากหลังหัวภาพรวมผืนเดียวต่อขึ้นมา · หน้าอื่นพื้น _bg
    // [_ptBarTop] = ระยะแถบสถานะ เมื่อหน้าหลักต่อขึ้นถึงขอบบนจอ (0 = อยู่ใต้ SafeArea)
    final ov = _open == null && !_kpiOpen;
    return Container(
      height: 60.0 + _ptBarTop,
      color: ov ? Colors.transparent : _bg,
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
                    child: Text(_ptTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(_ptPhone ? 17.0 : 19.0,
                            color: _inkTitle, weight: FontWeight.w700)),
                  ),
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
        // ส่งตรวจ / ค้นหาผู้ป่วย อยู่ที่ FAB มุมขวาล่าง (_ptFab)
        Tooltip(message: 'แจ้งเตือน', child: _Press(child: _alertBellButton())),
        if (u != null) ...[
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

  /// FAB มุมขวาล่าง เหนือแถบเมนูลอย: วงกรมท่า + · แตะ = ม่านจาง + ตัวเลือกเลื่อนขึ้นทีละอัน
  /// ตัวเลือก (pill ขาว ไอคอนกรอบ #DBE5FC แบบใบรับรองแพทย์ + ชื่อ): ส่งตรวจผู้ป่วยใหม่ · ค้นหาผู้ป่วย
  /// + หมุนเป็น × ตอนกาง · แตะม่าน / × = หุบ · เลือกแล้วหุบก่อนเปิดหน้านั้น
  List<Widget> _ptFab() {
    final base = _ptNavReserve + 4.0;
    void close() => _ptFabOpen.value = false;
    // มือถือ หน้าภาพรวม: ปุ่มคำอธิบาย (FYI) ของหัวแนวโน้มและตารางงานย้ายมาอยู่ในเมนูนี้ (บนสุด = รอง)
    final ov = _open == null && !_kpiOpen;
    // ภาพรวม: ใช้การ์ดเมนูใต้ hero แทน FAB (ผู้ใช้ 2026-12-03)
    if (ov) return const [];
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
