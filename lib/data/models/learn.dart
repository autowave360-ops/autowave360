import 'dart:ui' show Rect;

class LearnMessage {
  final String role; // user | assistant
  final String content;
  final DateTime createdAt;
  const LearnMessage({required this.role, required this.content, required this.createdAt});

  bool get fromUser => role == 'user';
}

/// One multiple-choice question in an AutoLearn quiz.
class QuizQuestion {
  final String question;
  final List<String> options;
  final int answerIndex;
  final String explanation;
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explanation,
  });

  /// Returns null when the row is unusable, so one bad question from the AI
  /// doesn't spoil the whole quiz.
  static QuizQuestion? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final question = (raw['question'] as String?)?.trim() ?? '';
    final options = [for (final o in (raw['options'] as List? ?? const [])) o.toString().trim()];
    final answer = (raw['answerIndex'] as num?)?.toInt() ?? -1;
    if (question.isEmpty || options.length < 2 || answer < 0 || answer >= options.length) return null;
    return QuizQuestion(
      question: question,
      options: options,
      answerIndex: answer,
      explanation: (raw['explanation'] as String?)?.trim() ?? '',
    );
  }
}

enum ScanSeverity { low, medium, high }

/// How safe the car looks to keep driving, from the scan.
enum DriveAdvice { yes, caution, no }

/// One suspected problem found in the photos.
class ScanFinding {
  final String part;
  final String issue;
  final ScanSeverity severity;

  /// 0-100: how sure the AI is.
  final int confidence;
  final String cause;
  final String check;

  /// Which photo (0-based) the problem is visible in, if any.
  final int? photo;

  /// Where in that photo, as fractions of its width and height (0..1).
  final Rect? region;

  const ScanFinding({
    required this.part,
    required this.issue,
    required this.severity,
    required this.confidence,
    required this.cause,
    required this.check,
    this.photo,
    this.region,
  });

  static ScanFinding? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final part = (raw['part'] as String?)?.trim() ?? '';
    final issue = (raw['issue'] as String?)?.trim() ?? '';
    if (part.isEmpty || issue.isEmpty) return null;

    Rect? region;
    final box = raw['box'];
    if (box is List && box.length == 4 && box.every((v) => v is num)) {
      // The model answers [ymin, xmin, ymax, xmax] on a 0-1000 scale.
      final v = [for (final n in box) ((n as num).toDouble() / 1000).clamp(0.0, 1.0)];
      if (v[2] > v[0] && v[3] > v[1]) region = Rect.fromLTRB(v[1], v[0], v[3], v[2]);
    }

    return ScanFinding(
      part: part,
      issue: issue,
      severity: switch ((raw['severity'] as String?)?.toLowerCase()) {
        'high' => ScanSeverity.high,
        'medium' => ScanSeverity.medium,
        _ => ScanSeverity.low,
      },
      confidence: ((raw['confidence'] as num?)?.toInt() ?? 50).clamp(0, 100),
      cause: (raw['cause'] as String?)?.trim() ?? '',
      check: (raw['check'] as String?)?.trim() ?? '',
      photo: (raw['photo'] as num?)?.toInt(),
      region: region,
    );
  }
}

/// What the AI scanner concluded from the photos.
class CarScanResult {
  /// False when the photos don't show a vehicle, or are too unclear to judge.
  final bool readable;
  final String summary;
  final String? vehicle;
  final DriveAdvice drive;
  final List<ScanFinding> findings;
  final String advice;

  /// One of the app's service types, used to suggest the right mechanic.
  final String? service;

  const CarScanResult({
    required this.readable,
    required this.summary,
    this.vehicle,
    required this.drive,
    required this.findings,
    required this.advice,
    this.service,
  });

  factory CarScanResult.fromJson(Map<String, dynamic> j) => CarScanResult(
        readable: j['readable'] != false,
        summary: (j['summary'] as String?)?.trim() ?? '',
        vehicle: (j['vehicle'] as String?)?.trim().isEmpty ?? true ? null : (j['vehicle'] as String).trim(),
        drive: switch ((j['drive'] as String?)?.toLowerCase()) {
          'no' => DriveAdvice.no,
          'yes' => DriveAdvice.yes,
          _ => DriveAdvice.caution,
        },
        findings: [
          for (final f in (j['findings'] as List? ?? const [])) ?ScanFinding.tryParse(f),
        ],
        advice: (j['advice'] as String?)?.trim() ?? '',
        service: (j['service'] as String?)?.trim(),
      );
}
