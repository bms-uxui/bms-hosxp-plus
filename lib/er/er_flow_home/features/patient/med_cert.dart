// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

// แท็บ "ใบรับรองแพทย์" ในหน้าผู้ป่วย: ประวัติการออกใบรับรอง + ออกใบรับรองใหม่
// ฟอร์ม 3 ส่วน (ประเภทเอกสาร · การตรวจและระยะพัก · วินิจฉัยและคำแนะนำ) คู่กับตัวอย่างเอกสาร
// ที่อัปเดตขณะกรอก · ทุกช่องข้อความพูดได้ (ไมค์ในช่อง) · ชิปเติมเร็วจากเวชระเบียนของเคส

/// ลำดับของแท็บใน _detailTabs
const int _mcTab = 12;

/// รูปแบบใบรับรองแพทย์
const List<String> _mcTypes = [
  'ใบรับรองแพทย์ลาป่วย',
  'ใบรับรองแพทย์ลาป่วย IPD',
  'ใบรับรองแพทย์ทั่วไป (สมัครงาน / ศึกษาต่อ)',
  'ใบรับรองแพทย์ 5 โรค',
  'ใบรับรองการเจ็บป่วย (ประกัน)',
];

/// ข้อแนะนำที่ใช้บ่อย (แตะเพื่อต่อท้าย)
const List<String> _mcAdviceChips = [
  'ควรพักรักษาตัว',
  'รับประทานยาตามแพทย์สั่ง',
  'มาตรวจตามนัด',
  'งดทำงานหนัก',
  'หากอาการไม่ดีขึ้นให้มาพบแพทย์',
];

/// ใบรับรองแพทย์ที่ออกแล้ว (หรือกำลังร่าง ใช้แสดงตัวอย่าง)
class _MedCert {
  const _MedCert({
    required this.no,
    required this.type,
    required this.doctor,
    required this.issued,
    required this.thaiName,
    required this.symptoms,
    required this.from,
    required this.to,
    required this.dx,
    required this.dxCode,
    required this.advice,
    required this.note,
    required this.draft,
    this.issuedBy = '',
  });

  /// แพทย์ที่ login ตอนออกใบรับรอง (มีสิทธิ์แก้ไขใบนี้คนเดียว)
  final String issuedBy;

  final String no;
  final String type;
  final String doctor;
  final DateTime issued;

  /// true = แสดงชื่อโรคภาษาไทย/ข้อความ แทนรหัส ICD-10
  final bool thaiName;
  final String symptoms;
  final DateTime from;
  final DateTime to;
  final String dx;
  final String? dxCode;
  final String advice;
  final String note;
  final bool draft;

  /// จำนวนวันพัก (รวมวันเริ่มและวันสิ้นสุด)
  int get days => _dayOnly(to).difference(_dayOnly(from)).inDays + 1;

  /// การวินิจฉัยตามที่จะพิมพ์ลงเอกสาร
  String get dxShown =>
      thaiName || dxCode == null || dx.isEmpty ? dx : 'ICD-10 $dxCode $dx';
}

/// ฟอร์มใบรับรองที่กำลังกรอก
class _McDraft {
  _McDraft(this.hn, {required this.doctor}) {
    final t = _dayOnly(DateTime.now());
    issued = t;
    from = t;
    to = t.add(const Duration(days: 1));
  }

  final String hn;

  /// ใบเดิมที่กำลังแก้ไข (null = ออกใบใหม่)
  _MedCert? editing;
  String type = _mcTypes.first;
  String? doctor;
  late DateTime issued;
  late DateTime from;
  late DateTime to;
  bool thaiName = true;
  bool certify = false;

  /// หน้าที่เปิดอยู่ในฟอร์ม (0–2 หัวข้อ · 3 = สรุป)
  int page = 0;
  String? dxCode;
  final TextEditingController symptoms = TextEditingController();
  final TextEditingController dx = TextEditingController();
  final TextEditingController advice = TextEditingController();
  final TextEditingController note = TextEditingController();

  /// ช่องที่ยังขาดก่อนออกใบรับรองได้
  List<String> get missing => [
        if (doctor == null) 'แพทย์ผู้ตรวจ',
        if (symptoms.text.trim().isEmpty) 'อาการที่ตรวจพบ',
        if (dx.text.trim().isEmpty) 'การวินิจฉัย',
        if (to.isBefore(from)) 'ช่วงวันพัก',
        if (!certify) 'ยืนยันการรับรอง',
      ];

  _MedCert toCert(String no) => _MedCert(
        no: no,
        type: type,
        doctor: doctor ?? '',
        issued: issued,
        thaiName: thaiName,
        symptoms: _mcNoEmoji(symptoms.text),
        from: from,
        to: to,
        dx: _mcNoEmoji(dx.text),
        dxCode: dxCode,
        advice: _mcNoEmoji(advice.text),
        note: _mcNoEmoji(note.text),
        draft: true,
      );
}

/// ปิดโหมดตัวอย่างกระดาษในแผงซ้าย (กลับไปรายการ) · เปิดเมนูใบรับรองใหม่ = แสดงอีก
bool _mcLiveOff = false;

/// key ของแต่ละส่วนบนกระดาษแผงซ้าย (กล้องซูมหาส่วนที่กำลังกรอก)
final Map<String, GlobalKey> _mcMarkKeys = {
  for (final k in [
    'type',
    'intro',
    'sym',
    'rest',
    'dx',
    'advice',
    'note',
    'sign'
  ])
    k: GlobalKey(),
};

/// ผู้วินิจฉัย + เวลา และประเภทของแต่ละการวินิจฉัย (จากขั้นวินิจฉัย) ไว้แสดงแถวการวินิจฉัย
final Map<String, (String, String)> _mcDxMeta = {};

/// ตัดอีโมจิออก (ใบรับรองแพทย์เป็นเอกสารทางการ) · ช่องว่างซ้อนรวมเป็นช่องเดียว
final RegExp _mcEmojiRe = RegExp(
    r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}'
    r'\u{FE00}-\u{FE0F}\u{200D}\u{20E3}\u{E0020}-\u{E007F}]',
    unicode: true);
String _mcNoEmoji(String s) =>
    s.replaceAll(_mcEmojiRe, '').replaceAll(RegExp(r'[ \t]{2,}'), ' ').trim();

/// ลายเซ็นของผู้ใช้ (ชื่อ → ลายเซ็น) ในหน่วยความจำ (ข้อมูลจำลอง)
final Map<String, _ESig> _esigStore = {};

/// ลายเซ็นหนึ่งชุด: รูปที่อัปโหลด หรือ ลายเส้นที่เซ็นบนจอ (พิกัดในแผ่นขนาด pad)
class _ESig {
  _ESig({this.image, this.strokes = const [], this.pad = Size.zero});

  final Uint8List? image;
  final List<List<Offset>> strokes;
  final Size pad;

  bool get has => image != null || strokes.isNotEmpty;
}

/// ทิศเปลี่ยนหน้าฟอร์มล่าสุด (true = ไปข้างหน้า)
bool _mcFwd = true;

/// ใบรับรองของแต่ละ HN (ข้อมูลจำลอง · ออกใหม่เก็บในหน่วยความจำ)
final Map<String, List<_MedCert>> _mcStore = {};
_McDraft? _mcDraft;

/// เลขที่เอกสารถัดไป (ต่อปี พ.ศ.)
int _mcSeq = 1;
String _mcNextNo() =>
    'MC${DateTime.now().year + 543}-${(_mcSeq++).toString().padLeft(4, '0')}';

/// ตัวอย่างใบรับรองเดิมของผู้ป่วย 1 ใบ (เพื่อให้เห็นหน้าประวัติ)
List<_MedCert> _mcSeed() {
  final t = _dayOnly(DateTime.now()).subtract(const Duration(days: 42));
  return [
    _MedCert(
      no: 'MC${t.year + 543}-0098',
      type: 'ใบรับรองแพทย์ลาป่วย',
      doctor: 'นพ. ธีรภัทร อมรเลิศ',
      issued: t,
      thaiName: true,
      symptoms: 'ไอ มีไข้ และอ่อนเพลีย',
      from: t,
      to: t.add(const Duration(days: 1)),
      dx: 'การติดเชื้อทางเดินหายใจส่วนบน',
      dxCode: 'J06.9',
      advice: 'ควรพักรักษาตัว รับประทานยาตามแพทย์สั่ง และมาตรวจตามนัด',
      note: '',
      draft: false,
      issuedBy: 'นพ. ธีรภัทร อมรเลิศ',
    ),
  ];
}

extension _FeaturesPatientMedCertPart on _ErFlowHomeWidgetState {
  List<_MedCert> _certsOf(String hn) => _mcStore.putIfAbsent(hn, _mcSeed);

  /// edit = false (แท็บแผงซ้าย): ดูอย่างเดียว · ออก/แก้ไขที่ workflow panel ขวา (แบบอุบัติเหตุ นัดหมาย)
  /// แผงซ้าย: กำลังกรอกฟอร์ม (แผงขวา) = กระดาษ A4 ตามที่กรอก + ไฮไลต์ส่วนที่กำลังกรอก
  /// ไม่มีร่าง = รายการใบที่ออกแล้ว
  /// มือถือ: แท็บ = รายการใบที่ออกแล้วเสมอ (ไม่มีแผงคู่ กระดาษตัวอย่างอยู่ในหน้าสรุปของฟอร์ม)
  Widget _mcTabBody({bool edit = false}) => edit
      ? _mcForm()
      : (_mcDraft?.hn == _caseP().hn && !_mcLiveOff && !_ptPhone
          ? _mcLivePaper(_mcDraft!)
          : _mcList());

  /// ส่วนบนกระดาษของแต่ละหน้าฟอร์ม (หน้าสรุป = ไม่ไฮไลต์)
  static const _mcPageMarks = [
    {'type', 'intro', 'sign'},
    {'sym', 'dx', 'advice', 'note'},
    {'rest'},
    <String>{},
  ];

