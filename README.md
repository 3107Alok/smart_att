# 🎓 KIETIAN Smart Attendance

KIETIAN is a premium Smart Attendance mobile application built with **Flutter** and **Firebase**. The system utilizes on-device Machine Learning (via **Google ML Kit** and **TensorFlow Lite**) to perform real-time facial recognition for automated, seamless, and secure attendance tracking.

---

## ⚡ Technical Overview & ML Pipeline

The application processes frames from the device camera on-device to uniquely identify students and register their attendance.

```mermaid
graph TD
    A[Camera Live Stream / Frame Capture] --> B[Google ML Kit Face Detector]
    B -->|Face Bounding Box| C[Safe Image Cropping & Scaling]
    C -->|160x160 Input Array| D[TFLite FaceNet Model Inference]
    D -->|128D Face Embedding Vector| E[Cosine Similarity Check]
    E -->|Similarity Score > 0.60| F[Match Found & Student ID Verified]
    E -->|Similarity Score <= 0.60| G[Access Denied / Not Recognized]
    F --> H[Firestore Write with Debounce & Slot ID]
```

### 🔬 The Machine Learning Flow
1. **Face Detection**: Live video stream frames are continuously scanned using the [MLService](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/services/ml_service.dart) powered by `google_mlkit_face_detection` configured in **accurate performance mode**.
2. **Pre-processing**: When a face is detected:
   * The image orientation is baked/corrected.
   * The face area is safely cropped based on the detected bounding box coordinates.
   * The cropped face is resized to exactly `160 x 160` pixels.
   * Pixels are converted and normalized to a floating-point representation: `(pixel_value - 128.0) / 128.0`.
3. **Embedding Generation**: The normalized pixel array (shaped as `[1, 160, 160, 3]`) is fed to a mobile-optimized FaceNet TensorFlow Lite model (`facenet.tflite`) inside the interpreter to generate a **128-dimensional embedding** (representing facial landmarks).
4. **Cosine Similarity Matcher**: The generated embedding is compared against the stored embeddings of enrolled students from Cloud Firestore using **Cosine Similarity**:
   $$\text{Similarity} = \frac{\mathbf{A} \cdot \mathbf{B}}{\|\mathbf{A}\| \|\mathbf{B}\|}$$
   * A matching threshold of **`0.60` (60%)** is enforced to determine identity.
   * The highest similarity score exceeding the threshold wins the match.

---

## 🚀 Key Features

* **Facial Recognition Attendance**: Performs real-time camera scanning and displays custom bounding box overlays on detected faces.
* **Biometric Enrollment**: Allows teachers/admins to register new students by capturing their photos, generating embeddings, and storing them in Firebase.
* **Deterministic Double-Mark Prevention**: Enforces a strict one-entry-per-slot policy using a unique custom key (`att_<studentId>_<date>_<timeSlot>`) on Firebase.
* **Real-time Metrics Dashboard**: Modern, glassmorphic dashboard showcasing daily attendance counts and enrolled student statistics.
* **Voice and Audio Feedback**: Uses Text-to-Speech (TTS) to welcome matching students and sound triggers for successful recognition alerts.
* **CSV Export Capability**: Provides exporting logs to local directories in CSV format for sharing and record-keeping.
* **Firebase Cloud Messaging (FCM)**: Push notification system supporting background alerts and announcements.
* **Bypass Mode**: Built-in "Mock Mode" bypass button to allow local interface testing even when Firebase services are not connected.

---

## 📁 Project Structure

The project code strictly follows an organized MVC/MVVM architecture under the [lib/](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib) folder:

* 🔌 **[lib/main.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/main.dart)**: Entry point of the app, initializing Firebase Core, Firebase Messaging (FCM), and mounting state providers.
* 🎛️ **`lib/controllers/`**:
  * [auth_controller.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/controllers/auth_controller.dart): Manages teacher/admin authentication state, sign-in, and bypass configurations.
  * [recognition_controller.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/controllers/recognition_controller.dart): Coordinates live camera stream frames, triggers ML pipeline, handles state debouncing, and communicates with Firestore.
* 📦 **`lib/models/`**:
  * [student.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/models/student.dart): Defines the `Student` structure containing registration metadata and the 128D float embedding.
  * [attendance.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/models/attendance.dart): Represents single attendance logging parameters (time, subject, branch, and slot).
* ⚙️ **`lib/services/`**:
  * [ml_service.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/services/ml_service.dart): Core engine running face detectors and TFLite model inferences.
  * [firebase_service.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/services/firebase_service.dart): Handles connection to Firestore (reads/writes/deletions) and Authentication.
  * [export_service.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/services/export_service.dart): Generates local CSV files from logs.
  * [sound_service.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/services/sound_service.dart): Operates Text-To-Speech engine and buzzer players.
* 📱 **`lib/views/`** *(Glassmorphic Interfaces)*:
  * [login_screen.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/views/login_screen.dart): Administrator sign-in panel.
  * [home_screen.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/views/home_screen.dart): Navigation dashboard with statistical viewports.
  * [registration_screen.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/views/registration_screen.dart): Interactive scanner for student onboarding.
  * [attendance_screen.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/views/attendance_screen.dart): Scanning dashboard with real-time camera views and bounding overlays.
  * [attendance_report_screen.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/views/attendance_report_screen.dart): Grid filters and record viewports.
  * [student_list_screen.dart](file:///d:/Projct/kietian%28smart%20attendNCE%29/lib/views/student_list_screen.dart): View and delete enrolled student records.

---

## 🛢️ Firestore Collection Schema

The application communicates with Cloud Firestore via two main collections:

### 1. `students` Collection
* **Doc ID**: Stored as Student ID.
* **Fields**:
  ```json
  {
    "id": "String",
    "name": "String",
    "rollNumber": "String",
    "embedding": [0.031, -0.012, ..., 128 elements],
    "createdAt": "ISO-8601 Timestamp String"
  }
  ```

### 2. `attendance` Collection
* **Doc ID**: Deterministcally created to prevent double scan entries: `att_<studentId>_<yyyyMMdd>_<timeSlot>`
* **Fields**:
  ```json
  {
    "id": "String",
    "studentId": "String",
    "studentName": "String",
    "dateTime": "ISO-8601 Timestamp String",
    "subject": "String",
    "branch": "String",
    "timeSlot": "String"
  }
  ```

---

## ⚙️ Getting Started & Local Setup

### Prerequisites
* Flutter SDK (`>= 3.11.0`)
* Java JDK (for Android Gradle builds)
* Xcode (for compiling iOS instances)

### Configuration Steps
1. **Asset Assets Check**: Make sure you have placed the FaceNet pre-trained `.tflite` model file under `assets/models/facenet.tflite`.
2. **Firebase Setup**:
   * Create a Firebase Project on the Google Console.
   * Add Android & iOS applications under project settings.
   * Download `google-services.json` and place it in `android/app/`.
   * Download `GoogleService-Info.plist` and place it in `ios/Runner/`.
   * Enable **Email/Password Auth**, **Google Sign-In**, and **Cloud Firestore** database.
3. **Compile Dependencies**:
   ```bash
   flutter pub get
   ```
4. **Execution**: Run on a **physical mobile device** (camera pipelines and native interpreters perform best on actual hardware):
   ```bash
   flutter run --release
   ```

### 🛠️ Mock Bypass Mode (Local Development)
If you do not have Firebase config files set up but want to review the interfaces and layout:
1. Compile the project.
2. Tap the **"Bypass to Login (Mock Mode)"** button on the initialization warning screen.
3. You will bypass authentication checks and can navigate all menus and screens locally!
