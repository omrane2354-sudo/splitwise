import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/models.dart';
import '../services/api_client.dart';

class GroupDetailState extends Equatable {
  final bool loading;
  final GroupDetail? detail;
  final String? error;

  const GroupDetailState({
    this.loading = false,
    this.detail,
    this.error,
  });

  GroupDetailState copyWith({
    bool? loading,
    GroupDetail? detail,
    String? error,
  }) =>
      GroupDetailState(
        loading: loading ?? this.loading,
        detail: detail ?? this.detail,
        error: error,
      );

  @override
  List<Object?> get props => [loading, detail, error];
}

class GroupDetailCubit extends Cubit<GroupDetailState> {
  GroupDetailCubit(this._api, this.groupId) : super(const GroupDetailState());

  final ApiClient _api;
  final int groupId;

  Future<void> loadDetail() async {
    emit(state.copyWith(loading: true, error: null));
    try {
      final json = await _api.get('/api/groups/$groupId') as Map<String, dynamic>;
      emit(GroupDetailState(loading: false, detail: GroupDetail.fromJson(json)));
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<bool> addMember(String name, String email) async {
    try {
      await _api.post('/api/groups/$groupId/members', {
        'name': name.trim(),
        'email': email.trim(),
      });
      await loadDetail();
      return true;
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
      return false;
    }
  }

  Future<bool> recordSettlement({
    required int fromMemberId,
    required int toMemberId,
    required double amount,
    String note = '',
  }) async {
    try {
      await _api.post('/api/groups/$groupId/settlements', {
        'from_member_id': fromMemberId,
        'to_member_id': toMemberId,
        'amount': amount,
        'note': note.trim(),
      });
      await loadDetail();
      return true;
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
      return false;
    }
  }
}
