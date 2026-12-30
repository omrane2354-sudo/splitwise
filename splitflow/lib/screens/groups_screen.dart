import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/group_detail_cubit.dart';
import '../cubits/groups_cubit.dart';
import '../services/api_client.dart';
import '../widgets/aesthetic_background.dart';
import 'group_detail_screen.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<GroupsCubit>().loadGroups();
  }

  Future<void> _showCreateGroupDialog() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Group'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Group Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (created == true && mounted && nameCtrl.text.trim().isNotEmpty) {
      await context.read<GroupsCubit>().createGroup(nameCtrl.text, descCtrl.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userName = context.select((AuthCubit c) => c.state.user?.name ?? 'User');
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateGroupDialog,
        icon: const Icon(Icons.add),
        label: const Text('New Group'),
      ),
      body: AestheticBackground(
        child: RefreshIndicator(
          onRefresh: () => context.read<GroupsCubit>().loadGroups(),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              SliverAppBar.large(
                backgroundColor: Colors.transparent,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your Groups'),
                    Text(
                      'Signed in as $userName',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withOpacity(0.65),
                          ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: 'Sign Out',
                    onPressed: () => context.read<AuthCubit>().logout(),
                    icon: const Icon(Icons.logout_rounded),
                  ),
                ],
              ),
              BlocBuilder<GroupsCubit, GroupsState>(
                builder: (context, state) {
                  if (state.loading && state.groups.isEmpty) {
                    return const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (state.error != null && state.groups.isEmpty) {
                    return SliverFillRemaining(
                      child: Center(child: Text(state.error!)),
                    );
                  }
                  if (state.groups.isEmpty) {
                    return const SliverFillRemaining(
                      child: Center(
                        child: Text('No groups yet. Tap + New Group to start!'),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    sliver: SliverList.separated(
                      itemCount: state.groups.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) {
                        final g = state.groups[idx];
                        return ScrollRevealItem(
                          index: idx,
                          child: GlassCard(
                            onTap: () async {
                              final api = context.read<ApiClient>();
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => BlocProvider(
                                    create: (_) => GroupDetailCubit(api, g.id)..loadDetail(),
                                    child: GroupDetailScreen(groupName: g.name),
                                  ),
                                ),
                              );
                              if (context.mounted) {
                                context.read<GroupsCubit>().loadGroups();
                              }
                            },
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        g.name,
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      if (g.description.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          g.description,
                                          style: TextStyle(color: Colors.white.withOpacity(0.65)),
                                        ),
                                      ],
                                      const SizedBox(height: 10),
                                      Text(
                                        '${g.memberCount} members · ${g.expenseCount} expenses',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.white.withOpacity(0.55),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981).withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '\$${g.totalSpent.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: Color(0xFF34D399),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