  Widget _mcLivePaper(_McDraft d) {
    final pg = d.page.clamp(0, _mcPageNames.length);
    final last = pg == _mcPageNames.length;
    final cert = d.toCert(d.editing?.no ?? _mcPreviewNo());
    final marks = _mcPageMarks[pg];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 16.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // breadcrumb: แตะ "ใบรับรองแพทย์" = ออกจากตัวอย่าง กลับไปรายการ (ฟอร์มขวากรอกต่อได้)
        Row(children: [
          _CrumbPrev('ใบรับรองแพทย์',
              onTap: () => setState(() => _mcLiveOff = true)),
          const _CrumbSep(),
          Text('ตัวอย่าง',
              style: _t(14.0, color: _inkTitle, weight: FontWeight.w600)),
        ]),
        // ไม่มีหัวหน้า: กระดาษใช้พื้นที่เต็ม (ขั้นที่กรอกดูจาก stepper แผงขวา)
        const SizedBox(height: 8.0),
        // กล้องตามส่วนที่กรอก (แผงขวา): ซูมเข้า + กระดาษตั้งตรง · สรุป = ทั้งแผ่นวางเอียง
        Expanded(
          // ขั้นกรอก = ซูมไปส่วนที่กรอก · ขั้นสรุป = เต็มแผ่นตั้งตรง
          child: _McPaperCam(
            straight: last,
            // หน้าแรก: กล้องดูหัวกระดาษ + ย่อหน้าแรก (ลายเซ็นท้ายแผ่นจาง/ชัดอย่างเดียว)
            focus: [
              for (final k in marks)
                if (k != 'sign') _mcMarkKeys[k]!
            ],
            child: _mcIllusPaper(cert, marks,
                keys: _mcMarkKeys, stamped: d.certify),
          ),
        ),
      ]),
    );
  }

  /// เปิดฟอร์มใหม่ (from = ใบเดิมที่ต้องการออกซ้ำ)
  void _mcNew({_MedCert? from}) {
    // แจ้งเตือนที่มีปุ่ม (ดูเอกสาร) ไม่หายเอง จะบังปุ่มบันทึกของฟอร์ม
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final me = ErSession.instance.user;
    final d = _McDraft(_caseP().hn,
        doctor: me?.role == ErRole.doctor ? me!.name : null);
    if (from != null) {
      d.type = from.type;
      d.thaiName = from.thaiName;
      d.symptoms.text = from.symptoms;
      d.dx.text = from.dx;
      d.dxCode = from.dxCode;
      d.advice.text = from.advice;
      final len = from.days - 1;
      d.to = d.from.add(Duration(days: len < 0 ? 0 : len));
    }
    // ใบใหม่: ฟอร์มว่าง ให้ผู้ใช้กรอกเอง (อาการจากเวชระเบียนเติมได้จาก tile "จากเวชระเบียน")
    setState(() => _mcDraft = d);
  }

  /// แก้ไขใบที่ออกแล้ว: ได้เฉพาะแพทย์ที่ login ตอนออกใบนั้น · คนอื่น = แจ้งเตือน
  Future<void> _mcEdit(_MedCert c) async {
    final me = ErSession.instance.user?.name;
    final owner = c.issuedBy.isEmpty ? c.doctor : c.issuedBy;
    if (me == null || me != owner) {
      await _paperAsk<void>(
        heading: 'ท่านไม่ใช่ผู้ออกใบรับรองแพทย์',
        sub: 'ใบรับรองแพทย์ฉบับนี้แก้ไขได้เฉพาะแพทย์ผู้ออกใบรับรองเท่านั้น\n'
            'หากต้องการเปลี่ยนแปลง กรุณาติดต่อแพทย์ผู้ออกใบรับรอง',
        icon: Icons.lock_person_rounded,
        actions: [('รับทราบ', null, true)],
      );
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final d = _McDraft(_caseP().hn, doctor: c.doctor)
      ..editing = c
      ..type = c.type
      ..issued = c.issued
      ..from = c.from
      ..to = c.to
      ..thaiName = c.thaiName
      ..dxCode = c.dxCode
      ..certify = true;
    d.symptoms.text = c.symptoms;
    d.dx.text = c.dx;
    d.advice.text = c.advice;
    d.note.text = c.note;
    setState(() => _mcDraft = d);
  }

  // ------------------------------------------------ ประวัติการออกใบรับรอง

  /// แท็บแผงซ้าย: ดูใบที่ออกแล้วอย่างเดียว (ออก/แก้ไขที่เมนูใบรับรองแพทย์ แผงขวา)
  Widget _mcList() {
    final certs = [..._certsOf(_caseP().hn)]
      ..sort((a, b) => b.issued.compareTo(a.issued));
    // ยังไม่มีใบ = หน้าว่างแบบแท็บอุบัติเหตุ (บอกว่าบันทึกได้ที่เมนูทางขวา)
    if (certs.isEmpty) {
      return _clyInfoPage('ใบรับรองแพทย์',
          'ใบรับรองแพทย์ที่ออกให้ผู้ป่วยรายนี้', 'med_cert', const [],
          heroArt: Image.asset('assets/images/er_hero_med_cert.png',
              filterQuality: FilterQuality.medium),
          empty: true,
          emptyTitle: 'ยังไม่มีใบรับรองแพทย์',
          // มือถือไม่มีรางขวา: ออกใบจากปุ่ม + (การ์ดใบรับรองแพทย์)
          emptySub: _ptPhone
              ? 'เริ่มออกใบได้ที่ปุ่ม + มุมขวาล่าง\n'
                  'เลือกเมนู "ใบรับรองแพทย์" แล้วกรอกทีละหัวข้อ'
              : 'เริ่มออกใบได้ที่เมนู "ใบรับรองแพทย์" ทางขวา\n'
                  'เลือกรูปแบบเอกสาร แล้วกรอกทีละหัวข้อ');
    }
    final last = certs.first;
    return _clyInfoPage(
      'ใบรับรองแพทย์',
      'ใบรับรองแพทย์ที่ออกให้ผู้ป่วยรายนี้',
      'med_cert',
      const [],
      by: last.issuedBy.isEmpty ? last.doctor : last.issuedBy,
      at: _apptDate(last.issued),
      // ภาพทั้งแผ่น (contain) ไม่ตัดหัวเอกสาร
      heroArt: Image.asset('assets/images/er_hero_med_cert.png',
          filterQuality: FilterQuality.medium),
      lead: [
        for (final c in certs) ...[
          _mcCard(c),
          const SizedBox(height: 12.0),
        ],
      ],
    );
  }

  /// มือถือ: การ์ดใบรับรองแบบบัตรนัด (ผู้ใช้ 2026-12-14 ทำ ใบรับรองแพทย์ ต่อ)
  /// หัว = ชนิดเอกสาร เลขที่ + จำนวนวันพักตัวใหญ่ · แถบช่วงวันพัก (เริ่ม → สิ้นสุด)
  /// แถวไอคอน การวินิจฉัย แพทย์ผู้ตรวจ วันที่ออก · ปุ่ม ดูเอกสาร เต็มกว้างท้ายการ์ด
  Widget _mcCardPhone(_MedCert c) {
    final owner = c.issuedBy.isEmpty ? c.doctor : c.issuedBy;
    // ช่วงวันพักบรรทัดเดียว: เดือน/ปีเดียวกัน = "2 – 3 พ.ย. 2569"
    String range() {
      final a = c.from, b = c.to;
      if (a.year == b.year && a.month == b.month) {
        return a.day == b.day ? _apptDate(a) : '${a.day} – ${_apptDate(b)}';
      }
      return '${_apptDate(a)} – ${_apptDate(b)}';
    }

    // แถวข้อมูลแบบหน้าอื่นบนมือถือ: ค่าสั้น = ชื่อซ้าย ค่าขวา · ค่ายาว = ชื่อบน ค่าล่าง · เส้นคั่น
    Widget row(String k, String v, bool first) {
      final long = v.length > 22;
      final label =
          Text(k, style: _t(13.5, color: _ink2, weight: FontWeight.w500));
      final value = Text(v,
          textAlign: long ? TextAlign.start : TextAlign.right,
          style:
              _t(15.0, color: _inkTitle, weight: FontWeight.w500, height: 1.4));
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 11.0),
        decoration: first
            ? null
            : const BoxDecoration(
                border: Border(top: BorderSide(color: _line, width: 0.5))),
        child: long
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [label, const SizedBox(height: 4.0), value])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: label),
                const SizedBox(width: 16.0),
                value,
              ]),
      );
    }

    final rows = [
      ('การวินิจฉัย', c.dxShown),
      ('แพทย์ผู้ตรวจ', c.doctor),
      if (owner != c.doctor) ('ผู้ออกใบ', owner),
      ('วันที่ออก', _apptDate(c.issued)),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(c.type,
            style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
        Text('เลขที่ ${c.no}',
            style: _num(13.0, color: _ink3, weight: FontWeight.w500)),
        const SizedBox(height: 12.0),
        // ข้อมูลที่ถามบ่อยสุด: พักกี่วัน ช่วงไหน (แผ่นเดียว อ่านจบในบรรทัดเดียว)
        Container(
          padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 12.0),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F4F9),
            borderRadius: BorderRadius.circular(14.0),
          ),
          child: Row(children: [
            const Icon(Icons.event_available_rounded, size: 22.0, color: _blue),
            const SizedBox(width: 10.0),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ซ้าย = พักรักษา + ช่วงวัน · จำนวนวันตัวใหญ่ขวาสุด
                    // (ผู้ใช้ 2026-12-14 "x วันเอาไปอยู่ขวาสุด เด่น ๆ")
                    Text('พักรักษา',
                        style: _t(14.0,
                            color: _inkTitle, weight: FontWeight.w500)),
                    Text(range(),
                        style:
                            _num(13.5, color: _ink2, weight: FontWeight.w500)),
                  ]),
            ),
            const SizedBox(width: 8.0),
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: '${c.days}',
                  style: _num(32.0, color: _blue, weight: FontWeight.w700)),
              TextSpan(
                  text: ' วัน',
                  style: _t(15.0, color: _blue, weight: FontWeight.w500)),
            ])),
          ]),
        ),
        const SizedBox(height: 4.0),
        for (final (i, (k, v)) in rows.indexed) row(k, v, i == 0),
        const SizedBox(height: 8.0),
        // ตัวอย่างเอกสาร: เห็นแค่หัวกระดาษ ขอบล่างจางหาย · แตะ = เปิดดูเอกสารเต็ม
        // (ผู้ใช้ 2026-12-14 "แสดง preview เอกสารแบบฟุ้ง ๆ เห็นแค่ส่วนหัวของกระดาษ")
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            _mcView(c);
          },
          // ไม่ห่อพื้น surface (ผู้ใช้ 2026-12-14 "ไม่ต้อง wrap surface") กระดาษวางในการ์ดตรง ๆ
          child: SizedBox(
            height: 176.0,
            child: Stack(children: [
              Positioned(
                left: 0.0,
                right: 0.0,
                top: 4.0,
                child: IgnorePointer(
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (r) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                      stops: [0.0, 0.45, 1.0],
                    ).createShader(r),
                    child: SizedBox(
                      height: 172.0,
                      child: ClipRect(
                        child: FittedBox(
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topCenter,
                          child: DecoratedBox(
                            decoration: const BoxDecoration(boxShadow: [
                              BoxShadow(
                                  color: Color(0x1F000A2E),
                                  blurRadius: 12.0,
                                  offset: Offset(0.0, 2.0)),
                            ]),
                            child: _mcIllusPaper(c, const {},
                                stamped: true, sample: false),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // ปุ่มดูเอกสาร กว้างเต็ม สูง 48 บนส่วนที่จาง (ผู้ใช้ 2026-12-14 "เอาใหญ่และกว้างเต็ม")
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                child: Container(
                  height: 48.0,
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(100.0),
                    border:
                        Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x14000A2E),
                          blurRadius: 8.0,
                          offset: Offset(0.0, 2.0)),
                    ],
                  ),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.visibility_outlined,
                            size: 20.0, color: _blue),
                        const SizedBox(width: 8.0),
                        Text('ดูเอกสาร',
                            style: _t(15.0,
                                color: _blue, weight: FontWeight.w500)),
                      ]),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  /// การ์ดใบรับรองหนึ่งฉบับ: หัว (ชนิด เลขที่ วันพัก) แถวข้อมูลแบบหน้าอื่น
  /// action เดียว = ดูเอกสาร (ออกซ้ำ/แก้ไขอยู่ในหน้าดูเอกสาร)
  Widget _mcCard(_MedCert c) {
    if (_ptPhone) return _mcCardPhone(c);
    final owner = c.issuedBy.isEmpty ? c.doctor : c.issuedBy;
    // แผงแคบ = หัวข้ออยู่บนค่า ไม่ตัดค่าหลายบรรทัด
    var narrow = false;
    Widget kv(String k, String v) {
      final label =
          Text(k, style: _t(13.0, color: _ink2, weight: FontWeight.w500));
      final value = Text(v,
          style:
              _t(14.0, color: _inkTitle, height: 1.4, weight: FontWeight.w600));
      return Padding(
        padding: EdgeInsets.symmetric(vertical: narrow ? 4.0 : 5.0),
        child: narrow
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [label, const SizedBox(height: 1.0), value])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 130.0, child: label),
                Expanded(child: value),
              ]),
      );
    }

    return LayoutBuilder(builder: (context, box) {
      narrow = box.maxWidth < 440.0;
      return Container(
        padding: const EdgeInsets.fromLTRB(20.0, 16.0, 16.0, 12.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.type,
                      style:
                          _t(16.0, color: _inkTitle, weight: FontWeight.w700)),
                  const SizedBox(height: 2.0),
                  Text('เลขที่ ${c.no}',
                      style: _num(13.0, color: _ink3, weight: FontWeight.w500)),
                ],
              ),
            ),
            const SizedBox(width: 12.0),
            // จำนวนวันพัก = ข้อมูลที่คนถามบ่อยที่สุด เด่นที่มุมขวา
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
              decoration: BoxDecoration(
                color: _blue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Text('พัก ${c.days} วัน',
                  style: _t(13.0, color: _blue, weight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 10.0),
          kv('วันที่ออก', _apptDate(c.issued)),
          kv('ช่วงวันพัก', '${_apptDate(c.from)} ถึง ${_apptDate(c.to)}'),
          kv('การวินิจฉัย', c.dxShown),
          kv('แพทย์ผู้ตรวจ', c.doctor),
          if (owner != c.doctor) kv('ผู้ออกใบ', owner),
          const SizedBox(height: 8.0),
          Align(
            alignment: Alignment.centerLeft,
            child: _miniBtn(
                Icons.visibility_rounded, 'ดูเอกสาร', () => _mcView(c)),
          ),
        ]),
      );
    });
  }

  /// หน้าแนะนำในแผง workflow ขวา (แบบหน้าแนะนำของอุบัติเหตุ): ป้าย + หัวข้อของฟอร์ม + เริ่มกรอก
  Widget _mcIntro() => _stepIntroView(
        sign: _waySignHero(
          name: 'ใบรับรองแพทย์',
          names: const ['ใบรับรองแพทย์'],
          icons: const [Icons.description_rounded],
          iconPaths: const [null],
          done: const [false],
          at: 0,
        ),
        mark: Icon(Icons.description_rounded,
            size: 112.0, color: _blue.withValues(alpha: 0.1)),
        items: const [
          ('ประเภทเอกสาร', 'ลาป่วย สมัครงาน 5 โรค หรือประกัน'),
          ('การตรวจและวินิจฉัย', 'อาการที่ตรวจพบ การวินิจฉัย ความเห็นของแพทย์'),
          ('ระยะพักรักษา', 'วันเริ่มและวันสิ้นสุดการพัก'),
        ],
      );

  /// ดูใบรับรองที่ออกแล้ว: แผ่นล่างแบบตัวดูใบรายงานผล Lab PDF (_labPdfView)
  /// หัว = ชื่อเอกสาร + ปิด · กระดาษแบบฟอร์ม (หนีบซูมได้) บนพื้นเทา · footer ลอย:
  /// ปุ่มหลัก "แก้ไข" (ไม่ใช่ผู้ออก = กุญแจ แจ้งเตือน) · ปุ่มกลมรอง "ออกซ้ำ"
  /// เลือกแล้วปิดแผ่นก่อน แล้วเปิดฟอร์มที่แผงขวา (ห้าม dialog ซ้อนบน sheet)
  Future<void> _mcView(_MedCert c) async {
    final owner = c.issuedBy.isEmpty ? c.doctor : c.issuedBy;
    final mine = ErSession.instance.user?.name == owner;
    // กรอบกระดาษ: จับภาพเป็นไฟล์ตอนกดดาวน์โหลด (ก่อนปิดแผ่น)
    final paperKey = GlobalKey();
    Uint8List? png;
    final what = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: _panel,
      barrierColor: Colors.black.withValues(alpha: 0.25),
      constraints: const BoxConstraints(maxWidth: 560.0),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      clipBehavior: Clip.antiAlias,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.88,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 12.0, 8.0, 8.0),
            child: Row(children: [
              Expanded(
                child: Text('${c.type} เลขที่ ${c.no}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(18.0, color: _inkTitle, weight: FontWeight.w700)),
              ),
              IconButton(
                tooltip: 'ปิด',
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded, color: _ink2, size: 22.0),
              ),
            ]),
          ),
          const Divider(height: 1.0, thickness: 1.0, color: _line),
          Expanded(
            child: Stack(children: [
              // กระดาษบนพื้นเทา หนีบซูมได้ (แบบตัวดู PDF)
              Positioned.fill(
                child: ColoredBox(
                  color: const Color(0xFFF1F3F4),
                  child: InteractiveViewer(
                    maxScale: 4.0,
                    child: Padding(
                      padding:
                          const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 96.0),
                      child: FittedBox(
                          // ใบที่ออกแล้ว: กระดาษแบบฟอร์ม + ตราประทับ (ลายน้ำผู้เปิดดู ไม่มีคำว่าตัวอย่าง)
                          child: RepaintBoundary(
                        key: paperKey,
                        child: _mcIllusPaper(c, const {},
                            stamped: true, sample: false),
                      )),
                    ),
                  ),
                ),
              ),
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
                    padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 12.0),
                    child: Row(children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => Navigator.pop(ctx, 'edit'),
                          icon: Icon(
                              mine
                                  ? Icons.edit_rounded
                                  : Icons.lock_outline_rounded,
                              size: 20.0),
                          label: const Text('แก้ไข'),
                          style: FilledButton.styleFrom(
                            backgroundColor: _blue,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(48.0),
                            shape: const StadiumBorder(),
                            textStyle: _t(15.0, weight: FontWeight.w600),
                          ),
                        ),
                      ),
                      // ปุ่มรอง: ขาวขอบเทา มีชื่อ (แตะง่าย รู้ว่าทำอะไร) สูงเท่าปุ่มหลัก
                      for (final (ic, label, key) in const [
                        (Icons.download_rounded, 'ดาวน์โหลด', 'download'),
                        (Icons.content_copy_rounded, 'ออกซ้ำ', 'copy'),
                      ]) ...[
                        const SizedBox(width: 8.0),
                        OutlinedButton.icon(
                          onPressed: () async {
                            if (key == 'download') {
                              // จับภาพกระดาษก่อนปิดแผ่น (ปิดแล้วจับไม่ได้)
                              final ro =
                                  paperKey.currentContext?.findRenderObject()
                                      as RenderRepaintBoundary?;
                              final img = await ro?.toImage(pixelRatio: 3.0);
                              final bd = await img?.toByteData(
                                  format: ui.ImageByteFormat.png);
                              png = bd?.buffer.asUint8List();
                            }
                            if (ctx.mounted) Navigator.pop(ctx, key);
                          },
                          icon: Icon(ic, size: 18.0),
                          label: Text(label),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _blue,
                            backgroundColor: _panel,
                            minimumSize: const Size(0.0, 48.0),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16.0),
                            side: const BorderSide(color: Color(0xFFC4C7CC)),
                            shape: const StadiumBorder(),
                            textStyle: _t(14.0, weight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
    if (!mounted || what == null) return;
    if (what == 'download') {
      // เตือน PDPA ก่อน (ชุดเดียวกับดาวน์โหลดใบผล Lab) · ยกเลิก = แผ่นเดิมกลับมา
      final ok = await _paperAsk<bool>(
            heading: 'ข้อควรระวังก่อนดาวน์โหลด',
            sub:
                'เอกสารนี้มีข้อมูลสุขภาพของผู้ป่วย เป็นข้อมูลส่วนบุคคลที่อ่อนไหว '
                'ใช้เพื่อการรักษาผู้ป่วยรายนี้เท่านั้น ห้ามส่งต่อให้ผู้ไม่เกี่ยวข้อง '
                'หรือเผยแพร่ในช่องทางสาธารณะ และลบไฟล์เมื่อไม่ใช้แล้ว '
                'ผู้ดาวน์โหลดต้องรับผิดชอบตาม พ.ร.บ.คุ้มครองข้อมูลส่วนบุคคล',
            icon: Icons.privacy_tip_outlined,
            tone: _blue,
            actions: const [
              ('ยกเลิก', false, false),
              ('รับทราบ', true, false),
            ],
          ) ==
          true;
      if (!mounted) return;
      if (!ok || png == null) {
        if (!ok) await _mcView(c);
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final name = 'ใบรับรองแพทย์_${c.no}.png';
      await File('${dir.path}/$name').writeAsBytes(png!, flush: true);
      HapticFeedback.mediumImpact();
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('บันทึก $name ในเครื่องแล้ว')));
      }
      return;
    }
    if (what == 'edit') {
      await _mcEdit(c);
    } else {
      _mcNew(from: c);
    }
    if (_mcDraft?.hn == _caseP().hn) _openMedCertPane();
  }

  // ------------------------------------------------ ฟอร์มออกใบรับรอง
  // แบบฟอร์มอุบัติเหตุในแผงขวา: stepper บน · หน้าละหัวข้อ (การ์ด + แถวค่า) · หน้าสรุปท้าย
  // footer ลอย ย้อนกลับ | ถัดไป (หน้าสรุป = ออกใบรับรอง)

  // ลำดับหน้า/การ์ด = ลำดับบนเอกสาร: ผู้ตรวจ → อาการ → วินิจฉัย → ความเห็น → วันพัก
  static const _mcPageNames = [
    'ประเภทเอกสาร',
    'การตรวจและวินิจฉัย',
    'ระยะพักรักษา',
  ];

  /// แผงขวา: หน้าแนะนำ (ยังไม่มีร่าง) + หน้าฟอร์มทุกหน้า ใช้ footer ตัวเดียวกัน
  /// (ปุ่มข้าง ← / ไปหน้าสรุป งอก-หดออกจากปุ่มหลักแบบ liquid เหมือนอุบัติเหตุ)
  Widget _mcForm() {
    final d = _mcDraft?.hn == _caseP().hn ? _mcDraft : null;
    final intro = d == null;
    final c = erCaseOf(_caseP().hn);
    final missing = d?.missing ?? const <String>[];
    final done = d == null
        ? const [false, false, false]
        : [
            d.doctor != null,
            d.symptoms.text.trim().isNotEmpty && d.dx.text.trim().isNotEmpty,
            !d.to.isBefore(d.from),
          ];
    final pg = (d?.page ?? 0).clamp(0, _mcPageNames.length);
    final last = !intro && pg == _mcPageNames.length;
    void go(int i) {
      if (d == null || i == pg) return;
      HapticFeedback.selectionClick();
      setState(() {
        _mcFwd = i > pg;
        d.page = i;
      });
    }

    void start() {
      _mcFwd = true;
      _mcNew();
    }

    // หน้าพิมพ์ข้อความ (_ftOpen inWorkflow) = หน้าย่อยในแผงนี้ แทนแผ่นลอย (แบบอุบัติเหตุ)
    _wfTextRebuild = () {
      if (mounted) setState(() {});
    };
    _wfConfirmDelete = (title) => _wfTextConfirmDelete(title);
    final writing = _wfText;
    if (writing != null) {
      // หัว (breadcrumb + ชื่อ) อยู่ใน _FtPage แล้ว · ล่างเติม 6 ให้ footer ระดับเดียวกับขั้นอื่น
      return ColoredBox(
        key: ObjectKey(writing),
        color: _panel,
        child: Padding(
            padding: const EdgeInsets.only(top: 6.0, bottom: 6.0),
            child: _FtPage(req: writing)),
      );
    }
    final ph = _ptPhone;
    // มือถือ: ไม่มีหน้าแนะนำ (การ์ดในเมนู + บอกเนื้อหาแล้ว) = เริ่มฟอร์มเลย
    if (ph && intro) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _mcDraft?.hn != _caseP().hn) start();
      });
    }
    // มือถือ: hero = ชื่อหน้า + คำบรรยายบรรทัดเดียว + ภาพของหน้า (หัวการ์ดเอาออก)
    if (ph && !intro) {
      final hero = last
          ? (
              'สรุปก่อนบันทึก',
              missing.isEmpty
                  ? 'ตรวจทานใบก่อนออก'
                  : 'ยังขาด ${missing.length} ช่อง',
              'assets/images/er_hero_med_cert.png'
            )
          : switch (pg) {
              0 => (
                  'ประเภทเอกสาร',
                  'รูปแบบใบรับรองและแพทย์ผู้ตรวจ',
                  'assets/images/er_hero_med_cert.png'
                ),
              1 => (
                  'การตรวจและวินิจฉัย',
                  'อาการ การวินิจฉัย ความเห็นของแพทย์',
                  'assets/images/er_dx_doctor_t.png'
                ),
              _ => (
                  'ระยะพักรักษา',
                  'วันเริ่มและวันสิ้นสุดการพัก',
                  'assets/images/er_mc_rest.png'
                ),
            };
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_accPhoneHero.value != hero) _accPhoneHero.value = hero;
      });
    }
    final key = intro ? 'mc-intro' : 'mc-pg-$pg';
    final children = d == null
        ? [_mcIntro()]
        : switch (pg) {
            0 => _mcPageType(d),
            // หน้า 2: อาการ + วินิจฉัย + ความเห็น · หน้า 3: วันพัก (ตามลำดับบนเอกสาร)
            1 => _ptPhone
                ? _mcPageExamPhone(d, c)
                : [_mcPageExam(d, c).first, ..._mcPageDx(d, c)],
            2 => [_mcPageExam(d, c).last],
            _ => _mcPageSummary(d),
          };
    return Column(children: [
      // stepper ไม่แสดงบนหน้าแนะนำ (design rules) · มือถือ = จุดเหนือปุ่มล่างแทน
      if (ph)
        const SizedBox.shrink()
      else if (intro)
        const SizedBox(height: 8.0)
      else
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: _hxStepper([
            for (final (i, n) in _mcPageNames.indexed) (n, done[i]),
            ('สรุป', missing.isEmpty),
          ], pg, onTap: go),
        ),
      Expanded(
          // เลื่อนเนื้อหาลง = หุบ stepper · เลื่อนขึ้น/บนสุด = กางกลับ (ชุดเดียวกับอุบัติเหตุ)
          child: _hxScrollHide(
        _wfFadePage(
          ClipRect(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (a, b) => Stack(
                  alignment: Alignment.topLeft,
                  children: [...b, if (a != null) a]),
              transitionBuilder: (child, a) {
                final dir = _mcFwd ? 1.0 : -1.0;
                final enter = child.key == ValueKey(key);
                return FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                            begin: Offset((enter ? 0.22 : -0.22) * dir, 0),
                            end: Offset.zero)
                        .animate(a),
                    child: child,
                  ),
                );
              },
              child: ListView(
                key: ValueKey(key),
                // มือถือ: hero → เนื้อหา 16 · ล่างเว้นปุ่มลอย + จุดบอกหน้า
                padding: EdgeInsets.fromLTRB(
                    16.0, ph ? 16.0 : 8.0, 16.0, ph ? 120.0 : 96.0),
                children: children,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (ph && !intro)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: _ptStepDots([
                    for (final (i, n) in _mcPageNames.indexed) (n, done[i]),
                    ('สรุป', missing.isEmpty),
                  ], pg, go),
                ),
              Row(children: [
                // หน้าแนะนำ = ไม่มีปุ่มย้อน · หน้าแรกของฟอร์ม: ย้อนกลับ = หน้าแนะนำ
                // มือถือหน้าแรก = ไม่มีปุ่มย้อน (ปิดด้วย ✕ บน hero แบบอุบัติเหตุ)
                _wfFootBack(intro || (ph && pg == 0)
                    ? null
                    : () => pg == 0
                        ? setState(() {
                            _mcFwd = false;
                            _mcDraft = null;
                          })
                        : go(pg - 1)),
                Expanded(
                  child: intro
                      ? _navBtn('เริ่มกรอก', Icons.chevron_right_rounded, start,
                          trailing: true)
                      : !last
                          ? _navBtn('ถัดไป', Icons.chevron_right_rounded,
                              () => go(pg + 1),
                              trailing: true)
                          : Tooltip(
                              message: missing.isEmpty
                                  ? ''
                                  : 'ยังขาด: ${missing.join(', ')}',
                              // key ปุ่มบันทึก: จุดเริ่มแอนิเมชันบันทึกสำเร็จ (ชุดเดียวกับทุกขั้น)
                              child: KeyedSubtree(
                                key: _wfSaveBtnKey,
                                child: _navBtn(
                                    d!.editing == null
                                        ? 'ออกใบรับรอง'
                                        : 'บันทึกการแก้ไข',
                                    Icons.check_rounded,
                                    missing.isEmpty ? _mcIssue : null),
                              ),
                            ),
                ),
                // ไปหน้าสรุป (แบบอุบัติเหตุ): หน้าฟอร์มที่ยังไม่ใช่สรุป
                _wfFootSide(
                    show: !intro && !last,
                    left: false,
                    child: _wfIconBtn(Icons.fact_check_outlined, 'ไปหน้าสรุป',
                        () => go(_mcPageNames.length))),
              ]),
            ]),
          ),
        ),
      )),
    ]);
  }

  /// แถวค่าแบบฟอร์มอุบัติเหตุ: เหรียญไอคอน · มีค่า = ค่า (ชื่อช่องใต้) · ว่าง = ชื่อช่อง + ยังไม่ได้เลือก
  Widget _mcRow(IconData icon, String label, String? value, VoidCallback onTap,
      {bool must = false,
      bool first = false,
      bool tint = false,
      Widget? trail,
      String? empty}) {
    final has = value != null && value.trim().isNotEmpty;
    return _gListRow(
      first: first,
      inset: tint && _ptPhone ? 12.0 : 8.0,
      // tint = ไอคอนมีสีแม้ยังไม่กรอก (Consult)
      lead: _McGIcon(icon, on: has || tint),
      title: has ? value.trim() : (must ? '$label *' : label),
      titleLines: 4,
      badge: !has && !must ? 'ถ้ามี' : null,
      sub: has ? label : (empty ?? 'ยังไม่ได้เลือก'),
      onTap: onTap,
      trail: trail,
    );
  }

  /// ภาพมุมขวาของการ์ดหัวข้อ (ชุดเดียวกับการ์ดอุบัติเหตุ)
  /// whole = ภาพทั้งชิ้น (contain) ไม่ตัดขอบ (design rules 11: ล้นขอบได้ ไม่ crop)
  /// dx/dy = เลื่อนภาพ (พร้อมเงาจาง) ไปขวา/ลง · scale = ขยายจากมุมขวาบน
  Widget _mcArt(String asset,
          {bool whole = false,
          double dx = 0.0,
          double dy = 0.0,
          double scale = 1.0}) =>
      Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.scale(
              scale: scale,
              alignment: Alignment.topRight,
              child: _mcArtBody(asset, whole)));

  Widget _mcArtBody(String asset, bool whole) => _dxArtFade(whole
      ? Padding(
          padding: const EdgeInsets.fromLTRB(28.0, 6.0, 12.0, 0.0),
          child: Image.asset(asset,
              fit: BoxFit.contain,
              alignment: Alignment.topRight,
              filterQuality: FilterQuality.medium),
        )
      : Image.asset(asset,
          fit: BoxFit.cover, filterQuality: FilterQuality.medium));

  /// notch = ปุ่มในรอยเว้ามุมขวาล่าง (ไอคอน, ข้อความ, แตะ) · null = การ์ดปกติ (_dxCard)
  Widget _mcCardOf(String title, String sub, Widget art, List<Widget> body,
      {(IconData, String, VoidCallback)? notch}) {
    final col =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body);
    // มือถือ (mobile principle): ไม่มีหัวการ์ด/คำอธิบาย/ภาพซ้ำใต้ hero · หัวข้อบนพื้นหน้าเฉพาะหน้าที่มีหลายการ์ด
    // (ชื่อการ์ดเท่าชื่อหน้า = อยู่บน hero แล้ว) · การ์ดขาวมุม 16 ไม่มีขอบ · ปุ่มรอยเว้า = ปุ่มข้อความท้ายหัวข้อ
    if (_ptPhone) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16.0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!_mcPageNames.contains(title))
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: SizedBox(
                height: 28.0,
                child: Row(children: [
                  Expanded(child: Text(title, style: _t(14.0, color: _ink))),
                  if (notch != null)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        notch.$3();
                      },
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(notch.$1, size: 18.0, color: _blue),
                        const SizedBox(width: 4.0),
                        Text(notch.$2, style: _t(13.5, color: _blue)),
                      ]),
                    ),
                ]),
              ),
            ),
          Container(
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: col,
          ),
        ]),
      );
    }
    if (notch == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: _dxCard(title, sub, art, col),
      );
    }
    const pillW = 168.0, g = _NotchCardBorder.gap;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Stack(children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: const ShapeDecoration(
              color: _panel, shape: _NotchCardBorder(w: pillW + g)),
          child: Stack(children: [
            Positioned(
                right: -8.0, top: 0.0, width: 150.0, height: 110.0, child: art),
            Padding(
              // ล่างเว้นเท่าความสูงขั้นเว้า (เนื้อหาไม่ทับปุ่ม)
              padding: const EdgeInsets.fromLTRB(
                  8.0, 16.0, 8.0, _NotchCardBorder.stepH),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text(title,
                          style: _t(17.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 4.0),
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0, right: 130.0),
                      child: Text(sub,
                          style:
                              _t(12.5, color: _ink3, weight: FontWeight.w500)),
                    ),
                    const SizedBox(height: 16.0),
                    col,
                  ]),
            ),
          ]),
        ),
        // ปุ่มในรอยเว้า (ชุดเดียวกับ "ดูทั้งหมด" การ์ดคำสั่งแพทย์)
        Positioned(
          right: 0.0,
          bottom: 0.0,
          width: pillW + g,
          height: _NotchCardBorder.stepH,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(g, g, 0.0, 0.0),
            child: _Press(
              radius: 100.0,
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  notch.$3();
                },
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2EAF8),
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(notch.$1, size: 18.0, color: _blue),
                    const SizedBox(width: 4.0),
                    Text(notch.$2,
                        maxLines: 1,
                        style: _t(13.5, color: _blue, weight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  /// เลือกค่าจากรายการ (sheet เดียวกับฟอร์มอื่นในแผงขวา)
  Future<void> _mcPick(String label, List<String> opts, String? Function() cur,
      void Function(String) apply,
      {bool people = false, bool custom = false}) async {
    await _listFlow([
      _ListStep(label, opts,
          current: cur, apply: apply, people: people, custom: custom),
    ]);
    if (mounted) setState(() {});
  }

  /// แก้ข้อความ = หน้าพิมพ์ในแผง (ชุดเดียวกับอุบัติเหตุ / Doctor Note) มีไมค์ให้พูดในหน้านั้น
  /// chips = ข้อความที่ใช้บ่อย แตะเพื่อต่อท้าย
  /// fromRecord = ข้อความจากเวชระเบียน: ปุ่ม "จากเวชระเบียน" ขวาหัวข้อ (ที่เดียวกับปุ่ม AI) กด = เติมต่อท้าย
  /// recordLabel/recordIcon = ชื่อ/ไอคอนปุ่ม · replace = แทนทั้งช่อง (เช่น การวินิจฉัย) แทนการต่อท้าย
  Future<void> _mcEditText(TextEditingController c, String title, String hint,
      {VoidCallback? onEdit,
      List<String> chips = const [],
      String fromRecord = '',
      String recordLabel = 'จากเวชระเบียน',
      IconData recordIcon = Icons.assignment_ind_rounded,
      bool replace = false}) async {
    final text = await _ftOpen(context,
        title: title,
        inWorkflow: true,
        // breadcrumb อยู่ในหัวหน้าพิมพ์ (ใบรับรองแพทย์ / ชื่อช่อง) ไม่ซ้ำชื่อสองบรรทัด
        crumb: 'ใบรับรองแพทย์',
        initial: c.text,
        hint: hint,
        chips: chips,
        aiLabel: fromRecord.isEmpty ? null : recordLabel,
        // ไม่ใช่ AI: ไอคอนแหล่งข้อมูล + ขอบเทา
        aiIcon: recordIcon,
        aiFill: fromRecord.isEmpty
            ? null
            : (cur) async {
                final t = cur.trim();
                return (
                  text: replace
                      ? fromRecord
                      : t.contains(fromRecord)
                          ? t
                          : (t.isEmpty ? fromRecord : '$t $fromRecord'),
                  refs: const <(String, String)>[]
                );
              });
    if (text == null || !mounted) return;
    setState(() {
      // เอกสารราชการ: ไม่รับอีโมจิ
      c.text = _mcNoEmoji(text);
      onEdit?.call();
    });
  }

  // ------------------------------------------------ ลายเซ็นอิเล็กทรอนิกส์ (ตั้งค่า > ลายเซ็น)

  /// ลายเซ็นของแพทย์ชื่อนี้ (เทียบคำนำหน้า + ชื่อต้น: ชื่อเต็ม/ย่อเป็นคนเดียวกัน)
  _ESig? _esigOf(String name) {
    String who(String n) => n.split(RegExp(r'\s+')).take(2).join(' ');
    for (final e in _esigStore.entries) {
      if (e.value.has && who(e.key) == who(name)) return e.value;
    }
    return null;
  }

  /// บรรทัดลายน้ำ: ชื่อผู้ใช้ที่ login + วันที่ เวลา ตอนสร้างภาพ
  String _mcWatermarkWho() {
    final now = DateTime.now();
    final hm =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final who = ErSession.instance.user?.name ?? '';
    return [if (who.isNotEmpty) who, _apptDate(now), _clock(hm)].join('  ');
  }

  /// แสดงลายเซ็นในกรอบ size: รูปที่อัปโหลด / ลายเส้นที่เซ็นบนจอ · ไม่มี = ลายเซ็นจำลอง
  Widget _esigView(String name, Size size, {bool mock = true}) {
    final e = name.isEmpty ? null : _esigOf(name);
    if (e?.image != null) {
      return SizedBox.fromSize(
          size: size, child: Image.memory(e!.image!, fit: BoxFit.contain));
    }
    if (e != null && e.strokes.isNotEmpty) {
      return CustomPaint(size: size, painter: _ESigPainter(e.strokes, e.pad));
    }
    if (!mock || name.isEmpty) return SizedBox.fromSize(size: size);
    return CustomPaint(size: size, painter: const _McSignature());
  }

  /// หมวดลายเซ็นในหน้าตั้งค่า: ตัวอย่างลายเซ็น · อัปโหลดรูป / เซ็นบนจอ · ลบ (ยืนยันก่อน)
  Widget _esigSettings(StateSetter set) {
    final me = ErSession.instance.user;
    final e = me == null ? null : _esigStore[me.name];
    final has = e?.has ?? false;
    void save(_ESig v) {
      if (me == null) return;
      _esigStore[me.name] = v;
      set(() {});
      setState(() {});
    }

    Future<void> upload() async {
      final x = await ImagePicker()
          .pickImage(source: ImageSource.gallery, maxWidth: 1200);
      if (x == null) return;
      final b = await x.readAsBytes();
      save(_ESig(image: b));
    }

    Future<void> draw() async {
      final r = await _esigDrawPad();
      if (r != null) save(r);
    }

    // มือถือ (ผู้ใช้ 2026-12-15 "ทำหน้าที่เหลือให้พื้นเทาด้วย"): พื้น EFF4F8 การ์ดขาวไม่มีเส้นขอบ มุม 20
    // ไม่มีชื่อหน้าซ้ำในเนื้อหา (แถบบนบอกแล้ว)
    final phone = _ptPhone;
    return Padding(
      padding: phone
          ? const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0)
          : const EdgeInsets.fromLTRB(28.0, 24.0, 28.0, 20.0),
      child: SizedBox(
        width: phone ? double.infinity : 460.0,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!phone) ...[
                Text('ลายเซ็นอิเล็กทรอนิกส์',
                    style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
                const SizedBox(height: 4.0),
              ],
              Padding(
                padding: EdgeInsets.symmetric(horizontal: phone ? 4.0 : 0.0),
                child: Text('ใช้ลงนามในเอกสาร เช่น ใบรับรองแพทย์',
                    style: _t(phone ? 13.0 : 12.0, color: _ink3)),
              ),
              SizedBox(height: phone ? 10.0 : 16.0),
              Container(
                padding: EdgeInsets.all(phone ? 8.0 : 12.0),
                decoration: phone
                    ? BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(20.0))
                    : BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(
                            color: const Color(0xFFDADCE0), width: 0.5),
                      ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ตัวอย่างลายเซ็นบนพื้นกระดาษ + เส้นลงชื่อ
                      Container(
                        height: 150.0,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _panelSoft,
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: has
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                    _esigView(me!.name, const Size(220.0, 90.0),
                                        mock: false),
                                    Container(
                                        width: 240.0,
                                        height: 1.0,
                                        color: const Color(0xFFBDC1C6)),
                                    const SizedBox(height: 6.0),
                                    Text(me.name,
                                        style: _t(12.5,
                                            color: _ink2,
                                            weight: FontWeight.w600)),
                                  ])
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                    const Icon(Icons.draw_outlined,
                                        size: 32.0, color: _ink3),
                                    const SizedBox(height: 8.0),
                                    Text('ยังไม่มีลายเซ็น',
                                        style: _t(14.0,
                                            color: _inkTitle,
                                            weight: FontWeight.w600)),
                                    Text('อัปโหลดรูปลายเซ็น หรือเซ็นบนจอ',
                                        style: _t(12.5,
                                            color: _ink2,
                                            weight: FontWeight.w500)),
                                  ]),
                      ),
                      const SizedBox(height: 12.0),
                      _dxTiles([
                        (Icons.upload_file_rounded, 'อัปโหลดรูป', upload),
                        (Icons.draw_rounded, 'เซ็นบนจอ', draw),
                      ]),
                      Text('ไฟล์ PNG หรือ JPG พื้นขาวหรือโปร่งใส',
                          style: _t(12.0, color: _ink3)),
                      if (has) ...[
                        const SizedBox(height: 8.0),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () async {
                              if (!await _askDelete(
                                  'ลบลายเซ็น?',
                                  'เอกสารที่ออกใหม่จะไม่มีลายเซ็นของท่าน',
                                  'ลบลายเซ็น')) {
                                return;
                              }
                              _esigStore.remove(me!.name);
                              set(() {});
                              setState(() {});
                            },
                            // _red เป็น getter (เปลี่ยนตามธีม) ใช้ const ไม่ได้
                            icon: Icon(Icons.delete_outline_rounded,
                                size: 18.0, color: _red),
                            label: Text('ลบลายเซ็น',
                                style: _t(13.0,
                                    color: _red, weight: FontWeight.w600)),
                          ),
                        ),
                      ],
                    ]),
              ),
            ]),
      ),
    );
  }

  /// แผ่นเซ็นบนจอ: ลากนิ้วเซ็น · ล้าง · ยกเลิก | ใช้ลายเซ็นนี้
  /// แผ่นเซ็นบนจอ: bottom sheet กลางจอ (แบบแผ่นดูเอกสาร) · ลากนิ้วเซ็นในกรอบ
  /// ปิดการลากแผ่นลง (ไม่แย่งท่าทางกับการเซ็น) · ล้าง | ใช้ลายเซ็นนี้
  Future<_ESig?> _esigDrawPad() {
    final strokes = <List<Offset>>[];
    var pad = Size.zero;
    return showModalBottomSheet<_ESig>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: _panel,
      barrierColor: Colors.black.withValues(alpha: 0.25),
      constraints: const BoxConstraints(maxWidth: 560.0),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      clipBehavior: Clip.antiAlias,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, ss) => SafeArea(
          top: false,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20.0, 12.0, 8.0, 8.0),
                  child: Row(children: [
                    Expanded(
                      child: Text('เซ็นชื่อในกรอบ',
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 0.0),
                  child: LayoutBuilder(builder: (context, box) {
                    pad = Size(box.maxWidth, box.maxWidth * 0.45);
                    return Container(
                      width: pad.width,
                      height: pad.height,
                      decoration: BoxDecoration(
                        color: _panelSoft,
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      // Listener: เส้นเริ่มทันทีที่แตะ (ไม่มีระยะ slop) · ตัดเส้นที่ลากออกนอกกรอบ
                      // วาดตามตำแหน่งนิ้วจริง (fit: false) ไม่ย่อ/เลื่อนตามขอบเขตลายเส้น
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12.0),
                        child: Stack(children: [
                          // เส้นลงชื่อจาง ๆ ใต้กลางกรอบ (บอกตำแหน่งเซ็น)
                          Positioned(
                            left: 24.0,
                            right: 24.0,
                            bottom: pad.height * 0.28,
                            child: const CustomPaint(
                                size: Size(double.infinity, 1.0),
                                painter: _McDotLine()),
                          ),
                          if (strokes.isEmpty)
                            Positioned.fill(
                              child: Center(
                                child: Text('เซ็นชื่อที่นี่',
                                    style: _t(14.0,
                                        color: _g5, weight: FontWeight.w500)),
                              ),
                            ),
                          Positioned.fill(
                            child: Listener(
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: (e) =>
                                  ss(() => strokes.add([e.localPosition])),
                              onPointerMove: (e) =>
                                  ss(() => strokes.last.add(e.localPosition)),
                              child: CustomPaint(
                                  painter:
                                      _ESigPainter(strokes, pad, fit: false)),
                            ),
                          ),
                        ]),
                      ),
                    );
                  }),
                ),
                // footer แบบแผ่นดูเอกสาร: ปุ่มหลักเต็มกว้าง + ปุ่มรองขาวขอบเทา
                Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 12.0),
                  child: Row(children: [
                    OutlinedButton.icon(
                      onPressed: strokes.isEmpty
                          ? null
                          : () => ss(() => strokes.clear()),
                      icon: const Icon(Icons.refresh_rounded, size: 18.0),
                      label: const Text('ล้าง'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _blue,
                        disabledForegroundColor: _g5,
                        backgroundColor: _panel,
                        minimumSize: const Size(0.0, 48.0),
                        padding: const EdgeInsets.symmetric(horizontal: 18.0),
                        side: const BorderSide(color: Color(0xFFC4C7CC)),
                        shape: const StadiumBorder(),
                        textStyle: _t(14.0, weight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    Expanded(
                      child: FilledButton(
                        onPressed: strokes.isEmpty
                            ? null
                            : () => Navigator.pop(
                                ctx,
                                _ESig(strokes: [
                                  for (final s in strokes) List.of(s),
                                ], pad: pad)),
                        style: FilledButton.styleFrom(
                          backgroundColor: _blue,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFE8EAED),
                          minimumSize: const Size.fromHeight(48.0),
                          shape: const StadiumBorder(),
                          textStyle: _t(15.0, weight: FontWeight.w600),
                        ),
                        child: const Text('ใช้ลายเซ็นนี้'),
                      ),
                    ),
                  ]),
                ),
              ]),
        ),
      ),
    );
  }

  // ---- หน้า 1: ประเภทเอกสาร
  List<Widget> _mcPageType(_McDraft d) {
    final me = ErSession.instance.user;
    // คนเดียวกันชื่อคนละแบบ (เต็ม "พญ. ศิริพร กิตติวงศ์" / ย่อ "พญ. ศิริพร ก.")
    // = เทียบคำนำหน้า + ชื่อต้น ไม่ให้ขึ้นซ้ำ
    String who(String n) => n.split(RegExp(r'\s+')).take(2).join(' ');
    final doctors = [
      if (me?.role == ErRole.doctor) me!.name,
      for (final x in _apptDoctors())
        if (me == null || who(x) != who(me.name)) x,
    ];
    return [
      _mcCardOf('ประเภทเอกสาร', 'รูปแบบใบรับรอง\nและแพทย์ผู้ตรวจ',
          _mcArt('assets/images/er_hero_med_cert.png', whole: true), [
        _mcRow(
            Icons.description_rounded,
            'รูปแบบใบรับรองแพทย์',
            d.type,
            () => _mcPick('รูปแบบใบรับรองแพทย์', _mcTypes, () => d.type,
                (v) => d.type = v),
            must: true,
            first: true),
        _mcRow(
            Icons.person_rounded,
            'แพทย์ผู้ตรวจ',
            d.doctor,
            () => _mcPick(
                'แพทย์ผู้ตรวจ', doctors, () => d.doctor, (v) => d.doctor = v,
                people: true),
            must: true),
      ]),
    ];
  }

  /// เลือกการแสดงชื่อโรค: sheet เดียวกับตัวเลือกอื่น แต่เป็นหน้าเฉพาะ
  /// การ์ดตัวเลือก 2 ใบ · กระดาษใบรับรองย่อส่วนของแบบที่เลือก (เลื่อนเข้าใหม่ทุกครั้งที่เลือก) · ใช้แบบนี้
  Future<void> _mcPickDxStyle(_McDraft d) async {
    var thai = d.thaiName;
    final focus = GlobalKey();
    await _listFlow([
      _ListStep('การแสดงชื่อโรค', const [],
          current: () => null,
          apply: (_) {},
          page: (done) => StatefulBuilder(
                builder: (ctx, ss) => Padding(
                  padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 16.0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ตัวอย่างกระดาษอยู่บน · ตัวเลือก 2 ใบอยู่ใต้
                        _mcPaperDemo(d, thai, focus),
                        const SizedBox(height: 16.0),
                        Row(children: [
                          for (final (i, o) in const [
                            'ชื่อโรคภาษาไทย',
                            'รหัส ICD-10 และชื่อโรค'
                          ].indexed) ...[
                            if (i > 0) const SizedBox(width: 12.0),
                            Expanded(
                              child: _mcOptCard(o, thai == (i == 0), () {
                                HapticFeedback.selectionClick();
                                ss(() => thai = i == 0);
                              }),
                            ),
                          ],
                        ]),
                        const SizedBox(height: 16.0),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: _blue,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24.0, vertical: 14.0),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () {
                              setState(() => d.thaiName = thai);
                              done();
                            },
                            child: Text('ใช้แบบนี้',
                                style: _t(15.0,
                                    color: Colors.white,
                                    weight: FontWeight.w700)),
                          ),
                        ),
                      ]),
                ),
              )),
    ]);
    if (mounted) setState(() {});
  }

  /// การ์ดตัวเลือกแบบ sheet ตัวเลือก: เลือกอยู่ = พื้นฟ้าจาง ขอบกรมท่า + ✓
  Widget _mcOptCard(String text, bool on, VoidCallback onTap) => _Press(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 64.0,
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            decoration: BoxDecoration(
              color: on ? const Color(0xFFF3F6FC) : _panel,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(
                  color: on ? _blue : const Color(0xFFDADCE0),
                  width: on ? 1.2 : 0.5),
            ),
            child: Row(children: [
              Expanded(
                child: Text(text,
                    style: _t(14.0,
                        color: on ? _blue : _inkTitle,
                        weight: on ? FontWeight.w700 : FontWeight.w600)),
              ),
              if (on) const Icon(Icons.check_rounded, size: 20.0, color: _blue),
            ]),
          ),
        ),
      );

  /// ตัวอย่างบนเอกสารจริง (_mcPaper ทั้งแผ่น) ตามแบบที่เลือก: เห็นทั้งหน้าก่อน แล้วค่อยซูมเข้าบรรทัดการวินิจฉัย
  /// วินิจฉัยยังไม่มีรหัส = โรคตัวอย่าง
  Widget _mcPaperDemo(_McDraft d, bool thai, GlobalKey focus) {
    final real = d.dx.text.trim().isNotEmpty && d.dxCode != null;
    final c0 = d.toCert(d.editing?.no ?? _mcPreviewNo());
    final cert = _MedCert(
      no: c0.no,
      type: c0.type,
      doctor: c0.doctor,
      issued: c0.issued,
      thaiName: thai,
      symptoms: c0.symptoms,
      from: c0.from,
      to: c0.to,
      dx: real ? c0.dx : 'การติดเชื้อทางเดินหายใจส่วนบน',
      dxCode: real ? c0.dxCode : 'J06.9',
      advice: c0.advice,
      note: c0.note,
      draft: false,
    );
    // ไม่มีกรอบนอก: กระดาษอย่างเดียว
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _McPaperFocus(
        paper: _mcStylePaper(cert.dxShown, focus),
        focus: focus,
        replay: thai,
      ),
    ]);
  }

  /// กระดาษเนื้อหาจริงในหน้าตาภาพประกอบใบรับรอง (Figma 1203-241) 420×594:
  /// แผ่นซ้อนหลัง · กระดาษครีม · กากบาทแดง + แถบหัวกระดาษ · หัวเรื่อง · ย่อหน้าจริง (ไฮไลต์ส่วน hi)
  /// · ลายเซ็น + ชื่อแพทย์ + ตรา
  /// keys = key ของแต่ละส่วน (ให้กล้องหาตำแหน่งส่วนที่กำลังกรอก)
  /// stamped = ยืนยันการรับรองแล้ว (ติ๊กในหน้าสรุป) → ตราประทับปั๊มลง
  /// ฟอนต์บนกระดาษ = Sarabun (ฟอนต์เอกสารราชการ) ไม่ตามฟอนต์ที่ตั้งในแอป
  /// sample = ลายน้ำ "ตัวอย่าง" (ใบที่ออกแล้ว = false)
  Widget _mcIllusPaper(_MedCert c, Set<String> hi,
      {Map<String, GlobalKey> keys = const {},
      bool stamped = false,
      bool sample = true}) {
    // _t อ่านฟอนต์จาก _fontFam ตอนสร้าง style: สลับชั่วคราวระหว่างสร้างกระดาษแล้วคืนค่า
    final keepFont = _fontFam;
    _fontFam = 'Sarabun';
    try {
      return _mcIllusPaperBody(c, hi,
          keys: keys, stamped: stamped, sample: sample);
    } finally {
      _fontFam = keepFont;
    }
  }

  Widget _mcIllusPaperBody(_MedCert c, Set<String> hi,
      {Map<String, GlobalKey> keys = const {},
      bool stamped = false,
      bool sample = true}) {
    const paper = Color(0xFFF6F5F4), line = Color(0xFFCED1D8);
    const ink = Color(0xFF33383E);
    final p = _caseP();
    final ec = erCaseOf(p.hn);
    const dots = '……………';
    final bad = c.to.isBefore(c.from);
    // ส่วนของย่อหน้า: (ข้อความ, เป็นค่าที่กรอกไหม) · ค่าเปลี่ยน = พิมพ์ทีละตัว + กรอบเขียว (_McWritePara)
    (String, bool) v(String s) => (s, true);
    (String, bool) k(String s) => (s, false);
    final kStyle = _t(11.5, color: _ink2, height: 1.6);
    final vStyle = _t(11.5, color: ink, weight: FontWeight.w700, height: 1.6);
    final eStyle = _t(11.5, color: _g5, weight: FontWeight.w700, height: 1.6);
    Widget bar(double w, {double h = 7.0}) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
              color: line, borderRadius: BorderRadius.circular(h / 2)),
        );
    // focus = ส่วนที่กำลังกรอกชัดเต็มที่ · ส่วนอื่นจางลง (ไม่มีพื้นไฮไลต์) · hi ว่าง = ชัดทั้งแผ่น
    double op(String? key) =>
        hi.isEmpty || (key != null && hi.contains(key)) ? 1.0 : 0.28;
    Widget fade(Widget child, [String? key]) => AnimatedOpacity(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          opacity: op(key),
          child: child,
        );
    Widget mark(String key, Widget child) =>
        KeyedSubtree(key: keys[key], child: fade(child, key));
    Widget para(String key, List<(String, bool)> parts) => Padding(
          padding: const EdgeInsets.only(bottom: 6.0),
          child: mark(
              key,
              _McWritePara(
                  parts: parts,
                  label: kStyle,
                  value: vStyle,
                  empty: eStyle,
                  dots: dots)),
        );
    // บรรทัดแบบฟอร์ม: ชื่อช่อง + เส้นจุดยาวถึงขอบ · ค่าเขียนทับบนเส้น (พิมพ์ทีละตัวตอนเปลี่ยน)
    // บนกระดาษ: ขึ้นบรรทัดใหม่/บรรทัดว่าง = ช่องว่างเดียว · จำกัดบรรทัด (กระดาษขนาดคงที่ ไม่ล้น)
    Widget field(String label, String raw,
        {double indent = 0.0, int lines = 1}) {
      final value = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
      return Padding(
        padding: EdgeInsets.only(left: indent, top: 3.0),
        // ค่ายาวหลายบรรทัด: ชื่อช่องอยู่บรรทัดแรก (ไม่จมลงล่าง)
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (label.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Text(label,
                  style: _t(10.0, color: ink, weight: FontWeight.w600)),
            ),
          Expanded(
            child: Stack(children: [
              const Positioned(
                  left: 2.0,
                  right: 0.0,
                  bottom: 3.0,
                  child: CustomPaint(
                      size: Size(double.infinity, 1.0), painter: _McDotLine())),
              Padding(
                padding: const EdgeInsets.only(left: 14.0, bottom: 1.0),
                child: _McWritePara(
                    parts: [(value, true)],
                    label: kStyle,
                    value: vStyle.copyWith(fontSize: 10.5, height: 1.5),
                    empty: eStyle.copyWith(fontSize: 10.5, height: 1.5),
                    dots: ' ',
                    maxLines: lines),
              ),
            ]),
          ),
        ]),
      );
    }

    return SizedBox(
      width: 420.0,
      height: 594.0,
      child: Stack(clipBehavior: Clip.none, children: [
        // กระดาษแผ่นเดียว: เงาตามรูปทรงกระดาษ (มุมที่พับไม่มีเงาโผล่)
        const Positioned.fill(
          child: CustomPaint(painter: _McPaperShadow()),
        ),
        // เนื้อกระดาษ: แสงจากซ้ายบน + เม็ดเนื้อละเอียด + ขอบสว่างบาง
        // ขอบกระดาษโค้งพลิ้ว + มุมขวาล่างพับ (ตัดด้วย _McPaperShape)
        Positioned.fill(
          child: ClipPath(
            clipper: const _McPaperShape(),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFDFCFA), paper, Color(0xFFEDEBE7)],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
              child: const CustomPaint(painter: _McPaperGrain()),
            ),
          ),
        ),
        // เนื้อหาแบบฟอร์มใบรับรองแพทย์ (โครงแบบฟอร์มทั่วไปของโรงพยาบาล):
        // หัว (ตรา รพ. + ชื่อเอกสาร) · บรรทัดจุดมีค่าเขียนทับ · ความเห็น · ช่องติ๊กรับรอง
        // · วันพัก · วันที่ออก · ลงชื่อแพทย์ + ตรา · หมายเหตุ · รหัสแบบฟอร์ม
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(30.0, 22.0, 30.0, 14.0),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  fade(Center(
                    child: Container(
                      width: 40.0,
                      height: 40.0,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _ink3, width: 1.2),
                      ),
                      child: const Icon(Icons.local_hospital_rounded,
                          size: 20.0, color: _ink2),
                    ),
                  )),
                  const SizedBox(height: 6.0),
                  fade(Center(
                    child: Text('ใบรับรองแพทย์',
                        style: _t(15.0, color: ink, weight: FontWeight.w800)),
                  )),
                  Center(
                    child: mark(
                        'type',
                        Text(c.type,
                            style: _t(9.0,
                                color: _ink2, weight: FontWeight.w500))),
                  ),
                  fade(Align(
                    alignment: Alignment.centerRight,
                    child: Text('โรงพยาบาล ห้องฉุกเฉิน',
                        style: _t(9.5, color: ink, weight: FontWeight.w700)),
                  )),
                  const SizedBox(height: 6.0),
                  mark(
                      'intro',
                      Column(children: [
                        field('ข้าพเจ้า', c.doctor, indent: 40.0),
                        field('ใบอนุญาตประกอบวิชาชีพเวชกรรมเลขที่', ''),
                        field('ได้ตรวจร่างกาย', p.name),
                        field('HN', '${p.hn}   อายุ ${ec.ageText}'),
                      ])),
                  mark('sym', field('อาการที่ตรวจพบ', c.symptoms, lines: 3)),
                  mark('dx', field('การวินิจฉัยของแพทย์', c.dxShown, lines: 2)),
                  mark(
                      'advice',
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            field('ความเห็นและข้อแนะนำของแพทย์', ''),
                            field('', c.advice, lines: 3),
                          ])),
                  mark('note', field('', c.note, lines: 2)),
                  const SizedBox(height: 6.0),
                  // ช่องติ๊กรับรอง (ติ๊กในขั้นสรุป)
                  mark(
                      'rest',
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              Icon(
                                  stamped
                                      ? Icons.check_box_outlined
                                      : Icons.check_box_outline_blank_rounded,
                                  size: 14.0,
                                  color: ink),
                              const SizedBox(width: 4.0),
                              Text('ขอรับรองว่ามารักษาที่โรงพยาบาลนี้จริง',
                                  style: _t(10.0,
                                      color: ink, weight: FontWeight.w600)),
                            ]),
                            field('สมควรให้หยุดพักรักษาตัวมีกำหนด',
                                bad ? '' : '${c.days} วัน'),
                            Row(children: [
                              Expanded(
                                  child: field('วันที่', _apptDate(c.from))),
                              const SizedBox(width: 10.0),
                              Expanded(
                                  child: field('ถึงวันที่', _apptDate(c.to))),
                            ]),
                          ])),
                  fade(Padding(
                    padding: const EdgeInsets.only(left: 120.0),
                    child: field('ใบรับรองแพทย์นี้ออกให้เมื่อวันที่',
                        _apptDate(c.issued)),
                  )),
                  const Spacer(),
                  // ลงชื่อผู้ตรวจ + ชื่อแพทย์ · ตราประทับทับมุมขวา
                  SizedBox(
                    height: 74.0,
                    child: Stack(clipBehavior: Clip.none, children: [
                      Positioned(
                        left: 130.0,
                        right: 40.0,
                        top: 0.0,
                        child: mark(
                            'sign',
                            Column(children: [
                              Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('ลงชื่อ',
                                        style: _t(10.0,
                                            color: ink,
                                            weight: FontWeight.w600)),
                                    Expanded(
                                      child: SizedBox(
                                        height: 30.0,
                                        // ลายเซ็นล้นกรอบได้ (เขียนเลยเส้นแบบลายเซ็นจริง ไม่ถูกตัด)
                                        child: Stack(
                                            clipBehavior: Clip.none,
                                            children: [
                                              const Positioned(
                                                  left: 0.0,
                                                  right: 0.0,
                                                  bottom: 2.0,
                                                  child: CustomPaint(
                                                      size: Size(
                                                          double.infinity, 1.0),
                                                      painter: _McDotLine())),
                                              if (c.doctor.isNotEmpty)
                                                // ลายเซ็นแพทย์ (ตั้งค่า > ลายเซ็น) · ยังไม่มี = ลายเซ็นจำลอง
                                                // กึ่งกลางเส้นลงชื่อ (ตรงกับชื่อแพทย์ใต้เส้น) ฐานลายเซ็นทับเส้นนิด
                                                Positioned(
                                                  left: -20.0,
                                                  right: -20.0,
                                                  bottom: -8.0,
                                                  child: Center(
                                                    child: _esigView(
                                                        c.doctor,
                                                        const Size(
                                                            140.0, 56.0)),
                                                  ),
                                                ),
                                            ]),
                                      ),
                                    ),
                                    Text('ผู้ตรวจ',
                                        style: _t(10.0,
                                            color: ink,
                                            weight: FontWeight.w600)),
                                  ]),
                              const SizedBox(height: 4.0),
                              Text(
                                  '( ${c.doctor.isEmpty ? '                    ' : c.doctor} )',
                                  style: _t(10.0,
                                      color: ink, weight: FontWeight.w600)),
                            ])),
                      ),
                      Positioned(
                          right: -8.0,
                          top: -6.0,
                          child: fade(_McStamp(on: stamped))),
                    ]),
                  ),
                  const SizedBox(height: 6.0),
                  fade(Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('หมายเหตุ  ',
                            style:
                                _t(8.5, color: ink, weight: FontWeight.w700)),
                        Expanded(
                          child: Text(
                              'ใบรับรองแพทย์ที่ถูกต้องและสมบูรณ์ต้องมีตราประทับของโรงพยาบาล '
                              'ถ้ามีรอยแก้ไขต้องมีการลงลายมือชื่อกำกับ โดยแพทย์ผู้ทำการตรวจ',
                              style: _t(8.0, color: _ink2, height: 1.4)),
                        ),
                      ])),
                  fade(Align(
                    alignment: Alignment.centerRight,
                    child: Text('FR-MED-001', style: _num(7.5, color: _ink3)),
                  )),
                ]),
          ),
        ),
        // ลายน้ำ: (ตัวอย่าง) + ชื่อระบบ + ผู้เปิดดูและวันเวลา เอียงทแยงกลางแผ่น
        // ใบที่ออกแล้ว = ไม่มีคำว่า "ตัวอย่าง" แต่ยังระบุผู้เปิดดู (รวมไฟล์ที่ดาวน์โหลด)
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: Transform.rotate(
                angle: -0.55,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (sample)
                    Text('ตัวอย่าง',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                            fontFamily: 'Sarabun',
                            fontSize: 76.0,
                            height: 1.0,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1967D3)
                                .withValues(alpha: 0.09))),
                  Text('BMS HOSxP+ ER',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                          fontFamily: 'Sarabun',
                          fontSize: 24.0,
                          letterSpacing: 2.0,
                          fontWeight: FontWeight.w800,
                          color:
                              const Color(0xFF1967D3).withValues(alpha: 0.09))),
                  // ผู้เปิดดู + วันเวลา (ระบุที่มาเมื่อภาพตัวอย่างถูกแคปออกไป)
                  Text(_mcWatermarkWho(),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                          fontFamily: 'Sarabun',
                          fontSize: 15.0,
                          height: 1.6,
                          fontWeight: FontWeight.w700,
                          color:
                              const Color(0xFF1967D3).withValues(alpha: 0.10))),
                ]),
              ),
            ),
          ),
        ),
        // ผิวโค้งอ่อน (แถบแสง/เงา) + เส้นขอบตามรูปทรง + มุมพับ
        const Positioned.fill(
          child: IgnorePointer(child: CustomPaint(painter: _McPaperBend())),
        ),
      ]),
    );
  }

  /// กระดาษแบบภาพประกอบใบรับรอง (Figma 1203-241) ขนาดเต็ม 420×594:
  /// แผ่นซ้อนหลัง · กระดาษครีม · กากบาทแดง + หัวเรื่อง · เส้น skeleton · บรรทัดการวินิจฉัยจริง · ลายเซ็น + ตรา
  Widget _mcStylePaper(String dx, GlobalKey focus) {
    const paper = Color(0xFFF6F5F4), line = Color(0xFFCED1D8);
    Widget bar(double w, {double h = 9.0}) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
              color: line, borderRadius: BorderRadius.circular(h / 2)),
        );
    Widget row(List<double> ws) => Padding(
          padding: const EdgeInsets.only(bottom: 14.0),
          child: Row(children: [
            for (final (i, w) in ws.indexed) ...[
              if (i > 0) const SizedBox(width: 14.0),
              bar(w),
            ],
          ]),
        );
    return SizedBox(
      width: 420.0,
      height: 594.0,
      child: Stack(clipBehavior: Clip.none, children: [
        // แผ่นซ้อนด้านหลัง (เหลื่อมขวาล่าง)
        Positioned(
          left: 14.0,
          top: 12.0,
          right: -10.0,
          bottom: -10.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFDADDE3),
              borderRadius: BorderRadius.circular(10.0),
            ),
          ),
        ),
        Positioned.fill(
          child: Container(
            padding: const EdgeInsets.fromLTRB(36.0, 34.0, 36.0, 30.0),
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                // กากบาทแดง
                SizedBox(
                  width: 40.0,
                  height: 40.0,
                  child: Stack(children: [
                    Center(
                        child: Container(
                            width: 40.0,
                            height: 13.0,
                            color: const Color(0xFFDA5948))),
                    Center(
                        child: Container(
                            width: 13.0,
                            height: 40.0,
                            color: const Color(0xFFDA5948))),
                  ]),
                ),
                const SizedBox(width: 16.0),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  bar(110.0, h: 7.0),
                  const SizedBox(height: 7.0),
                  bar(80.0, h: 7.0),
                ]),
              ]),
              const SizedBox(height: 26.0),
              Center(
                child: Text('ใบรับรองแพทย์',
                    style: _t(30.0,
                        color: const Color(0xFF33383E),
                        weight: FontWeight.w700)),
              ),
              const SizedBox(height: 26.0),
              row([60.0, 150.0]),
              row([50.0, 210.0]),
              row([70.0, 130.0, 40.0]),
              const SizedBox(height: 6.0),
              // บรรทัดที่เปลี่ยนตามตัวเลือก (ข้อความจริง)
              // เปลี่ยนแบบ = ต่อเนื่อง: ข้อความเก่าจางออก/ใหม่จางเข้า + ความสูงบรรทัดยืดหดนุ่ม ๆ
              AnimatedSize(
                key: focus,
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeInOutCubic,
                alignment: Alignment.topLeft,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (cur, prev) =>
                      Stack(alignment: Alignment.topLeft, children: [
                    ...prev,
                    if (cur != null) cur,
                  ]),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position:
                          Tween(begin: const Offset(0, 0.25), end: Offset.zero)
                              .animate(a),
                      child: child,
                    ),
                  ),
                  child: SizedBox(
                    key: ValueKey(dx),
                    width: double.infinity,
                    child: Text.rich(TextSpan(children: [
                      TextSpan(
                          text: 'การวินิจฉัย : ',
                          style:
                              _t(17.0, color: _ink2, weight: FontWeight.w500)),
                      TextSpan(
                          text: dx,
                          style: _t(17.0,
                              color: const Color(0xFF33383E),
                              weight: FontWeight.w700)),
                    ])),
                  ),
                ),
              ),
              const SizedBox(height: 20.0),
              row([300.0]),
              row([280.0]),
              row([170.0]),
              const Spacer(),
              // ลายเซ็น + ตราประทับ
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  bar(50.0, h: 7.0),
                  const SizedBox(height: 8.0),
                  bar(80.0, h: 7.0),
                ]),
                const Spacer(),
                Column(children: [
                  const Icon(Icons.gesture_rounded,
                      size: 44.0, color: Color(0xFF437EC5)),
                  bar(110.0, h: 2.0),
                  const SizedBox(height: 8.0),
                  bar(80.0, h: 7.0),
                ]),
                const SizedBox(width: 12.0),
                Container(
                  width: 78.0,
                  height: 78.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFFA6CCEF), width: 3.0),
                  ),
                  child: Container(
                    width: 62.0,
                    height: 62.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: const Color(0xFFA6CCEF), width: 1.5),
                    ),
                    child: const Icon(Icons.medical_services_outlined,
                        size: 28.0, color: Color(0xFFA6CCEF)),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }

  // ---- หน้า 2: การตรวจและวันพัก
  List<Widget> _mcPageExam(_McDraft d, ErCase c) {
    final bad = d.to.isBefore(d.from);
    final days = d.toCert('').days;
    // 0 = 1 เดือน
    const quick = [1, 2, 3, 5, 7, 0];
    final cc = c.cc.trim();
    // แผ่นเลือกวันของแอป (ปฏิทินไทย พ.ศ.) แบบวันที่อย่างเดียว
    // แตะวันไหนก็เปิดแผ่นช่วงวันเดียวกัน (ปฏิทินไทย พ.ศ.) · end = เริ่มที่การเลือกวันสิ้นสุด
    Future<void> pickRange(bool end) async {
      final r = await _mcRangeSheet(d.from, d.to, end: end);
      if (r != null && mounted) {
        setState(() {
          d.from = r.$1;
          d.to = r.$2;
        });
      }
    }

    return [
      _mcCardOf('อาการที่ตรวจพบ', 'อาการและสิ่งที่ตรวจพบ\nที่จะพิมพ์บนใบ',
          _mcArt('assets/images/er_dx_text.png', whole: true), [
        // ปุ่มเดียว: ใช้ข้อมูลจากเวชระเบียน (อาการสำคัญ) · ไม่มีข้อมูล/ใส่แล้ว = กดไม่ได้
        _mcTile(
            Icons.assignment_ind_rounded,
            'ใช้ข้อมูลจากเวชระเบียน',
            cc.isEmpty || d.symptoms.text.contains(cc)
                ? null
                : () => _mcAppend(d.symptoms, cc)),
        _mcRow(
            Icons.sick_rounded,
            'อาการที่ตรวจพบ',
            d.symptoms.text,
            // หน้าพิมพ์มีปุ่ม "จากเวชระเบียน" ขวาหัวข้อ กด = เติมอาการสำคัญ
            () => _mcEditText(
                d.symptoms, 'อาการที่ตรวจพบ', 'เช่น ไอ มีไข้ อ่อนเพลีย',
                fromRecord: cc),
            must: true,
            first: true,
            empty: 'ยังไม่ได้กรอก'),
      ]),
      _mcCardOf(
          'ระยะพักรักษา',
          'วันเริ่มและวันสิ้นสุดการพัก',
          // ภาพประกอบผู้ป่วยพักฟื้นบนเตียง (Figma 1224-31 ตัดพื้นหลัง/ผนังออก)
          _mcArt('assets/images/er_mc_rest.png',
              whole: true, dx: 16.0, dy: 6.0, scale: 1.6),
          _ptPhone
              // มือถือ (ผู้ใช้ 2026-12-18 "mobile"): แถวฟอร์มแบบเดียวกับหน้าอื่น วันเริ่ม | วันสิ้นสุด (แตะ = ปฏิทิน)
              // + จำนวนวันที่ใช้บ่อยใต้แถว ในการ์ดเดียว ไม่มีภาพเส้นทาง
              ? [
                  _mcRow(Icons.event_rounded, 'พักตั้งแต่', _apptDate(d.from),
                      () => pickRange(false),
                      first: true),
                  _mcRow(
                      Icons.event_available_rounded,
                      bad
                          ? 'วันสิ้นสุดก่อนวันเริ่ม'
                          : 'ถึงวันที่ รวม $days วัน',
                      _apptDate(d.to),
                      () => pickRange(true)),
                  Container(
                    padding: const EdgeInsets.fromLTRB(8.0, 12.0, 8.0, 4.0),
                    decoration: const BoxDecoration(
                        border:
                            Border(top: BorderSide(color: _line, width: 0.5))),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('จำนวนวันที่ใช้บ่อย',
                              style: _t(12.5, color: _ink3)),
                          const SizedBox(height: 8.0),
                          _mcQuickGrid(
                              quick,
                              (n) => !bad && d.to == _mcQuickEnd(d.from, n),
                              (n) => setState(
                                  () => d.to = _mcQuickEnd(d.from, n))),
                        ]),
                  ),
                ]
              : [
                  // สรุปช่วงวันพัก แบบเส้นทางของลิ้นชักส่งต่อ (พื้นเรียบ): วันเริ่ม - - → วันสิ้นสุด · จำนวนวันกลางเส้น
                  // แตะวันไหน = เปิดแผ่นเลือกวันนั้น
                  Container(
                    margin: EdgeInsets.fromLTRB(
                        0.0, 0.0, 0.0, _ptPhone ? 0.0 : 8.0),
                    padding: const EdgeInsets.fromLTRB(8.0, 14.0, 8.0, 8.0),
                    // การ์ดขอบ (outline) พื้นขาว แบบการ์ดซ้อนในฟอร์ม · มือถือ = อยู่ในการ์ดขาวเลย ไม่ซ้อนกรอบ
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(16.0),
                      border: _ptPhone
                          ? null
                          : Border.all(
                              color: const Color(0xFFDADCE0), width: 0.5),
                    ),
                    child: Column(children: [
                      Row(children: [
                        _mcDateNode(Icons.event_rounded, 'พักตั้งแต่',
                            _apptDate(d.from), false, () => pickRange(false)),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 30.0),
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            // จำนวนวัน (รวมวันเริ่มและวันสิ้นสุด) · ผิดช่วง = แดง
                            Text(bad ? 'วันผิด' : '$days วัน',
                                style: _t(15.0,
                                    color: bad ? _red : _blue,
                                    weight: FontWeight.w700)),
                            const SizedBox(height: 4.0),
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              for (var k = 0; k < 3; k++)
                                Container(
                                  width: 6.0,
                                  height: 3.0,
                                  margin: const EdgeInsets.only(right: 4.0),
                                  decoration: BoxDecoration(
                                    color: bad ? _red : _blue,
                                    borderRadius: BorderRadius.circular(2.0),
                                  ),
                                ),
                              Icon(Icons.arrow_forward_rounded,
                                  size: 20.0, color: bad ? _red : _blue),
                            ]),
                          ]),
                        ),
                        _mcDateNode(Icons.event_available_rounded, 'ถึงวันที่',
                            _apptDate(d.to), bad, () => pickRange(true)),
                      ]),
                      const SizedBox(height: 12.0),
                      // จำนวนวันที่ใช้บ่อย: ปุ่มกว้างเท่ากันแถวเดียว (ชุดเดียวกับแผ่นเลือกช่วงวัน)
                      _mcQuickGrid(
                          quick,
                          (n) => !bad && d.to == _mcQuickEnd(d.from, n),
                          (n) => setState(() => d.to = _mcQuickEnd(d.from, n))),
                    ]),
                  ),
                ]),
    ];
  }

  /// วันสิ้นสุดตามตัวเลือกด่วน: n วัน (รวมวันเริ่ม) · 0 = 1 เดือน (วันเดียวกันเดือนหน้า ลบ 1 วัน)
  DateTime _mcQuickEnd(DateTime from, int n) => n == 0
      ? DateTime(from.year, from.month + 1, from.day)
          .subtract(const Duration(days: 1))
      : from.add(Duration(days: n - 1));

  String _mcQuickLabel(int n) => n == 0 ? '1 เดือน' : '$n วัน';

  /// ตัวเลือกจำนวนวัน: ปุ่มกว้างเท่ากันแถวเดียว (เลขบน หน่วยล่าง) · แคบ = 3 × 2
  /// เลือกอยู่ = กรมท่าทึบ ตัวขาว · อื่น = ขาวขอบเทา (ชุดเดียวกับ _optChip)
  Widget _mcQuickGrid(
      List<int> opts, bool Function(int) on, void Function(int) pick) {
    // มือถือ: ที่เลือก = พื้นฟ้าอ่อน ขอบกรมท่า (primary ทึบได้จุดเดียวต่อหน้า = ปุ่มล่าง)
    final tint = _ptPhone;
    Widget cell(int n) {
      final sel = on(n);
      return _Press(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (sel) return;
            HapticFeedback.selectionClick();
            pick(n);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            height: 52.0,
            decoration: BoxDecoration(
              color: sel ? (tint ? const Color(0xFFE6ECFA) : _blue) : _panel,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: sel ? _blue : const Color(0xFFDADCE0)),
            ),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(n == 0 ? '1' : '$n',
                  maxLines: 1,
                  style: _t(17.0,
                      color: sel ? (tint ? _blue : Colors.white) : _inkTitle,
                      weight: FontWeight.w700)),
              Text(n == 0 ? 'เดือน' : 'วัน',
                  maxLines: 1,
                  style: _t(11.5,
                      color: sel ? (tint ? _blue : Colors.white) : _ink3,
                      weight: FontWeight.w500)),
            ]),
          ),
        ),
      );
    }

    Widget row(Iterable<int> ns) => Row(children: [
          for (final (i, n) in ns.indexed) ...[
            if (i > 0) const SizedBox(width: 6.0),
            Expanded(child: cell(n)),
          ],
        ]);

    // ช่องละ ≥ 44 ได้ = แถวเดียว · ไม่พอ = สองแถว แถวละครึ่ง
    return LayoutBuilder(builder: (context, box) {
      final one =
          (box.maxWidth - 6.0 * (opts.length - 1)) / opts.length >= 44.0;
      if (one) return row(opts);
      final h = (opts.length + 1) ~/ 2;
      return Column(children: [
        row(opts.take(h)),
        const SizedBox(height: 6.0),
        row(opts.skip(h)),
      ]);
    });
  }

  /// ปุ่มเดียวในการ์ดซ้อน (ชุดเดียวกับการ์ด action tile) · ไอคอนสองโทนแบบ Google
  /// onTap null = กดไม่ได้ (ไอคอนเทา ตัวอักษรจาง)
  Widget _mcTile(IconData icon, String text, VoidCallback? onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: _Press(
          child: Material(
            color: _panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
              side: const BorderSide(color: Color(0xFFDADCE0), width: 0.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      onTap();
                    },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10.0),
                // ไอคอนอยู่บนชื่อ (แบบการ์ด action tile)
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  _McGIcon(icon, on: onTap != null),
                  const SizedBox(height: 6.0),
                  Text(text,
                      style: _t(14.0,
                          color: onTap == null ? _g5 : _inkTitle,
                          weight: FontWeight.w600)),
                ]),
              ),
            ),
          ),
        ),
      );

  /// แผ่นเลือกช่วงวันพัก: ปฏิทินไทย พ.ศ. แตะวันเริ่ม → แตะวันสิ้นสุด (ช่วงระหว่างไฮไลต์)
  /// แตะก่อนวันเริ่ม = เริ่มใหม่ · สรุปช่วง + จำนวนวันด้านล่าง · "ใช้ช่วงนี้"
  Future<(DateTime, DateTime)?> _mcRangeSheet(DateTime from0, DateTime to0,
      {bool end = false}) {
    final t0 = _dayOnly(DateTime.now());
    var a = _dayOnly(from0), b = _dayOnly(to0);
    if (a.isBefore(t0)) a = t0;
    if (b.isBefore(a)) b = a;
    var pickEnd = end;
    var month = DateTime((end ? b : a).year, (end ? b : a).month);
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
    const wd = ['อา', 'จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส'];
    final today = _dayOnly(DateTime.now());
    return _placedSheet<(DateTime, DateTime)>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 460.0),
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        final firstWd = DateTime(month.year, month.month, 1).weekday % 7;
        final nDays = DateTime(month.year, month.month + 1, 0).day;
        final days = b.difference(a).inDays + 1;
        // ตัวเลขวัน + แตะ (แถบช่วงและวงวันเริ่ม/สิ้นสุดวาดเป็นชั้นล่างที่เลื่อนต่อเนื่อง)
        Widget day(int n) {
          final dd = DateTime(month.year, month.month, n);
          final edge = dd == a || dd == b;
          final inside = dd.isAfter(a) && dd.isBefore(b);
          // ห้ามย้อนหลัง: ก่อนวันนี้ = จาง กดไม่ได้
          final past = dd.isBefore(today);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: past
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    set(() {
                      if (!pickEnd || dd.isBefore(a)) {
                        a = dd;
                        if (b.isBefore(a)) b = a;
                        pickEnd = true;
                      } else {
                        b = dd;
                        pickEnd = false;
                      }
                    });
                  },
            child: SizedBox(
              height: 40.0,
              child: Center(
                child: Container(
                  width: 34.0,
                  height: 34.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: dd == today && !edge && !inside
                        ? Border.all(color: _blue, width: 1.0)
                        : null,
                  ),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: _num(14.0,
                        color: edge ? Colors.white : (past ? _g5 : _inkTitle),
                        weight: edge ? FontWeight.w700 : FontWeight.w500),
                    child: Text('$n'),
                  ),
                ),
              ),
            ),
          );
        }

        // เดือนก่อนเดือนนี้ = ย้อนหลังทั้งเดือน กดไม่ได้
        Widget nav(IconData ic, int dm) {
          final ok = dm > 0 ||
              DateTime(month.year, month.month)
                  .isAfter(DateTime(today.year, today.month));
          return IconButton(
            onPressed: ok
                ? () =>
                    set(() => month = DateTime(month.year, month.month + dm))
                : null,
            icon: Icon(ic, size: 22.0, color: ok ? _ink2 : _g5),
          );
        }

        return Container(
          padding: const EdgeInsets.fromLTRB(24.0, 20.0, 16.0, 16.0),
          decoration: const BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.all(Radius.circular(20.0)),
          ),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ช่วงวันพักรักษา',
                              style: _t(22.0,
                                  color: _inkTitle, weight: FontWeight.w700)),
                        ]),
                  ),
                  IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: _ink2)),
                ]),
                const SizedBox(height: 10.0),
                // ช่องวันเริ่ม | วันสิ้นสุด: ช่องที่กำลังเลือกขอบกรมท่า · แตะ = สลับไปเลือกช่องนั้น
                Row(children: [
                  for (final (i, (cap, v))
                      in [('พักตั้งแต่', a), ('ถึงวันที่', b)].indexed) ...[
                    if (i > 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8.0),
                        child: Icon(Icons.arrow_forward_rounded,
                            size: 18.0, color: _ink3),
                      ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => set(() {
                          pickEnd = i == 1;
                          month = DateTime(v.year, v.month);
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding:
                              const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 8.0),
                          decoration: BoxDecoration(
                            color: _panel,
                            borderRadius: BorderRadius.circular(12.0),
                            border: Border.all(
                                color: pickEnd == (i == 1)
                                    ? _blue
                                    : const Color(0xFFDADCE0),
                                width: pickEnd == (i == 1) ? 1.5 : 0.5),
                          ),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(cap,
                                    style: _t(12.0,
                                        color: _ink2, weight: FontWeight.w500)),
                                // micro: วันที่เปลี่ยน = เลื่อนขึ้นแทนที่
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  transitionBuilder: (c, an) => FadeTransition(
                                    opacity: an,
                                    child: SlideTransition(
                                        position: Tween(
                                                begin: const Offset(0, 0.4),
                                                end: Offset.zero)
                                            .animate(an),
                                        child: c),
                                  ),
                                  child: Text(_apptDate(v),
                                      key: ValueKey(v),
                                      style: _t(15.0,
                                          color: _inkTitle,
                                          weight: FontWeight.w700)),
                                ),
                              ]),
                        ),
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 8.0),
                SizedBox(
                  height: 48.0,
                  child: Row(children: [
                    const SizedBox(width: 8.0),
                    Expanded(
                      child: Text(
                          '${months[month.month - 1]} ${month.year + 543}',
                          style: _t(16.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                    ),
                    nav(Icons.chevron_left_rounded, -1),
                    nav(Icons.chevron_right_rounded, 1),
                  ]),
                ),
                Row(children: [
                  for (final w in wd)
                    Expanded(
                      child: Center(
                        child: Text(w,
                            style: _t(12.0,
                                color: _ink3, weight: FontWeight.w600)),
                      ),
                    ),
                ]),
                const SizedBox(height: 4.0),
                // ชั้นล่าง: แถบช่วง + วงวันเริ่ม/สิ้นสุด เลื่อน/ยืดต่อเนื่อง (ตำแหน่งในตารางแบบทศนิยม)
                Stack(children: [
                  Positioned.fill(
                    child: TweenAnimationBuilder<Offset>(
                      key: ValueKey(month),
                      tween: Tween(
                          end: Offset(
                              (firstWd +
                                      a
                                          .difference(
                                              DateTime(month.year, month.month))
                                          .inDays)
                                  .toDouble(),
                              (firstWd +
                                      b
                                          .difference(
                                              DateTime(month.year, month.month))
                                          .inDays)
                                  .toDouble())),
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => CustomPaint(
                          painter: _McRangePainter(
                              v.dx, v.dy, ((firstWd + nDays) / 7).ceil() * 7)),
                    ),
                  ),
                  Column(children: [
                    for (var r = 0; r < ((firstWd + nDays) / 7).ceil(); r++)
                      Row(children: [
                        for (var c = 0; c < 7; c++)
                          Expanded(
                            child: Builder(builder: (_) {
                              final n = r * 7 + c - firstWd + 1;
                              return n < 1 || n > nDays
                                  ? const SizedBox(height: 40.0)
                                  : day(n);
                            }),
                          ),
                      ]),
                  ]),
                ]),
                const SizedBox(height: 8.0),
                // จำนวนวันที่ใช้บ่อย: ตั้งวันสิ้นสุดจากวันเริ่ม
                _mcQuickGrid(
                    const [1, 2, 3, 5, 7, 0],
                    (k) => b == _mcQuickEnd(a, k),
                    (k) => set(() {
                          b = _mcQuickEnd(a, k);
                          pickEnd = false;
                        })),
                const SizedBox(height: 12.0),
                const Divider(height: 1.0, color: _line),
                const SizedBox(height: 12.0),
                Row(children: [
                  Expanded(
                    child: Text.rich(TextSpan(children: [
                      TextSpan(
                          text: 'รวม',
                          style: _t(15.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                      TextSpan(
                          text: ' $days วัน',
                          style:
                              _t(14.0, color: _blue, weight: FontWeight.w700)),
                    ])),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _blue,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24.0, vertical: 14.0),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => Navigator.pop(ctx, (a, b)),
                    child: Text('ใช้ช่วงนี้',
                        style: _t(15.0,
                            color: Colors.white, weight: FontWeight.w700)),
                  ),
                ]),
              ]),
        );
      }),
    );
  }

  /// จุดวันบนเส้นทางสรุปวันพัก: เหรียญ + ป้ายเล็ก + วันที่ (bad = แดง) · แตะ = แก้วันนั้น
  Widget _mcDateNode(IconData icon, String cap, String date, bool bad,
          VoidCallback onTap) =>
      Expanded(
        child: _Press(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Column(children: [
              _McGIcon(icon, on: !bad),
              const SizedBox(height: 6.0),
              Text(cap, style: _t(12.0, color: _ink2, weight: FontWeight.w500)),
              Text(date,
                  maxLines: 1,
                  style: _t(15.0,
                      color: bad ? _red : _inkTitle, weight: FontWeight.w700)),
            ]),
          ),
        ),
      );

  /// การวินิจฉัยของการมาครั้งนี้ (ข้อความ → รหัส ICD-10) ที่แพทย์บันทึกในขั้นวินิจฉัย
  /// (Diagnosis Text + รหัสที่ผูกไว้ แบบการ์ดวินิจฉัยหน้าภาพรวม)
  /// ขั้นวินิจฉัยยังว่าง = ใช้รายการในเวชระเบียนของเคสแทน (ไม่รวมสองแหล่ง กันรายการเกิน)
  Map<String, String?> _mcDxOptions(ErCase c) {
    final out = <String, String?>{};
    final st = [for (var i = 0; i < _steps.length; i++) i]
            .where(_isDxStep)
            .firstOrNull ??
        -1;
    if (st >= 0 && _speechHn == _caseP().hn && st < _filled.length) {
      final keep = _speechStep;
      _speechStep = st; // helper ของเมนูวินิจฉัยอ่านจากขั้นปัจจุบัน
      try {
        final items = _multiItems(_filled[st][_dxTextLabel]);
        final icd = _multiItems(_filled[st][_icd10Label], icd: true);
        final icdCodes = _icd10Codes();
        final src = _icdSrcMap();
        final by = _byMap(_dxTextLabel), at = _atMap(_dxTextLabel);
        for (final t in items) {
          String? code;
          var type = '1';
          for (final (i, e) in icd.indexed) {
            if (src[e] == t) {
              code = _icdRowSplit(e, icdCodes).$1;
              type = _diagTypeOf(icd, i);
              break;
            }
          }
          out[t] = code;
          // ผู้วินิจฉัย เวลา ประเภท (แสดงแถวแบบรายการ Diagnosis Text)
          _mcDxMeta[t] = (
            [by[t] ?? '', if (at[t] case final x?) _clock(x)]
                .where((e) => e.isNotEmpty)
                .join('  '),
            type
          );
        }
      } finally {
        _speechStep = keep;
      }
    }
    if (out.isEmpty) {
      for (final x in c.dx) {
        out[x.text] = x.icd10;
      }
    }
    return out;
  }

  /// แถวการวินิจฉัยแบบรายการ Diagnosis Text ของขั้นวินิจฉัย:
  /// ชื่อโรค (2 บรรทัด) · ผู้วินิจฉัย + เวลา · ดินสอขวา · ใต้แถว = ป้ายรหัส ICD-10 + ประเภท
  /// ยังว่าง = แถวว่างแบบแถวอื่นในฟอร์ม
  Widget _mcDxRow(_McDraft d, VoidCallback edit, {bool first = true}) {
    final dx = d.dx.text.trim();
    if (dx.isEmpty) {
      return _mcRow(Icons.assignment_rounded, 'การวินิจฉัย', null, edit,
          must: true, first: first);
    }
    final meta = _mcDxMeta[dx];
    final row = _gListRow(
      first: first,
      inset: 8.0,
      titleLines: 2,
      title: dx,
      sub: meta == null || meta.$1.isEmpty ? 'การวินิจฉัย' : meta.$1,
      onTap: edit,
      trail: IconButton(
        onPressed: edit,
        tooltip: 'แก้รายการนี้',
        iconSize: 20.0,
        constraints: const BoxConstraints(minWidth: 40.0, minHeight: 40.0),
        icon: const Icon(Icons.edit_outlined, color: _ink3),
      ),
    );
    final code = d.dxCode;
    if (code == null) return row;
    // ป้ายรหัส: พื้นเทาจาง · เหรียญประเภท + รหัส + ชื่อประเภท (ชุดเดียวกับขั้นวินิจฉัย)
    final t = meta?.$2 ?? '1';
    final tName = _diagTypes
        .firstWhere((x) => x.$1 == t, orElse: () => _diagTypes.first)
        .$2;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      row,
      Transform.translate(
        offset: const Offset(0.0, -6.0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8.0, 0.0, 8.0, 6.0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.fromLTRB(4.0, 4.0, 12.0, 4.0),
              decoration: const ShapeDecoration(
                  color: Color(0xFFF1F3F4), shape: StadiumBorder()),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _typeDot(t, 20.0),
                const SizedBox(width: 6.0),
                Text(code,
                    style: _num(13.0, color: _blue, weight: FontWeight.w700)),
                const SizedBox(width: 6.0),
                Text(tName,
                    style: _t(12.0, color: _ink2, weight: FontWeight.w500)),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }

  // ---- หน้า 3: วินิจฉัยและคำแนะนำ
  /// มือถือ หน้าการตรวจและวินิจฉัย (ผู้ใช้ 2026-12-18 "cognitive load"): การ์ดเดียว แถวละช่อง
  /// ไม่มีปุ่มก้อน "ใช้ข้อมูลจาก…" (หน้าพิมพ์ของแต่ละช่องมีปุ่มดึงจากเวชระเบียน/การวินิจฉัยอยู่แล้ว)
  /// รหัส ICD-10 บนใบ = แถวสวิตช์ (มีรหัสเท่านั้น) แทนปุ่มรอยเว้า
  List<Widget> _mcPageExamPhone(_McDraft d, ErCase c) {
    final cc = c.cc.trim();
    final codes = _mcDxOptions(c);
    void editAdvice() => _mcEditText(
        d.advice, 'ความเห็นและข้อแนะนำ', 'เช่น ควรพักรักษาตัว และมาตรวจตามนัด',
        chips: _mcAdviceChips);
    return [
      _mcCardOf('การตรวจและวินิจฉัย', '', const SizedBox.shrink(), [
        _mcRow(
            Icons.sick_rounded,
            'อาการที่ตรวจพบ',
            d.symptoms.text,
            () => _mcEditText(
                d.symptoms, 'อาการที่ตรวจพบ', 'เช่น ไอ มีไข้ อ่อนเพลีย',
                fromRecord: cc),
            must: true,
            first: true,
            empty: 'ยังไม่ได้กรอก'),
        _mcDxRow(
            d,
            () => _mcEditText(d.dx, 'การวินิจฉัย',
                'เลือกจากรายการวินิจฉัยของผู้ป่วย หรือพิมพ์เอง',
                fromRecord: codes.isEmpty ? '' : codes.keys.first,
                recordLabel: 'จากการวินิจฉัย',
                recordIcon: Icons.assignment_rounded,
                replace: true,
                onEdit: () => d.dxCode = codes[d.dx.text]),
            first: false),
        if (d.dxCode != null)
          _gListRow(
            first: false,
            inset: 8.0,
            lead: _McGIcon(Icons.tag_rounded, on: !d.thaiName),
            title: 'แสดงรหัส ICD-10 บนใบ',
            sub: d.thaiName ? 'แสดงเฉพาะชื่อโรค' : 'แสดงชื่อโรคและรหัส',
            onTap: () => setState(() => d.thaiName = !d.thaiName),
            trail: Switch(
              value: !d.thaiName,
              activeTrackColor: _blue,
              onChanged: (v) => setState(() => d.thaiName = !v),
            ),
          ),
        _mcRow(Icons.chat_bubble_rounded, 'ความเห็นของแพทย์', d.advice.text,
            editAdvice,
            empty: 'คำแนะนำที่จะพิมพ์บนใบ'),
        if (d.note.text.trim().isNotEmpty)
          _mcRow(
              Icons.sticky_note_2_rounded,
              'หมายเหตุ',
              d.note.text,
              () => _mcEditText(
                  d.note, 'หมายเหตุ', 'รายละเอียดที่ต้องการแสดงในใบรับรอง'),
              empty: 'ยังไม่ได้กรอก'),
      ]),
    ];
  }

  List<Widget> _mcPageDx(_McDraft d, ErCase c) {
    final codes = _mcDxOptions(c);
    // ใช้ข้อมูลจากการวินิจฉัย: รายการเดียว = เติมเลย · หลายรายการ = เลือกจาก sheet
    void useDx(String v) {
      d.dx.text = v;
      d.dxCode = codes[v];
    }

    return [
      // มุมขวาล่างเว้า = ปุ่มใส่/เอารหัส ICD-10 ออกจากใบ (มีรหัสเท่านั้น · แบบการ์ดอาการสำคัญ)
      _mcCardOf(
          'การวินิจฉัย',
          'เลือกจากรายการของผู้ป่วย\nหรือพิมพ์เอง',
          notch: d.dxCode == null
              ? null
              : (
                  d.thaiName ? Icons.add_rounded : Icons.remove_rounded,
                  d.thaiName ? 'ใส่รหัส ICD-10' : 'เอารหัสออก',
                  () => setState(() => d.thaiName = !d.thaiName)
                ),
          _mcArt('assets/images/er_dx_doctor_t.png'),
          [
            // ปุ่มเดียว (แบบการ์ดอาการ): ดึงข้อความวินิจฉัย + ICD-10 จากขั้นวินิจฉัย/เวชระเบียน
            _mcTile(
                Icons.assignment_rounded,
                'ใช้ข้อมูลจากการวินิจฉัย',
                codes.isEmpty
                    ? null
                    : codes.length == 1
                        ? () => setState(() => useDx(codes.keys.first))
                        : () => _mcPick('การวินิจฉัย', codes.keys.toList(),
                            () => d.dx.text.isEmpty ? null : d.dx.text, useDx)),
            _mcDxRow(
                d,
                // หน้าพิมพ์มีปุ่ม "จากการวินิจฉัย" ขวาหัวข้อ (แทนทั้งช่อง) · รหัสผูกตามข้อความที่ตรงกัน
                () => _mcEditText(d.dx, 'การวินิจฉัย',
                    'เลือกจากรายการวินิจฉัยของผู้ป่วย หรือพิมพ์เอง',
                    fromRecord: codes.isEmpty ? '' : codes.keys.first,
                    recordLabel: 'จากการวินิจฉัย',
                    recordIcon: Icons.assignment_rounded,
                    replace: true,
                    onEdit: () => d.dxCode = codes[d.dx.text])),
          ]),
      _mcCardOf('ความเห็นของแพทย์', 'คำแนะนำและหมายเหตุที่จะพิมพ์บนใบ',
          const SizedBox.shrink(), [
        // ปุ่มเดียว: เปิดหน้าพิมพ์ (มีไมค์ + คำที่ใช้บ่อยใต้ช่องพิมพ์)
        _mcTile(
            Icons.add_comment_rounded,
            'เพิ่มความเห็นแพทย์',
            () => _mcEditText(d.advice, 'ความเห็นและข้อแนะนำ',
                'เช่น ควรพักรักษาตัว และมาตรวจตามนัด',
                chips: _mcAdviceChips)),
        // แถวแสดงเฉพาะเมื่อกรอกแล้ว (แตะ = แก้) · ยังว่าง = มีแค่ปุ่มเพิ่มความเห็น
        if (d.advice.text.trim().isNotEmpty)
          _mcRow(
              Icons.chat_bubble_rounded,
              'ความเห็นและข้อแนะนำ',
              d.advice.text,
              () => _mcEditText(d.advice, 'ความเห็นและข้อแนะนำ',
                  'เช่น ควรพักรักษาตัว และมาตรวจตามนัด',
                  chips: _mcAdviceChips),
              first: true,
              empty: 'ยังไม่ได้กรอก'),
        if (d.note.text.trim().isNotEmpty)
          _mcRow(
              Icons.sticky_note_2_rounded,
              'หมายเหตุ',
              d.note.text,
              () => _mcEditText(
                  d.note, 'หมายเหตุ', 'รายละเอียดที่ต้องการแสดงในใบรับรอง'),
              empty: 'ยังไม่ได้กรอก'),
      ]),
    ];
  }

  // ---- หน้าสรุป: ตัวอย่างเอกสารตามที่กรอก + ยืนยันการรับรอง
  List<Widget> _mcPageSummary(_McDraft d) => [
        _mcCardOf('ยืนยันการรับรอง', 'ตรวจทานเอกสารด้านล่างก่อนออกใบ',
            const SizedBox.shrink(), [
          _gListRow(
            first: true,
            inset: 8.0,
            lead: _McGIcon(Icons.verified_rounded, on: d.certify),
            title: 'ขอรับรองว่าผู้ป่วยมารับการตรวจที่นี่จริง *',
            titleLines: 3,
            sub: d.editing == null
                ? 'จำเป็นก่อนออกใบรับรอง'
                : 'แก้ไขใบเลขที่ ${d.editing!.no}',
            onTap: () => setState(() => d.certify = !d.certify),
            trail: Checkbox(
              value: d.certify,
              activeColor: _blue,
              onChanged: (v) => setState(() => d.certify = v ?? false),
            ),
          ),
        ]),
        // ตัวอย่างเอกสารดูที่กระดาษแผงซ้าย (ไม่ซ้ำในแผงขวา)
        // มือถือ: ตัวอย่างใบอยู่ใต้ช่องยืนยัน แบบตัวดู PDF (ผู้ใช้ 2026-12-18 "ควร preview เป็น pdf")
        // กระดาษย่อจางล่าง + ปุ่ม "ดูเอกสาร" กว้างเต็ม (ชุดเดียวกับการ์ดใบที่ออกแล้ว) แตะ = แผ่นดูเอกสารพื้นเทา หนีบซูมได้
        if (_ptPhone)
          _mcCardOf('ตัวอย่างเอกสาร', '', const SizedBox.shrink(), [
            Builder(builder: (_) {
              final cert = d.toCert(d.editing?.no ?? _mcPreviewNo());
              return _mcPaperPeek(cert, () => _mcPreviewSheet(cert, d.certify),
                  stamped: d.certify, sample: true);
            }),
          ]),
      ];

  /// กระดาษย่อ (ส่วนบนของใบ จางลงล่าง) + ปุ่ม "ดูเอกสาร" กว้างเต็ม · แตะทั้งก้อน = onTap
  Widget _mcPaperPeek(_MedCert c, VoidCallback onTap,
          {bool stamped = true, bool sample = false}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: SizedBox(
          height: 176.0,
          child: Stack(children: [
            Positioned(
              left: 0.0,
              right: 0.0,
              top: 4.0,
              child: IgnorePointer(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                    stops: [0.0, 0.45, 1.0],
                  ).createShader(r),
                  child: SizedBox(
                    height: 172.0,
                    child: ClipRect(
                      child: FittedBox(
                        fit: BoxFit.fitWidth,
                        alignment: Alignment.topCenter,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(boxShadow: [
                            BoxShadow(
                                color: Color(0x1F000A2E),
                                blurRadius: 12.0,
                                offset: Offset(0.0, 2.0)),
                          ]),
                          child: _mcIllusPaper(c, const {},
                              stamped: stamped, sample: sample),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0.0,
              right: 0.0,
              bottom: 0.0,
              child: Container(
                height: 48.0,
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(100.0),
                  border:
                      Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x14000A2E),
                        blurRadius: 8.0,
                        offset: Offset(0.0, 2.0)),
                  ],
                ),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.visibility_outlined,
                      size: 20.0, color: _blue),
                  const SizedBox(width: 8.0),
                  Text('ดูเอกสาร',
                      style: _t(15.0, color: _blue, weight: FontWeight.w500)),
                ]),
              ),
            ),
          ]),
        ),
      );

  /// ตัวอย่างใบก่อนออกเป็นไฟล์ PDF จริง (ผู้ใช้ 2026-12-18 "pdf ไรยังกระดาษอยู่เลย")
  /// วาดกระดาษใบรับรองครั้งเดียวใต้ชั้นรอ → จับภาพ → ห่อเป็น PDF หน้าเดียว → ตัวดู PDF ชุดเดียวกับผล Lab (ErPdfView)
  /// หัว = ชื่อเอกสาร + ปิด · มีลายน้ำ "ตัวอย่าง" (ยังไม่ออกจริง)
  Future<void> _mcPreviewSheet(_MedCert c, bool stamped) {
    final paperKey = GlobalKey();
    Uint8List? pdf;
    var started = false;
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: _panel,
      barrierColor: Colors.black.withValues(alpha: 0.25),
      constraints: const BoxConstraints(maxWidth: 560.0),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      clipBehavior: Clip.antiAlias,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        if (!started) {
          started = true;
          // รอภาพในกระดาษ (ตรา ลายเซ็น) โหลดก่อนจับภาพ
          Future.delayed(const Duration(milliseconds: 400), () async {
            final ro = paperKey.currentContext?.findRenderObject()
                as RenderRepaintBoundary?;
            if (ro == null) return;
            final img = await ro.toImage(pixelRatio: 3.0);
            final raw =
                await img.toByteData(format: ui.ImageByteFormat.rawRgba);
            if (raw == null) return;
            final bytes =
                _mcPdfFromRgba(raw.buffer.asUint8List(), img.width, img.height);
            if (ctx.mounted) setS(() => pdf = bytes);
          });
        }
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.88,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 12.0, 8.0, 8.0),
              child: Row(children: [
                Expanded(
                  child: Text('ตัวอย่าง${c.type}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(18.0, color: _inkTitle)),
                ),
                IconButton(
                  tooltip: 'ปิด',
                  onPressed: () => Navigator.pop(ctx),
                  icon:
                      const Icon(Icons.close_rounded, color: _ink2, size: 22.0),
                ),
              ]),
            ),
            const Divider(height: 1.0, thickness: 1.0, color: _line),
            Expanded(
              child: pdf != null
                  ? ErPdfView(bytes: pdf)
                  : Stack(children: [
                      // กระดาษสำหรับจับภาพ (วาดจริงแต่ถูกชั้นรอทับ)
                      Positioned.fill(
                        child: FittedBox(
                          child: RepaintBoundary(
                            key: paperKey,
                            child: _mcIllusPaper(c, const {},
                                stamped: stamped, sample: true),
                          ),
                        ),
                      ),
                      const Positioned.fill(
                        child: ColoredBox(
                          color: Color(0xFFF1F3F4),
                          child: Center(
                            child: SizedBox.square(
                              dimension: 24.0,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: _blue),
                            ),
                          ),
                        ),
                      ),
                    ]),
            ),
          ]),
        );
      }),
    );
  }

  /// เลขที่ที่จะได้ (แสดงในตัวอย่าง ยังไม่นับจนกว่าจะออกจริง)
  String _mcPreviewNo() =>
      'MC${DateTime.now().year + 543}-${_mcSeq.toString().padLeft(4, '0')}';

  /// ต่อท้ายข้อความในช่อง (ไม่ซ้ำ)
  void _mcAppend(TextEditingController c, String t) {
    final cur = c.text.trim();
    if (cur.contains(t)) return;
    setState(() => c.text = cur.isEmpty ? t : '$cur $t');
  }

  void _mcIssue() {
    final d = _mcDraft;
    if (d == null || d.missing.isNotEmpty) return;
    final old = d.editing;
    // แก้ไข: คงเลขที่และผู้ออกเดิม · ออกใหม่: เลขที่ถัดไป + ผู้ออก = คนที่ login
    final c = d.toCert(old?.no ?? _mcNextNo());
    final cert = _MedCert(
      issuedBy: old?.issuedBy ?? ErSession.instance.user?.name ?? c.doctor,
      no: c.no,
      type: c.type,
      doctor: c.doctor,
      issued: c.issued,
      thaiName: c.thaiName,
      symptoms: c.symptoms,
      from: c.from,
      to: c.to,
      dx: c.dx,
      dxCode: c.dxCode,
      advice: c.advice,
      note: c.note,
      draft: false,
    );
    final list = _certsOf(d.hn);
    final at = old == null ? -1 : list.indexOf(old);
    // บันทึกสำเร็จแบบเดียวกับทุกขั้น (พื้นเขียวแผ่จากปุ่ม + หน้าสำเร็จ) ไม่ใช่ snackbar
    // ปิด = หุบแผง แผงซ้ายเปิดรายการใบรับรอง · "ดูที่บันทึก" = แผงซ้ายรายการใบรับรอง
    _wfSaveBurst(at >= 0 ? 'แก้ไขใบรับรองแพทย์' : 'ออกใบรับรองแพทย์',
        atFull: () => setState(() {
              if (at >= 0) {
                list[at] = cert;
              } else {
                list.add(cert);
              }
              _mcDraft = null;
            }),
        onClose: () {
          setState(() {
            _detailTab = _mcTab;
            _mcLiveOff = false;
          });
          _accPaneDrop();
          _closeSpeech();
        },
        onView: () => setState(() => _detailTab = _mcTab));
  }

  // ------------------------------------------------ ตัวอย่างเอกสาร

  Widget _mcPreviewCard(_MedCert c) => Container(
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: _panelSoft,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: _line, width: 0.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Text('ตัวอย่างเอกสาร',
                  style: _t(12.0, color: _inkTitle, weight: FontWeight.w700)),
              const SizedBox(width: 6.0),
              Text('อัปเดตขณะกรอก', style: _t(9.5, color: _ink3)),
              const Spacer(),
              _miniBtn(Icons.open_in_full_rounded, 'ขยาย', () => _mcView(c)),
            ]),
            const SizedBox(height: 8.0),
            Flexible(child: FittedBox(child: _mcPaper(c))),
          ],
        ),
      );

  /// หน้าเอกสาร A4 (420 × 594) · ช่องที่ยังไม่กรอกเป็นเส้นจุด
  /// focus = key ของบรรทัดการวินิจฉัย (ให้ภาพตัวอย่างซูมเข้าหาบรรทัดนี้)
  /// hi = ส่วนที่กำลังกรอก (ไฮไลต์พื้นฟ้าอ่อน): type intro sym rest dx advice note sign
  Widget _mcPaper(_MedCert c, {GlobalKey? focus, Set<String> hi = const {}}) {
    final p = _caseP();
    final ec = erCaseOf(p.hn);
    const dots = '……………………';
    TextSpan v(String s) => TextSpan(
        text: s.isEmpty ? dots : s,
        style: _t(9.5,
            color: s.isEmpty ? _g5 : _inkTitle, weight: FontWeight.w700));
    TextSpan k(String s) =>
        TextSpan(text: s, style: _t(9.5, color: _ink2, height: 1.9));
    Widget para(List<TextSpan> s) => Padding(
          padding: const EdgeInsets.only(bottom: 4.0),
          child: Text.rich(TextSpan(children: s)),
        );
    final bad = c.to.isBefore(c.from);
    Widget mark(String key, Widget child) =>
        Stack(clipBehavior: Clip.none, children: [
          // แถบไฮไลต์ด้านหลัง ล้นขอบข้อความเล็กน้อย (ไม่กินที่ เนื้อหาไม่ขยับ)
          Positioned(
            left: -6.0,
            right: -6.0,
            top: -1.0,
            bottom: 1.0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: hi.contains(key)
                    ? const Color(0xFFE2EAF8)
                    : const Color(0x00E2EAF8),
                borderRadius: BorderRadius.circular(4.0),
              ),
            ),
          ),
          child,
        ]);
    return Container(
      width: 420.0,
      height: 594.0,
      padding: const EdgeInsets.fromLTRB(30.0, 26.0, 30.0, 18.0),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line, width: 0.5),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF0B1B3F).withValues(alpha: 0.10),
              blurRadius: 14.0,
              offset: const Offset(0, 6)),
        ],
      ),
      child: Stack(children: [
        if (c.draft)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Transform.rotate(
                  angle: -0.5,
                  child: Text('แบบร่าง',
                      style: _t(64.0,
                          color: _blue.withValues(alpha: 0.05),
                          weight: FontWeight.w700)),
                ),
              ),
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 30.0,
                height: 30.0,
                decoration: BoxDecoration(
                  color: _blue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: const Icon(Icons.local_hospital_rounded,
                    size: 18.0, color: _blue),
              ),
            ),
            const SizedBox(height: 6.0),
            Center(
              child: Text('ใบรับรองแพทย์',
                  style: _t(15.0, color: _inkTitle, weight: FontWeight.w700)),
            ),
            mark(
                'type',
                Center(
                  child: Text(
                      c.type == _mcTypes.first ? 'Medical Certificate' : c.type,
                      style: _t(9.0, color: _ink3)),
                )),
            const SizedBox(height: 10.0),
            Container(height: 2.0, color: _blue.withValues(alpha: 0.6)),
            const SizedBox(height: 8.0),
            Row(children: [
              Text('เลขที่ ${c.no}',
                  style: _num(8.5, color: _ink3, weight: FontWeight.w600)),
              const Spacer(),
              Text('วันที่ ${_apptDate(c.issued)}',
                  style: _t(8.5, color: _ink3, weight: FontWeight.w600)),
            ]),
            const SizedBox(height: 12.0),
            mark(
                'intro',
                para([
                  k('ข้าพเจ้า '),
                  v(c.doctor),
                  k(' แพทย์ผู้ประกอบวิชาชีพเวชกรรม ได้ทำการตรวจร่างกาย '),
                  v(p.name),
                  k(' อายุ '),
                  v(ec.ageText),
                  k(' HN '),
                  v(p.hn),
                  k(' เมื่อวันที่ '),
                  v(_apptDate(c.issued)),
                ])),
            mark('sym', para([k('อาการที่ตรวจพบ : '), v(c.symptoms)])),
            mark(
                'dx',
                KeyedSubtree(
                    key: focus,
                    child: para([k('การวินิจฉัย : '), v(c.dxShown)]))),
            mark('advice', para([k('ความเห็นของแพทย์ : '), v(c.advice)])),
            mark(
                'rest',
                para([
                  k('สมควรพักรักษาตัวเป็นเวลา '),
                  v(bad ? '' : '${c.days}'),
                  k(' วัน ตั้งแต่วันที่ '),
                  v(_apptDate(c.from)),
                  k(' ถึงวันที่ '),
                  v(_apptDate(c.to)),
                ])),
            if (c.note.isNotEmpty || hi.contains('note'))
              mark('note', para([k('หมายเหตุ : '), v(c.note)])),
            const Spacer(),
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 190.0,
                child: mark(
                    'sign',
                    Column(children: [
                      Text('ลงชื่อ …………………………………',
                          style: _t(9.0, color: _ink2)),
                      const SizedBox(height: 4.0),
                      Text('( ${c.doctor.isEmpty ? dots : c.doctor} )',
                          textAlign: TextAlign.center,
                          style: _t(9.0,
                              color: _inkTitle, weight: FontWeight.w600)),
                      Text('แพทย์ผู้ตรวจ', style: _t(8.5, color: _ink3)),
                      Text('เลขที่ใบอนุญาตประกอบวิชาชีพ ว. …………',
                          style: _t(8.0, color: _ink3)),
                    ])),
              ),
            ),
            const SizedBox(height: 14.0),
            Container(height: 1.0, color: _line),
            const SizedBox(height: 4.0),
            Text('ออกโดยระบบ HOSxP Plus · ห้องฉุกเฉิน',
                style: _t(7.5, color: _ink3)),
          ],
        ),
      ]),
    );
  }
}

