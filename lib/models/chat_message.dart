enum ChatMessageSender { user, assistant }

class ChatMessage {
  const ChatMessage({required this.text, required this.sender});

  final String text;
  final ChatMessageSender sender;
}
