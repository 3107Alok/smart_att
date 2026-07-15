# 🛡️ AttendX — Smart Attendance System

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white"/>
  <img src="https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black"/>
  <img src="https://img.shields.io/badge/ML%20Kit-Face%20Detection-4285F4?style=for-the-badge&logo=google&logoColor=white"/>
  <img src="https://img.shields.io/badge/TFLite-FaceNet-FF6F00?style=for-the-badge&logo=tensorflow&logoColor=white"/>
  <img src="https://img.shields.io/badge/Version-1.0.0-10B981?style=for-the-badge"/>
</p>

> **AttendX** ek AI-powered smart attendance management system hai jo **face recognition** technology ka use karke students ki attendance automatically mark karta hai. Ye app **faculty members** ke liye design kiya gaya hai — ek professional, premium Flutter mobile application.

---

## 📱 Screenshots & Features

### 🎬 Animated Splash Screen
App launch par ek branded splash screen dikhata hai jisme:
- **Shield logo** spring scale animation ke sath appear hota hai
- **Cyan laser scanning line** shield ke upar sweep karti hai
- **ATTENDX** title aur tagline smoothly fade-in + slide-up hoti hai
- 3.2 seconds baad automatically **Login** ya **Home** screen par route karta hai

### 🔐 Login Screen
- Email + Password login support
- **Google Sign-In** integration
- **Forgot Password** — email reset link bhejna
- Faculty registration (Sign Up) with name, college, department
- Animated **mesh gradient background** (breathing indigo-periwinkle blobs)
- Custom **ShieldLogo** vector widget at top

### 🏠 Home Dashboard
- **Apple-style glassmorphic floating bottom navigation** (3 tabs)
- Live **Weekly Attendance Bar Chart** — real data se dynamically calculate
- **Today's Sessions** live stats
- **Quick Action Buttons** — Start Attendance, Enroll Student, View Reports
- Animated mesh background throughout app

### 🎓 Enroll Student
- **Live circular face camera preview** (FaceID-style) centered at top
- Real-time **ML face detection bounding box** overlay
- **Animated scanning laser line** on the camera frame
- Input fields: Full Name, Roll Number, Branch, Semester, Section
- **CAPTURE & ENROLL** — face embedding capture + Firestore save

### 📷 Take Attendance
- Real-time **face recognition** using FaceNet TFLite model
- Subject, Semester, Section **dropdowns**
- **"Use Current Class"** — timetable se automatic fill
- Sound + TTS feedback on each recognition
- **Duplicate detection** — "Already marked" warning
- Auto-resets scanner for next student

### 👥 Student Management
- Full student list with **search by name/roll**
- **Filter by Semester & Section**
- Edit / Delete student records
- Tap any student → **Student Detail Screen**:
  - Attendance rate circular graph
  - Total / Attended / Missed lecture counter grid
  - Complete session history timeline

### 📊 Attendance Reports
- **Day filter**: All, Today, Yesterday, This Week
- Compact card list of all attendance logs
- **CSV Export** of filtered data
- Color-coded Present / Absent status

### 👤 Faculty Profile
- Faculty name, college, department display
- **Edit Profile** — update info → auto sync to Firestore
- Secure **logout**

---

## 🏗️ Architecture

```
lib/
├── main.dart                    # App entry, Firebase init, FCM setup
├── controllers/
│   ├── auth_controller.dart     # Firebase Auth state management
│   └── recognition_controller.dart  # Face detection + FaceNet recognition
├── models/
│   ├── student_model.dart       # Student data model
│   └── attendance_model.dart    # Attendance log model
├── services/
│   ├── ml_service.dart          # TFLite FaceNet embedding service
│   ├── firestore_service.dart   # Firestore CRUD operations
│   └── sound_service.dart       # Audio feedback service
├── theme/
│   └── app_theme.dart           # Global design system, AnimatedMeshBackground, ShieldLogo
└── views/
    ├── landing_screen.dart      # Animated splash + auth routing
    ├── login_screen.dart        # Login / Register / Forgot Password
    ├── home_screen.dart         # Main scaffold with floating nav
    ├── dashboard_tab.dart       # Weekly charts + quick actions
    ├── management_tab.dart      # Student management hub
    ├── profile_tab.dart         # Faculty profile + edit
    ├── attendance_screen.dart   # Live face recognition attendance
    ├── registration_screen.dart # Student enrollment with camera
    ├── student_list_screen.dart # Search/filter student list
    ├── student_detail_screen.dart # Student analytics detail
    └── attendance_report_screen.dart # Logs + CSV export
```

