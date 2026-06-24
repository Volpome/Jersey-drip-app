import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'main.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _discountFormKey = GlobalKey<FormState>();
  
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _imageController = TextEditingController();
  final _teamController = TextEditingController();
  final _discountController = TextEditingController();
  
  String _selectedCategory = 'Jersey';
  String _discountCategory = 'All Products';

  final List<String> _categories = ['Jersey', 'Shorts', 'Socks', 'Shoes'];
  final List<String> _discountCategories = ['All Products', 'Jersey', 'Shorts', 'Socks', 'Shoes'];
  
  bool _isSubmitting = false;
  bool _isApplyingDiscount = false;

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _imageController.dispose();
    _teamController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  Future<void> _submitNewProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    
    bool success = await cartProvider.addProduct(
      name: _nameController.text.trim(),
      price: double.parse(_priceController.text.trim()),
      imageUrl: _imageController.text.trim(),
      team: _teamController.text.trim(),
      category: _selectedCategory,
    );

    setState(() => _isSubmitting = false);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product added successfully! 🎉'), backgroundColor: Colors.green),
      );
      _nameController.clear();
      _priceController.clear();
      _imageController.clear();
      _teamController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to publish product to database.'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _executeDiscountCampaign() async {
    if (!_discountFormKey.currentState!.validate()) return;

    setState(() => _isApplyingDiscount = true);

    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    
    final backendCategoryString = _discountCategory == 'All Products' ? 'all' : _discountCategory.toLowerCase();
    final discountPercentInt = int.parse(_discountController.text.trim());

    bool success = await cartProvider.applyBulkDiscount(
      category: backendCategoryString,
      discountPercentage: discountPercentInt,
    );

    setState(() => _isApplyingDiscount = false);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Applied $discountPercentInt% Off to $_discountCategory successfully! 🏷️'), 
          backgroundColor: Colors.orangeAccent,
        ),
      );
      _discountController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update campaign discount parameters.'), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Provider.of<CartProvider>(context).catalog;

    return Scaffold(
      appBar: AppBar(
        title: const Text('🛠️ ADMIN PANEL', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  Card(
                    color: const Color(0xFF161624),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Inventory Entry Form', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.cyanAccent)),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(labelText: 'Product Name (e.g., Real Madrid Home Jersey)', labelStyle: TextStyle(color: Colors.white70)),
                              validator: (v) => v!.isEmpty ? 'Field required' : null,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _priceController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(labelText: 'Price (in USD)', labelStyle: TextStyle(color: Colors.white70)),
                                    validator: (v) => double.tryParse(v ?? '') == null ? 'Enter valid price' : null,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextFormField(
                                    controller: _teamController,
                                    decoration: const InputDecoration(labelText: 'Club / Team affiliation', labelStyle: TextStyle(color: Colors.white70)),
                                    validator: (v) => v!.isEmpty ? 'Field required' : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedCategory,
                              dropdownColor: const Color(0xFF161624),
                              decoration: const InputDecoration(labelText: 'Category Track', labelStyle: TextStyle(color: Colors.white70)),
                              items: _categories.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
                              onChanged: (val) => setState(() => _selectedCategory = val!),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _imageController,
                              decoration: const InputDecoration(labelText: 'Image Resource Web Link Address URL', labelStyle: TextStyle(color: Colors.white70)),
                              validator: (v) => v!.isEmpty ? 'Provide an image URL resource link' : null,
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.cyanAccent,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              onPressed: _isSubmitting ? null : _submitNewProduct,
                              child: _isSubmitting 
                                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                                  : const Text('PUBLISH TO STOREFRONT', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),

                  Card(
                    color: const Color(0xFF161624),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Form(
                        key: _discountFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Bulk Campaign Discount Manager', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orangeAccent)),
                            const SizedBox(height: 6),
                            const Text('Apply markdown prices on selected collections live instantly.', style: TextStyle(fontSize: 12, color: Colors.white60)),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _discountCategory,
                                    dropdownColor: const Color(0xFF161624),
                                    decoration: const InputDecoration(labelText: 'Target Category', labelStyle: TextStyle(color: Colors.white70)),
                                    items: _discountCategories.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
                                    onChanged: (val) => setState(() => _discountCategory = val!),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    controller: _discountController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Discount %', 
                                      hintText: 'e.g. 20',
                                      labelStyle: TextStyle(color: Colors.white70),
                                      suffixText: '%',
                                    ),
                                    validator: (v) {
                                      final parsed = int.tryParse(v ?? '');
                                      if (parsed == null || parsed < 0 || parsed > 100) {
                                        return 'Range 0-100';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orangeAccent,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              onPressed: _isApplyingDiscount ? null : _executeDiscountCampaign,
                              child: _isApplyingDiscount 
                                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                                  : const Text('APPLY DISCOUNT CAMPAIGN', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          Expanded(
            flex: 2,
            child: Container(
              margin: const EdgeInsets.only(top: 32, right: 24, bottom: 24),
              decoration: BoxDecoration(color: const Color(0xFF12121F), borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text('Live Stock List (${catalog.length} Items)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.builder(
                      itemCount: catalog.length,
                      itemBuilder: (context, idx) {
                        final item = catalog[idx];
                        final explicitlyOnSale = item.discountPercentage > 0;

                        return ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.network(item.imageUrl, width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: Colors.grey, width: 40, height: 40)),
                          ),
                          title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
                          subtitle: Row(
                            children: [
                              Text('${item.category.toUpperCase()} • \$${item.price.toStringAsFixed(2)}', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                              if (explicitlyOnSale) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                  decoration: BoxDecoration(color: Colors.orangeAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                                  child: Text('-${item.discountPercentage}%', style: const TextStyle(color: Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                                )
                              ]
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(item.team, style: const TextStyle(color: Colors.cyanAccent, fontSize: 12)),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                splashRadius: 20,
                                tooltip: 'Delete Item',
                                onPressed: () async {
                                  final cartProvider = Provider.of<CartProvider>(context, listen: false);
                                  bool deleted = await cartProvider.deleteProduct(item.id);
                                  
                                  if (!context.mounted) return;
                                  
                                  if (deleted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('"${item.name}" deleted successfully.'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Could not remove product from stock.'),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}