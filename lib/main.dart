import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'dart:convert';

const firebaseConfig = FirebaseOptions(
  apiKey: "AIzaSyCxJ6VSCKLQA5NXO8C_b27Eu7hefLKoDj4",
  authDomain: "alisha-pos-v2.firebaseapp.com",
  projectId: "alisha-pos-v2",
  storageBucket: "alisha-pos-v2.firebasestorage.app",
  messagingSenderId: "505120357056",
  appId: "1:505120357056:web:ab81b6f2931b69a4bd0b25",
  measurementId: "G-EDLENV6C69",
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseConfig);
  await Hive.initFlutter();
  await Hive.openBox('eb');
  await Hive.openBox('pb');
  await Hive.openBox('cb');
  await Hive.openBox('sb');
  await Hive.openBox('db');
  await Hive.openBox('suppliers');
  await Hive.openBox('invoices');
  await Hive.openBox('orders');
  runApp(const AliciaPOS());
}
class AliciaPOS extends StatelessWidget {
  const AliciaPOS({super.key});
  @override
  Widget build(BuildContext c) {
    return MaterialApp(
      title: 'Alicia POS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext c) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (c, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasData) {
          return const HomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  bool loading = false;

  void login() async {
    if (emailCtrl.text.isEmpty || passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fill all fields'), backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailCtrl.text.trim(),
        password: passCtrl.text.trim(),
      );
    } on FirebaseAuthException catch (e) {
      String msg = 'Login failed';
      if (e.code == 'user-not-found') msg = 'No user found';
      else if (e.code == 'wrong-password') msg = 'Wrong password';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.store, size: 80, color: Colors.teal),
              const SizedBox(height: 16),
              const Text('Alicia POS', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.teal)),
              const SizedBox(height: 8),
              const Text('Business Made Easy', style: TextStyle(fontSize: 14, color: Colors.grey)),
              const SizedBox(height: 40),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passCtrl,
                decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)),
                obscureText: true,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: loading ? null : login,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                  child: loading ? const CircularProgressIndicator(color: Colors.white) : const Text('LOGIN', style: TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text("Don't have an account? Register"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final bizCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final locCtrl = TextEditingController();
  String category = 'Retail Shop';
  bool loading = false;

  final List<String> categories = [
    'Retail Shop', 'Supermarket', 'Pharmacy', 'Restaurant', 'Hardware',
    'Electronics', 'Salon', 'Boutique', 'Bakery', 'Butchery', 'Wholesale',
    'Bar', 'Stationery', 'Clothing', 'Mobile Money', 'Agrovet', 'Other',
  ];

  void register() async {
    if (bizCtrl.text.isEmpty || emailCtrl.text.isEmpty || passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Business name, email & password required'), backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => loading = true);
    try {
      final userCred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailCtrl.text.trim(),
        password: passCtrl.text.trim(),
      );
      await FirebaseFirestore.instance.collection('businesses').doc(userCred.user!.uid).set({
        'businessName': bizCtrl.text.trim(),
        'category': category,
        'phone': phoneCtrl.text.trim().isEmpty ? 'N/A' : phoneCtrl.text.trim(),
        'location': locCtrl.text.trim().isEmpty ? 'N/A' : locCtrl.text.trim(),
        'email': emailCtrl.text.trim(),
        'createdAt': DateTime.now().toIso8601String(),
        'role': 'admin',
      });
    } on FirebaseAuthException catch (e) {
      String msg = 'Error';
      if (e.code == 'email-already-in-use') msg = 'Email already registered';
      else if (e.code == 'weak-password') msg = 'Password too short (min 6)';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register Business'), backgroundColor: Colors.teal, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          TextField(controller: bizCtrl, decoration: const InputDecoration(labelText: 'Business Name', border: OutlineInputBorder(), prefixIcon: Icon(Icons.business))),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: category,
            decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder(), prefixIcon: Icon(Icons.category)),
            items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) => setState(() => category = v!),
          ),
          const SizedBox(height: 12),
          TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone', border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone))),
          const SizedBox(height: 12),
          TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Location', border: OutlineInputBorder(), prefixIcon: Icon(Icons.location_on))),
          const SizedBox(height: 12),
          TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email))),
          const SizedBox(height: 12),
          TextField(controller: passCtrl, decoration: const InputDecoration(labelText: 'Password (6+ chars)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)), obscureText: true),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity, height: 50,
            child: ElevatedButton(
              onPressed: loading ? null : register,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
              child: loading ? const CircularProgressIndicator(color: Colors.white) : const Text('REGISTER', style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Already have an account? Login')),
        ]),
      ),
    );
  }
}
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  int currentIndex = 0;

  @override
  Widget build(BuildContext c) {
    final screens = [
      const DashboardScreen(),
      const POSScreen(),
      const OrdersScreen(),
      const InventoryScreen(),
      const SuppliersScreen(),
      const AddStockScreen(),
      CustomersScreen(),
      ExpensesScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alicia POS'),
        centerTitle: true,
        backgroundColor: Theme.of(c).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: screens[currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (i) => setState(() => currentIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'Sell'),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.inventory), label: 'Products'),
          NavigationDestination(icon: Icon(Icons.local_shipping), label: 'Suppliers'),
          NavigationDestination(icon: Icon(Icons.add_shopping_cart), label: 'Stock'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Customers'),
          NavigationDestination(icon: Icon(Icons.money_off), label: 'Expenses'),
        ],
      ),
    );
  }
}
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext c) {
    final salesBox = Hive.box('sb');
    final expenseBox = Hive.box('eb');
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final month = DateTime.now().toIso8601String().substring(0, 7);

    double todaySales = 0, todayExp = 0, monthSales = 0, monthExp = 0;
    int todayTxns = 0;

    for (int i = 0; i < salesBox.length; i++) {
      final s = salesBox.getAt(i);
      if (s['date'].toString().substring(0, 10) == today) { todaySales += s['total']; todayTxns++; }
      if (s['date'].toString().substring(0, 7) == month) monthSales += s['total'];
    }
    for (int i = 0; i < expenseBox.length; i++) {
      final e = expenseBox.getAt(i);
      if (e['date'].toString().substring(0, 10) == today) todayExp += e['amount'];
      if (e['date'].toString().substring(0, 7) == month) monthExp += e['amount'];
    }

    final todayProfit = todaySales - todayExp;
    final monthProfit = monthSales - monthExp;

    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('📊 ${DateFormat('EEEE, dd MMM yyyy').format(DateTime.now())}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
      const SizedBox(height: 16),
      const Text('TODAY', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
      const SizedBox(height: 8),
      Row(children: [
        _card('Sales', 'UGX ${NumberFormat("#,###").format(todaySales)}', Colors.teal, Icons.trending_up),
        const SizedBox(width: 10),
        _card('Expenses', 'UGX ${NumberFormat("#,###").format(todayExp)}', Colors.red, Icons.trending_down),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        _card('Profit', 'UGX ${NumberFormat("#,###").format(todayProfit)}', todayProfit >= 0 ? Colors.green : Colors.red, Icons.account_balance_wallet),
        const SizedBox(width: 10),
        _card('Transactions', '$todayTxns', Colors.blue, Icons.receipt_long),
      ]),
      const SizedBox(height: 24),
      const Text('THIS MONTH', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
      const SizedBox(height: 8),
      Container(
        width: double.infinity, padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.teal.shade600, Colors.teal.shade400]), borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          const Text('MONTHLY REVENUE', style: TextStyle(fontSize: 14, color: Colors.white70)),
          const SizedBox(height: 8),
          Text('UGX ${NumberFormat("#,###").format(monthSales)}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _ms('Expenses', 'UGX ${NumberFormat("#,###").format(monthExp)}', Colors.red.shade200),
            _ms('Profit', 'UGX ${NumberFormat("#,###").format(monthProfit)}', Colors.green.shade200),
          ]),
        ]),
      ),
    ]);
  }

  Widget _card(String title, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color), const SizedBox(height: 8),
          Text(title, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        ]),
      ),
    );
  }

  Widget _ms(String label, String value, Color color) {
    return Column(children: [
      Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
      Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
    ]);
  }
}
class POSScreen extends StatefulWidget {
  const POSScreen({super.key});
  @override State<POSScreen> createState() => _POSScreenState();
}
class _POSScreenState extends State<POSScreen> {
  final pb = Hive.box('pb'), sb = Hive.box('sb'), custBox = Hive.box('db');
  final sc = TextEditingController(), qc = TextEditingController(text: '1');
  final custCtrl = TextEditingController();
  List<Map<String, dynamic>> cart = [];
  List<Map> searchResults = [];
  String? selectedCustName;
  bool showResults = false;

