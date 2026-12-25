// ignore_for_file: invalid_use_of_protected_member
part of '../er_flow_home_widget.dart';

/// ขนาดตัวอักษรของทั้งโมดูล ER (ตั้งค่าได้ S / M / L / XL) คูณเข้าไปใน _t และ _num
const List<(String, double)> _txtSizes = [
  ('S', 0.9),
  ('M', 1.0),
  ('L', 1.12),
  ('XL', 1.25),
];
double _txtScale = 1.0;

/// แท็บที่แผ่นเลือกในแถบเมนูกำลังเลื่อนไปหา (null = ตามหน้าที่เปิดอยู่)
/// เข้า/ออกหน้าภาพรวมสร้างหน้าใหม่หนัก (เฟรมยาว) ถ้าเปลี่ยนหน้าพร้อมกัน แผ่นแท็บจะกระโดด
/// จึงเลื่อนแผ่นแท็บให้ถึงก่อน แล้วค่อยเปลี่ยนหน้า
int? _sideGoing;
const String _txtKey = 'er_text_size';

/// ฟอนต์ของทั้งโมดูล ER (ตั้งค่าได้) · ฝังในแอปทั้งหมด ไม่โหลดจากเน็ต
/// (ชื่อที่แสดง, family, fallback สำหรับภาษาไทย)
const List<(String, String, List<String>)> _fontOpts = [
  ('Google Sans', 'GoogleSans', ['NotoSansThai']),
  ('Sarabun', 'Sarabun', <String>[]),
  // แบบไม่มีหัว + แบบมีหัว (ผู้ใช้ 2026-12-15 "เพิ่ม font ibm plex sans thai แบบไม่ looped")
  ('IBM Plex Sans Thai', 'IBMPlexSansThai', <String>[]),
  ('IBM Plex Sans Thai Looped', 'IBMPlexSansThaiLooped', <String>[]),
  ('Noto Sans Thai', 'NotoSansThai', <String>[]),
];
String _fontFam = 'GoogleSans';
List<String> get _fontFb => _fontOpts
    .firstWhere((f) => f.$2 == _fontFam, orElse: () => _fontOpts.first)
    .$3;
const String _fontKey = 'er_font_family';

