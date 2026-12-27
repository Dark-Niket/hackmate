import '../../domain/models/git_activity.dart';
import 'mock_data.dart';

/// Contract for reading connected Git repository summaries and events.
abstract class GitRepository {
  GitRepositorySummary getRepositorySummary();

  List<GitEvent> getRecentEvents();
}

/// Mock implementation backed by [MockData].
class MockGitRepository implements GitRepository {
  const MockGitRepository();

  @override
  GitRepositorySummary getRepositorySummary() => MockData.gitSummary;

  @override
  List<GitEvent> getRecentEvents() => List.unmodifiable(MockData.gitEvents);
}