/// ไอคอนนำแถวของฟอร์มใบรับรอง: Material filled สองโทนแบบ Google (ref Figma 1205-336)
/// ครึ่งบนซ้ายสว่าง ครึ่งล่างขวาเข้ม แบ่งตามแนวทแยง (แสงจากซ้ายบน) บนพื้นวงกลมสีอ่อน
/// มีค่าแล้ว = โทนน้ำเงิน Google · ยังว่าง = โทนเทา · [alert] = โทนแดง (ค่าผิดปกติ)
/// [size] = เส้นผ่านศูนย์กลางวง (ไอคอนกับแผ่นรองขาวย่อ/ขยายตามสัดส่วน)
class _McGIcon extends StatelessWidget {
  const _McGIcon(this.icon,
      {this.on = false,
      this.alert = false,
      this.size = 40.0,
      this.navy = false,
      this.backing = true,
      this.frame = true,
      this.white = false});

  final IconData icon;
  final bool on, alert;
  final double size;

  /// ชุดสีกรอบไอคอนกลางของแอป (กฎกรอบไอคอน): กรอบ #DBE5FC · สัญลักษณ์กรมท่าสองโทน
  final bool navy;

  /// false = ไม่รองแผ่นขาว ช่องโปร่งในไอคอนเห็นสีวงกลม (แถบเมนูมือถือ: ขาวโผล่ไม่สื่อความหมาย)
  final bool backing;

