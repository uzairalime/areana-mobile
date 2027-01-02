import 'package:arana360/core/consts/app_colors.dart';
import 'package:arana360/core/theme/app_theme.dart';
import 'package:arana360/core/widgets/app_text_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('read-only email stays readable and shows a focus border', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'player@arena.test');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppTextField(
            label: 'Email',
            controller: controller,
            icon: Icons.mail_outline_rounded,
            hint: 'you@example.com',
            readOnly: true,
          ),
        ),
      ),
    );

    expect(find.text('player@arena.test'), findsOneWidget);

    final field = find.byType(TextFormField);
    await tester.tap(field);
    await tester.pump();

    final decorator = tester.widget<InputDecorator>(
      find.descendant(of: field, matching: find.byType(InputDecorator)),
    );
    expect(decorator.isFocused, isTrue);
    final focused = decorator.decoration.focusedBorder! as OutlineInputBorder;
    expect(focused.borderSide.color, AppColors.primary);
    expect(focused.borderSide.width, greaterThanOrEqualTo(1.5));

    await tester.enterText(field, 'changed@arena.test');
    await tester.pump();
    expect(controller.text, 'player@arena.test');
  });
}
