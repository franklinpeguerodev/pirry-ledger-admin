import 'package:intl/intl.dart';

final _money = NumberFormat('#,##0.00', 'en_US');

String formatMoney(num amount) => 'RD\$ ${_money.format(amount)}';
