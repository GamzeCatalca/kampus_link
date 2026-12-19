
import 'package:flutter/material.dart';

import '../services/chat_service.dart';

class ChatScreen extends StatefulWidget {
  final String? authToken;
  final int? currentUserId;

  const ChatScreen({
    super.key,
    required this.authToken,
    required this.currentUserId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const Color _primaryColor = Color(0xFF545D96);
  static const Color _backgroundColor = Color(0xFFF5F3FC);

  List<Map<String, dynamic>> _conversations = [];
  bool _isLoading = true;
  String? _errorMessage;

  String get _token => widget.authToken ?? '';

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    if (_token.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Oturum bilgisi bulunamadı. Lütfen tekrar giriş yapın.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final conversations = await ChatService.fetchConversations(
        token: _token,
      );

      if (!mounted) return;

      setState(() {
        _conversations = conversations;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _startNewConversation() async {
    final student = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => _StudentSearchPage(token: _token),
      ),
    );

    if (student == null || !mounted) return;

    try {
      final conversation = await ChatService.createConversation(
        studentId: student['id'] as int,
        token: _token,
      );

      if (!mounted) return;

      await _openConversation(conversation);
      await _loadConversations();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sohbet başlatılamadı: $e')),
      );
    }
  }

  Future<void> _openConversation(
    Map<String, dynamic> conversation,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatConversationScreen(
          token: _token,
          conversation: conversation,
          currentUserId: widget.currentUserId,
        ),
      ),
    );

    if (mounted) {
      _loadConversations();
    }
  }

  String _studentName(dynamic user) {
    if (user is! Map) return 'Öğrenci';

    final firstName = (user['first_name'] ?? '').toString().trim();
    final lastName = (user['last_name'] ?? '').toString().trim();
    final fullName = '$firstName $lastName'.trim();

    if (fullName.isNotEmpty) return fullName;

    final username = (user['username'] ?? '').toString();
    return username.isNotEmpty ? username : 'Öğrenci';
  }

  String _lastMessage(Map<String, dynamic> conversation) {
    final message = conversation['last_message'];

    if (message is Map) {
      return (message['content'] ?? '').toString();
    }

    return 'Henüz mesaj yok';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _backgroundColor,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Konuşmaların',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Yenile',
                  onPressed: _loadConversations,
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: 'Yeni sohbet',
                  onPressed: _startNewConversation,
                  icon: const Icon(
                    Icons.edit_square,
                    color: _primaryColor,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildConversationList(),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 42),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadConversations,
                child: const Text('Tekrar dene'),
              ),
            ],
          ),
        ),
      );
    }

    if (_conversations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.forum_outlined,
                size: 56,
                color: _primaryColor,
              ),
              const SizedBox(height: 12),
              const Text(
                'Henüz bir konuşman yok.',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Yeni sohbet başlatarak diğer öğrencilerle mesajlaşabilirsin.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _startNewConversation,
                icon: const Icon(Icons.add),
                label: const Text('Yeni sohbet'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadConversations,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
        itemCount: _conversations.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final conversation = _conversations[index];
          final otherUser = conversation['other_user'];
          final unreadCount =
              int.tryParse('${conversation['unread_count'] ?? 0}') ?? 0;

          return ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            leading: CircleAvatar(
              backgroundColor: _primaryColor.withValues(alpha: 0.12),
              child: const Icon(
                Icons.person,
                color: _primaryColor,
              ),
            ),
            title: Text(
              _studentName(otherUser),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              _lastMessage(conversation),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: unreadCount > 0
                ? CircleAvatar(
                    radius: 12,
                    backgroundColor: _primaryColor,
                    child: Text(
                      '$unreadCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                      ),
                    ),
                  )
                : const Icon(Icons.chevron_right),
            onTap: () => _openConversation(conversation),
          );
        },
      ),
    );
  }
}

class _StudentSearchPage extends StatefulWidget {
  final String token;

  const _StudentSearchPage({required this.token});

  @override
  State<_StudentSearchPage> createState() => _StudentSearchPageState();
}

class _StudentSearchPageState extends State<_StudentSearchPage> {
  final TextEditingController _controller = TextEditingController();

