import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';

class AdminProductsScreen extends StatelessWidget {
  const AdminProductsScreen({super.key});

  Future<void> _openProductDialog(
    BuildContext context, {
    Product? product,
  }) async {
    final name = TextEditingController(text: product?.name ?? '');
    final unit = TextEditingController(text: product?.unit ?? 'kg');
    final stock = TextEditingController(
      text: product?.stockQty.toString() ?? '0',
    );
    final formKey = GlobalKey<FormState>();

    final state = context.read<AppState>();

    final res = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(product == null ? 'Add Product' : 'Edit Product'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Product name',
                    ),
                    validator:
                        (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: unit,
                    decoration: const InputDecoration(
                      labelText: 'Unit (e.g., kg, bag)',
                    ),
                    validator:
                        (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: stock,
                    decoration: const InputDecoration(
                      labelText: 'Wholesale stock quantity',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null) return 'Enter a number';
                      if (n < 0) return 'Must be >= 0';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final ok = formKey.currentState?.validate() ?? false;
                if (!ok) return;

                final stockQty = int.parse(stock.text.trim());
                if (product == null) {
                  await state.addProduct(
                    name: name.text,
                    unit: unit.text,
                    stockQty: stockQty,
                  );
                } else {
                  await state.updateProduct(
                    productId: product.id,
                    name: name.text,
                    unit: unit.text,
                    stockQty: stockQty,
                  );
                }

                if (context.mounted) Navigator.pop(context, true);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    name.dispose();
    unit.dispose();
    stock.dispose();

    if (res != true || !context.mounted) return;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final products = state.products;

        return Scaffold(
          body: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final p = products[i];
              final reserved = state.reservedQtyForProduct(p.id);
              final delivered = state.deliveredQtyForProduct(p.id);
              return Card(
                child: ListTile(
                  title: Text(p.name),
                  subtitle: Text(
                    'Wholesale: ${p.stockQty} ${p.unit}  •  Ongoing: $reserved ${p.unit}  •  Delivered: $delivered ${p.unit}',
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        onPressed:
                            () => _openProductDialog(context, product: p),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        onPressed: () async {
                          final msg = await state.deleteProduct(p.id);
                          if (msg != null && context.mounted) {
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(msg)));
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openProductDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Add Product'),
          ),
        );
      },
    );
  }
}
