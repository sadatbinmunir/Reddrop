class ChatMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime timestamp;
  final bool isFromMe;
  final bool isSystemAlert;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.timestamp,
    required this.isFromMe,
    this.isSystemAlert = false,
  });
}

class ChatThreadModel {
  final String id;
  final String peerId;
  final String peerName;
  final String peerBloodGroup;
  final String peerRoleLabel; // e.g. "Verified Donor", "ICU Requester", "Blood Bank"
  final String peerPhone;
  final bool isPhoneMasked;
  final String? requestId;
  final List<ChatMessageModel> messages;
  final int unreadCount;

  const ChatThreadModel({
    required this.id,
    required this.peerId,
    required this.peerName,
    required this.peerBloodGroup,
    required this.peerRoleLabel,
    this.peerPhone = '',
    this.isPhoneMasked = false,
    this.requestId,
    required this.messages,
    this.unreadCount = 0,
  });

  ChatMessageModel? get lastMessage => messages.isNotEmpty ? messages.last : null;

  ChatThreadModel copyWith({
    String? id,
    String? peerId,
    String? peerName,
    String? peerBloodGroup,
    String? peerRoleLabel,
    String? peerPhone,
    bool? isPhoneMasked,
    String? requestId,
    List<ChatMessageModel>? messages,
    int? unreadCount,
  }) {
    return ChatThreadModel(
      id: id ?? this.id,
      peerId: peerId ?? this.peerId,
      peerName: peerName ?? this.peerName,
      peerBloodGroup: peerBloodGroup ?? this.peerBloodGroup,
      peerRoleLabel: peerRoleLabel ?? this.peerRoleLabel,
      peerPhone: peerPhone ?? this.peerPhone,
      isPhoneMasked: isPhoneMasked ?? this.isPhoneMasked,
      requestId: requestId ?? this.requestId,
      messages: messages ?? this.messages,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
