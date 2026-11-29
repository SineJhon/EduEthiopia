import 'package:flutter/material.dart';

class GpaCalculatorScreen extends StatefulWidget {
  const GpaCalculatorScreen({this.isAmharic = false, this.onLanguageChanged, super.key});

  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;

  @override
  State<GpaCalculatorScreen> createState() => _GpaCalculatorScreenState();
}

class _GpaCalculatorScreenState extends State<GpaCalculatorScreen> {
  static const _categories = ['Freshman', 'Pre-Engineering', 'Others'];
  static const Map<String, List<_Course>> _coursesByCategory = {
    'Freshman': [
      _Course('Communicative English Language Skills I', 'FLEn-1011', 3),
      _Course('General Physics', 'Phys-1011', 3),
      _Course('General Psychology', 'Psyc-1011', 3),
      _Course('Mathematics for Natural Sciences', 'Math-1011', 3),
      _Course('Critical Thinking', 'LoCT-1011', 3),
      _Course('Physical Fitness', 'SpSc-1011', null, passFail: true),
      _Course('Geography of Ethiopia and the Horn', 'GeES-1011', 3),
    ],
    'Pre-Engineering': [
      _Course('Social Anthropology', 'Anth-1012', 2),
      _Course('Applied Mathematics-I', 'Math-1041', 3),
      _Course('Computer Programming', 'ECEg-2052', 3),
      _Course('Communicative English Language Skills II', 'FLEn-1012', 3),
      _Course('Entrepreneurship', 'MGMT-1012', 3),
      _Course('History of Ethiopia and the Horn', 'Hist-1023', 3),
      _Course('Introduction to Emerging Technologies', 'EmTe-1012', 3),
      _Course('Moral and Civic Education', 'MCiE-1011', 2),
    ],
    'Others': [
      _Course('Social Anthropology', 'Anth-1012', 2),
      _Course('Communicative English Language Skills II', 'FLEn-1012', 3),
      _Course('Entrepreneurship', 'MGMT-1012', 3),
      _Course('General Biology', '', 3),
      _Course('General Chemistry', '', 3),
      _Course('History of Ethiopia and the Horn', 'Hist-1023', 3),
      _Course('Introduction to Emerging Technologies', 'EmTe-1012', 3),
      _Course('Moral and Civic Education', 'MCiE-1011', 2),
    ],
  };

  String _selectedCategory = 'Freshman';
  final Map<String, TextEditingController> _markControllers = {};
  double? _calculatedGpa;
  int? _calculatedCourses;

  List<_Course> get _courses => _coursesByCategory[_selectedCategory]!;
  String _courseKey(_Course course) => course.code.isEmpty ? course.name : course.code;

  IconData get _categoryIcon => switch (_selectedCategory) {
    'Pre-Engineering' => Icons.construction_rounded,
    'Others' => Icons.account_balance_rounded,
    _ => Icons.school_rounded,
  };

  @override
  void initState() {
    super.initState();
    for (final course in _coursesByCategory.values.expand((courses) => courses)) {
      _markControllers.putIfAbsent(_courseKey(course), TextEditingController.new);
    }
  }

