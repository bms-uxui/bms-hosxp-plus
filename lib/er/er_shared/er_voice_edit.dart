/// พูดเพิ่มหรือแก้คำเล่า แยกเองว่าเป็นข้อมูลใหม่หรือคำสั่งแก้ (ผู้ใช้ 2026-12-25 "ใช้ voice สั่งแก้เฉพาะจุด"
/// "ทำไมต้องแยกปุ่มเป็นปุ่มพูดแก้") · ข้อมูลใหม่ต่อท้ายตามคำที่พูด ไม่เรียบเรียง
///
/// AI ตอบได้แค่ "หาคำไหน แทนด้วยอะไร" แอปเป็นคนแก้เอง ส่วนที่ไม่ได้สั่งจึงคงเดิมทุกตัวอักษร
/// หาคำไม่พบ พบหลายที่ หรือมีตัวเลขที่ไม่ได้พูด = ไม่แก้เลย แล้วบอกเหตุผล (ไม่แก้ครึ่งเดียว ไม่เดา)
library;

import 'dart:convert';

import 'er_ai.dart';

class ErVoiceEdit {
  const ErVoiceEdit._(this.text, this.problem);

  /// ข้อความหลังแก้ (แก้ไม่ได้ = ข้อความเดิม)
  final String text;

  /// แก้ไม่ได้เพราะอะไร ข้อความสำหรับขึ้นจอ · null = แก้แล้ว
  final String? problem;

  static const String _unclear = 'ยังไม่เข้าใจว่าให้แก้ตรงไหน';
  static const String _skipped =
      'ยังไม่ได้บันทึก ถ้าเป็นอาการผู้ป่วย พูดว่า "เพิ่มว่า" นำหน้า';

  /// คำเล่าธรรมดา ไม่มีคำสั่งแก้ปน (ชื่อยา เช่น ยาแก้ปวด ไม่นับเป็นคำสั่ง)
  static bool _plain(String command) => !RegExp(
          'แก้|เปลี่ยน|ลบ|ตัดออก|เอา.*ออก|ไม่ใช่|ย้อน|^(?:ขอ)?เพิ่ม(?:ว่า|คำว่า)?')
      .hasMatch(command.replaceAll(RegExp('ยาแก้[ก-๙]*'), ''));

  /// [command] = คำสั่งที่ถอดเสียงมา เช่น "แก้ขาซ้ายเป็นขาขวา"
  /// [ask] = ตัวถาม AI (เปลี่ยนได้ตอนทดสอบ)
  static Future<ErVoiceEdit> run(String text, String command,
      {Future<String> Function(List<Map<String, String>>)? ask}) async {
    // ยังไม่มีอะไรให้แก้ = คำเล่าแรก ลงตามที่พูด ไม่ต้องรอ AI
    if (text.trim().isEmpty && _plain(command)) {
      return apply('', command, {'append': command});
    }
    try {
      final raw = await (ask ?? _ask)([
        {'role': 'system', 'content': _prompt},
        {
          'role': 'user',
          'content': jsonEncode({'ข้อความเดิม': text, 'คำสั่ง': command}),
        },
      ]);
      final j =
          jsonDecode(raw.substring(raw.indexOf('{'), raw.lastIndexOf('}') + 1));
      return apply(text, command, j as Map<String, dynamic>);
    } on ErAiOff {
      rethrow;
    } catch (_) {
      // AI ไม่ตอบหรือตอบผิดรูป: คำสั่งแบบตรงตัวยังทำได้
      // ไม่ใช่คำสั่งแก้ = คำเล่าใหม่ ต่อท้ายได้เลยแม้ AI ไม่ตอบ
      final j = _plain(command)
          ? {'ops': const [], 'append': command}
          : byRule(command);
      return j == null
          ? ErVoiceEdit._(text, _unclear)
          : apply(text, command, j);
    }
  }

  static Future<String> _ask(List<Map<String, String>> m) => ErAi.chat(m,
          part: ErAiPart.voice,
          fast: true,
          json: true,
          temperature: 0.0,
          maxTokens: 400)
      .timeout(const Duration(seconds: 12));

