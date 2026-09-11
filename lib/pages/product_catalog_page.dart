import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';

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

  Map<String, dynamic> toJson() => {
    'id': id,
    'company': company,
    'category': category,
    'brand': brand,
    'subCategory': subCategory,
    'productName': productName,
    'packing': packing,
    'purchasePrice': purchasePrice,
    'wholesalePrice': wholesalePrice,
    'salePrice': salePrice,
    'retailPrice': retailPrice,
    'unitPrice': unitPrice,
    'unitCost': unitCost,
    'productCode': productCode,
    'shortStock': shortStock,
    'stockQuantity': stockQuantity,
    'profitRatio': profitRatio,
    'productPicture': productPicture,
    'status': status,
  };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: (json['id'] ?? '').toString(),
    company: (json['company'] ?? '').toString(),
    category: (json['category'] ?? '').toString(),
    brand: (json['brand'] ?? '').toString(),
    subCategory: (json['subCategory'] ?? '').toString(),
    productName: (json['productName'] ?? '').toString(),
    packing: (json['packing'] ?? '').toString(),
    purchasePrice: (json['purchasePrice'] is num)
      ? (json['purchasePrice'] as num).toDouble()
      : double.tryParse((json['purchasePrice'] ?? '0').toString()) ?? 0,
    wholesalePrice: (json['wholesalePrice'] is num)
      ? (json['wholesalePrice'] as num).toDouble()
      : double.tryParse((json['wholesalePrice'] ?? '0').toString()) ?? 0,
    salePrice: (json['salePrice'] is num)
      ? (json['salePrice'] as num).toDouble()
      : double.tryParse((json['salePrice'] ?? '0').toString()) ?? 0,
    retailPrice: (json['retailPrice'] is num)
      ? (json['retailPrice'] as num).toDouble()
      : double.tryParse((json['retailPrice'] ?? '0').toString()) ?? 0,
    unitPrice: (json['unitPrice'] is num)
      ? (json['unitPrice'] as num).toDouble()
      : double.tryParse((json['unitPrice'] ?? '0').toString()) ?? 0,
    unitCost: (json['unitCost'] is num)
      ? (json['unitCost'] as num).toDouble()
      : double.tryParse((json['unitCost'] ?? '0').toString()) ?? 0,
    productCode: (json['productCode'] ?? '').toString(),
    shortStock: (json['shortStock'] is num)
      ? (json['shortStock'] as num).toInt()
      : int.tryParse((json['shortStock'] ?? '0').toString()) ?? 0,
    stockQuantity: (json['stockQuantity'] is num)
      ? (json['stockQuantity'] as num).toInt()
      : int.tryParse((json['stockQuantity'] ?? '0').toString()) ?? 0,
    profitRatio: (json['profitRatio'] is num)
      ? (json['profitRatio'] as num).toDouble()
      : double.tryParse((json['profitRatio'] ?? '0').toString()) ?? 0,
    productPicture: json['productPicture'] as String?,
    status: (json['status'] ?? 'Active').toString(),
  );
}

class ProductCatalogPage extends StatefulWidget {
  const ProductCatalogPage({Key? key}) : super(key: key);

  @override
  State<ProductCatalogPage> createState() => _ProductCatalogPageState();
}

class _ProductCatalogPageState extends State<ProductCatalogPage> {
  List<Product> products = [];
  Product? _editingProduct;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Form Controllers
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

  // Dropdown selections
  String? _selectedCompany;
  String? _selectedCategory;
  String? _selectedBrand;
  String? _selectedSubCategory;
  String? _selectedStatus = 'Active';

