// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

/// แท็บที่เลือกในการ์ดคำสั่งแพทย์ (bento): true = Fast track
bool _bentoFastTab = false;

/// มือถือ: เมนูโปรด (สูงสุด 5) แยกตามบทบาท · จำในเครื่อง (ผู้ใช้ 2026-12-11 "เพิ่มเมนูโปรดได้ 5 เมนู และเรียงเป็น bento")
/// null = ยังไม่โหลด/ยังไม่เคยตั้ง (ใช้ค่าเริ่มของบทบาท)
final Map<String, List<int>> _ptMenuFavs = {};
final Set<String> _ptMenuFavsLoaded = {};
const int _ptMenuFavMax = 5;

/// การ์ดคำสั่งแพทย์ในภาพรวม (AI Overview แตะแล้วเลื่อนมาหา)
final GlobalKey _bentoTasksKey = GlobalKey();

/// การ์ดสัญญาณชีพในภาพรวม: วัดความสูงไว้คำนวณจังหวะยุบเป็นแถบด้านบน
final GlobalKey _vsCardKey = GlobalKey();

/// ความคืบหน้าการยุบการ์ดสัญญาณชีพเป็นแถบติดด้านบน (0 = การ์ดเต็ม · 1 = แถบเต็ม)
final ValueNotifier<double> _vsPinT = ValueNotifier(0.0);

/// แฟ้มที่เลือกในเมนู Fast track (หน้ารายละเอียด)
String _ftTabSel = '';

/// KPI ที่กางคำอธิบายอยู่ในลู่เวลา (ชื่อ KPI)
String? _ftKpiOpen;

/// สีชุด Fast track: แดงเร่งด่วน (แยกจากแดงค่าผิดปกติทั่วไป)
const _ftRed = Color(0xFFD93025);
const _ftRedDeep = Color(0xFFA50E0E);
const _ftRedSoft = Color(0xFFFCE8E6);

// ------------------------------------------------ แท็บภาพรวมแบบ bento
// ขนาดช่องตามความสำคัญข้างเตียง: V/S เต็มแถว · CC/HPI ใหญ่ + ช่องเล็ก
// (งานติดตาม · X-ray · วินิจฉัย) · Lab เต็มแถว · แผน + ทางลัด EMR/Progress note

extension _FeaturesPatientOverviewBentoPart on _ErFlowHomeWidgetState {
  /// เรียงผล lab อัตโนมัติ: ผิดปกติก่อน → ตัวเลขปกติ → ข้อความ → รูป
  /// (คงลำดับเดิมในกลุ่มเดียวกัน) · eGFR อยู่หัวเสมอเมื่อเปิด profile ไต
  List<ErLab> _sortLabs(List<ErLab> labs) {
    int rank(ErLab l) => l.name == 'eGFR'
        ? -1
        : l.abnormal
            ? 0
            : l.isNumeric
                ? 1
                : (l.type == ErLabType.image ? 3 : 2);
    return [
      for (final r in [-1, 0, 1, 2, 3])
        for (final l in labs)
          if (rank(l) == r) l
    ];
  }

