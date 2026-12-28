import 'package:flutter/material.dart';

class VoicePlayButton extends StatelessWidget {
  const VoicePlayButton({
    super.key,
    required this.isPlaying,
    required this.onTap,
    required this.backgroundColor,
    required this.iconColor,
    this.isBuffering = false,
    this.size = 38,
  });

  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: backgroundColor,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: isBuffering ? null : onTap,
          customBorder: const CircleBorder(),
          child: Center(
            child: isBuffering
                ? SizedBox(
                    width: size * 0.44,
                    height: size * 0.44,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(iconColor),
                    ),
                  )
                : Icon(
                    isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: size * 0.58,
                    color: iconColor,
                  ),
          ),
        ),
      ),
    );
  }
}