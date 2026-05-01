# 🍽️ Smart Canteen

A full-stack canteen management system built with **Flutter** (mobile app) and **React** (admin dashboard), powered by **Firebase** as the backend. Built as a college project to digitise canteen ordering and management.

---

## ✨ Features

### 📱 Student Mobile App (Flutter)
- Email/password authentication
- Browse the menu and place orders for specific time slots
- Real-time order tracking and status updates
- Wallet system with balance management
- Order cancellation and automatic refund flow
- Reward points (earned on every completed order)

### 🖥️ Admin Dashboard (React + Vite)
- Secure admin login
- Manage menu items (add / edit / delete with images)
- View and process incoming orders in real time
- Mark orders as Ready / Completed
- View all students and their wallet balances
- Sales overview

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| Mobile App | Flutter (Dart) |
| Admin Dashboard | React + Vite + Tailwind CSS |
| Backend / Database | Firebase Firestore |
| Authentication | Firebase Auth |
| File Storage | Firebase Storage |
| Payments | Razorpay (test mode) |
| Dashboard Hosting | Vercel |

---

## 📁 Project Structure

```
Smart Canteen/
├── lib/                  # Flutter app source code
│   ├── models/           # Data models (Order, MenuItem, User…)
│   ├── screens/          # App screens
│   ├── services/         # Firebase & business-logic services
│   └── widgets/          # Reusable UI widgets
├── android/              # Android platform files
├── dashboard/            # React admin dashboard
│   └── src/
│       ├── components/
│       ├── pages/
│       └── firebase.js   # Firebase config for dashboard
├── firebase.json         # Firebase hosting / Firestore config
└── firestore.indexes.json
```

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- [Node.js](https://nodejs.org/) (v18+)
- A [Firebase](https://firebase.google.com/) project with Firestore, Auth, and Storage enabled
- A [Razorpay](https://razorpay.com/) account (test mode is free)

### 1 — Clone the repo
```bash
git clone https://github.com/Tanhajii/smart-canteen.git
cd smart-canteen
```

### 2 — Firebase setup
1. Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com).
2. Enable **Firestore**, **Authentication (Email/Password)**, and **Storage**.
3. Download `google-services.json` from your project and place it at `android/app/google-services.json`.
4. Update `dashboard/src/firebase.js` with your Firebase web config.

### 3 — Configure Razorpay
Open `lib/services/project_config.dart` and replace the placeholders with your Razorpay **test** key ID and secret.

### 4 — Run the Flutter app
```bash
flutter pub get
flutter run
```

### 5 — Run the admin dashboard
```bash
cd dashboard
npm install
npm run dev
```

---

## ⚠️ Notes
- This is a **college project** running on the Firebase **free (Spark) plan**.
- Payment integration uses Razorpay in **test mode** — no real money is charged.
- Firebase client keys in the repo are intentionally public (security is enforced via Firestore Rules).
- Never commit real Razorpay secret keys to version control.

---

## 📄 License
MIT
