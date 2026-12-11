import 'package:flutter/material.dart';

import '../../../app/session.dart';
import '../../../core/config/env.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../../auth/data/countries.dart';
import '../data/onboarding_data.dart';
import '../widgets/onboarding_steps.dart';

enum _Step { role, account, car, habits, business, services, area, background }

/// Set-up after someone has verified their phone, email or Google account:
/// complete the account (name, any missing contact detail, a password), pick
/// driver or mechanic, then a few quick questions. Mechanics also set up
/// their workshop here. The role and answers are saved on the last step, so
/// leaving halfway just starts the questions again.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key, required this.profile});

  final Profile profile;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  late final OnboardingData _data;
  final _pages = PageController();
  int _index = 0;
  String? _savedCredentials;

  late final bool _needsEmail = (widget.profile.email ?? '').isEmpty;
  late final bool _needsPhone = (widget.profile.phone ?? '').isEmpty;

  @override
  void initState() {
    super.initState();
    _data = OnboardingData(country: countryByCode(widget.profile.countryCode ?? Env.defaultCountry));
    _data.name.text = widget.profile.fullName ?? '';
  }

  @override
  void dispose() {
    _pages.dispose();
    _data.dispose();
    super.dispose();
  }

  List<_Step> get _steps => switch (_data.role) {
        null => const [_Step.account, _Step.role],
        UserRole.driver => const [_Step.account, _Step.role, _Step.car, _Step.habits],
        UserRole.mechanic => const [_Step.account, _Step.role, _Step.business, _Step.services, _Step.area, _Step.background],
      };

  /// Question steps nobody has to answer.
  bool get _skippable => const {_Step.car, _Step.habits, _Step.background}.contains(_steps[_index]);

  bool get _isLast => _index == _steps.length - 1;

  String get _buttonLabel {
    if (!_isLast) return 'Continue';
    return _data.role == UserRole.mechanic ? 'Start getting jobs' : 'Start exploring';
  }

  // ---- Moving between steps --------------------------------------------------

  void _goTo(int i) {
    FocusScope.of(context).unfocus();
    setState(() => _index = i);
    _pages.animateToPage(i, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  Future<void> _next() async {
    await _validate(_steps[_index]);
    if (!mounted) return;
    if (_isLast) {
      await _finish();
    } else {
      _goTo(_index + 1);
    }
  }

  Future<void> _skip() async {
    if (_isLast) {
      await _finish();
    } else {
      _goTo(_index + 1);
    }
  }

  void _back() {
    if (_index > 0) _goTo(_index - 1);
  }

  // ---- Checking each step ----------------------------------------------------

  Future<void> _validate(_Step step) async {
    final d = _data;
    switch (step) {
      case _Step.role:
        if (d.role == null) throw const AppException('Choose how you\'ll use AutoWave.');
      case _Step.account:
        if (d.name.text.trim().length < 2) throw const AppException('Enter your full name.');
        if (_needsEmail) {
          final email = d.email.text.trim();
          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) throw const AppException('Enter a valid email address.');
        }
        if (_needsPhone && !d.country.looksValid(d.phone.text)) {
          throw const AppException('Add a phone number so you can be reached on a job.');
        }
        if (d.password.text.length < 8) throw const AppException('Your password needs at least 8 characters.');
        // Saved here (not at the end) so a taken email or weak password shows
        // up now. Saved again only if they go back and change it.
        final key = '${_needsEmail ? d.email.text.trim() : ''}|${d.password.text}';
        if (key != _savedCredentials) {
          await backend.setCredentials(email: _needsEmail ? d.email.text.trim() : null, password: d.password.text);
          _savedCredentials = key;
        }
      case _Step.car:
        final year = d.carYear.text.trim();
        if (year.isNotEmpty) {
          final y = int.tryParse(year);
          if (y == null || y < 1980 || y > DateTime.now().year + 1) throw const AppException('Check the year of your car.');
        }
      case _Step.habits:
      case _Step.background:
        break;
      case _Step.business:
        if (d.business.text.trim().length < 2) throw const AppException('Add your business name.');
      case _Step.services:
        if (d.services.isEmpty) throw const AppException('Pick at least one service you offer.');
        final price = parseNairaToKobo(d.price.text);
        if (price == null || price < 10000) throw const AppException('Set your starting price (at least ₦100).');
      case _Step.area:
        if (d.place == null) throw const AppException('Add your workshop location.');
    }
  }

  // ---- Saving ----------------------------------------------------------------

  Future<void> _finish() async {
    final d = _data;
    final role = d.role!;
    await backend.setRole(
      role,
      fullName: d.name.text.trim(),
      phone: _needsPhone ? d.country.toE164(d.phone.text) : null,
      countryCode: d.country.code,
    );
    if (role == UserRole.mechanic) {
      final place = d.place!;
      await backend.saveWorkshop(
        WorkshopProfile(
          businessName: d.business.text.trim(),
          bio: d.bio.text.trim(),
          services: d.services.toList(),
          minPriceKobo: parseNairaToKobo(d.price.text)!,
          baseAddress: place.address,
          baseLat: place.lat,
          baseLng: place.lng,
          serviceRadiusKm: d.radiusKm.round(),
          yearsExperience: int.tryParse(d.years.text.trim()) ?? 0,
        ),
      );
    }
    try {
      await backend.saveOnboarding(d.answers());
    } catch (_) {
      // The answers are a bonus: never hold up someone who's otherwise done.
    }
    refreshSession();
  }

  // ---- UI --------------------------------------------------------------------

  Widget _stepView(_Step step) {
    void changed() => setState(() {});
    return switch (step) {
      _Step.role => RoleStep(data: _data, onChanged: changed),
      _Step.account => AccountStep(
          data: _data,
          profile: widget.profile,
          needsEmail: _needsEmail,
          needsPhone: _needsPhone,
          onChanged: changed,
        ),
      _Step.car => CarStep(data: _data, onChanged: changed),
      _Step.habits => HabitsStep(data: _data, onChanged: changed),
      _Step.business => BusinessStep(data: _data),
      _Step.services => ServicesStep(data: _data, onChanged: changed),
      _Step.area => AreaStep(data: _data, onChanged: changed),
      _Step.background => BackgroundStep(data: _data, onChanged: changed),
    };
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    // Until a role is chosen, show a bar for the shorter (driver) path.
    final total = _data.role == null ? 4 : steps.length;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.sm, AppSpace.sm, AppSpace.md, 0),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: _index > 0
                        ? IconButton(tooltip: 'Back', onPressed: _back, icon: const Icon(Icons.arrow_back_rounded))
                        : null,
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        for (var i = 0; i < total; i++)
                          Expanded(
                            child: Container(
                              height: 4,
                              margin: EdgeInsets.only(right: i == total - 1 ? 0 : 5),
                              decoration: BoxDecoration(
                                color: i <= _index ? AppColors.ink : AppColors.line,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  if (_index == 0)
                    TextButton(onPressed: backend.signOut, child: const Text('Sign out'))
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: steps.length,
                itemBuilder: (_, i) => _stepView(steps[i]),
              ),
            ),
          ],
        ),
      ),
      // In the bottom bar (not the body) so error messages float above the
      // button instead of covering it.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BusyButton(label: _buttonLabel, onPressed: _next),
              if (_skippable) TextButton(onPressed: _skip, child: const Text('Skip for now')),
            ],
          ),
        ),
      ),
    );
  }
}
