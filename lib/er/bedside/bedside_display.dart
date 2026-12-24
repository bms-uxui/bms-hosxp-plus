// ป้ายสถานะผู้ป่วยประจำเตียง ER (Digital Bedside Status)
// แบบจาก Figma HOSXP-V6-ER node 1926:3 (ผู้ใช้ 2026-12-21 "เอาแบบนี้นะ" แทน 1939:483)
// จอแนวนอน (Redmi 12C ตะแคง) · บนซ้าย = ผู้ป่วย (ชื่อไม่มีนามสกุล ESI เตียง อายุ)
// บนขวา = ระดับความเร่งด่วนตัวใหญ่ + ปุ่ม "อื่น ๆ" · ล่าง = การ์ดกิจกรรมเรียงแนวนอน
// การ์ดเกินจอ = เลื่อนวนไปทางซ้ายเอง ("วิ่ง หากเยอะ" จากโจทย์เดิม)
// วาดบนผืน 1650×750 ตามแบบ แล้วย่อ/ขยายพอดีจอ (สัดส่วนเดิม ไม่บิด)
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show ValueListenable, listEquals, mapEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../er_shared/er_fast_track.dart';

part 'bedside_bind.dart';
part 'bedside_colors.dart';
part 'bedside_layout.dart';
part 'bedside_settings.dart';

/// ข้อมูลผู้ป่วยบนป้าย (ค่าตัวอย่างตามแบบ Figma)
class BedsidePatient {
  const BedsidePatient({
    required this.prefix,
    required this.firstName,
    this.lastName = '',
    required this.hn,
    required this.qn,
    required this.esi,
    required this.bed,
    required this.age,
    required this.activities,
    this.fastTracks = const [],
  });

  /// คำนำหน้าชื่อ (ผู้ใช้ 2026-12-21 "ใส่คำนำหน้าชื่อด้วย") · แสดงติดชื่อแบบแอปหลัก
  final String prefix;
  final String firstName;

  /// นามสกุล: ใช้เฉพาะตอนปิดชื่อ (น*** ส***) แบบชื่อจริงไม่แสดงนามสกุล
  final String lastName;
  final String hn;

  /// เลขคิว 4 หลัก (ผู้ใช้ 2026-12-21 "สี่หลัก") เช่น 0005
  final String qn;
  final int esi;
  final String bed;
  final String age;
  final List<BedsideActivity> activities;

  /// fast track ที่เปิดอยู่ (id ตาม master data er_fast_track.dart: stroke stemi sepsis trauma head)
  final List<String> fastTracks;

  /// ผู้ป่วยคนเดิมที่เตียงอื่น (ตัวอย่าง: เครื่องผูกเตียงไหน ป้ายก็ขึ้นเลขเตียงนั้น)
  BedsidePatient withBed(String b) => BedsidePatient(
        prefix: prefix,
        firstName: firstName,
        lastName: lastName,
        hn: hn,
        qn: qn,
        esi: esi,
        bed: b,
        age: age,
        activities: activities,
        fastTracks: fastTracks,
      );
}

/// กิจกรรมหนึ่งรายการ (การ์ดล่าง)
class BedsideActivity {
  const BedsideActivity({
    required this.title,
    required this.when,
    required this.doctor,
    required this.type,
    this.status,
    this.steps = const [],
  });

  /// ประเภทงาน ชุดเดียวกับหมวดในใบคำสั่งแพทย์ของแอปหลัก (_soCatArt)
  /// Medication · Lab · X-ray · Procedure · อื่น ๆ
  final String type;

  final String title;
  final String when;
  final String doctor;

  /// สถานะ (ผู้ใช้ 2026-12-21): Lab / X-Ray = สั่งแล้ว รอรับ รายงานผลแล้ว
  /// หัตถการ = ยังไม่ทำ ทำแล้ว · null = ไม่มีสถานะ (เช่น ให้สารน้ำ)
  final String? status;

  /// เสร็จแล้ว = ป้ายบนไอคอนเป็นเครื่องหมายถูก แทนนาฬิกาทราย
  bool get done => status == 'รายงานผลแล้ว' || status == 'ทำแล้ว';

  /// ไทม์ไลน์ของงาน (ขั้นที่ผ่านมาแล้ว พร้อมเวลา) วนแสดงบนหูแฟ้ม
  /// (ผู้ใช้ 2026-12-21 "ทำ timeline text วนไปเรื่อย ๆ เหมือน timestamp" เลือก "วนทุกขั้นพร้อมเวลา")
  final List<BedsideStep> steps;
}

/// ขั้นหนึ่งในไทม์ไลน์งาน: ชื่อสถานะ + กี่นาทีที่แล้ว (ตัวอย่างคิดเวลาจากเวลาปัจจุบัน)
class BedsideStep {
  const BedsideStep(this.label, this.minAgo);

  final String label;
  final int minAgo;
}

/// ค่าตัวอย่างตามแบบ Figma 1926:3 (ยังไม่ต่อข้อมูลจริง)
/// ชื่องานตัวอย่าง = ชื่อคำสั่งที่มีอยู่แล้วในแอปหลัก (ผู้ใช้ 2026-12-21 "ใส่เป็นชื่อ mock up สมจริงตาม task type")
/// เวลาสั่งต่างกัน เรียงจากสั่งก่อน → หลัง (ผู้ใช้ "สั่งเมื่อเอาเวลาไม่เท่ากัน และให้แสดงจากอดีตขึ้นก่อน")
/// แพทย์ผู้สั่ง = แพทย์คนเดียวกับผู้ใช้ตัวอย่างในแอปหลัก (ErSession) ผู้ใช้ 2026-12-21
const BedsidePatient kBedsideSample = BedsidePatient(
  prefix: 'นาย',
  firstName: 'สมชาย',
  lastName: 'มั่นคง',
  hn: '670123469',
  qn: '0005',
  esi: 3,
  bed: '0S05',
  age: 'อายุ 40 ปี 2 วัน 3 เดือน',
  activities: [
    BedsideActivity(
        title: 'Troponin-T',
        type: 'Lab',
        status: 'รายงานผลแล้ว',
        steps: [
          BedsideStep('สั่งแล้ว', 72),
          BedsideStep('รอรับ', 61),
          BedsideStep('รายงานผลแล้ว', 12)
        ],
        when: 'สั่งเมื่อ 1 ชั่วโมง 12 นาทีที่แล้ว',
        doctor: 'นพ. ธีรภัทร อมรเลิศ'),
    BedsideActivity(
        title: 'ล้างแผล',
        type: 'Procedure',
        status: 'ทำแล้ว',
        steps: [BedsideStep('สั่งแล้ว', 55), BedsideStep('ทำแล้ว', 31)],
        when: 'สั่งเมื่อ 55 นาทีที่แล้ว',
        doctor: 'นพ. ธีรภัทร อมรเลิศ'),
    BedsideActivity(
        title: '0.9% NSS 1,000 mL',
        type: 'Medication',
        steps: [BedsideStep('สั่งแล้ว', 48)],
        when: 'สั่งเมื่อ 48 นาทีที่แล้ว',
        doctor: 'นพ. ธีรภัทร อมรเลิศ'),
    // ยาหลายรายการ = กองการ์ดยาใบเดียว (ชื่อยาจากคำสั่งที่มีในแอปหลัก)
    BedsideActivity(
        title: 'Ondansetron 4 mg IV',
        type: 'Medication',
        steps: [BedsideStep('สั่งแล้ว', 45)],
        when: 'สั่งเมื่อ 45 นาทีที่แล้ว',
        doctor: 'นพ. ธีรภัทร อมรเลิศ'),
    BedsideActivity(
        title: 'Paracetamol 500 mg',
        type: 'Medication',
        steps: [BedsideStep('สั่งแล้ว', 30)],
        when: 'สั่งเมื่อ 30 นาทีที่แล้ว',
        doctor: 'นพ. ธีรภัทร อมรเลิศ'),
    BedsideActivity(
        title: 'Tetanus toxoid 0.5 mL IM',
        type: 'Medication',
        steps: [BedsideStep('สั่งแล้ว', 9)],
        when: 'สั่งเมื่อ 9 นาทีที่แล้ว',
        doctor: 'นพ. ธีรภัทร อมรเลิศ'),
    BedsideActivity(
        title: 'CBC, BUN, Cr',
        type: 'Lab',
        status: 'รอรับ',
        steps: [BedsideStep('สั่งแล้ว', 36), BedsideStep('รอรับ', 20)],
        when: 'สั่งเมื่อ 36 นาทีที่แล้ว',
        doctor: 'นพ. ธีรภัทร อมรเลิศ'),
    BedsideActivity(
        title: 'Chest X-ray',
        type: 'X-ray',
        status: 'สั่งแล้ว',
        steps: [BedsideStep('สั่งแล้ว', 24)],
        when: 'สั่งเมื่อ 24 นาทีที่แล้ว',
        doctor: 'นพ. ธีรภัทร อมรเลิศ'),
    BedsideActivity(
        title: 'เย็บแผล (Suture)',
        type: 'Procedure',
        status: 'ยังไม่ทำ',
        steps: [BedsideStep('สั่งแล้ว', 9)],
        when: 'สั่งเมื่อ 9 นาทีที่แล้ว',
        doctor: 'นพ. ธีรภัทร อมรเลิศ'),
  ],
);

/// หมวด "ลองดูบนจอ" ในหน้าตั้งค่า: ระดับ ESI fast track เตียงว่าง
/// (ผู้ใช้ 2026-12-21 "dev debug menu ไว้ดูแต่ละ esi level") · ช่วงออกแบบเปิดไว้ทั้งแอปและเว็บ · ใช้งานจริงตั้งเป็น false
const bool kBedsideDevMenu = true;

// สี fast track ชุดเดียวกับแอปหลัก (overview_bento.dart _ftRed)
const Color _kFtRed = Color(0xFFD93025);

// ขนาดผืนตามแบบ
const double _kW = 1650.0;
const double _kH = 750.0;

// ขอบขวาของข้อความระดับตัวใหญ่ = ขอบขวาปุ่ม "อื่น ๆ" ในแบบ (1650 − 1552) · ปุ่มเอาออกแล้ว (ผู้ใช้ 2026-12-21)
const double _kRight = 98.0;

// ข้อความระดับตัวใหญ่: ขนาดตามแบบ + ระยะเผื่อสระบน/ล่าง (กรอบไล่จาง)
const double _kBig = 237.0;
// บน 0.5 เท่าขนาด: หัว "ไ" สูงเกิน 0.3 เคยหลุดกรอบไล่จางเป็นสีดำ (ESI 5)
const double _kPadT = 0.5 * _kBig;
const double _kPadB = 0.4 * _kBig;
const double _kBox = _kPadT + _kBig + _kPadB;

// สีตามแบบ
// เทาตัวรอง: แบบใช้ #7F7F7F (4.0:1 บนขาว ไม่ผ่าน WCAG AA 4.5:1) → #5F6368 (6.05:1)
const Color _kGrey = Color(0xFF5F6368);

// การ์ดงานที่เสร็จแล้ว: พื้นเขียว + ตัวขาว / ตัวรองขาว 90% (≥ 4.5:1 บนเขียว)
const Color _kDone = Color(0xFF1B7034);

/// รูปประกอบประเภทงานบนการ์ด: กรอบ 205 ชิดขวา ล้นขอบบน 24
/// (ผู้ใช้ 2026-12-21 "ลดขนาดรูปประกอบลง" จาก 250 / ล้น 32)
/// 2026-12-24 "ลดขนาด task type illustration ลง" 205 → 156 ป้ายสถานะ 72 → 58
const double _kArtBox = 156.0, _kArtRight = 20.0, _kArtTop = -14.0;
const double _kBadge = 58.0;

/// ป้ายไอคอนสไตล์ Duolingo: HN และป้ายเตียง = ฟ้า (ตัวขาวหนา 22 บนพื้นได้ ≥ 3:1 ตัวใหญ่)
/// ไม่ใช้แดง ส้ม เหลือง เขียว ที่อ่านเป็นระดับความเร่งด่วน
const Color _kDuoBlue = Color(0xFF1899D6), _kDuoBlueDeep = Color(0xFF1270A0);

/// สถานะรอ (รอรับ) = ฟ้า (ผู้ใช้ 2026-12-21 "รอสีฟ้า") 4.5:1 บนขาว
const Color _kWait = Color(0xFF1A73E8);

/// สีประจำสถานะ (ใช้ร่วมวงล้อไทม์ไลน์ + ป้ายห้อยบนรูป): สั่งแล้ว = ดำ · รอรับ = ฟ้า · เสร็จ = เขียว
Color _stColor(String l) => switch (l) {
      'รอรับ' || 'ยังไม่ทำ' => _kWait,
      'รายงานผลแล้ว' || 'ทำแล้ว' => _kDone,
      _ => const Color(0xFF202124),
    };

/// ไอคอนประจำสถานะ (ผู้ใช้ 2026-12-21 "ใส่ icon ประจำสถานะด้วย")
/// สั่งแล้ว = ใบสั่ง · รอรับ / ยังไม่ทำ = นาฬิกาทราย · รายงานผลแล้ว / ทำแล้ว = ถูก
IconData _stIcon(String l) => switch (l) {
      'สั่งแล้ว' => Icons.assignment_rounded,
      'รอรับ' || 'ยังไม่ทำ' => Icons.hourglass_top_rounded,
      // ขั้นสุดท้าย (เสร็จ) = เครื่องหมายถูกเหมือนกันหมด (ผู้ใช้ 2026-12-21)
      'รายงานผลแล้ว' || 'ทำแล้ว' => Icons.check_rounded,
      _ => Icons.circle,
    };

/// แถวบน (HN/เตียง + บัตรคิว) และขอบบนการ์ด เลื่อนจากแบบ (64 / 260) เป็น 32 / 374
/// ให้บรรทัดอายุจบก่อนรูปงานที่ล้นขอบการ์ดขึ้นมา 32 (รูปยาเคยทับบรรทัดอายุ)
const double _kTopRow = 32.0;

/// ทุกชิ้นในแถวบน (HN คิว fast track สายรัด ESI) สูงเท่ากัน รวมขอบล่างหนา [_kLip]
/// (ผู้ใช้ 2026-12-24 "fast track มันเล็กกว่าเพื่อน")
const double _kRowH = 66.0, _kLip = 5.0;
const double _kCardTop = 374.0;

/// การ์ดงานย่อลงให้ชื่อและ HN เด่นกว่า (ผู้ใช้ 2026-12-24 "ปรับให้ card task เล็กลงและ focus name, hn")
/// วาดขนาดเดิมแล้วย่อทั้งใบ
const double _kCardK = 0.8;

/// รูปแบบการ์ดด้านขวา: การ์ดแนวกว้าง 654×224 (ก่อนย่อ) ขอบขวา x 1586 ห่างขอบบน/ล่าง 64
const double _kWideW = 654.0, _kWideH = 224.0, _kWideTextX = 188.0;
const double _kRightX = 1586.0 - _kWideW * _kCardK, _kRightTop = 64.0;

const Color _kOnDone = Color(0xE6FFFFFF);

/// ชุดสีและคำของแต่ละระดับ ESI (ผู้ใช้ 2026-12-21 ภาพแถบสี 5 ระดับ + คำ)
/// สี 1, 2, 4, 5 ประมาณจากภาพที่ผู้ใช้ส่ง · ระดับ 3 = #FFBC00 ตามแบบ Figma 1926:3
/// ink = สีเข้มของข้อความตัวใหญ่ = สีระดับผสมดำ 65% (สูตรเดียวกับ #594000 ในแบบ)
class _EsiTone {
  const _EsiTone(this.color, this.label);
  final Color color;
  final String label;
  Color get ink => Color.lerp(color, Colors.black, 0.65)!;

  /// ตัวหนังสือบนพื้นสีระดับเต็มจอ = ขาวทุกระดับ (ผู้ใช้ 2026-12-21 "text ขาว" บนพื้น ESI 2
  /// และ 2026-12-24 "text ขาวสิ" บนพื้น ESI 3 หลังลองตัวเข้ม) อย่าเลือกตัวเข้มให้เองอีก
  Color get on => Colors.white;

  /// เงาบางใต้ตัวหนังสือขาวบนพื้นสี เหมือนกันทุกระดับ (ผู้ใช้ 2026-12-24 "ทำไมมี drop shadow
  /// แค่ esi 3" เดิมมีเฉพาะพื้นที่ขาวอ่านไม่ถึง 3:1) · [k] = ขยายตามขนาดตัว
  List<Shadow> onShadow([double k = 1.0]) => [
        Shadow(
            color: ink.withValues(alpha: 0.55),
            blurRadius: 6.0 * k,
            offset: Offset(0.0, 2.0 * k)),
      ];

