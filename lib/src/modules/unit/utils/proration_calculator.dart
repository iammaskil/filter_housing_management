// /// Utility class for billing proration calculations when a sub-tenant
// /// joins a principal's unit mid-billing-cycle.
// ///
// /// Uses day-based precision for accuracy:
// /// `(remaining days ÷ total cycle days) × base due amount`
// class ProrationCalculator {
//   /// Calculate prorated amount for a sub-tenant joining mid-cycle.
//   ///
//   /// [joinDate] — when the sub-tenant accepted the unit invite
//   /// [principalNextDueDate] — the principal's next payment due date
//   /// [principalCycleStartDate] — when the principal's current cycle started
//   /// [baseDueAmount] — the estate's base dues amount per cycle
//   ///
//   /// Returns the prorated amount (rounded to nearest integer).
//   static int calculateProration({
//     required DateTime joinDate,
//     required DateTime principalNextDueDate,
//     required DateTime principalCycleStartDate,
//     required int baseDueAmount,
//   }) {
//     final totalCycleDays =
//         principalNextDueDate.difference(principalCycleStartDate).inDays;
//     final remainingDays = principalNextDueDate.difference(joinDate).inDays;

//     if (totalCycleDays <= 0 || remainingDays <= 0) return 0;

//     return ((remainingDays / totalCycleDays) * baseDueAmount).round();
//   }

//   /// Calculate the principal's total bill for the next cycle when a new
//   /// member has just joined.
//   ///
//   /// Includes:
//   /// - Base due × current unit size (principal + all sub-tenants)
//   /// - Proration amount for the new sub-tenant's partial cycle
//   /// - One-time bill if the estate's one-time bill toggle is active
//   ///
//   /// [baseDueAmount] — estate's base dues per cycle
//   /// [currentUnitSize] — total unit size including the new member
//   /// [prorationAmount] — calculated via [calculateProration]
//   /// [oneTimeBillAmount] — 0 if the estate doesn't have one-time bill enabled
//   static int calculateFirstBillWithNewMember({
//     required int baseDueAmount,
//     required int currentUnitSize,
//     required int prorationAmount,
//     required int oneTimeBillAmount,
//   }) {
//     // Principal's own renewal + all members' renewals + proration + one-time
//     return (baseDueAmount * currentUnitSize) +
//         prorationAmount +
//         oneTimeBillAmount;
//   }

//   /// Calculate the regular recurring bill for a principal with a unit.
//   ///
//   /// After the first cycle (which includes proration), all subsequent
//   /// cycles are flat: base due × number of unit members.
//   static int calculateRecurringBill({
//     required int baseDueAmount,
//     required int unitSize,
//   }) {
//     return baseDueAmount * unitSize;
//   }
// }
