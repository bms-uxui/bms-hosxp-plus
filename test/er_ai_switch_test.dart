import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:h_o_sx_p_plus_v5/er/er_shared/er_ai.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// สวิตช์ในตั้งค่า > ผู้ช่วย AI: ปิดแล้วต้องไม่มีคำขอของบริการนั้นออกจากเครื่อง
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ต้องเป็นข้อแรก: ErAi.load อ่านค่าที่จำไว้ครั้งเดียวต่อการเปิดแอป
  test('ค่าเดิมที่เคยปิด AI Overview ไว้ ยังปิดอยู่หลังแยกบริการ', () async {
    SharedPreferences.setMockInitialValues({'er_ai_overview': false});
    await ErAi.load();
    expect(ErAi.on, isTrue);
    expect(ErAi.can(ErAiPart.overview), isFalse);
    expect(ErAi.can(ErAiPart.draft), isTrue);
    await ErAi.setPart(ErAiPart.overview, true);
    expect(ErAi.can(ErAiPart.overview), isTrue);
  });

  test('ปิดทีละบริการ: หยุดเฉพาะบริการนั้น บริการอื่นยังส่งได้', () async {
    SharedPreferences.setMockInitialValues({});
    var sent = 0;
    final client = MockClient((_) async {
      sent++;
      return http.Response(
          '{"choices":[{"message":{"content":"ok"}}],"text":"ok"}', 200);
    });
    final img = Uint8List.fromList([1, 2, 3]);
    Future<Object?> ask(ErAiPart p) => switch (p) {
          ErAiPart.voice => ErAi.transcribe(img),
          ErAiPart.scan => ErAi.vision('x', img),
          _ => ErAi.chat([
              {'role': 'user', 'content': 'x'}
            ], part: p),
        };
    await http.runWithClient(() async {
      for (final off in ErAiPart.values) {
        await ErAi.setPart(off, false);
        final p = await SharedPreferences.getInstance();
        expect(p.getStringList('er_ai_off_parts'), [off.name]);
        for (final part in ErAiPart.values) {
          final before = sent;
          if (part == off) {
            await expectLater(ask(part), throwsA(isA<ErAiOff>()));
            expect(sent, before);
          } else {
            await ask(part);
            expect(sent, before + 1);
          }
        }
        if (off == ErAiPart.voice) {
          await expectLater(ErAi.speak('x'), throwsA(isA<ErAiOff>()));
        }
        await ErAi.setPart(off, true);
      }
    }, () => client);
  });

  test('ปิด AI: ทุกบริการหยุดก่อนส่ง และจำค่าไว้ในเครื่อง', () async {
    SharedPreferences.setMockInitialValues({});
    var sent = 0;
    final client = MockClient((_) async {
      sent++;
      return http.Response(
          '{"choices":[{"message":{"content":"ok"}}],"text":"ok"}', 200);
    });
    await http.runWithClient(() async {
      await ErAi.setEnabled(false);
      final img = Uint8List.fromList([1, 2, 3]);
      final calls = <Future<Object?> Function()>[
        () => ErAi.chat([
              {'role': 'user', 'content': 'x'}
            ], part: ErAiPart.chat),
        () => ErAi.vision('x', img),
        () => ErAi.transcribe(img),
        () => ErAi.speak('x'),
      ];
      for (final call in calls) {
        await expectLater(call(), throwsA(isA<ErAiOff>()));
      }
      expect(sent, 0);
      final p = await SharedPreferences.getInstance();
      expect(p.getBool('er_ai_enabled'), isFalse);

      // เปิดกลับ = ส่งได้ตามเดิม
      await ErAi.setEnabled(true);
      expect(
          await ErAi.chat([
            {'role': 'user', 'content': 'x'}
          ], part: ErAiPart.chat),
          'ok');
      expect(sent, 1);
    }, () => client);
  });
}
