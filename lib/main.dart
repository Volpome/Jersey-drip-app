import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:web/web.dart' as web; 
import 'package:shared_preferences/shared_preferences.dart'; 

import 'product_card.dart';
import 'cart_screen.dart';
import 'admin_dashboard.dart';
import 'auth_screen.dart';

const String baseUrl = 'http://localhost:5000'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  runApp(
    ChangeNotifierProvider(
      create: (context) => CartProvider()..loadPersistedState(), 
      child: const JerseyDripApp(),
    ),
  );
}

class JerseyDripApp extends StatefulWidget {
  const JerseyDripApp({super.key});

  @override
  State<JerseyDripApp> createState() => _JerseyDripAppState();
}

class _JerseyDripAppState extends State<JerseyDripApp> {
  bool _isDarkMode = true; 

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Jersey Drip',
      theme: _isDarkMode 
          ? ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: const Color(0xFF0F0F1A),
              appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF161626), elevation: 0),
            )
          : ThemeData(
              brightness: Brightness.light,
              scaffoldBackgroundColor: const Color(0xFFF5F5FA),
              appBarTheme: const AppBarTheme(
                backgroundColor: Colors.white, 
                elevation: 1, 
                iconTheme: IconThemeData(color: Colors.black),
                titleTextStyle: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
      home: JerseyCatalogScreen(
        isDarkMode: _isDarkMode,
        onThemeChanged: (val) => setState(() => _isDarkMode = val),
      ),
    );
  }
}

class Jersey {
  final String id;
  final String name;
  final double price;
  final String imageUrl;
  final String team;
  final String category; 
  final int discountPercentage;

  Jersey({
    required this.id, 
    required this.name, 
    required this.price, 
    required this.imageUrl, 
    required this.team,
    required this.category,
    required this.discountPercentage,
  });

  double get salePrice {
    if (discountPercentage > 0) {
      return price * (1 - (discountPercentage / 100));
    }
    return price;
  }

  factory Jersey.fromJson(Map<String, dynamic> json) {
    final String nameText = json['name'] ?? 'Unknown Item';
    String categoryText = (json['category'] ?? 'jersey').toString().toLowerCase();

    if (categoryText == 'jersey') {
      final lowerName = nameText.toLowerCase();
      if (lowerName.contains('shorts')) {
        categoryText = 'shorts';
      } else if (lowerName.contains('socks')) {
        categoryText = 'socks';
      } else if (lowerName.contains('shoes') || lowerName.contains('blue')) {
        categoryText = 'shoes';
      }
    }

    int parsedDiscount = 0;
    if (json['discountPercentage'] != null) {
      parsedDiscount = (json['discountPercentage'] as num).toInt();
    }

    String extractedId = '';
    if (json['_id'] != null) {
      extractedId = json['_id'].toString();
    } else if (json['id'] != null) {
      extractedId = json['id'].toString();
    }

    double parsedPrice = 0.0;
    if (json['price'] != null) {
      parsedPrice = (json['price'] as num).toDouble() / 100;
    }

    return Jersey(
      id: extractedId,
      name: nameText,
      price: parsedPrice,
      imageUrl: json['image'] ?? 'https://images.unsplash.com/photo-1508098682722-e99c43a406b2?w=500', 
      team: json['team'] ?? 'Club',
      category: categoryText,
      discountPercentage: parsedDiscount,
    );
  }
}

class CartProvider extends ChangeNotifier {
  final Map<String, int> _items = {}; 
  List<Jersey> _catalog = []; 
  List<String> _wishlistProductIds = [];
  
  String? _token;
  String? get token => _token;
  bool get isLoggedIn => _token != null;

  bool _isAdmin = false;
  bool get isAdmin => _isAdmin;

  Map<String, int> get items => _items;
  List<Jersey> get catalog => _catalog;
  List<String> get wishlistProductIds => _wishlistProductIds;
  int get totalItems => _items.values.fold(0, (sum, qty) => sum + qty);

