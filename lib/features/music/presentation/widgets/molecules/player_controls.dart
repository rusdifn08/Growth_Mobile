import 'package:flutter/material.dart';
import '../atoms/player_icon_button.dart';

class PlayerControls extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onPlayPause;

  const PlayerControls({
    super.key,
    required this.isPlaying,
    required this.onPlayPause,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        PlayerIconButton(
          icon: Icons.shuffle_rounded,
          color: Colors.grey.shade600,
          onTap: () {},
        ),
        PlayerIconButton(
          icon: Icons.skip_previous_rounded,
          size: 32,
          onTap: () {},
        ),
        PlayerIconButton(
          icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          size: 40,
          color: Colors.white,
          backgroundColor: const Color(0xFF6B4EFF),
          onTap: onPlayPause,
        ),
        PlayerIconButton(
          icon: Icons.skip_next_rounded,
          size: 32,
          onTap: () {},
        ),
        PlayerIconButton(
          icon: Icons.repeat_rounded,
          color: Colors.grey.shade600,
          onTap: () {},
        ),
      ],
    );
  }
}
