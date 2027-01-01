import 'package:go_router/go_router.dart';
import '../utils/exp_animator.dart';
import '../../features/auth/presentation/pages/splash_screen.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/home/presentation/pages/main_layout.dart';
import '../../features/home/presentation/pages/all_features_page.dart';

import '../../features/habit/presentation/pages/habit_page.dart';
import '../../features/todo/presentation/pages/todo_page.dart';
import '../../features/focus/presentation/pages/focus_page.dart';
import '../../features/notes/presentation/pages/notes_page.dart';
import '../../features/weekly/presentation/pages/weekly_page.dart';
import '../../features/planner/presentation/pages/planner_shell_page.dart';
import '../../features/music/presentation/pages/music_page.dart';
import '../../features/chat/presentation/pages/chat_list_page.dart';
import '../../features/chat/presentation/pages/chat_room_page.dart';
import '../../features/chat/presentation/providers/chat_provider.dart';
import '../../features/social/presentation/pages/social_page.dart';
import '../../features/money/presentation/pages/money_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/friend_profile_page.dart';
import '../../features/gamification/presentation/pages/shop_page.dart';
import '../../features/gamification/presentation/pages/quests_page.dart';
import '../../features/social/presentation/pages/squads_page.dart';
import '../../features/home/presentation/pages/kpi_dashboard_page.dart';
import '../../features/social/presentation/pages/affinity_page.dart';

final appRouter = GoRouter(
  navigatorKey: ExpAnimator.navigatorKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
    GoRoute(path: '/register', builder: (context, state) => const RegisterPage()),
    GoRoute(path: '/home', builder: (context, state) => const MainLayout()),
    GoRoute(path: '/all_features', builder: (context, state) => const AllFeaturesPage()),
    
    // Feature Routes
    GoRoute(path: '/habit', builder: (context, state) => const HabitPage()),
    GoRoute(path: '/todo', builder: (context, state) => const TodoPage()),
    GoRoute(
      path: '/focus',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return FocusPage(
          plannerItemId: extra?['plannerItemId'] as String?,
          initialTaskName: extra?['taskName'] as String?,
        );
      },
    ),
    GoRoute(path: '/pomodoro', builder: (context, state) => const FocusPage()), // Alias
    GoRoute(path: '/notes', builder: (context, state) => const NotesPage()),
    GoRoute(path: '/planner', builder: (context, state) => const PlannerShellPage()),
    GoRoute(path: '/weekly', builder: (context, state) => const WeeklyPage()),
    GoRoute(path: '/music', builder: (context, state) => const MusicPage()),
    GoRoute(path: '/chat', builder: (context, state) => const ChatListPage()),
    GoRoute(
      path: '/chat_room',
      builder: (context, state) {
        final friend = state.extra as Friend;
        return ChatRoomPage(friend: friend);
      },
    ),
    GoRoute(
      path: '/friend_profile',
      builder: (context, state) {
        final friend = state.extra as Friend;
        return FriendProfilePage(friend: friend);
      },
    ),
    GoRoute(path: '/profile', builder: (context, state) => const ProfilePage()),
    GoRoute(path: '/social', builder: (context, state) => const SocialPage()),
    GoRoute(path: '/money', builder: (context, state) => const MoneyPage()),
    GoRoute(path: '/shop', builder: (context, state) => const ShopPage()),
    GoRoute(path: '/quests', builder: (context, state) => const QuestsPage()),
    GoRoute(path: '/squads', builder: (context, state) => const SquadsPage()),
    GoRoute(path: '/kpi_dashboard', builder: (context, state) => const KpiDashboardPage()),
    GoRoute(path: '/affinity', builder: (context, state) => const AffinityPage()),
  ],
);
