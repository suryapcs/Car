# CarHub — 3-Role Car Rental App (PHP + MySQL + Flutter)

## Overview

A full-stack car rental platform with **3 distinct roles**: Super Admin, Admin (Car Owner/Vendor), and User (Renter). The backend is PHP + MySQL served via WAMP, and the frontend is a Flutter mobile app.

---

## Architecture

```
c:\wamp64\www\Car\
├── carhub_server/          ← PHP REST API backend
│   ├── config/
│   │   └── db.php          ← DB connection
│   ├── auth/               ← Login, register, JWT
│   ├── superadmin/         ← Super admin endpoints
│   ├── admin/              ← Car owner/vendor endpoints
│   ├── user/               ← User/renter endpoints
│   ├── uploads/            ← Car images, ID proofs
│   └── index.php           ← Health check
│
└── carhub/lib/             ← Flutter frontend
    ├── config/
    │   └── api_config.dart
    ├── models/
    ├── services/
    ├── screens/
    │   ├── auth/
    │   ├── superadmin/
    │   ├── admin/
    │   └── user/
    ├── widgets/
    └── main.dart
```

---

## Database Schema (`carhub_db`)

### Tables

| Table | Purpose |
|-------|---------|
| `users` | All users (role: superadmin / admin / user) |
| `admin_profiles` | Extra details for car owners/vendors |
| `cars` | Car listings |
| `car_images` | Multiple images per car |
| `bookings` | Booking records |
| `payments` | Payment records |
| `commissions` | Commission settings |
| `reviews` | Car/admin reviews by users |
| `disputes` | Dispute tickets |
| `notifications` | Push/in-app notifications |

### Key Fields

**`users`**: id, name, email, phone, password_hash, role (`superadmin`/`admin`/`user`), status (`active`/`blocked`/`pending`), profile_pic, id_proof, created_at

**`admin_profiles`**: id, user_id, business_name, address, approval_status (`pending`/`approved`/`rejected`), rejection_reason

**`cars`**: id, admin_id, name, brand, model_year, fuel_type (`petrol`/`diesel`/`electric`/`hybrid`), transmission (`manual`/`automatic`), seats, price_per_day, km_limit, extra_km_charge, location, status (`available`/`booked`/`unavailable`), is_active

**`car_images`**: id, car_id, image_path, is_primary

**`bookings`**: id, car_id, user_id, admin_id, start_date, end_date, total_days, total_amount, commission_amount, admin_earning, status (`pending`/`confirmed`/`rejected`/`delivered`/`returned`/`cancelled`), notes

**`commissions`**: id, rate (5 or 10), set_by (superadmin id), created_at

**`reviews`**: id, booking_id, user_id, car_id, admin_id, rating, comment, created_at

**`disputes`**: id, booking_id, raised_by, description, status (`open`/`resolved`), resolution

---

## PHP Backend Endpoints

### Auth (`/auth/`)
- `POST /auth/register.php` — Register user or admin
- `POST /auth/login.php` — Login all roles, returns JWT + role
- `POST /auth/logout.php` — Invalidate token

### Super Admin (`/superadmin/`)
- `GET /superadmin/dashboard.php` — Earnings, bookings, users overview
- `GET/PUT /superadmin/admins.php` — List, approve, reject, block admins
- `GET/PUT /superadmin/users.php` — List, block users
- `GET /superadmin/all_cars.php` — View all cars
- `GET /superadmin/all_bookings.php` — View all bookings
- `GET/POST /superadmin/commission.php` — Get/set commission rate
- `GET /superadmin/disputes.php` — List disputes
- `PUT /superadmin/resolve_dispute.php` — Resolve a dispute

### Admin (`/admin/`)
- `GET /admin/dashboard.php` — Earnings, car count, booking stats
- `CRUD /admin/cars.php` — Add/edit/delete/list cars
- `POST /admin/upload_image.php` — Upload car images
- `GET/PUT /admin/bookings.php` — View, confirm, reject, mark delivered/returned
- `GET /admin/earnings.php` — Earnings report

### User (`/user/`)
- `GET /user/search_cars.php` — Search with filters (location, price, dates)
- `POST /user/book_car.php` — Create booking
- `POST /user/upload_id.php` — Upload ID proof
- `GET /user/my_bookings.php` — Track booking history
- `POST /user/review.php` — Submit review
- `POST /user/dispute.php` — Raise dispute
- `GET /user/profile.php` — View/edit profile

---

## Flutter App Screens

### Auth Screens
- Splash / Onboarding
- Login (unified — detects role from API)
- Register User
- Register Admin (Vendor)

### Super Admin Screens
- Dashboard (earnings chart, stats)
- Admin Approvals (list with approve/reject)
- All Cars View
- All Bookings View
- Commission Settings
- Disputes Manager
- Block User / Admin

### Admin Screens
- Dashboard (earnings, active cars, pending bookings)
- My Cars (list + add/edit/delete)
- Add Car Form (all fields + image upload)
- Bookings Manager (accept/reject, delivered/returned)
- Earnings Screen

### User Screens
- Home / Car Search (search bar + filters)
- Car Listing Results
- Car Detail Page (images, specs, reviews)
- Booking Form (date picker, summary)
- Upload ID Proof
- My Bookings (status tracking)
- Write Review
- Raise Dispute
- Profile

---

## Flutter Packages

```yaml
dependencies:
  http: ^1.2.0
  shared_preferences: ^2.2.3
  image_picker: ^1.1.2
  file_picker: ^8.1.2
  flutter_secure_storage: ^9.2.2
  intl: ^0.19.0
  cached_network_image: ^3.3.1
  fl_chart: ^0.69.0
  flutter_rating_bar: ^4.0.1
  table_calendar: ^3.1.2
  dio: ^5.7.0
  google_fonts: ^6.2.1
  lottie: ^3.1.2
  shimmer: ^3.0.0
  permission_handler: ^11.3.1
```

---

## Open Questions

> [!IMPORTANT]
> **Payment Method**: The spec says "Payment" for users. Should this be:
> - **Simulated/Cash** (no gateway, just mark as paid)?
> - **Razorpay / Stripe integration** (real payment gateway)?
>
> For now the plan assumes **simulated/COD** (Cash on Delivery / in-app mark as paid). Please confirm if you need a real gateway.

> [!IMPORTANT]
> **Admin Registration Flow**: Should new Admins (vendors):
> - Self-register via the app and wait for Super Admin approval? ✅ (planned)
> - Or be created only by the Super Admin?

> [!NOTE]
> **Notifications**: In-app notification table is planned. Push notifications (FCM) can be added in a future iteration.

---

## Execution Order

1. **Database SQL file** — create all tables, seed superadmin account
2. **PHP Backend** — config, auth, then each role's APIs
3. **Flutter `pubspec.yaml`** — add all dependencies
4. **Flutter app** — models → services → screens → main routing

---

## Verification Plan

- Import SQL into WAMP phpMyAdmin — confirm all tables created
- Test each API endpoint via browser / Postman
- Run Flutter app on emulator / physical device
- Verify role-based routing (superadmin → admin panel, etc.)
- Test full booking flow: User books → Admin confirms → Admin marks delivered → Review submitted
