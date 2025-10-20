import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlaySettings {
  final String signalingURL;
  final String applicationName;
  final String streamName;
  final bool playStart;
  final bool playStarting;
  final bool playStop;
  final bool playStopping;

  PlaySettings({
    this.signalingURL = '',
    this.applicationName = '',
    this.streamName = '',
    this.playStart = false,
    this.playStarting = false,
    this.playStop = false,
    this.playStopping = false,
  });

  PlaySettings copyWith({
    String? signalingURL,
    String? applicationName,
    String? streamName,
    bool? playStart,
    bool? playStarting,
    bool? playStop,
    bool? playStopping,
  }) {
    return PlaySettings(
      signalingURL: signalingURL ?? this.signalingURL,
      applicationName: applicationName ?? this.applicationName,
      streamName: streamName ?? this.streamName,
      playStart: playStart ?? this.playStart,
      playStarting: playStarting ?? this.playStarting,
      playStop: playStop ?? this.playStop,
      playStopping: playStopping ?? this.playStopping,
    );
  }
}

class PlaySettingsNotifier extends StateNotifier<PlaySettings> {
  PlaySettingsNotifier() : super(PlaySettings());

  void setSignalingURL(String url) {
    state = state.copyWith(signalingURL: url);
  }

  void setApplicationName(String name) {
    state = state.copyWith(applicationName: name);
  }

  void setStreamName(String name) {
    state = state.copyWith(streamName: name);
  }

  void setPlayFlags({
    bool? playStart,
    bool? playStarting,
    bool? playStop,
    bool? playStopping,
  }) {
    state = state.copyWith(
      playStart: playStart,
      playStarting: playStarting,
      playStop: playStop,
      playStopping: playStopping,
    );
  }
}

final playSettingsProvider = StateNotifierProvider<PlaySettingsNotifier, PlaySettings>((ref) {
  return PlaySettingsNotifier();
});