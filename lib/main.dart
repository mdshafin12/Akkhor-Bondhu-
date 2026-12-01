import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'content_catalog.dart';
import 'game_core.dart';
import 'audio_service.dart';
import 'guide_system.dart';
import 'game_feedback_overlay.dart';
import 'privacy_policy.dart';
export 'content_catalog.dart';
export 'game_core.dart';
export 'guide_system.dart';
export 'audio_service.dart';
export 'game_feedback_overlay.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final s = AppState();
  runApp(ChangeNotifierProvider.value(value: s, child: const AkkhorApp()));
}

class AppState extends ChangeNotifier {
  int stars = 125, xp = 40, games = 0, letters = 0, words = 0;
  String name = '';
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
      initializationProgress = .55;
      notifyListeners();
      await AudioService.instance.initialize(
        soundEnabled: sound,
        musicEnabled: music,
      );
      initializationProgress = .78;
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
    final storedName = (p.getString('name') ?? '').trim();
    final optionalNameMigrated = p.getBool('profileNameOptionalV1') ?? false;
    if (!optionalNameMigrated && storedName == 'রাফি') {
      name = '';
      await p.remove('name');
    } else {
      name = storedName;
    }
    await p.setBool('profileNameOptionalV1', true);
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
    if (name.isEmpty) {
      await p.remove('name');
    } else {
      await p.setString('name', name);
    }
    await p.setBool('profileNameOptionalV1', true);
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
    if (k == 'sound') {
      sound = v;
      AudioService.instance.setPreferences(sound: v);
    }
    if (k == 'music') {
      music = v;
      AudioService.instance.setPreferences(music: v);
    }
    if (k == 'animation') animations = v;
    if (k == 'english') englishUi = v;
    save();
    notifyListeners();
  }

  Future<void> updateName(String value) async {
    final trimmed = value.trim();
    name = trimmed.characters.take(30).toString();
    final p = await SharedPreferences.getInstance();
    if (name.isEmpty) {
      await p.remove('name');
    } else {
      await p.setString('name', name);
    }
    await p.setBool('profileNameOptionalV1', true);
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
    name = '';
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
  GoRoute(path: '/numbers', builder: (_, __) => const Numbers()),
  GoRoute(
      path: '/games/:id',
      builder: (_, s) {
        final id = s.pathParameters['id']!;
        // Trace owns an immersive mascot scene. Wrapping it in GuideOverlay
        // would render a second mascot over the writing controls.
        return id == 'trace'
            ? const Trace()
            : GuideOverlay(child: GameRoute(id: id));
      }),
  GoRoute(
      path: '/discover/:id',
      builder: (_, s) =>
          GuideOverlay(child: Discovery(id: s.pathParameters['id']!))),
  GoRoute(path: '/mission', builder: (_, __) => const Mission()),
  GoRoute(path: '/settings', builder: (_, __) => const Settings()),
  GoRoute(path: '/parent', builder: (_, __) => const ParentGate()),
  GoRoute(path: '/privacy', builder: (_, __) => const PrivacyPolicyScreen())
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
            // InkSparkle's fragment shader is not available on a few modest
            // Android GPUs. InkRipple keeps taps animated without that crash.
            splashFactory: InkRipple.splashFactory,
            colorScheme:
                ColorScheme.fromSeed(seedColor: const Color(0xff0ca9ea)),
            scaffoldBackgroundColor: const Color(0xffdff7ff),
            fontFamily: 'AkkhorBengali',
            fontFamilyFallback: const ['AkkhorArabic'],
            textTheme: const TextTheme(
                bodyMedium: TextStyle(fontWeight: FontWeight.w600))));
  }
}

class Sky extends StatelessWidget {
  const Sky({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Theme(
      data: Theme.of(context).copyWith(splashFactory: InkRipple.splashFactory),
      child: Material(
          type: MaterialType.transparency,
          child: Container(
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
              ])))));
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
  const Photo(this.imageId,
      {super.key,
      this.size = 150,
      this.width,
      this.height,
      this.fit = BoxFit.contain,
      this.contentPadding = const EdgeInsets.all(6),
      this.fallbackLabel});
  final String imageId;
  final double size;
  final double? width, height;
  final BoxFit fit;
  final EdgeInsetsGeometry contentPadding;
  final String? fallbackLabel;
  @override
  Widget build(BuildContext context) {
    final entry = EducationalContentRepository.image(imageId);
    final resolvedWidth = width ?? size;
    final resolvedHeight = height ?? size;
    Widget unavailable() => Container(
        key: ValueKey('missing-image-$imageId'),
        width: resolvedWidth,
        height: resolvedHeight,
        padding: const EdgeInsets.all(8),
        color: const Color(0xfffffff2),
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.image_not_supported_outlined,
              color: Colors.grey.shade500,
              size: min(resolvedWidth, resolvedHeight) * .28),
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
            : Container(
                width: resolvedWidth,
                height: resolvedHeight,
                color: const Color(0xfffffff2),
                padding: contentPadding,
                child: Image.asset(entry.asset,
                    key: ValueKey('educational-image-${entry.id}'),
                    semanticLabel: fallbackLabel ?? entry.en,
                    fit: fit,
                    alignment: Alignment.center,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => unavailable())));
  }
}

/// Detects a back gesture only when it starts at the screen's left edge.
/// Listener keeps it out of the gesture arena, so card swipes still navigate
/// between letters without conflicting with the exit gesture.
class EdgeBackGesture extends StatefulWidget {
  const EdgeBackGesture({super.key, required this.onBack, required this.child});
  final VoidCallback onBack;
  final Widget child;

  @override
  State<EdgeBackGesture> createState() => _EdgeBackGestureState();
}

class _EdgeBackGestureState extends State<EdgeBackGesture> {
  int? _pointer;
  Offset? _start;

  void _down(PointerDownEvent event) {
    if (event.localPosition.dx <= 24) {
      _pointer = event.pointer;
      _start = event.localPosition;
    }
  }

  void _up(PointerUpEvent event) {
    if (event.pointer != _pointer || _start == null) return;
    final delta = event.localPosition - _start!;
    _pointer = null;
    _start = null;
    if (delta.dx >= 80 && delta.dy.abs() <= 60) widget.onBack();
  }

  void _cancel(PointerCancelEvent event) {
    if (event.pointer == _pointer) {
      _pointer = null;
      _start = null;
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _down,
      onPointerUp: _up,
      onPointerCancel: _cancel,
      child: widget.child);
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
            AudioService.instance.playEffect('tap');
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
                        color: widget.color.withValues(alpha: .4),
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
      await AudioService.instance.playGuide('welcome');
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

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await AudioService.instance.startMusic();
      await AudioService.instance.playGuide('home_prompt');
    });
  }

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
                      child: Text(
                          s.name.isEmpty
                              ? 'আসসালামু আলাইকুম!'
                              : 'আসসালামু আলাইকুম!\n${s.name}',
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
                                colors: [c.$4.withValues(alpha: .72), c.$4]),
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

  Future<void> _editName(BuildContext context, AppState state) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ProfileNameDialog(state: state),
    );
  }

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
      if (s.name.isNotEmpty)
        Text(s.name,
            key: const Key('profile-name'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Colors.indigo)),
      TextButton.icon(
        key: const Key('profile-name-edit'),
        onPressed: () => _editName(context, s),
        icon: Icon(s.name.isEmpty ? Icons.person_add : Icons.edit),
        label: Text(s.name.isEmpty ? 'নাম যোগ করুন' : 'নাম পরিবর্তন করুন'),
      ),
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

class _ProfileNameDialog extends StatefulWidget {
  const _ProfileNameDialog({required this.state});

  final AppState state;

  @override
  State<_ProfileNameDialog> createState() => _ProfileNameDialogState();
}

