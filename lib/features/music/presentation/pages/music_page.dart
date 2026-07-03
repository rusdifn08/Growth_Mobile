import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../widgets/organisms/vinyl_record.dart';
import '../widgets/molecules/song_info.dart';
import '../widgets/molecules/player_controls.dart';
import '../widgets/atoms/progress_slider.dart';

class MusicPage extends StatefulWidget {
  const MusicPage({super.key});

  @override
  State<MusicPage> createState() => _MusicPageState();
}

class _MusicPageState extends State<MusicPage> {
  bool _isPlaying = false;
  
  void _togglePlay() {
    setState(() {
      _isPlaying = !_isPlaying;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Dynamic Background based on music state
          AnimatedContainer(
            duration: const Duration(milliseconds: 700),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _isPlaying 
                    ? [const Color(0xFFE0C3FC), const Color(0xFF8EC5FC)] // Warna ceria saat Play
                    : [const Color(0xFFF3E7FC), const Color(0xFFF0F4F8)], // Warna redup saat Pause
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                const Spacer(flex: 1),
                
                // Vinyl Record Animation
                VinylRecord(
                  isPlaying: _isPlaying,
                  imageUrl: '', // Kita pakai gradient dari dalam komponen
                ).animate().fadeIn(duration: 800.ms).scale(curve: Curves.easeOutBack),
                
                const Spacer(flex: 1),
                
                // Song Info
                const SongInfo(
                  title: 'Midnight City',
                  artist: 'M83',
                ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2, end: 0),
                
                const SizedBox(height: 32),
                
                // Progress Slider
                const ProgressSlider(progress: 0.35)
                    .animate().fadeIn(delay: 400.ms).slideY(begin: 0.2, end: 0),
                
                const SizedBox(height: 32),
                
                // Player Controls
                PlayerControls(
                  isPlaying: _isPlaying,
                  onPlayPause: _togglePlay,
                ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2, end: 0),
                
                const Spacer(flex: 2), // Extra space for bottom nav
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.black87, size: 24),
            ),
          ),
          const Text('NOW PLAYING', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2, color: Colors.black54)),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.more_vert_rounded, color: Colors.black87, size: 24),
          ),
        ],
      ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.2, end: 0),
    );
  }
}
