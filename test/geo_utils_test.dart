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
        resolveMarkerCourse(
          gpsCourse: 0,
          speed: 10,
          animationBearing: 180,
          lastMovementBearing: 90,
        ),
        180,
      );
    });

    test('uses last movement bearing when moving and GPS course is 0', () {
      expect(
        resolveMarkerCourse(
          gpsCourse: 0,
          speed: 12,
          lastMovementBearing: 180,
        ),
        180,
      );
    });

    test('falls back to GPS course when stopped', () {
      expect(
        resolveMarkerCourse(
          gpsCourse: 45,
          speed: 0,
          lastMovementBearing: 180,
        ),
        45,
      );
    });

    test('falls back to GPS course with no movement history', () {
      expect(
        resolveMarkerCourse(gpsCourse: 90, speed: 5),
        90,
      );
    });
  });
}
