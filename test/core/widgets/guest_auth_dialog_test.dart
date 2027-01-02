import 'package:arana360/core/consts/app_colors.dart';
import 'package:arana360/core/services/locator.dart';
import 'package:arana360/core/services/session_cubit.dart';
import 'package:arana360/core/services/session_store.dart';
import 'package:arana360/core/theme/app_theme.dart';
import 'package:arana360/core/widgets/guest_auth_dialog.dart';
import 'package:arana360/features/auth/cubit/auth_client.dart';
import 'package:arana360/features/auth/cubit/auth_cubit.dart';
import 'package:arana360/features/auth/cubit/auth_repository.dart';
import 'package:arana360/features/auth/model/auth_session.dart';
import 'package:arana360/features/auth/model/user_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<SessionCubit> pumpHost(
    WidgetTester tester, {
    required GuestAuthReason reason,
  }) async {
    final session = SessionCubit(
      SessionStore(secureStorage: InMemorySecureStorage()),
    );
    addTearDown(session.close);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: session,
          child: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showGuestAuthDialog(context, reason: reason),
                child: const Text('open'),
              );
            },
          ),
        ),
      ),
    );
    return session;
  }

  testWidgets('guest chat dialog uses the delete-account scale animation', (
    tester,
  ) async {
    await pumpHost(tester, reason: GuestAuthReason.chat);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to chat'), findsOneWidget);
    expect(find.text('Continue with email'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.byType(ScaleTransition), findsWidgets);
    expect(find.byType(FadeTransition), findsWidgets);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to chat'), findsNothing);
  });

  testWidgets('continue with email opens the create-account step', (
    tester,
  ) async {
    await pumpHost(tester, reason: GuestAuthReason.notifications);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to see alerts'), findsOneWidget);

    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(
      find.text('Enter your email and we will send a login code.'),
      findsOneWidget,
    );
  });

  testWidgets('email field is editable and shows a focus border', (
    tester,
  ) async {
    await getIt.reset();
    addTearDown(getIt.reset);
    final store = SessionStore(secureStorage: InMemorySecureStorage());
    final session = SessionCubit(store);
    addTearDown(session.close);
    getIt.registerSingleton<SessionStore>(store);
    getIt.registerSingleton<SessionCubit>(session);
    getIt.registerFactory<AuthCubit>(
      () => AuthCubit(AuthRepository(AuthClient(Dio()), session, store)),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider.value(
          value: session,
          child: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showGuestAuthDialog(
                  context,
                  reason: GuestAuthReason.notifications,
                ),
                child: const Text('open'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();

    final field = find.byType(TextFormField);
    expect(field, findsOneWidget);
    final editable = find.descendant(
      of: field,
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(editable).readOnly, isFalse);

    await tester.tap(field);
    await tester.pump();
    await tester.enterText(field, 'player@arena.test');
    await tester.pump();

    expect(find.text('player@arena.test'), findsOneWidget);

    final decorator = tester.widget<InputDecorator>(
      find.descendant(of: field, matching: find.byType(InputDecorator)),
    );
    expect(decorator.isFocused, isTrue);
    final focused = decorator.decoration.focusedBorder;
    expect(focused, isA<OutlineInputBorder>());
    final outline = focused! as OutlineInputBorder;
    expect(outline.borderSide.color, AppColors.primary);
    expect(outline.borderSide.width, greaterThanOrEqualTo(1.5));
  });

  testWidgets('signed-in players skip the guest dialog', (tester) async {
    final session = await pumpHost(tester, reason: GuestAuthReason.chat);
    await session.applySession(
      const AuthSession(
        accessToken: 'token',
        user: UserModel(id: 'u1', name: 'Ali', email: 'ali@arena.test'),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to chat'), findsNothing);
  });
}
