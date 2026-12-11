import 'dart:async';
import 'dart:convert' show base64Encode;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/env.dart';
import '../../core/utils/polyline.dart';
import '../backend.dart';
import '../models/models.dart';
import 'api_client.dart';
import 'api_realtime.dart';
import 'api_session.dart';

/// [AppBackend] on the AutoWave API (autowave-backend). Selected with `--dart-define=API_URL=...`.
///
/// Differences from the Supabase backend, all on the API's side:
/// - Money is never held by AutoWave: each job is paid at Flutterwave's checkout and held in
///   Flutterwave escrow, so there are no top-ups, test money or withdrawals ([holdsBalance] false).
/// - Google sign-in uses the phone's own Google account picker (not a browser redirect).
class ApiBackend implements AppBackend {
  ApiBackend._(this._api, this._sessions, this._live, this._recoveryToken);

  final ApiClient _api;
  final ApiSessionStore _sessions;
  final ApiRealtime _live;

  /// A password-reset link opened in the web app (`?token=...`), waiting for a new password.
  String? _recoveryToken;

  /// The live map is keyed by job; the screens ask by mechanic, so remember whose job is whose.
  final _requestByMechanic = <String, String>{};
  Future<void>? _googleReady;

  static const _paymentWait = Duration(minutes: 15);
  static const _paymentPoll = Duration(seconds: 3);

  /// Restores the saved session (if any) before the first screen shows.
  static Future<ApiBackend> connect(String baseUrl) async {
    final url = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final sessions = ApiSessionStore();
    await sessions.restore();
    final api = ApiClient(url, sessions);
    final recovery = kIsWeb ? Uri.base.queryParameters['token'] : null;
    return ApiBackend._(api, sessions, ApiRealtime(url, api.accessToken), recovery);
  }

  @override
  bool get isDemo => false;

  @override
  bool get holdsBalance => false;

  // ---- Auth -----------------------------------------------------------------
  @override
  String? get currentUserId => _sessions.current?.userId;

  @override
  String? get currentEmail => _sessions.current?.email;

  @override
  Stream<String?> get userChanges => _sessions.userChanges;

  Future<void> _signIn(String path, Map<String, Object?> body) async {
    final res = await _api.post(path, body: body, auth: false);
    await _sessions.save(ApiSession.fromResponse(_map(res)));
  }

  @override
  Future<void> signInWithEmail(String email, String password) =>
      _signIn('/auth/email/login', {'email': email.trim(), 'password': password});

  @override
  Future<void> sendEmailCode(String email) async {
    await _api.post('/auth/email/code', body: {'email': email.trim()}, auth: false);
  }

  @override
  Future<void> verifyEmailCode(String email, String code) =>
      _signIn('/auth/email/verify', {'email': email.trim(), 'code': code.trim()});

  @override
  Future<void> resetPassword(String email) async {
    await _api.post('/auth/password/forgot', body: {'email': email.trim()}, auth: false);
  }

  @override
  Stream<void> get passwordRecovery => _recoveryToken == null ? const Stream.empty() : Stream.value(null);

  @override
  void simulatePasswordRecovery() {}

  @override
  Future<void> sendPhoneCode(String phoneE164) async {
    await _api.post('/auth/phone/code', body: {'phone': phoneE164}, auth: false);
  }

  @override
  Future<void> verifyPhoneCode(String phoneE164, String code) =>
      _signIn('/auth/phone/verify', {'phone': phoneE164, 'code': code.trim()});

  @override
  Future<void> signInWithGoogle() async {
    final google = GoogleSignIn.instance;
    if (kIsWeb || !google.supportsAuthenticate()) {
      throw const AppException('Google sign-in works in the phone app. Use your email or phone number here.');
    }
    if (Env.googleServerClientId.isEmpty) {
      throw const AppException('Google sign-in isn\'t switched on in this build yet. Use your email or phone number.');
    }
    final iosClientId = defaultTargetPlatform == TargetPlatform.iOS && Env.googleIosClientId.isNotEmpty
        ? Env.googleIosClientId
        : null;
    await (_googleReady ??= google.initialize(clientId: iosClientId, serverClientId: Env.googleServerClientId));

    final GoogleSignInAccount account;
    try {
      account = await google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return; // they closed the account picker
      throw const AppException('Google sign-in didn\'t work. Try again.');
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) throw const AppException('Google sign-in didn\'t work. Try again.');
    await _signIn('/auth/google', {'id_token': idToken});
  }

