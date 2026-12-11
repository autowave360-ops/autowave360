import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../../auth/widgets/password_field.dart';
import '../../auth/widgets/phone_field.dart';
import '../../places/place_picker_screen.dart';
import '../data/onboarding_data.dart';
import 'onboarding_widgets.dart';
import 'role_option.dart';

/// Step: driver or mechanic.
class RoleStep extends StatelessWidget {
  const RoleStep({super.key, required this.data, required this.onChanged});

  final OnboardingData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return StepPage(
      title: 'How will you use AutoWave?',
      subtitle: 'Pick one. You can\'t switch later without contacting support.',
      children: [
        RoleOption(
          icon: Icons.directions_car_filled_rounded,
          title: 'I drive',
          description: 'Find mechanics, track them to you, pay safely, recycle and learn.',
          selected: data.role == UserRole.driver,
          onTap: () {
            data.role = UserRole.driver;
            onChanged();
          },
        ),
        const SizedBox(height: AppSpace.md),
        RoleOption(
          icon: Icons.build_rounded,
          title: 'I\'m a mechanic',
          description: 'Get job requests near your workshop and get paid through escrow.',
          selected: data.role == UserRole.mechanic,
          onTap: () {
            data.role = UserRole.mechanic;
            onChanged();
          },
        ),
      ],
    );
  }
}

/// Step: name, plus whichever of email, phone and password we don't have yet.
class AccountStep extends StatelessWidget {
  const AccountStep({
    super.key,
    required this.data,
    required this.profile,
    required this.needsEmail,
    required this.needsPhone,
    required this.onChanged,
  });

  final OnboardingData data;
  final Profile profile;
  final bool needsEmail;
  final bool needsPhone;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return StepPage(
      title: 'Complete your account',
      subtitle: 'You\'re verified. Add your name and a password so you can log in any time.',
      children: [
        TextField(
          controller: data.name,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
        const SizedBox(height: AppSpace.lg),
        if (needsEmail)
          TextField(
            controller: data.email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Email address'),
          )
        else
          LockedField(label: 'Email address', value: profile.email ?? ''),
        const SizedBox(height: AppSpace.lg),
        if (needsPhone)
          PhoneField(
            country: data.country,
            onCountryChanged: (c) {
              data.country = c;
              onChanged();
            },
            controller: data.phone,
          )
        else
          LockedField(label: 'Phone number', value: profile.phone ?? ''),
        const SizedBox(height: AppSpace.lg),
        PasswordField(
          controller: data.password,
          label: 'Create a password',
          newPassword: true,
        ),
        const SizedBox(height: AppSpace.md),
        PasswordStrength(controller: data.password),
      ],
    );
  }
}

/// Driver: the car.
class CarStep extends StatelessWidget {
  const CarStep({super.key, required this.data, required this.onChanged});

  final OnboardingData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return StepPage(
      title: 'What do you drive?',
      subtitle: 'So we can tailor help and tips to your car.',
      children: [
        const Text('Make', style: AppText.title),
        const SizedBox(height: AppSpace.md),
        SingleChoice(
          options: kCarMakes,
          value: data.carMake,
          onChanged: (v) {
            data.carMake = v;
            onChanged();
          },
        ),
        const SizedBox(height: AppSpace.xl),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: data.carModel,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Model', hintText: 'e.g. Corolla'),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              flex: 2,
              child: TextField(
                controller: data.carYear,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(labelText: 'Year', counterText: ''),
              ),
            ),
          ],
        ),
        const FieldLabel('Fuel'),
        SingleChoice(
          options: kFuelTypes,
          value: data.fuel,
          onChanged: (v) {
            data.fuel = v;
            onChanged();
          },
        ),
      ],
    );
  }
}

/// Driver: what they want help with and how often they drive.
class HabitsStep extends StatelessWidget {
  const HabitsStep({super.key, required this.data, required this.onChanged});

  final OnboardingData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return StepPage(
      title: 'What will you use AutoWave for?',
      subtitle: 'Pick as many as you like.',
      children: [
        MultiChoice(
          options: kDriverNeeds,
          selected: data.needs,
          onToggle: (o, on) {
            on ? data.needs.add(o) : data.needs.remove(o);
            onChanged();
          },
        ),
        const FieldLabel('How often do you drive?'),
        SingleChoice(
          options: kDrivingFrequency,
          value: data.drivingFrequency,
          onChanged: (v) {
            data.drivingFrequency = v;
            onChanged();
          },
        ),
      ],
    );
  }
}

