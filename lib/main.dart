import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'content_catalog.dart';
import 'game_core.dart';
import 'audio_service.dart';
import 'guide_system.dart';
export 'content_catalog.dart';
export 'game_core.dart';
export 'guide_system.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final s = AppState();
  runApp(ChangeNotifierProvider.value(value: s, child: const AkkhorApp()));
}

class AppState extends ChangeNotifier {
  int stars = 125, xp = 40, games = 0, letters = 0, words = 0;
  String name = 'রাফি';
  bool sound = true,
      music = true,
      animations = true,
      englishUi = false,
      missionClaimed = false;
  final Set<String> favorites = {}, achievements = {}, tracedLetters = {};
  double initializationProgress = 0;
  bool initialized = false;
  String? initializationError;
  int get level => 1 + xp ~/ 100;
  int get missionProgress => min(5, letters);
  bool get missionComplete => missionProgress >= 5;
  Future<void> initialize() async {
    if (initialized) return;
    initializationError = null;
    initializationProgress = .12;
    notifyListeners();
    try {
      await load();
      initializationProgress = .68;
      notifyListeners();
      if (EducationalContentRepository.unresolvedLessonImageIds.isNotEmpty) {
        throw StateError('শিক্ষার কিছু ছবি পাওয়া যায়নি');
      }
      initializationProgress = 1;
      initialized = true;
      notifyListeners();
    } catch (error) {
      initializationError = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    stars = p.getInt('stars') ?? 125;
    xp = p.getInt('xp') ?? 40;
    games = p.getInt('games') ?? 0;
    letters = p.getInt('letters') ?? 0;
    words = p.getInt('words') ?? 0;
    name = p.getString('name') ?? 'রাফি';
    sound = p.getBool('sound') ?? true;
    music = p.getBool('music') ?? true;
    animations = p.getBool('animations') ?? true;
    englishUi = p.getBool('englishUi') ?? false;
    favorites.addAll(p.getStringList('favorites') ?? []);
    achievements.addAll(p.getStringList('achievements') ?? []);
    tracedLetters.addAll(p.getStringList('tracedLetters') ?? []);
    missionClaimed = p.getString('missionDate') ==
            DateTime.now().toIso8601String().substring(0, 10) &&
        (p.getBool('missionClaimed') ?? false);
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('stars', stars);
    await p.setInt('xp', xp);
    await p.setInt('games', games);
    await p.setInt('letters', letters);
    await p.setInt('words', words);
    await p.setBool('sound', sound);
    await p.setBool('music', music);
    await p.setBool('animations', animations);
    await p.setBool('englishUi', englishUi);
    await p.setStringList('favorites', favorites.toList());
    await p.setStringList('achievements', achievements.toList());
    await p.setStringList('tracedLetters', tracedLetters.toList());
    await p.setBool('missionClaimed', missionClaimed);
    await p.setString(
        'missionDate', DateTime.now().toIso8601String().substring(0, 10));
  }

  void explore(String id) {
    letters++;
    xp += 3;
    achievements.add('curious');
    save();
    notifyListeners();
  }

  void favorite(String id) {
    favorites.contains(id) ? favorites.remove(id) : favorites.add(id);
    save();
    notifyListeners();
  }

  void complete(int correct) {
    games++;
    stars += correct * 2;
    xp += correct * 5;
    if (games >= 3) achievements.add('gamer');
    save();
    notifyListeners();
  }

  void discover() {
    words++;
    xp += 2;
    if (words >= 5) achievements.add('explorer');
    save();
    notifyListeners();
  }

  void traceCompleted(String lessonId) {
    tracedLetters.add(lessonId);
    save();
    notifyListeners();
  }

  void claim() {
    if (missionComplete && !missionClaimed) {
      missionClaimed = true;
      stars += 25;
      xp += 20;
      save();
      notifyListeners();
    }
  }

  void setting(String k, bool v) {
    if (k == 'sound') sound = v;
    if (k == 'music') music = v;
    if (k == 'animation') animations = v;
    if (k == 'english') englishUi = v;
    save();
    notifyListeners();
  }

  Future<void> reset() async {
    (await SharedPreferences.getInstance()).clear();
    stars = 125;
    xp = 40;
    games = letters = words = 0;
    favorites.clear();
    achievements.clear();
    tracedLetters.clear();
    missionClaimed = false;
    notifyListeners();
  }
}

final router = GoRouter(initialLocation: '/', routes: [
  GoRoute(path: '/', builder: (_, __) => const Welcome()),
  GoRoute(path: '/home', builder: (_, __) => const Home()),
  GoRoute(path: '/game-zone', builder: (_, __) => const Games()),
  GoRoute(path: '/rewards', builder: (_, __) => const Rewards()),
  GoRoute(path: '/profile', builder: (_, __) => const Profile()),
  GoRoute(
      path: '/learn/:lang',
      builder: (_, s) => Learn(lang: s.pathParameters['lang']!)),
  GoRoute(
      path: '/keyboard',
      builder: (_, __) => const GuideOverlay(child: KeyboardAdventure())),
  GoRoute(
      path: '/numbers',
      builder: (_, __) => const GuideOverlay(child: Numbers())),
  GoRoute(
      path: '/games/:id',
      builder: (_, s) =>
          GuideOverlay(child: GameRoute(id: s.pathParameters['id']!))),
  GoRoute(
      path: '/discover/:id',
      builder: (_, s) =>
          GuideOverlay(child: Discovery(id: s.pathParameters['id']!))),
  GoRoute(path: '/mission', builder: (_, __) => const Mission()),
  GoRoute(path: '/settings', builder: (_, __) => const Settings()),
  GoRoute(path: '/parent', builder: (_, __) => const ParentGate())
]);

class AkkhorApp extends StatelessWidget {
  const AkkhorApp({super.key});
  @override
  Widget build(BuildContext context) {
    final animations = context.watch<AppState>().animations;
    return MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        title: 'অক্ষর বন্ধু',
        builder: (_, child) => GuideAnimationScope(
              enabled: animations,
              child: child ?? const SizedBox.shrink(),
            ),
        theme: ThemeData(
            useMaterial3: true,
            colorScheme:
                ColorScheme.fromSeed(seedColor: const Color(0xff0ca9ea)),
            scaffoldBackgroundColor: const Color(0xffdff7ff),
            fontFamilyFallback: const ['Noto Sans Bengali', 'Noto Sans Arabic'],
            textTheme: const TextTheme(
                bodyMedium: TextStyle(fontWeight: FontWeight.w600))));
  }
}

class Sky extends StatelessWidget {
  const Sky({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
      decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
            Color(0xff28c7f7),
            Color(0xffd8f7ff),
            Color(0xff78dd45)
          ])),
      child: SafeArea(
          child: Stack(children: [
        const Positioned(
            top: 18,
            left: 18,
            child: Icon(Icons.cloud, color: Colors.white70, size: 70)),
        const Positioned(
            top: 75,
            right: 18,
            child: Icon(Icons.cloud, color: Colors.white60, size: 50)),
        child
      ])));
}

class Wood extends StatelessWidget {
  const Wood(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 25, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [
            Color(0xff93410f),
            Color(0xffdf8622),
            Color(0xff92400f)
          ]),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xffffc14e), width: 2),
          boxShadow: const [
            BoxShadow(
                color: Colors.black26, blurRadius: 5, offset: Offset(0, 3))
          ]),
      child: Text(text,
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w900,
              shadows: [Shadow(color: Colors.black38, offset: Offset(1, 2))])));
}

class Photo extends StatelessWidget {
  const Photo(this.imageId, {super.key, this.size = 150, this.fallbackLabel});
  final String imageId;
  final double size;
  final String? fallbackLabel;
  @override
  Widget build(BuildContext context) {
    final entry = EducationalContentRepository.image(imageId);
    Widget unavailable() => Container(
        key: ValueKey('missing-image-$imageId'),
        width: size,
        height: size,
        padding: const EdgeInsets.all(8),
        color: const Color(0xfffffff2),
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.image_not_supported_outlined,
              color: Colors.grey.shade500, size: size * .28),
          const SizedBox(height: 5),
          const Text('ছবি পাওয়া যায়নি',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 12)),
          if (fallbackLabel?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: 3),
            Text(fallbackLabel!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.black87, fontWeight: FontWeight.w800))
          ]
        ]));
    return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: entry == null
            ? unavailable()
            : SizedBox(
                width: size,
                height: size,
                child: Image.asset(entry.asset,
                    key: ValueKey('educational-image-${entry.id}'),
                    semanticLabel: fallbackLabel ?? entry.en,
                    fit: BoxFit.cover,
                    gaplessPlayback: false,
                    errorBuilder: (_, __, ___) => unavailable())));
  }
}

