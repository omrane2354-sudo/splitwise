import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/models.dart';
import '../services/api_client.dart';

class ExpenseFormState extends Equatable {
  final bool submitting;
  final int? paidByMemberId;
  final String splitType; // 'equal' | 'custom'
  final Set<int> participantIds;
  final Map<int, double> customAmounts;
  final String? error;

  const ExpenseFormState({
    this.submitting = false,
    this.paidByMemberId,
    this.splitType = 'equal',
    this.participantIds = const {},
    this.customAmounts = const {},
    this.error,
  });

  ExpenseFormState copyWith({
    bool? submitting,
    int? paidByMemberId,
    String? splitType,
    Set<int>? participantIds,
    Map<int, double>? customAmounts,
    String? error,
  }) =>
      ExpenseFormState(
        submitting: submitting ?? this.submitting,
        paidByMemberId: paidByMemberId ?? this.paidByMemberId,
        splitType: splitType ?? this.splitType,
        participantIds: participantIds ?? this.participantIds,
        customAmounts: customAmounts ?? this.customAmounts,
        error: error,
      );

  @override
  List<Object?> get props => [
        submitting,
        paidByMemberId,
        splitType,
        participantIds,
        customAmounts,
        error,
      ];
}

class ExpenseFormCubit extends Cubit<ExpenseFormState> {
  ExpenseFormCubit(this._api, this.groupId, List<MemberModel> members)
      : super(ExpenseFormState(
          paidByMemberId: members.isNotEmpty ? members.first.id : null,
          participantIds: members.map((m) => m.id).toSet(),
          customAmounts: {for (final m in members) m.id: 0.0},
        ));

  final ApiClient _api;
  final int groupId;

  void setPayer(int memberId) => emit(state.copyWith(paidByMemberId: memberId, error: null));

  void setSplitType(String type) => emit(state.copyWith(splitType: type, error: null));

  void toggleParticipant(int memberId) {
    final next = Set<int>.from(state.participantIds);
    if (next.contains(memberId)) {
      next.remove(memberId);
    } else {
      next.add(memberId);
    }
    emit(state.copyWith(participantIds: next, error: null));
  }

  void setCustomAmount(int memberId, double amount) {
    final next = Map<int, double>.from(state.customAmounts);
    next[memberId] = amount;
    emit(state.copyWith(customAmounts: next, error: null));
  }

  Future<bool> submit({required String title, required double amount}) async {
    if (state.paidByMemberId == null) {
      emit(state.copyWith(error: 'Select who paid'));
      return false;
    }
    if (amount <= 0) {
      emit(state.copyWith(error: 'Enter an amount greater than 0'));
      return false;
    }
    if (state.splitType == 'equal' && state.participantIds.isEmpty) {
      emit(state.copyWith(error: 'Select at least one participant'));
      return false;
    }
    if (state.splitType == 'custom') {
      final sum = state.customAmounts.values.fold(0.0, (a, b) => a + b);
      if ((sum - amount).abs() > 0.01) {
        emit(state.copyWith(
          error: 'Custom splits (${sum.toStringAsFixed(2)}) must equal ${amount.toStringAsFixed(2)}',
        ));
        return false;
      }
    }

    emit(state.copyWith(submitting: true, error: null));
    try {
      await _api.post('/api/groups/$groupId/expenses', {
        'title': title.trim(),
        'amount': amount,
        'paid_by_member_id': state.paidByMemberId,
        'split_type': state.splitType,
        if (state.splitType == 'equal')
          'participant_member_ids': state.participantIds.toList()
        else
          'custom_splits': state.customAmounts.entries
              .map((e) => {'member_id': e.key, 'amount': e.value})
              .toList(),
      });
      emit(state.copyWith(submitting: false));
      return true;
    } catch (e) {
      emit(state.copyWith(submitting: false, error: e.toString()));
      return false;
    }
  }
}
