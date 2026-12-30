import 'package:flutter/material.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/listening.dart';

class ListeningScreen extends StatefulWidget {
  const ListeningScreen({super.key});
  @override
  State<ListeningScreen> createState() => _ListeningScreenState();
}

class _ListeningScreenState extends State<ListeningScreen> {
  final service = getIt<Listening>();
  bool yearly = false;
  bool busy = false;

  Future<void> configure() async {
    String? token = '';
    if (!service.connected) {
      String input = '';
      token = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Connect ListenBrainz'),
          content: TextField(
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'User token',
              helperText: 'Send future listens to ListenBrainz',
            ),
            onChanged: (value) => input = value,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, input),
              child: const Text('Connect'),
            ),
          ],
        ),
      );
    }
    if (token == null || !mounted) return;
    setState(() => busy = true);
    try {
      await service.connect(token);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Check your token and connection')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    service.checkpoint();
    final stats = service.stats(DateTime.now(), yearly: yearly);
    final total = stats['Tracks']!.values.fold<int>(0, (a, b) => a + b);
    return Scaffold(
      appBar: AppBar(title: const Text('Listening stats')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('This month')),
              ButtonSegment(value: true, label: Text('This year')),
            ],
            selected: {yearly},
            onSelectionChanged: (set) => setState(() => yearly = set.first),
          ),
          const SizedBox(height: 20),
          Text(
            '${(total / 60000).toStringAsFixed(1)} minutes',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          for (final section in stats.entries) ...[
            const SizedBox(height: 22),
            Text(section.key, style: Theme.of(context).textTheme.titleLarge),
            for (final entry
                in (section.value.entries.toList()
                      ..sort((a, b) => b.value.compareTo(a.value)))
                    .take(10))
              ListTile(
                title: Text(entry.key),
                trailing: Text(
                  '${(entry.value / 60000).toStringAsFixed(1)} min',
                ),
              ),
          ],
          const Divider(),
          ListTile(
            title: const Text('ListenBrainz'),
            subtitle: Text(
              service.connected ? 'Sharing listens' : 'Private on this device',
            ),
            trailing: TextButton(
              onPressed: busy ? null : configure,
              child: Text(service.connected ? 'Disconnect' : 'Connect'),
            ),
          ),
        ],
      ),
    );
  }
}
