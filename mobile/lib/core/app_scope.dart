import 'package:flutter/widgets.dart';

import '../data/auth_repository.dart';
import '../data/mentor_review_repository.dart';
import '../data/skill_repository.dart';
import 'api_client.dart';
import 'auth_controller.dart';
import 'config.dart';
import 'token_storage.dart';

/// Wires services once and exposes them to the tree.
class AppServices {
  AppServices._(this.tokens, this.auth, this.reviews, this.skills);

  factory AppServices.create() {
    final tokens = TokenStorage();
    final auth = AuthController(tokens);
    final api = ApiClient(tokens, onUnauthorized: auth.handleUnauthorized);
    auth.attach(AuthRepository(api));
    return AppServices._(
      tokens,
      auth,
      AppConfig.useMocks ? MockMentorReviewRepository() : ApiMentorReviewRepository(api),
      AppConfig.useMocks ? MockSkillRepository() : ApiSkillRepository(api),
    );
  }

  final TokenStorage tokens;
  final AuthController auth;
  final MentorReviewRepository reviews;
  final SkillRepository skills;
}

class AppScope extends InheritedNotifier<AuthController> {
  AppScope({super.key, required this.services, required super.child}) : super(notifier: services.auth);

  final AppServices services;

  static AppServices of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.services;

  static AppServices read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).services;
}
