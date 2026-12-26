import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/ai_config.dart';
import '../config/supabase_config.dart';
import '../photo_db.dart';
import 'ai_service.dart';

class AIAssistantScreen extends StatefulWidget {
  const AIAssistantScreen({super.key});

  @override
  State<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends State<AIAssistantScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  late final AIService _aiService;
  late final String? _chatUserId;
  bool _isLoading = false;
  bool _isLoadingHistory = true;
  bool _isClearingHistory = false;

  @override
  void initState() {
    super.initState();
    _chatUserId = SupabaseConfig.isConfigured
        ? Supabase.instance.client.auth.currentUser?.id
        : null;
    _aiService = AIService(
      endpoint: AIConfig.backendEndpoint,
      headersProvider: _supabaseHeaders,
    );
    unawaited(_loadChatHistory());
  }

  Future<void> _loadChatHistory() async {
    try {
      final userId = _chatUserId;
      if (userId == null) return;

      final savedMessages = await PhotoDb.coachMessagesForUser(userId);
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(
            savedMessages.map(
              (message) => {'text': message.text, 'sender': message.sender},
            ),
          );
      });
    } on DatabaseException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load saved chat history.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingHistory = false);
      }
    }
  }

  Map<String, String> _supabaseHeaders() {
    if (!SupabaseConfig.isConfigured) return const {};

    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      throw const AIServiceException('Sign in to use Coach AI.');
    }

    return {
      'apikey': SupabaseConfig.publishableKey,
      'Authorization': 'Bearer ${session.accessToken}',
    };
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();

    if (message.isEmpty ||
        _isLoading ||
        _isLoadingHistory ||
        _isClearingHistory) {
      return;
    }
    if (message.length > AIService.maxMessageLength) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Message is too long.')));
      return;
    }
    if (!AIConfig.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'AI is not connected yet. Configure AI_BACKEND_URL to continue.',
          ),
        ),
      );
      return;
    }

    final history = _messages
        .map(
          (message) => AIChatMessage(
            role: message['sender'] == 'user'
                ? AIChatRole.user
                : AIChatRole.model,
            text: message['text'] ?? '',
          ),
        )
        .toList(growable: false);

    setState(() {
      _isLoading = true;
      _messages.add({'text': message, 'sender': 'user'});
    });
    _messageController.clear();

    try {
      await _persistMessage('user', message);
      final reply = await _aiService.sendMessage(message, history: history);
      await _persistMessage('assistant', reply);
      if (!mounted) return;
      setState(() {
        _messages.add({'text': reply, 'sender': 'assistant'});
      });
    } on AIServiceException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _persistMessage(String sender, String text) async {
    final userId = _chatUserId;
    if (userId == null) return;

    try {
      await PhotoDb.saveCoachMessage(
        userId: userId,
        sender: sender,
        text: text,
      );
    } on DatabaseException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save the conversation on this device.'),
          ),
        );
      }
    }
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear conversation?'),
        content: const Text(
          'This will delete the saved Coach AI conversation on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final userId = _chatUserId;
    if (userId == null) return;

    setState(() => _isClearingHistory = true);
    try {
      await PhotoDb.clearCoachMessagesForUser(userId);
      if (!mounted) return;
      setState(_messages.clear);
    } on DatabaseException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not clear saved chat history.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isClearingHistory = false);
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _aiService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.fitness_center),
            SizedBox(width: 10),
            Text('Coach AI'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Clear conversation',
            onPressed:
                _chatUserId == null ||
                    _isLoading ||
                    _isLoadingHistory ||
                    _isClearingHistory
                ? null
                : _confirmClearHistory,
            icon: _isClearingHistory
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _isLoadingHistory
                      ? const Center(child: CircularProgressIndicator())
                      : const Center(
                          child: Text(
                            'Hello! I am Coach AI, your personal fitness assistant.\n'
                            'Ask me anything about fitness or your workouts!',
                            textAlign: TextAlign.center,
                          ),
                        )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      final message = _messages[index];
                      final isUser = message['sender'] == 'user';

                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          constraints: const BoxConstraints(maxWidth: 280),
                          decoration: BoxDecoration(
                            color: isUser
                                ? Colors.deepPurple
                                : Colors.grey.shade800,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            message['text'] ?? '',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Ask about your workouts...',
                      helperText: !AIConfig.isConfigured
                          ? 'Connect a backend to enable AI replies.'
                          : null,
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    maxLength: AIService.maxMessageLength,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed:
                      _isLoading || _isLoadingHistory || _isClearingHistory
                      ? null
                      : _sendMessage,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
