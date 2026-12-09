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
import '../shared/messages_screen.dart';
import '../shared/settings_screen.dart';
import 'applicants_view.dart';
import 'company_dashboard_tab.dart';
import 'company_profile_tab.dart';
import 'manage_listings_tab.dart';

class CompanyShell extends StatefulWidget {
  const CompanyShell({super.key});

  @override
  State<CompanyShell> createState() => _CompanyShellState();
}

class _CompanyShellState extends State<CompanyShell> {
  int _index = 0;

  static const _titles = [
    'Dashboard',
    'My Listings',
    'Applicants',
    'Notifications',
    'Company Profile',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = context.read<AuthProvider>().user?.id;
      if (id == null) return;
      context.read<InternshipProvider>().loadCompanyListings(id);
      context.read<ApplicationProvider>().loadForCompany(id);
      context.read<ChatProvider>().load(id, UserRole.employer);
      context.read<NotificationProvider>().load(id);
    });
  }

  void goToTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    // Role-based access control: only employers may see these screens.
    if (!context.watch<AuthProvider>().isEmployer) {
      return const AccessDeniedScreen();
    }
    final unread = context.watch<NotificationProvider>().unreadCount;
    final unreadChats =
        context.watch<ChatProvider>().totalUnreadFor(UserRole.employer);

    return Scaffold(
      appBar: _index == 0
          ? null
          : AppBar(
              title: Text(_titles[_index]),
              actions: [
                IconButton(
                  tooltip: 'Messages',
                  icon: Badge(
                    label: Text('$unreadChats'),
                    isLabelVisible: unreadChats > 0,
                    child: const Icon(Icons.chat_bubble_outline),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MessagesScreen()),
                  ),
                ),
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
        children: [
          CompanyDashboardTab(onGoToTab: goToTab),
          const ManageListingsTab(),
          const ApplicantsView(),
          const NotificationList(),
          const CompanyProfileTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: goToTab,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.work_outline),
            selectedIcon: Icon(Icons.work),
            label: 'Listings',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Applicants',
          ),
          NavigationDestination(
            icon: Badge(
              label: Text('$unread'),
              isLabelVisible: unread > 0,
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              label: Text('$unread'),
              isLabelVisible: unread > 0,
              child: const Icon(Icons.notifications),
            ),
            label: 'Alerts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.business_outlined),
            selectedIcon: Icon(Icons.business),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
