// หน้าตั้งค่าของจอข้างเตียง: ทุกอย่างอยู่หน้านี้หน้าเดียว เข้าได้ทางเดียวคือกดค้างที่จอ
// (ผู้ใช้ 2026-12-24 "ทำหน้าตั้งค่าใหม่ รวบทุกอย่างไว้ในนั้นนะ ช่องทางเดียวคือให้กดค้างถึงเข้าหน้านั้น
// และระหว่างกดค้างต้องมีบอกด้วยว่าจะเปิดอะไร")
part of 'bedside_display.dart';

/// กดค้าง [_time] ที่ใดก็ได้ = เรียก [onOpen] · ระหว่างกดมีป้ายใกล้นิ้วบอกว่าจะเปิดอะไรและเหลือกี่วินาที
/// ป้ายขึ้นหลังกดค้าง 0.4 วิ (แตะหรือลากการ์ดตามปกติไม่เห็น) · ขยับเกิน 48 = ยกเลิก
class _HoldToSettings extends StatefulWidget {
  const _HoldToSettings({required this.onOpen, required this.child});

  /// null = ปิดไว้ (ภาพตัวอย่าง)
  final VoidCallback? onOpen;
  final Widget child;

  @override
  State<_HoldToSettings> createState() => _HoldToSettingsState();
}

