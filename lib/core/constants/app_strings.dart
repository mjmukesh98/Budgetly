/// Centralized UI copy, validation messages, and Firestore schema keys.
class AppStrings {
  AppStrings._();

  // Brand & App Metadata
  static const String appName = 'Budgetly';
  static const String appTagline = 'Smart Expense & Cloud Budget Tracker';
  static const String appVersionLabel = 'Budgetly · Cloud Sync Enabled v1.0.0';
  static const String splashBadge = 'Real-Time Firebase Sync';
  static const String splashLoading = 'Preparing your workspace...';

  // Navigation & Tabs
  static const String navOverview = 'Overview';
  static const String navActivity = 'Activity';
  static const String navBudgets = 'Budgets';
  static const String navBills = 'Bills';
  static const String navAnalytics = 'Analytics';
  static const String titleTransactions = 'Transactions';
  static const String titleBudgets = 'Budgets';
  static const String titleBills = 'Bills & Recurring';
  static const String titleAnalytics = 'Analytics';
  static const String titleSettings = 'Settings';
  static const String tooltipSettings = 'Settings';
  static const String fabAdd = 'Add';

  // Auth & Email Cloud Sync
  static const String signIn = 'Sign In';
  static const String createAccount = 'Create Account';
  static const String syncEmail = 'Sync Email';
  static const String welcomeBack = 'Welcome Back';
  static const String createCloudAccount = 'Create Cloud Account';
  static const String syncGuestTitle = 'Sync Your Data with Email';
  static const String syncGuestSubtitle =
      'Link an email & password to back up all your current transactions and budgets.';
  static const String createAccountSubtitle =
      'Create an email account to sync your expenses and budgets across devices.';
  static const String signInSubtitle =
      'Sign in with your email to restore your synced Budgetly data.';
  static const String guestLinkPreservedNotice =
      'Existing guest transactions and budgets will stay intact after linking.';
  static const String fullNameLabel = 'Full Name';
  static const String fullNameHint = 'Alex Morgan';
  static const String emailLabel = 'Email Address';
  static const String emailHint = 'name@example.com';
  static const String emailHelper = 'Format: name@domain.com (no spaces)';
  static const String passwordLabel = 'Password';
  static const String passwordHintSignUp = 'Min 8 chars with letters & numbers';
  static const String passwordHintSignIn = 'Enter your password';
  static const String confirmPasswordLabel = 'Confirm Password';
  static const String confirmPasswordHint = 'Re-enter your password';
  static const String showPasswordTooltip = 'Show password';
  static const String hidePasswordTooltip = 'Hide password';
  static const String forgotPassword = 'Forgot Password?';
  static const String linkAndSyncButton = 'Link & Sync Data';
  static const String createAccountAndSyncButton = 'Create Account & Sync';
  static const String signInAndSyncButton = 'Sign In & Sync';
  static const String continueAsGuest = 'Continue as Guest';
  static const String guestSyncFootnote =
      'You can sync your guest data with an email account anytime from Dashboard or Settings.';
  static const String featureCloudTitle = 'Email Cloud Sync';
  static const String featureCloudSubtitle =
      'Keep transactions & budgets backed up across devices.';
  static const String featureAnalyticsTitle = 'Smart Analytics';
  static const String featureAnalyticsSubtitle =
      'Understand cashflow trends and category budgets fast.';
  static const String featurePrivacyTitle = 'Private Workspace';
  static const String featurePrivacySubtitle =
      'Protected per-user Cloud Firestore rules and auth.';
  static const String authEmailSummary =
      'Track spending, manage monthly budgets, and sync securely with your email.';
  static const String authAppBarGuest = 'Sync Data with Email';
  static const String authAppBarAccount = 'Email Account';
  static const String orDivider = 'or';
  static const String passwordRuleChars = '8+ chars';
  static const String passwordRuleLetter = 'Letter';
  static const String passwordRuleNumber = 'Number';
  static const String passwordRuleNoSpaces = 'No spaces';
  static const String passwordStrengthStrong = 'Strong';
  static const String passwordStrengthFair = 'Fair';
  static const String passwordStrengthWeak = 'Weak';
  static const String passwordStrengthRequired = 'Required format';
  static const String couldNotSendResetEmail = 'Could not send reset email';

