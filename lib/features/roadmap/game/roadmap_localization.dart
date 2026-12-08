import 'chapters.dart';
import 'game_rules.dart';

/// Amharic labels and learning content used by the Roadmap experience.
class RoadmapLocalization {
  const RoadmapLocalization(this.isAmharic);

  final bool isAmharic;

  String get title => isAmharic ? 'የትምህርት መንገድ' : 'Roadmap';
  String get journey => isAmharic ? 'የትምህርት ጉዞዎ' : 'YOUR LEARNING JOURNEY';
  String get course => isAmharic ? 'አጠቃላይ ሳይኮሎጂ' : 'General Psychology';
  String get streakTitle => isAmharic ? 'ቀን ተከታታይ' : 'day streak';
  String get streakHint =>
      isAmharic ? 'ተከታታይነቱን ለማስቀጠል በየቀኑ ይግቡ' : 'Claim daily to keep it burning';
  String get dailyQuests => isAmharic ? 'የዕለት ተግባራት' : 'Daily quests';
  String get badges => isAmharic ? 'ሽልማቶች' : 'Badges';
  String get retry =>
      isAmharic ? 'የትምህርት መንገዱን እንደገና ይክፈቱ' : 'Retry loading roadmap';
  String get back => isAmharic ? 'ተመለስ' : 'Back';
  String get continueLabel => isAmharic ? 'ይቀጥሉ' : 'Continue';
  String get switchToLight =>
      isAmharic ? 'ወደ ብርሃን ገጽታ ቀይር' : 'Switch to light theme';
  String get switchToDark =>
      isAmharic ? 'ወደ ጨለማ ገጽታ ቀይር' : 'Switch to dark theme';
  String get gem => isAmharic ? 'አልማዝ' : 'gems';
  String get xpToLevel => isAmharic ? 'XP እስከ ደረጃ' : 'XP to Lv';
  String get ready => isAmharic ? 'ዝግጁ' : 'ready';
  String get locked => isAmharic ? 'ተቆልፏል' : 'Locked';
  String get unlocked => isAmharic ? 'ተከፍቷል' : 'Unlocked';
  String get home => isAmharic ? 'መነሻ' : 'Home';
  String get ranks => isAmharic ? 'ደረጃዎች' : 'Ranks';
  String get profile => isAmharic ? 'መገለጫ' : 'Profile';
  String get activityCenter => isAmharic ? 'የእንቅስቃሴ ማዕከል' : 'Activity Center';
  String get level => isAmharic ? 'ደረጃ' : 'Lv';
  String get todayActivity => isAmharic ? 'የዛሬ እንቅስቃሴ' : "Today's activity";
  String get xpEarned => isAmharic ? 'የተገኘ XP' : 'XP earned';
  String get chaptersDone => isAmharic ? 'የተጠናቀቁ ምዕራፎች' : 'Chapters done';
  String get questsDone => isAmharic ? 'የተጠናቀቁ ተግባራት' : 'Quests claimed';
  String get continueFromLast =>
      isAmharic ? 'ካቆሙበት ይቀጥሉ' : 'Continue from where you left off';
  String get continueLearning =>
      isAmharic ? 'ትምህርቱን ይቀጥሉ' : 'Continue learning';
  String get allChaptersDone =>
      isAmharic ? 'ሁሉም ምዕራፎች ተጠናቀዋል' : 'All chapters completed';
  String get xpGoal => isAmharic ? 'የዛሬ ግብ፦ 50 XP' : 'Daily goal: 50 XP';
  String get questSubtitle => isAmharic
      ? 'የዕለት ግቦችዎን ያጠናቅቁና አልማዝ ያግኙ'
      : 'Finish daily goals to earn gems';
  String get claim => isAmharic ? 'ውሰድ' : 'Claim';
  String get claimed => isAmharic ? 'ተወስዷል' : 'Claimed';
  String get subjectUnits => isAmharic ? 'የትምህርት ክፍሎች' : 'Units';
  String get yourSubjects => isAmharic ? 'ትምህርቶችዎ' : 'Your subjects';
  String get courseSelector => isAmharic ? 'ኮርስ ይምረጡ' : 'Choose a course';
  String get browseCourses => isAmharic ? 'ለመቀየር ይንኩ' : 'Tap to browse courses';
  String get close => isAmharic ? 'ዝጋ' : 'Close';
  String get subjectsAvailable =>
      isAmharic ? 'ትምህርቶች ይገኛሉ' : 'subjects available';
  String get noSubjects =>
      isAmharic ? 'ምንም ትምህርት አልተገኘም' : 'No subjects available';
  String get unitsAvailable => isAmharic ? 'ክፍሎች ይገኛሉ' : 'units available';
  String get checkpointsAvailable => isAmharic ? 'ደረጃዎች' : 'checkpoints';
  String get pathLoadError => isAmharic
      ? 'የትምህርት መንገዱን መጫን አልተቻለም።'
      : 'Could not load this learning path.';
  String get noCheckpoints => isAmharic
      ? 'ለዚህ ትምህርት ደረጃዎች የሉም።'
      : 'No checkpoints are available for this subject.';
  String get integratedNotes => isAmharic ? 'አጠቃላይ ማስታወሻ' : 'INTEGRATED NOTES';
  String get unitNote => isAmharic ? 'የክፍል ማስታወሻ' : 'UNIT NOTES';
  String get practiceQuiz => isAmharic ? 'ልምምድ ፈተና' : 'PRACTICE QUIZ';
  String get midExam => isAmharic ? 'የአጋማሽ ፈተና' : 'MID EXAM';
  String get finalExam => isAmharic ? 'የመጨረሻ ፈተና' : 'FINAL EXAM';
  String get completed => isAmharic ? 'ተጠናቋል' : 'COMPLETED';
  String get retryQuiz => isAmharic ? 'እንደገና ይሞክሩ' : 'RETRY';
  String get selectSubject => isAmharic ? 'ትምህርት ይምረጡ' : 'SELECT A SUBJECT';
  String get searchSubjects => isAmharic ? 'ትምህርቶችን ይፈልጉ' : 'Search subjects';
  String get clearSearch => isAmharic ? 'ፍለጋን አጽዳ' : 'Clear search';
  String get noUnitsFound => isAmharic
      ? 'ምንም ክፍል አልተገኘም። ሌላ ቃል ይሞክሩ።'
      : 'No units found. Try a different search.';
  String get noSubjectsFound =>
      isAmharic ? 'ይህን ፍለጋ የሚያሟላ ትምህርት የለም።' : 'No subjects match that search.';
  String get questions => isAmharic ? 'ጥያቄዎች' : 'questions';
  String get readingIncluded => isAmharic ? 'የንባብ ክፍል አለው' : 'reading included';
  String get bestScore => isAmharic ? 'ምርጥ ውጤት' : 'Best';
  String get attempts => isAmharic ? 'ሙከራዎች' : 'attempts';
  String get comingSoon => isAmharic ? 'በቅርቡ' : 'Coming soon';
  String get dailyReward =>
      isAmharic ? 'የዕለት ሽልማት ተወስዷል!' : 'Daily reward claimed!';
  String get questReward =>
      isAmharic ? 'የተግባር ሽልማት ተወስዷል!' : 'Quest reward claimed!';
  String get badgeUnlocked => isAmharic ? 'ሽልማት ተከፍቷል' : 'Badge unlocked';

