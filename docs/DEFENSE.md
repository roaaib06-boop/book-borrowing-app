# عرض وَرَق ومناقشة المشروع

## سيناريو عرض من ست دقائق

للعرض من المتصفح افتحي [لوحة العرض](http://127.0.0.1:8138/dashboard) بعد تشغيل `Start-Presentation.cmd`. سجّلي بحساب المالك التجريبي، ثم اضغطي «فتح واجهة المستعير» وسجّلي بحساب القارئ التجريبي. استخدمي «العودة إلى لوحة الإدارة» بعد إرسال الطلب. عند الرجوع بتتحدّث الطلبات. الحسابان مستقلان، والزر بيفتح واجهة الويب بنفس التبويب من دون ما يعطي المستعير صلاحيات إدارة.

إذا طلبت الدكتورة عرض تطبيق الموبايل، افتحي Flutter على محاكي Android بجانب اللوحة. ما فينا نعتبر عرض الويب دليلاً على تشغيل تطبيق Android. استخدمي نفس المنفذ للطرفين ووضّحي إن بيانات العرض معزولة. بالنسخة الفعلية على 8137 سجّلي برقمين منفصلين.

| الوقت | شو بتفرجي | شو بتحكي |
|---|---|---|
| 0–1 | شاشة الدخول على الهاتف | «الخادم هو اللي بيتحقق من الرقم وبيعطي الجلسة. حسابات العرض منفصلة». إذا ما تفعّلت البوابة لا تدّعي وصول رسالة. |
| 1–2 | أضيفي من لوحة المالك كتاباً بعنوان جديد وسعر وكمية 2 ووصف وتصنيف ومؤلف. اسحبي للتحديث على Flutter | «التطبيق والداشبورد شايفين نفس البيانات». ابحثي بالعنوان وبالتصنيف. قارني «روايات» وNovels قبل إضافة رواية جديدة. |
| 2–3 | افتحي التفاصيل، احفظي بالمفضلة وأضيفي للسلة. أضيفي كتاباً ثانياً بموعد مختلف | «كل سطر إلو كمية وموعد إرجاع مستقلّين. فيني عدّل قبل ما أكّد». راجعي العنوان والدفع والإجمالي. |
| 3–4 | أكّدي الطلب من السلة وافتحي الأرشيف | «قبل الإرسال ما في زر تأكيد استلام، والخادم بيرفض هالعملية حتى لو بعتناها مباشرة». |
| 4–5 | من المالك انتقلي للتحضير فالإرسال. أكّدي الاستلام من أرشيف المستعير ثم سجّلي الدفع من حساب المالك | «المتاح للحجز بينقص بمجرد تثبيت الطلب، والكمية الفعلية بتنقص عند الإرسال». أظهري النتيجة في صفحة المخزون. |
| 5–6 | اطلبي تمديداً من تفاصيل الطلب المستلم. وافقي من متابعة المكتبة، ثم سجّلي الإرجاع وأظهري التقرير | «طلب التمديد ما غيّر الموعد لحاله. بعد الإرجاع رجعت النسخ، وبقي سجل الاستعارة». اختمي بتبديل اللغة والخروج. |

لإظهار الرفوف الفنية افتحي واجهة القارئ بالويب، ثم جرّبي الشجرة والرف الدوّار وقلب الغلاف. استعملي «تفاصيل وحجز ومشاركة» ثم «تقدّم القراءة ومراجعة». الملاحظات خاصة والمشاركة اختيارية.

## خريطة الكود السريعة

في VS Code اضغطي `Ctrl+P` ثم اكتبي اسم الملف. داخله استخدمي `Ctrl+F` للبحث عن اسم التابع، أو `Ctrl+Shift+F` للبحث بكل المشروع. افتحي مجلد المشروع الذي يحتوي `pubspec.yaml`. الخادم المستخدم هو `backend`.

| السؤال | الملف | ابحثي عن |
|---|---|---|
| مين بيختار الخادم؟ | [main.dart](../lib/main.dart) و[lending_api.dart](../lib/lending_api.dart) | `BOOK_LENDING_API_URL`، `_request` |
| وين بيصير التسجيل ووقت الإعادة؟ | [account_screen.dart](../lib/connected/account_screen.dart) | `_submit`، `_startTimer` |
| وين يتولّد الرمز وينفحص؟ | [OtpService](../backend/app/Services/OtpService.php) و[AuthController](../backend/app/Http/Controllers/Api/AuthController.php) | `send`، `consume`، `verifyOtp` |
| كيف بنحفظ الجلسة؟ | [BrowserToken](../backend/app/Http/Middleware/BrowserToken.php) و[lending_api.dart](../lib/lending_api.dart) | `remember`، `persist`، `restore` |
| وين إعدادات الحساب؟ | [AccountController](../backend/app/Http/Controllers/Api/AccountController.php)، [account.js](../backend/public/account.js) و[reader_center.dart](../lib/connected/reader_center.dart) | `profile`، `sessions`، `_ReaderCenter` |
| وين Google؟ | [GoogleController](../backend/app/Http/Controllers/Api/GoogleController.php) | `start`، `finish` |
| وين المسارات المحمية؟ | [api.php](../backend/routes/api.php) | `auth:sanctum` |
| وين تعريف الجداول الجديدة؟ | [الترحيل](../backend/database/migrations/2027_01_01_000001_lending_lifecycle.php) | `holds`، `notices`، `reading_entries` |
| وين إضافة الكتب والمخزون؟ | [BookController](../backend/app/Http/Controllers/Api/BookController.php)، [CategoryController](../backend/app/Http/Controllers/Api/CategoryController.php) و[manage_books_screen.dart](../lib/connected/manage_books_screen.dart) | `store`، `inventory`، `categoryAllowed` |
| كيف انحلّ بحث «روايات»؟ | [CatalogSearch](../backend/app/Services/CatalogSearch.php) و[catalog_screen.dart](../lib/connected/catalog_screen.dart) | `normalize`، `matches`، `_category` |
| كيف تنرسم الرفوف والأغلفة؟ | [shelf.js](../backend/public/shelf.js)، [shelf.css](../backend/public/shelf.css) و[covers.js](../backend/public/covers.js) | `render`، `volume`، `jacket`، `showDetails` |
| وين السلة؟ | [CartController](../backend/app/Http/Controllers/Api/CartController.php) و[order_draft_screen.dart](../lib/connected/order_draft_screen.dart) | `put`، `_AddToCart`، `_LiveOrderDraft` |
| مين بيفحص السعر والتاريخ؟ | [OrderController](../backend/app/Http/Controllers/Api/OrderController.php) | `store`، `from_cart`، `unit_price` |
| مين بيمنع المستعير من التعديل؟ | [OrderController](../backend/app/Http/Controllers/Api/OrderController.php) و[LifecycleTest](../backend/tests/Feature/LifecycleTest.php) | `owned`، `assertForbidden` |
| وين تتغير الحالة والدفع؟ | [dashboard.js](../backend/public/dashboard.js)، [orders_screens.dart](../lib/orders/orders_screens.dart) و[connected_orders_source.dart](../lib/orders/connected_orders_source.dart) | `editOrder`، `_OwnerOrderDetails`، `updateOrder` |
| كيف بترجع النسخ؟ | [OrderController](../backend/app/Http/Controllers/Api/OrderController.php) و[Circulation](../backend/app/Services/Circulation.php) | `receiveReturn`، `release`، `available` |
| وين الإشعارات والدعم والحجز؟ | [CommunityController](../backend/app/Http/Controllers/Api/CommunityController.php) و[community.js](../backend/public/community.js) | `notices`، `ask`، `hold`، `inbox` |
| وين مكتبتي والأرشيف؟ | [reader-plus.js](../backend/public/reader-plus.js) | `reading`، `journal`، `orders`، `refine` |
| وين المفضلة والتقارير؟ | [LibraryController](../backend/app/Http/Controllers/Api/LibraryController.php)، [desk-plus.js](../backend/public/desk-plus.js) و[insights.dart](../lib/connected/insights.dart) | `favorites`، `report`، `period` |
| وين اللغتين؟ | [language.dart](../lib/language.dart) و[language.js](../backend/public/language.js) | `readingDirection`، `genreName`، `tr` |

## أسئلة متوقعة وأجوبة قصيرة

1. **ليش Laravel وFlutter؟** Flutter بيرسم الواجهة، وLaravel بيطبّق القواعد وبيتواصل مع قاعدة البيانات. إذا حدا عدّل تطبيقه ما بيقدر يتجاوز صلاحيات الخادم.
2. **شو الفرق بين Authentication وAuthorization؟** الأولى بتجاوب مين صاحب الجلسة، والتانية بتحدد شو مسموحله يعمل على هالطلب بالذات.
3. **ليش استخدمتوا Sanctum؟** بيصدر رمز جلسة لكل تسجيل دخول، ومنقدر نلغي جلسة واحدة أو كل الجلسات. رمز SMS قصير العمر للتحقق، ورمز الجلسة للطلبات اللاحقة.
4. **كيف بتمنعوا صاحب مكتبة من تعديل طلب لمكتبة تانية؟** `owned` بيفحص الدور وملكية كل كتاب بالطلب. عرض طلب القارئ مربوط بمعرّفه كمان.
5. **شو مسموح للمستعير؟** يقدر يأكد استلام طلبه المرسل مرة واحدة، وما بيقدر يغيّر العنوان أو الدفع أو يحذف الطلب. المسار `confirmReceipt` بيقفل السجل وبيتأكد من مالكه وحالته، وما بيخصم من المخزون مرة تانية.
6. **ليش جدول order_items؟** كل طلب ممكن يضم عدة كتب، وكل كتاب ممكن يظهر بطلبات عديدة. السطر بيحفظ الكمية والموعد والسعر وقت الطلب.
7. **لو تغيّر السعر بعد ما ضفت الكتاب؟** الخادم بيقارن السعر المعروض بسعر قاعدة البيانات عند تأكيد السلة. إذا تغيّر بيرجع 409 وبتنراجع السلة.
8. **لو اتنين بدهم آخر نسخة؟** بفحص المتاح داخل معاملة. SQLite مهيّأ لمعاملة كتابة فورية ومهلة انتظار. الاختبار يثبت منع تجاوز الكمية بشكل متتابع. ما عملنا اختبار ضغط موزّع.
9. **كيف بتمنعوا الخصم مرتين؟** انتقال الإرسال بيفحص `inventory_deducted`، وإعادة نفس الحالة ما بتعيد الخصم. الإرجاع بيستخدم `returned_at` لكل سطر.
10. **إذا في كتب من مكتبتين؟** الخادم بقسّمها حسب المالك ضمن معاملة واحدة، وبيطلع رقم مستقل لكل مكتبة. البنود غير المحددة بتضل بالسلة.
11. **الحجز والانتظار والتنبيه شو الفرق؟** الحجز بيحفظ نسخة ليوم. الانتظار بيعطي أول قارئ بالدور فرصة حجز عند التوفر. التنبيه بيخبر القارئ إذا بقيت نسخة متاحة من دون تخصيصها له.
12. **ليش نتائج اللغة صارت متطابقة؟** اسم التصنيف العربي والإنجليزي مربوطين بنفس المعرّف. البحث بيشيل التشكيل والتطويل وبيوحّد أشكال الأحرف من دون تغيير العنوان المخزّن.
13. **كيف منعرف الرسالة وصلت؟** لازم يشوفها صاحب الرقم ويدخل الرمز بنجاح. جواب البوابة أو اختبار المحاكاة ما بيثبت وصولها.
14. **شو الفرق بين 401 و403 و409 و422؟** 401 جلسة غير صالحة، 403 حساب موجود بس ما عنده صلاحية، 409 تعارض مع الحالة الحالية، و422 بيانات أو انتقال غير مقبول.
15. **من وين بيطلع التقرير؟** من طلبات صاحب المكتبة ضمن تاريخ إنشاء الطلب. منعدّ الطلب مرة واحدة لكل حالة، ومنجمع كميات البنود المرسلة أو المستلمة. الإرجاع ما بيمحي التاريخ.
16. **شو الفرق بين المنفذين؟** 8137 للمكتبة المتصلة و8138 لبيانات العرض. `10.0.2.2` عنوان الكمبيوتر من داخل محاكي Android. المتصفح على الكمبيوتر بيفتح `127.0.0.1`.
17. **شو حدود النسخة؟** راجعي [النتائج](TESTS.md) قبل المقابلة. ميّزي بين اختبار جهاز افتراضي فعلي، واختبار واجهة ببيانات محاكاة، وبين وصول رسالة لشريحة حقيقية.

## عرض الصلاحيات والمساعد

1. **كيف بيعرف المساعد شو يعرض؟** بيطبّع النص العربي، وبيحوّل كلمات السؤال ومقاطعها لمتجه رقمي. بيقارن المتجه بأمثلة عربية وإنكليزية وبياخد أقرب سؤال إذا التشابه كافي. [LibraryAgent.php](../backend/app/Services/LibraryAgent.php) بيختار استعلاماً محدداً أو عدة استعلامات للملخص، وبيرجع بيانات قاعدة المكتبة الحالية. المساعد محدود بهالمهام وما بيكتب أوامر SQL من كلام المستخدم.
2. **مين بيحدد الصلاحيات؟** المالك بيمنحها بحساب موثّق. جدول `library_staff` بيربط الموظف بمكتبة محددة. [TeamController.php](../backend/app/Http/Controllers/Api/TeamController.php) بيتحقق من الربط بكل طلب. تجهيز الطلبات أو الإرجاع بيحتاج كمان عرض الطلبات. الموظف ما بيقدر يدير طلبه الشخصي كموظف.
3. **كيف منثبتها؟** من داخل الداشبورد افتحي واجهة المستعير، ثم الملف الشخصي ومساحة الموظف. خدي رقم الحساب، وارجعي للمالك وامنحي عرض المخزون فقط. جرّبي «ملخص اليوم» من الحسابين وقارني الأقسام. اسحبي الصلاحية وجرّبي عملية جديدة.
4. **شو الفرق بين تغيير كلمة المرور واستعادتها؟** التغيير من جلسة مفتوحة مع كلمة المرور الحالية. للاستعادة بالبريد، [RecoveryController.php](../backend/app/Http/Controllers/Api/RecoveryController.php) بيتحقق من رمز صالح لعشر دقائق ثم بيمنح إذناً للاستخدام مرة واحدة خلال خمس دقائق. بعد الحفظ بتسجلي دخول من جديد.
