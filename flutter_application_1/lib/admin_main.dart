import 'package:flutter/material.dart';

import 'features/admin/admin_app.dart';
import 'firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeBaunFirebase();
  runApp(const BaunAdminApp());
}
