part of 'directory.dart';

/// A store belongs to exactly one auth session. Access rules also run in SQL.
class SupabaseStore {
  SupabaseStore(this.client) : userId = client.auth.currentUser?.id;
  final SupabaseClient client;
  final String? userId;

  String get uid {
    if (userId == null || client.auth.currentUser?.id != userId) {
      throw StateError('Account changed');
    }
    return userId!;
  }

  static String? photoUrl(String value) {
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !value.startsWith('https://') ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        value.length > 2048 ||
        value.contains(RegExp(r'\s'))) {
      throw const FormatException('Use an external HTTPS photo URL.');
    }
    return value;
  }

  static Map<String, dynamic> listingRow(Spot s) => {
    'name': s.name,
    'category': s.category,
    'area': s.area,
    'about': s.about,
    'live': s.live,
    'listing_type': s.listingType,
    'service_mode': s.serviceMode,
    'service_areas': s.serviceAreas,
    'price_type': s.priceType,
    'price_min': s.priceMin,
    'price_max': s.priceMax,
    'is_emergency': s.isEmergency,
    'phone': s.phone,
    'telegram': s.telegram,
    'whatsapp': s.whatsapp,
    'landmark': s.landmark,
    'hours': s.hours,
    'payments': s.payments,
    'menu': [for (final item in s.menu) item.toJson()],
    'photo_url': photoUrl(s.image),
    'latitude': s.pin?.latitude,
    'longitude': s.pin?.longitude,
  };

  static Spot listing(Map<String, dynamic> row, String user) {
    final category = row['category'] as String;
    return Spot(
      row['id'],
      row['name'],
      category,
      row['area'],
      row['about'],
      switch (category) {
        'Coffee' => 0,
        'Culture' => 1,
        'Dining' => 2,
        'Shopping' => 3,
        _ => -1,
      },
      owned: row['owner_id'] == user,
      live: row['live'],
      listingType: row['listing_type'],
      serviceMode: row['service_mode'],
      serviceAreas: List<String>.from(row['service_areas']),
      priceType: row['price_type'],
      priceMin: row['price_min'],
      priceMax: row['price_max'],
      isEmergency: row['is_emergency'],
      phone: row['phone'],
      telegram: row['telegram'],
      whatsapp: row['whatsapp'],
      landmark: row['landmark'],
      hours: List<String>.from(row['hours']),
      payments: List<String>.from(row['payments']),
      image: row['photo_url'] ?? '',
      latitude: (row['latitude'] as num?)?.toDouble(),
      longitude: (row['longitude'] as num?)?.toDouble(),
      menu: [
        for (final item in row['menu'])
          if (item is Map && item['name'] is String && item['price'] is num)
            ListingItem(item['name'], item['price']),
      ],
    );
  }

  static const _talkColumns =
      'id,listing_id,customer_id,listing_name,customer_name,created_at';
  static const _talkMessageColumns = 'id,talk_id,sender_id,body,created_at';

  static TalkMessage talkMessage(Map<String, dynamic> row) => TalkMessage(
    id: row['id'] as String,
    senderId: row['sender_id'] as String,
    body: row['body'] as String,
    at: DateTime.parse('${row['created_at']}').millisecondsSinceEpoch,
  );

  static Talk talk(Map<String, dynamic> row, List<TalkMessage> messages) => Talk(
    id: row['id'] as String,
    listingId: row['listing_id'] as String,
    customerId: row['customer_id'] as String,
    listingName: row['listing_name'] as String? ?? '',
    customerName: row['customer_name'] as String? ?? '',
    createdAt: DateTime.parse('${row['created_at']}').millisecondsSinceEpoch,
    messages: messages,
  );

  static List<Talk> talkList(
    List<Map<String, dynamic>> rows,
    List<Map<String, dynamic>> messages,
  ) {
    final threads = <String, List<TalkMessage>>{};
    for (final row in messages) {
      final talkId = row['talk_id'];
      if (talkId is! String) continue;
      (threads[talkId] ??= []).add(talkMessage(row));
    }
    return [
      for (final row in rows)
        talk(row, threads[row['id']] ?? const <TalkMessage>[]),
    ];
  }

  Future<List<Map<String, dynamic>>> _pages(
    Future<List<Map<String, dynamic>>> Function(int, int) fetch,
  ) async {
    final rows = <Map<String, dynamic>>[];
    while (true) {
      final page = await fetch(rows.length, rows.length + 499);
      rows.addAll(page);
      if (page.length < 500) return rows;
    }
  }

  Future<void> load(Directory d) async {
    final id = client.auth.currentUser?.id == userId ? userId : null;
    Future<List<Map<String, dynamic>>> emptyRows() async => [];
    Future<Map<String, dynamic>?> profileQuery() async {
      if (id == null) return null;
      var row = await client
          .from('ethio_profiles')
          .select()
          .eq('id', id)
          .maybeSingle();
      if (row == null) {
        final email = client.auth.currentUser?.email ?? '';
        final meta = client.auth.currentUser?.userMetadata?['full_name'];
        final display = meta is String && meta.trim().isNotEmpty
            ? meta.trim()
            : email.split('@').first;
        await client.from('ethio_profiles').upsert({
          'id': id,
          'display_name': display,
          'role': 'customer',
        });
        row = await client
            .from('ethio_profiles')
            .select()
            .eq('id', id)
            .maybeSingle();
      }
      return row;
    }

    Future<(List<Talk>, bool)> fetchTalks() async {
      if (id == null) return (const <Talk>[], false);
      try {
        return (await loadTalks(), false);
      } catch (_) {
        // A missing or failed talks query must not block the directory.
        return (const <Talk>[], true);
      }
    }

    final results = await Future.wait<Object?>([
      profileQuery(),
      _pages(
        (a, b) => client
            .from('ethio_listings')
            .select()
            .order('created_at', ascending: false)
            .order('id')
            .range(a, b),
      ),
      _pages(
        (a, b) => client
            .from('ethio_reviews')
            .select(
              'id,listing_id,author,rating,note,photo_url,created_at,reply',
            )
            .order('created_at', ascending: false)
            .order('id')
            .range(a, b),
      ),
      if (id != null)
        _pages(
          (a, b) => client
              .from('ethio_bookmarks')
              .select('listing_id')
              .order('listing_id')
              .range(a, b),
        )
      else
        emptyRows(),
      if (id != null)
        _pages(
          (a, b) => client
              .rpc<List<Map<String, dynamic>>>('ethio_activity')
              .order('listing_id')
              .range(a, b),
        )
      else
        emptyRows(),
      if (id != null)
        _pages(
          (a, b) => client
              .rpc<List<Map<String, dynamic>>>('ethio_helpful')
              .order('review_id')
              .range(a, b),
        )
      else
        emptyRows(),
      fetchTalks(),
    ]);
    final profile = results[0] as Map<String, dynamic>?;
    final listingRows = results[1]! as List<Map<String, dynamic>>;
    final reviewRows = results[2]! as List<Map<String, dynamic>>;
    final bookmarkRows = results[3]! as List<Map<String, dynamic>>;
    final activityRows = results[4]! as List<Map<String, dynamic>>;
    final voteRows = results[5]! as List<Map<String, dynamic>>;
    final talkResult = results[6]! as (List<Talk>, bool);
    final spots = [
      for (final row in listingRows) listing(row, id ?? ''),
    ];
    final votes = {for (final row in voteRows) row['review_id']: row};
    final reviews = [
      for (final row in reviewRows)
        Review(
          row['listing_id'],
          row['author'],
          row['rating'],
          row['note'],
          id: row['id'],
          reply: row['reply'],
          photo: row['photo_url'] ?? '',
          at: DateTime.parse(row['created_at']).millisecondsSinceEpoch,
          helpful: votes[row['id']]?['voted'] ?? false,
          helpfulCount: votes[row['id']]?['others'] ?? 0,
        ),
    ];
    if (client.auth.currentUser?.id != id) return;
    d.spots = spots;
    d.reviews = reviews;
    if (id != null) {
      d.saved = {
        for (final row in bookmarkRows) row['listing_id'] as String,
      };
      d.views = {for (final row in activityRows) row['listing_id']: row['views']};
      d.saves = {for (final row in activityRows) row['listing_id']: row['saves']};
      d.profile = profile?['display_name'] ?? '';
      d.accountName = profile?['account_name'] ?? '';
      d.accountPhone = profile?['phone'] ?? '';
      d.role = profile?['role'] ?? '';
      d.dark = profile?['dark'] ?? false;
      d.language = profile?['language'] ?? 0;
    }
    d.talks
      ..clear()
      ..addAll(talkResult.$1);
    d.talksFailed = talkResult.$2;
    d._sortTalks();
    d.onboarded = true;
    d.loadChats();
    if (id != null) d.watchTalks();
  }

  Future<List<Talk>> loadTalks() async {
    final rows = await _pages(
      (a, b) => client
          .from('ethio_talks')
          .select(_talkColumns)
          .order('created_at', ascending: false)
          .order('id')
          .range(a, b),
    );
    final messages = await _pages(
      (a, b) => client
          .from('ethio_talk_messages')
          .select(_talkMessageColumns)
          .order('created_at')
          .order('id')
          .range(a, b),
    );
    return talkList(rows, messages);
  }

  Future<List<TalkMessage>> talkMessages(String talkId) async {
    final rows = await _pages(
      (a, b) => client
          .from('ethio_talk_messages')
          .select(_talkMessageColumns)
          .eq('talk_id', talkId)
          .order('created_at')
          .order('id')
          .range(a, b),
    );
    return [for (final row in rows) talkMessage(row)];
  }

  Future<Talk> startTalk(Spot listing, String name) async {
    final me = uid;
    var row = await client
        .from('ethio_talks')
        .select(_talkColumns)
        .eq('listing_id', listing.id)
        .eq('customer_id', me)
        .maybeSingle();
    if (row == null) {
      row = await client
          .from('ethio_talks')
          .insert({
            'listing_id': listing.id,
            'customer_id': me,
            'listing_name': listing.name,
            'customer_name': name,
          })
          .select(_talkColumns)
          .single();
    }
    return talk(row, await talkMessages(row['id'] as String));
  }

  Future<TalkMessage> addTalkMessage(Talk talk, String body) async {
    final me = uid;
    final row = await client
        .from('ethio_talk_messages')
        .insert({'talk_id': talk.id, 'sender_id': me, 'body': body})
        .select(_talkMessageColumns)
        .single();
    return talkMessage(row);
  }

  Future<void> saveProfile(Directory d) async {
    await client.from('ethio_profiles').upsert({
      'id': uid,
      'display_name': d.profile,
      'account_name': d.accountName,
      'phone': d.accountPhone,
      'role': d.role.isEmpty ? 'customer' : d.role,
      'dark': d.dark,
      'language': d.language,
    });
  }

  Future<void> insert(Spot s) async {
    await client.from('ethio_listings').insert({
      'id': s.id,
      'owner_id': uid,
      ...listingRow(s),
    });
  }

  Future<void> update(String id, Map<String, dynamic> fields) async {
    await client
        .from('ethio_listings')
        .update(fields)
        .eq('id', id)
        .eq('owner_id', uid)
        .select('id')
        .single();
  }

  Future<void> delete(Spot s) async {
    await client
        .from('ethio_listings')
        .delete()
        .eq('id', s.id)
        .eq('owner_id', uid)
        .select('id')
        .single();
  }

  Future<void> toggle(
    String table,
    String column,
    String id,
    bool selected,
  ) async {
    final row = {'user_id': uid, column: id};
    if (selected) {
      await client.from(table).insert(row);
    } else {
      await client.from(table).delete().match(row);
    }
  }

  Future<void> review(Review r) async {
    await client.from('ethio_reviews').insert({
      'id': r.id,
      'listing_id': r.spot,
      'author': r.author,
      'rating': r.rating,
      'note': r.note,
      'photo_url': photoUrl(r.photo),
    });
  }

  Future<void> reply(Review r, String text) async {
    await client
        .from('ethio_reviews')
        .update({'reply': text})
        .eq('id', r.id)
        .eq('reply', r.reply)
        .select('id')
        .single();
  }

  Future<Object?> invokeAi(Map<String, Object?> data) async {
    if (client.auth.currentUser?.id != userId || userId == null) {
      throw StateError('Sign in first');
    }
    final result = await client.functions.invoke('ethio-ai', body: data);
    return result.data;
  }

  Future<void> recordView(Spot s) async {
    await client.rpc('ethio_record_view', params: {'target': s.id});
  }
}
