<!doctype html>
<html lang="ar" dir="rtl" data-tone="night">
<head>
  <meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
  <title>وَرَق · مكتبة الاستعارة</title>
  <link rel="stylesheet" href="/dashboard.css">
  <link rel="stylesheet" href="/shelf.css">
  <link rel="stylesheet" href="/plus.css">
  <script defer src="/shared.js"></script>
  <script defer src="/account.js"></script>
  <script defer src="/community.js"></script>
  <script defer src="/language.js"></script><script defer src="/covers.js"></script><script defer src="/shelf.js"></script><script defer src="/reader-plus.js"></script>
  <script defer src="/team.js"></script>
</head>
<body class="reader" data-showcase="{{ config('app.showcase') ? 1 : 0 }}">
<svg class="symbols" aria-hidden="true" xmlns="http://www.w3.org/2000/svg">
  <symbol id="brand" viewBox="0 0 32 32"><path d="M16 26C12 22 7 22 2 22V6c5 0 10 1 14 5 4-4 9-5 14-5v16c-5 0-10 0-14 4Zm0-15v15M6 3q5 0 10 4 5-4 10-4"/></symbol>
  <symbol id="cart" viewBox="0 0 24 24"><path d="M3 8h18l1 13H2zm5 2V7a4 4 0 0 1 8 0v3"/></symbol>
  <symbol id="heart" viewBox="0 0 24 24"><path d="M12 21S2 15 2 8a5.5 5.5 0 0 1 10-3 5.5 5.5 0 0 1 10 3c0 7-10 13-10 13Z"/></symbol>
  <symbol id="find" viewBox="0 0 24 24"><circle cx="10" cy="10" r="7"/><path d="m15 15 6 6"/></symbol>
  <symbol id="profile" viewBox="0 0 24 24"><circle cx="12" cy="7" r="4"/><path d="M3 21a9 8 0 0 1 18 0"/></symbol>
  <symbol id="bell" viewBox="0 0 24 24"><path d="M4 17h16l-2-4V9a6 6 0 0 0-12 0v4zM10 21h4M12 2v1"/></symbol>
  <symbol id="front" viewBox="0 0 24 24"><rect x="3" y="4" width="8" height="16" rx="1"/><rect x="14" y="4" width="7" height="16" rx="1"/></symbol>
  <symbol id="edges" viewBox="0 0 24 24"><path d="M3 4v16m5-16v16m5-16v16m3-16 5 16"/></symbol>
  <symbol id="tree" viewBox="0 0 24 24"><path d="M12 3v18m-8 0h16M4 4l8 6 8-6M4 11l8 6 8-6"/></symbol>
  <symbol id="turn" viewBox="0 0 24 24"><path d="M3 7l9-4 9 4v9l-9 5-9-5zm0 0 9 5 9-5m-9 5v9"/></symbol>
  <symbol id="arrow-next" viewBox="0 0 24 24"><path d="m15 5-7 7 7 7"/></symbol>
  <symbol id="arrow-prev" viewBox="0 0 24 24"><path d="m9 5 7 7-7 7"/></symbol>
</svg>
<header class="top">
  <a class="brand" href="/"><svg><use href="#brand"/></svg> وَرَق</a>
  <nav aria-label="المكتبة">
    <button id="browse" aria-pressed="true">استكشاف</button>
    <button id="favorites">رفّي</button>
    <button id="reading">مساحة القراءة</button> <button id="orders">طلباتي</button>
  </nav>
  <div class="row tools">
    <button id="locale" lang="en" aria-label="English">EN</button> <button id="account"><svg><use href="#profile"/></svg><span>تسجيل الدخول</span></button>
    <button id="alerts" aria-label="التنبيهات" title="التنبيهات"><svg><use href="#bell"/></svg></button>
    <button id="bag"><svg><use href="#cart"/></svg>السلة <b id="count">0</b></button>
  </div>
</header>
<main class="room">
  <div class="titlebar">
    <div><h1 id="heading">رفوف المكتبة</h1><span id="summary" aria-live="polite"></span></div>
    <label class="finder"><svg><use href="#find"/></svg><input type="search" id="search" list="suggest" maxlength="150" placeholder="ابحث عن كتاب، مؤلّف أو تصنيف" aria-label="البحث في المكتبة"></label>
    <datalist id="suggest"></datalist>
    <div class="tone row"  aria-label="إضاءة المكتبة">
      <button data-tone="night" title="ليل دافئ" aria-label="ليل دافئ"></button>
      <button data-tone="sage" title="أخضر هادئ" aria-label="أخضر هادئ"></button>
      <button data-tone="rose" title="وردي" aria-label="وردي"></button>
    </div>
  </div>
  <div class="smartbar"><button id="refine">تصفية و ISBN</button><button id="help">مساعدة</button><div id="genres"  aria-label="التصنيفات"></div></div>
  <div class="desk">
    <div class="shelf-area">
      <div class="shelf-tools row">
        <div class="row views">
          <button data-mode="front"><svg><use href="#front"/></svg>أغلفة</button>
          <button data-mode="edges"><svg><use href="#edges"/></svg>كعوب</button>
          <button data-mode="tree"><svg><use href="#tree"/></svg>شجرة</button>
          <button data-mode="turn"><svg><use href="#turn"/></svg>دوّار</button>
        </div>
        <div class="row pager"><button id="prev" aria-label="السابق"><svg><use href="#arrow-prev"/></svg></button><span id="page"></span><button id="next" aria-label="التالي"><svg><use href="#arrow-next"/></svg></button></div>
      </div>
      <div class="case" id="shelves" aria-label="رفوف الكتب" aria-busy="true"><p>جارٍ ترتيب الرفوف…</p></div>
    </div>
    <section class="detail" id="detail" aria-label="تفاصيل الكتاب"></section>
  </div>
  <footer><span>وَرَق &nbsp; / &nbsp; مكتبة الاستعارة</span><a href="/dashboard">لوحة صاحب المكتبة ↖</a></footer>
</main>
<dialog id="modal" aria-labelledby="modalHeading"><header><h2 id="modalHeading"></h2><button class="light" id="close" type="button" aria-label="إغلاق">×</button></header><div id="body"></div><p class="error" role="alert" id="modalError"></p></dialog>
<div id="toast" role="status" hidden></div>
</body></html>
