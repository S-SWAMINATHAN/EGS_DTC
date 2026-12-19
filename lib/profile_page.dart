import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'db_helper.dart';
import 'widgets/app_select.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.onPreferencesChanged,
    required this.onLogout,
  });

  final void Function(String currency, String theme) onPreferencesChanged;
  final Future<void> Function() onLogout;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<Map<String, dynamic>> _profileFuture;
  final ImagePicker _picker = ImagePicker();
  Map<String, dynamic>? _profile;
  TextEditingController? _name;
  TextEditingController? _email;
  TextEditingController? _phone;
  String _currency = 'INR';
  String _theme = 'Light';
  String? _photo;
  bool _notifications = true;
  bool _editing = false;
  bool _dirty = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = DBHelper.getProfile();
  }

  @override
  void dispose() {
    _name?.dispose();
    _email?.dispose();
    _phone?.dispose();
    super.dispose();
  }

  void _initialize(Map<String, dynamic> profile) {
    if (_profile != null) return;
    _profile = profile;
    _name = TextEditingController(text: '${profile['name'] ?? ''}');
    _email = TextEditingController(text: '${profile['email'] ?? ''}');
    _phone = TextEditingController(text: '${profile['phone'] ?? ''}');
    _currency = '${profile['currency'] ?? 'INR'}';
    _theme = '${profile['theme'] ?? 'Light'}';
    _photo = profile['profile_image'] as String?;
    _notifications = (profile['notifications_enabled'] as num? ?? 1) != 0;
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _choosePhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = base64Encode(bytes);
        _dirty = true;
      });
    } catch (e) {
      if (mounted) _message('Could not select profile photo: $e', error: true);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await DBHelper.saveProfile(
        name: _name!.text,
        email: _email!.text,
        phone: _phone!.text,
        profileImage: _photo,
        currency: _currency,
        theme: _theme,
        notificationsEnabled: _notifications,
      );
      final updated = await DBHelper.getProfile();
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _dirty = false;
        _editing = false;
      });
      widget.onPreferencesChanged(_currency, _theme);
      _message('Profile saved');
    } catch (e) {
      if (mounted) _message('Could not save profile: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String message, {bool error = false}) {
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? colors.error : colors.inverseSurface,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _logout() async {
    await widget.onLogout();
  }

  Uint8List? _imageBytes() {
    final encoded = _photo;
    if (encoded == null || encoded.isEmpty) return null;
    try {
      return base64Decode(encoded);
    } on FormatException {
      return null;
    }
  }

  Widget _card({required Widget child}) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .035),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 8, 2, 10),
    child: Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 15,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );

  InputDecoration _inputDecoration(String label, IconData icon) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.primary),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _profileFuture,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load profile settings.'),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() {
                    _profile = null;
                    _profileFuture = DBHelper.getProfile();
                  }),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      _initialize(snapshot.data!);
      return _content();
    },
  );

  Widget _content() {
    final colors = Theme.of(context).colorScheme;
    final bytes = _imageBytes();
    final createdAt = DateTime.tryParse('${_profile!['created_at']}');
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
      children: [
        Text(
          'Your profile',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        Text(
          'Account details and app preferences',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: colors.primary,
                    backgroundImage: bytes == null ? null : MemoryImage(bytes),
                    child: bytes == null
                        ? Icon(Icons.person, color: colors.onPrimary, size: 36)
                        : null,
                  ),
                  if (_editing)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: InkWell(
                        onTap: _choosePhoto,
                        borderRadius: BorderRadius.circular(18),
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: colors.secondaryContainer,
                          child: Icon(
                            Icons.edit,
                            size: 14,
                            color: colors.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name!.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _email!.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onPrimaryContainer.withValues(alpha: .78),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: _editing ? 'Cancel editing' : 'Edit profile',
                onPressed: () => setState(() {
                  _editing = !_editing;
                  if (!_editing) {
                    _name!.text = '${_profile!['name'] ?? ''}';
                    _email!.text = '${_profile!['email'] ?? ''}';
                    _phone!.text = '${_profile!['phone'] ?? ''}';
                    _photo = _profile!['profile_image'] as String?;
                    _currency = '${_profile!['currency'] ?? 'INR'}';
                    _theme = '${_profile!['theme'] ?? 'Light'}';
                    _notifications =
                        (_profile!['notifications_enabled'] as num? ?? 1) != 0;
                    _dirty = false;
                  }
                }),
                icon: Icon(
                  _editing ? Icons.close : Icons.edit_outlined,
                  color: colors.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
        if (_editing) ...[
          const SizedBox(height: 14),
          _card(
            child: Column(
              children: [
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: _inputDecoration('Full name', Icons.person),
                  onChanged: (_) => _markDirty(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputDecoration('Email address', Icons.email),
                  onChanged: (_) => _markDirty(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: _inputDecoration(
                    'Phone (optional)',
                    Icons.phone_outlined,
                  ),
                  onChanged: (_) => _markDirty(),
                ),
              ],
            ),
          ),
        ],
        _sectionTitle('Account information'),
        _card(
          child: Column(
            children: [
              _infoRow(
                Icons.verified_user_outlined,
                'Account',
                'Local ExpenseFlow account',
              ),
              const Divider(height: 20),
              _infoRow(
                Icons.calendar_today_outlined,
                'Member since',
                createdAt == null
                    ? 'On this device'
                    : DateFormat('dd MMM yyyy').format(createdAt),
              ),
            ],
          ),
        ),
        _sectionTitle('Preferences'),
        _card(
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.currency_exchange,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('Currency')),
                  Flexible(
                    child: AppSelect<String>(
                      value:
                          const ['INR', 'USD', 'EUR', 'GBP'].contains(_currency)
                          ? _currency
                          : 'INR',
                      menuMaxHeight: 220,
                      items: const [
                        DropdownMenuItem(value: 'INR', child: Text('INR ₹')),
                        DropdownMenuItem(value: 'USD', child: Text('USD \$')),
                        DropdownMenuItem(value: 'EUR', child: Text('EUR €')),
                        DropdownMenuItem(value: 'GBP', child: Text('GBP £')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _currency = value;
                            _dirty = true;
                          });
                        }
                      },
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 18),
              Row(
                children: [
                  Icon(
                    Icons.dark_mode_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('Theme')),
                  Flexible(
                    child: AppSelect<String>(
                      value: _theme == 'Dark' ? 'Dark' : 'Light',
                      menuMaxHeight: 180,
                      items: const [
                        DropdownMenuItem(value: 'Light', child: Text('Light')),
                        DropdownMenuItem(value: 'Dark', child: Text('Dark')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _theme = value;
                            _dirty = true;
                          });
                        }
                      },
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 18),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Notifications'),
                subtitle: const Text('Save your notification preference'),
                value: _notifications,
                activeTrackColor: Theme.of(context).colorScheme.primary,
                onChanged: (value) => setState(() {
                  _notifications = value;
                  _dirty = true;
                }),
              ),
            ],
          ),
        ),
        if (_dirty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Save changes'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                padding: const EdgeInsets.all(14),
              ),
            ),
          ),
        _sectionTitle('App information'),
        _card(
          child: Column(
            children: [
              _infoRow(
                Icons.account_balance_wallet,
                'ExpenseFlow',
                'Version 1.1.0',
              ),
              const Divider(height: 20),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.privacy_tip_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text('Privacy policy'),
                subtitle: const Text('How ExpenseFlow stores your information'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Privacy policy'),
                    content: const Text(
                      'ExpenseFlow stores your account, profile settings, '
                      'transactions locally on this device. '
                      'Financial information is not sent to an online service. '
                      'Reports leave the device only when you choose to share them.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            padding: const EdgeInsets.all(13),
          ),
        ),
      ],
    );
  }

  Widget _infoRow(IconData icon, String label, String value) => Row(
    children: [
      Icon(icon, color: Theme.of(context).colorScheme.primary, size: 21),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.right,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}