  /// false = ไม่มีวงกลมรอง (แถบเมนูมือถือ: ช่องที่ไม่ได้เลือกไม่มีวงเทา)
  final bool frame;

  /// true = สองโทนขาว (ไอคอนบนพื้นกรมท่า เช่นแท็บที่เลือกในรางซ้าย tablet) · ไม่มีวง
  final bool white;

  /// ไอคอนที่ไม่มีเส้นข้างใน (ไม่ต้องรองพื้นขาว กันขาวโผล่ตามช่องว่างรอบรูป)
  /// (List ไม่ใช่ Set: IconData ไม่มี primitive equality ใช้ใน const Set ไม่ได้)
  static const _solid = [
    Icons.person_rounded,
    Icons.chat_bubble_rounded,
    Icons.person_add_alt_1_rounded,
    // ลูกศรออกจากกรอบประตู: ช่องว่างกลางไอคอนกว้าง แผ่นขาวโผล่เป็นสี่เหลี่ยม (แถบเมนูมือถือ 2026-12-04)
    Icons.logout_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    // สีจาก Figma (Selection colors): สว่าง 4385F3 · เข้ม 1967D3 · พื้น D2E3FD
    // ผิดปกติ: แดงชุดเดียวกัน (สว่าง EA4335 · เข้ม C5221F · พื้น FCE8E6)
    final light = white
        ? const Color(0xFFD3D8E4)
        : navy
            ? const Color(0xFF5A69B4)
            : alert
                ? const Color(0xFFEA4335)
                : on
                    ? const Color(0xFF4385F3)
                    : _g5;
    final dark = white
        ? Colors.white
        : navy
            ? const Color(0xFF2B3F96)
            : alert
                ? const Color(0xFFC5221F)
                : on
                    ? const Color(0xFF1967D3)
                    : const Color(0xFF80868B);
    final k = size / 40.0;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: !frame || white
            ? null
            : navy
                ? const Color(0xFFDBE5FC)
                : alert
                    ? const Color(0xFFFCE8E6)
                    : on
                        ? const Color(0xFFD2E3FD)
                        : const Color(0xFFF1F3F4),
      ),
      // เส้นข้างในไอคอน (ช่องโปร่งของ filled icon) = ขาว: แผ่นขาวรองใต้กลางไอคอน
      child: Stack(alignment: Alignment.center, children: [
        if (backing && !_solid.contains(icon))
          Container(
            width: 12.0 * k,
            height: 12.0 * k,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(2.0 * k),
            ),
          ),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [light, light, dark, dark],
            stops: const [0.0, 0.5, 0.5, 1.0],
          ).createShader(r),
          child: Icon(icon, size: 24.0 * k, color: Colors.white),
        ),
      ]),
    );
  }
}

