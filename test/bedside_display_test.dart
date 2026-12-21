// ป้ายสถานะผู้ป่วยประจำเตียง: การ์ดเกินจอ = นิ่งตามแบบก่อน แล้วเลื่อนเอง · ลากเองได้ (หยุดเลื่อนเองระหว่างนั้น)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:h_o_sx_p_plus_v5/er/bedside/bedside_display.dart';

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

  testWidgets('dev menu switches ESI level and fast track', (tester) async {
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
    // รอท่าเข้า (appear motion) จบก่อน: เฟรมแรกเริ่มนับเวลา แล้วค่อยข้ามเวลา
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.text('ESI 3 เร่งด่วน'), findsOneWidget);
    // เมนูซ่อนอยู่ เปิดด้วยการแตะค้าง 3 วินาที
    expect(find.text('1 ฉุกเฉินวิกฤต'), findsNothing);
    final g = await tester.startGesture(const Offset(400.0, 120.0));
    await tester.pump(); // เฟรมแรกเริ่มนับเวลา
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('1 ฉุกเฉินวิกฤต'), findsNothing);
    // นิ้วขยับเล็กน้อย = ยังนับต่อ (วงแหวนตามนิ้ว)
    await g.moveBy(const Offset(20.0, 10.0));
    await tester.pump(const Duration(milliseconds: 1600));
    await g.up();
    await tester.pump();
    await tester.tap(find.text('1 ฉุกเฉินวิกฤต'));
    await tester.pump();
    expect(find.text('ESI 1 ฉุกเฉินวิกฤต'), findsOneWidget);
    await tester.tap(find.text('Stroke'));
    await tester.pump();
    expect(find.text('Fast track Stroke'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('help button opens the helper menu', (tester) async {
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
    // รอท่าเข้า (appear motion) จบก่อน: เฟรมแรกเริ่มนับเวลา แล้วค่อยข้ามเวลา
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.text('1 ฉุกเฉินวิกฤต'), findsNothing);
    await tester.tap(find.byIcon(Icons.info_rounded));
    await tester.pump();
    expect(find.text('1 ฉุกเฉินวิกฤต'), findsOneWidget);
    expect(find.byIcon(Icons.info_rounded), findsNothing);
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
    await tester.tap(find.text('A3'));
    await tester.pump();
    await tester.tap(find.text('ผูกกับเตียง A3'));
    await tester.pumpAndSettle();
    expect(bound, 'A3');
    // เตียงที่ผูกกับเครื่องอื่น = ถามก่อน
    await tester.tap(find.text('A2'));
    await tester.pump();
    await tester.tap(find.text('ผูกกับเตียง A2'));
    await tester.pumpAndSettle();
    expect(find.text('เตียง A2 ผูกกับเครื่องอื่นอยู่'), findsOneWidget);
    await tester.tap(find.text('ผูกแทน'));
    await tester.pumpAndSettle();
    expect(bound, 'A2');
    // กรองเฉพาะเตียงว่าง: เหลือ B4 B5
    await tester.tap(find.text('เฉพาะเตียงว่าง'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('A1'), findsNothing);
    expect(find.text('B4'), findsOneWidget);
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

  testWidgets('color settings change an ESI color', (tester) async {
    final onErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = onErr);
    addTearDown(() => bedsideEsiColors.value = const {});
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester
        .pumpWidget(const MaterialApp(home: BedsideColorSettings(initial: 3)));
    expect(find.text('สีประจำระดับ ESI'), findsOneWidget);
    // เลือกสีฟ้าจากชุดสีสำเร็จรูปให้ ESI 3
    await tester.tap(find.byKey(const ValueKey('preset-4280070390')));
    await tester.pump();
    expect(bedsideEsiColors.value[3], const Color(0xFF1CB0F6));
    // ปุ่มคืนค่าเริ่มต้น: ถามยืนยันก่อน
    // ตัวอย่างป้ายจริงเลื่อนการ์ดตลอด = ใช้ pump ตามเวลาแทน pumpAndSettle
    await tester.tap(find.text('คืนค่าเริ่มต้น'));
    await tester.pump(const Duration(milliseconds: 400));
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

  // แตะกองการ์ด = ทุกใบเด้งขึ้นมาเรียงแนวนอนเหนือรายการอื่น · แตะพื้นมืด = เก็บกลับ
  // (ผู้ใช้ 2026-12-21 "stacked card เอากดแล้ว เอาให้มันเด้งขึ้นมาเหนือรายการอื่น ๆ แล้วแสดงเรียงกันแบบ expand ไปแนวนอน")
  testWidgets('tapping a stacked deck spreads all its cards', (tester) async {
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
    await tester.tap(find.text('0.9% NSS 1,000 mL').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Paracetamol 500 mg'), findsWidgets);
    expect(find.text('Tetanus toxoid 0.5 mL IM'), findsWidgets);
    // ใบในแถวเรียงซ้ายไปขวา ไม่ซ้อนกัน (เวลาสั่ง: NSS 48 นาที ช่อง 1 · Paracetamol 30 นาที ช่อง 3)
    final a = tester.getTopLeft(find.text('สั่งเมื่อ 48 นาทีที่แล้ว').last).dx;
    final b = tester.getTopLeft(find.text('สั่งเมื่อ 30 นาทีที่แล้ว').last).dx;
    expect(b, greaterThan(a + 600.0));
    await tester.tapAt(const Offset(20.0, 20.0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Paracetamol 500 mg'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
