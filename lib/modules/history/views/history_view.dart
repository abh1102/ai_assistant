import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../models/chat_message.dart';
import '../../assistant/controllers/assistant_controller.dart';

class HistoryView extends GetView<AssistantController> {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity History'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: Get.back,
        ),
      ),
      body: Obx(() {
        final messages = controller.messages
            .where((message) => message.sender == ChatMessageSender.user)
            .toList()
            .reversed
            .toList();
        if (messages.isEmpty) {
          return const Center(
            child: Text(
              'No activity yet. Your local chat history will appear here.',
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: messages.length,
          itemBuilder: (context, index) => Card(
            color: const Color(0xFF11182E),
            child: ListTile(
              leading: const Icon(Icons.chat_bubble_outline_rounded),
              title: Text(messages[index].text),
            ),
          ),
        );
      }),
    );
  }
}
