// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

// ------------------------------------------------ ปลายทาง Admit / Refer
const String _dispLabel = 'สภาพผู้ป่วยออกจากห้อง ER';
const String _destLabel = 'ตึกผู้ป่วยใน / สถานพยาบาลที่ส่งไป';

// ช่องส่งต่อให้วอร์ด (SBAR): (ชื่อช่องที่เก็บค่า, คำแนะนำ)
const String _sbarWard = 'Ward ที่รับ';
const List<(String, String)> _sbarParts = [
  ('S : สถานการณ์', 'สถานการณ์ปัจจุบันของผู้ป่วย'),
  ('B : ความเป็นมา', 'ประวัติ อาการสำคัญ การรักษาที่ได้รับ'),
  ('A : การประเมิน', 'ผลประเมิน สัญญาณชีพ ปัญหาที่พบ'),
  ('R : ข้อเสนอแนะ', 'สิ่งที่วอร์ดควรทำต่อ'),
  ('งานค้าง', 'เช่น ผล Lab ที่ยังไม่ได้ดู ยาที่ยังไม่ได้ให้'),
];

/// หน้าย่อยเลือกสภาพผู้ป่วยเปิดอยู่ (หัวแผง = breadcrumb · footer = ย้อนกลับ | เสร็จ)
bool _dispPickOpen = false;

/// มือถือ: เพิ่งเลือก Admit = เลื่อนหน้าไปที่หมวด SBAR หนึ่งครั้งหลังวาดเสร็จ
bool _dispShowSbar = false;

/// งานรวบรวมเคสมาลง SBAR ของเคสที่เปิดอยู่ (ล้างเมื่อเปลี่ยนเคส)
_SbarAi? _sbarAi;

class _SbarAi {
  bool busy = false, failed = false;

  /// เวลาที่เติมเสร็จ (เรืองแสงรอบการ์ดหนึ่งครั้ง)
  DateTime? at;

  /// ข้อความที่ใบหม่อนเติมไว้ต่อช่อง · ช่องที่ยังตรงกับค่านี้ = ผู้ใช้ยังไม่แก้ รวบรวมใหม่ทับได้
  final Map<String, String> draft = {};
}

/// วง radio ของรายการเลือกหนึ่งข้อ (แผ่นเลือกเวลา · สภาพผู้ป่วยตอนจำหน่าย · Ward ที่รับ)
/// [onNavy] = วางบนพื้นกรมท่า ใช้วงขาว
Widget _radioRing(bool on, {bool onNavy = false}) => AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 22.0,
      height: 22.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color:
                onNavy ? Colors.white : (on ? _blue : const Color(0xFFBDC1C6)),
            width: on ? 6.5 : 1.5),
      ),
    );

extension _FeaturesWorkflowDispositionPart on _ErFlowHomeWidgetState {
  String get _disp => _filled[_speechStep][_dispLabel] ?? '';

  List<String> _masterNames(String id) {
    final m = ErMaster.maybe;
    if (m == null) return const [];
    for (final t in m.tables) {
      if (t.id == id) return [for (final it in t.activeItems) it.name];
    }
    return const [];
  }

  /// ตัวเลือกปลายทาง: Admit → ตึกเรียงตามที่แนะนำ · Refer → สถานพยาบาล
  List<String> _destOptions() {
    final d = _disp;
    if (d.startsWith('Admit') || d.startsWith('Observe')) return _wardRanked();
    if (d.startsWith('Refer')) {
      final all = _masterNames('er_refer_hospital');
      // Refer ทางจิต: โรงพยาบาลจิตเวชขึ้นก่อน
      return d.contains('จิต')
          ? [
              ...all.where((h) => h.contains('จิตเวช')),
              ...all.where((h) => !h.contains('จิตเวช'))
            ]
          : all;
    }
    return const [];
  }

  /// ตึกผู้ป่วยในเรียงตามความเหมาะกับเคส: ตัดตึกเพศตรงข้าม/สูติสำหรับชาย
  /// แล้วให้คะแนนตามสาขาที่เข้ากับวินิจฉัย ช่องทางด่วน และความรุนแรง
  List<String> _wardRanked() {
    final c = _case;
    final p = _caseP();
    final male = c.sex.contains('ชาย');
    final child = c.age < 15;
    final text = '${c.cc} ${c.dx.map((d) => d.text).join(' ')}'.toLowerCase();
    bool has(List<String> ws) => ws.any(text.contains);
    final critical = p.esi?.level == 1;
    int score(String w) {
      var sc = 0;
      if (child) return w.contains('กุมาร') ? 100 : 0;
      if (p.type == _Ptype.stroke && w.contains('Stroke')) sc += 60;
      if (p.type == _Ptype.stemi && w.contains('CCU')) sc += 60;
      if (p.type == _Ptype.sepsis && w.contains('ICU อายุรกรรม'))
        sc += critical ? 60 : 20;
      if (has(['fracture', 'หัก', 'ผิดรูป']) && w.contains('กระดูก')) sc += 50;
      if (has(['head injury', 'ศีรษะ', 'intracranial']) && w.contains('ประสาท'))
        sc += 45;
      if (p.type == _Ptype.trauma && critical && w.contains('ICU ศัลยกรรม'))
        sc += 55;
      if (p.type == _Ptype.trauma && w.contains('ศัลยกรรม')) sc += 15;
      if (p.type != _Ptype.trauma && w.contains('อายุรกรรม')) sc += 10;
      if (w.contains(male ? 'ชาย' : 'หญิง')) sc += 5;
      return sc;
    }

    final wards = _masterNames('er_ipd_ward').where((w) {
      if (male &&
          (w.contains('หญิง') || w.contains('สูติ') || w.contains('นรีเวช'))) {
        return false;
      }
      if (!male && w.contains('ชาย')) return false;
      if (!child && w.contains('กุมาร')) return false;
      return true;
    }).toList();
    final idx = {for (var i = 0; i < wards.length; i++) wards[i]: i};
    wards.sort((a, b) {
      final d = score(b).compareTo(score(a));
      return d != 0 ? d : idx[a]!.compareTo(idx[b]!);
    });
    return wards;
  }

  /// แถวตึก/สถานพยาบาลที่แนะนำ 3 อันดับแรก แตะเพื่อเลือก (ใต้ช่องปลายทาง)
  Widget _destSuggest() {
    final opts = _destOptions();
    if (opts.isEmpty) {
      return const SizedBox.shrink();
    }
    final cur = _filled[_speechStep][_destLabel];
    // เปลี่ยน Admit ↔ Refer แล้วปลายทางเดิมไม่อยู่ในรายการใหม่: ล้างให้เลือกใหม่
    if (cur != null && cur.isNotEmpty && !opts.contains(cur)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _filled[_speechStep][_destLabel] == cur) {
          setState(() => _filled[_speechStep].remove(_destLabel));
        }
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(spacing: 6.0, runSpacing: 6.0, children: [
          for (var i = 0; i < opts.length && i < 3; i++)
            _Press(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _lastFilled = [(_speechStep, _destLabel, cur)];
                    _filled[_speechStep][_destLabel] = opts[i];
                  });
                },
                child: Container(
                  height: 30.0,
                  padding: const EdgeInsets.symmetric(horizontal: 10.0),
                  decoration: BoxDecoration(
                    color: cur == opts[i] ? _blue : _panel,
                    borderRadius: BorderRadius.circular(100.0),
                    border: Border.all(color: cur == opts[i] ? _blue : _line),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (i == 0 && ErAi.can(ErAiPart.suggest)) ...[
                      Icon(Icons.auto_awesome_rounded,
                          size: 11.0,
                          color: cur == opts[i] ? Colors.white : _blue),
                      const SizedBox(width: 4.0),
                    ],
                    Text(opts[i],
                        style: _t(10.5,
                            color: cur == opts[i] ? Colors.white : _ink2,
                            weight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
        ]),
      ],
    );
  }