class Bounce extends StatefulWidget {
  const Bounce(
      {super.key,
      required this.label,
      required this.onTap,
      this.icon = Icons.play_arrow,
      this.color = const Color(0xff7b2cff)});
  final String label;
  final VoidCallback onTap;
  final IconData icon;
  final Color color;
  @override
  State<Bounce> createState() => _BounceState();
}

class _BounceState extends State<Bounce> {
  bool down = false;
  @override
  Widget build(BuildContext context) => AnimatedScale(
      scale: down ? .94 : 1,
      duration: const Duration(milliseconds: 120),
      child: GestureDetector(
          onTapDown: (_) => setState(() => down = true),
          onTapCancel: () => setState(() => down = false),
          onTapUp: (_) {
            setState(() => down = false);
            widget.onTap();
          },
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                        color: widget.color.withOpacity(.4),
                        blurRadius: 8,
                        offset: const Offset(0, 5))
                  ]),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(widget.icon, color: Colors.white),
                const SizedBox(width: 8),
                Text(widget.label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900))
              ]))));
}

class Welcome extends StatefulWidget {
  const Welcome({super.key});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> with SingleTickerProviderStateMixin {
  late final AnimationController c;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    c = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    if (_isNavigating) return;
    final started = DateTime.now();
    try {
      await context.read<AppState>().initialize();
      final elapsed = DateTime.now().difference(started);
      const minimum = Duration(milliseconds: 1500);
      if (elapsed < minimum) await Future<void>.delayed(minimum - elapsed);
      if (!mounted || _isNavigating) return;
      _isNavigating = true;
      context.go('/home');
    } catch (_) {
      // The retry control is rendered from AppState.initializationError.
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: Sky(
          child: Center(
              child: Column(children: [
        const Spacer(),
        const Text('অক্ষর',
            style: TextStyle(
                fontSize: 52,
                fontWeight: FontWeight.w900,
                color: Color(0xffffcf22),
                shadows: [
                  Shadow(color: Color(0xffef2771), offset: Offset(3, 4))
                ])),
        const Text('বন্ধু',
            style: TextStyle(
                fontSize: 58,
                fontWeight: FontWeight.w900,
                color: Color(0xff35d353),
                shadows: [
                  Shadow(color: Color(0xff0767a8), offset: Offset(3, 4))
                ])),
        const Text('শেখো • খেলো • বড় হও',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Color(0xff743b10))),
        Expanded(
            flex: 5,
            child: AnimatedBuilder(
                animation: c,
                builder: (_, child) => Transform.translate(
                    offset: Offset(0, -7 * c.value), child: child),
                child: Image.asset('assets/images/guide/tiger_guide.png',
                    key: const ValueKey('splash-guide'), fit: BoxFit.contain))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              key: const ValueKey('splash-progress'),
              value: state.initializationProgress,
              minHeight: 14,
              backgroundColor: Colors.white70,
              color: const Color(0xffffc21c),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          state.initializationError == null
              ? 'খেলার জগৎ তৈরি হচ্ছে…'
              : 'লোড করা যায়নি',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        if (state.initializationError != null)
          TextButton.icon(
            key: const ValueKey('splash-retry'),
            onPressed: _initialize,
            icon: const Icon(Icons.refresh),
            label: const Text('আবার চেষ্টা করুন'),
          ),
        const SizedBox(height: 28),
      ]))),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      const Home(),
      const Games(),
      const Rewards(),
      const Profile()
    ];
    return Scaffold(
        body: pages[i],
        bottomNavigationBar: NavigationBar(
            selectedIndex: i,
            onDestinationSelected: (v) => setState(() => i = v),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'হোম'),
              NavigationDestination(
                  icon: Icon(Icons.sports_esports), label: 'গেম'),
              NavigationDestination(
                  icon: Icon(Icons.emoji_events), label: 'অর্জন'),
              NavigationDestination(icon: Icon(Icons.person), label: 'আমার')
            ]));
  }
}

class Home extends StatelessWidget {
  const Home({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cards = <(String, String, String, Color, String)>[
      ('অ', 'বাংলা শেখা', 'অক্ষর, ছবি ও শব্দ', Colors.pink, '/learn/bangla'),
      ('A', 'English ABC', 'Letters and words', Colors.blue, '/learn/english'),
      ('ا', 'العربية', 'الحروف والكلمات', Colors.green, '/learn/arabic'),
      ('১২৩', 'সংখ্যার জগৎ', 'গণনা, যোগ ও বিয়োগ', Colors.orange, '/numbers'),
      ('✍', 'লিখে শিখি', 'দাগ ধরে অক্ষর আঁকো', Colors.teal, '/games/trace'),
      (
        '🎮',
        'খেলার জগৎ',
        'সব মজার শিক্ষার গেম',
        Colors.deepPurple,
        '/game-zone'
      ),
      (
        '🖼',
        'ছবি ও শব্দ',
        'ছবি দেখে উত্তর দাও',
        Colors.pinkAccent,
        '/games/picture'
      ),
      (
        '🧠',
        'মেমোরি গেম',
        'জোড়া ছবি খুঁজে নাও',
        Colors.deepOrange,
        '/games/memory'
      ),
      ('⌨', 'কীবোর্ড', 'চাবি চেপে অক্ষর শেখো', Colors.indigo, '/keyboard'),
      ('🏆', 'আমার অর্জন', 'তারা ও ব্যাজ দেখো', Colors.amber, '/rewards'),
      ('👤', 'আমার প্রোফাইল', 'অগ্রগতি ও সেটিংস', Colors.cyan, '/profile'),
      ('👪', 'Parent Zone', 'অভিভাবকের ড্যাশবোর্ড', Colors.blueGrey, '/parent'),
    ];
    return Sky(
        child: CustomScrollView(slivers: [
      SliverToBoxAdapter(
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                Row(children: [
                  const CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white,
                      backgroundImage:
                          AssetImage('assets/images/guide/tiger_guide.png')),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text('আসসালামু আলাইকুম!\n${s.name}',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900))),
                  Chip(
                      avatar: const Icon(Icons.star, color: Colors.amber),
                      label: Text('${s.stars}'))
                ]),
                const SizedBox(height: 5),
                const MascotGuide(
                  message: GuideMessage(
                    bn: 'হ্যালো বন্ধু! আজ কী শিখতে চাও? একটি ছবি ছুঁয়ে শুরু করো।',
                    reaction: GuideReaction.point,
                  ),
                ),
                InkWell(
                    onTap: () => context.push('/mission'),
                    child: Card(
                        color: const Color(0xfffffff1),
                        child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(children: [
                              const Icon(Icons.star,
                                  color: Colors.amber, size: 42),
                              const SizedBox(width: 8),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    const Text('আজকের মিশন',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 17)),
                                    Text(
                                        '৫টি নতুন অক্ষর শেখো • ${s.missionProgress}/5'),
                                    LinearProgressIndicator(
                                        value: s.missionProgress / 5)
                                  ])),
                              const Icon(Icons.card_giftcard,
                                  color: Colors.pink)
                            ]))))
              ]))),
      SliverPadding(
          padding: const EdgeInsets.all(14),
          sliver: SliverGrid.builder(
              itemCount: cards.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  childAspectRatio: 1.05,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12),
              itemBuilder: (_, i) {
                final c = cards[i];
                return InkWell(
                    key: ValueKey('home-tile-$i'),
                    onTap: () => context.push(c.$5),
                    child: Container(
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                                colors: [c.$4.withOpacity(.72), c.$4]),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 6,
                                  offset: Offset(0, 4))
                            ]),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(c.$1,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 42,
                                      fontWeight: FontWeight.w900)),
                              Text(c.$2,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900)),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Text(c.$3,
                                    maxLines: 2,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700)),
                              )
                            ])));
              }))
    ]));
  }
}