/// ไอคอน "ชื่อโรค" (Figma 1205-390): เอกสารขาวมุมพับ หัวเข้ม + 2 บรรทัด (skeleton) · เหรียญเชื้อโรคมุมขวาล่าง
/// วาดด้วยโค้ด (ไม่ใช้ไฟล์ภาพ hot reload ได้) · off = โทนเทา
class _McDiseaseIcon extends StatelessWidget {
  const _McDiseaseIcon({this.on = true});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final ink = on ? const Color(0xFF165CD1) : const Color(0xFF80868B);
    final soft = on ? const Color(0xFF90B9F3) : const Color(0xFFC4C7C5);
    return Container(
      width: 40.0,
      height: 40.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? const Color(0xFFD2E3FD) : const Color(0xFFF1F3F4),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        // ขนาด/ตำแหน่งเท่าเอกสารของ Icons.description_rounded 24 ในวง 40 (16×20 กลางวง)
        Positioned(
          left: 12.0,
          top: 10.0,
          width: 16.0,
          height: 20.0,
          child: CustomPaint(painter: _McDocPainter(soft)),
        ),
        // หัวเอกสาร = แถบหนาสีเข้ม (skeleton แทนคำว่า "ชื่อโรค") · ตามด้วย 2 บรรทัดสีอ่อน
        Positioned(
          left: 14.0,
          top: 14.0,
          child: Container(
            width: 8.0,
            height: 2.5,
            decoration: BoxDecoration(
                color: ink, borderRadius: BorderRadius.circular(1.25)),
          ),
        ),
        for (final (y, w) in const [(19.0, 7.0), (22.0, 5.0)])
          Positioned(
            left: 14.0,
            top: y,
            child: Container(
              width: w,
              height: 1.5,
              decoration: BoxDecoration(
                  color: soft, borderRadius: BorderRadius.circular(0.75)),
            ),
          ),
        Positioned(
          right: 6.0,
          bottom: 7.0,
          child: Container(
            width: 14.0,
            height: 14.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? const Color(0xFF0B52D0) : const Color(0xFF80868B),
            ),
            child: const Icon(Icons.coronavirus_rounded,
                size: 10.5, color: Colors.white),
          ),
        ),
      ]),
    );
  }
}

