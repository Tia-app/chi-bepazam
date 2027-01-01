# چی بپزم؟ 🍲

دستیار آشپزی فارسی برای پیدا کردن غذا با مواد موجود در خانه. این مخزن دو خروجی مستقل دارد: وب‌اپ راست‌به‌چپ و اپ اندروید بومی که با Flutter و Dart پیاده‌سازی شده است.

## امکانات

- جست‌وجو و انتخاب مواد غذایی از چهار گروه
- پیشنهاد غذاهایی که مواد لازمشان موجود است و گزینه‌هایی که فقط یک ماده کم دارند
- ۱۲۹ دستور خانگی ایرانی با مراحل پخت و زمان آماده‌سازی
- رابط سه‌بعدی در وب‌اپ با Three.js، عمق CSS و کارت‌های تعاملی
- اپ اندروید بومی Flutter با ویجت‌های Dart و کنترل‌های لمسی واقعی
- دفتر آشپزی شخصی شامل علاقه‌مندی‌ها، لیست خرید و برنامه‌ریزی هفتگی
- ذخیرهٔ محلی انتخاب‌ها و ابزارهای آشپزی
- نصب به شکل PWA و دسترسی آفلاین به امکانات اصلی پس از بارگیری نخست

## اجرای وب و بررسی کد

نیازمندی: Node.js نسخهٔ ۲۴ یا بالاتر.

```bash
npm install
npm run verify
npm run build
```

خروجی استاتیک وب در پوشهٔ `dist/` ساخته می‌شود.

## آزمایش رابط موبایل

تست‌های مرورگر با Playwright و Chromium اجرا می‌شوند و اندازهٔ صفحه را روی نمای موبایل شبیه‌سازی می‌کنند.

```bash
npx playwright install chromium
npm run test:e2e
```

تست‌ها راست‌چین بودن صفحه، نبود اسکرول افقی ناخواسته، انتخاب مواد، پیشنهاد غذا، ذخیره در علاقه‌مندی‌ها، برنامهٔ هفتگی و لیست خرید را بررسی می‌کنند. تصویر صفحهٔ موبایل و گزارش تست در `test-results/` و `playwright-report/` قرار می‌گیرند.

## برنامهٔ اندروید بومی (Flutter)

شناسهٔ برنامه: `com.tia.chibepazam`

اپ اندروید در مسیر `flutter_app/` با Dart و Flutter ساخته شده است. رابط انتخاب مواد، پیشنهاد ۱۲۹ دستور، مراحل پخت، علاقه‌مندی‌ها، لیست خرید و برنامهٔ هفتگی با ویجت‌ها و منطق بومی Flutter اجرا می‌شوند. APK هیچ WebView یا صفحهٔ HTML را بارگذاری نمی‌کند. نسخهٔ وب مستقل باقی می‌ماند.

برای اجرای تست و تحلیل کد:

```bash
cd flutter_app
flutter create --project-name chibepazam --org com.tia --platforms android --no-pub .
flutter pub get
flutter analyze
flutter test
flutter run
```

برای ساخت APK واقعی Flutter:

```bash
cd flutter_app
flutter build apk --release
```

Workflow با نام **Flutter Android APK** پس از هر push به `main`، کد Dart را تحلیل و تست می‌کند و APK بومی اندروید می‌سازد. فایل خروجی در Artifact با نام `chi-bepazam-flutter-android-debug` قرار می‌گیرد.

## انتشار نسخهٔ امضاشدهٔ اندروید

Workflow با نام **Flutter Android Release** فایل AAB بومی Flutter و امضاشده برای انتشار تولید می‌کند. پیش از اجرای آن، این چهار مقدار را در مسیر زیر به‌عنوان GitHub Actions Secrets اضافه کنید:

`Settings → Secrets and variables → Actions`

- `ANDROID_KEYSTORE_BASE64`: محتوای فایل keystore به‌شکل Base64
- `ANDROID_KEYSTORE_PASSWORD`: رمز keystore
- `ANDROID_KEY_ALIAS`: نام alias کلید
- `ANDROID_KEY_PASSWORD`: رمز کلید

فایل keystore را در مخزن قرار ندهید و یک نسخهٔ پشتیبان آفلاین امن از آن نگه دارید. Workflow را می‌توان از بخش Actions به‌صورت دستی اجرا کرد؛ با push کردن تگ نسخه مانند `v2.1.0` نیز AAB امضاشده ساخته و به GitHub Release همان تگ پیوست می‌شود.

## انتشار وب

Workflow با نام **Deploy website to GitHub Pages** ابتدا خروجی وب را می‌سازد و Artifact مستقل `chi-bepazam-web` را بارگذاری می‌کند. سپس تلاش می‌کند در صورت داشتن مجوز، GitHub Pages را برای مخزن فعال و سایت را منتشر کند.

اگر Pages برای این مخزن فعال نشد، در تنظیمات مخزن به مسیر زیر بروید و منبع انتشار را روی GitHub Actions قرار دهید:

`Settings → Pages → Build and deployment → Source: GitHub Actions`

بعد از فعال شدن Pages، اجرای بعدی Workflow نسخهٔ وب را منتشر می‌کند. تا زمانی که Pages فعال نشده باشد، Artifact وب همچنان قابل دریافت است.

## GitHub Actions

| Workflow | وظیفه |
|---|---|
| `CI` | بررسی ساختار، ساخت خروجی و تست واقعی موبایل |
| `Flutter Android APK` | تحلیل Dart، تست Flutter و ساخت APK بومی |
| `Flutter Android Release` | ساخت AAB بومی Flutter و انتشار نسخه‌های تگ‌دار |
| `Deploy website to GitHub Pages` | ساخت خروجی وب و انتشار Pages در صورت فعال بودن |

شاخهٔ فعال و اصلی پروژه `main` است.

## حریم خصوصی

انتخاب مواد، علاقه‌مندی‌ها، لیست خرید و برنامهٔ غذایی در حافظهٔ محلی همان دستگاه ذخیره می‌شوند. امکانات اصلی پیشنهاد غذا به حساب کاربری یا سرویس پولی نیاز ندارند.
