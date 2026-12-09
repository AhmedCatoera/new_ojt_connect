import 'package:flutter/material.dart';

import 'chat_list_view.dart';

/// Full-screen Messages inbox used when opened from the Employer AppBar or
/// Dashboard header.
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: const ChatListView(),
    );
  }
}
