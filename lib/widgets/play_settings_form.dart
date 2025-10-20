import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/play_settings_provider.dart';
import '../providers/webrtc_play_provider.dart';
import '../services/storage_service.dart';

class PlaySettingsForm extends ConsumerStatefulWidget {
  const PlaySettingsForm({super.key});

  @override
  ConsumerState<PlaySettingsForm> createState() => _PlaySettingsFormState();
}

class _PlaySettingsFormState extends ConsumerState<PlaySettingsForm> {
  final _storageService = StorageService();
  
  final _signalingURLController = TextEditingController();
  final _applicationNameController = TextEditingController();
  final _streamNameController = TextEditingController();

  final Map<String, String> _urlParametersMap = {
    'signalingURL': 'playSignalingURL',
    'applicationName': 'playApplicationName',
    'streamName': 'playStreamName',
  };

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final savedValues = await _storageService.getValues();
    
    // Cargar desde storage
    final signalingURL = savedValues['playSignalingURL'] ?? '';
    final applicationName = savedValues['playApplicationName'] ?? '';
    final streamName = savedValues['playStreamName'] ?? '';

    setState(() {
      _signalingURLController.text = signalingURL;
      _applicationNameController.text = applicationName;
      _streamNameController.text = streamName;
    });

    // Actualizar provider
    final notifier = ref.read(playSettingsProvider.notifier);
    notifier.setSignalingURL(signalingURL);
    notifier.setApplicationName(applicationName);
    notifier.setStreamName(streamName);
  }

  Future<void> _saveSettings() async {
    final values = {
      'playSignalingURL': _signalingURLController.text,
      'playApplicationName': _applicationNameController.text,
      'playStreamName': _streamNameController.text,
    };
    await _storageService.setValues(values);
  }

  @override
  void dispose() {
    _signalingURLController.dispose();
    _applicationNameController.dispose();
    _streamNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playSettings = ref.watch(playSettingsProvider);
    final webrtcState = ref.watch(webrtcPlayProvider);
    final isConnected = webrtcState.connected;

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Play Settings',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            
            // Signaling URL
            TextField(
              controller: _signalingURLController,
              decoration: const InputDecoration(
                labelText: 'Signaling URL',
                hintText: 'wss://[ssl-certificate-domain-name]/webrtc-session.json',
                border: OutlineInputBorder(),
              ),
              maxLength: 1024,
              onChanged: (value) {
                ref.read(playSettingsProvider.notifier).setSignalingURL(value);
                _saveSettings();
              },
            ),
            const SizedBox(height: 16),
            
            // Application Name y Stream Name
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _applicationNameController,
                    decoration: const InputDecoration(
                      labelText: 'Application Name',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 256,
                    onChanged: (value) {
                      ref.read(playSettingsProvider.notifier).setApplicationName(value);
                      _saveSettings();
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _streamNameController,
                    decoration: const InputDecoration(
                      labelText: 'Stream Name',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 256,
                    onChanged: (value) {
                      ref.read(playSettingsProvider.notifier).setStreamName(value);
                      _saveSettings();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Botón Play/Stop
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: playSettings.playStarting
                    ? null
                    : () {
                        if (!isConnected) {
                          ref.read(playSettingsProvider.notifier).setPlayFlags(
                            playStart: true,
                          );
                        } else {
                          ref.read(playSettingsProvider.notifier).setPlayFlags(
                            playStop: true,
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: isConnected ? Colors.red : Colors.blue,
                ),
                child: Text(
                  isConnected ? 'Stop' : 'Play',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}