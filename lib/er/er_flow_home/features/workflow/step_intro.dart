// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

/// หน้าแนะนำขั้น: หัวข้อใหญ่ที่ต้องทำเรียงเป็นลำดับ + คำอธิบายสั้นบรรทัดเดียว
/// ไม่อธิบายวิธีกรอกทุกอย่าง · ชื่อขั้น → [(ไอคอน, สิ่งที่ต้องทำ, ทำอะไร)]
const Map<String, List<(IconData, String, String)>> _stepHowTo = {
  // หัวข้อ = คำนามสั้น ๆ · คำอธิบาย = ตัวอย่างสิ่งที่ต้องกรอก
  'ซักประวัติ': [
    (
      Icons.record_voice_over_outlined,
      'อาการสำคัญ',
      'ทวนอาการจากจุดส่งตรวจ แก้ให้ตรงกับที่ซักได้'
    ),
    (
      Icons.monitor_heart_outlined,
      'สัญญาณชีพ',
      'ความดัน ชีพจร การหายใจ อุณหภูมิ SpO₂ รอบเอว'
    ),
    (
      Icons.warning_amber_outlined,
      'แพ้ยา สูบบุหรี่ ดื่มสุรา',
      'ยาที่แพ้ สูบบุหรี่หรือไม่ ดื่มสุราหรือไม่'
    ),
  ],
  'คัดกรอง': [
    (
      Icons.fact_check_outlined,
      'ข้อมูลรับเข้า',
      'อาการสำคัญ สัญญาณชีพ ระดับความเร่งด่วน'
    ),
  ],
  'ประวัติ HPI': [
    (
      Icons.notes_outlined,
      'ประวัติการเจ็บป่วยปัจจุบัน',
      'เริ่มมีอาการเมื่อไร อาการเป็นอย่างไร รักษาอะไรมาแล้ว'
    ),
  ],
  'ตรวจร่างกาย': [
    (
      Icons.rule_outlined,
      'ผลตรวจร่างกาย (PE)',
      'ปกติ ผิดปกติ หรือไม่ได้ตรวจ ในแต่ละระบบ'
    ),
    (
      Icons.edit_note_rounded,
      'บันทึกการตรวจแบบละเอียด',
      'พิมพ์ผลตรวจเพิ่มเติมแบบอิสระ'
    ),
    (
      Icons.record_voice_over_outlined,
      'ทบทวนระบบ (ROS)',
      'เช่น ระบบหายใจ หัวใจ ทางเดินอาหาร'
    ),
  ],
  'หัตถการ': [
    (
      Icons.medical_services_outlined,
      'บันทึกหัตถการ',
      'เช่น เย็บแผล ใส่เฝือก ผู้สั่งและผู้ทำ'
    ),
    (Icons.qr_code_2_rounded, 'รหัสหัตถการ', 'ICD-9-CM ของหัตถการที่ทำ'),
  ],
  // ตรงกับหน้าย่อย 2 หน้า (แบบหน้าแนะนำซักประวัติ)
  'วินิจฉัย': [
    (
      Icons.assignment_outlined,
      'บันทึกคำวินิจฉัยและรหัสโรค',
      'คำวินิจฉัยและรหัส ICD-10 เลือกจาก Dr.Note ได้ในแตะเดียว'
    ),
    (
      Icons.edit_note_rounded,
      'ข้อมูลเพิ่มเติม',
      'รหัสหัตถการ ICD-9-CM และ Doctor Note ไม่บังคับ'
    ),
  ],
  'สั่งการรักษา': [
    (
      Icons.playlist_add_check_outlined,
      'ชุดคำสั่ง (Standing Order)',
      'เช่น ชุดเจ็บหน้าอก ชุดปวดท้อง'
    ),
    (
      Icons.medication_outlined,
      'Order for One Day',
      'คำสั่งครั้งเดียว เช่น แล็บ เอกซเรย์ ยาเข็มแรก'
    ),
    (
      Icons.event_repeat_outlined,
      'Order for Continuation',
      'คำสั่งต่อเนื่อง เช่น วัดสัญญาณชีพ ยาตามรอบ'
    ),
  ],
  'จำหน่าย': [
    (
      Icons.assignment_turned_in_outlined,
      'ผลการรักษา',
      'สภาพผู้ป่วย และวิธีจำหน่าย เช่น กลับบ้าน รับไว้ ส่งต่อ'
    ),
    (Icons.schedule_outlined, 'เวลาออกจากห้อง', 'วันที่ และเวลาที่ผู้ป่วยออก'),
  ],
  'สัญญาณชีพ': [
    (
      Icons.monitor_heart_outlined,
      'สัญญาณชีพ',
      'ความดัน ชีพจร การหายใจ อุณหภูมิ SpO₂ รอบเอว'
    ),
  ],
  'ความรุนแรง AIS': [
    (
      Icons.personal_injury_outlined,
      'คะแนน AIS',
      'คะแนนการบาดเจ็บของแต่ละส่วน เช่น ศีรษะ ทรวงอก'
    ),
  ],
  'รับคำสั่งแพทย์': [
    (
      Icons.playlist_add_check_outlined,
      'รับคำสั่งตามหมวด',
      'ยา/เวชภัณฑ์ Lab X-ray หัตถการ แตะ "รับคำสั่ง" ทีละรายการ หรือรับทั้งหมวด'
    ),
    (
      Icons.fact_check_outlined,
      'ตรวจทานแล้วบันทึก',
      'ดูรายการที่รับแล้วและที่ยังรออยู่ก่อนบันทึก'
    ),
  ],
  // ขั้น Observe (พยาบาล): ฟอร์มบันทึกสังเกตอาการชุดเดียวกับหน้า Observe 2026-10-20
  'สังเกตอาการ': [
    // หน้าละหมวดแบบฟอร์มอุบัติเหตุ (ชื่อเดียวกับ stepper ของฟอร์ม Observe)
    (
      Icons.login_rounded,
      'ข้อมูลการรับเข้า',
      'เวลาเริ่ม ที่สังเกตอาการ และแพทย์ผู้สั่ง'
    ),
    (
      Icons.monitor_heart_outlined,
      'กิจกรรมทางพยาบาล',
      'เพิ่มกิจกรรมที่ต้องติดตาม ตั้งจำนวนรอบ แล้วบันทึกผลแต่ละครั้ง'
    ),
    (
      Icons.flag_outlined,
      'จบการสังเกตอาการ',
      'ผลลัพธ์ เวลาออก หมายเหตุ และวินิจฉัยทางการพยาบาล'
    ),
  ],
  'การพยาบาล': [
    (
      Icons.volunteer_activism_outlined,
      'กิจกรรมการพยาบาล',
      'เช่น ให้ยา เช็ดตัวลดไข้ ดูแลแผล และผลหลังทำ'
    ),
  ],
  // ตรงกับ stepper ของฟอร์ม: สภาพผู้ป่วย → วันเวลาออก
  'ออกจาก ER': [
    (
      Icons.logout_outlined,
      'สภาพผู้ป่วย',
      'Admit Refer กลับบ้าน หรืออื่น ๆ ถ้า Admit เขียนการส่งต่อ (SBAR) ให้วอร์ด'
    ),
    (
      Icons.schedule_outlined,
      'วันเวลาออก',
      'วันและเวลาที่ผู้ป่วยออกจากห้องฉุกเฉิน'
    ),
  ],
};

