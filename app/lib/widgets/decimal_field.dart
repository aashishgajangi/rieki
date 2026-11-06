import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rieki_core/rieki_core.dart';

import '../theme.dart';

/// Text field that only yields exact [Rational] values (never double).
///
/// [DecimalField.optional] distinguishes "not set" (empty → null) from an
/// explicit zero — important for costs: an empty cost must never silently
/// become ₹0.
class DecimalField extends StatefulWidget {
  final Rational? value;
  final ValueChanged<Rational>? onChanged;
  final ValueChanged<Rational?>? onOptionalChanged;
  final String? prefix;
  final String? suffix;
  final String? hint;
  final bool allowZero;
  final double width;

  const DecimalField({
    super.key,
    required Rational this.value,
    required ValueChanged<Rational> this.onChanged,
    this.prefix,
    this.suffix,
    this.allowZero = true,
    this.width = 96,
  }) : onOptionalChanged = null,
       hint = null;

  const DecimalField.optional({
    super.key,
    required this.value,
    required ValueChanged<Rational?> this.onOptionalChanged,
    this.prefix,
    this.suffix,
    this.hint = 'not set',
    this.width = 96,
  }) : onChanged = null,
       allowZero = true;

  @override
  State<DecimalField> createState() => _DecimalFieldState();
}

String _plain(Rational? v) {
  if (v == null) return '';
  var s = fixed(v, 6);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s;
}

class _DecimalFieldState extends State<DecimalField> {
  late final TextEditingController _c = TextEditingController(text: _plain(widget.value));
  bool _invalid = false;

  @override
  void didUpdateWidget(DecimalField old) {
    super.didUpdateWidget(old);
    final text = _c.text.trim();
    final current = text.isEmpty ? null : Rational.tryParse(text);
    if (current != widget.value && !_invalid) _c.text = _plain(widget.value);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _onText(String s) {
    final text = s.trim();
    if (text.isEmpty && widget.onOptionalChanged != null) {
      setState(() => _invalid = false);
      widget.onOptionalChanged!(null);
      return;
    }
    final v = Rational.tryParse(text);
    final ok = v != null && v >= zero && (widget.allowZero || v > zero);
    setState(() => _invalid = !ok);
    if (!ok) return;
    widget.onChanged?.call(v);
    widget.onOptionalChanged?.call(v);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      child: TextField(
        controller: _c,
        onChanged: _onText,
        textAlign: TextAlign.right,
        style: tabular,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        decoration: InputDecoration(
          prefixText: widget.prefix,
          suffixText: widget.suffix,
          hintText: widget.hint,
          errorText: _invalid ? '' : null,
          errorStyle: const TextStyle(height: 0, fontSize: 0),
        ),
      ),
    );
  }
}
