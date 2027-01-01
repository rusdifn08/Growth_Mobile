import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:async';
import '../providers/focus_provider.dart';
import '../../../planner/presentation/providers/planner_providers.dart';

class FocusPage extends ConsumerStatefulWidget {
  final String? plannerItemId;
  final String? initialTaskName;

  const FocusPage({
    super.key,
    this.plannerItemId,
    this.initialTaskName,
  });

  @override
  ConsumerState<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends ConsumerState<FocusPage> {
  int _workDurationMinutes = 25;
  int _secondsRemaining = 25 * 60;
  bool _isRunning = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _secondsRemaining = _workDurationMinutes * 60;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    if (_timer != null) _timer!.cancel();
    setState(() {
      _isRunning = true;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_secondsRemaining > 0) {
          _secondsRemaining--;
        } else {
          _timer!.cancel();
          _isRunning = false;
          _showCompletionDialog();
        }
      });
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _secondsRemaining = _workDurationMinutes * 60;
    });
  }
  
  void _setDuration(int minutes) {
    setState(() {
      _workDurationMinutes = minutes;
      _secondsRemaining = minutes * 60;
    });
  }

  void _showCompletionDialog() {
    final taskController = TextEditingController(text: widget.initialTaskName ?? '');
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('🎉 Session Complete!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Great job focusing! What were you working on?'),
              const SizedBox(height: 16),
              TextField(
                controller: taskController,
                decoration: InputDecoration(
                  hintText: 'e.g. Coding, Reading',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _resetTimer();
              },
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF5722),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (taskController.text.isNotEmpty) {
                  ref.read(focusProvider.notifier).saveSession(_workDurationMinutes, taskController.text);
                  if (widget.plannerItemId != null) {
                    ref.read(plannerRepositoryProvider).logActualMinutes(
                          widget.plannerItemId!,
                          _workDurationMinutes,
                        );
                  }
                  Navigator.pop(context);
                  _resetTimer();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Focus session saved to database!')));
                }
              },
              child: const Text('Save to History', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  String get timerText {
    int m = _secondsRemaining ~/ 60;
    int s = _secondsRemaining % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(focusProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2C), // Dark theme for focus
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _buildTimerControls()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Focus History', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(height: 16),
                          if (history.isEmpty)
                            const Center(child: Text('No focus sessions yet.', style: TextStyle(color: Colors.white54))),
                          for (final session in history)
                            _buildHistoryTile(session),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(child: Text('Focus Timer', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white))),
        ],
      ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.2, end: 0),
    );
  }

  Widget _buildTimerControls() {
    double progress = _secondsRemaining / (_workDurationMinutes * 60);

    return Column(
      children: [
        const SizedBox(height: 40),
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 250,
              height: 250,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 12,
                backgroundColor: Colors.white.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation<Color>(
                  _isRunning ? const Color(0xFFFF5722) : const Color(0xFF4CAF50),
                ),
              ),
            ),
            Column(
              children: [
                Text(
                  timerText,
                  style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -2),
                ),
                if (!_isRunning && _secondsRemaining == _workDurationMinutes * 60)
                  const Text('Ready to Focus', style: TextStyle(color: Colors.white54, fontSize: 16)),
              ],
            ),
          ],
        ).animate().scale(delay: 200.ms, curve: Curves.easeOutBack),
        const SizedBox(height: 40),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildTimeOption(15),
            const SizedBox(width: 16),
            _buildTimeOption(25),
            const SizedBox(width: 16),
            _buildTimeOption(45),
          ],
        ).animate().fadeIn(delay: 400.ms),
        const SizedBox(height: 40),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isRunning)
              _buildControlButton(Icons.pause_rounded, 'Pause', _pauseTimer, Colors.orange)
            else
              _buildControlButton(Icons.play_arrow_rounded, 'Start', _startTimer, const Color(0xFFFF5722)),
            const SizedBox(width: 24),
            _buildControlButton(Icons.refresh_rounded, 'Reset', _resetTimer, Colors.white24),
          ],
        ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2, end: 0),
      ],
    );
  }

  Widget _buildTimeOption(int minutes) {
    bool isSelected = _workDurationMinutes == minutes;
    return GestureDetector(
      onTap: () {
        if (!_isRunning) _setDuration(minutes);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFF5722).withOpacity(0.2) : Colors.transparent,
          border: Border.all(color: isSelected ? const Color(0xFFFF5722) : Colors.white24),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text('$minutes m', style: TextStyle(color: isSelected ? const Color(0xFFFF5722) : Colors.white54, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildControlButton(IconData icon, String label, VoidCallback onTap, Color color) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: color == Colors.white24 ? Colors.white : Colors.white, size: 32),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildHistoryTile(FocusSession session) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFF5722).withOpacity(0.2), shape: BoxShape.circle),
            child: const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF5722)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(session.taskName, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Completed recently', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
              ],
            ),
          ),
          Text('+${session.durationMinutes}m', style: const TextStyle(color: Color(0xFF4CAF50), fontSize: 18, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}
