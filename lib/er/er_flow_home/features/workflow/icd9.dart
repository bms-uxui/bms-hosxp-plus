// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

const String _icd9Label = 'รหัสหัตถการ ICD-9-CM';
const String _procLabel = 'หัตถการที่ทำ';

extension _FeaturesWorkflowIcd9Part on _ErFlowHomeWidgetState {
  /// ICD-9-CM ที่แนะนำจากหัตถการที่เลือก (ผูกรหัสไว้ใน master er_procedure.icd9cm)
  /// คืน (รหัส, ชื่อตาม master er_icd9cm) ไม่เดารหัสเอง
  List<(String, String)> _icd9Suggest() {
    final m = ErMaster.maybe;
    final proc = _filled[_speechStep][_procLabel];
    if (m == null || proc == null || proc.isEmpty) return const [];
    final icd = {
      for (final it
          in m.table('er_icd9cm')?.activeItems ?? const <ErMasterItem>[])
        it.code: it.name
    };
    return [
      for (final it
          in m.table('er_procedure')?.activeItems ?? const <ErMasterItem>[])
        if (proc.contains(it.name) && icd[it.extra['icd9cm']] != null)
          ('${it.extra['icd9cm']}', icd[it.extra['icd9cm']]!),
    ];
  }

  Widget _icd9Bar(List<(String, String)> sug) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            const Icon(Icons.auto_awesome_rounded, size: 12.0, color: _blue),
            const SizedBox(width: 4.0),
            Text('แนะนำจากหัตถการที่ทำ',
                style: _t(9.5, color: _blueHue, weight: FontWeight.w700)),
          ]),
          const SizedBox(height: 4.0),
          Wrap(spacing: 5.0, runSpacing: 5.0, children: [
            for (final (code, name) in sug)
              _optChip('$code · $name',
                  _filled[_speechStep][_icd9Label] == name, false, () {
                setState(() {
                  _lastFilled = [
                    (_speechStep, _icd9Label, _filled[_speechStep][_icd9Label])
                  ];
                  _filled[_speechStep][_icd9Label] = name;
                });
              }, size: 10.5),
          ]),
        ],
      );

  /// เลือกหัตถการแล้ว ICD-9-CM ยังว่าง: เติมรหัสที่ผูกไว้ให้เลย (แก้ได้)
  void _autoIcd9() {
    if (_filled[_speechStep].containsKey(_icd9Label)) return;
    final sug = _icd9Suggest();
    if (sug.isNotEmpty) _filled[_speechStep][_icd9Label] = sug.first.$2;
  }

  /// ให้ผู้ช่วยเสนอ ICD-9-CM จากหัตถการ โดยใช้คู่รหัสใน master เท่านั้น
  String _icd9Prompt() {
    final m = ErMaster.maybe;
    if (m == null) return '';
    final icd = {
      for (final it
          in m.table('er_icd9cm')?.activeItems ?? const <ErMasterItem>[])
        it.code: it.name
    };
    final pairs = [
      for (final it
          in m.table('er_procedure')?.activeItems ?? const <ErMasterItem>[])
        if (icd[it.extra['icd9cm']] != null)
          '- ${it.name} → ${icd[it.extra['icd9cm']]}'
    ].join('\n');
    return '''
เมื่อรู้หัตถการที่ทำ ให้เสนอ "$_icd9Label" ทันทีโดยใส่ชื่อรหัสตามคู่นี้เท่านั้น (ห้ามแต่งรหัสเอง) แล้วถามแพทย์ยืนยัน:
$pairs''';
  }
}

// ------------------------------------------------ หน้าหัตถการ (Figma 227-595)
// หน้าเดียวรวม: เทมเพลต · ชื่อหัตถการ + ICD9 · ผู้ดูแลหัตถการ (ผู้สั่ง ผู้ทำ ผู้ช่วย) · รายละเอียด

/// ชื่อช่องตาม used_by ของ master (er_doctor / er_staff) · ไม่ใช่ช่องบังคับของขั้น
const String _procByLabel = 'ผู้สั่งหัตถการ';
const String _procDoerLabel = 'ผู้ทำหัตถการ';
const String _procAssistLabel = 'ผู้ร่วมทำหัตถการ';
const String _procNoteLabel = 'รายละเอียดหัตถการ';
const String _procAtLabel = 'วันที่ทำหัตถการ';
const String _procSiteLabel = 'บริเวณที่ทำหัตถการ';

/// วันเวลาที่ทำหัตถการ (null = ยังไม่ระบุ ใช้เวลาตอนเปิดหน้า)
DateTime? _procAt;

/// หลายหัตถการ (d18 2026-10-20): รายการที่บันทึกแล้วเก็บเป็น JSON ในช่องนี้
/// ช่องเดี่ยว (ชื่อ ICD9 วันที่ ผู้สั่ง ผู้ทำ ผู้ช่วย รายละเอียด) = ร่างของรายการที่กำลังแก้
/// ไม่ได้แก้อยู่: ชื่อ/ICD9 = สรุปทุกรายการ (บรรทัดละรายการ) ให้ขั้นวินิจฉัยดึงรหัสได้
const String _procListKey = 'หัตถการ - รายการ';

/// กำลังเลือกบริเวณที่ทำหัตถการบนหุ่น 3D (แผง workflow หุบชั่วคราวให้เห็นหุ่น)
/// = (ขั้น, หน้าในขั้น) ที่จะกลับไปเมื่อเลือกเสร็จ/ยกเลิก · null = ไม่ได้เลือกอยู่
(int, int)? _procSitePick;

/// ชั้น studio 3D เปิดเป็นตัวเลือกบริเวณที่ทำหัตถการ (แทนหน้าวาดภาพ PE)
/// _studioSiteNext = ตั้งก่อนเปิด · _peOpenStudio ย้ายมาเป็น _studioSite (เปิด PE ปกติ = null)
void Function(String site, Uint8List? shot, Rect? crop)? _studioSite;
void Function(String site, Uint8List? shot, Rect? crop)? _studioSiteNext;

/// ภาพตำแหน่งจากหุ่น 3D (ซูม + เอียง + ระบายบริเวณ) ถ่ายตอนกด "ใช้บริเวณนี้"
/// key = 'HN|ชื่อบริเวณ' (หุ่นของผู้ป่วยคนเดียวกัน บริเวณเดียวกัน = ภาพเดียวกัน) · ใช้เป็นภาพย่อในการ์ดหัตถการ
/// ค่า = (ภาพทั้งเฟรม, กรอบครอบบริเวณที่ระบาย แบบสัดส่วน 0–1 ของภาพ · null = ทั้งภาพ)
final Map<String, (Uint8List, Rect?)> _procShots = {};

/// บริเวณที่เลือกไว้ตอนเปิด (ชื่อไทย) ไว้ระบายบนหุ่นให้เห็นตั้งแต่แรก
String? _studioSiteCur;

/// หน้าย่อยแก้หัตถการ: null = หน้ารายการ · -1 = เพิ่มใหม่ · n = แก้รายการที่ n
int? _procEdit;

/// Order set หัตถการ: แตะแล้วลงทุกหัตถการในชุดพร้อมกัน (หัตถการตาม master er_procedure, รายละเอียด)
const List<(String, List<(String, String)>)> _procOrderSets = [
  (
    'หมากัด',
    [
      (
        'ทำแผล (Dressing)',
        'ล้างแผลสุนัขกัดด้วยน้ำสะอาดและสบู่ 15 นาที เช็ดด้วย Povidone iodine ไม่เย็บแผล ปิดแผลด้วยก๊อซ'
      ),
      ('ฉีดยา (Injection)', 'ฉีดวัคซีนป้องกันพิษสุนัขบ้า และ Tetanus toxoid'),
    ]
  ),
  (
    'แผลฉีกขาด',
    [
      (
        'ล้างแผล / ตัดเนื้อตาย (Debridement)',
        'ล้างแผลด้วย NSS ตัดเนื้อตายขอบแผล'
      ),
      (
        'เย็บแผล (Suture)',
        'ฉีดยาชา 1% Xylocaine เย็บแผลด้วย Nylon 4-0 ปิดแผลด้วยก๊อซ'
      ),
    ]
  ),
  (
    'งูกัด',
    [
      ('ทำแผล (Dressing)', 'ล้างแผลด้วยน้ำสะอาด ไม่กรีด ไม่ดูดแผล'),
      ('ใส่เฝือกอ่อน / Splint', 'ดามอวัยวะให้อยู่นิ่ง ถอดเครื่องประดับที่รัด'),
      ('เจาะเลือด (Venipuncture)', 'เจาะเลือดส่ง CBC, PT/INR, 20 min WBCT'),
    ]
  ),
  (
    'ฝีหนอง',
    [
      (
        'ผ่าฝี / ระบายหนอง (I&D)',
        'ฉีดยาชา กรีดระบายหนอง ล้างโพรงหนองด้วย NSS ใส่ก๊อซระบาย ปิดแผล'
      ),
    ]
  ),
  (
    'กระดูกหัก',
    [
      (
        'ใส่เฝือกอ่อน / Splint',
        'ใส่เฝือกอ่อนดามบริเวณที่บาดเจ็บ ตรวจชีพจรส่วนปลายและการเคลื่อนไหวหลังใส่ปกติ'
      ),
      ('ฉีดยา (Injection)', 'ให้ยาแก้ปวด'),
    ]
  ),
  (
    'หอบหืด',
    [
      ('พ่นยา (Nebulization)', 'Berodual NB 1 unit'),
      ('ให้ออกซิเจน (Oxygen therapy)', 'O2 cannula 3 LPM'),
    ]
  ),
];

extension _FeaturesWorkflowProcPart on _ErFlowHomeWidgetState {
  List<ErMasterItem> _procMaster(String id) =>
      ErMaster.maybe?.table(id)?.activeItems ?? const <ErMasterItem>[];

  /// ชื่อ ICD-9-CM → รหัส
  Map<String, String> get _icd9Codes => {
        for (final it in _procMaster('er_icd9cm')) it.name: it.code,
      };

