import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/utils/responsive.dart';

class Product {
  final String id;
  final String company;
  final String category;
  final String brand;
  final String subCategory;
  final String productName;
  final String packing;
  final double purchasePrice;
  final double wholesalePrice;
  final double salePrice;
  final double retailPrice;
  final double unitPrice;
  final double unitCost;
  final String productCode;
  final int shortStock;
  final int stockQuantity;
  final double profitRatio;
  final String? productPicture;
  final String status;

  Product({
    required this.id,
    required this.company,
    required this.category,
    required this.brand,
    required this.subCategory,
    required this.productName,
    required this.packing,
    required this.purchasePrice,
    required this.wholesalePrice,
    required this.salePrice,
    required this.retailPrice,
    required this.unitPrice,
    required this.unitCost,
    required this.productCode,
    required this.shortStock,
    this.stockQuantity = 0,
    required this.profitRatio,
    this.productPicture,
    required this.status,
  });

  Product copyWith({
    String? id,
    String? company,
    String? category,
    String? brand,
    String? subCategory,
    String? productName,
    String? packing,
    double? purchasePrice,
    double? wholesalePrice,
    double? salePrice,
    double? retailPrice,
    double? unitPrice,
    double? unitCost,
    String? productCode,
    int? shortStock,
    int? stockQuantity,
    double? profitRatio,
    String? productPicture,
    String? status,
  }) {
    return Product(
      id: id ?? this.id,
      company: company ?? this.company,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      subCategory: subCategory ?? this.subCategory,
      productName: productName ?? this.productName,
      packing: packing ?? this.packing,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      wholesalePrice: wholesalePrice ?? this.wholesalePrice,
      salePrice: salePrice ?? this.salePrice,
      retailPrice: retailPrice ?? this.retailPrice,
      unitPrice: unitPrice ?? this.unitPrice,
      unitCost: unitCost ?? this.unitCost,
      productCode: productCode ?? this.productCode,
      shortStock: shortStock ?? this.shortStock,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      profitRatio: profitRatio ?? this.profitRatio,
      productPicture: productPicture ?? this.productPicture,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toApi() => {
        'ProductID': id,
        'Company': company,
        'CategoryName': category,
        'Brand': brand,
        'SubCategory': subCategory,
        'ProductName': productName,
        'Packing': packing,
        'PPrice': purchasePrice,
        'SPrice': salePrice,
        'WholesalePrice': wholesalePrice,
        'Retail': retailPrice,
        'UnitPrice': unitPrice,
        'UnitCost': unitCost,
        'PCode': productCode,
        'ShortStock': shortStock,
        'Stock': stockQuantity,
        'ProfitRatio': profitRatio,
        'Image': productPicture,
        'StatusName': status,
      };

  factory Product.fromApi(Map<String, dynamic> json) {
    double asDouble(dynamic v) =>
        (v is num) ? v.toDouble() : double.tryParse((v ?? '0').toString()) ?? 0;
    int asInt(dynamic v) =>
        (v is num) ? v.toInt() : int.tryParse((v ?? '0').toString()) ?? 0;
    return Product(
      //id: (json['ProductID'] ?? '').toString(),
      id: (json['ProductID'] ?? json['id'] ?? '').toString(), 
      company: (json['Company'] ?? '').toString(),
      category: (json['CategoryName'] ?? '').toString(),
      brand: (json['Brand'] ?? '').toString(),
      subCategory: (json['SubCategory'] ?? '').toString(),
      productName: (json['ProductName'] ?? '').toString(),
      packing: (json['Packing'] ?? '').toString(),
      purchasePrice: asDouble(json['PPrice']),
      wholesalePrice: asDouble(json['WholesalePrice']),
      salePrice: asDouble(json['SPrice']),
      retailPrice: asDouble(json['Retail']),
      unitPrice: asDouble(json['UnitPrice']),
      unitCost: asDouble(json['UnitCost']),
      productCode: (json['PCode'] ?? '').toString(),
      shortStock: asInt(json['ShortStock']),
      stockQuantity: asInt(json['Stock']),
      profitRatio: asDouble(json['ProfitRatio']),
      productPicture: json['Image'] as String?,
      status: (json['StatusName'] ?? 'Active').toString(),
    );
  }
}

class _FormRow extends StatelessWidget {
  final List<Widget> children;

  const _FormRow({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 520) {
          return Row(children: children);
        }
        final fields = [
          for (final child in children)
            if (child is Expanded) child.child,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < fields.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              fields[i],
            ],
          ],
        );
      },
    );
  }
}

