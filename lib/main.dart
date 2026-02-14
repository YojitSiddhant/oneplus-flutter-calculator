import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:math_expressions/math_expressions.dart';

void main() => runApp(const OnePlusCalcApp());

class OnePlusCalcApp extends StatefulWidget {
  const OnePlusCalcApp({super.key});

  @override
  State<OnePlusCalcApp> createState() => _OnePlusCalcAppState();
}

class _OnePlusCalcAppState extends State<OnePlusCalcApp> {
  ThemeMode _mode = ThemeMode.dark;

  void _toggleTheme() {
    setState(() {
      _mode = _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Calculator',
      themeMode: _mode,
      theme: _lightTheme(),
      darkTheme: _darkTheme(),
      home: CalculatorHome(
        mode: _mode,
        onToggleTheme: _toggleTheme,
      ),
    );
  }

  ThemeData _darkTheme() {
    const seed = Color(0xFF7C4DFF);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorSchemeSeed: seed,
      scaffoldBackgroundColor: const Color(0xFF0B0C10),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(fontFamily: 'Roboto'),
      ),
    );
  }

  ThemeData _lightTheme() {
    const seed = Color(0xFF7C4DFF);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorSchemeSeed: seed,
      scaffoldBackgroundColor: const Color(0xFFF5F6FA),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(fontFamily: 'Roboto'),
      ),
    );
  }
}

class CalculatorHome extends StatefulWidget {
  final ThemeMode mode;
  final VoidCallback onToggleTheme;

  const CalculatorHome({
    super.key,
    required this.mode,
    required this.onToggleTheme,
  });

  @override
  State<CalculatorHome> createState() => _CalculatorHomeState();
}

class _CalculatorHomeState extends State<CalculatorHome> {
  String expr = '';
  String result = '0';
  bool justEvaluated = false;

  static const ops = ['+', '-', '×', '÷'];

  bool get _endsWithOpOrDotOrPercent {
    if (expr.isEmpty) return false;
    final last = expr[expr.length - 1];
    return ops.contains(last) || last == '.' || last == '%';
  }

  void _tap(String key) {
    setState(() {
      if (key == 'AC') {
        expr = '';
        result = '0';
        justEvaluated = false;
        return;
      }

      if (key == '⌫') {
        if (expr.isNotEmpty) expr = expr.substring(0, expr.length - 1);
        if (expr.isEmpty) result = '0';
        justEvaluated = false;
        _calculate(live: true);
        return;
      }

      if (key == '=') {
        _calculate(live: false);
        justEvaluated = true;
        return;
      }

      final isDigit = RegExp(r'^\d$').hasMatch(key);

      // Start fresh after "=" if user types number/dot
      if (justEvaluated && (isDigit || key == '.')) {
        expr = '';
        result = '0';
        justEvaluated = false;
      } else if (justEvaluated && (ops.contains(key) || key == '%')) {
        if (result != 'Error') expr = result;
        justEvaluated = false;
      }

      // Operators
      if (ops.contains(key)) {
        if (expr.isEmpty && key != '-') return;
        if (_endsWithOpOrDotOrPercent) {
          expr = expr.substring(0, expr.length - 1) + key;
          return;
        }
        expr += key;
        return;
      }

      // Percent
      if (key == '%') {
        if (expr.isEmpty) return;
        if (_endsWithOpOrDotOrPercent) return;
        expr += '%';
        _calculate(live: true);
        return;
      }

      // Dot
      if (key == '.') {
        final parts = expr.split(RegExp(r'[+\-×÷]'));
        final current = parts.isNotEmpty ? parts.last : '';
        if (current.contains('.')) return;

        if (expr.isEmpty || _endsWithOpOrDotOrPercent) {
          expr += '0.';
        } else {
          expr += '.';
        }
        _calculate(live: true);
        return;
      }

      // Digits
      expr += key;
      _calculate(live: true);
    });
  }

