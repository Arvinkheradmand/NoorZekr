import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/core/store.dart';
import 'package:iqra/core/quran.dart';
import 'package:iqra/core/updates.dart';
import 'package:iqra/core/theme.dart';
import 'package:iqra/ui/page_scaffold.dart';
import 'package:iqra/ui/plan_screen.dart';
import 'package:iqra/ui/settings.dart';
import 'package:iqra/ui/tools/prayer_screen.dart';
import 'package:iqra/ui/tools/qibla_screen.dart';
import 'package:iqra/ui/tools/city_picker.dart';
import 'package:iqra/ui/welcome.dart';
import 'package:iqra/ui/tools/tools.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

const _viewports = <Size>[
  Size(320, 568), Size(360, 640), Size(375, 667), Size(390, 844),
  Size(414, 896), Size(430, 932), Size(480, 900), Size(600, 960),
  Size(768, 1024), Size(820, 1180), Size(1024, 768), Size(1280, 720),
  Size(1366, 768), Size(1440, 900), Size(1536, 864), Size(1600, 900),
  Size(1920, 1080), Size(2560, 1440), Size(3440, 1440), Size(3840, 2160),
  Size(5120, 2880), Size(7680, 4320),
];

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
}

Future<AppStore> _openStore({String language = 'en', Place? place}) async {
  final state = <String, dynamic>{'appLanguage': language};
  if (language == 'fa') state['tr1'] = 'fa.makarem';
  if (place != null) state['place'] = place.toJson();
  SharedPreferences.setMockInitialValues({'iqra-flutter-state': jsonEncode(state)});
  return AppStore.open();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    tzdata.initializeTimeZones();
    await Quran.I.load();
  });

  group('responsive page scaffold', () {
    for (final size in _viewports) {
      testWidgets('keeps title, actions and page content inside ${size.width.toInt()}px', (tester) async {
        _setViewport(tester, size);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(kThemes.first.colors),
          home: LargePage(
            title: 'A deliberately long translated page heading',
            subtitle: 'A long explanatory subtitle that must wrap without pushing controls outside the viewport',
            leading: IconButton(onPressed: () {}, icon: const Icon(Icons.arrow_back)),
            actions: [
              IconButton(onPressed: () {}, icon: const Icon(Icons.search)),
              IconButton(onPressed: () {}, icon: const Icon(Icons.settings)),
            ],
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: List.generate(12, (i) => SizedBox(
                      width: size.width < 600 ? size.width - 64 : 220,
                      child: Card(child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text('Responsive content item $i with a longer description that may wrap to several lines.'),
                      )),
                    )),
                  ),
                ),
              ),
            ],
          ),
        ));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('tasbih screen layout', () {
    for (final size in _viewports) {
      testWidgets('does not overflow at ${size.width.toInt()}px', (tester) async {
        _setViewport(tester, size);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = await _openStore();
        addTearDown(store.dispose);
        await tester.pumpWidget(MultiProvider(
          providers: [ChangeNotifierProvider<AppStore>.value(value: store)],
          child: MaterialApp(
            theme: buildTheme(kThemes.first.colors),
            home: const TasbihScreen(),
          ),
        ));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Khatam plan RTL layout', () {
    for (final size in _viewports) {
      for (final language in const ['en', 'fa', 'ar']) {
        testWidgets('renders $language without overflow at ${size.width.toInt()}px', (tester) async {
          _setViewport(tester, size);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final store = await _openStore(language: language);
          addTearDown(store.dispose);
          await tester.pumpWidget(MultiProvider(
            providers: [ChangeNotifierProvider<AppStore>.value(value: store)],
            child: MaterialApp(
              theme: buildTheme(kThemes.first.colors),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: const PlanScreen(),
              ),
            ),
          ));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(tester.takeException(), isNull);
          expect(find.text(language == 'fa' ? 'یک هفته' : 'أسبوع واحد'), findsOneWidget);
        });
      }
    }
  });

  group('settings and prayer screen layouts', () {
    for (final size in _viewports) {
      for (final language in const ['en', 'fa', 'ar']) {
        testWidgets('settings page $language at ${size.width.toInt()}px', (tester) async {
          _setViewport(tester, size);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          SharedPreferences.setMockInitialValues({});
          final store = await AppStore.open();
          store.languageCode = language;
          final updates = UpdateChecker();
          addTearDown(store.dispose);
          addTearDown(updates.dispose);
          await tester.pumpWidget(MultiProvider(
            providers: [
              ChangeNotifierProvider<AppStore>.value(value: store),
              ChangeNotifierProvider<UpdateChecker>.value(value: updates),
            ],
            child: MaterialApp(
              theme: buildTheme(kThemes.first.colors),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: const SettingsScreen(),
              ),
            ),
          ));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(tester.takeException(), isNull);
        });

        testWidgets('prayer page $language at ${size.width.toInt()}px', (tester) async {
          _setViewport(tester, size);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final store = await _openStore(language: language, place: const Place('Tehran', 'Iran', 35.7, 51.4, 'UTC'));
          addTearDown(store.dispose);
          await tester.pumpWidget(MultiProvider(
            providers: [ChangeNotifierProvider<AppStore>.value(value: store)],
            child: MaterialApp(
              theme: buildTheme(kThemes.first.colors),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: const PrayerScreen(),
              ),
            ),
          ));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('Qibla and city picker RTL layouts', () {
    for (final size in _viewports) {
      for (final language in const ['en', 'fa', 'ar']) {
        testWidgets('Qibla page $language at ${size.width.toInt()}px', (tester) async {
          _setViewport(tester, size);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          SharedPreferences.setMockInitialValues({});
          final store = await AppStore.open();
          store.languageCode = language;
          store.place = const Place('Tehran', 'Iran', 35.7, 51.4, 'UTC');
          addTearDown(store.dispose);
          await tester.pumpWidget(MultiProvider(
            providers: [ChangeNotifierProvider<AppStore>.value(value: store)],
            child: MaterialApp(
              theme: buildTheme(kThemes.first.colors),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: const QiblaScreen(),
              ),
            ),
          ));
          await tester.pump();
          expect(tester.takeException(), isNull);
        });

        testWidgets('city picker $language at ${size.width.toInt()}px', (tester) async {
          _setViewport(tester, size);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          SharedPreferences.setMockInitialValues({});
          final store = await AppStore.open();
          store.languageCode = language;
          addTearDown(store.dispose);
          await tester.pumpWidget(MultiProvider(
            providers: [ChangeNotifierProvider<AppStore>.value(value: store)],
            child: MaterialApp(
              theme: buildTheme(kThemes.first.colors),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(body: CityPicker(onPick: (_) {})),
              ),
            ),
          ));
          await tester.pump();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('welcome screen RTL layout', () {
    for (final size in _viewports) {
      for (final language in const ['en', 'fa', 'ar']) {
        testWidgets('renders onboarding in $language at ${size.width.toInt()}px', (tester) async {
          _setViewport(tester, size);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          SharedPreferences.setMockInitialValues({});
          final store = await AppStore.open();
          store.languageCode = language;
          addTearDown(store.dispose);
          await tester.pumpWidget(MultiProvider(
            providers: [ChangeNotifierProvider<AppStore>.value(value: store)],
            child: MaterialApp(
              theme: buildTheme(kThemes.first.colors),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: WelcomeFlow(onDone: () {}),
              ),
            ),
          ));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
