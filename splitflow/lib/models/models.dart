class UserModel {
  final int id;
  final String name;
  final String email;

  const UserModel({required this.id, required this.name, required this.email});

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
      );
}

class GroupSummary {
  final int id;
  final String name;
  final String description;
  final int memberCount;
  final int expenseCount;
  final double totalSpent;

  const GroupSummary({
    required this.id,
    required this.name,
    required this.description,
    required this.memberCount,
    required this.expenseCount,
    required this.totalSpent,
  });

  factory GroupSummary.fromJson(Map<String, dynamic> json) => GroupSummary(
        id: json['id'] as int,
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        memberCount: json['member_count'] as int,
        expenseCount: json['expense_count'] as int,
        totalSpent: (json['total_spent'] as num).toDouble(),
      );
}

class MemberModel {
  final int id;
  final int groupId;
  final String name;
  final String? email;

  const MemberModel({
    required this.id,
    required this.groupId,
    required this.name,
    this.email,
  });

  factory MemberModel.fromJson(Map<String, dynamic> json) => MemberModel(
        id: json['id'] as int,
        groupId: json['group_id'] as int,
        name: json['name'] as String,
        email: json['email'] as String?,
      );
}

class ExpenseSplitModel {
  final int memberId;
  final String memberName;
  final double amount;

  const ExpenseSplitModel({
    required this.memberId,
    required this.memberName,
    required this.amount,
  });

  factory ExpenseSplitModel.fromJson(Map<String, dynamic> json) => ExpenseSplitModel(
        memberId: json['member_id'] as int,
        memberName: json['member_name'] as String,
        amount: (json['amount'] as num).toDouble(),
      );
}

class ExpenseModel {
  final int id;
  final String title;
  final double amount;
  final int paidByMemberId;
  final String paidByName;
  final String splitType;
  final DateTime createdAt;
  final List<ExpenseSplitModel> splits;

  const ExpenseModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.paidByMemberId,
    required this.paidByName,
    required this.splitType,
    required this.createdAt,
    required this.splits,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) => ExpenseModel(
        id: json['id'] as int,
        title: json['title'] as String,
        amount: (json['amount'] as num).toDouble(),
        paidByMemberId: json['paid_by_member_id'] as int,
        paidByName: json['paid_by_name'] as String,
        splitType: json['split_type'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        splits: (json['splits'] as List<dynamic>)
            .map((e) => ExpenseSplitModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class SettlementModel {
  final int id;
  final int fromMemberId;
  final String fromMemberName;
  final int toMemberId;
  final String toMemberName;
  final double amount;
  final String note;
  final DateTime createdAt;

  const SettlementModel({
    required this.id,
    required this.fromMemberId,
    required this.fromMemberName,
    required this.toMemberId,
    required this.toMemberName,
    required this.amount,
    required this.note,
    required this.createdAt,
  });

  factory SettlementModel.fromJson(Map<String, dynamic> json) => SettlementModel(
        id: json['id'] as int,
        fromMemberId: json['from_member_id'] as int,
        fromMemberName: json['from_member_name'] as String,
        toMemberId: json['to_member_id'] as int,
        toMemberName: json['to_member_name'] as String,
        amount: (json['amount'] as num).toDouble(),
        note: (json['note'] as String?) ?? '',
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class MemberBalance {
  final int memberId;
  final String memberName;
  final double netBalance;

  const MemberBalance({
    required this.memberId,
    required this.memberName,
    required this.netBalance,
  });

  factory MemberBalance.fromJson(Map<String, dynamic> json) => MemberBalance(
        memberId: json['member_id'] as int,
        memberName: json['member_name'] as String,
        netBalance: (json['net_balance'] as num).toDouble(),
      );
}

class SimplifiedDebt {
  final int fromMemberId;
  final String fromMemberName;
  final int toMemberId;
  final String toMemberName;
  final double amount;

  const SimplifiedDebt({
    required this.fromMemberId,
    required this.fromMemberName,
    required this.toMemberId,
    required this.toMemberName,
    required this.amount,
  });

  factory SimplifiedDebt.fromJson(Map<String, dynamic> json) => SimplifiedDebt(
        fromMemberId: json['from_member_id'] as int,
        fromMemberName: json['from_member_name'] as String,
        toMemberId: json['to_member_id'] as int,
        toMemberName: json['to_member_name'] as String,
        amount: (json['amount'] as num).toDouble(),
      );
}

class GroupDetail {
  final int id;
  final String name;
  final String description;
  final List<MemberModel> members;
  final List<ExpenseModel> expenses;
  final List<SettlementModel> settlements;
  final List<MemberBalance> balances;
  final List<SimplifiedDebt> simplifiedDebts;

  const GroupDetail({
    required this.id,
    required this.name,
    required this.description,
    required this.members,
    required this.expenses,
    required this.settlements,
    required this.balances,
    required this.simplifiedDebts,
  });

  factory GroupDetail.fromJson(Map<String, dynamic> json) => GroupDetail(
        id: json['id'] as int,
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        members: (json['members'] as List<dynamic>)
            .map((e) => MemberModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        expenses: (json['expenses'] as List<dynamic>)
            .map((e) => ExpenseModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        settlements: (json['settlements'] as List<dynamic>)
            .map((e) => SettlementModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        balances: (json['balances'] as List<dynamic>)
            .map((e) => MemberBalance.fromJson(e as Map<String, dynamic>))
            .toList(),
        simplifiedDebts: (json['simplified_debts'] as List<dynamic>)
            .map((e) => SimplifiedDebt.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