class Games extends StatelessWidget {
  const Games({super.key});
  @override
  Widget build(BuildContext context) {
    final sections = <String, List<(String, String, String, String, Color)>>{
      'অক্ষর শেখার খেলা': [
        (
          'word',
          'শব্দ তৈরি করি',
          'ছবি দেখে অক্ষর সাজাও',
          'book',
          Colors.deepPurple
        ),
        ('trace', 'লিখে শিখি', 'আঙুল দিয়ে অক্ষর আঁকো', 'pencil', Colors.teal),
      ],
      'সংখ্যা শেখার খেলা': [
        (
          'numbers',
          'সংখ্যার জগৎ',
          '০–১০০, যোগ, বিয়োগ ও ধারা',
          'blocks',
          Colors.orange
        ),
        ('count', 'গণনা গেম', 'বিভিন্ন জিনিস গুনে দেখি', 'mango', Colors.green),
      ],
      'ছবি ও শব্দের খেলা': [
        (
          'picture',
          'ছবি মিলাও',
          '৫০+ ছবির সঠিক উত্তর খোঁজো',
          'parrot',
          Colors.pink
        ),
        (
          'listen',
          'শুনে খুঁজুন',
          'শব্দ শুনে ছবি বেছে নাও',
          'apple',
          Colors.blue
        ),
      ],
      'স্মৃতিশক্তির খেলা': [
        (
          'memory',
          'মেমোরি গেম',
          'জোড়া ছবি মনে রেখে মেলাও',
          'teddy',
          Colors.deepOrange
        ),
      ],
      'মজার ধাঁধা': [
        (
          'sequence',
          'সংখ্যার ধারা',
          'হারানো সংখ্যা খুঁজে দাও',
          'clock',
          Colors.indigo
        ),
      ],
    };
    final worlds = [
      ('market', 'ফলের বাজার', Icons.store),
      ('farm', 'পশুর খামার', Icons.pets),
      ('toys', 'খেলনা ঘর', Icons.toys),
      ('classroom', 'আমার শ্রেণিকক্ষ', Icons.school),
      ('vegetables', 'সবজির বাগান', Icons.eco),
      ('family', 'আমার পরিবার', Icons.family_restroom),
      ('bangladesh', 'আমার বাংলাদেশ', Icons.flag),
      ('shapes', 'রং ও আকার', Icons.category)
    ];
    return Sky(
        child: ListView(padding: const EdgeInsets.only(bottom: 28), children: [
      const Wood('খেলার জগৎ'),
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Row(children: [
            const Icon(Icons.star, color: Colors.amber),
            const SizedBox(width: 6),
            Text('${context.watch<AppState>().stars} তারা',
                style: const TextStyle(fontWeight: FontWeight.w900)),
            const Spacer(),
            const Chip(label: Text('শেখো • খেলো • জিতো'))
          ])),
      ...sections.entries.expand((section) => [
            Padding(
                padding: const EdgeInsets.fromLTRB(17, 16, 17, 7),
                child: Text(section.key,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Color(0xff512178)))),
            SizedBox(
                height: 205,
                child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    scrollDirection: Axis.horizontal,
                    itemCount: section.value.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final g = section.value[i];
                      return _GameCard(
                          title: g.$2,
                          description: g.$3,
                          imageId: g.$4,
                          color: g.$5,
                          onTap: () => g.$1 == 'numbers' || g.$1 == 'sequence'
                              ? context.push('/numbers')
                              : context.push('/games/${g.$1}'));
                    })),
          ]),
      const Wood('ডিসকভারি ওয়ার্ল্ড'),
      Wrap(
          alignment: WrapAlignment.center,
          children: worlds
              .map((w) => SizedBox(
                  width: 180,
                  height: 110,
                  child: Card(
                      child: InkWell(
                          onTap: () => context.push('/discover/${w.$1}'),
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(w.$3, size: 40, color: Colors.green),
                                Text(w.$2,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900))
                              ])))))
              .toList()),
      const SizedBox(height: 25),
    ]));
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard(
      {required this.title,
      required this.description,
      required this.imageId,
      required this.color,
      required this.onTap});
  final String title, description, imageId;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: 185,
      child: Card(
          elevation: 6,
          color: color,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: Colors.white, width: 3)),
          child: InkWell(
              onTap: onTap,
              child: Column(children: [
                Expanded(
                    child: Stack(fit: StackFit.expand, children: [
                  Photo(imageId, size: 170),
                  Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(12)),
                          child: const Text('⭐ খেলি',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900))))
                ])),
                Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
                    child: Text(title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900))),
                Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                    child: Text(description,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12)))
              ]))));
}

class Stat extends StatelessWidget {
  const Stat(this.icon, this.value, this.label, {super.key});
  final IconData icon;
  final String value, label;
  @override
  Widget build(BuildContext context) => Column(children: [
        Icon(icon, color: Colors.amber, size: 31),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        Text(label)
      ]);
}

class Rewards extends StatelessWidget {
  const Rewards({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Sky(
        child: ListView(padding: const EdgeInsets.all(14), children: [
      const Wood('আমার অর্জন'),
      Center(
          child:
              Image.asset('assets/images/guide/tiger_guide.png', height: 190)),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Stat(Icons.star, '${s.stars}', 'মোট তারা'),
                    Stat(Icons.sports_esports, '${s.games}', 'গেম'),
                    Stat(Icons.school, '${s.words}', 'শব্দ')
                  ]))),
      ...[
        'প্রথম পদক্ষেপ',
        'কৌতূহলী শিক্ষার্থী',
        'গেম চ্যাম্পিয়ন',
        'বিশ্ব আবিষ্কারক'
      ].asMap().entries.map((e) => Card(
          color: e.key <= s.achievements.length
              ? const Color(0xfffff4b8)
              : Colors.white70,
          child: ListTile(
              leading: Icon(
                  e.key <= s.achievements.length
                      ? Icons.emoji_events
                      : Icons.lock,
                  color: Colors.amber,
                  size: 36),
              title: Text(e.value,
                  style: const TextStyle(fontWeight: FontWeight.w900)),
              subtitle: Text(e.key <= s.achievements.length
                  ? 'অর্জিত হয়েছে!'
                  : 'আরও শিখে আনলক করো'))))
    ]));
  }
}

class Profile extends StatelessWidget {
  const Profile({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Sky(
        child: ListView(padding: const EdgeInsets.all(15), children: [
      const Wood('আমার প্রোফাইল'),
      const CircleAvatar(
          radius: 65,
          backgroundColor: Colors.white,
          backgroundImage: AssetImage('assets/images/guide/tiger_guide.png')),
      Text(s.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 28, fontWeight: FontWeight.w900, color: Colors.indigo)),
      Text('Level ${s.level} ⭐', textAlign: TextAlign.center),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                LinearProgressIndicator(
                    value: (s.xp % 100) / 100,
                    minHeight: 13,
                    borderRadius: BorderRadius.circular(12)),
                Text('${s.xp % 100} / 100 XP'),
                const Divider(),
                row('অক্ষর দেখা', '${s.letters}'),
                row('গেম সম্পন্ন', '${s.games}'),
                row('শব্দ আবিষ্কার', '${s.words}')
              ]))),
      Card(
          child: ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('সেটিংস'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/settings')))
    ]));
  }

  Widget row(String a, String b) => Padding(
      padding: const EdgeInsets.all(7),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(a),
        Text(b, style: const TextStyle(fontWeight: FontWeight.w900))
      ]));
}

class Learn extends StatefulWidget {
  const Learn({super.key, required this.lang});
  final String lang;

  @override
  State<Learn> createState() => _LearnState();
}

class _LearnState extends State<Learn> {
  int selected = 0;
  int slideDirection = 1;
  late final List<Item> data;

  bool get isBangla => widget.lang == 'bangla';
  bool get isArabic => widget.lang == 'arabic';

  @override
  void initState() {
    super.initState();
    data = EducationalContentRepository.lessonsFor(widget.lang);
  }

