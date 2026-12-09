import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/app_user.dart';
import '../../models/chat.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/common.dart';
import 'chat_screen.dart';

/// Shared inbox list showing all conversations for the signed-in student or
/// employer.
class ChatListView extends StatelessWidget {
  const ChatListView({super.key});

  Future<void> _refresh(BuildContext context) async {
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      await context.read<ChatProvider>().load(user.id, user.role);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final provider = context.watch<ChatProvider>();
    if (user == null) return const SizedBox.shrink();

    if (provider.loading && provider.conversations.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: SkeletonList(count: 4),
      );
    }
    if (provider.error != null && provider.conversations.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load messages',
        message: provider.error!,
        action: OutlinedButton(
          onPressed: () => _refresh(context),
          child: const Text('Retry'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      child: provider.conversations.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 110),
                EmptyState(
                  icon: Icons.chat_bubble_outline,
                  title: 'No messages yet',
                  message: user.role == UserRole.student
                      ? 'Open an internship or application to message a company directly.'
                      : 'Open an applicant profile to start chatting with a student.',
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.conversations.length,
              itemBuilder: (context, index) => _ConversationCard(
                conversation: provider.conversations[index],
                viewer: user,
              ),
            ),
    );
  }
}

class _ConversationCard extends StatelessWidget {
  final ChatConversation conversation;
  final AppUser viewer;

  const _ConversationCard({
    required this.conversation,
    required this.viewer,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isStudent = viewer.role == UserRole.student;
    final unread = conversation.unreadFor(viewer.role);
    final name = conversation.counterpartNameFor(viewer.role);
    final hasLastMsg = conversation.lastMessage.isNotEmpty;
    final sentByMe = conversation.lastMessageSenderId == viewer.id;
    final preview = !hasLastMsg
        ? 'No messages yet'
        : sentByMe
            ? 'You: ${conversation.lastMessage}'
            : conversation.lastMessage;

    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(conversation: conversation),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isStudent)
            CompanyAvatar(name: conversation.companyName, size: 46)
          else
            AvatarCircle(
              name: conversation.studentName,
              initials: conversation.studentInitials,
              radius: 23,
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight:
                              unread > 0 ? FontWeight.w800 : FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeAgo(conversation.lastMessageAt),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight:
                            unread > 0 ? FontWeight.w700 : FontWeight.w400,
                        color: unread > 0 ? cs.primary : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (conversation.internshipTitle != null &&
                    conversation.internshipTitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    conversation.internshipTitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: cs.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              unread > 0 ? FontWeight.w600 : FontWeight.w400,
                          color: unread > 0 ? cs.onSurface : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (unread > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$unread',
                          style: TextStyle(
                            color: cs.onPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
