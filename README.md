# Point of Sale Flutter Application

This is a Point of Sale application built with Flutter. The app allows users to manage sales, products, and branches efficiently. It connects to a MySQL database for data storage and retrieval.

## Features

- User authentication
- Dashboard overview of sales and branches
- Manage products and branches
- Settings page for user preferences

## Project Structure

```
pos_flutter_app
├── lib
│   ├── main.dart                # Entry point of the application
│   ├── models                   # Contains data models
│   │   ├── branch.dart          # Branch model
│   │   ├── product.dart         # Product model
│   │   ├── sale.dart            # Sale model
│   │   └── user.dart            # User model
│   ├── pages                    # Contains UI pages
│   │   ├── dashboard_page.dart   # Dashboard page
│   │   ├── login_page.dart       # Login page
│   │   ├── branch_page.dart      # Branch details page
│   │   └── settings_page.dart    # Settings page
│   ├── services                 # Contains services for database and authentication
│   │   ├── mysql_service.dart    # MySQL database service
│   │   └── auth_service.dart     # Authentication service
│   ├── widgets                  # Contains reusable widgets
│   │   ├── branch_card.dart      # Widget for displaying branch info
│   │   └── product_tile.dart      # Widget for displaying product info
│   └── utils                    # Utility functions and constants
│       └── constants.dart        # Application constants
├── android                      # Android platform files
├── ios                          # iOS platform files
├── web                          # Web platform files
├── test                         # Test files
│   └── widget_test.dart         # Widget tests
├── pubspec.yaml                 # Flutter project configuration
└── README.md                    # Project documentation
```

## Setup Instructions

1. Clone the repository:
   ```
   git clone <repository-url>
   ```

2. Navigate to the project directory:
   ```
   cd pos_flutter_app
   ```

3. Install dependencies:
   ```
   flutter pub get
   ```

4. Run the application:
   ```
   flutter run
   ```

## Usage

- Open the app and log in using your credentials.
- The login page displays the POSPLUS branding from `assets/images/posplus_logo.png`.
- The dashboard user menu shows the signed-in name, email, and a default profile avatar. Select **View Profile** for read-only account details or **Logoff** to clear the saved session and return to login. The sidebar Logoff action uses the same flow.
- Navigate through the dashboard to view sales and branch information.
- Use the settings page to configure your preferences.
- The sale product selector loads the current catalog from `GET /products` through the configured API client. Keep the API running; product-loading failures are displayed in a notification.

## Contributing

Contributions are welcome! Please open an issue or submit a pull request for any enhancements or bug fixes.

## License

This project is licensed under the MIT License. See the LICENSE file for details.