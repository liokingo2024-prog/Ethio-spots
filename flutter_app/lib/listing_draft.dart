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

  Map<String, Object> toStorageJson() => {
    if (name.isNotEmpty) 'name': name,
    if (area.isNotEmpty) 'area': area,
    if (description.isNotEmpty) 'description': description,
    if (phone.isNotEmpty) 'phone': phone,
    if (category.isNotEmpty) 'category': category,
    if (payments != null) 'payments': payments!,
  };

  static ListingDraft fromStorage(Map<String, dynamic> json) {
    String text(String key) {
      final value = json[key];
      return value is String ? value : '';
    }

    final payments = json['payments'];
    return ListingDraft(
      name: text('name'),
      area: text('area'),
      description: text('description'),
      phone: text('phone'),
      category: text('category'),
      payments: payments is List
          ? payments.whereType<String>().toList()
          : null,
    );
  }

  ListingDraft withSuggestions(    Map<String, dynamic> result,
    String notes, {
    bool allowPartial = false,
  }) {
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
    if (allowPartial &&
        ((type.isNotEmpty && !categories.contains(type)) ||
            (methods is List && !methods.every(paymentOptions.contains)) ||
            (local.isNotEmpty && !known))) {
      throw AiError.invalid;
    }
    if (title.isEmpty &&
        address.isEmpty &&
        about.isEmpty &&
        !categories.contains(type) &&
        !(allowPartial && (known || methods is List))) {
      throw AiError.invalid;
    }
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