extension _SidebarSidebarPart on _ErFlowHomeWidgetState {
  /// ผู้ใช้ที่ login อยู่ ลอยมุมล่างซ้าย กว้างเท่ารางเมนู (108 − ขอบ 12 สองข้าง)
  /// ภาษาเดียวกับรางเมนู ไม่มีการ์ดครอบ: รูปวงกลมขอบบาง (แบบปุ่มค้นหา/ตั้งค่า)
  /// + ป้ายสลับผู้ใช้ที่มุม · ชื่อ + บทบาทใต้รูป (แบบชื่อเมนู) · แตะ = สลับผู้ใช้
  Widget _userChip() {
    final u = ErSession.instance.user;
    if (u == null) return const SizedBox.shrink();
    final parts = u.name.split(' ');
    final short = parts.length > 2 ? '${parts[0]} ${parts[1]}' : u.name;
    final shift = u.shift.split(' ');
    final time = shift.length > 1 ? _clock(shift.sublist(1).join(' ')) : '';
    return Tooltip(
      message: '${u.name}\n${u.roleLabel} ${shift.first} $time'.trim(),
      child: _Press(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            await ErSession.instance.signOut();
            if (!context.mounted) return;
            context.goNamed(ErLoginWidget.routeName);
          },
          child: SizedBox(
            width: 84.0,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(clipBehavior: Clip.none, children: [
                Container(
                  padding: const EdgeInsets.all(2.0),
                  decoration: BoxDecoration(
                    color: _panel,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFDADCE0)),
                  ),
                  child: CircleAvatar(
                      radius: 20.0, backgroundImage: AssetImage(u.face)),
                ),
                Positioned(
                  right: -4.0,
                  bottom: -2.0,
                  child: Container(
                    width: 20.0,
                    height: 20.0,
                    decoration: BoxDecoration(
                      color: _panel,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFDADCE0)),
                    ),
                    child: const Icon(Icons.swap_horiz_rounded,
                        size: 13.0, color: _ink2),
                  ),
                ),
              ]),
              const SizedBox(height: 6.0),
              Text(short,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: _t(10.5, color: _inkTitle, weight: FontWeight.w700)),
              Text(u.roleLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: _t(10.0, color: _ink3, weight: FontWeight.w500)),
            ]),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- sidebar

  /// แถบซ้ายสุด เป็นรางไอคอนล้วน
  ///
  /// แท็บที่เลือกใช้สีเดียวกับแผงและไม่มีมุมโค้งด้านขวา
  /// จึงดูเชื่อมเป็นชิ้นเดียวกับแผงที่อยู่ติดกัน เหมือนแท็บที่ยื่นออกมา
  /// พื้นรางเป็นสีพื้นหน้า ไม่ใช่สีแผง ความต่างตรงนี้คือสิ่งที่ทำให้อ่านออก
  Widget _sideBar() => Container(
        // กว้างเท่ารางแท็บหน้าผู้ป่วย (100 + ขอบซ้าย 8)
        width: 108.0,
        color: _bg,
        child: Column(
          children: [
            // เว้นขอบบนเฉพาะแท็บ: พ้นมุมโค้งซ้ายบนของแผง (24) + มุมเว้าเหนือแท็บ (16)
            const SizedBox(height: 40.0),
            // จอเตี้ย: ย่อช่องเมนูให้ 6 ช่อง + ปุ่มล่าง (ค้นหา แจ้งเตือน ตั้งค่า เวลา ผู้ใช้) พอดีราง
            _sideTabs(
                tabH: ((MediaQuery.sizeOf(context).height - 374.0) / 6.0)
                    .clamp(54.0, 72.0)),
            // ไม่มีส่วนปักหมุดผู้ป่วยแล้ว (ผู้ใช้ขอเอาออก)
            const Spacer(),
            const SizedBox(height: 8.0),
            // ค้นหาผู้ป่วย (ชื่อหรือ HN) เปิดได้จากทุกหน้า
            Tooltip(
              message: 'ค้นหาผู้ป่วย',
              child: _Press(
                // ไม่มีวงขาว: ไอคอนเทาสองโทนเหมือนแท็บที่ไม่ได้เลือก (ผู้ใช้ 2026-12-11 "ปุ่มมันดูไม่เข้าพวก")
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _openPatientSearch,
                    child: SizedBox(
                      width: 44.0,
                      height: 44.0,
                      // ไอคอนสองโทนกรมท่า ชุดเดียวกับแท็บราง (ผู้ใช้ 2026-12-11 "ปุ่มพวกนี้ด้วย")
                      child: const _McGIcon(Icons.search_rounded,
                          size: 42.0, backing: false, frame: false),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            // แจ้งเตือน (ย้ายจากหัวรายชื่อหน้าภาพรวม): เหนือปุ่มตั้งค่า
            Tooltip(
                message: 'แจ้งเตือน',
                child: _Press(
                    child: Transform.scale(
                        scale: 0.95, child: _alertBellButton(twoTone: true)))),
            const SizedBox(height: 8.0),
            Tooltip(
              message: 'ตั้งค่า',
              child: _Press(
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _openSettings,
                    child: const SizedBox(
                      width: 44.0,
                      height: 44.0,
                      child: _McGIcon(Icons.settings_rounded,
                          size: 42.0, backing: false, frame: false),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            Text(_clock('10:24'), style: _num(13.0, weight: FontWeight.w600)),
            // เว้นที่ให้ผู้ใช้ที่ลอยทับมุมล่างซ้าย (สูงราว 80 + ขอบล่าง 10)
            const SizedBox(height: 104.0),
          ],
        ),
      );

  /// มือถือ (หน้าค้นหาเต็มจอ): ช่องพิมพ์พื้นเทาอ่อนมุมมน + ไอคอนค้นหาข้างใน · อื่น ๆ = คืนตามเดิม
  /// ขนาด/ตำแหน่งตรงกับช่องที่บินมาใน transition (_ptSearchFly) จะได้ต่อกันไม่กระโดด
  Widget _searchPill(bool on, Widget child) => !on
      ? child
      : Container(
          height: 44.0,
          padding: const EdgeInsets.only(left: 14.0, right: 14.0),
          decoration: BoxDecoration(
            color: _panelSoft,
            borderRadius: BorderRadius.circular(100.0),
          ),
          child: Row(children: [
            const Icon(Icons.search_rounded, size: 20.0, color: _ink2),
            const SizedBox(width: 8.0),
            Expanded(child: child),
          ]),
        );

  /// มือถือ: ช่องค้นหาที่บินจากตาราง [from] ไปตำแหน่งในหน้าค้นหา [to] (ระหว่าง transition) · [t] 0 → 1
  Widget _ptSearchFly(Rect from, Rect to, double t, String text) {
    final r = Rect.lerp(from, to, t)!;
    final fs = 14.0 + 1.0 * t;
    return Positioned.fromRect(
      rect: r,
      // ชั้น transition ไม่มี Material ครอบ: ไม่ครอบ = ตัวหนังสือขีดเส้นใต้เหลือง (ผู้ใช้ 2026-12-03)
      child: IgnorePointer(
        child: Material(
          type: MaterialType.transparency,
          child: Container(
            padding: const EdgeInsets.only(left: 14.0, right: 14.0),
            decoration: BoxDecoration(
              color: _panelSoft,
              borderRadius: BorderRadius.circular(r.height / 2),
            ),
            child: Row(children: [
              const Icon(Icons.search_rounded, size: 20.0, color: _ink2),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(text.isEmpty ? 'ค้นหาผู้ป่วย' : text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(fs,
                        color: text.isEmpty ? _ink3 : _inkTitle,
                        weight: FontWeight.w500)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  /// หน้าต่างค้นหาผู้ป่วย (ref command palette): แถบค้นหาลอยแยก + การ์ดผลลัพธ์
  /// ค้นได้จาก ชื่อ · HN · QN · เตียง · อาการสำคัญ/หมายเหตุ · การวินิจฉัย
  /// ยังไม่พิมพ์ = เปิดล่าสุด แล้วตามช่วงงาน · พิมพ์แล้ว = เรียงตามความตรง (HN/เตียง/QN ตรงเป๊ะก่อน)
  /// ลูกศรขึ้นลงเลือกแถว · Enter / แตะแถว = เปิดผู้ป่วย · ไม่พบ = ลงทะเบียนผู้ป่วยใหม่
  /// [from] = กรอบต้นทางของท่าเปิด (ปุ่มค้นหาในแถบเมนู) · ไม่ส่ง = ช่องค้นหาบนตาราง
  void _openPatientSearch({Rect? from}) {
    final ctl = TextEditingController();
    // มือถือ: คีย์บอร์ดขึ้นหลังท่าเปิดจบ (ไม่ให้ตารางข้างหลังหดและช่องค้นหากระตุกระหว่างลอย)
    final focus = FocusNode();
    var q = '';
    // แถวที่เลือก (ลูกศรขึ้นลง) · -1 = ยังไม่เลือก ไม่มีแถวไฮไลต์ตั้งต้น
    var sel = -1;
    _Phase? ph;
    // motion: รอบผลลัพธ์ (เปลี่ยนเมื่อชุดผลเปลี่ยน) ให้แถวเล่นเข้าใหม่
    var sig = '';
    var gen = 0;
    // มือถือ: container transform จากช่องค้นหาบนตาราง (ผู้ใช้ 2026-12-03 "transition ไม่ continue")
    // แผ่นสีเทาอ่อนรูปช่องค้นหาขยายเต็มจอพร้อมเปลี่ยนเป็นขาว แล้วเนื้อหาหน้าค้นหาค่อยจางขึ้น · ปิด = หดกลับเข้าช่องเดิม
    Rect? src = _ptPhone ? from : null;
    if (_ptPhone && src == null) {
      final c = _ptSearchCtx;
      final box =
          c != null && c.mounted ? c.findRenderObject() as RenderBox? : null;
      if (box != null && box.hasSize && box.attached) {
        src = box.localToGlobal(Offset.zero) & box.size;
      }
    }
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'ปิดค้นหา',
      barrierColor: src != null ? Colors.transparent : const Color(0x590B1B3F),
      // ปรากฏนุ่ม: จาง + ขยายจาก 0.97 + ลอยขึ้น 8 px
      transitionDuration: Duration(milliseconds: src != null ? 380 : 220),
      transitionBuilder: (ctx, a, _, child) {
        if (src != null) {
          final from = src;
          // ช่องค้นหาลอย: ออกตัวเร็วแล้วชะลอตอนถึงที่หมาย ทั้งเปิดและปิด (ปิด = ใช้ curve กลับด้าน ไม่ใช่เล่นย้อน)
          // พื้นขาว: เปิด = ทับเสร็จครึ่งทาง · ปิด = ทับจนเกือบจบ (คีย์บอร์ดหุบ ตารางยืดกลับใต้พื้นขาว)
          final rev = a.status == AnimationStatus.reverse;
          final m = rev
              ? 1.0 - Curves.fastOutSlowIn.transform(1.0 - a.value)
              : Curves.fastOutSlowIn.transform(a.value);
          final bg = Curves.easeOut
              .transform((a.value / (rev ? 0.35 : 0.5)).clamp(0.0, 1.0));
          final size = MediaQuery.sizeOf(ctx);
          final pad = MediaQuery.paddingOf(ctx);
          // ช่องค้นหาในหน้า: ขอบซ้าย 4 + ปุ่มย้อนกลับ 48 + 2 · ขวา 12 + ปุ่มสแกนหน้า 44 + 8 · บน safe + 8 + (48 − 44) / 2
          final to = Rect.fromLTRB(
              54.0, pad.top + 10.0, size.width - 64.0, pad.top + 54.0);
          // เนื้อหาหน้า (ปุ่มย้อนกลับ ชิป รายชื่อ) จางขึ้น + เลื่อนขึ้น 12 ช่วงครึ่งหลัง
          // ช่องที่ลอยอยู่ชั้นบนสุดจนจบท่า แล้วสลับเป็นช่องจริงที่ตำแหน่งเดียวกันพอดี (ไม่ซ้อนจางสองชั้น)
          // ปิด: เนื้อหาหายเร็วช่วงแรก (ก่อนช่องลอยออกห่างจากที่เดิม)
          final fade = rev
              ? ((a.value - 0.75) / 0.25).clamp(0.0, 1.0)
              : Curves.easeOut
                  .transform(((a.value - 0.45) / 0.55).clamp(0.0, 1.0));
          return Stack(children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(color: _panel.withValues(alpha: bg)),
              ),
            ),
            // ซ่อนช่องค้นหาต้นทางบนตารางตลอดท่า (ช่องที่ลอยคือตัวมันเอง) · จบท่าปิด = ช่องที่ลอยลงทับพอดีแล้วสลับคืน
            // ไม่ซ่อน = ตอนเปิด/ปิดเห็นสองช่อง (ผู้ใช้ 2026-12-03) · พื้นรอบช่องบนตารางเป็นแผ่นขาว (_panel)
            if (a.value > 0.0 && a.value < 1.0)
              Positioned.fromRect(
                rect: from.inflate(2.0),
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius:
                          BorderRadius.circular(from.height / 2 + 2.0),
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: IgnorePointer(
                ignoring: a.value < 0.9,
                child: Opacity(
                  opacity: fade,
                  child: Transform.translate(
                      offset: Offset(0.0, 12.0 * (1.0 - fade)), child: child),
                ),
              ),
            ),
            if (a.value < 1.0) _ptSearchFly(from, to, m, q),
          ]);
        }
        final t = Curves.easeOutCubic.transform(a.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0.0, (1 - t) * 8.0),
            child: Transform.scale(scale: 0.97 + 0.03 * t, child: child),
          ),
        );
      },
      pageBuilder: (ctx, anim, __) => StatefulBuilder(builder: (ctx, set) {
        final raw = q.trim();
        final key = raw.replaceAll(' ', '').toLowerCase();
        // คะแนนความตรง (น้อย = ตรงกว่า) + เหตุผลที่ตรง (ข้อมูลที่ไม่ได้โชว์อยู่แล้ว)
        (int, String?)? match(_P p) {
          if (key.isEmpty) return (0, null);
          final qn = _qn(p);
          final nm = p.name.replaceAll(' ', '').toLowerCase();
          final num = key.replaceFirst(RegExp(r'^qn'), '');
          if (p.hn == key || (p.bed?.toLowerCase() == key)) return (0, null);
          if (num.isNotEmpty &&
              RegExp(r'^\d+$').hasMatch(num) &&
              int.tryParse(num) == int.tryParse(qn)) return (0, null);
          // ชื่อขึ้นต้น (ข้ามคำนำหน้า นาย/นาง/นางสาว/ด.ช./ด.ญ.)
          final bare =
              nm.replaceFirst(RegExp(r'^(นางสาว|นาง|นาย|ด\.ช\.|ด\.ญ\.)'), '');
          if (bare.startsWith(key)) return (1, null);
          if (nm.contains(key)) return (2, null);
          if (p.hn.contains(key)) return (2, null);
          final c = erCases[p.hn];
          final clin = <String>[
            if (p.note.isNotEmpty) p.note,
            if (c != null) ...[c.cc, for (final d in c.dx) d.text],
          ];
          for (final t in clin) {
            if (t.replaceAll(' ', '').toLowerCase().contains(key)) {
              // ตัดหน้าให้คำที่ตรงอยู่ต้น ๆ (ข้อความยาว คำที่ตรงอยู่ท้าย ๆ ไม่โดนตัดหาย) · ความยาวให้แถวตัด … เอง
              final j = t.toLowerCase().indexOf(raw.toLowerCase());
              return (3, j > 16 ? '…${t.substring(j - 12)}' : t);
            }
          }
          return null;
        }

        final scored = <(_P, int, String?)>[
          for (final p in _patients)
            if (match(p) case final m?) (p, m.$1, m.$2)
        ]..sort((a, b) {
            if (a.$2 != b.$2) return a.$2 - b.$2;
            final e = (a.$1.esi?.level ?? 9).compareTo(b.$1.esi?.level ?? 9);
            return e != 0 ? e : b.$1.waitMin.compareTo(a.$1.waitMin);
          });
        final why = {for (final x in scored) x.$1.hn: x.$3};
        final found = [for (final x in scored) x.$1];
        int nOf(_Phase x) =>
            found.where((p) => x.stages.contains(p.stage)).length;
        bool inPh(_P p) => ph == null || ph!.stages.contains(p.stage);
        // ยังไม่พิมพ์: เปิดล่าสุด (สูงสุด 4) + ตามช่วงงาน · พิมพ์แล้ว: ผลการค้นหารวมเดียว
        final recent = key.isEmpty
            ? [
                for (final hn in _searchRecent)
                  for (final p in _patients)
                    if (p.hn == hn && inPh(p)) p
              ].take(4).toList()
            : <_P>[];
        final shown = <(String, List<_P>)>[
          if (recent.isNotEmpty) ('เปิดล่าสุด', recent),
          if (key.isEmpty)
            for (final x in _Phase.values)
              if (ph == null || ph == x)
                (
                  x.label,
                  [
                    for (final p in found)
                      if (x.stages.contains(p.stage) && !recent.contains(p)) p
                  ]
                ),
          if (key.isNotEmpty)
            (
              'ผลการค้นหา',
              [
                for (final p in found)
                  if (inPh(p)) p
              ]
            ),
        ].where((g) => g.$2.isNotEmpty).toList();
        final flat = [for (final g in shown) ...g.$2];
        final nsig = [for (final p in flat) p.hn].join(',');
        if (nsig != sig) {
          sig = nsig;
          gen++;
        }
        if (sel >= flat.length) sel = -1;
        final cur = sel < 0 ? null : flat[sel];
        void open(_P p) {
          _searchRecent
            ..remove(p.hn)
            ..insert(0, p.hn);
          Navigator.of(ctx).pop();
          _openPatient(p);
        }

        // ชื่อ: ส่วนที่ตรงคำค้นมีพื้นเทาอ่อน (แบบ ref)
        Widget name(_P p) {
          final st = _t(14.5, color: _inkTitle, weight: FontWeight.w600);
          final i = raw.isEmpty ? -1 : p.name.indexOf(raw);
          if (i < 0) return Text(p.name, style: st);
          return Text.rich(TextSpan(style: st, children: [
            TextSpan(text: p.name.substring(0, i)),
            TextSpan(
                text: p.name.substring(i, i + raw.length),
                style: st.copyWith(backgroundColor: const Color(0xFFE3E6EC))),
            TextSpan(text: p.name.substring(i + raw.length)),
          ]));
        }

        // ข้อความที่ค้นเจอ (มือถือ): ไฮไลต์ส่วนที่ตรงคำค้น (ไม่สนตัวพิมพ์เล็กใหญ่) · ไม่เจอตรง ๆ = แสดงทั้งข้อความ
        Widget hit(String t) {
          final st = _t(13.0, color: _ink2, weight: FontWeight.w500);
          final i =
              raw.isEmpty ? -1 : t.toLowerCase().indexOf(raw.toLowerCase());
          return Text.rich(
              i < 0
                  ? TextSpan(text: t)
                  : TextSpan(children: [
                      TextSpan(text: t.substring(0, i)),
                      TextSpan(
                          text: t.substring(i, i + raw.length),
                          style: st.copyWith(
                              color: _inkTitle,
                              backgroundColor: const Color(0xFFE3E6EC))),
                      TextSpan(text: t.substring(i + raw.length)),
                    ]),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: st);
        }

        Widget tag(String t, Color c, Color bg) => Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6.0, vertical: 1.0),
              decoration: BoxDecoration(
                  color: bg, borderRadius: BorderRadius.circular(4.0)),
              child:
                  Text(t, style: _t(11.0, color: c, weight: FontWeight.w600)),
            );

        Widget row(_P p) {
          final on = identical(p, cur);
          final w = p.waitMin >= 60
              ? '${p.waitMin ~/ 60} ชม. ${p.waitMin % 60} นาที'
              : '${p.waitMin} นาที';
          final reason = why[p.hn];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12.0),
              child: InkWell(
                borderRadius: BorderRadius.circular(12.0),
                onTap: () => open(p),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(children: [
                    SizedBox(
                        width: 40.0,
                        height: 40.0,
                        child: FittedBox(child: _rowAvatar(p))),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Flexible(child: name(p)),
                              const SizedBox(width: 6.0),
                              tag(p.stage.label, _ink2,
                                  const Color(0xFFF1F3F6)),
                              const SizedBox(width: 4.0),
                              tag('อยู่ ER $w', _ink2, const Color(0xFFF1F3F6)),
                            ]),
                            const SizedBox(height: 2.0),
                            Text.rich(
                                TextSpan(children: [
                                  TextSpan(
                                      text: [
                                    'HN ${p.hn}',
                                    'QN ${_qn(p)}',
                                    if (p.bed != null) 'เตียง ${p.bed}',
                                  ].join('  ')),
                                  if (reason != null)
                                    TextSpan(
                                        text: '  ตรงกับ $reason',
                                        style: _t(12.0,
                                            color: _blue,
                                            weight: FontWeight.w500))
                                  else if (p.note.isNotEmpty)
                                    TextSpan(text: '  ${p.note}'),
                                ]),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _t(12.0,
                                    color: _ink3, weight: FontWeight.w500)),
                          ]),
                    ),
                    if (on) ...[
                      const SizedBox(width: 8.0),
                      Container(
                        width: 30.0,
                        height: 30.0,
                        decoration: BoxDecoration(
                            color: _blue,
                            borderRadius: BorderRadius.circular(8.0)),
                        child: const Icon(Icons.chevron_right_rounded,
                            size: 20.0, color: Colors.white),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          );
        }

        // มือถือ (หน้าค้นหาเต็มจอ): แถวโล่ง ไม่มีกล่องป้าย (ผู้ใช้ 2026-12-03 "แถวรายชื่อรก")
        // บรรทัด 1 = ชื่อ (บรรทัดเดียว) · เวลาที่อยู่ ER ชิดขวา
        // บรรทัด 2 = HN + เตียง หรือ QN (ยังไม่มีเตียง) · ค้นเจอจากอาการ = "ตรงกับ …" สีน้ำเงิน
        // สถานะไม่ซ้ำกับหัวกลุ่มช่วงงาน (ผู้ใช้ 2026-12-03) · แสดงเฉพาะกลุ่มที่ไม่ได้แยกตามช่วงงาน ([stage]: เปิดล่าสุด / ผลการค้นหา)
        Widget rowPhone(_P p, {bool stage = false}) {
          final w = p.waitMin >= 60
              ? '${p.waitMin ~/ 60} ชม. ${p.waitMin % 60} นาที'
              : '${p.waitMin} นาที';
          final reason = why[p.hn];
          return InkWell(
            onTap: () => open(p),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 10.0),
              child: Row(children: [
                SizedBox(
                    width: 44.0,
                    height: 44.0,
                    child: FittedBox(child: _rowAvatar(p))),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(
                            child: DefaultTextStyle.merge(
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                child: name(p)),
                          ),
                          const SizedBox(width: 8.0),
                          Text(w,
                              style: _t(12.5,
                                  color: _ink3, weight: FontWeight.w500)),
                        ]),
                        const SizedBox(height: 3.0),
                        Text.rich(
                            TextSpan(children: [
                              if (stage)
                                TextSpan(
                                    text: '${p.stage.label}   ',
                                    style: _t(13.0,
                                        color: _ink2, weight: FontWeight.w600)),
                              TextSpan(
                                  text: 'HN ${p.hn}   '
                                      '${p.bed != null ? 'เตียง ${p.bed}' : 'QN ${_qn(p)}'}'),
                            ]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(13.0,
                                color: _ink3, weight: FontWeight.w500)),
                        // ค้นเจอจากอาการ/หมายเหตุ/วินิจฉัย: บรรทัดของตัวเอง (ไม่อัดท้าย HN จนโดนตัด ผู้ใช้ 2026-12-03)
                        if (reason != null) ...[
                          const SizedBox(height: 4.0),
                          hit(reason),
                        ],
                      ]),
                ),
              ]),
            ),
          );
        }

        Widget chip(
                IconData ic, String label, int? n, bool on, VoidCallback tap) =>
            GestureDetector(
              onTap: tap,
              child: Container(
                height: 30.0,
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                decoration: BoxDecoration(
                  color: on ? _blue : _panel,
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(color: on ? _blue : _line),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(ic, size: 15.0, color: on ? Colors.white : _ink2),
                  const SizedBox(width: 5.0),
                  Text(label,
                      style: _t(12.5,
                          color: on ? Colors.white : _inkTitle,
                          weight: FontWeight.w600)),
                  if (n != null) ...[
                    const SizedBox(width: 6.0),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5.0),
                      decoration: BoxDecoration(
                          // ชิปที่เลือก: ตัวเลขอยู่ในกล่องขาว
                          color: on ? Colors.white : null,
                          border: Border.all(color: on ? Colors.white : _line),
                          borderRadius: BorderRadius.circular(4.0)),
                      child: Text('$n',
                          style: _num(11.0,
                              color: on ? _blue : _ink2,
                              weight: FontWeight.w700)),
                    ),
                  ],
                ]),
              ),
            );

        BoxDecoration card() => BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(18.0),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x1F0B1B3F),
                    blurRadius: 30.0,
                    offset: Offset(0.0, 10.0)),
              ],
            );

        // แถบค้นหาตรึงที่เดิมเสมอ (ไม่ถูกคีย์บอร์ดดัน): ตำแหน่งกลางจอของกล่องเต็ม
        // คีย์บอร์ดขึ้น = กล่องผลลัพธ์เตี้ยลงพอดีพื้นที่เหนือคีย์บอร์ด
        final kb = MediaQuery.of(ctx).viewInsets.bottom;
        final scrH = MediaQuery.of(ctx).size.height;
        final top = math.max(16.0, (scrH - 542.0) / 2);
        final listMax =
            (scrH - kb - top - 52.0 - 10.0 - 16.0).clamp(120.0, 480.0);
        // มือถือ: หน้าเต็มจอ (ผู้ใช้ 2026-12-03 "search ของ mobile เป็นหน้าเต็ม ๆ")
        // พื้นขาวทั้งจอ · แถวบน = ย้อนกลับ + ช่องค้นหา (พื้นเทาอ่อน) + สแกนหน้า · ชิปกรอง + รายชื่อเต็มพื้นที่
        // รายชื่อเว้นล่างเท่าคีย์บอร์ด (เลื่อนดูแถวสุดท้ายได้ตอนคีย์บอร์ดเปิด)
        final full = _ptPhone;
        final safeTop = MediaQuery.of(ctx).padding.top;
        return MediaQuery.removeViewInsets(
          context: ctx,
          removeBottom: true,
          child: Padding(
            padding: EdgeInsets.zero,
            child: Align(
              alignment: Alignment.topCenter,
              child: Material(
                type: full ? MaterialType.canvas : MaterialType.transparency,
                color: full ? _panel : null,
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(maxWidth: full ? double.infinity : 600.0),
                  child: Padding(
                    padding: full
                        ? EdgeInsets.only(top: safeTop + 8.0)
                        : EdgeInsets.fromLTRB(24.0, top, 24.0, 16.0),
                    child: Column(
                        mainAxisSize:
                            full ? MainAxisSize.max : MainAxisSize.min,
                        children: [
                          // ---- แถบค้นหา (ลอยแยก) · มือถือ = แถวบนของหน้า
                          Container(
                            height: full ? 48.0 : 52.0,
                            margin: full
                                ? const EdgeInsets.fromLTRB(4.0, 0.0, 12.0, 0.0)
                                : EdgeInsets.zero,
                            padding: full
                                ? EdgeInsets.zero
                                : const EdgeInsets.only(left: 16.0, right: 4.0),
                            decoration: full ? null : card(),
                            child: Row(children: [
                              if (full) ...[
                                IconButton(
                                  tooltip: 'ย้อนกลับ',
                                  // หุบคีย์บอร์ดก่อน: ตารางยืดกลับระหว่างพื้นขาวยังทับอยู่
                                  onPressed: () {
                                    focus.unfocus();
                                    Navigator.of(ctx).pop();
                                  },
                                  icon: const Icon(Icons.arrow_back_rounded,
                                      size: 24.0, color: _inkTitle),
                                ),
                                const SizedBox(width: 2.0),
                              ],
                              if (!full) ...[
                                const Icon(Icons.search_rounded,
                                    size: 22.0, color: _blue),
                                const SizedBox(width: 10.0),
                              ],
                              Expanded(
                                // ลูกศรขึ้นลง (คีย์บอร์ด iPad) เลื่อนแถวที่เลือก
                                // มือถือ: ช่องพื้นเทาอ่อนมุมมน ไอคอนค้นหาข้างใน
                                child: AnimatedBuilder(
                                    // มือถือ: ช่องจริงขึ้นเมื่อท่าเปิดจบเท่านั้น ระหว่างเปิด/ปิดเห็นแค่ช่องที่ลอย (_ptSearchFly)
                                    // ไม่งั้นตอนกดย้อนกลับเห็นสองช่อง (ผู้ใช้ 2026-12-03)
                                    animation: anim,
                                    builder: (_, w) => Opacity(
                                        opacity: src == null || anim.isCompleted
                                            ? 1.0
                                            : 0.0,
                                        child: w),
                                    child: _searchPill(
                                        full,
                                        Focus(
                                          onKeyEvent: (_, e) {
                                            if (e is KeyUpEvent)
                                              return KeyEventResult.ignored;
                                            if (e.logicalKey ==
                                                    LogicalKeyboardKey
                                                        .arrowDown &&
                                                flat.isNotEmpty) {
                                              set(() => sel =
                                                  (sel + 1) % flat.length);
                                              return KeyEventResult.handled;
                                            }
                                            if (e.logicalKey ==
                                                    LogicalKeyboardKey
                                                        .arrowUp &&
                                                flat.isNotEmpty) {
                                              set(() => sel = sel <= 0
                                                  ? flat.length - 1
                                                  : sel - 1);
                                              return KeyEventResult.handled;
                                            }
                                            return KeyEventResult.ignored;
                                          },
                                          child: TextField(
                                            controller: ctl,
                                            focusNode: focus,
                                            autofocus: src == null,
                                            onChanged: (v) => set(() {
                                              q = v;
                                              sel = -1;
                                            }),
                                            onSubmitted: (_) {
                                              // Enter: แถวที่เลือก หรือผลแรกเมื่อพิมพ์ค้นหา
                                              final t = cur ??
                                                  (key.isNotEmpty &&
                                                          flat.isNotEmpty
                                                      ? flat.first
                                                      : null);
                                              if (t != null) open(t);
                                            },
                                            style: _t(15.0,
                                                color: _inkTitle,
                                                weight: FontWeight.w500),
                                            decoration: InputDecoration(
                                              isDense: true,
                                              border: InputBorder.none,
                                              hintText: full
                                                  ? 'ค้นหาผู้ป่วย'
                                                  : 'ค้นหาชื่อ HN QN เตียง หรืออาการ',
                                              hintStyle: _t(15.0,
                                                  color: _ink3,
                                                  weight: FontWeight.w500),
                                            ),
                                          ),
                                        ))),
                              ),
                              // ค้นหาด้วยการสแกนหน้า: ปิดหน้าค้นหาแล้วเปิดกล้องหน้า (ขั้นตอนเดียวกับปุ่ม "สแกนหน้า" หน้าแรก)
                              // ผลแสดงผู้ป่วยที่หน้าคล้ายให้ยืนยันก่อนเปิดเสมอ
                              // มือถือ: เป็นไอคอนท้ายช่องค้นหา (_searchPill) ช่องค้นหาจะได้กว้างคงที่ ต่อ transition ได้พอดี
                              if (!full)
                                Tooltip(
                                  message: 'ค้นหาด้วยการสแกนหน้า',
                                  child: Material(
                                    color: _blue.withValues(alpha: 0.07),
                                    shape: const StadiumBorder(),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        Navigator.of(ctx).pop();
                                        _startFaceScan();
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                            10.0, 7.0, 12.0, 7.0),
                                        child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                  Icons
                                                      .face_retouching_natural_rounded,
                                                  size: 18.0,
                                                  color: _blue),
                                              const SizedBox(width: 6.0),
                                              Text('สแกนหน้า',
                                                  style: _t(13.0,
                                                      color: _blue,
                                                      weight: FontWeight.w600)),
                                            ]),
                                      ),
                                    ),
                                  ),
                                ),
                              // มือถือ: ปุ่มสแกนหน้าแยกจากช่องค้นหา วงไอคอนเดียวกับหน้าภาพรวม (ผู้ใช้ 2026-12-03)
                              if (full) ...[
                                const SizedBox(width: 8.0),
                                Tooltip(
                                  message: 'ค้นหาด้วยการสแกนหน้า',
                                  child: _Press(
                                    radius: 100.0,
                                    child: GestureDetector(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        Navigator.of(ctx).pop();
                                        _startFaceScan();
                                      },
                                      child: const _FaceScanIcon(size: 44.0),
                                    ),
                                  ),
                                ),
                              ],
                              if (!full)
                                IconButton(
                                  tooltip: 'ปิด',
                                  onPressed: () => Navigator.of(ctx).pop(),
                                  icon: const Icon(Icons.close_rounded,
                                      size: 20.0, color: _ink2),
                                ),
                            ]),
                          ),
                          SizedBox(height: full ? 2.0 : 10.0),
                          // ---- ผลลัพธ์ · มือถือ = เต็มพื้นที่ที่เหลือ ไม่มีกรอบการ์ด
                          Flexible(
                            fit: full ? FlexFit.tight : FlexFit.loose,
                            child: AnimatedSize(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              alignment: Alignment.topCenter,
                              child: Container(
                                constraints: full
                                    ? null
                                    : BoxConstraints(maxHeight: listMax),
                                decoration: full ? null : card(),
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        padding: const EdgeInsets.fromLTRB(
                                            16.0, 14.0, 16.0, 6.0),
                                        child: Row(children: [
                                          chip(
                                              Icons.groups_rounded,
                                              'ทั้งหมด',
                                              found.length,
                                              ph == null,
                                              () => set(() {
                                                    ph = null;
                                                    sel = -1;
                                                  })),
                                          for (final x in _Phase.values) ...[
                                            const SizedBox(width: 6.0),
                                            chip(
                                                _phaseIcon(x),
                                                x.label,
                                                nOf(x),
                                                ph == x,
                                                () => set(() {
                                                      ph = ph == x ? null : x;
                                                      sel = -1;
                                                    })),
                                          ],
                                        ]),
                                      ),
                                      Flexible(
                                        child: shown.isEmpty
                                            ? Padding(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                        16.0, 14.0, 16.0, 18.0),
                                                child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                          raw.isEmpty
                                                              ? 'ไม่มีผู้ป่วยในช่วงงานนี้'
                                                              : 'ไม่พบผู้ป่วยในห้องฉุกเฉินที่ตรงกับ "$raw"',
                                                          style: _t(14.0,
                                                              color: _ink2,
                                                              weight: FontWeight
                                                                  .w500)),
                                                      if (raw.isNotEmpty) ...[
                                                        const SizedBox(
                                                            height: 12.0),
                                                        // ผู้ป่วยมาใหม่ยังไม่อยู่ในระบบ ER: ลงทะเบียนต่อได้เลย
                                                        FilledButton.icon(
                                                          style: FilledButton
                                                              .styleFrom(
                                                                  backgroundColor:
                                                                      _blue,
                                                                  shape:
                                                                      const StadiumBorder()),
                                                          onPressed: () {
                                                            Navigator.of(ctx)
                                                                .pop();
                                                            _openRegister();
                                                          },
                                                          icon: const Icon(
                                                              Icons
                                                                  .person_add_alt_1_rounded,
                                                              size: 18.0),
                                                          label: Text(
                                                              'ส่งตรวจและคัดกรองผู้ป่วยใหม่',
                                                              style: _t(13.5,
                                                                  color: Colors
                                                                      .white,
                                                                  weight:
                                                                      FontWeight
                                                                          .w600)),
                                                        ),
                                                      ],
                                                    ]),
                                              )
                                            : ListView(
                                                shrinkWrap: true,
                                                padding: EdgeInsets.only(
                                                    bottom: full
                                                        ? 16.0 +
                                                            math.max(
                                                                kb,
                                                                MediaQuery.of(
                                                                        ctx)
                                                                    .padding
                                                                    .bottom)
                                                        : 10.0),
                                                children: [
                                                  for (final (i, (title, ps))
                                                      in shown.indexed) ...[
                                                    if (i > 0)
                                                      Container(
                                                          height: 0.5,
                                                          margin:
                                                              const EdgeInsets
                                                                  .fromLTRB(
                                                                  16.0,
                                                                  8.0,
                                                                  16.0,
                                                                  0.0),
                                                          color: _line),
                                                    Padding(
                                                      padding: const EdgeInsets
                                                          .fromLTRB(16.0, 10.0,
                                                          16.0, 4.0),
                                                      child: Row(children: [
                                                        Icon(
                                                            switch (title) {
                                                              'เปิดล่าสุด' =>
                                                                Icons
                                                                    .history_rounded,
                                                              'ผลการค้นหา' =>
                                                                Icons
                                                                    .search_rounded,
                                                              _ => _phaseIcon(_Phase
                                                                  .values
                                                                  .firstWhere((x) =>
                                                                      x.label ==
                                                                      title)),
                                                            },
                                                            size: 14.0,
                                                            color: _ink3),
                                                        const SizedBox(
                                                            width: 6.0),
                                                        Text(title,
                                                            style: _t(12.5,
                                                                color: _ink3,
                                                                weight:
                                                                    FontWeight
                                                                        .w600)),
                                                      ]),
                                                    ),
                                                    for (final p in ps)
                                                      _SearchRowIn(
                                                        // ชุดผลใหม่ = เล่นเข้าใหม่ · ไล่ทีละแถว (สูงสุด 8 แถวแรก)
                                                        key: ValueKey(
                                                            '${p.hn}|$gen'),
                                                        delay: math.min(
                                                            flat.indexOf(p), 8),
                                                        selected:
                                                            identical(p, cur),
                                                        // ชุดแรกตอนเปิดไม่เล่น (genie จับภาพแถวครบ)
                                                        animate: gen > 1,
                                                        child: full
                                                            ? rowPhone(p,
                                                                stage: title ==
                                                                        'เปิดล่าสุด' ||
                                                                    title ==
                                                                        'ผลการค้นหา')
                                                            : row(p),
                                                      ),
                                                  ],
                                                ],
                                              ),
                                      ),
                                    ]),
                              ),
                            ),
                          ),
                        ]),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    ).whenComplete(() => Future.delayed(const Duration(milliseconds: 600), () {
          ctl.dispose();
          focus.dispose();
        }));
    if (src != null) {
      Future.delayed(const Duration(milliseconds: 400), () {
        if (focus.context != null) focus.requestFocus();
      });
    }
  }

  /// อ่านขนาดตัวอักษรที่ตั้งไว้ (เรียกตอนเปิดหน้า พร้อมโหลดหมุด)
  void _loadTextSize(SharedPreferences p) {
    final v = p.getDouble(_txtKey);
    if (v != null && v != _txtScale && mounted) setState(() => _txtScale = v);
    final f = p.getString(_fontKey);
    if (f != null &&
        f != _fontFam &&
        _fontOpts.any((o) => o.$2 == f) &&
        mounted) {
      setState(() => _fontFam = f);
    }
    ErAi.load().then((_) {
      if (mounted && ErAiPart.values.any((x) => !ErAi.can(x))) setState(() {});
    });
    final cvd = p.getBool(_cvdKey);
    if (cvd != null && cvd != _cvd && mounted) setState(() => _cvd = cvd);
  }

  void _setCvd(bool v) {
    HapticFeedback.selectionClick();
    setState(() => _cvd = v);
    SharedPreferences.getInstance()
        .then((p) => p.setBool(_cvdKey, v))
        .catchError((_) => true);
  }

  /// เปิด/ปิด AI ทั้งหมด · ปิด = หยุดเสียงและงาน AI ที่ค้างอยู่ทันที
  void _setAi(bool v) {
    HapticFeedback.selectionClick();
    if (!v) _aiHalt(ErAiPart.values);
    unawaited(ErAi.setEnabled(v));
    // เปิดกลับทั้งที่ปิดไว้ครบทุกบริการ = เปิดให้ทุกบริการ (ไม่ค้างแบบเปิดแต่ใช้อะไรไม่ได้)
    if (v && !ErAiPart.values.any(ErAi.picked)) {
      for (final x in ErAiPart.values) {
        unawaited(ErAi.setPart(x, true));
      }
    }
    setState(() {});
  }

  /// เปิด/ปิดทีละบริการ · ปิดตัวสุดท้าย = สวิตช์หลักปิดตาม
  void _setAiPart(ErAiPart part, bool v) {
    HapticFeedback.selectionClick();
    if (!v) _aiHalt([part]);
    unawaited(ErAi.setPart(part, v));
    if (!ErAiPart.values.any(ErAi.picked)) unawaited(ErAi.setEnabled(false));
    setState(() {});
  }

  /// หยุดงานที่ค้างของบริการที่เพิ่งปิด
  void _aiHalt(List<ErAiPart> parts) {
    if (parts.contains(ErAiPart.voice)) {
      if (_recording) _stopRecord(send: false);
      _robot.stop();
      _erSpeakStop();
      _qCcFixReset();
      _agentGen++;
      _agentBusy = false;
    }
    if (parts.contains(ErAiPart.suggest)) {
      _soRecAsked.clear();
      _soRecBusy.clear();
    }
  }

  void _setFont(String family) {
    HapticFeedback.selectionClick();
    setState(() => _fontFam = family);
    SharedPreferences.getInstance()
        .then((p) => p.setString(_fontKey, family))
        .catchError((_) => true);
  }

  /// การแสดงผลตรงค่าเริ่มต้นอยู่แล้ว (ขนาด M · ปิดโหมดตาบอดสี · ฟอนต์แรกในรายการ)
  bool get _displayIsDefault =>
      _txtScale == 1.0 && !_cvd && _fontFam == _fontOpts.first.$2;

  /// คืนค่าการแสดงผลเริ่มต้น (ผู้ใช้ 2026-12-15 "add restore to default button") · ลบค่าที่จำในเครื่อง
  void _resetDisplay() {
    HapticFeedback.selectionClick();
    setState(() {
      _txtScale = 1.0;
      _cvd = false;
      _fontFam = _fontOpts.first.$2;
    });
    SharedPreferences.getInstance().then((p) async {
      await p.remove(_txtKey);
      await p.remove(_cvdKey);
      await p.remove(_fontKey);
      return true;
    }).catchError((_) => true);
  }

  void _setTextSize(double v) {
    HapticFeedback.selectionClick();
    setState(() => _txtScale = v);
    SharedPreferences.getInstance()
        .then((p) => p.setDouble(_txtKey, v))
        .catchError((_) => true);
  }

  /// หน้าตั้งค่าแบบเต็มหน้า: เมนูซ้าย (การแสดงผล · Standing order) เนื้อหาขวา
  void _openSettings() {
    // มือถือ: หน้ารายการเมนู (tab = -1) แตะแล้วเข้าหน้าย่อยเต็มจอ (ผู้ใช้ 2026-12-11 "เพิ่มหน้าตั้งค่าบน mobile")
    final phone = _ptPhone;
    var tab = phone ? -1 : 0;
    var cur = _soDocs.containsKey(_template) ? _template : _soDocs.keys.first;
    final changed = <String>{};
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      transitionDuration: const Duration(milliseconds: 260),
      transitionBuilder: (ctx, a, _, child) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0.0, 0.03), end: Offset.zero)
              .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
      pageBuilder: (ctx, _, __) => AnnotatedRegion<SystemUiOverlayStyle>(
// พื้นอ่อนทั้งหน้า = แถบสถานะตัวเข้ม แม้เปิดมาจากหน้าพื้นมืด
          value: SystemUiOverlayStyle.dark,
          child: StatefulBuilder(
            builder: (ctx, set) {
              // มือถือ (ผู้ใช้ 2026-12-15 "ทำหน้าที่เหลือให้พื้นเทาด้วย"): ทุกหน้าย่อยพื้น EFF4F8 · การ์ดขาวไม่มีเส้นขอบ มุม 20
              // ไม่มีชื่อหน้าซ้ำในเนื้อหา (แถบบนบอกแล้ว) · คำอธิบายหน้าเป็นบรรทัดเล็กบนพื้น
              const phPad = EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0);
              BoxDecoration phCardDeco(BoxDecoration tablet) => phone
                  ? BoxDecoration(
                      color: _panel, borderRadius: BorderRadius.circular(20.0))
                  : tablet;
              Widget phCaption(String t) => Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: phone ? 4.0 : 0.0),
                    child:
                        Text(t, style: _t(phone ? 13.0 : 12.0, color: _ink3)),
                  );
              // สวิตช์หลัก: ปิดแล้วปุ่ม AI หายทุกหน้าและไม่มีคำขอออกไป (ErAi.can)
              final aiOn = ErAi.on;
              BoxDecoration aiDeco() => phCardDeco(BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(color: const Color(0xFFDADCE0)),
                  ));
              // แถวบริการ: สวิตช์โทนอ่อน (กรมท่าทึบมีที่สวิตช์หลักจุดเดียว)
              Widget aiRow(IconData ic, String title, String sub,
                      {required bool value, ValueChanged<bool>? onChanged}) =>
                  MergeSemantics(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onChanged == null ? null : () => onChanged(!value),
                      child: Padding(
                        padding: phone
                            ? const EdgeInsets.fromLTRB(12.0, 12.0, 8.0, 12.0)
                            : const EdgeInsets.fromLTRB(20.0, 10.0, 14.0, 10.0),
                        child: Row(children: [
                          _McGIcon(ic, navy: true, size: phone ? 36.0 : 44.0),
                          SizedBox(width: phone ? 12.0 : 16.0),
                          Expanded(
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title,
                                      style: _t(phone ? 14.0 : 16.0,
                                          color: _inkTitle,
                                          weight: FontWeight.w600)),
                                  const SizedBox(height: 2.0),
                                  Text(sub,
                                      style: _t(phone ? 12.0 : 13.0,
                                          color: _ink3, height: 1.4)),
                                ]),
                          ),
                          const SizedBox(width: 8.0),
                          Switch(
                            value: value,
                            activeThumbColor: _blue,
                            activeTrackColor: const Color(0xFFDBE5FC),
                            // แตะได้ทั้งแถว สวิตช์จึงไม่ต้องเผื่อพื้นที่เอง (แถวสูงเท่ากัน)
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onChanged: onChanged,
                          ),
                        ]),
                      ),
                    ),
                  );
              // ตัวเอกของหน้า = ใบหม่อน + สวิตช์หลัก (ผู้ใช้ 2026-12-24 "ไม่เลิศ": เจ็ดแถวหน้าตาเท่ากันหมด
              // ครึ่งขวาว่าง) · ปิด AI = ใบหม่อนพัก: นิ่ง สีซีด · ยืนหลังแถบสวิตช์แบบการ์ด SBAR
              Widget aiHero(double h, {required bool wide}) {
                return _AiHeroCard(
                  on: aiOn,
                  wide: wide,
                  height: h,
                  radius: phone ? 20.0 : 16.0,
                  text: Column(
                      key: ValueKey(aiOn),
                      crossAxisAlignment: wide
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start,
                      children: [
                        Text(aiOn ? 'ใบหม่อนพร้อมช่วยค่ะ' : 'ใบหม่อนพักอยู่ค่ะ',
                            maxLines: 1,
                            style: _t(wide ? 22.0 : 17.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                        const SizedBox(height: 2.0),
                        Text(
                            aiOn
                                ? 'ร่างให้แล้ว ตรวจก่อนบันทึกนะคะ'
                                : 'ไม่มีข้อมูลส่งไปให้ AI เลยค่ะ',
                            textAlign:
                                wide ? TextAlign.center : TextAlign.start,
                            style: _t(wide ? 14.0 : 13.0, color: _ink2)),
                      ]),
                  bar: MergeSemantics(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => set(() => _setAi(!aiOn)),
                      child: Container(
                        padding:
                            const EdgeInsets.fromLTRB(18.0, 0.0, 12.0, 0.0),
                        decoration: BoxDecoration(
                          color: _panel,
                          borderRadius: BorderRadius.circular(14.0),
                        ),
                        child: Row(children: [
                          Expanded(
                            child: Text('เปิดใช้ AI',
                                style: _t(16.0,
                                    color: _inkTitle, weight: FontWeight.w600)),
                          ),
                          Switch(
                            value: aiOn,
                            activeThumbColor: Colors.white,
                            activeTrackColor: _blue,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onChanged: (v) => set(() => _setAi(v)),
                          ),
                        ]),
                      ),
                    ),
                  ),
                );
              }

              // ทุกแถวมีสวิตช์ของตัวเอง (ผู้ใช้ 2026-12-24: แถวที่กดไม่ได้ = "งง"
              // ตัดรายการทิ้ง = "ไม่มีการบอกว่ามี service ไรบ้างเลย") · ปิดสวิตช์หลัก = จางทั้งรายการ
              final aiParts = [
                (
                  ErAiPart.overview,
                  Icons.summarize_rounded,
                  'AI Overview',
                  phone
                      ? 'สรุปภาพรวมผู้ป่วยในแชตใบหม่อน'
                      : 'สรุปเคสบนหน้าภาพรวมผู้ป่วย'
                ),
                (
                  ErAiPart.draft,
                  Icons.edit_note_rounded,
                  'สรุปและร่างเอกสาร',
                  'อาการสำคัญ ประวัติ งานพยาบาล ใบส่งต่อ และสรุปจำหน่าย'
                ),
                (
                  ErAiPart.suggest,
                  Icons.lightbulb_rounded,
                  'แนะนำ',
                  'อาการ การวินิจฉัย รหัส ICD-10 ชุดคำสั่ง แผนการพยาบาล และฟอร์มอุบัติเหตุ'
                ),
                (
                  ErAiPart.voice,
                  Icons.mic_rounded,
                  'เสียง',
                  'พูดแทนพิมพ์ และฟังข้อความที่เลือก'
                ),
                (
                  ErAiPart.scan,
                  Icons.document_scanner_rounded,
                  'อ่านจากรูป',
                  'จอวัดสัญญาณชีพ ใบ Standing order และภาพวาดตรวจร่างกาย'
                ),
                (
                  ErAiPart.chat,
                  Icons.forum_rounded,
                  'ถามตอบ',
                  'คุยกับใบหม่อนเรื่องผู้ป่วยในหน้าข้อมูลผู้ป่วย'
                ),
              ];
              Widget aiList({required bool fill}) => AnimatedOpacity(
                    // สว่างขึ้นช้ากว่าการ์ดนิดหนึ่ง = ต่อจากคลื่นสีที่เต็มการ์ดแล้ว
                    duration: Duration(milliseconds: aiOn ? 700 : 260),
                    curve: Curves.easeInOutCubic,
                    opacity: aiOn ? 1.0 : 0.4,
                    child: Container(
                      decoration: fill
                          ? BoxDecoration(
                              color: _panel,
                              borderRadius: BorderRadius.circular(16.0),
                              border: Border.all(
                                  color: const Color(0xFFDADCE0), width: 0.5),
                            )
                          : aiDeco(),
                      child: Column(children: [
                        for (final (i, (part, ic, t, sub))
                            in aiParts.indexed) ...[
                          if (i > 0)
                            const Divider(
                                height: 0.5,
                                thickness: 0.5,
                                color: Color(0xFFDADCE0)),
                          if (fill)
                            Expanded(
                                child: aiRow(ic, t, sub,
                                    value: ErAi.can(part),
                                    onChanged: aiOn
                                        ? (v) => set(() => _setAiPart(part, v))
                                        : null))
                          else
                            aiRow(ic, t, sub,
                                value: ErAi.can(part),
                                onChanged: aiOn
                                    ? (v) => set(() => _setAiPart(part, v))
                                    : null),
                        ],
                      ]),
                    ),
                  );
              final ai = phone
                  ? Padding(
                      padding: phPad,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ที่ให้หมวกใบหม่อนล้น
                            const SizedBox(height: 22.0),
                            aiHero(188.0, wide: false),
                            const SizedBox(height: 12.0),
                            aiList(fill: false),
                            const SizedBox(height: 8.0),
                            phCaption('มีผลกับทุกคนที่ใช้เครื่องนี้'),
                          ]),
                    )
                  : LayoutBuilder(builder: (_, c) {
                      const pad = EdgeInsets.fromLTRB(28.0, 24.0, 28.0, 24.0);
                      final head = [
                        Text('ผู้ช่วย AI',
                            style: _t(17.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                        const SizedBox(height: 4.0),
                        phCaption(
                            'เลือกเรื่องที่ให้ AI ช่วย มีผลกับทุกคนที่ใช้เครื่องนี้'),
                        const SizedBox(height: 16.0),
                      ];
                      // จอแคบ (แท็บเล็ตแนวตั้ง) หรือเตี้ย = เรียงลง เลื่อนทั้งหน้ารวมหัวข้อ
                      // (หมวกใบหม่อนล้นขึ้นมาข้างหัวข้อ ต้องไม่โดนขอบรายการตัด)
                      if (c.maxWidth < 816.0 || c.maxHeight < 540.0) {
                        return SingleChildScrollView(
                          padding: pad,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ...head,
                                aiHero(188.0, wide: false),
                                const SizedBox(height: 12.0),
                                aiList(fill: false),
                              ]),
                        );
                      }
                      return Padding(
                        padding: pad,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ...head,
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (_, b) => Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        SizedBox(
                                            width: 340.0,
                                            child: aiHero(b.maxHeight,
                                                wide: true)),
                                        const SizedBox(width: 16.0),
                                        Expanded(child: aiList(fill: true)),
                                      ]),
                                ),
                              ),
                            ]),
                      );
                    });

              // โปรไฟล์ผู้ใช้ที่ login อยู่ (ผู้ใช้จำลอง ไม่ใช่ Provider ID จริง)
              final me = ErSession.instance.user;
              Widget infoRow(String k, String v, {bool first = false}) =>
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    if (!first)
                      const Divider(
                          height: 1.0,
                          thickness: 0.5,
                          color: Color(0xFFDADCE0)),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14.0),
                      child: Row(children: [
                        SizedBox(
                          width: phone ? 112.0 : 140.0,
                          child: Text(k,
                              style: _t(14.0,
                                  color: _ink2, weight: FontWeight.w500)),
                        ),
                        Expanded(
                          child: Text(v,
                              style: _t(14.0,
                                  color: _inkTitle, weight: FontWeight.w600)),
                        ),
                      ]),
                    ),
                  ]);
              final profile = Padding(
                padding: phone
                    ? phPad
                    : const EdgeInsets.fromLTRB(28.0, 24.0, 28.0, 20.0),
                child: SizedBox(
                  width: phone ? double.infinity : 460.0,
                  child: me == null
                      ? Text('ยังไม่ได้เข้าสู่ระบบ',
                          style:
                              _t(14.0, color: _ink3, weight: FontWeight.w500))
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!phone) ...[
                              Text('โปรไฟล์',
                                  style: _t(17.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w700)),
                              const SizedBox(height: 4.0),
                            ],
                            phCaption('ผู้ใช้ที่เข้าสู่ระบบอยู่ในเครื่องนี้'),
                            SizedBox(height: phone ? 10.0 : 16.0),
                            Container(
                              padding: phone
                                  ? const EdgeInsets.fromLTRB(
                                      16.0, 16.0, 16.0, 4.0)
                                  : const EdgeInsets.fromLTRB(
                                      20.0, 20.0, 20.0, 6.0),
                              decoration: phCardDeco(BoxDecoration(
                                color: _panel,
                                borderRadius: BorderRadius.circular(16.0),
                                border: Border.all(
                                    color: const Color(0xFFDADCE0), width: 0.5),
                              )),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(children: [
                                      Container(
                                        width: phone ? 56.0 : 72.0,
                                        height: phone ? 56.0 : 72.0,
                                        clipBehavior: Clip.antiAlias,
                                        decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Color(0xFFDCE6F5)),
                                        child: Transform.scale(
                                          scale: 1.35,
                                          alignment:
                                              const Alignment(0.0, -0.55),
                                          child: Image.asset(me.face,
                                              width: phone ? 56.0 : 72.0,
                                              height: phone ? 56.0 : 72.0,
                                              fit: BoxFit.cover),
                                        ),
                                      ),
                                      const SizedBox(width: 16.0),
                                      Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(me.name,
                                                  style: _t(phone ? 18.0 : 20.0,
                                                      color: _inkTitle,
                                                      weight: FontWeight.w700)),
                                              const SizedBox(height: 2.0),
                                              Text(me.roleLabel,
                                                  style: _t(14.0,
                                                      color: _blue,
                                                      weight: FontWeight.w600)),
                                            ]),
                                      ),
                                    ]),
                                    const SizedBox(height: 16.0),
                                    infoRow('รหัสเจ้าหน้าที่', me.id,
                                        first: true),
                                    infoRow('ตำแหน่ง',
                                        me.position.replaceAll(' · ', ' ')),
                                    infoRow('เวร', '${me.shift} น.'),
                                    infoRow('หน่วยงาน', 'ห้องฉุกเฉิน (ER)'),
                                  ]),
                            ),
                            const SizedBox(height: 16.0),
                            // เปลี่ยนผู้ใช้: ออกจากระบบแล้วกลับหน้าเลือกบทบาท
                            SizedBox(
                              width: double.infinity,
                              child: TextButton.icon(
                                onPressed: () async {
                                  Navigator.pop(ctx);
                                  await ErSession.instance.signOut();
                                  if (!context.mounted) return;
                                  context.goNamed(ErLoginWidget.routeName);
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: _red,
                                  backgroundColor: _red.withValues(alpha: 0.08),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                          phone ? 100.0 : 16.0)),
                                  minimumSize: const Size(0.0, 48.0),
                                ),
                                icon: const Icon(Icons.logout_rounded,
                                    size: 20.0),
                                label: Text('ออกจากระบบ',
                                    style: _t(14.0,
                                        color: _red, weight: FontWeight.w600)),
                              ),
                            ),
                          ],
                        ),
                ),
              );

              // เครดิตงานที่ใช้ (CC BY 4.0 ต้องระบุที่มา · MIT ใส่ไว้ให้เกียรติ)
              Widget credit(String name, String by, String use, String url,
                      {String license = 'CC BY 4.0'}) =>
                  Container(
                    margin: const EdgeInsets.only(bottom: 12.0),
                    padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
                    decoration: phCardDeco(BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(color: const Color(0xFFDADCE0)),
                    )),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                              child: Text(name,
                                  style: _t(14.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w600)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8.0, vertical: 2.0),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8EEF8),
                                borderRadius: BorderRadius.circular(6.0),
                              ),
                              child: Text(license,
                                  style: _t(11.0,
                                      color: _blue, weight: FontWeight.w700)),
                            ),
                          ]),
                          const SizedBox(height: 2.0),
                          Text(by, style: _t(12.0, color: _ink2)),
                          const SizedBox(height: 6.0),
                          Text(use, style: _t(12.0, color: _ink3)),
                          const SizedBox(height: 4.0),
                          SelectableText(url,
                              style: _t(12.0,
                                  color: _blue, weight: FontWeight.w500)),
                        ]),
                  );
              final credits = Padding(
                padding: phone
                    ? phPad
                    : const EdgeInsets.fromLTRB(28.0, 24.0, 28.0, 20.0),
                child: SizedBox(
                  width: phone ? double.infinity : 460.0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!phone) ...[
                        Text('เครดิต',
                            style: _t(17.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                        const SizedBox(height: 4.0),
                      ],
                      phCaption('ไอคอนและข้อมูลภาพที่ใช้ในโมดูล ER'),
                      SizedBox(height: phone ? 10.0 : 16.0),
                      credit(
                          'Phosphor Icons',
                          'โดย Helena Zhang และ Tobias Fried (MIT)',
                          'ไอคอนรางเมนูซ้าย รางขั้น workflow และแผ่นปุ่มลัดการ์ดวินิจฉัย',
                          'https://phosphoricons.com',
                          license: 'MIT'),
                      credit(
                          'BodyParts3D',
                          'โดย The Database Center for Life Science',
                          'ภาพแผนที่ร่างกายในหน้าตรวจร่างกาย',
                          'https://dbarchive.biosciencedbc.jp/en/bodyparts3d/'),
                    ],
                  ),
                ),
              );
              // ปุ่มคืนค่าเริ่มต้น (ผู้ใช้ 2026-12-15 "add restore to default button"): ขนาด M · ปิดโหมดตาบอดสี · Google Sans
              // ค่าตรงค่าเริ่มต้นอยู่แล้ว = ปุ่มจาง แตะไม่ได้
              Widget restoreBtn({required bool full}) {
                final on = !_displayIsDefault;
                return _Press(
                  radius: 100.0,
                  child: GestureDetector(
                    onTap: on ? () => set(_resetDisplay) : null,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 160),
                      opacity: on ? 1.0 : 0.45,
                      child: Container(
                        height: full ? 48.0 : 40.0,
                        padding: const EdgeInsets.symmetric(horizontal: 18.0),
                        decoration: BoxDecoration(
                          color: _panel,
                          borderRadius: BorderRadius.circular(100.0),
                          border: Border.all(
                              color: const Color(0xFFDADCE0), width: 0.5),
                        ),
                        child: Row(
                            mainAxisSize:
                                full ? MainAxisSize.max : MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.restart_alt_rounded,
                                  size: 20.0, color: _blue),
                              const SizedBox(width: 8.0),
                              Text('คืนค่าเริ่มต้น',
                                  style: _t(15.0,
                                      color: _blue, weight: FontWeight.w500)),
                            ]),
                      ),
                    ),
                  ),
                );
              }

              // มือถือ (ผู้ใช้ 2026-12-15 "responsive mobile"): พื้นหน้า EFF4F8 · หัวข้อบนพื้น · เนื้อหาในการ์ดขาว
              // ไม่มีชื่อหน้าซ้ำ (แถบบนบอกแล้ว) · ชิ้นซ้อนในการ์ด = ขาว + เส้น 0.5 · มุมซ้อน การ์ด 20 − ขอบใน 8 = 12
              Widget phSec(String title, Widget card) => Padding(
                    padding: const EdgeInsets.only(bottom: 20.0),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(4.0, 0.0, 4.0, 8.0),
                            child: Text(title,
                                style: _t(14.0,
                                    color: _ink2, weight: FontWeight.w500)),
                          ),
                          card,
                        ]),
                  );
              Widget phCard(Widget child,
                      {EdgeInsets pad = const EdgeInsets.all(8.0)}) =>
                  Container(
                    padding: pad,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: child,
                  );
              final displayPhone = Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      phSec(
                          'ขนาดตัวอักษร',
                          phCard(Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(children: [
                                  for (final (j, (label, v))
                                      in _txtSizes.indexed) ...[
                                    if (j > 0) const SizedBox(width: 8.0),
                                    Expanded(
                                      child: _Press(
                                        child: GestureDetector(
                                          onTap: () =>
                                              set(() => _setTextSize(v)),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 180),
                                            height: 60.0,
                                            decoration: BoxDecoration(
                                              color: _txtScale == v
                                                  ? _blue
                                                  : _panel,
                                              borderRadius:
                                                  BorderRadius.circular(12.0),
                                              border: _txtScale == v
                                                  ? null
                                                  : Border.all(
                                                      color: const Color(
                                                          0xFFDADCE0),
                                                      width: 0.5),
                                            ),
                                            child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  // ตัวอย่างขนาดจริง ไม่คูณ scale ปัจจุบัน
                                                  Text('ก',
                                                      style: TextStyle(
                                                          fontFamily: _fontFam,
                                                          fontFamilyFallback:
                                                              _fontFb,
                                                          fontSize: 16.0 * v,
                                                          height: 1.1,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          color: _txtScale == v
                                                              ? Colors.white
                                                              : _inkTitle)),
                                                  Text(label,
                                                      style: TextStyle(
                                                          fontFamily: _fontFam,
                                                          fontFamilyFallback:
                                                              _fontFb,
                                                          fontSize: 10.0,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          color: _txtScale == v
                                                              ? Colors.white
                                                                  .withValues(
                                                                      alpha:
                                                                          0.8)
                                                              : _ink3)),
                                                ]),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ]),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                      8.0, 12.0, 8.0, 6.0),
                                  child: Text(
                                      'ตัวอย่าง: ผู้ป่วยแน่นหน้าอก 2 ชั่วโมงก่อนมา รพ.',
                                      style: _t(14.0, color: _inkTitle)),
                                ),
                              ]))),
                      phSec(
                          'สี',
                          phCard(
                              Row(children: [
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('โหมดตาบอดสี',
                                            style: _t(15.0,
                                                color: _inkTitle,
                                                weight: FontWeight.w500)),
                                        const SizedBox(height: 2.0),
                                        Text(
                                            'เปลี่ยนสีแดง เขียว และสีระดับ ESI เป็นชุดที่แยกกันได้ชัด',
                                            style: _t(13.0, color: _ink3)),
                                        const SizedBox(height: 10.0),
                                        // ตัวอย่างสี ESI 1-5 ตามโหมดปัจจุบัน
                                        Wrap(
                                            spacing: 6.0,
                                            runSpacing: 6.0,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              for (final e in _Esi.values)
                                                Container(
                                                  width: 22.0,
                                                  height: 22.0,
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                      color: e.color,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6.0)),
                                                  child: Text('${e.level}',
                                                      style: _t(11.0,
                                                          color: Colors.white,
                                                          weight:
                                                              FontWeight.w500)),
                                                ),
                                              const SizedBox(width: 4.0),
                                              Text('ผิดปกติ',
                                                  style: _t(13.0,
                                                      color: _red,
                                                      weight: FontWeight.w500)),
                                              Text('ปกติ',
                                                  style: _t(13.0,
                                                      color: _green,
                                                      weight: FontWeight.w500)),
                                            ]),
                                      ]),
                                ),
                                const SizedBox(width: 8.0),
                                Switch(
                                  value: _cvd,
                                  activeThumbColor: Colors.white,
                                  activeTrackColor: _blue,
                                  onChanged: (v) => set(() => _setCvd(v)),
                                ),
                              ]),
                              pad: const EdgeInsets.fromLTRB(
                                  16.0, 14.0, 8.0, 14.0))),
                      // ฟอนต์: แถวละฟอนต์ ชื่อเล็กสีเทา + ประโยคตัวอย่างด้วยฟอนต์นั้นจริง · เส้นคั่นเต็มกว้าง
                      phSec(
                          'ฟอนต์',
                          phCard(
                              Column(children: [
                                for (final (i, (name, fam, fb))
                                    in _fontOpts.indexed) ...[
                                  if (i > 0)
                                    const Divider(
                                        height: 0.5,
                                        thickness: 0.5,
                                        color: _line),
                                  InkWell(
                                    onTap: () => set(() => _setFont(fam)),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          16.0, 12.0, 12.0, 12.0),
                                      child: Row(children: [
                                        Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(name,
                                                    style: _t(12.0,
                                                        color: _ink3,
                                                        weight:
                                                            FontWeight.w500)),
                                                const SizedBox(height: 2.0),
                                                Text(
                                                    'มนุษย์ทั้งหลายเกิดมามีอิสระและเสมอภาคกันในเกียรติศักดิ์และสิทธิ',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                        fontFamily: fam,
                                                        fontFamilyFallback: fb,
                                                        fontSize:
                                                            18.0 * _txtScale,
                                                        height: 1.35,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: _inkTitle)),
                                              ]),
                                        ),
                                        const SizedBox(width: 8.0),
                                        AnimatedOpacity(
                                          duration:
                                              const Duration(milliseconds: 160),
                                          opacity: _fontFam == fam ? 1.0 : 0.0,
                                          child: const Icon(Icons.check_rounded,
                                              size: 22.0, color: _blue),
                                        ),
                                      ]),
                                    ),
                                  ),
                                ],
                              ]),
                              pad: EdgeInsets.zero)),
                      restoreBtn(full: true),
                    ]),
              );
              final display = phone
                  ? displayPhone
                  : Padding(
                      padding:
                          const EdgeInsets.fromLTRB(28.0, 24.0, 28.0, 20.0),
                      child: SizedBox(
                        width: phone ? double.infinity : 720.0,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('การแสดงผล',
                                style: _t(17.0,
                                    color: _inkTitle, weight: FontWeight.w700)),
                            const SizedBox(height: 16.0),
                            Text('ขนาดตัวอักษร',
                                style: _t(12.0,
                                    color: _ink2, weight: FontWeight.w600)),
                            const SizedBox(height: 10.0),
                            Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: Row(children: [
                                for (final (label, v) in _txtSizes) ...[
                                  if (label != _txtSizes.first.$1)
                                    const SizedBox(width: 8.0),
                                  Expanded(
                                    child: _Press(
                                      child: GestureDetector(
                                        onTap: () => set(() => _setTextSize(v)),
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          height: 64.0,
                                          decoration: BoxDecoration(
                                            gradient: _txtScale == v
                                                ? _glossGrad(_blue)
                                                : _glossWhite,
                                            borderRadius:
                                                BorderRadius.circular(14.0),
                                            border: Border.all(
                                                color: _txtScale == v
                                                    ? _blue
                                                    : _line),
                                          ),
                                          child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                // ตัวอย่างขนาดจริง ไม่คูณ scale ปัจจุบัน
                                                Text('ก',
                                                    style: TextStyle(
                                                        fontFamily: _fontFam,
                                                        fontFamilyFallback:
                                                            _fontFb,
                                                        fontSize: 16.0 * v,
                                                        height: 1.1,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: _txtScale == v
                                                            ? Colors.white
                                                            : _inkTitle)),
                                                Text(label,
                                                    style: TextStyle(
                                                        fontFamily: _fontFam,
                                                        fontFamilyFallback:
                                                            _fontFb,
                                                        fontSize: 10.0,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: _txtScale == v
                                                            ? Colors.white
                                                            : _ink3)),
                                              ]),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ]),
                            ),
                            const SizedBox(height: 12.0),
                            Text(
                                'ตัวอย่าง: ผู้ป่วยแน่นหน้าอก 2 ชั่วโมงก่อนมา รพ.',
                                style: _t(12.0, color: _inkTitle)),
                            const SizedBox(height: 24.0),
                            // โหมดตาบอดสี: แถวสวิตช์แบบ AI Overview + ตัวอย่างสีที่จะเปลี่ยน
                            Text('สี',
                                style: _t(12.0,
                                    color: _ink2, weight: FontWeight.w600)),
                            const SizedBox(height: 10.0),
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                  16.0, 10.0, 8.0, 10.0),
                              decoration: BoxDecoration(
                                color: _panel,
                                borderRadius: BorderRadius.circular(12.0),
                                border:
                                    Border.all(color: const Color(0xFFDADCE0)),
                              ),
                              child: Row(children: [
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('โหมดตาบอดสี',
                                            style: _t(14.0,
                                                color: _inkTitle,
                                                weight: FontWeight.w600)),
                                        Text(
                                            'เปลี่ยนสีแดง เขียว และสีระดับ ESI เป็นชุดที่แยกกันได้ชัด',
                                            style: _t(12.0, color: _ink3)),
                                        const SizedBox(height: 8.0),
                                        // ตัวอย่างสี ESI 1-5 ตามโหมดปัจจุบัน
                                        Row(children: [
                                          for (final e in _Esi.values) ...[
                                            Container(
                                              width: 22.0,
                                              height: 22.0,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                  color: e.color,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          6.0)),
                                              child: Text('${e.level}',
                                                  style: _t(11.0,
                                                      color: Colors.white,
                                                      weight: FontWeight.w700)),
                                            ),
                                            const SizedBox(width: 6.0),
                                          ],
                                          const SizedBox(width: 6.0),
                                          Text('ผิดปกติ',
                                              style: _t(12.0,
                                                  color: _red,
                                                  weight: FontWeight.w700)),
                                          const SizedBox(width: 10.0),
                                          Text('ปกติ',
                                              style: _t(12.0,
                                                  color: _green,
                                                  weight: FontWeight.w700)),
                                        ]),
                                      ]),
                                ),
                                Switch(
                                  value: _cvd,
                                  activeThumbColor: Colors.white,
                                  activeTrackColor: _blue,
                                  onChanged: (v) => set(() => _setCvd(v)),
                                ),
                              ]),
                            ),
                            const SizedBox(height: 24.0),
                            // ฟอนต์: แถวละฟอนต์ (แบบรายการตั้งค่า) ชื่อ + ตัวอย่างไทย/อังกฤษ/ตัวเลข ด้วยฟอนต์นั้นจริง
                            Text('ฟอนต์',
                                style: _t(12.0,
                                    color: _ink2, weight: FontWeight.w600)),
                            const SizedBox(height: 10.0),
                            Container(
                              decoration: BoxDecoration(
                                color: _panel,
                                borderRadius: BorderRadius.circular(12.0),
                                border:
                                    Border.all(color: const Color(0xFFDADCE0)),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(children: [
                                for (final (i, (name, fam, fb))
                                    in _fontOpts.indexed) ...[
                                  if (i > 0)
                                    const Divider(
                                        height: 1.0,
                                        thickness: 1.0,
                                        color: Color(0xFFE8EAED)),
                                  InkWell(
                                    onTap: () => set(() => _setFont(fam)),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          16.0, 12.0, 12.0, 12.0),
                                      child: Row(children: [
                                        Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                // แบบหน้า Google Fonts: ชื่อเล็กสีเทา · ประโยคตัวอย่างตัวใหญ่ด้วยฟอนต์นั้น
                                                Text(name,
                                                    style: _t(12.0,
                                                        color: _ink3,
                                                        weight:
                                                            FontWeight.w500)),
                                                const SizedBox(height: 4.0),
                                                Text(
                                                    'มนุษย์ทั้งหลายเกิดมามีอิสระและเสมอภาคกันในเกียรติศักดิ์และสิทธิ',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                        fontFamily: fam,
                                                        fontFamilyFallback: fb,
                                                        fontSize:
                                                            22.0 * _txtScale,
                                                        height: 1.35,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: _inkTitle)),
                                              ]),
                                        ),
                                        AnimatedOpacity(
                                          duration:
                                              const Duration(milliseconds: 160),
                                          opacity: _fontFam == fam ? 1.0 : 0.0,
                                          child: const Icon(Icons.check_rounded,
                                              size: 22.0, color: _blue),
                                        ),
                                      ]),
                                    ),
                                  ),
                                ],
                              ]),
                            ),
                            const SizedBox(height: 24.0),
                            restoreBtn(full: false),
                          ],
                        ),
                      ),
                    );
              // โครงเดียวกับหน้าคัดกรอง: แท็บแนวตั้ง แผ่นขาวของแท็บที่เลือกต่อเข้าแผงเนื้อหา
              const tabH = 78.0,
                  tabGap = 4.0,
                  slide = Duration(milliseconds: 260);
              const tabs = [
                (
                  4,
                  Icons.person_outline_rounded,
                  Icons.person_rounded,
                  'โปรไฟล์'
                ),
                // ลายเซ็นอิเล็กทรอนิกส์ (ใช้ลงนามใบรับรองแพทย์)
                (5, Icons.draw_outlined, Icons.draw_rounded, 'ลายเซ็น'),
                (
                  0,
                  Icons.text_fields_rounded,
                  Icons.text_fields_rounded,
                  'การแสดงผล'
                ),
                (
                  2,
                  Icons.auto_awesome_outlined,
                  Icons.auto_awesome_rounded,
                  'ผู้ช่วย AI'
                ),
                (
                  1,
                  Icons.account_tree_outlined,
                  Icons.account_tree_rounded,
                  'Standing order'
                ),
                (3, Icons.info_outline_rounded, Icons.info_rounded, 'เครดิต'),
              ];
              final onIdx = tabs.indexWhere((t) => t.$1 == tab);
              // มุมเว้าตรงรอยต่อแท็บกับแผง
              Widget fillet({required bool top}) => SizedBox(
                    width: 16.0,
                    height: 16.0,
                    child: ColoredBox(
                      color: _panel,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _panelSoft,
                          borderRadius: top
                              ? const BorderRadius.only(
                                  bottomRight: Radius.circular(16.0))
                              : const BorderRadius.only(
                                  topRight: Radius.circular(16.0)),
                        ),
                      ),
                    ),
                  );
              if (phone) {
                // Standing order (ตารางแก้ชุดคำสั่ง 2 แผง) ไว้แก้บนแท็บเล็ต · มือถือแสดงเมนูที่เหลือ
                final menu = [
                  for (final t in tabs)
                    if (t.$1 != 1) t
                ];
                final now = [
                  for (final t in menu)
                    if (t.$1 == tab) t
                ];
                final list = ListView(
                  padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 24.0),
                  children: [
                    // การ์ดขาวบนพื้น EFF4F8 (กฎสีมือถือ ผู้ใช้ 2026-12-15)
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(20.0),
                      ),
                      child: Column(children: [
                        for (final (j, (i, outline, _, t)) in menu.indexed) ...[
                          if (j > 0)
                            const Divider(
                                height: 0.5,
                                thickness: 0.5,
                                indent: 60.0,
                                color: _line),
                          InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              set(() => tab = i);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12.0, vertical: 10.0),
                              child: Row(children: [
                                // ไอคอนเส้นสีดำ ไม่มีวงกลมล้อม (ผู้ใช้ 2026-12-15 "ไอคอนไม่ต้องมีวงกลมล้อม"
                                // แล้ว "เอาสีดำ outline") แบบแถวรายการในแผ่นบัญชี
                                SizedBox(
                                    width: 36.0,
                                    child: Icon(outline,
                                        size: 24.0, color: _inkTitle)),
                                const SizedBox(width: 12.0),
                                Expanded(
                                  child: Text(t,
                                      style: _t(15.0,
                                          color: _inkTitle,
                                          weight: FontWeight.w500)),
                                ),
                                const Icon(Icons.chevron_right_rounded,
                                    size: 22.0, color: _ink3),
                              ]),
                            ),
                          ),
                        ],
                      ]),
                    ),
                  ],
                );
                final body = switch (tab) {
                  0 => display,
                  2 => ai,
                  4 => profile,
                  5 => _esigSettings(set),
                  3 => credits,
                  _ => null,
                };
                return PopScope(
                  canPop: tab == -1,
                  onPopInvokedWithResult: (did, _) {
                    if (!did) set(() => tab = -1);
                  },
                  child: Material(
                    // ทุกหน้าในตั้งค่ามือถือพื้น EFF4F8 การ์ดขาว (กฎสีมือถือ ผู้ใช้ 2026-12-15)
                    color: _phBg,
                    child: SafeArea(
                      bottom: false,
                      child: Column(children: [
                        Container(
                          height: 58.0,
                          padding: const EdgeInsets.symmetric(horizontal: 14.0),
                          decoration: const BoxDecoration(
                            color: _panel,
                            border: Border(bottom: BorderSide(color: _line)),
                          ),
                          child: Row(children: [
                            _topIcon(Icons.arrow_back_rounded, false, () {
                              if (tab == -1) {
                                Navigator.pop(ctx);
                              } else {
                                set(() => tab = -1);
                              }
                            }),
                            const SizedBox(width: 12.0),
                            Expanded(
                              child: Text(
                                  now.isEmpty ? 'ตั้งค่า' : now.first.$4,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(16.0,
                                      color: _inkTitle,
                                      weight: FontWeight.w700)),
                            ),
                          ]),
                        ),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            // เต็มพื้นที่ ชิดบน (ค่าเริ่มวางกลาง = หน้าที่เนื้อหาสั้นลอยกลางจอ)
                            layoutBuilder: (cur, prev) =>
                                Stack(fit: StackFit.expand, children: [
                              ...prev,
                              if (cur != null) cur,
                            ]),
                            child: KeyedSubtree(
                              key: ValueKey('set-$tab'),
                              child: body == null
                                  ? list
                                  : SingleChildScrollView(
                                      physics: const ClampingScrollPhysics(),
                                      padding: EdgeInsets.only(
                                          bottom:
                                              MediaQuery.paddingOf(ctx).bottom +
                                                  16.0),
                                      child: Align(
                                          alignment: Alignment.topLeft,
                                          child: body),
                                    ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                );
              }
              return Material(
                color: _panelSoft,
                child: SafeArea(
                  bottom: false,
                  child: Column(children: [
                    // แถบบนเดียวกับหน้าผู้ป่วย/คัดกรอง
                    Container(
                      height: 58.0,
                      padding: const EdgeInsets.symmetric(horizontal: 14.0),
                      decoration: const BoxDecoration(
                        color: _panel,
                        border: Border(bottom: BorderSide(color: _line)),
                      ),
                      child: Row(children: [
                        _topIcon(Icons.arrow_back_rounded, false,
                            () => Navigator.pop(ctx)),
                        const SizedBox(width: 12.0),
                        Text('ตั้งค่า',
                            style: _t(16.0,
                                color: _inkTitle, weight: FontWeight.w700)),
                      ]),
                    ),
                    Expanded(
                      child: Padding(
                        padding:
                            const EdgeInsets.fromLTRB(0.0, 12.0, 12.0, 12.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              width: 124.0,
                              padding: const EdgeInsets.only(left: 8.0),
                              child: Stack(clipBehavior: Clip.none, children: [
                                AnimatedPositioned(
                                  duration: slide,
                                  curve: Curves.easeOutCubic,
                                  top: onIdx * (tabH + tabGap),
                                  left: 0.0,
                                  right: 0.0,
                                  height: tabH,
                                  child: IgnorePointer(
                                    child: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          const Positioned.fill(
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: _panel,
                                                borderRadius:
                                                    BorderRadius.horizontal(
                                                        left: Radius.circular(
                                                            16.0)),
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            right: 0.0,
                                            top: -16.0,
                                            child: AnimatedOpacity(
                                                opacity: onIdx == 0 ? 0.0 : 1.0,
                                                duration: slide,
                                                child: fillet(top: true)),
                                          ),
                                          Positioned(
                                              right: 0.0,
                                              bottom: -16.0,
                                              child: fillet(top: false)),
                                        ]),
                                  ),
                                ),
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (final (i, outline, filled, t)
                                          in tabs) ...[
                                        _Press(
                                          radius: 16.0,
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () {
                                              if (tab == i) return;
                                              HapticFeedback.selectionClick();
                                              set(() => tab = i);
                                            },
                                            child: SizedBox(
                                              height: tabH,
                                              child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                        tab == i
                                                            ? filled
                                                            : outline,
                                                        size: 26.0,
                                                        color: tab == i
                                                            ? _blue
                                                            : _ink3),
                                                    const SizedBox(height: 4.0),
                                                    AnimatedDefaultTextStyle(
                                                      duration: slide,
                                                      style: _t(10.5,
                                                          color: tab == i
                                                              ? _inkTitle
                                                              : _ink3,
                                                          weight: tab == i
                                                              ? FontWeight.w700
                                                              : FontWeight
                                                                  .w500),
                                                      child: Text(t,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          textAlign:
                                                              TextAlign.center),
                                                    ),
                                                  ]),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: tabGap),
                                      ],
                                    ]),
                              ]),
                            ),
                            Expanded(
                              child: AnimatedContainer(
                                duration: slide,
                                curve: Curves.easeOutCubic,
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: _panel,
                                  // แท็บแรกเลือกอยู่: มุมบนซ้ายต่อกับแท็บ
                                  borderRadius: BorderRadius.circular(20.0)
                                      .copyWith(
                                          topLeft: onIdx == 0
                                              ? Radius.zero
                                              : const Radius.circular(20.0)),
                                ),
                                child: switch (tab) {
                                  0 => SingleChildScrollView(
                                      child: Align(
                                          alignment: Alignment.topLeft,
                                          child: display)),
                                  2 => ai,
                                  4 => SingleChildScrollView(
                                      child: Align(
                                          alignment: Alignment.topLeft,
                                          child: profile)),
                                  5 => SingleChildScrollView(
                                      child: Align(
                                          alignment: Alignment.topLeft,
                                          child: _esigSettings(set))),
                                  3 => SingleChildScrollView(
                                      child: Align(
                                          alignment: Alignment.topLeft,
                                          child: credits)),
                                  _ => _soStructView(
                                      cur, (k) => cur = k, changed, set),
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ]),
                ),
              );
            },
          )),
    );
  }

  /// ไอคอนประจำช่วงงาน
  IconData _phaseIcon(_Phase phase) {
    switch (phase) {
      case _Phase.triage:
        return Icons.fact_check_rounded;
      case _Phase.treatment:
        return Icons.medical_services_rounded;
      case _Phase.after:
        return Icons.logout_rounded;
      case _Phase.observe:
        return Icons.visibility_rounded;
    }
  }

  /// ปุ่มหนึ่งใบในรางไอคอน
  ///
  /// ใบที่เลือกกินเต็มความกว้างราง โค้งเฉพาะด้านซ้าย ขอบขวาชนแผงพอดี
  /// ใบที่ไม่ได้เลือกเป็นสี่เหลี่ยมมุมมนลอยอยู่กลางราง
  /// ไอคอนเส้นของแท็บที่ไม่ได้เลือก (แบบรางแท็บหน้าผู้ป่วย: ไม่เลือก = เส้น · เลือก = ทึบ)
  IconData _sideOutline(IconData filled) => switch (filled) {
        Icons.dashboard_rounded => Icons.dashboard_outlined,
        Icons.fact_check_rounded => Icons.fact_check_outlined,
        Icons.medical_services_rounded => Icons.medical_services_outlined,
        Icons.visibility_rounded => Icons.visibility_outlined,
        _ => filled,
      };

  /// รางแท็บซ้ายแบบรางแท็บหน้าผู้ป่วย / หน้าส่งตรวจ: ไอคอน + ชื่อ
  /// ที่เลือก = แผ่นสีแผง (กรมท่า) เลื่อนไปหา ต่อกับแผงข้าง ๆ มีมุมเว้าบน/ล่าง
  /// [tabH] = ความสูงช่อง (ย่อลงเมื่อจอเตี้ย ให้ทุกช่อง + ปุ่มล่างพอดีราง)
  Widget _sideTabs({double tabH = 72.0}) {
    const gap = 4.0, slide = Duration(milliseconds: 260);
    // ช่องท้าย = ตัวชี้วัด (แผงซ้ายตัวชี้วัด · ฉากขวาเป็นภาพรวม)
    final tabs = <(IconData, IconData, String, _Phase?, bool)>[
      (
        Icons.dashboard_outlined,
        Icons.dashboard_rounded,
        'ภาพรวม',
        null,
        false
      ),
      for (final ph in _Phase.values)
        (_sideOutline(_phaseIcon(ph)), _phaseIcon(ph), ph.label, ph, false),
      (
        Icons.analytics_outlined,
        Icons.analytics_rounded,
        'ตัวชี้วัด',
        null,
        true
      ),
    ];
    final onIdx = _sideGoing ??
        tabs.indexWhere(
            (t) => t.$4 == _open && t.$5 == (_open == null && _kpiOpen));

    // มุมเว้าตรงรอยต่อแท็บกับแผง (สีแผงเติมมุม สีพื้นรางเจาะโค้ง)
    // วาดเฉพาะส่วนเว้าเป็น path เดียว (เดิมกล่องสีแผงซ้อนใต้กล่องโค้งสีพื้น: ขอบ anti-alias
    // ของกล่องบนเผยสีแผงเป็นเส้นบาง ๆ ตามขอบตรง เห็นชัดบนเว็บ 2026-11-27)
    Widget fillet({required bool top}) => SizedBox(
          width: 16.0,
          height: 16.0,
          child: CustomPaint(painter: _FilletPainter(top: top, color: _pBg)),
        );

    Widget item(int i) {
      final (outline, filled, label, phase, kpi) = tabs[i];
      final on = i == onIdx;
      return _Press(
        radius: 16.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            void open() {
              setState(() {
                _sideGoing = null;
                _open = phase;
                _kpiOpen = kpi;
                _detail = false;
                _zoom = null;
                // สลับเมนูซ้าย = ปิดการ์ดงานที่กางในตารางงานภาพรวม (กลับมาแล้วไม่ค้าง)
                _tlReset();
              });
              _simulateLoad(const Duration(milliseconds: 500));
            }

            // ช่วงงาน ↔ ช่วงงาน · ภาพรวม ↔ ตัวชี้วัด (ฉากขวาเดิม): เปลี่ยนทันที
            if (phase != null && _open != null) return open();
            if (phase == null && _open == null) return open();
            // เข้า/ออกภาพรวม: แผ่นแท็บเลื่อนถึงก่อน แล้วค่อยเปลี่ยนหน้า
            setState(() => _sideGoing = i);
            Future.delayed(const Duration(milliseconds: 240), () {
              if (mounted && _sideGoing == i) open();
            });
          },
          child: SizedBox(
            height: tabH,
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              // ชุดไอคอนเดียวกับแถบเมนูล่างมือถือ (ผู้ใช้ 2026-12-11 "tablet sidebar menu เปลี่ยนเป็นชุดใหม่ตาม mobile")
              // ที่เลือก = สองโทนขาว ไม่มีวง (ผู้ใช้ "ไม่เอาวงกลม และเอาไอคอนเป็นขาวแบบ 2 toner") · ไม่เลือก = สองโทนเทา
              // หลังการตรวจ = กระเป๋าแพทย์มีเครื่องหมายถูก (_NavBagCheckIcon ชิ้นเดียวกับมือถือ)
              // ตัวชี้วัด = มาตรวัดเดิม แต่แต่งสไตล์เดียวกับเพื่อน (ผู้ใช้ "ทำของตัวชี้วัดให้เหมือนเพื่อนด้วย" · "เอาไอคอนเดิม")
              SizedBox.square(
                dimension: 40.0,
                child: FittedBox(
                  child: phase == _Phase.after
                      ? _NavBagCheckIcon(on: on, white: on)
                      : kpi
                          ? _SideGaugeIcon(on: on)
                          : _McGIcon(filled,
                              size: 42.0,
                              backing: false,
                              frame: false,
                              white: on),
                ),
              ),
              const SizedBox(height: 4.0),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: slide,
                    style: _t(10.5,
                        color: on ? Colors.white : _ink3,
                        weight: on ? FontWeight.w700 : FontWeight.w500),
                    child: Text(label, maxLines: 1),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(left: 8.0),
      child: Stack(clipBehavior: Clip.none, children: [
        if (onIdx >= 0)
          AnimatedPositioned(
            duration: slide,
            curve: Curves.easeOutCubic,
            top: onIdx * (tabH + gap),
            left: 0.0,
            right: 0.0,
            height: tabH,
            child: IgnorePointer(
              child: Stack(clipBehavior: Clip.none, children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _pBg,
                      borderRadius:
                          BorderRadius.horizontal(left: Radius.circular(16.0)),
                    ),
                  ),
                ),
                // แท็บเว้นจากขอบบนแล้ว = มีมุมเว้าด้านบนทุกแท็บ (รวมแท็บแรก)
                Positioned(
                  right: 0.0,
                  top: -16.0,
                  child: fillet(top: true),
                ),
                Positioned(
                    right: 0.0, bottom: -16.0, child: fillet(top: false)),
              ]),
            ),
          ),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < tabs.length; i++) ...[
            item(i),
            if (i < tabs.length - 1) const SizedBox(height: gap),
          ],
        ]),
      ]),
    );
  }
}

