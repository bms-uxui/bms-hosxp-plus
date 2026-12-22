// ignore_for_file: invalid_use_of_protected_member
part of '../../er_flow_home_widget.dart';

/// ความสูงคงที่ของการ์ดช่องกรอกใน flipbook
const double _flipH = 128.0;

/// บล็อกที่แสดงอยู่ตอนนี้: ของผู้ช่วย (รอบล่าสุดของขั้นนี้) + บล็อกตั้งต้น
/// ฟอร์มกับหน้าสรุปยืนยันใช้ของขั้นเสมอ (ผู้ช่วยส่งมาแทนไม่ได้)
/// การ์ดของระบบที่ผู้ช่วยแทนไม่ได้ (เลือก template · สรุปความเร่งด่วน)
bool _pinnedBlock(ErUiBlock b) =>
    b.data['order_pick'] == true ||
    b.data['so_doc'] == true ||
    b.data['esi_ai'] == true ||
    b.data['hpi_pick'] == true ||
    b.data['pe_pick'] == true ||
    b.data['appt'] == true ||
    b.data['appt_intro'] == true ||
    b.data['appt_advice'] == true ||
    b.data['appt_review'] == true;

/// ลำดับการนำเสนอการ์ด: ภาพรวม → อันตราย → ข้อมูลประกอบ → สิ่งที่ต้องทำ → ไปต่อ
const Map<ErUiType, int> _uiOrder = {
  ErUiType.brief: 0,
  ErUiType.alert: 1,
  ErUiType.timer: 2,
  ErUiType.vitals: 3,
  ErUiType.labs: 4,
  ErUiType.imaging: 5,
  ErUiType.checklist: 6,
  ErUiType.form: 7,
  ErUiType.orderSet: 8,
  ErUiType.nextStep: 9,
};

/// แผงผู้ช่วยข้างวงล้อ: ข้อความ → ลำดับสิ่งที่ชี้ → คำอธิบาย หรือการ์ดที่ต้องลงมือทำ
/// หน้าตาเดียวกับแผงในหน้า (ขาว ขอบบาง มุม 14) ไม่ใช่การ์ดชนิดใหม่
/// แถบผู้ช่วยแถบเดียวติดล่างจอ: ทำทีละเรื่อง
/// ซ้าย = ขั้น + คำถามของผู้ช่วย · กลาง = ช่องที่ต้องกรอกตอนนี้ช่องเดียว
/// ขวา = เปลี่ยนหน้า + ไมค์ (กดค้างพูด) + ปิด · สูงคงที่ ไม่บังหน้าจอส่วนบน
const double _barH = 176.0;

/// state ของส่วนนี้ (ใช้ได้ทั้ง library ผ่าน _ErFlowHomeWidgetState)
mixin _FeaturesWorkflowWorkflowPanelState on State<ErFlowHomeWidget> {
  /// รุ่นของหน้าผู้ช่วย (เปลี่ยนแล้วการ์ดสลับใหม่)
  int _agentUiGen = 0;
  final Set<int> _speechDone = {};

  /// ช่องข้อความที่ผู้ช่วยเพิ่งแก้: ข้อความเดิม + รุ่น (แสดง diff แบบพิมพ์ทีละตัว)
  final Map<String, (String, int)> _diffs = {};

  // ---------------------------------------------- โหมดพูดเพื่อบันทึก
  // ตามแบบ 186:68 — แถบโค้งครึ่งวงกลมด้านล่าง ไมค์ใหญ่ตรงกลาง
  // ขั้นตอนเรียงเป็นวงกลมบนแถบโค้ง (แบบอ้างอิง: มาตรวัดที่ติ๊กขั้นที่ผ่านแล้ว)
  // เขียวมีเครื่องหมายถูก = ทำแล้ว · ขอบน้ำเงิน = ขั้นปัจจุบัน · ขาว = ยังไม่ถึง

  /// HN ของคนไข้ที่ข้อมูลการพูดปัจจุบันเป็นของ
  String? _speechHn;

  final ScrollController _stepperScroll = ScrollController();
}

extension _FeaturesWorkflowWorkflowPanelPart on _ErFlowHomeWidgetState {
  /// ไม่ระบุขั้น = ขั้นแรกที่แสดง (แพทย์ข้ามขั้นทบทวนเคสที่ซ่อนไว้)
  void _openSpeech({int? step}) {
    if (_viewOnly) return _viewOnlyNotice();
    // มือถือ: เปิด/เลือกขั้น = แผ่นกรอกขยายเต็ม (ไม่ค้างโหมดย่อ)
    _ptWfMini.value = false;
    if (_speechHn != _caseP().hn) {
      _resetSpeechCase();
      _speechHn = _caseP().hn;
    }
    final wasOpen = _speechOpen && _wfReady;
    final prevStep = _speechOpen ? _speechStep : null;
    // เปลี่ยนขั้นระหว่างหน้าพิมพ์เปิดค้าง = บันทึกข้อความแล้วปิด (หน้าพิมพ์ของขั้นเดิมไม่โผล่ในขั้นใหม่)
    if (step != null && step != _speechStep && _wfText != null) _wfTextCommit();
    // ฟอร์มกิจกรรมสังเกตอาการยืมช่องของคัดกรองอยู่ = คืนก่อนเข้าขั้นอื่น
    _obsTriSwap(toObserve: _steps[step ?? _firstStep].$2 == 'สังเกตอาการ');
    setState(() {
      _speechOpen = true;
      _wfShown = true;
      _speechStep = step ?? _firstStep;
      _summaryOpen = false;
      // กดเมนูขั้นใน workflow = กลับหน้าคำแนะนำ (หน้าแรกของขั้น) ทุกครั้ง
      if (step != null) {
        _uiIdx = 0;
        _formAt = 0;
        _formFwd = false;
        // เปิดขั้นใหม่ = ไม่ค้างหน้ากรอกรายการคำสั่งจากรอบก่อน (footer จะเป็นของหน้ากรอกผิด ๆ)
        _soEdit = null;
        _soPickOpen = false;
        _soTplSheet = false;
        _soCartOpen = false;
        // การรับเข้าห้อง ER แบบ stepper: เปิดขั้นใหม่ = เริ่มหน้าแรก
        _admPage = 0;
        // พยาบาล การรับเข้าห้อง ER: ซ้ายเปิดข้อมูลจากจุดส่งตรวจ (อ่านอย่างเดียว) ไว้ยืนยัน 2026-10-20
        if (ErSession.instance.isNurse && _steps[step].$2 == 'คัดกรอง') {
          _detailTab = 1;
        }
      }
    });
    // แผงยังไม่กาง: รอกางเสร็จ (560 ms) ค่อยใส่เนื้อหา + ให้ผู้ช่วยทักทาย
    // ไม่แย่งเฟรม animation · หน้าที่ไม่ใช่ภาพรวม (ไม่มีแผงกาง) ทักทายเลย
    if (wasOpen || !_clyOn) {
      _agentGreet();
    } else {
      Future.delayed(const Duration(milliseconds: 540), _wfMakeReady);
    }
    // พยาบาลเข้าขั้นของเมนูแพทย์: หน้าเปิดก่อน แล้วเด้งรับคำสั่งจากแพทย์ (ทุกครั้งที่เข้าขั้นนั้น)
    if (_drGroup(_speechStep) && prevStep != _speechStep) {
      _drMenuPromptLater(_speechStep);
    }
  }

  /// ใส่เนื้อหาจริงของแผง workflow + ทักทาย (เรียกซ้ำได้ ทำครั้งเดียว)
  void _wfMakeReady() {
    if (!mounted || !_speechOpen || _wfReady) return;
    setState(() => _wfReady = true);
    _agentGreet();
  }

  void _confirmStep() {
    _skipAsked = -1;
    _uiIdx = 0;
    _formAt = 0;
    _orderPick.clear();
    _uiTicks.clear();
    _stopRecord(send: false);
    _robot.stop();
    setState(() {
      _speechDone.add(_speechStep);
      _speechStep = _stepNext(_speechStep) ?? _speechStep;
    });
    _agentGreet();
  }

