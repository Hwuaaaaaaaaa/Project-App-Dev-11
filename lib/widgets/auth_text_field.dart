import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.keyboardType,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final bool obscureText;
  final TextInputAction? textInputAction;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late bool _obscureText = widget.obscureText;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    validator: widget.validator,
    keyboardType: widget.keyboardType,
    autofillHints: widget.autofillHints,
    textCapitalization: widget.textCapitalization,
    textInputAction: widget.textInputAction,
    obscureText: _obscureText,
    autocorrect: !widget.obscureText,
    enableSuggestions: !widget.obscureText,
    decoration: InputDecoration(
      labelText: widget.label,
      prefixIcon: Icon(widget.icon, color: AppColors.muted),
      suffixIcon: widget.obscureText
          ? IconButton(
              tooltip: _obscureText ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _obscureText = !_obscureText),
              icon: Icon(
                _obscureText
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            )
          : null,
    ),
  );
}

class AuthBrand extends StatelessWidget {
  const AuthBrand({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.paleGreen,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.spa_rounded, color: AppColors.green, size: 25),
      ),
      const SizedBox(width: 10),
      Text(
        'HabitFlow',
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800),
      ),
    ],
  );
}
