part of 'directory.dart';

/// An editable proposal. Only the shop form can save it.
class ListingDraft {
  final String name, area, description, phone, category;
  final List<String>? payments;

  const ListingDraft({
    this.name = '',
    this.area = '',
    this.description = '',
    this.phone = '',
    this.category = '',
    this.payments,
  });

  // Extract fields conservatively. Keep a manual value wherever one exists.
  ListingDraft complete(ShopAI ai, String notes) {
    final number = RegExp(
      r'(?:^|\s|,)(?:call|phone|tel|contact)?\s*:?\s*(?:\+?251|0)?[ -]*([79](?:[ -]?\d){8})\b',
      caseSensitive: false,
    );
    final digits = number.firstMatch(notes)?[1]?.replaceAll(RegExp(r'\D'), '');
    final text = notes.replaceAll(number, '');
    final methods = <String>{};
    var paymentMentioned = false;
    final phrases = <String>[];
    for (final part in text.split(RegExp(r'[.!?;\n]+'))) {
      final clean = part.trim();
      if (clean.isEmpty) continue;
      final words = _normalize(clean);
      final mentioned = paymentOptions.where(
        (p) => _contains(words, _normalize(p)),
      );
      if (mentioned.isNotEmpty) {
        paymentMentioned = true;
        // Leave ambiguous or negated payment statements for manual review.
        if (!RegExp(
          r'\b(no|not|never|don t|cannot|except|without)\b',
        ).hasMatch(words)) {
          methods.addAll(mentioned);
        }
        final paymentStart = RegExp(
          r'(?:^|,?\s+)(?:(?:we\s+)?(?:accepts?|takes?|payments?)\b|(?:no\s+)?(?:cash|tele[ -]?birr|cbe[ -]?birr|m[ -]?pesa)\b)',
          caseSensitive: false,
        ).firstMatch(clean);
        if (paymentStart != null && paymentStart.start > 0) {
          final before = clean.substring(0, paymentStart.start);
          if (_normalize(before) != 'we') phrases.add(before);
        }
      } else {
        phrases.add(clean);
      }
    }

    var title = '';
    var location = '';
    if (phrases.isNotEmpty) {
      // "Blue Nile in Bole, serving fresh bread" or "Blue Nile in Bole. …"
      final intro = RegExp(
        r'^(.{1,80}?)\s+(?:in|near|at)\s+([^,]+?)(?:,\s*|\s+(?=serves?|serving|offers?|offering|sells?|selling)|$)(.*)$',
        caseSensitive: false,
      ).firstMatch(phrases.first);
      if (intro != null) {
        title = intro[1]!.trim();
        location = intro[2]!.trim();
        phrases.removeAt(0);
        if (intro[3]!.isNotEmpty) phrases.insert(0, intro[3]!);
      }
    }
    final shopName = name.isEmpty ? title : name;
    final areaName = area.isEmpty ? location : area;
    final verb = RegExp(
      r'^(?:we\s+)?(serves?|serving|offers?|offering|sells?|selling)\s+',
      caseSensitive: false,
    );
    final action = verb
        .firstMatch(phrases.firstOrNull ?? '')?[1]
        ?.toLowerCase();
    final offer = phrases.join('. ').trim().replaceFirst(verb, '');
    final details = description.isEmpty ? offer : description;
    final type = ai.categoryFor(details) ?? ai.categoryFor(shopName);
    var about = description;
    if (about.isEmpty && offer.isNotEmpty) {
      final first = offer[0].toUpperCase() + offer.substring(1);
      if (shopName.isNotEmpty && action != null) {
        final verb = action.startsWith('serv')
            ? 'serves'
            : action.startsWith('sell')
            ? 'sells'
            : 'offers';
        about = '$shopName $verb $offer.';
      } else {
        about = '$first.';
      }
    }
    return ListingDraft(
      name: shopName,
      area: areaName,
      description: about,
      phone: phone.isEmpty ? digits ?? '' : phone,
      category: category.isEmpty ? type ?? '' : category,
      payments: payments ?? (paymentMentioned ? methods.toList() : null),
    );
  }
}
