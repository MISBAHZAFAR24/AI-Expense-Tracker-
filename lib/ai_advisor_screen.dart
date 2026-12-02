import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'main.dart';
import 'api_service.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class AiAdvisorScreen extends StatefulWidget {
  const AiAdvisorScreen({super.key});

  @override
  State<AiAdvisorScreen> createState() => _AiAdvisorScreenState();
}

class _AiAdvisorScreenState extends State<AiAdvisorScreen> {
  bool _isInitialLoading = true;
  bool _isAiThinking = false;
  Map<String, dynamic>? _aiData;
  final List<ChatMessage> _messages = [];
  final TextEditingController _questionController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<String> _quickPrompts = [
    "🔮 Predict my next month expenses",
    "📊 Run AI Financial Audit",
    "💸 Find my active subscriptions",
    "⌛ Impulse buying cool-off helper",
    "💡 How to get max cashback & rewards?",
    "🎯 Custom 50/30/20 salary budget",
    "🏆 What is my Financial Persona?",
    "📱 Can I buy a phone for ₹15000?",
    "💳 Can I afford a ₹5000 EMI?",
    "📅 What is my safe daily spending limit?",
    "📈 Where should I invest my savings?",
    "🛡️ How much emergency fund do I need?",
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialAdvice();
  }

