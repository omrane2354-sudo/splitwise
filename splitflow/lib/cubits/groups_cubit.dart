import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/models.dart';
import '../services/api_client.dart';

class GroupsState extends Equatable {
  final bool loading;
  final List<GroupSummary> groups;
  final String? error;

  const GroupsState({
    this.loading = false,
    this.groups = const [],
    this.error,
  });

  GroupsState copyWith({
    bool? loading,
    List<GroupSummary>? groups,
    String? error,
  }) =>
      GroupsState(
        loading: loading ?? this.loading,
        groups: groups ?? this.groups,
        error: error,
      );

  @override
  List<Object?> get props => [loading, groups, error];
}

class GroupsCubit extends Cubit<GroupsState> {
  GroupsCubit(this._api) : super(const GroupsState());

  final ApiClient _api;

  Future<void> loadGroups() async {
    emit(state.copyWith(loading: true, error: null));
    try {
      final list = await _api.get('/api/groups') as List<dynamic>;
      final groups = list
          .map((e) => GroupSummary.fromJson(e as Map<String, dynamic>))
          .toList();
      emit(GroupsState(loading: false, groups: groups));
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<int?> createGroup(String name, String description) async {
    emit(state.copyWith(loading: true, error: null));
    try {
      final created = await _api.post('/api/groups', {
        'name': name.trim(),
        'description': description.trim(),
      }) as Map<String, dynamic>;
      await loadGroups();
      return created['id'] as int;
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
      return null;
    }
  }
}
