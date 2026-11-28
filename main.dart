import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Th {
  final String name, desc;
  final Color a, b, bg1, bg2;
  const Th(this.name, this.desc, this.a, this.b, this.bg1, this.bg2);
}

const themes = [
  Th('Neon Red', 'Classic holographic red & cyan', Color(0xFFFF174F), Color(0xFF55DFFF), Color(0xFF3A0C20), Color(0xFF07050A)),
  Th('Cyber Blue', 'Cool electric blue & aqua', Color(0xFF1D63FF), Color(0xFF59D2FF), Color(0xFF0C2250), Color(0xFF050A14)),
  Th('Ultra Violet', 'Deep violet & magenta glow', Color(0xFF8A2BFF), Color(0xFFF06BFF), Color(0xFF2A0C50), Color(0xFF0A0514)),
];

class Pkg {
  final String name, category, validity, quota, detail, tax;
  final int price;
  Pkg(Map<String, dynamic> j)
      : name = '${j['name']}',
        category = '${j['category']}',
        validity = '${j['validity'] ?? ''}',
        quota = '${j['quota'] ?? ''}',
        detail = '${j['detail'] ?? ''}',
        tax = '${j['tax'] ?? ''}',
        price = ((j['price'] ?? 0) as num).toInt();
}

String fmt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

class AppState extends ChangeNotifier {
  List<Pkg> all = [];
  int theme = 0, tab = 0;
  bool bg = true;
  Set<String> favs = {};
  String cat = 'All', q = '', sort = 'default';
  late SharedPreferences sp;
  Th get th => themes[theme];

  Future<void> init() async {
    sp = await SharedPreferences.getInstance();
    theme = (sp.getInt('theme') ?? 0).clamp(0, themes.length - 1);
    bg = sp.getBool('bg') ?? true;
    favs = (sp.getStringList('favs') ?? []).toSet();
    final raw = await rootBundle.loadString('assets/packages.json');
    all = (jsonDecode(raw) as List).map((e) => Pkg(e as Map<String, dynamic>)).toList();
  }

  void set(void Function() f) {
    f();
    notifyListeners();
  }

  void setTheme(int i) {
    theme = i;
    sp.setInt('theme', i);
    notifyListeners();
  }

  void toggleBg(bool v) {
    bg = v;
    sp.setBool('bg', v);
    notifyListeners();
  }

  void toggleFav(String n) {
    favs.contains(n) ? favs.remove(n) : favs.add(n);
    sp.setStringList('favs', favs.toList());
    notifyListeners();
  }

  List<Pkg> list() {
    var r = all.where((p) => cat == 'All' || p.category == cat).toList();
    final t = q.toLowerCase().split(' ').where((e) => e.isNotEmpty).toList();
    if (t.isNotEmpty) {
      r = r.where((p) {
        final h = '${p.name} ${p.category} ${p.price} ${p.validity} ${p.quota} ${p.detail}'.toLowerCase();
        return t.every((x) => h.contains(x));
      }).toList();
    }
    if (sort == 'low') r.sort((a, b) => a.price.compareTo(b.price));
    if (sort == 'high') r.sort((a, b) => b.price.compareTo(a.price));
    return r;
  }
}

final st = AppState();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await st.init();
  runApp(const HoloApp());
}

class HoloApp extends StatelessWidget {
  const HoloApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: st,
        builder: (c, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Dialog Holo',
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorSchemeSeed: st.th.a,
            scaffoldBackgroundColor: st.th.bg2,
          ),
          home: Shell(),
        ),
      );
}

BoxDecoration glass(Th t, {double r = 16, bool glow = false}) => BoxDecoration(
      borderRadius: BorderRadius.circular(r),
      border: Border.all(color: t.a.withOpacity(.55)),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [t.a.withOpacity(.16), t.bg2.withOpacity(.88)],
      ),
      boxShadow: [BoxShadow(color: t.a.withOpacity(glow ? .35 : .14), blurRadius: glow ? 22 : 10)],
    );

