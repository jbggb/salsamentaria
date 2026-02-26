import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'models/item_carrito.dart';
import 'pages/catalogo_page.dart';
import 'pages/carrito_page.dart';
import 'pages/historial_page.dart';
import 'pages/perfil_page.dart';
import 'services/carrito_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ElGranMolinoApp());
}

class ElGranMolinoApp extends StatefulWidget {
  const ElGranMolinoApp({super.key});

  @override
  State<ElGranMolinoApp> createState() => _ElGranMolinoAppState();
}

class _ElGranMolinoAppState extends State<ElGranMolinoApp> {
  List<ItemCarrito> listaCarrito = [];
  final ValueNotifier<bool> estaLogueadoNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();

    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        estaLogueadoNotifier.value = true;
        final itemsGuardados = await CarritoService.cargar();
        if (mounted) {
          setState(() => listaCarrito = itemsGuardados);
        }
      } else {
        estaLogueadoNotifier.value = false;
        if (mounted) {
          setState(() => listaCarrito.clear());
        }
      }
    });
  }

  void iniciarSesion() {
    setState(() {});
  }

  // ✅ categoria agregado al método
  void agregarAlCarrito(
    String nombre,
    int cantidad,
    double precio,
    String idProducto, {
    String imagen = '',
    String categoria = '', // ✅ NUEVO
  }) {
    setState(() {
      final index =
          listaCarrito.indexWhere((item) => item.idProducto == idProducto);
      if (index >= 0) {
        listaCarrito[index] = ItemCarrito(
          nombre: listaCarrito[index].nombre,
          cantidad: listaCarrito[index].cantidad + cantidad,
          precio: listaCarrito[index].precio,
          idProducto: listaCarrito[index].idProducto,
          imagen: listaCarrito[index].imagen,
          categoria: listaCarrito[index].categoria, // ✅ preservar categoria
        );
      } else {
        listaCarrito.add(ItemCarrito(
          nombre: nombre,
          cantidad: cantidad,
          precio: precio,
          idProducto: idProducto,
          imagen: imagen,
          categoria: categoria, // ✅ NUEVO
        ));
      }
    });
    CarritoService.guardar(listaCarrito);
  }

  void actualizarCarrito() {
    setState(() {});
    CarritoService.guardar(listaCarrito);
  }

  int get conteoTotal =>
      listaCarrito.fold(0, (sum, item) => sum + item.cantidad);

  @override
  void dispose() {
    estaLogueadoNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'El Gran Molino',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.teal, brightness: Brightness.light),
      ),
      home: _NavigationPage(
        totalCarrito: conteoTotal,
        alAgregar: agregarAlCarrito,
        itemsCarrito: listaCarrito,
        estaLogueadoNotifier: estaLogueadoNotifier,
        onLogin: iniciarSesion,
        onActualizarCarrito: actualizarCarrito,
      ),
    );
  }
}

class _NavigationPage extends StatefulWidget {
  final int totalCarrito;
  final Function(String, int, double, String, {String imagen, String categoria}) alAgregar; // ✅
  final List<ItemCarrito> itemsCarrito;
  final ValueNotifier<bool> estaLogueadoNotifier;
  final VoidCallback onLogin;
  final VoidCallback onActualizarCarrito;

  const _NavigationPage({
    required this.totalCarrito,
    required this.alAgregar,
    required this.itemsCarrito,
    required this.estaLogueadoNotifier,
    required this.onLogin,
    required this.onActualizarCarrito,
  });

  @override
  State<_NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<_NavigationPage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      CatalogoPage(
        totalCarrito: widget.totalCarrito,
        alAgregar: widget.alAgregar,
        itemsCarrito: widget.itemsCarrito,
        estaLogueadoNotifier: widget.estaLogueadoNotifier,
        onLogin: widget.onLogin,
        onActualizarCarrito: widget.onActualizarCarrito,
        onIrAlCarrito: () => setState(() => _currentIndex = 1),
      ),
      CarritoPage(
        items: widget.itemsCarrito,
        estaLogueadoNotifier: widget.estaLogueadoNotifier,
        onLogin: widget.onLogin,
        onActualizarCarrito: widget.onActualizarCarrito,
        onVolverAlCatalogo: () => setState(() => _currentIndex = 0),
        alAgregar: widget.alAgregar,
        totalCarrito: widget.totalCarrito,
      ),
      const HistorialPage(),
      PerfilPage(onLogin: widget.onLogin),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) =>
            setState(() => _currentIndex = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Catálogo',
          ),
          NavigationDestination(
            icon: Badge(
              label: Text('${widget.totalCarrito}'),
              isLabelVisible: widget.totalCarrito > 0,
              backgroundColor: Colors.red,
              textColor: Colors.white,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: Badge(
              label: Text('${widget.totalCarrito}'),
              isLabelVisible: widget.totalCarrito > 0,
              backgroundColor: Colors.red,
              textColor: Colors.white,
              child: const Icon(Icons.shopping_cart),
            ),
            label: 'Carrito',
          ),
          const NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Historial',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}