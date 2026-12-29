// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appName => 'Note';

  @override
  String get cancel => 'Batal';

  @override
  String get save => 'Simpan';

  @override
  String get delete => 'Hapus';

  @override
  String get remove => 'Hapus';

  @override
  String get rename => 'Ubah nama';

  @override
  String get done => 'Selesai';

  @override
  String get close => 'Tutup';

  @override
  String get add => 'Tambah';

  @override
  String get edit => 'Ubah';

  @override
  String get retry => 'Coba lagi';

  @override
  String get undo => 'Urungkan';

  @override
  String get back => 'Kembali';

  @override
  String get all => 'Semua';

  @override
  String versionLabel(String version) {
    return 'Versi $version';
  }

  @override
  String get tagline => 'Semua catatan, satu tempat.';

  @override
  String get authSubtitle =>
      'Catat ide, checklist, dan pengingat. Rapi dalam folder, aman di akunmu.';

  @override
  String get signInWithGoogle => 'Lanjutkan dengan Google';

  @override
  String get authSigningIn => 'Sedang masuk...';

  @override
  String get authError => 'Gagal masuk. Periksa koneksi lalu coba lagi.';

  @override
  String get authNotConfiguredTitle => 'Konfigurasi belum lengkap';

  @override
  String get authNotConfiguredBody =>
      'Isi SUPABASE_URL, SUPABASE_ANON_KEY, dan GOOGLE_WEB_CLIENT_ID saat build. Langkah lengkapnya ada di README.';

  @override
  String get setupMissingLabel => 'Belum diatur saat build:';

  @override
  String get featureFolders => 'Folder rapi untuk memisahkan catatan';

  @override
  String get featureRich => 'Tulis, checklist, dan lampirkan gambar';

  @override
  String get featureReminder =>
      'Pengingat berulang yang tersalin ke Google Calendar';

  @override
  String get authLocalNote =>
      'Setelah masuk, aplikasi tetap bisa dipakai offline.';

  @override
  String greeting(String name) {
    return 'Halo, $name';
  }

  @override
  String get homeTitle => 'Catatan';

  @override
  String get navHome => 'Beranda';

  @override
  String get navSearch => 'Cari';

  @override
  String get navReminders => 'Pengingat';

  @override
  String get navSettings => 'Pengaturan';

  @override
  String get newNote => 'Catatan baru';

  @override
  String get foldersTitle => 'Folder';

  @override
  String get newFolder => 'Folder baru';

  @override
  String get folderNameLabel => 'Nama folder';

  @override
  String get folderColorLabel => 'Warna folder';

  @override
  String get renameFolder => 'Ubah nama folder';

  @override
  String get deleteFolder => 'Hapus folder';

  @override
  String deleteFolderTitle(String name) {
    return 'Hapus folder \"$name\"?';
  }

  @override
  String deleteFolderBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Folder dan $count catatan di dalamnya akan dihapus. Catatan dipindahkan ke Sampah.',
      zero: 'Folder ini kosong dan akan dihapus.',
    );
    return '$_temp0';
  }

  @override
  String folderNoteCount(int count) {
    return '$count catatan';
  }

  @override
  String get emptyFolderTitle => 'Folder ini masih kosong';

  @override
  String get emptyFolderBody => 'Buat catatan pertama di folder ini.';

  @override
  String get pinnedTitle => 'Disematkan';

  @override
  String get otherNotesTitle => 'Catatan lain';

  @override
  String get notesSectionTitle => 'Catatan';

  @override
  String get noNotesTitle => 'Belum ada catatan';

  @override
  String get noNotesBody =>
      'Mulai tulis ide, daftar tugas, atau apa pun. Semuanya rapi di satu tempat.';

  @override
  String get createFirstNote => 'Buat catatan pertama';

  @override
  String get untitledNote => 'Tanpa judul';

  @override
  String get emptyNotePreview => 'Catatan kosong';

  @override
  String get syncCloudTooltip => 'Sinkronkan sekarang';

  @override
  String get openProfileTooltip => 'Buka pengaturan';

  @override
  String get avatarSemantics => 'Foto profil';

  @override
  String get justNow => 'Baru saja';

  @override
  String minutesAgo(int count) {
    return '$count mnt lalu';
  }

  @override
  String hoursAgo(int count) {
    return '$count jam lalu';
  }

  @override
  String get shareNote => 'Bagikan';

  @override
  String get formatLink => 'Tautan';

  @override
  String get linkNeedsSelection => 'Pilih teks dulu, lalu tambahkan tautan.';

  @override
  String get linkDialogTitle => 'Tambah tautan';

  @override
  String get linkHint => 'https://example.com';

  @override
  String get linkDialogHint => 'Kosongkan untuk menghapus tautan.';

  @override
  String get linkInvalid => 'Masukkan tautan yang valid.';

  @override
  String get folderNameRequired => 'Nama folder tidak boleh kosong.';

  @override
  String get actionsLabel => 'Opsi lainnya';

  @override
  String get pinNote => 'Sematkan';

  @override
  String get unpinNote => 'Lepas sematan';

  @override
  String get noteColor => 'Warna catatan';

  @override
  String get changeLabel => 'Label';

  @override
  String get moveToFolder => 'Pindahkan ke folder';

  @override
  String get noFolder => 'Tanpa folder';

  @override
  String get archiveNote => 'Arsipkan';

  @override
  String get unarchiveNote => 'Keluarkan dari arsip';

  @override
  String get deleteNote => 'Hapus';

  @override
  String get noteTrashed => 'Catatan dipindahkan ke Sampah';

  @override
  String get noteArchived => 'Catatan diarsipkan';

  @override
  String get noteUnarchived => 'Catatan dikeluarkan dari arsip';

  @override
  String get noteRestored => 'Catatan dipulihkan';

  @override
  String get noteDeletedForever => 'Catatan dihapus permanen';

  @override
  String folderMoved(String name) {
    return 'Dipindahkan ke $name';
  }

  @override
  String get folderMovedToNone => 'Dipindahkan ke Tanpa folder';

  @override
  String get titleHint => 'Judul';

  @override
  String get addChecklistItem => 'Tambah item';

  @override
  String get checklistItemHint => 'Item daftar';

  @override
  String get removeChecklistItem => 'Hapus item';

  @override
  String get editorBodyHint => 'Tulis sesuatu...';

  @override
  String get formatBold => 'Tebal';

  @override
  String get formatItalic => 'Miring';

  @override
  String get formatUnderline => 'Garis bawah';

  @override
  String get formatStrike => 'Coret';

  @override
  String get formatH1 => 'Judul 1';

  @override
  String get formatH2 => 'Judul 2';

  @override
  String get formatBullet => 'Daftar poin';

  @override
  String get formatNumber => 'Daftar bernomor';

  @override
  String get addImage => 'Tambah gambar';

  @override
  String get imageFromGallery => 'Galeri';

  @override
  String get imageFromCamera => 'Kamera';

  @override
  String get imagePickError => 'Gagal mengambil gambar';

  @override
  String get imageSourceTitle => 'Tambah gambar';

  @override
  String get removeImage => 'Hapus gambar';

  @override
  String get removeImageBody => 'Gambar akan dihapus dari catatan ini.';

  @override
  String get addReminder => 'Tambah pengingat';

  @override
  String get editReminder => 'Ubah pengingat';

  @override
  String get reminderDisabled => 'Pengingat dimatikan';

  @override
  String get backTooltip => 'Kembali';

  @override
  String get moreActions => 'Lainnya';

  @override
  String get reminderSheetTitle => 'Pengingat';

  @override
  String get reminderDateTimeLabel => 'Tanggal & waktu';

  @override
  String get reminderRepeatLabel => 'Ulangi';

  @override
  String get reminderCustom => 'Kustom';

  @override
  String get monthsShort => 'bln';

  @override
  String get unitDay => 'hari';

  @override
  String get unitWeek => 'minggu';

  @override
  String get unitMonth => 'bulan';

  @override
  String get unitYear => 'tahun';

  @override
  String everyInterval(int count, String unit) {
    return 'Setiap $count $unit';
  }

  @override
  String reminderNextPreview(String dates) {
    return 'Berikutnya: $dates';
  }

  @override
  String get disableReminder => 'Matikan pengingat';

  @override
  String get saveReminder => 'Simpan pengingat';

  @override
  String get reminderSaved => 'Pengingat disimpan';

  @override
  String reminderScheduleLine(int count, String unit) {
    return 'Setiap $count $unit';
  }

  @override
  String get notificationPermissionDenied =>
      'Izin notifikasi belum aktif. Aktifkan di pengaturan HP agar pengingat muncul.';

  @override
  String reminderStartsAt(String date) {
    return 'Mulai $date';
  }

  @override
  String get remindersTabTitle => 'Pengingat';

  @override
  String get dueSection => 'Jatuh tempo';

  @override
  String get upcomingSection => 'Mendatang';

  @override
  String get markReminderDone => 'Tandai selesai';

  @override
  String reminderDoneNext(String date) {
    return 'Selesai. Berikutnya $date';
  }

  @override
  String get noRemindersTitle => 'Belum ada pengingat';

  @override
  String get noRemindersBody =>
      'Buka catatan, tekan ikon lonceng, lalu atur kapan kamu ingin diingatkan.';

  @override
  String get allCaughtUp => 'Tidak ada yang jatuh tempo.';

  @override
  String get googleCalendarBannerOff =>
      'Hubungkan Google Calendar agar pengingat ikut muncul di kalendermu.';

  @override
  String get googleCalendarBannerConnect => 'Hubungkan';

  @override
  String get googleCalendarBannerReauth =>
      'Izin Google Calendar perlu diperbarui. Ketuk untuk menyambungkan ulang.';

  @override
  String get googleCalendarBannerReconnect => 'Sambungkan ulang';

  @override
  String reminderNextAt(String date) {
    return 'Berikutnya $date';
  }

  @override
  String dueSince(String date) {
    return 'Jatuh tempo sejak $date';
  }

  @override
  String get searchTitle => 'Cari';

  @override
  String get searchHint => 'Cari catatan...';

  @override
  String get searchFilterAll => 'Semua';

  @override
  String get searchEmptyTitle => 'Cari catatanmu';

  @override
  String get searchEmptyBody =>
      'Ketik kata kunci atau pilih label untuk menyaring catatan.';

  @override
  String get searchNoResultTitle => 'Tidak ditemukan';

  @override
  String get searchNoResultBody => 'Coba kata kunci atau filter lain.';

  @override
  String get archiveTitle => 'Arsip';

  @override
  String get archiveEmptyTitle => 'Arsip kosong';

  @override
  String get archiveEmptyBody =>
      'Catatan yang kamu arsipkan akan muncul di sini.';

  @override
  String get trashTitle => 'Sampah';

  @override
  String get trashEmptyTitle => 'Sampah kosong';

  @override
  String get trashEmptyBody =>
      'Catatan yang dihapus akan muncul di sini sebelum dihapus permanen.';

  @override
  String get restore => 'Pulihkan';

  @override
  String get deleteForever => 'Hapus permanen';

  @override
  String get deleteForeverTitle => 'Hapus permanen?';

  @override
  String get deleteForeverBody =>
      'Catatan ini akan dihapus selamanya dan tidak bisa dikembalikan.';

  @override
  String get emptyTrash => 'Kosongkan Sampah';

  @override
  String get emptyTrashTitle => 'Kosongkan Sampah?';

  @override
  String get emptyTrashBody => 'Semua catatan di Sampah akan dihapus permanen.';

  @override
  String get trashEmptyDone => 'Sampah dikosongkan';

  @override
  String deletedAtLabel(String date) {
    return 'Dihapus $date';
  }

  @override
  String get trashBanner =>
      'Catatan di Sampah tidak bisa dibuka. Pulihkan dulu untuk mengeditnya.';

  @override
  String get labelsTitle => 'Label';

  @override
  String get newLabel => 'Label baru';

  @override
  String get editLabel => 'Ubah label';

  @override
  String get labelNameHint => 'Nama label';

  @override
  String get labelColorLabel => 'Warna label';

  @override
  String deleteLabelTitle(String name) {
    return 'Hapus label \"$name\"?';
  }

  @override
  String get deleteLabelBody =>
      'Label akan dilepas dari semua catatan. Catatannya tidak ikut terhapus.';

  @override
  String get noLabelsTitle => 'Belum ada label';

  @override
  String get noLabelsBody =>
      'Buat label untuk menandai catatan, misalnya Pekerjaan atau Ide.';

  @override
  String get createLabel => 'Buat label';

  @override
  String get labelNameRequired => 'Nama label tidak boleh kosong.';

  @override
  String get labelDeleted => 'Label dihapus';

  @override
  String get settingsTitle => 'Pengaturan';

  @override
  String get accountSection => 'Akun';

  @override
  String get syncSection => 'Sinkronisasi';

  @override
  String get syncNow => 'Sinkron sekarang';

  @override
  String get syncing => 'Menyinkronkan...';

  @override
  String lastSynced(String time) {
    return 'Terakhir sinkron $time';
  }

  @override
  String get neverSynced => 'Belum pernah sinkron';

  @override
  String get offlineBanner =>
      'Sedang offline. Perubahan disimpan di perangkat dan disinkronkan saat online.';

  @override
  String get syncDone => 'Sinkronisasi selesai';

  @override
  String get syncFailed => 'Sinkronisasi gagal. Coba lagi nanti.';

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perubahan menunggu sinkron',
      zero: 'Semua perubahan tersimpan',
    );
    return '$_temp0';
  }

  @override
  String get calendarSection => 'Google Calendar';

  @override
  String get calendarDesc =>
      'Pengingat disalin satu arah ke Google Calendar. Ubah atau hapus dari aplikasi ini.';

  @override
  String get calendarConnected => 'Terhubung';

  @override
  String get calendarNotConnected => 'Belum terhubung';

  @override
  String get calendarNeedsAuth => 'Izin perlu diperbarui';

  @override
  String get calendarConnect => 'Hubungkan';

  @override
  String get calendarReconnect => 'Sambungkan ulang';

  @override
  String get calendarDisable => 'Nonaktifkan';

  @override
  String get calendarDisableTitle => 'Nonaktifkan Google Calendar?';

  @override
  String get calendarDisableBody =>
      'Semua event pengingat yang dibuat aplikasi ini akan dihapus dari Google Calendar. Pengingat di aplikasi tetap berjalan.';

  @override
  String get calendarEnabledToast => 'Google Calendar terhubung';

  @override
  String get calendarDisabledToast => 'Google Calendar dinonaktifkan';

  @override
  String get calendarConnectFailed =>
      'Gagal menyambungkan Google Calendar. Coba lagi.';

  @override
  String get calendarSyncing => 'Menyinkronkan ke kalender...';

  @override
  String calendarPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pengingat menunggu disalin',
    );
    return '$_temp0';
  }

  @override
  String get calendarAllSynced => 'Semua pengingat sudah disalin';

  @override
  String get appearanceSection => 'Tampilan';

  @override
  String get themeSystem => 'Ikuti sistem';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get languageLabel => 'Bahasa';

  @override
  String get languageSystemValue => 'Mengikuti bahasa sistem';

  @override
  String get manageSection => 'Kelola';

  @override
  String get aboutSection => 'Tentang';

  @override
  String appVersion(String version) {
    return 'Versi $version';
  }

  @override
  String get signOut => 'Keluar';

  @override
  String get signOutTitle => 'Keluar dari akun?';

  @override
  String get signOutBody =>
      'Catatan tetap tersimpan di perangkat ini dan akan tersinkron lagi saat kamu masuk kembali.';

  @override
  String labelsCount(int count) {
    return '$count label';
  }

  @override
  String notesCount(int count) {
    return '$count catatan';
  }

  @override
  String get archiveSubtitle => 'Catatan yang diarsipkan';

  @override
  String get trashSubtitle => 'Catatan yang dihapus';

  @override
  String get labelsSubtitle => 'Kelompokkan dengan warna';

  @override
  String get allNotes => 'Semua Catatan';

  @override
  String get myFolders => 'Folder saya';

  @override
  String get recentNotes => 'Catatan terbaru';

  @override
  String get homeEmptyTitle => 'Belum ada catatan di sini';

  @override
  String get homeEmptyBody =>
      'Catatan di luar folder muncul di sini. Catatan di dalam folder tetap di foldernya.';

  @override
  String homeGreeting(String name) {
    return 'Halo, $name';
  }

  @override
  String get todayTitle => 'Hari ini';

  @override
  String get todayEmptyHint => 'Belum ada tugas hari ini';

  @override
  String get todayCompletedTitle => 'Selesai';

  @override
  String get todayAllDone => 'Semua beres hari ini';

  @override
  String get todayShowCompleted => 'Lihat yang selesai';

  @override
  String get todayHideCompleted => 'Sembunyikan yang selesai';

  @override
  String todayCompletedCount(int count) {
    return '$count selesai';
  }

  @override
  String get onboardingHeadline => 'Tinggalkan catatan berantakan.';

  @override
  String get onboardingHighlight => 'Halo, Notee.';

  @override
  String get selectAll => 'Pilih semua';

  @override
  String get textFormat => 'Format teks';

  @override
  String get colorDefault => 'Warna bawaan';

  @override
  String get colorBlue => 'Biru';

  @override
  String get colorCyan => 'Sian';

  @override
  String get colorGreen => 'Hijau';

  @override
  String get colorLime => 'Hijau limau';

  @override
  String get colorPink => 'Merah muda';

  @override
  String get alignLeft => 'Rata kiri';

  @override
  String get alignCenter => 'Tengah';

  @override
  String get alignRight => 'Rata kanan';

  @override
  String get alignJustify => 'Rata penuh';

  @override
  String get updatesSection => 'Pembaruan aplikasi';

  @override
  String get updateAvailableTitle => 'Pembaruan tersedia';

  @override
  String updateAvailableBody(String version) {
    return 'Versi $version bisa diunduh dan dipasang langsung di aplikasi ini.';
  }

  @override
  String get updateDownload => 'Unduh pembaruan';

  @override
  String get updateDownloading => 'Mengunduh pembaruan...';

  @override
  String updateDownloadingPercent(int percent) {
    return 'Mengunduh... $percent%';
  }

  @override
  String get updateReadyTitle => 'Pembaruan siap dipasang';

  @override
  String get updateReadyBody =>
      'Unduhan selesai. Pasang untuk menyelesaikan pembaruan Note.';

  @override
  String get updateInstall => 'Pasang pembaruan';

  @override
  String get updatePermissionBody =>
      'Izinkan Note memasang aplikasi di Pengaturan, lalu kembali ke sini untuk menyelesaikan pemasangan.';

  @override
  String get updateOpenSettings => 'Buka pengaturan';

  @override
  String get updateCheck => 'Periksa pembaruan';

  @override
  String get updateChecking => 'Memeriksa pembaruan...';

  @override
  String get updateUpToDate => 'Note sudah versi terbaru';

  @override
  String get updateUpToDateToast => 'Kamu sudah memakai versi terbaru.';

  @override
  String get updateCheckFailed => 'Gagal memeriksa pembaruan. Coba lagi nanti.';

  @override
  String get updateDownloadFailed =>
      'Unduhan gagal. Periksa koneksi lalu coba lagi.';

  @override
  String get updateInstallFailed => 'Gagal membuka pemasang. Coba lagi.';

  @override
  String get updateRetry => 'Coba lagi';

  @override
  String get updateDismiss => 'Tutup pemberitahuan pembaruan';

  @override
  String get updateTileIdle => 'Periksa versi terbaru';

  @override
  String get updateTileUpToDate => 'Kamu memakai versi terbaru';

  @override
  String updateTileAvailable(String version, String size) {
    return 'Versi $version tersedia · $size';
  }

  @override
  String get updateTileReady => 'Siap dipasang';

  @override
  String get updateTilePermission => 'Menunggu izin pemasangan';

  @override
  String get updateTileError => 'Gagal memeriksa pembaruan';

  @override
  String get updateSizeLabel => 'Ukuran file';

  @override
  String get updateNewVersionLabel => 'Versi baru';

  @override
  String get updateInstalledLabel => 'Versi terpasang';

  @override
  String get updateReleaseNotes => 'Yang baru';

  @override
  String get updateSizeUnknown => 'Ukuran belum diketahui';

  @override
  String updateDownloadWithSize(String size) {
    return 'Unduh pembaruan · $size';
  }

  @override
  String updateProgressReceivedTotal(String received, String total) {
    return '$received dari $total';
  }

  @override
  String get updatePageUpToDateTitle => 'Sudah versi terbaru';

  @override
  String updatePageUpToDateBody(String version) {
    return 'Note $version adalah versi terbaru yang tersedia.';
  }

  @override
  String get updateCheckAgain => 'Periksa lagi';

  @override
  String get updatePageDownloadingTitle => 'Mengunduh pembaruan';

  @override
  String get updatePageIntro =>
      'Pembaruan diperiksa, diunduh, dan dipasang langsung di sini, tanpa perlu browser.';

  @override
  String get updateSourceLabel => 'Sumber';

  @override
  String get updateSourceGithub => 'GitHub Releases';
}
