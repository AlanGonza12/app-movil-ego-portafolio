import 'package:shared_preferences/shared_preferences.dart';

class UserPreferences {
  static final UserPreferences _instance = UserPreferences._internal();

  factory UserPreferences() {
    return _instance;
  }

  UserPreferences._internal();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  String get name => _prefs?.getString('name') ?? 'Juan García';
  set name(String value) => _prefs?.setString('name', value);

  String get email => _prefs?.getString('email') ?? 'juan.garcia@email.com';
  set email(String value) => _prefs?.setString('email', value);

  String get role => _prefs?.getString('role') ?? 'Trabajador';
  set role(String value) => _prefs?.setString('role', value);

  String get sessionId => _prefs?.getString('session_id') ?? '';
  set sessionId(String value) => _prefs?.setString('session_id', value);

  Future<void> clearSession() async {
    await _prefs?.remove('session_id');
    await _prefs?.remove('role');
    await _prefs?.remove('email');
  }

  bool get isAdmin => role == 'Admin';
  bool get isWorker => role == 'Trabajador';

  // Otros valores legacy para que no rompa el resto del código
  String age = '28';
  String bio = 'Desarrollador apasionado por la tecnología y el diseño de apps móviles.';
  String theme = 'sistema';
  String primaryColor = 'azul';
  bool notificationsEnabled = true;
  bool promotions = true;
  bool reminders = false;
  bool criticalAlerts = true;
}