  void _closeSpeech() {
    _agentGen++;
    _robot.stop();
    _stopRecord(send: false);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _speechOpen = false;
      // หุบกลับด้านกับตอนกาง: เนื้อหาจางออกก่อน (220ms) เหลือการ์ดขาวว่างหดกลับเป็นราง
      _wfReady = false;
      _accPaneDrop();
      _orderEditing = null;
      _agentBusy = false;
      _agentStatus = '';
      _agentChoices = null;
    });
  }

  /// ค่าที่เป็นสถานะ (บรรทัดแรก) → สีป้าย: 0 ปกติ · 1 ผิดปกติ · 2 ไม่ได้ตรวจ/ยังไม่กรอก
  int? _summaryStatusKind(String v) =>
      switch (v.trim().split('\n').first.trim()) {
        'ปกติ' || 'ไม่มีอาการ' => 0,
        'ผิดปกติ' || 'มีอาการ' => 1,
        'ไม่ได้ตรวจ' || 'ยังไม่ได้กรอก' => 2,
        _ => null,
      };

  /// หน้าสรุปก่อนบันทึก: ทุกช่องของขั้นพร้อมค่า แตะแถวเพื่อกลับไปแก้ช่องนั้น
  /// ครบแล้วจึงกดยืนยันได้ ยังไม่ครบปุ่มจะพาไปช่องแรกที่ขาด
  Widget _reviewCard(ErUiBlock b) {
    // สั่งการรักษา: สรุปจากแบบร่างคำสั่งจริง (One Day / Continuation · แยกประเภท) ไม่ใช่ช่องฟอร์มเดิม
    if (_steps[_speechStep].$2 == 'สั่งการรักษา') return _soReview();
    final labels = _stepLabels(_speechStep);
    final known = _filled[_speechStep];
    final missing = [
      for (final l in labels)
        if (!_fieldDone(_speechStep, l)) l
    ];
    final seq = _uiSeq;
    final formIdx = seq.indexWhere((x) => x.type == ErUiType.form);
    void editAt(String l) {
      if (formIdx < 0) return;
      // หัตถการ: "proc:i" = เปิดหน้าแก้หัตถการรายการที่ i
      if (l.startsWith('proc:')) {
        setState(() {
          _formFwd = false;
          _uiIdx = formIdx;
          _formAt = 0;
        });
        _procOpen(int.tryParse(l.substring(5)));
        return;
      }
      final i = _isDxStep(_speechStep)
          ? _dxPageOf(l)
          : _formFields(seq[formIdx]).indexOf(l);
      setState(() {
        _formFwd = false;
        _uiIdx = formIdx;
        _formAt = i < 0 ? 0 : i;
      });
    }

    final done = missing.isEmpty;
    final stepName = _steps[_speechStep].$2;
    // มือถือ + ขั้นหัตถการที่มีรายการแล้ว = หน้าสรุปใช้การ์ดหัตถการ
    final procItems = labels.contains(_procLabel)
        ? _procItems()
        : const <Map<String, String>>[];
    final procPh = _ptPhone && procItems.isNotEmpty;
    // มือถือ ขั้นคำวินิจฉัย: หน้าสรุปใช้การ์ดชุดเดียวกับหน้าขั้น (ผู้ใช้ 2026-12-15)
    final dxPh = _ptPhone && _isDxStep(_speechStep);
    // ค่าที่แสดง: หลายค่าขึ้นบรรทัดใหม่ (ไม่ใช้ "·") · ICD-10 บรรทัดละรหัส
    String plain(String v) => v.replaceAll(' · ', '  ');
    String valueOf(String l) => _needsDetail(_speechStep, l)
        ? 'ผิดปกติ ต้องระบุรายละเอียด'
        : l == _erInLabel
            ? _erInSummary()
            : [
                known[l] ?? 'ยังไม่ได้กรอก',
                if ((known['$l - รายละเอียด'] ?? '').isNotEmpty)
                  known['$l - รายละเอียด']!,
              ].join('\n');
    // แยกเป็นการ์ดตามหมวด แบบหน้าสรุปซักประวัติของพยาบาล:
    // (ชื่อการ์ด, [(หัวข้อ, ค่า, ครบ, ช่องที่จะกลับไปแก้)])
    final secs = <(String, List<(String, String, bool, String)>)>[];
    final rest = <(String, String, bool, String)>[];
    // ขั้นตรวจร่างกาย: แยกการ์ดตามหน้า stepper (PE · แบบละเอียด · ROS)
    final peStep = labels.any(_isRos);
    final peRows = <(String, String, bool, String)>[];
    final rosRows = <(String, String, bool, String)>[];
    for (final l in labels) {
      final ok = _fieldDone(_speechStep, l);
      // หัตถการ: การ์ดละรายการ (ชื่อหัตถการเป็นหัวการ์ด) ICD-9 วันที่ ผู้สั่ง ผู้ทำ ผู้ช่วย รายละเอียด
      if (l == _procLabel) {
        final items = _procItems();
        final codes = _FeaturesWorkflowProcPart(this)._icd9Codes;
        String ppl(String? v) =>
            (v ?? '').split('\n').where((x) => x.trim().isNotEmpty).join('\n');
        if (items.isEmpty) {
          rest.add((l, 'ยังไม่ได้กรอก', false, l));
        }
        for (final (i, m) in items.indexed) {
          final e = 'proc:$i';
          secs.add((
            m['proc'] ?? 'หัตถการ',
            [
              (
                'ICD-9-CM',
                m['icd'] == null
                    ? 'ยังไม่ได้เลือก'
                    : [if (codes[m['icd']] case final c?) c, m['icd']!]
                        .join('  '),
                m['icd'] != null,
                e
              ),
              if (m['at'] case final a?) ('วันที่ทำ', a, true, e),
              ('ผู้สั่ง', m['by'] ?? 'ยังไม่ได้เลือก', m['by'] != null, e),
              (
                'ผู้ทำ',
                ppl(m['doer']).isEmpty ? 'ยังไม่ได้เลือก' : ppl(m['doer']),
                ppl(m['doer']).isNotEmpty,
                e
              ),
              if (ppl(m['assist']).isNotEmpty)
                ('ผู้ช่วย', ppl(m['assist']), true, e),
              if ((m['note'] ?? '').trim().isNotEmpty)
                ('รายละเอียด', m['note']!.trim(), true, e),
            ]
          ));
        }
        continue;
      }
      if (l == _icd9Label && labels.contains(_procLabel)) continue;
      if (l == _icd10Label && _hasDxText(_speechStep)) {
        final dx = _multiItems(known[_dxTextLabel]);
        secs.add((
          'การวินิจฉัย',
          [
            (
              'Diagnosis Text',
              dx.isEmpty
                  ? 'ยังไม่ได้กรอก'
                  : [for (final (i, d) in dx.indexed) '${i + 1}. $d']
                      .join('\n'),
              dx.isNotEmpty,
              _dxTextLabel
            ),
            (
              'รหัส ICD-10',
              known[_icd10Label] == null
                  ? 'ยังไม่ได้กรอก'
                  : plain(_icd10Lines(known[_icd10Label])),
              known[_icd10Label] != null,
              l
            ),
            if (known[_icd9DxLabel] != null)
              ('รหัส ICD-9-CM', known[_icd9DxLabel]!, true, _icd9DxLabel),
          ]
        ));
        if (known[_noteLabel] != null) {
          secs.add(
              ('Doctor Note', [('', known[_noteLabel]!, true, _noteLabel)]));
        }
      } else if (peStep && _isRos(l)) {
        rosRows.add((l.substring(4), plain(valueOf(l)), ok, l));
      } else if (peStep && _summaryStatusKind(valueOf(l)) != null) {
        peRows.add((l, plain(valueOf(l)), ok, l));
      } else {
        // แบบละเอียดในขั้นตรวจร่างกาย: ชื่อการ์ดบอกแล้ว ไม่ซ้ำหัวข้อ
        rest.add((peStep ? '' : l, plain(valueOf(l)), ok, l));
      }
    }
    if (peStep) {
      secs.insertAll(0, [
        if (peRows.isNotEmpty) ('ผลตรวจร่างกาย (PE)', peRows),
        if (rest.isNotEmpty) ('บันทึกการตรวจแบบละเอียด', rest),
        if (rosRows.isNotEmpty) ('ทบทวนระบบ (ROS)', rosRows),
      ]);
    } else if (rest.isNotEmpty) {
      secs.insert(0, (stepName, rest));
    }
    // มือถือ จำหน่ายแบบ Admit: ทวนการส่งต่อให้วอร์ดที่เขียนไว้ก่อนบันทึกด้วย (เฉพาะช่องที่กรอก)
    if (_ptPhone && labels.contains(_dispLabel) && _dispSbarOn) {
      final sbar = [
        for (final l in [_sbarWard, for (final (l, _) in _sbarParts) l])
          if ((known[l] ?? '').trim().isNotEmpty)
            (l, known[l]!.trim(), true, _dispLabel),
      ];
      if (sbar.isNotEmpty) secs.add(('การส่งต่อ (SBAR)', sbar));
    }

    // มือถือ (ผู้ใช้ 2026-12-10 "ไม่เลิศ" รอบสอง): กล่องพื้นอ่อนต่อหมวด แบบกล่อง HPI ในหน้ากรอก
    // หัวกล่อง = ชื่อหมวด + ป้ายสถานะ (ครบแล้ว เขียว / ขาด n ส้ม) + ปุ่ม "แก้ไข"
    // ช่องเดียวหรือชื่อช่องซ้ำชื่อหมวด (เช่น HPI) = ไม่แสดงชื่อช่องซ้ำ · ค่าตัว 15 บรรทัดโปร่ง · แตะแถว = แก้ช่องนั้น
    Widget phoneCard(String name, List<(String, String, bool, String)> rows) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12.0),
        // ไม่อยู่ในกล่อง/การ์ด (ผู้ใช้ 2026-12-10 "ไม่ต้องอยู่ในการ์ด") · เนื้อหาบนพื้นขาวเลย
        padding: const EdgeInsets.only(bottom: 4.0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(15.0, color: _inkTitle))),
            // ไม่มีป้ายสถานะ/ปุ่มแก้ไข (ผู้ใช้ 2026-12-10) · ช่องที่ยังขาดเห็นจากค่าสีแดง "ยังไม่ได้กรอก" · แตะแถว = แก้
          ]),
          for (final (i, (k, v, ok, edit)) in rows.indexed)
            InkWell(
              onTap: () => editAt(edit),
              borderRadius: BorderRadius.circular(8.0),
              // พื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15): ทุกแถวเป็นกล่องขาว ห่างกัน 8 แทนเส้นคั่น
              child: Container(
                padding: EdgeInsets.only(top: i == 0 ? 10.0 : 0.0, bottom: 8.0),
                child: () {
                  final kind = k.isEmpty ? null : _summaryStatusKind(v);
                  final valStyle = _t(15.0,
                          color: ok ? _inkTitle : _red,
                          weight: FontWeight.w400,
                          height: 1.55)
                      .copyWith(
                          fontWeight: FontWeight
                              .w400) /* บาง: ข้ามตัวดัน w500 ของ _t (ผู้ใช้ "message เอา thin") */;
                  // แสดงหัวข้อช่องเสมอ (เช่น HPI) แบบแถวหน้าสรุป (ผู้ใช้ 2026-12-10 "message hpi ด้วย")
                  final showKey = k.isNotEmpty;
                  if (kind != null) {
                    final lines = v.trim().split('\n');
                    final (fg, bg) = switch (kind) {
                      0 => (_green, _green.withValues(alpha: 0.1)),
                      1 => (_peWarnInk, _peWarn.withValues(alpha: 0.14)),
                      _ when !ok => (_red, _red.withValues(alpha: 0.1)),
                      // ป้ายบนกล่องขาว = พื้นโทนหน้า (ไม่จมหายในกล่อง)
                      _ => (_ink2, _phBg),
                    };
                    return Container(
                        padding:
                            const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 12.0),
                        decoration: BoxDecoration(
                          color: _panel,
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                    child: Text(k,
                                        style: _t(14.5, color: _inkTitle))),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10.0, vertical: 2.0),
                                  decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius:
                                          BorderRadius.circular(100.0)),
                                  child: Text(lines.first.trim(),
                                      style: _t(12.5, color: fg)),
                                ),
                              ]),
                              if (lines.length > 1)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text.rich(_richSpan(
                                      lines.skip(1).join('\n').trim(),
                                      valStyle)),
                                ),
                            ]));
                  }
                  // ผู้บันทึกของช่อง (ย้ายมาจากหน้ากรอก · ไม่แสดงเวลา ผู้ใช้ 2026-12-10) ใต้ค่า ตัวเล็กสีเทา
                  final by = _byMap(edit)[edit];
                  // ข้อความช่อง กับ ผู้บันทึก = การ์ด surface แยกกัน (ผู้ใช้ 2026-12-10 "เอาอยู่คนละ card")
                  // surface ขาวบนพื้นหน้า EFF4F8 (ผู้ใช้ 2026-12-15 "FFFFFF as surface")
                  BoxDecoration surf() => BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(12.0),
                      );
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding:
                              const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 12.0),
                          decoration: surf(),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (showKey) ...[
                                  Text(k, style: _t(14.0, color: _ink2)),
                                  const SizedBox(height: 6.0),
                                ],
                                Text.rich(_richSpan(v, valStyle)),
                              ]),
                        ),
                        if (by != null) ...[
                          const SizedBox(height: 8.0),
                          Container(
                            padding: const EdgeInsets.fromLTRB(
                                14.0, 12.0, 14.0, 12.0),
                            decoration: surf(),
                            child: Row(children: [
                              Text('ผู้บันทึก', style: _t(14.0, color: _ink2)),
                              const SizedBox(width: 12.0),
                              Expanded(
                                child: Text(by,
                                    textAlign: TextAlign.right,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(14.0, color: _inkTitle)),
                              ),
                            ]),
                          ),
                        ],
                      ]);
                }(),
              ),
            ),
        ]),
      );
    }

    Widget card(String name, List<(String, String, bool, String)> rows) =>
        _ptPhone
            ? phoneCard(name, rows)
            : Container(
                margin: const EdgeInsets.only(bottom: 12.0),
                padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 8.0),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(12.0),
                  border:
                      Border.all(color: const Color(0xFFDADCE0), width: 0.5),
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(name,
                          style: _t(15.0,
                              color: _inkTitle, weight: FontWeight.w600)),
                      const SizedBox(height: 4.0),
                      // แตะแถว = กลับไปแก้ช่องนั้น
                      for (final (k, v, ok, edit) in rows)
                        // ข้อความยาว (ประโยค เช่น HPI) = หัวข้อบน ค่าใต้หัวข้อ เต็มความกว้าง ชิดซ้าย
                        // (คอลัมน์ขวาแคบ + ชิดขวา อ่านยาก)
                        if (k.isNotEmpty &&
                            _summaryStatusKind(v) == null &&
                            (v.length > 48 ||
                                v.contains('\n') && v.length > 30))
                          InkWell(
                            onTap: () => editAt(edit),
                            borderRadius: BorderRadius.circular(8.0),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 6.0),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(k,
                                        style: _t(13.0,
                                            color: _ink2,
                                            weight: FontWeight.w500)),
                                    const SizedBox(height: 4.0),
                                    Text.rich(_richSpan(
                                        v,
                                        _t(13.5,
                                            color: ok ? _inkTitle : _red,
                                            height: 1.5,
                                            weight: FontWeight.w500))),
                                  ]),
                            ),
                          )
                        else
                          InkWell(
                            onTap: () => editAt(edit),
                            borderRadius: BorderRadius.circular(8.0),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 6.0),
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (k.isNotEmpty)
                                      SizedBox(
                                        width: 160.0,
                                        child: Text(k,
                                            style: _t(13.0,
                                                color: _ink2,
                                                weight: FontWeight.w500)),
                                      ),
                                    if (k.isNotEmpty)
                                      const SizedBox(width: 12.0),
                                    Expanded(
                                      // ค่า rich text (HPI ฯลฯ) แสดงรูปแบบจริง ไม่เห็นเครื่องหมาย # **
                                      // ค่าชิดขวา (ทุกหน้าสรุปก่อนบันทึก) · ค่าสถานะ = คำอยู่ในป้าย (บรรทัดถัดไป = รายละเอียด)
                                      child: () {
                                        final style = _t(13.5,
                                            color: ok ? _inkTitle : _red,
                                            height: 1.4,
                                            weight: FontWeight.w600);
                                        final kind = k.isEmpty
                                            ? null
                                            : _summaryStatusKind(v);
                                        if (kind == null) {
                                          return Text.rich(
                                              textAlign: k.isEmpty
                                                  ? TextAlign.start
                                                  : TextAlign.right,
                                              _richSpan(v, style));
                                        }
                                        final lines = v.trim().split('\n');
                                        final rest =
                                            lines.skip(1).join('\n').trim();
                                        final (fg, bg) = switch (kind) {
                                          0 => (
                                              _green,
                                              _green.withValues(alpha: 0.1)
                                            ),
                                          1 => (
                                              _peWarnInk,
                                              _peWarn.withValues(alpha: 0.14)
                                            ),
                                          // ช่องที่ต้องกรอกแต่ยังว่าง = ป้ายแดงให้เด่น · ไม่ได้ตรวจ (ไม่บังคับ) = เทา
                                          _ when !ok => (
                                              _red,
                                              _red.withValues(alpha: 0.1)
                                            ),
                                          _ => (_ink2, const Color(0xFFF1F3F4)),
                                        };
                                        return Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10.0,
                                                        vertical: 2.0),
                                                decoration: BoxDecoration(
                                                  color: bg,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          100.0),
                                                ),
                                                child: Text(lines.first.trim(),
                                                    style: _t(12.5,
                                                        color: fg,
                                                        weight:
                                                            FontWeight.w600)),
                                              ),
                                              if (rest.isNotEmpty)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          top: 4.0),
                                                  child: Text.rich(
                                                      textAlign:
                                                          TextAlign.right,
                                                      _richSpan(rest, style)),
                                                ),
                                            ]);
                                      }(),
                                    ),
                                  ]),
                            ),
                          ),
                    ]),
              );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // มือถือ: หัว "สรุปก่อนบันทึก" อยู่บน hero ของหน้าแล้ว (ไม่ซ้ำในเนื้อหา)
        if (!_ptPhone) ...[
          Text('สรุปก่อนบันทึก',
              style: _t(20.0, color: _inkTitle, weight: FontWeight.w700)),
          const SizedBox(height: 2.0),
          Text(
              done
                  ? 'ตรวจทานข้อมูล${_stepShown(stepName)} แตะรายการเพื่อแก้'
                  : 'ยังขาด ${missing.length} ช่อง แตะรายการเพื่อกรอก',
              style: _t(12.5,
                  color: done ? _ink3 : _blue, weight: FontWeight.w500)),
          const SizedBox(height: 16.0),
        ] else
          const SizedBox(height: 12.0),
        Flexible(
          child: SingleChildScrollView(
            // เลื่อนการ์ดสุดท้ายขึ้นพ้นปุ่ม footer ที่ลอยทับได้
            padding: const EdgeInsets.only(bottom: 88.0),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // สรุปการรับบริการ (ฟอร์ม HOSxP) ในหน้าสรุปขั้นคัดกรอง/จำหน่าย
                  if (const ['คัดกรอง', 'จำหน่าย'].contains(stepName))
                    Container(
                      margin: const EdgeInsets.only(bottom: 12.0),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(12.0),
                        border: Border.all(color: const Color(0xFFDADCE0)),
                      ),
                      child: _visitSummary(full: stepName == 'จำหน่าย'),
                    ),
                  // มือถือ ขั้นหัตถการ: การ์ดหัตถการแบบหน้ารายการ (ภาพตำแหน่ง ผู้สั่ง/ผู้ทำ วันที่)
                  // แทนกล่องแยกทีละช่อง · แตะการ์ด = กลับไปหน้าแก้รายการนั้น (ผู้ใช้ 2026-12-14 "หน้าสรุปแบบนี้หรอ")
                  if (dxPh) ...[
                    ..._dxCardsPhone(
                      onDx: (i) {
                        editAt(_dxTextLabel);
                        _editDxText(i);
                      },
                      onIcd: (k) {
                        editAt(_dxTextLabel);
                        _openIcdEdit(k);
                      },
                    ),
                    ..._dxMoreSummaryPhone(editAt),
                  ] else if (procPh) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8.0, 0.0, 8.0, 8.0),
                      child: Text('หัตถการที่ทำ',
                          style: _t(16.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                    ),
                    for (final (i, m) in procItems.indexed)
                      _procCardPhone(i, m, onTap: () => editAt('proc:$i')),
                    for (final (name, rows) in secs)
                      if (!rows.any((r) => r.$4.startsWith('proc:')))
                        card(_stepShown(name), rows),
                  ] else
                    for (final (name, rows) in secs)
                      card(_stepShown(name), rows),
                ]),
          ),
        ),
      ],
    );
  }

  Widget _formFlip(
      ErUiBlock b, List<String> fields, Map<String, String> items) {
    final known = _filled[_speechStep];
    final n = fields.length;
    final at = _formAt.clamp(0, n - 1);
    void go(int d) => _formGo(d, n);

    final f = fields[at];
    final tall = _flipFill;
    final hpiPage = f == 'HPI' && _isHpiStep(_speechStep);
    // หน้ารวมวินิจฉัย: แต่ละส่วนมีหัวข้อของตัวเองแล้ว ไม่มีแถวหัวช่องซ้ำ
    final dxPage = f == _icd10Label && _hasDxText(_speechStep);
    // หน้าหัตถการ: เทมเพลต ชื่อหัตถการ + ICD9 ผู้ดูแล รายละเอียด ในหน้าเดียว ไม่มีแถวหัวช่อง
    final procPage = f == _procLabel;
    // ออกจาก ER: หน้าละการ์ด (สภาพผู้ป่วย · วันเวลาออก) แบบหน้าอุบัติเหตุ ไม่มีกรอบ/หัวช่องซ้ำ
    final dispPage = fields.contains(_dispLabel);
    // สั่งการรักษา (ยา/Lab/X-ray/หัตถการ/อื่น ๆ): การ์ดกลุ่มคำสั่งของหน้าเองแล้ว
    // ไม่ครอบกรอบซ้ำ (ภาษาเดียวกับหน้าวินิจฉัย 2026-10-22) · ยังมีหัวช่อง
    final orderPage = _steps[_speechStep].$2 == 'สั่งการรักษา';
    // ซักประวัติ: หน้าวัด V/S ซ้ำ ใช้การ์ดสัญญาณชีพของหน้าคัดกรองทั้งใบ
    final vsPage = f == _hxVsLabel && _steps[_speechStep].$2 == 'ซักประวัติ';
    // ช่องพิมพ์อิสระ (ไม่มีตัวเลือก/หน่วย) ยืดเต็มความสูงได้ · ช่องตัวเลือกเลื่อนภายใน
    final free = f != _destLabel &&
        _fieldOptions(f, items[f]!).isEmpty &&
        _fieldUnit(items[f]!).isEmpty &&
        _fieldGroups(f).length <= 1;
    // การ์ดสูงตามเนื้อหา: ช่องพิมพ์อิสระ ช่องตัวเลข และหน้าช่องย่อยของซักประวัติ
    final compact = !hpiPage &&
        !dxPage &&
        !vsPage &&
        (free ||
            _fieldUnit(items[f]!).isNotEmpty ||
            _localGroups.containsKey(f));
    final front = Container(
      key: ValueKey('flip_${_speechStep}_$f'),
      // สูงเท่ากันทุกช่อง ไม่ว่าจะเป็นช่องพิมพ์หรือตัวเลือกหลายแถว
      // ช่องพิมพ์อิสระ: การ์ดสูงตามเนื้อหา (ไม่ยืดเต็มแผง)
      height: compact && tall != null ? null : (tall ?? _flipH),
      // สูงตามเนื้อหาแต่ไม่เกินแผง (เกินแล้วเลื่อนภายในการ์ด)
      constraints:
          compact && tall != null ? BoxConstraints(maxHeight: tall) : null,
      // การ์ด section แบบหน้าส่งตรวจ (Google AdSense): ขอบเทาบาง มุม 8 ไม่มีเงา
      // หน้ารวมวินิจฉัย: วางบนแผงขาวตรง ๆ ไม่มีกรอบครอบ (ในหน้ามีการ์ดของตัวเองแล้ว)
      padding: vsPage
          ? EdgeInsets.zero
          // มือถือ: ไม่เว้นข้างเพิ่ม เนื้อหาชิดขอบ 16 เท่า hero / ปุ่มล่าง (ผู้ใช้ 2026-12-14 "check side margin")
          : dxPage || hpiPage || procPage || dispPage
              ? EdgeInsets.fromLTRB(
                  _ptPhone ? 0.0 : 4.0, 4.0, _ptPhone ? 0.0 : 4.0, 0.0)
              : orderPage
                  // มือถือ: บน 0 (ช่องเนื้อหาเว้นใต้ hero/แถบปุ่มค้างให้ 16 แล้ว · กติกา gap y)
                  ? EdgeInsets.fromLTRB(_ptPhone ? 0.0 : 4.0,
                      _ptPhone ? 0.0 : 8.0, _ptPhone ? 0.0 : 4.0, 0.0)
                  : const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
      decoration: vsPage
          ? null
          // หน้า HPI / วินิจฉัย / หัตถการ: การ์ดของหน้าเอง ไม่มีกรอบครอบซ้ำ
          : dxPage || hpiPage || procPage || orderPage || dispPage
              // ผู้ช่วยเพิ่งลงค่า: พื้นฟ้าจางชั่วครู่ (ไม่มีขอบ)
              // มือถือ: โปร่ง ให้พื้นหน้า EFF4F8 ทะลุ (การ์ด/ช่องในหน้าเป็น surface ขาวเอง)
              ? BoxDecoration(
                  color: _glow.contains(f)
                      ? const Color(0xFFF2F6FE)
                      : _ptPhone
                          ? Colors.transparent
                          : _panel,
                  borderRadius: BorderRadius.circular(12.0),
                )
              : BoxDecoration(
                  // ช่องที่ผู้ช่วยเพิ่งลง/แก้: พื้นฟ้าจาง ๆ ชั่วครู่ (AI glow)
                  color: _glow.contains(f) ? const Color(0xFFF2F6FE) : _panel,
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(color: const Color(0xFFDADCE0)),
                ),
      // แถวเดียว: ซ้ายชื่อช่อง ขวาช่องกรอก · แผงกาง: ชื่อบน ช่องกรอกเต็มความสูง
      child: dispPage
          ? SingleChildScrollView(child: _dispFormCard(f, items, known))
          : procPage
              ? _procPage()
              : vsPage
                  ? _hxVsPage()
                  : tall != null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize:
                              compact ? MainAxisSize.min : MainAxisSize.max,
                          children: [
                            // HPI: ไม่มีแถวหัวช่อง (ชื่อขั้นอยู่บนหัวแผงแล้ว สถานะดูจาก stepper)
                            if (!hpiPage && !dxPage) ...[
                              // หัว section: ชื่อช่อง (16) + คำอธิบายเล็กใต้ชื่อ · สถานะชิดขวา
                              Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(f,
                                                style: _t(16.0,
                                                    color: _inkTitle,
                                                    weight: FontWeight.w600)),
                                            if (_termOf(f) case final sub?) ...[
                                              const SizedBox(height: 2.0),
                                              Text(sub,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: _t(12.5,
                                                      color: _ink3,
                                                      weight: FontWeight.w500)),
                                            ],
                                          ]),
                                    ),
                                    if (_fieldDone(_speechStep, f))
                                      Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                                Icons.check_circle_rounded,
                                                size: 13.0,
                                                color: _blue),
                                            const SizedBox(width: 3.0),
                                            Text('บันทึกแล้ว',
                                                style: _t(10.0,
                                                    color: _blue,
                                                    weight: FontWeight.w600)),
                                          ]),
                                  ]),
                              const SizedBox(height: 16.0),
                            ],
                            // การ์ดสูงตามเนื้อหา แต่ไม่เกินแผง: เกินแล้วเลื่อนในการ์ด
                            compact
                                ? Flexible(
                                    child: SingleChildScrollView(
                                        child: _fieldWithExtras(
                                            f,
                                            _guideFieldCard(
                                                f, items[f]!, known[f], true,
                                                big: true,
                                                onPick: () => Future.delayed(
                                                        const Duration(
                                                            milliseconds: 380),
                                                        () {
                                                      if (mounted &&
                                                          _formAt == at) {
                                                        go(1);
                                                      }
                                                    })),
                                            fill: false,
                                            scroll: false)))
                                : _flexIf(
                                    true,
                                    _fieldWithExtras(
                                        f,
                                        _guideFieldCard(
                                            f, items[f]!, known[f], true,
                                            big: true,
                                            // ช่องพิมพ์อิสระ: สูงพอดีเนื้อหา (ขั้นต่ำ ~4 บรรทัด)
                                            fill: free && (hpiPage || dxPage),
                                            onPick: () => Future.delayed(
                                                    const Duration(
                                                        milliseconds: 380), () {
                                                  if (_isPeStep(_speechStep) &&
                                                      _filled[_speechStep][f] ==
                                                          'ผิดปกติ') {
                                                    return;
                                                  }
                                                  if (mounted && _formAt == at)
                                                    go(1);
                                                })),
                                        fill: !compact,
                                        scroll: !free),
                                  ),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 100.0,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(f,
                                      style: _t(13.0,
                                          color: _inkTitle,
                                          weight: FontWeight.w700)),
                                  if (_termOf(f) case final sub?)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2.0),
                                      child: Text(sub,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: _t(10.0,
                                              color: _ink3, height: 1.3)),
                                    ),
                                  if (_fieldDone(_speechStep, f))
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3.0),
                                      child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                                Icons.check_circle_rounded,
                                                size: 12.0,
                                                color: _blue),
                                            const SizedBox(width: 3.0),
                                            Text('บันทึกแล้ว',
                                                style: _t(9.5,
                                                    color: _blue,
                                                    weight: FontWeight.w600)),
                                          ]),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12.0),
                            // ช่องกรอกตัวจริง (ขนาดใหญ่) ใช้ร่วมกับโหมด checklist
                            Expanded(
                              child: Center(
                                child: SingleChildScrollView(
                                  child: _fieldWithExtras(
                                      f,
                                      _guideFieldCard(
                                          f, items[f]!, known[f], true,
                                          big: true,
                                          onPick: () => Future.delayed(
                                                  const Duration(
                                                      milliseconds: 380), () {
                                                // ผิดปกติ = รอกรอกรายละเอียดก่อน ไม่พลิกหน้าเอง
                                                if (_isPeStep(_speechStep) &&
                                                    _filled[_speechStep][f] ==
                                                        'ผิดปกติ') return;
                                                if (mounted && _formAt == at)
                                                  go(1);
                                              }))),
                                ),
                              ),
                            ),
                          ],
                        ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -200) go(1);
            if (v > 200) go(-1);
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // แอนิเมชันเปลี่ยนหน้าทำที่ชั้นนอก (_clyGuideBody) ที่นี่ไม่ซ้อนอีกชั้น
              AnimatedSwitcher(
                duration: Duration.zero,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                layoutBuilder: (cur, prev) => Stack(
                    alignment: Alignment.topCenter,
                    children: [...prev, if (cur != null) cur]),
                transitionBuilder: (child, anim) {
                  final incoming = child.key == front.key;
                  final sign = (_formFwd ? 1.0 : -1.0) * (incoming ? 1 : -1);
                  return AnimatedBuilder(
                    animation: anim,
                    child: child,
                    builder: (_, ch) => Opacity(
                      opacity: anim.value.clamp(0.0, 1.0),
                      child: Transform(
                        alignment: _formFwd
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..rotateY(sign * (1 - anim.value) * math.pi / 2.2),
                        child: ch,
                      ),
                    ),
                  );
                },
                child: front,
              ),
              // ไปช่องที่ขาด (จากหน้าสรุป): แสงแดงกวาดซ้าย→ขวาบนการ์ดของหน้านั้นครั้งเดียว
              // ชุดเดียวกับตอนลบคำสั่งแพทย์ (_SoSuccessSweep) · ทับบนการ์ดแบบจาง
              // หน้าที่มีการ์ดของตัวเอง (HPI วินิจฉัย หัตถการ สั่งการรักษา V/S) = การ์ดในหน้ากวาดเอง (_wfNudgeOn)
              if (!(dxPage || hpiPage || procPage || orderPage || vsPage))
                Positioned.fill(
                  child: IgnorePointer(
                    child: _wfNudgeOn(const SizedBox.expand(), const {},
                        radius: 8.0, page: at),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10.0),
      ],
    );
  }

  /// สีและไอคอนตามความหมายของตัวเลือก (ปกติ = เขียว ผิดปกติ = แดง ไม่ได้ตรวจ = เทา)
  (Color, IconData?) _choiceTone(String o) => switch (o) {
        'ปกติ' || 'ไม่มี' || 'สวม' || 'คาด' || 'ไม่ดื่ม' || 'ไม่ใช้' => (
            _blue,
            Icons.check_circle_rounded
          ),
        'ผิดปกติ' || 'มี' => (_red, Icons.error_rounded),
        'ไม่ได้ตรวจ' || 'ไม่ทราบ' || 'ข้าม' => (
            _ink3,
            Icons.remove_circle_rounded
          ),
        _ => (_blue, null),
      };

  /// ปุ่มตัวเลือกใหญ่ เต็มช่อง สูง 44 (เป้ากดใหญ่ ใช้มือเดียวได้)
  Widget _bigChoice(String o, bool on, VoidCallback onTap,
      {double height = 44.0, bool left = false}) {
    final (col, icon) = _choiceTone(o);
    return _Press(
        child: Material(
      color: on ? col : _panel,
      borderRadius: BorderRadius.circular(12.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          height: height,
          alignment: left ? Alignment.centerLeft : Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
                color: on ? col : col.withValues(alpha: 0.35), width: 1.5),
          ),
          padding: EdgeInsets.symmetric(horizontal: left ? 12.0 : 6.0),
          // ย่อทั้งปุ่มลงเมื่อแคบ ไม่ตัดคำ ("ไม่ได้ตรวจ" ต้องอ่านครบ)
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(icon, size: 15.0, color: on ? Colors.white : col),
                const SizedBox(width: 4.0),
              ],
              Text(o,
                  maxLines: 1,
                  style: _t(12.5,
                      color: on ? Colors.white : col, weight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    ));
  }

  /// ตัวเลือกแบบหน้าคัดกรองส่งตรวจ (_qOpt ใน _qGrid): 2 คอลัมน์ ชื่อยาวลงแถวละตัว
  Widget _wfOptGrid(
          List<String> opts, String? cur, ValueChanged<String> pick) =>
      _qGrid(opts.any((o) => o.length > 22) ? 1 : 2, [
        for (final o in opts) _qOpt(o, null, o == cur, () => pick(o), h: 44.0),
      ]);

  /// ชิปตัวเลือก: size = ขนาดตัวอักษรกำหนดเอง (ใช้ในช่องย่อยที่พื้นที่แคบ)
  Widget _optChip(String o, bool on, bool big, VoidCallback onTap,
          {double? size}) =>
      _Press(
          child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100.0),
        child: Container(
          padding: big
              ? const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0)
              : EdgeInsets.symmetric(
                  horizontal: size == null ? 8.0 : 10.0,
                  vertical: size == null ? 3.0 : 4.0),
          decoration: BoxDecoration(
            color: on ? _blue : _panel,
            borderRadius: BorderRadius.circular(100.0),
            border: Border.all(color: on ? _blue : _line),
          ),
          child: Text(o,
              style: _t(size ?? (big ? 11.5 : 9.0),
                  color: on ? Colors.white : _ink2,
                  weight: on ? FontWeight.w700 : FontWeight.w500)),
        ),
      ));

  /// เลือกจากรายการ master ยาว ๆ (ICD-10 ยา Lab ตึก ...) มีช่องค้นหา
  /// เลือกช่องทั้งช่องจากรายการยาว แล้วบันทึกลงฟอร์ม
  Future<void> _pickFromList(String label, List<String> opts,
      {VoidCallback? onPick, Map<String, String>? codes}) async {
    final picked = await _listSheet(label, opts,
        current: _filled[_speechStep][label], codes: codes);
    if (picked == null || !mounted) return;
    _applyPick(label, picked);
    onPick?.call();
  }

  /// บันทึกค่าที่เลือกจากรายการลงฟอร์ม (ใช้ทั้งเลือกเดี่ยวและ sheet หลายขั้น)
  void _applyPick(String label, String picked) {
    setState(() {
      _lastFilled = [(_speechStep, label, _filled[_speechStep][label])];
      _filled[_speechStep][label] = picked;
      // เปลี่ยนหัตถการ = ICD9 ตามรหัสที่ผูกไว้กับหัตถการใหม่
      if (label == _procLabel) {
        _filled[_speechStep].remove(_icd9Label);
        _autoIcd9();
      }
      _allergyWarn = _allergyConflict();
    });
  }

  /// codes: ตัวเลือก → รหัส (แสดงรหัสตัวหนาหน้าชื่อ · ค้นหาด้วยรหัสได้)
  Future<String?> _listSheet(String label, List<String> opts,
      {String? current,
      Map<String, String>? codes,
      bool people = false}) async {
    String? picked;
    await _listFlow([
      _ListStep(label, opts,
          codes: codes,
          people: people,
          current: () => current,
          apply: (o) => picked = o)
    ]);
    return picked;
  }

  /// ยืนยันก่อนลบทุกครั้ง (กฎ: การลบทุกจุดต้องมี confirmation)
  /// dialog กระดาษชุดเดียวกับยืนยันลบในหน้าพิมพ์ (ภาพกระดาษ + ไอคอนถังขยะ · ยกเลิก | ปุ่มลบ)
  Future<bool> _askDelete(String title, String body, String action) =>
      _wfTextConfirmDelete(title, heading: title, sub: body, action: action);

  /// ตัวสลับบทบาทเล็กท้ายแถว (แบบ segmented): ที่เลือก = พื้นกรมท่า ตัวขาว
  Widget _tagSwitch(List<String> tags, String on, ValueChanged<String> pick) =>
      Container(
        padding: const EdgeInsets.all(3.0),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(100.0),
          border: Border.all(color: const Color(0xFFDADCE0), width: 0.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final t in tags)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => pick(t),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                decoration: BoxDecoration(
                  color: t == on ? _blue : Colors.transparent,
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Text(t,
                    style: _t(13.0,
                        color: t == on ? Colors.white : _ink2,
                        weight: FontWeight.w600)),
              ),
            ),
        ]),
      );

  /// sheet หลายขั้น: เลือกแล้วเลื่อนไปช่องถัดไปใน sheet เดิม (ไม่ปิด-เปิดใหม่)
  /// หัว = ขั้นที่ · ย้อน · ถัดไป (ข้ามโดยคงค่าเดิม) / เสร็จ
  Future<void> _listFlow(List<_ListStep> steps) async {
    await _placedSheet<void>(
      context: context,
      // bottom sheet กว้างไม่เกิน 640 และอยู่กลางจอ
      constraints: const BoxConstraints(maxWidth: 640.0),
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) {
        var q = '';
        // ตัวกรองหมวด (ชิปใต้ช่องค้นหา) · null = ทั้งหมด · เปลี่ยนขั้น = ล้าง
        String? cat;
        // ขั้นที่มีตัวเลือกแนะนำ: กาง "ดู…อื่น" แล้ว · เปลี่ยนขั้น = หุบ
        var more = false;
        var k = 0;
        var fwd = true;
        // รายการแบบแถว: เปิดขั้นแล้วเลื่อนให้ตัวที่เลือกอยู่ในจอ (หนึ่ง controller ต่อขั้น)
        final rowCtl = <int, ScrollController>{};
        return StatefulBuilder(builder: (ctx, set) {
          final st = steps[k];
          final label = st.label;
          final opts = st.opts;
          final codes = st.codes;
          final current = st.current();
          final multi = steps.length > 1;
          // หลายรายการ: ค่าปัจจุบันบรรทัดละรายการ
          bool isOn(String o) => st.tags != null
              ? st.tagOf!(o) != null
              : st.many
                  ? (current ?? '').split('\n').contains(o)
                  : current == o;
          final last = k == steps.length - 1;
          // แบบ sheet วัด V/S: แตะ = เลือก (sheet ยังอยู่) · ถัดไป = ช่องแรกหลังจากนี้ที่ยังว่าง
          // ไม่เหลือ = เสร็จ · ข้าม = ไปขั้นถัดไปโดยไม่เปลี่ยนค่า
          final int? next = !multi
              ? null
              : [
                  for (var j = k + 1; j < steps.length; j++)
                    if ((steps[j].current() ?? '').isEmpty || steps[j].confirm)
                      j
                ].firstOrNull;
          void goTo(int? j) {
            if (j == null) {
              Navigator.pop(ctx);
              return;
            }
            set(() {
              fwd = j > k;
              k = j;
              cat = null;
              q = '';
              more = false;
            });
          }

          void pick(String o) {
            HapticFeedback.selectionClick();
            // มีบทบาทย่อย (ผู้ทำ/ผู้ช่วย): แตะ = เลือก / เอาออก
            // คนแรกที่เลือก = บทบาทแรก (ผู้ทำ) · มีผู้ทำแล้ว คนต่อไป = บทบาทถัดไป (ผู้ช่วย)
            if (st.tags != null) {
              final tg = st.tags!;
              final hasFirst = st.opts.any((x) => st.tagOf!(x) == tg.first);
              st.setTag!(
                  o,
                  st.tagOf!(o) != null
                      ? null
                      : (hasFirst && tg.length > 1 ? tg[1] : tg.first));
              set(() {});
              return;
            }
            if (st.many) {
              final sel = [
                for (final x in (current ?? '').split('\n'))
                  if (x.trim().isNotEmpty) x.trim()
              ];
              sel.contains(o) ? sel.remove(o) : sel.add(o);
              st.apply(sel.join('\n'));
              set(() {});
              return;
            }
            st.apply(o);
            if (multi) {
              set(() {});
              // เลือกแล้วไปขั้นถัดไปเอง (เห็นเครื่องหมายถูกแวบหนึ่งก่อน) · ขั้นสุดท้าย = ปิด sheet
              final from = k;
              Future.delayed(const Duration(milliseconds: 260), () {
                if (ctx.mounted && k == from) goTo(next);
              });
            } else {
              Navigator.pop(ctx);
            }
          }

          // หมวดของตัวเลือก (เช่น ประเภทอุบัติเหตุ ตามช่วงรหัส ICD-10 V/W/X/Y) · ไม่มี = ไม่มีชิป
          final cats = _choiceCats(opts);
          if (cat != null && !cats.any((c) => c.$1 == cat)) cat = null;
          // ค่าที่พิมพ์เพิ่มเอง (ไม่มีในรายการหลัก) ยังเห็นในรายการให้เอาออกได้
          final extra = st.many
              ? [
                  for (final x in (current ?? '').split('\n'))
                    if (x.trim().isNotEmpty && !opts.contains(x.trim()))
                      x.trim()
                ]
              : const <String>[];
          final addNew = st.custom &&
              q.isNotEmpty &&
              ![...opts, ...extra]
                  .any((o) => o.toLowerCase() == q.toLowerCase());
          final list = [
            if (addNew) q,
            for (final o in extra)
              if (q.isEmpty || o.toLowerCase().contains(q.toLowerCase())) o,
            for (final o in opts)
              if ((q.isEmpty ||
                      o.toLowerCase().contains(q.toLowerCase()) ||
                      (codes?[o] ?? '').contains(q) ||
                      _choiceContext(o, q)) &&
                  (cat == null || cats.firstWhere((c) => c.$1 == cat).$2(o)))
                o
          ];
          Widget searchBox() => Padding(
                padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 8.0),
                child: TextField(
                  onChanged: (v) => set(() => q = v.trim()),
                  style: _t(16.0, color: _inkTitle, weight: FontWeight.w500),
                  decoration: InputDecoration(
                    hintText: 'ค้นหา',
                    hintStyle: _t(16.0, color: _ink3),
                    prefixIcon: const Icon(Icons.search_rounded,
                        size: 22.0, color: _ink3),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 14.0),
                    filled: true,
                    fillColor: _panelSoft,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.0),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              );
          // การ์ดในตาราง 2 คอลัมน์ (ใช้ทั้งตารางปกติและหัวข้อแนะนำ)
          Widget gridTile(String o, {bool isNew = false, bool badge = false}) {
            final del = o.startsWith('ลบ');
            final on = isOn(o);
            // "รหัส · ชื่อ" = รหัสตัวหนาบน · "ไทย (English)" = ไทยบรรทัดหลัก English บรรทัดรอง
            final codeM =
                RegExp(r'^([A-Z0-9][A-Z0-9.\-]*) · (.*)$').firstMatch(o);
            final code = codeM?.group(1) ?? codes?[o];
            final rest = codeM?.group(2) ?? o;
            final enM = RegExp(r'^(.*?)\s*\(([^()]*)\)\s*$').firstMatch(rest);
            final title = isNew ? 'เพิ่ม "$o"' : enM?.group(1) ?? rest;
            final sub = isNew ? null : enM?.group(2);
            final fg = del ? _red : (on ? _blue : _inkTitle);
            return _Press(
              child: Material(
                color: on ? _blue.withValues(alpha: 0.04) : _panel,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.0),
                  side: BorderSide(
                      color: on ? _blue : const Color(0xFFDADCE0),
                      width: on ? 1.0 : 0.5),
                ),
                child: InkWell(
                  customBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.0)),
                  onTap: () => pick(o),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14.0, 10.0, 10.0, 10.0),
                    child: Row(children: [
                      if (del) ...[
                        Icon(Icons.delete_outline_rounded,
                            color: _red, size: 22.0),
                        const SizedBox(width: 10.0),
                      ],
                      Expanded(
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (code != null)
                                Text(code,
                                    style: _num(12.5,
                                        color: on ? _blue : _ink3,
                                        weight: FontWeight.w500)),
                              Row(children: [
                                Flexible(
                                  child: Text(title,
                                      maxLines: sub != null ? 1 : 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(15.0,
                                          color: fg,
                                          weight: on || del
                                              ? FontWeight.w600
                                              : FontWeight.w500)),
                                ),
                                // ตัวแนะนำในผลค้นหา (ไม่มีหัวข้อแยก) = ป้ายเล็ก
                                if (badge) ...[
                                  const SizedBox(width: 6.0),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6.0, vertical: 1.0),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE2EAF8),
                                      borderRadius: BorderRadius.circular(6.0),
                                    ),
                                    child: Text('แนะนำ',
                                        style: _t(11.0,
                                            color: _blue,
                                            weight: FontWeight.w600)),
                                  ),
                                ],
                              ]),
                              if (sub != null && sub.isNotEmpty)
                                Text(sub,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(12.5,
                                        color: _ink3, weight: FontWeight.w500)),
                            ]),
                      ),
                      if (on)
                        const Icon(Icons.check_rounded,
                            color: _blue, size: 20.0),
                    ]),
                  ),
                ),
              ),
            );
          }

          const gridDel = SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10.0,
            crossAxisSpacing: 10.0,
            mainAxisExtent: 88.0,
          );
          // มีตัวแนะนำและยังไม่ค้นหา: หัวข้อ "แนะนำ" + ตัวแนะนำ · ที่เหลือหลังปุ่ม "ดู…อื่น ⌄"
          Widget featuredView() {
            final feat = [
              for (final o in list)
                if (st.featured.contains(o)) o
            ];
            final rest = [
              for (final o in list)
                if (!st.featured.contains(o)) o
            ];
            Widget grid(List<String> xs) => GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  gridDelegate: gridDel,
                  itemCount: xs.length,
                  itemBuilder: (_, i) => gridTile(xs[i]),
                );
            Widget head(String t) => Padding(
                  padding: const EdgeInsets.fromLTRB(4.0, 4.0, 4.0, 8.0),
                  child: Text(t,
                      style: _t(13.0, color: _ink2, weight: FontWeight.w600)),
                );
            return ListView(
              padding: const EdgeInsets.fromLTRB(20.0, 4.0, 20.0, 24.0),
              children: [
                head('แนะนำ'),
                grid(feat),
                const SizedBox(height: 12.0),
                if (!more)
                  _Press(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        set(() => more = true);
                      },
                      child: Container(
                        height: 40.0,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _panel,
                          borderRadius: BorderRadius.circular(100.0),
                          border: Border.all(color: const Color(0xFFC4C7CC)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('ดู${st.short}อื่น',
                              style: _t(13.0,
                                  color: _inkTitle, weight: FontWeight.w600)),
                          const SizedBox(width: 6.0),
                          const Icon(Icons.keyboard_arrow_down_rounded,
                              size: 18.0, color: _inkTitle),
                        ]),
                      ),
                    ),
                  )
                else ...[
                  head('${st.short}อื่น'),
                  grid(rest),
                ],
              ],
            );
          }

          // มี footer: ท้ายรายการจางหายเข้า footer (ไม่ตัดขาดที่ขอบปุ่ม · ผู้ใช้ 2026-12-14 "footer section แปลก ๆ")
          Widget fadeEnd(Widget child) => !(multi || st.many)
              ? child
              : ShaderMask(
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
                          ((r.height - 28.0) / r.height).clamp(0.0, 1.0),
                          1.0
                        ],
                      ).createShader(r),
                  child: child);
          Widget listArea() => Expanded(
                child: fadeEnd(list.isEmpty
                    ? Center(
                        child:
                            Text('ไม่พบรายการ', style: _t(15.0, color: _ink3)))
                    // grid 2 คอลัมน์: แผ่นขาว เส้นขอบบาง 0.5 · ที่เลือก = ขอบน้ำเงิน + เครื่องหมายถูก
                    // ชื่อยาว (เช่น ICD-9-CM ภาษาอังกฤษ): แถวเต็มความกว้าง รหัสคอลัมน์ซ้าย ชื่อบรรทัดเดียว
                    // บุคลากร: แถว avatar + ชื่อเต็ม (บทบาทเป็นบรรทัดรอง) แบบเมนูแพทย์ผู้สั่ง
                    : st.people
                        ? ListView(
                            padding: const EdgeInsets.fromLTRB(
                                12.0, 4.0, 12.0, 24.0),
                            children: [
                              // เว้น 4 ระหว่างแถว ที่เลือกติดกันไม่รวมเป็นก้อนเดียว
                              for (final o in list)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4.0),
                                  child: _Press(
                                    child: Material(
                                      color: isOn(o)
                                          ? _blue.withValues(alpha: 0.06)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12.0),
                                      child: InkWell(
                                        borderRadius:
                                            BorderRadius.circular(12.0),
                                        onTap: () => pick(o),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12.0, vertical: 10.0),
                                          child: Row(children: [
                                            _docAvatar(o, 40.0),
                                            const SizedBox(width: 14.0),
                                            Expanded(
                                                child: _docName(o,
                                                    size: 16.0, bold: isOn(o))),
                                            // เลือกแล้ว + มีบทบาทย่อย: ตัวสลับ ผู้ทำ | ผู้ช่วย
                                            if (isOn(o) && st.tags != null)
                                              _tagSwitch(
                                                  st.tags!, st.tagOf!(o)!, (t) {
                                                HapticFeedback.selectionClick();
                                                st.setTag!(o, t);
                                                set(() {});
                                              })
                                            else if (isOn(o))
                                              const Icon(Icons.check_rounded,
                                                  color: _blue, size: 22.0),
                                          ]),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          )
                        // มีตัวแนะนำ (ยังไม่ค้นหา): หัวข้อแนะนำ + ดู…อื่น
                        : st.featured.isNotEmpty && q.isEmpty && cats.isEmpty
                            ? featuredView()
                            // มีหมวดซ้าย = แถวเสมอ (กรองเหลือน้อยไม่สลับเป็นการ์ดครึ่งกว้าง)
                            : cats.isNotEmpty ||
                                    list.any((o) =>
                                        o
                                            .replaceFirst(
                                                RegExp(r'\s*\([^()]*\)\s*$'),
                                                '')
                                            .length >
                                        32)
                                ? ListView.separated(
                                    controller: rowCtl.putIfAbsent(k, () {
                                      // แถวละ ~57 (บรรทัดเดียว + เส้นคั่น) · เว้นแถวก่อนหน้าไว้ 1 แถว
                                      final at = current == null
                                          ? -1
                                          : list.indexOf(current);
                                      return ScrollController(
                                          initialScrollOffset:
                                              at <= 1 ? 0.0 : (at - 1) * 57.0);
                                    }),
                                    padding: const EdgeInsets.fromLTRB(
                                        12.0, 4.0, 12.0, 24.0),
                                    itemCount: list.length,
                                    separatorBuilder: (_, __) => const Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 12.0),
                                      child: Divider(
                                          height: 1.0,
                                          thickness: 0.5,
                                          color: Color(0xFFDADCE0)),
                                    ),
                                    itemBuilder: (_, i) {
                                      final o = list[i];
                                      final on = isOn(o);
                                      final isNew = addNew && i == 0;
                                      final codeM = RegExp(
                                              r'^([A-Z0-9][A-Z0-9.\-]*) · (.*)$')
                                          .firstMatch(o);
                                      final code = codeM?.group(1) ?? codes?[o];
                                      // ช่วงรหัสท้ายชื่อ "(V01-V89)" = ป้ายเล็กหลังชื่อ (ไม่ใช่วงเล็บในข้อความ)
                                      final tagM = RegExp(
                                              r'^(.*?)\s*\(([A-Z]\d{2}(?:-[A-Z]\d{2})?)\)\s*$')
                                          .firstMatch(codeM?.group(2) ?? o);
                                      final title = isNew
                                          ? 'เพิ่ม "$o"'
                                          : tagM?.group(1) ??
                                              codeM?.group(2) ??
                                              o;
                                      final tag = tagM?.group(2);
                                      return _Press(
                                        child: Material(
                                          color: on
                                              ? _blue.withValues(alpha: 0.06)
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(12.0),
                                          child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(12.0),
                                            onTap: () => pick(o),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12.0,
                                                      vertical: 16.0),
                                              child: Row(children: [
                                                if (code != null)
                                                  SizedBox(
                                                    width: 64.0,
                                                    child: Text(code,
                                                        style: _num(15.0,
                                                            color: on
                                                                ? _blue
                                                                : _inkTitle,
                                                            weight: FontWeight
                                                                .w700)),
                                                  ),
                                                Expanded(
                                                    child: Row(children: [
                                                  Flexible(
                                                    child: Text(title,
                                                        style: _t(16.0,
                                                            color: on
                                                                ? _blue
                                                                : _inkTitle,
                                                            weight: on
                                                                ? FontWeight
                                                                    .w600
                                                                : FontWeight
                                                                    .w500)),
                                                  ),
                                                  if (tag != null) ...[
                                                    const SizedBox(width: 8.0),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 6.0,
                                                          vertical: 1.0),
                                                      decoration: BoxDecoration(
                                                        color: _panelSoft,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(6.0),
                                                      ),
                                                      child: Text(tag,
                                                          style: _num(11.5,
                                                              color: _ink2,
                                                              weight: FontWeight
                                                                  .w600)),
                                                    ),
                                                  ],
                                                ])),
                                                if (on)
                                                  const Icon(
                                                      Icons.check_rounded,
                                                      color: _blue,
                                                      size: 22.0),
                                              ]),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                : GridView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                        20.0, 4.0, 20.0, 24.0),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      mainAxisSpacing: 10.0,
                                      crossAxisSpacing: 10.0,
                                      mainAxisExtent: 88.0,
                                    ),
                                    itemCount: list.length,
                                    itemBuilder: (_, i) => gridTile(list[i],
                                        isNew: addNew && i == 0,
                                        badge: st.featured.contains(list[i])),
                                  )),
              );
          return SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.7,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (c, a) {
                final inbound = c.key == ValueKey(k);
                final dx = (inbound == fwd) ? 0.12 : -0.12;
                return FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: Offset(dx, 0.0), end: Offset.zero)
                        .animate(a),
                    child: c,
                  ),
                );
              },
              layoutBuilder: (cur, prev) =>
                  Stack(children: [...prev, if (cur != null) cur]),
              child: Column(key: ValueKey(k), children: [
                // หัว: ชื่อรายการใหญ่ + จำนวน (อ่านง่ายบน iPad)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 12.0),
                  child: Row(children: [
                    Expanded(
                      child: Text(label,
                          style: _t(18.0,
                              color: _inkTitle, weight: FontWeight.w700)),
                    ),
                    Text(
                        st.many
                            ? '${st.people || st.tags != null ? 'เลือกได้หลายคน' : 'เลือกได้หลายรายการ'}  เลือกแล้ว ${st.tags != null ? list.where(isOn).length : (current ?? '').split('\n').where((x) => x.trim().isNotEmpty).length}'
                            : st.page != null
                                ? ''
                                : '${list.length} รายการ',
                        style: _t(13.0, color: _ink3, weight: FontWeight.w500)),
                  ]),
                ),
                // ตัวเลือกน้อย (เห็นครบในจอเดียว เช่น ประเภทการวินิจฉัย 1–7): ไม่มีช่องค้นหา
                // ขั้นที่เป็นหน้าเฉพาะ (เช่น วันเวลา): แสดงหน้านั้นแทนรายการ + footer ของหน้าเอง
                // อยู่ใน sheet เดียวกัน เลื่อนเข้าแบบขั้นอื่น (ต่อเนื่อง ไม่ปิดแล้วเปิดแผ่นใหม่)
                if (st.page != null)
                  Expanded(child: st.page!(() => goTo(next)))
                else ...[
                  // มีหมวด (เช่น ประเภทอุบัติเหตุ): ซ้าย = หมวด + จำนวน · ขวา = ค้นหา + รายการ
                  // แบบแผ่นเพิ่มรายการนอกเทมเพลต (_soFilterSheet) · ไม่มีหมวด = ค้นหา + รายการเต็มกว้าง
                  if (cats.isEmpty) ...[
                    if (opts.length > 10) searchBox(),
                    listArea(),
                  ] else if (MediaQuery.sizeOf(ctx).width < 600.0) ...[
                    // มือถือ (ผู้ใช้ 2026-12-17): จอแคบแบ่ง 2 คอลัมน์ไม่พอ = คอลัมน์เดียว
                    // ค้นหา → ชิปหมวดเลื่อนแนวนอน (ทั้งหมด + หมวด พร้อมจำนวน) → รายการเต็มกว้าง
                    searchBox(),
                    SizedBox(
                      height: 52.0,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding:
                            const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 8.0),
                        children: [
                          for (final (i, (name, n)) in [
                            ('ทั้งหมด', opts.length),
                            for (final c in cats)
                              (c.$1, opts.where(c.$2).length),
                          ].indexed)
                            Padding(
                              padding:
                                  EdgeInsets.only(left: i == 0 ? 0.0 : 8.0),
                              child: Builder(builder: (_) {
                                final on = name == 'ทั้งหมด'
                                    ? cat == null
                                    : cat == name;
                                return _Press(
                                  radius: 100.0,
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      set(() => cat =
                                          name == 'ทั้งหมด' ? null : name);
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14.0),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: on ? _blue : _panel,
                                        borderRadius:
                                            BorderRadius.circular(100.0),
                                        border: Border.all(
                                            color: on
                                                ? _blue
                                                : const Color(0xFFDADCE0),
                                            width: 0.5),
                                      ),
                                      child: Text('$name $n',
                                          style: _t(14.0,
                                              color: on
                                                  ? Colors.white
                                                  : _inkTitle)),
                                    ),
                                  ),
                                );
                              }),
                            ),
                        ],
                      ),
                    ),
                    listArea(),
                  ] else
                    Expanded(
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 180.0,
                              child: ListView(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                children: [
                                  for (final (name, n) in [
                                    ('ทั้งหมด', opts.length),
                                    for (final c in cats)
                                      (c.$1, opts.where(c.$2).length),
                                  ])
                                    Builder(builder: (_) {
                                      final on = name == 'ทั้งหมด'
                                          ? cat == null
                                          : cat == name;
                                      return InkWell(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          set(() => cat =
                                              name == 'ทั้งหมด' ? null : name);
                                        },
                                        child: Container(
                                          height: 52.0,
                                          padding: const EdgeInsets.fromLTRB(
                                              24.0, 0.0, 16.0, 0.0),
                                          decoration: BoxDecoration(
                                            gradient: on
                                                ? const LinearGradient(colors: [
                                                    Color(0xFFE2EAF8),
                                                    Color(0x00E2EAF8)
                                                  ])
                                                : null,
                                            border: Border(
                                                right: BorderSide(
                                                    color: on
                                                        ? _blue
                                                        : Colors.transparent,
                                                    width: 3.0)),
                                          ),
                                          child: Row(children: [
                                            Expanded(
                                              child: Text(name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: _t(15.0,
                                                      color: on ? _blue : _ink2,
                                                      weight: on
                                                          ? FontWeight.w700
                                                          : FontWeight.w500)),
                                            ),
                                            Text('$n',
                                                style: _num(12.5,
                                                    color: _ink3,
                                                    weight: FontWeight.w500)),
                                          ]),
                                        ),
                                      );
                                    }),
                                ],
                              ),
                            ),
                            const VerticalDivider(
                                width: 1.0, thickness: 1.0, color: _line),
                            Expanded(
                              child: Column(children: [
                                const SizedBox(height: 4.0),
                                searchBox(),
                                listArea(),
                              ]),
                            ),
                          ]),
                    ),
                  // ท้าย sheet หลายขั้น (แบบ sheet วัด V/S): ข้าม | ถัดไป ชื่อขั้นถัดไป / เสร็จ
                  // เลือกได้หลายรายการ: มี footer เสมอ (แตะรายการไม่ปิด sheet)
                  if (multi || st.many)
                    // ขอบข้าง 16 ตรงรายการ · ล่าง 8: แผ่น (_placedSheet) เว้นแถบ home ให้แล้ว ไม่เว้นซ้ำ
                    // (เดิม 16 + SafeArea ซ้อนกับของแผ่น = ช่องว่างใหญ่ · ผู้ใช้ 2026-12-14 "ทำไม bottom padding มันเยอะจัง")
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 8.0),
                      child: SafeArea(
                        top: false,
                        bottom: false,
                        child: Row(children: [
                          Expanded(
                            child: SizedBox(
                              height: 48.0,
                              child: OutlinedButton(
                                // แคปซูลแบบปุ่ม footer อื่นของแอป (_navBtn)
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                      color: Color(0xFFDADCE0), width: 0.5),
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: () => goTo(last ? null : k + 1),
                                child: Text('ข้าม',
                                    style: _t(14.0,
                                        color: _ink2, weight: FontWeight.w600)),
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
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: () => goTo(next),
                                child: Text(
                                    next == null
                                        ? 'เสร็จ'
                                        : 'ถัดไป  ${steps[next].short}',
                                    style: _t(15.0,
                                        color: Colors.white,
                                        weight: FontWeight.w700)),
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                ],
              ]),
            ),
          );
        });
      },
    );
  }

  Widget _guideFieldCard(String label, String hint, String? value, bool done,
      {bool big = false, bool fill = false, VoidCallback? onPick}) {
    final opts = _fieldOptions(label, hint);
    final unit = _fieldUnit(hint);
    // ตัวเลือกที่ตรงกับค่า: ตรงทั้งคำก่อน แล้วค่อยคำที่อยู่ในค่า (ยาวสุดชนะ)
    String? sel;
    if (value != null && opts.isNotEmpty) {
      sel = opts.contains(value)
          ? value
          : (opts.where((o) => value.contains(o)).toList()
                ..sort((a, b) => b.length.compareTo(a.length)))
              .firstOrNull;
    }
    Widget field;
    final groups = _fieldGroups(label);
    if (_isMultiField(label)) {
      // Diagnosis Text / ICD-10: หลายรายการ เพิ่ม/แก้/ลบทีละรายการ
      field = _multiList(label, value, big: big, fill: fill);
    } else if (groups.length > 1) {
      // หลายช่องย่อย: ค่ารวมเป็น "ตัวเลือก · ตัวเลือก" ตามลำดับกลุ่ม
      String? pickOf(List<String> o) {
        if (value == null) return null;
        final hit = o.where((x) => value.contains(x)).toList()
          ..sort((a, b) => b.length.compareTo(a.length));
        return hit.firstOrNull;
      }

      // ค่าเก็บตามตำแหน่งกลุ่ม "a · b" (กลุ่มที่ยังไม่เลือก = "-")
      // กลุ่มที่ตัวเลือกซ้ำกัน (รูม่านตาซ้าย/ขวา) จึงแยกกันได้
      final parts = value?.split(' · ');
      final cur = [
        for (var gi = 0; gi < groups.length; gi++)
          parts != null && parts.length == groups.length
              ? (groups[gi].$2.contains(parts[gi]) ? parts[gi] : null)
              : pickOf(groups[gi].$2)
      ];
      void setGroup(int gi, String o) {
        final next = [...cur]..[gi] = o;
        setState(() {
          _lastFilled = [(_speechStep, label, value)];
          _filled[_speechStep][label] = next.map((x) => x ?? '-').join(' · ');
        });
        // ครบทุกกลุ่มแล้วค่อยพลิกไปช่องถัดไป
        if (next.every((x) => x != null)) onPick?.call();
      }

      // ช่องย่อยละก้อน: ชื่อเล็กด้านบน · ตัวเลือกไม่เกิน 4 เป็นชิป มากกว่านั้นเป็นปุ่มเลือกจากรายการ
      field = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var gi = 0; gi < groups.length; gi++)
            Padding(
              padding: EdgeInsets.only(top: gi == 0 ? 0 : (big ? 16.0 : 5.0)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(groups[gi].$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(big ? 12.5 : 8.5,
                          color: _ink2, weight: FontWeight.w600)),
                  SizedBox(height: big ? 8.0 : 3.0),
                  big && groups[gi].$2.length <= 4
                      ? _wfOptGrid(
                          groups[gi].$2, cur[gi], (o) => setGroup(gi, o))
                      : groups[gi].$2.length <= 4
                          ? Wrap(
                              spacing: big ? 8.0 : 5.0,
                              runSpacing: big ? 8.0 : 5.0,
                              children: [
                                for (final o in groups[gi].$2)
                                  _optChip(o, o == cur[gi], false,
                                      () => setGroup(gi, o),
                                      size: big ? 13.0 : 9.0),
                              ],
                            )
                          : InkWell(
                              onTap: () async {
                                final o = await _listSheet(
                                    groups[gi].$1, groups[gi].$2,
                                    current: cur[gi]);
                                if (o != null && mounted) setGroup(gi, o);
                              },
                              borderRadius: BorderRadius.circular(10.0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12.0, vertical: 7.0),
                                decoration: BoxDecoration(
                                  color: _panelSoft,
                                  borderRadius: BorderRadius.circular(10.0),
                                  border: Border.all(
                                      color: cur[gi] != null
                                          ? _blue.withValues(alpha: 0.5)
                                          : _line),
                                ),
                                child: Row(children: [
                                  Expanded(
                                    child: Text(cur[gi] ?? 'เลือก…',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: _t(big ? 12.0 : 9.5,
                                            color: cur[gi] != null
                                                ? _inkTitle
                                                : _ink3,
                                            weight: cur[gi] != null
                                                ? FontWeight.w600
                                                : FontWeight.w400)),
                                  ),
                                  const Icon(Icons.expand_more_rounded,
                                      size: 16.0, color: _ink3),
                                ]),
                              ),
                            ),
                ],
              ),
            ),
        ],
      );
    } else if (big && label.contains('วันที่') && label.contains('เวลา')) {
      // วันที่-เวลา: ปุ่ม "ตอนนี้" + date time picker
      field = _dateTimeField(label, value, onPick);
    } else if (big && label == _dispLabel && opts.isNotEmpty) {
      // สภาพผู้ป่วยออกจาก ER: การ์ดเลือกในหน้าเลย (ไม่เปิดรายการซ้อน)
      field = _dispCards(opts, sel, (o) {
        setState(() {
          _lastFilled = [(_speechStep, label, value)];
          _filled[_speechStep][label] = o;
        });
        // ยังไม่ระบุวันที่/เวลาออกจากห้อง (อยู่หน้าเดียวกัน) = ยังไม่พลิกไปหน้าถัดไป
        if (_hasOutTime(_speechStep) &&
            (_filled[_speechStep][_outTimeLabel] ?? '').isEmpty) {
          return;
        }
        onPick?.call();
      });
    } else if (big && opts.length >= 2 && opts.length <= 4) {
      // ตัวเลือกน้อย (ปกติ/ผิดปกติ/ไม่ได้ตรวจ, มี/ไม่มี ...): ปุ่มใหญ่กว้างเท่ากัน กดง่าย
      void pick(String o) {
        setState(() {
          _lastFilled = [(_speechStep, label, value)];
          _filled[_speechStep][label] = o;
        });
        // ผิดปกติ: บังคับระบุรายละเอียดทันที
        if (_needsDetail(_speechStep, label)) {
          // โฟกัสช่องรายละเอียดใต้ตัวเลือก พิมพ์ต่อได้ทันที (ไม่เปิด dialog)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _inlineFocusOf('$label - รายละเอียด').requestFocus();
          });
          return;
        }
        onPick?.call();
      }

      // ตัวเลือกยาว (เช่น ข้อบ่งชี้กรณีฉุกเฉิน): เรียงคนละบรรทัด อ่านครบ ไม่ย่อ
      final stacked = opts.any((o) => o.length > 10);
      field = stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < opts.length; i++) ...[
                  if (i > 0) const SizedBox(height: 5.0),
                  _bigChoice(opts[i], opts[i] == sel, () => pick(opts[i]),
                      height: 34.0, left: true),
                ],
              ],
            )
          : Row(children: [
              for (var i = 0; i < opts.length; i++) ...[
                if (i > 0) const SizedBox(width: 6.0),
                Expanded(
                    child: _bigChoice(
                        opts[i], opts[i] == sel, () => pick(opts[i]))),
              ],
            ]);
    } else if (big && opts.isNotEmpty && opts.length <= 8) {
      // แผง workflow ใช้ชิปตัวเลือกชุดเดียวกับหน้าคัดกรองส่งตรวจ
      field = _wfOptGrid(opts, sel, (o) {
        setState(() {
          _lastFilled = [(_speechStep, label, value)];
          _filled[_speechStep][label] = o;
        });
        onPick?.call();
      });
    } else if (opts.isNotEmpty && opts.length <= 8) {
      field = Wrap(
        spacing: big ? 7.0 : 4.0,
        runSpacing: big ? 7.0 : 4.0,
        children: [
          for (final o in opts)
            InkWell(
              onTap: () {
                setState(() {
                  _lastFilled = [(_speechStep, label, value)];
                  _filled[_speechStep][label] = o;
                });
                onPick?.call();
              },
              borderRadius: BorderRadius.circular(100.0),
              child: Container(
                padding: big
                    ? const EdgeInsets.symmetric(
                        horizontal: 14.0, vertical: 7.0)
                    : const EdgeInsets.symmetric(
                        horizontal: 8.0, vertical: 3.0),
                decoration: BoxDecoration(
                  color: o == sel ? _blue : _panel,
                  borderRadius: BorderRadius.circular(100.0),
                  border: Border.all(color: o == sel ? _blue : _line),
                ),
                child: Text(o,
                    style: _t(big ? 12.5 : 9.0,
                        color: o == sel ? Colors.white : _ink2,
                        weight: o == sel ? FontWeight.w700 : FontWeight.w500)),
              ),
            ),
        ],
      );
    } else {
      // ช่องพิมพ์ (หรือ dropdown ที่ตัวเลือกยาว แสดงเป็นช่องเลือก)
      final dropdown = opts.length > 8;
      final hpiBox = big && label == 'HPI' && _isHpiStep(_speechStep);
      // ช่องพิมพ์: พิมพ์ในช่องได้เลย (ไม่เปิด dialog) · แตะขอบกล่องก็โฟกัสช่อง
      field = InkWell(
        onTap: () => dropdown
            ? _pickFromList(label, opts, onPick: onPick)
            : _inlineFocusOf(label).requestFocus(),
        borderRadius: BorderRadius.circular(8.0),
        child: Container(
          height: fill && unit.isEmpty && !dropdown ? double.infinity : null,
          alignment: fill ? Alignment.topLeft : null,
          padding: hpiBox
              ? const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0)
              : big
                  ? const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0)
                  : const EdgeInsets.symmetric(horizontal: 9.0, vertical: 6.0),
          // ช่อง HPI: การ์ดขาวมุมโค้งในกรอบ _hpiShell
          // Google outlined text field: พื้นขาว เส้นขอบเทา มีค่าแล้ว = ขอบฟ้า
          decoration: BoxDecoration(
            color: _panel,
            borderRadius:
                BorderRadius.circular(hpiBox ? 14.0 : (big ? 12.0 : 8.0)),
            border: Border.all(
                // แบบช่องกรอกหน้าส่งตรวจ: ขอบเทาเข้ม · มีค่า = ขอบฟ้าหนา
                color:
                    value != null && !hpiBox ? _blue : const Color(0xFF80868B),
                width: value != null && !hpiBox ? 2.0 : 1.0),
          ),
          child: Row(children: [
            Expanded(
              child: value != null && unit.isEmpty && _diffs[label] != null
                  // ผู้ช่วยเพิ่งแก้: พิมพ์ส่วนที่เพิ่มทีละตัว (เขียว) ขีดฆ่าส่วนที่แก้ ส่วนที่ลบเป็นแดง
                  ? _TextDiff(
                      key: ValueKey('diff_${label}_${_diffs[label]!.$2}'),
                      before: _diffs[label]!.$1,
                      after: value,
                      style: _t(big ? 13.5 : 10.0,
                          color: _inkTitle, weight: FontWeight.w600),
                      onDone: () {
                        if (mounted) setState(() => _diffs.remove(label));
                      },
                    )
                  : dropdown
                      ? Text(value ?? (hint.isEmpty ? 'เลือก…' : hint),
                          maxLines: big ? 8 : 3,
                          overflow: TextOverflow.ellipsis,
                          style: _t(big ? 13.5 : 10.0,
                              color: value != null ? _inkTitle : _ink3,
                              weight: value != null
                                  ? FontWeight.w600
                                  : FontWeight.w400))
                      : _inlineInput(label, value,
                          hint: unit.isNotEmpty
                              ? '–'
                              : hint.isEmpty
                                  ? 'พิมพ์หรือพูด…'
                                  : hint,
                          // ข้อความในช่องพิมพ์: medium (ตัวเลขยังหนา)
                          style: unit.isEmpty
                              ? _t(big ? 13.5 : 10.0,
                                  color: _inkTitle, weight: FontWeight.w500)
                              : _num(big ? 20.0 : 12.0,
                                  color: _inkTitle, weight: FontWeight.w700),
                          hintStyle: unit.isEmpty
                              ? _t(big ? 13.5 : 10.0, color: _ink3)
                              : _num(big ? 20.0 : 12.0,
                                  color: _ink3, weight: FontWeight.w700),
                          fill: fill && unit.isEmpty,
                          // ช่องใหญ่: สูงตามจำนวนบรรทัดที่พิมพ์ ไม่จำกัด (ไม่เลื่อนในช่อง)
                          maxLines: big ? null : 3,
                          numeric: unit.isNotEmpty),
            ),
            if (unit.isNotEmpty)
              Text(unit, style: _t(big ? 12.0 : 9.0, color: _ink3)),
            if (dropdown)
              const Icon(Icons.expand_more_rounded, size: 15.0, color: _ink3),
          ]),
        ),
      );
    }
    // flipbook มีหัวการ์ดของตัวเอง ใช้เฉพาะช่องกรอก
    if (big) return field;
    return Container(
      margin: const EdgeInsets.only(bottom: 6.0),
      padding: const EdgeInsets.fromLTRB(9.0, 7.0, 9.0, 8.0),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(
            color: _lastFilled.any((f) => f.$2 == label)
                ? _blue
                : (done ? _line : _blue.withValues(alpha: 0.35))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(label,
                  style: _t(9.5, color: _ink2, weight: FontWeight.w700)),
            ),
            Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 13.0,
                color: done ? _blue : _g5),
          ]),
          const SizedBox(height: 5.0),
          field,
        ],
      ),
    );
  }

  // ================================================ Generative UI ของผู้ช่วย
  // ผู้ช่วยตอบเป็นบล็อก UI (er_genui.dart) วาดในแผงขวาระหว่างโหมดพูด
  // แพทย์เห็นข้อมูลที่ต้องใช้ + ลงมือได้ในที่เดียว ไม่ต้องสลับแท็บ
  // แต่ละขั้นมีบล็อกตั้งต้น (_guideUi) เสมอ ผู้ช่วยเสริม/แทนที่ได้ตามบทสนทนา

  /// บล็อกตั้งต้นของขั้น: พาแพทย์ไปตามเส้นทางเคสแม้ผู้ช่วยยังไม่ตอบ UI มา
  List<ErUiBlock> _guideUi(int step) {
    final c = _case;
    final p = _caseP();
    final out = <ErUiBlock>[];
    ErUiBlock b(String type, Map<String, dynamic> d) => erParseUi([
          {'type': type, ...d}
        ]).map((x) => ErUiBlock(x.type, x.data, source: 'guide')).first;
    final allergy = c.allergies.isEmpty
        ? null
        : b('alert', {
            'level': 'critical',
            'title': 'แพ้ยา / แพ้อาหาร',
            'text': c.allergies.join(' · '),
          });
    final fast = switch (p.type) {
      _Ptype.stroke => ('Door-to-needle (rtPA)', 60),
      _Ptype.stemi => ('Door-to-balloon (PCI)', 90),
      _Ptype.sepsis => ('Sepsis bundle 1 ชม.', 60),
      _Ptype.trauma => ('Golden hour', 60),
      _ => null,
    };
    final arrive = c.times.isEmpty ? null : c.times.first;
    ErUiBlock? timer() => fast == null || arrive == null
        ? null
        : b('timer', {
            'label': fast.$1,
            'since': c.onset ?? arrive,
            'target_min': fast.$2
          });

    // พยาบาลคัดกรอง ขั้นระดับ ESI: สรุปความเร่งด่วนโดยผู้ช่วย + ระดับที่แนะนำ
    if (ErSession.instance.isTriage && step == _steps.length - 1) {
      out.add(b('brief', {'title': 'สรุปความเร่งด่วน', 'esi_ai': true}));
    }
    // สั่งการรักษา: ทุกบทบาทใช้หน้าเดียวกัน (พยาบาลสั่งได้เหมือนแพทย์ · ระบุแพทย์ผู้สั่งตอนบันทึก)
    if (_steps[step].$2 == 'สั่งการรักษา') {
      _ordersGuide(out, b, allergy, timer());
      return _withReview(out, step, b);
    }
    if (ErSession.instance.isNurse) {
      if (step == 1)
        out.add(b('vitals', {
          'keys': ['hr', 'bp', 'spo2', 'rr', 'bt', 'gcs']
        }));
      if (allergy != null) out.add(allergy);
      // ออกจาก ER (แสดงเป็น "จำหน่าย"): หน้าลงนัดติดตามต่อจากฟอร์ม
      // (ขั้นจำหน่ายของแพทย์ถูกเอาออก 2026-10-19 หน้าลงนัดเลยมาอยู่ที่พยาบาล 2026-11-27)
      if (_steps[step].$2 == 'ออกจาก ER') {
        // เมนูย่อยนัดหมาย: หน้าแนะนำก่อนเสมอ (P4) แล้วค่อยหน้ารายการนัด
        out.add(b('brief', {'title': 'นัดหมาย', 'appt_intro': true}));
        out.add(b('brief', {'title': 'นัดหมาย', 'appt': true}));
        // หน้าที่ 2 ของเมนูย่อยนัดหมาย (stepper: นัดติดตาม | คำแนะนำ)
        out.add(b('brief', {'title': 'คำแนะนำผู้ป่วย', 'appt_advice': true}));
        // หน้าสรุปของเมนูย่อยนัดหมาย (ตรวจทานก่อนบันทึกนัด)
        out.add(b('brief', {'title': 'สรุปนัดหมาย', 'appt_review': true}));
      }
      return _withReview(out, step, b);
    }
    switch (step) {
      case 0:
        out.add(b('brief', {
          'title':
              '${c.sex} ${c.ageText} · ${p.esi == null ? 'รอคัดกรอง' : 'ESI ${p.esi!.level}'}',
          'points': [
            c.cc,
            if (c.underlying.isNotEmpty)
              'โรคประจำตัว: ${c.underlying.join(', ')}',
            if (c.dx.isNotEmpty) 'Dx: ${c.dx.first.text}',
          ],
        }));
        out.add(b('vitals', {
          'keys': ['hr', 'bp', 'spo2', 'rr', 'bt', 'gcs']
        }));
        if (allergy != null) out.add(allergy);
        final t = timer();
        if (t != null) out.add(t);
      case 1:
      case 2:
      case 3:
        // ตรวจร่างกาย: เปิดมาเป็นหน้ารวมทุกระบบเลย (เลือกเทมเพลตจากแท็บบนการ์ด)
        break;
      case 4:
        // วินิจฉัย: ฟอร์ม ICD-10 อย่างเดียว (แล็บผิดปกติดูได้จากแผงขวา)
        break;
      default:
        // จำหน่าย: หน้าลงนัดติดตาม ต่อจากฟอร์ม (แผงขวาลงข้อมูล · แท็บนัดหมายซ้ายแสดงผล)
        if (_steps[step].$2 == 'จำหน่าย') {
          // เมนูย่อยนัดหมาย: หน้าแนะนำก่อนเสมอ (P4) แล้วค่อยหน้ารายการนัด
          out.add(b('brief', {'title': 'นัดหมาย', 'appt_intro': true}));
          out.add(b('brief', {'title': 'นัดหมาย', 'appt': true}));
          // หน้าที่ 2 ของเมนูย่อยนัดหมาย (stepper: นัดติดตาม | คำแนะนำ)
          out.add(b('brief', {'title': 'คำแนะนำผู้ป่วย', 'appt_advice': true}));
          // หน้าสรุปของเมนูย่อยนัดหมาย (ตรวจทานก่อนบันทึกนัด)
          out.add(b('brief', {'title': 'สรุปนัดหมาย', 'appt_review': true}));
        }
        out.add(b('brief', {
          'title': 'สรุปก่อนจำหน่าย',
          'points': [
            if (c.dx.isNotEmpty) 'Dx: ${c.dx.map((d) => d.text).join(', ')}',
            'ขั้นถัดไป: ${c.nextStep}${c.nextDetail.isEmpty ? '' : ' · ${c.nextDetail}'}',
            if (c.disposition.isNotEmpty) 'Disposition: ${c.disposition}',
          ],
        }));
    }
    return _withReview(out, step, b);
  }

  /// บล็อกตั้งต้นของขั้นสั่งการรักษา (แพทย์และพยาบาลใช้ร่วมกัน)
  void _ordersGuide(
      List<ErUiBlock> out,
      ErUiBlock Function(String, Map<String, dynamic>) b,
      ErUiBlock? allergy,
      ErUiBlock? t) {
    // เลือก Order Set ก่อน (ย้ายมาจากแท็บคำสั่งแพทย์)
    out.add(b('brief', {'title': 'สั่ง Standing Order', 'order_pick': true}));
    // ใบคำสั่งของชุดที่เลือก (Figma 331-350): Progress Note / One Day / Continuation
    // แต่ละแฟ้มเป็นขั้นย่อยของตัวเองใน stepper
    for (final f in _soFolders())
      out.add(b('brief', {'title': f.$2, 'so_doc': true, 'folder': f.$1}));
    if (allergy != null) out.add(allergy);
    // รายละเอียดคำสั่งกรอกทีละรายการในหน้า One Day / Continuation แล้ว
    // ไม่มีหน้าย่อยแยกหมวด (ยา Lab X-ray หัตถการ) ซ้ำอีก
    if (t != null) out.add(t);
  }

  /// ท้ายทุกขั้นของทุกบทบาท: ฟอร์มครบทุกช่อง + หน้าสรุปก่อนยืนยันบันทึก
  List<ErUiBlock> _withReview(List<ErUiBlock> out, int step,
      ErUiBlock Function(String, Map<String, dynamic>) b) {
    final last = _stepLast(step);
    return [
      ...out,
      b('form', {
        'title': _steps[step].$2,
        'fields': [for (final (l, _) in _forms[step]) l],
      }),
      b('next_step', {
        'review': true,
        'title': last ? 'ยืนยันและจบเคส' : 'ยืนยันบันทึก',
        'action': last ? 'summary' : 'confirm_step',
      }),
    ];
  }

  List<ErUiBlock> get _uiSeq {
    // สั่งการรักษา: กรอกรายละเอียดทีละรายการในหน้า One Day / Continuation แล้ว
    // ฟอร์มแยกหมวด (ยา/เวชภัณฑ์ Lab X-ray หัตถการ อื่น ๆ) ซ้ำกับหน้านั้น ไม่แสดง
    final orders = _steps[_speechStep].$2 == 'สั่งการรักษา';
    // ข้อมูลที่หน้ารายละเอียดแสดงอยู่แล้ว (สัญญาณชีพ แล็บ แพ้ยา ...) ไม่แสดงซ้ำ
    // ตัดตามชนิดข้อมูล ไม่ขึ้นกับแท็บ แผงผู้ช่วยจึงเหมือนเดิมทุกแท็บ
    // ไม่ใช้ generative UI แล้ว: แสดงเป็นขั้น ๆ เฉพาะตัวช่วยกรอก → ช่องฟอร์มทีละช่อง → สรุปยืนยัน
    final list = [
      // หน้าแรกของทุกขั้น: หน้าคำแนะนำ (ขั้นนี้ทำอะไร กรอกอะไร ใช้งานยังไง)
      ErUiBlock(ErUiType.brief, const {'intro': true}, source: 'guide'),
      for (final b in _guideUi(_speechStep))
        if (_pinnedBlock(b) ||
            (b.type == ErUiType.form && !orders) ||
            b.type == ErUiType.nextStep)
          b
    ];
    int rank(ErUiBlock b) => b.data['intro'] == true
        ? -2
        : (b.type == ErUiType.alert && b.str('level') == 'critical')
            ? -1
            // นัดหมาย: หลังฟอร์มจำหน่าย ก่อนสรุป
            : b.data['appt'] == true ||
                    b.data['appt_intro'] == true ||
                    b.data['appt_advice'] == true ||
                    b.data['appt_review'] == true
                ? _uiOrder[ErUiType.orderSet]!
                : _uiOrder[b.type]!;
    // stable sort
    final idx = {for (var i = 0; i < list.length; i++) list[i]: i};
    list.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : idx[a]!.compareTo(idx[b]!);
    });
    return list;
  }

  Widget _agentBar() {
    final seq = _uiSeq;
    final n = seq.length;
    final at = n == 0 ? 0 : _uiIdx.clamp(0, n - 1);
    final cur = n == 0 ? null : seq[at];
    // กรอกครบทุกช่องของขั้น: พาไปหน้าสรุปยืนยันเอง (ครั้งเดียวต่อการครบ)
    // กำลังพิมพ์ในช่องอยู่: รอพิมพ์เสร็จ (ออกจากช่อง) ค่อยพาไปหน้าตรวจสอบ
    // วินิจฉัย: ลงได้หลายโรค ไม่เด้งไปหน้าสรุปเองหลังลงโรคแรก (แพทย์กด "ถัดไป" เอง)
    // ไม่พาไปหน้าสรุปเองเมื่อกรอกครบ (ผู้ใช้ 2026-11-03): กด "ถัดไป" เองเสมอ
    final busy = _agentStatus.isNotEmpty;
    final say = busy
        ? _agentStatus
        : (_agentSay.isEmpty ? 'น้องช่วยพร้อมค่ะ' : _agentSay);
    final total = _pageCount(seq);
    final page = _pageAt(seq);
    final showChoices = _agentChoices != null &&
        !_agentBusy &&
        cur?.type != ErUiType.form &&
        cur?.data['pe_pick'] != true &&
        cur?.data['hpi_pick'] != true;
    return Positioned(
      left: 12.0,
      right: 12.0,
      bottom: 12.0,
      height: _barH,
      child: RepaintBoundary(
        child: Container(
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: _line),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x220B1B3F),
                  blurRadius: 28.0,
                  offset: Offset(0, 10)),
            ],
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // ---- ซ้าย: ขั้น + คำถาม
            SizedBox(
              width: 290.0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _barSteps(),
                    const SizedBox(height: 10.0),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 22.0,
                          height: 22.0,
                          margin: const EdgeInsets.only(top: 1.0),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                                colors: [Color(0xFF3B5BDB), Color(0xFF001B7C)]),
                          ),
                          child: Icon(
                              _agentBusy
                                  ? Icons.more_horiz_rounded
                                  : Icons.auto_awesome_rounded,
                              size: 12.0,
                              color: Colors.white),
                        ),
                        const SizedBox(width: 8.0),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            layoutBuilder: (a, b) => Stack(
                                alignment: Alignment.topLeft,
                                children: [...b, if (a != null) a]),
                            child: Text(say,
                                key: ValueKey(say),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: _t(12.5,
                                    color: busy ? _ink3 : _inkTitle,
                                    weight: FontWeight.w600,
                                    height: 1.4)),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    if (showChoices)
                      SizedBox(
                        height: 28.0,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final o in _agentChoices!.$2)
                              Padding(
                                padding: const EdgeInsets.only(right: 6.0),
                                child: _optChip(o, false, false,
                                    () => _pickChoice(_agentChoices!.$1, o),
                                    size: 11.0),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const VerticalDivider(width: 1.0, color: _line),
            // ---- กลาง: สิ่งที่ต้องทำตอนนี้ (ช่องเดียว / การ์ดเดียว)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 4.0),
                child: cur == null
                    ? Center(
                        child: Text('แตะไมค์แล้วพูดได้เลย',
                            style: _t(12.0, color: _ink3)))
                    : GestureDetector(
                        // ไม่ปัดซ้าย/ขวาเปลี่ยนหน้า (ผู้ใช้ 2026-11-02): ไปต่อ/ย้อนด้วยปุ่มใน footer เท่านั้น
                        onHorizontalDragEnd: null,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          layoutBuilder: (a, b) => Stack(
                              alignment: Alignment.topLeft,
                              children: [...b, if (a != null) a]),
                          child: KeyedSubtree(
                            key: ValueKey(
                                '${_speechStep}_${at}_${cur.key}_$_agentUiGen'),
                            child: SizedBox(
                              height: _barH - 16.0,
                              child: _uiBlock(cur),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            const VerticalDivider(width: 1.0, color: _line),
            // ---- ขวา: หน้า + ไมค์ + ปิด
            SizedBox(
              width: 112.0,
              child: Stack(children: [
                Positioned(
                  top: 6.0,
                  right: 6.0,
                  child: _dockArrow(Icons.close_rounded, _closeSpeech),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (total > 1)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        _dockArrow(
                            Icons.chevron_left_rounded,
                            page > 0
                                ? () => _pageGo(seq, _prevPage(seq, page))
                                : null),
                        Text('${page + 1}/$total',
                            style: _num(10.5,
                                color: _ink2, weight: FontWeight.w700)),
                        _dockArrow(
                            Icons.chevron_right_rounded,
                            page < total - 1
                                ? () => _pageGo(seq, page + 1)
                                : null),
                      ])
                    else
                      const SizedBox(height: 22.0),
                    const SizedBox(height: 8.0),
                    _barMic(),
                    const SizedBox(height: 6.0),
                    ValueListenableBuilder<int>(
                      valueListenable: _micFrame,
                      builder: (_, __, ___) => _micLabel(),
                    ),
                  ],
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  /// จุดความคืบหน้าของขั้น (แตะเพื่อข้ามไปขั้นนั้น) + ชื่อขั้นปัจจุบัน
  Widget _barSteps() => Row(children: [
        for (final i in _stepOrder)
          GestureDetector(
            onTap: () {
              if (i == _speechStep) return;
              _robot.stop();
              _stopRecord(send: false);
              setState(() => _speechStep = i);
              _agentGreet();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: i == _speechStep ? 18.0 : 8.0,
              height: 8.0,
              margin: const EdgeInsets.only(right: 4.0),
              decoration: BoxDecoration(
                color: _speechDone.contains(i)
                    ? _blue
                    : (i == _speechStep ? _blue : _line),
                borderRadius: BorderRadius.circular(100.0),
              ),
            ),
          ),
        const SizedBox(width: 6.0),
        Expanded(
          child: Text(
              'ขั้น ${_stepPos(_speechStep) + 1}/$_stepCount · ${_steps[_speechStep].$2}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _t(10.0, color: _ink3, weight: FontWeight.w600)),
        ),
      ]);

  /// ไมค์ในแถบ: แตะเปิด แตะอีกครั้งปิดแล้วส่ง · คลื่นรอบปุ่มตามเสียงจริงตอนฟัง
  Widget _barMic() {
    const r = 26.0;
    return SizedBox(
      width: r * 2 + 28.0,
      height: r * 2 + 28.0,
      child: Stack(alignment: Alignment.center, children: [
        if (_recording)
          Positioned.fill(
            child: IgnorePointer(
              child: ValueListenableBuilder<int>(
                valueListenable: _micFrame,
                builder: (_, __, ___) => CustomPaint(
                  painter: _MicWave(levels: _wave, inner: r + 3.0, color: _red),
                ),
              ),
            ),
          ),
        Material(
          color: _recording ? _red : (_agentBusy ? _g5 : _blue),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          elevation: 4.0,
          shadowColor: _blue.withValues(alpha: 0.4),
          // แตะ = เปิดไมค์ · แตะอีกครั้ง = ปิดแล้วส่ง (ไม่ต้องกดค้าง)
          child: InkWell(
            onTap: _micToggle,
            child: SizedBox(
              width: r * 2,
              height: r * 2,
              child: Icon(
                  _recording
                      ? Icons.graphic_eq_rounded
                      : (_agentBusy
                          ? Icons.more_horiz_rounded
                          : Icons.mic_rounded),
                  size: 24.0,
                  color: Colors.white),
            ),
          ),
        ),
      ]),
    );
  }

  /// ข้อความสถานะใต้ไมค์ (บรรทัดเดียว)
  Widget _micLabel() {
    final talking = _robot.mood == ErAuraMood.talking;
    final (text, col) = _recording
        ? (
            'แตะเพื่อส่ง ${_recSec ~/ 60}:${(_recSec % 60).toString().padLeft(2, '0')}',
            _red
          )
        : _agentBusy
            ? ('กำลังคิด…', _ink2)
            : talking
                // ผู้ช่วยพูดออกเสียงอยู่ (ไม่ใช่ไมค์เปิด)
                ? ('ผู้ช่วยพูดอยู่', _blue)
                : ('แตะเพื่อพูด', _ink3);
    return Text(text,
        maxLines: 1, style: _num(9.5, color: col, weight: FontWeight.w700));
  }

  /// จำนวนหน้าของขั้นนี้: การ์ดทั่วไป 1 หน้า ฟอร์ม 1 หน้าต่อช่อง
  /// ขั้นที่แสดงทุกช่องของฟอร์มในหน้าเดียว (ไม่แบ่งหน้าละช่อง)
  /// พยาบาล "ออกจาก ER": ช่องสั้นและกรอกต่อเนื่องกัน ดูพร้อมกันสะดวกกว่า
  /// แพทย์ "ตรวจร่างกาย": ทุกระบบอยู่หน้าเดียว (การ์ดแบบ HPI)
  /// (ออกจาก ER ของพยาบาลแบ่งเป็น stepper หน้าละช่องแล้ว 2026-11-18)
  bool get _formAllAtOnce => _isPeStep(_speechStep);

  /// ตรวจร่างกาย: ผลตรวจ (PE) → บันทึกการตรวจแบบละเอียด → [ทบทวนระบบ (ROS)]
  int _pagesOf(ErUiBlock b) => b.type != ErUiType.form
      ? 1
      : _isPeStep(_speechStep)
          ? _pePages(_formFields(b)).length
          : _isDxStep(_speechStep)
              ? _dxPages.length
              : _formAllAtOnce
                  ? 1
                  : math.max(1, _formFields(b).length);

  /// หน้าย่อยของฟอร์มตรวจร่างกาย ตามช่องที่มี: 'ros' · 'pe' · 'draw' · 'note'
  /// ลำดับ (2026-10-19): PE → PE ละเอียด (free text) → ROS
  List<String> _pePages(List<String> fields) => [
        'pe',
        if (fields.contains(_peNoteLabel)) 'note',
        if (fields.any(_isRos)) 'ros',
        // วาดภาพแยกเป็นเมนูของตัวเองบนราง (ใต้ตรวจร่างกาย) ไม่อยู่ในหน้าย่อยนี้แล้ว
      ];

  int _pageCount(List<ErUiBlock> seq) => seq.fold(0, (a, b) => a + _pagesOf(b));

  /// หน้าปัจจุบัน (นับรวมทุกการ์ด)
  int _pageAt(List<ErUiBlock> seq) {
    if (seq.isEmpty) return 0;
    final at = _uiIdx.clamp(0, seq.length - 1);
    var p = 0;
    for (var i = 0; i < at; i++) {
      p += _pagesOf(seq[i]);
    }
    return p +
        (seq[at].type == ErUiType.form
            ? _formAt.clamp(0, _pagesOf(seq[at]) - 1)
            : 0);
  }

  /// ไปหน้าที่ p: หาการ์ดที่หน้านั้นอยู่ แล้วตั้งช่องของฟอร์มถ้าเป็นฟอร์ม
  void _pageGo(List<ErUiBlock> seq, int p) {
    _ftCommit?.call(); // เปลี่ยนหน้า = บันทึกแผ่นพิมพ์ที่ค้าง
    _peSysEdit = false; // เปลี่ยนหน้า = ออกจากหน้าย่อยเลือกผลแต่ละระบบ
    _dispPickOpen = false; // ออกจากหน้าย่อยเลือกสภาพผู้ป่วย
    final cur = _pageAt(seq);
    var rest = p;
    for (var i = 0; i < seq.length; i++) {
      final n = _pagesOf(seq[i]);
      if (rest < n) {
        setState(() {
          _formFwd = p > cur;
          _uiIdx = i;
          _formAt = seq[i].type == ErUiType.form ? rest : 0;
          _peNoteEdit = false;
          _soPickOpen = false;
          _soTplSheet = false;
          _soCartOpen = false;
          _soEdit = null;
        });
        return;
      }
      rest -= n;
    }
  }

  /// ช่องนี้มีค่าที่กรอกจริง (ไม่นับกฎช่องไม่บังคับ)
  bool _hasVal(int st, String l) =>
      (_filled[st][l] ?? '').trim().isNotEmpty && _fieldDone(st, l);

  /// หน้าในขั้นนี้: (ชื่อหน้า, ครบแล้ว) เรียงตามลำดับหน้าใน stepper
  List<(String, bool)> _pageMeta(List<ErUiBlock> seq) {
    final step = _speechStep;
    final all = _stepLabels(step).every((l) => _fieldDone(step, l));
    return [
      for (final b in seq)
        if (b.type == ErUiType.form && _isPeStep(step)) ...[
          // ตรวจร่างกาย: ช่องว่างนับว่า "ผ่าน" ได้ (ไม่บังคับ) แต่ stepper ต้องบอกว่ากรอกจริงหรือยัง
          for (final pg in _pePages(_formFields(b)))
            switch (pg) {
              // ชื่อใน stepper ตรงกับหน้าแนะนำของขั้น (step_intro)
              'ros' => (
                  'ทบทวนระบบ (ROS)',
                  _formFields(b).where(_isRos).every((f) => _hasVal(step, f))
                ),
              'note' => (
                  'บันทึกการตรวจแบบละเอียด',
                  _hasVal(step, _peNoteLabel)
                ),
              'draw' => ('วาดภาพ', _peShotList.isNotEmpty),
              _ => (
                  'ผลตรวจร่างกาย (PE)',
                  _formFields(b)
                      .where((f) => f != _peNoteLabel && !_isRos(f))
                      .every((f) => _hasVal(step, f))
                ),
            },
        ] else if (b.type == ErUiType.form && _isDxStep(step)) ...[
          // ชื่อหน้าไม่ซ้ำชื่อขั้น ("วินิจฉัย" อยู่หัวแผงแล้ว)
          // ชื่อสั้น (ใต้จุด stepper ไม่ตัดหลายบรรทัด)
          (
            'คำวินิจฉัย',
            _multiItems(_filled[step][_dxTextLabel]).isNotEmpty &&
                _fieldDone(step, _icd10Label)
          ),
          (
            'เพิ่มเติม',
            (_filled[step][_noteLabel] ?? '').trim().isNotEmpty ||
                (_filled[step][_icd9DxLabel] ?? '').trim().isNotEmpty
          ),
        ] else if (b.type == ErUiType.form && _formAllAtOnce)
          ('แบบฟอร์ม', _formFields(b).every((f) => _fieldDone(step, f)))
        else if (b.type == ErUiType.form)
          for (final f in _formFields(b))
            // ชื่อสั้นใต้จุด stepper (ไม่ตัดหลายบรรทัด)
            (
              f == _dispLabel
                  ? 'สภาพผู้ป่วย'
                  : f.contains('ออกจากห้อง') && f.contains('เวลา')
                      ? 'วันเวลาออก'
                      : f,
              _fieldDone(step, f)
            )
        else if (b.data['intro'] == true)
          ('เริ่มต้น', true)
        else if (b.data['hpi_pick'] == true || b.data['pe_pick'] == true)
          ('Template', true)
        // เคสที่ยังไม่เคยสั่ง Order Set: ครบเมื่อเลือกชุดในรอบนี้แล้วเท่านั้น
        else if (b.data['order_pick'] == true)
          ('Standing Order', _soStarted && _orderPicked.isNotEmpty)
        else if (b.data['so_doc'] == true)
          (
            switch (b.data['folder']) {
              0 => 'Progress Note',
              1 => 'One Day',
              2 => 'Continuation',
              _ => 'คำสั่งแพทย์',
            },
            // Continuation ไม่บังคับ: ครบเมื่อมีรายการในแฟ้มนี้ (ว่าง = เทา ไม่ใช่ ✓)
            _soStarted &&
                (b.data['folder'] == 2
                    ? _soDeckItems().any((x) => x.section == 'Continuation')
                    : _orderPicked.isNotEmpty)
          )
        else if (b.data['esi_ai'] == true)
          ('ESI แนะนำ', true)
        // ✓ เมื่อมีนัดที่จะถึง หรือเลือกว่าไม่ต้องนัดติดตามแล้ว
        else if (b.data['appt_intro'] == true)
          ('แนะนำนัดหมาย', true)
        else if (b.data['appt'] == true)
          ('นัดติดตาม', _apptDecided(_caseP().hn))
        else if (b.data['appt_advice'] == true)
          ('คำแนะนำ', true)
        // ชื่อ "สรุป" = กระดาษปลาย stepper (หน้าสรุปของเมนูย่อยนัดหมาย)
        else if (b.data['appt_review'] == true)
          ('สรุป', _apptDecided(_caseP().hn))
        else if (b.type == ErUiType.nextStep)
          ('สรุป', all)
        else
          (b.str('title', 'ข้อมูล'), true),
    ];
  }

  /// stepper ด้านบน: แต่ละหน้ามีแถบ · ชื่อ · สถานะครบ (✓) แตะเพื่อไปหน้านั้น
  /// หน้ามากเกินความกว้าง เลื่อนแนวนอนได้ และเลื่อนให้หน้าปัจจุบันอยู่ในจอเอง
  /// Expanded เฉพาะเมื่อ [on] (ไม่งั้นสูงตามเนื้อหา)
  static const String _hxVsLabel = 'สัญญาณชีพ';

  /// หน้า V/S ของซักประวัติ: เคสใหม่ล้างค่ารอบก่อน (วัดซ้ำ) แล้วสรุปลงฟอร์มให้หน้าสรุปเห็น
  Widget _hxVsPage() {
    final hn = _caseP().hn;
    if (_wfVsFor != hn) {
      _wfVsFor = hn;
      for (final k in const ['sbp', 'dbp', 'hr', 'rr', 'bt', 'spo2', 'dtx']) {
        _triCtl(k).text = '';
      }
      _triVsAt = null;
    }
    final st = _speechStep;
    final sum = _triVsSum();
    if ((_filled[st][_hxVsLabel] ?? '') != sum) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => sum.isEmpty
            ? _filled[st].remove(_hxVsLabel)
            : _filled[st][_hxVsLabel] = sum);
      });
    }
    _qCardNarrow = true;
    final card = _triAssessCards().first;
    _qCardNarrow = false;
    return ListView(padding: EdgeInsets.zero, children: [card]);
  }

  Widget _flexIf(bool on, Widget child) => on ? Expanded(child: child) : child;

  /// ขั้นนี้มี stepper ไหม (มากกว่า 1 หน้าไม่นับหน้าสรุป) · ใช้ทั้งตัว stepper และระยะบนของเนื้อหา
  bool _wfHasStepper(List<ErUiBlock> seq) =>
      _wfStepperMeta(seq).where((m) => m.$2.$1 != 'สรุป').length > 1;

  /// หน้ารายการนัดของขั้นจำหน่าย (พยาบาล) · null = ขั้นนี้ไม่มี
  int? _apptPageOf(List<ErUiBlock> seq) => _blockPageOf(seq, 'appt');

  /// เมนูย่อย "นัดหมาย" บนราง = หน้าแนะนำนัดหมาย ถึงหน้ารายการนัด (แตะเมนูย่อย = หน้าแนะนำ)
  int? _apptIntroPageOf(List<ErUiBlock> seq) =>
      _blockPageOf(seq, 'appt_intro') ?? _apptPageOf(seq);

  /// หน้าแรกของการ์ดที่มี data[key] == true
  int? _blockPageOf(List<ErUiBlock> seq, String key) {
    var p = 0;
    for (final b in seq) {
      if (b.data[key] == true) return p;
      p += _pagesOf(b);
    }
    return null;
  }

  /// หน้าสุดท้ายของเมนูย่อยนัดหมาย (หน้าคำแนะนำ · ไม่มี = หน้านัดติดตาม)
  int? _apptEndPageOf(List<ErUiBlock> seq) =>
      _blockPageOf(seq, 'appt_review') ??
      _blockPageOf(seq, 'appt_advice') ??
      _apptPageOf(seq);

  /// หน้าที่ปุ่มย้อนกลับพาไป: หน้าก่อนหน้า
  /// ขั้นจำหน่าย: หน้าสรุปของขั้นย้อนไปหน้าสุดท้ายของฟอร์ม (วันเวลาออก) ข้ามเมนูย่อยนัดหมายที่คั่นอยู่
  /// ให้ตรงกับขาไป (ผู้ใช้ 2026-12-22 "กด back มาจากหน้าสรุปแล้วกลายเป็นหน้าพวกนี้")
  int _prevPage(List<ErUiBlock> seq, int page) {
    final a = _apptIntroPageOf(seq);
    return a != null && a > 0 && !_inApptSub(seq, page) && page > a
        ? a - 1
        : page - 1;
  }

  /// อยู่ในเมนูย่อยนัดหมาย (หน้าแนะนำ · นัดติดตาม · คำแนะนำ)
  bool _inApptSub(List<ErUiBlock> seq, int page) {
    final a = _apptIntroPageOf(seq), b = _apptEndPageOf(seq);
    return a != null && b != null && page >= a && page <= b;
  }

  /// หน้าที่แสดงบน stepper: (หน้าที่, (ชื่อ, ครบ)) ไม่นับหน้าแนะนำ
  /// ขั้นจำหน่าย: นัดหมายเป็นเมนูย่อยแยกบนราง (แบบเมนูย่อยอุบัติเหตุ) จึงไม่อยู่ใน stepper ของออกจาก ER
  /// และหน้านัดหมาย (หน้าเดียว) ไม่มี stepper
  List<(int, (String, bool))> _wfStepperMeta(List<ErUiBlock> seq) {
    final all = [
      for (final (k, m) in _pageMeta(seq).indexed)
        if (k > 0) (k, m)
    ];
    if (_apptPageOf(seq) == null) return all;
    final cur = _pageAt(seq);
    if (_inApptSub(seq, cur)) {
      // เมนูย่อยนัดหมาย: stepper ของตัวเอง (นัดติดตาม | คำแนะนำ) · หน้าแนะนำไม่มี stepper
      final a = _apptIntroPageOf(seq)!;
      if (cur == a) return const [];
      return [
        for (final e in all)
          if (e.$1 > a && _inApptSub(seq, e.$1)) e
      ];
    }
    return [
      for (final e in all)
        if (!_inApptSub(seq, e.$1)) e
    ];
  }

  Widget _pageStepper(List<ErUiBlock> seq, int page) {
    // ตัดหน้าคำแนะนำออก · ช่องที่ k ของ stepper = หน้าที่ shown[k].$1
    final shown = _wfStepperMeta(seq);
    final meta = [for (final e in shown) e.$2];
    final at = shown.indexWhere((e) => e.$1 == page);
    // มีหน้าเดียว (ไม่นับหน้าสรุป) = ไม่ต้องมี stepper
    if (!_wfHasStepper(seq)) return const SizedBox.shrink();
    // ทุกขั้น (2026-10-20): stepper วงเลขอย่างเดียวแบบซักประวัติ ไม่มีชื่อหน้า
    // หน้าเยอะเกิน (> 8) ค่อยใช้แถบเลื่อนแบบเดิม
    if (meta.length <= 8) {
      return _hxStepper(meta, at, onTap: (i) => _pageGo(seq, shown[i].$1));
    }
    return LayoutBuilder(builder: (context, box) {
      final avail = box.maxWidth - 32.0;
      final w = math.max(76.0, avail / meta.length);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_stepperScroll.hasClients) return;
        final target = (at * w - (avail - w) / 2)
            .clamp(0.0, _stepperScroll.position.maxScrollExtent);
        if ((_stepperScroll.offset - target).abs() > 1.0) {
          _stepperScroll.animateTo(target,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic);
        }
      });
      return SizedBox(
        height: 32.0,
        child: ListView.builder(
          controller: _stepperScroll,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          itemCount: meta.length,
          itemBuilder: (context, i) {
            final (title, done) = meta[i];
            final cur = i == at;
            final bar =
                cur ? _blue : (done ? _green.withValues(alpha: 0.7) : _line);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _pageGo(seq, shown[i].$1),
              child: SizedBox(
                width: w,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4.0, top: 6.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 3.0,
                        decoration: BoxDecoration(
                          color: bar,
                          borderRadius: BorderRadius.circular(100.0),
                        ),
                      ),
                      const SizedBox(height: 5.0),
                      Row(children: [
                        if (done) ...[
                          Icon(Icons.check_circle_rounded,
                              size: 11.0, color: _green),
                          const SizedBox(width: 3.0),
                        ],
                        Expanded(
                          child: Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _t(11.0,
                                  color: cur ? _blue : _ink3,
                                  weight:
                                      cur ? FontWeight.w600 : FontWeight.w500)),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  /// ปุ่มไอคอนกลมเล็กใน footer (ย้อนกลับ · ไปหน้าสรุป): ปุ่มรองแบบ "+ เพิ่มหมายเหตุ"
  /// พื้นฟ้าอ่อน surface ไม่มีขอบ ไอคอน navy (ปุ่มหลักยังเป็น navy ทึบ ปุ่มเดียวต่อแถบ)
  Widget _wfIconBtn(IconData icon, String tip, VoidCallback? onTap) => Tooltip(
        message: tip,
        child: Material(
          color:
              onTap == null ? const Color(0xFFF1F3F6) : const Color(0xFFE2EAF8),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onTap();
                  },
            child: SizedBox.square(
              dimension: 52.0,
              child: Icon(icon, size: 22.0, color: onTap == null ? _g5 : _blue),
            ),
          ),
        ),
      );

  /// ปุ่มถัดไปกดไม่ได้: หัตถการยังไม่มีรายการ · หน้า Order Set ยังไม่เลือกชุด
  /// (ใช้บอกปุ่มข้างใน footer ว่าปุ่มหลักเป็นพื้นขาว)
  bool _wfNextBlocked(List<ErUiBlock> seq) =>
      (_steps[_speechStep].$2 == 'หัตถการ' && _procItems().isEmpty) ||
      _wfNoHpi(seq) ||
      (_uiIdx < seq.length &&
          seq[_uiIdx].data['order_pick'] == true &&
          !_soSetPicked.contains(_caseP().hn));

  /// ประวัติ HPI: ยังไม่ได้เพิ่ม = ปุ่มไปต่อ/ตรวจทานกดไม่ได้ (แบบหัตถการที่ยังไม่มีรายการ)
  bool _wfNoHpi(List<ErUiBlock> seq) =>
      _isHpiStep(_speechStep) &&
      _uiIdx < seq.length &&
      seq[_uiIdx].type == ErUiType.form &&
      (_filled[_speechStep]['HPI'] ?? '').trim().isEmpty;

  /// ปุ่มขวาล่าง: เริ่มกรอก → ถัดไป → หน้าสรุป: ครบ = "บันทึก" (เช็กเขียวแล้วไปขั้นถัดไป)
  /// ยังขาด = "ไปช่องที่ขาด" · ขั้นสุดท้ายครบ = "จบเคส" (เปิดสรุปเคส)
  Widget _nextBtn(List<ErUiBlock> seq, int page, int total) {
    // โครงเดียวกันทุกหน้า (ปุ่มหลัก + ช่องปุ่มไปหน้าสรุป) = ปุ่มข้างหดกลับเข้าปุ่มหลักได้นุ่ม
    // ตอนย้อนไปหน้าแรก/ไปหน้าสรุป (ไม่หายวับเพราะโครงต้นไม้เปลี่ยน)
    final hasReview = seq.isNotEmpty &&
        seq.last.type == ErUiType.nextStep &&
        seq.last.data['review'] == true;
    final blocked = _wfNextBlocked(seq);
    final subReview = _inApptSub(seq, page) ? _apptEndPageOf(seq) : null;
    return Row(children: [
      Expanded(child: _nextMain(seq, page, total)),
      _wfFootSide(
          // หน้าแนะนำของเมนูย่อย (นัดหมาย) = หน้าแรกของเมนูย่อย ไม่มีปุ่มไปหน้าสรุป
          // มือถือ: ไม่มีปุ่มไปหน้าสรุป (ผู้ใช้ 2026-12-14 "สำหรับ mobile เอาปุ่มขวาสุดออก")
          // มือถือ ขั้นสั่งการรักษา: ช่องนี้เป็นปุ่มตะกร้าคำสั่ง (ผู้ใช้ 2026-12-15 "ปุ่มข้าง ๆ ปุ่มถัดไป")
          show: _soCartBtnOn ||
              !_ptPhone &&
                  hasReview &&
                  page >= 1 &&
                  page < total - 1 &&
                  !(_uiIdx < seq.length &&
                      seq[_uiIdx].data['appt_intro'] == true) &&
                  // เมนูย่อยนัดหมาย: อยู่หน้าสรุปของเมนูย่อยแล้ว = ไม่มีปุ่ม
                  !(subReview != null && page == subReview),
          left: false,
          mainOn: !blocked,
          // เมนูย่อยนัดหมาย = ไปหน้าสรุปของเมนูย่อย · อื่น ๆ = สรุปของทั้งขั้น
          child: _soCartBtnOn
              ? _soCartFootBtn()
              : _wfIconBtn(Icons.fact_check_outlined, 'ไปหน้าสรุป',
                  blocked ? null : () => _pageGo(seq, subReview ?? total - 1))),
    ]);
  }

  Widget _nextMain(List<ErUiBlock> seq, int page, int total) {
    if (page == 0 && total > 1) {
      return _navBtn('เริ่มกรอก', Icons.chevron_right_rounded, () async {
        // มือถือ รับคำสั่งแพทย์: ไม่มีหน้าเลือกแฟ้ม = ไปหน้าคำสั่งแพทย์ (รายการ + ปุ่มรับคำสั่งรายการละปุ่ม)
        // (ผู้ใช้ 2026-12-16 "หน้าพวกนี้ไม่ต้องมีแล้ว" · "แค่ใน mobile")
        if (_ptPhone && _steps[_speechStep].$2 == 'รับคำสั่งแพทย์') {
          _closeSpeech();
          _ptDetGo(3);
          return;
        }
        // พยาบาลสั่งการรักษาแทน: เลือกแพทย์ไว้แล้วตอนเข้าเมนูของแพทย์ = เริ่มเลย (แบบแพทย์)
        // ยังไม่เลือก (เข้าทางอื่น) = ระบุแพทย์ผู้สั่งและเวลาที่สั่งก่อนเริ่ม
        if (_steps[_speechStep].$2 == 'สั่งการรักษา' &&
            !await _drMenuEnsureDoctor()) return;
        if (mounted) _pageGo(seq, 1);
      }, trailing: true);
    }
    // หน้าคำแนะนำ: ตรวจทาน = หน้าสรุปของเมนูย่อยนัดหมาย (ไม่ข้ามไปสรุปของทั้งขั้น)
    if (_uiIdx < seq.length && seq[_uiIdx].data['appt_advice'] == true) {
      return _navBtn(
          'ตรวจทาน', Icons.chevron_right_rounded, () => _pageGo(seq, page + 1),
          trailing: true);
    }
    // หน้าสรุปนัดหมาย: ลงนัดอยู่ = บันทึก (ยังขาด = ไปช่องที่ขาด) · บันทึกแล้ว/ไม่มีการนัด = เสร็จ (ไปสรุปทั้งขั้น)
    if (_uiIdx < seq.length && seq[_uiIdx].data['appt_review'] == true) {
      if (_apptInline || _apptEditing) {
        final n =
            (_apptInline ? _apptInlineDraft() : _apptDraft!).missing.length;
        final btn = _navBtn(
            n == 0 ? 'บันทึกนัด' : 'ไปช่องที่ขาด ($n)',
            n == 0 ? Icons.check_rounded : Icons.chevron_right_rounded,
            _apptSave,
            trailing: n != 0);
        // ปุ่มบันทึก = จุดเริ่มพื้นเขียวของหน้าบันทึกสำเร็จ (_wfSaveBurst)
        return n == 0 ? KeyedSubtree(key: _wfSaveBtnKey, child: btn) : btn;
      }
      // ไม่ได้ลงนัดอยู่: ตัดสินใจแล้ว (มีนัด/ไม่มีการนัด) = บันทึก + หน้าสำเร็จ · ยังไม่ตัดสินใจ = ไปหน้านัดติดตาม
      if (!_apptDecided(_caseP().hn)) {
        return _navBtn('ไปช่องที่ขาด (1)', Icons.chevron_right_rounded, () {
          if (_apptPageOf(seq) case final pg?) _pageGo(seq, pg);
        }, trailing: true);
      }
      return KeyedSubtree(
          key: _wfSaveBtnKey,
          child: _navBtn('บันทึก', Icons.check_rounded, _apptConfirm));
    }
    // หน้าแนะนำของเมนูย่อยนัดหมาย: เริ่มกรอก (แบบหน้าแนะนำของขั้น)
    if (_uiIdx < seq.length && seq[_uiIdx].data['appt_intro'] == true) {
      return _navBtn('เริ่มกรอก', Icons.chevron_right_rounded,
          () => _pageGo(seq, page + 1),
          trailing: true);
    }
    if (page < total - 1) {
      final hasReview = seq.isNotEmpty &&
          seq.last.type == ErUiType.nextStep &&
          seq.last.data['review'] == true;
      // หน้าสุดท้ายของเมนูย่อย "ออกจาก ER" (ถัดไปเป็นหน้าแนะนำนัดหมาย) = ตรวจทาน
      // ไม่ข้ามไปเมนูย่อยถัดไป (กฎเดียวกับเมนูย่อยอุบัติเหตุ) · นัดหมายเข้าจากเมนูย่อยบนราง
      final subEnd = hasReview &&
          _apptPageOf(seq) != null &&
          _apptIntroPageOf(seq) == page + 1;
      // หน้าถัดไปเป็นหน้าสรุป: บอกให้ชัดว่าไปตรวจทาน (แบบซักประวัติพยาบาล)
      final toReview = subEnd || page == total - 2 && hasReview;
      // หัตถการ: ยังไม่มีรายการ = ปุ่มไปต่อกดไม่ได้ (ตรงกับ _wfNextBlocked)
      final noProc =
          (_steps[_speechStep].$2 == 'หัตถการ' && _procItems().isEmpty) ||
              _wfNoHpi(seq);
      // หน้า Order Set: ยังไม่เลือกชุด = ปุ่มไปต่อกดไม่ได้
      final noSet = _uiIdx < seq.length &&
          seq[_uiIdx].data['order_pick'] == true &&
          !_soSetPicked.contains(_caseP().hn);
      final next = _navBtn(
          toReview ? 'ตรวจทาน' : 'ถัดไป',
          Icons.chevron_right_rounded,
          noProc || noSet
              ? null
              : () => _pageGo(seq, subEnd ? total - 1 : page + 1),
          trailing: true);
      // ปุ่มกลมไปหน้าสรุปอยู่ใน _nextBtn (งอกออก/หดกลับเข้าปุ่มหลัก)
      return next;
    }
    final step = _speechStep;
    // สั่งการรักษา: ขาด = รายการในแบบร่างที่ยังไม่ยืนยันรายละเอียด
    final soMissing =
        _steps[step].$2 == 'สั่งการรักษา' ? _soReviewMissing() : null;
    final missing = soMissing ??
        [
          for (final l in _stepLabels(step))
            if (!_fieldDone(step, l)) l
        ];
    if (soMissing != null && soMissing.isNotEmpty) {
      return _navBtn('ระบุรายการที่ขาด (${soMissing.length})',
          Icons.chevron_right_rounded, () => _soEditOpen(soMissing.first),
          trailing: true);
    }
    // สั่งข้ามขั้นนี้แล้ว: ยังไม่ครบก็ไปต่อได้ (ช่องที่ขาดยังเห็นในหน้าตรวจสอบ)
    if (missing.isNotEmpty && _skipAsked == step) {
      return _navBtn('ข้ามไปขั้นต่อไป', Icons.chevron_right_rounded, () {
        _formFwd = true;
        _confirmStep();
      }, trailing: true);
    }
    if (missing.isNotEmpty) {
      return _navBtn(
          'ไปช่องที่ขาด (${missing.length})', Icons.chevron_right_rounded, () {
        final fi = seq.indexWhere((x) => x.type == ErUiType.form);
        if (fi < 0) return;
        final pgs = _pePages(_formFields(seq[fi]));
        final k = _isPeStep(step)
            // ตรวจร่างกาย: ไปหน้าย่อยที่ช่องที่ขาดอยู่ (ROS / ผลตรวจ / ละเอียด)
            ? pgs.indexOf(_isRos(missing.first)
                ? 'ros'
                : missing.first == _peNoteLabel
                    ? 'note'
                    : 'pe')
            : _isDxStep(step)
                ? _dxPageOf(missing.first)
                : _formFields(seq[fi]).indexOf(missing.first);
        final to = k < 0 ? 0 : k;
        setState(() {
          _formFwd = false;
          _uiIdx = fi;
          _formAt = to;
        });
        _wfNudgeAt(step, to, missing.toSet());
      }, trailing: true);
    }
    return KeyedSubtree(
      key: _wfSaveBtnKey,
      child: _navBtn('บันทึก', Icons.check_rounded, () => _wfSaveStepNow(step)),
    );
  }

  /// บันทึกขั้นจากหน้าสรุป (ปุ่ม "บันทึก" ของ footer หน้า และปุ่มใน footer แผ่นคำสั่งที่เลือกบนมือถือ)
  void _wfSaveStepNow(int step) {
    // พยาบาลสั่งการรักษาแทน: ต้องเลือกแพทย์ผู้สั่งก่อน (เหมือนวินิจฉัยที่คีย์แทน)
    if (_steps[step].$2 == 'สั่งการรักษา' &&
        ErSession.instance.isNurse &&
        _soOrderBy[_caseP().hn] == null) {
      setState(() => _soOrderMiss = true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('เลือกแพทย์ผู้สั่งก่อนบันทึก',
              style: _t(13.0, color: Colors.white))));
      return;
    }
    // ขั้นสุดท้ายบันทึกแบบเดียวกับขั้นอื่น (ยังไม่เปิดหน้าสรุปเคส 2026-10-19)
    _wfSaveBurst(_steps[step].$2,
        // ลงว่าขั้นนี้เสร็จตอนเขียวเต็มแผง (รางขึ้นเช็กก่อนวงหดเข้าไป)
        atFull: () => setState(() {
              _speechDone.add(step);
              // สั่งการรักษา: แบบร่างกลายเป็นคำสั่งครั้งใหม่ (แผงซ้ายเห็นใบคำสั่งทันที)
              if (_steps[step].$2 == 'สั่งการรักษา') _soCommit();
            }),
        onClose: () {
          _skipAsked = -1;
          _uiIdx = 0;
          _formAt = 0;
          _closeSpeech();
          // บันทึก HPI แล้ว: แผงซ้ายเลื่อนไป HPI ในการ์ดอาการสำคัญ + ไฮไลต์
          if (_isHpiStep(step)) _showHpiHistory();
        });
  }

  /// แอนิเมชันบันทึกสำเร็จของทุกขั้นใน workflow (ใช้ร่วมกันทุกปุ่มบันทึก)
  /// เขียวแผ่จากปุ่มบันทึก (_wfSaveBtnKey) → เช็ก ค้างให้อ่าน → [atFull] ตอนเขียวเต็มแผง
  /// → หดเข้าไอคอนขั้นบนราง + [onClose] (ปกติ = หุบแผง) · กันกดซ้ำระหว่างเล่น
  void _wfSaveBurst(String name,
      {VoidCallback? atFull,
      required VoidCallback onClose,
      VoidCallback? onView,
      GlobalKey? from}) {
    if (_wfSaving) return;
    _wfSaving = true;
    HapticFeedback.mediumImpact();
    void completeSave() {
      unawaited(Posthog().capture(
        eventName: 'clinical_workflow_step_completed',
        properties: {'workflow_step': name},
      ).catchError((_) {}));
      atFull?.call();
    }

    // มือถือ: หน้าบันทึกสำเร็จเต็มจอ (ผู้ใช้ 2026-12-10 "เอาเต็มหน้า") · แท็บเล็ต = เต็มแผงกรอก
    final panel = _ptPhone
        ? Offset.zero & MediaQuery.sizeOf(context)
        : _wfRectOf(_wfPanelKey);
    // from = ปุ่มที่ถือ key ของตัวเอง (กัน _wfSaveBtnKey ซ้ำเมื่อสองหน้าอยู่พร้อมกัน)
    final btn = _wfRectOf(from ?? _wfSaveBtnKey);
    if (panel == null || btn == null) {
      _wfSaving = false;
      completeSave();
      onClose();
      return;
    }
    late final OverlayEntry e;
    e = OverlayEntry(
        builder: (_) => _SaveBurst(
            panel: panel,
            tab: _wfRectOf(_wfSelCellKey),
            from: btn.center,
            to: _wfRectOf(_wfSelIconKey)?.center,
            base: _t(16.0),
            step: name,
            onClose: () {
              _wfSaving = false;
              if (mounted) onClose();
            },
            onEnd: () => e.remove(),
            // ดูที่บันทึก: หน้าแผงซ้ายที่แสดงข้อมูลขั้นนี้ (ไม่ระบุ = ตามชื่อขั้น)
            onView: () {
              if (!mounted) return;
              if (onView != null) return onView();
              final tab = switch (name) {
                'ตรวจร่างกาย' => 2,
                'สั่งการรักษา' || 'รับคำสั่งแพทย์' => 3,
                'สัญญาณชีพ' || 'คัดกรอง' || 'ความรุนแรง AIS' => 1,
                'ซักประวัติ' || 'ประวัติ HPI' => 0,
                // ขั้นวินิจฉัย = แท็บการวินิจฉัยในแผงซ้าย (ไม่ใช่ EMR)
                'วินิจฉัย' || 'การวินิจฉัย' => _reDiagTab,
                _ => 9,
              };
              // มือถือ: ซักประวัติ/HPI = เปิดหน้าอาการสำคัญและ HPI ที่แท็บนั้น (ผู้ใช้ 2026-12-10)
              if (tab == 0 && _ptPhone) {
                _ptHxTab.value = name == 'ประวัติ HPI' ? 1 : 0;
                if (_speechOpen) _closeSpeech();
                setState(() => _detailTab = _ptHxPage);
              } else if (tab == 0) {
                _showHpiHistory();
              } else {
                setState(() => _detailTab = tab);
              }
            }));
    Overlay.of(context).insert(e);
    Future.delayed(const Duration(milliseconds: 1300), () {
      if (mounted) completeSave();
    });
  }

  /// ปุ่มเปลี่ยนหน้าขนาดใหญ่ (สูง 44) กดง่ายบนแท็บเล็ต
  Widget _navBtn(String label, IconData icon, VoidCallback? onTap,
      {bool primary = true, bool trailing = false}) {
    final on = onTap != null;
    final fg = primary && on ? Colors.white : (on ? _blue : _g5);
    final ic = Icon(icon, size: 20.0, color: fg);
    // footer ทุกปุ่มมีแต่ข้อความ ไม่มีไอคอน (กฎ footer แผงขวา 2026-10-19)
    const arrow = true;
    return _Press(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          // Google style: filled pill (หลัก) / outlined pill (รอง) ไม่มีเงาวาว
          height: 48.0,
          decoration: BoxDecoration(
            color: primary && on ? _blue : _panel,
            borderRadius: BorderRadius.circular(100.0),
            border: Border.all(
                color: primary && on
                    ? _blue
                    : (on ? const Color(0xFFC4C7C5) : _line)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            // ระยะไอคอน-ข้อความ 6 ไม่ให้ไอคอนชิดตัวอักษร
            if (!trailing && !arrow) ...[ic, const SizedBox(width: 6.0)],
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(14.0, color: fg, weight: FontWeight.w600)),
            ),
            if (trailing && !arrow) ...[const SizedBox(width: 6.0), ic],
          ]),
        ),
      ),
    );
  }

  Widget _dockArrow(IconData icon, VoidCallback? onTap) => _Press(
          child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 22.0,
          height: 22.0,
          child: Icon(icon, size: 16.0, color: onTap == null ? _g5 : _blue),
        ),
      ));

  /// เนื้อการ์ดในแผ่นล่าง: หัวข้อ + เนื้อหาเลื่อนได้ (แผ่นเป็นพื้นให้ ไม่มีกรอบซ้อน)
  Widget _uiCard(ErUiBlock b,
      {required IconData icon,
      required String title,
      Color? accent,
      Widget? trailing,
      required Widget child}) {
    final a = accent ?? _blue;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 22.0,
            height: 22.0,
            decoration: BoxDecoration(
              color: a.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(7.0),
            ),
            child: Icon(icon, size: 13.0, color: a),
          ),
          const SizedBox(width: 7.0),
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(12.5, color: _inkTitle, weight: FontWeight.w700)),
          ),
          if (trailing != null) trailing,
        ]),
        const SizedBox(height: 6.0),
        Flexible(child: SingleChildScrollView(child: child)),
      ],
    );
  }
}

