part of 'todos_overview_bloc.dart';

enum TodosOverviewStatus { initial, loading, success, failure }

const _undefined = Object();

final class TodosOverviewState extends Equatable {
  const TodosOverviewState({
    this.status = TodosOverviewStatus.initial,
    this.todos = const [],
    this.filter = TodosViewFilter.all,
    this.lastDeletedTodo,
  });

  final TodosOverviewStatus status;
  final List<Todo> todos;
  final TodosViewFilter filter;
  final Todo? lastDeletedTodo;

  Iterable<Todo> get filteredTodos => filter.applyAll(todos);

  @override
  List<Object?> get props => [status, todos, filter, lastDeletedTodo];

  TodosOverviewState copyWith({
    TodosOverviewStatus? status,
    List<Todo>? todos,
    TodosViewFilter? filter,
    Object? lastDeletedTodo = _undefined,
  }) {
    return TodosOverviewState(
      status: status ?? this.status,
      todos: todos ?? this.todos,
      filter: filter ?? this.filter,
      lastDeletedTodo: lastDeletedTodo == _undefined
          ? this.lastDeletedTodo
          : lastDeletedTodo as Todo?,
    );
  }
}