  static const String _prompt = '''
คุณช่วยพยาบาลบันทึกคำเล่าอาการผู้ป่วยจากเสียงพูด สิ่งที่พูดเป็นได้สองอย่าง
1. เล่าข้อมูลใหม่ = ใส่ทั้งประโยคใน append ตามคำที่พูดทุกคำ ห้ามเรียบเรียง ห้ามตัด
2. สั่งแก้ ลบ แทรก หรือพูดค่าที่ขัดกับข้อความเดิม = แก้เฉพาะจุดนั้นด้วย ops
เลือกข้อ 2 เมื่อพูดเรื่องเดียวกับที่มีอยู่แต่ค่าต่างกัน (ข้างซ้ายขวา คะแนนปวด มีหรือไม่มี) อวัยวะหรืออาการอื่นที่เพิ่มขึ้น = ข้อ 1
คำว่า ยาแก้ปวด เอายามากิน ลบ แก้ ในเรื่องเล่า ไม่ใช่คำสั่ง
คำขึ้นต้น เช่น ผู้ป่วยแจ้งว่า ญาติแจ้งว่า ผู้นำส่งแจ้งว่า และเวลาที่เริ่มเป็น เช่น มาตั้งแต่ตีสาม เป็นส่วนของคำเล่า คงไว้ทุกคำ
ตอบ JSON เท่านั้น: {"ops":[{"find":"...","replace":"..."}],"append":"","miss":""}
- find = คัดลอกจาก "ข้อความเดิม" ตรงตัวอักษร และต้องพบที่เดียว คำที่ซ้ำหลายที่ให้ยกคำข้าง ๆ มาด้วยจนเหลือที่เดียว
- แก้ = replace เป็นคำใหม่ · ลบ = replace เป็น "" · แทรก = replace เป็นคำใน find ตามด้วยคำใหม่ (หรือคำใหม่ตามด้วยคำใน find)
- find สั้นที่สุดที่ครอบคลุมจุดที่แก้ ห้ามยกทั้งประโยค ห้ามเรียบเรียงส่วนอื่นใหม่
- แก้ตัวเลข = find เป็นชื่อค่ากับตัวเลขเดิม เช่น "ปวด 7" → "ปวด 5" คงรูปแบบเดิม เช่น /10 หรือ คะแนน
- เพิ่มข้อมูลโดยไม่บอกตำแหน่ง = ใส่ใน append เฉพาะเนื้อความที่ให้เพิ่ม ไม่เอาคำว่า เพิ่ม หรือ ต่อท้าย
- สั่งหลายจุดในประโยคเดียว = หลาย ops
- ถ้าพูดว่า "ไม่ใช่ ก เป็น ข" หรือ "ก ไม่ใช่ ต้องเป็น ข" = แก้ ก เป็น ข
- ถ้าพูดว่า "ไม่ได้มี ก" หรือ "ไม่มี ก" โดยที่ข้อความเดิมบอกว่ามี ก = แก้ ก เป็น ไม่มี ก (หรือ ไม่ ก)
- ตัวถอดเสียงอาจสะกดคลาดเคลื่อน ให้เทียบคำที่ออกเสียงใกล้กันในข้อความเดิม แต่ห้ามเลือกคำที่เสียงไม่คล้ายกัน
- ข้อความเดิมเองอาจถอดเสียงผิดจนอ่านไม่รู้เรื่อง ถ้าคำสั่งพูดเรื่องเดียวกัน ให้แทนทั้งช่วงที่ผิด เช่น เดิม "ปวดเจ็บข้อแหน" สั่ง "ปวดห้าคะแนน" → find "ปวดเจ็บข้อแหน" replace "ปวด 5 คะแนน"
- ห้ามใส่ข้อมูลที่คำสั่งไม่ได้พูด
- หาจุดที่ให้แก้ไม่พบ = ops ว่าง และ miss = คำที่หาไม่พบ · พูดเรื่องอื่นที่ไม่เกี่ยวกับผู้ป่วย = ops ว่าง append ว่าง miss ว่าง
ตัวอย่าง ข้อความเดิม "ล้มมอเตอร์ไซค์ เจ็บขาซ้าย ปวด 7/10 มีไข้":
"แก้ขาซ้ายเป็นขาขวา" → {"ops":[{"find":"ขาซ้าย","replace":"ขาขวา"}],"append":"","miss":""}
"ปวดห้าคะแนน ไม่ใช่เจ็ด" → {"ops":[{"find":"ปวด 7","replace":"ปวด 5"}],"append":"","miss":""}
"ลบมีไข้ออก" → {"ops":[{"find":"มีไข้","replace":""}],"append":"","miss":""}
"ขาซ้ายบวมด้วย" → {"ops":[{"find":"เจ็บขาซ้าย","replace":"เจ็บขาซ้าย บวม"}],"append":"","miss":""}
"เพิ่มว่าแพ้ยาเพนิซิลลิน" → {"ops":[],"append":"แพ้ยาเพนิซิลลิน","miss":""}
"แก้แขนเป็นไหล่" → {"ops":[],"append":"","miss":"แขน"}
"เจ็บแขนขวาด้วย อาเจียนสองครั้ง" → {"ops":[],"append":"เจ็บแขนขวาด้วย อาเจียนสองครั้ง","miss":""}
"เอายาแก้ปวดมากินแล้วไม่ดีขึ้น" → {"ops":[],"append":"เอายาแก้ปวดมากินแล้วไม่ดีขึ้น","miss":""}
"ผู้ป่วยแจ้งว่าเวียนหัวมาตั้งแต่ตีสาม" → {"ops":[],"append":"ผู้ป่วยแจ้งว่าเวียนหัวมาตั้งแต่ตีสาม","miss":""}
"ไม่มีไข้" → {"ops":[{"find":"มีไข้","replace":"ไม่มีไข้"}],"append":"","miss":""}''';

