import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/state/locale_provider.dart';

/// Static UI strings for Honest Done in English and Amharic.
/// User-created content (goals, tasks, descriptions, quizzes, names) is never
/// passed through this class.
class AppStrings {
  const AppStrings._(this.isAm);

  final bool isAm;

  static const en = AppStrings._(false);
  static const am = AppStrings._(true);

  String _pick(String english, String amharic) => isAm ? amharic : english;

  // ---- Navigation & Global ----
  String get navHome => _pick('Home', 'መነሻ');
  String get navGoals => _pick('Goals', 'ግቦች');
  String get navInsights => _pick('Insights', 'ትንታኔ');
  String get navProfile => _pick('Profile', 'መገለጫ');
  String get newGoal => _pick('New Goal', 'አዲስ ግብ');
  String get cancel => _pick('Cancel', 'ሰርዝ');
  String get delete => _pick('Delete', 'አጥፋ');
  String get retry => _pick('Retry', 'እንደገና ሞክር');
  String get back => _pick('Back', 'ተመለስ');
  String get done => _pick('Done', 'ተጠናቋል');
  String get upcoming => _pick('Upcoming', 'ቀጣይ');
  String get today => _pick('Today', 'ዛሬ');
  String get tomorrow => _pick('Tomorrow', 'ነገ');
  String get tasksWord => _pick('tasks', 'ተግባራት');

  // ---- Greetings ----
  String greetingForHour(int hour) {
    if (hour < 12) return _pick('Good Morning', 'እንደምን አደሩ');
    if (hour < 18) return _pick('Good Afternoon', 'እንደምን ዋሉ');
    return _pick('Good Evening', 'እንደምን አመሹ');
  }

  // ---- Dashboard ----
  String get dashboardSubtitle => _pick(
    'Stay honest with your time and finish what matters.',
    'ጊዜዎን በታማኝነት ይጠቀሙ እና አስፈላጊውን ይጨርሱ።',
  );
  String get focus => _pick('Focus', 'ትኩረት');
  String get focusTimeLabel => _pick('FOCUS TIME', 'የትኩረት ጊዜ');
  String get thisWeek => _pick('This week', 'በዚህ ሳምንት');
  String get honestScoreLabel => _pick('HONEST SCORE', 'የትኩረት ነጥብ');
  String get tasksDone => _pick('tasks done', 'ተግባራት ተጠናቀዋል');
  String get scheduleLabel => _pick('SCHEDULE', 'መርሃ ግብር');
  String get viewAll => _pick('View all', 'ሁሉንም ይመልከቱ');
  String get noTasksForDay => _pick(
    'No tasks scheduled for this day.',
    'ለዚህ ቀን የተያዘ ተግባር የለም።',
  );
  String get activeGoalsLabel => _pick('ACTIVE GOALS', 'ንቁ ግቦች');
  String get seeAll => _pick('See all', 'ሁሉንም');
  String get noActiveGoals => _pick(
    'No active goals yet. Tap + New Goal to start.',
    'እስካሁን ንቁ ግብ የለም። ለመጀመር + አዲስ ግብ ይጫኑ።',
  );
  String get weeklyProgressLabel => _pick('WEEKLY PROGRESS', 'ሳምንታዊ እድገት');
  String get futureTaskBlocked => _pick(
    'This task is scheduled for a future date and cannot be accessed yet.',
    'ይህ ተግባር ለወደፊት ቀን የተያዘ ስለሆነ አሁን መክፈት አይቻልም።',
  );

  // ---- Goals Page ----
  String get goalsSubtitle => _pick(
    "Keep that momentum going. You're closer\nthan yesterday.",
    'እድገትዎን ይቀጥሉ። ከትናንት በላይ\nወደ ግብዎ ቀርበዋል።',
  );
  String get noGoalsTitle => _pick('No goals yet', 'እስካሁን ግብ የለም');
  String get noGoalsMessage => _pick(
    'Create your first goal and start breaking it into tasks.',
    'የመጀመሪያ ግብዎን ይፍጠሩ እና ወደ ተግባራት ይከፋፍሉት።',
  );
  String get createAGoal => _pick('Create a goal', 'ግብ ይፍጠሩ');
  String get due => _pick('Due', 'ማብቂያ');
  String get momentumTitle =>
      _pick('Momentum is Building!', 'እድገትዎ እየጨመረ ነው!');
  String momentumSubtitle(int count) => isAm
      ? 'በዚህ ሳምንት $count ተግባራትን አጠናቀዋል።\nቀጣይነት የእርስዎ ኃይል ነው።'
      : 'You have completed $count milestone${count == 1 ? '' : 's'} this\nweek. Consistency is your superpower.';
  String get activeGoalsBadge => _pick('ACTIVE\nGOALS', 'ንቁ\nግቦች');
  String get deleteGoalTitle => _pick('Delete goal?', 'ግቡ ይጥፋ?');

