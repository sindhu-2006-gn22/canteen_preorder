import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Canteen System',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      home: const MainScreen(),
    );
  }
}

// ---------------- MODELS ----------------

class MenuItem {
  final String id;
  final String name;
  final double price;
  final String emoji;

  MenuItem(this.id, this.name, this.price, this.emoji);
}

class CartItem {
  final MenuItem item;
  int qty;

  CartItem(this.item, this.qty);
}

class Order {
  final String id;
  final int token;
  final List<CartItem> items;
  String status;

  Order(this.id, this.token, this.items, this.status);
}

// ---------------- PROVIDERS ----------------

class CartProvider extends ChangeNotifier {
  List<CartItem> items = [];

  void add(MenuItem item) {
    final index = items.indexWhere((e) => e.item.id == item.id);
    if (index != -1) {
      items[index].qty++;
    } else {
      items.add(CartItem(item, 1));
    }
    notifyListeners();
  }

  void update(String id, int change) {
    final i = items.indexWhere((e) => e.item.id == id);
    if (i != -1) {
      items[i].qty += change;
      if (items[i].qty <= 0) items.removeAt(i);
      notifyListeners();
    }
  }

  int get count => items.fold(0, (s, e) => s + e.qty);
  double get total => items.fold(0, (s, e) => s + e.qty * e.item.price);

  void clear() {
    items.clear();
    notifyListeners();
  }
}

class OrderProvider extends ChangeNotifier {
  List<Order> orders = [];
  int token = 1;

  void place(List<CartItem> cart) {
    final order = Order(
      DateTime.now().toString(),
      token++,
      List.from(cart),
      "Queued",
    );

    orders.insert(0, order);
    notifyListeners();

    Future.delayed(const Duration(seconds: 5), () {
      order.status = "Preparing";
      notifyListeners();
    });

    Future.delayed(const Duration(seconds: 10), () {
      order.status = "Ready";
      notifyListeners();
    });
  }
}

// ---------------- MAIN NAV ----------------

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int index = 0;

  final screens = [
    const HomeScreen(),
    const CartScreen(),
    const OrdersScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: screens[index],

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              blurRadius: 10,
              color: Colors.black.withOpacity(0.1),
            )
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: index,
          onTap: (i) => setState(() => index = i),
          selectedItemColor: Colors.orange,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
            BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: "Cart"),
            BottomNavigationBarItem(icon: Icon(Icons.receipt), label: "Orders"),
          ],
        ),
      ),
    );
  }
}

// ---------------- HOME ----------------

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final menu = [
      MenuItem('1', 'Burger', 50, '🍔'),
      MenuItem('2', 'Tea', 20, '☕'),
      MenuItem('3', 'Pizza', 90, '🍕'),
      MenuItem('4', 'Noodles', 60, '🍜'),
      MenuItem('5', 'Fries', 40, '🍟'),
      MenuItem('6', 'Thali', 80, '🍛'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text("Menu"), backgroundColor: Colors.orange),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: menu.length,
        itemBuilder: (_, i) {
          final item = menu[i];

          return Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: Text(item.emoji, style: const TextStyle(fontSize: 30)),
              title: Text(item.name),
              subtitle: Text("₹${item.price}"),
              trailing: ElevatedButton(
                onPressed: () => context.read<CartProvider>().add(item),
                child: const Text("Add"),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------- CART ----------------

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final order = context.read<OrderProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text("Cart")),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: cart.items.map((e) => ListTile(
                title: Text(e.item.name),
                trailing: Text("x${e.qty}"),
              )).toList(),
            ),
          ),
          Text("Total: ₹${cart.total}", style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () {
              order.place(cart.items);
              cart.clear();
              Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentScreen()));
            },
            child: const Text("Confirm Order"),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ---------------- PAYMENT ----------------

class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Payment")),
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderStatusScreen()));
          },
          child: const Text("Pay & Continue"),
        ),
      ),
    );
  }
}

// ---------------- ORDER STATUS ----------------

class OrderStatusScreen extends StatelessWidget {
  const OrderStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().orders.first;

    return Scaffold(
      appBar: AppBar(title: const Text("Order Status")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("🎟 Token #${order.token}",
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text("Status: ${order.status}",
                  style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 30),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 12,
                      color: Colors.black.withOpacity(0.1),
                    )
                  ],
                ),
                child: QrImageView(
                  data: order.id,
                  size: 200,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "Show this QR at counter",
                style: TextStyle(color: Colors.grey),
              )
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- ORDERS ----------------

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderProvider>().orders;

    return Scaffold(
      appBar: AppBar(title: const Text("Orders")),
      body: ListView(
        children: orders.map((o) => ListTile(
          title: Text("Token ${o.token}"),
          subtitle: Text(o.status),
        )).toList(),
      ),
    );
  }
}