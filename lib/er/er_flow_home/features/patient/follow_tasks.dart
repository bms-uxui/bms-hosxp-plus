// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

/// Fast track ที่เปิดแล้วต่อ HN: รหัสแฟ้ม (er_fast_track.dart) → เวลาเปิด
/// เปิดจากหน้าคัดกรอง (_triFt) ตอนส่ง · เคสจำลองเดิมเติมให้ตามประเภทผู้ป่วยครั้งแรกที่ดู
final Map<String, Map<String, DateTime>> _ftOpened = {};

/// เคสที่เติมเวลาที่บันทึกจำลองแล้ว · เคสที่เปิดแฟ้มจากหน้าคัดกรองจริง
final Set<String> _ftDoneSeeded = {};
final Set<String> _ftReal = {};

/// ผลที่บันทึกตอนรับคำสั่ง: 'HN|ชื่องาน|รอบ(0-based)' → ช่อง → ค่า (V/S · ยาที่ให้ · ผลหัตถการ)
final Map<String, Map<String, String>> _taskRec = {};

/// เคสที่ลงรายการ "ทำแล้ว" จากใบคำสั่งเป็นงานเสร็จแล้ว (ทำครั้งเดียว)
final Set<String> _orderTaskSeeded = {};

/// state ของส่วนนี้ (ใช้ได้ทั้ง library ผ่าน _ErFlowHomeWidgetState)
mixin _FeaturesPatientFollowTasksState on State<ErFlowHomeWidget> {
  /// งานที่ทำเสร็จแล้ว (ติ๊กในรายการ) · คีย์ 'HN|ชื่องาน' (แยกผู้ป่วย ชื่อเดียวกันไม่ปนกัน)
  /// อ่าน/เขียนผ่าน _isDone / _markDone / _unmarkDone
  final Set<String> _taskDoneRaw = {};

  /// งานที่เพิ่มระหว่างใช้งาน (เช่น ขอวัดสัญญาณชีพซ้ำ) ต่อ HN
  final Map<String, List<_Task>> _taskExtra = {};

  /// เคสที่เปิดดูผลแล็บใหม่ / คำสั่งแพทย์ใหม่แล้ว (HN) · จุดแดงหายเมื่อเปิดดู
  final Set<String> _labSeen = {};
  final Set<String> _orderSeen = {};

  /// เวลาที่ติ๊กว่าทำแล้ว
  final Map<String, DateTime> _taskDoneAt = {};

  /// ชื่อผู้ทำเสร็จ (บันทึกตอนเลื่อน "ทำเสร็จ")
  final Map<String, String> _taskDoneBy = {};

  /// คำสั่งที่ทำหลายรอบ (ชื่อลงท้าย ×N): บันทึกทีละรอบ (ใคร · เมื่อไร)
  final Map<String, List<(String, DateTime)>> _taskRounds = {};
}

extension _FeaturesPatientFollowTasksPart on _ErFlowHomeWidgetState {
  /// งานนี้ของผู้ป่วย [hn] ทำแล้วไหม (ไม่ระบุ = เคสที่เปิดอยู่)
  bool _isDone(String title, [String? hn]) =>
      _taskDoneRaw.contains('${hn ?? _caseP().hn}|$title');

  bool _markDone(String title, [String? hn]) =>
      _taskDoneRaw.add('${hn ?? _caseP().hn}|$title');

  bool _unmarkDone(String title, [String? hn]) =>
      _taskDoneRaw.remove('${hn ?? _caseP().hn}|$title');

  /// งานทั้งหมดของเคสที่เปิดอยู่ = งานเดิม + งานที่ขอเพิ่ม
  List<_Task> get _allTasks {
    final hn = _caseP().hn;
    _seedRounds(hn);
    return [
      ..._fastTasks(hn),
      // งานจากคำสั่งแพทย์ = รายการใน standing order ที่บันทึกแล้ว (แหล่งเดียวกับแท็บคำสั่งแพทย์)
      ..._orderTasks(hn),
      for (final r in _repeatOf(hn)) r.task,
      if (_obsOf(hn) case final o?) o.task,
      ...?_taskExtra[hn],
    ];
  }

