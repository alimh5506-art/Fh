import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const red = Color(0xFFE50914);
const sample = 'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';

class Anime {
  final String id, title, genre, about;
  final List<int> seasons; // تعداد قسمت هر فصل
  final Color color;
  const Anime(this.id, this.title, this.genre, this.about, this.seasons, this.color);
}

// اطلاعات آزمایشی؛ انیمه‌های خودت را اینجا بنویس
const animes = [
  Anime('1', 'شمشیر سرخ', 'اکشن', 'جنگجویی جوان به دنبال شمشیر گمشده پدرش است.', [4, 3], Color(0xFFB71C1C)),
  Anime('2', 'شب ستاره‌ها', 'فانتزی', 'دختری که هر شب به دنیای دیگری سفر می‌کند.', [5], Color(0xFF4A148C)),
  Anime('3', 'مدرسه خنده', 'کمدی', 'کلاسی که هیچ روز آرامی ندارد.', [6], Color(0xFFE65100)),
  Anime('4', 'آخرین شهر', 'اکشن', 'آخرین بازماندگان از شهرشان دفاع می‌کنند.', [3], Color(0xFF37474F)),
];

late SharedPreferences prefs;
late Directory dir;
File fileOf(String key) => File('${dir.path}/$key.mp4');
List<String> get favs => prefs.getStringList('favs') ?? [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  dir = await getApplicationDocumentsDirectory();
  runApp(MaterialApp(
    title: 'Anime Baz',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(primary: red, secondary: red, onPrimary: Colors.white),
      scaffoldBackgroundColor: Colors.black,
    ),
    builder: (_, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
    home: const Intro(),
  ));
}

Future<void> open(BuildContext c, Widget page) =>
    Navigator.push(c, PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, .08), end: Offset.zero)
              .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    ));

class Cover extends StatelessWidget {
  final Anime a;
  final double size;
  const Cover(this.a, {super.key, this.size = 18});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        alignment: Alignment.bottomRight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [a.color, Colors.black]),
        ),
        child: Text(a.title, style: TextStyle(fontSize: size, fontWeight: FontWeight.w900)),
      );
}

// صفحه شروع: لوگو با جرقه‌های متحرک
class Intro extends StatefulWidget {
  const Intro({super.key});
  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    c.forward().then((_) {
      if (!mounted) return;
      Navigator.pushReplacement(context, PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const Home(),
        transitionsBuilder: (_, a, __, w) => FadeTransition(opacity: a, child: w),
      ));
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: AnimatedBuilder(
          animation: c,
          builder: (_, __) {
            final pop = Curves.elasticOut.transform((c.value / .7).clamp(0.0, 1.0));
            return CustomPaint(
              painter: Sparks(c.value),
              child: Center(
                child: Transform.scale(
                  scale: pop,
                  child: const Text('ANIME BAZ', textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 46, fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic, color: Colors.white,
                          shadows: [Shadow(color: red, blurRadius: 30), Shadow(color: red, offset: Offset(4, 4))])),
                ),
              ),
            );
          },
        ),
      );
}

class Sparks extends CustomPainter {
  final double t;
  Sparks(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(7);
    final center = size.center(Offset.zero);
    for (var i = 0; i < 90; i++) {
      final angle = rnd.nextDouble() * 2 * pi;
      final d = (t * 1.6 + rnd.nextDouble()) % 1;
      final dir = Offset(cos(angle), sin(angle));
      canvas.drawLine(
          center + dir * (60 + d * size.height * .6),
          center + dir * (60 + d * size.height * .6 + 8 + d * 40),
          Paint()
            ..color = (i % 4 == 0 ? Colors.white : red).withOpacity(1 - d)
            ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(Sparks old) => old.t != t;
}

// ورود نرم کارت‌ها
class Appear extends StatelessWidget {
  final int i;
  final Widget child;
  const Appear(this.i, this.child, {super.key});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 400 + i * 130),
        curve: Curves.easeOutBack,
        child: child,
        builder: (_, v, w) => Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform.translate(offset: Offset(0, 40 * (1 - v)), child: w)),
      );
}

// کارت با افکت فشردن
class Tile extends StatefulWidget {
  final Anime a;
  final String tag;
  final VoidCallback onTap;
  const Tile(this.a, this.tag, this.onTap, {super.key});
  @override
  State<Tile> createState() => _TileState();
}

class _TileState extends State<Tile> {
  bool down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => setState(() => down = true),
        onTapCancel: () => setState(() => down = false),
        onTapUp: (_) => setState(() => down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: down ? .92 : 1,
          duration: const Duration(milliseconds: 120),
          child: Hero(tag: widget.tag,
              child: Material(type: MaterialType.transparency, child: Cover(widget.a))),
        ),
      );
}