  void selectLetter(int index, {bool recordProgress = true}) {
    setState(() {
      slideDirection =
          index == (selected - 1 + data.length) % data.length ? -1 : 1;
      selected = index;
    });
    if (recordProgress) {
      context.read<AppState>().explore('${widget.lang}-$index');
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = data[selected];
    final state = context.watch<AppState>();
    final title = isBangla
        ? 'বাংলা শেখা'
        : widget.lang == 'english'
            ? 'English ABC'
            : 'تعلّم العربية';

    return Scaffold(
      body: Sky(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final selectorHeight = min(
              (constraints.maxHeight * .35).clamp(180.0, 320.0),
              max(150.0, constraints.maxHeight - 350),
            ).toDouble();
            return Column(
              children: [
                Row(
                  children: [
                    IconButton.filled(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Expanded(child: Wood(title)),
                  ],
                ),
                SizedBox(
                  height: 76,
                  child: MascotGuide(
                    compact: true,
                    message: GuideMessage(
                      bn: '${item.letter} — ${item.word}। ছবি দেখো ও উচ্চারণ শোনো।',
                      reaction: GuideReaction.speak,
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity.abs() < 250) return;
                      selectLetter(velocity > 0
                          ? (selected - 1 + data.length) % data.length
                          : (selected + 1) % data.length);
                    },
                    child: Card(
                      key: const ValueKey('learning-card'),
                      margin: const EdgeInsets.fromLTRB(13, 4, 13, 8),
                      color: const Color(0xfffffff5),
                      child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 280),
                          transitionBuilder: (child, animation) {
                            final offset = Tween<Offset>(
                              begin: Offset(slideDirection.toDouble(), 0),
                              end: Offset.zero,
                            ).animate(CurvedAnimation(
                                parent: animation, curve: Curves.easeOutCubic));
                            return FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                    position: offset, child: child));
                          },
                          child: Padding(
                            key: ValueKey('learning-content-$selected'),
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    IconButton(
                                      tooltip: 'আগের অক্ষর',
                                      onPressed: () => selectLetter(
                                        (selected - 1 + data.length) %
                                            data.length,
                                      ),
                                      icon: const Icon(Icons.chevron_left,
                                          size: 36),
                                    ),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          item.letter,
                                          textDirection: isArabic
                                              ? TextDirection.rtl
                                              : null,
                                          style: TextStyle(
                                            fontSize: widget.lang == 'english'
                                                ? 50
                                                : 66,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'পরের অক্ষর',
                                      onPressed: () => selectLetter(
                                        (selected + 1) % data.length,
                                      ),
                                      icon: const Icon(Icons.chevron_right,
                                          size: 36),
                                    ),
                                  ],
                                ),
                                Expanded(
                                  child: Center(
                                    child: Photo(
                                      item.imageId,
                                      key: ValueKey(
                                          'lesson-photo-${widget.lang}-${item.imageId}'),
                                      fallbackLabel: item.word,
                                      size: constraints.maxWidth > 600
                                          ? 230
                                          : 190,
                                    ),
                                  ),
                                ),
                                Text(
                                  item.word,
                                  textAlign: TextAlign.center,
                                  textDirection:
                                      isArabic ? TextDirection.rtl : null,
                                  style: const TextStyle(
                                    fontSize: 27,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  item.english,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 18),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton.filled(
                                      tooltip: 'উচ্চারণ শুনুন',
                                      onPressed: () async {
                                        final played = await AudioService
                                            .instance
                                            .playPronunciation(
                                          item.imageId,
                                          widget.lang,
                                          soundEnabled: state.sound,
                                        );
                                        if (!played && context.mounted) {
                                          audioMissing(context);
                                        }
                                      },
                                      icon: const Icon(Icons.volume_up),
                                    ),
                                    const SizedBox(width: 18),
                                    IconButton.filledTonal(
                                      tooltip: 'পছন্দের তালিকা',
                                      onPressed: () => state.favorite(
                                        '${widget.lang}-${item.letter}',
                                      ),
                                      icon: Icon(
                                        state.favorites.contains(
                                          '${widget.lang}-${item.letter}',
                                        )
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        color: Colors.pink,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )),
                    ),
                  ),
                ),
                SizedBox(
                  height: selectorHeight,
                  child: _AlphabetBook(
                    data: data,
                    selected: selected,
                    language: widget.lang,
                    onSelected: selectLetter,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AlphabetBook extends StatelessWidget {
  const _AlphabetBook({
    required this.data,
    required this.selected,
    required this.language,
    required this.onSelected,
  });

  final List<Item> data;
  final int selected;
  final String language;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final isBangla = language == 'bangla';
    final isArabic = language == 'arabic';
    return Card(
      key: const ValueKey('alphabet-book'),
      margin: const EdgeInsets.fromLTRB(13, 0, 13, 12),
      color: const Color(0xfffff8dc),
      elevation: 5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xffffc95c), width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: CustomScrollView(
            slivers: [
              if (isBangla) ...[
                const _BookHeading('স্বরবর্ণ'),
                _letterGrid(context, 0, 11, false),
                const _BookHeading('ব্যঞ্জনবর্ণ'),
                _letterGrid(context, 11, data.length, false),
              ] else ...[
                _BookHeading(isArabic ? 'الحروف العربية' : 'A – Z'),
                _letterGrid(context, 0, data.length, isArabic),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 10)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _letterGrid(
    BuildContext context,
    int start,
    int end,
    bool rtl,
  ) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 720
        ? 8
        : width >= 480
            ? 6
            : 5;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: width >= 600 ? 68 : 60,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, localIndex) {
            final index = start + localIndex;
            final active = index == selected;
            return Material(
              color: active ? const Color(0xffffcf36) : Colors.white,
              elevation: active ? 4 : 1,
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                key: ValueKey('letter-$language-$index'),
                borderRadius: BorderRadius.circular(13),
                onTap: () => onSelected(index),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      data[index].letter,
                      textDirection: rtl ? TextDirection.rtl : null,
                      style: TextStyle(
                        fontSize: width >= 600 ? 30 : 27,
                        fontWeight: FontWeight.w900,
                        color: active ? Colors.deepPurple : Colors.indigo,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          childCount: end - start,
        ),
      ),
    );
  }
}

class _BookHeading extends StatelessWidget {
  const _BookHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
          child: Row(
            children: [
              const Expanded(child: Divider(color: Color(0xffd69a28))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Color(0xff743b10),
                  ),
                ),
              ),
              const Expanded(child: Divider(color: Color(0xffd69a28))),
            ],
          ),
        ),
      );
}

void audioMissing(BuildContext c) => ScaffoldMessenger.of(c).showSnackBar(
    const SnackBar(content: Text('এই শব্দটির অডিও এখনো যোগ করা হয়নি')));

class Numbers extends StatefulWidget {
  const Numbers({super.key});
  @override
  State<Numbers> createState() => _NumbersState();
}

class _NumbersState extends State<Numbers> {
  Difficulty difficulty = Difficulty.easy;
  String? activity;
  final random = Random();
  int answer = 3, a = 2, b = 1, round = 0, score = 0;
  String imageId = 'mango';
  late List<int> choices;

  @override
  void initState() {
    super.initState();
    _newQuestion();
  }

  void _newQuestion() {
    final limit = difficulty.maxNumber;
    a = random.nextInt(limit + 1);
    b = random.nextInt(limit + 1);
    if (activity == 'subtract' && b > a) {
      final t = a;
      a = b;
      b = t;
    }
    answer = switch (activity) {
      'compare' => max(a, b),
      'before' => max(0, a - 1),
      'after' => min(limit, a + 1),
      'sequence' => min(limit, a + 1),
      'add' => (a + b).clamp(0, limit),
      'subtract' => a - b,
      _ => activity == 'count'
          ? 1 +
              random.nextInt(difficulty == Difficulty.easy
                  ? 5
                  : difficulty == Difficulty.medium
                      ? 10
                      : 15)
          : a
    };
    final ids = [...countableIds]..shuffle(random);
    imageId = ids.first;
    choices = answerChoices(
        answer, limit, limit == 0 ? 1 : difficulty.choiceCount, random);
  }

  void _choose(int value) {
    if (value != answer) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('আবার চেষ্টা করো — তুমি পারবে!')));
      return;
    }
    score++;
    round++;
    if (round >= difficulty.rounds) {
      context.read<AppState>().complete(score);
      showDialog(
          context: context,
          builder: (_) => Win(
              score: score,
              replay: () {
                Navigator.pop(context);
                setState(() {
                  round = score = 0;
                  _newQuestion();
                });
              }));
    } else {
      setState(_newQuestion);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
          body: Sky(
              child: Column(children: [
        Row(children: [
          IconButton.filled(
              onPressed: () {
                if (activity != null) {
                  setState(() => activity = null);
                } else {
                  context.pop();
                }
              },
              icon: const Icon(Icons.arrow_back)),
          Expanded(
              child: Wood(activity == null ? 'সংখ্যার জগৎ' : 'সংখ্যার খেলা'))
        ]),
        if (activity == null)
          Expanded(child: _menu())
        else
          Expanded(child: _activity()),
      ])));