  @override
  Future<void> signOut() async {
    final session = _sessions.current;
    _live.close();
    if (session != null) {
      try {
        await _api.post('/auth/logout', body: {'refresh_token': session.refreshToken}, auth: false);
      } catch (_) {
        // Signed out on this phone either way; the token expires on its own.
      }
    }
    await _sessions.clear();
  }

  // ---- Profile --------------------------------------------------------------
  @override
  Future<Profile?> myProfile() async {
    if (currentUserId == null) return null;
    final m = _map(await _api.get('/me'));
    return Profile.fromMap(m, email: m['email'] as String?);
  }

  @override
  Future<void> setRole(UserRole role, {String? fullName, String? phone, String? countryCode}) async {
    await _api.post('/me/role', body: {
      'role': role.name,
      'full_name': ?fullName,
      'phone': ?phone,
      'country_code': ?countryCode,
    });
  }

  @override
  Future<void> updateProfile({required String fullName, required String phone, required String countryCode}) async {
    await _api.patch('/me', {'full_name': fullName, 'phone': phone, 'country_code': countryCode});
  }

  /// Also finishes a password reset: after the reset link, the new password goes with its token.
  @override
  Future<void> setCredentials({String? email, String? password}) async {
    final token = _recoveryToken;
    if (token != null && password != null) {
      await _signIn('/auth/password/reset', {'token': token, 'password': password});
      _recoveryToken = null;
      if (email == null) return;
    }
    await _api.patch('/me/credentials', {'email': ?email, 'password': ?password});
  }

  @override
  Future<void> saveOnboarding(Map<String, dynamic> answers) async {
    await _api.put('/me/onboarding', {'answers': answers});
  }

  // ---- Places ---------------------------------------------------------------
  @override
  Future<List<PlaceSuggestion>> placeAutocomplete(String input,
      {double? lat, double? lng, String? country, String? session}) async {
    final r = _map(await _api.get('/places/autocomplete',
        query: {'input': input, 'lat': lat, 'lng': lng, 'country': country, 'session': session}));
    return [
      for (final p in _list(r['predictions']))
        PlaceSuggestion(
          placeId: p['place_id'] as String,
          title: (p['title'] as String?) ?? '',
          subtitle: (p['subtitle'] as String?) ?? '',
        ),
    ];
  }

  @override
  Future<Place> placeDetails(PlaceSuggestion s, {String? session}) async {
    final r = _map(await _api.get('/places/${Uri.encodeComponent(s.placeId)}', query: {'session': session}));
    return Place(
      address: (r['address'] as String?) ?? s.title,
      title: s.title,
      lat: (r['lat'] as num).toDouble(),
      lng: (r['lng'] as num).toDouble(),
    );
  }

  // ---- Driver ---------------------------------------------------------------
  @override
  Future<List<MechanicSummary>> searchMechanics(
      {required double lat, required double lng, int? budgetKobo, String? service, double radiusKm = 25}) async {
    final rows = await _api.get('/mechanics/search', query: {
      'lat': lat,
      'lng': lng,
      'budget_kobo': budgetKobo,
      'service': (service == null || service.isEmpty) ? null : service,
      'radius_km': radiusKm,
    });
    return _list(rows).map(MechanicSummary.fromMap).toList();
  }

  @override
  Future<List<Review>> mechanicReviews(String mechanicId) async =>
      _list(await _api.get('/mechanics/$mechanicId/reviews', query: {'limit': 30})).map(Review.fromMap).toList();

  @override
  Future<String> createRequest(
      {required String mechanicId, required String serviceType, String? description, required Place place, int? budgetKobo}) async {
    final r = _map(await _api.post('/requests', body: {
      'mechanic_id': mechanicId,
      'service_type': serviceType,
      'description': ?description,
      'pickup_address': place.address,
      'pickup_lat': place.lat,
      'pickup_lng': place.lng,
      'budget_kobo': ?budgetKobo,
    }));
    return r['id'] as String;
  }

