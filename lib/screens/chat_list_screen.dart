import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_state.dart';
import 'chat_detail_screen.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final bn = appState.isBangla;
    final threads = appState.chatThreads;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr(bn, 'In-App Emergency Chat', 'ইন-অ্যাপ জরুরি চ্যাট')),
      ),
      body: Column(
        children: [
          // Privacy control banner
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_outlined, color: Colors.blue.shade800, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.tr(bn, 'Mask My Phone Number', 'আমার ফোন নম্বর গোপন রাখুন'),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.blue.shade900,
                        ),
                      ),
                      Text(
                        AppStrings.tr(
                          bn,
                          'Coordinate inside RedDrop Chat without exposing your mobile number',
                          'মোবাইল নম্বর প্রকাশ না করেই RedDrop চ্যাটে যোগাযোগ করুন',
                        ),
                        style: TextStyle(fontSize: 11, color: Colors.blue.shade800),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: appState.hidePhoneNumber,
                  activeThumbColor: Colors.blue.shade800,
                  onChanged: (val) => appState.toggleHidePhoneNumber(val),
                ),
              ],
            ),
          ),

          Expanded(
            child: threads.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          AppStrings.tr(bn, 'No active chats yet', 'এখনও কোনো চ্যাট নেই'),
                          style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppStrings.tr(
                            bn,
                            'Tap any donor on the Map or Request card to start messaging',
                            'বার্তা পাঠাতে মানচিত্র বা অনুরোধ কার্ডে যেকোনো রক্তদাতাকে ট্যাপ করুন',
                          ),
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: threads.length,
                    itemBuilder: (context, index) {
                      final thread = threads[index];
                      final lastMsg = thread.lastMessage;
                      final timeText = lastMsg != null
                          ? DateFormat('hh:mm a').format(lastMsg.timestamp)
                          : '';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: thread.unreadCount > 0
                                ? AppTheme.primaryRed.withValues(alpha: 0.45)
                                : Colors.grey.shade200,
                            width: thread.unreadCount > 0 ? 1.5 : 1,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          onTap: () {
                            appState.markThreadAsRead(thread.id);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ChatDetailScreen(threadId: thread.id),
                              ),
                            );
                          },
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLightRed,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: Text(
                                thread.peerBloodGroup,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: AppTheme.primaryRed,
                                ),
                              ),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  thread.peerName,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                timeText,
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  if (thread.isPhoneMasked) ...[
                                    const Icon(Icons.lock_outline, size: 11, color: Colors.blue),
                                    const SizedBox(width: 3),
                                  ],
                                  Expanded(
                                    child: Text(
                                      thread.peerRoleLabel,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      lastMsg?.text ?? '',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: thread.unreadCount > 0
                                            ? AppTheme.charcoal
                                            : Colors.grey.shade600,
                                        fontWeight: thread.unreadCount > 0
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (thread.unreadCount > 0)
                                    Container(
                                      margin: const EdgeInsets.only(left: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: const BoxDecoration(
                                        color: AppTheme.primaryRed,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '${thread.unreadCount}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