extension _FeaturesWorkflowStepIntroPart on _ErFlowHomeWidgetState {
  /// ลำดับขั้นที่แสดงจริง (เลขขั้นตามรายการข้อมูล)
  /// แพทย์: ขั้น 0 เดิม "ทบทวนเคส" (ซ่อนไว้) ทีมเปลี่ยนเป็น "คัดกรอง" (ข้อมูลรับเข้า) จึงแสดงกลับมา
  /// "อุบัติเหตุ" (6) ต่อท้ายรายการแต่แสดงหลัง HPI
  /// เลขขั้นเดิมจึงไม่เลื่อน (HPI = 1 ตรวจร่างกาย = 2 ...) โค้ดที่อ้างเลขขั้นยังถูก
  /// พยาบาลในห้องฉุกเฉิน: ซักประวัติ (7) เป็นขั้นแรก แล้วคัดกรอง (6) ตรวจร่างกาย (8)
  /// แพทย์: "สั่งการรักษา" (5) มาก่อน "หัตถการ" (3) และ "วินิจฉัย" (4) · เลขขั้นเดิมไม่ขยับ
  List<int> get _stepOrder => switch (ErSession.instance.role) {
        // สัญญาณชีพ (0) รวมอยู่ในซักประวัติแล้ว ไม่แสดงเป็นขั้นแยก
        // ขั้นแพทย์ (HPI 9 สั่งการรักษา 10 หัตถการ 11 วินิจฉัย 12) พยาบาลคีย์แทนได้ 2026-10-20
        // AIS (1) เอาออก 2026-11-10: กรอกที่ อุบัติเหตุ > ความรุนแรง ที่เดียว (ใช้คำนวณ ISS)
        // ไม่ซ้ำสองที่ ข้อมูลไม่แยกกัน · ขั้นยังอยู่ใน _nurseSteps (เลขขั้นอื่นไม่เลื่อน)
        // สังเกตอาการ + การพยาบาล ยุบเป็นขั้น Observe (3) 2026-10-20: การพยาบาล (4) ไม่แสดง
        // Observe (3) แสดงเฉพาะผู้ป่วยสถานะสังเกตอาการ 2026-11-12
        ErRole.nurse => [
            7,
            6,
            9,
            8,
            10,
            11,
            12,
            2,
            if (_caseP().stage == _Stage.observe) 3,
            5,
          ],
        // คัดกรอง (0) เอาออกจากเมนูแพทย์ 2026-10-19: พยาบาลยืนยันข้อมูลรับเข้าแทน
        // สั่งการรักษา (5) ขึ้นก่อนหัตถการ (3) 2026-10-19
        // จำหน่าย (6) เอาออกจากเมนูแพทย์ 2026-10-19
        ErRole.doctor => const [1, 2, 5, 3, 4],
        _ => [for (var i = 0; i < _steps.length; i++) i],
      };

