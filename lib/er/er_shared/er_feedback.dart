import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// เสียง + การสั่นเมื่อกดปุ่ม ใช้ร่วมทั้งโมดูล ER
///
/// - [tap] ปุ่มทั่วไป: คลิกเบา ๆ + selectionClick
/// - [confirm] การกระทำที่บันทึก/ส่งต่อ: เสียงสองโน้ต + mediumImpact
/// - ปิดเสียงได้ด้วย [sound] (การสั่นยังอยู่) — ห้อง ER บางช่วงต้องเงียบ
class ErFeedback {
  ErFeedback._();

  /// เปิดเสียงปุ่ม
  static bool sound = true;

  static const double _volume = 0.35;
  // player ตัวเดียวต่อเสียง: กดรัว = ตัดเสียงเดิมแล้วเริ่มใหม่ ไม่ซ้อนจนดังขึ้น
  static AudioPlayer? _tapPlayer;
  static AudioPlayer? _confirmPlayer;

  static AudioPlayer _make() {
    final p = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
    // Android: SoundPool หน่วงต่ำ เหมาะกับเสียงคลิกสั้น ๆ
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      p.setPlayerMode(PlayerMode.lowLatency);
    }
    p.setVolume(_volume);
    return p;
  }

  // สร้างตอนใช้ครั้งแรก (ไม่ใช้ธง ready: hot reload ไม่ล้าง static เดิม)
  static AudioPlayer get _tapP => _tapPlayer ??= _make();
  static AudioPlayer get _confirmP => _confirmPlayer ??= _make();

  static Future<void> _play(AudioPlayer p, String file) async {
    try {
      await p.stop();
      await p.play(AssetSource('audios/$file'), volume: _volume);
    } catch (e) {
      debugPrint('ErFeedback เล่นเสียงไม่ได้: $e');
    }
  }

  // เสียงพูด (TTS) จากไบต์ MP3: เขียนไฟล์ชั่วคราวแล้วเล่น · เล่นใหม่ = ตัดเสียงเดิม
  // ใช้กับเมนู "ฟังเสียง" ตอนเลือกข้อความ (ผู้ใช้ 2026-12-14)
  static AudioPlayer? _ttsPlayer;
  static Future<void> playMp3(Uint8List mp3) async {
    try {
      final p = _ttsPlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await p.stop();
      final f = File(
          '${Directory.systemTemp.path}/er_tts_${DateTime.now().microsecondsSinceEpoch}.mp3');
      await f.writeAsBytes(mp3);
      await p.play(DeviceFileSource(f.path), volume: 1.0);
    } catch (e) {
      debugPrint('ErFeedback เล่นเสียงพูดไม่ได้: $e');
    }
  }

  /// เล่นแล้วรอจนจบ (หรือถูกหยุด) · ใช้กับแถบเสียงที่ต้องรู้ว่าเล่นจบเมื่อไร
  static Future<void> playMp3Wait(Uint8List mp3) async {
    try {
      final p = _ttsPlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await p.stop();
      final f = File(
          '${Directory.systemTemp.path}/er_tts_${DateTime.now().microsecondsSinceEpoch}.mp3');
      await f.writeAsBytes(mp3);
      final done = p.onPlayerStateChanged
          .firstWhere(
              (st) => st == PlayerState.completed || st == PlayerState.stopped)
          .timeout(const Duration(minutes: 3));
      await p.play(DeviceFileSource(f.path), volume: 1.0);
      await done;
    } catch (e) {
      debugPrint('ErFeedback เล่นเสียงพูดไม่ได้: $e');
    }
  }

  static Future<void> stopMp3() async {
    try {
      await _ttsPlayer?.stop();
    } catch (_) {}
  }

  static DateTime _last = DateTime(0);

  static void tap() {
    // ปุ่มซ้อนกัน (เช่น _Press ครอบ InkWell) หรือดักหลายชั้น: เล่นครั้งเดียว
    final now = DateTime.now();
    if (now.difference(_last).inMilliseconds < 90) return;
    _last = now;
    HapticFeedback.selectionClick();
    if (!sound) return;
    // iOS: เสียงคลิกของระบบ (เสียงเดียวกับตอนกดค้างให้ tooltip ขึ้น)
    // ระบบอื่นไม่มีเสียงคลิกของระบบ ใช้ไฟล์เสียงเดิม
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      SystemSound.play(SystemSoundType.click);
      return;
    }
    _play(_tapP, 'ui_tap.wav');
  }

  static AudioPlayer? _painPlayer;
  static AudioPlayer get _painP => _painPlayer ??= _make();

  /// ระดับปวด 0–10: เสียงตามความรู้สึก (สูงใส → ต่ำหนาหยาบ) · สั่นแรงขึ้นตามระดับ
  /// ลากผ่านทีละขั้นเล่นทุกขั้น (ไม่กันเสียงซ้อนแบบ [tap]) player เดียวตัดเสียงเดิม
  static void pain(int level) {
    final lv = level.clamp(0, 10);
    if (lv >= 7) {
      HapticFeedback.mediumImpact();
    } else if (lv >= 4) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    if (!sound) return;
    _play(_painP, 'pain_$lv.wav');
  }

  static void confirm() {
    // กดปุ่มยืนยัน: ใช้เสียงยืนยันแทนเสียงคลิก (ตัดคลิกที่เพิ่งเล่น/กันคลิกที่ตามมา)
    _last = DateTime.now();
    HapticFeedback.mediumImpact();
    if (!sound) return;
    _tapPlayer?.stop();
    _play(_confirmP, 'ui_confirm.wav');
  }
}