  /// แผงขวาของแท็บภาพรวม: การ์ดเรียงแถวเดียวเต็มความกว้าง
  /// เลื่อนลงจนการ์ดสัญญาณชีพใกล้พ้นจอ = ยุบเป็นแถบค่าแถวเดียวติดด้านบน (แบบ sliver header)
  Widget _clyBento() => LayoutBuilder(builder: (context, box) {
        // ขอบล่างการ์ดสัญญาณชีพ (พิกัดเลื่อน) ผ่านแถบด้านบน = แถบค่อย ๆ ขึ้นมาแทน
        void pin(double px) {
          // มือถือ: สัญญาณชีพอยู่แท็บของตัวเองแล้ว ไม่มีแถบค่าติดบน
          if (_ptPhone) return;
          // ยังไม่เคยวัด = ไม่มีค่าให้ติดบน (เดิมเป็นกล่องว่าง)
          if (_case.times.isEmpty) {
            if (_vsPinT.value != 0.0) _vsPinT.value = 0.0;
            return;
          }
          final ro = _vsCardKey.currentContext?.findRenderObject();
          final h = ro is RenderBox && ro.hasSize ? ro.size.height : 600.0;
          final t = ((px - (12.0 + h - 84.0)) / 40.0).clamp(0.0, 1.0);
          if (t != _vsPinT.value) _vsPinT.value = t;
        }

        // มือถือ: การ์ดมีกรอบเว้นขอบจอ 16 (ผู้ใช้ 2026-12-08 "ชิดขอบไปหมด") · สัญญาณชีพไม่มีกรอบ ชิดขอบได้
        Widget _bentoSide(Widget w) => _ptPhone
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0), child: w)
            : w;
        return NotificationListener<Notification>(
          onNotification: (n) {
            // เลื่อน + โหลดหน้าใหม่ (เปลี่ยนผู้ป่วย/เมตริกเปลี่ยน) = คำนวณใหม่ ไม่ค้างค่ารอบก่อน
            if (n is ScrollUpdateNotification &&
                n.depth == 0 &&
                n.metrics.axis == Axis.vertical) {
              pin(n.metrics.pixels);
            } else if (n is ScrollMetricsNotification &&
                n.depth == 0 &&
                n.metrics.axis == Axis.vertical) {
              pin(n.metrics.pixels);
            }
            return false;
          },
          child: Stack(children: [
            // มือถือ: พื้นเทาอ่อน การ์ดขาวลอย แยกหัวข้อชัด (ผู้ใช้ 2026-12-09 ข้อ 1)
            ListView(
              // มือถือ: ไม่เว้นขอบนอก ให้เนื้อหาในการ์ดห่างขอบจอ 16 (ขอบในการ์ด) · ล่างเว้นปุ่มลอยบันทึกการตรวจ
              // (ผู้ใช้ 2026-12-08 "content ในการ์ดห่างจากขอบจอ 16")
              // ล่าง = พ้นแถบปุ่มลอย (สูง 48 + ห่างขอบล่าง 12 + ขอบเครื่อง) + 12 ไม่มีพื้นที่ว่างเกิน
              // (bottom padding principle ผู้ใช้ 2026-12-08: การ์ดสุดท้ายไม่ถูกปุ่มบัง)
              // ไม่มีแฟ้มแท็บ: บนไม่เว้น (ช่อง 10 ใต้ส่วนสัญญาณชีพพอ) ผู้ใช้ 2026-12-09
              padding: _ptPhone
                  ? EdgeInsets.fromLTRB(0.0, _ptFolderTabs ? 12.0 : 0.0, 0.0,
                      48.0 + 12.0 + MediaQuery.paddingOf(context).bottom + 12.0)
                  : const EdgeInsets.all(12.0),
              // สร้างการ์ดทั้งหน้าไว้ (หน้ายาวไม่กี่จอ): ลิงก์ใน AI Overview เลื่อนไปหาการ์ดคำสั่งได้
              cacheExtent: 4000.0,
              children: _appearAll([
                // มือถือ: สัญญาณชีพย้ายไปแท็บของตัวเอง (ผู้ใช้ 2026-12-09)
                if (!_ptPhone) ...[
                  KeyedSubtree(key: _vsCardKey, child: _clyVitals()),
                  const SizedBox(height: 10.0),
                ],
                // แบนเนอร์ AI อยู่ใต้สัญญาณชีพ (สัญญาณชีพขึ้นก่อนเป็นอย่างแรกของหน้า)
                // มือถือ: ปุ่มขอสรุป AI อยู่ปุ่มขวาสุดของการ์ดโปรไฟล์ (ผู้ใช้ 2026-12-09)
                // ยังไม่ได้ขอ = ไม่แสดงแบนเนอร์ · ขอแล้ว = การ์ดสรุปขึ้นตรงนี้
                // มือถือ: ไม่แสดง AI Overview ไปก่อน (ผู้ใช้ 2026-12-09)
                if (ErAi.can(ErAiPart.overview) && !_ptPhone) ...[
                  _bentoSide(_aiOverview()),
                  const SizedBox(height: 10.0),
                ],
                // มือถือ: การ์ดเนื้อหาเป็นกองการ์ดซ้อนแบบของเรา แตะแล้วค่อยกาง (ผู้ใช้ 2026-12-09)
                if (_ptPhone) _ptStack(),
                // fast track ที่เปิดอยู่ (ไม่มี = ไม่แสดงช่องนี้)
                if (!_ptPhone && _ftOf(_caseP().hn).isNotEmpty) ...[
                  _bentoSide(_bentoFastTrack()),
                  const SizedBox(height: 10.0),
                ],
                // แถวเดียวทุกความกว้าง (ไม่แบ่งสองคอลัมน์): อาการ → คำสั่งแพทย์ → ผลแล็บ → X-ray → วินิจฉัย
                if (!_ptPhone) ...[
                  _bentoSide(_clyCc()),
                  const SizedBox(height: 10.0),
                  _bentoSide(_bentoTasks()),
                  const SizedBox(height: 10.0),
                  _bentoSide(_clyLabs()),
                  const SizedBox(height: 10.0),
                  _bentoSide(_bentoXray()),
                  const SizedBox(height: 10.0),
                  _bentoSide(_bentoDx()),
                ],
              ]),
            ),
            // แถบสัญญาณชีพที่ยุบแล้ว: ติดด้านบน ลอยเหนือเนื้อหา · แตะ = เลื่อนกลับไปการ์ดเต็ม
            // แถบทึบเสมอ: เลื่อนลงมาจากขอบบนตามระยะเลื่อน (ไม่จางโปร่งจนเห็นการ์ดข้างใต้)
            Positioned(
              top: 0.0,
              left: 0.0,
              right: 0.0,
              child: ValueListenableBuilder<double>(
                valueListenable: _vsPinT,
                builder: (context, t, _) => t <= 0.0
                    ? const SizedBox.shrink()
                    : IgnorePointer(
                        ignoring: t < 0.6,
                        child: Transform.translate(
                          offset: Offset(0.0, -80.0 * (1.0 - t)),
                          // floating: ไม่มีพื้นทึบตัดเนื้อหา · พื้นไล่จากสีแผงที่ขอบบนจางจนใสใต้แถบ
                          // (แบบ footer ลอยของ workflow) เนื้อหาที่เลื่อนผ่านหายเข้าไปนุ่ม ๆ ไม่เห็นรอยตัด
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white,
                                  Colors.white.withValues(alpha: 0.85),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                                stops: const [0.0, 0.55, 1.0],
                              ),
                            ),
                            padding: const EdgeInsets.fromLTRB(
                                12.0, 8.0, 12.0, 22.0),
                            // เลื่อนลงจนสุด (เข้าที่) = เล่น motion dock ครั้งหนึ่ง
                            child:
                                _VsDock(docked: t >= 0.999, builder: _vsPinBar),
                          ),
                        ),
                      ),
              ),
            ),
          ]),
        );
      });

  /// ช่อง bento Fast track: แฟ้มละช่อง · เวลาตั้งแต่เปิด · บันทึกแล้วกี่จุด
  /// จุดถัดไปที่ต้องบันทึก + เป้า (เกินเป้า = แดง) · แตะ = แท็บ Fast track ในการ์ดคำสั่ง
  /// ชื่อแท็บ: แท็บ Fast track มีสายฟ้านำหน้า และเป็นสีแดงเสมอ
  Widget _ftTabLabel(String label, int n, bool on, bool fast, double size) {
    final c = fast ? _ftRed : (on ? _blue : _ink2);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (fast) ...[
        Icon(Icons.bolt_rounded, size: size + 4.0, color: c),
        const SizedBox(width: 2.0),
      ],
      Text('$label  $n',
          style: _t(size,
              color: c,
              weight: on || fast ? FontWeight.w700 : FontWeight.w500)),
    ]);
  }

  /// แท็บ Fast track: แฟ้มละการ์ด = หัว (ไอคอน ชื่อ เวลาเปิด นาฬิกา)
  /// + เป้าหมายเวลา (KPI) พร้อมสถานะ + รายการบันทึกเวลา (แตะแถว = บันทึก)
  Widget _ftTabBody() {
    final hn = _caseP().hn;
    final open = _ftOf(hn).entries.toList();
    final tasks = _fastTasks(hn);
    final now = DateTime.now();
    if (open.isEmpty) {
      // empty state แบบหน้าอื่นในแผงซ้าย (ภาพนาฬิกาจับเวลาโทนเทา)
      return _clyInfoPage(
          'Fast track', 'ติดตามเวลาสำคัญตามเป้าการรักษา', 'ft', const [],
          heroArt: const SizedBox(
              width: 100.0, height: 110.0, child: _StopwatchHero()),
          empty: true,
          emptyTitle: 'เคสนี้ยังไม่ได้เปิด Fast track',
          emptySub: 'เปิด Fast track ได้ที่จุดคัดกรอง\nเวลาสำคัญจะแสดงที่นี่');
    }
    String hm(int m) => m >= 60
        ? '${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')} ชม.'
        : '$m นาที';

    Widget card(ErFastTrack t, DateTime since) {
      final mine = [
        for (final x in tasks)
          if (x.detail.startsWith(t.name)) x
      ];
      final done = mine.where((x) => _isDone(x.title)).length;
      // เวลาของจุดหนึ่ง: มาถึง ER = เวลาเปิดแฟ้ม · อื่น ๆ = เวลาที่บันทึก
      DateTime? timeOf(String id) {
        if (id == erFtDoor.id) return since;
        final it = t.items.where((i) => i.id == id).firstOrNull;
        if (it == null) return null;
        return _taskDoneAt[it.label] ?? _taskDoneAt['${it.label} (${t.name})'];
      }

      String nameOf(String id) => id == erFtDoor.id
          ? 'มาถึง'
          : t.items.where((i) => i.id == id).firstOrNull?.label ?? id;

      final crit = _ftCriteria[hn]?[t.id] ?? const <String>[];
      // มือถือ: การ์ดขาวไม่มีเส้นขอบ บนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15 "FFFFFF as surface")
      Widget section(String title, String sub, Widget child) => _ptPhone
          ? Container(
              margin: const EdgeInsets.only(top: 12.0),
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 6.0),
              decoration: BoxDecoration(
                  color: _panel, borderRadius: BorderRadius.circular(16.0)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(title,
                            style: _t(17.0,
                                color: _inkTitle, weight: FontWeight.w500)),
                      ),
                      Text(sub,
                          style:
                              _t(12.5, color: _ink3, weight: FontWeight.w500)),
                    ]),
                    const SizedBox(height: 4.0),
                    child,
                  ]),
            )
          : Container(
              padding: const EdgeInsets.fromLTRB(20.0, 14.0, 16.0, 16.0),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(title,
                            style: _t(16.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                      ),
                      Text(sub,
                          style:
                              _t(12.5, color: _ink3, weight: FontWeight.w500)),
                    ]),
                    const SizedBox(height: 12.0),
                    child,
                  ]),
            );
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // เหตุผลที่เปิดแฟ้ม (เกณฑ์จากหน้าคัดกรอง)
        Text(
            crit.isEmpty
                ? 'เข้าเกณฑ์: ไม่ได้ระบุ'
                : 'เข้าเกณฑ์: ${crit.join(', ')}',
            style: _t(13.0,
                color: crit.isEmpty ? _ink3 : _ftRedDeep,
                weight: FontWeight.w600)),
        const SizedBox(height: 12.0),
        if (t.kpis.isNotEmpty) ...[
          section(
              'เป้าหมายเวลา (KPI)',
              'เปิดมาแล้ว ${hm(now.difference(since).inMinutes)}',
              _ftKpiChart(t, since, timeOf, nameOf, now)),
          const SizedBox(height: 12.0),
        ],
        section(
            'บันทึกเวลา',
            'บันทึกแล้ว $done จาก ${mine.length} จุด',
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (i, x) in mine.indexed)
                _taskCheckRow(x, first: i == 0, inset: 0.0, icon: true)
            ])),
      ]);
    }

    // แท็บ Google ต่อแฟ้ม (แบบหน้ากิจกรรมพยาบาล) · หัวหน้า/รูป ใช้ _clyInfoPage
    final ids = [
      for (final e in open)
        if (erFastTrackById(e.key) != null) e.key
    ];
    if (!ids.contains(_ftTabSel)) _ftTabSel = ids.first;
    Widget tab(String id) {
      final on = _ftTabSel == id;
      // มือถือ: แท็บแบบ CC/HPI ทุกจุด (ผู้ใช้ 2026-12-14 "tabbar for mobile principal จำไว้เลย")
      // ชื่อ 15 เข้ม/เทา · เส้นกรมท่า 2.5 เต็มกว้างแท็บ · สูง 48
      if (_ptPhone) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            setState(() => _ftTabSel = id);
          },
          child: SizedBox(
            height: 48.0,
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(erFastTrackById(id)!.name,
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
            setState(() => _ftTabSel = id);
          },
          child: IntrinsicWidth(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 9.0),
                    child: Text(erFastTrackById(id)!.name,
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

    final sel = open.firstWhere((e) => e.key == _ftTabSel);
    return _clyInfoPage(
      'Fast track',
      'ติดตามเวลาสำคัญตามเป้าการรักษา',
      'ft',
      const [],
      by: 'พยาบาลคัดกรอง',
      at: _taskClock(sel.value),
      heroArt:
          const SizedBox(width: 100.0, height: 110.0, child: _StopwatchHero()),
      // มือถือ: แท็บเต็มกว้างแบ่งเท่ากันแบบหน้า CC/HPI (ชดเชยขอบซ้าย 16 ของแถบ)
      below: _ptPhone
          ? Transform.translate(
              offset: const Offset(-16.0, 0.0),
              child: SizedBox(
                width: MediaQuery.sizeOf(context).width,
                child:
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (final id in ids) Expanded(child: tab(id)),
                ]),
              ),
            )
          : Transform.translate(
              offset: const Offset(-12.0, 0.0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [for (final id in ids) tab(id)]),
              ),
            ),
      extra: [
        KeyedSubtree(
            key: ValueKey('ft-$_ftTabSel'),
            child: card(erFastTrackById(_ftTabSel)!, sel.value)),
      ],
    );
  }

  /// เป้าหมายเวลาแบบลู่เวลา (แกนนาฬิกาจริงร่วมกันทุกแถว) อ่านง่าย:
  /// ซ้าย = ชื่อ KPI + วัดจากไหนถึงไหน · กลาง = แถบเวลา · ขวา = ผลเป็นคำพูด
  /// แถบ: เทา = ช่วงที่ยังทันเป้า (ปลายมีธง) · สีเต็ม = เวลาที่ใช้จริง
  /// น้ำเงิน = กำลังนับ · เขียว = เสร็จทันเป้า · แดง = เกินเป้า
  Widget _ftKpiChart(
      ErFastTrack t,
      DateTime since,
      DateTime? Function(String) timeOf,
      String Function(String) nameOf,
      DateTime now) {
    final lanes = [
      for (final k in t.kpis)
        if (!k.before) (k, timeOf(k.from), timeOf(k.to))
    ];
    // แกนเวลา: ตั้งแต่เหตุการณ์แรกสุดถึงตอนนี้/ธงไกลสุด
    var lo = since, hi = now;
    for (final (k, a, b) in lanes) {
      if (a != null && a.isBefore(lo)) lo = a;
      if (b != null && b.isBefore(lo)) lo = b;
      if (a != null && k.maxMin != null) {
        final g = a.add(Duration(minutes: k.maxMin!));
        if (g.isAfter(hi)) hi = g;
      }
    }
    final span = math.max(30.0, hi.difference(lo).inSeconds / 60.0 * 1.06);
    double at(DateTime d) => d.difference(lo).inSeconds / 60.0;
    // ขีดแกนเป็นเวลานาฬิกาจริง: ระยะขีดขยายตามช่วงเวลาและความกว้างแกน (ขีดห่าง ≥ 70px)
    // (แฟ้มเปิดนานหลายวัน ขีดทุกชั่วโมง = ป้ายซ้อนกันเป็นแถบ) · ≥ 1 วัน ป้ายเป็นวันที่
    const steps = [15, 30, 60, 120, 180, 360, 720, 1440, 2880, 10080];
    List<DateTime> ticksFor(int step) {
      final midnight = DateTime(lo.year, lo.month, lo.day);
      final first = midnight.add(Duration(
          minutes: (lo.difference(midnight).inMinutes ~/ step + 1) * step));
      return [
        for (var d = first; at(d) <= span; d = d.add(Duration(minutes: step))) d
      ];
    }

    (String, Color) verdict(ErFtKpi k, DateTime? a, DateTime? b) {
      if (a == null) return ('รอ${nameOf(k.from)}', _ink3);
      if (b != null && b.isBefore(a)) return ('เวลาไม่ต่อเนื่อง', _ftRed);
      final m = (b ?? now).difference(a).inMinutes;
      final max = k.maxMin;
      if (max == null)
        return (b == null ? 'นับอยู่ $m นาที' : 'ใช้ $m นาที', _ink2);
      if (m > max) return ('เกินเป้า ${m - max} นาที', _ftRed);
      if (b != null) return ('ทันเป้า ใช้ $m นาที', _green);
      return ('เหลือ ${max - m} นาที', _blue);
    }

    int rank((ErFtKpi, DateTime?, DateTime?) l) {
      final (k, a, b) = l;
      if (a == null) return 3;
      final m = (b ?? now).difference(a).inMinutes;
      if (k.maxMin != null && m > k.maxMin! && !(b != null && b.isBefore(a))) {
        return 0;
      }
      return b == null ? 1 : 2;
    }

    // ตัวชี้วัดหลักของแต่ละโรค (แสดงเด่นบนสุด) · STEMI: ยาละลายลิ่มเลือด + บอลลูน
    const primaryKpi = {
      'stemi': {'Door-to-needle', 'Door-to-balloon'},
    };
    bool prim(ErFtKpi k) => primaryKpi[t.id]?.contains(k.label) ?? false;
    // ตัวชี้วัดหลักขึ้นก่อนเสมอ แล้วค่อยเรียงตามสถานะ (เกินเป้า → กำลังนับ → เสร็จ → รอ)
    lanes.sort((x, y) => prim(x.$1) != prim(y.$1)
        ? (prim(x.$1) ? -1 : 1)
        : rank(x).compareTo(rank(y)));
    final nPrimary = lanes.where((l) => prim(l.$1)).length;
    const labelW = 190.0, resultW = 120.0;
    // คำอธิบายเมื่อกดแถว: วัดอะไร เริ่ม/จบกี่โมง ต้องเสร็จภายในกี่โมง ผล และที่มา
    Widget detail(ErFtKpi k, DateTime? a, DateTime? b, String v, Color c) {
      final bad = a != null && b != null && b.isBefore(a);
      final due = a == null || k.maxMin == null
          ? null
          : a.add(Duration(minutes: k.maxMin!));
      Widget kv(String key, String val, [Color? col]) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 3.0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: _ptPhone ? 96.0 : 120.0,
                child: Text(key,
                    style: _t(12.5, color: _ink2, weight: FontWeight.w500)),
              ),
              Expanded(
                child: Text(val,
                    style: _t(13.0,
                        color: col ?? _inkTitle, weight: FontWeight.w600)),
              ),
            ]),
          );
      return Container(
        margin: const EdgeInsets.only(bottom: 10.0),
        padding: const EdgeInsets.fromLTRB(14.0, 10.0, 14.0, 10.0),
        decoration: BoxDecoration(
          color: _panelSoft,
          borderRadius: BorderRadius.circular(8.0),
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // ประโยคอธิบาย | อ้างอิงเล็ก ๆ มุมขวาบน (FYI)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Text(
                  'วัดเวลาตั้งแต่${nameOf(k.from)} จนถึง${nameOf(k.to)}'
                  '${k.maxMin == null ? ' (ติดตามอย่างเดียว ไม่มีเป้า)' : ' ควรไม่เกิน ${k.maxMin} นาที'}',
                  style: _t(13.0, color: _inkTitle, weight: FontWeight.w600)),
            ),
            if (!_ptPhone) ...[
              const SizedBox(width: 12.0),
              Text('อ้างอิง: ${k.source}',
                  style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
            ],
          ]),
          if (_ptPhone)
            Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Text('อ้างอิง: ${k.source}',
                  style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
            ),
          const SizedBox(height: 6.0),
          // คีย์สั้น ชื่อเหตุการณ์ไปอยู่ฝั่งค่า (ไม่ตัดบรรทัด)
          kv('เริ่มนับ',
              '${nameOf(k.from)}  ${a == null ? 'ยังไม่บันทึก' : _taskClock(a)}'),
          kv('ปลายทาง',
              '${nameOf(k.to)}  ${b == null ? 'ยังไม่บันทึก' : _taskClock(b)}'),
          if (due != null && b == null)
            kv('ต้องเสร็จภายใน', _taskClock(due),
                now.isAfter(due) ? _ftRed : _blue),
          kv('ผล', bad ? 'เวลาปลายทางมาก่อนเวลาเริ่ม ตรวจสอบเวลาที่บันทึก' : v,
              c),
        ]),
      );
    }

    Widget lane((ErFtKpi, DateTime?, DateTime?) l) {
      final (k, a, b) = l;
      final (v, c) = verdict(k, a, b);
      final bad = a != null && b != null && b.isBefore(a);
      final open = _ftKpiOpen == k.label;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _ftKpiOpen = open ? null : k.label);
          },
          child: Container(
            height: prim(k) ? 62.0 : 52.0,
            // ตัวชี้วัดหลัก: พื้นฟ้าจาง + ชื่อใหญ่หนา (เน้นจุดเดียว ไม่ใส่ป้ายเพิ่ม)
            decoration: prim(k)
                ? BoxDecoration(
                    color: _blue.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10.0),
                  )
                : null,
            padding: EdgeInsets.only(left: prim(k) ? 8.0 : 0.0),
            margin: EdgeInsets.symmetric(vertical: prim(k) ? 3.0 : 0.0),
            child: Row(children: [
              SizedBox(
                width: prim(k) ? labelW - 8.0 : labelW,
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ชื่อ KPI + เป้า (เป้าตัวเล็กสีรอง ไม่ให้ชื่อตัวใหญ่ล้น)
                      Text.rich(
                          TextSpan(text: k.label, children: [
                            if (k.maxMin != null)
                              TextSpan(
                                  text: '  ≤ ${k.maxMin} นาที',
                                  style: _t(12.0,
                                      color: _ink2, weight: FontWeight.w500)),
                          ]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(prim(k) ? 15.0 : 13.5,
                              color: _inkTitle,
                              weight:
                                  prim(k) ? FontWeight.w700 : FontWeight.w600)),
                      Text('${nameOf(k.from)} ถึง ${nameOf(k.to)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              _t(11.5, color: _ink3, weight: FontWeight.w500)),
                    ]),
              ),
              Expanded(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _FtLanePainter(
                    span: span,
                    now: at(now),
                    start: a == null || bad ? null : at(a),
                    end: b == null || bad ? null : at(b),
                    target: k.maxMin?.toDouble(),
                  ),
                ),
              ),
              SizedBox(
                width: resultW,
                child: Text(v,
                    textAlign: TextAlign.right,
                    maxLines: 2,
                    style: _t(prim(k) ? 14.5 : 13.0,
                        color: c, weight: FontWeight.w700)),
              ),
              AnimatedRotation(
                turns: open ? 0.5 : 0.0,
                duration: const Duration(milliseconds: 220),
                child: const Icon(Icons.expand_more_rounded,
                    size: 20.0, color: _ink3),
              ),
            ]),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: open
              ? detail(k, a, b, v, c)
              : const SizedBox(width: double.infinity),
        ),
      ]);
    }

    // มือถือ: ไม่มีลู่เวลา (แคบเกิน ล้นจอ) = รายการทีละแถว ชื่อ + ช่วงวัด ซ้าย · ผลเป็นคำพูดขวา
    // + แถบบางใต้แถว (ใช้ไปเท่าไรของเป้า) สีตามสถานะ · แตะ = รายละเอียดแบบเดิม
    // ผู้ใช้ 2026-12-14 "apply mobile responsive principal"
    if (_ptPhone) {
      Widget pLane((ErFtKpi, DateTime?, DateTime?) l) {
        final (k, a, b) = l;
        final (v, c) = verdict(k, a, b);
        final bad = a != null && b != null && b.isBefore(a);
        final open = _ftKpiOpen == k.label;
        final used = a == null ? 0 : (b ?? now).difference(a).inMinutes;
        final max = k.maxMin;
        final frac = a == null || bad || max == null
            ? null
            : (used / max).clamp(0.0, 1.0);
        final barC = used > (max ?? 1 << 30)
            ? _ftRed
            : b != null
                ? _green
                : _blue;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _ftKpiOpen = open ? null : k.label);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12.0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text.rich(
                                      TextSpan(text: k.label, children: [
                                        if (max != null)
                                          TextSpan(
                                              text: '  ≤ $max นาที',
                                              style: _t(12.5,
                                                  color: _ink3,
                                                  weight: FontWeight.w500)),
                                      ]),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(15.0,
                                          color: _inkTitle,
                                          weight: FontWeight.w500)),
                                  const SizedBox(height: 2.0),
                                  Text('${nameOf(k.from)} ถึง ${nameOf(k.to)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(12.5,
                                          color: _ink3,
                                          weight: FontWeight.w500)),
                                ]),
                          ),
                          const SizedBox(width: 12.0),
                          Text(v,
                              textAlign: TextAlign.right,
                              style:
                                  _t(13.5, color: c, weight: FontWeight.w500)),
                          const SizedBox(width: 4.0),
                          AnimatedRotation(
                            turns: open ? 0.5 : 0.0,
                            duration: const Duration(milliseconds: 220),
                            child: const Icon(Icons.expand_more_rounded,
                                size: 20.0, color: _ink3),
                          ),
                        ]),
                        if (frac != null) ...[
                          const SizedBox(height: 10.0),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(100.0),
                            child: LinearProgressIndicator(
                              value: frac,
                              minHeight: 4.0,
                              backgroundColor: const Color(0xFFE6EAF2),
                              color: barC,
                            ),
                          ),
                        ],
                      ]),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: open
                    ? detail(k, a, b, v, c)
                    : const SizedBox(width: double.infinity),
              ),
            ]);
      }

      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, l) in lanes.indexed) ...[
          if (nPrimary > 0 && i == nPrimary)
            Padding(
              padding: const EdgeInsets.only(top: 12.0, bottom: 2.0),
              child: Text('ตัวชี้วัดอื่น',
                  style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
            )
          else if (i > 0)
            const Divider(height: 0.5, thickness: 0.5, color: _line),
          pLane(l),
        ],
      ]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // แกนเวลา: เวลานาฬิกาจริง + ป้ายตอนนี้
      SizedBox(
        height: 24.0,
        child: Row(children: [
          const SizedBox(width: labelW),
          Expanded(
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              double x(DateTime d) => at(d) / span * w;
              final nx = x(now);
              final room = math.max(1, (w / 70.0).floor());
              final step = steps.firstWhere((m) => span / m <= room,
                  orElse: () => steps.last);
              String tickText(DateTime d) => step >= 1440
                  ? '${d.day} ${_thMon[d.month - 1]}'
                  : _taskClock(d);
              return Stack(clipBehavior: Clip.none, children: [
                for (final d in ticksFor(step))
                  if ((x(d) - nx).abs() > 56)
                    Positioned(
                      left: x(d) - 30,
                      width: 60,
                      bottom: 4.0,
                      child: Text(tickText(d),
                          textAlign: TextAlign.center,
                          style: _num(11.0,
                              color: _ink3, weight: FontWeight.w500)),
                    ),
                Positioned(
                  left: (nx - 48).clamp(0.0, w - 96),
                  width: 96.0,
                  bottom: 2.0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7.0, vertical: 1.0),
                      decoration: BoxDecoration(
                          color: _ftRed,
                          borderRadius: BorderRadius.circular(100.0)),
                      child: Text('ตอนนี้ ${_taskClock(now)}',
                          style: _t(11.0,
                              color: Colors.white, weight: FontWeight.w600)),
                    ),
                  ),
                ),
              ]);
            }),
          ),
          const SizedBox(width: resultW + 20.0),
        ]),
      ),
      for (final (i, l) in lanes.indexed) ...[
        // คั่นกลุ่มหลักกับตัวชี้วัดอื่นด้วยหัวข้อเล็ก
        if (nPrimary > 0 && i == nPrimary)
          Padding(
            padding: const EdgeInsets.only(top: 12.0, bottom: 2.0),
            child: Text('ตัวชี้วัดอื่น',
                style: _t(12.0, color: _ink3, weight: FontWeight.w600)),
          )
        else if (i > 0 && i < nPrimary)
          const SizedBox.shrink()
        else if (i > 0)
          const Divider(height: 1.0, color: Color(0xFFF1F3F4)),
        lane(l),
      ],
      const SizedBox(height: 8.0),
      Wrap(spacing: 16.0, runSpacing: 4.0, children: [
        for (final (Color c, String s) in [
          (_blue.withValues(alpha: 0.08), 'ช่วงที่ยังทันเป้า (ปลายมีธง)'),
          (_blue, 'กำลังนับ'),
          (_green, 'เสร็จทันเป้า'),
          (_red, 'เกินเป้า'),
        ])
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 14.0,
              height: 8.0,
              decoration: BoxDecoration(
                  color: c, borderRadius: BorderRadius.circular(4.0)),
            ),
            const SizedBox(width: 5.0),
            Text(s, style: _t(11.5, color: _ink2, weight: FontWeight.w500)),
          ]),
      ]),
    ]);
  }

  /// KPI เวลา fast track ของผู้ป่วยแบบย่อ (การ์ดใต้ผังเตียง): ทุกแฟ้มที่เปิด
  /// (ชื่อ KPI ≤ เป้า, สถานะ + เวลา, สี) · เรียง เกินเป้า → กำลังนับ → เสร็จ → รอ
  /// STEMI: Door-to-needle / Door-to-balloon ขึ้นก่อนเสมอ
  List<(String, String, Color)> _ftKpiBrief(String hn) {
    final now = DateTime.now();
    final out = <(int, String, String, Color)>[];
    const primary = {
      'stemi': {'Door-to-needle', 'Door-to-balloon'},
    };
    for (final e in _ftOf(hn).entries) {
      final t = erFastTrackById(e.key);
      if (t == null) continue;
      final since = e.value;
      DateTime? timeOf(String id) {
        if (id == erFtDoor.id) return since;
        final it = t.items.where((i) => i.id == id).firstOrNull;
        if (it == null) return null;
        return _taskDoneAt[it.label] ?? _taskDoneAt['${it.label} (${t.name})'];
      }

      String nameOf(String id) => id == erFtDoor.id
          ? 'มาถึง'
          : t.items.where((i) => i.id == id).firstOrNull?.label ?? id;
      for (final k in t.kpis) {
        if (k.before || k.maxMin == null) continue;
        final a = timeOf(k.from), b = timeOf(k.to);
        final max = k.maxMin!;
        final title = '${k.label} ≤ $max นาที';
        final pri = (primary[t.id]?.contains(k.label) ?? false) ? 0 : 10;
        if (a == null) {
          out.add((pri + 4, title, 'รอ${nameOf(k.from)}', _ink3));
          continue;
        }
        final due = a.add(Duration(minutes: max));
        final m = (b ?? now).difference(a).inMinutes;
        if (b != null) {
          out.add(m > max
              ? (
                  pri + 3,
                  title,
                  'เสร็จ ${_taskClock(b)} เกินเป้า ${m - max} นาที',
                  _red
                )
              : (pri + 3, title, 'เสร็จ ${_taskClock(b)} ใช้ $m นาที', _green));
        } else if (m > max) {
          out.add((
            pri + 1,
            title,
            'เกินเป้า ${m - max} นาที (ครบ ${_taskClock(due)})',
            _red
          ));
        } else {
          out.add((
            pri + 2,
            title,
            'เหลือ ${max - m} นาที (ภายใน ${_taskClock(due)})',
            _blue
          ));
        }
      }
    }
    out.sort((x, y) => x.$1.compareTo(y.$1));
    return [for (final o in out) (o.$2, o.$3, o.$4)];
  }

  /// ไอคอนประจำแฟ้ม fast track (ชุดเดียวกับการ์ดในหน้าคัดกรอง)
  static const _ftIcons = {
    'stroke': Icons.psychology_outlined,
    'stemi': Icons.monitor_heart_outlined,
    'sepsis': Icons.coronavirus_outlined,
    'trauma': Icons.car_crash_outlined,
    'head': Icons.personal_injury_outlined,
  };

  Widget _bentoFastTrack() {
    final hn = _caseP().hn;
    final now = DateTime.now();
    final tasks = _fastTasks(hn);
    Widget cell(ErFastTrack t, DateTime since) {
      final mine = [
        for (final x in tasks)
          if (x.detail.startsWith(t.name)) x
      ];
      final next = mine.where((x) => !_isDone(x.title)).firstOrNull;
      final m = now.difference(since).inMinutes;
      final dur = m >= 60
          ? '${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')} ชม.'
          : '$m นาที';
      // เป้าของจุดถัดไป (นับจากเวลาเปิด) · เกิน = แดง
      final goal = RegExp(r'≤ (\d+) นาที').firstMatch(next?.detail ?? '');
      final limit = goal == null ? null : int.parse(goal.group(1)!);
      final over = limit != null && m > limit;
      // แบบกะทัดรัด: แฟ้มละช่องเรียงข้างกัน คั่นเส้นตั้ง (ไม่กินความสูง)
      // ไอคอนวงโทนอ่อน | ชื่อ + เวลา / จุดถัดไป + สถานะ · แดงเฉพาะเมื่อเกินเป้า
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(children: [
            Container(
              width: 32.0,
              height: 32.0,
              decoration: const BoxDecoration(
                  color: _ftRedSoft, shape: BoxShape.circle),
              child: Icon(_ftIcons[t.id] ?? Icons.bolt_rounded,
                  size: 17.0, color: _ftRed),
            ),
            const SizedBox(width: 10.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(t.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(14.0,
                                color: _inkTitle, weight: FontWeight.w600)),
                      ),
                      Text(dur,
                          style: _num(14.0,
                              color: _inkTitle, weight: FontWeight.w600)),
                    ]),
                    const SizedBox(height: 1.0),
                    Text(
                        next == null
                            ? 'บันทึกครบ ${mine.length} จุดแล้ว'
                            : limit != null && over
                                ? 'เกินเป้า ${m - limit} นาที  ต่อไป: ${next.title}'
                                : 'ต่อไป: ${next.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(12.0,
                            color: over && next != null ? _ftRed : _ink2,
                            weight: FontWeight.w500)),
                  ]),
            ),
          ]),
        ),
      );
    }

    final open = _ftOf(hn).entries.toList();
    return _bentoTile(
      icon: Icons.bolt_rounded,
      accent: _ftRed,
      title: 'Fast track',
      count: '${open.length} แฟ้ม',
      // แตะช่อง = ไปเมนู Fast track (KPI + บันทึกเวลาเต็มหน้า)
      onTap: () => setState(() {
        _tabDir = 1;
        _detailTab = _ftTab;
      }),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (k, e) in open.indexed) ...[
            if (k > 0)
              const VerticalDivider(
                  width: 24.0, thickness: 1.0, color: Color(0xFFE8EAED)),
            if (erFastTrackById(e.key) case final t?) cell(t, e.value),
          ],
        ]),
      ),
    );
  }

  Widget _bentoRow(bool fill, List<Widget> children) => fill
      ? IntrinsicHeight(
          child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children))
      : Row(crossAxisAlignment: CrossAxisAlignment.start, children: children);

  /// มือถือ: กองการ์ดซ้อน (แนวคิดจากภาพอ้างอิงผู้ใช้ 2026-12-09 แต่หน้าตาแบบการ์ดของเรา)
  /// ยุบ = หัวการ์ด (ชื่อ 17 + คำอธิบายคงที่ + ภาพมุมขวาบน) ใบล่างทับขอบล่างใบบน
  /// แตะ = กางเป็นการ์ดเต็มของเดิม (ไม่ซ้อนทับ) · ใต้การ์ดที่กาง = ปุ่มเต็มกว้าง "ย่อ"
  Widget _ptStack() {
    Widget img(String a) => Image.asset(a,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (c, e, st) => const SizedBox.shrink());
    // อาการสำคัญ + HPI = ข้อมูลของแท็บซักประวัติ แสดงเต็มในหน้า (ผู้ใช้ 2026-12-09)
    // ที่เหลือ = ปุ่ม bento แตะแล้วไปแท็บนั้น ๆ (ชื่อ, คำอธิบาย, ภาพ, แท็บ)
    final items = <(String, String, Widget, int)>[
      // ถัดไป = หน้าอาการสำคัญ + HPI (subtitle คงที่ บอกว่าการ์ดคืออะไร)
      (
        'อาการสำคัญและ HPI',
        'อาการที่พามาและประวัติปัจจุบัน',
        const _CcArt(),
        _ptHxPage
      ),
      // คำสั่งแพทย์เด่นสุด = ใบสูงใบแรกของ bento พื้นกรมท่า (ผู้ใช้ 2026-12-09 "ต้องเด่น" "should be bento")
      (
        'คำสั่งแพทย์',
        'คำสั่งการรักษาจาก Order sheet ของแพทย์',
        img('assets/images/er_hero_standing_order.png'),
        3
      ),
      if (_ftOf(_caseP().hn).isNotEmpty)
        (
          'Fast track',
          'เวลาที่ต้องบันทึกตามทางด่วนของเคส',
          // นาฬิกาจับเวลาชุดเดียวกับการ์ด Fast track เต็ม · ท่านิ่งสุดท้าย ไม่มี idle motion
          Padding(
              padding: const EdgeInsets.fromLTRB(14.0, 6.0, 0.0, 0.0),
              child: Transform(
                  transform: Matrix4.translationValues(12.0, 4.0, 0.0),
                  child: Transform.scale(
                      scale: 1.3,
                      child: CustomPaint(
                          painter:
                              const _StopwatchArt(1.0, yaw: -0.55, zap: 0.0),
                          size: Size.infinite)))),
          _ftTab
        ),
      (
        'ผลแล็บ',
        // คำอธิบายสั้น ใบเล็กสามใบไม่ตัด … (ผู้ใช้ 2026-12-09)
        'ผลตรวจห้องแล็บ',
        img('assets/images/er_os_lab.png'),
        6
      ),
      (
        'X-ray',
        'ภาพรังสีและผลอ่าน',
        img('assets/images/er_os_xray.png'),
        _xrayTab
      ),
      (
        'วินิจฉัย',
        'คำวินิจฉัยและ ICD-10',
        // ภาพเดียวกับหัวหน้าวินิจฉัย (ผู้ใช้ 2026-12-11 "เปลี่ยนนี่ด้วยนะ")
        img('assets/images/er_dx_text.png'),
        _reDiagTab
      ),
      // เมนูฝั่งพยาบาล (ผู้ใช้ 2026-12-11 "ไหนเมนูของพยบ"): ชุดเดียวกับรางแท็บเล็ต
      (
        'กิจกรรมพยาบาล',
        'บันทึกการพยาบาลและแผนการดูแล',
        img('assets/images/er_hero_nurse_act.png'),
        _nurseTab
      ),
      if (erCaseOf(_caseP().hn).meds.isNotEmpty)
        (
          'ยา',
          'รายการยาที่สั่งและให้แล้ว',
          img('assets/images/er_os_med.png'),
          5
        ),
      // ครบตามรางแท็บเล็ต + เมนู "อื่น ๆ" (ผู้ใช้ 2026-12-11 "ต้องมีครบตามฝั่งซ้ายและใน bottom sheet")
      (
        ErSession.instance.isNurse ? 'ข้อมูลผู้ป่วย' : 'EMR',
        'ประวัติการรักษาทุกครั้งที่มา',
        img('assets/images/er_hero_personal.png'),
        9
      ),
      (
        'การส่งตรวจ',
        'ข้อมูลการมาและการส่งตรวจครั้งนี้',
        img('assets/images/er_hero_triage.png'),
        1
      ),
      (
        'ตรวจร่างกาย',
        'ผลตรวจร่างกายตามระบบ',
        img('assets/images/er_pe_sys_ga.png'),
        2
      ),
      (
        'สัญญาณชีพ',
        'ตารางและกราฟสัญญาณชีพทุกรอบ',
        img('assets/images/er_ic_vs_monitor.png'),
        4
      ),
      (
        'นัดหมาย',
        'นัดครั้งถัดไปของผู้ป่วย',
        img('assets/images/er_os_calendar.png'),
        _apptTab
      ),
      (
        'ใบรับรองแพทย์',
        'ออกและพิมพ์ใบรับรองแพทย์',
        img('assets/images/er_hero_med_cert.png'),
        _mcTab
      ),
      (
        'Consult',
        'คำขอปรึกษาที่ส่งจากเคสนี้',
        img('assets/images/er_login_doctor.png'),
        _csTab
      ),
      (
        'Observe',
        'การสังเกตอาการในห้องฉุกเฉิน',
        img('assets/images/er_obs_bed.png'),
        _obsTab
      ),
      (
        'ค่าบริการ',
        'ค่าใช้จ่ายของการมาครั้งนี้',
        img('assets/images/er_hero_fee.png'),
        _feeTab
      ),
      (
        'อุบัติเหตุ',
        'ข้อมูลเหตุการณ์และการบาดเจ็บ',
        img('assets/images/er_mci_card_fig.png'),
        _accTab
      ),
    ];
    // เน้นตามบทบาทที่เข้าใช้ (ผู้ใช้ 2026-12-11 "ควรเน้นตามบริบทการใช้งานด้วย")
    // แพทย์: ซักประวัติ → (คำสั่งแพทย์ใบสูง) → Fast track → ผลแล็บ X-ray วินิจฉัย → เมนูพยาบาลท้ายสุด
    // พยาบาล: กิจกรรมพยาบาล + ยา ซ้อนซ้ายบน · คำสั่งแพทย์ใบสูง (งานที่ต้องรับไปทำ) → Fast track → ที่เหลือ · วินิจฉัยท้ายสุด
    final nurse = ErSession.instance.isNurse;
    // ลำดับ = รางแท็บเล็ตของบทบาทนั้น (_barTabIdx · กลุ่มย่อยกางเป็นใบ) แล้วตามด้วยเมนู "อื่น ๆ" (_moreTabIdx)
    // ภาพรวมของแท็บเล็ต = หน้านี้เอง · ไทล์อาการสำคัญ/HPI แทนส่วนซักประวัติ
    // พยาบาลเน้นงานพยาบาลก่อน: กิจกรรมพยาบาล + ยา ซ้อนซ้ายบน · คำสั่งแพทย์ใบสูง
    // ลำดับตามแท็บเล็ตตรง ๆ (ผู้ใช้ 2026-12-11 "order รายการตาม tablet"): รางเมนูของบทบาท (_barTabIdx)
    // กลุ่มที่มีเมนูย่อย (ข้อมูลผู้ป่วย/EMR, Lab/X-Ray) กางเป็นทีละรายการตามลำดับในกลุ่ม
    // ภาพรวม (0) ของแท็บเล็ต = ไทล์อาการสำคัญ/HPI · แล้วต่อด้วยเมนู "อื่น ๆ" (_moreTabIdx)
    final order = [
      for (final t in _barTabIdx)
        if (t == 0)
          _ptHxPage
        else if (_railSubs[t] case final subs?)
          for (final x in subs) x.$2
        else
          t,
      ..._moreTabIdx,
    ];
    // ไม่อยู่ในชุดของบทบาท = ไม่แสดง (เช่น พยาบาลไม่มีวินิจฉัย/อุบัติเหตุในเมนู อื่น ๆ)
    items.removeWhere((e) => !order.contains(e.$4));
    int rank(int tab) {
      final r = order.indexOf(tab);
      return r < 0 ? order.length : r;
    }

    items.sort((a, b) => rank(a.$4).compareTo(rank(b.$4)));
    // รายการทีละบรรทัด (ผู้ใช้ 2026-12-11 "เปลี่ยนเป็นรายการทีละบรรทัด ไอคอนใช้ชุดเดียวกับ tablet")
    // ไอคอนรางเมนูแท็บเล็ต (_ptMenuIcon) · เมนู "อื่น ๆ" ใช้ไอคอนชุดเดียวกับแผ่นเมนูอื่น ๆ ของแท็บเล็ต
    // วงกรอบ #DBE5FC + ไอคอนกรมท่า (กฎกรอบไอคอน) · ชื่อ + คำอธิบายคงที่ · › · เส้นคั่นเยื้องหลังไอคอน
    String? moreIc(int t) => switch (t) {
          4 => 'ph-heartbeat',
          _apptTab => 'ph-calendar-blank',
          _mcTab => 'ph-file-text-r',
          _csTab => 'ph-chats',
          _obsTab => 'ph-eye',
          _feeTab => 'ph-receipt',
          _accTab => 'ph-car-profile',
          _reDiagTab => 'ph-clock-counter-clockwise',
          _ => null,
        };
    Widget icon(int t) {
      final m = moreIc(t);
      // ไอคอนชุดเดียวกับแผ่น "เมนูอื่น ๆ" ของแท็บเล็ต (กฎ: ไอคอนต้องเหมือน tablet)
      // เพิ่มเส้นเล็กน้อยให้หนาใกล้ไอคอนราง (ราง = grow 0.5) ผู้ใช้ 2026-12-14 "หนาไม่เท่ากัน"
      final g = m != null
          ? _SolarIcon(m, size: 22.0, stroke: 1.5, color: _blue, grow: 0.25)
          : _ptMenuIcon(t == _ptHxPage ? 0 : t, Icons.article_rounded,
              on: false, color: _blue, size: 22.0);
      // ไม่มีวงกลมรอง (ผู้ใช้ 2026-12-11 "ไอคอนไม่เอาวงกลม") · ช่องกว้างคงที่ให้ชื่อตรงแนวกัน
      return SizedBox(width: 32.0, height: 40.0, child: Center(child: g));
    }

    // เมนูโปรดของบทบาทนี้ (ค่าเริ่ม = 5 เมนูแรกตามลำดับบทบาท) · โหลดจากเครื่องครั้งแรก
    final roleKey = nurse ? 'nurse' : 'doctor';
    final prefKey = 'er_pt_menu_favs_$roleKey';
    if (!_ptMenuFavsLoaded.contains(roleKey)) {
      _ptMenuFavsLoaded.add(roleKey);
      SharedPreferences.getInstance().then((pref) {
        final raw = pref.getStringList(prefKey);
        if (raw != null && mounted) {
          setState(() => _ptMenuFavs[roleKey] = [
                for (final x in raw)
                  if (int.tryParse(x) case final v?) v
              ]);
        }
      }).catchError((_) {});
    }
    final present = {for (final e in items) e.$4};
    final favs = [
      for (final t in _ptMenuFavs[roleKey] ??
          [for (final e in items.take(_ptMenuFavMax)) e.$4])
        if (present.contains(t)) t
    ];
    void saveFavs(List<int> next) {
      setState(() => _ptMenuFavs[roleKey] = next);
      SharedPreferences.getInstance()
          .then((pref) =>
              pref.setStringList(prefKey, [for (final t in next) '$t']))
          .catchError((_) => true);
    }

    // แผ่นล่างเลือกเมนูที่ใช้บ่อย (ผู้ใช้ 2026-12-11 "เอาเป็นปุ่มว่าเพิ่มเมนูที่ใช้บ่อย แล้วให้เลือกใน bottom sheet")
    // ติ๊กได้สูงสุด 5 · ครบแล้ว = แถวที่ยังไม่ติ๊กจางและกดไม่ได้ · ปุ่มหลักเดียว "ยืนยัน"
    Future<void> pickFavs() async {
      HapticFeedback.selectionClick();
      final sel = [...favs];
      final r = await showModalBottomSheet<List<int>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _panel,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
        builder: (ctx) => StatefulBuilder(
          builder: (ctx2, set) => ConstrainedBox(
            constraints:
                BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.85),
            child: SafeArea(
              top: false,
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 4.0),
                  child: Row(children: [
                    Expanded(
                      child: Text('เมนูที่ใช้บ่อย',
                          style: _t(17.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                    ),
                    Text('${sel.length}/$_ptMenuFavMax',
                        style: _num(13.0, color: _ink3)),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 8.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                        'เลือกได้ ${_ptMenuFavMax} เมนู แสดงด้านบนของเมนูทั้งหมด',
                        style: _t(13.0, color: _ink3)),
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    children: [
                      for (final (title, _, _, tab) in items)
                        () {
                          final on = sel.contains(tab);
                          final lock = !on && sel.length >= _ptMenuFavMax;
                          return Opacity(
                            opacity: lock ? 0.4 : 1.0,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12.0),
                              onTap: lock
                                  ? null
                                  : () {
                                      HapticFeedback.selectionClick();
                                      set(() =>
                                          on ? sel.remove(tab) : sel.add(tab));
                                    },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12.0, vertical: 8.0),
                                child: Row(children: [
                                  icon(tab),
                                  const SizedBox(width: 14.0),
                                  Expanded(
                                    child: Text(title,
                                        style: _t(15.5, color: _inkTitle)),
                                  ),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    width: 22.0,
                                    height: 22.0,
                                    decoration: BoxDecoration(
                                      color: on ? _blue : _panel,
                                      borderRadius: BorderRadius.circular(6.0),
                                      border: Border.all(
                                          color: on
                                              ? _blue
                                              : const Color(0xFFB8BEC9),
                                          width: 1.5),
                                    ),
                                    child: on
                                        ? const Icon(Icons.check_rounded,
                                            size: 16.0, color: Colors.white)
                                        : null,
                                  ),
                                ]),
                              ),
                            ),
                          );
                        }(),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 12.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48.0,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _blue,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100.0)),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(sel),
                      child: Text('ยืนยัน',
                          style: _t(15.0,
                              color: Colors.white, weight: FontWeight.w700)),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
      if (r != null && mounted) saveFavs(r);
    }

    // bento เมนูโปรด: ใบแรก = ใบสูงซ้าย · ใบ 2-3 ซ้อนขวา · ที่เหลือแถวละ 2 (เศษ 1 = เต็มแถว)
    const gap = _ptTileGap, small = 124.0;
    Widget favTile(int t, {bool tall = false}) {
      final e = items.firstWhere((x) => x.$4 == t);
      // ภาพใหญ่ (hero) เฉพาะตอนคำสั่งแพทย์อยู่ช่องสูง · ช่องเล็ก = ภาพเล็กมุมขวาล่าง ไม่ทับข้อความ
      return _ptBentoTile(e.$1, e.$2, e.$3, t,
          tall: tall, hero: tall && t == 3);
    }

    Widget pair(List<int> ts) => SizedBox(
          height: small,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (k, t) in ts.indexed) ...[
              if (k > 0) const SizedBox(width: gap),
              Expanded(child: favTile(t)),
            ],
          ]),
        );
    final favBento = <Widget>[
      if (favs.length >= 3) ...[
        SizedBox(
          height: small * 2 + gap,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: favTile(favs[0], tall: true)),
            const SizedBox(width: gap),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Expanded(child: favTile(favs[1])),
                  const SizedBox(height: gap),
                  Expanded(child: favTile(favs[2])),
                ])),
          ]),
        ),
        if (favs.length > 3) ...[
          const SizedBox(height: gap),
          pair(favs.sublist(3)),
        ],
      ] else if (favs.isNotEmpty)
        pair(favs),
    ];

    final list = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      ),
      child: Column(children: [
        for (final (n, (title, sub, _, tab)) in items.indexed)
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              _ptDetGo(tab);
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(14.0, 12.0, 10.0, 12.0),
              decoration: BoxDecoration(
                border: n == 0
                    ? null
                    : const Border(top: BorderSide(color: _line, width: 0.5)),
              ),
              child: Row(children: [
                icon(tab),
                const SizedBox(width: 14.0),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(15.5, color: _inkTitle)),
                        const SizedBox(height: 1.0),
                        Text(sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(12.5, color: _ink3)),
                      ]),
                ),
                const Icon(Icons.chevron_right_rounded,
                    size: 22.0, color: _ink3),
              ]),
            ),
          ),
      ]),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // อาการสำคัญ + HPI แยกเป็นหน้าของตัวเอง เปิดจากไทล์แรกในเมนู (ผู้ใช้ 2026-12-09)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // หัวข้อแบบเดียวกับ "น้ำหนักและส่วนสูง" (ผู้ใช้ 2026-12-09)
            // เมนูโปรด (bento) บน · เมนูทั้งหมด (รายการ + ดาว) ล่าง
            // เมนูที่ใช้บ่อย (bento) แสดงเมื่อเลือกไว้แล้ว · ปุ่มเลือกอยู่ข้างหัว "เมนูทั้งหมด"
            // (ผู้ใช้ 2026-12-11 "เอาเป็นปุ่มข้าง title เมนูทั้งหมด")
            if (favs.isNotEmpty) ...[
              _ptSecHead(Text('เมนูที่ใช้บ่อย',
                  key: _ptIdxKeys[3], style: _t(14.0, color: _ink))),
              const SizedBox(height: _ptSecBot),
              ...favBento,
              const SizedBox(height: _ptSecTop),
            ],
            // ยังไม่เลือกเมนูที่ใช้บ่อย: หัวข้อในสารบัญพามาที่หัวเมนูทั้งหมด (ปุ่มเพิ่มอยู่ตรงนั้น)
            if (favs.isEmpty) SizedBox(key: _ptIdxKeys[3], height: 0.0),
            _ptSecHead(Row(key: _ptIdxKeys[4], children: [
              Expanded(
                  child: Text('เมนูทั้งหมด', style: _t(14.0, color: _ink))),
              _Press(
                radius: 100.0,
                child: GestureDetector(
                  onTap: pickFavs,
                  child: Container(
                    height: _ptSecHeadH, // เท่าปุ่ม "ย่อ" ของแถวหัวข้องานวันนี้
                    padding: const EdgeInsets.fromLTRB(10.0, 0.0, 12.0, 0.0),
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(100.0),
                      border: Border.all(color: const Color(0xFFDADCE0)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(
                          favs.isEmpty ? Icons.add_rounded : Icons.edit_rounded,
                          size: 16.0,
                          color: _blue),
                      const SizedBox(width: 4.0),
                      Text(
                          favs.isEmpty
                              ? 'เพิ่มเมนูที่ใช้บ่อย'
                              : 'แก้ไขเมนูที่ใช้บ่อย',
                          style: _t(12.5, color: _blue)),
                    ]),
                  ),
                ),
              ),
            ])),
            const SizedBox(height: _ptSecBot),
            list,
          ]),
        ),
      ]),
    );
  }

  /// ช่อง bento เมนู: ชื่อ + คำอธิบายบนซ้าย · ภาพประกอบชิดล่างขวา (ใบสูง = ภาพใหญ่)
  Widget _ptBentoTile(String title, String sub, Widget art, int tab,
          {bool tall = false, bool hero = false}) =>
      _ptBentoTile2(title, sub, art, tab,
          tall: tall,
          hero: hero,
          // ภาพที่ต้นฉบับตัดขอบขวา (หมอ, พยาบาลใส่ถุงมือ) = ชนขอบการ์ด ไม่เห็นรอยตัด (ผู้ใช้ 2026-12-11 "รูปมันขาดข้าง")
          peek: !hero && !tall && (tab == 3 || tab == _nurseTab));

  Widget _ptBentoTile2(String title, String sub, Widget art, int tab,
          {bool tall = false, bool hero = false, bool peek = false}) =>
      _Press(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            // ไปแท็บของเมนูนั้น (เลื่อนแท็บ/หัวตามการเปลี่ยนแท็บปกติ)
            _ptDetGo(tab);
          },
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              // ใบเด่น = พื้นขาว (ภาพมีพื้นขาวในตัว)
              color: _ptWhite,
              borderRadius: BorderRadius.circular(16.0),
              // ไม่มีเส้นกรมท่า (ผู้ใช้ 2026-12-09) เด่นด้วยขนาด + ชื่อกรมท่า + ภาพใหญ่
              border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            ),
            child: Stack(children: [
              Positioned(
                // ใบเด่น: ขอบขวาภาพชนขอบการ์ด (รอยตัดภาพกลืนกับขอบการ์ด)
                // คำสั่งแพทย์ในช่องเล็ก: ภาพคนโผล่จากมุมขวาล่าง ชนขอบการ์ด (ภาพคนย่อจิ๋วตัดขอบดูแปลก ผู้ใช้ 2026-12-11)
                right: hero ? -20.0 : (peek ? -14.0 : 10.0),
                bottom: hero || peek ? 0.0 : 10.0,
                width: hero ? 150.0 : (tall ? 112.0 : (peek ? 72.0 : 52.0)),
                height: hero ? 112.0 : (tall ? 84.0 : (peek ? 54.0 : 39.0)),
                child: IgnorePointer(
                  // ภาพหมอเดิมหัวขาดที่ขอบบนภาพ: วาดผมต่อขึ้นไปให้ครบหัว (ผู้ใช้ 2026-12-09 "วาดหัวหมอเพิ่ม")
                  // ช่องเล็ก (peek) ใช้ภาพเดียวกัน = วาดหัวต่อด้วย (ผู้ใช้ 2026-12-11 "หัวหมอล่ะ")
                  // ทุกขนาดของคำสั่งแพทย์ (ผู้ใช้ 2026-12-16 "เติมผม" ไทล์ที่หัวยังขาด)
                  child: hero || tab == 3
                      ? _PtDocArt(art: art)
                      : FittedBox(
                          fit: BoxFit.contain,
                          child:
                              SizedBox(width: 96.0, height: 72.0, child: art)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14.0, 12.0, 12.0, 12.0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // จอแคบ = ย่อชื่อเล็กน้อยแทนการตัด ("อาการสำคัญและ HPI" ที่กว้าง 360)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(title,
                            maxLines: 1,
                            style: _t(hero ? 18.0 : 16.0,
                                // ชื่อสีปกติ ไม่ต้องกรมท่า (ผู้ใช้ 2026-12-09)
                                color: _inkTitle,
                                weight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 2.0),
                      SizedBox(
                        width: hero ? 190.0 : null,
                        child: Text(sub,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _t(12.0,
                                color: _ink2, weight: FontWeight.w500)),
                      ),
                    ]),
              ),
            ]),
          ),
        ),
      );

  /// ปุ่มในรอยเว้ามุมขวาล่าง (แบบปุ่มคัดลอกการ์ดอาการสำคัญ): pill tonal กรมท่า
  Widget _notchMore(String label, VoidCallback onTap) => Align(
        alignment: Alignment.bottomRight,
        child: SizedBox(
          width: _NotchCardBorder.stepW,
          height: _NotchCardBorder.stepH,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                _NotchCardBorder.gap, _NotchCardBorder.gap, 0.0, 0.0),
            child: _Press(
              radius: 100.0,
              child: GestureDetector(
                onTap: onTap,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2EAF8),
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(
                      child: Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              _t(13.5, color: _blue, weight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 2.0),
                    const Icon(Icons.chevron_right_rounded,
                        size: 18.0, color: _blue),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );

  /// การ์ดภาษาเดียวกับการ์ดคำสั่งแพทย์/อาการสำคัญ: ชื่อ 17 + คำอธิบายคงที่ · ภาพมุมขวาบน (ขอบล่างจาง)
  /// เนื้อหา (การ์ดซ้อน) · ท้าย = ปุ่ม pill เต็มกว้างไปหน้าเต็ม (ไม่ใช่ลิงก์/ลูกศรบนหัว)
  Widget _bentoCard({
    required String title,
    required String sub,
    String? art,
    // ภาพแบบวาดเอง (ชุด path) แทนไฟล์ภาพ
    Widget? artChild,
    // ภาพเล็กลง (การ์ดผลแล็บ / X-ray)
    bool smallArt = false,
    Widget? trail,
    required Widget child,
    String? more,
    VoidCallback? onMore,
  }) =>
      LayoutBuilder(builder: (context, box) {
        // มือถือ (การ์ดกว้าง ~330) ยังมีที่พอให้ภาพ: ซ่อนเฉพาะแผงที่แคบจริง (ผู้ใช้ 2026-12-08 "ไล่ทำให้หมด")
        final narrowArt = box.maxWidth < (_ptPhone ? 280.0 : 380.0);
        return Stack(children: [
          Container(
            padding: EdgeInsets.fromLTRB(
                16.0,
                14.0,
                14.0,
                more != null && onMore != null
                    ? 6.0 + _NotchCardBorder.stepH
                    : 14.0),
            // มีปุ่มดูทั้งหมด = มุมขวาล่างเว้า วางปุ่มในรอยเว้า
            decoration: more != null && onMore != null
                ? const ShapeDecoration(
                    color: _panel, shape: _NotchCardBorder())
                : BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(16.0),
                    border:
                        Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                  ),
            child: Stack(clipBehavior: Clip.none, children: [
              // แผงแคบ (< 380) = ซ่อนภาพประกอบ ข้อความใช้ความกว้างเต็ม
              if ((art != null || artChild != null) && !narrowArt)
                Positioned(
                  // มือถือ: ภาพเล็กชิดมุมขวาบนของการ์ด (ทับระยะขอบ 14 · ตัดตามมุมโค้ง) ผู้ใช้ 2026-12-08
                  right: smallArt ? (_ptPhone ? -14.0 : 4.0) : -6.0,
                  top: smallArt ? (_ptPhone ? -14.0 : -2.0) : -10.0,
                  width: smallArt ? 72.0 : 96.0,
                  height: smallArt ? 52.0 : 66.0,
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                          topRight: Radius.circular(
                              smallArt && _ptPhone ? 16.0 : 0.0)),
                      child: _dxArtFade(artChild ??
                          Image.asset(art!,
                              fit: BoxFit.contain,
                              alignment: Alignment.topRight,
                              filterQuality: FilterQuality.medium)),
                    ),
                  ),
                ),
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: EdgeInsets.only(
                      right: (art == null && artChild == null) || narrowArt
                          ? 0.0
                          : (smallArt ? 64.0 : 86.0)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: _t(17.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                        const SizedBox(height: 2.0),
                        Text(sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(12.0,
                                color: _ink2, weight: FontWeight.w500)),
                      ]),
                ),
                if (trail != null) ...[const SizedBox(height: 10.0), trail],
                const SizedBox(height: 12.0),
                child,
              ]),
            ]),
          ),
          if (more != null && onMore != null)
            Positioned.fill(child: _notchMore(more, onMore)),
        ]);
      });

  /// ช่อง bento มาตรฐาน: หัว (ไอคอน · ชื่อ · ตัวนับ ›) + เนื้อหา · แตะเพื่อไปแท็บเต็ม
  Widget _bentoTile({
    IconData? icon,
    Widget? lead,
    required String title,
    String count = '',
    required Widget child,
    VoidCallback? onTap,
    bool dark = false,
    Color? accent,
  }) {
    final fg = dark ? Colors.white : _inkTitle;
    return _Press(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 16.0),
          decoration: dark
              ? BoxDecoration(
                  gradient: _glossGrad(_blue),
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: _glossLift(_blue),
                )
              : _clyCardDeco,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                if (lead != null) ...[lead, const SizedBox(width: 8.0)],
                if (icon != null) ...[
                  Icon(icon,
                      size: 18.0, color: dark ? Colors.white : accent ?? _blue),
                  const SizedBox(width: 8.0),
                ],
                Expanded(
                  child: Text(title,
                      style: _t(15.0, color: fg, weight: FontWeight.w600)),
                ),
                if (count.isNotEmpty)
                  Text(count,
                      style: _num(11.0,
                          color: dark ? Colors.white : _ink3,
                          weight: FontWeight.w600)),
                if (onTap != null)
                  Icon(Icons.chevron_right_rounded,
                      size: 16.0, color: dark ? Colors.white : _ink3),
              ]),
              const SizedBox(height: 8.0),
              child,
            ],
          ),
        ),
      ),
    );
  }

  /// X-ray (ภาษาเดียวกับเมนู X-ray): ใบสั่งของครั้งนี้เรียงแถว · เหรียญสถานะ 2.5D · ชื่อ · ท่า เวลา แผนก
  /// · สถานะ + ภาพย่อ · แตะใบ = แท็บ X-ray ที่หน้าใบนั้น · ท้าย = ปุ่มดูทั้งหมดในรอยเว้า
  Widget _bentoXray() {
    final now = [
      for (final o in _xrOrders())
        if (o.visit == 0) o
    ];
    return _bentoCard(
      title: 'X-ray',
      sub: 'ภาพถ่ายรังสีและผลอ่าน',
      smallArt: true,
      art: 'assets/images/er_os_xray.png',
      more: now.isEmpty ? null : 'ดูทั้งหมด',
      onMore: () => setState(() => _detailTab = _xrayTab),
      child: now.isEmpty
          ? Text('ยังไม่ได้ส่งภาพถ่าย',
              style: _t(13.0, color: _ink3, weight: FontWeight.w500))
          : _xrOrderList(now,
              byline: false,
              onOpen: () => setState(() => _detailTab = _xrayTab)),
    );
  }

  /// งานที่ต้องติดตาม (ภาษาเดียวกับการ์ดอาการสำคัญ/HPI): แฟ้มแท็บ คำสั่ง | Fast track
  /// แท็บ = ชื่อ + จำนวนที่ค้าง + วงความคืบหน้า · หัวการ์ด (ชื่อ + คำอธิบายคงที่) + ภาพมุมขวา
  /// แถว = เหรียญสถานะ 2.5D · ชื่อ (ด่วน = ป้ายแดง) · รอบ/เวลา · ท้าย = ปุ่ม pill ดูทั้งหมด
  Widget _bentoTasks() => LayoutBuilder(
      builder: (context, box) =>
          _bentoTasksBody(box.maxWidth < (_ptPhone ? 280.0 : 380.0)));

  /// [narrow] = แผงแคบ: ซ่อนภาพประกอบ (ไม่ทับแท็บ/หัวการ์ด) ข้อความใช้ความกว้างเต็ม
  Widget _bentoTasksBody(bool narrow) {
    final fastAll = _fastTasks(_caseP().hn);
    final fastTitles = {for (final t in fastAll) t.title};
    final onFast = _bentoFastTab && fastAll.isNotEmpty;
    // Fast track คงลำดับตาม HOSxP (ไม่เรียงใหม่)
    List<_Task> tasksOf(bool fast) => fast
        ? fastAll
        : _sortTasks([
            for (final t in _allTasks)
              if (!fastTitles.contains(t.title)) t
          ], inPlace: true);
    int pending(bool fast) => [
          for (final t in tasksOf(fast))
            if (!_isDone(t.title)) t
        ].length;
    double progress(bool fast) {
      final ts = tasksOf(fast);
      return ts.isEmpty ? 0.0 : (ts.length - pending(fast)) / ts.length;
    }

    // ปุ่มดูอีกในรอยเว้ามุมขวาล่าง (ไปแท็บคำสั่งแพทย์)
    Widget more(bool fast) {
      final n = pending(fast);
      return _notchMore(n > 4 ? 'ดูอีก ${n - 4} รายการ' : 'ดูทั้งหมด',
          () => setState(() => _detailTab = 3));
    }

    Widget body(bool fast) {
      final tasks = tasksOf(fast);
      final left = [
        for (final t in tasks)
          if (!_isDone(t.title)) t
      ];
      final done = tasks.length - left.length;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // หัวการ์ด: ชื่อ + คำอธิบายคงที่ (บอกว่าการ์ดนี้คืออะไร ไม่ใช่จำนวน/ชื่อคน)
        Padding(
          padding: EdgeInsets.only(right: narrow ? 0.0 : (fast ? 76.0 : 86.0)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(fast ? 'เวลาสำคัญ Fast track' : 'คำสั่งแพทย์',
                style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
            const SizedBox(height: 2.0),
            Text(
                fast
                    ? 'เวลาที่ต้องบันทึกตามทางด่วนของเคส'
                    : 'คำสั่งการรักษาจาก Order sheet ของแพทย์',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(12.0, color: _ink2, weight: FontWeight.w500)),
          ]),
        ),
        const SizedBox(height: 8.0),
        // ภาพรวม 4 รายการแรก (ด่วนก่อน) · ที่เหลือ/ที่เสร็จดูในแท็บคำสั่งแพทย์
        for (final (i, t) in left.take(4).indexed) ...[
          _taskCheckRow(t, first: i == 0, inset: 0.0, icon: true),
          // ทำเป็นรอบ (ทุก N นาที ×N): แถบรอบตัวเดียวกับหน้าคำสั่งแพทย์ (ทำแล้ว · ถัดไป · ต่อไป)
          // เกณฑ์เดียวกับหน้ารับคำสั่ง: ชื่อมี ×N
          if (!fast && RegExp(r'×\d+').hasMatch(t.title))
            Padding(
              // มือถือ: แถบรอบเต็มความกว้างการ์ด ไม่เยื้องตามชื่อ (ผู้ใช้ 2026-12-08 "fill ไปเลย")
              padding: EdgeInsets.fromLTRB(
                  _ptPhone ? 0.0 : 52.0, 0.0, _ptPhone ? 0.0 : 4.0, 12.0),
              child: _soRoundTrackOf(_caseP().hn, t.title),
            ),
        ],
        if (tasks.isEmpty && !fast)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text('ยังไม่มีคำสั่งแพทย์',
                style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
          ),
        if (left.isEmpty && done > 0)
          _gListRow(
            first: true,
            inset: 0.0,
            lead: const _SoStatusCoin.done(),
            title: 'ทำครบแล้ว $done รายการ',
            sub: fast ? 'บันทึกเวลาครบทุกรายการ' : 'ไม่มีคำสั่งค้าง',
          ),
      ]);
    }

    // ภาพประกอบมุมขวาบน: อยู่กับตัวแฟ้ม (แท็บ Fast track = นาฬิกาจับเวลา · คำสั่ง = แฟ้มหนีบกระดาษ)
    // คำสั่ง = กระดาษ Standing Order แบบตอนสแกน/อ่านใบ (ภาพเดียวกับหน้านำเข้า)
    Widget art(double top) => onFast
        ? Positioned(
            right: 18.0,
            top: top,
            width: 58.0,
            height: 68.0,
            child:
                const IgnorePointer(child: _StopwatchHero(key: ValueKey('sw'))),
          )
        : Positioned(
            right: 0.0,
            // ยื่นพ้นขอบบนของแฟ้มขึ้นไปในแถวแท็บ (แบบภาพการ์ดอาการสำคัญ)
            top: top - 26.0,
            width: 100.0,
            height: 80.0,
            // กระดาษตอนอ่านใบ Standing order ที่สแกน (ท่าประกอบเสร็จ นิ่ง)
            // ภาพออกแบบที่การ์ดกว้าง ~300 สูง 236: ย่อทั้งภาพลงช่อง (ไม่ตัดขอบกระดาษ)
            // ขอบล่างจางหาย (แบบภาพการ์ดอื่น)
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
          );

    // ไม่มีงาน fast track = การ์ดเดียว ไม่มีแท็บ
    if (fastAll.isEmpty) {
      return Stack(key: _bentoTasksKey, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(
              16.0, 14.0, 14.0, 6.0 + _NotchCardBorder.stepH),
          decoration:
              const ShapeDecoration(color: _panel, shape: _NotchCardBorder()),
          child: Stack(clipBehavior: Clip.none, children: [
            body(false),
            if (!narrow)
              art(20.0), // การ์ดเดียว (ไม่มีแท็บ): ภาพอยู่ในการ์ด ไม่ล้นขอบบน
          ]),
        ),
        Positioned.fill(child: more(false)),
      ]);
    }
    return KeyedSubtree(
      key: _bentoTasksKey,
      child: _soDeckFolder(
        [
          ('คำสั่ง', pending(false), () => body(false)),
          ('Fast track', pending(true), () => body(true)),
        ],
        prog: {'คำสั่ง': progress(false), 'Fast track': progress(true)},
        tab: (
          () => _bentoFastTab ? 1 : 0,
          (i) => setState(() => _bentoFastTab = i == 1),
        ),
        // มือถือ: ภาพกระดาษอยู่ในตัวแฟ้มใต้แถวแท็บ ไม่ยื่นขึ้นไปในแถวแท็บ (แบบการ์ดอาการสำคัญ/HPI บนมือถือ)
        overlays: [
          if (!narrow) art(40.0 + 6.0 + (_ptPhone && !onFast ? 26.0 : 0.0))
        ],
        notch: () => more(onFast),
      ),
    );
  }

  /// ความคืบหน้าคำสั่งทำเป็นรอบแบบภาพ (แถวในการ์ดคำสั่ง): ช่องละรอบ
  /// ทำแล้ว = เขียว · รอบถัดไป = สีหลัก (เลยเวลา = แดง) · ยังไม่ถึง = เทา · ท้ายแถบ = นาฬิกา + เวลารอบถัดไป
  Widget _roundPips(int done, int total, DateTime next, bool overdue) {
    final c = overdue ? _red : _blue;
    final w = (96.0 / total).clamp(8.0, 20.0);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < total; i++) ...[
        if (i > 0) const SizedBox(width: 3.0),
        Container(
          width: w,
          height: 6.0,
          decoration: BoxDecoration(
            color: i < done
                ? _green
                : i == done
                    ? c
                    : const Color(0xFFE3E6EA),
            borderRadius: BorderRadius.circular(3.0),
          ),
        ),
      ],
      const SizedBox(width: 8.0),
      Icon(overdue ? Icons.alarm_rounded : Icons.schedule_rounded,
          size: 14.0, color: c),
      const SizedBox(width: 3.0),
      Text(_taskClock(next),
          style: _num(12.0, color: c, weight: FontWeight.w700)),
    ]);
  }

  String _taskClock(DateTime d) => _clock(
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}');

  /// แถวงาน: ชื่องาน · เวลาสั่ง/รอบวัด · ปุ่ม "รับคำสั่ง" ขวาสุด (ไม่มีปุ่มเตือน/ตรวจซ้ำ)
  /// เสร็จแล้ว = ชื่อสีจาง + ใครทำ/เวลาเสร็จ + ป้ายเขียว "เสร็จแล้ว"
  /// compact = แถวเดียวเตี้ย (การ์ดในผังเตียง): ชื่อ 1 บรรทัด + เวลาต่อท้ายเล็ก วงติ๊กเล็ก
  Widget _taskCheckRow(_Task t,
      {bool compact = false,
      bool first = false,
      double inset = 16.0,
      bool icon = false}) {
    final done = _isDone(t.title);
    final at = _taskDoneAt[t.title];
    final rec = _taskRounds[_roundKey(t)];
    final partial = !done && rec != null && rec.isNotEmpty;
    // ทำเป็นรอบ (×N ทุก …) ที่ทำไปบางรอบ: ทำไปกี่รอบจากทั้งหมด + เวลารอบถัดไป
    // เลยเวลารอบถัดไปแล้ว = บอกว่าถึงรอบไหน (สีแดงแบบป้ายเกินเวลา)
    final spec = partial ? _soRoundSpec('${t.title} ${t.detail}') : null;
    final next = spec == null ? null : rec!.last.$2.add(spec.$2);
    final overdue = next != null && !DateTime.now().isBefore(next);
    // ไม่บอกผู้ทำในการ์ดนี้ (ดูได้ในแท็บคำสั่งแพทย์) เหลือแค่รอบ/เวลา
    // รู้จำนวนรอบ + ระยะห่าง = แถบรอบแบบภาพแทนข้อความ (_roundPips)
    final meta = partial
        ? spec == null
            ? 'ทำแล้ว ${rec.length} รอบ ล่าสุด ${_taskClock(rec.last.$2)}'
            : ''
        : done
            ? 'เสร็จ${at == null ? '' : ' ${_taskClock(at)}'}'
            : t.detail.startsWith('รอบที่')
                ? 'วัด ${_clock(t.time)} ${t.detail}'
                // fast track: แฟ้ม + เป้าเวลา
                : t.time.isEmpty
                    ? t.detail
                    : 'สั่ง ${_clock(t.time)}';
    // แถวแบบ V/S ในซักประวัติ: ไอคอนวง (เสร็จ = เช็กเขียว) · ชื่อ · บรรทัดสถานะ · ลูกศร
    // แตะได้ทั้งแถว = รับคำสั่ง (ยังไม่เสร็จ) · ด่วน = ป้ายแดงต่อท้ายชื่อ
    final ft = t.time.isEmpty && !t.detail.startsWith('รอบที่');
    return _gListRow(
      first: first,
      compact: compact,
      inset: inset,
      // การ์ดคำสั่ง/Fast track ในภาพรวม: ไม่มีไอคอนหน้าแถว (หน้า Fast track เต็มมี)
      // เหรียญสถานะ 2.5D (กฎ: ไอคอนสถานะใช้ _SoStatusCoin เสมอ) · เสร็จ / ทำไปบางรอบ / รอทำ
      lead: !icon
          ? null
          : done
              ? const _SoStatusCoin.done()
              : partial
                  ? const _SoStatusCoin.next()
                  : ft
                      ? const _SoStatusCoin.wait(icon: 'ph-lightning')
                      : const _SoStatusCoin.wait(),
      title: t.title,
      note: !done && t.urgent ? 'ด่วน' : null,
      noteColor: _red,
      sub: meta,
      subRow: spec == null
          ? null
          : _roundPips(rec!.length, spec.$1, next!, overdue),
      subColor: done
          ? _green
          : overdue
              ? _red
              : partial
                  ? _blue
                  : _ink3,
      dim: done,
      // รับคำสั่งทำที่ขั้น "รับคำสั่งแพทย์" ใน workflow เท่านั้น: แตะ = เปิดขั้นนั้น
      // แพทย์: เปิดคำสั่งนั้นในแท็บคำสั่งแพทย์ฝั่งซ้าย (ดูหรือแก้คำสั่ง) ไม่ใช่ขั้นรับคำสั่งของพยาบาล
      onTap: !ErSession.instance.isNurse
          ? () {
              HapticFeedback.selectionClick();
              // การ์ดบนหน้าหลัก (ยังไม่เปิดหน้าผู้ป่วย): เปิดหน้าผู้ป่วยที่แท็บคำสั่งแพทย์ก่อน
              // แล้วค่อยเลื่อนไปที่รายการหลังหน้าโหลดเสร็จ (_simulateLoad 600 มิลลิวินาที)
              if (!_detail) {
                _openDetail(_caseP(), tab: 3);
                Future<void>.delayed(const Duration(milliseconds: 700), () {
                  if (mounted && _detail) _soGoTo(t.title);
                });
                return;
              }
              _soGoTo(t.title);
              if (_detailTab != 3) setState(() => _detailTab = 3);
            }
          // พยาบาล: ทั้งสองฝั่งไปที่รายการนี้พร้อมรับ · ขวา = ขั้นรับคำสั่งแพทย์ที่หน้ากรอกของรายการ
          // ซ้าย = แท็บคำสั่งแพทย์เลื่อนไปที่การ์ดของรายการ (รับแล้ว = เปิดค่าที่บันทึกมาแก้)
          : () {
              HapticFeedback.selectionClick();
              if (_detailTab != 3) setState(() => _detailTab = 3);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _soGoTo(t.title);
              });
              _recvGo(t.title);
            },
    );
  }

  /// รับคำสั่ง: อธิบายว่าจะบันทึกอะไร แล้วเลื่อน "ทำเสร็จ" เพื่อยืนยัน
  /// ประเภทงานสำหรับหน้าบันทึกผล: vs (วัดสัญญาณชีพ/คะแนน) · med (ให้ยา) · proc (หัตถการ) · other
  String _taskKind(_Task t) {
    final n = t.title.toLowerCase();
    // DTX = เจาะน้ำตาลปลายนิ้ว: บันทึกค่าน้ำตาลช่องเดียว (ไม่ใช่ชุดสัญญาณชีพ)
    if (RegExp(r'dtx|cbg|น้ำตาล|glucose').hasMatch(n)) return 'dtx';
    // SOS score = คะแนนช่องเดียว (ไม่ใช่ชุดสัญญาณชีพ)
    if (RegExp(r'\bsos\b').hasMatch(n)) return 'sos';
    if (RegExp(r'v/s|vital|สัญญาณชีพ|neuro|bp|ความดัน|o2 sat').hasMatch(n)) {
      return 'vs';
    }
    for (final r in _soRoundsOf(_caseP().hn)) {
      if (!r.items.any((o) => o.$1 == t.title)) continue;
      return switch (_soRoundCatOf(r, t.title)) {
        'Medication' => 'med',
        'Procedure' => 'proc',
        _ => 'other',
      };
    }
    return RegExp(r'\b(iv|im|sc|po|mg|ml|tab)\b').hasMatch(n) ? 'med' : 'other';
  }

  /// ค่าสัญญาณชีพจากหน้าบันทึกผล → ลงข้อมูลสัญญาณชีพของเคส (กราฟ/การ์ด V/S ใช้ชุดเดียวกัน)
  /// ช่องที่เว้นว่างใช้ค่าล่าสุดเดิม (แบบลิ้นชักบันทึกสัญญาณชีพ) · ไม่มีค่าเลย = ไม่ลง
  void _taskVsToCase(Map<String, String> m, DateTime at) {
    double? n(String k) =>
        double.tryParse((m[k] ?? '').replaceAll(RegExp(r'[^0-9.]'), ''));
    final bp = RegExp(r'(\d{2,3})\s*/\s*(\d{2,3})').firstMatch(m['BP'] ?? '');
    final sbp = bp == null ? null : double.parse(bp.group(1)!);
    final dbp = bp == null ? null : double.parse(bp.group(2)!);
    final hr = n('HR'), rr = n('RR'), spo2 = n('SpO₂'), bt = n('BT');
    if ([sbp, hr, rr, spo2, bt].every((x) => x == null)) return;
    final c = erCaseOf(_caseP().hn);
    // ผู้ป่วยใหม่ยังไม่มีค่าเดิมให้เติม: ต้องได้ครบทุกค่าก่อน
    if (c.times.isEmpty && [sbp, dbp, hr, rr, spo2, bt].any((x) => x == null)) {
      return;
    }
    erVsAdd(
      c.hn,
      '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}',
      hr ?? c.hr.last,
      sbp ?? c.sbp.last,
      dbp ?? c.dbp.last,
      spo2 ?? c.spo2.last,
      rr ?? c.rr.last,
      bt ?? c.bt.last,
    );
    setState(() {});
  }

  /// ช่องหน้าบันทึกผลตามประเภทงาน (vs / med / proc / other) + หมายเหตุ
  /// ใช้ร่วมกันระหว่างแผ่นรับคำสั่งกับหน้าย่อยในขั้นรับคำสั่งแพทย์
  /// [stacked] = ชื่อช่องอยู่บน ช่องกรอกเต็มกว้าง (แบบหน้าระบุรายละเอียดคำสั่ง _soFieldLabel / _soChips)
  /// ใช้ในหน้ากรอกขั้นรับคำสั่งแพทย์ · ไม่ระบุ = ชื่อซ้าย ช่องขวา (แผ่นรับคำสั่ง)
  List<Widget> _taskRecFields(
      String kind, Map<String, String> m, void Function(VoidCallback) set,
      {bool stacked = false, bool showErr = false}) {
    Widget row(String k, Widget control) => stacked
        ? Padding(
            padding: const EdgeInsets.fromLTRB(8.0, 4.0, 8.0, 12.0),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [_soFieldLabel(k), control]),
          )
        : Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: Row(children: [
              SizedBox(
                width: 120.0,
                child: Text(k,
                    style: _t(13.5, color: _ink2, weight: FontWeight.w500)),
              ),
              Expanded(child: control),
            ]),
          );
    // ช่องตัวเลขรับเฉพาะตัวเลข · ช่องบังคับ/ค่าไม่ผ่าน = เตือนใต้ช่องเมื่อ [showErr]
    Widget field(String k, {String? hint, bool num = false, bool req = false}) {
      final err = showErr
          ? _mErr(_MField(k, type: num ? 'num' : 'text', req: req), m[k])
          : null;
      // มือถือ ช่องข้อความ: แตะ = แผ่นพิมพ์ติดคีย์บอร์ด (_ptQuickInput แบบ HPI) ไม่พิมพ์ในหน้า
      // (กฎมือถือ quick input · ผู้ใช้ 2026-12-16 "flow รับคำสั่งของพยบยังไม่ mobile")
      if (_ptPhone && !num) {
        final v = (m[k] ?? '').trim();
        return row(
          req ? '$k *' : k,
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _Press(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () async {
                  final r = await _ptQuickInput(m[k] ?? '', k);
                  if (r == null || !mounted) return;
                  set(() => m[k] = r.trim());
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48.0),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14.0, vertical: 12.0),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F5F7),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Text(v.isEmpty ? (hint ?? 'ระบุข้อมูล') : v,
                      style: v.isEmpty
                          ? _t(14.0, color: _ink3)
                          : _t(15.0, color: _inkTitle)),
                ),
              ),
            ),
            if (err != null) ...[
              const SizedBox(height: 4.0),
              Text(err, style: _t(12.5, color: _red, weight: FontWeight.w600)),
            ],
          ]),
        );
      }
      return row(
        req ? '$k *' : k,
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextFormField(
            key: ValueKey('rec-$k'),
            initialValue: m[k],
            keyboardType: num
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.text,
            inputFormatters: num ? _mNumFormat() : null,
            onChanged: (v) {
              m[k] = v;
              if (showErr) set(() {});
            },
            style: _t(15.0, color: _inkTitle, weight: FontWeight.w600),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: _t(14.0, color: _ink3),
              filled: true,
              fillColor: const Color(0xFFF4F5F7),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide.none),
            ),
          ),
          if (err != null) ...[
            const SizedBox(height: 4.0),
            Text(err, style: _t(12.5, color: _red, weight: FontWeight.w600)),
          ],
        ]),
      );
    }

    return [
      ...switch (kind) {
        'vs' => [
            field('BP', hint: '120/80 mmHg'),
            field('HR', hint: 'ครั้ง/นาที', num: true),
            field('RR', hint: 'ครั้ง/นาที', num: true),
            field('SpO₂', hint: '%', num: true),
            field('BT', hint: '°C', num: true),
            field('Pain score', hint: '0–10', num: true),
          ],
        // ยา: ให้ตามที่แพทย์สั่ง (ขนาด/ทาง ไม่กรอกซ้ำ) · อาการไม่พึงประสงค์ = เขียนในหมายเหตุ
        'med' => const <Widget>[],
        // หัตถการ: บันทึกผู้ทำ ผู้ช่วย เวลาที่ทำแล้ว · ทำไม่สำเร็จ = เขียนเหตุผลในหมายเหตุ
        'proc' => const <Widget>[],
        'dtx' => [
            field('ค่าน้ำตาล (DTX)', hint: 'mg/dL', num: true, req: true),
          ],
        'sos' => [
            field('SOS score', hint: 'คะแนน', num: true, req: true),
          ],
        // นอกเหนือจากฟอร์มที่มี (V/S DTX ยา หัตถการ) = หมายเหตุอย่างเดียว
        _ => const <Widget>[],
      },
      field('หมายเหตุ', hint: 'ไม่บังคับ'),
    ];
  }

  /// ข้อมูลรอบของคำสั่งที่ทำซ้ำ: n รอบ · รอบปัจจุบัน (0-based) · ใครทำ/เมื่อไรของแต่ละรอบ
  /// own = บันทึกรอบในคำสั่งนี้เอง (×N) · ไม่ใช่ = แต่ละรอบเป็นงานแยก ("รอบที่ i/n")
  ({int n, int cur, List<(String, DateTime)?> done, bool own})? _taskRoundInfo(
      _Task t) {
    final rm = RegExp(r'รอบที่\s*(\d+)\s*/\s*(\d+)').firstMatch(t.detail);
    if (rm != null) {
      final i = int.parse(rm.group(1)!), n = int.parse(rm.group(2)!);
      // รอบอื่นคืองานชื่อเดียวกัน (ก่อนวงเล็บเวลา) ที่ detail เป็น "รอบที่ k/n"
      final base = t.title.split(' (').first;
      final done = <(String, DateTime)?>[
        for (var k = 1; k <= n; k++)
          () {
            for (final o in _allTasks) {
              if (o.title.split(' (').first == base &&
                  o.detail.startsWith('รอบที่ $k/$n') &&
                  _isDone(o.title)) {
                final at = _taskDoneAt[o.title];
                return at == null ? null : (_taskDoneBy[o.title] ?? '', at);
              }
            }
            return null;
          }(),
      ];
      return (n: n, cur: (i - 1).clamp(0, n - 1), done: done, own: false);
    }
    final xm = RegExp(r'[×x]\s*(\d+)\s*$').firstMatch(t.title);
    final n = xm == null ? 0 : int.parse(xm.group(1)!);
    if (n < 2) return null;
    final recs = _taskRounds[_roundKey(t)] ?? const [];
    return (
      n: n,
      cur: recs.length.clamp(0, n),
      done: [for (var k = 0; k < n; k++) k < recs.length ? recs[k] : null],
      own: true,
    );
  }

  void _taskNotice(String msg) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

  /// วินิจฉัย (สูงสุด 3 รายการ) พร้อมรหัส ICD-10
  /// วินิจฉัย (ภาษาเดียวกับรายการ Diagnosis Text ในเมนูแพทย์): แถวละคำวินิจฉัย
  /// ชื่อ (ตัวหนา) · ผู้วินิจฉัย · pill รหัส ICD-10 (เหรียญประเภท + รหัส + ชื่อประเภท) · เส้นคั่นบาง
  Widget _bentoDx() {
    // รุนแรงก่อน: critical → urgent → normal (คงลำดับเดิมในระดับเดียวกัน)
    final dx = [
      for (final lv in ErLevel.values)
        for (final d in _case.dx)
          if (d.level == lv) d
    ];
    final by = {
          for (final r in erTablesFor(_case.hn, ErTab.overview).first.rows)
            r[0]: r[1]
        }['แพทย์เจ้าของไข้'] ??
        '';
    // แพทย์บันทึกในเมนูวินิจฉัยแล้ว (เคสที่เปิดอยู่) = ใช้รายการนั้น: ข้อความ · ผู้บันทึก เวลา · รหัสที่ผูก + ประเภทจริง
    final st = [for (var i = 0; i < _steps.length; i++) i]
            .where(_isDxStep)
            .firstOrNull ??
        -1;
    final live = <(String, String, List<(String, String)>)>[];
    if (st >= 0 && _speechHn == _case.hn && st < _filled.length) {
      final keep = _speechStep;
      _speechStep = st; // helper ของเมนูวินิจฉัยอ่านจากขั้นปัจจุบัน
      try {
        final items = _multiItems(_filled[st][_dxTextLabel]);
        final icd = _multiItems(_filled[st][_icd10Label], icd: true);
        final codes = _icd10Codes();
        final src = _icdSrcMap();
        final by = _byMap(_dxTextLabel), at = _atMap(_dxTextLabel);
        for (final d in items) {
          live.add((
            d,
            [by[d] ?? '', if (at[d] case final t?) _clock(t)]
                .where((x) => x.isNotEmpty)
                .join('  '),
            [
              for (final (i, e) in icd.indexed)
                if (src[e] == d)
                  (_icdRowSplit(e, codes).$1, _diagTypeOf(icd, i))
            ],
          ));
        }
      } finally {
        _speechStep = keep;
      }
    }
    Widget liveRow(int k) {
      final (text, who, cs) = live[k];
      return Container(
        // ชิดแนวเดียวกับหัวการ์ด (ไม่เยื้อง) · ระยะบนล่างกระชับ
        padding: const EdgeInsets.symmetric(vertical: 10.0),
        decoration: BoxDecoration(
          border: k == 0
              ? null
              : const Border(
                  top: BorderSide(color: Color(0xFFE8EAED), width: 0.5)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text,
              style: _t(16.0,
                  color: _inkTitle, weight: FontWeight.w600, height: 1.3)),
          if (who.isNotEmpty) ...[
            const SizedBox(height: 2.0),
            Text(who, style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
          ],
          if (cs.isNotEmpty) ...[
            const SizedBox(height: 8.0),
            Wrap(spacing: 6.0, runSpacing: 6.0, children: [
              for (final (code, t) in cs)
                Container(
                  padding: const EdgeInsets.fromLTRB(4.0, 4.0, 12.0, 4.0),
                  decoration: const ShapeDecoration(
                      color: Color(0xFFF1F3F4), shape: StadiumBorder()),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    _typeDot(t, 20.0),
                    const SizedBox(width: 6.0),
                    Text(code,
                        style:
                            _num(13.0, color: _blue, weight: FontWeight.w700)),
                    const SizedBox(width: 6.0),
                    Text(_diagTypes.firstWhere((x) => x.$1 == t).$2,
                        style: _t(12.0, color: _ink2, weight: FontWeight.w500)),
                  ]),
                ),
            ]),
          ],
        ]),
      );
    }

    Widget row(ErDx d, int k) {
      // ประเภทการวินิจฉัย: รายการแรก = 1 Principal · ที่เหลือ = 2 Comorbidity
      final t = k == 0 ? '1' : '2';
      final tName = _diagTypes.firstWhere((x) => x.$1 == t).$2;
      return Container(
        // ชิดแนวเดียวกับหัวการ์ด (ไม่เยื้อง) · ระยะบนล่างกระชับ
        padding: const EdgeInsets.symmetric(vertical: 10.0),
        decoration: BoxDecoration(
          border: k == 0
              ? null
              : const Border(
                  top: BorderSide(color: Color(0xFFE8EAED), width: 0.5)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(d.text,
              style: _t(16.0,
                  color: _inkTitle, weight: FontWeight.w600, height: 1.3)),
          if (by.isNotEmpty && by != '-') ...[
            const SizedBox(height: 2.0),
            Text(by, style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
          ],
          if (d.icd10 != null) ...[
            const SizedBox(height: 8.0),
            Container(
              padding: const EdgeInsets.fromLTRB(4.0, 4.0, 12.0, 4.0),
              decoration: const ShapeDecoration(
                  color: Color(0xFFF1F3F4), shape: StadiumBorder()),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _typeDot(t, 20.0),
                const SizedBox(width: 6.0),
                Text(d.icd10!,
                    style: _num(13.0, color: _blue, weight: FontWeight.w700)),
                const SizedBox(width: 6.0),
                Text(tName,
                    style: _t(12.0, color: _ink2, weight: FontWeight.w500)),
              ]),
            ),
          ],
        ]),
      );
    }

    return _bentoCard(
      title: 'วินิจฉัย',
      sub: 'คำวินิจฉัยของแพทย์และรหัส ICD-10',
      art: 'assets/images/er_dx_doctor_t.png',
      smallArt: true,
      child: live.isNotEmpty
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var k = 0; k < live.length; k++)
                _Appear(index: k, child: liveRow(k)),
            ])
          : dx.isEmpty
              ? Text('ยังไม่มีการวินิจฉัย',
                  style: _t(13.0, color: _ink3, weight: FontWeight.w500))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                      for (final (k, d) in dx.indexed)
                        _Appear(index: k, child: row(d, k)),
                    ]),
    );
  }

  /// ทางลัด Progress note: ข้อความล่าสุด หรือชวนเริ่มเขียน
  Widget _bentoProgress() {
    final text = _progress[_case.hn]?.text.trim() ?? '';
    return _bentoTile(
      icon: Icons.edit_note_rounded,
      title: 'Progress note',
      onTap: () => setState(() => _detailTab = 10),
      child: Text(text.isEmpty ? 'ยังไม่ได้เขียน' : text,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: _t(10.5,
              color: text.isEmpty ? _ink3 : _ink,
              weight: FontWeight.w500,
              height: 1.35)),
    );
  }
}

