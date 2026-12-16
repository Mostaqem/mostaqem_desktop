// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get today_hijri => 'Today\'s date';

  @override
  String get what_do_you_want_hear => 'What do you want to hear?';

  @override
  String get shortcuts => 'Shortcuts';

  @override
  String get help => 'Help';

  @override
  String get play_pause => 'Play/Pause';

  @override
  String get mute_unmute => 'Mute/Unmute';

  @override
  String get play_next => 'Play Next';

  @override
  String get play_previous => 'Play Previous';

  @override
  String get settings => 'Settings';

  @override
  String get check_update => 'Check Update';

  @override
  String get fullscreen => 'Fullscreen';

  @override
  String get exit_fullscreen => 'Exit Fullscreen';

  @override
  String get licenses => 'Licenses';

  @override
  String get about_mostaqem => 'About Mostaqem';

  @override
  String get exit => 'Exit';

  @override
  String get update_available => 'Update Available?';

  @override
  String get yes_update_available => 'Yes, there is an update';

  @override
  String get no_update_available => 'No update available';

  @override
  String get cancel => 'Cancel';

  @override
  String get update => 'Update';

  @override
  String get copy_version => 'Copy Version';

  @override
  String get back => 'Back';

  @override
  String get home => 'Home';

  @override
  String get downloads => 'Downloads';

  @override
  String get broadcasts => 'Broadcasts';

  @override
  String get occasions => 'Occasions';

  @override
  String get save_image => 'Save Image';

  @override
  String get choose_image => 'Choose Image';

  @override
  String get no_image_selected => 'No image selected';

  @override
  String get image_saved_successfully => 'Image saved successfully';

  @override
  String get demo => 'Demo';

  @override
  String get appearance => 'Appearance';

  @override
  String get temp_files => 'Cached Files';

  @override
  String get delete_files_successfully => 'Files deleted successfully';

  @override
  String get delete_files => 'Delete Files';

  @override
  String get language => 'Language';

  @override
  String get system => 'System';

  @override
  String get change_color => 'Change Color';

  @override
  String get choose_color => 'Choose Color';

  @override
  String get change_appearance => 'Change Appearance';

  @override
  String get reset_color => 'Reset Color';

  @override
  String get change_to_waves => 'Change Shape to Waves';

  @override
  String get select_verse_to_share => 'Select verse to share';

  @override
  String get share_verse => 'Share Verse';

  @override
  String get next_to_play => 'Listening Next';

  @override
  String get change_location => 'Change Location';

  @override
  String get remove_surah_from_queue => 'Remove Surah from Playlist';

  @override
  String get no_special_day_today => 'No special day today';

  @override
  String get hajj_hadith =>
      'The Prophet said about the virtue of the first ten days of Dhul-Hijjah: (There are no days in which righteous deeds are more beloved to Allah than these ten days. They said: O Messenger of Allah, not even jihad in the way of Allah? He said: Not even jihad in the way of Allah, except a man who goes out with himself and his wealth and returns with nothing from that), narrated by al-Tirmidhi, and its origin is in al-Bukhari.';

  @override
  String get labbayk_allahumma_labbayk => 'Labbayk Allahumma Labbayk';

  @override
  String get we_recommend_some_surahs => 'We recommend some surahs:';

  @override
  String get play => 'Play';

  @override
  String get playlist => 'Playlist';

  @override
  String get recitations => 'Recitations';

  @override
  String get shuffle => 'Shuffle';

  @override
  String get previous => 'Previous';

  @override
  String get next => 'Next';

  @override
  String get repeat => 'Repeat';

  @override
  String get download => 'Download';

  @override
  String get read => 'Read';

  @override
  String get change_image => 'Change Image';

  @override
  String get play_next_item => 'Play Next';

  @override
  String get add_to_playlist => 'Add to Playlist';

  @override
  String get download_surah => 'Download Surah';

  @override
  String get retry => 'Retry';

  @override
  String get lyrics => 'Lyrics';

  @override
  String get sorry_no_lyrics =>
      'Sorry, no lyrics available, we will add them over time';

  @override
  String get offline_playback => 'Offline Playback';

  @override
  String get minimize_screen => 'Exit Fullscreen';

  @override
  String get maximize_screen => 'Fullscreen';

  @override
  String get search_reciter => 'Search for reciter...';

  @override
  String get default_reciter => 'Default Reciter';

  @override
  String get choose_reciter => 'Choose Reciter';

  @override
  String get sorry_no_internet => 'Sorry, no internet connection';

  @override
  String get something_went_wrong => 'Something went wrong!';

  @override
  String get choose_download_location => 'Choose Quran download location';

  @override
  String get choose_location => 'Choose Location';

  @override
  String get add_next => 'Add Next';

  @override
  String get add_to_queue => 'Add to Queue';

  @override
  String get play_surah => 'Play Surah';

  @override
  String get remove_from_queue => 'Remove from Queue';

  @override
  String get move_item => 'Move Surah';

  @override
  String get stop => 'Stop';

  @override
  String get pause => 'Pause';

  @override
  String get startup_behavior => 'Startup Behavior';

  @override
  String get startup_play => 'Open Mostaqem after you log into computer';

  @override
  String get never => 'Never';

  @override
  String get always => 'Always';

  @override
  String get share => 'Share';

  @override
  String get choose_custom_color => 'Choose custom color';

  @override
  String get use_system_color => 'Use system color';

  @override
  String get who_want_to_hear => 'Who do you want to hear?';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get delete => 'Delete';

  @override
  String delete_download_confirm(String surah) {
    return 'Delete $surah from your downloads?';
  }

  @override
  String get delete_download_failed =>
      'Couldn\'t delete the file. Stop playing it and try again.';

  @override
  String get no_downloads_yet => 'No downloads yet';

  @override
  String get no_downloads_hint =>
      'Surahs you download will appear here to listen offline';

  @override
  String get browse_surahs => 'Browse surahs';
}
