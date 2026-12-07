// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Family Tree';

  @override
  String get aboutText =>
      'Build, explore and share your family tree. Works offline; sign in to sync across devices.';

  @override
  String get account => 'Account';

  @override
  String get add => 'Add';

  @override
  String get addBrother => 'Brother';

  @override
  String get addSister => 'Sister';

  @override
  String get addFather => 'Father';

  @override
  String get addMother => 'Mother';

  @override
  String get addSon => 'Son';

  @override
  String get addDaughter => 'Daughter';

  @override
  String get addHusband => 'Husband';

  @override
  String get addWife => 'Wife';

  @override
  String get addFirstPerson => 'Add the first person';

  @override
  String get addPerson => 'Add person';

  @override
  String get addRelative => 'Add a relative';

  @override
  String get addResidence => 'Add residence';

  @override
  String get editResidence => 'Edit residence';

  @override
  String get ancestorGenerations => 'Ancestor generations';

  @override
  String get descendantGenerations => 'Descendant generations';

  @override
  String get basicInfo => 'Basic information';

  @override
  String get calendar => 'Calendar';

  @override
  String get calendarBoth => 'Gregorian and Hijri';

  @override
  String get calendarGregorian => 'Gregorian';

  @override
  String get calendarHijri => 'Hijri';

  @override
  String get cancel => 'Cancel';

  @override
  String get cardContents => 'Show on each card';

  @override
  String get checkEmail => 'Check your email to continue.';

  @override
  String get children => 'Children';

  @override
  String get chooseOtherParent => 'Who is the other parent?';

  @override
  String get choosePerson => 'Choose a person';

  @override
  String get choosePhoto => 'Choose photo';

  @override
  String get takePhoto => 'Camera';

  @override
  String get removePhoto => 'Remove';

  @override
  String get clear => 'Clear';

  @override
  String get cloudNotConfigured => 'Cloud sync is not configured';

  @override
  String get cloudNotConfiguredHint =>
      'Build the app with SUPABASE_URL and SUPABASE_ANON_KEY to enable sign-in. Your tree is saved on this device.';

  @override
  String get cloudSynced => 'Saved online';

  @override
  String get localOnly => 'Saved on this device';

  @override
  String get confirm => 'Confirm';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get copied => 'Copied';

  @override
  String get createAccount => 'Create account';

  @override
  String get deceased => 'Deceased';

  @override
  String get deletePerson => 'Delete person';

  @override
  String get displayOptions => 'Display options';

  @override
  String get done => 'Done';

  @override
  String get edit => 'Edit';

  @override
  String get editMarriage => 'Marriage details';

  @override
  String get editPerson => 'Edit person';

  @override
  String get email => 'Email';

  @override
  String get emptyTitle => 'Start your family tree';

  @override
  String get emptyBody =>
      'Add yourself or an ancestor, then add parents, spouses and children around them.';

  @override
  String get endDate => 'End date';

  @override
  String get evBorn => 'Born';

  @override
  String get evDied => 'Died';

  @override
  String get exportGedcom => 'Export GEDCOM';

  @override
  String get importGedcom => 'Import GEDCOM';

  @override
  String get exportImage => 'Export tree as image';

  @override
  String get exportPdf => 'Export / print PDF';

  @override
  String get faceConsent => 'Allow face similarity comparison';

  @override
  String get faceConsentHint =>
      'Required before this photo can be compared. Get consent from the person (or a guardian).';

  @override
  String get faceFailed => 'Comparison failed';

  @override
  String get faceNoConsent =>
      'This person has no photo or has not consented to face comparison. Edit the person to enable it.';

  @override
  String get faceNoFace => 'No face could be detected in the photo.';

  @override
  String get faceNotConfigured =>
      'Face similarity needs the cloud service. Configure Supabase first.';

  @override
  String get faceNotSignedIn => 'Sign in to use face similarity.';

  @override
  String get facePrivacy =>
      'Photos are sent securely to the comparison service only when you press the button, are not stored by it, and only people who consented are compared.';

  @override
  String get faceSimilarity => 'Face similarity';

  @override
  String get findLookalikes => 'Who looks most alike?';

  @override
  String get familyMap => 'Family map';

  @override
  String get familyName => 'Family name';

  @override
  String get givenName => 'First name';

  @override
  String get female => 'Female';

  @override
  String get male => 'Male';

  @override
  String get unknownGender => 'Unknown';

  @override
  String get gender => 'Gender';

  @override
  String get fieldAge => 'Age';

  @override
  String get fieldBirthDate => 'Date of birth';

  @override
  String get fieldBirthPlace => 'Place of birth';

  @override
  String get fieldDeathDate => 'Date of death';

  @override
  String get fieldKunya => 'Kunya';

  @override
  String get fieldLineage => 'Lineage';

  @override
  String get fieldPhoto => 'Photo';

  @override
  String get fieldResidence => 'Residence';

  @override
  String get fieldTribe => 'Tribe / clan';

  @override
  String get kunyaHint => 'e.g. Abu Mohammed';

  @override
  String get nickname => 'Nickname / title';

  @override
  String get firstPerson => 'First person';

  @override
  String get secondPerson => 'Second person';

  @override
  String get focusLabel => 'Focus';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get fromDate => 'From';

  @override
  String get toDate => 'To';

  @override
  String get geneticRelatedness => 'Genetic relatedness (from the tree)';

  @override
  String get geneticRelatednessHint =>
      'Expected share of DNA inherited from common ancestors, calculated from biological links only. Siblings ≈ 50%, first cousins ≈ 12.5%.';

  @override
  String get haveAccount => 'I already have an account';

  @override
  String get noAccount => 'Create a new account';

  @override
  String get importEmpty => 'No people found in the file.';

  @override
  String get importMerge => 'Merge';

  @override
  String get importReplace => 'Replace';

  @override
  String get importTitle => 'Import GEDCOM';

  @override
  String get invalidEmail => 'Enter a valid email';

  @override
  String get kindAdoptive => 'Adoptive / guardian';

  @override
  String get kindBiological => 'Biological';

  @override
  String get kindMilk => 'Milk (nursing)';

  @override
  String get language => 'Language';

  @override
  String get lifeEvents => 'Life events';

  @override
  String get lineageSon => 'bin';

  @override
  String get lineageDaughter => 'bint';

  @override
  String get linkExistingChild => 'Link an existing child';

  @override
  String get linkExistingParent => 'Link an existing parent';

  @override
  String get linkExistingSpouse => 'Link an existing spouse';

  @override
  String get linkType => 'Relationship type';

  @override
  String get loadSample => 'Load sample family';

  @override
  String get mahramStatus => 'Mahram status';

  @override
  String get mahramBlood => 'Mahram by lineage (نسب)';

  @override
  String get mahramMilk => 'Mahram by nursing (رضاعة)';

  @override
  String get mahramMarriage => 'Mahram by marriage (مصاهرة)';

  @override
  String get mahramConsummation =>
      'Applies only if the marriage was consummated.';

  @override
  String get mahramDisclaimer =>
      'Calculated only from the relationships recorded in the tree. For guidance only: consult a qualified scholar for rulings.';

  @override
  String get mahramFormerSpouse => 'Former spouse: not mahram';

  @override
  String get mahramSameGender => 'Same gender: not applicable';

  @override
  String get mahramSpouse => 'Spouses';

  @override
  String get mahramUnknownGender => 'Set both genders to calculate';

  @override
  String get notMahram => 'Not mahram';

  @override
  String get marriageDate => 'Marriage date';

  @override
  String get needParentsForSibling =>
      'Add a parent first, then add siblings as their children.';

  @override
  String get noEvents => 'No dated events yet.';

  @override
  String get noMapData =>
      'No residences with a map location yet. Edit a person, add a residence and pick it on the map.';

  @override
  String get noResidences => 'No residences recorded.';

  @override
  String get noResults => 'No results';

  @override
  String get none => 'None recorded';

  @override
  String get notFound => 'Person not found';

  @override
  String get notNow => 'Not now';

  @override
  String get notSet => 'Not set';

  @override
  String get notes => 'Notes';

  @override
  String get openSettings => 'Open settings';

  @override
  String get parents => 'Parents';

  @override
  String get password => 'Password';

  @override
  String get passwordTooShort => 'At least 8 characters';

  @override
  String get pickOnMap => 'Pick on map';

  @override
  String get pickTwoPeople => 'Choose two people to see how they are related.';

  @override
  String get placeName => 'Place';

  @override
  String get present => 'present';

  @override
  String get recenter => 'Back to focus';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get relationship => 'Relationship';

  @override
  String get relationshipCalculator => 'Relationship calculator';

  @override
  String get required => 'Required';

  @override
  String get residences => 'Residences';

  @override
  String get save => 'Save';

  @override
  String get saveFailed => 'Could not save';

  @override
  String get search => 'Find a person';

  @override
  String get searchFailed => 'Search failed. Check your connection.';

  @override
  String get searchHint => 'Name, lineage, kunya or tribe, or birth year';

  @override
  String get searchPlace => 'Search for a city or place';

  @override
  String get setAsFocus => 'Make this person the focus';

  @override
  String get settings => 'Settings';

  @override
  String get showOnMap => 'Map';

  @override
  String get showSiblings => 'Show siblings';

  @override
  String get showSpouses => 'Show spouses';

  @override
  String get showUnclesAunts => 'Show uncles and aunts';

  @override
  String get siblings => 'Siblings';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInHint =>
      'Sign in to save your tree online and open it on all your devices.';

  @override
  String get signOut => 'Sign out';

  @override
  String get spouses => 'Spouses';

  @override
  String get statusDivorced => 'Divorced';

  @override
  String get statusMarried => 'Married';

  @override
  String get statusWidowed => 'Widowed';

  @override
  String get swap => 'Swap';

  @override
  String get systemDefault => 'System';

  @override
  String get theme => 'Appearance';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get timeline => 'Timeline';

  @override
  String get treeHint =>
      'Tip: tap a person for options, double-tap to make them the focus, pinch or scroll to zoom.';

  @override
  String get treeScope => 'Who appears in the tree';

  @override
  String get unlink => 'Remove link';

  @override
  String get unlinkConfirm =>
      'Remove this relationship? The people stay in the tree.';

  @override
  String get unnamed => '(no name)';

  @override
  String get upload => 'Upload';

  @override
  String get uploadTitle => 'Upload your tree?';

  @override
  String get viewDetails => 'View details';

  @override
  String get actionFailed => 'Something went wrong';

  @override
  String get anyoneWithCode => 'Anyone with the code';

  @override
  String get changeRole => 'Change role';

  @override
  String get checkInvite => 'Check code';

  @override
  String get copyCode => 'Copy code';

  @override
  String get copyInviteMessage => 'Copy invite message';

  @override
  String get createInvite => 'Create invite';

  @override
  String get deleteTree => 'Delete tree';

  @override
  String get emptyViewOnly =>
      'This shared tree is empty. You have view-only access.';

  @override
  String get inviteCode => 'Invite code';

  @override
  String get inviteEmailHint =>
      'If set, only the person signed in with this email can use the invite.';

  @override
  String get inviteEmailOptional => 'Email (optional)';

  @override
  String get inviteExpired => 'This invite has expired. Ask for a new one.';

  @override
  String get inviteNotFound => 'Invite code not found. Check it and try again.';

  @override
  String get inviteReady => 'Invite ready';

  @override
  String get inviteReadyHint =>
      'Send this code to your relative. They sign in to the app and enter it under “Join with a code”. It works once and expires in 7 days.';

  @override
  String get inviteRelative => 'Invite a relative';

  @override
  String get inviteRoleQuestion => 'What can they do?';

  @override
  String get inviteUsed => 'This invite has already been used.';

  @override
  String get inviteWrongEmail =>
      'This invite is for a different email address.';

  @override
  String get joinHint => 'Enter the invite code a relative sent you.';

  @override
  String get joinTree => 'Join the tree';

  @override
  String get joinWithCode => 'Join with a code';

  @override
  String get leaveTree => 'Leave this tree';

  @override
  String get liveEditingNote =>
      'Changes made by any editor appear for everyone within seconds. If two people edit the same person at once, the last save wins.';

  @override
  String get myTrees => 'My family trees';

  @override
  String get newTree => 'New tree';

  @override
  String get noPendingInvites => 'No pending invites.';

  @override
  String get pendingInvites => 'Pending invites';

  @override
  String get removeMember => 'Remove from tree';

  @override
  String get renameTree => 'Rename';

  @override
  String get revokeConfirm => 'Cancel this invite? The code will stop working.';

  @override
  String get revokeInvite => 'Cancel invite';

  @override
  String get roleEditor => 'Editor';

  @override
  String get roleEditorHint => 'Can add and edit people';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleOwnerHint => 'Manages sharing and the tree';

  @override
  String get roleViewer => 'Viewer';

  @override
  String get roleViewerHint => 'Can only view';

  @override
  String get shareIntro =>
      'Invite relatives to view or build this tree with you.';

  @override
  String get shareTree => 'Share tree';

  @override
  String get shareTreeHint => 'Members and invites';

  @override
  String get signInToJoin =>
      'Sign in or create an account to join a shared tree.';

  @override
  String get treeName => 'Tree name';

  @override
  String get viewOnly => 'View only';

  @override
  String get you => 'you';

  @override
  String get fieldRelation => 'Relation to focus';

  @override
  String get focusSelf => 'Focus person';

  @override
  String get howToUse => 'How to use';

  @override
  String get guideTitle => 'How to read your family tree';

  @override
  String get guidePillSample => 'Grandfather';

  @override
  String get guideReadTitle => 'Reading the tree';

  @override
  String get guidePill =>
      'The label at the top of each card says how that person is related to the focus person.';

  @override
  String get guideMarriage => 'A line with a heart joins a married couple.';

  @override
  String get guideDivorce => 'A broken heart on a dashed line means divorce.';

  @override
  String get guideChildren =>
      'The line going down from a heart leads to that couple’s children. Each couple has its own colour, so children of different marriages are easy to tell apart.';

  @override
  String get guideDashed =>
      'A dashed line down means nursing (milk) or adoptive parents.';

  @override
  String get guideUseTitle => 'Using the app';

  @override
  String get guideOptions =>
      'Display options: choose what each card shows and how many generations appear.';

  @override
  String get guideCalculator =>
      'Relationship calculator: pick any two people to see how they are related.';

  @override
  String get guideDone => 'Got it';

  @override
  String get guideTap =>
      'Tap any person to make them the focus: the tree rearranges around them and every label shows their relation to that person.';

  @override
  String get guideTapFocus =>
      'Tap the focus person (or the bar at the top) to open their details, edit them and add relatives.';

  @override
  String get guideBack =>
      'The back button (or your phone’s back) returns to the previous person; the expand button shows the whole tree.';

  @override
  String get guideLongPress =>
      'Long-press a person for quick actions: edit, add a father, mother, child, spouse…';

  @override
  String get guidePan =>
      'Drag to move around, or use the scroll bars at the sides. Use + and − to zoom.';

  @override
  String get previousFocus => 'Back to previous person';

  @override
  String get wholeTree => 'Show the whole tree';

  @override
  String get tapFocusHint => 'Tap the focus card for details';

  @override
  String get guideFocus =>
      'The card with the yellow background and thick green frame is the focus person. Generations above are ancestors, below are descendants.';

  @override
  String get guideGroupsTitle =>
      'Frame colours: family groups (seen from the focus)';

  @override
  String get branchAncestors => 'Parents and grandparents';

  @override
  String get branchDescendants => 'Children and grandchildren';

  @override
  String get branchSiblings => 'Siblings and their children';

  @override
  String get branchPaternal =>
      'Father’s side: paternal uncles, aunts and cousins';

  @override
  String get branchMaternal =>
      'Mother’s side: maternal uncles, aunts and cousins';

  @override
  String get branchOther => 'Other relatives';

  @override
  String get removeSample => 'Remove demo family';

  @override
  String get removeSampleAll =>
      'Remove the demo family? The tree will be empty so you can start your own.';

  @override
  String get sampleRemoved => 'Demo family removed';

  @override
  String get sampleBanner =>
      'This is a demo family to try the app. Remove it when you want to start your own; people you added yourself are kept.';

  @override
  String get startNewTree => 'Start a new tree (delete all)';

  @override
  String get deleteAll => 'Delete all';

  @override
  String get guideMarriedIn =>
      'People who joined the family by marriage have their own light colours (orange for women, grey-blue for men) and no frame.';

  @override
  String get showTools => 'Show zoom buttons';

  @override
  String get hideTools => 'Hide zoom buttons';

  @override
  String get addFocus => 'Add another focus person';

  @override
  String get addAsExtraFocus => 'Add as another focus';

  @override
  String get addAsExtraFocusHint => 'Show their family in the tree too';

  @override
  String get removeExtraFocus => 'Remove from focus people';

  @override
  String get clearExtraFocus => 'Remove the extra focus people';

  @override
  String get guideExtraFocus =>
      'To see several families together, press the button next to the focus bar (or long-press a person) and add more focus people. The tree then shows everyone around all of them; labels stay relative to the main focus.';

  @override
  String get treeOnly => 'Tree only (hide buttons)';

  @override
  String get showControls => 'Show buttons';

  @override
  String get guideTreeOnly =>
      'The full-screen button hides the top bar and all buttons so you see only the tree; press it again (or Back) to bring them back.';

  @override
  String get groupParents => 'Parents';

  @override
  String get groupSpouses => 'Spouses';

  @override
  String get groupSiblings => 'Brothers and sisters';

  @override
  String get groupChildren => 'Children';

  @override
  String get groupGrandchildren => 'Grandchildren';

  @override
  String get groupGrandparents => 'Grandparents';

  @override
  String get groupPaternalUnclesAunts => 'Paternal uncles and aunts';

  @override
  String get groupMaternalUnclesAunts => 'Maternal uncles and aunts';

  @override
  String get groupPaternalCousins => 'Cousins on the father’s side';

  @override
  String get groupMaternalCousins => 'Cousins on the mother’s side';

  @override
  String get groupNephewsNieces => 'Nephews and nieces';

  @override
  String get guideLists =>
      'A group too large for the screen (children, siblings, uncles and aunts on each side) appears in the tree as a short list. Tap a name to see their details, and ⇕ to show their full cards together in one box; the box’s “List” button folds it back. The top bar button expands the whole tree.';

  @override
  String ageYears(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n years',
      one: '1 year',
      zero: 'under 1 year',
    );
    return '$_temp0';
  }

  @override
  String diedAged(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'died aged $n',
      one: 'died aged 1',
    );
    return '$_temp0';
  }

  @override
  String bornShort(String date) {
    return 'b. $date';
  }

  @override
  String diedShort(String date) {
    return 'd. $date';
  }

  @override
  String commonAncestor(String name) {
    return 'Common ancestor: $name';
  }

  @override
  String deleteConfirm(String name) {
    return 'Delete $name and all of their links?';
  }

  @override
  String evBornIn(String place) {
    return 'Born in $place';
  }

  @override
  String evChildBorn(String name) {
    return 'Birth of $name';
  }

  @override
  String evDivorced(String name) {
    return 'Divorced from $name';
  }

  @override
  String evMarried(String name) {
    return 'Married $name';
  }

  @override
  String evMoved(String place) {
    return 'Moved to $place';
  }

  @override
  String evParentDied(String name) {
    return 'Death of $name';
  }

  @override
  String evWidowed(String name) {
    return 'Widowed: $name';
  }

  @override
  String faceEligible(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count family members can be compared.',
      one: '1 family member can be compared.',
      zero: 'No other family members have consented to comparison yet.',
    );
    return '$_temp0';
  }

  @override
  String focusSet(String name) {
    return '$name is now the focus of the tree';
  }

  @override
  String importDone(int count) {
    return 'Imported $count people';
  }

  @override
  String importQuestion(int count) {
    return 'The file has $count people. Merge them into the current tree or replace it?';
  }

  @override
  String isRelationOf(String b, String relation, String a) {
    return '$b to $a: $relation';
  }

  @override
  String peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people in this tree',
      one: '1 person in this tree',
    );
    return '$_temp0';
  }

  @override
  String relationTo(String relation, String name) {
    return '$relation of $name';
  }

  @override
  String uploadQuestion(int count) {
    return 'Your cloud tree is empty. Upload the $count people saved on this device?';
  }

  @override
  String deleteTreeConfirm(String name) {
    return 'Delete “$name” and everything in it for all members? This cannot be undone.';
  }

  @override
  String expiresOn(String date) {
    return 'expires $date';
  }

  @override
  String inviteMessage(String tree, String code, String link) {
    return 'You are invited to the family tree “$tree”. Open the Family Tree app, sign in, choose “Join with a code” and enter: $code $link';
  }

  @override
  String invitedAs(String role) {
    return 'You are invited as: $role';
  }

  @override
  String invitedBy(String email) {
    return 'Invited by $email';
  }

  @override
  String joined(String name) {
    return 'You joined “$name”';
  }

  @override
  String leaveConfirm(String name) {
    return 'Leave “$name”? You will need a new invite to rejoin.';
  }

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String removeMemberConfirm(String email) {
    return 'Remove $email from this tree?';
  }

  @override
  String removeSampleKeep(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: 'person',
    );
    return 'Remove the demo family? The $_temp0 you added yourself will stay.';
  }

  @override
  String startNewTreeConfirm(int count) {
    return 'Delete all $count people in this tree and start empty? This cannot be undone. Export a GEDCOM file first if you want a copy.';
  }

  @override
  String extraFocusCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more focuses',
      one: '1 more focus',
    );
    return '$_temp0';
  }

  @override
  String get showWholeTree => 'Expand the whole tree';

  @override
  String get foldGroupsIntoLists => 'Fold large groups into lists';

  @override
  String get expandInTree => 'Show cards';

  @override
  String get foldIntoList => 'List';

  @override
  String moreNames(int count) {
    return 'and $count more';
  }

  @override
  String get showAll => 'Show all';
}