  Future<void> loadPersistedState() async {
    final prefs = await SharedPreferences.getInstance();
    
    _token = prefs.getString('auth_token');
    _isAdmin = prefs.getBool('is_admin') ?? false; 
    _wishlistProductIds = prefs.getStringList('guest_wishlist_ids') ?? [];
    
    final String? savedCartJson = prefs.getString('user_cart_basket');
    if (savedCartJson != null) {
      try {
        final Map<String, dynamic> decoded = json.decode(savedCartJson);
        _items.clear();
        decoded.forEach((key, value) {
          _items[key] = value as int;
        });
      } catch (e) {
        print("Error parsing local cache: $e");
      }
    }
    notifyListeners();
  }

  Future<void> _saveStateToDisk() async {
    final prefs = await SharedPreferences.getInstance();
    if (_token != null) {
      await prefs.setString('auth_token', _token!);
      await prefs.setBool('is_admin', _isAdmin); 
    } else {
      await prefs.remove('auth_token');
      await prefs.remove('is_admin');
    }
    await prefs.setString('user_cart_basket', json.encode(_items));
    await prefs.setStringList('guest_wishlist_ids', _wishlistProductIds);
  }

  void toggleWishlist(String productId) {
    if (_wishlistProductIds.contains(productId)) {
      _wishlistProductIds.remove(productId);
    } else {
      _wishlistProductIds.add(productId);
    }
    _saveStateToDisk();
    notifyListeners();
  }

  void login(String receivedToken, {bool adminStatus = false}) {
    _token = receivedToken;
    _isAdmin = adminStatus; 
    _saveStateToDisk(); 
    notifyListeners();
  }

  void logout() {
    _token = null;
    _isAdmin = false;
    _items.clear();
    _saveStateToDisk(); 
    
    fetchJerseys(); 
    notifyListeners();
  }

