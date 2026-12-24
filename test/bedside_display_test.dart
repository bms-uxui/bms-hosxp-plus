// ป้ายสถานะผู้ป่วยประจำเตียง: การ์ดเกินจอ = นิ่งตามแบบก่อน แล้วเลื่อนเอง · ลากเองได้ (หยุดเลื่อนเองระหว่างนั้น)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:h_o_sx_p_plus_v5/er/bedside/bedside_display.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('marquee holds, scrolls, and can be dragged', (tester) async {
    // ฟอนต์ทดสอบ (Ahem) กว้างกว่าฟอนต์จริงมาก: ข้อความล้นไม่ใช่สิ่งที่ทดสอบ
    final onErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = onErr);
    tester.view.physicalSize = const Size(1650, 750);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: BedsideDisplay())));
    final list = find.byType(Scrollable);
    double off() => tester.state<ScrollableState>(list).position.pixels;
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(seconds: 2));
    expect(off(), 0.0, reason: 'holds at the design position first');
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final auto = off();
    expect(auto, greaterThan(20.0), reason: 'marquee moves by itself');
    await tester.drag(list, const Offset(-300.0, 0.0));
    await tester.pump(const Duration(milliseconds: 16));
    final dragged = off();
    expect(dragged, greaterThan(auto + 200.0), reason: 'user can drag');
    // ไถลตามแรงปัดจนหยุด แล้วต้องนิ่งรอ (ยังไม่ครบ 3 วินาที)
    await tester.pump(const Duration(milliseconds: 600));
    final settled = off();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(off(), closeTo(settled, 0.5), reason: 'pauses after user drag');
    // ครบเวลา = เลื่อนเองต่อจากตรงนั้น
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(off(), greaterThan(settled + 10.0), reason: 'resumes marquee');
    await tester.pumpWidget(const SizedBox());
  });

  // ทางเดียวเข้าหน้าตั้งค่า = กดค้าง 3 วินาที ระหว่างกดบอกว่าจะเปิดอะไร (ผู้ใช้ 2026-12-24)
  testWidgets('holding the screen says what opens, then opens settings',
      (tester) async {
    final onErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = onErr);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: BedsideDisplay())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.text('ESI 3'), findsOneWidget);
    expect(find.byIcon(Icons.info_rounded), findsNothing);
    Future<void> after(int ms) => tester.pump(Duration(milliseconds: ms));
    // แตะสั้น = ไม่มีป้าย
    var g = await tester.startGesture(const Offset(300.0, 60.0));
    await tester.pump();
    await after(200);
    expect(find.text('เปิดหน้าตั้งค่า'), findsNothing);
    // กดค้าง = ป้ายนับถอยหลัง · ปล่อยก่อนครบ = ไม่เปิด
    await after(600);
    expect(find.text('เปิดหน้าตั้งค่า'), findsOneWidget);
    expect(find.text('กดค้างไว้อีก 3 วินาที'), findsOneWidget);
    await after(1400);
    expect(find.text('กดค้างไว้อีก 1 วินาที'), findsOneWidget);
    await g.up();
    await after(1500);
    expect(find.text('เปิดหน้าตั้งค่า'), findsNothing);
    expect(find.text('ตั้งค่า'), findsNothing);
    // ลากเกิน 48 = ยกเลิก
    g = await tester.startGesture(const Offset(300.0, 60.0));
    await tester.pump();
    await after(800);
    await g.moveBy(const Offset(0.0, 70.0));
    await after(3000);
    await g.up();
    await after(100);
    expect(find.text('ตั้งค่า'), findsNothing);
    // ครบ 3 วินาที = หน้าตั้งค่า
    g = await tester.startGesture(const Offset(300.0, 60.0));
    await tester.pump();
    await after(3050);
    await g.up();
    await tester.pump();
    await after(500);
    expect(find.text('ตั้งค่า'), findsOneWidget);
    // ลองระดับและ fast track แล้วกลับ = จอจริงเปลี่ยนตาม
    await tester.ensureVisible(find.byKey(const ValueKey('level-1')));
    await tester.tap(find.byKey(const ValueKey('level-1')));
    await tester.pump();
    await tester.ensureVisible(find.text('Stroke'));
    await tester.tap(find.text('Stroke'));
    await tester.pump();
    await tester.tap(find.text('บันทึก'));
    await tester.pump();
    await after(500);
    expect(find.text('ตั้งค่า'), findsNothing);
    expect(find.text('ESI 1'), findsOneWidget);
    expect(find.text('Stroke'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('bind screen binds a bed and confirms replacing another device',
      (tester) async {
    final onErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = onErr);
    tester.view.physicalSize = const Size(1650, 750);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // หน้าผูกเตียงเป็นแนวตั้งแบบมือถือ
    tester.view.physicalSize = const Size(390, 844);
    String? bound;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: BedsideBind(onBound: (b) => bound = b))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('เลือกเตียงก่อน'), findsOneWidget);
    await tester.tap(find.text('0S03'));
    await tester.pump();
    await tester.tap(find.text('ผูกกับเตียง 0S03'));
    await tester.pumpAndSettle();
    expect(bound, '0S03');
    // เตียงที่ผูกกับเครื่องอื่น = ถามก่อน
    await tester.tap(find.text('0S02'));
    await tester.pump();
    await tester.tap(find.text('ผูกกับเตียง 0S02'));
    await tester.pumpAndSettle();
    expect(find.text('เตียง 0S02 ผูกกับเครื่องอื่นอยู่'), findsOneWidget);
    await tester.tap(find.text('ผูกแทน'));
    await tester.pumpAndSettle();
    expect(bound, '0S02');
    // กรองเฉพาะเตียงว่าง: เหลือ 0S09 0S10
    await tester.tap(find.text('เฉพาะเตียงว่าง'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('0S01'), findsNothing);
    expect(find.text('0S09'), findsOneWidget);
    // ไม่มีเตียงว่างเลย = หน้าว่าง + ปุ่มแสดงทุกเตียง
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BedsideBind(
                key: const ValueKey('all-busy'),
                onBound: (b) => bound = b,
                beds: const [
          [BedsideBed('C1'), BedsideBed('C2')]
        ]))));
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.tap(find.text('เฉพาะเตียงว่าง'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ตอนนี้ไม่มีเตียงว่าง'), findsOneWidget);
    await tester.tap(find.text('แสดงทุกเตียง'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('C1'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('settings change and restore an ESI color', (tester) async {
    final onErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = onErr);
    addTearDown(() => bedsideEsiColors.value = const {});
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: BedsideSettings()));
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await tester.pump();
    }

    await tap(find.text('ปรับสี ESI 3 เร่งด่วน'));
    // เลือกสีฟ้าจากชุดสีสำเร็จรูปให้ ESI 3
    await tap(find.byKey(const ValueKey('preset-4280070390')));
    expect(bedsideEsiColors.value[3], const Color(0xFF1CB0F6));
    // ยังไม่กดบันทึก = ยังไม่ลงเครื่อง
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('bedside_esi_colors'), isNull);
    // คืนค่าเริ่มต้น = ถามก่อน
    await tap(find.text('คืนค่าเริ่มต้น'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(bedsideEsiColors.value.containsKey(3), isTrue);
    await tester.tap(find.text('คืนค่า'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(bedsideEsiColors.value.containsKey(3), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  // ชื่องานบรรทัดเดียว ยาวเกินกรอบ = เลื่อนวนเอง (ผู้ใช้ 2026-12-21 "max 1 line และ marquee text ถ้ายาว")
  // ฟอนต์ทดสอบกว้างตัวละ 40: "Troponin-T" 400 เกินกรอบ 378 = ต้องเลื่อน
  testWidgets('long card titles stay on one line and scroll', (tester) async {
    final onErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = onErr);
    tester.view.physicalSize = const Size(1650, 750);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: BedsideDisplay())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final title = find.text('Troponin-T').first;
    final when = find.text('สั่งเมื่อ 1 ชั่วโมง 12 นาทีที่แล้ว').first;
    expect(tester.widget<Text>(title).maxLines, 1);
    double rel() => tester.getTopLeft(title).dx - tester.getTopLeft(when).dx;
    expect(rel(), 0.0, reason: 'starts at the beginning of the title');
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(rel(), lessThan(-20.0), reason: 'title scrolls after the pause');
    await tester.pumpWidget(const SizedBox());
  });

  // แตะกองการ์ด = เปิดเป็นแฟ้มใหญ่ใบเดียว ข้างในเป็นรายการ · แตะพื้นมืด = พับกลับ (2026-12-24)
  // (ผู้ใช้ 2026-12-21 "stacked card เอากดแล้ว เอาให้มันเด้งขึ้นมาเหนือรายการอื่น ๆ แล้วแสดงเรียงกันแบบ expand ไปแนวนอน")
  testWidgets('tapping a stacked deck opens one folder with every item',
      (tester) async {
    final onErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = onErr);
    tester.view.physicalSize = const Size(1650, 750);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: BedsideDisplay())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.text('Paracetamol 500 mg'), findsNothing,
        reason: 'only the front card of the deck is built');
    // แตะที่บรรทัดเวลา: ชื่องานตัวใหญ่ในฟอนต์ทดสอบยาวเลยการ์ด
    await tester.tap(find.text('สั่งเมื่อ 48 นาทีที่แล้ว').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Paracetamol 500 mg'), findsWidgets);
    expect(find.text('Tetanus toxoid 0.5 mL IM'), findsWidgets);
    // เรียงบนลงล่างตามเวลาสั่ง · หมวดและแพทย์บอกครั้งเดียว
    expect(find.text('4 รายการ'), findsOneWidget);
    final a = tester.getTopLeft(find.text('สั่งเมื่อ 48 นาทีที่แล้ว').last).dy;
    final b = tester.getTopLeft(find.text('สั่งเมื่อ 30 นาทีที่แล้ว').last).dy;
    expect(b, greaterThan(a + 200.0));
    await tester.tapAt(const Offset(20.0, 20.0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Paracetamol 500 mg'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('user picks a layout and the bed screen follows', (tester) async {
    final onErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = onErr);
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => bedsideLayout.value = BedsideLayout.cardsBelow);
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const BedsideSettings())),
                child: const Text('open')))));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await tester.pump(const Duration(milliseconds: 200));
    }

    await tap(find.text('การ์ดด้านขวา'));
    await tester.pump(); // ภาพตัวอย่างเล่นท่าเข้าใหม่
    await tester.pump(const Duration(milliseconds: 1800));
    expect(bedsideLayout.value, BedsideLayout.cardsRight);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('bedside_layout'), isNull, reason: 'ยังไม่บันทึก');
    // ชื่อระดับท้าย ESI: ตั้งต้นปิด เปิดแล้วขึ้นในภาพตัวอย่าง และจำไว้
    addTearDown(() => bedsideEsiLabel.value = false);
    expect(find.text('ESI 3'), findsOneWidget);
    await tap(find.text('แสดงชื่อระดับต่อท้าย'));
    expect(find.text('ESI 3 เร่งด่วน'), findsOneWidget);
    // ปิดชื่อ: ชื่อ นามสกุลเหลือตัวแรก HN เหลือ 4 ตัวท้าย
    addTearDown(() => bedsideMaskName.value = false);
    expect(find.text('นายสมชาย'), findsNWidgets(2)); // ภาพตัวอย่าง + ตัวเลือก
    expect(find.text('670123469'), findsOneWidget);
    await tap(find.text('นายส*** ม***'));
    expect(find.text('นายส*** ม***'), findsNWidgets(2));
    expect(find.text('••••3469'), findsOneWidget);
    expect(find.text('670123469'), findsNothing);
    // กลับโดยไม่บันทึก = ถาม · ไม่บันทึก = ค่าเดิม
    await tester.tap(find.byTooltip('กลับ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ยังไม่ได้บันทึก'), findsOneWidget);
    await tester.tapAt(const Offset(5.0, 5.0)); // แตะนอกกล่อง = อยู่ต่อ
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(bedsideLayout.value, BedsideLayout.cardsRight);
    await tester.tap(find.text('บันทึก'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(prefs.getString('bedside_layout'), 'cardsRight');
    expect(prefs.getBool('bedside_esi_label'), true);
    expect(prefs.getBool('bedside_mask_name'), true);
    // เปิดเครื่องใหม่ = จำค่าเดิมทั้งหมด
    bedsideMaskName.value = false;
    bedsideEsiLabel.value = false;
    bedsideLayout.value = BedsideLayout.cardsBelow;
    await loadBedsideLayout();
    expect(bedsideLayout.value, BedsideLayout.cardsRight);
    expect(bedsideEsiLabel.value, true);
    expect(bedsideMaskName.value, true);

    // หน้าป้าย: การ์ดเรียงลงด้านขวา เลขเตียงอยู่ซ้าย
    tester.view.physicalSize = const Size(1650, 750);
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: BedsideDisplay())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));
    expect(tester.widget<ListView>(find.byType(ListView)).scrollDirection,
        Axis.vertical);
    expect(tester.getCenter(find.text('0S05')).dx, lessThan(825.0));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('vacant bed: hold opens settings, change bed goes to binding',
      (tester) async {
    final onErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = onErr);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: BedsideHome(bed: '0S09'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('เตียงว่าง'), findsOneWidget);
    final g = await tester.startGesture(const Offset(300.0, 200.0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 3050));
    await g.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('ตั้งค่า'), findsOneWidget);
    await tester.tap(find.text('เปลี่ยนเตียง'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('ผูกเครื่องนี้กับเตียง'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('leaving settings without saving puts the old values back',
      (tester) async {
    final onErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = onErr);
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => bedsideMaskName.value = false);
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const BedsideSettings())),
                child: const Text('open')))));
    Future<void> open() async {
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1800));
    }

    Future<void> back() async {
      await tester.tap(find.byTooltip('กลับ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    // ไม่ได้แก้อะไร = กลับได้เลย ไม่ถาม
    await open();
    await back();
    expect(find.text('ตั้งค่า'), findsNothing);
    // แก้แล้วเลือกไม่บันทึก = ค่าเดิม
    await open();
    await tester.ensureVisible(find.text('นายส*** ม***'));
    await tester.tap(find.text('นายส*** ม***'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(bedsideMaskName.value, true);
    await back();
    await tester.tap(find.text('ไม่บันทึก'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('ตั้งค่า'), findsNothing);
    expect(bedsideMaskName.value, false);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('bedside_mask_name'), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