/// หนึ่งขั้นของ sheet เลือกรายการ: current อ่านสด (ค่าอาจเปลี่ยนจากขั้นก่อน เช่น ICD9 ตามหัตถการ)
class _ListStep {
  const _ListStep(this.label, this.opts,
      {this.codes,
      String? short,
      this.people = false,
      this.many = false,
      this.custom = false,
      this.confirm = false,
      this.tags,
      this.tagOf,
      this.setTag,
      this.featured = const [],
      required this.current,
      required this.apply,
      this.page})
      : short = short ?? label;

  /// ตัวเลือกแนะนำ (เช่น คลินิกตามโรคประจำตัว): ยังไม่ค้นหา = หัวข้อ "แนะนำ" + ตัวเลือกเหล่านี้
  /// ที่เหลือซ่อนหลังปุ่ม "ดู…อื่น ⌄" · ค้นหา = ตารางเดียวทุกตัว ตัวแนะนำมีป้าย "แนะนำ"
  final List<String> featured;

  /// หน้าเฉพาะของขั้นนี้แทนรายการตัวเลือก (เช่น แผ่นวันเวลา) · done = ไปขั้นถัดไป / ปิด
  final Widget Function(VoidCallback done)? page;
  final String label;

  /// รายชื่อบุคลากร: แถว avatar + ชื่อ (แบบเมนูเลือกแพทย์ผู้สั่ง)
  final bool people;

