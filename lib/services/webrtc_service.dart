import 'dart:async';
import 'dart:convert';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import '../providers/play_settings_provider.dart';

class WebRTCService {
  int _repeaterRetryCount = 0;
  String _sessionId = '[empty]';
  
  final Function(String)? onError;
  final Function(MediaStreamTrack)? onAudioTrack;
  final Function(MediaStreamTrack)? onVideoTrack;
  final Function(bool)? onConnectionStateChange;
  final Function(RTCPeerConnection)? onPeerConnectionCreated;
  final Function(WebSocketChannel)? onWebsocketCreated;

  WebRTCService({
    this.onError,
    this.onAudioTrack,
    this.onVideoTrack,
    this.onConnectionStateChange,
    this.onPeerConnectionCreated,
    this.onWebsocketCreated,
  });

  Map<String, dynamic> _getStreamInfo(PlaySettings settings) {
    return {
      'applicationName': settings.applicationName,
      'streamName': settings.streamName,
      'sessionId': _sessionId,
    };
  }

  Map<String, dynamic> _getUserData(PlaySettings settings) {
    return {'param1': 'value1'};
  }

  String _mungeSDPPlay(String sdp) {
    String mungedSDP = sdp;
    
    if (!mungedSDP.contains('c=IN IP4')) {
      mungedSDP = mungedSDP.replaceAll('m=video', 'c=IN IP4 0.0.0.0\r\nm=video');
      mungedSDP = mungedSDP.replaceAll('m=audio', 'c=IN IP4 0.0.0.0\r\nm=audio');
    }
    
    print('Munged SDP: $mungedSDP');
    return mungedSDP;
  }

  void _websocketSendPlayGetOffer(PlaySettings settings, WebSocketChannel websocket) {
    final message = {
      'direction': 'play',
      'command': 'getOffer',
      'streamInfo': _getStreamInfo(settings),
      'userData': _getUserData(settings),
    };
    
    websocket.sink.add(json.encode(message));
  }

  Future<void> startPlay(
    PlaySettings settings,
    WebSocketChannel? existingWebsocket,
  ) async {
    try {
      WebSocketChannel? websocket = existingWebsocket;
      
      if (websocket == null) {
        websocket = WebSocketChannel.connect(Uri.parse(settings.signalingURL));
        onWebsocketCreated?.call(websocket);
      }

      _repeaterRetryCount = 0;

      // Esperar a que el websocket esté listo
      await Future.delayed(const Duration(milliseconds: 100));

      // Crear PeerConnection
      final configuration = {
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'},
        ]
      };

      final peerConnection = await createPeerConnection(configuration);
      onPeerConnectionCreated?.call(peerConnection);

      // Configurar listeners del PeerConnection
      peerConnection.onTrack = (event) {
        print('=== onTrack event ===');
        print('Track kind: ${event.track.kind}');
        print('Track id: ${event.track.id}');
        print('Track enabled: ${event.track.enabled}');
        
        if (event.track.kind == 'audio') {
          onAudioTrack?.call(event.track);
        } else if (event.track.kind == 'video') {
          onVideoTrack?.call(event.track);
        }
      };

      peerConnection.onIceCandidate = (candidate) {
        print('=== ICE candidate event ===');
        if (candidate.candidate != null) {
          print('New ICE candidate: ${candidate.candidate}');
        } else {
          print('ICE gathering complete');
        }
      };

      peerConnection.onIceConnectionState = (state) {
        print('=== ICE connection state === $state');
      };

      peerConnection.onConnectionState = (state) {
        print('=== Connection state changed === $state');
        
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          onConnectionStateChange?.call(true);
        } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
                   state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
                   state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
          onConnectionStateChange?.call(false);
        }
      };

      // Escuchar mensajes del websocket
      websocket.stream.listen(
        (message) async {
          await _handleWebsocketMessage(
            message,
            settings,
            peerConnection,
            websocket!,
          );
        },
        onError: (error) {
          print('Websocket error: $error');
          onError?.call('Websocket Error: $error');
        },
      );

      // Enviar getOffer
      _websocketSendPlayGetOffer(settings, websocket);

    } catch (e) {
      print('Error in startPlay: $e');
      onError?.call('Error: $e');
    }
  }

  Future<void> _handleWebsocketMessage(
    dynamic message,
    PlaySettings settings,
    RTCPeerConnection peerConnection,
    WebSocketChannel websocket,
  ) async {
    try {
      final msgJSON = json.decode(message);
      final msgStatus = msgJSON['status'] as int;
      
      print('websocketOnMessage: $msgStatus');
      print(msgJSON);

      if (msgStatus == 514 || msgStatus == 504) {
        // Repeater stream not ready
        _repeaterRetryCount++;
        
        if (_repeaterRetryCount < 10) {
          await Future.delayed(const Duration(seconds: 1));
          _websocketSendPlayGetOffer(settings, websocket);
        } else {
          onError?.call('Live stream repeater timeout: ${settings.streamName}');
          await stopPlay(peerConnection, websocket);
        }
      } else if (msgStatus != 200) {
        onError?.call(msgJSON['statusDescription'] ?? 'Unknown error');
        await stopPlay(peerConnection, websocket);
      } else {
        final streamInfoResponse = msgJSON['streamInfo'];
        if (streamInfoResponse != null) {
          _sessionId = streamInfoResponse['sessionId'];
        }

        if (msgJSON['sdp'] != null) {
          final sdpMap = msgJSON['sdp'];
          sdpMap['sdp'] = _mungeSDPPlay(sdpMap['sdp']);
          
          print('=== Setting Remote Description ===');
          print('Original SDP type: ${sdpMap['type']}');
          print('Processed SDP: ${sdpMap['sdp']}');

          final remoteDescription = RTCSessionDescription(
            sdpMap['sdp'],
            sdpMap['type'],
          );

          await peerConnection.setRemoteDescription(remoteDescription);
          print('Remote description set successfully');

          final answer = await peerConnection.createAnswer();
          print('Answer created: ${answer.sdp}');
          
          await peerConnection.setLocalDescription(answer);

          final responseMessage = {
            'direction': 'play',
            'command': 'sendResponse',
            'streamInfo': _getStreamInfo(settings),
            'sdp': answer.toMap(),
            'userData': _getUserData(settings),
          };

          websocket.sink.add(json.encode(responseMessage));
        }

        final iceCandidates = msgJSON['iceCandidates'];
        if (iceCandidates != null) {
          for (var candidate in iceCandidates) {
            print('Adding ICE candidate: $candidate');
            try {
              await peerConnection.addCandidate(
                RTCIceCandidate(
                  candidate['candidate'],
                  candidate['sdpMid'],
                  candidate['sdpMLineIndex'],
                ),
              );
              print('ICE candidate added successfully');
            } catch (err) {
              print('Error adding ICE candidate: $err');
            }
          }
        }
      }
    } catch (e) {
      print('Error handling websocket message: $e');
      onError?.call('Error handling message: $e');
    }
  }

  Future<void> stopPlay(
    RTCPeerConnection? peerConnection,
    WebSocketChannel? websocket,
  ) async {
    if (peerConnection != null) {
      await peerConnection.close();
    }

    if (websocket != null) {
      await websocket.sink.close(status.normalClosure);
    }

    onConnectionStateChange?.call(false);
  }
}