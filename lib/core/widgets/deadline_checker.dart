import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/notification/services/deadline_notification_service.dart';

// Widget ini dipasang di MainShell
// Cek deadline setiap kali app dibuka / resume
class DeadlineChecker extends ConsumerStatefulWidget {
  final Widget child;

  const DeadlineChecker({super.key, required this.child});

  @override
  ConsumerState<DeadlineChecker> createState() => _DeadlineCheckerState();
}

class _DeadlineCheckerState extends ConsumerState<DeadlineChecker>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Cek deadline saat app pertama dibuka
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkDeadlines();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Cek juga saat app resume dari background
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkDeadlines();
    }
  }

  Future<void> _checkDeadlines() async {
    // Cek maksimal 1x per hari agar tidak spam notifikasi
    final prefs = await SharedPreferences.getInstance();
    final lastCheck = prefs.getString('lastDeadlineCheck');
    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month}-${today.day}';

    if (lastCheck == todayStr) return; // Sudah dicek hari ini

    await ref.read(deadlineNotificationServiceProvider).checkAndNotify();

    await prefs.setString('lastDeadlineCheck', todayStr);
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
