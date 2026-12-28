import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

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
  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _callSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _candSub;

  String? _rideId;
  String? _callId;
  bool _disposed = false;

  final _stateController = StreamController<String>.broadcast();
  Stream<String> get stateStream => _stateController.stream;

  static const Map<String, dynamic> _iceConfig = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
      {
        'urls': [
          'turn:openrelay.metered.ca:80',
          'turn:openrelay.metered.ca:443',
          'turn:openrelay.metered.ca:443?transport=tcp',
        ],
        'username': 'openrelayproject',
        'credential': 'openrelayproject',
      },
    ],
    'sdpSemantics': 'unified-plan',
  };

  Future<bool> _ensureMicPermission() async {
    if (kIsWeb) return true;
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  CollectionReference<Map<String, dynamic>> _callsRef(String rideId) =>
      FirebaseFirestore.instance
          .collection('rides')
          .doc(rideId)
          .collection('calls');

  Future<void> startCall({
    required String rideId,
    required String callerRole,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _stateController.add('Connected (Demo)');
      return;
    }

    _rideId = rideId;
    _stateController.add('Ringing…');

    try {
      final hasMic = await _ensureMicPermission();
      if (!hasMic) {
        if (!_disposed) _stateController.add('Mic permission denied');
        return;
      }
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': false,
      });
      _pc = await createPeerConnection(_iceConfig);
      for (final track in _localStream!.getAudioTracks()) {
        await _pc!.addTrack(track, _localStream!);
      }

      final callDoc = _callsRef(rideId).doc();
      _callId = callDoc.id;

      _pc!.onIceCandidate = (RTCIceCandidate candidate) {
        if (candidate.candidate == null || _disposed) return;
        callDoc.collection('callerCandidates').add({
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        });
      };

      _pc!.onConnectionState = (RTCPeerConnectionState state) {
        if (_disposed) return;
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          _stateController.add('Connected');
        } else if (state ==
                RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
          _stateController.add('Ended');
        }
      };

      final offer = await _pc!.createOffer({'offerToReceiveAudio': true});
      await _pc!.setLocalDescription(offer);

      await callDoc.set({
        'callerId': uid,
        'callerRole': callerRole,
        'status': 'ringing',
        'offer': {
          'sdp': offer.sdp,
          'type': offer.type,
        },
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      var remoteSet = false;
      _callSub = callDoc.snapshots().listen((snap) async {
        final data = snap.data();
        if (data == null || _disposed) return;
        final status = data['status'] as String?;
        if (status == 'ended') {
          _stateController.add('Ended');
          return;
        }
        final answer = data['answer'] as Map<String, dynamic>?;
        if (!remoteSet && answer != null) {
          remoteSet = true;
          await _pc?.setRemoteDescription(
            RTCSessionDescription(
              answer['sdp'] as String?,
              answer['type'] as String?,
            ),
          );
          _stateController.add('Connected');
        }
      });

      _candSub = callDoc.collection('calleeCandidates').snapshots().listen((s) {
        for (final change in s.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final d = change.doc.data();
            if (d == null) continue;
            _pc?.addCandidate(
              RTCIceCandidate(
                d['candidate'] as String?,
                d['sdpMid'] as String?,
                (d['sdpMLineIndex'] as num?)?.toInt(),
              ),
            );
          }
        }
      });
    } catch (e) {
      if (!_disposed) _stateController.add('Call failed: ${e.toString().split('\n').first}');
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
      final snap = await callDoc.get();
      final data = snap.data();
      if (data == null) return;
      final offer = data['offer'] as Map<String, dynamic>?;
      if (offer == null) return;

      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': false,
      });
      _pc = await createPeerConnection(_iceConfig);
      for (final track in _localStream!.getAudioTracks()) {
        await _pc!.addTrack(track, _localStream!);
      }

      _pc!.onIceCandidate = (RTCIceCandidate candidate) {
        if (candidate.candidate == null || _disposed) return;
        callDoc.collection('calleeCandidates').add({
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        });
      };

      _pc!.onConnectionState = (RTCPeerConnectionState state) {
        if (_disposed) return;
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          _stateController.add('Connected');
        } else if (state ==
                RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
          _stateController.add('Ended');
        }
      };

      await _pc!.setRemoteDescription(
        RTCSessionDescription(
          offer['sdp'] as String?,
          offer['type'] as String?,
        ),
      );

      final answer = await _pc!.createAnswer();
      await _pc!.setLocalDescription(answer);

      await callDoc.update({
        'status': 'answered',
        'answer': {
          'sdp': answer.sdp,
          'type': answer.type,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _callSub = callDoc.snapshots().listen((s) {
        final status = s.data()?['status'] as String?;
        if (status == 'ended' && !_disposed) {
          _stateController.add('Ended');
        }
      });

      _candSub = callDoc.collection('callerCandidates').snapshots().listen((s) {
        for (final change in s.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final d = change.doc.data();
            if (d == null) continue;
            _pc?.addCandidate(
              RTCIceCandidate(
                d['candidate'] as String?,
                d['sdpMid'] as String?,
                (d['sdpMLineIndex'] as num?)?.toInt(),
              ),
            );
          }
        }
      });
    } catch (_) {
      if (!_disposed) _stateController.add('Mic unavailable');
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
    final tracks = _localStream?.getAudioTracks() ?? const <MediaStreamTrack>[];
    for (final track in tracks) {
      await Helper.setMicrophoneMute(muted, track);
    }
  }

  Future<void> setSpeaker(bool speakerOn) async {
    if (kIsWeb) return;
    try {
      await Helper.setSpeakerphoneOn(speakerOn);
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
    await _candSub?.cancel();
    for (final track in _localStream?.getTracks() ?? const <MediaStreamTrack>[]) {
      await track.stop();
    }
    await _localStream?.dispose();
    await _pc?.close();
    await _stateController.close();
  }
}
