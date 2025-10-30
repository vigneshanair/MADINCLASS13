import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'success_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _dob = TextEditingController();
  bool _showPassword = false;
  bool _isLoading = false;

  // avatar index -1 means none chosen yet
  int _avatar = -1;

  // progress tracking
  double _progress = 0.0;
  final Set<String> _completed = {};

  // milestone markers for haptics/snacks
  final List<double> _milestones = [0.25, 0.50, 0.75, 1.0];
  final Set<double> _fired = {};

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _email, _password, _dob]) {
      c.addListener(_updateProgress);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _dob.dispose();
    super.dispose();
  }

  // ------ Progress / Milestones ------
  void _updateProgress() {
    _completed
      ..clear()
      ..addAll([
        if (_name.text.trim().isNotEmpty) 'name',
        if (_validEmail(_email.text)) 'email',
        if (_password.text.isNotEmpty) 'password',
        if (_dob.text.isNotEmpty) 'dob',
        if (_avatar != -1) 'avatar',
      ]);

    final pct = _completed.length / 5.0;
    if (pct != _progress) {
      setState(() => _progress = pct.clamp(0, 1));
      for (final m in _milestones) {
        if (_progress >= m && !_fired.contains(m)) {
          _fired.add(m);
          HapticFeedback.mediumImpact();
          _showSnack(_milestoneMsg(m));
        }
      }
    }
  }

  String _milestoneMsg(double m) {
    if (m == 0.25) return "Great start!";
    if (m == 0.50) return "Halfway there!";
    if (m == 0.75) return "Almost done!";
    return "Ready for adventure!";
  }

  // ------ Validators ------
  bool _validEmail(String v) => RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v);
  String? _validateName(String? v) =>
      (v == null || v.trim().isEmpty) ? "Tell us your hero name ✨" : null;
  String? _validateEmail(String? v) => (v == null || !_validEmail(v))
      ? "That email looks off—try like name@example.com"
      : null;
  String? _validatePassword(String? v) {
    final s = _passwordStrength(v ?? '');
    if (s < 0.34) return "Password is too weak—add length, digits & symbols";
    return null;
  }

  String? _validateDob(String? v) =>
      (v == null || v.isEmpty) ? "Pick your birthday" : null;

  // simple strength [0..1]
  double _passwordStrength(String v) {
    if (v.isEmpty) return 0;
    double s = 0;
    if (v.length >= 8) s += .25;
    if (RegExp(r'[A-Z]').hasMatch(v)) s += .25;
    if (RegExp(r'[0-9]').hasMatch(v)) s += .25;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(v)) s += .25;
    return s.clamp(0, 1);
  }

  Color _strengthColor(double s) =>
      s < .34 ? Colors.red : (s < .67 ? Colors.orange : Colors.green);
  String _strengthLabel(double s) =>
      s < .34 ? "Weak" : (s < .67 ? "Okay" : "Strong");

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      _dob.text =
          "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      _updateProgress();
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      _showSnack("Fix the fields highlighted above");
      return;
    }
    if (_avatar == -1) {
      _showSnack("Choose an avatar to continue");
      return;
    }
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 1200)); // fake API
    if (!mounted) return;
    setState(() => _isLoading = false);

    final strength = _passwordStrength(_password.text);
    final badges = <String>[];
    if (strength >= .67) badges.add("Strong Password Master");
    final hour = TimeOfDay.now().hour;
    if (hour < 12) badges.add("The Early Bird Special");
    if (_name.text.isNotEmpty &&
        _validEmail(_email.text) &&
        _dob.text.isNotEmpty &&
        _avatar != -1) {
      badges.add("Profile Completer");
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SuccessScreen(
          userName: _name.text.trim(),
          avatarIndex: _avatar,
          earnedBadges: badges,
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      content: Text(msg),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strength = _passwordStrength(_password.text);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF3E8FF), Color(0xFFEDE7F6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Progress header
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.flag_outlined, color: scheme.primary),
                        const SizedBox(width: 10),
                        Text(
                            "Adventure Progress: ${(max(0.0, _progress) * 100).round()}%",
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                      ]),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          minHeight: 10,
                          value: _progress,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(scheme.primary),
                          backgroundColor: scheme.primary.withOpacity(.15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Glassy form card
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Create your account",
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge!
                                    .copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 14),

                            // Avatars
                            Text("Choose an Avatar",
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: List.generate(5, (i) {
                                final selected = _avatar == i;
                                final colors = [
                                  Colors.indigo,
                                  Colors.purple,
                                  Colors.teal,
                                  Colors.orange,
                                  Colors.pink
                                ];
                                return GestureDetector(
                                  onTap: () {
                                    setState(() => _avatar = i);
                                    _updateProgress();
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: colors[i].withOpacity(.10),
                                      border: Border.all(
                                        color: selected
                                            ? colors[i]
                                            : Colors.grey.shade300,
                                        width: selected ? 3 : 2,
                                      ),
                                      boxShadow: selected
                                          ? [
                                              BoxShadow(
                                                  color: colors[i]
                                                      .withOpacity(.25),
                                                  blurRadius: 12)
                                            ]
                                          : const [],
                                    ),
                                    child: Hero(
                                      tag: i == _avatar
                                          ? 'avatarHero'
                                          : 'avatar_$i',
                                      child: CircleAvatar(
                                        radius: 26,
                                        backgroundColor: colors[i],
                                        child: Text(
                                            String.fromCharCode(0x1F600 + i),
                                            style:
                                                const TextStyle(fontSize: 24)),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 18),

                            Form(
                              key: _formKey,
                              child: Column(
                                children: [
                                  _FancyField(
                                    label: "Full Name",
                                    controller: _name,
                                    validator: _validateName,
                                    icon: Icons.person_outline,
                                    onChanged: (_) => _updateProgress(),
                                  ),
                                  const SizedBox(height: 12),
                                  _FancyField(
                                    label: "Email",
                                    controller: _email,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: _validateEmail,
                                    icon: Icons.mail_outline,
                                    onChanged: (_) => _updateProgress(),
                                  ),
                                  const SizedBox(height: 12),
                                  _FancyField(
                                    label: "Password",
                                    controller: _password,
                                    obscureText: !_showPassword,
                                    validator: _validatePassword,
                                    icon: Icons.lock_outline,
                                    suffix: IconButton(
                                      icon: Icon(_showPassword
                                          ? Icons.visibility_off
                                          : Icons.visibility),
                                      onPressed: () => setState(
                                          () => _showPassword = !_showPassword),
                                      tooltip: _showPassword ? 'Hide' : 'Show',
                                    ),
                                    onChanged: (_) {
                                      setState(() {});
                                      _updateProgress();
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  _StrengthBar(
                                    strength: strength,
                                    color: _strengthColor(strength),
                                    label: _strengthLabel(strength),
                                  ),
                                  const SizedBox(height: 12),
                                  _FancyField(
                                    label: "Date of Birth",
                                    controller: _dob,
                                    readOnly: true,
                                    validator: _validateDob,
                                    icon: Icons.cake_outlined,
                                    onTap: _pickDate,
                                    onChanged: (_) => _updateProgress(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Register Now'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextButton(
                    onPressed: () => _formKey.currentState?.reset(),
                    child: const Text("Clear"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Widgets ----------
class _StrengthBar extends StatelessWidget {
  final double strength;
  final Color color;
  final String label;
  const _StrengthBar(
      {required this.strength, required this.color, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: LinearProgressIndicator(
          value: max(0.05, strength),
          valueColor: AlwaysStoppedAnimation<Color>(color),
          backgroundColor: color.withOpacity(.14),
        ),
      ),
      const SizedBox(width: 10),
      Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
    ]);
  }
}

class _FancyField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final bool obscureText;
  final Widget? suffix;
  final IconData? icon;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;

  const _FancyField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.validator,
    this.obscureText = false,
    this.suffix,
    this.icon,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      onChanged: onChanged,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon) : null,
        suffixIcon: suffix,
      ),
    );
  }
}
