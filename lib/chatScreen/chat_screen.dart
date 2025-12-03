import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:safyrr/homepage.dart';

class ChatScreen extends StatefulWidget {
  final String adminId; // Your UID
  final String userId;

  const ChatScreen({super.key, required this.adminId, required this.userId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _showEmojiPicker = false;
  String get chatRoomId =>
      widget.adminId.compareTo(widget.userId) < 0
          ? '${widget.adminId}_${widget.userId}'
          : '${widget.userId}_${widget.adminId}';

  void sendMessage({String? imageUrl}) async {
    final text = _messageController.text.trim();
    if (text.isEmpty && imageUrl == null) return;

    final messageData = {
      'senderId': widget.adminId,
      'receiverId': widget.userId,
      'text': imageUrl ?? text,
      'type': imageUrl != null ? 'image' : 'text',
      'timestamp': FieldValue.serverTimestamp(),
    };

    final roomRef = FirebaseFirestore.instance
        .collection('chatRooms')
        .doc(chatRoomId);

    await roomRef.set({
      'participants': [widget.adminId, widget.userId],
      'lastMessage': imageUrl ?? text,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await roomRef.collection('messages').add(messageData);

    _messageController.clear();
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      // You would normally upload the image to Firebase Storage here.
      // For this mock, we'll use the file path directly (not recommended for real apps).
      sendMessage(imageUrl: picked.path); // Replace with uploaded image URL
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
  leading: IconButton(
    icon: const Icon(Icons.home),
    onPressed: () {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
        (Route<dynamic> route) => false,
      );
    },
  ),
  title: Row(
    children: [
      const CircleAvatar(
        backgroundImage: AssetImage('assets/safyrr2.png'),
        radius: 18,
      ),
      const SizedBox(width: 10),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("ADMIN", style: TextStyle(fontSize: 16)),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 4),
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
              const Text(
                "Online",
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  backgroundColor: const Color(0xff24675B),
),

      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chatRooms')
                  .doc(chatRoomId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final messages = snapshot.data!.docs;
                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index];
                    final isMe = data['senderId'] == widget.adminId;
                    final isImage = data['type'] == 'image';

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.green[100] : Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: isImage
                            ? Image.file(File(data['text']), width: 200)
                            : Text(data['text']),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.emoji_emotions),
                onPressed: () {
                  setState(() => _showEmojiPicker = !_showEmojiPicker);
                },
              ),
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(hintText: "Type a message"),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.image),
                onPressed: pickImage,
              ),
              IconButton(
                icon: const Icon(Icons.send),
                onPressed: () => sendMessage(),
              ),
            ],
          ),
          if (_showEmojiPicker)
            SizedBox(
              height: 250,
              child: EmojiPicker(
                onEmojiSelected: (category, emoji) {
                  _messageController.text += emoji.emoji;
                },
                config: const Config(
                  
                ),
              ),
            ),
        ],
      ),
    );
  }
}