  /// ชุดสีเตียงหลังเลขเตียงบนพื้นนี้ · สีตั้งต้นจูนมือทีละระดับ ([_kBedPaints])
  /// สีที่ผู้ใช้ตั้งเอง = คำนวณตามหลักเดียวกัน
  _BedPaint get bed => _kBedPaints[color.toARGB32()] ?? _BedPaint.on(color);

  /// ตัวหนังสือสีระดับบนพื้นขาว (notch): สีระดับเองถ้าเข้มพอ (≥ 4.5:1) ไม่งั้น ink
  Color get onWhite => _contrastOnWhiteText(color) >= 4.5 ? color : ink;
}

/// สี 4 ส่วนของเตียง 3D หลังเลขเตียง: โครง ที่นอน เงา แสง
/// (ผู้ใช้ 2026-12-24 "tune สีให้มันดูดีในแต่ละ bg แยกไปเลย ไม่ต้องใช้สีเดียวกัน")
class _BedPaint {
  const _BedPaint(this.frame, this.mattress, this.shade, this.light);

  /// โครงกับที่นอนคนละเฉดแต่ตระกูลเดียวกับพื้น · พื้นเข้ม = เตียงสว่างกว่าพื้น
  /// พื้นสว่าง = ที่นอนเข้มกว่าพื้นเพื่อดันเลขขาว · เงาไม่ผสมดำ (หม่น)
  factory _BedPaint.on(Color bg) {
    final base = HSLColor.fromColor(bg);
    final from = bg.computeLuminance() + 0.05;
    // เลื่อนเฉดเข้าหาสีข้างเคียงที่ยังสด: เหลืองไปส้ม เขียวไปน้ำทะเล น้ำเงินไปฟ้า
    // แดงไปกุหลาบ (ไปทางส้มแล้วออกน้ำตาล)
    final side = base.hue >= 70.0 && base.hue < 200.0 ? 18.0 : -12.0;
    final hue = (base.hue + side) % 360.0;
    Color tone(HSLColor h, double ratio) {
      final up = ratio > 1.0;
      var c = up ? h.withSaturation(h.saturation.clamp(0.0, 0.75)) : h;
      while (c.lightness > 0.02 && c.lightness < 0.95) {
        final r = (c.toColor().computeLuminance() + 0.05) / from;
        if (up ? r >= ratio : r <= ratio) break;
        c = c
            .withLightness((c.lightness + (up ? 0.01 : -0.01)).clamp(0.0, 1.0));
      }
      return c.toColor();
    }

    return _contrastOnWhiteText(bg) >= 4.5
        ? _BedPaint(tone(base, 1.5), tone(base.withHue(hue), 1.7),
            tone(base, 0.85), tone(base, 2.4))
        : _BedPaint(tone(base, 0.90), tone(base.withHue(hue), 0.70),
            tone(base, 0.62), Color.lerp(bg, Colors.white, 0.3)!);
  }

  final Color frame, mattress, shade, light;
}

/// ชุดสีเตียงของสีตั้งต้นแต่ละระดับ (key = สีพื้น)
const Map<int, _BedPaint> _kBedPaints = {
  // ESI 1 แดง: ที่นอนกุหลาบ (ส้มแล้วออกน้ำตาล · แดงเข้มแล้ว "ดูดำ ๆ มืด ๆ")
  0xFFAD191F: _BedPaint(Color(0xFFC9353B), Color(0xFFE2495F), Color(0xFF9A1A28),
      Color(0xFFEC7C86)),
  // ESI 2 ส้ม: ที่นอนแดงอมส้ม
  0xFFFF5733: _BedPaint(Color(0xFFFF7D55), Color(0xFFEC4430), Color(0xFFDB4020),
      Color(0xFFFFA382)),
  // ESI 3 เหลือง: ที่นอนส้ม
  0xFFFFBC00: _BedPaint(Color(0xFFFFAA12), Color(0xFFF58600), Color(0xFFE08300),
      Color(0xFFFFC84A)),
  // ESI 4 เขียว: ที่นอนเขียวน้ำทะเล
  0xFF006233: _BedPaint(Color(0xFF17845B), Color(0xFF0C8C82), Color(0xFF00563A),
      Color(0xFF45AB83)),
  // ESI 5 น้ำเงิน: ที่นอนฟ้า
  0xFF06418F: _BedPaint(Color(0xFF2463C4), Color(0xFF1480D2), Color(0xFF063E8A),
      Color(0xFF5494E8)),
};

/// สีประจำระดับ: ค่าที่ผู้ใช้ตั้งเอง ([bedsideEsiColors] หน้าตั้งค่าสี) ไม่งั้นสีตั้งต้น
/// ESI 4, 5 เคยลองตัวขาว: บนพื้นช่วงบนที่ยังอ่อน contrast 1.3–1.7 ไม่ผ่าน WCAG (≥ 3:1 ตัวใหญ่)
/// = กลับเป็นสีเข้ม (8.5–11:1) (ผู้ใช้ 2026-12-21 "check เรื่องสี bg กับ text มันผ่าน WCAG")
_EsiTone _esiTone(int esi) {
  final e = esi.clamp(1, 5);
  return _EsiTone(
      bedsideEsiColors.value[e] ?? kEsiDefaultColors[e]!, _kEsiLabels[e]!);
}

/// ข้อความตามแบบ: Google Sans (ไทยใช้ Noto Sans Thai แทนเหมือนแอป ER) · GRAD 0
/// น้ำหนักตัวหนังสือสูงสุด = medium (w500) ทุกหน้าของป้ายเตียง
/// (ผู้ใช้ 2026-12-21 "max text weight เอา medium นะ") ส่งหนากว่ามาก็ลดเหลือ w500
TextStyle _bs(double size, FontWeight weight, {Color color = Colors.black}) {
  final w = weight.value > FontWeight.w500.value ? FontWeight.w500 : weight;
  return TextStyle(
    fontFamily: 'GoogleSans',
    fontFamilyFallback: const ['NotoSansThai'],
    fontSize: size,
    fontWeight: w,
    fontVariations: [
      FontVariation('wght', w.value.toDouble()),
      const FontVariation('GRAD', 0.0),
    ],
    color: color,
    height: 1.25,
    decoration: TextDecoration.none,
  );
}

class BedsideDisplay extends StatefulWidget {
  const BedsideDisplay({
    super.key,
    this.patient = kBedsideSample,
    this.esi,
    this.fastTracks,
    this.onRebind,
    this.preview = false,
    this.onPreviewVacant,
    this.layout,
  });

  /// รูปแบบหน้าจอที่ใช้แทนค่าที่เลือกไว้ในเครื่อง (ภาพตัวอย่างในหน้าเลือกรูปแบบ)
  final BedsideLayout? layout;

  /// เมนูช่วยเหลือ: ดูหน้าเตียงว่าง (ลองดูได้แม้เตียงนี้มีผู้ป่วย)
  final VoidCallback? onPreviewVacant;

  /// แสดงเป็นตัวอย่างย่อ (หน้าตั้งค่าสี): ไม่หมุนจอ ไม่มีปุ่ม/เมนูช่วยเหลือ ไม่รับแตะค้าง
  final bool preview;

  final BedsidePatient patient;

  /// เปลี่ยนเตียงที่ผูกกับเครื่องนี้ (มาจาก [BedsideHome]) · null = ไม่มีเมนูเปลี่ยนเตียง
  final VoidCallback? onRebind;

  /// ระดับ ESI ที่ใช้แทนของผู้ป่วย (ดูแต่ละแบบ: เว็บ ?esi=1..5)
  final int? esi;

  /// fast track ที่ใช้แทนของผู้ป่วย (เว็บ ?ft=stroke,sepsis)
  final List<String>? fastTracks;

  @override
  State<BedsideDisplay> createState() => _BedsideDisplayState();
}

