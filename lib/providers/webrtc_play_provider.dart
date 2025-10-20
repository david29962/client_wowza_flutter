import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class WebrtcPlayState {
  final WebSocketChannel? websocket;
  final RTCPeerConnection? peerConnection;
  final bool connected;
  final MediaStreamTrack? audioTrack;
  final MediaStreamTrack? videoTrack;
  final MediaStream? mediaStream;

  WebrtcPlayState({
    this.websocket,
    this.peerConnection,
    this.connected = false,
    this.audioTrack,
    this.videoTrack,
    this.mediaStream,
  });

  WebrtcPlayState copyWith({
    WebSocketChannel? websocket,
    RTCPeerConnection? peerConnection,
    bool? connected,
    MediaStreamTrack? audioTrack,
    MediaStreamTrack? videoTrack,
    MediaStream? mediaStream,
  }) {
    return WebrtcPlayState(
      websocket: websocket ?? this.websocket,
      peerConnection: peerConnection ?? this.peerConnection,
      connected: connected ?? this.connected,
      audioTrack: audioTrack ?? this.audioTrack,
      videoTrack: videoTrack ?? this.videoTrack,
      mediaStream: mediaStream ?? this.mediaStream,
    );
  }
}

class WebrtcPlayNotifier extends StateNotifier<WebrtcPlayState> {
  WebrtcPlayNotifier() : super(WebrtcPlayState());

  void setWebsocket(WebSocketChannel? websocket) {
    state = state.copyWith(websocket: websocket);
  }

  void setPeerConnection(RTCPeerConnection? peerConnection) {
    state = state.copyWith(peerConnection: peerConnection);
  }

  void setConnected(bool connected) {
    state = state.copyWith(connected: connected);
  }

  void setAudioTrack(MediaStreamTrack? audioTrack) {
    state = state.copyWith(audioTrack: audioTrack);
  }

  void setVideoTrack(MediaStreamTrack? videoTrack) {
    state = state.copyWith(videoTrack: videoTrack);
  }

  void setMediaStream(MediaStream? mediaStream) {
    state = state.copyWith(mediaStream: mediaStream);
  }
}

final webrtcPlayProvider = StateNotifierProvider<WebrtcPlayNotifier, WebrtcPlayState>((ref) {
  return WebrtcPlayNotifier();
});