/// แผ่นเอกสารขาวมุมขวาบนพับ (พับ = สีอ่อนของไอคอน)
class _McDocPainter extends CustomPainter {
  const _McDocPainter(this.fold);

  final Color fold;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, f = w * 0.34, r = 2.0;
    final body = Path()
      ..moveTo(r, 0)
      ..lineTo(w - f, 0)
      ..lineTo(w, f)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFFAFBFD));
    final ear = Path()
      ..moveTo(w - f, 0)
      ..lineTo(w, f)
      ..lineTo(w - f, f)
      ..close();
    canvas.drawPath(ear, Paint()..color = fold);
  }

  @override
  bool shouldRepaint(_McDocPainter old) => old.fold != fold;
}

/// ตัวอย่างเอกสาร: เปิดครั้งแรก = กระดาษเต็มแผ่นจางเข้า → ค้าง → ซูมนุ่ม ๆ ไปบรรทัด focus → ไฮไลต์
/// replay เปลี่ยน (เลือกแบบใหม่) = ไฮไลต์จางเข้าใหม่อย่างเดียว · กระดาษ 420×594
class _McPaperFocus extends StatefulWidget {
  const _McPaperFocus(
      {required this.paper, required this.focus, required this.replay});

  final Widget paper;
  final GlobalKey focus;
  final Object replay;

  @override
  State<_McPaperFocus> createState() => _McPaperFocusState();
}

class _McPaperFocusState extends State<_McPaperFocus>
    with TickerProviderStateMixin {
  static const _pw = 420.0, _ph = 594.0, _vh = 280.0;
  // ช่วงบรรทัดยืดหดหลังเปลี่ยนแบบ: วัดตำแหน่งทุกเฟรม กล้องเลื่อนตามต่อเนื่อง
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360))
    ..addListener(_measure);
  // story ตอนเปิด เริ่มหลัง sheet เลื่อนขึ้นเสร็จ (ไม่งั้นเล่นระหว่าง sheet กำลังเข้า มองไม่เห็น)
  late final AnimationController _in = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1900));
  final _paperKey = GlobalKey();
  Rect _line = const Rect.fromLTWH(36.0, 300.0, 348.0, 24.0);

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 380), () {
      if (mounted) _in.forward();
    });
    _play();
  }

  @override
  void didUpdateWidget(_McPaperFocus old) {
    super.didUpdateWidget(old);
    if (old.replay != widget.replay) _play();
  }

  /// ตำแหน่งบรรทัด focus ในพิกัดกระดาษ
  void _measure() {
    final rb = widget.focus.currentContext?.findRenderObject() as RenderBox?;
    final pb = _paperKey.currentContext?.findRenderObject() as RenderBox?;
    if (rb == null || pb == null || !rb.attached || !pb.attached) return;
    if (!rb.hasSize) return;
    final r = rb.localToGlobal(Offset.zero, ancestor: pb) & rb.size;
    if (r != _line && mounted) setState(() => _line = r);
  }

  void _play() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measure();
      _c.forward(from: 0.0);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        // ทั้งแผ่นพอดีกรอบ (เผื่อแผ่นซ้อนด้านหลัง) → กระดาษกว้างพอดีกรอบ บรรทัด focus กลางกรอบ
        final fit = math.min(w / _pw, _vh / _ph) * 0.9;
        final zoom = (w - 40.0) / _pw;
        // กระดาษล้นเกินกรอบได้ แล้วจางหายที่ขอบ: บนน้อย (ไม่ทับหัว sheet) ล่างมาก (ใต้ปุ่มตัวเลือก)
        const eT = 20.0, eB = 64.0, h = _vh + eT + eB;
        return SizedBox(
          width: w,
          height: _vh,
          child: OverflowBox(
            maxHeight: h,
            minHeight: h,
            // วางให้ขอบบนของพื้นที่ล้นอยู่ที่ -eT
            alignment: const Alignment(0.0, 2 * eT / (eT + eB) - 1),
            // ขอบบน/ล่างที่กระดาษเลยกรอบ = จางหาย (ไม่ใช่เส้นตัดแข็ง)
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x00FFFFFF),
                  Colors.white,
                  Colors.white,
                  Color(0x00FFFFFF)
                ],
                stops: [0.0, 0.12, 0.7, 1.0],
              ).createShader(r),
              child: AnimatedBuilder(
                animation: Listenable.merge([_c, _in]),
                builder: (context, child) {
                  // 0–0.2 จางเข้าทั้งแผ่น · 0.2–0.45 ค้าง · 0.45–0.85 ซูมเข้าบรรทัด focus
                  final t = _in.value;
                  final up =
                      Curves.easeOut.transform((t / 0.2).clamp(0.0, 1.0));
                  final k = Curves.easeInOutCubic
                      .transform(((t - 0.45) / 0.4).clamp(0.0, 1.0));
                  final s = fit + (zoom - fit) * k;
                  final cy = _ph / 2 + (_line.center.dy - _ph / 2) * k;
                  final dx = w / 2 - _pw / 2 * s;
                  final dy = eT + _vh / 2 - cy * s + 16.0 * (1 - up);
                  return Opacity(
                    opacity: up,
                    child: Stack(clipBehavior: Clip.hardEdge, children: [
                      Positioned(
                        left: dx,
                        top: dy,
                        width: _pw,
                        height: _ph,
                        child: Transform.scale(
                            scale: s,
                            alignment: Alignment.topLeft,
                            child: child),
                      ),
                    ]),
                  );
                },
                child: KeyedSubtree(key: _paperKey, child: widget.paper),
              ),
            ),
          ),
        );
      });
}

/// เนื้อกระดาษ: เม็ดละเอียดจาง ๆ (สุ่มแบบตายตัว) + ขอบบน/ซ้ายสว่างบาง (สันกระดาษรับแสง)
class _McPaperGrain extends CustomPainter {
  const _McPaperGrain();

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(7);
    final dark = Paint()..color = const Color(0x0F5A4A30);
    final lite = Paint()..color = const Color(0x22FFFFFF);
    for (var i = 0; i < 1400; i++) {
      final o =
          Offset(r.nextDouble() * size.width, r.nextDouble() * size.height);
      canvas.drawCircle(o, 0.35 + r.nextDouble() * 0.5, i.isEven ? dark : lite);
    }
    // เส้นใยสั้น ๆ ประปราย
    final fiber = Paint()
      ..color = const Color(0x0A5A4A30)
      ..strokeWidth = 0.6;
    for (var i = 0; i < 90; i++) {
      final o =
          Offset(r.nextDouble() * size.width, r.nextDouble() * size.height);
      final a = r.nextDouble() * math.pi;
      final l = 3.0 + r.nextDouble() * 6.0;
      canvas.drawLine(o, o + Offset(math.cos(a), math.sin(a)) * l, fiber);
    }
    // สันกระดาษรับแสง (บน + ซ้าย)
    final edge = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = 1.2;
    canvas.drawLine(const Offset(2, 0.8), Offset(size.width - 2, 0.8), edge);
    canvas.drawLine(const Offset(0.8, 2), Offset(0.8, size.height - 2), edge);
  }

  @override
  bool shouldRepaint(_McPaperGrain old) => false;
}

/// รูปทรงกระดาษอ่อน: ขอบบนโก่งขึ้นนิด · ขอบข้าง/ล่างโค้งเบา · มุมขวาบนตัดเฉียง (ส่วนที่พับ)
class _McPaperShape extends CustomClipper<Path> {
  const _McPaperShape();

  static Path outline(Size s) {
    final w = s.width, h = s.height;
    return Path()
      ..moveTo(0, 2)
      // ไม่มีรอยพับ/ม้วนมุม (ผู้ใช้ไม่เอา) · ขอบบนโก่งนิด
      ..quadraticBezierTo(w * 0.5, -4, w, 3)
      ..quadraticBezierTo(w + 3, h * 0.55, w - 1, h - 3)
      ..quadraticBezierTo(w * 0.45, h + 4, 2, h - 3)
      ..quadraticBezierTo(-3, h * 0.5, 0, 2)
      ..close();
  }

  @override
  Path getClip(Size size) => outline(size);

  @override
  bool shouldReclip(_McPaperShape old) => false;
}

/// ความอ่อนของกระดาษ: ขอบล่างหม่นนิด · เส้นขอบตามรูปทรง
/// · มุมขวาบนพับลง เห็นด้านหลังกระดาษ + เงาใต้รอยพับ
class _McPaperBend extends CustomPainter {
  const _McPaperBend();

  @override
  void paint(Canvas canvas, Size size) {
    final shape = _McPaperShape.outline(size);
    canvas.save();
    canvas.clipPath(shape);
    // ขอบล่างหม่นลงนิด (กระดาษโค้งลง)
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0x00000000), Color(0x0F3A2A10)],
            stops: [0.0, 0.75, 1.0],
          ).createShader(Offset.zero & size));
    canvas.restore();
    canvas.drawPath(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = const Color(0x22000000));
  }

  @override
  bool shouldRepaint(_McPaperBend old) => false;
}

/// กล้องของกระดาษแผงซ้าย: focus ว่าง = เห็นทั้งแผ่นวางเอียง (มิติแบบภาพประกอบ)
/// มี focus = ซูมให้ส่วนนั้นพอดีกรอบ + กระดาษค่อย ๆ ตั้งตรง (อ่านง่าย) · เปลี่ยน focus = เลื่อนนุ่ม ๆ
/// ขอบบน/ล่างที่กระดาษเลยกรอบ = จางหาย
class _McPaperCam extends StatefulWidget {
  const _McPaperCam(
      {required this.focus, required this.child, this.straight = false});

  final List<GlobalKey> focus;

  /// ไม่มี focus แต่ให้กระดาษตั้งตรงทั้งแผ่น (ขั้นสรุป: ตรวจทานก่อนออกใบ)
  final bool straight;
  final Widget child;

  @override
  State<_McPaperCam> createState() => _McPaperCamState();
}

class _McPaperCamState extends State<_McPaperCam> {
  static const _pw = 420.0, _ph = 594.0;
  final _paperKey = GlobalKey();
  Rect? _target;

  // story ตอนปรากฏ: ทั้งแผ่นวางเอียงจางเข้า + เลื่อนขึ้น → ค้างให้เห็นทั้งแผ่น → กล้องซูมไปส่วนที่กรอก
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    // วัดส่วน focus หลังวาด (พิกัดกระดาษ) · เปลี่ยน = เลื่อนกล้อง
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pb = _paperKey.currentContext?.findRenderObject() as RenderBox?;
      Rect? u;
      for (final k in widget.focus) {
        final rb = k.currentContext?.findRenderObject() as RenderBox?;
        if (pb == null || rb == null || !rb.attached || !rb.hasSize) continue;
        final r = rb.localToGlobal(Offset.zero, ancestor: pb) & rb.size;
        u = u == null ? r : u.expandToInclude(r);
      }
      // เผื่อที่รอบส่วนที่โฟกัส (ไม่อัดชิดขอบกรอบ)
      final t = u?.inflate(40.0);
      if (t != _target) setState(() => _target = t);
    });
    final target = _ready ? _target : null;
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      // ทั้งแผ่น (เผื่อแผ่นซ้อน + มุมเอียง)
      // ทั้งแผ่นพอดีกรอบ (เผื่อเงา + มุมเอียงตอนเปิด)
      final fit = math.min(w / _pw, h / _ph) * 0.9;
      const full = Rect.fromLTWH(0, 0, _pw, _ph);
      return TweenAnimationBuilder<double>(
        // ปรากฏครั้งเดียวตอนเปิดแผง: จางเข้า + เลื่อนขึ้นนิด
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, a, child) => Opacity(
          opacity: a,
          child: Transform.translate(
              offset: Offset(0.0, 28.0 * (1 - a)), child: child),
        ),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // เห็นทั้งแผ่นแล้ว ไม่จางขอบ
            colors: [Colors.white, Colors.white],
          ).createShader(r),
          child: ClipRect(
            // ตั้งตรงแยกจากระดับซูม: มี focus = ตรงเต็มที่ · ไม่มี = เอียงแบบภาพประกอบ
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                  end: target != null || (widget.straight && _ready)
                      ? 1.0
                      : 0.0),
              duration: const Duration(milliseconds: 720),
              curve: Curves.easeInOutCubic,
              builder: (context, k, child) => TweenAnimationBuilder<Rect?>(
                tween: RectTween(end: target ?? full),
                duration: const Duration(milliseconds: 720),
                curve: Curves.easeInOutCubic,
                child: child,
                builder: (context, r, child) {
                  final rect = r ?? full;
                  // ซูมสุด = กระดาษกว้างพอดีกรอบ เว้นขอบ (ขอบซ้ายขวาไม่หลุด ไม่อัดแน่น)
                  final maxS = math.max(fit, (w - 56.0) / _pw);
                  final s = math
                      .min(w / rect.width, h / rect.height)
                      .clamp(fit, maxS);
                  final dx = w / 2 - rect.center.dx * s;
                  // วางสูงกว่ากลางกรอบเล็กน้อย (กระดาษขยับขึ้น ชิดหัวหน้า)
                  // ซูมเข้า = สูงกว่ากลางกรอบ (ชิดหัวหน้า) · ทั้งแผ่น = กึ่งกลาง (ไม่ตัดหัวกระดาษ)
                  // ระดับซูมจากขนาดกรอบที่ดูอยู่ (ทั้งแผ่น = 0) ไม่ใช่จากช่วงซูม (กรอบแคบ maxS ≈ fit หารแล้วเพี้ยน)
                  final zoomed =
                      ((full.height / rect.height - 1.0) / 1.5).clamp(0.0, 1.0);
                  final dy = h * (0.5 - 0.14 * zoomed) - rect.center.dy * s;
                  return Stack(clipBehavior: Clip.none, children: [
                    Positioned(
                      left: dx,
                      top: dy,
                      width: _pw,
                      height: _ph,
                      child: Transform.scale(
                        scale: s,
                        alignment: Alignment.topLeft,
                        child: Transform(
                          alignment: Alignment((rect.center.dx / _pw) * 2 - 1,
                              (rect.center.dy / _ph) * 2 - 1),
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0012)
                            ..rotateX(-0.45 * (1 - k))
                            ..rotateZ(0.16 * (1 - k)),
                          child: child,
                        ),
                      ),
                    ),
                  ]);
                },
              ),
              child: KeyedSubtree(key: _paperKey, child: widget.child),
            ),
          ),
        ),
      );
    });
  }
}

/// เงาใต้กระดาษตามรูปทรง _McPaperShape (drawShadow ไม่ใช้ blur filter)
class _McPaperShadow extends CustomPainter {
  const _McPaperShadow();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawShadow(_McPaperShape.outline(size).shift(const Offset(2, 5)),
        const Color(0x660B1B3F), 6.0, true);
  }

  @override
  bool shouldRepaint(_McPaperShadow old) => false;
}

/// ย่อหน้าบนกระดาษตัวอย่าง: ค่าที่กรอกเปลี่ยน = พิมพ์ค่าใหม่ทีละตัว (writing) + ไฮไลต์เขียวอ่อนหลังค่า
/// แล้วค่อย ๆ จางหาย ไม่มีกรอบ (กติกา diff: เพิ่ม/แก้ = เขียว + พิมพ์) · เปิดครั้งแรกไม่เล่น
class _McWritePara extends StatefulWidget {
  const _McWritePara(
      {required this.parts,
      required this.label,
      required this.value,
      required this.empty,
      required this.dots,
      this.maxLines});

  final List<(String, bool)> parts;
  final TextStyle label, value, empty;
  final String dots;

  /// จำกัดบรรทัดบนกระดาษ (เกิน = …) · null = ไม่จำกัด
  final int? maxLines;

  @override
  State<_McWritePara> createState() => _McWriteParaState();
}

class _McWriteParaState extends State<_McWritePara>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..value = 1.0;

  String _vals(_McWritePara w) => [
        for (final (t, isV) in w.parts)
          if (isV) t
      ].join('\u0001');

  @override
  void didUpdateWidget(_McWritePara old) {
    super.didUpdateWidget(old);
    if (_vals(old) != _vals(widget)) _c.forward(from: 0.0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          // พิมพ์ (0–0.45, easeOut ไหลนุ่ม) · ไฮไลต์เขียวอ่อนหลังค่าที่เปลี่ยน ค่อย ๆ จาง (0.55–1)
          final typed =
              Curves.easeOutCubic.transform((t / 0.45).clamp(0.0, 1.0));
          final glow = t >= 1.0
              ? 0.0
              : 1.0 -
                  Curves.easeInOut
                      .transform(((t - 0.55) / 0.45).clamp(0.0, 1.0));
          final total = [
            for (final (s, isV) in widget.parts)
              if (isV) s.length
          ].fold(0, (a, b) => a + b);
          var left = (total * typed).round();
          final hl = Paint()
            ..color = const Color(0xFF34A853).withValues(alpha: 0.16 * glow);
          final spans = <TextSpan>[];
          for (final (s, isV) in widget.parts) {
            if (!isV) {
              spans.add(TextSpan(text: s, style: widget.label));
            } else if (s.isEmpty) {
              spans.add(TextSpan(text: widget.dots, style: widget.empty));
            } else {
              final n = left.clamp(0, s.length);
              left -= n;
              // ตัวที่ยังไม่พิมพ์ = จองที่ไว้ (โปร่งใส) ย่อหน้าไม่กระตุกตอนพิมพ์
              spans.add(TextSpan(
                  text: s.substring(0, n),
                  style: glow > 0.0
                      ? widget.value.copyWith(background: hl)
                      : widget.value));
              if (n < s.length) {
                spans.add(TextSpan(
                    text: s.substring(n),
                    style:
                        widget.value.copyWith(color: const Color(0x00000000))));
              }
            }
          }
          return Text.rich(TextSpan(children: spans),
              maxLines: widget.maxLines,
              overflow: widget.maxLines == null
                  ? TextOverflow.clip
                  : TextOverflow.ellipsis);
        },
      );
}

/// ตราประทับโรงพยาบาลบนกระดาษตัวอย่าง: ยังไม่ยืนยัน = วงประจาง (ที่ประทับ)
/// ยืนยัน = หมึกค่อย ๆ ซึม: รอยหมึกปรากฏจากกลางออกไปขอบ (วงเปิดขอบนุ่ม) ตราไม่ขยับ
/// สีหมึกจางเข้าเต็มที่ตามการซึม · ยกเลิกติ๊ก = จางออก
class _McStamp extends StatelessWidget {
  const _McStamp({required this.on});

  final bool on;

  static const ink = Color(0xFF1967D3);

  Widget _impression() {
    final c = ink.withValues(alpha: 0.85);
    return Container(
      width: 72.0,
      height: 72.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: c, width: 3.0),
      ),
      child: Container(
        width: 58.0,
        height: 58.0,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: c, width: 1.2),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.local_hospital_rounded, size: 18.0, color: c),
          Text('รับรองแล้ว',
              style: TextStyle(
                  fontFamily: 'Sarabun',
                  fontFamilyFallback: _fontFb,
                  fontSize: 8.5,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: c)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 76.0,
        height: 76.0,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1.0 : 0.0),
          duration: Duration(milliseconds: on ? 1400 : 220),
          curve: on ? Curves.easeOutCubic : Curves.easeIn,
          builder: (context, t, child) =>
              Stack(alignment: Alignment.center, children: [
            // ที่ประทับ (ประ) · จางเมื่อหมึกซึม
            Opacity(
              opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
              child: const CustomPaint(
                  size: Size(70.0, 70.0), painter: _McDashRing()),
            ),
            if (t > 0.0)
              // หมึกซึม: มาสก์วงกลมขยายจากกลาง ขอบนุ่ม (ไม่ใช่ blur) + ความเข้มตามการซึม
              Opacity(
                opacity: (0.35 + 0.65 * t).clamp(0.0, 1.0),
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => RadialGradient(
                    colors: const [
                      Colors.white,
                      Colors.white,
                      Color(0x00FFFFFF)
                    ],
                    stops: [
                      0.0,
                      (t * 0.85).clamp(0.0, 1.0),
                      (t * 1.15).clamp(0.01, 1.0)
                    ],
                  ).createShader(r),
                  child: child,
                ),
              ),
          ]),
          child: Transform.rotate(angle: -0.21, child: _impression()),
        ),
      );
}

/// วงประบอกที่ประทับตรา
class _McDashRing extends CustomPainter {
  const _McDashRing();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 1.5;
    final p = Paint()
      ..color = const Color(0xFFB8C7DE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const n = 24;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      canvas.drawArc(
          Rect.fromCircle(center: c, radius: r), a, math.pi / n, false, p);
    }
  }

  @override
  bool shouldRepaint(_McDashRing old) => false;
}

/// เส้นจุดของบรรทัดแบบฟอร์ม
class _McDotLine extends CustomPainter {
  const _McDotLine();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF9AA0A6);
    for (var x = 0.0; x < size.width; x += 3.0) {
      canvas.drawCircle(Offset(x, 0.5), 0.45, p);
    }
  }

  @override
  bool shouldRepaint(_McDotLine old) => false;
}

/// ลายเซ็นจำลองแบบเขียนด้วยปากกาหมึกน้ำเงิน: เส้นตวัดต่อเนื่อง (ตัวแรกสูงมีห่วง + ตัวเล็กหยัก + ตวัดขีดใต้)
/// น้ำหนักเส้นไม่เท่ากันตามแรงกด (หนากลางเส้น บางที่ปลาย)
class _McSignature extends CustomPainter {
  const _McSignature();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final pts = <List<double>>[
      [0.10, 0.30, 0.20, 0.02, 0.22, 0.20],
      [0.24, 0.40, 0.12, 0.62, 0.16, 0.66],
      [0.22, 0.70, 0.28, 0.40, 0.33, 0.48],
      [0.37, 0.56, 0.36, 0.70, 0.41, 0.62],
      [0.46, 0.52, 0.47, 0.42, 0.51, 0.50],
      [0.55, 0.60, 0.56, 0.72, 0.61, 0.56],
      [0.65, 0.40, 0.70, 0.30, 0.72, 0.46],
      [0.74, 0.62, 0.80, 0.66, 0.86, 0.50],
      [0.92, 0.36, 0.98, 0.70, 0.80, 0.84],
      [0.60, 0.96, 0.30, 0.92, 0.14, 0.86],
    ];
    final path = Path()..moveTo(0.04 * w, 0.78 * h);
    for (final q in pts) {
      path.cubicTo(q[0] * w, q[1] * h, q[2] * w, q[3] * h, q[4] * w, q[5] * h);
    }
    const ink = Color(0xFF1F4FA8);
    for (final m in path.computeMetrics()) {
      const n = 120;
      for (var i = 0; i < n; i++) {
        final a = m.length * i / n, b = m.length * (i + 1) / n;
        // แรงกด: เริ่มบาง หนาขึ้นช่วงกลาง บางลงตอนตวัดท้าย
        final pr = math.sin(math.pi * (0.15 + 0.8 * i / n));
        canvas.drawPath(
            m.extractPath(a, b + 0.6),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeWidth = 0.7 + 1.5 * pr
              ..color = ink.withValues(alpha: 0.78 + 0.18 * pr));
      }
    }
    // จุดท้ายลายเซ็น
    canvas.drawCircle(Offset(0.93 * w, 0.22 * h), 1.3, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_McSignature old) => false;
}

/// วาดลายเส้นลายเซ็น (ปากกาหมึกน้ำเงิน) ย่อ/ขยายจากแผ่นเซ็น pad ให้พอดีกรอบ
class _ESigPainter extends CustomPainter {
  _ESigPainter(this.strokes, this.pad, {this.fit = true});

  final List<List<Offset>> strokes;
  final Size pad;

  /// true = ย่อขยายตามขอบเขตลายเส้น (แสดงบนเอกสาร) · false = พิกัดแผ่นเซ็นตรง ๆ (ขณะเซ็น)
  final bool fit;

  @override
  void paint(Canvas canvas, Size size) {
    if (pad.isEmpty || strokes.isEmpty) return;
    // ย่อขยายตามขอบเขตลายเส้นจริง (ไม่ใช่ทั้งแผ่นเซ็น) แล้ววางกึ่งกลางกรอบ
    // = ลายเซ็นเต็มกรอบเท่ากันทุกครั้ง ไม่เล็ก/เยื้องตามตำแหน่งที่เซ็นบนแผ่น
    var box = Offset.zero & pad;
    if (fit) {
      box = Rect.fromPoints(strokes.first.first, strokes.first.first);
      for (final st in strokes) {
        for (final o in st) {
          box = box.expandToInclude(Rect.fromPoints(o, o));
        }
      }
      box = box.inflate(3.0);
    }
    final k = math.min(size.width / box.width, size.height / box.height);
    canvas.save();
    canvas.translate((size.width - box.width * k) / 2 - box.left * k,
        (size.height - box.height * k) / 2 - box.top * k);
    canvas.scale(k);
    final p = Paint()
      ..color = const Color(0xFF1F4FA8)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.6 / k; // หนาเท่ากันบนกระดาษไม่ว่าย่อขยายเท่าไร
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(s.first, 0.8 / k, p..style = PaintingStyle.fill);
        p.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (var i = 1; i < s.length; i++) {
        final m = Offset.lerp(s[i - 1], s[i], 0.5)!;
        path.quadraticBezierTo(s[i - 1].dx, s[i - 1].dy, m.dx, m.dy);
      }
      path.lineTo(s.last.dx, s.last.dy);
      canvas.drawPath(path, p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ESigPainter old) => true;
}

/// แถบช่วงวัน + วงวันเริ่ม/สิ้นสุดบนตารางปฏิทิน 7 คอลัมน์ (แถวสูง 40)
/// s, e = ตำแหน่งในตาราง (ทศนิยม = ระหว่างเลื่อน) · นอกตาราง = ไม่วาดวง (แถบยังต่อถึงขอบ)
class _McRangePainter extends CustomPainter {
  const _McRangePainter(this.s, this.e, this.cells);