  /// บทบาทของบุคลากร (แพทย์ พยาบาล ...) จาก master er_staff
  String? _staffRole(String name) {
    for (final it in _procMaster('er_staff')) {
      if (it.name == name) return '${it.extra['role'] ?? ''}';
    }
    return null;
  }

  /// รูปหน้าซ้อนกัน (สูงสุด 3 + วง +n) วงซ้ายอยู่บน ขอบขาวคั่นแต่ละวง
  Widget _procFaces(List<String> names) {
    const d = 30.0, step = 16.0;
    // วงที่ถูกทับเห็นแค่ฝั่งขวา: อักษร/ตัวเลขขยับไปทางขวา
    const peek = Alignment(0.42, 0.0);
    final shown = names.take(3).toList();
    final more = names.length - shown.length;
    final n = shown.length + (more > 0 ? 1 : 0);
    Widget ring(Widget child) => Container(
          width: d,
          height: d,
          padding: const EdgeInsets.all(2.0),
          decoration:
              const BoxDecoration(shape: BoxShape.circle, color: _panel),
          child: child,
        );
    return SizedBox(
      width: d + step * (n - 1),
      height: d,
      // วาดจากขวาไปซ้าย: วงซ้ายสุด (คนแรก) อยู่บนสุด ทับวงถัดไป
      child: Stack(children: [
        if (more > 0)
          Positioned(
            left: shown.length * step,
            child: ring(Container(
              alignment: peek,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: _panelSoft),
              child: Text('+$more',
                  style: _num(11.0, color: _ink2, weight: FontWeight.w700)),
            )),
          ),
        for (final (i, nm) in shown.indexed.toList().reversed)
          Positioned(
              left: i * step,
              child: ring(_docAvatar(nm, d - 4.0,
                  align: i == 0 ? Alignment.center : peek))),
      ]),
    );
  }

  /// ชื่อบุคลากรไม่รวมวงเล็บท้าย "นพ. ก (รังสีแพทย์)" → "นพ. ก"
  String _procPersonName(String n) =>
      n.replaceFirst(RegExp(r'\s*\([^()]*\)\s*$'), '');

  /// บทบาท: วงเล็บท้ายชื่อก่อน แล้วค่อย master er_staff
  String? _procPersonRole(String n) =>
      RegExp(r'\(([^()]*)\)\s*$').firstMatch(n)?.group(1) ?? _staffRole(n);

  List<String> get _procAssists => [
        for (final s
            in (_filled[_speechStep][_procAssistLabel] ?? '').split('\n'))
          if (s.trim().isNotEmpty) s.trim()
      ];

  void _procSet(String label, String? v) => setState(() {
        _lastFilled = [(_speechStep, label, _filled[_speechStep][label])];
        if (v == null || v.trim().isEmpty) {
          _filled[_speechStep].remove(label);
        } else {
          _filled[_speechStep][label] = v;
        }
      });

  /// ผู้สั่งเริ่มต้น = แพทย์ที่ login อยู่ (แก้ได้)
  String _procAtText(DateTime d) =>
      '${_thDate(d)} ${_clock('${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}')}';

  /// แตะวันที่ทำ: แผ่นเลือกวันเวลาของ ER (_dtSheet ชุดเดียวกับเวลาให้ยา/นัดหมาย)
  /// แทน date/time picker ของ Material · ย้อนได้ 7 วัน ไม่เกินตอนนี้
  Future<void> _procPickAt() async {
    final now = DateTime.now();
    final cur = _procAt ?? now;
    final at = await _dtSheet(
        title: 'วันที่ทำหัตถการ',
        sub: _filled[_speechStep][_procLabel],
        initial: cur.isAfter(now) ? now : cur,
        first: now.subtract(const Duration(days: 7)),
        last: now,
        lateNote: 'เลยเวลาปัจจุบัน');
    if (at == null || !mounted) return;
    _procAt = at;
    _procSet(_procAtLabel, _procAtText(at));
  }

  void _procDefaults() {
    final f = _filled[_speechStep];
    // วันที่ทำ: ค่าเริ่มต้น = ตอนนี้
    if (!f.containsKey(_procAtLabel)) {
      _procAt = DateTime.now();
      f[_procAtLabel] = _procAtText(_procAt!);
    }
    final me = ErSession.instance.user;
    if (f.containsKey(_procByLabel) || me == null) return;
    // พยาบาลในเมนูของแพทย์: ผู้สั่งเริ่มต้น = แพทย์ที่เลือกตอนเข้าเมนู (แบบแพทย์ที่ได้ชื่อตัวเอง)
    if (ErSession.instance.isNurse) {
      if (_soOrderBy[_caseP().hn] case final d?) f[_procByLabel] = d;
      return;
    }
    if (ErSession.instance.role != ErRole.doctor) return;
    // ใช้ชื่อตาม master er_doctor (จับคู่ด้วยชื่อต้น) ให้ตรงกับรายการในตัวเลือก
    final p = me.name.split(' ');
    final first = p.length > 1 ? p[1] : me.name;
    f[_procByLabel] = _procMaster('er_doctor')
            .where((it) => it.name.contains(first))
            .map((it) => it.name)
            .firstOrNull ??
        me.name;
  }

  /// ช่องร่างของหัตถการหนึ่งรายการ (map key → ช่องในฟอร์ม)
  static const _procKeys = {
    'proc': _procLabel,
    'icd': _icd9Label,
    'at': _procAtLabel,
    'site': _procSiteLabel,
    'by': _procByLabel,
    'doer': _procDoerLabel,
    'assist': _procAssistLabel,
    'note': _procNoteLabel,
  };

  /// รายการหัตถการที่บันทึกแล้ว · ข้อมูลเดิมแบบรายการเดียว (ยังไม่มีรายการ) = แปลงเป็นรายการแรก
  List<Map<String, String>> _procItems() {
    final f = _filled[_speechStep];
    final raw = f[_procListKey];
    if (raw != null && raw.isNotEmpty) {
      try {
        return [
          for (final m in (jsonDecode(raw) as List))
            {for (final e in (m as Map).entries) '${e.key}': '${e.value}'}
        ];
      } catch (_) {}
    }
    final one = f[_procLabel];
    if (_procEdit == null && one != null && one.trim().isNotEmpty) {
      return [
        {
          for (final e in _procKeys.entries)
            if (f[e.value] case final v? when v.isNotEmpty) e.key: v
        }
      ];
    }
    return [];
  }

  /// เขียนรายการกลับ + ตั้งช่องสรุป (ชื่อ/ICD9 บรรทัดละรายการ) · ล้างช่องร่าง
  void _procStore(List<Map<String, String>> items) {
    final f = _filled[_speechStep];
    if (items.isEmpty) {
      f.remove(_procListKey);
    } else {
      f[_procListKey] = jsonEncode(items);
    }
    for (final k in _procKeys.values) {
      f.remove(k);
    }
    final names = [
      for (final m in items)
        if ((m['proc'] ?? '').isNotEmpty) m['proc']!
    ];
    final icds = [
      for (final m in items)
        if ((m['icd'] ?? '').isNotEmpty) m['icd']!
    ];
    if (names.isNotEmpty) f[_procLabel] = names.join('\n');
    if (icds.isNotEmpty) f[_icd9Label] = icds.join('\n');
    _inlineCtl['$_speechStep|$_procNoteLabel']?.text = '';
  }

  /// เปิดหน้าย่อยแก้ (i = null = เพิ่มใหม่): ใส่ค่ารายการนั้นลงช่องร่าง
  void _procOpen(int? i) {
    final items = _procItems();
    final f = _filled[_speechStep];
    setState(() {
      _procStore(items);
      for (final k in _procKeys.values) {
        f.remove(k);
      }
      if (i != null && i < items.length) {
        for (final e in _procKeys.entries) {
          if (items[i][e.key] case final v? when v.isNotEmpty) f[e.value] = v;
        }
      }
      _procAt = null;
      _inlineCtl['$_speechStep|$_procNoteLabel']?.text =
          f[_procNoteLabel] ?? '';
      _procEdit = i ?? -1;
    });
  }

  /// บันทึกหน้าย่อย: ต้องมีชื่อหัตถการ · แทนที่รายการเดิมหรือต่อท้าย
  void _procSaveEdit() {
    final f = _filled[_speechStep];
    if ((f[_procLabel] ?? '').trim().isEmpty) {
      HapticFeedback.heavyImpact();
      _wfToast('เลือกชื่อหัตถการก่อนบันทึก', error: true);
      return;
    }
    final item = {
      for (final e in _procKeys.entries)
        if (f[e.value] case final v? when v.trim().isNotEmpty) e.key: v.trim()
    };
    final raw = f[_procListKey];
    final items = raw == null || raw.isEmpty
        ? <Map<String, String>>[]
        : _procItemsRaw(raw);
    final i = _procEdit ?? -1;
    setState(() {
      if (i >= 0 && i < items.length) {
        items[i] = item;
      } else {
        items.add(item);
      }
      _procStore(items);
      _procEdit = null;
    });
  }

  List<Map<String, String>> _procItemsRaw(String raw) {
    try {
      return [
        for (final m in (jsonDecode(raw) as List))
          {for (final e in (m as Map).entries) '${e.key}': '${e.value}'}
      ];
    } catch (_) {
      return [];
    }
  }

  /// ยกเลิกหน้าย่อย: คืนช่องสรุปของรายการเดิม
  void _procCancelEdit() {
    final raw = _filled[_speechStep][_procListKey];
    setState(() {
      _procStore(raw == null || raw.isEmpty ? [] : _procItemsRaw(raw));
      _procEdit = null;
    });
  }

  /// ลบรายการที่ i (ยืนยันจากหน้าย่อย)
  /// ลบหัตถการ: ถามยืนยันก่อนเสมอ (กันลบพลาด) · ยกเลิก + ปุ่มแดง แบบ studio PE
  Future<void> _procDelete(int i) async {
    final name = _filled[_speechStep][_procLabel] ?? 'หัตถการนี้';
    final ok = await _askDelete(
        'ลบหัตถการนี้?', '$name จะถูกลบออกจากรายการหัตถการที่ทำ', 'ลบหัตถการ');
    if (!ok || !mounted) return;
    final raw = _filled[_speechStep][_procListKey];
    final items = raw == null || raw.isEmpty
        ? <Map<String, String>>[]
        : _procItemsRaw(raw);
    setState(() {
      if (i >= 0 && i < items.length) items.removeAt(i);
      _procStore(items);
      _procEdit = null;
    });
  }

  /// Order set: ลงทุกหัตถการในชุดต่อท้ายรายการ (ICD9 ตาม master · ผู้สั่ง = แพทย์ที่ login · เวลา = ตอนนี้)
  void _procApplyOrderSet((String, List<(String, String)>) set) {
    final items = _procItems();
    final codes = {
      for (final it in _procMaster('er_procedure'))
        it.name: '${it.extra['icd9cm'] ?? ''}'
    };
    final icdName = {
      for (final it in _procMaster('er_icd9cm')) it.code: it.name
    };
    final me = ErSession.instance.user;
    // พยาบาลในเมนูของแพทย์: ผู้สั่ง = แพทย์ที่เลือกตอนเข้าเมนู
    String? by = ErSession.instance.isNurse ? _soOrderBy[_caseP().hn] : null;
    if (me != null && ErSession.instance.role == ErRole.doctor) {
      final p = me.name.split(' ');
      final first = p.length > 1 ? p[1] : me.name;
      by = _procMaster('er_doctor')
              .where((it) => it.name.contains(first))
              .map((it) => it.name)
              .firstOrNull ??
          me.name;
    }
    final at = _procAtText(DateTime.now());
    HapticFeedback.selectionClick();
    setState(() {
      for (final (proc, note) in set.$2) {
        items.add({
          'proc': proc,
          if (icdName[codes[proc]] case final n?) 'icd': n,
          'at': at,
          if (by != null) 'by': by,
          if (note.isNotEmpty) 'note': note,
        });
      }
      _procStore(items);
    });
    _wfToast('เพิ่ม ${set.$2.length} หัตถการจากเทมเพลต "${set.$1}"');
  }

  /// หน้าย่อยหัตถการอยู่ (หัวแผง = breadcrumb · footer = ย้อนกลับ | บันทึก) แบบหน้าย่อยวินิจฉัย
  bool get _procNested =>
      _procEdit != null &&
      _speechStep < _steps.length &&
      _steps[_speechStep].$2 == 'หัตถการ' &&
      _formAt == 0;

  Widget _procCrumb() => Padding(
        padding: const EdgeInsets.fromLTRB(20.0, 10.0, 16.0, 6.0),
        child: Row(children: [
          _CrumbPrev('หัตถการที่ทำ', onTap: _procCancelEdit),
          const _CrumbSep(),
          Flexible(
            child: Text((_procEdit ?? -1) < 0 ? 'เพิ่มหัตถการ' : 'แก้หัตถการ',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w600)),
          ),
        ]),
      );

  /// เลือกเทมเพลตหัตถการ: filter bottom sheet แบบเดียวกับเทมเพลตอื่น
  /// หมวดซ้าย = ทั้งหมด + ตามกลุ่มของหัตถการแรกในชุด · รายการขวา = ชื่อชุด + หัตถการในชุด
  Future<void> _procPickOrderSet() async {
    final sets = {for (final t in _procOrderSets) t.$1: t};
    String sub(String k) =>
        sets[k]!.$2.map((x) => x.$1.split(' (').first).join(', ');
    String? picked;
    await _soFilterSheet(
      title: 'เทมเพลตหัตถการ',
      sub: '${sets.length} ชุด',
      // หมวดตามลักษณะงาน (ชุดหนึ่งอยู่ได้หลายหมวด เช่น งูกัด = สัตว์กัด + แผล)
      cats: [
        ('ทั้งหมด', sets.keys.toList()),
        for (final (c, ks) in const [
          ('สัตว์กัด', ['หมากัด', 'งูกัด']),
          ('แผล', ['หมากัด', 'แผลฉีกขาด', 'งูกัด', 'ฝีหนอง']),
          ('กระดูกและข้อ', ['กระดูกหัก', 'งูกัด']),
          ('ทางเดินหายใจ', ['หอบหืด']),
        ])
          if (ks.where(sets.containsKey).isNotEmpty)
            (
              c,
              [
                for (final k in ks)
                  if (sets.containsKey(k)) k
              ]
            ),
        // ชุดที่ยังไม่อยู่ในหมวดไหน = อื่น ๆ
        if (sets.keys
            .where((k) => !const [
                  'หมากัด',
                  'งูกัด',
                  'แผลฉีกขาด',
                  'ฝีหนอง',
                  'กระดูกหัก',
                  'หอบหืด'
                ].contains(k))
            .isNotEmpty)
          (
            'อื่น ๆ',
            [
              for (final k in sets.keys)
                if (!const [
                  'หมากัด',
                  'งูกัด',
                  'แผลฉีกขาด',
                  'ฝีหนอง',
                  'กระดูกหัก',
                  'หอบหืด'
                ].contains(k))
                  k
            ]
          ),
      ],
      current: null,
      label: (k) => '$k (${sets[k]!.$2.length} หัตถการ)',
      note: sub,
      onPick: (k) => picked = k,
    );
    if (picked == null || !mounted) return;
    _procApplyOrderSet(sets[picked]!);
  }

  /// หน้ารายการหัตถการ (design language เดียวกับการ์ด Diagnosis Text):
  /// การ์ดหัว + คำอธิบาย · แผ่นปุ่มลัด เพิ่ม | Order set · แถวรายการ (ชื่อ · ผู้ทำ เวลา · รหัส ICD9 ไม่มีเลขลำดับ)
  Widget _procListPage() {
    if (_ptPhone) return _procListPhone();
    final items = _procItems();
    final codes = _icd9Codes;
    return ListView(
      key: const ValueKey('proc-list'),
      padding: const EdgeInsets.fromLTRB(0.0, 0.0, 4.0, 96.0),
      children: [
        _dxCard(
          'หัตถการที่ทำ',
          'ลงได้หลายรายการ หรือเลือกจากเทมเพลต',
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 4.0, 0.0, 0.0),
            // hero เดียวกับหน้ากิจกรรมพยาบาล (มือสวมถุงมือ)
            child: _dxArtFade(Image.asset('assets/images/er_hero_nurse_act.png',
                fit: BoxFit.contain, alignment: Alignment.bottomRight)),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _dxTiles([
              (Icons.add_rounded, 'เพิ่ม', () => _procOpen(null)),
              (Icons.post_add_rounded, 'เทมเพลต', _procPickOrderSet),
            ]),
            for (final (i, m) in items.indexed)
              _gListRow(
                first: i == 0,
                inset: 8.0,
                titleLines: 2,
                title: m['proc'] ?? '-',
                // บรรทัดรอง = รหัส ICD-9 + เวลา · ขวาสุด = รูปหน้าผู้ทำ/ผู้ช่วยซ้อนกัน
                sub: [
                  if (codes[m['icd']] case final c?) c,
                  if (m['site'] case final st?) st,
                  if (m['at'] case final a?) a,
                ].join('  '),
                onTap: () => _procOpen(i),
                trail: () {
                  final ppl = [
                    for (final k in const ['doer', 'assist'])
                      for (final x in (m[k] ?? '').split('\n'))
                        if (x.trim().isNotEmpty) x.trim()
                  ];
                  return ppl.isEmpty ? null : _procFaces(ppl);
                }(),
              ),
          ]),
        ),
      ],
    );
  }

  /// มือถือ: แบบเดียวกับหน้า HPI มือถือ (_hpiPhone)
  /// ว่าง = หัวข้อกลาง + คำอธิบาย + ปุ่มหลักน้ำเงินเต็มกว้าง "เพิ่มหัตถการ" + pill เลือกเทมเพลต
  /// มีรายการ = แถวรายการบนพื้นเทาอ่อน + pill เพิ่มหัตถการ | เลือกเทมเพลต
  Widget _procListPhone() {
    final items = _procItems();
    return SingleChildScrollView(
      key: const ValueKey('proc-list'),
      // มีรายการ: หัวข้อชิด hero (ผู้ใช้ 2026-12-14 "gap y" hero ↔ หัวข้อ) · ว่าง: เว้นบนตามเดิม
      padding: EdgeInsets.fromLTRB(
          0.0, items.isEmpty ? 12.0 : 0.0, 0.0, _wfFootH + 16.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (items.isEmpty)
          _ptEmptyStep(
            title: 'หัตถการที่ทำ',
            sub: 'ลงได้หลายรายการ หรือเลือกจากเทมเพลต',
            primary: (Icons.add_rounded, 'เพิ่มหัตถการ', () => _procOpen(null)),
            more: [
              (Icons.post_add_rounded, 'เลือกเทมเพลต', _procPickOrderSet),
            ],
          )
        else ...[
          // หัวข้อก่อนรายการ แบบหัวข้อกลุ่มในหน้าเพิ่มหัตถการ (ผู้ใช้ 2026-12-14 "เพิ่ม title ก่อน list")
          Padding(
            padding: const EdgeInsets.fromLTRB(8.0, 0.0, 8.0, 8.0),
            child: Text('หัตถการที่ทำ',
                style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
          ),
          for (final (i, m) in items.indexed) _procCardPhone(i, m),
          // ปุ่มเพิ่ม/เลือกเทมเพลต = แถบค้างบนใต้ hero (_ptStickyPills) ผู้ใช้ 2026-12-15
        ],
      ]),
    );
  }

  /// การ์ดหัตถการบนมือถือ (ผู้ใช้ 2026-12-14 "แสดงผู้สั่งผู้ทำ แสดงรูปตำแหน่ง ขอ creativity")
  /// บน: ภาพตำแหน่งจากหุ่น 3D (ถ่ายตอนเลือกบริเวณ) | ชื่อไทย · ชื่ออังกฤษ · บริเวณ · วันที่ทำ
  /// ล่าง: ผู้สั่ง | ผู้ทำ สองคอลัมน์ในแถวเดียว (ป้ายบน ค่าล่าง ไม่มีรูปหน้า)
  /// การ์ดขาวเส้นขอบบาง · แตะ = แก้รายการ
  /// onTap = แตะการ์ด (หน้าสรุปส่งมาเพื่อกลับไปหน้าแก้ · ไม่ส่ง = เปิดหน้าแก้รายการนี้)
  Widget _procCardPhone(int i, Map<String, String> m, {VoidCallback? onTap}) {
    final name = m['proc'] ?? '-';
    final th = name.split(' (').first;
    final en = RegExp(r'\(([^)]*)\)').firstMatch(name)?.group(1);
    final site = m['site'];
    final shot = site == null ? null : _procShots['${_case.hn}|$site'];
    List<String> ppl(String k) => [
          for (final x in (m[k] ?? '').split('\n'))
            if (x.trim().isNotEmpty) x.trim()
        ];
    final by = ppl('by');
    final doers = [...ppl('doer'), ...ppl('assist')];
    // ผู้สั่ง | ผู้ทำ = คอลัมน์เรียงในแถวเดียว ป้ายบน ค่าล่าง ไม่มีรูปหน้า (วันที่ทำอยู่ใต้ตำแหน่ง)
    // (ผู้ใช้ 2026-12-14 "เปลี่ยนจาก row เป็น column และเรียงต่อกันในแถวเดียว" / "เอารูปออก")
    // ไอคอนนำหน้า = ไอคอนเมนูรางเดียวกับแท็บเล็ต (ผู้ใช้ 2026-12-14 "ไอคอนผู้ทำผู้สั่ง"):
    // ผู้สั่ง = คำสั่งแพทย์ · ผู้ทำ = หมวกพยาบาลของเมนูกิจกรรมพยาบาล
    Widget col(String rail, String label, String? value, {String? more}) =>
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          if (_solarRail[rail] case final sol?)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              // ไอคอนเส้นบางจาก Figma (หมวกพยาบาล) เพิ่มความหนามาก · Phosphor เพิ่มนิดเดียว (แบบเมนูอื่น ๆ)
              child: _SolarIcon(rail,
                  size:
                      24.0, // ใหญ่ขึ้น กลางแนวตั้งของป้าย+ชื่อ (ผู้ใช้ 2026-12-14 "ไอคอนผู้สั่ง ทำ เล็กไป")
                  stroke: 1.5,
                  color: _blue,
                  grow: _figmaRailIcons.contains(rail) ? 0.95 : 0.25,
                  paths: sol.$1),
            ),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: _t(12.0, color: _ink3)),
              const SizedBox(height: 2.0),
              // หลายคน = ป้าย +n ต่อท้ายชื่อในบรรทัดเดียว (ไม่กินอีกบรรทัด · ผู้ใช้ 2026-12-14)
              Row(children: [
                Flexible(
                  child: Text(value ?? 'ยังไม่ระบุ',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          _t(13.5, color: value == null ? _ink3 : _inkTitle)),
                ),
                if (more != null) ...[
                  const SizedBox(width: 4.0),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6.0, vertical: 1.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F3F4),
                      borderRadius: BorderRadius.circular(100.0),
                    ),
                    child: Text(more,
                        style:
                            _num(11.5, color: _ink2, weight: FontWeight.w600)),
                  ),
                ],
              ]),
            ]),
          ),
        ]);
    String? first(List<String> xs) =>
        xs.isEmpty ? null : _procPersonName(xs.first);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: _Press(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap ?? () => _procOpen(i),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12.0, 12.0, 8.0, 8.0),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // ภาพตำแหน่ง: ภาพหุ่นตอนเลือกบริเวณ · ยังไม่มีภาพ = ไอคอนคนจาง
                    // บนการ์ดขาว: กรอบเทาอ่อน + เส้นบาง ให้ขอบภาพ (พื้นขาว) แยกจากการ์ด
                    Container(
                      width: 72.0,
                      height: 72.0,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F3F4),
                        borderRadius: BorderRadius.circular(12.0),
                        border: Border.all(
                            color: const Color(0xFFDADCE0), width: 0.5),
                      ),
                      child: shot != null
                          ? _procShotThumb(shot.$1, shot.$2, 72.0)
                          : Icon(Icons.accessibility_new_rounded,
                              size: 32.0,
                              color: site == null
                                  ? _g5
                                  : _blue.withValues(alpha: 0.6)),
                    ),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ไม่แสดงรหัส ICD-9 บนการ์ด (ผู้ใช้ 2026-12-14 "เอารหัส icd ออก") ดูได้ในหน้าแก้
                            Text(th,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: _t(15.5,
                                    color: _inkTitle, weight: FontWeight.w600)),
                            if (en != null)
                              Text(en,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(12.5, color: _ink3)),
                            const SizedBox(height: 6.0),
                            Row(children: [
                              // ไอคอนเส้นชุดเดียวกับนาฬิกาด้านล่าง (ผู้ใช้ 2026-12-14 "icon style inconsistency")
                              Icon(Icons.location_on_outlined,
                                  size: 14.0,
                                  color: site == null ? _g5 : _blue),
                              const SizedBox(width: 2.0),
                              Flexible(
                                child: Text(site ?? 'ยังไม่ระบุบริเวณ',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(12.5,
                                        color: site == null ? _ink3 : _ink2)),
                              ),
                            ]),
                            // วันที่ทำ ใต้ตำแหน่ง (ผู้ใช้ 2026-12-14)
                            if (m['at'] case final at?) ...[
                              const SizedBox(height: 2.0),
                              Row(children: [
                                const Icon(Icons.schedule_rounded,
                                    size: 14.0, color: _blue),
                                const SizedBox(width: 2.0),
                                Flexible(
                                  child: Text(at,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(12.5, color: _ink2)),
                                ),
                              ]),
                            ],
                          ]),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 2.0),
                      child: Icon(Icons.chevron_right_rounded,
                          size: 20.0, color: _ink3),
                    ),
                  ]),
                  const SizedBox(height: 10.0),
                  const Divider(height: 1.0, thickness: 0.5, color: _line),
                  const SizedBox(height: 6.0),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: col('คำสั่งแพทย์', 'ผู้สั่ง', first(by))),
                    const SizedBox(width: 8.0),
                    Expanded(
                        child: col('กิจกรรมพยาบาล', 'ผู้ทำ', first(doers),
                            more: doers.length > 1
                                ? '+${doers.length - 1}'
                                : null)),
                  ]),
                  // รายละเอียดที่บันทึกไว้ (ถ้ามี) ใต้ผู้สั่ง/ผู้ทำ
                  if ((m['note'] ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 8.0),
                    Text('รายละเอียด', style: _t(12.0, color: _ink3)),
                    const SizedBox(height: 2.0),
                    Text(m['note']!.trim(),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: _t(13.5, color: _inkTitle)),
                  ],
                  const SizedBox(height: 4.0),
                ]),
          ),
        ),
      ),
    );
  }

  /// ภาพย่อตำแหน่ง: แสดงเฉพาะกรอบรอบบริเวณที่ระบาย (crop สัดส่วน 0–1) · null = ทั้งภาพแบบ cover
  Widget _procShotThumb(Uint8List bytes, Rect? crop, double size) {
    if (crop == null || crop.width <= 0.0 || crop.height <= 0.0) {
      return Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true);
    }
    final dw = size / crop.width, dh = size / crop.height;
    return ClipRect(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(clipBehavior: Clip.hardEdge, children: [
          Positioned(
            left: -crop.left * dw,
            top: -crop.top * dh,
            width: dw,
            height: dh,
            child: Image.memory(bytes,
                fit: BoxFit.fill,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium),
          ),
        ]),
      ),
    );
  }

  /// หน้าย่อยแก้หัตถการ (design language เดียวกับหน้าแก้รหัส ICD-10):
  /// การ์ดขาวขอบเทา มุม 16 · หัวการ์ด 16 หนา · แถวแบบรายการ (ชื่อซ้าย ค่าขวา ลูกศร)
  /// รายละเอียด = ช่องพิมพ์พื้นเทาอ่อนแบบหน้าแก้ Diagnosis Text · ลบ = ปุ่ม tonal แดงจาง
  Widget _procPage() {
    if (_procEdit == null) return _procListPage();
    _procDefaults();
    final f = _filled[_speechStep];
    final proc = f[_procLabel];
    final icd = f[_icd9Label];
    final code = icd == null ? null : _icd9Codes[icd];
    final assists = _procAssists;
    final doers = [
      for (final d in (f[_procDoerLabel] ?? '').split('\n'))
        if (d.trim().isNotEmpty) d.trim()
    ];
    // มือถือ: โครงเดียวกับหน้า Diagnosis Text (Figma 1722:2 · ผู้ใช้ 2026-12-15 "ทำให้เหมือน Diagnosis Text")
    // หัวข้อ + ช่องพื้นเทาอ่อนแยกทีละช่อง (ป้ายซ้าย ค่าขวา ค่ายาวขึ้นบรรทัดใต้ป้าย) · ปุ่มลบแดงไม่มีพื้น
    if (_ptPhone) {
      Widget title(String t) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text(t,
                style: _t(16.0, color: _inkTitle, weight: FontWeight.w600)),
          );
      Widget gap(Widget w) =>
          Padding(padding: const EdgeInsets.only(bottom: 8.0), child: w);
      // ช่องคน: รูปหน้า + ชื่อชิดขวา + บรรทัดรอง (บทบาท หรือ และอีก n คน)
      Widget person(String label, String? name, String placeholder,
              {String? sub, Widget? faces, required VoidCallback onTap}) =>
          _phBox(
              Row(children: [
                Text(label,
                    style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
                const SizedBox(width: 12.0),
                Expanded(
                  child:
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    if (faces != null) ...[
                      faces,
                      const SizedBox(width: 10.0),
                    ],
                    Flexible(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(name ?? placeholder,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: _t(14.0,
                                    color: name == null ? _ink3 : _inkTitle)),
                            if (sub != null && sub.isNotEmpty)
                              Text(sub,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(12.0,
                                      color: _ink3, weight: FontWeight.w500)),
                          ]),
                    ),
                  ]),
                ),
              ]),
              onTap);
      final note = f[_procNoteLabel];
      return ListView(
        key: ValueKey('proc-edit-$_procEdit'),
        // บน 0: ช่องเนื้อหาเว้นใต้ hero ให้ 16 แล้ว (ระยะเดียวกันทุกหน้า) · ท้ายเว้นพ้นจุดบอกหน้า + footer
        padding: EdgeInsets.fromLTRB(0.0, 0.0, 0.0, _wfFootH + 48.0),
        children: [
          // หลายช่องในหัวข้อเดียว = การ์ดเดียว คั่นเส้นบาง (ผู้ใช้ 2026-12-15)
          title('หัตถการ'),
          _phGroup([
            _phFieldBox('ชื่อหัตถการ', proc, () => _procFlow(0)),
            _phFieldBox(
                'ICD-9-CM',
                icd == null ? null : [if (code != null) code, icd].join('  '),
                () => _procFlow(1)),
            _phFieldBox('บริเวณที่ทำ', f[_procSiteLabel], _procPickSite),
            _phFieldBox('วันที่ทำ', f[_procAtLabel], _procPickAt),
          ]),
          const SizedBox(height: 20.0),
          title('ผู้ดูแลหัตถการ'),
          _phGroup([
            // ว่าง = "ระบุข้อมูล" แบบช่องอื่นในหน้า
            person('ผู้สั่ง', f[_procByLabel], 'ระบุข้อมูล',
                faces: f[_procByLabel] == null
                    ? null
                    : _procFaces([f[_procByLabel]!]),
                onTap: () => _procFlow(2)),
            person('ผู้ทำ', doers.isEmpty ? null : _procPersonName(doers.first),
                'ระบุข้อมูล',
                sub: doers.length > 1
                    ? 'และอีก ${doers.length - 1} คน'
                    : doers.isEmpty
                        ? null
                        : _procPersonRole(doers.first),
                faces: doers.isEmpty ? null : _procFaces(doers),
                onTap: () => _procFlow(3)),
            if (assists.isNotEmpty)
              person('ผู้ช่วย', _procPersonName(assists.first), '',
                  sub: assists.length > 1
                      ? 'และอีก ${assists.length - 1} คน'
                      : _procPersonRole(assists.first),
                  faces: _procFaces(assists),
                  onTap: () => _procFlow(3)),
          ]),
          const SizedBox(height: 20.0),
          title('รายละเอียด'),
          gap(_phFieldBox('รายละเอียดหัตถการ', note, () async {
            final v = await _ptQuickInput(
                note ?? '', 'เช่น ทำแผลอุบัติเหตุบริเวณหัวเข่า');
            if (v == null || !mounted) return;
            final t = v.trim();
            setState(() {
              if (t.isEmpty) {
                f.remove(_procNoteLabel);
              } else {
                f[_procNoteLabel] = t;
              }
              _inlineCtl['$_speechStep|$_procNoteLabel']?.text = t;
            });
          })),
          // แก้รายการเดิม: ปุ่มลบแบบหน้า Diagnosis Text (แดง ไม่มีพื้น ตัวเล็ก) · แตะแล้วยืนยันก่อน
          if (_procEdit! >= 0)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: TextButton.icon(
                onPressed: () => _procDelete(_procEdit!),
                style: TextButton.styleFrom(
                  foregroundColor: _red,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.0)),
                  minimumSize: const Size(double.infinity, 40.0),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 16.0),
                label: Text('ลบหัตถการนี้',
                    style: _t(13.0, color: _red, weight: FontWeight.w500)),
              ),
            ),
        ],
      );
    }
    final ph = _ptPhone;
    // มือถือ: หัวข้อนอกกล่อง · แถวอยู่ในกล่องขาวเส้นขอบบาง
    // (ผู้ใช้ 2026-12-14 "ใส่ surface" แล้ว "ไม่ชอบสี surface" → ขาว + เส้นขอบบาง เฉพาะหน้าหัตถการ)
    Widget phoneCard(String title, List<Widget> kids) => Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              // หัวข้อกลุ่มแรกชิด hero (ช่องเนื้อหาเว้นบนให้แล้ว) · กลุ่มถัดไปห่างด้วยขอบล่างกลุ่มก่อน
              padding: const EdgeInsets.fromLTRB(8.0, 0.0, 8.0, 8.0),
              child: Text(title,
                  style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(8.0, 2.0, 8.0, 2.0),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: kids),
            ),
          ]),
        );
    Widget card(String title, List<Widget> kids, {Widget? action}) =>
        ph && action == null
            ? phoneCard(title, kids)
            : Container(
                margin: EdgeInsets.only(bottom: ph ? 16.0 : 12.0),
                padding: ph
                    ? const EdgeInsets.fromLTRB(0.0, 8.0, 0.0, 0.0)
                    : const EdgeInsets.fromLTRB(8.0, 14.0, 8.0, 6.0),
                decoration: ph
                    ? null
                    : BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(
                            color: const Color(0xFFDADCE0), width: 0.5),
                      ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8.0, 0.0, 8.0, 4.0),
                        child: Row(children: [
                          Expanded(
                            child: Text(title,
                                style: _t(16.0,
                                    color: _inkTitle, weight: FontWeight.w700)),
                          ),
                          if (action != null) action,
                        ]),
                      ),
                      ...kids,
                    ]),
              );
    return ListView(
      key: ValueKey('proc-edit-$_procEdit'),
      // มือถือ: เว้นท้ายพ้นจุดบอกหน้า + footer ไม่ให้ทับช่องรายละเอียด
      padding: EdgeInsets.fromLTRB(
          0.0, 0.0, ph ? 0.0 : 4.0, ph ? _wfFootH + 48.0 : 96.0),
      children: [
        card('หัตถการ', [
          _procRow('ชื่อหัตถการ', proc,
              first: true,
              placeholder: 'เลือกหัตถการ',
              onTap: () => _procFlow(0)),
          _procRow('ICD-9-CM', icd,
              lead: code, placeholder: 'เลือกรหัส', onTap: () => _procFlow(1)),
          _procRow('บริเวณที่ทำ', f[_procSiteLabel],
              placeholder: 'เลือกบริเวณ', onTap: _procPickSite),
          _procRow('วันที่ทำ', f[_procAtLabel],
              placeholder: 'เลือกวันเวลา', onTap: _procPickAt),
        ]),
        card('ผู้ดูแลหัตถการ', [
          _procRow('ผู้สั่ง', f[_procByLabel],
              first: true,
              faces: f[_procByLabel] == null
                  ? null
                  : _procFaces([f[_procByLabel]!]),
              placeholder: 'เลือกแพทย์',
              onTap: () => _procFlow(2)),
          // ผู้ทำหลายคน (เก็บบรรทัดละคน): แถวเดียว รูปหน้าซ้อนกัน + ชื่อคนแรก และอีก n คน
          // แตะ = เปิด sheet เลือก/เอาออก
          _procRow('ผู้ทำ', doers.isEmpty ? null : _procPersonName(doers.first),
              placeholder: 'เลือกผู้ทำ',
              // คนเดียว = บทบาท · หลายคน = และอีก n คน
              sub: doers.length > 1
                  ? 'และอีก ${doers.length - 1} คน'
                  : doers.isEmpty
                      ? null
                      : _procPersonRole(doers.first),
              faces: doers.isEmpty ? null : _procFaces(doers),
              onTap: () => _procFlow(3)),
          // ผู้ช่วย: แถวเดียวแบบผู้ทำ (เลือก/สลับบทบาทใน sheet ผู้ทำ)
          if (assists.isNotEmpty)
            _procRow('ผู้ช่วย', _procPersonName(assists.first),
                sub: assists.length > 1
                    ? 'และอีก ${assists.length - 1} คน'
                    : _procPersonRole(assists.first),
                faces: _procFaces(assists),
                onTap: () => _procFlow(3)),
        ]),
        // รายละเอียด: ไม่มีการ์ดครอบ · หัวข้อ + ช่องพิมพ์ตรง ๆ (แบบหน้าแก้ Diagnosis Text)
        Padding(
          // มือถือ: ตรงกับหัวข้อการ์ด (ขอบ 8)
          padding: EdgeInsets.fromLTRB(ph ? 8.0 : 4.0, 4.0, 0.0, 8.0),
          child: Text('รายละเอียด',
              style: _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
        ),
        if (ph)
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: _ptQuickField(
                f[_procNoteLabel],
                'เช่น ทำแผลอุบัติเหตุบริเวณหัวเข่า',
                'รายละเอียดหัตถการ',
                (v) => setState(() {
                      if (v.isEmpty) {
                        f.remove(_procNoteLabel);
                      } else {
                        f[_procNoteLabel] = v;
                      }
                      _inlineCtl['$_speechStep|$_procNoteLabel']?.text = v;
                    })),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(4.0, 0.0, 0.0, 16.0),
            child: Container(
              constraints: const BoxConstraints(minHeight: 96.0),
              padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 12.0),
              decoration: BoxDecoration(
                color: _panelSoft,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: _line, width: 0.5),
              ),
              child: _inlineInput(_procNoteLabel, f[_procNoteLabel],
                  hint: 'เช่น ทำแผลอุบัติเหตุบริเวณหัวเข่า',
                  maxLines: 8,
                  style: _t(15.0,
                      color: _inkTitle, weight: FontWeight.w500, height: 1.45),
                  hintStyle: _t(14.0, color: _ink3)),
            ),
          ),
        // แก้รายการเดิม: ปุ่มลบ (tonal แดงจาง เต็มกว้าง แบบหน้าย่อยวินิจฉัย)
        if (_procEdit! >= 0)
          TextButton.icon(
            onPressed: () => _procDelete(_procEdit!),
            style: TextButton.styleFrom(
              foregroundColor: _red,
              backgroundColor: _red.withValues(alpha: 0.08),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.0)),
              minimumSize: const Size(0.0, 48.0),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 20.0),
            label: Text('ลบหัตถการนี้',
                style: _t(14.0, color: _red, weight: FontWeight.w600)),
          ),
      ],
    );
  }

  /// เลือกบริเวณที่ทำหัตถการบนหุ่น 3D ของผู้ป่วย (ฉากตัวเดิมของหน้า): หุบแผง workflow ชั่วคราว
  /// แตะบนหุ่น = ได้ชื่อส่วนของร่างกาย (ชุดเดียวกับตำแหน่งแผล) แล้วกลับมาหน้าแก้หัตถการเดิม
  void _procPickSite() {
    HapticFeedback.selectionClick();
    // ชั้น studio 3D ของภาพตรวจร่างกาย (หุ่นลายเส้น เส้นแบ่งบริเวณ ระบายบริเวณที่แตะ) ทั้งแท็บเล็ตและมือถือ
    // ไม่หุบแผง workflow: เลือกเสร็จกลับมาหน้าเดิมทันที · ชื่อบริเวณชุด CIS เดียวกันทุกเครื่อง
    // (ผู้ใช้ 2026-12-14 "usablity ต่ำ" / "ทำออกมาเหมือนไม่คิด" / มือถือ "ทำเลย")
    final step = _speechStep;
    _studioSiteCur = _filled[step][_procSiteLabel];
    final hn = _case.hn;
    _studioSiteNext = (v, shot, crop) => setState(() {
          _filled[step][_procSiteLabel] = v;
          if (shot != null) _procShots['$hn|$v'] = (shot, crop);
        });
    _peOpenStudio();
  }

  /// จบการเลือกบนหุ่น: where = บริเวณที่เลือก (null = ยกเลิก) · กางแผงกลับที่หน้าเดิม
  void _procSiteDone(String? where) {
    final p = _procSitePick;
    if (p == null) return;
    _procSitePick = null;
    if (where != null) _filled[p.$1][_procSiteLabel] = where;
    _openSpeech(step: p.$1);
    setState(() => _uiIdx = p.$2);
  }

  /// เลือกชื่อหัตถการแบบ filter bottom sheet ชุดเดียวกับเทมเพลต HPI / PE
  Future<void> _procPickSheet() async {
    const groups = [
      ('wound', 'แผล'),
      ('airway', 'ทางเดินหายใจ'),
      ('resus', 'กู้ชีพ'),
      ('vascular', 'หลอดเลือด'),
      ('ortho', 'กระดูกและข้อ'),
      ('chest', 'ทรวงอก'),
      ('gi', 'ทางเดินอาหาร'),
      ('gu', 'ทางเดินปัสสาวะ'),
      ('medication', 'การให้ยา'),
      ('diagnostic', 'ตรวจวินิจฉัย'),
    ];
    final items = _procMaster('er_procedure');
    String g(ErMasterItem it) => '${it.extra['group'] ?? ''}';
    final cats = <(String, List<String>)>[
      ('ทั้งหมด', [for (final it in items) it.name]),
      for (final (k, th) in groups)
        if (items.any((it) => g(it) == k))
          (
            th,
            [
              for (final it in items)
                if (g(it) == k) it.name
            ]
          ),
      if (items.any((it) => !groups.any((x) => x.$1 == g(it))))
        (
          'อื่น ๆ',
          [
            for (final it in items)
              if (!groups.any((x) => x.$1 == g(it))) it.name
          ]
        ),
    ];
    String? picked;
    await _soFilterSheet(
      title: 'หัตถการที่ทำ',
      sub: '${items.length} รายการ',
      cats: cats,
      current: _filled[_speechStep][_procLabel],
      // ชื่อไทยเป็นบรรทัดหลัก · ชื่ออังกฤษในวงเล็บเป็นบรรทัดรอง
      label: (o) => o.split(' (').first,
      note: (o) => RegExp(r'\(([^)]*)\)').firstMatch(o)?.group(1) ?? '',
      onPick: (o) => picked = o,
    );
    if (picked == null || !mounted) return;
    // รหัส ICD-9-CM เติมให้ตามหัตถการ (_autoIcd9) · ไม่เปิด sheet รหัสต่ออัตโนมัติ
    // (ผู้ใช้ 2026-12-14 "หลังเลือกหัตถการแล้วมันเด้งปิดเปิดเอง ผู้ใช้งงแน่") แก้รหัสได้ที่แถว ICD-9-CM
    _applyPick(_procLabel, picked!);
  }

  /// เลือกรหัส ICD-9-CM แบบ filter bottom sheet: หมวดแนะนำ (รหัสของหัตถการที่เลือก) +
  /// หมวดตามกลุ่มหัตถการใน master · รายการ = รหัส + ชื่อ · เลือกแล้วไปต่อผู้สั่ง/ผู้ทำ
  Future<void> _icd9PickSheet() async {
    final codes = _icd9Codes;
    final names = [for (final it in _procMaster('er_icd9cm')) it.name];
    final proc = _filled[_speechStep][_procLabel];
    final sug = proc == null
        ? null
        : '${_procMaster('er_procedure').where((x) => x.name == proc).firstOrNull?.extra['icd9cm'] ?? ''}';
    String? picked;
    await _soFilterSheet(
      title: 'รหัสหัตถการ ICD-9-CM',
      sub: '${names.length} รายการ',
      cats: _icd9Cats([
        if (sug != null && sug.isNotEmpty)
          for (final n in names)
            if (codes[n] == sug) n
      ]),
      current: _filled[_speechStep][_icd9Label],
      label: (o) => o,
      note: (o) => codes[o] ?? '',
      onPick: (o) => picked = o,
    );
    if (picked == null || !mounted) return;
    // เลือกแล้วปิด ไม่เด้งไป sheet ผู้สั่ง/ผู้ทำต่อ (แตะแถวนั้นเอง)
    _applyPick(_icd9Label, picked!);
  }

  /// หมวดของ filter sheet ICD-9-CM (ใช้ทั้งขั้นหัตถการและข้อมูลเพิ่มเติมของขั้นวินิจฉัย)
  /// แนะนำ ([sug]) · ทั้งหมด · ตามกลุ่มหัตถการใน master · อื่น ๆ
  List<(String, List<String>)> _icd9Cats(List<String> sug) {
    const groups = [
      ('wound', 'แผล'),
      ('airway', 'ทางเดินหายใจ'),
      ('resus', 'กู้ชีพ'),
      ('vascular', 'หลอดเลือด'),
      ('ortho', 'กระดูกและข้อ'),
      ('chest', 'ทรวงอก'),
      ('gi', 'ทางเดินอาหาร'),
      ('gu', 'ทางเดินปัสสาวะ'),
      ('medication', 'การให้ยา'),
      ('diagnostic', 'ตรวจวินิจฉัย'),
    ];
    final codes = _icd9Codes;
    final names = [for (final it in _procMaster('er_icd9cm')) it.name];
    // รหัส → กลุ่ม (จากหัตถการที่ผูกรหัสนั้น)
    final groupOf = <String, String>{
      for (final it in _procMaster('er_procedure'))
        if ('${it.extra['icd9cm'] ?? ''}'.isNotEmpty)
          '${it.extra['icd9cm']}': '${it.extra['group'] ?? ''}',
    };
    String g(String name) => groupOf[codes[name]] ?? '';
    return <(String, List<String>)>[
      if (sug.isNotEmpty) ('แนะนำ', sug),
      ('ทั้งหมด', names),
      for (final (k, th) in groups)
        if (names.any((n) => g(n) == k))
          (
            th,
            [
              for (final n in names)
                if (g(n) == k) n
            ]
          ),
      if (names.any((n) => !groups.any((x) => x.$1 == g(n))))
        (
          'อื่น ๆ',
          [
            for (final n in names)
              if (!groups.any((x) => x.$1 == g(n))) n
          ]
        ),
    ].where((c) => c.$2.isNotEmpty).toList();
  }

  /// เลือกต่อเนื่องใน sheet เดียว (แบบ sheet วัด V/S): ชื่อหัตถการ → ICD-9-CM → ผู้สั่ง → ผู้ทำ
  /// เริ่มจากแถวที่แตะ · ถัดไป = ช่องที่ยังว่าง
  Future<void> _procFlow(int from) {
    // ชื่อหัตถการ = filter bottom sheet (หมวดซ้ายตามกลุ่มใน master · ค้นหา + รายการขวา)
    // เลือกแล้วปิด (ICD-9-CM เติมให้ตามหัตถการ)
    if (from == 0) return _procPickSheet();
    if (from == 1) return _icd9PickSheet();
    final f = _filled[_speechStep];
    List<String> lines(String k) => [
          for (final x in (f[k] ?? '').split('\n'))
            if (x.trim().isNotEmpty) x.trim()
        ];
    _ListStep st(String label, String table, String short,
            {Map<String, String>? codes,
            List<String>? opts,
            bool people = false,
            bool many = false,
            bool confirm = false}) =>
        _ListStep(label, opts ?? [for (final it in _procMaster(table)) it.name],
            codes: codes,
            short: short,
            people: people,
            many: many,
            confirm: confirm,
            current: () => f[label],
            apply: (o) => _applyPick(label, o));
    final steps = [
      st(_procLabel, 'er_procedure', 'หัตถการ'),
      // รหัสเติมตามหัตถการ (pre-select) · ถัดไปหยุดให้ยืนยันทุกครั้ง
      st(_icd9Label, 'er_icd9cm', 'ICD-9-CM', codes: _icd9Codes, confirm: true),
      st(_procByLabel, 'er_doctor', 'ผู้สั่ง', opts: _dxDoctors, people: true),
      // ผู้ทำ + ผู้ช่วย ใน sheet เดียว: เลือกแล้วสลับบทบาทได้ท้ายแถว
      _ListStep('ผู้ทำและผู้ช่วย',
          [for (final it in _procMaster('er_staff')) it.name],
          short: 'ผู้ทำ',
          people: true,
          many: true,
          tags: const ['ผู้ทำ', 'ผู้ช่วย'],
          tagOf: (o) => lines(_procDoerLabel).contains(o)
              ? 'ผู้ทำ'
              : lines(_procAssistLabel).contains(o)
                  ? 'ผู้ช่วย'
                  : null,
          setTag: (o, t) => setState(() {
                final d = lines(_procDoerLabel)..remove(o);
                final a = lines(_procAssistLabel)..remove(o);
                if (t == 'ผู้ทำ') d.add(o);
                if (t == 'ผู้ช่วย') a.add(o);
                f[_procDoerLabel] = d.join('\n');
                f[_procAssistLabel] = a.join('\n');
              }),
          current: () => f[_procDoerLabel],
          apply: (_) {}),
    ];
    return _listFlow(steps.sublist(from));
  }

  /// หนึ่งแถวในการ์ด (แบบแถวรายการหน้าแก้ ICD-10): ชื่อช่องซ้าย · ค่าชิดขวา (+ บรรทัดรอง)
  /// เส้นคั่นบางระหว่างแถว · ลูกศรเทา (แตะเลือก) หรือ ✕ (เอาออก) · add = แถวเพิ่มสีกรมท่า
  Widget _procRow(String label, String? value,
          {String? placeholder,
          String? sub,
          String? lead,
          Widget? faces,
          bool first = false,
          bool add = false,
          int valueLines = 2,
          VoidCallback? onTap,
          VoidCallback? remove}) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        if (!first)
          const Divider(height: 1.0, indent: 8.0, endIndent: 8.0, color: _line),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56.0),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8.0, 10.0, 4.0, 10.0),
                child: Row(children: [
                  if (add) ...[
                    const Icon(Icons.add_rounded, size: 20.0, color: _blue),
                    const SizedBox(width: 8.0),
                    Text(label,
                        style: _t(14.0, color: _blue, weight: FontWeight.w600)),
                    const Spacer(),
                  ] else ...[
                    Text(label,
                        style: _t(14.0, color: _ink2, weight: FontWeight.w500)),
                    const SizedBox(width: 12.0),
                    // รูปหน้า (ถ้ามี) ซ้ายของชื่อ ชิดขวาไปด้วยกัน
                    Expanded(
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (faces != null) ...[
                              faces,
                              const SizedBox(width: 10.0),
                            ],
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text.rich(
                                      TextSpan(children: [
                                        if (lead != null && value != null)
                                          TextSpan(
                                              text: '$lead  ',
                                              style: _num(14.0,
                                                  color: _inkTitle,
                                                  weight: FontWeight.w700)),
                                        TextSpan(
                                            text: value ?? placeholder ?? ''),
                                      ]),
                                      maxLines: valueLines,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.right,
                                      style: _t(14.0,
                                          color:
                                              value == null ? _ink3 : _inkTitle,
                                          weight: value == null
                                              ? FontWeight.w500
                                              : FontWeight.w600)),
                                  if (sub != null && sub.isNotEmpty)
                                    Text(sub,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: _t(12.0,
                                            color: _ink3,
                                            weight: FontWeight.w500)),
                                ],
                              ),
                            ),
                          ]),
                    ),
                    const SizedBox(width: 4.0),
                  ],
                  if (remove != null)
                    IconButton(
                      onPressed: remove,
                      iconSize: 18.0,
                      constraints:
                          const BoxConstraints(minWidth: 36.0, minHeight: 36.0),
                      icon: const Icon(Icons.close_rounded, color: _ink3),
                    )
                  else if (!add)
                    const Icon(Icons.chevron_right_rounded,
                        size: 22.0, color: _ink3),
                ]),
              ),
            ),
          ),
        ),
      ]);
}

