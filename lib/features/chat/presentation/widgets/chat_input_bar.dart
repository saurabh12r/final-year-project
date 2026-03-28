import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../chat_controller.dart';

/// Bottom input: small reactive regions only (strip + send enable + hint).
class ChatInputBar extends StatelessWidget {
  const ChatInputBar({super.key, required this.controller});

  final ChatController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SosGroupStrip(controller: controller),
          _ChatClosedBanner(controller: controller),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.add_circle, color: AppTheme.onSurface),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Obx(() {
                  final direct =
                      controller.presentationMode.value == ChatPresentationMode.direct;
                  final sosRoom =
                      controller.presentationMode.value == ChatPresentationMode.sosGroup;
                  final closed = sosRoom && controller.isChatClosed.value;
                  return TextField(
                    controller: controller.input,
                    readOnly: closed,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) {
                      if (controller.canSendMessage.value) {
                        controller.send();
                      }
                    },
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: closed
                          ? AppTheme.surfaceContainerHighest.withValues(alpha: 0.85)
                          : AppTheme.surfaceContainerHigh,
                      hintText: closed
                          ? 'You can no longer send messages'
                          : (direct ? 'Type a message…' : 'Coordinating help…'),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.onSurfaceVariant.withValues(alpha: 0.40),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  );
                }),
              ),
              const SizedBox(width: 12),
              Obx(() {
                final enabled = controller.canSendMessage.value;
                return SizedBox(
                  width: 88,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: enabled ? controller.send : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryContainer,
                      foregroundColor: AppTheme.onPrimaryContainer,
                      disabledBackgroundColor: AppTheme.surfaceContainerHighest,
                      disabledForegroundColor: AppTheme.onSurfaceVariant.withValues(alpha: 0.38),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Icon(Icons.send, size: 20),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shown when SOS chat is read-only (resolved/closed).
class _ChatClosedBanner extends StatelessWidget {
  const _ChatClosedBanner({required this.controller});

  final ChatController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.presentationMode.value != ChatPresentationMode.sosGroup) {
        return const SizedBox.shrink();
      }
      if (!controller.isChatClosed.value) {
        return const SizedBox.shrink();
      }
      final st = controller.sosChatNormalizedStatus.value;
      final message = st == 'resolved'
          ? 'SOS resolved – chat disabled'
          : 'This chat is closed';
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: AppTheme.error.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.lock_outline, size: 20, color: AppTheme.error.withValues(alpha: 0.9)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Participant / legacy strip — only when [showSosChrome] (reactive).
class _SosGroupStrip extends StatelessWidget {
  const _SosGroupStrip({required this.controller});

  final ChatController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.showSosChrome.value) {
        return const SizedBox.shrink();
      }
      final legacy = controller.presentationMode.value == ChatPresentationMode.legacyGroup;
      if (legacy) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainerHighest.withValues(alpha: 0.60),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: AppTheme.secondary, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'HELPERS COORDINATING',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.0,
                          color: AppTheme.onSurface,
                        ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      final n = controller.sosParticipantCount.value;
      final label = n <= 0
          ? 'SOS GROUP CHAT'
          : n == 1
              ? '1 PERSON IN THIS CHAT'
              : '$n PEOPLE IN THIS CHAT';
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerHighest.withValues(alpha: 0.60),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: AppTheme.secondary, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.0,
                        color: AppTheme.onSurface,
                      ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