  String rank(int level, {String department = 'Freshman'}) {
    if (level == 1 && department != 'Freshman') {
      if (!isAmharic) {
        return department == 'Pre-Engineering'
            ? 'Engineering Learner'
            : 'New Learner';
      }
      return department == 'Pre-Engineering' ? 'የኢንጂነሪንግ ተማሪ' : 'አዲስ ተማሪ';
    }
    if (!isAmharic) return rankForLevel(level);
    return switch (level) {
      1 => 'ጀማሪ',
      2 => 'ሁለተኛ ደረጃ',
      3 => 'ሶስተኛ ደረጃ',
      4 => 'ከፍተኛ ደረጃ',
      _ => 'ምሁር',
    };
  }

  String chapterTitle(RoadmapChapter chapter) {
    if (!isAmharic) return chapter.title;
    if (chapter.id == 'integrated_intro') return 'አጠቃላይ መግቢያ';
    final number = int.tryParse(chapter.id.replaceFirst('chapter_', ''));
    return number == null ? chapter.title : 'ምዕራፍ $number';
  }

  String chapterTopic(RoadmapChapter chapter) {
    if (!isAmharic) return chapter.topic;
    return switch (chapter.id) {
      'integrated_intro' => 'አጠቃላይ እይታ',
      'chapter_1' => 'ሳይኮሎጂ ምንድን ነው?',
      'chapter_2' => 'የምርምር ዘዴዎች',
      'chapter_3' => 'ትምህርት እና ልምምድ',
      'chapter_4' => 'ስሜት እና ጭንቀት',
      'chapter_5' => 'ትውስታ',
      _ => chapter.topic,
    };
  }