class ProductCatalogPage extends StatefulWidget {
  const ProductCatalogPage({super.key});

  @override
  State<ProductCatalogPage> createState() => _ProductCatalogPageState();
}

class _ProductCatalogPageState extends State<ProductCatalogPage> {
  List<Product> products = [];
  Product? _editingProduct;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final TextEditingController _productNameController = TextEditingController();
  final TextEditingController _packingController = TextEditingController();
  final TextEditingController _purchasePriceController = TextEditingController();
  final TextEditingController _wholesalePriceController = TextEditingController();
  final TextEditingController _salePriceController = TextEditingController();
  final TextEditingController _retailPriceController = TextEditingController();
  final TextEditingController _unitPriceController = TextEditingController();
  final TextEditingController _unitCostController = TextEditingController();
  final TextEditingController _productCodeController = TextEditingController();
  final TextEditingController _shortStockController = TextEditingController();
  final TextEditingController _profitRatioController = TextEditingController();

  String? _selectedCompany;
  String? _selectedCategory;
  String? _selectedBrand;
  String? _selectedSubCategory;
  String? _selectedStatus = 'Active';

  List<String> companies = [];
  List<String> categories = [];
  List<String> brands = [];
  List<String> subCategories = [];
  final List<String> statuses = ['Active', 'In-Active'];
  final ApiClient _apiClient = ApiClient();

  @override
  void initState() {
    super.initState();
    _initializePageData();
  }

  Future<void> _initializePageData() async {
    await _loadProducts();
    await _loadReferenceData();
  }

  Future<void> _loadProducts() async {
    try {
      final data = await _apiClient.get('/products');
      final loadedProducts = (data as List)
          .map((json) =>
              Product.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
      if (!mounted) {
        return;
      }
      setState(() {
        products = loadedProducts;
      });
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load products: ${e.message}')),
      );
    }
  }