OutlineInputBorder ob(Color c, [double w = 1]) =>
    OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));

InputDecoration deco(Th t, String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
      prefixIcon: Icon(Icons.search, color: t.b),
      filled: true,
      fillColor: t.bg2.withOpacity(.85),
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      border: ob(t.a.withOpacity(.6)),
      enabledBorder: ob(t.a.withOpacity(.6)),
      focusedBorder: ob(t.b, 1.6),
    );

class Shell extends StatelessWidget {
  Shell({super.key});
  @override
  Widget build(BuildContext context) {
    final t = st.th;
    final pages = <Widget>[HomePage(), PkgPage(), PkgPage(fav: true), SettingsPage()];
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(center: const Alignment(0, -1.1), radius: 1.3, colors: [t.bg1, t.bg2], stops: const [0, .7]),
        ),
        child: Stack(children: [
          if (st.bg) Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: Particles()))),
          SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              transitionBuilder: (w, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(position: Tween(begin: const Offset(.05, 0), end: Offset.zero).animate(a), child: w),
              ),
              child: KeyedSubtree(key: ValueKey(st.tab), child: pages[st.tab]),
            ),
          ),
        ]),
      ),
      bottomNavigationBar: NavBar(),
    );
  }
}

class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  Press({super.key, required this.child, this.onTap, this.scale = .94});
  @override
  State<Press> createState() => _PressS();
}

class _PressS extends State<Press> {
  bool d = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => d = true),
        onTapUp: (_) => setState(() => d = false),
        onTapCancel: () => setState(() => d = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap?.call();
        },
        child: AnimatedScale(scale: d ? widget.scale : 1, duration: const Duration(milliseconds: 110), curve: Curves.easeOut, child: widget.child),
      );
}

class HoloButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool filled;
  HoloButton(this.label, this.onTap, {super.key, this.icon, this.filled = true});
  @override
  State<HoloButton> createState() => _HB();
}

class _HB extends State<HoloButton> {
  bool d = false;
  @override
  Widget build(BuildContext context) {
    final t = st.th;
    final f = widget.filled;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => d = true),
      onTapUp: (_) => setState(() => d = false),
      onTapCancel: () => setState(() => d = false),
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: d ? .95 : 1,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: f ? LinearGradient(colors: [t.a, d ? t.b : t.a.withOpacity(.7)]) : null,
            color: f ? null : t.a.withOpacity(d ? .28 : .08),
            border: Border.all(color: f ? t.b.withOpacity(.7) : t.a),
            boxShadow: [BoxShadow(color: (f ? t.a : t.b).withOpacity(d ? .75 : .35), blurRadius: d ? 26 : 12)],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (widget.icon != null) ...[Icon(widget.icon, size: 18, color: f ? Colors.white : t.b), const SizedBox(width: 8)],
            Flexible(
              child: Text(widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: .8, color: f ? Colors.white : t.b)),
            ),
          ]),
        ),
      ),
    );
  }
}

class Chip2 extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  Chip2(this.label, this.on, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = st.th;
    return Press(
      scale: .9,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: on ? LinearGradient(colors: [t.a, t.a.withOpacity(.6)]) : null,
          color: on ? null : t.bg2.withOpacity(.8),
          border: Border.all(color: on ? t.b : t.a.withOpacity(.4)),
          boxShadow: on ? [BoxShadow(color: t.a.withOpacity(.55), blurRadius: 14)] : const <BoxShadow>[],
        ),
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: on ? FontWeight.w900 : FontWeight.w600)),
      ),
    );
  }
}

class FavStar extends StatefulWidget {
  final Pkg p;
  FavStar(this.p, {super.key});
  @override
  State<FavStar> createState() => _FS();
}

class _FS extends State<FavStar> {
  double s = 1;
  @override
  Widget build(BuildContext context) {
    final t = st.th;
    final on = st.favs.contains(widget.p.name);
    return Press(
      scale: .8,
      onTap: () {
        setState(() => s = 1.6);
        Future.delayed(const Duration(milliseconds: 170), () {
          if (mounted) setState(() => s = 1);
        });
        st.toggleFav(widget.p.name);
      },
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: AnimatedScale(
          scale: s,
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOutBack,
          child: Icon(on ? Icons.star : Icons.star_border, color: on ? const Color(0xFFFFC400) : t.b, size: 26),
        ),
      ),
    );
  }
}

