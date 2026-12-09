import 'package:shared_preferences/shared_preferences.dart';

/// Device-local preferences and delivery records, scoped to an account.
class LocalDb {
  const LocalDb();

  String _alertsKey(String userId) => 'report_review_alerts_v1:$userId';
  String _deliveryKey(String userId) => 'report_review_delivered_v1:$userId';

  Future<bool> reviewAlertsEnabled(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_alertsKey(userId)) ?? true;
  }

  Future<void> setReviewAlertsEnabled(String userId, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setBool(_alertsKey(userId), enabled)) {
      await prefs.reload();
      throw StateError('Could not save your notification preference');
    }
  }

  Future<Set<String>> deliveredReviews(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_deliveryKey(userId)) ?? []).toSet();
  }

  Future<void> saveDeliveredReviews(String userId, Set<String> reviews) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setStringList(_deliveryKey(userId), reviews.toList())) {
      await prefs.reload();
      throw StateError('Could not save delivered notifications');
    }
  }
}
