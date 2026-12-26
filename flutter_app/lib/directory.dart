import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:supabase_flutter/supabase_flutter.dart'
    show
        PostgresChangeEvent,
        RealtimeChannel,
        SignOutScope,
        SupabaseClient;
import 'package:uuid/uuid.dart';

import 'ai_api.dart';
import 'embeddings.dart';

part 'catalog.dart';
part 'demo_data.dart';
part 'supabase_store.dart';
part 'shop_ai.dart';
part 'listing_draft.dart';
part 'listing.dart';
part 'assistant_data.dart';
part 'assistant_tools.dart';
part 'chat_history.dart';
part 'talks.dart';

class Directory extends ChangeNotifier {
  final SharedPreferences prefs;
  var spots = _demoSpots();
  var reviews = _demoReviews();
  Set<String> saved = {};
  bool dark = false;
  String profile = '';
  int language = 0;
  Map<String, int> views = {};

  // Account and onboarding state ported from the Kotlin onboarding view model.
  String role = '';
  String accountName = '';
  String accountPhone = '';
  bool onboarded = false;
  bool locationGranted = false;
  MapPoint? myLocation;
  int landingTab = 0;

  Embeddings? _model;
  Embeddings? get model => _model;
  late final ai = ShopAI(this);
  final AiApi api;
  late final assistant = DirectoryAssistant(this);

  void enableModel(Embeddings model) {
    if (_model != null) return;
    _model = model;
    notifyListeners();
  }

  final chats = <ChatConversation>[];

  String get _chatStorageKey {
    final account = online ? store?.userId : null;
    return account == null ? 'chat.history.v1' : 'chat.history.v1:$account';
  }

