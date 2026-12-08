/// A single multiple-choice question in a roadmap chapter.
class RoadmapQuestion {
  const RoadmapQuestion({
    required this.prompt,
    required this.options,
    required this.correctOptionIndex,
  });

  final String prompt;
  final List<String> options;
  final int correctOptionIndex;
}

/// Chapter content is kept separate so instructors can replace questions.
class RoadmapChapter {
  const RoadmapChapter({
    required this.id,
    required this.title,
    required this.iconName,
    required this.topic,
    required this.question,
  });

  final String id;
  final String title;
  final String iconName;
  final String topic;
  final RoadmapQuestion question;
}

const roadmapChapters = <RoadmapChapter>[
  RoadmapChapter(
    id: 'integrated_intro',
    title: 'Integrated Intro',
    iconName: 'book',
    topic: 'Big-picture overview',
    question: RoadmapQuestion(
      prompt: 'Who opened the first psychology lab in 1879?',
      options: ['Wilhelm Wundt', 'Sigmund Freud', 'B.F. Skinner'],
      correctOptionIndex: 0,
    ),
  ),
  RoadmapChapter(
    id: 'chapter_1',
    title: 'Chapter 1',
    iconName: 'bulb',
    topic: 'What is psychology?',
    question: RoadmapQuestion(
      prompt: 'Psychology is the scientific study of…',
      options: [
        'Dreams only',
        'Behavior and mental processes',
        'Personality quizzes',
      ],
      correctOptionIndex: 1,
    ),
  ),
  RoadmapChapter(
    id: 'chapter_2',
    title: 'Chapter 2',
    iconName: 'flask',
    topic: 'Research methods',
    question: RoadmapQuestion(
      prompt: 'Which method can show cause and effect?',
      options: ['Case study', 'Survey', 'Experiment'],
      correctOptionIndex: 2,
    ),
  ),
  RoadmapChapter(
    id: 'chapter_3',
    title: 'Chapter 3',
    iconName: 'target',
    topic: 'Learning and conditioning',
    question: RoadmapQuestion(
      prompt: "Pavlov's dogs demonstrated…",
      options: [
        'Classical conditioning',
        'Insight learning',
        'Observational learning',
      ],
      correctOptionIndex: 0,
    ),
  ),
  RoadmapChapter(
    id: 'chapter_4',
    title: 'Chapter 4',
    iconName: 'heart',
    topic: 'Emotion and stress',
    question: RoadmapQuestion(
      prompt: 'Fight-or-flight is driven by the…',
      options: ['Parasympathetic system', 'Sympathetic system', 'Hippocampus'],
      correctOptionIndex: 1,
    ),
  ),
  RoadmapChapter(
    id: 'chapter_5',
    title: 'Chapter 5',
    iconName: 'cap',
    topic: 'Memory',
    question: RoadmapQuestion(
      prompt: 'Which store holds information for only seconds?',
      options: ['Long-term memory', 'Procedural memory', 'Sensory memory'],
      correctOptionIndex: 2,
    ),
  ),
];
