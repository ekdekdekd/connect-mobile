import 'package:flutter/widgets.dart';

enum AppLocale { en, fr, zh, ar }

extension AppLocaleX on AppLocale {
  String get code => name;
  String get label => switch (this) {
    AppLocale.en => 'English',
    AppLocale.fr => 'Français',
    AppLocale.zh => '中文',
    AppLocale.ar => 'العربية',
  };
  bool get isRtl => this == AppLocale.ar;
  Locale get flutterLocale => switch (this) {
    AppLocale.en => const Locale('en'),
    AppLocale.fr => const Locale('fr'),
    AppLocale.zh => const Locale('zh'),
    AppLocale.ar => const Locale('ar'),
  };
}

AppLocale localeFromCode(String? code) {
  return switch (code) {
    'fr' => AppLocale.fr,
    'zh' => AppLocale.zh,
    'ar' => AppLocale.ar,
    _ => AppLocale.en,
  };
}

class L10n {
  L10n(this.locale);
  final AppLocale locale;

  static const _en = <String, String>{
    'brand.product': 'EKD Connect',
    'brand.tagline': 'Where everyone has a place.',
    'nav.home': 'Home',
    'nav.join': 'Join',
    'nav.schedule': 'Schedule',
    'nav.settings': 'Settings',
    'nav.signIn': 'Sign in',
    'nav.signOut': 'Sign out',
    'auth.title': 'Sign in',
    'auth.lead':
        'Guests can join by link without an account. Sign in to host and manage meetings.',
    'auth.email': 'Email',
    'auth.password': 'Password',
    'auth.submit': 'Sign in',
    'auth.submitting': 'Signing in…',
    'auth.joinGuest': 'Join as guest',
    'join.title': 'Join',
    'join.meeting': 'Meeting link or ID',
    'join.passcode': 'Passcode (optional)',
    'join.continue': 'Continue',
    'join.needMeeting': 'Enter a meeting link or ID.',
    'settings.title': 'Settings',
    'settings.language': 'Language',
    'settings.languageHint':
        'Applies for this session. Arabic uses a right-to-left layout. Persistent prefs land with shared_preferences when pub.dev is reachable.',
    'settings.personalRoom': 'Personal Room',
    'settings.personalRoomHint': 'Manage your room and meeting defaults',
    'personalRoom.title': 'Personal Room',
    'personalRoom.roomId': 'Room ID',
    'personalRoom.copyInvite': 'Copy room link',
    'personalRoom.titleLabel': 'Room title',
    'personalRoom.passcode': 'Room passcode',
    'personalRoom.passcodeHint': 'Leave blank to remove the passcode.',
    'personalRoom.lobby': 'Waiting room',
    'personalRoom.requireAuth': 'Require sign-in',
    'personalRoom.hostVideo': 'Host video on by default',
    'personalRoom.participantVideo': 'Participant video on by default',
    'personalRoom.chat': 'Allow in-meeting chat',
    'personalRoom.save': 'Save settings',
    'personalRoom.saved': 'Personal Room settings saved.',
    'personalRoom.enterTitle': 'Enter a title for your Personal Room.',
    'personalRoom.linkCopied': 'Personal Room link copied.',
    'personalRoom.unavailable': 'Personal Room settings are unavailable.',
    'common.retry': 'Try again',
    'home.newMeeting': 'New meeting',
    'home.creating': 'Creating…',
    'home.newMeetingDialogTitle': 'Start a meeting',
    'home.newMeetingDialogLead':
        'Choose a new meeting ID or start with your Personal Meeting ID.',
    'home.startMeeting': 'Start',
    'home.cancel': 'Cancel',
    'home.join': 'Join',
    'home.schedule': 'Schedule',
    'schedule.meetingId': 'Meeting ID',
    'schedule.generateAuto': 'Generate Automatically',
    'schedule.personalMeetingId': 'Personal Meeting ID',
    'schedule.pmiHint':
        'Uses your persistent Personal Meeting Room and invite link.',
    'schedule.pmiNeedSignIn': 'Sign in to use your Personal Meeting ID.',
    'home.lead':
        'Join from your phone without losing the same lobby, controls, and notices as web and desktop.',
    'home.upcoming': 'Upcoming',
    'home.emptyMeetings':
        'No upcoming meetings yet. Join with a link or start a new meeting.',
    'common.open': 'Open',
    'update.settingsTitle': 'App updates',
    'update.checkNow': 'Check for updates',
    'update.checking': 'Checking for updates…',
    'update.availableTitle': 'Update {version} available',
    'update.availableBody':
        'A newer Android build is on GitHub Releases. Update now to download the APK, then open it to install (allow Install unknown apps if prompted). You can choose Update later — this is never forced.',
    'update.download': 'Update now',
    'update.now': 'Update now',
    'update.later': 'Update later',
    'update.upToDate': 'You’re up to date',
    'update.failed': 'Could not check for updates',
    'update.currentVersion': 'Installed version {version}',
  };

