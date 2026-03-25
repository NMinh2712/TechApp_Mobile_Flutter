import 'package:flutter/material.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/core/models/order_record.dart';
import 'package:project_prm/core/models/product.dart';
import 'package:project_prm/ui/utils/validators.dart';

/// Captures order input used for create and edit flows.
class OrderForm extends StatefulWidget {
  const OrderForm({
    super.key,
    required this.order,
    required this.users,
    required this.products,
    required this.onSave,
  });

  final OrderRecord order;
  final List<AppUser> users;
  final List<Product> products;
  final ValueChanged<OrderRecord> onSave;

  @override
  State<OrderForm> createState() => _OrderFormState();
}

class _OrderFormState extends State<OrderForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late String _selectedUserId;
  late String _selectedProductId;
  late OrderStatus _status;
  late final TextEditingController _quantityController;

  @override
  /// Initializes local field state from the order model.
  void initState() {
    super.initState();
    _selectedUserId = widget.order.userId.isEmpty && widget.users.isNotEmpty
        ? widget.users.first.id
        : widget.order.userId;
    _selectedProductId =
        widget.order.productId.isEmpty && widget.products.isNotEmpty
        ? widget.products.first.id
        : widget.order.productId;
    _status = widget.order.status;
    _quantityController = TextEditingController(
      text: widget.order.quantity == 0 ? '1' : widget.order.quantity.toString(),
    );
  }

  @override
  /// Releases the quantity controller when the form is disposed.
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  @override
  /// Builds the order form inputs and submit action.
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          DropdownButtonFormField<String>(
            initialValue: _selectedUserId.isEmpty ? null : _selectedUserId,
            items: widget.users.map((AppUser user) {
              return DropdownMenuItem<String>(
                value: user.id,
                child: Text('${user.name} (${user.email})'),
              );
            }).toList(),
            onChanged: (String? value) =>
                setState(() => _selectedUserId = value ?? ''),
            decoration: const InputDecoration(labelText: 'Customer'),
            validator: (String? value) =>
                Validators.requiredField(value, label: 'Customer'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedProductId.isEmpty
                ? null
                : _selectedProductId,
            items: widget.products.map((Product product) {
              return DropdownMenuItem<String>(
                value: product.id,
                child: Text('${product.name} (${product.stock} in stock)'),
              );
            }).toList(),
            onChanged: (String? value) =>
                setState(() => _selectedProductId = value ?? ''),
            decoration: const InputDecoration(labelText: 'Product'),
            validator: (String? value) =>
                Validators.requiredField(value, label: 'Product'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _quantityController,
            decoration: const InputDecoration(labelText: 'Quantity'),
            validator: (String? value) =>
                Validators.nonNegativeInt(value, label: 'Quantity'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<OrderStatus>(
            initialValue: _status,
            items: OrderStatus.values.map((OrderStatus status) {
              return DropdownMenuItem<OrderStatus>(
                value: status,
                child: Text(status.name),
              );
            }).toList(),
            onChanged: (OrderStatus? value) =>
                setState(() => _status = value ?? OrderStatus.pending),
            decoration: const InputDecoration(labelText: 'Status'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              if (!_formKey.currentState!.validate()) {
                return;
              }
              widget.onSave(
                widget.order.copyWith(
                  userId: _selectedUserId,
                  productId: _selectedProductId,
                  quantity: int.parse(_quantityController.text.trim()),
                  status: _status,
                  updatedAt: DateTime.now(),
                ),
              );
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save order'),
          ),
        ],
      ),
    );
  }
}
