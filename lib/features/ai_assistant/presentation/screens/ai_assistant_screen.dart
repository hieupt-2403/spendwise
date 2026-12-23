import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/layout/responsive_breakpoints.dart';
import '../widgets/ai_chat_tab.dart';
import '../widgets/ai_insights_tab.dart';
import '../widgets/nlp_quick_entry_tab.dart';

/// Các tab chức năng của Trợ lý AI (`003-ai-nlp-assistant`).
enum AiAssistantTab {
  nlp('nlp', 0),
  chat('chat', 1),
  insights('insights', 2);

  const AiAssistantTab(this.queryValue, this.tabIndex);

  final String queryValue;
  final int tabIndex;

  static AiAssistantTab fromQuery(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'chat' => AiAssistantTab.chat,
      'insights' => AiAssistantTab.insights,
      _ => AiAssistantTab.nlp,
    };
  }
}

/// Màn hình chính Trợ lý AI gồm 3 tab: Nhập nhanh, Hỏi đáp, Phân tích.
class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({
    super.key,
    this.initialTab = AiAssistantTab.nlp,
  });

  final AiAssistantTab initialTab;

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.tabIndex,
    );
  }

  @override
  void didUpdateWidget(covariant AiAssistantScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab &&
        _tabController.index != widget.initialTab.tabIndex) {
      _tabController.animateTo(widget.initialTab.tabIndex);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trợ lý AI'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.bolt_rounded),
              text: 'Nhập nhanh',
            ),
            Tab(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              text: 'Hỏi đáp',
            ),
            Tab(
              icon: Icon(Icons.insights_rounded),
              text: 'Phân tích',
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ResponsiveBreakpoints.maxContentWidth,
          ),
          child: TabBarView(
            controller: _tabController,
            children: const [
              NlpQuickEntryTab(),
              AiChatTab(),
              AiInsightsTab(),
            ],
          ),
        ),
      ),
    );
  }
}