class _BedsideDisplayState extends State<BedsideDisplay>
    with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    // ป้ายติดเตียง = จอแนวนอนเสมอ (บนเว็บไม่มีผล)
    if (!widget.preview) {
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    _tick.addListener(_deckTick);
    // เล่นท่าเข้าหลังเฟรมแรก (เครื่องปิดการเคลื่อนไหว = ข้ามไปจบเลย)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.of(context).disableAnimations) {
        _intro.value = 1.0;
      } else {
        _intro.forward();
      }
    });
    bedsideEsiColors.addListener(_colorsChanged);
    bedsideLayout.addListener(_colorsChanged);
    bedsideEsiLabel.addListener(_colorsChanged);
    bedsideMaskName.addListener(_colorsChanged);
    _tickTimer =
        Timer.periodic(const Duration(seconds: 1), (_) => _tick.value++);
  }

  @override
  void dispose() {
    bedsideEsiColors.removeListener(_colorsChanged);
    bedsideLayout.removeListener(_colorsChanged);
    bedsideEsiLabel.removeListener(_colorsChanged);
    bedsideMaskName.removeListener(_colorsChanged);
    for (final d in _decks.values) {
      d.c.dispose();
    }
    _intro.dispose();
    _tickTimer.cancel();
    _openTimer?.cancel();
    _open.dispose();
    _opened.dispose();
    _tick.dispose();
    if (!widget.preview) SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  /// จังหวะวนข้อความหูแฟ้ม: นับทุก 1 วินาที (แจ้งเฉพาะหูแฟ้ม ไม่สร้างทั้งจอใหม่)
  final ValueNotifier<int> _tick = ValueNotifier<int>(0);
  late final Timer _tickTimer;

  // กองการ์ดที่แตะเปิด (ผู้ใช้ 2026-12-21 "stacked card เอากดแล้ว เอาให้มันเด้งขึ้นมาเหนือรายการอื่น ๆ
  // แล้วแสดงเรียงกันแบบ expand ไปแนวนอน") · ระหว่างเปิด: แถบการ์ดหยุดเลื่อน กองหยุดสลับ
  final GlobalKey _canvasKey = GlobalKey();
  late final AnimationController _open = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
      reverseDuration: const Duration(milliseconds: 380));
  final ValueNotifier<bool> _opened = ValueNotifier<bool>(false);
  Timer? _openTimer;
  String? _openType;
  List<(BedsideActivity, int)> _openItems = const [];
  Offset _openFrom = Offset.zero;

  // ค่าที่ลองจากหน้าตั้งค่า (null = ตามข้อมูลผู้ป่วย)
  int? _devEsi;
  List<String>? _devFt;

  BedsidePatient get p => widget.patient;
  int get esi => (_devEsi ?? widget.esi ?? p.esi).clamp(1, 5);
  List<String> get ft => _devFt ?? widget.fastTracks ?? p.fastTracks;
  _EsiTone get tone => _esiTone(esi);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // พื้นทั้งหน้าเป็นสีระดับความเร่งด่วน (ผู้ใช้ 2026-12-21 "ลองเปลี่ยนให้ทั้งหน้าเป็นสีนั้นเลย")
      // เคยไล่ล่างเป็นขาว แล้วผู้ใช้ให้กลับเป็นสีเต็ม ("bg ล่างไม่เอาขาวแล้ว เอาสี esi ทั้งหน้าเลย")
      decoration: BoxDecoration(color: tone.color),
      // กดค้างที่ใดก็ได้ = หน้าตั้งค่า (ทางเดียว ผู้ใช้ 2026-12-24)
      child: _HoldToSettings(
        onOpen: widget.preview ? null : _openSettings,
        child: Stack(children: [
          LayoutBuilder(builder: (context, box) {
            // ส่วนที่จอจริงเกินผืนแต่ละด้าน (หน่วยของผืน): รายการเลื่อนกินพื้นที่ถึงขอบจอจริง
            final k = math.min(box.maxWidth / _kW, box.maxHeight / _kH);
            final ex = (box.maxWidth / k - _kW) / 2.0;
            final ey = (box.maxHeight / k - _kH) / 2.0;
            return SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  key: _canvasKey,
                  width: _kW,
                  height: _kH,
                  // จอจริงสูง/กว้างกว่าผืนได้เล็กน้อย: ไม่ตัดที่ขอบผืน ให้การ์ดที่เลื่อนพ้นขอบจอจริง
                  // (ผู้ใช้ 2026-12-24 "ผมยังเห็นขอบบนล่างของเนื้อหาที่ scroll โดนตัดอยู่เลย")
                  child: Stack(clipBehavior: Clip.none, children: [
                    // คำระดับตัวใหญ่ย้ายไปอยู่ใน notch แล้ว (ผู้ใช้ 2026-12-21
                    // "เอา text กำกับ esi ไปไว้ใน notch") · _bigLabel() เก็บไว้เผื่อย้อนกลับ
                    // 2 รูปแบบให้เลือก เลขเตียงใหญ่ทั้งคู่ (ผู้ใช้ 2026-12-24 "ได้รับ feedback มาว่าเลขเตียงเล็ก"
                    // → "ทำ 2 layout ให้ผู้ใช้เลือกใช้ได้เอง") ดู bedside_layout.dart
                    _bedArt(),
                    _bigBed(),
                    Positioned(
                        left: 96.0,
                        top: _right ? _kRightTop : _kTopRow,
                        width: _right
                            ? _kRightX - 40.0 - 96.0
                            : _kW - _kRight - _bedMetrics().w - 40.0 - 96.0,
                        child: _appear(_intro, 0.08, 0.45, _info(),
                            from: const Offset(-40.0, 0.0))),
                    // การ์ดด้านล่าง: แถวบนยาวได้ถึงสายรัด ESI (อยู่เหนือเลขเตียง ไม่ชนกัน)
                    if (!_right)
                      Positioned(
                          left: 96.0,
                          top: _kTopRow,
                          width: _kW -
                              _kRight -
                              96.0 -
                              32.0 -
                              (bedsideEsiLabel.value ? 400.0 : 210.0),
                          child: _appear(_intro, 0.08, 0.45, _topRow(),
                              from: const Offset(-40.0, 0.0))),
                    if (_right)
                      // การ์ดเรียงลงด้านขวา · เลื่อนวนแล้วออกทางขอบบนจอ
                      Positioned(
                        left: _kRightX,
                        top: -ey,
                        width: _kWideW * _kCardK,
                        height: _kH + 2.0 * ey,
                        child: _BedsideTicker(
                          key: const ValueKey('ticker-right'),
                          axis: Axis.vertical,
                          items: _cardItems(),
                          itemW: _kWideH * _kCardK,
                          gap: 42.0 * _kCardK,
                          start: _kRightTop + ey,
                          paused: _opened,
                        ),
                      )
                    else
                      // การ์ดเริ่มที่ x 64 ตามแบบ · เลื่อนวนแล้วออกทางขอบซ้ายจอ
                      Positioned(
                        left: -ex,
                        top: _kCardTop,
                        width: _kW + 2.0 * ex,
                        height: 426.0 * _kCardK,
                        child: _BedsideTicker(
                          key: const ValueKey('ticker-below'),
                          items: _cardItems(),
                          itemW: 434.0 * _kCardK,
                          // ตอนเริ่ม 4 หมวดเรียงพอดี 64–1584 แล้วค่อยเลื่อนวน
                          gap: 44.0,
                          start: 64.0 + ex,
                          paused: _opened,
                        ),
                      ),
                    // กองที่แตะเปิด: เด้งขึ้นมาเหนือทุกอย่าง กางเรียงแนวนอน
                    if (_openType != null) Positioned.fill(child: _openLayer()),
                  ]),
                ),
              ),
            );
          }),
        ]),
      ),
    );
  }

  void _colorsChanged() {
    if (mounted) setState(() {});
  }

  void _openSettings() {
    _closeStack();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BedsideSettings(
        patient: p,
        esi: esi,
        fastTracks: ft,
        vacant: false,
        onRebind: widget.onRebind,
        onEsi: (v) => setState(() => _devEsi = v),
        onFastTracks: (v) => setState(() => _devFt = v),
        onVacant: widget.onPreviewVacant == null
            ? null
            : (_) => widget.onPreviewVacant!(),
      ),
    ));
  }

  /// ระดับความเร่งด่วนตัวใหญ่ ไล่จางลงล่าง (การ์ดทับส่วนล่าง)
  /// - ตัวสุดท้ายจบที่ขอบขวาเดียวกับปุ่ม "อื่น ๆ" ในแบบ ทุกระดับ (ผู้ใช้ 2026-12-21 "margin เท่าปุ่มอื่น ๆ")
  /// - คำยาวเกินที่ว่าง (ซ้ายสุดไม่เกิน x 700 ไม่ทับแถวชื่อ) = ลดขนาดตัวอักษรลงพอดี
  /// - ตัวที่ย่อแล้วยังชิดการ์ดเหมือน "เร่งด่วน" (ผู้ใช้ "text มันต้องชิดกับการ์ดสิ"):
  ///   ยึด baseline ไว้ที่ขอบบนการ์ด + ส่วนที่การ์ดทับตามสัดส่วนขนาด (แบบ: baseline ต่ำกว่าการ์ด ~15)
  /// - แบบตัดขอบข้อความที่ cap (บน 106) ถึง baseline: ไล่จางจาก cap ถึง baseline
  // ignore: unused_element
  Widget _bigLabel() {
    final style = _bs(_kBig, FontWeight.w700).copyWith(height: 1.0);
    final tp = TextPainter(
      text: TextSpan(text: tone.label, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    // กล่องข้อความเลยขอบขวาของตัวอักษรราว 8 (ช่องข้างตัวอักษร) = ขยับกล่องออกเท่านั้น
    const maxW = _kW - (_kRight - 8.0) - 700.0;
    // ขนาดตั้งต้นเล็กกว่าแบบ 12% (ผู้ใช้ 2026-12-21 "bg title headline เอาเล็กกว่านี้เล็กน้อย")
    const base0 = 0.88;
    final k = tp.width * base0 > maxW ? maxW / tp.width : base0;
    tp.dispose();
    final fs = _kBig * k;
    // baseline ของ "เร่งด่วน" ขนาดเต็มในแบบ (cap บน 106 + cap→baseline 217/259 ของขนาด)
    // (+ ระยะที่การ์ดเลื่อนลงจากแบบ ให้ตัวหนังสือชิดการ์ดเท่าเดิม)
    const fullBase =
        106.0 + (217.0 - 32.0) * _kBig / 259.0 + (_kCardTop - 260.0);
    const cardTop = _kCardTop;
    // คำที่มีสระล่าง/หางล่าง (ุ ู ฤ) = ยก baseline ขึ้นเหนือการ์ด ให้สระล่างโผล่ชิดขอบการ์ด
    // (ผู้ใช้ "คำว่าฉุก ต้องเห็นสระอุหน่อย") · คำอื่น = การ์ดทับตามสัดส่วนเหมือนแบบ
    final below = RegExp('[ุูฤฦ]').hasMatch(tone.label);
    final base =
        below ? cardTop - 0.1 * fs : cardTop + (fullBase - cardTop) * k;
    final padT = _kPadT * k;
    return Positioned(
      right: _kRight - 8.0 * k,
      top: base - padT - 217.0 * fs / 259.0,
      child: _appear(
        _intro,
        0.18,
        0.6,
        from: const Offset(0.0, 50.0),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          // สัดส่วนกรอบไล่จางเท่ากันทุกขนาด (ระยะเผื่อคิดตามขนาดตัวอักษร)
          shaderCallback: (r) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // ไล่จางทางเดียว เข้มสุดที่ cap (ผู้ใช้ 2026-12-21 "ทำไมมันไล่ fade แปลก ๆ":
            // แบบเดิมจางถึง baseline แล้วเข้มกลับอีกช่วงให้เห็นสระล่าง = เป็นแถบ)
            // - คำมีสระล่าง (ุ ฤ ใน ฉุกเฉินวิกฤต): ที่ baseline เหลือ 22% แล้วจางหมดใต้สระล่าง = ยังเห็น ุ
            // - คำอื่น: จางหมดที่ baseline ตามแบบ (ส่วนล่างอยู่ใต้การ์ด)
            colors: [
              tone.ink.withValues(alpha: 0xEB / 255.0),
              tone.ink.withValues(alpha: below ? 0.22 : 0.0),
              tone.ink.withValues(alpha: 0.0),
            ],
            stops: [
              (_kPadT + 32.0 * _kBig / 259.0) / _kBox,
              (_kPadT + 217.0 * _kBig / 259.0) / _kBox,
              (_kPadT + 217.0 * _kBig / 259.0 + (below ? 0.32 : 0.0) * _kBig) /
                  _kBox,
            ],
          ).createShader(r),
          // เผื่อบน/ล่าง: สระบน-ล่าง (ไ ุ ฤ) ล้นกล่องบรรทัด ต้องอยู่ในกรอบไล่จางด้วย
          // ไม่งั้นส่วนที่ล้นวาดเป็นสีทึบ (เห็นใน "ฉุกเฉินวิกฤต")
          child: Padding(
            padding: EdgeInsets.only(top: padT, bottom: _kPadB * k),
            child: Text(tone.label, style: style.copyWith(fontSize: fs)),
          ),
        ),
      ),
    );
  }

  /// ป้าย ESI แบบ notch ห้อยจากขอบบนกลางจอ: มุมล่างมน ต่อขอบจอด้วยโค้งเว้า
  /// พื้นทั้งหน้าเป็นสีระดับแล้ว = notch ขาว ตัวหนังสือสีระดับ (หรือสีเข้มถ้าสีระดับอ่อน)
  /// ในนั้นมี "ESI n" + คำระดับ (ผู้ใช้ 2026-12-21 "เอา text กำกับ esi ไปไว้ใน notch")
  // ignore: unused_element
  Widget _esiNotch() {
    final c = tone.onWhite;
    return CustomPaint(
      painter:
          const _NotchPaint(color: Colors.white, fillet: 20.0, radius: 28.0),
      child: Padding(
        padding:
            const EdgeInsets.fromLTRB(20.0 + 48.0, 10.0, 20.0 + 48.0, 16.0),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('ESI $esi', style: _bs(40.0, FontWeight.w700, color: c)),
          const SizedBox(width: 20.0),
          Text(tone.label, style: _bs(40.0, FontWeight.w700, color: c)),
          // fast track = สายฟ้า 3D ตัวเดียวกับแอปหลักใน notch (ผู้ใช้ 2026-12-21
          // "reuse 3D flash bolt object ไปแสดงไว้ใน top notch") · ชื่อแฟ้มอยู่ป้ายหลังชื่อผู้ป่วย
          if (ft.isNotEmpty) ...[
            const SizedBox(width: 12.0),
            const SizedBox(width: 56.0, height: 56.0, child: _Bolt3D()),
          ],
        ]),
      ),
    );
  }

  /// QN แบบบัตรคิว: ตั๋วขาวรอยบากสองข้าง · ต้นขั้ว "คิวที่" | เส้นปะ | เลขคิว 4 หลักตัวหนาใหญ่
  /// สูงเท่าสายรัด ESI / ป้าย fast track (72) ให้แถวมุมขวาบนเสมอกัน
  /// เงาและมิติ (ผู้ใช้ 2026-12-21 "เพิ่มเงาและมิติให้การ์ดคิวที่"): เงาตามรูปตั๋ว (รวมรอยบาก)
  /// พื้นไล่ขาว → เทาอ่อน + ขอบบนสว่าง ให้ดูนูน
  /// รอยบากย้ายไปบน/ล่างตรงเส้นปะ (ตั๋วมีต้นขั้ว) เงาเบาลง ไม่ถมรอยบาก
  /// (ผู้ใช้ 2026-12-21 "ทำไมมันดูไม่เหมือน ticket แล้วล่ะ")
  /// เตียงมุมขวาบน = ป้ายเตียง (การ์ดขาว Duolingo) ป้ายม่วงไอคอนคนนอนราบ + "เตียง" + เลขเตียงใหญ่
  /// คิวกลับไปเป็นรูปบัตรคิว (เล็ก) ในแถว HN · รูปแบบตรงกับข้อมูล
  /// (ผู้ใช้ 2026-12-21 "เปลี่ยนการ visualize ด้วยสิ คิวกับเตียงน่ะ" หลังสลับเตียงไปไว้แทนที่คิว)

  /// การ์ดเรียงลงด้านขวา (ไม่งั้นเรียงแนวนอนด้านล่าง)
  bool get _right =>
      (widget.layout ?? bedsideLayout.value) == BedsideLayout.cardsRight;

  /// เลขเตียงตัวใหญ่ (เดิม 52): กว้างไม่เกิน [maxW] สูงสุด [size] · [base] = เส้นฐาน
  /// - การ์ดด้านล่าง: มุมขวาบน ใต้สายรัด ESI · เส้นฐานตรงกับขอบล่างสายรัด ESI
  ///   ไม่จมหลังการ์ด (ผู้ใช้ 2026-12-24 "ฝั่งขวายังไม่ลงตัว": ขวดยา/ฟิล์มเคยบังปลายเลข)
  /// - การ์ดด้านขวา: ซ้ายล่าง เส้นฐานห่างขอบล่างเท่าการ์ดห่างขอบบน
  ({TextStyle style, double w, double h, double bl, double base})
      _bedMetrics() {
    final size = _right ? 390.0 : 300.0;
    final maxW = _right ? _kRightX - 60.0 - 96.0 : 720.0;
    ({double w, double h, double bl}) measure(TextStyle st) {
      final tp = TextPainter(
          text: TextSpan(text: p.bed, style: st),
          textDirection: TextDirection.ltr)
        ..layout();
      final m = (
        w: tp.width,
        h: tp.height,
        bl: tp.computeDistanceToActualBaseline(TextBaseline.alphabetic)
      );
      tp.dispose();
      return m;
    }

    // ระบุ leadingDistribution เอง: ธีม Material ให้ even มา เส้นฐานจริงต่ำกว่าที่วัด 7%
    var st = _bs(size, FontWeight.w500).copyWith(
        height: 1.0, leadingDistribution: TextLeadingDistribution.proportional);
    var m = measure(st);
    if (m.w > maxW) {
      st = st.copyWith(fontSize: size * maxW / m.w);
      m = measure(st);
    }
    return (
      style: st,
      w: m.w,
      h: m.h,
      bl: m.bl,
      base: _right ? _kH - _kRightTop : 332.0
    );
  }

  /// เตียงใบเดียวกับไอคอนแอป bedboard หลังเลขเตียง · ภาพแยกเป็น 4 หน้ากาก (โครง ที่นอน เงา แสง)
  /// ระบายตามชุดสีของพื้นนั้น ([_EsiTone.bed]) · ล่างจางหายในไฟล์ภาพ ("เอาล่าง faded out")
  /// ลองแล้วไม่ผ่าน: สัญลักษณ์เตียงแบน, เตียงขาวโปร่ง, สีจริงโปร่ง 62% (ขุ่นบนเหลือง),
  /// สูตรสีเดียวกับพื้นใช้ทุกระดับ (หม่นบนเหลือง มืดบนแดง)
  Widget _bedArt() {
    const ratio = 864.0 / 642.0;
    final h = _right ? 520.0 : 560.0;
    return Positioned(
      // การ์ดด้านขวา: กลับด้าน หัวเตียงอยู่ขวาที่ว่าง ปลายเตียงเตี้ยอยู่ใต้บรรทัดอายุ
      // (ผู้ใช้ 2026-12-24 "layout นี้หันเตียงไปอีกด้านนะ")
      left: _right ? 350.0 : 880.0,
      top: _right ? 262.0 : 4.0,
      width: h * ratio,
      height: h,
      child: _appear(
        _intro,
        0.1,
        0.55,
        Transform.flip(
          flipX: _right,
          child: Stack(fit: StackFit.expand, children: [
            for (final (part, c) in [
              ('frame', tone.bed.frame),
              ('mattress', tone.bed.mattress),
              ('shade', tone.bed.shade),
              ('light', tone.bed.light),
            ])
              Image.asset('assets/images/er_bedside_bed_$part.png',
                  color: c, filterQuality: FilterQuality.medium),
          ]),
        ),
        from: const Offset(0.0, 24.0),
      ),
    );
  }

  /// เลขเตียงอ่านได้จากปลายเตียง · ไม่มีคำว่า "เตียง" กำกับ (ผู้ใช้ 2026-12-24 "เอาอันนี้ออก")
  /// จางลงเล็กน้อยหาด้านล่างตามแบบ แต่ต้องอ่านครบทุกตัว
  Widget _bigBed() {
    final m = _bedMetrics();
    final fs = m.style.fontSize!;
    final side = 0.05 * fs; // ช่องข้างตัวเลข: ขยับให้ขอบเลขตรงแนวจริง
    final c = tone.on;
    return Positioned(
      left: _right ? 96.0 : null,
      right: _right ? null : _kRight,
      top: 0.0,
      width: m.w - 2.0 * side,
      height: m.base - m.bl + m.h,
      child: _appear(
        _intro,
        0.18,
        0.6,
        from: const Offset(0.0, 50.0),
        MediaQuery.withNoTextScaling(
          child: Stack(clipBehavior: Clip.none, children: [
            // การ์ดด้านล่าง: สายรัด ESI มุมขวาบนที่เดิม แถวเดียวกับ HN (ผู้ใช้ 2026-12-24)
            if (!_right)
              Positioned(right: 0.0, top: _kTopRow, child: _esiBand()),
            Positioned(
              left: -side,
              top: m.base - m.bl,
              child: Text(p.bed,
                  softWrap: false,
                  // เงาชุดเดียวกับชื่อผู้ป่วยฝั่งซ้าย (ผู้ใช้ 2026-12-24)
                  style:
                      m.style.copyWith(color: c, shadows: tone.onShadow(1.5))),
            ),
          ]),
        ),
      ),
    );
  }

  /// สายรัด ESI สูงเท่าบัตรคิว
  Widget _esiBand() => Container(
        // ขอบล่างของสายวาดนอกกรอบ (6 ต่อความสูง 96) เผื่อไว้ให้จบแนวเดียวกับเพื่อน
        height: _kRowH * 96.0 / 102.0,
        margin: const EdgeInsets.only(bottom: _kRowH * 6.0 / 102.0),
        child: FittedBox(
          child: AnimatedBuilder(
            animation: _intro,
            builder: (context, _) => _EsiWristband(
              color: tone.color,
              label:
                  bedsideEsiLabel.value ? 'ESI $esi ${tone.label}' : 'ESI $esi',
              ink: tone.onWhite,
              t: 0.24 +
                  0.76 * const Interval(0.05, 0.75).transform(_intro.value),
            ),
          ),
        ),
      );

  /// คิว = บัตรคิวเล็ก (รอยบากที่เส้นปะ สไตล์ Duolingo) ในแถวบนชื่อ ข้าง HN
  Widget _queueTicket() {
    // ใหญ่ขึ้น (ผู้ใช้ 2026-12-21 "ใหญ่ขึ้น"): สูง 66 ป้าย 24 เลข 40
    final lbl = _bs(24.0, FontWeight.w500, color: _kGrey);
    final tp = TextPainter(
        text: TextSpan(text: 'คิว', style: lbl),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context))
      ..layout();
    final cutX = 18.0 + tp.width + 12.0 + 1.0; // กลางเส้นปะ
    tp.dispose();
    return CustomPaint(
      painter: _DuoTicketPaint(cutX: cutX, notch: 9.0, radius: 14.0, d: 5.0),
      child: Container(
        height: _kRowH,
        padding: const EdgeInsets.fromLTRB(18.0, 0.0, 20.0, 5.0),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('คิว', style: lbl),
          const SizedBox(width: 12.0),
          const CustomPaint(
            size: Size(2.0, 38.0),
            painter: _DashV(color: _DuoTicketPaint.edge),
          ),
          const SizedBox(width: 16.0),
          Transform.translate(
            offset: const Offset(0.0, 3.0),
            child: Text(p.qn,
                style: _bs(40.0, FontWeight.w700,
                        color: const Color(0xFF3C3C3C))
                    .copyWith(
                        height: 1.0,
                        fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ]),
      ),
    );
  }

  /// ป้าย fast track: สายฟ้า + ชื่อแฟ้ม วางหลังชื่อผู้ป่วย (ผู้ใช้ 2026-12-21 "เอาป้ายมาไว้หลังชื่อ")
  /// สไตล์ flat แบบปุ่ม Duolingo (ผู้ใช้ 2026-12-21 "fast track pills ด้วย"):
  /// พื้นแดงเรียบ + ขอบล่างทึบแดงเข้มเป็นความหนา (เงาไม่เบลอ) ตัวหนา
  /// 2026-12-24 เหลือชื่อแฟ้ม (ผู้ใช้ "เอาคำว่า fast track ออก") สายฟ้าบอกแทนแล้ว
  Widget _ftPill() {
    final names =
        [for (final id in ft) erFastTrackById(id)?.name ?? id].join(' + ');
    return Semantics(
      label: 'Fast track $names',
      excludeSemantics: true,
      child: Container(
        height: _kRowH - _kLip,
        margin: const EdgeInsets.only(bottom: _kLip),
        padding: const EdgeInsets.fromLTRB(12.0, 0.0, 20.0, 0.0),
        decoration: BoxDecoration(
          color: _kFtRed,
          borderRadius: BorderRadius.circular(16.0),
          boxShadow: [
            BoxShadow(
                color: Color.lerp(_kFtRed, Colors.black, 0.32)!,
                offset: const Offset(0.0, _kLip)),
          ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          // สายฟ้า 3D ขยับได้: หมุนกระโดด มีประกาย แล้วพัก 3.2 วิ (ผู้ใช้ 2026-12-24 "เอาให้สายฟ้า
          // ในป้าย fast track ขยับ" · ในสายรัด ESI เอาออกแล้ว บอกที่เดียวพอ)
          const SizedBox(width: 42.0, height: 58.0, child: _Bolt3D()),
          const SizedBox(width: 9.0),
          Text(names, style: _bs(36.0, FontWeight.w500, color: Colors.white)),
        ]),
      ),
    );
  }

  /// ข้อมูลผู้ป่วยมุมซ้ายบน: แถวป้าย HN · เตียง บนสุด (ผู้ใช้ 2026-12-21 "เอา hn เตียง ไปไว้บนสุด")
  /// → ชื่อตัวใหญ่ → อายุ · QN ย้ายไปเป็นบัตรคิวมุมขวาบนแล้ว · จบก่อนรูปงานที่ล้นขอบการ์ด (y 240)
  /// ข้อมูลผู้ป่วยมุมซ้ายบน: แถวไอคอน HN + เตียง สไตล์ Duolingo บนสุด
  /// → ชื่อตัวใหญ่ → อายุ
  /// (ผู้ใช้ 2026-12-21 "ทำ icon text HN style duolingo แล้วเอาไว้บนชื่อ")
  /// 2026-12-24 เน้นชื่อและ HN: HN 52 · ชื่อ 124/146
  /// สายรัด ESI แถวบนทั้งสองรูปแบบ: การ์ดด้านขวา = ต่อท้ายคิว · การ์ดด้านล่าง = มุมขวาบน ([_bigBed])
  /// แถวที่ยาวเกินที่ว่าง (ชื่อยาว หลายแฟ้ม) = ย่อเฉพาะแถวนั้น ไม่ชนเลขเตียงหรือการ์ด
  Widget _info() {
    final name = _fitRow([
      Text(_bedsideName(p, bedsideMaskName.value),
          style: _bs(_right ? 124.0 : 146.0, FontWeight.w700, color: tone.on)
              .copyWith(height: 1.1, shadows: tone.onShadow(1.5))),
    ]);
    // สีเดียวกับเลข HN (ผู้ใช้ 2026-12-21 "text อายุสีเดียวกับ hn มั้ย")
    final age = _fitRow([
      Text(p.age,
          style: _bs(_right ? 36.0 : 44.0, FontWeight.w500, color: tone.on)
              .copyWith(shadows: tone.onShadow())),
    ]);
    if (_right) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _topRow(),
        const SizedBox(height: 8.0),
        name,
        age,
      ]);
    }
    // การ์ดด้านล่าง: ขอบบนก้อนซ้าย = ขอบบนสายรัด ESI · บรรทัดล่างสุด = เส้นฐานเลขเตียง
    // ชื่อขยายให้เต็มก้อน ไม่เหลือช่องโหว่กลาง (ผู้ใช้ 2026-12-24 "alignment ซ้ายต้องบรรจบบน
    // เท่ากับ wristband esi" ก่อนหน้านี้ "ฝั่งซ้ายมันไม่สมดุล")
    return SizedBox(
      height: _bedMetrics().base - _kTopRow + 10.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(
              height:
                  _kRowH), // ที่ของแถวบน ([_topRow] วางแยก กว้างกว่าก้อนนี้)
          name,
          age,
        ],
      ),
    );
  }

  /// แถวที่ยาวเกินที่ว่าง = ย่อเฉพาะแถวนั้น
  Widget _fitRow(List<Widget> c) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(mainAxisSize: MainAxisSize.min, children: c),
      );

  /// แถวบน เรียงต่อกัน ช่องไฟเท่ากันทุกชิ้น: HN · fast track · ESI · คิว
  /// (ลำดับจากผู้ใช้ 2026-12-24 "order hn fast esi queue" เรื่องด่วนมาก่อนคิว)
  /// การ์ดด้านล่าง: สายรัด ESI อยู่มุมขวาบนแทน ([_bigBed]) แถวนี้จึงเป็น HN · fast track · คิว
  Widget _topRow() {
    const gap = SizedBox(width: 28.0);
    return _fitRow([
      _duoStat(const Text('HN'), _bedsideHn(p, bedsideMaskName.value),
          _kDuoBlue, _kDuoBlueDeep),
      if (ft.isNotEmpty) ...[gap, _ftPill()],
      if (_right) ...[gap, _esiBand()],
      gap,
      _queueTicket(),
    ]);
  }

  /// ไอคอนตัวอักษร/รูป แบบป้ายสี Duolingo (พื้นสี + ขอบล่างทึบสีเข้ม ตัวขาวหนา) + ค่าตัวหนา
  Widget _duoBadge(Widget glyph, Color fill, Color deep) => Container(
        height: _kRowH - _kLip,
        margin: const EdgeInsets.only(bottom: _kLip),
        constraints: const BoxConstraints(minWidth: 72.0),
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(16.0),
          boxShadow: [BoxShadow(color: deep, offset: const Offset(0.0, _kLip))],
        ),
        child: IconTheme(
          data: const IconThemeData(color: Colors.white, size: 30.0),
          child: DefaultTextStyle(
            style: _bs(32.0, FontWeight.w700, color: Colors.white)
                .copyWith(height: 1.0),
            child: Transform.translate(
                offset: const Offset(0.0, 1.5), child: glyph),
          ),
        ),
      );

  Widget _duoStat(Widget glyph, String value, Color fill, Color deep) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _duoBadge(glyph, fill, deep),
          const SizedBox(width: 16.0),
          // กึ่งกลางตัวเลข = กึ่งกลางป้ายรวมขอบล่าง (ผู้ใช้ 2026-12-24 "ตัวเลขดูไม่ middle")
          Transform.translate(
            offset: const Offset(0.0, 0.5),
            child: Text(value,
                style: _bs(52.0, FontWeight.w700, color: tone.on).copyWith(
                    height: 1.1,
                    shadows: tone.onShadow(),
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ],
      );

  /// เลื่อนรูปขึ้นเฉพาะบางประเภท: หมวกหัตถการแบนกว้าง วางชิดล่างกรอบแล้วดูต่ำ
  /// (ผู้ใช้ 2026-12-21 "ขยับรูปหัตถการขึ้นเล็กน้อย")
  double _typeArtDy(String type) => type == 'Procedure' ? -16.0 : 0.0;

  /// ภาพ 3D ของประเภทงาน ชุดเดียวกับใบคำสั่งแพทย์ในแอปหลัก (follow_tasks.dart _soCatArt)
  String _typeArt(String type) => switch (type) {
        'Medication' => 'assets/images/er_os_med.png',
        'Lab' => 'assets/images/er_os_lab.png',
        'X-ray' => 'assets/images/er_os_xray.png',
        'Procedure' => 'assets/images/er_os_proc_cap.png',
        _ => 'assets/images/er_os_other.png',
      };

  /// ชื่อหมวดบนหูแฟ้มเมื่องานไม่มีสถานะ (ชื่อหมวดย่อเดียวกับใบสั่งในแอปหลัก orders_tab.dart)
  String _typeName(String type) => switch (type) {
        'Medication' => 'การให้ยา',
        'Lab' => 'Lab',
        'X-ray' => 'X-ray',
        'Procedure' => 'หัตถการ',
        _ => 'อื่น ๆ',
      };

  /// สัดส่วนกว้าง/สูงของภาพประเภทงาน (ขนาดไฟล์จริง) ไว้หามุมภาพที่วาดจริงในกรอบ
  double _typeArtRatio(String type) => switch (type) {
        'Medication' => 352.0 / 476.0,
        'Lab' => 556.0 / 712.0,
        'X-ray' => 352.0 / 468.0,
        'Procedure' => 792.0 / 510.0,
        _ => 88.0 / 106.0,
      };

  /// ป้ายสถานะบนภาพงาน: ใหญ่และหนา (ผู้ใช้ 2026-12-21 "icon status big and bold and offset รูปเล็กน้อย")
  /// วง 72 ขอบขาวหนา 5 (ผู้ใช้ "มันใหญ่ไป" ลดจาก 96)
  /// ยังไม่เสร็จ = วงดำ นาฬิกาทรายทึบขาว · เสร็จแล้ว = วงขาว เครื่องหมายถูกเขียว
  /// สีและไอคอนตามสถานะปัจจุบัน ชุดเดียวกับวงล้อ (ผู้ใช้ 2026-12-21 "update สีสถานะที่ห้อยของรูปด้วย")
  /// สั่งแล้ว = ดำ ใบสั่ง · รอรับ = ฟ้า นาฬิกาทราย · การ์ดเสร็จ (เขียว) = วงขาว ไอคอนเขียว
  Widget _statusBadge(String st, bool done) => Container(
        width: 72.0,
        height: 72.0,
        decoration: BoxDecoration(
          color: done ? Colors.white : _stColor(st),
          shape: BoxShape.circle,
          border: Border.all(color: done ? _kDone : Colors.white, width: 5.0),
          // สไตล์ flat แบบ Duolingo (ผู้ใช้ 2026-12-21 "duolingo style"): ไม่มีเงาเบลอ
          // ขอบล่างทึบเยื้องลง 5 = ความหนา · ขอบขาว = เทา #D5D8DC · ขอบเขียว (การ์ดเสร็จ) = เขียวเข้ม
          boxShadow: [
            BoxShadow(
                color: done
                    ? Color.lerp(_kDone, Colors.black, 0.32)!
                    : const Color(0xFFD5D8DC),
                offset: const Offset(0.0, 5.0)),
          ],
        ),
        child: Icon(_stIcon(st),
            size: 40.0, weight: 700.0, color: done ? _kDone : Colors.white),
      );

  /// การ์ดกิจกรรม 434×426 แบบแฟ้ม (ผู้ใช้ 2026-12-21 "card ล่างทำเป็น folder style")
  /// หูแฟ้มซ้ายบน (สูง 48) = สถานะงาน (เสร็จแล้ว = ตัวเขียว) · ไม่มีสถานะ = หูแฟ้มเปล่า
  /// ภาพ 3D ประเภทงานใหญ่ชิดขวา ไม่มีพื้นเทา ล้นขอบบนการ์ดขึ้นไป
  /// (ผู้ใช้ "เอา bg gray ออก ทำให้รูปแสดงขวา offset top ล้นการ์ดบนไปเลย")
  /// ซ้ายใต้หูแฟ้ม = ป้ายนาฬิกาทราย/ถูก · ล่าง = ชื่องาน · เวลาสั่ง · แพทย์ผู้สั่ง
  /// ไทม์ไลน์ของงาน = เฉพาะสิ่งที่เกิดขึ้นแล้ว (พร้อมเวลา) + สถานะปัจจุบันที่ไม่มีเวลา (ยังไม่ทำ)
  /// ไม่ใส่ขั้นที่ยังไม่เกิด (ผู้ใช้ 2026-12-21 "ทำไมหัตถการยังไม่เขียวแต่มี timeline ทำแล้ว")
  /// [current] = แถวสุดท้าย = สถานะปัจจุบัน
  ({List<_WheelStep> steps, int current}) _timeline(BedsideActivity a) {
    final now = DateTime.now();
    String hm(int m) {
      final t = now.subtract(Duration(minutes: m));
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(t.hour)}:${two(t.minute)} น.';
    }

    final steps = [
      for (final st in a.steps) _WheelStep(st.label, hm(st.minAgo)),
      if (a.status != null && !a.steps.any((st) => st.label == a.status))
        _WheelStep(a.status!, null),
    ];
    return (steps: steps, current: math.max(0, steps.length - 1));
  }

  /// การ์ดเรียงตามเวลาสั่ง · งานประเภทเดียวกันหลายรายการ = กองการ์ดใบเดียว ณ ตำแหน่งรายการแรก
  /// (ผู้ใช้ 2026-12-21 การให้ยา → "รวบรายการ Lab เป็น stacked card ด้วยเลย ทำแบบนี้กับทุก task")
  List<Widget> _cardItems() {
    final out = <Widget>[];
    final seen = <String>{};
    var g = 0;
    for (final (i, a) in p.activities.indexed) {
      if (!seen.add(a.type)) continue;
      final group = [
        for (final (j, b) in p.activities.indexed)
          if (b.type == a.type) (b, j)
      ];
      final w = SizedBox.fromSize(
        size: _cardSize * _kCardK,
        child: FittedBox(
            child:
                group.length < 2 ? _cardAny(a, i) : _stack(a.type, group, g++)),
      );
      // การ์ดลอยขึ้นไล่ทีละใบ (ใบที่เลยจอได้ค่าจบแล้วเมื่อเลื่อนเข้ามา)
      final k = out.length;
      out.add(_appear(_intro, (0.32 + 0.08 * k).clamp(0.0, 0.8),
          (0.72 + 0.08 * k).clamp(0.0, 1.0), w,
          from: _right ? const Offset(120.0, 0.0) : const Offset(0.0, 120.0)));
    }
    return out;
  }

  /// ท่าเข้าตอนเปิดหน้า (ผู้ใช้ 2026-12-21 "เพิ่ม appear motion ให้กับทุกอย่าง"): เล่นครั้งเดียว 1.6 วิ
  /// notch ลงจากบน → ข้อมูลผู้ป่วยเข้าจากซ้าย ป้ายเตียงเข้าจากขวา → คำระดับลอยขึ้น
  /// → การ์ดงานลอยขึ้นไล่ทีละใบ → ปุ่ม i
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));

  // ---------------- กองการ์ด (สำรับ) ----------------
  /// ใบหน้าเปลี่ยนรายการทุก 4 วิ วนครบทุกรายการ · หูแฟ้มบอกลำดับ เช่น "Lab 1/2"
  /// ท่าสลับ (ผู้ใช้ 2026-12-21 "motion swap card ยังไม่เลิศ"): ทั้งกองเลื่อนต่อเนื่อง
  /// ใบหน้ายกขึ้นแล้วจางหาย · ใบถัดไปเลื่อนขึ้น ขยายเป็นใบหน้า เนื้อหาค่อย ๆ ชัด
  /// · ใบหลังสุดขยับขึ้นหนึ่งชั้น · ชั้นใหม่โผล่ท้ายกอง
  /// หลายกอง = สลับเหลื่อมกันกองละ 1 วิ ไม่พร้อมกัน
  final Map<String, _Deck> _decks = {};

  _Deck _deckOf(String type, int count, int phase) {
    final d = _decks.putIfAbsent(
        type,
        () => _Deck(AnimationController(
            vsync: this, duration: const Duration(milliseconds: 750))));
    d.count = count;
    d.phase = phase;
    return d;
  }

  void _deckTick() {
    if (_openType != null) return;
    for (final d in _decks.values) {
      if (d.count < 2 || d.c.isAnimating) continue;
      if ((_tick.value + d.phase) % 4 != 0) continue;
      d.c.forward(from: 0.0).whenComplete(() {
        if (!mounted) return;
        setState(() {
          d.front = (d.front + 1) % math.max(1, d.count);
          d.c.value = 0.0;
        });
      });
    }
  }

  /// แถบนับของกองแบบ story: 1 ช่องต่อ 1 รายการ การ์ดแฟ้ม = ในหูแฟ้มใต้ชื่อหมวด
  /// การ์ดแนวกว้าง = ใต้แถวหัวการ์ด
  /// **ฝังในการ์ดแต่ละใบ** จึงยกขึ้นและจางไปกับการ์ดตอนสลับ (ผู้ใช้ 2026-12-24 "ทำ motion ให้มัน
  /// สอดคล้องกับ swap card") · ลองเติมสีทั้งพื้นการ์ดแล้ว ไม่ work: ขอบสีตัดผ่านตัวหนังสือ แย่งสายตาจากชื่อ
  /// - ใบหน้า: ช่องของตัวเองเต็มต่อเนื่อง 3.25 วิ เต็มพอดีตอนเริ่มสลับ (ทุก 4 วิ ท่าสลับ 0.75 วิ)
  /// - ใบถัดไป ([next]): ช่องของตัวเองยังว่าง เริ่มนับเมื่อขึ้นมาเป็นใบหน้าแล้ว
  Widget _deckBar(_Deck deck, int n, int k, {bool next = false}) {
    Widget seg(double v) => ClipRRect(
          borderRadius: BorderRadius.circular(4.0),
          child: ColoredBox(
            color: _DuoTicketPaint.edge,
            child: SizedBox(
              height: 7.0,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v.clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tone.color,
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                ),
              ),
            ),
          ),
        );
    return ValueListenableBuilder<int>(
      valueListenable: _tick,
      builder: (context, tick, _) {
        final s = (tick + deck.phase) % 4;
        final to = deck.c.isAnimating ? 1.0 : (0.25 + s) / 3.25;
        return Row(children: [
          for (var i = 0; i < n; i++) ...[
            if (i > 0) const SizedBox(width: 6.0),
            Expanded(
              child: i == k && !next
                  ? TweenAnimationBuilder<double>(
                      key: ValueKey('seg-$k'),
                      tween: Tween<double>(begin: 0.0, end: to),
                      duration: Duration(milliseconds: s == 0 ? 250 : 1000),
                      builder: (context, v, _) => seg(v),
                    )
                  : seg(i < k ? 1.0 : 0.0),
            ),
          ],
        ]);
      },
    );
  }

  /// ตำแหน่งชั้นในกอง: [d] 0 = หน้า · 1, 2 = ชั้นหลัง (ต่ำลง 14 ต่อชั้น แคบลง 6%)
  Widget _deckLayer(double d, Widget child) => Transform.translate(
        offset: Offset(0.0, 14.0 * d),
        child: Transform.scale(
          scale: 1.0 - 0.06 * d,
          alignment: Alignment.bottomCenter,
          child: child,
        ),
      );

  /// ขนาดการ์ดของรูปแบบที่ใช้อยู่
  Size get _cardSize =>
      _right ? const Size(_kWideW, _kWideH) : const Size(434.0, 426.0);

  Widget _cardAny(BedsideActivity a, int idx, {String? stack, Widget? bar}) =>
      _right
          ? _cardWide(a, idx, stack: stack, bar: bar)
          : _card(a, idx, stack: stack, bar: bar);

  /// แผ่นเปล่าของชั้นหลังในกอง
  Widget get _deckShape => SizedBox.fromSize(
        size: _cardSize,
        child: _right
            ? const _WideShape()
            : const CustomPaint(painter: _DuoFolderPaint(done: false)),
      );

  Widget _stack(String type, List<(BedsideActivity, int)> items, int phase) {
    final n = items.length;
    final deck = _deckOf(type, n, phase);
    final f = deck.front % n;
    Widget card(int k, {bool next = false}) {
      final m = items[k % n];
      return _cardAny(m.$1, m.$2,
          stack: '${k % n + 1}/$n', bar: _deckBar(deck, n, k % n, next: next));
    }

    final body = SizedBox.fromSize(
      size: _cardSize,
      child: AnimatedBuilder(
        animation: deck.c,
        builder: (context, _) {
          final t = Curves.easeInOutCubic.transform(deck.c.value);
          return Stack(clipBehavior: Clip.none, children: [
            // ชั้นใหม่โผล่ท้ายกอง
            if (n > 2 && t > 0.0)
              Opacity(opacity: t, child: _deckLayer(2.0, _deckShape)),
            // ชั้นหลังสุด → ชั้นกลาง
            if (n > 2) _deckLayer(2.0 - t, _deckShape),
            if (n == 2 && t > 0.0)
              Opacity(opacity: t, child: _deckLayer(1.0, _deckShape)),
            // ใบถัดไป: ชั้นกลาง → หน้า เนื้อหาค่อย ๆ ชัด
            _deckLayer(1.0 - t, _deckShape),
            if (t > 0.0)
              _deckLayer(
                  1.0 - t,
                  Opacity(
                      opacity: t,
                      child: IgnorePointer(child: card(f + 1, next: true)))),
            // ใบหน้า: ยกขึ้น ขยายเล็กน้อย จางหาย (บนสุด)
            Opacity(
              opacity: 1.0 - t,
              child: Transform.translate(
                offset: Offset(0.0, -46.0 * t),
                child: Transform.scale(
                  scale: 1.0 + 0.03 * t,
                  alignment: Alignment.bottomCenter,
                  child: card(f),
                ),
              ),
            ),
          ]);
        },
      ),
    );
    // แตะกอง = กางทุกใบเรียงแนวนอน · ใบในกองซ่อนระหว่างเปิด (ใบที่บินออกมาแทน)
    return Builder(
      builder: (ctx) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openStack(ctx, type, items),
        child: Opacity(opacity: _openType == type ? 0.0 : 1.0, child: body),
      ),
    );
  }

  void _openStack(
      BuildContext ctx, String type, List<(BedsideActivity, int)> items) {
    if (widget.preview || _openType != null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    final canvas = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || canvas == null) return;
    HapticFeedback.lightImpact();
    setState(() {
      _openType = type;
      _openItems = items;
      _openFrom = canvas.globalToLocal(box.localToGlobal(Offset.zero));
    });
    _opened.value = true;
    _open.forward(from: 0.0);
    // จอติดเตียงไม่มีคนเฝ้า: เปิดค้างไว้ 12 วินาทีแล้วเก็บเอง
    _openTimer?.cancel();
    _openTimer = Timer(const Duration(seconds: 12), _closeStack);
  }

  void _closeStack() {
    _openTimer?.cancel();
    if (_openType == null || _open.status == AnimationStatus.reverse) return;
    _open.reverse().whenComplete(() {
      if (!mounted) return;
      setState(() => _openType = null);
      _opened.value = false;
    });
  }

  /// กองที่เปิด = แฟ้มใหญ่ใบเดียว ข้างในเป็นรายการ
  /// (ผู้ใช้ 2026-12-24 "ไม่เลิศ" กับแบบเรียงการ์ดเดิม: ขวดยา หมวด แพทย์ ซ้ำทุกใบ ชื่อยาที่ต่างกันกลับโดนตัด)
  /// - หมวด ภาพ แพทย์ บอกครั้งเดียว · แต่ละแถว: สถานะ ชื่อเต็ม ไทม์ไลน์ทุกขั้น เวลาที่ผ่านไป
  /// - ท่าเปิด: กองการ์ดใบเดิมขยายต่อเนื่องเป็นแฟ้ม ภาพใบเดิมเลื่อนตามไป แล้วแถวไล่ขึ้นมา
  /// - แตะที่ใดก็ได้ = พับกลับเข้ากอง
  Widget _openLayer() {
    final items = _openItems;
    final n = items.length;
    final type = _openType!;
    // สูงเต็มจอเท่ากันทุกหมวด (ผู้ใช้ 2026-12-24 "เอาให้มันเต็มสูงตลอดนะ") น้อยรายการ = แถวสูงขึ้น ตัวใหญ่ขึ้น
    const x = 100.0, w = _kW - 2.0 * x, top = 62.0, tabH = 88.0, foot = 76.0;
    const h = _kH - top - 24.0;
    final doctors = {for (final m in items) m.$1.doctor};
    final oneDoctor = doctors.length == 1;
    final listH = h - tabH - 16.0 - 8.0 - (oneDoctor ? foot : 20.0);
    // เกิน 4 รายการ = เลื่อนอ่านในแฟ้ม
    final rowH = listH / math.min(n, 4);
    const to = Rect.fromLTWH(x, top, w, h);
    final card = _cardSize * _kCardK;
    final from = _openFrom & card;
    // ภาพประเภทงาน: จากตำแหน่งบนการ์ด → มุมขวาบนของแฟ้ม
    const box = 190.0;
    final artFrom = _right
        ? Rect.fromLTWH(
            from.left + 32.0 * _kCardK,
            from.top + (_kWideH - 116.0) / 2.0 * _kCardK,
            116.0 * _kCardK,
            116.0 * _kCardK)
        : Rect.fromLTWH(
            from.right - (_kArtRight + _kArtBox) * _kCardK,
            from.top + (_kArtTop + _typeArtDy(type)) * _kCardK,
            _kArtBox * _kCardK,
            _kArtBox * _kCardK);
    final artTo = Rect.fromLTWH(to.right - 48.0 - box,
        to.top - 54.0 + (type == 'Procedure' ? 10.0 : 0.0), box, box);
    final front = items[(_decks[type]?.front ?? 0) % n];
    return AnimatedBuilder(
      animation: _open,
      builder: (context, _) {
        final a = _open.value;
        final t = Curves.easeInOutCubic
            .transform(const Interval(0.0, 0.72).transform(a));
        final rect = Rect.lerp(from, to, t)!;
        final ghost = 1.0 - const Interval(0.0, 0.3).transform(a);
        double lerp(double p, double q) => p + (q - p) * t;
        final head =
            const Interval(0.4, 0.7, curve: Curves.easeOut).transform(a);
        return Stack(clipBehavior: Clip.none, children: [
          // ล้นผืนออกไปให้มืดถึงขอบจอจริง
          Positioned(
            left: -600.0,
            top: -600.0,
            right: -600.0,
            bottom: -600.0,
            child: GestureDetector(
              onTap: _closeStack,
              child:
                  ColoredBox(color: Colors.black.withValues(alpha: 0.55 * a)),
            ),
          ),
          Positioned.fromRect(
            rect: rect,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeStack,
              child: CustomPaint(
                painter: _OpenFolderPaint(
                  tabW: lerp(_right ? 60.0 : 230.0 * _kCardK, 520.0),
                  tabH: lerp(_right ? 0.0 : 48.0 * _kCardK, tabH),
                  radius: lerp(28.0 * _kCardK, 36.0),
                ),
              ),
            ),
          ),
          // เนื้อหาใบหน้าเดิมจางออกช่วงแรก
          if (ghost > 0.0)
            Positioned(
              left: rect.left,
              top: rect.top,
              child: IgnorePointer(
                child: Opacity(
                  opacity: ghost,
                  child: SizedBox.fromSize(
                    size: card,
                    child: FittedBox(
                        child: _cardAny(front.$1, front.$2,
                            stack: '${items.indexOf(front) + 1}/$n')),
                  ),
                ),
              ),
            ),
          Positioned(
            left: rect.left + 48.0,
            top: rect.top,
            height: tabH,
            child: IgnorePointer(
              child: Opacity(
                opacity: head,
                child: Row(children: [
                  Text(_typeName(type),
                      style: _bs(46.0, FontWeight.w500, color: Colors.black)),
                  const SizedBox(width: 18.0),
                  Text('$n รายการ',
                      style: _bs(32.0, FontWeight.w500, color: _kGrey)),
                ]),
              ),
            ),
          ),
          Positioned(
            // ตามขอบแฟ้มที่กำลังขยาย แถวไม่โผล่พ้นขอบ
            left: rect.left + 48.0,
            top: rect.top + tabH + 16.0,
            width: rect.width - 96.0,
            height: listH,
            child: IgnorePointer(
              ignoring: n <= 4,
              child: ListView.builder(
                padding: EdgeInsets.zero,
                physics: n <= 4 ? const NeverScrollableScrollPhysics() : null,
                itemExtent: rowH,
                itemCount: n,
                itemBuilder: (context, k) {
                  final s0 = 0.42 + 0.07 * math.min(k, 4);
                  final v = Interval(s0, math.min(1.0, s0 + 0.3),
                          curve: Curves.easeOutCubic)
                      .transform(a);
                  return Opacity(
                    opacity: v,
                    child: Transform.translate(
                      offset: Offset(0.0, 28.0 * (1.0 - v)),
                      child: _openRow(items[k].$1,
                          line: oneDoctor || k < n - 1,
                          big: n <= 2,
                          doctor: !oneDoctor),
                    ),
                  );
                },
              ),
            ),
          ),
          if (oneDoctor)
            Positioned(
              left: to.left + 48.0,
              right: _kW - to.right + 48.0,
              top: rect.top + tabH + 16.0 + listH,
              height: foot,
              child: IgnorePointer(
                child: Opacity(
                  opacity: const Interval(0.75, 1.0).transform(a),
                  child: Row(children: [
                    Text('แพทย์ผู้สั่ง',
                        style: _bs(26.0, FontWeight.w500, color: _kGrey)),
                    const Spacer(),
                    Text(doctors.first,
                        style: _bs(26.0, FontWeight.w500, color: _kGrey)),
                  ]),
                ),
              ),
            ),
          Positioned.fromRect(
            rect: Rect.lerp(artFrom, artTo, t)!,
            child: IgnorePointer(
              child: Image.asset(_typeArt(type),
                  fit: BoxFit.contain,
                  alignment: _right ? Alignment.center : Alignment.bottomRight,
                  filterQuality: FilterQuality.medium),
            ),
          ),
        ]);
      },
    );
  }

  /// แถวหนึ่งรายการในแฟ้มที่เปิด
  Widget _openRow(BedsideActivity a,
      {required bool line, required bool big, required bool doctor}) {
    final tl = _timeline(a);
    // 1–2 รายการ = ที่เหลือเยอะ ขยายทั้งแถว
    final k = big ? 1.35 : 1.0;
    final cur = tl.steps.isEmpty ? 'สั่งแล้ว' : tl.steps[tl.current].label;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: line
            ? const Border(
                bottom: BorderSide(color: _DuoTicketPaint.edge, width: 2.0))
            : null,
      ),
      child: Row(children: [
        SizedBox(
            width: 60.0 * k,
            height: 60.0 * k,
            child: FittedBox(child: _statusBadge(cur, false))),
        const SizedBox(width: 26.0),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MarqueeText(a.title,
                  style: _bs(44.0 * k, FontWeight.w500, color: Colors.black)),
              // เวลาทุกขั้นต้องอ่านครบ: ยาวเกิน = ย่อทั้งบรรทัด ไม่ตัด …
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(children: [
                    for (final (i, st) in tl.steps.indexed) ...[
                      if (i > 0)
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(Icons.chevron_right_rounded,
                              size: 28.0 * k, color: const Color(0xFFBDC1C6)),
                        ),
                      TextSpan(
                          text: st.label,
                          style: _bs(26.0 * k, FontWeight.w500,
                              color: i == tl.current
                                  ? _stColor(st.label)
                                  : _kGrey)),
                      if (st.time != null)
                        TextSpan(
                            text: ' ${st.time}',
                            style:
                                _bs(24.0 * k, FontWeight.w500, color: _kGrey)),
                    ],
                  ]),
                  // สไตล์ฐาน: ไม่ใส่ = Flutter ขีดเส้นใต้เหลืองที่ลูกศร (นอก Scaffold)
                  style: _bs(26.0 * k, FontWeight.w500, color: _kGrey),
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 24.0),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(a.when,
                style: _bs(big ? 30.0 : 26.0, FontWeight.w500, color: _kGrey)),
            if (doctor)
              Text(a.doctor,
                  style: _bs(24.0 * k, FontWeight.w500, color: _kGrey)),
          ],
        ),
      ]),
    );
  }

  /// การ์ดแนวกว้าง (รูปแบบการ์ดด้านขวา): ซ้าย = ภาพประเภทงาน + ป้ายสถานะ
  /// ขวา = หมวด + สถานะล่าสุดพร้อมเวลา → ชื่องาน → เวลาสั่ง → แพทย์ผู้สั่ง
  Widget _cardWide(BedsideActivity a, int idx, {String? stack, Widget? bar}) {
    final tl = _timeline(a);
    final cur = tl.steps.isEmpty
        ? const _WheelStep('สั่งแล้ว', null)
        : tl.steps[tl.current];
    const art = 116.0, artX = 32.0, artY = (_kWideH - art) / 2.0, badge = 52.0;
    const textX = _kWideTextX;
    // ขอบขวาของภาพจริงในกรอบ (ภาพกลางกรอบ) · ป้ายสถานะเกาะมุมขวาล่างของภาพ
    final ratio = _typeArtRatio(a.type);
    final w = ratio >= 1.0 ? art : art * ratio;
    final h = ratio >= 1.0 ? art / ratio : art;
    final stText = _bs(24.0, FontWeight.w500, color: _stColor(cur.label));
    return SizedBox(
      width: _kWideW,
      height: _kWideH,
      child: Stack(clipBehavior: Clip.none, children: [
        const Positioned.fill(child: _WideShape()),
        if (bar != null)
          Positioned(left: textX, right: 28.0, top: 55.0, child: bar),
        Positioned(
          left: artX,
          top: artY,
          width: art,
          height: art,
          child: Image.asset(_typeArt(a.type),
              fit: BoxFit.contain, filterQuality: FilterQuality.medium),
        ),
        Positioned(
          left: artX + (art + w) / 2.0 - badge * 0.62,
          top: artY + (art + h) / 2.0 - badge * 0.72,
          width: badge,
          height: badge,
          child: FittedBox(child: _statusBadge(cur.label, false)),
        ),
        Positioned(
          left: textX,
          right: 28.0,
          top: 20.0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text(_typeName(a.type),
                    style: _bs(24.0, FontWeight.w500, color: Colors.black)),
                if (stack != null)
                  Text('  $stack',
                      style: _bs(20.0, FontWeight.w500, color: _kGrey).copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()])),
                const SizedBox(width: 16.0),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: cur.label, style: stText),
                      if (cur.time != null)
                        TextSpan(
                            text: '  ${cur.time}',
                            style: _bs(20.0, FontWeight.w500, color: _kGrey)),
                    ])),
                  ),
                ),
              ]),
              const SizedBox(height: 20.0), // ที่ของแถบนับการ์ด
              _MarqueeText(a.title,
                  style: _bs(48.0, FontWeight.w700, color: Colors.black)),
              Text(a.when, style: _bs(22.0, FontWeight.w500, color: _kGrey)),
            ],
          ),
        ),
        Positioned(
          left: textX,
          right: 28.0,
          bottom: 16.0 + _DuoFolderPaint.depth,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('แพทย์ผู้สั่ง',
                  style: _bs(20.0, FontWeight.w500, color: _kGrey)),
              Text(a.doctor, style: _bs(20.0, FontWeight.w500, color: _kGrey)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _card(BedsideActivity a, int idx, {String? stack, Widget? bar}) {
    final tl = _timeline(a);
    final curSt = tl.steps.isEmpty ? 'สั่งแล้ว' : tl.steps[tl.current].label;
    // วงล้อจบก่อนป้ายห้อยบนรูป (ขอบซ้ายป้าย = ขอบซ้ายรูปจริง + 22 − 36) เว้น 8
    final artR = _typeArtRatio(a.type);
    final artW = artR >= 1.0 ? _kArtBox : _kArtBox * artR;
    final wheelW =
        434.0 - _kArtRight - artW + 18.0 - _kBadge / 2.0 - 8.0 - 28.0;
    return SizedBox(
      width: 434.0,
      height: 426.0,
      child: Stack(clipBehavior: Clip.none, children: [
        // แฟ้มสไตล์ flat แบบ Duolingo (ผู้ใช้ 2026-12-21 "folder card ก็เอา duolingo style")
        // เสร็จแล้ว = เขียวทั้งการ์ด ตัวขาว (ผู้ใช้ "status done เอาเขียวทั้งการ์ด")
        // ขาวบน #1B7034 = 6.15:1 · ขาว 90% = 5.33:1 ผ่าน WCAG AA
        Positioned.fill(
          child: CustomPaint(painter: _DuoFolderPaint(done: a.done)),
        ),
        // แถบนับของกองอยู่ในหูแฟ้ม ใต้ชื่อหมวด กว้างเท่าหู
        // (ผู้ใช้ 2026-12-24 "indicator เอาไว้ตรง folder header")
        if (bar != null)
          Positioned(left: 28.0, width: 168.0, top: 46.0, child: bar),
        // หูแฟ้ม = ชื่อหมวดงาน (สถานะย้ายไปอยู่วงล้อไทม์ไลน์ในการ์ด)
        Positioned(
          left: 28.0,
          top: 0.0,
          height: 46.0,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text.rich(TextSpan(children: [
              TextSpan(
                  text: _typeName(a.type),
                  style: _bs(26.0, FontWeight.w700, color: Colors.black)),
              if (stack != null)
                TextSpan(
                    text: '  $stack',
                    style: _bs(22.0, FontWeight.w500, color: _kGrey).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()])),
            ])),
          ),
        ),
        // วงล้อไทม์ไลน์มุมซ้ายบนของการ์ด (ผู้ใช้ 2026-12-21 ภาพร่าง "ผมหมายถึงแบบนี้"):
        // แถวกลาง = ขั้นที่โฟกัส จุดดำใหญ่ ตัวหนา + เวลา · บน/ล่าง = ขั้นก่อน/ถัดไป เทาเล็ก
        Positioned(
          left: 28.0,
          top: 52.0,
          width: wheelW,
          height: 188.0,
          child: _StepWheel(
            steps: tl.steps,
            start: tl.current,
            tick: _tick,
            phase: idx,
            done: false, // การ์ดขาวทุกใบ ใช้สีชุดปกติ
          ),
        ),
        // ภาพ 3D ชิดขวา ล้นขอบบน
        Positioned(
          right: _kArtRight,
          top: _kArtTop + _typeArtDy(a.type),
          width: _kArtBox,
          height: _kArtBox,
          child: Image.asset(
            _typeArt(a.type),
            fit: BoxFit.contain,
            alignment: Alignment.bottomRight,
            filterQuality: FilterQuality.medium,
          ),
        ),
        // ป้ายสถานะ (นาฬิกาทราย / ถูก) ที่มุมซ้ายล่างของภาพประเภทงาน (ผู้ใช้ 2026-12-21)
        // ภาพวางชิดขวาล่างในกรอบ 250 · ขอบซ้ายของภาพจริง = ตามสัดส่วนภาพ (_typeArtRatio)
        Builder(builder: (context) {
          const box = _kArtBox, right = _kArtRight;
          final top = _kArtTop + _typeArtDy(a.type);
          final r = _typeArtRatio(a.type);
          final w = r >= 1.0 ? box : box * r;
          // กึ่งกลางวงอยู่ในภาพ 26 จากมุมซ้ายล่าง (ผู้ใช้ "ต้องเข้าไปในรูปมากกว่านี้")
          const s = _kBadge, inset = 18.0;
          return Positioned(
            left: 434.0 - right - w + inset - s / 2,
            top: top + box - inset - s / 2,
            // ป้ายห้อยของงานเสร็จ = วงเขียว ไอคอนถูกขาว แบบสถานะอื่น (การ์ดเป็นขาวแล้ว)
            width: s,
            height: s,
            child: FittedBox(child: _statusBadge(curSt, false)),
          );
        }),
        Positioned(
          left: 28.0,
          right: 28.0,
          top: 238.0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ชื่องานบรรทัดเดียว ยาวเกิน = เลื่อนวนอ่านจนจบ (ผู้ใช้ 2026-12-21
              // "max 1 line และ marquee text ถ้ายาว") เดิมขึ้นได้ 2 บรรทัด
              // 40 → 52 (ผู้ใช้ 2026-12-24 "ต้องการให้ task title ใหญ่กว่านี้")
              _MarqueeText(a.title,
                  style: _bs(52.0, FontWeight.w700, color: Colors.black)),
              Text(a.when, style: _bs(24.0, FontWeight.w500, color: _kGrey)),
            ],
          ),
        ),
        Positioned(
          left: 28.0,
          right: 28.0,
          bottom: 24.0 + _DuoFolderPaint.depth,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('แพทย์ผู้สั่ง',
                  style: _bs(20.0, FontWeight.w500, color: _kGrey)),
              Text(a.doctor, style: _bs(20.0, FontWeight.w500, color: _kGrey)),
            ],
          ),
        ),
      ]),
    );
  }
}

