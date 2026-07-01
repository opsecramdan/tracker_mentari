import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final isUserModeProvider = StateNotifierProvider<UserModeController, bool>((
  ref,
) {
  return UserModeController();
});

class UserModeController extends StateNotifier<bool> {
  UserModeController() : super(false) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool('isUserMode') ?? false;
  }

  Future<void> switchToUserMode() async {
    final prefs = await SharedPreferences.getInstance();
    state = true;
    await prefs.setBool('isUserMode', true);
  }

  Future<void> switchToAdminMode() async {
    final prefs = await SharedPreferences.getInstance();
    state = false;
    await prefs.setBool('isUserMode', false);
  }
}
