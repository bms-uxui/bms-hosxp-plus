// เว็บแยกของป้ายสถานะผู้ป่วยประจำเตียง ER (ผู้ใช้ 2026-12-21 "แยก branch และทำ url web แยกของตัวเอง")
// คอมไพล์เฉพาะหน้าป้าย (ไม่รวมแอป ER) ไฟล์เว็บเล็ก โหลดเร็วบนโทรศัพท์ที่ติดเตียง
// build: flutter build web --release -t lib/main_bedside.dart --base-href /er-bedside-display/
import 'package:flutter/material.dart';

import 'er/bedside/bedside_display.dart';

void main() => runApp(const BedsideApp());

Map<String, String> get _q => Uri.base.queryParameters;

class BedsideApp extends StatelessWidget {
  const BedsideApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ER Bedside',
        debugShowCheckedModeBanner: false,
        // จอใหญ่ (เปิดบนคอม) = ครอบในกรอบเครื่องติดเตียง 1650×720 แนวนอน กลางจอ
        builder: (context, child) => _DeviceFrame(child: child!),
        // ลิงก์ดูแต่ละแบบ: ?esi=1..5 ?ft=stroke,sepsis ?bed=0S01
        // ยังไม่ผูกเตียง = หน้าผูกเครื่องกับเตียง · ?bed=0S01 = ข้ามไปเตียงนั้น
        home: Scaffold(
          body: BedsideHome(
            esi: int.tryParse(_q['esi'] ?? ''),
            fastTracks:
                _q['ft']?.split(',').where((e) => e.isNotEmpty).toList(),
            bed: _q['bed'],
          ),
        ),
      );
}

/// กรอบเครื่องจำลองบนเว็บ (ผู้ใช้ 2026-12-21 "เอาให้มัน display wrap inside 720x1650 แต่แนวนอนนะ"):
/// จอเครื่องติดเตียง (Redmi 12C 720×1650) แนวนอน = 1650×720 จุด ย่อพอดีหน้าต่างกลางจอ
/// พื้นรอบนอกเข้ม มุมจอโค้ง · เปิดบนมือถือจริง (จอเล็ก) = ไม่ครอบ ใช้เต็มจอ
class _DeviceFrame extends StatelessWidget {
  const _DeviceFrame({required this.child});

  final Widget child;

  static const Size _screen = Size(1650.0, 720.0);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.shortestSide < 600.0 && mq.size.longestSide < 1000.0) {
      return child;
    }
    return ColoredBox(
      color: const Color(0xFF1B1D21),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: Container(
              width: _screen.width + 28.0,
              height: _screen.height + 28.0,
              padding: const EdgeInsets.all(14.0),
              decoration: BoxDecoration(
                color: const Color(0xFF050505),
                borderRadius: BorderRadius.circular(56.0),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 40.0,
                      offset: Offset(0.0, 16.0)),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(44.0),
                child: SizedBox.fromSize(
                  size: _screen,
                  child: MediaQuery(
                    data: mq.copyWith(
                      size: _screen,
                      padding: EdgeInsets.zero,
                      viewPadding: EdgeInsets.zero,
                      viewInsets: EdgeInsets.zero,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