// بنر چرخان
class Banners extends StatefulWidget {
  final void Function(Anime) onTap;
  const Banners(this.onTap, {super.key});
  @override
  State<Banners> createState() => _BannersState();
}

class _BannersState extends State<Banners> {
  final page = PageController(viewportFraction: .88, initialPage: 400);
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (page.hasClients) {
        page.nextPage(duration: const Duration(milliseconds: 800), curve: Curves.easeInOutCubic);
      }
    });
  }

  @override
  void dispose() {
    timer.cancel();
    page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 230,
        child: PageView.builder(
          controller: page,
          itemBuilder: (_, i) {
            final a = animes[i % animes.length];
            return AnimatedBuilder(
              animation: page,
              child: GestureDetector(
                onTap: () => widget.onTap(a),
                child: Padding(padding: const EdgeInsets.all(8), child: Cover(a, size: 32)),
              ),
              builder: (_, w) {
                final off = page.position.haveDimensions ? (page.page! - i).abs() : 0.0;
                return Transform.scale(scale: (1 - off * .15).clamp(.8, 1.0), child: w);
              },
            );
          },
        ),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  String query = '', genre = 'همه';

  Future<void> show(Anime a, [String tag = 'banner']) async {
    await open(context, Details(a, tag));
    setState(() {});
  }

  Widget grid(List<Anime> list, String empty) => list.isEmpty
      ? Padding(padding: const EdgeInsets.all(48), child: Center(child: Text(empty)))
      : GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2, childAspectRatio: .7,
          mainAxisSpacing: 12, crossAxisSpacing: 12,
          padding: const EdgeInsets.all(12),
          children: [
            for (var i = 0; i < list.length; i++)
              Appear(i, Tile(list[i], 'grid_${list[i].id}', () => show(list[i], 'grid_${list[i].id}'))),
          ],
        );

  Widget row(String title, List<Anime> list) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        ),
        SizedBox(
          height: 220,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            children: [
              for (var i = 0; i < list.length; i++)
                Appear(i, Container(width: 150, margin: const EdgeInsets.all(6),
                    child: Tile(list[i], '${title}_${list[i].id}',
                        () => show(list[i], '${title}_${list[i].id}')))),
            ],
          ),
        ),
      ]);

  Widget home() {
    final list = animes
        .where((a) => (genre == 'همه' || a.genre == genre) && a.title.contains(query))
        .toList();
    return ListView(children: [
      Banners(show),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: TextField(
          decoration: InputDecoration(
              hintText: 'دنبال چه انیمه‌ای هستی؟', prefixIcon: const Icon(Icons.search),
              filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(30))),
          onChanged: (v) => setState(() => query = v),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(spacing: 8, children: [
          for (final g in ['همه', ...{for (final a in animes) a.genre}])
            ChoiceChip(label: Text(g), selected: g == genre, selectedColor: red,
                onSelected: (_) => setState(() => genre = g)),
        ]),
      ),
      if (query.isEmpty && genre == 'همه') ...[
        row('پیشنهادهای امروز', animes),
        row('تازه‌ها', animes.reversed.toList()),
        row('دنیای اکشن', animes.where((a) => a.genre == 'اکشن').toList()),
      ] else
        grid(list, 'چیزی پیدا نشد؛ نام دیگری بنویس.'),
    ]);
  }

  Widget downloads() {
    final items = [
      for (final a in animes)
        for (var s = 0; s < a.seasons.length; s++)
          for (var e = 1; e <= a.seasons[s]; e++)
            if (fileOf('${a.id}_${s}_$e').existsSync()) (a, s, e)
    ];
    if (items.isEmpty) return const Center(child: Text('هنوز قسمتی دانلود نکرده‌ای.'));
    return ListView(children: [
      for (final (a, s, e) in items)
        ListTile(
          leading: const Icon(Icons.play_circle_fill, color: red, size: 40),
          title: Text(a.title),
          subtitle: Text('فصل ${s + 1}، قسمت $e'),
          onTap: () => open(context, Player(a, s, e)),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => setState(() => fileOf('${a.id}_${s}_$e').deleteSync()),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: const Text('Anime Baz', textDirection: TextDirection.ltr,
              style: TextStyle(color: red, fontSize: 28, fontWeight: FontWeight.w900)),
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: KeyedSubtree(key: ValueKey(tab), child: tab == 0
            ? home()
            : tab == 1
                ? SingleChildScrollView(child: grid(
                    animes.where((a) => favs.contains(a.id)).toList(),
                    'با زدن قلب، انیمه را اینجا نگه دار.'))
                : downloads()),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          indicatorColor: red,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'خانه'),
            NavigationDestination(icon: Icon(Icons.favorite), label: 'علاقه‌مندی'),
            NavigationDestination(icon: Icon(Icons.download), label: 'دانلودها'),
          ],
        ),
      );
}

