// เว็บ GitHub Pages: แอปเฉพาะ ER (ผู้ใช้ 2026-12-03 "สำหรับ ER อย่างเดียว")
// คอมไพล์แค่ ER login + ER flow home (ไม่รวม IPD/OPD/หน้า login หลัก)
// build เร็วขึ้น ไฟล์เว็บเล็กลง · แอปบนเครื่องยังใช้ lib/main.dart ตามเดิม
// build: flutter build web -t lib/main_er_web.dart (ดู .github/workflows/deploy.yml)
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import 'er/er_flow_home/er_flow_home_widget.dart';
import 'er/er_login/er_login_widget.dart';
import 'er/er_shared/er_net_status.dart';
import 'posthog/posthog.dart';
import 'web_ipad_frame.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupPostHog();
  GoRouter.optionURLReflectsImperativeAPIs = true;
  usePathUrlStrategy();
  runApp(PostHogWidget(child: const ErWebApp()));
}

/// เส้นทางเท่าที่ ER ใช้ (ชื่อและ path เดียวกับ lib/flutter_flow/nav/nav.dart)
/// หน้าอื่น / path ที่ไม่รู้จัก = กลับไปหน้าเข้าสู่ระบบ ER
final GoRouter _erRouter = GoRouter(
  initialLocation: '/${ErLoginWidget.routePath}',
  observers: [PosthogObserver()],
  redirect: (context, state) {
    final p = state.uri.path;
    if (p == '/${ErLoginWidget.routePath}' ||
        p == '/${ErFlowHomeWidget.routePath}') {
      return null;
    }
    return '/${ErLoginWidget.routePath}';
  },
  routes: [
    GoRoute(
      name: ErLoginWidget.routeName,
      path: '/${ErLoginWidget.routePath}',
      builder: (context, state) => const ErLoginWidget(),
    ),
    GoRoute(
      name: ErFlowHomeWidget.routeName,
      path: '/${ErFlowHomeWidget.routePath}',
      builder: (context, state) => ErFlowHomeWidget(),
    ),
  ],
);

/// ลากเลื่อนด้วยเมาส์ได้เหมือนนิ้ว (เหมือน MyAppScrollBehavior ใน main.dart)
class _ErWebScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
      };
}

class ErWebApp extends StatelessWidget {
  const ErWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'HOSxP Plus V5',
      scrollBehavior: _ErWebScrollBehavior(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', '')],
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: false,
        fontFamily: 'NotoSansThai',
      ),
      routerConfig: _erRouter,
      builder: (context, child) => WebIpadFrame(
          child: ErNetStatus(child: child ?? const SizedBox.shrink())),
    );
  }
}
