import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/models.dart';

/// What the driver sends with a request.
typedef MechanicRequestDraft = ({String service, String note});

/// Opens the request sheet. Resolves to the draft, or null if dismissed.
Future<MechanicRequestDraft?> showRequestMechanicSheet(
  BuildContext context, {
  required MechanicSummary mechanic,
  required String initialService,
  int? budgetKobo,
}) {
  return showAppSheet<MechanicRequestDraft>(
    context,
    _RequestMechanicSheet(mechanic: mechanic, initialService: initialService, budgetKobo: budgetKobo),
  );
}

class _RequestMechanicSheet extends StatefulWidget {
  const _RequestMechanicSheet({required this.mechanic, required this.initialService, this.budgetKobo});

  final MechanicSummary mechanic;
  final String initialService;
  final int? budgetKobo;

  @override
  State<_RequestMechanicSheet> createState() => _RequestMechanicSheetState();
}

class _RequestMechanicSheetState extends State<_RequestMechanicSheet> {
  late String _service = widget.mechanic.services.contains(widget.initialService)
      ? widget.initialService
      : widget.mechanic.services.first;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final budget = widget.budgetKobo;
    return SheetBody(
      title: 'Request ${widget.mechanic.businessName}',
      subtitle: 'They have 3 minutes to accept and send you a price. You don\'t pay anything yet.',
      children: [
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final s in widget.mechanic.services)
              ChoiceChip(label: Text(s), selected: _service == s, onSelected: (_) => setState(() => _service = s)),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        TextField(
          controller: _note,
          maxLines: 3,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'What\'s wrong? (optional)',
            hintText: 'e.g. Car won\'t start, clicking sound. Parked by the blue gate.',
            fillColor: AppColors.canvas,
          ),
        ),
        if (budget != null) ...[
          Text('Your budget of ${formatNaira(budget)} will be shared with the mechanic.', style: AppText.small),
          const SizedBox(height: AppSpace.lg),
        ] else
          const SizedBox(height: AppSpace.sm),
        ElevatedButton(
          style: ButtonKind.accent.style,
          onPressed: () => Navigator.pop(context, (service: _service, note: _note.text.trim())),
          child: const Text('Send request'),
        ),
      ],
    );
  }
}
