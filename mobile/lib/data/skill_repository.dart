import '../core/api_client.dart';
import '../models/models.dart';
import 'demo_data.dart';

abstract interface class SkillRepository {
  Future<SkillCard> priority();
  Future<SkillCard> byId(int id);
}

/// GET /api/skills/priority and GET /api/skills/{id} (see mobile/README.md).
class ApiSkillRepository implements SkillRepository {
  ApiSkillRepository(this._api);
  final ApiClient _api;

  @override
  Future<SkillCard> priority() =>
      _api.call((d) => d.get('/skills/priority'), (data) => SkillCard.fromJson(data as Map<String, dynamic>));

  @override
  Future<SkillCard> byId(int id) =>
      _api.call((d) => d.get('/skills/$id'), (data) => SkillCard.fromJson(data as Map<String, dynamic>));
}

class MockSkillRepository implements SkillRepository {
  @override
  Future<SkillCard> priority() => byId(DemoData.priorityId);

  @override
  Future<SkillCard> byId(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return SkillCard.fromJson(DemoData.skillCardJson);
  }
}
