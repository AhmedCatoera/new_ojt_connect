import 'app_user.dart';

/// Normalized chat thread stored in `conversations/{companyId_studentId}`.
///
/// Only foreign keys (`companyId`, `studentId`, optional `internshipId`),
/// unread counters, and latest-message preview metadata are persisted.
/// [companyName], [studentName], [studentInitials], and [internshipTitle]
/// are hydrated by the repository from their source collections.
class ChatConversation {
  final String id;
  final String companyId;
  final String studentId;

  /// Optional foreign key to `internships/{internshipId}` for context.
  final String? internshipId;

  final String lastMessage;
  final String lastMessageSenderId;
  final DateTime lastMessageAt;
  final int studentUnreadCount;
  final int companyUnreadCount;
  final DateTime createdAt;

  /// Hydrated from `companies/{companyId}` (not stored in `conversations`).
  final String companyName;

  /// Hydrated from `students/{studentId}` (not stored in `conversations`).
  final String studentName;

  /// Hydrated from `students/{studentId}` (not stored in `conversations`).
  final String studentInitials;

  /// Hydrated from `internships/{internshipId}` (not stored in `conversations`).
  final String? internshipTitle;

  const ChatConversation({
    required this.id,
    required this.companyId,
    required this.studentId,
    this.internshipId,
    required this.lastMessage,
    required this.lastMessageSenderId,
    required this.lastMessageAt,
    this.studentUnreadCount = 0,
    this.companyUnreadCount = 0,
    required this.createdAt,
    required this.companyName,
    required this.studentName,
    this.studentInitials = '',
    this.internshipTitle,
  });

  int unreadFor(UserRole role) =>
      role == UserRole.student ? studentUnreadCount : companyUnreadCount;

  String counterpartNameFor(UserRole role) =>
      role == UserRole.student ? companyName : studentName;

  ChatConversation copyWith({
    String? internshipId,
    String? internshipTitle,
    String? lastMessage,
    String? lastMessageSenderId,
    DateTime? lastMessageAt,
    int? studentUnreadCount,
    int? companyUnreadCount,
  }) {
    return ChatConversation(
      id: id,
      companyId: companyId,
      studentId: studentId,
      internshipId: internshipId ?? this.internshipId,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      studentUnreadCount: studentUnreadCount ?? this.studentUnreadCount,
      companyUnreadCount: companyUnreadCount ?? this.companyUnreadCount,
      createdAt: createdAt,
      companyName: companyName,
      studentName: studentName,
      studentInitials: studentInitials,
      internshipTitle: internshipTitle ?? this.internshipTitle,
    );
  }
}

/// Normalized message stored in `conversations/{id}/messages/{messageId}`.
class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime sentAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.sentAt,
  });
}
