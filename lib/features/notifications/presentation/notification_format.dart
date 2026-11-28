import 'package:pirry_ledger_core/core/http/api_exception.dart';

String notificationDate(DateTime value) =>
    '${value.toUtc().subtract(const Duration(hours: 4)).toString().substring(0, 19)} (RD)';

String notificationError(Object error) => error is ApiException
    ? error.message
    : 'No se pudo completar la operación.';
