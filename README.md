# BaonBuddy — Student Allowance & Expense Tracker

**BaonBuddy** is a Flutter mobile application designed to help college students track daily expenses, categorize spending, and monitor their remaining allowance (*baon*) in real time.

## Features
- **Real-Time Allowance Dashboard:** Displays remaining allowance, total spent, daily spending (`Spent today`), and visual budget alerts.
- **Full Expense CRUD:** Add new expenses with title, amount (`₱`), category, and date; tap any entry to edit; delete via button or swipe-to-dismiss with an **Undo** option.
- **Search & Category Filtering:** Filter expenses by category (*All, Food, Fare, School, Other*) or search by keyword.
- **Category Spending Summary:** Visualizes spending breakdown by category using progress bars and allows updating the allowance budget or resetting records.
- **Local Data Persistence:** Uses `shared_preferences` to save allowance and expense data locally on the device.

## Tech Stack
- **Framework:** Flutter (Material 3)
- **Language:** Dart
- **Local Storage:** `shared_preferences`

## How to Run Locally
1. Ensure you have the [Flutter SDK](https://docs.flutter.dev/get-started/install) installed.
2. Clone this repository:
   ```bash
   git clone [https://github.com/NavarroAaron/baon_buddy.git](https://github.com/NavarroAaron/baon_buddy.git)
   cd baon_buddy