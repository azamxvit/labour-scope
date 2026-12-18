import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/models.dart';
import 'demo_data.dart';

abstract interface class MentorReviewRepository {
  Future<List<Specialty>> specialties();
  Future<List<String>> skillSuggestions(String specialtyCode);
  Future<MentorReview> submit(MentorReviewDraft draft);
}

/// POST /api/mentor-reviews as multipart/form-data (see mobile/README.md).
class ApiMentorReviewRepository implements MentorReviewRepository {
  ApiMentorReviewRepository(this._api);
  final ApiClient _api;

  @override
  Future<List<Specialty>> specialties() => _api.call(
        (d) => d.get('/specialties'),
        (data) => (data as List).map((e) => Specialty.fromJson(e as Map<String, dynamic>)).toList(),
      );

  @override
  Future<List<String>> skillSuggestions(String specialtyCode) => _api.call(
        (d) => d.get('/skills', queryParameters: {'specialty_code': specialtyCode}),
        (data) => (data as List).map((e) => (e as Map)['name'] as String).toList(),
      );

  @override
  Future<MentorReview> submit(MentorReviewDraft draft) async {
    final form = FormData.fromMap({
      'specialty_code': draft.specialtyCode,
      'organization': draft.organization,
      'skill_text': draft.skillText,
      'comment': draft.comment,
      if (draft.photoPath != null) 'photo': await MultipartFile.fromFile(draft.photoPath!),
    });
    return _api.call(
      (d) => d.post('/mentor-reviews', data: form, options: Options(contentType: 'multipart/form-data')),
      (data) => MentorReview.fromJson(data as Map<String, dynamic>),
    );
  }
}

class MockMentorReviewRepository implements MentorReviewRepository {
  int _nextId = 1;

  @override
  Future<List<Specialty>> specialties() async => const [DemoData.specialty];

  @override
  Future<List<String>> skillSuggestions(String specialtyCode) async => DemoData.skillSuggestions;

  @override
  Future<MentorReview> submit(MentorReviewDraft draft) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return MentorReview(
      id: _nextId++,
      specialtyCode: draft.specialtyCode,
      organization: draft.organization,
      skillText: draft.skillText,
      comment: draft.comment,
      photoUrl: draft.photoPath,
      createdAt: DateTime.now(),
    );
  }
}
