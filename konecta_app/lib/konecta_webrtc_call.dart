import 'dart:async';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:permission_handler/permission_handler.dart';
import 'agora_token_builder.dart';

class IncomingVoiceCall {
  const IncomingVoiceCall({
    required this.callId,
    required this.rideId,
    required this.callerId,
    required this.callerRole,
  });

  final String callId;
  final String rideId;
  final String callerId;
  final String callerRole;
}

class KonectaVoiceCallSession {
  static const String defaultAgoraAppId = 'c126d90ef925412a99cdb0dfb3b35e96';

  RtcEngine? _engine;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _callSub;

  String? _rideId;
  String? _callId;
  bool _disposed = false;
  bool _speakerOn = true;

  final _stateController = StreamController<String>.broadcast();
  Stream<String> get stateStream => _stateController.stream;

  final ValueNotifier<String> diagnostics =
      ValueNotifier<String>('Agora: initializing');

  CollectionReference<Map<String, dynamic>> _callsRef(String rideId) =>
      FirebaseFirestore.instance
          .collection('rides')
          .doc(rideId)
          .collection('calls');

  Future<bool> _ensureMicPermission() async {
    if (kIsWeb) return true;
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<void> _initAndJoinAgora(String channelId) async {
    var appId = defaultAgoraAppId;
    var appCert = '';
    try {
      final cfgSnap = await FirebaseFirestore.instance
          .collection('pricing')
          .doc('agora')
          .get();
      final cfg = cfgSnap.data();
      if (cfg != null) {
        final remoteId = (cfg['appId'] as String?)?.trim() ?? '';
        final remoteCert = (cfg['appCertificate'] as String?)?.trim() ?? '';
        if (remoteId.length == 32) appId = remoteId;
        if (remoteCert.length == 32) appCert = remoteCert;
      }
    } catch (_) {}

    final token = appCert.isNotEmpty
        ? AgoraTokenBuilder.buildRtcToken(
            appId: appId,
            appCertificate: appCert,
            channelName: channelId,
            uid: 0,
            expireSeconds: 3600,
          )
        : '';

    if (token.isEmpty) {
      diagnostics.value =
          'Agora: Add Primary Certificate in Super Admin > Voice Calls';
    }

    final engine = createAgoraRtcEngine();
    _engine = engine;

    await engine.initialize(
      RtcEngineContext(
        appId: appId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ),
    );

    engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          if (_disposed) return;
          diagnostics.value = 'Agora: joined channel · waiting for peer';
          if (!kIsWeb) {
            engine.setEnableSpeakerphone(_speakerOn).catchError((_) {});
          }
        },
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          if (_disposed) return;
          diagnostics.value = 'Agora Voice · Live audio connected';
          _stateController.add('Connected');
          if (!kIsWeb) {
            engine.setEnableSpeakerphone(_speakerOn).catchError((_) {});
          }
        },
        onUserOffline: (
          RtcConnection connection,
          int remoteUid,
          UserOfflineReasonType reason,
        ) {
          if (_disposed) return;
          _stateController.add('Ended');
        },
        onError: (ErrorCodeType err, String msg) {
          if (_disposed) return;
          if (err == ErrorCodeType.errInvalidToken ||
              err == ErrorCodeType.errTokenExpired) {
            diagnostics.value =
                'Agora: Paste Primary Certificate in Super Admin > Voice Calls';
          } else {
            diagnostics.value = 'Agora error: ${err.name}';
          }
        },
      ),
    );

    await engine.enableAudio();
    if (!kIsWeb) {
      try {
        await engine.setDefaultAudioRouteToSpeakerphone(_speakerOn);
      } catch (_) {}
    }

    diagnostics.value = 'Agora: joining voice channel…';
    await engine.joinChannel(
      token: token,
      channelId: channelId,
      uid: 0,
      options: const ChannelMediaOptions(
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
        channelProfile: ChannelProfileType.channelProfileCommunication,
        publishMicrophoneTrack: true,
        autoSubscribeAudio: true,
      ),
    );
  }

  Future<void> startCall({
    required String rideId,
    required String callerRole,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _stateController.add('Not signed in');
      return;
    }

    _rideId = rideId;
    _stateController.add('Requesting mic…');

    try {
      final hasMic = await _ensureMicPermission();
      if (!hasMic) {
        if (!_disposed) _stateController.add('Mic permission denied');
        return;
      }

      final callDoc = _callsRef(rideId).doc();
      _callId = callDoc.id;

      await callDoc.set({
        'callerId': uid,
        'callerRole': callerRole,
        'status': 'ringing',
        'offer': {
          'sdp': 'agora:${callDoc.id}',
          'type': 'agora',
        },
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!_disposed) _stateController.add('Ringing…');
      await _initAndJoinAgora(callDoc.id);

      _callSub = callDoc.snapshots().listen((snap) {
        final data = snap.data();
        if (data == null || _disposed) return;
        final status = data['status'] as String?;
        if (status == 'ended') {
          _stateController.add('Ended');
        } else if (status == 'answered') {
          diagnostics.value = 'Agora: peer answered · connecting voice…';
        }
      });
    } catch (e) {
      if (!_disposed) {
        _stateController.add('Call failed: ${e.toString().split('\n').first}');
      }
    }
  }

  Future<void> answerCall({
    required String rideId,
    required String callId,
  }) async {
    _rideId = rideId;
    _callId = callId;
    _stateController.add('Connecting…');

    try {
      final hasMic = await _ensureMicPermission();
      if (!hasMic) {
        if (!_disposed) _stateController.add('Mic permission denied');
        return;
      }

      final callDoc = _callsRef(rideId).doc(callId);
      await callDoc.update({
        'status': 'answered',
        'answer': {
          'sdp': 'agora:$callId',
          'type': 'agora',
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _initAndJoinAgora(callId);

      _callSub = callDoc.snapshots().listen((s) {
        final status = s.data()?['status'] as String?;
        if (status == 'ended' && !_disposed) {
          _stateController.add('Ended');
        }
      });
    } catch (e) {
      if (!_disposed) {
        _stateController.add('Call failed: ${e.toString().split('\n').first}');
      }
    }
  }

  static Stream<IncomingVoiceCall?> streamIncomingCall(String rideId) {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    return FirebaseFirestore.instance
        .collection('rides')
        .doc(rideId)
        .collection('calls')
        .where('status', isEqualTo: 'ringing')
        .snapshots()
        .map((snap) {
          for (final doc in snap.docs) {
            final d = doc.data();
            final callerId = d['callerId'] as String? ?? '';
            if (callerId.isNotEmpty && callerId != myUid) {
              return IncomingVoiceCall(
                callId: doc.id,
                rideId: rideId,
                callerId: callerId,
                callerRole: d['callerRole'] as String? ?? 'rider',
              );
            }
          }
          return null;
        });
  }

  static Future<void> declineCall({
    required String rideId,
    required String callId,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('rides')
          .doc(rideId)
          .collection('calls')
          .doc(callId)
          .update({
        'status': 'ended',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  Future<void> setMuted(bool muted) async {
    try {
      await _engine?.muteLocalAudioStream(muted);
    } catch (_) {}
  }

  Future<void> setSpeaker(bool speakerOn) async {
    _speakerOn = speakerOn;
    if (kIsWeb) return;
    try {
      await _engine?.setEnableSpeakerphone(speakerOn);
    } catch (_) {}
  }

  Future<void> endCall() async {
    if (_disposed) return;
    _disposed = true;
    if (_rideId != null && _callId != null) {
      try {
        await _callsRef(_rideId!).doc(_callId!).update({
          'status': 'ended',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }
    await _callSub?.cancel();
    final engine = _engine;
    _engine = null;
    if (engine != null) {
      try {
        await engine.leaveChannel();
        await engine.release();
      } catch (_) {}
    }
    await _stateController.close();
  }
}