  /// ขั้นแรกที่แสดง · จำนวนขั้น · ลำดับที่แสดงของขั้น (เริ่ม 0)
  int get _firstStep => _stepOrder.first;
  int get _stepCount => _stepOrder.length;
  int _stepPos(int i) => _stepOrder.indexOf(i);

  /// ขั้นบนป้ายชื่อขั้น: ขั้นที่เปิดอยู่อาจไม่อยู่ในเมนู (เช่น Observe ของผู้ป่วยที่ยังไม่เข้าสังเกตอาการ)
  /// = ป้ายมีชื่อขั้นนั้นเสมอ ไม่เป็นป้ายว่าง (ผู้ใช้ 2026-12-24)
  List<int> _stepSignOrder(int step) =>
      _stepOrder.contains(step) ? _stepOrder : [step];

  /// ขั้นถัดไป/ก่อนหน้าตามลำดับที่แสดง · ไม่มี = null
  int? _stepNext(int i) {
    final p = _stepPos(i);
    return p >= 0 && p < _stepCount - 1 ? _stepOrder[p + 1] : null;
  }

  int? _stepPrev(int i) {
    final p = _stepPos(i);
    return p > 0 ? _stepOrder[p - 1] : null;
  }

  bool _stepLast(int i) => _stepPos(i) == _stepCount - 1;

