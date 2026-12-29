import 'store.dart';

const kLangs = ['en', 'fa', 'fr', 'ru', 'zh', 'hi', 'ar', 'es'];
const kLangNames = ['English', 'فارسی', 'Français', 'Русский', '中文', 'हिन्दी', 'العربية', 'Español'];
const kRtl = ['fa', 'ar'];

// order: en, fa, fr, ru, zh, hi, ar, es
const _t = <String, List<String>>{
  'dashboard': ['Dashboard','داشبورد','Tableau de bord','Панель','仪表盘','डैशबोर्ड','لوحة التحكم','Panel'],
  'notes': ['Notes','یادداشت‌ها','Notes','Заметки','笔记','नोट्स','الملاحظات','Notas'],
  'smart': ['Smart','هوشمند','Intelligent','Умный','智能','स्मार्ट','ذكي','Inteligente'],
  'timer': ['Timer','تایمر','Minuteur','Таймер','计时器','टाइमर','المؤقت','Temporizador'],
  'draw': ['Draw','نقاشی','Dessin','Рисунок','绘图','चित्र','رسم','Dibujo'],
  'tables': ['Tables','جدول','Tableaux','Таблицы','表格','तालिकाएँ','جداول','Tablas'],
  'trash': ['Trash','سطل زباله','Corbeille','Корзина','回收站','कचरा','سلة المهملات','Papelera'],
  'settings': ['Settings','تنظیمات','Paramètres','Настройки','设置','सेटिंग्स','الإعدادات','Ajustes'],
  'search': ['Search','جستجو','Rechercher','Поиск','搜索','खोजें','بحث','Buscar'],
  'newNote': ['New note','یادداشت جدید','Nouvelle note','Новая заметка','新笔记','नया नोट','ملاحظة جديدة','Nueva nota'],
  'save': ['Save','ذخیره','Enregistrer','Сохранить','保存','सहेजें','حفظ','Guardar'],
  'delete': ['Delete','حذف','Supprimer','Удалить','删除','हटाएं','حذف','Eliminar'],
  'restore': ['Restore','بازیابی','Restaurer','Восстановить','恢复','पुनर्स्थापित','استعادة','Restaurar'],
  'archive': ['Archive','آرشیو','Archiver','Архив','归档','संग्रह','أرشيف','Archivar'],
  'pin': ['Pin','سنجاق','Épingler','Закрепить','置顶','पिन','تثبيت','Fijar'],
  'lock': ['PIN lock','قفل پین','Verrouiller','Блокировка','锁定','लॉक','قفل','Bloquear'],
  'checklist': ['Checklist','چک‌لیست','Liste','Чеклист','清单','चेकलिस्ट','قائمة مهام','Lista'],
  'reminder': ['Reminder','یادآور','Rappel','Напоминание','提醒','रिमाइंडर','تذكير','Recordatorio'],
  'today': ['Today','امروز','Aujourd\'hui','Сегодня','今天','आज','اليوم','Hoy'],
  'language': ['Language','زبان','Langue','Язык','语言','भाषा','اللغة','Idioma'],
  'calendar': ['Calendar','تقویم','Calendrier','Календарь','日历','कैलेंडर','التقويم','Calendario'],
  'theme': ['Dark mode','حالت تیره','Mode sombre','Тёмная тема','深色模式','डार्क मोड','الوضع الداكن','Modo oscuro'],
  'guide': ['Guide','راهنما','Guide','Справка','指南','गाइड','دليل','Guía'],
  'resetAll': ['Reset settings','بازنشانی تنظیمات','Réinitialiser','Сбросить настройки','重置设置','सेटिंग रीसेट','إعادة ضبط','Restablecer'],
  'deleteAll': ['Delete all notes','حذف همه یادداشت‌ها','Tout supprimer','Удалить все заметки','删除全部笔记','सभी नोट हटाएं','حذف كل الملاحظات','Borrar todas'],
  'about': ['About','درباره','À propos','О приложении','关于','जानकारी','حول','Acerca de'],
  'support': ['Support','پشتیبانی','Assistance','Поддержка','支持','सहायता','الدعم','Soporte'],
  'empty': ['Nothing here yet','هنوز چیزی نیست','Rien ici','Пока пусто','暂无内容','अभी कुछ नहीं','لا شيء هنا','Nada aún'],
  'stopwatch': ['Stopwatch','زمان‌سنج','Chronomètre','Секундомер','秒表','स्टॉपवॉच','ساعة إيقاف','Cronómetro'],
  'countdown': ['Countdown','تایمر','Minuteur','Обратный отсчёт','倒计时','काउंटडाउन','عد تنازلي','Cuenta atrás'],
  'alarm': ['Alarm','آلارم','Alarme','Будильник','闹钟','अलार्म','المنبه','Alarma'],
  'start': ['Start','شروع','Démarrer','Старт','开始','शुरू','ابدأ','Iniciar'],
  'stop': ['Stop','توقف','Arrêter','Стоп','停止','रुकें','إيقاف','Detener'],
  'reset': ['Reset','صفر','Réinit.','Сброс','重置','रीसेट','إعادة','Reiniciar'],
  'sound': ['Sound','صدا','Son','Звук','声音','ध्वनि','الصوت','Sonido'],
  'vibrate': ['Vibration','لرزش','Vibration','Вибрация','振动','कंपन','الاهتزاز','Vibración'],
  'add': ['Add','افزودن','Ajouter','Добавить','添加','जोड़ें','إضافة','Añadir'],
  'cancel': ['Cancel','انصراف','Annuler','Отмена','取消','रद्द','إلغاء','Cancelar'],
  'yes': ['Yes','بله','Oui','Да','是','हाँ','نعم','Sí'],
  'no': ['No','خیر','Non','Нет','否','नहीं','لا','No'],
  'delAllAsk': ['Move all notes to Trash?','همه یادداشت‌ها به سطل زباله منتقل شوند؟','Déplacer toutes les notes dans la corbeille ?','Переместить все заметки в корзину?','将所有笔记移到回收站？','सभी नोट्स कचरे में भेजें?','نقل كل الملاحظات إلى سلة المهملات؟','¿Mover todas las notas a la papelera?'],
  'purgeAsk': ['Delete forever? This cannot be undone.','برای همیشه حذف شود؟ این کار برگشت‌پذیر نیست.','Supprimer définitivement ? Action irréversible.','Удалить навсегда? Это нельзя отменить.','永久删除？此操作无法撤销。','हमेशा के लिए हटाएं? इसे वापस नहीं किया जा सकता।','حذف نهائي؟ لا يمكن التراجع.','¿Eliminar para siempre? No se puede deshacer.'],
  'gregorian': ['Gregorian','میلادی','Grégorien','Григорианский','公历','ग्रेगोरियन','الميلادي','Gregoriano'],
  'jalali': ['Jalali (Persian)','شمسی','Jalali (persan)','Джалали (персидский)','波斯历','जलाली (फ़ारसी)','الشمسي (الفارسي)','Jalali (persa)'],
  'hijri': ['Hijri','قمری','Hégirien','Хиджра','伊斯兰历','हिजरी','الهجري','Hégira'],
  'ok': ['OK','تأیید','OK','ОК','确定','ठीक है','موافق','Aceptar'],
  'later': ['Later','بعداً','Plus tard','Позже','稍后','बाद में','لاحقاً','Más tarde'],
  'update': ['Update','به‌روزرسانی','Mettre à jour','Обновить','更新','अपडेट','تحديث','Actualizar'],
  'notifPerm': ['Notifications & exact alarms','اعلان‌ها و آلارم دقیق','Notifications et alarmes exactes','Уведомления и точные будильники','通知和精确闹钟','सूचनाएँ और सटीक अलार्म','الإشعارات والمنبهات الدقيقة','Notificaciones y alarmas exactas'],
  'bgRun': ['Allow background run','اجرا در پس‌زمینه','Autoriser l’exécution en arrière-plan','Разрешить работу в фоне','允许后台运行','बैकग्राउंड में चलने दें','السماح بالتشغيل في الخلفية','Permitir ejecución en segundo plano'],
  'once': ['Once','یک‌بار','Une fois','Один раз','一次','एक बार','مرة واحدة','Una vez'],
  'daily': ['Daily','روزانه','Quotidien','Ежедневно','每天','रोज़','يومياً','Diario'],
  'weekly': ['Weekly','هفتگی','Hebdomadaire','Еженедельно','每周','साप्ताहिक','أسبوعياً','Semanal'],
  'monthly': ['Monthly','ماهانه','Mensuel','Ежемесячно','每月','मासिक','شهرياً','Mensual'],
  'defSound': ['Default sound','صدای پیش‌فرض','Son par défaut','Звук по умолчанию','默认声音','डिफ़ॉल्ट ध्वनि','الصوت الافتراضي','Sonido predeterminado'],
  'fromPhone': ['From phone…','از گوشی…','Depuis le téléphone…','С телефона…','从手机选择…','फ़ोन से चुनें…','من الهاتف…','Desde el teléfono…'],
  'pen': ['Pen','خودکار','Stylo','Ручка','钢笔','पेन','قلم','Bolígrafo'],
  'marker': ['Marker','ماژیک','Marqueur','Маркер','马克笔','मार्कर','ماركر','Marcador'],
  'pencil': ['Pencil','مداد','Crayon','Карандаш','铅笔','पेंसिल','قلم رصاص','Lápiz'],
  'brush': ['Brush','قلم‌مو','Pinceau','Кисть','画笔','ब्रश','فرشاة','Pincel'],
  'highlighter': ['Highlighter','هایلایتر','Surligneur','Выделитель','荧光笔','हाइलाइटर','قلم تمييز','Resaltador'],
  'eraser': ['Eraser','پاک‌کن','Gomme','Ластик','橡皮','रबर','ممحاة','Borrador'],
  'blank': ['Blank','ساده','Vierge','Чистый','空白','खाली','فارغ','En blanco'],
  'lined': ['Lined','خط‌دار','Ligné','В линейку','横线','रेखित','مسطر','Rayado'],
  'grid': ['Grid','شطرنجی','Quadrillé','В клетку','方格','ग्रिड','مربعات','Cuadrícula'],
  'undo': ['Undo','واگرد','Annuler','Отменить','撤销','पूर्ववत','تراجع','Deshacer'],
  'redo': ['Redo','جلو','Rétablir','Повторить','重做','फिर से','إعادة','Rehacer'],
  'colors': ['Colors','رنگ‌ها','Couleurs','Цвета','颜色','रंग','الألوان','Colores'],
  'pens': ['Pens','قلم‌ها','Stylos','Инструменты','笔类型','पेन','الأقلام','Lápices'],
  'shapes': ['Shapes','شکل‌ها','Formes','Фигуры','形状','आकृतियाँ','أشكال','Formas'],
  'free': ['Freehand','آزاد','Libre','Свободно','手绘','फ़्रीहैंड','حر','Libre'],
  'line': ['Line','خط','Ligne','Линия','直线','रेखा','خط','Línea'],
  'rect': ['Rectangle','مستطیل','Rectangle','Прямоугольник','矩形','आयत','مستطيل','Rectángulo'],
  'oval': ['Circle','دایره','Cercle','Круг','圆形','वृत्त','دائرة','Círculo'],
  'bgColor': ['Paper color','رنگ کاغذ','Couleur du papier','Цвет бумаги','纸张颜色','कागज़ का रंग','لون الورق','Color del papel'],
  'saveNote': ['Save as note','ذخیره به‌عنوان یادداشت','Enregistrer en note','Сохранить как заметку','保存为笔记','नोट के रूप में सहेजें','حفظ كملاحظة','Guardar como nota'],
  'saved': ['Saved','ذخیره شد','Enregistré','Сохранено','已保存','सहेजा गया','تم الحفظ','Guardado'],
  'noteName': ['Note name','نام یادداشت','Nom de la note','Название заметки','笔记名称','नोट का नाम','اسم الملاحظة','Nombre de la nota'],
  'content': ['Content','محتوا','Contenu','Содержимое','内容','सामग्री','المحتوى','Contenido'],
  'schedule': ['Schedule','برنامه‌ریزی','Planifier','Расписание','计划','शेड्यूल','جدولة','Programar'],
  'openNote': ['Open note','باز کردن یادداشت','Ouvrir la note','Открыть заметку','打开笔记','नोट खोलें','فتح الملاحظة','Abrir nota'],
  'history': ['History','تاریخچه','Historique','История','历史','इतिहास','السجل','Historial'],
  'alarmNext': ['Next alarm','آلارم بعدی','Prochaine alarme','Следующий будильник','下一个闹钟','अगला अलार्म','المنبه التالي','Próxima alarma'],
  'noAlarm': ['No alarm','بدون آلارم','Aucune alarme','Нет будильника','无闹钟','कोई अलार्म नहीं','لا منبه','Sin alarma'],
  'setTime': ['Set time','تنظیم زمان','Régler','Задать время','设置时间','समय सेट करें','ضبط الوقت','Ajustar'],
  'devSupport': ['Developer support','حمایت از توسعه‌دهنده','Soutenir le développeur','Поддержка разработчика','支持开发者','डेवलपर का समर्थन','دعم المطوّر','Apoyar al desarrollador'],
  'devSupportText': ['Follow my YouTube channel to support the developer ♥','برای حمایت از توسعه‌دهنده، کانال یوتیوب من را دنبال کنید ♥','Abonnez-vous à ma chaîne YouTube pour soutenir le développeur ♥','Подпишитесь на мой YouTube-канал, чтобы поддержать разработчика ♥','关注我的 YouTube 频道来支持开发者 ♥','डेवलपर का समर्थन करने के लिए मेरे YouTube चैनल को फ़ॉलो करें ♥','تابع قناتي على يوتيوب لدعم المطوّر ♥','Sigue mi canal de YouTube para apoyar al desarrollador ♥'],
  'followYT': ['Follow on YouTube','دنبال کردن در یوتیوب','Suivre sur YouTube','Подписаться на YouTube','在 YouTube 关注','YouTube पर फ़ॉलो करें','تابع على يوتيوب','Seguir en YouTube'],
  'legal': ['Legal','قوانین','Mentions légales','Правовая информация','法律信息','कानूनी','قانوني','Legal'],
  'privacy': ['Privacy Policy','سیاست حریم خصوصی','Politique de confidentialité','Политика конфиденциальности','隐私政策','गोपनीयता नीति','سياسة الخصوصية','Política de privacidad'],
  'terms': ['Terms of Service','شرایط استفاده از خدمات','Conditions d’utilisation','Условия использования','服务条款','सेवा की शर्तें','شروط الخدمة','Términos del servicio'],
  'privacyText': [
    'Smart Notes keeps your notes, drawings, tables and settings only on your device. We do not collect, sell or share your personal data, and the app needs no account.\n\nPermissions (notifications, exact alarms, photos, audio files) are used only for the features you choose. You can delete all your data at any time from Settings.',
    'اسمارت نوت یادداشت‌ها، نقاشی‌ها، جدول‌ها و تنظیمات شما را فقط روی گوشی خودتان نگه می‌دارد. ما اطلاعات شخصی شما را جمع‌آوری، فروخته یا به اشتراک نمی‌گذاریم و برنامه حساب کاربری نمی‌خواهد.\n\nمجوزها (اعلان، آلارم دقیق، عکس، فایل صوتی) فقط برای قابلیت‌هایی که شما انتخاب می‌کنید استفاده می‌شوند. هر زمان می‌توانید همه داده‌ها را از تنظیمات حذف کنید.',
    'Smart Notes conserve vos notes, dessins, tableaux et réglages uniquement sur votre appareil. Nous ne collectons, ne vendons et ne partageons aucune donnée personnelle, et aucun compte n’est requis.\n\nLes autorisations (notifications, alarmes exactes, photos, fichiers audio) servent uniquement aux fonctions que vous choisissez. Vous pouvez supprimer toutes vos données à tout moment dans les Paramètres.',
    'Smart Notes хранит ваши заметки, рисунки, таблицы и настройки только на вашем устройстве. Мы не собираем, не продаём и не передаём ваши личные данные, учётная запись не нужна.\n\nРазрешения (уведомления, точные будильники, фото, аудиофайлы) используются только для выбранных вами функций. Вы можете удалить все данные в любое время в настройках.',
    'Smart Notes 仅将您的笔记、绘图、表格和设置保存在您的设备上。我们不会收集、出售或分享您的个人数据，应用无需账号。\n\n权限（通知、精确闹钟、照片、音频文件）仅用于您选择的功能。您可以随时在设置中删除所有数据。',
    'स्मार्ट नोट्स आपके नोट्स, चित्र, तालिकाएँ और सेटिंग्स केवल आपके डिवाइस पर रखता है। हम आपका निजी डेटा न एकत्र करते हैं, न बेचते हैं, न साझा करते हैं, और ऐप को खाते की ज़रूरत नहीं है।\n\nअनुमतियाँ (सूचनाएँ, सटीक अलार्म, फ़ोटो, ऑडियो फ़ाइलें) केवल आपके चुने फ़ीचर के लिए उपयोग होती हैं। आप कभी भी सेटिंग्स से सारा डेटा हटा सकते हैं।',
    'يحتفظ Smart Notes بملاحظاتك ورسوماتك وجداولك وإعداداتك على جهازك فقط. لا نجمع بياناتك الشخصية ولا نبيعها ولا نشاركها، ولا يحتاج التطبيق إلى حساب.\n\nتُستخدم الأذونات (الإشعارات، المنبهات الدقيقة، الصور، الملفات الصوتية) فقط للميزات التي تختارها. يمكنك حذف جميع بياناتك في أي وقت من الإعدادات.',
    'Smart Notes guarda tus notas, dibujos, tablas y ajustes solo en tu dispositivo. No recopilamos, vendemos ni compartimos tus datos personales, y la app no necesita cuenta.\n\nLos permisos (notificaciones, alarmas exactas, fotos, archivos de audio) se usan solo para las funciones que elijas. Puedes borrar todos tus datos en cualquier momento desde Ajustes.',
  ],
  'termsText': [
    'By using Smart Notes you agree to use it lawfully. The app is provided “as is” without warranty. Reminders and alarms can be delayed by your phone’s battery or system settings, so do not rely on them for critical or safety-related matters.\n\nYou are responsible for backing up your content. The app and these terms may be updated from time to time.',
    'با استفاده از اسمارت نوت می‌پذیرید که از آن به‌صورت قانونی استفاده کنید. برنامه «همان‌گونه که هست» و بدون هیچ ضمانتی ارائه می‌شود. یادآورها و آلارم‌ها ممکن است به‌دلیل تنظیمات باتری یا سیستم گوشی با تأخیر برسند؛ پس در موارد حیاتی یا ایمنی به آن‌ها تکیه نکنید.\n\nپشتیبان‌گیری از محتوا بر عهده خودتان است. برنامه و این شرایط ممکن است گاهی به‌روزرسانی شوند.',
    'En utilisant Smart Notes, vous acceptez de l’utiliser légalement. L’application est fournie « telle quelle », sans garantie. Les rappels et alarmes peuvent être retardés par la batterie ou les réglages du téléphone ; ne vous y fiez pas pour des situations critiques ou de sécurité.\n\nVous êtes responsable de la sauvegarde de votre contenu. L’application et ces conditions peuvent être mises à jour.',
    'Используя Smart Notes, вы соглашаетесь использовать его законно. Приложение предоставляется «как есть», без гарантий. Напоминания и будильники могут задерживаться из-за настроек батареи или системы, поэтому не полагайтесь на них в критичных ситуациях и вопросах безопасности.\n\nЗа резервное копирование данных отвечаете вы. Приложение и эти условия могут обновляться.',
    '使用 Smart Notes 即表示您同意依法使用。本应用按“现状”提供，不作任何保证。提醒和闹钟可能因手机电池或系统设置而延迟，请勿在关键或安全相关场景中依赖它们。\n\n您需自行负责备份内容。应用及本条款可能不时更新。',
    'स्मार्ट नोट्स का उपयोग करके आप इसे कानूनी रूप से इस्तेमाल करने के लिए सहमत हैं। ऐप “जैसा है” आधार पर बिना किसी गारंटी के दिया गया है। फ़ोन की बैटरी या सिस्टम सेटिंग्स के कारण रिमाइंडर और अलार्म देर से बज सकते हैं, इसलिए ज़रूरी या सुरक्षा संबंधी कामों के लिए उन पर निर्भर न रहें।\n\nअपनी सामग्री का बैकअप लेना आपकी ज़िम्मेदारी है। ऐप और ये शर्तें समय-समय पर अपडेट हो सकती हैं।',
    'باستخدامك Smart Notes فإنك توافق على استخدامه بشكل قانوني. يُقدَّم التطبيق «كما هو» دون أي ضمان. قد تتأخر التذكيرات والمنبهات بسبب إعدادات البطارية أو النظام، لذا لا تعتمد عليها في الأمور الحرجة أو المتعلقة بالسلامة.\n\nأنت مسؤول عن النسخ الاحتياطي لمحتواك. قد يتم تحديث التطبيق وهذه الشروط من وقت لآخر.',
    'Al usar Smart Notes aceptas usarlo de forma legal. La app se ofrece «tal cual», sin garantías. Los recordatorios y alarmas pueden retrasarse por la batería o los ajustes del sistema, así que no dependas de ellos para asuntos críticos o de seguridad.\n\nEres responsable de hacer copias de seguridad de tu contenido. La app y estos términos pueden actualizarse.',
  ],
  'guideText': [
    '1. Notes: tap “New note” to write a note or checklist. The toolbar has bold, italic, underline, font, size, colors, images and audio. The reminder ticket is at the bottom.\n2. Smart: name a note, pick time, weekdays and an alarm sound (even from your phone). The note opens after saving and rings on your schedule.\n3. Timer: alarms, countdown and stopwatch.\n4. Draw: pens, color wheel, shapes, undo/redo, paper color, save as a note.\n5. Tables: 2–10 columns, add rows anytime.\n6. Settings: language, calendar, permissions. If reminders do not ring, allow exact alarms and background run.',
    '۱. یادداشت‌ها: با «یادداشت جدید» یادداشت یا چک‌لیست بسازید. نوار ابزار: بولد، ایتالیک، زیرخط، فونت، اندازه، رنگ، عکس و صدا. بلیت یادآور پایین صفحه است.\n۲. هوشمند: برای یادداشت اسم بگذارید، ساعت، روزهای هفته و صدای آلارم (حتی از گوشی) را انتخاب کنید. بعد از ذخیره، یادداشت باز می‌شود و طبق برنامه زنگ می‌زند.\n۳. تایمر: آلارم، تایمر معکوس و زمان‌سنج.\n۴. نقاشی: قلم‌ها، پالت رنگ گرد، شکل‌ها، واگرد/جلو، رنگ کاغذ و ذخیره به‌عنوان یادداشت.\n۵. جدول: ۲ تا ۱۰ ستون و افزودن سطر.\n۶. تنظیمات: زبان، تقویم و مجوزها. اگر یادآور زنگ نزد، «آلارم دقیق» و «اجرا در پس‌زمینه» را اجازه دهید.',
    '1. Notes : touchez « Nouvelle note » pour écrire une note ou une liste. La barre d’outils propose gras, italique, souligné, police, taille, couleurs, images et audio. Le ticket de rappel est en bas.\n2. Intelligent : nommez une note, choisissez l’heure, les jours et un son d’alarme (même depuis votre téléphone). La note s’ouvre après l’enregistrement et sonne selon votre planning.\n3. Minuteur : alarmes, compte à rebours et chronomètre.\n4. Dessin : stylos, roue de couleurs, formes, annuler/rétablir, couleur du papier, enregistrer en note.\n5. Tableaux : 2 à 10 colonnes, lignes à volonté.\n6. Paramètres : langue, calendrier, autorisations. Si les rappels ne sonnent pas, autorisez les alarmes exactes et l’exécution en arrière-plan.',
    '1. Заметки: нажмите «Новая заметка», чтобы написать заметку или чеклист. На панели: жирный, курсив, подчёркивание, шрифт, размер, цвета, изображения и аудио. Билет напоминания находится внизу.\n2. Умный: назовите заметку, выберите время, дни недели и звук будильника (можно с телефона). После сохранения заметка откроется и будет звонить по расписанию.\n3. Таймер: будильники, обратный отсчёт и секундомер.\n4. Рисунок: ручки, цветовой круг, фигуры, отмена/повтор, цвет бумаги, сохранение как заметки.\n5. Таблицы: 2–10 столбцов, строки по желанию.\n6. Настройки: язык, календарь, разрешения. Если напоминания не звонят, разрешите точные будильники и работу в фоне.',
    '1. 笔记：点击“新笔记”写笔记或清单。工具栏有加粗、斜体、下划线、字体、字号、颜色、图片和音频。提醒票据在页面底部。\n2. 智能：给笔记命名，选择时间、星期和闹钟声音（也可从手机选择）。保存后会打开笔记，并按计划响铃。\n3. 计时器：闹钟、倒计时和秒表。\n4. 绘图：画笔、圆形调色板、形状、撤销/重做、纸张颜色、保存为笔记。\n5. 表格：2–10 列，可随时添加行。\n6. 设置：语言、日历、权限。如果提醒不响，请允许精确闹钟和后台运行。',
    '1. नोट्स: “नया नोट” दबाकर नोट या चेकलिस्ट लिखें। टूलबार में बोल्ड, इटैलिक, अंडरलाइन, फ़ॉन्ट, आकार, रंग, चित्र और ऑडियो हैं। रिमाइंडर टिकट नीचे है।\n2. स्मार्ट: नोट को नाम दें, समय, दिन और अलार्म ध्वनि चुनें (फ़ोन से भी)। सहेजने के बाद नोट खुलेगा और तय समय पर बजेगा।\n3. टाइमर: अलार्म, काउंटडाउन और स्टॉपवॉच।\n4. चित्र: पेन, गोल रंग-पैलेट, आकृतियाँ, पूर्ववत/फिर से, कागज़ का रंग, नोट के रूप में सहेजें।\n5. तालिकाएँ: 2–10 कॉलम, कभी भी पंक्तियाँ जोड़ें।\n6. सेटिंग्स: भाषा, कैलेंडर, अनुमतियाँ। रिमाइंडर न बजे तो सटीक अलार्म और बैकग्राउंड रन की अनुमति दें।',
    '1. الملاحظات: اضغط «ملاحظة جديدة» لكتابة ملاحظة أو قائمة. يضم الشريط الغامق والمائل والتسطير والخط والحجم والألوان والصور والصوت. تذكرة التذكير في أسفل الصفحة.\n2. ذكي: سمِّ الملاحظة واختر الوقت وأيام الأسبوع ونغمة المنبه (حتى من هاتفك). بعد الحفظ تُفتح الملاحظة وترن حسب جدولك.\n3. المؤقت: منبهات وعدّ تنازلي وساعة إيقاف.\n4. الرسم: أقلام وعجلة ألوان وأشكال وتراجع/إعادة ولون الورق والحفظ كملاحظة.\n5. الجداول: من 2 إلى 10 أعمدة مع إضافة صفوف.\n6. الإعدادات: اللغة والتقويم والأذونات. إذا لم تعمل التذكيرات فاسمح بالمنبهات الدقيقة والتشغيل في الخلفية.',
    '1. Notas: toca «Nueva nota» para escribir una nota o lista. La barra tiene negrita, cursiva, subrayado, fuente, tamaño, colores, imágenes y audio. El ticket de recordatorio está abajo.\n2. Inteligente: ponle nombre a una nota, elige hora, días y sonido de alarma (incluso desde tu teléfono). Tras guardar se abre la nota y suena según tu horario.\n3. Temporizador: alarmas, cuenta atrás y cronómetro.\n4. Dibujo: lápices, rueda de colores, formas, deshacer/rehacer, color del papel, guardar como nota.\n5. Tablas: de 2 a 10 columnas, añade filas cuando quieras.\n6. Ajustes: idioma, calendario, permisos. Si los recordatorios no suenan, permite alarmas exactas y ejecución en segundo plano.',
  ],
};