  Widget _menu() => ListView(padding: const EdgeInsets.all(14), children: [
        const Text('তোমার লেভেল বেছে নাও',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
        Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: Difficulty.values
                .map((d) => ChoiceChip(
                    selected: d == difficulty,
                    label: Text(d.label),
                    onSelected: (_) => setState(() {
                          difficulty = d;
                          _newQuestion();
                        })))
                .toList()),
        const SizedBox(height: 10),
        ...[
          (
            'recognize',
            'সংখ্যা চিনি',
            '০ থেকে ১০০ চিনে নিই',
            Icons.pin,
            Colors.orange
          ),
          (
            'count',
            'গুনে দেখি',
            'ছবি গুনে সঠিক সংখ্যা বলি',
            Icons.filter_9_plus,
            Colors.green
          ),
          (
            'compare',
            'বড় সংখ্যা',
            'দুটি সংখ্যার মধ্যে বড়টি খুঁজি',
            Icons.compare_arrows,
            Colors.purple
          ),
          (
            'before',
            'আগের সংখ্যা',
            'কোন সংখ্যাটি আগে আসে?',
            Icons.skip_previous,
            Colors.blue
          ),
          (
            'after',
            'পরের সংখ্যা',
            'কোন সংখ্যাটি পরে আসে?',
            Icons.skip_next,
            Colors.teal
          ),
          (
            'sequence',
            'ধারা পূরণ',
            'হারানো সংখ্যাটি খুঁজি',
            Icons.linear_scale,
            Colors.pink
          ),
          (
            'add',
            'সহজ যোগ',
            'ছবি ও সংখ্যা দিয়ে যোগ করি',
            Icons.add_circle,
            Colors.deepOrange
          ),
          (
            'subtract',
            'সহজ বিয়োগ',
            'সহজভাবে বিয়োগ শিখি',
            Icons.remove_circle,
            Colors.indigo
          ),
        ].map((x) => Card(
            color: x.$5.withOpacity(.92),
            child: ListTile(
                contentPadding: const EdgeInsets.all(13),
                leading: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(x.$4, color: x.$5)),
                title: Text(x.$2,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900)),
                subtitle:
                    Text(x.$3, style: const TextStyle(color: Colors.white)),
                trailing: const Icon(Icons.play_circle_fill,
                    color: Colors.white, size: 35),
                onTap: () => setState(() {
                      activity = x.$1;
                      round = score = 0;
                      _newQuestion();
                    })))),
      ]);

  Widget _activity() {
    final entry = objectCatalog[imageId]!;
    final prompt = switch (activity) {
      'count' => 'কতগুলো ${entry.bn}?',
      'compare' => 'কোন সংখ্যাটি বড়?',
      'before' => '${banglaNumber(a)}-এর আগের সংখ্যা কোনটি?',
      'after' => '${banglaNumber(a)}-এর পরের সংখ্যা কোনটি?',
      'sequence' => '${banglaNumber(max(0, a - 1))}, ${banglaNumber(a)}, __',
      'add' => '${banglaNumber(a)} + ${banglaNumber(b)} = ?',
      'subtract' => '${banglaNumber(a)} − ${banglaNumber(b)} = ?',
      _ => 'এই সংখ্যাটি খুঁজে বের করো: ${banglaNumber(answer)}'
    };
    return Column(children: [
      Text('${difficulty.label} • ${round + 1}/${difficulty.rounds} • ⭐ $score',
          style: const TextStyle(fontWeight: FontWeight.w900)),
      Padding(
          padding: const EdgeInsets.all(10),
          child: Text(prompt,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
      if (activity == 'compare')
        Expanded(
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [_numberCard(a), _numberCard(b)]))
      else if (activity == 'count')
        Expanded(
            child: SingleChildScrollView(
                child: Wrap(
                    alignment: WrapAlignment.center,
                    children: List.generate(
                        answer,
                        (i) => TweenAnimationBuilder<double>(
                            duration: Duration(milliseconds: 180 + i * 30),
                            tween: Tween(begin: 0, end: 1),
                            builder: (_, v, child) =>
                                Transform.scale(scale: v, child: child),
                            child: Photo(imageId,
                                size: difficulty == Difficulty.challenge
                                    ? 62
                                    : 78))))))
      else
        Expanded(
            child: Center(
                child: Text(banglaNumber(activity == 'recognize' ? answer : a),
                    style: const TextStyle(
                        fontSize: 92,
                        color: Colors.red,
                        fontWeight: FontWeight.w900)))),
      Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 9,
              runSpacing: 9,
              children: choices
                  .map((n) => ElevatedButton(
                      onPressed: () => _choose(n),
                      style: ElevatedButton.styleFrom(
                          minimumSize: const Size(68, 56)),
                      child: Text('${banglaNumber(n)} / $n',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w900))))
                  .toList())),
    ]);
  }

  Widget _numberCard(int n) => InkWell(
      onTap: () => _choose(n),
      child: Card(
          color: Colors.white,
          child: Padding(
              padding: const EdgeInsets.all(25),
              child: Text(banglaNumber(n),
                  style: const TextStyle(
                      fontSize: 62,
                      fontWeight: FontWeight.w900,
                      color: Colors.indigo)))));
}

class KeyboardAdventure extends StatefulWidget {
  const KeyboardAdventure({super.key});
  @override
  State<KeyboardAdventure> createState() => _KeyboardAdventureState();
}

class _KeyboardAdventureState extends State<KeyboardAdventure> {
  bool mode = false;
  String value = '', target = 'A';
  final en = 'QWERTYUIOPASDFGHJKLZXCVBNM'.split('');
  final bn = 'অআইঈউঊএঐওকখগঘচছজঝটডতদনপবমরলশস'.split('');
  @override
  Widget build(BuildContext context) {
    final keys = mode ? bn : en;
    return Scaffold(
      body: Sky(
        child: ListView(
          padding: const EdgeInsets.all(11),
          children: [
            Row(children: [
              IconButton.filled(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back)),
              const Expanded(child: Wood('কীবোর্ড অ্যাডভেঞ্চার'))
            ]),
            SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('English')),
                  ButtonSegment(value: true, label: Text('বাংলা'))
                ],
                selected: {
                  mode
                },
                onSelectionChanged: (v) => setState(() {
                      mode = v.first;
                      target = mode ? 'ক' : 'A';
                      value = '';
                    })),
            Card(
                child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(children: [
                      Text('$target কী চাপো!',
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w900)),
                      Text(value,
                          style: const TextStyle(
                              fontSize: 30, color: Colors.indigo)),
                      Photo(mode ? 'banana' : 'apple', size: 125)
                    ]))),
            Wrap(
                alignment: WrapAlignment.center,
                children: keys
                    .map((k) => Padding(
                        padding: const EdgeInsets.all(3),
                        child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    k == target ? Colors.amber : Colors.white,
                                padding: const EdgeInsets.all(13)),
                            onPressed: () => setState(() {
                                  value += k;
                                  if (k == target) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text('দারুণ! ⭐')));
                                    target =
                                        keys[Random().nextInt(keys.length)];
                                  }
                                }),
                            child: Text(k,
                                style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900)))))
                    .toList()),
            if (mode)
              const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                      'বাংলা অক্ষর একাধিক কী বা ইনপুট পদ্ধতিতে লেখা যায়। শেখার জন্য এখানে সরাসরি অক্ষর-কী আছে।',
                      textAlign: TextAlign.center)),
          ],
        ),
      ),
    );
  }
}

class GameRoute extends StatelessWidget {
  const GameRoute({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    if (id == 'memory') return const Memory();
    if (id == 'trace') return const Trace();
    if (id == 'word') return const Word();
    if (id == 'count') return const Count();
    return Quiz(listen: id == 'listen');
  }
}

class Quiz extends StatefulWidget {
  const Quiz({super.key, this.listen = false});
  final bool listen;
  @override
  State<Quiz> createState() => _QuizState();
}

class _QuizState extends State<Quiz> {
  int round = 0, score = 0;
  Difficulty difficulty = Difficulty.easy;
  late QuestionDeck<String> deck;
  late String current;
  late List<String> options;
  @override
  void initState() {
    super.initState();
    reset();
  }

  void reset() {
    deck = QuestionDeck(quizIds);
    round = score = 0;
    make();
  }

  void make() {
    current = deck.next();
    final distractors = quizIds.where((id) => id != current).toList()
      ..shuffle();
    options = [current, ...distractors.take(difficulty.choiceCount - 1)]
      ..shuffle();
  }

