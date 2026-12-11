import 'dart:typed_data';

import 'models/models.dart';

export '../core/errors/app_exception.dart';

/// Everything the screens need from the server. Two implementations:
///  - [SupabaseBackend]: the real thing.
///  - [DemoBackend]: in-memory sample data with a simulated mechanic/driver,
///    used with --dart-define=DEMO=true.
abstract class AppBackend {
  bool get isDemo;

  /// True when AutoWave keeps a spendable wallet balance (top-ups, withdrawals).
  /// False on the AutoWave API: the payment provider holds each job's money in escrow and pays
  /// mechanics straight to their bank, so the wallet only shows totals and history.
  bool get holdsBalance;

  // ---- Auth -----------------------------------------------------------------
  String? get currentUserId;
  String? get currentEmail;
  Stream<String?> get userChanges;
  Future<void> signInWithEmail(String email, String password);

  /// Emails a 6-digit code. Works for new and returning people alike.
  Future<void> sendEmailCode(String email);
  Future<void> verifyEmailCode(String email, String code);
  Future<void> resetPassword(String email);

  /// Fires when the person opens the reset link from their email: the app
  /// should then ask for a new password.
  Stream<void> get passwordRecovery;

  /// Demo mode only: pretend the reset link was opened. Does nothing for real.
  void simulatePasswordRecovery();
  Future<void> sendPhoneCode(String phoneE164);
  Future<void> verifyPhoneCode(String phoneE164, String code);
  Future<void> signInWithGoogle();
  Future<void> signOut();

  // ---- Profile --------------------------------------------------------------
  Future<Profile?> myProfile();
  Future<void> setRole(UserRole role, {String? fullName, String? phone, String? countryCode});
  Future<void> updateProfile({required String fullName, required String phone, required String countryCode});

  /// For someone who signed up with a phone number: add an email and password
  /// so they can also sign in that way.
  Future<void> setCredentials({String? email, String? password});

  /// Stores the answers from the sign-up questions. Never blocks sign-up:
  /// callers ignore failures.
  Future<void> saveOnboarding(Map<String, dynamic> answers);

  // ---- Places ---------------------------------------------------------------
  Future<List<PlaceSuggestion>> placeAutocomplete(String input, {double? lat, double? lng, String? country, String? session});
  Future<Place> placeDetails(PlaceSuggestion s, {String? session});

  // ---- Driver: search + requests --------------------------------------------
  Future<List<MechanicSummary>> searchMechanics({required double lat, required double lng, int? budgetKobo, String? service, double radiusKm = 25});
  Future<List<Review>> mechanicReviews(String mechanicId);
  Future<String> createRequest({
    required String mechanicId,
    required String serviceType,
    String? description,
    required Place place,
    int? budgetKobo,
  });
  Stream<ServiceRequest?> watchRequest(String requestId);
  Future<ServiceRequest?> activeRequest();
  Future<List<ServiceRequest>> myJobs({int limit = 30});
  Future<void> cancelRequest(String requestId, {String? reason});
  Future<void> expireStale();
  Future<Counterpart> counterpart(String requestId);
  Stream<MechanicPoint?> watchMechanicLocation(String mechanicId);
  Future<EtaResult> fetchEta(String requestId, {bool includeRoute = false});
  Future<bool> hasReviewed(String requestId);
  Future<void> submitReview({required String requestId, required String mechanicId, required int rating, String? comment});

  // ---- Mechanic -------------------------------------------------------------
  Future<WorkshopProfile?> myWorkshop();
  Future<void> saveWorkshop(WorkshopProfile w);
  Future<void> setOnline(bool online);
  Stream<List<ServiceRequest>> watchMechanicJobs();
  Future<void> respondToRequest(String requestId, {required bool accept, int? quoteKobo, int? etaMinutes});
  Future<void> updateJobStatus(String requestId, RequestStatus status);
  Future<void> publishLocation(double lat, double lng, double? heading);

  // ---- Wallet + escrow ------------------------------------------------------
  Future<WalletSummary> walletSummary();
  Future<List<WalletTxn>> transactions({int limit = 50});
  Future<({String url, String reference})> startTopup(int amountKobo);
  Future<String> verifyTopup(String reference);
  Future<void> testTopup(int amountKobo);
  Future<void> fundEscrow(String requestId);
  Future<void> releaseEscrow(String requestId);
  Future<void> disputeEscrow(String requestId, String reason);
  Future<List<Bank>> banks();
  Future<String?> resolveAccount(String accountNumber, String bankCode);
  Future<PayoutAccount?> payoutAccount();
  Future<void> savePayoutAccount(PayoutAccount a);

  /// Returns a short status message for the user.
  Future<String> withdraw(int amountKobo);

  // ---- Recycling ------------------------------------------------------------
  Future<List<RecyclingRate>> recyclingRates();
  Future<List<RecyclingCentre>> recyclingCentres();
  Future<List<RecyclingRequest>> myRecycling();
  Future<RecyclingImpact> recyclingImpact();
  Future<void> submitRecycling({
    required String itemType,
    required double quantity,
    String? condition,
    String? notes,
    required String method,
    String? centreId,
    Place? pickup,
    DateTime? preferredDate,
  });
  Future<void> cancelRecycling(String id);

  // ---- AutoLearn ------------------------------------------------------------
  Future<List<LearnMessage>> learnHistory();
  Future<String> askAutoLearn({required String message, required String level, required String language, String? topic});
  Future<void> clearLearnHistory();

  /// A fresh multiple-choice quiz on [topic] (empty topic: any car/science topic).
  Future<List<QuizQuestion>> learnQuiz({required String topic, required String level, required String language, int count = 5});

  /// AI car scanner: JPEG [photos] of the car (up to 4) plus an optional
  /// description of the symptoms. [forMechanic] asks for technical detail.
  Future<CarScanResult> scanCar({required List<Uint8List> photos, String? note, required String language, bool forMechanic = false});
}

/// The active backend, chosen once in main() (AutoWave API, Supabase, or demo data).
late AppBackend backend;
