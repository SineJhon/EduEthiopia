import 'package:shared_preferences/shared_preferences.dart';

class LanguagePreferenceStore {
  static const _amharicKey = 'eduethiopia_preferred_amharic';

  static Future<bool> readIsAmharic() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getBool(_amharicKey) ?? false;
    } on Exception {
      return false;
    }
  }

  static Future<void> saveIsAmharic(bool isAmharic) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_amharicKey, isAmharic);
    } on Exception {
      // Preference persistence failure must not block language switching.
    }
  }
}

class AppStrings {
  const AppStrings(this.isAmharic);

  final bool isAmharic;

  String get brand => 'Edu Ethiopia';
  String get home => isAmharic ? 'መነሻ' : 'Home';
  String get languageLabel => isAmharic ? 'English' : 'አማርኛ';
  String get languageTooltip => isAmharic ? 'Switch to English' : 'ወደ አማርኛ ቀይር';
  String get welcomeEyebrow => isAmharic
      ? 'ፍሬሽማን • ፕሪ-ኢንጂነሪንግ • ሌሎች'
      : 'FRESHMAN • PRE-ENGINEERING • OTHERS';
  String get welcomeTitle => isAmharic
      ? 'የሚፈልጉትን ዲፓርትመንት ለማግኘት ይዘጋጁ።'
      : 'Prepare for the department you want.';
  String get welcomeSubtitle => isAmharic
      ? 'በእውነተኛ ማስታወሻዎች፣ በCOC ፈተናዎች እና በግልጽ የጥናት መንገድ።'
      : 'Real materials, COC exams, and a clear study path to help you move forward.';
  String get freshmanPrep =>
      isAmharic ? 'ፍሬሽማን + ፕሪ-ኢንጂነሪንግ + ሌሎች' : 'Freshman + Pre-Eng. + Others';
  String get cocExams => isAmharic ? 'የCOC ፈተናዎች' : 'COC exams';
  String get realMaterials => isAmharic ? 'እውነተኛ ማስታወሻዎች' : 'Real materials';
  String get notes => isAmharic ? 'ማስታወሻዎች' : 'Notes';
  String get quizzes => isAmharic ? 'ጥያቄዎች' : 'Quizzes';
  String get midExams => isAmharic ? 'ሚድ ፈተና' : 'Mid Exams';
  String get finalExams => isAmharic ? 'የመጨረሻ' : 'Finals';
  String get videos => isAmharic ? 'ቪዲዮዎች' : 'Videos';
  String get aiAssistant => isAmharic ? 'AI እገዛ' : 'AI Assistance';
  String get dashboardTitle => isAmharic ? 'የጥናት ማዕከል' : 'Study hub';
  String get dashboardSubtitle => isAmharic
      ? 'የትምህርት ሞጁሎችዎን እና ማስታወሻዎችዎን ይክፈቱ።'
      : 'Your modules, notes, videos, and exams in one place.';
  String get menu => isAmharic ? 'ምናሌ' : 'Menu';
  String get settings => isAmharic ? 'ቅንብሮች' : 'Settings';
  String get profile => isAmharic ? 'መገለጫ' : 'Profile';
  String get signOut => isAmharic ? 'ውጣ' : 'Sign out';
  String get studyHub => isAmharic ? 'የትምህርት ማዕከል' : 'Study Hub';
  String get editProfile => isAmharic ? 'መገለጫውን ይለወጥ' : 'Edit Profile';
  String get aboutUs => isAmharic ? 'የእኛ መሪንግስ' : 'About Us';
  String get appVersion => isAmharic ? 'ምርመራ መጠን' : 'App Version';
  String get versionOne => '1.0.0';
  String get modules => isAmharic ? 'ሞጁሎች' : 'Modules';
  String get currentValue => isAmharic ? 'የአሁኑ ድርጅት' : 'Current';
  String get newValue => isAmharic ? 'የተቀኘው' : 'New';
  String get saveChanges => isAmharic ? 'ያስቀምጥ ዝግጁ' : 'Save Changes';
  String get cancel => isAmharic ? 'ይዝዉ' : 'Cancel';
  String get exams => isAmharic ? 'ፈተናዎች' : 'Exams';
  String get notesDescription =>
      isAmharic ? 'ኮርስ ማስታወሻዎች እና ምዕራፎች' : 'Course notes and chapters';
  String get modulesDescription =>
      isAmharic ? 'ኮርሶች እና ትምህርቶች' : 'Courses and subjects';
  String get videosDescription =>
      isAmharic ? 'የትምህርት ቪዲዮዎች' : 'Lessons and study videos';
  String get examsDescription =>
      isAmharic ? 'ሚድ፣ ፍጻሜ እና COC' : 'Mid, Final, and COC';

