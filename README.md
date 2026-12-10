# Smart Expense Tracker

A personal finance and expense tracking mobile application built with **Flutter**, **Node.js**, **Express**, and **MongoDB**. Designed to help track daily income, categorized expenses, and loans with real-time balance calculations and partial loan repayment syncing.

## Features

- **Income & Expense Tracking:** Add and manage income and expense entries with live totals for **Income**, **Expenses**, and **Remaining Balance**.
- **Categorized Expenses:** Organize spending across categories such as Food, Travel, Bills, Shopping, and General.
- **Loans & Partial Repayments:** Track borrowed/lent loans and record partial or full repayments, automatically updating remaining loan dues and reflecting repayments in expenses.
- **Dark-Mode Mobile UI:** Clean dark-themed Flutter interface built for Android.

## Tech Stack

- **Frontend (Mobile):** Flutter (Dart)
- **Backend API:** Node.js, Express.js
- **Database:** MongoDB (Mongoose)

## Project Structure

```text
expense_tracker/
├── backend/       # Node.js + Express + MongoDB REST API
└── frontend/      # Flutter mobile application
```

## Getting Started

### 1. Backend Setup
1. Navigate to the `backend` folder:
   ```bash
   cd backend
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Configure your MongoDB connection and start the server:
   ```bash
   node server.js
   ```

### 2. Frontend (Flutter) Setup
1. Navigate to the `frontend` folder:
   ```bash
   cd frontend
   ```
2. Update the API base URL in `lib/main.dart` with your machine's local IPv4 address if running on a physical device over Wi-Fi (for example, `http://<YOUR_LOCAL_IP>:5000/api/expenses`).
3. Install Flutter packages and run the app:
   ```bash
   flutter pub get
   flutter run
   ```

## Learning Context

Built as a hands-on full-stack learning project combining mobile UI development in Flutter with a RESTful backend and MongoDB persistence.