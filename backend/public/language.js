'use strict';
function searchText(s){
  return String(s||'').trim().toLowerCase().replace(/[\u0640\u064b-\u065f\u0670\u06d6-\u06ed]/g,'').replace(/[أإآٱ]/g,'ا')
    .replace(/[ىئی]/g,'ي').replace(/ؤ/g,'و').replace(/ة/g,'ه').replace(/ک/g,'ك');
}
function genreName(c){
  if(!c)return '';
  return lang()==='en'?(c.name_en||c.name):(c.name_ar||category(c.name));
}
const dictionary=new Map((
'مظهر اللوحة|Dashboard theme\nنهاري|Day\nليلي|Night\nوردي|Rose\nتخطّي|Skip\nوَرَق|Waraq\nمكتبة الاستعارة|Lending library\nالمكتبة|Library\nاستكشاف|Discover\nرفّي|Favorites\nطلباتي|My loans\nمساحة القراءة|Reading room\nتسجيل الدخول|Sign in\nالسلة|Cart\nالتنبيهات|Notifications\nرفوف المكتبة|Bookshelves\nرفّي المفضّل|My favorites\nالبحث في المكتبة|Search the library\nابحث عن كتاب، مؤلّف أو تصنيف|Find a book, author or category\nإضاءة المكتبة|Lighting\nليل دافئ|Warm night\nأخضر هادئ|Sage\nوردي|Rose\nتصفية و ISBN|Filters & ISBN\nمساعدة|Help\nالكل|All\nالتصنيفات|Categories\nأغلفة|Covers\nكعوب|Spines\nشجرة|Tree\nدوّار|Carousel\nالتالي|Next\nالسابق|Previous\nأضف إلى السلة|Add to cart\nتفاصيل وحجز ومشاركة|Details, holds & sharing\nحفظ في رفّي|Save to favorites\nاقلب الغلاف|Flip cover\nحجز لمدة 24 ساعة|Hold for 24 hours\nتقدّم القراءة ومراجعة|Reading log & review\nكتب مشابهة|Similar titles\nنسخ رابط الكتاب|Copy book link\nبلاغ عن كتاب|Report a book\nقائمة الانتظار|Wait list\nأعلمني عند التوفر|Notify me\nنفدت النسخ|Out of stock\nلوحة صاحب المكتبة ↖|Library dashboard ↖\nجارٍ ترتيب الرفوف…|Arranging shelves…\nرفوف الكتب|Bookshelves\nتفاصيل الكتاب|Book details\nعرض السلة|View cart\nاختاري كتاباً من الرف، واقلبي غلافه لمعرفة المزيد.|Choose a book and flip the cover to learn more.\nجولة قصيرة|Take a tour\nإغلاق|Close\nتصفّح المكتبة|Browse books\nلا توجد كتب مطابقة حالياً.|No matching titles.\nاضغط على القلب لحفظ كتاب في رفّك.|Select the heart to save a book.\nإعادة المحاولة|Retry\nأهلاً بك في وَرَق|Welcome to Waraq\nستظهر هنا الكتب المتاحة للاستعارة.|Available books will appear here.\nمكتبة جديدة|New library\nأضف أول كتاب من لوحة صاحب المكتبة، ثم حدّث الرفوف.|Add a title in the dashboard and refresh the shelves.\nتحديث الرفوف|Refresh shelves\n'+
'سلّة الاستعارة|Borrowing cart\nسلّتك فارغة. اختر كتاباً من الرفوف لإضافته.|Your cart is empty. Choose a book from the shelves.\nتحديد الكل|Select all\nمتابعة التصفّح|Continue browsing\nموعد الإرجاع|Due date\nإزالة|Remove\nتراجع عن الإزالة|Undo removal\nمراجعة الطلب|Review request\nعنوان التسليم|Delivery address\nالمدينة، الحي، الشارع ورقم البناء|City, district, street and building\nالدفع نقداً عند الاستلام|Cash on delivery\nتعديل السلة|Edit cart\nتأكيد الطلب|Confirm request\nتسجيل الدخول للمتابعة|Sign in to continue\nوصل طلبك للمكتبة|Request received\nيمكنك متابعة الحالة ومواعيد الإرجاع من طلباتي.|Follow your request and due dates under My loans.\nمتابعة الطلب|Track request\nأرشيف الاستعارات|Loan history\nالعنوان أو رقم الطلب|Title or order number\nاستعارات حالية|Current loans\nتصدير CSV|Export CSV\nتم الإرجاع|Returned\nتاريخ الاستلام|Received on\nمتأخر|Overdue\nطلب تمديد|Request extension\nيبقى الموعد الحالي حتى موافقة المكتبة.|Your due date stays the same until the library approves.\nالموعد المقترح|Requested date\nإرسال للمكتبة|Send to library\nتحديد كمقروء|Mark as read\nقراءة الكل|Mark all as read\nتم التمديد|Extension approved\nرُفض التمديد|Extension declined\nموعد الإرجاع قريب|Due soon\nرسالة جديدة|New message\nرد المكتبة|Library reply\nالطلب|Order\nالدفع|Payment\nالحالة|Status\nالتاريخ|Date\nالمستعير|Borrower\nالإجراء|Action\nالإجمالي|Total\nبانتظار التحضير|Pending\nقيد التحضير|Preparing\nتم الإرسال|Sent\nمستلم|Received\nمدفوع|Paid\nغير مدفوع|Unpaid\nتأكيد الدفع|Mark paid\nإلغاء تأكيد الدفع|Mark unpaid\nعند الإرسال تُخصم النسخ المطلوبة من المخزون مرة واحدة.|Sending deducts copies from inventory once.\nالدفع عند الاستلام|Cash on delivery\nلا توجد بيانات بعد.|Nothing here yet.\n'+
'تسجيل الخروج|Sign out\nرقم الموبايل|Phone number\nطريقة الدخول|Sign-in method\nرمز لمرة واحدة|One-time code\nكلمة المرور|Password\nإعادة التفعيل|Reactivate\nنسيت كلمة المرور|Forgot password\nإنشاء حساب|Create account\nالاسم|Name\nتذكرني على هذا الجهاز لمدة 14 يوماً|Remember me for 14 days\nالشروط وسياسة الخصوصية|Terms and privacy\nأوافق على الشروط وسياسة الخصوصية|I agree to the terms and privacy policy\nإرسال رمز الدخول|Send code\nإعادة الإرسال|Resend\nتأكيد الرمز والدخول|Verify code\nرمز التحقّق|Verification code\nتغيير الرقم|Edit number\nإظهار كلمة المرور|Show password\nقوة كلمة المرور|Password strength\nالملف الشخصي|My profile\nحفظ التغييرات|Save changes\nحجم الخط|Font size\nتفعيل الإشعارات|Enable notifications\nاللغة|Language\nحفظ سجل البحث والمشاهدة|Keep search and viewing history\nصورة الحساب|Profile picture\nإزالة الصورة|Remove picture\nهدف القراءة السنوي|Yearly reading goal\nتعيين كلمة المرور|Set password\nتغيير كلمة المرور|Change password\nكلمة المرور الحالية|Current password\nكلمة المرور الجديدة|New password\nتأكيد كلمة المرور|Confirm password\nحفظ كلمة المرور|Save password\nاستخدم ثمانية محارف على الأقل. سيتم تسجيل الخروج من الجلسات الأخرى.|Use at least eight characters. Other sessions will end.\nتم الحفظ|Saved\nتم حفظ كلمة المرور بنجاح.|Password saved.\nالأجهزة والجلسات|Devices & sessions\nإنهاء الجلسة|End session\nتسجيل الخروج من كل الأجهزة|Sign out everywhere\nهذا الجهاز|This device\nتغيير الهاتف|Change phone\nتوثيق البريد|Verify email\nتفعيل التحقق بخطوتين|Enable two-step sign-in\nإيقاف التحقق بخطوتين|Disable two-step sign-in\nالتحقق بخطوتين|Two-step sign-in\nمسح البيانات المحلية|Clear local data\nتعطيل أو حذف الحساب|Disable or delete account\nتعطيل مؤقت|Disable temporarily\nحذف نهائي|Delete permanently\nالبريد الإلكتروني|Email address\nإرسال الرمز|Send code\nتأكيد الرمز|Verify code\nتأكيد|Confirm\nتأكيد العملية؟|Confirm this action?\nخدمة البريد غير مفعّلة على الخادم.|Email service is not configured.\nنرسل رمز تحقق إلى موبايلك. إذا كان الرقم جديداً ننشئ حساب قارئ بعد التحقّق.|We send a code to your phone. A new number creates a reader account once verified.\nدخول العرض المحلي|Local demonstration\nجرّب الاستعارة ببيانات العرض على هذا الجهاز. للدخول برقمك افتح نسخة المكتبة المتصلة.|Use sample data here. Open the connected version to sign in by phone.\nعرض محلي بحساب القارئ التجريبي|Try the demo reader\nعرض محلي بحساب المكتبة التجريبي|Try the demo library\n'+
'أريد قراءته|Want to read\nأقرأ حالياً|Reading\nتمت قراءته|Finished\nالحجوزات والانتظار|Holds & wait list\nتوصيات لك|Recommended for you\nشوهد مؤخراً|Recently viewed\nالأكثر استعارة|Most borrowed\nوصل حديثاً|New arrivals\nتوصيات القراء|Reader recommendations\nعرض الكتاب|View book\nإلغاء الحجز|Cancel hold\nإلغاء الحجز؟|Cancel hold?\nرف القراءة|Shelf\nأو رف جديد|Or a new shelf\nتقدّم القراءة %|Reading progress %\nملاحظة خاصة|Private note\nالتقييم|Rating\nمراجعتي|My review\nمشاركة المراجعة والتقييم دون اسمي|Share my review and rating anonymously\nحفظ|Save\nحذف من سجل القراءة|Delete reading entry\nمتاح الآن|Available now\nالتوفر|Availability\nالسعر من|Min. price\nتطبيق|Apply\nإعادة ضبط|Reset\nمسح سجل البحث|Clear history\nمسح الباركود من صورة|Scan barcode from photo\nعن وَرَق|About Waraq\nكيف أستعير؟|How do I borrow?\nكيف أحجز؟|How do I reserve?\nدعم واقتراحات وطلب كتاب|Support, suggestions and requests\nرسائل المكتبة|Library messages\nنوع الرسالة|Topic\nالرسالة|Message\nدعم فني|Support\nطلب إضافة كتاب|Request a title\nاقتراح|Suggestion\nتقييم التطبيق|Rate the app\nإرسال|Send\nإدارة المكتبة|Manage library\nمساحة صاحب المكتبة|Library workspace\nتابع الطلبات وعدّل الكتب في نسخة العرض على هذا الجهاز.|Manage orders and books using local sample data.\nأدخل رقم الموبايل المرتبط بحساب صاحب المكتبة.|Enter the phone number of the library owner.\nالعودة إلى الرفوف|Back to shelves\nنظرة عامة|Overview\nالطلبات|Orders\nالكتب|Books\nالتقارير|Reports\nمتابعة المكتبة|Operations\nتصنيف جديد|New category\nإضافة كتاب|Add book\nتحديث البيانات|Refresh data\nتحديث|Refresh\nطلبات جديدة|New orders\nعناوين المكتبة|Titles\nنسخ متاحة|Available copies\nطلبات غير مدفوعة|Unpaid orders\nأحدث الطلبات|Recent orders\nعرض الكل|View all\nالتفاصيل|Details\nحركة الطلبات|Order activity\nطلبات الاستعارة|Loan requests\nكتب المكتبة|Catalog\nتقارير الاستعارة|Loan reports\nطلبات المكتبة|Library orders\nكل التصنيفات|All categories\nنفدت الكمية|Out of stock\nكل الحالات|All statuses\nالأحدث|Newest\nالأقدم|Oldest\nحسب العنوان|Title\nالأقل توفراً|Fewest copies\nعنوان، مؤلف، تصنيف…|Title, author, category…\nرقم الطلب أو اسم المستعير…|Order ID or borrower…\nالفهرس والمخزون|Catalog and stock\nالكتاب|Book\nالتصنيف|Category\nالكمية|Copies\nالسعر|Price\nتعديل|Edit\nتعديل الكتاب|Edit book\nعنوان الكتاب|Title\nالمؤلف|Author\nاختر التصنيف|Choose a category\nالسعر بالليرة|Price in SYP\nعدد النسخ|Copies\nالوصف|Description\nحفظ الكتاب|Save book\nحذف الكتاب|Delete book\nتأكيد الحذف|Confirm deletion\nاسم التصنيف|Category name\nإضافة التصنيف|Add category\nإدارة التصنيفات|Manage categories\nتعديل التصنيف|Edit category\nحذف التصنيف|Delete category\nطلبات التمديد|Extension requests\nاستعارات متأخرة|Overdue loans\nتسجيل الإرجاع|Record return\nمخزون منخفض|Low stock\nقبول|Approve\nرفض|Decline\nاليوم|Today\nهذا الشهر|This month\nمن|From\nإلى|To\nعرض التقرير|View report\nعدد الطلبات حسب الحالة|Orders by status\nالنسخ المرسلة والمستلمة|Sent and received copies\nلا توجد بيانات في هذه الفترة.|No activity in this period.\nلا توجد نتائج لعرضها حالياً.|No matching results.\n'+
'تعذّر الاتصال بالخادم. تحقق من الشبكة وحاول مجدداً.|Connection failed. Check your network and retry.\nتعذّر إتمام الطلب. تحقق من البيانات وأعد المحاولة.|Check the details and try again.\nتحقق من الرقم ومفتاح البلد.|Check the number and country code.\nتحقق من رقم الهاتف وكلمة المرور.|Check your phone number and password.\nرمز التحقق غير صحيح أو منتهي الصلاحية.|Incorrect or expired verification code.\nخدمة الرسائل غير مفعّلة في هذه النسخة. تواصل مع إدارة المكتبة.|SMS is unavailable. Contact the library.\nمحاولات متقاربة. انتظر قليلاً ثم أعد المحاولة.|Please wait before trying again.\nانقطع الاتصال. سنعيد المحاولة عند عودته.|Offline. We will retry when you reconnect.\nكلمتا المرور غير متطابقتين.|Passwords do not match.\nكلمة المرور الحالية غير صحيحة.|The current password is incorrect.\nالحجز لنسخة واحدة لمدة 24 ساعة. عند نفاد النسخ اختر الانتظار أو التنبيه.|A hold lasts 24 hours for one copy. Join the queue or request a notification if none are free.\nحدّد الكمية والموعد لكل كتاب. بعد التأكيد تستطيع متابعة الطلب وطلب تمديد، والمكتبة تقرّر.|Choose quantities and dates before confirming. You can track orders and request extensions for library approval.\nبدّل بين الأغلفة والكعوب والشجرة والرف الدوّار، وجرّب الإضاءة المفضلة.|Switch between covers, spines, tree and carousel. Try different lighting.\nاختر تفاصيل الكتاب لتسجيل تقدمك أو إضافة ملاحظة خاصة أو حجز نسخة.|Use book details to track progress, add notes and reserve copies.'
).split('\n').map(l=>l.split('|')));
dictionary.set(policyText,'Your phone verifies your identity and your address is used for delivery. The library sees order and contact details. Notes are private. Reviews are shared only with permission. Pay on delivery and return by the due date. Deletion retains anonymous financial records.');
for(const entry of [
  'وثّق بريدك لتفعيل استعادة كلمة المرور بالبريد.|Verify your email to enable password recovery.',
  'اختر إنشاء حساب وأدخل بياناتك أولاً.|Choose Create account and enter your details first.',
  'استخدم رقم حساب قارئ موثّق.|Enter a verified reader account ID.',
  'هذا الاستعلام خارج صلاحياتك.|You do not have permission for this query.',
  'مساعد وَرَق|Waraq assistant','صلاحيات الموظفين|Staff access','مساحة الموظف|Staff workspace',
  'هل استلمت كل كتب هذا الطلب؟|Did you receive all the books in this order?','تأكيد الاستلام|Confirm receipt','تم تأكيد الاستلام.|Receipt confirmed.',
  'كتب متأخرة ضمن طلبات الفترة|Overdue books ordered in this period','أيام التأخير|Days overdue',
  'نسيت كلمة المرور؟|Forgot password?','استعادة بالبريد|Recover by email','استعادة عبر SMS|Recover by SMS',
  'أدخل البريد الموثّق لحسابك.|Enter the verified email on your account.','تغيير البريد|Change email',
  'إذا كان البريد موثّقاً، سيصلك رمز من ستة أرقام.|If verified, this address will receive a six-digit code.',
  'اختر كلمة مرور خلال خمس دقائق.|Set a new password within five minutes.','إرسال رمز الاستعادة|Send recovery code',
  'سجّل برقمك وكلمة المرور، أو اختر إنشاء حساب للتحقق برسالة SMS.|Sign in with your phone and password or create an account and verify by SMS.',
  'فتح واجهة المستعير|Open borrower view',
  'واجهة المستعير|Borrower view',
  'العودة إلى لوحة الإدارة|Back to dashboard',
  'نسخة العرض|Demo',
  'حساب مستقل|Separate account',
  'أدخل الرمز المكوّن من خمسة أرقام.|Enter the five-digit code.',
  'أدخل عنوان التسليم.|Enter your delivery address.',
  'أزيل الكتاب من رفّك|Removed from favorites',
  'ألغي الطلب|Order cancelled',
  '★ أنجزت هدفك السنوي|★ Annual goal achieved',
  '★ أنهيت أول كتاب|★ First book finished',
  'أُضيف الكتاب إلى رفّك|Saved to favorites',
  'إنقاص الكمية|Decrease quantity',
  'زيادة الكمية|Increase quantity',
  'اختر تاريخ اليوم أو تاريخاً لاحقاً.|Choose today or a later date.',
  'اختر صورة صالحة أصغر من 8 ميغابايت.|Choose a valid image under 8 MB.',
  'اختر كلمة مختلفة عن الحالية.|Choose a different password.',
  'استخدم رقم الهاتف ووثّق بريدك أولاً.|Sign in by phone and verify your email first.',
  'التحقق من التحديثات|Check for updates',
  'التصنيفات العامة مشتركة. يمكنك تعديل تصنيفات مكتبتك فقط.|Global categories are shared. You can edit only your own categories.',
  'الكمية المطلوبة غير متاحة.|Requested quantity is unavailable.',
  'انتظر حتى يكتمل تحديث السلة.|Wait for the cart to update.',
  'انتهت الجلسة. سجّل الدخول مجدداً.|Session expired. Sign in again.',
  'تاريخ البداية بعد تاريخ النهاية.|The start date must precede the end date.',
  'تحقق من مجال السعر.|Check the price range.',
  'تسجيل الخروج من كل الأجهزة؟|Sign out of all devices?',
  'تغيير العنوان|Address changed',
  'تم الحفظ. سجّل الدخول بكلمة المرور الجديدة.|Saved. Sign in with your new password.',
  'تم النسخ|Copied',
  'تم حذف الكتاب.|Book deleted.',
  'تمت إضافة التصنيف.|Category created.',
  'تمّ حفظ الكتاب.|Book saved.',
  'تنبيه التوفر|Availability alert',
  'جارٍ إعداد التقرير…|Preparing report…',
  'جارٍ تحديث المكتبة…|Refreshing library…',
  'جرّب تصنيفاً آخر أو امسح البحث.|Choose another category or clear the search.',
  'حذف التصنيف؟|Delete category?',
  'حذف الملاحظات والمراجعة؟|Delete your notes and review?',
  'دخول ببريد موثّق مسبقاً|Use a previously verified email',
  'نسخ في المخزون|Copies on hand',
  'طلب جديد|New order',
  'عيّن كلمة مرور لإدارة حماية حسابك.|Set a password to manage account protection.',
  'كلّ الكتب|All books',
  'مسح البيانات المحلية؟|Clear local data?',
  'هذا التصنيف موجود.|This category already exists.',
  'هذا الكتاب غير متاح.|This title is unavailable.',
  'يتطلب الدخول كلمة المرور ورمز الهاتف. استخدم طريقة كلمة المرور.|Sign in using your password and then your phone code.',
  'أدخل رقم ISBN يدوياً.|Enter the ISBN manually.',
  'مسح الباركود من صورة|Read barcode from image',
  'تغيّرت السلة أو الأسعار. حدّث السلة وراجع الطلب.|Your cart or the prices changed. Review the cart again.',
  'تعذّر إرسال الرسالة. تحقق من اتصال خدمة الرسائل.|Could not send the message. Check the SMS provider.',
  'الرقم مسجّل. استخدم تسجيل الدخول.|This phone is registered. Please sign in.',
  'خدمة الرسائل غير مفعّلة في هذه النسخة.|SMS is unavailable.',
  'انتظر قبل إعادة الإرسال.|Wait before requesting another code.',
  'تغيّر التوفر. حدّث قائمة الكتب.|Availability changed. Refresh the list.',
  'ألغِ الحجز الحالي أولاً.|Cancel your current hold first.',
  'أكمل الإرجاع والدفع أولاً.|Complete your returns and payments first.',
  'الكمية أقل من عدد النسخ المحجوزة.|Stock cannot be lower than committed copies.',
  'الحساب معطّل. اختر إعادة التفعيل.|Account suspended. Select Reactivate.',
  'اختر طريقة كلمة المرور ثم أدخل رمز التحقق.|Use password sign-in, then enter your code.',
  'رابط الكتاب|Book link',
  'تخطّي|Skip',
  'تم المسح|Cleared',
  'تحديث الرفوف|Refresh shelves',
  'تحقق من الرقم المسجّل.|Check your registered phone.',
  'تحقق من رقم الموبايل.|Check your phone number.',
  'محاولات كثيرة. أعد المحاولة لاحقًا.|Too many attempts. Try later.',
  'العودة|Back',
  'الدخول|Sign in',
  'البحث|Search',
  'اختيار الألوان|Theme',
  'بحث|Search','تصفية|Filter','ترتيب|Sort','أقسام لوحة الإدارة|Dashboard sections',
  'الطلب غير متاح.|Order unavailable.'
]){const [key,value]=entry.split('|');dictionary.set(key,value);}
function tr(v){
  if(lang()!=='en')return v;
  const s=v.trim();
  if(dictionary.has(s))return v.replace(s,dictionary.get(s));
  if(!/[\u0600-\u06ff]/.test(s))return v;
  if(/^ستُقسّم الكتب/.test(s))return 'One request per library · '+(s.match(/\d+/)?.[0]||'');
  return v.split(/( · )/).map(x=>{
    if(dictionary.has(x.trim()))return x.replace(x.trim(),dictionary.get(x.trim()));
    return x.replace(/^تم تحديث الطلب #/,'Updated order #').replace(/^رقم الكتاب /,'Book #')
      .replace(/^تحديد /,'Select ').replace(/^أُضيف «(.*)» إلى السلة$/,'Added “$1” to cart')
      .replace(/^هل تريد حذف «(.*)»؟ لن يُحذف كتاب مرتبط بطلبات\.$/,'Delete “$1”? Books with orders are protected.')
      .replace(/^المتاح /,'Available ').replace(/^(\d+) من (\d+)$/,'$1 of $2').replace(/^(\d+) (?:كتب|كتاباً|كتاب)$/,'$1 books')
      .replace(/(\d+) نسخ متاحة/,'$1 available').replace(/([\d,.]+) ل\.س/,'$1 SYP').replace(/^(\d+) نتيجة/,'$1 results')
      .replace(/^تغيير الحالة إلى (.+)$/,(_,a)=>'Move to '+(dictionary.get(a)||a))
      .replace(/^الأيام المتبقية /,'Days left ').replace(/^أيام التأخير /,'Days overdue ').replace(/^متابعة الطلب /,'Continue ')
      .replace(/^الإرجاع في /,'Due ').replace(/^إرجاع /,'Due ').replace(/^الطلب #/,'Order #').replace(/^وَرَق\s*\/\s*مكتبة الاستعارة$/,'Waraq / Lending library');
  }).join('');
}
function translateTree(root){
  if(root.nodeType===3){
    if(root.parentElement?.closest('textarea,script,style,svg,.volume,#flip,blockquote'))return;
    const out=tr(root.data);if(out!==root.data)root.data=out;
  }else if(root.nodeType===1){
    for(const k of ['aria-label','placeholder','title','data-label'])if(root.hasAttribute(k)){
      const a=root.getAttribute(k),out=tr(a);if(out!==a)root.setAttribute(k,out);
    }
    for(const n of root.childNodes)translateTree(n);
  }
}
function toggleLocale(){
  const target=lang()==='en'?'ar':'en';
  localStorage.setItem('waraq-language',target);
  location.reload();
}
$('#locale').onclick=toggleLocale;
if(onDesk)$('#signin').insertAdjacentHTML('beforeend',action('loginLang',lang()==='en'?'العربية':'English','link'));
if($('#loginLang'))$('#loginLang').onclick=toggleLocale;
if(lang()==='en'){
  document.documentElement.lang='en';document.documentElement.dir='ltr';$('#locale').textContent='عربي';$('#locale').setAttribute('aria-label','العربية');
  translateTree(document.body);
  new MutationObserver(list=>{
    for(const r of list){if(r.type==='childList')r.addedNodes.forEach(translateTree);else translateTree(r.target);}
  }).observe(document.body,{subtree:true,characterData:true,childList:true,attributes:true,attributeFilter:['placeholder','aria-label','title']});
}
