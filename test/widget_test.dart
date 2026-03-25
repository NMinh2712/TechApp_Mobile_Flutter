import 'package:flutter_test/flutter_test.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/ui/utils/formatters.dart';

void main() {
  test('status formatter returns readable labels', () {
    expect(AppFormatters.status(OrderStatus.pending), 'Pending');
    expect(AppFormatters.status(OrderStatus.delivered), 'Delivered');
  });
}
