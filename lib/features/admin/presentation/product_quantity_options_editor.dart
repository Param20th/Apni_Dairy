import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class ProductQuantityDraft {
  ProductQuantityDraft({
    this.id,
    required String quantity,
    required this.unit,
    required String price,
    required String mrp,
    required String stock,
    required String lowStockThreshold,
    required this.isDefault,
    required this.isAvailable,
  }) : quantity = TextEditingController(text: quantity),
       price = TextEditingController(text: price),
       mrp = TextEditingController(text: mrp),
       stock = TextEditingController(text: stock),
       lowStockThreshold = TextEditingController(text: lowStockThreshold);

  final String? id;
  final TextEditingController quantity;
  String unit;
  final TextEditingController price;
  final TextEditingController mrp;
  final TextEditingController stock;
  final TextEditingController lowStockThreshold;
  bool isDefault;
  bool isAvailable;

  factory ProductQuantityDraft.empty({required bool isDefault}) =>
      ProductQuantityDraft(
        quantity: '1',
        unit: 'L',
        price: '',
        mrp: '',
        stock: '0',
        lowStockThreshold: '0',
        isDefault: isDefault,
        isAvailable: false,
      );

  factory ProductQuantityDraft.fromVariant(Map<String, dynamic> variant) {
    final inventoryValue = variant['inventory'];
    final inventory = inventoryValue is Map
        ? Map<String, dynamic>.from(inventoryValue)
        : inventoryValue is List && inventoryValue.isNotEmpty
        ? Map<String, dynamic>.from(inventoryValue.first as Map)
        : const <String, dynamic>{};
    final display = displayQuantity(
      variant['pack_size'] as num? ?? 1,
      '${variant['unit'] ?? 'piece'}',
    );
    final availability = '${inventory['availability'] ?? 'unavailable'}';
    return ProductQuantityDraft(
      id: '${variant['id']}',
      quantity: _number(display.$1),
      unit: display.$2,
      price: _number(variant['selling_price'] as num? ?? 0),
      mrp: _number(variant['mrp'] as num? ?? 0),
      stock: _number(inventory['quantity'] as num? ?? 0),
      lowStockThreshold: _number(inventory['low_stock_threshold'] as num? ?? 0),
      isDefault: variant['is_default'] == true,
      isAvailable:
          (inventory['quantity'] as num? ?? 0) > 0 &&
          !const {
            'unavailable',
            'temporarily_unavailable',
          }.contains(availability),
    );
  }

  Map<String, dynamic> toPayload() => {
    if (id != null) 'id': id,
    'quantity_value': num.parse(quantity.text.trim()),
    'unit': unit,
    'price': num.parse(price.text.trim()),
    'mrp': num.tryParse(mrp.text.trim()) ?? num.parse(price.text.trim()),
    'stock': num.parse(stock.text.trim()),
    'low_stock_threshold': num.tryParse(lowStockThreshold.text.trim()) ?? 0,
    'is_default': isDefault,
    'is_available': isAvailable,
    'is_active': true,
  };

  String get normalizedKey {
    final value = num.tryParse(quantity.text.trim());
    if (value == null) return '';
    return switch (unit) {
      'L' => 'millilitre:${value * 1000}',
      'ml' => 'millilitre:$value',
      'kg' => 'gram:${value * 1000}',
      'g' => 'gram:$value',
      _ => '${unit.toLowerCase()}:$value',
    };
  }

  void dispose() {
    quantity.dispose();
    price.dispose();
    mrp.dispose();
    stock.dispose();
    lowStockThreshold.dispose();
  }

  static (num, String) displayQuantity(num quantity, String unit) {
    final normalized = unit.toLowerCase();
    if (const {'millilitre', 'milliliter', 'ml'}.contains(normalized) &&
        quantity >= 1000 &&
        quantity % 1000 == 0) {
      return (quantity / 1000, 'L');
    }
    if (const {'litre', 'liter', 'l'}.contains(normalized)) {
      return (quantity, 'L');
    }
    if (const {'gram', 'g'}.contains(normalized) &&
        quantity >= 1000 &&
        quantity % 1000 == 0) {
      return (quantity / 1000, 'kg');
    }
    if (const {'kilogram', 'kg'}.contains(normalized)) {
      return (quantity, 'kg');
    }
    if (normalized == 'gram') return (quantity, 'g');
    if (normalized == 'millilitre' || normalized == 'milliliter') {
      return (quantity, 'ml');
    }
    if (normalized == 'piece') return (quantity, 'piece');
    return (quantity, unit);
  }

  static String _number(num value) => value % 1 == 0
      ? value.toInt().toString()
      : value
            .toStringAsFixed(2)
            .replaceFirst(RegExp(r'0+$'), '')
            .replaceFirst(RegExp(r'\.$'), '');
}

class ProductQuantityOptionsEditor extends StatefulWidget {
  const ProductQuantityOptionsEditor({required this.options, super.key});

  final List<ProductQuantityDraft> options;

