import 'package:flutter_test/flutter_test.dart';

import '../tool/check_firebase.dart';

void main() {
  firebaseChecks().forEach((name, check) => test(name, check));
}