class NavBar extends StatelessWidget {
  NavBar({super.key});
  Widget item(Th t, int i, IconData ic, IconData sel, String label, {int badge = 0}) {
    final on = st.tab == i;
    return Press(
      scale: .88,
      onTap: () => st.set(() => st.tab = i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: on ? 16 : 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: on ? LinearGradient(colors: [t.a, t.a.withOpacity(.55)]) : null,
          boxShadow: on ? [BoxShadow(color: t.a.withOpacity(.6), blurRadius: 16)] : const <BoxShadow>[],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Stack(clipBehavior: Clip.none, children: [
            AnimatedScale(
              scale: on ? 1.18 : 1,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              child: Icon(on ? sel : ic, color: on ? Colors.white : Colors.white60, size: 22),
            ),
            if (badge > 0)
              Positioned(
                right: -8,
                top: -7,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(color: t.b, shape: BoxShape.circle),
                  child: Text('$badge', style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.black)),
                ),
              ),
          ]),
          AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            child: on
                ? Padding(
                    padding: const EdgeInsets.only(left: 7),
                    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.white)),
                  )
                : const SizedBox.shrink(),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = st.th;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        padding: const EdgeInsets.all(6),
        decoration: glass(t, r: 28, glow: true),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          item(t, 0, Icons.home_outlined, Icons.home, 'Home'),
          item(t, 1, Icons.grid_view_outlined, Icons.grid_view, 'Packages'),
          item(t, 2, Icons.star_border, Icons.star, 'Saved', badge: st.favs.length),
          item(t, 3, Icons.settings_outlined, Icons.settings, 'Settings'),
        ]),
      ),
    );
  }
}

class Particles extends StatefulWidget {
  Particles({super.key});
  @override
  State<Particles> createState() => _PS();
}

class _PS extends State<Particles> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat();
  final List<List<double>> p = [];
  final Random r = Random();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _PP(c, p, r, st.th), size: Size.infinite);
}

class _PP extends CustomPainter {
  final List<List<double>> p;
  final Random r;
  final Th t;
  _PP(Animation<double> c, this.p, this.r, this.t) : super(repaint: c);
  @override
  void paint(Canvas cv, Size s) {
    if (p.isEmpty) {
      for (var i = 0; i < 36; i++) {
        p.add([r.nextDouble() * s.width, r.nextDouble() * s.height, (r.nextDouble() - .5) * .6, (r.nextDouble() - .5) * .6]);
      }
    }
    final dot = Paint();
    final line = Paint()..strokeWidth = .7;
    for (final q in p) {
      q[0] += q[2];
      q[1] += q[3];
      if (q[0] < 0 || q[0] > s.width) q[2] = -q[2];
      if (q[1] < 0 || q[1] > s.height) q[3] = -q[3];
    }
    for (var i = 0; i < p.length; i++) {
      final a = p[i];
      dot.color = (i % 3 == 0 ? t.b : t.a).withOpacity(.8);
      cv.drawCircle(Offset(a[0], a[1]), 1.7, dot);
      for (var j = i + 1; j < p.length; j++) {
        final b = p[j];
        final dx = a[0] - b[0], dy = a[1] - b[1];
        final d = sqrt(dx * dx + dy * dy);
        if (d < 110) {
          line.color = t.a.withOpacity((1 - d / 110) * .25);
          cv.drawLine(Offset(a[0], a[1]), Offset(b[0], b[1]), line);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PP o) => true;
}

class Orb extends StatefulWidget {
  Orb({super.key});
  @override
  State<Orb> createState() => _OrbS();
}

class _OrbS extends State<Orb> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = st.th;
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, -8 * c.value),
        child: Container(
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(center: const Alignment(-.35, -.4), colors: [Colors.white, t.a, t.bg1, t.bg2], stops: const [0, .2, .62, 1]),
            boxShadow: [BoxShadow(color: t.a.withOpacity(.6), blurRadius: 30)],
          ),
        ),
      ),
    );
  }
}

