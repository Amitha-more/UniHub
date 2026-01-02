import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_back_button.dart';

class CGPACalculator extends StatefulWidget {
  const CGPACalculator({super.key});

  @override
  CGPACalculatorState createState() => CGPACalculatorState();
}

class CGPACalculatorState extends State<CGPACalculator> {
  final List<TextEditingController> _semesterControllers = [];
  final List<TextEditingController> _gpaControllers = [];
  final _formKey = GlobalKey<FormState>();

  // Compact field widths (adjust as needed)
  static const double semesterWidth = 160;
  static const double gpaWidth = 120;
  static const double fieldSpacing = 8;

  double? _calculatedCGPA;

  @override
  void dispose() {
    for (var controller in _semesterControllers) {
      controller.dispose();
    }
    for (var controller in _gpaControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addSemester() {
    setState(() {
      _semesterControllers.add(TextEditingController());
      _gpaControllers.add(TextEditingController());
    });
  }

  void _removeSemester(int index) {
    setState(() {
      _semesterControllers[index].dispose();
      _gpaControllers[index].dispose();
      _semesterControllers.removeAt(index);
      _gpaControllers.removeAt(index);
    });
  }

  void _calculateCGPA() {
    double sumGpa = 0;
    int count = 0;

    for (int i = 0; i < _gpaControllers.length; i++) {
      final gpaText = _gpaControllers[i].text;
      if (gpaText.isEmpty) continue;

      final gpa = double.tryParse(gpaText);
      if (gpa == null) continue;

      sumGpa += gpa;
      count++;
    }

    setState(() {
      _calculatedCGPA = count == 0 ? null : sumGpa / count;
    });
  }

  InputDecoration _compactDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        leading: const AppBackButton(),
        title: Text(
          "CGPA Calculator",
          style: tokens.headingXL.copyWith(fontWeight: FontWeight.w300),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: _gpaControllers.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Wrap(
                        spacing: fieldSpacing,
                        runSpacing: fieldSpacing,
                        crossAxisAlignment: WrapCrossAlignment.start,
                        children: [
                          SizedBox(
                            width: semesterWidth,
                            child: TextFormField(
                              controller: _semesterControllers[index],
                              decoration: _compactDecoration("Semester"),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Enter semester";
                                }
                                return null;
                              },
                            ),
                          ),
                          SizedBox(
                            width: gpaWidth,
                            child: TextFormField(
                              controller: _gpaControllers[index],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: _compactDecoration("SGPA"),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Enter SGPA";
                                }
                                final v = double.tryParse(value);
                                if (v == null) {
                                  return "Enter valid number";
                                }
                                if (v < 0 || v > 10) {
                                  return "Enter 0.0–10.0";
                                }
                                return null;
                              },
                            ),
                          ),
                          SizedBox(
                            width: 36,
                            height: 40,
                            child: IconButton(
                              icon: Icon(Icons.remove_circle,
                                  color: Theme.of(context).colorScheme.error),
                              iconSize: 20,
                              padding: EdgeInsets.zero,
                              onPressed: () => _removeSemester(index),
                              splashRadius: 18,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Wrap(
                spacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: _addSemester,
                    icon: const Icon(Icons.add),
                    label: const Text("Add Semester"),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        _calculateCGPA();
                      }
                    },
                    icon: const Icon(Icons.calculate),
                    label: const Text("Calculate CGPA"),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (_calculatedCGPA != null)
                Text(
                  "Your CGPA: ${_calculatedCGPA!.toStringAsFixed(2)}",
                  style: tokens.headingMedium,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
