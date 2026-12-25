import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:h_o_sx_p_plus_v5/er/er_shared/er_text_diff.dart';

void main() {
  // OUT=<folder> = เก็บภาพทีละเฟรมไว้ดู
  final out = Platform.environment['OUT'];
  const was = 'รถชน เจ็บขาขวา ปวดห้าเต็มสิบ หายใจไม่ออก';

  for (final (name, before, after) in [
    ('swap', was, 'รถชน เจ็บขาซ้าย ปวดห้าเต็มสิบ หายใจไม่ออก'),
    ('cut', was, 'รถชน เจ็บขาขวา ปวดห้าเต็มสิบ'),
    ('add', was, '$was แพ้ยาเพนิซิลลิน มีไข้มาสองวัน กินยาลดไข้แล้วไม่ดีขึ้น'),
    ('wipe', 'มีไข้', ''),
    ('first', '', 'มีไข้'),
  ]) {
    testWidgets('plays to the end: $name', (t) async {
      if (out != null) {
        await t.runAsync(() async {
          await (FontLoader('P')
                ..addFont(File('assets/fonts/IBMPlexSansThai-Bold.ttf')
                    .readAsBytes()
                    .then((x) => ByteData.view(x.buffer))))
              .load();
        });
      }
      var done = 0;
      final key = GlobalKey();
      await t.pumpWidget(MaterialApp(
        home: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: key,
              child: Container(
                color: Colors.white,
                width: 460.0,
                padding: const EdgeInsets.all(10.0),
                child: ErTextDiff(
                    before: before,
                    after: after,
                    style: const TextStyle(
                        fontSize: 20.0,
                        fontFamily: 'P',
                        height: 1.5,
                        color: Color(0xFF1F2328)),
                    onDone: () => done++),
              ),
            ),
          ),
        ),
      ));
      for (var i = 0; i < 60; i++) {
        if (out != null && (i < 14 || i > 34)) {
          await t.runAsync(() async {
            final img = await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1.5);
            final d = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$out/${name}_${'$i'.padLeft(2, '0')}.png')
                .writeAsBytesSync(d!.buffer.asUint8List());
          });
        }
        await t.pump(Duration(milliseconds: i < 14 || i > 34 ? 50 : 75));
        expect(t.takeException(), isNull);
      }
      expect(done, 1);
      // ปิดกลางทางก็ต้องไม่พัง
      await t.pumpWidget(const SizedBox());
      expect(t.takeException(), isNull);
    });
  }
}
