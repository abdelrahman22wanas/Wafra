import '../../l10n/generated/app_localizations.dart';
import '../../shared/models/medicine.dart';
import '../utils/time_utils.dart';

/// The patient-facing opening label for a pharmacy: "Open now" for 24-hour
/// schedules, "Open until HH:mm" while open, otherwise "Closed".
String openStatusLabel(Pharmacy pharmacy, DateTime now, AppLocalizations l10n) {
  if (!pharmacy.isOpenAt(now)) {
    return l10n.pharmacyClosed;
  }
  final close = pharmacy.currentCloseMinutesAt(now);
  if (pharmacy.isAlwaysOpen || close == null || close >= 24 * 60) {
    return l10n.pharmacyOpenNow;
  }
  return l10n.pharmacyOpenUntil(formatCloseTime(close));
}
