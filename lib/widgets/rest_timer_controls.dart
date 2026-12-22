import 'package:flutter/material.dart';

class RestTimerControls extends StatelessWidget {
  final String exerciseName;
  final String timerText;
  final bool isDark;
  final VoidCallback onAdd15Seconds;
  final VoidCallback onSkipRest;

  const RestTimerControls({
    super.key,
    required this.exerciseName,
    required this.timerText,
    required this.isDark,
    required this.onAdd15Seconds,
    required this.onSkipRest,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Icon(
                  Icons.timer,
                  color: isDark ? Colors.amberAccent : Colors.deepOrange,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Resting after $exerciseName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey : Colors.grey[600],
                        ),
                      ),
                      Text(
                        timerText,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? Colors.amberAccent
                              : Colors.orange[800],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: onAdd15Seconds,
                child: Text(
                  '+15s',
                  style: TextStyle(color: Theme.of(context).primaryColor),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: onSkipRest,
                child: const Text(
                  'Skip Rest',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