  void answer(String id) {
    if (id != current) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('আবার চেষ্টা করো — তুমি পারবে!')));
      return;
    }
    score++;
    if (round == difficulty.rounds - 1) {
      context.read<AppState>().complete(score);
      showDialog(
          context: context,
          builder: (_) => Win(
              score: score,
              replay: () {
                Navigator.pop(context);
                setState(reset);
              }));
    } else {
      setState(() {
        round++;
        make();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final correct = objectCatalog[current]!;
    return Scaffold(
        body: Sky(
            child: Column(children: [
      Row(children: [
        IconButton.filled(
            onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back)),
        Expanded(child: Wood(widget.listen ? 'শুনে খুঁজুন' : 'ছবি মিলাও'))
      ]),
      SizedBox(
          height: 42,
          child: ListView(
              scrollDirection: Axis.horizontal,
              children: Difficulty.values
                  .map((d) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                          selected: d == difficulty,
                          label: Text(d.label),
                          onSelected: (_) => setState(() {
                                difficulty = d;
                                reset();
                              }))))
                  .toList())),
      TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 250),
          tween: Tween(begin: 0, end: (round + 1) / difficulty.rounds),
          builder: (_, v, __) =>
              LinearProgressIndicator(value: v, minHeight: 9)),
      Text('রাউন্ড ${round + 1}/${difficulty.rounds} • ⭐ $score',
          style: const TextStyle(fontWeight: FontWeight.w900)),
      if (widget.listen) ...[
        const Spacer(),
        IconButton.filled(
            onPressed: () => audioMissing(context),
            icon: const Icon(Icons.volume_up, size: 48)),
        Text('“${correct.bn}” শুনে সঠিক ছবি বেছে নাও')
      ] else ...[
        const Spacer(),
        Text('${correct.bn} কোনটি?',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900))
      ],
      const Spacer(),
      Expanded(
          flex: 4,
          child: GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: difficulty == Difficulty.challenge ? 3 : 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8),
              itemCount: options.length,
              itemBuilder: (_, i) {
                final id = options[i];
                return InkWell(
                    onTap: () => answer(id),
                    child: Card(child: Photo(id, size: 130)));
              })),
    ])));
  }
}

class Count extends StatefulWidget {
  const Count({super.key});
  @override
  State<Count> createState() => _CountState();
}

class _CountState extends State<Count> {
  int target = 3, round = 0, score = 0;
  Difficulty difficulty = Difficulty.easy;
  final random = Random();
  late QuestionDeck<String> deck;
  late String id;
  late List<int> choices;
  @override
  void initState() {
    super.initState();
    reset();
  }

  void reset() {
    deck = QuestionDeck(countableIds);
    round = score = 0;
    next(false);
  }

  void next([bool advance = true]) {
    if (advance) round++;
    id = deck.next();
    final limit = difficulty == Difficulty.easy
        ? 5
        : difficulty == Difficulty.medium
            ? 10
            : 15;
    target = 1 + random.nextInt(limit);
    choices = answerChoices(target, limit, difficulty.choiceCount, random);
  }

  void ans(int n) {
    if (n != target) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('আবার গুনে দেখো!')));
      return;
    }
    score++;
    if (round == difficulty.rounds - 1) {
      context.read<AppState>().complete(score);
      showDialog(
          context: context,
          builder: (_) => Win(
              score: score,
              replay: () {
                Navigator.pop(context);
                setState(reset);
              }));
    } else {
      setState(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = objectCatalog[id]!;
    return Scaffold(
        body: Sky(
            child: Column(children: [
      Row(children: [
        IconButton.filled(
            onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back)),
        const Expanded(child: Wood('গণনা গেম'))
      ]),
      Wrap(
          alignment: WrapAlignment.center,
          children: Difficulty.values
              .map((d) => ChoiceChip(
                  selected: d == difficulty,
                  label: Text(d.label),
                  onSelected: (_) => setState(() {
                        difficulty = d;
                        reset();
                      })))
              .toList()),
      Text('কতগুলো ${entry.bn}? • ${round + 1}/${difficulty.rounds}',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
      Expanded(
          child: SingleChildScrollView(
              child: Wrap(
                  alignment: WrapAlignment.center,
                  children: List.generate(
                      target,
                      (i) => TweenAnimationBuilder<double>(
                          duration: Duration(milliseconds: 150 + i * 35),
                          tween: Tween(begin: 0, end: 1),
                          builder: (_, v, child) =>
                              Transform.scale(scale: v, child: child),
                          child: Photo(id,
                              size: difficulty == Difficulty.challenge
                                  ? 62
                                  : 86)))))),
      Wrap(
          spacing: 10,
          children: choices
              .map((n) => ElevatedButton(
                  onPressed: () => ans(n),
                  style:
                      ElevatedButton.styleFrom(minimumSize: const Size(58, 55)),
                  child: Text('$n', style: const TextStyle(fontSize: 22))))
              .toList()),
      const SizedBox(height: 22),
    ])));
  }
}

class Word extends StatefulWidget {
  const Word({super.key});
  @override
  State<Word> createState() => _WordState();
}

class _WordState extends State<Word> {
  bool banglaMode = true;
  int index = 0, score = 0;
  List<String> built = [];
  late List<Item> deck;
  late List<String> tiles;
  @override
  void initState() {
    super.initState();
    reset();
  }

  void reset() {
    deck = [...(banglaMode ? wordGameBangla : wordGameEnglish)]..shuffle();
    index = score = 0;
    built = [];
    prepare();
  }

  void prepare() {
    tiles = [...deck[index].parts]..shuffle();
    built = [];
  }

  void check() {
    final item = deck[index];
    if (built.join().toUpperCase() != item.parts.join().toUpperCase()) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('আবার চেষ্টা করো! চাইলে ইঙ্গিত নাও।')));
      return;
    }
    score++;
    if (index == 7) {
      context.read<AppState>().complete(score);
      showDialog(
          context: context,
          builder: (_) => Win(
              score: score,
              replay: () {
                Navigator.pop(context);
                setState(reset);
              }));
    } else {
      setState(() {
        index++;
        prepare();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = deck[index];
    return Scaffold(
        body: Sky(
            child: ListView(padding: const EdgeInsets.all(10), children: [
      Row(children: [
        IconButton.filled(
            onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back)),
        const Expanded(child: Wood('শব্দ তৈরি করি'))
      ]),
      SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('বাংলা')),
            ButtonSegment(value: false, label: Text('English'))
          ],
          selected: {
            banglaMode
          },
          onSelectionChanged: (v) => setState(() {
                banglaMode = v.first;
                reset();
              })),
      Text('${index + 1}/8 • ⭐ $score',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w900)),
      Center(child: Photo(item.imageId, size: 175)),
      Text(item.english,
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
      Container(
          margin: const EdgeInsets.all(13),
          height: 62,
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.purple, width: 2)),
          child: Center(
              child: Text(built.join(),
                  style: const TextStyle(
                      fontSize: 30, fontWeight: FontWeight.w900)))),
      Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: tiles
              .asMap()
              .entries
              .map((e) => ElevatedButton(
                  onPressed: () => setState(() => built.add(e.value)),
                  style:
                      ElevatedButton.styleFrom(minimumSize: const Size(54, 54)),
                  child: Text(e.value, style: const TextStyle(fontSize: 23))))
              .toList()),
      const SizedBox(height: 10),
      Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
        IconButton.filledTonal(
            onPressed:
                built.isEmpty ? null : () => setState(() => built.removeLast()),
            icon: const Icon(Icons.backspace)),
        IconButton.filledTonal(
            onPressed: () => setState(() => built.clear()),
            icon: const Icon(Icons.clear)),
        FilledButton.icon(
            onPressed: () {
              if (built.length < item.parts.length) {
                setState(() => built.add(item.parts[built.length]));
              }
            },
            icon: const Icon(Icons.lightbulb),
            label: const Text('ইঙ্গিত'))
      ]),
      const SizedBox(height: 12),
      Center(child: Bounce(label: 'শব্দ তৈরি করুন', onTap: check))
    ])));
  }
}

class Memory extends StatefulWidget {
  const Memory({super.key});
  @override
  State<Memory> createState() => _MemoryState();
}

class _MemoryState extends State<Memory> {
  late List<String> cards;
  final Set<int> found = {};
  int? first;
  bool busy = false;
  Difficulty difficulty = Difficulty.easy;
  @override
  void initState() {
    super.initState();
    newDeck();
  }

  void newDeck() {
    final ids = [...quizIds]..shuffle();
    final pairs = difficulty == Difficulty.easy
        ? 3
        : difficulty == Difficulty.medium
            ? 6
            : 8;
    final chosen = ids.take(pairs).toList();
    cards = [...chosen, ...chosen]..shuffle();
  }