  String get mindMapTitle => isAmharic ? 'የትምህርቶች ሕጂ' : 'Mind Map';
  String get mindMapEyebrow =>
      isAmharic ? 'ትምህርቶችን ይመታቸው' : 'Organize your study';
  String get mindMapHint =>
      isAmharic ? 'ቅጂን ይጫኑ፣ ይመልከቱ።' : 'Tap a branch to explore.';
  String get aiDescription =>
      isAmharic ? 'የትምህርት AI እገዛ' : 'Ask, understand, improve';
  String get settingsTitle => isAmharic ? 'የመተግበሪያ ቅንብሮች' : 'App settings';
  String get modulePreview => isAmharic ? 'የሞጁል ቅድመ እይታ' : 'Module preview';
  String get aiTitle => isAmharic ? 'የትምህርት AI እገዛ' : 'Academic AI Help';
  String get aiNotice => isAmharic
      ? 'ጥያቄዎን ያስገቡ። የAI አገልግሎቱ ከኋላ መሠረተ ልማት ጋር ይገናኛል።'
      : 'Ask a study question. The AI service will connect through the backend.';
  String get askQuestion =>
      isAmharic ? 'ጥያቄዎን ይጻፉ...' : 'Ask a study question...';
  String get continueLabel => isAmharic ? 'መማር ይጀምሩ' : 'Start learning';
  String get authBackendNotice => isAmharic
      ? 'የመግቢያ አገልግሎቱ ከኋላ መሠረተ ልማት ጋር ይገናኛል።'
      : 'Authentication will connect to the secure backend in the next step.';
  String get loginTitle => isAmharic ? 'ወደ መለያዎ ይግቡ' : 'Welcome back';
  String get signupTitle =>
      isAmharic ? 'የተማሪ መለያ ይፍጠሩ' : 'Create your student account';
  String get loginSubtitle => isAmharic
      ? 'የትምህርት ማዕከልዎን ለመቀጠል ይግቡ።'
      : 'Pick up where you left off in your learning journey.';
  String get signupSubtitle => isAmharic
      ? 'ዩኒቨርሲቲዎን ያስመዝግቡ እና የትምህርት ቦታዎን ያዘጋጁ።'
      : 'Tell us where you study so your learning space starts in the right place.';
  String get loginTab => isAmharic ? 'ግባ' : 'Log in';
  String get signupTab => isAmharic ? 'መለያ ፍጠር' : 'Sign up';
  String get fullName => isAmharic ? 'ሙሉ ስም' : 'Full name';
  String get university => isAmharic ? 'ዩኒቨርሲቲ' : 'University';
  String get universityHint =>
      isAmharic ? 'ዩኒቨርሲቲዎን ይምረጡ' : 'Choose your university';
  String get email => isAmharic ? 'የኢሜይል አድራሻ' : 'Email address';
  String get password => isAmharic ? 'የይለፍ ቃል' : 'Password';
  String get forgotPassword => isAmharic ? 'የይለፍ ቃልዎን ረሱ?' : 'Forgot password?';
  String get loginAction => isAmharic ? 'ይግቡ' : 'Log in';
  String get signupAction => isAmharic ? 'መለያ ይፍጠሩ' : 'Create account';
  String get invalidName => isAmharic ? 'ሙሉ ስምዎን ያስገቡ' : 'Enter your full name';
  String get invalidUniversity =>
      isAmharic ? 'ዩኒቨርሲቲዎን ይምረጡ' : 'Choose your university';
  String get invalidEmail =>
      isAmharic ? 'ትክክለኛ ኢሜይል ያስገቡ' : 'Enter a valid email address';
  String get invalidPassword =>
      isAmharic ? 'ቢያንስ 8 ቁምፊዎችን ይጠቀሙ' : 'Use at least 8 characters';
  String get recoveryNotice => isAmharic
      ? 'የይለፍ ቃል መመለሻ በኋላ ይገናኛል።'
      : 'Password recovery will connect to the backend.';