  void search(String q) {
    if (q.isEmpty) { setState(() { searchResults = []; showResults = false; }); return; }
    final r = pb.values.where((p) {
      final n = (p['productName'] ?? p['name'] ?? '').toString().toLowerCase();
      final b = (p['brandName'] ?? '').toString().toLowerCase();
      final id = (p['productId'] ?? '').toString().toLowerCase();
      final bc = (p['barcode'] ?? '').toString().toLowerCase();
      final ql = q.toLowerCase();
      return n.contains(ql) || b.contains(ql) || id.contains(ql) || bc.contains(ql);
    }).map((p) => Map<String, dynamic>.from(p)).take(20).toList();
    setState(() { searchResults = r.cast<Map>(); showResults = true; });
  }

  void addToCart(Map p) {
    int q = int.tryParse(qc.text) ?? 1;
    if (q <= 0 || q > (p['quantity'] ?? 0)) return;
    final name = p['productName'] ?? p['name'] ?? '';
    int ei = cart.indexWhere((x) => x['nm'] == name);
    setState(() {
      if (ei >= 0) { cart[ei]['cq'] += q; cart[ei]['tot'] = cart[ei]['cq'] * (p['sellingPrice'] ?? 0); }
      else { cart.add({'nm': name, 'pr': p['sellingPrice'] ?? 0, 'cq': q, 'tot': q * (p['sellingPrice'] ?? 0)}); }
      showResults = false; sc.clear(); searchResults = [];
    });
    qc.text = '1';
  }

  void rem(int i) => setState(() => cart.removeAt(i));
  double get tot { double t = 0; for (var x in cart) t += x['tot'] ?? 0; return t; }

  void checkout() {
    if (cart.isEmpty) return;
    final sale = {
      'items': List.from(cart),
      'total': tot,
      'customer': selectedCustName,
      'date': DateTime.now().toIso8601String(),
    };
    sb.add(sale);
    try { FirebaseFirestore.instance.collection('sales').add(sale); } catch (_) {}
    for (var c in cart) {
      for (int i = 0; i < pb.length; i++) {
        var p = pb.getAt(i);
        if ((p['productName'] ?? p['name']) == c['nm']) {
          p['quantity'] = (p['quantity'] ?? 0) - c['cq'];
          pb.putAt(i, p); break;
        }
      }
    }
    setState(() { cart.clear(); selectedCustName = null; custCtrl.clear(); });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Sale completed!'), backgroundColor: Colors.green));
  }

