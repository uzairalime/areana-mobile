import 'package:arana360/core/widgets/app_loader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('hiding before the first frame does not leave the dialog up', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                AppLoader.instance.show(
                  context,
                  title: 'Opening place',
                  text: 'Please wait...',
                );
                AppLoader.instance.hide();
              },
              child: const Text('open'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Opening place'), findsNothing);
  });

  testWidgets('a visible loader closes when hide is called', (tester) async {
    late BuildContext saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            saved = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    AppLoader.instance.show(
      saved,
      title: 'Opening place',
      text: 'Please wait...',
    );
    await tester.pump();
    expect(find.text('Opening place'), findsOneWidget);

    AppLoader.instance.hide();
    await tester.pump();
    expect(find.text('Opening place'), findsNothing);
  });
}
