/// Data models. Auth matches backend/app/schemas/schemas.py.
/// MentorReview and SkillCard follow the draft contract in mobile/README.md
/// and must be confirmed with the backend before the endpoints ship.
library;

class User {
  const User({
    required this.id,
    required this.email,
    required this.username,
    required this.createdAt,
    this.fullName,
  });

  final int id;
  final String email;
  final String username;
  final String? fullName;
  final DateTime createdAt;

  String get displayName => (fullName?.trim().isNotEmpty ?? false) ? fullName!.trim() : username;

  String get initials {
    final parts = displayName.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '—';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length.clamp(0, 2)).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as int,
        email: j['email'] as String,
        username: j['username'] as String,
        fullName: j['full_name'] as String?,
        createdAt: DateTime.parse(j['created_at'] as String),
      );
}

class Specialty {
  const Specialty({required this.code, required this.title});
  final String code;
  final String title;

  factory Specialty.fromJson(Map<String, dynamic> j) =>
      Specialty(code: j['code'] as String, title: j['title'] as String);
}

class MentorReviewDraft {
  const MentorReviewDraft({
    required this.specialtyCode,
    required this.organization,
    required this.skillText,
    required this.comment,
    this.photoPath,
  });

  final String specialtyCode;

  /// Where the mentor works. Required: the skill card counts distinct
  /// employers, so a review without one cannot enter that count.
  final String organization;
  final String skillText;
  final String comment;
  final String? photoPath;
}

class MentorReview {
  const MentorReview({
    required this.id,
    required this.specialtyCode,
    required this.organization,
    required this.skillText,
    required this.comment,
    required this.createdAt,
    this.photoUrl,
  });

  final int id;
  final String specialtyCode;
  final String organization;
  final String skillText;
  final String comment;
  final String? photoUrl;
  final DateTime createdAt;

  factory MentorReview.fromJson(Map<String, dynamic> j) => MentorReview(
        id: j['id'] as int,
        specialtyCode: j['specialty_code'] as String,
        organization: j['organization'] as String,
        skillText: j['skill_text'] as String,
        comment: j['comment'] as String,
        photoUrl: j['photo_url'] as String?,
        createdAt: DateTime.parse(j['created_at'] as String),
      );
}

enum SourceKind {
  vacancy('Вакансия'),
  mentorReview('Отзыв наставника');

  const SourceKind(this.label);
  final String label;

  static SourceKind parse(String v) => v == 'mentor_review' ? mentorReview : vacancy;
}

class SkillSource {
  const SkillSource({required this.employer, required this.kind, required this.quote, required this.date});
  final String employer;
  final SourceKind kind;
  final String quote;
  final DateTime date;

  factory SkillSource.fromJson(Map<String, dynamic> j) => SkillSource(
        employer: j['employer'] as String,
        kind: SourceKind.parse(j['type'] as String),
        quote: j['quote'] as String,
        date: DateTime.parse(j['date'] as String),
      );
}

class ModuleChange {
  const ModuleChange({
    required this.moduleCode,
    required this.moduleTitle,
    required this.currentOutcome,
    required this.proposedOutcome,
    required this.hours,
  });
  final String moduleCode;
  final String moduleTitle;
  final String currentOutcome;
  final String proposedOutcome;
  final int hours;

  factory ModuleChange.fromJson(Map<String, dynamic> j) => ModuleChange(
        moduleCode: j['module_code'] as String,
        moduleTitle: j['module_title'] as String,
        currentOutcome: j['current_outcome'] as String,
        proposedOutcome: j['proposed_outcome'] as String,
        hours: j['hours'] as int? ?? 0,
      );
}

class CheckTask {
  const CheckTask({required this.title, required this.description, required this.criteria});
  final String title;
  final String description;
  final List<String> criteria;

  factory CheckTask.fromJson(Map<String, dynamic> j) => CheckTask(
        title: j['title'] as String,
        description: j['description'] as String,
        criteria: (j['criteria'] as List).cast<String>(),
      );
}

class SkillCard {
  const SkillCard({
    required this.id,
    required this.name,
    required this.aliases,
    required this.specialty,
    required this.region,
    required this.employerCount,
    required this.vacancyCount,
    required this.totalVacancies,
    required this.sources,
    required this.moduleChange,
    required this.checkTask,
  });

  final int id;
  final String name;
  final List<String> aliases;
  final Specialty specialty;
  final String region;
  final int employerCount;
  final int vacancyCount;
  final int totalVacancies;
  final List<SkillSource> sources;
  final ModuleChange moduleChange;
  final CheckTask checkTask;

  factory SkillCard.fromJson(Map<String, dynamic> j) => SkillCard(
        id: j['id'] as int,
        name: j['name'] as String,
        aliases: (j['aliases'] as List? ?? const []).cast<String>(),
        specialty: Specialty.fromJson(j['specialty'] as Map<String, dynamic>),
        region: j['region'] as String,
        employerCount: j['employer_count'] as int,
        vacancyCount: j['vacancy_count'] as int,
        totalVacancies: j['total_vacancies'] as int,
        sources: (j['sources'] as List).map((e) => SkillSource.fromJson(e as Map<String, dynamic>)).toList(),
        moduleChange: ModuleChange.fromJson(j['module_change'] as Map<String, dynamic>),
        checkTask: CheckTask.fromJson(j['check_task'] as Map<String, dynamic>),
      );
}
