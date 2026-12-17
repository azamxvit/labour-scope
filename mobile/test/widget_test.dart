import 'package:flutter_test/flutter_test.dart';
import 'package:skillscope/models/models.dart';
import 'package:skillscope/data/demo_data.dart';

void main() {
  test('demo skill card parses against the draft contract', () {
    final card = SkillCard.fromJson(DemoData.skillCardJson);
    expect(card.employerCount, 6);
    expect(card.sources, isNotEmpty);
    expect(card.sources[2].kind, SourceKind.mentorReview);
  });

  test('user initials', () {
    final u = User.fromJson({
      'id': 1, 'email': 'a@b.kz', 'username': 'admin',
      'full_name': 'Айгерим Сапарова', 'created_at': '2026-12-01T10:00:00',
    });
    expect(u.initials, 'АС');
  });
}
