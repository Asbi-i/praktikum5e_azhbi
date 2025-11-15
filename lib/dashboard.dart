// dashboard.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() => runApp(const DashboardPage());

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final TextEditingController _searchController = TextEditingController();
  List<Barang> _barangList = [];
  List<Barang> _filteredList = [];

  final String apiUrl = 'http://127.0.0.1:8000/api/barang';

  @override
  void initState() {
    super.initState();
    _fetchBarang();
    _searchController.addListener(_filter);
  }

  // ---------- FETCH BARANG ----------
  Future<void> _fetchBarang() async {
    try {
      final response = await http.get(Uri.parse(apiUrl));
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        setState(() {
          _barangList = data.map((json) => Barang.fromJson(json)).toList();
          _filteredList = _barangList;
        });
      } else {
        debugPrint('Failed to load data: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching data: $e');
    }
  }

  // ---------- FILTER ----------
  void _filter() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredList = _barangList.where((b) {
        return b.nama.toLowerCase().contains(query);
      }).toList();
    });
  }

  // ---------- TAMBAH BARANG ----------
  Future<void> _tambahBarang() async {
    final TextEditingController namaController = TextEditingController();
    final TextEditingController hargaController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah Barang'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: namaController,
              decoration: const InputDecoration(labelText: 'Nama Barang'),
            ),
            TextField(
              controller: hargaController,
              decoration: const InputDecoration(labelText: 'Harga'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (result == true) {
      final newBarang = Barang(
        id: DateTime.now().millisecondsSinceEpoch,
        nama: namaController.text,
        harga: double.tryParse(hargaController.text) ?? 0,
      );

      try {
        final response = await http.post(
          Uri.parse(apiUrl),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'nama': newBarang.nama,
            'harga': newBarang.harga,
          }),
        );

        if (response.statusCode == 201) {
          setState(() {
            _barangList.add(newBarang);
            _filter();
          });
        } else {
          debugPrint('Gagal tambah barang: ${response.statusCode}');
          debugPrint('Response body: ${response.body}');
        }
      } catch (e) {
        debugPrint('Error tambah barang: $e');
      }
    }
  }

  // ---------- EDIT BARANG ----------
  Future<void> _editBarang(Barang barang) async {
    final TextEditingController namaController = TextEditingController(text: barang.nama);
    final TextEditingController hargaController = TextEditingController(text: barang.harga.toString());

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Barang'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: namaController,
              decoration: const InputDecoration(labelText: 'Nama Barang'),
            ),
            TextField(
              controller: hargaController,
              decoration: const InputDecoration(labelText: 'Harga'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (result == true) {
      final updatedBarang = {
        'nama': namaController.text,
        'harga': double.tryParse(hargaController.text) ?? 0,
      };

      try {
        final response = await http.put(
          Uri.parse('$apiUrl/${barang.id}'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode(updatedBarang),
        );

        if (response.statusCode == 200) {
          setState(() {
            final index = _barangList.indexWhere((b) => b.id == barang.id);
            if (index != -1) {
              _barangList[index].nama = namaController.text;
              _barangList[index].harga = double.tryParse(hargaController.text) ?? 0;
              _filteredList = [..._barangList];
            }
          });
        } else {
          debugPrint('Gagal update barang: ${response.statusCode}');
        }
      } catch (e) {
        debugPrint('Error update barang: $e');
      }
    }
  }

  // ---------- HAPUS BARANG ----------
  Future<void> _hapusBarang(Barang barang) async {
    try {
      final response = await http.delete(Uri.parse('$apiUrl/${barang.id}'));
      if (response.statusCode == 200) {
        setState(() {
          _barangList.remove(barang);
          _filter();
        });
      } else {
        debugPrint('Failed to delete barang: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error deleting barang: $e');
    }
  }

  int get totalNilai => _barangList.fold(0, (sum, b) => sum + b.harga.round());

  // ---------- LOGOUT ----------
  Future<void> _logout() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Dashboard Barang Ahmad Anshori Azhbi'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.power_settings_new),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari barang...',
                prefixIcon:
                    const Icon(Icons.search, color: Color(0xFF4F46E5)),
                filled: true,
                fillColor: const Color(0xFFF5F7FA),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _cardInfo(
                      'Total Barang', _barangList.length.toString(), Icons.inventory),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _cardInfo(
                      'Total Nilai', 'Rp ${totalNilai.toStringAsFixed(0)}', Icons.attach_money),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.icon(
                  onPressed: _tambahBarang,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah Barang'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _filteredList.isEmpty
                  ? const Center(
                      child: Text('Tidak ada barang ditemukan',
                          style: TextStyle(color: Colors.grey)))
                  : ListView.builder(
                      itemCount: _filteredList.length,
                      itemBuilder: (_, i) => _cardBarang(_filteredList[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardInfo(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF4F46E5), size: 20),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
          Text(value,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E1E2F))),
        ],
      ),
    );
  }

  Widget _cardBarang(Barang b) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFEDE9FE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.inventory_2, color: Color(0xFF4F46E5)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.nama,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Color(0xFF1E1E2F))),
                  const SizedBox(height: 4),
                  Text('Rp ${b.harga.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF4F46E5),
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Color(0xFF4F46E5)),
                  onPressed: () => _editBarang(b),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: () => _hapusBarang(b),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Model Barang
class Barang {
  int id;
  String nama;
  double harga;

  Barang({
    required this.id,
    required this.nama,
    required this.harga,
  });

  factory Barang.fromJson(Map<String, dynamic> json) {
    return Barang(
      id: json['id'],
      nama: json['nama'],
      harga: (json['harga'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'harga': harga,
    };
  }
}

// ---------- PLACEHOLDER LOGIN ----------
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold();
}
