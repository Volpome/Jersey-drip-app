import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:ui_web' as ui_web;
import 'package:web/web.dart' as web;
import 'main.dart';
import 'auth_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final cartItems = cart.items.entries.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Your Cart')),
      body: cartItems.isEmpty
          ? const Center(child: Text('Your cart is empty 🏜️', style: TextStyle(color: Colors.white70, fontSize: 18)))
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      final jersey = cart.catalog.firstWhere((j) => j.id == item.key);
                      final String cartImgViewId = 'cart-img-${jersey.id}';

                      ui_web.platformViewRegistry.registerViewFactory(cartImgViewId, (int viewId) {
                        return web.HTMLImageElement()
                          ..src = jersey.imageUrl
                          ..style.width = '100%'
                          ..style.height = '100%'
                          ..style.objectFit = 'contain'
                          ..style.display = 'block';
                      });

                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF161624),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: Container(
                            width: 50,
                            height: 50,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1C1C2E),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: HtmlElementView(viewType: cartImgViewId),
                          ),
                          title: Text(jersey.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('\$${(jersey.price * item.value).toStringAsFixed(2)}', style: const TextStyle(color: Colors.greenAccent)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(icon: const Icon(Icons.remove, color: Colors.redAccent), onPressed: () => cart.removeFromCart(jersey.id)),
                              Text('${item.value}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              IconButton(icon: const Icon(Icons.add, color: Colors.cyanAccent), onPressed: () => cart.addToCart(jersey.id)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(20),
                  color: const Color(0xFF161626),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total:', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          Text('\$${cart.getTotalPrice().toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.greenAccent)),
                        ],
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.cyanAccent, 
                            foregroundColor: Colors.black, 
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                          ),
                          onPressed: () async {
                            if (!cart.isLoggedIn) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const AuthScreen()),
                              );
                              return;
                            }

                            bool success = await cart.checkout();
                            
                            if (!success) {
                              showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Checkout Failed'),
                                  content: const Text('Could not connect to server.js or coordinate Stripe configuration payload.'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context), 
                                      child: const Text('OK')
                                    )
                                  ],
                                ),
                              );
                            }
                          },
                          child: const Text('PROCEED TO CHECKOUT', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
    );
  }
}