  @override
  Widget build(BuildContext c) {
    return Column(children: [
      // Search bar
      Padding(padding: const EdgeInsets.all(8), child: TextField(
        controller: sc,
        decoration: InputDecoration(hintText: '🔍 Tap to search product...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.search), suffixText: showResults ? '${searchResults.length} results' : ''),
        onChanged: search,
        onTap: () { if (sc.text.isNotEmpty) setState(() => showResults = true); },
      )),

      // Customer selector
      Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(children: [
        const Icon(Icons.person, size: 18, color: Colors.teal),
        const SizedBox(width: 4),
        Expanded(child: TextField(controller: custCtrl, decoration: InputDecoration(
          hintText: 'Customer (optional)',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          suffixIcon: custCtrl.text.isNotEmpty ? IconButton(icon: const Icon(Icons.clear, size: 16), onPressed: () { custCtrl.clear(); setState(() => selectedCustName = null); }) : null,
        ), onChanged: (v) => setState(() => selectedCustName = v.isEmpty ? null : v))),
      ])),

      const SizedBox(height: 4),

      // Qty selector
      Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(children: [
        const Text('Qty:', style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(width: 60, child: TextField(controller: qc, keyboardType: TextInputType.number, textAlign: TextAlign.center, decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 6)))),
        IconButton(icon: const Icon(Icons.add_circle, color: Colors.teal, size: 24), onPressed: () { int x = int.tryParse(qc.text) ?? 1; qc.text = (x + 1).toString(); }),
        IconButton(icon: const Icon(Icons.remove_circle, color: Colors.red, size: 24), onPressed: () { int x = int.tryParse(qc.text) ?? 1; if (x > 1) qc.text = (x - 1).toString(); }),
      ])),

      // Search results or empty state
      if (showResults && searchResults.isNotEmpty)
        Expanded(child: GridView.builder(padding: const EdgeInsets.all(8), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.85, crossAxisSpacing: 6, mainAxisSpacing: 6), itemCount: searchResults.length, itemBuilder: (_, i) {
          var p = searchResults[i];
          return GestureDetector(onTap: () => addToCart(p), child: Card(elevation: 2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), child: Padding(padding: const EdgeInsets.all(6), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(p['productName'] ?? p['name'] ?? '', textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text('UGX ${NumberFormat("#,###").format(p["sellingPrice"] ?? 0)}', style: TextStyle(fontSize: 11, color: Colors.teal.shade700, fontWeight: FontWeight.bold)),
            Text('Stock: ${p['quantity'] ?? 0}', style: const TextStyle(fontSize: 9, color: Colors.grey)),
          ]))));
        }))
      else if (!showResults)
        Expanded(child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.touch_app, size: 48, color: Colors.grey.shade300), const SizedBox(height: 8), Text('Tap the search bar above\nto find products', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade400))]))),

      // Cart
      Container(color: Colors.grey.shade100, child: Column(children: [
        if (cart.isNotEmpty) ...[
          Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), color: Colors.teal.shade700, child: Row(children: [const Icon(Icons.shopping_cart, color: Colors.white, size: 16), const SizedBox(width: 6), Text('${cart.length} items', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))])),
          SizedBox(height: cart.length > 3 ? 120 : cart.length * 40.0, child: ListView.builder(itemCount: cart.length, itemBuilder: (_, i) {
            var x = cart[i];
            return ListTile(dense: true, visualDensity: VisualDensity.compact, title: Text(x['nm'] ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)), subtitle: Text('${x['cq']} x UGX ${NumberFormat("#,###").format(x["pr"] ?? 0)}', style: const TextStyle(fontSize: 11)), trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text('UGX ${NumberFormat("#,###").format(x["tot"] ?? 0)}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.teal.shade700)), IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 18), onPressed: () => rem(i))]));
          })),
        ],
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.grey.shade300, blurRadius: 4)]), child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('TOTAL:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), Text('UGX ${NumberFormat("#,###").format(tot)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal))]),
          if (selectedCustName != null) Text('Customer: $selectedCustName', style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 6),
          SizedBox(width: double.infinity, height: 40, child: ElevatedButton.icon(onPressed: cart.isEmpty ? null : checkout, icon: const Icon(Icons.payment, size: 18), label: const Text('CHECKOUT'), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white))),
        ])),
      ])),
    ]);
  }
}

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final prodBox = Hive.box('pb');
  final counterBox = Hive.box('cb');
  final nameCtrl = TextEditingController();
  final brandCtrl = TextEditingController();
  final sellingPriceCtrl = TextEditingController();
  final wholesalePriceCtrl = TextEditingController();
  final unitCtrl = TextEditingController(text: 'pcs');
  final formCtrl = TextEditingController(text: 'Piece');
  final categoryCtrl = TextEditingController(text: 'General');
  final barcodeCtrl = TextEditingController();
  final reorderCtrl = TextEditingController(text: '5');
  bool showAdvanced = false;
  final genericCtrl = TextEditingController();
  final compCtrl = TextEditingController();
  final manufacturerCtrl = TextEditingController();
  final countryCtrl = TextEditingController(text: 'Uganda');
  final notesCtrl = TextEditingController();

  final List<String> units = ['pcs', 'kg', 'g', 'mg', 'L', 'ml', 'tablet', 'capsule', 'bottle', 'sachet', 'pack', 'carton', 'box', 'dozen', 'pair', 'roll', 'tube', 'vial', 'strip'];
  final List<String> forms = ['Piece', 'Tablet', 'Capsule', 'Bottle', 'Can', 'Sachet', 'Pack', 'Box', 'Carton', 'Bag', 'Tube', 'Jar', 'Roll', 'Bundle', 'Syrup', 'Cream', 'Ointment', 'Spray', 'Vial', 'Strip'];
  final List<String> categories = ['General', 'Food', 'Beverages', 'Medicine', 'Supplements', 'Dairy', 'Bakery', 'Cleaning', 'Personal Care', 'Electronics', 'Hardware', 'Clothing', 'Other'];


  void addProduct() {
    if (nameCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name required'), backgroundColor: Colors.red));
      return;
    }
    if (sellingPriceCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Price required'), backgroundColor: Colors.red));
      return;
    }
    int cnt = counterBox.get('productCount', defaultValue: 0) + 1;
    counterBox.put('productCount', cnt);
    String id = 'PROD-${cnt.toString().padLeft(3, '0')}';

    final data = {
      'productId': id,
      'productName': nameCtrl.text.trim(),
      'brandName': brandCtrl.text.trim().isEmpty ? null : brandCtrl.text.trim(),
      'sellingPrice': double.parse(sellingPriceCtrl.text),
      'wholesalePrice': wholesalePriceCtrl.text.isEmpty ? null : double.parse(wholesalePriceCtrl.text),
      'defaultUnit': unitCtrl.text,
      'form': formCtrl.text,
      'category': categoryCtrl.text,
      'barcode': barcodeCtrl.text.trim().isEmpty ? null : barcodeCtrl.text.trim(),
      'reorderLevel': int.tryParse(reorderCtrl.text) ?? 5,
      'genericName': genericCtrl.text.trim().isEmpty ? null : genericCtrl.text.trim(),
      'composition': compCtrl.text.trim().isEmpty ? null : compCtrl.text.trim(),
      'manufacturer': manufacturerCtrl.text.trim().isEmpty ? null : manufacturerCtrl.text.trim(),
      'countryOfOrigin': countryCtrl.text,
      'notes': notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
      'quantity': 0,
      'createdAt': DateTime.now().toIso8601String(),
    };

           prodBox.add(data);
           print('SAVED: ${prodBox.length} products in box');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ $id saved!'), backgroundColor: Colors.green, duration: const Duration(seconds: 1)));
       try { FirebaseFirestore.instance.collection('products').doc(id).set(data); } catch (_) {}
    nameCtrl.clear(); brandCtrl.clear(); sellingPriceCtrl.clear();
    wholesalePriceCtrl.clear(); barcodeCtrl.clear();
    genericCtrl.clear(); compCtrl.clear(); manufacturerCtrl.clear(); notesCtrl.clear();
    setState(() {});
  }

  void deleteProduct(int index) {
    prodBox.deleteAt(index);
    setState(() {});
  }

  @override
  Widget build(BuildContext c) {
    return Column(children: [
      Container(width: double.infinity, margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.teal.shade50, borderRadius: BorderRadius.circular(16)),
        child: Text('Products: ${prodBox.length}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
      Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        // REQUIRED FIELDS
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Product Name *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.shopping_bag))), const SizedBox(height: 8),
        TextField(controller: brandCtrl, decoration: const InputDecoration(labelText: 'Brand', border: OutlineInputBorder(), prefixIcon: Icon(Icons.branding_watermark))), const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(controller: sellingPriceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Retail Price *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.price_change)))),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: wholesalePriceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Wholesale Price', border: OutlineInputBorder(), prefixIcon: Icon(Icons.sell)))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(value: unitCtrl.text, decoration: const InputDecoration(labelText: 'Unit', border: OutlineInputBorder()), items: units.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => unitCtrl.text = v!)),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: TextEditingController(text: '1'), keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Units/Pack', border: OutlineInputBorder(), prefixIcon: Icon(Icons.inventory_2)))),
        ]),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(value: formCtrl.text, decoration: const InputDecoration(labelText: 'Form', border: OutlineInputBorder()), items: forms.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => formCtrl.text = v!),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(value: categoryCtrl.text, decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()), items: categories.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => categoryCtrl.text = v!),
        const SizedBox(height: 8),
        TextField(controller: barcodeCtrl, decoration: const InputDecoration(labelText: 'Barcode (optional)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.barcode_reader))),
        const SizedBox(height: 8),
        TextField(controller: reorderCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Reorder Level', border: OutlineInputBorder(), prefixIcon: Icon(Icons.warning_amber))),

        // ADVANCED TOGGLE
        const SizedBox(height: 16),
        InkWell(
          onTap: () => setState(() => showAdvanced = !showAdvanced),
          child: Row(children: [
            Icon(showAdvanced ? Icons.expand_less : Icons.expand_more, color: Colors.teal),
            const Text('Advanced Details', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
          ]),
        ),

        // ADVANCED FIELDS
        if (showAdvanced) ...[
          const SizedBox(height: 8),
          TextField(controller: genericCtrl, decoration: const InputDecoration(labelText: 'Generic Name', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(controller: compCtrl, decoration: const InputDecoration(labelText: 'Composition', border: OutlineInputBorder()), maxLines: 2),
          const SizedBox(height: 8),
          TextField(controller: manufacturerCtrl, decoration: const InputDecoration(labelText: 'Manufacturer', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(controller: countryCtrl, decoration: const InputDecoration(labelText: 'Country', border: OutlineInputBorder(), prefixIcon: Icon(Icons.public))),
          const SizedBox(height: 8),
          TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder()), maxLines: 2),
        ],

        const SizedBox(height: 16),
        SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(onPressed: addProduct, icon: const Icon(Icons.add), label: const Text('Add Product'), style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white))),
        const SizedBox(height: 16),

        // PRODUCT LIST
        if (prodBox.isNotEmpty) const Text('PRODUCT LIST', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...List.generate(prodBox.length, (i) {
          final p = prodBox.getAt(i);
          return Card(margin: const EdgeInsets.only(bottom: 6), child: ExpansionTile(
            leading: CircleAvatar(backgroundColor: Colors.teal.shade100, child: Text('${p['productId'] ?? '?'}'.replaceAll('PROD-', ''), style: const TextStyle(fontSize: 10, color: Colors.teal, fontWeight: FontWeight.bold))),
            title: Text('${p['brandName'] != null ? '${p['brandName']} - ' : ''}${p['productName']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: Text('UGX ${p['sellingPrice']} | ${p['form']} | Stock: ${p['quantity'] ?? 0}'),
            trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => deleteProduct(i)),
            children: [
              Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (p['genericName'] != null) Text('📝 ${p['genericName']}'),
                if (p['composition'] != null) Text('🧪 ${p['composition']}'),
                if (p['wholesalePrice'] != null) Text('💰 Wholesale: UGX ${p['wholesalePrice']}'),
                if (p['manufacturer'] != null) Text('🏭 ${p['manufacturer']}'),
                if (p['countryOfOrigin'] != null) Text('🌍 ${p['countryOfOrigin']}'),
                if (p['barcode'] != null) Text('🔍 ${p['barcode']}'),
                Text('📦 ${p['defaultUnit']} | Reorder: ${p['reorderLevel'] ?? 5}'),
              ])),
            ],
          ));
        }),
      ])),
    ]);
  }
}


