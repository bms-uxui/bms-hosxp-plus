// หน้าผูกเครื่องข้างเตียงกับเลขเตียงในระบบ (ผู้ใช้ 2026-12-21 "ทำหน้า bind มือถือกับเตียง")
// ข้อมูลผู้ป่วยผูกกับเตียงมาจาก HOSxP+ อยู่แล้ว เครื่องที่ติดเตียงจึงต้องผูกกับเลขเตียงอีกชั้น
// จำนวนเตียงตามที่โรงพยาบาลตั้งไว้ (ตัวอย่าง = 10 เตียงชุดเดียวกับหน้า Bed View ในแอปหลัก)
part of 'bedside_display.dart';

/// เตียงหนึ่งในห้องฉุกเฉิน: [device] = รหัสเครื่องที่ผูกอยู่ (null = ยังไม่ผูก)
class BedsideBed {
  const BedsideBed(this.code, {this.occupied = true, this.device});

  final String code;

  /// มีผู้ป่วยครองเตียงใน HOSxP+
  final bool occupied;
  final String? device;
}

/// รหัสเครื่องนี้ (ตัวอย่าง: ของจริงอ่านจากเครื่อง)
const String kBedsideDeviceId = 'BSD-7F3A';

/// เตียงตัวอย่าง: 10 เตียง A1–B5 มีผู้ป่วย 8 ว่าง 2 (B4 B5) ตามหน้า Bed View ในแอปหลัก
/// เครื่องที่ผูกอยู่แล้วเป็นค่าตัวอย่าง (ยังไม่ต่อระบบ)
const List<List<BedsideBed>> kBedsideBeds = [
  [
    BedsideBed('A1'),
    BedsideBed('A2', device: 'BSD-21C0'),
    BedsideBed('A3'),
    BedsideBed('A4', device: 'BSD-9E14'),
    BedsideBed('A5'),
  ],
  [
    BedsideBed('B1', device: 'BSD-4A7D'),
    BedsideBed('B2'),
    BedsideBed('B3'),
    BedsideBed('B4', occupied: false),
    BedsideBed('B5', occupied: false),
  ],
];

BedsideBed? _bedByCode(String code) {
  for (final row in kBedsideBeds) {
    for (final b in row) {
      if (b.code == code) return b;
    }
  }
  return null;
}

// สีสไตล์ Duolingo ของหน้านี้
const Color _kSel = Color(0xFF1CB0F6), _kSelFill = Color(0xFFDDF4FF);
const Color _kInk = Color(0xFF3C3C3C), _kEdge = Color(0xFFE5E5E5);

/// จุดเริ่มของเครื่องข้างเตียง: ยังไม่ผูก = หน้าผูกเตียง · ผูกแล้ว = ป้ายเตียง
/// จำเตียงที่ผูกไว้ในเครื่อง (shared_preferences) เปิดใหม่ไม่ต้องผูกซ้ำ
class BedsideHome extends StatefulWidget {
  const BedsideHome({super.key, this.esi, this.fastTracks, this.bed});

  static const String routeName = 'erBedside';
  static const String routePath = 'erBedside';

  final int? esi;
  final List<String>? fastTracks;

  /// เตียงที่ส่งมาตรง (เว็บ ?bed=A1) ใช้แทนค่าที่จำไว้
  final String? bed;

  @override
  State<BedsideHome> createState() => _BedsideHomeState();
}

class _BedsideHomeState extends State<BedsideHome> {
  static const _key = 'bedside_bound_bed';
  String? _bed;
  bool _ready = false;

  /// ดูหน้าเตียงว่างจากเมนูช่วยเหลือ (เตียงมีผู้ป่วยอยู่)
  bool _forceVacant = false;

  @override
  void initState() {
    super.initState();
    loadBedsideEsiColors(); // สีประจำระดับที่ตั้งไว้ในเครื่อง
    if (widget.bed != null) {
      _bed = widget.bed;
      _ready = true;
    } else {
      SharedPreferences.getInstance().then((p) {
        if (!mounted) return;
        setState(() {
          _bed = p.getString(_key);
          _ready = true;
        });
      }).catchError((_) {
        if (mounted) setState(() => _ready = true);
      });
    }
  }

