import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_message.dart';
import '../models/user_preferences.dart';

class LocalStore {
  static const _preferencesKey = 'aira.user_preferences.v1';
  static const _conversationKey = 'aira.conversation.v1';

  Future<UserPreferences> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_preferencesKey);
    if (value == null) return const UserPreferences();

    try {
      return UserPreferences.fromJson(
        jsonDecode(value) as Map<String, dynamic>,
      );
    } on FormatException {
      return const UserPreferences();
    } on TypeError {
      return const UserPreferences();
    }
  }

  Future<void> savePreferences(UserPreferences value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_preferencesKey, jsonEncode(value.toJson()));
  }

  Future<List<ChatMessage>> loadConversation() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_conversationKey);
    if (value == null) return const [];

    try {
      final decoded = jsonDecode(value) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(
            (entry) => ChatMessage(
              text: entry['text'] as String? ?? '',
              sender: entry['sender'] == 'user'
                  ? ChatMessageSender.user
                  : ChatMessageSender.assistant,
            ),
          )
          .where((message) => message.text.isNotEmpty)
          .toList();
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }

  Future<void> saveConversation(List<ChatMessage> messages) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = messages
        .map(
          (message) => {
            'text': message.text,
            'sender': message.sender == ChatMessageSender.user
                ? 'user'
                : 'assistant',
          },
        )
        .toList();
    await prefs.setString(_conversationKey, jsonEncode(entries));
  }
}
