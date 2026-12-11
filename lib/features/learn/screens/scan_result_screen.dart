import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';
import '../widgets/scan_widgets.dart';

/// What the learner chose to do after reading a scan result.
class ScanOutcome {
  const ScanOutcome({this.followUp, this.again = false});

  /// A question to send to AutoLearn about the result.
  final String? followUp;

  /// Start a fresh scan.
  final bool again;
}

/// The scan result: the photos with the problem spots outlined and numbered,
/// whether it is safe to drive, and each finding explained.
class ScanResultScreen extends StatefulWidget {
  const ScanResultScreen({super.key, required this.photos, required this.result});

  final List<Uint8List> photos;
  final CarScanResult result;

  @override
  State<ScanResultScreen> createState() => _ScanResultScreenState();
}

class _ScanResultScreenState extends State<ScanResultScreen> {
  final _pages = PageController();
  int _page = 0;
  int? _selected;

  CarScanResult get _r => widget.result;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Outlines for one photo. Findings keep their number across photos.
  List<ScanMark> _marksFor(int photo) => [
        for (var i = 0; i < _r.findings.length; i++)
          if (_r.findings[i].region != null && (_r.findings[i].photo ?? 0) == photo)
            ScanMark(number: i + 1, region: _r.findings[i].region!, selected: _selected == i),
      ];

