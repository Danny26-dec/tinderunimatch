import 'package:shared_preferences/shared_preferences.dart';

class ThemeStore {
  static Future<bool> load() async =>
      (await SharedPreferences.getInstance()).getBool('darkTheme') ?? true;
  static Future<void> save(bool dark) async {
    await (await SharedPreferences.getInstance()).setBool('darkTheme', dark);
  }
}
