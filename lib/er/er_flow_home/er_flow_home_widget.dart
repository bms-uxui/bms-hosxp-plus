/// หน้าแรกของโมดูล ER — ภาพรวมกระแสงานทั้งห้องเป็นแท่น isometric สี่ขั้น
///
/// อ่านได้ในแวบเดียวว่าตอนนี้คนค้างอยู่ขั้นไหนกี่คน และขั้นไหนเป็นคอขวด
/// แตะที่แท่นเพื่อกางรายชื่อของขั้นนั้นโดยไม่ต้องออกจากหน้า
///
/// ข้อมูลในไฟล์นี้ยังเป็นข้อมูลจำลองทั้งหมด รอต่อกับฐานข้อมูลจริงของ HOSxP
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui show ImageByteFormat, ImageFilter;

import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show
        HitTestResult,
        PipelineOwner,
        RenderMouseRegion,
        RenderProxyBox,
        RenderRepaintBoundary,
        RenderSemanticsGestureHandler;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../er_bed_view/er_room_3d.dart';
import '../er_shared/er_ai.dart';
import '../er_shared/er_speech_dialog.dart';
import '../er_shared/er_smart_fill.dart';
import '../er_shared/er_feedback.dart';
import '../er_login/er_login_widget.dart';
import '../er_shared/er_aura.dart';
import '../er_shared/er_body_map.dart';
import '../er_shared/er_drnote_3d.dart';
import '../er_shared/er_face_3d.dart';
import 'er_detail_tables.dart';
import 'features/register/id_card_camera.dart';
import '../er_shared/er_case_tables.dart';
import '../er_shared/er_cases.dart';
import '../er_shared/er_session.dart';
import '../er_shared/er_form_kb.dart';
import '../er_shared/er_genui.dart';
import '../er_shared/er_master.dart';
import '../er_shared/er_notify.dart';
import '../er_shared/er_pe_templates.dart';
import '../er_shared/er_vitals.dart';

part 'core/theme.dart';
part 'core/models.dart';
part 'features/alerts/alerts.dart';
part 'features/alerts/esi_watch.dart';
part 'tabs/left_panel.dart';
part 'tabs/portrait_shell.dart';
part 'tabs/phase/phase_tab.dart';
part 'sidebar/pinned.dart';
part 'tabs/overview/overview_scene.dart';
part 'features/patient/timeline.dart';
part 'features/assistant/chat.dart';
part 'features/workflow/workflow_panel.dart';
part 'features/workflow/workflow_state.dart';
part 'features/workflow/workflow_blocks.dart';
part 'features/patient/side_board.dart';
part 'features/patient/exam_tab.dart';
part 'features/patient/orders_tab.dart';
part 'features/patient/order_detail.dart';
part 'features/patient/cc_summary.dart';
part 'features/patient/emr_progress.dart';
part 'features/patient/copy_tools.dart';
part 'features/order_template/snake_bite.dart';
part 'features/order_template/template_view.dart';
part 'features/order_template/template_aids.dart';
part 'features/speech/speech.dart';
part 'features/speech/agent.dart';
part 'features/workflow/form_fields.dart';
part 'features/patient/ai_summary.dart';
part 'features/patient/patient_page.dart';
part 'features/patient/body_scene.dart';
part 'tabs/overview/urgent_strip.dart';
part 'sidebar/sidebar.dart';
part 'tabs/overview/overview_tab.dart';
part 'features/patient/form_kb_tab.dart';
part 'features/patient/patient_header.dart';
part 'features/patient/table_view.dart';
part 'features/patient/overview_panel.dart';
part 'features/patient/overview_bento.dart';
part 'features/patient/vs_drawer.dart';
part 'features/patient/f9_drawer.dart';
part 'features/register/register_page.dart';
part 'features/register/face_search.dart';
part 'features/register/triage_page.dart';
part 'features/workflow/workflow_rail.dart';
part 'features/alerts/reminders.dart';
part 'features/patient/follow_tasks.dart';
part 'features/patient/appointments.dart';
part 'features/patient/med_cert.dart';
part 'features/patient/accident_tab.dart';
part 'features/patient/accident.dart';
part 'features/workflow/disposition.dart';
part 'features/workflow/hpi.dart';
part 'features/workflow/pe_templates.dart';
part 'features/workflow/icd9.dart';
part 'features/workflow/dx_assist.dart';
part 'features/workflow/discharge_note.dart';
part 'features/workflow/esi_assist.dart';
part 'features/workflow/step_intro.dart';
part 'core/skeleton.dart';
part 'tabs/phase/observe.dart';
part 'tabs/phase/patient_list.dart';
part 'core/widgets.dart';
part 'core/mock_data.dart';