  /// เลือกได้หลายรายการ: แตะ = สลับเลือก · ค่าเก็บบรรทัดละรายการ
  final bool many;

  /// พิมพ์ค่าที่ไม่มีในรายการได้: ค้นหาไม่ตรง = แถวแรก "เพิ่ม …" (เช่น ประวัติแพ้ยา)
  final bool custom;

  /// ปุ่มถัดไปหยุดที่ขั้นนี้เสมอ แม้มีค่าแล้ว (ค่าเติมให้อัตโนมัติ ให้ผู้ใช้ยืนยัน เช่น ICD-9-CM)
  final bool confirm;

  /// บทบาทย่อยของรายการที่เลือก (เช่น ผู้ทำ / ผู้ช่วย): tagOf = บทบาทปัจจุบัน (null = ไม่ได้เลือก)
  final List<String>? tags;
  final String? Function(String)? tagOf;
  final void Function(String, String?)? setTag;

  /// ชื่อสั้นบนปุ่ม "ถัดไป …"
  final String short;
  final List<String> opts;
  final Map<String, String>? codes;
  final String? Function() current;
  final void Function(String) apply;
}

/// หมวดตัวกรองของรายการตัวเลือก: ตัวเลือกที่มีช่วงรหัส ICD-10 สาเหตุภายนอก "(X20-X29)"
/// (ประเภทอุบัติเหตุ) จัดเป็นหมวดตามรหัส · หมวดที่ไม่มีตัวเลือกไม่แสดง
/// ไม่มีรหัสในตัวเลือกเกินครึ่ง = ไม่มีหมวด (ไม่แสดงชิป)
List<(String, bool Function(String))> _choiceCats(List<String> opts) {
  final re = RegExp(r'\(([VWXY])(\d{2})');
  int? key(String o) {
    final m = re.firstMatch(o);
    if (m == null) return null;
    return 'VWXY'.indexOf(m[1]!) * 100 + int.parse(m[2]!);
  }

  if (opts.where((o) => key(o) != null).length * 2 < opts.length) {
    // ไม่มีรหัส: ใช้ตารางชื่อ → หมวด (เช่น ยานพาหนะ) · ชื่อที่รู้จักไม่ถึงครึ่ง = ไม่มีหมวด
    if (opts.where(_choiceNameCat.containsKey).length * 2 < opts.length) {
      return const [];
    }
    final names = <String>[];
    for (final o in opts) {
      final c = _choiceNameCat[o] ?? 'อื่น ๆ';
      if (!names.contains(c)) names.add(c);
    }
    // อื่น ๆ ไว้ท้ายเสมอ
    if (names.remove('อื่น ๆ')) names.add('อื่น ๆ');
    return [
      for (final c in names)
        (c, (String o) => (_choiceNameCat[o] ?? 'อื่น ๆ') == c),
    ];
  }
  // (ชื่อชิป, ช่วงรหัสเริ่ม..สิ้นสุด) V=0 W=100 X=200 Y=300
  const groups = [
    ('การขนส่ง', 0, 99),
    ('ตกและกระแทก', 100, 164),
    ('จมน้ำและหายใจ', 165, 184),
    ('ความร้อนและพิษ', 185, 259),
    ('ทำร้ายตนเอง', 260, 284),
    ('ถูกทำร้าย', 285, 309),
    ('อื่น ๆ', 310, 399),
  ];
  return [
    for (final (name, a, b) in groups)
      if (opts.any((o) => (key(o) ?? -1) >= a && (key(o) ?? -1) <= b))
        (name, (String o) => (key(o) ?? -1) >= a && (key(o) ?? -1) <= b),
  ];
}

