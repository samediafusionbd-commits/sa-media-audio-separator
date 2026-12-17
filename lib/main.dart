import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const serverUrl = 'http://YOUR_SERVER_IP:8000';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SA Media Audio Separator',
        theme: ThemeData(colorSchemeSeed: Colors.deepPurple, useMaterial3: true),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final player = AudioPlayer();
  String status = 'Pick a song to begin';
  String? job;
  bool busy = false;
  final stems = ['vocals', 'drums', 'bass', 'other'];

  Future<void> pickAndSeparate() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (res == null || res.files.single.path == null) return;
    setState(() { busy = true; status = 'Separating... this can take a few minutes'; job = null; });
    try {
      final req = http.MultipartRequest('POST', Uri.parse('$serverUrl/separate'));
      req.files.add(await http.MultipartFile.fromPath('file', res.files.single.path!));
      final streamed = await req.send();
      final body = await streamed.stream.bytesToString();
      if (streamed.statusCode != 200) throw Exception('Server error');
      setState(() { job = jsonDecode(body)['job']; status = 'Done. Tap a track to play.'; });
    } catch (e) {
      setState(() => status = 'Something went wrong: $e');
    } finally {
      setState(() => busy = false);
    }
  }

  Future<void> play(String name) async {
    await player.stop();
    await player.play(UrlSource('$serverUrl/stem/$job/$name'));
  }

  @override
  void dispose() { player.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('SA Media Audio Separator')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            FilledButton.icon(
              onPressed: busy ? null : pickAndSeparate,
              icon: const Icon(Icons.upload_file),
              label: const Text('Choose audio'),
            ),
            const SizedBox(height: 16),
            if (busy) const LinearProgressIndicator(),
            Text(status),
            const SizedBox(height: 16),
            if (job != null)
              for (final s in stems)
                ListTile(
                  leading: const Icon(Icons.music_note),
                  title: Text(s[0].toUpperCase() + s.substring(1)),
                  trailing: IconButton(icon: const Icon(Icons.play_arrow), onPressed: () => play(s)),
                ),
          ]),
        ),
      );
}
