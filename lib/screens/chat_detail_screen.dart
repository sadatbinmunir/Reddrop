import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/chat_model.dart';
import '../providers/app_state.dart';
import '../services/firebase_service.dart';

class ChatDetailScreen extends StatefulWidget {
  final String threadId;

  const ChatDetailScreen({super.key, required this.threadId});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _replyTimer;

  static const List<String> _quickReplies = [
    'On my way now',
    'At Blood Bank Counter',
    'Which Ward / OT?',
    'Yes, I am eligible & ready',
  ];

  @override
  void dispose() {
    _replyTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage(AppState appState, String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;

    _messageController.clear();
    appState.sendChatMessage(threadId: widget.threadId, text: clean);
    _scrollToBottom();

    // Only simulate a bot reply for local demo/mock threads (real direct_ threads are live peer-to-peer!)
    if (widget.threadId.startsWith('direct_') &&
        FirebaseService.isAvailable &&
        appState.isFirebaseAuthenticated) {
      return;
    }

    // Schedule realistic reply safely (cancelled on dispose)
    _replyTimer?.cancel();
    _replyTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      final lower = clean.toLowerCase();
      String reply;
      if (lower.contains('ward') || lower.contains('ot') || lower.contains('where')) {
        reply = 'Please come to Emergency Reception / Blood Bank Desk on Ground Floor. Ask for the duty medical officer!';
      } else if (lower.contains('way') || lower.contains('coming') || lower.contains('gps')) {
        reply = 'Thank you so much! We have alerted the crossmatch desk—see you shortly.';
      } else {
        reply = 'Received on RedDrop! Staying reachable right here so we can coordinate quickly.';
      }
      appState.receiveSimulatedPeerReply(threadId: widget.threadId, replyText: reply);
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _callPeer(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final Uri url = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final bn = appState.isBangla;
    final thread = appState.chatThreads.firstWhere(
      (t) => t.id == widget.threadId,
      orElse: () => appState.chatThreads.first,
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.primaryLightRed,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  thread.peerBloodGroup,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: AppTheme.primaryRed,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    thread.peerName,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    thread.peerRoleLabel,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (thread.isPhoneMasked)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Chip(
                avatar: const Icon(Icons.lock, size: 14, color: Colors.blue),
                label: Text(
                  AppStrings.tr(bn, 'Number Protected', 'নম্বর সুরক্ষিত'),
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            )
          else if (thread.peerPhone.isNotEmpty)
            IconButton(
              tooltip: 'Call ${thread.peerPhone}',
              icon: const Icon(Icons.call, color: AppTheme.primaryRed),
              onPressed: () => _callPeer(thread.peerPhone),
            ),
        ],
      ),
      body: Column(
        children: [
          // Messages list (live Firestore stream for real peer threads, local state for demos)
          Expanded(
            child: widget.threadId.startsWith('direct_') &&
                    FirebaseService.isAvailable &&
                    appState.isFirebaseAuthenticated
                ? StreamBuilder<List<ChatMessageModel>>(
                    stream: FirebaseService.chatMessagesStream(
                      widget.threadId,
                      appState.currentUser.id,
                    ),
                    builder: (context, snapshot) {
                      final remoteMsgs = snapshot.data;
                      final displayMsgs = (remoteMsgs != null && remoteMsgs.isNotEmpty)
                          ? remoteMsgs
                          : thread.messages;
                      return _buildMessagesListView(context, displayMsgs);
                    },
                  )
                : _buildMessagesListView(context, thread.messages),
          ),

          // Quick-reply chips
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.my_location, size: 15, color: Colors.blue),
                    label: Text(
                      AppStrings.tr(bn, 'Share GPS', 'লোকেশন পাঠান'),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    onPressed: () {
                      appState.shareLocationInChat(widget.threadId);
                      _scrollToBottom();
                    },
                  ),
                  const SizedBox(width: 6),
                  ..._quickReplies.map((q) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        label: Text(q, style: const TextStyle(fontSize: 11)),
                        onPressed: () => _sendMessage(appState, q),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          // Message composer
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (val) => _sendMessage(appState, val),
                      decoration: InputDecoration(
                        hintText: AppStrings.tr(bn, 'Message ${thread.peerName}...', '${thread.peerName}-কে বার্তা লিখুন...'),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: AppTheme.primaryRed,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white, size: 18),
                      onPressed: () => _sendMessage(appState, _messageController.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesListView(BuildContext context, List<ChatMessageModel> messages) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final msg = messages[index];
        final timeStr = DateFormat('hh:mm a').format(msg.timestamp);

        if (msg.isSystemAlert) {
          return Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Text(
                msg.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue.shade900,
                ),
              ),
            ),
          );
        }

        return Align(
          alignment: msg.isFromMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.76,
            ),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: msg.isFromMe
                  ? AppTheme.primaryRed
                  : Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(msg.isFromMe ? 18 : 4),
                bottomRight: Radius.circular(msg.isFromMe ? 4 : 18),
              ),
              border: msg.isFromMe ? null : Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  msg.text,
                  style: TextStyle(
                    color: msg.isFromMe ? Colors.white : null,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  timeStr,
                  style: TextStyle(
                    fontSize: 9,
                    color: msg.isFromMe ? Colors.white70 : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