  /// ชื่อรายการทั้งหมดในใบคำสั่งแพทย์ของเคส (ชุดละครั้งล่าสุด รวมคำสั่งทำเป็นรอบ/Observe ที่ผูกกับรอบ
  /// ไม่รวมรายการที่ยกเลิก) = แหล่งเดียวกับแท็บคำสั่งแพทย์
  Set<String> _soOrderNames(String hn) {
    final rounds = _soRoundsOf(hn);
    final sets = <String>{};
    return {
      for (final r in rounds)
        if (sets.add(r.set))
          for (final o in _soSetItems(hn, r, rounds)) o.$1,
    };
  }

  /// หมวดของรายการในใบคำสั่งแพทย์ของเคส (ชื่อรายการ → Medication/Lab/X-ray/Procedure/Other)
  /// = หมวดเดียวกับแท็บคำสั่งแพทย์ (_soRoundCatOf) · ใช้เลือกภาพชนิดงานในตารางงาน/การ์ดงาน
  Map<String, String> _soCatMap(String hn) {
    final rounds = _soRoundsOf(hn);
    final sets = <String>{};
    final out = <String, String>{};
    for (final r in rounds) {
      if (!sets.add(r.set)) continue;
      for (final o in _soSetItems(hn, r, rounds)) {
        out[o.$1] ??= _soRoundCatOf(r, o.$1);
      }
    }
    return out;
  }

  /// ภาพของหมวดในใบคำสั่งแพทย์ (ชุดเดียวกับหัวกลุ่มในแฟ้มคำสั่ง _soCatGroups)
  String? _soCatArt(String? cat) => switch (cat) {
        null => null,
        'Medication' => 'assets/images/er_os_med.png',
        'Lab' => 'assets/images/er_os_lab.png',
        'X-ray' => 'assets/images/er_os_xray.png',
        'Procedure' => 'assets/images/er_os_proc_cap.png',
        _ => 'assets/images/er_os_other.png',
      };

  /// คำสั่งทำเป็นรอบของเคส (ข้อมูลจำลอง _repeatOrders) เฉพาะที่อยู่ในใบคำสั่งแพทย์ของเคสนั้นจริง
  /// เคสยังไม่พบแพทย์ (ไม่มีใบคำสั่ง) / แพทย์ยกเลิกรายการ = ไม่มีงานนี้ (ตารางงาน รอบดูแล การ์ดงาน)
  List<_RepeatOrder> _repeatOf(String hn) {
    final all = _repeatOrders[hn] ?? const <_RepeatOrder>[];
    if (all.isEmpty) return all;
    final names = _soOrderNames(hn);
    return [
      for (final r in all)
        if (names.contains(r.task.title)) r
    ];
  }

  /// คำสั่ง Observe ของเคส เฉพาะที่อยู่ในใบคำสั่งแพทย์ (กฎเดียวกับ _repeatOf)
  _ObsOrder? _obsOf(String hn) => switch (_obsOrders[hn]) {
        final o? when _soOrderNames(hn).contains(o.title) => o,
        _ => null,
      };

  /// งานของเคสใดก็ได้ (การ์ดผู้ป่วยบนฉากเตียง ไม่ใช่เคสที่เปิดอยู่)
  List<_Task> _tasksOfHn(String hn) {
    _seedRounds(hn);
    return [
      ..._fastTasks(hn),
      // งานจากคำสั่งแพทย์ = รายการใน standing order ที่บันทึกแล้ว (แหล่งเดียวกับแท็บคำสั่งแพทย์)
      ..._orderTasks(hn),
      for (final r in _repeatOf(hn)) r.task,
      if (_obsOf(hn) case final o?) o.task,
      ...?_taskExtra[hn],
    ];
  }