/// มือถือ: ความสูงแผงล่างของตัวเลือกบริเวณ (ไม่รวมขอบล่างจอ) · ชั้น studio เว้นพื้นที่หุ่นตามนี้
const double _sitePickPanelH = 160.0;

/// ตัวเลือกบริเวณที่ทำหัตถการบนหุ่น 3D (แท็บเล็ต + มือถือ)
/// ใช้ชั้น studio ของภาพตรวจร่างกาย: ฉาก 3D ตัวเดิม หุ่นลายเส้น + เส้นแบ่งบริเวณ (CIS)
/// แตะบนหุ่น = ระบายบริเวณนั้น + ชื่อขึ้นแผงขวา · กด "ใช้บริเวณนี้" จึงลงช่อง (แตะพลาดแก้ได้)
/// ไม่แสดงอาการของเคส/หมุด/กระดูก ให้เห็นแค่หุ่นกับเส้นแบ่ง
class _SitePickStudio extends StatefulWidget {
  const _SitePickStudio(
      {required this.ctl,
      required this.ready,
      this.phone = false,
      this.current,
      required this.focusOf,
      required this.onPick,
      required this.onClose});
  final ErRoomDrawCtl ctl;
  final bool ready;

  /// มือถือ: แถบบน (กลับ + ชื่อ) · หุ่นเต็มกว้าง · แผงล่าง (ชื่อบริเวณ + ปุ่ม) สูง _sitePickPanelH
  final bool phone;