/// HN ผู้ป่วยที่เปิดจากหน้าค้นหาล่าสุด (ใหม่ก่อน) · โชว์ตอนยังไม่พิมพ์
final List<String> _searchRecent = [];

/// แถวผลค้นหา: เข้าด้วยจางขึ้น + เลื่อนขึ้น 6 px ไล่ทีละแถว · พื้นแถวที่เลือกเปลี่ยนแบบนุ่ม
class _SearchRowIn extends StatelessWidget {
  const _SearchRowIn(
      {super.key,
      required this.delay,
      required this.selected,
      this.animate = true,
      required this.child});
  final int delay;
  final bool animate;
  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const step = 28, run = 220;
    final total = run + delay * step;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0.0 : 1.0, end: 1.0),
      duration: Duration(milliseconds: total),
      builder: (context, t, c) {
        final v = Curves.easeOutCubic
            .transform(((t * total - delay * step) / run).clamp(0.0, 1.0));
        return Opacity(
          opacity: v,
          child: Transform.translate(
              offset: Offset(0.0, (1.0 - v) * 6.0), child: c),
        );
      },
      child: Stack(children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFF1F3F6)
                    : const Color(0x00F1F3F6),
                borderRadius: BorderRadius.circular(12.0),
              ),
            ),
          ),
        ),
        child,
      ]),
    );
  }
}