/// คำที่คนพิมพ์จริง → ช่วงรหัส ICD-10 สาเหตุภายนอก (ค้นหาตามความหมาย ไม่ต้องตรงชื่อเป๊ะ)
/// เช่น "รถชน" "มอไซค์ล้ม" = การขนส่ง · "หมากัด" = สัตว์ · "น้ำร้อนลวก" = ความร้อน
/// ช่วงเป็นค่าเดียวกับ _choiceCats (V=0 W=100 X=200 Y=300)
const _choiceWords = <(List<String>, int, int)>[
  (
    [
      'รถ',
      'ชน',
      'มอไซ',
      'มอเตอร์ไซ',
      'จักรยาน',
      'ถนน',
      'คว่ำ',
      'เฉี่ยว',
      'ขับ',
      'ซ้อน',
      'โดยสาร',
      'คนเดินเท้า',
      'จราจร'
    ],
    0,
    99
  ),
  (
    [
      'ตก',
      'ล้ม',
      'หกล้ม',
      'ลื่น',
      'บันได',
      'ที่สูง',
      'ต้นไม้',
      'เตียง',
      'พลัด'
    ],
    100,
    119
  ),
  (
    [
      'ทับ',
      'หล่น',
      'กระแทก',
      'มีด',
      'บาด',
      'เครื่องจักร',
      'ของมีคม',
      'ตะปู',
      'ระเบิด',
      'ปืน'
    ],
    120,
    149
  ),
  (
    ['กัด', 'หมา', 'สุนัข', 'แมว', 'วัว', 'ควาย', 'ชก', 'ต่อย', 'เตะ'],
    150,
    164
  ),
  // "น้ำ" เดี่ยว ๆ กว้างไป (น้ำร้อนลวก) · ใช้คำที่บอกการจมน้ำเท่านั้น
  (['จม', 'ตกน้ำ', 'สระ', 'ทะเล', 'คลอง', 'แม่น้ำ', 'ว่ายน้ำ'], 165, 174),
  (['สำลัก', 'หายใจ', 'ติดคอ', 'แขวน', 'รัดคอ', 'อุดกั้น'], 175, 184),
  (['ไฟฟ้า', 'ไฟดูด', 'ไฟช็อต', 'รังสี'], 185, 199),
  (['ไฟ', 'ไหม้', 'ควัน', 'เพลิง'], 200, 209),
  (['ร้อน', 'ลวก', 'น้ำมันกระเด็น', 'ไอน้ำ'], 210, 219),
  (
    ['งู', 'ผึ้ง', 'ต่อ', 'แตน', 'แมงป่อง', 'ตะขาบ', 'แมลง', 'พืช', 'เห็ด'],
    220,
    229
  ),
  (['ฟ้าผ่า', 'น้ำท่วม', 'แผ่นดินไหว', 'พายุ', 'ลมแดด', 'หนาว'], 230, 239),
  (
    [
      'ยา',
      'สารพิษ',
      'สารเคมี',
      'แอลกอฮอล์',
      'เหล้า',
      'ยาฆ่าแมลง',
      'กินผิด',
      'แก๊ส'
    ],
    240,
    249
  ),
  (['ยก', 'ออกแรง', 'เคล็ด'], 250, 257),
  (
    ['ทำร้ายตัวเอง', 'ทำร้ายตนเอง', 'ฆ่าตัวตาย', 'กรีดข้อมือ', 'ตั้งใจกิน'],
    260,
    284
  ),
  (
    ['ทำร้าย', 'ทะเลาะ', 'ตี', 'แทง', 'ยิง', 'ถูกตี', 'วิวาท', 'ข่มขืน'],
    285,
    309
  ),
];

