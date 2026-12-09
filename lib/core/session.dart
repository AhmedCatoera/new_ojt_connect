import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/application_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/internship_provider.dart';
import '../providers/notification_provider.dart';

/// Clears every provider and signs the user out. Any screens pushed on top of
/// the shell are removed so the login screen is shown cleanly.
void signOutAll(BuildContext context) {
  Navigator.of(context).popUntil((route) => route.isFirst);
  context.read<InternshipProvider>().clear();
  context.read<ApplicationProvider>().clear();
  context.read<NotificationProvider>().clear();
  context.read<ChatProvider>().clear();
  context.read<AuthProvider>().signOut();
}
