import 'package:hive_flutter/hive_flutter.dart';
import '../config/app_config.dart';

class HiveService {
  HiveService._();

  static bool _initialized = false;
  static late Box _deliveriesBox;
  static late Box _customersBox;
  static late Box _settingsBox;

  static Future<void> init({bool initFlutter = true}) async {
    if (_initialized &&
        Hive.isBoxOpen(AppConfig.hiveDeliveriesBox) &&
        Hive.isBoxOpen(AppConfig.hiveCustomersBox) &&
        Hive.isBoxOpen(AppConfig.hiveSettingsBox)) {
      return;
    }

    if (initFlutter && !_initialized) {
      await Hive.initFlutter();
    }

    Future<Box> openOrReuse(String name) async {
      if (Hive.isBoxOpen(name)) return Hive.box(name);
      return Hive.openBox(name);
    }

    final boxes = await Future.wait([
      openOrReuse(AppConfig.hiveDeliveriesBox),
      openOrReuse(AppConfig.hiveCustomersBox),
      openOrReuse(AppConfig.hiveSettingsBox),
    ]);
    _deliveriesBox = boxes[0];
    _customersBox = boxes[1];
    _settingsBox = boxes[2];
    _initialized = true;
  }

  static Box get deliveriesBox => Hive.isBoxOpen(AppConfig.hiveDeliveriesBox)
      ? Hive.box(AppConfig.hiveDeliveriesBox)
      : _deliveriesBox;

  static Box get customersBox => Hive.isBoxOpen(AppConfig.hiveCustomersBox)
      ? Hive.box(AppConfig.hiveCustomersBox)
      : _customersBox;

  static Box get settingsBox => Hive.isBoxOpen(AppConfig.hiveSettingsBox)
      ? Hive.box(AppConfig.hiveSettingsBox)
      : _settingsBox;

  static Future<void> clearAll() async {
    await _deliveriesBox.clear();
    await _customersBox.clear();
    await _settingsBox.clear();
  }
}
