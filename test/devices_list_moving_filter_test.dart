import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager/l10n/app_localizations.dart';
import 'package:manager/models/device.dart';
import 'package:manager/models/position.dart';
import 'package:manager/widgets/devices_list_view.dart';

Position _pos(int deviceId, double speed) => Position(
      id: deviceId,
      deviceId: deviceId,
      fixTime: DateTime(2026, 1, 1),
      serverTime: DateTime(2026, 1, 1),
      valid: true,
      latitude: 0,
      longitude: 0,
      altitude: 0,
      speed: speed,
      course: 0,
    );

void main() {
  testWidgets('Moving header filters to devices with speed > 0', (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: DevicesListView(
          devices: {
            1: Device(id: 1, name: 'Parked', status: 'online'),
            2: Device(id: 2, name: 'Moving Car', status: 'online'),
            3: Device(id: 3, name: 'Offline Mover', status: 'offline'),
          },
          positions: {
            1: _pos(1, 0),
            2: _pos(2, 12),
            3: _pos(3, 8),
          },
        ),
      ),
    ));

    expect(find.text('Parked'), findsOneWidget);
    expect(find.text('Moving Car'), findsOneWidget);
    expect(find.text('Offline Mover'), findsOneWidget);

    await tester.tap(find.text('Moving'));
    await tester.pumpAndSettle();

    expect(find.text('Parked'), findsNothing);
    expect(find.text('Moving Car'), findsOneWidget);
    expect(find.text('Offline Mover'), findsOneWidget);
  });

  testWidgets('Moving stacks with Online status filter', (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: DevicesListView(
          devices: {
            1: Device(id: 1, name: 'Parked', status: 'online'),
            2: Device(id: 2, name: 'Moving Car', status: 'online'),
            3: Device(id: 3, name: 'Offline Mover', status: 'offline'),
          },
          positions: {
            1: _pos(1, 0),
            2: _pos(2, 12),
            3: _pos(3, 8),
          },
        ),
      ),
    ));

    await tester.tap(find.text('Online'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Moving'));
    await tester.pumpAndSettle();

    expect(find.text('Parked'), findsNothing);
    expect(find.text('Moving Car'), findsOneWidget);
    expect(find.text('Offline Mover'), findsNothing);
  });
}