  @override
  void dispose() {
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadInitialAdvice() async {
    setState(() => _isInitialLoading = true);
    try {
      final response = await ApiService.getAIAdvice();
      if (response['status'] == 'success' && response['data'] != null) {
        if (mounted) {
          setState(() {
            _aiData = response['data'];
            final initialAdvice = _aiData?['advice'] ?? "Hello! I am your AI Financial Advisor. Ask me anything about your budget!";
            _messages.clear();
            _messages.add(ChatMessage(text: initialAdvice, isUser: false));
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _messages.clear();
            _messages.add(ChatMessage(
              text: "Hello! I am your FinWise AI Assistant. Ask me any question about your expenses, savings, or budget!",
              isUser: false,
            ));
          });
        }
      }
    } catch (e) {
      debugPrint("AI Advisor Error: $e");
      if (mounted) {
        setState(() {
          _messages.clear();
          _messages.add(ChatMessage(
            text: "Hello! Ask me any question about your budget, expenses, or savings tips!",
            isUser: false,
          ));
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  Future<void> _handleSendMessage([String? textToSend]) async {
    final text = textToSend ?? _questionController.text.trim();
    if (text.isEmpty || _isAiThinking) return;

    _questionController.clear();

    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _isAiThinking = true;
    });

    _scrollToBottom();

    try {
      final response = await ApiService.getAIAdvice(question: text);
      if (response != null && response['status'] == 'success' && response['data'] != null) {
        final advice = response['data']['advice'] ?? "I couldn't generate advice right now. Please try again.";
        if (mounted) {
          setState(() {
            _aiData = response['data'];
            _messages.add(ChatMessage(text: advice, isUser: false));
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _messages.add(ChatMessage(
              text: "Sorry, I couldn't process that. ${response?['message'] ?? 'Please try again.'}",
              isUser: false,
            ));
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(
            text: "Connection error. Please check your internet or try again later.",
            isUser: false,
          ));
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isAiThinking = false);
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.themeMode == ThemeMode.dark || Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark ? const Color(0xFF121212) : const Color(0xFFF3F4F6);
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFF10B981),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.white, size: 22),
            SizedBox(width: 8),
            Text("AI Financial Assistant", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              themeProvider.themeMode == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
              color: Colors.white,
            ),
            onPressed: () {
              themeProvider.toggleTheme();
            },
          ),
        ],
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: _isInitialLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)))
                : ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.only(bottom: 16),
                    children: [
                      _buildSummaryCard(cardBg, isDark),
                      _buildHealthScoreCard(cardBg, textColor, isDark),
                      _buildSmartTipCard(isDark),
                      _buildQuickPromptsBar(cardBg, isDark),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            ..._messages.map((msg) => _buildChatBubble(msg, cardBg, textColor, isDark)),
                            if (_isAiThinking) _buildThinkingBubble(cardBg, isDark),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          _buildQuestionInput(cardBg, isDark),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(Color cardBg, bool isDark) {
    final income = _aiData?['totalIncome'] ?? 0;
    final expense = _aiData?['totalExpense'] ?? 0;
    final balance = _aiData?['balance'] ?? 0;

    final headerBg = isDark ? const Color(0xFF121212) : const Color(0xFF10B981);

    return Container(
      color: headerBg,
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(15),
          border: isDark ? Border.all(color: Colors.white12) : null,
          boxShadow: isDark ? [] : [
            BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 4))
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _statItem("Income", "₹$income", Colors.green, isDark),
            Container(height: 30, width: 1, color: isDark ? Colors.white24 : Colors.grey.shade300),
            _statItem("Expense", "₹$expense", Colors.red, isDark),
            Container(height: 30, width: 1, color: isDark ? Colors.white24 : Colors.grey.shade300),
            _statItem("Balance", "₹$balance", const Color(0xFF10B981), isDark),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String label, String value, Color color, bool isDark) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: 11, color: isDark ? Colors.grey.shade400 : Colors.grey)),
      ],
    );
  }

  Widget _buildHealthScoreCard(Color cardBg, Color textColor, bool isDark) {
    final healthScore = (_aiData?['healthScore'] ?? 100) as int;
    final riskLevel = (_aiData?['riskLevel'] ?? "EXCELLENT").toString();
    final warning = (_aiData?['topWarning'] ?? "").toString();
    final persona = (_aiData?['financialPersona'] ?? "⚖️ Balanced Budgeter").toString();

    Color scoreColor = Colors.green;
    if (healthScore < 40) {
      scoreColor = Colors.red;
    } else if (healthScore < 70) {
      scoreColor = Colors.orange;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scoreColor.withValues(alpha: isDark ? 0.5 : 0.3)),
        boxShadow: isDark ? [] : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.shield_outlined, size: 14, color: scoreColor),
                    const SizedBox(width: 4),
                    Text(
                      "AI Score: $healthScore/100 ($riskLevel)",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  persona,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),
          if (warning.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              warning,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: textColor),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSmartTipCard(bool isDark) {
    final tip = (_aiData?['smartTip'] ?? "").toString();
    if (tip.isEmpty) return const SizedBox();

    final bgColor = isDark ? const Color(0xFF3B2F00) : const Color(0xFFFEF3C7);
    final borderColor = isDark ? const Color(0xFFF59E0B) : const Color(0xFFF59E0B).withValues(alpha: 0.4);
    final textColor = isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb_outline, color: Color(0xFFF59E0B), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tip,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: textColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPromptsBar(Color cardBg, bool isDark) {
    return Container(
      height: 48,
      margin: const EdgeInsets.only(top: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _quickPrompts.length,
        itemBuilder: (context, index) {
          final prompt = _quickPrompts[index];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              backgroundColor: cardBg,
              side: const BorderSide(color: Color(0xFF10B981), width: 1),
              label: Text(prompt, style: const TextStyle(fontSize: 12, color: Color(0xFF10B981))),
              onPressed: () => _handleSendMessage(prompt),
            ),
          );
        },
      ),
    );
  }

  Widget _buildChatBubble(ChatMessage message, Color cardBg, Color textColor, bool isDark) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF10B981) : cardBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: (!isUser && isDark) ? Border.all(color: Colors.white12) : null,
          boxShadow: isDark ? [] : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 5,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser)
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.smart_toy, size: 16, color: Color(0xFF10B981)),
                    SizedBox(width: 4),
                    Text("FinWise AI", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF10B981))),
                  ],
                ),
              ),
            SelectableText(
              message.text,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: isUser ? Colors.white : textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThinkingBubble(Color cardBg, bool isDark) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: isDark ? Border.all(color: Colors.white12) : null,
          boxShadow: isDark ? [] : [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 5)
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF10B981)),
            ),
            const SizedBox(width: 10),
            Text("FinWise AI is analyzing...", style: TextStyle(fontSize: 13, color: isDark ? Colors.grey.shade400 : Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionInput(Color cardBg, bool isDark) {
    final inputBg = isDark ? const Color(0xFF121212) : const Color(0xFFF3F4F6);
    final inputTextColor = isDark ? Colors.white : Colors.black;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        boxShadow: isDark ? [] : [
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, -3))
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _questionController,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _handleSendMessage(),
                style: TextStyle(color: inputTextColor, fontSize: 14, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  hintText: "Ask AI (e.g. Can I afford a phone?)",
                  hintStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 13),
                  filled: true,
                  fillColor: inputBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: isDark ? const BorderSide(color: Colors.white12) : BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: const Color(0xFF10B981),
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                onPressed: () => _handleSendMessage(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