/// ไอคอนมาตรวัดของเมนูตัวชี้วัด: ครึ่งวงแบ่ง 3 ช่วง + เข็มชี้ซ้ายบน + วงกลมเครื่องหมายถูกตรงแกน
/// วาดเป็นเส้นโค้งหนา (ไม่ใช่ขอบรอบชิ้น) อ่านง่ายที่ 24 px · [filled] = ตอนเลือก เส้นหนาขึ้นจนเป็นแผ่นทึบ
/// มุมเว้าตรงรอยต่อแท็บกับแผง: สี่เหลี่ยมลบวงกลมหนึ่งในสี่ (top = มุมเหนือแท็บ)
class _FilletPainter extends CustomPainter {
  const _FilletPainter({required this.top, required this.color});
  final bool top;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final r = Radius.circular(w);
    // top: มุมขวาล่างเติมสี เว้าโค้งเข้าหามุมซ้ายบน · bottom: กลับหัว
    final path = top
        ? (Path()
          ..moveTo(w, 0.0)
          ..lineTo(w, h)
          ..lineTo(0.0, h)
          ..arcToPoint(Offset(w, 0.0), radius: r, clockwise: false))
        : (Path()
          ..moveTo(w, h)
          ..lineTo(w, 0.0)
          ..lineTo(0.0, 0.0)
          ..arcToPoint(Offset(w, h), radius: r));
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FilletPainter old) =>
      old.top != top || old.color != color;
}

