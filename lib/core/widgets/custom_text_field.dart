import 'package:flutter/material.dart';

import '../constants/app_strings.dart';

class CustomTextField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType keyboardType;
  final IconData? prefixIcon;
  final bool validateWhileEditing;
  final String? Function(String?)? validator;

  const CustomTextField({
    super.key,
    required this.label,
    required this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.prefixIcon,
    this.validator,
    this.validateWhileEditing = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      autovalidateMode: validateWhileEditing
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      errorBuilder: (_, error) => Tr(error),
      decoration: InputDecoration(
        labelText: tr(context, label),
        prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
      ),
    );
  }
}