/// สายรัดข้อมือ ESI ชุดเดียวกับแอปหลัก (overview_scene.dart _esiBand) ขยาย [k] เท่าให้พอดีจอติดเตียง
/// (ผู้ใช้ 2026-12-21 "esi wristband ใช้อันเดียวกับแอปหลักสิ") · คัดลอกมา เพราะของเดิมเป็น private
/// ใน part ของ er_flow_home_widget
/// - สายสีระดับ มุมมน · หมุดกดขาวทางซ้าย · แผ่นป้ายขาวพิมพ์ชื่อด้วยสีระดับ
/// - ท่าเข้า [t] 0..1 เหมือนแอปหลัก: สายม้วนเป็นหลอดที่หมุด คลี่ออกไปทางขวาแบบสามมิติ กดหมุด แล้วพิมพ์ชื่อ
/// - ต่างจากแอปหลัก: ขอบขาวรอบสาย (พื้นจอเป็นสีระดับเดียวกัน สายจะกลืนหาย)
class _EsiWristband extends StatelessWidget {
  const _EsiWristband({
    required this.color,
    required this.label,
    required this.ink,
    this.t = 1.0,
  });

  final Color color;
  final String label;
  final Color ink;
  final double t;

  /// ขยายจากขนาดในแอปหลัก: สูง 24 → 96 เท่าป้ายเตียง (ผู้ใช้ 2026-12-21 "เอาให้สูงเท่าป้ายเตียง")
  static const double k = 4.0;

