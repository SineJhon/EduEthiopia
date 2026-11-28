import 'quiz_models.dart';

/// Chapter 8 — Introduction to Life Skills (30 questions).
const QuizUnit psychCh8IntroductionToLifeSkills = QuizUnit(
  unitId: 'psych_ch8_introduction_to_life_skills',
  title: 'Chapter 8 - Introduction to Life Skills',
  readingPassage: null,
  questions: [
    QuizQuestion(
      id: 'PSY8-Q01',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-1',
      type: 'multiple_choice',
      difficulty: 'easy',
      question: 'The World Health Organization defines life skills as:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Abilities for adaptive, positive behavior to meet life\'s demands',
        ),
        QuizOption(
          id: 'b',
          text: 'A set of academic qualifications needed to get a good job',
        ),
        QuizOption(
          id: 'c',
          text: 'Practical skills that are used only at the workplace',
        ),
        QuizOption(
          id: 'd',
          text: 'Knowledge of subject matter learned in formal schools',
        ),
      ],
      correctOptionId: 'a',
      explanation: 'WHO: \'abilities for adaptive and positive behavior that enable individuals to deal effectively with the demands and challenges of everyday life\'.',
      sourcePage: 98,
    ),
    QuizQuestion(
      id: 'PSY8-Q02',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-1',
      type: 'multiple_choice',
      difficulty: 'hard',
      question: 'UNICEF\'s definition of life skills addresses a balance of which three areas?',
      options: [
        QuizOption(id: 'a', text: 'Home, work and society'),
        QuizOption(id: 'b', text: 'Self, others and the world'),
        QuizOption(id: 'c', text: 'Knowledge, attitude and skills'),
        QuizOption(id: 'd', text: 'Thinking, feeling and acting'),
      ],
      correctOptionId: 'c',
      explanation: 'UNICEF defines life skills as behavioral change designed to address a balance of knowledge, attitude and skills.',
      sourcePage: 98,
    ),
    QuizQuestion(
      id: 'PSY8-Q03',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-1',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'According to the module, life skills help young people to:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Gain employment opportunities and nothing else',
        ),
        QuizOption(
          id: 'b',
          text: 'Replace their academic qualifications completely',
        ),
        QuizOption(
          id: 'c',
          text: 'Avoid all everyday challenges and hardships',
        ),
        QuizOption(
          id: 'd',
          text: 'Promote mental well-being and competence in facing life',
        ),
      ],
      correctOptionId: 'd',
      explanation: 'With educational qualifications, life skills prepare students for educational and employment opportunities.',
      sourcePage: 98,
    ),
    QuizQuestion(
      id: 'PSY8-Q04',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Critical thinking as a life skill involves:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Knowing and understanding one\'s own strengths and weaknesses',
        ),
        QuizOption(
          id: 'b',
          text: 'Choosing among several possible courses of action',
        ),
        QuizOption(
          id: 'c',
          text: 'Believing in one\'s ability to perform alone or in public',
        ),
        QuizOption(
          id: 'd',
          text: 'Thinking effectively, judging independently and solving problems',
        ),
      ],
      correctOptionId: 'd',
      explanation: 'It also involves assessing information and arguments in social contexts and making life decisions.',
      sourcePage: 99,
    ),
    QuizQuestion(
      id: 'PSY8-Q05',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Self-confidence is best defined as:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Trust in one\'s own abilities, capacities and judgments',
        ),
        QuizOption(
          id: 'b',
          text: 'Knowledge of one\'s own strengths and weaknesses',
        ),
        QuizOption(
          id: 'c',
          text: 'The overall attitude one holds toward oneself',
        ),
        QuizOption(
          id: 'd',
          text: 'Attending to communication with thoughtful attention',
        ),
      ],
      correctOptionId: 'a',
      explanation: 'Self-esteem is the overall attitude toward oneself; self-awareness is knowledge of strengths and weaknesses.',
      sourcePage: 99,
    ),
    QuizQuestion(
      id: 'PSY8-Q06',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'hard',
      question: 'Which pairing of life skill and definition is correct?',
      options: [
        QuizOption(
          id: 'a',
          text: 'Self-esteem â€“ knowledge of one\'s strengths and weaknesses',
        ),
        QuizOption(
          id: 'b',
          text:
              'Self-confidence â€“ perceiving oneself positively or negatively',
        ),
        QuizOption(
          id: 'c',
          text: 'Self-awareness â€“ trust in one\'s abilities',
        ),
        QuizOption(
          id: 'd',
          text:
              'Self-awareness â€“ knowledge of one\'s strengths and weaknesses',
        ),
      ],
      correctOptionId: 'd',
      explanation: 'Self-awareness involves monitoring one\'s inner world; self-esteem is how positively or negatively we perceive ourselves.',
      sourcePage: 99,
    ),
    QuizQuestion(
      id: 'PSY8-Q07',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Decision-making is described as:',
      options: [
        QuizOption(
          id: 'a',
          text: 'The social ties that exist between two or more people',
        ),
        QuizOption(
          id: 'b',
          text: 'Identifying a gap between an actual and a desired state',
        ),
        QuizOption(
          id: 'c',
          text: 'Choosing, carrying out and judging one of several actions',
        ),
        QuizOption(
          id: 'd',
          text: 'Confronting negative influences from group members',
        ),
      ],
      correctOptionId: 'c',
      explanation: 'Problem solving is the process of identifying and resolving a gap between actual and desired state.',
      sourcePage: 100,
    ),
    QuizQuestion(
      id: 'PSY8-Q08',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Problem solving as a life skill involves:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Choosing one course of action out of several options',
        ),
        QuizOption(
          id: 'b',
          text: 'Finding the gap between actual and desired states and acting',
        ),
        QuizOption(
          id: 'c',
          text: 'Knowing the rights and duties of individuals and nations',
        ),
        QuizOption(
          id: 'd',
          text: 'Resisting negative influences from group members',
        ),
      ],
      correctOptionId: 'b',
      explanation: 'Decision-making selects among alternatives; problem solving resolves a discrepancy.',
      sourcePage: 100,
    ),
    QuizQuestion(
      id: 'PSY8-Q09',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Peer pressure resistance as a life skill means:',
      options: [
        QuizOption(id: 'a', text: 'Accepting every suggestion that peers make'),
        QuizOption(
          id: 'b',
          text: 'Confronting negative influences from group members',
        ),
        QuizOption(
          id: 'c',
          text: 'Making friends easily with all kinds of people',
        ),
        QuizOption(id: 'd', text: 'Following the decisions that a group makes'),
      ],
      correctOptionId: 'b',
      explanation: 'It is an individual\'s abilities and skills to confront negative influences from his/her group members.',
      sourcePage: 100,
    ),
    QuizQuestion(
      id: 'PSY8-Q10',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: '\'Knowing rights and duties\' means:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Being skilled at communicating with other people',
        ),
        QuizOption(
          id: 'b',
          text: 'Having the right to ignore many cultural practices',
        ),
        QuizOption(
          id: 'c',
          text: 'Knowing only one\'s own duties and not one\'s rights',
        ),
        QuizOption(
          id: 'd',
          text: 'Understanding what people may do by law or culture',
        ),
      ],
      correctOptionId: 'd',
      explanation: 'It covers rights and duties of individuals, groups, institutions and nations.',
      sourcePage: 100,
    ),
    QuizQuestion(
      id: 'PSY8-Q11',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Interpersonal relationships are best described as:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Rules about how institutions and nations behave',
        ),
        QuizOption(
          id: 'b',
          text: 'The private thoughts and feelings that a person has',
        ),
        QuizOption(
          id: 'c',
          text: 'Social ties or connections between two or more people',
        ),
        QuizOption(
          id: 'd',
          text: 'The relationship a person has with himself or herself',
        ),
      ],
      correctOptionId: 'c',
      explanation: 'They imply discovery or establishment of common ground between people.',
      sourcePage: 100,
    ),
    QuizQuestion(
      id: 'PSY8-Q12',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'hard',
      question: 'Reflective communication involves:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Attending thoughtfully to reflect on one\'s own thinking',
        ),
        QuizOption(
          id: 'b',
          text: 'Speaking at some length without listening to the other',
        ),
        QuizOption(
          id: 'c',
          text: 'Using body language only in place of spoken words',
        ),
        QuizOption(
          id: 'd',
          text: 'Repeating word for word what others have just said',
        ),
      ],
      correctOptionId: 'a',
      explanation: 'It includes reflection on interaction with others.',
      sourcePage: 100,
    ),
    QuizQuestion(
      id: 'PSY8-Q13',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Beyond the ten listed components, the module says that to be effective in life, a person should also develop skills such as ______.',
      options: [
        QuizOption(
          id: 'a',
          text: 'memorizing facts, avoiding feedback and competing',
        ),
        QuizOption(
          id: 'b',
          text: 'expressing views, managing time and listening actively',
        ),
        QuizOption(
          id: 'c',
          text: 'winning arguments, avoiding groups and delegating',
        ),
        QuizOption(id: 'd', text: 'debating, avoiding stress and multitasking'),
      ],
      correctOptionId: 'b',
      explanation: 'The module lists expressing views, challenging stereotypes, thinking creatively, managing time, learning how to learn and listening actively.',
      sourcePage: 99,
    ),
    QuizQuestion(
      id: 'PSY8-Q14',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'hard',
      question:
          'Which is NOT listed as a component of life skills in the module?',
      options: [
        QuizOption(id: 'a', text: 'Decision making'),
        QuizOption(id: 'b', text: 'Peer resistance'),
        QuizOption(id: 'c', text: 'Critical thinking'),
        QuizOption(id: 'd', text: 'Physical strength'),
      ],
      correctOptionId: 'd',
      explanation: 'The ten components include critical thinking, self-confidence, self-awareness, self-esteem, decision making, interpersonal relationships, reflective communication, peer resistance, knowing rights and duties, problem solving.',
      sourcePage: 98,
    ),
    QuizQuestion(
      id: 'PSY8-Q15',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'The main goal of knowing and applying life skills is to:',
      options: [
        QuizOption(
          id: 'a',
          text: 'High academic grades in all of one\'s university courses',
        ),
        QuizOption(
          id: 'b',
          text: 'A smooth and successful life at home, work and in society',
        ),
        QuizOption(
          id: 'c',
          text: 'Avoiding every difficulty that life may bring',
        ),
        QuizOption(
          id: 'd',
          text: 'Replacing the need for formal education altogether',
        ),
      ],
      correctOptionId: 'b',
      explanation: 'Life skills are for living in harmony with ourselves and the world around us.',
      sourcePage: 101,
    ),
    QuizQuestion(
      id: 'PSY8-Q16',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'hard',
      question: 'A mathematics teacher excels in her subject but struggles with family life and colleagues. What does the module use this to show?',
      options: [
        QuizOption(
          id: 'a',
          text: 'Colleagues are always the cause of such problems',
        ),
        QuizOption(
          id: 'b',
          text: 'Subject knowledge alone does not prepare one for life',
        ),
        QuizOption(
          id: 'c',
          text: 'Mathematics teachers do not need any life skills',
        ),
        QuizOption(
          id: 'd',
          text: 'Family life is not related to any skills at all',
        ),
      ],
      correctOptionId: 'b',
      explanation: 'The module says you may not handle life\'s challenges with knowledge of subject matter alone.',
      sourcePage: 101,
    ),
    QuizQuestion(
      id: 'PSY8-Q17',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Life skills development is described as:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Something used for a short while and then dropped',
        ),
        QuizOption(
          id: 'b',
          text: 'Something that is taught only to young people',
        ),
        QuizOption(
          id: 'c',
          text: 'A lifelong process of updating skills and knowledge',
        ),
        QuizOption(
          id: 'd',
          text: 'Something that is learned only while in school',
        ),
      ],
      correctOptionId: 'c',
      explanation: 'We must make them a part of our life, not something we think of for a while and drop.',
      sourcePage: 101,
    ),
    QuizQuestion(
      id: 'PSY8-Q18',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'medium',
      question:
          'Which is NOT mentioned as a context where life skills are applied?',
      options: [
        QuizOption(id: 'a', text: 'Social events'),
        QuizOption(id: 'b', text: 'Military combat training'),
        QuizOption(id: 'c', text: 'The workplace'),
        QuizOption(id: 'd', text: 'Academics'),
      ],
      correctOptionId: 'b',
      explanation:
          'Life skills are applied in academics, workplace and social events.',
      sourcePage: 101,
    ),
    QuizQuestion(
      id: 'PSY8-Q19',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'medium',
      question:
          'Which health area is given in the module as a use of life skills?',
      options: [
        QuizOption(id: 'a', text: 'Hospital management'),
        QuizOption(id: 'b', text: 'Cancer surgery'),
        QuizOption(id: 'c', text: 'HIV/AIDS prevention'),
        QuizOption(id: 'd', text: 'Drug manufacturing'),
      ],
      correctOptionId: 'c',
      explanation: 'Life skills help in prevention of drug use, sexual violence, teenage pregnancy, HIV/AIDS and suicide.',
      sourcePage: 101,
    ),
    QuizQuestion(
      id: 'PSY8-Q20',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'hard',
      question: 'What do life skills enable in decision making?',
      options: [
        QuizOption(
          id: 'a',
          text: 'Exploring alternatives and weighing pros and cons',
        ),
        QuizOption(
          id: 'b',
          text: 'Delaying every decision for as long as possible',
        ),
        QuizOption(
          id: 'c',
          text: 'Avoiding choices that look difficult to make',
        ),
        QuizOption(
          id: 'd',
          text: 'Following whatever decisions other people make',
        ),
      ],
      correctOptionId: 'a',
      explanation: 'One is able to make rational decisions in solving each problem as it arises.',
      sourcePage: 101,
    ),
    QuizQuestion(
      id: 'PSY8-Q21',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'hard',
      question: 'A student explains to a friend the difference between hearing and listening to avoid misunderstandings. Which life skill benefit is shown?',
      options: [
        QuizOption(id: 'a', text: 'Goal setting'),
        QuizOption(id: 'b', text: 'Time management'),
        QuizOption(id: 'c', text: 'Anger management'),
        QuizOption(id: 'd', text: 'Effective communication'),
      ],
      correctOptionId: 'd',
      explanation: 'Life skills enable effective communication, including differentiating hearing from listening.',
      sourcePage: 102,
    ),
    QuizQuestion(
      id: 'PSY8-Q22',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'hard',
      question: 'Which is NOT listed as an effect of developing life skills?',
      options: [
        QuizOption(id: 'a', text: 'Increased violent behavior'),
        QuizOption(id: 'b', text: 'Improved classroom behavior'),
        QuizOption(id: 'c', text: 'Increased pro-social behavior'),
        QuizOption(id: 'd', text: 'Improved self-image'),
      ],
      correctOptionId: 'a',
      explanation: 'Developing life skills lessens violent behavior.',
      sourcePage: 103,
    ),
    QuizQuestion(
      id: 'PSY8-Q23',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Which effect of life skills is stated in the module?',
      options: [
        QuizOption(
          id: 'a',
          text: 'Lowered interest in learning new things in class',
        ),
        QuizOption(
          id: 'b',
          text: 'Decreased self-awareness and a poorer self-image',
        ),
        QuizOption(
          id: 'c',
          text: 'Improved constructive conflict resolution with peers',
        ),
        QuizOption(
          id: 'd',
          text: 'More impulsive behavior in many social settings',
        ),
      ],
      correctOptionId: 'c',
      explanation: 'Others include gains in self-control, coping with anxiety and impulse control.',
      sourcePage: 103,
    ),
    QuizQuestion(
      id: 'PSY8-Q24',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Besides health, life skills are said to extend in importance to which areas?',
      options: [
        QuizOption(
          id: 'a',
          text: 'Cooperation, citizenship and networking skills',
        ),
        QuizOption(
          id: 'b',
          text: 'Consumer, environmental and peace education',
        ),
        QuizOption(
          id: 'c',
          text: 'Time management, goal setting and test taking',
        ),
        QuizOption(
          id: 'd',
          text: 'Self-esteem, self-control and anger management',
        ),
      ],
      correctOptionId: 'b',
      explanation: 'The module lists consumer education, environmental education and peace education (or education for development, livelihood and income generation). The other options list life-skill components or categories, not application areas.',
      sourcePage: 101,
    ),
    QuizQuestion(
      id: 'PSY8-Q25',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-1',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Which definition of life skills is attributed to UNICEF?',
      options: [
        QuizOption(
          id: 'a',
          text: 'A behavioral change approach balancing knowledge, attitude and skills',
        ),
        QuizOption(
          id: 'b',
          text: 'Abilities for adaptive and positive behavior that meet life\'s demands',
        ),
        QuizOption(
          id: 'c',
          text: 'A set of abilities for studying and passing examinations',
        ),
        QuizOption(
          id: 'd',
          text: 'Competencies that help identify skills and set career learning goals',
        ),
      ],
      correctOptionId: 'a',
      explanation: 'WHO\'s definition is \'abilities for adaptive and positive behavior\'; UNICEF\'s is the \'behavioral change or behavioral development approach\' balancing knowledge, attitude and skills.',
      sourcePage: 98,
    ),
    QuizQuestion(
      id: 'PSY8-Q26',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-1',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'Students who understand and use life skills, together with their qualifications, will be:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Better placed to benefit from education and jobs',
        ),
        QuizOption(
          id: 'b',
          text: 'Exempt from taking the usual academic examinations',
        ),
        QuizOption(
          id: 'c',
          text: 'Employed immediately after they finish their school years',
        ),
        QuizOption(
          id: 'd',
          text: 'Unaffected by any of life\'s many challenges',
        ),
      ],
      correctOptionId: 'a',
      explanation:
          'This is the module\'s statement about life skills and opportunity.',
      sourcePage: 98,
    ),
    QuizQuestion(
      id: 'PSY8-Q27',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-2',
      type: 'multiple_choice',
      difficulty: 'medium',
      question: 'A student plans to live peacefully with dorm mates, teachers and the community. Which is the best summary?',
      options: [
        QuizOption(id: 'a', text: 'She is applying only her academic skills'),
        QuizOption(id: 'b', text: 'She is following only a survival instinct'),
        QuizOption(
          id: 'c',
          text: 'She is applying life skills to social relationships',
        ),
        QuizOption(
          id: 'd',
          text: 'She is avoiding every conflict that may arise',
        ),
      ],
      correctOptionId: 'c',
      explanation: 'Life skills help us live in harmony with the people and entities around us.',
      sourcePage: 101,
    ),
    QuizQuestion(
      id: 'PSY8-Q28',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'hard',
      question: 'A student can honestly say what she is good at and what she struggles with. Which life skill is this?',
      options: [
        QuizOption(id: 'a', text: 'Decision making'),
        QuizOption(id: 'b', text: 'Self-esteem'),
        QuizOption(id: 'c', text: 'Self-awareness'),
        QuizOption(id: 'd', text: 'Problem solving'),
      ],
      correctOptionId: 'c',
      explanation: 'Self-awareness is knowledge and understanding of one\'s strengths and weaknesses.',
      sourcePage: 99,
    ),
    QuizQuestion(
      id: 'PSY8-Q29',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'hard',
      question: 'A student feels very good about herself overall and values herself positively. Which life skill is this?',
      options: [
        QuizOption(id: 'a', text: 'Reflective communication'),
        QuizOption(id: 'b', text: 'Self-awareness'),
        QuizOption(id: 'c', text: 'Critical thinking'),
        QuizOption(id: 'd', text: 'Self-esteem'),
      ],
      correctOptionId: 'd',
      explanation:
          'Self-esteem is how positively or negatively we perceive ourselves.',
      sourcePage: 99,
    ),
    QuizQuestion(
      id: 'PSY8-Q30',
      unitId: 'psych_ch8_introduction_to_life_skills',
      topicId: 'psych-ch8-sec-8-3',
      type: 'multiple_choice',
      difficulty: 'medium',
      question:
          'Self-esteem differs from self-confidence in that self-esteem is:',
      options: [
        QuizOption(
          id: 'a',
          text: 'Belief in ability, while confidence is overall attitude',
        ),
        QuizOption(id: 'b', text: 'The same as self-confidence'),
        QuizOption(
          id: 'c',
          text: 'Knowledge of strengths, while confidence is knowledge of weaknesses',
        ),
        QuizOption(
          id: 'd',
          text: 'Overall attitude toward oneself, while confidence is belief in one\'s ability',
        ),
      ],
      correctOptionId: 'd',
      explanation: 'Self-confidence is the degree to which one can rely on one\'s ability.',
      sourcePage: 99,
    ),
  ],
);
