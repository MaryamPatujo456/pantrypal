import '../utils/app_date_utils.dart';

enum ExpiryStatus { fresh, expiringSoon, expired }

/// Works out whether an item is fresh, expiring soon, or expired.
/// Status is always calculated, never stored, so it never goes stale.
class ExpiryHelper {
  ExpiryHelper._();

  static ExpiryStatus statusFor(DateTime expiryDate, int warningDays) {
    final days = AppDateUtils.daysBetween(DateTime.now(), expiryDate);
    if (days < 0) return ExpiryStatus.expired;
    if (days <= warningDays) return ExpiryStatus.expiringSoon;
    return ExpiryStatus.fresh;
  }

  static String label(int daysLeft) {
    if (daysLeft < -1) return 'Expired ${-daysLeft} days ago';
    if (daysLeft == -1) return 'Expired yesterday';
    if (daysLeft == 0) return 'Expires today';
    if (daysLeft == 1) return 'Expires tomorrow';
    return '$daysLeft days left';
  }

  static String shortLabel(int daysLeft) {
    if (daysLeft < 0) return 'Expired';
    if (daysLeft == 0) return 'Today';
    if (daysLeft == 1) return '1 day';
    return '$daysLeft days';
  }
}
