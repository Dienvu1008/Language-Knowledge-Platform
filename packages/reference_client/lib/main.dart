import 'package:flutter/widgets.dart';

import 'src/app.dart';
import 'src/bootstrap.dart';
import 'src/media_licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerMediaLicenses();
  runApp(ReferenceApp(sdk: await buildReferenceSdk()));
}