  Future<void> _loadReferenceData() async {
    try {
      final results = await Future.wait([
        _apiClient.get('/companies'),
        _apiClient.get('/categories'),
        _apiClient.get('/brands'),
        _apiClient.get('/subcategories'),
      ]);

      String nameOf(dynamic item, String key) =>
          ((item as Map)[key] ?? '').toString().trim();

      final loadedCompanies = (results[0] as List)
          .map((item) => nameOf(item, 'CompanyName'))
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();
      final loadedCategories = (results[1] as List)
          .map((item) => nameOf(item, 'CategoryName'))
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();
      final loadedBrands = (results[2] as List)
          .map((item) => nameOf(item, 'BrandName'))
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();
      final loadedSubcategories = (results[3] as List)
          .map((item) => nameOf(item, 'SubcategoryName'))
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();

      if (!mounted) {
        return;
      }

      setState(() {
        companies = loadedCompanies;
        categories = loadedCategories;
        brands = loadedBrands;
        subCategories = loadedSubcategories;

        if (_selectedCompany != null && !companies.contains(_selectedCompany)) {
          _selectedCompany = null;
        }
        if (_selectedCategory != null &&
            !categories.contains(_selectedCategory)) {
          _selectedCategory = null;
        }
        if (_selectedBrand != null && !brands.contains(_selectedBrand)) {
          _selectedBrand = null;
        }
        if (_selectedSubCategory != null &&
            !subCategories.contains(_selectedSubCategory)) {
          _selectedSubCategory = null;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Failed to load company/category/brand data: ${e.message}')),
      );
    }
  }

  @override
  void dispose() {
    _productNameController.dispose();
    _packingController.dispose();
    _purchasePriceController.dispose();
    _wholesalePriceController.dispose();
    _salePriceController.dispose();
    _retailPriceController.dispose();
    _unitPriceController.dispose();
    _unitCostController.dispose();
    _productCodeController.dispose();
    _shortStockController.dispose();
    _profitRatioController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Product> _getFilteredProducts() {
    if (_searchQuery.isEmpty) {
      return products;
    }
    return products.where((product) {
      return product.productName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
             product.productCode.toLowerCase().contains(_searchQuery.toLowerCase()) ||
             product.company.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _clearForm() {
    _productNameController.clear();
    _packingController.text = '0';
    _purchasePriceController.text = '0';
    _wholesalePriceController.text = '0';
    _salePriceController.text = '0';
    _retailPriceController.text = '0';
    _unitPriceController.text = '0';
    _unitCostController.text = '0';
    _productCodeController.clear();
    _shortStockController.text = '0';
    _profitRatioController.text = '0';
    _selectedCompany = null;
    _selectedCategory = null;
    _selectedBrand = null;
    _selectedSubCategory = null;
    _selectedStatus = 'Active';
    _editingProduct = null;
  }

  void _calculatePrices() {
    try {
      final packingValue = double.parse(_packingController.text.isEmpty ? '0' : _packingController.text);
      final salePrice = double.parse(_salePriceController.text.isEmpty ? '0' : _salePriceController.text);
      final purchasePrice = double.parse(_purchasePriceController.text.isEmpty ? '0' : _purchasePriceController.text);

      if (packingValue > 0) {
        final calculatedUnitPrice = salePrice / packingValue;
        final calculatedUnitCost = purchasePrice / packingValue;
        
        _unitPriceController.text = calculatedUnitPrice.toStringAsFixed(2);
        _unitCostController.text = calculatedUnitCost.toStringAsFixed(2);
      }
    } catch (e) {}
  }

  void _addProduct() {
    _clearForm();
    _showProductDialog(isEdit: false);
  }

  void _editProduct(Product product) {
    _productNameController.text = product.productName;
    _packingController.text = product.packing;
    _purchasePriceController.text = product.purchasePrice.toString();
    _wholesalePriceController.text = product.wholesalePrice.toString();
    _salePriceController.text = product.salePrice.toString();
    _retailPriceController.text = product.retailPrice.toString();
    _unitPriceController.text = product.unitPrice.toString();
    _unitCostController.text = product.unitCost.toString();
    _productCodeController.text = product.productCode;
    _shortStockController.text = product.shortStock.toString();
    _profitRatioController.text = product.profitRatio.toString();
    _selectedCompany = product.company;
    _selectedCategory = product.category;
    _selectedBrand = product.brand;
    _selectedSubCategory = product.subCategory;
    _selectedStatus = product.status;
    _editingProduct = product;
    _showProductDialog(isEdit: true);
  }

  void _showProductDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          width: Responsive.dialogWidth(context, 1000),
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.white,
          ),
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.blue.shade700,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(8),
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        isEdit ? 'Edit Product' : 'Add Product',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(
                      Responsive.value(context, mobile: 16.0, desktop: 24.0)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FormRow(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Company', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: companies.contains(_selectedCompany) ? _selectedCompany : null,
                                  hint: const Text('Select Company'),
                                  items: companies.map((company) => DropdownMenuItem(value: company, child: Text(company))).toList(),
                                  onChanged: (value) => setState(() => _selectedCompany = value),
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: categories.contains(_selectedCategory) ? _selectedCategory : null,
                                  hint: const Text('Select Category'),
                                  items: categories.map((category) => DropdownMenuItem(value: category, child: Text(category))).toList(),
                                  onChanged: (value) => setState(() => _selectedCategory = value),
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Brand', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: brands.contains(_selectedBrand) ? _selectedBrand : null,
                                  hint: const Text('Select Brand'),
                                  items: brands.map((brand) => DropdownMenuItem(value: brand, child: Text(brand))).toList(),
                                  onChanged: (value) => setState(() => _selectedBrand = value),
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Sub Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: subCategories.contains(_selectedSubCategory) ? _selectedSubCategory : null,
                                  hint: const Text('Select Sub Category'),
                                  items: subCategories.map((subCategory) => DropdownMenuItem(value: subCategory, child: Text(subCategory))).toList(),
                                  onChanged: (value) => setState(() => _selectedSubCategory = value),
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _FormRow(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Product Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _productNameController,
                                  decoration: InputDecoration(hintText: 'Enter product name', border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Product Code', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _productCodeController,
                                  decoration: InputDecoration(hintText: 'Barcode', border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Packing', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _packingController,
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  onChanged: (value) => setState(() => _calculatePrices()),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: _selectedStatus,
                                  items: statuses.map((status) => DropdownMenuItem(value: status, child: Text(status))).toList(),
                                  onChanged: (value) => setState(() => _selectedStatus = value),
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _FormRow(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Purchase Price', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _purchasePriceController,
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  onChanged: (value) => setState(() => _calculatePrices()),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Unit Cost', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.orange)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _unitCostController,
                                  readOnly: true,
                                  decoration: InputDecoration(filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Sale Price', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _salePriceController,
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  onChanged: (value) => setState(() => _calculatePrices()),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Unit Price', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.orange)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _unitPriceController,
                                  readOnly: true,
                                  decoration: InputDecoration(filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _FormRow(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Wholesale Price', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _wholesalePriceController,
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Retail Price', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _retailPriceController,
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Short Stock', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _shortStockController,
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                  keyboardType: TextInputType.number,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Profit Ratio (%)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _profitRatioController,
                                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.grey.shade300))),
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        _calculatePrices();
                        if (_productNameController.text.trim().isEmpty ||
                            _selectedCompany == null ||
                            _selectedCategory == null ||
                            _selectedBrand == null ||
                            _selectedSubCategory == null ||
                            _productCodeController.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please fill all required fields')),
                          );
                          return;
                        }

                        try {
                          final draft = Product(
                            id: _editingProduct?.id ?? '',
                            company: _selectedCompany!,
                            category: _selectedCategory!,
                            brand: _selectedBrand!,
                            subCategory: _selectedSubCategory!,
                            productName: _productNameController.text.trim(),
                            packing: _packingController.text.trim(),
                            purchasePrice: double.parse(_purchasePriceController.text),
                            wholesalePrice: double.parse(_wholesalePriceController.text),
                            salePrice: double.parse(_salePriceController.text),
                            retailPrice: double.parse(_retailPriceController.text),
                            unitPrice: double.parse(_unitPriceController.text),
                            unitCost: double.parse(_unitCostController.text),
                            productCode: _productCodeController.text.trim(),
                            shortStock: int.parse(_shortStockController.text),
                            profitRatio: double.parse(_profitRatioController.text),
                            status: _selectedStatus!,
                          );

                          if (isEdit && _editingProduct != null) {
                            await _apiClient.put('/products/${_editingProduct!.id}', body: draft.toApi());
                            await _loadProducts();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product updated successfully')));
                          } else {
                            await _apiClient.post('/products', body: draft.toApi());
                            await _loadProducts();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product added successfully')));
                          }
                          if (!context.mounted) return;
                          Navigator.pop(context);
                        } on ApiException catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save product: ${e.message}')));
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid input values')));
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      ),
                      child: Text(isEdit ? 'Update Product' : 'Add Product', style: const TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteProduct(Product product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Are you sure you want to delete "${product.productName}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _apiClient.delete('/products/${product.id}');
                await _loadProducts();
              } on ApiException catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to delete product: ${e.message}')));
                return;
              }
              if (!context.mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product deleted successfully')));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredProducts = _getFilteredProducts();
    
    return Scaffold(
      appBar: AppBar(title: const Text('Product Catalog')),
      body: Padding(
        padding: Responsive.pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                const Text('Products', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  onPressed: _addProduct,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Product'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by product name, code, or company...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
            const SizedBox(height: 16),
            Text(
              'Total Products: ${filteredProducts.length}${_searchQuery.isNotEmpty ? ' (${products.length} total)' : ''}',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredProducts.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inventory_2, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty ? 'No products found matching "$_searchQuery"' : 'No products yet',
                            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          if (_searchQuery.isEmpty)
                            ElevatedButton.icon(
                              onPressed: _addProduct,
                              icon: const Icon(Icons.add),
                              label: const Text('Create First Product'),
                            ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      child: HorizontalScrollTable(
                      minWidth: 1100,
                      child: DataTable(
                        columnSpacing: 16,
                        headingRowColor: WidgetStateProperty.all(Colors.blue.shade100),
                        columns: const [
                          DataColumn(label: Text('Product Name', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Code', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Company', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Category', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Brand', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Purchase Price', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Sale Price', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Stock', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold))),
                        ],
                        rows: filteredProducts.map((product) {
                          return DataRow(
                            color: WidgetStateProperty.all(product.status == 'Active' ? Colors.green.shade50 : Colors.red.shade50),
                            cells: [
                              DataCell(Text(product.productName)),
                              DataCell(Text(product.productCode)),
                              DataCell(Text(product.company)),
                              DataCell(Text(product.category)),
                              DataCell(Text(product.brand)),
                              DataCell(Text('PKR ${product.purchasePrice.toStringAsFixed(2)}', style: const TextStyle(color: Colors.orange))),
                              DataCell(Text('PKR ${product.salePrice.toStringAsFixed(2)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                              DataCell(Text('${product.shortStock}')),
                              DataCell(
                                Chip(
                                  label: Text(product.status, style: const TextStyle(color: Colors.white)),
                                  backgroundColor: product.status == 'Active' ? Colors.green : Colors.red,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                ),
                              ),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 18, color: Colors.blue),
                                      onPressed: () => _editProduct(product),
                                      tooltip: 'Edit',
                                      splashRadius: 20,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                                      onPressed: () => _deleteProduct(product),
                                      tooltip: 'Delete',
                                      splashRadius: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}