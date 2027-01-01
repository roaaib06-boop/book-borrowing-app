# وَرَق · مكتبة الاستعارة

تطبيق عربي لاستكشاف الكتب واستعارتها وإدارة المكتبة. تعمل واجهتا القارئ وصاحب المكتبة في المتصفح على اللابتوب. يعتمد الويب وتطبيق Flutter على Laravel وقاعدة البيانات نفسها عند الاتصال بالخادم نفسه.

## حزمة العرض المختبرة

[حزمة اللابتوب كاملة](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53138569419/artifacts/18401501779) · [Android للعرض](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53138569419/artifacts/18401850716) · [Android للمكتبة](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53138569419/artifacts/18401477077) · [سجل البناء](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53138569419)

تتضمن هذه الحزم دعم Traccar. للحصول على أحدث تعديلات الإدارة ودعوة أول مالك افتحي [آخر عمليات البناء](https://github.com/roaaib06-boop/book-borrowing-app/actions/workflows/library.yml?query=branch%3Acodex%2Flending-upgrade) واختاري حزمة Waraq-Laptop بعد نجاح مهمة mobile. الحزم أعلاه مبنية من `070893d`. تحتوي الحزمة الكاملة على التطبيقين ولا تحتاجين لتنزيلهما مجدداً. تواريخ انتهاء تنزيلات GitHub المسجلة في 31 كانون الثاني 2027. احتفظي بنسخة أصلية غير مستخدمة للمشاركة. لا تشاركي قاعدة البيانات أو مفاتيح جهازك. بعد انتهاء المدة استخدمي المصدر وأعيدوا البناء.

## دليل الفريق

- [التشغيل على اللابتوب وAndroid](docs/WINDOWS.md) و[إعداد SMS والبريد وGoogle](docs/SERVICES.md)
- [جدول مطابقة التكليف](docs/REQUIREMENTS.md) و[تقرير الاختبارات وحدود التحقق](docs/TESTS.md)
- [الميزات والإصلاحات](docs/CHANGES.md) و[العرض والأسئلة وخريطة الملفات بالشرح السوري](docs/DEFENSE.md)

للعرض على المحاكي مع لوحة الويب شغّلي `Start-Demo-Full.cmd`. للتشغيل على قاعدة المكتبة مع المحاكي شغّلي `Start-Full.cmd` بعد ضبط الخدمات. يمكن تنزيل حزمة `Waraq-Laptop` من [عمليات البناء](https://github.com/roaaib06-boop/book-borrowing-app/actions/workflows/library.yml?query=branch%3Acodex%2Flending-upgrade) عند نجاح مهمة mobile. تحتوي على ملفات المشروع واعتماديات PHP ونسختي APK للتجربة. يتطلب تنزيل الحزمة تسجيل الدخول إلى GitHub وهي مؤقتة. يبقى المصدر متاحاً من Code ثم Download ZIP.

**قاعدة الصلاحيات المتفق عليها** بعد الإرسال يتابع المستعير فقط. طلب تمديد المهلة اقتراح منفصل يقرره المالك. تغيير الحالة والدفع والإرجاع عند المالك حصراً. سجّلنا التعارض مع نص ص2 من التكليف في جدول المطابقة.

## العرض على ويندوز

1. نزّل الفرع `codex/lending-upgrade` وفكّ الضغط عن المشروع. تحتاج إلى PHP 8.3 أو أحدث مع SQLite وComposer. يحتاج التحضير الأول لاتصال بالإنترنت إذا لم تكن مكتبات PHP مثبّتة.
2. شغّل `Start-Presentation.cmd` بنقرتين واترك نافذة التشغيل مفتوحة. يفتح [الرفوف](http://127.0.0.1:8138/) و[لوحة صاحب المكتبة](http://127.0.0.1:8138/dashboard) على الكمبيوتر نفسه.
3. اختر «تسجيل الدخول» ثم حساب القارئ التجريبي. افتح التبويب الآخر واختر حساب المكتبة التجريبي. جرّب إضافة كتابين، ثم حدّد واحداً لإتمام الطلب. غيّر حالته من لوحة المكتبة وارجع إلى «طلباتي».
4. أوقف الخادم بالضغط على `Ctrl+C`. تُحفظ بيانات العرض محلياً في قاعدة مستقلة.

تبدأ نسخة العرض بـ 24 عنواناً و10 تصنيفات و4 طلبات نموذجية. تتوفر فيها الرفوف الخشبية، عرض كعوب الكتب، الشجرة والرف الدوّار، مع ثلاثة ألوان وإمكانية قلب الغلاف وحفظ المفضلة. جرّب سهمي لوحة المفاتيح للتنقل بين الرفوف.

## التشغيل بالرسائل الفعلية

شغّل `Start-Library.cmd` للنسخة المتصلة على المنفذ `8137`. يُرسل الخادم الرمز عبر بوابة الرسائل المهيّأة على جهازك. يلزم حساب بوابة فعّال وبيانات اتصال صالحة. راجع [دليل الإعداد وتفعيل الرسائل](docs/TEAM-SETUP.md) لتجهيز الخدمة وحساب صاحب المكتبة وإضافة المخزون.

## خريطة سريعة للمشروع

| الجزء | الملفات |
| --- | --- |
| صفحات المتصفح | [القارئ](backend/resources/views/library.blade.php) و[لوحة الإدارة](backend/resources/views/dashboard.blade.php) |
| تفاعل الرفوف والطلبات | [shelf.js](backend/public/shelf.js) و[dashboard.js](backend/public/dashboard.js) |
| الخادم | [المسارات](backend/routes/api.php) و[معالجة الطلبات](backend/app/Http/Controllers/Api/OrderController.php) |
| تطبيق Flutter | [نقطة التشغيل](lib/main.dart) و[السلة](lib/connected/order_draft_screen.dart) |
| التجارب | [اختبارات Laravel](backend/tests/Feature) و[اختبارات Flutter](test) و[مجموعة Postman](docs/book-lending.postman_collection.json) |