/// ไอคอนตัวชี้วัดในรางซ้าย: มาตรวัดเดิม (_GaugeGlyph) แต่งแบบ _McGIcon ให้เข้าชุดกับแท็บอื่น
/// สองโทนแบ่งแนวทแยง · ที่เลือก = สองโทนขาว · ไม่เลือก = เทา · ไม่มีวงทั้งคู่
class _SideGaugeIcon extends StatelessWidget {
  const _SideGaugeIcon({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) {
    const size = 42.0, k = size / 40.0;
    // ที่เลือก = สองโทนขาวบนแท็บกรมท่า ไม่มีวง (ผู้ใช้ 2026-12-11 "ไม่เอาวงกลม และเอาไอคอนเป็นขาวแบบ 2 toner")
    final light = on ? const Color(0xFFD3D8E4) : _g5;
    final dark = on ? Colors.white : const Color(0xFF80868B);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, light, dark, dark],
          stops: const [0.0, 0.5, 0.5, 1.0],
        ).createShader(r),
        child: CustomPaint(
          size: const Size.square(24.0 * k),
          painter: _GaugeGlyph(color: Colors.white, filled: on),
        ),
      ),
    );
  }
}

class _GaugeGlyph extends CustomPainter {
  const _GaugeGlyph({required this.color, required this.filled});
  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0);
    const c = Offset(12.0, 16.2), top = math.pi * 1.5, needle = math.pi + 0.74;
    // เส้นโค้ง: ขอบนอกคงที่ 11 · ตอนเลือกหนา 4.8 (แผ่น) ไม่เลือกหนา 3 · ช่องว่างแคบ ให้อ่านเป็นมาตรเดียวไม่ใช่เส้นประ
    final w = filled ? 4.8 : 3.0, r = 11.0 - w / 2, gap = 1.8 / r;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    final box = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(box, math.pi, needle - gap - math.pi, false, arc);
    canvas.drawArc(box, needle + gap, top - 0.8 / r - needle - gap, false, arc);
    canvas.drawArc(box, top + 0.8 / r, math.pi * 2 - top - 0.8 / r, false, arc);
    // เข็ม: จากขอบวงกลมกลางถึงขอบนอก ผ่านช่องว่างระหว่างช่วง
    final dir = Offset(math.cos(needle), math.sin(needle));
    canvas.drawLine(
        c + dir * 5.0,
        c + dir * 10.2,
        Paint()
          ..color = color
          ..strokeWidth = filled ? 2.6 : 2.4
          ..strokeCap = StrokeCap.round);
    // วงกลมกลางทึบ + เครื่องหมายถูกเจาะโปร่ง (เห็นสีพื้นแท็บ)
    const rc = 3.4;
    canvas.saveLayer(Rect.fromCircle(center: c, radius: rc + 1.0), Paint());
    canvas.drawCircle(c, rc, Paint()..color = color);
    canvas.drawPath(
        Path()
          ..moveTo(c.dx - 1.6, c.dy + 0.1)
          ..lineTo(c.dx - 0.4, c.dy + 1.3)
          ..lineTo(c.dx + 1.7, c.dy - 1.0),
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GaugeGlyph old) =>
      old.color != color || old.filled != filled;
}