  /// ขอบล่างทึบของแผ่นป้ายและหมุด (Duolingo)
  static const double _lip = 1.3 * k;

  @override
  Widget build(BuildContext context) {
    double seg(double a, double b, [Curve c = Curves.linear]) =>
        c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));
    final show = seg(0.24, 0.3, Curves.easeOut);
    final unroll = seg(0.27, 0.8, Curves.easeInOutCubic); // คลี่ม้วน
    final snap = seg(0.76, 0.9, Curves.easeOutBack); // กดหมุด (เด้งเบา)
    final print = seg(0.8, 1.0, Curves.easeOut); // ป้ายชื่อ
    final band = Container(
      height: 24.0 * k,
      // แผ่นป้ายยาวไปทางขวาจนเหลือขอบเท่าด้านบน (ผู้ใช้ 2026-12-21 "เอาให้กรอบขาวยาวไปขวากว่านี้")
      // กลางแนวตั้งนับรวมขอบล่างทึบของแผ่นป้าย: ยกขึ้นครึ่งหนึ่งของขอบล่าง
      // (ผู้ใช้ "alignment บางอย่างยังดูไม่ middle": เดิมบนเหลือ 19 ล่างเหลือ 10 จุด)
      padding: const EdgeInsets.fromLTRB(5.0 * k, 3.0 * k - _lip / 2.0,
          3.0 * k - _lip / 2.0, 3.0 * k + _lip / 2.0),
      decoration: BoxDecoration(
        color: color,
        // สไตล์ Duolingo (ผู้ใช้ 2026-12-21 "now change to duolingo style"): มุมมนขึ้น
        // ขอบขาวหนา + ขอบล่างทึบสีระดับเข้ม (ไม่เบลอ)
        // มุม ขอบ และขอบล่างเท่าป้ายเตียงข้าง ๆ (มน 20 ขอบ 3 ขอบล่าง 6)
        // ขอบล่างเทาอ่อนสีเดียวกับป้ายเตียง: ขอบล่างสีระดับเข้มกลืนกับพื้น สายดูเตี้ยกว่าป้ายเตียง
        // (ผู้ใช้ 2026-12-21 "มันยังดูไม่เท่ากันเลย")
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: Colors.white, width: 3.0),
        boxShadow: const [
          BoxShadow(color: _DuoTicketPaint.edge, offset: Offset(0.0, 6.0)),
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        // หมุดกดของสายรัด: เด้งตอนล็อก
        // หมุดอยู่กลางช่องเนื้อหา ซึ่งยกขึ้นครึ่งขอบล่างของแผ่นป้ายแล้ว (หมุดรวมขอบล่างจึงอยู่กลางพอดี)
        Transform.scale(
          scale: t >= 1.0 ? 1.0 : 0.4 + 0.6 * snap,
          child: Container(
            width: 6.0 * k,
            height: 6.0 * k,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Color.lerp(color, Colors.black, 0.3)!,
                    offset: const Offset(0.0, 1.0 * k)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 5.0 * k),
        // แผ่นป้ายพิมพ์ชื่อ (ขาว ตัวสีระดับ): ตัวอักษรค่อย ๆ ขึ้นจากซ้าย
        Container(
          alignment: Alignment.center,
          // ช่องที่ได้จากขอบขวาที่แคบลง ไปเพิ่มเป็นขอบในแผ่นป้ายทั้งสองข้าง (ชื่อยังอยู่กลางแผ่น)
          padding: const EdgeInsets.symmetric(horizontal: 9.8 * k),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4.0 * k),
            boxShadow: const [
              BoxShadow(color: _DuoTicketPaint.edge, offset: Offset(0.0, _lip)),
            ],
          ),
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => LinearGradient(
              colors: const [Colors.white, Colors.transparent],
              // ขอบจางเริ่มนอกซ้าย: ยังไม่ถึงเวลาพิมพ์ = ไม่เห็นตัวอักษรเลย
              stops: [
                (print * 1.15 - 0.15).clamp(0.0, 1.0),
                (print * 1.15).clamp(0.0, 1.0)
              ],
            ).createShader(r),
            child: Text(label,
                style: _bs(11.0 * k, FontWeight.w500, color: ink).copyWith(
                    height: 1.15,
                    leadingDistribution: TextLeadingDistribution.even)),
          ),
        ),
      ]),
    );
    if (t >= 1.0) return band;
    // ม้วนกระดาษคลี่: ตัวจริงโปร่งใสไว้กำหนดขนาด แล้ววาดสายเป็นแถบตั้งเรียงกัน
    // ส่วนที่คลี่แล้ว (ซ้ายของ u) แบนราบ · ที่เหลือพันเป็นม้วนกลมอยู่หน้าสาย
    return Opacity(
      opacity: show,
      child: Stack(children: [
        Opacity(opacity: 0.0, child: band),
        Positioned.fill(
          child: LayoutBuilder(builder: (context, c) {
            const n = 28;
            final w = c.maxWidth;
            final sw = w / n;
            final u = w * unroll;
            // รัศมีม้วนตามความยาวที่ยังม้วนอยู่ (ม้วนใหญ่ตอนเริ่ม แล้วหดลง)
            final r =
                (2.0 + 6.0 * math.sqrt(((w - u) / w).clamp(0.0, 1.0))) * k;
            final slices = <(double, Widget)>[];
            for (var i = 0; i < n; i++) {
              final x = i * sw;
              var dx = 0.0, dz = 0.0, a = 0.0;
              if (x > u) {
                // พันรอบม้วน: ม้วนขึ้นมาทางกล้อง (อยู่บนสายที่คลี่แล้ว)
                a = (x - u) / r;
                dx = u + r * math.sin(a) - x;
                dz = -r * (1.0 - math.cos(a));
              }
              // ด้านนอกม้วน = หลังกระดาษ (สีสายเข้ม ไม่มีตัวอักษร)
              final back = math.cos(a) < 0.0;
              // แสงตกจากด้านหน้า: แถบที่เอียงหนีกล้องมืดลง
              final shade = 0.3 * (1.0 - math.cos(a).abs());
              // สายเต็มความกว้าง ตัดเอาเฉพาะช่วง [x, x+sw] (ทับขอบ 0.6 กันรอยต่อ)
              Widget slice = ClipRect(
                clipper: _SliceClip(x, sw + 0.6),
                child: SizedBox(width: w, child: band),
              );
              slice = ColorFiltered(
                colorFilter: back
                    ? ColorFilter.mode(
                        Color.lerp(color, Colors.black, 0.18 + shade * 0.6)!,
                        BlendMode.srcIn)
                    : ColorFilter.mode(Colors.black.withValues(alpha: shade),
                        BlendMode.srcATop),
                child: slice,
              );
              slices.add((
                dz,
                Positioned.fill(
                  child: Transform(
                    // หมุนรอบขอบซ้ายของแถบตัวเอง
                    origin: Offset(x, 0.0),
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.004 / k)
                      ..translateByDouble(dx, 0.0, dz, 1.0)
                      ..rotateY(a),
                    child: slice,
                  ),
                ),
              ));
            }
            // วาดไกลก่อนใกล้: ชั้นนอกของม้วนทับชั้นใน
            slices.sort((p, q) => q.$1.compareTo(p.$1));
            return Stack(
                clipBehavior: Clip.none,
                children: [for (final e in slices) e.$2]);
          }),
        ),
      ]),
    );
  }
}