  // Validation & Auth Errors
  static const String errEmailRequired = 'Email address is required';
  static const String errEmailSpaces = 'Email address cannot contain spaces';
  static const String errEmailInvalid =
      'Enter a valid email (e.g. name@example.com)';
  static const String errPasswordRequired = 'Password is required';
  static const String errPasswordSpaces = 'Password cannot contain spaces';
  static const String errPasswordMinLength =
      'Password must be at least 8 characters';
  static const String errPasswordMaxLength =
      'Password must be 128 characters or fewer';
  static const String errPasswordFormat =
      'Include at least 1 letter and 1 number';
  static const String errCurrentPasswordRequired =
      'Enter your current password to continue';
  static const String errConfirmPasswordRequired =
      'Please confirm your password';
  static const String errPasswordsMismatch = 'Passwords do not match';
  static const String errNameRequired = 'Full name is required';
  static const String errNameTooShort = 'Name must be at least 2 characters';
  static const String errNameTooLong = 'Name must be 60 characters or fewer';
  static const String errAmountEmpty = 'Enter an amount';
  static const String errAmountPositive =
      'Enter a valid amount greater than 0';
  static const String errAmountMax = 'Amount exceeds maximum allowed limit';
  static const String errTitleRequired = 'Enter a transaction title';
  static const String errTitleShort = 'Title must be at least 2 characters';
  static const String errBudgetLimit = 'Enter a valid limit greater than 0';

  static const String authErrInvalidEmail =
      'Please enter a valid email address.';
  static const String authErrInvalidCredential =
      'Incorrect email or password. Please check and try again.';
  static const String authErrEmailInUse =
      'This email is already linked to another account. Try signing in instead.';
  static const String authErrWeakPassword =
      'Password is too weak. Use at least 8 characters with letters and numbers.';
  static const String authErrUserDisabled =
      'This account has been disabled.';
  static const String authErrTooManyRequests =
      'Too many attempts. Please wait a moment and try again.';
  static const String authErrNetwork =
      'Network error. Check your internet connection and retry.';
  static const String authErrRecentLogin =
      'Please sign in again before updating your credentials.';
  static const String errAuthFailed =
      'Authentication failed. Please verify your details and try again.';

  // Home Dashboard & Sync Banner
  static const String syncBannerTitle = 'Sync your data with Email';
  static const String syncBannerSubtitle =
      'Back up your transactions & budgets across devices.';
  static const String syncBannerAction = 'Sync';
  static const String dailyAvgSpend = 'Daily Avg Spend';
  static const String topCategory = 'Top Category';
  static const String noneYet = 'None yet';
  static const String noExpensesYet = 'No expenses yet';
  static const String logExpense = 'Log Expense';
  static const String logIncome = 'Log Income';
  static const String spendingBreakdown = 'Spending Breakdown';
  static const String budgetWatchlist = 'Budget Watchlist';
  static const String manage = 'Manage';
  static const String noBudgetsConfigured =
      'No category budgets configured yet.';
  static const String recentTransactions = 'Recent Transactions';
  static const String seeAll = 'See All';
  static const String noActivityTitle = 'No activity for this month';
  static const String noActivitySubtitle =
      'Add an expense or income to start tracking.';
  static const String unableToSyncTitle = 'Unable to sync data';
  static const String retrySync = 'Retry Sync';
  static const String entriesThisMonthSuffix = 'entries this month';

