import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/storage/secure_token_storage.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';
import 'package:pirry_ledger_admin/app.dart';

class MemoryStorage extends Fake implements SecureTokenStorage {}

class RestoreController extends AuthController {
  RestoreController(Ref ref) : super(MemoryStorage(), ref);
  int attempts = 0;

  @override
  Future<void> init() async {
    attempts++;
    state = const AuthState(error: 'No se pudo conectar.');
  }
}

void main() {
  testWidgets('La restauración permite reintentar y abrir el acceso', (
    tester,
  ) async {
    late RestoreController controller;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => controller = RestoreController(ref),
          ),
        ],
        child: const PirryLedgerAdminApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No se pudo conectar.'), findsOneWidget);
    expect(controller.attempts, 1);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(controller.attempts, 2);
    await tester.tap(find.text('Ir al inicio de sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar al panel'), findsOneWidget);
  });
}
