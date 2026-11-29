import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager/l10n/app_localizations.dart';
import 'package:manager/widgets/map/style_selector.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildSelector({
    int selectedStyleIndex = 0,
    bool geofencesLayer = false,
    bool currentLocationLayer = false,
    bool locatingCurrentLocation = false,
    VoidCallback? onZoomIn,
    VoidCallback? onZoomOut,
    ValueChanged<int>? onStyleSelected,
    VoidCallback? onLayerSelected,
    VoidCallback? onCurrentLocationSelected,
  }) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Stack(
          children: [
            MapStyleSelector(
              selectedStyleIndex: selectedStyleIndex,
              mapReady: true,
              onStyleSelected: onStyleSelected ?? (_) {},
              geofencesLayer: geofencesLayer,
              onLayerSelected: onLayerSelected ?? () {},
              onZoomIn: onZoomIn ?? () {},
              onZoomOut: onZoomOut ?? () {},
              currentLocationLayer: currentLocationLayer,
              locatingCurrentLocation: locatingCurrentLocation,
              onCurrentLocationSelected: onCurrentLocationSelected ?? () {},
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('collapsed menu shows layers toggle and is not hittable', (tester) async {
    await tester.pumpWidget(buildSelector());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.layers_outlined), findsOneWidget);
    // Panel stays mounted for the expand animation, but is clipped/ignoring input.
    expect(find.text('My location').hitTestable(), findsNothing);
    expect(find.text('Roads').hitTestable(), findsNothing);
  });

  testWidgets('expands and collapses with layers toggle', (tester) async {
    await tester.pumpWidget(buildSelector());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.layers_outlined));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.text('My location').hitTestable(), findsOneWidget);
    expect(find.text('Roads').hitTestable(), findsOneWidget);
    expect(find.text('Geofences').hitTestable(), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.layers_outlined), findsOneWidget);
    expect(find.text('My location').hitTestable(), findsNothing);
  });

  testWidgets('zoom and style actions fire when expanded', (tester) async {
    var zoomIn = 0;
    var styleIndex = -1;

    await tester.pumpWidget(buildSelector(
      onZoomIn: () => zoomIn++,
      onStyleSelected: (index) => styleIndex = index,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.layers_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(zoomIn, 1);

    await tester.tap(find.text('Satellite'));
    await tester.pump();
    expect(styleIndex, 1);
  });
}