/// ตัวเลือก [o] ตรงกับความหมายของคำค้น [q] ไหม: ในคำค้นมีคำที่รู้จัก (หรือกำลังพิมพ์คำนั้นอยู่)
/// และช่วงรหัสของตัวเลือกอยู่ในช่วงของคำนั้น
bool _choiceContext(String o, String q) {
  final qq = q.replaceAll(' ', '');
  if (qq.length < 2) return false;
  // ตัวเลือกที่ไม่มีรหัส: คำเรียกที่คนใช้จริงของตัวเลือกนั้น (มอไซค์ = รถจักรยานยนต์)
  for (final w in _choiceNameWords[o] ?? const <String>[]) {
    if (qq.contains(w) || w.startsWith(qq)) return true;
  }
  final m = RegExp(r'\(([VWXY])(\d{2})').firstMatch(o);
  if (m == null) return false;
  final k = 'VWXY'.indexOf(m[1]!) * 100 + int.parse(m[2]!);
  for (final (words, a, b) in _choiceWords) {
    if (k < a || k > b) continue;
    for (final w in words) {
      if (qq.contains(w) || (qq.length >= 2 && w.startsWith(qq))) return true;
    }
  }
  return false;
}

/// หมวดของตัวเลือกที่ไม่มีรหัส (ยานพาหนะ ตาราง accident_vehicle_type)
const _choiceNameCat = <String, String>{
  'รถจักรยาน': 'สองล้อ',
  'รถจักรยานยนต์': 'สองล้อ',
  'รถเก๋ง': 'รถยนต์',
  'รถปิคอัพ': 'รถยนต์',
  'รถตู้': 'รถยนต์',
  'รถสามล้อ': 'รถยนต์',
  'รถโดยสารสองแถว': 'รถใหญ่',
  'รถยนต์โดยสาร(รถบัส รถเมล์)': 'รถใหญ่',
  'รถบรรทุก รถพ่วง': 'รถใหญ่',
  'รถที่ใช้ในการเกษตร': 'รถใหญ่',
  'เรือโดยสาร': 'ทางน้ำและอากาศ',
  'เรืออื่นๆ': 'ทางน้ำและอากาศ',
  'อากาศยาน': 'ทางน้ำและอากาศ',
  'ตกรถ': 'อื่น ๆ',
  'อื่นๆ': 'อื่น ๆ',
  'ไม่ทราบ': 'อื่น ๆ',
};

