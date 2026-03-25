import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'models/item_carrito.dart';
import 'pages/catalogo/catalogo_page.dart';
import 'pages/carrito/carrito_page.dart';
import 'pages/historial_page.dart';
import 'pages/perfil_page.dart';
import 'services/carrito_service.dart';
import 'services/notification_service.dart';
import 'services/conectividad_service.dart';
import 'widgets/sin_conexion_overlay.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotificationService.inicializar();
  ConectividadService().inicializar();
  runApp(const GraneroDelNorteApp());
}

class GraneroDelNorteApp extends StatefulWidget {
  const GraneroDelNorteApp({super.key});
  @override
  State<GraneroDelNorteApp> createState() => _GraneroDelNorteAppState();
}

class _GraneroDelNorteAppState extends State<GraneroDelNorteApp> {
  List<ItemCarrito> listaCarrito = [];
  final ValueNotifier<bool> estaLogueadoNotifier = ValueNotifier<bool>(false);
  bool _splashListo = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _splashListo = true);
    });
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        estaLogueadoNotifier.value = true;
        await NotificationService.guardarToken();
        final items = await CarritoService.cargar();
        if (mounted) setState(() => listaCarrito = items);
      } else {
        estaLogueadoNotifier.value = false;
        await NotificationService.borrarToken();
        if (mounted) setState(() => listaCarrito.clear());
      }
    });
  }

  void iniciarSesion() => setState(() {});

  void agregarAlCarrito(String nombre, int cantidad, double precio,
      String idProducto, {String imagen = '', String categoria = ''}) {
    setState(() {
      final i = listaCarrito.indexWhere((x) => x.idProducto == idProducto);
      if (i >= 0) {
        listaCarrito[i] = ItemCarrito(
          nombre: listaCarrito[i].nombre,
          cantidad: listaCarrito[i].cantidad + cantidad,
          precio: listaCarrito[i].precio,
          idProducto: listaCarrito[i].idProducto,
          imagen: listaCarrito[i].imagen,
          categoria: listaCarrito[i].categoria,
        );
      } else {
        listaCarrito.add(ItemCarrito(
          nombre: nombre, cantidad: cantidad, precio: precio,
          idProducto: idProducto, imagen: imagen, categoria: categoria,
        ));
      }
    });
    CarritoService.guardar(listaCarrito);
  }

  void actualizarCarrito() {
    setState(() {});
    CarritoService.guardar(listaCarrito);
  }

  int get conteoTotal => listaCarrito.fold(0, (s, i) => s + i.cantidad);

  @override
  void dispose() {
    estaLogueadoNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Granero del Norte',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.teal, brightness: Brightness.light),
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: _splashListo
            ? _ConectividadWrapper(
                key: const ValueKey('app'),
                navigationChild: (ctx) => _NavigationPage(
                  totalCarrito: conteoTotal,
                  alAgregar: agregarAlCarrito,
                  itemsCarrito: listaCarrito,
                  estaLogueadoNotifier: estaLogueadoNotifier,
                  onLogin: iniciarSesion,
                  onActualizarCarrito: actualizarCarrito,
                ),
              )
            : const _SplashScreen(key: ValueKey('splash')),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// SPLASH SCREEN
// ══════════════════════════════════════════════════════════════
class _SplashScreen extends StatefulWidget {
  const _SplashScreen({super.key});
  @override
  State<_SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<_SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _escala;
  late Animation<double> _opacidad;
  late Animation<double> _textoOpacidad;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _escala = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _opacidad = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl,
            curve: const Interval(0.0, 0.5, curve: Curves.easeIn)));
    _textoOpacidad = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl,
            curve: const Interval(0.4, 1.0, curve: Curves.easeIn)));
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: _opacidad.value,
                child: Transform.scale(
                  scale: _escala.value,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(
                        color: Colors.teal.withOpacity(0.15),
                        blurRadius: 30, spreadRadius: 10)],
                    ),
                    padding: const EdgeInsets.all(18),
                    child: Image.asset('assets/logo.png',
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.storefront_rounded,
                            color: Colors.teal, size: 70)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Opacity(
                opacity: _textoOpacidad.value,
                child: Column(children: [
                  const Text('Granero del Norte',
                      style: TextStyle(fontSize: 26,
                          fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 6),
                  Text('Insumos Mayoristas',
                      style: TextStyle(fontSize: 14,
                          color: Colors.teal.shade600, letterSpacing: 1.2)),
                ]),
              ),
              const SizedBox(height: 48),
              Opacity(
                opacity: _textoOpacidad.value,
                child: SizedBox(width: 24, height: 24,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.teal.shade300)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Wrapper conectividad ──────────────────────────────────────
class _ConectividadWrapper extends StatefulWidget {
  final Widget Function(BuildContext) navigationChild;
  const _ConectividadWrapper({super.key, required this.navigationChild});
  @override
  State<_ConectividadWrapper> createState() => _ConectividadWrapperState();
}

class _ConectividadWrapperState extends State<_ConectividadWrapper> {
  bool _hayInternet = true;
  bool _mostrarOverlay = false;
  bool _verificando = false;

  @override
  void initState() {
    super.initState();
    _hayInternet = ConectividadService().hayInternet;
    _mostrarOverlay = !_hayInternet;
    ConectividadService().stream.listen((hay) {
      if (mounted) setState(() {
        _hayInternet = hay;
        _mostrarOverlay = !hay;
      });
    });
  }

  Future<void> _reintentar() async {
    setState(() => _verificando = true);
    final hay = await ConectividadService().verificar();
    if (mounted) setState(() {
      _hayInternet = hay;
      _mostrarOverlay = !hay;
      _verificando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      widget.navigationChild(context),
      if (_mostrarOverlay)
        Positioned.fill(child: Material(
          color: Colors.transparent,
          child: SinConexionOverlay(
            onReintentar: _reintentar,
            onExplorar: () => setState(() => _mostrarOverlay = false),
          ),
        )),
      if (_verificando)
        Positioned.fill(child: Container(
          color: Colors.black26,
          child: const Center(child: CircularProgressIndicator(color: Colors.teal)),
        )),
    ]);
  }
}

// ── Navegación ────────────────────────────────────────────────
class _NavigationPage extends StatefulWidget {
  final int totalCarrito;
  final Function(String, int, double, String, {String imagen, String categoria}) alAgregar;
  final List<ItemCarrito> itemsCarrito;
  final ValueNotifier<bool> estaLogueadoNotifier;
  final VoidCallback onLogin;
  final VoidCallback onActualizarCarrito;
  const _NavigationPage({
    required this.totalCarrito, required this.alAgregar,
    required this.itemsCarrito, required this.estaLogueadoNotifier,
    required this.onLogin, required this.onActualizarCarrito,
  });
  @override
  State<_NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<_NavigationPage> {
  int _currentIndex = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      CatalogoPage(
        totalCarrito: widget.totalCarrito, alAgregar: widget.alAgregar,
        itemsCarrito: widget.itemsCarrito, estaLogueadoNotifier: widget.estaLogueadoNotifier,
        onLogin: widget.onLogin, onActualizarCarrito: widget.onActualizarCarrito,
        onIrAlCarrito: () => setState(() => _currentIndex = 1),
      ),
      CarritoPage(
        items: widget.itemsCarrito, estaLogueadoNotifier: widget.estaLogueadoNotifier,
        onLogin: widget.onLogin, onActualizarCarrito: widget.onActualizarCarrito,
        onVolverAlCatalogo: () => setState(() => _currentIndex = 0),
        alAgregar: widget.alAgregar, totalCarrito: widget.totalCarrito,
      ),
      HistorialPage(
        alAgregar: widget.alAgregar,
        onIrAlCarrito: () => setState(() => _currentIndex = 1),
      ),
      PerfilPage(onLogin: widget.onLogin),
    ];
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Catálogo'),
          NavigationDestination(
            icon: Badge(label: Text('${widget.totalCarrito}'), isLabelVisible: widget.totalCarrito > 0, backgroundColor: Colors.red, textColor: Colors.white, child: const Icon(Icons.shopping_cart_outlined)),
            selectedIcon: Badge(label: Text('${widget.totalCarrito}'), isLabelVisible: widget.totalCarrito > 0, backgroundColor: Colors.red, textColor: Colors.white, child: const Icon(Icons.shopping_cart)),
            label: 'Carrito',
          ),
          const NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: 'Historial'),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}