/// การ์ดใบหม่อน + สวิตช์หลักของ AI (ตั้งค่า > ผู้ช่วย AI)
/// เปิด = สีชุดแชตใบหม่อนไหลออกจากตัวสวิตช์จนเต็มการ์ด ผ่านตัวใบหม่อนแล้วใบหม่อนมีสี เด้งรับ มีประกาย
/// ปิด = สีไหลกลับเข้าสวิตช์ เหลือการ์ดเทากับใบหม่อนพัก
/// (ผู้ใช้ 2026-12-25 "ตอนกดเปิดใช้ AI ผมต้องการ fill color card effect แบบเลิศ ๆ")
/// แบบเตี้ย หมวกล้นพ้นขอบบน ("เอาให้ตัวละครล้นการ์ดบนได้") ผู้เรียกเว้นที่เหนือการ์ดราว 30
class _AiHeroCard extends StatefulWidget {
  const _AiHeroCard(
      {required this.on,
      required this.wide,
      required this.height,
      required this.radius,
      required this.text,
      required this.bar});
  final bool on, wide;
  final double height, radius;
  final Widget text, bar;
  @override
  State<_AiHeroCard> createState() => _AiHeroCardState();
}

class _AiHeroCardState extends State<_AiHeroCard>
    with TickerProviderStateMixin {
  /// ระยะที่สีแผ่ไปแล้ว 0 = อยู่ในสวิตช์ · 1 = เต็มการ์ด (จังหวะเดียวคุมพื้น ตัวละคร และขอบคลื่น)
  late final AnimationController _fill = AnimationController(
      vsync: this,
      value: widget.on ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 1150),
      reverseDuration: const Duration(milliseconds: 520))
    ..addStatusListener((_) {
      if (mounted) setState(() {});
    });

  /// ใบหม่อนเด้งรับ + ประกาย (เฉพาะตอนเปิด)
  late final AnimationController _joy = AnimationController(
      vsync: this,
      value: 1.0,
      duration: Duration(milliseconds: (1500 * (1.0 + _lead)).round()));

  /// การ์ดสูง (แนวนอน): หัวอยู่ไกลสวิตช์ รอคลื่นสีไปถึงก่อนค่อยเด้งและมีประกาย (ส่วนของ 1.5 วิ)
  double get _lead => widget.wide ? 0.18 : 0.0;

  /// ที่เผื่อเหนือการ์ดให้หมวกและท่าเด้ง
  static const double _up = 56.0;

  @override
  void didUpdateWidget(_AiHeroCard old) {
    super.didUpdateWidget(old);
    if (old.on == widget.on) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _fill.value = widget.on ? 1.0 : 0.0;
    } else if (widget.on) {
      _fill.forward();
      _joy.forward(from: 0.0);
    } else {
      _joy.value = 1.0;
      _fill.reverse();
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    _joy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = widget.wide, h = widget.height;
    final figH = wide ? h - 64.0 : 256.0;
    final figTop = wide ? 92.0 : -34.0;
    return SizedBox(
      height: h,
      child: LayoutBuilder(builder: (_, c) {
        final w = c.maxWidth;
        // กลางสวิตช์ = จุดที่สีไหลออก
        final from = Offset(w - 48.0, h - 42.0);
        final figX = wide ? (w - figH / 2) / 2 : w - 20.0 - figH / 2;
        // ตัวเดียวกันสองชั้น (เทา/สี) เดินเฟรมพร้อมกัน ภาพจึงทับกันพอดีตอนคลื่นผ่าน
        Widget figure() => ClipRect(
              // จบกลางแถบสวิตช์ = ยืนหลังแถบ ขาไม่โผล่ใต้แถบ · ด้านบนไม่ตัด
              clipper: const _AiFigClip(),
              child: OverflowBox(
                alignment: Alignment.topCenter,
                minWidth: 0.0,
                minHeight: 0.0,
                maxHeight: figH,
                child: AnimatedBuilder(
                  animation: _joy,
                  builder: (_, child) {
                    final t =
                        ((_joy.value * (1.0 + _lead) - _lead - 0.13) / 0.5)
                            .clamp(0.0, 1.0);
                    final y = -figH *
                        0.075 *
                        math.exp(-4.2 * t) *
                        math.sin(2.0 * math.pi * t);
                    return Transform.translate(
                        offset: Offset(0.0, y), child: child);
                  },
                  child: TickerMode(
                      enabled: widget.on || !_fill.isDismissed,
                      child: _BmFigure(height: figH)),
                ),
              ),
            );
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFE3E8EF),
                borderRadius: BorderRadius.circular(widget.radius),
              ),
            ),
          ),
          Positioned(
            left: figX,
            width: figH / 2,
            top: figTop,
            bottom: 42.0,
            child: Offstage(
              offstage: _fill.isCompleted,
              child: ColorFiltered(
                // เทาผสมขาว ยังทึบ (ลดความทึบแล้วเห็นขอบการ์ดทะลุหมวก)
                colorFilter: const ColorFilter.matrix([
                  0.1065, 0.3575, 0.036, 0.0, 122.0, //
                  0.1065, 0.3575, 0.036, 0.0, 122.0, //
                  0.1065, 0.3575, 0.036, 0.0, 122.0, //
                  0.0, 0.0, 0.0, 1.0, 0.0,
                ]),
                child: figure(),
              ),
            ),
          ),
          Positioned(
            left: 0.0,
            right: 0.0,
            top: -_up,
            bottom: 0.0,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _fill,
                builder: (_, child) => ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (_) => _AiWave.at(_fill.value, from, h)
                      .mask(from.translate(0.0, _up)),
                  child: child,
                ),
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: _up,
                    bottom: 0.0,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(widget.radius),
                      child: Stack(children: [
                        const Positioned.fill(child: _AiMeshBg(card: true)),
                        Positioned.fill(
                          child:
                              CustomPaint(painter: _AiWavePainter(_fill, from)),
                        ),
                      ]),
                    ),
                  ),
                  Positioned(
                    left: figX,
                    width: figH / 2,
                    top: figTop + _up,
                    bottom: 42.0,
                    child: figure(),
                  ),
                ]),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _AiStarPainter(
                    _joy,
                    // กลางหัว: x 117 y 95 ในช่องภาพ 225 x 450
                    Offset(figX + figH * 0.26, figTop + figH * 0.211),
                    figH / 256.0,
                    _lead),
              ),
            ),
          ),
          Positioned(
            left: wide ? 20.0 : 16.0,
            right: wide ? 20.0 : 148.0,
            top: wide ? 22.0 : 24.0,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: const Interval(0.5, 1.0, curve: Curves.easeOut),
              switchOutCurve: const Interval(0.5, 1.0, curve: Curves.easeIn),
              layoutBuilder: (now, old) => Stack(
                  alignment: wide ? Alignment.topCenter : Alignment.topLeft,
                  children: [...old, if (now != null) now]),
              child: widget.text,
            ),
          ),
          Positioned(
              left: 12.0,
              right: 12.0,
              bottom: 12.0,
              height: 60.0,
              child: widget.bar),
        ]);
      }),
    );
  }
}