  void loadChats() {
    chats.clear();
    final raw = prefs.getString(_chatStorageKey);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw);
      final saved = data is Map ? data['chats'] : null;
      if (saved is! List) return;
      for (final item in saved) {
        if (item is! Map) continue;
        final id = item['id'];
        final scope = item['scope'];
        if (id is! String || scope is! String) continue;
        final turns = <ChatTurn>[];
        final savedTurns = item['turns'];
        if (savedTurns is List) {
          for (final turn in savedTurns) {
            if (turn is! Map) continue;
            final restored = ChatTurn.fromStorage(
              Map<String, dynamic>.from(turn),
              this,
            );
            if (restored != null) turns.add(restored);
          }
        }
        if (turns.isEmpty) continue;
        chats.add(
          ChatConversation(
            id: id,
            scope: scope,
            shopId: item['shopId'] is String ? item['shopId'] as String : null,
            turns: turns,
            updatedAt: item['updatedAt'] is int ? item['updatedAt'] as int : 0,
          ),
        );
      }
      chats.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } on Object {
      chats.clear();
    }
  }

  List<ChatConversation> chatsFor(String scope, String? shopId) => [
    for (final chat in chats)
      if (chat.scope == scope && chat.shopId == shopId) chat,
  ];

  ChatConversation? latestChat(String scope, String? shopId) =>
      chatsFor(scope, shopId).firstOrNull;

  ChatConversation newChat(String scope, String? shopId) => ChatConversation(
    id: const Uuid().v4(),
    scope: scope,
    shopId: shopId,
  );

  Future<void> saveChat(ChatConversation chat) async {
    chat.updatedAt = DateTime.now().millisecondsSinceEpoch;
    chats.removeWhere((c) => c.id == chat.id);
    if (chat.turns.isNotEmpty) {
      if (chat.turns.length > _maxTurnsPerChat) {
        chat.turns.removeRange(0, chat.turns.length - _maxTurnsPerChat);
      }
      chats.add(chat);
    }
    chats.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (chats.length > _maxSavedChats) {
      chats.removeRange(_maxSavedChats, chats.length);
    }
    await _writeChats();
  }

  Future<void> deleteChat(ChatConversation chat) async {
    chats.removeWhere((c) => c.id == chat.id);
    await _writeChats();
  }

  Future<void> _writeChats() async {
    bool written;
    try {
      written = await prefs.setString(
        _chatStorageKey,
        jsonEncode({
          'chats': [
            for (final chat in chats)
              {
                'id': chat.id,
                'scope': chat.scope,
                if (chat.shopId != null) 'shopId': chat.shopId,
                'updatedAt': chat.updatedAt,
                'turns': [
                  for (final turn in chat.turns) turn.toStorageJson(),
                ],
              },
          ],
        }),
      );
    } on Exception {
      written = false;
    }
    if (!written && !storageError) {
      storageError = true;
      notifyListeners();
    }
  }

  final talks = <Talk>[];
  bool talksFailed = false;
  bool loadingTalks = false;

  String get myId => online ? (store?.userId ?? '') : 'local';

  String get _talkStorageKey {
    final account = online ? store?.userId : null;
    return account == null ? 'talks.v1' : 'talks.v1:$account';
  }

  void loadTalks() {
    talks.clear();
    talksFailed = false;
    if (online) return;
    final raw = prefs.getString(_talkStorageKey);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw);
      final saved = data is Map ? data['talks'] : null;
      if (saved is! List) return;
      for (final item in saved) {
        final talk = Talk.fromStorage(item);
        if (talk != null) talks.add(talk);
      }
      _sortTalks();
    } on Object {
      talks.clear();
    }
  }

  void _sortTalks() =>
      talks.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  Talk _mergeTalk(Talk incoming) {
    final index = talks.indexWhere((t) => t.id == incoming.id);
    if (index < 0) {
      talks.add(incoming);
      return incoming;
    }
    final existing = talks[index];
    final known = {for (final message in incoming.messages) message.id};
    final kept = [
      for (final message in existing.messages)
        if (!known.contains(message.id)) message,
    ];
    existing.messages
      ..clear()
      ..addAll(incoming.messages)
      ..addAll(kept)
      ..sort((a, b) => a.at.compareTo(b.at));
    return existing;
  }

  Future<void> _writeTalks() async {
    if (online) return;
    bool written;
    try {
      written = await prefs.setString(
        _talkStorageKey,
        jsonEncode({
          'talks': [for (final talk in talks) talk.toStorageJson()],
        }),
      );
    } on Exception {
      written = false;
    }
    if (!written && !storageError) {
      storageError = true;
      notifyListeners();
    }
  }

  Future<Talk?> openTalk(Spot listing) async {
    final db = store;
    if (db == null) {
      final existing = talks
          .where((t) => t.listingId == listing.id && t.customerId == myId)
          .firstOrNull;
      if (existing != null) return existing;
      final talk = Talk(
        id: const Uuid().v4(),
        listingId: listing.id,
        customerId: myId,
        listingName: listing.name,
        customerName: profile.trim(),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      talks.add(talk);
      _sortTalks();
      await _writeTalks();
      notifyListeners();
      return talk;
    }
    if (needsSignIn) return null;
    try {
      final talk = _mergeTalk(await db.startTalk(listing, profile.trim()));
      _sortTalks();
      notifyListeners();
      return talk;
    } catch (_) {
      return null;
    }
  }

  Future<bool> sendTalkMessage(Talk talk, String text) async {
    final body = text.trim();
    if (body.isEmpty) return false;
    final db = store;
    if (db == null) {
      talk.messages.add(
        TalkMessage(
          id: const Uuid().v4(),
          senderId: myId,
          body: body,
          at: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      _sortTalks();
      await _writeTalks();
      notifyListeners();
      return true;
    }
    if (needsSignIn) return false;
    try {
      final message = await db.addTalkMessage(talk, body);
      if (!talk.messages.any((known) => known.id == message.id)) {
        talk.messages.add(message);
        talk.messages.sort((a, b) => a.at.compareTo(b.at));
      }
      _sortTalks();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> refreshTalk(Talk talk) async {
    final db = store;
    if (db == null || needsSignIn) return;
    try {
      final messages = await db.talkMessages(talk.id);
      final known = {for (final message in talk.messages) message.id};
      final added = [
        for (final message in messages)
          if (!known.contains(message.id)) message,
      ];
      if (added.isEmpty) return;
      talk.messages.addAll(added);
      talk.messages.sort((a, b) => a.at.compareTo(b.at));
      _sortTalks();
      notifyListeners();
    } catch (_) {
      // Polling is best effort and keeps the messages already on screen.
    }
  }

  Future<void> refreshTalks() async {
    final db = store;
    if (db == null || needsSignIn || loadingTalks) return;
    loadingTalks = true;
    notifyListeners();
    try {
      final fresh = await db.loadTalks();
      final ids = {for (final talk in fresh) talk.id};
      talks.removeWhere((talk) => !ids.contains(talk.id));
      for (final talk in fresh) {
        _mergeTalk(talk);
      }
      talksFailed = false;
    } catch (_) {
      talksFailed = true;
    } finally {
      loadingTalks = false;
      _sortTalks();
      notifyListeners();
    }
  }

  RealtimeChannel? _talksChannel;
  String? _talksChannelFor;

  // Streams new talks and messages for the signed-in account. Calling it again
  // is a no-op, so pages can safely ask for it before opening a chat.
  void watchTalks() {
    final db = store;
    final id = db?.userId;
    if (db == null || id == null) return;
    if (_talksChannel != null && _talksChannelFor == id) return;
    unwatchTalks();
    final channel = db.client
        .channel('ethio-talks:$id')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'ethio_talk_messages',
          callback: (payload) {
            final row = payload.newRecord;
            final talkId = row['talk_id'];
            if (talkId is! String) return;
            final TalkMessage message;
            try {
              message = SupabaseStore.talkMessage(row);
            } catch (_) {
              return;
            }
            if (!applyIncomingMessage(talkId, message)) refreshTalks();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'ethio_talks',
          callback: (payload) {
            final talkId = payload.newRecord['id'];
            if (talkId is String && talks.any((talk) => talk.id == talkId)) {
              return;
            }
            refreshTalks();
          },
        );
    _talksChannel = channel;
    _talksChannelFor = id;
    channel.subscribe();
  }

  void unwatchTalks() {
    final channel = _talksChannel;
    _talksChannel = null;
    _talksChannelFor = null;
    if (channel != null) store?.client.removeChannel(channel);
  }

  // Adds a message pushed by Realtime. Returns false when the talk is not
  // loaded here yet so the caller can reload the inbox.
  bool applyIncomingMessage(String talkId, TalkMessage message) {
    final talk = talks.where((talk) => talk.id == talkId).firstOrNull;
    if (talk == null) return false;
    if (talk.messages.any((known) => known.id == message.id)) return true;
    talk.messages.add(message);
    talk.messages.sort((a, b) => a.at.compareTo(b.at));
    _sortTalks();
    notifyListeners();
    return true;
  }

  Directory(this.prefs, {Embeddings? model, AiApi? api, this.store})
    : _model = model,
      api = api ?? AiApi(invokeEdge: store?.invokeAi) {
    if (online) {
      spots = [];
      reviews = [];
      _loadGuestSettings();
    } else {
      _loadLocal();
    }
    _loadMyLocation();
    loadChats();
    loadTalks();
  }

  // Desktop browsers only offer network-level geolocation, so a spot the user
  // picked on the map is kept on this device and used before asking the browser.
  void _loadMyLocation() {
    final raw = prefs.getString('my.location.v1');
    if (raw == null) return;
    try {
      final pin = jsonDecode(raw);
      if (pin is Map) {
        myLocation = MapPoint.validated(pin['latitude'], pin['longitude']);
      }
    } on Object {
      // A corrupt saved location falls back to browser geolocation.
    }
  }

  Future<void> setMyLocation(MapPoint point) async {
    myLocation = point;
    notifyListeners();
    await prefs.setString(
      'my.location.v1',
      jsonEncode({'latitude': point.latitude, 'longitude': point.longitude}),
    );
  }

  bool get needsSignIn => online && store?.userId == null;

  void _loadGuestSettings() {
    final raw = prefs.getString('guest.settings.v1');
    if (raw == null) return;
    try {
      final data = jsonDecode(raw);
      if (data is! Map) return;
      if (data['dark'] is bool) dark = data['dark'] as bool;
      final lang = data['language'];
      if (lang is int && lang >= 0 && lang < languages.length) language = lang;
      if (data['saved'] is List) {
        saved = (data['saved'] as List).whereType<String>().toSet();
      }
    } on Object {
      // Corrupt guest settings fall back to defaults.
    }
  }

  Future<void> _saveGuestSettings() async {
    await prefs.setString(
      'guest.settings.v1',
      jsonEncode({
        'dark': dark,
        'language': language,
        'saved': saved.toList(),
      }),
    );
  }

  void _loadLocal() {
    final raw = prefs.getString('directory.v1');
    if (raw == null) return;
    final data = jsonDecode(raw);
    final samples = {for (final s in spots) s.id: s};
    spots = [
      for (final s in data['spots']) Spot.fromJson(s, sample: samples[s['id']]),
    ];
    // Seed legacy installations once. A deleted example must stay deleted.
    if (data['serviceSamplesAdded'] != true) {
      final ids = spots.map((s) => s.id).toSet();
      spots.addAll(
        samples.values.where((s) => s.isService && !ids.contains(s.id)),
      );
    }
    reviews = [for (final r in data['reviews']) Review.fromJson(r)];
    saved = Set<String>.from(data['saved']);
    views = Map<String, int>.from(data['views']);
    dark = data['dark'] ?? false;
    profile = data['profile'] ?? '';
    language = data['language'] ?? 0;
    role = data['role'] ?? '';
    accountName = data['accountName'] ?? '';
    accountPhone = data['accountPhone'] ?? '';
    onboarded = data['onboarded'] ?? true;
    locationGranted = data['locationGranted'] ?? false;
  }
  String tr(String en, String am, String om) => [en, am, om][language];
  Iterable<Spot> get shops => spots.where((s) => s.owned);
  Iterable<Review> get inbox =>
      reviews.where((r) => shops.any((s) => s.id == r.spot));
  Iterable<Review> forSpot(Spot s) => reviews.where((r) => r.spot == s.id);
  Spot? listingFor(String id) {
    for (final s in spots) {
      if (s.id == id) return s;
    }
    return null;
  }
  double rating(Spot s) {
    final ratings = forSpot(s).map((r) => r.rating.toDouble()).toList();
    if (s.stars > 0) ratings.add(s.stars);
    return ratings.isEmpty
        ? 0
        : ratings.reduce((a, b) => a + b) / ratings.length;
  }

  bool isPhoneValid(String phone) {
    final clean = phone.trim().replaceAll(' ', '').replaceAll('-', '');
    return RegExp(r'^[79]\d{8}$').hasMatch(clean);
  }

  final SupabaseStore? store;
  bool get online => store != null;
  final _pending = <String>{};
  Map<String, int> saves = {};
  String? cloudError;
  bool get refreshing => _pending.contains('refresh');

  void dismissError() {
    cloudError = null;
    notifyListeners();
  }

  /// Publish a change to the UI only once PostgreSQL has accepted it.
  Future<bool> _change(
    String key,
    Future<void> Function(SupabaseStore) write,
    VoidCallback commit,
  ) async {
    final db = store;
    if (db == null) {
      commit();
      persist();
      return true;
    }
    if (refreshing ||
        (key == 'refresh' && _pending.isNotEmpty) ||
        !_pending.add(key)) {
      return false;
    }
    cloudError = null;
    notifyListeners();
    try {
      await write(db);
      commit();
      return true;
    } catch (_) {
      cloudError = key == 'refresh'
          ? 'Could not refresh. Check your connection and retry.'
          : 'Could not save changes. Check your connection and listing access, then retry.';
      return false;
    } finally {
      _pending.remove(key);
      notifyListeners();
    }
  }

  Future<bool> refresh() => _change('refresh', (db) => db.load(this), () {});

  Future<bool> completeProfile(
    String selectedRole, {
    String name = '',
    String phone = '',
  }) {
    role = selectedRole;
    accountName = name;
    accountPhone = phone;
    profile = name;
    return _change('profile', (db) => db.saveProfile(this), () {
      landingTab = role == 'owner' ? 3 : 0;
      onboarded = true;
    });
  }

  Future<bool> preferences({String? name, int? locale, bool? night}) {
    if (needsSignIn) {
      if (name != null) profile = name;
      if (locale != null) language = locale;
      if (night != null) dark = night;
      notifyListeners();
      return _saveGuestSettings().then((_) => true);
    }
    return _change(
      'profile',
      (db) async {
        await db.client
            .from('ethio_profiles')
            .update({
              if (name != null) 'display_name': name,
              if (locale != null) 'language': locale,
              if (night != null) 'dark': night,
            })
            .eq('id', db.uid)
            .select('id')
            .single();
      },
      () {
        if (name != null) profile = name;
        if (locale != null) language = locale;
        if (night != null) dark = night;
      },
    );
  }

  String newListingId() => online
      ? const Uuid().v4()
      : DateTime.now().microsecondsSinceEpoch.toString();

  Future<bool> saveListing(Spot s, Spot? original) {
    if (original != null && (!original.owned || !spots.contains(original))) {
      return Future.value(false);
    }
    return _change(
      'listing:${s.id}',
      (db) => original == null
          ? db.insert(s)
          : db.update(s.id, SupabaseStore.listingRow(s)),
      () {
        if (original != null) {
          spots[spots.indexOf(original)] = s;
        } else if (online) {
          spots.insert(0, s);
        } else {
          spots.add(s);
        }
      },
    );
  }

  Future<bool> deleteShop(Spot shop) {
    if (!shop.owned || !spots.contains(shop)) return Future.value(false);
    return _change('listing:${shop.id}', (db) => db.delete(shop), () {
      spots.remove(shop);
      reviews.removeWhere((review) => review.spot == shop.id);
      views.remove(shop.id);
      saves.remove(shop.id);
      saved.remove(shop.id);
    });
  }

  void setShopPin(Spot shop, MapPoint pin) {
    if (!shop.owned || shop.mobileOnly || !spots.contains(shop)) return;
    _change(
      'listing:${shop.id}',
      (db) => db.update(shop.id, {
        'latitude': pin.latitude,
        'longitude': pin.longitude,
      }),
      () {
        shop._pin = pin;
      },
    );
  }

  void visibility(Spot s, bool value) {
    if (!s.owned || !spots.contains(s)) return;
    _change('listing:${s.id}', (db) => db.update(s.id, {'live': value}), () {
      s.live = value;
    });
  }

  void bookmark(Spot s) {
    final add = !saved.contains(s.id);
    if (needsSignIn) {
      if (add) {
        saved.add(s.id);
      } else {
        saved.remove(s.id);
      }
      _saveGuestSettings();
      notifyListeners();
      return;
    }
    _change(
      'bookmark:${s.id}',
      (db) => db.toggle('ethio_bookmarks', 'listing_id', s.id, add),
      () {
        if (add) {
          saved.add(s.id);
        } else {
          saved.remove(s.id);
        }
        if (online && s.owned) {
          saves[s.id] = (saves[s.id] ?? 0) + (add ? 1 : -1);
        }
      },
    );
  }

  Future<void> view(Spot s) async {
    if (needsSignIn) return;
    if (!online) {
      views[s.id] = (views[s.id] ?? 0) + 1;
      await persist();
    } else if (!s.owned && s.live) {
      try {
        await store!.recordView(s);
      } catch (_) {
        // A failed analytics event must not prevent opening a listing.
      }
    }
  }

  void helpful(Review r) {
    final add = !r.helpful;
    if (needsSignIn) {
      r.helpful = add;
      notifyListeners();
      return;
    }
    _change(
      'vote:${r.id}',
      (db) => db.toggle('ethio_votes', 'review_id', r.id, add),
      () {
        r.helpful = add;
      },
    );
  }

  Future<bool> reply(Review r, String text) =>
      _change('reply:${r.id}', (db) => db.reply(r, text), () {
        r.reply = text;
      });

  Future<bool> addReview(
    String spotId,
    int stars,
    String feedback,
    String name, {
    String photo = '',
  }) {
    final author = name.trim();
    final r = Review(
      spotId,
      author.isEmpty ? 'Anonymous Merchant' : author,
      stars,
      feedback.trim(),
      id: online ? const Uuid().v4() : '',
      photo: photo,
      at: DateTime.now().millisecondsSinceEpoch,
    );
    return _change('review:$spotId', (db) => db.review(r), () {
      reviews.insert(0, r);
    });
  }

  Future<void> signOut() async {
    if (online) {
      try {
        await store!.client.auth.signOut(scope: SignOutScope.local);
      } catch (_) {
        cloudError = 'Could not sign out. Try again.';
        notifyListeners();
        return;
      }
      unwatchTalks();
      return;
    }
    onboarded = false;
    role = '';
    accountName = '';
    accountPhone = '';
    locationGranted = false;
    landingTab = 0;
    chats.clear();
    await prefs.remove(_chatStorageKey);
    talks.clear();
    await prefs.remove(_talkStorageKey);
    persist();
  }

  bool storageError = false;

  Future<void> persist() async {
    if (online) throw StateError("Cloud data must use scoped writes");
    notifyListeners();
    bool written;
    try {
      written = await prefs.setString(
        'directory.v1',
        jsonEncode({
          'spots': spots,
          'serviceSamplesAdded': true,
          'reviews': reviews,
          'saved': saved.toList(),
          'dark': dark,
          'language': language,
          'profile': profile,
          'views': views,
          'role': role,
          'accountName': accountName,
          'accountPhone': accountPhone,
          'onboarded': onboarded,
          'locationGranted': locationGranted,
        }),
      );
    } on Exception {
      written = false;
    }
    if (storageError == written) {
      storageError = !written;
      notifyListeners();
    }
  }
}
