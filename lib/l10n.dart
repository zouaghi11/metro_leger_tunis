/// FR / AR / EN strings, kept SHORT and SIMPLE on purpose (the app is for everyone).
/// Arabic is right-to-left (handled by Flutter). Placeholders: {n} {s}.
/// >>> Arabic text was written by an AI: please have a native speaker read it once. <<<
const _s = <String, Map<String, String>>{
  'app_name': {'fr': 'Métro Léger Live', 'ar': 'المترو الخفيف مباشر', 'en': 'Metro Léger Live'},

  // tabs
  'tab_map': {'fr': 'Carte', 'ar': 'الخريطة', 'en': 'Map'},
  'tab_stations': {'fr': 'Stations', 'ar': 'المحطات', 'en': 'Stations'},
  'tab_settings': {'fr': 'Réglages', 'ar': 'الإعدادات', 'en': 'Settings'},

  // lines
  'line_n': {'fr': 'Ligne {n}', 'ar': 'الخط {n}', 'en': 'Line {n}'},
  'choose_line': {'fr': 'Quelle ligne prenez-vous ?', 'ar': 'أي خط تركب؟', 'en': 'Which line do you take?'},
  'choose_line_sub': {
    'fr': 'Vous verrez seulement cette ligne. Vous pouvez changer à tout moment.',
    'ar': 'سترى هذا الخط فقط. يمكنك التغيير في أي وقت.',
    'en': 'You will see only this line. You can change it any time.'
  },
  'change_line': {'fr': 'Changer de ligne', 'ar': 'تغيير الخط', 'en': 'Change line'},
  'toward': {'fr': 'Direction {s}', 'ar': 'باتجاه {s}', 'en': 'Toward {s}'},

  // map status (simple words)
  'run_one': {'fr': '{n} métro circule', 'ar': 'مترو واحد يسير', 'en': '{n} metro running'},
  'run_many': {'fr': '{n} métros circulent', 'ar': '{n} مترو تسير', 'en': '{n} metros running'},
  'run_sub': {'fr': 'Vus par des téléphones à l\'instant', 'ar': 'شوهدت من هواتف الركاب الآن', 'en': 'Seen by riders\' phones just now'},
  'none_live': {'fr': 'Aucun métro vu pour le moment', 'ar': 'لا يوجد مترو مرئي الآن', 'en': 'No metro seen right now'},
  'none_live_sub': {
    'fr': 'Nous montrons seulement les métros vus par des téléphones.',
    'ar': 'نعرض فقط المترو الذي شوهد من هواتف الركاب.',
    'en': 'We only show metros seen by riders\' phones.'
  },
  'none_live_sub2': {
    'fr': 'Les trains estimés (horaire) peuvent être faux.',
    'ar': 'القطارات المقدّرة (من الجدول) قد تكون خاطئة.',
    'en': 'Estimated trains (from the timetable) can be wrong.'
  },
  'stopped_near': {'fr': 'Métro arrêté près de {s}', 'ar': 'المترو متوقف قرب {s}', 'en': 'Metro stopped near {s}'},
  'maybe_stopped_near': {'fr': 'Le métro semble arrêté près de {s}', 'ar': 'يبدو أن المترو متوقف قرب {s}', 'en': 'Metro may be stopped near {s}'},
  'stopped_sub': {'fr': 'Arrêté depuis plusieurs minutes.', 'ar': 'متوقف منذ عدة دقائق.', 'en': 'Stopped for several minutes.'},
  'maybe_sub': {'fr': 'Arrêté un peu plus longtemps que d\'habitude.', 'ar': 'متوقف أطول من المعتاد.', 'en': 'Stopped a bit longer than usual.'},
  'loading': {'fr': 'Chargement du métro…', 'ar': 'جارٍ تحميل المترو…', 'en': 'Loading the metro…'},
  'offline_banner': {
    'fr': 'Pas d\'internet. Dernières infos affichées.',
    'ar': 'لا يوجد إنترنت. تُعرض آخر المعلومات.',
    'en': 'No internet. Showing the last information.'
  },
  'my_location': {'fr': 'Ma position', 'ar': 'موقعي', 'en': 'My location'},
  'show_line': {'fr': 'Voir toute la ligne', 'ar': 'عرض الخط كاملًا', 'en': 'Show the whole line'},

  // train / station sheets
  'moving': {'fr': 'En marche', 'ar': 'يسير', 'en': 'Moving'},
  'stopped': {'fr': 'À l\'arrêt', 'ar': 'متوقف', 'en': 'Stopped'},
  'inc_stopped': {'fr': 'Métro arrêté', 'ar': 'المترو متوقف', 'en': 'Metro stopped'},
  'inc_maybe': {'fr': 'Le métro semble arrêté', 'ar': 'يبدو أن المترو متوقف', 'en': 'Metro may be stopped'},
  'kind_live': {'fr': 'Vu par des téléphones', 'ar': 'شوهد من هواتف الركاب', 'en': 'Seen by phones'},
  'kind_lastseen': {'fr': 'Position pas sûre', 'ar': 'الموقع غير مؤكد', 'en': 'Position not sure'},
  'kind_estimated': {'fr': 'Estimé avec l\'horaire', 'ar': 'مقدّر من الجدول', 'en': 'Estimated from the timetable'},
  'seen_ago': {'fr': 'vu il y a {n} s', 'ar': 'منذ {n} ث', 'en': 'seen {n} s ago'},
  'line_unsure': {
    'fr': 'Ligne pas encore sûre (voie commune).',
    'ar': 'الخط غير مؤكد بعد (سكة مشتركة).',
    'en': 'Line not sure yet (shared track).'
  },
  'next_stop': {'fr': 'Prochain arrêt', 'ar': 'المحطة القادمة', 'en': 'Next stop'},
  'next_metros': {'fr': 'Prochains métros', 'ar': 'المترو القادم', 'en': 'Next metros'},
  'in_min': {'fr': 'dans {n} min', 'ar': 'بعد {n} د', 'en': 'in {n} min'},
  'arriving': {'fr': 'Arrive', 'ar': 'يصل الآن', 'en': 'Arriving'},
  'no_live_short': {'fr': 'Aucun vu', 'ar': 'لا شيء', 'en': 'None seen'},
  'live_only_note': {
    'fr': 'Seuls les métros vus par des téléphones sont comptés.',
    'ar': 'يُحتسب فقط المترو الذي شوهد من الهواتف.',
    'en': 'Only metros seen by phones are counted.'
  },
  'train_gone': {'fr': 'Ce métro n\'est plus affiché.', 'ar': 'لم يعد هذا المترو معروضًا.', 'en': 'This metro is no longer shown.'},
  'notice_title': {'fr': 'Info service', 'ar': 'معلومة عن الخدمة', 'en': 'Service notice'},

  // sharing
  'sh_off': {'fr': 'Partager', 'ar': 'شارك', 'en': 'Share'},
  'sh_enabled': {'fr': 'Partage activé', 'ar': 'المشاركة مفعّلة', 'en': 'Sharing enabled'},
  'sh_wait': {'fr': 'En attente de station', 'ar': 'بانتظار محطة', 'en': 'Waiting for a station'},
  'sh_on': {'fr': 'Partage actif', 'ar': 'المشاركة نشطة', 'en': 'Sharing'},
  'sh_paused': {'fr': 'En pause', 'ar': 'متوقفة مؤقتًا', 'en': 'Paused'},
  'share_title': {'fr': 'Partager mon trajet (anonyme)', 'ar': 'شارك رحلتي (مجهول)', 'en': 'Share my trip (anonymous)'},
  'share_sub': {
    'fr': 'Votre position est partagée sans nom pendant vos trajets.',
    'ar': 'يُشارك موقعك بدون اسم أثناء رحلتك.',
    'en': 'Your position is shared anonymously while you ride.'
  },
  'sent_points': {'fr': 'points envoyés', 'ar': 'نقطة مرسلة', 'en': 'points sent'},
  'research': {'fr': 'Aider la recherche (30 jours)', 'ar': 'دعم البحث (30 يومًا)', 'en': 'Help research (30 days)'},
  'research_sub': {
    'fr': 'Facultatif. Garde vos trajets anonymes 30 jours au lieu de 30 minutes.',
    'ar': 'اختياري. يحتفظ برحلاتك المجهولة 30 يومًا بدل 30 دقيقة.',
    'en': 'Optional. Keeps your anonymous trips 30 days instead of 30 minutes.'
  },

  // settings
  'sec_sharing': {'fr': 'Partage', 'ar': 'المشاركة', 'en': 'Sharing'},
  'sec_display': {'fr': 'Affichage', 'ar': 'العرض', 'en': 'Display'},
  'sec_privacy': {'fr': 'Vie privée', 'ar': 'الخصوصية', 'en': 'Privacy'},
  'language': {'fr': 'Langue', 'ar': 'اللغة', 'en': 'Language'},
  'appearance': {'fr': 'Apparence', 'ar': 'المظهر', 'en': 'Appearance'},
  'theme_system': {'fr': 'Auto', 'ar': 'تلقائي', 'en': 'Auto'},
  'theme_light': {'fr': 'Clair', 'ar': 'فاتح', 'en': 'Light'},
  'theme_dark': {'fr': 'Sombre', 'ar': 'داكن', 'en': 'Dark'},
  'show_est': {'fr': 'Montrer les trains estimés', 'ar': 'عرض القطارات المقدّرة', 'en': 'Show estimated trains'},
  'show_est_sub': {
    'fr': 'Basés sur l\'horaire seulement. Ils peuvent être faux.',
    'ar': 'من الجدول فقط. قد تكون خاطئة.',
    'en': 'From the timetable only. They can be wrong.'
  },
  'est_only': {'fr': 'Horaire seulement : {n} trains prévus', 'ar': 'حسب الجدول فقط: {n} قطارات متوقعة', 'en': 'Timetable only: {n} trains expected'},
  'est_only_sub': {
    'fr': 'Aucun téléphone ne partage sa position pour l\'instant.',
    'ar': 'لا يوجد هاتف يشارك موقعه الآن.',
    'en': 'No phone is sharing its position right now.'
  },
  'lite': {'fr': 'Mode léger', 'ar': 'الوضع الخفيف', 'en': 'Light mode'},
  'lite_sub': {
    'fr': 'Sans flou ni fond de carte. Plus rapide sur les petits téléphones.',
    'ar': 'بدون تمويه وبدون خريطة خلفية. أسرع على الهواتف الضعيفة.',
    'en': 'No blur, no map background. Faster on slow phones.'
  },
  'delete_data': {'fr': 'Supprimer mes données', 'ar': 'حذف بياناتي', 'en': 'Delete my data'},
  'delete_confirm': {
    'fr': 'Vos points de position seront effacés du serveur.',
    'ar': 'ستُحذف نقاط موقعك من الخادم.',
    'en': 'Your location points will be erased from the server.'
  },
  'deleted': {'fr': 'Données supprimées.', 'ar': 'تم حذف البيانات.', 'en': 'Data deleted.'},
  'cancel': {'fr': 'Annuler', 'ar': 'إلغاء', 'en': 'Cancel'},
  'privacy_notice': {'fr': 'À propos et confidentialité', 'ar': 'حول التطبيق والخصوصية', 'en': 'About and privacy'},
  'map_credit': {'fr': 'Carte © contributeurs OpenStreetMap', 'ar': 'الخريطة © مساهمو OpenStreetMap', 'en': 'Map © OpenStreetMap contributors'},

  // location permission
  'perm_title': {'fr': 'Autoriser la position', 'ar': 'السماح بالموقع', 'en': 'Allow location'},
  'perm_body': {
    'fr': 'Votre position permet à l\'appli de savoir quand vous êtes dans le métro. Cela aide tout le monde à voir où sont les métros.',
    'ar': 'موقعك يساعد التطبيق على معرفة متى تكون في المترو، وهذا يساعد الجميع على رؤية مكان المترو.',
    'en': 'Your location lets the app know when you are on the metro. This helps everyone see where the metros are.'
  },
  'perm_privacy': {
    'fr': 'Anonyme : pas de nom, pas de compte. Envoyée seulement dans le métro.',
    'ar': 'مجهول: بدون اسم أو حساب. يُرسل فقط داخل المترو.',
    'en': 'Anonymous: no name, no account. Sent only on the metro.'
  },
  'perm_allow': {'fr': 'Autoriser', 'ar': 'السماح', 'en': 'Allow'},
  'perm_blocked': {
    'fr': 'La position est bloquée. Ouvrez les réglages et autorisez-la.',
    'ar': 'الموقع محظور. افتح الإعدادات واسمح به.',
    'en': 'Location is blocked. Open settings and allow it.'
  },
  'open_settings': {'fr': 'Ouvrir les réglages', 'ar': 'فتح الإعدادات', 'en': 'Open settings'},
  'not_now': {'fr': 'Pas maintenant', 'ar': 'ليس الآن', 'en': 'Not now'},
  'perm_denied': {'fr': 'Position refusée.', 'ar': 'تم رفض الموقع.', 'en': 'Location refused.'},
  'gps_off': {'fr': 'Activez la localisation du téléphone.', 'ar': 'فعّل خدمة الموقع في الهاتف.', 'en': 'Turn on location on your phone.'},
  'cap_reached': {'fr': 'Limite du jour atteinte.', 'ar': 'تم بلوغ الحد اليومي.', 'en': 'Daily limit reached.'},
  'offline': {'fr': 'Pas de connexion.', 'ar': 'لا يوجد اتصال.', 'en': 'No connection.'},
  'notif_title': {'fr': 'Partage anonyme actif', 'ar': 'المشاركة المجهولة نشطة', 'en': 'Anonymous sharing on'},
  'notif_text': {'fr': 'Position envoyée seulement dans le métro', 'ar': 'يُرسل الموقع داخل المترو فقط', 'en': 'Position sent only on the metro'},

  // first-launch notice
  'consent_title': {'fr': 'Avant de commencer', 'ar': 'قبل أن نبدأ', 'en': 'Before you start'},
  'consent_share_default': {
    'fr': 'Le partage est activé par défaut : pendant vos trajets, votre téléphone partage sa position de façon anonyme. Vous pouvez le désactiver à tout moment avec le bouton Partager sur la carte ou dans les réglages.',
    'ar': 'المشاركة مفعّلة افتراضيًا: أثناء رحلتك، يشارك هاتفك موقعه بشكل مجهول. يمكنك إيقافها في أي وقت من زر المشاركة على الخريطة أو من الإعدادات.',
    'en': "Sharing is ON by default: while you ride, your phone anonymously shares its position. You can turn it off any time in the map's Share button or in Settings."
  },
  'consent_body': {
    'fr': 'Cette appli montre où sont les métros des lignes 3, 4 et 5.\n\n'
        'Votre téléphone envoie sa position de façon anonyme (sans nom, sans compte), seulement quand vous êtes dans le métro. '
        'Ces points sont effacés au bout de 30 minutes. Seules des statistiques sans nom sont gardées (heures de passage aux stations).\n\n'
        '{share_default} Vous pouvez aussi effacer vos données dans Réglages.\n\n'
        'Les informations sont des estimations, pas des infos officielles.',
    'ar': 'يعرض هذا التطبيق مكان المترو على الخطوط 3 و4 و5.\n\n'
        'يرسل هاتفك موقعه بشكل مجهول (بدون اسم أو حساب) وفقط عندما تكون في المترو. '
        'تُحذف هذه النقاط بعد 30 دقيقة، ولا نحتفظ إلا بإحصاءات بلا أسماء (أوقات المرور بالمحطات).\n\n'
        '{share_default} ويمكنك أيضًا حذف بياناتك من الإعدادات.\n\n'
        'المعلومات تقديرية وليست رسمية.',
    'en': 'This app shows where the metros are on lines 3, 4 and 5.\n\n'
        'Your phone sends its position anonymously (no name, no account), only while you are on the metro. '
        'These points are deleted after 30 minutes. Only statistics without names are kept (times trains pass stations).\n\n'
        '{share_default} You can also erase your data in Settings.\n\n'
        'The information is an estimate, not official.'
  },
  'accept': {'fr': 'J\'ai compris', 'ar': 'فهمت', 'en': 'I understand'},
  'about_body': {
    'fr': 'Appli indépendante, sans lien avec Transtu.\n\nLes positions sont des estimations faites avec des téléphones anonymes et un horaire approximatif ; elles peuvent être fausses ou en retard. '
        'Un signal GPS qui manque n\'est jamais compté comme une panne.',
    'ar': 'تطبيق مستقل وليس له علاقة بشركة Transtu.\n\nالمواقع تقديرات من هواتف مجهولة وجدول تقريبي، وقد تكون خاطئة أو متأخرة. '
        'غياب إشارة GPS لا يُعتبر عطلًا أبدًا.',
    'en': 'Independent app, not linked to Transtu.\n\nPositions are estimates from anonymous phones and an approximate timetable; they can be wrong or late. '
        'A missing GPS signal is never counted as a breakdown.'
  },
};

String tr(String lang, String key) {
  final value = _s[key]?[lang] ?? _s[key]?['en'] ?? key;
  if (key == 'consent_body') {
    final shareDefault = _s['consent_share_default']?[lang] ??
        _s['consent_share_default']!['en']!;
    return value.replaceAll('{share_default}', shareDefault);
  }
  return value;
}
