import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_repository.dart';
import '../../models/app_user.dart';
import '../../models/chat.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/common.dart';

/// Opens (or creates) the student–company conversation and navigates to
/// [ChatScreen]. Safe to call from any student or employer screen.
Future<void> openChatWith(
  BuildContext context, {
  required String companyId,
  required String studentId,
  String? internshipId,
}) async {
  final chat = context.read<ChatProvider>();
  final navigator = Navigator.of(context);
  try {
    final conv = await chat.openConversation(
      companyId: companyId,
      studentId: studentId,
      internshipId: internshipId,
    );
    if (!context.mounted) return;
    await navigator.push(
      MaterialPageRoute(builder: (_) => ChatScreen(conversation: conv)),
    );
  } on AppException catch (e) {
    if (context.mounted) showSnack(context, e.message, error: true);
  } catch (_) {
    if (context.mounted) {
      showSnack(context, 'Could not open chat. Please try again.', error: true);
    }
  }
}

class ChatScreen extends StatefulWidget {
  final ChatConversation conversation;

  const ChatScreen({super.key, required this.conversation});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final Stream<List<ChatMessage>> _messagesStream;
  bool _sending = false;
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    final chat = context.read<ChatProvider>();
    _messagesStream = chat.watchMessages(widget.conversation.id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final role = context.read<AuthProvider>().user?.role;
      if (role != null) {
        chat.markRead(widget.conversation.id, role);
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _sending = true);
    final error = await context.read<ChatProvider>().sendMessage(
          conversationId: widget.conversation.id,
          senderId: user.id,
          senderRole: user.role,
          text: text,
        );
    if (!mounted) return;
    setState(() => _sending = false);
    if (error != null) {
      showSnack(context, error, error: true);
    } else {
      _input.clear();
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final user = context.watch<AuthProvider>().user;
    final isStudent = user?.role == UserRole.student;
    final conv = widget.conversation;
    final title = isStudent ? conv.companyName : conv.studentName;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            if (isStudent)
              CompanyAvatar(name: conv.companyName, size: 36)
            else
              AvatarCircle(
                name: conv.studentName,
                initials: conv.studentInitials,
                radius: 18,
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (conv.internshipTitle != null &&
                      conv.internshipTitle!.isNotEmpty)
                    Text(
                      conv.internshipTitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _messagesStream,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting &&
                    !snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return const EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Could not load messages',
                    message: 'Please check your connection and try again.',
                  );
                }
                final messages = snap.data ?? const [];
                if (messages.length != _lastCount) {
                  final grew = messages.length > _lastCount;
                  _lastCount = messages.length;
                  if (grew) {
                    _scrollToBottom();
                    if (user != null) {
                      context.read<ChatProvider>().markRead(
                            conv.id,
                            user.role,
                          );
                    }
                  }
                }
                if (messages.isEmpty) {
                  return EmptyState(
                    icon: Icons.chat_bubble_outline,
                    title: 'Start the conversation',
                    message: isStudent
                        ? 'Send a message to ${conv.companyName} about the internship.'
                        : 'Send a message to ${conv.studentName} about their application.',
                  );
                }
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final mine = msg.senderId == user?.id;
                    return _MessageBubble(message: msg, mine: mine);
                  },
                );
              },
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(
                top: BorderSide(color: AppTheme.cardBorder(context)),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'Type a message...',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 46,
                      height: 46,
                      child: IconButton.filled(
                        tooltip: 'Send',
                        onPressed: _sending ? null : _send,
                        icon: _sending
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: cs.onPrimary,
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;

  const _MessageBubble({required this.message, required this.mine});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final maxWidth = MediaQuery.of(context).size.width * 0.76;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? cs.primary : cs.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          border: mine ? null : Border.all(color: AppTheme.cardBorder(context)),
        ),
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                fontSize: 14.5,
                height: 1.4,
                color: mine ? cs.onPrimary : cs.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              timeAgo(message.sentAt),
              style: TextStyle(
                fontSize: 11,
                color: mine
                    ? cs.onPrimary.withAlpha(190)
                    : cs.onSurfaceVariant.withAlpha(190),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
