import 'package:flutter/material.dart';

import '../constants/app_strings.dart';

class CustomTextField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final bool obscureText;
  final bool enabled;
  final TextInputType keyboardType;
  final IconData? prefixIcon;
  final bool validateWhileEditing;
  final String? Function(String?)? validator;

  const CustomTextField({
    super.key,
    required this.label,
    required this.controller,
    this.obscureText = false,
    this.enabled = true,
    this.keyboardType = TextInputType.text,
    this.prefixIcon,
    this.validator,
    this.validateWhileEditing = false,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  bool visible = false;
  @override
  Widget build(BuildContext context) {
    final password = widget.obscureText;
    final prefixIcon = widget.prefixIcon;
    return TextFormField(
      enabled: widget.enabled,
      controller: widget.controller,
      obscureText: password && !visible,
      enableSuggestions: !password,
      autocorrect: !password,
      enableIMEPersonalizedLearning: !password,
      keyboardType: widget.keyboardType,
      validator: widget.validator,
      autovalidateMode: widget.validateWhileEditing
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      errorBuilder: (_, error) => Tr(error),
      decoration: InputDecoration(
        labelText: tr(context, widget.label),
        suffixIcon: !password
            ? null
            : IconButton(
                tooltip: tr(
                  context,
                  visible ? 'Hide password' : 'Show password',
                ),
                icon: Icon(
                  visible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => visible = !visible),
              ),
        prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
      ),
    );
  }
}