// Newer strings (English + Persian; other languages fall back to English).
const _more = <String, List<String>>{
  'aboutText': ['Your notes, drawings and checklists in one place.\nPlan daily habits with reminders, alarms and timers.\nEverything is stored on your own phone.', 'یادداشت‌ها، نقاشی‌ها و چک‌لیست‌ها در یک جا.\nبرنامه‌ریزی عادت‌های روزانه با یادآور، زنگ و تایمر.\nهمه چیز روی گوشی خودتان ذخیره می‌شود.'],
  'bgRunHint': ['Lets reminders and alarms ring on time when the app is closed', 'برای اینکه یادآور و زنگ با بسته‌بودن برنامه هم سر وقت بیاید'],
  'all': ['All', 'همه'],
  'note': ['Note', 'یادداشت'],
  'paint': ['Paint', 'نقاشی'],
  'pageType': ['Page type', 'نوع صفحه'],
  'write': ['Text', 'نوشتن'],
  'clearPage': ['Clear page', 'پاک کردن کل صفحه'],
  'eraser': ['Eraser', 'پاک‌کن'],
  'newPage': ['New page', 'صفحه جدید'],
  'remaining': ['Remaining', 'مانده تا زنگ'],
  'guideFull': ['📊 Dashboard: today’s date and progress, active timers, and shortcuts to Trash, Tables and this guide.\n\n📝 Notes: tabs for All, Note, Paint, Smart and Checklist. Search, pin, star, archive, share, and set one-time, daily, weekly or monthly reminders. Attach photos and audio files.\n\n📄 Page type: blank, lined, grid, checklist or paint.\n\n🔒 Lock: a 10-digit PIN encrypts the note’s text and drawing. A forgotten PIN cannot be recovered. Titles, photos and audio are not encrypted.\n\n🎨 Paint: pens, 9 shapes, eraser or clear page, colours, undo and redo. Drawings save automatically.\n\n✨ Smart: schedule a note on chosen days and time, tick it off, and follow your streak and history.\n\n⏰ Timer: alarms, countdown and stopwatch with laps.\n\n▦ Tables: simple tables with 2 to 10 columns.\n\n🗑 Trash: deleted items wait here; restore them or remove them forever.\n\n⚙️ Settings: dark mode, sound, vibration, language, calendar, permissions and support.', '📊 داشبورد: تاریخ و پیشرفت امروز، تایمرهای فعال و میان‌بر سطل آشغال، جدول و راهنما.\n\n📝 یادداشت‌ها: تب‌های همه، یادداشت، نقاشی، هوشمند و چک‌لیست. جست‌وجو، سنجاق، ستاره، بایگانی، اشتراک و یادآور یک‌باره، روزانه، هفتگی یا ماهانه. می‌توانید عکس و فایل صوتی اضافه کنید.\n\n📄 نوع صفحه: ساده، خط‌دار، شطرنجی، چک‌لیست یا نقاشی.\n\n🔒 قفل: رمز ۱۰ رقمی متن و نقاشی یادداشت را رمزنگاری می‌کند. رمز فراموش‌شده قابل بازیابی نیست. عنوان، عکس و صدا رمزنگاری نمی‌شوند.\n\n🎨 نقاشی: انواع قلم، ۹ شکل، پاک‌کن یا پاک کردن کل صفحه، رنگ‌ها، عقب و جلو. نقاشی خودکار ذخیره می‌شود.\n\n✨ هوشمند: یادداشت را برای روزها و ساعت دلخواه برنامه‌ریزی کنید، تیک بزنید و زنجیره و تاریخچه را ببینید.\n\n⏰ تایمر: ساعت زنگ‌دار، شمارش معکوس و کرنومتر با ثبت دور.\n\n▦ جدول: جدول ساده با ۲ تا ۱۰ ستون.\n\n🗑 سطل آشغال: هر چیز حذف‌شده اول اینجا می‌آید؛ بازیابی یا حذف همیشگی.\n\n⚙️ تنظیمات: حالت تاریک، صدا، لرزش، زبان، تقویم، مجوزها و حمایت.'],
};

String t(String k) {
  final m = _more[k];
  if (m != null) return m[store.lang == 'fa' ? 1 : 0];
  final i = kLangs.indexOf(store.lang);
  return _t[k]?[i < 0 ? 0 : i] ?? k;
}

/// Localised digits: Persian / Arabic-Indic / Devanagari; other languages keep 0-9.
String lz(Object? v) {
  final s = '$v';
  const sets = {
    'fa': '۰۱۲۳۴۵۶۷۸۹',
    'ar': '٠١٢٣٤٥٦٧٨٩',
    'hi': '०१२३४५६७८९',
  };
  final d = sets[store.lang];
  if (d == null) return s;
  final b = StringBuffer();
  for (final r in s.runes) {
    b.write(r >= 48 && r <= 57 ? d[r - 48] : String.fromCharCode(r));
  }
  return b.toString();
}

/// Long text with 8 variants (privacy, terms, guide).
String tl(String k) => t(k);