  /// มุมกล้องตอนเลือกบริเวณ: ซูม + เอียง isometric แบบหมุดใน hero หน้ารายละเอียดเคส
  /// back = บริเวณด้านหลัง (หันกล้องไปด้านหลัง)
  final Map<String, Object?> Function(String region, bool back) focusOf;

  /// ชื่อบริเวณที่เลือกไว้แล้ว (ไทย) · ตรงกับบริเวณบนหุ่น = ระบายไว้ตั้งแต่เปิด
  final String? current;

  /// เลือกแล้ว: ชื่อบริเวณ + ภาพฉากตอนซูมบริเวณนั้น (null = ถ่ายไม่ได้) + กรอบครอบบริเวณที่ระบาย
  final void Function(String site, Uint8List? shot, Rect? crop) onPick;
  final VoidCallback onClose;

  @override
  State<_SitePickStudio> createState() => _SitePickStudioState();
}

class _SitePickStudioState extends State<_SitePickStudio> {
  ErRoomDrawCtl get _ctl => widget.ctl;

  // ตัวอักษรแบบเดียวกับ studio ภาพตรวจร่างกาย (_PeStudioState._t)
  TextStyle _t(double size,
          {Color color = _ink, FontWeight weight = FontWeight.w500}) =>
      TextStyle(
          fontFamily: _fontFam,
          fontFamilyFallback: _fontFb,
          fontSize: size * _txtScale,
          color: color,
          fontWeight: _minW(weight));