  static String? validate(List<ProductQuantityDraft> options) {
    if (options.isEmpty) return 'Add at least one quantity option.';
    if (options.where((option) => option.isDefault).length != 1) {
      return 'Select exactly one default quantity option.';
    }
    final keys = <String>{};
    for (final option in options) {
      final quantity = num.tryParse(option.quantity.text.trim());
      final price = num.tryParse(option.price.text.trim());
      final mrp = option.mrp.text.trim().isEmpty
          ? price
          : num.tryParse(option.mrp.text.trim());
      final stock = num.tryParse(option.stock.text.trim());
      final threshold = num.tryParse(option.lowStockThreshold.text.trim());
      if (quantity == null || quantity <= 0) {
        return 'Every quantity must be greater than zero.';
      }
      if (option.unit.trim().isEmpty) return 'Every option needs a unit.';
      if (price == null || price < 0) return 'Prices cannot be negative.';
      if (mrp == null || mrp < price) {
        return 'MRP must be equal to or higher than its selling price.';
      }
      if (stock == null || stock < 0) return 'Stock cannot be negative.';
      if (threshold == null || threshold < 0) {
        return 'Low-stock thresholds cannot be negative.';
      }
      if (!keys.add(option.normalizedKey)) {
        return 'Duplicate quantity options are not allowed.';
      }
    }
    return null;
  }

  @override
  State<ProductQuantityOptionsEditor> createState() =>
      _ProductQuantityOptionsEditorState();
}

class _ProductQuantityOptionsEditorState
    extends State<ProductQuantityOptionsEditor> {
  void _add() {
    setState(() {
      widget.options.add(
        ProductQuantityDraft.empty(isDefault: widget.options.isEmpty),
      );
    });
  }

  void _remove(int index) {
    if (widget.options.length == 1) return;
    setState(() {
      final removed = widget.options.removeAt(index);
      if (removed.isDefault) widget.options.first.isDefault = true;
      removed.dispose();
    });
  }

  void _move(int index, int offset) {
    final target = index + offset;
    if (target < 0 || target >= widget.options.length) return;
    setState(() {
      final option = widget.options.removeAt(index);
      widget.options.insert(target, option);
    });
  }

  void _setDefault(int index) {
    setState(() {
      for (var i = 0; i < widget.options.length; i++) {
        widget.options[i].isDefault = i == index;
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: AppSpacing.md),
      Text('Quantity Options', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: AppSpacing.xs),
      const Text(
        'Customers choose a pack size and then select how many packs they need.',
        style: TextStyle(color: AppColors.mutedText),
      ),
      const SizedBox(height: AppSpacing.sm),
      for (var index = 0; index < widget.options.length; index++)
        _OptionCard(
          key: ObjectKey(widget.options[index]),
          option: widget.options[index],
          index: index,
          count: widget.options.length,
          onDefault: () => _setDefault(index),
          onRemove: () => _remove(index),
          onMoveUp: () => _move(index, -1),
          onMoveDown: () => _move(index, 1),
          onChanged: () => setState(() {}),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: const Text('Add Quantity Option'),
        ),
      ),
    ],
  );
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.option,
    required this.index,
    required this.count,
    required this.onDefault,
    required this.onRemove,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onChanged,
    super.key,
  });

  final ProductQuantityDraft option;
  final int index;
  final int count;
  final VoidCallback onDefault;
  final VoidCallback onRemove;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  option.isDefault
                      ? 'Option ${index + 1} • Default'
                      : 'Option ${index + 1}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                onPressed: index == 0 ? null : onMoveUp,
                tooltip: 'Move up',
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                onPressed: index == count - 1 ? null : onMoveDown,
                tooltip: 'Move down',
                icon: const Icon(Icons.arrow_downward),
              ),
              IconButton(
                onPressed: count == 1 ? null : onRemove,
                tooltip: 'Remove quantity option',
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth >= 560
                  ? (constraints.maxWidth - AppSpacing.sm * 2) / 3
                  : constraints.maxWidth;
              return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  SizedBox(
                    width: width,
                    child: TextField(
                      controller: option.quantity,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Quantity *',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: DropdownButtonFormField<String>(
                      initialValue:
                          const {
                            'ml',
                            'L',
                            'g',
                            'kg',
                            'piece',
                            'pack',
                          }.contains(option.unit)
                          ? option.unit
                          : 'piece',
                      items: const ['ml', 'L', 'g', 'kg', 'piece', 'pack']
                          .map(
                            (unit) => DropdownMenuItem(
                              value: unit,
                              child: Text(unit),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        option.unit = value;
                        onChanged();
                      },
                      decoration: const InputDecoration(labelText: 'Unit *'),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: TextField(
                      controller: option.price,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Selling price ₹ *',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: TextField(
                      controller: option.mrp,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'MRP ₹'),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: TextField(
                      controller: option.stock,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Packs in stock *',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: TextField(
                      controller: option.lowStockThreshold,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Low-stock threshold *',
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: option.isDefault,
                  onChanged: (_) => onDefault(),
                  title: const Text('Default option'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
              Expanded(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: option.isAvailable,
                  onChanged: (value) {
                    option.isAvailable = value;
                    onChanged();
                  },
                  title: Text(option.isAvailable ? 'In Stock' : 'Out of Stock'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