  String questionPrompt(RoadmapChapter chapter) {
    if (!isAmharic) return chapter.question.prompt;
    return switch (chapter.id) {
      'integrated_intro' => 'በ1879 የመጀመሪያውን የሳይኮሎጂ ላቦራቶሪ የከፈተው ማን ነው?',
      'chapter_1' => 'ሳይኮሎጂ ምንን በሳይንሳዊ ዘዴ ያጠናል?',
      'chapter_2' => 'የምክንያትና ውጤት ግንኙነትን ማሳየት የሚችለው የትኛው ዘዴ ነው?',
      'chapter_3' => 'የፓቭሎቭ ውሾች ምንን አሳዩ?',
      'chapter_4' => 'የመዋጋት ወይም የመሸሽ ምላሽ በየትኛው ይቆጣጠራል?',
      'chapter_5' => 'መረጃን ለጥቂት ሰከንዶች የሚይዘው የትኛው የትውስታ ክፍል ነው?',
      _ => chapter.question.prompt,
    };
  }

  List<String> questionOptions(RoadmapChapter chapter) {
    if (!isAmharic) return chapter.question.options;
    return switch (chapter.id) {
      'integrated_intro' => ['ዊልሄልም ዉንት', 'ሲግመንድ ፍሮይድ', 'ቢ.ኤፍ. ስኪነር'],
      'chapter_1' => ['ህልሞች ብቻ', 'ባህሪና የአእምሮ ሂደቶች', 'የባህሪ ጥያቄዎች'],
      'chapter_2' => ['የጉዳይ ጥናት', 'የዳሰሳ ጥናት', 'ሙከራ'],
      'chapter_3' => ['ክላሲካል ማስተካከያ', 'በግንዛቤ መማር', 'በእይታ መማር'],
      'chapter_4' => ['ፓራሲምፓቴቲክ ስርዓት', 'ሲምፓቴቲክ ስርዓት', 'ሂፖካምፐስ'],
      'chapter_5' => ['የረጅም ጊዜ ትውስታ', 'የሂደት ትውስታ', 'የስሜት ትውስታ'],
      _ => chapter.question.options,
    };
  }

  String questTitle(DailyQuestDefinition quest) {
    if (!isAmharic) return quest.title;
    return switch (quest.id) {
      'finish_one_chapter' => '1 ምዕራፍ ጨርስ',
      'earn_50_xp' => 'ዛሬ 50 XP አግኝ',
      'finish_two_chapters' => '2 ምዕራፎችን ጨርስ',
      'earn_100_xp' => 'ዛሬ 100 XP አግኝ',
      'earn_150_xp' => 'ዛሬ 150 XP አግኝ',
      _ => quest.title,
    };
  }

  String badgeTitle(BadgeDefinition badge) {
    if (!isAmharic) return badge.title;
    return switch (badge.id) {
      'first_step' => 'የመጀመሪያ እርምጃ',
      'on_fire' => 'በጉጉት ላይ',
      'level_2' => 'ደረጃ 2',
      'perfect' => 'ፍጹም',
      'gem_pro' => 'የአልማዝ ባለሙያ',
      'steady_student' => 'ቋሚ ተማሪ',
      'chapter_finisher' => 'ምዕራፍ ጨራሽ',
      'week_warrior' => 'የሳምንት ተዋጊ',
      'fortnight_scholar' => 'የ14 ቀን ምሁር',
      'month_master' => 'የወር አሸናፊ',
      'xp_champion' => 'XP አሸናፊ',
      'xp_legend' => 'XP አፈ ታሪክ',
      'gem_collector' => 'አልማዝ ሰብሳቢ',
      'gem_tycoon' => 'አልማዝ ባለሀብት',
      'star_collector' => 'ኮከብ ሰብሳቢ',
      'perfect_trio' => 'ፍጹም ሶስት',
      _ => badge.title,
    };
  }
}
