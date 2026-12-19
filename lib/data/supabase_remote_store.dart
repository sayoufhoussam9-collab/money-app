import 'package:supabase_flutter/supabase_flutter.dart';

import 'sync_service.dart';

class SupabaseRemoteStore implements RemoteStore {
  SupabaseRemoteStore(this.client);

  final SupabaseClient client;

  static const _pageSize = 500;

  @override
  Future<void> upsert(String table, List<Map<String, dynamic>> rows, {required String onConflict}) async {
    for (var i = 0; i < rows.length; i += _pageSize) {
      final page = rows.sublist(i, i + _pageSize > rows.length ? rows.length : i + _pageSize);
      await client.from(table).upsert(page, onConflict: onConflict);
    }
  }

  @override
  Future<List<Map<String, dynamic>>> changedSince(String table, String? since) async {
    final all = <Map<String, dynamic>>[];
    var cursor = since;
    while (true) {
      var q = client.from(table).select();
      if (cursor != null) q = q.gt('synced_at', cursor);
      final page = await q.order('synced_at', ascending: true).limit(_pageSize);
      all.addAll(page);
      if (page.length < _pageSize) return all;
      cursor = page.last['synced_at'] as String;
    }
  }
}