/// ตัดเฉพาะขอบล่างของใบหม่อน (อยู่หลังแถบสวิตช์)
class _AiFigClip extends CustomClipper<Rect> {
  const _AiFigClip();
  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-40.0, -60.0, size.width + 40.0, size.height);
  @override
  bool shouldReclip(_AiFigClip old) => false;
}

/// วงสีที่แผ่จากสวิตช์: รัศมีขอบนอก + ความนุ่มของขอบ
class _AiWave {
  const _AiWave(this.r, this.soft, this.f);
  final double r, soft, f;

  factory _AiWave.at(double v, Offset from, double h) {
    final f = const Cubic(0.4, 0.0, 0.2, 1.0).transform(v.clamp(0.0, 1.0));
    // มุมซ้ายบนของการ์ด (รวมหมวกที่ล้น) = จุดไกลสุด
    final far = Offset(from.dx, from.dy + 40.0).distance;
    final soft = 18.0 + 46.0 * f;
    return _AiWave(f * (far + soft), soft, f);
  }

  Shader mask(Offset c) {
    const on = Color(0xFFFFFFFF), off = Color(0x00FFFFFF);
    if (f >= 1.0 || r <= 0.5) {
      final x = f >= 1.0 ? on : off;
      return LinearGradient(colors: [x, x])
          .createShader(const Rect.fromLTWH(0.0, 0.0, 1.0, 1.0));
    }
    return RadialGradient(
        radius: 0.5,
        colors: const [on, on, off],
        stops: [0.0, math.max(0.0, 1.0 - soft / r), 1.0]).createShader(
      Rect.fromCircle(center: c, radius: r),
    );
  }
}

