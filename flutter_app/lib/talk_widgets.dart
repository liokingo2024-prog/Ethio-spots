part of 'main.dart';

class _TalkTile extends StatelessWidget {
  final Directory d;
  final Talk talk;
  final bool selected;
  final VoidCallback? onTap;
  const _TalkTile({
    required this.d,
    required this.talk,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stamp = _talkStamp(talk.updatedAt);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: .1)
            : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected
                ? scheme.primary.withValues(alpha: .45)
                : scheme.outlineVariant.withValues(alpha: .35),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap ?? () => open(context, TalkPage(d, talk)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                _TalkAvatar(d: d, talk: talk, radius: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _talkTitle(d, talk),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: strong.copyWith(fontSize: 15.5),
                            ),
                          ),
                          if (stamp.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(
                              stamp,
                              style: strong.copyWith(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                fontVariations: const [
                                  FontVariation('wght', 500),
                                ],
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _talkPreview(d, talk),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.35,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TalkAvatar extends StatelessWidget {
  final Directory d;
  final Talk talk;
  final double radius;
  const _TalkAvatar({required this.d, required this.talk, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    if (_talkOwner(d, talk)) {
      final name = talk.customerName.trim().isEmpty
          ? _talkTitle(d, talk)
          : talk.customerName.trim();
      final letter = name.isEmpty ? '?' : name.characters.first.toUpperCase();
      return CircleAvatar(
        radius: radius,
        backgroundColor: gold,
        child: Text(
          letter,
          style: display(radius * .8).copyWith(color: const Color(0xff143b2e)),
        ),
      );
    }
    final listing = d.listingFor(talk.listingId);
    final IconData icon;
    if (listing == null) {
      icon = Icons.storefront_rounded;
    } else if (listing.isService) {
      icon = _serviceIcons[listing.category] ?? Icons.home_repair_service_outlined;
    } else {
      final index = categories.indexOf(listing.category);
      icon = index < 0 ? Icons.storefront_rounded : categoryIcons[index];
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: pine,
      child: Icon(icon, color: gold, size: radius * 1.05),
    );
  }
}

class _TalkNotice {
  const _TalkNotice();
}

class _TalkBubble extends StatelessWidget {
  final bool mine;
  final TalkMessage message;
  const _TalkBubble({required this.mine, required this.message});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = mine ? scheme.onPrimary : scheme.onSurface;
    final clock = _talkClock(message.at);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: math.min(520.0, MediaQuery.sizeOf(context).width * .8),
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(14, 9, 12, 7),
        decoration: BoxDecoration(
          color: mine ? scheme.primary : scheme.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(mine ? 20 : 5),
            bottomRight: Radius.circular(mine ? 5 : 20),
          ),
          border: mine
              ? null
              : Border.all(
                  color: scheme.outlineVariant.withValues(alpha: .4),
                ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xff0b2a20).withValues(
                alpha: mine ? .12 : .05,
              ),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: SelectableText(
                message.body,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.35,
                  color: foreground,
                ),
              ),
            ),
            if (clock.isNotEmpty) ...[
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 1),
                child: Text(
                  clock,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: mine
                        ? foreground.withValues(alpha: .72)
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