  /// ป้ายบอกทางของขั้น (ชื่อขั้น + ไอคอน) ขนาดเล็ก วางขวาของหัวการ์ดคำแนะนำ
  /// มุมเอียง/perspective เดิมของป้าย · สลิงถูกตัดที่ขอบบนกล่องป้าย
  Widget _stepSign() {
    final step = _speechStep;
    final order = _stepSignOrder(step);
    return _waySignHero(
      // มือถือ: ไม่มี motion ไล่ชื่อจากขั้นก่อน (text swap) · key แยกต่อขั้น ป้ายขึ้นชื่อขั้นนี้ทันที
      // (ผู้ใช้ 2026-12-10)
      // ขั้นนอกเมนู = key ของตัวเอง (รายชื่อบนป้ายคนละชุด)
      key: _ptPhone || !_stepOrder.contains(step)
          ? ValueKey('sign-step-$step')
          : null,
      name: _stepShown(_steps[step].$2),
      names: [for (final i in order) _stepShown(_steps[i].$2)],
      icons: [for (final i in order) _steps[i].$1],
      iconPaths: [for (final i in order) _solarSteps[_steps[i].$2]?.$2],
      done: [
        for (final i in order)
          _clyStep(i).$2 > 0 && _clyStep(i).$1 == _clyStep(i).$2
      ],
      at: order.indexOf(step),
    );
  }

  /// ป้ายบอกทางขนาด hero (ใช้ร่วมกับฟอร์มที่ไม่ได้อยู่ใน _steps เช่น อุบัติเหตุ)
  Widget _waySignHero({
    Key? key,
    required String name,
    required List<String> names,
    required List<IconData> icons,
    required List<List<(String, bool, bool)>?> iconPaths,
    required List<bool> done,
    required int at,
  }) {
    const rowH = 50.0;
    final base = _t(16.0, color: Colors.white, weight: FontWeight.w700);
    return SizedBox(
      width: 300.0,
      height: 92.0,
      child: ClipRect(
        child: LayoutBuilder(builder: (context, box) {
          // ชื่อยาว: ย่อตัวอักษรให้เต็มชื่อในป้าย (ไม่ตัด ...)
          const fixed = rowH * (0.34 + 0.2 + 0.55 + 0.6) + 8.0;
          final tp = TextPainter(
              text: TextSpan(text: name, style: base),
              maxLines: 1,
              textDirection: TextDirection.ltr)
            ..layout();
          final k = ((box.maxWidth / 1.12 - fixed) / tp.width).clamp(0.6, 1.0);
          return _WaySign(
            key: key ?? const ValueKey('sign-steps'),
            names: names,
            icons: icons,
            iconPaths: iconPaths,
            done: done,
            at: at,
            busy: false,
            rowH: rowH,
            cable: 30.0,
            tilt: 0.75,
            depth: 0.0022,
            style: base.copyWith(fontSize: 16.0 * k),
            numStyle: _num(9.5, color: Colors.white),
          );
        }),
      ),
    );
  }

