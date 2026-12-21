part of 'main.dart';

class _ThinkingDots extends StatefulWidget {
  const _ThinkingDots();

  @override
  State<_ThinkingDots> createState() => _ThinkingDotsState();
}

class _ThinkingDotsState extends State<_ThinkingDots>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    duration: const Duration(milliseconds: 1200),
    vsync: this,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.stop();
    } else if (!controller.isAnimating) {
      controller.repeat();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final lift = still
              ? 0.0
              : math.max(
                  0.0,
                  math.sin((controller.value - i * .14) * 2 * math.pi),
                );
          return Transform.translate(
            offset: Offset(0, -4 * lift),
            child: Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: still ? 1 : .4 + .6 * lift),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ThinkingPanel extends StatelessWidget {
  final List<ToolActivity> activity;
  const _ThinkingPanel(this.activity);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Panel(
        Column(
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 16,
                  backgroundColor: pine,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 17,
                    color: gold,
                  ),
                ),
                gutter,
                Flexible(
                  child: Text(
                    activity.isEmpty ? 'Thinking' : 'Preparing a reply',
                    style: strong.copyWith(color: scheme.primary, fontSize: 16),
                  ),
                ),
                gutter,
                const _ThinkingDots(),
              ],
            ),
            if (activity.isNotEmpty) ...[
              const Divider(height: 24),
              for (final step in activity.skip(
                math.max(0, activity.length - 3),
              ))
                _ActivityRow(step),
            ],
          ],
        ),
      ),
    );
  }
}

class _ToolHistory extends StatefulWidget {
  final List<ToolActivity> steps;
  const _ToolHistory(this.steps, {super.key});

  @override
  State<_ToolHistory> createState() => _ToolHistoryState();
}

class _ToolHistoryState extends State<_ToolHistory> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final count = widget.steps.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          expanded: expanded,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              backgroundColor: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: .07),
            ),
            onPressed: () => setState(() => expanded = !expanded),
            icon: const Icon(Icons.account_tree_outlined, size: 16),
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(count == 1 ? '1 tool call' : '$count tool calls'),
                ),
                const SizedBox(width: 4),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
        if (expanded) ...[
          for (final step in widget.steps) _ActivityRow(step),
          const Divider(height: 20),
        ],
        const SizedBox(height: 4),
      ],
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final ToolActivity step;
  const _ActivityRow(this.step);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = step.count;
    final shops = count == 1 ? '1 shop' : '$count shops';
    final (icon, title, result) = switch (step.name) {
      'search_shops' => (Icons.search, 'Shop search', shops),
      'find_nearby_shops' => (Icons.near_me_outlined, 'Nearby search', shops),
      'compare_shops' => (Icons.compare_arrows, 'Comparison', shops),
      'get_shop_details' => (
        Icons.storefront_outlined,
        'Shop details',
        'Checked',
      ),
      'get_shop_reviews' => (
        Icons.reviews_outlined,
        'Reviews',
        count == 0 ? 'None found' : '$count found',
      ),
      'get_directions' => (
        Icons.directions_outlined,
        'Directions link',
        'Ready',
      ),
      'create_shop' => (Icons.add_business_outlined, 'New listing', 'Drafted'),
      'update_shop' => (Icons.edit_outlined, 'Listing changes', 'Drafted'),
      'reply_to_review' => (Icons.reply, 'Review reply', 'Drafted'),
      _ => (Icons.build_outlined, 'Tool', 'Done'),
    };
    final status = step.needsPin
        ? 'Needs a pin'
        : step.failed
        ? 'Unavailable'
        : result;
    final color = step.failed ? scheme.onSurfaceVariant : scheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          gutter,
          Expanded(child: Text(title, style: strong.copyWith(fontSize: 13))),
          gutter,
          Expanded(
            child: Text(
              status,
              textAlign: TextAlign.end,
              style: strong.copyWith(color: color, fontSize: 13),
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            step.failed ? Icons.info_outline : Icons.check_rounded,
            size: 16,
            color: color,
          ),
        ],
      ),
    );
  }
}