  // Transactions & Add/Edit/Detail
  static const String searchTransactionsHint =
      'Search by title, category, or note...';
  static const String clearFilters = 'Clear filters';
  static const String noMatchingTransactions = 'No matching transactions';
  static const String noTransactionsThisMonth = 'No transactions this month';
  static const String adjustSearchSubtitle =
      'Try adjusting your search or clearing active category filters.';
  static const String tapPlusToAddSubtitle =
      'Tap the + button to log an expense or income entry.';
  static const String addTransaction = 'Add Transaction';
  static const String newTransaction = 'New Transaction';
  static const String editTransaction = 'Edit Transaction';
  static const String saveChanges = 'Save Changes';
  static const String saveTransaction = 'Save Transaction';
  static const String expense = 'Expense';
  static const String income = 'Income';
  static const String expenses = 'Expenses';
  static const String all = 'All';
  static const String amountLabel = 'Amount';
  static const String amountHint = '0.00';
  static const String titleLabel = 'Title';
  static const String titleHint = 'e.g. Grocery Store, Monthly Salary';
  static const String categoryLabel = 'Category';
  static const String paymentMethodAndDate = 'Payment Method & Date';
  static const String paymentMethodLabel = 'Payment Method';
  static const String dateLabel = 'Date';
  static const String notesOptionalLabel = 'Notes (Optional)';
  static const String notesOptionalHint =
      'Add any reference, tag, or receipt note';
  static const String notesLabel = 'Notes';
  static const String transactionDetails = 'Transaction Details';
  static const String transactionTitle = 'Transaction';
  static const String transactionNotFound = 'Transaction not found';
  static const String transactionNotFoundSubtitle =
      'It may have been deleted or moved.';
  static const String deleteTransaction = 'Delete Transaction';
  static const String deleteTransactionConfirm =
      'Are you sure you want to remove this transaction? This updates your monthly totals and budgets.';
  static const String editTooltip = 'Edit';
  static const String deleteTooltip = 'Delete';

  // Budgets
  static const String addCategoryBudget = 'Add Category Budget';
  static const String monthlyBudgetUtilization = 'Monthly Budget Utilization';
  static const String noCategoryBudgets = 'No category budgets set';
  static const String noCategoryBudgetsSubtitle =
      'Set monthly spending limits for Food, Transport, Shopping, and more.';
  static const String createFirstBudget = 'Create First Budget';
  static const String createBudget = 'Create Budget';
  static const String editBudget = 'Edit Budget';
  static const String monthlyLimitLabel = 'Monthly Limit';
  static const String monthlyLimitHint = '500';
  static const String overBudget = 'Over Budget';
  static const String nearLimit = 'Near Limit';
  static const String onTrack = 'On Track';
  static const String editLimit = 'Edit limit';
  static const String removeBudget = 'Remove budget';

  // Analytics
  static const String totalIncome = 'Total Income';
  static const String totalExpenses = 'Total Expenses';
  static const String savingsRate = 'Savings Rate';
  static const String savingsPercentageLabel = 'Savings Percentage';
  static const String expenseDistribution = 'Expense Distribution';
  static const String weeklyAndMonthlyCharts = 'Weekly & Monthly Charts';
  static const String weeklyLabel = 'Weekly';
  static const String monthlyLabel = 'Monthly';
  static const String sixMonthCashflowTrend = '6-Month Cashflow Trend';
  static const String weeklyExpenseBreakdown = 'Weekly Breakdown';
  static const String monthlyExpenseComparison = 'Monthly Expense Comparison';
  static const String expenseTrends = 'Expense Trends';
  static const String increasingExpenses = 'Increasing';
  static const String decreasingExpenses = 'Decreasing';
  static const String stableSpending = 'Spending is steady';
  static const String viewStatement = 'Statement';
  static const String monthlyExpenseStatement = 'Monthly Expense Statement';
  static const String categoryWiseReport = 'Category-Wise Report';
  static const String categoryRanking = 'Category Ranking';
  static const String totalSpent = 'Total Spent';
  static const String noExpensesRecorded =
      'No expenses recorded for this month yet.';
  static const String noTrendsData =
      'Add income or expenses to view 6-month trends.';
  static const String noWeeklyTrendsData =
      'Add income or expenses in this month to view weekly trends.';
  static const String signedInAccountFallback = 'Signed-in Account';
  static const String previousMonthTooltip = 'Previous month';
  static const String nextMonthTooltip = 'Next month';

