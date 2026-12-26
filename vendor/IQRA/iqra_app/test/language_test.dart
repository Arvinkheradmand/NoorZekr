import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:iqra/core/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'iqra-flutter-state': '{"appLanguage":"en","tr1":"en.sahih"}',
    });
  });

  test('selecting Persian switches the verse translation to Persian', () async {
    final store = await AppStore.open();

    store.languageCode = 'fa';

    expect(store.languageCode, 'fa');
    expect(store.translationId, 'fa.makarem');
  });

  test('selecting Arabic keeps the Arabic interface locale', () async {
    final store = await AppStore.open();

    store.languageCode = 'ar';

    expect(store.languageCode, 'ar');
    // Arabic UI intentionally suppresses the extra translation in the reader.
    expect(store.translationId, 'en.sahih');
  });

  test('switching back to English restores the default English translation', () async {
    final store = await AppStore.open();

    store.languageCode = 'fa';
    store.languageCode = 'en';

    expect(store.languageCode, 'en');
    expect(store.translationId, 'en.sahih');
  });

  test('unsupported interface languages are ignored', () async {
    final store = await AppStore.open();

    store.languageCode = 'xx';

    expect(store.languageCode, 'en');
    expect(store.translationId, 'en.sahih');
  });
}