  /// ไอคอน + ผลที่ตามมาของแต่ละสภาพผู้ป่วยออกจาก ER
  (IconData, String) _dispMeta(String o) => switch (o) {
        'Admit' => (Icons.local_hotel_rounded, 'รับไว้รักษาและเลือกตึก'),
        'Refer ทางกาย' => (
            Icons.local_shipping_rounded,
            'ส่งต่อและเลือกสถานพยาบาล'
          ),
        'Refer ทางจิต' => (Icons.psychology_rounded, 'ส่งต่อจิตเวช'),
        'รับยา' => (Icons.medication_rounded, 'รับยากลับบ้าน'),
        'Observe' => (Icons.visibility_rounded, 'สังเกตอาการใน ER'),
        'กลับบ้าน' => (Icons.home_rounded, 'จำหน่ายกลับบ้าน'),
        'หนีกลับ' => (Icons.directions_run_rounded, 'ออกโดยไม่แจ้ง'),
        'ปฏิเสธการรักษา' => (Icons.do_not_disturb_on_rounded, 'ลงนามปฏิเสธ'),
        'ตาย' => (Icons.heart_broken_rounded, 'เสียชีวิต'),
        _ => (Icons.logout_rounded, ''),
      };

  /// การ์ดซ้อนรอบแถว: ขาว ขอบ 0.5 มุม 16 · ห่างขอบการ์ดนอก 8 (เว้นล่าง 8)
  Widget _nestCard(Widget child) => Container(
        margin: const EdgeInsets.only(bottom: 8.0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child: child,
      );

  /// แถวสภาพผู้ป่วยออกจาก ER (แบบแถวประเภทอุบัติเหตุ): เหรียญไอคอน · ชื่อ · ค่าที่เลือก
  /// แตะ = รายการให้เลือก
  Widget _dispRow(List<String> opts) {
    final sel = _filled[_speechStep][_dispLabel];
    return _nestCard(_gListRow(
      first: true,
      inset: 8.0,
      lead: _SoStatusCoin.field(
          sel == null ? Icons.logout_rounded : _dispMeta(sel).$1),
      title: 'สภาพผู้ป่วย',
      sub: sel == null
          ? 'ยังไม่ได้เลือก'
          : [sel, _dispMeta(sel).$2].where((t) => t.isNotEmpty).join('  '),
      onTap: () async {
        HapticFeedback.selectionClick();
        setState(() {
          _formFwd = true;
          _dispPickOpen = true;
        });
      },
    ));
  }

  /// หน้าย่อยเลือกสภาพผู้ป่วยเปิดอยู่ (เฉพาะหน้าฟอร์มที่มีช่องสภาพผู้ป่วย)
  bool get _dispPickNested {
    if (!_dispPickOpen || _speechStep >= _forms.length) return false;
    final fs = [for (final (l, _) in _forms[_speechStep]) l];
    return fs.contains(_dispLabel) && fs.elementAtOrNull(_formAt) == _dispLabel;
  }

  void _dispPickClose() => setState(() {
        _formFwd = false;
        _dispPickOpen = false;
      });

  /// breadcrumb: สภาพผู้ป่วยออกจากห้อง ER › เลือกสภาพผู้ป่วย · แตะส่วนแรก = กลับ
  Widget _dispPickCrumb() => Padding(
        padding: const EdgeInsets.fromLTRB(20.0, 10.0, 16.0, 6.0),
        child: Row(children: [
          _CrumbPrev(_dispLabel, onTap: _dispPickClose),
          const _CrumbSep(),
          Expanded(
            child: Text('เลือกสภาพผู้ป่วย',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w600)),
          ),
        ]),
      );

