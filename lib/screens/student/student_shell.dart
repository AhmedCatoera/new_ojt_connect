import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/internship_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/notification_list.dart';
import '../shared/access_denied.dart';
import '../shared/chat_list_view.dart';
import '../shared/settings_screen.dart';
import 'browse_tab.dart';
import 'student_profile_tab.dart';
import 'tracking_tab.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _index = 0;

  static const _titles = [
    'Internships',
    'My Applications',
    'Messages',
    'Notifications',
    'Profile',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = context.read<AuthProvider>().user?.id;
      if (id == null) return;
      context.read<InternshipProvider>().loadOpen();
      context.read<ApplicationProvider>().loadForStudent(id);
      context.read<ChatProvider>().load(id, UserRole.student);
      context.read<NotificationProvider>().load(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Role-based access control: only students may see these screens.
    if (!context.watch<AuthProvider>().isStudent) {
      return const AccessDeniedScreen();
    }
    final unreadAlerts = context.watch<NotificationProvider>().unreadCount;
    final unreadChats =
        context.watch<ChatProvider>().totalUnreadFor(UserRole.student);

    return Scaffold(
      appBar: _index == 0
          ? null
          : AppBar(
              title: Text(_titles[_index]),
              actions: [
                IconButton(
                  tooltip: 'Settings',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
              ],
            ),
      body: IndexedStack(
        index: _index,
        children: const [
          BrowseTab(),
          TrackingTab(),
          ChatListView(),
          NotificationList(),
          StudentProfileTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Browse',
          ),
          const NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Apps',
          ),
          NavigationDestination(
            icon: Badge(
              label: Text('$unreadChats'),
              isLabelVisible: unreadChats > 0,
              child: const Icon(Icons.chat_bubble_outline),
            ),
            selectedIcon: Badge(
              label: Text('$unreadChats'),
              isLabelVisible: unreadChats > 0,
              child: const Icon(Icons.chat_bubble),
            ),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Badge(
              label: Text('$unreadAlerts'),
              isLabelVisible: unreadAlerts > 0,
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              label: Text('$unreadAlerts'),
              isLabelVisible: unreadAlerts > 0,
              child: const Icon(Icons.notifications),
            ),
            label: 'Alerts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
