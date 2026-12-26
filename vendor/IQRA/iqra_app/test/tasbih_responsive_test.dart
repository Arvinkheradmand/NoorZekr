import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/ui/tools/tools.dart';

void main() {
  group('Tasbih responsive counter sizing', () {
    for (final width in <double>[120, 144, 160, 180, 240, 320, 360, 600, 768, 1024, 1440]) {
      test('fits a viewport of ${width.toInt()} logical pixels', () {
        final diameter = tasbihCounterDiameter(width, availableHeight: 900);
        expect(diameter, lessThanOrEqualTo(width - 48));
        expect(diameter, greaterThanOrEqualTo(0));
        expect(diameter, lessThanOrEqualTo(420));
        if (width >= 168) expect(diameter, greaterThanOrEqualTo(120));
      });
    }
    test('shrinks to fit a short landscape viewport', () {
      final diameter = tasbihCounterDiameter(320, availableHeight: 180);
      expect(diameter, lessThanOrEqualTo(180 * 0.52));
      expect(diameter, lessThanOrEqualTo(272));
    });
  });
}
