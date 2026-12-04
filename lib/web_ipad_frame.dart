import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// เว็บ: แสดงแอปในกรอบ iPad Air 11" แนวนอน (1180 x 820) ย่อให้พอดีหน้าต่าง
/// แอปข้างในเห็นขนาดจอเท่า iPad จริง layout จึงเหมือนบนเครื่อง
/// ปิดได้ด้วย ?frame=0 ต่อท้าย URL · ไม่มีผลกับแอปบนเครื่องจริง
class WebIpadFrame extends StatelessWidget {
  const WebIpadFrame({super.key, required this.child});

  final Widget child;

  static const Size screen = Size(1180.0, 820.0);
  static const double bezel = 18.0;

  /// อ่านครั้งเดียวจาก URL ตอนเปิดแอป: เปลี่ยนหน้าแล้ว query หายก็ยังปิดกรอบอยู่
  /// (หน้าเลือกอุปกรณ์ใน web/index.html เปิดแอปใน iframe ด้วย ?frame=0 · กรอบอุปกรณ์อยู่ข้างนอกแล้ว)
  static final bool enabled =
      kIsWeb && Uri.base.queryParameters['frame'] != '0';

  /// อยู่ในหน้าเลือกอุปกรณ์ (web/index.html เปิดด้วย ?shell=1): จำลอง safe area ของเครื่องจริง
  /// มือถือ (ด้านสั้น < 600) = บน 47 ล่าง 34 แบบ iPhone 16e · แท็บเล็ต = บน 24 ล่าง 20 แบบ iPad mini
  /// หน้าเว็บวาดแถบสถานะ/รอยบาก/แถบโฮมทับไว้ แอปจึงเว้นที่เหมือนบนเครื่อง (ผู้ใช้ 2026-12-03)
  static final bool _shell = kIsWeb && Uri.base.queryParameters['shell'] == '1';

  @override
  Widget build(BuildContext context) {
    // เว็บ: ไม่แสดงแถบเลื่อน (scrollbar) ทั้งแอป ให้เหมือนบนเครื่องจริง (ผู้ใช้ 2026-12-03)
    // ยังเลื่อนด้วยล้อเมาส์/แทร็กแพดได้ตามปกติ
    // ขนาดตัวอักษรของระบบ (Android "ขนาดฟอนต์" เช่น LG = 1.1) ไม่ขยายเกิน 1.0
    // layout ER ออกแบบขนาดตายตัว ตัวใหญ่ขึ้นทำให้หนา/แน่นเกิน (ผู้ใช้ 2026-12-04 ทดสอบบน LG)
    final scaled =
        MediaQuery.withClampedTextScaling(maxScaleFactor: 1.0, child: child);
    final body = kIsWeb
        ? ScrollConfiguration(
            behavior:
                ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: scaled,
          )
        : scaled;
    if (_shell) {
      final mq = MediaQuery.of(context);
      final phone = mq.size.shortestSide < 600.0;
      final safe = EdgeInsets.only(
          top: phone ? 47.0 : 24.0, bottom: phone ? 34.0 : 20.0);
      return MediaQuery(
        data: mq.copyWith(padding: safe, viewPadding: safe),
        child: body,
      );
    }
    if (!enabled) return body;
    final mq = MediaQuery.of(context);
    final device = Size(screen.width + bezel * 2, screen.height + bezel * 2);
    return ColoredBox(
      color: const Color(0xFFE6E9EE),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: Container(
              width: device.width,
              height: device.height,
              padding: const EdgeInsets.all(bezel),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1D20),
                borderRadius: BorderRadius.circular(44.0),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 40.0,
                    offset: Offset(0, 16),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26.0),
                child: MediaQuery(
                  data: mq.copyWith(
                    size: screen,
                    padding: EdgeInsets.zero,
                    viewPadding: EdgeInsets.zero,
                    viewInsets: EdgeInsets.zero,
                  ),
                  child: SizedBox.fromSize(size: screen, child: body),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
