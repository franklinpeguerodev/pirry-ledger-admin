import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/branches/data/branch_models.dart';
import 'package:pirry_ledger_admin/features/business_days/data/business_days_repository.dart';
import 'package:pirry_ledger_admin/features/business_days/presentation/business_days_screen.dart';
import 'package:pirry_ledger_admin/features/debts/data/debts_repository.dart';
import 'package:pirry_ledger_admin/features/debts/presentation/debt_detail_screen.dart';
import 'package:pirry_ledger_admin/features/debts/presentation/debts_screen.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/features/notifications/notification_providers.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/core/widgets/app_card.dart';
import 'package:pirry_ledger_admin/core/widgets/status_chip.dart';

import 'operation_fixtures.dart';

class Days extends Fake implements BusinessDaysRepository {
  bool open = true;
  bool reopened = false;
  bool fail = false;
  int closes = 0;
  BusinessDay get day =>
      BusinessDay.fromJson(dayFixture(open: open, reopened: reopened));
  @override
  Future<BusinessDay?> current(String branchId) async => day;
  @override
  Future<BusinessDay> close(String branchId, String id) async {
    closes++;
    if (fail) throw ApiException('Hay facturas inconclusas.', statusCode: 409);
    open = false;
    return day;
  }

  @override
  Future<BusinessDay> reopen(String branchId, String id) async {
    open = true;
    reopened = true;
    return day;
  }
}

class Debts extends Fake implements DebtsRepository {
  int rejected = 0;
  int confirmed = 0;
  bool fail = false;
  bool pending = true;
  @override
  Future<List<DebtSummary>> list({String? branchId}) async => [
    DebtSummary.fromJson({
      ...debtFixture(),
      'branchId': branchId ?? 'sucursal',
      'debtorName': 'Cliente de prueba',
      'outstandingAmount': pending ? 100 : 0,
      'isSettled': !pending,
    }),
  ];

  @override
  Future<DebtSummary> get(String id) async => DebtSummary.fromJson({
    ...debtFixture(),
    'outstandingAmount': pending ? 100 : 50,
    'hasPendingTransfer': pending,
  });
  @override
  Future<DebtHistory> history(String id) async {
    final fixture = historyFixture();
    fixture['payments'][0]['status'] = pending ? 'Registered' : 'Confirmed';
    return DebtHistory.fromJson(fixture);
  }

  @override
  Future<DebtSummary> reject(String id, String paymentId, String reason) async {
    rejected++;
    if (fail) throw ApiException('El pago ya fue resuelto.');
    return get(id);
  }

  @override
  Future<DebtSummary> confirm(String id, String paymentId) async {
    confirmed++;
    pending = false;
    return get(id);
  }
}

class DebtList extends Debts {
  final requests = <(String?, Completer<List<DebtSummary>>)>[];

  @override
  Future<List<DebtSummary>> list({String? branchId}) {
    final request = Completer<List<DebtSummary>>();
    requests.add((branchId, request));
    return request.future;
  }
}

const pendingDebt = DebtSummary(
  invoiceId: 'pendiente',
  branchId: 'sucursal',
  debtorName: 'Roberto',
  outstandingAmount: 100,
  hasPendingTransfer: true,
  isSettled: false,
);

const settledDebt = DebtSummary(
  invoiceId: 'saldada',
  branchId: 'sucursal',
  debtorName: 'María',
  outstandingAmount: 0,
  hasPendingTransfer: false,
  isSettled: true,
);

Widget app({
  required Widget child,
  Days? days,
  Debts? debts,
  double textScale = 1,
  GoRouter? router,
}) => ProviderScope(
  overrides: [
    if (days != null) businessDaysRepositoryProvider.overrideWithValue(days),
    if (debts != null) debtsRepositoryProvider.overrideWithValue(debts),
    reportBranchesProvider.overrideWith(
      (ref) async => [
        const Branch(
          id: 'sucursal',
          name: 'Centro',
          address: '',
          isAll: false,
          active: true,
        ),
      ],
    ),
    notificationInboxProvider.overrideWith((ref) async => []),
    openSalesProvider.overrideWith(
      (ref) async => throw StateError('Sin consulta en esta prueba'),
    ),
  ],
  child: router == null
      ? MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: child,
        )
      : MaterialApp.router(routerConfig: router),
);

