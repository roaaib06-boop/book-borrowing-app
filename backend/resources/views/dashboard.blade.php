<!doctype html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="theme-color" content="#153f37">
  <title>وَرَق · إدارة المكتبة</title>
  <link rel="stylesheet" href="/dashboard.css">
  <link rel="stylesheet" href="/plus.css">
  <script defer src="/shared.js"></script>
  <script defer src="/account.js"></script>
  <script defer src="/community.js"></script>
  <script defer src="/language.js"></script>
  <script src="/dashboard.js" defer></script><script defer src="/desk-plus.js"></script>
  <script defer src="/team.js"></script>
</head>
<body>
<svg class="symbols" aria-hidden="true" xmlns="http://www.w3.org/2000/svg">
  <symbol id="brand" viewBox="0 0 32 32"><path d="M16 26C12 22 7 22 2 22V6c5 0 10 1 14 5 4-4 9-5 14-5v16c-5 0-10 0-14 4Zm0-15v15M6 3q5 0 10 4 5-4 10-4"/></symbol>
  <symbol id="home" viewBox="0 0 24 24"><rect x="3" y="3" width="7" height="7" rx="2"/><rect x="14" y="3" width="7" height="7" rx="2"/><rect x="3" y="14" width="7" height="7" rx="2"/><rect x="14" y="14" width="7" height="7" rx="2"/></symbol>
  <symbol id="books" viewBox="0 0 24 24"><path d="M3 4h5v16H3zm5 0h5v16H8zm6 1 4-1 4 15-4 1zM4 8h3m2 8h3"/></symbol>
  <symbol id="orders" viewBox="0 0 24 24"><path d="M8 5H5v16h14V5h-3M8 3h8v4H8zm0 9h8m-8 4h5"/></symbol>
  <symbol id="chart" viewBox="0 0 24 24"><path d="M3 3v18h18M8 16v-4m5 4V5m5 11V9"/></symbol>
  <symbol id="key" viewBox="0 0 24 24"><rect x="4" y="10" width="16" height="11" rx="3"/><path d="M8 10V7a4 4 0 0 1 8 0v3m-4 5v2"/></symbol>
  <symbol id="exit" viewBox="0 0 24 24"><path d="M13 4h7v16h-7m1-8H3l5-5m-5 5 5 5"/></symbol>
  <symbol id="refresh" viewBox="0 0 24 24"><path d="M20 5v6h-6m6 0a8 8 0 1 0-2 7"/></symbol>
  <symbol id="plus" viewBox="0 0 24 24"><path d="M12 5v14M5 12h14"/></symbol>
</svg>
<main id="login">
  <div class="art"><div><strong>وَرَق</strong><p>مساحة صاحب المكتبة</p></div></div>
  <form id="signin" class="stack">
    <div class="brand"><svg><use href="#brand"/></svg> وَرَق</div>
    @if(config('app.showcase'))
      <div><h1>إدارة المكتبة</h1><p>تابع الطلبات وعدّل الكتب في نسخة العرض على هذا الجهاز.</p></div>
      <button type="button" id="showcaseOwner">عرض محلي بحساب المكتبة التجريبي</button>
    @else
    <div><h1>إدارة المكتبة</h1><p id="intro">أدخل رقم الموبايل المرتبط بحساب صاحب المكتبة.</p></div>
    <label>رقم الموبايل<input name="phone" type="tel" dir="ltr" required maxlength="32" autocomplete="tel" placeholder="+963 9•• ••• •••"></label>
    <label id="codeBox" hidden>رمز التحقّق<input name="code" inputmode="numeric" dir="ltr" autocomplete="one-time-code" maxlength="5"></label>
    <button id="submitLogin">إرسال رمز الدخول</button>
    <div class="row" id="retries" hidden><button type="button" class="light" id="resend">إعادة الإرسال</button><button type="button" class="link" id="editPhone">تغيير الرقم</button></div>
    @endif
    <span id="loginError" class="error" role="alert"></span>
    <button type="button" class="light reader-switch" data-open-reader aria-haspopup="dialog"><svg aria-hidden="true"><use href="#brand"/></svg>فتح واجهة المستعير</button>
  </form>
</main>
<div id="workspace" hidden>
  <aside>
    <div class="brand"><svg><use href="#brand"/></svg> وَرَق</div>
    <nav aria-label="أقسام لوحة الإدارة">
      <button data-tab="overview"><svg><use href="#home"/></svg>نظرة عامة</button>
      <button data-tab="orders"><svg><use href="#orders"/></svg>الطلبات <span id="badge" hidden></span></button>
      <button data-tab="books"><svg><use href="#books"/></svg>الكتب</button>
      <button data-tab="reports"><svg><use href="#chart"/></svg>التقارير</button>
    <button id="assistant">مساعد وَرَق</button><button id="manageTeam">صلاحيات الموظفين</button><button id="operations">متابعة المكتبة</button><button id="alerts">التنبيهات</button></nav>
    <div class="account">
      <strong id="user"></strong>
      <button id="ownerAccount">الملف الشخصي</button><button id="locale">EN</button><button id="change"><svg><use href="#key"/></svg>تغيير كلمة المرور</button>
      <button id="logout"><svg><use href="#exit"/></svg>تسجيل الخروج</button>
    </div>
  </aside>
  <main class="content">
    <header>
      <div><small id="today"></small><h1 id="page"></h1></div>
      <div class="row">
      <button id="openReader" type="button" data-open-reader aria-haspopup="dialog"><svg aria-hidden="true"><use href="#brand"/></svg>فتح واجهة المستعير</button>
      <button id="refreshData" class="light" aria-label="تحديث البيانات" title="تحديث"><svg><use href="#refresh"/></svg></button>
      <button id="newCategory" class="light">تصنيف جديد</button>
      <button id="newBook"><svg><use href="#plus"/></svg>إضافة كتاب</button></div>
    </header>
    <p id="notice" role="status"></p>
    <div id="metrics"></div>
    <div class="filters row" hidden>
      <input type="search" id="search" aria-label="بحث">
      <label><select id="filter" aria-label="تصفية"></select></label>
      <label><select id="sort" aria-label="ترتيب"></select></label>
    </div>
    <form id="dates" class="row" hidden><label>من<input name="from" type="date" required></label><label>إلى<input name="to" type="date" required></label><button>عرض التقرير</button><button class="light" type="button" id="daily">اليوم</button><button class="light" type="button" id="monthly">هذا الشهر</button><button type="button" id="export" disabled>تصدير CSV</button></form>
    <div id="data"></div>
  </main>
</div>
<dialog id="modal" aria-labelledby="modalHeading">
  <header><h2 id="modalHeading"></h2><button class="light" id="close" aria-label="إغلاق" type="button">×</button></header>
  <div id="body"></div><p class="error" role="alert" id="modalError"></p>
</dialog>
<dialog id="readerSpace" aria-labelledby="readerHeading">
  <div class="reader-strip">
    <strong id="readerHeading"><svg aria-hidden="true"><use href="#brand"/></svg>واجهة المستعير</strong>
    @if(config('app.showcase'))
      <span class="demo-mark">نسخة العرض</span>
    @else
      <span>حساب مستقل</span>
    @endif
    <button type="button" id="backToDesk" autofocus><svg aria-hidden="true" viewBox="0 0 24 24"><path d="M4 12h16m-7-7 7 7-7 7"/></svg>العودة إلى لوحة الإدارة</button>
  </div>
  <div id="readerMount"></div>
</dialog>
</body></html>