  // ── Shared Auth Validation & Password Reset ───────────────────────────
  String get passwordRequirementsTitle => isAmharic
      ? 'የይለፍ ቃል መስፈርቶች'
      : 'Password requirements';
  String get passwordRuleLength => isAmharic
      ? 'ቢያንስ 8 ቁምፊዎች (እስከ 128)'
      : 'At least 8 characters';
  String get passwordRuleLetter => isAmharic
      ? 'ቢያንስ 1 ፊደል (A–Z ወይም a–z)'
      : 'At least 1 letter (A–Z or a–z)';
  String get passwordRuleNumber => isAmharic
      ? 'ቢያንስ 1 ቁጥር (0–9)'
      : 'At least 1 number (0–9)';
  String get passwordRuleSpecial => isAmharic
      ? 'ቢያንስ 1 ልዩ ምልክት (ለምሳሌ !, @, #, \$)'
      : 'At least 1 special character (e.g. !, @, #, \$)';
  String get confirmPasswordLabel =>
      isAmharic ? 'የይለፍ ቃል ያረጋግጡ' : 'Confirm password';
  String get confirmPasswordPrompt =>
      isAmharic ? 'እባክዎ የይለፍ ቃልዎን ያረጋግጡ።' : 'Confirm your password.';
  String get passwordsDoNotMatch =>
      isAmharic ? 'የይለፍ ቃሎቹ አይዛመዱም።' : 'Passwords do not match.';
  String get enterPasswordPrompt =>
      isAmharic ? 'የይለፍ ቃልዎን ያስገቡ።' : 'Enter your password.';
  String get passwordPolicyError => isAmharic
      ? 'ቢያንስ 8 ቁምፊዎች፣ 1 ፊደል፣ 1 ቁጥር እና 1 ልዩ ምልክት ይጠቀሙ።'
      : 'Use 8 to 128 characters with at least 1 letter, 1 number, and 1 special character.';
  String get showPasswordTooltip =>
      isAmharic ? 'የይለፍ ቃል አሳይ' : 'Show password';
  String get hidePasswordTooltip =>
      isAmharic ? 'የይለፍ ቃል ደብቅ' : 'Hide password';
  String get submittingWait =>
      isAmharic ? 'ትንሽ ይጠብቁ...' : 'Just a moment...';
  String get backTooltip => isAmharic ? 'ተመለስ' : 'Back';
  String get searchUniversitiesHint =>
      isAmharic ? 'ዩኒቨርሲቲዎችን ይፈልጉ' : 'Search universities';
  String get noMatchingUniversities =>
      isAmharic ? 'የሚዛመዱ ዩኒቨርሲቲዎች አልተገኙም።' : 'No matching universities.';
  String get universitiesUnavailable => isAmharic
      ? 'የዩኒቨርሲቲ ምርጫዎች አሁን አይገኙም። መጀመሪያ እንደገና ይሞክሩ።'
      : 'University choices are unavailable. Retry loading them first.';
  String get universitiesLoadFailed => isAmharic
      ? 'ዩኒቨርሲቲዎችን መጫን አልተቻለም። እንደገና ለመሞከር ይንኩ።'
      : 'Could not load universities. Tap to retry.';
  String get noUniversitiesAvailable => isAmharic
      ? 'አሁን ምንም ዩኒቨርሲቲዎች አይገኙም።'
      : 'No universities are available right now.';
  String get accountCreatedTitle =>
      isAmharic ? 'መለያዎ በተሳካ ሁኔታ ተፈጥሯል!' : 'Account created successfully!';
  String get registrationAttentionTitle =>
      isAmharic ? 'ምዝገባው ትኩረት ይፈልጋል' : 'Registration needs attention';
  String accountCreatedBody(String email) => isAmharic
      ? 'የEdu Ethiopia መለያዎ ተፈጥሯል። ለ$email የማረጋገጫ ኢሜይል እንዲላክ ጠይቀናል። መለያዎን ለማንቃት ኢሜይሉን ከፍተው የማረጋገጫ አገናኙን ይከተሉ። በInbox ካልታየ Spam ወይም Junk ይመልከቱ።'
      : "Your Edu Ethiopia account has been created. We've requested a verification email for $email. Open the email and follow its confirmation link to activate your account. Check Spam or Junk if it is not in your inbox.";
  String accountNotRequestedBody(String email) => isAmharic
      ? 'ለ$email አዲስ የማረጋገጫ ኢሜይል መጠየቁን ማረጋገጥ አልቻልንም። ቀድሞውኑ ከተመዘገቡ ይግቡ ወይም የይለፍ ቃልዎን ያስመልሱ። እንደገና መላክም ይችላሉ።'
      : "We couldn't confirm that a new verification email was requested for $email. If you already registered, sign in or reset your password. You can also try resending a confirmation email.";
  String get openVerificationInstructions =>
      isAmharic ? 'የማረጋገጫ መመሪያዎችን ክፈት' : 'Open verification instructions';
  String get emailNotVerifiedNotice => isAmharic
      ? 'የኢሜይል አድራሻዎ ገና አልተረጋገጠም።'
      : 'Your email address has not been verified yet.';

