import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/app_config.dart';

class StealthModeScreen extends ConsumerStatefulWidget {
  const StealthModeScreen({super.key});

  @override
  ConsumerState<StealthModeScreen> createState() => _StealthModeScreenState();
}

class _StealthModeScreenState extends ConsumerState<StealthModeScreen> {
  String _display = '0';
  double? _firstOperand;
  String? _operator;
  bool _shouldResetDisplay = false;

  void _onKeyPress(String key) {
    setState(() {
      if (key == 'C') {
        _display = '0';
        _firstOperand = null;
        _operator = null;
        _shouldResetDisplay = false;
      } else if (key == '±') {
        if (_display != '0') {
          _display =
              _display.startsWith('-') ? _display.substring(1) : '-$_display';
        }
      } else if (key == '%') {
        final val = double.tryParse(_display) ?? 0;
        _display = (val / 100).toString();
      } else if (key == '+' || key == '-' || key == '×' || key == '÷') {
        _firstOperand = double.tryParse(_display);
        _operator = key;
        _shouldResetDisplay = true;
      } else if (key == '=') {
        // Secret Emergency Triggers
        if (_display == '999' ||
            _display == '911' ||
            _display == '0000' ||
            _display == '112') {
          context.push('/emergency/countdown');
          return;
        }

        if (_firstOperand != null && _operator != null) {
          final secondOperand = double.tryParse(_display) ?? 0;
          double result = 0;
          switch (_operator) {
            case '+':
              result = _firstOperand! + secondOperand;
              break;
            case '-':
              result = _firstOperand! - secondOperand;
              break;
            case '×':
              result = _firstOperand! * secondOperand;
              break;
            case '÷':
              result = secondOperand != 0 ? _firstOperand! / secondOperand : 0;
              break;
          }
          // Format result (strip trailing .0 if integer)
          _display = result % 1 == 0
              ? result.toInt().toString()
              : result.toStringAsFixed(2);
          _firstOperand = null;
          _operator = null;
          _shouldResetDisplay = true;
        }
      } else {
        if (_display == '0' || _shouldResetDisplay) {
          _display = key;
          _shouldResetDisplay = false;
        } else {
          _display += key;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Text('Calculator',
            style: TextStyle(color: Colors.white, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (AppConfig.demoMode)
            IconButton(
              icon: const Icon(Icons.help_outline_rounded,
                  color: Colors.white38, size: 20),
              tooltip: 'Stealth Passcode Info',
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Stealth Mode Disguise'),
                    content: const Text(
                      'This calculator functions as a real calculator to conceal ResQ AI.\n\n'
                      'Secret Emergency Triggers:\n'
                      '• Type "999" or "911" or "0000" and press "="\n'
                      '• Long-press the "=" button for 2 seconds',
                    ),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('GOT IT')),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                alignment: Alignment.bottomRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomRight,
                  child: Text(
                    _display,
                    maxLines: 1,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 64,
                        fontWeight: FontWeight.w300),
                  ),
                ),
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 12),
            _buildKeypad(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final keys = [
      ['C', '±', '%', '÷'],
      ['7', '8', '9', '×'],
      ['4', '5', '6', '-'],
      ['1', '2', '3', '+'],
      ['0', '.', '=', ''],
    ];

    return Column(
      children: keys.map((row) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: row.map((key) {
            if (key.isEmpty) {
              return const SizedBox(width: 72, height: 72);
            }

            final isOperator =
                key == '÷' || key == '×' || key == '-' || key == '+';
            final isTopRow = key == 'C' || key == '±' || key == '%';
            final isEquals = key == '=';

            Color btnColor = const Color(0xFF333333);
            Color textColor = Colors.white;

            if (isTopRow) {
              btnColor = const Color(0xFFA5A5A5);
              textColor = Colors.black;
            } else if (isOperator || isEquals) {
              btnColor = const Color(0xFFFF9F0A);
              textColor = Colors.white;
            }

            return Padding(
              padding: const EdgeInsets.all(6.0),
              child: InkWell(
                onTap: () => _onKeyPress(key),
                onLongPress: isEquals
                    ? () {
                        // Long press on = triggers emergency covertly
                        context.push('/emergency/countdown');
                      }
                    : null,
                borderRadius: BorderRadius.circular(40),
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: btnColor,
                  ),
                  child: Center(
                    child: Text(
                      key,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 28,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }
}