Future<void> selectBranch(WidgetTester tester) async {
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Centro').last);
  await tester.pumpAndSettle();
}

void main() {
  for (final size in [
    const Size(360, 800),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets('La lista de deudas conserva datos y acciones en $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        app(child: const DebtsScreen(), debts: Debts(), textScale: 2),
      );
      await tester.pumpAndSettle();

      final customer = find.text('Cliente de prueba');
      await tester.scrollUntilVisible(customer, 100);
      expect(customer, findsOneWidget);
      final debtCard = find.ancestor(
        of: customer,
        matching: find.byType(AppCard),
      );
      expect(
        find.descendant(of: debtCard, matching: find.text('RD\$ 100.00')),
        findsOneWidget,
      );
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('Transferencia pendiente'), findsOneWidget);
      expect(find.byType(StatusChip), findsNWidgets(2));
      expect(
        tester
            .widget<InkWell>(
              find.descendant(of: debtCard, matching: find.byType(InkWell)),
            )
            .onTap,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('El saldo sigue la sucursal y el estado filtra solo las filas', (
    tester,
  ) async {
    final debts = DebtList();
    await tester.pumpWidget(app(child: const DebtsScreen(), debts: debts));
    debts.requests.single.$2.complete([pendingDebt, settledDebt]);
    await tester.pumpAndSettle();

    expect(find.text('Saldo pendiente'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.text('Pendientes'));
    await tester.pumpAndSettle();
    expect(find.text('Roberto'), findsOneWidget);
    expect(find.text('María'), findsNothing);
    await tester.tap(find.text('Saldadas'));
    await tester.pumpAndSettle();
    expect(find.text('Roberto'), findsNothing);
    expect(find.text('María'), findsOneWidget);
    expect(find.text('RD\$ 100.00'), findsOneWidget);
    expect(debts.requests, hasLength(1));

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Centro').last);
    await tester.pump();
    expect(debts.requests.last.$1, 'sucursal');
    expect(find.text('RD\$ 100.00'), findsNothing);
    debts.requests.last.$2.complete([settledDebt]);
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);
    expect(find.text('María'), findsOneWidget);
    expect(find.text('Roberto'), findsNothing);
  });

  testWidgets(
    'Un error al actualizar conserva las deudas y permite reintentar',
    (tester) async {
      final debts = DebtList();
      await tester.pumpWidget(app(child: const DebtsScreen(), debts: debts));
      expect(find.byType(LinearProgressIndicator), findsWidgets);
      debts.requests.single.$2.completeError(ApiException('Consulta fallida.'));
      await tester.pumpAndSettle();
      expect(find.text('Consulta fallida.'), findsOneWidget);
      expect(find.text('Saldo pendiente'), findsNothing);

      await tester.tap(find.text('Reintentar'));
      debts.requests.last.$2.complete([pendingDebt]);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Actualizar deudas'));
      await tester.pump();
      expect(find.text('Roberto'), findsOneWidget);
      debts.requests.last.$2.completeError(
        ApiException('Actualización fallida.'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Actualización fallida.'), findsOneWidget);
      expect(find.text('Roberto'), findsOneWidget);

      await tester.tap(find.text('Reintentar'));
      debts.requests.last.$2.complete([]);
      await tester.pumpAndSettle();
      expect(find.text('Sin deudas para estos filtros.'), findsOneWidget);
      expect(find.text('Roberto'), findsNothing);
    },
  );

  testWidgets('Una respuesta anterior no reemplaza la sucursal elegida', (
    tester,
  ) async {
    final debts = DebtList();
    await tester.pumpWidget(app(child: const DebtsScreen(), debts: debts));
    await tester.pump();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Centro').last);
    await tester.pump();
    expect(debts.requests, hasLength(2));
    expect(debts.requests.last.$1, 'sucursal');

    debts.requests.last.$2.complete([settledDebt]);
    await tester.pumpAndSettle();
    debts.requests.first.$2.complete([pendingDebt]);
    await tester.pumpAndSettle();
    expect(find.text('María'), findsOneWidget);
    expect(find.text('Roberto'), findsNothing);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('Volver del detalle actualiza el saldo de la lista', (
    tester,
  ) async {
    final debts = DebtList();
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const DebtsScreen()),
        GoRoute(
          path: '/debts/:id',
          builder: (_, state) =>
              Scaffold(body: Text(state.pathParameters['id']!)),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      app(child: const DebtsScreen(), debts: debts, router: router),
    );
    debts.requests.single.$2.complete([pendingDebt]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();
    expect(find.text('pendiente'), findsOneWidget);

    router.pop();
    await tester.pump();
    debts.requests.last.$2.complete([settledDebt]);
    await tester.pumpAndSettle();
    expect(debts.requests, hasLength(2));
    expect(find.text('RD\$ 100.00'), findsNothing);
    expect(find.text('María'), findsOneWidget);
  });

  testWidgets(
    'Un cierre rechazado conserva la jornada abierta y permite revisar sus facturas',
    (tester) async {
      final days = Days()..fail = true;
      await tester.pumpWidget(
        app(days: days, child: const BusinessDaysScreen()),
      );
      await tester.pumpAndSettle();
      await selectBranch(tester);
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Cerrar jornada'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Cerrar jornada'));
      await tester.pumpAndSettle();
      expect(days.closes, 0);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(days.closes, 0);
      expect(find.text('Jornada abierta'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Cerrar jornada'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(days.closes, 1);
      expect(days.open, true);
      expect(find.text('Hay facturas inconclusas.'), findsOneWidget);
      expect(find.text('Jornada abierta'), findsOneWidget);
      expect(find.text('Ver facturas de la jornada'), findsOneWidget);
    },
  );

  testWidgets('Cerrar y reabrir muestran la copia confirmada por el servidor', (
    tester,
  ) async {
    final days = Days();
    await tester.pumpWidget(app(days: days, child: const BusinessDaysScreen()));
    await tester.pumpAndSettle();
    await selectBranch(tester);
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Cerrar jornada'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar jornada'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(days.closes, 0);
    expect(find.text('Jornada abierta'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar jornada'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(find.text('Jornada cerrada'), findsOneWidget);
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Reabrir jornada'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Reabrir jornada'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(days.reopened, true);
    expect(find.text('No se pudo completar la operación.'), findsNothing);
    expect(find.text('Jornada reabierta'), findsOneWidget);
    expect(
      find.text('Copia informativa de jornada reabierta.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'El rechazo de un abono exige motivo y conserva el texto ante un error',
    (tester) async {
      final debts = Debts()..fail = true;
      await tester.pumpWidget(
        app(
          debts: debts,
          child: const DebtDetailScreen(id: 'factura'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Rechazar transferencia'));
      await tester.tap(find.text('Rechazar transferencia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(debts.rejected, 0);
      await tester.enterText(find.byType(TextFormField), 'No recibida');
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(debts.rejected, 1);
      expect(debts.pending, true);
      expect(find.text('No recibida'), findsOneWidget);
      expect(find.text('El pago ya fue resuelto.'), findsOneWidget);
    },
  );

  testWidgets(
    'Confirmar un abono recarga el saldo y el historial del servidor',
    (tester) async {
      final debts = Debts();
      await tester.pumpWidget(
        app(
          debts: debts,
          child: const DebtDetailScreen(id: 'factura'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Confirmar transferencia'));
      await tester.tap(find.text('Confirmar transferencia'));
      await tester.pumpAndSettle();
      expect(debts.confirmed, 0);
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(debts.confirmed, 1);
      expect(debts.pending, false);
      expect(find.text('Confirmado'), findsOneWidget);
      expect(find.text('Confirmar transferencia'), findsNothing);
    },
  );
}
