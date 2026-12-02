import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../domain/models/order_model.dart';
import '../../data/order_repository.dart';
import '../../data/transport_api_service.dart';
import '../providers/transport_provider.dart';
import '../../../../core/widgets/rut_input_formatter.dart';
import '../../../../core/widgets/currency_input_formatter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../auth/presentation/pages/login_screen.dart';
import '../../../users/data/user_preferences.dart';

class NewOrderScreen extends ConsumerStatefulWidget {
  final VoidCallback onOrderCreated;
  final OrderModel? existingOrder;

  const NewOrderScreen({super.key, required this.onOrderCreated, this.existingOrder});

  @override
  ConsumerState<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends ConsumerState<NewOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = OrderRepository();

  // Controllers
  final _rutController = TextEditingController();
  final _nombreController = TextEditingController();
  final _apellidoController = TextEditingController();
  final _correoController = TextEditingController();
  final _telefonoController = TextEditingController();

  final _productoController = TextEditingController();
  final _cantidadController = TextEditingController();
  final _precioController = TextEditingController();

  String _metodoEntrega = 'Retiro en tienda';

  // Direccion
  final _calleController = TextEditingController();
  final _numeroController = TextEditingController();
  final _cpController = TextEditingController();
  final _comunaController = TextEditingController();

  // Transporte (HU10)
  final _pesoController = TextEditingController();
  Courier _courier = Courier.starken;

  int _montoTotal = 0;
  bool _hasUnsavedChanges = false;

  void _markDirty() {
    if (!_hasUnsavedChanges) setState(() => _hasUnsavedChanges = true);
  }

  @override
  void initState() {
    super.initState();
    _cantidadController.addListener(_calcularTotal);
    _precioController.addListener(_calcularTotal);

    for (final c in [
      _rutController, _nombreController, _apellidoController,
      _correoController, _telefonoController, _productoController,
      _cantidadController, _precioController,
      _calleController, _numeroController, _cpController, _comunaController,
      _pesoController,
    ]) {
      c.addListener(_markDirty);
    }

    if (widget.existingOrder != null) {
      final o = widget.existingOrder!;
      _rutController.text = o.rutCliente;
      final partesNombre = o.nombreCliente.split(' ');
      if (partesNombre.isNotEmpty) {
        _nombreController.text = partesNombre.first;
        if (partesNombre.length > 1) {
          _apellidoController.text = partesNombre.sublist(1).join(' ');
        }
      }
      _correoController.text = o.correo;
      _telefonoController.text = o.telefono;
      _productoController.text = o.nombreProducto;
      _cantidadController.text = o.cantidad.toString();
      _precioController.text = o.precioUnitario.toString();
      _metodoEntrega = o.metodoEntrega;
      
      if (_metodoEntrega == 'Despacho a domicilio') {
        final dir = o.direccion;
        if (dir.contains(', CP: ')) {
          final parts1 = dir.split(', CP: ');
          final parts2 = parts1[1].split(', ');
          _cpController.text = parts2[0];
          _comunaController.text = parts2[1];
          final calleNum = parts1[0].split(' ');
          if (calleNum.isNotEmpty) {
            _numeroController.text = calleNum.last;
            _calleController.text = calleNum.sublist(0, calleNum.length - 1).join(' ');
          }
        } else {
          _calleController.text = o.direccion;
        }
        _pesoController.text = o.pesoKg.toString();
      }
      _montoTotal = o.montoTotal;
    }
  }

  @override
  void dispose() {
    _rutController.dispose();
    _nombreController.dispose();
    _apellidoController.dispose();
    _correoController.dispose();
    _telefonoController.dispose();
    _productoController.dispose();
    _cantidadController.dispose();
    _precioController.dispose();
    _calleController.dispose();
    _numeroController.dispose();
    _cpController.dispose();
    _comunaController.dispose();
    _pesoController.dispose();
    super.dispose();
  }

  void _calcularTotal() {
    final qty = int.tryParse(_cantidadController.text) ?? 0;
    final cleanPrice = _precioController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final price = int.tryParse(cleanPrice) ?? 0;
    setState(() {
      _montoTotal = qty * price;
    });
  }

