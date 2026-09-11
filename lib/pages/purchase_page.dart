import 'package:flutter/material.dart';
import 'package:pos_flutter_app/models/menu_section.dart';
import 'package:pos_flutter_app/pages/purchase_form_page.dart';
import 'package:pos_flutter_app/widgets/menu_header.dart';

class PurchasePage extends StatefulWidget {
  final PurchaseFormMode initialMode;
  final ValueChanged<PurchaseFormMode>? onModeChanged;

  const PurchasePage({
    Key? key,
    this.initialMode = PurchaseFormMode.newPurchase,
    this.onModeChanged,
  }) : super(key: key);

  @override
  State<PurchasePage> createState() => _PurchasePageState();
}

class _PurchasePageState extends State<PurchasePage> {
  late PurchaseFormMode _selectedMode;
  String? _initialVoucherId;

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.initialMode;
  }

  @override
  void didUpdateWidget(covariant PurchasePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode &&
        widget.initialMode != _selectedMode) {
      _selectedMode = widget.initialMode;
      _initialVoucherId = null;
    }
  }

  String _modeTitle(PurchaseFormMode mode) {
    switch (mode) {
      case PurchaseFormMode.newPurchase:
        return 'New Purchase';
      case PurchaseFormMode.purchaseReturn:
        return 'Purchase Return';
      case PurchaseFormMode.history:
        return 'Purchase History';
      case PurchaseFormMode.invoices:
        return 'Purchase Invoices';
      case PurchaseFormMode.order:
        return 'Purchase Order';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MenuHeader(section: MenuSection.purchase),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      _modeTitle(_selectedMode),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xff2f3340),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      color: const Color(0xfff6f8fb),
                      child: PurchaseFormPage(
                        key: ValueKey<String>(
                          '${_selectedMode.name}:${_initialVoucherId ?? ''}',
                        ),
                        mode: _selectedMode,
                        embedded: true,
                        initialVoucherId: _initialVoucherId,
                        onRequestEditVoucher: (voucherId) {
                          setState(() {
                            _selectedMode = PurchaseFormMode.newPurchase;
                            _initialVoucherId = voucherId;
                          });
                          widget.onModeChanged
                              ?.call(PurchaseFormMode.newPurchase);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