  /// หน้าย่อยเลือกสภาพผู้ป่วย (ภาษาเดียวกับการ์ดระบบหน้าตรวจร่างกาย):
  /// การ์ดละตัวเลือก ภาพประกอบซ้ายบน (เว้นที่ไว้ก่อน) · เลือกอยู่ = ✓ มุมขวาบน · ชื่อหนา + ผลที่ตามมา
  Widget _dispPickPage(List<String> opts) {
    final sel = _filled[_speechStep][_dispLabel];
    Widget card(String o) {
      final on = o == sel;
      final (icon, sub) = _dispMeta(o);
      return _Press(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              _lastFilled = [(_speechStep, _dispLabel, sel)];
              _filled[_speechStep][_dispLabel] = o;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: on ? const Color(0xFFE2EAF8) : _panel,
              borderRadius: BorderRadius.circular(18.0),
              border: Border.all(
                  color: on ? const Color(0x00DADCE0) : const Color(0xFFDADCE0),
                  width: 0.5),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // ที่ภาพประกอบ (รอภาพ 3D) · ตอนนี้ไอคอนของตัวเลือก
                    Container(
                      width: 72.0,
                      height: 72.0,
                      decoration: BoxDecoration(
                        color: on ? _panel : _panelSoft,
                        borderRadius: BorderRadius.circular(16.0),
                      ),
                      child: Icon(icon, size: 28.0, color: _blue),
                    ),
                    const Spacer(),
                    if (on)
                      const Icon(Icons.check_circle_rounded,
                          size: 24.0, color: _blue),
                  ]),
                  const SizedBox(height: 8.0),
                  Text(o,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
                  Text(sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
                ]),
          ),
        ),
      );
    }

    const per = 2;
    return Column(
      key: const ValueKey('disp-pick'),
      children: [
        for (var i = 0; i < opts.length; i += per)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0.0 : 8.0),
            child: IntrinsicHeight(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = i; j < i + per; j++) ...[
                      if (j > i) const SizedBox(width: 8.0),
                      Expanded(
                          child: j < opts.length
                              ? card(opts[j])
                              : const SizedBox.shrink()),
                    ],
                  ]),
            ),
          ),
      ],
    );
  }

  /// พยาบาล + Admit: ต้องเขียนการส่งต่อให้วอร์ด (SBAR)
  bool get _dispSbarOn =>
      ErSession.instance.isNurse && _disp.startsWith('Admit');

  /// มือถือ: หัวข้อหมวดบนพื้นหน้า (ไม่อยู่ในการ์ด)
  Widget _dispPhoneTitle(String t) => Padding(
        padding: const EdgeInsets.only(top: 20.0, bottom: 8.0),
        child: Text(t, style: _t(16.0, color: _inkTitle)),
      );

  /// มือถือ: หน้าของขั้นจำหน่าย · hero เป็นหัวหน้าแล้ว จึงไม่มีการ์ดหัวข้อ/ภาพซ้ำ
  /// สภาพผู้ป่วย = รายการ radio · เลือก Admit = หมวด SBAR ต่อท้าย แล้วเลื่อนลงไปให้เห็น
  Widget _dispPhone(String f, List<String> opts) {
    if (f != _dispLabel) return _dispPhoneTime(f);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _dispPhoneList(opts),
      if (_dispSbarOn) ...[
        Builder(builder: (ctx) {
          if (_dispShowSbar) {
            _dispShowSbar = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!ctx.mounted) return;
              Scrollable.ensureVisible(ctx,
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic);
            });
          }
          // ครั้งแรกของเคสและยังไม่ได้เขียนอะไร = ใบหม่อนรวบรวมจากเคสให้เลย
          if (ErAi.can(ErAiPart.draft) && _sbarAi == null && _sbarEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (ctx.mounted && _sbarAi == null) _sbarCollect();
            });
          }
          return _dispPhoneTitle('เขียนการส่งต่อ (SBAR)');
        }),
        if (ErAi.can(ErAiPart.draft)) _sbarAiLine(),
        _QAiGlow(
          at: _sbarAi?.at,
          radius: 12.0,
          child: _phGroup(_sbarPhoneRows()),
        ),
      ],
    ]);
  }

  bool get _sbarEmpty => _sbarParts
      .every((e) => (_filled[_speechStep][e.$1] ?? '').trim().isEmpty);

  /// ใบหม่อนยืนถือคลิปบอร์ดหลังการ์ด SBAR พูดบอกสถานะในฟองคำพูด + ปุ่มทำอีกครั้ง
  /// กำลังรวบรวม = ท่าคิด (ผู้ใช้ 2026-12-22 "เอาใบหม่อนมาแสดงสิ")
  Widget _sbarAiLine() {
    final job = _sbarAi;
    final busy = job?.busy ?? false;
    // คำพูดสั้น (ใหญ่) + สิ่งที่ต้องทำ (เล็ก) ซ้าย · ปุ่มขวา · โครงเดียวกันทุกสถานะ = สูงเท่ากันเสมอ
    // (ผู้ใช้ 2026-12-22 "text ยาวไป และปุ่มเอาเป็นปุ่ม" · "height ต้องเท่ากันเสมอนะ" · "bubble ยังไม่เลิศ")
    final (say, sub, act) = busy
        ? ('กำลังอ่านเคส', 'รอสักครู่นะคะ', null)
        : (job?.failed ?? false)
            ? ('ยังไม่ครบค่ะ', 'พิมพ์เพิ่มได้เลย', 'ลองใหม่')
            : (job?.draft.isNotEmpty ?? false)
                ? ('ร่างแล้วค่ะ', 'ตรวจก่อนนะคะ', 'รวบรวมใหม่')
                : ('ช่วยร่างไหมคะ', 'รวบรวมจากเคสนี้', 'ร่างเลย');
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      _SbarNurse(thinking: busy),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 18.0),
          child: _BmSay(
            // เปลี่ยนคำพูด = ฟองเด้งออกจากปากหนึ่งครั้ง
            key: ValueKey(say),
            child: Row(children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(say, style: _t(17.0, color: _inkTitle)),
                        Text(sub, style: _t(13.0, color: _ink2)),
                      ]),
                ),
              ),
              const SizedBox(width: 8.0),
              SizedBox(
                height: 44.0,
                child: Center(
                  widthFactor: 1.0,
                  child: act == null
                      ? const Padding(
                          padding: EdgeInsets.only(right: 12.0),
                          child: _SayDots())
                      : Material(
                          color: _panel,
                          borderRadius: BorderRadius.circular(100.0),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _sbarCollect();
                            },
                            child: Container(
                              height: 40.0,
                              alignment: Alignment.center,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16.0),
                              child: Text(act, style: _t(14.0, color: _blue)),
                            ),
                          ),
                        ),
                ),
              ),
            ]),
          ),
        ),
      ),
    ]);
  }

  /// คำสั่งและงานที่ยังไม่ได้ทำของเคส (ไม่รวมรายการตรวจทานของ fast track) = งานค้างที่ส่งต่อวอร์ด
  List<_Task> _sbarPending() {
    final fast = {for (final t in _fastTasks(_caseP().hn)) t.title};
    return [
      for (final t in _allTasks)
        if (!fast.contains(t.title) && !_isDone(t.title)) t
    ];
  }

  /// งานค้างเป็นบรรทัดต่อหมวด (หมวดเดียวกับแท็บคำสั่งแพทย์)
  List<String> _sbarPendingLines() {
    final cat = _soCatMap(_caseP().hn);
    // ชื่อเดียวกันจากคนละใบสั่ง (เช่น CBC) เขียนครั้งเดียว
    final by = <String, Set<String>>{};
    for (final t in _sbarPending()) {
      final k = switch (cat[t.title]) {
        'Medication' => 'ยาและสารน้ำ',
        'Lab' => 'Lab',
        'X-ray' => 'ภาพถ่าย',
        'Procedure' => 'หัตถการ',
        _ => 'อื่น ๆ',
      };
      (by[k] ??= {}).addAll(t.title.split(', '));
    }
    return [
      for (final k in const [
        'ยาและสารน้ำ',
        'Lab',
        'ภาพถ่าย',
        'หัตถการ',
        'อื่น ๆ'
      ])
        if (by[k] case final l?) '$k: ${l.join(', ')}'
    ];
  }

  /// ค่าที่ต้องตรงเป๊ะ (โรคประจำตัว แพ้ยา ยาที่ให้ สัญญาณชีพ แล็บ ภาพ) คัดจากเคสตรง ๆ ไม่ผ่านโมเดล
  ({List<String> b, List<String> a}) _sbarFacts() {
    final c = _case;
    String n(List<double> s) =>
        s.last % 1 == 0 ? s.last.toStringAsFixed(0) : s.last.toString();
    String flat(String x) => x.replaceAll(' · ', ' ');
    String lab(ErLab l) {
      final ref =
          erLabRefs['${l.at.profile}|${l.at.item}'] ?? erLabRefs[l.at.item];
      final unit = l.isNumeric ? (ref?.unit ?? '') : '';
      return flat('${l.name} ${l.resultText}${unit.isEmpty ? '' : ' $unit'}');
    }

    final bad = [
      for (final l in c.labs)
        if (l.abnormal) lab(l)
    ];
    return (
      b: [
        if (c.allergies.isNotEmpty) 'แพ้ ${c.allergies.join(', ')}',
        if (c.underlying.isNotEmpty) 'โรคประจำตัว ${c.underlying.join(', ')}',
        if (c.meds.isNotEmpty)
          'ให้แล้ว ${[
            for (final m in c.meds)
              '${m.name} ${flat(m.route)} (${_clock(m.time)})'
          ].join(', ')}',
      ],
      a: [
        if (c.times.isNotEmpty)
          'สัญญาณชีพ ${_clock(c.times.last)} BP ${c.bp} mmHg, '
              'HR ${n(c.hr)} ครั้ง/นาที, RR ${n(c.rr)} ครั้ง/นาที, '
              'SpO2 ${n(c.spo2)}%, BT ${n(c.bt)} °C',
        if (bad.isNotEmpty) 'แล็บผิดปกติ ${bad.join(', ')}',
        if (c.imaging.isNotEmpty)
          'ภาพถ่าย ${[
            for (final i in c.imaging) '${i.name} ${i.result}'
          ].join(', ')}',
      ],
    );
  }

  /// ข้อมูลเคสสำหรับ SBAR (ไม่มีชื่อ/HN): เคส + สิ่งที่บันทึกในรอบนี้ + คำสั่ง + ผลสังเกตอาการ
  String _sbarCaseText() {
    final dx = _dcDiagnoses();
    return [
      _caseContext(),
      ..._dxCaseText().split('\n').where((l) =>
          l.startsWith('[HPI]') ||
          l.startsWith('[PE]') ||
          l.startsWith('[ROS]')),
      if (dx.isNotEmpty) 'วินิจฉัยที่ลงในรอบนี้: $dx',
      for (final t in _allTasks)
        if (_isDone(t.title)) 'คำสั่งที่ทำแล้ว: ${t.title}',
      for (final a in _obsDraftOf(_caseP()).plan)
        for (final (t, x) in a.recs)
          if (x.isNotEmpty) 'สังเกตอาการ ${a.name} ${_obsHm(t)} น.: $x',
    ].join('\n');
  }

  /// ใบหม่อนรวบรวมจากเคสมาลง S B A R และงานค้าง
  /// (ผู้ใช้ 2026-12-22 "ให้มันรวบรวมจากเคสมากรอกให้ได้มั้ย")
  /// เติมเฉพาะช่องที่ว่างหรือยังเป็นร่างเดิม ไม่ทับที่ผู้ใช้พิมพ์ · งานค้างมาจากคำสั่งจริง ไม่ผ่านโมเดล
  Future<void> _sbarCollect() async {
    if (_sbarAi?.busy ?? false) return;
    final job = _sbarAi ??= _SbarAi();
    final st = _speechStep;
    final src = _sbarCaseText();
    final facts = _sbarFacts();
    final pending = _sbarPendingLines();
    setState(() {
      job.busy = true;
      job.failed = false;
    });
    Map<String, dynamic>? r;
    try {
      final out = await ErAi.chat([
        {
          'role': 'system',
          'content': '''
คุณช่วยพยาบาลห้องฉุกเฉินเขียนใบส่งต่อผู้ป่วยให้หอผู้ป่วยในแบบ SBAR จากข้อมูลเคสที่ให้เท่านั้น
- s สถานการณ์: เพศ อายุ มาด้วยอาการอะไร วินิจฉัยหลักไม่เกิน 3 โรค (ไม่ใส่อาการหรือโรคประจำตัว) (1-2 ข้อ)
- b ความเป็นมา: เหตุการณ์ก่อนมาโรงพยาบาลและการดูแลก่อนถึง (1-2 ข้อ)
- a การประเมิน: ความรู้สึกตัว ผลตรวจร่างกาย และปัญหาที่ยังต้องดูแลตอนนี้ (1-2 ข้อ) เขียนเป็นคำ ห้ามใส่ตัวเลข BP HR RR SpO2 BT
- r ข้อเสนอแนะ: สิ่งที่วอร์ดต้องทำต่อหรือเฝ้าระวัง เอาจาก "ขั้นถัดไปที่วางแผนไว้" บันทึกพยาบาล และค่าที่ผิดปกติ (1-3 ข้อ)
  ห้ามเสนอยา การรักษา หรือการตรวจที่ไม่มีในข้อมูล ไม่ต้องไล่รายการคำสั่ง
ระบบใส่ โรคประจำตัว ประวัติแพ้ ยาที่ให้แล้ว สัญญาณชีพ ผลแล็บ ภาพถ่าย และงานค้างให้เองแล้ว ห้ามเขียนซ้ำใน s b a
กติกา: ใช้เฉพาะข้อมูลที่ให้ ห้ามเดา ห้ามแต่งค่า ห้ามสรุปภาวะหรือโรคใหม่ที่ไม่ได้เขียนไว้ในข้อมูล ตัวเลขคัดลอกตรงตัว ไม่มีข้อมูล = [] ห้ามเขียนว่า "ไม่มีข้อมูล"
แต่ละข้อเป็นประโยคสั้น ภาษาไทยแบบบันทึกการพยาบาล ไม่ใส่หัวข้อ ไม่ใส่ป้ายในวงเล็บเหลี่ยม เวลาลงท้ายด้วย "น."
หน่วย: BP mmHg, HR และ RR ครั้ง/นาที, SpO2 %, BT °C
ตอบ JSON เท่านั้น: {"s":[""],"b":[""],"a":[""],"r":[""]}'''
        },
        {'role': 'user', 'content': 'ข้อมูลเคส:\n$src'},
      ],
              part: ErAiPart.draft,
              json: true,
              fast: true,
              temperature: 0.1,
              maxTokens: 1200)
          .timeout(const Duration(seconds: 45));
      r = ErAi.extractJson(out);
    } catch (e) {
      debugPrint('SBAR รวบรวมไม่สำเร็จ: $e');
    }
    // เปลี่ยนเคสระหว่างรอ = ทิ้งผล
    if (!mounted || !identical(_sbarAi, job)) return;

    // ไม่เชื่อโมเดลอย่างเดียว: ข้อที่มีตัวเลขซึ่งไม่อยู่ในข้อมูลเคส = ตัดทิ้ง
    final flat = src.replaceAll(',', '');
    bool known(String x) => RegExp(r'\d+(?:\.\d+)?')
        .allMatches(x.replaceAll(',', ''))
        .every((m) => RegExp('(?<![\\d.])${RegExp.escape(m.group(0)!)}(?!\\d)')
            .hasMatch(flat));
    List<String> lines(String k) => [
          for (final x in r?[k] is List ? r![k] as List : [r?[k] ?? ''])
            if ('$x'.replaceAll(RegExp(r'\[[A-Z]+\]\s*'), '').trim()
                case final t when t.isNotEmpty && known(t))
              t
        ];
    final (:b, :a) = facts;
    final got = [
      lines('s'),
      // แสดงแค่ 5 บรรทัด: แพ้ยาและสัญญาณชีพขึ้นก่อน ไม่ให้โดนตัด
      [...b.take(1), ...lines('b'), ...b.skip(1)],
      [...a.take(1), ...lines('a'), ...a.skip(1)],
      lines('r'),
      pending,
    ];
    setState(() {
      job.busy = false;
      job.failed = r == null;
      for (final (i, (l, _)) in _sbarParts.indexed) {
        final now = (_filled[st][l] ?? '').trim();
        final v = got[i].join('\n');
        // ร่างไม่สำเร็จ = เติมเฉพาะช่องว่าง ไม่เอาร่างที่สั้นกว่าไปทับร่างเดิม
        final keep = now.isNotEmpty && (r == null || now != job.draft[l]);
        if (v.isEmpty || keep) continue;
        _filled[st][l] = v;
        job.draft[l] = v;
        job.at = DateTime.now();
        _inlineCtl['$st|$l']?.text = v;
      }
    });
  }

  /// ไอคอนหน้าแถวของรายการเลือก: ไม่มีวงกลมรอง ช่อง 24
  Widget _pickIcon(IconData ic) => SizedBox(
        width: 24.0,
        height: 24.0,
        child: OverflowBox(
          maxWidth: 40.0,
          maxHeight: 40.0,
          child: _McGIcon(ic, on: true, backing: false, frame: false),
        ),
      );

  /// มือถือ: รายการสภาพผู้ป่วยในการ์ดเดียว · ไอคอนไม่มีวงกลมรอง · ขวา = radio
  /// (ผู้ใช้ 2026-12-22 "ไอคอนไม่เอาวงกลมและเพิ่มขวาเป็น radio")
  Widget _dispPhoneList(List<String> opts) {
    final sel = _filled[_speechStep][_dispLabel];
    return _phGroup([
      for (final o in opts)
        Semantics(
          inMutuallyExclusiveGroup: true,
          checked: o == sel,
          child: _gListRow(
            first: true,
            inset: 16.0,
            lead: _pickIcon(_dispMeta(o).$1),
            title: o,
            sub: _dispMeta(o).$2,
            trail: _radioRing(o == sel),
            onTap: () {
              if (o == sel) return;
              HapticFeedback.selectionClick();
              setState(() {
                _lastFilled = [(_speechStep, _dispLabel, sel)];
                _filled[_speechStep][_dispLabel] = o;
                _dispShowSbar = _dispSbarOn;
              });
            },
          ),
        ),
    ]);
  }

  /// มือถือ: วันเวลาออกจากห้อง · ว่าง = ตอนนี้ / เลือกวันเวลา · ลงแล้ว = แถวเดียวแตะเพื่อแก้
  Widget _dispPhoneTime(String label) {
    final value = _filled[_speechStep][label];
    void put(DateTime t) => setState(() {
          _lastFilled = [(_speechStep, label, value)];
          _filled[_speechStep][label] = _fmtDateTime(t);
        });
    Future<void> pick() async {
      HapticFeedback.selectionClick();
      final v = await _pastSheet('วันเวลาออกจากห้อง', value);
      if (v != null && mounted) put(v);
    }

    if (value != null) {
      return _phGroup([
        _gListRow(
          first: true,
          inset: 12.0,
          lead: const _McGIcon(Icons.event_rounded, on: true),
          title: 'วันเวลาออกจากห้อง',
          sub: value,
          subColor: _inkTitle,
          onTap: pick,
        ),
      ]);
    }
    return _phGroup([
      _gListRow(
        first: true,
        inset: 12.0,
        lead: const _McGIcon(Icons.schedule_rounded, on: true),
        title: 'ตอนนี้',
        sub: _fmtDateTime(DateTime.now()),
        trail: const SizedBox.shrink(),
        onTap: () {
          HapticFeedback.selectionClick();
          put(DateTime.now());
        },
      ),
      _gListRow(
        first: true,
        inset: 12.0,
        lead: const _McGIcon(Icons.edit_calendar_rounded, on: true),
        title: 'เลือกวันเวลา',
        sub: 'กรณีผู้ป่วยออกไปก่อนหน้านี้',
        onTap: pick,
      ),
    ]);
  }

  /// แผ่นเลือกวันเวลาที่ผ่านมาแล้ว (ย้อนได้ 7 วัน เลือกอนาคตไม่ได้) · [cur] = ค่าเดิมรูปแบบ _fmtDateTime
  Future<DateTime?> _pastSheet(String title, String? cur) {
    final now = DateTime.now();
    final first = now.subtract(const Duration(days: 7));
    final m = RegExp(r'^(\d+)/(\d+)/(\d+) (\d+):(\d+)').firstMatch(cur ?? '');
    int n(int i) => int.parse(m!.group(i)!);
    final old = m == null ? now : DateTime(n(3) - 543, n(2), n(1), n(4), n(5));
    return _dtSheet(
      title: title,
      initial: old.isBefore(first) || old.isAfter(now) ? now : old,
      first: first,
      last: now,
      pastQuick: true,
    );
  }

  /// เหตุผลที่ตึกนี้ตรงกับผู้ป่วย (กติกาเดียวกับคะแนนใน _wardRanked) · ไม่มีเหตุผลเฉพาะ = null
  String? _wardWhy(String w) {
    final c = _case;
    final p = _caseP();
    final text = '${c.cc} ${c.dx.map((d) => d.text).join(' ')}'.toLowerCase();
    bool has(List<String> ws) => ws.any(text.contains);
    final esi = p.esi == null ? '' : ' ESI ${p.esi!.level}';
    if (c.age < 15) return w.contains('กุมาร') ? 'อายุ ${c.age} ปี' : null;
    if (p.type == _Ptype.stroke && w.contains('Stroke') ||
        p.type == _Ptype.stemi && w.contains('CCU') ||
        p.type == _Ptype.sepsis && w.contains('ICU อายุรกรรม') ||
        p.type == _Ptype.trauma &&
            p.esi?.level == 1 &&
            w.contains('ICU ศัลยกรรม')) {
      return '${p.type!.label}$esi';
    }
    if (w.contains('กระดูก') && has(['fracture', 'หัก', 'ผิดรูป'])) {
      return 'กระดูกหักหรือผิดรูป';
    }
    if (w.contains('ประสาท') && has(['head injury', 'ศีรษะ', 'intracranial'])) {
      return 'มีอาการที่ศีรษะ';
    }
    return null;
  }

  /// ไอคอนตึก: วิกฤต = จอสัญญาณชีพ · อื่น = ไอคอนสาขาชุดเดียวกับแผนกในหน้า Consult
  IconData _wardIcon(String w) {
    if (w.contains('CCU')) return Icons.favorite_rounded;
    if (w.contains('ICU')) return Icons.monitor_heart_rounded;
    if (w.contains('Stroke')) return Icons.psychology_rounded;
    final dept = _csDeptIn(w);
    for (final (_, items) in _csDeptGroups) {
      for (final (name, ic) in items) {
        if (name == dept) return ic;
      }
    }
    return Icons.king_bed_rounded;
  }

  /// มือถือ: เลือก Ward ที่รับ (ผู้ใช้ 2026-12-22 ตารางการ์ดเดิม "ไม่เลิศ")
  /// ป้ายแขวนบอกทางใน รพ. = ตึกที่ตรงกับผู้ป่วย พร้อมเหตุผล · ตึกอื่น = รายการ radio
  Future<String?> _wardSheet(String? cur) async {
    final all = _wardRanked();
    final signs = [
      for (final w in all)
        if (_wardWhy(w) case final why?) (w, why, _wardIcon(w))
    ].take(3).toList();
    final rest = [
      for (final w in all)
        if (!signs.any((s) => s.$1 == w)) w
    ];
    String? picked;
    Widget head(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(24.0, 0.0, 24.0, 8.0),
          child: Text(t, style: _t(14.0, color: _ink2)),
        );
    Widget row(String w, VoidCallback done) {
      final m = RegExp(r'^(.*?)\s*\((.*)\)$').firstMatch(w);
      return Semantics(
        inMutuallyExclusiveGroup: true,
        checked: w == cur,
        child: _gListRow(
          first: true,
          inset: 24.0,
          lead: _pickIcon(_wardIcon(w)),
          title: m?.group(1) ?? w,
          sub: m?.group(2) ?? '',
          trail: _radioRing(w == cur),
          onTap: () {
            HapticFeedback.selectionClick();
            picked = w;
            done();
          },
        ),
      );
    }

    await _listFlow([
      _ListStep(_sbarWard, const [],
          current: () => cur,
          apply: (_) {},
          // ท้ายรายการจางหาย ไม่ตัดขาดเหนือแถบ home
          page: (done) => ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const [
                      Colors.white,
                      Colors.white,
                      Color(0x00FFFFFF)
                    ],
                    stops: [
                      0.0,
                      ((r.height - 36.0) / r.height).clamp(0.0, 1.0),
                      1.0
                    ],
                  ).createShader(r),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 36.0),
                children: [
                  if (signs.isNotEmpty) ...[
                    head('ตรงกับผู้ป่วยรายนี้'),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 20.0),
                      child: _WardSigns(
                        signs: signs,
                        current: cur,
                        title: _t(16.0, color: Colors.white),
                        sub: _t(13.0, color: Colors.white),
                        onPick: (w) {
                          HapticFeedback.selectionClick();
                          picked = w;
                          done();
                        },
                      ),
                    ),
                    head('ตึกอื่น'),
                  ],
                  for (final w in rest) row(w, done),
                ],
              ))),
    ]);
    return picked;
  }

  /// มือถือ: แถวส่งต่อให้วอร์ด · Ward = แผ่นเลือก · S B A R และงานค้าง = แผ่นพิมพ์ติดคีย์บอร์ด
  List<Widget> _sbarPhoneRows() {
    final st = _speechStep;
    final ward = _filled[st][_sbarWard];
    return [
      _gListRow(
        first: true,
        inset: 12.0,
        lead: const _McGIcon(Icons.local_hospital_rounded, on: true),
        title: _sbarWard,
        sub: ward ?? 'เลือก $_sbarWard',
        subColor: ward == null ? _ink3 : _inkTitle,
        onTap: () async {
          HapticFeedback.selectionClick();
          final v = await _wardSheet(ward);
          if (v == null || !mounted) return;
          setState(() => _filled[st][_sbarWard] = v);
        },
      ),
      for (final (l, hint) in _sbarParts)
        () {
          final v = (_filled[st][l] ?? '').trim();
          final at = l.indexOf(' : ');
          return _gListRow(
            first: true,
            inset: 12.0,
            // ตัวอักษรย่อของ SBAR ในกรอบไอคอนเดียวกับแถวอื่น
            lead: at < 0
                ? const _McGIcon(Icons.assignment_late_rounded, on: true)
                : Container(
                    width: 40.0,
                    height: 40.0,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        color: Color(0xFFD2E3FD), shape: BoxShape.circle),
                    child: Text(l.substring(0, at),
                        style: _t(17.0, color: const Color(0xFF1967D3))),
                  ),
            title: at < 0 ? l : l.substring(at + 3),
            sub: hint,
            // ตัวบาง ไม่เกิน 5 บรรทัด แตะ = อ่านเต็มและแก้ในแผ่นพิมพ์ · หน้าสรุปก่อนบันทึกแสดงครบ
            // (ผู้ใช้ 2026-12-22 "text ที่เป็นรายละเอียดยาว ๆ เอาเป็น บาง ๆ" · "max 5 lines" · "secondary text color")
            subRow: v.isEmpty
                ? null
                : Text(v,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: _t(14.0, color: _ink2, height: 1.5)
                        .copyWith(fontWeight: FontWeight.w400)),
            alignTop: v.isNotEmpty,
            onTap: () async {
              HapticFeedback.selectionClick();
              final t = await _ptQuickInput(v, hint);
              if (t == null || !mounted) return;
              setState(() {
                if (t.trim().isEmpty) {
                  _filled[st].remove(l);
                } else {
                  _filled[st][l] = t.trim();
                }
                _inlineCtl['$st|$l']?.text = t.trim();
              });
            },
          );
        }(),
    ];
  }

  /// การ์ดเลือกสภาพผู้ป่วยออกจาก ER (3 คอลัมน์) · ไอคอน + ชื่อ + ผลที่ตามมา
  Widget _dispCards(
      List<String> opts, String? sel, void Function(String) pick) {
    final meta = _dispMeta;
    const per = 3;
    Widget card(String o) {
      final on = o == sel;
      final (icon, sub) = meta(o);
      return _Press(
        child: GestureDetector(
          onTap: () => pick(o),
          // การ์ดซ้อน: ขาว ขอบ 0.5 มุม 16 · ที่เลือก = พื้นฟ้าอ่อน ตัวกรมท่า (Google style)
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.fromLTRB(10.0, 12.0, 8.0, 12.0),
            decoration: BoxDecoration(
              color: on ? const Color(0xFFE2EAF8) : _panel,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                  color: on ? const Color(0x00DADCE0) : const Color(0xFFDADCE0),
                  width: 0.5),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 22.0, color: _blue),
              const SizedBox(height: 8.0),
              Text(o,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _t(13.0,
                      color: on ? _blue : _inkTitle, weight: FontWeight.w700)),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 2.0),
                Text(sub,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _t(11.0, color: _ink3, weight: FontWeight.w500)),
              ],
            ]),
          ),
        ),
      );
    }

    return Column(children: [
      for (var i = 0; i < opts.length; i += per)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0.0 : 8.0),
          child: IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var j = i; j < i + per; j++) ...[
                if (j > i) const SizedBox(width: 8.0),
                Expanded(
                    child: j < opts.length
                        ? card(opts[j])
                        : const SizedBox.shrink()),
              ],
            ]),
          ),
        ),
    ]);
  }

  /// วันที่-เวลา แบบ พ.ศ. เช่น 25/09/2569 11:20 น.
  String _fmtDateTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.day)}/${two(t.month)}/${t.year + 543} '
        '${two(t.hour)}:${two(t.minute)} น.';
  }

  /// เนื้อหาการ์ดวันเวลา (ภาษาเดียวกับการ์ดเหตุการณ์ในอุบัติเหตุ):
  /// แผ่นปุ่มลัด ตอนนี้ / เลือกวันเวลา · แถววันเวลาที่ลงแล้ว (แตะ = เลือกใหม่)
  Widget _dateTimeTiles(String label) {
    final value = _filled[_speechStep][label];
    void put(DateTime t) {
      HapticFeedback.selectionClick();
      setState(() {
        _lastFilled = [(_speechStep, label, value)];
        _filled[_speechStep][label] = _fmtDateTime(t);
      });
    }

    Future<void> pickCustom() async {
      final now = DateTime.now();
      final d = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: now.subtract(const Duration(days: 7)),
        lastDate: now.add(const Duration(days: 1)),
      );
      if (d == null || !mounted) return;
      final tm = await showTimePicker(
          context: context, initialTime: TimeOfDay.fromDateTime(now));
      if (tm == null || !mounted) return;
      put(DateTime(d.year, d.month, d.day, tm.hour, tm.minute));
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _dxTiles([
        (Icons.schedule_rounded, 'ตอนนี้', () => put(DateTime.now())),
        (Icons.edit_calendar_rounded, 'เลือกวันเวลา', pickCustom),
      ]),
      _nestCard(_gListRow(
        first: true,
        inset: 8.0,
        lead: _SoStatusCoin.field(Icons.event_rounded),
        title: 'วันเวลาออกจากห้อง',
        sub: value ?? 'ยังไม่ได้เลือก',
        onTap: pickCustom,
      )),
    ]);
  }

  /// ช่องวันที่-เวลา: ปุ่ม "ใช้เวลาปัจจุบัน" กดครั้งเดียว · หรือเลือกเองด้วย date/time picker
  Widget _dateTimeField(String label, String? value, VoidCallback? onPick) {
    void put(DateTime t) {
      setState(() {
        _lastFilled = [(_speechStep, label, value)];
        _filled[_speechStep][label] = _fmtDateTime(t);
      });
      onPick?.call();
    }

    Future<void> pickCustom() async {
      final now = DateTime.now();
      final d = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: now.subtract(const Duration(days: 7)),
        lastDate: now.add(const Duration(days: 1)),
      );
      if (d == null || !mounted) return;
      final tm = await showTimePicker(
          context: context, initialTime: TimeOfDay.fromDateTime(now));
      if (tm == null || !mounted) return;
      put(DateTime(d.year, d.month, d.day, tm.hour, tm.minute));
    }

    // แถวเดียว: ช่องวันเวลา (แตะเพื่อเลือกเอง) · ปุ่มนาฬิกา = ใช้เวลาปัจจุบัน
    return Row(children: [
      Expanded(
        child: InkWell(
          onTap: pickCustom,
          borderRadius: BorderRadius.circular(16.0),
          // การ์ดซ้อน: ขาว ขอบ 0.5 มุม 16 (แบบแผ่นในการ์ดหน้าวินิจฉัย)
          child: Container(
            height: 52.0,
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            ),
            child: Row(children: [
              Icon(Icons.event_rounded,
                  size: 18.0, color: value != null ? _blue : _ink3),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(value ?? 'เลือกวันที่และเวลา',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: value != null
                        ? _num(15.0, color: _inkTitle, weight: FontWeight.w700)
                        : _t(13.5, color: _ink3)),
              ),
              const Icon(Icons.edit_calendar_rounded, size: 18.0, color: _ink3),
            ]),
          ),
        ),
      ),
      const SizedBox(width: 8.0),
      // ปุ่มนาฬิกา: ลงวันเวลาปัจจุบันในแตะเดียว
      Tooltip(
        message: 'ใช้เวลาปัจจุบัน · ${_fmtDateTime(DateTime.now())}',
        child: _Press(
          child: GestureDetector(
            onTap: () => put(DateTime.now()),
            // ปุ่มรอง tonal (ปุ่มหลักของหน้าคือปุ่มล่าง)
            child: Container(
              height: 52.0,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              decoration: BoxDecoration(
                color: const Color(0xFFE2EAF8),
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.schedule_rounded, size: 18.0, color: _blue),
                const SizedBox(width: 6.0),
                Text('ตอนนี้',
                    style: _t(13.5, color: _blue, weight: FontWeight.w600)),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }
}

/// ป้ายแขวนบอกทางไปตึก: แผ่นป้ายทรงลูกศรซ้อนลงมาบนเสาแขวนคู่ (ภาษาเดียวกับ _WaySign)
/// ป้ายแรก = กรมท่า (ตรงที่สุด) ป้ายถัดไป = ฟ้าอ่อน สั้นลงทีละขั้น · หย่อนลงมาแล้วแกว่งเบา ๆ ครั้งเดียว
class _WardSigns extends StatefulWidget {
  const _WardSigns({
    required this.signs,
    required this.current,
    required this.title,
    required this.sub,
    required this.onPick,
  });

  /// (ชื่อตึก, เหตุผล, ไอคอน)
  final List<(String, String, IconData)> signs;
  final String? current;
  final TextStyle title, sub;
  final ValueChanged<String> onPick;

  @override
  State<_WardSigns> createState() => _WardSignsState();
}

class _WardSignsState extends State<_WardSigns>
    with SingleTickerProviderStateMixin {
  static const _h = 60.0, _gap = 12.0, _top = 20.0;
  late final AnimationController _hang = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hang.value > 0.0 || _hang.isAnimating) return;
    MediaQuery.disableAnimationsOf(context)
        ? _hang.value = 1.0
        : _hang.forward();
  }

  @override
  void dispose() {
    _hang.dispose();
    super.dispose();
  }

  Widget _rod() => Container(
        width: 4.0,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [
            Color(0xFF9AA2AD),
            Color(0xFFE9ECF0),
            Color(0xFF8A929D),
          ]),
        ),
      );

  Widget _sign(int i, double w) {
    final (name, why, icon) = widget.signs[i];
    final main = i == 0;
    final ink = main ? Colors.white : _blue;
    final on = name == widget.current;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: on,
      child: _Press(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onPick(name),
          child: SizedBox(
            width: w,
            height: _h,
            // แผ่นป้ายหนาเล็กน้อย: เงาบางใต้แผ่นตามทรงลูกศร
            child: PhysicalShape(
              clipper: _ArrowSignClip(),
              clipBehavior: Clip.antiAlias,
              elevation: 3.0,
              shadowColor: _blue.withValues(alpha: 0.45),
              color: main ? _blue : const Color(0xFFD2E0FB),
              child: CustomPaint(
                foregroundPainter: _ArrowSignBorder(
                    color: main
                        ? const Color(0xD9FFFFFF)
                        : _blue.withValues(alpha: 0.28)),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: main
                          ? const [_blue2, _blue]
                          : const [Color(0xFFE6EEFE), Color(0xFFD2E0FB)],
                    ),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(16.0, 0.0, _h * 0.6, 0.0),
                    child: Row(children: [
                      Icon(icon, size: 24.0, color: ink),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: widget.title.copyWith(color: ink)),
                            Text(why,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: widget.sub.copyWith(
                                    color: ink.withValues(alpha: 0.82))),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      _radioRing(on, onNavy: main),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.signs.length;
    final signsH = n * _h + (n - 1) * _gap;
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.0),
        child: ColoredBox(
          color: _phBg,
          child: SizedBox(
            height: _top + signsH + 16.0,
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth - 24.0;
              return AnimatedBuilder(
                animation: _hang,
                // หย่อนลงจากเพดาน (เด้งนิดที่ปลาย) แล้วแกว่งแบบลูกตุ้มหน่วงรอบจุดแขวน
                builder: (context, child) {
                  final t = _hang.value;
                  final drop =
                      Curves.easeOutBack.transform((t / 0.5).clamp(0.0, 1.0));
                  final sw = ((t - 0.3) / 0.7).clamp(0.0, 1.0);
                  return Transform.translate(
                    offset: Offset(0.0, -(1.0 - drop) * (signsH + _top)),
                    child: Transform.rotate(
                      angle: math.sin(sw * math.pi * 3.0) * 0.02 * (1.0 - sw),
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                  );
                },
                child: Stack(clipBehavior: Clip.none, children: [
                  for (final f in const [0.17, 0.66])
                    Positioned(
                      left: 12.0 + f * w,
                      top: -80.0,
                      height: 80.0 + _top + signsH - _h * 0.5,
                      child: _rod(),
                    ),
                  for (var i = 0; i < n; i++)
                    Positioned(
                      left: 12.0,
                      top: _top + i * (_h + _gap),
                      child: _sign(i, w * (1.0 - 0.05 * i)),
                    ),
                ]),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------ สรุปการรับบริการห้องฉุกเฉิน
// ตามฟอร์ม HOSxP "การรับเข้าห้องฉุกเฉิน" + "การคัดแยกและการจำหน่าย"
// แสดงในหน้าสรุปของขั้นคัดกรอง (รับเข้า + คัดแยก) และขั้นจำหน่าย (ครบทุกส่วน)

/// เวลาทางด่วนตามประเภทผู้ป่วย: (ชื่อ, ประเภทที่ใช้)
const List<(String, List<_Ptype>)> _visitStamps = [
  ('เวลาทำ ECG 12 lead', [_Ptype.stemi]),
  ('ทำบอลลูน (STEMI)', [_Ptype.stemi]),
  ('เวลาเริ่ม CT/MRI สมอง', [_Ptype.stroke, _Ptype.trauma]),
  ('ได้รับยาละลายลิ่มเลือด', [_Ptype.stroke, _Ptype.stemi]),
  ('เวลาวินิจฉัย Sepsis', [_Ptype.sepsis]),
  ('ได้รับยา Antibiotics', [_Ptype.sepsis]),
];

/// ธงของ visit (ติ๊กได้ในหน้าสรุป)
const List<String> _visitFlags = [
  'รับไว้สังเกตอาการ (Observe)',
  'ผู้ป่วยคดี',
  'ผู้ป่วยเสียชีวิตก่อนมาถึง รพ.',
  'กลับมารักษาซ้ำ',
];

extension _VisitSummaryPart on _ErFlowHomeWidgetState {
  int _stepIdx(String name) => _steps.indexWhere((s) => s.$2 == name);

  /// ค่าของขั้นอื่น (ข้อมูลรับเข้าอยู่ในขั้นคัดกรอง ผลจำหน่ายอยู่ในขั้นจำหน่าย)
  String? _valOf(String step, String key) {
    final i = _stepIdx(step);
    if (i < 0 || i >= _filled.length) return null;
    final v = _filled[i][key];
    return (v == null || v.isEmpty) ? null : v;
  }

  String? _inOf(String k) => _valOf('คัดกรอง', 'รับเข้า ER - $k');

  /// เวลา/ธงของ visit เก็บไว้ที่ขั้นคัดกรอง (ใช้ร่วมกันทุกหน้าสรุป)
  String? _sumGet(String k) => _valOf('คัดกรอง', 'sum:$k');
  void _sumSet(String k, String? v) {
    final i = _stepIdx('คัดกรอง');
    if (i < 0 || i >= _filled.length) return;
    setState(() {
      if (v == null) {
        _filled[i].remove('sum:$k');
      } else {
        _filled[i]['sum:$k'] = v;
      }
    });
  }

  /// การ์ดสรุปการรับบริการ · full = ขั้นจำหน่าย (เพิ่มการตรวจ ทางด่วน จำหน่าย)
  Widget _visitSummary({required bool full}) {
    final p = _caseP();
    final c = _case;
    final admit = _inOf('วัน-เวลาเข้าห้อง ER') ??
        _fmtDateTime(DateTime.now().subtract(Duration(minutes: p.waitMin)));
    final log = _triLog[p.hn];
    final triTime =
        log != null && log.isNotEmpty ? _fmtDateTime(log.first.$1) : null;

    Widget section(String title, List<Widget> kids) => Padding(
          padding: const EdgeInsets.only(top: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title,
                  style: _t(12.0, color: _blue, weight: FontWeight.w700)),
              const SizedBox(height: 4.0),
              LayoutBuilder(builder: (_, box) {
                final cols = box.maxWidth >= 420 ? 2 : 1;
                final w = (box.maxWidth - (cols - 1) * 12.0) / cols;
                return Wrap(spacing: 12.0, runSpacing: 0.0, children: [
                  for (final k in kids) SizedBox(width: w, child: k),
                ]);
              }),
            ],
          ),
        );
    Widget kv(String k, String? v, {bool bad = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5.0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 128.0,
              child: Text(k,
                  style: _t(11.0, color: _ink3, weight: FontWeight.w500)),
            ),
            Expanded(
              child: Text(v ?? '-',
                  style: _t(12.0,
                      color: bad ? _red : (v == null ? _ink3 : _inkTitle),
                      weight: FontWeight.w600)),
            ),
          ]),
        );
    // เวลาที่บันทึกได้ในหน้านี้: ปุ่ม "ใช้เวลาปัจจุบัน"
    Widget stamp(String k) {
      final v = _sumGet(k);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3.0),
        child: Row(children: [
          SizedBox(
            width: 128.0,
            child:
                Text(k, style: _t(11.0, color: _ink3, weight: FontWeight.w500)),
          ),
          Expanded(
            child: v != null
                ? GestureDetector(
                    onTap: () => _sumSet(k, null),
                    child: Text(v,
                        style: _t(12.0,
                            color: _inkTitle, weight: FontWeight.w600)),
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: _Press(
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _sumSet(k, _fmtDateTime(DateTime.now()));
                        },
                        child: Container(
                          height: 32.0,
                          padding: const EdgeInsets.symmetric(horizontal: 10.0),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _blue.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                          child: Text('ใช้เวลาปัจจุบัน',
                              style: _t(11.0,
                                  color: _blue, weight: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ),
          ),
        ]),
      );
    }

    Widget flag(String k) {
      final on = _sumGet(k) != null;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          _sumSet(k, on ? null : '1');
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 40.0),
          child: Row(children: [
            Icon(
                on
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                size: 20.0,
                color: on ? _blue : _g5),
            const SizedBox(width: 6.0),
            Expanded(
              child: Text(k,
                  style: _t(12.0,
                      color: on ? _blue : _inkTitle, weight: FontWeight.w600)),
            ),
          ]),
        ),
      );
    }

    final stamps = [
      for (final (k, types) in _visitStamps)
        if (p.type != null && types.contains(p.type)) k,
    ];
    final outTime =
        _valOf('จำหน่าย', _outTimeLabel) ?? _inOf('วัน-เวลาออกจาก ER');
    final disp = _valOf('จำหน่าย', _dispLabel) ?? _inOf('สภาพผู้ป่วยออกจาก ER');

    // แบนราบ: อยู่ในกรอบหน้าสรุปอยู่แล้ว ไม่ซ้อนกรอบ/หัวข้อซ้ำ
    return Padding(
      padding: const EdgeInsets.fromLTRB(12.0, 0.0, 12.0, 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          section('การรับเข้าห้องฉุกเฉิน', [
            kv('รับเข้าห้องวันที่', admit),
            kv('เวร', _inOf('เวร')),
            kv('แพทย์เวร', _inOf('แพทย์เวร')),
            kv('ประเภทการมา', c.arrival.isEmpty ? null : c.arrival),
            kv('สภาพ', _inOf('สภาพผู้ป่วย') ?? c.condition),
            kv('ข้อบ่งชี้กรณีฉุกเฉิน', _inOf('ข้อบ่งชี้กรณีฉุกเฉิน')),
            kv('แผนก', _qDeptName),
            kv('เริ่มตรวจ', _inOf('เวลาเริ่มตรวจ')),
            if (full) kv('ตรวจเสร็จ', _inOf('เวลาตรวจเสร็จ')),
          ]),
          section('การคัดแยก', [
            kv('ระดับคัดแยก (Triage)',
                p.esi == null ? null : 'ESI ${p.esi!.level} ${p.esi!.en}'),
            kv('เวลาจัดความเร่งด่วนเสร็จ', triTime),
          ]),
          // ประวัติการคัดแยก
          if (log != null && log.isNotEmpty)
            for (final (t, from, to, kind, why, by) in log)
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Text(
                    '${_fmtDateTime(t)}  ${from == null ? '' : 'ESI $from → '}ESI $to  $kind  $by${why.isEmpty ? '' : '  ($why)'}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _t(11.0, color: _ink2, weight: FontWeight.w500)),
              ),
          if (stamps.isNotEmpty)
            section('เวลาทางด่วน ${p.type!.label}', [
              for (final k in stamps) stamp(k),
            ]),
          if (full) ...[
            section('การจำหน่าย', [
              kv('ผลการรักษาที่ ER', disp),
              stamp('เวลาตัดสินใจจำหน่าย'),
              kv('วันที่/เวลา ออกจากห้อง ER', outTime),
            ]),
          ],
          section('ข้อมูลเพิ่มเติม', [
            for (final f in _visitFlags)
              if (full || f != 'รับไว้สังเกตอาการ (Observe)') flag(f),
          ]),
        ],
      ),
    );
  }
}

/// ใบหม่อนครึ่งตัวถือคลิปบอร์ด โผล่ขึ้นจากหลังขอบบนของการ์ดหนึ่งครั้ง แล้วขยับท่า idle/คิด
class _SbarNurse extends StatelessWidget {
  const _SbarNurse({required this.thinking});
  final bool thinking;

  // ภาพเต็มตัว 225 x 450: ตัดที่ y 280 (ใต้มือที่ถือคลิปบอร์ด)
  static const double _h = 182.0, _show = _h * 280.0 / 450.0;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: _h / 2.0,
        height: _show,
        child: ClipRect(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: still ? 0.0 : 1.0, end: 0.0),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.translate(
                offset: Offset(0.0, _show * v.clamp(-0.02, 1.0)), child: child),
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: _h,
              maxHeight: _h,
              child: _BmFigure(height: _h, thinking: thinking),
            ),
          ),
        ),
      ),
    );
  }
}

