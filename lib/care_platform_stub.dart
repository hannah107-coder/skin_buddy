import 'dart:io';

import 'care_storage.dart';

CareLocalStorage openCareStorage() =>
    throw UnsupportedError('Supply a storage adapter');
Future<Directory> photoSupportDirectory() async =>
    throw UnsupportedError('Supply a photo directory');
