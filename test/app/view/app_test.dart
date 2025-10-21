
import 'package:flutter_test/flutter_test.dart';
import 'package:javerage_todos/core/core.dart';
import 'package:javerage_todos/features/home/home.dart';
import 'package:local_storage_todos_api/local_storage_todos_api.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:todos_api/todos_api.dart';
import 'package:todos_repository/todos_repository.dart';

class MockSharedPreferences extends Mock implements SharedPreferences {}

class MockTodosApi extends Mock implements TodosApi {}

void main() {
  group('App', () {
    late SharedPreferences sharedPreferences;
    late TodosApi todosApi;

    setUp(() {
      sharedPreferences = MockSharedPreferences();
      todosApi = MockTodosApi();
      when(() => sharedPreferences.getString(any())).thenReturn('');
      when(
        () => sharedPreferences.setString(any(), any()),
      ).thenAnswer((_) async => true);
      when(() => todosApi.getTodos()).thenAnswer((_) => Stream.value([]));
    });

    testWidgets('renders HomePage', (tester) async {
      await tester.pumpWidget(
        App(
          createTodosRepository: () => TodosRepository(
            todosApi: LocalStorageTodosApi(plugin: sharedPreferences),
          ),
        ),
      );
      expect(find.byType(HomePage), findsOneWidget);
    });
  });
}