  void _registrarPedido() async {
    if (!_formKey.currentState!.validate()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Por favor, corrige los errores del formulario',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.black,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    String direccion = 'Retiro en tienda';
    double pesoKg = 0;
    int costoEnvio = 0;
    String? trackingId;

    // HU10: para despacho, solicitamos el número de seguimiento al courier a
    // través del estado global (fuente única de verdad). El notifier publica
    // los estados loading/success/error que la UI refleja en tiempo real.
    if (_metodoEntrega == 'Despacho a domicilio') {
      direccion =
          '${_calleController.text} ${_numeroController.text}, CP: ${_cpController.text}, ${_comunaController.text}';
      pesoKg = double.tryParse(_pesoController.text.replaceAll(',', '.')) ?? 0;

      if (widget.existingOrder == null || _calleController.text.isNotEmpty) {
        final tracking =
            await ref.read(transportProvider.notifier).solicitarTracking(
                  destino: '${_comunaController.text}, CP ${_cpController.text}',
                  pesoKg: pesoKg,
                  courier: _courier,
                );

        if (tracking == null) {
          final estado = ref.read(transportProvider);
          if (mounted && estado is TransportError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${_courier.nombre}: ${estado.message}',
                  style: const TextStyle(color: Colors.white),
                ),
                backgroundColor: Colors.red.shade700,
                duration: const Duration(seconds: 4),
              ),
            );
          }
          return;
        }

        trackingId = tracking.trackingId;
        costoEnvio = tracking.costoEnvio;
      } else {
        trackingId = widget.existingOrder?.trackingId;
        costoEnvio = widget.existingOrder?.costoEnvio ?? 0;
      }
    }

    final cleanPrice = _precioController.text.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    final nuevoPedido = OrderModel(
      id: widget.existingOrder?.id,
      rutCliente: _rutController.text,
      nombreCliente: '${_nombreController.text} ${_apellidoController.text}'
          .trim(),
      correo: _correoController.text,
      telefono: _telefonoController.text,
      direccion: direccion,
      fechaHora: widget.existingOrder?.fechaHora ?? DateTime.now(),
      metodoEntrega: _metodoEntrega,
      estado: widget.existingOrder?.estado ?? 'Pendiente',
      montoTotal: _montoTotal,
      costoEnvio: costoEnvio,
      notasInternas: widget.existingOrder?.notasInternas ?? '',
      pesoKg: pesoKg,
      trackingId: trackingId ?? widget.existingOrder?.trackingId,
      nombreProducto: _productoController.text,
      cantidad: int.parse(_cantidadController.text),
      precioUnitario: int.parse(cleanPrice),
      subtotal: _montoTotal,
      documentoBase64: widget.existingOrder?.documentoBase64,
    );

    if (widget.existingOrder != null) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirmar Edición'),
          content: const Text('¿Estás seguro de guardar las modificaciones a este pedido?'),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          actions: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFA35A33), foregroundColor: Colors.white),
                  child: const Text('Guardar Cambios'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: TextButton.styleFrom(foregroundColor: Colors.grey.shade700),
                  child: const Text('Cancelar'),
                ),
              ],
            )
          ],
        ),
      );
      if (confirm != true) return;
    }

    try {
      if (widget.existingOrder != null) {
        final prefs = UserPreferences();
        await _repo.updateOrderComplete(widget.existingOrder!, nuevoPedido, prefs.name);
      } else {
        await _repo.saveOrder(nuevoPedido);
      }
      ref.read(transportProvider.notifier).reset();

      _formKey.currentState!.reset();
      _rutController.clear();
      _nombreController.clear();
      _apellidoController.clear();
      _correoController.clear();
      _productoController.clear();
      _cantidadController.clear();
      _precioController.clear();
      _calleController.clear();
      _numeroController.clear();
      _cpController.clear();
      _comunaController.clear();
      _pesoController.clear();

      setState(() {
        _metodoEntrega = 'Retiro en tienda';
        _courier = Courier.starken;
        _montoTotal = 0;
      });

      if (mounted) {
        final isEditing = widget.existingOrder != null;
        final mensaje = isEditing 
            ? 'Pedido actualizado exitosamente'
            : (trackingId != null
                ? 'Pedido registrado. Seguimiento: $trackingId'
                : 'Pedido registrado exitosamente');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              mensaje,
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.black,
            duration: const Duration(seconds: 3),
          ),
        );
        
        if (isEditing) {
          Navigator.pop(context); // Close the edit screen
        }
      }

      widget.onOrderCreated();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al guardar el pedido: $e',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Estado global del transporte: la UI se reconstruye en tiempo real cuando
    // cambia (loading / success / error).
    final transportState = ref.watch(transportProvider);
    final isLoading = transportState is TransportLoading;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (!_hasUnsavedChanges) {
          Navigator.of(context).pop();
          return;
        }
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('¿Descartar cambios?'),
            content: const Text(
              'Tienes cambios sin guardar. Si sales ahora, se perderán.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Seguir editando'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Descartar'),
              ),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(widget.existingOrder != null ? 'Editar Pedido #${widget.existingOrder!.id}' : 'Nuevo Pedido'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar Sesión',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('1. Datos del Cliente'),
              TextFormField(
                controller: _rutController,
                // Usamos text para evitar que el teclado oculte letras como la K
                keyboardType: TextInputType.text,
                decoration: const InputDecoration(
                  labelText: 'RUT Cliente (ej: 12.345.678-9)',
                ),
                inputFormatters: [RutInputFormatter()],
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Requerido';
                  if (!RutInputFormatter.validateRut(value))
                    return 'RUT inválido';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _nombreController,
                      keyboardType: TextInputType.name,
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZÀ-ÿ\s]'))],
                      decoration: const InputDecoration(labelText: 'Nombre'),
                      validator: (value) {
                        if (value == null || value.trim().length < 3)
                          return 'Mínimo 3 caracteres';
                        if (!RegExp(r'^[a-zA-ZÀ-ÿ\s]+$').hasMatch(value)) {
                          return 'Solo se permiten letras';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _apellidoController,
                      keyboardType: TextInputType.name,
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZÀ-ÿ\s]'))],
                      decoration: const InputDecoration(labelText: 'Apellido'),
                      validator: (value) {
                        if (value == null || value.trim().length < 3)
                          return 'Mínimo 3 caracteres';
                        if (!RegExp(r'^[a-zA-ZÀ-ÿ\s]+$').hasMatch(value)) {
                          return 'Solo se permiten letras';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _correoController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  hintText: 'ej: ejemplo@correo.com',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Requerido';
                  if (!RegExp(
                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                  ).hasMatch(value))
                    return 'Formato inválido';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telefonoController,
                keyboardType: TextInputType.phone,
                maxLength: 9,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Teléfono (Opcional)',
                  hintText: 'ej: 912345678',
                  counterText: "",
                ),
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    if (value.length < 8) return 'Mínimo 8 dígitos';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              _buildSectionTitle('2. Detalle del Pedido'),
              TextFormField(
                controller: _productoController,
                maxLength: 150,
                decoration: const InputDecoration(
                  labelText: 'Producto/Servicio',
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cantidadController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Cantidad'),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Requerido';
                        final val = int.tryParse(value);
                        if (val == null || val <= 0) return 'Mayor a 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _precioController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [CurrencyInputFormatter()],
                      decoration: const InputDecoration(
                        labelText: 'Precio Unitario',
                        prefixText: '\$ ',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Requerido';
                        final cleanValue = value.replaceAll(
                          RegExp(r'[^0-9]'),
                          '',
                        );
                        final val = int.tryParse(cleanValue);
                        if (val == null || val <= 0) return 'Mayor a 0';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7E8E2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFA35A33).withOpacity(0.3),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Monto Total:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Color(0xFFA35A33),
                      ),
                    ),
                    Text(
                      '\$${NumberFormat('#,##0', 'es_CL').format(_montoTotal)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Color(0xFFA35A33),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildSectionTitle('3. Método de Entrega'),
              DropdownButtonFormField<String>(
                initialValue: _metodoEntrega,
                decoration: const InputDecoration(
                  labelText: 'Seleccione un método',
                ),
                items: ['Retiro en tienda', 'Despacho a domicilio'].map((
                  String val,
                ) {
                  return DropdownMenuItem(value: val, child: Text(val));
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _metodoEntrega = val);
                    ref.read(transportProvider.notifier).reset();
                    if (val == 'Retiro en tienda') {
                      _calleController.clear();
                      _numeroController.clear();
                      _cpController.clear();
                      _comunaController.clear();
                      _pesoController.clear();
                    }
                  }
                },
              ),
              if (_metodoEntrega == 'Despacho a domicilio') ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _calleController,
                  keyboardType: TextInputType.name,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZÀ-ÿ\s]'))],
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la calle',
                    hintText: 'ej: Arturo Prat',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return 'Requerido';
                    if (!RegExp(r'^[a-zA-ZÀ-ÿ\s]+$').hasMatch(value)) return 'Solo letras';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _numeroController,
                        keyboardType: TextInputType.text,
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\-\s]'))],
                        decoration: const InputDecoration(
                          labelText: 'N°, Depto y/o Block',
                          hintText: 'ej: 119A',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty ? 'Requerido' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _cpController,
                        keyboardType: TextInputType.number,
                        maxLength: 7,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ], // Bloquea letras
                        decoration: const InputDecoration(
                          labelText: 'Código postal',
                          hintText: 'ej: 7750000',
                          counterText: "",
                        ),
                        validator: (value) =>
                            value == null || value.isEmpty ? 'Requerido' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _comunaController,
                  keyboardType: TextInputType.name,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZÀ-ÿ\s]'))],
                  decoration: const InputDecoration(
                    labelText: 'Comuna',
                    hintText: 'ej: Santiago',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return 'Requerido';
                    if (!RegExp(r'^[a-zA-ZÀ-ÿ\s]+$').hasMatch(value)) {
                      return 'Solo se permiten letras';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                _buildSectionTitle('4. Envío (Courier)'),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<Courier>(
                        initialValue: _courier,
                        decoration: const InputDecoration(labelText: 'Courier'),
                        items: Courier.values
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(c.nombre),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _courier = val);
                            ref.read(transportProvider.notifier).reset();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _pesoController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9.,]'),
                          ),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Peso',
                          suffixText: 'kg',
                          hintText: 'ej: 2.5',
                        ),
                        validator: (value) {
                          if (_metodoEntrega != 'Despacho a domicilio') {
                            return null;
                          }
                          if (value == null || value.trim().isEmpty) {
                            return 'Requerido';
                          }
                          final peso = double.tryParse(
                            value.replaceAll(',', '.'),
                          );
                          if (peso == null || peso <= 0) return 'Mayor a 0';
                          if (peso > TransportApiService.maxPesoKg) {
                            return 'Máx ${TransportApiService.maxPesoKg.toStringAsFixed(0)} kg';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Se solicitará el número de seguimiento a ${_courier.nombre} al registrar el pedido.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                _buildTransportStatus(transportState),
              ],
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: isLoading ? null : _registrarPedido,
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(widget.existingOrder != null ? 'Guardar Cambios' : 'Registrar Pedido'),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      ), // Scaffold
    ); // PopScope
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFFA35A33),
        ),
      ),
    );
  }

  // Banner que refleja en tiempo real el estado global del transporte (HU10).
  Widget _buildTransportStatus(TransportState state) {
    final currency = NumberFormat('#,##0', 'es_CL');

    Widget box({
      required Color color,
      required IconData icon,
      Widget? leading,
      required Widget child,
    }) {
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(
          children: [
            leading ?? Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(child: child),
          ],
        ),
      );
    }

    switch (state) {
      case TransportInitial():
        return const SizedBox.shrink();
      case TransportLoading(:final courier):
        return box(
          color: const Color(0xFFA35A33),
          icon: Icons.local_shipping_outlined,
          leading: const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          child: Text('Contactando a ${courier.nombre}...'),
        );
      case TransportSuccess(:final result):
        return box(
          color: Colors.green.shade700,
          icon: Icons.check_circle_outline,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Seguimiento ${result.courier.nombre}: ${result.trackingId}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text('Costo de envío: \$${currency.format(result.costoEnvio)}'),
            ],
          ),
        );
      case TransportError(:final message):
        return box(
          color: Colors.red.shade700,
          icon: Icons.error_outline,
          child: Text(message),
        );
    }
  }
}