/// Mechanic: the business.
class BusinessStep extends StatelessWidget {
  const BusinessStep({super.key, required this.data});

  final OnboardingData data;

  @override
  Widget build(BuildContext context) {
    return StepPage(
      title: 'Your business',
      subtitle: 'Drivers see this when they search for a mechanic.',
      children: [
        TextField(
          controller: data.business,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Business name', hintText: 'e.g. Tunde Auto Works'),
        ),
        const SizedBox(height: AppSpace.lg),
        TextField(
          controller: data.years,
          keyboardType: TextInputType.number,
          maxLength: 2,
          decoration: const InputDecoration(labelText: 'Years working as a mechanic', counterText: ''),
        ),
        const SizedBox(height: AppSpace.lg),
        TextField(
          controller: data.bio,
          maxLines: 3,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'About you (optional)',
            hintText: 'What you\'re best at, brands you know, your hours',
          ),
        ),
      ],
    );
  }
}

/// Mechanic: services and the lowest price.
class ServicesStep extends StatelessWidget {
  const ServicesStep({super.key, required this.data, required this.onChanged});

  final OnboardingData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return StepPage(
      title: 'What do you fix?',
      subtitle: 'Pick every service you offer.',
      children: [
        MultiChoice(
          options: kServiceTypes,
          selected: data.services,
          onToggle: (o, on) {
            on ? data.services.add(o) : data.services.remove(o);
            onChanged();
          },
        ),
        const SizedBox(height: AppSpace.xl),
        TextField(
          controller: data.price,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Starting price',
            prefixText: '₦ ',
            helperText: 'The lowest you charge for a call-out',
          ),
        ),
      ],
    );
  }
}

/// Mechanic: where they work and how far they'll travel.
class AreaStep extends StatelessWidget {
  const AreaStep({super.key, required this.data, required this.onChanged});

  final OnboardingData data;
  final VoidCallback onChanged;

  Future<void> _pick(BuildContext context) async {
    final p = await pickPlace(context, title: 'Workshop location', hint: 'Where are you based?');
    if (p != null) {
      data.place = p;
      onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StepPage(
      title: 'Where do you work?',
      subtitle: 'We send you requests from drivers near this spot.',
      children: [
        PickerField(
          icon: Icons.storefront_rounded,
          label: 'Workshop location',
          value: data.place?.address,
          placeholder: 'Search for your address',
          onTap: () => _pick(context),
        ),
        FieldLabel('I\'ll travel up to ${data.radiusKm.round()} km'),
        Slider(
          value: data.radiusKm,
          min: 2,
          max: 50,
          divisions: 48,
          label: '${data.radiusKm.round()} km',
          onChanged: (v) {
            data.radiusKm = v;
            onChanged();
          },
        ),
      ],
    );
  }
}

/// Mechanic: a few quick questions about how they work.
class BackgroundStep extends StatelessWidget {
  const BackgroundStep({super.key, required this.data, required this.onChanged});

  final OnboardingData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return StepPage(
      title: 'A few quick questions',
      subtitle: 'Helps us understand who we\'re working with. You can skip these.',
      children: [
        const Text('Who works with you?', style: AppText.title),
        const SizedBox(height: AppSpace.md),
        SingleChoice(
          options: kTeamSizes,
          value: data.teamSize,
          onChanged: (v) {
            data.teamSize = v;
            onChanged();
          },
        ),
        const FieldLabel('How did you learn the trade?'),
        SingleChoice(
          options: kTraining,
          value: data.training,
          onChanged: (v) {
            data.training = v;
            onChanged();
          },
        ),
        const FieldLabel('Do you have a diagnostic (OBD) scanner?'),
        Wrap(
          spacing: AppSpace.sm,
          children: [
            ChoiceChip(
              label: const Text('Yes'),
              selected: data.ownsScanner == true,
              onSelected: (on) {
                data.ownsScanner = on ? true : null;
                onChanged();
              },
            ),
            ChoiceChip(
              label: const Text('Not yet'),
              selected: data.ownsScanner == false,
              onSelected: (on) {
                data.ownsScanner = on ? false : null;
                onChanged();
              },
            ),
          ],
        ),
      ],
    );
  }
}