/// แฟ้มหนีบกระดาษแบบ 2D flat (สี Google): แผ่นรองฟ้า · กระดาษขาว · ตัวหนีบเหลือง
/// บนกระดาษมีเช็กเขียว 2 บรรทัด + บรรทัดเทาว่าง (คำสั่งที่ยังไม่ทำ)
/// แฟ้มหนีบกระดาษบนการ์ดคำสั่งแพทย์: โผล่ขึ้น เล่นท่า ค้างนิ่ง 15 วิ แล้ววนรอบ
/// เช็กและข้อความวาดเข้าทีละแถว ค้างไว้ จางหาย แล้ววาดใหม่
class _ClipboardHero extends StatefulWidget {
  const _ClipboardHero({super.key});

  @override
  State<_ClipboardHero> createState() => _ClipboardHeroState();
}

class _ClipboardHeroState extends State<_ClipboardHero>
    with TickerProviderStateMixin {
  // หนึ่งรอบ 11.8 วิ: appear 1.8 วิ (แฟ้มโผล่ + เช็ก/ข้อความวาด) · idle 10 วิ
  // (มุมกระดาษพับลงแล้วคลี่ระหว่าง idle) · แล้ววนกลับ appear ใหม่
  late final AnimationController _in = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 5800));
  late final AnimationController _loop = AnimationController(vsync: this);
  Timer? _rest;

  // เล่นถึงคลี่มุมเสร็จ (4.5 วิ) แล้วค้างนิ่ง 15 วิ ค่อยเล่นท่าออกแล้ววนใหม่
  // ช่วงค้าง controller หยุด = ไม่ขอเฟรม (ไม่บังคับ composite ฉาก 3D ทุก vsync)
  static const _hold = 4.5 / 5.8;

  @override
  void initState() {
    super.initState();
    _cycle();
  }

  Future<void> _cycle() async {
    while (mounted) {
      try {
        await _in.animateTo(_hold).orCancel;
        final rest = Completer<void>();
        _rest = Timer(const Duration(seconds: 15), rest.complete);
        await rest.future;
        if (!mounted) return;
        await _in.forward().orCancel;
        _in.value = 0.0;
      } on TickerCanceled {
        return;
      }
    }
  }

  @override
  void dispose() {
    _rest?.cancel();
    _in.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_in, _loop]),
      builder: (context, _) {
        // ไม่มี idle ยาว: จบท่าพับแล้วออก แล้ววนเข้าใหม่ทันที
        const total = 5.8, appear = 1.8;
        final sec = _in.value * total;
        final t = (sec / appear).clamp(0.0, 1.0);
        // appear: 0–0.45 แฟ้มโผล่ · 0.4–1 เช็ก/ข้อความวาดทีละแถว
        final e = Curves.easeOutBack
            .transform(const Interval(0.0, 0.45).transform(t));
        final reveal = const Interval(0.4, 1.0).transform(t);
        // idle: พับมุม + ดึง 3 จังหวะ · ก่อนวนใหม่จางออก 0.4 วิสุดท้าย
        double fold = 0.0;
        // พับลงครั้งเดียว (2.2–2.6) → ค้างแล้วดึงเบา ๆ 3 จังหวะ (2.6–4.1) → คลี่กลับ (4.1–4.5)
        if (sec > 2.2 && sec < 4.5) {
          fold = sec < 2.6
              ? Curves.easeOutCubic.transform((sec - 2.2) / 0.4)
              : sec < 4.1
                  ? 1.0 + 0.12 * math.sin(((sec - 2.6) % 0.5) / 0.5 * math.pi)
                  : 1.0 - Curves.easeInOutCubic.transform((sec - 4.1) / 0.4);
        }
        // ออกก่อนวนใหม่ (สะท้อนท่าเข้า): เช็ก/ข้อความหดกลับ 0.5 วิ แล้วแฟ้มจมลง
        // หมุนเอียงไปท่าเริ่มต้นเดียวกับตอนเข้า 0.6 วิ → รอบใหม่ต่อได้ไม่สะดุด
        final erase = ((sec - (total - 1.1)) / 0.5).clamp(0.0, 1.0);
        final sink = Curves.easeInCubic
            .transform(((sec - (total - 0.6)) / 0.6).clamp(0.0, 1.0));
        final pos = sink > 0 ? 1.0 - sink : e;
        final shown = erase > 0 ? reveal * (1.0 - erase) : reveal;
        return Opacity(
          opacity: const Interval(0.0, 0.2).transform(t) *
              (1.0 - const Interval(0.5, 1.0).transform(sink)),
          child: Transform.translate(
            offset: Offset(0.0, 40.0 * (1.0 - pos)),
            child: Transform.rotate(
              angle: -0.35 * (1.0 - pos),
              // ซ้อนหลายชั้นตามแกนลึก (z) = เห็นสันหนาของแผ่นรองและปึกกระดาษ
              child: Stack(fit: StackFit.expand, children: [
                for (var i = 6; i >= 1; i--)
                  Transform(
                    alignment: Alignment.center,
                    transform: _clipTilt(-i * 1.2),
                    child: CustomPaint(painter: _ClipArt(layer: 1)),
                  ),
                for (var i = 3; i >= 1; i--)
                  Transform(
                    alignment: Alignment.center,
                    transform: _clipTilt(i * 0.9),
                    child: CustomPaint(painter: _ClipArt(layer: 2)),
                  ),
                Transform(
                  alignment: Alignment.center,
                  transform: _clipTilt(3.6),
                  child:
                      CustomPaint(painter: _ClipArt(reveal: shown, fold: fold)),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

/// มุมเอียงของแฟ้ม (perspective) เลื่อนตามแกนลึก z ก่อนหมุน
Matrix4 _clipTilt(double z) => Matrix4.identity()
  ..setEntry(3, 2, 0.0022)
  ..rotateX(0.28)
  ..rotateY(-0.42)
  ..rotateZ(0.12)
  ..translate(0.0, 0.0, z);

class _ClipArt extends CustomPainter {
  /// 0 = หน้าเต็ม · 1 = สันแผ่นรอง · 2 = ขอบปึกกระดาษ
  const _ClipArt({this.layer = 0, this.reveal = 1.0, this.fold = 0.0})
      : fade = 1.0;
  final int layer;

  /// ความทึบของเช็ก/ข้อความ (สงวนไว้)
  final double fade;

  /// 0..1 มุมบนขวาของกระดาษพับลง (idle)
  final double fold;

  /// 0..1 เช็กและเส้นข้อความบนกระดาษวาดเข้าทีละแถว (appear)
  final double reveal;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final board = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.1, w * 0.84, h * 0.88),
        Radius.circular(w * 0.12));
    if (layer == 1) {
      canvas.drawRRect(board, Paint()..color = const Color(0xFF1A5BC4));
      return;
    }
    canvas.drawRRect(board, Paint()..color = const Color(0xFF4285F4));
    // กระดาษ
    final paper = RRect.fromRectAndRadius(
        // ขอบแผ่นรองบาง: กระดาษกินพื้นที่เกือบเต็มแผ่นรอง
        Rect.fromLTWH(
            w * 0.13, h * 0.14, w * 0.74, h * 0.80), // ขอบบนแตะใต้คลิปหนีบพอดี
        Radius.circular(w * 0.07));
    if (layer == 2) {
      canvas.drawRRect(paper, Paint()..color = const Color(0xFFE3E7EE));
      return;
    }
    canvas.drawRRect(paper, Paint()..color = Colors.white);
    // มุมพับบนขวา: ตัดมุมกระดาษ (เห็นแผ่นรองฟ้า) + แผ่นพับเทาอ่อนพร้อมเงา
    if (fold > 0.001) {
      final r = paper.outerRect;
      final d = w * 0.17 * fold;
      final tr = r.topRight;
      canvas.drawPath(
          Path()
            ..moveTo(tr.dx - d, tr.dy)
            ..lineTo(tr.dx, tr.dy)
            ..lineTo(tr.dx, tr.dy + d)
            ..close(),
          Paint()..color = const Color(0xFF4285F4));
      final flap = Path()
        ..moveTo(tr.dx - d, tr.dy)
        ..lineTo(tr.dx - d, tr.dy + d)
        ..lineTo(tr.dx, tr.dy + d)
        ..close();
      canvas.drawPath(
          flap.shift(Offset(-w * 0.012, h * 0.012)),
          Paint()
            ..color = const Color(0x33000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5));
      canvas.drawPath(flap, Paint()..color = const Color(0xFFE8EAED));
    }
    // บรรทัด: เช็กเขียว 2 บรรทัดบน · วงเทาบรรทัดล่าง
    final check = Paint()
      ..color = const Color(0xFF34A853)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final line = Paint()
      ..color = const Color(0xFFDADCE0)
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;
    // แต่ละแถวเริ่มห่างกัน: เช็กลากเส้นเข้า แล้วเส้นข้อความยืดออกตาม
    Path part(Path p, double k) {
      if (k <= 0) return Path();
      final out = Path();
      for (final m in p.computeMetrics()) {
        out.addPath(
            m.extractPath(0, m.length * k.clamp(0.0, 1.0)), Offset.zero);
      }
      return out;
    }

    for (var i = 0; i < 3; i++) {
      final y = h * (0.34 + i * 0.15);
      final x0 = w * 0.28;
      final k = ((reveal - i * 0.22) / 0.45).clamp(0.0, 1.0);
      if (k <= 0) continue;
      final kc = (k / 0.45).clamp(0.0, 1.0);
      final kl = ((k - 0.35) / 0.65).clamp(0.0, 1.0);
      if (i < 2) {
        canvas.drawPath(
            part(
                Path()
                  ..moveTo(x0, y)
                  ..lineTo(x0 + w * 0.05, y + h * 0.04)
                  ..lineTo(x0 + w * 0.13, y - h * 0.04),
                kc),
            check);
      } else {
        canvas.drawCircle(
            Offset(x0 + w * 0.06, y),
            w * 0.05 * Curves.easeOutBack.transform(kc),
            Paint()
              ..color = const Color(0xFFDADCE0)
              ..style = PaintingStyle.stroke
              ..strokeWidth = w * 0.035);
      }
      if (kl > 0) {
        final xs = x0 + w * 0.2, xe = w * 0.68;
        canvas.drawLine(Offset(xs, y), Offset(xs + (xe - xs) * kl, y), line);
      }
    }
    // ตัวหนีบเหลือง + ห่วง
    final clip = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.3, h * 0.04, w * 0.4, h * 0.14),
        Radius.circular(w * 0.05));
    canvas.drawRRect(clip, Paint()..color = const Color(0xFFFBBC04));
    canvas.drawCircle(Offset(w * 0.5, h * 0.06), w * 0.06,
        Paint()..color = const Color(0xFFFBBC04));
    canvas.drawCircle(
        Offset(w * 0.5, h * 0.06), w * 0.025, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ClipArt old) =>
      old.layer != layer || old.reveal != reveal || old.fold != fold;
}

/// ปุ่มกดค้างยืนยัน: กดค้าง 1.2 วิ พื้นเขียวกระจายจากกลาง ครบ = ยืนยัน · ปล่อยก่อน = ถอยกลับ
/// (ชื่อเดิม _SlideConfirm คงไว้ ผู้เรียกไม่ต้องแก้)
class _SlideConfirm extends StatefulWidget {
  const _SlideConfirm(
      {super.key,
      required this.label,
      required this.style,
      required this.onDone,
      this.canStart});

  final String label;
  final TextStyle style;
  final VoidCallback onDone;

  /// ตรวจก่อนเริ่มกดค้าง · false = ไม่เริ่มนับ (เช่น ฟอร์มยังไม่ผ่าน)
  final bool Function()? canStart;

  @override
  State<_SlideConfirm> createState() => _SlideConfirmState();
}

class _SlideConfirmState extends State<_SlideConfirm>
    with TickerProviderStateMixin {
  /// แรงกด 0..1: วงปลายนิ้ว + วงจางนำหน้า โผล่ตอนแตะ หดหายพร้อมวงหลักตอนปล่อย (ไม่กระตุก)
  late final AnimationController _p = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 160));
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..addListener(_tick)
    ..addStatusListener((st) {
      if (st == AnimationStatus.completed && !_fired) {
        HapticFeedback.heavyImpact();
        setState(() => _fired = true);
        // ให้เห็นสถานะสำเร็จ (เขียวเต็ม + ✓ เด้ง) ครู่หนึ่งก่อนปิด sheet
        Future.delayed(const Duration(milliseconds: 380), () {
          if (mounted) widget.onDone();
        });
      }
    });
  bool _fired = false;
  bool _held = false;
  int _step = 0;

  /// idle motion: เด้งขึ้นเบา ๆ เป็นจังหวะ (ปุ่ม + มือ) ชวนให้กดค้าง · หยุดตอนกด/สำเร็จ
  late final AnimationController _idle = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat();

  /// 0..1 ของเด้งช่วงต้นรอบ (ที่เหลือ = พัก) · เด้ง 2 ครั้งแรงลดลง
  double get _bounce {
    if (_held || _fired) return 0.0;
    final t = _idle.value / 0.32;
    if (t >= 1.0) return 0.0;
    return math.sin(t * math.pi * 2.0).abs() * (1.0 - t);
  }

  /// จุดที่นิ้วกด (พิกัดในปุ่ม) = ศูนย์กลางวงเขียวที่ขยายออก
  Offset _at = Offset.zero;

  // สั่นเบา ๆ ทุก 1 ใน 4 ระหว่างกดค้าง (รู้สึกว่ากำลังเดิน)
  void _tick() {
    final k = (_c.value * 4).floor();
    if (_held && k > _step && k < 4) HapticFeedback.selectionClick();
    _step = k;
  }

  @override
  void dispose() {
    _idle.dispose();
    _c.dispose();
    _p.dispose();
    super.dispose();
  }

  void _down() {
    if (_fired) return;
    if (widget.canStart?.call() == false) return;
    HapticFeedback.lightImpact();
    setState(() => _held = true);
    _p.forward();
    _c.forward();
  }

  void _up() {
    if (_fired) return;
    setState(() => _held = false);
    // ปล่อยก่อนครบ = วงหดกลับต่อเนื่องเส้นเดียว (ค่าถูก ease ตอนวาดอยู่แล้ว ไม่ ease ซ้ำ)
    // วงปลายนิ้ว/วงจางหดไปพร้อมกัน จบที่ศูนย์พร้อมกัน
    final ms = (420 * _c.value).round() + 180;
    _c.animateBack(0.0, duration: Duration(milliseconds: ms));
    _p.animateBack(0.0,
        duration: Duration(milliseconds: ms), curve: Curves.easeInCubic);
  }

  @override
  Widget build(BuildContext context) {
    const h = 56.0;
    // ปุ่มรองพื้นเทา (ไม่แย่งปุ่มหลัก) · กดค้าง = เขียวเติมจากซ้าย · ครบ = เขียวเต็ม ✓
    // มือถือ (พื้นหน้า EFF4F8 เทาจางกลืนพื้น) = ปุ่มหลักกรมท่า ตัวขาว · แท็บเล็ต = รองพื้นเทาเหมือนเดิม
    // (ผู้ใช้ 2026-12-16 "มองแทบไม่เห็นปุ่ม")
    final phone = MediaQuery.sizeOf(context).width < 600.0;
    final idleBg = phone ? _blue : const Color(0xFFF1F3F4);
    // ฟังนิ้วตรง ๆ (Listener) ไม่ใช่ tap ของ GestureDetector: หน้า ER ห่อ SelectionArea ไว้ (กดค้าง = เลือกข้อความ)
    // กดค้างเกิน ~0.5 วิ ท่าเลือกข้อความชนะ tap ถูกยกเลิก = ปล่อยก่อนครบเสมอ
    // (ผู้ใช้ 2026-12-16 "กดค้างรับคำสั่งไม่ทำงาน") · ปิดการเลือกข้อความในตัวปุ่ม · ลากนิ้วออกห่าง = ยกเลิก
    return SelectionContainer.disabled(
        child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        _at = e.localPosition;
        _down();
      },
      onPointerMove: (e) {
        if (_held && (e.localPosition - _at).distance > 48.0) _up();
      },
      onPointerUp: (_) {
        if (_held) _up();
      },
      onPointerCancel: (_) {
        if (_held) _up();
      },
      // กดลง = ยุบนุ่ม · ปล่อย = เด้งกลับ (easeOutBack) · สำเร็จ = พองนิดแล้วคืน
      child: AnimatedScale(
        scale: _fired
            ? 1.0
            : _held
                ? 0.97
                : 1.0,
        duration: Duration(milliseconds: _held ? 180 : 420),
        curve: _held ? Curves.easeOutCubic : Curves.easeOutBack,
        child: AnimatedBuilder(
          animation: Listenable.merge([_c, _p]),
          builder: (context, _) {
            // ตอนกด: ค่อย ๆ เริ่ม (ให้รู้ว่าต้องค้าง) แล้วเร่งไปจบ · ตอนปล่อย: ถอยตามค่าจริง
            final v = Curves.easeInOutCubic.transform(_c.value);
            final done = _fired;
            Widget label(Color c) =>
                Row(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox.square(
                    dimension: 24.0,
                    child: Stack(alignment: Alignment.center, children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        transitionBuilder: (w, a) => ScaleTransition(
                            scale: CurvedAnimation(
                                parent: a, curve: Curves.easeOutBack),
                            child: w),
                        // มือแตะลงตามจังหวะเด้ง (idle)
                        child: AnimatedBuilder(
                          key: ValueKey(done),
                          animation: _idle,
                          builder: (_, __) => Transform.translate(
                            offset: Offset(0.0, done ? 0.0 : -2.0 * _bounce),
                            child: Icon(
                                done
                                    ? Icons.check_rounded
                                    : Icons.touch_app_rounded,
                                size: done ? 22.0 : 15.0,
                                color: c),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(width: 8.0),
                  Text(done ? 'รับคำสั่งแล้ว' : widget.label,
                      style: widget.style.copyWith(color: c)),
                ]);
            return AnimatedBuilder(
              animation: _idle,
              // ปุ่มเด้งขึ้นเบา ๆ ตามจังหวะ (สูงสุด 5 px) แล้วตกกลับที่
              builder: (_, child) => Transform.translate(
                  offset: Offset(0.0, -5.0 * _bounce), child: child),
              child: Container(
                height: h,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: idleBg,
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Stack(children: [
                  // ข้อความเทาบนพื้นเทา · มือถือ = ขาวบนกรมท่า
                  Center(child: label(phone ? Colors.white : _ink2)),
                  // ขอบวงนุ่ม: วงเขียวจางนำหน้าวงหลักเล็กน้อย (ไม่เป็นขอบแข็ง)
                  if (_p.value > 0.0 || done)
                    ClipPath(
                      clipper: _CircleClip(_at, done ? 1.0 : v,
                          seed: 18.0 * _p.value, grow: 10.0 * _p.value),
                      child: ColoredBox(color: _green.withValues(alpha: 0.22)),
                    ),
                  // วงเขียวขยายออกจากจุดที่นิ้วกด จนคลุมทั้งปุ่ม · ข้อความในวง = ขาว
                  // เริ่มจากวงขนาดปลายนิ้วทันทีที่แตะ (เห็นว่ารับการกดแล้ว)
                  ClipPath(
                    clipper: _CircleClip(_at, done ? 1.0 : v,
                        seed: done ? 18.0 : 18.0 * _p.value),
                    child: Container(
                      color: _green,
                      alignment: Alignment.center,
                      child: label(Colors.white),
                    ),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
    ));
  }
}

/// วงกลมศูนย์กลาง [c] รัศมีตามสัดส่วน k (1 = ถึงมุมไกลสุดของปุ่ม = คลุมทั้งหมด)
class _CircleClip extends CustomClipper<Path> {
  const _CircleClip(this.c, this.k, {this.seed = 0.0, this.grow = 0.0});
  final Offset c;
  final double k;

  /// รัศมีเริ่มต้น (ปลายนิ้ว) · [grow] = เผื่อรัศมีเพิ่ม (วงจางนำหน้า)
  final double seed, grow;

  @override
  Path getClip(Size size) {
    final far = [
      Offset.zero,
      Offset(size.width, 0.0),
      Offset(0.0, size.height),
      Offset(size.width, size.height),
    ].map((p) => (p - c).distance).reduce(math.max);
    final r = k <= 0.0 && seed <= 0.0 ? 0.0 : seed + (far - seed) * k + grow;
    return Path()..addOval(Rect.fromCircle(center: c, radius: r));
  }

  @override
  bool shouldReclip(_CircleClip old) =>
      old.k != k || old.c != c || old.seed != seed || old.grow != grow;
}

/// วงเส้นประรอบวงกลม (รอบที่กำลังจะทำ)
class _DashRing extends CustomPainter {
  const _DashRing(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - 1.2;
    final c = size.center(Offset.zero);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    const dashes = 14;
    const sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), i * sweep,
          sweep * 0.55, false, p);
    }
  }

  @override
  bool shouldRepaint(_DashRing old) => old.color != color;
}

/// พื้นหลังแถบหัวแบบการ์ดแจ้งเตือน (urgent_strip): arrows = ลูกศรลอยลงต่อเนื่อง
/// ไม่ใช่ = คลื่นชีพจรวิ่ง · ticker หยุดเองเมื่อจอซ่อน
class _DriftBg extends StatefulWidget {
  const _DriftBg({required this.arrows}) : icon = null;

  final bool arrows;

  /// ไม่ใช่ลูกศร: ไอคอนลอยขึ้น (ทันเป้า = เครื่องหมายถูก · กำลังนับ = นาฬิกาทราย)
  final IconData? icon;

  @override
  State<_DriftBg> createState() => _DriftBgState();
}

class _DriftBgState extends State<_DriftBg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 7))
        ..value = 0.35;

  // ทุกสถานะเคลื่อนไหว: เกินเป้า = ลูกศรลอย · ทันเป้า/กำลังนับ = คลื่นชีพจรวิ่ง
  // (การ์ดแฟ้มมีไม่กี่ใบ ไม่หนักแบบแถบผู้ป่วย 9 ใบ)
  @override
  void initState() {
    super.initState();
    _c.repeat();
  }

  // hot reload / การ์ดเดิมสลับสถานะ: ให้วิ่งต่อเสมอ
  @override
  void didUpdateWidget(_DriftBg old) {
    super.didUpdateWidget(old);
    if (!_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          painter: widget.arrows || widget.icon == null
              ? _ArrowsPainter(_c, 1.0)
              : _IconDriftPainter(_c, widget.icon!),
        ),
      );
}

/// ไอคอนขาวโปร่งหลายขนาดลอยขึ้นวนต่อเนื่อง (แบบลูกศรของการ์ดแจ้งเตือน)
/// วาดเฉพาะส่วนบนของกล่อง (สูงลบ 102 = แถบหัว) ให้ตรงกับ _ArrowsPainter
class _IconDriftPainter extends CustomPainter {
  _IconDriftPainter(this.anim, this.icon) : super(repaint: anim);

  final Animation<double> anim;
  final IconData icon;

  // (ตำแหน่ง x 0..1, ขนาด, ความเร็ว, จุดเริ่ม, ความทึบ)
  static const _items = [
    (0.08, 18.0, 1.0, 0.10, 0.12),
    (0.22, 13.0, 1.5, 0.55, 0.10),
    (0.36, 22.0, 0.8, 0.30, 0.09),
    (0.50, 15.0, 1.3, 0.80, 0.11),
    (0.63, 26.0, 0.7, 0.05, 0.08),
    (0.76, 13.0, 1.7, 0.40, 0.10),
    (0.90, 19.0, 1.0, 0.70, 0.09),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final band = size.height - 102.0;
    if (band <= 0) return;
    final t = anim.value;
    for (final a in _items) {
      final s = a.$2;
      final span = band + s * 2.0;
      // ลอยขึ้น: จากล่างแถบไปพ้นขอบบน
      final y = band - ((t * a.$3 + a.$4) % 1.0) * span + s * 0.5;
      final tp = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            fontSize: s,
            color: Colors.white.withValues(alpha: a.$5 * 1.6),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(a.$1 * size.width - s / 2, y - s / 2));
    }
  }

  @override
  bool shouldRepaint(_IconDriftPainter old) => old.icon != icon;
}

/// สลับเนื้อหาทีละหน้าอัตโนมัติ (ทุก 3.5 วิ): ของเดิมเลื่อนออกด้านบน ของใหม่เลื่อนขึ้นจากล่าง
/// พักด้วย Timer (ไม่มี ticker ค้าง) · หน้าซ่อนอยู่ (TickerMode ปิด) = ไม่สลับ
class _AutoCycle extends StatefulWidget {
  const _AutoCycle({required this.count, required this.builder})
      : switcher = true;

  final int count;
  final Widget Function(int i) builder;

  /// false = ไม่เลื่อนทั้งก้อน (ผู้เรียกทำ animation ในส่วนที่เปลี่ยนเอง)
  final bool switcher;

  @override
  State<_AutoCycle> createState() => _AutoCycleState();
}

class _AutoCycleState extends State<_AutoCycle> {
  int _i = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  void _wait() {
    _t = Timer(const Duration(milliseconds: 3500), () {
      if (!mounted) return;
      if (TickerMode.valuesOf(context).enabled && widget.count > 1) {
        setState(() => _i = (_i + 1) % widget.count);
      }
      _wait();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int i = widget.count < 1 ? 0 : _i % widget.count;
    if (!widget.switcher) return widget.builder(i);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14.0),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (cur, prev) => Stack(
            alignment: Alignment.topCenter,
            children: [...prev, if (cur != null) cur]),
        transitionBuilder: (child, a) {
          final incoming = child.key == ValueKey(i);
          return FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                      begin: Offset(0.0, incoming ? 0.35 : -0.35),
                      end: Offset.zero)
                  .animate(a),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(key: ValueKey(i), child: widget.builder(i)),
      ),
    );
  }
}

/// วงรอบของคำสั่งที่ทำซ้ำ
/// done = วงเขียว + ติ๊ก · burst = เพิ่งรับ: วงเด้งใหญ่ + คลื่นเขียวกระจาย 2 ชั้น
/// current = วงเส้นประหมุนช้า + คลื่นกรมท่ากระจายทุก 1.6 วิ + นาฬิกาเต้นเบา ๆ
/// (เล่นเฉพาะตอน sheet เปิดอยู่ ปิด sheet = dispose ไม่มี ticker ค้าง)
class _RoundDot extends StatefulWidget {
  const _RoundDot({
    required this.done,
    required this.current,
    required this.burst,
    required this.onDark,
    required this.checkDelay,
  }) : startDelay = Duration.zero;

  final bool done, current, burst, onDark;
  final Duration checkDelay, startDelay;

  @override
  State<_RoundDot> createState() => _RoundDotState();
}

class _RoundDotState extends State<_RoundDot> with TickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));
  late final AnimationController _pop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    if (widget.current) {
      Future.delayed(widget.startDelay, () {
        if (!mounted) return;
        _pop.forward();
        _loop.repeat();
      });
    }
    if (widget.burst) {
      HapticFeedback.lightImpact();
      _pop.forward();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const d = 36.0;
    if (widget.done) {
      final disc = Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _green,
          border: widget.onDark
              ? Border.all(color: Colors.white, width: 2.0)
              : null,
        ),
        child: widget.burst
            ? const Icon(Icons.check_rounded, size: 18.0, color: Colors.white)
            : _PopIn(
                delay: widget.checkDelay,
                child: const Icon(Icons.check_rounded,
                    size: 18.0, color: Colors.white)),
      );
      if (!widget.burst) return disc;
      return SizedBox(
        width: d,
        height: d,
        child: AnimatedBuilder(
          animation: _pop,
          builder: (context, child) {
            final v = _pop.value;
            // คลื่น 2 ชั้น: ชั้นที่สองตามหลัง 25%
            Widget wave(double t) {
              final k = t.clamp(0.0, 1.0);
              return Transform.scale(
                scale: 1.0 + 1.2 * Curves.easeOutCubic.transform(k),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: _green.withValues(alpha: 0.55 * (1.0 - k)),
                        width: 3.0 * (1.0 - k) + 0.5),
                  ),
                ),
              );
            }

            return Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(child: wave(v * 1.3)),
              Positioned.fill(child: wave(v * 1.3 - 0.3)),
              Positioned.fill(
                child: Transform.scale(
                  scale: 0.3 + 0.7 * Curves.elasticOut.transform(v),
                  child: child,
                ),
              ),
            ]);
          },
          child: disc,
        ),
      );
    }
    if (widget.current) {
      return SizedBox(
        width: d,
        height: d,
        child: AnimatedBuilder(
          animation: Listenable.merge([_loop, _pop]),
          builder: (context, _) {
            final t = _loop.value;
            final enter = Curves.elasticOut.transform(_pop.value);
            return Transform.scale(
              scale:
                  widget.startDelay == Duration.zero ? 1.0 : 0.5 + 0.5 * enter,
              child: Stack(clipBehavior: Clip.none, children: [
                // คลื่นกรมท่ากระจายออก (จังหวะเดียวกับนาฬิกาเต้น)
                Positioned.fill(
                  child: Transform.scale(
                    scale: 1.0 + 0.8 * Curves.easeOut.transform(t),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _blue.withValues(alpha: 0.18 * (1.0 - t)),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: _panel),
                  ),
                ),
                // เส้นประหมุนรอบวง
                Positioned.fill(
                  child: Transform.rotate(
                    angle: t * 2 * math.pi / 7,
                    child: const CustomPaint(painter: _DashRing(_blue)),
                  ),
                ),
                Center(
                  child: Transform.scale(
                    scale: 1.0 + 0.12 * math.sin(t * math.pi),
                    child: const Icon(Icons.schedule_rounded,
                        size: 18.0, color: _blue),
                  ),
                ),
              ]),
            );
          },
        ),
      );
    }
    return Container(
      width: d,
      height: d,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: _panel),
    );
  }
}

