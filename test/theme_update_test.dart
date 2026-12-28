import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:msg/core/theme.dart';
import 'package:msg/services/theme_service.dart';
import 'package:msg/services/update_service.dart';
import 'package:msg/widgets/update_dialog.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('version compare', () {
    expect(UpdateService.isNewer('1.4.0', '1.3.0'), isTrue);
    expect(UpdateService.isNewer('1.10.0', '1.9.9'), isTrue);
    expect(UpdateService.isNewer('1.4.0', '1.4.0'), isFalse);
    expect(UpdateService.isNewer('1.3.9', '1.4.0'), isFalse);
    expect(UpdateService.isNewer('v2.0', '1.9.9'), isTrue);
    expect(UpdateService.isNewer('1.4.0', '1.4.0+5'), isFalse);
  });

  testWidgets('theme controller switches light and dark', (tester) async {
    await tester.pumpWidget(ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) => MaterialApp(
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeController.instance.mode,
        home: Builder(
          builder: (context) {
            final p = AppPalette.of(context);
            return Scaffold(
              backgroundColor: p.page,
              body: Text('bg', style: TextStyle(color: p.ink)),
            );
          },
        ),
      ),
    ));

    await ThemeController.instance.setMode(ThemeMode.light);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final lightBg = tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor;
    expect(lightBg, AppPalette.light.page);

    await ThemeController.instance.setMode(ThemeMode.dark);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final darkBg = tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor;
    expect(darkBg, AppPalette.dark.page);
    expect(darkBg, isNot(lightBg));

    await ThemeController.instance.setMode(ThemeMode.system);
    await tester.pump();
  });

  testWidgets('update dialog has Later and Update Now', (tester) async {
    var closed = '';
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(Brightness.light),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                await showUpdateDialog(
                  context,
                  const AppUpdate(
                    version: '9.9.9',
                    notes: '• New thing\n• Another thing',
                    pageUrl: 'https://example.com',
                  ),
                );
                closed = 'dialog closed';
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Update available'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    expect(find.text('Update Now'), findsOneWidget);
    expect(find.textContaining('Daily News 9.9.9 is ready'), findsOneWidget);
    expect(find.textContaining('New thing'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Update available'), findsNothing);
    expect(closed, 'dialog closed');
  });
}