class CustomersScreen extends StatefulWidget {
CustomersScreen({super.key});
  @override State<CustomersScreen> createState() => _CustomersScreenState();
}
class _CustomersScreenState extends State<CustomersScreen> {
  final box = Hive.box('db');
  final nm = TextEditingController(), ph = TextEditingController(), lo = TextEditingController();
  final am = TextEditingController(), rs = TextEditingController(), py = TextEditingController();
  bool showDebtForm = false;

  void addCustomer() {
    if (nm.text.isEmpty) return;
    final c = {
      'name': nm.text.trim(),
      'phone': ph.text.trim().isEmpty ? null : ph.text.trim(),
      'location': lo.text.trim().isEmpty ? null : lo.text.trim(),
      'totalDebt': 0.0, 'paid': 0.0, 'balance': 0.0,
      'status': 'active', 'payments': [],
      'createdAt': DateTime.now().toIso8601String(),
    };
    box.add(c); nm.clear(); ph.clear(); lo.clear();
    setState(() {});
  }

  void addDebt(int i) {
    if (am.text.isEmpty) return;
    double debt = double.parse(am.text);
    var c = box.getAt(i);
    c['totalDebt'] = (c['totalDebt'] ?? 0.0) + debt;
    c['balance'] = (c['balance'] ?? 0.0) + debt;
    c['status'] = 'active';
    if (rs.text.trim().isNotEmpty) c['reason'] = rs.text.trim();
    box.putAt(i, c); am.clear(); rs.clear();
    setState(() {});
  }

  void addPayment(int i) {
    if (py.text.isEmpty) return;
    double p = double.parse(py.text);
    var c = box.getAt(i);
    c['paid'] = (c['paid'] ?? 0.0) + p;
    c['balance'] = (c['totalDebt'] ?? 0.0) - c['paid'];
    if (c['balance'] <= 0) { c['status'] = 'cleared'; c['balance'] = 0.0; }
    List pl = List.from(c['payments'] ?? []);
    pl.add({'amount': p, 'date': DateTime.now().toIso8601String()});
    c['payments'] = pl;
    box.putAt(i, c); py.clear();
    setState(() {});
  }

  void del(int i) { box.deleteAt(i); setState(() {}); }

  double get totalOwed {
    double t = 0;
    for (int i = 0; i < box.length; i++) { var c = box.getAt(i); if (c['status'] == 'active') t += c['balance'] ?? 0; }
    return t;
  }

  @override
  Widget build(BuildContext c) => Column(children: [
    Padding(padding: const EdgeInsets.all(12), child: Row(children: [
      Expanded(child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10)), child: Column(children: [const Text('CUSTOMERS', style: TextStyle(fontSize: 11, color: Colors.grey)), Text('${box.length}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))]))),
      const SizedBox(width: 8),
      Expanded(child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(10)), child: Column(children: [const Text('OWED', style: TextStyle(fontSize: 11, color: Colors.grey)), Text('UGX ${NumberFormat("#,###").format(totalOwed)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red))]))),
    ])),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Column(children: [
      TextField(controller: nm, decoration: const InputDecoration(labelText: 'Customer Name', border: OutlineInputBorder(), isDense: true, prefixIcon: Icon(Icons.person, size: 20))), const SizedBox(height: 6),
      Row(children: [
        Expanded(child: TextField(controller: ph, decoration: const InputDecoration(labelText: 'Phone', border: OutlineInputBorder(), isDense: true))),
        const SizedBox(width: 6),
        Expanded(child: TextField(controller: lo, decoration: const InputDecoration(labelText: 'Location', border: OutlineInputBorder(), isDense: true))),
      ]), const SizedBox(height: 8),
      SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: addCustomer, icon: const Icon(Icons.person_add, size: 18), label: const Text('Add Customer'), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white))),
    ])),
    const SizedBox(height: 8),
    Expanded(child: box.isEmpty ? const Center(child: Text('No customers')) : ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 12), itemCount: box.length, itemBuilder: (_, i) {
      var c = box.getAt(i);
      return Card(margin: const EdgeInsets.only(bottom: 6), child: ExpansionTile(
        leading: CircleAvatar(backgroundColor: (c['balance'] ?? 0) > 0 ? Colors.red.shade100 : Colors.green.shade100, child: Icon((c['balance'] ?? 0) > 0 ? Icons.money_off : Icons.check, color: (c['balance'] ?? 0) > 0 ? Colors.red : Colors.green, size: 20)),
        title: Text(c['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text('📞 ${c['phone'] ?? 'N/A'} | 📍 ${c['location'] ?? 'N/A'}'),
        trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => del(i)),
        children: [
          Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if ((c['balance'] ?? 0) > 0) ...[
              Row(children: [Text('Debt: UGX ${NumberFormat("#,###").format(c["totalDebt"] ?? 0)}', style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(width: 16), Text('Paid: UGX ${NumberFormat("#,###").format(c["paid"] ?? 0)}', style: const TextStyle(color: Colors.green)), const SizedBox(width: 16), Text('Balance: UGX ${NumberFormat("#,###").format(c["balance"] ?? 0)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))]),
              const SizedBox(height: 8),
              Row(children: [Expanded(child: TextField(controller: am, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Add debt', border: OutlineInputBorder(), isDense: true))), const SizedBox(width: 6), TextField(controller: rs, decoration: const InputDecoration(labelText: 'Reason', border: OutlineInputBorder(), isDense: true), style: const TextStyle(fontSize: 11)), const SizedBox(width: 6), ElevatedButton(onPressed: () => addDebt(i), style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white), child: const Text('Add', style: TextStyle(fontSize: 11)))],),
              const SizedBox(height: 8),
            ],
            Row(children: [Expanded(child: TextField(controller: py, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Payment', border: OutlineInputBorder(), isDense: true))), const SizedBox(width: 6), ElevatedButton(onPressed: () => addPayment(i), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white), child: const Text('Record Payment', style: TextStyle(fontSize: 11)))]),
            if ((c['payments'] ?? []).length > 0) ...[const SizedBox(height: 6), const Text('History:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)), ...List.generate((c['payments'] as List).length, (j) { var p = (c['payments'] as List)[j]; return Text('  💰 UGX ${NumberFormat("#,###").format(p["amount"])} on ${(p["date"] as String).substring(0, 10)}', style: const TextStyle(fontSize: 10, color: Colors.grey)); })],
          ])),
        ],
      ));
    })),
  ]);
}

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});
  @override State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final box = Hive.box('suppliers');
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final locationCtrl = TextEditingController();
  final tinCtrl = TextEditingController();

  void addSupplier() {
    if (nameCtrl.text.isEmpty) return;
    final s = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'name': nameCtrl.text.trim(),
      'phone': phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
      'location': locationCtrl.text.trim().isEmpty ? null : locationCtrl.text.trim(),
      'tin': tinCtrl.text.trim().isEmpty ? null : tinCtrl.text.trim(),
      'balanceOwed': 0.0,
      'createdAt': DateTime.now().toIso8601String(),
    };
    box.add(s);
    nameCtrl.clear(); phoneCtrl.clear(); locationCtrl.clear(); tinCtrl.clear();
    setState(() {});
  }

  void deleteSupplier(int index) {
    box.deleteAt(index);
    setState(() {});
  }

  @override
  Widget build(BuildContext c) {
    return Column(children: [
      Container(width: double.infinity, margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(16)),
        child: Text('Suppliers: ${box.length}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(children: [
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Supplier Name *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.business))), const SizedBox(height: 10),
        TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone', border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone))), const SizedBox(height: 10),
        TextField(controller: locationCtrl, decoration: const InputDecoration(labelText: 'Location', border: OutlineInputBorder(), prefixIcon: Icon(Icons.location_on))), const SizedBox(height: 10),
        TextField(controller: tinCtrl, decoration: const InputDecoration(labelText: 'TIN (optional)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.badge))), const SizedBox(height: 15),
        SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(onPressed: addSupplier, icon: const Icon(Icons.add), label: const Text('Add Supplier'), style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white))),
      ])),
      const SizedBox(height: 16),
      Expanded(child: box.isEmpty
        ? const Center(child: Text('No suppliers'))
        : ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: box.length, itemBuilder: (_, i) {
            final s = box.getAt(i);
            return Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
              leading: CircleAvatar(backgroundColor: Colors.blue.shade100, child: const Icon(Icons.business, color: Colors.blue)),
              title: Text(s['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('📞 ${s['phone'] ?? 'N/A'} | 📍 ${s['location'] ?? 'N/A'}'),
              trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteSupplier(i)),
            ));
          }),
      ),
    ]);
  }
}

