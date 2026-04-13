import 'dart:async';
import 'dart:convert';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'room_hub_service.dart';

class WebRTCService {
  final RoomHubService _hubService;
  final String _roomId;
  final bool _isHost;
  
  // // RTCPeerConnection? _peerConnection; // Unused // Unused field
  MediaStream? _localStream;
  // // MediaStream? _remoteStream; // Unused // Unused field
  
  final Map<String, RTCPeerConnection> _peerConnections = {};
  final Map<String, MediaStream> _remoteStreams = {};
  
  final StreamController<MediaStream> _remoteStreamController =
      StreamController<MediaStream>.broadcast();
  
  Stream<MediaStream> get remoteStream => _remoteStreamController.stream;
  MediaStream? get localStream => _localStream;
  
  final Map<String, dynamic> _iceServers = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
    ]
  };

  final Map<String, dynamic> _mediaConstraints = {
    'audio': true,
    'video': {
      'mandatory': {
        'minWidth': '640',
        'minHeight': '480',
        'minFrameRate': '30',
      },
      'facingMode': 'user',
      'optional': [],
    }
  };

  WebRTCService({
    required RoomHubService hubService,
    required String roomId,
    required bool isHost,
  })  : _hubService = hubService,
        _roomId = roomId,
        _isHost = isHost {
    _setupWebRTCListeners();
  }

  void _setupWebRTCListeners() {
    // Listen for WebRTC offers (for host)
    _hubService.webrtcOffer.listen((data) async {
      final fromConnectionId = data['FromConnectionId'] as String;
      final offer = data['Offer'] as String;
      await _handleOffer(fromConnectionId, offer);
    });

    // Listen for WebRTC answers (for members)
    _hubService.webrtcAnswer.listen((data) async {
      final fromConnectionId = data['FromConnectionId'] as String;
      final answer = data['Answer'] as String;
      await _handleAnswer(fromConnectionId, answer);
    });

    // Listen for ICE candidates
    _hubService.iceCandidate.listen((data) async {
      final fromConnectionId = data['FromConnectionId'] as String;
      final candidate = data['Candidate'] as String;
      await _handleIceCandidate(fromConnectionId, candidate);
    });
  }

  // Initialize as host - capture and broadcast stream
  Future<void> initializeAsHost(RTCVideoRenderer videoRenderer) async {
    try {
      // Create local stream from video renderer's src object
      // For P2P streaming, host will capture the video stream
      _localStream = await navigator.mediaDevices.getUserMedia(_mediaConstraints);
      
      // Debug print removed
      
      // Notify room that host stream is ready
      // Note: Add this method to RoomHubService if needed
      // await _hubService.notifyStreamReady(_roomId);
    } catch (e) {
      // Debug print removed
    }
  }

  // Initialize as member - receive stream from host
  Future<void> initializeAsMember(String hostConnectionId) async {
    try {
      final peerConnection = await _createPeerConnection(hostConnectionId);
      _peerConnections[hostConnectionId] = peerConnection;

      // Create and send offer to host
      final offer = await peerConnection.createOffer();
      await peerConnection.setLocalDescription(offer);

      final offerJson = jsonEncode({
        'type': offer.type,
        'sdp': offer.sdp,
      });

      await _hubService.sendWebRTCOffer(_roomId, hostConnectionId, offerJson);
      // Debug print removed
    } catch (e) {
      // Debug print removed
    }
  }

  Future<RTCPeerConnection> _createPeerConnection(String connectionId) async {
    final peerConnection = await createPeerConnection(_iceServers);

    peerConnection.onIceCandidate = (RTCIceCandidate candidate) async {
      final candidateJson = jsonEncode({
        'candidate': candidate.candidate,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
      });
      await _hubService.sendICECandidate(_roomId, connectionId, candidateJson);
    };

    peerConnection.onTrack = (RTCTrackEvent event) {
      if (event.streams.isNotEmpty) {
        _remoteStreams[connectionId] = event.streams[0];
        _remoteStreamController.add(event.streams[0]);
        // Debug print removed
      }
    };

    peerConnection.onIceConnectionState = (RTCIceConnectionState state) {
      // Debug print removed
      if (state == RTCIceConnectionState.RTCIceConnectionStateDisconnected ||
          state == RTCIceConnectionState.RTCIceConnectionStateFailed) {
        _handlePeerDisconnection(connectionId);
      }
    };

    // If host, add local stream tracks
    if (_isHost && _localStream != null) {
      _localStream!.getTracks().forEach((track) {
        peerConnection.addTrack(track, _localStream!);
      });
    }

    return peerConnection;
  }

  Future<void> _handleOffer(String fromConnectionId, String offerJson) async {
    try {
      final offerData = jsonDecode(offerJson);
      final offer = RTCSessionDescription(offerData['sdp'], offerData['type']);

      final peerConnection = await _createPeerConnection(fromConnectionId);
      _peerConnections[fromConnectionId] = peerConnection;

      await peerConnection.setRemoteDescription(offer);

      final answer = await peerConnection.createAnswer();
      await peerConnection.setLocalDescription(answer);

      final answerJson = jsonEncode({
        'type': answer.type,
        'sdp': answer.sdp,
      });

      await _hubService.sendWebRTCAnswer(_roomId, fromConnectionId, answerJson);
      // Debug print removed
    } catch (e) {
      // Debug print removed
    }
  }

  Future<void> _handleAnswer(String fromConnectionId, String answerJson) async {
    try {
      final answerData = jsonDecode(answerJson);
      final answer = RTCSessionDescription(answerData['sdp'], answerData['type']);

      final peerConnection = _peerConnections[fromConnectionId];
      if (peerConnection != null) {
        await peerConnection.setRemoteDescription(answer);
        // Debug print removed
      }
    } catch (e) {
      // Debug print removed
    }
  }

  Future<void> _handleIceCandidate(String fromConnectionId, String candidateJson) async {
    try {
      final candidateData = jsonDecode(candidateJson);
      final candidate = RTCIceCandidate(
        candidateData['candidate'],
        candidateData['sdpMid'],
        candidateData['sdpMLineIndex'],
      );

      final peerConnection = _peerConnections[fromConnectionId];
      if (peerConnection != null) {
        await peerConnection.addCandidate(candidate);
      }
    } catch (e) {
      // Debug print removed
    }
  }

  void _handlePeerDisconnection(String connectionId) {
    _peerConnections[connectionId]?.close();
    _peerConnections.remove(connectionId);
    _remoteStreams.remove(connectionId);
    // Debug print removed
  }

  // Add new member connection (host only)
  Future<void> handleNewMember(String memberConnectionId) async {
    if (!_isHost) return;

    try {
      final peerConnection = await _createPeerConnection(memberConnectionId);
      _peerConnections[memberConnectionId] = peerConnection;
      // Debug print removed
    } catch (e) {
      // Debug print removed
    }
  }

  // Remove member connection
  Future<void> removeMemberConnection(String connectionId) async {
    _peerConnections[connectionId]?.close();
    _peerConnections.remove(connectionId);
    _remoteStreams.remove(connectionId);
  }

  Future<void> dispose() async {
    for (var connection in _peerConnections.values) {
      await connection.close();
    }
    _peerConnections.clear();
    _remoteStreams.clear();

    await _localStream?.dispose();
    await _remoteStreamController.close();
  }
}
