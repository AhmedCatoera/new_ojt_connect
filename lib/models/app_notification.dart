enum NotificationType { newApplicant, statusUpdated, newListing, general }

class AppNotification {
  final String id;
  final String userId;
  final NotificationType type;

  /// Foreign key to the related document (`applicationId` or `internshipId`).
  final String? referenceId;

  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;

  const AppNotification({
    required this.id,
    required this.userId,
    this.type = NotificationType.general,
    this.referenceId,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
  });

  AppNotification markRead() => AppNotification(
        id: id,
        userId: userId,
        type: type,
        referenceId: referenceId,
        title: title,
        body: body,
        createdAt: createdAt,
        read: true,
      );
}
