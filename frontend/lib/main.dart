import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const ExpenseApp());

class ExpenseApp extends StatelessWidget {
  const ExpenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF040718),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF0EA5E9),
          secondary: Color(0xFF06B6D4),
        ),
      ),
      home: const ExpenseHomePage(),
    );
  }
}

class ExpenseHomePage extends StatefulWidget {
  const ExpenseHomePage({super.key});

  @override
  State<ExpenseHomePage> createState() => _ExpenseHomePageState();
}

class _ExpenseHomePageState extends State<ExpenseHomePage> {
  final String apiUrl = 'http://10.99.29.62:5000/api/expenses';
  List records = [];

  final titleController = TextEditingController();
  final amountController = TextEditingController();
  final searchController = TextEditingController();

  // 'expense', 'income', or 'loan'
  String selectedType = 'expense';
  String selectedCategory = 'Food';
  String filterCategory = 'All';
  String searchQuery = '';

  final List<String> expenseCategories = [
    'Food',
    'Travel',
    'Bills',
    'Shopping',
    'Loan Repayment',
    'General',
  ];

  final List<String> incomeCategories = [
    'Salary',
    'Freelance',
    'Business',
    'Gift',
    'General',
  ];

  final List<String> loanCategories = [
    'Personal Loan',
    'Friend / Family',
    'Bank / Finance',
    'General',
  ];

  List<String> get activeCategories {
    if (selectedType == 'income') return incomeCategories;
    if (selectedType == 'loan') return loanCategories;
    return expenseCategories;
  }

  List<String> _categoriesForType(String type) {
    if (type == 'income') return incomeCategories;
    if (type == 'loan') return loanCategories;
    return expenseCategories;
  }

