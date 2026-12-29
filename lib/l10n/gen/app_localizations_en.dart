// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Note';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get remove => 'Remove';

  @override
  String get rename => 'Rename';

  @override
  String get done => 'Done';

  @override
  String get close => 'Close';

  @override
  String get add => 'Add';

  @override
  String get edit => 'Edit';

  @override
  String get retry => 'Try again';

  @override
  String get undo => 'Undo';

  @override
  String get back => 'Back';

  @override
  String get all => 'All';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get tagline => 'All your notes, one place.';

  @override
  String get authSubtitle =>
      'Capture ideas, checklists, and reminders. Organized in folders, safe in your account.';

  @override
  String get signInWithGoogle => 'Continue with Google';

  @override
  String get authSigningIn => 'Signing in...';

  @override
  String get authError =>
      'Couldn\'t sign in. Check your connection and try again.';

  @override
  String get authNotConfiguredTitle => 'Configuration is incomplete';

  @override
  String get authNotConfiguredBody =>
      'Set SUPABASE_URL, SUPABASE_ANON_KEY, and GOOGLE_WEB_CLIENT_ID at build time. Full steps are in the README.';

  @override
  String get setupMissingLabel => 'Missing at build time:';

  @override
  String get featureFolders => 'Tidy folders to keep notes apart';

  @override
  String get featureRich => 'Write, check off lists, attach images';

  @override
  String get featureReminder => 'Repeating reminders synced to Google Calendar';

  @override
  String get authLocalNote => 'Once signed in, the app keeps working offline.';

  @override
  String greeting(String name) {
    return 'Hi, $name';
  }

  @override
  String get homeTitle => 'Notes';

  @override
  String get navHome => 'Home';

  @override
  String get navSearch => 'Search';

  @override
  String get navReminders => 'Reminders';

  @override
  String get navSettings => 'Settings';

  @override
  String get newNote => 'New note';

  @override
  String get foldersTitle => 'Folders';

  @override
  String get newFolder => 'New folder';

  @override
  String get folderNameLabel => 'Folder name';

  @override
  String get folderColorLabel => 'Folder color';

  @override
  String get renameFolder => 'Rename folder';

  @override
  String get deleteFolder => 'Delete folder';

  @override
  String deleteFolderTitle(String name) {
    return 'Delete folder \"$name\"?';
  }

  @override
  String deleteFolderBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The folder and $count notes inside it will be deleted. The notes move to Trash.',
      one: 'The folder and 1 note inside it will be deleted. The note moves to Trash.',
      zero: 'This folder is empty and will be deleted.',
    );
    return '$_temp0';
  }

  @override
  String folderNoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return '$_temp0';
  }

  @override
  String get emptyFolderTitle => 'This folder is empty';

  @override
  String get emptyFolderBody => 'Create the first note in this folder.';

  @override
  String get pinnedTitle => 'Pinned';

  @override
  String get otherNotesTitle => 'Other notes';

  @override
  String get notesSectionTitle => 'Notes';

  @override
  String get noNotesTitle => 'No notes yet';

  @override
  String get noNotesBody =>
      'Start with an idea, a to-do list, or anything at all. It all stays tidy in one place.';

  @override
  String get createFirstNote => 'Create your first note';

  @override
  String get untitledNote => 'Untitled';

  @override
  String get emptyNotePreview => 'Empty note';

  @override
  String get syncCloudTooltip => 'Sync now';

  @override
  String get openProfileTooltip => 'Open settings';

  @override
  String get avatarSemantics => 'Profile photo';

  @override
  String get justNow => 'Just now';

  @override
  String minutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String hoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String get shareNote => 'Share';

  @override
  String get formatLink => 'Link';

  @override
  String get linkNeedsSelection => 'Select some text first, then add a link.';

  @override
  String get linkDialogTitle => 'Add link';

  @override
  String get linkHint => 'https://example.com';

  @override
  String get linkDialogHint => 'Leave empty to remove the link.';

  @override
  String get linkInvalid => 'Enter a valid link.';

  @override
  String get folderNameRequired => 'Folder name can\'t be empty.';

  @override
  String get actionsLabel => 'More options';

  @override
  String get pinNote => 'Pin';

  @override
  String get unpinNote => 'Unpin';

  @override
  String get noteColor => 'Note color';

  @override
  String get changeLabel => 'Labels';

  @override
  String get moveToFolder => 'Move to folder';

  @override
  String get noFolder => 'No folder';

  @override
  String get archiveNote => 'Archive';

  @override
  String get unarchiveNote => 'Unarchive';

  @override
  String get deleteNote => 'Delete';

  @override
  String get noteTrashed => 'Note moved to Trash';

  @override
  String get noteArchived => 'Note archived';

  @override
  String get noteUnarchived => 'Note unarchived';

  @override
  String get noteRestored => 'Note restored';

  @override
  String get noteDeletedForever => 'Note deleted permanently';

  @override
  String folderMoved(String name) {
    return 'Moved to $name';
  }

  @override
  String get folderMovedToNone => 'Moved to No folder';

  @override
  String get titleHint => 'Title';

  @override
  String get addChecklistItem => 'Add item';

  @override
  String get checklistItemHint => 'List item';

  @override
  String get removeChecklistItem => 'Remove item';

  @override
  String get editorBodyHint => 'Write something...';

  @override
  String get formatBold => 'Bold';

  @override
  String get formatItalic => 'Italic';

  @override
  String get formatUnderline => 'Underline';

  @override
  String get formatStrike => 'Strikethrough';

  @override
  String get formatH1 => 'Heading 1';

  @override
  String get formatH2 => 'Heading 2';

  @override
  String get formatBullet => 'Bulleted list';

  @override
  String get formatNumber => 'Numbered list';

  @override
  String get addImage => 'Add image';

  @override
  String get imageFromGallery => 'Gallery';

  @override
  String get imageFromCamera => 'Camera';

  @override
  String get imagePickError => 'Couldn\'t get the image';

  @override
  String get imageSourceTitle => 'Add image';

  @override
  String get removeImage => 'Remove image';

  @override
  String get removeImageBody => 'The image will be removed from this note.';

  @override
  String get addReminder => 'Add reminder';

  @override
  String get editReminder => 'Edit reminder';

  @override
  String get reminderDisabled => 'Reminder turned off';

  @override
  String get backTooltip => 'Back';

  @override
  String get moreActions => 'More';

  @override
  String get reminderSheetTitle => 'Reminder';

  @override
  String get reminderDateTimeLabel => 'Date & time';

  @override
  String get reminderRepeatLabel => 'Repeat';

  @override
  String get reminderCustom => 'Custom';

  @override
  String get monthsShort => 'mo';

  @override
  String get unitDay => 'day';

  @override
  String get unitWeek => 'week';

  @override
  String get unitMonth => 'month';

  @override
  String get unitYear => 'year';

  @override
  String everyInterval(int count, String unit) {
    return 'Every $count $unit';
  }

  @override
  String reminderNextPreview(String dates) {
    return 'Next: $dates';
  }

  @override
  String get disableReminder => 'Turn off reminder';

  @override
  String get saveReminder => 'Save reminder';

  @override
  String get reminderSaved => 'Reminder saved';

  @override
  String reminderScheduleLine(int count, String unit) {
    return 'Every $count $unit';
  }

  @override
  String get notificationPermissionDenied =>
      'Notification permission is off. Enable it in your phone settings so reminders can appear.';

  @override
  String reminderStartsAt(String date) {
    return 'Starts $date';
  }

  @override
  String get remindersTabTitle => 'Reminders';

  @override
  String get dueSection => 'Due';

  @override
  String get upcomingSection => 'Upcoming';

  @override
  String get markReminderDone => 'Mark done';

  @override
  String reminderDoneNext(String date) {
    return 'Done. Next: $date';
  }

  @override
  String get noRemindersTitle => 'No reminders yet';

  @override
  String get noRemindersBody =>
      'Open a note, tap the bell icon, and choose when you want to be reminded.';

  @override
  String get allCaughtUp => 'Nothing is due.';

  @override
  String get googleCalendarBannerOff =>
      'Connect Google Calendar so your reminders also show up on your calendar.';

  @override
  String get googleCalendarBannerConnect => 'Connect';

  @override
  String get googleCalendarBannerReauth =>
      'Google Calendar access needs to be refreshed. Tap to reconnect.';

  @override
  String get googleCalendarBannerReconnect => 'Reconnect';

  @override
  String reminderNextAt(String date) {
    return 'Next $date';
  }

  @override
  String dueSince(String date) {
    return 'Due since $date';
  }

  @override
  String get searchTitle => 'Search';

  @override
  String get searchHint => 'Search notes...';

  @override
  String get searchFilterAll => 'All';

  @override
  String get searchEmptyTitle => 'Search your notes';

  @override
  String get searchEmptyBody =>
      'Type a keyword or pick a label to filter your notes.';

  @override
  String get searchNoResultTitle => 'Nothing found';

  @override
  String get searchNoResultBody => 'Try another keyword or filter.';

  @override
  String get archiveTitle => 'Archive';

  @override
  String get archiveEmptyTitle => 'Archive is empty';

  @override
  String get archiveEmptyBody => 'Notes you archive will show up here.';

  @override
  String get trashTitle => 'Trash';

  @override
  String get trashEmptyTitle => 'Trash is empty';

  @override
  String get trashEmptyBody =>
      'Deleted notes show up here before they are removed for good.';

  @override
  String get restore => 'Restore';

  @override
  String get deleteForever => 'Delete forever';

  @override
  String get deleteForeverTitle => 'Delete forever?';

  @override
  String get deleteForeverBody =>
      'This note will be gone for good and cannot be brought back.';

  @override
  String get emptyTrash => 'Empty Trash';

  @override
  String get emptyTrashTitle => 'Empty Trash?';

  @override
  String get emptyTrashBody =>
      'Every note in Trash will be deleted permanently.';

  @override
  String get trashEmptyDone => 'Trash emptied';

  @override
  String deletedAtLabel(String date) {
    return 'Deleted $date';
  }

  @override
  String get trashBanner =>
      'Notes in Trash can\'t be opened. Restore one first to edit it.';

  @override
  String get labelsTitle => 'Labels';

  @override
  String get newLabel => 'New label';

  @override
  String get editLabel => 'Edit label';

  @override
  String get labelNameHint => 'Label name';

  @override
  String get labelColorLabel => 'Label color';

  @override
  String deleteLabelTitle(String name) {
    return 'Delete label \"$name\"?';
  }

  @override
  String get deleteLabelBody =>
      'The label will be removed from every note. Your notes stay untouched.';

  @override
  String get noLabelsTitle => 'No labels yet';

  @override
  String get noLabelsBody =>
      'Create labels to tag notes, such as Work or Ideas.';

  @override
  String get createLabel => 'Create label';

  @override
  String get labelNameRequired => 'Label name can\'t be empty.';

  @override
  String get labelDeleted => 'Label deleted';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get accountSection => 'Account';

  @override
  String get syncSection => 'Sync';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncing => 'Syncing...';

  @override
  String lastSynced(String time) {
    return 'Last synced $time';
  }

  @override
  String get neverSynced => 'Never synced';

  @override
  String get offlineBanner =>
      'You\'re offline. Changes are saved on this device and will sync when you\'re back online.';

  @override
  String get syncDone => 'Sync complete';

  @override
  String get syncFailed => 'Sync failed. Try again later.';

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting to sync',
      one: '1 change waiting to sync',
      zero: 'All changes are saved',
    );
    return '$_temp0';
  }

  @override
  String get calendarSection => 'Google Calendar';

  @override
  String get calendarDesc =>
      'Reminders are copied one-way to Google Calendar. Edit or delete them from this app.';

  @override
  String get calendarConnected => 'Connected';

  @override
  String get calendarNotConnected => 'Not connected';

  @override
  String get calendarNeedsAuth => 'Access needs refresh';

  @override
  String get calendarConnect => 'Connect';

  @override
  String get calendarReconnect => 'Reconnect';

  @override
  String get calendarDisable => 'Turn off';

  @override
  String get calendarDisableTitle => 'Turn off Google Calendar?';

  @override
  String get calendarDisableBody =>
      'Every reminder event created by this app will be removed from Google Calendar. Reminders inside the app keep working.';

  @override
  String get calendarEnabledToast => 'Google Calendar connected';

  @override
  String get calendarDisabledToast => 'Google Calendar turned off';

  @override
  String get calendarConnectFailed =>
      'Couldn\'t connect Google Calendar. Try again.';

  @override
  String get calendarSyncing => 'Syncing to calendar...';

  @override
  String calendarPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders waiting to be copied',
      one: '1 reminder waiting to be copied',
    );
    return '$_temp0';
  }

  @override
  String get calendarAllSynced => 'All reminders are copied';

  @override
  String get appearanceSection => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageSystemValue => 'Follows system language';

  @override
  String get manageSection => 'Manage';

  @override
  String get aboutSection => 'About';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutTitle => 'Sign out?';

  @override
  String get signOutBody =>
      'Notes stay on this device and sync again the next time you sign in.';

  @override
  String labelsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count labels',
      one: '1 label',
      zero: 'No labels',
    );
    return '$_temp0';
  }

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
      zero: 'No notes',
    );
    return '$_temp0';
  }

  @override
  String get archiveSubtitle => 'Notes you\'ve archived';

  @override
  String get trashSubtitle => 'Notes you\'ve deleted';

  @override
  String get labelsSubtitle => 'Group with colors';

  @override
  String get allNotes => 'All Notes';

  @override
  String get myFolders => 'My folders';

  @override
  String get recentNotes => 'Recent notes';

  @override
  String get homeEmptyTitle => 'Nothing here yet';

  @override
  String get homeEmptyBody =>
      'Notes kept outside folders show up here. Notes inside a folder stay in that folder.';

  @override
  String homeGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get todayTitle => 'Today';

  @override
  String get todayEmptyHint => 'No tasks for today';

  @override
  String get todayCompletedTitle => 'Completed';

  @override
  String get todayAllDone => 'All done for today';

  @override
  String get todayShowCompleted => 'Show completed';

  @override
  String get todayHideCompleted => 'Hide completed';

  @override
  String todayCompletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completed',
      one: '1 completed',
    );
    return '$_temp0';
  }

  @override
  String get onboardingHeadline => 'Good bye messy notes.';

  @override
  String get onboardingHighlight => 'Hello, Notee.';

  @override
  String get selectAll => 'Select all';

  @override
  String get textFormat => 'Text format';

  @override
  String get colorDefault => 'Default color';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorCyan => 'Cyan';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorLime => 'Lime';

  @override
  String get colorPink => 'Pink';

  @override
  String get alignLeft => 'Align left';

  @override
  String get alignCenter => 'Center';

  @override
  String get alignRight => 'Align right';

  @override
  String get alignJustify => 'Justify';

  @override
  String get updatesSection => 'App updates';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String updateAvailableBody(String version) {
    return 'Version $version can be downloaded and installed right here in the app.';
  }

  @override
  String get updateDownload => 'Download update';

  @override
  String get updateDownloading => 'Downloading update...';

  @override
  String updateDownloadingPercent(int percent) {
    return 'Downloading... $percent%';
  }

  @override
  String get updateReadyTitle => 'Update ready to install';

  @override
  String get updateReadyBody =>
      'The download is complete. Install it to finish updating Note.';

  @override
  String get updateInstall => 'Install update';

  @override
  String get updatePermissionBody =>
      'Allow Note to install apps in Settings, then come back here to finish installing.';

  @override
  String get updateOpenSettings => 'Open settings';

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateChecking => 'Checking for updates...';

  @override
  String get updateUpToDate => 'Note is up to date';

  @override
  String get updateUpToDateToast => 'You\'re on the latest version.';

  @override
  String get updateCheckFailed =>
      'Couldn\'t check for updates. Try again later.';

  @override
  String get updateDownloadFailed =>
      'Download failed. Check your connection and try again.';

  @override
  String get updateInstallFailed => 'Couldn\'t open the installer. Try again.';

  @override
  String get updateRetry => 'Try again';

  @override
  String get updateDismiss => 'Dismiss update notice';

  @override
  String get updateTileIdle => 'Check for the latest version';

  @override
  String get updateTileUpToDate => 'You\'re on the latest version';

  @override
  String updateTileAvailable(String version, String size) {
    return 'Version $version is available · $size';
  }

  @override
  String get updateTileReady => 'Ready to install';

  @override
  String get updateTilePermission => 'Waiting for install permission';

  @override
  String get updateTileError => 'Couldn\'t check for updates';

  @override
  String get updateSizeLabel => 'File size';

  @override
  String get updateNewVersionLabel => 'New version';

  @override
  String get updateInstalledLabel => 'Installed version';

  @override
  String get updateReleaseNotes => 'What\'s new';

  @override
  String get updateSizeUnknown => 'Unknown size';

  @override
  String updateDownloadWithSize(String size) {
    return 'Download update · $size';
  }

  @override
  String updateProgressReceivedTotal(String received, String total) {
    return '$received of $total';
  }

  @override
  String get updatePageUpToDateTitle => 'You\'re up to date';

  @override
  String updatePageUpToDateBody(String version) {
    return 'Note $version is the latest version available.';
  }

  @override
  String get updateCheckAgain => 'Check again';

  @override
  String get updatePageDownloadingTitle => 'Downloading update';

  @override
  String get updatePageIntro =>
      'Updates are checked, downloaded and installed right here, no browser needed.';

  @override
  String get updateSourceLabel => 'Source';

  @override
  String get updateSourceGithub => 'GitHub Releases';
}
