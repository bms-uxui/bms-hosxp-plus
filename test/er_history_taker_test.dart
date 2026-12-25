import 'package:flutter_test/flutter_test.dart';
import 'package:h_o_sx_p_plus_v5/er/er_shared/er_case_tables.dart';
import 'package:h_o_sx_p_plus_v5/er/er_shared/er_cases.dart';

// ผู้ซักประวัติ = บัญชีที่เข้าใช้งาน (2026-12-25)
void main() {
  test('the signed-in name is stored as the history taker', () {
    const hn = '990000001';
    List<String>? row() => erTableFor(hn, ErTab.triage)
        .rows
        .where((r) => r[1] == 'พยาบาลคัดกรอง / เวลา')
        .firstOrNull;
    // บันทึกแล้วแต่ยังไม่มีชื่อ = ไม่แสดงชื่อตัวอย่าง
    erAdded[hn] = ErAdded()..cc = 'ปวดท้อง';
    expect(row(), isNull);
    erAdded[hn]!
      ..by = 'พญ. ศิริพร กิตติวงศ์'
      ..at = '14:53';
    expect(row()![2], startsWith('พญ. ศิริพร กิตติวงศ์'));
    erAdded.remove(hn);
  });
}
