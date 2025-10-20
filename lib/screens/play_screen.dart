import 'package:flutter/material.dart';
import '../widgets/player_widget.dart';
import '../widgets/play_settings_form.dart';

class PlayScreen extends StatelessWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WebRTC Player'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Diseño responsive
          if (constraints.maxWidth > 900) {
            // Desktop/Tablet landscape - diseño horizontal
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    child: const PlayerWidget(),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: SingleChildScrollView(
                    child: const PlaySettingsForm(),
                  ),
                ),
              ],
            );
          } else {
            // Mobile/Tablet portrait - diseño vertical
            return SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    height: 300,
                    child: const PlayerWidget(),
                  ),
                  const PlaySettingsForm(),
                ],
              ),
            );
          }
        },
      ),
    );
  }
}