  @override
  void initState() {
    super.initState();
    fetchRecords();
    searchController.addListener(() {
      setState(() => searchQuery = searchController.text.toLowerCase().trim());
    });
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    searchController.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Future<void> fetchRecords() async {
    try {
      final res = await http.get(Uri.parse(apiUrl));
      if (res.statusCode == 200) {
        setState(() => records = json.decode(res.body));
      } else {
        _showMessage('Failed to load records (${res.statusCode})');
      }
    } catch (e) {
      debugPrint('Fetch error: $e');
      _showMessage('Cannot reach server: $e');
    }
  }

  Future<void> addRecord() async {
    final title = titleController.text.trim();
    final amount = double.tryParse(amountController.text.trim()) ?? 0;
    if (title.isEmpty || amount <= 0) {
      _showMessage('Please enter a valid title/person and amount > 0');
      return;
    }

    try {
      final res = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'title': title,
          'amount': amount,
          'type': selectedType,
          'category': selectedCategory,
        }),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        titleController.clear();
        amountController.clear();
        await fetchRecords();
      } else {
        _showMessage('Save failed (${res.statusCode}): ${res.body}');
      }
    } catch (e) {
      _showMessage('Network error: $e');
    }
  }

  Future<void> showRepayLoanDialog(Map loanItem) async {
    final currentLoanAmt = ((loanItem['amount'] ?? 0) as num).toDouble();
    final payController = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF050A12),
        title: Text('Repay Loan: ${loanItem['title'] ?? ''}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Remaining Loan: Rs. ${currentLoanAmt.toStringAsFixed(2)}',
              style: const TextStyle(color: Colors.amberAccent),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: payController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Payment Amount (Rs.)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final payAmt = double.tryParse(payController.text.trim()) ?? 0;
              if (payAmt <= 0 || payAmt > currentLoanAmt) {
                _showMessage(
                    'Enter an amount between 0 and ${currentLoanAmt.toStringAsFixed(2)}');
                return;
              }

              try {
                
                final expRes = await http.post(
                  Uri.parse(apiUrl),
                  headers: {'Content-Type': 'application/json'},
                  body: json.encode({
                    'title': 'Loan Payment - ${loanItem['title'] ?? 'Loan'}',
                    'amount': payAmt,
                    'type': 'expense',
                    'category': 'Loan Repayment',
                  }),
                );

                if (expRes.statusCode != 200 && expRes.statusCode != 201) {
                  _showMessage('Failed to log expense (${expRes.statusCode})');
                  return;
                }

                
                final remaining = currentLoanAmt - payAmt;
                final id = loanItem['_id'];
                if (remaining <= 0.0001) {
                  await http.delete(Uri.parse('$apiUrl/$id'));
                } else {
                  await http.put(
                    Uri.parse('$apiUrl/$id'),
                    headers: {'Content-Type': 'application/json'},
                    body: json.encode({
                      'title': loanItem['title'] ?? '',
                      'amount': remaining,
                      'type': 'loan',
                      'category': loanItem['category'] ?? 'General',
                    }),
                  );
                }

                if (ctx.mounted) Navigator.pop(ctx);
                await fetchRecords();
                _showMessage(
                    'Paid Rs. ${payAmt.toStringAsFixed(2)} (added to Expenses)');
              } catch (e) {
                _showMessage('Repayment error: $e');
              }
            },
            child: const Text('Pay'),
          ),
        ],
      ),
    );
  }

  Future<void> showEditDialog(Map item) async {
    final editTitle = TextEditingController(text: item['title'] ?? '');
    final editAmount =
        TextEditingController(text: (item['amount'] ?? '').toString());
    String editType = item['type'] ?? 'expense';
    String editCategory =
        _categoriesForType(editType).contains(item['category'])
            ? item['category']
            : 'General';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final currentCats = _categoriesForType(editType);
          if (!currentCats.contains(editCategory)) {
            editCategory = currentCats.first;
          }

          return AlertDialog(
            backgroundColor: const Color(0xFF050A12),
            title: const Text('Edit Transaction'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: editType,
                    decoration: const InputDecoration(
                      labelText: 'Type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'expense', child: Text('Expense')),
                      DropdownMenuItem(value: 'income', child: Text('Income')),
                      DropdownMenuItem(value: 'loan', child: Text('Loan Taken')),
                    ],
                    onChanged: (val) => setDialogState(() {
                      editType = val ?? 'expense';
                      editCategory = _categoriesForType(editType).first;
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: editTitle,
                    decoration: const InputDecoration(
                      labelText: 'Title / Person',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: editAmount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: editCategory,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                    items: currentCats
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) =>
                        setDialogState(() => editCategory = val ?? 'General'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final newTitle = editTitle.text.trim();
                  final newAmt = double.tryParse(editAmount.text.trim()) ?? 0;
                  if (newTitle.isEmpty || newAmt <= 0) return;

                  await http.put(
                    Uri.parse('$apiUrl/${item['_id']}'),
                    headers: {'Content-Type': 'application/json'},
                    body: json.encode({
                      'title': newTitle,
                      'amount': newAmt,
                      'type': editType,
                      'category': editCategory,
                    }),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  await fetchRecords();
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> deleteRecord(String id) async {
    await http.delete(Uri.parse('$apiUrl/$id'));
    await fetchRecords();
  }

  double get totalIncome => records
      .where((r) => r['type'] == 'income')
      .fold(0.0, (sum, r) => sum + ((r['amount'] ?? 0) as num).toDouble());

  double get totalExpense => records
      .where((r) => (r['type'] ?? 'expense') == 'expense')
      .fold(0.0, (sum, r) => sum + ((r['amount'] ?? 0) as num).toDouble());

  double get totalLoans => records
      .where((r) => r['type'] == 'loan')
      .fold(0.0, (sum, r) => sum + ((r['amount'] ?? 0) as num).toDouble());

  double get balance => totalIncome - totalExpense;

  List get filteredRecords {
    return records.where((item) {
      final itemType = item['type'] ?? 'expense';
      final matchType = itemType == selectedType;
      final matchCat = filterCategory == 'All' ||
          (item['category'] ?? 'General') == filterCategory;
      final title = (item['title'] ?? '').toString().toLowerCase();
      final cat = (item['category'] ?? '').toString().toLowerCase();
      final matchSearch = searchQuery.isEmpty ||
          title.contains(searchQuery) ||
          cat.contains(searchQuery);
      return matchType && matchCat && matchSearch;
    }).toList();
  }

  String formatDateTime(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';
    final dt = DateTime.tryParse(isoString)?.toLocal();
    if (dt == null) return '';
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d  $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final visibleList = filteredRecords;
    final isIncomeView = selectedType == 'income';
    final isLoanView = selectedType == 'loan';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Expense Tracker'),
        backgroundColor: const Color(0xFF050A12),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Balance, Income, Expense & Loans Summary Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0EA5E9).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF0EA5E9)),
              ),
              child: Column(
                children: [
                  const Text('Remaining Balance', style: TextStyle(fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(
                    'Rs. ${balance.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: balance >= 0
                          ? const Color(0xFF06B6D4)
                          : Colors.redAccent,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text('Income',
                              style: TextStyle(color: Colors.greenAccent)),
                          Text(
                            '+ Rs. ${totalIncome.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.greenAccent,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const Text('Expense',
                              style: TextStyle(color: Colors.redAccent)),
                          Text(
                            '- Rs. ${totalExpense.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const Text('Loans Due',
                              style: TextStyle(color: Colors.amberAccent)),
                          Text(
                            'Rs. ${totalLoans.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.amberAccent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 3-Part Switch: Expenses | Income | Loans
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    segments: const [
                      ButtonSegment<String>(
                        value: 'expense',
                        label: Text(
                          'Expenses',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ButtonSegment<String>(
                        value: 'income',
                        label: Text(
                          'Income',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ButtonSegment<String>(
                        value: 'loan',
                        label: Text(
                          'Loans',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    selected: {selectedType},
                    onSelectionChanged: (s) {
                      setState(() {
                        selectedType = s.first;
                        selectedCategory = activeCategories.first;
                        filterCategory = 'All';
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Category Dropdown
            Row(
              children: [
                const Text(
                  'Category:',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: selectedCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: activeCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) => setState(
                        () => selectedCategory = val ?? activeCategories.first),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Add Inputs
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: isLoanView
                          ? 'Person / Source (e.g. Kasun)'
                          : isIncomeView
                              ? 'Income Title (e.g. Salary)'
                              : 'Expense Title (e.g. Lunch)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: addRecord,
                  icon: const Icon(Icons.add),
                  label: Text(
                    isLoanView
                        ? 'Add Loan'
                        : isIncomeView
                            ? 'Add Income'
                            : 'Add Expense',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Search & Category Filter
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: isLoanView
                          ? 'Search loans...'
                          : isIncomeView
                              ? 'Search income...'
                              : 'Search expenses...',
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  value: filterCategory,
                  items: ['All', ...activeCategories]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) =>
                      setState(() => filterCategory = val ?? 'All'),
                ),
              ],
            ),

            const SizedBox(height: 10),

            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isLoanView
                      ? 'Loan Records (${visibleList.length})'
                      : isIncomeView
                          ? 'Income Records (${visibleList.length})'
                          : 'Expense Records (${visibleList.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isLoanView
                        ? Colors.amberAccent
                        : isIncomeView
                            ? Colors.greenAccent
                            : const Color(0xFF06B6D4),
                  ),
                ),
                if (isLoanView)
                  Text(
                    'Total Due: Rs. ${totalLoans.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.amberAccent,
                    ),
                  ),
              ],
            ),

            const Divider(height: 16),

            
            Expanded(
              child: visibleList.isEmpty
                  ? Center(
                      child: Text(
                        isLoanView
                            ? 'No loan records yet.'
                            : isIncomeView
                                ? 'No income records yet.'
                                : 'No expense records yet.',
                        style: const TextStyle(color: Colors.white54),
                      ),
                    )
                  : isLoanView
                      ? ListView.builder(
                          itemCount: visibleList.length,
                          itemBuilder: (context, index) {
                            final loanItem = visibleList[index];
                            final dtText = formatDateTime(loanItem['createdAt']);

                            return Card(
                              color: const Color(0xFF050A12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: Colors.amberAccent
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: ListTile(
                                leading: const Icon(
                                  Icons.account_balance_wallet,
                                  color: Colors.amberAccent,
                                ),
                                title: Text(
                                  loanItem['title'] ?? '',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  '${loanItem['category'] ?? 'General'}${dtText.isNotEmpty ? ' • $dtText' : ''}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Rs. ${loanItem['amount']}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.amberAccent,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Pay Installment',
                                      icon: const Icon(
                                        Icons.payments,
                                        color: Colors.greenAccent,
                                      ),
                                      onPressed: () =>
                                          showRepayLoanDialog(loanItem),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit Loan',
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Color(0xFF0EA5E9),
                                      ),
                                      onPressed: () => showEditDialog(loanItem),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete Loan',
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.redAccent,
                                      ),
                                      onPressed: () =>
                                          deleteRecord(loanItem['_id']),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        )
                      : ListView.builder(
                          itemCount: visibleList.length,
                          itemBuilder: (context, index) {
                            final item = visibleList[index];
                            final isIncome = item['type'] == 'income';
                            final dtText = formatDateTime(item['createdAt']);

                            return Card(
                              color: const Color(0xFF050A12),
                              child: ListTile(
                                title: Text(item['title'] ?? ''),
                                subtitle: Text(
                                  '${item['category'] ?? 'General'}${dtText.isNotEmpty ? ' • $dtText' : ''}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${isIncome ? '+' : '-'} Rs. ${item['amount']}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isIncome
                                            ? Colors.greenAccent
                                            : const Color(0xFF06B6D4),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Color(0xFF0EA5E9)),
                                      onPressed: () => showEditDialog(item),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.redAccent),
                                      onPressed: () =>
                                          deleteRecord(item['_id']),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}