  // Reference lists loaded from persisted master tables
  List<String> companies = [];
  List<String> categories = [];
  List<String> brands = [];
  List<String> subCategories = [];
  final List<String> statuses = ['Active', 'In-Active'];
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService = BusinessContextService();
  static const String _productsStorageKey = 'products';
  static const String _companiesStorageKey = 'companies';
  static const String _categoriesStorageKey = 'categories';
  static const String _brandsStorageKey = 'brands';
  static const String _subcategoriesStorageKey = 'subcategories';
  bool _isPersistenceInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializePageData();
  }

  Future<void> _initializePageData() async {
    await _ensurePersistenceInitialized();
    await _loadProducts();
    await _loadReferenceData();
  }

  Future<void> _ensurePersistenceInitialized() async {
    if (_isPersistenceInitialized) {
      return;
    }
    await _persistenceService.init();
    _isPersistenceInitialized = true;
  }

  Future<void> _loadProducts() async {
    await _ensurePersistenceInitialized();
    final scopedKey = await _businessContextService.scopedKey(_productsStorageKey);

    final rawProducts = _persistenceService.loadString(scopedKey);
    final loadedProducts = <Product>[];

    if (rawProducts != null && rawProducts.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawProducts);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              try {
                loadedProducts.add(
                  Product.fromJson(Map<String, dynamic>.from(item)),
                );
              } catch (_) {
                // Skip malformed records instead of failing entire load.
              }
            }
          }
        }
      } catch (_) {
        // Keep empty list when stored JSON is invalid.
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      products = loadedProducts;
    });
  }

  Future<void> _saveProducts() async {
    await _ensurePersistenceInitialized();
    final scopedKey = await _businessContextService.scopedKey(_productsStorageKey);

    await _persistenceService.saveString(
      scopedKey,
      jsonEncode(products.map((product) => product.toJson()).toList()),
    );
  }

  Future<void> _loadReferenceData() async {
    await _ensurePersistenceInitialized();
    final companiesKey = await _businessContextService.scopedKey(_companiesStorageKey);
    final categoriesKey = await _businessContextService.scopedKey(_categoriesStorageKey);
    final brandsKey = await _businessContextService.scopedKey(_brandsStorageKey);
    final subcategoriesKey =
        await _businessContextService.scopedKey(_subcategoriesStorageKey);

    final loadedCompanies = await _persistenceService
        .loadList<Map<String, dynamic>>(
      companiesKey,
      (json) => json,
    );
    final loadedCategories = await _persistenceService
        .loadList<Map<String, dynamic>>(
      categoriesKey,
      (json) => json,
    );
    final loadedBrands = await _persistenceService.loadList<Map<String, dynamic>>(
      brandsKey,
      (json) => json,
    );
    final loadedSubcategories = await _persistenceService
        .loadList<Map<String, dynamic>>(
      subcategoriesKey,
      (json) => json,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      companies = loadedCompanies
          .map((item) => (item['name'] as String?)?.trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();
      categories = loadedCategories
          .map((item) => (item['name'] as String?)?.trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();
      brands = loadedBrands
          .map((item) => (item['name'] as String?)?.trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();
      subCategories = loadedSubcategories
          .map((item) => (item['name'] as String?)?.trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();

      // Reset selections if they are not valid in current master data.
      if (_selectedCompany != null && !companies.contains(_selectedCompany)) {
        _selectedCompany = null;
      }
      if (_selectedCategory != null && !categories.contains(_selectedCategory)) {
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
    } catch (e) {
      // If parsing fails, keep existing values
    }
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
        child: Container(
          width: 1000,
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.white,
          ),
          child: Column(
            children: [
              // Header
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
                    Text(
                      isEdit ? 'Edit Product' : 'Add Product',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: Company, Category, Brand, Sub Category
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Company',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedCompany,
                                  hint: const Text('Select Company'),
                                  items: companies.map((company) {
                                    return DropdownMenuItem(
                                      value: company,
                                      child: Text(company),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedCompany = value;
                                    });
                                  },
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Category',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedCategory,
                                  hint: const Text('Select Category'),
                                  items: categories.map((category) {
                                    return DropdownMenuItem(
                                      value: category,
                                      child: Text(category),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedCategory = value;
                                    });
                                  },
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Brand',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedBrand,
                                  hint: const Text('Select Brand'),
                                  items: brands.map((brand) {
                                    return DropdownMenuItem(
                                      value: brand,
                                      child: Text(brand),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedBrand = value;
                                    });
                                  },
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Sub Category',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedSubCategory,
                                  hint: const Text('Select Sub Category'),
                                  items: subCategories.map((subCategory) {
                                    return DropdownMenuItem(
                                      value: subCategory,
                                      child: Text(subCategory),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedSubCategory = value;
                                    });
                                  },
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Row 2: Product Name, Product Code, Packing, Status
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Product Name',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _productNameController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter product name',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Product Code',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _productCodeController,
                                  decoration: InputDecoration(
                                    hintText: 'Barcode',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Packing',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _packingController,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(decimal: true),
                                  onChanged: (value) {
                                    setState(() {
                                      _calculatePrices();
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Status',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedStatus,
                                  items: statuses.map((status) {
                                    return DropdownMenuItem(
                                      value: status,
                                      child: Text(status),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedStatus = value;
                                    });
                                  },
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Row 3: Purchase Price, Unit Cost, Sale Price, Unit Price
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Purchase Price',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _purchasePriceController,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(decimal: true),
                                  onChanged: (value) {
                                    setState(() {
                                      _calculatePrices();
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Unit Cost',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: Colors.orange,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _unitCostController,
                                  readOnly: true,
                                  decoration: InputDecoration(
                                    filled: true,
                                    fillColor: Colors.grey.shade100,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(decimal: true),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Sale Price',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _salePriceController,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(decimal: true),
                                  onChanged: (value) {
                                    setState(() {
                                      _calculatePrices();
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Unit Price',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: Colors.orange,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _unitPriceController,
                                  readOnly: true,
                                  decoration: InputDecoration(
                                    filled: true,
                                    fillColor: Colors.grey.shade100,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(decimal: true),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Row 4: Wholesale Price, Retail Price, Short Stock, Profit Ratio
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Wholesale Price',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _wholesalePriceController,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(decimal: true),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Retail Price',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _retailPriceController,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(decimal: true),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Short Stock',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _shortStockController,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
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
                                const Text(
                                  'Profit Ratio (%)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _profitRatioController,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(decimal: true),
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
              // Footer
              Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: Colors.grey.shade300)),
                ),
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () async {
                        // Calculate Unit Price and Unit Cost based on packing
                        _calculatePrices();

                        // Validate required fields
                        if (_productNameController.text.trim().isEmpty ||
                            _selectedCompany == null ||
                            _selectedCategory == null ||
                            _selectedBrand == null ||
                            _selectedSubCategory == null ||
                            _productCodeController.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please fill all required fields'),
                            ),
                          );
                          return;
                        }

                        try {
                          if (isEdit && _editingProduct != null) {
                            final index = products.indexWhere(
                              (product) => product.id == _editingProduct!.id,
                            );
                            if (index != -1) {
                              setState(() {
                                products[index] = _editingProduct!.copyWith(
                                  productName: _productNameController.text.trim(),
                                  packing: _packingController.text.trim(),
                                  purchasePrice: double.parse(_purchasePriceController.text),
                                  wholesalePrice:
                                      double.parse(_wholesalePriceController.text),
                                  salePrice: double.parse(_salePriceController.text),
                                  retailPrice: double.parse(_retailPriceController.text),
                                  unitPrice: double.parse(_unitPriceController.text),
                                  unitCost: double.parse(_unitCostController.text),
                                  productCode: _productCodeController.text.trim(),
                                  shortStock: int.parse(_shortStockController.text),
                                  profitRatio: double.parse(_profitRatioController.text),
                                  company: _selectedCompany!,
                                  category: _selectedCategory!,
                                  brand: _selectedBrand!,
                                  subCategory: _selectedSubCategory!,
                                  status: _selectedStatus!,
                                );
                              });
                              await _saveProducts();
                              if (!context.mounted) {
                                return;
                              }
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Product updated successfully')),
                            );
                          } else {
                            final newProduct = Product(
                              id: DateTime.now().millisecondsSinceEpoch.toString(),
                              company: _selectedCompany!,
                              category: _selectedCategory!,
                              brand: _selectedBrand!,
                              subCategory: _selectedSubCategory!,
                              productName: _productNameController.text.trim(),
                              packing: _packingController.text.trim(),
                              purchasePrice: double.parse(_purchasePriceController.text),
                              wholesalePrice:
                                  double.parse(_wholesalePriceController.text),
                              salePrice: double.parse(_salePriceController.text),
                              retailPrice: double.parse(_retailPriceController.text),
                              unitPrice: double.parse(_unitPriceController.text),
                              unitCost: double.parse(_unitCostController.text),
                              productCode: _productCodeController.text.trim(),
                              shortStock: int.parse(_shortStockController.text),
                              profitRatio: double.parse(_profitRatioController.text),
                              status: _selectedStatus!,
                            );
                            setState(() {
                              products.add(newProduct);
                            });
                            await _saveProducts();
                            if (!context.mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Product added successfully')),
                            );
                          }
                          if (!context.mounted) {
                            return;
                          }
                          Navigator.pop(context);
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Invalid input values')),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 12,
                        ),
                      ),
                      child: Text(
                        isEdit ? 'Update Product' : 'Add Product',
                        style: const TextStyle(color: Colors.white),
                      ),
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
        content: Text(
          'Are you sure you want to delete "${product.productName}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                products.removeWhere((p) => p.id == product.id);
              });
              await _saveProducts();
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Product deleted successfully')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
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
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with title and add button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Products',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _addProduct,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Product'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Search bar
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
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
            const SizedBox(height: 16),
            // Product count
            Text(
              'Total Products: ${filteredProducts.length}${_searchQuery.isNotEmpty ? ' (${products.length} total)' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            // Product table
            Expanded(
              child: filteredProducts.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inventory_2,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No products found matching "$_searchQuery"'
                                : 'No products yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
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
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columnSpacing: 16,
                        headingRowColor: WidgetStateProperty.all(
                          Colors.blue.shade100,
                        ),
                        columns: const [
                          DataColumn(
                            label: Text(
                              'Product Name',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Code',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Company',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Category',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Brand',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Purchase Price',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Sale Price',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Stock',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Status',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Actions',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: filteredProducts.map((product) {
                          return DataRow(
                            color: WidgetStateProperty.all(
                              product.status == 'Active'
                                  ? Colors.green.shade50
                                  : Colors.red.shade50,
                            ),
                            cells: [
                              DataCell(Text(product.productName)),
                              DataCell(Text(product.productCode)),
                              DataCell(Text(product.company)),
                              DataCell(Text(product.category)),
                              DataCell(Text(product.brand)),
                              DataCell(
                                Text(
                                  'PKR ${product.purchasePrice.toStringAsFixed(2)}',
                                  style: const TextStyle(color: Colors.orange),
                                ),
                              ),
                              DataCell(
                                Text(
                                  'PKR ${product.salePrice.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              DataCell(Text('${product.shortStock}')),
                              DataCell(
                                Chip(
                                  label: Text(
                                    product.status,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  backgroundColor: product.status == 'Active'
                                      ? Colors.green
                                      : Colors.red,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                ),
                              ),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          size: 18, color: Colors.blue),
                                      onPressed: () => _editProduct(product),
                                      tooltip: 'Edit',
                                      splashRadius: 20,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          size: 18, color: Colors.red),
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
          ],
        ),
      ),
    );
  }
}
