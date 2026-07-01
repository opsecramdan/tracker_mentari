# 📚 Tracker Mentari UNPAM

Aplikasi Android & Web untuk membantu mahasiswa **Universitas Pamulang (UNPAM)** 
melacak dan mengelola aktivitas e-learning **Mentari UNPAM** secara manual, 
dilengkapi dengan layanan **JOLE (Joki E-Learning)** untuk kondisi darurat.

---

## 📱 Preview

| Login | Dashboard | Pertemuan |
|-------|-----------|-----------|
| Google & Email Auth | Progress tracking | Checklist aktivitas |

---

## ✨ Fitur Utama

### 👤 Autentikasi
- Login dengan **Google Sign-In**
- Login & Register dengan **Email & Password**
- Registrasi dengan informasi **Semester**
- **Forgot Password** via email
- Proteksi **Anti-XSS** pada input form
- **Disable/Block** user oleh admin

### 🏠 Dashboard
- Greeting otomatis (Pagi/Siang/Sore/Malam)
- Tanggal & hari berjalan
- Summary jumlah mata kuliah & pertemuan belum selesai
- Progress bar per mata kuliah
- **Deadline Alert** — pertemuan yang mendekati deadline (≤ 3 hari)
- **Reminder Banner** — notifikasi in-app aktivitas belum selesai
- Ikon notifikasi dengan badge unread counter

### 📖 Manajemen Mata Kuliah
- **CRUD** mata kuliah (tambah, edit, hapus)
- Pilih warna label per mata kuliah
- Pilih jumlah SKS (2 atau 3 SKS)
- **Pilih dari daftar admin** atau **isi manual**
- Generate pertemuan otomatis:
  - **2 SKS** → 14 pertemuan
  - **3 SKS** → 21 pertemuan

### ✅ Meeting Tracker (Core Feature)
- Daftar pertemuan per mata kuliah
- Checklist aktivitas per pertemuan:
  - Pretest
  - Forum Diskusi
  - Posttest
  - Kuesioner
- Tambah pertemuan **UTS** dan **UAS** manual
- **Set tanggal** pertemuan (dengan deadline otomatis Sabtu)
- **Deadline tracking**:
  - 🔵 Lebih dari 2 hari
  - 🟠 ≤ 2 hari lagi
  - 🔴 Hari ini / sudah lewat
- Progress bar per pertemuan & keseluruhan
- **Reset progress** semua pertemuan
- **CRUD** pertemuan (tambah, edit, hapus)

### 📅 Kalender
- Tampilan kalender bulanan
- **Dot marker** per tanggal:
  - 🟢 Hijau — pertemuan selesai
  - 🟠 Oranye — pertemuan belum selesai
- List pertemuan per tanggal dipilih
- Set tanggal langsung dari kalender

### 🔔 Notifikasi
- **In-app notification** dengan badge counter
- Notifikasi pesan baru dari admin/user
- Notifikasi perubahan status JOLE
- Notifikasi approval/rejection request matkul
- **Deadline reminder** otomatis saat app dibuka:
  - 3 hari sebelum deadline
  - 1 hari sebelum deadline
  - Hari H deadline
  - Sudah melewati deadline
- Local notification (Android)

### 🎓 JOLE (Joki E-Learning)
Layanan bantuan pengerjaan e-learning untuk kondisi **darurat**.

#### Alur User:
1. Buka menu JOLE
2. Baca & setujui **Disclaimer** (3 checkbox wajib)
3. Pilih mata kuliah dari daftar admin
4. Pilih pertemuan yang ingin di-joki
5. Lihat total harga
6. Chat langsung dengan admin
7. Pantau status request

#### Status Request:
- ⏳ **Menunggu** — request baru masuk
- ✅ **Dikonfirmasi** — admin sudah konfirmasi
- ⚡ **Sedang Dikerjakan** — admin sedang mengerjakan
- ✅ **Selesai** — joki selesai
- ❌ **Dibatalkan** — request dibatalkan

#### Fitur JOLE:
- **Disclaimer popup** dengan persetujuan wajib
- **Harga per pertemuan** diset oleh admin
- **Batal request** — hanya saat status Menunggu
- **Request matkul baru** ke admin (terpisah dari chat)
- **Chat real-time** user ↔ admin
- **Upload gambar** di chat (JPG/PNG):
  - User: maksimal **2 gambar**
  - Admin: maksimal **3 gambar**
- **Admin locking** — 1 request ditangani 1 admin
- Notifikasi pesan baru otomatis

### 👤 Profil & Settings
- Edit nama profil
- Foto profil dari Google
- Statistik akademik:
  - Total mata kuliah
  - Total pertemuan selesai/belum
  - Progress bar pertemuan & aktivitas
  - Tingkat penyelesaian keseluruhan
- **Dark Mode** toggle
- Pengaturan jam reminder
- Test notifikasi & alarm
- Logout dengan konfirmasi

---

## 🛡️ Admin Panel

### Dashboard Admin
- Welcome card dengan info admin
- Menu navigasi ke semua fitur
- **Switch ke Mode User** — lihat tampilan user biasa
- **Kembali ke Admin** — floating button saat mode user

### 📋 Manajemen Request JOLE
- List semua request (Pending, Aktif, Selesai)
- Summary counter per status
- Update status request
- Chat dengan user
- Tambah catatan penyelesaian
- Statistik per admin

