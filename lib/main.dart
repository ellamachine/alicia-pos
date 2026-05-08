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
        'createdAt': FieldValue.serverTimestamp(),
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
      const InventoryScreen(),
      const SuppliersScreen(),
      const AddStockScreen(),
      const DebtorsScreen(),
      const ExpensesScreen(),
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
          NavigationDestination(icon: Icon(Icons.inventory), label: 'Products'),
          NavigationDestination(icon: Icon(Icons.local_shipping), label: 'Suppliers'),
          NavigationDestination(icon: Icon(Icons.add_shopping_cart), label: 'Stock'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Debtors'),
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
  final prodBox = Hive.box('pb');
  final salesBox = Hive.box('sb');
  final searchCtrl = TextEditingController();
  final qtyCtrl = TextEditingController(text: '1');
  List<Map<String, dynamic>> cart = [];
  String searchQuery = '';

  void addToCart(Map product) {
    int qty = int.tryParse(qtyCtrl.text) ?? 1;
    if (qty <= 0 || qty > product['quantity']) return;

    int existing = cart.indexWhere((item) => item['name'] == product['name']);
    setState(() {
      if (existing >= 0) {
        cart[existing]['cartQty'] += qty;
        cart[existing]['total'] = cart[existing]['cartQty'] * product['sellingPrice'];
      } else {
        cart.add({
          'name': product['name'],
          'price': product['sellingPrice'],
          'cartQty': qty,
          'total': qty * product['sellingPrice'],
        });
      }
    });
    qtyCtrl.text = '1';
  }

  void removeFromCart(int index) => setState(() => cart.removeAt(index));

  double get cartTotal {
    double total = 0;
    for (var item in cart) { total += item['total']; }
    return total;
  }

  void checkout() {
    if (cart.isEmpty) return;
    salesBox.add({
      'items': List.from(cart),
      'total': cartTotal,
      'date': DateTime.now().toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    FirebaseFirestore.instance.collection('sales').add({
      'items': List.from(cart),
      'total': cartTotal,
      'date': DateTime.now().toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    for (var cartItem in cart) {
      for (int i = 0; i < prodBox.length; i++) {
        var p = prodBox.getAt(i);
        if (p['name'] == cartItem['name']) {
          p['quantity'] -= cartItem['cartQty'];
          prodBox.putAt(i, p);
          break;
        }
      }
    }
    setState(() => cart.clear());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Sale completed!'), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext c) {
    var filtered = prodBox.values.where((p) {
      return p['name'].toLowerCase().contains(searchQuery.toLowerCase()) && p['quantity'] > 0;
    }).toList();

    return Row(children: [
      Expanded(flex: 3, child: Column(children: [
        Padding(padding: const EdgeInsets.all(8), child: TextField(
          controller: searchCtrl,
          decoration: InputDecoration(hintText: '🔍 Search...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.search)),
          onChanged: (v) => setState(() => searchQuery = v),
        )),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(children: [
          const Text('Qty:'),
          SizedBox(width: 80, child: TextField(controller: qtyCtrl, keyboardType: TextInputType.number, textAlign: TextAlign.center, decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))))),
          IconButton(icon: const Icon(Icons.add_circle, color: Colors.teal), onPressed: () { int x = int.tryParse(qtyCtrl.text) ?? 1; qtyCtrl.text = (x + 1).toString(); }),
          IconButton(icon: const Icon(Icons.remove_circle, color: Colors.red), onPressed: () { int x = int.tryParse(qtyCtrl.text) ?? 1; if (x > 1) qtyCtrl.text = (x - 1).toString(); }),
        ])),
        Expanded(child: filtered.isEmpty
          ? const Center(child: Text('No products'))
          : GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.9),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                var p = filtered[i];
                return GestureDetector(
                  onTap: () => addToCart(p),
                  child: Card(elevation: 3, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), child: Padding(padding: const EdgeInsets.all(8), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.shopping_bag, color: Colors.teal.shade300, size: 28), const SizedBox(height: 4),
                    Text(p['name'], textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    Text('UGX ${NumberFormat("#,###").format(p["sellingPrice"])}', style: TextStyle(fontSize: 12, color: Colors.teal.shade700)),
                    Text('Stock: ${p['quantity']}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  ]))),
                );
              },
            ),
        ),
      ])),
      Expanded(flex: 2, child: Container(color: Colors.grey.shade100, child: Column(children: [
        Container(width: double.infinity, padding: const EdgeInsets.all(12), color: Colors.teal.shade700, child: const Text('🛒 CART', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white))),
        Expanded(child: cart.isEmpty
          ? const Center(child: Text('Cart empty'))
          : ListView.builder(itemCount: cart.length, itemBuilder: (_, i) {
              var x = cart[i];
              return Card(margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), child: ListTile(
                dense: true, title: Text(x['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('${x['cartQty']} x UGX ${NumberFormat("#,###").format(x["price"])}'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('UGX ${NumberFormat("#,###").format(x["total"])}', style: TextStyle(fontSize: 12, color: Colors.teal.shade700)),
                  IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => removeFromCart(i)),
                ]),
              ));
            }),
        ),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.grey.shade300, blurRadius: 5)]), child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('TOTAL:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('UGX ${NumberFormat("#,###").format(cartTotal)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)),
          ]),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, height: 45, child: ElevatedButton.icon(
            onPressed: cart.isEmpty ? null : checkout,
            icon: const Icon(Icons.payment), label: const Text('CHECKOUT'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
          )),
        ])),
      ]))),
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
  final firestore = FirebaseFirestore.instance;
  final nameCtrl = TextEditingController();
  final brandCtrl = TextEditingController();
  final genericCtrl = TextEditingController();
  final compCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  final costCtrl = TextEditingController();
  final qtyCtrl = TextEditingController();
  final uomCtrl = TextEditingController(text: 'pcs');
  final sizeCtrl = TextEditingController();
  final packCtrl = TextEditingController();
  final formCtrl = TextEditingController(text: 'Piece');
  final manufacturerCtrl = TextEditingController();
  final countryCtrl = TextEditingController(text: 'Uganda');
  final batchCtrl = TextEditingController();
  final barcodeCtrl = TextEditingController();
  final categoryCtrl = TextEditingController(text: 'General');
  DateTime? expiryDate;

  final List<String> uomOptions = ['pcs', 'kg', 'g', 'mg', 'L', 'ml', 'cm', 'm', 'dozen', 'pack', 'carton', 'box', 'roll', 'pair', 'set', 'tablet', 'capsule', 'bottle', 'sachet', 'tube', 'vial', 'strip'];
  final List<String> formOptions = ['Piece', 'Bottle', 'Can', 'Box', 'Carton', 'Sachet', 'Pack', 'Bag', 'Tin', 'Jar', 'Tube', 'Roll', 'Bundle', 'Set', 'Tablet', 'Capsule', 'Syrup', 'Cream', 'Ointment', 'Drops', 'Spray', 'Vial', 'Strip'];
  final List<String> countryOptions = ['Uganda', 'Kenya', 'Tanzania', 'Rwanda', 'South Africa', 'India', 'China', 'UK', 'USA', 'UAE', 'Other'];
  final List<String> categoryOptions = ['General', 'Food', 'Beverages', 'Snacks', 'Dairy', 'Bakery', 'Cleaning', 'Personal Care', 'Medicine', 'Supplements', 'Electronics', 'Hardware', 'Clothing', 'Other'];

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null) setState(() => expiryDate = picked);
  }

  void addProduct() {
    if (nameCtrl.text.isEmpty || brandCtrl.text.isEmpty || priceCtrl.text.isEmpty || qtyCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name, Brand, Price & Quantity required'), backgroundColor: Colors.red));
      return;
    }
    int cnt = counterBox.get('productCount', defaultValue: 0) + 1;
    counterBox.put('productCount', cnt);
    String id = 'PROD-${cnt.toString().padLeft(3, '0')}';

    final data = {
      'productId': id,
      'brandName': brandCtrl.text.trim(),
      'productName': nameCtrl.text.trim(),
      'genericName': genericCtrl.text.trim().isEmpty ? null : genericCtrl.text.trim(),
      'composition': compCtrl.text.trim().isEmpty ? null : compCtrl.text.trim(),
      'category': categoryCtrl.text.trim(),
      'sellingPrice': double.parse(priceCtrl.text),
      'costPrice': double.parse(costCtrl.text.isEmpty ? '0' : costCtrl.text),
      'quantity': int.parse(qtyCtrl.text),
      'uom': uomCtrl.text.trim(),
      'size': sizeCtrl.text.trim().isEmpty ? null : sizeCtrl.text.trim(),
      'packSize': packCtrl.text.trim().isEmpty ? null : packCtrl.text.trim(),
      'form': formCtrl.text.trim(),
      'manufacturer': manufacturerCtrl.text.trim().isEmpty ? null : manufacturerCtrl.text.trim(),
      'countryOfOrigin': countryCtrl.text.trim(),
      'batchNumber': batchCtrl.text.trim().isEmpty ? null : batchCtrl.text.trim(),
      'barcode': barcodeCtrl.text.trim().isEmpty ? null : barcodeCtrl.text.trim(),
      'expiryDate': expiryDate?.toIso8601String() ?? 'No Expiry',
      'createdAt': FieldValue.serverTimestamp(),
    };

    prodBox.add(data);
    firestore.collection('products').doc(id).set(data);
    nameCtrl.clear(); brandCtrl.clear(); genericCtrl.clear(); compCtrl.clear();
    priceCtrl.clear(); costCtrl.clear(); qtyCtrl.clear(); sizeCtrl.clear();
    packCtrl.clear(); batchCtrl.clear(); barcodeCtrl.clear();
    expiryDate = null;
    setState(() {});
  }

  void deleteProduct(int index) {
    prodBox.deleteAt(index);
    setState(() {});
  }

  bool isExpired(String date) => date != 'No Expiry' && DateTime.parse(date).isBefore(DateTime.now());
  bool expiringSoon(String date) => date != 'No Expiry' && DateTime.parse(date).isBefore(DateTime.now().add(const Duration(days: 30))) && !DateTime.parse(date).isBefore(DateTime.now());

  @override
  Widget build(BuildContext c) {
    return Column(children: [
      Container(width: double.infinity, margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.teal.shade50, borderRadius: BorderRadius.circular(16)), child: Text('Products: ${prodBox.length}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
      Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        TextField(controller: brandCtrl, decoration: const InputDecoration(labelText: 'Brand Name *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.branding_watermark))), const SizedBox(height: 10),
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Product Name *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.shopping_bag))), const SizedBox(height: 10),
        TextField(controller: genericCtrl, decoration: const InputDecoration(labelText: 'Generic Name / Description', border: OutlineInputBorder(), prefixIcon: Icon(Icons.description))), const SizedBox(height: 10),
        TextField(controller: compCtrl, decoration: const InputDecoration(labelText: 'Composition / Contents', border: OutlineInputBorder(), prefixIcon: Icon(Icons.science)), maxLines: 2), const SizedBox(height: 10),
        DropdownButtonFormField<String>(value: categoryCtrl.text.isEmpty ? 'General' : categoryCtrl.text, decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder(), prefixIcon: Icon(Icons.category)), items: categoryOptions.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => categoryCtrl.text = v!), const SizedBox(height: 10),
        Row(children: [
          Expanded(flex: 2, child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Selling Price *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.price_change)))),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cost Price', border: OutlineInputBorder(), prefixIcon: Icon(Icons.money)))),
        ]), const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantity *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.numbers)))),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(value: uomCtrl.text, decoration: const InputDecoration(labelText: 'Unit', border: OutlineInputBorder()), items: uomOptions.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => uomCtrl.text = v!)),
        ]), const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: sizeCtrl, decoration: const InputDecoration(labelText: 'Size/Weight', border: OutlineInputBorder(), hintText: 'e.g. 500ml', prefixIcon: Icon(Icons.straighten)))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: packCtrl, decoration: const InputDecoration(labelText: 'Pack Size', border: OutlineInputBorder(), hintText: 'e.g. 24x500ml', prefixIcon: Icon(Icons.inventory_2)))),
        ]), const SizedBox(height: 10),
        DropdownButtonFormField<String>(value: formCtrl.text, decoration: const InputDecoration(labelText: 'Form/Presentation', border: OutlineInputBorder(), prefixIcon: Icon(Icons.category_outlined)), items: formOptions.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => formCtrl.text = v!), const SizedBox(height: 10),
        TextField(controller: manufacturerCtrl, decoration: const InputDecoration(labelText: 'Manufacturer', border: OutlineInputBorder(), prefixIcon: Icon(Icons.factory))), const SizedBox(height: 10),
        DropdownButtonFormField<String>(value: countryCtrl.text, decoration: const InputDecoration(labelText: 'Country of Origin', border: OutlineInputBorder(), prefixIcon: Icon(Icons.public)), items: countryOptions.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => countryCtrl.text = v!), const SizedBox(height: 10),
        TextField(controller: batchCtrl, decoration: const InputDecoration(labelText: 'Batch Number', border: OutlineInputBorder(), prefixIcon: Icon(Icons.qr_code))), const SizedBox(height: 10),
        TextField(controller: barcodeCtrl, decoration: const InputDecoration(labelText: 'Barcode/SKU', border: OutlineInputBorder(), prefixIcon: Icon(Icons.barcode_reader))), const SizedBox(height: 10),
        InkWell(onTap: pickDate, child: InputDecorator(decoration: const InputDecoration(labelText: 'Expiry Date', border: OutlineInputBorder(), prefixIcon: Icon(Icons.calendar_today)), child: Text(expiryDate != null ? '${expiryDate!.day}/${expiryDate!.month}/${expiryDate!.year}' : 'Tap to select (optional)', style: TextStyle(color: expiryDate != null ? Colors.black : Colors.grey)))),
        const SizedBox(height: 15),
        SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(onPressed: addProduct, icon: const Icon(Icons.add), label: const Text('Add Product'), style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white))),
        const SizedBox(height: 16),
        if (prodBox.isNotEmpty) const Text('PRODUCT LIST', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ...List.generate(prodBox.length, (i) {
          final p = prodBox.getAt(i);
          final expired = isExpired(p['expiryDate']);
          final soon = expiringSoon(p['expiryDate']);
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            color: expired ? Colors.red.shade50 : soon ? Colors.orange.shade50 : null,
            child: ExpansionTile(
              leading: CircleAvatar(backgroundColor: expired ? Colors.red.shade100 : soon ? Colors.orange.shade100 : Colors.teal.shade100, child: Icon(expired ? Icons.warning : Icons.inventory, color: expired ? Colors.red : soon ? Colors.orange : Colors.teal)),
              title: Row(children: [
                Expanded(child: Text('${p['brandName']} - ${p['productName']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                if (expired) const Text(' EXPIRED', style: TextStyle(color: Colors.red, fontSize: 10)) else if (soon) const Text(' SOON', style: TextStyle(color: Colors.orange, fontSize: 10)),
              ]),
              subtitle: Text('Qty: ${p['quantity']} ${p['uom']} | Price: UGX ${p['sellingPrice']}'),
              trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteProduct(i)),
              children: [
                Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (p['genericName'] != null) Text('📝 ${p['genericName']}'),
                  if (p['composition'] != null) Text('🧪 ${p['composition']}'),
                  Text('📦 Form: ${p['form']} | Pack: ${p['packSize'] ?? 'N/A'}'),
                  if (p['manufacturer'] != null) Text('🏭 ${p['manufacturer']}'),
                  Text('🌍 ${p['countryOfOrigin']}'),
                  if (p['batchNumber'] != null) Text('🔢 Batch: ${p['batchNumber']}'),
                  if (p['barcode'] != null) Text('🔍 Barcode: ${p['barcode']}'),
                  Text('📅 Expiry: ${p['expiryDate'] == 'No Expiry' ? 'N/A' : p['expiryDate'].toString().substring(0, 10)}'),
                ])),
              ],
            ),
          );
        }),
      ])),
    ]);
  }
}class DebtorsScreen extends StatefulWidget {
  const DebtorsScreen({super.key});
  @override State<DebtorsScreen> createState() => _DebtorsScreenState();
}