  void _select(int i) {
    setState(() => _selected = _selected == i ? null : i);
    final photo = _r.findings[i].photo ?? 0;
    if (_selected == i && photo != _page && photo < widget.photos.length) {
      _pages.animateToPage(photo, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  String get _followUp {
    final found = _r.findings.isEmpty
        ? _r.summary
        : _r.findings.map((f) => '${f.part}: ${f.issue}').join('; ');
    return 'My car scan found: $found. Explain what this means and what I should do about it.';
  }

  @override
  Widget build(BuildContext context) {
    final findings = _r.findings;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.sm, AppSpace.sm, AppSpace.page, 0),
              child: Row(
                children: [
                  IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
                  const SizedBox(width: AppSpace.xs),
                  const Text('Scan result', style: AppText.h2),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpace.page, AppSpace.md, AppSpace.page, AppSpace.lg),
                children: [
                  _photos(),
                  const SizedBox(height: AppSpace.lg),
                  if (_r.readable) ...[
                    _DriveBanner(advice: _r.drive),
                    const SizedBox(height: AppSpace.lg),
                  ],
                  if (_r.vehicle != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.sm),
                      child: Text('Looks like: ${_r.vehicle}', style: AppText.small),
                    ),
                  Text(
                    _r.summary.isEmpty ? (_r.readable ? 'No visible problems found.' : 'We couldn\'t read these photos.') : _r.summary,
                    style: AppText.h3.copyWith(fontSize: 19, height: 1.35),
                  ),
                  if (!_r.readable) ...[
                    const SizedBox(height: AppSpace.md),
                    Text(
                      'Make sure the car fills the frame, there is enough light, and the photo is sharp. Then scan again.',
                      style: AppText.body.copyWith(color: AppColors.muted),
                    ),
                  ],
                  if (findings.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.xl),
                    Text('What we found', style: AppText.title.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: AppSpace.md),
                    for (var i = 0; i < findings.length; i++) ...[
                      _FindingCard(number: i + 1, finding: findings[i], selected: _selected == i, onTap: () => _select(i)),
                      const SizedBox(height: AppSpace.md),
                    ],
                  ],
                  if (_r.advice.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.sm),
                    _AdviceCard(advice: _r.advice, service: _r.service),
                  ],
                  const SizedBox(height: AppSpace.lg),
                  Text(
                    'This is an AI estimate from photos. It can miss things or be wrong. A mechanic must check the car before any repair.',
                    style: AppText.small,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.page, AppSpace.sm, AppSpace.page, AppSpace.lg),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, const ScanOutcome(again: true)),
                      child: const Text('Scan again'),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, ScanOutcome(followUp: _followUp)),
                      child: const Text('Ask AutoLearn about this'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photos() {
    final photos = widget.photos;
    return Column(
      children: [
        SizedBox(
          height: 380,
          child: PageView.builder(
            controller: _pages,
            itemCount: photos.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: ScanPhotoView(bytes: photos[i], marks: _marksFor(i), maxHeight: 380),
            ),
          ),
        ),
        if (photos.length > 1) ...[
          const SizedBox(height: AppSpace.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < photos.length; i++)
                Container(
                  width: i == _page ? 18 : 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i == _page ? AppColors.ink : AppColors.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _DriveBanner extends StatelessWidget {
  const _DriveBanner({required this.advice});

  final DriveAdvice advice;

  @override
  Widget build(BuildContext context) {
    final (icon, title, body, bg, fg) = switch (advice) {
      DriveAdvice.yes => (Icons.check_circle_rounded, 'Safe to drive', 'Nothing urgent showed up.', AppColors.canvas, AppColors.ink),
      DriveAdvice.caution => (Icons.warning_amber_rounded, 'Drive with care', 'Get it checked soon.', AppColors.canvas, AppColors.ink),
      DriveAdvice.no => (Icons.block_rounded, 'Don\'t drive it', 'Stop and get a mechanic.', AppColors.alertSoft, AppColors.alert),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.surface)),
      child: Row(
        children: [
          Icon(icon, color: fg, size: 28),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.h3.copyWith(color: fg)),
                const SizedBox(height: 2),
                Text(body, style: AppText.small.copyWith(color: fg)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FindingCard extends StatelessWidget {
  const _FindingCard({required this.number, required this.finding, required this.selected, required this.onTap});

  final int number;
  final ScanFinding finding;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final f = finding;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.surface),
        side: BorderSide(color: selected ? AppColors.ink : AppColors.line, width: selected ? 2 : 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
                    child: Text('$number', style: AppText.small.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(child: Text(f.part, style: AppText.h3)),
                  _SeverityPill(severity: f.severity),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              Text(f.issue, style: AppText.body.copyWith(color: AppColors.ink, fontSize: 15.5)),
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: f.confidence / 100,
                        minHeight: 5,
                        color: AppColors.ink,
                        backgroundColor: AppColors.line,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Text('${f.confidence}% sure', style: AppText.small.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
              if (f.cause.isNotEmpty) ...[
                const SizedBox(height: AppSpace.lg),
                _Detail(label: 'Likely cause', text: f.cause),
              ],
              if (f.check.isNotEmpty) ...[
                const SizedBox(height: AppSpace.md),
                _Detail(label: 'What to do', text: f.check),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.small.copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.3)),
        const SizedBox(height: 3),
        Text(text, style: AppText.body.copyWith(color: AppColors.body)),
      ],
    );
  }
}

class _SeverityPill extends StatelessWidget {
  const _SeverityPill({required this.severity});

  final ScanSeverity severity;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg, border) = switch (severity) {
      ScanSeverity.high => ('High', AppColors.ink, Colors.white, AppColors.ink),
      ScanSeverity.medium => ('Medium', AppColors.surface, AppColors.ink, AppColors.ink),
      ScanSeverity.low => ('Low', AppColors.canvas, AppColors.muted, AppColors.canvas),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.pill), border: Border.all(color: border, width: 1.5)),
      child: Text(label, style: AppText.small.copyWith(color: fg, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }
}

class _AdviceCard extends StatelessWidget {
  const _AdviceCard({required this.advice, this.service});

  final String advice;
  final String? service;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(AppRadius.surface)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What to do now', style: AppText.small.copyWith(color: AppColors.onInkMuted, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
          const SizedBox(height: 6),
          Text(advice, style: AppText.body.copyWith(color: Colors.white, fontSize: 15.5)),
          if (service != null && service!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.md),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(color: AppColors.inkRaised, borderRadius: BorderRadius.circular(AppRadius.pill)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.handyman_rounded, size: 15, color: Colors.white),
                  const SizedBox(width: 6),
                  Text('Needs: $service', style: AppText.small.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
