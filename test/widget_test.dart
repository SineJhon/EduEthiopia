// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eduethiopia/app.dart';
import 'package:eduethiopia/core/final_exam_catalog.dart';
import 'package:eduethiopia/core/mid_exam_catalog.dart';
import 'package:eduethiopia/core/theme/app_theme.dart';
import 'package:eduethiopia/core/study_notes_catalog.dart';
import 'package:eduethiopia/features/auth/ai/ai_assistant_screen.dart';
import 'package:eduethiopia/features/auth/auth_screen.dart';
import 'package:eduethiopia/features/dashboard/dashboard_screen.dart';
import 'package:eduethiopia/features/modules/communicative_english_notes_screen.dart';
import 'package:eduethiopia/features/modules/learning_module_screen.dart';
import 'package:eduethiopia/features/modules/pdf_reader_screen.dart';
import 'package:eduethiopia/features/modules/practice/quiz_data.dart';
import 'package:eduethiopia/features/modules/practice/quiz_screen.dart';

const _screenCaptureProtectionChannel = MethodChannel(
  'com.example.eduethiopia/screen_capture_protection',
);
final List<bool> _screenCaptureProtectionStates = [];

void main() {
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_screenCaptureProtectionChannel, (
          call,
        ) async {
          final arguments = call.arguments as Map<Object?, Object?>;
          _screenCaptureProtectionStates.add(arguments['enabled'] as bool);
          return null;
        });
  });

  testWidgets('AI assistant header stays compact and localizes its controls', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AiAssistantScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Study assistant'), findsOneWidget);
    expect(tester.getSize(find.byType(AppBar)).height, lessThanOrEqualTo(56));
    expect(find.text('Your personal study guide'), findsNothing);
    expect(find.byTooltip('Start over'), findsOneWidget);

    await tester.tap(find.byTooltip('ወደ አማርኛ ቀይር'));
    await tester.pumpAndSettle();

    expect(find.text('የጥናት እገዛ'), findsOneWidget);
    expect(
      find.text(
        'ሰላም! ስለ ማንኛውም የትምህርት ርዕስ ይጠይቁ። በማስታወሻዎችና በልምምድ ጥያቄዎች ውስጥ ፈልጌ ተዛማጅ ይዘቱንና ምንጩን አሳያለሁ።',
      ),
      findsOneWidget,
    );
    expect(find.text('ፍሬሽማን'), findsOneWidget);
    expect(find.text('ፕሪ-ኢንጂነሪንግ'), findsOneWidget);
    expect(find.text('ሌሎች'), findsOneWidget);
    expect(find.byTooltip('ከመጀመሪያ ጀምር'), findsOneWidget);
    expect(find.byTooltip('ወደ ጨለማ ገጽታ ቀይር'), findsOneWidget);

    await tester.tap(find.text('ፍሬሽማን'));
    await tester.pumpAndSettle();
    expect(find.text('ጥሩ። በየትኛው ትምህርት ላግዝዎ?'), findsOneWidget);
  });

  testWidgets('AI assistant searches notes and question banks', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AiAssistantScreen()));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'In psychology, what is learning and how does practice affect it?',
    );
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('relatively permanent change in behavior'),
      findsOneWidget,
    );
    expect(find.textContaining('Source: General Psychology'), findsWidgets);

    await tester.enterText(
      find.byType(TextField),
      'In Pavlov\'s experiment, which is the unconditioned stimulus?',
    );
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Correct answer: Food'), findsOneWidget);
    expect(find.textContaining('Question bank • page 41'), findsOneWidget);
    expect(find.text('Explain more'), findsOneWidget);
    expect(find.text('Open notes'), findsOneWidget);
    expect(find.text('Videos'), findsOneWidget);
    expect(find.text('Modules'), findsOneWidget);
    expect(find.text('Practice questions'), findsOneWidget);

    await tester.tap(find.text('Explain more'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Correct answer: Food'), findsOneWidget);

    await tester.ensureVisible(find.text('Videos').last);
    await tester.tap(find.text('Videos').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Choose a subject first to open its learning resources.'),
      findsOneWidget,
    );
    expect(find.byType(LearningModuleScreen), findsNothing);
  });

  testWidgets('AI resource actions open the selected subject', (
    WidgetTester tester,
  ) async {
    Future<void> startPsychologyAssistant(String key) async {
      await tester.pumpWidget(
        MaterialApp(key: ValueKey(key), home: const AiAssistantScreen()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Freshman'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('General Psychology'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'In psychology, what is learning?',
      );
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
    }

    await startPsychologyAssistant('videos');
    await tester.tap(find.text('Videos: General Psychology'));
    await tester.pumpAndSettle();
    expect(find.text('General Psychology videos'), findsOneWidget);
    expect(
      find.text('Video lessons for this subject are being added.'),
      findsOneWidget,
    );

    await startPsychologyAssistant('notes');
    await tester.tap(find.text('Notes: General Psychology'));
    await tester.pumpAndSettle();
    expect(find.text('General Psychology'), findsOneWidget);
    expect(find.text('Chapter 1'), findsOneWidget);

    await startPsychologyAssistant('modules');
    await tester.tap(find.text('Module: General Psychology'));
    await tester.pumpAndSettle();
    expect(find.text('General Psychology'), findsWidgets);
    expect(find.text('Communicative English Language Skills'), findsNothing);
  });

  testWidgets('welcome screen displays the Edu Ethiopia entry point', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const EduEthiopiaApp());
    await tester.pumpAndSettle();

    expect(find.text('Prepare for the department you want.'), findsOneWidget);
    expect(find.text('Start learning'), findsOneWidget);
    expect(find.text('FRESHMAN • PRE-ENGINEERING • OTHERS'), findsOneWidget);
    expect(find.text('Modules'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Videos'), findsOneWidget);
    expect(find.text('Mid and Finals'), findsOneWidget);
    expect(find.text('COC'), findsOneWidget);
    expect(find.text('AI Assistant'), findsOneWidget);

    await tester.tap(find.text('አማርኛ'));
    await tester.pump();

    expect(find.text('የሚፈልጉትን ዲፓርትመንት ለማግኘት ይዘጋጁ።'), findsOneWidget);
  });

  testWidgets('authentication form shows live checklist and validates required signup fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AuthScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign up').first);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('password-requirements-checklist')),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Create account'));
    expect(
      tester
          .widget<FilledButton>(
            find.ancestor(
              of: find.text('Create account'),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNull,
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(2), 'Example1!');
    await tester.enterText(fields.at(3), 'Example1!');
    await tester.pump();

    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Choose your university'), findsWidgets);
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('authentication header controls receive taps', (
    WidgetTester tester,
  ) async {
    AppThemeController.isDark.value = false;
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: '/auth',
        routes: {
          '/': (_) => const SizedBox(),
          '/auth': (_) => const AuthScreen(),
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('አማርኛ'));
    await tester.pump();
    expect(find.text('ግባ'), findsOneWidget);

    await tester.tap(find.byTooltip('Switch to dark theme'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to light theme'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsNothing);

    AppThemeController.isDark.value = false;
  });

  testWidgets('dashboard preview shows the core study areas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Modules'), findsWidgets);
    expect(find.text('Notes'), findsWidgets);
    expect(find.text('Videos'), findsOneWidget);
    expect(find.text('Mid Exams'), findsOneWidget);
    expect(find.text('Final Exams'), findsOneWidget);
    expect(find.text('Practice Questions'), findsOneWidget);
    expect(find.text('COC Exams'), findsOneWidget);
    expect(find.text('Study & Learning'), findsOneWidget);
    expect(find.text('Exam Preparation'), findsOneWidget);
    expect(find.text('Student Tools'), findsOneWidget);
    expect(find.text('AI Assistant'), findsOneWidget);
    expect(find.byTooltip('Menu'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('University'), findsOneWidget);
  });

  testWidgets('dashboard profile card fits long student details', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: DashboardScreen(
          userName: 'Ayu Tesfaye Mekonnen',
          university: 'Addis Ababa University',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('WELCOME BACK'), findsOneWidget);
    expect(find.text('Ayu Tesfaye Mekonnen'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('ወደ አማርኛ ቀይር'));
    await tester.pumpAndSettle();
    expect(find.text('እንኳን ደህና መጡ'), findsOneWidget);
    expect(find.text('ጥናት እና ትምህርት'), findsOneWidget);
    expect(find.text('የፈተና ዝግጅት'), findsOneWidget);
    expect(find.text('የተማሪ መሳሪያዎች'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('learning sections render in light and dark themes', (
    WidgetTester tester,
  ) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      for (final module in LearningModule.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: LearningModuleScreen(module: module),
          ),
        );
        await tester.pumpAndSettle();

        if (module == LearningModule.coc) {
          expect(find.text('No content available'), findsOneWidget);
        } else {
          expect(find.byType(ListView), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('exam and practice sections enable screenshot protection', (
    WidgetTester tester,
  ) async {
    for (final module in [
      LearningModule.practice,
      LearningModule.midExams,
      LearningModule.finalExams,
      LearningModule.coc,
    ]) {
      _screenCaptureProtectionStates.clear();
      await tester.pumpWidget(
        MaterialApp(home: LearningModuleScreen(module: module)),
      );
      await tester.pumpAndSettle();
      expect(_screenCaptureProtectionStates, contains(true));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(_screenCaptureProtectionStates.last, isFalse);
    }
  });

  testWidgets('practice quiz questions enable screenshot protection', (
    WidgetTester tester,
  ) async {
    _screenCaptureProtectionStates.clear();
    const subject = 'Communicative English Language Skills';
    await tester.pumpWidget(
      MaterialApp(
        home: QuizScreen(
          subject: subject,
          unit: quizUnitsForSubject(subject).first,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_screenCaptureProtectionStates, contains(true));
    expect(find.text('Submit Answer'), findsOneWidget);
  });

  testWidgets('mid exam PDFs do not offer a download action', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfReaderScreen(
          title: 'AMU 2013',
          assetPath: 'assets/mid/Freshman/Communicative English Language Skills/AMU 2013.pdf',
          showDownload: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.byTooltip('Download PDF'), findsNothing);
  });

  testWidgets('Physical Fitness mid exams are listed and open', (
    WidgetTester tester,
  ) async {
    const subject = 'Physical Fitness';
    const files = ['AMU 2017.pdf', 'HU 2011.pdf', 'JU 2012.pdf'];
    expect(MidExamCatalog.filesFor('Freshman', subject), files);
    for (final file in files) {
      final data = await rootBundle.load(
        MidExamCatalog.assetPath('Freshman', subject, file),
      );
      expect(data.lengthInBytes, greaterThan(0));
    }

    await tester.pumpWidget(
      const MaterialApp(
        home: LearningModuleScreen(
          module: LearningModule.midExams,
          category: 'Freshman',
          resumeSubject: subject,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AMU 2017'), findsOneWidget);
    expect(find.text('HU 2011'), findsOneWidget);
    expect(find.text('JU 2012'), findsOneWidget);
    await tester.tap(find.text('AMU 2017'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.byType(PdfReaderScreen), findsOneWidget);
    expect(find.byTooltip('Download PDF'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('final exam papers open for the selected subject', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LearningModuleScreen(
          module: LearningModule.finalExams,
          category: 'Freshman',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Physical Fitness'));
    await tester.pumpAndSettle();

    expect(find.text('AAU'), findsOneWidget);
    expect(find.text('WkU 2014'), findsOneWidget);
    await tester.tap(find.text('AAU'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.byType(PdfReaderScreen), findsOneWidget);
    expect(find.byTooltip('Download PDF'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('final exam papers are scoped to their department', (
    WidgetTester tester,
  ) async {
    final preEngineeringFiles = await FinalExamCatalog.filesFor(
      'Pre-Engineering',
      'C++ Programming',
    );
    final otherDepartmentFiles = await FinalExamCatalog.filesFor(
      'Others',
      'General Biology',
    );

    expect(
      preEngineeringFiles,
      contains('assets/finals/Pre-Engineering/C++ Programming/C++ II.pdf'),
    );
    expect(
      otherDepartmentFiles,
      contains(
        'assets/finals/Others/General Biology/Ju Biology Final Exam.pdf',
      ),
    );
  });

  testWidgets('roadmap final opens directly to its selected subject', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LearningModuleScreen(
          module: LearningModule.finalExams,
          category: 'Others',
          resumeSubject: 'General Biology',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ju Biology Final Exam'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Communicative English integrated notes load offline', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const CommunicativeEnglishNotesScreen(),
                  ),
                ),
                child: const Text('Roadmap'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Roadmap'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(
      find.text('Communicative English Language Skills I'),
      findsOneWidget,
    );
    expect(find.text('Unit 1 - Study Skills'), findsOneWidget);
    expect(find.text('Unit 5 - Population'), findsNothing);
    expect(find.text('1 / 5'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.byKey(const ValueKey('notes-previous-unit')),
          )
          .onPressed,
      isNull,
    );

    expect(
      find.text('1.1 Listening: What is a lecture? and effective note-taking'),
      findsWidgets,
    );
    expect(find.text('Why note-taking matters'), findsOneWidget);
    expect(find.text('TOPICS'), findsNothing);
    expect(find.byKey(const ValueKey('notes-topic-chip-1')), findsNothing);
    expect(find.byType(SelectionArea), findsOneWidget);

    final selectableNote = find.text('Why note-taking matters');
    await tester.ensureVisible(selectableNote);
    await tester.longPress(selectableNote);
    await tester.pump();
    expect(find.text('Copy'), findsOneWidget);

    final highlightButton = find.byTooltip('Highlight as key idea').first;
    await tester.ensureVisible(highlightButton);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(highlightButton);
    await tester.pump();
    expect(find.text('KEY IDEA'), findsOneWidget);

    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('notes-next-unit')))
          .onPressed,
      isNotNull,
    );

    for (var index = 0; index < 4; index++) {
      await tester.tap(find.byKey(const ValueKey('notes-next-unit')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('${index + 2} / 5'), findsOneWidget);
    }
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.text('Unit 5 - Population'), findsOneWidget);
    expect(find.text('Unit 1 - Study Skills'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('notes-previous-unit')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('4 / 5'), findsOneWidget);
    expect(find.text('Unit 4 - Wildlife'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('notes-next-unit')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('5 / 5'), findsOneWidget);
    final exitButton = find.byKey(const ValueKey('notes-exit'));
    expect(find.text('Exit'), findsOneWidget);
    expect(tester.widget<FilledButton>(exitButton).onPressed, isNotNull);
    await tester.tap(exitButton);
    await tester.pumpAndSettle();
    expect(find.text('Roadmap'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('focused unit notes return directly to the roadmap', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => LearningModuleScreen(
                    module: LearningModule.notes,
                    category: 'Pre-Engineering',
                    resumeSubject: 'History of Ethiopia',
                    resumeUnitId: StudyNotesCatalog.unitsFor(
                      'Pre-Engineering',
                      'History of Ethiopia',
                    ).first.id,
                  ),
                ),
              ),
              child: const Text('Roadmap'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Roadmap'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(PdfReaderScreen), findsOneWidget);
    expect(find.text('Unit 1'), findsWidgets);

    Navigator.of(tester.element(find.byType(PdfReaderScreen))).pop();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Roadmap'), findsOneWidget);
  });

  testWidgets('unlabelled unit notes open a Notes-section resource', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => LearningModuleScreen(
                    module: LearningModule.notes,
                    category: 'Freshman',
                    resumeSubject: 'Communicative English Language Skills',
                    resumeUnitId: StudyNotesCatalog.unitsFor(
                      'Freshman',
                      'Communicative English Language Skills',
                    ).first.id,
                  ),
                ),
              ),
              child: const Text('Roadmap'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Roadmap'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.byType(PdfReaderScreen), findsOneWidget);
    expect(find.text('Integrated Study Notes'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(PdfReaderScreen),
        matching: find.text('Active and Passive Voice'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    Navigator.of(tester.element(find.byType(PdfReaderScreen))).pop();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Roadmap'), findsOneWidget);
  });

  testWidgets('dashboard fits a compact phone layout', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('theme icon switches between dark and light actions', (
    WidgetTester tester,
  ) async {
    AppThemeController.isDark.value = false;
    await tester.pumpWidget(const EduEthiopiaApp());
    await tester.pumpAndSettle();

    expect(find.byTooltip('Switch to dark theme'), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to dark theme'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to light theme'), findsOneWidget);

    AppThemeController.isDark.value = false;
  });
}