  /// บริเวณที่แตะ (id แบบ CIS ใน _peRegions)
  late String? _region = _peRegions.entries
      .where((e) => e.value.$1 == widget.current)
      .firstOrNull
      ?.key;

  /// มุมที่หันอยู่: 0 = ด้านหน้า · 2 = ด้านหลัง (ตาม _peTurns)
  int _turn = 0;

  _PeSceneCfg _cfg() => _PeSceneCfg(
        regionSel: _region,
        // เครื่องมือ 'region': แตะบนผิว = ฉากบอกบริเวณ (CIS) ไม่ปักหมุดค้างบนหุ่น
        draw: const {'tool': 'region'},
        onRegion: (r, pt) {
          if (!mounted || r == null || !_peRegions.containsKey(r)) return;
          HapticFeedback.selectionClick();
          setState(() => _region = r);
          // เลือกแล้วซูม + เอียงไปที่บริเวณนั้น (ผู้ใช้ 2026-12-14 "เหมือนในหน้าแรกของรายละเอียดเคส")
          _focusSel();
        },
      );

  void _push() {
    if (mounted && widget.ready) _peScene.value = _cfg();
  }

  /// บริเวณด้านหลัง: id ขึ้นต้นด้วย b (b-head, bul, br-arm ...) หรือกำลังดูด้านหลัง
  bool get _back => _turn == 2 || (_region?.startsWith('b') ?? false);

