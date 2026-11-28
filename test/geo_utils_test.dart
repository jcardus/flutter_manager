import 'package:flutter_test/flutter_test.dart';
import 'package:manager/utils/geo_utils.dart';

void main() {
  group('calculateBearing', () {
    test('due north', () {
      expect(calculateBearing(0, 0, 1, 0), closeTo(0, 0.01));
    });

    test('due east', () {
      expect(calculateBearing(0, 0, 0, 1), closeTo(90, 0.01));
    });

    test('due south', () {
      expect(calculateBearing(1, 0, 0, 0), closeTo(180, 0.01));
    });

    test('due west', () {
      expect(calculateBearing(0, 1, 0, 0), closeTo(270, 0.01));
    });
  });
}