  // ── Recovery & Verification Screens ───────────────────────────────────
  String get recoveryVerifying => isAmharic
      ? 'የይለፍ ቃል ማስመለሻ አገናኝዎ በመረጋገጥ ላይ ነው...'
      : 'Verifying your recovery link...';
  String get passwordRecoveryAppBar =>
      isAmharic ? 'የይለፍ ቃል ማስመለስ' : 'Password recovery';
  String get returnToSignIn =>
      isAmharic ? 'ወደ መግቢያ ይመለሱ' : 'Return to sign in';
  String get emailVerifiedTitle =>
      isAmharic ? 'ኢሜይልዎ በተሳካ ሁኔታ ተረጋግጧል!' : 'Email verified successfully!';
  String get emailVerifiedSubtitle => isAmharic
      ? 'መለያዎ አሁን ነቅቷል። በመግባት የመማር ጉዞዎን ይቀጥሉ።'
      : 'Your account is now active. Sign in and continue your learning journey.';
  String get signInButton => isAmharic ? 'ይግቡ' : 'Sign in';

  String get emailVerificationTitle =>
      isAmharic ? 'የኢሜይል ማረጋገጫ' : 'Email verification';
  String get backToSignInTooltip =>
      isAmharic ? 'ወደ መግቢያ ተመለስ' : 'Back to sign in';
  String get verifyEmailHeading =>
      isAmharic ? 'የኢሜይል አድራሻዎን ያረጋግጡ' : 'Verify your email address';
  String get verificationEmptyBody => isAmharic
      ? 'ይህ የማረጋገጫ አገናኝ ሊረጋገጥ አልቻለም። ወደ መግቢያ ይመለሱ፣ ወይም መለያ ካልተፈጠረ በትክክለኛ ኢሜይል እንደገና ይመዝገቡ።'
      : 'This confirmation link could not be verified. Return to sign in, or register again with a valid email if no account was created.';
  String verificationRequestedBody(String email) => isAmharic
      ? 'ለ$email የማረጋገጫ መልዕክት እንዲላክ ጠይቀናል። የተማሪ መለያዎን ለማንቃት በዚያ ኢሜይል ውስጥ ያለውን አገናኝ ይክፈቱ። በInbox ካልሆነ Spam ወይም Junk ይመልከቱ።'
      : 'We requested a verification message for $email. Open the link in that email to activate your student account. Check Spam or Junk if it is not in your inbox.';
  String verificationNotConfirmedBody(String email) => isAmharic
      ? 'ለ$email የማረጋገጫ ኢሜይል መጠየቁን ማረጋገጥ አልቻልንም። ከታች እንደገና መላክ ይችላሉ። ሌላ ከመጠየቅዎ በፊት Spam ወይም Junk ይመልከቱ።'
      : 'We could not confirm that a verification email was requested for $email. You can safely retry the resend action below. Check Spam or Junk before requesting another message.';
  String resendAvailableIn(int seconds) => isAmharic
      ? 'ከ$seconds ሰከንድ በኋላ እንደገና መላክ ይቻላል'
      : 'Resend available in ${seconds}s';
  String get resendVerificationEmail =>
      isAmharic ? 'የማረጋገጫ ኢሜይል እንደገና ላክ' : 'Resend verification email';
  String get verificationResentMessage => isAmharic
      ? 'አዲስ የማረጋገጫ ኢሜይል ተጠይቋል። Inbox እና Spam/Junk አቃፊዎን ይመልከቱ።'
      : 'A new verification email was requested. Check your inbox and Spam/Junk folder.';
  String get updatingEmail =>
      isAmharic ? 'ኢሜይል በመቀየር ላይ…' : 'Updating email…';
  String get changeEmailAddress =>
      isAmharic ? 'የኢሜይል አድራሻ ቀይር' : 'Change email address';
  String get changeEmailDialogBody => isAmharic
      ? 'ትክክለኛውን የኢሜይል አድራሻ እና የመመዝገቢያ የይለፍ ቃልዎን ያስገቡ። መለያው ከመቀየሩ በፊት የአሁኑ የይለፍ ቃል ይረጋገጣል።'
      : 'Enter the correct address and your registration password. The existing password is checked before the pending account is changed.';
  String get newEmailLabel =>
      isAmharic ? 'አዲስ የኢሜይል አድራሻ' : 'New email address';
  String get enterDifferentEmail =>
      isAmharic ? 'የተለየ የኢሜይል አድራሻ ያስገቡ።' : 'Enter a different email address.';
  String get currentPasswordLabel =>
      isAmharic ? 'የአሁኑ የይለፍ ቃል' : 'Current password';
  String get enterCurrentPassword =>
      isAmharic ? 'የአሁኑን የይለፍ ቃልዎን ያስገቡ።' : 'Enter your current password.';
  String get verifyAndChange =>
      isAmharic ? 'አረጋግጥ እና ቀይር' : 'Verify and change';
  String get passwordCheckHint => isAmharic
      ? 'መግባትን ለመፈተሽ የይለፍ ቃልዎን ያስገቡ'
      : 'Enter your password to check sign-in';
  String get enterPasswordToCheck => isAmharic
      ? 'የመለያውን ሁኔታ ለመፈተሽ የይለፍ ቃልዎን ያስገቡ።'
      : 'Enter your password to check the account status.';
  String get verifiedCheckAndSignIn => isAmharic
      ? 'አረጋግጫለሁ — ፈትሽ እና ግባ'
      : "I've verified — check and sign in";
  String get emailChangedAndSent => isAmharic
      ? 'አድራሻው ተቀይሯል እና አዲስ የማረጋገጫ ኢሜይል ተጠይቋል። Inbox እና Spam/Junk ይመልከቱ።'
      : 'The address was updated and a new verification email was requested. Check your inbox and Spam/Junk.';
  String get emailChangedNotConfirmed => isAmharic
      ? 'አድራሻው ተቀይሯል፣ ነገር ግን የኢሜይል ጥያቄው አልተረጋገጠም። ከታች እንደገና ላክ የሚለውን ይጠቀሙ።'
      : 'The address was updated, but no email request was confirmed. Use Resend verification email below.';
  String get invalidConfirmationLink =>
      isAmharic ? 'ይህ የማረጋገጫ አገናኝ ልክ አይደለም።' : 'This confirmation link is invalid.';