  static const _fr = <String, String>{
    'nav.home': 'Accueil',
    'nav.join': 'Rejoindre',
    'nav.schedule': 'Planifier',
    'nav.settings': 'Réglages',
    'nav.signIn': 'Connexion',
    'nav.signOut': 'Déconnexion',
    'brand.tagline': 'Chacun a sa place.',
    'auth.title': 'Connexion',
    'auth.lead':
        'Les invités peuvent rejoindre via un lien. Connectez-vous pour animer et gérer.',
    'auth.email': 'E-mail',
    'auth.password': 'Mot de passe',
    'auth.submit': 'Connexion',
    'auth.submitting': 'Connexion…',
    'auth.joinGuest': 'Rejoindre en invité',
    'join.title': 'Rejoindre',
    'join.meeting': 'Lien ou ID de réunion',
    'join.passcode': 'Code (facultatif)',
    'join.continue': 'Continuer',
    'join.needMeeting': 'Saisissez un lien ou un ID.',
    'settings.title': 'Réglages',
    'settings.language': 'Langue',
    'settings.languageHint':
        'S’applique à cette session. L’arabe utilise une mise en page RTL.',
    'settings.personalRoom': 'Salle personnelle',
    'settings.personalRoomHint': 'Gérer la salle et les paramètres par défaut',
    'personalRoom.title': 'Salle personnelle',
    'personalRoom.roomId': 'ID de la salle',
    'personalRoom.copyInvite': 'Copier le lien de la salle',
    'personalRoom.titleLabel': 'Nom de la salle',
    'personalRoom.passcode': 'Code de la salle',
    'personalRoom.passcodeHint': 'Laissez vide pour supprimer le code.',
    'personalRoom.lobby': 'Salle d’attente',
    'personalRoom.requireAuth': 'Connexion obligatoire',
    'personalRoom.hostVideo': 'Vidéo de l’hôte activée par défaut',
    'personalRoom.participantVideo':
        'Vidéo des participants activée par défaut',
    'personalRoom.chat': 'Autoriser le chat en réunion',
    'personalRoom.save': 'Enregistrer',
    'personalRoom.saved': 'Paramètres de la salle enregistrés.',
    'personalRoom.enterTitle': 'Saisissez un nom pour votre salle personnelle.',
    'personalRoom.linkCopied': 'Lien de la salle personnelle copié.',
    'personalRoom.unavailable':
        'Paramètres de la salle personnelle indisponibles.',
    'common.retry': 'Réessayer',
    'home.newMeeting': 'Nouvelle réunion',
    'home.creating': 'Création…',
    'home.join': 'Rejoindre',
    'home.schedule': 'Planifier',
    'home.lead':
        'Rejoignez depuis le téléphone avec le même lobby et les mêmes contrôles que le web et le bureau.',
    'home.upcoming': 'À venir',
    'home.emptyMeetings':
        'Aucune réunion pour l’instant. Rejoignez via un lien ou démarrez-en une.',
    'common.open': 'Ouvrir',
    'update.settingsTitle': 'Mises à jour',
    'update.checkNow': 'Vérifier les mises à jour',
    'update.checking': 'Vérification…',
    'update.availableTitle': 'Mise à jour {version} disponible',
    'update.availableBody':
        'Une version Android plus récente est sur GitHub Releases. Mettez à jour maintenant pour télécharger l’APK, puis ouvrez-le pour installer. Vous pouvez choisir Plus tard — jamais forcé.',
    'update.download': 'Mettre à jour',
    'update.now': 'Mettre à jour',
    'update.later': 'Plus tard',
    'update.upToDate': 'Vous êtes à jour',
    'update.failed': 'Impossible de vérifier les mises à jour',
    'update.currentVersion': 'Version installée {version}',
  };

