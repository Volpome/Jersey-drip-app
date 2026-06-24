import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:ui_web' as ui_web;
import 'package:web/web.dart' as web;
import 'main.dart';

class ProductCard extends StatefulWidget {
  final Jersey jersey;

  const ProductCard({super.key, required this.jersey});

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _isHovered = false;
  late String _viewId;

  @override
  void initState() {
    super.initState();
    _registerImageFactory();
  }

  @override
  void didUpdateWidget(covariant ProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.jersey.id != widget.jersey.id) {
      _registerImageFactory();
    }
  }

  void _registerImageFactory() {
    _viewId = 'img-${widget.jersey.id}';
    
    ui_web.platformViewRegistry.registerViewFactory(_viewId, (int viewId) {
      return web.HTMLImageElement()
        ..src = widget.jersey.imageUrl
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'contain'
        ..style.display = 'block';
    });
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context, listen: true);
    final isWishlisted = cart.wishlistProductIds.contains(widget.jersey.id);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF161624),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.0,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      color: const Color(0xFF1C1C2E),
                      padding: const EdgeInsets.all(16.0),
                      child: HtmlElementView(key: ValueKey(_viewId), viewType: _viewId),
                    ),
                  ),
                  
                  Positioned.fill(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: _isHovered ? 1.0 : 0.0,
                      child: Container(
                        color: Colors.black.withOpacity(0.6),
                        child: Center(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.cyanAccent,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                            onPressed: () {
                              cart.addToCart(widget.jersey.id);
                              
                              ScaffoldMessenger.of(context).clearSnackBars();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${widget.jersey.name} added to cart!',
                                    style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                                  ),
                                  backgroundColor: Colors.cyanAccent,
                                  behavior: SnackBarBehavior.floating,
                                  margin: const EdgeInsets.all(16),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            child: const Text('ADD TO CART', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Text Block Details
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.jersey.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.jersey.team.toUpperCase(),
                          style: TextStyle(color: Colors.grey[500], fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1),
                        ),
                      ],
                    ),
                    
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        widget.jersey.discountPercentage > 0
                            ? Row(
                                children: [
                                  Text(
                                    '\$${widget.jersey.price.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      decoration: TextDecoration.lineThrough,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '\$${widget.jersey.salePrice.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: Colors.greenAccent, 
                                      fontWeight: FontWeight.bold, 
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                '\$${widget.jersey.price.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.greenAccent, 
                                  fontWeight: FontWeight.bold, 
                                  fontSize: 14,
                                ),
                              ),
                        
                        Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                isWishlisted ? Icons.favorite : Icons.favorite_border,
                                color: isWishlisted ? Colors.redAccent : Colors.white60,
                                size: 18,
                              ),
                              onPressed: () {
                                cart.toggleWishlist(widget.jersey.id);
                                
                                if (!isWishlisted) {
                                  ScaffoldMessenger.of(context).clearSnackBars();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("Added to wishlist! ❤️", style: TextStyle(fontWeight: FontWeight.bold)),
                                      backgroundColor: Colors.pinkAccent,
                                      behavior: SnackBarBehavior.floating,
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                }
                              },
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              padding: EdgeInsets.zero,
                            ),
                            const SizedBox(width: 4),
                            
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.cyanAccent.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.add_shopping_cart, color: Colors.cyanAccent, size: 16),
                                onPressed: () {
                                  cart.addToCart(widget.jersey.id);
                                  ScaffoldMessenger.of(context).clearSnackBars();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('${widget.jersey.name} added to cart!'),
                                      behavior: SnackBarBehavior.floating,
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                },
                                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                padding: EdgeInsets.zero,
                              ),
                            ),
                          ],
                        )
                      ],
                    )
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}