  // ---- Goal Detail ----
  String get descriptionLabel => _pick('DESCRIPTION', 'መግለጫ');
  String get goalProgressLabel => _pick('GOAL PROGRESS', 'የግብ እድገት');
  String completedTasksSummary(int done, int total) => isAm
      ? '$done/$total ተግባራትን አጠናቀዋል።'
      : "You've completed $done/$total tasks.";
  String get studyMaterialLabel =>
      _pick('STUDY MATERIAL (OPTIONAL)', 'የጥናት ቁሳቁስ (አማራጭ)');
  String get studyMaterialHint => _pick(
    'Upload a PDF or DOCX (max 10 MB). We convert it to compact Markdown so the AI builds tasks & quizzes from your material without wasting tokens.',
    'PDF ወይም DOCX ይጫኑ (ቢበዛ 10 MB)። AI ቶከን ሳያባክን ከቁሳቁስዎ ተግባራትና ፈተናዎች እንዲሰራ ወደ ቀላል ጽሑፍ ይቀየራል።',
  );
  String get attachFile =>
      _pick('Attach PDF or DOCX (max 10 MB)', 'PDF ወይም DOCX ያያይዙ (ቢበዛ 10 MB)');
  String get generateTasksQuizzes =>
      _pick('Generate Tasks & Quizzes', 'ተግባራት እና ፈተናዎች አመንጭ');
  String get generatingTasks =>
      _pick('Generating tasks with AI...', 'በAI ተግባራት በመፍጠር ላይ...');
  String get fileTooLargeMsg =>
      _pick('File must be 10 MB or smaller.', 'ፋይሉ 10 MB ወይም ከዚያ በታች መሆን አለበት።');

  // ---- Add Goal Sheet ----
  String get setDestination => _pick('Set your destination', 'ግብዎን ያስቀምጡ');
  String get setDestinationSub => _pick(
    'Clear goals are the first step to real\nmomentum. What are you getting done?',
    'ግልጽ ግቦች ለእውነተኛ እድገት የመጀመሪያ\nደረጃ ናቸው። ዛሬ ምን ያሳካሉ?',
  );
  String get goalTitleField => _pick('Goal Title', 'የግብ ርዕስ');
  String get goalDescField =>
      _pick('How will you achieve this?', 'ይህን እንዴት ያሳካሉ?');
  String get targetDateField => _pick('Target date', 'የማብቂያ ቀን');
  String get selectDate => _pick('Select a date', 'ቀን ይምረጡ');
  String get nextStep => _pick('Next Step', 'ቀጣይ ደረጃ');
  String get addResources => _pick('Add your resources', 'ቁሳቁሶችዎን ያክሉ');
  String get tapUploadFile => _pick('Tap to upload a file', 'ፋይል ለመጫን ይንኩ');
  String get skipAndCreate => _pick('Skip & Create', 'ዝለል እና ፍጠር');
  String get createGoal => _pick('Create Goal', 'ግብ ፍጠር');
  String stepOf(int step, int total) =>
      isAm ? 'ደረጃ $step ከ $total' : 'Step $step of $total';
  String pctComplete(int pct) =>
      isAm ? '$pct% ተጠናቋል' : '$pct% Complete';

  // ---- Insights Page ----
  String get yourInsights => _pick('Your Insights', 'የእርስዎ ትንታኔ');
  String get couldNotLoadInsights =>
      _pick('Could not load insights', 'ትንታኔውን መጫን አልተቻለም');
  String get totalFocusTimeLabel => _pick('TOTAL FOCUS TIME', 'ጠቅላላ የትኩረት ጊዜ');
  String get vsLastWeek => _pick('vs last week', 'ካለፈው ሳምንት ጋር');
  String get goalsCompletedLabel => _pick('GOALS COMPLETED', 'የተጠናቀቁ ግቦች');
  String get viewGoals => _pick('View Goals', 'ግቦችን ይመልከቱ');
  String get smartFocusWindow => _pick('Smart Focus Window', 'ምርጥ የትኩረት ሰዓት');
  String get sessionQuality => _pick('Session Quality', 'የክፍለ ጊዜ ጥራት');
  String get deepWork => _pick('Deep Work', 'ጥልቅ ስራ');
  String get taskSwitching => _pick('Task Switching', 'ተግባር መቀያየር');
  String get idleTime => _pick('Idle Time', 'ያለስራ ጊዜ');