/// ตัดเฉพาะช่วงแนวนอน [x, x+w] ของสาย (แถบหนึ่งของม้วน) ชุดเดียวกับแอปหลัก
class _SliceClip extends CustomClipper<Rect> {
  const _SliceClip(this.x, this.w);
  final double x, w;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(x, -2.0, w, size.height + 12.0);

  @override
  bool shouldReclip(_SliceClip old) => old.x != x || old.w != w;
}

/// ข้อความบรรทัดเดียว: พอดีกรอบ = นิ่ง · ยาวเกิน = เลื่อนวนไปทางซ้าย ต่อท้ายด้วยข้อความเดิมอีกชุด
/// พักที่ต้นข้อความ [_pause] วินาทีทุกรอบให้อ่านคำแรกทัน · ขอบขวาจางลง (ขอบซ้ายจางเฉพาะตอนเลื่อน)
/// ขอบจาง = แถบไล่ขาวทับ (พื้นการ์ดขาว) ไม่ใช้ ShaderMask ประหยัดแรงเครื่อง
/// ปิดภาพเคลื่อนไหวในเครื่อง = ตัดท้ายด้วย …
class _MarqueeText extends StatefulWidget {
  const _MarqueeText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<_MarqueeText>
    with SingleTickerProviderStateMixin {
  static const double _gap = 72.0, _speed = 56.0, _pause = 2.0, _fade = 28.0;

  late final AnimationController _c = AnimationController(vsync: this);
  double _textW = -1.0, _boxW = -1.0;

  @override
  void didUpdateWidget(covariant _MarqueeText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text || old.style != widget.style) {
      _textW = -1.0;
      _c
        ..stop()
        ..value = 0.0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double get _travel => _textW + _gap;
  double get _secs => _pause + _travel / _speed;

  void _sync(double textW, double boxW, bool run) {
    if (textW == _textW && boxW == _boxW) return;
    _textW = textW;
    _boxW = boxW;
    if (!run) {
      _c
        ..stop()
        ..value = 0.0;
      return;
    }
    _c.duration = Duration(milliseconds: (_secs * 1000.0).round());
    _c.repeat();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return LayoutBuilder(builder: (context, box) {
      final tp = TextPainter(
        text: TextSpan(text: widget.text, style: widget.style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final tw = tp.width, th = tp.height;
      tp.dispose();
      final over = tw > box.maxWidth;
      final run = over && !reduce;
      if (tw != _textW || box.maxWidth != _boxW) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _sync(tw, box.maxWidth, run);
        });
      }
      if (!run) {
        return Text(widget.text,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: widget.style);
      }
      final line =
          Text(widget.text, maxLines: 1, softWrap: false, style: widget.style);
      return SizedBox(
        width: box.maxWidth,
        height: th,
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final t = _c.value * _secs - _pause;
              final dx = t <= 0.0 ? 0.0 : -math.min(t * _speed, _travel);
              return Stack(children: [
                Positioned(
                  left: dx,
                  top: 0.0,
                  child: child!,
                ),
                // ขอบซ้ายจางเฉพาะตอนข้อความเลื่อนออก (หยุดพัก = เห็นตัวแรกชัด)
                if (dx < 0.0)
                  Positioned(
                    left: 0.0,
                    top: 0.0,
                    bottom: 0.0,
                    width: _fade,
                    child: _edge(Alignment.centerLeft),
                  ),
                Positioned(
                  right: 0.0,
                  top: 0.0,
                  bottom: 0.0,
                  width: _fade,
                  child: _edge(Alignment.centerRight),
                ),
              ]);
            },
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              line,
              const SizedBox(width: _gap),
              line,
            ]),
          ),
        ),
      );
    });
  }

  Widget _edge(Alignment from) => IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: from,
              end: Alignment(-from.x, 0.0),
              colors: const [Colors.white, Color(0x00FFFFFF)],
            ),
          ),
        ),
      );
}

