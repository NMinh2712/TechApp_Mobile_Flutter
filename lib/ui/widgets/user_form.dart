import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:project_prm/core/models/app_user.dart';
import 'package:project_prm/ui/utils/validators.dart';

/// Captures user input used for create and edit flows, including geolocation preview.
class UserForm extends StatefulWidget {
  const UserForm({super.key, required this.user, required this.onSave});

  final AppUser user;
  final ValueChanged<AppUser> onSave;

  @override
  State<UserForm> createState() => _UserFormState();
}

class _UserFormState extends State<UserForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _latController;
  late final TextEditingController _lonController;

  @override
  /// Initializes field controllers from the provided user.
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _emailController = TextEditingController(text: widget.user.email);
    _phoneController = TextEditingController(text: widget.user.phone);
    _latController = TextEditingController(
      text: widget.user.latitude.toString(),
    );
    _lonController = TextEditingController(
      text: widget.user.longitude.toString(),
    );
  }

  @override
  /// Releases controllers when the form is disposed.
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _latController.dispose();
    _lonController.dispose();
    super.dispose();
  }

  @override
  /// Builds the user form and map preview.
  Widget build(BuildContext context) {
    final double latitude = double.tryParse(_latController.text) ?? 10.7769;
    final double longitude = double.tryParse(_lonController.text) ?? 106.7009;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Name'),
            validator: (String? value) =>
                Validators.requiredField(value, label: 'Name'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(labelText: 'Email'),
            validator: Validators.email,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneController,
            decoration: const InputDecoration(labelText: 'Phone'),
            validator: (String? value) =>
                Validators.requiredField(value, label: 'Phone'),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  controller: _latController,
                  decoration: const InputDecoration(labelText: 'Latitude'),
                  validator: (String? value) =>
                      Validators.positiveDouble(value, label: 'Latitude'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _lonController,
                  decoration: const InputDecoration(labelText: 'Longitude'),
                  validator: (String? value) =>
                      Validators.positiveDouble(value, label: 'Longitude'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(latitude, longitude),
                  initialZoom: 11,
                ),
                children: <Widget>[
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'project_prm',
                  ),
                  MarkerLayer(
                    markers: <Marker>[
                      Marker(
                        point: LatLng(latitude, longitude),
                        width: 48,
                        height: 48,
                        child: const Icon(
                          Icons.location_pin,
                          size: 42,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              if (!_formKey.currentState!.validate()) {
                return;
              }
              widget.onSave(
                widget.user.copyWith(
                  name: _nameController.text.trim(),
                  email: _emailController.text.trim(),
                  phone: _phoneController.text.trim(),
                  latitude: double.parse(_latController.text.trim()),
                  longitude: double.parse(_lonController.text.trim()),
                  updatedAt: DateTime.now(),
                ),
              );
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save user'),
          ),
        ],
      ),
    );
  }
}
