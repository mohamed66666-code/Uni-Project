# دليل المشروع – University Services App

> آخر تحديث: 22 ديسمبر 2026 • Flutter + FastAPI + SQL Server

---

## 1. محتاج إيه بالظبط علشان المشروع يشتغل؟

### البرامج على اللابتوب اللي هتعرض عليه
| البرنامج | ليه | اتأكد إزاي |
|---|---|---|
| SQL Server Express + SSMS | الداتابيز `univ_dbs` | افتح SSMS واعمل Connect على `localhost\SQLEXPRESS` |
| ODBC Driver 17 أو 18 for SQL Server | علشان Python يكلم SQL Server | موجود عندك الاتنين |
| Python 3 + المكتبات | الـ API | `pip install -r backend/requirements.txt` |
| Flutter SDK + Android Studio أو Chrome | التطبيق | `flutter doctor` |

### الملفات اللي هتسلمها (فولدر المشروع كله)
```
Uni-Project-main/
├── lib/                 ← كود التطبيق (Flutter)
├── android/ ios/ web/ windows/ …   ← ملفات المنصات (متتلمسش)
├── assets/              ← الأيقونة وشاشة البداية
├── pubspec.yaml         ← المكتبات (فيها http)
├── backend/
│   ├── main.py          ← الـ API كله
│   ├── requirements.txt
│   └── run_api.bat      ← دبل كليك يشغّل الـ API
├── database/
│   └── 01_users_passwords_and_demo_data.sql   ← الباسوردات والداتا التجريبية
├── IMG_7227.jpeg        ← صورة الـ ERD
├── DOC/                 ← المتطلبات والفكرة
└── PROJECT_GUIDE.md     ← الملف ده
```
وكمان **سكريبت إنشاء الداتابيز بتاع صاحبك** (اللي بيعمل `CREATE DATABASE univ_dbs` والجداول والـ triggers).
لو بتسلم على جهاز تاني، شغّله الأول وبعده `01_users_passwords_and_demo_data.sql`.

### ملفات ممكن تمسحها
`main_api_univ.ipynb` و `flutter_api_sql.ipynb` (نسخ قديمة بايظة، اتعمل بدالها `backend/main.py` و `lib/services/api_service.dart`)
و `pubspec.yaml.bak` و `flutter_01.png` (فاضي).

---

## 2. التشغيل يوم العرض (بالترتيب)

**1) الداتابيز:** SSMS ← Connect على `localhost\SQLEXPRESS`. الداتابيز جاهزة، والسكريبت اتشغل خلاص.

**2) الـ API:** دبل كليك على `backend\run_api.bat`، أو:
```powershell
cd backend
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```
افتح http://localhost:8000 ، المفروض يظهر `"status":"ok"` و `"database":"univ_dbs"`.

**3) التطبيق:**
Flutter متسطب على اللابتوب ده في `C:\Users\User\OneDrive\Desktop\My computer\flutter` بس مش على الـ PATH،
فالأسهل تشغّله من VS Code (F5)، أو اكتب المسار كامل:
```powershell
cd "C:\Users\User\OneDrive\Music\ugit\Uni-Project-main\Uni-Project-main"
& "C:\Users\User\OneDrive\Desktop\My computer\flutter\bin\flutter.bat" run -d chrome
```
(اتجرب يوم 22/12: `flutter analyze` من غير أي error، و`flutter build web` نجح، والدخول والرحلات والمصروفات والمطعم والأخبار والحضور كلها بتقرا من الداتابيز.)
| بتشغّل على | الـ API بيتوصل تلقائي على |
|---|---|
| Android Emulator | `http://10.0.2.2:8000` |
| Chrome / Windows | `http://localhost:8000` |
| موبايل حقيقي | `flutter run --dart-define=API_URL=http://<IP اللابتوب>:8000` (نفس الواي فاي + اسمح للبورت 8000 في الـ Firewall) |

> لو التطبيق مش لاقي السيرفر، كل شاشة بتعرض شريط برتقالي «تعذر الاتصال بالسيرفر» وبتعرض داتا تجريبية، فالعرض مش هيقف.

