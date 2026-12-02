import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class OrderFilterSheet extends StatefulWidget {
  final Function(DateTimeRange?, String?, int?, int?) onFilterApplied;
  final DateTimeRange? initialDateRange;
  final String? initialStatus;
  final int? initialMinMonto;
  final int? initialMaxMonto;

  const OrderFilterSheet({
    super.key,
    required this.onFilterApplied,
    this.initialDateRange,
    this.initialStatus,
    this.initialMinMonto,
    this.initialMaxMonto,
  });

  @override
  State<OrderFilterSheet> createState() => _OrderFilterSheetState();
}

class _OrderFilterSheetState extends State<OrderFilterSheet> {
  DateTimeRange? _selectedDateRange;
  String? _selectedStatus;
  final TextEditingController _minMontoController = TextEditingController();
  final TextEditingController _maxMontoController = TextEditingController();
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedDateRange = widget.initialDateRange;
    _selectedStatus = widget.initialStatus;
    if (widget.initialMinMonto != null) {
      _minMontoController.text = widget.initialMinMonto.toString();
    }
    if (widget.initialMaxMonto != null) {
      _maxMontoController.text = widget.initialMaxMonto.toString();
    }
  }

  @override
  void dispose() {
    _minMontoController.dispose();
    _maxMontoController.dispose();
    super.dispose();
  }

  final List<String> _statuses = [
    'Todos',
    'Pendiente',
    'En preparación',
    'Listo para entrega',
    'Enviado',
    'Entregado',
    'Cerrado',
    'Cancelado',
  ];

  Future<void> _pickDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFA35A33),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Búsqueda Avanzada',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              //Selector de Rango de Fechas
              OutlinedButton.icon(
                onPressed: _pickDateRange,
                icon: const Icon(Icons.date_range),
                label: Text(
                  _selectedDateRange == null
                      ? 'Seleccionar Rango de Fechas'
                      : '${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month}/${_selectedDateRange!.start.year} - ${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}/${_selectedDateRange!.end.year}',
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  alignment: Alignment.centerLeft,
                ),
              ),
              const SizedBox(height: 16),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Campos de Monto Mínimo y Máximo
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _minMontoController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Monto Mínimo',
                        prefixText: '\$ ',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _maxMontoController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Monto Máximo',
                        prefixText: '\$ ',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              //Menú Desplegable Material 3
              DropdownMenu<String>(
                initialSelection: _selectedStatus ?? _statuses.first,
                label: const Text('Estado del Pedido'),
                expandedInsets: EdgeInsets.zero,
                leadingIcon: const Icon(Icons.label_outline),
                onSelected: (String? value) {
                  setState(() {
                    _selectedStatus = value == 'Todos' ? null : value;
                  });
                },
                dropdownMenuEntries: _statuses.map<DropdownMenuEntry<String>>((
                  String value,
                ) {
                  return DropdownMenuEntry<String>(value: value, label: value);
                }).toList(),
              ),
              const SizedBox(height: 32),

              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFA35A33),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: const Icon(Icons.search),
                label: const Text(
                  'Aplicar Filtros',
                  style: TextStyle(fontSize: 16),
                ),
                onPressed: () {
                  int? minMonto = int.tryParse(
                    _minMontoController.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  );
                  int? maxMonto = int.tryParse(
                    _maxMontoController.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  );
                  
                  if (minMonto != null && maxMonto != null && minMonto > maxMonto) {
                    setState(() {
                      _errorMessage = 'El monto mínimo no puede superar al máximo';
                    });
                    return;
                  }
                  
                  setState(() {
                    _errorMessage = null;
                  });

                  widget.onFilterApplied(
                    _selectedDateRange,
                    _selectedStatus,
                    minMonto,
                    maxMonto,
                  );
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey.shade100,
                  foregroundColor: Colors.grey.shade800,
                  elevation: 2, // Le da volumen
                  shadowColor: Colors.black26,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                    side: BorderSide(color: Colors.grey.shade300, width: 1),
                  ),
                ).copyWith(
                  // Cambio de color notorio al presionarlo
                  overlayColor: MaterialStateProperty.resolveWith<Color?>(
                    (Set<MaterialState> states) {
                      if (states.contains(MaterialState.pressed)) {
                        return Colors.grey.shade300; 
                      }
                      return null;
                    },
                  ),
                  // Reduce la elevación al presionar (efecto hundimiento)
                  elevation: MaterialStateProperty.resolveWith<double>(
                    (Set<MaterialState> states) {
                      if (states.contains(MaterialState.pressed)) {
                        return 0; // Se hunde al tocarlo
                      }
                      return 2; // Volumen normal
                    },
                  ),
                ),
                icon: const Icon(Icons.clear_all),
                label: const Text(
                  'Limpiar Filtros',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  // Limpia y resetea los estados pasando valores nulos
                  widget.onFilterApplied(null, null, null, null);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
