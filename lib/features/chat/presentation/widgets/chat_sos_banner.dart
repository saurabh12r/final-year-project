import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../chat_controller.dart';

/// SOS strip above the top bar — visibility follows [ChatController.showSosChrome].
class ChatSosBanner extends StatelessWidget {
  const ChatSosBanner({super.key, required this.controller});

  final ChatController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.showSosChrome.value) {
        return const SizedBox.shrink();
      }
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        color: AppTheme.primaryContainer,
        child: Row(
          children: [
            const Icon(Icons.emergency, color: AppTheme.onPrimaryContainer),
            const SizedBox(width: 12),
            Text(
              'SOS ACTIVE',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.onPrimaryContainer,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.4,
                    fontSize: 14,
                  ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.onPrimaryContainer.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'SIGNAL STRENGTH: HIGH',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                      letterSpacing: -0.2,
                    ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