  static const _zh = <String, String>{
    'nav.home': '首页',
    'nav.join': '加入',
    'nav.schedule': '日程',
    'nav.settings': '设置',
    'nav.signIn': '登录',
    'nav.signOut': '退出',
    'brand.tagline': '每个人都有一席之地。',
    'auth.title': '登录',
    'auth.lead': '访客可通过链接加入。登录后可主持并管理会议。',
    'auth.email': '邮箱',
    'auth.password': '密码',
    'auth.submit': '登录',
    'auth.submitting': '正在登录…',
    'auth.joinGuest': '以访客加入',
    'join.title': '加入',
    'join.meeting': '会议链接或 ID',
    'join.passcode': '密码（可选）',
    'join.continue': '继续',
    'join.needMeeting': '请输入会议链接或 ID。',
    'settings.title': '设置',
    'settings.language': '语言',
    'settings.languageHint': '适用于当前会话。阿拉伯语使用从右到左布局。',
    'settings.personalRoom': '个人会议室',
    'settings.personalRoomHint': '管理会议室和默认设置',
    'personalRoom.title': '个人会议室',
    'personalRoom.roomId': '会议室 ID',
    'personalRoom.copyInvite': '复制会议室链接',
    'personalRoom.titleLabel': '会议室名称',
    'personalRoom.passcode': '会议室密码',
    'personalRoom.passcodeHint': '留空以移除密码。',
    'personalRoom.lobby': '等候室',
    'personalRoom.requireAuth': '需要登录',
    'personalRoom.hostVideo': '默认开启主持人视频',
    'personalRoom.participantVideo': '默认开启参会者视频',
    'personalRoom.chat': '允许会议聊天',
    'personalRoom.save': '保存设置',
    'personalRoom.saved': '个人会议室设置已保存。',
    'personalRoom.enterTitle': '请输入个人会议室名称。',
    'personalRoom.linkCopied': '个人会议室链接已复制。',
    'personalRoom.unavailable': '个人会议室设置不可用。',
    'common.retry': '重试',
    'home.newMeeting': '新会议',
    'home.creating': '创建中…',
    'home.join': '加入',
    'home.schedule': '日程',
    'home.lead': '在手机上加入会议，保留与网页和桌面相同的大厅与控制。',
    'home.upcoming': '即将开始',
    'home.emptyMeetings': '暂无即将开始的会议。请用链接加入或开始新会议。',
    'common.open': '打开',
    'update.settingsTitle': '应用更新',
    'update.checkNow': '检查更新',
    'update.checking': '正在检查更新…',
    'update.availableTitle': '有可用更新 {version}',
    'update.availableBody':
        'GitHub Releases 上有更新的 Android 构建。点立即更新下载 APK，然后打开安装（如提示请允许安装未知应用）。可选择稍后更新——不会强制。',
    'update.download': '立即更新',
    'update.now': '立即更新',
    'update.later': '稍后更新',
    'update.upToDate': '已是最新版本',
    'update.failed': '无法检查更新',
    'update.currentVersion': '已安装版本 {version}',
  };

