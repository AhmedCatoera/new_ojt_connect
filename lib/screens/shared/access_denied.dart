import 'package:flutter/material.dart';

import '../../widgets/common.dart';

/// Shown if a screen is opened by the wrong account type (TC-07).
class AccessDeniedScreen extends StatelessWidget {
  const AccessDeniedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: EmptyState(
        icon: Icons.lock_outline,
        title: 'Access denied',
        message: 'Your account type cannot open this screen.',
      ),
    );
  }
}