  Future<bool> applyBulkDiscount({
    required String category,
    required int discountPercentage,
  }) async {
    try {
      String targetCategory = category;
      if (category.trim().toLowerCase() == 'all products') {
        targetCategory = 'all';
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/products/apply-discount'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $_token",
        },
        body: json.encode({
          "category": targetCategory,
          "discountPercentage": discountPercentage,
        }),
      );

      if (response.statusCode == 200) {
        await fetchJerseys(); 
        return true;
      }
      return false;
    } catch (e) {
      print("Error passing down dashboard discount adjustments: $e");
      return false;
    }
  }

  Future<bool> addProduct({
    required String name,
    required double price,
    required String imageUrl,
    required String team,
    required String category,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/products'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $_token",
        },
        body: json.encode({
          "name": name,
          "price": (price * 100).toInt(), 
          "image": imageUrl,
          "team": team,
          "category": category.toLowerCase(),
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        await fetchJerseys(); 
        return true;
      }
      return false;
    } catch (e) {
      print("Error publishing item through provider layout: $e");
      return false;
    }
  }

  Future<bool> updateProductDetails(String productId, Map<String, dynamic> updatedData) async {
    try {
      if (updatedData.containsKey('price') && updatedData['price'] is num) {
        updatedData['price'] = ((updatedData['price'] as num) * 100).toInt();
      }

      final response = await http.put(
        Uri.parse('$baseUrl/api/products/$productId'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $_token",
        },
        body: json.encode(updatedData),
      );

      if (response.statusCode == 200) {
        await fetchJerseys(); 
        return true;
      }
      return false;
    } catch (e) {
      print("Error altering unique item parameters over network context: $e");
      return false;
    }
  }

  Future<bool> deleteProduct(String productId) async {
    if (productId.trim().isEmpty || productId == "null" || productId == "undefined") {
      print("🚨 CRITICAL FRONTEND ALERT: The delete button action clicked successfully, but the UI widget layout passed an EMPTY, NULL, or UNDEFINED Product ID string down to the provider execution pipeline.");
      return false;
    }

    try {
      print("🚀 FLASHING DELETE REQUEST TO TARGET URL: $baseUrl/api/products/$productId");

      final response = await http.delete(
        Uri.parse('$baseUrl/api/products/$productId'),
        headers: {
          "Authorization": "Bearer $_token",
        },
      );

      print("📡 BACKEND RESPONSE STATUS CODE: ${response.statusCode}");
      print("📡 BACKEND RESPONSE BODY DATA: ${response.body}");

      if (response.statusCode == 200) {
        await fetchJerseys();
        return true;
      }
      return false;
    } catch (e) {
      print("Error deleting inventory document references: $e");
      return false;
    }
  }

  Future<void> fetchJerseys() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/api/products')); 
      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        _catalog = data.map((json) => Jersey.fromJson(json)).toList();
        notifyListeners();
      }
    } catch (error) {
      print("Error fetching jerseys: $error");
    }
  }

  Future<bool> checkout() async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/checkout'),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "Authorization": "Bearer $_token" 
        },
        body: json.encode({
          "items": _items.entries.map((e) {
            final jersey = _catalog.firstWhere((j) => j.id == e.key);
            return {
              "id": e.key,
              "name": jersey.name,
              "price": (jersey.salePrice * 100).toInt(), 
              "quantity": e.value
            };
          }).toList(),
          "totalPrice": getTotalPrice(),
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['url'] != null) {
          String checkoutUrl = responseData['url'];
          web.window.location.href = checkoutUrl;
          return true;
        }
      }
      return false;
    } catch (e) {
      print("Stripe Checkout connectivity exception: $e");
      return false;
    }
  }

  double getTotalPrice() {
    double total = 0.0;
    _items.forEach((id, qty) {
      try {
        final jersey = _catalog.firstWhere((j) => j.id == id);
        total += jersey.salePrice * qty;
      } catch (_) {}
    });
    return total;
  }

  void addToCart(String jerseyId) {
    _items[jerseyId] = (_items[jerseyId] ?? 0) + 1;
    _saveStateToDisk(); 
    notifyListeners();
  }

  void removeFromCart(String jerseyId) {
    if (!_items.containsKey(jerseyId)) return;
    if (_items[jerseyId] == 1) { _items.remove(jerseyId); } 
    else { _items[jerseyId] = _items[jerseyId]! - 1; }
    _saveStateToDisk(); 
    notifyListeners();
  }
}

class JerseyCatalogScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;

  const JerseyCatalogScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
  });

  @override
  State<JerseyCatalogScreen> createState() => _JerseyCatalogScreenState();
}

class _JerseyCatalogScreenState extends State<JerseyCatalogScreen> {
  String _selectedCategory = 'all';
  final List<String> _categories = ['all', 'jersey', 'shorts', 'socks', 'shoes', '🔥 sale', '❤️ wishlist'];

  @override
  void initState() {
    super.initState();
    Future.microtask(() => Provider.of<CartProvider>(context, listen: false).fetchJerseys());
  }