class Details extends StatefulWidget {
  final Anime a;
  final String tag;
  const Details(this.a, this.tag, {super.key});
  @override
  State<Details> createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  int season = 0;
  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final fav = favs.contains(a.id);
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            transitionBuilder: (w, v) => ScaleTransition(
                scale: CurvedAnimation(parent: v, curve: Curves.elasticOut), child: w),
            child: Icon(fav ? Icons.favorite : Icons.favorite_border,
                key: ValueKey(fav), color: red, size: 30),
          ),
          onPressed: () async {
            final list = favs;
            fav ? list.remove(a.id) : list.add(a.id);
            await prefs.setStringList('favs', list);
            if (mounted) setState(() {});
          },
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        SizedBox(height: 240, child: Hero(tag: widget.tag,
            child: Material(type: MaterialType.transparency, child: Cover(a, size: 32)))),
        const SizedBox(height: 12),
        Text('${a.genre}\n${a.about}', style: const TextStyle(height: 1.8)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (var s = 0; s < a.seasons.length; s++)
            ChoiceChip(label: Text('فصل ${s + 1}'), selected: s == season,
                selectedColor: red, onSelected: (_) => setState(() => season = s)),
        ]),
        for (var e = 1; e <= a.seasons[season]; e++)
          Appear(e, Card(child: ListTile(
            leading: const Icon(Icons.play_circle_fill, color: red, size: 40),
            title: Text('قسمت $e'),
            onTap: () => open(context, Player(a, season, e)),
          ))),
      ]),
    );
  }
}

class Player extends StatefulWidget {
  final Anime a;
  final int s, e;
  const Player(this.a, this.s, this.e, {super.key});
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> {
  late final String key = '${widget.a.id}_${widget.s}_${widget.e}';
  late final File file = fileOf(key);
  late final VideoPlayerController c = file.existsSync()
      ? VideoPlayerController.file(file)
      : VideoPlayerController.networkUrl(Uri.parse(sample));
  bool busy = false, failed = false;
  int saved = 0;

  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    try {
      await c.initialize();
      // ادامه از جای قبلی
      final last = prefs.getInt(key) ?? 0;
      if (last < c.value.duration.inSeconds - 2) await c.seekTo(Duration(seconds: last));
      c.addListener(() {
        final now = c.value.position.inSeconds;
        if (now != saved) prefs.setInt(key, saved = now);
      });
      await c.play();
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() {});
  }

  Future<void> download() async {
    setState(() => busy = true);
    final client = http.Client();
    final part = File('${file.path}.part');
    try {
      final res = await client.send(http.Request('GET', Uri.parse(sample)));
      if (res.statusCode != 200) throw Exception();
      await res.stream.pipe(part.openWrite());
      await part.rename(file.path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('دانلود نشد. دوباره تلاش کن.')));
      }
    } finally {
      client.close();
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> full() async {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    if (mounted) {
      await open(context, Scaffold(body: GestureDetector(
        onTap: () => c.value.isPlaying ? c.pause() : c.play(),
        child: Center(child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c))),
      )));
    }
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${widget.a.title}، قسمت ${widget.e}')),
        body: ListView(children: [
          if (failed)
            const Padding(padding: EdgeInsets.all(24), child: Text('ویدیو باز نشد. اینترنت را بررسی کن.'))
          else if (!c.value.isInitialized)
            const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
          else ...[
            AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
            VideoProgressIndicator(c, allowScrubbing: true,
                colors: const VideoProgressColors(playedColor: red)),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              ValueListenableBuilder(
                valueListenable: c,
                builder: (_, v, __) => IconButton(
                  iconSize: 56, color: red,
                  icon: Icon(v.isPlaying ? Icons.pause_circle : Icons.play_circle),
                  onPressed: () => v.isPlaying ? c.pause() : c.play(),
                ),
              ),
              IconButton(iconSize: 40, icon: const Icon(Icons.fullscreen), onPressed: full),
            ]),
          ],
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              icon: const Icon(Icons.download),
              onPressed: busy || file.existsSync() ? null : download,
              label: Text(file.existsSync() ? 'دانلود شده' : busy ? 'در حال دانلود…' : 'دانلود قسمت'),
            ),
          ),
        ]),
      );
}