class _HoldToSettingsState extends State<_HoldToSettings>
    with SingleTickerProviderStateMixin {
  static const _time = Duration(seconds: 3);
  static const double _lead = 0.4 / 3.0;
  static const Size _pill = Size(248.0, 64.0);
  late final AnimationController _c;
  int? _ptr;
  Offset? _start, _at;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: _time)
      ..addStatusListener((st) {
        if (st != AnimationStatus.completed || _ptr == null) return;
        _reset();
        HapticFeedback.mediumImpact();
        widget.onOpen?.call();
      });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _reset() {
    _ptr = null;
    _c.reset();
    if (_at != null) setState(() => _at = null);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onOpen == null) return widget.child;
    return Semantics(
      onLongPress: widget.onOpen,
      onLongPressHint: 'เปิดหน้าตั้งค่า',
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) {
          if (_ptr != null) return;
          _ptr = e.pointer;
          _start = e.localPosition;
          setState(() => _at = e.localPosition);
          _c.forward(from: 0.0);
        },
        onPointerMove: (e) {
          if (e.pointer != _ptr) return;
          if ((e.localPosition - _start!).distance > 48.0) _reset();
        },
        onPointerUp: (e) {
          if (e.pointer == _ptr) _reset();
        },
        onPointerCancel: (e) {
          if (e.pointer == _ptr) _reset();
        },
        child: LayoutBuilder(
          builder: (context, box) {
            // จอใหญ่ (เว็บในกรอบ 1650×720) = ป้ายขยายตามสัดส่วนจอ
            final k = math.max(1.0, box.maxWidth / 900.0);
            final pw = _pill.width * k, ph = _pill.height * k;
            return Stack(fit: StackFit.expand, children: [
              widget.child,
              if (_at != null)
                Positioned(
                  // เหนือนิ้ว ไม่ให้นิ้วบัง · กดชิดขอบบน = ลงใต้นิ้ว · ไม่ล้นขอบจอ
                  left: (_at!.dx - pw / 2.0)
                      .clamp(12.0, math.max(12.0, box.maxWidth - pw - 12.0)),
                  top: _at!.dy > ph + 60.0 * k
                      ? _at!.dy - ph - 44.0 * k
                      : _at!.dy + 44.0 * k,
                  width: pw,
                  height: ph,
                  child: IgnorePointer(
                    child: FittedBox(
                      child: SizedBox.fromSize(
                        size: _pill,
                        child: AnimatedBuilder(
                            animation: _c,
                            builder: (context, _) => _hint(_c.value)),
                      ),
                    ),
                  ),
                ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _hint(double v) {
    if (v < _lead) return const SizedBox.shrink();
    final show = ((v - _lead) / 0.06).clamp(0.0, 1.0);
    final left = ((1.0 - v) * _time.inSeconds).ceil();
    return Opacity(
      opacity: show,
      child: Transform.scale(
        scale: 0.9 + 0.1 * Curves.easeOutBack.transform(show),
        child: Container(
          padding: const EdgeInsets.only(left: 10.0, right: 18.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: _kEdge, width: 2.0),
            boxShadow: const [
              BoxShadow(color: Color(0xFFD5D8DC), offset: Offset(0.0, 4.0)),
            ],
          ),
          child: Row(children: [
            // วงแหวนเต็มเมื่อครบเวลา = หน้าตั้งค่าเปิด
            SizedBox(
              width: 42.0,
              height: 42.0,
              child: Stack(alignment: Alignment.center, children: [
                Positioned.fill(
                  child: CircularProgressIndicator(
                    value: (v - _lead) / (1.0 - _lead),
                    strokeWidth: 4.0,
                    strokeCap: StrokeCap.round,
                    color: _kDuoBlue,
                    backgroundColor: _kEdge,
                  ),
                ),
                const Icon(Icons.settings_rounded,
                    size: 22.0, color: _kDuoBlue),
              ]),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('เปิดหน้าตั้งค่า',
                        style: _bs(17.0, FontWeight.w500, color: _kInk)),
                    Text('กดค้างไว้อีก $left วินาที',
                        style: _bs(13.0, FontWeight.w500, color: _kGrey)
                            .copyWith(fontFeatures: const [
                          FontFeature.tabularFigures()
                        ])),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// หน้าตั้งค่า: ซ้าย = จอจริงย่อ เปลี่ยนตามทุกค่าที่ตั้ง + เตียงของเครื่องนี้ · ขวา = รายการตั้งค่า
/// ปรับแล้วเห็นในจอย่อก่อน จอจริงเปลี่ยนเมื่อกดบันทึก · มีคืนค่าเริ่มต้น
/// (ผู้ใช้ 2026-12-24 "หน้าตั้งค่าต้องมีปุ่มบันทึกและ restore to default ด้วยนะ")
class BedsideSettings extends StatefulWidget {
  const BedsideSettings({
    super.key,
    this.patient = kBedsideSample,
    this.esi = 3,
    this.fastTracks = const [],
    this.vacant = false,
    this.onRebind,
    this.onEsi,
    this.onFastTracks,
    this.onVacant,
  });

  final BedsidePatient patient;
  final int esi;
  final List<String> fastTracks;

  /// ตอนนี้จอแสดงหน้าเตียงว่างอยู่
  final bool vacant;

  final VoidCallback? onRebind;

  /// ลองดูบนจอจริง ([kBedsideDevMenu]) · null = ไม่มีหัวข้อนั้น
  final ValueChanged<int>? onEsi;
  final ValueChanged<List<String>>? onFastTracks;
  final ValueChanged<bool>? onVacant;

  @override
  State<BedsideSettings> createState() => _BedsideSettingsState();
}

class _BedsideSettingsState extends State<BedsideSettings> {
  late int _esi = widget.esi.clamp(1, 5);
  late List<String> _ft = widget.fastTracks;
  late bool _vacant = widget.vacant;
  final _BedsidePrefs _saved = _BedsidePrefs.now();
  bool _editColor = false;
  late final Listenable _all = Listenable.merge(
      [bedsideLayout, bedsideMaskName, bedsideEsiLabel, bedsideEsiColors]);

  bool get _dirty =>
      !_BedsidePrefs.now().same(_saved) ||
      _esi != widget.esi.clamp(1, 5) ||
      !listEquals(_ft, widget.fastTracks) ||
      _vacant != widget.vacant;

  /// บันทึก = เขียนลงเครื่อง ใช้กับจอจริง แล้วกลับไปที่จอให้เห็นผล
  void _save() {
    HapticFeedback.lightImpact();
    _BedsidePrefs.now().save();
    if (_esi != widget.esi) widget.onEsi?.call(_esi);
    if (!listEquals(_ft, widget.fastTracks)) widget.onFastTracks?.call(_ft);
    Navigator.of(context).pop();
    if (_vacant != widget.vacant) widget.onVacant?.call(_vacant);
  }

  /// ออกจากหน้า · มีค่าที่ยังไม่บันทึก = ถามก่อน (ไม่บันทึก / บันทึก · แตะนอกกล่อง = อยู่ต่อ)
  Future<void> _leave([VoidCallback? then]) async {
    if (_dirty) {
      final save = await _ask(
        title: 'ยังไม่ได้บันทึก',
        body: 'ถ้าออกตอนนี้ จอจะกลับไปใช้ค่าเดิม',
        no: 'ไม่บันทึก',
        yes: 'บันทึก',
      );
      if (save == null || !mounted) return;
      if (save) {
        _save();
        then?.call();
        return;
      }
      _saved.use();
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    then?.call();
  }

  Future<void> _restore() async {
    final ok = await _ask(
      title: 'คืนค่าเริ่มต้น?',
      body: 'รูปแบบหน้าจอ ชื่อผู้ป่วย และสี ESI จะกลับเป็นค่าเริ่มต้น'
          ' จอจริงเปลี่ยนเมื่อกดบันทึก',
      no: 'ยกเลิก',
      yes: 'คืนค่า',
      danger: true,
    );
    if (ok == true) _BedsidePrefs.defaults.use();
  }

  Future<bool?> _ask({
    required String title,
    required String body,
    required String no,
    required String yes,
    bool danger = false,
  }) =>
      showDialog<bool>(
        context: context,
        builder: (context) => Dialog(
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
                  Text(title, style: _bs(20.0, FontWeight.w500, color: _kInk)),
                  const SizedBox(height: 8.0),
                  Text(body, style: _bs(15.0, FontWeight.w500, color: _kGrey)),
                  const SizedBox(height: 18.0),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    _dlgBtn(no, Colors.white, _kEdge, _kInk,
                        () => Navigator.pop(context, false)),
                    const SizedBox(width: 10.0),
                    _dlgBtn(
                        yes,
                        danger ? _kFtRed : _kDuoBlue,
                        danger ? const Color(0xFF932019) : _kDuoBlueDeep,
                        Colors.white,
                        () => Navigator.pop(context, true)),
                  ]),
                ],
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _leave();
        },
        child: Scaffold(
          backgroundColor: const Color(0xFFF7F7F7),
          body: LayoutBuilder(builder: (context, box) {
            // จอใหญ่ (เว็บในกรอบ 1650×720) = ขยายทั้งหน้าให้เท่าที่เห็นบนเครื่องจริง
            final k = math.max(1.0, box.maxWidth / 900.0);
            final page = AnimatedBuilder(
                animation: _all, builder: (context, _) => _page(context));
            if (k <= 1.05) return page;
            return SizedBox.expand(
              child: FittedBox(
                child: SizedBox(
                    width: box.maxWidth / k,
                    height: box.maxHeight / k,
                    child: page),
              ),
            );
          }),
        ),
      );

  /// สองฝั่งสูงเต็มจอ เลื่อนพ้นขอบจอจริงทั้งบนและล่าง ไม่โดนแถบหัวตัดกลางจอ
  /// (ผู้ใช้ 2026-12-24 "scroll principal") · หัวหน้าอยู่ฝั่งซ้ายฝั่งเดียว ระยะขอบอยู่ใน padding ของรายการ
  Widget _page(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    final top = safe.top + 12.0, bottom = safe.bottom + 16.0;
    return LayoutBuilder(builder: (context, box) {
      // ฝั่งซ้ายกว้างเท่าจอย่อที่สูงพอดีกับที่ว่าง (หัว การ์ดเตียง ปุ่ม รวม 196) ขอบขวาจึงตรงกันทุกชิ้น
      final free =
          box.maxHeight - safe.top - math.max(bottom - 4.0, 12.0) - 196.0;
      final leftW = safe.left +
          24.0 +
          (free * _kW / _kH)
              .clamp(280.0, (box.maxWidth - safe.horizontal) * 0.5);
      return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: leftW,
          child: Padding(
            padding: EdgeInsets.fromLTRB(safe.left + 16.0, safe.top + 4.0, 8.0,
                math.max(bottom - 4.0, 12.0)),
            child: Column(children: [
              Row(children: [
                Transform.translate(
                  offset: const Offset(-12.0, 0.0),
                  child: IconButton(
                    tooltip: 'กลับ',
                    onPressed: _leave,
                    icon: const Icon(Icons.arrow_back_rounded, color: _kInk),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(-12.0, 0.0),
                  child: Text('ตั้งค่า',
                      style: _bs(20.0, FontWeight.w500, color: _kInk)),
                ),
              ]),
              const SizedBox(height: 4.0),
              // จอเตี้ย = จอย่อหดเอง ปุ่มไม่หลุดจอ
              Expanded(
                child: Align(alignment: Alignment.topLeft, child: _preview()),
              ),
              const SizedBox(height: 10.0),
              _bedBox(context),
              const SizedBox(height: 10.0),
              _footer(),
            ]),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(8.0, top, safe.right + 16.0, bottom),
            child: Column(children: [
              _group('รูปแบบหน้าจอ', [
                _pair([
                  for (final l in BedsideLayout.values)
                    _choice(
                      on: bedsideLayout.value == l,
                      label: _kLayoutNames[l]!,
                      onTap: () => bedsideLayout.value = l,
                      art: _LayoutThumb(l, _esiTone(_esi).color),
                    ),
                ]),
              ]),
              _group('ชื่อผู้ป่วย', [
                _pair([
                  for (final m in const [false, true])
                    _choice(
                      on: bedsideMaskName.value == m,
                      label: _bedsideName(widget.patient, m),
                      onTap: () => bedsideMaskName.value = m,
                    ),
                ]),
              ]),
              _group('ระดับ ESI', [
                _switch('แสดงชื่อระดับต่อท้าย', bedsideEsiLabel.value,
                    (v) => bedsideEsiLabel.value = v),
                const SizedBox(height: 10.0),
                _levels(),
                _colorRow(),
              ]),
              if (kBedsideDevMenu &&
                  (widget.onFastTracks != null || widget.onVacant != null))
                _group('ลองดูบนจอ', [
                  if (widget.onFastTracks != null) _fastTracks(),
                  if (widget.onVacant != null)
                    _switch('แสดงเป็นเตียงว่าง', _vacant,
                        (v) => setState(() => _vacant = v)),
                ]),
            ]),
          ),
        ),
      ]);
    });
  }

  /// จอจริงย่อ แตะไม่ได้
  Widget _preview() => AspectRatio(
        aspectRatio: _kW / _kH,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16.0),
          child: IgnorePointer(
            child: BedsideDisplay(
              key: ValueKey('preview-$_esi-${bedsideLayout.value.name}'),
              patient: widget.patient,
              esi: _esi,
              fastTracks: _ft,
              preview: true,
            ),
          ),
        ),
      );

  /// คืนค่าเริ่มต้น | บันทึก (กว้างเท่ากัน) · ไม่มีอะไรเปลี่ยน = ปุ่มเทา
  Widget _footer() {
    final def = _BedsidePrefs.now().same(_BedsidePrefs.defaults);
    Widget btn(String t, VoidCallback? tap, {bool main = false}) {
      final on = tap != null;
      final fill = main && on ? _kDuoBlue : Colors.white;
      final deep = main && on ? _kDuoBlueDeep : _kEdge;
      return Expanded(
        child: Semantics(
          button: true,
          enabled: on,
          child: _Press(
            depth: 4.0,
            onTap: tap,
            builder: (v) => Container(
              height: 46.0,
              margin: const EdgeInsets.only(bottom: 4.0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: main && !on ? _kEdge : fill,
                borderRadius: BorderRadius.circular(14.0),
                border: main ? null : Border.all(color: _kEdge, width: 2.0),
                boxShadow: [
                  BoxShadow(
                      color: main && !on ? const Color(0xFFD0D0D0) : deep,
                      offset: Offset(0.0, 4.0 * (1.0 - v))),
                ],
              ),
              child: Text(t,
                  style: _bs(16.0, FontWeight.w500,
                      color: !on
                          ? const Color(0xFF8A9097)
                          : (main ? Colors.white : _kInk))),
            ),
          ),
        ),
      );
    }

    return Row(children: [
      btn('คืนค่าเริ่มต้น', def ? null : _restore),
      const SizedBox(width: 10.0),
      btn('บันทึก', _dirty ? _save : null, main: true),
    ]);
  }

  Widget _bedBox(BuildContext context) => _card(
        pad: const EdgeInsets.fromLTRB(14.0, 8.0, 12.0, 10.0),
        child: Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('เตียงของเครื่องนี้',
                    style: _bs(13.0, FontWeight.w500, color: _kGrey)),
                Text(widget.patient.bed,
                    style: _bs(24.0, FontWeight.w500, color: _kInk)),
              ],
            ),
          ),
          if (widget.onRebind != null)
            _Press(
              depth: 3.0,
              onTap: () => _leave(widget.onRebind),
              builder: (v) => Container(
                height: 42.0,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: _kEdge, width: 2.0),
                  boxShadow: [
                    BoxShadow(
                        color: _kEdge, offset: Offset(0.0, 3.0 * (1.0 - v))),
                  ],
                ),
                child: Text('เปลี่ยนเตียง',
                    style: _bs(15.0, FontWeight.w500, color: _kInk)),
              ),
            ),
        ]),
      );

  Widget _card(
          {required Widget child,
          EdgeInsets pad = const EdgeInsets.all(14.0)}) =>
      Container(
        width: double.infinity,
        padding: pad,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: _kEdge, width: 2.0),
        ),
        child: child,
      );

  Widget _group(String title, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _bs(16.0, FontWeight.w500, color: _kInk)),
              const SizedBox(height: 10.0),
              ...children,
            ],
          ),
        ),
      );

  Widget _pair(List<Widget> c) => Row(children: [
        for (final (i, w) in c.indexed) ...[
          if (i > 0) const SizedBox(width: 10.0),
          Expanded(child: w),
        ],
      ]);

  /// ตัวเลือก: เลือกอยู่ = ขอบฟ้าพื้นฟ้าอ่อน (ชุดเดียวกับตารางเลือกเตียง)
  Widget _choice(
          {required bool on,
          required String label,
          required VoidCallback onTap,
          Widget? art}) =>
      Semantics(
        button: true,
        selected: on,
        child: _Press(
          depth: 3.0,
          onTap: onTap,
          builder: (v) => Container(
            padding:
                EdgeInsets.fromLTRB(8.0, art == null ? 11.0 : 8.0, 8.0, 10.0),
            decoration: BoxDecoration(
              color: on ? _kSelFill : Colors.white,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(color: on ? _kSel : _kEdge, width: 2.0),
              boxShadow: [
                BoxShadow(
                    color: on ? _kSel : _kEdge,
                    offset: Offset(0.0, 3.0 * (1.0 - v))),
              ],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (art != null) ...[art, const SizedBox(height: 8.0)],
              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: _bs(15.0, FontWeight.w500, color: _kInk)),
                ),
              ),
            ]),
          ),
        ),
      );

  Widget _switch(String label, bool on, ValueChanged<bool> set) =>
      MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => set(!on),
          child: SizedBox(
            height: 40.0,
            child: Row(children: [
              Expanded(
                child: Text(label,
                    style: _bs(15.0, FontWeight.w500, color: _kInk)),
              ),
              Switch(
                value: on,
                onChanged: set,
                activeThumbColor: Colors.white,
                activeTrackColor: _kSel,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: const Color(0xFFBDC1C6),
                trackOutlineColor:
                    const WidgetStatePropertyAll(Colors.transparent),
              ),
            ]),
          ),
        ),
      );

  /// วงสี 5 ระดับ: แตะ = ดูระดับนั้นในภาพตัวอย่าง (ช่วงออกแบบ บันทึกแล้วจอจริงเป็นระดับนั้นด้วย)
  Widget _levels() => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var e = 1; e <= 5; e++)
            Semantics(
              button: true,
              selected: e == _esi,
              label: 'ESI $e ${_kEsiLabels[e]}',
              excludeSemantics: true,
              child: GestureDetector(
                key: ValueKey('level-$e'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() => _esi = e);
                },
                child: Container(
                  width: 46.0,
                  height: 46.0,
                  padding: const EdgeInsets.all(3.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: e == _esi ? _kSel : Colors.transparent,
                        width: 3.0),
                  ),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: _esiTone(e).color, shape: BoxShape.circle),
                    child: Text('$e',
                        style: _bs(17.0, FontWeight.w500, color: Colors.white)
                            .copyWith(
                                height: 1.0, shadows: _esiTone(e).onShadow())),
                  ),
                ),
              ),
            ),
        ],
      );

  /// แถวปรับสีของระดับที่เลือก แตะ = กางตัวปรับ
  Widget _colorRow() {
    final custom = bedsideEsiColors.value;
    Widget link(String t, VoidCallback tap) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Text(t, style: _bs(14.0, FontWeight.w500, color: _kDuoBlue)),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _editColor = !_editColor),
        child: SizedBox(
          height: 44.0,
          child: Row(children: [
            Expanded(
              child: Text('ปรับสี ESI $_esi ${_kEsiLabels[_esi]}',
                  style: _bs(15.0, FontWeight.w500, color: _kInk)),
            ),
            AnimatedRotation(
              turns: _editColor ? 0.5 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.expand_more_rounded, color: _kGrey),
            ),
          ]),
        ),
      ),
      if (_editColor) ...[
        _EsiColorEditor(esi: _esi),
        if (custom.containsKey(_esi))
          link('คืนค่าเดิม ESI $_esi', () => _setEsiColor(_esi, null)),
      ],
    ]);
  }

  Widget _fastTracks() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Fast track', style: _bs(13.0, FontWeight.w500, color: _kGrey)),
          const SizedBox(height: 6.0),
          Wrap(spacing: 8.0, runSpacing: 8.0, children: [
            for (final t in erFastTracks)
              GestureDetector(
                onTap: () {
                  final cur = [..._ft];
                  cur.contains(t.id) ? cur.remove(t.id) : cur.add(t.id);
                  setState(() => _ft = cur);
                },
                child: Container(
                  height: 40.0,
                  padding: const EdgeInsets.symmetric(horizontal: 14.0),
                  decoration: BoxDecoration(
                    color: _ft.contains(t.id) ? _kSelFill : Colors.white,
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(
                        color: _ft.contains(t.id) ? _kSel : _kEdge, width: 2.0),
                  ),
                  child: Center(
                    widthFactor: 1.0,
                    child: Text(t.name,
                        style: _bs(14.0, FontWeight.w500, color: _kInk)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8.0),
        ],
      );
}

/// ภาพย่อของรูปแบบหน้าจอ: พื้นสีระดับ เลขเตียงเป็นแท่งใหญ่ การ์ดเป็นกล่องขาว
class _LayoutThumb extends StatelessWidget {
  const _LayoutThumb(this.layout, this.color);

  final BedsideLayout layout;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget box(double x, double y, double w, double h, [double a = 1.0]) =>
        Positioned(
          left: x,
          top: y,
          width: w,
          height: h,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: a),
              borderRadius: BorderRadius.circular(3.0),
            ),
          ),
        );
    Widget bed(double x, double y) => Positioned(
          left: x,
          top: y,
          child: Text('0S01',
              style: _bs(24.0, FontWeight.w500, color: Colors.white)
                  .copyWith(height: 1.0)),
        );
    return AspectRatio(
      aspectRatio: 2.2,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8.0),
        child: ColoredBox(
          color: color,
          child: FittedBox(
            child: SizedBox(
              width: 132.0,
              height: 60.0,
              child: Stack(
                children: layout == BedsideLayout.cardsBelow
                    ? [
                        box(8.0, 8.0, 34.0, 5.0, 0.9),
                        box(8.0, 16.0, 24.0, 4.0, 0.6),
                        bed(66.0, 5.0),
                        for (var i = 0; i < 4; i++)
                          box(6.0 + i * 31.0, 32.0, 27.0, 22.0),
                      ]
                    : [
                        box(8.0, 8.0, 34.0, 5.0, 0.9),
                        box(8.0, 16.0, 24.0, 4.0, 0.6),
                        bed(7.0, 30.0),
                        for (var i = 0; i < 3; i++)
                          box(82.0, 6.0 + i * 17.0, 43.0, 14.0),
                      ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
