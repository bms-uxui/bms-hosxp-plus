// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

/// ปุ่มหลักของเมนูลัด หมุนเป็นกากบาทเมื่อกางเมนูอยู่
// ================================================== แท็บของแพทย์
// สามหน้าจอของแพทย์ (Figma 165:2618 ทบทวนระบบ · 165:2615 ตรวจร่างกาย
// · 169:2801 คำสั่งแพทย์) ยุบมาอยู่ในหน้ารายละเอียดเดียวกัน
// ใช้ภาษาเดียวกับหน้านี้: การ์ดขาว ขอบ _line มุม 14 ตัวอักษร IBM Plex Sans Thai Looped
// หุ่นสามมิติยังเป็นพื้นหลังเสมอ แผงทั้งหมดลอยทับ

/// แผงที่ลอยทับฉากตามแท็บที่เลือก
/// แท็บ → ตารางข้อมูล (แท็บฟอร์ม HOSxP ไม่มีตาราง)
const List<ErTab?> _tabTables = [
  ErTab.overview,
  ErTab.triage,
  ErTab.exam,
  ErTab.orders,
  ErTab.vitals,
  ErTab.meds,
  ErTab.labs,
  ErTab.imaging,
  null, // 8 ฟอร์ม HOSxP
  null, // 9 EMR
  null, // 10 Progress note
  null, // 11 นัดหมาย
  null, // 12 ใบรับรองแพทย์
  null, // 13 อุบัติเหตุ
  null, // 14 X-ray (แกลเลอรีภาพ · ตารางภาพถ่ายดูที่แท็บภาพถ่าย)
  null, // 15 กิจกรรมพยาบาล
  null, // 16 Observe
];

/// แท็บสัญญาณชีพ: HN ที่กางค่าผิดปกติให้อัตโนมัติไปแล้ว (เปิดหน้าครั้งแรกของรายนั้นเท่านั้น)
String? _vsAutoHn;

/// แท็บสัญญาณชีพ: แท็บแฟ้มรอบที่วัดที่เปิดอยู่ (HN, ลำดับจากล่าสุด) · HN อื่น = รอบล่าสุด
(String, int)? _vsRoundTab;

extension _FeaturesPatientTableViewPart on _ErFlowHomeWidgetState {
  /// แท็บที่มีหน้าตาแบบภาพอยู่แล้ว สลับเป็นตารางได้ · แท็บอื่นเป็นตารางอย่างเดียว
  // 0 ภาพรวม · 1 คัดกรอง · 2 ตรวจร่างกาย · 3 คำสั่งแพทย์ · 4 สัญญาณชีพ
  // 5 ยา · 6 แล็บ · 7 ภาพถ่าย · 8 ฟอร์ม HOSxP
  bool get _tableOnly =>
      _detailTab == 1 || (_detailTab >= 4 && _detailTab <= 7);

  /// แท็บที่มีทั้งหน้าตาแบบภาพและตาราง
  bool get _hasToggle => const {0, 3}.contains(_detailTab);