  void tap(int i) {
    if (busy || found.contains(i) || first == i) return;
    setState(() {
      if (first == null) {
        first = i;
      } else {
        final f = first!;
        if (cards[f] == cards[i]) {
          found.addAll([f, i]);
          first = null;
          if (found.length == cards.length) {
            final pairs = cards.length ~/ 2;
            context.read<AppState>().complete(pairs);
            Future.delayed(
                const Duration(milliseconds: 250),
                () => showDialog(
                    context: context,
                    builder: (_) => Win(
                        score: pairs,
                        replay: () {
                          Navigator.pop(context);
                          setState(() {
                            newDeck();
                            found.clear();
                            first = null;
                          });
                        })));
          }
        } else {
          busy = true;
          Future.delayed(
              const Duration(milliseconds: 750),
              () => setState(() {
                    first = null;
                    busy = false;
                  }));
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
          body: Sky(
              child: Column(children: [
        Row(children: [
          IconButton.filled(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back)),
          const Expanded(child: Wood('মেমোরি গেম'))
        ]),
        Wrap(
            alignment: WrapAlignment.center,
            children: Difficulty.values
                .map((d) => ChoiceChip(
                    selected: d == difficulty,
                    label: Text(d.label),
                    onSelected: (_) => setState(() {
                          difficulty = d;
                          found.clear();
                          first = null;
                          newDeck();
                        })))
                .toList()),
        Text('${found.length ~/ 2}/${cards.length ~/ 2} জোড়া',
            style: const TextStyle(fontWeight: FontWeight.w900)),
        Expanded(
            child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: difficulty == Difficulty.easy ? 3 : 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8),
                itemCount: cards.length,
                itemBuilder: (_, i) {
                  final open = found.contains(i) || first == i;
                  return GestureDetector(
                      onTap: () => tap(i),
                      child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 350),
                          transitionBuilder: (child, animation) =>
                              RotationYTransition(
                                  animation: animation, child: child),
                          child: open
                              ? Card(
                                  key: ValueKey('o$i'),
                                  child: Photo(cards[i], size: 110))
                              : Card(
                                  key: ValueKey('c$i'),
                                  color: Colors.purple,
                                  child: const Icon(Icons.question_mark,
                                      color: Colors.white, size: 50))));
                })),
      ])));
}

class RotationYTransition extends AnimatedWidget {
  const RotationYTransition(
      {super.key, required Animation<double> animation, required this.child})
      : super(listenable: animation);
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final value = (listenable as Animation<double>).value;
    return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .001)
          ..rotateY((1 - value) * pi),
        child: child);
  }
}

class Trace extends StatefulWidget {
  const Trace({super.key});
  @override
  State<Trace> createState() => _TraceState();
}

class _TraceState extends State<Trace> {
  final List<Offset?> points = [];
  String lessonKey = 'bangla-ক';
  bool demonstrating = true;
  bool completed = false;
  int demoVersion = 0;
  Size canvasSize = const Size(300, 300);

  LetterStrokeLesson get lesson => letterStrokeLessons[lessonKey]!;

  @override
  void initState() {
    super.initState();
    _startDemo();
  }

  void _startDemo() {
    final version = ++demoVersion;
    demonstrating = true;
    completed = false;
    points.clear();
    Future<void>.delayed(const Duration(milliseconds: 2200), () {
      if (mounted && version == demoVersion) {
        setState(() => demonstrating = false);
      }
    });
  }

  void _choose(String key) {
    setState(() {
      lessonKey = key;
      _startDemo();
    });
  }

  double _accuracy(Size size) {
    final drawn = points.whereType<Offset>().toList();
    if (drawn.length < 8) return 0;
    final guide = <Offset>[];
    for (final stroke in lesson.strokes) {
      for (var i = 0; i < stroke.length - 1; i++) {
        for (var step = 0; step <= 12; step++) {
          final point = Offset.lerp(stroke[i], stroke[i + 1], step / 12)!;
          guide.add(Offset(point.dx * size.width, point.dy * size.height));
        }
      }
    }
    if (guide.isEmpty) return 0;
    final tolerance = min(size.width, size.height) * lesson.tolerance;
    final near = drawn.where((point) {
      return guide.any((target) => (target - point).distance <= tolerance);
    }).length;
    final coverage = guide.where((target) {
      return drawn.any((point) => (target - point).distance <= tolerance);
    }).length;
    return min(near / drawn.length, coverage / guide.length);
  }

  void _finish(Size size) {
    if (_accuracy(size) >= lesson.completionThreshold) {
      setState(() => completed = true);
      context.read<AppState>().complete(1);
      context.read<AppState>().traceCompleted(lessonKey);
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xfffff7bf),
          title: const Text('দারুণ লিখেছ! ⭐', textAlign: TextAlign.center),
          content: const MascotGuide(
            compact: true,
            message: GuideMessage(
              bn: 'চমৎকার! এবার পরের অক্ষরটি চেষ্টা করি।',
              reaction: GuideReaction.celebrate,
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                final keys = letterStrokeLessons.keys.toList();
                _choose(keys[(keys.indexOf(lessonKey) + 1) % keys.length]);
              },
              child: const Text('পরের অক্ষর'),
            ),
          ],
        ),
      );
    } else {
      setState(() {
        completed = false;
        points.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('তুমি পারবে! বিন্দুর কাছ দিয়ে আবার আঁকো।')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
          body: Sky(
              child: Column(children: [
        Row(children: [
          IconButton.filled(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back)),
          const Expanded(child: Wood('লিখে শিখি'))
        ]),
        Wrap(
            spacing: 8,
            children: letterStrokeLessons.entries
                .map((entry) => ChoiceChip(
                    selected: lessonKey == entry.key,
                    label: Text(entry.value.letter,
                        style: const TextStyle(fontSize: 21)),
                    onSelected: (_) => _choose(entry.key)))
                .toList()),
        SizedBox(
          height: 82,
          child: MascotGuide(
            compact: true,
            message: GuideMessage(
              bn: completed
                  ? 'দারুণ! অক্ষরটি খুব সুন্দর হয়েছে।'
                  : demonstrating
                      ? 'আগে দেখো—বিন্দু ধরে কীভাবে ${lesson.letter} লিখতে হয়।'
                      : 'এবার তোমার আঙুল দিয়ে ${lesson.letter} লিখো।',
              reaction: completed
                  ? GuideReaction.celebrate
                  : demonstrating
                      ? GuideReaction.point
                      : GuideReaction.speak,
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(builder: (context, constraints) {
            canvasSize = Size(
                constraints.maxWidth - 24, max(1, constraints.maxHeight - 12));
            return Container(
              key: const ValueKey('trace-canvas'),
              margin: const EdgeInsets.fromLTRB(12, 5, 12, 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.lightBlue, width: 3),
              ),
              clipBehavior: Clip.antiAlias,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: demonstrating
                    ? null
                    : (d) => setState(() => points.add(d.localPosition)),
                onPanUpdate: demonstrating
                    ? null
                    : (d) => setState(() => points.add(d.localPosition)),
                onPanEnd: demonstrating
                    ? null
                    : (_) => setState(() => points.add(null)),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('demo-$lessonKey-$demoVersion'),
                  duration: const Duration(milliseconds: 2000),
                  tween: Tween(begin: 0, end: demonstrating ? 1 : 1),
                  builder: (_, progress, __) => CustomPaint(
                    painter: TracePaint(
                      points,
                      lesson,
                      demonstrationProgress: demonstrating ? progress : 1,
                      completed: completed,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            );
          }),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Bounce(
              label: 'মুছুন',
              icon: Icons.clear,
              color: Colors.orange,
              onTap: () => setState(() {
                    points.clear();
                    completed = false;
                  })),
          const SizedBox(width: 10),
          LayoutBuilder(builder: (context, constraints) {
            return Bounce(
              label: demonstrating ? 'আগে দেখো' : 'শেষ করেছি',
              icon: demonstrating ? Icons.visibility : Icons.check,
              onTap: demonstrating ? () {} : () => _finish(canvasSize),
            );
          })
        ]),
        const SizedBox(height: 20),
      ])));
}

class TracePaint extends CustomPainter {
  TracePaint(
    this.points,
    this.lesson, {
    required this.demonstrationProgress,
    required this.completed,
  });
  final List<Offset?> points;
  final LetterStrokeLesson lesson;
  final double demonstrationProgress;
  final bool completed;

  // Flutter's Canvas/Size names are shortened here to keep the dense painter
  // calculations readable.
  @override
  // ignore: avoid_renaming_method_parameters
  void paint(Canvas c, Size s) {
    final t = TextPainter(
        text: TextSpan(
            text: lesson.letter,
            style: TextStyle(
                fontSize: min(s.width, s.height) * .65,
                color: completed
                    ? Colors.green.withOpacity(.22)
                    : Colors.grey.shade200,
                fontWeight: FontWeight.w900)),
        textDirection:
            lesson.language == 'arabic' ? TextDirection.rtl : TextDirection.ltr)
      ..layout();
    t.paint(c, Offset((s.width - t.width) / 2, (s.height - t.height) / 2));

    final guidePaint = Paint()
      ..color = Colors.blueGrey.withOpacity(.55)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final demoPaint = Paint()
      ..color = completed ? Colors.green : Colors.orange
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final allSegments = lesson.strokes
        .fold<int>(0, (count, stroke) => count + max(0, stroke.length - 1));
    var segmentIndex = 0;
    for (final stroke in lesson.strokes) {
      final scaled = stroke
          .map((point) => Offset(point.dx * s.width, point.dy * s.height))
          .toList();
      for (final point in scaled) {
        c.drawCircle(point, 5, guidePaint);
      }
      for (var i = 0; i < scaled.length - 1; i++) {
        c.drawLine(scaled[i], scaled[i + 1], guidePaint);
        final visible = allSegments == 0
            ? 1.0
            : (demonstrationProgress * allSegments - segmentIndex)
                .clamp(0.0, 1.0);
        if (visible > 0) {
          c.drawLine(
            scaled[i],
            Offset.lerp(scaled[i], scaled[i + 1], visible)!,
            demoPaint,
          );
        }
        segmentIndex++;
      }
      if (scaled.isNotEmpty) {
        c.drawCircle(scaled.first, 10, Paint()..color = Colors.green);
      }
    }
    final p = Paint()
      ..color = completed ? Colors.green : Colors.blue
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        c.drawLine(points[i]!, points[i + 1]!, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class Win extends StatelessWidget {
  const Win({super.key, required this.score, required this.replay});
  final int score;
  final VoidCallback replay;
  @override
  Widget build(BuildContext context) => AlertDialog(
          backgroundColor: const Color(0xfffff7bf),
          title: const Text('অভিনন্দন! 🎉', textAlign: TextAlign.center),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.star, color: Colors.amber, size: 75),
            Text('তুমি $scoreটি সঠিক উত্তর দিয়েছ!')
          ]),
          actions: [
            TextButton(
                onPressed: () => context.pop(), child: const Text('শেষ')),
            FilledButton(onPressed: replay, child: const Text('আবার খেলি'))
          ]);
}

class Discovery extends StatelessWidget {
  const Discovery({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final title = {
          'market': 'ফলের বাজার',
          'farm': 'পশুর খামার',
          'toys': 'খেলনা ঘর',
          'classroom': 'আমার শ্রেণিকক্ষ',
          'vegetables': 'সবজির বাগান',
          'family': 'আমার পরিবার',
          'bangladesh': 'আমার বাংলাদেশ',
          'shapes': 'রং ও আকার'
        }[id]!,
        items = discoveryWorlds[id]!;
    return Scaffold(
        body: Sky(
            child: Column(children: [
      Row(children: [
        IconButton.filled(
            onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back)),
        Expanded(child: Wood(title))
      ]),
      const Text('কোনো বস্তু ছুঁয়ে তার নাম আবিষ্কার করো'),
      Expanded(
          child: GridView.builder(
              padding: const EdgeInsets.all(14),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 190,
                  childAspectRatio: .88,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final imageId = items[i], entry = objectCatalog[imageId]!;
                return GestureDetector(
                    onTap: () {
                      context.read<AppState>().discover();
                      showModalBottomSheet(
                          context: context,
                          builder: (_) => Padding(
                              padding: const EdgeInsets.all(22),
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Photo(imageId, size: 135),
                                    Text('${entry.bn} • ${entry.en}',
                                        style: const TextStyle(
                                            fontSize: 23,
                                            fontWeight: FontWeight.w900)),
                                    Text(entry.ar,
                                        textDirection: TextDirection.rtl),
                                    FilledButton.icon(
                                        onPressed: () => audioMissing(context),
                                        icon: const Icon(Icons.volume_up),
                                        label: const Text('শুনুন'))
                                  ])));
                    },
                    child: Card(
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                          Expanded(child: Photo(imageId, size: 140)),
                          Padding(
                              padding: const EdgeInsets.all(6),
                              child: Text(entry.bn,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900)))
                        ])));
              }))
    ])));
  }
}

