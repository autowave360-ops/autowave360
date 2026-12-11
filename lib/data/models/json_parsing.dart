// Small readers for Supabase rows, so model factories stay one line per field.

double jsonDouble(Object? v) => (v as num).toDouble();
int jsonInt(Object? v) => (v as num?)?.toInt() ?? 0;
int? jsonIntOrNull(Object? v) => (v as num?)?.toInt();
DateTime jsonDate(Object? v) => DateTime.parse(v as String).toLocal();
DateTime? jsonDateOrNull(Object? v) => v == null ? null : DateTime.tryParse(v as String)?.toLocal();