  Future<void> _save(String? bed) async {
    setState(() => _bed = bed);
    try {
      final p = await SharedPreferences.getInstance();
      bed == null ? await p.remove(_key) : await p.setString(_key, bed);
    } catch (_) {}
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  /// ผูกเตียง = แนวตั้ง (ตั้งค่าตอนถือเครื่อง ผู้ใช้ 2026-12-21 "เอาแนวตั้งนะ") · ป้ายเตียง = แนวนอน
  /// ตั้งหลังเฟรม: ให้ชนะ dispose ของหน้าก่อนหน้าที่คืนค่าการหมุน
  void _orient(bool portrait) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      SystemChrome.setPreferredOrientations(portrait
          ? const [DeviceOrientation.portraitUp]
          : const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const ColoredBox(color: Colors.white);
    final bed = _bed;
    _orient(bed == null);
    if (bed == null) return BedsideBind(onBound: _save);
    final info = _bedByCode(bed);
    if (_forceVacant || (info != null && !info.occupied)) {
      return _BedsideVacant(
        bed: bed,
        onRebind: () {
          _forceVacant = false;
          _save(null);
        },
        onBack:
            _forceVacant ? () => setState(() => _forceVacant = false) : null,
      );
    }
    return BedsideDisplay(
      patient: kBedsideSample.withBed(bed),
      esi: widget.esi,
      fastTracks: widget.fastTracks,
      onRebind: () => _save(null),
      onPreviewVacant: () => setState(() => _forceVacant = true),
    );
  }
}

/// หน้าผูกเครื่องกับเตียง: ตารางเตียงทั้งห้อง แตะเลือก แล้วกดปุ่มผูก
/// เตียงที่ผูกกับเครื่องอื่นอยู่ = ยืนยันก่อนผูกแทน (เครื่องเดิมถูกยกเลิก)
class BedsideBind extends StatefulWidget {
  const BedsideBind(
      {super.key, required this.onBound, this.beds = kBedsideBeds});

  final ValueChanged<String> onBound;

  /// เตียงทั้งหมดของโรงพยาบาล (แถวละโซน) · ค่าตั้งต้น = ตัวอย่าง
  final List<List<BedsideBed>> beds;

