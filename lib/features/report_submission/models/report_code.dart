import 'outbreak_report.dart';

String _stamp(DateTime time) {
  final d = time.toLocal();
  String pad(int n) => n.toString().padLeft(2, '0');
  return '${d.year}${pad(d.month)}${pad(d.day)}${pad(d.hour)}${pad(d.minute)}';
}

String diseaseCode(String disease, bool anonymous, bool image, DateTime time) =>
    '${disease.isEmpty ? 'X' : disease[0].toUpperCase()}${anonymous ? 'A' : 'N'}${image ? 'I' : 'T'}_${_stamp(time)}';

extension ReportCode on OutbreakReport {
  String get code => diseaseCode(
    disease,
    isAnonymous,
    photoBytes != null || photoPath != null,
    createdAt,
  );
}

String roleCode(String from, String to, DateTime time) {
  String letter(String role) => switch (role) {
    'public' => 'P',
    'healthOfficer' => 'O',
    'admin' => 'A',
    _ => '?',
  };
  return '${letter(from)}2${letter(to)}_${_stamp(time)}';
}
