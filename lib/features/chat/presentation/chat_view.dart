import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../chat_controller.dart';
import 'widgets/chat_input_bar.dart';
import 'widgets/chat_messages_area.dart';
import 'widgets/chat_sos_banner.dart';
import 'widgets/chat_top_bar.dart';

class ChatView extends GetView<ChatController> {
  const ChatView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ChatSosBanner(controller: controller),
            ChatTopBar(controller: controller),
            Expanded(
              child: ChatMessagesArea(controller: controller),
            ),
            ChatInputBar(controller: controller),
          ],
        ),
      ),
    );
  }
}