  List<Widget> _tableOverlays() {
    final tab = _tabTables[_detailTab]!;
    return [
      Positioned(
        left: 16.0,
        top: _tableOnly ? 14.0 : 58.0,
        bottom: 16.0,
        child: LayoutBuilder(builder: (context, c) {
          return SizedBox(
            width: math.min(820.0, MediaQuery.of(context).size.width * 0.64),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 80.0),
              child: ErDetailTable(hn: _caseP().hn, tab: tab),
            ),
          );
        }),
      ),
    ];
  }

  /// แท็บสัญญาณชีพ (ผู้ใช้ 2026-12-02: ให้เหมือนหน้าอื่นในแอป ไม่ใช้พื้นกรมท่า กราฟใหญ่)
  /// โครงหน้าเดียวกับหน้ายา / Lab (`_clyInfoPage`): หัวใหญ่ + ภาพมอนิเตอร์ + ผู้บันทึกรอบล่าสุด
  /// ช่องค่า = `_vsBento` ชุดเดียวกับการ์ดสัญญาณชีพหน้าภาพรวม (แตะ = กางเต็มแถว กราฟใหญ่ + สถิติ)
  ///   เปิดหน้าครั้งแรกของผู้ป่วยรายนี้ = กางค่าแรกที่ผิดปกติให้เลย (ไม่มี = HR)
  /// GCS + รูม่านตา = `_neuroRow` ชุดเดียวกับหน้าภาพรวม
  /// รอบที่วัด = การ์ด `_dxCard` แถวละรอบ ค่าเรียงคอลัมน์ (หน่วยอยู่หัวคอลัมน์) ผิดปกติ = ตัวแดง
  /// ค่ามาจากเคส (_caseVitals) และตารางสัญญาณชีพเดิม (erTablesFor ErTab.vitals) รวมจุดผิดปกติ
  /// มือถือ: ปุ่มเลือกรอบที่วัดในแถบหัวหน้าสัญญาณชีพ (ขวาบน) · ค่าเริ่ม = รอบล่าสุด
  /// แตะ = แผ่นรายการรอบ (เวลา + ผู้วัด) · เลือกแล้วการ์ดสัญญาณชีพแสดงค่ารอบนั้น
  Widget? _vsRoundPick() {
    if (!_ptPhone) return null;
    final hn = _caseP().hn;
    final t = erTablesFor(hn, ErTab.vitals).first;
    final n = t.rows.length;
    if (n < 2) return null;
    String cell(int r, int c) => c < t.rows[r].length ? t.rows[r][c] : '-';
    final cur = _vsRoundTab != null && _vsRoundTab!.$1 == hn
        ? _vsRoundTab!.$2.clamp(0, n - 1).toInt()
        : 0;
    Future<void> pick() async {
      HapticFeedback.selectionClick();
      final r = await showModalBottomSheet<int>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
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
                  child: Text('เลือกรอบที่วัด',
                      style:
                          _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
                ),
              ),
              for (var i = 0; i < n; i++)
                InkWell(
                  onTap: () => Navigator.of(ctx).pop(i),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 12.0),
                    child: Row(children: [
                      SizedBox(
                        width: 72.0,
                        child: Text(_clock(cell(n - 1 - i, 0)),
                            style: _num(15.0,
                                color: _inkTitle, weight: FontWeight.w500)),
                      ),
                      Expanded(
                        child: Text(
                            [if (i == 0) 'ล่าสุด', cell(n - 1 - i, 9)]
                                .join('  '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(13.5,
                                color: _ink3, weight: FontWeight.w500)),
                      ),
                      if (i == cur)
                        const Icon(Icons.check_rounded,
                            size: 22.0, color: _blue),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      );
      if (r != null && mounted) setState(() => _vsRoundTab = (hn, r));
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
            const Icon(Icons.schedule_rounded, size: 16.0, color: _blue),
            const SizedBox(width: 8.0),
            Text('${_clock(cell(n - 1 - cur, 0))}${cur == 0 ? '  ล่าสุด' : ''}',
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w500)),
            const SizedBox(width: 2.0),
            const Icon(Icons.expand_more_rounded, size: 20.0, color: _ink2),
          ]),
        ),
      ),
    );
  }

  Widget _clyVitalsPage() {
    final hn = _caseP().hn;
    final t = erTablesFor(hn, ErTab.vitals).first;
    final n = t.rows.length;
    final vs = _caseVitals();
    String cell(int r, int c) => c < t.rows[r].length ? t.rows[r][c] : '-';
    if (n > 0 && _vsAutoHn != hn) {
      _vsAutoHn = hn;
      final first = [
        for (final l in const ['HR', 'BP', 'RR', 'BT', 'SpO₂'])
          if (vs.where((v) => v.label == l && v.series.isNotEmpty).firstOrNull
              case final v?)
            v
      ];
      final open =
          first.where((v) => v.color == _red).firstOrNull ?? first.firstOrNull;
      if (open != null && _vsOpen == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _vsOpen == null) setState(() => _vsOpen = open.label);
        });
      }
    }

    String gcsShort(String raw) {
      final g = RegExp(r'E(\d)\D*V(\d)\D*M(\d)').firstMatch(raw);
      if (g == null) return raw;
      final sum = [1, 2, 3].fold<int>(0, (a, k) => a + int.parse(g.group(k)!));
      return '$sum';
    }

    // รูปผู้วัด: จับคู่ชื่อในบันทึก (เช่น "พย. วราภรณ์ ส.") กับรายชื่อเจ้าหน้าที่ของกะ (avatar 3D)
    ErUser? staffOf(String who) {
      final first = who.split(' ').where((x) => !x.endsWith('.')).firstOrNull;
      if (first == null) return null;
      return erStaff.where((u) => u.name.contains(first)).firstOrNull;
    }

    String? faceOf(String who) => staffOf(who)?.face;

    // ค่าหลักของรอบ: (ชื่อ, หน่วย, คอลัมน์) · ผิดปกติขึ้นก่อน ตัวแดงหนา · ปกติตามหลัง ตัวเทา
    const cols = [
      ('HR', 'bpm', 2),
      ('BP', 'mmHg', 4),
      ('RR', '/min', 3),
      ('BT', '°C', 1),
      ('SpO₂', '%', 5),
    ];
    // รอบที่วัด = การ์ดซ้อนบนเส้นแขนง ภาษาเดียวกับหน้าคำสั่งแพทย์ (ผู้ใช้ 2026-12-02 "ลองไปดูในหน้าคำสั่งแพทย์")
    // หัวการ์ด = รูปผู้วัด + เวลา + ชื่อผู้วัด
    // ราง = ร่องมนแบบแถบสถานะใบสั่ง Lab · เหรียญ = ภาพ 2.5D ของค่านั้น (ผิดปกติ = ชุดแดง er_vs_icr + ป้าย !)
    //   ใต้ร่อง = ชื่อค่า + ตัวเลข + หน่วย (ผิดปกติ = แดง)
    // ใต้ราง = แถว ชื่อซ้าย ค่าขวา คั่นเส้น: O₂ support · Pain · GCS (แบบแถวรายละเอียดในการ์ดคำสั่ง)
    const art = {
      'HR': 'hr',
      'BP': 'bp',
      'RR': 'rr',
      'BT': 'bt',
      'SpO₂': 'spo2'
    };
    Widget track(int r) {
      const trackH = 36.0, coin = 40.0, lift = 14.0;
      return SizedBox(
        height: lift + trackH + 44.0,
        child: Stack(clipBehavior: Clip.none, children: [
          // ร่อง
          Positioned(
            left: 0.0,
            right: 0.0,
            top: lift,
            height: trackH,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F4),
                borderRadius: BorderRadius.circular(100.0),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(children: [
              for (final (k, u, c) in cols)
                Expanded(
                  child: Builder(builder: (context) {
                    final bad = t.isAlert(r, c);
                    return Column(children: [
                      // เหรียญลอยเหนือร่อง + ป้าย ! มุมขวาบนเมื่อผิดปกติ
                      Stack(clipBehavior: Clip.none, children: [
                        SizedBox.square(
                          dimension: coin + 4.0,
                          child: Image.asset(
                              'assets/images/er_vs_ic${bad ? 'r' : ''}_${art[k]}.png',
                              opacity: AlwaysStoppedAnimation(bad ? 1.0 : 0.85),
                              filterQuality: FilterQuality.medium),
                        ),
                        // เตือน = เหรียญเตือน 2.5D ชุดเดียวกับการ์ดสัญญาณชีพ (ป้ายสามเหลี่ยมแดง) แบบนิ่ง
                        // ไม่ใช้ _vsBadCoin ที่ติ้ง/หมุน/shimmer วน (ผู้ใช้ 2026-12-02 "ตรงนี้ไม่ต้องขยับ")
                        if (bad)
                          const Positioned(
                            right: -6.0,
                            top: -4.0,
                            child: SizedBox.square(
                              dimension: 20.0,
                              child: FittedBox(
                                child: ColorFiltered(
                                  colorFilter: _VsBadCoinState._red,
                                  child: _PeBadge25D(
                                      kind: 1, size: 36.0, tilt: 0.55),
                                ),
                              ),
                            ),
                          ),
                      ]),
                      const SizedBox(height: 6.0),
                      Text(k,
                          style: _t(11.5,
                              color: bad ? _red : _ink3,
                              weight: FontWeight.w600)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(TextSpan(children: [
                          TextSpan(
                              text: cell(r, c),
                              style: _num(14.5,
                                  color: bad ? _red : _inkTitle,
                                  weight: FontWeight.w700)),
                          TextSpan(
                              text: ' $u',
                              style: _t(10.5,
                                  color: bad ? _red : _ink3,
                                  weight: FontWeight.w500)),
                        ])),
                      ),
                    ]);
                  }),
                ),
            ]),
          ),
        ]),
      );
    }

    // แถวรองในแฟ้ม: ไม่มีเส้นคั่น (ผู้ใช้ 2026-12-02 "เอา divider ออก")
    Widget kv(String k, String v, bool bad) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6.0),
          child: Row(children: [
            Text(k, style: _t(13.0, color: _ink2, weight: FontWeight.w500)),
            const SizedBox(width: 12.0),
            Expanded(
              child: Text(v,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(13.5,
                      color: bad ? _red : _inkTitle, weight: FontWeight.w700)),
            ),
          ]),
        );

    // [side] = ระยะซ้ายขวา (ในแฟ้ม 16 · มือถือรายการชิดขอบเนื้อหา 0)
    Widget round(int i, int r, {double side = 16.0}) {
      final who = cell(r, 9);
      final face = faceOf(who);
      final g = RegExp(r'E(\d)\D*V(\d)\D*M(\d)').firstMatch(cell(r, 8));
      // เนื้อแฟ้มของรอบ r (แฟ้มเป็นการ์ดอยู่แล้ว ไม่ซ้อนกรอบ)
      return Padding(
        padding: EdgeInsets.fromLTRB(side, 14.0, side, 6.0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            // เน้นผู้ทำ (ผู้ใช้ 2026-12-02): แบบการ์ดโปรไฟล์ผู้ใช้ใน sidebar
            // รูปวงกลมพื้นฟ้าอ่อน ครอปเห็นหน้า · ชื่อเต็มตัวหนา · ตำแหน่งสีกรมท่า · เวลาอยู่บนแท็บแฟ้มแล้ว
            Container(
              width: 36.0,
              height: 36.0,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: Color(0xFFDCE6F5)),
              child: face == null
                  ? const Icon(Icons.person_rounded, size: 22.0, color: _blue)
                  : Transform.scale(
                      scale: 1.35,
                      alignment: const Alignment(0.0, -0.55),
                      child: Image.asset(face,
                          width: 36.0, height: 36.0, fit: BoxFit.cover),
                    ),
            ),
            const SizedBox(width: 10.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(staffOf(who)?.name ?? who,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(15.0,
                            color: _inkTitle, weight: FontWeight.w700)),
                    Text(
                        staffOf(who) == null
                            ? 'ผู้วัด'
                            : 'ผู้วัด ${staffOf(who)!.roleLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // บรรทัดรองใต้ชื่อ = สไตล์ sub title ของแอป (เทา w500)
                        style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
                  ]),
            ),
          ]),
          const SizedBox(height: 10.0),
          track(r),
          const SizedBox(height: 6.0),
          kv('O₂ support', cell(r, 6), t.isAlert(r, 6)),
          kv('Pain', '${cell(r, 7)}/10', t.isAlert(r, 7)),
          kv(
              'GCS',
              g == null
                  ? cell(r, 8)
                  : '${gcsShort(cell(r, 8))}/15  E${g.group(1)} V${g.group(2)} M${g.group(3)}',
              t.isAlert(r, 8)),
        ]),
      );
    }

    // แท็บแฟ้มเลือกรอบ (แบบ One Day | Continuation หน้าคำสั่งแพทย์): ล่าสุดซ้ายสุด · ดูทีละรอบ
    // ไม่ซ้ำไอคอนทุกรอบ ไม่ยาว (ผู้ใช้ 2026-12-02 "ซ้ำและยาวเกิน") · แนวโน้มข้ามรอบดูที่กราฟด้านบน
    // อ่านค่าปัจจุบันทุกครั้ง: แฟ้มวาดใหม่เฉพาะตัวเอง (ไม่สร้างหน้าใหม่) ค่าที่จับไว้ตอนสร้างหน้าจะค้าง
    int tabAt() => _vsRoundTab != null && _vsRoundTab!.$1 == hn
        ? _vsRoundTab!.$2.clamp(0, math.max(0, n - 1)).toInt()
        : 0;

    return _clyInfoPage(
        'สัญญาณชีพ', 'ค่าที่วัดทุกรอบของการมาครั้งนี้', 'vs', const [],
        empty: n == 0 || vs.isEmpty,
        emptyTitle: 'ยังไม่มีการวัดสัญญาณชีพ',
        emptySub: 'วัดได้ที่ขั้นซักประวัติ\nค่าจะแสดงที่นี่เมื่อบันทึก',
        by: n == 0 ? '-' : cell(n - 1, 9),
        at: n == 0 ? '' : _clock(cell(n - 1, 0)),
        // มอนิเตอร์สัญญาณชีพ (ภาพเดียวกับปุ่มบันทึกครั้งใหม่ในการ์ดหน้าภาพรวม)
        heroArt: SizedBox.square(
          dimension: 200.0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(40.0, 40.0, 0.0, 0.0),
            child: Image.asset('assets/images/er_ic_vs_monitor.png',
                fit: BoxFit.contain, alignment: Alignment.bottomRight),
          ),
        ),
        // มือถือ: การ์ดสัญญาณชีพชุดเดียวกับหน้าผู้ป่วย (_ptVsGrid แตะ = แผ่นรายละเอียด/กราฟ)
        // + ประวัติการวัดทุกรอบเรียงล่าสุดก่อน (แทนแท็บแฟ้มเวลาที่ชื่อแท็บถูกตัด)
        // ผู้ใช้ 2026-12-14 "ทำ สัญญาณชีพ ต่อ"
        extra: _ptPhone
            ? [
                Row(children: [
                  Expanded(
                      child: Text(tabAt() == 0 ? 'ค่าล่าสุด' : 'ค่าที่วัด',
                          style: _t(17.0,
                              color: _inkTitle, weight: FontWeight.w700))),
                  if (n > 0)
                    Text(
                        '${tabAt() == 0 ? 'วัดล่าสุด' : 'วัดเมื่อ'} ${_clock(cell(n - 1 - tabAt(), 0))}',
                        style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
                ]),
                const SizedBox(height: 10.0),
                // รอบที่เลือกจากปุ่มเวลาในแถบหัว (_vsRoundPick) · ค่าเริ่ม = ล่าสุด
                // ผู้ใช้ 2026-12-14 "เอาออก และเอาที่ให้เลือกเวลาไปอยู่ header"
                ..._ptVsGrid(at: n - 1 - tabAt()),
              ]
            : [
                if (vs.isNotEmpty) _vsBento(vs),
                const SizedBox(height: 12.0),
                _neuroRow(),
                const SizedBox(height: 12.0),
                if (n > 0)
                  _soDeckFolder([
                    for (var i = 0; i < n; i++)
                      (
                        _clock(cell(n - 1 - i, 0)),
                        null,
                        () => round(i, n - 1 - i)
                      ),
                  ], tab: (
                    tabAt,
                    (i) => _vsRoundTab = (hn, i)
                  )),
              ]);
  }

  /// ปุ่มสลับ ภาพ | ตาราง ของแท็บภาพรวม ตรวจร่างกาย คำสั่งแพทย์
  Widget _viewToggle() => Container(
        padding: const EdgeInsets.all(3.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(100.0),
          border: Border.all(color: _line, width: 0.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final (i, label, icon) in [
            (0, 'ภาพ', Icons.view_quilt_rounded),
            (1, 'ตาราง', Icons.table_rows_rounded),
          ])
            Material(
              color: (_tableView ? 1 : 0) == i ? _blue : Colors.transparent,
              borderRadius: BorderRadius.circular(100.0),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => setState(() => _tableView = i == 1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12.0, vertical: 6.0),
                  child: Row(children: [
                    Icon(icon,
                        size: 14.0,
                        color:
                            (_tableView ? 1 : 0) == i ? Colors.white : _ink3),
                    const SizedBox(width: 4.0),
                    Text(label,
                        style: _t(10.5,
                            color: (_tableView ? 1 : 0) == i
                                ? Colors.white
                                : _ink2,
                            weight: FontWeight.w700)),
                  ]),
                ),
              ),
            ),
        ]),
      );
}