  @override
  State<BedsideBind> createState() => _BedsideBindState();
}

class _BedsideBindState extends State<BedsideBind>
    with SingleTickerProviderStateMixin {
  String? _sel;

  /// กรองแสดงเฉพาะเตียงว่าง (ผู้ใช้ 2026-12-21 "เพิ่มปุ่ม toggle กรองว่า แสดงเฉพาะที่ว่าง")
  bool _onlyFree = false;

  /// ท่าเข้า (ผู้ใช้ 2026-12-21 "เพิ่ม appear motion ให้กับทุกอย่าง"): หัวเรื่อง → เครื่องนี้
  /// → ช่องเตียงเด้งขึ้นไล่ทีละช่อง → ปุ่มผูกเลื่อนขึ้นจากล่าง
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      MediaQuery.of(context).disableAnimations
          ? _intro.value = 1.0
          : _intro.forward();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  int get _total => widget.beds.fold(0, (a, r) => a + r.length);
  List<BedsideBed> get _all => [for (final r in widget.beds) ...r];

  Future<void> _bind() async {
    final code = _sel;
    if (code == null) return;
    final b = _bedByCode(code);
    if (b?.device != null && b!.device != kBedsideDeviceId) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => _RebindDialog(bed: code, device: b.device!),
      );
      if (ok != true) return;
    }
    widget.onBound(code);
  }

  /// แนวตั้งแบบมือถือ (ผู้ใช้ 2026-12-21 "เอาแนวตั้งนะ"): หัวเรื่อง → เครื่องนี้ → ตารางเตียง 2 คอลัมน์
  /// (เลื่อนได้ จำนวนเตียงตามโรงพยาบาล) → ปุ่มผูกติดล่าง
  @override
  Widget build(BuildContext context) {
    final all = _all;
    final freeCount = all.where((b) => !b.occupied).length;
    final beds = _onlyFree
        ? [
            for (final b in all)
              if (!b.occupied) b
          ]
        : all;
    final top = MediaQuery.of(context).padding.top;
    return ColoredBox(
      color: const Color(0xFFF7F7F7),
      child: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: CustomScrollView(slivers: [
              // hero สีสัน (ผู้ใช้ 2026-12-21 "ตกแต่ง hero สีสัน"): พื้นฟ้าไล่ ลอดใต้แถบสถานะ
              // รูปเตียง 3D (ชุดเดียวกับแอปหลัก) มุมขวา · ตัวขาว
              // การ์ดเครื่องนี้ลอยคร่อมขอบล่าง hero
              // หัวยุบได้ (ผู้ใช้ 2026-12-21 "ทำ sliver header ด้วย"): เลื่อนขึ้น = แผงฟ้าหดเป็นแถบบาง
              // หัวเรื่องเล็กลงค้างบนสุด · บรรทัดรอง รูปเตียง การ์ดเครื่องนี้จางหาย
              SliverPersistentHeader(
                pinned: true,
                delegate: _BindHeader(
                  top: top,
                  intro: _intro,
                  chip: _deviceChip(),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 10.0),
                sliver: SliverToBoxAdapter(
                  child: _appear(
                    _intro,
                    0.12,
                    0.45,
                    Row(children: [
                      Expanded(
                        child: Text('ห้องฉุกเฉิน $_total เตียง',
                            style: _bs(15.0, FontWeight.w700, color: _kGrey)),
                      ),
                      // จำนวนเตียงว่างอยู่ในปุ่มกรองอย่างเดียว (ผู้ใช้ 2026-12-21 "ว่าง x เอาไปใส่แค่ใน toggle")
                      _freeToggle(freeCount),
                    ]),
                  ),
                ),
              ),
              // กรองแล้วไม่มีเตียงว่าง (ผู้ใช้ 2026-12-21 "ทำ empty state สำหรับกรองแล้วไม่มีเลยด้วย")
              if (beds.isEmpty)
                SliverToBoxAdapter(child: _noFreeBeds())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 24.0),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14.0,
                      crossAxisSpacing: 12.0,
                      mainAxisExtent: 104.0,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => _appear(
                          _intro,
                          (0.18 + 0.045 * i).clamp(0.0, 0.8),
                          (0.55 + 0.045 * i).clamp(0.0, 1.0),
                          _bedTile(beds[i]),
                          from: const Offset(0.0, 24.0),
                          scale: 0.92),
                      childCount: beds.length,
                    ),
                  ),
                ),
            ]),
          ),
          // ปุ่มหลักติดล่าง
          Container(
            padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 16.0),
            decoration: const BoxDecoration(
              color: Color(0xFFF7F7F7),
              border: Border(top: BorderSide(color: _kEdge, width: 2.0)),
            ),
            child: _appear(_intro, 0.5, 0.9, _bindButton(),
                from: const Offset(0.0, 40.0)),
          ),
        ]),
      ),
    );
  }

  /// รหัสเครื่องนี้ (การ์ดขาวขอบเทา + ขอบล่างทึบ แบบ Duolingo) เต็มกว้าง
  Widget _deviceChip() => Container(
        padding: const EdgeInsets.fromLTRB(14.0, 12.0, 16.0, 12.0),
        // การ์ดธรรมดา (ผู้ใช้ 2026-12-21 "อันนี้เอาเป็นการ์ดธรรมดา"): ไม่ใช่ปุ่ม จึงไม่มีขอบล่างทึบแบบ Duolingo
        // ขาว มุมโค้ง 14 เส้นขอบบาง + เงาอ่อนให้ลอยจากแผงฟ้า
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(color: const Color(0xFFE6E8EB), width: 1.0),
          boxShadow: const [
            BoxShadow(
                color: Color(0x140B1B3F),
                blurRadius: 12.0,
                offset: Offset(0.0, 4.0)),
          ],
        ),
        child: Row(children: [
          const Icon(Icons.phone_android_rounded, size: 26.0, color: _kGrey),
          const SizedBox(width: 10.0),
          Text('เครื่องนี้', style: _bs(15.0, FontWeight.w500, color: _kGrey)),
          const Spacer(),
          Text(kBedsideDeviceId,
              style: _bs(18.0, FontWeight.w700, color: _kInk)),
        ]),
      );

  /// ช่องเตียง: เลขเตียงใหญ่ · มีผู้ป่วย/เตียงว่าง · เครื่องที่ผูกอยู่
  /// เลือกอยู่ = ขอบฟ้า พื้นฟ้าอ่อน (แบบตัวเลือกของ Duolingo)
  /// หน้าว่างเมื่อกรองเฉพาะเตียงว่างแล้วไม่เหลือเตียง: รูปเตียง 3D จาง + หัวเรื่อง + คำอธิบาย
  /// + ปุ่มรอง "แสดงทุกเตียง" (กดยุบแบบ Duolingo)
  Widget _noFreeBeds() => Padding(
        padding: const EdgeInsets.fromLTRB(32.0, 12.0, 32.0, 32.0),
        child: Column(children: [
          Opacity(
            opacity: 0.55,
            child: Transform.flip(
              flipX: true,
              child: Image.asset('assets/images/er_obs_bed.png',
                  width: 150.0,
                  height: 150.0,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium),
            ),
          ),
          const SizedBox(height: 4.0),
          Text('ตอนนี้ไม่มีเตียงว่าง',
              textAlign: TextAlign.center,
              style: _bs(20.0, FontWeight.w700, color: _kInk)),
          const SizedBox(height: 6.0),
          Text('ทุกเตียงมีผู้ป่วยอยู่ ยังผูกเครื่องกับเตียงที่มีผู้ป่วยได้',
              textAlign: TextAlign.center,
              style: _bs(15.0, FontWeight.w500, color: _kGrey)
                  .copyWith(height: 1.4)),
          const SizedBox(height: 18.0),
          _Press(
            depth: 3.0,
            onTap: () => setState(() => _onlyFree = false),
            builder: (v) => Container(
              height: 44.0,
              padding: const EdgeInsets.symmetric(horizontal: 22.0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: _kEdge, width: 2.0),
                boxShadow: [
                  BoxShadow(color: _kEdge, offset: Offset(0.0, 3.0 * (1.0 - v)))
                ],
              ),
              child: Text('แสดงทุกเตียง',
                  style: _bs(15.0, FontWeight.w700, color: _kInk)),
            ),
          ),
        ]),
      );

  /// ปุ่มสลับกรอง "เฉพาะเตียงว่าง": ชิป Duolingo กดยุบ · เปิด = เขียวมีเครื่องหมายถูก
  /// เปิดกรองแล้วเตียงที่เลือกไว้ถูกซ่อน = ยกเลิกการเลือก
  Widget _freeToggle(int count) {
    final on = _onlyFree;
    final edge = on ? _freeEdge : _kEdge;
    return Semantics(
      button: true,
      toggled: on,
      label: 'แสดงเฉพาะเตียงว่าง',
      child: _Press(
        depth: 3.0,
        onTap: () => setState(() {
          _onlyFree = !_onlyFree;
          final b = _sel == null ? null : _bedByCode(_sel!);
          if (_onlyFree && b != null && b.occupied) _sel = null;
        }),
        builder: (v) => Container(
          height: 34.0,
          padding: const EdgeInsets.fromLTRB(10.0, 0.0, 12.0, 0.0),
          decoration: BoxDecoration(
            color: on ? _freeFill : Colors.white,
            borderRadius: BorderRadius.circular(100.0),
            border: Border.all(color: edge, width: 2.0),
            boxShadow: [
              BoxShadow(color: edge, offset: Offset(0.0, 3.0 * (1.0 - v)))
            ],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
                on
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 18.0,
                color: on ? _freeInk : _kGrey),
            const SizedBox(width: 6.0),
            Text('เฉพาะเตียงว่าง',
                style:
                    _bs(13.0, FontWeight.w700, color: on ? _freeInk : _kInk)),
            const SizedBox(width: 6.0),
            // จำนวนเตียงว่าง
            Container(
              constraints: const BoxConstraints(minWidth: 20.0),
              height: 20.0,
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? _freeInk : const Color(0xFFE6E8EB),
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Text('$count',
                  style: _bs(12.0, FontWeight.w700,
                          color: on ? Colors.white : _kInk)
                      .copyWith(height: 1.0)),
            ),
          ]),
        ),
      ),
    );
  }

  /// สีการ์ดตามผู้ป่วยในเตียง (ผู้ใช้ 2026-12-21 "อันไหนว่างก็การ์ดสีเขียว ... ไม่ว่างสีเทา"
  /// แล้วแก้ "ทำไมมีผู้ป่วย แต่การ์ดเขียว"): เตียงว่าง (ไม่มีผู้ป่วย) = เขียว · มีผู้ป่วย = เทา
  /// เลือกอยู่ = ฟ้าแบบตัวเลือก Duolingo ทับสีเดิม · ทุกเตียงเลือกผูกได้
  /// คำบนการ์ด (ผู้ใช้ "ux writing"): มุมขวาบน = สถานะเตียง "ว่าง" / "มีผู้ป่วย"
  /// ล่าง = เครื่องที่ผูก "ยังไม่มีเครื่อง" / "เครื่อง BSD-21C0" / "เครื่องนี้"
  static const Color _freeFill = Color(0xFFE6F6EA),
      _freeEdge = Color(0xFF7BC895);
  static const Color _freeInk = Color(0xFF1B7034);
  static const Color _busyFill = Color(0xFFEFEFEF),
      _busyEdge = Color(0xFFDADADA);

  Widget _bedTile(BedsideBed b) {
    final sel = _sel == b.code;
    final mine = b.device == kBedsideDeviceId;
    final other = b.device != null && !mine;
    final free = !b.occupied;
    const blue = Color(0xFF1899D6);
    final edge = sel ? _kSel : (free ? _freeEdge : _busyEdge);
    final fill = sel ? _kSelFill : (free ? _freeFill : _busyFill);
    final codeC = sel ? blue : (free ? _kInk : const Color(0xFF6B7178));
    final stateC = sel ? blue : (free ? _freeInk : _kGrey);
    return Semantics(
      button: true,
      selected: sel,
      label: 'เตียง ${b.code} ${free ? 'ว่าง' : 'มีผู้ป่วย'}',
      // กดแล้วยุบลงจริง (ผู้ใช้ 2026-12-21 "ตอนกดเลือกเพิ่ม micro interaction ให้ปุ่มกดลงไปจริงๆ")
      child: _Press(
        depth: 4.0,
        onTap: () => setState(() => _sel = b.code),
        builder: (v) => Container(
          padding: const EdgeInsets.fromLTRB(14.0, 10.0, 12.0, 10.0),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: edge, width: 2.0),
            boxShadow: [
              BoxShadow(color: edge, offset: Offset(0.0, 4.0 * (1.0 - v)))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text(b.code,
                    style: _bs(30.0, FontWeight.w700, color: codeC)
                        .copyWith(height: 1.1)),
                const Spacer(),
                Icon(free ? Icons.check_circle_rounded : Icons.person_rounded,
                    size: 16.0, color: stateC),
                const SizedBox(width: 4.0),
                Text(free ? 'ว่าง' : 'มีผู้ป่วย',
                    style: _bs(14.0, FontWeight.w700, color: stateC)),
              ]),
              const Spacer(),
              Row(children: [
                // ไอคอนมือถือชุดเดียวกับการ์ด "เครื่องนี้" (ผู้ใช้ 2026-12-21 "เอาเป็นไอคอนมือถือเดียวกับ hero")
                // ยังไม่มีเครื่อง = มือถือขีดฆ่า
                Icon(
                    mine || other
                        ? Icons.phone_android_rounded
                        : Icons.mobile_off_rounded,
                    size: 16.0,
                    color: mine ? blue : _kGrey),
                const SizedBox(width: 5.0),
                Flexible(
                  child: Text(
                      mine
                          ? 'เครื่องนี้'
                          : (other ? 'เครื่อง ${b.device}' : 'ยังไม่มีเครื่อง'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _bs(13.0, FontWeight.w500,
                          color: mine ? blue : _kGrey)),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  /// ปุ่มหลักปุ่มเดียวของหน้า เต็มกว้าง: ฟ้า Duolingo · ยังไม่เลือกเตียง = ปุ่มเทาแตะไม่ได้
  Widget _bindButton() {
    final on = _sel != null;
    return Semantics(
      button: true,
      enabled: on,
      child: _Press(
        depth: 4.0,
        onTap: on ? _bind : null,
        builder: (v) => Container(
          height: 52.0,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? const Color(0xFF1899D6) : _kEdge,
            borderRadius: BorderRadius.circular(14.0),
            boxShadow: [
              BoxShadow(
                  color: on ? const Color(0xFF1270A0) : const Color(0xFFD0D0D0),
                  offset: Offset(0.0, 4.0 * (1.0 - v))),
            ],
          ),
          child: Text(on ? 'ผูกกับเตียง $_sel' : 'เลือกเตียงก่อน',
              style: _bs(18.0, FontWeight.w700,
                  color: on ? Colors.white : const Color(0xFFAFAFAF))),
        ),
      ),
    );
  }
}

/// ยืนยันผูกแทนเครื่องเดิม: ยกเลิก + ผูกแทน (แดง) ตามกติกายืนยันการกระทำที่ย้อนไม่ได้
class _RebindDialog extends StatelessWidget {
  const _RebindDialog({required this.bed, required this.device});

  final String bed;
  final String device;

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24.0, 22.0, 24.0, 20.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('เตียง $bed ผูกกับเครื่องอื่นอยู่',
                    style: _bs(20.0, FontWeight.w700, color: _kInk)),
                const SizedBox(height: 8.0),
                Text(
                    'ตอนนี้เตียงนี้ผูกกับเครื่อง $device ถ้าผูกเครื่องนี้แทน เครื่อง $device จะไม่แสดงข้อมูลเตียงนี้อีก',
                    style: _bs(15.0, FontWeight.w500, color: _kGrey)),
                const SizedBox(height: 18.0),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  _dlgBtn('ยกเลิก', Colors.white, _kEdge, _kInk,
                      () => Navigator.pop(context, false)),
                  const SizedBox(width: 10.0),
                  _dlgBtn('ผูกแทน', _kFtRed, const Color(0xFF932019),
                      Colors.white, () => Navigator.pop(context, true)),
                ]),
              ],
            ),
          ),
        ),
      );

  Widget _dlgBtn(
          String t, Color fill, Color deep, Color ink, VoidCallback tap) =>
      GestureDetector(
        onTap: tap,
        child: Container(
          height: 44.0,
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(12.0),
            border: fill == Colors.white
                ? Border.all(color: _kEdge, width: 2.0)
                : null,
            boxShadow: [BoxShadow(color: deep, offset: const Offset(0.0, 4.0))],
          ),
          child: Text(t, style: _bs(16.0, FontWeight.w700, color: ink)),
        ),
      );
}