  // ── Roadmap / Mind Map ────────────────────────────────────────────────
  String get roadmapTitle => isAmharic ? 'የምክሮ መረጃ ሕጂ' : 'Study Roadmap';
  String get roadmapEyebrow =>
      isAmharic ? 'አደጋ መተግበሪያዎን ይምረጡ' : 'Choose your department';
  String get roadmapIntro => isAmharic
      ? 'ለእርስዎ የተዘጋጀ የሳምንት ትምህርት ዕቅድ ለማየት የትምህርት ክፍልዎን ይምረጡ።'
      : 'Choose your study track to build a weekly plan around your courses.';
  String get roadmapPlanLabel => isAmharic ? 'የጥናት ዕቅድዎ' : 'YOUR STUDY PLAN';
  String get roadmapChooseTrack => isAmharic
      ? 'ለመቀጠል አንድ የጥናት ክፍል ይምረጡ'
      : 'Select a track to see your journey';
  String roadmapTrackCount(int current, int total) =>
      isAmharic ? '$total የጥናት ክፍሎች' : 'Track $current of $total';
  String roadmapSubjectCount(int count) =>
      isAmharic ? '$count ትምህርቶች' : '$count subjects';
  String roadmapStartDepartment(String department) =>
      isAmharic ? '$department ዕቅድ ይጀምሩ' : 'Start $department roadmap';
  String get roadmapStart => isAmharic ? 'ይጀምሩ' : 'Start Roadmap';
  String get roadmapResume => isAmharic ? 'ቀጥታ ይጕበኙ' : 'Resume Roadmap';
  String get roadmapProgress => isAmharic ? 'አረጋግብ' : 'Progress';
  String get roadmapLocked => isAmharic ? 'የተዘጋጀ' : 'Locked';
  String get roadmapActive => isAmharic ? 'ይጠቀሙበት' : 'Active';
  String get roadmapCompleted => isAmharic ? 'ተጠቀመች' : 'Completed';
  String get roadmapXP => isAmharic ? 'XP' : 'XP';
  String get roadmapLevel => isAmharic ? 'ደረጃ' : 'Level';
  String get roadmapStreak => isAmharic ? 'ቀናት መቆጣት' : 'Study Streak';
  String get roadmapStudyNotes => isAmharic ? 'ማስታወሻ ይኖርቡ' : 'Read Study Notes';
  String get roadmapPracticeQuiz => isAmharic ? 'ጥያቄዎች ይጠቀሙ' : 'Practice Quiz';
  String get roadmapMidTerm => isAmharic ? 'ሚድ ፈተና' : 'Mid-Term Exam';
  String get roadmapFinals => isAmharic ? 'ፍጻሜ ፈተናዎች' : 'Final Exams';
  String get roadmapPassed => isAmharic ? 'ተቀበሉ!' : 'Passed!';
  String get roadmapNeedMore =>
      isAmharic ? 'ትምህርት ይፍጠሩ፣ ይህንን ይሞክሩ።' : 'Keep studying, then retry.';
  String get roadmapUnlockNext =>
      isAmharic ? 'ቀጣዪውን ክፍል ኹኑ' : 'Unlock the next checkpoint';
  String get roadmapReset => isAmharic ? 'እንደገና ይጀምሩ' : 'Restart Roadmap';
  String get roadmapFailed => isAmharic ? 'አልተቀበለም' : 'Not Passed';
}
