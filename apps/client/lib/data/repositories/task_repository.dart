import '../../domain/models/task.dart';
import 'mock_data.dart';

/// Contract for reading and managing hackathon tasks.
abstract class TaskRepository {
  List<HackTask> getTasks();
}

/// Mock implementation backed by [MockData].
class MockTaskRepository implements TaskRepository {
  const MockTaskRepository();

  @override
  List<HackTask> getTasks() => List.unmodifiable(MockData.tasks);
}
