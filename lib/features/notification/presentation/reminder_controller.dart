import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReminderSettings {
  final bool enabled;
  final int hour;

  const ReminderSettings({required this.enabled, required this.hour});

  ReminderSettings copyWith({bool? enabled, int? hour}) {
    return ReminderSettings(
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
    );
  }
}

class ReminderController extends StateNotifier<ReminderSettings> {
  ReminderController() : super(const ReminderSettings(enabled: true, hour: 8)) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = ReminderSettings(
      enabled: prefs.getBool('reminderEnabled') ?? true,
      hour: prefs.getInt('reminderHour') ?? 8,
    );
  }

  Future<void> toggleEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    final newVal = !state.enabled;
    state = state.copyWith(enabled: newVal);
    await prefs.setBool('reminderEnabled', newVal);
  }

  Future<void> setHour(int hour) async {
    final prefs = await SharedPreferences.getInstance();
    state = state.copyWith(hour: hour);
    await prefs.setInt('reminderHour', hour);
  }
}

final reminderControllerProvider =
    StateNotifierProvider<ReminderController, ReminderSettings>((ref) {
      return ReminderController();
    });
