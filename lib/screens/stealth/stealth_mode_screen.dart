import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';

class StealthModeScreen extends StatefulWidget {
  const StealthModeScreen({super.key});

  @override
  State<StealthModeScreen> createState() => _StealthModeScreenState();
}

class _StealthModeScreenState extends State<StealthModeScreen> {
  String _display = '0';

  void _onKeyPress(String key) {
    setState(() {
      if (key == 'C') {
        _display = '0';
      } else if (key == '=') {
        if (_display == '999') {
          // Secret distress passcode typed
          context.push('/emergency/countdown');
        } else {
          _display = 'Result';
        }
      } else {
        if (_display == '0' || _display == 'Result') {
          _display = key;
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
        title: const Text('Calculator', style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(24),
                alignment: Alignment.bottomRight,
                child: Text(
                  _display,
                  style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.light),
                ),
              ),
            ),
            const Divider(color: Colors.white24),
            _buildKeypad(),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final keys = [
      ['C', '(', ')', '/'],
      ['7', '8', '9', '*'],
      ['4', '5', '6', '-'],
      ['1', '2', '3', '+'],
      ['0', '.', '=', 'SOS'],
    ];

    return Column(
      children: keys.map((row) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: row.map((key) {
            final isSpecial = key == 'C' || key == '/' || key == '*' || key == '-' || key == '+';
            final isSos = key == 'SOS';
            final isEquals = key == '=';

            return Padding(
              padding: const EdgeInsets.all(8.0),
              child: InkWell(
                onTap: () {
                  if (isSos) {
                    context.push('/emergency/countdown');
                  } else {
                    _onKeyPress(key);
                  }
                },
                borderRadius: BorderRadius.circular(40),
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSos
                        ? AppColors.emergencyRed
                        : (isEquals
                            ? AppColors.accentBlue
                            : (isSpecial ? Colors.orange : Colors.grey[850])),
                  ),
                  child: Center(
                    child: Text(
                      key,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isSos ? 16 : 24,
                        fontWeight: isSos ? FontWeight.bold : FontWeight.normal,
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