  /// รายการใน standing order ที่บันทึกแล้วเป็นงานติดตาม (การ์ดคำสั่งในภาพรวม · ขั้นรับคำสั่งพยาบาล)
  /// ชื่อซ้ำหลายรอบ = ใช้รอบล่าสุด · ทำแล้วในใบ = ลงเป็นทำแล้ว (ผู้ทำ/เวลาจากใบ) ครั้งเดียวต่อเคส
  /// สถานะใช้ร่วมกับแท็บคำสั่งแพทย์: ติ๊กทำเสร็จที่นี่ = ใบขึ้น "ทำแล้ว" · รับคำสั่งในใบ = ที่นี่ขึ้น "รับแล้ว"
  List<_Task> _orderTasks(String hn) {
    final now = DateTime.now();
    final seen = <String>{};
    final out = <_Task>[];
    final seed = _orderTaskSeeded.add(hn);
    for (final r in _soRoundsOf(hn)) {
      final hm = r.time.split(':');
      final at = DateTime(
          now.year, now.month, now.day, int.parse(hm[0]), int.parse(hm[1]));
      for (final (name, detail, st, _) in r.items) {
        if (!seen.add(name)) continue;
        if (seed && st == 'ทำแล้ว' && !_isDone(name, hn)) {
          _markDone(name, hn);
          if (_soDoneBy['${r.time}|$name'] case final d?) {
            final dm = d.$2.split(':');
            _taskDoneBy[name] = d.$1;
            _taskDoneAt[name] = DateTime(now.year, now.month, now.day,
                int.parse(dm[0]), int.parse(dm[1]));
          } else {
            _taskDoneAt[name] = at;
          }
        }
        final got = _soGot(hn, r, name);
        final n = name.toLowerCase();
        out.add(_Task(
          name,
          st == 'รอรับ'
              ? (got == null ? 'พยาบาลรอรับ' : 'รับแล้ว ${got.$1}')
              : (detail.isEmpty ? st : detail),
          RegExp(r'cbc|culture|ua\b|lab|dtx|electrolyte|bun|upt|hemo')
                  .hasMatch(n)
              ? Icons.science_rounded
              : RegExp(r'cxr|x-ray|ekg|ecg|ct\b').hasMatch(n)
                  ? Icons.monitor_heart_rounded
                  : RegExp(r'mg|ml|iv|nss|drip|antibiotic|cef|tramol|levophed')
                          .hasMatch(n)
                      ? Icons.medication_rounded
                      : Icons.assignment_rounded,
          _blue,
          r.time,
          now.difference(at).inMinutes.clamp(0, 24 * 60),
          by: r.by,
        ));
      }
    }
    return out;
  }

  /// Fast track ที่เปิดแล้วของเคส (รหัสแฟ้ม → เวลาเปิด)
  /// เคสจำลองที่ไม่ได้ผ่านหน้าคัดกรองใหม่: เติมตามประเภทผู้ป่วย + อาการสำคัญ
  /// เวลาเปิด = ตอนเข้าขั้นปัจจุบัน (ประมาณจากเวลาที่อยู่ในขั้น)
  Map<String, DateTime> _ftOf(String hn) {
    final m = _ftSeed(hn);
    _ftKeepRecent(hn, m);
    _ftSeedDone(hn, m);
    return m;
  }

  /// ข้อมูลจำลอง: จุดเวลาที่ถึงเป้าแล้วบางส่วนบันทึกทันเป้าไว้ (ไม่แดงทุกเคส)
  /// เลือกตาม HN ให้คงที่: บางเคสทันทุกจุด บางเคสทันครึ่งหนึ่ง บางเคสยังไม่บันทึก
  /// ทำครั้งเดียวต่อเคส · เคสที่เปิดแฟ้มจากหน้าคัดกรองจริง (ไม่ใช่ mock) ไม่เติม
  void _ftSeedDone(String hn, Map<String, DateTime> opened) {
    if (!_ftDoneSeeded.add(hn) || _ftReal.contains(hn) || opened.isEmpty)
      return;
    final mode = hn.codeUnits.fold<int>(0, (a, c) => a + c) % 3;
    if (mode == 2) return;
    final now = DateTime.now();
    var k = 0;
    for (final t in _fastTasks(hn)) {
      final g = RegExp(r'≤ (\d+) นาที').firstMatch(t.detail);
      if (g == null) continue;
      final limit = int.parse(g.group(1)!);
      final since = opened.values.reduce((a, b) => a.isBefore(b) ? a : b);
      if (now.difference(since).inMinutes < limit) continue;
      k++;
      if (mode == 1 && k.isEven) continue;
      _markDone(t.title);
      _taskDoneAt[t.title] =
          since.add(Duration(minutes: (limit * 0.7).round()));
      _taskDoneBy[t.title] = 'พย. วราภรณ์ สุขใจ';
    }
  }