  /// หน้าคำแนะนำ (หน้าแรกของขั้น): จุดประสงค์ · ช่องที่ต้องกรอก · วิธีใช้ · เริ่ม
  Widget _stepIntro() {
    final step = _speechStep;
    final (icon, name) = _steps[step];
    // Observe: ป้ายเป็นชื่อเมนูย่อยที่เลือกในราง (แบบหน้าแนะนำขั้นย่อยของอุบัติเหตุ)
    final obsSub =
        name == 'สังเกตอาการ' ? _obsRailSubs[_obsRailSub.value] : null;
    return _stepIntroView(
      sign: obsSub == null
          ? _stepSign()
          : _waySignHero(
              name: obsSub,
              names: [obsSub],
              icons: [icon],
              iconPaths: [_solarSteps[name]?.$2],
              done: const [false],
              at: 0,
            ),
      // ลายน้ำ = ไอคอน Phosphor (Fill) ของขั้น ชุดเดียวกับรางขั้น
      mark: _solarSteps[name] != null
          ? _SolarIcon('',
              size: 112.0,
              color: _blue.withValues(alpha: 0.1),
              paths: _solarSteps[name]!.$2)
          : Icon(icon, size: 112.0, color: _blue.withValues(alpha: 0.1)),
      // Observe: หัวข้อของเมนูย่อยที่เลือกในราง (สังเกตอาการ · สรุปผล)
      items: name == 'สังเกตอาการ'
          ? _obsSubIntro[_obsRailSub.value]
          : [
              for (final (_, t, d)
                  in _stepHowTo[name] ?? const <(IconData, String, String)>[])
                (t, d)
            ],
      // สั่งการรักษา: ดูวิธีใช้แบบ walkthrough (สปอตไลต์ทีละจุดบนหน้าจริง) · ปุ่มขอบเต็มกว้างแบบปุ่มรอง
      // การ์ดวิธีใช้: ภาพตัวอย่างเล่นวนอยู่ (แบบ thumbnail วิดีโอ) · แตะ = เปิดวิธีใช้เต็ม
      // (ผู้ใช้ 2026-11-30 "อยากให้ทำเป็นการ์ดแล้วมี preview video เล่นอยู่ คล้าย ๆ thumbnail")
      extra: name == 'สั่งการรักษา'
          ? _Press(
              radius: 14.0,
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  _wtOrdersFromIntro();
                },
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(14.0),
                    border:
                        Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                  ),
                  // 2 คอลัมน์: ข้อความซ้าย · ภาพตัวอย่างขวา ขอบภาพฟุ้งจางหาพื้นการ์ด
                  // (ผู้ใช้ 2026-11-30 "เอาแบบ column layout และเพิ่มฟุ้ง ๆ ที่ video")
                  child: SizedBox(
                    height: 112.0,
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                  16.0, 14.0, 4.0, 14.0),
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      const Icon(Icons.play_circle_rounded,
                                          size: 18.0, color: _blue),
                                      const SizedBox(width: 6.0),
                                      Text('ดูวิธีใช้งาน',
                                          style: _t(15.0,
                                              color: _inkTitle,
                                              weight: FontWeight.w700)),
                                    ]),
                                    const SizedBox(height: 4.0),
                                    Text(
                                        'ตั้งแต่เลือกชุดคำสั่ง จนพยาบาลรับคำสั่ง 6 ขั้น',
                                        style: _t(12.5,
                                            color: _ink2,
                                            weight: FontWeight.w500)),
                                  ]),
                            ),
                          ),
                          Expanded(
                            flex: 6,
                            child: IgnorePointer(
                              child: ShaderMask(
                                blendMode: BlendMode.dstIn,
                                shaderCallback: (r) => const RadialGradient(
                                  center: Alignment(0.25, 0.0),
                                  radius: 0.95,
                                  colors: [
                                    Colors.white,
                                    Colors.white,
                                    Color(0x00FFFFFF)
                                  ],
                                  stops: [0.0, 0.45, 1.0],
                                ).createShader(r),
                                child: ShaderMask(
                                  blendMode: BlendMode.dstIn,
                                  shaderCallback: (r) => const LinearGradient(
                                    colors: [
                                      Color(0x00FFFFFF),
                                      Colors.white,
                                      Colors.white
                                    ],
                                    stops: [0.0, 0.35, 1.0],
                                  ).createShader(r),
                                  child: LayoutBuilder(
                                    builder: (context, box) => _SoOrderHowTo(
                                        onDone: () {},
                                        previewW: box.maxWidth,
                                        full: true),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ]),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  /// โครงหน้าคำแนะนำ: การ์ด hero (ป้าย + ลายน้ำ) · รายการสิ่งที่ต้องทำ (หัวข้อ, คำอธิบาย)
  /// [extra] = เนื้อหาเสริมใต้รายการ (เช่น อาการสำคัญจากคัดกรอง)
  Widget _stepIntroView(
      {required Widget sign,
      required Widget mark,
      required List<(String, String)> items,
      Widget? extra}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // มือถือ: ป้ายย้ายไปเป็น hero ของหน้าแล้ว (ผู้ใช้ 2026-12-10) ไม่ซ้ำในเนื้อหา
        if (!_ptPhone) ...[
          // การ์ด hero: ป้ายบอกทางของขั้น (แขวนจากขอบบน) แยกจากการ์ดคำแนะนำ
          Container(
            height: 104.0,
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            decoration: BoxDecoration(
              color: _panelSoft,
              borderRadius: BorderRadius.circular(14.0),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.topLeft,
            // มุมขวา: ไอคอนเมนูของขั้นตัวใหญ่จาง ๆ ล้นขอบการ์ด (ลายพื้น ไม่แย่งป้าย)
            // Stack เต็มการ์ด: ไอคอนชิดขวาล่าง (เลื่อนลงล้นขอบ) · ป้ายชิดซ้ายบน
            child:
                Stack(fit: StackFit.expand, clipBehavior: Clip.none, children: [
              Positioned(
                right: -4.0,
                bottom: -30.0,
                // จางลงจากบนลงล่าง ใส 0 ที่ขอบล่างการ์ด (ส่วนที่ล้นขอบถูกตัดอยู่แล้ว)
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, Colors.transparent],
                    stops: [0.0, 0.73],
                  ).createShader(r),
                  child: mark,
                ),
              ),
              Align(alignment: Alignment.topLeft, child: sign),
            ]),
          ),
          const SizedBox(height: 12.0),
        ],
        _stepIntroList(items),
        if (extra != null) ...[const SizedBox(height: 16.0), extra],
      ],
    );
  }

  /// รายการสิ่งที่ต้องทำของหน้าแนะนำ: เรียงเป็นลำดับ วงเลข + เส้นเชื่อม · หัวข้อ + คำอธิบายบรรทัดเดียว
  /// ใช้ร่วมกับหน้าแนะนำอื่น (เช่น บันทึกส่งต่อ F9)
  Widget _stepIntroList(List<(String, String)> all) => _stepIntroRows([
        // ปิด AI: ไม่ชวนให้เลือกจาก Dr.Note ที่ไม่มีแล้ว
        for (final (t, sub) in all)
          (
            t,
            ErAi.can(ErAiPart.suggest)
                ? sub
                : sub.replaceAll(' เลือกจาก Dr.Note ได้ในแตะเดียว', '')
          ),
      ]);

  Widget _stepIntroRows(List<(String, String)> items) => _Appear(
        index: 0,
        child: Builder(builder: (context) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text('เกี่ยวกับแบบฟอร์มนี้',
                      style:
                          _t(16.0, color: _inkTitle, weight: FontWeight.w600)),
                ),
                // มือถือ: รายการอยู่ในการ์ดขาวบนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15 "FFFFFF as surface")
                Container(
                  padding: _ptPhone
                      ? const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0)
                      : EdgeInsets.zero,
                  decoration: _ptPhone
                      ? BoxDecoration(
                          color: _panel,
                          borderRadius: BorderRadius.circular(16.0))
                      : null,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, (title, desc)) in items.indexed)
                          IntrinsicHeight(
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // วงเลข + เส้นต่อไปข้อถัดไป
                                  SizedBox(
                                    width: 32.0,
                                    child: Column(children: [
                                      Container(
                                        width: 32.0,
                                        height: 32.0,
                                        alignment: Alignment.center,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFE2EAF8),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text('${i + 1}',
                                            style: _num(14.0, color: _blue)),
                                      ),
                                      if (i < items.length - 1)
                                        Expanded(
                                          child: Container(
                                              width: 2.0,
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 4.0),
                                              color: const Color(0xFFE8EAED)),
                                        ),
                                    ]),
                                  ),
                                  const SizedBox(width: 14.0),
                                  Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                          top: 5.0,
                                          // ไม่มีคำอธิบาย (ชื่อข้ออย่างเดียว) = ระยะห่างแคบลง
                                          bottom: i < items.length - 1
                                              ? (desc.isEmpty ? 12.0 : 18.0)
                                              : 0.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(title,
                                              style: _t(15.0,
                                                  color: _inkTitle,
                                                  weight: FontWeight.w600)),
                                          if (desc.isNotEmpty) ...[
                                            const SizedBox(height: 3.0),
                                            Text(desc,
                                                style: _t(13.0,
                                                    color: _ink3,
                                                    weight: FontWeight.w500,
                                                    height: 1.35)),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ]),
                          ),
                      ]),
                ),
              ]);
        }),
      );
}
