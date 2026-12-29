import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, ValueNotifier;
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
  bool _remoteDescriptionSet = false;
  final List<RTCIceCandidate> _pendingRemoteCandidates = [];

  // Speaker is ON by default so two phones on a table can actually be heard.
  bool _speakerOn = true;
  bool _connectedReported = false;

  // Live connection diagnostics shown on the call screen.
  final ValueNotifier<String> diagnostics = ValueNotifier<String>('ICE: starting');
  String _iceState = 'new';
  int _hostCands = 0;
  int _srflxCands = 0;
  int _relayCands = 0;
  String _signalError = '';

  void _noteLocalCandidate(String? c) {
    if (c == null) return;
    if (c.contains(' typ relay')) {
      _relayCands++;
    } else if (c.contains(' typ srflx')) {
      _srflxCands++;
    } else if (c.contains(' typ host')) {
      _hostCands++;
    }
    _updateDiag();
  }

  void _updateDiag() {
    if (_disposed) return;
    final err = _signalError.isEmpty ? '' : ' · $_signalError';
    diagnostics.value =
        'ICE: $_iceState · host $_hostCands · stun $_srflxCands · relay $_relayCands$err';
  }

  final _stateController = StreamController<String>.broadcast();
  Stream<String> get stateStream => _stateController.stream;

  static const Map<String, dynamic> _iceConfig = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
      {'urls': 'stun:stun3.l.google.com:19302'},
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

  void _markConnected() {
    if (_disposed) return;
    _stateController.add('Connected');
    if (!kIsWeb && !_connectedReported) {
      _connectedReported = true;
      Helper.setSpeakerphoneOn(_speakerOn).catchError((_) {});
    }
  }

  void _attachConnectionCallbacks(RTCPeerConnection pc) {
    pc.onTrack = (RTCTrackEvent event) {
      if (event.track.kind == 'audio') {
        event.track.enabled = true;
      }
      for (final stream in event.streams) {
        for (final track in stream.getAudioTracks()) {
          track.enabled = true;
        }
      }
    };

    pc.onAddStream = (MediaStream stream) {
      for (final track in stream.getAudioTracks()) {
        track.enabled = true;
      }
    };

    pc.onConnectionState = (RTCPeerConnectionState state) {
      if (_disposed) return;
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        _markConnected();
      } else if (state ==
              RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        _stateController.add('Ended');
      }
    };

    pc.onIceConnectionState = (RTCIceConnectionState state) {
      if (_disposed) return;
      _iceState = state.toString().split('.').last.replaceFirst('RTCIceConnectionState', '');
      _updateDiag();
      if (state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
          state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
        _markConnected();
      } else if (state == RTCIceConnectionState.RTCIceConnectionStateFailed) {
        _stateController.add('Network blocked (ICE failed)');
      }
    };
  }

  Future<void> _flushPendingCandidates() async {
    if (!_remoteDescriptionSet || _pc == null) return;
    final queued = List<RTCIceCandidate>.from(_pendingRemoteCandidates);
    _pendingRemoteCandidates.clear();
    for (final c in queued) {
      try {
        await _pc!.addCandidate(c);
      } catch (_) {}
    }
  }

  Future<void> _addOrQueueCandidate(RTCIceCandidate candidate) async {
    if (_remoteDescriptionSet && _pc != null) {
      try {
        await _pc!.addCandidate(candidate);
      } catch (_) {}
    } else {
      _pendingRemoteCandidates.add(candidate);
    }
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
    _remoteDescriptionSet = false;
    _pendingRemoteCandidates.clear();
    _stateController.add('Requesting mic…');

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
      _attachConnectionCallbacks(_pc!);

      for (final track in _localStream!.getAudioTracks()) {
        track.enabled = true;
        await _pc!.addTrack(track, _localStream!);
      }

      final callDoc = _callsRef(rideId).doc();
      _callId = callDoc.id;

      final localIceQueue = <Map<String, dynamic>>[];
      var callDocCreated = false;

      _pc!.onIceCandidate = (RTCIceCandidate candidate) {
        if (candidate.candidate == null || _disposed) return;
        _noteLocalCandidate(candidate.candidate);
        final payload = {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        };
        if (callDocCreated) {
          callDoc.collection('callerCandidates').add(payload).then((_) {}, onError: (Object _) {
            _signalError = 'signal write denied';
            _updateDiag();
          });
        } else {
          localIceQueue.add(payload);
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
      callDocCreated = true;
      for (final item in localIceQueue) {
        await callDoc.collection('callerCandidates').add(item);
      }
      localIceQueue.clear();
      if (!_disposed) _stateController.add('Ringing…');

      _callSub = callDoc.snapshots().listen((snap) async {
        final data = snap.data();
        if (data == null || _disposed) return;
        final status = data['status'] as String?;
        if (status == 'ended') {
          _stateController.add('Ended');
          return;
        }
        final answer = data['answer'] as Map<String, dynamic>?;
        if (!_remoteDescriptionSet && answer != null) {
          await _pc?.setRemoteDescription(
            RTCSessionDescription(
              answer['sdp'] as String?,
              answer['type'] as String?,
            ),
          );
          _remoteDescriptionSet = true;
          await _flushPendingCandidates();
          if (!_disposed) _stateController.add('Connecting audio…');
        }
      });

      _candSub = callDoc.collection('calleeCandidates').snapshots().listen((s) async {
        for (final change in s.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final d = change.doc.data();
            if (d == null) continue;
            await _addOrQueueCandidate(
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
    _remoteDescriptionSet = false;
    _pendingRemoteCandidates.clear();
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
      if (data == null) {
        if (!_disposed) _stateController.add('Call ended');
        return;
      }
      final offer = data['offer'] as Map<String, dynamic>?;
      if (offer == null) return;

      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': false,
      });
      _pc = await createPeerConnection(_iceConfig);
      _attachConnectionCallbacks(_pc!);

      for (final track in _localStream!.getAudioTracks()) {
        track.enabled = true;
        await _pc!.addTrack(track, _localStream!);
      }

      _pc!.onIceCandidate = (RTCIceCandidate candidate) {
        if (candidate.candidate == null || _disposed) return;
        _noteLocalCandidate(candidate.candidate);
        callDoc.collection('calleeCandidates').add({
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        }).then((_) {}, onError: (Object _) {
          _signalError = 'signal write denied';
          _updateDiag();
        });
      };

      await _pc!.setRemoteDescription(
        RTCSessionDescription(
          offer['sdp'] as String?,
          offer['type'] as String?,
        ),
      );
      _remoteDescriptionSet = true;
      await _flushPendingCandidates();

      final answer = await _pc!.createAnswer({'offerToReceiveAudio': true});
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

      _candSub = callDoc.collection('callerCandidates').snapshots().listen((s) async {
        for (final change in s.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final d = change.doc.data();
            if (d == null) continue;
            await _addOrQueueCandidate(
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
    final tracks = _localStream?.getAudioTracks() ?? const <MediaStreamTrack>[];
    for (final track in tracks) {
      await Helper.setMicrophoneMute(muted, track);
    }
  }

  Future<void> setSpeaker(bool speakerOn) async {
    _speakerOn = speakerOn;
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
    for (final track in _localStream?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      await track.stop();
    }
    await _localStream?.dispose();
    await _pc?.close();
    await _stateController.close();
  }
}
