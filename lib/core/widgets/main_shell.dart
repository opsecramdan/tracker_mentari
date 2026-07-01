import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/meetings/presentation/meetings_screen.dart';
import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/jole/presentation/jole_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import 'deadline_checker.dart';
import '../../features/notification/data/notification_repository.dart';
import '../../features/notification/presentation/notification_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';

final currentTabProvider = StateProvider<int>((ref) => 0);

class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTab = ref.watch(currentTabProvider);
    final user = ref.watch(authServiceProvider).currentUser;
    final unreadCount = user != null
        ? ref.watch(
            StreamProvider(
              (ref) => ref
                  .read(notificationRepositoryProvider)
                  .watchUnreadCount(user.uid),
            ).select((v) => v.value ?? 0),
          )
        : 0;

    final screens = [
      const DashboardScreen(),
      const MeetingsScreen(),
      const JoleScreen(),
      const CalendarScreen(),
      const ProfileScreen(),
    ];

    return DeadlineChecker(
      child: Scaffold(
        body: screens[currentTab],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: currentTab,
          onTap: (index) => ref.read(currentTabProvider.notifier).state = index,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.check_box_outlined),
              activeIcon: Icon(Icons.check_box),
              label: 'Pertemuan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              activeIcon: Icon(Icons.assignment),
              label: 'JOLE',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              activeIcon: Icon(Icons.calendar_month),
              label: 'Kalender',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
