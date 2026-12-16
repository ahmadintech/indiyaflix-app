import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'services/local_notification_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF111722),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  await LocalNotificationService.instance.init();
  await LocalNotificationService.instance.requestPermission();

  final prefs = await SharedPreferences.getInstance();
  final storageService = StorageService(prefs);

  runApp(IndiyaflixApp(storageService: storageService));
}