class _DebtorsScreenState extends State<DebtorsScreen> {
  final debtorBox = Hive.box('db');
  final firestore = FirebaseFirestore.instance;
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  final reasonCtrl = TextEditingController();
  final payCtrl = TextEditingController();

  void addDebtor() {
    if (nameCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
    final data = {
      'name': nameCtrl.text.trim(),
      'phone': phoneCtrl.text.trim().isEmpty ? 'N/A' : phoneCtrl.text.trim(),
      'totalDebt': double.parse(amountCtrl.text),
      'paid': 0.0,
      'balance': double.parse(amountCtrl.text),
      'reason': reasonCtrl.text.trim().isEmpty ? 'Products' : reasonCtrl.text.trim(),
      'date': DateTime.now().toIso8601String(),
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp(),
      'payments': [],
    };
    debtorBox.add(data);
    firestore.collection('debtors').add(data);
    nameCtrl.clear(); phoneCtrl.clear(); amountCtrl.clear(); reasonCtrl.clear();
    setState(() {});
  }

  void addPayment(int index) {
    if (payCtrl.text.isEmpty) return;
    double payment = double.parse(payCtrl.text);
    var d = debtorBox.getAt(index);
    double newPaid = d['paid'] + payment;
    double newBalance = d['totalDebt'] - newPaid;
    d['paid'] = newPaid;
    d['balance'] = newBalance;
    if (newBalance <= 0) { d['status'] = 'cleared'; d['balance'] = 0.0; }
    List payments = List.from(d['payments']);
    payments.add({'amount': payment, 'date': DateTime.now().toIso8601String()});
    d['payments'] = payments;
    debtorBox.putAt(index, d);
    payCtrl.clear();
    setState(() {});
  }

  void deleteDebtor(int index) { debtorBox.deleteAt(index); setState(() {}); }

  double get totalOwed {
    double t = 0;
    for (int i = 0; i < debtorBox.length; i++) {
      var d = debtorBox.getAt(i);
      if (d['status'] == 'active') t += d['balance'];
    }
    return t;
  }

  int get activeCount {
    int c = 0;
    for (int i = 0; i < debtorBox.length; i++) {
      if (debtorBox.getAt(i)['status'] == 'active') c++;
    }
    return c;
  }

  @override
  Widget build(BuildContext c) {
    return Column(children: [
      Padding(padding: const EdgeInsets.all(16), child: Row(children: [
        Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12)), child: Column(children: [const Text('ACTIVE', style: TextStyle(fontSize: 12, color: Colors.grey)), Text('$activeCount', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.orange))]))),
        const SizedBox(width: 10),
        Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)), child: Column(children: [const Text('OWED', style: TextStyle(fontSize: 12, color: Colors.grey)), Text('UGX ${NumberFormat("#,###").format(totalOwed)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red))]))),
      ])),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(children: [
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Customer Name', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person))), const SizedBox(height: 10),
        TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone', border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone))), const SizedBox(height: 10),
        TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (UGX)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.money))), const SizedBox(height: 10),
        TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Reason', border: OutlineInputBorder(), prefixIcon: Icon(Icons.description))), const SizedBox(height: 15),
        SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(onPressed: addDebtor, icon: const Icon(Icons.person_add), label: const Text('Add Debtor'), style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white))),
      ])),
      const SizedBox(height: 16),
      Expanded(child: debtorBox.isEmpty
        ? const Center(child: Text('No debtors'))
        : ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: debtorBox.length, itemBuilder: (_, i) {
            var d = debtorBox.getAt(i);
            return Card(margin: const EdgeInsets.only(bottom: 8), color: d['status'] == 'cleared' ? Colors.green.shade50 : null, child: ExpansionTile(
              leading: CircleAvatar(backgroundColor: d['status'] == 'cleared' ? Colors.green.shade100 : Colors.orange.shade100, child: Icon(d['status'] == 'cleared' ? Icons.check : Icons.person, color: d['status'] == 'cleared' ? Colors.green : Colors.orange)),
              title: Text(d['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(d['status'] == 'cleared' ? '✅ Cleared' : 'Balance: UGX ${NumberFormat("#,###").format(d["balance"])}', style: TextStyle(color: d['status'] == 'cleared' ? Colors.green : Colors.red)),
              trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteDebtor(i)),
              children: [Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('📞 ${d['phone']}'), Text('📝 ${d['reason']}'), Text('📅 ${d['date'].toString().substring(0, 10)}'), const Divider(),
                Row(children: [Text('Total: UGX ${NumberFormat("#,###").format(d["totalDebt"])}', style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(width: 16), Text('Paid: UGX ${NumberFormat("#,###").format(d["paid"])}', style: const TextStyle(color: Colors.green))]),
                if (d['status'] == 'active') ...[const SizedBox(height: 10), Row(children: [Expanded(child: TextField(controller: payCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Payment', border: OutlineInputBorder(), isDense: true))), const SizedBox(width: 8), ElevatedButton(onPressed: () => addPayment(i), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white), child: const Text('Record'))])],
                if (d['payments'].isNotEmpty) ...[const SizedBox(height: 8), const Text('Payment History:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)), ...List.generate(d['payments'].length, (j) { var p = d['payments'][j]; return Text('  💰 UGX ${NumberFormat("#,###").format(p["amount"])} on ${p["date"].toString().substring(0, 10)}', style: const TextStyle(fontSize: 12, color: Colors.grey)); })],
              ]))],
            ));
          }),
      ),
    ]);
  }
}
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});
  @override State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final expenseBox = Hive.box('eb');
  final firestore = FirebaseFirestore.instance;
  final titleCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  String category = 'Rent';
  final List<String> categories = ['Rent', 'Supplies', 'Transport', 'Salary', 'Utilities', 'Airtime', 'Internet', 'Fuel', 'Maintenance', 'Packaging', 'Tax', 'Other'];

  void addExpense() {
    if (titleCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
    final data = {
      'title': titleCtrl.text.trim(),
      'amount': double.parse(amountCtrl.text),
      'category': category,
      'date': DateTime.now().toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
    };
    expenseBox.add(data);
    firestore.collection('expenses').add(data);
    titleCtrl.clear(); amountCtrl.clear();
    setState(() {});
  }

  void deleteExpense(int index) { expenseBox.deleteAt(index); setState(() {}); }

  double get totalExpenses {
    double t = 0;
    for (int i = 0; i < expenseBox.length; i++) { t += expenseBox.getAt(i)['amount']; }
    return t;
  }

  @override
  Widget build(BuildContext c) {
    return Column(children: [
      Container(width: double.infinity, margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16)), child: Column(children: [
        const Text('TOTAL EXPENSES', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('UGX ${NumberFormat("#,###").format(totalExpenses)}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.red)),
      ])),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(children: [
        TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Expense Name', border: OutlineInputBorder(), prefixIcon: Icon(Icons.description))), const SizedBox(height: 10),
        TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (UGX)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.money))), const SizedBox(height: 10),
        DropdownButtonFormField<String>(value: category, decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder(), prefixIcon: Icon(Icons.category)), items: categories.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => setState(() => category = v!)), const SizedBox(height: 15),
        SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(onPressed: addExpense, icon: const Icon(Icons.add), label: const Text('Add Expense'), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white))),
      ])),
      const SizedBox(height: 16),
      Expanded(child: expenseBox.isEmpty
        ? const Center(child: Text('No expenses'))
        : ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: expenseBox.length, itemBuilder: (_, i) {
            var e = expenseBox.getAt(i);
            return Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
              leading: CircleAvatar(backgroundColor: Colors.red.shade100, child: const Icon(Icons.money_off, color: Colors.red)),
              title: Text(e['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${e['category']} - ${e['date'].toString().substring(0, 10)}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('UGX ${NumberFormat("#,###").format(e["amount"])}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteExpense(i)),
              ]),
            ));
          }),
      ),
    ]);
  }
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