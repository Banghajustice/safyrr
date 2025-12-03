class Message {
  final String text;
  final bool isUser; // true for user, false for the bot

  Message({required this.text, required this.isUser});
}