---

## 3. الحسابات (الباسورد لكلهم `123456`)

| الإيميل | الدور | هتستخدمه في |
|---|---|---|
| `mohamed.aal@stu.dmu.edu.eg` | طالب | زرار «تعبئة حساب تجريبي» بيكتبه |
| `ahmed.h@uni.edu` | دكتور | فتح محاضرة وتوليد QR |
| `sara.m@uni.edu` | طالبة | تجربة «مش مسجلة في المادة» |
| `admin@uni.edu` | أدمن | إضافة إعلان من `/docs` |

---

## 4. إيه اللي مربوط بالداتابيز دلوقتي

| الشاشة | مربوطة؟ | بتعمل إيه |
|---|---|---|
| تسجيل الدخول | ✅ | الإيميل والباسورد من جدول `users` (SHA-256) |
| الرئيسية والبروفايل | ✅ | الاسم والكلية والقسم والمستوى من الداتابيز، و«المحاضرة القادمة» من الجدول |
| الأخبار | ✅ | `announcements`: إعلانات الجامعة وكلية الطالب، والمثبّت بيظهر الأول، وفيه فلتر |
| الرحلات | ✅ | `trips` + المقاعد المتبقية، والحجز بيتسجل في `trip_bookings`، والزرار بيبقى «محجوز ✓» |
| المطعم | ✅ | المنيو من `menu_items`، والطلب بكمية بيتسجل في `orders`، وبيرجع كود استلام |
| المصروفات | ✅ | `v_fee_status` (مدفوع / جزئي / متأخر / مستحق)، والسداد بيتسجل في `payments` برقم عملية |
| الحضور (طالب) | ✅ | المواد ونسبة الحضور من `v_student_attendance`، والمسح بيتسجل في `attendance` |
| الحضور (دكتور) | ✅ | مواده من `classes`، وفتح المحاضرة بيعمل صف في `lecture_sessions` بـ QR حقيقي، وقائمة الحاضرين بتتحدث كل 5 ثواني |
| الجدول الدراسي | ✅ | من `lecture_sessions` |
| الدرجات، المكتبة، الامتحانات، الشكاوى، الإشعارات، المحفظة | ❌ داتا تجريبية | مفيش لها جداول في الداتابيز ← Future Work |

---

## 5. سيناريو العرض الحي (حوالي 7 دقايق)

قبل ما تبدأ: SSMS مفتوح على `univ_dbs`، والـ API شغال، والتطبيق مفتوح على شاشة الدخول.

| # | اعمل | قول | اثبت في SSMS |
|---|---|---|---|
| 1 | افتح http://localhost:8000/docs | «ده الـ API، فيه 38 endpoint موثقين تلقائي» | — |
| 2 | ادخل بباسورد غلط، وبعدين بـ `123456` | «الباسورد متخزن مشفر» | `SELECT email, password_hash FROM users` |
| 3 | الأخبار | «الإعلانات جاية من الداتابيز» | `SELECT title FROM announcements` |
| 4 | الرحلات ← احجز «Luxor & Aswan Trip» | «المقاعد قلت من 40 لـ 39، ولو حجزت تاني هيرفض» | `SELECT * FROM v_trip_availability` |
| 5 | المطعم ← Koshary × 2 | «اتسجل الطلب، والإجمالي اتحسب بـ Trigger» | `SELECT * FROM orders ORDER BY order_id DESC` |
| 6 | المصروفات ← سدد «رسوم المعامل» | «الحالة اتحولت لمدفوع برقم عملية» | `SELECT * FROM v_fee_status` |
| 7 | اعمل Logout وادخل بـ `ahmed.h@uni.edu` ← الحضور ← بوابة المحاضر ← اختار مادة ← إنشاء QR | «اتعمل صف في lecture_sessions برمز صالح لـ 10 دقايق» | `SELECT TOP 1 * FROM lecture_sessions ORDER BY session_id DESC` |
| 8 | Logout وادخل بالطالب ← الحضور ← امسح ← «مسح رمز محاضرة فورياً» | «الحضور اتسجل والنسبة زادت» | `SELECT * FROM attendance` |
| 9 | (اختياري) جرب نفس الكود تاني | «مينفعش يسجل مرتين» | — |

