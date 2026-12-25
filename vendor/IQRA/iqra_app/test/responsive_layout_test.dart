import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:iqra/core/content.dart';
import 'package:iqra/core/quran.dart';
import 'package:iqra/core/translation.dart';
import 'package:iqra/core/updates.dart';
import 'package:iqra/ui/discover/discover.dart';
import 'package:iqra/ui/discover/hadith_detail.dart';
import 'package:iqra/ui/discover/story_screen.dart';
import 'package:iqra/ui/discover/lists.dart';
import 'package:iqra/ui/library.dart';
import 'package:iqra/ui/l10n.dart';
import 'package:iqra/ui/mushaf.dart';
import 'package:iqra/ui/review_screen.dart';
import 'package:iqra/ui/search.dart';
import 'package:iqra/ui/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/core/store.dart';
import 'package:iqra/core/theme.dart';
import 'package:iqra/ui/page_scaffold.dart';
import 'package:iqra/ui/tools/tools.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _viewports = <Size>[
  Size(320, 568), Size(360, 640), Size(375, 667), Size(390, 844),
  Size(414, 896), Size(430, 932), Size(480, 900), Size(600, 960),
  Size(768, 1024), Size(820, 1180), Size(1024, 768), Size(1280, 720),
  Size(1366, 768), Size(1440, 900), Size(1536, 864), Size(1600, 900),
  Size(1920, 1080), Size(2560, 1440), Size(3440, 1440), Size(3840, 2160),
  Size(5120, 900), Size(7680, 900),
];

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
}


const _languages = <String>['en', 'fa', 'ar'];
var _responsiveDataLoaded = false;

Future<void> _loadResponsiveData(WidgetTester tester) async {
  if (_responsiveDataLoaded) return;
  await tester.runAsync(() async {
    await Quran.I.load();
    await Content.I.load();
  });
  _responsiveDataLoaded = true;
}

Future<void> _checkPageInAllLocalesAndWidths(
  WidgetTester tester,
  Widget Function() page, {
  bool withUpdates = false,
}) async {
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await _loadResponsiveData(tester);
  SharedPreferences.setMockInitialValues({});
  final store = await AppStore.open();
  addTearDown(store.dispose);

  for (final language in _languages) {
    store.languageCode = language;
    for (final size in _viewports) {
      _setViewport(tester, size);
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AppStore>.value(value: store),
          ChangeNotifierProvider<TranslationModel>(create: (_) => TranslationModel(store)),
          if (withUpdates) ChangeNotifierProvider<UpdateChecker>(create: (_) => UpdateChecker()),
        ],
        child: MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('fa'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildTheme(kThemes.first.colors),
          home: Directionality(
            textDirection: language == 'en' ? TextDirection.ltr : TextDirection.rtl,
            child: page(),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        tester.takeException(),
        isNull,
        reason: '${language.toUpperCase()} layout at ${size.width.toInt()}px',
      );
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
        SharedPreferences.setMockInitialValues({});
        final store = await AppStore.open();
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
  group('real app pages across every requested width and locale', () {
    testWidgets('Discover screen', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const DiscoverScreen());
    });
    testWidgets('Search screen', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const SearchScreen());
    });
    testWidgets('Tools screen', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const ToolsScreen());
    });
    testWidgets('Library screen', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const LibraryScreen());
    });
    testWidgets('Guide library', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const GuidesScreen());
    });
    testWidgets('Hadith library', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const HadithScreen());
    });
    testWidgets('Hisn library', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const HisnScreen());
    });
    testWidgets('Surah guide', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const SurahGuideScreen());
    });
    testWidgets('Nawawi collection', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const NawawiScreen());
    });
    testWidgets('Morning adhkar', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const AdhkarScreen(kind: 'morning'));
    });
    testWidgets('Review screen', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const ReviewScreen());
    });
    testWidgets('Settings screen', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const SettingsScreen(), withUpdates: true);
    });
    testWidgets('Mushaf page', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const MushafPage(page: 50));
    });
    testWidgets('Story detail and translated deep sections', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const StoryScreen(id: 'adam'));
    });
    testWidgets('Guide detail and translated steps', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const GuideScreen(id: 'wudu'));
    });
    testWidgets('Collection detail', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const CollectionScreen(id: 'quran-duas'));
    });
    testWidgets('Hisn chapter detail', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const HisnChapterScreen(index: 0));
    });
    testWidgets('Hadith detail', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => Builder(builder: (context) {
        final hadith = Content.I.hadith.first as Map<String, dynamic>;
        return HadithDetailScreen(
          title: localizedField(context, hadith, 'title'),
          arabic: hadith['ar'] as String,
          summary: localizedField(context, hadith, 'en'),
          source: localizedField(context, hadith, 'src'),
        );
      }));
    });
    testWidgets('Names of Allah', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const NamesScreen());
    });
    testWidgets('Fasting guide', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const FastingScreen());
    });
    testWidgets('Moments library', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const MomentsScreen());
    });
    testWidgets('Saved items', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const SavedScreen());
    });
    testWidgets('Story shelf', (tester) async {
      await _checkPageInAllLocalesAndWidths(tester, () => const ShelfScreen(id: 'sira'));
    });
  });

}