/// ปรากฏหลังหน่วงเวลา: ขยายจาก 0.4 แบบเด้ง (elasticOut) + จาง
class _PopIn extends StatefulWidget {
  const _PopIn({required this.delay, required this.child});

  final Duration delay;
  final Widget child;

  @override
  State<_PopIn> createState() => _PopInState();
}

class _PopInState extends State<_PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520));

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Opacity(
          opacity: Curves.easeOut.transform((_c.value * 2.0).clamp(0.0, 1.0)),
          child: Transform.scale(
            scale: 0.4 + 0.6 * Curves.elasticOut.transform(_c.value),
            child: child,
          ),
        ),
        child: widget.child,
      );
}

/// เส้นเชื่อมยืดจากซ้ายไปขวาหลังหน่วงเวลา
class _GrowLine extends StatefulWidget {
  const _GrowLine({required this.delay, required this.color}) : thick = false;

  final Duration delay;
  final Color color;

  /// เส้นที่เพิ่งเติม: หนาขึ้นและไหลช้ากว่า ให้เห็นว่าขยับไปรอบถัดไป
  final bool thick;

  @override
  State<_GrowLine> createState() => _GrowLineState();
}

class _GrowLineState extends State<_GrowLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: widget.thick ? 420 : 260));

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: Curves.easeInOutCubic.transform(_c.value),
            child: Container(
              height: widget.thick ? 3.0 : 2.0,
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(2.0),
              ),
            ),
          ),
        ),
      );
}

