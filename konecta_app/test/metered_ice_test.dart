import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konecta_app/metered_ice_config.dart';

void main() {
  test('MeteredIceConfig resolves full API URL and domain + key variants', () {
    expect(
      MeteredIceConfig.resolveApiUrl(
        apiUrl:
            'https://konecta.metered.live/api/v1/turn/credentials?apiKey=secret123',
      ),
      'https://konecta.metered.live/api/v1/turn/credentials?apiKey=secret123',
    );

    expect(
      MeteredIceConfig.resolveApiUrl(
        appDomain: 'konecta',
        apiKey: 'secret123',
      ),
      'https://konecta.metered.live/api/v1/turn/credentials?apiKey=secret123',
    );

    expect(
      MeteredIceConfig.resolveApiUrl(
        appDomain: 'https://konecta.metered.live/',
        apiKey: 'secret123',
      ),
      'https://konecta.metered.live/api/v1/turn/credentials?apiKey=secret123',
    );
  });

  test('MeteredIceConfig fetches live TURN servers and falls back to static',
      () async {
    final mockClient = MockClient((req) async {
      return http.Response(
        jsonEncode([
          {'urls': 'stun:stun.relay.metered.ca:80'},
          {
            'urls': 'turn:global.relay.metered.ca:443',
            'username': 'u_metered',
            'credential': 'p_metered',
          },
        ]),
        200,
      );
    });

    final live = await MeteredIceConfig.buildConfig(
      firestoreDoc: {
        'appDomain': 'konecta.metered.live',
        'apiKey': 'test_key',
      },
      httpClient: mockClient,
    );
    expect(live.hasTurn, isTrue);
    final liveServers = live.config['iceServers'] as List;
    expect(liveServers.length, greaterThanOrEqualTo(4));

    final fallback = await MeteredIceConfig.buildConfig(
      firestoreDoc: {
        'turnUsername': 'static_user',
        'turnPassword': 'static_pass',
      },
    );
    expect(fallback.hasTurn, isTrue);
  });
}
