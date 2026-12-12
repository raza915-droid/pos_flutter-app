class BusinessDateService {
  // Stores the date selected on the login screen
  static DateTime selectedDate = DateTime.now();

  // Returns the date formatted as YYYY-MM-DD for your database queries
  static String get formattedDate {
    return "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";
  }
}