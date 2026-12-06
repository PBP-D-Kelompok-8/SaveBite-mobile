import 'package:flutter/material.dart';
import 'package:savebite_mobile/widgets/left_drawer.dart';


class ResepKomunitasForm extends StatefulWidget {
  const ResepKomunitasForm({super.key});

  @override
  State<ResepKomunitasForm> createState() => _ResepKomunitasPageState();
}

class _ResepKomunitasPageState extends State<ResepKomunitasForm> {
  final _formKey = GlobalKey<FormState>();
  
  String _title = "";
  String _mainIngred = "";
  String _imageUrl = "";
  String _description = "";
  String _ingredients = "";
  String _steps = "";


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Center(
          child: Text(
            'Bagikan Resep',
          ),
        ),
      ),

      drawer: LeftDrawer(),

      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // === 1. Image Url ===
              Padding (
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  decoration: InputDecoration(
                    hintText: "Url Foto Resep",
                    labelText: "Url Foto Resep",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (String? value) {
                    setState(() {
                      _imageUrl = value!;
                    });
                  },
                ),
              ),

              // === 2. Recipe Title ===
              Padding (
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  decoration: InputDecoration(
                    hintText: "Nasi Goreng Sayur",
                    labelText: "Judul Resep",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (String? value) {
                    setState(() {
                      _title = value!;
                    });
                  },
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Judul resep tidak boleh kosong!";
                    }
                    return null;
                  },
                ),
              ),

              // === 3. Recipe Main Ingredients ===
              Padding (
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  decoration: InputDecoration(
                    hintText: "Nasi putih",
                    labelText: "Bahan Utama Resep",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (String? value) {
                    setState(() {
                      _mainIngred = value!;
                    });
                  },
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Bahan utama resep tidak boleh kosong!";
                    }
                    return null;
                  },
                ),
              ),
              
              // === 4. Recipe Description ===
              Padding (
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  decoration: InputDecoration(
                    hintText: "Nasi goreng dengan sayur segar.",
                    labelText: "Deskripsi Resep",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (String? value) {
                    setState(() {
                      _description = value!;
                    });
                  },
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Deskripsi resep tidak boleh kosong!";
                    }
                    return null;
                  },
                ),
              ),

              // === 5. Recipe Ingredients ===
              Padding (
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(

                  decoration: InputDecoration(
                    hintText: "2 buah mentimun\n1 buah wortel\nGaram secukupnya",
                    labelText: "Bahan-bahan",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (String? value) {
                    setState(() {
                      _ingredients = value!;
                    });
                  },
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Deskripsi resep tidak boleh kosong!";
                    }
                    return null;
                  },
                ),
              ),
              
              // === 6. Recipe Steps ===
              Padding (
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: "1. Siapkan alat dan bahan.\n2. Cincang daging.",
                    labelText: "Panduan Resep",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (String? value) {
                    setState(() {
                      _steps = value!;
                    });
                  },
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Panduan resep tidak boleh kosong!";
                    }
                    return null;
                  },
                ),
              ),

              // === Tombol Simpan ===
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ElevatedButton(
                    style: ButtonStyle(
                      backgroundColor:
                          WidgetStateProperty.all(Colors.indigo),
                    ),
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        showDialog(
                          context: context,
                          builder: (context) {
                            return AlertDialog(
                              title: const Text('Resep berhasil ditambahkan!'),
                              content: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_title, style: const TextStyle(fontWeight: FontWeight.w600,),),
                                    Text(_description),
                                  ],
                                ),
                              ),
                              actions: [
                                TextButton(
                                  child: const Text('OK'),
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _formKey.currentState!.reset();
                                  },
                                ),
                              ],
                            );
                          },
                        );
                      }
                    },
                    child: const Text(
                      "Save",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ]
        ),
      ),
      )
    );
    
  }
}