  void _focusSel() {
    final r = _region;
    if (r == null) return;
    _ctl.focus(widget.focusOf(r, _back));
    _snapLater(r);
  }

  /// ภาพฉากของบริเวณที่เลือก (ถ่ายหลังกล้องเข้าที่) ไว้เป็นภาพย่อในการ์ดหัตถการ
  Uint8List? _shot;
  String? _shotOf;
  bool _busy = false;

  void _snapLater(String r) {
    Future.delayed(const Duration(milliseconds: 800), () async {
      if (!mounted || _region != r) return;
      final b = await _ctl.snapshot();
      if (mounted && _region == r && b != null) {
        _shot = b;
        _shotOf = r;
      }
    });
  }

  /// ใช้บริเวณนี้: ยังไม่มีภาพของบริเวณนี้ = ซูมไปแล้วถ่ายก่อน (ราว 1 วินาที) แล้วค่อยลงช่อง
  Future<void> _use(String name) async {
    final r = _region;
    if (r == null || _busy) return;
    HapticFeedback.selectionClick();
    var shot = _shotOf == r ? _shot : null;
    if (shot == null) {
      setState(() => _busy = true);
      _ctl.focus(widget.focusOf(r, _back));
      await Future.delayed(const Duration(milliseconds: 800));
      shot = await _ctl.snapshot();
      if (!mounted) return;
      setState(() => _busy = false);
    }
    // ภาพย่อ = ครอบรอบบริเวณที่ระบายฟ้า (หาจากสีในภาพ) ไม่พึ่งมุมกล้อง
    // (กล้องเล็งที่ข้อต่อ บริเวณจริงอยู่ขอบเฟรม · ผู้ใช้ 2026-12-14 "ภาพย่อยังไม่เห็นบริเวณที่เลือก")
    final crop = shot == null ? null : await _regionCrop(shot);
    if (!mounted) return;
    widget.onPick(name, shot, crop);
  }

