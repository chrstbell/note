import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get appName;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionLabel(String version);

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'All your notes, one place.'**
  String get tagline;

  /// No description provided for @authSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture ideas, checklists, and reminders. Organized in folders, safe in your account.'**
  String get authSubtitle;

  /// No description provided for @signInWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInWithGoogle;

  /// No description provided for @authSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in...'**
  String get authSigningIn;

  /// No description provided for @authError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in. Check your connection and try again.'**
  String get authError;

  /// No description provided for @authNotConfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'Configuration is incomplete'**
  String get authNotConfiguredTitle;

  /// No description provided for @authNotConfiguredBody.
  ///
  /// In en, this message translates to:
  /// **'Set SUPABASE_URL, SUPABASE_ANON_KEY, and GOOGLE_WEB_CLIENT_ID at build time. Full steps are in the README.'**
  String get authNotConfiguredBody;

  /// No description provided for @setupMissingLabel.
  ///
  /// In en, this message translates to:
  /// **'Missing at build time:'**
  String get setupMissingLabel;

  /// No description provided for @featureFolders.
  ///
  /// In en, this message translates to:
  /// **'Tidy folders to keep notes apart'**
  String get featureFolders;

  /// No description provided for @featureRich.
  ///
  /// In en, this message translates to:
  /// **'Write, check off lists, attach images'**
  String get featureRich;

  /// No description provided for @featureReminder.
  ///
  /// In en, this message translates to:
  /// **'Repeating reminders synced to Google Calendar'**
  String get featureReminder;

  /// No description provided for @authLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Once signed in, the app keeps working offline.'**
  String get authLocalNote;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String greeting(String name);

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get homeTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get navReminders;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @newNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get newNote;

  /// No description provided for @foldersTitle.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get foldersTitle;

  /// No description provided for @newFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// No description provided for @folderNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderNameLabel;

  /// No description provided for @folderColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder color'**
  String get folderColorLabel;

  /// No description provided for @renameFolder.
  ///
  /// In en, this message translates to:
  /// **'Rename folder'**
  String get renameFolder;

  /// No description provided for @deleteFolder.
  ///
  /// In en, this message translates to:
  /// **'Delete folder'**
  String get deleteFolder;

  /// No description provided for @deleteFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete folder \"{name}\"?'**
  String deleteFolderTitle(String name);

  /// No description provided for @deleteFolderBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{This folder is empty and will be deleted.} =1{The folder and 1 note inside it will be deleted. The note moves to Trash.} other{The folder and {count} notes inside it will be deleted. The notes move to Trash.}}'**
  String deleteFolderBody(int count);

  /// No description provided for @folderNoteCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note} other{{count} notes}}'**
  String folderNoteCount(int count);

  /// No description provided for @emptyFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty'**
  String get emptyFolderTitle;

  /// No description provided for @emptyFolderBody.
  ///
  /// In en, this message translates to:
  /// **'Create the first note in this folder.'**
  String get emptyFolderBody;

  /// No description provided for @pinnedTitle.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinnedTitle;

  /// No description provided for @otherNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Other notes'**
  String get otherNotesTitle;

  /// No description provided for @notesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesSectionTitle;

  /// No description provided for @noNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get noNotesTitle;

  /// No description provided for @noNotesBody.
  ///
  /// In en, this message translates to:
  /// **'Start with an idea, a to-do list, or anything at all. It all stays tidy in one place.'**
  String get noNotesBody;

  /// No description provided for @createFirstNote.
  ///
  /// In en, this message translates to:
  /// **'Create your first note'**
  String get createFirstNote;

  /// No description provided for @untitledNote.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitledNote;

  /// No description provided for @emptyNotePreview.
  ///
  /// In en, this message translates to:
  /// **'Empty note'**
  String get emptyNotePreview;

  /// No description provided for @syncCloudTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncCloudTooltip;

  /// No description provided for @openProfileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openProfileTooltip;

  /// No description provided for @avatarSemantics.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get avatarSemantics;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String minutesAgo(int count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} h ago'**
  String hoursAgo(int count);

  /// No description provided for @shareNote.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareNote;

  /// No description provided for @formatLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get formatLink;

  /// No description provided for @linkNeedsSelection.
  ///
  /// In en, this message translates to:
  /// **'Select some text first, then add a link.'**
  String get linkNeedsSelection;

  /// No description provided for @linkDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get linkDialogTitle;

  /// No description provided for @linkHint.
  ///
  /// In en, this message translates to:
  /// **'https://example.com'**
  String get linkHint;

  /// No description provided for @linkDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to remove the link.'**
  String get linkDialogHint;

  /// No description provided for @linkInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid link.'**
  String get linkInvalid;

  /// No description provided for @folderNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Folder name can\'t be empty.'**
  String get folderNameRequired;

  /// No description provided for @actionsLabel.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get actionsLabel;

  /// No description provided for @pinNote.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get pinNote;

  /// No description provided for @unpinNote.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get unpinNote;

  /// No description provided for @noteColor.
  ///
  /// In en, this message translates to:
  /// **'Note color'**
  String get noteColor;

  /// No description provided for @changeLabel.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
  String get changeLabel;

  /// No description provided for @moveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get moveToFolder;

  /// No description provided for @noFolder.
  ///
  /// In en, this message translates to:
  /// **'No folder'**
  String get noFolder;

  /// No description provided for @archiveNote.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archiveNote;

  /// No description provided for @unarchiveNote.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get unarchiveNote;

  /// No description provided for @deleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteNote;

  /// No description provided for @noteTrashed.
  ///
  /// In en, this message translates to:
  /// **'Note moved to Trash'**
  String get noteTrashed;

  /// No description provided for @noteArchived.
  ///
  /// In en, this message translates to:
  /// **'Note archived'**
  String get noteArchived;

  /// No description provided for @noteUnarchived.
  ///
  /// In en, this message translates to:
  /// **'Note unarchived'**
  String get noteUnarchived;

  /// No description provided for @noteRestored.
  ///
  /// In en, this message translates to:
  /// **'Note restored'**
  String get noteRestored;

  /// No description provided for @noteDeletedForever.
  ///
  /// In en, this message translates to:
  /// **'Note deleted permanently'**
  String get noteDeletedForever;

  /// No description provided for @folderMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved to {name}'**
  String folderMoved(String name);

  /// No description provided for @folderMovedToNone.
  ///
  /// In en, this message translates to:
  /// **'Moved to No folder'**
  String get folderMovedToNone;

  /// No description provided for @titleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleHint;

  /// No description provided for @addChecklistItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addChecklistItem;

  /// No description provided for @checklistItemHint.
  ///
  /// In en, this message translates to:
  /// **'List item'**
  String get checklistItemHint;

  /// No description provided for @removeChecklistItem.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get removeChecklistItem;

  /// No description provided for @editorBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Write something...'**
  String get editorBodyHint;

  /// No description provided for @formatBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get formatBold;

  /// No description provided for @formatItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get formatItalic;

  /// No description provided for @formatUnderline.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get formatUnderline;

  /// No description provided for @formatStrike.
  ///
  /// In en, this message translates to:
  /// **'Strikethrough'**
  String get formatStrike;

  /// No description provided for @formatH1.
  ///
  /// In en, this message translates to:
  /// **'Heading 1'**
  String get formatH1;

  /// No description provided for @formatH2.
  ///
  /// In en, this message translates to:
  /// **'Heading 2'**
  String get formatH2;

  /// No description provided for @formatBullet.
  ///
  /// In en, this message translates to:
  /// **'Bulleted list'**
  String get formatBullet;

  /// No description provided for @formatNumber.
  ///
  /// In en, this message translates to:
  /// **'Numbered list'**
  String get formatNumber;

  /// No description provided for @addImage.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get addImage;

  /// No description provided for @imageFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get imageFromGallery;

  /// No description provided for @imageFromCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get imageFromCamera;

  /// No description provided for @imagePickError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get the image'**
  String get imagePickError;

  /// No description provided for @imageSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get imageSourceTitle;

  /// No description provided for @removeImage.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get removeImage;

  /// No description provided for @removeImageBody.
  ///
  /// In en, this message translates to:
  /// **'The image will be removed from this note.'**
  String get removeImageBody;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get addReminder;

  /// No description provided for @editReminder.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get editReminder;

  /// No description provided for @reminderDisabled.
  ///
  /// In en, this message translates to:
  /// **'Reminder turned off'**
  String get reminderDisabled;

  /// No description provided for @backTooltip.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backTooltip;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreActions;

  /// No description provided for @reminderSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminderSheetTitle;

  /// No description provided for @reminderDateTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Date & time'**
  String get reminderDateTimeLabel;

  /// No description provided for @reminderRepeatLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get reminderRepeatLabel;

  /// No description provided for @reminderCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get reminderCustom;

  /// No description provided for @monthsShort.
  ///
  /// In en, this message translates to:
  /// **'mo'**
  String get monthsShort;

  /// No description provided for @unitDay.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get unitDay;

  /// No description provided for @unitWeek.
  ///
  /// In en, this message translates to:
  /// **'week'**
  String get unitWeek;

  /// No description provided for @unitMonth.
  ///
  /// In en, this message translates to:
  /// **'month'**
  String get unitMonth;

  /// No description provided for @unitYear.
  ///
  /// In en, this message translates to:
  /// **'year'**
  String get unitYear;

  /// No description provided for @everyInterval.
  ///
  /// In en, this message translates to:
  /// **'Every {count} {unit}'**
  String everyInterval(int count, String unit);

  /// No description provided for @reminderNextPreview.
  ///
  /// In en, this message translates to:
  /// **'Next: {dates}'**
  String reminderNextPreview(String dates);

  /// No description provided for @disableReminder.
  ///
  /// In en, this message translates to:
  /// **'Turn off reminder'**
  String get disableReminder;

  /// No description provided for @saveReminder.
  ///
  /// In en, this message translates to:
  /// **'Save reminder'**
  String get saveReminder;

  /// No description provided for @reminderSaved.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved'**
  String get reminderSaved;

  /// No description provided for @reminderScheduleLine.
  ///
  /// In en, this message translates to:
  /// **'Every {count} {unit}'**
  String reminderScheduleLine(int count, String unit);

  /// No description provided for @notificationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notification permission is off. Enable it in your phone settings so reminders can appear.'**
  String get notificationPermissionDenied;

  /// No description provided for @reminderStartsAt.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String reminderStartsAt(String date);

  /// No description provided for @remindersTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersTabTitle;

  /// No description provided for @dueSection.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get dueSection;

  /// No description provided for @upcomingSection.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcomingSection;

  /// No description provided for @markReminderDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get markReminderDone;

  /// No description provided for @reminderDoneNext.
  ///
  /// In en, this message translates to:
  /// **'Done. Next: {date}'**
  String reminderDoneNext(String date);

  /// No description provided for @noRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'No reminders yet'**
  String get noRemindersTitle;

  /// No description provided for @noRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'Open a note, tap the bell icon, and choose when you want to be reminded.'**
  String get noRemindersBody;

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'Nothing is due.'**
  String get allCaughtUp;

  /// No description provided for @googleCalendarBannerOff.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Calendar so your reminders also show up on your calendar.'**
  String get googleCalendarBannerOff;

  /// No description provided for @googleCalendarBannerConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get googleCalendarBannerConnect;

  /// No description provided for @googleCalendarBannerReauth.
  ///
  /// In en, this message translates to:
  /// **'Google Calendar access needs to be refreshed. Tap to reconnect.'**
  String get googleCalendarBannerReauth;

  /// No description provided for @googleCalendarBannerReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get googleCalendarBannerReconnect;

  /// No description provided for @reminderNextAt.
  ///
  /// In en, this message translates to:
  /// **'Next {date}'**
  String reminderNextAt(String date);

  /// No description provided for @dueSince.
  ///
  /// In en, this message translates to:
  /// **'Due since {date}'**
  String dueSince(String date);

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes...'**
  String get searchHint;

  /// No description provided for @searchFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get searchFilterAll;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Search your notes'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Type a keyword or pick a label to filter your notes.'**
  String get searchEmptyBody;

  /// No description provided for @searchNoResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get searchNoResultTitle;

  /// No description provided for @searchNoResultBody.
  ///
  /// In en, this message translates to:
  /// **'Try another keyword or filter.'**
  String get searchNoResultBody;

  /// No description provided for @archiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archiveTitle;

  /// No description provided for @archiveEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive is empty'**
  String get archiveEmptyTitle;

  /// No description provided for @archiveEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Notes you archive will show up here.'**
  String get archiveEmptyBody;

  /// No description provided for @trashTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// No description provided for @trashEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get trashEmptyTitle;

  /// No description provided for @trashEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Deleted notes show up here before they are removed for good.'**
  String get trashEmptyBody;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @deleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get deleteForever;

  /// No description provided for @deleteForeverTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete forever?'**
  String get deleteForeverTitle;

  /// No description provided for @deleteForeverBody.
  ///
  /// In en, this message translates to:
  /// **'This note will be gone for good and cannot be brought back.'**
  String get deleteForeverBody;

  /// No description provided for @emptyTrash.
  ///
  /// In en, this message translates to:
  /// **'Empty Trash'**
  String get emptyTrash;

  /// No description provided for @emptyTrashTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty Trash?'**
  String get emptyTrashTitle;

  /// No description provided for @emptyTrashBody.
  ///
  /// In en, this message translates to:
  /// **'Every note in Trash will be deleted permanently.'**
  String get emptyTrashBody;

  /// No description provided for @trashEmptyDone.
  ///
  /// In en, this message translates to:
  /// **'Trash emptied'**
  String get trashEmptyDone;

  /// No description provided for @deletedAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Deleted {date}'**
  String deletedAtLabel(String date);

  /// No description provided for @trashBanner.
  ///
  /// In en, this message translates to:
  /// **'Notes in Trash can\'t be opened. Restore one first to edit it.'**
  String get trashBanner;

  /// No description provided for @labelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
  String get labelsTitle;

  /// No description provided for @newLabel.
  ///
  /// In en, this message translates to:
  /// **'New label'**
  String get newLabel;

  /// No description provided for @editLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit label'**
  String get editLabel;

  /// No description provided for @labelNameHint.
  ///
  /// In en, this message translates to:
  /// **'Label name'**
  String get labelNameHint;

  /// No description provided for @labelColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Label color'**
  String get labelColorLabel;

  /// No description provided for @deleteLabelTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete label \"{name}\"?'**
  String deleteLabelTitle(String name);

  /// No description provided for @deleteLabelBody.
  ///
  /// In en, this message translates to:
  /// **'The label will be removed from every note. Your notes stay untouched.'**
  String get deleteLabelBody;

  /// No description provided for @noLabelsTitle.
  ///
  /// In en, this message translates to:
  /// **'No labels yet'**
  String get noLabelsTitle;

  /// No description provided for @noLabelsBody.
  ///
  /// In en, this message translates to:
  /// **'Create labels to tag notes, such as Work or Ideas.'**
  String get noLabelsBody;

  /// No description provided for @createLabel.
  ///
  /// In en, this message translates to:
  /// **'Create label'**
  String get createLabel;

  /// No description provided for @labelNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Label name can\'t be empty.'**
  String get labelNameRequired;

  /// No description provided for @labelDeleted.
  ///
  /// In en, this message translates to:
  /// **'Label deleted'**
  String get labelDeleted;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @accountSection.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSection;

  /// No description provided for @syncSection.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncSection;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncing;

  /// No description provided for @lastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced {time}'**
  String lastSynced(String time);

  /// No description provided for @neverSynced.
  ///
  /// In en, this message translates to:
  /// **'Never synced'**
  String get neverSynced;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Changes are saved on this device and will sync when you\'re back online.'**
  String get offlineBanner;

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'Sync complete'**
  String get syncDone;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed. Try again later.'**
  String get syncFailed;

  /// No description provided for @pendingChanges.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{All changes are saved} =1{1 change waiting to sync} other{{count} changes waiting to sync}}'**
  String pendingChanges(int count);

  /// No description provided for @calendarSection.
  ///
  /// In en, this message translates to:
  /// **'Google Calendar'**
  String get calendarSection;

  /// No description provided for @calendarDesc.
  ///
  /// In en, this message translates to:
  /// **'Reminders are copied one-way to Google Calendar. Edit or delete them from this app.'**
  String get calendarDesc;

  /// No description provided for @calendarConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get calendarConnected;

  /// No description provided for @calendarNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get calendarNotConnected;

  /// No description provided for @calendarNeedsAuth.
  ///
  /// In en, this message translates to:
  /// **'Access needs refresh'**
  String get calendarNeedsAuth;

  /// No description provided for @calendarConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get calendarConnect;

  /// No description provided for @calendarReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get calendarReconnect;

  /// No description provided for @calendarDisable.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get calendarDisable;

  /// No description provided for @calendarDisableTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off Google Calendar?'**
  String get calendarDisableTitle;

  /// No description provided for @calendarDisableBody.
  ///
  /// In en, this message translates to:
  /// **'Every reminder event created by this app will be removed from Google Calendar. Reminders inside the app keep working.'**
  String get calendarDisableBody;

  /// No description provided for @calendarEnabledToast.
  ///
  /// In en, this message translates to:
  /// **'Google Calendar connected'**
  String get calendarEnabledToast;

  /// No description provided for @calendarDisabledToast.
  ///
  /// In en, this message translates to:
  /// **'Google Calendar turned off'**
  String get calendarDisabledToast;

  /// No description provided for @calendarConnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect Google Calendar. Try again.'**
  String get calendarConnectFailed;

  /// No description provided for @calendarSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing to calendar...'**
  String get calendarSyncing;

  /// No description provided for @calendarPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reminder waiting to be copied} other{{count} reminders waiting to be copied}}'**
  String calendarPending(int count);

  /// No description provided for @calendarAllSynced.
  ///
  /// In en, this message translates to:
  /// **'All reminders are copied'**
  String get calendarAllSynced;

  /// No description provided for @appearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceSection;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageSystemValue.
  ///
  /// In en, this message translates to:
  /// **'Follows system language'**
  String get languageSystemValue;

  /// No description provided for @manageSection.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manageSection;

  /// No description provided for @aboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSection;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersion(String version);

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutTitle;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'Notes stay on this device and sync again the next time you sign in.'**
  String get signOutBody;

  /// No description provided for @labelsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No labels} =1{1 label} other{{count} labels}}'**
  String labelsCount(int count);

  /// No description provided for @notesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No notes} =1{1 note} other{{count} notes}}'**
  String notesCount(int count);

  /// No description provided for @archiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notes you\'ve archived'**
  String get archiveSubtitle;

  /// No description provided for @trashSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notes you\'ve deleted'**
  String get trashSubtitle;

  /// No description provided for @labelsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Group with colors'**
  String get labelsSubtitle;

  /// No description provided for @allNotes.
  ///
  /// In en, this message translates to:
  /// **'All Notes'**
  String get allNotes;

  /// No description provided for @myFolders.
  ///
  /// In en, this message translates to:
  /// **'My folders'**
  String get myFolders;

  /// No description provided for @recentNotes.
  ///
  /// In en, this message translates to:
  /// **'Recent notes'**
  String get recentNotes;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Notes kept outside folders show up here. Notes inside a folder stay in that folder.'**
  String get homeEmptyBody;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String homeGreeting(String name);

  /// No description provided for @todayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayTitle;

  /// No description provided for @todayEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'No tasks for today'**
  String get todayEmptyHint;

  /// No description provided for @todayCompletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get todayCompletedTitle;

  /// No description provided for @todayAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done for today'**
  String get todayAllDone;

  /// No description provided for @todayShowCompleted.
  ///
  /// In en, this message translates to:
  /// **'Show completed'**
  String get todayShowCompleted;

  /// No description provided for @todayHideCompleted.
  ///
  /// In en, this message translates to:
  /// **'Hide completed'**
  String get todayHideCompleted;

  /// No description provided for @todayCompletedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 completed} other{{count} completed}}'**
  String todayCompletedCount(int count);

  /// No description provided for @onboardingHeadline.
  ///
  /// In en, this message translates to:
  /// **'Good bye messy notes.'**
  String get onboardingHeadline;

  /// No description provided for @onboardingHighlight.
  ///
  /// In en, this message translates to:
  /// **'Hello, Notee.'**
  String get onboardingHighlight;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @textFormat.
  ///
  /// In en, this message translates to:
  /// **'Text format'**
  String get textFormat;

  /// No description provided for @colorDefault.
  ///
  /// In en, this message translates to:
  /// **'Default color'**
  String get colorDefault;

  /// No description provided for @colorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colorBlue;

  /// No description provided for @colorCyan.
  ///
  /// In en, this message translates to:
  /// **'Cyan'**
  String get colorCyan;

  /// No description provided for @colorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorGreen;

  /// No description provided for @colorLime.
  ///
  /// In en, this message translates to:
  /// **'Lime'**
  String get colorLime;

  /// No description provided for @colorPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get colorPink;

  /// No description provided for @alignLeft.
  ///
  /// In en, this message translates to:
  /// **'Align left'**
  String get alignLeft;

  /// No description provided for @alignCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get alignCenter;

  /// No description provided for @alignRight.
  ///
  /// In en, this message translates to:
  /// **'Align right'**
  String get alignRight;

  /// No description provided for @alignJustify.
  ///
  /// In en, this message translates to:
  /// **'Justify'**
  String get alignJustify;

  /// No description provided for @updatesSection.
  ///
  /// In en, this message translates to:
  /// **'App updates'**
  String get updatesSection;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// No description provided for @updateAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'Version {version} can be downloaded and installed right here in the app.'**
  String updateAvailableBody(String version);

  /// No description provided for @updateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download update'**
  String get updateDownload;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading update...'**
  String get updateDownloading;

  /// No description provided for @updateDownloadingPercent.
  ///
  /// In en, this message translates to:
  /// **'Downloading... {percent}%'**
  String updateDownloadingPercent(int percent);

  /// No description provided for @updateReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Update ready to install'**
  String get updateReadyTitle;

  /// No description provided for @updateReadyBody.
  ///
  /// In en, this message translates to:
  /// **'The download is complete. Install it to finish updating Note.'**
  String get updateReadyBody;

  /// No description provided for @updateInstall.
  ///
  /// In en, this message translates to:
  /// **'Install update'**
  String get updateInstall;

  /// No description provided for @updatePermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Allow Note to install apps in Settings, then come back here to finish installing.'**
  String get updatePermissionBody;

  /// No description provided for @updateOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get updateOpenSettings;

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheck;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates...'**
  String get updateChecking;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Note is up to date'**
  String get updateUpToDate;

  /// No description provided for @updateUpToDateToast.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the latest version.'**
  String get updateUpToDateToast;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for updates. Try again later.'**
  String get updateCheckFailed;

  /// No description provided for @updateDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed. Check your connection and try again.'**
  String get updateDownloadFailed;

  /// No description provided for @updateInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the installer. Try again.'**
  String get updateInstallFailed;

  /// No description provided for @updateRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get updateRetry;

  /// No description provided for @updateDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss update notice'**
  String get updateDismiss;

  /// No description provided for @updateTileIdle.
  ///
  /// In en, this message translates to:
  /// **'Check for the latest version'**
  String get updateTileIdle;

  /// No description provided for @updateTileUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the latest version'**
  String get updateTileUpToDate;

  /// No description provided for @updateTileAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available · {size}'**
  String updateTileAvailable(String version, String size);

  /// No description provided for @updateTileReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to install'**
  String get updateTileReady;

  /// No description provided for @updateTilePermission.
  ///
  /// In en, this message translates to:
  /// **'Waiting for install permission'**
  String get updateTilePermission;

  /// No description provided for @updateTileError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for updates'**
  String get updateTileError;

  /// No description provided for @updateSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'File size'**
  String get updateSizeLabel;

  /// No description provided for @updateNewVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'New version'**
  String get updateNewVersionLabel;

  /// No description provided for @updateInstalledLabel.
  ///
  /// In en, this message translates to:
  /// **'Installed version'**
  String get updateInstalledLabel;

  /// No description provided for @updateReleaseNotes.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateReleaseNotes;

  /// No description provided for @updateSizeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown size'**
  String get updateSizeUnknown;

  /// No description provided for @updateDownloadWithSize.
  ///
  /// In en, this message translates to:
  /// **'Download update · {size}'**
  String updateDownloadWithSize(String size);

  /// No description provided for @updateProgressReceivedTotal.
  ///
  /// In en, this message translates to:
  /// **'{received} of {total}'**
  String updateProgressReceivedTotal(String received, String total);

  /// No description provided for @updatePageUpToDateTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re up to date'**
  String get updatePageUpToDateTitle;

  /// No description provided for @updatePageUpToDateBody.
  ///
  /// In en, this message translates to:
  /// **'Note {version} is the latest version available.'**
  String updatePageUpToDateBody(String version);

  /// No description provided for @updateCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get updateCheckAgain;

  /// No description provided for @updatePageDownloadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading update'**
  String get updatePageDownloadingTitle;

  /// No description provided for @updatePageIntro.
  ///
  /// In en, this message translates to:
  /// **'Updates are checked, downloaded and installed right here, no browser needed.'**
  String get updatePageIntro;

  /// No description provided for @updateSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get updateSourceLabel;

  /// No description provided for @updateSourceGithub.
  ///
  /// In en, this message translates to:
  /// **'GitHub Releases'**
  String get updateSourceGithub;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
