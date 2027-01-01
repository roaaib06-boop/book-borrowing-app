# سجل التحقق

**النتيجة النهائية في 1 كانون الثاني 2027** نجحت المهام الأربع في [تشغيل النسخة e7a7083](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53134495464). جرى تثبيت APK على [محاكي Android 35](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53134495464/job/164538191248) وسجّل القارئ التجريبي الدخول، حمّل كتب Laravel، أضاف كتاباً، فتح السلة، رجع للنوافذ السابقة وسجّل الخروج بنجاح. المحاكي يعمل في GitHub Actions، والتجربة محصورة بقاعدة العرض على المنفذ 8138. تظل تجربة Windows المحلية وتفعيل الرسائل منفصلتين.

| سجل الفحص النهائي | النتيجة |
|---|---|
| [Laravel](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53134495464/job/164538191608) | 24 اختباراً و239 تحقّقاً |
| [Flutter والبناء](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53134495464/job/164538191724) | لا مشاكل في التحليل، 10 اختبارات ناجحة وبناء حزمتين للتجربة |
| [تكامل التطبيق ولوحة المالك](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53134495464/job/164538191579) | نجح اختبار العميل وسيناريو Chrome بما فيه تتبع رقم الطلب وانقطاع الشبكة والعودة والوضع الليلي |
| [Android على محاكي مستقل](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53134495464/job/164538191248) | نجح سيناريو واحد كاملاً بعد تصحيح اختبار الرجوع |

## سجل إعادة الاختبار والحدود

[تشغيل النسخة 658c754](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53133907060) يتضمن اختبارات الحسابات والمخزون الخمسة الإضافية. [التشغيل السابق](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53132816202) وثّق الفحوص الأساسية وتعثر اختبار المحاكي عند اختيار أول زر قبل اكتمال تحميل الكتب. عُدّل الاختبار لينتظر وجود الأزرار. في [المحاولة التالية](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53133646191) وصل Android فعلياً إلى السلة ثم فشل بحث أداة الاختبار عن زر الرجوع بالاسم. يستخدم الاختبار المحدّث حدث الرجوع من نظام Android ويتحقق بعدها من تسجيل الخروج. [عمليات تشغيل الفرع](https://github.com/roaaib06-boop/book-borrowing-app/actions/workflows/library.yml?query=branch%3Acodex%2Flending-upgrade) تعرض حالة كل مهمة بشكل مستقل.

| النطاق | طريقة الفحص | النتيجة المسجلة |
|---|---|---|
| Laravel وSQLite | `cd backend` ثم `php artisan test` على قاعدة اختبارات منفصلة | 24 اختباراً ناجحاً، 239 تحقّقاً. [ملفات الاختبار](../backend/tests/Feature) |
| Flutter | من الجذر `flutter analyze` و`flutter test` | التحليل بلا مشاكل و10 اختبارات ناجحة |
| تكامل العميل | [loan_flow_test.dart](../integration/loan_flow_test.dart) عميل Flutter يتصل عبر HTTP بخادم Laravel مع بيانات عرض مستقلة | نجح اختبار دورة طلب كتابين بموعدين، تغيير الحالة والخصم والإرجاع والخروج واستعادة الجلسة |
| Chrome | [browser.cjs](../integration/browser.cjs) عبر Playwright بعرض 1366 وارتفاع 768 | نجحت السلة والتأكيد وتحديث حالة المالك والأرشيف واللغة والجلسة. جرى إصلاح فتح الأرشيف بعد فشل سابق. [فحص الربط الموسع](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53134106192/job/164536974382) طابق رقم طلب Flutter المدفوع والمستلم مع صف لوحة المالك، ونجح الرجوع بعد انقطاع الشبكة وحفظ الوضع الليلي بعد إعادة التحميل |
| نسخة Android | `flutter build apk --debug` لكل منفذ | نجح بناء ملفي العرض والمكتبة. فحص الواجهة على المحاكي مهمة مستقلة [laptop_test.dart](../integration_test/laptop_test.dart) |
| الويب والتجهيز | `node --check` لملفات JS وتحليل PowerShell وقراءة مجموعة Postman | نجح الفحص. لم تُشغّل كل طلبات Postman واحداً واحداً |
| Windows محلياً | تشغيل `Start-Library.cmd --prepare` و`Start-Presentation.cmd --prepare` | انتهى التحضير بنجاح للقاعدتين. تسريع المحاكي المحلي أعاد الرمز 6. لم يثبت تشغيل Android على هذا الجهاز |
| تجربة يدوية | متصفح محلي بحساب قارئ ومالك تجريبيين ومراجعة الرفوف واللوحة وتبديل اللغة. تجربة API بقاعدة معزولة | ظهر 24 كتاباً و10 تصنيفات و4 طلبات ابتدائية. عادت الكمية إلى 7 بعد دورة الخصم والإرجاع. رُفض تكرار الإجراء وتعديل المستعير |

## كيف منعرف إن الاختبار بيغطي المطلوب؟

- [IdentityAndInventoryTest](../backend/tests/Feature/IdentityAndInventoryTest.php) نجح في رفض إضافة كتاب من المستعير وتعديل كتاب مكتبة أخرى، وفحص الإنشاء والتعديل والحذف للمالك. ثبت أيضاً منع إغلاق حساب عليه طلب، وإبطال الرمز المنتهي، وعدم تكرار تذكير التأخر، وربط Google بحساب موجود باستجابات محاكاة فقط.
- [LendingFlowTest](../backend/tests/Feature/LendingFlowTest.php) يفحص تحديات التحقق وتبديل الأرقام وفشل البوابة وتغيّر كلمة المرور وإلغاء الجلسات والسلة. طلبات بوابة الرسائل محاكاة، ولا يوجد إثبات تسليم SMS.
- [LifecycleTest](../backend/tests/Feature/LifecycleTest.php) يفحص منع المستعير وعزل البيانات والتأثير الوحيد على المخزون والتمديد والبحث. [ReaderServicesTest](../backend/tests/Feature/ReaderServicesTest.php) يفحص الاسترداد والخصوصية والدعم وطابور الانتظار.
- [LibraryTest](../backend/tests/Feature/LibraryTest.php) يفحص الرف وفترة التقارير والتنبيهات. خطوات إعادة تشغيل اختبارات التكامل والبيئة المعزولة موجودة في [ملف CI](../.github/workflows/library.yml). لا توجّهي الاختبارات لخادم المكتبة الفعلي.
- لم يتم التحقق من خدمات SMS أو Google أو SMTP بحساب حي، أو جهاز Android مادي أو تشغيل كامل للمحاكي المحلي. لم تخضع النسخة لاختبار ضغط أو مراجعة جميع الشاشات على جميع المقاسات. لا تثبت هذه النتائج نسبة رسمية للتكامل أو علامة الجامعة.