  /// กรอบสี่เหลี่ยมจัตุรัสรอบพิกเซลสีฟ้าของบริเวณที่ระบาย (สัดส่วน 0–1 ของภาพ)
  /// ขนาด = ด้านยาวของบริเวณ x 2.4 (ไม่เล็กกว่า 35% ของความกว้างภาพ) · ไม่เจอสี = null (ใช้ทั้งภาพ)
  Future<Rect?> _regionCrop(Uint8List png) async {
    try {
      final img = await decodeImageFromList(png);
      final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (bd == null) return null;
      final w = img.width, h = img.height;
      var minX = w, minY = h, maxX = -1, maxY = -1, n = 0;
      double sx = 0.0, sy = 0.0;
      for (var y = 0; y < h; y += 2) {
        for (var x = 0; x < w; x += 2) {
          final o = (y * w + x) * 4;
          final r = bd.getUint8(o),
              g = bd.getUint8(o + 1),
              b = bd.getUint8(o + 2);
          // สีระบายฟ้าของบริเวณ: น้ำเงินเด่นกว่าแดงชัด (ตัวหุ่น/พื้นเป็นเทาเกือบเท่ากันทุกช่อง)
          if (b > 140 && b - r > 28 && b - g > 8) {
            n++;
            sx += x;
            sy += y;
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
          }
        }
      }
      if (n < 12) return null;
      final cx = sx / n, cy = sy / n;
      final side = math.min(math.min(w, h).toDouble(),
          math.max(math.max(maxX - minX, maxY - minY) * 2.4, w * 0.35));
      final l = (cx - side / 2).clamp(0.0, w - side);
      final t = (cy - side / 2).clamp(0.0, h - side);
      return Rect.fromLTWH(l / w, t / h, side / w, side / h);
    } catch (_) {
      return null;
    }
  }

