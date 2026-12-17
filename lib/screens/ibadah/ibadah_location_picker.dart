import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../services/ibadah_location_service.dart';

Future<IbadahLocation?> fetchGpsLocationWithFeedback(
  BuildContext context,
) async {
  try {
    final loc = await IbadahLocationService.fetchGpsLocation();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lokasi diperbarui: ${loc.name}'),
          backgroundColor: AppTheme.emerald700,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
    return loc;
  } on MissingPluginException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'GPS belum didukung di platform ini. Silakan pilih kota secara manual.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return null;
  } on PlatformException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? 'Gagal mengambil lokasi GPS.'),
          backgroundColor: AppTheme.rose500,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return null;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengambil lokasi GPS. Silakan pilih kota manual.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return null;
  }
}

Future<void> showIbadahLocationPicker({
  required BuildContext context,
  required IbadahLocation currentLocation,
  required ValueChanged<IbadahLocation> onSelected,
  required VoidCallback onGpsRequested,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
    ),
    builder: (ctx) => _LocationPickerSheet(
      currentLocation: currentLocation,
      onSelected: onSelected,
      onGpsRequested: onGpsRequested,
    ),
  );
}

class _LocationPickerSheet extends StatefulWidget {
  final IbadahLocation currentLocation;
  final ValueChanged<IbadahLocation> onSelected;
  final VoidCallback onGpsRequested;

  const _LocationPickerSheet({
    required this.currentLocation,
    required this.onSelected,
    required this.onGpsRequested,
  });

  @override
  State<_LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<_LocationPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? IbadahLocationService.cities
        : IbadahLocationService.cities.where((c) {
            return c.name.toLowerCase().contains(query) ||
                c.province.toLowerCase().contains(query);
          }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollCtrl) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.slate300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.emerald50,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: AppTheme.emerald700,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih Kota / Wilayah',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.slate900,
                        ),
                      ),
                      Text(
                        'Menyesuaikan jadwal sholat & arah kiblat',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.slate500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppTheme.slate500,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onGpsRequested();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.emerald800,
                      side: const BorderSide(color: AppTheme.emerald400),
                      backgroundColor: AppTheme.emerald50,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    icon: const Icon(Icons.my_location_rounded, size: 18),
                    label: const Text(
                      'Gunakan Lokasi GPS Perangkat',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cari nama kota atau provinsi...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.slate400,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppTheme.slate500,
                    ),
                    suffixIcon: query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppTheme.slate50,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5),
                      borderSide: const BorderSide(color: AppTheme.slate200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5),
                      borderSide: const BorderSide(color: AppTheme.slate200),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5),
                      borderSide: const BorderSide(
                        color: AppTheme.emerald600,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.slate200),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'Kota tidak ditemukan.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.slate500,
                      ),
                    ),
                  )
                : ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, index) {
                      final city = filtered[index];
                      final isSelected = !widget.currentLocation.isGps &&
                          widget.currentLocation.name == city.name;
                      return Material(
                        color: isSelected ? AppTheme.emerald700 : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                          side: BorderSide(
                            color: isSelected
                                ? AppTheme.emerald700
                                : AppTheme.slate200,
                          ),
                        ),
                        child: ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          title: Text(
                            city.name,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? Colors.white
                                  : AppTheme.slate900,
                            ),
                          ),
                          subtitle: Text(
                            '${city.province} • ${city.timezoneLabel}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isSelected
                                  ? Colors.white70
                                  : AppTheme.slate500,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                          onTap: () async {
                            await IbadahLocationService.saveLocation(city);
                            widget.onSelected(city);
                            if (context.mounted) Navigator.pop(context);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