class AddStockScreen extends StatefulWidget {
  const AddStockScreen({super.key});
  @override State<AddStockScreen> createState() => _AddStockScreenState();
}

class _AddStockScreenState extends State<AddStockScreen> {
  final supplierBox = Hive.box('suppliers');
  final productBox = Hive.box('pb');
  final invoiceBox = Hive.box('invoices');
  final counterBox = Hive.box('cb');

  String? selectedSupplierId;
  String? selectedSupplierName;
  final invoiceNumberCtrl = TextEditingController();
  final receiptNumberCtrl = TextEditingController();
  String paymentMethod = 'Cash';
  String paymentStatus = 'Paid';
  DateTime purchaseDate = DateTime.now();

  List<Map<String, dynamic>> lines = [];

  final searchCtrl = TextEditingController();
  List<Map> searchResults = [];

  String? selectedProductId;
  String? selectedProductName;
  double selectedSellingPrice = 0;
  int unitsPerPack = 1;
  final packsCtrl = TextEditingController(text: '0');
  final unitsCtrl = TextEditingController(text: '0');
  final packCostCtrl = TextEditingController();
  final batchCtrl = TextEditingController();
  DateTime? expiryDate;

  final paymentMethods = ['Cash', 'Mobile Money', 'Bank', 'Credit'];
  final paymentStatuses = ['Paid', 'Partial', 'Pending'];

  void searchProducts(String query) {
    if (query.isEmpty) { setState(() => searchResults = []); return; }
    final results = productBox.values.where((p) {
      return p['productName'].toString().toLowerCase().contains(query.toLowerCase()) ||
             p['productId'].toString().toLowerCase().contains(query.toLowerCase()) ||
             (p['brandName']?.toString().toLowerCase().contains(query.toLowerCase()) ?? false);
    }).toList();
    setState(() => searchResults = results.cast<Map>().take(8).toList());
  }

  void selectProduct(Map product) {
    setState(() {
      selectedProductId = product['productId'];
      selectedProductName = product['productName'];
      selectedSellingPrice = (product['sellingPrice'] ?? 0).toDouble();
      unitsPerPack = 1;
      searchCtrl.text = product['productName'];
      searchResults = [];
    });
  }

  void addLineToInvoice() {
    int packs = int.tryParse(packsCtrl.text) ?? 0;
    int units = int.tryParse(unitsCtrl.text) ?? 0;
    if (selectedProductId == null || (packs == 0 && units == 0)) return;
    double packCost = double.tryParse(packCostCtrl.text) ?? 0;
    double unitCost = unitsPerPack > 0 ? packCost / unitsPerPack : 0;
    int totalUnits = (packs * unitsPerPack) + units;
    double lineTotal = (packs * packCost) + (units * unitCost);

    setState(() {
      lines.add({
        'productId': selectedProductId!,
        'productName': selectedProductName!,
        'packs': packs,
        'units': units,
        'totalUnits': totalUnits,
        'packCost': packCost,
        'unitCost': unitCost,
        'lineTotal': lineTotal,
        'batchNumber': batchCtrl.text.trim().isEmpty ? null : batchCtrl.text.trim(),
        'expiryDate': expiryDate?.toIso8601String(),
        'currentSellingPrice': selectedSellingPrice,
      });
      selectedProductId = null; selectedProductName = null;
      searchCtrl.clear(); packsCtrl.text = '0'; unitsCtrl.text = '0';
      packCostCtrl.clear(); batchCtrl.clear(); expiryDate = null;
    });
  }

  void removeLine(int index) => setState(() => lines.removeAt(index));