> لو اللجنة سألت «لو الكود اتبعت لحد برا القاعة؟»: الكود بينتهي بعد المدة اللي الدكتور حددها، ولازم الطالب يكون مسجل في المادة.
> كود تجريبي صالح لحد 15/1/2027: `11111111` (مادة Database Systems).

---

## 6. البريزنتيشن

اتعمل artifact اسمه «University Services App – عرض المشروع» فيه 13 سلايد بالعربي، وكل سلايد فيها ملاحظات للمتحدث (Speaker notes):
الغلاف ← المشكلة ← الحل ← الخدمات ← المعمارية ← الداتابيز (ERD) ← رحلة الحضور بالـ QR ← الأمان ← الـ API ← العرض الحي ← المتطلبات ← الخطوات القادمة ← شكراً.
من Share › Export تقدر تنزله PowerPoint أو PDF.

**تقسيم مقترح للكلام بين الفريق:**
- الأول: السلايدات 1–4 (الفكرة والخدمات)
- التاني: السلايدات 5–9 (الجزء التقني)
- التالت: السلايدات 10–13 (العرض الحي والنتائج)

---

## 7. الـ Endpoints

| الخدمة | Method + Path |
|---|---|
| حالة السيرفر | `GET /` |
| الحسابات | `POST /login` و `POST /register` و `POST /change-password` و `GET /users/{id}` |
| الدراسة | `GET /students/{id}/classes` و `GET /professors/{id}/classes` و `GET /users/{id}/schedule` |
| الحضور | `POST /lecture-sessions` و `POST /attendance/scan` (يقبل الرمز كامل أو أول 8 حروف) و `GET /students/{id}/attendance` و `GET /sessions/{id}/attendance` |
| الإعلانات | `GET /announcements?faculty_id=` و `POST /announcements` و `DELETE /announcements/{id}?user_id=` |
| المطعم | `GET /restaurants` و `GET /restaurants/{id}/menu` و `POST /orders` و `GET /orders/{id}` و `GET /students/{id}/orders` |
| الرحلات | `GET /trips` و `POST /trips` و `POST /trips/{id}/book` و `GET /students/{id}/bookings` و `POST /bookings/{id}/cancel` و `GET /trips/{id}/bookings` |
| المصروفات | `GET /students/{id}/fees` و `POST /payments` و `GET /students/{id}/payments` |

---

## 8. لو حصلت مشكلة

| المشكلة | الحل |
|---|---|
| `uvicorn` مش معروف | `python -m uvicorn main:app --port 8000` |
| الـ API بيقول `Login failed` أو `Cannot open database` | اسم السيرفر مختلف: `$env:DB_SERVER="localhost"` قبل التشغيل |
| التطبيق بيقول «تعذر الاتصال بالسيرفر» | الـ API مش شغال، أو الموبايل مش على نفس الشبكة، أو الـ Firewall |
| «البريد أو كلمة المرور غير صحيحة» | شغّل سكريبت `01_users_passwords_and_demo_data.sql` |
| الحجز بيقول «حجزت الرحلة من قبل» | ده صح، لأن كل طالب يحجز مرة واحدة. جرب رحلة تانية أو امسح الحجز من SSMS |

---

## 9. نقاط ضعف تقولها لو اتسألت (Future Work)
- مفيش JWT token، فأي حد يعرف `student_id` يقدر ينادي الـ API.
- الباسورد SHA-256 من غير salt، والأحسن bcrypt.
- الشغل كله `http` مش `https`، و`CORS` مفتوح.
- إدارة الأدمن موجودة في الـ API بس، من غير شاشة.
- مسح الـ QR بيتعمل بالزرار أو بكتابة الكود، مش بكاميرا حقيقية.
