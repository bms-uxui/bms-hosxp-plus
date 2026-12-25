import 'package:flutter_test/flutter_test.dart';
import 'package:h_o_sx_p_plus_v5/er/er_shared/er_speech_input.dart';
import 'package:h_o_sx_p_plus_v5/er/er_shared/er_voice_edit.dart';

import 'er_speech_input_test.dart' show Capture;

const _text = 'ล้มมอเตอร์ไซค์ เจ็บขาซ้าย ปวด 7/10 แผลที่แขนซ้าย มีไข้';

Future<ErVoiceEdit> _run(String command, String reply) =>
    ErVoiceEdit.run(_text, command, ask: (_) async => reply);

void main() {
  test('changes only the spoken spot, every other character stays', () async {
    final e = await _run('แก้ขาซ้ายเป็นขาขวา',
        '{"ops":[{"find":"ขาซ้าย","replace":"ขาขวา"}],"append":"","miss":""}');
    expect(e.problem, isNull);
    expect(e.text, _text.replaceFirst('ขาซ้าย', 'ขาขวา'));
  });

  test('several spots, a removal and an addition in one command', () async {
    final e = await _run('ปวดห้า ลบมีไข้ออก เพิ่มว่าแพ้ยา',
        '{"ops":[{"find":"ปวด 7","replace":"ปวด 5"},{"find":"มีไข้","replace":""}],"append":"แพ้ยา","miss":""}');
    expect(e.text, 'ล้มมอเตอร์ไซค์ เจ็บขาซ้าย ปวด 5/10 แผลที่แขนซ้าย แพ้ยา');
  });

  test('nothing changes when a spot is missing, repeated or unclear', () async {
    for (final (say, reply, why) in [
      (
        'แก้ท้องเป็นหลัง',
        '{"ops":[{"find":"ท้อง","replace":"หลัง"}]}',
        'ไม่พบ "ท้อง"'
      ),
      (
        'แก้ซ้ายเป็นขวา',
        '{"ops":[{"find":"ซ้าย","replace":"ขวา"}]}',
        'หลายที่'
      ),
      // AI แก้เหมาทั้งขาและแขน ทั้งที่ไม่ได้บอกว่าข้างไหน
      (
        'แก้ซ้ายเป็นขวา',
        '{"ops":[{"find":"ขาซ้าย","replace":"ขาขวา"},{"find":"แขนซ้าย","replace":"แขนขวา"}]}',
        'หลายที่'
      ),
      // ข้อแรกแก้ได้ ข้อสองไม่พบ = ไม่แก้ครึ่งเดียว
      (
        'แก้ขาซ้ายเป็นขาขวา ลบท้องออก',
        '{"ops":[{"find":"ขาซ้าย","replace":"ขาขวา"},{"find":"ท้อง","replace":""}]}',
        'ไม่พบ "ท้อง"'
      ),
      ('ลบท้อง', '{"ops":[],"append":"","miss":"ท้อง"}', 'ไม่พบ "ท้อง"'),
      ('อากาศดี', '{"ops":[],"append":"","miss":""}', 'ยังไม่ได้บันทึก'),
    ]) {
      final e = await _run(say, reply);
      expect(e.text, _text, reason: say);
      expect(e.problem, contains(why), reason: say);
    }
    final both = await _run('แก้ซ้ายเป็นขวาทั้งสองที่',
        '{"ops":[{"find":"ขาซ้าย","replace":"ขาขวา"},{"find":"แขนซ้าย","replace":"แขนขวา"}]}');
    expect(both.text, _text.replaceAll('ซ้าย', 'ขวา'));
  });

  test('a removed word that itself ends with "ออก" goes completely', () async {
    Future<String> cut(String text, String say, String find) async =>
        (await ErVoiceEdit.run(text, say,
                ask: (_) async => '{"ops":[{"find":"$find","replace":""}]}'))
            .text;
    expect(await cut('มีไข้ หายใจไม่ออก', 'ลบคำว่าหายใจไม่ออก', 'หายใจไม่'),
        'มีไข้');
    expect(await cut('เลือดออก ปวดหัว', 'ลบเลือดออก', 'เลือด'), 'ปวดหัว');
    // "ออก" เป็นของคำสั่ง ไม่ใช่ของคำเล่า
    expect(await cut('มีไข้ ปวดหัว', 'ลบมีไข้ออก', 'มีไข้'), 'ปวดหัว');
    expect(await cut('ไข้ออกผื่น', 'ลบไข้ออก', 'ไข้'), 'ออกผื่น');
    // AI ไม่ตอบ: กฎตรงตัวก็ต้องลบทั้งคำ
    final e = await ErVoiceEdit.run('มีไข้ หายใจไม่ออก', 'ลบคำว่าหายใจไม่ออก',
        ask: (_) async => throw StateError('off'));
    expect(e.text, 'มีไข้');
  });

  test('a word nobody said is never touched', () async {
    // สั่งแก้คำที่ไม่มีในคำเล่า AI เดาไปแก้คำอื่น = ไม่แก้
    final a = await _run(
        'แก้ทองเป็นหลัง', '{"ops":[{"find":"แผล","replace":"หลัง"}]}');
    expect(a.text, _text);
    expect(a.problem, contains('ไม่พบ'));
    final b = await _run('แก้ปวดหัวเป็นปวดหลัง',
        '{"ops":[{"find":"เจ็บขาซ้าย ปวด","replace":"เจ็บหลัง ปวด"}]}');
    expect(b.text, _text);
    // วรรณยุกต์คลาดจากการถอดเสียง ยังแก้ได้
    final c =
        await _run('ลบมีไข่ออก', '{"ops":[{"find":"มีไข้","replace":""}]}');
    expect(c.problem, isNull);
  });

  test('a new number does not stick to the next word', () async {
    final e = await ErVoiceEdit.run('ปวดเจ็บข้อแหนมีไข้', 'ปวดห้า',
        ask: (_) async =>
            '{"ops":[{"find":"ปวดเจ็บข้อแหน","replace":"ปวด 5"}]}');
    expect(e.text, 'ปวด 5 มีไข้');
  });

  // ปุ่มเดียว พูดเพิ่มหรือแก้ (2026-12-25)
  test('new information is added in the words that were spoken', () async {
    const say = 'เวียนหัวด้วย เอายาแก้ปวดมากินแล้วไม่ดีขึ้น';
    // AI เรียบเรียงเอง = ใช้คำที่พูดจริงแทน
    final e = await _run(say,
        '{"ops":[],"append":"มีอาการเวียนศีรษะ กินยาแก้ปวดแล้วไม่ดีขึ้น","miss":""}');
    expect(e.text, '$_text $say');
    // AI ไม่ตอบ: คำเล่าธรรมดายังถูกบันทึก คำสั่งที่ไม่ชัดไม่ถูกบันทึกเป็นคำเล่า
    Future<ErVoiceEdit> off(String c) =>
        ErVoiceEdit.run(_text, c, ask: (_) async => throw StateError('off'));
    expect((await off(say)).text, '$_text $say');
    expect((await off('แก้ตรงนั้นหน่อย')).text, _text);
  });

  // สำนวนพยาบาล (2026-12-25 "ผู้ป่วยแจ้งว่า ... มาตั้งแต่ ...")
  test('what the patient reports is never dropped', () async {
    const say = 'ผู้ป่วยแจ้งว่าปวดท้องมาตั้งแต่ตีสาม';
    // คำเล่าแรก: ลงทันที ไม่ถาม AI
    final first =
        await ErVoiceEdit.run('', say, ask: (_) async => fail('ไม่ต้องถาม AI'));
    expect(first.text, say);
    // AI เข้าใจผิดว่าเป็นคำสั่งแก้แล้วหาจุดไม่พบ = จดเป็นเรื่องใหม่
    for (final reply in [
      '{"ops":[{"find":"สองวันก่อน","replace":"สองวันแล้ว"}],"append":"","miss":""}',
      '{"ops":[],"append":"","miss":"สองวัน"}',
    ]) {
      final e = await _run('เป็นมาสองวันแล้ว', reply);
      expect(e.text, '$_text เป็นมาสองวันแล้ว', reason: reply);
      expect(e.problem, isNull);
    }
  });

  test('a spoken number matches its digit and its word', () async {
    for (final (text, say, find, put, want) in [
      ('ปวด 5/10', 'ไม่ใช่ห้า แปด', 'ปวด 5', 'ปวด 8', 'ปวด 8/10'),
      ('ปวดห้าเต็มสิบ', 'แก้ปวดเป็นแปด', 'ปวดห้า', 'ปวดแปด', 'ปวดแปดเต็มสิบ'),
      ('ปวดห้าเต็มสิบ', 'ไม่ใช่ 5 เป็น 8', 'ปวดห้า', 'ปวดแปด', 'ปวดแปดเต็มสิบ'),
    ]) {
      final e = await ErVoiceEdit.run(text, say,
          ask: (_) async => '{"ops":[{"find":"$find","replace":"$put"}]}');
      expect(e.text, want, reason: say);
    }
    // AI ไม่ตอบ: กฎตรงตัวต้องไม่แทนคำว่าปวดด้วยตัวเลข
    final off = await ErVoiceEdit.run('ปวด 5/10', 'แก้ปวดเป็นแปด',
        ask: (_) async => throw StateError('off'));
    expect(off.text, 'ปวด 5/10');
    expect(off.problem, isNotNull);
  });

  test('a number nobody said is refused', () async {
    const reply = '{"ops":[{"find":"ปวด 7","replace":"ปวด 3"}]}';
    expect((await _run('ปวดน้อยลง', reply)).text, _text);
    expect((await _run('แก้ปวดเป็น 3', reply)).problem, isNull);
    expect((await _run('ปวดสามคะแนน', reply)).problem, isNull);
  });

  test('the whole text is never deleted by voice', () async {
    final e =
        await _run('ลบทั้งหมด', '{"ops":[{"find":"$_text","replace":""}]}');
    expect(e.text, _text);
    expect(e.problem, isNotNull);
  });

  test('without AI only plain, single commands still work', () async {
    Future<ErVoiceEdit> off(String c) => ErVoiceEdit.run(_text, c,
        ask: (_) async => throw StateError('offline'));
    expect((await off('แก้ขาซ้ายเป็นขาขวา')).text,
        _text.replaceFirst('ขาซ้าย', 'ขาขวา'));
    expect((await off('ลบมีไข้ออก')).text,
        'ล้มมอเตอร์ไซค์ เจ็บขาซ้าย ปวด 7/10 แผลที่แขนซ้าย');
    expect((await off('เพิ่มว่าแพ้ยา')).text, '$_text แพ้ยา');
    for (final c in [
      'แก้ปวดเป็น 5',
      'เปลี่ยนมอเตอร์ไซค์เป็นจักรยาน แล้วก็ลบมีไข้ออก',
    ]) {
      expect((await off(c)).text, _text, reason: c);
    }
  });

  test('end of a command = speech, then a short silence', () {
    final p = ErPauseDetector();
    bool feed(double level, int ms) {
      var done = false;
      for (var t = 0; t < ms; t += 100) {
        done = p.add(level, 100) || done;
      }
      return done;
    }

    expect(feed(0.06, 3000), isFalse); // เสียงห้อง
    expect(feed(0.5, 200), isFalse); // เสียงกระแทก
    expect(feed(0.06, 1500), isFalse);
    expect(p.heard, isFalse);
    expect(feed(0.5, 1200), isFalse);
    expect(p.heard, isTrue);
    expect(feed(0.06, 1000), isTrue);
  });

  test('cancel closes the microphone without transcribing', () async {
    var calls = 0;
    final input = ErSpeechInput(
        capture: Capture(),
        transcribe: (_) async {
          calls++;
          return 'x';
        });
    await input.toggle();
    expect(input.state, ErSpeechState.listening);
    await input.cancel();
    expect(input.state, ErSpeechState.idle);
    expect(calls, 0);
    // เปิดใหม่ได้ทันที
    await input.toggle();
    expect(input.state, ErSpeechState.listening);
    await input.cancel();
    input.dispose();
  });
}