  Future<void> pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2035));
    if (picked != null) setState(() => purchaseDate = picked);
  }

  Future<void> pickExpiry() async {
    final picked = await showDatePicker(context: context, initialDate: DateTime.now().add(const Duration(days: 365)), firstDate: DateTime.now(), lastDate: DateTime(2035));
    if (picked != null) setState(() => expiryDate = picked);
  }

  void saveInvoice() {
    if (selectedSupplierId == null || lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select supplier and add at least one product'), backgroundColor: Colors.red));
      return;
    }
    int cnt = counterBox.get('invoiceCount', defaultValue: 0) + 1;
    counterBox.put('invoiceCount', cnt);
    String id = 'INV-${cnt.toString().padLeft(3, '0')}';

    double total = lines.fold(0.0, (sum, line) => sum + (line['lineTotal'] ?? 0));

    final invoice = {
      'id': id,
      'supplierId': selectedSupplierId,
      'supplierName': selectedSupplierName,
      'invoiceNumber': invoiceNumberCtrl.text.isEmpty ? id : invoiceNumberCtrl.text,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'purchaseDate': purchaseDate.toIso8601String(),
      'totalAmount': total,
      'lines': lines,
      'createdAt': DateTime.now().toIso8601String(),
    };

    invoiceBox.add(invoice);

    for (var line in lines) {
      for (int i = 0; i < productBox.length; i++) {
        var p = productBox.getAt(i);
        if (p['productId'] == line['productId']) {
          p['quantity'] = (p['quantity'] ?? 0) + (line['totalUnits'] ?? 0);
          productBox.putAt(i, p);
          break;
        }
      }
    }

    setState(() {
      selectedSupplierId = null; selectedSupplierName = null;
      invoiceNumberCtrl.clear(); receiptNumberCtrl.clear();
      lines.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ Invoice $id saved!'), backgroundColor: Colors.green));
  }

  @override
  Widget build(BuildContext c) {
    return Column(children: [
      Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('SUPPLIER', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: selectedSupplierId,
          decoration: const InputDecoration(labelText: 'Select Supplier *', border: OutlineInputBorder()),
          items: supplierBox.values.map((s) {
            return DropdownMenuItem(value: s['id'] as String, child: Text(s['name'] ?? ''));
          }).toList(),
          onChanged: (v) {
            final supplier = supplierBox.values.firstWhere((s) => s['id'] == v);
            setState(() { selectedSupplierId = v; selectedSupplierName = supplier['name']; });
          },
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: TextField(controller: invoiceNumberCtrl, decoration: const InputDecoration(labelText: 'Invoice #', border: OutlineInputBorder()))),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(value: paymentMethod, decoration: const InputDecoration(labelText: 'Payment', border: OutlineInputBorder()), items: paymentMethods.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => setState(() => paymentMethod = v!))),
        ]),
        const SizedBox(height: 24),
        const Text('ADD PRODUCTS', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 8),
        TextField(
          controller: searchCtrl,
          decoration: InputDecoration(hintText: '🔍 Search product...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.search)),
          onChanged: searchProducts,
        ),
        if (searchResults.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...searchResults.map((p) => ListTile(
            leading: CircleAvatar(backgroundColor: Colors.teal.shade100, child: const Icon(Icons.inventory, color: Colors.teal, size: 20)),
            title: Text('${p['brandName'] ?? ''} ${p['productName']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            subtitle: Text('ID: ${p['productId']} | UGX ${p['sellingPrice']}'),
            trailing: ElevatedButton(onPressed: () => selectProduct(p), child: const Text('Select')),
          )),
          const Divider(),
        ],
        if (selectedProductId != null) ...[
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.teal.shade50, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('SELECTED: $selectedProductName', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
            Text('Selling Price: UGX ${NumberFormat("#,###").format(selectedSellingPrice)}'),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TextField(controller: packsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Packs', border: OutlineInputBorder()))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: unitsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Loose Units', border: OutlineInputBorder()))),
            ]),
            const SizedBox(height: 10),
            TextField(controller: packCostCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cost per Pack (UGX)', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: batchCtrl, decoration: const InputDecoration(labelText: 'Batch #', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            InkWell(onTap: pickExpiry, child: InputDecorator(decoration: const InputDecoration(labelText: 'Expiry', border: OutlineInputBorder()), child: Text(expiryDate != null ? '${expiryDate!.day}/${expiryDate!.month}/${expiryDate!.year}' : 'Optional'))),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: addLineToInvoice, icon: const Icon(Icons.add_circle), label: const Text('ADD TO INVOICE'), style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white))),
          ])),
        ],
        if (lines.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text('INVOICE LINES', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
          ...lines.asMap().entries.map((entry) {
            final i = entry.key; final line = entry.value;
            return Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
              leading: CircleAvatar(backgroundColor: Colors.teal.shade100, child: Text('${i + 1}', style: const TextStyle(color: Colors.teal))),
              title: Text(line['productName'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              subtitle: Text('${line['packs']} packs + ${line['units']} units = ${line['totalUnits']} | UGX ${NumberFormat("#,###").format(line['lineTotal'] ?? 0)}'),
              trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => removeLine(i)),
            ));
          }),
          const SizedBox(height: 10),
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('TOTAL:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text('UGX ${NumberFormat("#,###").format(lines.fold(0.0, (sum, l) => sum + (l['lineTotal'] ?? 0)))}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green)),
          ])),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(onPressed: saveInvoice, icon: const Icon(Icons.save), label: const Text('SAVE INVOICE'), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white))),
        ],
      ])),
    ]);
  }
}

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});
  @override State<ExpensesScreen> createState() => _ExpensesScreenState();
}
class _ExpensesScreenState extends State<ExpensesScreen> {
  final eb = Hive.box('eb');
  final tc = TextEditingController(), ac = TextEditingController();
  String ct = 'Rent';
  final cats = ['Rent','Supplies','Transport','Salary','Utilities','Airtime','Internet','Fuel','Maintenance','Packaging','Tax','Other'];

  void add() {
    if (tc.text.isEmpty || ac.text.isEmpty) return;
    eb.add({'title': tc.text.trim(), 'amount': double.parse(ac.text), 'category': ct, 'date': DateTime.now().toIso8601String()});
    try { FirebaseFirestore.instance.collection('expenses').add({'title': tc.text.trim(), 'amount': double.parse(ac.text), 'category': ct, 'date': DateTime.now().toIso8601String()}); } catch (_) {}
    tc.clear(); ac.clear(); setState(() {});
  }

  void del(int i) { eb.deleteAt(i); setState(() {}); }

  double get tot { double t = 0; for (int i = 0; i < eb.length; i++) t += eb.getAt(i)['amount']; return t; }

  @override
  Widget build(BuildContext c) => Column(children: [
    Container(width: double.infinity, margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16)), child: Column(children: [const Text('TOTAL EXPENSES', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)), const SizedBox(height: 8), Text('UGX ${NumberFormat("#,###").format(tot)}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.red))])),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(children: [
      TextField(controller: tc, decoration: const InputDecoration(labelText: 'Expense Name', border: OutlineInputBorder(), prefixIcon: Icon(Icons.description))), const SizedBox(height: 10),
      TextField(controller: ac, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (UGX)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.money))), const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: ct, decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()), items: cats.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => setState(() => ct = v!)), const SizedBox(height: 15),
      SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(onPressed: add, icon: const Icon(Icons.add), label: const Text('Add Expense'), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white))),
    ])),
    Expanded(child: eb.isEmpty ? const Center(child: Text('No expenses')) : ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: eb.length, itemBuilder: (_, i) { var e = eb.getAt(i); return Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(leading: CircleAvatar(backgroundColor: Colors.red.shade100, child: const Icon(Icons.money_off, color: Colors.red)), title: Text(e['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('${e['category']} - ${e['date'].toString().substring(0, 10)}'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text('UGX ${NumberFormat("#,###").format(e["amount"])}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)), IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => del(i))]))); })),
  ]);
}