class Mission extends StatelessWidget {
  const Mission({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
        body: Sky(
            child: ListView(padding: const EdgeInsets.all(15), children: [
      Row(children: [
        IconButton.filled(
            onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back)),
        const Expanded(child: Wood('ডেইলি মিশন'))
      ]),
      const Icon(Icons.card_giftcard, color: Colors.amber, size: 105),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(19),
              child: Column(children: [
                const Text('আজ ৫টি অক্ষর শেখো',
                    style:
                        TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                LinearProgressIndicator(
                    value: s.missionProgress / 5,
                    minHeight: 15,
                    borderRadius: BorderRadius.circular(20)),
                Text('${s.missionProgress}/5'),
                const SizedBox(height: 18),
                Bounce(
                    label: s.missionClaimed
                        ? 'পুরস্কার নেওয়া হয়েছে'
                        : s.missionComplete
                            ? '২৫ তারা নিন'
                            : 'শেখা শুরু করুন',
                    icon: Icons.star,
                    onTap: () {
                      if (s.missionComplete) {
                        s.claim();
                      } else {
                        context.go('/learn/bangla');
                      }
                    },
                    color: Colors.orange)
              ])))
    ])));
  }
}

class Settings extends StatelessWidget {
  const Settings({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
        body: Sky(
            child: ListView(padding: const EdgeInsets.all(13), children: [
      Row(children: [
        IconButton.filled(
            onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back)),
        const Expanded(child: Wood('সেটিংস'))
      ]),
      Card(
          child: Column(children: [
        SwitchListTile(
            secondary: const Icon(Icons.volume_up),
            title: const Text('সাউন্ড'),
            value: s.sound,
            onChanged: (v) => s.setting('sound', v)),
        SwitchListTile(
            secondary: const Icon(Icons.music_note),
            title: const Text('মিউজিক'),
            value: s.music,
            onChanged: (v) => s.setting('music', v)),
        SwitchListTile(
            secondary: const Icon(Icons.animation),
            title: const Text('অ্যানিমেশন'),
            value: s.animations,
            onChanged: (v) => s.setting('animation', v)),
        SwitchListTile(
            secondary: const Icon(Icons.language),
            title: const Text('English interface'),
            value: s.englishUi,
            onChanged: (v) => s.setting('english', v)),
        ListTile(
            leading: const Icon(Icons.lock),
            title: const Text('Parent Zone'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/parent'))
      ]))
    ])));
  }
}

class ParentGate extends StatefulWidget {
  const ParentGate({super.key});
  @override
  State<ParentGate> createState() => _ParentGateState();
}

class _ParentGateState extends State<ParentGate> {
  final c = TextEditingController();
  bool open = false;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
        body: Sky(
            child: ListView(padding: const EdgeInsets.all(15), children: [
      Row(children: [
        IconButton.filled(
            onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back)),
        const Expanded(child: Wood('Parent Zone'))
      ]),
      if (!open)
        Card(
            child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(children: [
                  const Icon(Icons.family_restroom,
                      size: 68, color: Colors.blue),
                  const Text('বড়দের জন্য: ৪ + ৩ = ?',
                      style:
                          TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                  TextField(
                      controller: c,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center),
                  FilledButton(
                      onPressed: () {
                        if (int.tryParse(c.text) == 7) {
                          setState(() => open = true);
                        }
                      },
                      child: const Text('প্রবেশ করুন'))
                ])))
      else ...[
        Card(
            child: Padding(
                padding: const EdgeInsets.all(17),
                child: Column(children: [
                  const Text('শেখার অগ্রগতি',
                      style:
                          TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                  Stat(Icons.text_fields, '${s.letters}', 'অক্ষর'),
                  Stat(Icons.sports_esports, '${s.games}', 'গেম'),
                  Stat(Icons.menu_book, '${s.words}', 'শব্দ')
                ]))),
        Card(
            child: ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text('সব অগ্রগতি মুছুন'),
                onTap: () => showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                            title: const Text('অগ্রগতি মুছবেন?'),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('না')),
                              FilledButton(
                                  onPressed: () {
                                    s.reset();
                                    Navigator.pop(context);
                                  },
                                  child: const Text('হ্যাঁ'))
                            ])))),
      ],
    ])));
  }
}
