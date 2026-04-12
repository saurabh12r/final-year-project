import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../chat_controller.dart';

/// Non-reactive chrome; only the mode labels use [Obx] (reactive [presentationMode]).
class ChatTopBar extends StatelessWidget {
  const ChatTopBar({super.key, required this.controller});

  final ChatController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      color: const Color(0xFF131313),
      child: Row(
        children: [
          const Icon(Icons.security, color: AppTheme.primary),
          const SizedBox(width: 12),
          Text(
            'SAHAYA-NET',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: AppTheme.primary,
                ),
          ),
          const Spacer(),
          Obx(() {
            final mode = controller.presentationMode.value;
            final isDirect = mode == ChatPresentationMode.direct;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  isDirect ? 'DIRECT CHAT' : 'GROUP CHAT',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.4,
                        color: AppTheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  isDirect ? 'PRIVATE MESSAGES' : 'COORDINATING HELP',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.secondary,
                      ),
                ),
              ],
            );
          }),
          const SizedBox(width: 16),
          Container(
            width: 40,
            height: 40,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.primaryContainer, width: 2),
              borderRadius: BorderRadius.circular(999),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Image.network(
                'https://lh3.googleusercontent.com/aida-public/AB6AXuCStgfiNkFglbIENKxSQX_hvEHtYrJHfTcjziNIoQTHiN5bf5e5Dw4fRE_pWAVLePZQK2Bril-nhHyfrL5o30E-9jROR0vDGfS_UDGOoasQfchkY5prsTVkeh_QSsN7j9sGFnR_6Xg6kSoeUyvEy3hnIisYBtJKF_m5HBUavad46IZICLxbJ79yDsdfk025p2hz-8XVJi3h2r9QxoZr9Nr8B1hqG1NpZUcScJ4zwFYTV0to0u7rvNJ8Fzjax90ThXqqBPy-UvQc5sNH',
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
