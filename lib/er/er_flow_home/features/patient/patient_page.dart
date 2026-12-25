// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

// getter: เพิ่มแท็บแล้ว hot reload เห็นทันที (ค่าเริ่มต้นของตัวแปร global ไม่รันใหม่)
List<String> get _detailTabs => const [
      'ภาพรวม',
      'การส่งตรวจ',
      'ตรวจร่างกาย',
      'คำสั่งแพทย์',
      'สัญญาณชีพ',
      'ยา',
      'Lab',
      'ภาพถ่าย',
      'ฟอร์ม HOSxP',
      'EMR',
      'Progress note',
      'นัดหมาย',
      'ใบรับรองแพทย์',
      'อุบัติเหตุ',
      'X-ray',
      'กิจกรรมพยาบาล',
      'Observe',
      'Fast track',
      'การวินิจฉัย',
      'ค่าบริการ',
      'Consult',
    ];

/// แท็บ Re-Diag (แพทย์): นำการวินิจฉัยจาก visit ก่อนหน้ามาใช้ · อยู่ในเมนู "อื่น ๆ"

/// แท็บกิจกรรมพยาบาล (ต่อท้าย ไม่ขยับเลขแท็บเดิม)
const int _nurseTab = 15;

/// แท็บที่แสดงบนแถบ (ภาพรวม…ภาพถ่าย + นัดหมาย) · ฟอร์ม HOSxP / EMR / Progress note
/// ไม่อยู่บนแถบ เปิดจากช่องทางลัดใน bento หรือปุ่ม "ใส่ progress note" แทน
/// ลำดับบนแถบ: แล็บ (6) ต่อจากคัดกรอง · เลขแท็บเดิมไม่เปลี่ยน
/// แล็บ X-ray ยา เรียงติดกัน · แพทย์: แท็บอุบัติเหตุต่อจากยา ไว้ประกอบการดูแลเคสบาดเจ็บ
/// กิจกรรมพยาบาลต่อจากการส่งตรวจ (ซักประวัติที่บันทึกขึ้นในไทม์ไลน์นี้)
/// แท็บที่อยู่ในเมนูย่อย (EMR, X-ray) ไม่อยู่บนรางเอง ใช้หัวกลุ่มแทน (ดู [_railSubs])
/// แพทย์ (2026-10-19): คำสั่งแพทย์ก่อนกิจกรรมพยาบาล · ตรวจร่างกายอยู่บน Lab/X-Ray
List<int> get _barTabIdx => ErSession.instance.isNurse
    // พยาบาล (r08 2026-10-20): คำสั่งแพทย์ต่อจากกิจกรรมพยาบาลทันที
    ? [0, if (_ftRailOn) _ftTab, 1, _nurseTab, 3, 6, 5, 2]
    : [0, if (_ftRailOn) _ftTab, 1, 3, _nurseTab, 2, 6, 5];

/// เมนูย่อยบนราง: แท็บหัวกลุ่ม → (ชื่อ, แท็บ, หน้าย่อยของการส่งตรวจ [_clyTriPage])
/// ชื่อตามเมนูแอปเดิม (TabMenuPatientInfoER): ข้อมูลผู้ป่วย = EMR / คัดกรอง
/// (EMR รวมข้อมูลผู้ป่วย + ทุก visit) · Lab/X-Ray = Lab / X-Ray
/// getter: แก้แล้ว hot reload เห็นทันที
Map<int, List<(String, int, int?)>> get _railSubs => const {
      1: [('EMR', 9, null), ('การส่งตรวจ', 1, null)],
      6: [('Lab', 6, null), ('X-Ray', _xrayTab, null)],
    };

/// ชื่อหัวกลุ่มบนรางที่ไม่ใช่ชื่อแท็บแรกของกลุ่ม
/// แพทย์: กลุ่มข้อมูลผู้ป่วยชื่อ "EMR" (2026-10-19)
Map<int, String> get _railGroupName =>
    {1: ErSession.instance.isNurse ? 'ข้อมูลผู้ป่วย' : 'EMR', 6: 'Lab/X-Ray'};

/// หัวกลุ่มบนรางของแท็บ (แท็บในเมนูย่อย = หัวกลุ่มนั้น · อื่น ๆ = ตัวเอง)
int _railLead(int tab) {
  for (final e in _railSubs.entries) {
    if (e.value.any((s) => s.$2 == tab)) return e.key;
  }
  return tab;
}

/// แถบหัวหน้าผู้ป่วย (วัดความสูงให้ studio วาดภาพเริ่มเลื่อนฉากจากตำแหน่งเดิม)
final GlobalKey _detailTopKey = GlobalKey();

/// แท็บ Fast track (เลขต่อท้าย) · บนรางอยู่ถัดจากภาพรวม เฉพาะเคสที่เปิดแฟ้มแล้ว
const int _ftTab = 17;
const int _reDiagTab = 18;

/// ค่าบริการของ visit (แยกจากยา 2026-11-09: เป็นเรื่องการเงิน อยู่ในเมนู อื่น ๆ)
const int _feeTab = 19;

/// Consult ที่ส่งจากเคสนี้ (แผงซ้าย อยู่ในเมนู อื่น ๆ) · ส่งได้จากรางขวา (ผู้ใช้ 2026-12-22)
const int _csTab = 20;
bool _ftRailOn = false;

