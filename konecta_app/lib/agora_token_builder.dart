import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

/// Pure-Dart Agora AccessToken2 ("007") RTC token generator matching
/// AgoraIO/Tools DynamicKey/AgoraDynamicKey/python3/src/AccessToken2.py.
class AgoraTokenBuilder {
  static const String _version = '007';
  static const int _serviceTypeRtc = 1;
  static const int _privJoinChannel = 1;
  static const int _privPublishAudio = 2;
  static const int _privPublishVideo = 3;
  static const int _privPublishData = 4;

  static Uint8List _packUint16(int v) {
    final bd = ByteData(2)..setUint16(0, v & 0xFFFF, Endian.little);
    return bd.buffer.asUint8List();
  }

  static Uint8List _packUint32(int v) {
    final bd = ByteData(4)..setUint32(0, v & 0xFFFFFFFF, Endian.little);
    return bd.buffer.asUint8List();
  }

  static Uint8List _packBytes(List<int> bytes) {
    final b = BytesBuilder(copy: false)
      ..add(_packUint16(bytes.length))
      ..add(bytes);
    return b.toBytes();
  }

  static Uint8List _packString(String s) => _packBytes(utf8.encode(s));

  static Uint8List _hmacSha256(List<int> key, List<int> message) {
    return Uint8List.fromList(Hmac(sha256, key).convert(message).bytes);
  }

  static bool _isHex32(String s) =>
      s.length == 32 && RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(s);

  static String buildRtcToken({
    required String appId,
    required String appCertificate,
    required String channelName,
    int uid = 0,
    int expireSeconds = 3600,
    int? issueTsOverride,
    int? saltOverride,
  }) {
    final cleanId = appId.trim();
    final cleanCert = appCertificate.trim();
    if (!_isHex32(cleanId) || !_isHex32(cleanCert)) {
      return '';
    }

    final issueTs =
        issueTsOverride ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    final salt = saltOverride ?? (Random.secure().nextInt(99999998) + 1);

    // Derive signing key:
    // signing = HMAC_SHA256(key: pack_uint32(issue_ts), msg: app_certificate)
    // signing = HMAC_SHA256(key: pack_uint32(salt), msg: signing)
    var signing = _hmacSha256(_packUint32(issueTs), utf8.encode(cleanCert));
    signing = _hmacSha256(_packUint32(salt), signing);

    // Pack ServiceRtc (service_type = 1, 4 publisher privileges sorted 1..4)
    final serviceBuf = BytesBuilder(copy: false)
      ..add(_packUint16(_serviceTypeRtc))
      ..add(_packUint16(4)) // privilege map count
      ..add(_packUint16(_privJoinChannel))
      ..add(_packUint32(expireSeconds))
      ..add(_packUint16(_privPublishAudio))
      ..add(_packUint32(expireSeconds))
      ..add(_packUint16(_privPublishVideo))
      ..add(_packUint32(expireSeconds))
      ..add(_packUint16(_privPublishData))
      ..add(_packUint32(expireSeconds))
      ..add(_packString(channelName))
      ..add(_packString(uid == 0 ? '' : uid.toString()));

    final signingInfo = (BytesBuilder(copy: false)
          ..add(_packString(cleanId))
          ..add(_packUint32(issueTs))
          ..add(_packUint32(expireSeconds))
          ..add(_packUint32(salt))
          ..add(_packUint16(1)) // 1 service (ServiceRtc)
          ..add(serviceBuf.toBytes()))
        .toBytes();

    final signature = _hmacSha256(signing, signingInfo);

    final rawPayload = (BytesBuilder(copy: false)
          ..add(_packBytes(signature))
          ..add(signingInfo))
        .toBytes();

    final compressed = const ZLibEncoder().encode(rawPayload);
    return '$_version${base64.encode(compressed)}';
  }
}