  void _calculate({required bool live}) {
    if (expr.isEmpty) return;
    if (_endsWithOpOrDotOrPercent) {
      if (!live) return;
      return;
    }

    try {
      String exp = expr.replaceAll('×', '*').replaceAll('÷', '/');
      exp = exp.replaceAll('%', '/100');

      final parser = Parser();
      final parsed = parser.parse(exp);
      final value = parsed.evaluate(EvaluationType.REAL, ContextModel());
      result = _format(value);
    } catch (_) {
      if (!live) result = 'Error';
    }
  }

  String _format(num n) {
    String s = n.toString();
    if (s.contains('e') || s.contains('E')) {
      s = n.toStringAsFixed(10);
    }
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'\.?0+$'), '');
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final desktop = c.maxWidth >= 720;

      return Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: desktop ? 420 : double.infinity,
                maxHeight: desktop ? 860 : double.infinity,
              ),
              child: Padding(
                padding: EdgeInsets.all(desktop ? 18 : 12),
                child: _Shell(
                  child: Column(
                    children: [
                      _TopBar(
                        isDark: widget.mode == ThemeMode.dark,
                        onToggleTheme: widget.onToggleTheme,
                      ),
                      const SizedBox(height: 12),
                      _AnimatedDisplay(expr: expr, result: result),
                      const SizedBox(height: 14),
                      Expanded(child: _Keypad(onKey: _tap)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

/* ===================== UI COMPONENTS ===================== */

class _Shell extends StatelessWidget {
  final Widget child;
  const _Shell({required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: isDark ? const Color(0xFF121421) : Colors.white,
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : Colors.black.withOpacity(0.08),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 30,
            offset: const Offset(0, 14),
            color: Colors.black.withOpacity(isDark ? 0.55 : 0.18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final bool isDark;
  final VoidCallback onToggleTheme;

  const _TopBar({
    required this.isDark,
    required this.onToggleTheme,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: (isDark ? Colors.white : Colors.black).withOpacity(0.06),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: (isDark ? Colors.white : Colors.black).withOpacity(0.10),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calculate_rounded,
                  size: 18, color: cs.primary.withOpacity(0.9)),
              const SizedBox(width: 8),
              Text(
                'Calculator',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: (isDark ? Colors.white : Colors.black).withOpacity(0.75),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        _IconPill(
          icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
          label: isDark ? 'Dark' : 'Light',
          onTap: onToggleTheme,
        ),
      ],
    );
  }
}

class _IconPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _IconPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: (isDark ? Colors.white : Colors.black).withOpacity(0.06),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: (isDark ? Colors.white : Colors.black).withOpacity(0.10),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 18,
                color: (isDark ? Colors.white : Colors.black).withOpacity(0.75)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: (isDark ? Colors.white : Colors.black).withOpacity(0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedDisplay extends StatelessWidget {
  final String expr;
  final String result;

  const _AnimatedDisplay({
    required this.expr,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 210,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: (isDark ? Colors.white : Colors.black).withOpacity(0.04),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withOpacity(0.10),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.08, 0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: Text(
              expr.isEmpty ? ' ' : expr,
              key: ValueKey('expr_$expr'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 22,
                height: 1.2,
                color: (isDark ? Colors.white : Colors.black).withOpacity(0.60),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.98, end: 1.0).animate(anim),
                child: child,
              ),
            ),
            child: Text(
              result,
              key: ValueKey('res_$result'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 48,
                height: 1.05,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
                color: (isDark ? Colors.white : Colors.black).withOpacity(0.92),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  final void Function(String) onKey;
  const _Keypad({required this.onKey});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(child: _padKey('AC', kind: _Kind.action, onKey: onKey)),
              Expanded(child: _padKey('⌫', kind: _Kind.action, onKey: onKey, icon: Icons.backspace_rounded)),
              Expanded(child: _padKey('%', kind: _Kind.tonal, onKey: onKey)),
              Expanded(child: _padKey('÷', kind: _Kind.op, onKey: onKey)),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(child: _padKey('7', kind: _Kind.num, onKey: onKey)),
              Expanded(child: _padKey('8', kind: _Kind.num, onKey: onKey)),
              Expanded(child: _padKey('9', kind: _Kind.num, onKey: onKey)),
              Expanded(child: _padKey('×', kind: _Kind.op, onKey: onKey)),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(child: _padKey('4', kind: _Kind.num, onKey: onKey)),
              Expanded(child: _padKey('5', kind: _Kind.num, onKey: onKey)),
              Expanded(child: _padKey('6', kind: _Kind.num, onKey: onKey)),
              Expanded(child: _padKey('-', kind: _Kind.op, onKey: onKey)),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(child: _padKey('1', kind: _Kind.num, onKey: onKey)),
              Expanded(child: _padKey('2', kind: _Kind.num, onKey: onKey)),
              Expanded(child: _padKey('3', kind: _Kind.num, onKey: onKey)),
              Expanded(child: _padKey('+', kind: _Kind.op, onKey: onKey)),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(flex: 2, child: _padKey('0', kind: _Kind.num, onKey: onKey)),
              Expanded(child: _padKey('.', kind: _Kind.num, onKey: onKey)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: _EqualKey(
                    color1: cs.primary.withOpacity(0.95),
                    color2: cs.secondary.withOpacity(0.85),
                    onTap: () => onKey('='),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _padKey(
    String text, {
    required _Kind kind,
    required void Function(String) onKey,
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.all(7),
      child: _CalcKey(
        text: text,
        icon: icon,
        kind: kind,
        onTap: () => onKey(text),
      ),
    );
  }
}

class _EqualKey extends StatefulWidget {
  final Color color1;
  final Color color2;
  final VoidCallback onTap;

  const _EqualKey({
    required this.color1,
    required this.color2,
    required this.onTap,
  });

  @override
  State<_EqualKey> createState() => _EqualKeyState();
}

class _EqualKeyState extends State<_EqualKey> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final glow = 0.18 + (_c.value * 0.18);
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [widget.color1, widget.color2],
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: 22,
                  offset: const Offset(0, 12),
                  color: widget.color1.withOpacity(glow),
                ),
              ],
            ),
            child: const Center(
              child: Text(
                '=',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

enum _Kind { num, op, action, tonal }

class _CalcKey extends StatefulWidget {
  final String text;
  final IconData? icon;
  final _Kind kind;
  final VoidCallback onTap;

  const _CalcKey({
    required this.text,
    required this.kind,
    required this.onTap,
    this.icon,
  });

  @override
  State<_CalcKey> createState() => _CalcKeyState();
}

class _CalcKeyState extends State<_CalcKey> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      lowerBound: 0,
      upperBound: 1,
      value: 0,
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _down() async {
    await _c.animateTo(1, curve: Curves.easeOut);
  }

  Future<void> _up() async {
    await _c.animateTo(0, curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color bg;
    Color fg;
    Border border;

    switch (widget.kind) {
      case _Kind.op:
        bg = (isDark ? Colors.white : Colors.black).withOpacity(0.06);
        fg = cs.primary.withOpacity(0.95);
        border = Border.all(color: cs.primary.withOpacity(0.25));
        break;
      case _Kind.action:
        bg = (isDark ? Colors.white : Colors.black).withOpacity(0.06);
        fg = (isDark ? Colors.white : Colors.black).withOpacity(0.85);
        border = Border.all(
          color: (isDark ? Colors.white : Colors.black).withOpacity(0.12),
        );
        break;
      case _Kind.tonal:
        bg = cs.primary.withOpacity(isDark ? 0.16 : 0.12);
        fg = (isDark ? Colors.white : Colors.black).withOpacity(0.90);
        border = Border.all(color: cs.primary.withOpacity(0.28));
        break;
      case _Kind.num:
      default:
        bg = (isDark ? Colors.white : Colors.black).withOpacity(0.05);
        fg = (isDark ? Colors.white : Colors.black).withOpacity(0.92);
        border = Border.all(
          color: (isDark ? Colors.white : Colors.black).withOpacity(0.10),
        );
        break;
    }

    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => _down(),
      onTapUp: (_) => _up(),
      onTapCancel: () => _up(),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value;
          final scale = 1 - (0.04 * t);
          final lift = 1 - (0.10 * t);

          return Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: lift,
              child: child,
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(26),
            border: border,
          ),
          child: Center(
            child: widget.icon != null
                ? Icon(widget.icon,
                    size: 22,
                    color: fg)
                : Text(
                    widget.text,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: fg,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