/// หน้าเตียงว่าง (ผู้ใช้ 2026-12-21 "ทำหน้า free state ด้วยว่าเตียงนี้ว่าง")
/// ผืน 1650×750 ชุดเดียวกับป้าย: พื้นขาวไล่เทาอมฟ้าอ่อน (ไม่ใช้สีระดับความเร่งด่วน เพราะไม่มีผู้ป่วย)
/// ซ้าย = รูปเตียง 3D เต็มใบ ชุดเดียวกับแอปหลัก (er_obs_bed · er_ov_bed_pop ครอปเตียงขาด) · ขวา = "เตียงว่าง" ตัวใหญ่ + พร้อมรับผู้ป่วยใหม่
/// ป้ายเตียงอยู่ข้างหัวเรื่อง · มุมขวาล่าง = ปุ่ม i เมนู (เปลี่ยนเตียง / กลับหน้าผู้ป่วยเมื่อเปิดดูจากเมนู)
class _BedsideVacant extends StatefulWidget {
  const _BedsideVacant(
      {required this.bed, required this.onRebind, this.onBack});

  final String bed;
  final VoidCallback onRebind;

  /// มี = เปิดดูจากเมนูของหน้าผู้ป่วย (ปุ่มกลับหน้าผู้ป่วย)
  final VoidCallback? onBack;

