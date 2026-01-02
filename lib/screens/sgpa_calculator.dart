import 'package:flutter/material.dart';
import '../services/calculator_storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_back_button.dart';

class SGPACalculator extends StatefulWidget {
  const SGPACalculator({super.key});

  @override
  SGPACalculatorState createState() => SGPACalculatorState();
}

class SGPACalculatorState extends State<SGPACalculator> {
  final List<TextEditingController> _subjectControllers = [];
  final List<TextEditingController> _creditControllers = [];
  final List<String?> _selectedGrades = [];
  final _formKey = GlobalKey<FormState>();
  bool _isCGPA = false;

  final CalculatorStorageService _storage = CalculatorStorageService();
  Map<String, dynamic>? _savedData;

  // Compact field widths (adjust as needed)
  static const double subjectWidth = 160;
  static const double creditWidth = 80;
  static const double gradeWidth = 110;
  static const double fieldSpacing = 8;

  static const Map<String, double> kGradePoints = {
    'S': 10.0,
    'A': 9.0,
    'B': 8.0,
    'C': 7.0,
    'D': 6.0,
    'E': 5.0,
    'F': 0.0,
  };

  double? _calculatedResult;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final data = await _storage.loadCalculation(_isCGPA);
    setState(() {
      _savedData = data;
    });
  }

  @override
  void dispose() {
    for (var controller in _subjectControllers) {
      controller.dispose();
    }
    for (var controller in _creditControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addSubject() {
    setState(() {
      _subjectControllers.add(TextEditingController());
      _creditControllers.add(TextEditingController());
      _selectedGrades.add(null);
    });
  }

  void _removeSubject(int index) {
    setState(() {
      _subjectControllers[index].dispose();
      _creditControllers[index].dispose();
      _subjectControllers.removeAt(index);
      _creditControllers.removeAt(index);
      _selectedGrades.removeAt(index);
    });
  }

  Future<void> _calculate() async {
    final List<Map<String, dynamic>> entries = [];

    double? result;

    if (_isCGPA) {
      double sumGpa = 0;
      int count = 0;

      for (int i = 0; i < _subjectControllers.length; i++) {
        final semesterText = _subjectControllers[i].text;
        final gpaText = _creditControllers[i].text;
        if (semesterText.isEmpty || gpaText.isEmpty) continue;

        final gpa = double.tryParse(gpaText);
        if (gpa == null) continue;

        sumGpa += gpa;
        count++;

        entries.add({
          'semester': semesterText,
          'gpa': gpa,
        });
      }

      result = count == 0 ? null : sumGpa / count;
    } else {
      double totalPoints = 0;
      double totalCredits = 0;

      for (int i = 0; i < _creditControllers.length; i++) {
        final creditText = _creditControllers[i].text;
        final grade = _selectedGrades[i];
        if (creditText.isEmpty || grade == null) continue;

        final credits = double.tryParse(creditText) ?? 0;
        final gradePoint = kGradePoints[grade] ?? 0;

        totalCredits += credits;
        totalPoints += credits * gradePoint;

        entries.add({
          'subject': _subjectControllers[i].text,
          'credits': credits,
          'grade': grade,
        });
      }

      result = totalCredits == 0 ? null : totalPoints / totalCredits;
    }

    setState(() {
      _calculatedResult = result;
    });

    if (result != null) {
      await _storage.saveCalculation(
          isCGPA: _isCGPA, entries: entries, result: result);
      await _loadSaved();
    }
  }

  void _clearForm() {
    setState(() {
      for (var controller in _subjectControllers) {
        controller.dispose();
      }
      for (var controller in _creditControllers) {
        controller.dispose();
      }
      _subjectControllers.clear();
      _creditControllers.clear();
      _selectedGrades.clear();
      _calculatedResult = null;
    });
  }

  Widget _buildSavedSection() {
    if (_savedData == null) return const SizedBox.shrink();
    final entries =
        List<Map<String, dynamic>>.from(_savedData!['entries'] ?? []);
    final result = (_savedData!['result'] is num)
        ? (_savedData!['result'] as num).toDouble()
        : null;
    if (entries.isEmpty && result == null) return const SizedBox.shrink();

    return Builder(
      builder: (context) {
        final tokens = context.tokens;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text('Saved calculation', style: tokens.headingSmall),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...entries.map((e) {
                      if (_isCGPA) {
                        final sem = e['semester'] ?? e['subject'] ?? '';
                        final gpaVal = e['gpa'];
                        double? gpa;
                        if (gpaVal is num) {
                          gpa = gpaVal.toDouble();
                        } else {
                          final gradeLetter = e['grade'];
                          if (gradeLetter is String) {
                            gpa = kGradePoints[gradeLetter];
                          }
                        }
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                  child: Text(sem.toString(),
                                      style: tokens.bodyMedium)),
                              if (gpa != null) ...[
                                const SizedBox(width: 8),
                                Text('GPA: ${gpa.toStringAsFixed(2)}',
                                    style: tokens.bodyMedium),
                              ],
                            ],
                          ),
                        );
                      } else {
                        final subj = e['subject'] ?? '';
                        final creds = e['credits'];
                        final grade = e['grade'] ?? '';
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                  child: Text(subj.toString(),
                                      style: tokens.bodyMedium)),
                              if (creds != null) ...[
                                const SizedBox(width: 8),
                                Text('Credits: ${creds.toString()}',
                                    style: tokens.bodyMedium),
                              ],
                              const SizedBox(width: 8),
                              Text('Grade: ${grade.toString()}',
                                  style: tokens.bodyMedium),
                            ],
                          ),
                        );
                      }
                    }),
                    if (result != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                            '${_isCGPA ? "CGPA" : "SGPA"}: ${result.toStringAsFixed(2)}',
                            style: tokens.bodyLarge
                                .copyWith(fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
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
    final theme = Theme.of(context);
    final tokens = context.tokens;

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        leading: const AppBackButton(),
        title: Text(
          _isCGPA ? "CGPA Calculator" : "SGPA Calculator",
          style: tokens.headingXL.copyWith(fontSize: 30),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('SGPA', style: tokens.labelMedium),
                Switch(
                  value: _isCGPA,
                  activeColor: theme.colorScheme.primary,
                  onChanged: (value) {
                    setState(() {
                      _isCGPA = value;
                      _clearForm();
                    });
                    _loadSaved();
                  },
                ),
                Text('CGPA', style: tokens.labelMedium),
              ],
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: _subjectControllers.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Wrap(
                        spacing: fieldSpacing,
                        runSpacing: fieldSpacing,
                        crossAxisAlignment: WrapCrossAlignment.start,
                        children: [
                          SizedBox(
                            width: subjectWidth,
                            child: TextFormField(
                              controller: _subjectControllers[index],
                              decoration: _compactDecoration(
                                  _isCGPA ? "Semester" : "Subject Name"),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return _isCGPA
                                      ? "Enter semester"
                                      : "Enter subject name";
                                }
                                return null;
                              },
                            ),
                          ),
                          if (_isCGPA)
                            SizedBox(
                              width: creditWidth,
                              child: TextFormField(
                                controller: _creditControllers[index],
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
                            )
                          else ...[
                            SizedBox(
                              width: creditWidth,
                              child: TextFormField(
                                controller: _creditControllers[index],
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: _compactDecoration("Credits"),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return "Enter credits";
                                  }
                                  if (double.tryParse(value) == null) {
                                    return "Enter valid number";
                                  }
                                  return null;
                                },
                              ),
                            ),
                            SizedBox(
                              width: gradeWidth,
                              child: DropdownButtonFormField<String>(
                                value: _selectedGrades[index],
                                decoration: _compactDecoration("Grade"),
                                isDense: true,
                                items: kGradePoints.keys
                                    .map(
                                      (g) => DropdownMenuItem<String>(
                                        value: g,
                                        child: Text(
                                            '$g (${kGradePoints[g]!.toStringAsFixed(0)})'),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedGrades[index] = value;
                                  });
                                },
                                validator: (value) =>
                                    value == null ? "Select grade" : null,
                              ),
                            ),
                          ],
                          SizedBox(
                            width: 36,
                            height: 40,
                            child: IconButton(
                              icon: Icon(Icons.remove_circle,
                                  color: theme.colorScheme.error),
                              iconSize: 20,
                              padding: EdgeInsets.zero,
                              onPressed: () => _removeSubject(index),
                              splashRadius: 18,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (_calculatedResult != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Text(
                    '${_isCGPA ? "CGPA" : "SGPA"}: ${_calculatedResult!.toStringAsFixed(2)}',
                    style: tokens.headingMedium,
                  ),
                ),
              Wrap(
                spacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: _addSubject,
                    icon: const Icon(Icons.add),
                    label: Text(_isCGPA ? "Add Semester" : "Add Subject"),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        _calculate();
                      }
                    },
                    icon: const Icon(Icons.calculate),
                    label: Text("Calculate ${_isCGPA ? 'CGPA' : 'SGPA'}"),
                  ),
                ],
              ),
              _buildSavedSection(),
            ],
          ),
        ),
      ),
    );
  }
}