/// ขอบคลื่น: สีสดของชุดเดียวกันนำหน้า ลากหางจางลงเป็นสีพาสเทลของการ์ด + เส้นแสงบางที่หน้าคลื่น
class _AiWavePainter extends CustomPainter {
  _AiWavePainter(this.fill, this.from) : super(repaint: fill);
  final AnimationController fill;
  final Offset from;

  @override
  void paint(Canvas canvas, Size size) {
    final v = fill.value;
    if (v <= 0.0 || v >= 1.0) return;
    final wave = _AiWave.at(v, from, size.height);
    final front = wave.r - wave.soft * 0.45;
    if (front < 4.0) return;
    final back = fill.status == AnimationStatus.reverse;
    // เข้มตอนออกตัว ค่อย ๆ แห้งเป็นสีการ์ดก่อนถึงมุมไกล
    final a = (back ? 0.45 : 1.0) *
        (1.0 - Curves.easeInOut.transform(((v - 0.45) / 0.55).clamp(0.0, 1.0)));
    if (a <= 0.0) return;
    final box = Offset.zero & size;
    final tail = math.max(0.0, 1.0 - 220.0 / front);
    canvas.saveLayer(box, Paint()..color = Color.fromRGBO(0, 0, 0, a));
    canvas.drawRect(
        box,
        Paint()
          // แนวไล่เดียวกับสีการ์ด (_AiMeshBg card)
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF8FDD95),
                Color(0xFFFFE493),
                Color(0xFFFFC09B),
                Color(0xFF8DB9FF),
              ],
              stops: [
                0.0,
                0.32,
                0.58,
                0.92
              ]).createShader(box));
    canvas.drawRect(
        box,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = RadialGradient(radius: 0.5, colors: const [
            Color(0x00FFFFFF),
            Color(0x00FFFFFF),
            Color(0xF2FFFFFF),
            Color(0xF2FFFFFF),
          ], stops: [
            0.0,
            tail,
            0.96,
            1.0
          ]).createShader(Rect.fromCircle(center: from, radius: front)));
    canvas.restore();
    canvas.drawCircle(
        from,
        front - 3.0,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0
          ..color = Color.fromRGBO(255, 255, 255, 0.85 * a)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0));
  }

  @override
  bool shouldRepaint(_AiWavePainter old) => old.from != from;
}

/// ประกาย AI รอบหัวใบหม่อน ผุดทีละดวงตอนคลื่นสีมาถึง
class _AiStarPainter extends CustomPainter {
  _AiStarPainter(this.joy, this.head, this.k, this.lead) : super(repaint: joy);
  final Animation<double> joy;
  final Offset head;
  final double k, lead;

  /// (มุมองศาจากแนวนอน, ระยะปลายทาง, ขนาด, เริ่ม, สี)
  static const _stars = [
    (-152.0, 84.0, 8.0, 0.24, Color(0xFF2E9E5B)),
    (-38.0, 74.0, 10.0, 0.18, Color(0xFF2F6FE0)),
    (176.0, 90.0, 11.0, 0.34, Color(0xFF2F6FE0)),
    (-128.0, 70.0, 5.0, 0.40, Color(0xFF7FB2FF)),
    (-14.0, 72.0, 6.0, 0.36, Color(0xFF2E9E5B)),
    (154.0, 82.0, 6.0, 0.48, Color(0xFF6CC98C)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (joy.value >= 1.0) return;
    final now = joy.value * (1.0 + lead) - lead;
    // ตัวใหญ่ (แนวนอน): ประกายชิดหัวขึ้น ไม่เลยขอบการ์ด
    final reach = math.min(k, 1.0 + (k - 1.0) * 0.72);
    for (final (deg, far, big, start, color) in _stars) {
      final t = ((now - start) / 0.5).clamp(0.0, 1.0);
      if (t <= 0.0 || t >= 1.0) continue;
      final go = Curves.easeOutCubic.transform(t);
      final a = deg * math.pi / 180.0;
      final at = head +
          Offset(math.cos(a), math.sin(a)) * ((far - 20.0 + 20.0 * go) * reach);
      final r = big * k * math.sin(math.pi * math.pow(t, 0.7));
      final p = Path()..moveTo(0.0, -r);
      // ดาวสี่แฉกขอบเว้า ทรงเดียวกับไอคอน AI
      const q = 0.16;
      p
        ..quadraticBezierTo(r * q, -r * q, r, 0.0)
        ..quadraticBezierTo(r * q, r * q, 0.0, r)
        ..quadraticBezierTo(-r * q, r * q, -r, 0.0)
        ..quadraticBezierTo(-r * q, -r * q, 0.0, -r)
        ..close();
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate((1.0 - go) * -0.6)
        ..drawPath(p, Paint()..color = color)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_AiStarPainter old) => old.head != head || old.k != k;
}