  List<Map<String, dynamic>> _students = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _searchStudents() async {
    final query = _controller.text.trim();

    if (query.isEmpty) {
      setState(() {
        _students = [];
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final students = await ChatService.searchStudents(
        query: query,
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _students = students;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  String _studentName(Map<String, dynamic> student) {
    final firstName = (student['first_name'] ?? '').toString().trim();
    final lastName = (student['last_name'] ?? '').toString().trim();
    final fullName = '$firstName $lastName'.trim();

    if (fullName.isNotEmpty) return fullName;

    final username = (student['username'] ?? '').toString();
    return username.isNotEmpty ? username : 'Öğrenci';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yeni sohbet'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchStudents(),
              decoration: InputDecoration(
                hintText: 'Öğrenci adı veya kullanıcı adı',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: _searchStudents,
                  icon: const Icon(Icons.arrow_forward),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_errorMessage!),
            ),
          Expanded(
            child: _students.isEmpty
                ? Center(
                    child: Text(
                      _isLoading
                          ? ''
                          : 'Öğrenci aramak için bir isim yaz.',
                    ),
                  )
                : ListView.separated(
                    itemCount: _students.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final student = _students[index];

                      return ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person_outline),
                        ),
                        title: Text(_studentName(student)),
                        subtitle: Text(
                          (student['university_name'] ?? '')
                              .toString(),
                        ),
                        trailing: const Icon(Icons.message_outlined),
                        onTap: () => Navigator.pop(context, student),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class ChatConversationScreen extends StatefulWidget {
  final String token;
  final Map<String, dynamic> conversation;
  final int? currentUserId;

  const ChatConversationScreen({
    super.key,
    required this.token,
    required this.conversation,
    required this.currentUserId,
  });

  @override
  State<ChatConversationScreen> createState() =>
      _ChatConversationScreenState();
}

class _ChatConversationScreenState
    extends State<ChatConversationScreen> {
  static const Color _primaryColor = Color(0xFF545D96);

  final TextEditingController _messageController =
      TextEditingController();

  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _errorMessage;

  int get _conversationId =>
      int.parse('${widget.conversation['id']}');

  String _otherStudentName() {
    final user = widget.conversation['other_user'];

    if (user is! Map) return 'Mesajlaşma';

    final firstName = (user['first_name'] ?? '').toString().trim();
    final lastName = (user['last_name'] ?? '').toString().trim();
    final fullName = '$firstName $lastName'.trim();

    if (fullName.isNotEmpty) return fullName;

    final username = (user['username'] ?? '').toString();
    return username.isNotEmpty ? username : 'Mesajlaşma';
  }

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final messages = await ChatService.fetchMessages(
        conversationId: _conversationId,
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _messages = messages;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();

    if (content.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      final message = await ChatService.sendMessage(
        conversationId: _conversationId,
        content: content,
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _messages.add(message);
        _messageController.clear();
        _isSending = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSending = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Mesaj gönderilemedi: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_otherStudentName()),
      ),
      body: Column(
        children: [
          Expanded(
            child: _buildMessages(),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 5000,
                      decoration: InputDecoration(
                        hintText: 'Mesajını yaz...',
                        counterText: '',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isSending ? null : _sendMessage,
                    icon: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send),
                    style: IconButton.styleFrom(
                      backgroundColor: _primaryColor,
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

  Widget _buildMessages() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_errorMessage!),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loadMessages,
              child: const Text('Tekrar dene'),
            ),
          ],
        ),
      );
    }

    if (_messages.isEmpty) {
      return const Center(
        child: Text('Henüz mesaj yok. İlk mesajı sen gönder!'),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadMessages,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _messages.length,
        itemBuilder: (context, index) {
          final message = _messages[index];
          final senderId = int.tryParse('${message['sender']}');
          final isMine = widget.currentUserId != null &&
              senderId == widget.currentUserId;

          return Align(
            alignment: isMine
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: isMine
                    ? _primaryColor
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                (message['content'] ?? '').toString(),
                style: TextStyle(
                  color: isMine ? Colors.white : Colors.black87,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
