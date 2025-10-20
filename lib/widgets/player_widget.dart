import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../providers/play_settings_provider.dart';
import '../providers/webrtc_play_provider.dart';
import '../services/webrtc_service.dart';

class PlayerWidget extends ConsumerStatefulWidget {
  const PlayerWidget({super.key});

  @override
  ConsumerState<PlayerWidget> createState() => _PlayerWidgetState();
}

class _PlayerWidgetState extends ConsumerState<PlayerWidget> {
  final RTCVideoRenderer _renderer = RTCVideoRenderer();
  WebRTCService? _webrtcService;
  bool _rendererInitialized = false;
  bool _isMuted = false;
  bool _isAudioOnly = false;
  bool _isVideoPaused = false;

  @override
  void initState() {
    super.initState();
    _initRenderer();
  }

  Future<void> _initRenderer() async {
    await _renderer.initialize();
    setState(() {
      _rendererInitialized = true;
    });
  }

  @override
  void dispose() {
    _renderer.dispose();
    super.dispose();
  }

  void _handlePlayStart() async {
    final settings = ref.read(playSettingsProvider);
    final webrtcState = ref.read(webrtcPlayProvider);
    
    if (settings.playStart && !settings.playStarting && !webrtcState.connected) {
      ref.read(playSettingsProvider.notifier).setPlayFlags(
        playStart: false,
        playStarting: true,
      );

      _webrtcService = WebRTCService(
        onError: (error) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $error')),
          );
        },
        onAudioTrack: (track) {
          print('Audio track received: ${track.id}');
          ref.read(webrtcPlayProvider.notifier).setAudioTrack(track);
          _updateMediaStream();
        },
        onVideoTrack: (track) {
          print('Video track received: ${track.id}');
          ref.read(webrtcPlayProvider.notifier).setVideoTrack(track);
          _updateMediaStream();
        },
        onConnectionStateChange: (connected) {
          ref.read(webrtcPlayProvider.notifier).setConnected(connected);
        },
        onPeerConnectionCreated: (peerConnection) {
          ref.read(webrtcPlayProvider.notifier).setPeerConnection(peerConnection);
        },
        onWebsocketCreated: (websocket) {
          ref.read(webrtcPlayProvider.notifier).setWebsocket(websocket);
        },
      );

      await _webrtcService!.startPlay(settings, webrtcState.websocket);
    }
  }

  void _handlePlayStop() async {
    final settings = ref.read(playSettingsProvider);
    final webrtcState = ref.read(webrtcPlayProvider);
    
    if (settings.playStop && !settings.playStopping && webrtcState.connected) {
      ref.read(playSettingsProvider.notifier).setPlayFlags(
        playStop: false,
        playStopping: true,
      );

      if (_webrtcService != null) {
        await _webrtcService!.stopPlay(
          webrtcState.peerConnection,
          webrtcState.websocket,
        );
      }

      // Limpiar el renderer
      _renderer.srcObject = null;
      
      // Limpiar el estado
      ref.read(webrtcPlayProvider.notifier).setAudioTrack(null);
      ref.read(webrtcPlayProvider.notifier).setVideoTrack(null);
      ref.read(webrtcPlayProvider.notifier).setMediaStream(null);
    }
  }

  void _updateMediaStream() async {
    final webrtcState = ref.read(webrtcPlayProvider);
    
    if (webrtcState.connected && _rendererInitialized) {
      await Future.delayed(const Duration(milliseconds: 100));
      
      final stream = await createLocalMediaStream('local_stream');
      
      if (webrtcState.videoTrack != null && !_isAudioOnly) {
        print('Adding video track to stream');
        await stream.addTrack(webrtcState.videoTrack!);
        // Aplicar estado de pausa de video
        webrtcState.videoTrack!.enabled = !_isVideoPaused;
      }
      
      if (webrtcState.audioTrack != null) {
        print('Adding audio track to stream');
        await stream.addTrack(webrtcState.audioTrack!);
        // Aplicar estado de mute
        webrtcState.audioTrack!.enabled = !_isMuted;
      }

      print('Setting srcObject with ${stream.getTracks().length} tracks');
      _renderer.srcObject = stream;
      
      ref.read(webrtcPlayProvider.notifier).setMediaStream(stream);
      
      setState(() {});
    }
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
    });
    
    final webrtcState = ref.read(webrtcPlayProvider);
    if (webrtcState.audioTrack != null) {
      webrtcState.audioTrack!.enabled = !_isMuted;
    }
  }

  void _toggleAudioOnly() {
    setState(() {
      _isAudioOnly = !_isAudioOnly;
    });
    
    _updateMediaStream();
  }

  void _toggleVideoPause() {
    setState(() {
      _isVideoPaused = !_isVideoPaused;
    });
    
    final webrtcState = ref.read(webrtcPlayProvider);
    if (webrtcState.videoTrack != null) {
      webrtcState.videoTrack!.enabled = !_isVideoPaused;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PlaySettings>(playSettingsProvider, (previous, next) {
      if (next.playStart && !next.playStarting) {
        _handlePlayStart();
      }
      if (next.playStarting && ref.read(webrtcPlayProvider).connected) {
        ref.read(playSettingsProvider.notifier).setPlayFlags(playStarting: false);
      }
      if (next.playStop && !next.playStopping) {
        _handlePlayStop();
      }
      if (next.playStopping && !ref.read(webrtcPlayProvider).connected) {
        ref.read(playSettingsProvider.notifier).setPlayFlags(playStopping: false);
      }
    });

    ref.listen<WebrtcPlayState>(webrtcPlayProvider, (previous, next) {
      if (next.audioTrack != null || next.videoTrack != null) {
        _updateMediaStream();
      }
    });

    final isConnected = ref.watch(webrtcPlayProvider.select((state) => state.connected));

    return Stack(
      children: [
        Container(
          color: Colors.black,
          child: isConnected && _rendererInitialized
              ? _isAudioOnly
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.music_note,
                            size: 100,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Audio Only Mode',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Video hidden',
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RTCVideoView(
                      _renderer,
                      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
                      mirror: false,
                    )
              : Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.play_circle_outline,
                        size: 80,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No stream playing',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        
        // Controles flotantes
        if (isConnected)
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Botón Mute/Unmute
                  _buildControlButton(
                    icon: _isMuted ? Icons.volume_off : Icons.volume_up,
                    label: _isMuted ? 'Unmute' : 'Mute',
                    onPressed: _toggleMute,
                    color: _isMuted ? Colors.red : Colors.white,
                  ),
                  
                  // Botón Audio Only
                  _buildControlButton(
                    icon: _isAudioOnly ? Icons.videocam : Icons.videocam_off,
                    label: _isAudioOnly ? 'Show Video' : 'Audio Only',
                    onPressed: _toggleAudioOnly,
                    color: _isAudioOnly ? Colors.orange : Colors.white,
                  ),
                  
                  // Botón Pausar/Reanudar Video
                  _buildControlButton(
                    icon: _isVideoPaused ? Icons.play_arrow : Icons.pause,
                    label: _isVideoPaused ? 'Resume' : 'Pause',
                    onPressed: _toggleVideoPause,
                    color: _isVideoPaused ? Colors.blue : Colors.white,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(icon, color: color, size: 28),
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: Colors.white.withOpacity(0.2),
            padding: const EdgeInsets.all(12),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}