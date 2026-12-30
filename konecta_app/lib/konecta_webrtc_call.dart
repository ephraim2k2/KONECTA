import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'metered_ice_config.dart';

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
  final List<MediaStream> _remoteStreams = [];
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _callSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _candSub;

  String? _rideId;
  String? _callId;
  bool _disposed = false;
  bool _remoteDescriptionSet = false;
  final List<RTCIceCandidate> _pendingRemoteCandidates = [];

  bool _speakerOn = true;
  bool _connectedReported = false;
  bool _hasTurnConfigured = false;

  final ValueNotifier<String> diagnostics =
      ValueNotifier<String>('ICE: starting');
  String _iceState = 'new';
  int _hostCands = 0;
  int _srflxCands = 0;
  int _relayCands = 0;
  String _signalError = '';

  final _stateController = StreamController<String>.broadcast();
  Stream<String> get stateStream => _stateController.stream;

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
    final turnNote =
        _hasTurnConfigured ? '' : ' · Add Metered key in Super Admin';
    final err = _signalError.isEmpty ? '' : ' · $_signalError';
    diagnostics.value =
        'ICE: $_iceState · host $_hostCands · stun $_srflxCands · relay $_relayCands$turnNote$err';
  }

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

  Future<Map<String, dynamic>> _loadMeteredIceConfig() async {
    Map<String, dynamic>? meteredDoc;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('pricing')
          .doc('metered')
          .get()
          .timeout(const Duration(seconds: 3));
      meteredDoc = snap.data();
    } catch (_) {}

    final built = await MeteredIceConfig.buildConfig(firestoreDoc: meteredDoc);
    _hasTurnConfigured = built.hasTurn;
    _updateDiag();
    return built.config;
  }

  Future<MediaStream> _openMicrophoneStream() async {
    if (!kIsWeb) {
      try {
        await Helper.setAndroidAudioConfiguration(
          AndroidAudioConfiguration.communication,
        );
      } catch (_) {}
    }
    try {
      return await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': false,
      });
    } catch (_) {
      return navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': false,
      });
    }
  }

  void _applySpeakerRoute() {
    if (kIsWeb) return;
    Helper.setSpeakerphoneOn(_speakerOn).catchError((_) {});
  }

  void _markConnected() {
    if (_disposed) return;
    _stateController.add('Connected');
    if (!_connectedReported) {
      _connectedReported = true;
      _applySpeakerRoute();
    }
  }

  void _attachConnectionCallbacks(RTCPeerConnection pc) {
    pc.onTrack = (RTCTrackEvent event) {
      if (event.track.kind == 'audio') {
        event.track.enabled = true;
      }
      for (final stream in event.streams) {
        if (!_remoteStreams.contains(stream)) {
          _remoteStreams.add(stream);
        }
        for (final track in stream.getAudioTracks()) {
          track.enabled = true;
        }
      }
      _applySpeakerRoute();
    };

    pc.onAddStream = (MediaStream stream) {
      if (!_remoteStreams.contains(stream)) {
        _remoteStreams.add(stream);
      }
      for (final track in stream.getAudioTracks()) {
        track.enabled = true;
      }
      _applySpeakerRoute();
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
      _iceState = state
          .toString()
          .split('.')
          .last
          .replaceFirst('RTCIceConnectionState', '');
      _updateDiag();
      if (state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
          state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
        _markConnected();
      } else if (state == RTCIceConnectionState.RTCIceConnectionStateFailed) {
        _stateController.add(
          _hasTurnConfigured
              ? 'Network blocked (ICE failed)'
              : 'Configure Metered TURN in Super Admin',
        );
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

  Future<void> _endStaleRingingCallsFromMe(String rideId, String myUid) async {
    try {
      final prev = await _callsRef(rideId)
          .where('status', isEqualTo: 'ringing')
          .get();
      for (final d in prev.docs) {
        if (d.data()['callerId'] == myUid) {
          await d.reference.update({
            'status': 'ended',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    } catch (_) {}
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

      await _endStaleRingingCallsFromMe(rideId, uid);
      final iceConfig = await _loadMeteredIceConfig();
      if (_disposed) return;

      _localStream = await _openMicrophoneStream();
      _applySpeakerRoute();

      _pc = await createPeerConnection(iceConfig);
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
          callDoc.collection('callerCandidates').add(payload).then(
            (_) {},
            onError: (Object _) {
              _signalError = 'signal write denied';
              _updateDiag();
            },
          );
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
          if (!_disposed && !_connectedReported) {
            _stateController.add('Connecting audio…');
          }
        }
      });

      _candSub =
          callDoc.collection('calleeCandidates').snapshots().listen((s) async {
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
      if (data == null || data['status'] == 'ended') {
        if (!_disposed) _stateController.add('Ended');
        return;
      }
      final offer = data['offer'] as Map<String, dynamic>?;
      if (offer == null) return;

      final iceConfig = await _loadMeteredIceConfig();
      if (_disposed) return;

      _localStream = await _openMicrophoneStream();
      _applySpeakerRoute();

      _pc = await createPeerConnection(iceConfig);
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
        }).then(
          (_) {},
          onError: (Object _) {
            _signalError = 'signal write denied';
            _updateDiag();
          },
        );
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

      _candSub =
          callDoc.collection('callerCandidates').snapshots().listen((s) async {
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
    return FirebaseFirestore.instance
        .collection('rides')
        .doc(rideId)
        .collection('calls')
        .where('status', isEqualTo: 'ringing')
        .snapshots()
        .map((snap) {
          final myUid = FirebaseAuth.instance.currentUser?.uid;
          final candidates =
              snap.docs.where((doc) {
                final callerId = doc.data()['callerId'] as String? ?? '';
                return callerId.isNotEmpty && callerId != myUid;
              }).toList()..sort((a, b) {
                final ta =
                    (a.data()['createdAt'] as Timestamp?)
                        ?.millisecondsSinceEpoch ??
                    0;
                final tb =
                    (b.data()['createdAt'] as Timestamp?)
                        ?.millisecondsSinceEpoch ??
                    0;
                return tb.compareTo(ta);
              });

          if (candidates.isEmpty) return null;
          final newest = candidates.first;
          final d = newest.data();
          return IncomingVoiceCall(
            callId: newest.id,
            rideId: rideId,
            callerId: d['callerId'] as String? ?? '',
            callerRole: d['callerRole'] as String? ?? 'rider',
          );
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
      try {
        await Helper.setMicrophoneMute(muted, track);
      } catch (_) {
        track.enabled = !muted;
      }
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
    for (final track
        in _localStream?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      try {
        await track.stop();
      } catch (_) {}
    }
    await _localStream?.dispose();
    _remoteStreams.clear();
    await _pc?.close();
    await _stateController.close();
  }
}