/// การ์ดเรียงแนวนอน เลื่อนวนไปทางซ้ายเอง (marquee) · มีไม่กี่ใบ = นิ่ง
/// และลาก/ปัดเลื่อนเองได้ (ผู้ใช้ 2026-12-21 "default ให้มัน marquee แต่ถ้าจะเลื่อนเองต้องได้ด้วย")
/// เปิดมา = ตำแหน่งตามแบบ (การ์ดแรกที่ [start]) นิ่งสักครู่ แล้วค่อยเลื่อน
/// ผู้ใช้ลาก/ปัด = หยุดเลื่อนเอง · ปล่อยมือนิ่ง [_hold] วินาที = เลื่อนต่อจากตรงนั้น
/// [axis] ตั้ง = เรียงลง เลื่อนวนขึ้นบน ([itemW] = ความสูงการ์ด)
class _BedsideTicker extends StatefulWidget {
  const _BedsideTicker({
    super.key,
    this.axis = Axis.horizontal,
    required this.items,
    required this.itemW,
    required this.gap,
    required this.start,
    this.paused,
  });

  final Axis axis;
  final List<Widget> items;
  final double itemW;
  final double gap;
  final double start;

  /// true = หยุดเลื่อนเอง (เช่นมีกองการ์ดเปิดอยู่) · ปล่อยแล้วนิ่งรอ [_hold] วินาทีก่อนเลื่อนต่อ
  final ValueListenable<bool>? paused;

  @override
  State<_BedsideTicker> createState() => _BedsideTickerState();
}

class _BedsideTickerState extends State<_BedsideTicker>
    with SingleTickerProviderStateMixin {
  // ความเร็วเลื่อน (จุดของผืนต่อวินาที) ช้าพอให้อ่านทันจากปลายเตียง
  static const double _speed = 40.0;
  // นิ่งก่อนเริ่มเลื่อน และหลังผู้ใช้ปล่อยมือ (วินาที)
  static const double _hold = 3.0;
  final ScrollController _c = ScrollController();
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  // เวลาตั้งแต่ผู้ใช้แตะรายการครั้งล่าสุด (เริ่มนับตอนเปิดหน้า)
  double _idle = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((t) {
      final dt = (t - _last).inMicroseconds / 1e6;
      _last = t;
      if (!_c.hasClients) return;
      final pos = _c.position;
      // กำลังลาก/ปัด/ไถลอยู่ = ของผู้ใช้ (jumpTo ไม่นับเป็นการเลื่อนแบบนี้)
      if (pos.isScrollingNotifier.value || (widget.paused?.value ?? false)) {
        _idle = 0.0;
        return;
      }
      _idle += dt;
      if (_idle < _hold) return;
      _c.jumpTo(pos.pixels + _speed * dt);
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.items.length;
    final step = widget.itemW + widget.gap;
    final v = widget.axis == Axis.vertical;
    final lead = v
        ? EdgeInsets.only(top: widget.start)
        : EdgeInsets.only(left: widget.start);
    return LayoutBuilder(builder: (context, box) {
      final extent = v ? box.maxHeight : box.maxWidth;
      // น้อยใบจนใบเดิมจะโผล่ซ้ำเต็มใบบนจอ = แสดงนิ่ง · นอกนั้นเลื่อนวนเสมอ
      // (ผู้ใช้ 2026-12-24 "ทำไม task มันไม่เห็น marquee แล้ว" 4 หมวดพอดีจอเคยหยุดนิ่ง)
      if (n * step <= extent - widget.itemW / 2.0) {
        return Padding(
          padding: lead,
          child: Flex(direction: widget.axis, children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) SizedBox.square(dimension: widget.gap),
              widget.items[i],
            ],
          ]),
        );
      }
      // เกิน = รายการไม่รู้จบ (การ์ดที่ i = รายการ i mod n) · ย้อนได้ถึงใบแรกเท่านั้น
      // ผู้ใช้แตะลาก (มี dragDetails) = เริ่มนับรอใหม่ · jumpTo ของ marquee ไม่มี dragDetails
      return NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if ((n is ScrollStartNotification && n.dragDetails != null) ||
              (n is ScrollUpdateNotification && n.dragDetails != null) ||
              (n is ScrollEndNotification && n.dragDetails != null)) {
            _idle = 0.0;
          }
          return false;
        },
        child: ScrollConfiguration(
          // เว็บบนคอม: ลากด้วยเมาส์ได้เหมือนนิ้ว
          behavior: const _BedsideDrag(),
          child: ListView.builder(
            controller: _c,
            clipBehavior: Clip.none,
            scrollDirection: widget.axis,
            padding: lead,
            itemExtent: step,
            itemBuilder: (context, i) => Align(
              alignment: v ? Alignment.topCenter : Alignment.centerLeft,
              child: widget.items[i % n],
            ),
          ),
        ),
      );
    });
  }
}

/// ลากรายการด้วยนิ้ว เมาส์ หรือปากกา · ไม่มีแถบเลื่อน
class _BedsideDrag extends MaterialScrollBehavior {
  const _BedsideDrag();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };

  @override
  Widget buildScrollbar(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}

/// รูปตั๋ว: สี่เหลี่ยมมุมมน + รอยบากครึ่งวงกลมขอบบนและล่าง ตรงเส้นปะต้นขั้ว (x = cutX)
class _TicketClip extends CustomClipper<Path> {
  const _TicketClip(
      {required this.notch, required this.radius, required this.cutX});

  final double notch;
  final double radius;
  final double cutX;

  @override
  Path getClip(Size size) {
    final body = Path()
      ..addRRect(
          RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    final cut = Path()
      ..addOval(Rect.fromCircle(center: Offset(cutX, 0.0), radius: notch))
      ..addOval(
          Rect.fromCircle(center: Offset(cutX, size.height), radius: notch));
    return Path.combine(PathOperation.difference, body, cut);
  }

  @override
  bool shouldReclip(covariant _TicketClip old) =>
      old.notch != notch || old.radius != radius || old.cutX != cutX;
}

/// เส้นปะแนวตั้ง (รอยฉีกต้นขั้วตั๋ว)
class _DashV extends CustomPainter {
  const _DashV({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width
      ..strokeCap = StrokeCap.round;
    const dash = 5.0, gap = 5.0;
    for (var y = 0.0; y < size.height; y += dash + gap) {
      canvas.drawLine(Offset(size.width / 2, y),
          Offset(size.width / 2, (y + dash).clamp(0.0, size.height)), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashV old) => old.color != color;
}

/// รูปแฟ้ม: หูแฟ้มซ้ายบน (กว้าง [tabW] สูง [tabH]) ต่อลงตัวแฟ้มด้วยโค้งลาด · มุมมน [radius]
class _FolderClip extends CustomClipper<Path> {
  const _FolderClip(
      {required this.tabW, required this.tabH, required this.radius});

  final double tabW;
  final double tabH;
  final double radius;

  @override
  Path getClip(Size size) {
    final w = size.width, h = size.height, r = radius;
    // โค้งจากหูแฟ้มลงตัวแฟ้ม (กว้างรวม 2 × s)
    const s = 22.0;
    return Path()
      ..moveTo(0.0, r)
      ..quadraticBezierTo(0.0, 0.0, r, 0.0)
      ..lineTo(tabW - s, 0.0)
      ..cubicTo(tabW, 0.0, tabW, tabH, tabW + s, tabH)
      ..lineTo(w - r, tabH)
      ..quadraticBezierTo(w, tabH, w, tabH + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0.0, h, 0.0, h - r)
      ..close();
  }

  @override
  bool shouldReclip(covariant _FolderClip old) =>
      old.tabW != tabW || old.tabH != tabH || old.radius != radius;
}

/// notch ห้อยจากขอบบน: ตัว notch กว้างเท่าลูก (หักโค้งเว้า [fillet] สองข้างที่ต่อขอบจอ) มุมล่างมน [radius]
class _NotchPaint extends CustomPainter {
  const _NotchPaint(
      {required this.color, required this.fillet, required this.radius});

  final Color color;
  final double fillet;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawPath(shape(size, fillet, radius), Paint()..color = color);

  /// รูป notch: กว้างเท่าลูก หักโค้งเว้าสองข้างที่ต่อขอบจอ มุมล่างมน
  static Path shape(Size size, double f, double r) {
    final w = size.width, h = size.height;
    return Path()
      ..moveTo(0.0, 0.0)
      ..quadraticBezierTo(f, 0.0, f, f)
      ..lineTo(f, h - r)
      ..quadraticBezierTo(f, h, f + r, h)
      ..lineTo(w - f - r, h)
      ..quadraticBezierTo(w - f, h, w - f, h - r)
      ..lineTo(w - f, f)
      ..quadraticBezierTo(w - f, 0.0, w, 0.0)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _NotchPaint old) =>
      old.color != color || old.fillet != fillet || old.radius != radius;
}

/// สายฟ้า 3D ชุดเดียวกับแอปหลัก (overview_bento.dart _StopwatchArt ส่วนสายฟ้า บนรูปแท็บ Fast track)
/// ยกรูปทรง สี แสง และจังหวะ idle มาเหมือนเดิม: แผ่นหนา extrude หน้าเหลือง ขอบขาว ด้านข้างลงเงา
/// idle = หมุนรอบตัว 1 รอบ + เด้ง + ประกายไฟ แล้วพัก 3.2 วิ (พักด้วย Timer ไม่มี ticker ค้าง)
/// (คัดลอกมา ไม่ import ข้ามไฟล์ เพราะของเดิมเป็น private ใน part ของ er_flow_home_widget)
class _Bolt3D extends StatefulWidget {
  const _Bolt3D();

  @override
  State<_Bolt3D> createState() => _Bolt3DState();
}

class _Bolt3DState extends State<_Bolt3D> with SingleTickerProviderStateMixin {
  late final AnimationController _zap = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 950));
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    _zap.forward().whenComplete(_rest);
  }

