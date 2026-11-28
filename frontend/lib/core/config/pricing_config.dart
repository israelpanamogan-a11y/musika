/// Year-1 pricing model for Musika.
///
/// This is the single source of truth for every price and rule shown in the
/// UI. The system does NOT process or store money; all values are proposed
/// and informational for this academic prototype.
library;

import 'dart:math' as math;

class PricingConfig {
  static const bool paymentsEnabled = false;

  static const String academicNotice =
      'Academic prototype. No payments are processed; prices are proposed.';

  static const String currency = '₱';
  static const String freeForMusicians = 'Always free for musicians';
  static const String feePaidByVenue = 'paid by the venue';
  static const String year1 = 'Year 1';

  // Booking success fee: 3% of the budget, clamped to ₱100–₱500.
  static const double bookingFeeRate = 0.03;
  static const int bookingFeeMin = 100;
  static const int bookingFeeMax = 500;
  static const double maxBudget = 1000000;

  // Founding Venue Pass (Months 1–2).
  static const int foundingVenuePass = 299;
  static const int foundingFreeBoosts = 2;

  // Featured boosts (from Month 3).
  static const int boost7Days = 199;
  static const int boost30Days = 499;
  static const int genreSpotlight = 299;
  static const int foundingBoostValue = boost7Days * foundingFreeBoosts; // 398

  // Optional plans, launched only after repeat usage.
  static const int musicianPro = 99;
  static const int venueStarter = 499;
  static const int venuePro = 999;
  static const int recruiter = 799;

  // Later: in-app payment after about 50+ bookings a month.
  static const int laterBookingThreshold = 50;
  static const double laterVenueRate = 0.03;
  static const double laterMusicianRate = 0.02;
  static const int laterMusicianFreeGigs = 3;

  // Worked example used on the pricing page.
  static const int exampleGigBudget = 6000;
  static const int exampleBookingFee = 180;
  static const int exampleVenueTotal = 6180;
}

/// The venue-only booking success fee for a gig budget.
///
/// 3% of the budget, rounded to the nearest peso, then clamped between
/// ₱100 and ₱500. A ₱0 budget therefore still shows the ₱100 minimum.
int bookingFee(num budget) {
  final safe = budget.isFinite ? math.max(0, budget) : 0;
  final raw = (safe * PricingConfig.bookingFeeRate).round();
  return raw
      .clamp(PricingConfig.bookingFeeMin, PricingConfig.bookingFeeMax)
      .toInt();
}

/// What the venue pays in total for a gig: budget + booking fee.
int venueTotal(num budget) {
  final safe = budget.isFinite ? math.max(0, budget) : 0;
  return safe.round() + bookingFee(safe);
}
