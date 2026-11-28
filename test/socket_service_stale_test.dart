import 'package:flutter_test/flutter_test.dart';
import 'package:manager/services/socket_service.dart';

void main() {
  test('staleAfter is two minutes', () {
    expect(SocketService.staleAfter, const Duration(minutes: 2));
  });

  test('pingInterval is thirty seconds', () {
    expect(SocketService.pingInterval, const Duration(seconds: 30));
  });
}