/// confetti พุ่งขึ้นจากกลางล่างแล้วตกตามแรงโน้มถ่วง หมุนและจางลง (1.8 วิ)
class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..forward();
  final _bits = List.generate(70, (i) {
    final r = math.Random(i * 7919);
    final ang = -math.pi / 2 + (r.nextDouble() - 0.5) * 2.2;
    final sp = 260.0 + r.nextDouble() * 320.0;
    return (
      vx: math.cos(ang) * sp,
      vy: math.sin(ang) * sp,
      spin: (r.nextDouble() - 0.5) * 14.0,
      w: 5.0 + r.nextDouble() * 5.0,
      h: 3.0 + r.nextDouble() * 4.0,
      color: const [
        Color(0xFFFFC53D),
        Color(0xFF4ADE80),
        Colors.white,
        Color(0xFF60A5FA),
        Color(0xFFF472B6),
      ][i % 5],
    );
  });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _ConfettiPainter(_c, _bits), size: Size.infinite);
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.anim, this.bits) : super(repaint: anim);

  final Animation<double> anim;
  final List<
      ({
        double vx,
        double vy,
        double spin,
        double w,
        double h,
        Color color
      })> bits;

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value * 1.8; // วินาที
    const g = 620.0;
    final o = Offset(size.width * 0.62, size.height * 0.85);
    final p = Paint();
    for (final b in bits) {
      final x = o.dx + b.vx * t;
      final y = o.dy + b.vy * t + 0.5 * g * t * t;
      p.color = b.color;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(b.spin * t);
      canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: b.w, height: b.h), p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

