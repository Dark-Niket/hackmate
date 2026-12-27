import '../../domain/models/hackathon.dart';
import '../../domain/models/milestone.dart';
import 'mock_data.dart';

/// Contract for reading and mutating hackathons and milestones.
abstract class HackathonRepository {
  List<Hackathon> getHackathons();

  List<Milestone> getMilestones();
}

/// Mock implementation backed by [MockData].
class MockHackathonRepository implements HackathonRepository {
  const MockHackathonRepository();

  @override
  List<Hackathon> getHackathons() => List.unmodifiable(MockData.hackathons);

  @override
  List<Milestone> getMilestones() => List.unmodifiable(MockData.milestones);
}
