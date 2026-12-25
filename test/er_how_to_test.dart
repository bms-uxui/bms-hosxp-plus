import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:h_o_sx_p_plus_v5/er/er_shared/er_how_to.dart';

void main() {
  final used = ValueNotifier<int>(0);
  late StateSetter set;
  var page = 'vitals';

  Widget app({double above = 900.0}) => MaterialApp(
        home: Material(
          child: StatefulBuilder(builder: (_, s) {
            set = s;
            return page != 'vitals'
                ? const Text('other')
                : ListView(cacheExtent: 4000.0, children: [
                    SizedBox(height: above),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ErHowToButton(
                        text: 'slide',
                        used: used,
                        demo: (t) => const SizedBox(height: 56.0),
                        style: const TextStyle(),
                        link: Colors.blue,
                        child: const Text('how'),
                      ),
                    ),
                    const SizedBox(height: 900.0),
                  ]);
          }),
        ),
      );

  Future<void> leave(WidgetTester t) async {
    set(() => page = 'other');
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    expect(t.takeException(), isNull);
    expect(find.text('other'), findsOneWidget);
  }

  setUp(() {
    page = 'vitals';
    used.value = 0;
  });

  // จอแดงเมื่อสลับเมนูย่อยก่อนเลื่อนถึงการ์ด (2026-12-25)
  testWidgets('leaving before the tip was ever shown', (t) async {
    await t.pumpWidget(app());
    await t.pump(const Duration(seconds: 1));
    expect(find.text('slide'), findsNothing);
    await leave(t);
  });

  testWidgets('leaving while the tip is open', (t) async {
    await t.pumpWidget(app(above: 300.0));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('slide'), findsOneWidget);
    await leave(t);
  });

  testWidgets('opens by itself, hides under the finger, comes back', (t) async {
    Future<void> after(int ms) async {
      await t.pump(Duration(milliseconds: ms));
      await t.pump(const Duration(milliseconds: 400));
      await t.pump();
    }

    await t.pumpWidget(app(above: 300.0));
    await after(600);
    expect(find.text('slide'), findsOneWidget);
    used.value = 1;
    await after(200);
    expect(find.text('slide'), findsNothing);
    used.value = 0;
    await after(1400);
    expect(find.text('slide'), findsOneWidget);
    // เข้าใจแล้ว = ปิด ไม่กลับมาเอง · กดปุ่ม = เปิดได้อีก
    await t.tap(find.text('เข้าใจแล้ว'));
    await after(200);
    used.value = 1;
    used.value = 0;
    await after(1400);
    expect(find.text('slide'), findsNothing);
    await t.tap(find.text('how'));
    await after(300);
    expect(find.text('slide'), findsOneWidget);
    await leave(t);
  });
}
