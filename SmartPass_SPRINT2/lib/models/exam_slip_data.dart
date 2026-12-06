/// One registered course on the examination (course registration) slip.
class SlipCourse {
  const SlipCourse(this.code, this.title, this.section, this.credits);

  final String code;
  final String title;
  final String section;
  final int credits;
}

/// One academic session + semester, e.g. "2026/2027 - 1".
class SlipSession {
  const SlipSession(this.label, this.courses);

  final String label;
  final List<SlipCourse> courses;

  /// "2026/2027"
  String get session => label.split(' - ').first;

  /// "1"
  String get semester => label.contains(' - ') ? label.split(' - ').last : '';

  int get totalCredits => courses.fold(0, (sum, c) => sum + c.credits);
}

/// Sample data for the Sprint 2 demo – replace with Firestore later.
const List<SlipSession> sampleSlipSessions = [
  SlipSession('2026/2027 - 2', [
    SlipCourse('SECJ3553', 'Artificial Intelligence', '01', 3),
    SlipCourse('SECJ3623', 'Mobile Application Programming', '02', 3),
    SlipCourse('SECJ3104', 'Applications Development', '01', 4),
    SlipCourse('SECJ3203', 'Fundamentals of Image Processing', '03', 3),
    SlipCourse('UHLB3132', 'Professional Communication', '05', 2),
  ]),
  SlipSession('2026/2027 - 1', [
    SlipCourse('SECJ3553', 'Artificial Intelligence', '01', 3),
    SlipCourse('SECJ3623', 'Mobile Application Programming', '02', 3),
    SlipCourse('SECJ3104', 'Applications Development', '01', 4),
    SlipCourse('SECJ3203', 'Fundamentals of Image Processing', '03', 3),
    SlipCourse('UHLB3132', 'Professional Communication', '05', 2),
  ]),
  SlipSession('2025/2026 - 2', [
    SlipCourse('SECJ2203', 'Software Engineering', '02', 3),
    SlipCourse('SECR2043', 'Operating Systems', '01', 3),
    SlipCourse('SCSV2113', 'Computer Graphics', '01', 3),
    SlipCourse('SECJ2154', 'Object-Oriented Programming', '04', 4),
  ]),
  SlipSession('2025/2026 - 1', [
    SlipCourse('SECJ2013', 'Data Structure and Algorithm', '03', 3),
    SlipCourse('SECD2523', 'Database', '02', 3),
    SlipCourse('SECR1013', 'Digital Logic', '01', 3),
    SlipCourse('SECJ2253', 'Web Programming', '02', 3),
  ]),
];
