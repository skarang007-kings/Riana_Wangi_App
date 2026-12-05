import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/models/address.dart';
import '../../state/app_state.dart';

class AddressesScreen extends StatelessWidget {
  final bool selectionMode;

  const AddressesScreen({super.key, this.selectionMode = false});

  void _openForm(BuildContext context, AppStrings s, {UserAddress? editing}) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: editing?.recipientName ?? '');
    final phoneCtrl = TextEditingController(text: editing?.phone ?? '');
    final provinceCtrl = TextEditingController(text: editing?.province ?? '');
    final cityCtrl = TextEditingController(text: editing?.city ?? '');
    final districtCtrl = TextEditingController(text: editing?.district ?? '');
    final subdistrictCtrl =
        TextEditingController(text: editing?.subdistrict ?? '');
    final postalCtrl = TextEditingController(text: editing?.postalCode ?? '');
    final detailCtrl =
        TextEditingController(text: editing?.addressDetail ?? '');
    final landmarkCtrl = TextEditingController(text: editing?.landmark ?? '');
    var isPrimary = editing?.isPrimary ?? false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      editing == null
                          ? (s.isId ? 'Tambah Alamat Baru' : 'Add New Address')
                          : (s.isId ? 'Ubah Alamat' : 'Edit Address'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    _field(
                      nameCtrl,
                      s.isId ? 'Nama Penerima' : 'Recipient Name',
                    ),
                    _field(
                      phoneCtrl,
                      s.isId ? 'Nomor Telepon' : 'Phone Number',
                      keyboardType: TextInputType.phone,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            provinceCtrl,
                            s.isId ? 'Provinsi' : 'Province',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _field(
                            cityCtrl,
                            s.isId ? 'Kota/Kabupaten' : 'City',
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            districtCtrl,
                            s.isId ? 'Kecamatan' : 'District',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _field(
                            subdistrictCtrl,
                            s.isId ? 'Kelurahan' : 'Subdistrict',
                          ),
                        ),
                      ],
                    ),
                    _field(
                      postalCtrl,
                      s.isId ? 'Kode Pos' : 'Postal Code',
                      keyboardType: TextInputType.number,
                    ),
                    _field(
                      detailCtrl,
                      s.isId ? 'Detail Alamat' : 'Address Detail',
                    ),
                    _field(
                      landmarkCtrl,
                      s.isId ? 'Patokan Lokasi (opsional)' : 'Landmark (optional)',
                      requiredField: false,
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: isPrimary,
                      activeColor: AppColors.primaryGreen,
                      title: Text(
                        s.isId
                            ? 'Jadikan alamat utama'
                            : 'Set as primary address',
                        style: const TextStyle(fontSize: 13.5),
                      ),
                      onChanged: (v) =>
                          setModalState(() => isPrimary = v ?? false),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        final addr = UserAddress(
                          id: editing?.id ??
                              'addr-${DateTime.now().millisecondsSinceEpoch}',
                          recipientName: nameCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                          province: provinceCtrl.text.trim(),
                          city: cityCtrl.text.trim(),
                          district: districtCtrl.text.trim(),
                          subdistrict: subdistrictCtrl.text.trim(),
                          postalCode: postalCtrl.text.trim(),
                          addressDetail: detailCtrl.text.trim(),
                          landmark: landmarkCtrl.text.trim().isEmpty
                              ? null
                              : landmarkCtrl.text.trim(),
                          isPrimary: isPrimary,
                        );
                        await context.read<AppState>().addOrUpdateAddress(addr);
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                      },
                      child: Text(s.isId ? 'Simpan Alamat' : 'Save Address'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: requiredField
            ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
            : null,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final hPad = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(s.myAddresses),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(context, s),
        icon: const Icon(Icons.add),
        label: Text(s.isId ? 'Tambah Alamat' : 'Add Address'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 88),
            itemCount: state.addresses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final addr = state.addresses[index];
              return Material(
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  side: BorderSide(
                    color: addr.isPrimary
                        ? AppColors.primaryGreen
                        : AppColors.border,
                    width: addr.isPrimary ? 1.4 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () async {
                    await state.setPrimaryAddress(addr.id);
                    if (selectionMode && context.mounted) {
                      Navigator.pop(context, addr);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${addr.recipientName} • ${addr.phone}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (addr.isPrimary)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.softGreenTint,
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radiusPill,
                                  ),
                                ),
                                child: Text(
                                  s.isId ? 'Utama' : 'Primary',
                                  style: const TextStyle(
                                    color: AppColors.darkGreen,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          addr.formattedLine,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.secondaryText,
                            height: 1.4,
                          ),
                        ),
                        if (addr.landmark != null &&
                            addr.landmark!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${s.isId ? 'Patokan' : 'Landmark'}: ${addr.landmark}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (!addr.isPrimary)
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 34),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                                onPressed: () =>
                                    state.setPrimaryAddress(addr.id),
                                child: Text(
                                  s.isId ? 'Jadikan Utama' : 'Set Primary',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 34),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: () =>
                                  _openForm(context, s, editing: addr),
                              child: Text(
                                s.isId ? 'Ubah' : 'Edit',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            if (state.addresses.length > 1)
                              TextButton(
                                onPressed: () => state.deleteAddress(addr.id),
                                child: Text(
                                  s.isId ? 'Hapus' : 'Delete',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
