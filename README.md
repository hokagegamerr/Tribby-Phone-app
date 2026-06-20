# Tribby – Your finance tracker, now on Android 📱

Hey! 👋 I built Tribby because I wanted a simple, clean way to keep an eye on my money without handing my data over to some cloud service. Everything stays right on your device. It’s got a dark mode, charts, budgets, goals, and even recurring bill reminders – all packaged in a nice Flutter app.

> **⚠️ Currently Android only** – iOS support is not available yet. I'm working on it, but for now this app runs on Android devices.

## What it does

- **Dashboard** – see your balance, income, expenses, and budget usage at a glance. Charts show you trends and where your money went.
- **Transactions** – add, edit, delete, and search through your income and expenses. Filter by type or category, and sort however you like.
- **Budgeting** – set an overall monthly budget and individual spending limits per category. You'll get alerts when you're close to or over your limit.
- **Savings Goals** – create goals (like "Emergency Fund" or "New Laptop"), pick an emoji, and track your progress. Add money manually or in custom amounts.
- **Recurring Bills** – set up bills, subscriptions, or regular income to repeat daily, weekly, monthly, semi‑monthly, every 2 months, or yearly. Tribby will automatically add them to your transaction history on the right day.
- **Reminders** – turn on notifications for recurring items so you never miss a due date again.
- **Dark / Light theme** – choose what’s comfortable for your eyes.

## Get the APK (Android)

If you just want to install the app on your Android phone, grab the APK from the [`build/app/outputs/flutter-apk`](build/app/outputs/flutter-apk) folder in this repository.

> **Note**: The APK is a **debug build** – it's not signed for release. If you plan to share it widely, you'll need to create a signed release APK (see instructions below).

## Build it yourself (for developers)

If you want to tweak the code or build your own copy:

1. **Clone this repo** and open it in your favorite Flutter editor (VS Code, Android Studio, etc.).
2. **Make sure you have Flutter installed** – if not, follow the [official guide](https://docs.flutter.dev/get-started/install).
3. **Install dependencies**:
   ```bash
   flutter pub get
