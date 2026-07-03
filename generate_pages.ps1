$basePath = "e:\APPS From Agent\Mobile-Flutter\Mobile Productivity\mobile\lib\features"

$pages = @(
    @{ folder="habit"; class="HabitPage"; title="Habit Tracker"; icon="track_changes_rounded"; color="0xFFFF7A51" },
    @{ folder="todo"; class="TodoPage"; title="To Do List"; icon="check_circle_rounded"; color="0xFF4CAF50" },
    @{ folder="music"; class="MusicPage"; title="Music Player"; icon="headphones_rounded"; color="0xFF9C27B0" },
    @{ folder="pomodoro"; class="PomodoroPage"; title="Pomodoro Timer"; icon="timer_rounded"; color="0xFF2196F3" },
    @{ folder="weekly"; class="WeeklyPage"; title="Weekly Task"; icon="calendar_month_rounded"; color="0xFFFF9800" },
    @{ folder="notes"; class="NotesPage"; title="Notes (Notion)"; icon="edit_document"; color="0xFF9C27B0" },
    @{ folder="chat"; class="ChatPage"; title="Chatting With Friends"; icon="chat_bubble_rounded"; color="0xFF00BCD4" },
    @{ folder="social"; class="SocialPage"; title="Social Media"; icon="public_rounded"; color="0xFFE91E63" }
)

foreach ($page in $pages) {
    $dir = "$basePath\$($page.folder)\presentation\pages"
    if (!(Test-Path $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    
    $file = "$dir\$($page.folder)_page.dart"
    
    $content = @"
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../design_system/theme/app_colors.dart';
import '../../../../design_system/atoms/glass_card.dart';

class $($page.class) extends StatelessWidget {
  const $($page.class)({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFF0E5), Color(0xFFF3E7FC)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primary),
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/home');
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${$page.title}',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      ),
                    ],
                  ).animate().fadeIn().slideX(begin: -0.2, end: 0),
                  
                  const Spacer(),
                  
                  GlassCard(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.$($page.icon), size: 80, color: const Color($($page.color)))
                            .animate(onPlay: (controller) => controller.repeat())
                            .shimmer(duration: 2.seconds, color: Colors.white),
                        const SizedBox(height: 24),
                        const Text(
                          'Coming Soon',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.textMain),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Fitur $($page.title) sedang dalam tahap pengembangan struktur dasar.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 200.ms).scale(curve: Curves.easeOutBack),
                  
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
"@
    Set-Content -Path $file -Value $content
}
Write-Host "Berhasil membuat 8 halaman fitur!"