  Widget _buildCatalogGrid(List<Jersey> filteredCatalog) {
    return Column(
      children: [
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            itemBuilder: (context, idx) {
              final currentCat = _categories[idx];
              final isSelected = _selectedCategory == currentCat;
              final isLight = Theme.of(context).brightness == Brightness.light;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text(
                    currentCat.toUpperCase(), 
                    style: TextStyle(
                      fontWeight: FontWeight.bold, 
                      color: isSelected ? Colors.black : (isLight ? Colors.black87 : Colors.white),
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: currentCat.contains('sale') ? Colors.orangeAccent : Colors.cyanAccent,
                  backgroundColor: isLight ? const Color(0xFFE5E5F0) : const Color(0xFF1E1E30),
                  onSelected: (bool selected) {
                    setState(() {
                      _selectedCategory = currentCat;
                    });
                  },
                ),
              );
            },
          ),
        ),
        Expanded(
          child: filteredCatalog.isEmpty
              ? const Center(child: Text('No products found here yet! 🏜️', style: TextStyle(color: Colors.white60)))
              : Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: GridView.builder(
                    itemCount: filteredCatalog.length,
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 260, 
                      childAspectRatio: 0.68,
                      crossAxisSpacing: 16, 
                      mainAxisSpacing: 16,
                    ),
                    itemBuilder: (context, index) {
                      final jersey = filteredCatalog[index];
                      return ProductCard(jersey: jersey);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    
    List<Jersey> filteredCatalog;
    if (_selectedCategory == '🔥 sale') {
      filteredCatalog = cart.catalog.where((item) => item.discountPercentage > 0).toList();
    } else if (_selectedCategory == '❤️ wishlist') {
      filteredCatalog = cart.catalog.where((item) => cart.wishlistProductIds.contains(item.id)).toList();
    } else if (_selectedCategory == 'all') {
      filteredCatalog = cart.catalog;
    } else {
      filteredCatalog = cart.catalog.where((item) => item.category.toLowerCase() == _selectedCategory).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'JERSEY DRIP', 
          style: TextStyle(
            fontWeight: FontWeight.w900, 
            letterSpacing: 2,
            color: isLight ? Colors.black : Colors.white,
          ),
        ),
        actions: [
          if (!cart.isAdmin)
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_bag_outlined), 
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()))
                ),
                if (cart.totalItems > 0)
                  Positioned(
                    right: 8, 
                    top: 8, 
                    child: Container(
                      padding: const EdgeInsets.all(2), 
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), 
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16), 
                      child: Text(
                        '${cart.totalItems}', 
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white), 
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),

          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            tooltip: 'Toggle Look Feel',
            onPressed: () => widget.onThemeChanged(!widget.isDarkMode),
          ),

          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Account Profile',
            offset: const Offset(0, 50),
            onSelected: (value) {
              if (value == 'logout') {
                cart.logout();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Logged out safely.')),
                );
              } else if (value == 'admin') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDashboardScreen()));
              } else if (value == 'login') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                PopupMenuItem<String>(
                  enabled: false,
                  child: Text(
                    cart.isLoggedIn 
                        ? (cart.isAdmin ? 'Welcome Admin Control Panel 🛠️' : 'Welcome dear customer 👋')
                        : 'Guest Account Profile',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isLight ? Colors.black87 : Colors.white70,
                    ),
                  ),
                ),
                const PopupMenuDivider(),
                if (cart.isLoggedIn && cart.isAdmin)
                  const PopupMenuItem<String>(
                    value: 'admin',
                    child: Row(
                      children: [
                        Icon(Icons.dashboard_customize_outlined, size: 18, color: Colors.cyanAccent),
                        SizedBox(width: 8),
                        Text('Admin Dashboard', style: TextStyle(color: Colors.cyanAccent)),
                      ],
                    ),
                  ),
                if (cart.isLoggedIn)
                  const PopupMenuItem<String>(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(Icons.logout, size: 18, color: Colors.redAccent),
                        SizedBox(width: 8),
                        Text('Sign Out Session', style: TextStyle(color: Colors.redAccent)),
                      ],
                    ),
                  ),
                if (!cart.isLoggedIn)
                  const PopupMenuItem<String>(
                    value: 'login',
                    child: Row(
                      children: [
                        Icon(Icons.login_outlined, size: 18, color: Colors.cyanAccent),
                        SizedBox(width: 8),
                        Text('Sign In to Account', style: TextStyle(color: Colors.cyanAccent)),
                      ],
                    ),
                  ),
              ];
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: cart.catalog.isEmpty
          ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
          : cart.isAdmin
              ? const AdminDashboardScreen() 
              : _buildCatalogGrid(filteredCatalog), 
    );
  }
}