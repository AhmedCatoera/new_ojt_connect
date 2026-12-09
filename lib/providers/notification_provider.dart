import 'package:flutter/foundation.dart';

import '../data/app_repository.dart';
import '../models/app_notification.dart';

class NotificationProvider extends ChangeNotifier {
  final AppRepository _repo;

  NotificationProvider(this._repo);

  List<AppNotification> _items = [];
  bool _loading = false;
  String? _error;
  String? _userId;

  List<AppNotification> get items => _items;
  bool get loading => _loading;
  String? get error => _error;
  int get unreadCount => _items.where((n) => !n.read).length;

  Future<void> load(String userId) async {
    _userId = userId;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _repo.getNotifications(userId);
    } on AppException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Could not load notifications. Please try again.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> markRead(AppNotification n) async {
    if (n.read) return;
    await _repo.markNotificationRead(n.id);
    _items = [for (final i in _items) i.id == n.id ? i.markRead() : i];
    notifyListeners();
  }

  Future<void> markAllRead() async {
    final id = _userId;
    if (id == null) return;
    await _repo.markAllNotificationsRead(id);
    _items = [for (final i in _items) i.markRead()];
    notifyListeners();
  }

  void clear() {
    _items = [];
    _error = null;
    _userId = null;
    notifyListeners();
  }
}