  /// รีเซ็ตมุมมอง: ซูมออกเห็นทั้งตัว (ด้านเดียวกับบริเวณที่เลือก) · บริเวณยังระบายไว้
  /// ปุ่มขวาในแถบบน (ผู้ใช้ 2026-12-14 "แล้วจะซูมออกยังไง" / "ปุ่ม reset ขวาใน header ก็พอ")
  void _whole() {
    HapticFeedback.selectionClick();
    _turnTo(_back ? 2 : 0);
  }

  void _turnTo(int i) {
    setState(() => _turn = i);
    _ctl.focus({..._peWhole, 'spin': _peTurns[i].$2});
  }

  @override
  void initState() {
    super.initState();
    if (widget.ready) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _push();
        _ctl.instant();
        _region == null ? _ctl.focus(_peWhole) : _focusSel();
      });
    }
  }

  @override
  void didUpdateWidget(covariant _SitePickStudio old) {
    super.didUpdateWidget(old);
    if (widget.ready && !old.ready) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _push();
        _region == null ? _ctl.focus(_peWhole) : _focusSel();
      });
    }
  }

  Widget _seg(String label, bool on, VoidCallback onTap) => _Press(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 36.0,
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? const Color(0xFFE2EAF8) : Colors.transparent,
              borderRadius: BorderRadius.circular(100.0),
            ),
            child: Text(label, style: _t(13.5, color: on ? _blue : _inkTitle)),
          ),
        ),
      );

  Widget _hint(IconData ic, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 14.0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(ic, size: 20.0, color: _blue),
          const SizedBox(width: 12.0),
          Expanded(
              child: Text(text,
                  style: _t(14.0, color: _ink2).copyWith(height: 1.45))),
        ]),
      );

  /// ปุ่มด้านหน้า/ด้านหลัง ลอยมุมซ้ายบนของพื้นที่หุ่น
  Widget _turnSeg() => Container(
        padding: const EdgeInsets.all(4.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(100.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _seg('ด้านหน้า', _turn == 0, () => _turnTo(0)),
          _seg('ด้านหลัง', _turn == 2, () => _turnTo(2)),
        ]),
      );

  /// ปุ่มหลัก "ใช้บริเวณนี้" (ยังไม่แตะ = จาง กดไม่ได้)
  Widget _useBtn(String? name) => _Press(
        radius: 100.0,
        child: GestureDetector(
          onTap: name == null ? null : () => _use(name),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 48.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: name == null ? _panelSoft : _blue,
              borderRadius: BorderRadius.circular(100.0),
            ),
            child: _busy
                ? const SizedBox.square(
                    dimension: 20.0,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.0, color: Colors.white))
                : Text('ใช้บริเวณนี้',
                    style: _t(15.0, color: name == null ? _g5 : Colors.white)),
          ),
        ),
      );

  /// มือถือ: แถบบนแบบหน้าย่อยซ้อน (พื้นเทาอ่อน ปุ่มกลับ + ชื่อ) · หุ่นกลาง · แผงล่าง
  /// ตัวหนังสือมือถือไม่เกิน w500
  Widget _phone(bool shown, String? name) {
    final pad = MediaQuery.paddingOf(context);
    return Material(
      type: MaterialType.transparency,
      child: Column(children: [
        _StudioSlide(
          from: const Offset(0.0, -1.2),
          child: Container(
            height: pad.top + 64.0,
            padding: EdgeInsets.fromLTRB(16.0, pad.top + 10.0, 16.0, 10.0),
            decoration: const BoxDecoration(
              color: _panelSoft,
              border: Border(bottom: BorderSide(color: _line)),
            ),
            child: Row(children: [
              _Press(
                radius: 100.0,
                child: GestureDetector(
                  onTap: widget.onClose,
                  child: Container(
                    width: 44.0,
                    height: 44.0,
                    decoration: BoxDecoration(
                      color: _panel,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: const Color(0xFFDADCE0), width: 0.5),
                    ),
                    child: const Icon(Icons.arrow_back_rounded,
                        size: 22.0, color: _inkTitle),
                  ),
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Text('บริเวณที่ทำหัตถการ',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(17.0, color: _inkTitle)),
              ),
              const SizedBox(width: 12.0),
              Tooltip(
                message: 'รีเซ็ตมุมมอง',
                child: _Press(
                  radius: 100.0,
                  child: GestureDetector(
                    onTap: _whole,
                    child: Container(
                      width: 44.0,
                      height: 44.0,
                      decoration: BoxDecoration(
                        color: _panel,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFFDADCE0), width: 0.5),
                      ),
                      child: const Icon(Icons.restart_alt_rounded,
                          size: 22.0, color: _inkTitle),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
        Expanded(
          child: Stack(children: [
            if (shown) Positioned(left: 16.0, top: 12.0, child: _turnSeg()),
          ]),
        ),
        _StudioSlide(
          from: const Offset(0.0, 1.2),
          child: Container(
            height: _sitePickPanelH + pad.bottom,
            padding: EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 12.0 + pad.bottom),
            decoration: const BoxDecoration(
              color: _panel,
              border: Border(top: BorderSide(color: _line)),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('บริเวณที่เลือก', style: _t(13.0, color: _ink3)),
                  const SizedBox(height: 2.0),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    layoutBuilder: (cur, prev) => Stack(
                        alignment: Alignment.topLeft,
                        children: [...prev, if (cur != null) cur]),
                    child: Text(name ?? 'แตะบนตัวหุ่นตรงบริเวณที่ทำ',
                        key: ValueKey(name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(name == null ? 17.0 : 22.0,
                            color: name == null ? _g5 : _inkTitle)),
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                      'ซ้าย/ขวา ยึดตามร่างกายผู้ป่วย ลากเพื่อหมุน สองนิ้วเพื่อซูม',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(12.5, color: _ink3)),
                  const Spacer(),
                  _useBtn(name),
                ]),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ready) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _push());
    }
    final shown = _StudioT.of(context) > 0.98;
    final name = _region == null ? null : _peName(_region);
    if (widget.phone) return _phone(shown, name);
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          _StudioSlide(
            from: const Offset(0.0, -1.2),
            child: Container(
              height: 64.0,
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              decoration: const BoxDecoration(
                color: _panel,
                border: Border(
                    bottom: BorderSide(color: Color(0xFFDADCE0), width: 0.5)),
              ),
              child: Row(children: [
                IconButton(
                    tooltip: 'ปิด',
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close_rounded,
                        size: 24.0, color: _inkTitle)),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('บริเวณที่ทำหัตถการ',
                            style: _t(18.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                        Text('แตะบนตัวหุ่นตรงบริเวณที่ทำ',
                            style: _t(12.5, color: _ink3)),
                      ]),
                ),
                IconButton(
                    tooltip: 'รีเซ็ตมุมมอง',
                    onPressed: _whole,
                    icon: const Icon(Icons.restart_alt_rounded,
                        size: 24.0, color: _inkTitle)),
                const SizedBox(width: 4.0),
              ]),
            ),
          ),
          Expanded(
            child: Row(children: [
              Expanded(
                child: Stack(children: [
                  if (shown) ...[
                    // ซ้ายบน: สลับด้านหน้า/ด้านหลัง (หลังส่วนบน ก้น ข้อพับเข่า)
                    Positioned(left: 16.0, top: 16.0, child: _turnSeg()),
                  ],
                ]),
              ),
              _StudioSlide(
                from: const Offset(1.0, 0.0),
                child: Container(
                  width: 380.0,
                  padding: EdgeInsets.fromLTRB(24.0, 24.0, 24.0,
                      16.0 + MediaQuery.paddingOf(context).bottom),
                  decoration: const BoxDecoration(
                    color: _panel,
                    border: Border(
                        left: BorderSide(color: Color(0xFFDADCE0), width: 0.5)),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('บริเวณที่เลือก', style: _t(14.0, color: _ink3)),
                        const SizedBox(height: 6.0),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          // ชิดซ้าย (ค่าเริ่มของ AnimatedSwitcher = กลาง)
                          layoutBuilder: (cur, prev) => Stack(
                              alignment: Alignment.topLeft,
                              children: [...prev, if (cur != null) cur]),
                          child: Text(name ?? 'ยังไม่ได้เลือก',
                              key: ValueKey(name),
                              style: _t(26.0,
                                      color: name == null ? _g5 : _inkTitle,
                                      weight: FontWeight.w700)
                                  .copyWith(height: 1.25)),
                        ),
                        const SizedBox(height: 24.0),
                        _hint(Icons.touch_app_outlined,
                            'แตะบนตัวหุ่นตรงบริเวณที่ทำ แตะจุดอื่นเพื่อเปลี่ยน'),
                        _hint(Icons.swap_horiz_rounded,
                            'ซ้าย/ขวา ยึดตามร่างกายผู้ป่วย'),
                        _hint(Icons.threesixty_rounded,
                            'ลากเพื่อหมุนหุ่น ใช้สองนิ้วซูมจุดเล็ก เช่น มือ เท้า'),
                        const Spacer(),
                        _useBtn(name),
                      ]),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