/// รูปประกอบแท็บ Fast track: นาฬิกาจับเวลา 2D flat สี Google (ตัวฟ้า หน้าขาว ปุ่มเหลือง)
/// สายฟ้าเหลืองมุมขวาล่าง = เร่งด่วน · เข้าฉาก: เด้งขึ้น แล้วเข็มแดงกวาดหนึ่งรอบ
/// เล่นครั้งเดียวแล้วนิ่ง (ไม่ขอเฟรมต่อ)
class _StopwatchHero extends StatefulWidget {
  const _StopwatchHero({super.key, this.boltScale = 1.0});

  /// ขนาดสายฟ้า (ป้ายชิปเล็ก = ใหญ่ขึ้น)
  final double boltScale;

  @override
  State<_StopwatchHero> createState() => _StopwatchHeroState();
}

class _StopwatchHeroState extends State<_StopwatchHero>
    with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    // เข้าฉากเสร็จ = สายฟ้าหมุนรอบแรกทันที แล้วค่อยพักเป็นรอบ ๆ
    ..forward().whenComplete(_spin);

  /// idle: สายฟ้าหมุนรอบตัว + เด้ง + ประกายไฟ เป็นรอบ ๆ แล้วพัก
  /// (พักด้วย Timer ไม่มี ticker ค้าง: ไม่บังคับวาดจอทุกเฟรม)
  late final AnimationController _zap = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 950));
  Timer? _wait;

  void _spin() {
    if (!mounted) return;
    _zap.forward(from: 0.0).whenComplete(_rest);
  }

  void _rest() {
    if (!mounted) return;
    _wait = Timer(const Duration(milliseconds: 3200), () {
      if (!mounted) return;
      // ไม่อยู่บนจอ (TickerMode ปิด) = ข้ามรอบนี้ ไม่เล่นทิ้ง
      if (!TickerMode.valuesOf(context).enabled) return _rest();
      _zap.forward(from: 0.0).whenComplete(_rest);
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    _zap.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_c, _zap]),
        builder: (context, _) {
          final t = _c.value;
          final pop = Curves.easeOutBack
              .transform(const Interval(0.0, 0.45).transform(t));
          // หมุนตัวในแกน 3 มิติจริง (ไม่ใช่บิดภาพ): จากหันข้างมาหยุดที่มุมสามส่วนสี่
          final turn = Curves.easeOutCubic
              .transform(const Interval(0.0, 0.7).transform(t));
          final sweep = Curves.easeInOutCubic
              .transform(const Interval(0.35, 1.0).transform(t));
          return Opacity(
            opacity: const Interval(0.0, 0.2).transform(t),
            child: Transform.translate(
              offset: Offset(0.0, 24.0 * (1.0 - pop)),
              child: CustomPaint(
                painter: _StopwatchArt(sweep,
                    yaw: -1.25 + 0.7 * turn,
                    zap: _zap.value,
                    boltScale: widget.boltScale),
                size: Size.infinite,
              ),
            ),
          );
        },
      );
}