class _ProfileNameDialogState extends State<_ProfileNameDialog> {
  late final TextEditingController controller =
      TextEditingController(text: widget.state.name);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _save(String value) async {
    await widget.state.updateName(value);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(
            widget.state.name.isEmpty ? 'নাম যোগ করুন' : 'নাম পরিবর্তন করুন'),
        content: TextField(
          key: const Key('profile-name-field'),
          controller: controller,
          autofocus: true,
          maxLength: 30,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'শিশুর নাম (ঐচ্ছিক)',
            hintText: 'নাম লিখুন',
            border: OutlineInputBorder(),
          ),
          onSubmitted: _save,
        ),
        actions: [
          if (widget.state.name.isNotEmpty)
            TextButton(
              key: const Key('profile-name-clear'),
              onPressed: () => _save(''),
              child: const Text('নাম মুছুন'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            key: const Key('profile-name-save'),
            onPressed: () => _save(controller.text),
            child: const Text('সংরক্ষণ'),
          ),
        ],
      );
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
  bool _selectionLocked = false;
  Timer? _selectionUnlockTimer;
  late final List<Item> data;

  bool get isBangla => widget.lang == 'bangla';
  bool get isArabic => widget.lang == 'arabic';

  @override
  void initState() {
    super.initState();
    data = EducationalContentRepository.lessonsFor(widget.lang);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.playPronunciation(selected, widget.lang);
    });
  }

  void selectLetter(int index, {bool recordProgress = true}) {
    if (index == selected || _selectionLocked) return;
    _selectionLocked = true;
    _selectionUnlockTimer?.cancel();
    _selectionUnlockTimer = Timer(const Duration(milliseconds: 300), () {
      _selectionLocked = false;
    });
    setState(() {
      slideDirection =
          index == (selected - 1 + data.length) % data.length ? -1 : 1;
      selected = index;
    });
    if (recordProgress) {
      context.read<AppState>().explore('${widget.lang}-$index');
    }
    AudioService.instance.playPronunciation(index, widget.lang);
  }

  @override
  void dispose() {
    _selectionUnlockTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = data[selected];
    final state = context.watch<AppState>();

    return Scaffold(
      body: Sky(
        child: EdgeBackGesture(
          onBack: () => context.pop(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final selectorHeight = min(
                (constraints.maxHeight * .35).clamp(180.0, 320.0),
                max(150.0, constraints.maxHeight - 350),
              ).toDouble();
              return Column(
                children: [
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
                        margin: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                        color: const Color(0xfffffff5),
                        child: Stack(children: [
                          AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              transitionBuilder: (child, animation) {
                                final offset = Tween<Offset>(
                                  begin: Offset(slideDirection.toDouble(), 0),
                                  end: Offset.zero,
                                ).animate(CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeOutCubic));
                                return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                        position: offset, child: child));
                              },
                              child: Padding(
                                key: ValueKey('learning-content-$selected'),
                                padding:
                                    const EdgeInsets.fromLTRB(12, 10, 12, 8),
                                child: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(left: 43),
                                      child: Row(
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
                                                  fontSize:
                                                      widget.lang == 'english'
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
                                            icon: const Icon(
                                                Icons.chevron_right,
                                                size: 36),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: LayoutBuilder(
                                        builder: (context, imageConstraints) {
                                          final maxImageWidth =
                                              constraints.maxWidth > 600
                                                  ? 380.0
                                                  : 320.0;
                                          final imageWidth = min(
                                              imageConstraints.maxWidth * .92,
                                              maxImageWidth);
                                          final imageHeight = min(
                                              imageConstraints.maxHeight,
                                              imageWidth * .72);
                                          return Center(
                                            child: Photo(
                                              item.imageId,
                                              key: ValueKey(
                                                  'lesson-photo-${widget.lang}-${item.imageId}'),
                                              fallbackLabel: item.word,
                                              width: imageWidth,
                                              height: imageHeight,
                                              fit: BoxFit.contain,
                                              contentPadding:
                                                  const EdgeInsets.all(4),
                                            ),
                                          );
                                        },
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        IconButton.filled(
                                          tooltip: 'উচ্চারণ শুনুন',
                                          onPressed: () async {
                                            final played = await AudioService
                                                .instance
                                                .playPronunciation(
                                              selected,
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
                          Positioned(
                            top: 7,
                            left: 7,
                            child: IconButton.filled(
                              key: const ValueKey('learning-back'),
                              tooltip: 'ফিরে যান',
                              onPressed: () => context.pop(),
                              icon: const Icon(Icons.arrow_back),
                            ),
                          ),
                        ]),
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
      ),
    );
  }
}

class _AlphabetBook extends StatefulWidget {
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
  State<_AlphabetBook> createState() => _AlphabetBookState();
}

class _AlphabetBookState extends State<_AlphabetBook> {
  final ScrollController _scrollController = ScrollController();
  late List<GlobalKey> _tileKeys;

  @override
  void initState() {
    super.initState();
    _resetKeys();
    _scheduleNextCueVisibility();
  }

  @override
  void didUpdateWidget(covariant _AlphabetBook oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.language != widget.language ||
        oldWidget.data.length != widget.data.length) {
      _resetKeys();
    }
    if (oldWidget.selected != widget.selected ||
        oldWidget.language != widget.language) {
      _scheduleNextCueVisibility();
    }
  }

  void _resetKeys() {
    _tileKeys = List<GlobalKey>.generate(
      widget.data.length,
      (index) => GlobalKey(debugLabel: '${widget.language}-letter-$index'),
    );
  }

  void _scheduleNextCueVisibility() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients || widget.data.isEmpty) {
        return;
      }
      final nextIndex = (widget.selected + 1) % widget.data.length;
      final targetContext = _tileKeys[nextIndex].currentContext;
      final animations = context.read<AppState>().animations;
      final crossesBanglaGroup =
          widget.language == 'bangla' && widget.selected == 10;
      if (nextIndex == 0) {
        _scrollController.jumpTo(_scrollController.position.minScrollExtent);
        return;
      }
      if (crossesBanglaGroup || targetContext == null) {
        _scrollToEstimatedNext(nextIndex, animations);
        return;
      }
      Scrollable.ensureVisible(
        targetContext,
        duration:
            animations ? const Duration(milliseconds: 380) : Duration.zero,
        curve: Curves.easeOutCubic,
        alignment: 0,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _scrollToEstimatedNext(int nextIndex, bool animations) {
    final position = _scrollController.position;
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 720
        ? 8
        : width >= 480
            ? 6
            : 5;
    final tileExtent = width >= 600 ? 68.0 : 60.0;
    const spacing = 10.0;
    const headingExtent = 37.0;
    const gridPadding = 10.0;

    double gridHeight(int count) {
      final rows = (count / columns).ceil();
      return gridPadding + rows * tileExtent + max(0, rows - 1) * spacing;
    }

    double tileTop;
    if (widget.language == 'bangla' && nextIndex >= 11) {
      final consonantHeadingTop = headingExtent + gridHeight(11);
      if (widget.selected == 10) {
        tileTop = consonantHeadingTop;
      } else {
        final row = (nextIndex - 11) ~/ columns;
        tileTop = consonantHeadingTop +
            headingExtent +
            gridPadding / 2 +
            row * (tileExtent + spacing);
      }
    } else {
      final row = nextIndex ~/ columns;
      tileTop = nextIndex == 0
          ? 0
          : headingExtent + gridPadding / 2 + row * (tileExtent + spacing);
    }

    final tileBottom = tileTop + tileExtent;
    var target = position.pixels;
    if (tileTop < position.pixels) {
      target = tileTop - 8;
    } else if (tileBottom > position.pixels + position.viewportDimension) {
      target = tileBottom - position.viewportDimension + 8;
    }
    target = target.clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < 1) return;
    if (animations) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isBangla = widget.language == 'bangla';
    final isArabic = widget.language == 'arabic';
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
            key: const ValueKey('alphabet-scroll'),
            controller: _scrollController,
            cacheExtent: 5000,
            slivers: [
              if (isBangla) ...[
                const _BookHeading('স্বরবর্ণ'),
                _letterGrid(context, 0, 11, false),
                const _BookHeading('ব্যঞ্জনবর্ণ'),
                _letterGrid(context, 11, widget.data.length, false),
              ] else ...[
                _BookHeading(isArabic ? 'الحروف العربية' : 'A – Z'),
                _letterGrid(context, 0, widget.data.length, isArabic),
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
            final active = index == widget.selected;
            final next = index == (widget.selected + 1) % widget.data.length;
            final tile = Material(
              color: active ? const Color(0xffffcf36) : Colors.white,
              elevation: active ? 4 : 1,
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                key: ValueKey('letter-${widget.language}-$index'),
                borderRadius: BorderRadius.circular(13),
                onTap: () => widget.onSelected(index),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.data[index].letter,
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
            return Semantics(
              key: _tileKeys[index],
              button: true,
              selected: active,
              excludeSemantics: true,
              label: next
                  ? 'পরের অক্ষর ${widget.data[index].letter}'
                  : widget.data[index].letter,
              child: next
                  ? _NextLetterCue(
                      key:
                          ValueKey('next-letter-cue-${widget.language}-$index'),
                      enabled: context.watch<AppState>().animations,
                      child: tile,
                    )
                  : tile,
            );
          },
          childCount: end - start,
        ),
      ),
    );
  }
}

class _NextLetterCue extends StatefulWidget {
  const _NextLetterCue({
    super.key,
    required this.enabled,
    required this.child,
  });

  final bool enabled;
  final Widget child;

  @override
  State<_NextLetterCue> createState() => _NextLetterCueState();
}

class _NextLetterCueState extends State<_NextLetterCue>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _NextLetterCue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) _syncAnimation();
  }

  void _syncAnimation() {
    if (widget.enabled) {
      _controller.repeat();
    } else {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final phase = _controller.value;
          final pulse =
              widget.enabled && phase < .55 ? sin((phase / .55) * pi) : 0.0;
          return Transform.scale(
            scale: 1 + pulse * .05,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: const Color(0xff24bfc9),
                  width: 2.5 + pulse * 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xff5ee1a2)
                        .withValues(alpha: .38 + pulse * .35),
                    blurRadius: 7 + pulse * 10,
                    spreadRadius: 1 + pulse * 2,
                  ),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(child: child!),
                  Positioned(
                    top: 2 - pulse * 3,
                    right: 2,
                    child: IgnorePointer(
                      child: Container(
                        key: const ValueKey('next-letter-arrow'),
                        width: 23,
                        height: 23,
                        decoration: BoxDecoration(
                          color: const Color(0xffffd24a),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.orange.withValues(alpha: .45),
                              blurRadius: 5 + pulse * 4,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: Color(0xff5c348a),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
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

void audioMissing(BuildContext context) => GameFeedbackOverlay.show(
      context,
      const GameFeedback(
        message: 'এই শব্দটির অডিও এখনো যোগ করা হয়নি',
        kind: FeedbackKind.info,
      ),
    );

class NumberUiMetrics {
  const NumberUiMetrics._({required this.tablet});

  factory NumberUiMetrics.fromWidth(double width) =>
      NumberUiMetrics._(tablet: width >= 600);

  final bool tablet;
  double get menuHeight => tablet ? 154 : 144;
  double get menuIconRadius => tablet ? 34 : 28;
  double get menuTitleSize => tablet ? 26 : 22;
  double get menuDescriptionSize => tablet ? 17 : 16;
  double get promptSize => tablet ? 34 : 28;
  double get numberSize => tablet ? 176 : 132;
  double get countObjectSize => tablet ? 120 : 96;
  double get answerWidth => tablet ? 132 : 104;
  double get answerHeight => tablet ? 84 : 72;
  double get answerTextSize => tablet ? 28 : 24;
  double get comparisonWidth => tablet ? 210 : 140;
  double get comparisonHeight => tablet ? 210 : 160;
  double get comparisonTextSize => tablet ? 112 : 84;
  double get mascotStripHeight => tablet ? 96 : 74;
  double get mascotSpacing => tablet ? 10 : 6;
}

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
    if (activity == 'compare' && a == b) {
      b = (b + 1) % (limit + 1);
    }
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
      AudioService.instance.playEffect('retry');
      AudioService.instance.playGuide('try_again');
      GameFeedbackOverlay.show(
        context,
        const GameFeedback(
          message: 'আবার চেষ্টা করো — তুমি পারবে!',
          kind: FeedbackKind.retry,
        ),
      );
      return;
    }
    AudioService.instance.playEffect('correct');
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
      GameFeedbackOverlay.show(
        context,
        const GameFeedback(
          message: 'দারুণ! ⭐',
          kind: FeedbackKind.success,
        ),
      );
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

  Widget _menu() => LayoutBuilder(builder: (context, constraints) {
        final metrics = NumberUiMetrics.fromWidth(constraints.maxWidth);
        final activities = [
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
        ];
        return ListView(padding: const EdgeInsets.all(14), children: [
          Text('তোমার লেভেল বেছে নাও',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: metrics.tablet ? 24 : 20,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: Difficulty.values
                  .map((d) => ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: ChoiceChip(
                            key: ValueKey('number-difficulty-${d.name}'),
                            selected: d == difficulty,
                            label: Text(d.label,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w800)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 10),
                            onSelected: (_) => setState(() {
                                  difficulty = d;
                                  _newQuestion();
                                })),
                      ))
                  .toList()),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: activities.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: metrics.tablet ? 2 : 1,
              mainAxisExtent: metrics.menuHeight,
              crossAxisSpacing: 12,
              mainAxisSpacing: 10,
            ),
            itemBuilder: (context, index) {
              final item = activities[index];
              return Card(
                margin: EdgeInsets.zero,
                color: item.$5.withValues(alpha: .92),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('number-menu-${item.$1}'),
                  onTap: () => setState(() {
                    activity = item.$1;
                    round = score = 0;
                    _newQuestion();
                  }),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(children: [
                      CircleAvatar(
                        radius: metrics.menuIconRadius,
                        backgroundColor: Colors.white,
                        child: Icon(item.$4,
                            color: item.$5,
                            size: metrics.menuIconRadius * 1.15),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.$2,
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: metrics.menuTitleSize,
                                    fontWeight: FontWeight.w900)),
                            const SizedBox(height: 4),
                            Text(item.$3,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: metrics.menuDescriptionSize,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      Icon(Icons.play_circle_fill,
                          color: Colors.white, size: metrics.tablet ? 48 : 42),
                    ]),
                  ),
                ),
              );
            },
          ),
          SizedBox(height: metrics.mascotSpacing),
          _numberMascotStrip(
            metrics,
            key: const ValueKey('number-menu-mascot'),
          ),
        ]);
      });

  Widget _numberMascotStrip(NumberUiMetrics metrics, {required Key key}) =>
      SizedBox(
        key: key,
        height: metrics.mascotStripHeight,
        child: Align(
          alignment: Alignment.centerRight,
          child: IgnorePointer(
            child: SizedBox(
              width: metrics.mascotStripHeight * 1.15,
              height: metrics.mascotStripHeight,
              child: const MascotGuide(
                compact: true,
                showBubble: false,
                message: GuideMessage(
                  bn: 'তুমি পারবে!',
                  reaction: GuideReaction.happy,
                ),
              ),
            ),
          ),
        ),
      );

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
    return LayoutBuilder(builder: (context, constraints) {
      final metrics = NumberUiMetrics.fromWidth(constraints.maxWidth);
      return Column(children: [
        Text(
            '${difficulty.label} • ${round + 1}/${difficulty.rounds} • ⭐ $score',
            style: TextStyle(
                fontSize: metrics.tablet ? 20 : 16,
                fontWeight: FontWeight.w900)),
        Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Text(prompt,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: metrics.promptSize,
                    fontWeight: FontWeight.w900))),
        Expanded(
          child: LayoutBuilder(builder: (context, visualConstraints) {
            if (activity == 'compare') {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(minHeight: visualConstraints.maxHeight),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _numberCard(a, metrics, 'left'),
                      _numberCard(b, metrics, 'right'),
                    ],
                  ),
                ),
              );
            }
            if (activity == 'count') {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(
                    answer,
                    (i) => TweenAnimationBuilder<double>(
                      key: ValueKey('number-count-object-$i'),
                      duration: Duration(milliseconds: 180 + i * 30),
                      tween: Tween(begin: 0, end: 1),
                      builder: (_, v, child) =>
                          Transform.scale(scale: v, child: child),
                      child: Photo(imageId, size: metrics.countObjectSize),
                    ),
                  ),
                ),
              );
            }
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints:
                    BoxConstraints(minHeight: visualConstraints.maxHeight),
                child: Center(
                  child: Text(
                    banglaNumber(activity == 'recognize' ? answer : a),
                    key: const ValueKey('number-main-display'),
                    style: TextStyle(
                        fontSize: metrics.numberSize,
                        color: Colors.red,
                        fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            );
          }),
        ),
        SizedBox(height: metrics.mascotSpacing),
        _numberMascotStrip(
          metrics,
          key: const ValueKey('number-mascot'),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 9,
            runSpacing: 9,
            children: choices
                .map((n) => SizedBox(
                      key: ValueKey('number-answer-$n'),
                      width: metrics.answerWidth,
                      height: metrics.answerHeight,
                      child: ElevatedButton(
                        onPressed: () => _choose(n),
                        style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6)),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('${banglaNumber(n)} / $n',
                              style: TextStyle(
                                  fontSize: metrics.answerTextSize,
                                  fontWeight: FontWeight.w900)),
                        ),
                      ),
                    ))
                .toList(),
          ),
        ),
      ]);
    });
  }

  Widget _numberCard(int n, NumberUiMetrics metrics, String position) =>
      SizedBox(
        key: ValueKey('number-compare-$position'),
        width: metrics.comparisonWidth,
        height: metrics.comparisonHeight,
        child: Card(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _choose(n),
            child: Center(
              child: Text(banglaNumber(n),
                  style: TextStyle(
                      fontSize: metrics.comparisonTextSize,
                      fontWeight: FontWeight.w900,
                      color: Colors.indigo)),
            ),
          ),
        ),
      );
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
                                    GameFeedbackOverlay.show(
                                      context,
                                      const GameFeedback(
                                        message: 'দারুণ! ⭐',
                                        kind: FeedbackKind.success,
                                      ),
                                    );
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
  Timer? _advanceTimer;
  bool inputLocked = false;
  String? selectedAnswer;

  int get totalRounds => quizRoundCount(difficulty);

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    super.dispose();
  }

  void reset() {
    _advanceTimer?.cancel();
    deck = QuestionDeck(quizIds);
    round = score = 0;
    inputLocked = false;
    selectedAnswer = null;
    make();
  }

  void make() {
    current = deck.next();
    final distractors = quizIds.where((id) => id != current).toList()
      ..shuffle();
    options = [current, ...distractors.take(difficulty.choiceCount - 1)]
      ..shuffle();
    if (widget.listen) AudioService.instance.playVocabulary(current);
  }

  void answer(String id) {
    if (inputLocked) return;
    if (id != current) {
      AudioService.instance.playEffect('retry');
      AudioService.instance.playGuide('try_again');
      GameFeedbackOverlay.show(
        context,
        const GameFeedback(
          message: 'আবার চেষ্টা করো — তুমি পারবে!',
          kind: FeedbackKind.retry,
        ),
      );
      return;
    }
    AudioService.instance.playEffect('correct');
    final isFinalRound = round == totalRounds - 1;
    setState(() {
      inputLocked = true;
      selectedAnswer = id;
      score++;
    });
    GameFeedbackOverlay.show(
      context,
      const GameFeedback(
        message: 'দারুণ! ⭐',
        kind: FeedbackKind.success,
      ),
    );
    final animationsEnabled = context.read<AppState>().animations;
    _advanceTimer = Timer(
      Duration(milliseconds: animationsEnabled ? 700 : 250),
      () {
        if (!mounted) return;
        if (isFinalRound) {
          context.read<AppState>().complete(score);
          showDialog<void>(
            context: context,
            builder: (_) => Win(
              score: score,
              replay: () {
                Navigator.pop(context);
                if (mounted) setState(reset);
              },
            ),
          );
          return;
        }
        setState(() {
          round++;
          inputLocked = false;
          selectedAnswer = null;
          make();
        });
      },
    );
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
          tween: Tween(begin: 0, end: (round + 1) / totalRounds),
          builder: (_, v, __) =>
              LinearProgressIndicator(value: v, minHeight: 9)),
      Text('রাউন্ড ${round + 1}/$totalRounds • ⭐ $score',
          style: const TextStyle(fontWeight: FontWeight.w900)),
      if (widget.listen) ...[
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton.filled(
              onPressed: () async {
                final played =
                    await AudioService.instance.playVocabulary(current);
                if (!played && context.mounted) audioMissing(context);
              },
              icon: const Icon(Icons.volume_up, size: 36)),
          const SizedBox(width: 8),
          Flexible(
              child: Text('“${correct.bn}” শুনে সঠিক ছবি বেছে নাও',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900)))
        ])
      ] else ...[
        const SizedBox(height: 12),
        Text('${correct.bn} কোনটি?',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900))
      ],
      const SizedBox(height: 10),
      Expanded(
          flex: 4,
          child: LayoutBuilder(builder: (context, constraints) {
            final columns = constraints.maxWidth >= 700 ? 3 : 2;
            return GridView.builder(
                key: const ValueKey('quiz-answer-grid'),
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 14),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    childAspectRatio: 1,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10),
                itemCount: options.length,
                itemBuilder: (_, i) {
                  final id = options[i];
                  final selected = inputLocked && selectedAnswer == id;
                  return AnimatedScale(
                    key: ValueKey('quiz-option-$id'),
                    scale: selected ? 1.04 : 1,
                    duration: const Duration(milliseconds: 180),
                    child: Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color:
                              selected ? Colors.green.shade600 : Colors.white,
                          width: selected ? 4 : 2,
                        ),
                      ),
                      child: InkWell(
                        key: ValueKey('quiz-answer-$id'),
                        onTap: inputLocked ? null : () => answer(id),
                        child: Photo(
                          id,
                          width: double.infinity,
                          height: double.infinity,
                          contentPadding: const EdgeInsets.all(3),
                        ),
                      ),
                    ),
                  );
                });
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
      AudioService.instance.playEffect('retry');
      GameFeedbackOverlay.show(
        context,
        const GameFeedback(
          message: 'আবার গুনে দেখো!',
          kind: FeedbackKind.retry,
        ),
      );
      return;
    }
    AudioService.instance.playEffect('correct');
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
      GameFeedbackOverlay.show(
        context,
        const GameFeedback(
          message: 'চমৎকার! ঠিক গুনেছ ⭐',
          kind: FeedbackKind.success,
        ),
      );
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
  int _audioRequest = 0;
  List<String> built = [];
  late List<Item> deck;
  late List<String> tiles;
  @override
  void initState() {
    super.initState();
    reset();
    _scheduleTargetAudio();
  }

  String get _audioLanguage => banglaMode ? 'bangla' : 'english';

  Future<void> _playTargetAudio({bool reportMissing = false}) async {
    final item = deck[index];
    final service = AudioService.instance;
    if (!service.hasVocabularyClip(item.imageId, language: _audioLanguage)) {
      if (reportMissing && mounted) audioMissing(context);
      return;
    }
    await service.playVocabulary(item.imageId, language: _audioLanguage);
  }

  void _scheduleTargetAudio() {
    final request = ++_audioRequest;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || request != _audioRequest) return;
      _playTargetAudio();
    });
  }

  @override
  void dispose() {
    _audioRequest++;
    AudioService.instance.stopVoice();
    super.dispose();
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
      AudioService.instance.playEffect('retry');
      GameFeedbackOverlay.show(
        context,
        const GameFeedback(
          message: 'আবার চেষ্টা করো! চাইলে ইঙ্গিত নাও।',
          kind: FeedbackKind.retry,
        ),
      );
      return;
    }
    AudioService.instance.playEffect('correct');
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
                _scheduleTargetAudio();
              }));
    } else {
      GameFeedbackOverlay.show(
        context,
        const GameFeedback(
          message: 'দারুণ! শব্দটি ঠিক হয়েছে ⭐',
          kind: FeedbackKind.success,
        ),
      );
      setState(() {
        index++;
        prepare();
      });
      _scheduleTargetAudio();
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
          onSelectionChanged: (v) {
            setState(() {
              banglaMode = v.first;
              reset();
            });
            _scheduleTargetAudio();
          }),
      Text('${index + 1}/8 • ⭐ $score',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w900)),
      Center(child: Photo(item.imageId, size: 175)),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(
          child: Text(item.english,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18)),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: banglaMode ? 'শব্দটি আবার শুনুন' : 'Replay the word',
          child: IconButton.filledTonal(
            key: const Key('word-audio-replay'),
            tooltip: banglaMode ? 'আবার শুনুন' : 'Listen again',
            onPressed: () => _playTargetAudio(reportMissing: true),
            icon: Icon(AudioService.instance
                    .hasVocabularyClip(item.imageId, language: _audioLanguage)
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded),
          ),
        ),
      ]),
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
    AudioService.instance.playEffect('flip');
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
            Future.delayed(const Duration(milliseconds: 250), () {
              if (!mounted) return;
              showDialog(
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
                      }));
            });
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

