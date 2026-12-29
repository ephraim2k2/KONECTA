import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konecta_app/agora_token_builder.dart';

void main() {
  test('AgoraTokenBuilder produces valid 007 zlib-compressed token', () {
    const appId = 'c126d90ef925412a99cdb0dfb3b35e96';
    const cert = 'bdbb2f00112233445566778899aa2d46';
    final token = AgoraTokenBuilder.buildRtcToken(
      appId: appId,
      appCertificate: cert,
      channelName: 'ride_call_123',
      uid: 0,
      expireSeconds: 3600,
      issueTsOverride: 1700000000,
      saltOverride: 12345678,
    );

    expect(token.startsWith('007'), isTrue);
    final compressed = base64.decode(token.substring(3));
    final raw = const ZLibDecoder().decodeBytes(compressed);
    // First 2 bytes (little-endian) = signature length (32 bytes for HMAC-SHA256)
    final sigLen = raw[0] | (raw[1] << 8);
    expect(sigLen, 32);
    // Next after 2+32 bytes = uint16 length of appId (32) + appId UTF-8
    final appIdLen = raw[34] | (raw[35] << 8);
    expect(appIdLen, 32);
    expect(utf8.decode(raw.sublist(36, 68)), appId);
  });
}
