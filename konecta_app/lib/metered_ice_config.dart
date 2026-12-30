import 'dart:convert';
import 'package:http/http.dart' as http;

/// Resolves and builds WebRTC `iceServers` configurations for Metered.ca TURN.
class MeteredIceConfig {
  static const List<Map<String, dynamic>> defaultStunServers = [
    {'urls': 'stun:stun.relay.metered.ca:80'},
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:stun1.l.google.com:19302'},
  ];

  static const List<String> defaultMeteredTurnUrls = [
    'turn:global.relay.metered.ca:80',
    'turn:global.relay.metered.ca:80?transport=tcp',
    'turn:global.relay.metered.ca:443',
    'turn:global.relay.metered.ca:443?transport=tcp',
    'turns:global.relay.metered.ca:443?transport=tcp',
  ];

  /// Builds the Metered TURN credentials REST endpoint URL from either a full
  /// `apiUrl` (`https://<app>.metered.live/api/v1/turn/credentials?apiKey=...`)
  /// or an `appDomain` (`<app>.metered.live` or `<app>`) + `apiKey`.
  static String? resolveApiUrl({
    String? apiUrl,
    String? appDomain,
    String? apiKey,
  }) {
    final trimmedUrl = (apiUrl ?? '').trim();
    final trimmedKey = (apiKey ?? '').trim();
    if (trimmedUrl.startsWith('https://') || trimmedUrl.startsWith('http://')) {
      final uri = Uri.tryParse(trimmedUrl);
      if (uri != null && uri.host.isNotEmpty) {
        if (uri.queryParameters.containsKey('apiKey') &&
            (uri.queryParameters['apiKey'] ?? '').trim().isNotEmpty) {
          return uri.toString();
        }
        if (trimmedKey.isNotEmpty) {
          final path = uri.path.isEmpty || uri.path == '/'
              ? '/api/v1/turn/credentials'
              : uri.path;
          return uri.replace(
            path: path,
            queryParameters: {...uri.queryParameters, 'apiKey': trimmedKey},
          ).toString();
        }
      }
    }

    var domain = (appDomain ?? '').trim();
    if (domain.isEmpty &&
        trimmedUrl.isNotEmpty &&
        !trimmedUrl.contains('://')) {
      domain = trimmedUrl;
    }
    if (domain.isEmpty || trimmedKey.isEmpty) return null;

    domain = domain
        .replaceFirst(RegExp(r'^https?://'), '')
        .split('/')
        .first
        .trim();
    if (domain.isEmpty) return null;
    if (!domain.contains('.')) {
      domain = '$domain.metered.live';
    }
    return Uri.https(
      domain,
      '/api/v1/turn/credentials',
      {'apiKey': trimmedKey},
    ).toString();
  }

  /// Normalizes a decoded JSON list from Metered's REST API or cached Firestore list.
  static List<Map<String, dynamic>> normalizeIceServerList(Object? rawList) {
    if (rawList is! List) return const [];
    final out = <Map<String, dynamic>>[];
    for (final item in rawList) {
      if (item is! Map) continue;
      final urls = item['urls'] ?? item['url'];
      if (urls is String && urls.trim().isNotEmpty) {
        final entry = <String, dynamic>{'urls': urls.trim()};
        final user = item['username'];
        final cred = item['credential'];
        if (user is String && user.isNotEmpty) entry['username'] = user;
        if (cred is String && cred.isNotEmpty) entry['credential'] = cred;
        out.add(entry);
      } else if (urls is List) {
        final cleanUrls = urls
            .whereType<String>()
            .map((u) => u.trim())
            .where((u) => u.isNotEmpty)
            .toList();
        if (cleanUrls.isEmpty) continue;
        final entry = <String, dynamic>{'urls': cleanUrls};
        final user = item['username'];
        final cred = item['credential'];
        if (user is String && user.isNotEmpty) entry['username'] = user;
        if (cred is String && cred.isNotEmpty) entry['credential'] = cred;
        out.add(entry);
      }
    }
    return out;
  }

  static bool hasTurnRelay(List<Map<String, dynamic>> servers) {
    for (final s in servers) {
      final urls = s['urls'];
      if (urls is String &&
          (urls.startsWith('turn:') || urls.startsWith('turns:'))) {
        return true;
      }
      if (urls is List &&
          urls.any(
            (u) =>
                u is String &&
                (u.startsWith('turn:') || u.startsWith('turns:')),
          )) {
        return true;
      }
    }
    return false;
  }

  /// Builds the full WebRTC `configuration` map from a Firestore `pricing/metered`
  /// document map, optionally fetching fresh credentials from Metered's REST API.
  static Future<({Map<String, dynamic> config, bool hasTurn})> buildConfig({
    Map<String, dynamic>? firestoreDoc,
    http.Client? httpClient,
  }) async {
    final servers = <Map<String, dynamic>>[...defaultStunServers];
    final data = firestoreDoc ?? const <String, dynamic>{};

    final apiUrl = resolveApiUrl(
      apiUrl: data['apiUrl'] as String?,
      appDomain: data['appDomain'] as String?,
      apiKey: data['apiKey'] as String?,
    );

    if (apiUrl != null) {
      final client = httpClient ?? http.Client();
      try {
        final resp = await client
            .get(Uri.parse(apiUrl))
            .timeout(const Duration(seconds: 4));
        if (resp.statusCode == 200) {
          final parsed = normalizeIceServerList(jsonDecode(resp.body));
          if (parsed.isNotEmpty) {
            servers.addAll(parsed);
          }
        }
      } catch (_) {
        // Fall through to cachedIceServers or static TURN credentials below.
      } finally {
        if (httpClient == null) {
          client.close();
        }
      }
    }

    if (!hasTurnRelay(servers)) {
      final cached = normalizeIceServerList(data['cachedIceServers']);
      if (cached.isNotEmpty) {
        servers.addAll(cached);
      }
    }

    final turnUser = (data['turnUsername'] as String?)?.trim() ?? '';
    final turnPass = (data['turnPassword'] as String?)?.trim() ?? '';
    if (!hasTurnRelay(servers) && turnUser.isNotEmpty && turnPass.isNotEmpty) {
      servers.add({
        'urls': defaultMeteredTurnUrls,
        'username': turnUser,
        'credential': turnPass,
      });
    }

    return (
      config: <String, dynamic>{
        'iceServers': servers,
        'sdpSemantics': 'unified-plan',
        'iceCandidatePoolSize': 4,
      },
      hasTurn: hasTurnRelay(servers),
    );
  }
}