  @override
  State<_BedsideVacant> createState() => _BedsideVacantState();
}

class _BedsideVacantState extends State<_BedsideVacant>
    with TickerProviderStateMixin {
  bool _menu = false;

  /// ท่าเข้า (ผู้ใช้ 2026-12-21 "เพิ่ม appear motion ให้กับทุกอย่าง"): แผงเขียวเลื่อนเข้าจากขวา
  /// → รูปเตียงเข้าจากซ้าย → ข้อความลอยขึ้น → ป้ายเตียงเด้งลงบนเตียง → ปุ่ม i
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      MediaQuery.of(context).disableAnimations
          ? _intro.value = 1.0
          : _intro.forward();
    });
  }

  /// idle ป้ายเลขเตียง: ลอยขึ้นลงช้า ๆ + เอียงซ้ายขวาเล็กน้อย วนต่อเนื่อง
  /// (ผู้ใช้ 2026-12-21 "เพิ่ม idle motion ป้ายเตียง")
  late final AnimationController _idle = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3200))
    ..repeat();

  @override
  void dispose() {
    _intro.dispose();
    _idle.dispose();
    super.dispose();
  }

  /// เส้นแบ่งส่วนบนผืน: ซ้าย 0–680 ขาว (รูปเตียง) · ขวา 680–ขอบจอ แผงเขียวสูงเต็มจอ
  /// (ผู้ใช้ 2026-12-21 "เพิ่ม container แบ่ง section สีเขียว" → "ผิด container สูงเต็มจอ"
  /// → "แบ่งขวากว้างกว่าเล็กน้อย ไม่เอากว้าง 50 50": ขวาราว 59%)
  static const double _split = 680.0;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFE6ECF2)],
          ),
        ),
        child: Stack(children: [
          // แผงเขียวเต็มความสูงจอ จรดขอบขวา (วางระดับจอ ให้ชนขอบจริงแม้สัดส่วนจอต่างผืน)
          Positioned.fill(
            child: LayoutBuilder(builder: (context, box) {
              final k = math.min(box.maxWidth / _kW, box.maxHeight / _kH);
              final ox = (box.maxWidth - _kW * k) / 2.0;
              return Stack(children: [
                Positioned(
                  left: ox + _split * k,
                  top: 0.0,
                  right: 0.0,
                  bottom: 0.0,
                  child: _appear(
                      _intro, 0.0, 0.45, const ColoredBox(color: _kDone),
                      from: const Offset(360.0, 0.0)),
                ),
              ]);
            }),
          ),
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: _kW,
                height: _kH,
                child: Stack(children: [
                  // ซ้าย: รูปเตียง + ป้ายเลขเตียงบนเตียง กลางส่วนซ้าย
                  Positioned(
                    left: 0.0,
                    top: 0.0,
                    bottom: 0.0,
                    width: _split,
                    child: Center(
                      child: SizedBox(
                        width: 560.0,
                        height: 600.0,
                        child: Stack(clipBehavior: Clip.none, children: [
                          Positioned.fill(
                            top: 60.0,
                            child: _appear(
                                _intro,
                                0.12,
                                0.6,
                                Image.asset('assets/images/er_obs_bed.png',
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.medium),
                                from: const Offset(-80.0, 0.0)),
                          ),
                          // ป้ายเลขเตียงตั้งอยู่บนเตียง (ผู้ใช้ "เอาไว้บนเตียง") ใหญ่ 1.5 เท่า ("เล็กไป")
                          Positioned(
                            left: 0.0,
                            right: 0.0,
                            top: 40.0,
                            child: Center(
                              child: _appear(
                                  _intro,
                                  0.4,
                                  0.8,
                                  from: const Offset(0.0, -40.0),
                                  scale: 0.7,
                                  AnimatedBuilder(
                                    animation: _idle,
                                    child: SizedBox(
                                      height: 150.0,
                                      child: FittedBox(
                                          child: _bedPlateFor(widget.bed)),
                                    ),
                                    builder: (context, child) {
                                      // ปิดการเคลื่อนไหวในเครื่อง = นิ่ง
                                      if (MediaQuery.of(context)
                                          .disableAnimations) {
                                        return child!;
                                      }
                                      final a = _idle.value * 2.0 * math.pi;
                                      return Transform.translate(
                                        offset:
                                            Offset(0.0, -10.0 * math.sin(a)),
                                        child: Transform.rotate(
                                          angle:
                                              0.03 * math.sin(a + math.pi / 2),
                                          alignment: Alignment.bottomCenter,
                                          child: child,
                                        ),
                                      );
                                    },
                                  )),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                  // ขวา: ข้อความกลางแผงเขียว · ตัวขาวบน #1B7034 = 6.15:1
                  Positioned(
                    left: _split,
                    top: 0.0,
                    bottom: 0.0,
                    right: 0.0,
                    child: Center(
                      child: _appear(
                          _intro,
                          0.28,
                          0.75,
                          from: const Offset(0.0, 50.0),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('เตียงว่าง',
                                  style: _bs(140.0, FontWeight.w700,
                                          color: Colors.white)
                                      .copyWith(height: 1.15)),
                              Text('พร้อมรับผู้ป่วยใหม่',
                                  style: _bs(46.0, FontWeight.w500,
                                      color: Colors.white)),
                              const SizedBox(height: 22.0),
                              SizedBox(
                                width: 620.0,
                                child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.only(top: 2.0),
                                        child: Icon(Icons.info_outline_rounded,
                                            size: 28.0, color: _kOnDone),
                                      ),
                                      const SizedBox(width: 10.0),
                                      Expanded(
                                        child: Text(
                                            'ข้อมูลผู้ป่วยจะขึ้นเองเมื่อรับผู้ป่วยเข้าเตียงนี้ใน HOSxP+',
                                            style: _bs(24.0, FontWeight.w500,
                                                color: _kOnDone)),
                                      ),
                                    ]),
                              ),
                            ],
                          )),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          // ปุ่ม i มุมขวาล่าง (บนแผงเขียว = ขาวโปร่ง) → เมนูเล็ก
          if (!_menu)
            Positioned(
              right: 10.0,
              bottom: 8.0,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _menu = true),
                child: _appear(
                    _intro,
                    0.8,
                    1.0,
                    scale: 0.6,
                    const Padding(
                      padding: EdgeInsets.all(6.0),
                      child: Icon(Icons.info_rounded,
                          size: 34.0, color: Color(0x99FFFFFF)),
                    )),
              ),
            )
          else
            Positioned(
              right: 12.0,
              bottom: 12.0,
              child: SafeArea(child: _vacantMenu()),
            ),
        ]),
      );

  Widget _vacantMenu() {
    Widget btn(String t, VoidCallback tap) => GestureDetector(
          onTap: tap,
          child: Container(
            margin: const EdgeInsets.only(left: 6.0),
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F3F4),
              borderRadius: BorderRadius.circular(100.0),
            ),
            child: Text(t, style: _bs(13.0, FontWeight.w500, color: _kInk)),
          ),
        );
    return Container(
      width: 320.0,
      padding: const EdgeInsets.fromLTRB(12.0, 8.0, 6.0, 10.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 12.0)
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('เครื่องนี้ผูกกับเตียง ${widget.bed}',
                  style: _bs(13.0, FontWeight.w700, color: _kInk)),
            ),
            GestureDetector(
              onTap: () => setState(() => _menu = false),
              child: const Padding(
                padding: EdgeInsets.all(4.0),
                child: Icon(Icons.close_rounded, size: 18.0),
              ),
            ),
          ]),
          const SizedBox(height: 6.0),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (widget.onBack != null) btn('กลับหน้าผู้ป่วย', widget.onBack!),
            btn('เปลี่ยนเตียง', widget.onRebind),
          ]),
        ],
      ),
    );
  }
}