  // Settings
  static const String cloudSyncAndAccount = 'Cloud Sync & Account';
  static const String syncedWithEmail = 'Synced with Email';
  static const String guestSessionBadge = 'Guest Session · Not Email Synced';
  static const String syncWithEmailTitle = 'Sync your data with an Email Account';
  static const String syncWithEmailDesc =
      'Link an email & password to keep your transactions and budgets backed up across devices.';
  static const String syncWithEmailBtn = 'Sync with Email';
  static const String switchAccountBtn = 'Switch Account';
  static const String signOutBtn = 'Sign Out';
  static const String signOutDialogTitle = 'Sign Out?';
  static const String signOutGuestConfirm =
      'You are currently in a Guest session. Link an email first if you want to keep access to this workspace later.';
  static const String signOutEmailConfirm =
      'You will return to the login screen. Your synced data remains safely stored in Cloud Firestore.';
  static const String appearanceSection = 'Appearance';
  static const String themeModeLabel = 'Theme Mode';
  static const String themeSystem = 'System';
  static const String themeLight = 'Light';
  static const String themeDark = 'Dark';
  static const String preferencesSection = 'Preferences';
  static const String currencyLabel = 'Currency';
  static const String dataManagementSection = 'Data Management';
  static const String clearAllTitle = 'Clear All Data';
  static const String clearAllSubtitle =
      'Remove all synced transactions and budgets';
  static const String clearAllDialogTitle = 'Clear All Data?';
  static const String clearAllDialogContent =
      'This permanently removes all transactions and budgets for this account.';
  static const String clearAllDone = 'All synced data cleared';
  static const String deleteAccountTitle = 'Delete Account';
  static const String deleteAccountSubtitle =
      'Permanently delete your account and all cloud data';
  static const String deleteAccountDialogTitle = 'Delete Account Permanently?';
  static const String deleteAccountConfirmGuest =
      'This permanently deletes your guest account and all synced transactions, budgets, and settings. This cannot be undone.';
  static const String deleteAccountConfirmEmail =
      'Enter your current password to permanently delete your account and all cloud data. This cannot be undone.';
  static const String deleteAccountBtn = 'Delete Account';
  static const String deleteAccountSuccess = 'Account permanently deleted';
  static const String errDeleteAccount = 'Could not delete account';

  // Profile Management
  static const String editProfile = 'Edit Profile';
  static const String displayNameLabel = 'Display Name';
  static const String displayNameUpdated = 'Profile name updated';
  static const String noNameSet = 'No display name set';
  static const String changePassword = 'Change Password';
  static const String currentPasswordLabel = 'Current Password';
  static const String currentPasswordHint = 'Enter your current password';
  static const String newPasswordLabel = 'New Password';
  static const String newPasswordHint = 'Min 8 chars with letters & numbers';
  static const String confirmNewPasswordLabel = 'Confirm New Password';
  static const String passwordChangedSuccess = 'Password updated successfully';
  static const String emailVerifiedBadge = 'Verified';
  static const String emailNotVerifiedBadge = 'Unverified';
  static const String verifyEmailBtn = 'Verify Email';
  static const String verificationEmailSent =
      'Verification link sent to your email';
  static const String refreshVerificationTooltip = 'Refresh verification status';
  static const String emailVerificationRefreshed = 'Email verified!';
  static const String emailStillUnverified =
      'Email is not verified yet. Check your inbox and try again.';