/// คำเรียกที่คนพิมพ์จริงของตัวเลือกที่ไม่มีรหัส (ค้นหาตามความหมาย)
const _choiceNameWords = <String, List<String>>{
  'รถจักรยานยนต์': [
    'มอไซ',
    'มอเตอร์ไซ',
    'จยย',
    'บิ๊กไบค์',
    'สกู๊ตเตอร์',
    'ซ้อนท้าย'
  ],
  'รถจักรยาน': ['จักรยาน', 'ปั่น', 'ไบค์'],
  'รถปิคอัพ': ['กระบะ', 'ปิกอัพ', 'ปิ๊กอัพ', 'กะบะ'],
  'รถเก๋ง': ['เก๋ง', 'รถยนต์', 'รถส่วนตัว', 'แท็กซี่'],
  'รถตู้': ['ตู้', 'แวน'],
  'รถสามล้อ': ['ตุ๊กตุ๊ก', 'สามล้อ', 'ซาเล้ง', 'สกายแล็บ'],
  'รถโดยสารสองแถว': ['สองแถว', 'รถแดง'],
  'รถยนต์โดยสาร(รถบัส รถเมล์)': ['บัส', 'รถเมล์', 'ทัวร์', 'รถทัวร์', 'โดยสาร'],
  'รถบรรทุก รถพ่วง': [
    'สิบล้อ',
    'หกล้อ',
    'บรรทุก',
    'พ่วง',
    'เทรลเลอร์',
    'รถใหญ่'
  ],
  'รถที่ใช้ในการเกษตร': ['อีแต๋น', 'รถไถ', 'แทรกเตอร์', 'ควายเหล็ก', 'เกษตร'],
  'เรือโดยสาร': ['เรือ', 'เรือเมล์', 'เรือข้ามฟาก'],
  'เรืออื่นๆ': ['เรือ', 'เรือประมง', 'เจ็ทสกี'],
  'อากาศยาน': ['เครื่องบิน', 'เฮลิคอปเตอร์', 'ร่มร่อน'],
  'ตกรถ': ['ตกจากรถ', 'หล่นจากรถ', 'กระเด็น'],
};

