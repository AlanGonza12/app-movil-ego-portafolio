class ClientModel {
  final String rut;
  final String name;
  final String email;
  final String phone;
  final String address;

  ClientModel({
    required this.rut,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
  });

  Map<String, dynamic> toMap() {
    return {
      'rut': rut,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
    };
  }

  factory ClientModel.fromMap(Map<String, dynamic> map) {
    return ClientModel(
      rut: map['rut'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      address: map['address'] ?? '',
    );
  }
}
