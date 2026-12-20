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

  ListingDraft withSuggestions(Map<String, dynamic> result, String notes) {
    String field(String key, int limit) {
      final value = result[key];
      if (value == null) return '';
      if (value is! String || value.length > limit) throw AiError.invalid;
      return value.trim();
    }

    final title = field('name', 120);
    final address = field('area', 250);
    final about = field('description', 1200);
    final type = field('category', 80);
    if (title.isEmpty &&
        address.isEmpty &&
        about.isEmpty &&
        !categories.contains(type)) {
      throw AiError.invalid;
    }

    // Reject invented numbers even if they match the local phone format.
    final local = field('phone', 32)
        .replaceAll(RegExp(r'[ ()-]'), '')
        .replaceFirst(RegExp(r'^(?:\+?251|0)'), '');
    final known =
        RegExp(r'^[79]\d{8}$').hasMatch(local) &&
        RegExp(
          '(?:^|[^0-9])(?:251|0)?$local(?![0-9])',
        ).hasMatch(notes.replaceAll(RegExp(r'[ ()-]'), ''));
    final methods = result['payments'];
    if (methods != null && methods is! List) throw AiError.invalid;
    return ListingDraft(
      name: name.isEmpty ? title : name,
      description: description.isEmpty ? about : description,
      area: area.isEmpty ? address : area,
      category: category.isEmpty && categories.contains(type) ? type : category,
      phone: phone.isEmpty && known ? local : phone,
      payments:
          payments ??
          (methods is List
              ? paymentOptions.where(methods.contains).toList()
              : null),
    );
  }
}
