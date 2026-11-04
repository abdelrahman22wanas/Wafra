import '../../l10n/generated/app_localizations.dart';
import 'enums.dart';
import 'stock_dispute.dart';

extension StockStatusL10n on StockStatus {
  String label(AppLocalizations l10n) => switch (this) {
        StockStatus.inStock => l10n.statusInStock,
        StockStatus.low => l10n.statusLowStock,
        StockStatus.out => l10n.statusOutOfStock,
      };
}

extension StockDisputeReasonL10n on StockDisputeReason {
  String label(AppLocalizations l10n) => switch (this) {
        StockDisputeReason.notThere => l10n.reportReasonNotThere,
        StockDisputeReason.wrongItem => l10n.reportReasonWrongItem,
        StockDisputeReason.closed => l10n.reportReasonClosed,
      };
}

extension MedicineFormL10n on MedicineForm {
  String label(AppLocalizations l10n) => switch (this) {
        MedicineForm.tablet => l10n.formTablet,
        MedicineForm.capsule => l10n.formCapsule,
        MedicineForm.syrup => l10n.formSyrup,
        MedicineForm.injection => l10n.formInjection,
        MedicineForm.cream => l10n.formCream,
        MedicineForm.drops => l10n.formDrops,
        MedicineForm.inhaler => l10n.formInhaler,
        MedicineForm.ointment => l10n.formOintment,
        MedicineForm.suppository => l10n.formSuppository,
        MedicineForm.sachet => l10n.formSachet,
      };
}

extension UserRoleL10n on UserRole {
  String label(AppLocalizations l10n) => switch (this) {
        UserRole.patient => l10n.authRolePatient,
        UserRole.pharmacist => l10n.authRolePharmacist,
      };
}