  // CSV & PDF Export
  static const String exportSection = 'Export & Reports';
  static const String exportCsv = 'Export CSV';
  static const String exportPdf = 'Export PDF';
  static const String exportAllCsvTitle = 'Export All Transactions (CSV)';
  static const String exportAllCsvSubtitle =
      'Share or save your full ledger spreadsheet';
  static const String exportMonthlyPdfTitle = 'Export Monthly Report (PDF)';
  static const String exportMonthlyPdfSubtitle =
      'Summary, category breakdown & ledger for selected month';
  static const String exportNothingToExport =
      'Add at least one transaction before exporting.';
  static const String exportCsvSuccess = 'CSV export ready';
  static const String exportPdfSuccess = 'PDF report ready';
  static const String exportFailedPrefix =
      'Could not complete export. Please try again.';

  // Recurring Expenses & Bill Management
  static const String recurringMonthlyTotal = 'Monthly Recurring Total';
  static const String upcomingRemindersTitle = 'Payment Reminders';
  static const String noBillsConfigured = 'No recurring bills or subscriptions yet';
  static const String noBillsSubtitle =
      'Track monthly rent, electricity, internet bills, and subscriptions with automatic reminders.';
  static const String addRecurringBill = 'Add Bill / Recurring';
  static const String editRecurringBill = 'Edit Bill / Recurring';
  static const String billKindLabel = 'Type';
  static const String billKindRent = 'Monthly Rent';
  static const String billKindElectricity = 'Electricity Bill';
  static const String billKindInternet = 'Internet Bill';
  static const String billKindSubscription = 'Subscription';
  static const String billKindRecurring = 'Recurring Expense';
  static const String billingCycleLabel = 'Billing Cycle';
  static const String cycleWeekly = 'Weekly';
  static const String cycleMonthly = 'Monthly';
  static const String cycleQuarterly = 'Quarterly';
  static const String cycleYearly = 'Yearly';
  static const String nextDueDateLabel = 'Next Due / Renewal Date';
  static const String reminderDaysLabel = 'Remind Before Due Date';
  static const String autoTrackToggleTitle = 'Auto-track recurring expenses';
  static const String autoTrackToggleSubtitle =
      'Automatically record an expense transaction on the due date.';
  static const String remindersToggleTitle = 'Automatic payment reminders';
  static const String remindersToggleSubtitle =
      'Send device notifications and in-app alerts before due dates.';
  static const String testAlert = 'Test Alert';
  static const String testNotificationSent =
      'Test reminder notification sent';
  static const String markAsPaid = 'Mark Paid';
  static const String billMarkedPaid = 'Bill marked as paid & expense recorded';
  static const String billSaved = 'Recurring bill saved';
  static const String billDeleted = 'Recurring bill removed';
  static const String pauseBill = 'Pause';
  static const String resumeBill = 'Resume';
  static const String dueSoonFilter = 'Due Soon';
  static const String rentAndBillsFilter = 'Rent & Bills';
  static const String subscriptionsFilter = 'Subscriptions';
  static const String quickAddPresets = 'Quick Add';
  static const String errSaveBill = 'Could not save recurring bill';
  static const String errDeleteBill = 'Could not remove recurring bill';
  static const String errPayBill = 'Could not record bill payment';

  // Mutation Errors
  static const String errSyncFailed =
      'Unable to sync changes right now. Please try again.';
  static const String errSaveTransaction = 'Could not save transaction';
  static const String errDeleteTransaction = 'Could not delete transaction';
  static const String errRestoreTransaction = 'Could not restore transaction';
  static const String errSaveBudget = 'Could not save budget';
  static const String errDeleteBudget = 'Could not remove budget';
  static const String errClearAllData = 'Could not clear data';
  static const String errSaveSettings = 'Could not update preference';
  static const String errProfileUpdate = 'Could not update profile';
  static const String errPasswordChange = 'Could not change password';
  static const String errEmailVerification =
      'Could not send verification email';