// ======================================================================
// ORDERS SCREEN
// ======================================================================
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override State<OrdersScreen> createState() => _OrdersScreenState();
}
class _OrdersScreenState extends State<OrdersScreen> {
  final obox = Hive.box('orders'), custBox = Hive.box('db'), pb = Hive.box('pb');
  final ctrl = TextEditingController(), phoneCtrl = TextEditingController(), locCtrl = TextEditingController();
  final itemCtrl = TextEditingController(), priceCtrl = TextEditingController();
  final packsCtrl = TextEditingController(text: '0'), unitsCtrl = TextEditingController(text: '0');
  final partialAmtCtrl = TextEditingController(), partialMethodCtrl = TextEditingController(text: 'Cash');
  final deliveryFeeCtrl = TextEditingController(), riderCtrl = TextEditingController(), riderPhoneCtrl = TextEditingController(), notesCtrl = TextEditingController();
  String status = 'Pending', payStatus = 'Unpaid', orderType = 'Delivery';
    List<Map<String, dynamic>> items = [];
  List<Map> searchResults = [];
  bool showSearch = false;
  List custResults = [];
  bool showCust = false;

  void addItem() {
    if (itemCtrl.text.isEmpty || priceCtrl.text.isEmpty) return;
        int packs = int.tryParse(packsCtrl.text) ?? 0;
    int units = int.tryParse(unitsCtrl.text) ?? 0;
    int q = packs + units;
    if (q <= 0) q = 1;
    setState(() {
      items.add({'name': itemCtrl.text.trim(), 'price': double.parse(priceCtrl.text), 'qty': q, 'total': q * double.parse(priceCtrl.text)});
      itemCtrl.clear(); priceCtrl.clear(); packsCtrl.text = '0'; unitsCtrl.text = '0';
    });
  }

  void remItem(int i) => setState(() => items.removeAt(i));

  double get tot => items.fold(0.0, (s, i) => s + (i['total'] ?? 0)) + (double.tryParse(deliveryFeeCtrl.text) ?? 0);

  void save() {
    if (ctrl.text.isEmpty || items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Customer name and at least one item required'), backgroundColor: Colors.red));
      return;
    }
    int cnt = Hive.box('cb').get('orderCount', defaultValue: 0) + 1;
    Hive.box('cb').put('orderCount', cnt);
    String id = 'ORD-${cnt.toString().padLeft(3, '0')}';

    final order = {
      'id': id,
      'customer': ctrl.text.trim(),
      'phone': phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
      'location': locCtrl.text.trim().isEmpty ? null : locCtrl.text.trim(),
      'type': orderType,
      'status': status,
      'paymentStatus': payStatus,
      'items': List.from(items),
      'deliveryFee': double.tryParse(deliveryFeeCtrl.text) ?? 0,
      'rider': riderCtrl.text.trim().isEmpty ? null : riderCtrl.text.trim(),
      'riderPhone': riderPhoneCtrl.text.trim().isEmpty ? null : riderPhoneCtrl.text.trim(),
      'notes': notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
      'total': tot,
      'createdAt': DateTime.now().toIso8601String(),
    };

    obox.add(order);
    try { FirebaseFirestore.instance.collection('orders').add(order); } catch (_) {}
    ctrl.clear(); phoneCtrl.clear(); locCtrl.clear(); items.clear();
    deliveryFeeCtrl.clear(); riderCtrl.clear(); riderPhoneCtrl.clear(); notesCtrl.clear();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ $id saved!'), backgroundColor: Colors.green));
  }

  void updateStatus(int i, String s) {
    var o = obox.getAt(i);
    o['status'] = s;
    obox.putAt(i, o);
    setState(() {});
  }

  void updatePayStatus(int i, String s) {
    var o = obox.getAt(i);
    o['paymentStatus'] = s;
    obox.putAt(i, o);
    setState(() {});
  }