  void _rest() {
    if (!mounted) return;
    _wait = Timer(const Duration(milliseconds: 3200), () {
      if (!mounted) return;
      _zap.forward(from: 0.0).whenComplete(_rest);
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    _zap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _zap,
        builder: (context, _) =>
            CustomPaint(painter: _BoltArt(_zap.value), size: Size.infinite),
      );
}

typedef _V3 = (double, double, double);

_V3 _v3Add(_V3 a, _V3 b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
_V3 _v3Mul(_V3 a, double k) => (a.$1 * k, a.$2 * k, a.$3 * k);
double _v3Dot(_V3 a, _V3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
_V3 _v3Norm(_V3 a) => _v3Mul(a, 1.0 / math.sqrt(_v3Dot(a, a)));

class _BoltArt extends CustomPainter {
  const _BoltArt(this.zap);

  /// 0..1 จังหวะ idle (0 = นิ่ง)
  final double zap;

  static const _cam = 6.0;
  static const _light = (-0.45, 0.65, 0.62);
  static const _yaw = -0.45, _pitch = 0.3;
  static const _yellow = Color(0xFFFBBC04);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.height * 0.8;
    final o = size.center(Offset.zero);
    final cy = math.cos(_yaw), sy = math.sin(_yaw);
    final cp = math.cos(_pitch), sp = math.sin(_pitch);
    final light = _v3Norm(_light);

    _V3 rot(_V3 p) {
      final x = p.$1 * cy + p.$3 * sy;
      final z = -p.$1 * sy + p.$3 * cy;
      return (x, p.$2 * cp - z * sp, p.$2 * sp + z * cp);
    }

    Offset proj(_V3 p) {
      final r = rot(p);
      final s = _cam / (_cam - r.$3) * k;
      return o + Offset(r.$1 * s, -r.$2 * s);
    }

    bool facing(_V3 p, _V3 n) {
      final r = rot(p), rn = rot(n);
      return _v3Dot(rn, (-r.$1, -r.$2, _cam - r.$3)) > 0;
    }

    Color shade(Color base, _V3 n, {double amb = 0.5}) {
      final d = math.max(0.0, _v3Dot(rot(n), light));
      final l = (amb + (1.0 - amb) * d).clamp(0.0, 1.0);
      final hsl = HSLColor.fromColor(base);
      final dark = hsl
          .withLightness(hsl.lightness * 0.55)
          .withSaturation(math.min(1.0, hsl.saturation * 1.05))
          .toColor();
      return Color.lerp(dark, base, l)!;
    }

    Path poly(List<_V3> pts) =>
        Path()..addPolygon([for (final p in pts) proj(p)], true);

    final up = math.sin(math.pi * zap);
    final spin = Curves.easeInOutCubic.transform(zap) * math.pi * 2;
    final bs = 0.88 * (1.0 + 0.14 * up);
    const bd = 0.17;
    final hop = 0.12 * up;
    final cs = math.cos(spin), ss = math.sin(spin);
    _V3 place(_V3 p) =>
        (p.$1 * cs + p.$3 * ss, hop + p.$2, -p.$1 * ss + p.$3 * cs);
    _V3 turn(_V3 n) => (n.$1 * cs + n.$3 * ss, n.$2, -n.$1 * ss + n.$3 * cs);
    const bolt2d = [
      (0.10, 0.55),
      (-0.32, -0.08),
      (-0.02, -0.08),
      (-0.14, -0.60),
      (0.34, 0.08),
      (0.04, 0.08),
    ];
    final bf = [for (final (x, y) in bolt2d) place((x * bs, y * bs, bd / 2))];
    final bb = [for (final (x, y) in bolt2d) place((x * bs, y * bs, -bd / 2))];
    final sides = <(double, List<_V3>, _V3)>[];
    for (var i = 0; i < bolt2d.length; i++) {
      final j = (i + 1) % bolt2d.length;
      final e = (bolt2d[j].$1 - bolt2d[i].$1, bolt2d[j].$2 - bolt2d[i].$2);
      final n = turn(_v3Norm((e.$2, -e.$1, 0.0)));
      final q = [bf[i], bf[j], bb[j], bb[i]];
      final mid = _v3Mul(_v3Add(q[0], q[2]), 0.5);
      if (!facing(mid, n)) continue;
      sides.add((rot(mid).$3, q, n));
    }
    sides.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, q, n) in sides) {
      canvas.drawPath(
          poly(q), Paint()..color = shade(const Color(0xFFE09B00), n));
    }
    final fn = turn((0.0, 0.0, 1.0));
    final showFront = facing(bf[0], fn);
    final boltFace = poly(showFront ? bf : bb);
    canvas.drawPath(
        boltFace,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = k * 0.06
          ..strokeJoin = StrokeJoin.round);
    canvas.drawPath(
        boltFace,
        Paint()
          ..color = Color.lerp(showFront ? _yellow : const Color(0xFFF2B200),
              const Color(0xFFFFF6CC), 0.6 * up)!);
    final spark = const Interval(0.55, 1.0).transform(zap);
    if (spark > 0.0 && spark < 1.0) {
      final c0 = proj(place((0.0, 0.0, 0.0)));
      final paint = Paint()
        ..color = _yellow.withValues(alpha: 1.0 - spark)
        ..strokeWidth = k * 0.07
        ..strokeCap = StrokeCap.round;
      for (final a in [-0.35, 0.5, 1.35, 2.6]) {
        final d = Offset(math.cos(a), -math.sin(a));
        final r0 = k * (0.42 + 0.28 * spark), r1 = r0 + k * 0.16 * (1 - spark);
        canvas.drawLine(c0 + d * r0, c0 + d * r1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BoltArt o) => o.zap != zap;
}

/// ขั้นหนึ่งในวงล้อไทม์ไลน์: [time] null = สถานะปัจจุบันที่ไม่มีเวลา (ยังไม่ทำ)
class _WheelStep {
  const _WheelStep(this.label, this.time);

  final String label;
  final String? time;
}

/// วงล้อไทม์ไลน์แนวตั้ง (แบบ picker): แถวกลางเด่น บน/ล่างเทาเล็ก
/// เลื่อนลงทีละขั้นทุก 3 วิ ถึงขั้นสุดท้ายแล้วหมุนกลับขั้นแรก วนไปเรื่อย ๆ
/// เริ่มที่ขั้นปัจจุบัน ([start]) · การ์ดถัดไปเลื่อนช้ากว่า 1 วิ ([phase]) ให้ไม่ขยับพร้อมกัน
/// มีเฉพาะสิ่งที่เกิดขึ้นแล้ว + สถานะปัจจุบัน (ไม่มีขั้นอนาคต)
class _StepWheel extends StatefulWidget {
  const _StepWheel({
    required this.steps,
    required this.start,
    required this.tick,
    required this.phase,
    required this.done,
  });

  final List<_WheelStep> steps;
  final int start;
  final ValueListenable<int> tick;
  final int phase;
  final bool done;

  @override
  State<_StepWheel> createState() => _StepWheelState();
}

class _StepWheelState extends State<_StepWheel>
    with SingleTickerProviderStateMixin {
  /// ช่องต่อแถว (แถว 44 + ช่องไฟ 8) · บรรทัดเวลาใต้ชื่อของแถวที่โฟกัส
  static const _slot = 52.0, _timeH = 26.0;

  /// ความทึบของแถว: ห่างกลางไม่เกินหนึ่งแถว = เต็ม · เกินไปอีก 0.35 แถว = หายหมด
  static double _vis(double d) => ((1.35 - d.abs()) / 0.35).clamp(0.0, 1.0);

  /// 1 = แถวกลาง · 0 = ห่างจากกลางตั้งแต่หนึ่งแถวขึ้นไป
  static double _focus(double d) =>
      Curves.easeOut.transform((1.0 - d.abs()).clamp(0.0, 1.0));

  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 550));
  late double _from = _target().toDouble();
  late double _to = _from;

  int _target() {
    final n = widget.steps.length;
    return ((widget.tick.value + widget.phase) ~/ 3 + widget.start) % n;
  }

  void _onTick() {
    final t = _target().toDouble();
    if (t == _to) return;
    _from = _pos;
    _to = t;
    _c.forward(from: 0.0);
  }

  double get _pos =>
      _from + (_to - _from) * Curves.easeInOutCubic.transform(_c.value);

  @override
  void initState() {
    super.initState();
    widget.tick.addListener(_onTick);
  }

  @override
  void didUpdateWidget(covariant _StepWheel old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) {
      old.tick.removeListener(_onTick);
      widget.tick.addListener(_onTick);
    }
  }

  @override
  void dispose() {
    widget.tick.removeListener(_onTick);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.done;
    // ตามภาพร่าง: กลาง = ดำเข้ม ใหญ่ · บน/ล่าง = เทาอ่อน เล็ก (จุดอ่อนกว่าตัวหนังสือ)
    final ink = done ? Colors.white : const Color(0xFF202124);
    final dimDot = done ? const Color(0x73FFFFFF) : const Color(0xFFD0D3D7);
    final dimText = done ? const Color(0xB3FFFFFF) : const Color(0xFF9AA0A6);
    final sub = done ? _kOnDone : _kGrey;
    final lineOn = done ? const Color(0x99FFFFFF) : const Color(0xFFBDC1C6);
    // ไม่ตัดขอบและไม่ใช้ขอบจางแล้ว: เห็นแค่แถวกลาง + บน/ล่างหนึ่งแถว (เต็มตัว)
    // แถวที่ห่างเกินหนึ่งแถวจางหายเร็วระหว่างหมุน ([_vis]) · เส้นมีเฉพาะระหว่างจุดที่เห็น
    // (ผู้ใช้ 2026-12-21 "timeline overflow มันยังมีล้น ๆ แปลก ๆ อยู่เลย": เส้นลากต่อไปหาขั้นที่มองไม่เห็น
    // และขอบจางทำแถวล่างจางครึ่ง ๆ)
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final p = _pos;
          return LayoutBuilder(builder: (context, box) {
            final cy = box.maxHeight / 2;
            final steps = widget.steps;
            final n = steps.length;
            // วางแถวต่อกันจริง: แถวที่โฟกัสขยายที่ให้บรรทัดเวลา แถวอื่นถูกดันออก ไม่ทับกันระหว่างหมุน
            // (ผู้ใช้ 2026-12-21 "overflow content ตรง timeline ยังไม่เลิศไม่เนียนเลย":
            // แบบเดิมเวลาแถวเก่าค้างทับแถวใหม่)
            final ex = [
              for (var i = 0; i < n; i++)
                steps[i].time == null
                    ? 0.0
                    : _timeH * Curves.easeIn.transform(_focus(i - p)),
            ];
            final tops = <double>[];
            var acc = 0.0;
            for (var i = 0; i < n; i++) {
              tops.add(acc);
              acc += _slot + ex[i];
            }
            double mid(int i) => tops[i] + (44.0 + ex[i]) / 2.0;
            final k = p.floor().clamp(0, n - 1);
            final fr = (p - k).clamp(0.0, 1.0);
            final focusY =
                k + 1 < n ? mid(k) + (mid(k + 1) - mid(k)) * fr : mid(k);
            double y(int i) => cy - focusY + tops[i];
            return Stack(clipBehavior: Clip.none, children: [
              // เส้นแนวตั้งของไทม์ไลน์ (ผู้ใช้ "ขอเส้นแนวตั้งของ timeline ด้วย"): ทีละช่วงระหว่างจุดติดกัน
              // ช่วงไหนปลายข้างหนึ่งมองไม่เห็น ช่วงนั้นจางหายตาม
              for (var i = 0; i + 1 < n; i++)
                if (math.min(_vis(i - p), _vis(i + 1 - p)) > 0.0)
                  Positioned(
                    left: 22.0 - 2.0,
                    width: 4.0,
                    top: y(i) + 22.0,
                    height: math.max(0.0, y(i + 1) - y(i)),
                    child: Opacity(
                      opacity: math.min(_vis(i - p), _vis(i + 1 - p)),
                      child: ColoredBox(color: lineOn),
                    ),
                  ),
              for (var i = 0; i < n; i++)
                if (_vis(i - p) > 0.0)
                  _row(steps[i], i - p, y(i), ex[i], ink, dimDot, dimText, sub),
            ]);
          });
        },
      ),
    );
  }

  /// แถวหนึ่ง: [d] = ระยะจากแถวกลาง (0 = กลาง, ±1 = บน/ล่าง)
  /// กลาง: จุด 38 + ชื่อ 30 หนา + เวลาใต้ชื่อ · บน/ล่าง: จุด 24 + ชื่อ 22 เทา
  /// (ผู้ใช้ "ยังไม่เลิศ": แบบแรกเล็กและจางเกิน ไม่เด่นแบบภาพร่าง)
  /// [top] = ขอบบนแถวในวงล้อ · [extra] = ความสูงที่เปิดให้บรรทัดเวลา (0..26)
  Widget _row(_WheelStep st, double d, double top, double extra, Color ink,
      Color dimDot, Color dimText, Color sub) {
    final f = _focus(d); // 1 = กลาง
    final dot = 28.0 + 14.0 * f;
    final fs = 22.0 + 8.0 * f;
    // สีตามสถานะ (ผู้ใช้ 2026-12-21 "สั่งแล้วสีเดิม รอสีฟ้า"): สั่งแล้ว = ดำ · รอรับ = ฟ้า
    // · รายงานผลแล้ว / ทำแล้ว = เขียวเดียวกับการ์ดเสร็จ (ฟ้า 4.5:1 เขียว 6.15:1 บนขาว)
    // การ์ดเขียว: ตัวหนังสือขาวทั้งหมด · จุดฟ้ามีขอบขาวให้แยกจากพื้นเขียว
    final done = widget.done;
    final base = _stColor(st.label);
    final st0 = base == _kDone
        ? (done ? Colors.white : _kDone)
        : (base == _kWait ? _kWait : ink);
    final dotC = Color.lerp(dimDot, st0, f)!;
    final textC = Color.lerp(dimText, done ? Colors.white : st0, f)!;
    final ring = done && st0 != Colors.white;
    final icon = _stIcon(st.label);
    // ไอคอนสีตัดพื้นจุด
    final dotIsLight = dotC.computeLuminance() > 0.5;
    final iconC =
        dotIsLight ? (done ? _kDone : const Color(0xFF5F6368)) : Colors.white;
    final showTime = extra / _timeH;
    return Positioned(
      left: 0.0,
      right: 0.0,
      top: top,
      child: Opacity(
        opacity: _vis(d),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 44.0,
            height: 44.0,
            child: Center(
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotC,
                  border: ring
                      ? Border.all(color: Colors.white, width: 3.0 * f)
                      : null,
                ),
                child: Icon(icon, size: dot * 0.56, color: iconC),
              ),
            ),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 44.0,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(st.label,
                        maxLines: 1,
                        softWrap: false,
                        style: _bs(
                            fs,
                            FontWeight.lerp(
                                FontWeight.w500, FontWeight.w700, f)!,
                            color: textC)),
                  ),
                ),
                // เวลาเปิดตามที่ที่แถวได้ (ตัดส่วนเกิน ไม่ล้นไปทับแถวถัดไป)
                if (extra > 0.0)
                  SizedBox(
                    height: extra,
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topLeft,
                        minHeight: 0.0,
                        maxHeight: _timeH,
                        child: Opacity(
                          opacity: showTime,
                          child: Text(st.time!,
                              style: _bs(20.0, FontWeight.w500, color: sub)
                                  .copyWith(height: 1.2, fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

/// บัตรคิวแบบ flat สไตล์ Duolingo: รูปตั๋ว (รอยบากที่เส้นปะ) พื้นขาว ขอบเทาหนา 3
/// + ขอบล่างทึบ [depth] สีเดียวกับขอบ = ความหนาแบบปุ่ม Duolingo (ไม่มีเงาเบลอ)
class _DuoTicketPaint extends CustomPainter {
  const _DuoTicketPaint(
      {required this.cutX,
      this.notch = 11.0,
      this.radius = 16.0,
      this.d = depth});

  final double cutX;
  final double notch;
  final double radius;

  /// ความหนาขอบล่างของบัตรนี้
  final double d;

  static const double depth = 6.0;
  static const Color edge = Color(0xFFE5E5E5);

  @override
  void paint(Canvas canvas, Size size) {
    final body = Size(size.width, size.height - d);
    final path =
        _TicketClip(notch: notch, radius: radius, cutX: cutX).getClip(body);
    canvas.drawPath(path.shift(Offset(0.0, d)), Paint()..color = edge);
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
        path,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = d >= 6.0 ? 3.0 : 2.0
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _DuoTicketPaint old) =>
      old.cutX != cutX ||
      old.notch != notch ||
      old.radius != radius ||
      old.d != d;
}

/// การ์ดแฟ้มแบบ flat สไตล์ Duolingo: รูปแฟ้ม (หูซ้ายบน) + ขอบล่างทึบ [depth] เป็นความหนา
/// การ์ดขาว = ขอบเทาหนา 3 + ความหนาเทา · การ์ดเสร็จ (เขียว) = ไม่มีขอบ ความหนาเขียวเข้ม
/// (แบบปุ่มสีของ Duolingo) · ไม่มีเงาเบลอ
class _DuoFolderPaint extends CustomPainter {
  const _DuoFolderPaint({required this.done});

  final bool done;

  static const double depth = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Size(size.width, size.height - depth);
    final path =
        const _FolderClip(tabW: 230.0, tabH: 48.0, radius: 28.0).getClip(body);
    // งานเสร็จ = การ์ดขาวเหมือนใบอื่นทุกอย่าง (ผู้ใช้ 2026-12-21 "ไม่เอาสีเขียว gradient ละ เอาขาวเหมือนเพื่อน")
    // บอกว่าเสร็จด้วยป้ายห้อยวงเขียวเครื่องหมายถูก และวงล้อไทม์ไลน์
    // (ลองเขียวทึบทั้งใบ ขอบล่างเขียว และพื้นไล่เขียวแล้ว)
    const edge = _DuoTicketPaint.edge;
    canvas.drawPath(
        path.shift(const Offset(0.0, depth)), Paint()..color = edge);
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
        path,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _DuoFolderPaint old) => old.done != done;
}

/// พื้นแฟ้มใหญ่ที่เปิด: รูปเดียวกับการ์ดแฟ้ม ขนาดหูและมุมเปลี่ยนตามท่าขยาย
class _OpenFolderPaint extends CustomPainter {
  const _OpenFolderPaint(
      {required this.tabW, required this.tabH, required this.radius});

  final double tabW, tabH, radius;

  @override
  void paint(Canvas canvas, Size size) {
    const depth = _DuoFolderPaint.depth;
    final path = _FolderClip(tabW: tabW, tabH: tabH, radius: radius)
        .getClip(Size(size.width, size.height - depth));
    canvas.drawPath(path.shift(const Offset(0.0, depth)),
        Paint()..color = _DuoTicketPaint.edge);
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _OpenFolderPaint old) =>
      old.tabW != tabW || old.tabH != tabH || old.radius != radius;
}

/// พื้นการ์ดแนวกว้าง: ขาว ขอบเทา 3 ความหนาล่างเท่าการ์ดแฟ้ม
class _WideShape extends StatelessWidget {
  const _WideShape();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: _DuoFolderPaint.depth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32.0),
            border: Border.all(color: _DuoTicketPaint.edge, width: 3.0),
            boxShadow: const [
              BoxShadow(
                  color: _DuoTicketPaint.edge,
                  offset: Offset(0.0, _DuoFolderPaint.depth)),
            ],
          ),
        ),
      );
}

/// สถานะกองการ์ดหนึ่งกอง: ตัวขับท่าสลับ + ใบหน้าปัจจุบัน + จำนวนใบ + จังหวะเหลื่อม
class _Deck {
  _Deck(this.c);

  final AnimationController c;
  int front = 0;
  int count = 0;
  int phase = 0;
}

/// ป้ายเตียงมุมขวาบน (ใช้ทั้งหน้าป้ายผู้ป่วยและหน้าเตียงว่าง)
Widget _bedPlateFor(String bed) => Container(
      height: 96.0,
      padding: const EdgeInsets.fromLTRB(14.0, 0.0, 30.0, 0.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: _DuoTicketPaint.edge, width: 3.0),
        boxShadow: const [
          BoxShadow(color: _DuoTicketPaint.edge, offset: Offset(0.0, 6.0)),
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 64.0,
          height: 64.0,
          decoration: BoxDecoration(
            // ฟ้า (ผู้ใช้ 2026-12-21 "เอาสีฟ้า") ชุดเดียวกับป้าย HN
            color: _kDuoBlue,
            borderRadius: BorderRadius.circular(16.0),
            boxShadow: const [
              BoxShadow(color: _kDuoBlueDeep, offset: Offset(0.0, 4.0)),
            ],
          ),
          child: const Icon(Icons.airline_seat_flat_rounded,
              size: 42.0, color: Colors.white),
        ),
        const SizedBox(width: 18.0),
        // "เตียง" อยู่กึ่งกลางความกว้างของเลขเตียง (ผู้ใช้ 2026-12-21 "คำว่าเตียงเอาให้ center กับ text width bedNumber")
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('เตียง',
                style: _bs(24.0, FontWeight.w500, color: _kGrey)
                    .copyWith(height: 1.1)),
            Text(bed,
                style:
                    _bs(52.0, FontWeight.w700, color: const Color(0xFF3C3C3C))
                        .copyWith(height: 1.0)),
          ],
        ),
      ]),
    );

/// ท่าเข้า: จางเข้า + เลื่อนจาก [from] + ขยายจาก [scale] ในช่วง [start]–[end] ของ [a]
/// โครง widget คงเดิมตลอด (จบท่าแล้วไม่สลับโครง ลูกจะได้ไม่ถูกสร้างใหม่ เช่นแถบการ์ดที่กำลังเลื่อน)
Widget _appear(Animation<double> a, double start, double end, Widget child,
        {Offset from = const Offset(0.0, 24.0), double scale = 1.0}) =>
    AnimatedBuilder(
      animation: a,
      child: child,
      builder: (context, c) {
        final t = Curves.easeOutCubic
            .transform(Interval(start, end).transform(a.value));
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: from * (1.0 - t),
            child: Transform.scale(scale: scale + (1.0 - scale) * t, child: c),
          ),
        );
      },
    );
