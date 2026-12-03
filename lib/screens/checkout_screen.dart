import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../services/firestore_service.dart';
import '../widgets/loading_dialog.dart';

class CheckoutScreen extends StatefulWidget {
  final String? deliveryAddress;

  const CheckoutScreen({super.key, this.deliveryAddress});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _addressController = TextEditingController();

  // Método de pago seleccionado ('Efectivo' o 'Tarjeta')
  String _selectedPaymentMethod = 'Efectivo';

  @override
  void initState() {
    super.initState();
    if (widget.deliveryAddress != null) {
      _addressController.text = widget.deliveryAddress!;
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _confirmPayment(CartProvider cart) async {
    final address = _addressController.text.trim();
    if (address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor ingresa una dirección de entrega'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes iniciar sesión para realizar un pedido'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const LoadingDialog(message: 'Procesando pedido...'),
    );

    try {
      final orderItems = cart.items.values.map((item) {
        return {
          'id': item.id,
          'name': item.name,
          'price': item.price,
          'quantity': item.quantity,
        };
      }).toList();

      await _firestoreService
          .createOrder(
            userId: user.uid,
            items: orderItems,
            total: cart.totalAmount,
            address: address,
            paymentMethod: _selectedPaymentMethod,
          )
          .timeout(const Duration(seconds: 8));

      if (!mounted) return;
      Navigator.of(context).pop(); // Cierra LoadingDialog

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '¡Pedido realizado con éxito! Pago con $_selectedPaymentMethod',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).popUntil((route) => route.isFirst);
    } on TimeoutException {
      if (!mounted) return;
      Navigator.of(context).pop(); // Cierra LoadingDialog
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La conexión con Firestore tardó demasiado. Revisa tu red o reglas de Firestore.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Cierra LoadingDialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al procesar el pedido: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirmar Pago'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dirección de entrega
            const Text(
              'Dirección de entrega',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _addressController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Calle, número, colonia y referencias',
                prefixIcon: const Icon(Icons.location_on, color: Colors.green),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Selección de tipo de pago
            const Text(
              'Método de pago',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                children: [
                  InkWell(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    onTap: () {
                      setState(() {
                        _selectedPaymentMethod = 'Efectivo';
                      });
                    },
                    child: ListTile(
                      leading: const Icon(
                        Icons.payments_outlined,
                        color: Colors.green,
                      ),
                      title: const Text(
                        'Efectivo',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Pago en efectivo al recibir'),
                      trailing: Icon(
                        _selectedPaymentMethod == 'Efectivo'
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: Colors.green,
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  InkWell(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(12),
                    ),
                    onTap: () {
                      setState(() {
                        _selectedPaymentMethod = 'Tarjeta';
                      });
                    },
                    child: ListTile(
                      leading: const Icon(
                        Icons.credit_card,
                        color: Colors.green,
                      ),
                      title: const Text(
                        'Tarjeta',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Tarjeta de débito o crédito'),
                      trailing: Icon(
                        _selectedPaymentMethod == 'Tarjeta'
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Resumen del pedido
            const Text(
              'Resumen del pedido',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Método seleccionado:'),
                      Text(
                        _selectedPaymentMethod,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total a pagar:',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '\$${cart.totalAmount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Botón de Pagar
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: cart.items.isEmpty
                    ? null
                    : () => _confirmPayment(cart),
                icon: Icon(
                  _selectedPaymentMethod == 'Tarjeta'
                      ? Icons.credit_card
                      : Icons.payments_outlined,
                ),
                label: Text(
                  'Pagar con $_selectedPaymentMethod (\$${cart.totalAmount.toStringAsFixed(2)})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}