  // ---- Profile Page ----
  String get honestDoneMember => _pick('Honest Done Member', 'የHonest Done አባል');
  String get appearanceLabel => _pick('APPEARANCE', 'ገጽታ');
  String get appearanceSub => _pick(
    'Choose how Honest Done looks on your device.',
    'Honest Done በመሣሪያዎ ላይ እንዴት እንደሚታይ ይምረጡ።',
  );
  String get themeLight => _pick('Light', 'ብሩህ');
  String get themeDark => _pick('Dark', 'ጨለማ');
  String get themeSystem => _pick('System', 'ሲስተም');
  String get languageLabel => _pick('LANGUAGE', 'ቋንቋ');
  String get languageSub => _pick(
    'Choose your preferred app language. Your goals and tasks stay as you wrote them.',
    'የመተግበሪያውን ቋንቋ ይምረጡ። የእርስዎ ግቦች እና ተግባራት እንደጻፏቸው ይቆያሉ።',
  );
  String get openRouterTitle => _pick('OpenRouter API Key', 'የOpenRouter API ቁልፍ');
  String get openRouterSub => _pick(
    'Encrypted on the server and never sent back to the device.',
    'በሰርቨር ላይ ተመስጥሮ ይቀመጣል፤ ወደ መሣሪያዎ ተመልሶ አይላክም።',
  );
  String get keyConfigured => _pick('Key configured', 'ቁልፉ ተቀምጧል');
  String get noKeyConfigured => _pick('No key configured', 'ቁልፍ አልተቀመጠም');
  String get pasteOpenRouterKey =>
      _pick('Paste OpenRouter key', 'የOpenRouter ቁልፍ ያስገቡ');
  String get saveKey => _pick('Save Key', 'ቁልፍ አስቀምጥ');
  String get removeSavedKey => _pick('Remove saved key', 'የተቀመጠውን ቁልፍ አስወግድ');
  String get signOut => _pick('Sign out', 'ውጣ');
  String get signOutTitle => _pick('Sign out?', 'መውጣት ይፈልጋሉ?');
  String get signOutBody => _pick(
    'You will need to sign in again to access your goals and tasks.',
    'ግቦችዎን እና ተግባራትዎን ለማየት እንደገና መግባት ያስፈልግዎታል።',
  );

