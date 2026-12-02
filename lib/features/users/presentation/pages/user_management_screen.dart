import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import '../../domain/models/user_model.dart';
import '../../../../core/widgets/rut_input_formatter.dart';
import 'package:intl/intl.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  void _showUserModal({UserModel? user}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _UserFormModal(
        existingUser: user,
        firestore: _firestore,
      ),
    );
  }

  void _toggleUserStatus(UserModel user) async {
    final newStatus = !user.activo;
    final actionName = newStatus ? 'activar' : 'desactivar';
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${newStatus ? 'Activar' : 'Desactivar'} Usuario'),
        content: Text('¿Estás seguro de $actionName a ${user.nombre ?? user.email}?'),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: newStatus ? Colors.green : Colors.red, 
                  foregroundColor: Colors.white,
                ),
                child: Text(newStatus ? 'Activar' : 'Desactivar'),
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

    if (confirm == true) {
      await _firestore.collection('usuarios').doc(user.email).update({'activo': newStatus});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Usuario ${newStatus ? 'activado' : 'desactivado'} exitosamente')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7E8E2),
      appBar: AppBar(
        title: const Text('Gestión de Usuarios', style: TextStyle(color: Color(0xFFA35A33))),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Color(0xFFA35A33)),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            tooltip: 'Registrar Nuevo Trabajador',
            onPressed: () => _showUserModal(),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('usuarios').orderBy('fecha_creacion', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No hay usuarios registrados.'));
          }

          final users = snapshot.data!.docs.map((doc) => UserModel.fromMap(doc.data() as Map<String, dynamic>)).toList();

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final isInactive = !user.activo;

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                color: isInactive ? Colors.grey.shade200 : Colors.white,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    backgroundColor: user.rol == 'Admin' ? const Color(0xFFA35A33) : Colors.blueGrey,
                    child: Icon(
                      user.rol == 'Admin' ? Icons.admin_panel_settings : Icons.person,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(
                    user.nombre != null ? '${user.nombre} ${user.apellido}' : user.email,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isInactive ? TextDecoration.lineThrough : null,
                      color: isInactive ? Colors.grey : Colors.black87,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(user.email, style: const TextStyle(fontSize: 13)),
                      Text('Rol: ${user.rol}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      if (isInactive) 
                        const Text('DESACTIVADO', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') _showUserModal(user: user);
                      if (value == 'toggle') _toggleUserStatus(user);
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                      const PopupMenuItem<String>(
                        value: 'edit',
                        child: ListTile(
                          leading: Icon(Icons.edit, color: Colors.blue),
                          title: Text('Editar'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'toggle',
                        child: ListTile(
                          leading: Icon(isInactive ? Icons.check_circle : Icons.block, color: isInactive ? Colors.green : Colors.red),
                          title: Text(isInactive ? 'Activar' : 'Desactivar'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showUserModal(),
        backgroundColor: const Color(0xFFA35A33),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo Trabajador'),
      ),
    );
  }
}

class _UserFormModal extends StatefulWidget {
  final UserModel? existingUser;
  final FirebaseFirestore firestore;

  const _UserFormModal({this.existingUser, required this.firestore});

  @override
  State<_UserFormModal> createState() => _UserFormModalState();
}

class _UserFormModalState extends State<_UserFormModal> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _nombreController = TextEditingController();
  final _apellidoController = TextEditingController();
  final _rutController = TextEditingController();
  final _telefonoController = TextEditingController();
  
  String _rol = 'Trabajador';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingUser != null) {
      final u = widget.existingUser!;
      _emailController.text = u.email;
      _nombreController.text = u.nombre ?? '';
      _apellidoController.text = u.apellido ?? '';
      _rutController.text = u.rut ?? '';
      _telefonoController.text = u.telefono ?? '';
      _rol = u.rol;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nombreController.dispose();
    _apellidoController.dispose();
    _rutController.dispose();
    _telefonoController.dispose();
    super.dispose();
  }

  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final email = _emailController.text.trim().toLowerCase();
    
    try {
      // Si es un nuevo usuario, verificar duplicados en frontend (RF6)
      if (widget.existingUser == null) {
        final doc = await widget.firestore.collection('usuarios').doc(email).get();
        if (doc.exists) {
          throw Exception('El correo ingresado ya está registrado.');
        }
      }

      final Map<String, dynamic> userData = {
        'email': email,
        'nombre': _nombreController.text.trim(),
        'apellido': _apellidoController.text.trim(),
        'rut': _rutController.text.trim(),
        'telefono': _telefonoController.text.trim(),
        'rol': _rol,
      };

      if (widget.existingUser == null) {
        userData['activo'] = true;
        userData['fecha_creacion'] = FieldValue.serverTimestamp();
      }

      await widget.firestore.collection('usuarios').doc(email).set(userData, SetOptions(merge: true));

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.existingUser == null ? 'Usuario pre-autorizado exitosamente' : 'Usuario actualizado exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, bottomInset + 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existingUser == null ? 'Registrar Trabajador' : 'Editar Trabajador',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFA35A33)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                widget.existingUser == null 
                  ? 'Agrega los datos para autorizar a un trabajador a crear su cuenta.' 
                  : 'Modifica los datos del trabajador.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _nombreController,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZÀ-ÿ\s]'))],
                      validator: (value) => value == null || value.trim().length < 2 ? 'Requerido' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _apellidoController,
                      decoration: const InputDecoration(labelText: 'Apellido'),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZÀ-ÿ\s]'))],
                      validator: (value) => value == null || value.trim().length < 2 ? 'Requerido' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _rutController,
                decoration: const InputDecoration(labelText: 'RUT'),
                inputFormatters: [RutInputFormatter()],
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Requerido';
                  if (!RutInputFormatter.validateRut(value)) return 'RUT inválido';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                enabled: widget.existingUser == null, // No se puede cambiar el correo en edición porque es el ID
                decoration: const InputDecoration(labelText: 'Correo Electrónico', hintText: 'ejemplo@ego.cl'),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Requerido';
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) return 'Formato inválido';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telefonoController,
                decoration: const InputDecoration(labelText: 'Teléfono', prefixText: '+56 '),
                keyboardType: TextInputType.phone,
                maxLength: 9,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Requerido';
                  if (value.length < 8) return 'Mínimo 8 dígitos';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _rol,
                decoration: const InputDecoration(labelText: 'Rol del Sistema'),
                items: const [
                  DropdownMenuItem(value: 'Trabajador', child: Text('Trabajador (Operativo)')),
                  DropdownMenuItem(value: 'Admin', child: Text('Administrador (Acceso Total)')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _rol = val);
                },
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _saveUser,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFA35A33),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(widget.existingUser == null ? 'Autorizar Trabajador' : 'Guardar Cambios'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