  static const _ar = <String, String>{
    'nav.home': 'الرئيسية',
    'nav.join': 'انضمام',
    'nav.schedule': 'الجدول',
    'nav.settings': 'الإعدادات',
    'nav.signIn': 'تسجيل الدخول',
    'nav.signOut': 'تسجيل الخروج',
    'brand.tagline': 'لكل شخص مكانه.',
    'auth.title': 'تسجيل الدخول',
    'auth.lead':
        'يمكن للضيوف الانضمام عبر الرابط. سجّل الدخول للاستضافة وإدارة الاجتماعات.',
    'auth.email': 'البريد الإلكتروني',
    'auth.password': 'كلمة المرور',
    'auth.submit': 'تسجيل الدخول',
    'auth.submitting': 'جارٍ تسجيل الدخول…',
    'auth.joinGuest': 'انضمام كضيف',
    'join.title': 'انضمام',
    'join.meeting': 'رابط الاجتماع أو المعرّف',
    'join.passcode': 'رمز المرور (اختياري)',
    'join.continue': 'متابعة',
    'join.needMeeting': 'أدخل رابط الاجتماع أو المعرّف.',
    'settings.title': 'الإعدادات',
    'settings.language': 'اللغة',
    'settings.languageHint':
        'يُطبَّق لهذه الجلسة. العربية تستخدم تخطيطًا من اليمين إلى اليسار.',
    'settings.personalRoom': 'الغرفة الشخصية',
    'settings.personalRoomHint': 'إدارة الغرفة والإعدادات الافتراضية',
    'personalRoom.title': 'الغرفة الشخصية',
    'personalRoom.roomId': 'معرّف الغرفة',
    'personalRoom.copyInvite': 'نسخ رابط الغرفة',
    'personalRoom.titleLabel': 'عنوان الغرفة',
    'personalRoom.passcode': 'رمز مرور الغرفة',
    'personalRoom.passcodeHint': 'اتركه فارغًا لإزالة رمز المرور.',
    'personalRoom.lobby': 'غرفة الانتظار',
    'personalRoom.requireAuth': 'يتطلب تسجيل الدخول',
    'personalRoom.hostVideo': 'تشغيل فيديو المضيف افتراضيًا',
    'personalRoom.participantVideo': 'تشغيل فيديو المشاركين افتراضيًا',
    'personalRoom.chat': 'السماح بمحادثة الاجتماع',
    'personalRoom.save': 'حفظ الإعدادات',
    'personalRoom.saved': 'تم حفظ إعدادات الغرفة الشخصية.',
    'personalRoom.enterTitle': 'أدخل عنوانًا للغرفة الشخصية.',
    'personalRoom.linkCopied': 'تم نسخ رابط الغرفة الشخصية.',
    'personalRoom.unavailable': 'إعدادات الغرفة الشخصية غير متاحة.',
    'common.retry': 'إعادة المحاولة',
    'home.newMeeting': 'اجتماع جديد',
    'home.creating': 'جارٍ الإنشاء…',
    'home.join': 'انضمام',
    'home.schedule': 'الجدول',
    'home.lead':
        'انضم من هاتفك مع نفس الردهة وعناصر التحكم كما في الويب وسطح المكتب.',
    'home.upcoming': 'القادمة',
    'home.emptyMeetings':
        'لا توجد اجتماعات قادمة بعد. انضم برابط أو ابدأ اجتماعًا جديدًا.',
    'common.open': 'فتح',
    'update.settingsTitle': 'تحديثات التطبيق',
    'update.checkNow': 'التحقق من التحديثات',
    'update.checking': 'جارٍ التحقق…',
    'update.availableTitle': 'يتوفر التحديث {version}',
    'update.availableBody':
        'هناك بناء أندرويد أحدث على GitHub Releases. حدّث الآن لتنزيل APK ثم افتحه للتثبيت. يمكنك اختيار لاحقًا — لن يُفرض التحديث.',
    'update.download': 'حدّث الآن',
    'update.now': 'حدّث الآن',
    'update.later': 'لاحقًا',
    'update.upToDate': 'أنت على أحدث إصدار',
    'update.failed': 'تعذّر التحقق من التحديثات',
    'update.currentVersion': 'الإصدار المثبت {version}',
  };

  String t(String key) {
    final table = switch (locale) {
      AppLocale.en => _en,
      AppLocale.fr => {..._en, ..._fr},
      AppLocale.zh => {..._en, ..._zh},
      AppLocale.ar => {..._en, ..._ar},
    };
    return table[key] ?? _en[key] ?? key;
  }
}

class LocaleController extends ChangeNotifier {
  LocaleController();

  AppLocale _locale = AppLocale.en;
  AppLocale get locale => _locale;
  L10n get l10n => L10n(_locale);

  Future<void> load() async {
    // Session-only for now (pub.dev unreachable for shared_preferences in this environment).
    notifyListeners();
  }

  Future<void> setLocale(AppLocale next) async {
    _locale = next;
    notifyListeners();
  }
}

/// App-wide locale controller (loaded in main).
final localeController = LocaleController();