/// ฟองคำพูดของใบหม่อน: สีฉากหลังรูปโปรไฟล์ของเธอ (ฟ้า → ม่วงอ่อน) หางโค้งออกจากปาก
/// วางใหม่ (key เปลี่ยน) = เด้งขยายจากหางหนึ่งครั้ง
class _BmSay extends StatelessWidget {
  const _BmSay({super.key, required this.child});
  final Widget child;
  static const double tail = 14.0;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(
            begin: MediaQuery.disableAnimationsOf(context) ? 1.0 : 0.0,
            end: 1.0),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutBack,
        builder: (_, v, child) => Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.scale(
              scale: 0.82 + 0.18 * v,
              alignment: const Alignment(-1.0, 0.2),
              child: child),
        ),
        child: CustomPaint(
          painter: const _BmSayPainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(tail + 18.0, 12.0, 12.0, 12.0),
            child: child,
          ),
        ),
      );
}

class _BmSayPainter extends CustomPainter {
  const _BmSayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const t = _BmSay.tail;
    final y = size.height * 0.56;
    final body = Path()
      ..addRRect(RRect.fromLTRBR(
          t, 0.0, size.width, size.height, const Radius.circular(26.0)));
    // หาง: โคนกว้างกลืนกับตัวฟอง ปลายงอนขึ้นไปหาปาก
    final tip = Path()
      ..moveTo(t + 4.0, y - 13.0)
      ..cubicTo(t + 1.0, y - 5.0, t - 5.0, y - 3.0, 0.0, y - 6.0)
      ..cubicTo(1.0, y + 5.0, t - 3.0, y + 11.0, t + 6.0, y + 13.0)
      ..close();
    canvas.drawPath(
      Path.combine(PathOperation.union, body, tip),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFCFE0FC), Color(0xFFE0D8F9)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_BmSayPainter old) => false;
}

/// จุดสามจุดเด้งไล่กัน = กำลังคิด (สีประกาย AI ของใบหม่อน เขียวใบไม้ → ฟ้า)
class _SayDots extends StatefulWidget {
  const _SayDots();
  @override
  State<_SayDots> createState() => _SayDotsState();
}

class _SayDotsState extends State<_SayDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat();

  static const _colors = [
    Color(0xFF2E9E5B),
    Color(0xFF2F879E),
    Color(0xFF2F6FE0)
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
            for (final (i, c) in _colors.indexed)
              Transform.translate(
                offset: Offset(
                    0.0,
                    -6.0 *
                        math.max(0.0,
                            math.sin((_c.value - i * 0.14) * math.pi * 2.0))),
                child: Container(
                  width: 9.0,
                  height: 9.0,
                  margin: EdgeInsets.only(left: i == 0 ? 0.0 : 6.0),
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                ),
              ),
          ]),
        ),
      );
}