### 📚 Manajemen Matkul JOLE
- **CRUD** matkul yang tersedia untuk joki
- Pilih SKS (2 atau 3) → pertemuan auto-generate
- Set harga per pertemuan
- Toggle aktif/nonaktif matkul
- Preview daftar pertemuan

### 📥 Request Matkul Baru
- List request matkul dari user (terpisah dari chat)
- Info lengkap: nama matkul, SKS, semester
- **Approve** → matkul otomatis ditambahkan ke daftar JOLE
- **Reject** → dengan catatan alasan
- Notifikasi otomatis ke user setelah diproses

### 💰 Manajemen Harga
- Set harga per matkul
- Set harga global semua matkul sekaligus
- Toggle aktif/nonaktif harga

### 👥 Manajemen User
- List semua user (Admin & User biasa)
- **Toggle role** Admin ↔ User
- **Block/Unblock** user spam
- **Buat akun admin** baru

### 📊 Statistik Admin
- Statistik per admin:
  - Total request ditangani
  - Jumlah selesai, pending, dibatalkan
  - **Tingkat penyelesaian** (completion rate)
  - Progress bar visual
- Summary keseluruhan semua admin

---

## 🔒 Keamanan
- **Anti-XSS** protection pada semua input
- Popup peringatan jika terdeteksi XSS attempt
- Firebase Security Rules per collection
- **User disable** untuk blokir akun spam
- Cek `isDisabled` saat login
- File sensitif tidak di-push ke repository

---

## 🌐 PWA Support
- Bisa diinstall di iPhone via Safari → Add to Home Screen
- Bisa diakses dari browser manapun
- Responsive untuk mobile & desktop
- Deploy di Firebase Hosting

---

## 🛠️ Tech Stack

| Teknologi | Kegunaan |
|-----------|----------|
| Flutter | Framework utama |
| Riverpod | State management |
| Firebase Auth | Autentikasi |
| Cloud Firestore | Database real-time |
| Firebase Storage | Upload gambar |
| Firebase Hosting | Deploy web/PWA |
| flutter_local_notifications | Local notification |
| image_picker | Upload gambar |
| table_calendar | Kalender |
| shared_preferences | Local storage |

---

## 📁 Struktur Folder
lib/
├── core/
│   ├── constants/
│   ├── theme/
│   ├── services/
│   ├── utils/
│   └── widgets/
├── features/
│   ├── auth/
│   ├── dashboard/
│   ├── course/
│   ├── meetings/
│   ├── calendar/
│   ├── notification/
│   ├── profile/
│   ├── settings/
│   ├── jole/
│   ├── admin/
│   └── mentari_sync/     ← Coming Soon
└── main.dart

---

## 🚀 Setup & Instalasi

### Prerequisites
- Flutter SDK (>=3.0.0)
- Dart SDK
- Firebase Project
- Android Studio / VS Code

### Langkah Instalasi

**1. Clone repository**
```bash
git clone https://github.com/opsecramdan/tracker_mentari.git
cd tracker_mentari
```

**2. Install dependencies**
```bash
flutter pub get
```

**3. Setup Firebase**
- Buat project baru di [Firebase Console](https://console.firebase.google.com)
- Aktifkan: Authentication, Firestore, Storage, Hosting
- Download `google-services.json` → simpan di `android/app/`
- Copy `lib/firebase_options.dart.example` → `lib/firebase_options.dart`
- Isi nilai API dari Firebase Console

**4. Setup Firestore Rules**
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
      allow update: if request.auth != null;
    }
    match /courses/{courseId} {
      allow read, write: if request.auth != null &&
        request.auth.uid == resource.data.userId;
      allow create: if request.auth != null &&
        request.auth.uid == request.resource.data.userId;
    }
    match /{collection}/{docId} {
      allow read, write: if request.auth != null;
    }
  }
}
```

**5. Setup Storage Rules**
```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /jole_chats/{requestId}/{fileName} {
      allow read: if request.auth != null;
      allow write: if request.auth != null
        && request.resource.size < 5 * 1024 * 1024;
    }
  }
}
```

**6. Jalankan aplikasi**
```bash
# Web (Chrome)
flutter run -d chrome

# Android
flutter run -d <device_id>
```

**7. Build APK**
```bash
flutter build apk --release
```

**8. Deploy Web**
```bash
flutter build web --release
firebase deploy --only hosting
```

---

## 👤 Setup Admin Pertama

1. Register akun biasa di aplikasi
2. Buka **Firebase Console** → **Firestore** → collection `users`
3. Cari dokumen user kamu
4. Tambah/edit field: `role` = `admin`
5. Refresh aplikasi → otomatis masuk Admin Panel

---

## 🔮 Coming Soon

- **Mentari Sync** — Auto sync dengan platform Mentari UNPAM
- **Scheduled Notification** — Notifikasi terjadwal otomatis
- **Export PDF** — Export progress ke PDF
- **Gamification** — Sistem poin & reward
- **Payment Gateway** — Pembayaran JOLE otomatis

---

## 📄 Lisensi

Project ini dibuat untuk keperluan akademik Universitas Pamulang.

---

## 👨‍💻 Developer

Dibuat dengan ❤️ untuk mahasiswa UNPAM