  // ---- Onboarding ----
  String get skip => _pick('Skip', 'ዝለል');
  String get next => _pick('Next', 'ቀጣይ');
  String get getStarted => _pick('Get Started', 'ጀምር');
  String get alreadyHaveAccount =>
      _pick('Already have an account? ', 'መለያ አለዎት? ');
  String get logIn => _pick('Log in', 'ግባ');
  String get onboardStep1Eyebrow => _pick('STEP 1 · PLAN', 'ደረጃ 1 · እቅድ');
  String get onboardStep1Title => _pick(
    'Turn goals & PDFs into\na daily plan',
    'ግቦችን እና PDFን ወደ\nዕለታዊ እቅድ ይቀይሩ',
  );
  String get onboardStep1Body => _pick(
    'Attach a PDF or DOCX, pick your preferred daily time, and let Honest Done map your tasks with timely reminders.',
    'PDF ወይም DOCX ያያይዙ፣ የሚመችዎትን ዕለታዊ ሰዓት ይምረጡ፣ እና Honest Done ተግባራትዎን ከማስታወሻ ጋር እንዲያዘጋጅ ያድርጉ።',
  );
  String get onboardStep2Eyebrow => _pick('STEP 2 · COACHES', 'ደረጃ 2 · አሰልጣኞች');
  String get onboardStep2Title => _pick(
    'Pick the coach that\nholds you honest',
    'በትክክል የሚያበረታዎትን\nአሰልጣኝ ይምረጡ',
  );
  String get onboardStep2Body => _pick(
    'Choose Sunny (friendly), Spark (steady push), or Grind (strict lock). Your coach sets quiz difficulty and focus timer rules.',
    'Sunny (ወዳጃዊ)፣ Spark (ሚዛናዊ) ወይም Grind (ጥብቅ) ይምረጡ። አሰልጣኝዎ የፈተና ደረጃን እና የትኩረት ህጎችን ይወስናል።',
  );
  String get onboardStep3Eyebrow => _pick('STEP 3 · VERIFY', 'ደረጃ 3 · ማረጋገጫ');
  String get onboardStep3Title =>
      _pick('Prove it before you\nmark it done', 'ከማጠናቀቅዎ በፊት\nያረጋግጡ');
  String get onboardStep3Body => _pick(
    'Future tasks stay locked until their day. Score 50% or higher on your Honest Check quiz to complete tasks and track results.',
    'የወደፊት ተግባራት ቀናቸው እስኪደርስ ተቆልፈው ይቆያሉ። ተግባሩን ለማጠናቀቅ በHonest Check ፈተና 50% እና ከዚያ በላይ ያግኙ።',
  );
  String get onboardStep4Eyebrow =>
      _pick('STEP 4 · FOCUS SHIELD', 'ደረጃ 4 · የትኩረት ጋሻ');
  String get onboardStep4Title => _pick(
    'Block distractions &\nlock in your focus',
    'አዘናጊዎችን ያግዱ እና\nትኩረትዎን ይጠብቁ',
  );
  String get onboardStep4Body => _pick(
    'Run custom focus timers with on-device blocking for TikTok, Instagram, and YouTube—plus coach-enforced finish rules.',
    'TikTok፣ Instagram እና YouTubeን በመሳሪያዎ ላይ የሚያግድ የትኩረት ሰዓት ቆጣሪ ከአሰልጣኝ ህጎች ጋር ይጠቀሙ።',
  );
  String get onboardStep5Eyebrow => _pick('STEP 5 · TRACK', 'ደረጃ 5 · ክትትል');
  String get onboardStep5Title => _pick(
    'Watch your Honest Score\n& accuracy grow',
    'የHonest Score እና\nትክክለኛነትዎን ይከታተሉ',
  );
  String get onboardStep5Body => _pick(
    'Track total focus time, Honest Score, quiz accuracy, and filter goals by Active, Completed, or Missed—all on one clean dashboard.',
    'ጠቅላላ የትኩረት ጊዜን፣ Honest Scoreን፣ የፈተና ትክክለኛነትን እና ግቦችዎን በአንድ ንጹህ ገጽ ላይ ይከታተሉ።',
  );

  // ---- Quiz Page ----
  String get honestCheck => _pick('HONEST CHECK', 'ትክክለኛ ማረጋገጫ');
  String get verified => _pick('VERIFIED', 'ተረጋግጧል');
  String get questionLabel => _pick('QUESTION', 'ጥያቄ');
  String get submitAnswers => _pick('Submit Answers', 'መልሶችን ላክ');
  String get quizSavedMsg => _pick(
    'Your answers were saved. This task is now complete.',
    'መልሶችዎ ተቀምጠዋል። ይህ ተግባር አሁን ተጠናቋል።',
  );

  // ---- Focus Page ----
  String get stateReady => _pick('READY', 'ዝግጁ');
  String get stateFocusing => _pick('FOCUSING', 'በትኩረት ላይ');
  String get statePaused => _pick('PAUSED', 'ቆሟል');
  String get stateComplete => _pick('COMPLETE', 'ተጠናቋል');
  String get minutesRemaining => _pick('MINUTES REMAINING', 'የቀሩ ደቂቃዎች');
  String get progress => _pick('Progress', 'እድገት');
  String get start => _pick('START', 'ጀምር');
  String get pause => _pick('PAUSE', 'አቁም');
  String get resume => _pick('RESUME', 'ቀጥል');
  String get restart => _pick('RESTART', 'እንደገና ጀምር');

  // ---- Login Page ----
  String get welcomeBack => _pick('Welcome back', 'እንኳን ደህና መጡ');
  String get signInSubtitle => _pick(
    'Sign in to pick up where you left off.',
    'ካቆሙበት ለመቀጠል ወደ መለያዎ ይግቡ።',
  );
  String get emailLabel => _pick('Email', 'ኢሜይል');
  String get passwordLabel => _pick('Password', 'የይለፍ ቃል');
  String get signIn => _pick('Sign in', 'ግባ');
}

extension AppStringsContext on BuildContext {
  AppStrings get s =>
      watch<LocaleProvider>().isAmharic ? AppStrings.am : AppStrings.en;

  AppStrings get sRead =>
      read<LocaleProvider>().isAmharic ? AppStrings.am : AppStrings.en;
}