---

## 🔧 Tech Stack

| Technology | Purpose |
|---|---|
| **Flutter 3.x** | Cross-platform mobile UI framework |
| **Firebase Auth** | Faculty authentication (Email + Google) |
| **Cloud Firestore** | Real-time NoSQL database |
| **Firebase Messaging** | Push notifications |
| **Google ML Kit** | On-device real-time face detection |
| **TFLite FaceNet** | 128-D face embedding for recognition |
| **Provider** | State management |
| **Camera Plugin** | Live camera stream capture |
| **AudioPlayers + TTS** | Sound and voice attendance feedback |
| **CSV** | Attendance report export |
| **Permission Handler** | Runtime permission management |

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK `>=3.11.0`
- Android Studio / VS Code
- Firebase project with **Authentication**, **Firestore**, and **Messaging** enabled
- Android device (API 24+) or emulator with **camera support**

### Installation

```bash
# 1. Clone the repository
git clone https://github.com/your-username/attendx.git
cd attendx

# 2. Install dependencies
flutter pub get

# 3. Add your google-services.json
#    Place it in android/app/google-services.json

# 4. Add the FaceNet model
#    Place facenet.tflite in assets/models/facenet.tflite

# 5. Run the app
flutter run
```

### Firebase Setup

1. **Authentication** → Enable `Email/Password` and `Google Sign-In`
2. **Firestore** → Create collections:
   - `/faculties/{uid}` — faculty profile data
   - `/students/{id}` — enrolled students + face embeddings
   - `/attendance/{id}` — attendance log sessions
3. **Cloud Messaging** → Enable for push notifications

### Firestore Security Rules (Recommended)
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /faculties/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
    match /students/{id} {
      allow read, write: if request.auth != null;
    }
    match /attendance/{id} {
      allow read, write: if request.auth != null;
    }
  }
}
```

---

## 🎨 Design System

AttendX mein ek premium, glassmorphic dark design system implement kiya gaya hai:

- **Color Palette**: Deep navy (`#0A0E1A`) background + Indigo (`#4F46E5`) / Periwinkle (`#6366F1`) / Blue (`#3B82F6`) accents
- **Glassmorphism**: `BackdropFilter` blur on all cards and floating navigation bar
- **Animated Mesh Background**: 2 radial gradient blobs slow motion loop with 45px blur
- **Apple-style Navigation**: Floating capsule dock bar with frosted glass effect
- **Custom ShieldLogo**: Code-drawn `CustomPainter` vector logo with blue-indigo-purple gradient
- **Micro-animations**: Spring bounce logo, slide-up texts, laser scanning lines

---

## 📦 Key Dependencies

```yaml
firebase_core: ^3.10.1
firebase_auth: ^5.4.1
cloud_firestore: ^5.6.1
firebase_messaging: ^15.2.10
google_mlkit_face_detection: ^0.12.0
tflite_flutter: ^0.12.1
camera: ^0.11.1
provider: ^6.1.2
audioplayers: ^6.1.0
flutter_tts: ^4.2.2
csv: ^6.0.0
permission_handler: ^11.3.1
device_info_plus: ^11.1.1
```

---

## 🤝 Contributing

Pull requests are welcome. For major changes, please open an issue first to discuss what you would like to change.

---

## 📄 License

This project is for academic and institutional use. All rights reserved.

---

<p align="center">
  Made with ❤️ using Flutter & Firebase
</p>