  /// เวลาของเคสจำลองอยู่ในกรอบ 8 ชม. ล่าสุดเสมอ: แอปเปิดค้างข้ามวัน = เลื่อนเวลาเปิดแฟ้ม
  /// และเวลาที่บันทึกของแฟ้มไปพร้อมกัน (ช่วงห่างระหว่างจุดเท่าเดิม) ให้เปิดแฟ้มตรงกับเวลามาถึง
  void _ftKeepRecent(String hn, Map<String, DateTime> m) {
    if (m.isEmpty) return;
    final now = DateTime.now();
    final oldest = m.values.reduce((a, b) => a.isBefore(b) ? a : b);
    if (now.difference(oldest) <= const Duration(hours: 8)) return;
    final p = _patients.where((e) => e.hn == hn).firstOrNull;
    final wait = (p?.waitMin ?? 0).clamp(0, 8 * 60);
    final delta = now.subtract(Duration(minutes: wait)).difference(oldest);
    m.updateAll((_, v) => v.add(delta));
    // หลังเลื่อน m แล้ว _fastTasks → _ftOf ไม่เลื่อนซ้ำ (อยู่ในกรอบแล้ว)
    for (final t in _fastTasks(hn)) {
      if (_taskDoneAt[t.title] case final d?) {
        _taskDoneAt[t.title] = d.add(delta);
      }
    }
  }

  Map<String, DateTime> _ftSeed(String hn) => _ftOpened.putIfAbsent(hn, () {
        final p = _patients.where((e) => e.hn == hn).firstOrNull;
        final at = DateTime.now().subtract(Duration(minutes: p?.waitMin ?? 0));
        // เปิดตามประเภทผู้ป่วยจากคัดกรองเท่านั้น (คำในอาการสำคัญแค่ "แนะนำ"
        // เช่น เจ็บหน้าอกจากปอดอักเสบไม่ใช่ STEMI) · ยกเว้น Head injury ที่ไม่มีประเภท
        final type = erFastTracksFor(type: p?.type?.label);
        final cc = erFastTracksFor(cc: erCaseOf(hn).cc);
        return {
          for (final t in type) t.id: at,
          for (final t in cc)
            if (t.id == 'head') t.id: at,
        };
      });

  /// รายการเวลาสำคัญของ fast track ที่เปิดแล้ว (master data er_fast_track.dart)
  /// บรรทัดรอง = แฟ้ม + KPI ที่ปลายทางคือรายการนี้ · ไม่ได้เปิดแฟ้มใด = ว่าง
  List<_Task> _fastTasks(String hn) {
    final tracks = [
      for (final id in _ftOf(hn).keys)
        if (erFastTrackById(id) case final t?) t
    ];
    // ชื่อซ้ำข้ามแฟ้ม (เช่น ส่งต่อออก) ต่อท้ายชื่อแฟ้มให้ไม่ชนกัน
    final seen = <String, int>{};
    for (final t in tracks) {
      for (final i in t.items) {
        seen[i.label] = (seen[i.label] ?? 0) + 1;
      }
    }
    return [
      for (final t in tracks)
        for (final i in t.items)
          if (!i.auto)
            () {
              final k = t.kpiTo(i.id);
              final goal = k == null ? '' : '  ${k.label} ≤ ${k.maxMin} นาที';
              final when = i.when == null ? '' : '  (ถ้า${i.when})';
              return _Task(
                  (seen[i.label] ?? 0) > 1 ? '${i.label} (${t.name})' : i.label,
                  '${t.name}$goal$when',
                  Icons.timer_rounded,
                  _blue,
                  '',
                  0,
                  by: '');
            }(),
    ];
  }

  /// ผู้ทำคำสั่ง = พยาบาล: login เป็นพยาบาล = คนนั้น · แพทย์ (ดูแทน) = พยาบาลประจำเวร
  String get _taskDoer => ErSession.instance.isNurse
      ? (ErSession.instance.user?.name ?? 'พยาบาล')
      : 'พย. วราภรณ์ สุขใจ';

  /// คีย์บันทึกรอบ: แยกตามเคส (ชื่อคำสั่งซ้ำกันได้ข้ามเคส)
  String _roundKey(_Task t) => '${_caseP().hn}|${t.title}';

  /// ใส่รอบที่ทำไปแล้วของข้อมูลจำลอง (ครั้งแรกที่เปิดเคส) ให้ timeline มีประวัติ
  void _seedRounds(String hn) {
    for (final r in _repeatOf(hn)) {
      final key = '$hn|${r.task.title}';
      if (_taskRounds.containsKey(key)) continue;
      final now = DateTime.now();
      _taskRounds[key] = [
        for (final (who, hhmm) in r.done)
          (
            who,
            DateTime(now.year, now.month, now.day,
                int.parse(hhmm.split(':')[0]), int.parse(hhmm.split(':')[1]))
          ),
      ];
    }
  }

