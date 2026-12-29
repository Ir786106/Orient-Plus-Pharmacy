import 'access_control.dart';
import 'audit.dart';

enum NoticeCategory {
  lowStock,
  expiry,
  expired,
  purchase,
  receiving,
  transfer,
  employee,
  leave,
  administrative,
  security,
  system,
  extraction,
}

class Notice {
  const Notice(
    this.id,
    this.category,
    this.branch,
    this.role,
    this.entityId,
    this.at,
  );
  final String id, branch, entityId;
  final NoticeCategory category;
  final StaffRole? role;
  final DateTime at;
}

abstract interface class NotificationDelivery {
  Future<void> deliverGeneric(Notice notice);
}

class NoticeCenter {
  NoticeCenter(this.policy);
  final AccessPolicy policy;
  final Map<String, Notice> _notices = {};
  final Map<String, Set<String>> _read = {};
  final Map<String, Set<NoticeCategory>> _muted = {};
  void publish(Notice n) {
    if (!RegExp(r'^[A-Za-z0-9_.:-]{1,100}$').hasMatch(n.id) ||
        !RegExp(r'^[A-Za-z0-9_.:-]{1,100}$').hasMatch(n.entityId))
      throw ArgumentError('Invalid notification identifier');
    _notices.putIfAbsent(n.id, () => n);
  }

  List<Notice> visible(Actor a) => List.unmodifiable(
    _notices.values.where(
      (n) =>
          policy.allows(a, Permission.notifications, branch: n.branch) &&
          (n.role == null || a.role == n.role) &&
          (!(_muted[a.id]?.contains(n.category) ?? false) ||
              n.category == NoticeCategory.security),
    ),
  );
  bool read(Actor a, String id) => _read[a.id]?.contains(id) ?? false;
  int unread(Actor a) => visible(a).where((n) => !read(a, n.id)).length;
  void mark(Actor a, String id) {
    if (!visible(a).any((n) => n.id == id)) throw StateError('Access denied');
    (_read[a.id] ??= {}).add(id);
  }

  void markAll(Actor a) {
    for (final n in visible(a)) {
      mark(a, n.id);
    }
  }

  void mute(Actor a, NoticeCategory c, bool muted) {
    if (!a.active || c == NoticeCategory.security)
      throw StateError('Cannot mute security alerts');
    final s = _muted[a.id] ??= {};
    if (muted) {
      s.add(c);
    } else {
      s.remove(c);
    }
  }

  bool muted(Actor a, NoticeCategory c) => _muted[a.id]?.contains(c) ?? false;
}

enum Appearance { light, dark, system }

class OrganizationSettings {
  const OrganizationSettings({
    this.name = 'Orient Plus Pharmacy',
    this.contact = 'Demo contact',
    this.language = 'English',
    this.currency = 'PKR',
    this.timezone = 'Asia/Karachi',
    this.invoicePrefix = 'DEMO',
    this.lowStock = 10,
    this.expiryDays = 30,
    this.appearance = Appearance.system,
  });
  final String name, contact, language, currency, timezone, invoicePrefix;
  final int lowStock, expiryDays;
  final Appearance appearance;
}

class SettingsRepository {
  SettingsRepository(this.policy, this.audit);
  final AccessPolicy policy;
  final AuditLedger audit;
  OrganizationSettings _value = const OrganizationSettings();
  OrganizationSettings get value => _value;
  void save(Actor a, OrganizationSettings s, DateTime at) {
    policy.require(a, Permission.settings);
    if (s.name.trim().isEmpty ||
        s.contact.trim().isEmpty ||
        !['English', 'Urdu'].contains(s.language) ||
        s.currency != 'PKR' ||
        s.timezone != 'Asia/Karachi' ||
        !RegExp(r'^[A-Z0-9-]{1,12}$').hasMatch(s.invoicePrefix) ||
        s.lowStock < 0 ||
        s.lowStock > 10000 ||
        s.expiryDays < 1 ||
        s.expiryDays > 365)
      throw ArgumentError('Invalid settings');
    audit.record(a, 'settings', 'save', 'ORG-DEMO', at);
    _value = s;
  }
}
