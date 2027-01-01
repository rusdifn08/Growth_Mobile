import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/planner_providers.dart';
import '../widgets/item_detail_sheet.dart';
import '../widgets/planner_theme.dart';
import '../widgets/smart_quick_add_sheet.dart';
import 'analytics_dashboard_page.dart';
import 'calendar_workspace_page.dart';
import 'daily_focus_page.dart';
import 'goals_projects_page.dart';
import 'ritual_wizard_page.dart';

class PlannerShellPage extends ConsumerStatefulWidget {
  const PlannerShellPage({super.key});

  @override
  ConsumerState<PlannerShellPage> createState() => _PlannerShellPageState();
}

class _PlannerShellPageState extends ConsumerState<PlannerShellPage> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(plannerRepositoryProvider).syncNow();
      ref.read(plannerWsClientProvider).connect();
    });
  }

  Future<void> _openSearchSheet() async {
    final ctrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          height: MediaQuery.of(ctx).size.height * 0.72,
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: 'Cari tugas, catatan, tag (FTS5 lokal)...',
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (_) => setModalState(() {}),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: FutureBuilder(
                  future: ref.read(plannerRepositoryProvider).search(ctrl.text),
                  builder: (_, snap) {
                    final results = snap.data ?? const [];
                    if (ctrl.text.trim().isEmpty) {
                      return const Center(
                        child: Text(
                          'Ketik kata kunci untuk pencarian instan.',
                          style: TextStyle(color: PlannerTheme.textMuted),
                        ),
                      );
                    }
                    if (results.isEmpty) {
                      return const Center(
                        child: Text('Tidak ada hasil.', style: TextStyle(color: PlannerTheme.textMuted)),
                      );
                    }
                    return ListView.separated(
                      itemCount: results.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, idx) {
                        final item = results[idx];
                        return ListTile(
                          title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${PlannerTheme.statusLabel(item.status)} · ${item.energyLevel}'),
                          onTap: () {
                            Navigator.pop(ctx);
                            ItemDetailSheet.show(context, item);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = ref.watch(plannerPendingOutboxCountProvider).valueOrNull ?? 0;
    final syncStatus = ref.watch(plannerSyncStatusProvider).valueOrNull;
    final selectedDate = ref.watch(selectedPlannerDateProvider);

    const pages = [
      DailyFocusPage(),
      CalendarWorkspacePage(),
      GoalsProjectsPage(),
      RitualWizardPage(),
      AnalyticsDashboardPage(),
    ];

    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: PlannerTheme.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                    ),
                    const Expanded(
                      child: Text(
                        'GROWTH Pro Planner',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: PlannerTheme.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Search (FTS5)',
                      icon: const Icon(Icons.search_rounded),
                      onPressed: _openSearchSheet,
                    ),
                    InkWell(
                      onTap: () => ref.read(plannerRepositoryProvider).syncNow(),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              syncStatus?.isSyncing == true
                                  ? Icons.sync_rounded
                                  : (pendingCount > 0 ? Icons.cloud_upload_outlined : Icons.cloud_done_rounded),
                              size: 16,
                              color: pendingCount > 0 ? const Color(0xFFF59E0B) : const Color(0xFF10B981),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              syncStatus?.isSyncing == true
                                  ? 'Sync'
                                  : (pendingCount > 0 ? '$pendingCount' : 'Local'),
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: isWide
                    ? Row(
                        children: [
                          NavigationRail(
                            backgroundColor: Colors.white.withValues(alpha: 0.65),
                            selectedIndex: _tabIndex,
                            onDestinationSelected: (i) => setState(() => _tabIndex = i),
                            labelType: NavigationRailLabelType.all,
                            destinations: const [
                              NavigationRailDestination(
                                icon: Icon(Icons.today_rounded),
                                label: Text('Today'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.calendar_view_week_rounded),
                                label: Text('Calendar'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.flag_rounded),
                                label: Text('Goals'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.self_improvement_rounded),
                                label: Text('Rituals'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.insights_rounded),
                                label: Text('Analytics'),
                              ),
                            ],
                          ),
                          Expanded(child: pages[_tabIndex]),
                        ],
                      )
                    : pages[_tabIndex],
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: PlannerTheme.accent,
        foregroundColor: Colors.white,
        onPressed: () => SmartQuickAddSheet.show(context, initialDate: selectedDate),
        icon: const Icon(Icons.flash_on_rounded),
        label: const Text('Quick Add', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _tabIndex,
              backgroundColor: Colors.white.withValues(alpha: 0.92),
              indicatorColor: PlannerTheme.accentSoft,
              onDestinationSelected: (i) => setState(() => _tabIndex = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.today_rounded), label: 'Today'),
                NavigationDestination(icon: Icon(Icons.calendar_view_week_rounded), label: 'Calendar'),
                NavigationDestination(icon: Icon(Icons.flag_rounded), label: 'Goals'),
                NavigationDestination(icon: Icon(Icons.self_improvement_rounded), label: 'Rituals'),
                NavigationDestination(icon: Icon(Icons.insights_rounded), label: 'Analytics'),
              ],
            ),
    );
  }
}