  /// ทำตามรายการแก้ ครบทุกข้อหรือไม่ทำเลย
  static ErVoiceEdit apply(
      String text, String command, Map<String, dynamic> j) {
    ErVoiceEdit no(String why) => ErVoiceEdit._(text, why);
    // หาจุดแก้ไม่พบ แต่เป็นคำเล่าธรรมดา = เรื่องใหม่ จดตามที่พูด ข้อมูลผู้ป่วยไม่หล่น
    ErVoiceEdit lost(String why) => _plain(command)
        ? ErVoiceEdit._('$text ${command.trim()}'.trim(), null)
        : no(why);
    final cuts = <(int, int, String)>[];
    final swaps = <(String, String)>{};
    for (final o in (j['ops'] as List? ?? const [])) {
      if (o is! Map) continue;
      final find = '${o['find'] ?? ''}'.trim();
      final put = '${o['replace'] ?? ''}'.trim();
      if (find.isEmpty || find == put) continue;
      var at = _where(text, find);
      if (put.isEmpty) at = _wholeWord(text, find, command) ?? at;
      if (at.isEmpty) return lost('ไม่พบ "$find" ในคำเล่า');
      if (at.length > 1) {
        return no('มี "$find" หลายที่ พูดคำข้าง ๆ มาด้วย');
      }
      if (!_spotSpoken(find, put, command)) {
        return lost('ไม่พบคำที่ให้แก้ในคำเล่า');
      }
      if (!_numbersSpoken(find, put, command)) return no(_unclear);
      // "แก้ซ้ายเป็นขวา" ตอนมีทั้งขาซ้ายและแขนซ้าย: ไม่แก้เหมา ต้องบอกว่าข้างไหน
      final swap = _core(find, put);
      if (swap.$1.isNotEmpty &&
          !swaps.add(swap) &&
          !RegExp('ทั้ง|ทุก').hasMatch(command)) {
        return no('มี "${swap.$1}" หลายที่ พูดคำข้าง ๆ มาด้วย');
      }
      cuts.add((at.first.$1, at.first.$2, put));
    }
    var add = '${j['append'] ?? ''}'.trim();
    // ข้อมูลใหม่ = คำที่พูดจริง ไม่ใช่คำที่ AI เรียบเรียง
    String tight(String t) => t.replaceAll(RegExp(r'\s'), '');
    if (add.isNotEmpty &&
        !tight(command).contains(tight(add)) &&
        cuts.isEmpty &&
        _plain(command)) {
      add = command.trim();
    }
    if (add.isNotEmpty && !_numbersSpoken('', add, command))
      return no(_unclear);
    if (cuts.isEmpty && add.isEmpty) {
      final miss = '${j['miss'] ?? ''}'.trim();
      if (miss.isNotEmpty) return lost('ไม่พบ "$miss" ในคำเล่า');
      return no(_plain(command) ? _skipped : _unclear);
    }
    // แก้จากท้ายมาหน้า ตำแหน่งของจุดก่อนหน้าไม่เลื่อน · จุดที่ทับกัน = ไม่ชัด
    cuts.sort((a, b) => b.$1.compareTo(a.$1));
    var out = text;
    var limit = text.length + 1;
    for (final (a, b, put) in cuts) {
      if (b > limit) return no(_unclear);
      limit = a;
      var head = out.substring(0, a), tail = out.substring(b);
      // ลบแล้วเหลือช่องว่างชนกัน = เหลือช่องเดียว (เฉพาะตรงจุดที่ลบ)
      if (put.isEmpty && (head.isEmpty || head.endsWith(' '))) {
        tail = tail.trimLeft();
      }
      // ตัวเลขชนตัวหนังสือที่ตามมา = เว้นวรรคให้ ("ปวด 5" + "เจ็บขา")
      final gap = RegExp(r'\d$').hasMatch(put) &&
          !RegExp(r'\d$').hasMatch(out.substring(a, b)) &&
          RegExp('^[ก-๙]').hasMatch(tail);
      out = '$head$put${gap ? ' ' : ''}$tail';
    }
    out = out.trim();
    if (add.isNotEmpty) out = out.isEmpty ? add : '$out $add';
    if (out.isEmpty) return no('ลบทั้งหมดด้วยเสียงไม่ได้ แตะคำเล่าเพื่อลบเอง');
    if (out == text.trim()) return no(_unclear);
    return ErVoiceEdit._(out, null);
  }

