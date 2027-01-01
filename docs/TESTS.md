# سجل التحقق

[تشغيل GitHub للنسخة a732bb5](https://github.com/roaaib06-boop/book-borrowing-app/actions/runs/53132816202) يحتوي نتائج كل مهمة على حدة. نجحت ثلاث مهام، وتعثر اختبار المحاكي عند محاولة اختيار زر قبل تحميل النتائج. عُدّل الاختبار لينتظر وجود الأزرار قبل اختيار أول زر. راجعي [أحدث تشغيل للفرع](https://github.com/roaaib06-boop/book-borrowing-app/actions/workflows/library.yml?query=branch%3Acodex%2Flending-upgrade) لنتيجة الإعادة.

| النطاق | طريقة الفحص | النتيجة المسجلة |
|---|---|---|
| Laravel وSQLite | `cd backend` ثم `php artisan test` على قاعدة اختبارات منفصلة | 19 اختباراً ناجحاً، 202 تحقّق. [ملفات الاختبار](../backend/tests/Feature) |
| Flutter | من الجذر `flutter analyze` و`flutter test` | التحليل بلا مشاكل و10 اختبارات ناجحة |
| تكامل العميل | [loan_flow_test.dart](../integration/loan_flow_test.dart) عميل Flutter يتصل عبر HTTP بخادم Laravel مع بيانات عرض مستقلة | نجح اختبار دورة طلب كتابين بموعدين، تغيير الحالة والخصم والإرجاع والخروج واستعادة الجلسة |
| Chrome | [browser.cjs](../integration/browser.cjs) عبر Playwright بعرض 1366 وارتفاع 768 | نجحت السلة والتأكيد وتحديث حالة المالك والأرشيف واللغة والجلسة. جرى إصلاح فتح الأرشيف بعد فشل سابق |
| نسخة Android | `flutter build apk --debug` لكل منفذ | نجح بناء ملفي العرض والمكتبة. فحص الواجهة على المحاكي مهمة مستقلة [laptop_test.dart](../integration_test/laptop_test.dart) |
| الويب والتجهيز | `node --check` لملفات JS وتحليل PowerShell وقراءة مجموعة Postman | نجح الفحص. لم تُشغّل كل طلبات Postman واحداً واحداً |
| Windows محلياً | تشغيل `Start-Library.cmd --prepare` و`Start-Presentation.cmd --prepare` | انتهى التحضير بنجاح للقاعدتين. تسريع المحاكي المحلي أعاد الرمز 6. لم يثبت تشغيل Android على هذا الجهاز |
| تجربة يدوية | متصفح محلي بحساب قارئ ومالك تجريبيين ومراجعة الرفوف واللوحة وتبديل اللغة. تجربة API بقاعدة معزولة | ظهر 24 كتاباً و10 تصنيفات و4 طلبات ابتدائية. عادت الكمية إلى 7 بعد دورة الخصم والإرجاع. رُفض تكرار الإجراء وتعديل المستعير |

## كيف منعرف إن الاختبار بيغطي المطلوب؟

- [LendingFlowTest](../backend/tests/Feature/LendingFlowTest.php) يفحص تحديات التحقق وتبديل الأرقام وفشل البوابة وتغيّر كلمة المرور وإلغاء الجلسات والسلة. طلبات بوابة الرسائل محاكاة، ولا يوجد إثبات تسليم SMS.
- [LifecycleTest](../backend/tests/Feature/LifecycleTest.php) يفحص منع المستعير وعزل البيانات والتأثير الوحيد على المخزون والتمديد والبحث. [ReaderServicesTest](../backend/tests/Feature/ReaderServicesTest.php) يفحص الاسترداد والخصوصية والدعم وطابور الانتظار.
- [LibraryTest](../backend/tests/Feature/LibraryTest.php) يفحص الرف وفترة التقارير والتنبيهات. خطوات إعادة تشغيل اختبارات التكامل والبيئة المعزولة موجودة في [ملف CI](../.github/workflows/library.yml). لا توجّهي الاختبارات لخادم المكتبة الفعلي.
- لم يتم التحقق من خدمات SMS أو Google أو SMTP بحساب حي، أو جهاز Android مادي أو تشغيل كامل للمحاكي المحلي. لم تخضع النسخة لاختبار ضغط أو مراجعة جميع الشاشات على جميع المقاسات. لا تثبت هذه النتائج نسبة رسمية للتكامل أو علامة الجامعة.