  // Network & Offline Handling
  static const String noInternetTitle = 'No Internet Connection';
  static const String noInternetMessage =
      'Budgetly cannot reach the cloud right now. Check your Wi-Fi or mobile data connection and try again.';
  static const String noInternetActionMessage =
      'This action requires an active internet connection. Please connect to Wi-Fi or mobile data and try again.';
  static const String noInternetStillOffline =
      'Still offline. Please check your Wi-Fi or mobile data.';
  static const String offlineBannerMessage =
      'No internet connection · Offline mode';
  static const String tryAgain = 'Try Again';
  static const String retry = 'Retry';
  static const String continueOffline = 'Continue Offline';
  static const String connectionRestored = 'Back online! Syncing your data...';

  // Common Actions
  static const String cancel = 'Cancel';
  static const String save = 'Save';
  static const String delete = 'Delete';
  static const String undo = 'UNDO';
  static const String clearAll = 'Clear All';

  // Categories & Payment Methods
  static const String catFood = 'Food & Dining';
  static const String catTransport = 'Transport';
  static const String catShopping = 'Shopping';
  static const String catBills = 'Bills & Utilities';
  static const String catEntertainment = 'Entertainment';
  static const String catHealth = 'Health';
  static const String catEducation = 'Education';
  static const String catSalary = 'Salary';
  static const String catFreelance = 'Freelance';
  static const String catInvestment = 'Investments';
  static const String catOther = 'Other';

  static const String methodCard = 'Card';
  static const String methodUpi = 'UPI / Bank';
  static const String methodCash = 'Cash';
  static const String methodWallet = 'Wallet';
}

/// Centralized Cloud Firestore table/collection and field schema keys.
class FirestoreKeys {
  FirestoreKeys._();

  // Collections & Fixed Docs
  static const String usersCollection = 'users';
  static const String transactionsSubcollection = 'transactions';
  static const String budgetsSubcollection = 'budgets';
  static const String recurringBillsSubcollection = 'recurring_bills';
  static const String settingsSubcollection = 'settings';
  static const String preferencesDoc = 'preferences';

  // Auth Providers
  static const String providerAnonymous = 'anonymous';
  static const String providerPassword = 'password';

  // Shared Fields
  static const String uid = 'uid';
  static const String id = 'id';
  static const String createdAt = 'createdAt';
  static const String updatedAt = 'updatedAt';

  // User Profile Fields (users/{uid})
  static const String email = 'email';
  static const String displayName = 'displayName';
  static const String authProvider = 'authProvider';
  static const String isAnonymous = 'isAnonymous';
  static const String lastLoginAt = 'lastLoginAt';

  // Transaction Fields (users/{uid}/transactions/{txId})
  static const String title = 'title';
  static const String amount = 'amount';
  static const String type = 'type';
  static const String category = 'category';
  static const String date = 'date';
  static const String paymentMethod = 'paymentMethod';
  static const String note = 'note';

  // Budget Fields (users/{uid}/budgets/{budgetId})
  static const String monthlyLimit = 'monthlyLimit';
  static const String alertThreshold = 'alertThreshold';

  // Recurring Bill Fields (users/{uid}/recurring_bills/{billId})
  static const String kind = 'kind';
  static const String cycle = 'cycle';
  static const String nextDueDate = 'nextDueDate';
  static const String reminderDaysBefore = 'reminderDaysBefore';
  static const String autoTrack = 'autoTrack';
  static const String remindersEnabled = 'remindersEnabled';
  static const String isActive = 'isActive';
  static const String lastPaidDate = 'lastPaidDate';

  // Settings Fields (users/{uid}/settings/preferences)
  static const String themeMode = 'themeMode';
  static const String currencyCode = 'currencyCode';
  static const String monthlyBudgetGoal = 'monthlyBudgetGoal';
}
