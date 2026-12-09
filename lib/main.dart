import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'data/app_repository.dart';
import 'data/firebase_repository.dart';
import 'data/mock_repository.dart';
import 'firebase_options.dart';
import 'providers/application_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/internship_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/app_root.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AppRepository repository;
  if (AppConstants.useMock) {
    // flutter run --dart-define=USE_MOCK=true
    repository = MockRepository();
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    repository = FirebaseRepository();
  }

  runApp(OjtConnectApp(repository: repository));
}

class OjtConnectApp extends StatelessWidget {
  final AppRepository repository;

  const OjtConnectApp({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppRepository>.value(value: repository),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (c) => AuthProvider(c.read<AppRepository>()),
        ),
        ChangeNotifierProvider<InternshipProvider>(
          create: (c) => InternshipProvider(c.read<AppRepository>()),
        ),
        ChangeNotifierProvider<ApplicationProvider>(
          create: (c) => ApplicationProvider(c.read<AppRepository>()),
        ),
        ChangeNotifierProvider<NotificationProvider>(
          create: (c) => NotificationProvider(c.read<AppRepository>()),
        ),
        ChangeNotifierProvider<ChatProvider>(
          create: (c) => ChatProvider(c.read<AppRepository>()),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) => MaterialApp(
          title: 'OJTConnect',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: theme.mode,
          home: const AppRoot(),
        ),
      ),
    );
  }
}