  final double s, e;
  final int cells;

  static const rowH = 40.0, band = 34.0;

  Offset _at(double idx, double cw) {
    // ระหว่างสองช่อง (ข้ามแถว) = เลื่อนตรงระหว่างจุดกลางสองช่อง
    final i0 = idx.floorToDouble(), t = idx - i0;
    Offset c(double i) =>
        Offset((i % 7) * cw + cw / 2, (i ~/ 7) * rowH + rowH / 2);
    return Offset.lerp(c(i0), c(i0 + 1), t)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / 7;
    final fill = Paint()..color = const Color(0xFFE2EAF8);
    final lo = math.max(s, 0.0), hi = math.min(e, cells - 1.0);
    if (e - s > 0.01 && hi >= lo) {
      final rows = (cells / 7).ceil();
      for (var r = 0; r < rows; r++) {
        final r0 = r * 7.0, r1 = r * 7.0 + 6.0;
        final a = math.max(lo, r0), b = math.min(hi, r1);
        if (a > b) continue;
        // ปลายช่วงเริ่มที่กลางวง · ต่อข้ามแถว = ชิดขอบตาราง
        final left = (a - r0) * cw + (a == s ? cw / 2 : 0.0);
        final right = (b - r0) * cw + (b == e ? cw / 2 : cw);
        final top = r * rowH + (rowH - band) / 2;
        final roundL = a == r0 && a != s, roundR = b == r1 && b != e;
        canvas.drawRRect(
            RRect.fromLTRBAndCorners(left, top, right, top + band,
                topLeft: Radius.circular(roundL ? band / 2 : 0),
                bottomLeft: Radius.circular(roundL ? band / 2 : 0),
                topRight: Radius.circular(roundR ? band / 2 : 0),
                bottomRight: Radius.circular(roundR ? band / 2 : 0)),
            fill);
      }
    }
    final dot = Paint()..color = _blue;
    for (final i in [s, e]) {
      if (i < 0 || i > cells - 1) continue;
      canvas.drawCircle(_at(i, cw), band / 2, dot);
    }
  }

