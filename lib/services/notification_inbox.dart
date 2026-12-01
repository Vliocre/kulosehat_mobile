import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum NoticeCategory { update, transaction }

class HelavioNotice {
  const HelavioNotice({
    required this.id,
    required this.title,
    required this.description,
    required this.dateLabel,
    this.category = NoticeCategory.update,
  });
  final String id, title, description, dateLabel;
  final NoticeCategory category;
}

/// Local release announcements. Remote/push and transaction delivery are not
/// configured yet; never create sample transactions or invented unread counts.
class NotificationInbox extends ChangeNotifier {
  NotificationInbox({required this.accountKey, List<HelavioNotice>? notices})
    : notices = List.unmodifiable(
        notices ??
            const [
              HelavioNotice(
                id: 'home-notifications-2026-10-03',
                title: 'Pembaruan tampilan Helavio',
                description:
                    'Posisi dan ukuran beranda disesuaikan. Halaman notifikasi, filter pembaruan, dan pengaturan tanda dibaca kini tersedia.',
                dateLabel: '03 Okt 2026',
              ),
            ],
      );

  final String accountKey;
  final List<HelavioNotice> notices;
  final Set<String> _read = {};
  bool _disposed = false;
  bool ready = false;
  String get _storageKey => 'helavio_notice_read_$accountKey';
  int get unreadCount =>
      ready ? notices.where((n) => !_read.contains(n.id)).length : 0;
  bool isRead(HelavioNotice notice) => _read.contains(notice.id);
  int unreadFor(NoticeCategory? category) => ready
      ? notices
            .where(
              (n) => (category == null || n.category == category) && !isRead(n),
            )
            .length
      : 0;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _read.addAll(prefs.getStringList(_storageKey) ?? []);
    } catch (_) {
      // A local preference read failure must not prevent opening the app.
    } finally {
      ready = true;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> markRead([HelavioNotice? notice]) async {
    final next = {
      ..._read,
      if (notice != null) notice.id else ...notices.map((n) => n.id),
    };
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setStringList(_storageKey, next.toList());
    if (!saved) throw StateError('Status notifikasi belum tersimpan');
    _read.addAll(next);
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