/// จุด 3 มิติ (x ขวา, y ขึ้น, z เข้าหากล้อง)
typedef _P3 = (double, double, double);

_P3 _p3Add(_P3 a, _P3 b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
_P3 _p3Mul(_P3 a, double k) => (a.$1 * k, a.$2 * k, a.$3 * k);
double _p3Dot(_P3 a, _P3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
_P3 _p3Cross(_P3 a, _P3 b) => (
      a.$2 * b.$3 - a.$3 * b.$2,
      a.$3 * b.$1 - a.$1 * b.$3,
      a.$1 * b.$2 - a.$2 * b.$1
    );
_P3 _p3Norm(_P3 a) => _p3Mul(a, 1.0 / math.sqrt(_p3Dot(a, a)));

/// นาฬิกาจับเวลาแบบ 3 มิติจริง: ทุกชิ้นเป็นทรงกระบอก/แผ่นหนาในพิกัดโลก
/// หมุน yaw/pitch แล้วฉายแบบ perspective (ใกล้ใหญ่ ไกลเล็ก)
/// ซ่อนหน้าที่หันหลังให้กล้อง และลงเงาตามทิศแสง
class _StopwatchArt extends CustomPainter {
  const _StopwatchArt(this.sweep,
      {this.yaw = -0.55, this.zap = 0.0, this.boltScale = 1.0})
      : bolt = true,
        pitch = 0.36,
        wedge = null,
        full = false;

  /// ขนาดสายฟ้าเทียบปกติ (ป้ายเล็ก = ขยายให้เห็นชัด)
  final double boltScale;

  /// false = ไม่วาดสายฟ้า (ใช้เป็นนาฬิกาจับเวลาล้วน)
  final bool bolt;

  /// มุมก้มมอง (เรเดียน) · 0 = หน้าตรง
  final double pitch;

  /// true = sweep 0..1 กวาดเต็มรอบหน้าปัด (ใช้เป็นตัวจับเวลาเทียบเป้า) · false = หยุดราว 8 นาทีแบบภาพประกอบ
  final bool full;

  /// สีส่วนโค้งเวลาที่ผ่านไป (null = แดงจางเดิม)
  final Color? wedge;

  /// 0..1 จังหวะ idle ของสายฟ้า (0 = นิ่ง)
  final double zap;

  /// 0..1 เข็มกวาดจาก 12 นาฬิกาไปหยุดที่ราว 8 นาที (เส้นโค้งความคืบหน้าตาม)
  final double sweep;

  /// มุมหันซ้าย/ขวาของตัวนาฬิกา (เรเดียน)
  final double yaw;

  static const _cam = 6.0; // ระยะกล้องจากจุดศูนย์กลาง (หน่วยรัศมีตัวเรือน)
  static const _depth = 0.42; // ความหนาตัวเรือน
  static const _light = (-0.45, 0.65, 0.62);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final k = math.min(w, h) * 0.31;
    final o = Offset(w * 0.47, h * 0.45);
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final cp = math.cos(pitch), sp = math.sin(pitch);
    final light = _p3Norm(_light);

    // หมุนจากพิกัดวัตถุ -> พิกัดกล้อง
    _P3 rot(_P3 p) {
      final x = p.$1 * cy + p.$3 * sy;
      final z = -p.$1 * sy + p.$3 * cy;
      return (x, p.$2 * cp - z * sp, p.$2 * sp + z * cp);
    }

    Offset proj(_P3 p) {
      final r = rot(p);
      final s = _cam / (_cam - r.$3) * k;
      return o + Offset(r.$1 * s, -r.$2 * s);
    }

    // หันเข้ากล้องไหม (เทียบกับเส้นสายตาจากจุดนั้นไปยังกล้อง)
    bool facing(_P3 p, _P3 n) {
      final r = rot(p), rn = rot(n);
      return _p3Dot(rn, (-r.$1, -r.$2, _cam - r.$3)) > 0;
    }

    Color shade(Color base, _P3 n, {double amb = 0.5}) {
      final d = math.max(0.0, _p3Dot(rot(n), light));
      final l = (amb + (1.0 - amb) * d).clamp(0.0, 1.0);
      // มืดลงแบบคงโทนสี (ไม่ผสมดำ สีเหลืองจะได้ไม่หม่นเป็นเขียวขี้ม้า)
      final hsl = HSLColor.fromColor(base);
      final dark = hsl
          .withLightness(hsl.lightness * 0.55)
          .withSaturation(math.min(1.0, hsl.saturation * 1.05))
          .toColor();
      return Color.lerp(dark, base, l)!;
    }

    Path poly(List<_P3> pts) =>
        Path()..addPolygon([for (final p in pts) proj(p)], true);

    // ทรงกระบอก: แกน a จากจุด p0 ยาว len รัศมี r
    void cylinder(_P3 p0, _P3 a, double len, double r, Color base,
        {Color? cap, int seg = 36, Shader Function(Rect)? capShader}) {
      a = _p3Norm(a);
      final ref = a.$2.abs() > 0.9 ? (1.0, 0.0, 0.0) : (0.0, 1.0, 0.0);
      final u = _p3Norm(_p3Cross(a, ref)), v = _p3Cross(a, u);
      final p1 = _p3Add(p0, _p3Mul(a, len));
      _P3 ring(_P3 c, double t) => _p3Add(
          c, _p3Add(_p3Mul(u, math.cos(t) * r), _p3Mul(v, math.sin(t) * r)));
      for (var i = 0; i < seg; i++) {
        final t0 = i / seg * math.pi * 2, t1 = (i + 1) / seg * math.pi * 2;
        final tm = (t0 + t1) / 2;
        final n = _p3Add(_p3Mul(u, math.cos(tm)), _p3Mul(v, math.sin(tm)));
        final q = [ring(p0, t0), ring(p0, t1), ring(p1, t1), ring(p1, t0)];
        if (!facing(_p3Mul(_p3Add(q[0], q[2]), 0.5), n)) continue;
        canvas.drawPath(
            poly(q),
            Paint()
              ..color = shade(base, n)
              ..isAntiAlias = true);
        // เติมขอบกันรอยต่อระหว่างแผ่น
        canvas.drawPath(
            poly(q),
            Paint()
              ..color = shade(base, n)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.6);
      }
      for (final (c, n) in [(p1, a), (p0, _p3Mul(a, -1.0))]) {
        if (!facing(c, n)) continue;
        final path = poly(
            [for (var i = 0; i < seg; i++) ring(c, i / seg * math.pi * 2)]);
        canvas.drawPath(
            path,
            capShader != null && c == p1
                ? (Paint()..shader = capShader(path.getBounds()))
                : (Paint()..color = shade(cap ?? base, n, amb: 0.7)));
      }
    }

    final front = _depth / 2;
    const zAxis = (0.0, 0.0, 1.0);
    _P3 onFace(double x, double y, [double lift = 0.0]) => (x, y, front + lift);

    const yellow = Color(0xFFFBBC04);
    // หูปุ่มเฉียงขวาบน (อยู่หลังก้านกลาง วาดก่อน)
    const side = (0.62, 0.78, 0.0);
    cylinder(_p3Mul(side, 0.95), side, 0.2, 0.1, const Color(0xFFE8A600));
    cylinder(_p3Mul(side, 1.13), side, 0.1, 0.17, yellow);
    // ก้าน + ปุ่มกดด้านบน
    cylinder(
        (0.0, 0.95, 0.0), (0.0, 1.0, 0.0), 0.2, 0.11, const Color(0xFFE8A600));
    cylinder((0.0, 1.13, 0.0), (0.0, 1.0, 0.0), 0.13, 0.27, yellow);

    // ตัวเรือน: ทรงกระบอกหนา หน้าตัดไล่แสงจากซ้ายบน
    cylinder((0.0, 0.0, -front), zAxis, _depth, 1.0, const Color(0xFFD93025),
        capShader: (b) => const RadialGradient(
              center: Alignment(-0.45, -0.55),
              radius: 1.05,
              colors: [Color(0xFFF6AEA9), Color(0xFFEA4335), Color(0xFFC5221F)],
              stops: [0.0, 0.5, 1.0],
            ).createShader(b));

    // หน้าปัดจมลงในตัวเรือน: ผนังวงในด้านบน + พื้นหน้าปัด
    const sink = 0.07;
    final face = <_P3>[
      for (var i = 0; i < 48; i++)
        onFace(math.cos(i / 48 * math.pi * 2) * 0.78,
            math.sin(i / 48 * math.pi * 2) * 0.78, -sink + 0.001)
    ];
    canvas.drawPath(
        poly([
          for (var i = 0; i < 48; i++)
            onFace(math.cos(i / 48 * math.pi * 2) * 0.78,
                math.sin(i / 48 * math.pi * 2) * 0.78, 0.001)
        ]),
        Paint()..color = const Color(0xFF8C1D18));
    final facePath = poly(face);
    canvas.drawPath(
        facePath,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.4),
            radius: 1.0,
            colors: [Colors.white, Color(0xFFE3E7ED)],
          ).createShader(facePath.getBounds()));

    final fz = -sink + 0.002;
    // ขีดบอกเวลา 12 ขีด บนระนาบหน้าปัด (ฉายตามมุมมอง)
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final d = (math.sin(a), math.cos(a));
      canvas.drawLine(
          proj(onFace(d.$1 * 0.6, d.$2 * 0.6, fz)),
          proj(onFace(d.$1 * 0.7, d.$2 * 0.7, fz)),
          Paint()
            ..color = const Color(0xFFADB3BA)
            ..strokeWidth = k * (i % 3 == 0 ? 0.07 : 0.045)
            ..strokeCap = StrokeCap.round);
    }
    // ส่วนโค้งเวลาที่ผ่านไป
    final end = sweep * math.pi * 2 * (full ? 1.0 : 0.72);
    if (end > 0) {
      final n = math.max(2, (end / 0.1).ceil());
      canvas.drawPath(
          poly([
            onFace(0, 0, fz),
            for (var i = 0; i <= n; i++)
              onFace(
                  math.sin(end * i / n) * 0.5, math.cos(end * i / n) * 0.5, fz),
          ]),
          Paint()..color = wedge ?? const Color(0x40EA4335));
    }
    // เข็มลอยเหนือหน้าปัด: เงาเข็มตกบนหน้าปัดก่อน แล้วตัวเข็ม
    final hd = (math.sin(end), math.cos(end));
    canvas.drawLine(
        proj(onFace(0.05, -0.05, fz)),
        proj(onFace(hd.$1 * 0.62 + 0.05, hd.$2 * 0.62 - 0.05, fz)),
        Paint()
          ..color = const Color(0x33000000)
          ..strokeWidth = k * 0.08
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, k * 0.03));
    canvas.drawLine(
        proj(onFace(0, 0, fz + 0.06)),
        proj(onFace(hd.$1 * 0.62, hd.$2 * 0.62, fz + 0.06)),
        Paint()
          ..color = const Color(0xFFEA4335)
          ..strokeWidth = k * 0.085
          ..strokeCap = StrokeCap.round);
    cylinder(onFace(0, 0, fz), zAxis, 0.09, 0.09, const Color(0xFF3C4043),
        cap: const Color(0xFF202124), seg: 18);

    // กระจกหน้าปัด: แสงสะท้อนโค้งซ้ายบน
    final glint = Path();
    for (var i = 0; i <= 16; i++) {
      final t = math.pi * (0.58 + 0.34 * i / 16);
      final p = proj(onFace(math.cos(t) * 0.66, math.sin(t) * 0.66, 0.0));
      i == 0 ? glint.moveTo(p.dx, p.dy) : glint.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
        glint,
        Paint()
          ..color = const Color(0xCCFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = k * 0.07
          ..strokeCap = StrokeCap.round);

    if (!bolt) return;
    // สายฟ้า: แผ่นหนาลอยหน้าตัวเรือนมุมขวาล่าง (extrude จริง มีด้านข้าง)
    // idle: หมุนรอบแกนตั้งของตัวเอง 1 รอบ + เด้งขึ้น + ขยาย แล้วแตกประกาย
    final up = math.sin(math.pi * zap);
    final spin = Curves.easeInOutCubic.transform(zap) * math.pi * 2;
    final bs = 0.88 * boltScale * (1.0 + 0.14 * up);
    const bx = 0.84, by = -0.56, bz = 0.38, bd = 0.17;
    final hop = 0.2 * up;
    final cs = math.cos(spin), ss = math.sin(spin);
    // หมุนรอบแกน y ของสายฟ้า แล้ววางที่มุมตัวเรือน
    _P3 place(_P3 p) => (
          bx + p.$1 * cs + p.$3 * ss,
          by + hop + p.$2,
          front + bz - p.$1 * ss + p.$3 * cs
        );
    _P3 turn(_P3 n) => (n.$1 * cs + n.$3 * ss, n.$2, -n.$1 * ss + n.$3 * cs);
    final bolt2d = [
      (0.10, 0.55),
      (-0.32, -0.08),
      (-0.02, -0.08),
      (-0.14, -0.60),
      (0.34, 0.08),
      (0.04, 0.08),
    ];
    final bf = [for (final (x, y) in bolt2d) place((x * bs, y * bs, bd / 2))];
    final bb = [for (final (x, y) in bolt2d) place((x * bs, y * bs, -bd / 2))];
    final sides = <(double, List<_P3>, _P3)>[];
    for (var i = 0; i < bolt2d.length; i++) {
      final j = (i + 1) % bolt2d.length;
      final e = (bolt2d[j].$1 - bolt2d[i].$1, bolt2d[j].$2 - bolt2d[i].$2);
      // รูปวนทวนเข็ม: ด้านนอกอยู่ทางขวามือของขอบ
      final n = turn(_p3Norm((e.$2, -e.$1, 0.0)));
      final q = [bf[i], bf[j], bb[j], bb[i]];
      final mid = _p3Mul(_p3Add(q[0], q[2]), 0.5);
      if (!facing(mid, n)) continue;
      sides.add((rot(mid).$3, q, n));
    }
    sides.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, q, n) in sides) {
      canvas.drawPath(
          poly(q), Paint()..color = shade(const Color(0xFFE09B00), n));
    }
    // หน้าที่หันเข้ากล้อง (หมุนครึ่งรอบ = เห็นด้านหลัง)
    final fn = turn((0.0, 0.0, 1.0));
    final showFront = facing(bf[0], fn);
    final boltFace = poly(showFront ? bf : bb);
    canvas.drawPath(
        boltFace,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = k * 0.06
          ..strokeJoin = StrokeJoin.round);
    // จังหวะสูงสุดสว่างวาบ
    canvas.drawPath(
        boltFace,
        Paint()
          ..color = Color.lerp(showFront ? yellow : const Color(0xFFF2B200),
              const Color(0xFFFFF6CC), 0.6 * up)!);
    // ประกายไฟแตกออกตอนท้ายจังหวะ
    final spark = const Interval(0.55, 1.0).transform(zap);
    if (spark > 0.0 && spark < 1.0) {
      final c0 = proj(place((0.0, 0.0, 0.0)));
      final paint = Paint()
        ..color = yellow.withValues(alpha: 1.0 - spark)
        ..strokeWidth = k * 0.07
        ..strokeCap = StrokeCap.round;
      for (final a in [-0.35, 0.5, 1.35, 2.6]) {
        final d = Offset(math.cos(a), -math.sin(a));
        final r0 = k * (0.42 + 0.28 * spark), r1 = r0 + k * 0.16 * (1 - spark);
        canvas.drawLine(c0 + d * r0, c0 + d * r1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_StopwatchArt o) =>
      o.sweep != sweep ||
      o.yaw != yaw ||
      o.zap != zap ||
      o.full != full ||
      o.wedge != wedge ||
      o.pitch != pitch ||
      o.bolt != bolt;
}

/// ลู่เวลาของ KPI หนึ่งตัว (ดู _ftKpiChart)
class _FtLanePainter extends CustomPainter {
  const _FtLanePainter({
    required this.span,
    required this.now,
    required this.start,
    required this.end,
    required this.target,
  }) : nowLine = true;

  final double span, now;
  final double? start, end, target;

  /// เส้นประ "ตอนนี้" ต่อกันทุกแถว (กราฟ KPI) · การ์ดภาพรวมไม่ใช้
  final bool nowLine;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, cy = size.height / 2;
    double x(double m) => (m / span * w).clamp(0.0, w);
    // สีตาม design language: กรมท่า = กำลังนับ · เขียว = เสร็จทันเป้า · แดง = เกินเป้า
    // โซนก่อนเป้า = กรมท่าจาง (ไม่ใช้ฟ้า/เขียว Google)
    final track = _panelSoft, blue = _blue, green = _green, red = _red;
    final zone = _blue.withValues(alpha: 0.08);
    canvas.drawRRect(
        RRect.fromLTRBR(0, cy - 3, w, cy + 3, const Radius.circular(3)),
        Paint()..color = track);
    // เส้นตอนนี้ (ประ) ต่อกันทุกแถว
    final nx = x(now);
    final dash = Paint()
      ..color = const Color(0x66D93025)
      ..strokeWidth = 1.5;
    for (var y = 0.0; nowLine && y < size.height; y += 6) {
      canvas.drawLine(
          Offset(nx, y), Offset(nx, math.min(y + 3, size.height)), dash);
    }
    final a = start;
    if (a == null) return;
    final b = end ?? now;
    final done = end != null;
    final goal = target == null ? null : a + target!;
    if (goal != null) {
      canvas.drawRRect(
          RRect.fromLTRBR(
              x(a), cy - 8, x(goal), cy + 8, const Radius.circular(6)),
          Paint()..color = zone);
    }
    final over = goal != null && b > goal;
    final okC = done ? green : blue;
    final cut = over ? goal : b;
    canvas.drawRRect(
        RRect.fromLTRBR(x(a), cy - 4, math.max(x(cut), x(a) + 4), cy + 4,
            const Radius.circular(4)),
        Paint()..color = okC);
    if (over) {
      canvas.drawRRect(
          RRect.fromLTRBR(
              x(goal) - 2, cy - 4, x(b), cy + 4, const Radius.circular(4)),
          Paint()..color = red);
    }
    canvas.drawCircle(Offset(x(a), cy), 4.5, Paint()..color = Colors.white);
    canvas.drawCircle(
        Offset(x(a), cy),
        4.5,
        Paint()
          ..color = const Color(0xFF5F6368)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    final ec = over ? red : okC;
    canvas.drawCircle(
        Offset(x(b), cy), 6, Paint()..color = done ? ec : Colors.white);
    if (!done) {
      canvas.drawCircle(
          Offset(x(b), cy),
          5,
          Paint()
            ..color = ec
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5);
    }
    if (goal != null) {
      final gx = x(goal);
      // ธงเป้า: ยังไม่เกิน = กรมท่า · เกิน = แดง
      final fc = over ? red : blue;
      canvas.drawLine(
          Offset(gx, cy - 14),
          Offset(gx, cy + 8),
          Paint()
            ..color = fc
            ..strokeWidth = 1.6);
      canvas.drawPath(
          Path()
            ..moveTo(gx, cy - 14)
            ..lineTo(gx + 9, cy - 11)
            ..lineTo(gx, cy - 8)
            ..close(),
          Paint()..color = fc);
    }
  }

  @override
  bool shouldRepaint(_FtLanePainter o) =>
      o.span != span ||
      o.now != now ||
      o.start != start ||
      o.end != end ||
      o.target != target ||
      o.nowLine != nowLine;
}

/// ภาพหมอถือใบคำสั่ง (er_hero_standing_order) + ผมต่อเหนือขอบบนภาพ ([_PtDocHeadTop])
/// กล่องจัตุรัสเท่าภาพ (ย่อ/ขยายแบบ contain เท่าภาพเดิม ตัวหมอไม่เล็กลง) · ผมวาดล้นขึ้นเหนือกล่อง
/// ใช้ทุกที่ที่ภาพนี้หัวขาด (ไทล์เมนู · hero หน้าคำสั่งแพทย์)
class _PtDocArt extends StatelessWidget {
  const _PtDocArt({required this.art});
  final Widget art;

  @override
  Widget build(BuildContext context) => FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
          width: 72.0,
          height: 72.0,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: art),
            // พิกัดของ painter = กล่อง 96×72 ที่ภาพอยู่ x 12–84
            const Positioned(
                left: -12.0,
                top: 0.0,
                width: 96.0,
                height: 72.0,
                child: CustomPaint(painter: _PtDocHeadTop())),
          ])));
}