Widget priceBox(Th t, Pkg p, double size) => Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.b),
        color: t.b.withOpacity(.08),
        boxShadow: [BoxShadow(color: t.b.withOpacity(.3), blurRadius: 14)],
      ),
      child: Column(children: [
        Text('PACKAGE PRICE', style: TextStyle(fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w900, color: t.b)),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: p.price.toDouble()),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (c, v, _) => Text('Rs. ${fmt(v.round())}',
              style: TextStyle(fontSize: size, fontWeight: FontWeight.w900, color: Colors.white, shadows: [Shadow(color: t.b, blurRadius: 12)])),
        ),
        Text(p.tax, style: const TextStyle(fontSize: 9, color: Colors.white70)),
      ]),
    );

Widget tag(Th t, String s) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: t.a.withOpacity(.6)), color: t.a.withOpacity(.1)),
      child: Text(s, style: const TextStyle(fontSize: 10, color: Colors.white70)),
    );

void showNote(BuildContext c, Pkg p) => showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ListenableBuilder(
        listenable: st,
        builder: (ctx, _) {
          final t = st.th;
          return Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            decoration: BoxDecoration(
              color: t.bg2,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: t.a),
              boxShadow: [BoxShadow(color: t.a.withOpacity(.5), blurRadius: 30)],
            ),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('◈ HOLOGRAPHIC PACKAGE NOTE', style: TextStyle(fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w900, color: t.b)),
                const SizedBox(height: 10),
                Text(p.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                priceBox(t, p, 36),
                Text(p.detail, style: const TextStyle(fontSize: 13, height: 1.6, color: Colors.white70)),
                const SizedBox(height: 10),
                Text('◈ Category: ${p.category}\n◈ Data / allowance: ${p.quota}\n◈ Validity: ${p.validity}',
                    style: TextStyle(fontSize: 12, height: 1.8, color: t.b)),
                const SizedBox(height: 10),
                const Text('Reconfirm in MyDialog / #678# before activation because tariffs can change.',
                    style: TextStyle(fontSize: 10, color: Colors.white54)),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: HoloButton(st.favs.contains(p.name) ? 'REMOVE FROM FAVOURITES' : 'SAVE TO FAVOURITES', () => st.toggleFav(p.name),
                      icon: st.favs.contains(p.name) ? Icons.star : Icons.star_border),
                ),
              ]),
            ),
          );
        },
      ),
    );

class HomePage extends StatefulWidget {
  HomePage({super.key});
  @override
  State<HomePage> createState() => _HomeS();
}

class _HomeS extends State<HomePage> {
  final TextEditingController hc = TextEditingController();
  @override
  void dispose() {
    hc.dispose();
    super.dispose();
  }

  void go(String v) => st.set(() {
        st.q = v;
        st.cat = 'All';
        st.tab = 1;
      });