class ErFlowHomeWidget extends StatefulWidget {
  const ErFlowHomeWidget({super.key});

  static const String routeName = 'Er_Flow_Home';
  static const String routePath = 'erFlowHome';

  @override
  State<ErFlowHomeWidget> createState() => _ErFlowHomeWidgetState();
}

class _ErFlowHomeWidgetState extends State<ErFlowHomeWidget>
    with
        _FeaturesAlertsAlertsState,
        _FeaturesPatientOrderDetailState,
        _FeaturesPatientCcSummaryState,
        _FeaturesPatientEmrProgressState,
        _FeaturesOrderTemplateTemplateViewState,
        _TabsLeftPanelState,
        _TabsPhasePhaseTabState,
        _SidebarPinnedState,
        _TabsOverviewOverviewSceneState,
        _FeaturesPatientTimelineState,
        _FeaturesAssistantChatState,
        _FeaturesWorkflowWorkflowPanelState,
        _FeaturesWorkflowWorkflowStateState,
        _FeaturesWorkflowDxAssistState,
        _FeaturesWorkflowDischargeNoteState,
        _FeaturesWorkflowWorkflowBlocksState,
        _FeaturesPatientSideBoardState,
        _FeaturesPatientExamTabState,
        _FeaturesPatientOrdersTabState,
        _FeaturesSpeechSpeechState,
        _FeaturesSpeechAgentState,
        _FeaturesPatientAiSummaryState,
        _FeaturesPatientPatientPageState,
        _FeaturesPatientBodySceneState,
        _TabsOverviewUrgentStripState,
        _FeaturesPatientFormKbTabState,
        _FeaturesPatientOverviewPanelState,
        _FeaturesWorkflowWorkflowRailState,
        _FeaturesAlertsRemindersState,
        _FeaturesPatientFollowTasksState,
        _FeaturesPatientVsDrawerState,
        _FeaturesPatientF9DrawerState,
        _FeaturesRegisterRegisterPageState,
        _FeaturesRegisterFaceSearchState,
        _FeaturesWorkflowPeTemplatesState {
  /// ช่วงงานที่กางรายชื่ออยู่ ถ้าเป็น null คือดูภาพรวมทั้งห้อง
  _Phase? _open;

  /// HN ของผู้ป่วยที่เลือกอยู่ในฉากสามมิติ null = ใช้คนแรกของช่วงงาน
  String? _sceneHn;

  /// โหมดข้อมูลผู้ป่วย: กล้องเลื่อนไปมองเตียงจากบน แผงซ้ายเป็นกราฟ
  /// ฝั่งขวามีรายการข้อมูลกับเส้นเวลา (Figma node 58-697)
  bool _detail = false;

  /// จุด/เวลาที่เริ่มแตะ (แยกแตะปุ่มออกจากการลาก) สำหรับเสียงปุ่ม
  Offset _fxAt = Offset.zero;
  DateTime _fxT = DateTime(0);

  /// แท็บที่เลือกในแถบบนของหน้ารายละเอียด (ยังเป็นภาพนิ่ง ยกเว้น "ภาพรวม")
  int _detailTab = 0;

  /// แท็บภาพรวม/ตรวจร่างกาย/คำสั่งแพทย์: true = ดูเป็นตาราง
  bool _tableView = false;

  /// จุดอาการที่กำลังเพ่ง แตะที่จุดเพื่อสลับ null = ยังไม่ได้เลือก
  String? _focusSpot;

  /// กำลังโหลดข้อมูลของหน้า/ช่วงงานที่เลือกอยู่ → โชว์ skeleton แทนเนื้อหา
  /// ยังไม่มี API จริง จึงจำลองหน่วงเวลา: เปิดหน้าครั้งแรก 900ms สลับช่วงงาน 500ms
  bool _loading = true;
  int _loadSeq = 0;

  void _simulateLoad(Duration d) {
    final seq = ++_loadSeq;
    setState(() => _loading = true);
    Future.delayed(d, () {
      if (!mounted || seq != _loadSeq) return;
      setState(() => _loading = false);
    });
  }

  @override
  void initState() {
    super.initState();
    // cache รูปใหญ่ขึ้น: ภาพประกอบ ER หลายร้อยรูปเกินค่าเริ่ม (100 MB) = ถอด/ถอดรหัสรูปซ้ำทุกครั้งที่เปลี่ยนหน้า
    // (วัดบนแท็บเล็ต: DestroyImage ~2,000 ครั้งใน 6 วิ ระหว่างเข้า-ออกหน้าผู้ป่วย)
    PaintingBinding.instance.imageCache
      ..maximumSizeBytes = 400 << 20
      ..maximumSize = 3000;
    // responsive (2026-12-02): มือถือ (ด้านสั้น < 600) = แนวตั้ง · แท็บเล็ต = หมุนได้ทุกทิศ
    // (แนวตั้ง < 1000 ใช้ layout แนวตั้ง tabs/portrait_shell.dart · เดิมล็อกแนวนอนทุกเครื่อง)
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final shortest = view.physicalSize.shortestSide / view.devicePixelRatio;
    SystemChrome.setPreferredOrientations(shortest < 600.0
        ? [DeviceOrientation.portraitUp]
        : DeviceOrientation.values);
    _simulateLoad(const Duration(milliseconds: 900));
    ErFormKb.load();
    _loadPeTemplates();
    _remTimer = Timer.periodic(const Duration(seconds: 1), (_) => _remCheck());
    // แจ้งเตือนระดับระบบ: แตะแล้วเปิดผู้ป่วย (หรือรายการแจ้งเตือนถ้าไม่ผูก HN)
    ErNotify.onOpen = _notifyOpen;
    ErNotify.init().then((_) {
      final hn = ErNotify.launchHn;
      ErNotify.launchHn = null;
      if (hn != null && mounted) _notifyOpen(hn);
    });
    // ตัวอย่าง: งานประเมินซ้ำหลังให้ยาที่เหลือ 4 นาที ตั้งเตือนไว้ให้แล้ว
    _reminders.add(_Reminder('670123469', 'ประเมินซ้ำหลังให้ยา 15 นาที',
        DateTime.now().add(const Duration(minutes: 4))));
    _loadPins();
    _loadBoard();
    ErMaster.load().then((_) {
      if (mounted) setState(() {});
    });
    ErSession.instance.addListener(_onSession);
    // พยาบาลคัดกรอง: เข้าหน้าส่งตรวจ/คัดกรองทันทีหลัง login
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _triageLanding();
    });
    // ยังไม่ได้เลือกบทบาท → ไปหน้า login จำลองก่อน
    if (!ErSession.instance.signedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.goNamed(ErLoginWidget.routeName);
      });
    }
  }

  void _onSession() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    if (ErNotify.onOpen == _notifyOpen) ErNotify.onOpen = null;
    _remTimer?.cancel();
    _remTick.dispose();
    _micFrame.dispose();
    _peekHide();
    _footScroll.dispose();
    _chatScroll.dispose();
    _recTimer?.cancel();
    _rec.dispose();
    ErSession.instance.removeListener(_onSession);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // แตะที่ว่างนอกช่องพิมพ์ = ปิดคีย์บอร์ด · เปลี่ยนหน้า/แท็บก็ปิด (กันคีย์บอร์ดค้าง)
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      // เสียง + สั่นเมื่อแตะปุ่ม Material ทุกชนิด (InkWell · IconButton · TextButton · เมนู)
      // ปุ่มพวกนี้ตั้ง cursor แบบ click ไว้ จึงใช้แยกปุ่มออกจากพื้นที่ว่าง
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) {
          _fxAt = e.position;
          _fxT = DateTime.now();
        },
        onPointerUp: (e) {
          if ((e.position - _fxAt).distance > 12.0 ||
              DateTime.now().difference(_fxT).inMilliseconds > 450) {
            return;
          }
          final r = HitTestResult();
          WidgetsBinding.instance
              .hitTestInView(r, e.position, View.of(context).viewId);
          final button = r.path.any((h) =>
              h.target is RenderMouseRegion &&
              (h.target as RenderMouseRegion).cursor ==
                  SystemMouseCursors.click);
          // ทุกอย่างที่กดได้: GestureDetector ที่มี onTap/onLongPress (การ์ด ชิป แถว ตัวเลือก)
          // นับเกิน 1 เพราะ GestureDetector ชั้นนอกสุดนี้ (แตะที่ว่างปิดคีย์บอร์ด) มีอยู่เสมอ
          final taps = r.path
              .where((h) =>
                  h.target is RenderSemanticsGestureHandler &&
                  ((h.target as RenderSemanticsGestureHandler).onTap != null ||
                      (h.target as RenderSemanticsGestureHandler).onLongPress !=
                          null))
              .length;
          if (button || taps > 1) ErFeedback.tap();
        },
        // กดค้างที่ข้อความ = เลือกและคัดลอกได้ทั้งหน้า ER (ผู้ใช้ 2026-12-11 "hold text to select copy")
        // แผ่นล่าง/dialog เป็น route แยก ไม่อยู่ใต้ตัวนี้
        // แถบเมนูเลือกข้อความแบบของแอป (_erSelToolbar ใน portrait_shell.dart) ผู้ใช้ 2026-12-14
        child: SelectionArea(
            contextMenuBuilder: _erSelToolbar,
            onSelectionChanged: (c) => _erSelText = c?.plainText ?? '',
            // ค่าตั้งต้นของแถบสถานะ = ตัวเข้ม · หน้าที่พื้นมืดกำหนดเองข้างใน
            // (เดิมแนวนอนไม่ได้กำหนด หมุนจากแนวตั้งแล้วค้างตัวขาวบนพื้นอ่อน)
            child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle.dark, child: _buildPage(context))),
      ),
    );
  }

  Widget _buildPage(BuildContext context) {
    return Scaffold(
      // คีย์บอร์ดไม่ดันหน้า (dialog/bottom sheet จัดการพื้นที่เอง) กันแผงผู้ช่วยล้น
      resizeToAvoidBottomInset: false,
      backgroundColor: _bg,
      // หน้ารายละเอียดผู้ป่วยเป็นโครงใหม่ทั้งหน้า ไม่มีแถบซ้าย/แผงเดิม
      // ไม่เว้น safe area ด้านล่าง: เนื้อหาลงถึงขอบล่างจอ (แท็บเล็ต)
      // แนวตั้งหน้าหลัก: ฉากหลังหัวภาพรวมยาวขึ้นถึงขอบบนจอ (แถบบนเว้นแถบสถานะเอง: _ptBarTop)
      body: SafeArea(
        top: !_ptEdge,
        bottom: false,
        child: Stack(children: [
          // ฉาก 3D ชั้นเดียวถาวร ใต้เนื้อหาหน้า: เข้า/ออกหน้าผู้ป่วยกรอบฉากบินต่อเนื่อง
          _sceneHost(),
          Positioned.fill(
            // หน้าลงทะเบียนทับเต็มจอ: หยุดวาดฉาก 3D/WebView ข้างหลัง (ไม่โหลดใหม่) ลด raster ทุกเฟรม
            child: Offstage(
              offstage: _regOpen,
              // เปลี่ยนหน้าเตียง ↔ หน้าผู้ป่วย: หน้าจางข้ามกันสั้น ๆ (ฉากอยู่ชั้นล่าง บินกรอบเอง)
              // จางข้ามกันพร้อมกรอบฉากบิน (ฉากอยู่ชั้นล่าง เห็นต่อเนื่องระหว่างหน้าเปลี่ยน)
              // เปลี่ยนหน้าเตียง ↔ หน้าผู้ป่วย: หน้าเตียงคงอยู่ตลอด (ไม่สร้างใหม่ตอนกดกลับ = ไม่สะดุด)
              // หน้าผู้ป่วยจางทับ · ฉากอยู่ชั้นล่าง บินกรอบเอง
              child: _PageCross(
                detail: _detail && _open != null,
                detailPage: () => _open == null
                    ? const SizedBox.shrink()
                    : CallbackShortcuts(
                        bindings: {
                          const SingleActivator(LogicalKeyboardKey.f9): _saveF9,
                        },
                        child: Focus(autofocus: true, child: _detailPage()),
                      ),
                // หน้าภาพรวม: พื้นบอร์ดเต็มแถว (ใต้แผงรายชื่อด้วย) มุมโค้งแผงจึงเห็นพื้นบอร์ดต่อเนื่อง
                // หน้าเตียง: ไม่มีพื้น (ฉาก 3D อยู่ชั้นล่างสุด ต่อเข้าใต้มุมเอง)
                beds: Stack(children: [
                  if (_open == null)
                    Positioned.fill(child: _ovBoardBg(corner: true)),
                  // key: พื้นบอร์ดด้านบนแทรก/หายตอนสลับภาพรวม ↔ ช่วงงาน ต้องจับคู่แถวนี้ให้ถูกตัว
                  // (ไม่งั้นแถบเมนู + แผงถูกสร้างใหม่ทั้งชุด แผ่นแท็บกระโดดไม่เลื่อน)
                  // แนวตั้ง / มือถือ (กว้าง < 1000) = layout แนวตั้งของตัวเอง (tabs/portrait_shell.dart)
                  Positioned.fill(
                      key: const ValueKey('er-home-row'),
                      child: _portrait
                          ? _portraitHome()
                          : Row(
                              children: [
                                // เข้าหน้าผู้ป่วย: แถบเมนู + แผงรายชื่อเลื่อนออกซ้าย
                                _PagePart(
                                    dir: const Offset(-1.0, 0.0),
                                    detail: false,
                                    child: _sideBar()),
                                _PagePart(
                                    dir: const Offset(-1.0, 0.0),
                                    detail: false,
                                    child: _leftPanel()),
                                // ฝั่งขวาเป็นฉากสามมิติเต็มพื้นที่ ชิปด้านบนเปลี่ยนทั้งฉากและแผงซ้าย
                                Expanded(
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: Stack(
                                          children: [
                                            Positioned.fill(
                                                child: _stairScene()),
                                            // กดที่ว่างรอบ ๆ เพื่อปิดการ์ดแจ้งเตือน
                                            if (_alertsOpen)
                                              Positioned.fill(
                                                child: GestureDetector(
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  onTap: () => setState(() =>
                                                      _alertsOpen = false),
                                                ),
                                              ),
                                            Positioned(
                                                right: 16.0,
                                                top: 12.0,
                                                child: _alertBell()),
                                            Positioned(
                                              right: 16.0,
                                              top: 62.0,
                                              child: _alertToasts(),
                                            ),
                                            // การ์ดแจ้งเตือนลอยทับฉาก ไม่กินความกว้างของหน้า
                                            Positioned(
                                              right: 16.0,
                                              top: 62.0,
                                              bottom: 16.0,
                                              child: IgnorePointer(
                                                ignoring: !_alertsOpen,
                                                child: AnimatedSlide(
                                                  offset: _alertsOpen
                                                      ? Offset.zero
                                                      : const Offset(
                                                          0.06, -0.04),
                                                  duration: const Duration(
                                                      milliseconds: 260),
                                                  curve: Curves.easeOutCubic,
                                                  child: AnimatedOpacity(
                                                    opacity:
                                                        _alertsOpen ? 1.0 : 0.0,
                                                    duration: const Duration(
                                                        milliseconds: 220),
                                                    child: _alertCardOverlay(),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            // คำอธิบายสีมีเฉพาะโหมดภาพรวม เลือกช่วงงานแล้ว
                                            // การ์ดผู้ป่วยกินพื้นที่ตรงนั้นแทน
                                            // ตอนซูมก็ซ่อน แผงสรุปมีคำอธิบายสีของตัวเองแล้ว
                                            if (_open == null)
                                              Positioned(
                                                left: 20.0,
                                                bottom: 12.0,
                                                child: IgnorePointer(
                                                  ignoring: _zoom != null,
                                                  child: AnimatedOpacity(
                                                    opacity: _zoom == null
                                                        ? 1.0
                                                        : 0.0,
                                                    duration: const Duration(
                                                        milliseconds: 420),
                                                    curve:
                                                        Curves.easeInOutCubic,
                                                    child: _legend(),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      // แถบผู้ป่วยเร่งด่วนมีเฉพาะโหมดภาพรวม
                                      // เลือกช่วงงานแล้วรายชื่ออยู่ในแผงซ้ายกับการ์ดในฉากอยู่แล้ว
                                      if (_open == null) _urgentStrip(),
                                    ],
                                  ),
                                ),
                              ],
                            ))
                ]),
              ),
            ),
          ),
          // หน้ารายละเอียดผู้ป่วย: ป้ายผู้ใช้บังการ์ดคอลัมน์ซ้าย ซ่อนไว้
          // แนวตั้ง: ผู้ใช้อยู่ที่แถบบนแล้ว ไม่มีป้ายลอยมุมซ้ายล่าง
          if (!(_detail && _open != null) && !_portrait)
            Positioned(left: 12.0, bottom: 10.0, child: _userChip()),
          // หน้าผู้ป่วย: การแจ้งเตือนระดับแอปชุดเดียวกับหน้าภาพรวม (toast + รายการ)
          if (_detail && _open != null) ...[
            if (_alertsOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _alertsOpen = false),
                ),
              ),
            Positioned(right: 16.0, top: 64.0, child: _alertToasts()),
            Positioned(
              // เปิดจากปุ่มแจ้งเตือนมุมซ้ายล่าง: การ์ดลอยข้างปุ่ม
              left: 76.0,
              top: 64.0,
              bottom: 16.0,
              child: IgnorePointer(
                ignoring: !_alertsOpen,
                child: AnimatedOpacity(
                  opacity: _alertsOpen ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 220),
                  child: _alertCardOverlay(),
                ),
              ),
            ),
          ],
          // หน้าลงทะเบียนผู้ป่วยใหม่ทับทั้งจอ
          if (_regOpen) Positioned.fill(child: _registerPage()),
          // ผลสแกนหน้าผู้ป่วย ลอยทับทุกหน้า
          if (_faceOpen) Positioned.fill(child: _faceOverlay()),
        ]),
      ),
    );
  }
}
