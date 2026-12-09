import 'package:flutter_test/flutter_test.dart';

import '../tool/check_reminders.dart';

void main() {
  reminderChecks().forEach((name, check) => test(name, check));
}