/// ปุ่มกดยุบแบบ Duolingo: กดค้าง = ตัวปุ่มเลื่อนลงเท่าความหนา ขอบล่างทึบหดหาย ปล่อยแล้วเด้งกลับ
/// [builder] รับ v (0 = ปกติ, 1 = กดลงสุด) ไว้ลดความหนาขอบล่าง · แตะได้ = สั่นเบา
class _Press extends StatefulWidget {
  const _Press({required this.depth, required this.builder, this.onTap});

  final double depth;
  final Widget Function(double v) builder;
  final VoidCallback? onTap;

  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool _down = false;
  int? _ptr;
  Offset _at = Offset.zero;
  DateTime _since = DateTime(0);
  Timer? _release;

  /// มือถือ (ผู้ใช้ 2026-12-21 "micro interaction ต้องสำหรับมือถือสิ ตอนนี้ปุ่มโดนกดลงต่อเมื่อ hold click"):
  /// ใช้นิ้วแตะจอตรง ๆ (Listener) ยุบทันที ไม่รอตัวแยกแตะ/เลื่อน (ในรายการเลื่อนได้ รอ 100 ms)
  /// แตะเร็วก็ยังเห็นยุบอย่างน้อย 110 ms · นิ้วลากเกิน 12 = เลื่อนรายการ เด้งกลับ
  void _press(PointerDownEvent e) {
    if (widget.onTap == null || _ptr != null) return;
    _release?.cancel();
    _ptr = e.pointer;
    _at = e.position;
    _since = DateTime.now();
    setState(() => _down = true);
  }

