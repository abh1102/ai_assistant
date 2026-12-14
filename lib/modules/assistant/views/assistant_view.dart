import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_theme.dart';
import '../../../models/assistant_command.dart';
import '../../../models/chat_message.dart';
import '../controllers/assistant_controller.dart';

class AssistantView extends GetView<AssistantController> {
  const AssistantView({super.key});

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 24 : 12,
                vertical: 8,
              ),
              child: Column(
                children: [
                  _Header(),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Obx(
                      () => ListView.builder(
                        controller: controller.scrollController,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: controller.messages.length,
                        itemBuilder: (_, index) {
                          final message = controller.messages[index];
                          return _MessageBubble(message: message);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(() {
                    if (controller.pendingVehicleCommand.value == null) {
                      return const SizedBox.shrink();
                    }
                    return Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      children: [
                        _VehicleChoice(
                          label: 'Bike',
                          icon: Icons.two_wheeler_rounded,
                          onPressed: () =>
                              controller.selectVehicle(VehicleType.bike),
                        ),
                        _VehicleChoice(
                          label: 'Auto',
                          icon: Icons.electric_rickshaw_rounded,
                          onPressed: () =>
                              controller.selectVehicle(VehicleType.auto),
                        ),
                        _VehicleChoice(
                          label: 'Cab',
                          icon: Icons.local_taxi_rounded,
                          onPressed: () =>
                              controller.selectVehicle(VehicleType.cab),
                        ),
                      ],
                    );
                  }),
                  Obx(() {
                    final provider =
                        controller.pendingProviderConfirmation.value;
                    if (provider == null) return const SizedBox.shrink();
                    final name =
                        '${provider[0].toUpperCase()}${provider.substring(1)}';
                    return Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.open_in_new_rounded),
                          label: Text('Open $name'),
                          onPressed: controller.confirmPendingProviderHandoff,
                        ),
                        ActionChip(
                          label: const Text('Cancel handoff'),
                          onPressed: controller.cancelPendingProviderHandoff,
                        ),
                      ],
                    );
                  }),
                  const SizedBox(height: 8),
                  const _QuickActions(),
                  const SizedBox(height: 10),
                  const _InputBar(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VehicleChoice extends StatelessWidget {
  const _VehicleChoice({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onPressed,
      backgroundColor: const Color(0xFF1D2744),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppTheme.electricBlue, AppTheme.violet],
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.electricBlue.withValues(alpha: 0.28),
                blurRadius: 18,
              ),
            ],
          ),
          child: const Icon(Icons.auto_awesome, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AIRA',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              Obx(() {
                final controller = Get.find<AssistantController>();
                final listening = controller.isListening.value;
                return Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 8,
                      color: listening
                          ? const Color(0xFF67D4FF)
                          : const Color(0xFF56D9A5),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      controller.assistantStatus.value,
                      style: const TextStyle(
                        color: Color(0xFFAAB3CC),
                        fontSize: 12,
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Activity history',
          onPressed: () => Get.toNamed(AppRoutes.history),
          icon: const Icon(Icons.history_rounded),
        ),
        IconButton(
          tooltip: 'Settings',
          onPressed: () => Get.toNamed(AppRoutes.preferences),
          icon: const Icon(Icons.tune_rounded),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.sender == ChatMessageSender.user;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: isUser
              ? const LinearGradient(
                  colors: [AppTheme.electricBlue, Color(0xFF626EF1)],
                )
              : null,
          color: isUser ? null : const Color(0xFF161E36),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 5),
            bottomRight: Radius.circular(isUser ? 5 : 18),
          ),
          border: isUser
              ? null
              : Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Text(
          message.text,
          style: const TextStyle(color: Colors.white, height: 1.35),
        ),
      ),
    );
  }
}

class _QuickActions extends GetView<AssistantController> {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final actions = <String>[
      'Find the cheapest bike',
      'Book a ride to my office',
      'Open Uber',
    ];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: actions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) => ActionChip(
          onPressed: () => controller.sendQuickAction(actions[index]),
          label: Text(actions[index]),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
          backgroundColor: const Color(0xFF151C32),
        ),
      ),
    );
  }
}

class _InputBar extends GetView<AssistantController> {
  const _InputBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF11182B),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Obx(() {
            final listening = controller.isListening.value;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: listening
                    ? AppTheme.electricBlue.withValues(alpha: 0.18)
                    : Colors.transparent,
              ),
              child: IconButton(
                tooltip: listening ? 'Stop listening' : 'Start voice input',
                onPressed: controller.isProcessingCommand.value
                    ? null
                    : controller.toggleVoiceInput,
                icon: Icon(
                  listening
                      ? Icons.stop_circle_outlined
                      : Icons.mic_none_rounded,
                  size: listening ? 25 : 24,
                ),
                color: listening ? AppTheme.cyan : AppTheme.cyan,
              ),
            );
          }),
          Expanded(
            child: TextField(
              controller: controller.textController,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => controller.sendText(),
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Ask AIRA...',
                hintStyle: TextStyle(color: Color(0xFF7F89A8)),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          Obx(
            () => Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppTheme.electricBlue, AppTheme.violet],
                ),
              ),
              child: IconButton(
                tooltip: 'Send',
                onPressed: controller.isProcessingCommand.value
                    ? null
                    : controller.sendText,
                icon: controller.isProcessingCommand.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.arrow_upward_rounded,
                        color: Colors.white,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
