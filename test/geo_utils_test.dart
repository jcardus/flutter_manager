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

  group('resolveMarkerCourse', () {
    test('prefers animation bearing while sliding', () {
      expect(
        resolveMarkerCourse(gpsCourse: 0, animationBearing: 180),
        180,
      );
    });

    test('uses GPS course when animation ends, even if 0', () {
      expect(resolveMarkerCourse(gpsCourse: 0), 0);
      expect(resolveMarkerCourse(gpsCourse: 90), 90);
    });
  });
}