  void _lift() {
    _ptr = null;
    final held = DateTime.now().difference(_since).inMilliseconds;
    _release?.cancel();
    _release = Timer(Duration(milliseconds: math.max(0, 110 - held)), () {
      if (mounted) setState(() => _down = false);
    });
  }

  @override
  void dispose() {
    _release?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Listener(
      onPointerDown: _press,
      onPointerMove: (e) {
        if (e.pointer == _ptr && (e.position - _at).distance > 12.0) _lift();
      },
      onPointerUp: (e) {
        if (e.pointer == _ptr) _lift();
      },
      onPointerCancel: (e) {
        if (e.pointer == _ptr) _lift();
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: on
            ? () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              }
            : null,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: _down ? 1.0 : 0.0),
          duration: Duration(milliseconds: _down ? 50 : 140),
          curve: Curves.easeOut,
          builder: (context, v, _) => Transform.translate(
            offset: Offset(0.0, widget.depth * v),
            child: widget.builder(v),
          ),
        ),
      ),
    );
  }
}

/// หัวหน้าผูกเตียงแบบยุบได้: กาง = แผงฟ้าไล่สี (มุมล่างโค้ง 12) หัวเรื่อง 28 + บรรทัดรอง
/// + รูปเตียง 3D หันซ้าย + การ์ดเครื่องนี้คร่อมขอบล่าง · ยุบ = แถบฟ้า 56 หัวเรื่อง 19
/// (ผู้ใช้ 2026-12-21 "ตกแต่ง hero สีสัน" "hero text เยอะไป" "ไม่เอาวงกลมตกแต่ง"
/// "หันเตียงไปอีกฝั่ง" "hero rounded มันเยอะไป" "ทำ sliver header ด้วย")
class _BindHeader extends SliverPersistentHeaderDelegate {
  _BindHeader({required this.top, required this.intro, required this.chip});

