import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/widgets.dart';
import '../data/backend.dart';
import '../data/models/models.dart';
import '../features/auth/screens/reset_password_screen.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/driver/driver_shell.dart';
import '../features/mechanic/mechanic_shell.dart';
import '../features/onboarding/screens/onboarding_flow.dart';
import '../features/onboarding/screens/workshop_setup_screen.dart';
import 'session.dart';

/// Decides the first screen:
/// signed out → splash, intro, then welcome; no role yet → onboarding;
/// mechanic without a workshop → workshop setup; otherwise the role's home.
class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  StreamSubscription<String?>? _sub;
  StreamSubscription<void>? _recoverySub;
  String? _uid;
  Profile? _profile;
  bool _hasWorkshop = false;
  bool _loading = true;
  Object? _error;

  /// True after the reset link from the email is opened: ask for a new password.
  bool _recovering = false;

  @override
  void initState() {
    super.initState();
    _uid = backend.currentUserId;
    _sub = backend.userChanges.listen((id) {
      if (id != _uid) {
        _uid = id;
        _load();
      }
    });
    // The reset link signs the person in and fires this. Close any screens on
    // top (login, forgot password...) so the new-password screen is what shows.
    _recoverySub = backend.passwordRecovery.listen((_) {
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      setState(() => _recovering = true);
    });
    sessionVersion.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _recoverySub?.cancel();
    sessionVersion.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    if (_uid == null) {
      setState(() {
        _profile = null;
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final profile = await backend.myProfile();
      final hasWorkshop = profile?.role == UserRole.mechanic && (await backend.myWorkshop()) != null;
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _hasWorkshop = hasWorkshop;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_recovering) return ResetPasswordScreen(onDone: () => setState(() => _recovering = false));
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.ink,
        body: Center(child: CircularProgressIndicator(color: AppColors.signal)),
      );
    }
    if (_uid == null) return const SignedOutFlow();
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Can\'t reach AutoWave',
            message: friendlyError(_error!),
            action: Column(
              children: [
                ElevatedButton(onPressed: _load, child: const Text('Try again')),
                TextButton(onPressed: backend.signOut, child: const Text('Sign out')),
              ],
            ),
          ),
        ),
      );
    }

    final profile = _profile!;
    return switch (profile.role) {
      null => OnboardingFlow(profile: profile),
      UserRole.mechanic => _hasWorkshop ? MechanicShell(profile: profile) : const WorkshopSetupScreen(firstTime: true),
      UserRole.driver => DriverShell(profile: profile),
    };
  }
}