  /// สั่งลบคำที่ลงท้ายด้วย "ออก" เช่น หายใจไม่ออก เลือดออก: "ออก" ถูกนับเป็นส่วนของคำสั่งลบ
  /// เหลือค้างในคำเล่า (ทดสอบด้วยเสียงจริง 2026-12-25) · ในคำเล่ามีคำเต็มที่จบตรงนั้น = ลบทั้งคำ
  static List<(int, int)>? _wholeWord(
      String text, String find, String command) {
    String tight(String t) => t.replaceAll(RegExp(r'\s'), '');
    for (final end in const ['ออก', 'ทิ้ง']) {
      if (!tight(command).contains(tight(find) + end)) continue;
      final at = [
        for (final (a, b) in _where(text, find + end))
          if (b == text.length || RegExp(r'[\s,./]').hasMatch(text[b])) (a, b)
      ];
      if (at.length == 1) return at;
    }
    return null;
  }

  /// ตำแหน่งที่พบ (เริ่ม, จบ) · ไม่พบตรงตัว = เทียบใหม่โดยไม่สนช่องว่าง
  static List<(int, int)> _where(String text, String find) {
    List<(int, int)> scan(String t, String f) {
      final out = <(int, int)>[];
      if (f.isEmpty) return out;
      for (var i = t.indexOf(f); i >= 0; i = t.indexOf(f, i + f.length)) {
        out.add((i, i + f.length));
      }
      return out;
    }

    final exact = scan(text, find);
    if (exact.isNotEmpty) return exact;
    final at = <int>[], b = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (text[i].trim().isEmpty) continue;
      at.add(i);
      b.write(text[i].toLowerCase());
    }
    return [
      for (final (s, e) in scan(
          b.toString(), find.toLowerCase().replaceAll(RegExp(r'\s'), '')))
        (at[s], at[e - 1] + 1)
    ];
  }

  /// คำที่จะถูกแก้ต้องเป็นคำที่พูดออกมา กัน AI เดาไปแก้คำอื่นเมื่อหาคำที่สั่งไม่เจอ
  /// (ทดสอบ 2026-12-25: สั่ง "แก้ท้องเป็นหลัง" ในคำเล่าที่ไม่มีคำว่าท้อง AI ไปแก้คำอื่นแทน)
  static bool _spotSpoken(String find, String put, String command) {
    // ไม่นับวรรณยุกต์และช่องว่าง: ตัวถอดเสียงมักคลาดตรงนี้ (ไข้ / ไข่ · ท้อง / ทอง)
    String plain(String t) =>
        t.toLowerCase().replaceAll(RegExp('[\\s่้๊๋็์.,]'), '');
    final c = plain(command);
    bool said(String t) {
      final f = plain(t);
      if (f.isEmpty) return true;
      if (RegExp('^(?:[\\d/\\s]|$_numberWords)+\$').hasMatch(t.trim())) {
        return c.contains(f) || RegExp('$_numberWords|\\d').hasMatch(command);
      }
      final n = f.length < 3 ? f.length : 3;
      for (var i = 0; i + n <= f.length; i++) {
        if (c.contains(f.substring(i, i + n))) return true;
      }
      return false;
    }

    // "ไม่ใช่ห้า แปด": พูดเลขเดิมออกมาแล้ว (5 หรือ ห้า) = รู้ว่าแก้ตรงไหน ถึงไม่ได้พูดคำว่าปวด
    if (_numberNamed(_core(find, put).$1, command)) return true;
    if (!said(find)) return false;
    // "แก้ ก เป็น ข" บอกคำเดิมชัด: ส่วนที่หายไปต้องเป็น ก
    if (!RegExp('(?:แก้|เปลี่ยน).+เป็น').hasMatch(command)) return true;
    return said(_core(find, put).$1);
  }

  /// ส่วนที่ต่างกันจริง (คำเดิม, คำใหม่) ตัดหัวท้ายที่เหมือนกันออก: ขาซ้าย → ขาขวา = (ซ้าย, ขวา)
  static (String, String) _core(String find, String put) {
    var a = 0;
    while (a < find.length && a < put.length && find[a] == put[a]) {
      a++;
    }
    var z = 0;
    while (z < find.length - a &&
        z < put.length - a &&
        find[find.length - 1 - z] == put[put.length - 1 - z]) {
      z++;
    }
    return (
      find.substring(a, find.length - z).trim(),
      put.substring(a, put.length - z).trim()
    );
  }

  /// [n] เป็นตัวเลข 0–10 (ตัวเลขหรือคำอ่าน) และคำสั่งพูดเลขนั้นจริง
  static bool _numberNamed(String n, String command) {
    const words = [
      'ศูนย์', 'หนึ่ง', 'สอง', 'สาม', 'สี่', 'ห้า', //
      'หก', 'เจ็ด', 'แปด', 'เก้า', 'สิบ'
    ];
    final i = int.tryParse(n) ?? words.indexOf(n);
    if (i < 0 || i > 10) return false;
    return command.contains(words[i]) ||
        RegExp('(?<!\\d)$i(?!\\d)').hasMatch(command);
  }

  static const _numberWords =
      'ศูนย์|หนึ่ง|เอ็ด|สอง|สาม|สี่|ห้า|หก|เจ็ด|แปด|เก้า|สิบ|ยี่สิบ|ร้อย|ครึ่ง';

  /// ตัวเลขใหม่ทุกตัวต้องมีในคำสั่ง (เป็นตัวเลขหรือคำอ่าน) กัน AI ใส่ค่าเอง
  static bool _numbersSpoken(String find, String put, String command) {
    final num = RegExp(r'\d+(?:\.\d+)?');
    final had = {for (final m in num.allMatches(find)) m[0]!};
    final said = {for (final m in num.allMatches(command)) m[0]!};
    final words = RegExp(_numberWords).hasMatch(command);
    return num.allMatches(put)
        .every((m) => had.contains(m[0]) || said.contains(m[0]) || words);
  }

  /// คำสั่งตรงตัว ใช้ตอน AI ไม่ตอบ: แก้ ก เป็น ข · ลบ ก (ออก) · เอา ก ออก · เพิ่ม(ว่า) ข
  static Map<String, dynamic>? byRule(String command) {
    final c = command.trim();
    // หลายคำสั่งในประโยคเดียว กฎแยกไม่ได้ ห้ามเดา
    final verbs =
        RegExp('แก้|เปลี่ยน|ลบ|เอา|เพิ่ม|ไม่ใช่').allMatches(c).length;
    if (verbs != 1 || c.contains('แล้ว')) return null;
    Map<String, dynamic> op(String f, String r) => {
          'ops': [
            {'find': f.trim(), 'replace': r.trim()}
          ]
        };
    final swap = RegExp(
            r'^(?:ขอ)?(?:แก้|เปลี่ยน)(?:คำว่า|จาก)?\s*(.+?)\s*(?:ให้)?เป็น\s*(.+)$')
        .firstMatch(c);
    if (swap != null) {
      final f = swap[1]!, r = swap[2]!;
      // "แก้ปวดเป็น 5": แทนคำว่าปวดด้วยเลขไม่ได้ ต้องให้ AI หาเลขเดิม
      // นับคำอ่านด้วย: "แก้ปวดเป็นแปด" เคยกลายเป็น "แปด 5/10"
      final digit = RegExp('\\d|$_numberWords');
      if (digit.hasMatch(r) && !digit.hasMatch(f)) return null;
      return op(f, r);
    }
    final cut =
        RegExp(r'^(?:ขอ)?(?:ลบ|ตัด|เอา)(?:คำว่า)?\s*(.+?)\s*(?:ออก|ทิ้ง)$')
                .firstMatch(c) ??
            RegExp(r'^(?:ขอ)?ลบ(?:คำว่า)?\s*(.+)$').firstMatch(c);
    if (cut != null) return op(cut[1]!, '');
    final add =
        RegExp(r'^(?:ขอ)?เพิ่ม(?:คำว่า|ว่า)?\s*(.+?)\s*(?:ต่อท้าย|ตอนท้าย)?$')
            .firstMatch(c);
    if (add != null) return {'ops': const [], 'append': add[1]};
    return null;
  }
}
