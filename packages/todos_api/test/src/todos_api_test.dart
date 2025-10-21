// Not required for test files
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';
import 'package:todos_api/todos_api.dart';

class MockTodosApi extends Mock implements TodosApi {}

void main() {
  group('TodosApi', () {
    test('can be instantiated', () {
      expect(MockTodosApi(), isNotNull);
    });
  });
}
