// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

/// กดบันทึกสัญญาณชีพแล้วช่องบังคับยังว่าง: แสดงข้อความเตือนใต้ช่อง
bool _wfVsReqShow = false;

/// ซักประวัติแบบ stepper: หน้าที่เปิดอยู่ (0 อาการสำคัญ 1 สัญญาณชีพ 2 แพ้ยา บุหรี่ สุรา)
int _hxPage = 0;

/// การรับเข้าห้อง ER (ขั้นคัดกรองพยาบาล) แบบ stepper: หน้าที่เปิดอยู่
/// (0 อาการสำคัญ 1 ระดับความรู้สึกตัว 2 ความเร่งด่วน · มือถือมี 3 สรุปก่อนบันทึก)
int _admPage = 0;

/// เคส (HN) เจ้าของผลประเมินคัดกรองที่กรอกค้างอยู่ · เปลี่ยนเคส = ล้างก่อนเริ่ม (_admFresh)
String? _admFor;

/// มือถือ ซักประวัติ: (ชื่อหน้า, กรอกครบ) ของแต่ละหน้าจากรอบ build ล่าสุด · hero/จุดบอกหน้าอ่าน
List<(String, bool)> _hxPhoneMeta = const [];

/// เปิดซักประวัติจากปุ่ม "วัดซ้ำ": หน้าที่ต้องการ (1 = สัญญาณชีพ) ใช้ตอนเริ่มรอบใหม่ของเคส
int? _hxJumpTo;

/// ประวัติการวัด V/S ในหน้าภาพรวม: กางอยู่ไหม (เริ่มหุบ)
bool _vsHistOpen = false;

/// ตัวเลื่อนรายการของฟอร์ม: ListView ใหม่ (เปลี่ยนหน้า) เริ่มที่ 0 เสมอ
final ScrollController _hxScroll = ScrollController(keepScrollOffset: false);

/// เคสที่บันทึกซักประวัติแล้ว (HN) ใช้สรุปช่องที่ขาดใน F9
final Set<String> _hxSaved = {};

/// ซักประวัติที่บันทึกแล้วของแต่ละเคส (HN → รายการ เรียงตามเวลา) บันทึกเพิ่มได้เรื่อย ๆ
/// แต่ละครั้งเก็บเป็น ชื่อช่อง → ค่า (แสดงในแท็บพยาบาลของหน้าคัดกรอง)
final Map<String, List<Map<String, String>>> _hxRecs = {};

/// state ของส่วนนี้ (ใช้ได้ทั้ง library ผ่าน _ErFlowHomeWidgetState)
mixin _FeaturesWorkflowWorkflowRailState on State<ErFlowHomeWidget> {
  /// แผง workflow ยังแสดงอยู่ (ระหว่างหุบกลับก็ยังต้องมีเนื้อหา)
  bool _wfShown = false;

  /// กางเสร็จแล้ว ใส่เนื้อหาจริงได้
  bool _wfReady = false;

  /// ความสูงของรางขั้นตอน (วัดจริง) ใช้เป็นจุดเริ่มตอนขยาย
  double _wfRailH = 470.0;

  /// ความสูงการ์ดฟอร์มเมื่อวางในแผง workflow ที่กาง (null = ความสูงปกติ)
  double? _flipFill;
}

/// แถบปุ่มล่างของแผง workflow: toast ลอยเหนือแถบนี้ในแผงขวา ไม่ทับปุ่ม
final GlobalKey _wfBtnKey = GlobalKey();

/// สถานะกาง/หุบที่แอนิเมชันใช้ (ตาม _speechOpen ช้าไป 1 เฟรม ดู patient_page)
final ValueNotifier<bool> _wfGo = ValueNotifier(false);

/// ช่องที่เลือกในรางหุบ: วัดตำแหน่งให้พื้นรางขาว morph ไปเป็นแท็บของเมนูนั้นตอนกาง
final GlobalKey _wfSelKey = GlobalKey();

/// รางขั้นตอนขวา: กว้างเท่ารางแท็บซ้าย (100) · สูงช่องคำนวณตามจอ (ตั้งใน LayoutBuilder)
const double _wfRailW = 100.0;
double _wfCellH = 72.0;

extension _FeaturesWorkflowWorkflowRailPart on _ErFlowHomeWidgetState {
  /// snackbar แบบ Google มุม 8 ตัวขาว ไม่มีปุ่มปิด หายเอง
  /// error = พื้นเทาเข้ม + ไอคอนแดงอ่อน F28B82 · สำเร็จ = พื้นเขียวทึบ + ติ๊กขาว
  void _wfToast(String msg, {bool error = false, bool anchored = true}) {
    final m = ScaffoldMessenger.of(context);
    // วางในแผงขวา เหนือแถบปุ่ม (กว้างเท่าปุ่ม) · หาแถบไม่เจอ / แผงกำลังปิด = กลางล่าง
    EdgeInsets? margin;
    final box = anchored ? _wfBtnKey.currentContext?.findRenderObject() : null;
    if (box is RenderBox && box.attached) {
      final o = box.localToGlobal(Offset.zero);
      final screen = MediaQuery.sizeOf(context);
      margin = EdgeInsets.fromLTRB(
          o.dx + 16.0,
          0.0,
          screen.width - o.dx - box.size.width + 16.0,
          screen.height - o.dy - MediaQuery.paddingOf(context).bottom);
    }
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      width: margin == null ? 400.0 : null,
      margin: margin,
      elevation: 0.0,
      duration: Duration(milliseconds: error ? 4000 : 2500),
      backgroundColor:
          error ? const Color(0xFF3C4043) : const Color(0xFF188038),
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      content: Row(children: [
        Icon(error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            size: 20.0, color: error ? const Color(0xFFF28B82) : Colors.white),
        const SizedBox(width: 12.0),
        Expanded(
          child: Text(msg,
              style: _t(14.0, color: Colors.white, weight: FontWeight.w500)),
        ),
      ]),
    ));
  }

  /// ความคืบหน้าของขั้น i: (กรอกแล้ว, ทั้งหมด) นับเฉพาะเคสที่กำลังพูดบันทึก
  (int, int) _clyStep(int i) {
    final ls = _stepLabels(i);
    if (_speechHn != _caseP().hn) return (0, ls.length);
    return (ls.where((l) => _fieldDone(i, l)).length, ls.length);
  }

  /// ขั้น i บันทึกแล้วหรือยัง (เมนูมือถือ): กดบันทึกแล้ว หรือกรอกครบโดยมีค่าที่กรอกจริง
  /// ขั้นที่ทุกช่องไม่บังคับ (ตรวจร่างกาย) ยังไม่แตะ = ยังไม่บันทึก
  bool _wfStepSaved(int i) {
    if (_speechHn != _caseP().hn) return false;
    if (_speechDone.contains(i)) return true;
    final (ok, n) = _clyStep(i);
    return n > 0 &&
        ok == n &&
        _filled[i].values.any((v) => v.trim().isNotEmpty);
  }

  /// รางซ้าย = workflow: ไอคอนขั้น + วงความคืบหน้า · แตะเพื่อเปิดผู้ช่วยที่ขั้นนั้น
  /// bg: false = ไม่วาดพื้นขาว (ตอนกาง/หุบ พื้นขาวเป็นชั้น morph แยก ดู patient_page)
  Widget _clyRail({bool bg = true}) {
    final done = [
      for (final i in _stepOrder)
        if (_clyStep(i).$2 > 0 && _clyStep(i).$1 == _clyStep(i).$2) i
    ].length;
    // ขั้นปัจจุบัน = ขั้นแรก (ตามลำดับที่แสดง) ที่ยังไม่ครบ
    var cur = _stepOrder.last;
    for (final i in _stepOrder) {
      if (!(_clyStep(i).$2 > 0 && _clyStep(i).$1 == _clyStep(i).$2)) {
        cur = i;
        break;
      }
    }
    // ไม่มีขั้นที่เลือกไว้ก่อน: ไฮไลต์เฉพาะตอนกำลังเปิดขั้นนั้นอยู่
    cur = _speechOpen && _speechHn == _caseP().hn ? _speechStep : -1;
    // แถบขาวชิดขอบขวาจอ มุมโค้งเฉพาะด้านซ้าย · ขั้นที่เลือก = pill ฟ้าอ่อน
    // ขนาด/ระยะเท่ารางในแผงที่กางแล้ว (กว้าง 80 ขั้นแรกชิดบน) ไอคอนจึงไม่ขยับตอนกาง/หุบ
    return Container(
      width: _wfRailW,
      padding: const EdgeInsets.fromLTRB(0.0, 0.0, 6.0, 8.0),
      decoration: bg
          ? const BoxDecoration(
              color: _panel,
              borderRadius:
                  BorderRadius.horizontal(left: Radius.circular(20.0)),
            )
          : null,
      // สูงช่องตามที่มี แบบรางซ้าย (46–72) ให้ครบทุกขั้นในจอเดียว
      child: LayoutBuilder(builder: (context, box) {
        _wfRailFit(box.maxHeight, reserve: 56.0);
        return SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final i in _stepOrder)
              if (!_hxSubHidden(i)) ...[
                if (i != _firstStep) _railLine(_stepPos(i) <= done),
                _clyRailItem(i, cur),
                if (_tplOn && i == _speechStep) _tplSubmenu(),
                if (_accAfter(i)) ...[
                  _railLine(_stepPos(i) < done),
                  _accidentRailItem(),
                ],
              ],
            // ใบรับรองแพทย์: มีเมนูของแพทย์ (พยาบาล) = เป็นเมนูย่อยในนั้น · ไม่มี = ช่องท้ายราง
            if (_mcAlone) ...[
              _railLine(false),
              _medCertRailItem(),
            ],
            // Consult (แพทย์และพยาบาล): ช่องท้ายราง
            _railLine(false),
            _consultRailItem(),
          ]),
        );
      }),
    );
  }

  /// สูงช่องในรางขวา = แบบรางซ้าย: แบ่งความสูงตามจำนวนขั้น (+ อุบัติเหตุ) 46–72
  /// reserve = ที่ของปุ่มหุบ/กางใต้ราง · หุบ/กางใช้ความสูงเท่ากัน ไอคอนไม่ขยับ
  void _wfRailFit(double h, {double reserve = 0.0}) {
    if (!h.isFinite) return;
    // ขั้นของบทบาท + ช่องวาดภาพใต้ตรวจร่างกาย
    // (ช่องอุบัติเหตุเอาออกจากรางแพทย์ 2026-10-19: พยาบาลคัดกรองบันทึกอุบัติเหตุ)
    final n = _stepOrder.where((i) => !_hxSubHidden(i)).length +
        (_stepOrder.any(_accAfter) ? 1 : 0) +
        (_stepOrder.any((i) => _steps[i].$2 == 'ตรวจร่างกาย') ? 1 : 0) +
        // ช่องใบรับรองแพทย์ท้ายราง (ไม่มีเมนูของแพทย์)
        (_mcAlone ? 1 : 0) +
        // ช่อง Consult ท้ายราง (ทุกบทบาทที่มีราง)
        1;
    // ต่ำสุด 56 = ไอคอน 34 + ชื่อ 1 บรรทัด ไม่ล้นช่อง (46 เดิมไอคอนล้นขึ้นบน)
    _wfCellH = ((h - reserve - 8.0) / n - 4.0).clamp(56.0, 72.0);
  }

  /// ปุ่ม "อุบัติเหตุ": เปิดใน workflow panel (panel ยังไม่กาง = กางก่อน)
  /// บันทึกแล้ว = หน้าดูข้อมูล · ยังไม่บันทึก = ฟอร์ม
  /// เช็ก _accSaved ตอนกด (ไม่ใช่ค่าที่จับไว้ตอน build)
  void _openAccidentPane() {
    final p = _caseP();
    // ฟอร์มของเคสนี้เปิดอยู่ = ไม่สร้างใหม่ ค่าที่กำลังกรอกไม่หาย
    if (_accPaneClose != null && _speechOpen && _speechHn == p.hn) return;
    // เปิดฟอร์มเสมอ (บันทึกแล้วก็แก้ต่อในฟอร์ม) · ข้อมูลที่บันทึกแล้วดูได้ที่หน้าอุบัติเหตุแผงซ้าย
    // (หน้าดูข้อมูลแบบการ์ดในแผงขวาเดิม เลิกใช้ 2026-11-10)
    _openAccidentEditPane();
  }

  /// กาง workflow panel ของเคสปัจจุบัน + ทิ้ง pane อุบัติเหตุเดิม
  _P _accPaneReset() {
    final p = _caseP();
    if (!_speechOpen || _speechHn != p.hn) {
      _openSpeech(step: _speechHn == p.hn ? _speechStep : null);
    }
    _accPaneDrop();
    return p;
  }

  /// ฟอร์มอุบัติเหตุเดิม (เพิ่มใหม่ / แก้ไข) · โหลดร่างหรือค่าที่บันทึกไว้
  void _openAccidentEditPane() {
    final p = _accPaneReset();
    final (form, close) = _accidentForm(
      p,
      embedded: true,
      done: (save) {
        if (!mounted) return;
        // done ถูกเรียกก่อน _accFinish เก็บลง _accStore จึงห้ามอาศัย _accSaved
        // หลังบันทึก · บันทึก = ไปหน้าดูข้อมูล (อ่าน _accStore ตอน build ซึ่งเก็บแล้ว)
        // ปิดฟอร์ม: เคยบันทึกไว้ = กลับหน้าดูข้อมูล · ยังไม่เคย = ปิด pane
        // ปิดฟอร์ม = ปิด pane (ไม่เปิดหน้าดูข้อมูลแผงขวาแล้ว)
        setState(() {
          _accPaneClose = null;
          _accPane = null;
        });
      },
    );
    setState(() {
      _accPaneClose = close;
      _accPane = KeyedSubtree(
        // PageStorageKey: ไม่รับตำแหน่งเลื่อนค้างจากฟอร์มขั้นอื่น
        key: PageStorageKey('acc-${p.hn}'),
        child: form,
      );
    });
  }

  /// ทิ้ง Accident pane
  /// ถ้าเป็นฟอร์มที่ยังไม่บันทึก จะเก็บ draft ตามระบบเดิม
  void _accPaneDrop() {
    _drawPaneOn = false;
    _mcPaneOn = false;
    _csPaneOn = false;
    _symPaneOn = false;
    _accPaneClose?.call(false, false);
    _accPane = null;
    _accPaneClose = null;
  }

  /// Additional patient action; does not change the required workflow count.
  /// จำนวนขั้นที่ทำครบ (ใช้ระบายเส้น timeline ในราง)
  int get _railDoneN => [
        for (final i in _stepOrder)
          if (_clyStep(i).$2 > 0 && _clyStep(i).$1 == _clyStep(i).$2) i
      ].length;

  /// ช่องว่างระหว่างขั้นในราง (แบบรางแท็บซ้าย ไม่มีเส้น timeline)
  Widget _railLine(bool passed) => const SizedBox(height: 4.0);

  /// ช่องขั้นในราง แบบรางแท็บซ้าย: ไอคอน + ชื่อ · ที่เลือก = pill ฟ้าอ่อน
  /// ครบ = เช็กเขียว · กรอกบางส่วน = วงความคืบหน้าบางรอบไอคอน
  Widget _railCell({
    required IconData icon,
    required String label,
    required bool on,
    bool complete = false,
    double? progress,
    bool joined = false,
    bool first = false,
    Widget? below,
    double belowH = 0.0,
  }) {
    final ink = complete ? _green : (on ? _blue : _ink3);
    return _railCellBody(
        below: below,
        belowH: below == null ? 0.0 : belowH,
        icon: icon,
        label: label,
        on: on,
        complete: complete,
        progress: progress,
        joined: joined,
        first: first,
        ink: ink);
  }

  Widget _railCellBody({
    required IconData icon,
    required String label,
    required bool on,
    required bool complete,
    required double? progress,
    required bool joined,
    required bool first,
    required Color ink,
    Color? fill,
    Widget? below,
    double belowH = 0.0,
  }) {
    // ที่เลือก = แผ่นขาวบนพื้นเทา แบบรางแท็บซ้าย
    // joined (แผงกาง): ชิดซ้ายต่อกับแผงเนื้อหา มุมเว้าบน/ล่าง
    final cell = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      // กว้างเต็มรางทั้งตอนหุบ/กาง: ชื่อขั้นตัดบรรทัดเหมือนกัน ช่องสูงเท่ากัน ไม่เลื่อน
      width: double.infinity,
      // ขนาดเท่ารางซ้าย: สูงตามที่มี ไอคอน 24 ชื่อ 10.5 บรรทัดเดียว
      // มีเมนูย่อย = แผ่นขาวยืดลงครอบเมนูย่อยด้วย (แบบรางซ้าย ข้อมูลผู้ป่วย → EMR)
      // สูงตายตัวเสมอ (AnimatedContainer เทียบ null ↔ ค่าไม่ได้) · เมนูย่อยละ 48 + ท้าย 4
      height: _wfCellH + belowH,
      decoration: BoxDecoration(
        // ต่อกับแผง = ขาว · บนแถบขาว (หุบ) = ฟ้าอ่อนให้เห็นว่าเลือก
        color: on
            // รางหุบ: ไม่มี pill ฟ้า (เคยโผล่ 1–2 เฟรมก่อนกางแล้วหาย = กะพริบ) · แท็บขาวมาจาก morph
            ? (fill ?? (joined ? _panel : _panel.withValues(alpha: 0.0)))
            : _panel.withValues(alpha: 0.0),
        borderRadius: joined
            ? const BorderRadius.horizontal(right: Radius.circular(16.0))
            : BorderRadius.circular(16.0),
      ),
      // ตอนหุบ morph บีบช่องเหลือสูงเดียว: ตัดส่วนเมนูย่อยทิ้ง ไม่ล้น
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: 0.0,
          maxHeight: double.infinity,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: _wfCellH,
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      // ไอคอนขั้นที่เลือกบนรางกาง: เป้าของแอนิเมชันบันทึกสำเร็จ
                      key: on && joined ? _wfSelIconKey : null,
                      width: 34.0,
                      height: 34.0,
                      child: Stack(alignment: Alignment.center, children: [
                        if (progress != null && !complete)
                          TweenAnimationBuilder<double>(
                            tween: Tween(end: progress),
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            builder: (context, v, _) => SizedBox.expand(
                              child: CircularProgressIndicator(
                                value: v,
                                strokeWidth: 2.0,
                                strokeCap: StrokeCap.round,
                                backgroundColor:
                                    v > 0 ? _line : Colors.transparent,
                                color: _blue,
                              ),
                            ),
                          ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          transitionBuilder: (child, anim) =>
                              ScaleTransition(scale: anim, child: child),
                          // ไอคอน Phosphor: ไม่เลือก = Regular · เลือก = Fill · ครบ = เช็กวง (Fill)
                          child: switch ((complete, _solarSteps[label])) {
                            (true, _) => _SolarIcon('ถูกต้อง',
                                key: const ValueKey(true),
                                size: 24.0,
                                stroke: 1.5,
                                color: ink,
                                paths: _solarSteps['ถูกต้อง']!.$2),
                            (false, final sol?) => _SolarIcon(label,
                                // คีย์คงที่: เปลี่ยนเส้น↔ทึบตอนเลือกทันที ไม่เล่น scale (เล่นเฉพาะตอนครบ)
                                key: const ValueKey(false),
                                size: 24.0,
                                stroke: 1.5,
                                color: ink,
                                grow: on ? 0.0 : 0.5,
                                paths: on ? sol.$2 : sol.$1),
                            _ => Icon(
                                complete ? Icons.check_circle_rounded : icon,
                                key: ValueKey(complete),
                                size: 24.0,
                                color: ink),
                          },
                        ),
                      ]),
                    ),
                    // ชื่อยาว (การรับเข้าห้อง ER): 2 บรรทัด ตัวเล็กลง ให้พอช่องสูง 56
                    SizedBox(height: _stepShown(label).length > 17 ? 2.0 : 4.0),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Text(_stepShown(label),
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: _t(_stepShown(label).length > 17 ? 9.0 : 10.5,
                                  color: on ? _inkTitle : _ink3,
                                  weight:
                                      on ? FontWeight.w700 : FontWeight.w500)
                              .copyWith(height: 1.05)),
                    ),
                  ]),
            ),
            if (below != null) below,
          ]),
        ),
      ),
    );
    if (!joined && on) return KeyedSubtree(key: _wfSelKey, child: cell);
    if (!joined || !on) return cell;
    // มุมเว้าตรงรอยต่อกับแผง: วาดเฉพาะเนื้อขาว (ไม่มีแผ่นเทาทับ = ไม่เห็นเสี้ยวเทาบนฉาก/พื้น)
    // แสดงตลอด: ระหว่างกาง แท็บอยู่ในพื้นขาวที่ morph อยู่แล้ว มุมจึงกลืนไป ไม่กะพริบตอนจบ
    Widget fillet({required bool top}) => SizedBox(
          width: 16.0,
          height: 16.0,
          child: CustomPaint(painter: _ConcaveCorner(top: top)),
        );
    return Stack(clipBehavior: Clip.none, children: [
      // แท็บที่ต่อกับแผง: แอนิเมชันบันทึกสำเร็จเติมเขียวตรงนี้ด้วย
      KeyedSubtree(key: _wfSelCellKey, child: cell),
      // ขั้นแรกชิดขอบบน ไม่มีมุมเว้าด้านบน
      if (!first) Positioned(left: 0.0, top: -16.0, child: fillet(top: true)),
      Positioned(left: 0.0, bottom: -16.0, child: fillet(top: false)),
    ]);
  }

  /// เปิดหน้าแนะนำ "วาดภาพ" ในแผง workflow (hero + ขั้นตอน + เริ่ม)
  void _openDrawPane() {
    _accPaneReset();
    setState(() {
      _drawPaneOn = true;
      _accPane = KeyedSubtree(
        key: const PageStorageKey('draw-intro'),
        child: Builder(builder: (_) => _drawIntroPane()),
      );
    });
  }

  /// เมนูย่อยในแผ่นขาวของขั้น แบบรางซ้าย (EMR/การส่งตรวจ): ข้อความล้วน
  /// เลือกอยู่ = pill ฟ้าอ่อน ตัวกรมท่าหนา
  Widget _railSub(String text, bool on, VoidCallback onTap) => _Press(
        scale: 0.98,
        radius: 8.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            ErFeedback.tap();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 44.0,
            margin: const EdgeInsets.fromLTRB(8.0, 0.0, 6.0, 4.0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? const Color(0xFFE2EAF8) : Colors.transparent,
              borderRadius: BorderRadius.circular(8.0),
            ),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              style: _t(13.0,
                  color: on ? _blue : _ink2,
                  weight: on ? FontWeight.w700 : FontWeight.w500),
              // คำเดียวยาว (Continuation) ห้ามหักกลางคำ: ย่อให้พอดีบรรทัดเดียว
              child: text.contains(' ')
                  ? Text(text, textAlign: TextAlign.center)
                  : FittedBox(
                      fit: BoxFit.scaleDown, child: Text(text, maxLines: 1)),
            ),
          ),
        ),
      );

  /// ชื่อขั้นที่แสดง (key ขั้นคงเดิม): พยาบาล "ออกจาก ER" แสดงเป็น "จำหน่าย"
  String _stepShown(String label) => switch (label) {
        'ออกจาก ER' => 'จำหน่าย',
        // พยาบาล: ช่องหลักของกลุ่มซักประวัติ 2026-10-20 (เมนูย่อยยังเป็น ซักประวัติ)
        'ซักประวัติ' => 'การซักประวัติ',
        // พยาบาล: สังเกตอาการ + การพยาบาล ยุบเป็น Observe 2026-10-20
        'สังเกตอาการ' => 'Observe',
        'วินิจฉัย' => 'การวินิจฉัย',
        _ => label,
      };

  /// พยาบาล: ช่องอุบัติเหตุต่อจากขั้นคัดกรอง (แพทย์ไม่มี 2026-10-19)
  bool _accAfter(int i) =>
      ErSession.instance.isNurse && _steps[i].$2 == 'ซักประวัติ';

  /// พยาบาล: เมนูซักประวัติรวม การรับเข้าห้อง ER (คัดกรอง) เป็นเมนูย่อย 2026-10-20
  /// (AIS ย้ายไปอุบัติเหตุ > ความรุนแรง 2026-11-10)
  /// ขั้นย่อยไม่แสดงเป็นช่องในราง · เลือกขั้นย่อยอยู่ = ช่องซักประวัติเลือกอยู่
  static const _hxSubs = ['ซักประวัติ', 'คัดกรอง'];
  bool _hxGroup(int i) =>
      ErSession.instance.isNurse &&
      i >= 0 &&
      i < _steps.length &&
      _hxSubs.contains(_steps[i].$2);

  /// พยาบาล: ขั้นของแพทย์ที่คีย์แทนได้ รวมเป็นเมนูย่อยใต้ช่อง "เมนูของแพทย์" (ช่อง = ขั้นแรกของกลุ่ม)
  static const _drSubs = ['ประวัติ HPI', 'สั่งการรักษา', 'หัตถการ', 'วินิจฉัย'];

  /// ใบรับรองแพทย์เป็นช่องเดี่ยวท้ายราง เมื่อไม่มีกลุ่ม "เมนูของแพทย์" (แพทย์)
  /// มีกลุ่ม (พยาบาล) = อยู่เป็นเมนูย่อยสุดท้ายของเมนูของแพทย์
  bool get _mcAlone => !_stepOrder.any(_drGroup);
  bool _drGroup(int i) =>
      ErSession.instance.isNurse &&
      i >= 0 &&
      i < _steps.length &&
      _drSubs.contains(_steps[i].$2);
  bool _hxSubHidden(int i) =>
      (_hxGroup(i) && _steps[i].$2 != 'ซักประวัติ') ||
      (_drGroup(i) && _steps[i].$2 != _drSubs.first);

  Widget _accidentRailItem({bool joined = false}) {
    final patient = _caseP();
    final saved = _accSaved(patient.hn);
    final on = _speechOpen &&
        _accPane != null &&
        !_drawPaneOn &&
        !_mcPaneOn &&
        !_symPaneOn;
    return Semantics(
      button: true,
      label: 'อุบัติเหตุ${saved ? ' บันทึกแล้ว' : ''}',
      child: Tooltip(
        message: saved ? 'ดูข้อมูลอุบัติเหตุ' : 'บันทึกข้อมูลอุบัติเหตุ',
        // ไม่มี ripple/ย่อเด้ง (เหตุผลเดียวกับ _clyRailItem)
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            ErFeedback.tap();
            _openAccidentPane();
          },
          child: _railCell(
            icon: Icons.car_crash_outlined,
            label: 'อุบัติเหตุ',
            on: on,
            complete: saved && !on,
            joined: joined,
            // เปิดอยู่ = ขั้นย่อย 3 กลุ่มแบบเมนูซักประวัติ · แตะ = ไปหน้าแรกของกลุ่ม
            // (หน้าดูข้อมูลที่บันทึกแล้ว: แตะ = เปิดฟอร์มแก้ไขที่กลุ่มนั้น)
            below: on && joined
                ? ValueListenableBuilder<int>(
                    valueListenable: _accRailPage,
                    builder: (_, pg, __) {
                      final editing = _accPaneClose != null;
                      return Column(mainAxisSize: MainAxisSize.min, children: [
                        // pg ติดลบ = หน้าแนะนำของขั้นย่อย -(pg+1)
                        for (final (gi, (name, a, b)) in _accRailSubs.indexed)
                          _railSub(
                              name,
                              editing &&
                                  (pg < 0 ? -pg - 1 == gi : pg >= a && pg <= b),
                              () {
                            if (!editing) _openAccidentEditPane();
                            _accRailGo.value = gi;
                          }),
                        const SizedBox(height: 4.0),
                      ]);
                    },
                  )
                : null,
            // เมนูย่อยละ 48 + ท้าย 4 (ชุดเดียวกับเมนูซักประวัติ)
            belowH: _accRailSubs.length * 48.0 + 4.0,
          ),
        ),
      ),
    );
  }

  /// ปุ่ม "ใบรับรองแพทย์": เปิดรายการ/ฟอร์มใบรับรองใน workflow panel (ใช้ช่อง _accPane)
  void _openMedCertPane() {
    if (_mcPaneOn && _speechOpen && _speechHn == _caseP().hn) {
      setState(() {
        _detailTab = _mcTab;
        _mcLiveOff = false;
      });
      return;
    }
    final p = _accPaneReset();
    setState(() {
      // แผงซ้าย = ตัวอย่างใบรับรอง (กระดาษ A4 ตามที่กรอก) คู่กับฟอร์มแผงขวา
      _detailTab = _mcTab;
      _mcLiveOff = false;
      _mcPaneOn = true;
      _accPane = KeyedSubtree(
        key: PageStorageKey('mc-${p.hn}'),
        child: Builder(builder: (_) => _mcTabBody(edit: true)),
      );
    });
  }

  /// ปุ่ม "Consult": เปิดหน้าแนะนำ/ฟอร์มส่ง Consult ใน workflow panel (ใช้ช่อง _accPane แบบใบรับรอง)
  void _openConsultPane() {
    if (_csPaneOn && _speechOpen && _speechHn == _caseP().hn) {
      setState(() => _detailTab = _csTab);
      return;
    }
    final p = _accPaneReset();
    setState(() {
      // แผงซ้าย = รายละเอียด Consult ที่ส่งแล้ว คู่กับฟอร์มแผงขวา
      _detailTab = _csTab;
      _csPaneOn = true;
      _accPane = KeyedSubtree(
        key: PageStorageKey('cs-${p.hn}'),
        child: Builder(builder: (_) => _csBody()),
      );
    });
  }

  Widget _consultRailItem({bool joined = false}) {
    final on = _speechOpen && _accPane != null && _csPaneOn;
    return Semantics(
      button: true,
      label: 'Consult',
      child: Tooltip(
        message: 'ส่งข้อมูลเคสปรึกษาแพทย์แผนก',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            ErFeedback.tap();
            _openConsultPane();
          },
          child: _railCell(
            icon: Icons.forum_outlined,
            label: 'Consult',
            on: on,
            complete: false,
            joined: joined,
          ),
        ),
      ),
    );
  }

  Widget _medCertRailItem({bool joined = false}) {
    final on = _speechOpen && _accPane != null && _mcPaneOn;
    return Semantics(
      button: true,
      label: 'ใบรับรองแพทย์',
      child: Tooltip(
        message: 'ออกหรือดูใบรับรองแพทย์',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            ErFeedback.tap();
            _openMedCertPane();
          },
          child: _railCell(
            icon: Icons.description_outlined,
            label: 'ใบรับรองแพทย์',
            on: on,
            complete: false,
            joined: joined,
          ),
        ),
      ),
    );
  }

  Widget _clyRailItem(int i, int cur, {bool joined = false}) {
    final (ok, n) = _clyStep(i);
    final complete = n > 0 && ok == n;
    // เปิดแผงอุบัติเหตุอยู่ = ขั้นอื่นไม่ถูกเลือก (เลือกได้ทีละช่อง)
    final label = _steps[i].$2;
    // ซักประวัติ (พยาบาล): ขั้นย่อยในกลุ่มเลือกอยู่ = ช่องนี้เลือกอยู่
    final hxParent = label == 'ซักประวัติ' && _hxGroup(i);
    // เมนูของแพทย์ (พยาบาล): ช่องแทนกลุ่ม HPI สั่งการรักษา หัตถการ วินิจฉัย
    final drParent = label == _drSubs.first && _drGroup(i);
    // ใบรับรองแพทย์เปิดอยู่ (เมนูย่อยของเมนูของแพทย์) = ช่องเมนูของแพทย์เลือกอยู่
    final mcIn = drParent && _speechOpen && _mcPaneOn && _accPane != null;
    final on = (i == cur ||
                (hxParent && _hxGroup(cur)) ||
                (drParent && _drGroup(cur))) &&
            _accPane == null ||
        mcIn;
    final active = _speechOpen &&
            (_speechStep == i ||
                (hxParent && _hxGroup(_speechStep)) ||
                (drParent && _drGroup(_speechStep))) &&
            _accPane == null ||
        mcIn;
    final hxSubs = hxParent && joined && active;
    final drSubs = drParent && joined && active;
    // Observe (พยาบาล): เมนูย่อย สังเกตอาการ (รับเข้า → กิจกรรมพยาบาล) · สรุปผล (ผล หมายเหตุ วินิจฉัย)
    final obsSubs = label == 'สังเกตอาการ' && joined && active;
    // จำหน่าย (พยาบาล): เมนูย่อย ออกจาก ER (สภาพผู้ป่วย วันเวลาออก) · นัดหมาย (แบบเมนูย่อยอุบัติเหตุ)
    final dcSeq = label == 'ออกจาก ER' && joined && active ? _uiSeq : null;
    final dcAppt = dcSeq == null ? null : _apptIntroPageOf(dcSeq);
    final dcSubs = dcAppt != null;
    final dcOnAppt = dcSubs && _inApptSub(dcSeq!, _pageAt(dcSeq));
    // ตรวจร่างกาย: เลือกอยู่ = เมนูย่อย ผลตรวจ / วาดภาพ ในแผ่นขาวเดียวกัน
    final drawOn = _speechOpen && _accPane != null && _drawPaneOn;
    final subs = joined &&
        label == 'ตรวจร่างกาย' &&
        _speechOpen &&
        _speechStep == i &&
        (_accPane == null || _drawPaneOn);
    // ไม่มี ripple/ย่อเด้ง (_Press): รางหุบถูกซ่อนทันทีที่เริ่มกาง ripple จะขาดกลางคัน (กะพริบ)
    // และช่องที่ย่ออยู่ทำให้ปลายทาง morph ส่าย · การกาง + morph เป็น feedback ของการแตะแล้ว
    return GestureDetector(
      // กดได้ทั้งช่อง (วง + ป้ายชื่อ) ไม่ต้องเล็งให้โดนวง
      behavior: HitTestBehavior.opaque,
      onTap: () {
        ErFeedback.tap();
        // เมนูของแพทย์ (พยาบาล): รับคำสั่งจากแพทย์เด้งหลังเปิดขั้น (_openSpeech)
        // ไปขั้นอื่น = ออกจาก template (sub menu ผูกกับขั้น Order Set)
        if (i != _speechStep) _tplOpen = null;
        _accPaneDrop();
        _openSpeech(step: i);
      },
      child: _railCell(
        below: subs
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                _railSub('PE/ROS', !drawOn, () {
                  _accPaneDrop();
                  _openSpeech(step: i);
                }),
                _railSub('วาดภาพ', drawOn, _openDrawPane),
                const SizedBox(height: 4.0),
              ])
            : hxSubs
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    for (final k in _hxSubs)
                      for (var j = 0; j < _steps.length; j++)
                        if (_steps[j].$2 == k)
                          _railSub(
                              switch (k) {
                                'ความรุนแรง AIS' => 'AIS',
                                'ซักประวัติ' => 'ซักประวัติ',
                                _ => _stepShown(k),
                              },
                              _speechStep == j, () {
                            _accPaneDrop();
                            _openSpeech(step: j);
                          }),
                    const SizedBox(height: 4.0),
                  ])
                : drSubs
                    ? Column(mainAxisSize: MainAxisSize.min, children: [
                        for (final k in _drSubs)
                          for (var j = 0; j < _steps.length; j++)
                            if (_steps[j].$2 == k)
                              _railSub(
                                  _stepShown(k), _speechStep == j && !_mcPaneOn,
                                  () {
                                _accPaneDrop();
                                _openSpeech(step: j);
                              }),
                        // ใบรับรองแพทย์: เมนูย่อยสุดท้าย เปิดในแผงเดียวกัน
                        _railSub('ใบรับรองแพทย์', _mcPaneOn, _openMedCertPane),
                        const SizedBox(height: 4.0),
                      ])
                    : obsSubs
                        ? ValueListenableBuilder<int>(
                            valueListenable: _obsRailSub,
                            builder: (_, sub, __) => Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // แตะ = หน้าแนะนำของเมนูย่อยนั้นก่อน (design rule P4 แบบอุบัติเหตุ)
                                  for (final (k, name) in _obsRailSubs.indexed)
                                    // ชื่อยาว: เว้นวรรคให้ตัดเป็น 2 บรรทัดแทนการย่อตัวอักษร
                                    _railSub(
                                        name.replaceFirst('พยาบาลวินิจฉัย',
                                            'พยาบาล วินิจฉัย'),
                                        sub == k, () {
                                      _accPaneDrop();
                                      _openSpeech(step: i);
                                      _obsRailSub.value = k;
                                      _obsRailGo.value = k;
                                      setState(() => _uiIdx = 0);
                                    }),
                                  const SizedBox(height: 4.0),
                                ]),
                          )
                        : dcSubs
                            ? Column(mainAxisSize: MainAxisSize.min, children: [
                                // แตะ = หน้าแนะนำของขั้น (บอกสภาพผู้ป่วย วันเวลาออก)
                                _railSub('ออกจาก ER', !dcOnAppt,
                                    () => _pageGo(dcSeq!, 0)),
                                // แตะ = หน้าแนะนำนัดหมาย + แผงซ้ายเปิดหน้านัดหมาย
                                _railSub('นัดหมาย', dcOnAppt, () {
                                  _pageGo(dcSeq!, dcAppt!);
                                  setState(() => _detailTab = _apptTab);
                                }),
                                const SizedBox(height: 4.0),
                              ])
                            : null,
        belowH: dcSubs
            ? 48.0 * 2 + 4.0
            : obsSubs
                ? 48.0 * _obsRailSubs.length + 4.0
                : drSubs
                    ? 48.0 * (_drSubs.length + 1) + 4.0
                    : hxSubs
                        // เมนูย่อยละ 48 + ท้าย 4 (ซักประวัติ คัดกรอง)
                        ? 48.0 * _hxSubs.length + 4.0
                        : 100.0,
        icon: drParent ? Icons.medical_services_outlined : _steps[i].$1,
        label: drParent ? 'เมนูของแพทย์' : label,
        on: on || active || subs || hxSubs || drSubs || obsSubs || dcSubs,
        // ช่องกลุ่ม: ไม่ใช้ความคืบหน้าของ HPI (ขั้นย่อยแต่ละขั้นมีของตัวเอง)
        complete: !drParent && complete,
        progress: drParent || n == 0 ? null : ok / n,
        joined: joined,
        first: i == _firstStep,
      ),
    );
  }

  /// workflow ที่กางออกทับหุ่น: รายการขั้นซ้าย + ผู้ช่วยของขั้นที่เลือก
  Widget _clyWorkflowOpen() {
    // แบบรางแท็บซ้าย (กลับด้าน): พื้นเทา · เนื้อหาเป็นแผ่นขาวมุม 20
    // รางขั้นตอนขวาบนพื้นเทา ขั้นที่เลือกเป็นแผ่นขาวต่อกับแผงเนื้อหา
    // ไม่มีพื้นราง (ลอยบนพื้นหน้า) · แผงเนื้อหาขาว
    return Container(
      clipBehavior: Clip.none,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // รายการขั้นอยู่ขวา (แผงชิดขวาจอ) · เนื้อหาซ้าย
        // ระหว่างกางออกเป็นแผงว่าง เนื้อหาจริง (ฟอร์ม) ค่อยจางเข้าตอนกางเสร็จ
        // สร้างฟอร์มทั้งก้อนในเฟรมแรกทำจอค้าง animation เลยกระตุก
        // ไม่ใช้ skeleton: skeleton ใช้เฉพาะข้อมูลที่รอโหลดจาก server
        Expanded(
          // มุมขวาของแผงโค้งตามจังหวะกาง (เริ่มเหลี่ยม ต่อกับพื้นรางเป็นแผ่นเดียว)
          child: Builder(builder: (context) {
            final pr = 20.0 * _WfProgress.of(context);
            return Container(
              // ขั้นแรกเลือกอยู่ = มุมบนขวาเหลี่ยม ต่อกับแท็บขั้นเป็นแผ่นเดียว
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.horizontal(
                        left: const Radius.circular(20.0),
                        right: Radius.circular(pr))
                    .copyWith(
                        // ขั้นย่อยในกลุ่มซักประวัติ (พยาบาล) = แท็บซักประวัติ ช่องแรก ต่อกันเหมือนกัน
                        topRight: (_speechStep == _firstStep ||
                                    _hxGroup(_speechStep)) &&
                                _accPane == null
                            ? Radius.zero
                            : Radius.circular(pr)),
              ),
              clipBehavior: Clip.antiAlias,
              // เนื้อหาเข้า: จางขึ้น + เลื่อนขึ้นเล็กน้อย (เข้าที่นุ่ม) · ออก: จางเร็วก่อนแผงหด
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                reverseDuration: const Duration(milliseconds: 140),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position:
                        Tween(begin: const Offset(0.0, 0.025), end: Offset.zero)
                            .animate(a),
                    child: c,
                  ),
                ),
                child: !_wfReady
                    ? const SizedBox.expand(key: ValueKey('wf-empty'))
                    : _accPane != null
                        // ฟอร์มอุบัติเหตุ: กรอบแผงเดียวกัน (แอนิเมชันบันทึกสำเร็จ + หน้าสำเร็จ)
                        ? KeyedSubtree(
                            key: const ValueKey('wf-acc'),
                            child: Stack(children: [
                              Positioned.fill(
                                child: IgnorePointer(
                                    child: SizedBox(key: _wfPanelKey)),
                              ),
                              // ใบรับรอง: สร้างใหม่ทุก build (สลับรายการ/ฟอร์มตาม _mcDraft)
                              Positioned.fill(
                                  child: _mcPaneOn
                                      ? KeyedSubtree(
                                          key: _accPane!.key,
                                          child: _mcTabBody(edit: true))
                                      // Consult: สร้างใหม่ทุก build เหมือนใบรับรอง
                                      : _csPaneOn
                                          ? KeyedSubtree(
                                              key: _accPane!.key,
                                              child: _csBody())
                                          : _accPane!),
                            ]))
                        : KeyedSubtree(
                            key: const ValueKey('wf-body'),
                            // กรอบแผงสำหรับแอนิเมชันบันทึกสำเร็จ (ทุกบทบาท/ทุกขั้น รวมหน้าพยาบาล)
                            child: Stack(children: [
                              Positioned.fill(
                                child: IgnorePointer(
                                    child: SizedBox(key: _wfPanelKey)),
                              ),
                              Positioned.fill(
                                  child: _tplOn ? _tplBody() : _clyGuideBody()),
                            ])),
              ),
            );
          }),
        ),
        Container(
          width: _wfRailW,
          // ขั้นแรกชิดขอบบนแผง (แท็บที่เลือกต่อกับแผงเป็นแผ่นเดียว) · ช่องสูงพอ ไอคอนไม่ล้น
          padding: const EdgeInsets.fromLTRB(0.0, 0.0, 6.0, 8.0),
          // คิดความสูงช่องจากความสูงรางทั้งหมด (เท่ารางหุบ) ไม่ใช่ที่เหลือหลังปุ่มหุบ
          // ไม่งั้นตอนกาง/หุบ สองรางสูงช่องไม่เท่ากัน ไอคอนซ้อนเหลื่อม (crossfade)
          child: LayoutBuilder(builder: (context, outer) {
            _wfRailFit(outer.maxHeight, reserve: 56.0);
            return Column(children: [
              Expanded(
                child: LayoutBuilder(builder: (context, box) {
                  return SingleChildScrollView(
                    child: Column(children: [
                      for (final i in _stepOrder)
                        if (!_hxSubHidden(i)) ...[
                          if (i != _firstStep)
                            _railLine(_stepPos(i) <= _railDoneN),
                          _clyRailItem(i, _speechStep, joined: true),
                          // เปิด template อยู่: หัวข้อ progress note เป็น sub menu ใต้ขั้นนี้
                          if (_tplOn && i == _speechStep) _tplSubmenu(),
                          if (_accAfter(i)) ...[
                            _railLine(_stepPos(i) < _railDoneN),
                            _accidentRailItem(joined: true),
                          ],
                        ],
                      if (_mcAlone) ...[
                        _railLine(false),
                        _medCertRailItem(joined: true),
                      ],
                      _railLine(false),
                      _consultRailItem(joined: true),
                    ]),
                  );
                }),
              ),
              // ปุ่มหุบแผง: ล่างสุดของรายการขั้น นิ้วเอื้อมถึงง่าย
              const SizedBox(height: 8.0),
              _wfToggleBtn(open: true),
            ]);
          }),
        ),
      ]),
    );
  }

  /// ปุ่มหุบ/กางแผง workflow ล่างสุดของรางขั้นตอน
  /// แผงกางอยู่ = หุบ (») · หุบอยู่ = กางขั้นปัจจุบัน («)
  Widget _wfToggleBtn({required bool open}) => Tooltip(
        message: open ? 'หุบแผง' : 'กางแผง',
        child: _Press(
          child: GestureDetector(
            onTap: open ? _closeSpeech : () => _openSpeech(step: _speechStep),
            child: Container(
              width: 44.0,
              height: 36.0,
              decoration: BoxDecoration(
                gradient: _glossWhite,
                borderRadius: BorderRadius.circular(100.0),
                border: Border.all(color: _line),
                boxShadow: _glossLift(const Color(0xFF0B1B3F)),
              ),
              foregroundDecoration: const _InnerGloss(100.0),
              child: Icon(
                  open
                      ? Icons.keyboard_double_arrow_right_rounded
                      : Icons.keyboard_double_arrow_left_rounded,
                  size: 20.0,
                  color: _blue),
            ),
          ),
        ),
      );

  /// เนื้อหาผู้ช่วยของขั้นที่เลือก (เดิมอยู่แถบล่าง) วางในแผง workflow ที่กางออก

  static const String _wfVsReqLabel = 'การแพ้ยา / การสูบบุหรี่ / การดื่มสุรา';

  /// ปุ่มปฏิเสธทั้งหมด (ขวามือหัวการ์ด): เลือกตัวแรกของแต่ละกลุ่ม = ไม่แพ้ยา ไม่สูบ ไม่ดื่ม
  Widget _wfNoneAll(Map<String, String> hx) {
    final gs = _localGroups[_wfVsReqLabel]!;
    final none = [for (final g in gs) g.$2.first].join(' · ');
    final on = hx[_wfVsReqLabel] == none;
    void toggle() {
      HapticFeedback.selectionClick();
      setState(() => on ? hx.remove(_wfVsReqLabel) : hx[_wfVsReqLabel] = none);
    }

    // ปุ่ม tonal แบบเดียวกับปุ่มหัวการ์ดขั้นอื่น (ดูการส่งตรวจ สแกนจอ พูด)
    return _triIconBtn(
        on ? Icons.undo_rounded : Icons.do_not_disturb_on_outlined,
        on ? 'ยกเลิกปฏิเสธ' : 'ปฏิเสธทั้งหมด',
        toggle);
  }

  /// ชื่อหัวข้อที่แสดงเป็นคำนาม (คีย์ข้อมูลเดิมไม่เปลี่ยน)
  String _wfNoun(String name) => switch (name) {
        'ตั้งครรภ์' => 'การตั้งครรภ์',
        'ให้นมบุตร' => 'การให้นมบุตร',
        'G6PD' => 'ภาวะพร่อง G6PD',
        'FP' => 'การวางแผนมีครอบครัว',
        _ => name,
      };

  /// แถวตั้งค่าแบบ Google: ไอคอนนำ ชื่อหัวข้อ (+ * บังคับ) ค่าที่เลือกเป็นบรรทัดรอง
  /// ยังไม่เลือก = "ยังไม่เลือก" (กดบันทึกแล้วยังว่าง = แดง)
  Widget _wfSettingRow(String name, String? value,
      {required VoidCallback onTap, bool req = false, bool missing = false}) {
    final label = _wfNoun(name);
    final icon = switch (name) {
      'การแพ้ยา' => Icons.medication_outlined,
      'การสูบบุหรี่' => Icons.smoking_rooms_outlined,
      'การดื่มสุรา' => Icons.wine_bar_outlined,
      'ตั้งครรภ์' => Icons.pregnant_woman_outlined,
      'ให้นมบุตร' => Icons.child_care_outlined,
      'FP' => Icons.family_restroom_outlined,
      // ปัจจัยเสี่ยงของอุบัติเหตุ
      'แอลกอฮอล์' => Icons.wine_bar_outlined,
      'สารเสพติด' => Icons.medication_liquid_outlined,
      'เข็มขัดนิรภัย' => Icons.airline_seat_recline_normal_outlined,
      'หมวกนิรภัย' => Icons.sports_motorsports_outlined,
      _ => Icons.bloodtype_outlined,
    };
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(children: [
          // ไอคอนในวงกลมแบบแถว V/S: เลือกแล้ว = เขียวอ่อน · ยังว่าง = ฟ้าอ่อน (บังคับแต่ว่าง = แดงอ่อน)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 40.0,
            height: 40.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: missing
                  ? _red.withValues(alpha: 0.12)
                  : value != null
                      ? _green.withValues(alpha: 0.12)
                      : _blue.withValues(alpha: 0.08),
            ),
            child: Icon(icon,
                size: 20.0,
                color: missing
                    ? _red
                    : value != null
                        ? _green
                        : _blue),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: label,
                    style: _t(14.5, color: _inkTitle, weight: FontWeight.w500)),
                if (req) TextSpan(text: ' *', style: _t(14.5, color: _red)),
              ])),
              const SizedBox(height: 2.0),
              Text(value ?? 'ยังไม่เลือก',
                  style: _t(13.0,
                      color: value != null
                          ? _blue
                          : missing
                              ? _red
                              : _ink3,
                      weight: FontWeight.w500)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, size: 22.0, color: _ink3),
        ]),
      ),
    );
  }

  /// เลือกข้อความจากวงล้อ: sheet ลอยแบบเดียวกับตอนเลือกค่า V/S
  /// (การ์ดขาวมุม 20 เว้นขอบ · แถบเลือกกลาง · ปุ่ม ยกเลิก / เลือก มุม 12)
  void _wheelPick(String title, List<String> opts, String? cur,
          ValueChanged<String> on) =>
      _wheelPickSeq([(title, opts, cur, on)]);

  /// วงล้อหลายข้อต่อกันแบบ sheet V/S: กด "ถัดไป" = บันทึกข้อนี้ ปิด sheet
  /// แล้วเปิด sheet ข้อถัดไปต่อทันที · ข้อสุดท้ายของชุด = "เสร็จ" · ข้อเดียว = "เลือก"
  void _wheelPickSeq(
      List<(String, List<String>, String?, ValueChanged<String>)> steps,
      {bool chained = false}) {
    if (steps.isEmpty) return;
    HapticFeedback.selectionClick();
    final (title, opts, cur, on) = steps.first;
    final nextTitle = steps.length > 1 ? steps[1].$1 : null;
    var at = cur == null ? 0 : opts.indexOf(cur).clamp(0, opts.length - 1);
    _placedSheet<void>(
      context: context,
      // การ์ดลอย + ghost ย้ายตำแหน่ง มาจาก _placedSheet
      constraints: const BoxConstraints(maxWidth: 520.0),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 16.0),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title,
                  style: _t(17.0, color: _inkTitle, weight: FontWeight.w700)),
              const SizedBox(height: 8.0),
              SizedBox(
                height: 220.0,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    height: 44.0,
                    decoration: BoxDecoration(
                      color: _panelSoft,
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  ListWheelScrollView.useDelegate(
                    controller: FixedExtentScrollController(initialItem: at),
                    itemExtent: 44.0,
                    diameterRatio: 1.8,
                    perspective: 0.004,
                    useMagnifier: true,
                    magnification: 1.18,
                    overAndUnderCenterOpacity: 0.35,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (i) {
                      HapticFeedback.selectionClick();
                      at = i;
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: opts.length,
                      builder: (_, i) => Center(
                        child: Text(opts[i],
                            style: _t(17.0,
                                color: _inkTitle, weight: FontWeight.w600)),
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12.0),
              Row(children: [
                Expanded(
                  child: SizedBox(
                    height: 48.0,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFDADCE0)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.0)),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('ยกเลิก',
                          style:
                              _t(14.0, color: _ink2, weight: FontWeight.w600)),
                    ),
                  ),
                ),
                const SizedBox(width: 10.0),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 48.0,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _blue,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.0)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        on(opts[at]);
                        // แบบ sheet V/S: ปิดแล้วเปิดข้อถัดไปต่อเลย
                        if (nextTitle != null) {
                          WidgetsBinding.instance.addPostFrameCallback((_) =>
                              _wheelPickSeq(steps.sublist(1), chained: true));
                        }
                      },
                      child: Text(
                          nextTitle != null
                              ? 'ถัดไป  $nextTitle'
                              : chained
                                  ? 'เสร็จ'
                                  : 'เลือก',
                          style: _t(15.0,
                              color: Colors.white, weight: FontWeight.w700)),
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  /// ช่องที่ HOSxP ถามคู่กับสัญญาณชีพ: รอบเอว เส้นรอบศีรษะ ตั้งครรภ์/ให้นมบุตร/G6PD
  /// FP และแพ้ยา/สูบบุหรี่/ดื่มสุรา · เก็บลงฟอร์มขั้นซักประวัติ (ค่าเดียวกันทั้งสองที่)
  Widget _wfVsMoreCard() {
    final hx = _filled[7];
    final female = erCaseOf(_caseP().hn).sex.startsWith('ห');
    // รอบเอว เส้นรอบศีรษะ อยู่ในการ์ด V/S (วงล้อ) แล้ว: คัดค่าลงฟอร์มซักประวัติ
    for (final (k, label) in const [
      ('waist', 'รอบเอว'),
      ('head', 'เส้นรอบศีรษะ'),
    ]) {
      final v = _triCtl(k).text.trim();
      if (v.isEmpty) {
        hx.remove(label);
      } else {
        hx[label] = v;
      }
    }

    // มือถือ: แถวแบบฟอร์มมือถือชุดเดียวกับหน้าสัญญาณชีพ (ชื่อซ้าย ค่าขวา เส้นคั่นเต็มกว้าง ไม่มีไอคอน/ลูกศร)
    // (ผู้ใช้ 2026-12-17 · หน้าแพ้ยา บุหรี่ สุรา ให้เข้าชุดกับหน้าสัญญาณชีพ)
    final ph = _ptPhone;
    Widget row(String name, String? value,
            {bool req = false,
            bool missing = false,
            required VoidCallback onTap}) =>
        !ph
            ? _wfSettingRow(name, value,
                req: req, missing: missing, onTap: onTap)
            : InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48.0),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(children: [
                      Text.rich(TextSpan(children: [
                        TextSpan(
                            text: _wfNoun(name), style: _t(14.0, color: _ink2)),
                        if (req)
                          TextSpan(text: ' *', style: _t(14.0, color: _red)),
                      ])),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Text(
                            value ?? (missing ? 'ต้องเลือก' : 'ยังไม่เลือก'),
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(14.0,
                                color: value != null
                                    ? _inkTitle
                                    : missing
                                        ? _red
                                        : _ink3)),
                      ),
                    ]),
                  ),
                ),
              );
    // ข้อ 2 ตัวเลือก: ปุ่มวงกลมคู่ท้ายแถว สื่อด้วยไอคอน + สี ไม่ใช้ตัวหนังสือ (ผู้ใช้ 2026-12-17 "use color and icon")
    // ✕ = ไม่มี (เลือกแล้ว = กรมท่า) · ✓ = มี (เลือกแล้ว = แดง เพราะเป็นภาวะที่ต้องระวัง) · ยังไม่ตอบ = กรอบเทาทั้งคู่
    // แตะปุ่มที่เลือกอยู่ซ้ำ = ยกเลิก กลับเป็นยังไม่ตอบ (ผู้ใช้ 2026-12-17 "allow unselect")
    Widget toggleRow(String name, bool? yes, ValueChanged<bool?> set) {
      Widget opt(IconData ic, bool v, String tip) {
        final on = yes == v;
        final c = v ? _red : _blue;
        return Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: Semantics(
            button: true,
            selected: on,
            label: tip,
            child: _Press(
              radius: 100.0,
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  set(on ? null : v);
                },
                // ไอคอน + คำสั้น (ผู้ใช้ 2026-12-17 "also add text")
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 36.0,
                  padding: const EdgeInsets.fromLTRB(10.0, 0.0, 14.0, 0.0),
                  decoration: BoxDecoration(
                    color: on ? c : _panel,
                    borderRadius: BorderRadius.circular(100.0),
                    border: Border.all(
                        color: on ? c : const Color(0xFFDADCE0), width: 1.0),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    AnimatedScale(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutBack,
                      scale: on ? 1.0 : 0.85,
                      child: Icon(ic,
                          size: 18.0,
                          color: on ? Colors.white : const Color(0xFFB0B5BD)),
                    ),
                    const SizedBox(width: 4.0),
                    Text(tip,
                        style: _t(13.0, color: on ? Colors.white : _ink2)),
                  ]),
                ),
              ),
            ),
          ),
        );
      }

      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52.0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 8.0),
          child: Row(children: [
            Expanded(child: Text(_wfNoun(name), style: _t(14.0, color: _ink2))),
            opt(Icons.close_rounded, false, 'ไม่'),
            opt(Icons.check_rounded, true, 'ใช่'),
          ]),
        ),
      );
    }

    Widget divider() => ph
        ? const Divider(height: 0.5, thickness: 0.5, color: _line)
        : const Divider(height: 1.0, thickness: 1.0, color: Color(0xFFE8EAED));

    // หลายช่องย่อยเก็บเป็น "a · b · c" ตามลำดับกลุ่ม (กลุ่มที่ยังไม่เลือก = "-")
    int firstShown(List<(String, List<String>)> gs, Set<String> skip) =>
        gs.indexWhere((g) => !skip.contains(g.$1));
    List<Widget> groups(String label,
        {Set<String> skip = const {}, bool req = false}) {
      final gs = _localGroups[label]!;
      final cur = (hx[label] ?? '').split(' · ');
      String? at(int i) =>
          cur.length == gs.length && cur[i] != '-' ? cur[i] : null;
      // อ่านค่าล่าสุดทุกครั้ง: sheet หลายข้อบันทึกต่อกันโดยไม่ทับข้อก่อนหน้า
      void put(int i, String o) {
        final now = (hx[label] ?? '').split(' · ');
        final next = [
          for (var j = 0; j < gs.length; j++)
            now.length == gs.length ? now[j] : '-'
        ];
        next[i] = o;
        setState(() => hx[label] = next.join(' · '));
      }

      // แถวแบบหน้าตั้งค่า Google: ไอคอน + ชื่อ + ค่าที่เลือก · แตะเลือกจาก sheet
      return [
        for (final (i, (name, _)) in gs.indexed)
          if (!skip.contains(name)) ...[
            // คั่นแถวด้วยเส้นบาง ยกเว้นแถวแรกของการ์ด
            // มือถือ: แถวแรกของการ์ดแต่ละใบไม่มีเส้นบน
            if (!(req && i == 0) && !(ph && i == firstShown(gs, skip)))
              divider(),
            // มือถือ: ข้อที่มี 2 ตัวเลือก (ไม่ X / X) = สวิตช์ในแถว ไม่ต้องเปิดวงล้อ
            // (ผู้ใช้ 2026-12-17 "เอาเป็น toggle ให้เลือกไปเลย ไม่ต้องกดเข้ามาเลือก")
            if (ph && !req && gs[i].$2.length == 2)
              toggleRow(
                  name,
                  at(i) == null ? null : at(i) == gs[i].$2[1],
                  (v) => put(
                      i,
                      v == null
                          ? '-'
                          : v
                              ? gs[i].$2[1]
                              : gs[i].$2[0]))
            else
              row(
                name,
                at(i),
                req: req,
                missing: req && _wfVsReqShow && at(i) == null,
                // กลุ่มบังคับ (แพ้ยา บุหรี่ สุรา): เลือกเสร็จไปข้อถัดไปที่ยังว่างใน sheet เดิม
                onTap: () => _wheelPickSeq([
                  for (final j in [
                    i,
                    if (req)
                      for (var n = i + 1; n < gs.length; n++)
                        if (at(n) == null && !skip.contains(gs[n].$1)) n,
                  ])
                    (_wfNoun(gs[j].$1), gs[j].$2, at(j), (o) => put(j, o)),
                ]),
              ),
          ],
      ];
    }

    if (ph) {
      Widget head(String t, {Widget? trail}) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(children: [
              Expanded(child: Text(t, style: _t(14.0, color: _ink))),
              if (trail != null) trail,
            ]),
          );
      Widget card(List<Widget> rows) => Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
          );
      final others = [
        ...groups('ตั้งครรภ์ / ให้นมบุตร / G6PD',
            skip: female ? const {} : const {'ตั้งครรภ์', 'ให้นมบุตร'}),
        if (female) ...[
          divider(),
          row(
            'FP',
            hx['FP'],
            onTap: () => _wheelPick(_wfNoun('FP'), _localGroups['FP']!.first.$2,
                hx['FP'], (o) => setState(() => hx['FP'] = o)),
          ),
        ],
      ];
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // หัวข้อบนพื้นหน้า + การ์ดขาวต่อส่วน (mobile principle) · ปุ่มปฏิเสธทั้งหมดชิดขวาหัวข้อ
        head('จำเป็น', trail: _wfNoneAll(hx)),
        card(groups(_wfVsReqLabel, req: true)),
        const SizedBox(height: 16.0),
        head('ข้อมูลอื่น (ถ้ามี)'),
        card(others),
      ]);
    }

    return _qCard(
      'แพ้ยา สูบบุหรี่ ดื่มสุรา',
      count: 'ต้องเลือกให้ครบก่อนบันทึก',
      action: _wfNoneAll(hx),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // หลักของขั้นนี้ขึ้นก่อน: แพ้ยา บุหรี่ สุรา
        ...groups(_wfVsReqLabel, req: true),
        // ข้อมูลตามแบบ HOSxP อยู่ท้าย (บันทึกคู่กับสัญญาณชีพ) ระยะเท่าแถวอื่น
        ...groups('ตั้งครรภ์ / ให้นมบุตร / G6PD',
            skip: female ? const {} : const {'ตั้งครรภ์', 'ให้นมบุตร'}),
        // FP: แถวตั้งค่าแบบเดียวกับหัวข้ออื่น แตะแล้วเลือกจากวงล้อ
        if (female) ...[
          const Divider(height: 1.0, thickness: 1.0, color: Color(0xFFE8EAED)),
          _wfSettingRow(
            'FP',
            hx['FP'],
            onTap: () => _wheelPick(_wfNoun('FP'), _localGroups['FP']!.first.$2,
                hx['FP'], (o) => setState(() => hx['FP'] = o)),
          ),
        ],
      ]),
    );
  }

  /// ขั้นสัญญาณชีพของพยาบาล: ใช้การ์ด V/S ชุดเดียวกับหน้าคัดกรอง (วงล้อเลือกค่า
  /// แดงเมื่อผิดปกติ) แทนช่องกรอกทีละค่า · บันทึก = เพิ่มเป็นรอบวัดใหม่ของเคส
  /// ข้อความสรุปซักประวัติหนึ่งครั้งในไทม์ไลน์กิจกรรมพยาบาล
  String _hxNoteText(int i, Map<String, String> r) {
    String? g(String k) => r[k];
    final vs = [
      if (g('ความดันโลหิต (mmHg)') case final v?) 'BP $v',
      if (g('อัตราการเต้นหัวใจ (bpm)') case final v?) 'HR $v',
      if (g('อัตราการหายใจ (/min)') case final v?) 'RR $v',
      if (g('ออกซิเจนในเลือด (%)') case final v?) 'SpO₂ $v%',
      if (g('อุณหภูมิ (°C)') case final v?) 'T $v',
    ].join('  ');
    return [
      'ซักประวัติ ครั้งที่ ${i + 1}',
      if (g('อาการสำคัญ') case final v?) 'อาการสำคัญ $v',
      if (vs.isNotEmpty) vs,
      [g('การแพ้ยา'), g('การสูบบุหรี่'), g('การดื่มสุรา')]
          .whereType<String>()
          .join(' '),
    ].where((e) => e.isNotEmpty).join('\n');
  }

  /// ค่าซักประวัติตอนกดบันทึก (ก่อนล้างค่า V/S สำหรับรอบถัดไป)
  Map<String, String> _hxSnapshot() {
    String? f(String k) {
      final v = _triVal(k);
      if (v == null) return null;
      return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    }

    final now = DateTime.now();
    final hx = _filled[7];
    final cc = [..._qCc, _regCtl('cc').text.trim()]
        .where((e) => e.isNotEmpty)
        .join(', ');
    return {
      'เวลา':
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      'ผู้บันทึก': ErSession.instance.user?.name ?? '-',
      if (cc.isNotEmpty) 'อาการสำคัญ': cc,
      if (f('sbp') != null)
        'ความดันโลหิต (mmHg)': '${f('sbp')}/${f('dbp') ?? '-'}',
      if (f('hr') != null) 'อัตราการเต้นหัวใจ (bpm)': f('hr')!,
      if (f('rr') != null) 'อัตราการหายใจ (/min)': f('rr')!,
      if (f('spo2') != null) 'ออกซิเจนในเลือด (%)': f('spo2')!,
      if (f('bt') != null) 'อุณหภูมิ (°C)': f('bt')!,
      if (f('wt') != null) 'น้ำหนัก (kg)': f('wt')!,
      if (f('ht') != null) 'ส่วนสูง (cm)': f('ht')!,
      if (f('waist') != null) 'รอบเอว (cm)': f('waist')!,
      if (f('head') != null) 'เส้นรอบศีรษะ (cm)': f('head')!,
      for (final label in const [
        'ตั้งครรภ์ / ให้นมบุตร / G6PD',
        _wfVsReqLabel,
      ])
        for (final (i, (name, _)) in _localGroups[label]!.indexed)
          if ((hx[label] ?? '').split(' · ') case final v
              when v.length > i && v[i] != '-' && v[i].isNotEmpty)
            name: v[i],
      if (hx['FP'] case final fp?) 'FP': fp,
    };
  }

  /// หน้าสรุปซักประวัติ: หมวดเดียวกับที่แสดงในกิจกรรมพยาบาล · กลับไปแก้ / ยืนยันบันทึก
  Widget _hxReviewPage() {
    final hn = _caseP().hn;
    final r = _hxSnapshot();
    final secs = _hxSections(r);
    Widget card(String name, List<(String, String, bool)> rows) => Container(
          margin: const EdgeInsets.only(bottom: 12.0),
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 12.0),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: const Color(0xFFDADCE0)),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(name,
                style: _t(15.0, color: _inkTitle, weight: FontWeight.w600)),
            const SizedBox(height: 6.0),
            for (final (k, v, bad) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                // แผงแคบ: ชื่อ + ค่า อยู่แถวบน · badge ค่าปกติลงแถวของตัวเองชิดขวา (กว้างได้เต็มการ์ด)
                // เดิม badge อยู่ในช่องค่าที่เหลือหลังชื่อ 150 = ล้นขอบเมื่อช่วงค่ายาว (ความดัน)
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(k,
                                  style: _t(13.0,
                                      color: _ink2, weight: FontWeight.w500)),
                            ),
                            const SizedBox(width: 12.0),
                            // V/S: สีตามสถานะ แบบหน้าการส่งตรวจ · ค่าชิดขวา
                            Expanded(
                              flex: 2,
                              child: Text(v,
                                  textAlign: TextAlign.right,
                                  style: _t(13.5,
                                      color: v == '-'
                                          ? _ink3
                                          : bad
                                              ? _red
                                              : _vsRefOf(k) != null
                                                  ? _green
                                                  : _inkTitle,
                                      weight: FontWeight.w600)),
                            ),
                          ]),
                      if (_vsRefOf(k) case final ref? when v != '-')
                        Container(
                          height: 24.0,
                          margin: const EdgeInsets.only(top: 4.0),
                          padding:
                              const EdgeInsets.fromLTRB(6.0, 0.0, 8.0, 0.0),
                          decoration: BoxDecoration(
                            color: (bad ? _red : _green).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(
                                bad
                                    ? Icons.error_outline_rounded
                                    : Icons.check_circle_outline_rounded,
                                size: 14.0,
                                color: bad ? _red : _green),
                            const SizedBox(width: 4.0),
                            Flexible(
                              child: Text('ค่าปกติ $ref',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _num(12.0,
                                      color: bad ? _red : _green,
                                      weight: FontWeight.w600)),
                            ),
                          ]),
                        ),
                    ]),
              ),
          ]),
        );
    Widget hxFoot() => Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
          child: Row(children: [
            _wfFootBack(() => setState(() => _uiIdx = 1)),
            Expanded(
              child: KeyedSubtree(
                key: _wfSaveBtnKey,
                child: _navBtn('บันทึก', Icons.check_rounded, () {
                  // แอนิเมชันบันทึกสำเร็จแบบเดียวกับทุกขั้น แล้วหุบ workflow
                  // พาไปหน้ากิจกรรมพยาบาล tab ซักประวัติ
                  _wfSaveBurst('ซักประวัติ', atFull: () {
                    _hxSaved.add(hn);
                    (_hxRecs[hn] ??= []).add(r);
                    _triVsCommit(hn);
                    // อาการสำคัญจากจุดส่งตรวจเป็นหลัก ซักประวัติเติมให้เฉพาะตอนยังไม่มี (knowledge ข้อ 52)
                    _triInfoCommit(hn, cc: erCaseOf(hn).cc.trim().isEmpty);
                    setState(() => _speechDone.add(_speechStep));
                  }, onClose: () {
                    setState(() {
                      _wfVsFor = null;
                      _uiIdx = 1;
                      _detailTab = _nurseTab;
                      _actKind = 'ซักประวัติ';
                    });
                    _closeSpeech();
                  });
                }),
              ),
            ),
          ]),
        );

    // มือถือ (ผู้ใช้ 2026-12-17): หัวข้อส่วนบนพื้นหน้า + การ์ดขาวมุม 16 แถวคั่นเส้น
    // ค่ายาว (เช่นอาการสำคัญ) = ชื่อบน ค่าล่างเต็มกว้าง ไม่บีบเป็นคอลัมน์แคบชิดขวา · ค่าสั้น = ชื่อซ้าย ค่าขวา
    // ไม่มีหัว "สรุปก่อนบันทึก" ซ้ำ (hero บอกแล้ว)
    Widget phoneRow((String, String, bool) row) {
      final (k, v, bad) = row;
      final ref = v == '-' ? null : _vsRefOf(k);
      final col = v == '-'
          ? _ink3
          : bad
              ? _red
              : _inkTitle;
      final long = v.length > 22;
      final value = Text(v,
          textAlign: long ? TextAlign.left : TextAlign.right,
          style: _t(14.0, color: col).copyWith(height: 1.45));
      final refT = ref == null
          ? null
          : Text('ค่าปกติ $ref',
              textAlign: TextAlign.right,
              style: _num(12.0, color: bad ? _red : _ink3));
      return Padding(
        padding: const EdgeInsets.all(12.0),
        child: long
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(k, style: _t(12.5, color: _ink3)),
                const SizedBox(height: 4.0),
                value,
              ])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(k, style: _t(14.0, color: _ink2)),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [value, if (refT != null) refT]),
                ),
              ]),
      );
    }

    if (_ptPhone) {
      return _wfFadePage(
        ListView(
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 96.0),
          children: [
            for (final (i, (name, rows)) in secs.indexed) ...[
              if (i > 0) const SizedBox(height: 16.0),
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(name, style: _t(14.0, color: _ink)),
              ),
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (j, row) in rows.indexed) ...[
                        if (j > 0)
                          const Divider(
                              height: 0.5, thickness: 0.5, color: _line),
                        phoneRow(row),
                      ],
                    ]),
              ),
            ],
          ],
        ),
        hxFoot(),
      );
    }
    return _wfFadePage(
      ListView(
        // เผื่อที่ใต้ปุ่มลอย
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 96.0),
        children: [
          Text('สรุปก่อนบันทึก',
              style: _t(20.0, color: _inkTitle, weight: FontWeight.w700)),
          const SizedBox(height: 2.0),
          Text('ตรวจทานข้อมูลซักประวัติ กดย้อนกลับเพื่อแก้',
              style: _t(12.5, color: _ink3, weight: FontWeight.w500)),
          const SizedBox(height: 16.0),
          for (final (name, rows) in secs) card(name, rows),
        ],
      ),
      hxFoot(),
    );
  }

  /// full = ขั้นซักประวัติ: อาการสำคัญ + V/S (รวมรอบเอว เส้นรอบศีรษะ) + ข้อมูลเพิ่มเติม
  /// ไม่ full = ขั้นสัญญาณชีพ: การ์ด V/S อย่างเดียว ไว้วัดรอบถัดไป
  Widget _wfVsBody({bool full = false}) {
    final hn = _caseP().hn;
    if (_wfVsFor != hn) {
      // เปิดขั้นนี้ครั้งแรกของเคส: ล้างค่าที่ค้างจากหน้าคัดกรอง เริ่มรอบวัดใหม่
      _wfVsFor = hn;
      // ช่องอาการ/สัญญาณชีพใช้ร่วมกับขั้นคัดกรอง: เป็นของเคสนี้แล้ว = คัดกรองของเคสอื่นเริ่มใหม่
      if (_admFor != hn) _admFor = null;
      // รอบเอว/เส้นรอบศีรษะด้วย (เคยค้างจากเคสก่อน ผู้ใช้ 2026-12-17)
      for (final k in const [
        'sbp',
        'dbp',
        'hr',
        'rr',
        'bt',
        'spo2',
        'dtx',
        'waist',
        'head'
      ]) {
        _triCtl(k).text = '';
      }
      _triVsAt = null;
      // อาการสำคัญ: เริ่มว่าง พยาบาลซักใหม่ โดยดูอาการจากจุดส่งตรวจประกอบ (knowledge ข้อ 52)
      _qCc.clear();
      _regCtl('cc').text = '';
      // เคสใหม่ = วิเคราะห์อาการจากคำเล่าใหม่ · ลืมอาการที่เคยเอาออก/ระบบเคยเลือกของเคสก่อน
      _qCcHxSrc = '';
      _qCcNo.clear();
      _qCcAuto.clear();
      _hxPage = _hxJumpTo ?? 0;
      _hxJumpTo = null;
    }
    // น้ำหนัก ส่วนสูง: บันทึกไว้แล้วตอนคัดกรองส่งตรวจ ช่องว่าง = เติมจากคัดกรอง (แก้ได้)
    final tri = erTableFor(hn, ErTab.triage).rows;
    for (final (k, label) in const [
      ('wt', 'น้ำหนัก (kg)'),
      ('ht', 'ส่วนสูง (cm)'),
    ]) {
      final v = tri.where((r) => r[1] == label).map((r) => r[2]).firstOrNull;
      if (_triCtl(k).text.trim().isEmpty &&
          v != null &&
          double.tryParse(v) != null) {
        _triCtl(k).text = v;
      }
    }
    _qCardNarrow = true;
    _triVsExtra = full;
    // อาการสำคัญ: แผง workflow ใช้การ์ดแบบเดิม (ชิปอาการ + พิมพ์เพิ่ม) · hero ใหม่อยู่หน้าคัดกรองส่งตรวจ
    // มือถือ: hero = หัวหน้า (ชื่อ + คำบรรยายของหน้า) ไม่มีหัวการ์ดซ้ำใต้ hero (mobile principle)
    final flat0 = _qFlat;
    if (_ptPhone && full) _qFlat = true;
    final cc =
        full ? _qCcCardClassic(fromTriage: erCaseOf(hn).cc.trim()) : null;
    // มือถือ: แถวสัญญาณชีพแบบฟอร์มมือถือ (ชื่อซ้าย ค่าขวา เส้นคั่นเต็มกว้าง ไม่มีไอคอนปนสองแบบ/ปกติ -)
    // ชุดเดียวกับหน้ากิจกรรมสังเกตอาการ (ผู้ใช้ 2026-12-17)
    final plain0 = _qVsPlain;
    if (_ptPhone && full) _qVsPlain = _qVsPlainBody = true;
    final card = _triAssessCards().first;
    _qVsPlain = plain0;
    _qVsPlainBody = false;
    _triVsExtra = false;
    final more = full ? _wfVsMoreCard() : null;
    _qFlat = flat0;
    _qCardNarrow = false;
    // ซักประวัติ: แยกหัวข้อเป็น stepper หน้าละหัวข้อ (ตรงกับหน้าแนะนำ 3 ข้อ)
    final reqV = (_filled[7][_wfVsReqLabel] ?? '').split(' · ');
    final reqOk = reqV.length == 3 && !reqV.contains('-');
    final pages = full
        ? <(String, bool, List<Widget>)>[
            (
              'อาการสำคัญ',
              // ครบเมื่อกรอกอย่างน้อย 1 อย่าง: พิมพ์อาการ หรือเลือกชิป (ไม่บังคับทั้งคู่)
              _qCc.isNotEmpty || _regCtl('cc').text.trim().isNotEmpty,
              // มือถือ: _qCcCardClassic วางเป็นหัวข้อบนพื้น + การ์ดขาวต่อส่วนเอง
              [cc!]
            ),
            (
              'สัญญาณชีพ',
              ['sbp', 'hr', 'rr', 'bt', 'spo2']
                  .any((k) => _triCtl(k).text.trim().isNotEmpty),
              [card]
            ),
            ('แพ้ยา บุหรี่ สุรา', reqOk, [more!]),
          ]
        : null;
    final pg = pages == null ? 0 : _hxPage.clamp(0, pages.length - 1);
    if (pages != null) _hxPhoneMeta = [for (final p in pages) (p.$1, p.$2)];
    final last = pages == null || pg == pages.length - 1;
    void submit() {
      // แพ้ยา สูบบุหรี่ ดื่มสุรา ต้องเลือกครบก่อนบันทึก
      if (full && !reqOk) {
        HapticFeedback.heavyImpact();
        setState(() {
          _wfVsReqShow = true;
          _hxPage = 2;
        });
        _wfToast('เลือกแพ้ยา บุหรี่ สุรา ให้ครบก่อนบันทึก', error: true);
        return;
      }
      _wfVsReqShow = false;
      // ซักประวัติ: ไปหน้าสรุปก่อน ยืนยันที่หน้าสรุปจึงบันทึก (P4)
      if (full) {
        setState(() => _uiIdx = 2);
        return;
      }
      // สัญญาณชีพรอบใหม่: แอนิเมชันบันทึกสำเร็จแบบเดียวกับทุกขั้น แล้วหุบแผง
      _wfSaveBurst('สัญญาณชีพ', atFull: () {
        _triVsCommit(hn);
        setState(() => _speechDone.add(_speechStep));
      }, onClose: () {
        setState(() => _wfVsFor = null);
        _closeSpeech();
      });
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // มือถือ: ไม่มี stepper บน · หน้าบอกด้วยจุดเหนือปุ่มล่าง (_hxPhoneDots)
      if (pages != null && !_ptPhone)
        _hxStepper([for (final p in pages) (p.$1, p.$2)], pg,
            // กระดาษ = ไปหน้าสรุป (ผ่านการเช็กแพ้ยา บุหรี่ สุรา แบบปุ่มถัดไป)
            onPaper: submit)
      else
        const SizedBox(height: 8.0),
      // ปุ่มลอยเหนือเนื้อหา ไม่มีแถบพื้นขาวรอง: เนื้อหาเลื่อนผ่านใต้ปุ่มได้
      Expanded(
        child: _hxScrollHide(Stack(children: [
          Positioned.fill(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              // เนื้อหาเลื่อนผ่านใต้ปุ่ม (ไม่มีพื้นขาวทึบ) จางบาง ๆ ช่วงปุ่ม · ขอบบนไม่จาง
              shaderCallback: (r) {
                final h = r.height;
                double at(double px) => (1.0 - px / h).clamp(0.0, 1.0);
                return LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  // มือถือ: ขอบบนจางเข้าใต้ hero 16 (เนื้อหาไม่ถูกตัดแข็งที่ขอบ hero ผู้ใช้ 2026-12-17)
                  colors: [
                    _ptPhone
                        ? Colors.white.withValues(alpha: 0.0)
                        : Colors.white,
                    Colors.white,
                    Colors.white,
                    Colors.white.withValues(alpha: 0.6),
                    Colors.white.withValues(alpha: 0.3),
                  ],
                  stops: [
                    0.0,
                    ((_ptPhone ? 16.0 : 8.0) / h).clamp(0.0, 1.0),
                    at(110.0),
                    at(70.0),
                    1.0,
                  ],
                ).createShader(r);
              },
              child: ListView(
                // key ตามหน้า (ไม่ใช่ PageStorageKey): เปลี่ยนหน้า = เริ่มบนสุดเสมอ
                // (design rule) · ในหน้าเดียวกัน rebuild แล้วตำแหน่งเลื่อนยังอยู่
                key: ValueKey(full ? 'wf-hx-list-$pg' : 'wf-vs-list'),
                // ไม่เก็บ/คืนตำแหน่งจาก PageStorage (ทุกหน้าใช้ที่เก็บร่วมกัน)
                // มือถือ: ใช้ตัวเลื่อนหลักของหน้า (NestedScrollView) ให้ hero หุบตามการเลื่อน
                // แบบหน้ากรอกอื่น (ผู้ใช้ 2026-12-17 "header didnt even collapse")
                controller: _ptPhone ? null : _hxScroll,
                // เผื่อที่ใต้ปุ่มลอย: เลื่อนเนื้อหาสุดท้ายขึ้นพ้นปุ่มได้
                // มือถือ: hero → เนื้อหา 16 (mobile principle)
                padding: EdgeInsets.fromLTRB(
                    16.0, _ptPhone ? 16.0 : 8.0, 16.0, 96.0),
                // เปลี่ยนหน้า stepper: เนื้อหาค่อย ๆ ลอยขึ้นปรากฏ (key ตามหน้า = เล่นใหม่ทุกครั้ง)
                children: pages != null
                    ? [
                        for (final (i, w) in pages[pg].$3.indexed)
                          _Appear(
                              key: ValueKey('hx-$pg-$i'), index: i, child: w),
                      ]
                    : [card],
              ),
            ),
          ),
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 0.0,
            child: Padding(
              key: _wfBtnKey,
              padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
              child: pages == null
                  ? SizedBox(
                      // จุดเริ่มแอนิเมชันบันทึกสำเร็จ
                      key: _wfSaveBtnKey,
                      height: 52.0,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _blue,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(100.0)),
                        ),
                        onPressed: submit,
                        child: Text('บันทึกสัญญาณชีพ',
                            style: _t(15.0,
                                color: Colors.white, weight: FontWeight.w700)),
                      ),
                    )
                  : Row(children: [
                      _wfFootBack(() => setState(() {
                            if (pg == 0) {
                              _uiIdx = 0;
                            } else {
                              _hxPage = pg - 1;
                            }
                          })),
                      Expanded(
                        child: _navBtn(
                            last ? 'ตรวจทาน' : 'ถัดไป',
                            Icons.chevron_right_rounded,
                            last
                                ? submit
                                : () => setState(() => _hxPage = pg + 1),
                            trailing: true),
                      ),
                      // หน้าสัญญาณชีพ: ปุ่มกลมขวา "ช่วยกรอก" แตะ = เมนู สแกนจอ / พูด
                      _wfFootFill(pages[pg].$1 == 'สัญญาณชีพ'),
                    ]),
            ),
          ),
        ])),
      ),
    ]);
  }

  /// หน้าใน workflow: รายการเลื่อนได้ + ปุ่มลอยด้านล่าง (ไม่มีแถบพื้นขาว)
  /// ขอบล่างจางบาง ๆ ช่วงปุ่ม เนื้อหาเลื่อนผ่านใต้ปุ่มได้ · ใช้ทุกหน้าให้เหมือนกัน
  /// [top] > 0 = ขอบบนจางเข้าใต้ hero ตามระยะนั้น (มือถือ)
  Widget _wfFadePage(Widget list, Widget footer, {double top = 0.0}) =>
      Stack(children: [
        Positioned.fill(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) {
              final h = r.height;
              double at(double px) => (1.0 - px / h).clamp(0.0, 1.0);
              return LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  if (top > 0.0) Colors.white.withValues(alpha: 0.0),
                  Colors.white,
                  Colors.white,
                  Colors.white.withValues(alpha: 0.6),
                  Colors.white.withValues(alpha: 0.3),
                ],
                stops: [
                  if (top > 0.0) 0.0,
                  (top / h).clamp(0.0, 1.0),
                  at(110.0),
                  at(70.0),
                  1.0
                ],
              ).createShader(r);
            },
            child: list,
          ),
        ),
        Positioned(left: 0.0, right: 0.0, bottom: 0.0, child: footer),
      ]);

  /// แถบขั้นของซักประวัติ: วงเลข + ชื่อหัวข้อ เส้นเชื่อม · ครบ = เช็กเขียว
  /// แตะหัวข้อเพื่อข้ามไปหน้านั้นได้
  /// ห่อเนื้อหาใต้ stepper: เลื่อนลง (เกิน 24) = ซ่อน stepper · เลื่อนขึ้น/กลับบนสุด = แสดง
  /// นับเฉพาะตอนนิ้วลากอยู่ (รวมลากเลยขอบของหน้าที่เนื้อหาสั้น): หน้าสั้นก็หุบ/กางได้ (ผู้ใช้ 2026-11-30)
  /// เด้งกลับ / เลื่อนต่อหลังปล่อยนิ้ว / ตำแหน่งถูกปรับตอนพื้นที่เปลี่ยน = ไม่นับ (กันวนกระพริบ:
  /// หุบ → พื้นที่เนื้อหาสูงขึ้น → ตำแหน่งถูกดึงกลับ → เคยนับเป็นเลื่อนขึ้น → กาง → หุบ ...)
  Widget _hxScrollHide(Widget child) =>
      NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis != Axis.vertical || n.depth != 0) return false;
          final m = n.metrics;
          final (double dy, bool drag) = switch (n) {
            ScrollUpdateNotification(:final scrollDelta, :final dragDetails) =>
              (scrollDelta ?? 0.0, dragDetails != null),
            // Android (clamping): ลากเลยขอบไม่เลื่อน แต่ได้ระยะที่เลยมา
            OverscrollNotification(:final overscroll, :final dragDetails) => (
                overscroll,
                dragDetails != null
              ),
            _ => (0.0, false),
          };
          if (!drag) {
            // รายการยาวเลื่อนต่อจนถึงบนสุดเอง = กาง
            if (n is ScrollUpdateNotification &&
                m.pixels <= 4.0 &&
                m.maxScrollExtent > 60.0 &&
                _hxStepHidden.value) {
              _hxStepHidden.value = false;
            }
            return false;
          }
          // สะสมระยะทิศเดียวกัน (กันกระพริบตอนนิ้วสั่น)
          _hxStepAcc = (dy > 0) == (_hxStepAcc > 0) ? _hxStepAcc + dy : dy;
          if (_hxStepAcc > 24.0 && !_hxStepHidden.value) {
            _hxStepHidden.value = true;
          } else if (_hxStepAcc < -20.0 && _hxStepHidden.value) {
            _hxStepHidden.value = false;
          }
          return false;
        },
        child: child,
      );

  /// หน้าที่ข้ามได้ (ไม่บังคับกรอก): stepper ไม่เตือนส้มเมื่อผ่านไปโดยยังว่าง
  static const _optionalPages = {
    'ตรวจแบบละเอียด',
    'วาดภาพ',
    'เพิ่มเติม',
    'Continuation',
    // ฟอร์มอุบัติเหตุ: หน้าการดูแลก่อนมาถึง (ไม่มีช่องบังคับ)
    'การดูแล',
    'การดูแลก่อนมาถึง',
    'หมายเหตุ',
    // ฟอร์ม Observe: ไม่มีช่องบังคับ (กันแค่บันทึกเปล่า)
    'ข้อมูลทั่วไป',
    'สถานะและอาการ',
    'กิจกรรมพยาบาล',
    'วินิจฉัยการพยาบาล',
  };

  Widget _hxStepper(List<(String, bool)> steps, int at,
      {void Function(int)? onTap, VoidCallback? onPaper}) {
    // หัวขั้น (ref เส้นจุด + กระดาษ) แบบใช้งานจริง:
    // จุด = หน้าที่ต้องกรอก มีชื่อสั้นใต้จุด แตะกระโดดได้
    //   ครบ = ฟ้าเข้ม ✓ · ปัจจุบัน = ฟ้าอ่อน + วง · ผ่านแล้วแต่ยังขาด = ส้ม ! · ยังไม่ถึง = เทา
    // กระดาษปลายเส้น = หน้าสรุป (ปลายทาง): แตะไปสรุป · ป้ายตัวเลข = จำนวนหน้าที่ยังไม่ครบ
    final n = steps.length;
    final k = at.clamp(0, n - 1);
    final hasSum = n > 1 && steps.last.$1 == 'สรุป';
    final m = hasSum ? n - 1 : n; // จำนวนจุด
    final onSum = hasSum && k == n - 1;
    // หน้าไม่บังคับ: ข้ามได้ ไม่เตือนแดง
    bool optional(int i) => _optionalPages.contains(steps[i].$1);
    const dur = Duration(milliseconds: 560);
    // สีของแอป: ครบ = เขียว · หน้าปัจจุบัน = วงเส้นประกรมท่า · ค้างกรอก = แดง · ราง = เทาอ่อน
    const dark = _blue;
    const rail = Color(0xFFD5D9E0);
    final warn = _red;
    const d = 22.0, lineY = 22.0;
    void go(int i) {
      HapticFeedback.selectionClick();
      if (onTap != null) {
        onTap(i);
      } else {
        setState(() => _hxPage = i);
      }
    }

    // เปลี่ยนหน้า/ขั้น = โชว์ stepper ใหม่เสมอ
    final sig = '${steps.map((e) => e.$1).join('|')}-$at';
    if (_hxStepSig != sig) {
      _hxStepSig = sig;
      if (_hxStepHidden.value) {
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _hxStepHidden.value = false);
      }
    }
    // เลื่อนเนื้อหาลง = หุบ stepper (คงสถานะไว้ ไม่สร้างใหม่) · เลื่อนขึ้น/บนสุด = กางกลับ
    return ValueListenableBuilder<bool>(
      valueListenable: _hxStepHidden,
      builder: (context, hidden, child) => TweenAnimationBuilder<double>(
        tween: Tween(end: hidden ? 0.0 : 1.0),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubic,
        // หุบนุ่ม: ความสูงยุบ + เลื่อนขึ้นเล็กน้อย + จาง (จางเร็วกว่ายุบ ไม่เห็นครึ่ง ๆ กลาง ๆ)
        builder: (context, v, c) => ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: v,
            child: Opacity(
              opacity: Curves.easeIn.transform(v),
              child: Transform.translate(
                  offset: Offset(0.0, -10.0 * (1.0 - v)), child: c),
            ),
          ),
        ),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4.0, 6.0, 4.0, 0.0),
        child: SizedBox(
          height: 62.0,
          child: LayoutBuilder(builder: (context, box) {
            // แบ่งเป็นคอลัมน์เท่ากัน: จุดแต่ละหน้า + กระดาษ (หน้าสรุป) = คอลัมน์สุดท้าย
            // ทุกอย่างอยู่กึ่งกลางคอลัมน์ของตัวเอง → ระยะห่างสมดุลทั้งแถว
            // กระดาษใช้คอลัมน์แคบคงที่ · จุดแบ่งความกว้างที่เหลือเท่า ๆ กัน
            // เผื่อคอลัมน์กระดาษเสมอ (ขั้นที่ไม่มีหน้าสรุป เช่นซักประวัติพยาบาล
            // กระดาษไม่ทับจุดสุดท้าย)
            // ไม่มีกระดาษแล้ว (ผู้ใช้ 2026-11-03)
            // เต็มความกว้าง: จุดแรกชิดซ้าย (เผื่อครึ่งชื่อ) แล้วเว้นระยะเท่ากันจนถึงกระดาษ
            // เผื่อครึ่งช่องชื่อ (ชื่อกึ่งกลางใต้จุดแรก/สุดท้ายไม่ล้นขอบ)
            const edge = 50.0;
            // จุดแรกชิดซ้าย จุดสุดท้ายชิดขวา (เผื่อครึ่งชื่อ) · เส้นจบที่จุดสุดท้าย ไม่มีหางเกิน
            final colW = m > 1 ? (box.maxWidth - edge * 2) / (m - 1) : 0.0;
            double x(int i) => edge + colW * i;
            // ความกว้างช่องชื่อ: เท่ากันทุกจุด กึ่งกลางใต้จุด (ขอบ = ครึ่งช่องพอดีขอบซ้าย/ขวา)
            double lblW(int i) =>
                math.min(m > 1 ? colW - 8.0 : box.maxWidth, edge * 2);
            final railStart = x(0), railEnd = x(m - 1);
            final w = railEnd - railStart;
            // appear (เล่าเรื่อง): เอกสารถูกวางลง → เส้นทางคลี่ออกจากเอกสารไปทางซ้าย
            // → จุดแต่ละหน้าโผล่ตามลำดับ (ซ้าย→ขวา) พร้อมชื่อ → เส้นวิ่งมาถึงหน้าปัจจุบัน
            // เล่นครั้งเดียวต่อขั้น (key = ชื่อหน้าของขั้น)
            return _StepIntro(
              key: ValueKey('intro-${steps.map((e) => e.$1).join('|')}'),
              builder: (t) {
                double seg(double a, double b) =>
                    ((t - a) / (b - a)).clamp(0.0, 1.0);

                final railT = Curves.easeInOutCubic.transform(seg(0.18, 0.55));
                double dotT(int i) => Curves.easeOutBack.transform(seg(
                    0.42 + 0.30 * i / math.max(1, m),
                    0.62 + 0.30 * i / math.max(1, m)));
                final fillT = Curves.easeInOutCubic.transform(seg(0.72, 1.0));
                return TweenAnimationBuilder<double>(
                  tween: Tween(end: onSum ? (m - 1) + 1.0 : k.toDouble()),
                  duration: dur,
                  curve: Curves.easeInOutCubic,
                  builder: (context, v, _) {
                    // หน้าสรุป: เส้นเติมเลยจุดสุดท้ายเข้าไปถึงกระดาษ
                    final fillTo0 = v > m - 1 ? railEnd : railStart + colW * v;
                    final fillTo = railStart + (fillTo0 - railStart) * fillT;
                    return Stack(clipBehavior: Clip.none, children: [
                      Positioned(
                        // รางคลี่ออกจากใต้เอกสาร (ขวา) ไปทางซ้าย
                        left: railStart + w * (1.0 - railT),
                        width: w * railT,
                        top: lineY - 3.0,
                        child: Container(
                            height: 6.0,
                            decoration: BoxDecoration(
                                color: rail,
                                borderRadius: BorderRadius.circular(3.0))),
                      ),
                      Positioned(
                        left: railStart,
                        width: fillT == 0.0
                            ? 0.0
                            : (fillTo - railStart + 22.0).clamp(0.0, w),
                        top: lineY - 3.0,
                        child: Container(
                          height: 6.0,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3.0),
                            gradient: LinearGradient(
                              // เส้นที่ผ่านแล้ว = เขียว (ภาษาเดียวกับจุดที่ครบ) จางเข้ารางเทา
                              colors: [
                                _green,
                                Color(0xFF7FCBA0),
                                Color(0x007FCBA0)
                              ],
                              stops: [
                                0.0,
                                ((fillTo - railStart) /
                                        (fillTo - railStart + 22.0))
                                    .clamp(0.0, 1.0),
                                1.0
                              ],
                            ),
                          ),
                        ),
                      ),
                      for (var i = 0; i < m; i++) ...[
                        // ชื่อหน้าใต้จุด (แตะได้ทั้งจุดและชื่อ)
                        Positioned(
                          // ชื่อกึ่งกลางใต้จุด (ไม่ล้นขอบซ้าย)
                          // จุดแรกชิดขอบ: กว้างเท่าที่เหลือถึงขอบ · จุดอื่นใช้ช่องเต็ม (ชื่อยาวไม่หักกลางคำ)
                          // ชื่อกึ่งกลางใต้จุดทุกจุด · ยาว = ตัดขึ้นบรรทัดสอง (กว้างไม่เกิน lblW)
                          left: x(i) - lblW(i) / 2,
                          width: lblW(i),
                          top: lineY +
                              d / 2 +
                              2.0 +
                              6.0 * (1.0 - dotT(i).clamp(0.0, 1.0)),
                          child: Opacity(
                            opacity: dotT(i).clamp(0.0, 1.0),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => go(i),
                              // ชื่อยาว = ขึ้น 2 บรรทัด กึ่งกลางใต้จุด
                              // ชื่ออังกฤษสองคำที่ยาว (Standing Order) = แยก 2 บรรทัด
                              // สั้น (One Day) = บรรทัดเดียว
                              child: Text(
                                  steps[i].$1.length > 10 &&
                                          RegExp(r'^[A-Za-z]+ [A-Za-z]+$')
                                              .hasMatch(steps[i].$1)
                                      ? steps[i].$1.replaceFirst(' ', '\n')
                                      : steps[i].$1,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: _t(11.0,
                                      height: 1.15,
                                      color: i == k
                                          ? _blue
                                          : i < k &&
                                                  !steps[i].$2 &&
                                                  !optional(i)
                                              ? warn
                                              : _ink3,
                                      weight: i == k
                                          ? FontWeight.w700
                                          : FontWeight.w500)),
                            ),
                          ),
                        ),
                        // กลายเป็น ✓: วงเขียวกระจายออกแล้วจาง (เล่นครั้งเดียวต่อการเปลี่ยน)
                        if (steps[i].$2)
                          Positioned(
                            left: x(i) - d,
                            top: lineY - d,
                            width: d * 2,
                            height: d * 2,
                            child: IgnorePointer(
                              child: TweenAnimationBuilder<double>(
                                key: ValueKey('pulse-$i-${steps[i].$2}'),
                                tween: Tween(begin: 0.0, end: 1.0),
                                duration: const Duration(milliseconds: 700),
                                curve: Curves.easeOutCubic,
                                builder: (context, p, _) => p >= 1.0
                                    ? const SizedBox.shrink()
                                    : Center(
                                        child: Container(
                                          width: d * (1.0 + 0.9 * p),
                                          height: d * (1.0 + 0.9 * p),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: _green.withValues(
                                                    alpha: 0.6 * (1.0 - p)),
                                                width: 2.0),
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        Positioned(
                          left: x(i) - d / 2,
                          top: lineY - d / 2,
                          // จุดโผล่ตามลำดับ (เด้งเบา ๆ)
                          child: Transform.scale(
                            scale: dotT(i),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => go(i),
                              child: AnimatedContainer(
                                duration: dur,
                                curve: Curves.easeInOutCubic,
                                width: d,
                                height: d,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  // หน้าปัจจุบัน: พื้นขาว + วงเส้นประ (วาดซ้อนด้านล่าง)
                                  color: i == k
                                      ? Colors.white
                                      // กรอกครบ = เขียว ✓
                                      : steps[i].$2
                                          ? _green
                                          : i < k && !optional(i)
                                              ? warn
                                              : rail,
                                ),
                                // เปลี่ยนสถานะ (เช่นกลายเป็น ✓) = ไอคอนเด้งเข้า
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 420),
                                  switchInCurve: Curves.easeOutBack,
                                  // เต็มวง: วงเส้นประ (CustomPaint) ต้องได้ขนาดเท่าจุด
                                  layoutBuilder: (cur, prev) => Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        ...prev,
                                        if (cur != null) cur
                                      ]),
                                  transitionBuilder: (c, a) => ScaleTransition(
                                      scale: a,
                                      child:
                                          FadeTransition(opacity: a, child: c)),
                                  child: KeyedSubtree(
                                    key: ValueKey(
                                        'dot-$i-${i == k}-${steps[i].$2}'),
                                    child: i == k
                                        ? CustomPaint(
                                            painter:
                                                const _DashRingPainter(dark),
                                            // หน้าปัจจุบัน = ดินสอ (กำลังกรอก)
                                            child: const _SolarIcon('ph-pencil',
                                                size: 12.0, color: dark))
                                        : steps[i].$2
                                            ? const _SolarIcon('ph-check',
                                                size: 14.0, color: Colors.white)
                                            : i < k && !optional(i)
                                                ? const Icon(
                                                    Icons.priority_high_rounded,
                                                    size: 13.0,
                                                    color: Colors.white)
                                                : const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ]);
                  },
                );
              },
            );
          }),
        ),
      ),
    );
  }

  /// ขั้นคัดกรองของพยาบาล (แสดงชื่อ "การรับเข้าห้อง ER"): การ์ดชุดเดียวกับแท็บคัดกรองของหน้าส่งตรวจ
  /// แบ่งเป็น stepper 3 หน้า (2026-10-20): อาการสำคัญ · ระดับความรู้สึกตัว · ความเร่งด่วน
  /// footer ย้อนกลับ | ถัดไป แบบซักประวัติ · หน้าสุดท้าย = บันทึก (แอนิเมชันสำเร็จ)
  Widget _wfTriageBody() {
    _admFresh(_caseP().hn);
    if (_ptPhone) return _admPhoneBody();
    _qCardNarrow = true;
    final tri = _triAssessCards();
    final pages = <(String, bool, List<Widget>)>[
      (
        'อาการสำคัญ',
        _triType.isNotEmpty &&
            (_qCc.isNotEmpty || _regCtl('cc').text.trim().isNotEmpty),
        [_triTypeCard(), _qCcCardClassic(), tri[7]]
      ),
      // V/S วัดที่ซักประวัติที่เดียว 2026-10-20: ค่าจากส่งตรวจดูฝั่งซ้าย (แท็บการส่งตรวจ)
      (
        'ระดับความรู้สึกตัว',
        _triE != null && _triV != null && _triM != null,
        [tri[1], tri[6]]
      ),
      ('ความเร่งด่วน', _triAct.isNotEmpty, [tri[3], tri[4], tri[5]]),
    ];
    _qCardNarrow = false;
    final pg = _admPage.clamp(0, pages.length - 1);
    final last = pg == pages.length - 1;
    void save() => _admSave();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _hxStepper([for (final p in pages) (p.$1, p.$2)], pg,
          onTap: (i) => setState(() => _admPage = i)),
      Expanded(
        child: _hxScrollHide(_wfFadePage(
          ListView(
            // key ตามหน้า: เปลี่ยนหน้า = เริ่มบนสุดเสมอ (design rule)
            key: ValueKey('wf-adm-list-$pg'),
            padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 96.0),
            children: [
              for (final (i, w) in pages[pg].$3.indexed)
                _Appear(key: ValueKey('adm-$pg-$i'), index: i, child: w),
            ],
          ),
          Padding(
            key: _wfBtnKey,
            padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
            child: Row(children: [
              _wfFootBack(() => setState(() {
                    if (pg == 0) {
                      _uiIdx = 0;
                    } else {
                      _admPage = pg - 1;
                    }
                  })),
              Expanded(
                child: SizedBox(
                  // จุดเริ่มแอนิเมชันบันทึกสำเร็จ
                  key: last ? _wfSaveBtnKey : null,
                  child: _navBtn(
                      last ? 'บันทึก' : 'ถัดไป',
                      last ? Icons.save_rounded : Icons.chevron_right_rounded,
                      last ? save : () => setState(() => _admPage = pg + 1),
                      trailing: !last),
                ),
              ),
            ]),
          ),
        )),
      ),
    ]);
  }

  /// ขั้นความรุนแรง AIS (พยาบาล): 6 ส่วนของร่างกายในหน้าเดียว แต่ละส่วนเลือกระดับ 0–6 จากชิป
  /// หัวหน้าแสดง ISS (ผลรวมกำลังสองของ 3 ส่วนที่สูงสุด) · footer ย้อนกลับ | บันทึก
  Widget _wfAisBody() {
    final f = _filled[_speechStep];
    final opts = _procMaster(_accAisTable);
    int? lv(String r) {
      final v = f[r];
      if (v == null) return null;
      final it = opts.where((o) => o.name == v).firstOrNull;
      return it == null ? null : int.tryParse(it.code);
    }

    final scores = [
      for (final r in _accRegions)
        if ((lv(r) ?? 0) > 0) lv(r)!
    ]..sort((a, b) => b.compareTo(a));
    final iss = scores.contains(6)
        ? 75
        : scores.take(3).fold<int>(0, (a, b) => a + b * b);
    final done = _accRegions.where((r) => f[r] != null).length;
    void save() => _wfSaveBurst('ความรุนแรง AIS', atFull: () {
          setState(() => _speechDone.add(_speechStep));
        }, onClose: _closeSpeech);

    Widget region(String r) {
      final cur = lv(r);
      return Container(
        margin: const EdgeInsets.only(bottom: 10.0),
        padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 12.0),
        decoration: _clyCardDeco,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r,
                        style: _t(13.5,
                            color: _inkTitle, weight: FontWeight.w700)),
                    Text(_terms[r] ?? '',
                        style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
                  ]),
            ),
            if (cur != null)
              Flexible(
                child: Text(f[r]!,
                    textAlign: TextAlign.right,
                    style: _t(12.0,
                        color: cur >= 3 ? _red : _blue,
                        weight: FontWeight.w700)),
              ),
          ]),
          const SizedBox(height: 8.0),
          // ระดับ 0–6 แถวเดียว (กะทัดรัด) · ชื่อระดับที่เลือกแสดงบนหัวส่วน
          Row(children: [
            for (final (i, o) in opts.indexed) ...[
              if (i > 0) const SizedBox(width: 6.0),
              Expanded(
                child: _Press(
                  radius: 10.0,
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(
                          () => f[r] == o.name ? f.remove(r) : f[r] = o.name);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 40.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: f[r] == o.name
                            ? ((int.tryParse(o.code) ?? 0) >= 3 ? _red : _blue)
                            : _panelSoft,
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: Text(o.code,
                          style: _num(15.0,
                              color: f[r] == o.name ? Colors.white : _inkTitle,
                              weight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
            ],
          ]),
        ]),
      );
    }

    return _wfFadePage(
      ListView(
        key: const ValueKey('wf-ais-list'),
        padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 96.0),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4.0, 0.0, 4.0, 10.0),
            child: Row(children: [
              Expanded(
                child: Text(
                    'เลือกระดับ AIS ของแต่ละส่วน ($done/${_accRegions.length})',
                    style: _t(12.5, color: _ink2, weight: FontWeight.w600)),
              ),
              Text('ISS $iss',
                  style: _t(14.0,
                      color: iss >= 16 ? _red : _inkTitle,
                      weight: FontWeight.w700)),
            ]),
          ),
          for (final r in _accRegions) region(r),
        ],
      ),
      Padding(
        key: _wfBtnKey,
        padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
        child: Row(children: [
          _wfFootBack(() => setState(() => _uiIdx = 0)),
          Expanded(
            child: SizedBox(
              key: _wfSaveBtnKey,
              child: _navBtn('บันทึก', Icons.save_rounded, save),
            ),
          ),
        ]),
      ),
    );
  }

  /// ขั้น Observe ของพยาบาล: ฟอร์มสังเกตอาการ + วินิจฉัยทางการพยาบาล (ชุดเดียวกับแท็บ Observe เดิม)
  /// footer ย้อนกลับ | บันทึก (แอนิเมชันสำเร็จ) · ขาดข้อมูล = ข้อความเตือนจาก _obsSave
  /// หน้าละหมวดแบบฟอร์มอุบัติเหตุ (stepper + การ์ดแบบเมนูแพทย์) อยู่ที่ tabs/phase/observe.dart
  Widget _wfObsBody() => _obsFlow();

  /// หน้าคำแนะนำของขั้นที่ใช้หน้ากรอกเฉพาะ (design rule: ทุกเมนูมีหน้าคำแนะนำก่อน)
  /// _uiIdx 0 = หน้าคำแนะนำ · กด "เริ่มกรอก" = 1 (เปลี่ยนขั้นแล้วกลับเป็น 0)
  /// ขั้นรับคำสั่งแพทย์ (พยาบาล): คำสั่งจริงจากแพทย์ (_allTasks) แยกหน้าตามหมวด
  /// แต่ละแถว: ชื่อ + ด่วน · สั่งเมื่อ/โดย · ปุ่ม "รับคำสั่ง" (รับแล้ว = เช็กเขียว แตะซ้ำ = ยกเลิกการรับ)
  /// คำสั่งหลายรอบ: แตะแถว = sheet บันทึกรอบ (เดิม) · หน้าสุดท้าย = สรุป + บันทึก (แอนิเมชันสำเร็จ)
  /// รับคำสั่งจากการ์ดฝั่งซ้าย = เปิดขั้นรับคำสั่งแพทย์ (แผงขวา) ที่หน้ากรอกของรายการนั้น
  /// ที่เดียวที่บันทึกรับคำสั่ง/ผล (ไม่มีแผ่นรับคำสั่งแยก)
  /// ออกจากหน้าบันทึกรายการรับคำสั่ง (กลับหน้ารายการ): คืนค่า V/S เดิมของซักประวัติ
  /// ใช้ทั้งปุ่มย้อนใน footer และปุ่มกลับแถบบนของหน้าย่อยซ้อนบนมือถือ (_wfNestedNav)
  /// มือถือ: ไม่มีหน้าเลือกแฟ้ม/แฟ้ม/หมวด (เห็นรายการคำสั่งในหน้าคำสั่งแพทย์ก่อนเข้าอยู่แล้ว)
  /// = ปิดขั้นกลับหน้าคำสั่งแพทย์ (ผู้ใช้ 2026-12-16 "หน้าพวกนี้ไม่ต้องมีแล้ว" · "แค่ใน mobile")
  void _recvBack() {
    setState(() {
      if (_recvVsSnap case final m?) {
        m.forEach((k, v) => _triCtl(k).text = v);
        _triVsAt = _recvVsAt;
        _recvVsSnap = null;
      }
      _recvOpen = null;
      _soFocusName = null;
      if (_ptPhone) {
        _recvSec = null;
        _recvCat = null;
      }
    });
    if (_ptPhone) _closeSpeech();
  }

  /// มือถือ หลังบันทึกรายการรับคำสั่ง กด "ดูข้อมูลที่บันทึก": ปิดขั้น → หน้าคำสั่งแพทย์
  /// เลือกชุด + แท็บแฟ้มของรายการ · ล้างชิปประเภท · กางรายการ แล้วเลื่อนไปให้เห็น (ไฮไลต์ 1.6 วิ)
  /// (ผู้ใช้ 2026-12-16 "ให้ไป focus ที่ task นั้นสิ ตอนนี้มันกระจายไปหน้าอื่นมั่วไปหมด")
  void _recvViewSaved(String name) {
    final hn = _caseP().hn;
    final rounds = _soRoundsOf(hn);
    var ri = rounds.indexWhere((x) => x.items.any((o) => o.$1 == name));
    bool? one =
        ri < 0 ? null : rounds[ri].items.firstWhere((o) => o.$1 == name).$4;
    // รายการที่มาจากชุดคำสั่ง (ไม่อยู่ใน items ของครั้งนั้นตรง ๆ) เช่น คำสั่งทำเป็นรอบ
    // = หาในรายการของชุด (_soSetItems) · เปิดจากการ์ดงานวันนี้ (ผู้ใช้ 2026-12-17)
    for (var i = 0; ri < 0 && i < rounds.length; i++) {
      final o = _soSetItems(hn, rounds[i], rounds)
          .where((x) => x.$1 == name)
          .firstOrNull;
      if (o != null) {
        ri = i;
        one = o.$4;
      }
    }
    if (_speechOpen) _closeSpeech();
    setState(() {
      if (ri >= 0) _soSel[hn] = ri;
      _soRecTabSel[hn] = one == true ? 'One Day' : 'Continuation';
      _soRecCatSel.removeWhere((k, _) => k.startsWith('$hn|'));
    });
    _ptDetGo(3);
    // หลังหน้าเปลี่ยนเสร็จ ค่อยกาง + จำ context ของการ์ด แล้วเลื่อนไปหา
    Future.delayed(const Duration(milliseconds: 480), () {
      if (!mounted) return;
      setState(() => _soRecJump = name);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _soFocusCtx[name];
        if (c != null && c.mounted) {
          Scrollable.ensureVisible(c,
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              alignment: 0.15);
        }
        Future.delayed(const Duration(milliseconds: 1600), () {
          if (mounted) setState(() => _soRecJump = null);
        });
      });
    });
  }

  void _recvGo(String title) {
    final st = _steps.indexWhere((x) => x.$2 == 'รับคำสั่งแพทย์');
    if (st < 0) return;
    if (!_speechOpen || _speechStep != st) _openSpeech(step: st);
    // มือถือ: ขั้นเปิดค้างแบบย่ออยู่ = กางเต็มจอ (ไม่งั้นหน้าบันทึกเปิดอยู่ใต้แคปซูล มองไม่เห็น)
    _ptWfMini.value = false;
    setState(() {
      _uiIdx = 1;
      _recvOpen = null;
      _recvPending = title;
    });
  }

  Widget _wfOrderRecvBody() {
    final hn0 = _caseP().hn;
    // รายการ = ชุดเดียวกับหน้าคำสั่งแพทย์ฝั่งซ้าย: ครั้งล่าสุดของแต่ละชุด (ครั้งก่อนอยู่ในประวัติ)
    // ไม่รวมรายการที่ยกเลิก + คำสั่งทำเป็นรอบที่ผูกกับครั้งนั้น · ชื่อ → (ครั้งที่สั่ง, One Day, สถานะในใบ)
    final rounds0 = _soRoundsOf(hn0);
    final cur = <String, (_SoRound, bool, String)>{};
    final setSeen = <String>{};
    for (final r in rounds0) {
      if (!setSeen.add(r.set)) continue;
      for (final o in [
        for (final o in r.items)
          if (!_soCancelled.contains('${r.no}|${r.time}|${o.$1}')) o,
        ..._soRepeatItems(hn0, r, rounds0),
      ]) {
        cur.putIfAbsent(o.$1, () => (r, o.$4, o.$3));
      }
    }
    bool isOne(_Task t) => cur[t.title]?.$2 ?? false;

    // หมวดของรายการ = หมวดเดียวกับฝั่งซ้าย (_soRoundCatOf ตามใบ) ไม่เดาจากชื่อ
    // (เดิมเดาจากชื่อ: EKG ตกไปหมวด X-ray แล้วถูกกรองออก ทั้งที่ฝั่งซ้ายเป็นหัตถการ)
    String oc(_Task t) {
      final c = cur[t.title];
      if (c == null) return _orderCat(t);
      return switch (_soRoundCatOf(c.$1, t.title)) {
        'Medication' => 'ยา / เวชภัณฑ์',
        'Lab' => 'Lab',
        'X-ray' => 'X-ray / ตรวจพิเศษ',
        _ => 'หัตถการ / การพยาบาล',
      };
    }

    // พยาบาลรับเฉพาะงานที่ทำเอง: Lab / X-ray ไม่ต้องรับ (ไปตามระบบส่งตรวจ)
    final every = [
      for (final t in _allTasks)
        // + รายการที่เปิดมาจากการ์ดคำสั่งในภาพรวม (เช่น งานวัดเป็นรอบ) แม้ไม่อยู่ในใบครั้งล่าสุด
        if ((t.time.isNotEmpty && cur.containsKey(t.title) ||
                t.title == _recvPending ||
                t.title == _recvOpen) &&
            !const {'Lab', 'X-ray / ตรวจพิเศษ'}.contains(oc(t)))
          t
    ]..sort((a, b) => a.time.compareTo(b.time));
    // เลือก One Day / Continuation ก่อน แล้วค่อยเลือกหมวด · null = หน้าเลือกแฟ้ม
    final secs = [
      for (final (name, one) in const [
        ('One Day', true),
        ('Continuation', false)
      ])
        if (every.any((t) => isOne(t) == one)) (name, one),
    ];
    final sec = secs.where((x) => x.$1 == _recvSec).firstOrNull;
    final all = sec == null
        ? every
        : [
            for (final t in every)
              if (isOne(t) == sec.$2) t
          ];
    final groups = <String, List<_Task>>{};
    for (final t in all) {
      (groups[oc(t)] ??= []).add(t);
    }
    final cats = [
      for (final c in _orderCats)
        if (groups.containsKey(c)) c
    ];
    // รับคำสั่ง = รับทราบอย่างเดียว (ลงชื่อ/เวลาในใบ _soAccepted) · ทำตามคำสั่งไปทำในเมนูของงานนั้น
    // ทำแล้ว = ทำแล้วในใบ หรือบันทึกทำแล้ว · รับแล้ว = รับทราบแล้ว หรือทำไปแล้ว
    bool doneT(_Task t) => cur[t.title]?.$3 == 'ทำแล้ว' || _isDone(t.title);
    bool got(_Task t) => switch (cur[t.title]) {
          (final r, _, _) => doneT(t) || _soGot(hn0, r, t.title) != null,
          null => _isDone(t.title),
        };
    void ack(_Task t) {
      final c = cur[t.title];
      if (c == null || got(t)) return;
      final n = DateTime.now();
      _soAccepted['$hn0|${c.$1.no}|${c.$1.time}|${t.title}'] = (
        _taskDoer,
        '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}'
      );
    }

    // หมวดที่เปิดอยู่ (null = หน้ารวมเลือกหมวด) · หมวดหายไปแล้ว = กลับหน้ารวม
    final open = cats.contains(_recvCat) ? _recvCat : null;

    // หน้าตาเดียวกับหน้าตอนสั่ง/ประวัติคำสั่ง: หัวหมวด + ภาพประเภท + "รับแล้ว x/y"
    // รายการเป็นการ์ดเส้นขอบ 0.5 เรียงลงมา (ไม่มีเส้นต้นไม้) · คำสั่งทำเป็นรอบ (×N) มีแถบรอบตัวเดียวกัน
    String art(String c) => switch (c) {
          'ยา / เวชภัณฑ์' => 'assets/images/er_os_med.png',
          'Lab' => 'assets/images/er_os_lab.png',
          'X-ray / ตรวจพิเศษ' => 'assets/images/er_os_xray.png',
          _ => 'assets/images/er_os_proc_cap.png',
        };
    final hn = _caseP().hn;

    // รับคำสั่ง (ลงชื่อ/เวลา) · ×N = ลงรอบนี้ ครบทุกรอบแล้วค่อยนับว่ารับครบ
    // [at] = เวลาที่ทำ (เลือกเองในหน้ากรอก) · ไม่ระบุ = ตอนนี้
    void accept(_Task t, {DateTime? at}) {
      final when = at ?? DateTime.now();
      final rounds = _taskRoundInfo(t);
      if (rounds != null && rounds.own) {
        final recs = _taskRounds.putIfAbsent(_roundKey(t), () => []);
        setState(() => recs.add((_taskDoer, when)));
        if (recs.length >= rounds.n && !_isDone(t.title)) _taskToggle(t);
      } else if (!_isDone(t.title)) {
        _taskToggle(t);
      }
      if (at != null && _isDone(t.title)) _taskDoneAt[t.title] = at;
      HapticFeedback.mediumImpact();
    }

    // แตะรายการ = หน้าย่อยกรอกค่า (ฝั่งขวา) · ซ้ายไปที่การ์ดของรายการนี้ในหน้าคำสั่งแพทย์
    // รับแล้ว = เปิดค่าที่บันทึกไว้มาแก้
    // ใช้ชุดสัญญาณชีพไหม: งาน V/S หรือฟอร์มที่ตั้งไว้มีชุดสัญญาณชีพ
    bool vsOf(_Task t) {
      final form = _soFormFor(t.title);
      return form.isEmpty
          ? _taskKind(t) == 'vs'
          : form.any((f) => f.type == 'vs');
    }

    // ผู้ทำเริ่มต้น = ผู้ใช้ที่ล็อกอิน (ชื่อตาม master er_staff ถ้าจับคู่ชื่อต้นได้ ไม่งั้นชื่อเต็มของผู้ใช้)
    String meDoer() {
      final first = _taskDoer
          .replaceAll(RegExp(r'^(พย\.|นพ\.|พญ\.)\s*'), '')
          .split(' ')
          .first;
      return _procMaster('er_staff')
              .where((x) => x.name.contains(first))
              .firstOrNull
              ?.name ??
          _taskDoer;
    }

    void openRec(_Task t) {
      final kind = _taskKind(t);
      final idx = (_taskRounds[_roundKey(t)]?.length ?? 1) - 1;
      final saved = _isDone(t.title)
          ? _taskRec['${_roundKey(t)}|${idx < 0 ? 0 : idx}']
          : null;
      setState(() {
        _recvAt = null;
        _recvShowErr = false;
        _recvForm
          ..clear()
          ..addAll(saved ??
              {
                if (kind == 'proc') 'ผู้ทำ': meDoer(),
              });
        _recvOpen = t.title;
        if (vsOf(t)) {
          // เก็บค่าที่ซักประวัติกรอกค้างไว้ แล้วเริ่มรอบวัดใหม่ (คืนค่าตอนออกจากหน้า)
          const ks = ['sbp', 'dbp', 'hr', 'rr', 'bt', 'spo2'];
          _recvVsSnap ??= {
            for (final k in [...ks, 'wt', 'ht']) k: _triCtl(k).text
          };
          _recvVsAt = _triVsAt;
          // แก้ผลที่บันทึกแล้ว = เติมค่าเดิมกลับ (เก็บเป็น BP HR RR SpO₂ BT)
          final bp = (saved?['BP'] ?? '').split('/');
          final prev = {
            'sbp': bp.first,
            'dbp': bp.length > 1 ? bp[1] : '',
            'hr': saved?['HR'] ?? '',
            'rr': saved?['RR'] ?? '',
            'bt': saved?['BT'] ?? '',
            'spo2': saved?['SpO₂'] ?? '',
          };
          for (final k in ks) {
            _triCtl(k).text = prev[k]!;
          }
          // น้ำหนัก/ส่วนสูง ไม่วัดใหม่ทุกรอบ = ดึงจากรอบก่อน (รอบล่าสุดที่บันทึกไว้)
          // ไม่มีรอบไหนบันทึก = ค่าที่วัดของการมาครั้งนี้ (erBody ชุดเดียวกับหน้าผู้ป่วย)
          // (ผู้ใช้ 2026-12-16 "นน สส ให้ดึงจากรอบก่อน")
          String? lastOf(String k) {
            for (var i = idx; i >= 0; i--) {
              final v = _taskRec['${_roundKey(t)}|$i']?[k];
              if (v != null && v.trim().isNotEmpty) return v.trim();
            }
            return null;
          }

          final body = erBody(_case);
          String num(double v) =>
              v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
          _triCtl('wt').text = saved?['น้ำหนัก'] ??
              lastOf('น้ำหนัก') ??
              (_case.blank
                  ? (_case.added?.kg == null ? '' : num(_case.added!.kg!))
                  : num(body.kg));
          _triCtl('ht').text = saved?['ส่วนสูง'] ??
              lastOf('ส่วนสูง') ??
              (_case.blank
                  ? (_case.added?.cm == null ? '' : num(_case.added!.cm!))
                  : '${body.cm}');
          _triVsAt = null;
        }
      });
      _soGoTo(t.title);
    }

    // มาจากการ์ดฝั่งซ้าย: เข้าแฟ้มของรายการแล้วเปิดหน้ากรอกเลย (หลังสร้างหน้าเสร็จ)
    if (_recvPending case final p?) {
      _recvPending = null;
      if (every.where((t) => t.title == p).firstOrNull case final t?) {
        _recvSec = isOne(t) ? 'One Day' : 'Continuation';
        _recvCat = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) openRec(t);
        });
      }
    }

    // หน้าย่อยของรายการที่เปิดอยู่: หัว (หมวด › ชื่อ) + ช่องตามประเภท · footer ย้อนกลับ | บันทึกผล
    if (all.where((t) => t.title == _recvOpen).firstOrNull case final t?) {
      final kind = _taskKind(t);
      final was = _isDone(t.title);
      // ค่าที่ต้องวัดตามที่แพทย์ตั้ง (หรือเดาจากชื่อคำสั่ง)
      // หัตถการ: ยังไม่มีผู้ทำ (เปิดก่อนมีค่าเริ่ม / ค่าเดิมว่าง) = ผู้ใช้ที่ล็อกอิน
      if (kind == 'proc' && (_recvForm['ผู้ทำ'] ?? '').trim().isEmpty) {
        _recvForm['ผู้ทำ'] = meDoer();
      }
      // ตั้งไว้ หรือชุดสำเร็จรูปตามชื่อคำสั่ง (เช่น SOS score = ตัวนับ) · ไม่มี = ฟอร์มตามประเภทงาน
      final custom = switch (_soFormFor(t.title)) {
        final f when f.isNotEmpty => f,
        _ => null,
      };
      final hasVs = vsOf(t);
      // การ์ดชุดเดียวกับหน้าระบุรายละเอียดคำสั่ง (_soEditBody card): ขาว ขอบ 0.5 มุม 16 หัวข้อ 16 หนา
      var rise = 0;
      Widget recCard(String title, Widget child) => _Rise(
          index: ++rise,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12.0),
            padding: const EdgeInsets.fromLTRB(8.0, 14.0, 8.0, 6.0),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8.0, 0.0, 8.0, 8.0),
                    child: Text(title,
                        style: _t(16.0,
                            color: _inkTitle, weight: FontWeight.w700)),
                  ),
                  child,
                ]),
          ));
      // V/S: ใช้รายการ V/S ชุดเดียวกับซักประวัติ (ช่องค่าร่วมกัน) · ออกจากหน้า = คืนค่าเดิมของซักประวัติ
      void back() => _recvBack();
      // ตรวจฟอร์มก่อนบันทึก (ช่องบังคับ · ตัวเลข · ช่วงค่า) · ไม่ผ่าน = เตือนใต้ช่อง ไม่เริ่มกดค้าง
      bool recValid() {
        final bad = (custom ?? _taskRecSpec(kind))
            .any((f) => _mErr(f, _recvForm[f.label]) != null);
        if (!bad) return true;
        HapticFeedback.heavyImpact();
        setState(() => _recvShowErr = true);
        return false;
      }

      void saveRec() {
        if (!recValid()) return;
        if (vsOf(t)) {
          String v(String k) => _triCtl(k).text.trim();
          _recvForm
            ..['BP'] = v('sbp').isEmpty || v('dbp').isEmpty
                ? ''
                : '${v('sbp')}/${v('dbp')}'
            ..['HR'] = v('hr')
            ..['RR'] = v('rr')
            ..['SpO₂'] = v('spo2')
            ..['BT'] = v('bt')
            // เก็บน้ำหนัก/ส่วนสูงของรอบนี้ไว้ให้รอบถัดไปดึงต่อ
            ..['น้ำหนัก'] = v('wt')
            ..['ส่วนสูง'] = v('ht');
        }
        if (!was) accept(t, at: _recvAt);
        final idx = (_taskRounds[_roundKey(t)]?.length ?? 1) - 1;
        _taskRec['${_roundKey(t)}|${idx < 0 ? 0 : idx}'] = {
          'เวลาที่ทำ': _taskClock(_recvAt ?? DateTime.now()),
          for (final e in _recvForm.entries)
            if (e.value.trim().isNotEmpty) e.key: e.value.trim()
        };
        if (vsOf(t)) _taskVsToCase(_recvForm, _recvAt ?? DateTime.now());
        // แอนิเมชันบันทึกสำเร็จแบบเดียวกับทุกขั้น (เขียวเต็มแผง + เช็ก) แล้วกลับหน้ารายการ
        // ดูข้อมูลที่บันทึก = หน้าคำสั่งแพทย์ที่รายการนี้ (ไม่ใช่เดาหน้าจากชื่อขั้น · ผู้ใช้ 2026-12-16)
        _wfSaveBurst(t.title,
            onClose: back,
            from: _recvHoldKey,
            onView: _ptPhone ? () => _recvViewSaved(t.title) : null);
      }

      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: _hxScrollHide(_wfFadePage(
            ListView(
              key: ValueKey('recv-${t.title}'),
              padding: _ptPhone
                  ? const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 96.0)
                  : const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 96.0),
              children: [
                // breadcrumb แบบหน้าในแฟ้ม: รับคำสั่งแพทย์ / แฟ้ม / รายการนี้ · แตะชั้นก่อนหน้า = กลับ
                // มือถือ: ไม่มี (แถบบนของหน้าย่อยซ้อนบอกชื่อรายการ + ปุ่มกลับแล้ว)
                if (!_ptPhone)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14.0),
                    child: Row(children: [
                      _CrumbPrev('รับคำสั่งแพทย์',
                          onTap: () => setState(() {
                                _recvOpen = null;
                                _recvSec = null;
                                _recvCat = null;
                              })),
                      const _CrumbSep(),
                      if (sec != null) ...[
                        _CrumbPrev(sec.$1, onTap: back),
                        const _CrumbSep(),
                      ],
                      Flexible(
                        child: Text(t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(14.0,
                                color: _inkTitle, weight: FontWeight.w600)),
                      ),
                    ]),
                  ),
                // หัว: ชื่อคำสั่ง (+ ด่วน) · ผู้สั่ง เวลา
                // ใต้หัว = การ์ดแบบหน้าระบุรายละเอียดคำสั่ง (ขาว ขอบ 0.5 หัวข้อ 16 หนา)
                // appear: หัวแล้วการ์ดไล่ขึ้นทีละใบ (_Rise ชุดเดียวกับหน้าอื่น) · เปิดรายการใหม่ = เล่นใหม่
                _Rise(
                  index: 0,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // มือถือ: ชื่อรายการอยู่แถบบนแล้ว เหลือป้ายด่วน (ถ้ามี) + ผู้สั่ง/เวลา
                        if (!_ptPhone) ...[
                          Text.rich(TextSpan(children: [
                            TextSpan(
                                text: t.title,
                                style: _t(22.0,
                                    color: _inkTitle, weight: FontWeight.w700)),
                            if (t.urgent && !was)
                              TextSpan(
                                  text: '  ด่วน',
                                  style: _t(14.0,
                                      color: _red, weight: FontWeight.w700)),
                          ])),
                          const SizedBox(height: 4.0),
                        ] else if (t.urgent && !was)
                          Text('ด่วน',
                              style: _t(14.0,
                                  color: _red, weight: FontWeight.w700)),
                        Text('สั่ง ${_clock(t.time)}  ${t.by}',
                            style: _t(13.5,
                                color: _ink3, weight: FontWeight.w500)),
                      ]),
                ),
                const SizedBox(height: 16.0),
                // คำสั่งแพทย์ (รายละเอียดในใบ) · ใบที่ทำแล้ว = รายละเอียดเป็นผลที่ทำ ไม่แสดง
                if (cur[t.title] case (final r, _, final st)
                    when st != 'ทำแล้ว')
                  if (r.items
                          .where((o) => o.$1 == t.title)
                          .firstOrNull
                          ?.$2
                          .trim()
                      case final d? when d.isNotEmpty)
                    recCard(
                        'หมายเหตุจากแพทย์',
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(8.0, 2.0, 8.0, 10.0),
                          child: Text(d,
                              style: _t(15.0,
                                  color: _inkTitle,
                                  weight: FontWeight.w500,
                                  height: 1.5)),
                        )),
                // หัตถการ: ผู้ทำ / ผู้ช่วย (แผ่นเลือกคนชุดเดียวกับหน้าระบุหัตถการ) · ค่าเริ่ม ผู้ทำ = ผู้ใช้
                if (kind == 'proc')
                  Builder(builder: (_) {
                    List<String> lines(String k) => [
                          for (final x in (_recvForm[k] ?? '').split('\n'))
                            if (x.trim().isNotEmpty) x.trim()
                        ];
                    final doers = lines('ผู้ทำ'), assists = lines('ผู้ช่วย');
                    Future<void> pick() => _listFlow([
                          _ListStep('ผู้ทำและผู้ช่วย',
                              [for (final x in _procMaster('er_staff')) x.name],
                              short: 'ผู้ทำ',
                              people: true,
                              many: true,
                              tags: const ['ผู้ทำ', 'ผู้ช่วย'],
                              tagOf: (o) => lines('ผู้ทำ').contains(o)
                                  ? 'ผู้ทำ'
                                  : lines('ผู้ช่วย').contains(o)
                                      ? 'ผู้ช่วย'
                                      : null,
                              setTag: (o, tg) => setState(() {
                                    final d = lines('ผู้ทำ')..remove(o);
                                    final a = lines('ผู้ช่วย')..remove(o);
                                    if (tg == 'ผู้ทำ') d.add(o);
                                    if (tg == 'ผู้ช่วย') a.add(o);
                                    _recvForm['ผู้ทำ'] = d.join('\n');
                                    _recvForm['ผู้ช่วย'] = a.join('\n');
                                  }),
                              current: () => _recvForm['ผู้ทำ'],
                              apply: (_) {}),
                        ]);
                    return recCard(
                        'ผู้ทำหัตถการ',
                        Column(mainAxisSize: MainAxisSize.min, children: [
                          _procRow(
                              'ผู้ทำ',
                              doers.isEmpty
                                  ? null
                                  : _procPersonName(doers.first),
                              first: true,
                              placeholder: 'เลือกผู้ทำ',
                              sub: doers.length > 1
                                  ? 'และอีก ${doers.length - 1} คน'
                                  : doers.isEmpty
                                      ? null
                                      : _procPersonRole(doers.first),
                              faces: doers.isEmpty ? null : _procFaces(doers),
                              onTap: pick),
                          _procRow(
                              'ผู้ช่วย',
                              assists.isEmpty
                                  ? null
                                  : _procPersonName(assists.first),
                              placeholder: 'เลือกผู้ช่วย',
                              sub: assists.length > 1
                                  ? 'และอีก ${assists.length - 1} คน'
                                  : assists.isEmpty
                                      ? null
                                      : _procPersonRole(assists.first),
                              faces:
                                  assists.isEmpty ? null : _procFaces(assists),
                              onTap: pick),
                        ]));
                  }),
                // เวลาที่ทำ (ทุกคำสั่ง): ค่าเริ่ม = ตอนนี้ · แตะ = แผ่นเลือกวันเวลาชุดเดียวกับหัตถการ
                recCard(
                    'เวลาที่ทำ',
                    _procRow(
                        'เวลาที่ทำ',
                        _recvAt == null
                            ? 'ตอนนี้ ${_taskClock(DateTime.now())}'
                            : '${_thDate(_recvAt!)} ${_taskClock(_recvAt!)}',
                        first: true, onTap: () async {
                      final now = DateTime.now();
                      final d = await _dtSheet(
                          title: 'เวลาที่ทำ',
                          sub: t.title,
                          initial: _recvAt ?? now,
                          first: now.subtract(const Duration(days: 1)),
                          last: now,
                          lateNote: 'เลยเวลาปัจจุบัน');
                      if (d != null && mounted) setState(() => _recvAt = d);
                    })),
                if (custom != null)
                  recCard(
                      'บันทึกผล',
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, f) in custom.indexed) ...[
                              // เส้นคั่นระหว่างแต่ละช่อง เหมือนตัวอย่างในตัวสร้างฟอร์ม
                              if (i > 0)
                                const Padding(
                                  padding:
                                      EdgeInsets.fromLTRB(8.0, 12.0, 8.0, 0.0),
                                  child: Divider(
                                      height: 1.0, color: Color(0xFFE8EAED)),
                                ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8.0),
                                child: _mFieldView(f, _recvForm, setState,
                                    key: '${t.title}$i', showErr: _recvShowErr),
                              ),
                            ],
                            const Padding(
                              padding: EdgeInsets.fromLTRB(8.0, 12.0, 8.0, 0.0),
                              child: Divider(
                                  height: 1.0, color: Color(0xFFE8EAED)),
                            ),
                            ..._taskRecFields('other', _recvForm, setState,
                                stacked: true),
                          ]))
                else if (hasVs)
                  recCard('บันทึกผล',
                      // ฟอร์ม V/S ไม่มีหัว "สัญญาณชีพ" + ปุ่มสแกน/พูดซ้ำ (หัวการ์ดบอกแล้ว)
                      Builder(builder: (_) {
                    final flat = _qFlat, noKeys = _qNoKeys;
                    _qCardNarrow = true;
                    _qFlat = true;
                    _qNoKeys = true;
                    final card = _triAssessCards().first;
                    _qFlat = flat;
                    _qNoKeys = noKeys;
                    _qCardNarrow = false;
                    // ไม่ให้เลือกข้อความในฟอร์ม V/S (ช่องถือ GlobalKey ชุดเดียวกับซักประวัติ สร้างใหม่ตอนบันทึก
                    // = ตัวเลือกข้อความของหน้าหาช่องไม่เจอ จอแดง "selectable is not in this registrar"
                    // ผู้ใช้ 2026-12-16)
                    return SelectionContainer.disabled(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: card,
                      ),
                    );
                  }))
                else
                  recCard(
                      'บันทึกผล',
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _taskRecFields(kind, _recvForm, setState,
                              stacked: true, showErr: _recvShowErr))),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
              child: Row(children: [
                // มือถือ: ไม่มีปุ่มย้อนใน footer (แถบบนของหน้าย่อยซ้อนมีปุ่มกลับแล้ว · ผู้ใช้ 2026-12-16
                // "ปุ่มย้อนกลับซ้ำซ้อน")
                if (!_ptPhone) _wfFootBack(back),
                Expanded(
                  // ยังไม่รับ = กดค้างเพื่อบันทึกผล (ปุ่มเดียวกับแผ่นรับคำสั่ง) · แก้ผลที่บันทึกแล้ว = ปุ่มปกติ
                  child: was
                      ? _navBtn('บันทึกการแก้ไข', Icons.check_rounded, saveRec)
                      : SizedBox(
                          // จุดเริ่มแอนิเมชันบันทึกสำเร็จ (เขียวแผ่จากปุ่ม)
                          // key ของปุ่มนี้เอง (ไม่ใช้ _wfSaveBtnKey: footer หลักของขั้นอาจถือ key นั้นพร้อมกัน
                          // = Duplicate GlobalKey · ผู้ใช้ 2026-12-16)
                          key: _recvHoldKey,
                          height: 52.0,
                          child: _SlideConfirm(
                            key: ValueKey('recv-hold-${t.title}'),
                            label: 'กดค้างเพื่อบันทึกผล',
                            style: _t(14.0,
                                color: Colors.white, weight: FontWeight.w700),
                            canStart: recValid,
                            onDone: saveRec,
                          ),
                        ),
                ),
                _wfFootFill(hasVs),
              ]),
            ),
          )),
        ),
      ]);
    }

    // แถวแบบการ์ดรายการในหน้าสั่ง (การ์ดในการ์ด ขาว เส้น 0.5 ห่างขอบ 8)
    // ชื่อ + ด่วน · บรรทัดรอง = สั่งเมื่อ/โดย หรือ รับแล้ว · วงติ๊กขวา (รับแล้ว = ทึบ ✓)
    // แตะ = รับคำสั่ง (แผ่นรับคำสั่ง) · รับแล้ว แตะวง = ยกเลิกการรับ
    Widget row(_Task t, bool first) {
      final done = got(t);
      final at = _taskDoneAt[t.title];
      final rec = _taskRounds[_roundKey(t)];
      final n =
          int.tryParse(RegExp(r'×(\d+)').firstMatch(t.title)?.group(1) ?? '') ??
              0;
      return Padding(
        padding: const EdgeInsets.fromLTRB(8.0, 4.0, 8.0, 4.0),
        child: Material(
          color: _panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.0),
            side: const BorderSide(color: Color(0xFFDADCE0), width: 0.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openRec(t),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14.0, 12.0, 10.0, 12.0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text.rich(TextSpan(children: [
                                TextSpan(
                                    text: t.title,
                                    style: _t(14.0,
                                        color: _inkTitle,
                                        weight: FontWeight.w600)),
                                if (t.urgent && !done)
                                  TextSpan(
                                      text: '  ด่วน',
                                      style: _t(12.0,
                                          color: _red,
                                          weight: FontWeight.w700)),
                              ])),
                              Text(
                                  done
                                      ? 'รับแล้ว${at == null ? '' : ' ${_taskClock(at)}'} ${_taskDoneBy[t.title] ?? ''}'
                                          .trim()
                                      : rec != null && rec.isNotEmpty
                                          ? 'ทำแล้ว ${rec.length}${n > 0 ? '/$n' : ''} รอบ  สั่ง ${_clock(t.time)} ${t.by}'
                                          : 'สั่ง ${_clock(t.time)} ${t.by}',
                                  style: _t(12.0,
                                      color: _ink3, weight: FontWeight.w500)),
                            ]),
                      ),
                      const SizedBox(width: 8.0),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => done ? _taskToggle(t) : accept(t),
                        child: Padding(
                          padding: const EdgeInsets.all(6.0),
                          child: _SoCheck(id: 'recv|$hn|${t.title}', on: done),
                        ),
                      ),
                    ]),
                    // ทำเป็นรอบ: แถบรอบตัวเดียวกับหน้าตอนสั่ง/ประวัติคำสั่ง
                    if (n > 0 && !done)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0.0, 10.0, 4.0, 0.0),
                        child: _soRoundTrackOf(hn, t.title),
                      ),
                  ]),
            ),
          ),
        ),
      );
    }

    // หมวด: หัว (ชื่อ + รับแล้ว x/y + ภาพประเภทมุมขวา) · รายการการ์ดเรียงลงมา · ไม่มีกรอบการ์ดครอบ
    // หมวด = การ์ดแบบหน้าสั่ง (ขาว เส้น 0.5 มุม 16) · หัว: ชื่อ + รับแล้ว x/y · ภาพประเภทมุมขวาบน
    // รายการเป็นการ์ดซ้อนห่างขอบ 8 · ปุ่มรับทั้งหมด = แคปซูลเต็มกว้างท้ายการ์ด
    Widget card(String title, List<Widget> rows, {Widget? action}) {
      final list = groups[title] ?? const <_Task>[];
      return Container(
        margin: const EdgeInsets.only(bottom: 12.0),
        padding: const EdgeInsets.fromLTRB(0.0, 2.0, 0.0, 4.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            right: 20.0,
            top: 8.0,
            child: IgnorePointer(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rc) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Colors.white, Colors.transparent],
                  stops: [0.0, 0.45, 0.85],
                ).createShader(rc),
                child: Image.asset(art(title), width: 52.0, height: 52.0),
              ),
            ),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 90.0, 6.0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title.split(' /').first,
                        style: _t(14.0,
                            color: _inkTitle, weight: FontWeight.w700)),
                    Text('รับแล้ว ${list.where(got).length}/${list.length}',
                        style: _t(12.0, color: _ink3, weight: FontWeight.w500)),
                  ]),
            ),
            ...rows,
            if (action != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(8.0, 4.0, 8.0, 4.0),
                child: action,
              ),
          ]),
        ]),
      );
    }

    // แถวรายการของหมวด (การ์ดหมวด + รายการ + รับทั้งหมด)
    Widget catCard(String c) {
      final list = groups[c]!;
      final left = list.where((t) => !got(t)).length;
      return card(
          c,
          [
            for (final (i, t) in list.indexed) row(t, i == 0),
          ],
          // รับทั้งหมวดในครั้งเดียว (ไม่แตะรายการที่รับแล้ว)
          action: left < 2
              ? null
              : FilledButton.tonal(
                  onPressed: () {
                    for (final t in list) {
                      if (!got(t)) _taskToggle(t);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE2EAF8),
                    minimumSize: const Size.fromHeight(44.0),
                    shape: const StadiumBorder(),
                  ),
                  child: Text('รับทั้งหมด ($left)',
                      style: _t(14.0, color: _blue, weight: FontWeight.w600)),
                ));
    }

    // หน้ารวม: การ์ดแบบหน้าหัตถการ (หัวข้อ + คำอธิบาย + hero มุมขวา)
    // แถวต่อหมวด: ภาพประเภท · ชื่อ · รับแล้ว x/y · ครบ = วงติ๊ก ✓ · แตะ = เปิดหมวดนั้น
    // หน้าเลือกแฟ้ม: One Day / Continuation · การ์ดแบบเดียวกับหน้ารวมหมวด
    Widget secHub() {
      final body = Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: Column(children: [
          for (final (i, (name, one)) in secs.indexed)
            if ([
              for (final t in every)
                if (isOne(t) == one) t
            ]
                case final list)
              if (list.where(got).length case final n)
                // การ์ดแฟ้มแยกใบ (nested card ขาว + เส้น 0.5) · แตะ = เข้าแฟ้ม
                // Material ห่อ = ripple ตอนแตะไม่โดนพื้นการ์ดทับ
                Padding(
                  padding: EdgeInsets.only(top: i > 0 ? 8.0 : 0.0),
                  child: Material(
                    color: _panel,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.0),
                      side: const BorderSide(
                          color: Color(0xFFDADCE0), width: 0.5),
                    ),
                    child: InkWell(
                      onTap: () => setState(() {
                        _recvSec = name;
                        _recvCat = null;
                      }),
                      child: Padding(
                        padding:
                            const EdgeInsets.fromLTRB(16.0, 14.0, 8.0, 16.0),
                        child: Row(children: [
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // ชื่อแฟ้ม + รับแล้ว x (sub) | เหรียญหมวดซ้อนกันขวาบน
                                  Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(name,
                                                    style: _t(16.0,
                                                        color: _inkTitle,
                                                        weight:
                                                            FontWeight.w700)),
                                                const SizedBox(height: 2.0),
                                                Text(
                                                    n == list.length
                                                        ? 'รับครบ ${list.length} รายการ'
                                                        : 'รับแล้ว $n จาก ${list.length}',
                                                    style: _t(12.5,
                                                        color: _ink3,
                                                        weight:
                                                            FontWeight.w500)),
                                              ]),
                                        ),
                                        const SizedBox(width: 8.0),
                                        // หมวดละเหรียญก่อน (เห็นครบทุกหมวด) แล้วค่อยรายการที่เหลือ
                                        if ([
                                          for (final c in _orderCats)
                                            if (list.any((t) => oc(t) == c))
                                              art(c),
                                          for (final c in _orderCats)
                                            for (final _ in list
                                                .where((t) => oc(t) == c)
                                                .skip(1))
                                              art(c),
                                        ]
                                            case final cs)
                                          // เหรียญตามจำนวนรายการ (รูปตามหมวดของรายการ) สูงสุด 3 (หมวดเดียวกันเรียงติดกัน) · เกิน = เหรียญ +N ท้ายแถว
                                          SizedBox(
                                            width: 40.0 +
                                                21.0 *
                                                    ((cs.length > 3
                                                            ? 4
                                                            : cs.length) -
                                                        1),
                                            height: 40.0,
                                            child: Stack(children: [
                                              for (final (j, c)
                                                  in cs.take(3).indexed)
                                                Positioned(
                                                  left: 21.0 * j,
                                                  child: _recvAvatar(
                                                      i: j,
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(3.0),
                                                        child: Image.asset(c),
                                                      )),
                                                ),
                                              if (cs.length > 3)
                                                Positioned(
                                                  left: 21.0 * 3,
                                                  child: _recvAvatar(
                                                      i: 3,
                                                      Center(
                                                          child: Text(
                                                              '+${cs.length - 3}',
                                                              style: _num(13.0,
                                                                  color: _ink2,
                                                                  weight: FontWeight
                                                                      .w700)))),
                                                ),
                                            ]),
                                          ),
                                      ]),
                                ]),
                          ),
                          const SizedBox(width: 8.0),
                          const Icon(Icons.chevron_right_rounded,
                              size: 22.0, color: _ink3),
                        ]),
                      ),
                    ),
                  ),
                ),
        ]),
      );
      // มือถือ: ไม่มีหัวการ์ด (hero บอกชื่อขั้น + คำอธิบาย + ภาพเดียวกันแล้ว · ผู้ใช้ 2026-12-16
      // "flow รับคำสั่งของพยบยังไม่ mobile") · แถวแฟ้มเป็นการ์ดขาวบนพื้นหน้า
      if (_ptPhone) return body;
      return _dxCard(
        'รับคำสั่งแพทย์',
        every.isEmpty ? 'ยังไม่มีคำสั่งแพทย์' : 'เลือกแฟ้มที่จะรับคำสั่ง',
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 4.0, 0.0, 0.0),
          child: _dxArtFade(Image.asset('assets/images/er_hero_nurse_act.png',
              fit: BoxFit.contain, alignment: Alignment.bottomRight)),
        ),
        body,
      );
    }

    // ในแฟ้ม: ไม่มีหัวการ์ด hero (breadcrumb บอกแฟ้มอยู่แล้ว) · การ์ดหมวดเรียงลงมาเลย
    Widget hub() {
      return
          // หมวด = nested card ขาวขอบ 0.5: หัวกลุ่มห่างขอบ 16 > การ์ดรายการด้านในห่างขอบ 8 (หลัก nested card)
          // ภาพ 3D โผล่เหนือขอบบนมุมขวา · รายการละการ์ดขาว · รับแล้ว = ติ๊กเขียว ตัวจาง · แตะรายการ = หน้ากรอก
          Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, c) in cats.indexed)
            if (groups[c]! case final list)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 8.0 : 12.0),
                child: _Rise(
                  index: i,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Container(
                      width: double.infinity,
                      // ล่าง 2 + ระยะใต้การ์ดรายการ 6 = 8 เท่าขอบข้าง
                      padding: const EdgeInsets.fromLTRB(8.0, 10.0, 8.0, 2.0),
                      decoration: BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(
                            color: const Color(0xFFDADCE0), width: 0.5),
                      ),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              // หัวกลุ่มเว้นขวาให้ภาพ 3D มุมขวาบน
                              padding: const EdgeInsets.fromLTRB(
                                  8.0, 4.0, 48.0, 0.0),
                              child: Text(
                                  c.startsWith('ยา')
                                      ? 'การให้ยา'
                                      : c.split(' /').first,
                                  style: _t(16.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w700)),
                            ),
                            const SizedBox(height: 10.0),
                            for (final t in list)
                              // รายการละใบ: การ์ดขาวขอบ 0.5 (nested card) · แตะ = เข้าหน้ากรอกของรายการนั้นเลย
                              _Press(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => openRec(t),
                                  child: Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(bottom: 6.0),
                                    constraints:
                                        const BoxConstraints(minHeight: 60.0),
                                    padding: const EdgeInsets.fromLTRB(
                                        10.0, 10.0, 6.0, 10.0),
                                    decoration: BoxDecoration(
                                      color: _panel,
                                      borderRadius: BorderRadius.circular(12.0),
                                      border: Border.all(
                                          color: const Color(0xFFDADCE0),
                                          width: 0.5),
                                    ),
                                    // เหรียญสถานะ (ชุดเดียวกับหน้าคำสั่งแพทย์): รับแล้ว = ติ๊กเขียว · รอรับ = นาฬิกาเทา
                                    // ชื่อรายการ · chevron = แตะเข้าหน้ากรอก
                                    child: Row(children: [
                                      SizedBox.square(
                                        dimension: 30.0,
                                        child: FittedBox(
                                            // ทำแล้ว = เขียว ✓ · รับแล้วรอทำ = ฟ้านาฬิกา · ยังไม่รับ = เทา
                                            child: doneT(t)
                                                ? const _SoStatusCoin.done()
                                                : got(t)
                                                    ? const _SoStatusCoin.next()
                                                    : const _SoStatusCoin
                                                        .wait()),
                                      ),
                                      const SizedBox(width: 12.0),
                                      Expanded(
                                        child: Text(t.title,
                                            style: _t(14.0,
                                                color:
                                                    got(t) ? _ink3 : _inkTitle,
                                                weight: FontWeight.w700)),
                                      ),
                                      const SizedBox(width: 4.0),
                                      const Icon(Icons.chevron_right_rounded,
                                          size: 22.0, color: _ink3),
                                    ]),
                                  ),
                                ),
                              ),
                          ]),
                    ),
                    Positioned(
                      right: 6.0,
                      top: -8.0,
                      child: SizedBox(
                        width: 40.0,
                        height: 48.0,
                        child: FittedBox(
                            child: Image.asset(art(c),
                                width: 28.0,
                                height: 28.0,
                                filterQuality: FilterQuality.medium)),
                      ),
                    ),
                  ]),
                ),
              ),
        ]),
      );
    }

    void save() => _wfSaveBurst('รับคำสั่งแพทย์',
        atFull: () => setState(() => _speechDone.add(_speechStep)),
        onClose: () {
          setState(() {
            _recvCat = null;
            _recvSec = null;
            _uiIdx = 0;
            _detailTab = _nurseTab;
            _actKind = null;
          });
          _closeSpeech();
        });

    // หมวดถัดไปที่ยังรับไม่ครบ (ต่อจากหมวดที่เปิดอยู่) · ไม่มี = กลับหน้ารวม
    final nextCat = open == null
        ? null
        : [
            ...cats.skip(cats.indexOf(open) + 1),
            ...cats.take(cats.indexOf(open)),
          ].where((c) => !groups[c]!.every(got)).firstOrNull;

    // คำสั่งที่ยังไม่รับในหน้าที่เปิด (หน้าเลือกแฟ้ม = ทุกแฟ้ม · ในแฟ้ม = แฟ้มนั้น)
    final left = [
      for (final t in sec == null ? every : all)
        if (!got(t)) t
    ];

    return _hxScrollHide(_wfFadePage(
      ListView(
        key: ValueKey('recv-cat-${sec?.$1}-$open'),
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 96.0),
        children: [
          // breadcrumb (แบบหน้าย่อยอื่น): ชั้นก่อนหน้า = ปุ่มเส้นขอบเล็ก แตะ = กลับ · / · ชั้นปัจจุบัน
          // มือถือ: ไม่มี (แถบบนของหน้าย่อยซ้อนบอกชื่อแฟ้ม/หมวด + ปุ่มกลับแล้ว)
          if (sec != null && !_ptPhone)
            Padding(
              padding: const EdgeInsets.fromLTRB(4.0, 0.0, 0.0, 10.0),
              child: Row(children: [
                _CrumbPrev('รับคำสั่งแพทย์',
                    onTap: () => setState(() {
                          _recvSec = null;
                          _recvCat = null;
                        })),
                const _CrumbSep(),
                if (open != null) ...[
                  _CrumbPrev(sec.$1,
                      onTap: () => setState(() => _recvCat = null)),
                  const _CrumbSep(),
                ],
                Flexible(
                  child: Text(
                      open == null
                          ? sec.$1
                          : open.startsWith('ยา')
                              ? 'การให้ยา'
                              : open.split(' /').first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          _t(14.0, color: _inkTitle, weight: FontWeight.w600)),
                ),
              ]),
            ),
          open != null
              ? catCard(open)
              : sec == null
                  ? secHub()
                  : hub()
        ],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
        child: Row(children: [
          _wfFootBack(() => setState(() {
                if (open != null) {
                  _recvCat = null;
                } else if (sec != null) {
                  _recvSec = null;
                } else {
                  _uiIdx = 0;
                }
              })),
          Expanded(
            // ยังมีคำสั่งที่ยังไม่รับในหน้านี้ (ทุกแฟ้ม / แฟ้มที่เปิด) = ปุ่มหลักรับทั้งหมดก่อน
            child: open == null && left.isNotEmpty
                ? _navBtn(
                    'รับคำสั่งทั้งหมด (${left.length})', Icons.check_rounded,
                    () {
                    HapticFeedback.mediumImpact();
                    setState(() {
                      for (final t in left) {
                        ack(t);
                      }
                    });
                    _taskNotice(
                        'รับคำสั่งแล้ว ${left.length} รายการ โดย $_taskDoer ${_taskClock(DateTime.now())}');
                  })
                : open == null && sec == null
                    ? KeyedSubtree(
                        key: _wfSaveBtnKey,
                        child: _navBtn('บันทึก', Icons.check_rounded, save))
                    : open == null
                        ? _navBtn(
                            'กลับไปเลือกแฟ้ม',
                            Icons.chevron_right_rounded,
                            () => setState(() => _recvSec = null),
                            trailing: true)
                        : _navBtn(
                            nextCat == null
                                ? 'กลับไปหน้ารวม'
                                : 'ถัดไป ${nextCat.split(' /').first}',
                            Icons.chevron_right_rounded,
                            () => setState(() => _recvCat = nextCat),
                            trailing: true),
          ),
        ]),
      ),
    ));
  }

  Widget _wfIntroGate(Widget Function() body) {
    if (_uiIdx > 0) return body();
    return _wfFadePage(
      ListView(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 96.0),
        children: [_stepIntro()],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
        child: Row(children: [
          _wfFootBack(null),
          Expanded(
            child: _navBtn('เริ่มกรอก', Icons.chevron_right_rounded, () {
              // Observe: เริ่มที่หน้าแรกของเมนูย่อยที่เลือก (ไม่ค้างหน้าสรุปของรอบก่อน)
              if (_steps[_speechStep].$2 == 'สังเกตอาการ') {
                _obsRailGo.value = _obsRailSub.value + 10;
              }
              setState(() => _uiIdx = 1);
            }, trailing: true),
          ),
        ]),
      ),
    );
  }

  Widget _clyGuideBody() {
    // หน้าย่อยพิมพ์ข้อความ (_ftOpen จากช่องในแผงนี้) ใช้ได้เฉพาะโครงหลักด้านล่าง
    _wfTextRebuild = null;
    // รับคำสั่งแพทย์: รายการคำสั่งจริงของเคส แยกหน้าตามหมวด → สรุป → บันทึก
    if (ErSession.instance.role == ErRole.nurse &&
        _steps[_speechStep].$2 == 'รับคำสั่งแพทย์') {
      return _wfIntroGate(_wfOrderRecvBody);
    }
    if (ErSession.instance.role == ErRole.nurse &&
        _steps[_speechStep].$2 == 'สัญญาณชีพ') {
      return _wfIntroGate(_wfVsBody);
    }
    // ซักประวัติ: หน้าเดียวรวมอาการสำคัญ สัญญาณชีพ และข้อมูลตามแบบ HOSxP
    if (ErSession.instance.role == ErRole.nurse &&
        _steps[_speechStep].$2 == 'ซักประวัติ') {
      return _wfIntroGate(
          () => _uiIdx >= 2 ? _hxReviewPage() : _wfVsBody(full: true));
    }
    if (ErSession.instance.role == ErRole.nurse &&
        _steps[_speechStep].$2 == 'คัดกรอง') {
      return _wfIntroGate(_wfTriageBody);
    }
    // ความรุนแรง AIS: ทุกส่วนของร่างกายในหน้าเดียว (r12 2026-10-20)
    if (ErSession.instance.role == ErRole.nurse &&
        _steps[_speechStep].$2 == 'ความรุนแรง AIS') {
      return _wfIntroGate(_wfAisBody);
    }
    // Observe: ฟอร์มบันทึกสังเกตอาการ (ย้ายจากแท็บ Observe ซ้าย ซึ่งเหลือแสดงอย่างเดียว)
    if (ErSession.instance.role == ErRole.nurse &&
        _steps[_speechStep].$2 == 'สังเกตอาการ') {
      return _wfIntroGate(_wfObsBody);
    }
    final seq = _uiSeq;
    final n = seq.length;
    final at = n == 0 ? 0 : _uiIdx.clamp(0, n - 1);
    final cur = n == 0 ? null : seq[at];
    // หน้าย่อยฟอร์มนัด (ขั้นจำหน่าย): breadcrumb + footer ยกเลิก | บันทึก แบบหน้าย่อยวินิจฉัย
    // ฟอร์มในหน้านัดหมาย (ยังไม่มีนัด) ไม่ใช่หน้าย่อย: ไม่มี breadcrumb · ย้อนกลับ = หน้าแนะนำ
    final apptNested =
        cur?.data['appt'] == true && _apptEditing && !_apptInline;
    // หน้าแนะนำของเมนูย่อย (นัดหมาย) = หน้าแรกของเมนูย่อย: ย้อนไม่ได้ ไม่มีปุ่มไปหน้าสรุป ปุ่มหลักกว้างเต็ม
    final subIntro = cur?.data['appt_intro'] == true;
    // กำลังพิมพ์ในช่องอยู่: รอพิมพ์เสร็จ (ออกจากช่อง) ค่อยพาไปหน้าตรวจสอบ
    // วินิจฉัย/หัตถการ: ลงได้หลายรายการ ไม่เด้งไปหน้าสรุปเองหลังลงรายการแรก (กด "ถัดไป" เอง)
    // ไม่พาไปหน้าสรุปเองเมื่อกรอกครบ (ผู้ใช้ 2026-11-03): กด "ถัดไป" เองเสมอ
    final total = _pageCount(seq);
    final page = _pageAt(seq);
    // HPI: ไมค์อยู่ footer แบบหน้าวินิจฉัย (การ์ดไม่มีไมค์แล้ว)
    _wfTextRebuild = () {
      if (mounted) setState(() {});
    };
    // ลบคำวินิจฉัย = รหัส ICD-10 ที่ผูกหายไปด้วย (บอกในยืนยันครั้งเดียว ไม่ถามซ้ำ)
    _wfConfirmDelete = (title) => _wfTextConfirmDelete(title,
        sub: title == 'Diagnosis Text'
            ? 'รหัส ICD-10 ที่ผูกกับคำวินิจฉัยนี้จะถูกลบด้วย'
            : null);
    _wfConfirmReplaceAi = _wfConfirmReplace;
    // เปลี่ยนขั้น/หน้า ระหว่างพิมพ์ = หน้าย่อยถูกบันทึกผ่าน _ftCommit แล้ว (กันค้างไว้อีกชั้น)
    // หน้าพิมพ์เปิดเป็น bottom sheet (มือถือ) = แผงไม่วาดหน้าย่อยซ้ำ
    var wfText = _wfTextSheet ? null : _wfText;
    if (wfText == null) {
      _wfTextStep = null;
    } else {
      _wfTextStep ??= _speechStep;
      if (_wfTextStep != _speechStep) {
        // ไปขั้นอื่นจากรางขวา = บันทึกที่พิมพ์ค้างแล้วปิด (ไม่ค้างทับขั้นใหม่)
        WidgetsBinding.instance.addPostFrameCallback((_) => _wfTextCommit());
        wfText = null;
      }
    }
    return Stack(children: [
      Container(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // หัว: ชื่อขั้น (ปุ่มหุบอยู่ล่างสุดของรายการขั้นแล้ว)
            // หน้าคำแนะนำมีชื่อขั้นพร้อมไอคอนอยู่แล้ว หัวแผงไม่ต้องซ้ำ → ไม่มีแถวหัว
            // หน้าย่อยที่มี stepper: ไม่แสดงชื่อขั้นซ้ำ (stepper + ไฮไลต์ในรางขวาบอกอยู่แล้ว)
            if (page > 0 && total <= 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 0.0),
                child: Text(_steps[_speechStep].$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(20.0, color: _inkTitle, weight: FontWeight.w700)),
              ),
            // หน้าคำแนะนำ (หน้าแรก) ยังไม่ต้องมี stepper · เริ่มแสดงเมื่อเข้าหน้ากรอก
            // หน้าย่อย (nested): แทน stepper ด้วย breadcrumb เส้นทาง (แตะส่วนแรก = กลับ)
            // มือถือ: หน้าย่อยไม่มี breadcrumb (ชื่อหน้าย่อยอยู่แถบบนแทน hero)
            // มือถือ: ไม่มี stepper/breadcrumb บนเนื้อหา (ชื่อหน้าอยู่ใน hero · จุดบอกหน้าอยู่เหนือปุ่มล่าง)
            if (total > 1 && page > 0 && !_ptPhone)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: wfText != null ||
                        _dxNested ||
                        apptNested ||
                        _hpiNested ||
                        _procNested ||
                        _peDrawNested ||
                        _peNoteNested ||
                        _peSysNested ||
                        _dispPickNested ||
                        _soPickNested
                    ? KeyedSubtree(
                        key: const ValueKey('crumb'),
                        child: wfText != null
                            ? _wfTextCrumb(wfText)
                            : _dispPickNested
                                ? _dispPickCrumb()
                                : _soPickNested
                                    ? _soPickCrumb()
                                    : _peDrawNested
                                        ? _peDrawCrumb()
                                        : _peSysNested
                                            ? _peSysCrumb()
                                            : _peNoteNested
                                                ? _peNoteCrumb()
                                                : _dxNested
                                                    ? _dxCrumb()
                                                    : _hpiNested
                                                        ? _hpiCrumb()
                                                        : _procNested
                                                            ? _procCrumb()
                                                            : _apptCrumb())
                    : KeyedSubtree(
                        key: const ValueKey('stepper'),
                        child: _pageStepper(seq, page)),
              ),
            // ไม่แสดงข้อความผู้ช่วยและชิปตัวเลือกคำตอบเหนือหัวข้อหน้า (ผู้ใช้สั่งเอาออก)
            // เนื้อหาของขั้น (ช่องที่ต้องกรอก / การ์ด) ใช้พื้นที่ที่เหลือทั้งหมด
            // มี key: แถวด้านบนโผล่/หาย (สถานะผู้ช่วย · ชิป · stepper) แล้วเนื้อหาไม่ถูกสร้างใหม่
            // (ถ้าสร้างใหม่ รายการที่เลื่อนไว้จะเด้งกลับบนสุด)
            Expanded(
              key: const ValueKey('wf-content'),
              child: _hxScrollHide(Stack(children: [
                // แบบซักประวัติพยาบาล: เนื้อหาเลื่อนลอดใต้ปุ่ม จางบาง ๆ ช่วงปุ่ม (ไม่มีพื้นขาวรอง)
                Positioned.fill(
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (r) {
                      final h = r.height;
                      double at(double px) => (1.0 - px / h).clamp(0.0, 1.0);
                      return LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white,
                          Colors.white,
                          Colors.white.withValues(alpha: 0.6),
                          Colors.white.withValues(alpha: 0.3),
                        ],
                        stops: [0.0, at(110.0), at(70.0), 1.0],
                      ).createShader(r);
                    },
                    child: Padding(
                      // หน้าแนะนำ (ไม่มีแถวหัว): ขอบบนเท่าขอบข้าง 16
                      // ฟอร์มสูงเต็มที่เหลือ: เว้นที่ให้ footer · การ์ดอื่นเลื่อนลอดใต้ footer ได้
                      padding: EdgeInsets.fromLTRB(
                          // การ์ดเลื่อนได้: ขอบข้างอยู่ในรายการ แถวเลื่อนแนวนอนล้นถึงขอบแผงได้
                          cur?.type == ErUiType.form ? 16.0 : 0.0,
                          // มี stepper = ชิดใต้ stepper (6) · ขั้นหน้าเดียว (ไม่มี stepper) = เท่าขอบข้าง 16
                          // มือถือไม่มี stepper บนเนื้อหา = ขอบบน 16 เท่ากันทุกหน้า (hero ↔ หัวข้อแรก)
                          // (ผู้ใช้ 2026-12-14 "gap y อีกแล้ว ไม่จำสักที")
                          cur?.type == ErUiType.form
                              ? (page > 0 && _wfHasStepper(seq) && !_ptPhone
                                  ? 6.0
                                  : 16.0)
                              : 0.0,
                          cur?.type == ErUiType.form ? 16.0 : 0.0,
                          // หน้ารายการเลื่อนได้ (วินิจฉัย / ตรวจร่างกาย / หัตถการ): ลอดใต้ปุ่มได้ เว้นท้ายในรายการเอง
                          cur?.type == ErUiType.form &&
                                  !_isDxStep(_speechStep) &&
                                  !_isPeStep(_speechStep) &&
                                  _steps[_speechStep].$2 != 'หัตถการ' &&
                                  // ออกจาก ER: หน้าการ์ดเลื่อนลอดใต้ปุ่ม (เว้นท้ายในรายการเอง)
                                  !_forms[_speechStep]
                                      .any((f) => f.$1 == _dispLabel)
                              ? _wfFootH
                              : 0.0),
                      child: cur == null
                          ? Center(
                              child: Text('แตะไมค์แล้วพูดได้เลย',
                                  style: _t(12.0, color: _ink3)))
                          : GestureDetector(
                              // ไม่ปัดซ้าย/ขวาเปลี่ยนหน้า (ผู้ใช้ 2026-11-02): ไปต่อ/ย้อนด้วยปุ่มใน footer เท่านั้น
                              onHorizontalDragEnd: null,
                              // เปลี่ยนหน้า: เลื่อนซ้าย/ขวาตามทิศ + จาง (ทุกหน้า ทั้งการ์ดและช่องฟอร์ม)
                              // ตัดขอบเลยขวาออกไป 16 (ถึงขอบแผง) ให้แถวชิปที่เลื่อนแนวนอนล้นถึงขอบแผงได้
                              child: ClipRect(
                                clipper: const _ClipPastRight(16.0),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 320),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  layoutBuilder: (a, b) => Stack(
                                      alignment: Alignment.topLeft,
                                      children: [...b, if (a != null) a]),
                                  transitionBuilder: (child, anim) {
                                    // เปลี่ยนรายการในหน้ากรอก (ก่อนหน้า/ถัดไป) ก็เลื่อนตามทิศเหมือนเปลี่ยนหน้า
                                    final incoming = child.key ==
                                        ValueKey(
                                            'pg_${_speechStep}_${page}_${_soEdit ?? ''}');
                                    final dir = _formFwd ? 1.0 : -1.0;
                                    // หน้าใหม่: เริ่มเลื่อนหลังเฟรมแรกที่สร้างเสร็จ (เฟรมแรกหนัก
                                    // ถ้าเริ่มพร้อมกันจะกินช่วงต้นของ motion จนดูแข็ง)
                                    if (incoming) {
                                      return _LateSlideIn(
                                          dx: 0.22 * dir, child: child);
                                    }
                                    return FadeTransition(
                                      opacity: anim,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: Offset(
                                              (incoming ? 0.22 : -0.22) * dir,
                                              0.0),
                                          end: Offset.zero,
                                        ).animate(anim),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: KeyedSubtree(
                                    key: ValueKey(
                                        'pg_${_speechStep}_${page}_${_soEdit ?? ''}'),
                                    // แผง workflow กาง: ฟอร์มขยายเต็มความสูงที่เหลือ
                                    child:
                                        LayoutBuilder(builder: (context, box) {
                                      // หน้ารายการที่เลื่อนลอดใต้ footer (ตรวจร่างกาย/วินิจฉัย/หัตถการ) = เต็มถึงขอบล่างแผง
                                      // (กฎ footer ไม่มีช่องว่างล่าง) · ฟอร์มอื่นคงเว้น 12 ตามเดิม (กันล้น)
                                      // เฉพาะตรวจร่างกาย (หน้ารายการเลื่อนได้ทั้งหน้า) · วินิจฉัย/หัตถการมีระยะในตัวแล้ว เต็มสูงจะล้น
                                      // + ออกจาก ER (หน้าละการ์ด เลื่อนลอดใต้ footer แบบหน้าตรวจร่างกาย)
                                      final under = _isPeStep(_speechStep) ||
                                          (_speechStep < _forms.length &&
                                              _forms[_speechStep].any(
                                                  (f) => f.$1 == _dispLabel));
                                      _flipFill = cur.type == ErUiType.form
                                          ? box.maxHeight - (under ? 0.0 : 12.0)
                                          : null;
                                      final Widget w = cur.type == ErUiType.form
                                          ? Align(
                                              alignment: Alignment.topLeft,
                                              child: _uiBlock(cur),
                                            )
                                          // การ์ดอื่นยาวได้ เลื่อนภายในแผง ไม่ล้นขอบ
                                          // จำตำแหน่งเลื่อนไว้ ติ๊กรายการแล้วไม่เด้งกลับบนสุด
                                          // เข้า/ออกหน้าย่อย (หน้ากรอกรายการ) = เลื่อนเริ่มบนสุดใหม่
                                          // (ไม่จำตำแหน่งข้ามหน้า) · ติ๊กในหน้าเดิมยังไม่เด้ง (key คงที่)
                                          : SingleChildScrollView(
                                              key: ValueKey(
                                                  'wfpg_${_speechStep}_${page}_${_soEdit ?? ''}'),
                                              // ลากได้แม้เนื้อหาสั้น: ลากลงหุบ stepper · ลากขึ้นกางกลับ (_hxScrollHide)
                                              physics:
                                                  const AlwaysScrollableScrollPhysics(),
                                              // เว้นท้ายให้เลื่อนรายการสุดท้ายพ้น footer
                                              // ขอบบนอยู่ในรายการ: เลื่อนขึ้นแล้วเนื้อหาไปจางใต้ stepper ไม่ถูกตัด
                                              padding: EdgeInsets.fromLTRB(
                                                  16.0,
                                                  page > 0 ? 10.0 : 14.0,
                                                  16.0,
                                                  _wfFootH + 8.0),
                                              child: Align(
                                                alignment: Alignment.topLeft,
                                                child: _uiBlock(cur),
                                              ),
                                            );
                                      _flipFill = null;
                                      return w;
                                    }),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
                // บน: ไม่มีแถบจาง (ผู้ใช้ไม่เอาขอบฟุ้ง) เนื้อหาตัดตรงใต้ stepper
                // ล่าง: ปุ่มใหญ่ ย้อนกลับ · ไมค์ · ถัดไป ลอยทับเนื้อหา
                // พื้นกระจกแบบไม่เบลอ (blur กิน raster): ไล่ขาวโปร่ง → ทึบ + เส้นแสงขอบบน
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: 0.0,
                  // ปุ่มลอยไม่มีพื้นรอง (แบบซักประวัติพยาบาล) · ความจางมาจาก ShaderMask ของเนื้อหา
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 10.0),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Row(children: [
                        // หน้าย่อย: footer เป็น ย้อนกลับ | ไมค์ของช่อง | บันทึก
                        Flexible(
                          // ย้อนกลับ = ปุ่มไอคอนกลม ทั้งหน้าหลักและหน้าย่อย (ปุ่มหลักกว้างเต็มที่เหลือ)
                          fit: FlexFit.loose,
                          flex: 0,
                          child: _wfFootSide(
                              left: true,
                              mainOn: !_wfNextBlocked(_uiSeq),
                              // มือถือ: ไม่ซ้ำกับปุ่มบนแถบหัว (ผู้ใช้ 2026-12-15 "footer button มันซ้ำซ้อน
                              // เพราะก็ออกจาก header ได้อยู่ดี") · หน้าย่อยซ้อน = แถบหัวมีปุ่มกลับแล้ว
                              // หน้ากรอกแรก = ← ใน footer แค่กลับหน้าแนะนำ · หน้าที่ 2 ขึ้นไปยังมี ← ไปหน้าก่อน
                              show: _ptPhone
                                  ? page > 1 &&
                                      !subIntro &&
                                      _wfNestedNav() == null
                                  : (page > 0 && !subIntro) ||
                                      _dxNested ||
                                      apptNested ||
                                      _hpiNested ||
                                      _procNested ||
                                      _peDrawNested ||
                                      _peNoteNested ||
                                      _peSysNested ||
                                      _dispPickNested ||
                                      _soPickNested,
                              child: (_dxNested ||
                                      apptNested ||
                                      _hpiNested ||
                                      _procNested ||
                                      _peDrawNested ||
                                      _peNoteNested ||
                                      _peSysNested ||
                                      _dispPickNested ||
                                      _soPickNested)
                                  ? _wfIconBtn(
                                      Icons.arrow_back_rounded,
                                      _soEditPrev ? 'ก่อนหน้า' : 'ย้อนกลับ',
                                      () => _dispPickNested
                                          ? _dispPickClose()
                                          : _soPickNested
                                              ? (_soEditPrev
                                                  ? _soEditStep(-1)
                                                  : _soPickClose())
                                              : _procNested
                                                  ? _procCancelEdit()
                                                  : _peSysNested
                                                      ? _peSysClose()
                                                      : _peNoteNested
                                                          ? _peNoteCancel()
                                                          : _peDrawNested
                                                              ? _peDrawClose()
                                                              : setState(() =>
                                                                  _dxNested
                                                                      ? (() {
                                                                          _dxEdit =
                                                                              null;
                                                                          _reDiagOpen =
                                                                              false;
                                                                          _noteEdit =
                                                                              false;
                                                                        })()
                                                                      : _hpiNested
                                                                          ? _hpiEdit =
                                                                              false
                                                                          : _apptClose()),
                                    )
                                  // หน้าหลักของขั้น: ย้อนกลับเป็นปุ่มไอคอนกลม (ปุ่มหลักได้ที่กว้างขึ้น)
                                  // หน้าแรก (ย้อนไม่ได้) = ไม่มีปุ่ม ปุ่มหลักกว้างเต็ม
                                  : page > 0
                                      ? Align(
                                          alignment: Alignment.centerLeft,
                                          child: _wfIconBtn(
                                              Icons.arrow_back_rounded,
                                              'ย้อนกลับ',
                                              () => _pageGo(
                                                  seq, _prevPage(seq, page))),
                                        )
                                      : const SizedBox.shrink()),
                        ),
                        // ไมค์ย้ายไปอยู่ในแผ่นพิมพ์ข้อความอิสระ (_ftOpen) ไม่มีใน footer แล้ว
                        // ช่องว่างอยู่ใน _wfFootSide (โผล่/หดพร้อมปุ่ม)
                        Expanded(
                            child: _soEdit != null && _soPickNested
                                ? _soEditNext
                                    ? _navBtn(
                                        _soDone.contains(_soEdit)
                                            ? 'ถัดไป'
                                            : 'ยืนยันและถัดไป',
                                        Icons.check_rounded,
                                        () => _soEditStep(1))
                                    : _navBtn(
                                        _soDone.contains(_soEdit)
                                            ? 'เสร็จ'
                                            : 'ยืนยันคำสั่งนี้',
                                        Icons.check_rounded,
                                        _soDone.contains(_soEdit)
                                            ? _soPickClose
                                            : _soEditSave)
                                : _procNested
                                    ? _navBtn(
                                        _procEdit! < 0
                                            ? 'เพิ่มรายการ'
                                            : 'บันทึก',
                                        Icons.check_rounded,
                                        _procSaveEdit)
                                    : _peDrawNested
                                        ? _navBtn(
                                            'บันทึกภาพ',
                                            Icons.check_rounded,
                                            _peDraft == null
                                                ? null
                                                : _peDrawSave)
                                        : _peSysNested
                                            ? _navBtn(
                                                'เสร็จ',
                                                Icons.check_rounded,
                                                _peSysClose)
                                            : _dispPickNested
                                                ? _navBtn(
                                                    'เสร็จ',
                                                    Icons.check_rounded,
                                                    _dispPickClose)
                                                : _peNoteNested
                                                    ? _navBtn(
                                                        'บันทึก',
                                                        Icons.check_rounded,
                                                        _peNoteSave)
                                                    : apptNested
                                                        // ครบ = ปุ่มบันทึกเป็นจุดเริ่มพื้นเขียวของหน้าบันทึกสำเร็จ
                                                        ? KeyedSubtree(
                                                            key: (_apptDraft
                                                                        ?.missing
                                                                        .isEmpty ??
                                                                    false)
                                                                ? _wfSaveBtnKey
                                                                : null,
                                                            child: _navBtn(
                                                                // ยังขาด = ไปช่องที่ขาด (แสงแดงกวาดแถว + เปิดเลือกช่องแรกที่ขาด)
                                                                switch (_apptDraft
                                                                        ?.missing
                                                                        .length ??
                                                                    0) {
                                                                  0 => 'บันทึก',
                                                                  final n =>
                                                                    'ไปช่องที่ขาด ($n)',
                                                                },
                                                                Icons
                                                                    .check_rounded,
                                                                _apptSave))
                                                        : _hpiNested
                                                            ? _navBtn(
                                                                'บันทึก',
                                                                Icons
                                                                    .check_rounded,
                                                                _hpiEditSave)
                                                            : _dxNested &&
                                                                    _noteEdit
                                                                ? _navBtn(
                                                                    'บันทึก',
                                                                    Icons
                                                                        .check_rounded,
                                                                    _noteEditSave)
                                                                : _dxNested
                                                                    ? _reDiagOpen
                                                                        ? _navBtn(
                                                                            _reDiagPicked.isEmpty ? 'เพิ่ม' : 'เพิ่ม ${_reDiagPicked.length} รายการ', Icons.check_rounded, _reDiagPicked.isEmpty ? null : _reDiagSave)
                                                                        : _navBtn((_dxEdit ?? -1) < 0 ? 'เพิ่มรายการ' : 'บันทึก', Icons.check_rounded, _dxEditSave)
                                                                    : _nextBtn(seq, page, total)),
                      ]),
                    ]),
                  ),
                ),
                // หน้าย่อยพิมพ์ข้อความ: ทับเนื้อหาและ footer ของขั้น (มี footer ของตัวเอง)
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    // เนื้อหาเลื่อนเข้า/ออก แต่ footer อยู่กับที่ (หักล้างการเลื่อนใน _ftFooter)
                    // = footer หน้าพิมพ์กับ footer ของขั้นซ้อนตรงกัน จางสลับแบบ morph
                    transitionBuilder: (c, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(
                                begin: const Offset(_ftSlideDx, 0.0),
                                end: Offset.zero)
                            .animate(a),
                        child: _FtEnter(anim: a, child: c),
                      ),
                    ),
                    child: wfText == null
                        ? const SizedBox.shrink(key: ValueKey('no-wft'))
                        // มือถือ: พื้นหน้า EFF4F8 ช่องกรอกขาว (ผู้ใช้ 2026-12-15 "EFF4F8 as bg FFFFFF as surface")
                        : ColoredBox(
                            key: ObjectKey(wfText),
                            color: _ptPhone ? _phBg : _panel,
                            child: _FtPage(req: wfText),
                          ),
                  ),
                ),
              ])),
            ),
          ],
        ),
      ),
    ]);
  }
}

/// หน้าในขั้นรับคำสั่งแพทย์ (หมวด … สรุป)

/// ขั้นรับคำสั่งแพทย์: หมวดที่เปิดอยู่ · null = หน้ารวมเลือกหมวด
String? _recvCat;

/// ขั้นรับคำสั่งแพทย์: แฟ้มที่เลือก (One Day / Continuation) · null = หน้าเลือกแฟ้ม
String? _recvSec;

/// ขั้นรับคำสั่งแพทย์: หน้าย่อยกรอกค่าของรายการที่แตะ (ชื่อคำสั่ง) · null = หน้ารายการ
String? _recvOpen;

/// หน้ากรอกรับคำสั่ง: กดบันทึกแล้วฟอร์มไม่ผ่าน = แสดงข้อความเตือนใต้ช่อง
bool _recvShowErr = false;

/// ปุ่มกลม … ใน footer (ตำแหน่งตั้ง speed dial ช่วยกรอก)
final GlobalKey _wfFillKey = GlobalKey();

/// หน้ากรอกรับคำสั่ง: เวลาที่ทำที่เลือกเอง · null = ตอนนี้ (เวลาตอนกดบันทึก)
DateTime? _recvAt;

/// รับคำสั่งจากที่อื่น (การ์ดฝั่งซ้าย): ชื่อคำสั่งที่รอเปิดหน้ากรอกในขั้นรับคำสั่งแพทย์ · null = ไม่มี
String? _recvPending;

/// ปุ่มกดค้างบันทึกผลของหน้าบันทึกรายการรับคำสั่ง = จุดเริ่มแอนิเมชันบันทึกสำเร็จ
final GlobalKey _recvHoldKey = GlobalKey();

/// ค่า V/S ของซักประวัติที่พักไว้ตอนเปิดหน้าบันทึกผลคำสั่ง V/S (ช่องค่าใช้ร่วมกัน) · null = ไม่ได้พัก
Map<String, String>? _recvVsSnap;
DateTime? _recvVsAt;
final Map<String, String> _recvForm = {};

/// ขั้นที่เปิดหน้าย่อยพิมพ์ข้อความไว้
int? _wfTextStep;

/// แผง workflow แสดงหน้าแนะนำ "วาดภาพ" อยู่ (ใช้ช่อง _accPane ร่วมกับอุบัติเหตุ)
bool _drawPaneOn = false;

/// แผง workflow แสดงใบรับรองแพทย์อยู่ (ใช้ช่อง _accPane ร่วมกับอุบัติเหตุ)
bool _mcPaneOn = false;

/// แผง workflow แสดงข้อมูลตำแหน่งอาการที่แตะบนหุ่นอยู่ (ใช้ช่อง _accPane ร่วมกับอุบัติเหตุ)
bool _symPaneOn = false;

/// กันกดบันทึกซ้ำระหว่างเล่นแอนิเมชัน (ไม่ข้ามไปสองขั้น)
bool _wfSaving = false;

/// กรอบแผง workflow · ปุ่มบันทึก · ไอคอนขั้นที่เลือกบนรางขวา (ตำแหน่งเริ่ม/จบของแอนิเมชันบันทึก)
final GlobalKey _wfPanelKey = GlobalKey();
final GlobalKey _wfSaveBtnKey = GlobalKey();
final GlobalKey _wfSelIconKey = GlobalKey();
final GlobalKey _wfSelCellKey = GlobalKey();

/// [global] = พิกัดจอ (ใช้เทียบกับ localToGlobal) · ปกติ = พิกัดใน Overlay (ใช้วาดแอนิเมชัน)
Rect? _wfRectOf(GlobalKey k, {bool global = false}) {
  final ctx = k.currentContext;
  final b = ctx?.findRenderObject() as RenderBox?;
  if (ctx == null || b == null || !b.hasSize) return null;
  // พิกัดในระบบของ Overlay ที่วาดแอนิเมชัน (ไม่ใช่พิกัดจอ): บนเว็บแอปอยู่ในกรอบ iPad
  // ที่ถูกย่อ/เลื่อน ถ้าใช้พิกัดจอ แผ่นเขียวจะเพี้ยนไปจากแผง
  final ov = global ? null : Overlay.maybeOf(ctx)?.context.findRenderObject();
  final o = ov is RenderBox && ov.attached
      ? b.localToGlobal(Offset.zero, ancestor: ov)
      : b.localToGlobal(Offset.zero);
  // ขนาดในระบบ Overlay (กรอบถูกย่อ = ขนาดเปลี่ยนตาม)
  final o2 = ov is RenderBox && ov.attached
      ? b.localToGlobal(b.size.bottomRight(Offset.zero), ancestor: ov)
      : b.localToGlobal(b.size.bottomRight(Offset.zero));
  return Rect.fromPoints(o, o2);
}

/// แอนิเมชันบันทึกสำเร็จ (3.4 วิ · ค้างข้อความ "บันทึกแล้ว" ~1.1 วิให้อ่าน) วาดใน Overlay:
/// 1) สีเขียวแผ่ออกจากปุ่มบันทึกจนเต็มแผง (ตัดตามมุมแผง)
/// 2) วงขาวลากเส้นรอบ → ติ๊กลากเส้น · "บันทึกแล้ว" + ชื่อขั้น (เรียบ ไม่มีประกาย)
/// จุดกลางเหรียญบนหน้าสำเร็จ: กลุ่ม เหรียญ + ข้อความ + ปุ่ม (สูงราว 320) อยู่กลางแผง
/// เหรียญอยู่บนสุดของกลุ่ม → กลางเหรียญ = กลางแผง − 110 · นับถอยหลังแยกไว้ล่างสุด
Offset _saveCenter(Rect p) => Offset(p.center.dx, p.center.dy - 110.0);

/// 3) เขียวหดเป็นวงเล็กลอยเข้าไอคอนขั้นบนรางขวา (ที่ขึ้นเช็กแล้ว) แล้วจางหาย
class _SaveBurst extends StatefulWidget {
  const _SaveBurst(
      {required this.panel,
      this.tab,
      required this.from,
      required this.to,
      required this.base,
      required this.step,
      required this.onClose,
      required this.onEnd,
      this.onView});

  final Rect panel;

  /// ปุ่ม "ดูที่บันทึก" บนหน้าสำเร็จ: กด = หุบแผงแล้วพาไปหน้ารายละเอียดของขั้นนี้
  final VoidCallback? onView;

  /// แท็บขั้นบนรางที่ต่อกับแผง (เติมเขียวพร้อมแผง)
  final Rect? tab;
  final Offset from;
  final Offset? to;
  final TextStyle base;
  final String step;

  /// เรียกครั้งเดียวตอนเขียวเริ่มหดเข้าราง (t 0.8) = หุบแผง workflow
  final VoidCallback onClose;
  final VoidCallback onEnd;

  @override
  State<_SaveBurst> createState() => _SaveBurstState();
}

class _SaveBurstState extends State<_SaveBurst> with TickerProviderStateMixin {
  // ค้างหน้าสำเร็จที่ t 0.62 (เหรียญลง confetti ร่วง ข้อความขึ้นครบ) · นับถอยหลังแล้วปิดเอง
  static const _hold = 0.62;
  static const _wait = 10;
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3400))
    ..addListener(() {
      if (!_clock2.isRunning && _c.value >= 0.36) _clock2.start();
      if (!_held && _c.value >= _hold) {
        _held = true;
        _c.stop();
        _cd.forward(from: 0.0);
        _left = _wait;
        _tick = Timer.periodic(const Duration(seconds: 1), (tm) {
          if (!mounted) return;
          setState(() => _left--);
          if (_left <= 0) _go();
        });
        setState(() {});
      }
      if (!_closed && _c.value >= 0.8) {
        _closed = true;
        widget.onClose();
        // หลังแผงหุบเสร็จ (ไม่ให้การหุบแผงรีเซ็ตแท็บซ้ายทับ)
        if (_view) {
          Future.delayed(
              const Duration(milliseconds: 450), () => widget.onView?.call());
        }
      }
    })
    ..forward();
  bool _closed = false, _held = false, _view = false, _going = false;
  // confetti มีนาฬิกาของตัวเอง (ไม่หยุดตามตอนค้างหน้าสำเร็จ) เริ่มตอนเหรียญลงจุด
  final _clock2 = Stopwatch();
  final _savedAt = DateTime.now();
  int _left = 0;
  Timer? _tick;
  // นับถอยหลังแบบลื่น (วงรอบปุ่ม)
  late final AnimationController _cd = AnimationController(
      vsync: this, duration: const Duration(seconds: _wait));

  /// ผู้ใช้ไปทำอย่างอื่นแล้ว: เอาหน้าเขียวออกทันที ไม่เรียก onClose (ไม่หุบแผงทับสิ่งที่ผู้ใช้กด)
  void _skip() {
    _going = true;
    _closed = true;
    _tick?.cancel();
    _wfSaving = false;
    widget.onEnd();
  }

  void _go({bool view = false}) {
    if (_going) return;
    _going = true;
    _view = view;
    _tick?.cancel();
    _c.forward().whenComplete(() => widget.onEnd());
  }

  @override
  void dispose() {
    _tick?.cancel();
    _cd.dispose();
    _c.dispose();
    super.dispose();
  }

  static double _seg(double v, double a, double b,
          [Curve c = Curves.easeOutCubic]) =>
      c.transform(((v - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_c, _cd]),
        builder: (context, _) {
          final t = _c.value;
          final p = widget.panel;
          final label = _seg(t, 0.324, 0.438) * (1 - _seg(t, 0.765, 0.824));
          // เหรียญสถานะ "ทำแล้ว" ถูกดีดขึ้นจากปุ่มบันทึก (ล่าง) แบบโยนเหรียญ:
          // พุ่งขึ้นเลยกลางนิด แล้วตกลงมาหยุดกลางแผง · พลิกตีลังกาแกนนอน 3 รอบ เร็วแล้วช้าลง
          // ใกล้กล้องขึ้น (ใหญ่ขึ้น) ระหว่างลอย · ลงจุดแล้วโยกเบา ๆ ก่อนนิ่ง · จางก่อนหดเข้าราง
          const t0 = 0.17, t1 = 0.43;
          final fly = ((t - t0) / (t1 - t0)).clamp(0.0, 1.0);
          final coinOut = 1 - _seg(t, 0.75, 0.81);
          final center = _saveCenter(p);
          // ปุ่มบนหน้าสำเร็จ: ขึ้นตอนค้าง · หายตอนเขียวเริ่มหด
          final act = _held ? (1 - _seg(t, 0.64, 0.72)) : 0.0;
          return Stack(children: [
            // แตะนอกแผงระหว่างหน้าสำเร็จ (เช่น เมนูขั้นบนราง เมนูซ้าย) = ปิดหน้าเขียวทันที
            // โดยไม่หุบแผงตามหลัง แตะนั้นทะลุไปถึงเมนูได้ตามปกติ (translucent ไม่กินแตะ)
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (e) {
                  if (_closed || _going || p.contains(e.position)) return;
                  _skip();
                },
              ),
            ),
            // ระหว่างค้าง: กันแตะทะลุไปแผงข้างใต้ (เฉพาะในแผง)
            if (_held && !_going)
              Positioned.fromRect(
                  rect: p,
                  child: GestureDetector(
                      behavior: HitTestBehavior.opaque, onTap: () {})),
            Positioned.fill(
              child: IgnorePointer(
                  child: CustomPaint(
                      painter: _SaveTickArt(
                          t: t,
                          panel: p,
                          tab: widget.tab,
                          from: widget.from,
                          to: widget.to))),
            ),
            // confetti พุ่งจากเหรียญ ตกตามแรงโน้มถ่วง (ตัดตามแผง)
            Positioned.fill(
              child: IgnorePointer(
                  child: CustomPaint(
                      painter: _SaveConfetti(
                          sec: _clock2.elapsedMilliseconds / 1000.0,
                          from: center,
                          clip: p))),
            ),
            if (t >= t0 && coinOut > 0)
              Builder(builder: (_) {
                // ทางโค้ง: x ไหลจากปุ่มเข้ากลาง · y พุ่งขึ้นเลยกลางแล้วตกกลับ (ease out back)
                final start = Offset(widget.from.dx, widget.from.dy - 10.0);
                final x = start.dx +
                    (center.dx - start.dx) * Curves.easeOutCubic.transform(fly);
                final y = start.dy +
                    (center.dy - start.dy) * Curves.easeOutBack.transform(fly);
                // พลิก 3 รอบ: เร็วตอนดีด ช้าลงตอนลง · หลังลงจุดโยกหน่วงเล็กน้อย
                final flip =
                    (1 - Curves.easeOutCubic.transform(fly)) * math.pi * 6.0;
                final settle = t > t1
                    ? math.sin((t - t1) / 0.12 * math.pi * 2) *
                        math.exp(-(t - t1) / 0.05) *
                        0.25
                    : 0.0;
                final sc = 1.3 + 1.3 * Curves.easeOutCubic.transform(fly);
                return Positioned(
                  left: x - 70.0,
                  top: y - 70.0,
                  width: 140.0,
                  height: 140.0,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: coinOut,
                      child: CustomPaint(
                          painter: _CoinFlipArt(
                              // ท่าพัก: หันข้าง (หน้าหันซ้าย) และเงยขึ้นเล็กน้อย เห็นความหนาขอบ
                              // flip บวก = หน้าเหรียญเงยขึ้น (เห็นขอบหนาด้านล่าง)
                              flip: flip + settle + 0.5 * fly,
                              yaw: -0.38 * Curves.easeOutCubic.transform(fly),
                              roll: -0.35 * (1 - fly) + 0.08 * fly,
                              scale: sc / 2.6,
                              // ค้างหน้าสำเร็จ: แสงวิบวับกวาดทุก 1.8 วิ (กวาด 0.9 วิ แล้วพัก)
                              shine: _held
                                  ? ((_clock2.elapsedMilliseconds % 1800) /
                                          900.0)
                                      .clamp(0.0, 1.0)
                                  : -1.0)),
                    ),
                  ),
                );
              }),
            Positioned(
              left: p.left,
              width: p.width,
              top: _saveCenter(p).dy + 64.0,
              child: Opacity(
                opacity: label,
                child: Transform.translate(
                  offset: Offset(0.0, 8.0 * (1 - label)),
                  // ขอบซ้ายขวา 24: ชื่อยาว (เช่น Record SOS score) ตัดขึ้นบรรทัดใหม่ ไม่ชิดขอบแผง (iPad 2026-12-16)
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(children: [
                      // ชื่ออังกฤษ (เช่นชื่อคำสั่งยา) เว้นวรรคจากคำไทยสองข้าง (ผู้ใช้ 2026-12-16 เห็น "บันทึกCef3 …ODเรียบร้อย")
                      Text(
                          'บันทึก${RegExp(r'^[A-Za-z0-9]').hasMatch(widget.step) ? ' ' : ''}'
                          '${widget.step}'
                          '${RegExp(r'[A-Za-z0-9.)%]$').hasMatch(widget.step) ? ' ' : ''}เรียบร้อย',
                          textAlign: TextAlign.center,
                          style: widget.base.copyWith(
                              fontSize: 22.0,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              // อ่านออกแม้มี confetti ผ่านหลัง
                              shadows: const [
                                Shadow(
                                    color: Color(0x661E8E3E), blurRadius: 8.0),
                              ],
                              decoration: TextDecoration.none)),
                      const SizedBox(height: 6.0),
                      Text(
                          '${ErSession.instance.user?.name ?? 'คุณ'}  เวลา ${_savedAt.hour.toString().padLeft(2, '0')}:${_savedAt.minute.toString().padLeft(2, '0')} น.',
                          style: widget.base.copyWith(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.92),
                              decoration: TextDecoration.none)),
                    ]),
                  ),
                ),
              ),
            ),
            // ปุ่มหน้าสำเร็จ: ดูที่บันทึก (หลัก ขาว) · ปิดเลย + นับถอยหลัง (วงรอบเลข)
            if (act > 0)
              Positioned(
                left: p.left + 24.0,
                right: MediaQuery.sizeOf(context).width - p.right + 24.0,
                // ปุ่มติดใต้ข้อความ (กลุ่มเดียวกัน) ไม่แยกไปชิดขอบล่าง
                top: _saveCenter(p).dy + 64.0 + 134.0,
                child: Opacity(
                  opacity: act,
                  child: Transform.translate(
                    // เลื่อนขึ้นตอนเริ่มค้าง (ช่วงแรกของนับถอยหลัง)
                    offset: Offset(
                        0.0,
                        16.0 *
                            (1 -
                                Curves.easeOutCubic.transform(
                                    (_cd.value * 8).clamp(0.0, 1.0)))),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      if (widget.onView != null)
                        SizedBox(
                          width: double.infinity,
                          height: 52.0,
                          child: FilledButton(
                            onPressed: _going ? null : () => _go(view: true),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF1E8E3E),
                              shape: const StadiumBorder(),
                            ),
                            child: Text('ดูข้อมูลที่บันทึก',
                                style: widget.base.copyWith(
                                    fontSize: 16.0,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF1E8E3E),
                                    decoration: TextDecoration.none)),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
            // แท็บขั้นบนรางถูกเติมเขียว: วาดเมนูขั้นนี้ทับเป็นสีขาว (ไม่ให้เมนูหาย)
            if (widget.tab != null && t < 0.81)
              Positioned.fromRect(
                rect: widget.tab!,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: _seg(t, 0.12, 0.24),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 22.0, color: Colors.white),
                          const SizedBox(height: 6.0),
                          Text(widget.step,
                              textAlign: TextAlign.center,
                              style: widget.base.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  decoration: TextDecoration.none)),
                        ]),
                  ),
                ),
              ),
            // นับถอยหลังปิดเอง: ล่างสุดของแผง (แยกจากกลุ่มเนื้อหา)
            if (act > 0)
              Positioned(
                left: p.left + 24.0,
                right: MediaQuery.sizeOf(context).width - p.right + 24.0,
                bottom: MediaQuery.sizeOf(context).height - p.bottom + 20.0,
                child: Opacity(
                  opacity: act * (_cd.value * 8).clamp(0.0, 1.0),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _going ? null : _go,
                    child: SizedBox(
                      height: 44.0,
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 16.0,
                              height: 16.0,
                              child:
                                  Stack(alignment: Alignment.center, children: [
                                CircularProgressIndicator(
                                  value: 1 - _cd.value,
                                  strokeWidth: 1.8,
                                  color: Colors.white.withValues(alpha: 0.7),
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.25),
                                ),
                              ]),
                            ),
                            const SizedBox(width: 8.0),
                            // บอกตรง ๆ ว่าจะเกิดอะไร (แตะ = ปิดเลยไม่ต้องรอ)
                            Text(
                                'จะปิดเองใน ${_left.clamp(0, _wait)} วินาที  แตะเพื่อปิดเลย',
                                style: widget.base.copyWith(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white.withValues(alpha: 0.7),
                                    decoration: TextDecoration.none)),
                          ]),
                    ),
                  ),
                ),
              ),
          ]);
        },
      );
}

class _SaveTickArt extends CustomPainter {
  const _SaveTickArt(
      {required this.t,
      required this.panel,
      this.tab,
      required this.from,
      this.to});

  final double t;
  final Rect panel;
  final Rect? tab;
  final Offset from;
  final Offset? to;

  static double _seg(double v, double a, double b,
          [Curve c = Curves.easeOutCubic]) =>
      c.transform(((v - a) / (b - a)).clamp(0.0, 1.0));

  static const _g1 = Color(0xFF2FA352), _g2 = Color(0xFF1E8E3E);

  @override
  void paint(Canvas canvas, Size size) {
    final center = _saveCenter(panel);
    final target = to ?? Offset(panel.right + 40.0, panel.top + 40.0);
    // รัศมีที่ครอบทั้งแผงเมื่อวัดจากจุด o
    final all = tab == null ? panel : panel.expandToInclude(tab!);
    double cover(Offset o) => [
          all.topLeft,
          all.topRight,
          all.bottomLeft,
          all.bottomRight
        ].map((c) => (c - o).distance).reduce(math.max);
    // พื้นที่เติมเขียว = แผง + แท็บขั้นที่ต่ออยู่ (มุมขวาโค้ง 16 แบบแท็บ)
    // รวมรูปด้วย Path.combine(union) ทั้งหมด (addPath ทิศ winding ต่างกัน = รอยต่อหักล้างเป็นเส้นขาว)
    var area = Path()
      ..addRRect(RRect.fromRectAndRadius(panel, const Radius.circular(20.0)));
    void join(Path p) => area = Path.combine(PathOperation.union, area, p);
    if (tab != null) {
      final tb = tab!;
      join(Path()
        ..addRRect(RRect.fromRectAndCorners(
            tb.inflate(0.5).translate(-1.0, 0.0),
            topRight: const Radius.circular(16.0),
            bottomRight: const Radius.circular(16.0))));
      // มุมเว้า 16 ตรงรอยต่อแผง-แท็บ (บน/ล่าง) แบบแท็บจริง ไม่เห็นเสี้ยวขาว
      const f = 16.0;
      // แท็บชิดขอบบน/ล่างของแผง: ไม่มีมุมเว้าด้านนั้น (จะโผล่พ้นแผง) และมุมแผงด้านนั้นเป็นเหลี่ยมต่อแท็บ
      final nearTop = tb.top - f < panel.top + 20.0;
      final nearBot = tb.bottom + f > panel.bottom - 20.0;
      for (final top in [if (!nearTop) true, if (!nearBot) false]) {
        // ซ้อนเข้าแท็บ 1.5 px กันเส้นขาวบางตรงรอยต่อ
        final y = top ? tb.top - f : tb.bottom - 1.5;
        final sq = Path()
          ..addRect(Rect.fromLTWH(tb.left - 1.0, y, f + 1.0, f + 1.5));
        final hole = Path()
          ..addOval(Rect.fromCircle(
              center: Offset(tb.left + f, top ? tb.top - f : tb.bottom + f),
              radius: f));
        join(Path.combine(PathOperation.difference, sq, hole));
      }
      // ขอบขวาของแผงข้างแท็บ: ตรง (ต่อกับแท็บ)
      // เฉพาะช่วงที่แท็บต่ออยู่ (มุมบน/ล่างขวาของแผงยังโค้ง 20 ตามแผงจริง)
      join(Path()
        ..addRect(Rect.fromLTRB(
            panel.right - 20.0,
            nearTop ? panel.top : tb.top - f,
            panel.right,
            nearBot ? panel.bottom : tb.bottom + f)));
    }

    final spread = _seg(t, 0.0, 0.268, Curves.easeInOutCubic);
    final leave = _seg(t, 0.81, 0.956, Curves.easeInOutCubic);
    final fade = 1 - _seg(t, 0.956, 1.0);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_g1, _g2],
      ).createShader(panel.inflate(200.0));

    canvas.save();
    if (leave <= 0) {
      // 1) แผ่จากปุ่ม: วงโตจนครอบแผง ตัดตามมุมแผง
      canvas.clipPath(area);
      canvas.drawCircle(from, cover(from) * spread, paint);
    } else {
      // 3) หดเข้าไอคอนขั้นบนราง: วงเลื่อนจากกลางแผงไปเป้า + เล็กลงเหลือขนาดไอคอน
      // กรอบตัดขยายจากแผงให้ครอบเป้า (วงออกนอกแผงได้ตอนท้าย)
      final reach =
          panel.expandToInclude(Rect.fromCircle(center: target, radius: 24.0));
      canvas.clipPath(Path.combine(
          PathOperation.union,
          area,
          Path()
            ..addRRect(RRect.fromRectAndRadius(Rect.lerp(panel, reach, leave)!,
                const Radius.circular(20.0)))));
      final pos = Offset.lerp(center, target, leave)!;
      final r = cover(center) + (17.0 - cover(center)) * _seg(leave, 0.0, 0.7);
      canvas.drawCircle(pos, r, paint..color = _g1.withValues(alpha: fade));
      if (leave > 0.7) {
        // วงเล็กที่ไอคอน: ติ๊กขาวเล็ก (ต่อกับเช็กของราง) แล้วจาง
        final s = 0.45;
        final tk = Path()
          ..moveTo(pos.dx - 16.0 * s, pos.dy + 1.0 * s)
          ..lineTo(pos.dx - 4.0 * s, pos.dy + 13.0 * s)
          ..lineTo(pos.dx + 17.0 * s, pos.dy - 12.0 * s);
        canvas.drawPath(
            tk,
            Paint()
              ..color = Colors.white.withValues(alpha: fade)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.0
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round);
      }
    }
    canvas.restore();

    // 2) กลางแผง = เหรียญสถานะ + confetti (วาดใน _SaveBurst)
  }

  @override
  bool shouldRepaint(_SaveTickArt old) => old.t != t;
}

/// เหรียญ "ทำแล้ว" แบบ 3 มิติจริงสำหรับตอนโยน: ทรงกระบอก (หน้า หลัง ขอบหนา) หมุนได้ทุกแกน
/// flip = พลิกแกนนอน (ตีลังกา) · yaw = หันซ้ายขวา · roll = เอียงในระนาบจอ · ฉายภาพแบบขนาน
/// ขอบหนาวาดเป็นแถบหลายช่อง แรเงาตามทิศแสง · หน้าเหรียญวาดในระนาบของมันเอง (gradient ติ๊ก ประกาย บิดตามมุม)
class _CoinFlipArt extends CustomPainter {
  const _CoinFlipArt(
      {required this.flip,
      this.yaw = 0.0,
      required this.roll,
      required this.scale,
      this.shine = -1.0});
  final double flip, yaw, roll, scale;

  /// idle shimmer 0…1 = แถบแสงกวาดข้ามหน้าเหรียญ (−1 = ไม่มี)
  final double shine;

  static const _hi = Color(0xFF7CEDA8),
      _mid = Color(0xFF2BBF67),
      _lo = Color(0xFF178C47);

  // หมุนเวกเตอร์: flip (แกน x) → yaw (แกน y) → roll (แกน z)
  (double, double, double) _rot(double x, double y, double z) {
    var cy = math.cos(flip), sy = math.sin(flip);
    var y1 = y * cy - z * sy, z1 = y * sy + z * cy;
    final cx = math.cos(yaw), sx = math.sin(yaw);
    final x2 = x * cx + z1 * sx, z2 = -x * sx + z1 * cx;
    final cr = math.cos(roll), sr = math.sin(roll);
    return (x2 * cr - y1 * sr, x2 * sr + y1 * cr, z2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = 46.0 * scale, th = 14.0 * scale;
    final (ux, uy, _) = _rot(1, 0, 0); // แกน x ของหน้าเหรียญ
    final (vx, vy, _) = _rot(0, 1, 0); // แกน y ของหน้าเหรียญ
    final (nx, ny, nz) = _rot(0, 0, 1); // ทิศที่หน้าเหรียญหัน
    final front = nz >= 0;
    final fC = Offset(nx * th / 2, ny * th / 2), bC = -fC;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    // เงาจางใต้เหรียญ
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(0, r + 20 * scale),
            width: r * 1.7,
            height: 11 * scale),
        Paint()
          ..color = const Color(0x2E093A1C)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    Offset rim(double a, Offset o) =>
        o +
        Offset((math.cos(a) * ux + math.sin(a) * vx) * r,
            (math.cos(a) * uy + math.sin(a) * vy) * r);
    // ขอบหนา: ช่องที่หันเข้ากล้อง แรเงาตามแสงซ้ายบน · ร่องขีดสลับสี
    const n = 96;
    final light = (-0.45, -0.75, 0.5);
    for (var i = 0; i < n; i++) {
      final a0 = i / n * math.pi * 2,
          a1 = (i + 1) / n * math.pi * 2,
          am = (a0 + a1) / 2;
      final (ex, ey, ez) = _rot(math.cos(am), math.sin(am), 0);
      if (ez < -0.02) continue;
      final lit =
          (ex * light.$1 + ey * light.$2 + ez * light.$3).clamp(-1.0, 1.0);
      final base = Color.lerp(
          const Color(0xFF0B5A2C), const Color(0xFF52D58A), (lit + 1) / 2)!;
      final col = i.isEven ? base : Color.lerp(base, Colors.black, 0.12)!;
      canvas.drawPath(
          Path()
            ..moveTo(rim(a0, fC).dx, rim(a0, fC).dy)
            ..lineTo(rim(a1, fC).dx, rim(a1, fC).dy)
            ..lineTo(rim(a1, bC).dx, rim(a1, bC).dy)
            ..lineTo(rim(a0, bC).dx, rim(a0, bC).dy)
            ..close(),
          Paint()
            ..color = col
            ..isAntiAlias = true);
    }
    // หน้าที่เห็น: วาดในระนาบหน้าเหรียญ (affine จากแกน u v)
    final o = front ? fC : bC;
    canvas.save();
    canvas.translate(o.dx, o.dy);
    // ด้านหลังมองจากหลัง = กลับแกน x (ไม่ให้ภาพกลับด้าน)
    final m = Matrix4.identity()
      ..setEntry(0, 0, front ? ux : -ux)
      ..setEntry(1, 0, front ? uy : -uy)
      ..setEntry(0, 1, vx)
      ..setEntry(1, 1, vy);
    canvas.transform(m.storage);
    final face = Rect.fromCircle(center: Offset.zero, radius: r);
    // แสงสะท้อนตามทิศหน้า
    final hl = Alignment((-0.35 - nx * 0.6).clamp(-1.0, 1.0),
        (-0.6 - ny * 0.6).clamp(-1.0, 1.0));
    canvas.drawCircle(
        Offset.zero,
        r,
        Paint()
          ..shader = RadialGradient(
                  center: hl,
                  radius: 1.1,
                  colors: front
                      ? const [_hi, _mid, _lo]
                      : const [Color(0xFF3BAA68), _lo, Color(0xFF0E6634)])
              .createShader(face));
    canvas.drawCircle(
        Offset.zero,
        r - 2.4 * scale,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2 * scale
          ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.6),
                Colors.black.withValues(alpha: 0.2)
              ]).createShader(face));
    canvas.drawCircle(
        Offset.zero,
        r - 9.5 * scale,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * scale
          ..color = Colors.white.withValues(alpha: front ? 0.3 : 0.12));
    if (front) {
      final tk = Path()
        ..moveTo(-18 * scale, 1 * scale)
        ..lineTo(-5 * scale, 14 * scale)
        ..lineTo(19 * scale, -13 * scale);
      final st = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0 * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(tk.shift(Offset(0, 2.2 * scale)),
          st..color = const Color(0x45093A1C));
      canvas.drawPath(tk, st..color = Colors.white);
    }
    // ประกายเฉียงวิ่งผ่านหน้าตามมุมหมุน
    canvas.clipPath(Path()..addOval(face));
    // ระหว่างลอย: ประกายตามมุมหมุน · ตอนพัก: shimmer กวาดจากซ้ายไปขวาเป็นจังหวะ
    final idle = shine >= 0.0;
    final sw = idle
        ? (-1.8 + 3.6 * Curves.easeInOutSine.transform(shine)) * r
        : (nx * 1.6 + ny * 0.8) * r;
    final band = Rect.fromCenter(
        center: Offset(sw, 0), width: r * (idle ? 0.9 : 0.55), height: r * 3);
    canvas.save();
    canvas.rotate(0.5);
    canvas.drawRect(
        band,
        Paint()
          ..shader = LinearGradient(colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: idle ? 0.75 : 0.24),
            Colors.white.withValues(alpha: 0.0),
          ]).createShader(band));
    canvas.restore();
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CoinFlipArt old) =>
      old.flip != flip ||
      old.yaw != yaw ||
      old.roll != roll ||
      old.scale != scale ||
      old.shine != shine;
}

/// confetti ตอนบันทึกสำเร็จ: ระเบิดออกรอบเหรียญเป็นวง แล้วร่วงเหมือนกระดาษจริง
/// · ชิ้นพลิก 3 มิติ (ด้านหน้าสว่าง ด้านหลังเข้ม บางเมื่อหันข้าง) ส่ายตามลม
/// · มีระยะลึก: ชิ้นใกล้ใหญ่ เร็ว ชัด · ชิ้นไกลเล็ก ช้า จาง (ไม่รกตัวหนังสือ)
/// · โทนเข้ากับพื้นเขียว: ขาว ทอง เขียวมิ้นต์ เหลืองอ่อน + ริบบิ้นขด · ตัดตามแผง
class _SaveConfetti extends CustomPainter {
  _SaveConfetti({required this.sec, required this.from, required this.clip});

  /// วินาทีนับจากเหรียญลงจุด (ร่วงจนจบใน ~1.9 วิ แม้ค้างหน้าสำเร็จ)
  final double sec;
  final Offset from;
  final Rect clip;

  // (มุม, ความเร็ว, ลึก 0 ไกล…1 ใกล้, ความเร็วพลิก, ความเร็วหมุน, ส่าย, เฟส, สี, ชนิด 0 แผ่น 1 วง 2 ริบบิ้น)
  static final List<
          (double, double, double, double, double, double, double, int, int)>
      _bits = () {
    final r = math.Random(23);
    return [
      for (var i = 0; i < 90; i++)
        (
          // เน้นพุ่งขึ้นและออกข้าง (ไม่พุ่งลงตรง ๆ)
          -math.pi / 2 + (r.nextDouble() - 0.5) * math.pi * 1.5,
          0.55 + r.nextDouble() * 0.6,
          r.nextDouble(),
          6.0 + r.nextDouble() * 8.0,
          (r.nextDouble() - 0.5) * 6.0,
          10.0 + r.nextDouble() * 22.0,
          r.nextDouble() * math.pi * 2,
          r.nextInt(_cols.length),
          i % 9 == 0 ? 2 : (i % 4 == 0 ? 1 : 0),
        )
    ];
  }();

  // ด้านหน้า · ด้านหลัง (เข้มกว่า) ของแต่ละสี
  static const _cols = [
    (Color(0xFFFFFFFF), Color(0xFFD9EFE0)),
    (Color(0xFFFFD866), Color(0xFFE0A92E)),
    (Color(0xFFB8F5CF), Color(0xFF7FD9A2)),
    (Color(0xFFFFF3B0), Color(0xFFE8D27A)),
    (Color(0xFFFFFFFF), Color(0xFFD9EFE0)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // เริ่มพร้อมเหรียญเด้ง (t 0.24) จบก่อนเขียวหดเข้าราง (t 0.80)
    final u = (sec / 1.9).clamp(0.0, 1.0);
    if (u <= 0.0 || u >= 1.0) return;
    canvas.save();
    canvas
        .clipRRect(RRect.fromRectAndRadius(clip, const Radius.circular(20.0)));
    final fadeAll =
        1.0 - Curves.easeIn.transform(((u - 0.72) / 0.28).clamp(0.0, 1.0));
    final reach = math.min(clip.width, clip.height) * 2.6;
    // วาดไกลก่อนใกล้ (ใกล้ทับไกล)
    final order = List.generate(_bits.length, (i) => i)
      ..sort((x, y) => _bits[x].$3.compareTo(_bits[y].$3));
    for (final i in order) {
      final (ang, v, z, flipV, spin, sway, ph, ci, kind) = _bits[i];
      final scale = 0.55 + 0.75 * z;
      final v0 = reach * v * (0.7 + 0.5 * z);
      const k = 3.4; // แรงต้านอากาศ
      final d = (1 - math.exp(-k * sec)) / k;
      // ร่วงด้วยความเร็วปลายคงที่ (กระดาษเบา) + ส่ายซ้ายขวา
      final fall = 150.0 * (0.6 + 0.6 * z) * math.max(0.0, sec - 0.15);
      final wob = math.sin(sec * 4.0 + ph) * sway * math.min(1.0, sec * 1.2);
      final pos = from +
          Offset(math.cos(ang) * v0 * d + wob, math.sin(ang) * v0 * d + fall);
      final flip = math.cos(sec * flipV + ph); // -1…1 ด้านหน้า/หลัง
      final (fc, bc) = _cols[ci];
      final col = Color.lerp(bc, fc, (flip + 1) / 2)!
          .withValues(alpha: fadeAll * (0.55 + 0.45 * z));
      final paint = Paint()..color = col;
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(ph + spin * sec + wob * 0.02);
      switch (kind) {
        case 1:
          canvas.scale(1.0, 0.35 + 0.65 * flip.abs());
          canvas.drawCircle(Offset.zero, 4.2 * scale, paint);
        case 2:
          // ริบบิ้นขด: เส้นคลื่นที่บิดตามเวลา
          final path = Path();
          for (var j = 0; j <= 12; j++) {
            final x = (j / 12 - 0.5) * 26.0 * scale;
            final y =
                math.sin(j / 12 * math.pi * 2.2 + sec * 7 + ph) * 4.0 * scale;
            j == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
          }
          canvas.drawPath(
              path,
              paint
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.6 * scale
                ..strokeCap = StrokeCap.round);
        default:
          final w = 8.0 * scale, h = 12.0 * scale;
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromCenter(
                      center: Offset.zero,
                      width: w * (0.12 + 0.88 * flip.abs()),
                      height: h),
                  const Radius.circular(1.5)),
              paint);
      }
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SaveConfetti old) => old.sec != sec;
}

/// ความสูง footer ปุ่มนำทาง (ปุ่ม + ป้ายไมค์ + ขอบ) ใช้เว้นท้ายเนื้อหา
const double _wfFootH = 84.0;

/// ตัดขอบตามกล่อง แต่ยื่นเลยขอบขวาออกไป [dx] (เนื้อหาล้นถึงขอบแผงได้)
class _ClipPastRight extends CustomClipper<Rect> {
  const _ClipPastRight(this.dx);
  final double dx;

  @override
  Rect getClip(Size size) =>
      // เผื่อด้านบน 60: มาสคอต Dr.Note ล้นขึ้นเหนือการ์ดได้ (ทับแถบ stepper)
      Rect.fromLTRB(0.0, -60.0, size.width + dx, size.height);

  @override
  bool shouldReclip(_ClipPastRight old) => old.dx != dx;
}

/// ความคืบหน้าการกางแผง workflow (0 = ราง, 1 = กางเต็ม) ให้ส่วนในแผงที่ต้องรู้จังหวะอ่าน
/// ไม่ส่งผ่าน setState เพื่อไม่ให้สร้างแผงทั้งก้อนใหม่ทุกเฟรม
class _WfProgress extends InheritedWidget {
  const _WfProgress({required this.v, required super.child});

  final double v;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WfProgress>()?.v ?? 1.0;

  @override
  bool updateShouldNotify(_WfProgress old) => old.v != v;
}

/// แท็บขาวที่ morph จากพื้นรางหุบไปเป็นช่องที่เลือก (ต่อกับแผงที่กาง)
/// left = มุมซ้ายโค้ง (ตอนแผงยังไม่แตะ) · right = มุมขวาโค้งของแท็บ
/// fillet = มุมเว้าบน/ล่างระหว่างแท็บกับขอบแผง (วาดเป็นสีขาวล้วน ไม่มีพื้นเทาทับฉาก)
class _WfTabMorph extends CustomPainter {
  const _WfTabMorph(
      {required this.rect,
      required this.left,
      required this.right,
      required this.fillet,
      required this.maxY});
  final Rect rect;
  final double left, right, fillet, maxY;

  @override
  void paint(Canvas canvas, Size size) {
    final white = Paint()..color = _panel;
    canvas.drawRRect(
        RRect.fromRectAndCorners(rect,
            topLeft: Radius.circular(left),
            bottomLeft: Radius.circular(left),
            topRight: Radius.circular(right),
            bottomRight: Radius.circular(right)),
        white);
    final f = fillet;
    if (f < 0.5) return;
    // มุมเว้าบน: สี่เหลี่ยม f×f เหนือแท็บชิดขอบซ้าย ลบวงกลมรัศมี f ที่มุมขวาบน
    Path concave(Offset corner, Offset circle) {
      final sq = Path()
        ..addRect(Rect.fromPoints(corner,
            corner + Offset(f, 0) + Offset(0, circle.dy > corner.dy ? f : -f)));
      final c = Path()..addOval(Rect.fromCircle(center: circle, radius: f));
      return Path.combine(PathOperation.difference, sq, c);
    }

    if (rect.top - f >= 0) {
      canvas.drawPath(
          concave(rect.topLeft, Offset(rect.left + f, rect.top - f)), white);
    }
    if (rect.bottom + f <= maxY) {
      canvas.drawPath(
          concave(rect.bottomLeft, Offset(rect.left + f, rect.bottom + f)),
          white);
    }
  }

  @override
  bool shouldRepaint(_WfTabMorph o) =>
      o.rect != rect ||
      o.left != left ||
      o.right != right ||
      o.fillet != fillet;
}

/// มุมเว้าขาวระหว่างแท็บที่เลือกกับขอบแผง (top = มุมเหนือแท็บ · false = ใต้แท็บ)
class _ConcaveCorner extends CustomPainter {
  const _ConcaveCorner({required this.top});
  final bool top;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width;
    final sq = Path()..addRect(Offset.zero & size);
    final c = Path()
      ..addOval(Rect.fromCircle(
          center: Offset(r, top ? 0.0 : size.height), radius: r));
    canvas.drawPath(
        Path.combine(PathOperation.difference, sq, c), Paint()..color = _panel);
  }

  @override
  bool shouldRepaint(_ConcaveCorner o) => o.top != top;
}

/// รางขั้น workflow ขวา: ไอคอน Phosphor (MIT) แปลงจาก SVG เป็น path 24×24 (M L C Z) · (d, ทึบ?, evenOdd?) · (Regular, Fill)
/// ไม่เลือก = Regular · เลือก = Fill · ครบ = check-circle Fill
const Map<String, (List<(String, bool, bool)>, List<(String, bool, bool)>)>
    _solarSteps = {
  // Consult: Phosphor chats รูปเดียวกับเมนู "อื่น ๆ" ฝั่งซ้าย (ผู้ใช้ 2026-12-22 "ทำไมใช้ไอคอนไม่ตรงกัน")
  'Consult': (
    [
      (
        'M20.25 7.5L17.25 7.5L17.25 4.5C17.25 3.672 16.578 3 15.75 3L3.75 3C2.922 3 2.25 3.672 2.25 4.5L2.25 16.5C2.251 16.788 2.417 17.05 2.676 17.174C2.936 17.298 3.244 17.263 3.469 17.083L6.75 14.438L6.75 17.25C6.75 18.078 7.422 18.75 8.25 18.75L17.024 18.75L20.531 21.583C20.664 21.69 20.829 21.749 21 21.75C21.414 21.75 21.75 21.414 21.75 21L21.75 9C21.75 8.172 21.078 7.5 20.25 7.5ZM6.239 12.917L3.75 14.93L3.75 4.5L15.75 4.5L15.75 12.75L6.711 12.75C6.539 12.75 6.373 12.809 6.239 12.917ZM20.25 19.43L17.761 17.417C17.628 17.31 17.463 17.251 17.292 17.25L8.25 17.25L8.25 14.25L15.75 14.25C16.578 14.25 17.25 13.578 17.25 12.75L17.25 9L20.25 9Z',
        true,
        false
      )
    ],
    [
      (
        'M21.75 9C21.75 8.172 21.078 7.5 20.25 7.5L17.25 7.5L17.25 4.5C17.25 3.672 16.578 3 15.75 3L3.75 3C2.922 3 2.25 3.672 2.25 4.5L2.25 16.5C2.251 16.788 2.417 17.05 2.676 17.174C2.936 17.298 3.244 17.263 3.469 17.083L6.75 14.438L6.75 17.25C6.75 18.078 7.422 18.75 8.25 18.75L17.024 18.75L20.531 21.583C20.664 21.69 20.829 21.749 21 21.75C21.414 21.75 21.75 21.414 21.75 21ZM17.761 17.417C17.628 17.31 17.463 17.251 17.292 17.25L8.25 17.25L8.25 14.25L15.75 14.25C16.578 14.25 17.25 13.578 17.25 12.75L17.25 9L20.25 9L20.25 19.43Z',
        true,
        false
      )
    ]
  ),
  // คัดกรอง: Phosphor clipboard-text (ใบคัดกรอง) 2026-10-20
  'คัดกรอง': (
    [
      (
        'M15.75 14.25C15.75 14.664 15.414 15 15 15L9 15C8.586 15 8.25 14.664 8.25 14.25C8.25 13.836 8.586 13.5 9 13.5L15 13.5C15.414 13.5 15.75 13.836 15.75 14.25ZM15 10.5L9 10.5C8.586 10.5 8.25 10.836 8.25 11.25C8.25 11.664 8.586 12 9 12L15 12C15.414 12 15.75 11.664 15.75 11.25C15.75 10.836 15.414 10.5 15 10.5ZM20.25 4.5L20.25 20.25C20.25 21.078 19.578 21.75 18.75 21.75L5.25 21.75C4.422 21.75 3.75 21.078 3.75 20.25L3.75 4.5C3.75 3.672 4.422 3 5.25 3L8.649 3C9.502 2.046 10.72 1.5 12 1.5C13.28 1.5 14.498 2.046 15.351 3L18.75 3C19.578 3 20.25 3.672 20.25 4.5ZM9 6L15 6C15 4.343 13.657 3 12 3C10.343 3 9 4.343 9 6ZM18.75 4.5L16.242 4.5C16.413 4.982 16.5 5.489 16.5 6L16.5 6.75C16.5 7.164 16.164 7.5 15.75 7.5L8.25 7.5C7.836 7.5 7.5 7.164 7.5 6.75L7.5 6C7.5 5.489 7.587 4.982 7.758 4.5L5.25 4.5L5.25 20.25L18.75 20.25Z',
        true,
        false
      )
    ],
    [
      (
        'M18.75 3L15.351 3C14.498 2.046 13.28 1.5 12 1.5C10.72 1.5 9.502 2.046 8.649 3L5.25 3C4.422 3 3.75 3.672 3.75 4.5L3.75 20.25C3.75 21.078 4.422 21.75 5.25 21.75L18.75 21.75C19.578 21.75 20.25 21.078 20.25 20.25L20.25 4.5C20.25 3.672 19.578 3 18.75 3ZM12 3C13.657 3 15 4.343 15 6L9 6C9 4.343 10.343 3 12 3ZM15 15L9 15C8.586 15 8.25 14.664 8.25 14.25C8.25 13.836 8.586 13.5 9 13.5L15 13.5C15.414 13.5 15.75 13.836 15.75 14.25C15.75 14.664 15.414 15 15 15ZM15 12L9 12C8.586 12 8.25 11.664 8.25 11.25C8.25 10.836 8.586 10.5 9 10.5L15 10.5C15.414 10.5 15.75 10.836 15.75 11.25C15.75 11.664 15.414 12 15 12Z',
        true,
        false
      )
    ]
  ),
  'ประวัติ HPI': (
    [
      (
        'M17.25 10.5C17.25 10.632 17.215 10.761 17.15 10.875C17.084 10.989 16.989 11.084 16.875 11.15C16.761 11.215 16.632 11.25 16.5 11.25L10.5 11.25C10.342 11.25 10.187 11.2 10.059 11.107C9.931 11.014 9.836 10.882 9.787 10.732C9.738 10.581 9.738 10.419 9.787 10.268C9.836 10.118 9.931 9.986 10.059 9.893C10.187 9.8 10.342 9.75 10.5 9.75L16.5 9.75C16.632 9.75 16.761 9.785 16.875 9.85C16.989 9.916 17.084 10.011 17.15 10.125C17.215 10.239 17.25 10.368 17.25 10.5M16.5 12.75L10.5 12.75C10.342 12.75 10.187 12.8 10.059 12.893C9.931 12.986 9.836 13.118 9.787 13.268C9.738 13.419 9.738 13.581 9.787 13.732C9.836 13.882 9.931 14.014 10.059 14.107C10.187 14.2 10.342 14.25 10.5 14.25L16.5 14.25C16.658 14.25 16.813 14.2 16.941 14.107C17.069 14.014 17.164 13.882 17.213 13.732C17.262 13.581 17.262 13.419 17.213 13.268C17.164 13.118 17.069 12.986 16.941 12.893C16.813 12.8 16.658 12.75 16.5 12.75M21 4.5L21 19.5C21 19.763 20.931 20.022 20.799 20.25C20.667 20.478 20.478 20.667 20.25 20.799C20.022 20.931 19.763 21 19.5 21L4.5 21C4.237 21 3.978 20.931 3.75 20.799C3.522 20.667 3.333 20.478 3.201 20.25C3.069 20.022 3 19.763 3 19.5L3 4.5C3 4.237 3.069 3.978 3.201 3.75C3.333 3.522 3.522 3.333 3.75 3.201C3.978 3.069 4.237 3 4.5 3L19.5 3C19.763 3 20.022 3.069 20.25 3.201C20.478 3.333 20.667 3.522 20.799 3.75C20.931 3.978 21 4.237 21 4.5M4.5 19.5L6.75 19.5L6.75 4.5L4.5 4.5ZM19.5 19.5L19.5 4.5L8.25 4.5L8.25 19.5Z',
        true,
        false
      )
    ],
    [
      (
        'M19.5 3L4.5 3C4.237 3 3.978 3.069 3.75 3.201C3.522 3.333 3.333 3.522 3.201 3.75C3.069 3.978 3 4.237 3 4.5L3 19.5C3 19.763 3.069 20.022 3.201 20.25C3.333 20.478 3.522 20.667 3.75 20.799C3.978 20.931 4.237 21 4.5 21L19.5 21C19.763 21 20.022 20.931 20.25 20.799C20.478 20.667 20.667 20.478 20.799 20.25C20.931 20.022 21 19.763 21 19.5L21 4.5C21 4.237 20.931 3.978 20.799 3.75C20.667 3.522 20.478 3.333 20.25 3.201C20.022 3.069 19.763 3 19.5 3M7.5 19.5L4.5 19.5L4.5 4.5L7.5 4.5ZM16.5 14.25L10.5 14.25C10.342 14.25 10.187 14.2 10.059 14.107C9.931 14.014 9.836 13.882 9.787 13.732C9.738 13.581 9.738 13.419 9.787 13.268C9.836 13.118 9.931 12.986 10.059 12.893C10.187 12.8 10.342 12.75 10.5 12.75L16.5 12.75C16.658 12.75 16.813 12.8 16.941 12.893C17.069 12.986 17.164 13.118 17.213 13.268C17.262 13.419 17.262 13.581 17.213 13.732C17.164 13.882 17.069 14.014 16.941 14.107C16.813 14.2 16.658 14.25 16.5 14.25M16.5 11.25L10.5 11.25C10.342 11.25 10.187 11.2 10.059 11.107C9.931 11.014 9.836 10.882 9.787 10.732C9.738 10.581 9.738 10.419 9.787 10.268C9.836 10.118 9.931 9.986 10.059 9.893C10.187 9.8 10.342 9.75 10.5 9.75L16.5 9.75C16.658 9.75 16.813 9.8 16.941 9.893C17.069 9.986 17.164 10.118 17.213 10.268C17.262 10.419 17.262 10.581 17.213 10.732C17.164 10.882 17.069 11.014 16.941 11.107C16.813 11.2 16.658 11.25 16.5 11.25',
        true,
        false
      )
    ]
  ),
  'ตรวจร่างกาย': (
    [
      (
        'M15 3.75C15 3.157 14.824 2.577 14.494 2.083C14.165 1.59 13.696 1.205 13.148 0.978C12.6 0.751 11.997 0.692 11.415 0.808C10.833 0.923 10.298 1.209 9.879 1.629C9.459 2.048 9.173 2.583 9.058 3.165C8.942 3.747 9.001 4.35 9.228 4.898C9.455 5.446 9.84 5.915 10.333 6.244C10.827 6.574 11.407 6.75 12 6.75C12.527 6.75 13.044 6.611 13.5 6.348C13.956 6.085 14.335 5.706 14.598 5.25C14.861 4.794 15 4.277 15 3.75M12 5.25C11.703 5.25 11.413 5.162 11.167 4.997C10.92 4.832 10.728 4.598 10.614 4.324C10.501 4.05 10.471 3.748 10.529 3.457C10.587 3.166 10.73 2.899 10.939 2.689C11.149 2.48 11.416 2.337 11.707 2.279C11.998 2.221 12.3 2.251 12.574 2.364C12.848 2.478 13.082 2.67 13.247 2.917C13.412 3.163 13.5 3.453 13.5 3.75C13.5 4.013 13.431 4.272 13.299 4.5C13.167 4.728 12.978 4.917 12.75 5.049C12.522 5.181 12.263 5.25 12 5.25M21.703 8.223C21.647 7.944 21.526 7.683 21.352 7.459C21.177 7.235 20.953 7.054 20.696 6.931C20.44 6.808 20.159 6.746 19.875 6.75L4.125 6.75C3.784 6.75 3.45 6.843 3.158 7.019C2.866 7.194 2.627 7.446 2.468 7.747C2.309 8.048 2.234 8.387 2.253 8.728C2.271 9.068 2.382 9.397 2.574 9.678C2.765 9.96 3.03 10.185 3.339 10.328L3.352 10.328L8.109 12.423L6.141 19.897C5.977 20.258 5.931 20.662 6.011 21.051C6.091 21.439 6.291 21.793 6.584 22.06C6.877 22.328 7.247 22.496 7.642 22.54C8.036 22.585 8.434 22.503 8.779 22.307C9.124 22.111 9.398 21.811 9.562 21.45L12 17.243L14.438 21.45C14.61 21.796 14.885 22.08 15.226 22.264C15.566 22.447 15.955 22.521 16.338 22.475C16.722 22.429 17.083 22.266 17.37 22.007C17.657 21.748 17.858 21.407 17.944 21.03C18.029 20.653 17.997 20.259 17.85 19.901L15.881 12.428L20.639 10.332L20.651 10.332C20.913 10.217 21.144 10.043 21.326 9.824C21.509 9.605 21.638 9.346 21.704 9.068C21.769 8.79 21.769 8.501 21.703 8.223M20.034 8.963L14.697 11.313C14.589 11.361 14.493 11.433 14.419 11.525C14.344 11.617 14.292 11.725 14.267 11.84C14.242 11.956 14.244 12.076 14.274 12.19L16.418 20.344C16.429 20.387 16.445 20.43 16.464 20.47C16.496 20.538 16.507 20.613 16.495 20.686C16.484 20.76 16.451 20.828 16.401 20.883C16.351 20.937 16.285 20.976 16.213 20.994C16.141 21.011 16.065 21.007 15.996 20.981C15.949 20.964 15.907 20.938 15.871 20.905C15.835 20.872 15.805 20.832 15.785 20.787C15.775 20.767 15.765 20.747 15.753 20.728L12.649 15.375C12.583 15.261 12.488 15.167 12.374 15.101C12.26 15.036 12.131 15.001 12 15.001C11.869 15.001 11.74 15.036 11.626 15.101C11.512 15.167 11.417 15.261 11.351 15.375L8.25 20.723C8.238 20.742 8.228 20.762 8.218 20.782C8.197 20.827 8.168 20.867 8.132 20.9C8.096 20.934 8.053 20.96 8.007 20.977C7.937 21.002 7.862 21.006 7.79 20.989C7.717 20.971 7.652 20.933 7.602 20.878C7.552 20.823 7.519 20.755 7.507 20.681C7.496 20.608 7.507 20.533 7.538 20.466C7.558 20.425 7.573 20.383 7.584 20.339L9.726 12.188C9.756 12.073 9.758 11.953 9.733 11.837C9.708 11.722 9.656 11.614 9.581 11.522C9.507 11.43 9.411 11.358 9.303 11.31L3.966 8.963C3.905 8.934 3.852 8.889 3.815 8.833C3.777 8.777 3.756 8.711 3.753 8.643C3.749 8.576 3.764 8.509 3.796 8.449C3.828 8.389 3.875 8.339 3.933 8.304C3.991 8.269 4.057 8.25 4.125 8.25L19.875 8.25C19.943 8.25 20.009 8.268 20.068 8.303C20.126 8.338 20.174 8.388 20.206 8.447C20.238 8.507 20.253 8.575 20.25 8.642C20.247 8.71 20.226 8.776 20.188 8.832C20.151 8.889 20.098 8.934 20.037 8.963Z',
        true,
        false
      )
    ],
    [
      (
        'M9.375 3.375C9.375 2.856 9.529 2.348 9.817 1.917C10.106 1.485 10.516 1.148 10.995 0.95C11.475 0.751 12.003 0.699 12.512 0.8C13.021 0.902 13.489 1.152 13.856 1.519C14.223 1.886 14.473 2.354 14.575 2.863C14.676 3.372 14.624 3.9 14.425 4.38C14.227 4.859 13.89 5.269 13.458 5.558C13.027 5.846 12.519 6 12 6C11.539 6 11.087 5.879 10.688 5.648C10.288 5.418 9.957 5.087 9.727 4.688C9.496 4.288 9.375 3.836 9.375 3.375M21.337 8.678C21.292 8.456 21.196 8.246 21.056 8.067C20.916 7.888 20.737 7.743 20.532 7.645C20.327 7.546 20.102 7.497 19.875 7.5L4.125 7.5C3.852 7.5 3.585 7.574 3.351 7.715C3.118 7.855 2.927 8.057 2.799 8.298C2.672 8.539 2.612 8.81 2.627 9.082C2.642 9.355 2.731 9.618 2.884 9.843C3.037 10.069 3.249 10.248 3.497 10.362L3.502 10.362L8.555 12.587L6.5 20.396C6.396 20.634 6.355 20.894 6.382 21.152C6.409 21.41 6.502 21.656 6.652 21.867C6.803 22.078 7.005 22.247 7.24 22.357C7.439 22.451 7.655 22.5 7.875 22.5C8.158 22.5 8.435 22.421 8.674 22.271C8.914 22.12 9.106 21.905 9.229 21.651L12 16.875L14.773 21.656C14.91 21.936 15.131 22.165 15.405 22.314C15.679 22.462 15.992 22.521 16.301 22.483C16.61 22.446 16.9 22.313 17.13 22.103C17.36 21.893 17.519 21.617 17.585 21.313C17.651 21.008 17.621 20.691 17.498 20.405L15.443 12.595L20.506 10.368C20.714 10.275 20.898 10.135 21.043 9.959C21.188 9.783 21.29 9.576 21.341 9.353C21.392 9.131 21.391 8.9 21.337 8.678',
        true,
        false
      )
    ]
  ),
  // Figma 479:135 พลาสเตอร์ปิดแผล (รูปเดียวกันทั้งปกติ/เลือก)
  'หัตถการ': (
    [
      (
        'M17.235 2.004C17.248 2.003 17.262 2.003 17.276 2.002C18.515 1.962 19.693 2.452 20.585 3.318C21.78 4.479 22.232 6.181 21.848 7.794C21.662 8.57 21.25 9.383 20.682 9.953C19.89 10.747 19.087 11.536 18.292 12.329L13.114 17.478L10.793 19.792C10.351 20.231 9.767 20.861 9.273 21.198C8.532 21.697 7.664 21.975 6.772 22C6.597 22.002 6.448 21.99 6.276 21.975C2.523 21.627 0.647 17.073 3.177 14.223C3.446 13.921 3.765 13.628 4.052 13.342L5.667 11.734L10.407 7.007L13.104 4.315C13.906 3.514 14.578 2.691 15.68 2.298C16.254 2.094 16.639 2.028 17.235 2.004ZM6.954 21.222C7.666 21.184 8.351 20.94 8.927 20.521C9.369 20.198 9.936 19.576 10.34 19.182L13.481 16.068L18.055 11.503L19.477 10.088C19.726 9.842 20.039 9.557 20.269 9.295C21.49 7.906 21.548 5.621 20.351 4.197C19.491 3.175 18.383 2.664 17.042 2.765L17.021 2.766C16.345 2.83 15.713 3.02 15.151 3.417C14.811 3.656 14.517 3.977 14.222 4.271L13.115 5.376L9.277 9.205C8.116 10.373 6.948 11.535 5.775 12.692L4.441 14.011C4.309 14.141 4.162 14.297 4.026 14.423C1.524 16.746 3.012 20.946 6.379 21.223C6.578 21.239 6.754 21.243 6.954 21.222Z',
        true,
        false
      ),
      (
        'M12.163 7.789C12.481 7.737 12.908 7.861 13.171 8.04C13.329 8.148 13.559 8.403 13.698 8.545L14.412 9.257L15.322 10.164C15.746 10.584 16.154 10.886 16.261 11.503C16.328 11.89 16.237 12.287 16.009 12.606C15.909 12.746 15.537 13.1 15.4 13.238L14.057 14.567L13.151 15.466C12.744 15.869 12.521 16.166 11.932 16.265C11.07 16.341 10.726 15.864 10.174 15.307L9.151 14.275L8.472 13.587C8.154 13.263 7.925 13.065 7.837 12.602C7.771 12.257 7.815 11.766 8.028 11.478C8.209 11.231 8.498 10.972 8.716 10.755L9.83 9.646L10.847 8.629C11.313 8.163 11.484 7.903 12.163 7.789ZM11.799 15.563C11.893 15.55 12.02 15.539 12.09 15.475C12.264 15.316 12.437 15.139 12.603 14.973L13.642 13.939L14.85 12.749C15.046 12.556 15.273 12.346 15.452 12.14C15.557 12.02 15.585 11.813 15.56 11.655C15.541 11.534 15.492 11.419 15.417 11.322C15.312 11.186 15.131 11.02 15.004 10.893L14.291 10.179L13.313 9.199C13.061 8.947 12.688 8.46 12.304 8.499C11.841 8.556 11.617 8.889 11.304 9.204L10.317 10.187L9.186 11.312C9.005 11.491 8.813 11.669 8.64 11.861C8.475 12.044 8.467 12.476 8.612 12.676C8.745 12.835 8.935 13.013 9.086 13.164L9.995 14.074L10.907 14.996C11.21 15.302 11.34 15.544 11.799 15.563Z',
        true,
        false
      ),
      (
        'M16.679 4.44C16.972 4.396 17.245 4.598 17.289 4.891C17.332 5.184 17.129 5.457 16.836 5.499C16.544 5.541 16.273 5.34 16.229 5.048C16.186 4.756 16.387 4.484 16.679 4.44Z',
        true,
        false
      ),
      (
        'M7.117 18.227C7.306 18.191 7.5 18.26 7.624 18.407C7.749 18.554 7.785 18.756 7.719 18.937C7.652 19.118 7.494 19.249 7.304 19.281C7.015 19.33 6.74 19.136 6.689 18.847C6.637 18.558 6.828 18.281 7.117 18.227Z',
        true,
        false
      ),
      (
        'M16.968 8.288C17.254 8.223 17.539 8.401 17.605 8.686C17.671 8.972 17.494 9.257 17.208 9.324C16.922 9.391 16.636 9.213 16.569 8.926C16.503 8.64 16.682 8.354 16.968 8.288Z',
        true,
        false
      ),
      (
        'M6.773 14.419C6.959 14.375 7.155 14.435 7.285 14.576C7.415 14.717 7.459 14.916 7.4 15.099C7.342 15.281 7.189 15.418 7.002 15.457C6.717 15.515 6.438 15.334 6.375 15.05C6.313 14.766 6.49 14.485 6.773 14.419Z',
        true,
        false
      ),
      (
        'M5.107 16.133C5.296 16.096 5.491 16.164 5.616 16.312C5.741 16.46 5.775 16.664 5.706 16.845C5.636 17.025 5.474 17.154 5.283 17.18C4.998 17.22 4.733 17.026 4.686 16.743C4.638 16.459 4.824 16.189 5.107 16.133Z',
        true,
        false
      ),
      (
        'M8.79 16.508C9.078 16.449 9.359 16.633 9.418 16.921C9.478 17.209 9.293 17.49 9.005 17.549C8.718 17.608 8.437 17.423 8.378 17.136C8.319 16.849 8.503 16.568 8.79 16.508Z',
        true,
        false
      ),
      (
        'M14.97 6.19C15.258 6.134 15.538 6.323 15.593 6.612C15.648 6.901 15.457 7.18 15.167 7.234C14.88 7.287 14.603 7.098 14.549 6.81C14.494 6.523 14.682 6.246 14.97 6.19Z',
        true,
        false
      ),
      (
        'M18.681 6.563C18.971 6.516 19.245 6.715 19.29 7.006C19.334 7.297 19.133 7.569 18.841 7.611C18.553 7.653 18.285 7.455 18.241 7.167C18.197 6.879 18.393 6.61 18.681 6.563Z',
        true,
        false
      )
    ],
    [
      (
        'M17.235 2.004C17.248 2.003 17.262 2.003 17.276 2.002C18.515 1.962 19.693 2.452 20.585 3.318C21.78 4.479 22.232 6.181 21.848 7.794C21.662 8.57 21.25 9.383 20.682 9.953C19.89 10.747 19.087 11.536 18.292 12.329L13.114 17.478L10.793 19.792C10.351 20.231 9.767 20.861 9.273 21.198C8.532 21.697 7.664 21.975 6.772 22C6.597 22.002 6.448 21.99 6.276 21.975C2.523 21.627 0.647 17.073 3.177 14.223C3.446 13.921 3.765 13.628 4.052 13.342L5.667 11.734L10.407 7.007L13.104 4.315C13.906 3.514 14.578 2.691 15.68 2.298C16.254 2.094 16.639 2.028 17.235 2.004ZM6.954 21.222C7.666 21.184 8.351 20.94 8.927 20.521C9.369 20.198 9.936 19.576 10.34 19.182L13.481 16.068L18.055 11.503L19.477 10.088C19.726 9.842 20.039 9.557 20.269 9.295C21.49 7.906 21.548 5.621 20.351 4.197C19.491 3.175 18.383 2.664 17.042 2.765L17.021 2.766C16.345 2.83 15.713 3.02 15.151 3.417C14.811 3.656 14.517 3.977 14.222 4.271L13.115 5.376L9.277 9.205C8.116 10.373 6.948 11.535 5.775 12.692L4.441 14.011C4.309 14.141 4.162 14.297 4.026 14.423C1.524 16.746 3.012 20.946 6.379 21.223C6.578 21.239 6.754 21.243 6.954 21.222Z',
        true,
        false
      ),
      (
        'M12.163 7.789C12.481 7.737 12.908 7.861 13.171 8.04C13.329 8.148 13.559 8.403 13.698 8.545L14.412 9.257L15.322 10.164C15.746 10.584 16.154 10.886 16.261 11.503C16.328 11.89 16.237 12.287 16.009 12.606C15.909 12.746 15.537 13.1 15.4 13.238L14.057 14.567L13.151 15.466C12.744 15.869 12.521 16.166 11.932 16.265C11.07 16.341 10.726 15.864 10.174 15.307L9.151 14.275L8.472 13.587C8.154 13.263 7.925 13.065 7.837 12.602C7.771 12.257 7.815 11.766 8.028 11.478C8.209 11.231 8.498 10.972 8.716 10.755L9.83 9.646L10.847 8.629C11.313 8.163 11.484 7.903 12.163 7.789ZM11.799 15.563C11.893 15.55 12.02 15.539 12.09 15.475C12.264 15.316 12.437 15.139 12.603 14.973L13.642 13.939L14.85 12.749C15.046 12.556 15.273 12.346 15.452 12.14C15.557 12.02 15.585 11.813 15.56 11.655C15.541 11.534 15.492 11.419 15.417 11.322C15.312 11.186 15.131 11.02 15.004 10.893L14.291 10.179L13.313 9.199C13.061 8.947 12.688 8.46 12.304 8.499C11.841 8.556 11.617 8.889 11.304 9.204L10.317 10.187L9.186 11.312C9.005 11.491 8.813 11.669 8.64 11.861C8.475 12.044 8.467 12.476 8.612 12.676C8.745 12.835 8.935 13.013 9.086 13.164L9.995 14.074L10.907 14.996C11.21 15.302 11.34 15.544 11.799 15.563Z',
        true,
        false
      ),
      (
        'M16.679 4.44C16.972 4.396 17.245 4.598 17.289 4.891C17.332 5.184 17.129 5.457 16.836 5.499C16.544 5.541 16.273 5.34 16.229 5.048C16.186 4.756 16.387 4.484 16.679 4.44Z',
        true,
        false
      ),
      (
        'M7.117 18.227C7.306 18.191 7.5 18.26 7.624 18.407C7.749 18.554 7.785 18.756 7.719 18.937C7.652 19.118 7.494 19.249 7.304 19.281C7.015 19.33 6.74 19.136 6.689 18.847C6.637 18.558 6.828 18.281 7.117 18.227Z',
        true,
        false
      ),
      (
        'M16.968 8.288C17.254 8.223 17.539 8.401 17.605 8.686C17.671 8.972 17.494 9.257 17.208 9.324C16.922 9.391 16.636 9.213 16.569 8.926C16.503 8.64 16.682 8.354 16.968 8.288Z',
        true,
        false
      ),
      (
        'M6.773 14.419C6.959 14.375 7.155 14.435 7.285 14.576C7.415 14.717 7.459 14.916 7.4 15.099C7.342 15.281 7.189 15.418 7.002 15.457C6.717 15.515 6.438 15.334 6.375 15.05C6.313 14.766 6.49 14.485 6.773 14.419Z',
        true,
        false
      ),
      (
        'M5.107 16.133C5.296 16.096 5.491 16.164 5.616 16.312C5.741 16.46 5.775 16.664 5.706 16.845C5.636 17.025 5.474 17.154 5.283 17.18C4.998 17.22 4.733 17.026 4.686 16.743C4.638 16.459 4.824 16.189 5.107 16.133Z',
        true,
        false
      ),
      (
        'M8.79 16.508C9.078 16.449 9.359 16.633 9.418 16.921C9.478 17.209 9.293 17.49 9.005 17.549C8.718 17.608 8.437 17.423 8.378 17.136C8.319 16.849 8.503 16.568 8.79 16.508Z',
        true,
        false
      ),
      (
        'M14.97 6.19C15.258 6.134 15.538 6.323 15.593 6.612C15.648 6.901 15.457 7.18 15.167 7.234C14.88 7.287 14.603 7.098 14.549 6.81C14.494 6.523 14.682 6.246 14.97 6.19Z',
        true,
        false
      ),
      (
        'M18.681 6.563C18.971 6.516 19.245 6.715 19.29 7.006C19.334 7.297 19.133 7.569 18.841 7.611C18.553 7.653 18.285 7.455 18.241 7.167C18.197 6.879 18.393 6.61 18.681 6.563Z',
        true,
        false
      )
    ]
  ),
  // Phosphor stethoscope (เลือก = Bold)
  'วินิจฉัย': (
    [
      (
        'M20.625 15C20.625 15.222 20.559 15.44 20.435 15.625C20.312 15.81 20.136 15.954 19.931 16.039C19.725 16.125 19.499 16.147 19.281 16.103C19.062 16.06 18.862 15.953 18.705 15.795C18.547 15.638 18.44 15.438 18.397 15.219C18.353 15.001 18.375 14.775 18.461 14.569C18.546 14.364 18.69 14.188 18.875 14.065C19.06 13.941 19.278 13.875 19.5 13.875C19.697 13.875 19.891 13.927 20.062 14.026C20.234 14.124 20.376 14.266 20.474 14.438C20.573 14.609 20.625 14.803 20.625 15M20.198 18.683C20.089 19.387 19.815 20.055 19.398 20.633C18.98 21.21 18.432 21.68 17.798 22.005C17.164 22.329 16.462 22.499 15.75 22.5L13.5 22.5C12.71 22.499 11.935 22.291 11.251 21.896C10.567 21.501 9.999 20.933 9.604 20.249C9.209 19.565 9.001 18.79 9 18L9 14.202C8.039 14.081 7.122 13.729 6.327 13.177C5.532 12.625 4.882 11.888 4.433 11.03C3.985 10.172 3.75 9.218 3.75 8.25L3.75 3.75C3.75 3.618 3.785 3.489 3.85 3.375C3.916 3.261 4.011 3.166 4.125 3.1C4.239 3.035 4.368 3 4.5 3L6.75 3C6.908 3 7.063 3.05 7.191 3.143C7.319 3.236 7.414 3.368 7.463 3.518C7.512 3.669 7.512 3.831 7.463 3.982C7.414 4.132 7.319 4.264 7.191 4.357C7.063 4.45 6.908 4.5 6.75 4.5L5.25 4.5L5.25 8.25C5.25 9.047 5.461 9.829 5.863 10.517C6.264 11.206 6.841 11.775 7.535 12.167C8.228 12.56 9.013 12.761 9.81 12.75C12.258 12.718 14.25 10.664 14.25 8.172L14.25 4.5L12.75 4.5C12.592 4.5 12.437 4.45 12.309 4.357C12.181 4.264 12.086 4.132 12.037 3.982C11.988 3.831 11.988 3.669 12.037 3.518C12.086 3.368 12.181 3.236 12.309 3.143C12.437 3.05 12.592 3 12.75 3L15 3C15.132 3 15.261 3.035 15.375 3.1C15.489 3.166 15.584 3.261 15.65 3.375C15.715 3.489 15.75 3.618 15.75 3.75L15.75 8.172C15.75 11.251 13.45 13.824 10.5 14.201L10.5 18C10.5 18.527 10.639 19.044 10.902 19.5C11.165 19.956 11.544 20.335 12 20.598C12.456 20.861 12.973 21 13.5 21L15.75 21C16.202 20.999 16.648 20.897 17.054 20.7C17.461 20.503 17.818 20.217 18.099 19.863C18.38 19.51 18.577 19.097 18.677 18.656C17.955 18.494 17.298 18.122 16.787 17.587C16.276 17.053 15.935 16.378 15.806 15.65C15.677 14.922 15.767 14.171 16.063 13.494C16.36 12.816 16.85 12.242 17.473 11.842C18.095 11.442 18.822 11.236 19.561 11.248C20.301 11.26 21.02 11.491 21.629 11.911C22.237 12.331 22.708 12.922 22.982 13.609C23.256 14.296 23.321 15.049 23.168 15.773C23.015 16.496 22.651 17.159 22.123 17.676C21.595 18.194 20.925 18.544 20.198 18.682ZM21.75 15C21.75 14.555 21.618 14.12 21.371 13.75C21.124 13.38 20.772 13.092 20.361 12.921C19.95 12.751 19.497 12.706 19.061 12.793C18.625 12.88 18.224 13.094 17.909 13.409C17.594 13.724 17.38 14.125 17.293 14.561C17.206 14.997 17.251 15.45 17.421 15.861C17.592 16.272 17.88 16.624 18.25 16.871C18.62 17.118 19.055 17.25 19.5 17.25C19.895 17.25 20.283 17.146 20.625 16.949C20.967 16.751 21.251 16.467 21.449 16.125C21.646 15.783 21.75 15.395 21.75 15',
        true,
        false
      )
    ],
    [
      (
        'M23.25 15C23.25 14.209 23 13.439 22.537 12.799C22.073 12.159 21.418 11.681 20.667 11.435C19.916 11.189 19.106 11.187 18.353 11.429C17.6 11.671 16.943 12.144 16.476 12.782C16.008 13.419 15.754 14.189 15.75 14.979C15.746 15.77 15.992 16.541 16.452 17.184C16.913 17.826 17.565 18.307 18.315 18.557C18.231 18.945 18.059 19.31 17.814 19.622C17.568 19.935 17.255 20.187 16.897 20.361C16.54 20.535 16.147 20.625 15.75 20.625L13.5 20.625C13.039 20.625 12.587 20.504 12.188 20.273C11.788 20.043 11.457 19.712 11.227 19.312C10.996 18.913 10.875 18.461 10.875 18L10.875 14.522C13.85 13.98 16.125 11.326 16.125 8.172L16.125 3.75C16.125 3.553 16.073 3.359 15.974 3.188C15.876 3.016 15.734 2.874 15.562 2.776C15.391 2.677 15.197 2.625 15 2.625L12.75 2.625C12.512 2.625 12.281 2.7 12.089 2.84C11.897 2.979 11.753 3.176 11.68 3.402C11.607 3.628 11.607 3.872 11.68 4.098C11.753 4.324 11.897 4.521 12.089 4.66C12.281 4.8 12.512 4.875 12.75 4.875L13.875 4.875L13.875 8.172C13.875 10.46 12.05 12.346 9.805 12.375C9.075 12.385 8.355 12.2 7.719 11.841C7.084 11.481 6.555 10.959 6.187 10.329C5.819 9.698 5.625 8.98 5.625 8.25L5.625 4.875L6.75 4.875C6.988 4.875 7.219 4.8 7.411 4.66C7.603 4.521 7.747 4.324 7.82 4.098C7.893 3.872 7.893 3.628 7.82 3.402C7.747 3.176 7.603 2.979 7.411 2.84C7.219 2.7 6.988 2.625 6.75 2.625L4.5 2.625C4.303 2.625 4.109 2.677 3.938 2.776C3.766 2.874 3.624 3.016 3.526 3.187C3.427 3.359 3.375 3.553 3.375 3.75L3.375 8.25C3.375 9.241 3.606 10.219 4.05 11.106C4.495 11.992 5.139 12.763 5.933 13.356C6.727 13.95 7.649 14.35 8.625 14.525L8.625 18C8.626 18.855 8.852 19.696 9.28 20.436C9.708 21.177 10.323 21.792 11.064 22.22C11.804 22.648 12.645 22.874 13.5 22.875L15.75 22.875C16.539 22.874 17.316 22.682 18.014 22.315C18.712 21.948 19.311 21.418 19.76 20.769C20.208 20.12 20.492 19.372 20.588 18.589C21.099 18.433 21.57 18.171 21.971 17.818C22.372 17.466 22.694 17.033 22.914 16.547C23.135 16.061 23.249 15.534 23.25 15M19.5 16.5C19.203 16.5 18.913 16.412 18.667 16.247C18.42 16.082 18.228 15.848 18.114 15.574C18.001 15.3 17.971 14.998 18.029 14.707C18.087 14.416 18.23 14.149 18.439 13.939C18.649 13.73 18.916 13.587 19.207 13.529C19.498 13.471 19.8 13.501 20.074 13.614C20.348 13.728 20.582 13.92 20.747 14.167C20.912 14.413 21 14.703 21 15C21 15.263 20.931 15.522 20.799 15.75C20.667 15.978 20.478 16.167 20.25 16.299C20.022 16.431 19.763 16.5 19.5 16.5',
        true,
        false
      )
    ]
  ),
  // Phosphor list-plus (เลือก = Bold เส้นหนา ไม่ใช่ Fill กล่องทึบ)
  'สั่งการรักษา': (
    [
      (
        'M3 6C3 5.868 3.035 5.739 3.1 5.625C3.166 5.511 3.261 5.416 3.375 5.35C3.489 5.285 3.618 5.25 3.75 5.25L20.25 5.25C20.408 5.25 20.563 5.3 20.691 5.393C20.819 5.486 20.914 5.618 20.963 5.768C21.012 5.919 21.012 6.081 20.963 6.232C20.914 6.382 20.819 6.514 20.691 6.607C20.563 6.7 20.408 6.75 20.25 6.75L3.75 6.75C3.618 6.75 3.489 6.715 3.375 6.65C3.261 6.584 3.166 6.489 3.1 6.375C3.035 6.261 3 6.132 3 6M3.75 12.75L20.25 12.75C20.408 12.75 20.563 12.7 20.691 12.607C20.819 12.514 20.914 12.382 20.963 12.232C21.012 12.081 21.012 11.919 20.963 11.768C20.914 11.618 20.819 11.486 20.691 11.393C20.563 11.3 20.408 11.25 20.25 11.25L3.75 11.25C3.592 11.25 3.437 11.3 3.309 11.393C3.181 11.486 3.086 11.618 3.037 11.768C2.988 11.919 2.988 12.081 3.037 12.232C3.086 12.382 3.181 12.514 3.309 12.607C3.437 12.7 3.592 12.75 3.75 12.75M13.5 17.25L3.75 17.25C3.592 17.25 3.437 17.3 3.309 17.393C3.181 17.486 3.086 17.618 3.037 17.768C2.988 17.919 2.988 18.081 3.037 18.232C3.086 18.382 3.181 18.514 3.309 18.607C3.437 18.7 3.592 18.75 3.75 18.75L13.5 18.75C13.658 18.75 13.813 18.7 13.941 18.607C14.069 18.514 14.164 18.382 14.213 18.232C14.262 18.081 14.262 17.919 14.213 17.768C14.164 17.618 14.069 17.486 13.941 17.393C13.813 17.3 13.658 17.25 13.5 17.25M21.75 17.25L20.25 17.25L20.25 15.75C20.25 15.592 20.2 15.437 20.107 15.309C20.014 15.181 19.882 15.086 19.732 15.037C19.581 14.988 19.419 14.988 19.268 15.037C19.118 15.086 18.986 15.181 18.893 15.309C18.8 15.437 18.75 15.592 18.75 15.75L18.75 17.25L17.25 17.25C17.092 17.25 16.937 17.3 16.809 17.393C16.681 17.486 16.586 17.618 16.537 17.768C16.488 17.919 16.488 18.081 16.537 18.232C16.586 18.382 16.681 18.514 16.809 18.607C16.937 18.7 17.092 18.75 17.25 18.75L18.75 18.75L18.75 20.25C18.75 20.408 18.8 20.563 18.893 20.691C18.986 20.819 19.118 20.914 19.268 20.963C19.419 21.012 19.581 21.012 19.732 20.963C19.882 20.914 20.014 20.819 20.107 20.691C20.2 20.563 20.25 20.408 20.25 20.25L20.25 18.75L21.75 18.75C21.908 18.75 22.063 18.7 22.191 18.607C22.319 18.514 22.414 18.382 22.463 18.232C22.512 18.081 22.512 17.919 22.463 17.768C22.414 17.618 22.319 17.486 22.191 17.393C22.063 17.3 21.908 17.25 21.75 17.25',
        true,
        false
      )
    ],
    [
      (
        'M2.625 6C2.625 5.803 2.677 5.609 2.776 5.438C2.874 5.266 3.016 5.124 3.187 5.026C3.359 4.927 3.553 4.875 3.75 4.875L20.25 4.875C20.488 4.875 20.719 4.95 20.911 5.09C21.103 5.229 21.247 5.426 21.32 5.652C21.393 5.878 21.393 6.122 21.32 6.348C21.247 6.574 21.103 6.771 20.911 6.91C20.719 7.05 20.488 7.125 20.25 7.125L3.75 7.125C3.553 7.125 3.359 7.073 3.188 6.974C3.016 6.876 2.874 6.734 2.776 6.562C2.677 6.391 2.625 6.197 2.625 6M3.75 13.125L20.25 13.125C20.488 13.125 20.719 13.05 20.911 12.91C21.103 12.771 21.247 12.574 21.32 12.348C21.393 12.122 21.393 11.878 21.32 11.652C21.247 11.426 21.103 11.229 20.911 11.09C20.719 10.95 20.488 10.875 20.25 10.875L3.75 10.875C3.512 10.875 3.281 10.95 3.089 11.09C2.897 11.229 2.753 11.426 2.68 11.652C2.607 11.878 2.607 12.122 2.68 12.348C2.753 12.574 2.897 12.771 3.089 12.91C3.281 13.05 3.512 13.125 3.75 13.125M13.5 16.875L3.75 16.875C3.512 16.875 3.281 16.95 3.089 17.09C2.897 17.229 2.753 17.426 2.68 17.652C2.607 17.878 2.607 18.122 2.68 18.348C2.753 18.574 2.897 18.771 3.089 18.91C3.281 19.05 3.512 19.125 3.75 19.125L13.5 19.125C13.738 19.125 13.969 19.05 14.161 18.91C14.353 18.771 14.497 18.574 14.57 18.348C14.643 18.122 14.643 17.878 14.57 17.652C14.497 17.426 14.353 17.229 14.161 17.09C13.969 16.95 13.738 16.875 13.5 16.875M21.75 16.875L20.625 16.875L20.625 15.75C20.625 15.512 20.55 15.281 20.41 15.089C20.271 14.897 20.074 14.753 19.848 14.68C19.622 14.607 19.378 14.607 19.152 14.68C18.926 14.753 18.729 14.897 18.59 15.089C18.45 15.281 18.375 15.512 18.375 15.75L18.375 16.875L17.25 16.875C17.012 16.875 16.781 16.95 16.589 17.09C16.397 17.229 16.253 17.426 16.18 17.652C16.107 17.878 16.107 18.122 16.18 18.348C16.253 18.574 16.397 18.771 16.589 18.91C16.781 19.05 17.012 19.125 17.25 19.125L18.375 19.125L18.375 20.25C18.375 20.488 18.45 20.719 18.59 20.911C18.729 21.103 18.926 21.247 19.152 21.32C19.378 21.393 19.622 21.393 19.848 21.32C20.074 21.247 20.271 21.103 20.41 20.911C20.55 20.719 20.625 20.488 20.625 20.25L20.625 19.125L21.75 19.125C21.988 19.125 22.219 19.05 22.411 18.91C22.603 18.771 22.747 18.574 22.82 18.348C22.893 18.122 22.893 17.878 22.82 17.652C22.747 17.426 22.603 17.229 22.411 17.09C22.219 16.95 21.988 16.875 21.75 16.875',
        true,
        false
      )
    ]
  ),
  'จำหน่าย': (
    [
      (
        'M11.25 20.25C11.25 20.382 11.215 20.511 11.15 20.625C11.084 20.739 10.989 20.834 10.875 20.9C10.761 20.965 10.632 21 10.5 21L4.5 21C4.368 21 4.239 20.965 4.125 20.9C4.011 20.834 3.916 20.739 3.85 20.625C3.785 20.511 3.75 20.382 3.75 20.25L3.75 3.75C3.75 3.618 3.785 3.489 3.85 3.375C3.916 3.261 4.011 3.166 4.125 3.1C4.239 3.035 4.368 3 4.5 3L10.5 3C10.658 3 10.813 3.05 10.941 3.143C11.069 3.236 11.164 3.368 11.213 3.518C11.262 3.669 11.262 3.831 11.213 3.982C11.164 4.132 11.069 4.264 10.941 4.357C10.813 4.45 10.658 4.5 10.5 4.5L5.25 4.5L5.25 19.5L10.5 19.5C10.632 19.5 10.761 19.535 10.875 19.6C10.989 19.666 11.084 19.761 11.15 19.875C11.215 19.989 11.25 20.118 11.25 20.25M21.531 11.469L17.781 7.719C17.669 7.607 17.524 7.534 17.367 7.509C17.211 7.484 17.05 7.509 16.909 7.581C16.768 7.653 16.653 7.768 16.581 7.909C16.509 8.05 16.484 8.211 16.509 8.367C16.534 8.524 16.607 8.669 16.719 8.781L19.19 11.25L10.5 11.25C10.342 11.25 10.187 11.3 10.059 11.393C9.931 11.486 9.836 11.618 9.787 11.768C9.738 11.919 9.738 12.081 9.787 12.232C9.836 12.382 9.931 12.514 10.059 12.607C10.187 12.7 10.342 12.75 10.5 12.75L19.19 12.75L16.719 15.219C16.607 15.331 16.534 15.476 16.509 15.633C16.484 15.789 16.509 15.95 16.581 16.091C16.653 16.232 16.768 16.347 16.909 16.419C17.05 16.491 17.211 16.516 17.367 16.491C17.524 16.466 17.669 16.393 17.781 16.281L21.531 12.531C21.624 12.438 21.691 12.321 21.725 12.194C21.759 12.067 21.759 11.933 21.725 11.806C21.691 11.679 21.624 11.562 21.531 11.469',
        true,
        false
      )
    ],
    [
      (
        'M11.25 20.25C11.25 20.382 11.215 20.511 11.15 20.625C11.084 20.739 10.989 20.834 10.875 20.9C10.761 20.965 10.632 21 10.5 21L4.5 21C4.368 21 4.239 20.965 4.125 20.9C4.011 20.834 3.916 20.739 3.85 20.625C3.785 20.511 3.75 20.382 3.75 20.25L3.75 3.75C3.75 3.618 3.785 3.489 3.85 3.375C3.916 3.261 4.011 3.166 4.125 3.1C4.239 3.035 4.368 3 4.5 3L10.5 3C10.658 3 10.813 3.05 10.941 3.143C11.069 3.236 11.164 3.368 11.213 3.518C11.262 3.669 11.262 3.831 11.213 3.982C11.164 4.132 11.069 4.264 10.941 4.357C10.813 4.45 10.658 4.5 10.5 4.5L5.25 4.5L5.25 19.5L10.5 19.5C10.632 19.5 10.761 19.535 10.875 19.6C10.989 19.666 11.084 19.761 11.15 19.875C11.215 19.989 11.25 20.118 11.25 20.25M21.531 11.469L17.781 7.719C17.676 7.614 17.542 7.543 17.396 7.514C17.251 7.485 17.1 7.5 16.963 7.557C16.826 7.613 16.709 7.71 16.626 7.833C16.544 7.956 16.5 8.102 16.5 8.25L16.5 11.25L10.5 11.25C10.342 11.25 10.187 11.3 10.059 11.393C9.931 11.486 9.836 11.618 9.787 11.768C9.738 11.919 9.738 12.081 9.787 12.232C9.836 12.382 9.931 12.514 10.059 12.607C10.187 12.7 10.342 12.75 10.5 12.75L16.5 12.75L16.5 15.75C16.5 15.898 16.544 16.044 16.626 16.167C16.709 16.29 16.826 16.387 16.963 16.443C17.1 16.5 17.251 16.515 17.396 16.486C17.542 16.457 17.676 16.386 17.781 16.281L21.531 12.531C21.624 12.438 21.691 12.321 21.725 12.194C21.759 12.067 21.759 11.933 21.725 11.806C21.691 11.679 21.624 11.562 21.531 11.469',
        true,
        false
      )
    ]
  ),
  'สัญญาณชีพ': (
    [
      (
        'M6.75 13.5L3 13.5C2.842 13.5 2.687 13.45 2.559 13.357C2.431 13.264 2.336 13.132 2.287 12.982C2.238 12.831 2.238 12.669 2.287 12.518C2.336 12.368 2.431 12.236 2.559 12.143C2.687 12.05 2.842 12 3 12L6.349 12L7.626 10.084C7.694 9.981 7.787 9.897 7.896 9.838C8.005 9.78 8.126 9.749 8.25 9.749C8.374 9.749 8.495 9.78 8.604 9.838C8.713 9.897 8.806 9.981 8.874 10.084L11.25 13.646L12.126 12.334C12.194 12.231 12.287 12.147 12.396 12.089C12.505 12.03 12.626 12 12.75 12L15 12C15.158 12 15.313 12.05 15.441 12.143C15.569 12.236 15.664 12.368 15.713 12.518C15.762 12.669 15.762 12.831 15.713 12.982C15.664 13.132 15.569 13.264 15.441 13.357C15.313 13.45 15.158 13.5 15 13.5L13.151 13.5L11.874 15.416C11.806 15.519 11.713 15.603 11.604 15.662C11.495 15.72 11.374 15.751 11.25 15.751C11.126 15.751 11.005 15.72 10.896 15.662C10.787 15.603 10.694 15.519 10.626 15.416L8.25 11.852L7.374 13.164C7.306 13.267 7.213 13.352 7.104 13.411C6.995 13.469 6.874 13.5 6.75 13.5M16.688 3.75C14.752 3.75 13.057 4.583 12 5.99C10.943 4.583 9.248 3.75 7.312 3.75C6.293 3.751 5.291 4.02 4.408 4.531C3.525 5.041 2.791 5.775 2.281 6.658C1.77 7.541 1.501 8.543 1.5 9.562L1.5 9.773C1.505 9.932 1.56 10.085 1.657 10.21C1.754 10.335 1.888 10.426 2.041 10.471C2.193 10.515 2.355 10.51 2.504 10.456C2.653 10.402 2.781 10.303 2.871 10.172C2.96 10.041 3.005 9.885 3 9.727L3 9.562C3.001 8.806 3.201 8.063 3.579 7.407C3.958 6.752 4.502 6.208 5.157 5.829C5.813 5.451 6.556 5.251 7.312 5.25C9.136 5.25 10.667 6.221 11.306 7.781C11.363 7.919 11.459 8.036 11.582 8.119C11.706 8.202 11.851 8.246 12 8.246C12.149 8.246 12.294 8.202 12.418 8.119C12.541 8.036 12.637 7.919 12.694 7.781C13.333 6.218 14.864 5.25 16.688 5.25C17.444 5.251 18.187 5.451 18.843 5.829C19.498 6.208 20.042 6.752 20.421 7.407C20.799 8.063 20.999 8.806 21 9.562C21 14.588 13.71 19.139 12 20.138C10.985 19.546 8.003 17.7 5.749 15.243C5.66 15.146 5.547 15.074 5.421 15.034C5.295 14.995 5.162 14.989 5.033 15.017C4.904 15.046 4.786 15.108 4.688 15.197C4.591 15.286 4.519 15.399 4.48 15.525C4.44 15.65 4.434 15.784 4.463 15.913C4.492 16.041 4.553 16.16 4.643 16.257C7.565 19.445 11.48 21.571 11.645 21.66C11.754 21.719 11.876 21.75 12 21.75C12.124 21.75 12.246 21.719 12.355 21.66C12.77 21.437 22.5 16.125 22.5 9.562C22.499 8.543 22.23 7.541 21.719 6.658C21.209 5.775 20.475 5.041 19.592 4.531C18.709 4.02 17.707 3.751 16.688 3.75',
        true,
        false
      )
    ],
    [
      (
        'M22.5 9.562C22.5 16.125 12.77 21.437 12.355 21.656C12.246 21.715 12.124 21.746 12 21.746C11.876 21.746 11.754 21.715 11.645 21.656C11.331 21.487 5.687 18.404 2.956 14.073C2.921 14.016 2.901 13.951 2.9 13.884C2.898 13.817 2.914 13.751 2.947 13.693C2.979 13.635 3.026 13.586 3.084 13.552C3.141 13.518 3.207 13.5 3.274 13.5L6.75 13.5C6.874 13.5 6.995 13.47 7.104 13.411C7.213 13.353 7.306 13.269 7.374 13.166L8.25 11.854L10.626 15.416C10.686 15.507 10.765 15.583 10.858 15.64C10.951 15.697 11.055 15.733 11.163 15.745C11.271 15.758 11.381 15.747 11.484 15.712C11.566 15.685 11.643 15.643 11.712 15.59C11.78 15.537 11.839 15.472 11.886 15.399L13.151 13.5L15 13.5C15.137 13.5 15.272 13.463 15.39 13.392C15.508 13.32 15.603 13.218 15.667 13.096C15.73 12.975 15.759 12.837 15.75 12.7C15.739 12.573 15.696 12.45 15.625 12.343C15.554 12.236 15.458 12.149 15.345 12.089C15.231 12.029 15.105 11.998 14.977 12L12.75 12C12.626 12 12.505 12.03 12.396 12.089C12.287 12.147 12.194 12.231 12.126 12.334L11.25 13.646L8.874 10.084C8.814 9.993 8.734 9.917 8.642 9.86C8.549 9.803 8.444 9.767 8.336 9.754C8.228 9.742 8.118 9.753 8.015 9.788C7.933 9.815 7.856 9.857 7.788 9.91C7.72 9.964 7.661 10.028 7.614 10.101L6.349 12L2.206 12C2.153 12 2.1 11.989 2.052 11.967C2.003 11.946 1.96 11.914 1.924 11.874C1.889 11.834 1.863 11.787 1.847 11.737C1.621 11.034 1.504 10.301 1.5 9.562C1.501 8.543 1.77 7.541 2.281 6.658C2.791 5.775 3.525 5.041 4.408 4.531C5.291 4.02 6.293 3.751 7.312 3.75C9.248 3.75 10.943 4.583 12 5.99C13.057 4.583 14.752 3.75 16.688 3.75C17.707 3.751 18.709 4.02 19.592 4.531C20.475 5.041 21.209 5.775 21.719 6.658C22.23 7.541 22.499 8.543 22.5 9.562',
        true,
        false
      )
    ]
  ),
  'ความรุนแรง AIS': (
    [
      (
        'M11.25 12.75L11.25 7.5C11.25 7.342 11.3 7.187 11.393 7.059C11.486 6.931 11.618 6.836 11.768 6.787C11.919 6.738 12.081 6.738 12.232 6.787C12.382 6.836 12.514 6.931 12.607 7.059C12.7 7.187 12.75 7.342 12.75 7.5L12.75 12.75C12.75 12.908 12.7 13.063 12.607 13.191C12.514 13.319 12.382 13.414 12.232 13.463C12.081 13.512 11.919 13.512 11.768 13.463C11.618 13.414 11.486 13.319 11.393 13.191C11.3 13.063 11.25 12.908 11.25 12.75M21.75 8.583L21.75 15.417C21.751 15.614 21.712 15.809 21.637 15.991C21.561 16.174 21.45 16.339 21.31 16.477L16.477 21.31C16.339 21.45 16.174 21.561 15.991 21.637C15.809 21.712 15.614 21.751 15.417 21.75L8.583 21.75C8.386 21.751 8.191 21.712 8.009 21.637C7.826 21.561 7.661 21.45 7.522 21.31L2.69 16.477C2.55 16.339 2.439 16.174 2.363 15.991C2.288 15.809 2.249 15.614 2.25 15.417L2.25 8.583C2.249 8.386 2.288 8.191 2.363 8.009C2.439 7.826 2.55 7.661 2.69 7.522L7.522 2.69C7.661 2.55 7.826 2.439 8.009 2.363C8.191 2.288 8.386 2.249 8.583 2.25L15.417 2.25C15.614 2.249 15.809 2.288 15.991 2.363C16.174 2.439 16.339 2.55 16.477 2.69L21.31 7.522C21.45 7.661 21.561 7.826 21.637 8.009C21.712 8.191 21.751 8.386 21.75 8.583M20.25 8.583L15.417 3.75L8.583 3.75L3.75 8.583L3.75 15.417L8.583 20.25L15.417 20.25L20.25 15.417ZM12 15C11.778 15 11.56 15.066 11.375 15.19C11.19 15.313 11.046 15.489 10.961 15.694C10.875 15.9 10.853 16.126 10.897 16.344C10.94 16.563 11.047 16.763 11.205 16.92C11.362 17.078 11.562 17.185 11.781 17.228C11.999 17.272 12.225 17.25 12.431 17.164C12.636 17.079 12.812 16.935 12.935 16.75C13.059 16.565 13.125 16.347 13.125 16.125C13.125 15.928 13.073 15.734 12.974 15.562C12.876 15.391 12.734 15.249 12.562 15.151C12.391 15.052 12.197 15 12 15',
        true,
        false
      )
    ],
    [
      (
        'M21.31 7.522L16.478 2.69C16.339 2.551 16.173 2.441 15.991 2.365C15.809 2.29 15.614 2.251 15.417 2.25L8.583 2.25C8.386 2.251 8.191 2.29 8.009 2.365C7.827 2.441 7.661 2.551 7.522 2.69L2.69 7.522C2.551 7.661 2.441 7.827 2.365 8.009C2.29 8.191 2.251 8.386 2.25 8.583L2.25 15.417C2.251 15.614 2.29 15.809 2.365 15.991C2.441 16.173 2.551 16.339 2.69 16.478L7.522 21.31C7.661 21.449 7.827 21.559 8.009 21.635C8.191 21.71 8.386 21.749 8.583 21.75L15.417 21.75C15.614 21.749 15.809 21.71 15.991 21.635C16.173 21.559 16.339 21.449 16.478 21.31L21.31 16.478C21.449 16.339 21.559 16.173 21.635 15.991C21.71 15.809 21.749 15.614 21.75 15.417L21.75 8.583C21.749 8.386 21.71 8.191 21.635 8.009C21.559 7.827 21.449 7.661 21.31 7.522M11.25 7.5C11.25 7.342 11.3 7.187 11.393 7.059C11.486 6.931 11.618 6.836 11.768 6.787C11.919 6.738 12.081 6.738 12.232 6.787C12.382 6.836 12.514 6.931 12.607 7.059C12.7 7.187 12.75 7.342 12.75 7.5L12.75 12.75C12.75 12.908 12.7 13.063 12.607 13.191C12.514 13.319 12.382 13.414 12.232 13.463C12.081 13.512 11.919 13.512 11.768 13.463C11.618 13.414 11.486 13.319 11.393 13.191C11.3 13.063 11.25 12.908 11.25 12.75ZM12 17.25C11.778 17.25 11.56 17.184 11.375 17.06C11.19 16.937 11.046 16.761 10.961 16.556C10.875 16.35 10.853 16.124 10.897 15.906C10.94 15.687 11.047 15.487 11.205 15.33C11.362 15.172 11.562 15.065 11.781 15.022C11.999 14.978 12.225 15 12.431 15.086C12.636 15.171 12.812 15.315 12.935 15.5C13.059 15.685 13.125 15.903 13.125 16.125C13.125 16.322 13.073 16.516 12.974 16.688C12.876 16.859 12.734 17.001 12.562 17.099C12.391 17.198 12.197 17.25 12 17.25',
        true,
        false
      )
    ]
  ),
  'รับคำสั่งแพทย์': (
    [
      (
        'M21 12C21 12.132 20.965 12.261 20.9 12.375C20.834 12.489 20.739 12.584 20.625 12.65C20.511 12.715 20.382 12.75 20.25 12.75L12 12.75C11.842 12.75 11.687 12.7 11.559 12.607C11.431 12.514 11.336 12.382 11.287 12.232C11.238 12.081 11.238 11.919 11.287 11.768C11.336 11.618 11.431 11.486 11.559 11.393C11.687 11.3 11.842 11.25 12 11.25L20.25 11.25C20.382 11.25 20.511 11.285 20.625 11.35C20.739 11.416 20.834 11.511 20.9 11.625C20.965 11.739 21 11.868 21 12M12 6.75L20.25 6.75C20.408 6.75 20.563 6.7 20.691 6.607C20.819 6.514 20.914 6.382 20.963 6.232C21.012 6.081 21.012 5.919 20.963 5.768C20.914 5.618 20.819 5.486 20.691 5.393C20.563 5.3 20.408 5.25 20.25 5.25L12 5.25C11.842 5.25 11.687 5.3 11.559 5.393C11.431 5.486 11.336 5.618 11.287 5.768C11.238 5.919 11.238 6.081 11.287 6.232C11.336 6.382 11.431 6.514 11.559 6.607C11.687 6.7 11.842 6.75 12 6.75M20.25 17.25L12 17.25C11.842 17.25 11.687 17.3 11.559 17.393C11.431 17.486 11.336 17.618 11.287 17.768C11.238 17.919 11.238 18.081 11.287 18.232C11.336 18.382 11.431 18.514 11.559 18.607C11.687 18.7 11.842 18.75 12 18.75L20.25 18.75C20.408 18.75 20.563 18.7 20.691 18.607C20.819 18.514 20.914 18.382 20.963 18.232C21.012 18.081 21.012 17.919 20.963 17.768C20.914 17.618 20.819 17.486 20.691 17.393C20.563 17.3 20.408 17.25 20.25 17.25M7.719 3.969L5.25 6.44L4.281 5.469C4.169 5.357 4.024 5.284 3.867 5.259C3.711 5.234 3.55 5.259 3.409 5.331C3.268 5.403 3.153 5.518 3.081 5.659C3.009 5.8 2.984 5.961 3.009 6.117C3.034 6.274 3.107 6.419 3.219 6.531L4.719 8.031C4.812 8.124 4.929 8.191 5.056 8.225C5.183 8.259 5.317 8.259 5.444 8.225C5.571 8.191 5.688 8.124 5.781 8.031L8.781 5.031C8.893 4.919 8.966 4.774 8.991 4.617C9.016 4.461 8.991 4.3 8.919 4.159C8.847 4.018 8.732 3.903 8.591 3.831C8.45 3.759 8.289 3.734 8.133 3.759C7.976 3.784 7.831 3.857 7.719 3.969M7.719 9.969L5.25 12.44L4.281 11.469C4.169 11.357 4.024 11.284 3.867 11.259C3.711 11.234 3.55 11.259 3.409 11.331C3.268 11.403 3.153 11.518 3.081 11.659C3.009 11.8 2.984 11.961 3.009 12.117C3.034 12.274 3.107 12.419 3.219 12.531L4.719 14.031C4.812 14.124 4.929 14.191 5.056 14.225C5.183 14.259 5.317 14.259 5.444 14.225C5.571 14.191 5.688 14.124 5.781 14.031L8.781 11.031C8.893 10.919 8.966 10.774 8.991 10.617C9.016 10.461 8.991 10.3 8.919 10.159C8.847 10.018 8.732 9.903 8.591 9.831C8.45 9.759 8.289 9.734 8.133 9.759C7.976 9.784 7.831 9.857 7.719 9.969M7.719 15.969L5.25 18.44L4.281 17.469C4.169 17.357 4.024 17.284 3.867 17.259C3.711 17.234 3.55 17.259 3.409 17.331C3.268 17.403 3.153 17.518 3.081 17.659C3.009 17.8 2.984 17.961 3.009 18.117C3.034 18.274 3.107 18.419 3.219 18.531L4.719 20.031C4.812 20.124 4.929 20.191 5.056 20.225C5.183 20.259 5.317 20.259 5.444 20.225C5.571 20.191 5.688 20.124 5.781 20.031L8.781 17.031C8.893 16.919 8.966 16.774 8.991 16.617C9.016 16.461 8.991 16.3 8.919 16.159C8.847 16.018 8.732 15.903 8.591 15.831C8.45 15.759 8.289 15.734 8.133 15.759C7.976 15.784 7.831 15.857 7.719 15.969',
        true,
        false
      )
    ],
    [
      (
        'M19.5 3L4.5 3C4.237 3 3.978 3.069 3.75 3.201C3.522 3.333 3.333 3.522 3.201 3.75C3.069 3.978 3 4.237 3 4.5L3 19.5C3 19.763 3.069 20.022 3.201 20.25C3.333 20.478 3.522 20.667 3.75 20.799C3.978 20.931 4.237 21 4.5 21L19.5 21C19.763 21 20.022 20.931 20.25 20.799C20.478 20.667 20.667 20.478 20.799 20.25C20.931 20.022 21 19.763 21 19.5L21 4.5C21 4.237 20.931 3.978 20.799 3.75C20.667 3.522 20.478 3.333 20.25 3.201C20.022 3.069 19.763 3 19.5 3M11.031 14.031L8.031 17.031C7.938 17.124 7.821 17.191 7.694 17.225C7.567 17.259 7.433 17.259 7.306 17.225C7.179 17.191 7.062 17.124 6.969 17.031L5.469 15.531C5.357 15.419 5.284 15.274 5.259 15.117C5.234 14.961 5.259 14.8 5.331 14.659C5.403 14.518 5.518 14.403 5.659 14.331C5.8 14.259 5.961 14.234 6.117 14.259C6.274 14.284 6.419 14.357 6.531 14.469L7.5 15.44L9.969 12.969C10.081 12.857 10.226 12.784 10.383 12.759C10.539 12.734 10.7 12.759 10.841 12.831C10.982 12.903 11.097 13.018 11.169 13.159C11.241 13.3 11.266 13.461 11.241 13.617C11.216 13.774 11.143 13.919 11.031 14.031M11.031 8.031L8.031 11.031C7.938 11.124 7.821 11.191 7.694 11.225C7.567 11.259 7.433 11.259 7.306 11.225C7.179 11.191 7.062 11.124 6.969 11.031L5.469 9.531C5.357 9.419 5.284 9.274 5.259 9.117C5.234 8.961 5.259 8.8 5.331 8.659C5.403 8.518 5.518 8.403 5.659 8.331C5.8 8.259 5.961 8.234 6.117 8.259C6.274 8.284 6.419 8.357 6.531 8.469L7.5 9.44L9.969 6.969C10.081 6.857 10.226 6.784 10.383 6.759C10.539 6.734 10.7 6.759 10.841 6.831C10.982 6.903 11.097 7.018 11.169 7.159C11.241 7.3 11.266 7.461 11.241 7.617C11.216 7.774 11.143 7.919 11.031 8.031M18 15.75L13.5 15.75C13.342 15.75 13.187 15.7 13.059 15.607C12.931 15.514 12.836 15.382 12.787 15.232C12.738 15.081 12.738 14.919 12.787 14.768C12.836 14.618 12.931 14.486 13.059 14.393C13.187 14.3 13.342 14.25 13.5 14.25L18 14.25C18.158 14.25 18.313 14.3 18.441 14.393C18.569 14.486 18.664 14.618 18.713 14.768C18.762 14.919 18.762 15.081 18.713 15.232C18.664 15.382 18.569 15.514 18.441 15.607C18.313 15.7 18.158 15.75 18 15.75M18 9.75L13.5 9.75C13.342 9.75 13.187 9.7 13.059 9.607C12.931 9.514 12.836 9.382 12.787 9.232C12.738 9.081 12.738 8.919 12.787 8.768C12.836 8.618 12.931 8.486 13.059 8.393C13.187 8.3 13.342 8.25 13.5 8.25L18 8.25C18.158 8.25 18.313 8.3 18.441 8.393C18.569 8.486 18.664 8.618 18.713 8.768C18.762 8.919 18.762 9.081 18.713 9.232C18.664 9.382 18.569 9.514 18.441 9.607C18.313 9.7 18.158 9.75 18 9.75',
        true,
        false
      )
    ]
  ),
  'สังเกตอาการ': (
    [
      (
        'M23.185 11.696C23.152 11.622 22.358 9.861 20.593 8.095C18.241 5.743 15.27 4.5 12 4.5C8.73 4.5 5.759 5.743 3.407 8.095C1.642 9.861 0.844 11.625 0.815 11.696C0.772 11.792 0.75 11.896 0.75 12.001C0.75 12.106 0.772 12.21 0.815 12.306C0.847 12.38 1.642 14.14 3.407 15.906C5.759 18.257 8.73 19.5 12 19.5C15.27 19.5 18.241 18.257 20.593 15.906C22.358 14.14 23.152 12.38 23.185 12.306C23.228 12.21 23.25 12.106 23.25 12.001C23.25 11.896 23.228 11.792 23.185 11.696M12 18C9.114 18 6.593 16.951 4.507 14.883C3.65 14.031 2.922 13.06 2.344 12C2.922 10.94 3.65 9.969 4.507 9.117C6.593 7.049 9.114 6 12 6C14.886 6 17.407 7.049 19.493 9.117C20.351 9.968 21.081 10.939 21.661 12C20.985 13.262 18.04 18 12 18M12 7.5C11.11 7.5 10.24 7.764 9.5 8.258C8.76 8.753 8.183 9.456 7.843 10.278C7.502 11.1 7.413 12.005 7.586 12.878C7.76 13.751 8.189 14.553 8.818 15.182C9.447 15.811 10.249 16.24 11.122 16.414C11.995 16.587 12.9 16.498 13.722 16.157C14.544 15.817 15.247 15.24 15.742 14.5C16.236 13.76 16.5 12.89 16.5 12C16.499 11.21 16.291 10.435 15.896 9.751C15.501 9.067 14.933 8.499 14.249 8.104C13.565 7.709 12.79 7.501 12 7.5M12 15C11.407 15 10.827 14.824 10.333 14.494C9.84 14.165 9.455 13.696 9.228 13.148C9.001 12.6 8.942 11.997 9.058 11.415C9.173 10.833 9.459 10.298 9.879 9.879C10.298 9.459 10.833 9.173 11.415 9.058C11.997 8.942 12.6 9.001 13.148 9.228C13.696 9.455 14.165 9.84 14.494 10.333C14.824 10.827 15 11.407 15 12C15 12.527 14.861 13.044 14.598 13.5C14.335 13.956 13.956 14.335 13.5 14.598C13.044 14.861 12.527 15 12 15',
        true,
        false
      )
    ],
    [
      (
        'M23.185 11.696C23.152 11.622 22.358 9.861 20.593 8.095C18.241 5.743 15.27 4.5 12 4.5C8.73 4.5 5.759 5.743 3.407 8.095C1.642 9.861 0.844 11.625 0.815 11.696C0.772 11.792 0.75 11.896 0.75 12.001C0.75 12.106 0.772 12.21 0.815 12.306C0.847 12.38 1.642 14.14 3.407 15.906C5.759 18.257 8.73 19.5 12 19.5C15.27 19.5 18.241 18.257 20.593 15.906C22.358 14.14 23.152 12.38 23.185 12.306C23.228 12.21 23.25 12.106 23.25 12.001C23.25 11.896 23.228 11.792 23.185 11.696M12 15.75C11.258 15.75 10.533 15.53 9.917 15.118C9.3 14.706 8.819 14.12 8.535 13.435C8.252 12.75 8.177 11.996 8.322 11.268C8.467 10.541 8.824 9.873 9.348 9.348C9.873 8.824 10.541 8.467 11.268 8.322C11.996 8.177 12.75 8.252 13.435 8.535C14.12 8.819 14.706 9.3 15.118 9.917C15.53 10.533 15.75 11.258 15.75 12C15.75 12.658 15.577 13.305 15.248 13.875C14.918 14.445 14.445 14.918 13.875 15.248C13.305 15.577 12.658 15.75 12 15.75',
        true,
        false
      )
    ]
  ),
  'การพยาบาล': (
    [
      (
        'M21.593 13.224C21.348 13.035 21.067 12.898 20.767 12.821C20.467 12.744 20.155 12.729 19.849 12.777C21.609 11 22.5 9.232 22.5 7.5C22.5 5.018 20.504 3 18.051 3C17.4 2.996 16.756 3.134 16.164 3.406C15.572 3.677 15.047 4.074 14.625 4.57C14.203 4.074 13.678 3.677 13.086 3.406C12.494 3.134 11.85 2.996 11.199 3C8.746 3 6.75 5.018 6.75 7.5C6.75 8.531 7.054 9.533 7.693 10.594C7.17 10.726 6.692 10.999 6.31 11.381L4.19 13.5L1.5 13.5C1.237 13.5 0.978 13.569 0.75 13.701C0.522 13.833 0.333 14.022 0.201 14.25C0.069 14.478 0 14.737 0 15L0 18.75C0 19.013 0.069 19.272 0.201 19.5C0.333 19.728 0.522 19.917 0.75 20.049C0.978 20.181 1.237 20.25 1.5 20.25L11.25 20.25C11.311 20.25 11.372 20.242 11.432 20.227L17.432 18.727C17.47 18.718 17.507 18.706 17.543 18.69L21.188 17.139L21.229 17.121C21.579 16.946 21.879 16.684 22.1 16.361C22.322 16.038 22.457 15.664 22.494 15.275C22.531 14.885 22.468 14.492 22.311 14.133C22.154 13.775 21.908 13.462 21.597 13.224ZM11.199 4.5C11.78 4.491 12.351 4.656 12.837 4.974C13.324 5.291 13.705 5.746 13.931 6.281C13.988 6.419 14.084 6.536 14.207 6.619C14.331 6.702 14.476 6.746 14.625 6.746C14.774 6.746 14.919 6.702 15.043 6.619C15.166 6.536 15.262 6.419 15.319 6.281C15.545 5.746 15.926 5.291 16.413 4.974C16.899 4.656 17.47 4.491 18.051 4.5C19.649 4.5 21 5.873 21 7.5C21 9.329 19.52 11.398 16.719 13.491L15.68 13.73C15.802 13.214 15.765 12.673 15.574 12.179C15.383 11.685 15.047 11.26 14.61 10.96C14.173 10.66 13.655 10.5 13.125 10.5L9.439 10.5C8.63 9.409 8.25 8.449 8.25 7.5C8.25 5.873 9.601 4.5 11.199 4.5M1.5 15L3.75 15L3.75 18.75L1.5 18.75ZM20.572 15.77L17.009 17.287L11.156 18.75L5.25 18.75L5.25 14.56L7.372 12.44C7.51 12.3 7.676 12.189 7.858 12.113C8.04 12.038 8.235 11.999 8.432 12L13.125 12C13.363 12 13.594 12.075 13.786 12.215C13.978 12.354 14.122 12.551 14.195 12.777C14.268 13.003 14.268 13.247 14.195 13.473C14.122 13.699 13.978 13.896 13.786 14.035C13.594 14.175 13.363 14.25 13.125 14.25L10.5 14.25C10.342 14.25 10.187 14.3 10.059 14.393C9.931 14.486 9.836 14.618 9.787 14.768C9.738 14.919 9.738 15.081 9.787 15.232C9.836 15.382 9.931 15.514 10.059 15.607C10.187 15.7 10.342 15.75 10.5 15.75L13.5 15.75C13.556 15.75 13.613 15.744 13.668 15.731L19.949 14.287L19.978 14.279C20.131 14.237 20.293 14.24 20.444 14.289C20.594 14.338 20.727 14.431 20.826 14.555C20.924 14.679 20.984 14.83 20.997 14.988C21.011 15.146 20.977 15.304 20.901 15.443C20.825 15.582 20.709 15.696 20.569 15.77Z',
        true,
        false
      )
    ],
    [
      (
        'M21.593 13.224C21.348 13.035 21.067 12.898 20.767 12.821C20.467 12.744 20.155 12.729 19.849 12.777C21.609 11 22.5 9.232 22.5 7.5C22.5 5.018 20.504 3 18.051 3C17.4 2.996 16.756 3.134 16.164 3.406C15.572 3.677 15.047 4.074 14.625 4.57C14.203 4.074 13.678 3.677 13.086 3.406C12.494 3.134 11.85 2.996 11.199 3C8.746 3 6.75 5.018 6.75 7.5C6.75 8.531 7.054 9.533 7.693 10.594C7.17 10.726 6.692 10.999 6.31 11.381L4.19 13.5L1.5 13.5C1.237 13.5 0.978 13.569 0.75 13.701C0.522 13.833 0.333 14.022 0.201 14.25C0.069 14.478 0 14.737 0 15L0 18.75C0 19.013 0.069 19.272 0.201 19.5C0.333 19.728 0.522 19.917 0.75 20.049C0.978 20.181 1.237 20.25 1.5 20.25L11.25 20.25C11.311 20.25 11.372 20.242 11.432 20.227L17.432 18.727C17.47 18.718 17.507 18.706 17.543 18.69L21.188 17.139L21.229 17.121C21.579 16.946 21.879 16.684 22.1 16.361C22.322 16.038 22.457 15.664 22.494 15.275C22.531 14.885 22.468 14.492 22.311 14.133C22.154 13.775 21.908 13.462 21.597 13.224ZM20.572 15.77L17.009 17.287L11.156 18.75L5.25 18.75L5.25 14.56L7.372 12.44C7.51 12.3 7.676 12.189 7.858 12.113C8.04 12.038 8.235 11.999 8.432 12L13.125 12C13.363 12 13.594 12.075 13.786 12.215C13.978 12.354 14.122 12.551 14.195 12.777C14.268 13.003 14.268 13.247 14.195 13.473C14.122 13.699 13.978 13.896 13.786 14.035C13.594 14.175 13.363 14.25 13.125 14.25L10.5 14.25C10.342 14.25 10.187 14.3 10.059 14.393C9.931 14.486 9.836 14.618 9.787 14.768C9.738 14.919 9.738 15.081 9.787 15.232C9.836 15.382 9.931 15.514 10.059 15.607C10.187 15.7 10.342 15.75 10.5 15.75L13.5 15.75C13.556 15.75 13.613 15.744 13.668 15.731L19.949 14.287L19.978 14.279C20.131 14.237 20.293 14.24 20.444 14.289C20.594 14.338 20.727 14.431 20.826 14.555C20.924 14.679 20.984 14.83 20.997 14.988C21.011 15.146 20.977 15.304 20.901 15.443C20.825 15.582 20.709 15.696 20.569 15.77Z',
        true,
        false
      )
    ]
  ),
  'ออกจาก ER': (
    [
      (
        'M11.25 20.25C11.25 20.382 11.215 20.511 11.15 20.625C11.084 20.739 10.989 20.834 10.875 20.9C10.761 20.965 10.632 21 10.5 21L4.5 21C4.368 21 4.239 20.965 4.125 20.9C4.011 20.834 3.916 20.739 3.85 20.625C3.785 20.511 3.75 20.382 3.75 20.25L3.75 3.75C3.75 3.618 3.785 3.489 3.85 3.375C3.916 3.261 4.011 3.166 4.125 3.1C4.239 3.035 4.368 3 4.5 3L10.5 3C10.658 3 10.813 3.05 10.941 3.143C11.069 3.236 11.164 3.368 11.213 3.518C11.262 3.669 11.262 3.831 11.213 3.982C11.164 4.132 11.069 4.264 10.941 4.357C10.813 4.45 10.658 4.5 10.5 4.5L5.25 4.5L5.25 19.5L10.5 19.5C10.632 19.5 10.761 19.535 10.875 19.6C10.989 19.666 11.084 19.761 11.15 19.875C11.215 19.989 11.25 20.118 11.25 20.25M21.531 11.469L17.781 7.719C17.669 7.607 17.524 7.534 17.367 7.509C17.211 7.484 17.05 7.509 16.909 7.581C16.768 7.653 16.653 7.768 16.581 7.909C16.509 8.05 16.484 8.211 16.509 8.367C16.534 8.524 16.607 8.669 16.719 8.781L19.19 11.25L10.5 11.25C10.342 11.25 10.187 11.3 10.059 11.393C9.931 11.486 9.836 11.618 9.787 11.768C9.738 11.919 9.738 12.081 9.787 12.232C9.836 12.382 9.931 12.514 10.059 12.607C10.187 12.7 10.342 12.75 10.5 12.75L19.19 12.75L16.719 15.219C16.607 15.331 16.534 15.476 16.509 15.633C16.484 15.789 16.509 15.95 16.581 16.091C16.653 16.232 16.768 16.347 16.909 16.419C17.05 16.491 17.211 16.516 17.367 16.491C17.524 16.466 17.669 16.393 17.781 16.281L21.531 12.531C21.624 12.438 21.691 12.321 21.725 12.194C21.759 12.067 21.759 11.933 21.725 11.806C21.691 11.679 21.624 11.562 21.531 11.469',
        true,
        false
      )
    ],
    [
      (
        'M11.25 20.25C11.25 20.382 11.215 20.511 11.15 20.625C11.084 20.739 10.989 20.834 10.875 20.9C10.761 20.965 10.632 21 10.5 21L4.5 21C4.368 21 4.239 20.965 4.125 20.9C4.011 20.834 3.916 20.739 3.85 20.625C3.785 20.511 3.75 20.382 3.75 20.25L3.75 3.75C3.75 3.618 3.785 3.489 3.85 3.375C3.916 3.261 4.011 3.166 4.125 3.1C4.239 3.035 4.368 3 4.5 3L10.5 3C10.658 3 10.813 3.05 10.941 3.143C11.069 3.236 11.164 3.368 11.213 3.518C11.262 3.669 11.262 3.831 11.213 3.982C11.164 4.132 11.069 4.264 10.941 4.357C10.813 4.45 10.658 4.5 10.5 4.5L5.25 4.5L5.25 19.5L10.5 19.5C10.632 19.5 10.761 19.535 10.875 19.6C10.989 19.666 11.084 19.761 11.15 19.875C11.215 19.989 11.25 20.118 11.25 20.25M21.531 11.469L17.781 7.719C17.676 7.614 17.542 7.543 17.396 7.514C17.251 7.485 17.1 7.5 16.963 7.557C16.826 7.613 16.709 7.71 16.626 7.833C16.544 7.956 16.5 8.102 16.5 8.25L16.5 11.25L10.5 11.25C10.342 11.25 10.187 11.3 10.059 11.393C9.931 11.486 9.836 11.618 9.787 11.768C9.738 11.919 9.738 12.081 9.787 12.232C9.836 12.382 9.931 12.514 10.059 12.607C10.187 12.7 10.342 12.75 10.5 12.75L16.5 12.75L16.5 15.75C16.5 15.898 16.544 16.044 16.626 16.167C16.709 16.29 16.826 16.387 16.963 16.443C17.1 16.5 17.251 16.515 17.396 16.486C17.542 16.457 17.676 16.386 17.781 16.281L21.531 12.531C21.624 12.438 21.691 12.321 21.725 12.194C21.759 12.067 21.759 11.933 21.725 11.806C21.691 11.679 21.624 11.562 21.531 11.469',
        true,
        false
      )
    ]
  ),
  'ซักประวัติ': (
    [
      (
        'M21.757 17.509C22.275 16.434 22.529 15.251 22.498 14.058C22.467 12.865 22.152 11.697 21.58 10.65C21.007 9.604 20.192 8.709 19.204 8.04C18.216 7.371 17.082 6.948 15.897 6.805C15.37 5.58 14.526 4.518 13.452 3.727C12.378 2.937 11.112 2.447 9.785 2.309C8.459 2.171 7.119 2.389 5.905 2.94C4.691 3.492 3.646 4.358 2.877 5.448C2.109 6.538 1.645 7.813 1.534 9.142C1.422 10.471 1.667 11.806 2.243 13.009L1.562 15.325C1.486 15.584 1.481 15.858 1.547 16.12C1.614 16.381 1.749 16.619 1.94 16.81C2.131 17.001 2.369 17.136 2.63 17.203C2.892 17.269 3.166 17.264 3.425 17.188L5.741 16.507C6.485 16.864 7.283 17.097 8.102 17.196C8.634 18.442 9.494 19.522 10.591 20.319C11.687 21.116 12.98 21.6 14.33 21.722C15.68 21.843 17.038 21.596 18.259 21.007L20.575 21.688C20.834 21.764 21.108 21.769 21.369 21.703C21.63 21.636 21.869 21.501 22.059 21.31C22.25 21.12 22.386 20.881 22.452 20.62C22.519 20.359 22.514 20.085 22.438 19.826ZM5.812 14.953C5.741 14.953 5.67 14.963 5.601 14.983L3 15.75L3.766 13.148C3.793 13.054 3.802 12.957 3.791 12.86C3.781 12.764 3.753 12.67 3.707 12.585C3.166 11.574 2.927 10.429 3.016 9.286C3.106 8.143 3.522 7.049 4.214 6.135C4.906 5.221 5.845 4.524 6.921 4.127C7.997 3.73 9.164 3.649 10.284 3.895C11.404 4.141 12.43 4.702 13.241 5.513C14.051 6.324 14.613 7.35 14.859 8.47C15.104 9.59 15.024 10.757 14.627 11.833C14.23 12.908 13.533 13.848 12.619 14.54C11.705 15.232 10.611 15.648 9.468 15.737C8.325 15.827 7.18 15.588 6.169 15.047C6.06 14.986 5.937 14.954 5.812 14.953M20.23 17.647L21 20.25L18.398 19.484C18.304 19.457 18.207 19.448 18.11 19.459C18.014 19.469 17.92 19.497 17.835 19.543C16.921 20.031 15.895 20.275 14.859 20.249C13.823 20.224 12.811 19.93 11.922 19.398C11.033 18.866 10.296 18.112 9.785 17.211C11.158 17.067 12.465 16.547 13.561 15.709C14.657 14.87 15.5 13.744 15.997 12.456C16.495 11.169 16.626 9.768 16.378 8.41C17.575 8.692 18.657 9.336 19.476 10.253C20.295 11.17 20.813 12.317 20.959 13.538C21.105 14.759 20.872 15.996 20.292 17.08C20.246 17.166 20.217 17.261 20.207 17.358C20.197 17.455 20.206 17.553 20.233 17.647Z',
        true,
        false
      )
    ],
    [
      (
        'M21.757 17.509C22.275 16.434 22.529 15.251 22.498 14.058C22.467 12.865 22.152 11.697 21.58 10.65C21.007 9.604 20.192 8.709 19.204 8.04C18.216 7.371 17.082 6.948 15.897 6.805C15.37 5.58 14.526 4.518 13.452 3.727C12.378 2.937 11.112 2.447 9.785 2.309C8.459 2.171 7.119 2.389 5.905 2.94C4.691 3.492 3.646 4.358 2.877 5.448C2.109 6.538 1.645 7.813 1.534 9.142C1.422 10.471 1.667 11.806 2.243 13.009L1.562 15.325C1.486 15.584 1.481 15.858 1.547 16.12C1.614 16.381 1.749 16.619 1.94 16.81C2.131 17.001 2.369 17.136 2.63 17.203C2.892 17.269 3.166 17.264 3.425 17.188L5.741 16.507C6.485 16.864 7.283 17.097 8.102 17.196C8.634 18.442 9.494 19.522 10.591 20.319C11.687 21.116 12.98 21.6 14.33 21.722C15.68 21.843 17.038 21.596 18.259 21.007L20.575 21.688C20.834 21.764 21.108 21.769 21.369 21.703C21.63 21.636 21.869 21.501 22.059 21.31C22.25 21.12 22.386 20.881 22.452 20.62C22.519 20.359 22.514 20.085 22.438 19.826ZM20.233 17.647L21 20.25L18.398 19.484C18.304 19.457 18.207 19.448 18.11 19.459C18.014 19.469 17.92 19.497 17.835 19.543C16.921 20.031 15.895 20.275 14.859 20.249C13.823 20.224 12.811 19.93 11.922 19.398C11.033 18.866 10.296 18.112 9.785 17.211C11.158 17.067 12.465 16.547 13.561 15.709C14.657 14.87 15.5 13.744 15.997 12.456C16.495 11.169 16.626 9.768 16.378 8.41C17.575 8.692 18.657 9.336 19.476 10.253C20.295 11.17 20.813 12.317 20.959 13.538C21.105 14.759 20.872 15.996 20.292 17.08C20.246 17.166 20.217 17.261 20.207 17.358C20.197 17.455 20.206 17.553 20.233 17.647',
        true,
        false
      )
    ]
  ),
  'อุบัติเหตุ': (
    [
      (
        'M22.2 17.633L14.002 3.396C13.797 3.047 13.504 2.758 13.153 2.557C12.802 2.356 12.405 2.25 12 2.25C11.595 2.25 11.198 2.356 10.847 2.557C10.496 2.758 10.203 3.047 9.998 3.396L1.8 17.633C1.603 17.971 1.499 18.355 1.499 18.745C1.499 19.136 1.603 19.52 1.8 19.857C2.002 20.208 2.294 20.499 2.646 20.7C2.998 20.901 3.397 21.004 3.802 21L20.198 21C20.603 21.004 21.002 20.9 21.353 20.699C21.704 20.498 21.996 20.208 22.198 19.857C22.396 19.52 22.5 19.136 22.5 18.746C22.5 18.355 22.397 17.971 22.2 17.633M20.9 19.106C20.828 19.228 20.726 19.329 20.602 19.398C20.479 19.467 20.34 19.502 20.198 19.5L3.802 19.5C3.66 19.502 3.521 19.467 3.398 19.398C3.274 19.329 3.172 19.228 3.1 19.106C3.036 18.997 3.001 18.872 3.001 18.744C3.001 18.617 3.036 18.492 3.1 18.383L11.299 4.145C11.372 4.023 11.475 3.923 11.598 3.853C11.721 3.784 11.86 3.747 12.002 3.747C12.143 3.747 12.283 3.784 12.406 3.853C12.529 3.923 12.632 4.023 12.705 4.145L20.903 18.383C20.968 18.492 21.001 18.618 21 18.745C21 18.872 20.965 18.997 20.9 19.106M11.25 13.5L11.25 9.75C11.25 9.592 11.3 9.437 11.393 9.309C11.486 9.181 11.618 9.086 11.768 9.037C11.919 8.988 12.081 8.988 12.232 9.037C12.382 9.086 12.514 9.181 12.607 9.309C12.7 9.437 12.75 9.592 12.75 9.75L12.75 13.5C12.75 13.658 12.7 13.813 12.607 13.941C12.514 14.069 12.382 14.164 12.232 14.213C12.081 14.262 11.919 14.262 11.768 14.213C11.618 14.164 11.486 14.069 11.393 13.941C11.3 13.813 11.25 13.658 11.25 13.5M13.125 16.875C13.125 17.097 13.059 17.315 12.935 17.5C12.812 17.685 12.636 17.829 12.431 17.914C12.225 18 11.999 18.022 11.781 17.978C11.562 17.935 11.362 17.828 11.205 17.67C11.047 17.513 10.94 17.313 10.897 17.094C10.853 16.876 10.875 16.65 10.961 16.444C11.046 16.239 11.19 16.063 11.375 15.94C11.56 15.816 11.778 15.75 12 15.75C12.197 15.75 12.391 15.802 12.562 15.901C12.734 15.999 12.876 16.141 12.974 16.312C13.073 16.484 13.125 16.678 13.125 16.875',
        true,
        false
      )
    ],
    [
      (
        'M22.2 17.633L14.002 3.396C13.797 3.047 13.504 2.758 13.153 2.557C12.802 2.356 12.405 2.25 12 2.25C11.595 2.25 11.198 2.356 10.847 2.557C10.496 2.758 10.203 3.047 9.998 3.396L1.8 17.633C1.603 17.971 1.499 18.355 1.499 18.745C1.499 19.136 1.603 19.52 1.8 19.857C2.002 20.208 2.294 20.499 2.646 20.7C2.998 20.901 3.397 21.004 3.802 21L20.198 21C20.603 21.004 21.002 20.9 21.353 20.699C21.704 20.498 21.996 20.208 22.198 19.857C22.396 19.52 22.5 19.136 22.5 18.746C22.5 18.355 22.397 17.971 22.2 17.633M11.25 9.75C11.25 9.592 11.3 9.437 11.393 9.309C11.486 9.181 11.618 9.086 11.768 9.037C11.919 8.988 12.081 8.988 12.232 9.037C12.382 9.086 12.514 9.181 12.607 9.309C12.7 9.437 12.75 9.592 12.75 9.75L12.75 13.5C12.75 13.658 12.7 13.813 12.607 13.941C12.514 14.069 12.382 14.164 12.232 14.213C12.081 14.262 11.919 14.262 11.768 14.213C11.618 14.164 11.486 14.069 11.393 13.941C11.3 13.813 11.25 13.658 11.25 13.5ZM12 18C11.778 18 11.56 17.934 11.375 17.81C11.19 17.687 11.046 17.511 10.961 17.306C10.875 17.1 10.853 16.874 10.897 16.656C10.94 16.437 11.047 16.237 11.205 16.08C11.362 15.922 11.562 15.815 11.781 15.772C11.999 15.728 12.225 15.75 12.431 15.836C12.636 15.921 12.812 16.065 12.935 16.25C13.059 16.435 13.125 16.653 13.125 16.875C13.125 17.072 13.073 17.266 12.974 17.438C12.876 17.609 12.734 17.751 12.562 17.849C12.391 17.948 12.197 18 12 18',
        true,
        false
      )
    ]
  ),
  'ถูกต้อง': (
    [
      (
        'M16.281 9.219C16.374 9.312 16.441 9.429 16.475 9.556C16.509 9.683 16.509 9.817 16.475 9.944C16.441 10.071 16.374 10.188 16.281 10.281L11.031 15.531C10.938 15.624 10.821 15.691 10.694 15.725C10.567 15.759 10.433 15.759 10.306 15.725C10.179 15.691 10.062 15.624 9.969 15.531L7.719 13.281C7.607 13.169 7.534 13.024 7.509 12.867C7.484 12.711 7.509 12.55 7.581 12.409C7.653 12.268 7.768 12.153 7.909 12.081C8.05 12.009 8.211 11.984 8.367 12.009C8.524 12.034 8.669 12.107 8.781 12.219L10.5 13.94L15.219 9.219C15.312 9.126 15.429 9.059 15.556 9.025C15.683 8.991 15.817 8.991 15.944 9.025C16.071 9.059 16.188 9.126 16.281 9.219M21.75 12C21.75 13.928 21.178 15.814 20.107 17.417C19.036 19.02 17.513 20.27 15.731 21.008C13.95 21.746 11.989 21.939 10.098 21.563C8.207 21.186 6.469 20.258 5.106 18.894C3.742 17.531 2.814 15.793 2.437 13.902C2.061 12.011 2.254 10.05 2.992 8.269C3.73 6.487 4.98 4.964 6.583 3.893C8.186 2.822 10.072 2.25 12 2.25C13.711 2.252 15.391 2.703 16.873 3.559C18.354 4.415 19.585 5.646 20.441 7.127C21.297 8.609 21.748 10.289 21.75 12M20.25 12C20.25 10.368 19.766 8.773 18.86 7.417C17.953 6.06 16.664 5.002 15.157 4.378C13.65 3.754 11.991 3.59 10.391 3.909C8.79 4.227 7.32 5.013 6.166 6.166C5.013 7.32 4.227 8.79 3.909 10.391C3.59 11.991 3.754 13.65 4.378 15.157C5.002 16.664 6.06 17.953 7.417 18.86C8.773 19.766 10.368 20.25 12 20.25C13.448 20.248 14.87 19.866 16.123 19.142C17.376 18.418 18.418 17.376 19.142 16.123C19.866 14.87 20.248 13.448 20.25 12',
        true,
        false
      )
    ],
    [
      (
        'M12 2.25C10.072 2.25 8.186 2.822 6.583 3.893C4.98 4.964 3.73 6.487 2.992 8.269C2.254 10.05 2.061 12.011 2.437 13.902C2.814 15.793 3.742 17.531 5.106 18.894C6.469 20.258 8.207 21.186 10.098 21.563C11.989 21.939 13.95 21.746 15.731 21.008C17.513 20.27 19.036 19.02 20.107 17.417C21.178 15.814 21.75 13.928 21.75 12C21.748 10.289 21.297 8.609 20.441 7.127C19.585 5.646 18.354 4.415 16.873 3.559C15.391 2.703 13.711 2.252 12 2.25M16.281 10.281L11.031 15.531C10.938 15.624 10.821 15.691 10.694 15.725C10.567 15.759 10.433 15.759 10.306 15.725C10.179 15.691 10.062 15.624 9.969 15.531L7.719 13.281C7.607 13.169 7.534 13.024 7.509 12.867C7.484 12.711 7.509 12.55 7.581 12.409C7.653 12.268 7.768 12.153 7.909 12.081C8.05 12.009 8.211 11.984 8.367 12.009C8.524 12.034 8.669 12.107 8.781 12.219L10.5 13.94L15.219 9.219C15.331 9.107 15.476 9.034 15.633 9.009C15.789 8.984 15.95 9.009 16.091 9.081C16.232 9.153 16.347 9.268 16.419 9.409C16.491 9.55 16.516 9.711 16.491 9.867C16.466 10.024 16.393 10.169 16.281 10.281',
        true,
        false
      )
    ]
  ),
};

/// กระดาษปลายเส้นขั้น (มุมมองเดียวกับ ref Figma 689:489): แผ่นขาวนอนเอียง + แผ่นหลังกรมท่าจาง
/// appear: แผ่นวางลงมุมเรียบก่อน แล้วมุมขวาล่างค่อย ๆ พับขึ้น
/// อยู่ในหน้า = ลอยโยก + มุมพับขยับเบา ๆ · เปลี่ยนหน้า = พลิกแผ่น (แกนตั้ง) แผ่นใหม่เข้ามาแล้วพับมุมใหม่
class _StepPaper extends StatefulWidget {
  const _StepPaper({required this.index}) : rest = 1;
  final int index;

  /// หน้าที่เหลือหลังหน้านี้ (กองข้างหลังแสดง 2 แผ่นคงที่)
  final int rest;
  @override
  State<_StepPaper> createState() => _StepPaperState();
}

class _StepPaperState extends State<_StepPaper> with TickerProviderStateMixin {
  // เปลี่ยนหน้า: แผ่นบนถูกยกออกไปขวาบน (ส่งเข้ากองเสร็จ) แผ่นหลังเลื่อนขึ้นมาเป็นแผ่นหน้า
  // แล้วมุมขวาล่างของแผ่นใหม่ค่อยพับ
  late final AnimationController _go = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 820), value: 1.0);
  // มุมพับ 0 = เรียบ → 1 = พับเต็ม (เล่นหลังแผ่นวางลง)
  late final AnimationController _fold = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));
  bool _fwd = true;
  double _oldCurl = 1.0;

  void _foldLater(int ms) => Future.delayed(Duration(milliseconds: ms), () {
        if (mounted) _fold.forward(from: 0.0);
      });

  @override
  void initState() {
    super.initState();
    _foldLater(520);
  }

  @override
  void didUpdateWidget(_StepPaper old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _fwd = widget.index > old.index;
      _oldCurl = Curves.easeOutBack.transform(_fold.value);
      _fold.value = 0.0;
      _go.forward(from: 0.0);
      _foldLater(620);
    }
  }

  @override
  void dispose() {
    _go.dispose();
    _fold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_go, _fold]),
        builder: (context, _) {
          final t = _go.value;
          final moving = t < 1.0;
          double seg(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
          // ไม่มี idle motion: นิ่งเมื่ออยู่ในหน้า
          final curl = Curves.easeOutBack.transform(_fold.value);
          // แผ่นออก: เดินหน้า = ยกขึ้นขวาบน หมุนเล็กน้อย + จาง · ย้อน = ลงซ้ายล่าง
          // แผ่นบนถูกยกทิ้ง: ไกล + หมุนชัด จางช่วงท้าย (ไม่ซ้อนจางกับแผ่นใหม่)
          final e = Curves.easeInCubic.transform(seg(0.0, 0.6));
          final dir = _fwd ? 1.0 : -1.0;
          // แผ่นเข้า: เดินหน้า = จากตำแหน่งแผ่นหลัง (ขวาบน) เลื่อนลงมาที่หน้า
          final m = Curves.easeOutBack.transform(seg(0.2, 0.85));
          Widget layer(CustomPainter p) =>
              Positioned.fill(child: CustomPaint(painter: p));
          return Container(
            child: Stack(clipBehavior: Clip.none, children: [
              layer(_PaperLayerPainter(0.0, back: true, stack: widget.rest)),
              Positioned.fill(
                child: Opacity(
                  // แผ่นใหม่อยู่ใต้แผ่นที่ถูกยก (ทึบเลย ไม่จางซ้อน) แล้วขยับเข้าที่
                  opacity: moving && !_fwd ? seg(0.2, 0.55) : 1.0,
                  child: Transform.translate(
                    offset: moving
                        ? Offset(8.0 * (1.0 - m) * dir, -6.0 * (1.0 - m) * dir)
                        : Offset.zero,
                    child: CustomPaint(painter: _PaperLayerPainter(curl)),
                  ),
                ),
              ),
              if (moving)
                Positioned.fill(
                  child: Opacity(
                    opacity: 1.0 - seg(0.3, 0.6),
                    child: Transform.translate(
                      offset: Offset(64.0 * e * dir, -46.0 * e * dir),
                      child: Transform.rotate(
                        angle: 0.55 * e * dir,
                        child:
                            CustomPaint(painter: _PaperLayerPainter(_oldCurl)),
                      ),
                    ),
                  ),
                ),
            ]),
          );
        },
      );
}

/// กระดาษตาม ref (Figma 689:489) แบบ morph: รูปมุมเรียบ ↔ รูปมุมม้วนของ Figma (จุดเทียบกัน 160 จุด)
/// [curl] 0 = มุมขวาล่างเรียบ · 1 = ม้วนเหมือน ref · ด้านหลังมุมม้วนโตจากมุมตาม curl
/// ชั้นหลัง = กองกระดาษเรียบ (จำนวนหน้าที่เหลือ สูงสุด 3) เยื้องขวาบน · หัวเอกสาร + บรรทัด แปลง affine ตามมุมแผ่น
class _PaperLayerPainter extends CustomPainter {
  const _PaperLayerPainter(this.curl,
      {this.back = false, this.stack = 1, this.fill, this.fillAlpha = 1.0});

  /// เติมบรรทัดทีละเส้น 0..1 (การ์ดกำลังบันทึกบนมือถือ: skeleton ถูกเติมวนไป) · null = บรรทัดปกติ
  final double? fill;

  /// ความทึบของส่วนที่เติม (จางออกก่อนวนรอบใหม่)
  final double fillAlpha;

  /// จำนวนแผ่นในกองข้างหลัง (ชั้นหลัง)
  final int stack;
  final double curl;

  /// true = วาดเฉพาะแผ่นหลัง · false = เฉพาะแผ่นหน้า (แยกชั้นให้เลื่อนแยกกันได้)
  final bool back;

  static const _curled = <double>[
    188.5,
    116.8,
    195.1,
    118.1,
    201.7,
    119.3,
    208.3,
    120.6,
    215.0,
    121.8,
    221.6,
    123.1,
    228.2,
    124.3,
    234.8,
    125.5,
    241.4,
    126.8,
    248.0,
    128.0,
    254.6,
    129.3,
    261.2,
    130.5,
    267.9,
    131.8,
    274.5,
    133.0,
    281.1,
    134.3,
    287.7,
    135.5,
    294.3,
    136.7,
    300.9,
    138.0,
    307.5,
    139.2,
    314.1,
    140.5,
    320.8,
    141.7,
    327.4,
    143.0,
    334.0,
    144.2,
    340.6,
    145.4,
    347.2,
    146.7,
    353.8,
    147.9,
    360.4,
    149.2,
    367.0,
    150.4,
    373.7,
    151.7,
    380.3,
    152.9,
    386.9,
    154.2,
    393.5,
    155.4,
    400.1,
    156.6,
    406.7,
    157.9,
    413.3,
    159.1,
    419.9,
    160.4,
    426.5,
    161.6,
    433.2,
    162.9,
    431.2,
    169.2,
    429.1,
    175.6,
    426.9,
    181.9,
    424.6,
    188.3,
    422.3,
    194.6,
    420.0,
    200.9,
    417.7,
    207.2,
    415.4,
    213.6,
    413.1,
    219.9,
    410.7,
    226.2,
    408.3,
    232.5,
    405.8,
    238.7,
    403.3,
    245.0,
    400.8,
    251.2,
    398.2,
    257.4,
    395.6,
    263.6,
    392.9,
    269.8,
    390.2,
    275.9,
    387.4,
    282.0,
    384.5,
    288.1,
    381.5,
    294.1,
    378.3,
    300.1,
    375.1,
    306.0,
    371.7,
    311.8,
    368.2,
    317.5,
    364.4,
    323.1,
    360.3,
    328.4,
    355.8,
    333.4,
    350.7,
    337.8,
    345.0,
    341.4,
    338.7,
    343.7,
    332.0,
    343.9,
    325.3,
    343.2,
    318.8,
    341.7,
    312.4,
    339.5,
    306.3,
    336.8,
    300.4,
    333.5,
    294.9,
    329.6,
    289.8,
    325.2,
    284.8,
    325.1,
    279.3,
    329.1,
    273.8,
    332.9,
    268.3,
    336.7,
    262.6,
    340.4,
    256.9,
    344.0,
    251.2,
    347.5,
    245.4,
    350.9,
    239.5,
    354.2,
    233.6,
    357.4,
    227.6,
    360.4,
    221.6,
    363.4,
    215.4,
    366.2,
    209.3,
    368.8,
    203.0,
    371.4,
    196.7,
    373.7,
    190.4,
    375.9,
    184.0,
    377.9,
    177.5,
    379.8,
    170.9,
    381.3,
    164.3,
    382.2,
    157.6,
    383.2,
    151.0,
    384.1,
    144.3,
    384.9,
    137.6,
    385.5,
    130.9,
    386.0,
    124.1,
    386.3,
    117.4,
    386.5,
    110.7,
    386.5,
    104.0,
    386.4,
    97.2,
    386.1,
    90.5,
    385.7,
    83.8,
    385.1,
    77.1,
    384.4,
    70.5,
    383.5,
    63.8,
    382.4,
    57.2,
    381.2,
    50.6,
    379.7,
    44.1,
    378.1,
    44.5,
    374.3,
    48.9,
    369.2,
    53.1,
    363.9,
    57.3,
    358.7,
    61.4,
    353.3,
    65.4,
    347.9,
    69.4,
    342.5,
    73.3,
    337.0,
    77.1,
    331.5,
    80.8,
    325.9,
    84.5,
    320.2,
    88.2,
    314.6,
    91.8,
    308.9,
    95.3,
    303.2,
    98.8,
    297.5,
    102.3,
    291.7,
    105.7,
    285.9,
    109.2,
    280.1,
    112.5,
    274.3,
    115.9,
    268.5,
    119.2,
    262.6,
    122.4,
    256.7,
    125.6,
    250.8,
    128.8,
    244.8,
    131.9,
    238.9,
    135.0,
    232.9,
    138.1,
    226.9,
    141.1,
    220.9,
    144.1,
    214.9,
    147.0,
    208.8,
    149.9,
    202.8,
    152.8,
    196.7,
    155.7,
    190.6,
    158.5,
    184.5,
    161.4,
    178.4,
    164.2,
    172.3,
    166.9,
    166.1,
    169.7,
    160.0,
    172.4,
    153.9,
    175.1,
    147.7,
    177.8,
    141.5,
    180.5,
    135.4,
    183.2,
    129.2,
    185.9,
    123.0
  ];
  static const _flat = <double>[
    188.5,
    116.8,
    195.2,
    118.1,
    201.9,
    119.4,
    208.6,
    120.6,
    215.3,
    121.9,
    222.0,
    123.1,
    228.7,
    124.4,
    235.4,
    125.7,
    242.1,
    126.9,
    248.8,
    128.2,
    255.5,
    129.4,
    262.2,
    130.7,
    268.9,
    132.0,
    275.6,
    133.2,
    282.3,
    134.5,
    289.0,
    135.7,
    295.7,
    137.0,
    302.4,
    138.3,
    309.1,
    139.5,
    315.8,
    140.8,
    322.5,
    142.0,
    329.2,
    143.3,
    335.9,
    144.6,
    342.6,
    145.8,
    349.3,
    147.1,
    356.0,
    148.3,
    362.7,
    149.6,
    369.4,
    150.9,
    376.1,
    152.1,
    382.8,
    153.4,
    389.5,
    154.6,
    396.2,
    155.9,
    402.9,
    157.2,
    409.6,
    158.4,
    416.3,
    159.7,
    423.0,
    160.9,
    429.7,
    162.2,
    432.3,
    165.9,
    430.2,
    172.4,
    428.0,
    178.8,
    425.7,
    185.2,
    423.4,
    191.6,
    421.0,
    198.0,
    418.7,
    204.5,
    416.4,
    210.9,
    414.1,
    217.3,
    411.7,
    223.7,
    409.2,
    230.0,
    406.8,
    236.4,
    404.2,
    242.7,
    401.7,
    249.0,
    399.1,
    255.3,
    396.4,
    261.6,
    393.7,
    267.9,
    391.0,
    274.1,
    388.1,
    280.3,
    385.3,
    286.5,
    382.5,
    292.7,
    379.7,
    298.9,
    376.8,
    305.1,
    374.0,
    311.3,
    371.1,
    317.5,
    368.2,
    323.6,
    365.3,
    329.8,
    362.3,
    335.9,
    359.3,
    342.0,
    356.3,
    348.1,
    353.2,
    354.2,
    350.0,
    360.3,
    346.8,
    366.3,
    343.5,
    372.2,
    340.1,
    378.1,
    336.6,
    384.0,
    332.9,
    389.7,
    326.8,
    391.2,
    319.9,
    391.5,
    313.1,
    391.7,
    306.3,
    391.9,
    299.5,
    392.1,
    292.7,
    392.2,
    285.9,
    392.3,
    279.1,
    392.4,
    272.2,
    392.4,
    265.4,
    392.5,
    258.6,
    392.5,
    251.8,
    392.5,
    245.0,
    392.4,
    238.2,
    392.4,
    231.3,
    392.3,
    224.5,
    392.2,
    217.7,
    392.0,
    210.9,
    391.9,
    204.1,
    391.7,
    197.3,
    391.5,
    190.5,
    391.3,
    183.7,
    391.0,
    176.8,
    390.8,
    170.0,
    390.5,
    163.2,
    390.2,
    156.4,
    389.8,
    149.6,
    389.4,
    142.8,
    389.0,
    136.0,
    388.6,
    129.2,
    388.2,
    122.4,
    387.7,
    115.6,
    387.1,
    108.8,
    386.6,
    102.0,
    385.9,
    95.2,
    385.3,
    88.5,
    384.6,
    81.7,
    383.8,
    74.9,
    383.0,
    68.2,
    382.1,
    61.4,
    381.1,
    54.7,
    380.0,
    48.0,
    378.8,
    42.0,
    377.2,
    46.5,
    372.1,
    50.8,
    366.8,
    55.1,
    361.5,
    59.3,
    356.1,
    63.4,
    350.7,
    67.4,
    345.2,
    71.4,
    339.7,
    75.3,
    334.1,
    79.1,
    328.4,
    82.9,
    322.7,
    86.6,
    317.0,
    90.3,
    311.3,
    93.9,
    305.5,
    97.5,
    299.7,
    101.0,
    293.9,
    104.5,
    288.0,
    108.0,
    282.2,
    111.4,
    276.3,
    114.8,
    270.4,
    118.1,
    264.4,
    121.4,
    258.5,
    124.7,
    252.5,
    127.9,
    246.5,
    131.1,
    240.4,
    134.2,
    234.4,
    137.4,
    228.3,
    140.4,
    222.2,
    143.4,
    216.1,
    146.4,
    210.0,
    149.4,
    203.9,
    152.4,
    197.7,
    155.3,
    191.6,
    158.1,
    185.4,
    161.0,
    179.2,
    163.8,
    173.0,
    166.6,
    166.8,
    169.4,
    160.6,
    172.2,
    154.3,
    175.0,
    148.1,
    177.7,
    141.9,
    180.4,
    135.6,
    183.1,
    129.4,
    185.8,
    123.1
  ];
  static const _under = <double>[
    178.0,
    379.6,
    183.5,
    378.1,
    189.0,
    376.4,
    194.4,
    374.6,
    199.8,
    372.6,
    205.2,
    370.5,
    210.5,
    368.3,
    215.7,
    366.0,
    220.9,
    363.7,
    226.1,
    361.2,
    231.2,
    358.6,
    236.3,
    355.9,
    241.4,
    353.2,
    246.3,
    350.3,
    251.3,
    347.4,
    256.2,
    344.4,
    261.1,
    341.4,
    265.9,
    338.3,
    270.7,
    335.1,
    275.4,
    331.8,
    280.1,
    328.5,
    284.7,
    325.2,
    289.1,
    324.4,
    293.3,
    328.3,
    297.9,
    331.8,
    302.7,
    334.9,
    307.8,
    337.5,
    313.1,
    339.8,
    318.5,
    341.6,
    324.1,
    342.9,
    329.8,
    343.8,
    335.5,
    344.0,
    334.7,
    345.4,
    329.3,
    347.2,
    323.8,
    349.0,
    318.3,
    350.7,
    312.8,
    352.3,
    307.3,
    353.8,
    301.7,
    355.3,
    296.2,
    356.8,
    290.6,
    358.2,
    285.1,
    359.6,
    279.5,
    361.0,
    273.9,
    362.3,
    268.3,
    363.6,
    262.7,
    364.9,
    257.1,
    366.1,
    251.5,
    367.3,
    245.9,
    368.5,
    240.3,
    369.6,
    234.6,
    370.7,
    229.0,
    371.8,
    223.4,
    372.8,
    217.7,
    373.8,
    212.0,
    374.8,
    206.4,
    375.7,
    200.7,
    376.6,
    195.0,
    377.5,
    189.4,
    378.3,
    183.7,
    379.1
  ];
  static const _corner = Offset(332.0, 391.0);
  static const _tl = Offset(188.5, 116.8),
      _tr = Offset(433.3, 162.9),
      _bl = Offset(41.7, 377.6);

  @override
  void paint(Canvas canvas, Size size) {
    // เผื่อที่ให้กองกระดาษข้างหลัง (เยื้องขวาบนสูงสุด 3 แผ่น)
    const src = Rect.fromLTWH(36.0, 30.0, 530.0, 388.0);
    final sc = math.min(size.width / src.width, size.height / src.height);
    canvas.save();
    canvas.translate(
        (size.width - src.width * sc) / 2, (size.height - src.height * sc) / 2);
    canvas.scale(sc);
    canvas.translate(-src.left, -src.top);
    final c = curl.clamp(0.0, 1.0);

    if (back) {
      // กองกระดาษข้างหลัง: แผ่นเรียบรูปเดียวกับแผ่นหน้า เยื้องขวาบนทีละแผ่น
      // กองข้างหลัง 2 แผ่นเสมอ (ไม่ขาด ไม่หนาเกิน)
      const n = 2;
      final sheet = Path();
      for (var i = 0; i < _flat.length; i += 2) {
        i == 0
            ? sheet.moveTo(_flat[i], _flat[i + 1])
            : sheet.lineTo(_flat[i], _flat[i + 1]);
      }
      sheet.close();
      for (var j = n; j >= 1; j--) {
        final p = sheet.shift(Offset(26.0 * j, -17.0 * j));
        canvas.drawShadow(p, const Color(0x14001B7C), 2.0, false);
        canvas.drawPath(
            p,
            Paint()
              ..color = Color.lerp(
                  const Color(0xFFF1F3F9), const Color(0xFFD9DEEC), 0.33 * j)!);
      }
      canvas.restore();
      return;
    }

    final front = Path();
    for (var i = 0; i < _curled.length; i += 2) {
      final x = _flat[i] + (_curled[i] - _flat[i]) * c;
      final y = _flat[i + 1] + (_curled[i + 1] - _flat[i + 1]) * c;
      i == 0 ? front.moveTo(x, y) : front.lineTo(x, y);
    }
    front.close();
    // เงาเล็กน้อยใต้แผ่น (นุ่ม จาง) ให้แผ่นลอยจากพื้นขาว
    canvas.drawShadow(front, const Color(0x1F001B7C), 3.0, false);
    canvas.drawPath(
        front,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFEDF0F6)],
          ).createShader(src));

    // หัวเอกสาร + บรรทัด: (u, v) ∈ [0,1]² → แผ่นที่เอียง (affine)
    final ux = _tr - _tl, vy = _bl - _tl;
    canvas.save();
    canvas.transform(Float64List.fromList([
      ux.dx, ux.dy, 0, 0, //
      vy.dx, vy.dy, 0, 0, //
      0, 0, 1, 0, //
      _tl.dx, _tl.dy, 0, 1,
    ]));
    void bar(
            double u, double v, double w, double h, Color col) =>
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(u, v, w, h), const Radius.circular(0.02)),
            Paint()..color = col);
    bar(0.14, 0.14, 0.30, 0.055, _blue);
    const line = Color(0xFFD5DAEC);
    const rows = [(0.30, 0.68), (0.42, 0.56), (0.54, 0.62), (0.66, 0.34)];
    for (final (v, w) in rows) {
      bar(0.14, v, w, 0.035, line);
    }
    // เติมบรรทัดทีละเส้นจากซ้ายไปขวา (skeleton → ข้อความที่กรอก)
    if (fill != null) {
      final f = fill!.clamp(0.0, 1.0) * rows.length;
      for (final (i, (v, w)) in rows.indexed) {
        final p = Curves.easeInOut.transform((f - i).clamp(0.0, 1.0));
        if (p <= 0.0) break;
        bar(
            0.14,
            v,
            w * p,
            0.035,
            // สีอ่อน (ไม่แย่งสายตา ผู้ใช้ 2026-12-08) เข้มกว่า skeleton นิดเดียว
            const Color(0xFFA9B9E8)
                .withValues(alpha: fillAlpha.clamp(0.0, 1.0)));
      }
    }
    canvas.restore();

    // ด้านหลังมุมม้วน: โตออกจากมุมขวาล่างตาม curl
    if (c > 0.01) {
      final under = Path();
      for (var i = 0; i < _under.length; i += 2) {
        final x = _corner.dx + (_under[i] - _corner.dx) * c;
        final y = _corner.dy + (_under[i + 1] - _corner.dy) * c;
        i == 0 ? under.moveTo(x, y) : under.lineTo(x, y);
      }
      under.close();
      canvas.drawPath(
          under,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.bottomRight,
              end: Alignment.topLeft,
              colors: [Color(0xFF6F7896), Color(0xFFB9C0D6)],
            ).createShader(under.getBounds()));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PaperLayerPainter o) =>
      o.curl != curl ||
      o.back != back ||
      o.stack != stack ||
      o.fill != fill ||
      o.fillAlpha != fillAlpha;
}

/// stepper หุบอยู่ (เลื่อนเนื้อหาลง) · ลายเซ็นหน้า/ขั้นล่าสุด (เปลี่ยน = กางกลับ)
final ValueNotifier<bool> _hxStepHidden = ValueNotifier(false);
double _hxStepAcc = 0.0;
String _hxStepSig = '';

/// วงเส้นประของหน้าปัจจุบันใน stepper (กำลังทำ)
class _DashRingPainter extends CustomPainter {
  const _DashRingPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 10, sw = 2.0;
    final r = Rect.fromLTWH(sw / 2, sw / 2, size.width - sw, size.height - sw);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..color = color;
    const seg = math.pi * 2 / n;
    for (var i = 0; i < n; i++) {
      canvas.drawArc(r, -math.pi / 2 + i * seg, seg * 0.55, false, p);
    }
  }

  @override
  bool shouldRepaint(_DashRingPainter o) => o.color != color;
}

/// appear ของหัวขั้น: ตัวจับเวลา 0→1 (1.6 วิ) เล่นครั้งเดียวตอนสร้าง · ส่งค่า t ให้ builder
class _StepIntro extends StatefulWidget {
  const _StepIntro({super.key, required this.builder});
  final Widget Function(double t) builder;
  @override
  State<_StepIntro> createState() => _StepIntroState();
}

class _StepIntroState extends State<_StepIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _c, builder: (context, _) => widget.builder(_c.value));
}

/// เลื่อน + จางเข้า เริ่มนับเวลาหลังเฟรมแรกที่วาดเสร็จ (หน้าใหม่ที่สร้างหนัก ไม่กระตุกข้ามช่วงต้น)
class _LateSlideIn extends StatefulWidget {
  const _LateSlideIn({required this.dx, required this.child});
  final double dx;
  final Widget child;
  @override
  State<_LateSlideIn> createState() => _LateSlideInState();
}

class _LateSlideInState extends State<_LateSlideIn>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 340));
  late final _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  late final _dx = widget.dx;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _a,
        child: SlideTransition(
          position: Tween<Offset>(begin: Offset(_dx, 0.0), end: Offset.zero)
              .animate(_a),
          child: widget.child,
        ),
      );
}

extension _WfTextCrumbPart on _ErFlowHomeWidgetState {
  /// bottom sheet ยืนยันลบข้อมูลช่อง: ภาพกระดาษ + ถังขยะ (top offset) · หัวข้อ · คำเตือน
  /// ปุ่มเต็มกว้าง ยกเลิก (ไม่มีขอบ) | ลบ (พื้นเทา surface)
  /// ออกจากหน้าข้อเสนอ AI ที่เลือกไว้แล้ว: dialog กระดาษชุดเดียวกับยืนยันลบ (ไอคอน AI แทนถังขยะ)
  Future<bool> _wfConfirmReplace(String title) => _wfTextConfirmDelete(title,
      heading: 'ข้อมูล $title จะยังไม่ถูกบันทึก',
      sub: 'คำวินิจฉัยที่เลือกจาก AI จะไม่ถูกบันทึกลง $title',
      action: 'ออก',
      icon: Icons.auto_awesome_rounded);

  Future<bool> _wfTextConfirmDelete(String title,
          {String? heading,
          String? sub,
          String action = 'ลบ',
          IconData icon = Icons.delete_outline_rounded}) async =>
      await _paperAsk<bool>(
        heading: heading ?? 'คุณต้องการลบข้อมูล $title ใช่หรือไม่',
        sub: sub ?? 'เมื่อดำเนินการแล้วไม่สามารถแก้ไขได้',
        icon: icon,
        actions: [('ยกเลิก', false, false), (action, true, true)],
      ) ==
      true;

  /// dialog กระดาษกลางของ ER (ตัวจริง = _paperDialog ระดับไฟล์ ใช้ได้ทั้งในและนอก state หลัก)
  Future<T?> _paperAsk<T>({
    required String heading,
    String? sub,
    Widget? body,
    IconData icon = Icons.delete_outline_rounded,
    Color? tone,
    required List<(String, T, bool)> actions,
  }) =>
      _paperDialog<T>(context,
          heading: heading,
          sub: sub,
          body: body,
          icon: icon,
          tone: tone,
          actions: actions);

  /// breadcrumb หน้าย่อยพิมพ์ (กติกาเดียวกับ _soEditCrumb): ขั้นก่อนหน้า = ปุ่มเส้นขอบเล็ก
  /// (แตะ = ยกเลิกกลับ) · คั่นด้วย / · ชื่อช่องปัจจุบัน
  /// หน้าย่อยซ้อนในขั้นที่เปิดอยู่: (ชื่อหน้าย่อย, กลับ) · null = ไม่ได้อยู่หน้าย่อย
  /// มือถือใช้แทน breadcrumb: hero หุบเป็นแถบบน ปุ่มกลับ + ชื่อหน้าย่อย ไม่มีภาพ
  /// (ผู้ใช้ 2026-12-11 "หน้าย่อย ๆ แบบนี้ไม่ต้องมี hero และให้ใส่ชื่อ menu บนเป็นชื่อรายการ")
  (String, VoidCallback)? _wfNestedNav() {
    if (!_wfReady) return null;
    final seq = _uiSeq;
    if (seq.isEmpty) return null;
    final cur = seq[_uiIdx.clamp(0, seq.length - 1)];
    // รับคำสั่งแพทย์ (พยาบาล): หน้าบันทึกรายการ = หน้าย่อยซ้อน (มือถือ: แถบบน กลับ + ชื่อรายการ
    // ไม่มี hero/breadcrumb/จุดบอกหน้า · ผู้ใช้ 2026-12-16 "flow รับคำสั่งของพยบยังไม่ mobile")
    if (_steps[_speechStep].$2 == 'รับคำสั่งแพทย์') {
      if (_recvOpen case final t?) return (t, _recvBack);
      // ในแฟ้ม (One Day / Continuation) และในหมวด = หน้าย่อยซ้อนเช่นกัน · กลับ = ชั้นก่อนหน้า
      if (_recvCat case final c?) {
        return (
          c.startsWith('ยา') ? 'การให้ยา' : c.split(' /').first,
          () => setState(() => _recvCat = null)
        );
      }
      if (_recvSec case final sec?) {
        return (
          sec,
          () => setState(() {
                _recvSec = null;
                _recvCat = null;
              })
        );
      }
    }
    // สังเกตอาการ (พยาบาล) มือถือ: หน้ากิจกรรม / หน้าข้อวินิจฉัย = หน้าย่อยซ้อน
    // (หน้าพิมพ์ข้อความที่เปิดทับอยู่ = ชื่อหน้าพิมพ์ก่อน)
    if (_obsPhoneNest case final n?) {
      if (_wfText case final r? when !_wfTextSheet) {
        return (r.title, () => _wfTextClose(null));
      }
      return n;
    }
    if (_pageCount(seq) <= 1 || _pageAt(seq) <= 0) return null;
    if (_wfText case final r? when !_wfTextSheet) {
      return (r.title, () => _wfTextClose(null));
    }
    if (_dispPickNested) return ('เลือกสภาพผู้ป่วย', _dispPickClose);
    if (_soPickNested) {
      final it = _soEditItem;
      return (
        it == null ? 'เทมเพลต' : (it.cat == 'Lab' ? _soLabFormOf(it) : it.name),
        _soPickClose
      );
    }
    if (_peDrawNested) {
      return (
        _peTplOpen
            ? 'เลือกภาพ'
            : _peDraftAt >= 0
                ? 'แก้ภาพ ${_peDraft?.name ?? ''}'
                : _peDraft?.name ?? 'วาดภาพ',
        _peDrawClose
      );
    }
    if (_peSysNested) return ('เลือกผลแต่ละระบบ', _peSysClose);
    if (_peNoteNested) {
      return (
        (_peNoteBackup ?? '').trim().isEmpty
            ? 'เพิ่มบันทึกการตรวจ'
            : 'แก้บันทึกการตรวจ',
        _peNoteCancel
      );
    }
    if (_dxNested) {
      return (
        _noteEdit
            ? 'Doctor Note'
            : _reDiagOpen
                ? 'Re-Diag'
                : (_dxEdit ?? -1) < 0
                    ? 'เพิ่ม Diagnosis Text'
                    : 'แก้ Diagnosis Text',
        () => setState(() {
              _dxEdit = null;
              _reDiagOpen = false;
              _noteEdit = false;
            })
      );
    }
    if (_hpiNested) {
      return (
        (_filled[_speechStep]['HPI'] ?? '').trim().isEmpty
            ? 'เพิ่ม HPI'
            : 'แก้ HPI',
        () => setState(() => _hpiEdit = false)
      );
    }
    if (_procNested) {
      return (
        (_procEdit ?? -1) < 0 ? 'เพิ่มหัตถการ' : 'แก้หัตถการ',
        _procCancelEdit
      );
    }
    if (cur.data['appt'] == true && _apptEditing && !_apptInline) {
      return (
        _apptDraft?.editing == null ? 'นัดหมายใหม่' : 'แก้นัดหมาย',
        () => setState(_apptClose)
      );
    }
    return null;
  }

  Widget _wfTextCrumb(_WfText r) => Padding(
        // ขอบซ้าย 16 ตรงกับหัวข้อและกล่องพิมพ์ของหน้าย่อย
        padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 6.0),
        child: Row(children: [
          Material(
            color: _panel,
            shape: const StadiumBorder(
                side: BorderSide(color: Color(0xFFDADCE0), width: 0.5)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _wfTextClose(null),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10.0, 4.0, 10.0, 4.0),
                child: Text(_steps[_speechStep].$2,
                    style: _t(11.5, color: _ink3, weight: FontWeight.w500)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Transform.rotate(
              angle: -1.2,
              child: const Icon(Icons.horizontal_rule_rounded,
                  size: 16.0, color: _g5),
            ),
          ),
          Expanded(
            child: Text(r.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(14.0, color: _inkTitle, weight: FontWeight.w600)),
          ),
        ]),
      );
}

/// breadcrumb ส่วนหน้า (หลักการเดียวกับ _soEditCrumb): ปุ่มเส้นขอบเล็ก แตะ = กลับ
class _CrumbPrev extends StatelessWidget {
  const _CrumbPrev(this.text, {required this.onTap});
  final String text;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: _panel,
        shape: const StadiumBorder(
            side: BorderSide(color: Color(0xFFDADCE0), width: 0.5)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10.0, 4.0, 10.0, 4.0),
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: _fontFam,
                    fontFamilyFallback: _fontFb,
                    fontSize: 11.5 * _txtScale,
                    color: _ink3,
                    fontWeight: _minW(FontWeight.w500))),
          ),
        ),
      );
}

/// ตัวคั่น breadcrumb: / (เส้นเฉียงน้ำหนักเท่าไอคอนอื่น)
class _CrumbSep extends StatelessWidget {
  const _CrumbSep();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Transform.rotate(
          angle: -1.2,
          child:
              const Icon(Icons.horizontal_rule_rounded, size: 16.0, color: _g5),
        ),
      );
}

extension _WfFootSidePart on _ErFlowHomeWidgetState {
  /// ปุ่มข้างปุ่มหลักใน footer (ย้อนกลับซ้าย · ไปหน้าสรุปขวา): เปลี่ยนหน้าแล้วปุ่มงอกออกจากขอบปุ่มหลัก
  /// ช่องกว้างจาก 0 ดันปุ่มหลักให้หดนุ่ม ๆ · ปุ่มเริ่มเล็กชิดขอบปุ่มหลัก แล้วขยายเลื่อนออกมาที่ตัว
  /// ซ่อน = ย้อนทางเดิมกลับเข้าปุ่มหลัก
  /// [mainOn] = ปุ่มหลักกดได้ (กรมท่าทึบ) · กดไม่ได้ = พื้นขาว ของเหลวจึงเริ่มสีขาวตามปุ่มหลัก
  /// ย้อนกลับใน footer แบบเดียวกับขั้นของแพทย์: ปุ่มกลม ← งอก/หดออกจากปุ่มหลัก (liquid morph)
  /// [back] null = หน้าแรก ไม่มีปุ่มย้อน (ปุ่มหลักเต็มแถว)
  Widget _wfFootBack(VoidCallback? back) => Flexible(
        fit: FlexFit.loose,
        flex: 0,
        child: _wfFootSide(
            left: true,
            show: back != null,
            child: _wfIconBtn(Icons.arrow_back_rounded, 'ย้อนกลับ', back)),
      );

  /// ปุ่มกลมขวาใน footer: ช่วยกรอกสัญญาณชีพ · แตะ = speed dial ปุ่มแคปซูล สแกนจอ / พูด
  /// ลอยขึ้นเหนือปุ่มไล่ทีละอัน (… หมุนเป็น ×) · แตะข้างนอก = หุบ
  Widget _wfFootFill(bool show) => Flexible(
        fit: FlexFit.loose,
        flex: 0,
        child: _wfFootSide(
            left: false,
            // สแกนจอและพูดใช้ AI ทั้งคู่ ปิดทั้งสองบริการ = ไม่มีปุ่มนี้
            show: show && (ErAi.can(ErAiPart.scan) || ErAi.can(ErAiPart.voice)),
            child: KeyedSubtree(
              key: _wfFillKey,
              child:
                  _wfIconBtn(Icons.more_horiz_rounded, 'ช่วยกรอก', _wfFillDial),
            )),
      );

  Future<void> _wfFillDial() async {
    final box = _wfFillKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final at = box.localToGlobal(Offset.zero) & box.size;
    HapticFeedback.selectionClick();
    final pick = await Navigator.of(context).push<int>(PageRouteBuilder(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, anim, _) {
        // เมนู morph ออกจากปุ่ม …: แผ่นขาวแผ่นเดียว ขยายจากวงกลมของปุ่มเป็นการ์ดเหนือปุ่ม
        // (ขอบขวายึดกับปุ่ม) เนื้อหาจางเข้าครึ่งหลัง · ปิด = หดกลับเข้าปุ่ม
        Widget row(int i, IconData ic, String t, String sub) => InkWell(
              onTap: () => Navigator.pop(ctx, i),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12.0, 10.0, 16.0, 10.0),
                child: Row(children: [
                  // สแกนจอ = ภาพ OCR ชุด Figma (สี CI) · อื่น = ไอคอนในวงฟ้าอ่อน
                  if (i == 0 && _vsFigmaIcon('ocr', size: 40.0) != null)
                    _vsFigmaIcon('ocr', size: 40.0)!
                  // พูด = ภาพไมค์สไตล์เดียวกับภาพ OCR (กรมท่า + เทากระดาษ)
                  else if (i == 1)
                    const SizedBox.square(
                        dimension: 40.0, child: CustomPaint(painter: _MicArt()))
                  else
                    Container(
                      width: 40.0,
                      height: 40.0,
                      decoration: const BoxDecoration(
                          color: Color(0xFFE2EAF8), shape: BoxShape.circle),
                      child: Icon(ic, size: 21.0, color: _blue),
                    ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t,
                              style: _t(15.0,
                                  color: _inkTitle, weight: FontWeight.w700)),
                          Text(sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _t(12.0,
                                  color: _ink3, weight: FontWeight.w500)),
                        ]),
                  ),
                ]),
              ),
            );
        final voice = ErAi.can(ErAiPart.voice);
        final scan = ErAi.can(ErAiPart.scan);
        // เปิดบริการเดียว = เมนูแถวเดียว
        const mw = 300.0;
        final mh = voice && scan ? 136.0 : 68.0;
        final target = Rect.fromLTWH(at.right - mw, at.top - 10.0 - mh, mw, mh);

        return Stack(children: [
          AnimatedBuilder(
            animation: anim,
            builder: (_, __) {
              final m = Curves.easeInOutCubic.transform(anim.value);
              final c = ((anim.value - 0.5) / 0.5).clamp(0.0, 1.0);
              return Positioned.fromRect(
                rect: Rect.lerp(at, target, m)!,
                child: Material(
                  color: _panel,
                  elevation: 10.0 * m,
                  shadowColor: const Color(0xFF0B1F5C).withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(
                      at.height / 2 + (20.0 - at.height / 2) * m),
                  clipBehavior: Clip.antiAlias,
                  child: Opacity(
                    opacity: c,
                    child: OverflowBox(
                      alignment: Alignment.bottomRight,
                      minWidth: mw,
                      maxWidth: mw,
                      minHeight: mh,
                      maxHeight: mh,
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (voice)
                              row(1, Icons.mic_none_rounded, 'พูดค่าที่วัด',
                                  'เช่น ความดัน 120 ทับ 80 ชีพจร 90'),
                            if (voice && scan)
                              const Divider(
                                  height: 1.0,
                                  indent: 64.0,
                                  endIndent: 16.0,
                                  color: Color(0xFFE8EAED)),
                            if (scan)
                              row(
                                  0,
                                  Icons.document_scanner_outlined,
                                  'สแกนจอ monitor',
                                  'ถ่ายจอเครื่องวัด ระบบอ่านค่าให้'),
                          ]),
                    ),
                  ),
                ),
              );
            },
          ),
          // ปุ่มเดิมวางทับตำแหน่งเดิม: … หมุนเป็น × (แตะ = หุบ)
          Positioned.fromRect(
            rect: at,
            child: AnimatedBuilder(
              animation: anim,
              builder: (_, __) => Material(
                color: Color.lerp(
                    const Color(0xFFE2EAF8), _blue, anim.value.clamp(0.0, 1.0)),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(ctx),
                  child: Transform.rotate(
                    angle: anim.value * math.pi / 2,
                    child: Icon(
                        anim.value > 0.5
                            ? Icons.close_rounded
                            : Icons.more_horiz_rounded,
                        size: 22.0,
                        color: Color.lerp(
                            _blue, Colors.white, anim.value.clamp(0.0, 1.0))),
                  ),
                ),
              ),
            ),
          ),
        ]);
      },
    ));
    if (!mounted || pick == null) return;
    pick == 0 ? _triVsScan() : _triVsSpeak();
  }

  Widget _wfFootSide(
          {required bool show,
          required bool left,
          required Widget child,
          bool mainOn = true}) =>
      _footSideMorph(show: show, left: left, mainOn: mainOn, child: child);
}

/// ปุ่มข้าง footer ซ้าย/ขวา แสดงอยู่ไหมในหน้าที่แล้ว (true = ซ้าย)
/// หน้าใหม่ที่ปุ่มข้างแสดงเหมือนเดิม (3 ปุ่มเหมือนกัน) = เริ่มที่เต็ม ไม่งอกซ้ำ
/// งอก/หดเฉพาะเมื่อรูปแบบ footer เปลี่ยนจริง (ใช้กับทุกหน้า: แผง workflow และหน้าพิมพ์)
final Map<bool, bool> _footSideShown = {};

/// ตัวจริงของปุ่มข้าง footer แบบ liquid morph (ใช้ทั้งแผง workflow และหน้าพิมพ์ _FtPage)
Widget _footSideMorph(
    {required bool show,
    required bool left,
    required Widget child,
    bool mainOn = true}) {
  final start = (_footSideShown[left] ?? false) ? 1.0 : 0.0;
  _footSideShown[left] = show;
  return _footSideMorphBody(
      show: show, left: left, mainOn: mainOn, start: start, child: child);
}

Widget _footSideMorphBody(
        {required bool show,
        required bool left,
        required Widget child,
        bool mainOn = true,
        double start = 0.0}) =>
    TweenAnimationBuilder<double>(
      // footer สร้างใหม่ตอนเปลี่ยนหน้า: เริ่มจากสถานะหน้าที่แล้ว (เหมือนเดิม = ไม่เล่นซ้ำ)
      tween: Tween(begin: start, end: show ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 900),
      curve: Curves.linear,
      child: child,
      builder: (context, a, child) {
        // ซ่อนอยู่ก็คงความสูงแถว 52 (เท่าตอนมีปุ่มข้าง) ปุ่มหลักจึงอยู่ระดับเดียวกันทุกหน้า
        if (a <= 0.001) return const SizedBox(width: 0.0, height: 52.0);
        const w = 52.0, gap = 10.0, r = w / 2;
        // liquid morph แบบ metaball จริง: วาดหยด + ปลายมนปุ่มหลัก แล้วเบลอ + ตัดขอบด้วยค่าความทึบ
        // รูปร่างจึงหลอมเป็นเนื้อเดียว ยืดเป็นคอ แล้วขาดออกเองอย่างนุ่ม
        // 0–0.7 ไหลออก (เร่งกลางทาง) · 0.6–1 เปลี่ยนเป็นปุ่มรอง + ไอคอนโผล่
        final out = Curves.easeInOutCubic.transform((a / 0.7).clamp(0.0, 1.0));
        final tint =
            Curves.easeInOut.transform(((a - 0.6) / 0.4).clamp(0.0, 1.0));
        final slot = (w + gap) * out;
        // หยดเริ่มตรงปลายมนปุ่มหลักพอดี (ทับกันสนิท) แล้วปุ่มหลักหดถอยออก หยดค้างอยู่ที่ช่อง
        // = เหมือนของเหลวถูกดึงแยกออกจากปลายปุ่ม (ไม่โผล่จากกลางปุ่ม)
        const dx = 0.0;
        final c1 = left ? Offset(dx + r, r) : Offset(slot - w + dx + r, r);
        final c2 = left ? Offset(slot + r, r) : Offset(-r, r);
        return SizedBox(
          width: slot,
          height: w,
          child: Stack(clipBehavior: Clip.none, children: [
            // ปุ่มหลักกดไม่ได้ (พื้นขาว): ของเหลวสีปุ่มรอง ตัดส่วนที่ล้นเข้าไปในปุ่มหลักทิ้ง
            // = หยดงอกออกจากขอบปุ่มหลัก ไม่เป็นก้อนสีทับในปุ่มขาว
            if (tint < 1.0)
              Positioned(
                left: -w - 24.0,
                right: -w - 24.0,
                top: -24.0,
                bottom: -24.0,
                // ตัดส่วนที่ล้นเข้าไปในปุ่มหลักเสมอ: สีของเหลวเปลี่ยนไปเป็นสีปุ่มรอง
                // ถ้าไม่ตัดจะเห็นเป็นแถบสีอ่อนทับปลายปุ่มหลัก
                child: ClipPath(
                  // ตัดตามรูปปุ่มหลักจริง (แคปซูลสูง 48) = ของเหลวไม่ทับปุ่มหลัก ขอบรับกับปลายมนพอดี
                  clipper: _GooClip(
                      c2 +
                          Offset(left ? 24.0 - 26.0 : 26.0 - 24.0, 0.0) +
                          Offset(w + 24.0, 24.0),
                      left),
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 1.0 - tint,
                      child: ColorFiltered(
                        // ตัดขอบ: alpha ×20 − 9 → ขอบคมหลังเบลอ (หยดหลอมรวมกัน)
                        colorFilter: const ColorFilter.matrix([
                          1, 0, 0, 0, 0, //
                          0, 1, 0, 0, 0, //
                          0, 0, 1, 0, 0, //
                          0, 0, 0, 20, -9 * 255,
                        ]),
                        child: ImageFiltered(
                          imageFilter:
                              ui.ImageFilter.blur(sigmaX: 7.0, sigmaY: 7.0),
                          child: CustomPaint(
                            painter: _GooNeck(
                                c1 + Offset(w + 24.0, 24.0),
                                c2 + Offset(w + 24.0, 24.0),
                                // หยดเริ่มสูงเท่าปุ่มหลัก (48) แล้วพองเป็นปุ่มกลม 52
                                24.0 + 2.0 * out,
                                left,
                                // สีของเหลว: เริ่มเท่าปุ่มหลัก แล้วค่อยกลายเป็นสีปุ่มรองตอนแยกตัว
                                // ปลายทางสีเดียวกับปุ่มจริง = สลับเป็นปุ่มจริงแบบไม่เห็นรอยต่อ
                                mainOn
                                    ? Color.lerp(
                                        _blue, const Color(0xFFE2EAF8), out)!
                                    : const Color(0xFFE6ECF6)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            OverflowBox(
              alignment: left ? Alignment.centerLeft : Alignment.centerRight,
              minWidth: w + gap,
              maxWidth: w + gap,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (!left) const SizedBox(width: gap),
                Transform.translate(
                  offset: Offset(dx, 0.0),
                  child: Opacity(opacity: tint, child: child),
                ),
                if (left) const SizedBox(width: gap),
              ]),
            ),
          ]),
        );
      },
    );

/// พื้นที่ของเหลว = ทั้งหมด ลบรูปปุ่มหลัก (แคปซูลสูง 48 ปลายมนอยู่ที่ [cap])
class _GooClip extends CustomClipper<Path> {
  const _GooClip(this.cap, this.left);
  final Offset cap;
  final bool left;
  @override
  Path getClip(Size size) {
    const rm = 24.0;
    final all = Path()..addRect(Rect.fromLTRB(-1e4, -1e4, 1e4, 1e4));
    final main = Path()
      ..addRRect(RRect.fromRectAndRadius(
          left
              ? Rect.fromLTRB(
                  cap.dx - rm, cap.dy - rm, cap.dx + 4000.0, cap.dy + rm)
              : Rect.fromLTRB(
                  cap.dx - 4000.0, cap.dy - rm, cap.dx + rm, cap.dy + rm),
          const Radius.circular(rm)));
    return Path.combine(PathOperation.difference, all, main);
  }

  @override
  bool shouldReclip(_GooClip o) => o.cap != cap || o.left != left;
}

/// ชิ้นของเหลวก่อนเบลอ/ตัดขอบ: หยด (c1) + ปลายมนปุ่มหลัก (c2) ต่อด้วยลำตัวปุ่มหลักเข้าไป
/// ระยะใกล้ = หลอมเป็นเนื้อเดียว · ห่าง = คอบางจนขาด (ทำโดย filter ไม่ต้องคำนวณรูปคอเอง)
class _GooNeck extends CustomPainter {
  _GooNeck(this.c1, this.c2, this.r, this.left, this.color);
  final Offset c1, c2;
  final double r;
  final bool left;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    canvas.drawCircle(c1, r, p);
    // ปลายปุ่มหลักสูง 48 (หยด 52): ใช้รัศมีของปุ่มหลักจริง ไม่ให้ชิ้นของเหลวสูงเกินปุ่ม (เป็นปุ่มนูน)
    const rm = 24.0;
    final cm = c2 + Offset(left ? rm - 26.0 : 26.0 - rm, 0.0);
    canvas.drawCircle(cm, rm, p);
    // ลำตัวปุ่มหลักเข้าไปแค่ช่วงสั้น (ซ่อนใต้/ในปุ่มจริง สูงไม่เกินปุ่ม)
    canvas.drawRect(
        left
            ? Rect.fromLTRB(cm.dx, cm.dy - rm, cm.dx + 40.0, cm.dy + rm)
            : Rect.fromLTRB(cm.dx - 40.0, cm.dy - rm, cm.dx, cm.dy + rm),
        p);
  }

  @override
  bool shouldRepaint(_GooNeck o) =>
      o.c1 != c1 || o.c2 != c2 || o.color != color;
}

/// dialog กระดาษกลางของ ER (ใช้กับทุก dialog ยืนยัน/แจ้งเตือน): ภาพกระดาษลอยเหนือขอบบน
/// + ไอคอนเด้งที่มุมพับ · หัว + บรรทัดรอง จัดกลาง · ปุ่ม 1–2 ปุ่ม = แถวเดียว · 3 ปุ่ม = เรียงลง
/// [actions] = (ข้อความ, ค่าที่คืน, ปุ่มหลัก) · ปุ่มหลัก = แคปซูลพื้นเทา (หรือสี [tone]) · อื่น = ข้อความ
/// แตะนอก dialog = คืน null
Future<T?> _paperDialog<T>(
  BuildContext context, {
  required String heading,
  String? sub,
  Widget? body,
  IconData icon = Icons.delete_outline_rounded,
  Color? tone,
  required List<(String, T, bool)> actions,
}) =>
    showDialog<T>(
        context: context,
        builder: (ctx) {
          Widget btn((String, T, bool) a) => a.$3
              ? FilledButton(
                  onPressed: () => Navigator.pop(ctx, a.$2),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46.0),
                    backgroundColor: tone ?? const Color(0xFFF4F5F7),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(a.$1,
                      textAlign: TextAlign.center,
                      style: _pt(15.0,
                          color: tone == null ? _ink2 : Colors.white,
                          weight: FontWeight.w600)))
              : TextButton(
                  onPressed: () => Navigator.pop(ctx, a.$2),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(46.0),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(a.$1,
                      textAlign: TextAlign.center,
                      style: _pt(15.0, color: _ink2, weight: FontWeight.w600)));
          return Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0.0,
              insetPadding: const EdgeInsets.symmetric(horizontal: 40.0),
              child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxWidth:
                          body != null || actions.length > 2 ? 360.0 : 300.0),
                  // เว้นบนให้ภาพกระดาษลอยเหนือขอบการ์ด (top offset)
                  child: Padding(
                    padding: const EdgeInsets.only(top: 48.0),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.all(Radius.circular(20.0)),
                      ),
                      padding: const EdgeInsets.fromLTRB(24.0, 0.0, 24.0, 20.0),
                      child: Stack(clipBehavior: Clip.none, children: [
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // ไอคอนเด้งมุมพับลงมาถึง 78 + สระบนภาษาไทยของหัวข้อ = เว้นถึง 88 ไม่ทับกัน
                              // (ผู้ใช้ 2026-12-16 "text ไม่ควรโดนทับ")
                              const SizedBox(height: 88.0),
                              Text(heading,
                                  textAlign: TextAlign.center,
                                  style: _pt(18.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w700)),
                              if (sub != null) ...[
                                const SizedBox(height: 6.0),
                                Text(sub,
                                    textAlign: TextAlign.center,
                                    style: _pt(14.0,
                                        color: _ink2, weight: FontWeight.w500)),
                              ],
                              if (body != null) ...[
                                const SizedBox(height: 12.0),
                                body,
                              ],
                              const SizedBox(height: 22.0),
                              if (actions.length <= 2)
                                Row(children: [
                                  for (final (i, a) in actions.indexed) ...[
                                    if (i > 0) const SizedBox(width: 10.0),
                                    Expanded(child: btn(a)),
                                  ],
                                ])
                              else
                                // 3 ปุ่ม: ปุ่มหลักบนสุด แล้วปุ่มอื่นเรียงลง
                                Column(children: [
                                  for (final a in [
                                    ...actions.where((x) => x.$3),
                                    ...actions.where((x) => !x.$3),
                                  ]) ...[
                                    btn(a),
                                    const SizedBox(height: 4.0),
                                  ],
                                ]),
                            ]),
                        // ภาพกระดาษลอยเหนือขอบบนแผ่น (top offset) กลางแผ่น + ไอคอนเด้งที่มุมพับ
                        Positioned(
                          top: -48.0,
                          left: 0.0,
                          right: 0.0,
                          child: Center(
                            child: SizedBox(
                              width: 152.0,
                              height: 114.0,
                              child: Stack(clipBehavior: Clip.none, children: [
                                const Positioned.fill(
                                    child: _StepPaper(index: 0)),
                                Positioned(
                                  right: 34.0,
                                  bottom: -12.0,
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0.0, end: 1.0),
                                    duration: const Duration(milliseconds: 900),
                                    curve: const Interval(0.45, 1.0,
                                        curve: Curves.elasticOut),
                                    builder: (_, a, child) => Transform.scale(
                                        scale: a,
                                        child: Transform.rotate(
                                            angle: -0.35 * (1.0 - a),
                                            child: child)),
                                    child: DecoratedBox(
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFF4F5F7),
                                        shape: BoxShape.circle,
                                        border: Border.fromBorderSide(
                                            BorderSide(
                                                color: Colors.white,
                                                width: 3.0)),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Icon(icon,
                                            size: 22.0, color: _ink2),
                                      ),
                                    ),
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  )));
        });

/// ตัวอักษรของ dialog กระดาษ (ฟังก์ชันระดับไฟล์ ใช้นอก state หลักได้) ชุดเดียวกับ _t ของแอป
TextStyle _pt(double size,
        {Color color = _ink, FontWeight weight = FontWeight.w500}) =>
    TextStyle(
        fontFamily: _fontFam,
        fontFamilyFallback: _fontFb,
        fontSize: size * _txtScale,
        color: color,
        fontWeight: _minW(weight),
        height: _fontLineH,
        leadingDistribution: TextLeadingDistribution.even);

/// เหรียญภาพหมวดในแถวแฟ้มรับคำสั่ง = เหรียญ 3D ชุดเดียวกับหน้าคำสั่งแพทย์ (_SoStatusCoin โทนเทาขาวแบบ wait)
/// หน้าเหรียญว่าง แล้ววางรูปทับด้วยมุมเอียงเดียวกับเหรียญ
/// ตอนเข้า: เหรียญหมุนกลับหน้า (tilt -1.4 → 0.55) + หล่นลงเล็กน้อย + จางเข้า ไล่ทีละเหรียญตาม [i]
Widget _recvAvatar(Widget child, {int i = 0}) => SizedBox(
      width: 40.0,
      height: 40.0,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: Duration(milliseconds: 520 + 90 * i),
        curve: Interval((90 * i) / (520 + 90 * i), 1.0),
        builder: (_, t, __) {
          final p = Curves.easeOutBack.transform(t);
          final tilt = -1.4 + 1.95 * p;
          return Opacity(
            opacity: Curves.easeOut.transform((t * 2.0).clamp(0.0, 1.0)),
            child: Transform.translate(
              offset:
                  Offset(0.0, -10.0 * (1.0 - Curves.easeOutCubic.transform(t))),
              child: Center(
                child: SizedBox.square(
                  dimension: 36.0,
                  child: Stack(children: [
                    _SoStatusCoin.label('',
                        tilt: tilt,
                        face: const [Color(0xFFF4F6FA), Color(0xFFD6DCE6)],
                        side: const [Color(0xFFBCC4D0), Color(0xFF9EA8B7)]),
                    // ด้านหลังเหรียญ (หมุนเกินครึ่ง) ไม่โชว์รูป
                    if (tilt.abs() < 1.5)
                      Positioned.fill(
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.003)
                            ..rotateY(tilt)
                            ..rotateX(0.18),
                          child: Padding(
                              padding: const EdgeInsets.all(5.0),
                              child: Center(child: child)),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );

/// ภาพไมค์คู่กับภาพ OCR (Figma 898:2316 สี CI): ฟองคำพูดเทากระดาษ + ไมค์กรมท่า
class _MicArt extends CustomPainter {
  const _MicArt();
  static const _navy = Color(0xFF001B7C);
  static const _paper = Color(0xFFF0F1F2);
  static const _shade = Color(0xFFC2C4CD);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 40.0;
    canvas.scale(k);
    // ฟองคำพูด (เทากระดาษ) เต็มกรอบเท่าภาพ OCR + หางมุมล่างซ้าย
    final bubble = Path()
      ..addRRect(RRect.fromRectAndRadius(
          const Rect.fromLTWH(2.0, 2.0, 36.0, 31.0),
          const Radius.circular(8.0)))
      ..moveTo(7.0, 31.0)
      ..lineTo(5.0, 39.0)
      ..lineTo(15.0, 32.0)
      ..close();
    canvas.drawPath(bubble, Paint()..color = _paper);
    // เงาขอบล่างฟอง
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(7.0, 29.0, 26.0, 2.4),
            const Radius.circular(1.2)),
        Paint()..color = _shade);
    // ไมค์ (ย่อลง เว้นขอบในฟอง): แคปซูล + ฐานโค้ง + ขาตั้ง + ฐาน
    final line = Paint()
      ..color = _navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(16.75, 8.5, 6.5, 10.5),
            const Radius.circular(3.25)),
        Paint()..color = _navy);
    canvas.drawArc(const Rect.fromLTWH(13.75, 10.5, 12.5, 10.5), 0.12,
        3.14159 - 0.24, false, line);
    canvas.drawLine(const Offset(20.0, 21.0), const Offset(20.0, 23.5), line);
    canvas.drawLine(const Offset(17.0, 23.5), const Offset(23.0, 23.5), line);
  }

  @override
  bool shouldRepaint(covariant _MicArt old) => false;
}