  Widget stat(Th t, num v, String label, String pre) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: glass(t, r: 14),
          child: Column(children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: v.toDouble()),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.easeOut,
              builder: (c, x, _) => Text('$pre${fmt(x.round())}',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: t.b, shadows: [Shadow(color: t.b, blurRadius: 10)])),
            ),
            Text(label, style: const TextStyle(fontSize: 9, letterSpacing: 1.5, color: Colors.white70, fontWeight: FontWeight.w800)),
          ]),
        ),
      );

  Widget tile(Th t, IconData ic, String name) => Press(
        scale: .95,
        onTap: () => st.set(() {
          st.cat = name;
          st.q = '';
          st.tab = 1;
        }),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: glass(t),
          child: Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(shape: BoxShape.circle, color: t.a.withOpacity(.18), border: Border.all(color: t.b.withOpacity(.6)), boxShadow: [BoxShadow(color: t.b.withOpacity(.35), blurRadius: 12)]),
              child: Icon(ic, color: t.b, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                Text('View  →', style: TextStyle(fontSize: 10, color: t.b)),
              ]),
            ),
          ]),
        ),
      );

  Widget quick(Th t, IconData ic, String label, VoidCallback f) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Press(
            scale: .9,
            onTap: f,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: glass(t, r: 14),
              child: Column(children: [
                Icon(ic, color: t.b),
                const SizedBox(height: 4),
                Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = st.th;
    final minP = st.all.isEmpty ? 0 : st.all.map((e) => e.price).reduce(min);
    final cats = st.all.map((e) => e.category).toSet().length;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(colors: [Color(0xFFFFB000), Color(0xFFFF174F), Color(0xFFA0004D)]),
            boxShadow: [BoxShadow(color: t.a.withOpacity(.6), blurRadius: 16)],
          ),
          child: const Text('D', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('DIALOG HOLO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .8)),
          Text('PACKAGE INTELLIGENCE', style: TextStyle(fontSize: 9, letterSpacing: 2, color: t.b)),
        ]),
        const Spacer(),
        Press(
          scale: .85,
          onTap: () => st.set(() => st.tab = 3),
          child: Container(width: 38, height: 38, decoration: glass(t, r: 12), child: Icon(Icons.settings, color: t.b, size: 20)),
        ),
      ]),
      const SizedBox(height: 16),
      Container(
        height: 190,
        padding: const EdgeInsets.all(20),
        decoration: glass(t, r: 22, glow: true),
        child: Stack(children: [
          Positioned(right: -6, top: 14, child: Orb()),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('◈ HOLOGRAPHIC INTERFACE · NATIVE', style: TextStyle(color: t.b, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            ShaderMask(
              shaderCallback: (r) => LinearGradient(colors: [t.a, t.b]).createShader(r),
              child: const Text('Find Your\nBest Package.', style: TextStyle(fontSize: 32, height: 1.1, fontWeight: FontWeight.w900, color: Colors.white)),
            ),
            const SizedBox(height: 10),
            const Text('Works fully offline.', style: TextStyle(fontSize: 12, color: Colors.white70)),
          ]),
        ]),
      ),
      const SizedBox(height: 14),
      Row(children: [stat(t, st.all.length, 'PACKAGES', ''), stat(t, cats, 'CATEGORIES', ''), stat(t, minP, 'FROM', 'Rs. ')]),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: TextField(
            controller: hc,
            decoration: deco(t, 'Search package, price, GB...'),
            textInputAction: TextInputAction.search,
            onSubmitted: go,
          ),
        ),
        const SizedBox(width: 8),
        HoloButton('SEARCH', () => go(hc.text), icon: Icons.search),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        quick(t, Icons.grid_view, 'All Packages', () => go('')),
        quick(t, Icons.star, st.favs.isEmpty ? 'Favourites' : 'Favourites (${st.favs.length})', () => st.set(() => st.tab = 2)),
        quick(t, Icons.palette_outlined, 'Themes', () => st.set(() => st.tab = 3)),
      ]),
      const SizedBox(height: 16),
      Text('Quick Categories', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: t.b)),
      const SizedBox(height: 10),
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.3,
        children: [
          tile(t, Icons.language, 'Anytime Data'),
          tile(t, Icons.chat_bubble_outline, 'Social Media'),
          tile(t, Icons.call, 'Calls & SMS'),
          tile(t, Icons.all_inclusive, 'Unlimited'),
        ],
      ),
    ]);
  }
}

class PkgPage extends StatefulWidget {
  final bool fav;
  PkgPage({super.key, this.fav = false});
  @override
  State<PkgPage> createState() => _PkgS();
}

