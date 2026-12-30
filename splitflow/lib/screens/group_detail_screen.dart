import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/expense_form_cubit.dart';
import '../cubits/group_detail_cubit.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/aesthetic_background.dart';

class GroupDetailScreen extends StatelessWidget {
  final String groupName;
  const GroupDetailScreen({super.key, required this.groupName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AestheticBackground(
        child: BlocConsumer<GroupDetailCubit, GroupDetailState>(
          listener: (context, state) {
            if (state.error != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.error!)),
              );
            }
          },
          builder: (context, state) {
            final detail = state.detail;
            return CustomScrollView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                SliverAppBar.large(
                  backgroundColor: Colors.transparent,
                  title: Text(detail?.name ?? groupName),
                  actions: detail == null
                      ? null
                      : [
                          IconButton(
                            tooltip: 'Add Member',
                            icon: const Icon(Icons.person_add_alt_1_rounded),
                            onPressed: () => _showAddMemberDialog(context),
                          ),
                          IconButton(
                            tooltip: 'Settle Up',
                            icon: const Icon(Icons.handshake_rounded),
                            onPressed: () => _showSettlementDialog(context, detail.members),
                          ),
                        ],
                ),
                if (state.loading && detail == null)
                  const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
                else if (detail != null)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    sliver: SliverList.list(
                      children: [
                        ScrollRevealItem(
                          index: 0,
                          child: _BalancesSection(balances: detail.balances),
                        ),
                        const SizedBox(height: 14),
                        ScrollRevealItem(
                          index: 1,
                          child: _SimplifiedDebtsSection(
                            debts: detail.simplifiedDebts,
                            onSettle: (d) => _showSettlementDialog(
                              context,
                              detail.members,
                              fromId: d.fromMemberId,
                              toId: d.toMemberId,
                              initialAmount: d.amount,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        ScrollRevealItem(
                          index: 2,
                          child: _MembersSection(members: detail.members),
                        ),
                        const SizedBox(height: 14),
                        ScrollRevealItem(
                          index: 3,
                          child: _HistorySection(detail: detail),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: BlocBuilder<GroupDetailCubit, GroupDetailState>(
        builder: (context, state) {
          final detail = state.detail;
          if (detail == null) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () => _showAddExpenseSheet(context, detail),
            icon: const Icon(Icons.receipt_long_rounded),
            label: const Text('Add Expense'),
          );
        },
      ),
    );
  }

  Future<void> _showAddMemberDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final cubit = context.read<GroupDetailCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Member'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Username'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Username is required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'Valid email is required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await cubit.addMember(nameCtrl.text, emailCtrl.text);
    }
  }

  Future<void> _showSettlementDialog(
    BuildContext context,
    List<MemberModel> members, {
    int? fromId,
    int? toId,
    double? initialAmount,
  }) async {
    if (members.length < 2) return;
    int selectedFrom = fromId ?? members.first.id;
    int selectedTo = toId ?? members[1].id;
    final amountCtrl = TextEditingController(
      text: initialAmount != null ? initialAmount.toStringAsFixed(2) : '',
    );
    final noteCtrl = TextEditingController();
    final cubit = context.read<GroupDetailCubit>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Record Settlement'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: selectedFrom,
                decoration: const InputDecoration(labelText: 'From (Payer)'),
                items: members
                    .map((m) => DropdownMenuItem(value: m.id, child: Text(m.name)))
                    .toList(),
                onChanged: (v) => setState(() => selectedFrom = v!),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                value: selectedTo,
                decoration: const InputDecoration(labelText: 'To (Recipient)'),
                items: members
                    .map((m) => DropdownMenuItem(value: m.id, child: Text(m.name)))
                    .toList(),
                onChanged: (v) => setState(() => selectedTo = v!),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount (\$)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true) {
      final amount = double.tryParse(amountCtrl.text) ?? 0;
      if (amount > 0) {
        await cubit.recordSettlement(
          fromMemberId: selectedFrom,
          toMemberId: selectedTo,
          amount: amount,
          note: noteCtrl.text,
        );
      }
    }
  }

  Future<void> _showAddExpenseSheet(BuildContext context, GroupDetail detail) async {
    final api = context.read<ApiClient>();
    final detailCubit = context.read<GroupDetailCubit>();
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111827),
      builder: (sheetCtx) => BlocProvider(
        create: (_) => ExpenseFormCubit(api, detail.id, detail.members),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
          ),
          child: BlocBuilder<ExpenseFormCubit, ExpenseFormState>(
            builder: (ctx, formState) {
              final formCubit = ctx.read<ExpenseFormCubit>();
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Record Expense', style: Theme.of(ctx).textTheme.titleLarge),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Description'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Amount (\$)'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: formState.paidByMemberId,
                      decoration: const InputDecoration(labelText: 'Paid By'),
                      items: detail.members
                          .map((m) => DropdownMenuItem(value: m.id, child: Text(m.name)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) formCubit.setPayer(v);
                      },
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'equal', label: Text('Equal Split')),
                        ButtonSegment(value: 'custom', label: Text('Custom Split')),
                      ],
                      selected: {formState.splitType},
                      onSelectionChanged: (v) => formCubit.setSplitType(v.first),
                    ),
                    const SizedBox(height: 12),
                    if (formState.splitType == 'equal')
                      Wrap(
                        spacing: 8,
                        children: detail.members.map((m) {
                          final selected = formState.participantIds.contains(m.id);
                          return FilterChip(
                            label: Text(m.name),
                            selected: selected,
                            onSelected: (_) => formCubit.toggleParticipant(m.id),
                          );
                        }).toList(),
                      )
                    else
                      Column(
                        children: detail.members.map((m) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(child: Text(m.name)),
                                SizedBox(
                                  width: 110,
                                  child: TextField(
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    decoration: const InputDecoration(hintText: '0.00'),
                                    onChanged: (v) => formCubit.setCustomAmount(
                                      m.id,
                                      double.tryParse(v) ?? 0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    if (formState.error != null) ...[
                      const SizedBox(height: 8),
                      Text(formState.error!, style: const TextStyle(color: Color(0xFFFB7185))),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: formState.submitting
                          ? null
                          : () async {
                              final ok = await formCubit.submit(
                                title: titleCtrl.text,
                                amount: double.tryParse(amountCtrl.text) ?? 0,
                              );
                              if (ok && ctx.mounted) Navigator.pop(ctx, true);
                            },
                      child: formState.submitting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save Expense'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );

    if (saved == true) {
      await detailCubit.loadDetail();
    }
  }
}

class _BalancesSection extends StatelessWidget {
  final List<MemberBalance> balances;
  const _BalancesSection({required this.balances});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Net Balances', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          ...balances.map((b) {
            final pos = b.netBalance > 0.005;
            final neg = b.netBalance < -0.005;
            final color = pos
                ? const Color(0xFF34D399)
                : (neg ? const Color(0xFFFB7185) : Colors.white70);
            final text = pos
                ? '+\$${b.netBalance.toStringAsFixed(2)}'
                : (neg ? '-\$${b.netBalance.abs().toStringAsFixed(2)}' : '\$0.00');
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(b.memberName, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _SimplifiedDebtsSection extends StatelessWidget {
  final List<SimplifiedDebt> debts;
  final void Function(SimplifiedDebt) onSettle;
  const _SimplifiedDebtsSection({required this.debts, required this.onSettle});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Simplified Settlements', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          if (debts.isEmpty)
            Text('All settled up!', style: TextStyle(color: Colors.white.withOpacity(0.65)))
          else
            ...debts.map((d) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${d.fromMemberName} owes ${d.toMemberName} \$${d.amount.toStringAsFixed(2)}',
                        ),
                      ),
                      TextButton(
                        onPressed: () => onSettle(d),
                        child: const Text('Settle'),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}

class _MembersSection extends StatelessWidget {
  final List<MemberModel> members;
  const _MembersSection({required this.members});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Members (${members.length})', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: members.map((m) => Chip(label: Text(m.name))).toList(),
          ),
        ],
      ),
    );
  }
}

class _HistorySection extends StatelessWidget {
  final GroupDetail detail;
  const _HistorySection({required this.detail});

  @override
  Widget build(BuildContext context) {
    final entries = <({DateTime at, Widget tile})>[
      ...detail.expenses.map((e) => (
            at: e.createdAt,
            tile: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('Paid by ${e.paidByName} · ${e.splitType} split'),
              trailing: Text(
                '\$${e.amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFF34D399),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          )),
      ...detail.settlements.map((s) => (
            at: s.createdAt,
            tile: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${s.fromMemberName} → ${s.toMemberName}'),
              subtitle: Text(s.note.isEmpty ? 'Settlement' : s.note),
              trailing: Text(
                '\$${s.amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFFC4B5FD),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          )),
    ]..sort((a, b) => b.at.compareTo(a.at));

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Transaction History', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            Text('No transactions yet.', style: TextStyle(color: Colors.white.withOpacity(0.65)))
          else
            ...entries.map((e) => e.tile),
        ],
      ),
    );
  }
}
