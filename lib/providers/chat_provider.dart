import 'package:flutter/foundation.dart';

import '../data/app_repository.dart';
import '../models/app_user.dart';
import '../models/chat.dart';

class ChatProvider extends ChangeNotifier {
  final AppRepository _repo;

  ChatProvider(this._repo);

  List<ChatConversation> _conversations = [];
  bool _loading = false;
  String? _error;

  List<ChatConversation> get conversations => _conversations;
  bool get loading => _loading;
  String? get error => _error;

  int totalUnreadFor(UserRole role) => _conversations.fold<int>(
        0,
        (sum, c) => sum + c.unreadFor(role),
      );

  Future<void> load(String userId, UserRole role) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _conversations = await _repo.getConversations(userId, role);
    } on AppException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Could not load messages. Please try again.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Opens an existing conversation or starts a new one between [companyId]
  /// and [studentId]. Throws [AppException] on failure.
  Future<ChatConversation> openConversation({
    required String companyId,
    required String studentId,
    String? internshipId,
  }) async {
    final conv = await _repo.openConversation(
      companyId: companyId,
      studentId: studentId,
      internshipId: internshipId,
    );
    _upsert(conv);
    return conv;
  }

  Stream<List<ChatMessage>> watchMessages(String conversationId) =>
      _repo.watchMessages(conversationId);

  /// Sends a message and returns an error message or null on success.
  Future<String?> sendMessage({
    required String conversationId,
    required String senderId,
    required UserRole senderRole,
    required String text,
  }) async {
    try {
      final msg = await _repo.sendMessage(
        conversationId: conversationId,
        senderId: senderId,
        senderRole: senderRole,
        text: text,
      );
      final idx = _conversations.indexWhere((c) => c.id == conversationId);
      if (idx >= 0) {
        final updated = _conversations[idx].copyWith(
          lastMessage: msg.text,
          lastMessageSenderId: msg.senderId,
          lastMessageAt: msg.sentAt,
        );
        _conversations = [
          updated,
          for (var i = 0; i < _conversations.length; i++)
            if (i != idx) _conversations[i],
        ];
        notifyListeners();
      }
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not send message. Please try again.';
    }
  }

  Future<void> markRead(String conversationId, UserRole readerRole) async {
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx >= 0 && _conversations[idx].unreadFor(readerRole) > 0) {
      _conversations = [
        for (var i = 0; i < _conversations.length; i++)
          if (i == idx)
            _conversations[i].copyWith(
              studentUnreadCount: readerRole == UserRole.student
                  ? 0
                  : _conversations[i].studentUnreadCount,
              companyUnreadCount: readerRole == UserRole.employer
                  ? 0
                  : _conversations[i].companyUnreadCount,
            )
          else
            _conversations[i],
      ];
      notifyListeners();
    }
    await _repo.markConversationRead(conversationId, readerRole);
  }

  void _upsert(ChatConversation conv) {
    final exists = _conversations.any((c) => c.id == conv.id);
    if (exists) {
      _conversations = [
        for (final c in _conversations) c.id == conv.id ? conv : c,
      ];
    } else {
      _conversations = [conv, ..._conversations];
    }
    _conversations.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    notifyListeners();
  }

  void clear() {
    _conversations = [];
    _error = null;
    notifyListeners();
  }
}