  /// คำขอวัดสัญญาณชีพซ้ำที่ยังไม่ได้ทำของเคสนี้ (null = ไม่มี)
  _Task? get _vsRecheck => _taskExtra[_caseP().hn]
      ?.where((t) => t.title.startsWith('วัดสัญญาณชีพซ้ำ') && !_isDone(t.title))
      .firstOrNull;

  /// แพทย์ขอวัดสัญญาณชีพซ้ำ: เพิ่มเป็นงานด่วนของพยาบาล (ขึ้นบนสุดของงานที่ต้องติดตาม)
  void _requestVsRecheck() {
    final now = DateTime.now();
    final hm =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final me = ErSession.instance.user?.name ?? 'แพทย์';
    setState(() {
      _taskExtra.putIfAbsent(_caseP().hn, () => []).add(_Task(
          'วัดสัญญาณชีพซ้ำ ($hm)',
          'แพทย์ขอวัดซ้ำ',
          Icons.monitor_heart_rounded,
          _blue,
          hm,
          0,
          urgent: true,
          by: me));
    });
    ErFeedback.confirm();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('ส่งคำขอวัดสัญญาณชีพซ้ำให้พยาบาลแล้ว',
            style: _t(12.0, color: Colors.white))));
  }

  /// ผลแล็บใหม่ที่ยังไม่เปิดดูของเคส (ว่าง = ไม่มีจุดแดง)
  Set<String> _labNewOf(String hn) =>
      _labSeen.contains(hn) ? const {} : erLabNew(erCaseOf(hn));

  /// มีคำสั่งแพทย์ใหม่ที่ยังไม่เปิดดู
  bool _orderNewOf(String hn) =>
      !_orderSeen.contains(hn) && erOrderNew(erCaseOf(hn)) > 0;

  /// เปิดแท็บแล้ว = เห็นของใหม่แล้ว (3 คำสั่งแพทย์ · 6 แล็บ)
  void _markSeen(String hn, int tab) {
    if (tab == 6) _labSeen.add(hn);
    if (tab == 3) _orderSeen.add(hn);
  }

  /// จุดแดงบอกว่ามีของใหม่ ขอบขาวให้แยกจากพื้น
  Widget _newDot([double size = 9.0]) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: _red,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(color: _red.withValues(alpha: 0.4), blurRadius: 4.0),
            ],
          ),
        ),
      );

  /// เรียงงานอัตโนมัติ: ยังไม่ทำก่อน → ด่วนก่อน → สั่งก่อนขึ้นก่อน
  /// ทำแล้วลงล่างสุด (ทำล่าสุดอยู่บน)
  /// inPlace: ติ๊กแล้วอยู่ที่เดิม (ไม่ย้ายลงล่าง) ใช้กับการ์ด to-do ในภาพรวม
  List<_Task> _sortTasks(Iterable<_Task> list, {bool inPlace = false}) {
    final l = list.toList();
    int key(_Task t) => !inPlace && _isDone(t.title) ? 1 : 0;
    l.sort((a, b) {
      final d = key(a).compareTo(key(b));
      if (d != 0) return d;
      if (key(a) == 1) {
        final ta = _taskDoneAt[a.title], tb = _taskDoneAt[b.title];
        if (ta != null && tb != null) return tb.compareTo(ta);
      }
      if (a.urgent != b.urgent) return a.urgent ? -1 : 1;
      return a.time.compareTo(b.time);
    });
    return l;
  }

  /// widget งานที่ต้องติดตาม (หน้าภาพรวม): งานทุกแถวพร้อมปุ่มเตือน + นับถอยหลัง
  Widget _followWidget() {
    final tasks = _sortTasks(_allTasks);
    return _detailBlock('งานที่ต้องติดตาม', [
      for (var i = 0; i < tasks.length; i++)
        _todoRow(tasks[i], last: i == tasks.length - 1),
    ]);
  }

  /// สลับสถานะงาน ทำแล้ว ↔ ยังไม่ทำ
  void _taskToggle(_Task t) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_unmarkDone(t.title)) {
        _taskDoneAt.remove(t.title);
        _taskDoneBy.remove(t.title);
      } else {
        _markDone(t.title);
        _taskDoneAt[t.title] = DateTime.now();
        _taskDoneBy[t.title] = _taskDoer;
        _statReassess(t);
      }
    });
  }

  /// ให้ยา STAT กลุ่มแก้ปวดแล้ว → งานประเมินความปวดซ้ำ 30 นาทีหลังให้ (knowledge.md ข้อ 59)
  void _statReassess(_Task t) {
    if (!t.title.startsWith('ให้ยา STAT ')) return;
    final drug = t.title.substring('ให้ยา STAT '.length);
    const pain = [
      'paracetamol',
      'tramol',
      'tramadol',
      'morphine',
      'fentanyl',
      'pethidine',
      'ketorolac',
      'diclofenac',
      'ibuprofen',
      'parecoxib'
    ];
    if (!pain.any(drug.toLowerCase().contains)) return;
    final at = DateTime.now().add(const Duration(minutes: 30));
    final hm =
        '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
    _taskExtra.putIfAbsent(_caseP().hn, () => []).add(_Task(
        'ประเมินความปวดซ้ำหลังให้ $drug',
        'ครบ 30 นาทีเวลา $hm น.',
        Icons.timer_rounded,
        _blue,
        hm,
        30,
        urgent: true,
        by: t.by));
  }

  /// แถวงานแบบ to-do: ไอคอนงาน · ชื่องาน + เวลา · เตือน · ปุ่มสถานะ (ยังไม่ทำ / ทำแล้ว)
  /// ยังไม่ทำ = ปุ่มขอบ "ทำเสร็จ" ให้กด · ทำแล้ว = แถวจาง ขีดฆ่า + ป้ายทึบ "เสร็จแล้ว"
  Widget _todoRow(_Task t, {bool last = false, double pad = 9.0}) {
    final done = _isDone(t.title);
    final at = _taskDoneAt[t.title];
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: EdgeInsets.only(bottom: last ? 0.0 : 4.0),
      padding: EdgeInsets.fromLTRB(10.0, pad, 6.0, pad),
      decoration: BoxDecoration(
        color: done ? const Color(0xFFE9ECF2) : Colors.white,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(
            color: done ? Colors.transparent : (t.urgent ? _red : _line)),
      ),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _t(11.5,
                          color: done ? _ink3 : (t.urgent ? _red : _inkTitle),
                          weight: FontWeight.w600,
                          height: 1.25)
                      .copyWith(
                          decoration:
                              done ? TextDecoration.lineThrough : null)),
              Text(
                  done
                      ? 'เสร็จเมื่อ${at == null ? '' : ' ${_clock('${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}')}'}'
                      // งานวัดซ้ำตามรอบ: เวลาในงาน = เวลาที่ต้องวัด ไม่ใช่เวลาสั่ง
                      : t.detail.startsWith('รอบที่')
                          ? 'วัดเวลา ${_clock(t.time)} · ${t.detail} · โดย ${t.by}'
                          : 'สั่งเมื่อ ${_clock(t.time)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(9.5, color: _ink3)),
            ],
          ),
        ),
        if (!done) ...[
          const SizedBox(width: 4.0),
          _remBell(t.title),
          if (t.doctor)
            IconButton(
              tooltip: 'เปิดตรวจซ้ำ',
              visualDensity: VisualDensity.compact,
              onPressed: () => setState(() => _detailTab = 2),
              icon: const Icon(Icons.medical_services_outlined,
                  size: 16.0, color: _ink2),
            ),
        ],
        const SizedBox(width: 6.0),
        // ปุ่มสถานะ: กดสลับได้ทั้งสองทาง
        _Press(
          child: GestureDetector(
            onTap: () => _taskToggle(t),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 28.0,
              padding: const EdgeInsets.symmetric(horizontal: 9.0),
              decoration: BoxDecoration(
                // เสร็จแล้ว = เขียว success (สีเดียวกับการ์ดตอนทำครบ)
                gradient: done ? _glossGrad(_green) : _glossWhite,
                borderRadius: BorderRadius.circular(100.0),
                border: done ? null : Border.all(color: _blue, width: 1.2),
              ),
              foregroundDecoration: _InnerGloss(100.0, dark: done),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(done ? Icons.check_circle_rounded : Icons.check_rounded,
                    size: 14.0, color: done ? Colors.white : _blue),
                const SizedBox(width: 4.0),
                // ยังไม่ทำ = ปุ่มคำกริยา "ทำเสร็จ" · ทำแล้ว = สถานะ "เสร็จแล้ว" (แตะเพื่อยกเลิก)
                Text(done ? 'เสร็จแล้ว' : 'ทำเสร็จ',
                    style: _t(10.5,
                        color: done ? Colors.white : _blue,
                        weight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  /// การ์ดรายการงานแบบ to-do (ทุกงานอยู่ในการ์ดเดียว คั่นด้วยเส้น)
  Widget _todoCard(List<_Task> tasks) => Container(
        margin: const EdgeInsets.only(bottom: 10.0),
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 2.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: _line, width: 0.5),
        ),
        child: Column(children: [
          for (var i = 0; i < tasks.length; i++)
            _todoRow(tasks[i], last: i == tasks.length - 1),
        ]),
      );
}

/// คำสั่งแพทย์แบบทำซ้ำหลายรอบ (ข้อมูลจำลอง) + รอบที่ทำไปแล้ว (ผู้ทำ, เวลา)
class _RepeatOrder {
  const _RepeatOrder(this.task, [this.done = const [], this.cat = 'Other']);

  final _Task task;
  final List<(String, String)> done;

  /// หมวดในใบคำสั่งแพทย์ (Medication · Lab · X-ray · Procedure · Other) = ภาพชนิดงานทุกที่
  final String cat;
}

/// คำสั่งแพทย์ให้สังเกตอาการ (Observe): นานกี่ชั่วโมง ประเมินทุกกี่นาที เฝ้าระวังอะไร
/// ฟอร์ม Observe ของพยาบาลใช้ความถี่นี้คำนวณ "รอบถัดไป" และใช้ผู้สั่งเป็นชิปแนะนำ
class _ObsOrder {
  const _ObsOrder(
      this.hours, this.everyMin, this.acts, this.by, this.time, this.forms);

  final int hours;
  final int everyMin;

  /// สิ่งที่แพทย์สั่งให้ประเมินแต่ละรอบ (เป็นรายการให้ติ๊กในหน้าบันทึกรอบ)
  final List<String> acts;
  String get watch => acts.join(' ');

  /// ฟอร์มบันทึกแต่ละรอบ = ชุดฟอร์มสำเร็จรูปของ Form Builder (ชื่อใน _soFormPresets)
  /// แก้ฟอร์มได้ที่ Form Builder ของคำสั่งนี้ (_soForms[title] ทับชุดนี้)
  final List<String> forms;
  final String by;

  /// เวลาที่สั่ง
  final String time;

  String get every =>
      everyMin % 60 == 0 ? 'ทุก ${everyMin ~/ 60} ชม.' : 'ทุก $everyMin นาที';
  String get title => 'Observe อาการ $hours ชม.';
  String get detail => 'ประเมิน$every $watch';

  // ชื่อไม่มี "ทุก N" ในหัวงาน: ไม่ให้นับเป็นงานซ้ำรอบของคำสั่งยา/หัตถการ
  _Task get task =>
      _Task(title, detail, Icons.visibility_rounded, _blue, time, 0, by: by);
}

const Map<String, _ObsOrder> _obsOrders = {
  // Trauma ศีรษะ: เฝ้าระวังระดับความรู้สึกตัวถี่ช่วงแรก
  '670123469': _ObsOrder(8, 60, ['ประเมิน GCS', 'ดูรูม่านตา', 'วัดสัญญาณชีพ'],
      'พญ. ศิริพร ก.', '10:30', ['Neuro sign', 'สัญญาณชีพ']),
  // หอบหืดหลังพ่นยา: ดูการหายใจและ SpO2
  '670123472': _ObsOrder(8, 60, ['ประเมินการหายใจ', 'วัด SpO2', 'ฟังเสียงวี้ด'],
      'นพ. ธีรภัทร อ.', '10:20', ['สัญญาณชีพ', 'Pain score']),
};

const _nw = 'พย. วราภรณ์ ส.';
const _nt = 'พย. ณัฐพร ล.';

const Map<String, List<_RepeatOrder>> _repeatOrders = {
  // Trauma: ติดตามสมองและความดันถี่ ๆ ช่วงแรก
  '670123469': [
    _RepeatOrder(
        _Task('ประเมิน Neuro sign ทุก 15 นาที ×4', 'GCS + pupil',
            Icons.psychology_rounded, _blue, '10:15', 0,
            urgent: true),
        [(_nw, '10:30'), (_nw, '10:45')]),
    _RepeatOrder(
        _Task('วัด BP ทุก 15 นาที ×4', 'เป้าหมาย SBP > 90',
            Icons.monitor_heart_rounded, _blue, '10:20', 0,
            urgent: true, by: 'นพ. ธีรภัทร อ.'),
        [(_nt, '10:35')]),
  ],
  // STEMI: EKG ซ้ำ + Troponin ตามรอบ
  '670123461': [
    _RepeatOrder(
        _Task('ตรวจ EKG 12 leads ทุก 15 นาที ×3', 'ดู ST change',
            Icons.monitor_heart_rounded, _blue, '10:10', 0,
            urgent: true),
        [(_nw, '10:25')],
        'Procedure'),
    // ยาแก้ปวดเจ็บหน้าอกซ้ำตามรอบ (ตัวอย่างงานการให้ยาในรอบ "ถึงเวลาดูแล")
    _RepeatOrder(
        _Task('Morphine 2 mg IV ทุก 10 นาที ×3', 'ถ้ายังเจ็บหน้าอก pain > 3',
            Icons.medication_rounded, _redHue, '10:40', 0,
            urgent: true, by: 'นพ. ธีรภัทร อ.'),
        [(_nw, '10:20'), (_nt, '10:30')],
        'Medication'),
    _RepeatOrder(
        _Task('เจาะ Troponin I ห่าง 3 ชม. ×2', 'รอบแรกส่งแล้ว',
            Icons.science_rounded, _blue, '10:12', 0),
        [(_nt, '10:14')],
        'Lab'),
  ],
  // Stroke: NIHSS ซ้ำหลังให้ยา
  '670123462': [
    _RepeatOrder(
        _Task('ประเมิน NIHSS ทุก 30 นาที ×3', 'หลังให้ rt-PA',
            Icons.psychology_rounded, _blue, '09:50', 0,
            urgent: true),
        [(_nw, '10:20')]),
  ],
  // Sepsis: Lactate ซ้ำ + ปัสสาวะรายชั่วโมง
  '670123463': [
    _RepeatOrder(
        _Task('เจาะ Lactate ซ้ำ ×2', 'หลังให้สารน้ำ 30 mL/kg',
            Icons.science_rounded, _redHue, '09:40', 0,
            urgent: true),
        const [],
        'Lab'),
    _RepeatOrder(
        _Task('บันทึกปัสสาวะทุก 1 ชม. ×4', 'เป้าหมาย > 0.5 mL/kg/hr',
            Icons.water_drop_rounded, _blue, '09:45', 0),
        [(_nt, '10:00')]),
  ],
  '670123470': [
    _RepeatOrder(
        _Task('วัดสัญญาณชีพทุก 15 นาที ×4', 'ติดตามหลังให้ยาปฏิชีวนะ',
            Icons.monitor_heart_rounded, _blue, '10:00', 0),
        [(_nw, '10:15'), (_nt, '10:30'), (_nw, '10:45')]),
  ],
  '670123471': [
    _RepeatOrder(
        _Task('เจาะ DTX ก่อนอาหาร ×3', 'เบาหวานคุมไม่ได้',
            Icons.bloodtype_rounded, _blue, '08:30', 0),
        [(_nt, '08:40')],
        'Procedure'),
  ],
  // น้ำตาลสูงมาก: DTX ทุกชั่วโมงระหว่างให้ insulin
  '670123476': [
    _RepeatOrder(
        _Task('เจาะ DTX ทุก 1 ชม. ×4', 'ระหว่างให้ insulin drip',
            Icons.bloodtype_rounded, _redHue, '09:30', 0,
            urgent: true),
        [(_nw, '09:35'), (_nw, '10:35')],
        'Procedure'),
  ],
  // ความดันสูง: วัดซ้ำหลังให้ยาลดความดัน
  '670123477': [
    _RepeatOrder(
        _Task('วัด BP ซ้ำทุก 30 นาที ×3', 'หลังให้ยาลดความดัน',
            Icons.monitor_heart_rounded, _blue, '09:50', 0),
        [(_nt, '10:20')]),
    _RepeatOrder(
        _Task('Nicardipine 1 mg IV ทุก 15 นาที ×4', 'จน SBP < 180',
            Icons.medication_rounded, _blue, '10:15', 0),
        [(_nt, '10:00')],
        'Medication'),
  ],
};