  @override
  Stream<ServiceRequest?> watchRequest(String requestId) => _live.channel('request:$requestId').map((data) {
        if (data is! Map) return null;
        final request = ServiceRequest.fromMap(Map<String, dynamic>.from(data));
        _requestByMechanic[request.mechanicId] = request.id;
        return request;
      });

  @override
  Future<ServiceRequest?> activeRequest() async {
    final r = await _api.get('/requests/active');
    return r == null ? null : ServiceRequest.fromMap(_map(r));
  }

  @override
  Future<List<ServiceRequest>> myJobs({int limit = 30}) async =>
      _list(await _api.get('/requests', query: {'limit': limit})).map(ServiceRequest.fromMap).toList();

  @override
  Future<void> cancelRequest(String requestId, {String? reason}) async {
    await _api.post('/requests/$requestId/cancel', body: {'reason': ?reason});
  }

  @override
  Future<void> expireStale() async {
    await _api.post('/requests/expire-stale');
  }

  @override
  Future<Counterpart> counterpart(String requestId) async {
    final m = _map(await _api.get('/requests/$requestId/counterpart'));
    final name = (m['display_name'] as String?)?.trim();
    return Counterpart(name: (name == null || name.isEmpty) ? 'Your mechanic' : name, phone: m['phone'] as String?);
  }

  @override
  Stream<MechanicPoint?> watchMechanicLocation(String mechanicId) {
    final requestId = _requestByMechanic[mechanicId];
    if (requestId == null) return Stream.value(null);
    return _live.channel('mechanic-location:$requestId').map((data) => data is Map ? _point(data) : null);
  }

  @override
  Future<EtaResult> fetchEta(String requestId, {bool includeRoute = false}) async {
    final m = _map(await _api.get('/requests/$requestId/eta', query: {'include_route': includeRoute}));
    final mechanic = m['mechanic'];
    return EtaResult(
      seconds: (m['seconds'] as num?)?.toInt(),
      meters: (m['meters'] as num?)?.toInt(),
      route: m['route'] is String ? decodePolyline(m['route'] as String) : null,
      mechanic: mechanic is Map ? _point(mechanic) : null,
    );
  }

  @override
  Future<bool> hasReviewed(String requestId) async =>
      (_map(await _api.get('/requests/$requestId/review'))['reviewed'] as bool?) ?? false;

  @override
  Future<void> submitReview({required String requestId, required String mechanicId, required int rating, String? comment}) async {
    final text = comment?.trim();
    await _api.post('/requests/$requestId/review', body: {
      'rating': rating,
      if (text != null && text.isNotEmpty) 'comment': text,
    });
  }

  // ---- Mechanic -------------------------------------------------------------
  @override
  Future<WorkshopProfile?> myWorkshop() async {
    final r = await _api.get('/me/workshop');
    return r == null ? null : WorkshopProfile.fromMap(_map(r));
  }

  @override
  Future<void> saveWorkshop(WorkshopProfile w) async {
    await _api.put('/me/workshop', {
      'business_name': w.businessName,
      'bio': w.bio,
      'services': w.services,
      'min_price_kobo': w.minPriceKobo,
      'base_address': w.baseAddress,
      'base_lat': w.baseLat,
      'base_lng': w.baseLng,
      'service_radius_km': w.serviceRadiusKm,
      'years_experience': w.yearsExperience,
    });
  }

  @override
  Future<void> setOnline(bool online) async {
    await _api.put('/me/workshop/online', {'online': online});
  }