enum TracePhase { introducing, demonstrating, practicing, completed }

class _TraceState extends State<Trace> with TickerProviderStateMixin {
  String lessonKey = 'bangla-অ';
  String traceLanguage = 'bangla';
  TracePhase phase = TracePhase.introducing;
  bool lessonOpen = false;
  bool completionShown = false;
  int demoVersion = 0;
  Size canvasSize = const Size(300, 300);
  VectorLessonGeometry? geometry;
  final List<StrokeCoverageTracker> strokeCoverage = [];
  int activeStroke = 0;
  bool validGesture = false;
  int? activePointer;
  bool showIdleHint = false;
  Timer? _demoTimer;
  Timer? _introTimer;
  Timer? _idleHintTimer;
  late final AnimationController _demoController;
  late final AnimationController _fadeController;
  late final AnimationController _hintController;
  late final Map<String, ScrollController> _launcherScrollControllers;

  LetterStrokeLesson get lesson => letterStrokeLessons[lessonKey]!;

  @override
  void initState() {
    super.initState();
    _demoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: 1,
    );
    _hintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _launcherScrollControllers = {
      for (final language in const ['bangla', 'english', 'arabic'])
        language: ScrollController(),
    };
  }

  @override
  void dispose() {
    _demoTimer?.cancel();
    _introTimer?.cancel();
    _idleHintTimer?.cancel();
    _demoController.dispose();
    _fadeController.dispose();
    _hintController.dispose();
    for (final controller in _launcherScrollControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadLesson() async {
    _demoTimer?.cancel();
    _introTimer?.cancel();
    _idleHintTimer?.cancel();
    _hintController.stop();
    _demoController.stop();
    _fadeController.stop();
    final version = ++demoVersion;
    setState(() {
      phase = TracePhase.introducing;
      completionShown = false;
      geometry = null;
      strokeCoverage.clear();
      activeStroke = 0;
      validGesture = false;
      activePointer = null;
      showIdleHint = false;
    });
    final loaded = await TracingGeometryRepository.instance.load(lesson);
    if (!mounted || version != demoVersion) return;
    setState(() {
      geometry = loaded;
      strokeCoverage.addAll(loaded.strokes.map((_) => StrokeCoverageTracker(
            segmentCount: lesson.assist.coverageSegments,
          )));
    });
    final audioIndex = _lessonAudioIndex;
    final played = audioIndex != null &&
            AudioService.instance.hasLessonClip(traceLanguage, audioIndex)
        ? await AudioService.instance
            .playPronunciationAndWait(audioIndex, traceLanguage)
        : false;
    if (!mounted || version != demoVersion) return;
    _introTimer = Timer(
      Duration(milliseconds: played ? 160 : 180),
      () {
        if (!mounted || version != demoVersion) return;
        _runDemonstration(version, nextPhase: TracePhase.practicing);
      },
    );
  }

  List<MapEntry<String, LetterStrokeLesson>> _languageLessons(
          [String? language]) =>
      letterStrokeLessons.entries
          .where((entry) => entry.value.language == (language ?? traceLanguage))
          .toList(growable: false);

  int? get _lessonAudioIndex {
    final lessons = EducationalContentRepository.lessonsFor(traceLanguage);
    final letter = lesson.letter;
    final index = lessons.indexWhere((item) => traceLanguage == 'english'
        ? item.letter.split(' ').first == letter
        : item.letter == letter);
    return index < 0 ? null : index;
  }

  Item? get _lessonContent {
    final index = _lessonAudioIndex;
    final lessons = EducationalContentRepository.lessonsFor(traceLanguage);
    return index == null ? null : lessons[index];
  }

  Future<bool> _playLessonAudio() async {
    final index = _lessonAudioIndex;
    if (index == null ||
        !AudioService.instance.hasLessonClip(traceLanguage, index)) {
      return false;
    }
    return AudioService.instance.playPronunciation(index, traceLanguage);
  }

  Future<void> _runDemonstration(
    int version, {
    required TracePhase nextPhase,
  }) async {
    _demoTimer?.cancel();
    _demoController
      ..stop()
      ..value = 0;
    _fadeController
      ..stop()
      ..value = 1;
    if (mounted) setState(() => phase = TracePhase.demonstrating);
    AudioService.instance.playEffect('stroke_start');
    AudioService.instance.playGuide('watch_first');
    final animationsEnabled = context.read<AppState>().animations;
    if (!animationsEnabled) {
      _demoController.value = 1;
      _demoTimer = Timer(const Duration(milliseconds: 650), () {
        if (!mounted || version != demoVersion) return;
        _fadeController.value = 0;
        setState(() => phase = nextPhase);
        if (nextPhase == TracePhase.practicing) _scheduleIdleHint();
        AudioService.instance.playGuide(
            nextPhase == TracePhase.completed ? 'great' : 'your_turn');
      });
      return;
    }
    try {
      await _demoController.forward(from: 0).orCancel;
      if (!mounted || version != demoVersion) return;
      await _fadeController.reverse(from: 1).orCancel;
      if (!mounted || version != demoVersion) return;
      setState(() => phase = nextPhase);
      if (nextPhase == TracePhase.practicing) _scheduleIdleHint();
      AudioService.instance
          .playGuide(nextPhase == TracePhase.completed ? 'great' : 'your_turn');
    } on TickerCanceled {
      // A new letter or route replaced this demonstration.
    }
  }

  void _replayDemonstration() {
    if (geometry == null ||
        phase == TracePhase.demonstrating ||
        phase == TracePhase.introducing) {
      return;
    }
    if (phase == TracePhase.completed) {
      for (final coverage in strokeCoverage) {
        coverage.clear();
      }
      activeStroke = 0;
      completionShown = false;
    }
    final returnPhase = phase;
    final version = ++demoVersion;
    _runDemonstration(
      version,
      nextPhase: returnPhase == TracePhase.completed
          ? TracePhase.practicing
          : returnPhase,
    );
  }

  void _openLesson(String key) {
    lessonKey = key;
    traceLanguage = letterStrokeLessons[key]!.language;
    lessonOpen = true;
    _loadLesson();
  }

  void _closeLesson() {
    _introTimer?.cancel();
    _demoTimer?.cancel();
    _idleHintTimer?.cancel();
    _demoController.stop();
    _fadeController.stop();
    _hintController.stop();
    demoVersion++;
    AudioService.instance.stopVoice();
    setState(() {
      lessonOpen = false;
      geometry = null;
      strokeCoverage.clear();
      activePointer = null;
      showIdleHint = false;
    });
  }

  void _chooseLanguage(String language) {
    if (traceLanguage == language) return;
    setState(() => traceLanguage = language);
  }

  Offset _viewBoxPoint(Offset localPosition) {
    final loaded = geometry!;
    return TraceViewport.contain(canvasSize, loaded.viewBox)
        .toViewBox(localPosition);
  }

  void _hideIdleHint() {
    _idleHintTimer?.cancel();
    _hintController.stop();
    if (showIdleHint && mounted) setState(() => showIdleHint = false);
  }

  void _scheduleIdleHint() {
    _idleHintTimer?.cancel();
    if (phase != TracePhase.practicing ||
        activeStroke >= strokeCoverage.length) {
      return;
    }
    _idleHintTimer = Timer(lesson.assist.idleHintDelay, () {
      if (!mounted || phase != TracePhase.practicing || activePointer != null) {
        return;
      }
      setState(() => showIdleHint = true);
      if (context.read<AppState>().animations) {
        _hintController.repeat(reverse: true);
      }
    });
  }

  bool _isNearActivePath(PathProjection projection) {
    final loaded = geometry;
    if (loaded == null) return false;
    final viewport = TraceViewport.contain(canvasSize, loaded.viewBox);
    return projection.distance * viewport.scale <=
        lesson.assist.touchToleranceDp;
  }

  void _pointerDown(PointerDownEvent event) {
    final loaded = geometry;
    if (phase != TracePhase.practicing ||
        loaded == null ||
        activeStroke >= loaded.strokes.length ||
        activePointer != null) {
      return;
    }
    final point = _viewBoxPoint(event.localPosition);
    final stroke = loaded.strokes[activeStroke];
    final projection = stroke.project(point);
    final accepted = _isNearActivePath(projection);
    _hideIdleHint();
    setState(() {
      activePointer = accepted ? event.pointer : null;
      validGesture = accepted;
      if (accepted) strokeCoverage[activeStroke].begin(projection.fraction);
    });
    if (!accepted) _scheduleIdleHint();
  }

  void _pointerMove(PointerMoveEvent event) {
    final loaded = geometry;
    if (!validGesture ||
        activePointer != event.pointer ||
        loaded == null ||
        activeStroke >= loaded.strokes.length) {
      return;
    }
    final point = _viewBoxPoint(event.localPosition);
    final projection = loaded.strokes[activeStroke].project(point);
    if (!_isNearActivePath(projection)) return;
    setState(() {
      strokeCoverage[activeStroke].update(projection.fraction);
    });
    if (strokeCoverage[activeStroke].coverage >=
        loaded.strokes[activeStroke].requiredCoverage) {
      _pointerUp(event);
    }
  }

  void _pointerUp(PointerEvent event) {
    if (activePointer != event.pointer) return;
    final loaded = geometry;
    if (loaded == null || activeStroke >= loaded.strokes.length) return;
    final stroke = loaded.strokes[activeStroke];
    final coverage = strokeCoverage[activeStroke];
    coverage.endGesture();
    final accepted = isGuidedStrokeComplete(
      validStart: validGesture,
      progress: coverage.coverage,
      requiredCoverage: stroke.requiredCoverage,
    );
    setState(() {
      if (accepted) {
        coverage.complete();
        activeStroke++;
        AudioService.instance.playEffect('stroke_complete');
      }
      validGesture = false;
      activePointer = null;
    });
    if (accepted &&
        lesson.assist.autoFinish &&
        activeStroke == loaded.strokes.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _completeLesson());
    } else {
      _scheduleIdleHint();
    }
  }

  void _completeLesson() {
    final loaded = geometry;
    if (!mounted ||
        completionShown ||
        loaded == null ||
        activeStroke != loaded.strokes.length) {
      return;
    }
    _idleHintTimer?.cancel();
    _hintController.stop();
    completionShown = true;
    AudioService.instance.playEffect('celebrate');
    AudioService.instance.playGuide('great');
    setState(() {
      phase = TracePhase.completed;
      showIdleHint = false;
      activePointer = null;
    });
    final state = context.read<AppState>();
    if (!state.tracedLetters.contains(lessonKey)) state.complete(1);
    state.traceCompleted(lessonKey);
  }

  void _nextLesson() {
    if (phase != TracePhase.completed) return;
    final entries = _languageLessons();
    final index = entries.indexWhere((entry) => entry.key == lessonKey);
    AudioService.instance.playGuide('next_letter');
    _openLesson(entries[(index + 1) % entries.length].key);
  }

  void _clearTrace() {
    if (phase == TracePhase.introducing || phase == TracePhase.demonstrating) {
      return;
    }
    setState(() {
      for (final coverage in strokeCoverage) {
        coverage.clear();
      }
      activeStroke = 0;
      phase = TracePhase.practicing;
      completionShown = false;
      validGesture = false;
      activePointer = null;
      showIdleHint = false;
    });
    _scheduleIdleHint();
  }

  Offset? _practiceHintPoint(Size size) {
    final loaded = geometry;
    if (!showIdleHint ||
        loaded == null ||
        activeStroke >= loaded.strokes.length ||
        activeStroke >= strokeCoverage.length) {
      return null;
    }
    final fraction = strokeCoverage[activeStroke].nextIncompleteFraction;
    return TraceViewport.contain(size, loaded.viewBox)
        .toCanvas(loaded.strokes[activeStroke].pointAt(fraction));
  }

  Offset? _demonstrationPoint(Size size) {
    final loaded = geometry;
    if (loaded == null || loaded.strokes.isEmpty) return null;
    final total = loaded.strokes.fold<double>(0, (sum, s) => sum + s.length);
    var target = total * _demoController.value;
    for (final stroke in loaded.strokes) {
      if (target <= stroke.length) {
        return TraceViewport.contain(size, loaded.viewBox)
            .toCanvas(stroke.pointAt(target / stroke.length));
      }
      target -= stroke.length;
    }
    return TraceViewport.contain(size, loaded.viewBox)
        .toCanvas(loaded.strokes.last.pointAt(1));
  }

  Widget _buildLauncher(BuildContext context) {
    final entries = _languageLessons();
    final traced = context.watch<AppState>().tracedLetters;
    final grid = GridView.builder(
      key: ValueKey('trace-launcher-grid-$traceLanguage'),
      controller: _launcherScrollControllers[traceLanguage],
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 112,
        mainAxisExtent: 96,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: entries.length,
      itemBuilder: (_, index) {
        final entry = entries[index];
        final complete = traced.contains(entry.key);
        return Semantics(
          button: true,
          label: '${entry.value.letter} লেখা শিখি',
          child: Card(
            key: ValueKey('trace-letter-${entry.key}'),
            elevation: 5,
            color: complete ? const Color(0xffffe27a) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(
                color: complete
                    ? const Color(0xffffa600)
                    : const Color(0xff55aee8),
                width: 2.5,
              ),
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openLesson(entry.key),
              child: Stack(
                children: [
                  Center(
                    child: Text(
                      entry.value.letter,
                      style: const TextStyle(
                        fontSize: 42,
                        color: Color(0xff174b79),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (complete)
                    const Positioned(
                      right: 7,
                      top: 6,
                      child: Icon(Icons.star_rounded,
                          color: Color(0xffff9700), size: 22),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
    return SafeArea(
      child: Column(
        children: [
          Row(
            children: [
              IconButton.filled(
                key: const ValueKey('trace-launcher-back'),
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back),
              ),
              const Expanded(child: Wood('লিখে শিখি')),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 9,
            children: [
              for (final entry in const [
                ('bangla', 'বাংলা'),
                ('english', 'English'),
                ('arabic', 'العربية'),
              ])
                _TraceLanguageChip(
                  key: ValueKey('trace-language-${entry.$1}'),
                  selected: traceLanguage == entry.$1,
                  label: entry.$2,
                  onTap: () => _chooseLanguage(entry.$1),
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 15, 16, 3),
            child: Text(
              'যে অক্ষরটি লিখতে চাও, সেটিতে ট্যাপ করো',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Color(0xff573118),
              ),
            ),
          ),
          Expanded(
            child: traceLanguage == 'arabic'
                ? Directionality(textDirection: TextDirection.rtl, child: grid)
                : grid,
          ),
        ],
      ),
    );
  }

  Widget _buildLesson(BuildContext context) {
    final content = _lessonContent;
    final audioIndex = _lessonAudioIndex;
    final audioAvailable = audioIndex != null &&
        AudioService.instance.hasLessonClip(traceLanguage, audioIndex);
    final busy =
        phase == TracePhase.introducing || phase == TracePhase.demonstrating;
    final instruction = switch (phase) {
      TracePhase.introducing =>
        content == null ? lesson.letter : '${lesson.letter} — ${content.word}',
      TracePhase.demonstrating => 'আগে ভালো করে দেখো',
      TracePhase.practicing => 'এবার তুমি নিজে লেখো',
      TracePhase.completed => 'দারুণ! খুব সুন্দর হয়েছে ⭐',
    };
    return SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            children: [
              SizedBox(
                height: 58,
                child: Row(
                  children: [
                    const SizedBox(width: 8),
                    IconButton.filled(
                      key: const ValueKey('trace-close-lesson'),
                      tooltip: 'অক্ষর বাছাইয়ে ফিরুন',
                      onPressed: _closeLesson,
                      icon: const Icon(Icons.close_rounded, size: 30),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: Container(
                          key: ValueKey(instruction),
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xfffffff0).withValues(alpha: .94),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                                color: const Color(0xffffb323), width: 2),
                          ),
                          child: Text(
                            instruction,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Color(0xff573118),
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      key: const ValueKey('trace-speaker'),
                      tooltip:
                          audioAvailable ? 'অক্ষরটি শুনুন' : 'অডিও পাওয়া যায়নি',
                      onPressed:
                          audioAvailable ? () => _playLessonAudio() : null,
                      icon: Icon(audioAvailable
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    canvasSize = Size(
                        constraints.maxWidth, max(1, constraints.maxHeight));
                    return Listener(
                      key: const ValueKey('trace-canvas'),
                      behavior: HitTestBehavior.opaque,
                      onPointerDown:
                          phase == TracePhase.practicing ? _pointerDown : null,
                      onPointerMove:
                          phase == TracePhase.practicing ? _pointerMove : null,
                      onPointerUp:
                          phase == TracePhase.practicing ? _pointerUp : null,
                      onPointerCancel:
                          phase == TracePhase.practicing ? _pointerUp : null,
                      child: AnimatedBuilder(
                        animation: Listenable.merge([
                          _demoController,
                          _fadeController,
                          _hintController
                        ]),
                        builder: (_, __) {
                          final hand = _demonstrationPoint(canvasSize);
                          final practiceHand = _practiceHintPoint(canvasSize);
                          return Stack(
                            fit: StackFit.expand,
                            clipBehavior: Clip.none,
                            children: [
                              CustomPaint(
                                painter: TracePaint(
                                  geometry,
                                  strokeCoverage,
                                  activeStroke,
                                  phase: phase,
                                  demonstrationProgress: _demoController.value,
                                  demonstrationOpacity: _fadeController.value,
                                ),
                              ),
                              if (phase == TracePhase.demonstrating &&
                                  hand != null)
                                Positioned(
                                  key: const ValueKey('trace-hand-guide'),
                                  left: hand.dx - 25,
                                  top: hand.dy - 20,
                                  child: IgnorePointer(
                                    child: Transform.rotate(
                                      angle: -.35,
                                      child: const Icon(
                                        Icons.touch_app_rounded,
                                        size: 54,
                                        color: Color(0xffffb02e),
                                        shadows: [
                                          Shadow(
                                              color: Colors.white,
                                              blurRadius: 7),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              if (phase == TracePhase.practicing &&
                                  practiceHand != null)
                                Positioned(
                                  key: const ValueKey('trace-idle-hand-hint'),
                                  left: practiceHand.dx - 27,
                                  top: practiceHand.dy -
                                      24 +
                                      (_hintController.value * 10),
                                  child: IgnorePointer(
                                    child: Transform.scale(
                                      scale: 1 + _hintController.value * .08,
                                      child: const Icon(
                                        Icons.touch_app_rounded,
                                        size: 58,
                                        color: Color(0xffffa51f),
                                        shadows: [
                                          Shadow(
                                              color: Colors.white,
                                              blurRadius: 10),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              if (phase == TracePhase.completed)
                                const _TraceCelebration(),
                            ],
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
              SizedBox(
                height: 92,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const SizedBox(width: 92),
                    if (phase == TracePhase.completed) ...[
                      _TraceRoundButton(
                        key: const ValueKey('trace-replay'),
                        icon: Icons.replay_rounded,
                        label: 'আবার',
                        color: const Color(0xffff9e22),
                        onTap: _replayDemonstration,
                      ),
                      const SizedBox(width: 12),
                      _TraceRoundButton(
                        key: const ValueKey('trace-next'),
                        icon: Icons.arrow_forward_rounded,
                        label: 'পরেরটি',
                        color: const Color(0xff6d35e8),
                        onTap: _nextLesson,
                      ),
                    ] else ...[
                      _TraceRoundButton(
                        key: const ValueKey('trace-clear'),
                        icon: Icons.delete_sweep_rounded,
                        label: 'মুছুন',
                        color: Colors.orange,
                        onTap: busy ? null : _clearTrace,
                      ),
                      const SizedBox(width: 9),
                      _TraceRoundButton(
                        key: const ValueKey('trace-replay'),
                        icon: Icons.replay_rounded,
                        label: busy ? 'দেখছি' : 'দেখাও',
                        color: const Color(0xff6d35e8),
                        onTap: busy ? null : _replayDemonstration,
                      ),
                    ],
                    const SizedBox(width: 12),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: 2,
            bottom: 3,
            child: IgnorePointer(
              child: MascotGuide(
                compact: true,
                showBubble: false,
                message: GuideMessage(
                  bn: instruction,
                  reaction: phase == TracePhase.completed
                      ? GuideReaction.celebrate
                      : phase == TracePhase.demonstrating
                          ? GuideReaction.point
                          : GuideReaction.happy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
      data: Theme.of(context).copyWith(splashFactory: InkRipple.splashFactory),
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const _TraceForestBackdrop(),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween(begin: .98, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(lessonOpen ? 'lesson' : 'launcher'),
                child: lessonOpen
                    ? _buildLesson(context)
                    : _buildLauncher(context),
              ),
            ),
          ],
        ),
      ));
}

class _TraceRoundButton extends StatelessWidget {
  const _TraceRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        child: Material(
          color: onTap == null ? Colors.grey.shade400 : color,
          elevation: onTap == null ? 0 : 5,
          borderRadius: BorderRadius.circular(26),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(
              width: 92,
              height: 58,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 27),
                  Text(label,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      );
}

class _TraceLanguageChip extends StatelessWidget {
  const _TraceLanguageChip({
    super.key,
    required this.selected,
    required this.label,
    required this.onTap,
  });
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 52, minWidth: 92),
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? const Color(0xffffdf71) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? const Color(0xffff9e22)
                    : const Color(0xff477c9e),
                width: selected ? 3 : 2,
              ),
              boxShadow: selected
                  ? const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: Color(0xff173f5d),
              ),
            ),
          ),
        ),
      );
}

class _TraceCelebration extends StatelessWidget {
  const _TraceCelebration();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
        child: Stack(
          children: [
            Positioned(
                left: 28,
                top: 35,
                child: Text('⭐', style: TextStyle(fontSize: 32))),
            Positioned(
                right: 35,
                top: 70,
                child: Text('✨', style: TextStyle(fontSize: 34))),
            Positioned(
                left: 55,
                bottom: 55,
                child: Text('🎉', style: TextStyle(fontSize: 34))),
            Positioned(
                right: 50,
                bottom: 35,
                child: Text('⭐', style: TextStyle(fontSize: 28))),
          ],
        ),
      );
}

class _TraceForestBackdrop extends StatelessWidget {
  const _TraceForestBackdrop();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff5ed1f5), Color(0xffbff4e0), Color(0xff91e55a)],
            stops: [0, .68, 1],
          ),
        ),
        child: Stack(
          children: [
            Positioned(left: -35, top: 65, child: _TraceTree()),
            Positioned(right: -35, top: 95, child: _TraceTree()),
            Positioned(
                left: 42,
                top: 54,
                child: Icon(Icons.cloud, color: Colors.white70, size: 72)),
            Positioned(
                right: 70,
                top: 30,
                child: Icon(Icons.cloud, color: Colors.white60, size: 58)),
          ],
        ),
      );
}

class _TraceTree extends StatelessWidget {
  const _TraceTree();

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 125,
        height: 240,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: 82,
              child: Container(
                width: 33,
                height: 158,
                decoration: BoxDecoration(
                  color: const Color(0xffb86b25),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            const Icon(Icons.park_rounded, size: 132, color: Color(0xff38bd49)),
          ],
        ),
      );
}

class TracePaint extends CustomPainter {
  TracePaint(
    this.geometry,
    this.strokeCoverage,
    this.activeStroke, {
    required this.phase,
    required this.demonstrationProgress,
    required this.demonstrationOpacity,
  });
  final VectorLessonGeometry? geometry;
  final List<StrokeCoverageTracker> strokeCoverage;
  final int activeStroke;
  final TracePhase phase;
  final double demonstrationProgress;
  final double demonstrationOpacity;

  static Paint progressPaint(VectorLessonGeometry geometry) => Paint()
    ..color = const Color(0xffef3340)
    ..strokeWidth = geometry.guideWidth * 1.12
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  // Flutter's Canvas/Size names are shortened here to keep the dense painter
  // calculations readable.
  @override
  // ignore: avoid_renaming_method_parameters
  void paint(Canvas c, Size s) {
    final loaded = geometry;
    if (loaded == null) return;
    final viewport = TraceViewport.contain(s, loaded.viewBox);
    c.save();
    c.translate(viewport.offset.dx, viewport.offset.dy);
    c.scale(viewport.scale);
    final guidePaint = Paint()
      ..color = phase == TracePhase.completed
          ? const Color(0xffef3340)
          : const Color(0xff17616a).withValues(alpha: .52)
      ..strokeWidth = loaded.guideWidth * 1.45
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final demoPaint = Paint()
      ..color = const Color(0xffffad25).withValues(alpha: demonstrationOpacity)
      ..strokeWidth = loaded.traceWidth * 1.45
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final totalLength =
        loaded.strokes.fold<double>(0, (sum, item) => sum + item.length);
    var consumed = 0.0;
    for (var strokeIndex = 0;
        strokeIndex < loaded.strokes.length;
        strokeIndex++) {
      final stroke = loaded.strokes[strokeIndex];
      guidePaint.color = phase == TracePhase.completed
          ? const Color(0xffef3340)
          : strokeIndex == activeStroke && phase == TracePhase.practicing
              ? const Color(0xff17616a)
              : const Color(0xff17616a).withValues(alpha: .48);
      c.drawPath(stroke.path, guidePaint);
      if (phase == TracePhase.demonstrating ||
          (phase == TracePhase.practicing && strokeIndex == activeStroke)) {
        final dotPaint = Paint()..color = Colors.white.withValues(alpha: .95);
        final dotCount = min(7, max(3, (stroke.length / 150).floor()));
        for (var dot = 0; dot <= dotCount; dot++) {
          c.drawCircle(stroke.pointAt(dot / dotCount), 11, dotPaint);
        }
      }
      final visibleLength = phase == TracePhase.demonstrating
          ? (demonstrationProgress * totalLength - consumed)
              .clamp(0.0, stroke.length)
          : 0.0;
      if (visibleLength > 0) {
        var remaining = visibleLength;
        for (final metric in stroke.metrics) {
          if (remaining <= 0) break;
          final end = min(metric.length, remaining);
          c.drawPath(metric.extractPath(0, end), demoPaint);
          remaining -= end;
        }
      }
      consumed += stroke.length;
      final isActive = stroke.order - 1 == activeStroke;
      final showMarkers = phase == TracePhase.demonstrating ||
          (phase == TracePhase.practicing && isActive);
      if (showMarkers) {
        final fractions = phase == TracePhase.practicing
            ? <double>[
                strokeIndex < strokeCoverage.length
                    ? strokeCoverage[strokeIndex].nextIncompleteFraction
                    : 0,
              ]
            : stroke.guideFractions;
        for (final fraction in fractions) {
          final point = stroke.pointAt(fraction);
          c.drawCircle(
            point,
            phase == TracePhase.practicing && isActive ? 25 : 12,
            Paint()
              ..color = isActive
                  ? Colors.green.shade600
                  : Colors.green.withValues(alpha: .62),
          );
        }
      }
    }
    final finishedPaint = progressPaint(loaded);
    final activePaint = progressPaint(loaded);

    if (phase == TracePhase.completed) {
      for (final stroke in loaded.strokes) {
        c.drawPath(stroke.path, finishedPaint);
      }
    } else {
      for (var index = 0;
          index < loaded.strokes.length && index < strokeCoverage.length;
          index++) {
        final paint = index < activeStroke ? finishedPaint : activePaint;
        for (final range in strokeCoverage[index].ranges) {
          final overlap = .5 / strokeCoverage[index].segmentCount;
          c.drawPath(
            loaded.strokes[index].extractFractionRange(
              max(0, range.start - overlap),
              min(1, range.end + overlap),
            ),
            paint,
          );
        }
      }
    }
    c.restore();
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
                      AudioService.instance.playVocabulary(imageId);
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
                                        onPressed: () async {
                                          final played = await AudioService
                                              .instance
                                              .playVocabulary(imageId);
                                          if (!played && context.mounted) {
                                            audioMissing(context);
                                          }
                                        },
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
            onTap: () => context.push('/parent')),
        ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('গোপনীয়তা নীতি'),
            subtitle: const Text('Privacy Policy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/privacy'))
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
        Card(
            child: ListTile(
                leading:
                    const Icon(Icons.privacy_tip_outlined, color: Colors.blue),
                title: const Text('গোপনীয়তা নীতি'),
                subtitle: const Text('Privacy Policy'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/privacy'))),
      ],
    ])));
  }
}
