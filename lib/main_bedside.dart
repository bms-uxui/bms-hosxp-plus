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
        // ลิงก์ดูแต่ละแบบ: ?esi=1..5 ?ft=stroke,sepsis ?bed=A1
        // ยังไม่ผูกเตียง = หน้าผูกเครื่องกับเตียง · ?bed=A1 = ข้ามไปเตียงนั้น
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
