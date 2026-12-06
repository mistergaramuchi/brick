import 'package:flutter/material.dart';

import 'app.dart';
import 'services/firebase_bootstrap.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initializeIfConfigured();
  await NotificationService.instance.initialize();
  runApp(const BrickApp());
}