class _PkgS extends State<PkgPage> {
  late final TextEditingController tc = TextEditingController(text: st.q);
  @override
  void dispose() {
    tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = st.th;
    final items = widget.fav ? st.all.where((p) => st.favs.contains(p.name)).toList() : st.list();
    final cats = ['All', ...st.all.map((e) => e.category).toSet()];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Press(
              scale: .85,
              onTap: () => st.set(() => st.tab = 0),
              child: Container(width: 36, height: 36, decoration: glass(t, r: 12), child: Icon(Icons.arrow_back_ios_new, size: 16, color: t.b)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(widget.fav ? 'Favourites' : (st.cat == 'All' ? 'All Packages' : '${st.cat} Packages'),
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
            ),
          ]),
          if (!widget.fav) ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TextField(controller: tc, onChanged: (v) => st.set(() => st.q = v), decoration: deco(t, 'Search name, price, data, calls...'))),
              PopupMenuButton<String>(
                icon: Icon(Icons.sort, color: t.b),
                onSelected: (v) => st.set(() => st.sort = v),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'default', child: Text('Default order')),
                  PopupMenuItem(value: 'low', child: Text('Price: low to high')),
                  PopupMenuItem(value: 'high', child: Text('Price: high to low')),
                ],
              ),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              height: 38,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final k in cats)
                  Chip2(k, st.cat == k, () => st.set(() => st.cat = k)),
              ]),
            ),
          ],
          const SizedBox(height: 8),
          Text('${items.length} verified price entries', style: const TextStyle(fontSize: 10, color: Colors.white54)),
        ]),
      ),
      Expanded(
        child: items.isEmpty
            ? Center(child: Text(widget.fav ? 'No saved packages yet.' : 'No matching packages found.', style: const TextStyle(color: Colors.white60)))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                itemCount: items.length,
                itemBuilder: (c, i) => PkgCard(items[i], i),
              ),
      ),
    ]);
  }
}

class PkgCard extends StatelessWidget {
  final Pkg p;
  final int i;
  PkgCard(this.p, this.i) : super(key: ValueKey(p.name));
  @override
  Widget build(BuildContext context) {
    final t = st.th;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + min(i, 8) * 60),
      curve: Curves.easeOutCubic,
      builder: (c, v, ch) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 20 * (1 - v)), child: ch)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: glass(t),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(p.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900))),
            FavStar(p),
          ]),
          priceBox(t, p, 26),
          Text(p.detail, style: const TextStyle(fontSize: 11, height: 1.5, color: Colors.white70)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [tag(t, p.quota), tag(t, p.validity)]),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: HoloButton('VIEW HOLOGRAPHIC NOTE  ↗', () => showNote(context, p), filled: false)),
        ]),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final t = st.th;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Settings', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
      const SizedBox(height: 16),
      Text('THEME', style: TextStyle(fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w900, color: t.b)),
      const SizedBox(height: 8),
      for (var i = 0; i < themes.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Press(
            scale: .96,
            onTap: () => st.setTheme(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.all(13),
              decoration: glass(t, glow: st.theme == i).copyWith(border: Border.all(color: st.theme == i ? t.b : t.a.withOpacity(.4), width: st.theme == i ? 1.8 : 1)),
              child: Row(children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(colors: [themes[i].a, themes[i].b]),
                    boxShadow: [BoxShadow(color: themes[i].a.withOpacity(.6), blurRadius: 16)],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(themes[i].name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                    Text(themes[i].desc, style: TextStyle(fontSize: 10, color: t.b)),
                  ]),
                ),
                if (st.theme == i) Icon(Icons.check_circle, color: t.b),
              ]),
            ),
          ),
        ),
      const SizedBox(height: 10),
      Text('EFFECTS', style: TextStyle(fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w900, color: t.b)),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        activeColor: t.a,
        title: const Text('Particle background', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        subtitle: const Text('Floating network behind the app', style: TextStyle(fontSize: 11)),
        value: st.bg,
        onChanged: st.toggleBg,
      ),
      const SizedBox(height: 16),
      const Text('Dialog Holo Finder v2.0 · Unofficial reference tool.\nPrices were checked on Dialog\'s official listings (28 Nov 2026). Reconfirm in MyDialog / #678# before activation.',
          style: TextStyle(fontSize: 10, color: Colors.white54, height: 1.6)),
    ]);
  }
}
