import 'package:arana360/core/consts/app_strings.dart';
import 'package:arana360/core/widgets/app_exit_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('exit dialog stays closed until Exit is confirmed', (
    tester,
  ) async {
    var exited = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () async {
                exited = await showAppExitDialog(context);
              },
              child: const Text('ask'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.exitAppTitle), findsOneWidget);
    expect(find.text(AppStrings.exitAppMessage), findsOneWidget);
    expect(find.byType(ScaleTransition), findsWidgets);

    await tester.tap(find.text(AppStrings.stayInApp));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.exitAppTitle), findsNothing);
    expect(exited, isFalse);

    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.exitApp));
    await tester.pumpAndSettle();
    expect(exited, isTrue);
  });
}