  @override
  bool shouldRepaint(_McRangePainter o) =>
      o.s != s || o.e != e || o.cells != cells;
}

/// PDF หน้าเดียวจากภาพ RGBA (กว้าง 595 pt = A4 · สูงตามสัดส่วนภาพ) · ภาพบีบอัด Flate (zlib)
/// ไม่มีแพ็กเกจสร้าง PDF ในโปรเจกต์ (มีแค่ pdfx สำหรับอ่าน) จึงเขียนโครงไฟล์เอง
Uint8List _mcPdfFromRgba(Uint8List rgba, int w, int h) {
  final rgb = Uint8List(w * h * 3);
  for (var i = 0, j = 0; i < rgba.length; i += 4, j += 3) {
    final a = rgba[i + 3];
    // วางบนพื้นขาว (ส่วนโปร่งใส = ขาว)
    for (var k = 0; k < 3; k++) {
      rgb[j + k] = (rgba[i + k] * a + 255 * (255 - a)) ~/ 255;
    }
  }
  final img = zlib.encode(rgb);
  const pw = 595.0;
  final ph = pw * h / w;
  final content =
      'q ${pw.toStringAsFixed(2)} 0 0 ${ph.toStringAsFixed(2)} 0 0 cm /Im0 Do Q';
  final out = BytesBuilder();
  final offs = <int>[];
  void put(String t) => out.add(latin1.encode(t));
  put('%PDF-1.4\n');
  void obj(String body, [List<int>? stream]) {
    offs.add(out.length);
    put('${offs.length} 0 obj\n$body');
    if (stream != null) {
      put('stream\n');
      out.add(stream);
      put('\nendstream');
    }
    put('\nendobj\n');
  }

  obj('<< /Type /Catalog /Pages 2 0 R >>');
  obj('<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
  obj('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${pw.toStringAsFixed(2)} ${ph.toStringAsFixed(2)}] '
      '/Resources << /XObject << /Im0 4 0 R >> >> /Contents 5 0 R >>');
  obj(
      '<< /Type /XObject /Subtype /Image /Width $w /Height $h /ColorSpace /DeviceRGB '
      '/BitsPerComponent 8 /Filter /FlateDecode /Length ${img.length} >>\n',
      img);
  obj('<< /Length ${content.length} >>\n', latin1.encode(content));
  final xref = out.length;
  put('xref\n0 ${offs.length + 1}\n0000000000 65535 f \n');
  for (final o in offs) {
    put('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  put('trailer\n<< /Size ${offs.length + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
  return out.toBytes();
}

// ====================== Consult (การ์ด ER-5254) ======================
// อยู่ไฟล์เดียวกับใบรับรองแพทย์: ใช้แผงเอกสาร ตัวเลือก และแถวฟอร์มชุดเดียวกัน
// (แยกไฟล์ใหม่ได้เมื่อแก้ part ใน er_flow_home_widget.dart)

/// Consult ที่ส่งแล้ว: ส่งข้อมูลเคสปรึกษาแพทย์แผนก (ผู้ใช้ 2026-12-18 การ์ด ER-5254 · เริ่มทำบน iPad 2026-12-22)
/// ช่องตามการ์ด: เวลาที่ส่ง ผู้ส่ง คำถาม ความเร่งด่วน (ปกติ/ด่วน) ส่วนตัว (private) เลือกแพทย์ เลือกแผนก
/// ใช้ได้ทั้งแพทย์และพยาบาล · ส่งอย่างเดียว ไม่มีการเปิดรับอ่าน (ไม่มีสถานะอ่านแล้ว/ตอบกลับ)
class _Consult {
  _Consult({
    required this.at,
    required this.by,
    required this.dept,
    required this.doctor,
    required this.q,
    required this.urgent,
    required this.private,
  });
  final DateTime at;
  final String by;
  final String dept;
  final String? doctor;
  final String q;
  final bool urgent;
  final bool private;
}

/// ร่าง Consult ที่กำลังกรอก (ต่อผู้ป่วย)
class _CsDraft {
  _CsDraft(this.hn);
  final String hn;
  String? dept;
  String? doctor;
  final TextEditingController q = TextEditingController();
  bool urgent = false;
  bool private = false;

  /// ใบหม่อนกำลังวิเคราะห์ · ผู้ใช้แตะความเร่งด่วนเองแล้ว = ไม่ทับ
  bool aiBusy = false, urgentSet = false;

  /// หน้าฟอร์ม: 0 คำถาม · 1 ผู้รับ · -1 = หน้าแนะนำ (ร่างยังเก็บไว้ กลับมากรอกต่อได้)
  int page = 0;
  List<String> get missing => [
        if (dept == null) 'แผนก',
        if (q.text.trim().isEmpty) 'คำขอปรึกษา',
      ];
}

/// คำขอที่ส่งแล้วต่อผู้ป่วย ใหม่ไปเก่า · ตั้งต้นด้วยข้อมูลจำลอง (ผู้ใช้ 2026-12-22 "realistic mock data")
/// ข้อเท็จจริงทุกข้อมาจากเคสจำลองเดียวกันใน er_cases.dart ผู้รับ = แพทย์เวรของแผนก (ระบบยังไม่มีรายชื่อแพทย์เฉพาะทาง)
final Map<String, List<_Consult>> _csSent = {
  '670123460': [
    _csMock(10, 26, 'พญ. ศิริพร กิตติวงศ์', 'ศัลยกรรมประสาท',
        'ชาย 34 ปี มอเตอร์ไซค์ล้ม ศีรษะกระแทกพื้น หมดสติประมาณ 2 นาที อาเจียน 1 ครั้ง GCS 13 (E3V4M6) ดื่มสุรามา ใส่ C-collar ไว้แล้ว ขอช่วยประเมินและแนะนำเรื่องส่ง CT brain',
        urgent: true),
  ],
  '670123461': [
    _csMock(10, 16, 'พญ. ศิริพร กิตติวงศ์', 'อายุรกรรมหัวใจ',
        'ชาย 58 ปี เจ็บแน่นกลางอกร้าวแขนซ้าย เริ่ม 08:55 น. ECG พบ ST elevation V1–V4 Troponin I 1.8 ให้ Aspirin 300 mg แล้ว ยังแน่นอก 6/10 ขอปรึกษาเรื่องเปิดหลอดเลือดหัวใจ',
        urgent: true),
  ],
  '670123462': [
    _csMock(10, 8, 'นพ. ธีรภัทร อมรเลิศ', 'อายุรกรรมประสาท',
        'หญิง 66 ปี แขนขาซ้ายอ่อนแรง พูดไม่ชัด เริ่ม 08:20 น. NIHSS 9 มี AF INR 1.1 Plt 265 CT brain เสร็จแล้วตั้งแต่ 09:47 น. ขอช่วยอ่านผลและพิจารณา rt-PA',
        urgent: true),
  ],
  '670123464': [
    _csMock(10, 5, 'นพ. ธีรภัทร อมรเลิศ', 'ศัลยกรรม',
        'ชาย 52 ปี ปวดใต้ชายโครงขวาหลังกินอาหารมัน ร้าวไปสะบักขวา อาเจียน 3 ครั้ง ไม่มีไข้ เคยเป็นมา 2 ครั้ง สงสัย Acute cholecystitis งดน้ำงดอาหารไว้แล้ว ขอช่วยประเมิน',
        urgent: false),
  ],
  '670123466': [
    _csMock(9, 20, 'พญ. ศิริพร กิตติวงศ์', 'ศัลยกรรมกระดูกและข้อ',
        'ชาย 29 ปี มีดบาดฝ่ามือซ้าย นิ้วนางชาเล็กน้อย ขยับนิ้วได้ครบ ขอช่วยตรวจเส้นเอ็นและเส้นประสาทก่อนเย็บแผล',
        urgent: false),
  ],
  '670123469': [
    _csMock(10, 24, 'พญ. ศิริพร กิตติวงศ์', 'ศัลยกรรมประสาท',
        'หญิง 54 ปี มอเตอร์ไซค์ชนรถเก๋ง ไม่สวมหมวกนิรภัย สลบประมาณ 2 นาที อาเจียน 2 ครั้ง GCS 15 ปวดศีรษะ 7/10 นัด CT brain 10:40 น. ขอช่วยประเมินและดูผล CT',
        urgent: true),
    _csMock(10, 10, 'พญ. ศิริพร กิตติวงศ์', 'ศัลยกรรมกระดูกและข้อ',
        'กระดูกต้นขาขวาหักแบบปิด ปวดมาก ขยับขาไม่ได้ BP 88/56 Hb 10.2 กำลังให้สารน้ำ แพ้ Penicillin และ Sulfa ขอช่วยประเมินและวางแผนผ่าตัด',
        urgent: true),
  ],
  '670123471': [
    _csMock(8, 50, 'นพ. ธีรภัทร อมรเลิศ', 'อายุรกรรมหัวใจ',
        'ชาย 77 ปี หัวใจล้มเหลว EF 35% เหนื่อย นอนราบไม่ได้ ขาดยาขับปัสสาวะ 2 สัปดาห์ NT-proBNP 4,200 Cr 1.8 ให้ Furosemide 40 mg IV แล้ว ขอคำแนะนำเรื่องปรับยา',
        urgent: false),
  ],
  '670123475': [
    _csMock(8, 55, 'พญ. ศิริพร กิตติวงศ์', 'อายุรกรรม',
        'หญิง 60 ปี ถ่ายดำ 2 วัน อาเจียนเป็นเลือด 1 ครั้ง กินยาแก้ปวดข้อประจำ Hb 7.8 BUN 42 ให้ Omeprazole 80 mg IV แล้ว ขอปรึกษาเรื่องส่องกล้อง',
        urgent: true),
  ],
};

_Consult _csMock(int h, int m, String by, String dept, String q,
    {bool urgent = false}) {
  final d = DateTime.now();
  return _Consult(
    at: DateTime(d.year, d.month, d.day, h, m),
    by: by,
    dept: dept,
    doctor: null,
    q: q,
    urgent: urgent,
    private: false,
  );
}

_CsDraft? _csDraft;

/// คำขอที่เลือกดูบนมือถือ (null หรือไม่ใช่ของผู้ป่วยนี้ = ล่าสุด)
_Consult? _csPicked;

/// ทิศของท่าเลื่อนหน้าในฟอร์ม Consult (true = ไปข้างหน้า)
bool _csFwd = true;

/// แผงขวาแสดง Consult อยู่ (ใช้ช่อง _accPane ร่วมกับอุบัติเหตุ แบบใบรับรองแพทย์)
bool _csPaneOn = false;

/// แผนกที่ปรึกษาได้ ชื่อจากข้อมูล master: ตึกผู้ป่วยใน (er_ipd_ward) และรายการ Consult
/// ในคำสั่งแพทย์ (er_order_item_procedure: Neuro, Cardiologist, ID, Surgery, Neurosurgery, Orthopedic)
/// ชื่อไทยของ Neuro / Cardiologist / ID แปลจากชื่ออังกฤษใน master
/// จัดกลุ่มตามสาขา + ไอคอนประจำแผนก ให้กวาดตาหาได้เร็ว (ผู้ใช้ 2026-12-22 "ไม่เลิศ" กับตาราง 10 ใบ)
const List<(String, List<(String, IconData)>)> _csDeptGroups = [
  (
    'อายุรกรรม',
    [
      ('อายุรกรรม', Icons.medical_services_rounded),
      ('อายุรกรรมประสาท', Icons.psychology_rounded),
      ('อายุรกรรมหัวใจ', Icons.favorite_rounded),
      ('อายุรกรรมโรคติดเชื้อ', Icons.coronavirus_rounded)
    ]
  ),
  (
    'ศัลยกรรม',
    [
      ('ศัลยกรรม', Icons.content_cut_rounded),
      ('ศัลยกรรมประสาท', Icons.psychology_rounded),
      ('ศัลยกรรมกระดูกและข้อ', Icons.accessibility_new_rounded)
    ]
  ),
  (
    'สูตินรีเวชและเด็ก',
    [
      ('สูติกรรม', Icons.pregnant_woman_rounded),
      ('นรีเวชกรรม', Icons.female_rounded),
      ('กุมารเวชกรรม', Icons.child_care_rounded)
    ]
  ),
];

List<String> get _csDeptNames => [
      for (final g in _csDeptGroups)
        for (final d in g.$2) d.$1
    ];

/// แผนกที่ถูกพูดถึงในข้อความ: ชื่อยาวก่อน (อายุรกรรมหัวใจ ก่อน อายุรกรรม) · ไม่พบ = null ให้เลือกเอง
String? _csDeptIn(String text) =>
    (_csDeptNames..sort((a, b) => b.length.compareTo(a.length)))
        .where(text.contains)
        .firstOrNull;

/// เกณฑ์ที่ใบหม่อนใช้เลือกแผนกและความเร่งด่วน (ใช้ทั้งในแชตและตอนเปิดฟอร์ม)
String get _csPickRule => '''
- dept: เลือก 1 แผนกที่ตรงกับปัญหาหลักที่ขอปรึกษาที่สุด ต้องเป็นหนึ่งใน: ${_csDeptNames.join(' | ')}
- urgent: true เมื่อสัญญาณชีพผิดปกติรุนแรง อาการกำลังแย่ลง หรือต้องได้คำตอบก่อนรักษาขั้นต่อไป นอกนั้น false''';

/// แพทย์: ไม่ระบุชื่อ = ส่งถึงแพทย์เวรของแผนก
const String _csAnyDoctor = 'แพทย์เวรของแผนก';

extension _FeaturesPatientConsultPart on _ErFlowHomeWidgetState {
  String _csClock(DateTime t) => _clock(
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');

  /// แถวในการ์ดซ้อน [_nestCard]: ขาวขอบ 0.5 ห่างขอบการ์ดนอก 8 ทับภาพประกอบ
  /// ไม่ให้แถวลอยบนภาพ (ผู้ใช้ 2026-12-22 "nested card principal")
  Widget _csNest(List<Widget> rows) =>
      _nestCard(Column(mainAxisSize: MainAxisSize.min, children: rows));

  /// หน้าแนะนำ (design rule: ทุกเมนูเปิดที่หน้าแนะนำก่อน แล้ว "เริ่มกรอก")
  /// รายการที่ส่งแล้วอยู่แผงซ้าย [_csList]
  Widget _csIntro() {
    return _stepIntroView(
      sign: _waySignHero(
        name: 'Consult',
        names: const ['Consult'],
        icons: const [Icons.forum_rounded],
        iconPaths: const [null],
        done: const [false],
        at: 0,
      ),
      mark: Icon(Icons.forum_rounded,
          size: 112.0, color: _blue.withValues(alpha: 0.1)),
      items: const [
        // ลำดับและชื่อตรงกับการ์ดในฟอร์ม (ผู้ใช้ 2026-12-22 "step didnt match")
        ('คำขอปรึกษา', 'สิ่งที่อยากให้ช่วยดู ความเร่งด่วน และส่วนตัว'),
        ('แพทย์ผู้ให้คำปรึกษา', 'แพทย์และแผนกที่ต้องการปรึกษา'),
      ],
    );
  }

  /// แผงซ้าย: รายละเอียด Consult ที่ส่งจากเคสนี้ ล่าสุดก่อน (ผู้ใช้ 2026-12-22
  /// "เพิ่มหน้ารายละเอียดการส่ง consult ในฝั่งซ้ายด้วยนะ") · โครงหน้าข้อมูลกลาง [_clyInfoPage]
  Widget _csList() {
    final sent = _csSent[_caseP().hn] ?? const <_Consult>[];
    final last = sent.firstOrNull;
    return _clyInfoPage(
      'Consult',
      'คำขอปรึกษาที่ส่งจากเคสนี้',
      'consult',
      [
        // มือถือ: ทีละรายการ เลือกจากปุ่มวันที่บนหัว (ผู้ใช้ 2026-12-22 "ให้แสดงเพียงหนึ่งรายการ")
        for (final c in _ptPhone ? const <_Consult>[] : sent)
          (
            'ส่งเมื่อ ${_csClock(c.at)}',
            [
              (
                'คำขอปรึกษา',
                _csCanRead(c)
                    ? c.q
                    : 'ข้อมูลส่วนตัว มีเพียงแพทย์ผู้ให้คำปรึกษาที่อ่านได้',
                false
              ),
              ('แพทย์', c.doctor ?? _csAnyDoctor, false),
              ('แผนก', c.dept, false),
              ('ความเร่งด่วน', c.urgent ? 'เร่งด่วน' : 'ปกติ', false),
              ('ความเป็นส่วนตัว', c.private ? 'ส่วนตัว' : 'ไม่ส่วนตัว', false),
              ('ผู้ส่ง', c.by, false),
            ]
          ),
      ],
      by: last?.by ?? '-',
      at: last == null ? '' : _csClock(last.at),
      lead: [if (_ptPhone && last != null) _csCard(_csShown(sent))],
      heroArt: Image.asset('assets/images/er_login_doctor.png',
          filterQuality: FilterQuality.medium),
      empty: sent.isEmpty,
      emptyTitle: 'ยังไม่มีคำขอปรึกษา',
      // มือถือไม่มีรางขวา: ส่งจากปุ่ม +
      emptySub:
          '${_ptPhone ? 'ส่งได้ที่ปุ่ม + มุมขวาล่าง เมนู "Consult"' : 'ส่งได้ที่เมนู "Consult" ทางขวา'}\n'
          'ระบุเรื่องที่ปรึกษา แล้วเลือกแพทย์และแผนก',
    );
  }

  /// คำขอที่แสดงบนมือถือ: ที่เลือกไว้ ไม่มีในเคสนี้ = ล่าสุด
  _Consult _csShown(List<_Consult> sent) =>
      sent.contains(_csPicked) ? _csPicked! : sent.first;

  /// วันเวลาที่ส่ง เช่น "22 ธ.ค. 10:50 น."
  String _csWhen(DateTime t) {
    const m = [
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
    return '${t.day} ${m[t.month - 1]} ${_csClock(t)}';
  }

  /// คำขอหนึ่งใบ (มือถือ) = จดหมายปรึกษา: กระดาษข้อความเลื่อนออกจากซอง หน้าซองจ่าหน้าถึงแพทย์
  /// แสตมป์ = แผนก · เร่งด่วน/ส่วนตัว = ตราประทับ ค่าปกติไม่มีตรา
  /// (ผู้ใช้ 2026-12-22 "ยังไม่เลิศไม่ creative" กับการ์ดแถวชื่อ + กล่องข้อความ)
  Widget _csCard(_Consult c) {
    final open = _csCanRead(c);
    final icon = [
          for (final g in _csDeptGroups)
            for (final x in g.$2)
              if (x.$1 == c.dept) x.$2
        ].firstOrNull ??
        Icons.local_hospital_rounded;
    // ตราประทับ: กรอบเส้น เอียงเล็กน้อย
    Widget mark(String text, double turn) => Transform.rotate(
          angle: turn,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8.0, 3.0, 8.0, 3.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6.0),
              border: Border.all(color: const Color(0xFF1967D3), width: 1.5),
            ),
            child: Text(text,
                style: _t(13.0,
                    color: const Color(0xFF1967D3), weight: FontWeight.w500)),
          ),
        );
    final letter = Padding(
      padding: const EdgeInsets.fromLTRB(28.0, 16.0, 28.0, 20.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          _docAvatar(c.by, 40.0),
          const SizedBox(width: 10.0),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.by,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(15.0, color: _inkTitle, weight: FontWeight.w500)),
              Text('ส่งเมื่อ ${_csWhen(c.at)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12.5, color: _ink2)),
            ]),
          ),
          if (c.urgent || c.private) ...[
            const SizedBox(width: 8.0),
            Column(mainAxisSize: MainAxisSize.min, children: [
              if (c.urgent) mark('เร่งด่วน', -0.1),
              if (c.urgent && c.private) const SizedBox(height: 6.0),
              if (c.private) mark('ส่วนตัว', c.urgent ? 0.05 : -0.1),
            ]),
          ],
        ]),
        const SizedBox(height: 16.0),
        Text(open ? c.q : 'มีเพียงแพทย์ผู้ให้คำปรึกษาที่อ่านข้อความนี้ได้',
            // ตัวบาง (ผู้ใช้ 2026-12-22 "message เอาบาง ๆ") _t ดันขั้นต่ำ w500 จึงตั้งทับ
            style: _t(open ? 17.0 : 15.0,
                    color: open ? _inkTitle : _ink2, height: 1.6)
                .copyWith(fontWeight: FontWeight.w400)),
      ]),
    );
    final front = CustomPaint(
      painter: const _CsPocketPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            20.0, _CsPocketPainter.dip + 14.0, 20.0, 20.0),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ถึงแพทย์ผู้ให้คำปรึกษา', style: _t(12.5, color: _ink2)),
              const SizedBox(height: 2.0),
              Text(c.doctor ?? 'แพทย์เวร${c.dept}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _t(17.0,
                      color: _blue, weight: FontWeight.w500, height: 1.35)),
              if (c.doctor != null) Text(c.dept, style: _t(13.0, color: _ink2)),
            ]),
          ),
          const SizedBox(width: 16.0),
          Transform.rotate(
            angle: 0.06,
            child: CustomPaint(
              painter: const _CsStampPainter(),
              child: SizedBox(
                width: 54.0,
                height: 62.0,
                child: Center(
                    child: _McGIcon(icon,
                        on: true, size: 56.0, backing: false, frame: false)),
              ),
            ),
          ),
        ]),
      ),
    );
    final still = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20.0)),
      // เปลี่ยนใบ = กระดาษใบใหม่เลื่อนออกจากซอง
      child: TweenAnimationBuilder<double>(
        key: ValueKey(c),
        tween: Tween(begin: still ? 0.0 : 1.0, end: 0.0),
        duration: const Duration(milliseconds: 620),
        curve: Curves.easeOutCubic,
        builder: (_, t, __) => Stack(children: [
          // หลังซอง: โผล่ข้างกระดาษสองฝั่ง
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 0.0,
            height: 150.0,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFA9C6F5),
                borderRadius: BorderRadius.circular(20.0),
              ),
            ),
          ),
          Positioned(
            left: 12.0,
            right: 12.0,
            top: 0.0,
            bottom: 24.0,
            child: Transform.translate(
              offset: Offset(0.0, 120.0 * t),
              child: Container(
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(16.0),
                ),
              ),
            ),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Transform.translate(offset: Offset(0.0, 120.0 * t), child: letter),
            front,
          ]),
        ]),
      ),
    );
  }

  /// ปุ่มเลือกวันเวลาที่ส่งบนแถบหัวมือถือ (แบบปุ่มเลือกวันของผลแล็บ) แตะ = วงล้อ + "ยืนยัน"
  /// (ผู้ใช้ 2026-12-22 "เพิ่ม date select button ที่ header") ยังไม่มีคำขอ = ไม่มีปุ่ม
  Widget? _csDatePick() {
    final sent = _csSent[_caseP().hn] ?? const <_Consult>[];
    if (!_ptPhone || sent.isEmpty) return null;
    final at = sent.indexOf(_csShown(sent));
    Future<void> pick() async {
      HapticFeedback.selectionClick();
      var i = at;
      final wc = FixedExtentScrollController(initialItem: at);
      final r = await showModalBottomSheet<int>(
        context: context,
        backgroundColor: _panel,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
        builder: (ctx) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 12.0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 36.0,
                height: 4.0,
                decoration: BoxDecoration(
                  color: const Color(0xFFDADCE0),
                  borderRadius: BorderRadius.circular(100.0),
                ),
              ),
              const SizedBox(height: 16.0),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('เลือกวันเวลาที่ส่ง',
                    style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
              ),
              const SizedBox(height: 8.0),
              SizedBox(
                height: 44.0 * 5,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    height: 44.0,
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
                    onSelectedItemChanged: (v) {
                      HapticFeedback.selectionClick();
                      i = v;
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: sent.length,
                      builder: (_, k) => Center(
                        child: Text(
                            '${k == 0 ? 'ล่าสุด ' : ''}${_csWhen(sent[k].at)}',
                            style: _t(18.0,
                                color: _inkTitle, weight: FontWeight.w600)),
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12.0),
              SizedBox(
                width: double.infinity,
                height: 48.0,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(100.0)),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(i),
                  child: Text('ยืนยัน',
                      style: _t(15.0,
                          color: Colors.white, weight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ),
      );
      if (r != null && r != at && mounted) {
        // ล่าสุด = null ให้คำขอที่ส่งใหม่ขึ้นมาแทนเอง
        setState(() => _csPicked = r == 0 ? null : sent[r]);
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
            const Icon(Icons.calendar_today_rounded, size: 16.0, color: _blue),
            const SizedBox(width: 8.0),
            Text(_csWhen(sent[at].at),
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w500)),
            const SizedBox(width: 2.0),
            const Icon(Icons.expand_more_rounded, size: 20.0, color: _ink2),
          ]),
        ),
      ),
    );
  }

  /// คำขอส่วนตัว: อ่านได้เฉพาะแพทย์ผู้ให้คำปรึกษาที่ระบุชื่อ และผู้ส่งเอง (ผู้ใช้ 2026-12-22
  /// "มีเพียงแพทย์ผู้ให้คำปรึกษาจะอ่านข้อมูลได้") · ซ่อนบนจอเท่านั้น สิทธิ์จริงต้องกันที่ HOSxP
  bool _csCanRead(_Consult c) {
    if (!c.private) return true;
    // ชื่อเต็ม/ชื่อย่อนามสกุล = คนเดียวกัน เทียบคำนำหน้า + ชื่อต้น
    String who(String n) => n.trim().split(RegExp(r'\s+')).take(2).join(' ');
    final me = who(ErSession.instance.user?.name ?? '');
    if (me.isEmpty) return false;
    return me == who(c.by) || (c.doctor != null && me == who(c.doctor!));
  }

  /// แถวเปิด/ปิด: ไอคอน + คำถาม + สวิตช์ขวาแถว แตะได้ทั้งแถว · ปิด = ค่าปกติ
  /// (ผู้ใช้ 2026-12-22 "เปลี่ยนปุ่มเป็น switch") สวิตช์ = [_CsSwitch] (Switch ของ Material "ไม่เลิศ")
  Widget _csFlagRow(IconData icon, String label, String sub, bool on,
      ValueChanged<bool> apply,
      {bool first = false}) {
    void flip() {
      HapticFeedback.selectionClick();
      setState(() => apply(!on));
    }

    return MergeSemantics(
      child: _gListRow(
        first: first,
        inset: _ptPhone ? 12.0 : 8.0,
        // มีสีตลอด (ผู้ใช้ 2026-12-22 "icon เอาแบบมีสีสิ") สถานะเปิด/ปิดดูที่สวิตช์
        lead: _McGIcon(icon, on: true),
        title: label,
        sub: sub,
        onTap: flip,
        trail: _CsSwitch(on: on, icon: icon, onChanged: (_) => flip()),
      ),
    );
  }

  static const _csBusyText = 'ใบหม่อนกำลังวิเคราะห์เคส';

  String _csUrgentSub(_CsDraft d) => d.aiBusy && !d.urgentSet && !d.urgent
      ? _csBusyText
      : 'ต้องการคำตอบโดยเร็ว';

  void _csSetUrgent(_CsDraft d, bool v) {
    d.urgent = v;
    d.urgentSet = true;
  }

  /// เปิดฟอร์มจากร่างของใบหม่อน เลือกแผนก ความเร่งด่วน และแพทย์ให้
  /// (ผู้ใช้ 2026-12-22 "มันต้องวิเคราะห์และ pre select form ให้ด้วยสิ อย่างพวกแผนก")
  /// ฟอร์มไม่แสดงเหตุผล (ผู้ใช้ 2026-12-22 "description ไม่ต้องนะ") เหตุผลอยู่ในการ์ดแชต
  /// การ์ดไม่มีผลวิเคราะห์ (แชตเก่า) = วิเคราะห์ตอนเปิดฟอร์ม · ผู้ใช้ตรวจและกดส่งเองเสมอ
  void _csOpenDraft(String q, {String? dept, bool? urgent}) {
    final d = _csDraft = _CsDraft(_caseP().hn);
    d.q.text = q;
    d.doctor = _csAnyDoctor;
    d.dept = dept;
    d.urgent = urgent ?? false;
    _openConsultPane();
    if (ErAi.can(ErAiPart.suggest) && (dept == null || urgent == null))
      _csAiPick(d);
  }

  /// ใบหม่อนวิเคราะห์เคส + ข้อความ แล้วเลือกแผนกและความเร่งด่วน
  /// เติมเฉพาะที่ยังว่าง ไม่ทับที่ผู้ใช้เลือกระหว่างรอ · ล้มเหลว = เว้นว่างให้เลือกเอง
  Future<void> _csAiPick(_CsDraft d) async {
    setState(() => d.aiBusy = true);
    Map<String, dynamic>? r;
    try {
      final out = await ErAi.chat([
        {
          'role': 'system',
          'content': '''
คุณช่วยแพทย์ห้องฉุกเฉินกรอกฟอร์มขอปรึกษา วิเคราะห์จากข้อมูลเคสและข้อความเท่านั้น ห้ามแต่งข้อมูล
$_csPickRule
${d.dept == null ? '' : 'ผู้ใช้เลือกแผนก "${d.dept}" แล้ว ให้ใช้แผนกนี้'}

ข้อมูลเคส:
${_caseContext()}

ตอบ JSON เท่านั้น: {"dept":"<แผนก>","urgent":true หรือ false}'''
        },
        {'role': 'user', 'content': d.q.text},
      ], part: ErAiPart.suggest, json: true, fast: true, maxTokens: 400);
      r = ErAi.extractJson(out);
    } catch (_) {
      // ใช้ AI ไม่ได้ = ฟอร์มยังกรอกเองได้ตามปกติ
    }
    if (!mounted) return;
    setState(() {
      d.aiBusy = false;
      if (r == null) return;
      d.dept ??= _csDeptIn('${r['dept'] ?? ''}');
      if (!d.urgentSet && r['urgent'] == true) d.urgent = true;
    });
  }

  /// เลือกแผนก: แผ่นเดียวกับตัวเลือกอื่น เนื้อหาเป็นแถวไอคอนแบ่งกลุ่มสาขา แตะ = เลือกแล้วปิด
  Future<void> _csPickDept(_CsDraft d) async {
    Widget row(String name, IconData ic, VoidCallback done) {
      final on = d.dept == name;
      return Semantics(
        selected: on,
        child: Material(
          color: on ? const Color(0xFFE2EAF8) : _panel,
          borderRadius: BorderRadius.circular(12.0),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => d.dept = name);
              done();
            },
            child: Container(
              // 44 = จุดแตะขั้นต่ำ · ครบ 10 แผนกในจอเดียว ไม่มีแผนกท้ายซ่อนใต้ขอบ
              constraints: const BoxConstraints(minHeight: 44.0),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
              child: Row(children: [
                // ไม่มีวงกลมรอง (ผู้ใช้ 2026-12-22 "icon ไม่เอาวงกลม")
                SizedBox(
                  width: 24.0,
                  height: 24.0,
                  child: OverflowBox(
                    maxWidth: 40.0,
                    maxHeight: 40.0,
                    child: _McGIcon(ic, on: true, backing: false, frame: false),
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Text(name,
                      style: _t(15.0, color: on ? _blue : _inkTitle)),
                ),
                if (on)
                  const Icon(Icons.check_rounded, size: 22.0, color: _blue),
              ]),
            ),
          ),
        ),
      );
    }

    await _listFlow([
      _ListStep('แผนก', const [],
          current: () => d.dept,
          apply: (_) {},
          page: (done) => ListView(
                padding: const EdgeInsets.fromLTRB(12.0, 0.0, 12.0, 8.0),
                children: [
                  for (final (i, (g, items)) in _csDeptGroups.indexed) ...[
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                          12.0, i == 0 ? 0.0 : 8.0, 12.0, 2.0),
                      child: Text(g, style: _t(13.0, color: _ink3)),
                    ),
                    for (final (name, ic) in items) row(name, ic, done),
                  ],
                ],
              )),
    ]);
    if (mounted) setState(() {});
  }

  /// มือถือ (mobile principle): hero = หัว ไม่ซ้อนการ์ด · พิมพ์ในแผ่นติดคีย์บอร์ดแบบ HPI
  /// หลายช่อง = การ์ดขาวใบเดียวคั่นเส้น [_phGroup]
  List<Widget> _csPhoneForm(
          _CsDraft d, int pg, List<String> doctors, String me) =>
      pg == 0
          ? [
              _phGroup([
                // ข้อความ = แถวเดียวกับความเร่งด่วน/ส่วนตัว (ผู้ใช้ 2026-12-22 "ทำให้เป็นรายการเหมือนอันล่าง")
                // แตะ = แผ่นพิมพ์ติดคีย์บอร์ด
                _gListRow(
                  first: true,
                  inset: 12.0,
                  lead: const _McGIcon(Icons.chat_bubble_rounded, on: true),
                  title: d.q.text.trim().isEmpty ? 'ข้อความ *' : 'ข้อความ',
                  sub:
                      d.q.text.trim().isEmpty ? 'ระบุข้อความ' : d.q.text.trim(),
                  subColor: d.q.text.trim().isEmpty ? _ink3 : _inkTitle,
                  subLines: 4,
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    final v = await _ptQuickInput(d.q.text, 'ระบุข้อความ');
                    if (v != null && mounted) {
                      setState(() => d.q.text = v.trim());
                    }
                  },
                ),
                _csFlagRow(Icons.timer_rounded, 'ความเร่งด่วน', _csUrgentSub(d),
                    d.urgent, (v) => _csSetUrgent(d, v),
                    first: true),
                _csFlagRow(
                    Icons.lock_rounded,
                    'ความเป็นส่วนตัว',
                    'มีเพียงแพทย์ผู้ให้คำปรึกษาที่อ่านข้อมูลได้',
                    d.private,
                    (v) => d.private = v,
                    first: true),
              ]),
            ]
          : [
              _phGroup([
                // แถวมีไอคอนชุดเดียวกับหน้าคำขอปรึกษาและแท็บเล็ต
                _mcRow(
                    Icons.person_rounded,
                    'แพทย์',
                    d.doctor,
                    () => _mcPick(
                        'แพทย์', doctors, () => d.doctor, (v) => d.doctor = v,
                        people: true),
                    tint: true,
                    first: true,
                    empty: 'ไม่ระบุ จะส่งถึง$_csAnyDoctor'),
                _mcRow(Icons.local_hospital_rounded, 'แผนก', d.dept,
                    () => _csPickDept(d),
                    must: true,
                    tint: true,
                    first: true,
                    empty: d.aiBusy ? _csBusyText : null),
              ]),
              const SizedBox(height: 12.0),
              Text('ผู้ส่ง ${me.isEmpty ? 'ผู้ใช้ที่เข้าระบบ' : me}',
                  style: _t(12.5, color: _ink3)),
            ];

  /// แผงขวา: หน้าแนะนำ → คำถาม → ผู้รับ → ส่ง (กลับหน้าแนะนำพร้อมรายการที่ส่งแล้ว)
  Widget _csBody() {
    final hn = _caseP().hn;
    final d = _csDraft?.hn == hn ? _csDraft : null;
    final pg = d?.page ?? -1;
    final intro = pg < 0;
    void go(int i) {
      HapticFeedback.selectionClick();
      FocusManager.instance.primaryFocus?.unfocus();
      _csFwd = i > pg;
      setState(() => (_csDraft ??= _CsDraft(hn)).page = i);
    }

    // หน้าพิมพ์คำถาม (_ftOpen inWorkflow) = หน้าย่อยในแผงนี้ แบบใบรับรองแพทย์
    _wfTextRebuild = () {
      if (mounted) setState(() {});
    };
    _wfConfirmDelete = (title) => _wfTextConfirmDelete(title);
    final writing = _wfText;
    if (writing != null) {
      return ColoredBox(
        key: ObjectKey(writing),
        color: _panel,
        child: Padding(
            padding: const EdgeInsets.only(top: 6.0, bottom: 6.0),
            child: _FtPage(req: writing)),
      );
    }
    final me = ErSession.instance.user?.name ?? '';
    String who(String n) => n.split(RegExp(r'\s+')).take(2).join(' ');
    final doctors = [
      _csAnyDoctor,
      for (final x in _apptDoctors())
        if (me.isEmpty || who(x) != who(me)) x,
    ];
    final missing = d?.missing ?? const <String>[];
    // ส่งสำเร็จแบบเดียวกับทุกขั้น (พื้นเขียวแผ่จากปุ่ม + หน้าสำเร็จ) ไม่ใช่ snackbar
    // ปิด = หุบแผง แผงซ้ายเปิดรายละเอียดที่ส่ง · "ดูข้อมูลที่บันทึก" = หน้าเดียวกัน
    void send() {
      final x = d!;
      final sent = _Consult(
        at: DateTime.now(),
        by: me,
        dept: x.dept!,
        doctor: x.doctor == _csAnyDoctor ? null : x.doctor,
        q: x.q.text.trim(),
        urgent: x.urgent,
        private: x.private,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      _wfSaveBurst('คำขอปรึกษา',
          atFull: () => setState(() {
                _csSent.putIfAbsent(hn, () => []).insert(0, sent);
                _csDraft = null;
                _csPicked = null;
              }),
          onClose: () {
            setState(() => _detailTab = _csTab);
            _accPaneDrop();
            _closeSpeech();
          },
          onView: () => setState(() => _detailTab = _csTab));
    }

    final ph = _ptPhone;
    // มือถือ: ไม่มีหน้าแนะนำ (การ์ดในเมนู + บอกเนื้อหาแล้ว) = เริ่มฟอร์มเลย แบบใบรับรองแพทย์
    if (ph) {
      final hero = pg == 1
          ? (
              'แพทย์ผู้ให้คำปรึกษา',
              'แพทย์และแผนกที่ต้องการปรึกษา',
              // แพทย์กำลังพูดคุย (ผู้ใช้ 2026-12-22 "เปลี่ยนรูป")
              'assets/images/er_hpi_doctor.png'
            )
          : (
              'คำขอปรึกษา',
              'สิ่งที่อยากให้แพทย์เฉพาะทางช่วยดู',
              'assets/images/er_login_doctor.png'
            );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_accPhoneHero.value != hero) _accPhoneHero.value = hero;
        if (intro && _csPaneOn && _csDraft?.hn != _caseP().hn) {
          setState(() => _csDraft = _CsDraft(hn));
        } else if (intro && _csPaneOn) {
          setState(() => _csDraft!.page = 0);
        }
      });
    }

    // ฟอร์ม 2 หน้า: คำถาม → ผู้รับ (ผู้ใช้ 2026-12-22 "แยกไปเป็นอีก stepper")
    final form = d == null || intro
        ? const <Widget>[]
        : ph
            ? _csPhoneForm(d, pg, doctors, me)
            : [
                if (pg == 0)
                  // คำถามพิมพ์ได้ทันทีในการ์ด (ผู้ใช้ 2026-12-22 "ควรให้พิมพ์คำถามได้เลย")
                  // แยกการ์ดจากแถวตัวเลือก: หนึ่งการ์ดใช้แถวแบบเดียว (form rows consistent)
                  _mcCardOf(
                    'คำขอปรึกษา',
                    'สิ่งที่อยากให้แพทย์\nเฉพาะทางช่วยดู',
// ภาพมือเขียนบนคลิปบอร์ดตัวเดียวกับการ์ด Doctor Note (ผู้ใช้ 2026-12-22)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24.0, 0.0, 10.0, 0.0),
                      child: _dxArtFade(const _NoteArt()),
                    ),
                    [
                      Padding(
                        // บน 0: หัวการ์ดเว้น 16 ให้แล้ว · ล่าง 8 = ช่องระหว่างการ์ดใน
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: TextField(
                          controller: d.q,
                          minLines: 3,
                          maxLines: 8,
                          textInputAction: TextInputAction.newline,
                          onChanged: (_) => setState(() {}),
                          style: _t(15.0, color: _ink, height: 1.5),
                          // ช่องในการ์ด = ขาว ขอบบาง 0.5 (nested card rule) ไม่ใช่กล่องเทา
                          decoration: InputDecoration(
                            // ผู้ใช้เลือกคำเอง 2026-12-22
                            hintText: 'ระบุข้อความ',
                            hintStyle: _t(15.0, color: _ink3, height: 1.5),
                            filled: true,
                            fillColor: _panel,
                            contentPadding: const EdgeInsets.all(12.0),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16.0),
                              borderSide: const BorderSide(
                                  color: Color(0xFFDADCE0), width: 0.5),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16.0),
                              borderSide: const BorderSide(
                                  color: Color(0xFFDADCE0), width: 0.5),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16.0),
                              borderSide:
                                  const BorderSide(color: _blue, width: 1.5),
                            ),
                          ),
                        ),
                      ),
                      // ความเร่งด่วนและส่วนตัว = ลักษณะของคำถาม อยู่การ์ดเดียวกัน
                      // (ผู้ใช้ 2026-12-22 "เอาความเร่งด่วนกับ private ไปอยู่ในการ์ดคำถาม")
                      _csNest([
                        _csFlagRow(
                            Icons.timer_rounded,
                            'ความเร่งด่วน',
                            _csUrgentSub(d),
                            d.urgent,
                            (v) => _csSetUrgent(d, v),
// ใต้ช่องพิมพ์ไม่มีเส้นคั่น (ผู้ใช้ 2026-12-22)
                            first: true),
                        _csFlagRow(
                            Icons.lock_rounded,
                            'ความเป็นส่วนตัว',
                            'มีเพียงแพทย์ผู้ให้คำปรึกษาที่อ่านข้อมูลได้',
                            d.private,
                            (v) => d.private = v),
                      ]),
                    ],
                  ),
                // การ์ดผู้รับ: แผนก + แพทย์ (หัวข้อชุดเดียวกับหน้าแนะนำ)
                if (pg == 1) ...[
                  _mcCardOf(
                    // ชื่อการ์ดตามที่ผู้ใช้เลือก (2026-12-22 "แพทย์ผู้ให้คำปรึกษา")
                    'แพทย์ผู้ให้คำปรึกษา',
                    'แพทย์และแผนก\nที่ต้องการปรึกษา',
                    // ภาพตัดขอบบน/ขวามาแล้ว = ชิดมุมการ์ดพอดี (ผู้ใช้ 2026-12-22 "เอาให้ชิดสิ")
                    _mcArt('assets/images/er_dx_doctor_t.png',
                        whole: true, dx: 5.0, dy: -7.0),
                    [
                      _csNest([
                        // แพทย์ขึ้นก่อนแผนก (ผู้ใช้ 2026-12-22)
                        _mcRow(
                            Icons.person_rounded,
                            'แพทย์',
                            d.doctor,
                            () => _mcPick('แพทย์', doctors, () => d.doctor,
                                (v) => d.doctor = v,
                                people: true),
                            tint: true,
                            first: true,
                            empty: 'ไม่ระบุ จะส่งถึง$_csAnyDoctor'),
                        _mcRow(Icons.local_hospital_rounded, 'แผนก', d.dept,
                            () => _csPickDept(d),
                            must: true,
                            tint: true,
                            empty: d.aiBusy ? _csBusyText : null),
                      ]),
                    ],
                  ),
                  // ผู้ส่งและเวลาที่ส่ง = ระบบใส่ให้ ไม่ต้องกรอก
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8.0, 4.0, 8.0, 0.0),
                    child: Text(
                        'ผู้ส่ง ${me.isEmpty ? 'ผู้ใช้ที่เข้าระบบ' : me}',
                        style: _t(12.5, color: _ink3)),
                  ),
                ],
              ];
    return Column(children: [
      // stepper ไม่แสดงบนหน้าแนะนำ (design rules)
      // มือถือ = จุดเหนือปุ่มล่างแทน
      if (ph)
        const SizedBox.shrink()
      else if (d == null || intro)
        const SizedBox(height: 8.0)
      else
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: _hxStepper([
            ('คำขอปรึกษา', d.q.text.trim().isNotEmpty),
            ('แพทย์ผู้ให้คำปรึกษา', d.dept != null),
          ], pg, onTap: go),
        ),
      Expanded(
        child: _wfFadePage(
          // ท่าเลื่อนหน้าชุดเดียวกับใบรับรองแพทย์ · จุดบอกหน้าอยู่นอกตัวสลับ จึงยืดต่อเนื่อง
          ClipRect(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (a, b) => Stack(
                  alignment: Alignment.topLeft,
                  children: [...b, if (a != null) a]),
              transitionBuilder: (child, a) {
                final dir = _csFwd ? 1.0 : -1.0;
                final enter = child.key == ValueKey('cs-pg-$pg');
                return FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                            begin: Offset((enter ? 0.22 : -0.22) * dir, 0.0),
                            end: Offset.zero)
                        .animate(a),
                    child: child,
                  ),
                );
              },
              child: ListView(
                key: ValueKey('cs-pg-$pg'),
                padding: EdgeInsets.fromLTRB(
                    16.0, ph ? 16.0 : 8.0, 16.0, ph ? 120.0 : 96.0),
                children: intro ? [if (!ph) _csIntro()] : form,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (ph && d != null && !intro)
                Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: _ptStepDots([
                      ('คำขอปรึกษา', d.q.text.trim().isNotEmpty),
                      ('แพทย์ผู้ให้คำปรึกษา', d.dept != null),
                    ], pg, go)),
              Row(children: [
                // หน้าแนะนำ = ไม่มีปุ่มย้อน · หน้าแรก: ย้อนกลับ = หน้าแนะนำ (ร่างยังเก็บไว้)
                _wfFootBack(intro || (ph && pg == 0) ? null : () => go(pg - 1)),
                Expanded(
                  child: intro || pg == 0
                      ? _navBtn(
                          !intro
                              ? 'ถัดไป'
                              : d == null
                                  ? 'เริ่มกรอก'
                                  : 'กรอกต่อ',
                          Icons.chevron_right_rounded,
                          () => go(pg + 1),
                          trailing: true)
                      : Tooltip(
                          message: missing.isEmpty
                              ? ''
                              : 'ยังขาด: ${missing.join(', ')}',
                          // key ปุ่มส่ง: จุดเริ่มแอนิเมชันสำเร็จ
                          child: KeyedSubtree(
                            key: _wfSaveBtnKey,
                            child: _navBtn('ส่ง Consult', Icons.send_rounded,
                                missing.isEmpty ? send : null),
                          ),
                        ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    ]);
  }
}

/// สวิตช์เปิด/ปิดของแถวฟอร์ม Consult (ผู้ใช้ 2026-12-22 "switch ไม่เลิศ" กับ Switch ของ Material)
/// ท่าเดียวกับ [_FtSwitch]: วงขาวยืดออกกลางทางแล้วหดเมื่อถึงอีกฝั่ง
/// ปิด = รางเทา วงว่าง · เปิด = รางกรมท่า ไอคอนของแถวขึ้นในวง · แตะหรือปัดได้
class _CsSwitch extends StatefulWidget {
  const _CsSwitch(
      {required this.on, required this.icon, required this.onChanged});
  final bool on;
  final IconData icon;
  final ValueChanged<bool> onChanged;
  @override
  State<_CsSwitch> createState() => _CsSwitchState();
}

class _CsSwitchState extends State<_CsSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: widget.on ? 1.0 : 0.0);

  @override
  void didUpdateWidget(_CsSwitch old) {
    super.didUpdateWidget(old);
    if (old.on == widget.on) return;
    final to = widget.on ? 1.0 : 0.0;
    if (MediaQuery.of(context).disableAnimations) {
      _c.value = to;
    } else {
      _c.animateTo(to, curve: Curves.easeInOutCubic);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const w = 56.0, h = 32.0, pad = 3.0, knob = h - pad * 2;
    return Semantics(
      toggled: widget.on,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onChanged(!widget.on),
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0.0;
          if (v > 0 && !widget.on) widget.onChanged(true);
          if (v < 0 && widget.on) widget.onChanged(false);
        },
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final kw = knob + 8.0 * math.sin(math.pi * t);
            return Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                // เทา 3:1 บนการ์ดขาว (WCAG ส่วนประกอบ UI)
                color: Color.lerp(const Color(0xFF8A9099), _blue, t),
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Stack(children: [
                Positioned(
                  left: pad + (w - pad * 2 - kw) * t,
                  top: pad,
                  width: kw,
                  height: knob,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(100.0),
                    ),
                    child: Opacity(
                      opacity: t,
                      child: Transform.scale(
                        scale: 0.6 + 0.4 * t,
                        child: Icon(widget.icon, size: 17.0, color: _blue),
                      ),
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }
}

/// หน้าซองจดหมาย Consult: ขอบบนเว้าเป็นตัว V มน กระดาษโผล่จากหลังรอยเว้า
class _CsPocketPainter extends CustomPainter {
  const _CsPocketPainter();

  /// ความลึกรอยเว้ากลางซอง
  static const double dip = 30.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Path()
      ..moveTo(0.0, 0.0)
      ..lineTo(w * 0.42, dip * 0.86)
      ..quadraticBezierTo(w * 0.5, dip * 1.08, w * 0.58, dip * 0.86)
      ..lineTo(w, 0.0)
      ..lineTo(w, h)
      ..lineTo(0.0, h)
      ..close();
    // เงาบางของขอบซองบนกระดาษ
    canvas.drawPath(
        p.shift(const Offset(0.0, -2.0)),
        Paint()
          ..color = const Color(0x261F2A44)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0));
    canvas.drawPath(p, Paint()..color = const Color(0xFFD2E3FD));
  }

  @override
  bool shouldRepaint(_CsPocketPainter old) => false;
}

/// แสตมป์ขอบปรุ: ขาว กรอบในบาง
class _CsStampPainter extends CustomPainter {
  const _CsStampPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    var p = Path()..addRect(r);
    final holes = Path();
    void row(Offset from, Offset to, int n) {
      for (var i = 0; i <= n; i++) {
        holes.addOval(Rect.fromCircle(
            center: Offset.lerp(from, to, i / n)!, radius: 2.4));
      }
    }

    row(r.topLeft, r.topRight, 7);
    row(r.bottomLeft, r.bottomRight, 7);
    row(r.topLeft, r.bottomLeft, 8);
    row(r.topRight, r.bottomRight, 8);
    p = Path.combine(PathOperation.difference, p, holes);
    canvas.drawPath(p, Paint()..color = Colors.white);
    canvas.drawRect(
        r.deflate(6.0),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = const Color(0xFFA9C6F5));
  }

  @override
  bool shouldRepaint(_CsStampPainter old) => false;
}