/// ต่อหัวหมอ (ภาพ er_hero_standing_order ถูกตัดที่ขอบบน): วาดผมทรงรีสีเดียวกับผมในภาพ
/// เฉพาะส่วนเหนือขอบบนภาพ · พิกัดในกล่อง 96×72 ที่ภาพสี่เหลี่ยมจัตุรัส 72 อยู่กลาง (x 12–84)
class _PtDocHeadTop extends CustomPainter {
  const _PtDocHeadTop();

  @override
  void paint(Canvas cv, Size s) {
    const px = 72.0 / 1024.0; // พิกเซลภาพต้นฉบับ → กล่อง
    const ox = 12.0;
    cv.save();
    // เฉพาะเหนือขอบบนภาพ (ในภาพมีผมอยู่แล้ว)
    cv.clipRect(Rect.fromLTRB(-200.0, -200.0, s.width + 200.0, 0.6));
    // หัวกลม (ผู้ใช้ 2026-12-09 "หัวแบนงี้หรอ"): วงกลมขนาดเท่าความกว้างผมที่ขอบภาพ (x 490–1024)
    // + ไฮไลต์โค้งบาง ๆ ด้านบนซ้าย ให้ผมมีวอลุ่ม ไม่เป็นหมวกแบน
    const c = Offset(ox + 800.0 * px, 70.0 * px);
    const r = 318.0 * px;
    cv.drawCircle(c, r, Paint()..color = const Color(0xFF222E48));
    cv.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.78),
        3.6,
        0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.1
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF34436A));
    cv.restore();
  }

  @override
  bool shouldRepaint(_PtDocHeadTop o) => false;
}
