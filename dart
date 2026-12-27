import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

class Anime {
  final String id, title, about, url;
  const Anime(this.id, this.title, this.about, this.url);
}

// اطلاعات آزمایشی؛ بعداً از سرور خوانده می‌شود
const sample = 'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';
const animes = [
  Anime('1', 'انیمه آزمایشی اول', 'توضیح کوتاه درباره این اثر.', sample),
  Anime('2', 'انیمه آزمایشی دوم', 'توضیح کوتاه درباره این اثر.', sample),
];

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF3949AB)),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final list = animes.where((a) => a.title.contains(query)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('انیمه‌ها')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
                hintText: 'جستجو', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('چیزی پیدا نشد؛ نام دیگری بنویس.'))
              : ListView(children: [
                  for (final a in list)
                    ListTile(
                      leading: const Icon(Icons.movie, size: 40),
                      title: Text(a.title),
                      subtitle: Text(a.about),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => Player(a))),
                    ),
                ]),
        ),
      ]),
    );
  }
}

class Player extends StatefulWidget {
  final Anime anime;
  const Player(this.anime, {super.key});
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> {
  VideoPlayerController? video;
  bool downloaded = false, busy = false;
  String? error;

  Future<File> localFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/${widget.anime.id}.mp4');
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  // اگر دانلود شده باشد از حافظه گوشی پخش می‌شود
  Future<void> load() async {
    final file = await localFile();
    downloaded = await file.exists();
    if (!mounted) return;
    final c = downloaded
        ? VideoPlayerController.file(file)
        : VideoPlayerController.networkUrl(Uri.parse(widget.anime.url));
    video = c;
    try {
      await c.initialize();
    } catch (_) {
      error = 'ویدیو باز نشد. اینترنت را بررسی کن.';
    }
    if (mounted) setState(() {});
  }

  Future<void> download() async {
    setState(() => busy = true);
    final client = http.Client();
    final file = await localFile();
    final part = File('${file.path}.part');
    try {
      final res = await client
          .send(http.Request('GET', Uri.parse(widget.anime.url)));
      if (res.statusCode != 200) throw Exception();
      await res.stream.pipe(part.openWrite());
      await part.rename(file.path);
      downloaded = true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('دانلود نشد. دوباره تلاش کن.')));
      }
    } finally {
      client.close();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = video;
    return Scaffold(
      appBar: AppBar(title: Text(widget.anime.title)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (error != null)
          Text(error!)
        else if (c != null && c.value.isInitialized) ...[
          AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
          VideoProgressIndicator(c, allowScrubbing: true),
          ValueListenableBuilder(
            valueListenable: c,
            builder: (_, value, __) => IconButton(
              iconSize: 48,
              icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
              onPressed: () => value.isPlaying ? c.pause() : c.play(),
            ),
          ),
        ] else
          const Center(child: CircularProgressIndicator()),
        const SizedBox(height: 16),
        Text(widget.anime.about),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy || downloaded ? null : download,
          child: Text(downloaded
              ? 'دانلود شده'
              : busy
                  ? 'در حال دانلود…'
                  : 'دانلود'),
        ),
      ]),
    );
  }
}