  /// The current list, then the whole list again after every change (newest first).
  @override
  Stream<List<ServiceRequest>> watchMechanicJobs() {
    final jobs = <String, ServiceRequest>{};
    return _live.channel('mechanic-jobs').map((data) {
      if (data is List) {
        jobs.clear();
        for (final row in data) {
          final r = ServiceRequest.fromMap(Map<String, dynamic>.from(row as Map));
          jobs[r.id] = r;
        }
      } else if (data is Map) {
        final r = ServiceRequest.fromMap(Map<String, dynamic>.from(data));
        jobs[r.id] = r;
      }
      return jobs.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  @override
  Future<void> respondToRequest(String requestId, {required bool accept, int? quoteKobo, int? etaMinutes}) async {
    await _api.post('/requests/$requestId/respond', body: {
      'accept': accept,
      'quote_kobo': ?quoteKobo,
      'eta_minutes': ?etaMinutes,
    });
  }

  @override
  Future<void> updateJobStatus(String requestId, RequestStatus status) async {
    await _api.post('/requests/$requestId/status', body: {'status': requestStatusToDb(status)});
  }

  @override
  Future<void> publishLocation(double lat, double lng, double? heading) async {
    await _api.put('/me/location', {'lat': lat, 'lng': lng, 'heading': ?heading});
  }

  // ---- Wallet + escrow (Flutterwave holds the money) -------------------------
  @override
  Future<WalletSummary> walletSummary() async {
    final m = _map(await _api.get('/wallet'));
    int kobo(String key) => (m[key] as num?)?.toInt() ?? 0;
    return WalletSummary(
      availableKobo: 0,
      inEscrowKobo: kobo('in_escrow_kobo'),
      incomingKobo: kobo('incoming_kobo'),
      allowTestTopups: false,
      paidOutKobo: kobo('paid_out_kobo'),
      spentKobo: kobo('spent_kobo'),
    );
  }

  @override
  Future<List<WalletTxn>> transactions({int limit = 50}) async =>
      _list(await _api.get('/wallet/transactions', query: {'limit': limit})).map(WalletTxn.fromMap).toList();

  static const _payPerJob = AppException('There\'s no wallet to top up: you pay for each job at checkout.');

  @override
  Future<({String url, String reference})> startTopup(int amountKobo) => throw _payPerJob;

  @override
  Future<String> verifyTopup(String reference) => throw _payPerJob;

  @override
  Future<void> testTopup(int amountKobo) => throw _payPerJob;

  /// Opens Flutterwave's checkout for the mechanic's quote, then waits until Flutterwave confirms
  /// the money is held. The job screen also updates live from the server either way.
  @override
  Future<void> fundEscrow(String requestId) async {
    final checkout = _map(await _api.post('/requests/$requestId/escrow'));
    final opened = await launchUrl(
      Uri.parse(checkout['checkout_url'] as String),
      mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
    );
    if (!opened) throw const AppException('Couldn\'t open the payment page. Try again.');

    final deadline = DateTime.now().add(_paymentWait);
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(_paymentPoll);
      try {
        final result = _map(await _api.post('/requests/$requestId/escrow/verify'));
        switch (result['payment']) {
          case 'held':
            return;
          case 'failed':
            throw const AppException('The payment didn\'t go through, so nothing was taken. Try again.');
        }
      } on AppException catch (e) {
        if (e.message.startsWith('The payment didn\'t go through')) rethrow;
        // A blip while waiting: keep waiting.
      }
    }
    throw const AppException('We haven\'t heard from Flutterwave yet. This job updates as soon as your payment is confirmed.');
  }

  @override
  Future<void> releaseEscrow(String requestId) async {
    await _api.post('/requests/$requestId/escrow/release');
  }

  @override
  Future<void> disputeEscrow(String requestId, String reason) async {
    await _api.post('/requests/$requestId/escrow/dispute', body: {'reason': reason});
  }

  @override
  Future<List<Bank>> banks() async => [
        for (final b in _list(await _api.get('/banks'))) Bank(b['name'] as String, b['code'] as String),
      ];

  @override
  Future<String?> resolveAccount(String accountNumber, String bankCode) async {
    final m = _map(await _api.get('/banks/resolve', query: {'account_number': accountNumber, 'bank_code': bankCode}));
    return m['account_name'] as String?;
  }

  @override
  Future<PayoutAccount?> payoutAccount() async {
    final r = await _api.get('/me/payout-account');
    if (r == null) return null;
    final m = _map(r);
    return PayoutAccount(
      bankName: m['bank_name'] as String,
      bankCode: m['bank_code'] as String,
      accountNumber: m['account_number'] as String,
      accountName: m['account_name'] as String?,
    );
  }

  @override
  Future<void> savePayoutAccount(PayoutAccount a) async {
    await _api.put('/me/payout-account', {
      'bank_name': a.bankName,
      'bank_code': a.bankCode,
      'account_number': a.accountNumber,
      'account_name': a.accountName,
    });
  }

  @override
  Future<String> withdraw(int amountKobo) =>
      throw const AppException('Job payments go straight to your bank account when the driver releases them.');

  // ---- Recycling ------------------------------------------------------------
  // Staff collect the items and AutoWave pays the person's bank account through Flutterwave.

  @override
  Future<List<RecyclingRate>> recyclingRates() async =>
      _list(await _api.get('/recycling/rates')).map(RecyclingRate.fromMap).toList();

  @override
  Future<List<RecyclingCentre>> recyclingCentres() async =>
      _list(await _api.get('/recycling/centres')).map(RecyclingCentre.fromMap).toList();

  @override
  Future<List<RecyclingRequest>> myRecycling() async =>
      _list(await _api.get('/recycling/requests')).map(RecyclingRequest.fromMap).toList();

  @override
  Future<RecyclingImpact> recyclingImpact() async {
    final m = _map(await _api.get('/recycling/impact'));
    return RecyclingImpact(
      co2Kg: (m['total_co2_kg'] as num?)?.toDouble() ?? 0,
      paidKobo: (m['total_paid_kobo'] as num?)?.toInt() ?? 0,
      items: (m['items'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<void> submitRecycling({
    required String itemType,
    required double quantity,
    String? condition,
    String? notes,
    required String method,
    String? centreId,
    Place? pickup,
    DateTime? preferredDate,
  }) async {
    await _api.post('/recycling/requests', body: {
      'item_type': itemType,
      'quantity': quantity,
      'condition': condition,
      'notes': (notes == null || notes.isEmpty) ? null : notes,
      'method': method,
      'centre_id': method == 'dropoff' ? centreId : null,
      'pickup_address': method == 'pickup' ? pickup?.address : null,
      'pickup_lat': method == 'pickup' ? pickup?.lat : null,
      'pickup_lng': method == 'pickup' ? pickup?.lng : null,
      'preferred_date': preferredDate == null ? null : _calendarDate(preferredDate),
    });
  }

  @override
  Future<void> cancelRecycling(String id) async {
    await _api.post('/recycling/requests/$id/cancel');
  }

  /// The day the person picked, as `YYYY-MM-DD` (no timezone shift).
  static String _calendarDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // ---- AutoLearn ------------------------------------------------------------
  @override
  Future<List<LearnMessage>> learnHistory() async => [
        for (final m in _list(await _api.get('/learn/messages')))
          LearnMessage(
            role: m['role'] as String,
            content: m['content'] as String,
            createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
          ),
      ];

  @override
  Future<String> askAutoLearn({required String message, required String level, required String language, String? topic}) async {
    final r = _map(await _api.post('/learn/messages',
        body: {'message': message, 'level': level, 'language': language, 'topic': ?topic}));
    return (r['reply'] as String?) ?? '';
  }

  @override
  Future<void> clearLearnHistory() async {
    await _api.delete('/learn/messages');
  }

  @override
  Future<List<QuizQuestion>> learnQuiz({required String topic, required String level, required String language, int count = 5}) async {
    final r = _map(await _api.post('/learn/quizzes',
        body: {'topic': topic, 'level': level, 'language': language, 'count': count}));
    final questions = [for (final q in _list(r['questions'])) ?QuizQuestion.tryParse(q)];
    if (questions.isEmpty) throw const AppException('AutoLearn couldn\'t make a quiz this time. Try again.');
    return questions;
  }

  @override
  Future<CarScanResult> scanCar({required List<Uint8List> photos, String? note, required String language, bool forMechanic = false}) async {
    final r = await _api.post('/scans', body: {
      'photos': [for (final p in photos) base64Encode(p)],
      'note': ?note,
      'language': language,
      'audience': forMechanic ? 'mechanic' : 'driver',
    });
    return CarScanResult.fromJson(_map(r));
  }

  // ---- JSON helpers ---------------------------------------------------------
  static Map<String, dynamic> _map(Object? v) =>
      v is Map ? Map<String, dynamic>.from(v) : throw const AppException('Unexpected reply from the server.');

  static List<Map<String, dynamic>> _list(Object? v) =>
      v is List ? [for (final e in v) Map<String, dynamic>.from(e as Map)] : const [];

  static MechanicPoint _point(Map<dynamic, dynamic> m) => MechanicPoint(
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
        updatedAt: m['updated_at'] is String ? DateTime.tryParse(m['updated_at'] as String)?.toLocal() : null,
      );
}
