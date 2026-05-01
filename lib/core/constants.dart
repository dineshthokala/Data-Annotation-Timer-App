// App-wide constants — single source of truth for defaults and config

const String supabaseUrl = 'https://opbhujcexwwriipdzqlk.supabase.co';
const String supabaseAnonKey = 'sb_publishable_T3mCysKn9a9_aDBagf9LWw_bj-mwk8o';

// Timer defaults
const int defaultTotalTimerSeconds = 3600; // 60 minutes
const int alarmDurationSeconds = 3;
const int completionSoundDurationSeconds = 5;

// Earnings
const double defaultHourlyRateUSD = 2.0;
const double defaultUsdToInr = 88.0;

// Goals
const double defaultDailyGoalHours = 4.0;
const double defaultWeeklyGoalHours = 20.0;

// Pomodoro defaults
const int defaultPomodoroWorkSeconds = 25 * 60; // 25 minutes
const int defaultPomodoroBreakSeconds = 5 * 60; // 5 minutes
const int defaultPomodoroLongBreakSeconds = 15 * 60; // 15 minutes
const int defaultPomodoroCycles = 4;

// Session categories
const List<String> sessionCategories = [
  'Study',
  'Work',
  'Exercise',
  'Reading',
  'Other',
];

// Hydration messages
const List<String> hydrationMessages = [
  "Great job on the hour! Please drink water and stay hydrated my love ❤️.",
  "Time for a break! Ba putti terrace ge hogbaruva",
  "Stay fresh! Take a sip of water now.",
  "Hydration check! A glass of water keeps you focused.",
  "You've been working hard. Treat yourself with some water!",
  "Health first!: neeru kudiri",
  "Oye putti! Chenda neeru kudiri",
  "Tank Tumbidyq putti? Ba washroom ge hogbarana.",
  "One hour down. Celebration sip time, Putti!",
  "Keep calm and drink some water.",
];
