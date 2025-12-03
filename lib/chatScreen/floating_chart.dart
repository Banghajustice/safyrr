import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class FloatingChat extends StatefulWidget {
  const FloatingChat({super.key});

  @override
  State<FloatingChat> createState() => _FloatingChatState();
}

class _FloatingChatState extends State<FloatingChat>
    with SingleTickerProviderStateMixin {
  bool _isChatOpen = false;
  late AnimationController _controller;
  late Animation<double> _animation;
  final double _chatHeight = 500; // Height of WebView when opened

  late final WebViewController _webViewController;

  @override
  void initState() {
    super.initState();

    // Animation setup
    _controller =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _animation = Tween<double>(begin: 0, end: _chatHeight).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    // WebViewController setup
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(
          'https://www.chatbase.co/embed?agent=6Zkq6LbidaaH3Jvaf8f2_'));
  }

  void _toggleChat() {
    setState(() {
      _isChatOpen = !_isChatOpen;
      if (_isChatOpen) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Sliding WebView
        Positioned(
          bottom: 0,
          right: 16,
          child: AnimatedBuilder(
            animation: _animation,
            builder: (_, __) {
              return Container(
                width: MediaQuery.of(context).size.width * 0.9,
                height: _animation.value,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black26, blurRadius: 10, spreadRadius: 1)
                  ],
                ),
                child: _animation.value > 50
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: WebViewWidget(controller: _webViewController),
                      )
                    : const SizedBox.shrink(),
              );
            },
          ),
        ),

        // Floating Chat Bubble
        Positioned(
          bottom: 16,
          right: 16,
          child: FloatingActionButton(
            onPressed: _toggleChat,
            child: Icon(_isChatOpen ? Icons.close : Icons.chat),
          ),
        ),
      ],
    );
  }
}