/// ไปช่องที่ขาด: (ขั้น, หน้า flipbook, ช่องที่ขาด, รอบ) ที่ต้องกวาดแสงแดง · null = ไม่มี
final ValueNotifier<(int, int, Set<String>, int)?> _wfNudge =
    ValueNotifier(null);
var _wfNudgeSeq = 0;

/// รอหน้าพลิกเข้าที่ แล้วกวาดแสงแดงที่หน้า [at] ของขั้น [step] ครั้งเดียว
void _wfNudgeAt(int step, int at, Set<String> missing) {
  final n = ++_wfNudgeSeq;
  Future.delayed(const Duration(milliseconds: 380), () {
    if (n != _wfNudgeSeq) return;
    _wfNudge.value = (step, at, missing, n);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (n == _wfNudgeSeq) _wfNudge.value = null;
    });
  });
}

extension _WfNudgePart on _ErFlowHomeWidgetState {
  /// แสงแดงกวาดซ้าย→ขวาทับ [child] (เท่าการ์ดพอดี) เมื่อเพิ่งกด "ไปช่องที่ขาด" มาหน้านี้
  /// [fields] = ช่องของการ์ดนี้ (ว่าง = ทุกการ์ดในหน้าที่ถูกพามา) · ชุดเดียวกับตอนลบคำสั่งแพทย์
  Widget _wfNudgeOn(Widget child, Set<String> fields,
          {double radius = 16.0, int? page}) =>
      ValueListenableBuilder<(int, int, Set<String>, int)?>(
        valueListenable: _wfNudge,
        child: child,
        builder: (context, nd, child) {
          final on = nd != null &&
              nd.$1 == _speechStep &&
              nd.$2 == (page ?? _formAt) &&
              (fields.isEmpty || fields.any(nd.$3.contains));
          if (!on) return child!;
          return Stack(children: [
            child!,
            Positioned.fill(
              child: IgnorePointer(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: _SoSuccessSweep(
                      key: ValueKey('wfnudge${nd.$4}'),
                      color: _red.withValues(alpha: 0.4),
                      fromLeft: true,
                      fresh: true),
                ),
              ),
            ),
          ]);
        },
      );
}