  Color statusColor(String s) {
    switch (s) {
      case 'Delivered': case 'Picked Up': return Colors.green;
      case 'Cancelled': return Colors.red;
      case 'Out for Delivery': return Colors.orange;
      case 'Preparing': return Colors.blue;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext c) => Column(children: [
    Container(width: double.infinity, margin: const EdgeInsets.all(12), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(12)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      _stat('Total', '${obox.length}', Colors.purple),
      _stat('Pending', '${obox.values.where((o) => o['status'] == 'Pending').length}', Colors.orange),
      _stat('Delivered', '${obox.values.where((o) => o['status'] == 'Delivered' || o['status'] == 'Picked Up').length}', Colors.green),
    ])),
    Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
      TextField(
        controller: ctrl,
        decoration: const InputDecoration(labelText: 'Customer Name * (tap for list)', border: OutlineInputBorder(), isDense: true, prefixIcon: Icon(Icons.person, size: 20)),
        onChanged: (v) {
          if (v.isEmpty) { setState(() { custResults = []; showCust = false; }); return; }
          final r = custBox.values.where((c) => (c['name'] ?? '').toString().toLowerCase().contains(v.toLowerCase()) || (c['phone'] ?? '').toString().contains(v)).take(8).toList();
          setState(() { custResults = r; showCust = r.isNotEmpty; });
        },
        onTap: () { setState(() { custResults = custBox.values.take(20).toList(); showCust = true; }); },
      ),
      if (showCust) ...custResults.map((c) => ListTile(
        dense: true,
        leading: const Icon(Icons.person, size: 18, color: Colors.teal),
        title: Text(c['name'] ?? '', style: const TextStyle(fontSize: 13)),
        subtitle: Text(c['phone'] ?? ''),
        onTap: () {
          ctrl.text = c['name'] ?? '';
          phoneCtrl.text = c['phone'] ?? '';
          locCtrl.text = c['location'] ?? '';
          setState(() { showCust = false; custResults = []; });
        },
      )),
      const SizedBox(height: 6),
      Row(children: [Expanded(child: TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone', border: OutlineInputBorder(), isDense: true))), const SizedBox(width: 6), Expanded(child: TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Location', border: OutlineInputBorder(), isDense: true)))]), const SizedBox(height: 6),
      DropdownButtonFormField<String>(value: orderType, decoration: const InputDecoration(labelText: 'Type', border: OutlineInputBorder(), isDense: true), items: ['Delivery', 'Pickup', 'Dine-in', 'Service'].map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => setState(() => orderType = v!)), const SizedBox(height: 10),

      // Add items - search from catalog
      const Text('ORDER ITEMS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey)), const SizedBox(height: 4),
      TextField(
        controller: itemCtrl,
        decoration: const InputDecoration(hintText: 'Search product (tap for list)', border: OutlineInputBorder(), isDense: true, prefixIcon: Icon(Icons.search, size: 20)),
        onChanged: (v) {
          if (v.isEmpty) { setState(() { searchResults = []; showSearch = false; }); return; }
          final r = pb.values.where((p) {
            final n = (p['productName'] ?? '').toString().toLowerCase();
            final b = (p['brandName'] ?? '').toString().toLowerCase();
            final id = (p['productId'] ?? '').toString().toLowerCase();
            return n.contains(v.toLowerCase()) || b.contains(v.toLowerCase()) || id.contains(v.toLowerCase());
          }).take(8).toList();
          setState(() { searchResults = r.cast<Map>(); showSearch = true; });
        },
        onTap: () { setState(() { searchResults = pb.values.take(20).map((e) => Map<String, dynamic>.from(e)).toList(); showSearch = true; }); },
      ),
      if (showSearch && searchResults.isNotEmpty) ...[
        const SizedBox(height: 4),
        ...searchResults.map((p) => ListTile(
          dense: true,
          leading: CircleAvatar(backgroundColor: Colors.teal.shade50, child: const Icon(Icons.inventory, color: Colors.teal, size: 18)),
          title: Text('${p['brandName'] != null ? '${p['brandName']} - ' : ''}${p['productName']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          subtitle: Text('UGX ${p['sellingPrice']}'),
          onTap: () {
            setState(() {
              items.add({'name': p['productName'], 'price': p['sellingPrice'] ?? 0, 'qty': 1, 'total': p['sellingPrice'] ?? 0});
              itemCtrl.clear(); showSearch = false; searchResults = [];
            });
          },
        )),
        const Divider(),
      ],
      Row(children: [
        Expanded(flex: 2, child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price', border: OutlineInputBorder(), isDense: true))),
        const SizedBox(width: 4),
        Expanded(child: TextField(controller: packsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Packs', border: OutlineInputBorder(), isDense: true))),
        const SizedBox(width: 4),
        Expanded(child: TextField(controller: unitsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Units', border: OutlineInputBorder(), isDense: true))),
        const SizedBox(width: 4),
        IconButton(icon: const Icon(Icons.add_circle, color: Colors.teal), onPressed: () {
          final name = itemCtrl.text.trim();
          if (name.isEmpty) return;
          int packs = int.tryParse(packsCtrl.text) ?? 0;
          int units = int.tryParse(unitsCtrl.text) ?? 0;
          int q = packs + units;
          if (q <= 0) q = 1;
          double pr = double.tryParse(priceCtrl.text) ?? 0;
          setState(() {
            items.add({'name': name, 'price': pr, 'qty': q, 'packs': packs, 'units': units, 'total': q * pr});
            itemCtrl.clear(); priceCtrl.clear(); packsCtrl.text = '0'; unitsCtrl.text = '0';
          });
        }),
      ]),
      if (items.isNotEmpty) ...[const SizedBox(height: 6), ...items.asMap().entries.map((e) => Card(child: ListTile(dense: true, title: Text(e.value['name'] ?? ''), subtitle: Text('${e.value['qty']} total (${e.value['packs'] ?? 0} packs + ${e.value['units'] ?? 0} units) x UGX ${NumberFormat("#,###").format(e.value['price'])}'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text('UGX ${NumberFormat("#,###").format(e.value['total'])}', style: const TextStyle(fontWeight: FontWeight.bold)), IconButton(icon: const Icon(Icons.delete, size: 18, color: Colors.red), onPressed: () => remItem(e.key))]))))],
      const SizedBox(height: 10),
      if (orderType == 'Delivery') ...[
        TextField(controller: deliveryFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Delivery Fee (UGX)', border: OutlineInputBorder(), isDense: true)), const SizedBox(height: 4),
        TextField(controller: riderCtrl, decoration: const InputDecoration(labelText: 'Rider/Driver Name', border: OutlineInputBorder(), isDense: true)), const SizedBox(height: 4),
        TextField(controller: riderPhoneCtrl, decoration: const InputDecoration(labelText: 'Rider Phone', border: OutlineInputBorder(), isDense: true)), const SizedBox(height: 4),
      ],

      DropdownButtonFormField<String>(value: payStatus, decoration: const InputDecoration(labelText: 'Payment', border: OutlineInputBorder(), isDense: true), items: ['Unpaid', 'Partial', 'Paid'].map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => setState(() => payStatus = v!)), const SizedBox(height: 4),      if (payStatus == 'Partial') ...[
      if (payStatus == 'Partial') ...[
        TextField(controller: partialAmtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount Paid (UGX)', border: OutlineInputBorder(), isDense: true)), const SizedBox(height: 4),
        DropdownButtonFormField<String>(value: partialMethodCtrl.text.isEmpty ? 'Cash' : partialMethodCtrl.text, decoration: const InputDecoration(labelText: 'Payment Method', border: OutlineInputBorder(), isDense: true), items: ['Cash', 'Mobile Money', 'Bank', 'Card'].map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => partialMethodCtrl.text = v!), const SizedBox(height: 4),
        Text('Balance Due: UGX ${NumberFormat("#,###").format(tot - (double.tryParse(partialAmtCtrl.text) ?? 0))}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
      ],
      TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder(), isDense: true), maxLines: 2), const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Total: UGX ${NumberFormat("#,###").format(tot)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), SizedBox(width: double.infinity, child: null)]),
      const SizedBox(height: 8),
      SizedBox(width: double.infinity, height: 45, child: ElevatedButton.icon(onPressed: save, icon: const Icon(Icons.save), label: const Text('Save Order'), style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white))),
      const SizedBox(height: 16),

      // Order list
      if (obox.isNotEmpty) const Text('ORDER LIST', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
      ...List.generate(obox.length, (i) {
        var o = obox.getAt(i);
        return Card(margin: const EdgeInsets.only(bottom: 6), child: ExpansionTile(
          leading: CircleAvatar(backgroundColor: statusColor(o['status'] ?? 'Pending').withOpacity(0.15), child: Icon(o['type'] == 'Delivery' ? Icons.delivery_dining : Icons.store, color: statusColor(o['status'] ?? 'Pending'), size: 18)),
          title: Text('${o['id']} - ${o['customer']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          subtitle: Text('${o['status']} | ${o['paymentStatus']} | UGX ${NumberFormat("#,###").format(o['total'] ?? 0)}', style: TextStyle(color: statusColor(o['status'] ?? 'Pending'), fontSize: 11)),
          children: [
            Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (o['phone'] != null) Text('📞 ${o['phone']}'),
              if (o['location'] != null) Text('📍 ${o['location']}'),
              Text('📋 ${o['type']}'),
              const Divider(),
              ...((o['items'] as List?) ?? []).map((it) => Text('• ${it['name']} x${it['qty']} — UGX ${NumberFormat("#,###").format(it['total'])}', style: const TextStyle(fontSize: 12))),
              if ((o['deliveryFee'] ?? 0) > 0) Text('🚚 Delivery: UGX ${NumberFormat("#,###").format(o['deliveryFee'] ?? 0)}'),
              if (o['rider'] != null) Text('🏍️ ${o['rider']} (${o['riderPhone'] ?? 'N/A'})'),
              if (o['notes'] != null) Text('📝 ${o['notes']}'),
              const SizedBox(height: 8),
              Text('Status:', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Wrap(spacing: 4, children: ['Pending','Confirmed','Preparing','Out for Delivery','Delivered','Picked Up','Cancelled'].map((s) => ChoiceChip(label: Text(s, style: TextStyle(fontSize: 10, color: o['status'] == s ? Colors.white : null)), selected: o['status'] == s, selectedColor: statusColor(s), onSelected: (_) => updateStatus(i, s))).toList()),
              const SizedBox(height: 6),
              Text('Payment:', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Wrap(spacing: 4, children: ['Unpaid','Partial','Paid'].map((s) => ChoiceChip(label: Text(s, style: TextStyle(fontSize: 10, color: o['paymentStatus'] == s ? Colors.white : null)), selected: o['paymentStatus'] == s, selectedColor: s == 'Paid' ? Colors.green : s == 'Partial' ? Colors.orange : Colors.red, onSelected: (_) => updatePayStatus(i, s))).toList()),
            ])),
          ],
        ));
      }),
    ])),
  ]);

  Widget _stat(String l, String v, Color c) => Column(children: [Text(v, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: c)), Text(l, style: const TextStyle(fontSize: 11, color: Colors.grey))]);
}