import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/domain/auth_state.dart';
import '../../settings/domain/settings_controller.dart';
import '../data/insight_repository.dart';
import 'insight_entity.dart';

final insightRepositoryProvider = Provider<InsightRepository>((ref) {
  final analytics = ref.watch(analyticsServiceProvider);
  return InsightRepository(
    onNonFatalError: (err, stack) {
      analytics.recordNonFatal(err, stack, reason: 'ai_insight_fallback');
      analytics.logInsightFallback(reason: err.runtimeType.toString());
    },
  );
});

final insightsStreamProvider = StreamProvider<List<DailyInsight>>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  final user =
      ref.watch(authStateChangesProvider).valueOrNull ?? authRepo.currentUser;
  if (user == null) {
    return Stream.value(const []);
  }
  return ref.watch(insightRepositoryProvider).watchInsights(user.uid);
});