  final double top;
  final Animation<double> intro;
  final Widget chip;

  static const double _blueMax = 140.0, _blueMin = 56.0, _chipOver = 34.0;

  @override
  double get maxExtent => top + _blueMax + _chipOver;

  @override
  double get minExtent => top + _blueMin;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final range = maxExtent - minExtent;
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final blueH = top + _blueMax + (_blueMin - _blueMax) * t;
    final fade = (1.0 - t * 1.8).clamp(0.0, 1.0);
    final title = 28.0 + (19.0 - 28.0) * t;
    return _appear(
      intro,
      0.0,
      0.4,
      from: const Offset(0.0, -20.0),
      Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: 0.0,
          right: 0.0,
          top: 0.0,
          height: blueH,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1CB0F6), Color(0xFF1480C2)],
              ),
              borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(12.0 * (1.0 - t))),
            ),
          ),
        ),
        // รูปเตียง 3D หันซ้าย มุมขวา (จางและเลื่อนขึ้นตอนยุบ)
        Positioned(
          // ขยับเข้าจากขอบขวา ไม่ให้เตียงล้นจอ
          right: 16.0,
          top: top + 22.0 - 40.0 * t,
          width: 120.0,
          height: 120.0,
          child: Opacity(
            opacity: fade,
            child: Transform.flip(
              flipX: true,
              child: Image.asset('assets/images/er_obs_bed.png',
                  fit: BoxFit.contain, filterQuality: FilterQuality.medium),
            ),
          ),
        ),
        Positioned(
          left: 20.0,
          right: 130.0 * (1.0 - t) + 20.0 * t,
          top: top + 22.0 + (12.0 - 22.0) * t,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ผูกเครื่องนี้กับเตียง',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _bs(title, FontWeight.w700, color: Colors.white)
                      .copyWith(height: 1.25)),
              if (fade > 0.0)
                Opacity(
                  opacity: fade,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text('เลือกเตียงที่ติดเครื่องนี้',
                        style: _bs(16.0, FontWeight.w500,
                            color: const Color(0xF2FFFFFF))),
                  ),
                ),
            ],
          ),
        ),
        // การ์ดเครื่องนี้คร่อมขอบล่างแผงฟ้า (จางตอนยุบ)
        if (fade > 0.0)
          Positioned(
            left: 20.0,
            right: 20.0,
            top: blueH - 26.0,
            child: Opacity(opacity: fade, child: IgnorePointer(child: chip)),
          ),
      ]),
    );
  }

  @override
  bool shouldRebuild(covariant _BindHeader old) =>
      old.top != top || old.chip != chip || old.intro != intro;
}
