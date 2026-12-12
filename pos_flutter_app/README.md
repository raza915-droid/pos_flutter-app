# Point of Sale Flutter Application

This project is a Point of Sale (POS) application built with Flutter. It allows users to manage branches, products, and sales transactions efficiently.

## Project Structure

```
pos_flutter_app
├── android                # Android platform-specific files
├── ios                    # iOS platform-specific files
├── lib                    # Flutter application code
│   ├── main.dart          # Entry point of the application
│   ├── models             # Data models
│   │   ├── branch.dart    # Branch model
│   │   ├── product.dart    # Product model
│   │   └── sale.dart      # Sale model
│   ├── screens            # UI screens
│   │   ├── dashboard_screen.dart  # Dashboard screen
│   │   ├── login_screen.dart       # Login screen
│   │   ├── branch_screen.dart      # Branch management screen
│   │   └── pos_screen.dart         # POS transaction screen
│   ├── services           # Services for API and authentication
│   │   ├── api_service.dart        # API service
│   │   └── auth_service.dart       # Authentication service
│   └── widgets            # Reusable widgets
│       ├── branch_tile.dart        # Branch tile widget
│       └── product_card.dart       # Product card widget
├── test                   # Test files
│   └── widget_test.dart   # Widget tests
├── pubspec.yaml          # Flutter project configuration
└── README.md             # Project documentation
```

## Setup Instructions

1. **Clone the repository:**
   ```
   git clone <repository-url>
   cd pos_flutter_app
   ```

2. **Install dependencies:**
   ```
   flutter pub get
   ```

5. **Run the application:**
   ```
   flutter run
   ```

## Usage Guidelines

- **Login:** Users can log in using the Login screen.
- **Dashboard:** The Dashboard screen provides an overview of sales and branches.
- **Branch Management:** Users can view and manage branches through the Branch screen.
- **Sales Transactions:** The POS screen allows users to process sales transactions.

## Contributing

Contributions are welcome! Please open an issue or submit a pull request for any improvements or bug fixes.

## License

This project is licensed under the MIT License. See the LICENSE file for details.