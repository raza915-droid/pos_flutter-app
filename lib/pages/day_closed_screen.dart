// Find the Button in reports_page.dart and update its onPressed:

onPressed: () async {
  // 1. Confirm with user
  final confirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Close Day?'),
      content: const Text('You will not be able to use the app until tomorrow.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes, Close Day')),
      ],
    ),
  );

  if (confirm != true) return;

  // 2. Call API
  try {
    // Replace these variables with the actual variables used in your Cash Book UI for the totals
    double openingBal = 0.00; // Get this from your UI
    double closingBal = 50000.00; // Get this from your UI

    await _apiClient.post('/reports/close-day', body: {
      'openingAmount': openingBal,
      'closingAmount': closingBal,
    });

    // 3. Trigger Global Lock
    if (mounted) {
      AppLockController.checkLock(); 
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
  }
}