/// แท็บที่เหลืออยู่ในเมนู "อื่น ๆ" (แพทย์มีแท็บอุบัติเหตุด้วย)
List<int> get _moreTabIdx => [
      if (ErSession.instance.role == ErRole.doctor) _accTab,
      if (ErSession.instance.role == ErRole.doctor) _reDiagTab,
      4,
      // ภาพถ่าย (7) เอาออกจากเมนู อื่น ๆ 2026-10-20 (r09)
      _apptTab,
      _mcTab,
      _csTab,
      _obsTab,
      _feeTab,
    ];

/// state ของส่วนนี้ (ใช้ได้ทั้ง library ผ่าน _ErFlowHomeWidgetState)
mixin _FeaturesPatientPatientPageState on State<ErFlowHomeWidget> {
  bool _chatOpen = false;
}

extension _FeaturesPatientPatientPagePart on _ErFlowHomeWidgetState {
  // ------------------------------------------------- โหมดข้อมูลผู้ป่วย
  /// หน้ารายละเอียดผู้ป่วย (Figma node 58-697) โครงใหม่ทั้งหน้า
  ///
  /// บน: แถบแท็บ + ป้ายชื่อผู้ป่วย (แตะเพื่อกลับ)
  /// ล่าง: กราฟ | ฉากมองจากบน + จุดอาการ | ข้อมูลผู้ป่วย | เส้นเวลา + ปุ่มลัด
  Widget _detailPage() => Stack(children: [
        Positioned.fill(child: _detailBody()),
        // studio วาดภาพเต็มจอ: ฉาก 3D ตัวเดิมเลื่อนจากตำแหน่งในหน้าผู้ป่วยไปซ้าย
        if (_studioOn)
          Positioned.fill(
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final hb = _detailTopKey.currentContext?.findRenderObject();
              final top = hb is RenderBox && hb.hasSize ? hb.size.height : 0.0;
              final from = Rect.fromLTRB(_clyOn ? w * (1.0 - _clySplit) : 0.0,
                  top, w - (_clyOn ? 76.0 : 0.0), box.maxHeight);
              return _peStudioLayer(
                  RepaintBoundary(child: _sceneFor(_open)), from);
            }),
          ),
      ]);

  // มือถือ (< 600): โครงแนวตั้ง ฉากบน แผ่นเนื้อหาล่าง (tabs/portrait_shell.dart)
  Widget _detailBody() => _ptPhone ? _ptDetailBody() : _detailBodyWide();

  Widget _detailBodyWide() => Column(
        children: [
          RepaintBoundary(
              key: _detailTopKey,
              child: _PagePart(
                  dir: const Offset(0.0, -1.0),
                  detail: true,
                  child: _detailTopBar())),
          Expanded(
            // กาง/หุบ workflow: สัดส่วนแผงซ้าย/ขวาค่อย ๆ เปลี่ยนพร้อมแผงกาง
            // (เปลี่ยนทันทีทำให้แผงซ้ายกระตุก) · ลากที่จับ = ทันที
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _clySplitTarget),
              // ไม่ animate ระดับทั้งหน้า (rebuild ทั้งหน้าทุกเฟรม = กระตุก)
              // แผงซ้ายเลื่อนตามแผง workflow เองใน _clyOverlays
              duration: Duration.zero,
              curve: Curves.easeInOutCubic,
              builder: (context, split, _) {
                _clySplitNow = split;
                return Stack(
                  children: [
                    // ฉากสามมิติเป็นพื้นหลังเต็มพื้นที่ ทุกแผงลอยทับอยู่ข้างบน
                    Positioned.fill(
                      child: Stack(
                        children: [
                          // ฉาก 3D แยกชั้นวาด: แผงลอยข้างบนอัปเดตไม่ทำให้ฉากวาดใหม่
                          // ภาพรวมแบบ ClyHealth: พื้นไล่สีเทาฟ้า หุ่นอยู่ครึ่งซ้าย
                          // พื้นไล่สี + ฉาก 3D อยู่ชั้นใต้หน้า (_sceneHost)
                          // หุ่นอยู่ฝั่งขวา (แผงข้อมูลซ้าย)
                          // เว้นขวาเท่ารางขั้นตอน (ขอบ 14 + กว้าง 76) หุ่นอยู่กึ่งกลาง
                          // พื้นที่ระหว่างแผงซ้ายกับรางพอดี
                          Positioned(
                            // ฉากอยู่ที่ตำแหน่งตอนหุบเสมอ: กาง workflow แล้วหุ่นไม่ขยับ/ไม่ resize
                            // (แผง workflow กางทับอยู่แล้ว)
                            left: _clyOn
                                ? MediaQuery.sizeOf(context).width *
                                    (1.0 - _clySplit)
                                : 0.0,
                            top: 0.0,
                            bottom: 0.0,
                            right: _clyOn ? 76.0 : 0.0,
                            // แผง workflow กางเต็มทับหุ่นแล้ว: ซ่อนฉาก 3D (WebView ยังอยู่ ไม่โหลดใหม่)
                            // WebView ที่ต้อง composite ทุกเฟรมกิน raster ~9 ms/เฟรม ซ่อนได้ = ลื่นขึ้นมาก
                            // ฉากจริงอยู่ชั้นใต้หน้า (_sceneHost) บินมาจากหน้าเตียงต่อเนื่อง
                            // แผง workflow กางเต็มทับหุ่น = ซ่อนฉาก (WebView ยังอยู่ ไม่โหลดใหม่)
                            child: _SceneSlot(
                                id: 'detail',
                                on: _detail &&
                                    !_studioOn &&
                                    // เปิดแผง workflow ขวา = ซ่อนหุ่นทันที (ไม่รอแผงกางเสร็จ)
                                    !(_clyOn && _speechOpen)),
                          ),
                          // แท็บภาพรวม: พื้นขาว ฉากจางหายไปทางซ้ายใต้คอลัมน์กราฟ/ปัญหา
                          if (_detailTab == 0 &&
                              !_tableView &&
                              !_summaryOpen &&
                              !_clyOn)
                            Positioned(
                              left: 0.0,
                              top: 0.0,
                              bottom: 0.0,
                              width: 560.0,
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white,
                                        Colors.white.withValues(alpha: 0.92),
                                        Colors.white.withValues(alpha: 0.0),
                                      ],
                                      stops: const [0.0, 0.55, 1.0],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          // วงกลมเพ่งบริเวณอาการ วาดไว้ใต้จุดทั้งหมด
                          if (!_loading && _focusSpot != null)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: ValueListenableBuilder(
                                  valueListenable: _hotspotsN,
                                  builder: (context, spots, _) =>
                                      Stack(clipBehavior: Clip.none, children: [
                                    for (final h in spots)
                                      if (h.visible && h.code == _focusSpot)
                                        Positioned(
                                          left: h.dx - 132.0,
                                          top: h.dy - 132.0,
                                          child: CustomPaint(
                                            size: const Size(264.0, 264.0),
                                            painter: _FocusRing(color: _blue),
                                          ),
                                        ),
                                  ]),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    ..._detailOverlays(),

                    // ลิ้นชักวัดสัญญาณชีพซ้ำ: แตะพื้นที่ว่างเพื่อปิด
                    if (_vsDrawer)
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _closeVsDrawer,
                          child: Container(color: const Color(0x14000000)),
                        ),
                      ),
                    Positioned(
                      top: 0.0,
                      bottom: 0.0,
                      right: 0.0,
                      child: IgnorePointer(
                        ignoring: !_vsDrawer,
                        child: AnimatedSlide(
                          offset:
                              _vsDrawer ? Offset.zero : const Offset(1.0, 0.0),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOutCubic,
                          child: _vsDrawerPanel(),
                        ),
                      ),
                    ),
                    // ลิ้นชักบันทึกส่งต่อ (F9) เลื่อนเข้าจากขอบขวา · แตะพื้นหลังเพื่อปิด
                    Positioned.fill(
                      child: IgnorePointer(
                        ignoring: !_f9Open,
                        child: AnimatedOpacity(
                          opacity: _f9Open ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 260),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _f9Close,
                            child: Container(color: const Color(0x14000000)),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0.0,
                      bottom: 0.0,
                      right: 0.0,
                      child: IgnorePointer(
                        ignoring: !_f9Open,
                        child: AnimatedSlide(
                          offset:
                              _f9Open ? Offset.zero : const Offset(1.0, 0.0),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOutCubic,
                          child: _f9DrawerPanel(),
                        ),
                      ),
                    ),
                    // แตะพื้นที่ว่างเพื่อปิดลิ้นชักเส้นเวลา
                    if (_timelineOpen)
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _timelineOpen = false),
                        ),
                      ),
                    // เส้นเวลาเป็นลิ้นชักเลื่อนเข้ามาจากขอบขวา
                    Positioned(
                      top: 0.0,
                      bottom: 0.0,
                      right: 0.0,
                      child: IgnorePointer(
                        ignoring: !_timelineOpen,
                        child: AnimatedSlide(
                          offset: _timelineOpen
                              ? Offset.zero
                              : const Offset(1.0, 0.0),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOutCubic,
                          child: _loading
                              ? _detailTimelineSkeleton()
                              : _detailTimeline(),
                        ),
                      ),
                    ),
                    // aura (WebView เล่นเสียง) เตรียมไว้ตั้งแต่เปิดหน้าคนไข้
                    // ซ่อนด้วย opacity ให้ WebView โหลดค้างไว้ ตอนเปิดโหมดพูดจะได้พูดทันที
                    // WebView เสียงผู้ช่วยค้างไว้ตลอด (ซ่อนด้วย opacity) แถบพูดไม่ต้องย้ายมัน
                    _auraWarm(),
                    // โหมดพูดเพื่อบันทึก ทับทุกอย่างรวมถึงปุ่มลัด
                    // แผงผู้ช่วยข้างวงล้อ: เฉพาะสิ่งที่ต้องลงมือทำ (ข้อมูลที่หน้าแสดงอยู่แล้วไม่ซ้ำ)
                    // พยาบาล: ไม่มีแถบงานที่ต้องติดตามด้านล่างแล้ว (ดูในการ์ดภาพรวม)
                    if (ErAi.can(ErAiPart.voice) &&
                        _speechOpen &&
                        !_loading &&
                        !_clyOn)
                      _agentBar(),
                    // แจ้งเตือน + ประวัติการบันทึก (_detailDock) เอาออกไว้ก่อนตามที่ผู้ใช้สั่ง
                    // ลิ้นชักประวัติการคุยกับผู้ช่วย เลื่อนจากซ้าย ทับแถบพูดได้
                    Positioned(
                      left: 0.0,
                      top: 0.0,
                      bottom: 0.0,
                      width: 400.0,
                      child: IgnorePointer(
                        ignoring: !_chatOpen,
                        child: AnimatedSlide(
                          offset:
                              _chatOpen ? Offset.zero : const Offset(-1.0, 0.0),
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeInOutCubic,
                          child: _chatPanel(),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      );

  /// แถบบนของหน้ารายละเอียด
  ///
  /// ตามผัง 58:697 — ซ้ายสุดคือย้อนกลับ ตามด้วยแท็บ ขวาสุดคือบันทึก
  /// ชื่อผู้ป่วยอยู่กับแท็บ ไม่ต้องทำเป็นปุ่มย้อนกลับซ้อนอีกอันเหมือนเดิม
  /// แท็บแบบขีดเส้นใต้ ตามแบบที่ผู้ใช้ส่งมา — ไม่มีพื้นหลัง มีแค่เส้นใต้ตัวที่เลือก
  Widget _detailTabItem(int i) {
    final on = i == _detailTab;
    final hn = _caseP().hn;
    final dot =
        (i == 6 && _labNewOf(hn).isNotEmpty) || (i == 3 && _orderNewOf(hn));
    final item = _tabItemBody(i, on);
    if (!dot) return item;
    return Stack(clipBehavior: Clip.none, children: [
      item,
      Positioned(right: 3.0, top: 3.0, child: _newDot(8.0)),
    ]);
  }

  /// ปุ่ม "อื่น ๆ": เมนูแท็บรอง · อยู่แท็บรองอยู่ = ปุ่มนี้เป็นสีเลือก แสดงชื่อแท็บนั้น
  /// ลำดับของแท็บบนแถบ (แท็บในเมนู "อื่น ๆ" นับเป็นท้ายสุด)
  int _tabOrder(int i) {
    // เมนูย่อยเรียงต่อกันในกลุ่ม (คูณ 10 เผื่อลำดับย่อย)
    final lead = _railLead(i);
    final k = _barTabIdx.indexOf(lead);
    final sub = (_railSubs[lead] ?? const []).indexWhere((s) => s.$2 == i);
    return k >= 0
        ? k * 10 + math.max(sub, 0)
        : (_barTabIdx.length + _moreTabIdx.indexOf(i)) * 10;
  }

  Widget _moreTabItem() {
    final more = _moreTabIdx;
    final on = more.contains(_detailTab);
    return PopupMenuButton<int>(
      tooltip: 'แท็บอื่น ๆ',
      position: PopupMenuPosition.under,
      color: _panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      onSelected: (i) => setState(() {
        FocusManager.instance.primaryFocus?.unfocus();
        _tabDir = _tabOrder(i) >= _tabOrder(_detailTab) ? 1 : -1;
        _detailTab = i;
        _markSeen(_caseP().hn, i);
        _orderEditing = null;
      }),
      itemBuilder: (_) => [
        for (final i in more)
          PopupMenuItem<int>(
            value: i,
            height: 40.0,
            child: Text(_detailTabs[i],
                style: _t(12.0,
                    color: i == _detailTab ? _blue : _inkTitle,
                    weight:
                        i == _detailTab ? FontWeight.w700 : FontWeight.w500)),
          ),
      ],
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 30.0,
        padding: const EdgeInsets.symmetric(horizontal: 2.0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? _blue.withValues(alpha: 0.08) : null,
          borderRadius: BorderRadius.circular(100.0),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (on) ...[
              Text(_detailTabs[_detailTab],
                  maxLines: 1,
                  style: _t(11.0, color: _blue, weight: FontWeight.w700)),
              const SizedBox(width: 2.0),
              const Icon(Icons.expand_more_rounded, size: 15.0, color: _blue),
            ] else
              Text('อื่น ๆ',
                  style: _t(11.0, color: _ink2, weight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  Widget _tabItemBody(int i, bool on) {
    return _Press(
      child: GestureDetector(
        onTap: () => setState(() {
          FocusManager.instance.primaryFocus?.unfocus();
          _tabDir = _tabOrder(i) >= _tabOrder(_detailTab) ? 1 : -1;
          _detailTab = i;
          _markSeen(_caseP().hn, i);
          _orderEditing = null;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 30.0,
          padding: const EdgeInsets.symmetric(horizontal: 2.0),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            // Google style: แท็บที่เลือก = พื้นฟ้าอ่อน (tonal) ตัวกรมท่า
            color: on ? _blue.withValues(alpha: 0.08) : null,
            borderRadius: BorderRadius.circular(100.0),
          ),
          // เมนูเป็นข้อความทุกแท็บ · ที่เลือก = พื้นฟ้าอ่อน ตัวหนากรมท่า
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(_detailTabs[i],
                maxLines: 1,
                style: _t(11.0,
                    color: on ? _blue : _ink2,
                    weight: on ? FontWeight.w700 : FontWeight.w600)),
          ),
        ),
      ),
    );
  }

  /// ภาพรวมแบบ ClyHealth ใช้เมื่ออยู่แท็บภาพรวมในมุมมองภาพ
  bool get _clyOn => _detail && !_summaryOpen;

  List<Widget> _clyOverlays() {
    const bottom = 16.0;
    // แผงข้อมูลซ้าย · หุ่น + workflow ขวา (ox = ขอบซ้ายพื้นที่หุ่น)
    final ox = _clySceneX;
    final open = _speechOpen;
    // workflow กางได้ถึงขอบซ้ายแผงขวาเท่านั้น (เว้น 12) · แผงขวากว้างเท่าเดิม ไม่ถูกทับ
    // ใช้ความกว้างปลายทาง: แผงไม่ resize ทุกเฟรมระหว่างสัดส่วนซ้าย/ขวากำลังเลื่อน
    // แผง workflow กว้างเท่าตอนกางเสมอ (หุบ/กางใช้ความกว้างเดียวกัน ไม่กระโดด)
    final sw = MediaQuery.sizeOf(context).width;
    final wfW = sw * _wfSplit - 12.0;
    // ขอบขวาแผงซ้ายตอนหุบ (สัดส่วนที่ผู้ใช้ลากไว้)
    final oxClosed = sw * (1.0 - _clySplit);
    // เริ่มกาง/หุบเฟรมถัดไปหลังหน้ารีบิลด์เสร็จ: เฟรมที่กดแตะต้องสร้างทั้งหน้าใหม่ (หนัก ~100ms)
    // ถ้านาฬิกาแอนิเมชันเริ่มในเฟรมนั้น ช่วงแรกจะหายไปแล้วกระโดด · rebuild เฉพาะส่วนแอนิเมชัน
    if (_wfGo.value != open) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _wfGo.value = _speechOpen;
      });
    }
    return [
      // ป้ายบนหุ่นกลับมาหลังแผงหุบเสร็จ (ไม่โผล่ทับแผงที่กำลังหด)
      // ตำแหน่งจากฉากเปลี่ยน = rebuild แค่ชั้นป้ายนี้
      if (!open && !_wfShown && !_loading)
        Positioned.fill(
          child: ValueListenableBuilder(
            valueListenable: _hotspotsN,
            builder: (context, _, __) =>
                Stack(clipBehavior: Clip.none, children: _clyLabels()),
          ),
        ),
      // เมนูป้าย (toggle แยก PE · CC · DX) ใต้หุ่น
      if (!open && !_loading && _procSitePick == null)
        // ใต้หุ่น กึ่งกลางพื้นที่หุ่น (ระหว่างแผงซ้ายกับรางขวา)
        Positioned(
          left: _clySceneXTarget,
          right: 96.0,
          bottom: 20.0,
          child: Center(child: _bodyTagToggles()),
        ),
      // แชตบาร์ใบหม่อนใต้หุ่นย้ายไปเป็นปุ่มบนแถบหัว ข้างปุ่มบันทึกส่งต่อ (ผู้ใช้ 2026-12-22)
      // ปุ่มซูม +/- เอาออก: ซูมหุ่นด้วยการ pinch แทน
      // แผงข้อมูล (กระจก) ด้านซ้าย
      // ขอบเนื้อหาตรงกับปุ่มกลับบนหัวหน้า (14): แผง 2 + ขอบใน 12
      // key คงที่: ป้ายบนหุ่นหาย/โผล่ตอนกาง workflow ทำให้ลำดับลูกใน Stack เลื่อน
      // ไม่มี key = แผงถูกสร้างใหม่ เนื้อหาเล่น animation ปรากฏซ้ำ (กระตุก)
      Positioned(
        key: const ValueKey('cly-panel'),
        left: 2.0,
        // กว้างพอให้ยืดถึงขอบแผง workflow ที่หดแคบกว่าสัดส่วนตอนหุบ
        width: math.max(math.max(oxClosed, _clySceneXTarget), sw - wfW - 12.0) -
            2.0,
        // ขอบบนแถบแท็บตรงกับขอบบนแผง workflow / รางขั้นตอน (16)
        top: 16.0,
        bottom: bottom,
        // ขอบขวาแผงซ้ายถูก "ดัน" โดยขอบซ้ายของแผง workflow ที่กำลังกาง
        // ใช้ tween/curve/เวลาเดียวกับแผง workflow ขอบสองแผงจึงไปพร้อมกันพอดี
        child: _PagePart(
            dir: const Offset(-1.0, 0.0),
            detail: true,
            child: ValueListenableBuilder<bool>(
              valueListenable: _wfGo,
              builder: (context, go, _) => TweenAnimationBuilder<double>(
                tween: Tween(end: go ? 1.0 : 0.0),
                // กาง: ออกตัวเร็วแล้วค่อย ๆ เข้าที่ (emphasized decelerate) · หุบ: เร่งเข้าราง สั้นกว่า
                // (แผงซ้ายกับแผง workflow ใช้จังหวะเดียวกัน)
                duration: Duration(milliseconds: go ? 520 : 420),
                curve:
                    go ? const Cubic(0.05, 0.7, 0.1, 1.0) : Curves.easeInCubic,
                child: RepaintBoundary(child: _clyPanel()),
                builder: (context, v, panel) {
                  final wfLeft = sw - (_wfRailW + (wfW - _wfRailW) * v);
                  // กาง: ขอบขวาแผงซ้ายตามขอบแผง workflow เสมอ (ทั้งดันเข้าและยืดออก)
                  // ไม่เหลือช่องว่างตอนลากแผง workflow ให้แคบกว่าตอนหุบ
                  final edge = oxClosed + (wfLeft - 12.0 - oxClosed) * v;
                  // เนื้อหาจัดวางตามความกว้างจริงทุกเฟรม: หดไปพร้อมขอบ ไม่กระโดดไปขนาดปลายทางก่อน
                  // ระหว่างกาง/หุบ: จัดวางเนื้อหาครั้งเดียวที่ความกว้างกว้างสุดของสองฝั่ง แล้วตัดขอบตามจังหวะ
                  // (จัดวางใหม่ทุกเฟรม = แผงข้อมูลทั้งก้อน layout ใหม่ 30+ ครั้ง กระตุกกลางจังหวะ)
                  // จบจังหวะแล้วจึงจัดวางที่ความกว้างจริง
                  final wEnd = wfW > 0 ? (sw - wfW) - 12.0 : edge;
                  final wide = math.max(oxClosed, wEnd) - 2.0;
                  // โครง widget เดิมทุกสถานะ (เปลี่ยนแค่ความกว้างที่จัดวาง) ไม่งั้นเนื้อหาถูกสร้างใหม่ทั้งก้อน
                  final layW =
                      v > 0.0 && v < 1.0 ? wide : math.max(0.0, edge - 2.0);
                  return Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: math.max(0.0, edge - 2.0),
                      child: ClipRect(
                        child: OverflowBox(
                          alignment: Alignment.topLeft,
                          minWidth: layW,
                          maxWidth: layW,
                          child: panel,
                        ),
                      ),
                    ),
                  );
                },
              ),
            )),
      ),
      // ที่จับขอบซ้ายแผงขวา: ลากปรับความกว้าง · แตะสองครั้งกลับค่าเริ่ม
      Positioned(
        key: const ValueKey('cly-handle'),
        // ที่จับอยู่ระหว่างแผงข้อมูล (ซ้าย) กับหุ่น/workflow (ขวา) เสมอ
        left: ox - 2.0,
        width: 16.0,
        top: 16.0,
        bottom: bottom,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          // ลากปรับสัดส่วนซ้าย/ขวา: workflow ที่กางอยู่ยืดตามขอบแผงขวา
          onHorizontalDragUpdate: (d) => setState(() {
            // ลากไปขวา = แผงข้อมูลกว้างขึ้น พื้นที่หุ่นแคบลง
            final dx = d.delta.dx / MediaQuery.sizeOf(context).width;
            if (_speechOpen) {
              _wfSplit = (_wfSplit - dx).clamp(0.30, 0.55);
            } else {
              _clySplit = (_clySplit - dx).clamp(0.30, 0.55);
            }
          }),
          onDoubleTap: () =>
              setState(() => _speechOpen ? _wfSplit = 0.4 : _clySplit = 0.338),
          child: Center(
            child: Container(
              width: 5.0,
              height: 44.0,
              decoration: BoxDecoration(
                color: _g5,
                borderRadius: BorderRadius.circular(100.0),
              ),
            ),
          ),
        ),
      ),
      // ราง workflow: กดขั้นแล้วขยายต่อเนื่องจากรางเดิม (กว้าง + สูง) ทับหุ่น
      // วางท้ายสุดให้อยู่ชั้นบนแผงขวา
      // ปิดแล้วหุบกลับเป็นราง · เนื้อหาจัดวางเต็มขนาดตั้งแต่แรก ตัดขอบเอา
      // key คงที่: ป้ายบนหุ่นก่อนหน้านี้หาย/โผล่ตอนเปิดปิด ถ้าไม่มี key
      // Flutter จะจับคู่ element ผิดตัว animation เริ่มใหม่ที่ปลายทาง (ไม่ยืด)
      Positioned(
        key: const ValueKey('cly-workflow'),
        // ชิดขอบขวาจอ: รางอยู่ขอบขวา กางออกไปทางซ้ายจนถึงแผงข้อมูล
        right: 0.0,
        top: 16.0,
        bottom: bottom,
        // กางได้ถึงขอบแผงขวาเท่านั้น (ไม่ทับกัน)
        width: wfW,
        child: _PagePart(
            dir: const Offset(1.0, 0.0),
            detail: true,
            child: ValueListenableBuilder<bool>(
              valueListenable: _wfGo,
              builder: (context, go, _) => TweenAnimationBuilder<double>(
                tween: Tween(end: go ? 1.0 : 0.0),
                // กาง: ออกตัวเร็วแล้วค่อย ๆ เข้าที่ (emphasized decelerate) · หุบ: เร่งเข้าราง สั้นกว่า
                // (แผงซ้ายกับแผง workflow ใช้จังหวะเดียวกัน)
                duration: Duration(milliseconds: go ? 520 : 420),
                curve:
                    go ? const Cubic(0.05, 0.7, 0.1, 1.0) : Curves.easeInCubic,
                onEnd: () {
                  if (!_speechOpen && _wfShown) {
                    setState(() {
                      _wfShown = false;
                      _wfReady = false;
                    });
                  } else {
                    _wfMakeReady();
                  }
                },
                child: _wfShown || open
                    ? RepaintBoundary(child: _clyWorkflowOpen())
                    : null,
                builder: (context, v, panel) => LayoutBuilder(
                  builder: (context, box) {
                    final railH = math.min(_wfRailH, box.maxHeight);
                    final w = _wfRailW + (box.maxWidth - _wfRailW) * v;
                    final h = railH + (box.maxHeight - railH) * v;
                    // กันค้างที่โครง: กางเต็มแล้วแต่ยังไม่ใส่เนื้อหา (เช่นเปิดค้างมาก่อน)
                    if (v >= 1.0 && _speechOpen && !_wfReady) {
                      WidgetsBinding.instance
                          .addPostFrameCallback((_) => _wfMakeReady());
                    }
                    // รางหุบชิดขวาบน ตำแหน่งเดียวกับรางในแผงที่กางแล้ว (ไอคอนไม่กระโดด)
                    // รางอยู่ชั้นล่างทึบตลอด · การ์ดทึบยืด/หดจากมุมขวาบนทับราง
                    // ไม่จางข้ามกัน (เคยเห็นเงาซ้อนตอนใกล้หุบสุด) หดถึงขนาดรางแล้วการ์ดหายพอดี
                    // พื้นขาวของรางหุบ morph เป็นแท็บขาวของเมนูที่เลือก (ต่อกับแผงที่กาง)
                    // ตั้งต้น = ทั้งราง (มุมซ้ายโค้ง 20) · ปลายทาง = ช่องที่เลือก (มุมขวาโค้ง 16)
                    final railRect = Rect.fromLTWH(
                        box.maxWidth - _wfRailW, 0.0, _wfRailW, railH);
                    var selRect = railRect;
                    final selBox = _wfSelKey.currentContext?.findRenderObject()
                        as RenderBox?;
                    final me = context.findRenderObject() as RenderBox?;
                    if (selBox != null &&
                        me != null &&
                        selBox.attached &&
                        me.attached &&
                        selBox.hasSize) {
                      final o = selBox.localToGlobal(Offset.zero, ancestor: me);
                      selRect = o & selBox.size;
                    }
                    final mk = Curves.easeInOutCubic.transform(v);
                    final morph = Rect.lerp(railRect, selRect, mk)!;
                    return Stack(
                        alignment: Alignment.topRight,
                        clipBehavior: Clip.none,
                        children: [
                          // แผ่นขาวเดียวกับตัวแผง: มุมซ้ายราง = โค้งเฉพาะตอนแผงยังไม่แตะ
                          // มุมเว้า (fillet) ระหว่างแท็บกับแผงโตตามจังหวะ (ไม่โผล่ทีเดียวตอนจบ)
                          if (v < 1.0)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _WfTabMorph(
                                    rect: morph,
                                    left: 20.0 *
                                        (1 -
                                            ((w - _wfRailW) / 20.0)
                                                .clamp(0.0, 1.0)),
                                    right: 16.0 * mk,
                                    fillet:
                                        (w - _wfRailW) > 1.0 ? 16.0 * mk : 0.0,
                                    maxY: h,
                                  ),
                                ),
                              ),
                            ),
                          if (v < 1.0)
                            IgnorePointer(
                              ignoring: v > 0.0,
                              child: _MeasureSize(
                                onChange: (sz) {
                                  if ((sz.height - _wfRailH).abs() > 1.0) {
                                    setState(() => _wfRailH = sz.height);
                                  }
                                },
                                // รางหุบ (พื้นขาว) จางออกตามการกาง แทนที่จะหายทีเดียวตอนจบ
                                // ไอคอนสองรางตำแหน่งตรงกัน จางข้ามกันแล้วไม่เห็นซ้อน · พื้นค่อย ๆ เป็นเทา
                                // ไม่จาง (Opacity ทับฉาก 3D ที่เป็น WebView = iOS ต้องทำเลเยอร์เพิ่มทุกเฟรม → กระตุก)
                                // เริ่มกางแล้วซ่อนเลย: ไอคอนรางในแผงตำแหน่งตรงกันอยู่แล้ว
                                // ยังจัดวางไว้ (maintainSize) ให้วัดตำแหน่งช่องที่เลือกสำหรับ morph ได้
                                child: Visibility(
                                  visible: v <= 0.0,
                                  maintainSize: true,
                                  maintainAnimation: true,
                                  maintainState: true,
                                  // พยาบาลคัดกรอง = ดูอย่างเดียว ไม่มีเมนูขั้นงาน
                                  child: _viewOnly
                                      ? const SizedBox.shrink()
                                      : RepaintBoundary(child: _clyRail()),
                                ),
                              ),
                            ),
                          if (v > 0.0 && panel != null)
                            SizedBox(
                              width: w,
                              height: h,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20.0),
                                child: OverflowBox(
                                  alignment: Alignment.topRight,
                                  minWidth: box.maxWidth,
                                  maxWidth: box.maxWidth,
                                  minHeight: box.maxHeight,
                                  maxHeight: box.maxHeight,
                                  child: _WfProgress(v: v, child: panel),
                                ),
                              ),
                            ),
                        ]);
                  },
                ),
              ),
            )),
      ),
    ];
  }

  List<Widget> _detailOverlays() {
    final list = _detailOverlaysInner();
    // ปุ่มสลับวางกลางบนของพื้นที่ฉาก เฉพาะแท็บที่มีทั้งภาพและตาราง
    if (!_summaryOpen && !_speechOpen && _hasToggle && !_clyOn) {
      return [
        ...list,
        Positioned(
          top: 12.0,
          left: 0.0,
          right: 0.0,
          child: Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
            _viewToggle(),
            if (_detailTab == 0 && !_tableView) ...[
              const SizedBox(width: 8.0),
              _boardEditButton(),
              if (_boardEdit) _boardResetButton(),
            ],
          ])),
        ),
      ];
    }
    return list;
  }

  List<Widget> _detailOverlaysInner() {
    if (_summaryOpen) return _summaryOverlays();
    // โหลดอยู่ = โครงเดิม แต่ละแผงเป็น skeleton (หุ่น 3D ไม่ต้อง)
    if (_clyOn) return _clyOverlays();
    // โหมดพูดคงหน้าจอของแท็บเดิมไว้ (ไม่สลับเป็นแผงบริบท) orbit ลอยทับด้านล่าง
    if (_tableOnly || (_hasToggle && _tableView)) return _tableOverlays();
    if (_detailTab == 2) return _examOverlays();
    if (_detailTab == 8) return _kbOverlays();
    if (_detailTab == 3) {
      return [
        Positioned(left: 0.0, top: 0.0, bottom: 0.0, child: _orderLeft()),
        Positioned(right: 0.0, top: 0.0, bottom: 0.0, child: _orderRight()),
      ];
    }
    return [
      Positioned(
        left: 0.0,
        top: 0.0,
        bottom: 0.0,
        child: _loading ? _detailChartsSkeleton() : _boardColumn(0),
      ),
      if (!_loading)
        Positioned(
            left: _boardW[0], top: 0.0, bottom: 0.0, child: _boardColumn(1)),
      if (!_loading)
        Positioned(
            right: _boardW[3], top: 0.0, bottom: 0.0, child: _boardColumn(2)),
      Positioned(
        right: 0.0,
        top: 0.0,
        bottom: 0.0,
        child: _loading ? _detailFieldsSkeleton() : _boardColumn(3),
      ),
    ];
  }

  /// ปุ่มลัดในการ์ดผู้ป่วย
  /// เปิดหน้ารายละเอียดผู้ป่วย (เลือกแท็บได้)
  void _openDetail(_P p, {int tab = 0}) {
    // เข้าหน้าผู้ป่วย (จากหน้าเตียง/ภาพรวม) = แผง workflow เริ่มใหม่ทุกครั้ง แม้เป็นคนเดิมที่เพิ่งกดออกไป
    // หุบแผง · กลับขั้นแรกที่หน้าแนะนำ · ปิดหน้าพิมพ์/ฟอร์มย่อยที่ค้าง (ข้อมูลที่กรอกยังอยู่)
    _wfResetOpen();
    if (!_detail) _mciPtBack = null;
    setState(() {
      _detail = true;
      _detailTab = tab;
      _markSeen(p.hn, tab);
    });
    _prefetchReview();
    // แพ้ยา + โรคประจำตัว แสดงก่อนทุกครั้งที่เข้าหน้าผู้ป่วย
    _safetyBrief(p.hn);
    // เข้าหน้าผู้ป่วย: ข้อมูลอยู่ในเครื่องแล้ว ไม่โชว์ skeleton (จางเข้ามาพร้อมเนื้อหาจริง ไม่เด้งเปลี่ยนกลางทาง)
    _loadSeq++;
    _loading = false;
  }

  /// ล้างสถานะการเปิดของแผง workflow (ไม่แตะข้อมูลที่กรอก)
  void _wfResetOpen() {
    _drMenuForget();
    if (_wfText != null) _wfTextClose(null);
    // แผงส่งต่อ (F9) ค้างจากคนก่อน/รอบก่อน = ปิด (ไม่งั้นกดปุ่มบันทึกส่งต่อแล้วไปยืนยันทันที)
    _f9Open = false;
    _f9Page = 0;
    _f9Sent = null;
    _procSitePick = null;
    _agentGen++;
    _robot.stop();
    _accPaneDrop();
    _speechOpen = false;
    _wfReady = false;
    _summaryOpen = false;
    _speechStep = _firstStep;
    _uiIdx = 0;
    _formAt = 0;
    _soEdit = null;
    _soPickOpen = false;
    _soTplSheet = false;
    _soCartOpen = false;
    _orderEditing = null;
    _agentBusy = false;
    _agentStatus = '';
    _agentChoices = null;
    // Observe: หน้าย่อยที่เปิดค้าง (กิจกรรม ข้อวินิจฉัย สรุป) กลับหน้าแรก
    for (final d in _obsDrafts.values) {
      d.vsRestoreOnLeave();
    }
    _ndxOpen = null;
    _obsRailSub.value = 0;
  }

  // ---------------------------------------------------------------- รายชื่อ
  /// เข้าหน้ารายละเอียดของผู้ป่วยคนนี้ทันที (จากหมุดข้างแถบหรือรายชื่อในแผง)
  /// ล้างข้อมูลการพูดของคนไข้คนก่อน (ฟอร์ม ข้อความ ประวัติคุย การ์ดผู้ช่วย)
  void _resetSpeechCase() {
    _accPaneDrop();
    _hpiManual = true;
    _peTplUsed = null;
    _peScope = null;
    for (final m in _filled) {
      m.clear();
    }
    for (var i = 0; i < _transcripts.length; i++) {
      _transcripts[i] = '';
      _utter[i].clear();
    }
    _glow = const {};
    _speechDone.clear();
    _sbarAi = null;
    _speechStep = _firstStep;
    _chatLog.clear();
    _reviewJson = null;
    _reviewClips = null;
    _reviewJob = null;
    _uiIdx = 0;
    _formAt = 0;
    _orderPick.clear();
    _uiTicks.clear();
    _lastFilled = const [];
    _allergyWarn = null;
    _agentChoices = null;
  }

  /// พยาบาลเมนูของแพทย์: ลืมแพทย์ผู้สั่ง/เวลาที่เลือกไว้เมื่อออกจากเคส
  /// (เข้าเคสใดก็ตาม = ออกจากเคสก่อนหน้า · เข้าใหม่ = เลือกแพทย์ใหม่ ผู้ใช้ 2026-12-16 "ลืมเมื่อออกจากเคสนั้น")
  void _drMenuForget() {
    _soOrderBy.clear();
    _soOrderAt.clear();
  }

  void _openPatient(_P p) {
    _drMenuForget();
    _mciPtBack = null;
    if (_speechOpen) _closeSpeech();
    _vsPick.clear();
    // เคสที่ยังไม่เคยสั่ง Order Set (mock): เปิดเคสแล้วเริ่มจากใบเปล่า
    if (_soNoOrderYet(p.hn) && !_soSetPicked.contains(p.hn)) {
      _orderPicked.clear();
      _soPnPick.clear();
      _soTick.clear();
    }
    setState(() {
      _open = _Phase.of(p.stage);
      _sceneHn = p.hn;
      _zoom = null;
      _summaryOpen = false;
      _timelineOpen = false;
      _detail = true;
      // ออกจากภาพรวมไปหน้าผู้ป่วย = ปิดการ์ดงานที่กางในตารางงาน (กลับมาแล้วไม่ค้าง)
      _tlReset();
    });
    _prefetchReview();
    _safetyBrief(p.hn);
    // เข้าหน้าผู้ป่วย: ข้อมูลอยู่ในเครื่องแล้ว ไม่โชว์ skeleton (จางเข้ามาพร้อมเนื้อหาจริง ไม่เด้งเปลี่ยนกลางทาง)
    _loadSeq++;
    _loading = false;
  }
}