  @override
  void dispose() {
    for (final controller in _markControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  _Grade? _gradeFor(_Course course) {
    if (course.passFail) return null;
    final mark = double.tryParse(_markControllers[_courseKey(course)]!.text);
    if (mark == null || mark < 0 || mark > 100) return null;
    if (mark >= 90) return const _Grade('A+', 4.0);
    if (mark >= 85) return const _Grade('A', 4.0);
    if (mark >= 80) return const _Grade('A-', 3.75);
    if (mark >= 75) return const _Grade('B+', 3.5);
    if (mark >= 70) return const _Grade('B', 3.0);
    if (mark >= 65) return const _Grade('B-', 2.75);
    if (mark >= 60) return const _Grade('C+', 2.5);
    if (mark >= 50) return const _Grade('C', 2.0);
    if (mark >= 45) return const _Grade('C-', 1.75);
    if (mark >= 35) return const _Grade('D', 1.0);
    return const _Grade('F', 0.0);
  }

  String? _fitnessResult(_Course course) {
    final mark = double.tryParse(_markControllers[_courseKey(course)]!.text);
    if (mark == null || mark < 0 || mark > 100) return null;
    return mark >= 50 ? 'P' : 'F';
  }

  void _calculateGpa() {
    var totalGradePoints = 0.0;
    var creditsTaken = 0;
    var completedCourses = 0;
    for (final course in _courses) {
      if (course.creditHours == null) continue;
      final mark = double.tryParse(_markControllers[_courseKey(course)]!.text);
      if (mark == null || mark < 0 || mark > 100) continue;
      totalGradePoints += _gradeFor(course)!.points * course.creditHours!;
      creditsTaken += course.creditHours!;
      completedCourses++;
    }
    setState(() {
      _calculatedGpa = creditsTaken == 0 ? null : totalGradePoints / creditsTaken;
      _calculatedCourses = completedCourses;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('GPA Calculator', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          PopupMenuButton<String>(
            tooltip: _selectedCategory,
            position: PopupMenuPosition.under,
            constraints: const BoxConstraints(minWidth: 210, maxWidth: 210),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (category) => setState(() {
              _selectedCategory = category;
              _calculatedGpa = null;
              _calculatedCourses = null;
            }),
            itemBuilder: (context) => _categories.map((category) {
              final selected = _selectedCategory == category;
              final icon = switch (category) {
                'Pre-Engineering' => Icons.construction_rounded,
                'Others' => Icons.account_balance_rounded,
                _ => Icons.school_rounded,
              };
              return PopupMenuItem<String>(
                value: category,
                height: 54,
                child: Row(children: [
                  Icon(icon, size: 19, color: selected ? colors.primary : colors.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Expanded(child: Text(category, style: TextStyle(fontWeight: selected ? FontWeight.w900 : FontWeight.w600))),
                  if (selected) Icon(Icons.check_circle_rounded, size: 18, color: colors.primary),
                ]),
              );
            }).toList(),
            child: Container(
              height: 40,
              constraints: const BoxConstraints(minWidth: 104, maxWidth: 126),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Icon(_categoryIcon, size: 16, color: colors.primary),
                const SizedBox(width: 6),
                Expanded(child: Text(
                  _selectedCategory == 'Pre-Engineering' ? 'Pre-Eng.' : _selectedCategory,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: colors.onSurface),
                )),
                Icon(Icons.expand_more_rounded, size: 16, color: colors.primary),
              ]),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
          children: [
            for (var i = 0; i < _courses.length; i++) _buildCourseCard(context, i),
            const SizedBox(height: 4),
            FilledButton.icon(
              onPressed: _calculateGpa,
              icon: const Icon(Icons.calculate_rounded),
              label: const Text('Calculate GPA'),
            ),
            if (_calculatedGpa != null) ...[
              const SizedBox(height: 12),
              Card(
                color: colors.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Icon(Icons.auto_graph_rounded, color: colors.onPrimaryContainer, size: 28),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Your GPA', style: TextStyle(color: colors.onPrimaryContainer, fontWeight: FontWeight.w700)),
                      Text(_calculatedGpa!.toStringAsFixed(2), style: TextStyle(color: colors.onPrimaryContainer, fontSize: 30, fontWeight: FontWeight.w900)),
                      Text('Based on $_calculatedCourses graded courses', style: TextStyle(color: colors.onPrimaryContainer)),
                    ])),
                  ]),
                ),
              ),
            ] else if (_calculatedCourses == 0) ...[
              const SizedBox(height: 10),
              const Text('Enter at least one valid mark to calculate GPA.', textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCourseCard(BuildContext context, int index) {
    final course = _courses[index];
    final grade = _gradeFor(course);
    final fitnessResult = course.passFail ? _fitnessResult(course) : null;
    final colors = Theme.of(context).colorScheme;
    final badgeStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: colors.onSurfaceVariant,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              course.name,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            if (course.code.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                course.code,
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    course.passFail ? 'Pass / fail' : '${course.creditHours} credits',
                    style: badgeStyle,
                  ),
                ),
                const Spacer(),
                Container(
                  constraints: const BoxConstraints(minWidth: 54),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: grade == null ? colors.surfaceContainerLow : colors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Text(course.passFail ? 'Result' : 'Grade', style: badgeStyle.copyWith(fontSize: 10)),
                      const SizedBox(height: 2),
                      Text(
                        course.passFail ? (fitnessResult ?? '—') : (grade?.letter ?? '—'),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          color: course.passFail
                              ? (fitnessResult == null
                                    ? colors.onSurfaceVariant
                                    : fitnessResult == 'P'
                                        ? colors.primary
                                        : colors.error)
                              : (grade == null
                                    ? colors.onSurfaceVariant
                                    : colors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _markControllers[_courseKey(course)],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: course.passFail ? 'Mark (P/F)' : 'Mark',
                hintText: 'Enter a mark from 0 to 100',
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Course {
  const _Course(this.name, this.code, this.creditHours, {this.passFail = false});

  final String name;
  final String code;
  final int? creditHours;
  final bool passFail;
}

class _Grade {
  const _Grade(this.letter, this.points);

  final String letter;
  final double points;
}




